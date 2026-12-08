#!/usr/bin/env python3
"""Collapse a def that exactly one call site reaches.

Four shapes, each replaced at its one call site and then deleted:

  (d) an expression body                 -> the expression, parameters substituted
  (c) `match b: True -> A, False -> B`   -> `<H>.if_lazy(kind, T, b, u => A, u => B)`
  (a) `match m: Some{x} -> x, None -> d` -> `Maybe.default(k, T, m, d)`
  (b) `match m: Some{x} -> f, None -> d` -> `<H>.when_some(k, j, A, B, m, x => f, d)`

and a fifth position the expression inliner cannot reach:

  (e) a body with a `match` or a binding chain, called in TAIL position
      (the caller's whole body, or the end of a `case` arm) -> the body moves there

WHAT IS REFUSED, AND WHY. A `+` parameter inlines when the body consumes it once, or
under `--owned` when every argument it would duplicate names a `+` binder in the caller.
A body with a `match` or a local binding is not a term, so only a tail position takes it.
A name with any reference that is not a call is refused: a value use has no call site.
Every substitution is simultaneous over the parameter set, so an argument that names
another parameter cannot be rewritten twice.

V2, AND WHAT IT UNLOCKED. A call site is an ABSOLUTE OFFSET PAIR over a masked copy of
the whole file, so a call whose parentheses close on another line is a call site, not a
refusal -- that alone was most of the 1,721 "other_1ref" census. A body that wraps one
expression over several lines is joined when none of its lines is a `case`, a `match`, a
binding or a lambda. A `match` body is split into ARMS, so an arm that wraps is still an
arm. What stays refused is what the language refuses.

    tools/collapse-1ref.py uop/symbolic.bend              # dry run
    tools/collapse-1ref.py --apply --check uop/symbolic.bend
    tools/collapse-1ref.py --owned --merge --apply --check --chunk=64 --tree

`--chunk=N` compiles after N collapses and replays a failing batch one at a time, so one
unsound inline costs itself and not the other 63.
"""
import bisect
import collections
import re
import subprocess
import sys

sys.path.insert(0, 'gates')
sys.path.insert(0, 'tools')
import bendrefs as B

DEF = re.compile(r'^def ([A-Za-z_0-9.]+)\(([^)]*)\)\s*->\s*(.+?):\s*(.*)$')
CALL_ANY = re.compile(r'(?<![A-Za-z_0-9.])((?:[A-Za-z_0-9]+\.)*[A-Za-z_0-9]+)\(')
STRING = re.compile(r'"(?:[^"\\]|\\.)*"')
DATA_TYPES = {'U32', 'U64', 'I32', 'I64', 'F32', 'F64', 'Bool', 'String', 'Char', 'Nat', 'Unit'}
EXEMPT = ('tinybendygrad/LAWS/', 'tinybendygrad/LAWS.bend')
BUILTIN_CTOR = {'Some', 'None', 'True', 'False', 'Nil', 'Tuple', 'Cons', 'Ok', 'Err'}
BARE = re.compile(r'^[A-Za-z_0-9.]+$')


def kind_of(t):
    """`&1` or `&2` for a type, or None when it cannot be read off the spelling.

    `Maybe<&1, X>` is a Type and `Maybe<&2, X>` is Data -- the kind is written in the
    type, so it is read, never guessed from the capital letter.
    """
    t = t.strip()
    for head in ('Maybe', 'List'):
        m = re.match(r'%s<(&[12]),' % head, t)
        if m:
            return m.group(1)
    if t in DATA_TYPES:
        return '&2'
    if '->' in t:
        return '&1'
    return None


def params(args):
    """(name, type, owned) for every parameter, split at depth 0."""
    out, depth, cur = [], 0, ''
    for ch in args + ',':
        if ch in '<([':
            depth += 1
        elif ch in '>)]':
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


def mask(text):
    """`text` with comments, string bodies and def signatures blanked, length kept.

    A byte offset into the mask is a byte offset into `text`, which is what lets one
    pass find every call site -- including one whose parentheses close on a later line --
    without being fooled by a `f(` inside a comment, a row label, or a def header.
    """
    out = []
    for line in text.split('\n'):
        stripped = line.lstrip()
        if stripped.startswith('#'):
            out.append(' ' * len(line))
            continue
        m = B.DEF.match(line)
        if m:
            k = line.find(':', line.find(')') + 1)
            line = ' ' * (k + 1) + line[k + 1:] if k >= 0 else ' ' * len(line)
        out.append(STRING.sub(lambda mm: '"' + ' ' * (len(mm.group(0)) - 2) + '"', line))
    return '\n'.join(out)


def line_index(text):
    return [i for i, ch in enumerate(text) if ch == '\n']


def line_of(text, off, starts=None):
    starts = starts if starts is not None else line_index(text)
    return bisect.bisect_right(starts, off - 1) if off else 0


def call_index(text, names, masked=None):
    """name -> [(start, end, args)] as ABSOLUTE offsets over `text`."""
    m = masked if masked is not None else mask(text)
    out = {}
    for mm in CALL_ANY.finditer(m):
        name = mm.group(1)
        if name not in names:
            continue
        depth, k = 1, mm.end()
        while k < len(m) and depth:
            depth += {'(': 1, ')': -1}.get(m[k], 0)
            k += 1
        if depth:
            continue
        out.setdefault(name, []).append((mm.start(), k, text[mm.end():k - 1]))
    return out


def blocks_of(text):
    return list(B.blocks(text))


def body_of(lines):
    """The body lines, with an inline body (`def f(x) -> T: e`) folded in."""
    inline = DEF.match(lines[0]).group(4).strip()
    if inline:
        return [inline]
    return [l.strip() for l in lines[1:] if l.strip()]


def expr_of(body):
    """One expression from the body lines, or None when it is not one.

    A wrapped call is one expression: `f(` / `  a,` / `  b)` joins to `f( a, b)`. A body
    with a `case`, a `match`, a binding or a lambda is not, and stays refused.
    """
    if not body:
        return None
    for l in body:
        s = l.strip()
        if s.startswith(('case ', 'match ', 'else')) or '=>' in s or ';' in s:
            return None
        if re.match(r'^\+?[A-Za-z_0-9.]+\s*=[^=]', s) or re.match(r'^\+[A-Za-z_0-9.]+', s):
            return None
    return ' '.join(l.strip() for l in body)


def match_arms(body):
    """(scrutinee, [(pattern, [arm lines])]) for a `match` body, or None."""
    if not body or not body[0].startswith('match '):
        return None
    scrut = body[0][len('match '):].strip().rstrip(':')
    arms, cur = [], None
    for l in body[1:]:
        s = l.strip()
        if s.startswith('case '):
            head, _, rest = s.partition(':')
            cur = [head.strip(), [rest.strip()] if rest.strip() else []]
            arms.append(cur)
        elif cur is not None:
            cur[1].append(s)
    return (scrut, [(a[0], a[1]) for a in arms]) if arms else None


def sub_params(expr, ps, args):
    """Replace every parameter by its argument, simultaneously and outside strings."""
    table = dict(zip([p[0] for p in ps], args))
    if not table:
        return expr
    rx = re.compile(r'(?<![A-Za-z_0-9.])(' + '|'.join(map(re.escape, table)) + r')(?![A-Za-z_0-9.])')

    def one(chunk):
        # A bare name needs no parentheses, and in a `match` scrutinee they are fatal:
        # `match (k):` is a parenthesised term, not a binder.
        return rx.sub(lambda m: table[m.group(1)] if BARE.match(table[m.group(1)])
                      else '(' + table[m.group(1)] + ')', chunk)

    return ''.join(chunk if chunk.startswith('"') and len(chunk) > 1 else one(chunk)
                   for chunk in re.split(r'("(?:[^"\\]|\\.)*")', expr))


def rewrite(name, ps, ret, body, alias):
    """(shape, spec) or None. `alias` is the file's name for helpers.bend, or None."""
    e = expr_of(body)
    if e is not None and not ctor_term(e):
        return ('expr', e)
    ma = match_arms(body)
    if not ma or len(ma[1]) != 2:
        return None
    scrut, arms = ma
    (p1, l1), (p2, l2) = arms
    a, b = expr_of(l1), expr_of(l2)
    if a is None or b is None:
        return None
    k = kind_of(ret)
    if p1.startswith('case True{}') and p2.startswith(('case False{}', 'case _')):
        return ('bool', (k, ret, scrut, a, b)) if alias and k else None
    m = re.match(r'case Some\{(\w+)\}', p1)
    mp = next((t for n, t, o in ps if n == scrut), '')
    km = re.match(r'Maybe<(&[12]),\s*(.+)>$', mp)
    if m and p2.startswith(('case None{}', 'case _')) and km:
        var = m.group(1)
        if a == var:
            return ('maybe-default', (km.group(1), ret, scrut, b))
        if alias and k:
            return ('when-some', (km.group(1), k, km.group(2), ret, scrut, var, a, b))
    return None


def alias_of(text):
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
    n = 0
    for chunk in re.split(r'("(?:[^"\\]|\\.)*")', body):
        if chunk.startswith('"') and len(chunk) > 1:
            continue
        n += len(re.findall(r'(?<![A-Za-z_0-9.])' + re.escape(name) + r'(?![A-Za-z_0-9.])', chunk))
    return n


def owned_ok(ps, body):
    """An owned (`+`) parameter may be inlined when the body consumes it once.

    Inlining happens AT the call site, so the value does not move; two uses of an owned
    value is a move error either way, so one is the condition, not zero.
    """
    return all(uses(n, body) <= 1 for n, _, o in ps if o)


def affine_ok(ps, body):
    """A non-owned parameter must be used at most once, for the same reason inverted:
    put it in two thunks and a value the caller built once is built twice."""
    return all(uses(n, body) <= 1 for n, _, o in ps if not o)


def plus_bound(lines):
    return set(re.findall(r'\+\s*([A-Za-z_0-9]+)', '\n'.join(lines)))


def args_ok(allb, li, ps, cargs, body):
    """May a repeated `+` parameter inline here? Only if every argument it duplicates
    names a `+` binder in the caller; anything else is left to `--check`."""
    site = next((b for b in allb if b[0] <= li < b[1]), None)
    if not site:
        return False
    have = plus_bound(site[4])
    for (nm, _, owned), a in zip(ps, cargs):
        if not owned or uses(nm, body) <= 1:
            continue
        names = re.findall(r'[A-Za-z_0-9]+', STRING.sub('""', a))
        if names and not set(names) <= have:
            return False
    return True


def fresh(text, base='w'):
    n = 0
    while re.search(r'(?<![A-Za-z_0-9])%s%d(?![A-Za-z_0-9])' % (base, n), text):
        n += 1
    return '%s%d' % (base, n)


def binds(body, name):
    return bool(re.search(r'\+\s*%s\s*=' % re.escape(name), body)
                or re.search(r'(?<![A-Za-z_0-9.])%s\s*=>' % re.escape(name), body)
                or re.search(r'case [^:]*?[{(][^:]*?(?<![A-Za-z_0-9.])%s(?![A-Za-z_0-9])'
                             % re.escape(name), body))


def ctor_term(body):
    """A bare user `Type{..}`: moved into a `let` its type arguments cannot be inferred,
    so one kept def is cheaper than an annotation. The builtin constructors infer."""
    b = body.strip()
    m = re.match(r'^([A-Z][A-Za-z_0-9]*)\s*\{', b)
    return bool(m) and '\n' not in b and m.group(1) not in BUILTIN_CTOR


def tail_site(text, start, end):
    """(head, indent) when the call at [start, end) ends its line and is a body position.

    A body position is the caller's whole body (`def A(x) -> R:` then the call) or the
    end of a `case` arm. Only there can a body that is not a term be placed.
    """
    ls = text.rfind('\n', 0, start) + 1
    le = text.find('\n', end)
    le = len(text) if le < 0 else le
    head, tail = text[ls:start], text[end:le]
    if tail.strip():
        return None
    if head.strip() and not head.rstrip().endswith(':'):
        return None
    return head, start - ls


def pick(cs, path, refs, allow=('expr', 'bool', 'maybe-default', 'when-some'), owned=False, dup=False):
    """One expression-combinator collapse: (name, start, end, expr) or None."""
    text = cs[path]
    alias = alias_of(text)
    masked = mask(text)
    allb = blocks_of(text)
    starts = line_index(text)
    live = {b[2] for b in allb if b[2] != 'main' and refs.get(b[2], 0) == 1}
    sites = call_index(text, live, masked)
    for i, j, name, args, lines in allb:
        if name not in live:
            continue
        m = DEF.match(lines[0])
        if not m:
            continue
        ps = params(m.group(2))
        ret = m.group(3).strip()
        body = body_of(lines)
        site = sites.get(name) or []
        if len(site) != 1:
            continue
        start, end, argstr = site[0]
        cargs = split_args(argstr)
        if len(cargs) != len(ps):
            continue
        btxt = '\n'.join(body)
        if not affine_ok(ps, btxt):
            continue
        if not dup and not owned_ok(ps, btxt) and not (
                owned and args_ok(allb, line_of(text, start, starts), ps, cargs, btxt)):
            continue
        shape = rewrite(name, ps, ret, body, alias)
        if not shape or shape[0] not in allow:
            continue
        kind, spec = shape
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
            k, j, ta, tb, scrut, var, a, d = spec
            expr = '%s.when_some(%s, %s, %s, %s, %s, %s => %s, %s)' % (
                alias, k, j, ta, tb, sub_params(scrut, ps, cargs), var,
                sub_params(a, ps, cargs), sub_params(d, ps, cargs))
        return name, start, end, expr
    return None


def pick_merge(cs, path, refs, owned=False, dup=False):
    """A 1-call def in TAIL position whose body is not a term: (rec) or None.

    This is where a `match` body and a `let`-binding chain go: both are statements, and
    a statement can only be moved into a body position. `cap` refuses a move whose body
    would see a name the caller binds; `binds` refuses one whose parameters would capture
    one of the arguments.
    """
    text = cs[path]
    masked = mask(text)
    allb = blocks_of(text)
    starts = line_index(text)
    bmap = {b[2]: b for b in allb}
    live = {b[2] for b in allb if refs.get(b[2], 0) == 1}
    for name, sites in call_index(text, live, masked).items():
        if len(sites) != 1 or name not in bmap:
            continue
        start, end, argstr = sites[0]
        got = tail_site(text, start, end)
        if not got:
            continue
        head, indent = got
        li = line_of(text, start, starts)
        bi, bj, _, bargs, blines = bmap[name]
        if not (bi <= li < bj):
            continue
        site = next((b for b in allb if b[0] <= li < b[1]), None)
        m = DEF.match(blines[0])
        if not m:
            continue
        ps = params(m.group(2))
        cargs = split_args(argstr)
        if len(cargs) != len(ps) or not ps:
            continue
        raw = [l for l in blines[1:] if l.strip()]
        if not raw:
            continue
        btxt = '\n'.join(raw)
        if ctor_term(btxt):
            continue
        if not affine_ok(ps, btxt):
            continue
        if not dup and not owned_ok(ps, btxt) and not (
                owned and args_ok(allb, li, ps, cargs, btxt)):
            continue
        if any(binds(btxt, n) for c in cargs
               for n in re.findall(r'[A-Za-z_0-9]+', STRING.sub('""', c))):
            continue
        cap = plus_bound(site[4]) - {p for p, _, _ in ps}
        if any(re.search(r'(?<![A-Za-z_0-9.])%s(?![A-Za-z_0-9])' % re.escape(n), btxt)
               for n in cap):
            continue
        ib = len(raw[0]) - len(raw[0].lstrip())
        pad = ' ' * indent
        # `text[:start]` already holds `head`; a case-arm head ends with `:` and needs a
        # newline, a whole-body head is whitespace and does not.
        lead = '\n' + pad if head.strip() else ''
        expr = lead + sub_params(raw[0].lstrip(), ps, cargs) + ''.join(
            '\n' + pad + sub_params(r[ib:], ps, cargs) for r in raw[1:])
        return name, start, end, expr
    return None


def collapse(cs, path, text, allow=('expr', 'bool', 'maybe-default', 'when-some'),
             owned=False, chunk=0, merge=False, dup=False):
    """Collapse 1-ref defs in `path` to a fixpoint, recomputing refs after each.

    A callee collapsed before its caller comes back when the caller's ORIGINAL body is
    inlined at the caller's site -- the body still names it. Recomputing the counts after
    every deletion is what makes the order irrelevant.
    """
    cs[path] = text
    done, refused = [], set()
    counts = Counts(cs, path)

    def apply(rec):
        name, start, end, expr = rec
        cs[path] = B.strip_def(cs[path][:start] + expr + cs[path][end:], name)

    def step():
        """One collapse, recomputed from the CURRENT text, compiled on its own.

        The failure path of a batch must not replay offsets: they were computed
        against a text that no longer exists, and splicing a stale offset deletes a
        neighbour. Recomputation is the only safe retry.
        """
        refs = counts(cs[path])
        for name in refused:
            refs[name] = 0
        got = pick(cs, path, refs, allow, owned, dup)
        if not got and merge:
            got = pick_merge(cs, path, refs, owned, dup)
        if not got:
            return False
        prev = cs[path]
        apply(got)
        open(path, 'w', encoding='utf8').write(cs[path])
        if compile_ok(path):
            done.append(got[0])
        else:
            cs[path] = prev
            refused.add(got[0])
        return True

    batch, snap = [], text

    def flush():
        nonlocal batch, snap
        open(path, 'w', encoding='utf8').write(cs[path])
        if compile_ok(path):
            done.extend(r[0] for r in batch)
        else:
            cs[path] = snap
            while step():
                pass
        open(path, 'w', encoding='utf8').write(cs[path])
        snap = cs[path]
        batch = []

    for _ in range(4000):
        refs = counts(cs[path])
        for name in refused:
            refs[name] = 0
        got = pick(cs, path, refs, allow, owned, dup)
        if not got and merge:
            got = pick_merge(cs, path, refs, owned, dup)
        if not got:
            break
        if not chunk:
            apply(got)
            done.append(got[0])
            continue
        batch.append(got)
        apply(got)
        if len(batch) >= chunk:
            flush()
    if chunk and batch:
        flush()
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
    dup = '--dup' in sys.argv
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
            new, changed = collapse(cs, path, text, allow, owned,
                                    chunk if apply else 0, merge, dup)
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
