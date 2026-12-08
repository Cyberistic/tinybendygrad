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

# The tree the port IS. `.agents/slop` is a scratch yard of 13,652 `.bend` files,
# 8,592 of them dead throwaway copies; walking it made 7,036 generated files under
# `cpuseam/gen/` pin real names and hid every dead def from the sweep.
ROOTS = ('tinybendygrad', 'gates', 'checks', 'examples', 'shaders',
         'oracles', 'langs', 'runs')
# A scratch driver is live only if a checker NAMES it. This regex is the tree's own
# write site for that path, so the set is discovered, never hand-listed.
SLOP_REF = re.compile(r'\.agents/slop/[A-Za-z0-9_./-]+\.bend')
SLOP_TOOLS = ('checks', 'gates')


def _walk(root, out):
    for dirpath, dirs, names in os.walk(root):
        # a subtree with its own `tinybendygrad/` is a snapshot of the repo, not the tree
        if dirpath != root and os.path.isdir(os.path.join(dirpath, 'tinybendygrad')):
            dirs[:] = []
            continue
        for n in sorted(names):
            if n.endswith('.bend'):
                p = os.path.join(dirpath, n)
                out[p] = open(p, encoding='utf8').read()


def drivers():
    """The `.agents/slop` `.bend` files a checker names, `strays/` excluded.

    `graphcmp.bend` is a real caller -- the corpus lane's settle probe compiles it --
    so it must count. A stray is a record of an old experiment, not a caller.
    """
    found = set()
    for d in SLOP_TOOLS:
        for n in sorted(os.listdir(d)):
            if not n.endswith(('.py', '.sh')):
                continue
            text = open(os.path.join(d, n), encoding='utf8', errors='replace').read()
            for m in SLOP_REF.finditer(text):
                p = m.group(0)
                if p.startswith('.agents/slop/strays/'):
                    continue
                if os.path.isfile(p):
                    found.add(p)
    return sorted(found)


def corpus():
    """Every `.bend` a deletion can break: the port, its instruments, and the
    scratch drivers a checker names. A recording of an old tree is not a caller."""
    out = {}
    for root in ROOTS:
        if os.path.isdir(root):
            _walk(root, out)
    for p in drivers():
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
