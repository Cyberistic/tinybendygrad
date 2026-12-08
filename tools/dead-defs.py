#!/usr/bin/env python3
"""Delete defs nothing in the tree references, with the comment block above them.

A def is dead when its name appears nowhere outside its own header: no call, no
bare reference, no gate. The comment lines directly above a dead def belong to it
and go with it -- a def nobody reaches is not a claim worth a paragraph.

    tools/dead-defs.py ops_nv.bend             # dry run, one file
    tools/dead-defs.py --apply ops_nv.bend
    tools/dead-defs.py --tree                  # the whole port, to fixpoint
    tools/dead-defs.py --apply --tree

`--tree` sweeps `tinybendygrad/` only. The laws are exempt: `LAWS/` and
`LAWS.bend` are checked by `bin/bend LAWS/PROOF.bend`, and a law not yet named in
the proof is still a law. `main` and anything `@extern`/`@unsafe` bound are entry
points, not callers' callees.
"""
import sys

import bendrefs as B

EXEMPT = ('tinybendygrad/LAWS/', 'tinybendygrad/LAWS.bend')
BOUND = ('@extern', '@unsafe', '@ffi')


def exempt(path):
    return path.startswith(EXEMPT)


def bound(name, blk):
    text = '\n'.join(blk)
    return name == 'main' or any(t in text for t in BOUND)


def dead(cs, files):
    refs = B.refcounts(cs)
    out = []
    for f in files:
        path = B.path_of(f)
        for i, j, name, _, blk in B.blocks(cs[path]):
            if refs[name] or bound(name, blk):
                continue
            out.append((f, name))
    return out


def main():
    apply = '--apply' in sys.argv
    tree = '--tree' in sys.argv
    skip = next((a.split('=')[1].split(',') for a in sys.argv if a.startswith('--skip=')), ())
    cs = B.corpus()
    if tree:
        files = [p for p in cs if p.startswith('tinybendygrad/') and not exempt(p)]
    else:
        files = [a for a in sys.argv[1:] if not a.startswith('--')] or B.scope(skip)
    changed = set()
    while True:
        gone = dead(cs, files)
        for f, name in gone:
            print('%-20s %s' % (f, name))
        if not apply or not gone:
            break
        for f, name in gone:
            path = B.path_of(f)
            cs[path] = B.strip_def(cs[path], name)
            changed.add(path)
    if apply:
        for p in sorted(changed):
            open(p, 'w', encoding='utf8').write(cs[p])
        print('# %d files rewritten' % len(changed))


if __name__ == '__main__':
    main()
