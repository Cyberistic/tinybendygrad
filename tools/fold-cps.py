#!/usr/bin/env python3
"""Fuse a rule's continuation chain into the one def that carries it.

`symbolic.bend` writes each `symbolic.py` lambda as a CHAIN of named defs: a `Maybe`
step becomes `def k(m, ...) -> Maybe`, its continuation another `def`, and the context
(`ar`, `q0`, `base`, `div`, `s`, ...) is spelled out in every one of their parameter
lists.  Ten defs, ten parameter lists, one rule.

A lambda can hold a statement block (`v => / +w = ... / call(...)`), and a lambda
captures its surroundings, so the chain is one def:

    H.when_some(&1, &1, H.I64, Maybe<&1, O.Found>, m, c =>
      +num0 = pc_n(ar, base, O.OpsADD{})
      ...)

The tool inlines each helper of a cluster into its call sites, bottom-up, and the
compiler decides.  A helper is a candidate only when every call to it lies inside the
cluster root's block, so nothing outside can be reached.

    .venv/bin/python .agents/slop/cpsfuse/fuse.py <file> <root> [<root> ...]
    .venv/bin/python .agents/slop/cpsfuse/fuse.py --census <file>
"""
import os
import pathlib
import re
import sys

sys.path.insert(0, 'gates')
sys.path.insert(0, 'tools')
import importlib.util
import bendrefs as B

_spec = importlib.util.spec_from_file_location(
    'c1', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'collapse-1ref.py'))
c1 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(c1)

ROOTS = ['gates', 'tinybendygrad']
CONSUMED = re.compile(r'expected\s*:\s*(\w+)\s*\n\s*-\s*observed\s*:\s*\1\s*\(consumed more than once\)')
LOCATION = re.compile(r'^Location:\s*(\S+)\s*$', re.M)
SOME = re.compile(r'^case Some\{\+?(\w+)\}$')
TRUE = re.compile(r'^case (True\{\}|_)$')
FALSE = re.compile(r'^case (False\{\}|_)$')
NONE = re.compile(r'^case (None\{\}|_)$')
MAYBE = re.compile(r'^Maybe<(&[12]),\s*(.+)>$')
PROTECT = set()
# The helper that applies a thunk at once. `symbolic` calls it `sy_now`; a file that has
# no such helper cannot carry a statement block where an expression is required, and that
# shape is refused rather than spelled with a name the file does not define.
NOW = 'sy_now'


def detect_now(path):
    text = open(path, encoding='utf8').read()
    for cand in ('sy_now', 'now', 'run_thunk', 'force'):
        if re.search(r'^def %s\(' % re.escape(cand), text, re.M):
            return cand
    return None


def drivers():
    """The `.bend` drivers the checks and gates hand to `bin/bend`. They are the other
    callers of the port, and a name they spell stays."""
    seen = set()
    for d in ('checks', 'gates'):
        for q in pathlib.Path(d).glob('*'):
            if q.suffix in ('.py', '.sh'):
                seen.update(re.findall(r'\.agents/slop/[A-Za-z0-9_./-]*\.bend', q.read_text(errors='ignore')))
    # a stray copy of the port names every def there is; it is not a caller
    return [q for q in seen if pathlib.Path(q).is_file() and '/strays/' not in q]


def protect(*roots, skip=None, extra=()):
    """Every name spelled outside the file being folded. A gate or another module calls
    the port by name, so a name they name is the port's surface and stays."""
    files = [os.path.join(d, f) for root in roots for d, _, fs in os.walk(root)
             for f in fs if f.endswith('.bend')]
    for q in files + list(extra):
        q = q if isinstance(q, str) else str(q)
        if not q.endswith('.bend'):
            continue
        if skip and os.path.abspath(q) == os.path.abspath(skip):
            continue
        try:
            h = open(q, encoding='utf8')
        except OSError:
            continue
        with h:
            for n in re.findall(r'[A-Za-z_0-9]+(?:\.[A-Za-z_0-9]+)*', h.read()):
                PROTECT.add(n)
                parts = n.split('.')
                for k in range(1, len(parts)):
                    PROTECT.add('.'.join(parts[k:]))


def compile_err(path):
    import bendlock
    with bendlock.bend_lock():
        r = c1.subprocess.run(['bin/bend', path, '--check-only'],
                              capture_output=True, text=True)
    out = r.stdout + r.stderr
    return None if 'ALL PROOFS CHECK' in out else out


def plus_binder(text, name, where):
    starts = [0] + [k for k, ch in enumerate(text) if ch == '\n']
    for i, j, n, _, _ in B.blocks(text):
        if n != where:
            continue
        a = starts[i]
        b = starts[j] if j < len(starts) else len(text)
        head = text[a:b].find('\n')
        blk = text[a + head:b]
        for pat, rep in (
            (r'case %s <> ' % re.escape(name), 'case +%s <> ' % name),
            (r'(?m)^(\s*)%s\s*=' % re.escape(name), r'\1+%s =' % name),
            (r'\(%s\s*:' % re.escape(name), '(+%s:' % name),
            (r', %s\s*:' % re.escape(name), ', +%s:' % name),
        ):
            new, k = re.subn(pat, rep, blk, count=1)
            if k:
                return text[:a + head] + new + text[b:]
    return None


def arms_of(body):
    """[(pattern-line, [lines])] for a `match` body, or None."""
    if not body or not body[0].lstrip().startswith('match '):
        return None
    arms, cur = [], None
    for line in body[1:]:
        s = line.strip()
        if s.startswith('case '):
            cur = [s, []]
            arms.append(cur)
            # arm text may continue on the head line
            head, _, rest = s.partition(':')
            cur[0] = head.strip()
            if rest.strip():
                cur[1].append(rest.strip())
        elif cur is not None and s:
            cur[1].append(s)
    return arms or None


def lam(lines, col):
    """`x => body` where body is one line, or a block on following lines."""
    if len(lines) == 1:
        return lines[0]
    pad = ' ' * (col + 2)
    return '\n' + '\n'.join(pad + l for l in lines)


def to_expr(blk, args, ret):
    """The def's body as one expression, or None.

    Only the two shapes whose arms are a lambda body are converted: a `Maybe` step and
    a `Bool` test.  A list recursion is a loop, not a continuation, and stays a def.
    """
    body = [l.strip() for l in blk[1:] if l.strip() and not l.strip().startswith('#')]
    if not body:
        return None
    if not body[0].startswith('match '):
        if any(re.match(r'^\+?[A-Za-z_0-9.]+\s*=[^=]', l) for l in body):
            k = c1.kind_of(ret)
            if not k:
                return None
            w = c1.fresh(' '.join(body))
            return None if NOW is None else '%s(%s, %s, %s => %s)' % (NOW, k, ret, w, lam(body, 0))
        return ' '.join(body)
    arms = arms_of(blk[1:])
    if not arms or len(arms) != 2:
        return None
    scrut = body[0][len('match '):].strip().rstrip(':')
    ptypes = {n: t for n, t, _ in c1.params(args)}
    if scrut not in ptypes:
        return None
    k1 = c1.kind_of(ptypes[scrut])
    k2 = c1.kind_of(ret)
    if not k1 or not k2:
        return None
    m = SOME.match(arms[0][0])
    n = NONE.match(arms[1][0])
    if m and n:
        km = MAYBE.match(ptypes[scrut])
        if not km:
            return None
        var = m.group(1)
        a, d = arms[0][1], arms[1][1]
        if len(d) != 1:
            # `when_some`'s default is a value; a default that needs a statement block
            # is a thunk applied at once.
            if NOW is None:
                return None
            d = ['%s(%s, %s, w => %s)' % (NOW, k2, ret, lam(d, 0))]
        # A lambda's parameter is affine and the payload is read however often the arm
        # reads it, so the binder copies once and the arm keeps its own name. A payload
        # that is not Data-kinded refuses the copy, and the compiler says so.
        w = c1.fresh(' '.join(a) + var)
        a = ['+%s = %s' % (var, w)] + a
        var = w
        return 'H.when_some(%s, %s, %s, %s, %s, %s =>%s%s, %s)' % (
            km.group(1), k2, km.group(2), ret, scrut, var,
            ' ' if not lam(a, 0).startswith('\n') else '', lam(a, 0), d[0])
    t = TRUE.match(arms[0][0])
    f = FALSE.match(arms[1][0])
    if t and f:
        a, b = arms[0][1], arms[1][1]
        w = c1.fresh(' '.join(a + b))
        return 'H.if_lazy(%s, %s, %s, %s =>%s%s, %s =>%s%s)' % (
            k2, ret, scrut, w, ' ' if not lam(a, 0).startswith('\n') else '', lam(a, 0),
            w, ' ' if not lam(b, 0).startswith('\n') else '', lam(b, 0))
    return None


def block_of(blk):
    """The body lines with their common indentation removed, comments and all."""
    lines = [l for l in blk[1:] if l.strip()]
    if not lines:
        return None
    ind = min(len(l) - len(l.lstrip()) for l in lines)
    return [l[ind:] for l in lines]


def splice(text, a, b, body):
    """A tail-position call becomes its body: the arm keeps its head and the block
    hangs under it. Only a block that ends the caller's arm is a tail position."""
    got = c1.tail_site(text, a, b)
    if not got:
        return None
    head, _ = got
    lead = len(head) - len(head.lstrip())
    if head.strip() and not head.rstrip().endswith(':'):
        return None
    pad = ' ' * (lead + 2)
    return head.rstrip() + '\n' + '\n'.join(pad + l for l in body)


def sites_of(text, name):
    idx = c1.call_index(text, [name], c1.mask(text))
    return idx.get(name, [])


def unparen(s):
    """`(((x)))` is `x`, so an argument that already carries its own parentheses is
    passed bare and the substitution does not wrap it a second time."""
    s = s.strip()
    while len(s) > 1 and s[0] == '(' and s[-1] == ')':
        depth = 0
        for k, ch in enumerate(s):
            depth += {'(': 1, ')': -1}.get(ch, 0)
            if depth == 0:
                break
        if k != len(s) - 1:
            return s
        s = s[1:-1].strip()
    return s


def tidy(expr):
    """`((x))` is `x`: a pair of parentheses whose whole content is another balanced
    pair carries no grouping and goes. Repeated, because a substitution nests them."""
    out, changed = expr, True
    while changed:
        changed = False
        stack, mat = [], {}
        for k, ch in enumerate(out):
            if ch == '(':
                stack.append(k)
            elif ch == ')' and stack:
                mat[stack.pop()] = k
        drop = set()
        for i, k in mat.items():
            if mat.get(i + 1) == k - 1:
                drop.update((i, k))
        if drop:
            out = ''.join(ch for k, ch in enumerate(out) if k not in drop)
            changed = True
    return out


def reindent(expr, col):
    if '\n' not in expr:
        return expr
    pad = ' ' * (col + 2)
    return expr.replace('\n', '\n' + pad)


def fuse(path, root):
    text = open(path, encoding='utf8').read()
    blk = next((b for b in B.blocks(text) if b[2] == root), None)
    if blk is None:
        print('%-40s NO SUCH DEF' % root)
        return 0
    done, bad = [], set()
    for _ in range(400):
        text = open(path, encoding='utf8').read()
        starts = [0] + [k + 1 for k, ch in enumerate(text) if ch == '\n']
        blk = next((b for b in B.blocks(text) if b[2] == root), None)
        if blk is None:
            break
        lo = starts[blk[0]]
        hi = starts[blk[1]] if blk[1] < len(starts) else len(text)
        m = c1.DEF.match(text[lo:hi].split("\n")[0])
        if m is None:
            break
        args, ret = m.group(2), m.group(3).strip()
        names = [b[2] for b in B.blocks(text) if b[2] != root]
        cand = []
        for n in names:
            if n in bad or n in PROTECT:
                continue
            ss = sites_of(text, n)
            if ss and all(lo <= a < hi for a, _, _ in ss):
                cand.append((n, ss))
        if not cand:
            break
        # bottom-up: prefer a helper that calls no other candidate
        cset = {n for n, _ in cand}
        progressed = False
        for name, ss in sorted(cand, key=lambda x: -len(x[1])):
            nb = next(b for b in B.blocks(text) if b[2] == name)
            t0 = starts[nb[0]]
            t1 = starts[nb[1]] if nb[1] < len(starts) else len(text)
            nm = c1.DEF.match(text[t0:t1].split("\n")[0])
            if nm is None:
                bad.add(name)
                continue
            nb_args, nb_ret = nm.group(2), nm.group(3).strip()
            expr = to_expr(nb[4], nb_args, nb_ret)
            body = block_of(nb[4])
            if expr is None and body and all(c1.tail_site(text, a, b) for a, b, _ in ss):
                prev = text
                for a, b, _ in reversed(ss):
                    sp = splice(prev, a, b, body)
                    if sp is None:
                        break
                    prev = prev[:a] + sp + prev[b:]
                else:
                    new = B.strip_def(prev, name)
                    open(path, 'w', encoding='utf8').write(new)
                    err = compile_err(path)
                    for _ in range(4):
                        if err is None:
                            break
                        mm = CONSUMED.search(err)
                        if not mm:
                            break
                        loc = LOCATION.search(err)
                        fixed = plus_binder(open(path, encoding='utf8').read(),
                                            mm.group(1), loc.group(1) if loc else root)
                        if not fixed:
                            break
                        open(path, 'w', encoding='utf8').write(fixed)
                        err = compile_err(path)
                    if err is None:
                        done.append(name)
                        progressed = True
                        break
                    open(path, 'w', encoding='utf8').write(text)
                bad.add(name)
                continue
            if expr is None:
                bad.add(name)
                continue
            ps = c1.params(nb_args)
            # rewrite from the last site back
            prev = text
            for a, b, argstr in reversed(ss):
                cargs = [unparen(a) for a in c1.split_args(argstr)]
                if len(cargs) != len(ps):
                    break
                col = a - (text.rfind('\n', 0, a) + 1)
                prev = prev[:a] + reindent(tidy(c1.sub_params(expr, ps, cargs)), col) + prev[b:]
            else:
                new = B.strip_def(prev, name)
                open(path, 'w', encoding='utf8').write(new)
                err = compile_err(path)
                for _ in range(4):
                    if err is None:
                        break
                    mm = CONSUMED.search(err)
                    if not mm:
                        break
                    loc = LOCATION.search(err)
                    fixed = plus_binder(open(path, encoding='utf8').read(),
                                        mm.group(1), loc.group(1) if loc else root)
                    if not fixed:
                        break
                    open(path, 'w', encoding='utf8').write(fixed)
                    err = compile_err(path)
                if err is None:
                    done.append(name)
                    progressed = True
                    break
                open(path, 'w', encoding='utf8').write(text)
                bad.add(name)
        if not progressed:
            break
    print('%-40s %2d  %s' % (root, len(done), ' '.join(done)))
    return len(done)


def has_private(path, root):
    """Does any other def live entirely inside `root`'s block?"""
    text = open(path, encoding='utf8').read()
    starts = [0] + [k + 1 for k, ch in enumerate(text) if ch == '\n']
    blocks = list(B.blocks(text))
    blk = next((b for b in blocks if b[2] == root), None)
    if blk is None:
        return False
    lo, hi = starts[blk[0]], starts[blk[1]] if blk[1] < len(starts) else len(text)
    idx = c1.call_index(text, [b[2] for b in blocks], c1.mask(text))
    for b in blocks:
        ss = idx.get(b[2]) or []
        if b[2] != root and ss and all(lo <= a < hi for a, _, _ in ss):
            return True
    return False


def roots_from(path, entry):
    """The names `entry` calls: one per rule, and each one's helpers are its cluster."""
    text = open(path, encoding='utf8').read()
    blk = next(b for b in B.blocks(text) if b[2] == entry)
    names = [b[2] for b in B.blocks(text)]
    got = c1.call_index('\n'.join(blk[4]), names, c1.mask('\n'.join(blk[4])))
    return [n for n in names if n in got]


def configure(argv):
    """`--roots=a,b` and `--now=NAME`; the roots are what a name may be protected by."""
    global ROOTS, NOW
    for a in argv:
        if a.startswith('--roots='):
            ROOTS = [x for x in a.split('=', 1)[1].split(',') if x]
        if a.startswith('--now='):
            NOW = a.split('=', 1)[1]


if __name__ == '__main__':
    configure(sys.argv)
    if '--all' in sys.argv:
        path = sys.argv[1]
        NOW = detect_now(path)
        protect(*ROOTS, skip=path, extra=drivers())
        total = 0
        for _ in range(4):
            text = open(path, encoding='utf8').read()
            todo = [b[2] for b in B.blocks(text)]
            moved = 0
            for root in todo:
                if has_private(path, root):
                    moved += fuse(path, root)
            total += moved
            if not moved:
                break
        print('# %d defs fused away' % total)
        sys.exit(0)
    if '--from' in sys.argv:
        path = sys.argv[1]
        NOW = detect_now(path)
        seen, todo = set(), []
        for entry in sys.argv[sys.argv.index('--from') + 1:]:
            for root in roots_from(path, entry):
                if root not in seen:
                    seen.add(root)
                    todo.append(root)
        total = 0
        for root in todo:
            if has_private(path, root):
                total += fuse(path, root)
        print('# %d defs fused away' % total)
        sys.exit(0)
    if '--census' in sys.argv:
        text = open(sys.argv[-1], encoding='utf8').read()
        groups = {}
        for i, j, n, a, blk in B.blocks(text):
            groups.setdefault(n.split('.')[0], []).append(n)
        for k, v in sorted(groups.items(), key=lambda x: -len(x[1])):
            if len(v) > 2:
                print('%3d %s' % (len(v), k))
        sys.exit(0)
    path = sys.argv[1]
    NOW = detect_now(path)
    protect(*ROOTS, skip=path, extra=drivers())
    total = 0
    for root in [a for a in sys.argv[2:] if not a.startswith('--')]:
        total += fuse(path, root)
    print('# %d defs fused away' % total)
