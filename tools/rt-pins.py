#!/usr/bin/env python3
"""What can still be deleted from `tinybendygrad/runtime/`, and what cannot.

    tools/rt-pins.py            # per-file total / pinned / free, and the floor
    tools/rt-pins.py --names    # the free names too, one per line

THE TWO POPULATIONS, BOTH DISCOVERED. The defs are a directory walk over
`tinybendygrad/runtime`. A def is PINNED when a `.bend` file outside that
directory imports its module under an alias and names the def through that
alias -- `import ./../runtime/ops_cl.bend as P` then `P.Tr.calls(t)`. That is
the only reference a deletion cannot move: the row it feeds is a claim about
this backend, and the row's own file is not the port's to rewrite. Every other
def is FREE: deleting it costs a restructure of the port, not a gate.

WHY NOT A TOKEN SEARCH. Counting a bare name -- `slot`, `calls`, `of` -- pins
most of the tree on words that appear in a comment, and counting a whole
`Name.field` token across every file pins `ops_python`'s `Uop.slot` on
`ops_bend`'s unrelated `Uop`. The alias is the join the compiler itself uses.

WHAT THE FLOOR IS. `pinned` plus the autogen foreign shims is where this lever
ends: a free def that survives is one whose CALLERS the restructure has not
reached yet, and each of those is a hand edit. The floor is therefore a fact
about the port, not a target.
"""
from __future__ import annotations

import os
import re
import sys

RT = 'tinybendygrad/runtime'
DEF = re.compile(r'^def ([A-Za-z_0-9]+(?:\.[A-Za-z_0-9]+)*)', re.M)
IMPORT = re.compile(r'^import \S*runtime/([A-Za-z_0-9/]+)\.bend as ([A-Za-z_0-9]+)', re.M)
# Every `.bend` outside the port. The gate drivers are the population that pins;
# `examples/`, `checks/` and `oracles/` are swept for the same reason.
OUTSIDE = ('gates', 'checks', 'examples', 'oracles', 'langs')


def defs(root=RT):
    """path -> its def names, by walking the directory (glob misses nothing here)."""
    out = {}
    for dirpath, _, names in os.walk(root):
        for n in sorted(names):
            if n.endswith('.bend'):
                p = os.path.join(dirpath, n)
                out[p] = DEF.findall(open(p, encoding='utf8').read())
    return out


def callers(root=RT):
    """path -> the `.bend` sources outside the port that import it, with the alias."""
    out = {}
    for d in OUTSIDE:
        for dirpath, _, names in os.walk(d):
            for n in sorted(names):
                if not n.endswith('.bend'):
                    continue
                p = os.path.join(dirpath, n)
                src = open(p, encoding='utf8', errors='replace').read()
                for stem, alias in IMPORT.findall(src):
                    for q in defs():
                        if q.endswith('/' + stem + '.bend'):
                            out.setdefault(q, []).append((alias, src))
    return out


def census():
    """path -> (total, pinned names, free names)."""
    ds, cs, out = defs(), callers(), {}
    for p, names in ds.items():
        aliases = cs.get(p, [])
        pinned = set()
        for alias, src in aliases:
            for tok in re.finditer(r'(?<![A-Za-z_0-9.])%s\.([A-Za-z_0-9.]+)' % re.escape(alias), src):
                want = tok.group(1)
                for d in names:
                    parts = d.split('.')
                    if any('.'.join(parts[k:]) == want for k in range(len(parts))):
                        pinned.add(d)
        out[p] = (len(names), sorted(pinned), sorted(set(names) - pinned))
    return out


def main():
    names = '--names' in sys.argv
    c = census()
    total = pinned = 0
    for p in sorted(c):
        t, pin, free = c[p]
        if not t:
            continue
        total += t
        pinned += len(pin)
        print('%-52s %4d pinned=%4d free=%4d' % (p, t, len(pin), len(free)))
        if names:
            for n in free:
                print('    ' + n)
    print('TOTAL %d pinned %d free %d floor %d' % (total, pinned, total - pinned, pinned))


if __name__ == '__main__':
    main()
