#!/usr/bin/env python3
"""Move a module's instrument out of the port and into its gate's fixture file.

A port file carries the port and the rows that measure it, and the tree's convention
(`gates/README.md:173`) puts a gate's required input beside the gate. This moves the
rows, and rewires both sides:

  * the PORT keeps every def a port file calls;
  * the FIXTURE gets the rest and reaches the port as `P.`;
  * every GATE that reached a moved name through the port's alias now reaches it
    through the fixture's, and imports the fixture.

THE POPULATION IS DISCOVERED, NOT LISTED. A def is instrument when nothing outside
`gates/` calls it -- a fixed point over call sites, because a row calls a builder and
the builder calls nothing of the port. A def is NOT instrument because it has one
caller: `linearize` has one caller in the port and one in a gate, and it stays.

WHAT IT DOES NOT DO. A body that constructs a port type needs `P.T{..}`, which Bend
accepts for a constructor and for a `case` pattern; the prefixing does that. A
comment above a moved def stays in the port -- the defs move, the prose is edited by
hand.

    tools/move-instrument.py tinybendygrad/codegen/late/linearizer.bend
    tools/move-instrument.py --apply tinybendygrad/codegen/late/linearizer.bend

The plan is written to `.agents/slop/moves/<module>.rows` so the edit is auditable.
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bendrefs as B

CALL = re.compile(r'(?<![A-Za-z_0-9.])((?:[A-Za-z_0-9]+\.)*[A-Za-z_0-9]+)\s*\(')
# `bendrefs.DEF` wants the parameter list's `)` on the header line, so a signature that
# wraps is not a def to it -- and every tool built on it (`collapse-1ref`, `dead-defs`)
# inherits that. A def STARTS at `^def ` whatever its signature does, so the boundary
# here is the next `^def `, not a parsed parameter list.
HEAD = re.compile(r'^def ([A-Za-z_0-9]+(?:\.[A-Za-z_0-9]+)*)\s*\(')
TYPE = re.compile(r'^type ')


def blocks(src):
    """(start, end, name) for every top-level def, ending before the next `def`."""
    lines = src.split('\n')
    starts = [(k, HEAD.match(l).group(1)) for k, l in enumerate(lines) if HEAD.match(l)]
    types = [k for k, l in enumerate(lines) if TYPE.match(l)]
    out = []
    for n, (k, name) in enumerate(starts):
        end = starts[n + 1][0] if n + 1 < len(starts) else len(lines)
        # a type declaration between two defs belongs to neither: it is the module's
        end = min([end] + [t for t in types if t > k])
        while end > k + 1 and (not lines[end - 1].strip() or lines[end - 1].lstrip().startswith('#')):
            end -= 1
        out.append((k, end, name))
    return out
NOT_PORT = ('gates/', 'checks/', 'oracles/', 'examples/', 'runs/', 'langs/', 'shaders/')


def is_port(path):
    return not path.startswith(NOT_PORT)


def calls(text):
    """Every name a block calls, bare and qualified (`LT.f` and `f`)."""
    out = set()
    for line in text.split('\n'):
        if line.lstrip().startswith('#'):
            continue
        m = B.DEF.match(line)
        s = line[line.index(')') + 1:] if m and ')' in line else line
        for mm in CALL.finditer(s):
            out.add(mm.group(1))
            out.add(mm.group(1).split('.')[-1])
    return out


def edges(cs):
    """name -> {(file, def)} callers, plus the top-level lines outside any def."""
    out = {}
    for p, src in cs.items():
        bs = blocks(src)
        for i, j, n in bs:
            for c in calls('\n'.join(src.split('\n')[i:j])):
                out.setdefault(c, set()).add((p, n))
        covered = {k for i, j, n in bs for k in range(i, j)}
        rest = '\n'.join(l for k, l in enumerate(src.split('\n')) if k not in covered)
        for c in calls(rest):
            out.setdefault(c, set()).add((p, '<top>'))
    return out


def instrument(cs, path, keep=()):
    """The def names in `path` no port def reaches, to a fixed point.

    A def is instrument when every caller is a gate, or is itself instrument. That is
    a fixed point and not a walk because the graph among the rows is a DAG whose roots
    are the gate, not the port. A def with no caller at all is an entry point and stays:
    it is the port's own API, not the gate's.
    """
    defs = {n for i, j, n in blocks(cs[path])}
    e = edges(cs)
    out = set()
    grown = True
    while grown:
        grown = False
        for n in defs - out - set(keep):
            c = e.get(n)
            if c and all((not is_port(f)) or d in out or d == n for f, d in c):
                out.add(n)
                grown = True
    return out


BINDER = re.compile(r'[A-Za-z_0-9]+')
TYPES = [frozenset()]
ZERO = [frozenset()]


def pattern_binders(line):
    """(head, inside, tail, closed) of a `case T{...}: body` line, or None.

    The field list is where the binders live and it WRAPS: the head still names the
    type, which is a port constructor and must be qualified, and a list that closes
    on a later line is reported open so the caller stays inside it.
    """
    if not line.lstrip().startswith('case ') or '{' not in line:
        return None
    a = line.index('{')
    depth, b = 0, None
    for k in range(a, len(line)):
        depth += {'{': 1, '}': -1}.get(line[k], 0)
        if depth == 0:
            b = k
            break
    if b is None:
        return line[:a + 1], line[a + 1:], '', False
    return line[:a + 1], line[a + 1:b], line[b:], True


def binders_lines(text):
    """Every name a block's own patterns and bindings introduce.

    A `case` field list BINDS names, and so does `case a <> t`, `case x` and a
    `+x = ...` line. The name before the braces is the CONSTRUCTOR -- a port type,
    which is a use -- so only what follows it is a binder.
    """
    out, open_list = set(), False
    for line in text.split('\n'):
        s = line.strip()
        if s.startswith('#'):
            continue
        if open_list:
            k = s.find('}')
            out.update(BINDER.findall(s if k < 0 else s[:k]))
            open_list = k < 0
            continue
        if s.startswith('case '):
            got = pattern_binders(s)
            if got:
                head, inside, tail, closed = got
                out.update(BINDER.findall(inside))
                open_list = not closed
                continue
            out.update(BINDER.findall(s[len('case '):s.index(':') if ':' in s else len(s)]))
            continue
        m = re.match(r'^\+?([A-Za-z_0-9]+)\s*=[^=]', s)
        if m:
            out.add(m.group(1))
        m = re.match(r'^\(?\+?([A-Za-z_0-9]+)\s*:', s)
        if m:
            out.add(m.group(1))
    return out


def def_params(line):
    """(before, params, after) of a def header, so the parameter list is not rewritten."""
    k, depth, e = line.find('('), 0, None
    for i in range(k, len(line)):
        depth += {'(': 1, ')': -1}.get(line[i], 0)
        if depth == 0:
            e = i
            break
    if e is None:
        # a signature that wraps: the closer is on a later line, and the binder
        # names up to the break are still readable.
        return line[:k], line[k:], ''
    return line[:k], line[k:e + 1], line[e + 1:]


def param_binders(params):
    """The names a parameter list BINDS: everything before its first `:`.

    The TYPE is still a reference to a port constructor (`t: Tr`), so only the
    binder goes in the shadow set and the rest of the list is substituted.
    """
    out, item, depth = set(), '', 0
    items = []
    for ch in params:
        depth += {'<': 1, '(': 1, '>': -1, ')': -1}.get(ch, 0)
        if ch == ',' and depth == 0:
            items.append(item)
            item = ''
        else:
            item += ch
    items.append(item)
    for it in items:
        head = it.split(':')[0] if ':' in it else it
        out.update(BINDER.findall(head))
    return out


BASE_CTORS = {'True', 'False', 'Some', 'None', 'Nil', 'Cons', 'Empty'}


def declared_types(src):
    """The file's type names and the constructors it declares under them.

    A constructor is a name a fixture spells in `case Sc{...}` and in `Sl{...}`, and
    both are the port's. It is only a constructor inside a `type ... is Data:` block:
    `True{}` and `None{}` are Base's, and an arm's `case` binder is neither.
    """
    out, inside = set(), False
    for line in src.split('\n'):
        m = re.match(r'^type ([A-Za-z_0-9]+) is', line)
        if m:
            out.add(m.group(1))
            inside = True
            continue
        if inside:
            if not line.strip():
                continue
            if not line.startswith((' ', '\t')):
                inside = False
                continue
            m = re.match(r'^\s+([A-Z][A-Za-z_0-9]*)\{', line)
            if m and m.group(1) not in BASE_CTORS:
                out.add(m.group(1))
    return out


def prefix(text, names, alias='P.'):
    """Qualify every reference of `names` the port owns, and nothing else.

    THE THREE WAYS A NAME IS REFERENCED, and each needs its own rule: a def is
    CALLED, so it is qualified when `(` or `{` follows; a type is ANNOTATED, so it
    is qualified bare too; and a zero-arg def is auto-applied, so `Tr.emit(CALL_X, t)`
    uses it with no parenthesis at all. A binder is none of those -- it is bound by
    its own `case` -- except when a binder's name is also a zero-arg def's, which is
    the one question the shadow set answers. The def's own header is a DEFINITION:
    its name is copied and only its parameter list is qualified.
    """
    names = set(names)
    if not names:
        return text
    alt = lambda xs: '|'.join(map(re.escape, sorted(xs, key=len, reverse=True)))
    shadow = binders_lines(text)
    run = re.compile(r'(?<![A-Za-z_0-9.])(%s)(?=[({])' % alt(names))
    ty = re.compile(r'(?<![A-Za-z_0-9.])(%s)(?![A-Za-z_0-9.(])' % alt(TYPES[0])) \
        if TYPES[0] else None
    bare_names = sorted(set(ZERO[0]) - shadow, key=len, reverse=True)
    bare = re.compile(r'(?<![A-Za-z_0-9.])(%s)(?![A-Za-z_0-9.({])' % alt(bare_names)) \
        if bare_names else None
    out = []
    for line in text.split('\n'):
        if line.lstrip().startswith('#'):
            out.append(line)
            continue
        lead = ''
        if line.startswith('def ') and '(' in line:
            k = line.index('(')
            lead, line = line[:k], line[k:]
        parts = []
        for c in re.split(r'("(?:[^"\\]|\\.)*")', line):
            if c.startswith('"') and len(c) > 1:
                parts.append(c)
                continue
            for rx in (run, ty, bare):
                if rx is not None:
                    c = rx.sub(lambda m: alias + m.group(1), c)
            parts.append(c)
        out.append(lead + ''.join(parts))
    return '\n'.join(out)


def sub(rx, alias, text, shadow):
    """The substitution itself, skipping a token the block binds."""
    out = []
    for c in re.split(r'("(?:[^"\\]|\\.)*")', text):
        if c.startswith('"') and len(c) > 1:
            out.append(c)
            continue
        out.append(rx.sub(lambda m: m.group(1) if m.group(1) in shadow
                          else alias + m.group(1), c))
    return ''.join(out)


def imports(src, path):
    """[(module path as written, alias or None)] for a file's imports, `Base` first."""
    out = []
    for line in src.split('\n'):
        m = re.match(r'^import\s+(Base|\S+\.bend)(?:\s+as\s+(\w+))?', line)
        if m:
            out.append((m.group(1), m.group(2)))
    return out


def fixture_header(src, path, fixture):
    """`Base` plus the aliases the moved body actually uses, re-based on the fixture."""
    here, there = os.path.dirname(fixture), os.path.dirname(path)
    head = '# %s -- the instrument moved out of `%s`.\n#\n' % (fixture, path)
    head += ('# The population is `tools/move-instrument.py`\'s: every def below is called\n'
             '# by nothing outside `gates/`. The port keeps the rules; this file reaches\n'
             '# them as `P.`.\n\n')
    head += 'import Base\nimport ./%s as P\n' % os.path.relpath(path, here)
    for mod, al in imports(src, path):
        if mod == 'Base':
            continue
        tgt = os.path.normpath(os.path.join(there, mod))
        if tgt == path:
            continue
        head += 'import ./%s%s\n' % (os.path.relpath(tgt, here), ' as ' + al if al else '')
    return head


def alias_in(text, tail):
    """The alias a file imports the PORT as, or None.

    The suffix is not enough: a gate that already reached an earlier fixture imports
    `fixtures/trace.bend as X` BEFORE `.../runtime/support/trace.bend as T`, and the
    rewrite took X -- against the rows' own calls. A fixture is never the port.
    """
    for m in re.finditer(r'^import\s+(\S+)\s+as\s+(\w+)', text, re.M):
        if 'fixtures/' in m.group(1):
            continue
        if os.path.basename(m.group(1)) == os.path.basename(tail):
            return m.group(2)
    return None


def rewire(path, text, names, fixture, port):
    """Point a gate's calls at the fixture, and import it.

    The fixture's alias must be FRESH in the gate: `T` is the trace ledger in every
    runtime driver, so the first free letter of its own name is taken instead.
    """
    alias = alias_in(text, os.path.basename(port))
    if not alias:
        return text, 0
    taken = set(re.findall(r'^import\s+\S+\s+as\s+(\w+)\s*$', text, re.M))
    fresh = next(a for a in ('T', 'F', 'X', 'Y', 'Z', 'Q') if a not in taken)
    # `(?!\.)`: a moved `mangle` must not match inside the UNMOVED `mangle.reversed`,
    # which would rewrite the prefix and leave the suffix dangling.
    rx = re.compile(r'(?<![A-Za-z_0-9.])%s\.(%s)(?![A-Za-z_0-9.])'
                    % (re.escape(alias),
                       '|'.join(map(re.escape, sorted(names, key=len, reverse=True)))))
    text, n = rx.subn(lambda m: fresh + '.' + m.group(1), text)
    if not n:
        return text, 0
    line = 'import %s as %s\n' % (os.path.relpath(fixture, os.path.dirname(path)), fresh)
    if line not in text:
        text = re.sub(r'^(import .*\n)', lambda m: m.group(1) + line, text, count=1, flags=re.M)
    return text, n


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    apply = '--apply' in sys.argv
    only = {n for a in sys.argv if a.startswith('--only=')
            for n in a.split('=', 1)[1].split(',') if n}
    keep = {n for a in sys.argv if a.startswith('--keep=')
            for n in a.split('=', 1)[1].split(',') if n}
    path = B.path_of(args[0])
    fixture = args[1] if len(args) > 1 else 'gates/fixtures/%s.bend' % (
        os.path.basename(path)[:-5])
    cs = B.corpus()
    src = cs[path]
    names = only or instrument(cs, path, keep)
    lines = src.split('\n')
    bs = blocks(src)
    own = {n for i, j, n in bs}
    types = declared_types(src)
    TYPES[0] = frozenset((types - names))
    ZERO[0] = frozenset(n for n in own - names
                        if re.search(r'^def %s\s*\(\s*\)' % re.escape(n), src, re.M))
    print('%s: %d instrument defs of %d -> %s' % (path, len(names), len(own), fixture))
    print('  ' + ' '.join(sorted(names)))
    if not apply:
        return
    if os.path.exists(fixture) and '--force' not in sys.argv:
        sys.exit('%s exists; --force to overwrite (an existing fixture is not empty)' % fixture)
    drop = {k for i, j, n in bs if n in names for k in range(i, j)}
    body = prefix('\n\n'.join('\n'.join(lines[i:j]) for i, j, n in bs
                              if n in names), (own | types) - names)
    open(fixture, 'w', encoding='utf8').write(fixture_header(src, path, fixture) + '\n' + body + '\n')
    open(path, 'w', encoding='utf8').write(
        '\n'.join(l for k, l in enumerate(src.split('\n')) if k not in drop))
    total = 0
    for q in sorted(cs):
        if q in (fixture, path) or not q.startswith(NOT_PORT):
            continue
        text, n = rewire(q, cs[q], names, fixture, path)
        if n:
            open(q, 'w', encoding='utf8').write(text)
            total += n
            print('  rewired %-46s %d' % (q, n))
    print('  %d call sites moved' % total)
    os.makedirs('.agents/slop/moves', exist_ok=True)
    open('.agents/slop/moves/%s.rows' % os.path.basename(path)[:-5], 'w').write(
        '\n'.join(sorted(names)) + '\n')


if __name__ == '__main__':
    main()
