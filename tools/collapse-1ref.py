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
    tools/collapse-1ref.py --owned --apply --check uop/symbolic.bend

`--owned` lifts the refusal, which is what the two uop files that are all `+x, +u`
parameter lists need: a def whose parameter is `+` inlines when its body uses that
parameter once, and otherwise when every argument it would duplicate names a `+`
binder in the caller. `owned_ok` asks the first question, `args_ok` the second, and
`--check` is what decides: a wrong answer does not compile.
"""
import collections
import re
import subprocess
import sys

sys.path.insert(0, 'gates')
sys.path.insert(0, 'tools')
import bendrefs as B

DEF = re.compile(r'^def ([A-Za-z_0-9.]+)\(([^)]*)\)\s*->\s*(.+?):\s*(.*)$')
CALL = re.compile(r'(?<![A-Za-z_0-9.])(?:[A-Za-z_0-9]+\.)*%s\(')
STRING = re.compile(r'"(?:[^"\\]|\\.)*"')
DATA = re.compile(r'^[A-Z][A-Za-z0-9_]*(<.*>)?$|^[A-Z][A-Za-z0-9_]*\.[A-Z][A-Za-z0-9_]*$'
                  r'|^(U32|U64|I32|I64|F32|F64|Bool|String|Char)$')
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


CALL_ANY = re.compile(r'(?<![A-Za-z_0-9.])((?:[A-Za-z_0-9]+\.)*[A-Za-z_0-9]+)\(')


def call_sites(text, name):
    """(line index, start, end, args) for single-line calls of `name`."""
    return call_index(text, {name}).get(name, [])


def call_index(text, names):
    """name -> its call sites, in one pass over `text`.

    `pick` asks this of every candidate on every step of a fixpoint, so a regex per
    name per step is the whole cost of a collapse; one pass answers all of them. A call
    whose parentheses do not close on its own line yields `None` and is skipped.
    """
    out = {}
    for i, line in enumerate(text.split('\n')):
        if line.lstrip().startswith('#'):
            continue
        if B.DEF.match(line):
            # blank the signature, keeping every offset: an inline body's calls count,
            # the def's own name in its header does not.
            k = line.find(':', line.index(')') + 1)
            line = ' ' * (k + 1) + line[k + 1:] if k >= 0 else ' ' * len(line)
        bare = STRING.sub(lambda m: '"' * len(m.group(0)), line)
        for m in CALL_ANY.finditer(bare):
            name = m.group(1)
            if name not in names:
                continue
            depth, k = 1, m.end()
            while k < len(bare) and depth:
                depth += {'(': 1, ')': -1}.get(bare[k], 0)
                k += 1
            out.setdefault(name, []).append(
                None if depth else (i, m.start(), k, line[m.end():k - 1]))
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
    BARE = re.compile(r'^[A-Za-z_0-9.]+$')

    def one(chunk):
        # A bare name needs no parentheses, and in a `match` scrutinee they are fatal:
        # `match (k):` is a parenthesised term, not a binder.
        return rx.sub(lambda m: table[m.group(1)] if BARE.match(table[m.group(1)])
                      else '(' + table[m.group(1)] + ')', chunk)

    out = []
    for chunk in re.split(r'("(?:[^"\\]|\\.)*")', expr):
        out.append(chunk if chunk.startswith('"') and len(chunk) > 1 else one(chunk))
    return ''.join(out)


def arm(line):
    """The expression after `case ...:`, or None when the arm is not one line."""
    m = re.match(r'case (?:True\{\}|False\{\}|None\{\}|Some\{[^}]*\}|_)\s*:\s*(\S.*)$', line)
    return m.group(1).strip() if m else None


def truthy(line):
    return line.lstrip().startswith('case True{}:')


def falsy(line):
    """`False{}` and `_` are the same arm. A two-arm match with `_` second is a Bool
    match when the first arm is `True{}`, and a `Maybe` match when it is `Some{..}`."""
    s = line.lstrip()
    return s.startswith('case False{}:') or s.startswith('case None{}:') or s.startswith('case _:')


def rewrite(name, ps, ret, body, alias):
    """(shape, spec) or None. `alias` is the file's name for helpers.bend, or None."""
    if len(body) == 1:
        e = body[0]
        if 'match ' in e or '=>' in e or ' = ' in e or ';' in e or ctor_term(e):
            return None
        return ('expr', e)
    if len(body) == 3 and body[0].startswith('match '):
        scrut = body[0][len('match '):].strip().rstrip(':')
        c1, c2 = body[1], body[2]
        k = kind_of(ret)
        a, b, d = arm(c1), arm(c2), arm(c2)
        if truthy(c1) and falsy(c2) and a is not None and b is not None:
            if alias and k:
                return ('bool', (k, ret, scrut, a, b))
            return None
        m = re.match(r'case Some\{(\w+)\}:\s*(.*)$', c1)
        mp = next((t for n, t, o in ps if n == scrut), '')
        km = re.match(r'Maybe<(&[12]),\s*(.+)>$', mp)
        if m and falsy(c2) and km and d is not None:
            var, got = m.group(1), m.group(2).strip()
            if got == var:
                return ('maybe-default', (km.group(1), ret, scrut, d))
            if alias and k:
                return ('when-some', (km.group(1), k, km.group(2), ret, scrut, var, got, d))
    return None


def alias_of(text):
    """The file's own name for helpers.bend, or None."""
    m = re.search(r'^import\s+\S*helpers\.bend\s+as\s+(\w+)', text, re.M)
    return m.group(1) if m else None


class Counts:
    """`bendrefs.refcounts`, split so a collapse rescans only the file it edits.

    A fixpoint collapses ~600 defs and each step needs fresh counts; recomputing them
    over the whole corpus per step costs minutes. Every other file is frozen, so its
    token counts are taken once, and only `path` is rescanned after each deletion.
    """

    def __init__(self, cs, path):
        self.names = B.defcounts(cs)
        self.path = path
        self.base = self.tokens({p: s for p, s in cs.items() if p != path})

    def tokens(self, files):
        out = collections.Counter()
        for src in files.values():
            for line in src.split('\n'):
                if line.lstrip().startswith('#'):
                    continue
                if B.DEF.match(line):
                    line = line[line.index(')') + 1:]
                out.update(B.TOKEN.findall(line))
        return out

    def __call__(self, text):
        tok = self.base.copy()
        tok.update(self.tokens({self.path: text}))
        out = collections.Counter()
        for name, n in tok.items():
            if name in self.names:
                out[name] += n
            parts = name.split('.')
            for k in range(1, len(parts)):
                suffix = '.'.join(parts[k:])
                if suffix in self.names:
                    out[suffix] += n
        return out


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


def affine_ok(ps, body):
    """An affine parameter must be consumed exactly as often as it was before.

    `match b: case True{}: q; case False{}: U32.add(q, 1)` uses `q` once per branch, which
    is one use. Inline it into `Bool.pick`'s two thunks and the checker sees two, because
    it counts statically and the branches are now functions -- so `q`'s ARGUMENT, a value
    the caller built once, would be built twice. The condition is therefore on the
    parameter, not on the branches: at most one textual use.
    """
    return all(uses(n, body) <= 1 for n, _, o in ps if not o)


def plus_bound(lines):
    """Every name the block binds `+`: a parameter, a let, or a case binder."""
    return set(re.findall(r'\+\s*([A-Za-z_0-9]+)', '\n'.join(lines)))


def args_ok(blocks, line, ps, cargs, body):
    """May the body be inlined at this site even though a `+` parameter repeats?

    A repeated parameter is a value used twice, and the call site decides whether that
    is legal: `x` bound `+` in the caller may be copied, a length-one body use needs no
    check at all, and a literal is its own copy. Anything else -- a compound argument
    naming a name the caller does not hold `+` -- is refused here and left to `--check`.
    """
    site = next((b for b in blocks if b[0] <= line < b[1]), None)
    if not site:
        return False
    have = plus_bound(site[4])
    for (nm, _, owned), a in zip(ps, cargs):
        if not owned or uses(nm, body) <= 1:
            continue
        names = [n for n in re.findall(r'[A-Za-z_0-9]+', STRING.sub('""', a))]
        if not names:
            continue
        if not set(names) <= have:
            return False
    return True


def fresh(text, base='w'):
    """A binder name that `text` does not use. `--owned` inlines into bodies with
    parameters named `u`, and a thunk binder `u =>` would shadow them."""
    n = 0
    while re.search(r'(?<![A-Za-z_0-9])%s%d(?![A-Za-z_0-9])' % (base, n), text):
        n += 1
    return '%s%d' % (base, n)


def binds(body, name):
    """Does `body` bind `name`? A merge moves a body under a caller's binders."""
    return bool(re.search(r'\+\s*%s\s*=' % re.escape(name), body)
                or re.search(r'(?<![A-Za-z_0-9.])%s\s*=>' % re.escape(name), body)
                or re.search(r'case [^:]*?[{(][^:]*?(?<![A-Za-z_0-9.])%s(?![A-Za-z_0-9])'
                             % re.escape(name), body))


def one_scrutinee(line):
    """Is this `match` header's scrutinee list safe to keep on one line?

    `match a b:` takes one pattern per scrutinee. A substituted scrutinee is a
    parenthesised expression, and `match (f x) (g y):` no longer parses as two -- so a
    merge into a multi-scrutinee match is refused, not attempted.
    """
    h = line.strip()
    if not h.startswith('match '):
        return True
    depth = 0
    for ch in h[len('match '):].rstrip(':'):
        depth += {'(': 1, '[': 1, '{': 1, ')': -1, ']': -1, '}': -1}.get(ch, 0)
        if ch == ' ' and depth == 0:
            return False
    return True


def scrutinee_ok(site, ps, body, cargs):
    """A `match` scrutinises a parameter, never a computed value or a local binder.

    Moving a body under a caller substitutes its parameters, so a scrutinee that WAS a
    parameter becomes whatever the caller passed. It stays a scrutinee only if that is a
    bare name that the CALLER holds as a parameter: `+k = ...` followed by `match k:` is
    treated as a local binder and refused by the checker as well.
    """
    m = DEF.match(site[4][0])
    params_here = {p for p, _, _ in params(m.group(2))} if m else set()
    args = dict(zip([p[0] for p in ps], cargs))
    for line in body.split('\n'):
        h = line.strip()
        if not h.startswith('match '):
            continue
        s = h[len('match '):].rstrip(':').strip()
        if s not in args:
            continue
        if args[s] not in params_here:
            return False
    return True


BUILTIN_CTOR = {'Some', 'None', 'True', 'False', 'Nil', 'Tuple', 'Cons', 'Ok', 'Err'}


def ctor_term(body):
    """Is the body a bare user `Type{..}`? Moved into a `let` its type arguments cannot
    be inferred -- `def f() -> Cgx: Cgx{..}` infers from the return type, `+c = Cgx{..}`
    does not. One kept def is cheaper than an annotation, and the builtin constructors
    are polymorphic in a way that always infers.
    """
    b = body.strip()
    m = re.match(r'^([A-Z][A-Za-z_0-9]*)\s*\{', b)
    return bool(m) and '\n' not in b and m.group(1) not in BUILTIN_CTOR


def pick_merge(cs, path, refs, owned=False):
    """A 1-call def whose call is a TAIL position in the caller: (rec) or None.

    The expression inliner cannot reach these -- a body with a `match` or a local
    binding is not a term -- but a body position can hold one. Two positions qualify:
    the caller's whole body (`def A(x) -> R: B(x)`), and the end of a `case` arm
    (`case True{}: B(x)`), which is a body position already.

    `B` is deleted and the caller keeps its name and takes `B`'s body. What makes this
    legal is what `rewrite` refuses: the scrutinee and constructor refusals below are
    the language's, and `cap` refuses a merge whose moved body would see a name the
    caller binds.
    """
    text = cs[path]
    allb = list(B.blocks(text))
    lines = text.split('\n')
    bmap = {b[2]: b for b in allb}
    index = call_index(text, {b[2] for b in allb if refs.get(b[2], 0) == 1})
    for name, sites in index.items():
        if len(sites) != 1 or not sites[0]:
            continue
        li, start, end, argstr = sites[0]
        head = lines[li][:start]
        if lines[li][end:].strip():
            continue
        if head.strip() and not head.rstrip().endswith(':'):
            continue
        if name not in bmap:
            continue
        site = next((b for b in allb if b[0] <= li < b[1]), None)
        if not site:
            continue
        bi, bj, _, bargs, blines = bmap[name]
        m = DEF.match(blines[0])
        if not m:
            continue
        ps = params(m.group(2))
        cargs = split_args(argstr)
        if len(cargs) != len(ps) or not ps:
            continue
        raw = [blines[k] for k in range(1, len(blines)) if blines[k].strip()]
        if not raw:
            continue
        btxt = '\n'.join(raw)
        if not one_scrutinee(raw[0]) or not scrutinee_ok(site, ps, btxt, cargs):
            continue
        if ctor_term(btxt):
            continue
        if not affine_ok(ps, btxt):
            continue
        if not owned_ok(ps, btxt) and not (owned and args_ok(allb, li, ps, cargs, btxt)):
            continue
        if any(binds(btxt, n) for c in cargs
               for n in re.findall(r'[A-Za-z_0-9]+', STRING.sub('""', c))):
            continue
        cap = plus_bound(site[4]) - {p for p, _, _ in ps}
        if any(re.search(r'(?<![A-Za-z_0-9.])%s(?![A-Za-z_0-9])' % re.escape(n), btxt)
               for n in cap):
            continue
        ib = len(raw[0]) - len(raw[0].lstrip())
        expr = sub_params(raw[0].lstrip(), ps, cargs) + ''.join(
            '\n' + ' ' * start + sub_params(r[ib:], ps, cargs) for r in raw[1:])
        prefix = head if not head.strip() else head.rstrip() + '\n' + ' ' * start
        return name, li, 0, end, prefix + expr
    return None


def pick(cs, path, refs, allow=('expr', 'bool', 'maybe-default', 'when-some'), owned=False):
    """One collapsible def in `path`: (name, line, start, end, expr) or None."""
    text = cs[path]
    alias = alias_of(text)
    allb = list(B.blocks(text))
    blocks = [b for b in allb if b[2] != 'main' and refs.get(b[2], 0) == 1]
    sites = call_index(text, {b[2] for b in blocks})
    for i, j, name, args, lines in blocks:
        m = DEF.match(lines[0])
        if not m:
            continue
        ps = params(m.group(2))
        ret = m.group(3).strip()
        body = body_of(lines)
        site = sites.get(name) or [None]
        if len(site) != 1 or not site[0]:
            continue
        li, start, end, argstr = site[0]
        cargs = split_args(argstr)
        if len(cargs) != len(ps):
            continue
        btxt = '\n'.join(body)
        if not affine_ok(ps, btxt):
            continue
        if not owned_ok(ps, btxt) and not (owned and args_ok(allb, li, ps, cargs, btxt)):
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
            w = fresh(btxt + ' ' + argstr)
            expr = '%s.if_lazy(%s, %s, %s, %s => %s, %s => %s)' % (
                alias, k, t, sub_params(scrut, ps, cargs), w,
                sub_params(a, ps, cargs), w, sub_params(b, ps, cargs))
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


def collapse(cs, path, text, allow=('expr', 'bool', 'maybe-default', 'when-some'),
             owned=False, chunk=0, merge=False):
    """Collapse 1-ref defs in `path` to a fixpoint, recomputing refs after each.

    A callee collapsed before its caller would come back when the caller's ORIGINAL
    body is inlined at the caller's site -- the body still names it. Recomputing the
    counts after every deletion is what makes the order irrelevant.

    `chunk` compiles after that many deletions and keeps only the ones that check: a
    failing batch is replayed one at a time, and the members that do not check are
    refused for the rest of the run. A whole file that fails reverts ALL of its
    collapses, and one bad inline in 62 is not a reason to drop the other 61 -- some
    bodies type-check only where they were written.
    """
    cs[path] = text
    done, refused, batch = [], set(), []
    counts = Counts(cs, path)

    def apply(rec):
        name, li, start, end, expr = rec
        lines = cs[path].split('\n')
        lines[li] = lines[li][:start] + expr + lines[li][end:]
        cs[path] = B.strip_def('\n'.join(lines), name)

    def keep(rec):
        prev = cs[path]
        apply(rec)
        open(path, 'w', encoding='utf8').write(cs[path])
        if compile_ok(path):
            done.append(rec[0])
        else:
            cs[path] = prev
            refused.add(rec[0])

    def verify(snap):
        open(path, 'w', encoding='utf8').write(cs[path])
        if compile_ok(path):
            done.extend(r[0] for r in batch)
        else:
            cs[path] = snap
            for rec in batch:
                keep(rec)
        open(path, 'w', encoding='utf8').write(cs[path])
        return cs[path]

    snap = text
    for _ in range(4000):
        refs = counts(cs[path])
        for name in refused:
            refs[name] = 0
        got = pick(cs, path, refs, allow, owned)
        if not got and merge:
            got = pick_merge(cs, path, refs, owned)
        if not got:
            break
        if not chunk:
            apply(got)
            done.append(got[0])
            continue
        batch.append(got)
        apply(got)
        if len(batch) >= chunk:
            snap = verify(snap)
            batch = []
    if chunk and batch:
        verify(snap)
    return (cs[path], done) if done else (None, [])


def compile_ok(path):
    """Does `path` still check? The lock is per invocation, not per run."""
    import bendlock
    with bendlock.bend_lock():
        r = subprocess.run(['bin/bend', path, '--check-only'],
                           capture_output=True, text=True)
    return 'ALL PROOFS CHECK' in r.stdout


def main():
    apply = '--apply' in sys.argv
    check = '--check' in sys.argv
    tree = '--tree' in sys.argv
    owned = '--owned' in sys.argv
    merge = '--merge' in sys.argv
    chunk = 1 if '--one' in sys.argv else next(
        (int(a.split('=')[1]) for a in sys.argv if a.startswith('--chunk=')), 0)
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
            new, changed = collapse(cs, path, text, allow, owned, chunk if apply else 0, merge)
            if not new:
                break
            if not apply:
                done = (new, changed)
                break
            open(path, 'w', encoding='utf8').write(new)
            if not check or chunk:
                cs[path] = new
                done = (new, changed)
                break
            if compile_ok(path):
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
