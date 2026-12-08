#!/usr/bin/env python3
"""Delete defs nothing in the tree references, with the comment block above them.

A def is dead when its name appears nowhere outside its own header: no call, no
bare reference, no gate. The comment lines directly above a dead def belong to it
and go with it -- a def nobody reaches is not a claim worth a paragraph.

    tools/dead-defs.py ops_nv.bend             # dry run
    tools/dead-defs.py --apply ops_nv.bend
"""
import os
import sys

import bendrefs as B


def dead(cs, files):
    # a name with no references anywhere is dead in EVERY file that defines it, so the
    # count of definitions does not matter here -- only the absence of a use does
    refs = B.refcounts(cs)
    out = []
    for f in files:
        path = B.path_of(f)
        for i, j, name, _, _ in B.blocks(cs[path]):
            if refs[name] == 0:
                out.append((f, name))
    return out


def main():
    apply = '--apply' in sys.argv
    skip = next((a.split('=')[1].split(',') for a in sys.argv if a.startswith('--skip=')), ())
    files = [a for a in sys.argv[1:] if not a.startswith('--')] or B.scope(skip)
    cs = B.corpus()
    while True:
        gone = dead(cs, files)
        for f, name in gone:
            print('%-20s %s' % (f, name))
        if not apply or not gone:
            break
        for f, name in gone:
            path = B.path_of(f)
            cs[path] = B.strip_def(cs[path], name)
    if apply:
        for p, s in cs.items():
            open(p, 'w', encoding='utf8').write(s)


if __name__ == '__main__':
    main()
