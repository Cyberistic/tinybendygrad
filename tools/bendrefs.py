#!/usr/bin/env python3
"""Def blocks and reference counts over the Bend tree, for the bloat tools.

A reference is a name occurrence outside a def header and outside a comment. A
token `a.b.c` also references `b.c` and `c`, which is how a `P.NAME` in a gate
reaches the port's `NAME` -- the same reach a `(?<![\\w.])` lookbehind gives one
name at a time, counted once for the whole tree instead of once per def.
"""
import collections
import glob
import os
import re

RT = 'tinybendygrad/runtime'
DEF = re.compile(r'^def ([A-Za-z_0-9]+(?:\.[A-Za-z_0-9]+)*)\s*\(([^)]*)\)')
TOKEN = re.compile(r'[A-Za-z_0-9]+(?:\.[A-Za-z_0-9]+)*')
CALL = re.compile(r'(?<![A-Za-z_0-9.])(?:[A-Za-z_0-9]+\.)*([A-Za-z_0-9]+)\(\)')


def corpus():
    """Every `.bend` a deletion can break, INCLUDING the scratch drivers.

    `.agents/slop/graphcmp.bend` is a real caller: the corpus lane's settle probe
    compiles it. `glob('**/*.bend')` never descends into a dot-directory, so it was
    invisible, a dead-def sweep deleted names it calls, and `differ run` refused with
    "the bend lane did not settle". This is an `os.walk` so the population is
    discovered. Two things are not the tree and are skipped: the upstream clone, and
    any subtree that is itself a copy of the repo (it has its own `tinybendygrad/`,
    so it is a recording of an old experiment, not a caller).
    """
    out = {}
    for root, dirs, names in os.walk('.'):
        if root != '.' and os.path.isdir(os.path.join(root, 'tinybendygrad')):
            dirs[:] = []
            continue
        dirs[:] = [d for d in dirs if os.path.join(root, d) != './references']
        for n in sorted(names):
            if n.endswith('.bend'):
                p = os.path.join(root, n)[2:]
                out[p] = open(p, encoding='utf8').read()
    return out


def scope(skip=()):
    """The device backends: every `ops_*.bend` plus `webgpu_call.bend`."""
    files = sorted(os.path.basename(p) for p in glob.glob(RT + '/ops_*.bend'))
    return [f for f in files + ['webgpu_call.bend'] if f[4:-5] not in skip]


def path_of(f):
    return f if '/' in f else os.path.join(RT, f)


def blocks(src):
    """(start, end, name, args, lines) for every top-level def."""
    lines = src.split('\n')
    i = 0
    while i < len(lines):
        m = DEF.match(lines[i])
        if not m:
            i += 1
            continue
        j = i + 1
        while j < len(lines) and (lines[j].startswith((' ', '\t')) or not lines[j].strip()):
            j += 1
        yield i, j, m.group(1), m.group(2).strip(), lines[i:j]
        i = j


def strip_def(src, name):
    """Delete a def's block, and the comment block above it when that block names it.

    A group header above several defs (`# the three WAIT_REG_MEM_FUNCTION_*`) is not
    deleted for one of them: it still describes the survivors.
    """
    lines = src.split('\n')
    for i, j, n, _, _ in blocks(src):
        if n != name:
            continue
        start = i
        while start > 0 and lines[start - 1].lstrip().startswith('#'):
            start -= 1
        if start and name not in '\n'.join(lines[start:i]):
            start = i
        del lines[start:j]
        return '\n'.join(lines)
    return src


def refcounts(cs):
    """name -> references, comments excluded, def headers blanked.

    A token `P.NAME` counts for `NAME` because the prefix is a module alias, and
    a token `CL.Tr.emit` counts for `Tr.emit` for the same reason. A token is
    never counted for a suffix that is not itself a def name, so `Foo.of` does
    not keep a top-level def named `of` alive... it does, and that is the safe
    direction: an extra reference keeps a def, a missing one deletes live code.
    """
    names = defcounts(cs)
    tokens = collections.Counter()
    for src in cs.values():
        for line in src.split('\n'):
            if line.lstrip().startswith('#'):
                continue
            if DEF.match(line):
                line = line[line.index(')') + 1:]
            tokens.update(TOKEN.findall(line))
    counts = collections.Counter()
    for tok, n in tokens.items():
        if tok in names:
            counts[tok] += n
        parts = tok.split('.')
        for k in range(1, len(parts)):
            suffix = '.'.join(parts[k:])
            if suffix in names:
                counts[suffix] += n
    return counts


def defcounts(cs):
    counts = collections.Counter()
    for src in cs.values():
        for m in re.finditer(r'^def ([A-Za-z_0-9]+(?:\.[A-Za-z_0-9]+)*)', src, re.M):
            counts[m.group(1)] += 1
    return counts


def callcounts(cs):
    """name -> zero-arg call sites per file, `def` headers and comments excluded."""
    out = {}
    for p, src in cs.items():
        counts = collections.Counter()
        for line in src.split('\n'):
            if line.lstrip().startswith('#'):
                continue
            if DEF.match(line):
                line = line[line.index(')') + 1:] if ')' in line else ''
            counts.update(CALL.findall(line))
        out[p] = counts
    return out
