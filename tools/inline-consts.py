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
    return re.compile(r'(?<![A-Za-z_0-9.])(?:[A-Za-z_0-9]+\.)*' + re.escape(name) + r'\(\)')





def plan(cs, files, max_uses):
    refs, defs, calls = B.refcounts(cs), B.defcounts(cs), B.callcounts(cs)
    subs, dead, skipped = {}, [], []
    for f in files:
        path = B.path_of(f)
        for name, body, _ in constants(cs[path]):
            local = calls[path][name]
            hits = sum(c[name] for c in calls.values())
            # a mnemonic defined in two files is still inlinable when EVERY reference to
            # the name is a call inside this file: a local def wins at its own call sites
            if defs[name] != 1 and not (hits == local and refs[name] == hits):
                skipped.append((f, name, 'name not unique'))
                continue
            if not refs[name]:
                dead.append((f, name))
            elif refs[name] - hits:
                skipped.append((f, name, 'bare reference'))
            elif hits > max_uses:
                skipped.append((f, name, 'used %d times' % hits))
            elif literal(body) or hits == local:
                # a non-literal body names its module's defs, so it may only travel
                # inside the file that defines them
                subs.setdefault(path, {})[name] = (body, literal(body))
    return subs, dead, skipped


def table_sub(line, table, everywhere):
    # a body may itself call another table entry (va.uvm_base_osx -> va.low_size),
    # so the table is applied to fixpoint rather than once
    for _ in range(len(table) + 1):
        prev = line
        for name, (body, portable) in table.items():
            if not (portable or everywhere):
                continue
            line = call(name).sub(lambda m, b=body: b, line)
        if line == prev:
            break
    return line


def sub_calls(text, table, everywhere=True):
    return '\n'.join(l if l.lstrip().startswith('#') else table_sub(l, table, everywhere)
                     for l in text.split('\n'))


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
