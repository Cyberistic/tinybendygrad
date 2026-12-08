#!/usr/bin/env python3
"""Inline zero-arg constant defs at every call site, then delete the defs.

A constant used a few times is inlined where it is used: an opcode id is data,
not a name worth a def. One used on nearly every line keeps its name (`--max`),
and one that is also referenced bare -- `Tr.emit(CALL_ALLOC, ...)` -- is left
alone, because a bare reference has no call site to inline into.

    tools/inline-consts.py ops_nv.bend             # dry run
    tools/inline-consts.py --apply --max=3 ops_nv.bend
"""
import os
import re
import sys

import bendrefs as B

CONST = re.compile(r'^def ([A-Za-z_0-9]+(?:\.[A-Za-z_0-9]+)*)\s*\(\)\s*->\s*(.+?):\s*(.*)$')


def constants(src):
    """(name, body) for every zero-arg def whose body is on its header line."""
    out = []
    for i, j, name, args, blk in B.blocks(src):
        m = CONST.match(blk[0])
        if args or not m or [l for l in blk[1:] if l.strip()]:
            continue
        body = strip_comment(m.group(3)).strip()
        if body:
            out.append((name, body, i))
    return out


def literal(body):
    return bool(re.fullmatch(r'-?[0-9]+|0x[0-9a-fA-F]+|".*"|-?[0-9]+\.[0-9]+|True\{\}|False\{\}', body))


def strip_comment(text):
    """Drop a trailing `# ...` -- a literal body never contains one outside quotes."""
    quoted = False
    for k, ch in enumerate(text):
        if ch == '"':
            quoted = not quoted
        elif ch == '#' and not quoted and (k == 0 or text[k - 1].isspace()):
            return text[:k]
    return text


def call(name):
    """A call of `name`, optionally qualified by a module alias (`P.cpu.map_jit()`)."""
    return re.compile(r'(?<![A-Za-z_0-9.])(?:[A-Za-z_0-9]+\.)*' + re.escape(name) + r'\(\)')


def uses(cs, name):
    """(call sites in the tree, call sites per file), comments and def headers excluded.

    `callcounts` keys on the LAST segment of a call, so a dotted name reads zero there
    and every one of its uses looked bare. Read the sites with `call(name)` instead.
    """
    rx = call(name)
    total, per = 0, {}
    for p, src in cs.items():
        n = 0
        for line in src.split('\n'):
            if line.lstrip().startswith('#'):
                continue
            if B.DEF.match(line):
                line = line[line.index(')') + 1:] if ')' in line else ''
            n += len(rx.findall(line))
        if n:
            per[p] = n
            total += n
    return total, per



def mentions(cs, name):
    """Program references to `name` that are not calls, and not a string literal.

    `refcounts` counts a `"NAME"` in a row table as a reference, which reads as a bare
    use and blocks every constant that a gate names in its own rows. A string is data.
    """
    quoted = re.compile(r'"(?:[^"\\]|\\.)*"')
    n = 0
    for src in cs.values():
        for line in src.split('\n'):
            if line.lstrip().startswith('#'):
                continue
            if B.DEF.match(line):
                line = line[line.index(')') + 1:] if ')' in line else ''
            for t in B.TOKEN.findall(quoted.sub('""', line)):
                n += 1 if t == name or t.endswith('.' + name) else 0
    return n


def ref(name):
    """A value use of `name`, with the same alias prefix a call may carry."""
    return re.compile(r'(?<![A-Za-z_0-9.])(?:[A-Za-z_0-9]+\.)*' + re.escape(name) + r'(?![A-Za-z_0-9.])')


def plan(cs, files, max_uses):
    refs, defs = B.refcounts(cs), B.defcounts(cs)
    subs, dead, skipped = {}, [], []
    for f in files:
        path = B.path_of(f)
        for name, body, _ in constants(cs[path]):
            hits, per = uses(cs, name)
            local = per.get(path, 0)
            # a mnemonic defined in two files is still inlinable when EVERY reference to
            # the name is a call inside this file: a local def wins at its own call sites
            if defs[name] != 1 and not (hits == local and refs[name] == hits):
                skipped.append((f, name, 'name not unique'))
                continue
            if not refs[name]:
                dead.append((f, name))
                continue
            total = hits + mentions(cs, name)
            if total > max_uses:
                skipped.append((f, name, 'used %d times' % total))
            elif literal(body) or hits == local:
                # a non-literal body names its module's defs, so it may only travel
                # inside the file that defines them
                subs.setdefault(path, {})[name] = (body, literal(body))
    return subs, dead, skipped


def _sub(text, table, everywhere):
    out = []
    # re.split KEEPS every character: a lone `"` in a char literal (`case '"':`) is not
    # the start of a string, and a scan that drops unmatched quotes deletes it.
    for text in re.split(r'("(?:[^"\\]|\\.)*")', text):
        if text.startswith('"') and text.endswith('"') and len(text) > 1:
            out.append(text)
            continue
        for name, (body, portable) in table.items():
            if portable or everywhere:
                text = ref(name).sub(lambda mm, b=body: b, text)
        out.append(text)
    return ''.join(out)


def bare_sub(line, table, everywhere):
    """Substitute the VALUE uses too, outside quoted strings.

    A zero-arg def is auto-applied, so `Tr.emit(CALL_ALLOC, ...)` reaches the same
    number a call would; those sites are why 160 constants still had a name. The
    literal must not land inside a string, where a row table spells a name.

    A BINDER DEFINES ITS NAME. `H1 : Unit <- row(...)` is a do-block binder, not a use
    of a constant called `H1()`; substituting it turns the binder into a string literal
    and the file stops parsing. Only the right of the `<-` is an expression.
    """
    m = re.match(r'^(\s*[A-Za-z_0-9.]+\s*:[^<]*<-)(.*)$', line)
    if m:
        return m.group(1) + _sub(m.group(2), table, everywhere)
    if re.match(r'^\s*[A-Za-z_0-9.]+\s*:', line):
        return line
    return _sub(line, table, everywhere)


def table_sub(line, table, everywhere):
    # a body may itself call another table entry (va.uvm_base_osx -> va.low_size),
    # so the table is applied to fixpoint rather than once
    for _ in range(len(table) + 1):
        prev = line
        for name, (body, portable) in table.items():
            if not (portable or everywhere):
                continue
            line = call(name).sub(lambda m, b=body: b, line)
        line = bare_sub(line, table, everywhere)
        if line == prev:
            break
    return line


def sub_calls(text, table, everywhere=True):
    # THE NAME IN A DEF HEADER IS A DEFINITION, NOT A CALL SITE: `PAGESIZE_LINUX` is
    # defined in two files, so a portable table would rewrite the other's `def NAME()`.
    # Its BODY, though, is an ordinary expression and must still be substituted.
    out = []
    for l in text.split('\n'):
        if l.lstrip().startswith('#'):
            out.append(l)
        elif B.DEF.match(l):
            k = l.index(')') + 1
            out.append(l[:k] + table_sub(l[k:], table, everywhere))
        else:
            out.append(table_sub(l, table, everywhere))
    return '\n'.join(out)


def apply_pass(cs, subs, dead):
    # delete first, so a def header is never mistaken for a call site
    for path, table in subs.items():
        for name in table:
            cs[path] = B.strip_def(cs[path], name)
        for p in list(cs):
            cs[p] = sub_calls(cs[p], table, p == path)
    for f, name in dead:
        path = B.path_of(f)
        cs[path] = B.strip_def(cs[path], name)


def main():
    apply = '--apply' in sys.argv
    max_uses = int(next((a.split('=')[1] for a in sys.argv if a.startswith('--max=')), '3'))
    skip = next((a.split('=')[1].split(',') for a in sys.argv if a.startswith('--skip=')), ())
    files = [a for a in sys.argv[1:] if not a.startswith('--')] or B.scope(skip)
    cs = B.corpus()
    while True:
        subs, dead, skipped = plan(cs, files, max_uses)
        if not apply:
            for path, table in sorted(subs.items()):
                for name, (body, portable) in sorted(table.items()):
                    print('%-20s %-42s INLINE %s %s' % (os.path.basename(path), name,
                                                        body, '' if portable else '(local)'))
            for f, name in dead:
                print('%-20s %-42s DEAD' % (f, name))
            for f, name, why in skipped:
                print('%-20s %-42s SKIP %s' % (f, name, why))
            return
        if not subs and not dead:
            break
        apply_pass(cs, subs, dead)
    for p, s in cs.items():
        open(p, 'w', encoding='utf8').write(s)


if __name__ == '__main__':
    main()
