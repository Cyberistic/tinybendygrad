#!/usr/bin/env python3
"""Collapse a def that exactly one call site reaches.

Four shapes, each replaced at its one call site and then deleted:

  (d) an expression body        -> the expression, parameters substituted
  (c) `match b: True -> A, False -> B`   -> `Bool.pick(T, b, A, B)`
  (a) `match m: Some{x} -> x, None -> d` -> `Maybe.default(k, T, m, d)`
  (b) `match m: Some{x} -> f, None -> d` -> `H.when_some(k, j, A, B, m, x => f, d)`

WHAT IS REFUSED, AND WHY. A def with an owned (`+`) parameter is skipped: inlining moves
the value to the call site and a second use would be a move error. A body with a local
binding, a `=>`, or a `match` is skipped -- `match` cannot be a term. A call that spans
lines is skipped. A name with any reference that is not a call is skipped: a value use has
no call site. Every substitution is simultaneous over the parameter set, so an argument that
names another parameter cannot be rewritten twice.

    tools/collapse-1ref.py uop/symbolic.bend              # dry run
    tools/collapse-1ref.py --apply --check uop/symbolic.bend
    tools/collapse-1ref.py --apply --check --tree
"""
import re
import subprocess
import sys

import bendrefs as B

DEF = re.compile(r'^def ([A-Za-z_0-9.]+)\(([^)]*)\)\s*->\s*(.+?):\s*(.*)$')
CALL = re.compile(r'(?<![A-Za-z_0-9.])(?:[A-Za-z_0-9]+\.)*%s\(')
STRING = re.compile(r'"(?:[^"\\]|\\.)*"')
DATA = re.compile(r'^[A-Z][A-Za-z0-9_]*(<.*>)?$|^(U32|U64|I32|I64|F32|F64|Bool|String|Char)$')
DATA_TYPES = {'U32', 'U64', 'I32', 'I64', 'F32', 'F64', 'Bool', 'String', 'Char', 'Nat', 'Unit'}


def kind_of(t):
    """`&1` or `&2` for a type, or None when it cannot be read off the spelling.

    `Maybe<&1, X>` is a Type and `Maybe<&2, X>` is Data -- the kind is written in the
    type, so it is read, never guessed from the capital letter.
    """
    t = t.strip()
    m = re.match(r'Maybe<(&[12]),', t)
    if m:
        return m.group(1)
    m = re.match(r'List<(&[12]),', t)
    if m:
        return m.group(1)
    if t in DATA_TYPES:
        return '&2'
    if '->' in t:
        return '&1'
    return None
EXEMPT = ('tinybendygrad/LAWS/', 'tinybendygrad/LAWS.bend')


def params(args):
    """(name, type, owned) for every parameter, split at depth 0."""
    out, depth, cur = [], 0, ''
    for ch in args + ',':
        if ch == '<':
            depth += 1
        elif ch == '>':
            depth -= 1
        if ch == ',' and depth == 0:
            if cur.strip():
                nm, _, ty = cur.partition(':')
                nm = nm.strip().lstrip('+')
                if nm:
                    out.append((nm, ty.strip(), cur.strip().startswith('+')))
            cur = ''
        else:
            cur += ch
    return out


def body_of(lines):
    """The body lines, with an inline body (`def f(x) -> T: e`) folded into one."""
    head = lines[0]
    inline = DEF.match(head).group(4).strip()
    rest = [l for l in lines[1:] if l.strip()]
    if inline:
        return [inline]
    return [l.strip() for l in rest]


def call_sites(text, name):
    """(line index, start, end, args) for single-line calls of `name`."""
    rx = re.compile(CALL.pattern % re.escape(name))
    out = []
    for i, line in enumerate(text.split('\n')):
        if line.lstrip().startswith('#') or B.DEF.match(line):
            continue
        bare = STRING.sub(lambda m: '"' * len(m.group(0)), line)
        for m in rx.finditer(bare):
            depth, k = 1, m.end()
            while k < len(bare) and depth:
                depth += {'(': 1, ')': -1}.get(bare[k], 0)
                k += 1
            if depth:
                return None  # a call that spans lines: leave it
            out.append((i, m.start(), k, line[m.end():k - 1]))
    return out


def split_args(s):
    out, depth, cur = [], 0, ''
    for ch in s + ',':
        if ch in '<([':
            depth += 1
        elif ch in '>)]':
            depth -= 1
        if ch == ',' and depth == 0:
            out.append(cur.strip())
            cur = ''
        else:
            cur += ch
    return out if out != [''] else []


def sub_params(expr, ps, args):
    """Replace every parameter by its argument, simultaneously and outside strings."""
    table = dict(zip([p[0] for p in ps], args))
    if not table:
        return expr
    rx = re.compile(r'(?<![A-Za-z_0-9.])(' + '|'.join(map(re.escape, table)) + r')(?![A-Za-z_0-9.])')

    def one(chunk):
        return rx.sub(lambda m: '(' + table[m.group(1)] + ')', chunk)

    out = []
    for chunk in re.split(r'("(?:[^"\\]|\\.)*")', expr):
        out.append(chunk if chunk.startswith('"') and len(chunk) > 1 else one(chunk))
    return ''.join(out)


def rewrite(name, ps, ret, body, alias):
    """(shape, spec) or None. `alias` is the file's name for helpers.bend, or None."""
    if len(body) == 1:
        e = body[0]
        if 'match ' in e or '=>' in e or ' = ' in e or ';' in e:
            return None
        return ('expr', e)
    if len(body) == 3 and body[0].startswith('match '):
        scrut = body[0][len('match '):].strip().rstrip(':')
        c1, c2 = body[1], body[2]
        if c1.startswith('case True{}:') and c2.startswith('case False{}:'):
            a = c1.split(':', 1)[1].strip()
            b = c2.split(':', 1)[1].strip()
            k = kind_of(ret)
            if alias and k:
                return ('bool', (k, ret, scrut, a, b))
            return None
        m = re.match(r'case Some\{(\w+)\}:\s*(.*)$', c1)
        if m and c2.startswith('case None{}:'):
            var, arm = m.group(1), m.group(2).strip()
            d = c2.split(':', 1)[1].strip()
            mp = next((t for n, t, o in ps if n == scrut), '')
            km = re.match(r'Maybe<(&[12]),\s*(.+)>$', mp)
            if not km:
                return None
            if arm == var:
                return ('maybe-default', (km.group(1), ret, scrut, d))
            kb = kind_of(ret)
            if alias and kb:
                return ('when-some', (km.group(1), kb, km.group(2), ret, scrut, var, arm, d))
    return None


def alias_of(text):
    """The file's own name for helpers.bend, or None."""
    m = re.search(r'^import\s+\S*helpers\.bend\s+as\s+(\w+)', text, re.M)
    return m.group(1) if m else None


def uses(name, body):
    """How many times `name` appears in the body, outside strings."""
    n = 0
    for chunk in re.split(r'("(?:[^"\\]|\\.)*")', body):
        if chunk.startswith('"') and len(chunk) > 1:
            continue
        n += len(re.findall(r'(?<![A-Za-z_0-9.])' + re.escape(name) + r'(?![A-Za-z_0-9.])', chunk))
    return n


def owned_ok(ps, body):
    """An owned (`+`) parameter may be inlined only if the body consumes it once.

    Inlining happens at the call site, so the value is not moved; what changes is that
    the body's uses now sit there. Two uses of an owned value is a move error either way,
    so one is the condition, not zero.
    """
    return all(uses(n, body) <= 1 for n, _, o in ps if o)


def pick(cs, path, refs, allow=('expr', 'bool', 'maybe-default', 'when-some')):
    """One collapsible def in `path`: (name, line, start, end, expr) or None."""
    text = cs[path]
    alias = alias_of(text)
    for i, j, name, args, lines in B.blocks(text):
        if refs.get(name, 0) != 1 or name == 'main':
            continue
        m = DEF.match(lines[0])
        if not m:
            continue
        ps = params(m.group(2))
        ret = m.group(3).strip()
        body = body_of(lines)
        if not owned_ok(ps, '\n'.join(body)):
            continue
        sites = call_sites(text, name)
        if not sites or len(sites) != 1:
            continue
        li, start, end, argstr = sites[0]
        cargs = split_args(argstr)
        if len(cargs) != len(ps):
            continue
        shape = rewrite(name, ps, ret, body, alias)
        if not shape:
            continue
        kind, spec = shape
        if kind not in allow:
            continue
        if kind == 'expr':
            expr = sub_params(spec, ps, cargs)
        elif kind == 'bool':
            k, t, scrut, a, b = spec
            expr = '%s.if_lazy(%s, %s, %s, u => %s, u => %s)' % (
                alias, k, t, sub_params(scrut, ps, cargs),
                sub_params(a, ps, cargs), sub_params(b, ps, cargs))
        elif kind == 'maybe-default':
            k, t, scrut, d = spec
            expr = 'Maybe.default(%s, %s, %s, %s)' % (
                k, t, sub_params(scrut, ps, cargs), sub_params(d, ps, cargs))
        else:
            k, j, ta, tb, scrut, var, arm, d = spec
            expr = '%s.when_some(%s, %s, %s, %s, %s, %s => %s, %s)' % (
                alias, k, j, ta, tb, sub_params(scrut, ps, cargs), var,
                sub_params(arm, ps, cargs), sub_params(d, ps, cargs))
        return name, li, start, end, expr
    return None


def collapse(cs, path, text, allow=('expr', 'bool', 'maybe-default', 'when-some')):
    """Collapse 1-ref defs in `path` to a fixpoint, recomputing refs after each.

    A callee collapsed before its caller would come back when the caller's ORIGINAL
    body is inlined at the caller's site -- the body still names it. Recomputing the
    counts after every deletion is what makes the order irrelevant.
    """
    cs[path] = text
    changed = []
    for _ in range(2000):
        refs = B.refcounts(cs)
        got = pick(cs, path, refs, allow)
        if not got:
            break
        name, li, start, end, expr = got
        lines = cs[path].split('\n')
        lines[li] = lines[li][:start] + expr + lines[li][end:]
        cs[path] = B.strip_def('\n'.join(lines), name)
        changed.append(name)
    return (cs[path], changed) if changed else (None, [])


def main():
    apply = '--apply' in sys.argv
    check = '--check' in sys.argv
    tree = '--tree' in sys.argv
    files = [a for a in sys.argv[1:] if not a.startswith('--')]
    cs = B.corpus()
    if tree:
        files = [p for p in cs if p.startswith('tinybendygrad/')
                 and not p.startswith(EXEMPT) and not p.endswith('LAWS.bend')]
    total = 0
    for path in files:
        path = B.path_of(path)
        text = cs.get(path) or open(path, encoding='utf8').read()
        done = None
        for allow in (('expr', 'bool', 'maybe-default', 'when-some'), ('expr',)):
            cs[path] = text
            new, changed = collapse(cs, path, text, allow)
            if not new:
                break
            if not apply:
                done = (new, changed)
                break
            open(path, 'w', encoding='utf8').write(new)
            if not check:
                cs[path] = new
                done = (new, changed)
                break
            r = subprocess.run(['bin/bend', path, '--check-only'],
                               capture_output=True, text=True)
            if 'ALL PROOFS CHECK' in r.stdout:
                cs[path] = new
                done = (new, changed)
                break
        if apply and not done:
            open(path, 'w', encoding='utf8').write(text)
            cs[path] = text
            print('%-44s REVERTED' % path)
            continue
        if not done:
            continue
        print('%-44s %d  %s' % (path, len(done[1]), ' '.join(done[1][:6])))
        total += len(done[1])
    print('# %d defs collapsed in %d files' % (total, len(files)))


if __name__ == '__main__':
    main()
