#!/usr/bin/env python3
"""graphcmp.py -- A CANONICAL GRAPH NORMAL FORM BOTH SIDES EMIT, AND A DIFFER OVER IT.

WHY THIS FILE IS NOT `diff <(pyrender) <(bend-pyrender)`.

A pretty diff over two graph printers compares the two PRINTERS, not the two graphs, and
the printers are not stable. Measured in `.agents/slop/pin-tree-oracle-report.md`, the
SAME logical node renders differently across upstream commits:

  * `CallInfo.__repr__` appends `, dtype=dtypes.int` at the pin and a later commit drops
    the clause (`tinygrad/uop/ops.py:1408`, plus the 18-row `uop/render` table).
  * `Ops.CUSTOM_FUNCTION`'s arg is a bare `str` at the pin and
    `CustomFunction(name='myfn', dtype=dtypes.void)` two commits later.
  * `UOp.range(4, AxisType.WEAK, 0, 1)` against `UOp(Ops.RANGE, (c1,), (AxisType.WEAK,
    0, 1))` -- the same node, two spellings.
  * `dtypes.float` / `dtypes.int` against `dtypes.f32` / `dtypes.i32`.

So a raw textual diff answers "which tinygrad commit is this?" -- twice -- and not
"does the port build the same graph?". That distinction IS the task. The deliverable is a
normal form both sides emit, and a diff over THAT.

THE COMPARABILITY TRAPS THIS FILE IS BUILT AGAINST. Each has produced a clean false zero
somewhere in this repo, and each is answered by construction rather than by care:

  1. ROW NAMES WITH SPACES. `PTX tensor_cores sm_75` is a real row name here.
     `^(\\S+) = ` drops it; the pin/HEAD study records that regex finding 12 shared rows
     where there were 228. -> the wire format is `<bytecount>:<bytes>` chunks and the
     reader WALKS THE COUNTS, so whitespace is never structural.
  2. LANE-SPECIFIC ROW SHAPES. Some lanes emit `name=value`, others `name = [value]`. A
     parser requiring `\\s=\\s` matches nothing and reports a clean zero. -> one reader
     here, and it accepts exactly one shape.
  3. LOCALE SORTING. A locale-colated `sort`/`comm` fabricates diffs, including on a no-op
     control. -> `LC_ALL=C` in every child's environment, Python's own `sorted()` in
     process, and `control`, which asserts the differ is quiet on a side against ITSELF.
  4. ZERO ROWS IS INDISTINGUISHABLE FROM "NOT STARTED". `bend` stack-overflows on roughly
     1 run in 20 and prints nothing. -> `emit_bend` RE-RUNS on an empty stream (5 tries)
     and then RAISES. A 0-row side is a FAILURE, never a verdict.
  5. UCache IDENTITY IS NOT STRUCTURAL IDENTITY. `tinygrad/uop/ops.py:201` keys on
     `(op, src, arg, tag, type(arg))`, so `(WEAK, 0, 1)` and `(WEAK, (0,1))` are
     DIFFERENT nodes with the same `str(arg)`. -> `depth` is its own FIELD (R5).
  6. `--check-only` EXITS 1 EVEN ON A CLEAN FILE (dtype.bend's 14 permanently-red laws).
     -> nothing here gates on bend's exit status; the stream is the evidence.
  7. `PYTHONPATH` CONTAMINATES CONTROLS. -> every child runs with `PYTHONPATH` REMOVED, and
     the tree is reported from `tinygrad.__file__` rather than assumed. (It is an editable
     install, so `import tinygrad` resolves from any cwd and `PYTHONPATH` is not a
     blocker -- confirmed by the pin/HEAD study's import log.)

THE NORMAL FORM. One record per node, eight fields, in this order:

    id  op  dtype  shape  depth  tag  arg  src

  R1  id      the emitting side's own arena index. REPORTING ONLY -- never identity. The
              two arenas number differently (CPython interns in ucache-hit order,
              ops.bend:1162 numbers by construction order), so a differ keyed on id
              compares nothing. Identity is the `core` key below.
  R2  op      `Ops.name` -- the BARE member name (`ADD`, not `Ops.ADD`). `Ops.__str__` is
              `Enum.__str__`, so CPython has two spellings per member (`str(op)` and
              `op.name`) and ops.bend:284-288 records that getting this wrong was a real
              port bug. The bare one serves `AxisType` too (ops.bend:662), so ONE
              spelling covers both enums.
  R3  dtype   `DType.name` -- `f32`, never `dtypes.f32` and never `float`.
              `DType.__repr__` is `f"dtypes.{self.name}"` (tinygrad/dtype.py:67) and `name`
              is the bare member. The normal form drops the decorator because the
              decorator is the thing that moved between commits.
  R4  shape   `UOp.shape` (ops.py:454-456); the literal `R` when it raises; the literal `N`
              when `_shape` is None (the ten ops at ops.py:331-338). Three-valued, because
              "has no shape" and "shape raised" are different facts. A dim is a `sint`
              (ops.py:1925) = `int|UOp`: an int prints as its EXACT `hi:lo` I64
              (`H.i64_text`, helpers.bend:1701-1705, is two words for exactly this) and a UOp
              prints as `U`. Never as a number -- a symbolic dim read as 0 is a silent
              wrong shape.
  R5  depth   how many times a RANGE arg's `axis_id` is NESTED. `UOp.range` builds
              `arg=(axis_type, axis_id)` (ops.py:612) with `axis_id` either an int or a
              tuple, and `axis_id` is `self.arg[1:]` (ops.py:498-500). So `(LOOP,0,1)` and
              `(LOOP,(0,1))` share a `str(arg)` and differ as ucache keys (ops.py:201
              includes `type(arg)`). The port carries the count as `Arena.shp`
              (ops.bend:1092-1100). Without this field the differ calls two different
              graphs equal.
  R6  tag     `UOp.tagstr` is `f", tag={self.tag}"` (ops.py:277) -- a repr of an `Any` that
              may be a bool, a str, an int or a tuple of UOps. Structured, never repr'd;
              absent is `N` because `tag is not None` is upstream's own test.
  R7  arg     the STRUCTURAL form: a recursive type-tagged encoding, NOT
              `UOp.argstr()`. Three reasons, all measured:
                * `argstr` is `repr(self.arg)` (ops.py:274-276), and `ParamArg.__repr__`
                  (ops.py:43-50) OMITS every field equal to its default and rewrites
                  `buffer` as `UOp.new_buffer(...).buffer` -- a device object no second
                  process can rebuild. A form that omits defaults cannot see a default
                  change; a form that prints a device object can never match.
                * so `ParamArg` is ALL THIRTEEN fields, in DECLARATION order (ops.py:
                  26-42), by NAME. `pyrender` itself refuses a BUFFER carrying a device
                  Buffer (render.py:159-160), so `buffer` reduces to PRESENCE -- `z` or
                  `N`. It USED TO emit the Buffer's `repr`, i.e. a device object, which is
                  the one thing this rule exists to forbid, and the header then claimed the
                  slot was compared when MEASURED `Buffer` has no `slot` at all. See
                  `paramarg`.
                * a `bytes` arg is the FULL byte list, MEASURED 2026-10-04 against the
                  port: `ABlob{bs: List<&2, U32>}` (ops.bend:1062) HOLDS the bytes and
                  `eq_arg.ABlob` (:1801) compares them element-wise. It used to be the
                  LENGTH, on a reason ("the port cannot fill it") that was true when
                  written and is false now -- and the cost was measurable: `--plant
                  bytes` hangs `b"aaaa"` and `b"bbbb"` off the matmul and the length-only
                  column printed `arg=y4` for BOTH, so a graph differing only in blob
                  content scored identical.
                * `CallInfo` (ops.py:1400) is not even a dataclass -- a plain class whose
                  `__repr__` prints `id(self.grad_fxn)`, a per-process address
                  (ops.py:1408-1410). So it is field-by-field too, and a CALL's difference
                  is reported as a NAMED field.
               THE DEVICE FIELD is the one that used to need a DECLARED binding, and it
               no longer does. Upstream's `ParamArg.device` is a NAME, and the chain to it
               is FIVE hops, every position CALLED rather than read off a docstring.
               MEASURED: `Device['CPU'].device == 'CPU'`. The chain is
               `_Device.__getitem__` (device.py:29) -> `ix = self.canonicalize(ix)` (:30)
               -> `_canonicalize` (:26), which upper-cases the stem and strips a trailing
               `:0` -> `__get_canonicalized_item(ix)` (:32) -> `get_class`'s `cls(ix)`
               (:37 -- NOT :29, which is the `def` itself) -> `Compiled.__init__`'s
               `self.device, ... = device, ...` (:396). From there the NAME flows into the
               graph through `ParamArg(..., device=device, ...)`: uop/ops.py:855 for a
               BUFFER, :1211 for a PARAM. The port's arena carries an interned `U32` tag
               instead (LAWS/spec.bend:85-87)
               and THE PORT ALREADY HAS THE READER -- `uop/render.bend:360-364`, whose
               table at :361 is the one `schedule/__init__.bend:1095` ("tag 0 stands for
               CPU") and `schedule/memory.bend:998` (`cpu() = S.D1{0}`) write against. So
               graphcmp.bend CALLS that reader and emits the port's NAME, and the
               correspondence is DERIVED from the port's own table instead of typed at a
               prompt. `--dev-map` and the `t<tag>` atom are GONE: a declared binding that
               can be wrong is worse than a name that cannot.

THE LEDGER, and why it is printed on EVERY report.

  A construct the normal form renders lossily is a construct whose difference this file
  CANNOT see. Left alone that is the worst kind of gap, because an absent disagreement
  reads as an agreement. So each one is a LETTER -- `z` a realized buffer's presence, `y`
  a bytes length, `u` a UOp nested in an arg, `q` an applied option the port cannot
  resolve, `X!` a dead AxisType member, `BAD` the arena's bottom, `E` an enum outside the
  three it knows -- or a field-local marker, `?` for a shape the port's fold could not
  settle. Each is COUNTED on both sides of every report and the non-zero ones are called
  out in a `# RESIDUALS IN THIS RUN:` line ABOVE the verdict, so the ledger can never be
  mistaken for part of the agreement. `selfcheck` asserts each marker is a spelling the
  emitter can actually produce, and `.agents/slop/graphcmp-probe-optq.bend` calls the
  three emitters no graph reaches today, so their rows are MEASURED rather than 0 by
  assumption.

  The ledger is also what makes a `0/0` worth printing: it answers "did that path run?"
  for the refusals, which is the question a residual list otherwise never answers.

  One field is NOT countable and is NAMED rather than counted, because a count would be 0
  by construction and therefore a claim: `KernelInfo.estimates`, whose upstream value is
  None for every kernel the port can build. MEASURED 2026-10-30: the port CARRIES it
  now -- `ops.bend`'s `KernelInfo` is upstream's SIX fields and `estimates` is
  `Maybe<&2, Estimates>` (`renderer/estimates.bend`'s record) -- and it is `None` in every
  value the port builds because `do_estimates` is a WALL. So it is a field BOTH sides
  carry that this FORM leaves out, which is the `ProgramInfo.target` case below and NOT
  the "neither side carries it" case.
  R8  src     the ORDERED child indices. Order, not a multiset: the differ must be able to
              see a commutative-child swap (`--plant srcswap`), and `UOp.key` (ops.py:269)
              concatenates `s.key` for `s in self.src` IN ORDER, so upstream's own node
              identity is order-sensitive.

THE IDENTITY KEY, and why it is not the whole record.

    core = sha256(op, depth, tag, structural-arg, ordered child cores)

This is `UOp.key` (ops.py:269) -- `sha256(str((op, dtype, arg)) + concat(child keys))` --
with `str(arg)` replaced by R7 and with `dtype` and `shape` REMOVED. Two deliberate
departures from upstream:

  * `str(arg)` -> structural arg. Upstream's key is stable only because the PRINTER is
    stable, which is the premise being rejected here.
  * `dtype`/`shape` out of `core` and COMPARED AS FIELDS instead. In identity, a one-dtype
    change would present as "a node on one side and not the other", and the report would
    have to say "these differ" where it could say "this node's dtype is f32 on one side
    and i32 on the other". `UOp.key`'s own comment (ops.py:199) says why dtype is in
    UPSTREAM's key -- a CONST's dtype is the type of its arg and `True == 1` as dict keys
    -- and keeping dtype a compared FIELD keeps that fact with strictly more information.

PAIRING, three rungs, so a difference is NAMED rather than counted:

  1  equal `core` -> SHARED node; every field is then compared and each disagreement is
     printed BY FIELD NAME.
  2  the leftovers, paired by `loose = (op, depth, tag, arg-with-dtype-erased, ordered
     child OPS)`. This is what catches a plant that changes only a dtype or only a shape:
     the node keeps a partner and the difference is reported as the `dtype`/`shape` field
     rather than as an unexplained node.
  3  still unpaired -> ONLY-<side>, printed IN FULL, so nothing is summarised away.

THE THIRTEEN GRAPHS, and their node counts are MEASURED by `diff` on every run rather than
written down here, because a denominator that lives in a comment rots. `--graph NAME` on
its own is the whole invocation: ONE command, no other arguments, ONE verdict line.

    matmul  (Tensor.empty(4,3) @ Tensor.empty(3,5)).uop         18 nodes
    reduce  Tensor.empty(4,8).sum(axis=1).uop                    7
    buffer  Tensor.empty(4,3).realize().uop                      5   the `z` residual
    sink    UOp(Ops.SINK, (UOp.const(4),), KernelInfo())         2   `kI` + `R` shape
    range   UOp.range(4, (0, 1))                                2   THE ONLY NON-ZERO depth
    rangeflat UOp.range(4, 0)                                   2   the depth-0 twin
    cast    Tensor.empty(4,3).cast(dtypes.half).uop             6   a bare DType arg
    special UOp.special(4, "inf")                               2   a bare str arg
    binblob UOp(Ops.BINARY, (matmul,), b"tiny")                19   the `y` residual
    group   UOp.group(sh+sh, sh*sh)                             8   GROUP + a 2-parent node
    commute UOp.group(a+b, a!=b, a.maximum(b), a&b, a|b, a^b)  14   6 commutative ops
    indexed UOp.sink(p.index(c0).barrier(loop), arg=KernelInfo()) 7  PARAM/INDEX/BARRIER
    sym     UOp.group(RESHAPE(a,STACK(n,4)), RESHAPE(a,STACK(m,4))) 12  SYMBOLIC DIMS

`sym` USED TO BE SUPPOSED TO DISAGREE, and that is recorded here because a graph in this
list that reports DISAGREE looks exactly like a port bug until you know which one it is.
It DID: three of its twelve nodes read `?` for `dtype` and `shape` because `fold.bend`'s
`marg` could not `ssimplify` a non-CONST STACK element, so the port could not build a
symbolic dim at all. `fold.bend`'s `sym_dim` and `reshape_ok` closed it (TWO defects, and
reverting either puts the graph back -- `runs/margsym/M16-sym-DISAGREE.txt`), so `sym` is
AGREE now and `graphcmp-run.sh`'s `$WANT` asserts it. Every other graph here is AGREE.
Each `diff` run prints an OPS CENSUS with per-op NODE counts and the denominator `of 77`,
so the coverage number is recomputed on every run instead of being a sentence in this file.

`range` and `rangeflat` are a PAIR and exist together. Before them EVERY node in EVERY
graph had `depth=i0` on both sides, so R5 was a field that had never been asked a
question -- and when the first RANGE arrived it turned out to be OFF BY ONE on the py
side (see `cdepth`). A field that reads equal because both sides are wrong is worse than
a field that is not compared, and only a graph that reaches the field finds that.
`group` is the same argument about `src`, and it is also where a claim in this very file
was caught: before it the corpus DID have shared nodes (`matmul` has four, all shape
`CONST`s, one of them with four parents) but none that was a non-leaf, and none with a
REPEATED child index. `multiparent` is now printed on every report, so the fan-in is a
measurement and not a sentence.

USAGE

    python3 .agents/slop/graphcmp.py selfcheck
    python3 .agents/slop/graphcmp.py emit --side py   --graph matmul  > runs/graphcmp/py.txt
    python3 .agents/slop/graphcmp.py emit --side bend --graph matmul  > runs/graphcmp/bend.txt
    python3 .agents/slop/graphcmp.py diff --graph matmul
    python3 .agents/slop/graphcmp.py diff --plant srcswap       # ORDERED: names `src`
    python3 .agents/slop/graphcmp.py diff --plant srcswap --equiv   # EQUIV: AGREE
    python3 .agents/slop/graphcmp.py control
    python3 .agents/slop/graphcmp.py conf        # the FOUR conflations, one line each
    python3 .agents/slop/graphcmp.py dbg --levels 0,1,2   # across DEBUG, graph held fixed

`--side` IS A FLAG AND NOT A POSITIONAL, and the two USAGE lines above used to say
`emit py` / `emit bend`. MEASURED: that form exits 2 with `unrecognized arguments: py`,
and `graphcmp-run.sh`'s byte-identity step ran exactly that -- so both files were EMPTY,
`cmp -s` on two empty files succeeded, and `runs/graphcmp/D/D2-cmp-*.txt` printed
`BYTE-IDENTICAL` for four graphs having compared NOTHING. The cheapest check in the file
was a vacuous pass, and it looked like a pass because a verdict line cannot tell an empty
comparison from a satisfied one. `graphcmp-run.sh` now refuses a 0-row emit before
comparing, which is the shape of the fix and not just the spelling.

There is no `--dev-map`. The device name is not bound at a prompt: the port resolves its
interned tag through its own table (R7) and both sides then carry a NAME. There is no
`--plant-side` either: it was ACCEPTED AND NEVER READ, which is the same defect as the
`--graph` default this file was already measured to have, so it is gone rather than
documented. Planting the bend side would mean writing six DAG rewrites in Bend against a
graph the port builds node for node -- a second implementation of the tree, not a plant.

Exit status: 0 when the two sides agree on every core and every field, 1 when they do not,
2 when the comparison was NOT WELL-POSED or a side produced nothing -- which is a FAILURE
and never a verdict (trap 4 above).
"""
from __future__ import annotations

import argparse
import collections
import contextlib
import enum
import hashlib
import io
import os
import pathlib
import struct
import subprocess
import sys

# The commutative op set, filled from CPython by `commutative()` once tinygrad is
# imported. It is a module global because `Node.key` is a method and threading it
# through every node would be noise; `selfcheck` asserts it is non-empty, so a
# run that forgot to fill it fails loudly rather than making `--equiv` the identity.
COMM: frozenset = frozenset()

REPO = pathlib.Path(__file__).resolve().parents[2]
SLOP = REPO / ".agents" / "slop"
BEND_PROBE = SLOP / "graphcmp.bend"
BEND_DBG = SLOP / "graphcmp-dbg.bend"
BEND = REPO / "bin" / "bend"

# `tinygrad.helpers.DEV` is resolved when tinygrad is IMPORTED, so `--dev` has to be decided
# before the import or the py side quietly builds its graph on whatever device opens first
# (METAL here). MEASURED both ways: `os.environ["DEV"]="CPU"` before `from tinygrad import
# Tensor` gives `Device.DEFAULT == "CPU"`; the same assignment after it leaves `METAL`.
# `from __future__ import annotations` is above, so every tinygrad name here is used only in
# a body or a never-evaluated annotation and the import can be deferred to `load`.
_INS_OP = None
_CF_OP = None


def load_tinygrad() -> None:
  # THE ORACLE IS THIS CHECKOUT'S `tinygrad/`, AND `sys.path` HAS TO SAY SO. `.venv`'s
  # editable `tinygrad` is installed from the MAIN checkout (its finder hard-codes that
  # path), and `python .agents/slop/graphcmp.py` puts the SCRIPT's directory -- never the
  # cwd -- at `sys.path[0]`. MEASURED 2026-12-06, run from the `wt/corpus` workspace: the
  # tree line answered `.../2026-09-30-tinybendygrad/tinygrad/__init__.py`, a DIFFERENT
  # checkout's bytes, while `./tinygrad/` sat beside this file. That mixture is invisible to
  # `substrate_digest()`, which hashes THIS repo's files either way.
  sys.path.insert(0, str(REPO))
  import tinygrad.dtype as dtm
  import tinygrad.uop.ops as opm
  from tinygrad.uop import GroupOp
  globals().update(AddrSpace=dtm.AddrSpace, DType=dtm.DType, dtypes=dtm.dtypes,
                   AxisType=opm.AxisType, Ops=opm.Ops, ParamArg=opm.ParamArg, UOp=opm.UOp,
                   CallInfo=opm.CallInfo, NativeInfo=opm.NativeInfo, GroupOp=GroupOp)
  # Two arms name ops upstream has DELETED (`INS`) or renamed (`CUSTOM_FUNCTION` ->
  # `NATIVE`). `Ops.<name>` is evaluated for EVERY node, so a deleted name raised on the first
  # format rather than on a node carrying it -- measured 2026-12-06 after the re-vendor, as
  # `AttributeError: type object 'Ops' has no attribute 'INS'` on `allred`. Resolved once, here.
  global _INS_OP, _CF_OP
  _INS_OP = getattr(Ops, "INS", None)
  _CF_OP = getattr(Ops, "CUSTOM_FUNCTION", None)
  from tinygrad.helpers import Context
  globals().update(Context=Context)
  # `COMM` IS FILLED HERE AND NOT ONLY IN `_main`, MEASURED 2026-10-17 by
  # `gates/corpuslane-gate.py`. This function is what every importer calls, `_main`'s
  # `global COMM; COMM = commutative()` ran for the CLI and for nothing else, so an importer
  # that is not the CLI held `frozenset()`: `plant_srcswap` raised
  # `SystemExit: no commutative node in the graph at all; COMM has 0 ops` ON A GRAPH THAT HAS
  # ONE, and `--equiv` was the identity. The header above promised the opposite -- "a run that
  # forgot to fill it fails loudly rather than making `--equiv` the identity" -- and what it
  # actually did was fail on a DIFFERENT SUBJECT, which is worse: the message named commutative
  # nodes rather than an uninitialised global. Filling it at the import hook is the one place
  # both callers pass through.
  global COMM
  COMM = commutative()


def commutative() -> frozenset:
  """The ops whose CHILD ORDER carries no meaning, READ FROM CPython rather than typed.
  MEASURED both sides on 2026-10-04 and they agree on all eight:
    CPython `GroupOp.Commutative` (tinygrad/uop/__init__.py:121)
      = ADD AND CMPEQ CMPNE MAX MUL OR XOR
    the port's `GroupOp.commutative` (ops.bend:521-530)
      = ADD MUL MAX CMPNE CMPEQ XOR AND OR
  Typing the list into the harness would be a second place for it to be wrong, and two
  copies of an op classification disagreeing is exactly the class of defect this file
  exists to find -- so the harness asks CPython. `selfcheck` asserts the answer is
  non-empty, because an empty one would make `--equiv` silently the identity and print
  AGREE for everything, which is the shape of the failure this whole file is about."""
  return frozenset(o.name for o in GroupOp.Commutative)


# THE ATOM TABLE. One letter per value KIND and no letter reused, because a collision
# would make two different values render the same and a differ would then agree with
# itself for the wrong reason -- `selfcheck` asserts the distinctness.
#
# `z` and `q` and `u` are the three REFUSALS, added 2026-10-03, one letter each:
#   z  a realized BUFFER's device object is PRESENT. Nothing about it is compared but
#      its presence. MEASURED: `Buffer` has no `slot`, so there is no name for it on
#      this side, and the port's `Maybe<&2,U32>` is a P6 allocator slot with no runtime
#      behind it (ops.bend:913 is the same note for bytes). The ABSENT case keeps the
#      older spelling `unrealized` rather than `N` for one measured reason and not for
#      taste: `unrealized` CONTAINS `realized` as a substring, so any substring scan
#      over an arg counts the absent case as a present one. Measured by writing the scan
#      that way first and getting the wrong answer.
#   u  a UOp nested inside an `arg`. Both sides emit it; neither compares identity.
#   q  an APPLIED OPTION the port cannot resolve (see R7's KernelInfo note).
#   m  a FIELD THIS SIDE'S RECORD DOES NOT HAVE, at a slot the other side's record fills.
#      Added with the re-vendor, when upstream's `CallInfo` grew `grad_fxn`/`inline`/`hcq`
#      and the port's did not: the alternative is a row with FEWER SLOTS, which reads as
#      "the port's record is a shorter one" instead of "the port cannot carry this field",
#      and it is the omission this letter exists to make impossible.
ATOMS = {"none": "N", "u32": "i", "i64": "l", "float": "f", "bool": "b", "str": "s",
         "bytes": "y", "dtype": "D", "ops": "O", "axis": "X", "addr": "S", "invalid": "v",
         "buf": "z", "uop": "u", "opt": "q", "enum": "E", "missing": "m"}

# THE COMPOSITE ARG FORMS, and their PREFIXES, enumerated because nothing else enumerates
# them and a census that reports them as unmapped values is reporting a category error.
# MEASURED: `carg`'s per-op arms here and `argstr`'s arms in graphcmp.bend spell exactly
# these ten two-or-more-character openers, and each is a NESTED grammar -- the inside is the
# ordinary atom grammar. `P(` is `ParamArg`'s thirteen fields in declaration order.
# Without this list a coverage census reads `r` and `k` out of `rd(OADD,i1)` and `rg(i1,..)`
# and calls them unmapped ATOMS, which they are not: they are structure, and the atoms are
# the `O` and the `i` inside.
COMPOSITE = ("P(", "al(", "cF(", "cI(", "in(", "kI(", "pI(", "rd(", "rg(", "wm(")


def chunk(s: str) -> str:
  """`<bytecount>:<bytes>` -- BYTES, because bytes are what the reader walks."""
  b = s.encode()
  if any(c > 127 for c in b):
    raise ValueError(f"non-ASCII in a normal-form chunk: {s!r}")
  return f"{len(b)}:{b.decode()}"


def unchunks(line: str) -> list[str]:
  """Walk the counts. Splitting on whitespace is what dropped 216 of 228 rows in the
  pin/HEAD study, because the row NAMES contain spaces.

  THE SEPARATOR IS OPTIONAL AND THAT IS A FIX, not a loosening. MEASURED 2026-10-04: the
  reader used to REQUIRE a single space after every chunk, so it made whitespace
  structural -- the one thing the `<bytecount>:<bytes>` format exists to avoid. Nothing
  caught it because every field the eight-field wire carried was an ATOM text, and no atom
  contains a space. The DEBUG rows broke it: a site prints `memory reduced from 0.01 MB ->
  0.01 MB, 5 -> 2 bufs`, so the `arg` chunk contains spaces and the reader walked off the
  end of the first chunk and then REFUSED the line, which surfaced as "0 trace rows" -- a
  reader returning fewer rows than the emitter wrote, reported as a count rather than as a
  failure. The counts are authoritative, so the reader now steps over AT MOST one space and
  does not insist on one. It cannot lose information: every chunk's length is stated."""
  out, i = [], 0
  while i < len(line):
    j = line.index(":", i)
    n, k = int(line[i:j]), j + 1
    out.append(line[k:k + n])
    i = k + n
    if i < len(line) and line[i] == " ":
      i += 1
  return out


def u(x: int) -> str:
  return ATOMS["u32"] + str(x)


def i64(x: int) -> str:
  """`hi:lo` in DECIMAL, exactly `H.i64_text` = `i64_show(hi32, lo32)` = `U32.show(hi) ":"
  U32.show(lo)` (helpers.bend:1701-1705). A dim is an I64, and dropping the high word would
  read a dimension of 2**32 as zero."""
  return ATOMS["i64"] + f"{x >> 32}:{x & 0xFFFFFFFF}"


def tup(xs) -> str:
  return "n(" + ",".join(xs) + ")"


def bstr(s: str) -> str:
  return ATOMS["str"] + s


def bo(x) -> str:
  return ATOMS["bool"] + ("1" if x else "0")


# The `N` arm of `cshape`, counted. See that function: it is dead by measurement and this
# counter is what keeps the measurement honest across future edits.
SHAPE_NONE_HITS = 0


def dt(d: DType) -> str:
  return ATOMS["dtype"] + d.name


def f32bits(x: float) -> str:
  """`Ops.CONST`'s float arm, as its IEEE-754 BINARY32 bits -- NOT as text.

  DEFECT 27, FOUND BY WIDENING (`--graph bw`, 2026-10-04), and it is the first float CONST
  the corpus ever emitted. `graphcmp-LIMITS.md` §2 recorded the arm as "still 0 of the 189
  nodes across 16 graphs has a float CONST, so the choice remains untested rather than
  measured" -- a limit that was TRUE and that nothing recomputed, which is the shape this
  whole file keeps finding. The measurement is now made and BOTH sides were wrong:

      py   `ATOMS["float"] + repr(x)`   ->  fConstFloat(1.0)
      bend `"f" + F32.show(f)`          ->  f1

  Two independent defects in one column. (a) `x` is not a `float` but a `ConstFloat`
  (`tinygrad/dtype.py:12-25`, a float SUBCLASS whose `__repr__` is `f"ConstFloat({...})"`),
  so `repr` here was the SUBCLASS's repr and not the value's -- Python's repr doing the work
  inside a structural field, which is the thing R7 exists to forbid. (b) `F32.show` is
  seven-significant-digit SHORTEST-ROUNDTRIP text (base.bend:1697), so it loses precision
  and it spells an integral float without its point: `F32.show(1.0)` is `1`.

  THE FIX IS THE BITS, and both sides can produce them, MEASURED rather than argued:
      `F32.bits(1.0)`                            -> 1065353216   (a `law`, base.bend:1701)
      `struct.unpack('<I', struct.pack('<f',1.0))`-> 1065353216
  so the column is `f1065353216` on BOTH sides and it is EXACT. It also makes the two
  distinctions `ConstFloat` was written for (`dtype.py:12`: "distinguishes -0.0 from 0.0 and
  where nan == nan") VISIBLE, which no text spelling can do: MEASURED, `repr` gives
  `ConstFloat(-0.0)` against `ConstFloat(0.0)` and `F32.show` gives `-0` against `0`, so both
  old spellings happened to separate those but neither separated two different NaNs, and the
  bits separate everything an f32 can hold.

  BINARY32 AND NOT BINARY64, and that is a measured choice rather than a preference. The
  port's `Const` carries `CFloat{f: F32}` (ops.bend:810) -- an F32 -- so a f64 spelling would
  be a column only this side could fill, which is the `bytes CONST` defect in §2 exactly.
  The narrowing is lossless for every CONST tinygrad builds at `weakfloat` (the dtype
  `UOp.const` defaults to) because the value is f32 there; MEASURED on the one float in the
  corpus, `1.0`, the f32 round-trip is exact.
  """
  return ATOMS["float"] + str(struct.unpack("<I", struct.pack("<f", x))[0])


def konst(x) -> str:
  """`Ops.CONST`'s arg is a bare `PyConst` (`int|float|bool|bytes|Invalid`, ops.py:122) and
  the port spells the same thing `Const` (ops.bend:807-811). CPython's int is normalised to
  the port's I64 form so `UOp.const(4)` is `l0:4` on BOTH sides rather than `i4` here and
  `l0:4` there, and its float is normalised to the port's F32 BITS -- see `f32bits` for the
  measured pair of spellings that made this necessary."""
  if isinstance(x, bool):
    return bo(x)
  if isinstance(x, int):
    return i64(x)
  if isinstance(x, float):
    return f32bits(x)
  if isinstance(x, bytes):
    # LENGTH only, and so does the port (ops.bend:913: "bytes BINARY arg; only its length
    # is read"). Comparing the content would be a field the port can never fill, and
    # comparing the length is a real comparison both sides can make.
    return ATOMS["bytes"] + str(len(x))
  return ATOMS["invalid"] if type(x).__name__ == "Invalid" else f"raw({type(x).__name__})"


# THE ARG TAXONOMY, BY OP. ops.bend:892-921 lists the nineteen things `arg: Any` can hold
# and the op each belongs to; the same table is what makes the two sides' texts the same
# TEXT and not merely two structurally-similar ones. Only the ops whose CPython value is
# SHAPED differently from the port's typed record need a case -- CAST's DType and PERMUTE's
# tuple already render identically through `_carg`.
#
# A DEVICE IS ONE VALUE WITH ONE RENDERER. `Ops.COPY`'s arg is `str|tuple[str, ...]`
# stored VERBATIM (`copy_to_device`'s `arg=device`, PIN `ops.py:768`; read back at
# `ops.py:899`) and so is `Ops.ALLREDUCE`'s `arg[1]` (`ops.py:900`), so BOTH spell the
# device through `_carg` and neither flattens it. The COPY arm exists to SAY that; before
# it, COPY reached the same grammar by falling through and printed the same text while
# `ALLREDUCE` ran a second renderer (`dev`) that flattened the tuple to `sCPU,CPU` -- one
# value, two spellings, two nodes apart (`ADEV.md` §5). `dev` is deleted, not retuned
# (ADEV-2).
def carg(op: Ops, x, owner: UOp | None = None) -> str:
  """R7, CPython side. Mirrors `argstr` in graphcmp.bend character for character.

  `owner` is the UOp whose `arg` this is, and it exists for exactly one reason:
  `ParamArg.size` LEFT THE RECORD at `72f98ffe0` ("move size from ParamArg to src
  (#18624)") and is now `src[0]`, which a bare `ParamArg` cannot reach. It is NOT
  propagated into `_carg`'s recursion -- only the arg's own top level is a ParamArg,
  and threading it further would attribute a nested record to the wrong node."""
  if op is Ops.CONST:
    return konst(x)
  if op is Ops.RANGE:
    # `depth` first, then the axis type, then the FLATTENED id tail. The flattening is
    # `flat()`'s job and the reason is in `cdepth`: the port holds the tail as a flat
    # `List<U32>` plus a DEPTH, so `flat(axis_id)` + `depth` is the only rendering both
    # sides can produce, and the old `str(tuple)`-inside-a-`u32` spelling was a repr
    # wearing a structural field's clothes.
    return f"rg({u(argdepth(x))},{ATOMS['axis']}{x[0].name},{tup([u(i) for i in flat(x[1])])})"
  if op is Ops.REDUCE:
    return f"rd({ATOMS['ops']}{x[0].name},{u(x[1])})"
  if op is Ops.WMMA:
    dims, dtp, thr, tc = x
    return (f"wm({tup([u(i) for i in dims])},{dt(dtp)},{u(thr)},"
            + (tup([u(i) for i in tc]) if tc is not None else ATOMS["none"]) + ")")
  if _INS_OP is not None and op is _INS_OP:
    return f"in({bstr(x[0])},{dt(x[1])})"
  if op is Ops.COPY:
    return _carg(x)
  if op is Ops.ALLREDUCE:
    return f"al({ATOMS['ops']}{x[0].name},{_carg(x[1])})"
  if _CF_OP is not None and op is _CF_OP:
    return f"cF({bstr(x.name)},{dt(x.dtype)})"
  if op is Ops.NATIVE and isinstance(x, NativeInfo):
    return f"nI({bstr(x.code)},{ATOMS['bool']}{int(x.fmt)})"
  if op is Ops.CALL and isinstance(x, CallInfo):
    # UPSTREAM'S SHAPE: `CallInfo`'s FIVE fields in DECLARATION order (ops.py:1387-1395). The
    # re-vendor reshaped it into a frozen dataclass -- `name` and `dtype` are GONE, `inline`
    # and `hcq` are NEW -- so this arm is written against the record at THIS pin and not
    # against the port's.
    #
    # `grad_fxn` IS PRESENCE AND NOTHING ELSE, because it is a CLOSURE. Upstream's own
    # `__repr__` prints `id(self.grad_fxn)` (ops.py:1396-1398) -- a per-process address -- and
    # no digest of a function object is a digest of anything a second process can rebuild. The
    # presence is the whole reproducible fact: it is what makes a CALL differentiable, and it
    # is what a graph row can be compared on.
    #
    # `hcq` IS COMPARED IN FULL, through `_carg`'s dataclass arm -- its own fields in
    # declaration order. A digest would be stable and would name NOTHING, and "which field of
    # the batch descriptor moved" is the only report this corpus produces. Its members are
    # reproducible: device names are strings, `estimates` is `Estimates(ops, lds, mem)`, the
    # profile key is `UOp.key`'s sha256 (ops.py:265-266) and the slot lists are ints.
    #
    # THE PORT CANNOT CARRY `grad_fxn`, `inline` OR `hcq` (its `CallInfo` is the OLD shape),
    # so `graphcmp.bend`'s `callinfo` keeps this arity and spells those three `m`. A field
    # one side cannot carry is a DISAGREEMENT here, never an omission: dropping the slots
    # would make the two sides agree on a CALL the port cannot represent, which is the one
    # kind of agreement this corpus exists to refuse. The port's `name`/`dtype` have no slot
    # for the mirror reason -- upstream has no such fields -- and `ledger_lines` says so.
    return "cI(" + ",".join([bo(x.grad_fxn is not None), bo(x.precompile),
                             bo(x.precompile_backward), bo(x.inline),
                             ATOMS["none"] if x.hcq is None else _carg(x.hcq)]) + ")"
  if op is Ops.SINK and x is None:
    # DEFECT 17, FOUND BY WIDENING (2026-10-04, `--graph loop`). A SINK's `arg` is
    # `KernelInfo | None` and upstream BUILDS the None one: `hcq_fence` ends in a bare
    # `.sink()` (tinygrad/runtime/support/hcq2.py:412) and so does `usb.py:236`'s helper.
    # MEASURED: the emitter DIED on it --
    #     AttributeError: 'NoneType' object has no attribute 'name'
    # at the `kI(...)` line below, which is this arm -- so a real in-tree kernel could not
    # be diffed at all, and the corpus's silence on `arg=None` SINKs was a CRASH, not an
    # agreement. It is the same shape as defect 13 (`BYTE-IDENTICAL` over two 0-byte files):
    # an emitter that dies is indistinguishable, in a report that only counts rows, from an
    # emitter that has nothing to say.
    #
    # `N` is the right letter and not a new one: `KernelInfo | None` is `Maybe<KernelInfo>`
    # and the port's `AKernel`/`ANone` pair is the same distinction (ops.bend's `Arg`), and
    # `mm`/`mum`/`nm`/`dm` already spell every other optional field with `N`. So the fix is
    # ONE arm, not a new atom, and it is the widening's own lesson applied: a value with no
    # spelling is a hole, and the hole was reached by a graph rather than by reading.
    return ATOMS["none"]
  if op is Ops.SINK:
    # FOUR SLOTS, and the arity is the point. It was three, and the port's emitter wrote
    # TWO (`kI(<name>,<beam>)`, graphcmp.bend), so the texts could not agree for any
    # reason other than "the port renders fewer fields" -- which a differ reports as a
    # disagreement about the graph. The four are `KernelInfo`'s own fields in DECLARATION
    # order (ops.py:1332-1340), minus `estimates` and `kernel`:
    #   * `name`, `beam` -- compared outright.
    #   * `applied_opts` -- the port carries `List<&2, OPT>` now, and `graphcmp.bend`'s
    #     `opt` spells upstream's `Opt(op=...,axis=...,arg=...)` field for field, so the
    #     CONTENTS are compared. The `q` atom was this slot's earlier answer, when the port
    #     typed the list `List<&2,U32>`; the ledger prints its count, which is 0 on both
    #     sides today, and a 0 there is the fact that the refusal is no longer reached.
    #   * `opts_to_apply` -- it was DROPPED ON BOTH SIDES, which is the residual nobody was
    #     looking at: `KernelInfo` (ops.py:1336) declares it, upstream writes it on every
    #     `llm/kernels/amd.py` and `nn/__init__.py` SINK as `opts_to_apply=()` -- an EMPTY
    #     TUPLE, which is not `None` -- and the port's field is `None` (measured, Q1b).
    #     So the two sides genuinely differ here, on every SINK those files build, and
    #     until now this gate could not see that in either direction.
    #   * `estimates: Estimates|None` and `kernel: bool` -- BOTH SIDES CARRY BOTH (MEASURED
    #   2026-10-30: the port's `KernelInfo` is upstream's SEVEN fields, `estimates` as
    #   `Maybe<&2, Estimates>`, and `kernel` since `3fd86533`). Both are CONSTANTS for
    #   every kernel the corpus builds -- `estimates` None because `do_estimates` is a WALL,
    #   `kernel` True because upstream's only `kernel=False` site is
    #   `codegen/__init__.py:426`'s CALLED kernels, which no corpus graph builds -- so a
    #   slot for either would be a LABEL on both sides of every row. Both are named in
    #   `ledger_lines`, printed on every report.
    return f"kI({bstr(x.name)},{tup([_carg(o) for o in x.applied_opts])},{_carg(x.opts_to_apply)},{u(x.beam)})"
  if op is Ops.PROGRAM:
    # `ProgramInfo` HAS SEVEN FIELDS (ops.py:1343-1350) and this form carries SIX of them.
    # The SEVENTH, `target`, is NOT CARRIED, and the ledger below is where that is stated
    # -- with the measurement that says why. Read that ledger row before reading this one.
    #
    # THE THIRD COMPONENT IS `params`, AND IT IS NOT `vars`. **THE OLD SPELLING WAS A
    # DIFFERENT LIST.** MEASURED against upstream's own history: `a6addc2d4` ("buffers and
    # args in any input order", 2026-10-14) changed exactly one line of the class body --
    # `vars: tuple[UOp, ...] = ()` -> `params: tuple[UOp, ...] = ()` -- and changed
    # `from_sink` with it:
    #     -  if u.op is Ops.PARAM and u.addrspace == AddrSpace.ALU: _vars.append(u)
    #     +  if u.op is Ops.PARAM: _params.append(u)
    # so the OLD `vars` was the **ALU-ONLY** list and the NEW `params` is **EVERY** param,
    # both sorted by slot. **THE PORT'S RENAME IS `9974c9d9b`**, and the two lists are
    # DIFFERENT LISTS, not two names for one list: a kernel whose params are all buffers
    # has `vars == ()` and `params == (p0, p1, p2)`. **THE OLD BRANCH WAS STALE CODE THAT
    # WOULD HAVE RAISED** -- MEASURED, at this tree's pin, `hasattr(ProgramInfo(), "vars")`
    # is **False** and `hasattr(ProgramInfo(), "params")` is **True**, so `_carg(x.vars)`
    # raised `AttributeError: 'ProgramInfo' object has no attribute 'vars'` the moment a
    # graph reached this arm. And NO graph reached it: the corpus's 34 graphs produced
    # **ZERO** `pI(` rows, because none of them was a `PROGRAM` at all.
    return "pI(" + ",".join([_prog_sizes(x.global_size), _prog_sizes(x.local_size),
                             _prog_params(x.params), _carg(x.globals), _carg(x.outs),
                             _carg(x.ins)]) + ")"
  return _carg(x, owner)


def _prog_sizes(sizes) -> str:
  """`ProgramInfo.global_size` / `local_size` -- `tuple[int|float, ...]` (ops.py:1344).

  AN INT HERE IS AN I64, and the port holds `H.I64`, so a size is spelled the way the
  SHAPE COLUMN spells a dim: `l<hi>:<lo>` -- `i64` here, `H.i64_text` there. `_carg` would
  have spelled an int with the `u32` atom (`i1`), and the port's `i64s` spells `l0:1`, so
  the two sides would have DISAGREED on two fields that are the SAME value. **THE SIZE
  COLUMN AND THE SHAPE COLUMN ARE THE SAME FACT AND MUST SPELL IT THE SAME WAY**, and
  the shape column is the one the corpus has compared since 2026-10-03.

  A FLOAT is a `sint`'s on the port's side and the port REFUSES a sink whose launch size
  is not an int -- `ProgramInfo.from_sink` answers `None` (`Maybe<&2, ProgramInfo>`) --
  so the float arm is reachable ONLY here. It prints the same `f<bits>` `_carg` prints,
  so a float size is VISIBLE rather than truncated, and a disagreement about one is a
  disagreement about the port refusing to hold it."""
  return "n(" + ",".join(i64(s) if isinstance(s, int) else f32bits(s) for s in sizes) + ")"


def _prog_params(params) -> str:
  """THE THIRD COMPONENT OF `pI(`: the params' FULL `P(...)` RECORDS, in slot order.

  **THE FULL RECORD, AND NOT THE SLOT LIST, AND THE REASON IS A ROW THAT COULD NOT GO
  RED.** A slot list (`n(i0,i1,i2)`) would have been simpler, and it would have been
  WORSE: for a kernel whose params are all buffers, `params`' slots and `globals`' slots
  are THE SAME LIST, so the third component would have been a RESTATEMENT of the fourth
  and could not have failed where the fourth did not. **THE FULL `P(...)` RECORD CARRIES
  WHAT THE SLOT LIST CANNOT**: the ADDRSPACE (`SGLOBAL` against `SALU`), the dtype, the
  size, the device and the name. **THE ADDRSPACE IS THE WHO POINT**: the old `vars` was
  the ALU-ONLY list and the new `params` is every param, so the third component is where
  the corpus can SEE that a buffer param is in the list at all -- and a slot list cannot
  tell an ALU param from a buffer param that happens to share its slot.

  THE `P(...)` SPELLING IS THE CORPUS'S OWN, not a new one: `paramarg` already renders
  a `ParamArg` in thirteen fields in declaration order, and it is already what every
  PARAM NODE's own `arg` column prints. So the third component is the SAME text the
  graph's own PARAM rows carry, which makes the third component a CROSS-CHECK of the
  list against the nodes rather than a second grammar.

  THE OWNER IS THE PARAM ITSELF, so the SIZE is the param's own size -- `paramarg(pa,
  owner)` reads it off `owner.src[0]` (graphcmp.py:703), and a `ParamArg` alone cannot
  reach it. The port's `paramarg(ar, self, pa)` reads it off the same node, so the two
  agree on the one field that needs an owner."""
  return "n(" + ",".join(paramarg(p.arg, p) for p in params) + ")"


def _carg(x, owner: UOp | None = None) -> str:
  """The generic value grammar: one letter per kind, no letter reused, and a NAMED `raw`
  for anything unmapped. A fallback that printed `repr` here would reintroduce the whole
  problem this file exists to remove.

  THE ENUM ARM IS NOT COSMETIC, and the reason is not the one first written down here.
  Before it, `enum.Enum` fell through to the `vars()` arm below and MEASURED
  `carg(Ops.SINK, <a KernelInfo with a non-empty applied_opts>)` DIED with
  `TypeError: vars() argument must have __dict__ attribute`, so a kernelized graph could
  not be emitted at all and the residual was written up as "an `Opt` dataclass the port
  cannot read" when the honest answer was "this emitter raises".

  THE ACTUAL CHAIN, because the obvious explanation is wrong and cost a probe
  (`runs/graphcmp/probe/p12-residual-evidence.py`). It is NOT that an enum member lacks
  `__dict__` -- MEASURED, `vars(OptOps.TC)` returns a real `dict` with four entries and
  three of them (`_value_` 1, `_name_` "TC", `_sort_order_` 0) render perfectly as
  `i1`/`sTC`/`i0` through the arms above. The fourth, `__objclass__`, is THE ENUM CLASS.
  `vars()` on a class returns its `mappingproxy` (17 entries for `OptOps`), the loop walks
  that namespace, and MEASURED the first entry that reaches the `vars()` arm and is not a
  class is `_new_member_`, a `builtin_function_or_method`, which has no `__dict__` --
  `TypeError`. (`_member_map_`, a `dict`, is the second.) So the defect was never "enums
  are special": it was that **the generic `vars()` fallback FOLLOWS `__objclass__` out of
  the value and into its class**, and had it survived it would have emitted a text full of
  dunder names and a recursive walk back through `OptOps.TC` -- the printer instability
  this whole file exists to remove, arriving through the back door.

  Two independent guards, and both are load-bearing: the enum arm stops the walk at the
  value, and the `__dict__ is None` guard at the bottom catches the descriptors had the
  arm not existed. `Ops`, `AxisType` and `AddrSpace` are matched by exact type above, so
  this arm is the one that catches `OptOps` (codegen/opt/__init__.py:6) and anything a
  later commit adds. The member's `name` is its identity -- `list(OptOps)` is
  TC/SPLIT/PADTO/SWAP and `name` is unique per member -- so `name` is what is compared and
  `value` is not."""
  if x is None:
    return ATOMS["none"]
  if isinstance(x, DType):
    return dt(x)
  if isinstance(x, Ops):
    return ATOMS["ops"] + x.name
  if isinstance(x, AxisType):
    return ATOMS["axis"] + x.name
  if isinstance(x, AddrSpace):
    return ATOMS["addr"] + x.name
  if isinstance(x, enum.Enum):
    return ATOMS["enum"] + f"{type(x).__name__}.{x.name}"
  if isinstance(x, bool):
    return bo(x)
  if isinstance(x, int):
    return u(x)
  if isinstance(x, float):
    # THE SAME f32 BITS AS `konst`'s arm, and for the same measured reason: a float can
    # reach `_carg` outside a CONST -- `ProgramInfo.global_size` is `tuple[int|float, ...]`
    # (ops.bend:1352) -- and `repr` there would be the `ConstFloat` SUBCLASS's repr, i.e.
    # Python's repr inside a structural field. Two call sites, one spelling, so the two
    # columns cannot drift apart the way the CONST arm and this one did.
    return f32bits(x)
  if isinstance(x, str):
    return bstr(x)
  if isinstance(x, bytes):
    # CONTENT, and this is a WIDENING rather than a retune. It used to be
    # `ATOMS["bytes"] + str(len(x))`, on the stated reason that "the port cannot fill
    # it" -- a reason that was TRUE when this line was written and is FALSE now.
    # MEASURED 2026-10-04 in `tinybendygrad/uop/ops.bend`: `ABlob{bs: List<&2, U32>}`
    # (:1062) holds the BYTES, not the length -- the header at :1793 records the change
    # and why ("`ABlob{n: U32}` -- the LENGTH -- and two different same-length blobs were
    # then the same node"), and `eq_arg.ABlob` (:1801) compares `bs` element-wise. So the
    # port CAN now tell `b"aaaa"` from `b"bbbb"` and a length-only column was refusing a
    # comparison the port is able to make.
    #
    # WHAT IT COST TO LEAVE IT, measured on `--plant bytes`, which hangs `b"aaaa"` and
    # `b"bbbb"` off the matmul: the two differ upstream (different ucache keys,
    # ops.py:201) and this column printed `arg=y4` for BOTH, so a graph differing only in
    # blob content scored identical. Two same-length blobs are now two different `arg`
    # texts and the differ names them.
    #
    # WHAT IS STILL NOT COMPARABLE, and is now the whole of the `y` residual: a bytes
    # CONST. Upstream's `PyConst` includes `bytes` (ops.py:122) and the port's `Const`
    # does NOT -- `ops.bend:808-811` is `CBool{} | CInt{} | CFloat{} | CInvalid{}` and
    # graphcmp.bend's `konst` has no bytes arm, so there is no port spelling at all.
    return ATOMS["bytes"] + " n(" + ",".join(u(b) for b in x) + ")"
  if isinstance(x, (tuple, list)):
    return tup([_carg(e) for e in x])
  if isinstance(x, UOp):
    # An ARG may hold a UOp: `Ops.PYLITERAL`'s literal and `Ops.MSELECT`'s matcher
    # (ops.bend:907-911). This was `ATOMS["str"] + "<uop>"`, which is a STRING atom --
    # so a PYLITERAL holding a UOp was indistinguishable from a PYLITERAL holding the
    # five-character string `<uop>`, and `selfcheck`'s distinctness claim did not cover
    # it because both sides made the same substitution. It is its own letter now.
    #
    # THE JUSTIFICATION THE OLD COMMENT GAVE WAS FALSE, and measuring it is the reason
    # this is a refusal rather than a fix. The comment said "the arg's identity is
    # already carried by the graph's `src` edges". MEASURED, calling CPython:
    #   `p = UOp(Ops.PYLITERAL, (), (UOp.const(4),))`  ->  `len(p.src) == 0` and
    #   `p.toposort(enter_calls=True) == [p]` -- the nested UOp is in NEITHER. So it has no index in the
    #   toposort this file numbers arenas by, and there is no arena index to compare. The
    #   port's only carriers are `ATuple`/`TTuple` of U32, and `ATuple` also serves
    #   PERMUTE, where the U32s are LITERAL ints (graphcmp.bend's own matmul builds
    #   `O.ATuple{[0, 2, 1]}` for PERMUTE), so the two readings cannot be told apart from
    #   the value. Hence: both sides emit `u`, the ledger counts it, and `--plant pyuop`
    #   shows the resulting node as one-sided rather than as agreement.
    return ATOMS["uop"]
  if isinstance(x, ParamArg):
    return paramarg(x, owner)
  if type(x).__name__ == "Invalid":      # dtype.py:32; a CONST holding one is a refusal
    return ATOMS["invalid"]
  if hasattr(x, "__dataclass_fields__"):
    return f"{type(x).__name__}(" + "".join(
      f"{n}={_carg(getattr(x, n))}" for n in x.__dataclass_fields__) + ")"
  d = getattr(x, "__dict__", None)
  # `None` here is an object with no instance dict -- a slot-only class, a C type. The
  # old `vars(x)` raised on those (the enum case above, reached first now); `raw` is the
  # NAMED refusal the grammar promises, and it is visibly a refusal rather than a value.
  if d is None:
    return f"raw({type(x).__name__})"
  return f"{type(x).__name__}(" + "".join(
    f"{k}={_carg(v)}" for k, v in d.items() if k != "grad_fxn") + ")"


def size_of(n: UOp) -> int | None:
  """WHERE `size` WENT. Upstream commit `72f98ffe0` (2026-10-06, "move size from ParamArg
  to src (#18624)") DELETED `size: int|None` from `ParamArg` and moved the element count
  into `src[0]`. MEASURED against upstream `002630241`, not remembered:

    * `tinygrad/uop/ops.py:24-40` -- the `ParamArg` record now starts
      `slot, dtype, vmin_vmax, ...` with NO `size` anywhere.
    * `ops.py:353-358` -- `_shape` for `BUFFER | ALLOC | PARAM` reads
      `assert len(self.src[0].as_shape) <= 1` then `return self.src[0].as_shape`.
    * `ops.py:103-107` -- `shape_to_shape_arg`: a 1-tuple becomes that element itself, and
      the EMPTY tuple becomes `UOp(Ops.STACK)` with NO src.
    * `ops.py:783-786` -- `as_shape`: a `CONST` is `(self.val,)`, an empty `STACK` is `()`.
    * `ops.py:1211-1221`, `:1180-1183`, `:833-836`, `:838-841`, `:997-999` -- EVERY
      constructor (`param`, `alloc`, `placeholder`, `new_buffer`, `from_buffer`) writes
      `src[0]`, and `variable`/scalar-`param` write the empty `STACK`.

  So `None` (the scalar case the old `size: int|None` spelled) is `src[0]` being an empty
  `STACK`, and an int is `src[0]` being a `CONST`. `as_shape` CAN return a simplified
  symbolic `UOp` in principle, so the `isinstance` arm below is a named refusal rather
  than an assumption: `gates/corpuslane-gate.py` records how often it fires."""
  src = n.src[0].as_shape if len(n.src) else ()
  return src[0] if src and isinstance(src[0], int) else None


def _size(owner: UOp | None) -> str:
  return ATOMS["none"] if owner is None or size_of(owner) is None else u(size_of(owner))


def paramarg(pa: ParamArg, owner: UOp | None = None) -> str:
  # Field 11 (`buffer`) is PRESENCE and nothing else, and that is a CHANGE, not a
  # restatement. It used to be `f"realized{u(pa.buffer)}"`, which is `"realized" + "i" +
  # str(<Buffer>)` -- MEASURED on `Tensor.empty(4,3).realize().uop`:
  #     P(i1,Df32,i12,N,N,N,SGLOBAL,sCPU,b0,N,
  #       realizedi<buf real:False device:CPU size:12 dtype:dtypes.f32>,b0,N)
  # so the normal form carried a DEVICE OBJECT REPR, which is the one thing R7 exists to
  # forbid, and the header claimed otherwise. That repr embeds `dtypes.f32` (the token
  # that moves between upstream commits, R3) and `real:<bool>` (an allocation state), and
  # `Buffer` has no `slot` attribute at all -- MEASURED -- so there was never a slot
  # there to compare. Everything about a Buffer that IS stable and IS meaningful --
  # `size`, `dtype`, `device`, `offset` -- is ALREADY one of ParamArg's own fields and is already compared above, so presence is the finest split the two sides
  # can both make. `trace_num` is a per-process counter and is never read.
  #
  # `N` FOR ABSENCE, and this is a TEXT change from the `unrealized` it replaces -- on
  # both sides, so the comparison is untouched. Two reasons, both measured. `unrealized`
  # CONTAINS `realized` as a substring, so any substring scan over an arg counts the
  # absent case as a present one. And it starts with the ledger's `u`, so at a value
  # position -- which is exactly where it sits -- `at_value` counts a nested UOp that is
  # not there. `selfcheck` asserts the collision is gone. The uniform `N` is also what
  # the other six `Maybe` fields of this same record already render, so the record has
  # ONE spelling for absence instead of two.
  return "P(" + ",".join([
    u(pa.slot), dt(pa.dtype),
    _size(owner),
    "r(" + i64(pa.vmin_vmax[0]) + "," + i64(pa.vmin_vmax[1]) + ")" if pa.vmin_vmax is not None else ATOMS["none"],
    bstr(pa.name) if pa.name is not None else ATOMS["none"],
    ATOMS["addr"] + (pa.addrspace.name if pa.addrspace is not None else "None"),
    _carg(pa.device),
    bo(pa.volatile),
    "n(" + u(pa.image[0]) + "," + u(pa.image[1]) + ")" if pa.image is not None else ATOMS["none"],
    ATOMS["buf"] if pa.buffer is not None else ATOMS["none"],
    bo(pa.bind_on_realize),
    _carg(pa.val)]) + ")"


def cshape(n: UOp) -> str:
  """R4. Three values, and MEASURED 2026-10-03: one of them is DEAD on this side.
  `UOp.shape` is a property that raises IFF `_shape is None` (ops.py:455), so it NEVER
  RETURNS `None` and the `N` arm below cannot fire. Probed over every op in the upstream
  no-shape list (IF BARRIER SINK REWRITE_ERROR ENDIF BACKEDGE GROUP LINEAR PROGRAM SOURCE,
  ops.py:331-338) plus a void `INS` and a `PYLITERAL`: in all twelve, `_shape is None` AND
  `shape` raises (`runs/graphcmp/probe/p9-shape-none.py`).

  The arm is KEPT and counted rather than deleted, because a deleted branch is a claim and
  a counter is a measurement: `SHAPE_NONE_HITS` is printed on every report, so "this never
  fires" is asserted by the run that says so instead of by a comment that can rot.

  THE COLLISION THIS EXPOSED, which is the finding and not the fix. The bend side spells
  "the op has no shape" as `N`, so the two sides were using ONE letter for TWO different
  facts and only the py side's copy was unreachable. It stayed invisible until a graph
  with a shape-less node existed: `--graph sink` (added for this unit) is the first, and it
  reported `MISMATCH SINK py#2 vs bend#2 shape py=R bend=N` -- a rung-1 field mismatch on a
  node whose CORE MATCHED, which by this file's own measured theorem cannot mean the graphs
  differ. It means the two `_shape` implementations disagree, and here is which one is
  wrong: upstream's `shape` RAISES for every no-shape op, so the faithful rendering of
  "no shape" is `R` on both sides, and graphcmp.bend now emits `R` for its `Some{None}`.
  The port's OTHER no-Derived state (the fold produced nothing for this node) is a
  port-only fact with no upstream counterpart at all, and it gets its own atom, `?`, so a
  fold that stops settling cannot read as an agreement with a raise."""
  global SHAPE_NONE_HITS
  try:
    shp = n.shape
  except RuntimeError:
    return "R"
  if shp is None:
    SHAPE_NONE_HITS += 1
    return "N"
  return "(" + ",".join("U" if isinstance(d, UOp) else i64(d) for d in shp) + ")"


def flat(x) -> list:
  """Flatten nested int tuples into one list of ints. R5's axis-id tail is the ONE arg
  that nests (ops.py:643 `arg=(axis_type, axis_id)`), and the port cannot hold the
  nesting -- `ARange{ids: List<&2, U32>}` plus `Arena.shp`'s DEPTH is its whole
  representation (ops.bend:2500 "ARange stores the ints only", and :1097-1101). So the
  faithful common normal form for a RANGE arg is `flat(axis_id)` plus `depth`, which is
  exactly the pair the port stores and nothing either side has to invent.

  BEFORE this, the nested case was rendered by `str(tuple)` INSIDE a `u32` atom --
  `u((0,1))` is the six characters `i(0, 1)` -- which is Python's repr doing the work
  inside a structural field. MEASURED on the old spelling: `UOp.range(4, (0,1))` emitted
  `rg(i2,XWEAK,n(i(0, 1)))`, a shape the port cannot produce for any ids at all."""
  if isinstance(x, tuple):
    return [e for t in x for e in flat(t)]
  return [x]


def argdepth(x) -> int:
  """How many times a RANGE arg's `axis_id` -- `x[1]`, the second slot of `arg` -- is
  NESTED. Split out of `cdepth` because `carg` needs it too (R5 is in the `arg` text AND
  in its own field, deliberately, so a disagreement in either place is a disagreement)."""
  ids, k = x[1], 0
  while isinstance(ids, tuple):
    ids, k = ids[0], k + 1
  return k


def cdepth(n: UOp) -> int:
  """R5. Only a RANGE's `axis_id` can nest; `UOp.new` stores 0 for everything else.

  MEASURED 2026-10-04, and this was WRONG BY ONE until the first graph reached a RANGE.
  The old body walked `n.arg[1:]`, and `arg` is a 2-TUPLE, so `arg[1:]` is a tuple for
  EVERY RANGE -- it counts the tuple-ness of the ARG, not the nesting of `axis_id`, and
  the port's `Arena.depth` (ops.bend:1097-1101) counts the latter. MEASURED over four
  fixtures, calling CPython for both numbers (RE-MEASURED 2026-12-06 at this pin, where the
  axis type is `LOOP`: `UOp.range`'s default moved from `WEAK` in the re-vendor, and the
  COLUMN below is what moved, not the depth):

      axis_id    graphcmp (old)   Arena.depth   u.arg
      0           1                 0             (AxisType.LOOP, 0)
      (0,)        2                 1             (AxisType.LOOP, (0,))
      (0, 1)      2                 1             (AxisType.LOOP, (0, 1))
      ((0, 1),)   3                 2             (AxisType.LOOP, ((0, 1),))

  Off by one on all four. It was invisible for a measured reason and not a lucky one:
  NO graph emitted before 2026-10-04 contained a RANGE, so `cdepth` returned 0 on the py
  side and `Arena.depth` returned 0 on the bend side and THE TWO ERRORS CANCELLED. A
  field that reads equal because both sides are wrong is worse than a field that is not
  compared, and the only thing that found it was adding a graph that reaches the field.
  The port's own header already had the right definition in prose ("0 = flat
  `(at, *ints)`; N>0 = `arg[1]` nested N times", ops.bend:1097) and this file did not
  match it. Now it does: `arg[1]`, walked while it is a tuple.
  """
  return argdepth(n.arg) if n.op is Ops.RANGE else 0


# **R6 IS GONE BECAUSE UPSTREAM DELETED ITS SUBJECT** (`PARITY.md` §118): `UOp.tagstr` and `UOp.tag` are
# absent from the vendored `tinygrad/` at HEAD (`find tinygrad -name '*.py' | xargs grep -ln tagstr` answers
# nothing), so the column this file used to emit -- `ctag(n.tag)`, `bool | str | int | tuple[UOp,...] | None`
# -- had no counterpart on the CPython side and the corpus stopped dead on `allred` with
# `AttributeError: 'UOp' object has no attribute 'tag'`. **A FIELD ONE SIDE CANNOT PRODUCE IS NOT A CHECK**,
# so the column is DELETED rather than emitted as a constant on both sides: a constant is a label, and this
# file's own rule is that every field must be able to go red. The port's arena still CARRIES a tag; that is
# dead state with a named removal (§118), and once it is gone the two models agree again by ARITY and not by
# agreement on a string.


def row_of(n: UOp, k: int, ix: dict) -> str:
  return " ".join(chunk(v) for v in [u(k), n.op.name, n.dtype.name, cshape(n), u(cdepth(n)),
                                     carg(n.op, n.arg, n), tup([u(ix[id(s)]) for s in n.src])])


# ---------------------------------------------------------------------------
# THE GRAPHS. Real, and LAZY (never realized), because a realized BUFFER carries a device
# `Buffer` the port cannot name.
def g_matmul():
  """`(Tensor.empty(4,3) @ Tensor.empty(3,5)).uop` -- 18 nodes of ALLOC, CONST, STACK,
  RESHAPE, PERMUTE, MUL and REDUCE, every one of which the port can build."""
  from tinygrad import Tensor
  return (Tensor.empty(4, 3) @ Tensor.empty(3, 5)).uop


def g_reduce():
  """`Tensor.empty(4,8).sum(axis=1).uop` -- a second real graph, and the one whose CONST
  seed is NOT weakint (a sum starts from `acc_dtype.const(0)`), which is R3's real test."""
  from tinygrad import Tensor
  return Tensor.empty(4, 8).sum(axis=1).uop


def g_buffer():
  """`Tensor.empty(4,3).realize().uop` -- MEASURED: five nodes, BUFFER CONST CONST STACK
  RESHAPE, the ALLOC having become a BUFFER. This is the graph that exercises `ParamArg`'s
  ELEVENTH field, which no lazy graph can carry, so the `z` atom is diffed for real rather
  than asserted in a comment. Its ParamArg is the same as the matmul's ALLOC except that
  `buffer` is a device `Buffer` instead of None.

  MEASURED, and it is why the fixture is not the matmul with one word changed:
  `Tensor.empty(4,3)` builds `ALLOC(ParamArg(slot=0, ..., bind_on_realize=True))` and
  `.realize()` replaces it with `BUFFER(ParamArg(slot=1, ..., buffer=<Buffer>,
  bind_on_realize=False))`. Realize MINTS A FRESH ParamArg -- `UOp.new_buffer`,
  ops.py:1208, `if slot is None: slot = next(UOp.unique_num)` -- so a realized buffer's
  slot is not the ALLOC's slot and its `bind_on_realize` is not the ALLOC's."""
  from tinygrad import Tensor
  t = Tensor.empty(4, 3)
  t.realize()
  return t.uop


def g_sink():
  """`UOp(Ops.SINK, (UOp.const(4),), KernelInfo())` -- the graph that exercises the SINK
  arg, and so the four-slot `kI(..)` and the `R` shape value (MEASURED: `UOp.shape` on a
  SINK raises `RuntimeError`, ops.py:455, so the shape column is `R` and not `N`). All
  five `KernelInfo` fields are at their defaults, which is the only value BOTH sides can
  produce: the port's `KernelInfo.of()` is `{"test", Nil{}, None{}, 0}` and no port file
  ever writes a non-empty option list."""
  from tinygrad.uop.ops import KernelInfo, UOp
  return UOp(Ops.SINK, (UOp.const(4),), KernelInfo())


def g_range():
  """`UOp.range(4, (0, 1))` -- 2 nodes, and the FIRST graph whose `depth` field is
  non-zero on EITHER side. MEASURED, calling CPython: `cdepth` is 1 and `u.arg` is
  `(AxisType.LOOP, (0, 1))` at this pin -- it was `(AxisType.WEAK, ...)` before the
  re-vendor, whose 366 commits changed `UOp.range`'s DEFAULT (`ops.py:611`), so this
  value is what the constructor answers TODAY and not a value chosen to match a row.
  Every graph above reads `depth=i0` on both sides, so R5 was a field that had never been
  asked a question."""
  return UOp.range(4, (0, 1))


def g_rangeflat():
  """`UOp.range(4, 0)` -- 2 nodes, `depth` 0, the flat reading. It exists to be
  COMPARED WITH `g_range` (`cross`): same op, same dtype, same `()` shape, same `N` tag,
  and the pair differs in exactly two of the eight fields -- `depth` and `arg`."""
  return UOp.range(4, 0)


def g_cast():
  """`Tensor.empty(4,3).cast(dtypes.half).uop` -- 6 nodes. MEASURED, calling CPython: the
  new node is a `CAST` whose arg is a BARE `DType` (`Df16`), which is the `ADt` arm of
  the arg taxonomy. No graph before this one emitted a `DType` as a WHOLE arg -- every
  `D<name>` was a `ParamArg` FIELD -- so `carg`'s `isinstance(x, DType)` arm had no
  fixture, and neither did graphcmp.bend's `case O.ADt{ad}`. The second dtype in the
  graph also makes R3's `name` (`f16`, not `float`) load-bearing rather than uniform."""
  from tinygrad import Tensor
  return Tensor.empty(4, 3).cast(dtypes.half).uop


def g_special():
  """`UOp.special(4, "inf")` -- 2 nodes, and the `AStr` arm on a node that is not a
  `SINK`. MEASURED: the arg is `sinf`, so a bare string atom is separated from
  `KernelInfo.name`'s use of one (which sits inside `kI(..)`)."""
  return UOp.special(4, "inf")


def g_binblob():
  """`UOp(Ops.BINARY, (matmul,), b"tiny")` -- 19 nodes, and the graph that makes the `y`
  residual LIVE instead of 0. Four graphs shipped with the `bytes` ledger row reading
  `py=0 bend=0`, which is a fact about the fixture and not about the port. This fixture
  carries a blob. MEASURED, calling CPython: the BINARY's shape is `(4,)` -- `ops.py:365`
  `case Ops.BINARY: return (len(self.arg),)` -- its dtype is `u8` and its arg is `y4`.

  It is BINARY UNDER the matmul rather than beside it, so the denominator is 19 nodes and
  not 1: `AGREE` on one node is not a claim.

  `base("matmul")` AND NOT `g_matmul()`, and that is measured rather than stylistic.
  `Tensor.empty` mints a FRESH `ParamArg.slot` from a process-global counter, so building
  the matmul twice in one process gives ALLOCs slots (0,1) and then (1,2) -- and the port
  emits slots (0,1) because it has one arena. MEASURED: emitting `binblob` after
  `matmul` in the same process reported `ONLY-BEND` ALLOCs on a `slot` field and nothing
  else, which is the harness disagreeing with itself about the fixture rather than the
  port disagreeing with tinygrad. `base` is the cache that makes the emission
  order-independent, and `cross` needs that: it compares two graphs in ONE process."""
  return UOp(Ops.BINARY, (base("matmul"),), b"tiny")


def g_group():
  """`UOp.group(sh + sh, sh * sh)` over `sh = Tensor.empty(4,3).uop` -- 8 nodes, and the
  first graph whose shared node has a real SUBTREE under it. `GROUP` is the op that makes a
  linearized program a graph rather than a tree.

  MEASURED, calling CPython (`.agents/slop/graphcmp-p13-ops.py`, Q2): the toposort is
  ALLOC CONST CONST STACK RESHAPE ADD MUL GROUP and the RESHAPE has **2 distinct parent
  NODES** (the ADD and the MUL) over **4 in-edges**, because each of ADD and MUL carries the
  SAME child index twice -- `src=n(i5,i5)` on both. So the three things this fixture adds
  are a shared non-CONST node, a repeated child index, and `GROUP` itself.

  NOT "the first shared node", and the false version of that claim is LIMITS #16. The
  matmul ALREADY shared four nodes -- `CONST#2 2e/2p`, `CONST#3 4e/4p`, `CONST#6 2e/2p`,
  `CONST#10 2e/2p`: the shape literals 4/3/1/5, reached from two to four STACKs each. So
  the differ HAD placed a node by up to four parents before this round; what it had never
  done is place a shared node that is not a leaf, and it had never seen a repeated child
  index. Every report now prints `# MULTI-PARENT NODES (op#id in-edges/parents)` for both
  sides, which is how the wrong claim was caught.

  `UOp.group` takes the ONE-arg identity (`ops.py:558-560`, `if len(srcs) == 1 and
  isinstance(srcs[0], UOp): return srcs[0]`), which is why the corpus needed at least
  TWO srcs: a one-src GROUP is not a GROUP at all and would have reached nothing."""
  from tinygrad import Tensor
  sh = Tensor.empty(4, 3).uop
  return UOp.group(sh + sh, sh * sh)


def g_commute():
  """`UOp.group(a+b, a!=b, a.maximum(b), a&b, a|b, a^b)` over two `Tensor.empty(4,3)` --
  14 nodes, and it takes the commutative coverage from ONE op of eight to SEVEN.

  Every rung was chosen by MEASUREMENT, not by reading `GroupOp.Commutative`: each
  candidate Tensor operation was emitted and its NODE ops tabulated
  (`.agents/slop/graphcmp-p13-ops.py`, Q3), and the table is the reason this graph has six
  srcs and not one:

      a + b            -> ADD     (and only ADD)
      a != b           -> CMPEQ   (dtype bool, so it also tests the CMPLT/CMPEQ/CMPNE
                                    arm of `dtype_from_uop`, which no graph reached)
      a.maximum(b)     -> MAX
      a & b            -> AND
      a | b            -> OR
      a ^ b            -> XOR     (reachable on FLOAT operands here, which is itself
                                    worth knowing: `a^b` on f32 is an XOR node)

  **AND **THE **`a != b` **SPELLING **IS **`CMPEQ(CMPEQ(a, b), CONST false)`** -- **MEASURED
  **ON **CPYTHON **AT **THE **PIN **`f5ac54685074`** **2026-11-11**:
  ```
  the != node: Ops.CMPEQ
    src: Ops.CMPEQ srcs: [Ops.RESHAPE, Ops.RESHAPE]
    src: Ops.CONST srcs: []
  ```
  **AND **THAT **IS **UPSTREAM's **`ne` **AT **THE **PIN**: **`mixin/elementwise.py:332-333`
  **IS ** `return self.eq(x).logical_not()`**, **`:335-336` **IS ** `return
  self._binop(Ops.CMPEQ, x, False)`**, **AND **`:49-57` **IS ** `return
  self.cast(dtypes.bool).eq(False)`**.**

  **AND **THIS **DOCSTRING **USED **TO **SAY **`CMPNE`**, **AND **THE **PORT's **OWN
  **DRIVER **(`graphcmp.bend`'s **`g_commute`) **BUILT **A **RAW **`CMPNE`** -- **AND
  **THEY **AGREED **WITH **EACH **OTHER **AND **DISAGREED **WITH **CPYTHON**, **AND **THEY
  **WERE **STALE **IN **THE **SAME **DIRECTION**, **WHICH **IS **THE **ONE **WAY **A
  **SELF-CONSISTENT **ORACLE **HIDES **A **DEFECT**: **THE **`commute` **GRAPH **AGREED
  **WITH **A **STALE **INSTRUMENT **AND **THE **CORPUS **COULD **NOT **SEE **THE **DRIFT
  **UNTIL **THE **PORT's **OWN **`eq`/`ne` **FAMILY **WAS **SPELLED **THE **PIN's **WAY,
  **AND **THE **TWO **HALVES **DISAGREED.  **A **PAIR **OF **AGREEING **INSTRUMENTS
  **IS **NOT **A **WITNESS, **AND **ONLY **THE **CPYTHON **SIDE **IS **THE **WITNESS.****

  **AND **THE **OLD **CLAIM **"the **eighth, **`CMPEQ`, **is **NOT **reachable **from **an
  **eager **graph **at **all"** **IS **FALSE **AT **THE **PIN** -- **`CMPEQ` **IS **THE
  **NODE **`a != b` **BUILDS**, **AND **THE **`CMPNE` **ARM **OF
  **`dtype_from_uop` **IS **STILL **EXERCISED **BY **THE **`CMPEQ` **NODE**, **WHOSE
  **DTYPE **IS **THE **BOOL **ONE**.  **AND **`UOp` **STILL **HAS **NO **`cmpeq`/`cmpne`
  **METHOD** (`[a for a in dir(UOp) if 'cmp' in a.lower()]` **IS **`[]`**, **because
  **`UOp.__eq__` **IS **OVERRIDDEN **FOR **THE **UCACHE **AND **ANSWERS **A **PYTHON
  **`bool`**) -- ****BUT **`a != b` **IS **`UOp.__ne__`**, **WHICH **AT **THE **PIN **IS
  **`self is not other`** ... **AND **THAT **IS **A **PYTHON **IDENTITY **CHECK **AND **NOT
  **A **GRAPH **NODE**, **SO **THE **ORACLE's **`a != b` **IS **THE **`Tensor`'s **AND
  **NOT **THE **`UOp`'s** -- **AND **THE **`UOp`s **ARE **THE **Tensors' **`.uop`s.**

  The two ALLOCs are `Tensor.empty(4,3)` twice, so their `ParamArg.slot`s are 0 and 1 --
  `Tensor.empty` mints from a process-global counter and `base()` builds this graph
  exactly once. Each RESHAPE has SIX parents, which is the widest fan-in in the corpus."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3).uop
  b = Tensor.empty(4, 3).uop
  return UOp.group(a + b, a != b, a.maximum(b), a & b, a | b, a ^ b)


def g_indexed():
  """`UOp.sink(p.index(UOp.const(0)).barrier(UOp.range(UOp.const(4), 0, AxisType.LOOP)),
  arg=KernelInfo())` over `p = UOp.param(0, dtypes.float, 8, device="CPU", name="p0")` --
  7 nodes, and the graph that reaches the three ops that make a program a PROGRAM rather
  than a value: PARAM (a readable slot), INDEX (an addressing op) and BARRIER (a
  synchronisation op). MEASURED: the op sequence is PARAM CONST INDEX CONST RANGE BARRIER
  SINK, `INDEX`'s dtype is `f32` and its shape is `()` -- `ops.py:143-146` returns
  `b.dtype` because `src[0]` is not a PARAM-with-an-image-shape -- and `BARRIER`'s is
  `void` with NO shape (`ops.py:334`), so its shape column is `R`.

  `AxisType.LOOP` is what `UOp.range` DEFAULTS to at this pin, so it is not a choice the
  fixture makes and it no longer distinguishes this graph: before the re-vendor the default
  was `WEAK` and `range`/`rangeflat` carried that spelling, which made this the first
  non-WEAK `X` atom in the corpus. MEASURED 2026-12-06: with the default at `LOOP`, the
  corpus's non-default axis spellings are `WEAK` (`lin`'s split range, built by the
  scheduler and not by this constructor) and `DEVICE` (`unshard`). The AXIS-TYPE census is
  therefore WEAK->LOOP reversed, and any coverage claim written against the old reading is
  stale rather than wrong.

  `KernelInfo()` is the DEFAULT and therefore the only SINK arg both sides can produce;
  `opts_to_apply` is `None` upstream here, which is the measured reason `g_sink` agrees
  in its fourth slot."""
  from tinygrad.uop.ops import KernelInfo
  p = UOp.param(0, dtypes.float, 8, device="CPU", name="p0")
  r = UOp.range(UOp.const(4), 0, AxisType.LOOP)
  return UOp.sink(p.index(UOp.const(0)).barrier(r), arg=KernelInfo())


def _storage(op: Ops, slot: int, dtype, size: int | None = None, **arg) -> UOp:
  """THE ONLY WAY THIS FILE MINTS A `BUFFER`/`ALLOC`/`PARAM` BY HAND, and it is here
  because the re-vendor of 2026-10-17 made the obvious spelling a SILENT WRONG ANSWER.

  Upstream `72f98ffe0` DELETED `size` from `ParamArg` and moved the element count to
  `src[0]`. A hand-written `UOp(Ops.BUFFER, src=(), arg=ParamArg(1, dtypes.float, 16,
  device="CPU"))` therefore means, under the CURRENT record:

      src       = ()   -> `_shape` raises `IndexError` at ops.py:356 on `src[0]`
      vmin_vmax = 16   -> not a size; multiple_of/name/addrspace/device shift one place

  (`multiple_of` has since been DELETED upstream as well, so the shift example below now moves
  `name` where it once moved `multiple_of` -- the point is the SHIFT and not the field list.)
  and the SHIFT IS THE PART THAT MATTERS: where the node HAS a `src`, nothing raises at
  all and the graph is simply WRONG. This file had 6 such call sites (`_variable`,
  `g_loop`, `g_gate` x2, `g_getaddr`, `plant_dtype`) and MEASURED `_variable`'s silent
  corruption: `ParamArg(0, weakint, None, (1,100), 1, "n", AddrSpace.ALU)` reads back as
  `multiple_of=(1, 100), name=1, addrspace=AddrSpace('n')`.

  So `**arg` is KEYWORD-ONLY, on purpose: a `ParamArg` that loses a field can then only
  raise `TypeError: unexpected keyword argument`, never quietly move a value into the
  wrong slot. `gates/corpuslane-gate.py` is what makes that true rather than intended --
  it runs every graph and every plant and fails on any raise."""
  from tinygrad.uop.ops import ParamArg
  return UOp(op, src=(UOp(Ops.STACK),) if size is None else (UOp.const(size),),
             arg=ParamArg(slot, dtype, **arg))


def _variable(name: str, slot: int = 0):
  """A scalar ALU PARAM with a VALUE RANGE and no size -- what puts a symbolic dim into a
  shape. It is `UOp.variable(name, 1, 100)` (ops.py:1014-1018) with the SLOT SPELLED.

  WHY THE SLOT IS SPELLED RATHER THAN `UOp.variable(...)`, which is upstream's own
  spelling and hard-codes `slot=-1`: the port's `ParamArg.slot` is a `U32` (ops.bend:871)
  so `-1` has NO port spelling at all, and the tree has TWO conflicting sentinels for it
  -- `schedule/__init__.bend:1100` writes `0` and says "The slot is `None` in Python's
  `-1`; nothing in this file reads a slot, so it is 0 here", while
  `uop/ops.bend:3566` calls any slot other than 0/1 "the free Variable sentinel" and
  uses `4294967295` for its own absent case. The two disagree, so EITHER spelling makes
  this graph disagree on the `arg` column for a reason that is not the subject under
  test, and the disagreement CASCADES (a different `arg` is a different `core`, so every
  consumer of the PARAM moves to rung 3 and the report names nothing).

  MEASURED, so the substitution is not a silent change of subject: the thirteen fields
  compared one by one differ in EXACTLY ONE (`slot`), i.e.
  `replace(UOp.variable('n',1,100).arg, slot=0) == the spelled arg` is `True`, and the
  RESHAPE's dim-0 IS the PARAM object itself either way (`r1.shape[0] is v` and
  `r2.shape[0] is n0`, both `True`) with the same rendered shape text `(U,l0:4)` and the
  same dtype -- so the slot does not reach `as_shape`'s `ssimplify` arm at all. (The two
  RESHAPEs are still UNEQUAL as UOps, because `UOp.__eq__` is the structural eq and the
  args differ; that is what makes them two arena nodes rather than one.)
  The graph therefore differs from upstream's by exactly one integer that neither the
  shape nor the fold reads. The AMBIGUITY ITSELF is reported in `graphcmp-LIMITS.md` as a
  normal-form defect found by widening and NOT fixed, because choosing a sentinel is an
  owner decision and not a harness one."""
  from tinygrad.dtype import AddrSpace
  return _storage(Ops.PARAM, slot, dtypes.weakint, None,
                  vmin_vmax=(1, 100), name=name, addrspace=AddrSpace.ALU)


def g_sym():
  """`UOp.group(RESHAPE(a, STACK(n, CONST 4)), RESHAPE(a, STACK(m, CONST 4)))` with
  `a = Tensor.empty(4,3).uop`, `n = _variable("n")` and `m = _variable("m")` -- 12 nodes,
  and the graph that makes the SYMBOLIC-DIM limit a MEASUREMENT.

  MEASURED, calling CPython (`.agents/slop/graphcmp-p13-ops.py`, Q4):
    * the two RESHAPEs' shape columns are `(U,l0:4)` and `(U,l0:4)` -- IDENTICAL, so the
      shape field alone CANNOT tell them apart, which is the limit the limits file states;
    * their `src` fields are `n(i5,i7)` and `n(i5,i10)`, whose cores DIFFER because the
      STACK's children differ, and the PARAMs' `arg` columns differ in ParamArg's sixth
      field (`sn` against `sm` -- `name`, ops.py:32), so the differ separates the two
      symbolic dims at RUNG 1 through two independent fields;
    * so `U` is not a hole in the differ's identity, it is a hole in the SHAPE COLUMN
      alone, and the resolution of the limit is that exact statement.

  AND THE PORT USED TO BE UNABLE TO BUILD IT AT ALL, which this graph made loud rather than
  asserted and which is now RESOLVED. THE BEFORE, because the row's value is in the
  distance: `uop/fold.bend`'s `marg.of` answered `None{}` -- `(ssimplify(self),)`, the
  `ssimplify` wall -- for any STACK element that is not a CONST (`marg.step`'s
  `case None{}` set `ok=False`), and `graphcmp.bend`'s `shape_str` spells that `None` as
  `?`. So the port's two RESHAPEs read `?` where CPython reads `(U,l0:4)`, on MATCHING
  cores, which by this file's own measured theorem cannot mean the graphs differ: it meant
  the two `_shape` implementations disagreed. The port's OWN ledger recorded the same wall
  ("nothing in this tree can mint one" -- `O.SU` had a constructor and no caller), so this
  graph was that claim with a denominator on it, and it is what made the `?` ledger marker
  live for the first time.
  THE AFTER, MEASURED: `fold.bend`'s `sym_dim` (fold.bend:1243) mints the `O.SU`, its
  `dim_str` prints `U(Ops.PARAM:n)` so the two dims are NAMED rather than both blank, and
  `reshape_ok` reads `resolve`'s `False` default instead of demanding a provable product.
  `diff --graph sym` is AGREE at 12 of 12 with `?=0`, and the port builds the graph node
  for node -- 12 on both sides, and the canonical files are byte-identical. **It was two
  port defects**: reverting `reshape_ok`'s `sym` arm alone puts this graph back to
  `?=0/6` and DISAGREE, which is `runs/margsym/M16-sym-DISAGREE.txt`.

  CONSEQUENCE FOR THE ARTEFACT, stated rather than buried: `diff --graph sym` was
  DISAGREE-on-purpose while the wall was open and is AGREE now, and `graphcmp-run.sh`'s
  `$WANT` asserts which of the two it is on every run."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3).uop
  c4 = UOp.const(4)
  return UOp.group(UOp(Ops.RESHAPE, (a, UOp.stack(_variable("n"), c4))),
                   UOp(Ops.RESHAPE, (a, UOp.stack(_variable("m"), c4))))


# ---------------------------------------------------------------------------
# THE THREE PROGRAM GRAPHS (third pass, 2026-10-04). Every graph above is a VALUE: the
# eager Tensor API, hand-spelled ops, or a kernel body written by hand in this file. None of
# them is a linearized PROGRAM, and that was the first line of graphcmp-LIMITS.md:
# "These are hand-built graphs, not a kernelized program, and they exercise not one of
# INDEX/BARRIER/GROUP/ENDIF/BACKEDGE/LOAD/STORE." INDEX/BARRIER/GROUP have since been
# reached by hand; the remaining FOUR cannot be, because they are properties of a SCHEDULE
# rather than of an expression. These three are the schedule.
#
# `LIN`  `full_rewrite_to_sink` of a REAL scheduled matmul -- the first graph in the corpus
#        that is a kernel the SCHEDULER produced. Reaches LOAD and STORE.
# `LOOP` `hcq_fence` -- a REAL kernel body in this tree (tinygrad/runtime/support/hcq2.py:
#        72-78), reached by CALLING it. The only place in the tree that mints a BACKEDGE
#        outside a hand-written fixture. Reaches BACKEDGE, LOAD and STORE.
# `GATE` a gated STORE run through the REAL `pm_linearize_cleanups` -- the one rule in this
#        tree that constructs `Ops.IF`/`Ops.ENDIF` (codegen/__init__.py:403). Reaches IF,
#        ENDIF and STORE.
#
# ALL THREE ARE PY-SIDE CALLS INTO TINYGRAD'S OWN CODE, NOT HAND-WRITTEN IR, and that is the
# distinction the limits file was making: `lin` and `gate` go through the scheduler/codegen
# passes, and `loop` is upstream's own kernel. What is hand-built is the BEND side of every
# graph in this corpus -- see `graphcmp.bend` -- because the port has no working scheduler
# (`tinybendygrad/schedule/__init__.bend` DEFERREDs `__init__.py:82-301` behind "every rule
# is a `graph_rewrite` with a PYTHON ctx DICT"). So the honest statement of what was
# expensive is: the py side stopped being hand-written, and the bend side did not stop being
# hand-written for ANY of the thirteen earlier graphs either.
#
# **AND THERE IS NOW A FOURTH PROGRAM GRAPH, `prog`, AND IT IS THE ONE THAT COMPARES A
# `ProgramInfo`.** The three above are KERNELS -- a SINK with a `KernelInfo` -- and a
# `KernelInfo` says nothing about a `ProgramInfo`. `prog` is `lin` plus ONE node: a
# `PROGRAM` carrying upstream's own `ProgramInfo.from_sink`. **IT IS THE FIRST GRAPH IN
# THE CORPUS WHOSE `pI(` FORM IS EMITTED AT ALL** -- MEASURED 2026-10-22, the 34 graphs
# before it produced ZERO `pI(` rows -- and its docstring says why the third component is
# the params' FULL `P(...)` records.
def _renderer():
  from tinygrad import Device
  return Device[Device.DEFAULT].renderer


def _kernels(expr: Tensor) -> list:
  """The kernel SINKs of `expr`'s schedule. `schedule_linear` (not `create_schedule`):
  MEASURED, `create_schedule` answers a single `LINEAR` node whose toposort is 1 -- it is
  the TinyJit capture path (`create_linear_with_vars` returns `UOp(Ops.LINEAR, src=())` when
  `capturing` is live, schedule/__init__.py:296-298), and even outside a JIT the LINEAR it
  returns has to be resolved before it has a body. `schedule_linear` is what
  `test/null/test_schedule.py` and `check_schedule` use, and its srcs ARE the kernel sinks."""
  return [si.src[0] for si in expr.schedule_linear().src if si.src[0].op is Ops.SINK]


def g_lin():
  """`full_rewrite_to_sink` of the scheduled `(4,3)@(3,5)` matmul -- MEASURED at **50** nodes
  on THIS tree (2026-10-18, `runs/graphcmp/D/D2-canon-py-lin.txt`) with the op census
  `END=2 LOAD=6 STORE=1 INDEX=7 RANGE=2 PARAM=3 AFTER=1 MUL=3 SINK=1 LINEAR/CONST/CAST/…`.

  **THE `46` THIS USED TO SAY WAS THE BEND FIXTURE's CENSUS, NOT CPYTHON's, WITH THE SIDES
  SWAPPED.** `.agents/slop/graphcmp.bend`'s `g_lin` was missing the `AFTER` that
  `pm_simplify_ranges` puts under the split RANGE's bound (49 rows), so the number written
  next to the graph here was read off the wrong side and the corpus carried it for months.
  **A COUNT THAT MEASURES THE FIXTURE AND IS FILED AS THE ORACLE's IS A PIN ON THE SCALE.**

  This is the graph the limits file asked for and did not have: a KERNEL, produced by
  `schedule_linear` (the real scheduler) and then by `full_rewrite_to_sink` (the real
  codegen rewrite), carrying device PARAMs and the LOADs and STOREs that only a linearized
  program has. Nothing above it in the corpus contains a LOAD or a STORE, because an eager
  Tensor graph has neither: its ALLOCs are read by the kernel, not by the graph.

  `optimize=True`, because `optimize=False` skips the whole optimization half of the pass
  (`apply_opts`, codegen/__init__.py:297) and answers a DIFFERENT graph.
  """
  from tinygrad import Tensor
  from tinygrad.codegen import full_rewrite_to_sink
  out = Tensor.empty(4, 5).realize()
  out.assign(Tensor.empty(4, 3) @ Tensor.empty(3, 5))
  return full_rewrite_to_sink(_kernels(out)[0], _renderer(), optimize=True)


def g_prog():
  """THE FIRST GRAPH WHOSE `ProgramInfo` IS COMPARED -- A `PROGRAM` OVER THE `lin` KERNEL.

  **WHY THIS GRAPH EXISTS, AND IT IS THE HOLE THE TREE SAID OUT LOUD.** MEASURED
  2026-10-22: the corpus's 34 graphs produced **ZERO** `pI(` rows -- the port's artefacts
  carry none, and the oracle's only `pI(` match in its own output is a COMMENT naming the
  form. So the `ProgramInfo` arm was DEAD IN BOTH SIDES: not one node of the corpus was a
  `PROGRAM`, so the third component of the form was not exercised at all. **AND THE
  ORACLE's ARM WAS STALE CODE THAT WOULD HAVE RAISED**: it read `x.vars`, and at this
  tree's pin `hasattr(ProgramInfo(), "vars")` is **False** and `hasattr(ProgramInfo(),
  "params")` is **True** -- so the branch would have died with `AttributeError:
  'ProgramInfo' object has no attribute 'vars'` the moment a graph reached it. **A DEAD
  ARM AND A STALE ARM ARE THE SAME DEFECT SEEN FROM TWO SIDES**, and the corpus could see
  neither.

  **HOW THE PY SIDE'S PROGRAM GETS A BUFFER PARAM.** Upstream's own `ProgramInfo.from_sink`
  (`ops.py:1358`) collects **EVERY** `Ops.PARAM` in the sink -- `if u.op is Ops.PARAM:
  _params.append(u)` -- and the matmul kernel's three params are **the three BUFFERS**:
  the output `4x5` (20 elements), the left `4x3` (12) and the right `3x5` (15), each with
  `addrspace == AddrSpace.GLOBAL`, i.e. a BUFFER param and not an ALU variable. MEASURED,
  on this tree, DEV=CPU:
      params  = (PARAM slot 0 GLOBAL, PARAM slot 1 GLOBAL, PARAM slot 2 GLOBAL)
      globals = (0, 1, 2)   outs = (0,)   ins = (1, 2)
      global_size = (1, 1, 1)   local_size = (1, 1, 1)
  **AND THE OLD `vars` WAS A DIFFERENT LIST, NOT A DIFFERENT NAME FOR THIS ONE.** Upstream
  `a6addc2d4` ("buffers and args in any input order", 2026-10-14) changed one line of the
  class body (`vars:` -> `params:`) and changed `from_sink` with it:
      -  if u.op is Ops.PARAM and u.addrspace == AddrSpace.ALU: _vars.append(u)
      +  if u.op is Ops.PARAM: _params.append(u)
  so the old `vars` was the **ALU-ONLY** list and this graph's `vars` would have been
  **EMPTY** -- `()` -- where `params` is all three buffers. **THE PORT'S RENAME IS
  `9974c9d9b`, and the corpus could not see it, because no graph carried a PROGRAM at
  all.** This graph is the one that carries it, and its third component is a list of
  three BUFFER params, which is exactly the list the old spelling could not produce.

  **THE PROGRAM NODE IS UPSTREAM'S OWN TWO LINES.** `codegen/__init__.py:492-493` reads
      prog_info = ProgramInfo.from_sink(full_sink, renderer.target)
      prg = UOp(Ops.PROGRAM, src=(full_sink,), arg=prog_info)
  and this graph writes those two lines, because `do_to_program`'s REST is the compile
  step -- `pm_to_program` renders the kernel and mints a BINARY, and a compiled program's
  bytes are the machine's, so they cannot be a canonical form. **EVERY OTHER PIECE IS
  UPSTREAM'S OWN CODE**: `Tensor.empty(4,5).realize()` and `Tensor.empty(4,3) @
  Tensor.empty(3,5)` are the eager API, `schedule_linear` is the real scheduler,
  `full_rewrite_to_sink` is the real codegen rewrite, and `ProgramInfo.from_sink` is
  upstream's own static method. **NOTHING HERE IS TRANSCRIBED.**

  **THE `target` IS NOT IN THE FORM, AND THE LEDGER SAYS SO.** `ProgramInfo` has SEVEN
  fields and the `pI(` form carries SIX: the seventh is `target`, whose value is the
  RENDERER's and whose `arch` is the MACHINE's -- MEASURED,
  `Device["CPU"].renderer.target` is `arch='arm64,native'` here and
  `ClangCompiler(target.arch.split(","))` (renderer/cstyle.py:322) compiles for it -- so
  carrying it would make the corpus's canonical form machine-specific and the port's
  fixture would have to hard-code this machine's arch. The ledger row is in
  `graphcmp.py`'s `ledger_lines`, printed on EVERY report.

  **THE PORT'S SIDE CALLS THE PORT'S OWN `ProgramInfo.from_sink`** -- the function that
  carries the rename -- so the comparison is the port's `from_sink` against upstream's,
  and not a hand-written literal against upstream's. See `graphcmp.bend`'s `g_prog`."""
  from tinygrad import Tensor
  from tinygrad.codegen import full_rewrite_to_sink
  from tinygrad.uop.ops import ProgramInfo
  ren = _renderer()
  out = Tensor.empty(4, 5).realize()
  out.assign(Tensor.empty(4, 3) @ Tensor.empty(3, 5))
  sink = full_rewrite_to_sink(_kernels(out)[0], ren, optimize=True)
  return UOp(Ops.PROGRAM, src=(sink,), arg=ProgramInfo.from_sink(sink, ren.target))


def g_loop():
  """RETIRED 2026-12-06, and the measurement is why. `hcq_fence` at this pin builds
  `UOp.native("clock_gettime", dtype=dtypes.i32)` (`tinygrad/codegen/hcq2.py:68`), which is
  `UOp(Ops.NATIVE, src=(PARAM(-1, i32, ()),), arg=NativeInfo("clock_gettime", False))`
  (ops.py:1229-1233) -- `Ops.NATIVE` and `NativeInfo` are both UPSTREAM-ONLY at this pin (the
  re-vendor's own census: port-only CUSTOM/CUSTOMI/CUSTOM_FUNCTION/INS, upstream-only
  EXTERN/NATIVE), so the PORT cannot hold that node and this file's bend lane, which builds
  its arena out of the port's own `Arg` variants, has nothing to build it from. MEASURED: the
  py side is 54 rows here against the 52 the bend fixture models, and the row where they part
  is the NATIVE (py `NATIVE(arg=NativeInfo(...))` over `STACK`+`PARAM`, bend
  `CUSTOM_FUNCTION(arg=CustomFunction(...))` with no src).
  The other half is `CallInfo`: upstream's is {grad_fxn, precompile, precompile_backward,
  inline, hcq} and the port's is {name, precompile, precompile_backward, dtype}. Both are
  port work another unit owns, and until it lands a `loop` row would be a fixture LIE rather
  than a comparison, which is the defect this file has already recorded twice.

  KEPT, not deleted: `checks/differ.py`'s `?` ledger row still drives `bend_loop_rows()`,
  which emits this file's own bend arm directly (it does not read `GRAPHS`), and the day the
  port gains NATIVE this is the graph that reaches the `cI(` form again.

  ---

  `hcq_fence(tv, tv, 0)` from tinygrad/runtime/support/hcq2.py:72-78 -- MEASURED at
  **52** nodes on THIS tree (2026-10-18, `runs/graphcmp/D/D2-canon-py-loop.txt`; re-emitted
  live at 18:50:20Z and BYTE-IDENTICAL) with the census **`CONST=8 INDEX=8 AFTER=7 CALL=4
  PARAM=4 BUFFER=3 ADD=2 CMPLT=2 LOAD=2 MUL=2 SINK=2 AND=1 BACKEDGE=1 CAST=1
  CUSTOM_FUNCTION=1 FLOORDIV=1 NOOP=1 RANGE=1 STORE=1`**, COUNTED off the rows and not
  transcribed. **This docstring said `STORE=2 INDEX=7 PARAM=6` AND ALL THREE WERE WRONG**
  (the true counts are 1, 8 and 4) -- the same defect as the two below in a third dress: a
  census nobody re-counted, sitting in the one place a reader would take it from.

  **THE `25` THIS USED TO SAY WAS THE BEND FIXTURE's CENSUS, NOT CPYTHON's -- THE SAME
  DEFECT AS THE STALE `34`/`77` PROSE CLAIMS, WITH THE SIDES SWAPPED.** `.agents/slop/
  graphcmp.bend`'s `g_loop` modelled `hcq_fence`'s own loop body (25 rows, one `CALL`) and
  replaced `get_time_ms` with an INVENTED store-and-reload counter, so it was wrong in two
  further ways it did not admit: it spelled `uopfunc`'s two outlined PARAMs BACKWARDS (`slots`
  where py has `tl`, and the volatility with them) and gave the outer CALL FOUR srcs where
  py's i52 has three. `cmd_diff` then refused the graph on the device precondition and wrote
  nothing but `rc=2` to `D1-graph-loop.txt`, so `D1-verdicts.txt` printed `loop: VERDICT=
  EXPECTED=AGREE` with an EMPTY cell. **THE BEND FIXTURE WAS REBUILT TO ALL 52 ON 2026-10-18**,
  so `loop` no longer REFUSES, and `f251d80d` then closed the ONE THING THE REBUILD EXPOSED:
  `?=0/32` -> `?=0` on the bend side, `settled=False` -> `True`, and all 52 rows BYTE-IDENTICAL
  to CPython's. The `?` LEDGER row and `selfcheck`'s `loop` assertion both carry the cause; the
  plant that can move that assertion is the port-side one in `gates/questionmark-plant-gate.py`,
  because no entry in `PLANTS` can reach a bend-side measurement.

  WHY THIS ONE AND NOT A HAND-WRITTEN `UOp.backedge(...)` CALL. `UOp.backedge` is a real
  constructor (ops.py:620) and `hand-writing` it would have reached BACKEDGE at the cost of
  proving nothing. `hcq_fence` is the kernel tinygrad SHIPS for waiting on an HCQ2 queue --
  `.backedge(loop, done < target)` at hcq2.py:78 is a POLL LOOP, which is exactly what a
  BACKEDGE is, and the `LOAD`s around it are the two it spins on. So the graph is upstream's
  own control flow, reached by CALLING upstream.

  `tv` is a uint64 PARAM of size 1 on CPU: MEASURED, `hcq_fence` replaces its `tl` arg with
  `volatile=True` itself (hcq2.py:74), and the py rows put `volatile=True` on the node NAMED
  `tl` -- `P(i1,...,stl,SGLOBAL,sCPU,b1,...)` at i2 -- which is the one `uopfunc`'s own
  `param(i, n, a)` (ops.py:1318-1321) numbers second. The caller's `tv` (i51) is slot 3 and
  UNNAMED, because `_storage` passes no `name` and `outlined` renumbers only the body's."""
  from tinygrad.dtype import dtypes
  from tinygrad.codegen.hcq2 import hcq_fence
  # `hcq_fence` LOST ITS `tv` PARAMETER in the re-vendor: `runtime/support/hcq2.py:73`
  # reads `def hcq_fence(slots, tl, last)` against `def hcq_fence(slots, tl, tv, last)` at
  # `a741a469f^:406`. The four-argument call raised `TypeError: too many positional
  # arguments` out of `UOp.outlined` (ops.py:1321), so this graph produced no rows at all.
  tv = _storage(Ops.PARAM, 3, dtypes.uint64, 1, device="CPU")
  return hcq_fence(tv, tv, 0)


def g_gate():
  """A GATED STORE through the REAL `pm_linearize_cleanups` -- MEASURED at 13 nodes under
  the SINK: PARAM BUFFER CONST CONST RANGE INDEX INDEX CMPLT IF STORE ENDIF END SINK.

  THIS IS THE ONLY ROUTE TO `ENDIF` IN THIS TREE, and it is measured rather than asserted.
  `Ops.ENDIF` is constructed at exactly ONE site, `codegen/__init__.py:403`, inside
  `pm_linearize_cleanups`, and it fires on a STORE with THREE srcs whose third is a bool:

      (UPat(Ops.STORE, src=(UPat((Ops.INDEX, Ops.SHRINK)), UPat(), UPat(name="gate",
       dtype=dtypes.bool))), lambda u, gate: ([mif:=UOp(Ops.IF, src=(gate, u.src[0]))],
       u.replace(src=u.src[0:2]), [UOp(Ops.ENDIF, src=(mif,))]))

  A gated STORE is `UOp.store(val, gate)` (ops.py:613-616), which is how the tree's own
  renderers spell one -- `renderer/wgsl.py:20` (`idx.store(..., *gate)`) and
  `codegen/late/gater.py:16,:22`.

  **AND THE SCHEDULER NEVER MINTS ONE.** MEASURED over NINE scheduled programs
  (`.agents/slop/graphcmp-p14d.py`, Q1: matmul / assign / shrink / pad / pad+shrink / sum /
  expand+slice / assign-into-view / 3d-slice): **0 gated STOREs in 9 programs.** The closest
  is `shrink`, which leaves two GATED LOADs (`LOAD(3src)`) -- the gater fires on the READ
  side and `to_program` then REFUSES it ("memory coalescing does not support gated
  loads/stores"). So a graph reaching ENDIF is necessarily one built from a hand-written
  gated store, and the honest claim is the narrow one: the PY side is upstream's own
  constructor and upstream's own rewrite, while the STORE BODY is spelled by this file.

  `line_rewrite(linearize(sink), pm_linearize_cleanups)` is verbatim what `pm_to_program`
  does at codegen/__init__.py:426 -- minus `pm_alloc_to_buf`, which cannot match here
  because there is no ALLOC to convert. The LINEAR wrapper is NOT taken as the root, so
  `Ops.LINEAR` stays unreached; taking it would add one op and one arg shape for nothing."""
  from tinygrad.dtype import dtypes
  from tinygrad.uop.ops import KernelInfo
  from tinygrad.codegen import line_rewrite, pm_linearize_cleanups
  from tinygrad.codegen.late.linearizer import linearize
  buf = _storage(Ops.BUFFER, 1, dtypes.float, 16, device="CPU")
  val = _storage(Ops.PARAM, 0, dtypes.float, 16, device="CPU", name="v0")
  r = UOp.range(4, 0)
  st = buf.index(r).store(val.index(r), r < UOp.const(3)).end(r)
  sk = st.sink(arg=KernelInfo(name="gated"))
  lines = line_rewrite(linearize(sk), pm_linearize_cleanups)
  # THE ROOT MUST BE THE `LINEAR`, and that is MEASURED rather than a choice of taste:
  # `ENDIF`'s only src is the `IF`, and NOTHING points at the `ENDIF` -- so the rewritten
  # SINK's toposort is 12 nodes and it does NOT CONTAIN THE ENDIF. `line_rewrite` answers a
  # LINE LIST and the LINEAR node is the only thing that holds every line (MEASURED:
  # `UOp(Ops.LINEAR, src=tuple(lines)).toposort(enter_calls=True)` is 14 rows, ENDIF among them, against 12
  # for the new SINK alone). So taking the last line as the root would have reported a
  # 12-node graph and quietly lost the op this fixture exists to reach -- an "unexplained
  # zero" in the exact place where the artifact exists to put a number.
  return UOp(Ops.LINEAR, src=tuple(lines))


# ---------------------------------------------------------------------------
# `BW` -- THE FIRST BACKWARD GRAPH. Everything above it is FORWARD: sixteen graphs built from
# the eager Tensor API, hand-spelled ops, tinygrad's own kernel bodies, or its scheduler and
# codegen passes, and not one of them is the output of a gradient. That is not a stylistic
# gap. `graphcmp-LIMITS.md`'s very first line was "13 of 77 ops -- these are hand-built
# graphs, not a kernelized program", and the round that closed it to 34 reached
# ENDIF/BACKEDGE/LOAD/STORE by calling the scheduler; a BACKWARD graph is the remaining
# direction and the corpus had none.
#
# THE FIXTURE, and why the whole expression rather than a node or two. `(a*b).sum()` then
# `.gradient(a, b)`, MEASURED at 32 nodes with the census
# `ALLOC=2 CAST=1 CONST=4 EXPAND=2 GROUP=1 MUL=2 PERMUTE=4 REDUCE=2 RESHAPE=8 STACK=6`.
# Two of the three ops the brief named are ALREADY in the corpus -- `CAST 8/3 graphs` and
# `CONST 36/16` in §5 -- so the honest count of what this graph ADDS is ONE op, `EXPAND`,
# taking the census from 34 of 77 to 35 of 77. That is reported as one, and not as three.
#
# WHY IT IS NOT `compute_gradient`'s HAND-BUILT DAG. `.agents/slop/backward/`'s `oracle-cg.py`
# builds its graph from `UOp(Ops.MUL, ...)` etc. because that is what `compute_gradient`
# consumes; this graph has to be one the DIFFER can build, and the port's backward machinery
# is `mixin/gradient.bend`, which the differ does not call. So this is the EAGER route, and it
# is the route the owner's own measurement used (`DEV=NULL`, `(a*b).sum().gradient(a,b)`, no
# device, no Buffer, no realize) -- which is why it is the right fixture and not merely a
# convenient one.
#
# THE ROOT IS A GROUP, and that is forced rather than chosen. `Tensor.gradient` answers a
# TUPLE (MEASURED: two UOps, `RESHAPE (4,3)` and `RESHAPE (3,4)`), and the differ toposorts
# ONE root, so `UOp.group(ga, gb)` is what it gets. GROUP costs nothing in coverage (§5 lists
# it at 3 nodes over 3 graphs already) and the one-arg identity at ops.py:558-560 is why two
# srcs are needed.
#
# THE ALLOC SLOTS ARE 0 AND 1 AND THAT IS A HAZARD, not a detail. `Tensor.empty` mints from a
# process-global counter (`UOp.unique_num`, ops.py:842) and `base()` is what makes the
# emission order-independent -- MEASURED on `g_binblob`, which reported ONLY-BEND ALLOCs on a
# `slot` field for exactly this reason. MEASURED here: `a` takes slot 0 and `b` slot 1, and
# the toposort visits `b`'s subtree FIRST (the gradient w.r.t. `a` expands into `b`'s shape),
# so the node at arena index 1 is the slot-1 ALLOC. The bend side writes `alloc(1, 12)` for
# the first node it builds, which is only correct because the builder is written in
# toposort order like every other one in `graphcmp.bend`.
def g_bw():
  """`(Tensor.empty(4,3) @ Tensor.empty(3,4)).sum().gradient(a, b)` -- 32 nodes, and the
  corpus's first BACKWARD graph. Reaches `EXPAND`, which no forward graph in the corpus
  reaches (graphcmp-LIMITS.md §5 lists it among the 43 NOT REACHED)."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3)
  b = Tensor.empty(3, 4)
  ga, gb = (a @ b).sum().gradient(a, b)
  return UOp.group(ga.uop, gb.uop)


def g_alu():
  """`UOp.group(sqrt(a), reciprocal(a), a**a, log2(a), exp2(a), sin(a), trunc(a),
  detach(a))` over ONE `Tensor.empty(4,3)` -- MEASURED at 14 nodes with the census
  `ALLOC=1 CONST=2 DETACH=1 EXP2=1 GROUP=1 LOG2=1 POW=1 RECIPROCAL=1 RESHAPE=1 SIN=1
  SQRT=1 STACK=1 TRUNC=1`.

  EIGHT NEW OPS IN FOURTEEN NODES -- the densest graph in the corpus by that measure, and
  the reason the census moved 18 ops for 57 nodes rather than for one 57-node graph. Every
  unary op takes the SAME `RESHAPE` as its only child and `POW` takes it TWICE
  (`src=n(i5,i5)`, a repeated child index), so the graph's whole content is the eighteen
  ops' `dtype`/`shape` arms and no arithmetic of its own.

  THE PY SIDE IS UPSTREAM'S PUBLIC API (`Tensor.sqrt()` and friends), never a
  hand-spelled `UOp(Ops.SQRT, ...)`. That is the same rule `matmul`/`commute`/`bw` follow
  and the reason `move`'s five movements are measured rather than transcribed."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3, dtype=dtypes.float)
  return UOp.group(a.sqrt().uop, a.reciprocal().uop, (a ** a).uop, a.log2().uop,
                   a.exp2().uop, a.sin().uop, a.trunc().uop, a.detach().uop)


def g_bit():
  """`UOp.group(a<<a, a>>a, a//a, a%a)` over ONE `Tensor.empty(4,3, int)` -- MEASURED at 10
  nodes, census `ALLOC=1 CONST=2 FLOORDIV=1 FLOORMOD=1 GROUP=1 RESHAPE=1 SHL=1 SHR=1
  STACK=1`.

  THE ALLOC IS `int32` AND NOT f32 because the port's fold branches on the operand dtype
  (`shift_ds`/`alu_ds`), so an f32 fixture would measure a different arm than an integer
  program does. MEASURED on the py side: the ALLOC's row is `P(i0,Di32,i12,...)`."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3, dtype=dtypes.int)
  return UOp.group((a << a).uop, (a >> a).uop, (a // a).uop, (a % a).uop)


def g_where():
  """`UOp.group((a<a).where(a,a), (a<a))` -- MEASURED at 8 nodes, census
  `ALLOC=1 CMPLT=1 CONST=2 GROUP=1 RESHAPE=1 STACK=1 WHERE=1`.

  THE COND IS `(a < a)` AND NOT `a`, and that is MEASURED rather than stylistic:
  `dtype_from_uop`'s WHERE arm (tinygrad/uop/ops.py:158) reads
  `if src[0].dtype != dtypes.bool: raise RuntimeError(...)`, and `row_of` reads `.dtype`
  for EVERY node, so a `a.where(a, a)` fixture DIES IN THE EMITTER. The first reach probe
  missed that because it counted `n.op.name` and never touched `.dtype`, so its census was
  a census of a graph that cannot be emitted at all -- a measurement made on a property
  nothing read. Every candidate after that one goes through `emit_py`."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3, dtype=dtypes.float)
  return UOp.group((a < a).where(a, a).uop, (a < a).uop)


def g_move():
  """The four MOVEMENT ops the corpus had not reached and CAN compare -- `pad(((0,1),
  (0,2)))`, `shrink(((1,4),(2,5)))`, `contiguous_backward()` and `bitcast(int)` --
  MEASURED at 19 nodes, census `ALLOC=2 BITCAST=1 CONST=7 CONTIGUOUS_BACKWARD=1 GROUP=1
  PAD=1 RESHAPE=2 SHRINK=1 STACK=6`.

  TWO FACTS THE ROWS CARRY AND PROSE WOULD NOT HAVE. `PAD`'s margins are two CONST-STACKs
  of REPEATED children -- `n(i6,i6)` is `STACK(0,0)` and `n(i8,i8)` is `STACK(5,5)` -- so
  this is the first graph where a multi-parent node is a MOVEMENT ARG rather than a shape
  literal reached twice by accident. And `SHRINK`'s third src is `STACK(3,3)`, the
  `CONST 3` ALREADY interned at index 3 for `a`'s shape: the ucache shares one node across
  two unrelated subtrees, which a builder that minted a fresh `CONST 3` would get wrong.

  `bitcast` also makes the `ADt` arg arm do real work on a node whose dtype CHANGES
  (`f32 -> i32`); `cast` had already covered the arm with an unchanged-shape `f16`. FLIP
  was the fifth movement and is `g_flip` on its own -- it has its own wall."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3, dtype=dtypes.float)
  return UOp.group(a.pad(((0, 1), (0, 2))).uop,
                   Tensor.empty(8, 8).shrink(((1, 4), (2, 5))).uop,
                   a.contiguous_backward().uop, a.bitcast(dtypes.int).uop)


def g_flip():
  """`UOp.group(a.flip(0))` over `Tensor.empty(4, 3)` -- MEASURED at **29 rows** on the py
  side at this pin and **31** on the port's, and THE TWO LANES DISAGREE BY TWO ROWS.
  `checks/differ.py`'s `WANT` carries the exception and its cause; this docstring is the
  fixture's half of it.

  THE TWO EXTRA ROWS ARE AN IDENTITY PAD. Upstream's `Tensor.flip` (`mixin/movement.py:
  245-262`) builds a `PAD` over a `(4,3)` tensor to a `(4,3)` target with all-zero begins,
  and `UOp._mop` ELIDES it (`ops.py:787`: same shape and every begin zero -> `self`). The
  port's `mxf_compose` (`mixin/movement.bend:1533`) calls `mxw_pad.go`, the half of
  `mxw_pad` WITHOUT that test (`:1368-1369`; the wrapper at `:1371-1373` has it), so the
  port emits the `PAD` and its `STACK(0,0)` and upstream emits neither. MEASURED on the
  two canonical forms: the first differing row is canonical row 9, the port's `PAD` over
  `(4,3)` against py's `PAD` over `(4,16,3)`.

  THE OLD 6-ROW READING, KEPT BECAUSE IT IS WHY THIS FIXTURE HAS ITS SHAPE. It read
  `ALLOC=1 CONST=2 FLIP=1 RESHAPE=1 STACK=1`, measured against `Ops.FLIP`, which upstream
  DELETED (`900880433`, "remove Ops.flip", 2026-10-11) along with `Ops.GROUP`:
  `Tensor.flip` became the PAD/SHRINK/TRANSPOSE composition above. So the 6 rows became 29
  and this fixture no longer has an `OpsFLIP{}` to build -- which is why the `arg` spelling
  it was written for (the bool tuple `n(b1,b0)`) is no longer reached by the corpus at all.

  THERE IS NO `GROUP` HERE. `UOp.group` of ONE src RETURNS THE src and builds no node --
  `tinygrad/uop/ops.py:559` reads `if len(srcs) == 1 and isinstance(srcs[0], UOp): return
  srcs[0]`. The phantom op this docstring counted was INHERITED FROM `move`, whose group has
  FOUR srcs and does build a node; this graph was split out of `move` and took its wrapper
  with it. MEASURED today: `UOp.group(flip) is flip`, and `emit --graph flip --side py` and
  `--side bend` answer 29 and 31 rows. `graphcmp.bend` calls the port's OWN `mxw_flip` --
  not a transcription of CPython's chain -- so the disagreement is the PORT's graph and not
  this fixture's typing. WHAT THE GRAPH IS FOR IS STILL TRUE -- it isolates a PORT SPELLING
  on `arg`:
      a.flip(0).uop.arg            ->  (True, False)
      a.flip(0, 1).uop.arg          ->  (True, True)
      UOp(Ops.FLIP, (a,), (0,)).shape -> ValueError: bad flip on (4, 3), (0,)
  Upstream's FLIP arg is a `tuple[bool, ...]` and upstream REFUSES an int tuple --
  `tinygrad/uop/ops.py:428` reads `if len(ps) != len(self.marg) or not
  all(isinstance(x, bool) for x in self.marg): raise ValueError(...)`. The port has ONE
  spelling for both and it is the PERMUTE one -- `tinybendygrad/uop/ops.bend:1066` types the
  tuple `ATuple{ys: List<&2, U32>}` -- so a bool had no representation and graphcmp.bend's
  `case O.ATuple{ys}: us(ys)` read `n(i1,i0)` where this side reads `n(b1,b0)`. `arg` is in
  the `core`, so the FLIP went one-sided and so did every consumer. MEASURED on the first
  attempt, which had FLIP as a fifth member of `move`: `shared-cores=21 ONLY-PY=1 ONLY-BEND=1`
  plus a rung-2 GROUP pair, and the cause was visible only in the rung-3.5 cross-reference.
  One graph, one cause -- the rule the limits file states, and why this is not in `move`."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3, dtype=dtypes.float)
  return UOp.group(a.flip(0).uop)


# --- THE THREE RESTORED GRAPHS (2026-10-05).  `allred`, `cdiv` and `late` were in `GRAPHS` in
# commit `db95da7bf` and are in NO commit that is an ancestor of HEAD, so the corpus silently lost
# them and the CPYTHON-side union fell 61 -> 53.  Recovered verbatim from that commit; the bodies
# are unchanged and the measured censuses are beside each one.  WHAT RESTORING THEM PROVES is
# CPYTHON-SIDE REACHABILITY and nothing else -- see `.agents/slop/graphrestore/RESTORE.md`.
def g_allred():
  """`Tensor.empty(4,3,f32).uop.copy_to_device(('CPU','CPU')).allreduce(Ops.ADD, ('CPU','CPU'))`
  -- 9 nodes, and it reaches TWO ops no eager single-device graph can: `ALLREDUCE` and `COPY`.
  MEASURED census: `ALLOC=1 ALLREDUCE=1 CONST=3 COPY=1 RANGE=1 RESHAPE=1 STACK=1`.

  NOT A HAND-WRITTEN `UOp(Ops.ALLREDUCE, ...)`.  `UOp.allreduce` (ops.py:679) ASSERTS
  `isinstance(self.device, tuple)`, so the only way to get one is a genuinely multi-device UOp,
  and `UOp.copy_to_device` (ops.py:765) is what mints it -- appending the DEVICE RANGE itself
  (`UOp.device_range_src`, ops.py:766, `UOp.range(len(device), 0, AxisType.DEVICE)`).  So the
  `RANGE` in this graph is not a fixture choice: `spec.py:31-34` `valid_device_range` REQUIRES
  exactly one src, a DEVICE-axis RANGE, and `int(rng.vmax)+1 == len(device)`, and the graph would
  fail spec without it.  `('CPU','CPU')` is not a fake multi-device setup in the sense that
  matters -- `valid_device_range` and `Ops.allreduce` only test that it is a TUPLE, and
  `Device.default` is CPU under the differ's pin, so the graph is byte-identical on any host."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3, dtype=dtypes.float)
  return a.uop.copy_to_device(("CPU", "CPU")).allreduce(Ops.ADD, ("CPU", "CPU"))


def g_cdiv():
  """`a.fmod(b)` and `a.div(b, rounding_mode="trunc")` over two `int` tensors -- 10 nodes, and it
  is the ONLY route to `CDIV` and `CMOD`: both are minted from `int` dtypes only
  (`mixin/elementwise.py:226` and `:251`), so every float graph spells them `MUL`+`RECIPROCAL`
  or `FLOORDIV`/`FLOORMOD` instead.  MEASURED census:
  `ALLOC=2 CDIV=1 CMOD=1 CONST=2 GROUP=1 RESHAPE=2 STACK=1`."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3, dtype=dtypes.int)
  b = Tensor.empty(4, 3, dtype=dtypes.int)
  return UOp.group(a.fmod(b).uop, a.div(b, rounding_mode="trunc").uop)


# `SUB` / `NEG` / `CMPEQ` / `FDIV` -- FOUR ops that are NOT IN AN EAGER GRAPH AT ALL.  This graph is
# upstream's OWN late rewrite applied to upstream's own eager graph.  MEASURED at 12 nodes on
# `DEV=CPU`, census `ALLOC=2 CMPEQ=1 CONST=2 FDIV=1 GROUP=1 NEG=1 RESHAPE=2 STACK=1 SUB=1`.
# FOUR NEW OPS.  It is 13 nodes and gains only THREE on a device whose renderer lacks `FDIV` --
# MEASURED on `MetalRenderer` and `NullRenderer`, `a / b` stays `MUL(a, RECIPROCAL(b))`.
#
# **THE FINDING THIS GRAPH RECORDS IS THAT FOUR OF THE SIX ARITHMETIC OPS ARE REWRITE-ONLY IN THIS
# TREE**, and each one's EAGER SPELLING IS EXACTLY THE LEFT-HAND SIDE OF THE REWRITE THAT MINTS IT.
# MEASURED, by CALLING CPython and reading the emitted rows (not by reading `Ops`):
#     op      eager construction                        eager census            upstream's rule
#     SUB     a - b        (elementwise.py:123)          ADD=1 MUL=1 CONST=3     op.py:106
#     NEG     a.neg()      (elementwise.py:74)           MUL=1 CONST=3            op.py:105
#     CMPEQ   a.eq(b)      (elementwise.py:337)          CMPNE=2 CONST=3         op.py:117
#     FDIV    a.reciprocal()(elementwise.py:468)          RECIPROCAL=1            op.py:124
# so `a - b` is `ADD(a, NEG(b))` spelled `ADD(a, MUL(b, CONST -1))`, `a.neg()` is `MUL(a, CONST -1)`,
# `a.eq(b)` is `CMPNE(a, b).logical_not()`, and `a / b` is `MUL(a, reciprocal(b))`.
#
# **`supported_ops` IS THE DEVICE'S OWN TABLE AND NOT A LIST I CHOSE.**  It is read exactly as
# `codegen/__init__.py:350` reads it -- `tuple(renderer.code_for_op.keys())` on
# `Device.default.renderer`, which follows `DEV`.  MEASURED per backend:
# `ClangRenderer` (18 keys) has `NEG SUB CMPEQ FDIV`; `MetalRenderer` (21) and `NullRenderer` (23)
# have `NEG SUB CMPEQ` and NOT `FDIV`; **NO renderer in this tree lists `MULACC`** (it needs a ptx
# backend, and `op.py:118`'s `if Ops.MULACC in ops` is the only gate).  So WHICH four of the six
# this graph reaches is a PROPERTY OF THE BACKEND, and **the corpus figure is device-dependent** --
# `checks/corpus-figure.py` never pins `DEV`, and this file's `g_late` is the graph that shows it.
#
# WHAT THE PORT IS AND IS NOT BEING ASKED HERE, because it is the easy thing to overstate: the PY
# side is upstream's rewrite applied to upstream's eager graph.  The PORT side builds the
# REWRITTEN graph directly in its arena; it does NOT implement `get_late_rewrite_patterns` and
# this graph says nothing about whether it could.  The same shape as `g_gate`, which takes
# `pm_linearize_cleanups`' output and never runs the matcher.  The claim is that the port's op
# surface, dtype rules and arena reproduce upstream's rewritten graph -- NOT that the port can
# rewrite.
def g_late():
  from tinygrad import Tensor
  from tinygrad.device import Device
  from tinygrad.helpers import DISABLE_FAST_IDIV
  from tinygrad.uop.ops import graph_rewrite
  from tinygrad.codegen.decomp.op import get_late_rewrite_patterns
  a = Tensor.empty(4, 3, dtype=dtypes.float)
  b = Tensor.empty(4, 3, dtype=dtypes.float)
  eager = UOp.group((a - b).uop, a.neg().uop, a.eq(b).uop, (a / b).uop)
  pm = get_late_rewrite_patterns(tuple(Device.default.renderer.code_for_op.keys()),
                                 bool(DISABLE_FAST_IDIV))
  return graph_rewrite(eager, pm, name="arith/late")


# ---------------------------------------------------------------------------
# THE FIVE UNEXERCISED OPS (2026-10-06). Each is the only graph that reaches its op.
# `g_threefry`  `a.threefry(seed)` over TWO uint64 seeds (GROUP wraps the two so they
#               don't collapse into ONE node).
# `g_mulacc`    Hand-written `UOp(Ops.MULACC, ...)` -- the late rewrite that creates it
#               is renderer-dependent and the corpus needs one renderer-independent graph.
# `g_getaddr`   `UOp.getaddr` on a hand-written ALLOC.
# `g_unshard`   `UOp.unshard(0, device_range=(UOp.range(2, 0, AxisType.DEVICE),))` -- a
#               DEVICE RANGE, not multi-device implied.
# `g_wmma`      `UOp.wmma` on three Tensor.empty -- the tensor-core shape does not need a
#               real renderer for the normal form; `carg`'s `wm(..)` arm handles it.
def g_threefry():
  """`UOp.group(a.threefry(s1).uop, a.threefry(s2).uop)` over `Tensor.empty(4,3,uint64)`
  and two seeds -- reaches `Ops.THREEFRY`, which is `uint64` output regardless of input
  dtype. MEASURED census: `ALLOC=2 CONST=2 GROUP=1 RESHAPE=2 STACK=2 THREEFRY=2`."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3, dtype=dtypes.uint64)
  s1 = Tensor.empty(4, 3, dtype=dtypes.uint64)
  s2 = Tensor.empty(4, 3, dtype=dtypes.uint64)
  return UOp.group(a.threefry(s1).uop, a.threefry(s2).uop)


def g_mulacc():
  """`UOp(Ops.MULACC, src=(a.uop, b.uop, c.uop))` over THREE `Tensor.empty(4,3)` --
  reaches `Ops.MULACC`. MEASURED, 10 rows: `ALLOC=3 CONST=2 MULACC=1 RESHAPE=3 STACK=1`.
  NO `GROUP`: this body never calls `UOp.group`, and `graphcmp.bend:1424` says the same of
  the rows. The rows win over the docstring."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3, dtype=dtypes.float).uop  # noqa
  b = Tensor.empty(4, 3, dtype=dtypes.float).uop
  c = Tensor.empty(4, 3, dtype=dtypes.float).uop
  return UOp(Ops.MULACC, src=(a, b, c))


def g_getaddr():
  """`UOp(Ops.GETADDR, src=(alloc,), arg="CPU")` over a hand-written ALLOC -- 2 nodes,
  MEASURED as 2. Reaches `Ops.GETADDR`. MEASURED: `ALLOC=1 GETADDR=1`. NO `GROUP`: two rows
  cannot carry three ops."""
  from tinygrad.dtype import AddrSpace
  alloc = _storage(Ops.ALLOC, 0, dtypes.float, 12, device="CPU", bind_on_realize=True)
  return UOp(Ops.GETADDR, src=(alloc,), arg="CPU")


def g_unshard():
  """`UOp(Ops.UNSHARD, src=(a.uop, r), arg=(0,))` over a `Tensor.empty(4,3)` and a
  `UOp.range(2, 0, AxisType.DEVICE)` -- 8 rows, MEASURED, not the 4 this docstring used to
  claim. Reaches `Ops.UNSHARD`, the sharding marker. MEASURED: `ALLOC=1 CONST=3 RANGE=1
  RESHAPE=1 STACK=1 UNSHARD=1`. NO phantom op -- `graphcmp.bend:1388` disputes the phantom
  this docstring used to count, and the rows side with it."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3, dtype=dtypes.float).uop
  r = UOp.range(2, 0, AxisType.DEVICE)
  return UOp(Ops.UNSHARD, src=(a, r), arg=(0,))


def g_wmma():
  """`UOp(Ops.WMMA, src=(a.uop, b.uop, acc.uop), arg=((3,4,4), f32, 256, None))` --
  4 nodes. Reaches `Ops.WMMA`. The shape formula broadcasts batch dims = src[:].shape[:-1]
  then appends acc.shape[-1]; here all three batch dims are (4,) so M=4 agrees between a
  and acc. MEASURED: `ALLOC=3 CONST=3 GROUP=1 RESHAPE=3 STACK=3 WMMA=1`."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 4, dtype=dtypes.float).uop   # (M, K) = (4, 4)
  b = Tensor.empty(4, 3, dtype=dtypes.float).uop   # (K, N) = (4, 3)
  acc = Tensor.empty(4, 3, dtype=dtypes.float).uop  # (M, N) = (4, 3)
  return UOp(Ops.WMMA, src=(a, b, acc), arg=((3, 4, 4), dtypes.float, 256, None))


# --- THE FOUR REMAINING UNEXERCISED OPS (2026-10-06). `CUSTOM_FUNCTION`, `MSELECT`, `MSTACK`
# and `STAGE` all sit in the enum's section 6, "ops that don't exist in programs" -- but the
# SAME section holds `COPY` and a graph reaches it, so the section is not uniformly
# unreachable and each of these four is REACHED here on the py side with no device.
# `g_custom_function` `UOp.custom_function(name, *src)` (ops.py:1257-1259); the arg is a
#                     `CustomFunction(name, dtype)` (ops.py:1393-1397). dtype `void` -> the
#                     shape column is `R` (ops.py:374, `_shape` None).
# `g_mselect`        `UOp.mselect(arg)` (ops.py:769) over a `copy_to_device(("CPU","CPU"))`
#                     value: MSELECT's spec REQUIRES a tuple-device src (spec.py:183), and
#                     `copy_to_device` is what mints the DEVICE range (ops.py:765).
# `g_mstack`         `UOp.mstack(*srcs)` (ops.py:770) over two single-device ALLOCs -- the
#                     spec accepts all-single-device srcs (spec.py:184).
# `g_stage`          `Tensor.contiguous()` (mixin/elementwise.py:59-66), the one eager route:
#                     it mints `uop.alu(Ops.STAGE)` only when the value has NO buffer
#                     identity, and `Tensor.empty`'s ALLOC has one (ops.py:954-959), so the
#                     fixture takes `+ 1` first.
def g_custom_function():
  """`UOp.custom_function("myfn", Tensor.empty(4,3).uop)` -- 6 nodes. Reaches
  `Ops.CUSTOM_FUNCTION`. MEASURED census:
  `ALLOC=1 CONST=2 CUSTOM_FUNCTION=1 RESHAPE=1 STACK=1`; the row is
  `CUSTOM_FUNCTION dtype=void shape=R arg=cF(smyfn,Dvoid)`."""
  from tinygrad import Tensor
  return UOp.custom_function("myfn", Tensor.empty(4, 3).uop)


def g_mselect():
  """`Tensor.empty(4,3).uop.copy_to_device(("CPU","CPU")).mselect(0)` -- 9 nodes. Reaches
  `Ops.MSELECT`. MEASURED census:
  `ALLOC=1 CONST=3 COPY=1 MSELECT=1 RANGE=1 RESHAPE=1 STACK=1`; the row is
  `MSELECT dtype=f32 shape=(l0:4,l0:3) arg=i0`."""
  from tinygrad import Tensor
  return Tensor.empty(4, 3).uop.copy_to_device(("CPU", "CPU")).mselect(0)


def g_mstack():
  """`UOp.mstack(a.uop, b.uop)` over two `Tensor.empty(4,3)` -- 8 nodes. Reaches
  `Ops.MSTACK`. MEASURED census:
  `ALLOC=2 CONST=2 MSTACK=1 RESHAPE=2 STACK=1`; the row is
  `MSTACK dtype=f32 shape=(l0:4,l0:3) arg=N`."""
  from tinygrad import Tensor
  a = Tensor.empty(4, 3).uop
  b = Tensor.empty(4, 3).uop
  return UOp(Ops.MSTACK, src=(a, b))


def g_stage():
  """`(Tensor.empty(4,3) + 1).contiguous().uop` -- 8 nodes. Reaches `Ops.STAGE`.
  MEASURED census: `ADD=1 ALLOC=1 CONST=3 RESHAPE=1 STACK=1 STAGE=1`; the row is
  `STAGE dtype=f32 shape=(l0:4,l0:3) arg=N`. The `+ 1` is load-bearing: `contiguous` returns
  an ALLOC unchanged because it already has buffer identity."""
  from tinygrad import Tensor
  return (Tensor.empty(4, 3) + 1).contiguous().uop


def g_api():
  """`Tensor.empty(4,3) + Tensor(1)` -- MEASURED at 9 nodes on the py side, census
  `ADD=1 ALLOC=1 CONST=4 RESHAPE=1 STACK=1`.

  **THE FIRST GRAPH WHOSE BEND SIDE IS BUILT BY THE PORT'S OWN TENSOR API.**  Every other
  graph in this corpus hand-builds its arena node for node (`graphcmp.bend`'s `g_matmul`
  and its 34 siblings), so the corpus tests the port's DATA STRUCTURES -- `ops.bend`'s
  `UOp.new`, `fold.bend`'s derived properties -- and never the port's OPERATIONS.
  MEASURED, and the number is the point: `tinybendygrad/mixin/elementwise.bend` (254
  defs), `tinybendygrad/mixin/dtype.bend` (177), `tinybendygrad/mixin/gradient.bend` (494)
  and `tinybendygrad/uop/weak.bend` (258) are **100% UNREACHED** by the 35 other graphs, and
  `tinybendygrad/tensor.bend` (347 defs) is reached on 4 of them.  That is 1183 defs of the
  port's operation layer that a 35-graph GREEN corpus says nothing about.

  **THE PORT'S API CAN BUILD THIS GRAPH, AND MEASURED IT DOES.**  `mixin/elementwise.bend`
  builds one arena per method and names `O.Arena.merge` as the composition operator, so a
  BINARY op -- which merges its two operands' arenas -- lands in ONE arena, which is what
  the corpus's bend lane needs (one canonical row per arena node).  MEASURED on the port's
  side: `CR.cr_empty` + `E.ew_add` produce
  CONST/ALLOC/CONST/CONST/STACK/RESHAPE/CONST/ADD -- the same nine ops, in the same order,
  with the same shapes and the same dtypes as CPython's, and `O.Arena.budget` has enough
  fuel for the toposort.

  **THE OPERAND IS A WEAKINT CONST, AND THAT IS THE POINT.**  `Tensor(1)` is `weakint`, so
  upstream PROMOTES it: the ADD's second src is `CONST(weakfloat 1.0)`, not `CONST(1)`.
  MEASURED on the port's side, `E.ew_add` produces the same `weakfloat` CONST.  A second
  operand that needed no promotion -- `Tensor.empty(3)`, say -- would reach the binop but
  NOT the promotion, and the promotion is what reaches `mixin/dtype.bend` and
  `uop/weak.bend`'s evaluation machinery (`D.md_weak`, `D.commit_dtype`,
  `wk_eval_int`/`wk_eval_float`/`wk_commit_dtype`).  **SO THIS ONE GRAPH IS CHOSEN TO
  REACH THE PROMOTION, NOT THE ARITHMETIC.**

  **AND THE GRAPH IS A DISAGREE, ON PURPOSE, AND IT IS ABOUT THE SLOT.**  MEASURED, the
  two sides' ALLOCs carry DIFFERENT `ParamArg.slot`s:
      CPython   ALLOC slot 0
      the port  ALLOC slot 1
  and the cause is `mixin/creation.bend`'s `cr_alloc` (creation.bend:377), which mints
  `cr_alloc.arg(O.Arena.next(ar), dt, dev)` -- the arena's LENGTH -- where upstream mints
  `next(UOp.unique_num)` (ops.py:1208), a MONOTONE counter.  **THE CORPUS CANNOT SEE THIS
  DEFECT, AND THE REASON IS STRUCTURAL: every graph here hand-builds its ALLOC and SPELLS
  the slot itself** (`graphcmp.bend`'s `alloc(slot)`), so the port's own slot-minting is
  never executed by anything the corpus compares.  A graph whose bend side calls
  `cr_empty` is the first thing that can see it.

  **THE SHAPES ARE CHOSEN, NOT ARBITRARY.**  `(4,3)` and `(3,5)` do NOT broadcast: CPython
  RAISES `IndexError: shape mismatch` (ops.py:86 `_broadcast_shape`), and MEASURED on the
  port's side `E.ew_add` BUILDS IT ANYWAY -- a second, independent divergence that this
  fixture deliberately does NOT use, because a fixture that dies on one side cannot be a
  comparison at all.
  """
  from tinygrad import Tensor
  a = Tensor.empty(4, 3, dtype=dtypes.float)
  return (a + Tensor(1)).uop


def g_grad():
  """THE PORT'S OWN AUTODIFF -- `(a*b).sum()`'s backward pass, as a GRAPH.  MEASURED at 9
  nodes on the py side, census `ADD=1 AFTER=1 BUFFER=2 CAST=1 CONST=1 MUL=2 STACK=1`.

  **THE FIRST GRAPH IN THE CORPUS WHOSE BEND SIDE IS A WALK'S OUTPUT.**  Every other graph
  here hand-builds its arena node for node, so the corpus tests the port's DATA STRUCTURES
  and never its OPERATIONS.  `mixin/gradient.bend` is 494 defs and the corpus reached NONE
  of them -- it is the biggest module the corpus did not execute -- and the reason is
  STRUCTURAL: a gradient is not a graph you can hand-build, because a gradient is the
  OUTPUT of a walk over a graph.  So the bend side has to CALL the walk
  (`mixin/gradient.bend`'s `compute_gradient`), and this graph is what makes that call.

  **THE FIXTURE IS THE PORT'S OWN `dag()` FIXTURE, node for node**, and that is deliberate
  rather than convenient: `tinybendygrad/mixin/gradient.bend`'s `dag()` builds
      a = BUFFER(0)   b = BUFFER(1)   c = BUFFER(2)
      p = MUL(a,b)    q = ADD(a,c)     r = ADD(p,q)      <- the root
  with the SEED `CONST 1.0` (f32), and `gates/gr_graph_census-oracle.py` builds the SAME
  graph on the CPython side.  `a` has TWO parents, so `grads[a]` is written TWICE -- the
  ACCUMULATE -- which is what makes this a gradient fixture and not a second `mul` fixture.

  **THE LEAF IS `BUFFER(STACK())` AND NOT `BUFFER()`, AND THAT IS A MEASURED CONSTRAINT
  RATHER THAN A CHOICE.**  upstream's `_shape` reads `self.src[0].as_shape` (ops.py:359),
  so a src-less BUFFER has no `_shape`, and `compute_gradient` reads `k._shape` at
  gradient.py:130 -- so CPython RAISES `IndexError: tuple index out of range` on a
  src-less leaf.  MEASURED here, on this line, before the fixture was written.  An EMPTY
  STACK's `as_shape` is `()` (ops.py:789), so the leaf is SCALAR and the shaped-edge
  reduce at gradient.py:131 never fires on either side.

  **THE GRAPH IS THE GROUP OF THE TWO GRADIENT VALUES**, not the gradients' own roots:
  the corpus's differ toposorts ONE root, and the gradients live in the arena
  `compute_gradient` GREW, so the GROUP is what puts both of them in one node set.
  """
  from tinygrad.dtype import dtypes as _d
  from tinygrad.uop.ops import Ops as _Ops, ParamArg as _ParamArg
  from tinygrad.mixin.gradient import compute_gradient

  def leaf(slot):
    return UOp(_Ops.BUFFER, src=(UOp(_Ops.STACK, src=()),), arg=_ParamArg(slot, _d.float32))

  wa, wb, wc = leaf(0), leaf(1), leaf(2)
  wp = UOp(_Ops.MUL, src=(wa, wb))
  wq = UOp(_Ops.ADD, src=(wa, wc))
  wr = UOp(_Ops.ADD, src=(wp, wq))
  grads = compute_gradient(wr, UOp.const(1.0, _d.float32), {wa, wb, wc})
  return UOp.group(grads[wa], grads[wb])


def g_gral():
  """THE PORT'S AUTODIFF OVER THE UNARY AND BINARY ALU RULES -- 52 nodes on the py side.

  **WHY A SECOND GRADIENT GRAPH.**  `grad` reaches the gradient WALK and the 33-entry
  rule TABLE, but its fixture's forward graph is MUL and ADD only, so only TWO rule
  BODIES fire and the other sixteen answer their entry condition and nothing else.  A
  rule BODY that is never entered is a body no graph can disagree with, and the bodies
  are where the port's arithmetic lives (`gexp2`, `gsqrt`, `gtrunc`, `gpow`, `gwhere`,
  `gdiv`, `gnot`).

  **THE FIXTURE CARRIES ONE OF EACH**: EXP2 (rule 4), SQRT (rule 5), TRUNC (rule 6),
  POW (rule 10) and MAX (rule 11), chained by ADDs so the root's path visits all five.

  **THE SHAPE IS A CHAIN, NOT A TREE.**  Every ADD takes the previous ADD as one of
  its two srcs, so the walk descends into all five unary/binary nodes.  A tree would
  leave the later rules off the root's path and the walk would never reach them.
  """
  from tinygrad.dtype import dtypes as _d
  from tinygrad.uop.ops import Ops as _Ops, ParamArg as _ParamArg
  from tinygrad.mixin.gradient import compute_gradient

  def leaf(slot):
    return UOp(_Ops.BUFFER, src=(UOp(_Ops.STACK, src=()),), arg=_ParamArg(slot, _d.float32))

  n0, n1, n2 = leaf(0), leaf(1), leaf(2)
  e2 = UOp(_Ops.EXP2, src=(n0,))
  sq = UOp(_Ops.SQRT, src=(n1,))
  tr = UOp(_Ops.TRUNC, src=(n2,))
  pw = UOp(_Ops.POW, src=(n0, n1))
  mx = UOp(_Ops.MAX, src=(n0, n1))
  a1 = UOp(_Ops.ADD, src=(e2, sq))
  a2 = UOp(_Ops.ADD, src=(tr, pw))
  a3 = UOp(_Ops.ADD, src=(mx, a1))
  rt = UOp(_Ops.ADD, src=(a2, a3))
  grads = compute_gradient(rt, UOp.const(1.0, _d.float32), {n0, n1, n2})
  return UOp.group(grads[n0], grads[n1], grads[n2])


GRAPHS = {"matmul": g_matmul, "reduce": g_reduce, "buffer": g_buffer, "sink": g_sink,
          "range": g_range, "rangeflat": g_rangeflat, "cast": g_cast, "special": g_special,
          "binblob": g_binblob, "group": g_group, "commute": g_commute, "indexed": g_indexed,
          "sym": g_sym, "lin": g_lin, "gate": g_gate, "bw": g_bw,
          "alu": g_alu, "bit": g_bit, "where": g_where, "move": g_move, "flip": g_flip,
          "allred": g_allred, "cdiv": g_cdiv, "late": g_late,
          "threefry": g_threefry, "mulacc": g_mulacc, "getaddr": g_getaddr,
          "unshard": g_unshard, "wmma": g_wmma,
          "mselect": g_mselect,
          "mstack": g_mstack, "stage": g_stage,
          # THE FIRST GRAPH WHOSE BEND SIDE IS BUILT BY THE PORT'S TENSOR API, and the
          # first to reach the port's OPERATION layer at all -- `mixin/elementwise.bend`,
          # `mixin/dtype.bend`, `mixin/gradient.bend` and `uop/weak.bend` are 1183 defs
          # the other 35 graphs never execute.  It is a DISAGREE on purpose, and the
          # disagreement is the `ParamArg.slot`.
          "api": g_api,
          # THE PORT'S OWN AUTODIFF.  The first graph in the corpus whose bend side is a
          # WALK's output rather than a hand-built arena -- `mixin/gradient.bend`'s
          # `compute_gradient`.  `mixin/gradient.bend` is 494 defs and the other 36 graphs
          # reached NONE of them.
          "grad": g_grad,
          # THE PORT'S AUTODIFF OVER THE ALU RULES -- the graph that makes five gradient
          # rule BODIES fire rather than only the table's entry conditions.
          "gral": g_gral,
          # THE FIRST `PROGRAM` IN THE CORPUS, and the only graph whose `ProgramInfo` is
          # compared at all. `checks/differ.py`'s `WANT` needs an entry for it -- the
          # run is INCOMPLETE while the expectations table is shorter than the corpus.
          "prog": g_prog}

_BASE: dict[str, UOp] = {}


def base(graph: str) -> UOp:
  """BUILT ONCE. `Tensor.empty` mints a FRESH `ParamArg.slot` from a process-global
  counter every call -- MEASURED: two `Tensor.empty(4,3)` in one process give slots 0,1
  then 2,3 (`UOp.unique_num`, ops.py:842, "must never be reset"). So a clean emit and a
  planted emit that each built their own graph would differ in two SLOT FIELDS before the
  plant did anything, and the differ would be reporting the harness rather than the
  plant."""
  if graph not in _BASE:
    _BASE[graph] = GRAPHS[graph]()
  return _BASE[graph]


def _rebuild_with(ast: UOp, op: Ops, fn) -> UOp:
  """Rebuild the DAG replacing `fn(u)` for the node of `op` and `ast` itself. Written as a
  fold over the TOPOSORT (ops.py:297) rather than as a positional rebuild, because a
  positional rebuild of 18 nodes is 18 chances to name the wrong child."""
  par = {c: n for n in ast.toposort(enter_calls=True) for c in n.src}
  par[ast] = None
  new: dict[UOp, UOp] = {}

  def go(n: UOp) -> UOp:
    if n in new:
      return new[n]
    kids = [go(s) for s in n.src]
    # EVERY node is rebuilt from its (possibly replaced) children -- including the root,
    # which is what propagates a replacement upwards -- and the node of `op` is REPLACED
    # instead. Getting that backwards returns the input graph unchanged, which is what the
    # first version did: `pl is ast` and the plant reported AGREE.
    r = fn(n) if (par.get(n) is not None and n.op is op) else n.replace(src=tuple(kids))
    new[n] = r
    return r

  return go(ast)


def plant_dtype(ast: UOp) -> UOp:
  """Re-type the two ALLOCs to int32, so every node downstream of them changes dtype. MUL
  and ADD are commutative and `promo_dtype` handles an int mix, so the SHAPES of the
  downstream nodes change too -- which is the point: the differ must name `dtype` on each
  of them and not stop at "some node differs". Every op, arg, depth, tag, child count and
  child order is untouched, and CONSTs are NOT retyped (a CONST's dtype is the type of its
  arg, ops.py:199), so the CONST nodes must come out IDENTICAL."""
  def retype(n: UOp) -> UOp:
    if n.op is not Ops.ALLOC:
      return n
    # `src` is COPIED, not rebuilt: since `72f98ffe0` the element count IS `src[0]`, a real
    # CONST node, so keeping `n.src` is what leaves that CONST IDENTICAL -- which is what
    # this plant's own docstring says the CONST nodes must do. The old spelling read
    # `a.size` (a field that no longer exists) and rebuilt `src=()`.
    return UOp(Ops.ALLOC, src=n.src, arg=ParamArg(n.arg.slot, dtypes.int,
                                                 device=n.arg.device, bind_on_realize=True))
  return _rebuild_with(ast, Ops.ALLOC, retype)


def plant_srcswap(ast: UOp) -> UOp:
  """Swap the two children of a commutative node. MUL is commutative in tinygrad, so on
  the matmul this is a SEMANTIC no-op -- exactly why a differ that only counted nodes
  would miss it. Nothing else is touched, so the report must be the reordered pair ALONE
  and the pair's own fields must come out clean: `--plant srcswap` failing to flag the
  reordered pair's own fields is the half of this deliverable that a count-based differ
  cannot express.

  WHICH commutative node, and why it is measured rather than hardcoded to `MUL`: the plant
  now runs on `commute` too, and `--equiv`'s whole claim is about the commutative set, so a
  single MUL swap measured `--equiv` on ONE of the eight ops. MEASURED over the corpus, the
  op chosen is the FIRST commutative op in toposort order whose node count is exactly 1 --
  MUL on `matmul` (unchanged behaviour), ADD on `group`, ADD on `commute`, and MUL nowhere
  else. The "count is exactly 1" test is what keeps the plant from reordering five RESHAPEs
  in some future graph: a multi-node op would move several nodes at once and the report
  would no longer be attributable to one pair. It RAISES if there is none, because a plant
  that quietly finds nothing is a plant that reports AGREE for its own reasons."""
  # `COMM` holds BARE NAMES (`o.name`), because `Node.op` is the wire text -- so the
  # membership test here is on `n.op.name` and not on `n.op`. MEASURED: `Ops.ADD in COMM`
  # is `False`, and `Ops.ADD == "ADD"` is `False` too, so the wrong spelling here answers
  # an EMPTY list and the plant reports "no commutative op" on a graph built out of six.
  counts = collections.Counter(n.op.name for n in ast.toposort(enter_calls=True) if n.op.name in COMM)
  if not counts:
    raise SystemExit(f"plant srcswap: no commutative node in the graph at all; COMM has "
                     f"{len(COMM)} ops and none of them is here")
  singles = [o for o, c in counts.items() if c == 1]
  if not singles:
    raise SystemExit(f"plant srcswap: no commutative op occurs exactly once in "
                     f"{dict(counts)}")
  op = next(n.op for n in ast.toposort(enter_calls=True) if n.op.name in singles)
  return _rebuild_with(ast, op, lambda n: UOp(op, src=(n.src[1], n.src[0])))


def plant_shape(ast: UOp) -> UOp:
  """Reverse the `(4, 3)` shape STACK's two CONST children, so the RESHAPE over it answers
  shape `(3, 4)` where it answered `(4, 3)`. Upstream's own lesson applied to a fixture:
  ops.bend:2432-2440 records that swapping two shape args leaves op, nsrc and the src
  sequence identical, which is why a count is not a gate.

  MEASURED, and it is why this plant reaches rung 2 and not rung 1: it moves the STACK's
  `src` ORDER, and `src` IS in the core, so the STACK's core moves and so does every
  consumer's. The report is six rung-2 pairs, and exactly one of them -- RESHAPE#5 -- names
  the `shape` field. What this ESTABLISHES is that a shape field is named as a shape field:
  it is not folded into the identity and it is not summarised as a node difference.
  (A shape change with `src` INTACT would land on rung 1. A CONST dtype plant cannot get
  there either, and the reason is worth stating because the obvious reading of ops.py:199
  is wrong: MEASURED, `UOp.const(4, dtypes.i32)` does NOT collide with `UOp.const(4)` --
  they are different objects with different keys -- because `UOp.const` (ops.py:629-635)
  ends in `.cast(dtype)` and so builds a `CAST`, not a second `CONST`. A CONST's dtype is
  therefore genuinely DERIVED from its arg (`dtype_from_uop`, ops.py:184-190) and cannot be
  set independently at all. Reported as a measured theorem, not closed with a row that
  encodes it.)

  WHAT RUNG 1 IS FOR, then, stated precisely: `dtype` and `shape` are DERIVED on both sides
  -- `UOp.dtype` -> `dtype_from_uop` (ops.py:247), `UOp.shape` -> `_shape` (ops.py:454) --
  and both read only op/src/arg, i.e. only the core's constituents. So a rung-1 mismatch
  cannot mean "the graphs differ"; it means the two IMPLEMENTATIONS of `dtype_from_uop` and
  `_shape` disagree about the same node, which is a real class of port bug (the port
  computes both in one FOLD, fold.bend's `DtShape`, a different implementation that can and
  does fail -- that is why `fold.shape` can answer `R`). Rung 1 has not fired on any graph
  measured today."""
  # The `(4, 3)` STACK, named by its CONST VALUES and not by its position: this graph has
  # two two-CONST STACKs, `(4,3)` and `(3,5)`, and picking by position would plant the wrong
  # one the day the graph grows a dimension. Note it CANNOT be named by `n.shape` -- a
  # STACK's shape is its element COUNT (`_shape`, ops.py:331), so all four of this graph's
  # STACKs answer `(2,)` or `(3,)`. The outer RESHAPE's `marg` is still `(4,1,3)` and the
  # element count is unchanged, so no other node's shape moves.
  sts = [n for n in ast.toposort(enter_calls=True) if n.op is Ops.STACK and [s.arg for s in n.src] == [4, 3]]
  assert len(sts) == 1, f"expected exactly one (4,3) STACK, got {len(sts)}"
  st = sts[0]
  return _rebuild_with(ast, Ops.STACK,
                       lambda n: UOp(Ops.STACK, src=(n.src[1], n.src[0])) if n is st else n)


def plant_bytes(ast: UOp) -> UOp:
  """TWO `Ops.BINARY` nodes of the SAME LENGTH with DIFFERENT CONTENT, hung off the root.

  This is the `bytes` residual made into a REPORTED MISMATCH. Before it, a length-only
  comparison was invisible: two graphs differing only in blob content scored identical, and
  the reason was stronger than "the printer shows less" -- MEASURED, the port's
  `ABlob{4}` makes the two the SAME arena node (`Arena.next` 2 after two inserts), while
  upstream's `UOp(Ops.BINARY, (), b"aaaa")` and `..., b"bbbb")` are different objects with
  different keys (`tinygrad/uop/ops.py:201` keys on `arg`). So this plant is expected to
  report the two nodes as ONLY-PY, because the port cannot express the second one at all.
  That is the point: an invisible hole has become a row."""
  b1 = UOp(Ops.BINARY, (), b"aaaa")
  b2 = UOp(Ops.BINARY, (), b"bbbb")
  return UOp(Ops.SOURCE, src=(ast, b1, b2), arg=None)


def plant_pyuop(ast: UOp) -> UOp:
  """A `PYLITERAL` whose arg holds a `UOp`, hung off the root. This is the nested-UOp
  residual made into a REPORTED MISMATCH. `at_value(u, "u")` counts the refusal and
  `SHAPE_NONE_HITS`-style the row shows the node as ONLY-PY, because the port has no
  `Arg` variant for a UOp and its `ATuple` cannot be told apart from PERMUTE's literal
  ints. MEASURED that the nested UOp is in neither `src` nor `toposort`, so the differ
  could not have resolved it even if the port could hold it."""
  return UOp(Ops.PYLITERAL, src=(ast,), arg=(UOp.const(4),))


def plant_opt(ast: UOp) -> UOp:
  """A `SINK` carrying a NON-DEFAULT `KernelInfo`: two `applied_opts` and a non-empty
  `opts_to_apply`. This is the `KernelInfo` residual made into a REPORTED MISMATCH, and it
  is also the regression row for the emitter CRASH: before the `enum.Enum` arm,
  `carg(Ops.SINK, ...)` raised `TypeError: vars() argument must have __dict__ attribute`
  on this exact value, so this plant is the smallest thing in the file that reproduces it.
  MEASURED: `OptOps` is a plain `Enum` and an enum MEMBER has no `__dict__`, so `vars()`
  is right to refuse."""
  from tinygrad.codegen.opt import Opt, OptOps
  from tinygrad.uop.ops import KernelInfo
  ki = KernelInfo(name="plant", applied_opts=(Opt(OptOps.TC, 0, 4), Opt(OptOps.SWAP)),
                  opts_to_apply=(Opt(OptOps.PADTO, 1),), beam=2)
  return UOp(Ops.SINK, src=(ast,), arg=ki)


def plant_sym1(ast: UOp) -> UOp:
  """The TWO symbolic dims COLLAPSED INTO ONE -- `--graph sym --plant sym1`.

  This is the controlled experiment for the symbolic-dim limit, and it is a PLANT rather
  than a second graph on purpose: both PARAMs are replaced by the SAME `_variable("n")`,
  and because the ucache is structural the two STACKs and the two RESHAPEs each collapse
  to ONE node. MEASURED: 12 nodes go to 9 (PARAM, STACK and RESHAPE #2 each merge into
  # their first), and the GROUP's `src` becomes `n(i8,i8)` against the unplanted
  `n(i8,i11)`.

  So the pair the differ is asked about is: same op, same dtype, same `shape` -- `(U,l0:4)`
  on both RESHAPEs, which is the LIMIT -- and a different `src`. If the differ reports
  nothing here, then `U` really is a hole in its identity and the limits file is right to
  say so. It reports, and CONFLATION 4 in `conf` asserts it.

  IT MUST NOT BE A GRAPH. A second fixture would call `Tensor.empty(4,3)` again and mint
  the next `ParamArg.slot` from the process-global counter, so the planted graph would
  differ from the unplanted one in the ALLOC's slot too -- a second difference of a
  different kind, which is exactly how an attributable measurement becomes a confounded
  one. Rebuilding from `ast` keeps every other byte identical by construction."""
  return _rebuild_with(ast, Ops.PARAM, lambda n: _variable("n"))


def plant_disarm(ast: UOp) -> UOp:
  """THE DISARM, and it is the control `plant_dsexpand` needs to be believed.

  **A RED WITH NO PAIRED DISARM PROVES NOTHING ABOUT WHERE IT LANDED.** Three controls in
  this project were found disarmed -- one leaving six lanes green -- so a plant that reports
  DISAGREE is not evidence that the differ can see the thing the plant changed; it is
  evidence that the differ can see SOMETHING. The disarm is the same edit with the part that
  carries the meaning removed, and it must report AGREE on the same graph with the same node
  count and the same field-records.

  WHAT IT EDITS, and why this edit is the right null: it renames the EXPAND's MARGIN `CONST`
  -- the node `plant_dsexpand` also targets -- from `3` to a DIFFERENT CONST THAT IS ALREADY
  IN THE GRAPH AND ALREADY ITS CHILD. `Ops.CONST`'s arg is a `PyConst`, and upstream's ucache
  (ops.py:201) keys on `(op, src, arg, tag, type(arg))`, so `CONST 3` IS `CONST 3` however
  this fixture reaches it: changing the reference without changing the value is a rebuild
  that the ucache collapses, and the emitted stream must come out byte-identical.

  SO THE PAIR IS A CONTROLLED EXPERIMENT rather than two edits:
    * `dsexpand` -- the target node's margin VALUE changes `3` -> `1`. Shape moves, and the
      differ NAMES `shape`.
    * `disarm`   -- the target node's margin is re-referenced to the same value. Nothing
      moves, and the differ reports AGREE.
  A red plus a green on the same graph, same node count, same op census, is the difference
  between "the differ can see a difference" and "the differ names the field the difference
  is in". `bw-p2.py` asserts both, and it asserts the disarm's AGREE with the same
  preconditions it applies to the plant."""
  xs = [n for n in ast.toposort(enter_calls=True) if n.op is Ops.EXPAND]
  targ = [n for n in xs if n.src[1].op is Ops.CONST and n.src[1].arg == 3]
  if len(targ) != 1:
    raise SystemExit(f"plant disarm: expected exactly 1 EXPAND whose margin is `CONST 3`, got "
                     f"{len(targ)} of {[n.src[1].op.name for n in xs]}")
  # The SAME node object, reached through the same value. `UOp.const(3)` on this tree returns
  # the interned `CONST 3` (MEASURED: `UOp.const(3) is UOp.const(3)` is True -- ops.py:201's
  # ucache), so the rebuilt node's `src[1]` IS the object the original had, and every other
  # node above it is `n.replace(src=...)` of an unchanged child.
  same = UOp.const(3)
  tgt = targ[0]
  return _rebuild_with(ast, Ops.EXPAND,
                       lambda n: UOp(Ops.EXPAND, src=(n.src[0], same)) if n is tgt else n)


def plant_params(ast: UOp) -> UOp:
  """THE THIRD COMPONENT OF `pI(`, WRONG ON PURPOSE. **THE PLANT THAT PROVES THE FORM IS
  ALIVE.**

  **WHAT IT EDITS.** The `PROGRAM` node's `ProgramInfo`, and ONLY its `params` field: the
  LAST param is dropped, so the third component of the `pI(` row goes from three `P(...)`
  records to two. Nothing else moves -- the node's op, its dtype, its shape, its tag, its
  `src` and every other node of the graph are untouched, so the report is the `arg` field
  of ONE node and not a cascade.

  **WHY IT EXISTS, AND IT IS THE POINT OF THE WHOLE UNIT.** The `pI(` form was DEAD IN
  BOTH SIDES for the corpus's whole life: MEASURED 2026-10-22, the 34 graphs produced
  **ZERO** `pI(` rows, and the oracle's own arm read `x.vars`, which does not exist at
  this pin (`hasattr(ProgramInfo(), "vars")` is **False**). **A FORM THAT NO GRAPH
  REACHES IS A LABEL.** This plant is the control that says the form is a COMPARISON: if
  the third component were dropped from the form, or rendered as a constant, this plant
  would move NOTHING and the corpus would report AGREE -- which is the failure this plant
  exists to make impossible.

  **IT MUST NOT BE A NEW GRAPH.** A second fixture would call `Tensor.empty` again and
  mint the next `ParamArg.slot` from the process-global counter, so the planted graph
  would differ from the unplanted one in a SLOT as well -- a second difference of a
  different kind, which is exactly how an attributable measurement becomes a confounded
  one. (`plant_sym1`'s docstring says this about the symbolic case; it is the same
  rule.) So the plant EDITS the graph the corpus already has, and the edit is inside the
  node's own `arg`, where no counter is involved.

  **THE ROOT IS HANDLED, AND IT IS HANDLED BECAUSE `_rebuild_with` DOES NOT REPLACE THE
  ROOT.** `_rebuild_with` replaces a node only when `par.get(n) is not None` -- a node
  with a parent -- so the ROOT is rebuilt from its children and NEVER replaced. On every
  other graph the planted op is not the root, and here it IS: `prog`'s root is the
  `PROGRAM`. So the root case is spelled out, and a graph whose PROGRAM is not the root
  still goes through `_rebuild_with`.

  **IT RAISES RATHER THAN PLANTING NOTHING.** A plant that quietly finds no target
  reports AGREE for its own reasons -- `plant_srcswap`'s docstring records the version
  that did (`pl is ast`, and it reported AGREE) -- so the count of PROGRAM nodes is
  CHECKED and the plant refuses to run on a graph that has none."""
  from dataclasses import replace
  progs = [n for n in ast.toposort(enter_calls=True) if n.op is Ops.PROGRAM]
  if len(progs) != 1:
    raise SystemExit(f"plant params: expected exactly 1 PROGRAM node in the graph, got "
                     f"{len(progs)} -- the plant edits a PROGRAM's `ProgramInfo.params` and "
                     f"must be re-measured if the fixture changes")
  tgt = progs[0]
  if not tgt.arg.params:
    raise SystemExit("plant params: the PROGRAM's `params` is EMPTY, so there is nothing to "
                     "drop and the plant would report AGREE for its own reasons")
  def drop(n: UOp) -> UOp:
    return n.replace(arg=replace(n.arg, params=n.arg.params[:-1]))
  if tgt is ast:
    return drop(ast)
  return _rebuild_with(ast, Ops.PROGRAM, drop)


def plant_dsexpand(ast: UOp) -> UOp:
  """THE PLANT FOR `bw`, and it plants the op the graph exists to reach.

  `EXPAND`'s second src is its MARGIN -- `ops.py:816` `case Ops.RESHAPE | Ops.EXPAND: return
  self.src[1].as_shape`, and the shape is `tuple(self.marg) + ps` (ops.py:412-415) -- so the
  margin is the op's defining input and changing it changes the op's SHAPE. This plant takes
  the SECOND EXPAND and swaps its `CONST 3` margin for the `CONST 1` already in the graph, so
  the gradient seed reads `(1,4,4)` where it read `(3,4,4)`.

  **THE FIRST VERSION OF THIS PLANT DIED, AND THE DEATH IS THE POINT.** It replaced that
  margin with the FIRST EXPAND's own `STACK(4,4)`, which drops a dim rather than changing
  one: the seed became `(4,4)`, the `PERMUTE (1,2,0)` above it became an invalid permutation
  of len 2, and upstream RAISED --
  `ValueError: invalid permutation (1, 2, 0) of len 4`, ops.py:415 -- **from inside `cshape`**,
  which is called by `row_of` for EVERY node. So the emitter died rather than reporting, and
  a dying emitter is indistinguishable in a row-counting harness from one with nothing to say.
  That is LIMITS defect 13 (`BYTE-IDENTICAL` over two 0-byte files) and defect 17 (the `SINK`
  with `arg=None` that crashed the emitter) arriving at a THIRD site, and it is why the
  margin is changed to a value of the same ARITY rather than to a different shape.

  IT IS A PLANT AND NOT A NEW GRAPH. A second fixture would have added a node count; a plant
  changes ONE field of a graph the corpus already has and asserts the differ NAMES it.
  `bw-p2.py` asserts three preconditions before it reports anything -- the planted stream is
  not byte-identical to the clean one, at least one FIELD is named rather than merely a digest
  moving, and the differ's verdict is DISAGREE naming `shape` -- because a plant that reports
  AGREE is not a plant, and `plant_srcswap`'s docstring records the version that did (`pl is
  ast`, and it reported AGREE).

  THE TARGET IS NAMED BY ITS MARGIN'S VALUE, not by `toposort` position. MEASURED, calling
  CPython: the two EXPANDs' `src[1]` are a `STACK` (arg `None`, shape `(2,)`) and a
  `CONST 3` (shape `()`), so "the EXPAND whose margin is `CONST 3`" names exactly one node
  and survives construction order changing. `n.shape` cannot name it -- a CONST's shape is
  `()` for EVERY value (ops.py:331) -- which is why `plant_shape` names a STACK by its
  children's `arg` too."""
  xs = [n for n in ast.toposort(enter_calls=True) if n.op is Ops.EXPAND]
  if len(xs) != 2:
    raise SystemExit(f"plant dsexpand: expected exactly 2 EXPAND nodes in the graph, got "
                     f"{len(xs)} -- the plant is written against `bw`'s measured census "
                     f"ALLOC=2 CAST=1 CONST=4 EXPAND=2 GROUP=1 MUL=2 PERMUTE=4 REDUCE=2 "
                     f"RESHAPE=8 STACK=6 and must be re-measured if the fixture changes")
  targ = [n for n in xs if n.src[1].op is Ops.CONST and n.src[1].arg == 3]
  if len(targ) != 1:
    raise SystemExit(f"plant dsexpand: expected exactly 1 EXPAND whose margin is `CONST 3`, "
                     f"got {len(targ)} of {[n.src[1].op.name for n in xs]}")
  # The replacement margin is the `CONST 1` ALREADY IN THE GRAPH, so the plant's own diff
  # contains no node that exists only to be a margin -- the ucache (ops.py:201) would return
  # that same node for a fresh `UOp.const(1)` anyway, so minting one would be a second
  # spelling of the same node rather than a new fact.
  one = next(n for n in ast.toposort(enter_calls=True) if n.op is Ops.CONST and n.arg == 1)
  tgt = targ[0]
  return _rebuild_with(ast, Ops.EXPAND,
                       lambda n: UOp(Ops.EXPAND, src=(n.src[0], one)) if n is tgt else n)


PLANTS = {"dtype": plant_dtype, "srcswap": plant_srcswap, "shape": plant_shape,
          "bytes": plant_bytes, "pyuop": plant_pyuop, "opt": plant_opt,
          "sym1": plant_sym1, "dsexpand": plant_dsexpand, "disarm": plant_disarm,
          # THE PLANT FOR THE `pI(` FORM, and the only one that can reach a `ProgramInfo`.
          # It needs the `prog` graph -- no other graph in the corpus is a `PROGRAM` -- so
          # `checks/differ.py`'s `PLANTS` tuple needs `("params", "prog")` beside the six
          # `matmul` ones and the `sym` one.
          "params": plant_params}


def emit_py(graph: str, plant: str | None) -> list[str]:
  """The CPython side. A plant edits THIS SIDE'S COPY and nothing else -- never the live
  tree, never a port file. 400 oracles under `.agents/slop/` mutate a COPY for the same
  reason."""
  ast = base(graph)
  if plant:
    ast = PLANTS[plant](ast)
  # The arena indices are the TOPOSORT POSITIONS, so R1 is a construction-order number
  # rather than a hash. Deliberate: the differ pairs structurally, so `id` is for the
  # reader only, and a construction-order number is the only one checkable against
  # `print_uops`' own output.
  # R1's ALIGNMENT. CPython's ucache has no index; the port's arena spends index 0 on its
  # bottom node (ops.bend:1162-1168: "the arena starts with the bottom at index 0"), so this
  # side counts from 1 too. The ids are REPORTING ONLY and the differ never keys on them,
  # but with the alignment the two canonical files are byte-comparable and a plain
  # `diff 01-canon-py.txt 02-canon-bend-bound.txt` is ITSELF a check -- the cheapest one
  # in this file, and the one that fails first when an atom letter moves.
  #
  # `enter_calls=True` IS NOT OPTIONAL AND WAS NOT BEFORE EITHER. The re-vendor FLIPPED the
  # default: upstream `002630241:286` reads `def toposort(self, gate=None, enter_calls=False)`
  # against `a741a469f^:297` `def toposort(self, gate=None, enter_calls=True)`, with a
  # byte-identical body. A caller relying on the default therefore got a DIFFERENT ARENA
  # and no error at all: on `loop` the arena was 3 nodes (CALL, PARAM, CONST) because the
  # whole kernel body hangs off the CALL, and `row_of` then raised `KeyError` on the first
  # `ix[id(s)]` for a body node. Spelled out at every call site, so the next flip is a
  # `TypeError` and not a three-node arena.
  lst = list(ast.toposort(enter_calls=True))
  ix = {id(n): i + 1 for i, n in enumerate(lst)}
  return [row_of(n, i + 1, ix) for i, n in enumerate(lst)]


# ---------------------------------------------------------------------------
# THE BEND SIDE. Re-run on an empty stream: `bend` stack-overflows on roughly 1 run in 20
# and prints nothing, which is indistinguishable from "this file has no rows" -- the trap
# that had twelve committed files print 0 rows for an hour.
def clean_env(dev: str) -> dict:
  """`PYTHONPATH` REMOVED (it contaminates a control) and `LC_ALL=C` SET (a locale-colated
  sort fabricates diffs, including on a no-op control).

  `BEND_NO_TELEMETRY=1` IS SET, AND IT IS THE ONLY OFF-REPO INPUT IN THE MEASUREMENT. The
  compiler's daily check (`bend2/main.ts:185-211`) fetches `https://bend-lang.com/check` once
  a day into `~/.bend/check.json` -- the DEVELOPER's HOME, not this repository -- and prints
  `bend <published> is available` on stderr when the published version beats the local one.
  That notice IS the D10 transcript (`attempt_note`, below), so without this the corpus pins a
  network answer and the next upstream Bend release reds the pin with no repo change at all.
  MEASURED 2026-10-22, five cases, this oracle's own `emit_bend`, each with its own `HOME` so
  the user's cache was never touched: cache ver=2.0.38 -> one transcript, cache ver=2.0.39 ->
  a DIFFERENT one, and `BEND_NO_TELEMETRY` -> the SAME one with and without a cache and with
  and without a network. The flag is the compiler's OWN switch (`main.ts:186-188`): this asks
  the compiler to be quiet, not to be different.
  """
  e = {k: v for k, v in os.environ.items() if k != "PYTHONPATH"}
  e.update(LC_ALL="C", DEV=dev, BEND_NO_TELEMETRY="1")
  return e


# THE TRANSIENT, IN THE COMPILER'S OWN WORDS, AND THE ARITHMETIC THAT BOUNDS IT.
#
# `bend` stack-overflows on roughly 1 run in 20.  At the PINNED compiler that failure is LOUD,
# and the pin is what makes that nameable rather than a matter of faith:
#   `bend2/comp.ts:159-167`  `ERRS[7]` is the literal `memory fault (machine stack overflow?)`.
#   `bend2/comp.ts:3415`     `ERR_DEEP 7`, the code that text is filed under.
#   `bend2/comp.ts:3642-3645` `err_fail` writes it: `fflush(stdout); fprintf(stderr, "bend:
#                             %s\n", msg); _exit(1)`.  `err_trap` (:3649-3651) is what calls it,
#                             from the SIGSEGV/SIGBUS that the guarded mmap raises.
#   `bend2/comp.ts:6337`     the interpreter lane translates a host `RangeError` into the SAME
#                             `ERRS[7]` string, and `main.ts:971` has a second spelling for one
#                             raised above that.  Both lanes go to fd 2 and both exit 1.
#   `tests/io/stack_fault_trap.bend:59-60` is the compiler's OWN regression for it, expecting
#                             `#|bend: memory fault (machine stack overflow?)` and `#|exit 1`.
# So a machine-stack overflow is NOT a signal death -- `rc` is 1, never -11/139/-9 -- and NOT an
# empty stream.  `references/bend` is a DEPTH-1 clone (`git rev-list --count HEAD` == 1), so
# what the OLDER compilers printed here is NOT CHECKABLE from this tree; `gates/gatekit.py:135`
# measured "no stdout and no error at all" on one of them and that claim is STALE for this pin.
STACK_OVERFLOW = ("memory fault (machine stack overflow?)", "machine stack overflowed")

# HOW MANY ATTEMPTS, AND HOW LONG ONE MAY TAKE.  Both are arithmetic from a measurement, not
# taste.  MEASURED on the pinned v2.0.37 and CITED, not re-taken by this edit: one emission is
# 1.29 s, the 34-graph corpus is 44 s, `differ.py run` is 182 s.
#   60 s is 46x that mean, and it is the CEILING ON A HANG, not a budget: a graph that takes 46x
#   the corpus mean is not slow, it is a different machine, and TIMED-OUT is the truthful name
#   for that.  A timeout RAISES rather than retries, so too tight a bound costs a loud failure
#   and never a wrong answer.
#   WORST CASE PER GRAPH  3 x 60 = 180 s, against 5 x 1800 = 9000 s before: 50x less, and no
#   single graph can cost thirty minutes.  WORST CASE FOR THE CORPUS  34 x 180 = 6120 s.
#   3 attempts, not 5: at 1-in-20, P(three in a row) = 1/8000 and P(at least one of 34 graphs
#   gives up) = 1 - (1 - 1/8000)^34 = 0.42%.  Attempts 4 and 5 divide that by ~400 and cost
#   2.4x the worst case for 0.006% of the expected cost (1.0531 vs 1.0525 attempts per graph).
TRIES, BEND_TIMEOUT = 3, 60


def classify(rc: int, out: str, err: str) -> tuple[list[str], list[str], str]:
  """`(rows, header, verdict)` for ONE bend attempt, and the verdict is one of four.

  `RETRY`   bend NAMED a machine stack overflow -- the one documented transient, and the only
            shape worth another attempt.  Decided by the STRING, never by `rc` and never by the
            emptiness of stdout: `rc` is 1 for a stack overflow AND for a missing file AND for
            `SOME PROOFS FAIL` (`runs/graphcmp/D/D10-zerorow-guard.txt.err`, measured), and an
            empty stream is an ANSWER as often as it is a death.
  `ANSWER`  rc == 0 and the probe PRINTED.  Whatever the row count, this is what was asked
            for, and the witness is that it printed rather than that it printed in this
            file's shape -- `--bend-probe` may point `emit_bend` at any file.
  `EMPTY`   rc == 0 and nothing printed: an ANSWER that is empty.  An answer must not be
            retried, because retried it is a lie told in the direction of green.
  `BROKE`   it did not finish and it did not name the flake.  bend said what was wrong, so
            another attempt costs another 554 MB to learn the same thing.

  WHY THE EXIT STATUS CANNOT BE THE GATE, in this file's own evidence: `graphcmp.py`'s header
  trap 6 records that `--check-only` exits 1 on a CLEAN file, the D10 transcript above records
  rc=1 with 0 rows for a file that does not exist, and `main.ts:187-213` prints
  `bend <ver> is available: run bend update` on stderr on ANY run -- which is why the D10 stderr
  tail ends in the update notice and why "stderr is non-empty" is worth nothing.
  """
  lines = [ln for ln in out.splitlines() if ln.strip()]
  rows = [ln for ln in lines if not ln.startswith("#")]
  hdr = [ln for ln in lines if ln.startswith("#")]
  if any(t in err for t in STACK_OVERFLOW):
    return rows, hdr, "RETRY"
  if rc != 0:
    return rows, hdr, "BROKE"
  # `lines`, not `hdr`: `--bend-probe` can point `emit_bend` at any file, and one that prints
  # rows with no `#` header is still an answer.  The witness is that the probe PRINTED, not
  # that it printed in this file's shape.
  return (rows, hdr, "ANSWER") if lines else (rows, hdr, "EMPTY")


# THE CONTROL TABLE for `classify`, read by `selfcheck`.  Each row is a shape the PINNED
# compiler can produce and the verdict is decided by reading the row, so this gate costs no
# `bend` run and does not wait for a 1-in-20 flake to arm itself.
CRASH_CONTROL = [
  (0, "# root=0 nodes=18 settled=True\n1:ADD 2:MUL\n", "", "ANSWER",
   "graphcmp.bend:1671 prints the `#` header then the rows and `main() -> IO(Unit)` exits 0"),
  (0, "# root=0 nodes=1 settled=True\n", "", "ANSWER",
   "an EMPTY answer: the probe ran and the graph has no arena nodes. The old rule retried "
   "this five times and then called it a failure -- a retry that fires on an answer"),
  (0, "1:ADD 2:MUL\n", "", "ANSWER",
   "a `--bend-probe` file with rows and no `#` header is still an answer"),
  (1, "", "bend: memory fault (machine stack overflow?)\n", "RETRY",
   "comp.ts:3415 `ERR_DEEP 7` -> :3642-3645 `err_fail` -> stderr, `_exit(1)`; the compiler's "
   "own `tests/io/stack_fault_trap.bend:59-60` expects exactly this string and `#|exit 1`"),
  (1, "", "Error: the machine stack overflowed (a deep recursion, or a literal too large to "
   "expand)\n", "RETRY",
   "main.ts:971 `book_err`'s RangeError arm -- the interpreter lane's second spelling"),
  (1, "", "SOME PROOFS FAIL\nError: - message : no such file: "
   ".agents/slop/graphcmp-empty.bend\nbend 2.0.35 is available: run bend update\n",
   "BROKE", "the D10 transcript VERBATIM (`runs/graphcmp/D/D10-zerorow-guard.txt.err`, "
   "measured): five identical attempts, rc=1, a file that does not exist, and the old rule "
   "reporting it as the stack flake"),
  (1, "# root=0 nodes=18 settled=True\n1:ADD 2:MUL\n", "", "BROKE",
   "a TORN run -- rows printed and the exit status still non-zero. `gates/gatekit.py:370` "
   "already requires `rc == 0` for the same reason; taking rows from a failed run reports a "
   "byte mismatch as a port bug"),
  (0, "# root=0 nodes=18 settled=True\n1:ADD 2:MUL\n",
   "bend 2.0.37 is available: run bend update\n", "ANSWER",
   "main.ts:187-213 prints the update notice on stderr on ANY run, so a non-empty stderr must "
   "not demote an answer -- and 'stderr is non-empty' is worthless as a discriminator"),
  (0, "", "bend 2.0.37 is available: run bend update\n", "EMPTY",
   "the notice alone with nothing printed: still not a crash"),
  (1, "", "", "BROKE",
   "rc != 0 and silence. `gates/gatekit.py:135` measured THIS shape as the stack overflow on "
   "an older compiler; at the pinned v2.0.37 the compiler prints ERRS[7], so a silent one is "
   "a failure -- and a stale token degrades to a loud failure, never to a silent green"),
]


def attempt_note(attempt: int, rc: int, rows: list[str], hdr: list[str],
                 verdict: str, err: str) -> str:
  """One line per attempt.  It carries the VERDICT and the whole stderr rather than its tail:
  the D10 transcript's tail is the update notice, so a tail can hide the only line that says
  what went wrong."""
  return (f"bend attempt {attempt}: {len(rows)} rows, {verdict}, rc={rc}"
          + (f", {' | '.join(hdr)}" if hdr else "")
          + f", stderr: {' '.join(err.split())[-240:] or '(empty)'}")


def emit_bend_many(dev: str, graphs: list[str], tries: int = TRIES,
                   probe: pathlib.Path | None = None) -> tuple[dict[str, list[str]], dict[str, list[str]]]:
  """ONE bend process for MANY graphs, and the per-graph rows are the SAME ROWS.

  MEASURED 2026-10-30: the corpus spawned one `bend` per graph, and each process
  paid the SAME 21,440-line typecheck, so the bend side cost 68.6 s for 36 graphs
  against 4.5 s for the python side. The lane takes `ALLGRAPHS` followed by the
  graph names and prints `# graph=NAME` before each graph's own `# root=` header
  and rows. This function splits the stream on that marker and hands back each
  graph's ROWS -- the marker is a COMMENT, so it is not a row, and the rows are
  byte-for-byte the rows the one-graph lane printed.

  The ONE-graph path is `emit_bend`, and it is UNCHANGED: it prints no marker at
  all, so its stdout is byte-for-byte what it was.

  The NOTES are the attempt transcript, and they are returned beside the rows
  because the per-graph commands print them and the batch prints the SAME line
  for each graph: a batch artifact that lost the note would not be the artifact
  the per-graph path writes."""
  if not graphs:
    return {}, {}
  notes = []
  for attempt in range(1, tries + 1):
    try:
      c = subprocess.run([str(BEND), str(probe or BEND_PROBE), "ALLGRAPHS", *graphs], cwd=REPO,
                         capture_output=True, text=True, env=clean_env(dev),
                         timeout=BEND_TIMEOUT * max(1, len(graphs)))
    except subprocess.TimeoutExpired:
      raise SystemExit(f"emit bend {len(graphs)} graphs: TIMED-OUT after "
                       f"{BEND_TIMEOUT * max(1, len(graphs))}s on attempt {attempt} -- a FAILURE, "
                       f"not a verdict, and deliberately NOT retried")
    rows, hdr, verdict = classify(c.returncode, c.stdout, c.stderr)
    if verdict == "ANSWER":
      blocks, heads = split_graphs(c.stdout, graphs)
      # THE PER-GRAPH NOTE, and it is the SAME LINE the per-graph path wrote:
      # `attempt_note` over that graph's OWN rows and OWN headers. A batch note
      # that named the whole stream's rows would not be the artifact the
      # per-graph path writes, and the corpus compares these bytes.
      per_graph = {g: [attempt_note(attempt, c.returncode, blocks[g], heads[g], verdict, c.stderr)]
                   for g in graphs}
      return blocks, per_graph
    notes.append(attempt_note(attempt, c.returncode, rows, hdr, verdict, c.stderr))
    if verdict != "RETRY":
      break
  raise SystemExit("emit bend %d graphs: %s after %d of %d attempt(s) -- a FAILURE, not a verdict:\n  %s"
                   % (len(graphs), verdict, len(notes), tries, "\n  ".join(notes)))


def split_graphs(out: str, graphs: list[str]) -> tuple[dict[str, list[str]], dict[str, list[str]]]:
  """A multi-graph stream -> each graph's ROWS and each graph's HEADERS.

  The stream is `# graph=NAME` then that graph's `# root=` header then its rows,
  and the split takes the bytes BETWEEN two markers. A graph whose marker is
  missing, or whose block names a graph nobody asked for, is an ERROR and not an
  empty answer: an empty answer is a measurement, and a missing marker means the
  lane and the driver disagree about the format.

  The HEADERS are returned because the per-graph attempt note names them, and a
  batch note that named every graph's header would not be the note the
  per-graph path wrote."""
  blocks: dict[str, list[str]] = {}
  heads: dict[str, list[str]] = {}
  current: str | None = None
  for ln in out.splitlines():
    if ln.startswith("# graph="):
      current = ln[len("# graph="):]
      if current in blocks:
        raise SystemExit(f"emit bend: the graph {current!r} was emitted twice")
      blocks[current] = []
      heads[current] = []
    elif current is not None and ln.startswith("#"):
      heads[current].append(ln)
    elif current is not None:
      blocks[current].append(ln)
  missing = [g for g in graphs if g not in blocks]
  extra = [g for g in blocks if g not in graphs]
  if missing or extra:
    raise SystemExit(f"emit bend: the stream did not carry the graphs that were asked for "
                     f"(missing={missing}, unexpected={extra})")
  return blocks, heads


_BEND_BATCH: dict[tuple[str, str], dict[str, tuple[list[str], list[str]]]] = {}


def _bend_batch(dev: str, graph: str, tries: int,
                probe: pathlib.Path | None) -> tuple[list[str], list[str]]:
  """THE BATCH CACHE'S READ. One bend process answers EVERY graph, and every
  graph's rows and attempt note are kept for the rest of this process's life.

  The key is `(dev, str(probe))`, because the rows are a function of the DEVICE
  and of the PROBE and of nothing else: a second request on another device, or
  against another probe, must not be answered from the first one's rows. A graph
  outside `sorted(GRAPHS)` is not in the population, so it falls back to the
  per-graph path -- the old way -- and it is not an error."""
  key = (dev, str(probe))
  if key not in _BEND_BATCH:
    graphs = sorted(GRAPHS)
    rows, notes = emit_bend_many(dev, graphs, tries=tries, probe=probe)
    _BEND_BATCH[key] = {g: (rows[g], notes[g]) for g in graphs}
  hit = _BEND_BATCH[key].get(graph)
  if hit is not None:
    return hit
  return emit_bend_one(dev, graph, tries, probe)


def emit_bend_one(dev: str, graph: str, tries: int,
                  probe: pathlib.Path | None) -> tuple[list[str], list[str]]:
  """THE PER-GRAPH PATH, as a DEF, so the batch cache can fall back to it."""
  notes = []
  for attempt in range(1, tries + 1):
    try:
      c = subprocess.run([str(BEND), str(probe or BEND_PROBE), graph], cwd=REPO,
                         capture_output=True, text=True, env=clean_env(dev),
                         timeout=BEND_TIMEOUT)
    except subprocess.TimeoutExpired:
      # A HANG IS NOT THE FLAKE, and a hang is the one shape where a retry costs the most:
      # another attempt is another full budget of a 554 MB process. So this raises on the
      # first one. Before this, a timeout was an uncaught `TimeoutExpired` -- a traceback,
      # which names nothing.
      raise SystemExit(f"emit bend {graph}: TIMED-OUT after {BEND_TIMEOUT}s on attempt "
                       f"{attempt} -- a FAILURE, not a verdict, and deliberately NOT retried: "
                       f"{tries - attempt} attempt(s) held back")
    rows, hdr, verdict = classify(c.returncode, c.stdout, c.stderr)
    notes.append(attempt_note(attempt, c.returncode, rows, hdr, verdict, c.stderr))
    if verdict == "ANSWER":
      return rows, notes
    if verdict != "RETRY":
      break
  raise SystemExit("emit bend %s: %s after %d of %d attempt(s) -- a FAILURE, not a verdict:\n  %s"
                   % (graph, verdict, len(notes), tries, "\n  ".join(notes)))


def emit_bend(dev: str, graph: str, tries: int = TRIES,
              probe: pathlib.Path | None = None) -> tuple[list[str], list[str]]:
  """`graph` is REQUIRED, with no default, and that is the fix rather than the style.
  MEASURED: `graph` defaulted to `"matmul"` and all three call sites passed only `dev`, so
  `--graph reduce` compared the py side's `sum(axis=1)` against the bend side's MATMUL --
  7 py rows against 18 bend rows, every one of them reported as a real difference, and the
  verdict said DISAGREE while naming no cause. A default that is also the DEFAULT `--graph`
  is a silent wrong answer: it is correct for the default invocation, so no test of the
  default invocation can see it, and the disagreement it produces looks like a port bug.
  Making the argument required turns a future omission into a TypeError.

  `probe` exists so the re-run guard can be SEEN TO FIRE: point it at a file that prints
  nothing and this must raise, not answer. Measured 20 consecutive runs of the real probe:
  20 x 18 rows, zero empty, so the trap never fired naturally today and an untested guard
  is exactly the guard that does not work.

  THE BATCH CACHE, and it is OPT-IN through `GRAPHCMP_BEND_BATCH`: a caller that asks
  for MANY graphs in ONE process -- the coverage census does, for all 36 -- pays the
  21,440-line typecheck ONCE instead of 36 times. MEASURED 2026-10-30: 82.5 s for 36
  per-graph processes against 2.4 s for one batched process. The cache holds the ROWS,
  and the rows are the rows the per-graph path produced: the batch lane prints the same
  `# root=` header and the same rows under a `# graph=NAME` marker, and the marker is a
  COMMENT, so it is never a row.

  IT IS OFF BY DEFAULT, and the reason is that the per-graph path is one graph per
  PROCESS: a cache that fetched the whole population on the first request would make
  every single-graph request pay for 36 graphs. The census asks for all of them, so it
  turns the cache on; the per-graph commands do not, so they do not."""
  if os.environ.get("GRAPHCMP_BEND_BATCH"):
    return _bend_batch(dev, graph, tries, probe)
  return emit_bend_one(dev, graph, tries, probe)


# ---------------------------------------------------------------------------
class Node:
  """One record. `cores[c]` is the child's CORE, filled by `build`."""

  def __init__(self, nid: str, f: list[str]):
    self.nid = nid
    self.op, self.dtype, self.shape, self.depth, self.arg, self.src = f[1:]
    self.cores: dict[str, str] = {}
    # The child's COMMUTATIVE-CANONICAL core. A parent's `src` comparison under `equiv`
    # must use these and not `cores`, because a non-commutative parent of a commutative
    # child (the matmul's two PERMUTEs and its REDUCE) would otherwise still see the
    # child's ORDERED key and the reorder would propagate up the graph -- MEASURED, before
    # this existed `--equiv` left 2 rung-2 pairs disagreeing on `src` for PERMUTE#17 and
    # REDUCE#18 after it had already paired the MUL correctly.
    self.ecores: dict[str, str] = {}
    self.kidop: dict[str, str] = {}
    self.side = ""
    self.core = ""

  def __repr__(self) -> str:
    return f"<{self.op}#{self.nid}>"

  def key(self, equiv: bool) -> str:
    """`equiv=False` is `core` -- order-sensitive. `equiv=True` is the
    COMMUTATIVE-CANONICAL key: a commutative op's children contribute their cores SORTED,
    so `MUL(a, b)` and `MUL(b, a)` are ONE node and nothing else changes.

    This is the second of the two answers one fixture has to be able to give, and it is
    what makes "reordered but equivalent" something the differ EXPRESSES rather than
    guesses. Both answers are printed by `report`, because a differ that could only give
    one would be conflating "identical" with "equivalent" -- and those are different
    claims: `MUL(a,b)` and `MUL(b,a)` have the same `repr(arg)` (it is `repr(None)`), so a
    differ keying on `repr` calls them equal, which is the RIGHT answer for equivalence and
    the WRONG one for identity. MEASURED on `--plant srcswap`: `diff` reports the `src`
    field on `MUL py#16 vs bend#16`, `diff --equiv` reports AGREE.

    THE CANONICAL FORM MUST BE CANONICAL ALL THE WAY DOWN, and that was the second
    measured defect in `--equiv`. The first version sorted only the node's OWN children
    out of their ORDERED cores, so the MUL paired and then PERMUTE#17 -- a
    NON-commutative parent of the commutative MUL -- still carried the MUL's ordered key
    into its own key and still disagreed, and REDUCE#18 with it. Canonicalising only the
    node you are looking at propagates the difference upward, which is why the child's
    `ecore` is read here and not its `core`.
    """
    if not equiv:
      return self.core
    ks = [self.ecores[c] for c in self.src]
    if self.op in COMM:
      ks = sorted(ks)
    return hashlib.sha256((f"{self.op}\x00{self.depth}\x00{self.arg}\x00"
                           + "|".join(ks)).encode()).hexdigest()

  @property
  def loose(self) -> str:
    """Rung 2. The arg with every dtype SPEL erased, plus the children's OPS rather than
    their cores -- so a node whose only difference is a dtype finds a partner and the
    difference is reported as the `dtype` field."""
    # SORTED, not in order: a reorder of two commutative children is a difference in the
    # `src` FIELD, and if the rung-2 key were order-sensitive the swapped node would fail
    # to pair at all and be reported as "only on one side" -- which is the one report a
    # differ must never give for a node that is present on both sides. Measured: with the
    # child ops in order, `--plant srcswap` printed `ONLY-PY=1 / ONLY-BEND=1` for the MUL
    # and never named its `src`.
    return (f"{self.op}\x00{erase_depth(erase(self.arg))}\x00"
            + ",".join(sorted(self.kidop[c] for c in self.src)))

  def full(self, side: str) -> str:
    return (f"  {side}#{self.nid} {self.op} dtype={self.dtype} shape={self.shape} "
            f"depth={self.depth} arg={self.arg} src={self.src}")


def value_starts(arg: str, letter: str) -> list[tuple[int, int]]:
  """Every occurrence of `letter` that is a VALUE TAG rather than part of a string.

  The atom letters are single characters and a string payload is emitted RAW (`sNULL`,
  `s<name>`, and an Opt name like `OPT_SZ`), so a naive `arg.find("D")` finds the `D` in
  `sDefault` and rewrites it. The grammar's own rule is the fix: an atom letter is a value
  tag only when it sits where a VALUE starts -- at offset 0, or right after `(`, `,` or
  `:`. MEASURED: without this guard `erase` rewrote nothing at all in `P(i0,Di32,i12,...)`,
  because the first `)` after `D` was `P`'s own and the guard saw a comma, so
  `--plant dtype` reported its two ALLOCs as "only on one side" instead of pairing them and
  naming `dtype`.
  """
  out, i = [], 0
  while i < len(arg):
    if arg[i] == letter and (i == 0 or arg[i - 1] in "(,:"):
      j = i + 1
      while j < len(arg) and (arg[j].isalnum() or arg[j] == "_"):
        j += 1
      if j > i + 1:
        out.append((i, j))
        i = j
        continue
    i += 1
  return out


def erase(arg: str) -> str:
  """`D<name>` -> `D*`. Exhaustive by construction: a dtype appears in the normal form
  ONLY as `D<name>`, so one pass cannot miss a spelling, and `value_starts` is what keeps
  it off a string payload."""
  out, i, hits = [], 0, value_starts(arg, ATOMS["dtype"])
  for a, b in hits:
    out.append(arg[i:a])
    out.append(ATOMS["dtype"] + "*")
    i = b
  out.append(arg[i:])
  return "".join(out)


def erase_depth(arg: str) -> str:
  """`rg(i3,XWEAK,n(i0,i1))` -> `rg(i*,XWEAK,n(i0,i1))` -- the RANGE arg's DEPTH SLOT and
  nothing else.

  It exists because RUNG 2 COULD NOT NAME A DEPTH DIFFERENCE, which is MEASURED and is the
  third thing a differ has to get right. `loose` below erased the dtype and nothing else,
  and the two RANGE graphs differ in the depth AND in the axis-id list, so their `loose`
  keys differed, so they fell to rung 3 and were printed as two separate "ONLY ON THE ...
  SIDE" blocks -- the reader had to diff two lists BY EYE to see that the one difference
  was `depth`, which is the exact failure the whole file exists to remove. Erasing the
  depth slot pairs them, and `mismatches` then names `depth` and `arg` separately.

  Only the depth slot, and not every `i<digits>`: the axis ids in `n(i0,i1)` are also
  `u32` atoms, and erasing them too would make any two RANGEs pair, which is a weaker
  claim than it looks."""
  if not arg.startswith("rg(i"):
    return arg
  return "rg(i*" + arg[arg.index(","):]


def split_top(s: str) -> list[str]:
  """Split on the commas at DEPTH 0. `P(i0,Df32,i12,r(l0:0,l0:10),...)` has commas inside
  `r(..)`/`n(..)` and a naive `split(",")` would put field 8 in the wrong place -- which is
  exactly the failure a declared binding would have hidden."""
  out, cur, depth, i = [], [], 0, 0
  while i < len(s):
    c = s[i]
    if c in "([":
      depth += 1
    elif c in ")]":
      depth -= 1
    if c == "," and depth == 0:
      out.append("".join(cur))
      cur = []
    else:
      cur.append(c)
    i += 1
  out.append("".join(cur))
  return out


def row_ops(lines: list[str]) -> dict[str, int]:
  """The `op` column's census over an emitted stream, COUNTED and not declared.

  Field 1 of the seven length-prefixed fields is the op, so this is the same parse
  `unchunks` does and no pattern is involved. It exists because a refusal has to be able to
  SAY what it cannot compare: the `# rows py=.. bend=.. CALL nodes py=.. bend=..` line, whose
  numbers are counted from the two row sets and not asserted, because a hard-written `4`
  would be a claim that rots with the port. It was `loop` that used to need it (25 of 52
  nodes, 1 of 4 `CALL`s) and does not any more -- `loop`'s fixture is all 52 since
  2026-10-18 -- so the line now has no member of the corpus behind it, which is a fact about
  the CORPUS and not about the guard.
  """
  out: dict[str, int] = {}
  for ln in lines:
    if ln.startswith("#"):
      continue
    try:
      op = unchunks(ln)[1]
    except (ValueError, IndexError):
      continue
    out[op] = out.get(op, 0) + 1
  return out


def devnames(lines: list[str]) -> set[str]:
  """The device names the stream actually carries, read off `ParamArg`'s EIGHTH field
  (ops.py:33, the declaration order this file emits). Only `P(..)` args have one, so a
  `s`-atom elsewhere is never mistaken for a device. Used as a PRECONDITION, not as the
  comparison -- the differ compares the device as part of `arg` either way."""
  out = set()
  for ln in lines:
    arg = unchunks(ln)[6]
    if arg.startswith("P("):
      out.add(split_top(arg[2:-1])[7])
  return out


# ============================================================================
# THE LEDGER. Every construct the normal form emits that is NOT a full structural
# comparison, with the reason and the count on BOTH sides, PRINTED ON EVERY REPORT.
#
# WHY IT EXISTS. A residual that is INVISIBLE is worse than one that is red, because an
# absent disagreement reads as an agreement. Each entry below was a thing the differ
# could not see, and the report said nothing -- so a graph full of them scored the same
# as a clean one. A fixed list with a `0/0` count is a LEDGER rather than a variable
# list: a construct that is PRESENT and lossy is a printed fact, and a construct that is
# ABSENT is a printed `0`, which is the one thing here that cannot be mistaken for
# "not started".
#
# Every entry was MEASURED; the measurement is named in the reason and the probe is under
# `runs/graphcmp/probe/`. Nothing in this table is an assertion about a docstring.
#
# The second element is the FIELD INDEX(ES) each marker can appear in, because a marker
# that lives in `shape` is not in `arg` and scanning the wrong one is a silent zero. It is
# a TUPLE because MEASURED 2026-10-04: the port's "the fold produced nothing for this node"
# is a fact about the WHOLE `Derived` record, so it lands in `dtype` and `shape` at once
# (`graphcmp.bend`'s `dt_str` and `shape_str` both answer `?` for their `None` arm), and a
# single-index row would have counted one of the two -- which is precisely the "a ledger
# that misses its own row is worse than no ledger" defect that `--plant opt` already
# caught once for `E`.
WIRE = ("id", "op", "dtype", "shape", "depth", "arg", "src")
LEDGER = (
  ("z", (5,), "a realized BUFFER: device-object PRESENCE only",
   "Buffer has no `slot` (measured) and the port's is a P6 allocator slot; size/dtype/"
   "device/offset are already ParamArg fields 2/3/8 and ARE compared"),
  ("y", (5,), "a bytes arg: CONTENT compared; the residual is the bytes CONST",
   "MEASURED 2026-10-04: `ABlob{bs}` (ops.bend:1062) holds the BYTES and `eq_arg.ABlob` "
   "(:1801) compares them, so the column is the full byte list; this row used to say "
   "LENGTH only. NOT comparable: a bytes CONST -- upstream's `PyConst` includes `bytes` "
   "(ops.py:122), the port's `Const` is CBool|CInt|CFloat|CInvalid (ops.bend:808-811), "
   "and graphcmp.bend's `konst` has no bytes arm at all"),
  ("u", (5,), "a UOp nested in an arg: identity NOT compared",
   "measured: PYLITERAL's nested UOp is in neither `src` nor `toposort`, so it has no "
   "arena index here; the port's ATuple also spells PERMUTE's literal ints"),
  ("q", (5,), "an applied option the port cannot resolve: COUNT only",
   "ops.bend:978 types applied_opts/opts_to_apply as List<U32>; upstream's elements are "
   "`Opt` dataclasses and no port file writes a non-empty list"),
  ("m", (5,), "a field the PORT's own record does not have: COUNT only",
   "the re-vendor reshaped upstream's `CallInfo` to {grad_fxn, precompile, "
   "precompile_backward, inline, hcq} (ops.py:1387-1395) while the port's is still {name, "
   "precompile, precompile_backward, dtype}, so the port's `cI(` slots 1/4/5 are `m` -- "
   "a field it cannot carry is a DISAGREE on that row, and this count is how many"),
  ("X!", (5,), "an AxisType member with no counterpart at this tree",
   "measured at 3138973dc: `list(AxisType)` is DEVICE..PLACEHOLDER (8). The port keeps "
   "AXIS_REDUCE and AXIS_UNROLL, DELETED upstream by 78d482262, for six committed files"),
  ("BAD", (5,), "the port's arena bottom: not a node",
   "ops.bend:1154 -- a read of an index that was never interned"),
  ("?", (2, 3), "the port's fold produced no Derived for this node, in BOTH columns",
   "PORT-ONLY, no upstream counterpart: `UOp.shape` always raises or returns a tuple "
   "(ops.py:455) and `dtype_from_uop` (ops.py:123-190) is TOTAL over Ops, so upstream has "
   "no third state in either column and `?` cannot be produced by the py side. FIRST LIVE "
   "on `--graph sym`: fold.bend's `marg.of` answered None for a STACK element that is not a "
   "CONST (the `ssimplify` wall), which unsettled the RESHAPE's whole `Derived` and so took "
   "`dtype` with it. CLOSED 2026-10-04 and `selfcheck` keeps `sym` as a REGRESSION ROW on that "
   "closure. **CLOSED AGAIN 2026-10-18 BY `f251d80d`, ON THE SAME GRAPH AND A DIFFERENT "
    "CAUSE**: `loop`'s bend fixture had been rebuilt to all 52 of CPython's nodes (it carried "
    "25) and the node is `AFTER(NOOP, u64)` (py's i32), so `thru0` (fold.bend:906, dispatched "
    "from fold.bend:2580) asks `dt_of` (fold.bend:713) for upstream's `(void, None)` -- "
    "ops.py:338's `self.src[0]._shape if len(self.src) >= 1 else None`, read off a NOOP -- and "
    "`dt_of`'s `None` arm returned the PORT-ONLY outer `None` instead of `(dt, None)`. That is "
    "what `?` IS, and BOTH `?=0` rows are therefore REGRESSION ROWS. **AND NEITHER IS "
    "VACUOUS**: `gates/questionmark-plant-gate.py` reverts that ONE line in a COPY of the port "
    "and measures `?=32` over 16 nodes again, against `?=0` on the unmutated copy of the same "
    "tree, 52 rows on both. All four `fold.bend` line numbers here are MEASURED; both this "
    "entry cited before (`fold.bend:2564`, `fold.bend:699`) were WRONG."),
  ("E", (5,), "an enum member outside {Ops, AxisType, AddrSpace}: NAME only",
   "`OptOps` (codegen/opt/__init__.py:6). Before the enum arm this CRASHED: the generic "
   "`vars()` fallback followed `__objclass__` into the enum CLASS, walked its 17 "
   "attributes, and died on a descriptor -- so a SINK with a non-empty applied_opts could "
   "not be emitted at all"),
)


def at_value(arg: str, marker: str) -> int:
  """How many times `marker` sits where a VALUE starts -- offset 0, or right after one of
  `( , : =`. `value_starts` below is the same scan with the extra rule that a NAME follows
  the letter; these atoms are a letter (or a two-character marker) and nothing else, so
  that rule would count zero. It is what keeps a marker inside a string payload
  (`sNULL`, `s<name>`) from being counted.

  `=` IS a value-start delimiter, and leaving it out was MEASURED to cost a count: the
  dataclass arm renders `name=value`, so `Opt(op=EOptOps.TC, ...)` puts every enum atom
  after an `=` and `--plant opt` reported `RESIDUALS IN THIS RUN: none` while the row it
  printed plainly contained `EOptOps.TC`. A ledger that misses its own row is worse than no
  ledger, which is the whole reason it exists."""
  n, i = 0, 0
  while True:
    i = arg.find(marker, i)
    if i < 0:
      return n
    if i == 0 or arg[i - 1] in "(,:=":
      n += 1
      i += len(marker)
    else:
      i += 1


def ledger(lines: list[str]) -> dict[str, int]:
  """`{marker: occurrences}` over each field a marker can appear in. The other fields are
  plain op/dtype/shape/depth/tag/src texts with nothing this file renders lossily in them,
  and scanning them would be scanning for nothing."""
  out = {m: 0 for m, _, _, _ in LEDGER}
  for ln in lines:
    f = unchunks(ln)
    for m, fis, _, _ in LEDGER:
      out[m] += sum(at_value(f[fi], m) for fi in fis)
  return out


def ledger_lines(py: dict[str, int], bd: dict[str, int]) -> list[str]:
  out = ["# LEDGER -- constructs this normal form does NOT compare in full. A `0/0` is a "
         "fact, not an absence:"]
  for m, fis, what, why in LEDGER:
    where = "/".join(WIRE[fi] for fi in fis)
    out.append(f"#   {m:<3} {where:<11} py={py[m]:<4} bend={bd[m]:<4} {what}")
    out.append(f"#       {why}")
  # THE ONE FIELD WITH NO MARKER, because neither side can write one.
  # `KernelInfo.estimates: Estimates|None` (ops.py:1346) exists upstream AND the port
  # CARRIES IT (MEASURED 2026-10-30: `ops.bend`'s `KernelInfo` is upstream's six
  # fields), and both sides' value is None for every kernel the port can build --
  # upstream's because upstream does not write it either, and the port's because
  # `do_estimates` is a WALL. So it is not a countable construct -- a count would be 0 by
  # construction, which is a claim -- it is a field BOTH sides carry that the FORM
  # leaves out, and it is named here so that "not compared" is a printed sentence
  # rather than a silence.
  out.append("#   -   arg   py=n/a  bend=n/a  KernelInfo.estimates: BOTH SIDES CARRY IT AND "
             "THE FORM LEAVES IT OUT (the port's record is upstream's six fields since "
             "2026-10-30); the value is None on both sides for every kernel the port can "
             "build, so the count would be 0 BY CONSTRUCTION and is not printed as one")
  # `ProgramInfo.target` -- the SEVENTH field of the record the `pI(` form renders, and
  # THE ONE THE `pI(` FORM DOES NOT CARRY. **BOTH SIDES HOLD IT** (the port's record has
  # `target: H.Target`, upstream's has `target: Target`), so this row is NOT the
  # `estimates` case above -- it is a field both sides carry that the FORM leaves out,
  # and the reason is a MEASUREMENT, not a preference:
  #
  #   * the ORACLE CAN render it. MEASURED: `_carg(Target("CPU", "", "arm64,native"))` is
  #     `Target(device=sCPUrenderer=sarch=sarm64,nativeinterface=sindices=s)` -- the
  #     generic dataclass arm, field by field, with UPSTREAM's field names (`interface`,
  #     where the port's record spells it `iface`).
  #   * the VALUE IS THE RENDERER'S, AND ITS `arch` IS THE MACHINE'S. MEASURED:
  #     `Device["CPU"].renderer.target` is `Target(device='CPU', renderer='', arch=
  #     'arm64,native', interface='', indices='')` on this machine, and
  #     `ClangCompiler(target.arch.split(","))` (renderer/cstyle.py:322) COMPILES FOR IT.
  #     So a `pI(` row carrying the target would be a MACHINE-SPECIFIC canonical form, and
  #     the PORT's side would have to hard-code this machine's arch in a fixture -- the
  #     corpus would then report a port bug on every other machine, for a reason that is
  #     the machine and not the port. **THE `pI(` FORM IS A PROPERTY OF THE GRAPH; THE
  #     TARGET IS A PROPERTY OF THE DEVICE.**
  #   * the alternative -- BOTH sides carrying their own DEFAULT (`ProgramInfo.from_sink`
  #     with no target gives upstream's `Target()`, and `H.Target.of()` gives the port's)
  #     -- would put a CONSTANT on both sides of the row, and a row that cannot go red is
  #     a LABEL and not a comparison. That is the same defect `differ.py`'s own plant 3
  #     names ("if it does not go red, the row is a label").
  #
  # SO: the seventh field is NOT COMPARED, and this sentence is where that is said. It is
  # printed on EVERY report, so "not compared" is a printed fact and never a silence.
  out.append("#   -   arg   py=n/a  bend=n/a  ProgramInfo.target: BOTH SIDES HOLD IT AND THE "
             "`pI(` FORM DOES NOT CARRY IT -- the value is the RENDERER's and its `arch` is "
             "the MACHINE's (measured: Device['CPU'].renderer.target has arch='arm64,native' "
             "and ClangCompiler(target.arch.split(',')) compiles for it), so carrying it would "
             "make the canonical form machine-specific and the port's fixture would have to "
             "hard-code this machine's arch")
  # AND THE MIRROR: a field THIS SIDE carries and UPSTREAM DOES NOT, so the form -- which is
  # upstream's five fields -- has nowhere to put it. The port's `CallInfo` still carries
  # `name` and `dtype`; upstream's carries neither, because a callee's name is its BODY's
  # `KernelInfo.name` (compared on that node) and a CALL's dtype is read off `src[0]`
  # (ops.py:130). Both remain real port fields -- `fold.bend:1160` reads the dtype off the
  # arg, which is LIMITS.md 2's named divergence -- and neither is compared here, which is
  # the sentence that says so.
  out.append("#   -   arg   py=n/a  bend=n/a  CallInfo.name/.dtype: THE PORT CARRIES BOTH AND "
             "UPSTREAM CARRIES NEITHER, so the form has no slot for them -- the callee's name "
             "is its body's KernelInfo.name (a row of its own) and a CALL's dtype is read off "
             "src[0] upstream (ops.py:130) against ops.bend's arg (LIMITS.md 2)")
  return out


def residual_lines(py: dict[str, int], bd: dict[str, int]) -> list[str]:
  """The subset that is PRESENT on either side, so a reader does not have to scan the
  ledger's `0`s to find the live losses. Anything non-zero here is a known blind spot
  this run's agreement does NOT cover."""
  live = [(m, what) for m, _, what, _ in LEDGER if py[m] or bd[m]]
  if not live:
    return ["# RESIDUALS IN THIS RUN: none -- every ledger entry is 0 on both sides."]
  return ["# RESIDUALS IN THIS RUN: " + ", ".join(f"{m}={py[m]}/{bd[m]} ({what})"
                                                   for m, what in live) +
          " -- agreement below does NOT cover these."]


def build(lines: list[str], side: str) -> tuple[dict[str, Node], dict[str, Node],
                                                dict[str, Node]]:
  """(nodes by id, nodes by core, nodes by commutative-canonical core). The core is
  computed from the CHILDREN's cores, so the walk is a topological one; `order` is derived
  here rather than trusted from the emitter, and a cycle is a loud failure instead of a
  recursion."""
  recs = {}
  for ln in lines:
    f = unchunks(ln)
    if len(f) != 7:
      raise SystemExit(f"{side}: expected 7 chunks, got {len(f)}: {ln[:90]!r}")
    recs[f[0][1:]] = f
  kids = {nid: [x[1:] for x in f[6][2:-1].split(",") if x] for nid, f in recs.items()}
  for nid, cs in kids.items():
    for c in cs:
      if c not in recs:
        raise SystemExit(f"{side}: node {nid} names an unknown child {c}")
  node, bycore, byequiv, done, order, path = {}, {}, {}, set(), [], set()

  def go(nid):
    if nid in done:
      return
    if nid in path:
      raise SystemExit(f"{side}: CYCLE at node {nid}")
    path.add(nid)
    for c in kids[nid]:
      go(c)
    path.discard(nid)
    done.add(nid)
    order.append(nid)
    f = recs[nid]
    n = Node(nid, f)
    n.side = side
    n.src = kids[nid]           # CHILD INDICES, not the printed tuple -- R8 is a list
    node[nid] = n
    for c in kids[nid]:
      n.cores[c] = node[c].core
      n.ecores[c] = node[c].key(True)
      n.kidop[c] = node[c].op
    n.core = hashlib.sha256((f"{n.op}\x00{n.depth}\x00{n.arg}\x00"
                             + "|".join(n.cores[c] for c in kids[nid])).encode()).hexdigest()
    bycore.setdefault(n.core, []).append(n)
    byequiv.setdefault(n.key(True), []).append(n)

  for nid in recs:
    go(nid)
  return node, bycore, byequiv


FIELDS = ("dtype", "shape", "depth", "arg", "src")


def mismatches(a: Node, b: Node, equiv: bool = False) -> list[str]:
  """NAMES the fields that differ, never a count. `src` is compared as the ordered list of
  the two sides' CORE keys, so a swap reads as an `src` difference on the PARENT and as
  nothing at all on the children -- the property `--plant srcswap` exists to show. Under
  `equiv` a commutative parent's `src` is compared SORTED, which is the whole difference
  between "identical" and "equivalent" and is why both modes are runnable."""
  out = []
  for f in FIELDS:
    if f == "src":
      # `equiv` compares the children's CANONICAL keys, sorted for a commutative parent.
      # Both halves are needed: canonical-without-sorting still makes a commutative
      # parent disagree, and sorted-without-canonical still lets a NON-commutative parent
      # of a commutative child disagree.
      cm = (lambda n: [n.ecores[c] for c in n.src]) if equiv else (lambda n: [n.cores[c] for c in n.src])
      ka, kb = cm(a), cm(b)
      if equiv and a.op in COMM:
        ka, kb = sorted(ka), sorted(kb)
      if ka != kb:
        out.append(f"src  py={[x[:8] for x in ka]} bend={[x[:8] for x in kb]}")
    elif getattr(a, f) != getattr(b, f):
      out.append(f"{f:<5} py={getattr(a, f)} bend={getattr(b, f)}")
  return out


def ops_census(nodes: dict[str, "Node"]) -> dict[str, int]:
  """`{op: number of nodes carrying it}`. A NODE count and not a graph count, because a
  graph that mentions an op once and a graph that builds it 300 times are different
  coverage -- `Tensor.matmul` is one MUL, a tiled kernel is thousands, and `AGREE` on one
  is not the claim `AGREE` on thousands would be."""
  out: dict[str, int] = {}
  for n in nodes.values():
    out[n.op] = out.get(n.op, 0) + 1
  return out


def symdims(nodes: dict[str, "Node"]) -> list["Node"]:
  """The nodes whose `shape` column carries a SYMBOLIC dim. `cshape` emits `U` for a dim
  that is a UOp (ops.py:1925, `sint = int|UOp`) and `l<hi>:<lo>` for an int, and a shape is
  `(` comma-separated dims `)` or one of the three non-tuple spellings -- so `U` at a
  DIM position is unambiguous and needs no marker.

  WHY IT IS COUNTED ON EVERY REPORT, and the measured reason it was not before: the limits
  file's symbolic-dim entry said "MEASURED: 0 of the 63 nodes across 9 graphs has a
  symbolic dim, so this is an untested hole and not a measured one" -- and that sentence
  was TRUE and would have gone stale the moment a graph changed, because nothing on any
  report recomputed it. A coverage claim that lives in prose rots; the same claim printed
  beside the verdict is asserted by the run that says it. `--graph sym` is the graph that
  makes it non-zero (2 of 12 on the py side)."""
  out = []
  for n in nodes.values():
    if n.shape.startswith("(") and "U" in split_top(n.shape[1:-1]):
      out.append(n)
  return out


def multiparent(nodes: dict[str, "Node"]) -> list[str]:
  """`op#id Ne/Np` for every node reached by MORE THAN ONE parent node. Two counts and the
  difference between them is the property, so the string carries both: N is IN-EDGES, and a
  node whose own src repeats the same index twice inflates it -- `--graph group`'s RESHAPE#5
  is 4 edges over 2 parents, because `sh + sh` and `sh * sh` each name `sh` twice.

  WHY IT IS COUNTED ON EVERY REPORT, and the claim this census immediately FALSIFIED. Both
  `g_group`'s docstring and this file's header asserted, before the census existed, that "no
  node in the corpus had more than one parent". MEASURED, per graph: `matmul` 4
  (`CONST#2 2e/2p`, `CONST#3 4e/4p`, `CONST#6 2e/2p`, `CONST#10 2e/2p`), `binblob` the same
  4 because it hangs the BINARY off the matmul, `sym` 2, `commute` 3, `group` 1, and
  `reduce`/`buffer`/`sink`/`range`/`rangeflat`/`cast`/`special`/`indexed` ZERO. So the
  corpus before this round was NOT parent-free: it had 4 shared nodes in one graph and they
  were ALL shape `CONST`s, whose core is a leaf.

  What the round actually added is narrower, and that is what the docstrings now say: a
  shared node with a real SUBTREE under it (`group`'s RESHAPE, `commute`'s two RESHAPEs at
  6 parents each) and a REPEATED CHILD INDEX (`src=n(i5,i5)`), neither of which any earlier
  graph had. A prose claim that a measurement contradicts is a defect, and printing the
  count on every report is what makes the next one impossible to leave standing."""
  by_id = {n.nid: n for n in nodes.values()}
  parents: dict[str, set[str]] = collections.defaultdict(set)
  edges: collections.Counter = collections.Counter()
  for n in nodes.values():
    for c in n.src:
      parents[c].add(n.nid)
      edges[c] += 1
  return [f"{by_id[c].op}#{c} {edges[c]}e/{len(parents[c])}p" for c in sorted(parents)
          if len(parents[c]) > 1]


def census_lines(pn: dict[str, "Node"], bn: dict[str, "Node"], lname: str, rname: str) -> list[str]:
  """THE COVERAGE DENOMINATOR, on every report, for both sides. `len(list(Ops))` is
  MEASURED by CPython at run time and not written down here, so the denominator cannot rot
  the way the 77 in the limits file can."""
  pc, bc = ops_census(pn), ops_census(bn)
  ps, bs = symdims(pn), symdims(bn)
  pmp, bmp = multiparent(pn), multiparent(bn)
  tree = "none -- this side is a TREE"
  return [f"# OPS REACHED: {lname}={len(pc)} {rname}={len(bc)} of {len(list(Ops))} upstream ops "
          f"(MEASURED `len(list(Ops))`). A disagreement count is not a coverage statement, "
          f"so the per-op NODE counts follow:",
          "#   " + "  ".join(f"{op} {pc.get(op, 0)}/{bc.get(op, 0)}"
                             for op in sorted(set(pc) | set(bc))),
          f"# SYMBOLIC DIMS: {lname}={len(ps)}/{len(pn)} {rname}={len(bs)}/{len(bn)} nodes "
          f"carry a `U` dim; ids {lname}={[n.nid for n in ps]} {rname}={[n.nid for n in bs]}",
          f"# MULTI-PARENT NODES (op#id in-edges/parents): {lname}="
          f"{', '.join(pmp) if pmp else tree}   {rname}="
          f"{', '.join(bmp) if bmp else tree}"]


def report(py: list[str], bd: list[str], plant: str | None,
           lname: str = "py", rname: str = "bend", equiv: bool = False) -> tuple[int, str]:
  """`lname`/`rname` label the two sides in every line they appear in. They are PARAMETERS,
  not the literals "py"/"bend", because MEASURED: hardcoding them made `cross` and `control`
  -- which deliberately compare a side against ITSELF and one graph against another -- print
  "ONLY ON THE PYTHON SIDE" for nodes that are only on the BEND side. A wrong label in a
  report is not cosmetic here: `cross` is the check that decides whether the differ can see
  a difference at all, and a reader who is told the wrong side sent a node stops trusting
  the rest of the block. Defaulted to the two real sides so every existing call is unchanged.

  `equiv=True` pairs on the COMMUTATIVE-CANONICAL core and compares a commutative parent's
  `src` sorted. See `Node.key`. It is a mode and not a second differ, so there is one
  implementation of "compare two graphs" and the mode is the only thing that varies.
  """
  pnodes_all, pcore, pequiv = build(py, lname)
  bnodes_all, bcore, bequiv = build(bd, rname)
  pcore, bcore = (pequiv, bequiv) if equiv else (pcore, bcore)
  pnodes = {n.nid: n for ns in pcore.values() for n in ns}
  bnodes = {n.nid: n for ns in bcore.values() for n in ns}

  shared = sorted(set(pcore) & set(bcore))
  only_p = [n for k in sorted(set(pcore) - set(bcore)) for n in pcore[k]]
  only_b = [n for k in sorted(set(bcore) - set(pcore)) for n in bcore[k]]

  hard, soft = [], []
  for k in shared:
    for a, b in zip(pcore[k], bcore[k]):
      for d in mismatches(a, b, equiv):
        hard.append(f"MISMATCH {a.op:<9} {lname}#{a.nid} vs {rname}#{b.nid}  {d}")
  # MEASURED, and it is a limit worth naming: `zip` PAIRS IN ORDER and TRUNCATES, so two
  # sides with the same set of cores and a different MULTIPLICITY would lose the extra
  # copies silently. No graph built here reaches it -- a core is a hash of the node's whole
  # subtree, and two identical subtrees are the same arena node on the port by
  # construction -- but it is a place where "no disagreement" would be a truncation rather
  # than an agreement, so it is counted and printed rather than left to be discovered.
  trunc = sum(min(len(pcore[k]), len(bcore[k])) for k in shared) - len(shared)

  # RUNG 2, ONE-TO-ONE. Pairing every leftover with every other leftover that shares a
  # `loose` key produces a cartesian product: all five RESHAPEs of this graph share one
  # `loose` key (arg `N`, src ops `RESHAPE,RESHAPE`) and were paired with each other, which
  # is a report full of crosswise nonsense. So each leftover takes its BEST candidate --
  # most agreeing fields -- and a candidate that is not a UNIQUE argmax is not taken at
  # all, and both nodes fall through to rung 3 and are printed in full.
  taken_b = set()
  pairs = []
  for a in only_p:
    cands = [b for b in only_b if b.loose == a.loose and id(b) not in taken_b]
    if not cands:
      continue
    scored = sorted(((len(mismatches(a, b, equiv)), b) for b in cands),
                    key=lambda p: (p[0], p[1].nid))
    if len(scored) > 1 and scored[0][0] == scored[1][0]:
      continue                              # ambiguous: no mutual best, so no claim
    pairs.append((a, scored[0][1]))
    taken_b.add(id(scored[0][1]))
  for a, b in pairs:
    soft.append(f"MISMATCH {a.op:<9} py#{a.nid} vs {b.side}#{b.nid}  (no shared core; paired "
                f"one-to-one on the dtype- and depth-erased arg)")
    soft += ["    " + d for d in mismatches(a, b, equiv)]
  only_p = [n for n in only_p if not any(n is a for a, _ in pairs)]
  only_b = [n for n in only_b if id(n) not in taken_b]

  # RUNG 3.5 -- SAME OP, UNPAIRED, DIFFED FIELD BY FIELD. It exists because of a MEASURED
  # failure of this file's own report: the two RANGE graphs (`--graph range` and
  # `--graph rangeflat`) differ in `depth` AND in the axis-id list, so rung 2 cannot pair
  # them -- correctly, their `arg`s really are different -- and rung 3 printed them as two
  # separate "ONLY ON THE ... SIDE" blocks. A reader then had to diff two lists BY EYE to
  # learn that the one difference was `depth`, which is precisely the reading this file
  # exists to replace. So the leftovers are cross-referenced where the pairing is
  # UNAMBIGUOUS (one node of that op on each side) and the fields are named. Nothing is
  # summarised away: both nodes are still printed in full by rung 3 below.
  cross = []
  for a in list(only_p):
    cands = [b for b in only_b if b.op == a.op]
    if len(cands) != 1:
      continue
    b = cands[0]
    ds = mismatches(a, b, equiv)
    if ds:
      cross.append(f"#   {a.op} {lname}#{a.nid} vs {rname}#{b.nid}  (same op, unpaired)")
      cross += ["#     " + d for d in ds]

  o = [f"# {lname} rows={len(pnodes_all)}  {rname} rows={len(bnodes_all)}  "
       f"plant={plant or 'none'}  mode={'EQUIV' if equiv else 'ORDERED'}",
       f"# devices {lname}={sorted(devnames(py))} {rname}={sorted(devnames(bd))}  "
       f"(both sides emit the NAME: CPython's is `Compiled.device`, the port's is "
       f"`uop/render.bend:363` on the tag)"]
  o += census_lines(pnodes_all, bnodes_all, lname, rname)
  o += residual_lines(ledger(py), ledger(bd))
  o += [f"# SHARED cores={len(shared)}  ONLY-{lname.upper()}={len(only_p)}  "
        f"ONLY-{rname.upper()}={len(only_b)}  "
        f"field-mismatches={len(hard)}  rung2-pairs={sum(1 for x in soft if x.startswith('MIS'))}"
        f"  rung3.5-crossrefs={len(cross) // 2}  zip-truncated={trunc}"]
  o += hard
  if soft:
    o.append("# RUNG 2 -- paired on the dtype- and depth-erased arg, so these ARE the same node:")
    o += soft
  if cross:
    o.append(f"# RUNG 3.5 -- {len(cross) // 2} node(s) present on both sides, same op, "
             f"NOT pairable on the arg, and their differing FIELDS are named here so the "
             f"two rung-3 blocks below do not have to be read against each other by eye:")
    o += cross
  if only_p:
    o.append(f"# ONLY ON THE {lname.upper()} SIDE ({len(only_p)}), IN FULL:")
    o += [n.full(lname) for n in sorted(only_p, key=lambda n: int(n.nid))]
  if only_b:
    o.append(f"# ONLY ON THE {rname.upper()} SIDE ({len(only_b)}), IN FULL:")
    o += [n.full(rname) for n in sorted(only_b, key=lambda n: int(n.nid))]
  o += ledger_lines(ledger(py), ledger(bd))
  # The dead shape arm, MEASURED on this run rather than asserted in a comment. `shape`
  # never returns None upstream (ops.py:455 raises instead), so this must read 0; a
  # non-zero here means the normal form's `N` is live and the two sides disagree about
  # what it means, which is the collision `--graph sink` found.
  o.append(f"# shape-N hits py={SHAPE_NONE_HITS} (expected 0: `UOp.shape` RAISES instead "
           f"of returning None, ops.py:455 -- probed over all 12 no-shape ops)")
  same = not hard and not soft and not only_p and not only_b
  # THE VERDICT CARRIES ITS DENOMINATOR, and that is a rule rather than a nicety.
  # `AGREE` on 2 nodes and `AGREE` on 19 are different claims and printing them the same
  # way is how a thin comparison gets read as a broad one -- six findings today were
  # "compared nothing" reporting as agreement. So the one line states NODES, FIELDS and
  # GRAPHS, and a comparison whose denominator is small says so in the same line the
  # reader is already looking at.
  o.append(f"# DENOMINATOR: graphs=2 (1 {lname} + 1 {rname})  "
           f"nodes={len(pnodes_all)}/{len(bnodes_all)}  "
           f"fields={len(FIELDS)}  field-records={len(pnodes_all) * len(FIELDS)}  "
           f"shared-cores={len(shared)}  commutative-ops={len(COMM)}  "
           f"ops-reached={len(ops_census(pnodes_all))}/{len(ops_census(bnodes_all))} of "
           f"{len(list(Ops))}  symbolic-dims={len(symdims(pnodes_all))}/"
           f"{len(symdims(bnodes_all))}  multi-parent-nodes={len(multiparent(pnodes_all))}/"
           f"{len(multiparent(bnodes_all))}")
  o.append(f"# VERDICT: {'AGREE' if same else 'DISAGREE'}")
  return (0 if same else 1), "\n".join(o)


# ---------------------------------------------------------------------------
def py_sym_rows() -> list[str]:
  return emit_py("sym", None)


def py_bw_rows() -> list[str]:
  return emit_py("bw", None)


def bend_sym_rows(dev: str) -> list[str]:
  return emit_bend(dev, "sym")[0]


def bend_loop_rows(dev: str) -> list[str]:
  return emit_bend(dev, "loop")[0]


def bend_bw_rows(dev: str) -> list[str]:
  return emit_bend(dev, "bw")[0]


def selfcheck(dev: str = "CPU") -> int:
  """The atom table and the chunk reader, ASSERTED rather than assumed."""
  bad = []
  if len(set(ATOMS.values())) != len(ATOMS):
    bad.append(f"atom letters collide: {ATOMS}")
  for s in ["", "a", "a b", "PTX tensor_cores sm_75", "x:y", "n(i1,i2)", "name = [value]"]:
    try:
      got = unchunks(chunk(s))
    except ValueError as e:
      got = f"raised {e}"
    if got != [s]:
      bad.append(f"chunk round-trip failed for {s!r}: {got!r}")
  if chunk("PTX tensor_cores sm_75").split(":", 1)[0] != "22":
    bad.append("the count is not a byte count")
  # A CHUNK THAT CONTAINS A SPACE, which the reader used to refuse. MEASURED: the first
  # DEBUG row is `arg=smem|memory reduced from 0.01 MB -> 0.01 MB, 5 -> 2 bufs` and the
  # old reader raised `chunks not space-separated`, so the DEBUG lane reported "0 trace
  # rows" -- a reader that returned fewer rows than the emitter wrote, as a COUNT.
  if unchunks(chunk("memory reduced from 0.01 MB")) != ["memory reduced from 0.01 MB"]:
    bad.append("a chunk containing spaces does not survive the reader")
  if unchunks(chunk("a b") + " " + chunk("c")) != ["a b", "c"]:
    bad.append("two chunks, the first containing spaces, do not round-trip")
  if unchunks(chunk("a") + " " + chunk("PTX tensor_cores sm_75")) != ["a", "PTX tensor_cores sm_75"]:
    bad.append("a row name with spaces does not survive as the second chunk")
  for s in ["é", "\u00ff"]:
    try:
      chunk(s)
      bad.append(f"non-ASCII accepted: {s!r}")
    except ValueError:
      pass
  # THE LEDGER MARKERS MUST BE FINDABLE AND MUST NOT COLLIDE WITH THE OTHER SPELLINGS.
  # `unrealized` used to be the absent-buffer spelling; it CONTAINS `realized` as a
  # substring and STARTS WITH the ledger's `u`, so at a value position -- exactly where
  # it sat -- a scan counted the absent case as a present one AND counted a nested UOp
  # that was not there. Both were MEASURED by writing the scan that way first. The
  # absence is now `N`, uniform with the other six `Maybe` fields of the same record.
  for m, fis, _, _ in LEDGER:
    if m not in ATOMS.values() and m not in ("X!", "BAD", "?"):
      bad.append(f"ledger marker {m!r} is neither an atom letter nor a declared literal")
    if m in ATOMS["none"] and m != ATOMS["none"]:
      bad.append(f"ledger marker {m!r} collides with the absence atom")
    if not fis or not all(0 <= fi < len(WIRE) for fi in fis):
      bad.append(f"ledger marker {m!r} names fields {fis}, outside the {len(WIRE)} fields")
  # THE `?` LEDGER ROW MUST BE COUNTED IN BOTH COLUMNS IT LANDS IN. It is one port-only
  # fact -- the fold produced no `Derived` -- so it takes `dtype` and `shape` together, and a
  # single-index row would have counted half of what a `?` node emits. A one-column row is
  # what this used to assert, and the assertion is now on `loop` rather than on `sym`.
  #
  # **IT MOVED BECAUSE THE LIMIT IT NAMED WAS RESOLVED BY ANOTHER UNIT, and that is the
  # point worth recording.** `sym` used to answer `?=6` (three unsettled nodes x two columns)
  # because `uop/fold.bend`'s `marg.of` hit the `ssimplify` wall for a STACK element that is
  # not a CONST. MEASURED 2026-10-04 late in the day: `sym` now answers `?=0` and
  # `VERDICT: AGREE` at 12 of 12 nodes -- the wall is CLOSED, `fold.bend`'s `sym_dim.pa`
  # (`fold.bend:1273`, the `AParam` arm of `sym_dim.of` at `fold.bend:1308`) landed, and a symbolic dim is
  # mintable in Bend. **An assertion that pins a RESOLVED limit is worse than no assertion,
  # because it makes the resolution look like a regression**, so the `?=6` row is replaced by
  # two rows that are each still true for a named reason:
  #   * `sym` must answer `?=0` -- a REGRESSION ROW on the closure, and its failure text says
  #     the wall is back rather than saying "expected 6, got 0";
  #   * `loop` must answer `?=0` -- **A REGRESSION ROW, NOT A DELETION, AND NOT BY TASTE: IT
  #     PINNED `?=32` UNTIL `f251d80d` GAVE `dt_of` ITS `(dt, None)` ARM.** It read `?=32`
  #     because `dt_of`'s `None` arm returned the OUTER `None` -- the port-only "the fold
  #     produced no `Derived`", which `Kahn.ans.of` turns into a MISSING TABLE ENTRY -- and
  #     so could not spell upstream's `(void, None)` for a node whose `src[0]` is a bare NOOP
  #     (`ops.py:338`'s `self.src[0]._shape if len(self.src) >= 1 else None` over
  #     `ops.py:377`'s `return self.src[0]._shape`). `loop` was the only graph in the corpus
  #     carrying one, which is why it was the only one that read `?`.
  #     **A ROW THAT NOW AGREES SHOULD NOT BE PINNED AT ALL, BUT AN ABSENCE MUST BE, AND
  #     ABSENCES ARE THE THING THIS TREE KEEPS GETTING WRONG:** the outer `None` is
  #     PORT-ONLY, and reading it as `?` moves no node count, so it can come back without
  #     anything else in the run going red.
  #     **AND IT IS A ROW THAT CAN FIRE -- MEASURED, NOT ASSUMED, WHICH A `?=0` ROW NORMALLY
  #     IS NOT.** `gates/questionmark-plant-gate.py` reverts that ONE line in a COPY of the
  #     port and re-emits `loop`: `?=32` over 16 nodes planted, `?=0` on the UNMUTATED copy of
  #     the same tree, 52 rows on both. The plant is the EXACT INVERSE of `f251d80d`, so 32
  #     is known to be CAUSED by that arm rather than merely observed beside it.
  #     **THE PLANT IS NOT IN `PLANTS` AND CANNOT BE.** `PLANTS` is applied by `emit_py`, and
  #     `bend_loop_rows` calls `emit_bend(dev, "loop")`, which takes NO plant -- every
  #     py-side plant is structurally unable to reach a bend-side measurement. `f251d80d`
  #     recorded `--plant dtype` on `loop` as VACUOUS (0 ALLOCs, byte-identical emission),
  #     which is the same fact seen from inside `PLANTS`. The plant has to be on the PORT.
  #     **AND THE LINE NUMBERS IN THE FAILURE TEXT BELOW ARE MEASURED, NOT TRANSCRIBED; all
  #     three this row used to cite were WRONG** -- `thru0` at "fold.bend:2564" is really
  #     905-906 and is dispatched from 2580, and "`dt_of` at fold.bend:699" is really 713
  #     with its arm on 716. A failure text naming a line that has moved is one that lies.
  # HOISTED, because `emit_bend` is a subprocess and the failure message needed the number
  # too. MEASURED: the first version called it twice and `selfcheck` paid two full probe
  # runs to format one sentence.
  qsym = dict(ledger(bend_sym_rows(dev)))["?"]
  qloop = dict(ledger(bend_loop_rows(dev)))["?"]
  if qsym != 0:
    bad.append(f"the `ssimplify` wall is BACK: `--graph sym` answers ?={qsym} on the bend "
               f"side where the port's `fold.bend` `sym_dim.pa` (`fold.bend:1273`) says the "
               f"symbolic-dim case is closed and `--graph sym` VERDICT is AGREE")
  if qloop != 0:
    bad.append(f"the `?` ledger row counts ?={qloop} on `--graph loop`, not the 0 it "
               f"measured at 2026-10-18 after `f251d80d`. The cause is `dt_of`'s `None` "
               f"arm (fold.bend:716) answering the PORT-ONLY outer `None` instead of "
               f"upstream's `(dt, None)`: `thru0` (fold.bend:906, dispatched for AFTER at "
               f"fold.bend:2580) is `dt_of(src_dt(0), src_shape(0))`, and on "
               f"`AFTER(NOOP, u64)` that `src[0]` has no shape, so the 16 nodes above it read "
               f"`?` where CPython prints `(void, None)`. A count that is not 0 means that "
               f"arm is BACK or was otherwise changed, and it must move by being "
               f"RE-MEASURED and not by being edited.")
  # THE TWO-COLUMN ROW, DIRECTLY. `?` lands in `dtype` (field 2) and `shape` (field 3)
  # together; every live graph that used to carry it is closed, so the count is asserted on a
  # line this check fabricates -- the only way to keep the two-column claim tested.
  qtwo = dict(ledger([" ".join(chunk(x) for x in
                               ("i0", "ops", "?", "?", "i0", "km", "N", "N"))]))["?"]
  if qtwo != 2:
    bad.append(f"the `?` row is not counted in BOTH columns it lands in: a fabricated line "
               f"with `?` in dtype and shape reads ?={qtwo}, not 2")
  # AND THE PY SIDE CANNOT PRODUCE `?` AT ALL, on any graph -- which is the other half of
  # the same row and the reason `?` is PORT-ONLY rather than a third upstream state.
  if dict(ledger(py_sym_rows()))["?"] != 0:
    bad.append("the `?` ledger row counts something on the py side, which cannot produce it")
  # AND `bw` MUST ANSWER `?=0` -- THE NEWEST ROW, AND THE ONE THAT CAUGHT A REAL BUILDER BUG.
  # `--graph bw` is a BACKWARD graph (`(a*b).sum().gradient(a,b)`, MEASURED at 32 nodes) and
  # it is a regression row for the port's fold over a graph with a BROADCAST of a
  # backpropagated seed in it: the gradient seed is `CAST(weakfloat 1.0)` EXPANDed from `()`
  # to `(4,4)` and then to `(3,4,4)`, and everything above that MUL is a reshape/permute/reduce
  # cone over `(4,4,3)`.
  #
  # **AND IT IS NOT A ROW THAT COULD NOT HAVE FIRED.** The first version of `g_bw` wrote the
  # seed's PERMUTE as the identity `[0,1,2]` instead of `[1,2,0]`. That version COMPILED, it
  # emitted 32 rows, and its op census was 11 distinct ops over 32 nodes -- the same
  # denominator as the correct one -- so **every count in this file read it as the same
  # graph**. What caught it was this row: the identity leaves the MUL broadcasting `(4,3)`
  # against `(4,4,3)`, the port's fold does not settle, and `?` came out live on 17 of the 32
  # nodes. A ledger entry that is only ever printed is a claim; one that is asserted, and that
  # is asserted BECAUSE it once fired on a real builder error, is a check.
  qbw = dict(ledger(bend_bw_rows(dev)))["?"]
  if qbw != 0:
    bad.append(f"`--graph bw` answers ?={qbw} on the bend side, not 0. The graph's gradient "
               f"seed is `CAST(weakfloat 1.0)` EXPANDed to `(3,4,4)`, and the node above it "
               f"must be PERMUTED `(1,2,0)` -- MEASURED: the identity `[0,1,2]` compiles, "
               f"emits 32 rows with the same 11-op census, and leaves the fold unsettled on "
               f"17 of 32 nodes because the MUL then cannot broadcast. A node count and an op "
               f"census BOTH read that version as the same graph.")
  if dict(ledger(py_bw_rows()))["?"] != 0:
    bad.append("the `?` ledger row counts something on the py side of `bw`, which cannot "
               "produce it")
  # AND THE FLOAT CONST SPELLING, which is the other thing `bw` is the fixture for. A `?`-free
  # AGREE is not enough on its own: before `f32bits` the two sides' float CONSTs rendered
  # `fConstFloat(1.0)` and `f1` and the graph would have DISAGREED on `arg` -- and if a later
  # edit put the `repr` back, the same row would catch it. MEASURED, both halves, and BOTH
  # sides go through the same named accessor: the first version read `emit_py("bw", None)`
  # directly here while the `?` row two lines up reads `py_bw_rows()`, and a mutation probe
  # that patches the accessor then arms one row and not the other -- MEASURED, arm B1 of
  # `.agents/slop/backward-graph/bw-p3.py` reported `# SELFCHECK: OK` on a patched stream
  # because this half never saw it. One accessor per side, named after the graph, is what
  # makes "patch it and every row that reads it moves" true rather than hoped for.
  DT, ARG = WIRE.index("dtype"), WIRE.index("arg")
  lpy = [unchunks(ln)[ARG] for ln in py_bw_rows() if "weakfloat" in unchunks(ln)[DT]]
  lbd = [unchunks(ln)[ARG] for ln in bend_bw_rows(dev) if "weakfloat" in unchunks(ln)[DT]]
  # `f32bits(1.0)`, MEASURED on both sides: `struct.pack('<f', 1.0)` and `F32.bits(1.0)` are
  # the same U32. Typed here as the pair rather than left implicit, because a row that says
  # "py must equal bend" alone would have passed on BOTH sides being wrong the same way --
  # which is agent-core.md's `nv_query_litter` rule, one mistake copied.
  if lpy != ["f1065353216"]:
    bad.append(f"the py side's float CONST for `bw` is {lpy}, not exactly ['f1065353216'] -- "
               f"that literal is `struct.pack('<f', 1.0)`, and any other spelling means "
               f"`repr` is back in a structural field (MEASURED: `repr(ConstFloat(1.0))` is "
               f"`ConstFloat(1.0)` and `F32.show(1.0)` is `1`, and they disagree with each "
               f"other)")
  if lbd != ["f1065353216"]:
    bad.append(f"the bend side's float CONST for `bw` is {lbd}, not exactly "
               f"['f1065353216'] -- `F32.bits(1.0)` MEASURES to 1065353216, so `F32.show` "
               f"is back in the `konst` arm")
  # ###########################################################################
  # THE `pI(` FORM, AND THE THREE ASSERTIONS THAT SAY IT IS A COMPARISON.
  #
  # MEASURED 2026-10-22: the corpus's 34 graphs produced **ZERO** `pI(` rows -- the form
  # was DEAD in both sides -- and the oracle's own arm read `x.vars`, which does not exist
  # at this pin (`hasattr(ProgramInfo(), "vars")` is **False**), so it would have RAISED
  # the moment a graph reached it. **A FORM THAT NO GRAPH REACHES IS A LABEL**, and a
  # label cannot fail. `--graph prog` is the graph that reaches it.
  #
  # THE THREE ASSERTIONS, and each is a way the form could still be DEAD:
  #   1. the py side EMITS a `pI(` row -- so the form is not dead on this side;
  #   2. the BEND side emits THE SAME BYTES -- so the two forms are ONE form and not two
  #      that happen to look alike;
  #   3. the PLANT CHANGES that row -- so the third component is COMPARED and not merely
  #      PRINTED. **WITHOUT (3), (1) and (2) ARE SATISFIED BY A FORM THAT RENDERS A
  #      CONSTANT**, and a constant is the thing this corpus exists to catch: the graph
  #      would AGREE, the run would be green, and the comparison would be a fiction.
  #
  # **WHY THIS IS HERE AND NOT ONLY IN `checks/differ.py`'s PLANT LIST.** A plant is
  # applied by `emit_py`, and `differ.py` drives the plant artifacts -- so a plant that
  # only `differ.py` runs is a plant whose evidence is a file. **THIS ROW MAKES THE
  # EVIDENCE THE RUN ITSELF**, and `differ.py` pins `selfcheck: "# SELFCHECK: OK"`, so a
  # form that stops being compared makes THE CORPUS RED rather than quiet.
  def prog_args(rows: list[str]) -> list[str]:
    out = []
    for ln in rows:
      try:
        f = unchunks(ln)
      except ValueError:
        continue
      # **SEVEN FIELDS, NOT EIGHT, AND THAT IS THE SAME ROW-FORMAT CHANGE.** The `tag` column was
      # DELETED from the row by `0021a7c33` ("PARITY 119: the corpus measures again"), and `WIRE` above
      # IS THE SEVEN-FIELD LIST (`("id", "op", "dtype", "shape", "depth", "arg", "src")`) AND `row_of`
      # EMITS SEVEN. **AND THIS READER STILL ASKED FOR EIGHT**, so `prog_args` FOUND NO `PROGRAM`
      # ROW AT ALL, and the selfcheck reported "the py side's `--graph prog` emits 0 `pI(` rows, not 1
      # -- the `pI(` form is DEAD on the py side" **WHILE THE FORM WAS RIGHT THERE IN THE OUTPUT**:
      # MEASURED, `runs/graphcmp/D/D2-canon-py-prog.txt` CARRIES
      # `3:i51 7:PROGRAM 4:void 1:R 2:i0 201:pI(...) 6:n(i50)` -- SEVEN FIELDS, WITH THE `pI(` PAYLOAD.
      # **A FORM NO GRAPH REACHES IS A LABEL, AND A READER THAT CANNOT SEE A FORM SAYS IT IS DEAD.**
      if len(f) == 7 and f[1] == "PROGRAM":
        out.append(f[ARG])
    return out
  pclean, pplant = prog_args(emit_py("prog", None)), prog_args(emit_py("prog", "params"))
  pbend = prog_args(emit_bend(dev, "prog")[0])
  if len(pclean) != 1:
    bad.append(f"the py side's `--graph prog` emits {len(pclean)} `pI(` rows, not 1 -- the "
               f"`pI(` form is DEAD on the py side, and a form no graph reaches is a label")
  if len(pbend) != 1:
    bad.append(f"the bend side's `--graph prog` emits {len(pbend)} `pI(` rows, not 1 -- the "
               f"`pI(` form is DEAD on the bend side, and a form no graph reaches is a label")
  if pclean and pbend and pclean != pbend:
    bad.append(f"the two sides' `pI(` forms DIFFER on `--graph prog`: py={pclean[0]!r} "
               f"bend={pbend[0]!r} -- the form must be ONE form")
  if pclean == pplant:
    bad.append("the `params` plant does not change the `pI(` row -- so the third component "
               "of the form is PRINTED and not COMPARED, and the form cannot fail. The plant "
               "drops the LAST param, so a form that carries the params at all MUST move")
  if pclean and "n(P(" not in pclean[0]:
    bad.append(f"the `pI(` row's third component carries no `P(` record: {pclean[0]!r} -- the "
               f"third component is the params' FULL RECORDS, and an empty or constant one is "
               f"the `vars` hole this graph was added to close")
  if at_value(f"N,{ATOMS['bytes']}4,{ATOMS['uop']},{ATOMS['opt']})", "y") != 1:
    bad.append("at_value does not count a bytes atom at a value position")
  if at_value(f"N,{ATOMS['bytes']}4,{ATOMS['uop']},{ATOMS['opt']})", "u") != 1:
    bad.append("at_value does not count exactly one nested-UOp atom")
  if at_value("sAXIS!no", "X!") != 0:
    bad.append("at_value counted a marker inside a string payload")
  if at_value("op=EOptOps.TC", "E") != 1:
    bad.append("at_value misses a dataclass value after '=' (--plant opt counted 0)")
  # `--equiv`'s whole answer depends on this set being non-empty and on `MUL` being in
  # it, because MUL is the op `plant_srcswap` reorders. An EMPTY set would make `--equiv`
  # the identity and print AGREE for the reordered pair -- which is the shape of the
  # failure this file is about, so it is asserted rather than assumed.
  if not COMM:
    bad.append("COMM is empty: `--equiv` would be the identity and AGREE for everything")
  if "MUL" not in COMM:
    bad.append(f"MUL is not in the commutative set {sorted(COMM)}: `--plant srcswap` "
               f"reorders a MUL, so `--equiv` could not answer for it")
  # THE CRASH/ANSWER CONTROL, and it is the control this file's own header trap 4 says it
  # needed and did not have.  Every row below is a stream shape the PINNED compiler can
  # produce, each one cited, and the verdict is decided by READING the row -- no `bend` runs,
  # so this costs nothing on top of the two the rows above already made.  A control that can
  # only be exercised by waiting for a 1-in-20 flake is not a control.
  #
  #   (rc, stdout, stderr)                                       expect  where that shape comes from
  for rc, out, err, want, why in CRASH_CONTROL:
    _, _, got = classify(rc, out, err)
    if got != want:
      bad.append(f"classify({rc}, {out!r}, ...{err[-60:]!r}) is {got}, not {want} -- {why}")
  print("# SELFCHECK: " + ("OK" if not bad else "FAIL"))
  for b in bad:
    print("#   " + b)
  return 0 if not bad else 1


# ============================================================================
# THE COMMANDS. `diff` is the artifact: one command, no arguments beyond the graph name,
# one unambiguous verdict line. Everything else here exists to make that one line
# trustworthy -- `control` shows it is quiet against itself, `cross` and `conf` show it is
# loud against something else, `dbg` runs it across DEBUG levels on a FIXED graph, and
# `selfcheck` asserts the pieces it rests on.
def debug_run(dev: str, level: int, tries: int = TRIES) -> tuple[list[str], list[str]]:
  """ONE bend process at ONE `DEBUG` level, with the 0-row re-run guard `emit_bend` has, and
  through the SAME `classify` -- so the two lanes cannot drift into disagreeing about what a
  crash is, which is exactly what a second hand-written copy of the rule guarantees.

  `DEBUG` GOES IN THE ENVIRONMENT and not in an argument, because that is where the port
  reads it: `H.debug()` is `IO(U32)` over `getenv_int("DEBUG", 0)` (helpers.bend:307-308).
  Threading it as a parameter instead would test a second mechanism -- there is a standing
  rule in this repo that `DEBUG` is a ContextVar and therefore a PARAMETER
  (`schedule/allreduce.bend`'s header, "THE FLAGS ARE PARAMETERS"), and the two readings
  are both legitimate, so the probe reads the ENV and the sites are still reached through
  the port's own `*_dbg*` defs with `d` threaded in. Which of the two is under test is
  stated rather than blurred: this exercises the ENV READ and the seven gates."""
  notes, verdict = [], "BROKE"
  for attempt in range(1, tries + 1):
    e = clean_env(dev)
    e["DEBUG"] = str(level)
    try:
      c = subprocess.run([str(BEND), str(BEND_DBG)], cwd=REPO, capture_output=True, text=True,
                         env=e, timeout=BEND_TIMEOUT)
    except subprocess.TimeoutExpired:
      raise SystemExit(f"emit debug DEBUG={level}: TIMED-OUT after {BEND_TIMEOUT}s on attempt "
                       f"{attempt} -- a FAILURE, not a verdict, and deliberately NOT retried")
    rows, hdr, verdict = classify(c.returncode, c.stdout, c.stderr)
    notes.append(f"DEBUG={level} "
                 + attempt_note(attempt, c.returncode, rows, hdr, verdict, c.stderr))
    if verdict == "ANSWER":
      return rows, notes
    if verdict != "RETRY":
      break
  raise SystemExit("emit debug DEBUG=%s: %s after %d of %d attempt(s) -- a FAILURE, not a verdict:\n  %s"
                   % (level, verdict, len(notes), tries, "\n  ".join(notes)))


def split_debug(rows: list[str]) -> tuple[list[str], list[str]]:
  """(graph rows, trace rows). The `SITE` op is the discriminator, and it is a COLUMN
  rather than a prefix because a prefix would be a second wire format in one file."""
  graph, trace = [], []
  for ln in rows:
    try:
      f = unchunks(ln)
    except ValueError:
      continue                       # a blank separator line, not a row
    (trace if len(f) == 7 and f[1] == "SITE" else graph).append(ln)
  return graph, trace


def cmd_dbg(dev: str, levels: list[int], graph: str) -> int:
  """THE DEBUG-LEVEL COMPARISON, and the reason it is well-posed is the PRECONDITION.

  `DEBUG` CHANGES CONTROL FLOW, so comparing a graph emitted at level 0 against one
  emitted at level 2 would be comparing two different programs and calling the delta a
  defect. So the graph is built ONCE inside the probe (`GC.matmul_of`, imported from
  graphcmp.bend rather than copied) and every run prints that graph's own rows; this
  function DIGESTS them per level and REFUSES to compare if two digests differ. Exit 2 on
  a mismatch, which is a FAILURE and never a verdict -- the same rule as the 0-row guard.

  The graph is FIXED BY CONSTRUCTION as well as by check: the probe's `main` builds the
  graph once and hands the SAME `Found` to both the row printer and the trace walk, so
  there is no code path on which the level could reach the graph at all.
  """
  digs, traces, notes = {}, {}, []
  for L in levels:
    rows, nt = debug_run(dev, L)
    notes += nt
    graph, trace = split_debug(rows)
    if not graph or not trace:
      raise SystemExit(f"DEBUG={L}: {len(graph)} graph rows and {len(trace)} trace rows -- "
                       f"a FAILURE, not a verdict (both must be non-empty)")
    digs[L] = hashlib.sha256("\n".join(graph).encode()).hexdigest()
    traces[L] = trace
  uniq = sorted(set(digs.values()))
  for n in notes:
    print("# " + n)
  print(f"# DEBUG LEVELS COMPARED: {levels}  (the ONLY difference between the runs is DEBUG)")
  print(f"# GRAPH HELD FIXED: digest per level " +
        " ".join(f"{L}={d[:12]}" for L, d in digs.items()) +
        f"  distinct={len(uniq)}" + ("" if len(uniq) == 1 else
                                     "  -- NOT WELL-POSED, and this is NOT a verdict"))
  if len(uniq) != 1:
    print("# The graph moved with the level, so a difference below would be a difference "
          "between two different programs. Exit 2.", file=sys.stderr)
    return 2
  rc = 0
  for a, b in zip(levels, levels[1:]):
    print(f"# ---- DEBUG {a} vs DEBUG {b} ----")
    r, txt = report(traces[a], traces[b], None, f"DEBUG{a}", f"DEBUG{b}")
    print(txt)
    rc |= r
  print("# DEBUG VERDICT: " + ("the levels are DISTINGUISHABLE and the graph was fixed"
                               if rc else "NO LEVEL DISTINGUISHES ANYTHING"))
  return 0 if rc else 1


# ============================================================================
# THE THREE CONFLATIONS, as one command with one verdict line each. A differ that has
# only ever printed AGREE is unverified -- it may be comparing nothing, or comparing the
# same object to itself -- and these are the three cases that separate "it works" from
# "it agrees".
def field_named(txt: str, field: str) -> bool:
  """Is `field` reported AS A NAMED FIELD rather than merely appearing somewhere?

  The distinction is the whole point and the loose version got it wrong: `"depth" in txt`
  is satisfied by the rung-3 full dump, which prints `depth=i0` for EVERY node it dumps,
  so CONFLATION 2 passed for a report that had named nothing. MEASURED: the strict form
  below and the loose form disagree on exactly that case. The `#` must come off first --
  these are comment lines, so `.strip()` alone leaves the marker and every prefix test
  fails."""
  return any(ln.lstrip("#").strip().startswith(field + " ") for ln in txt.splitlines())


def cmd_conf(dev: str) -> int:
  """Each case states the CONFLATION, the EXPECTED answer and the ANSWER, and prints the
  denominator for it. None of the three is a row whose expectation is a copy of the
  implementation's own behaviour: two of them are measured off CPython (`repr(arg)`, the
  `depth` pair) and the third is checked against the op's own commutativity, read from
  `GroupOp.Commutative` rather than typed."""
  ok = True
  out = []

  # ---- CONFLATION 1: `repr(arg)` EQUAL, STRUCTURE DIFFERENT ---------------------
  # `--plant srcswap` on the REAL two-sided diff, because a difference planted on the
  # py side and seen by the bend side is the strongest form: the two ARENAS are separate
  # objects in separate processes and the disagreement names a node in each.
  m0 = base("matmul")
  swapped = PLANTS["srcswap"](m0)
  mul0 = [n for n in m0.toposort(enter_calls=True) if n.op is Ops.MUL][0]
  mul1 = [n for n in swapped.toposort(enter_calls=True) if n.op is Ops.MUL][0]
  out.append("# CONFLATION 1 -- `arg` differs STRUCTURALLY but `repr(arg)` is IDENTICAL.")
  out.append(f"#   MEASURED: repr(arg) before={mul0.arg!r} after={mul1.arg!r} "
             f"equal={mul0.arg.__repr__() == mul1.arg.__repr__()}  "
             f"and the normal form's arg text before={carg(Ops.MUL, mul0.arg)!r} "
             f"after={carg(Ops.MUL, mul1.arg)!r}")
  out.append("#   So a differ keying on `repr` would report NO difference here, and a "
             "differ keying on structure must report the `src` field.")
  rc, txt = report(emit_py("matmul", None), emit_py("matmul", "srcswap"), "srcswap",
                   "ordered", "srcswap")
  for ln in txt.splitlines():
    if ln.startswith(("MISMATCH", "    ", "# VERDICT", "# SHARED", "# DENOMINATOR",
                      "# RUNG", "#   ")):
      out.append(ln)
  named = field_named(txt, "src")
  out.append("# CONFLATION 1 VERDICT: "
             + ("OK -- names src on the reordered node" if rc and named
                else "FAIL -- did not name src")
             + f" (expected DISAGREE naming src; got rc={rc})")
  ok = ok and rc == 1 and named

  # ---- CONFLATION 2: SAME `arg`, DIFFERENT `depth` ------------------------------
  # Two RANGEs, one flat and one nested. The differ must name `depth`, and it must do so
  # on a graph where the two sides' OTHER fields agree, or the naming is not attributable.
  r_flat, r_nest = base("rangeflat"), base("range")
  out.append("# CONFLATION 2 -- the same op with a different `depth`, on a graph whose "
             "other fields agree.")
  out.append(f"#   MEASURED: rangeflat arg={r_flat.arg!r} depth={cdepth(r_flat)}   "
             f"range arg={r_nest.arg!r} depth={cdepth(r_nest)}")
  rc2, txt2 = report(emit_py("rangeflat", None), emit_py("range", None), "depth-pair",
                     "rangeflat", "range")
  for ln in txt2.splitlines():
    if ln.startswith(("MISMATCH", "    ", "# VERDICT", "# SHARED", "# DENOMINATOR",
                      "# RUNG", "#   ")):
      out.append(ln)
  dnamed = field_named(txt2, "depth")
  out.append(f"# CONFLATION 2 VERDICT: {'OK -- names depth' if rc2 and dnamed else 'FAIL -- did not name depth'} "
             f"(expected DISAGREE naming depth; got rc={rc2})")
  ok = ok and rc2 == 1 and dnamed
  # AND the negative control that makes the naming attributable: each RANGE agrees with
  # the PORT against itself, so `depth` is not a field that merely reads unequal.
  out.append("#   CONTROL (see cmd_diff for the run): `diff --graph range` and "
             "`diff --graph rangeflat` each report AGREE against the port, so the depth "
             "difference above is between two graphs and not a field the port always gets "
             "wrong. Recorded in runs/graphcmp/D/C2b-*.txt.")

  # ---- CONFLATION 3: REORDERED BUT EQUIVALENT -----------------------------------
  out.append("# CONFLATION 3 -- the SAME reordered pair under the commutative-canonical "
             "key. Expected: AGREE.")
  rc3, txt3 = report(emit_py("matmul", None), emit_py("matmul", "srcswap"), "srcswap",
                     "ordered", "srcswap", equiv=True)
  for ln in txt3.splitlines():
    if ln.startswith(("# VERDICT", "# SHARED", "# DENOMINATOR", "# ordered rows")):
      out.append(ln)
  out.append(f"#   commutative ops READ FROM CPython: {sorted(COMM)}")
  out.append(f"# CONFLATION 3 VERDICT: {'OK -- AGREE under --equiv' if rc3 == 0 else 'FAIL -- still disagrees'} "
             f"(expected rc=0; got rc={rc3})")
  ok = ok and rc3 == 0

  # ---- CONFLATION 4: TWO SYMBOLIC DIMS, COLLAPSED INTO ONE ------------------------
  # The limit the limits file used to state as untested: "A symbolic dimension's identity
  # -- MEASURED: 0 of the 63 nodes across 9 graphs has a symbolic dim, so this is an
  # untested hole". The graph is `sym`; the plant `sym1` replaces both PARAMs with the
  # SAME variable, so 12 nodes become 8 and the only difference is which PARAM the two
  # STACKs hang. Both RESHAPEs' `shape` columns read `(U,l0:4)` either way -- so if the
  # differ can only answer through `shape`, it CANNOT see this and the limit stands.
  # MEASURED: it can, and it names `src`.
  s_two, s_one = base("sym"), PLANTS["sym1"](base("sym"))
  sh_two = sorted(gc_shape(n) for n in s_two.toposort(enter_calls=True) if "U" in gc_shape(n))
  sh_one = sorted(gc_shape(n) for n in s_one.toposort(enter_calls=True) if "U" in gc_shape(n))
  out.append("# CONFLATION 4 -- TWO DIFFERENT symbolic dims against ONE, on a graph whose "
             "`shape` columns are IDENTICAL.")
  out.append(f"#   MEASURED: symbolic-dim nodes two={len(sh_two)} one={len(sh_one)} and the "
             f"shape texts are {sorted(set(sh_two))} against {sorted(set(sh_one))} -- EQUAL as "
             f"sets, so the shape column cannot separate them. Node counts "
             f"{len(list(s_two.toposort(enter_calls=True)))} against {len(list(s_one.toposort(enter_calls=True)))}. The "
             f"PARAMs' `arg` texts differ in ParamArg's SIXTH field (`name`, ops.py:32): "
             f"{[carg(Ops.PARAM, n.arg) for n in s_two.toposort(enter_calls=True) if n.op is Ops.PARAM]!r}.")
  rc4, txt4 = report(emit_py("sym", None), emit_py("sym", "sym1"), "sym1",
                     "two-symbolic-dims", "one-symbolic-dim")
  for ln in txt4.splitlines():
    if ln.startswith(("MISMATCH", "    ", "# VERDICT", "# SHARED", "# DENOMINATOR",
                      "# RUNG", "# SYMBOLIC", "#   ")):
      out.append(ln)
  snamed = field_named(txt4, "src")
  out.append(f"# CONFLATION 4 VERDICT: "
             + ("OK -- separates two symbolic dims from one, naming src" if rc4 and snamed
                else "FAIL -- did not name src")
             + f" (expected DISAGREE naming src; got rc={rc4})")
  ok = ok and rc4 == 1 and snamed

  print("\n".join(out))
  print(f"# CONFLATION VERDICT: {'ALL FOUR DISTINGUISHED' if ok else 'AT LEAST ONE CONFLATION IS NOT DISTINGUISHED'}")
  return 0 if ok else 1


def gc_shape(n) -> str:
  """`cshape` reads a UOp, so this thin alias keeps `cmd_conf`'s comprehensions readable
  without threading the module's globals through a lambda at three call sites."""
  return cshape(n)


def emit_py_fresh(graph: str) -> list[str]:
  """The CPython side's rows, built in a FRESH PROCESS.

  MEASURED 2026-10-30: `Tensor.empty` mints a FRESH `ParamArg.slot` from a
  PROCESS-GLOBAL counter every call (`UOp.unique_num`), so a process that builds
  `reduce` and then `matmul` gives `matmul` the slots 1 and 2 -- while the
  per-graph path, one graph per process, gives it 0 and 1. A batch that built
  both py graphs in ONE process therefore compared `matmul` against a bend side
  that says 0 and 1, and reported a DISAGREE that is the HARNESS and not the
  port. So the py side keeps its own process per graph -- it is CHEAP (4.5 s for
  36 graphs, MEASURED) -- and the BEND side, which is the expensive one, gets
  ONE process for all of them."""
  c = subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve()), "emit",
                      "--side", "py", "--graph", graph], cwd=REPO, capture_output=True,
                     text=True, env=clean_env(os.environ.get("DEV", "CPU")), timeout=BEND_TIMEOUT)
  if c.returncode != 0:
    raise SystemExit(f"emit py {graph}: rc={c.returncode}: {c.stderr[-500:]}")
  return [ln for ln in c.stdout.splitlines() if ln.strip()]


def cmd_batch(a) -> int:
  """MANY GRAPHS, ONE BEND PROCESS, ONE FILE PER GRAPH.

  MEASURED 2026-10-30: the corpus spawned one `bend` per graph and each process
  paid the SAME 21,440-line typecheck, so the bend side cost 68.6 s for 36 graphs
  against 4.5 s for the python side. `emit_bend_many` asks ONE bend process for
  every graph, and this command runs the SAME comparison the per-graph `diff`
  command runs -- `diff_one` -- over each graph's rows.

  THE PYTHON SIDE IS STILL ONE PROCESS PER GRAPH, and `emit_py_fresh` says why:
  `Tensor.empty` mints a FRESH `ParamArg.slot` from a process-global counter, so
  a process that builds two graphs gives the second one different slots than the
  per-graph path gives it, and the comparison would report the harness.

  THE OUTPUT IS THE PER-GRAPH OUTPUT. `--mode diff` writes `<out-dir>/<graph>.txt`
  with what `diff --graph <graph>` printed and `<out-dir>/<graph>.rc` with its
  exit code; `--mode emit-bend` writes `<out-dir>/<graph>.txt` with the rows
  `emit --side bend --graph <graph>` printed. The batch's OWN stdout carries one
  summary line per graph, and the per-graph files are the artifacts."""
  graphs = [g for g in a.graphs.split(",") if g]
  if not graphs:
    print("# batch: no graphs were named", file=sys.stderr)
    return 2
  out = pathlib.Path(a.out_dir)
  out.mkdir(parents=True, exist_ok=True)
  rows, notes = emit_bend_many(a.dev, graphs, probe=pathlib.Path(a.bend_probe) if a.bend_probe else None)
  if a.mode == "emit-bend":
    for g in graphs:
      body = "\n".join(rows[g])
      (out / f"{g}.txt").write_text(body + ("\n" if body else ""))
      print(f"# batch emit-bend {g}: {len(rows[g])} rows")
    return 0
  worst = 0
  for g in graphs:
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
      # THE NOTE LINE IS THE PER-GRAPH PATH'S FIRST STDOUT LINE, and it is HERE
      # for the same reason: the per-graph `diff` prints it before the report,
      # and a batch artifact that did not carry it would not be that artifact.
      print("\n".join("# " + n for n in notes[g]))
      rc = diff_one(a, emit_py_fresh(g), rows[g])
    body = buf.getvalue()
    (out / f"{g}.txt").write_text(body)
    (out / f"{g}.rc").write_text(f"rc={rc}\n")
    print(f"# batch diff {g}: rc={rc} {len(body)} bytes")
    worst = max(worst, rc)
  return worst


def main() -> int:
  ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
  ap.add_argument("cmd", choices=["emit", "diff", "control", "cross", "selfcheck", "dbg",
                                  "conf", "batch"])
  ap.add_argument("--graph", choices=sorted(GRAPHS), default="matmul")
  ap.add_argument("--side", choices=["py", "bend"], default="py")
  ap.add_argument("--plant", choices=sorted(PLANTS), default=None)
  ap.add_argument("--dev", default="CPU",
                  help="CPU is the one device the port's arena tag 0 names; see the "
                       "argument's own comment in git history for why this is not "
                       "`os.environ.get('DEV')`")
  ap.add_argument("--equiv", action="store_true",
                  help="compare on the COMMUTATIVE-CANONICAL core: a commutative op's "
                       "children are matched as a multiset, so MUL(a,b) and MUL(b,a) "
                       "AGREE. Without it the pair DISAGREES on `src`")
  ap.add_argument("--levels", default="0,1,2",
                  help="DEBUG levels for `dbg`; the only difference between the runs")
  ap.add_argument("--bend-probe", default=None,
                  help="override the port-side probe; used to SEE the 0-row re-run guard fire")
  ap.add_argument("--graphs", default="",
                  help="comma-separated graph names for `batch`; ONE bend process answers all")
  ap.add_argument("--mode", choices=["diff", "emit-bend"], default="diff",
                  help="what `batch` writes per graph")
  ap.add_argument("--out-dir", default="",
                  help="the directory `batch` writes its per-graph files into")
  a = ap.parse_args()
  global COMM
  os.environ["DEV"] = a.dev
  load_tinygrad()
  return _main(a)


def _main(a) -> int:
  global COMM
  COMM = commutative()
  # DEFECT 19, FOUND BY WIDENING (2026-10-04, `--graph lin`). A LINEARIZED KERNEL'S NAME
  # IS ANSI-COLOURED TEXT, and it reached a structural field:
  #     `kI(sr\x1b[90m_\x1b[0m\x1b[31m4\x1b[0m..., ...)`
  # `full_rewrite_to_sink` names its SINK through `helpers.colored`
  # (tinygrad/helpers.py:41-43), `NO_COLOR` is a `ContextVar` defaulting to 0
  # (helpers.py:240) and NOT an environment variable, so no `NO_COLOR=1` on the command
  # line reaches it -- the only spelling is `Context(NO_COLOR=1)`. The escape bytes are
  # ASCII (`0x1b`), so `unchunks`' non-ASCII guard did not fire and 18 bytes of `\x1b[..m`
  # sat inside a chunk whose whole job is to be compared byte for byte.
  #
  # It wraps EVERY command rather than one graph: it is a property of the emitter and not of
  # a fixture, and a fixture that needed it would be a fixture whose reproducibility depends
  # on a flag the reader has to know about. tinygrad ships its own answer to this question
  # (`helpers.ansistrip`) and the differ does NOT use it, because stripping the escapes
  # would silently normalize the field instead of refusing a graph whose name is not plain
  # text; `Context(NO_COLOR=1)` makes the name plain at the SOURCE, which is the fix that
  # does not need a reader to trust a normalisation.
  with Context(NO_COLOR=1):
    return _dispatch(a)


def _dispatch(a) -> int:

  if a.cmd == "selfcheck":
    return selfcheck(a.dev)
  if a.cmd == "batch":
    return cmd_batch(a)
  if a.cmd == "conf":
    return cmd_conf(a.dev)
  if a.cmd == "dbg":
    return cmd_dbg(a.dev, [int(x) for x in a.levels.split(",")], a.graph)
  if a.cmd == "emit":
    if a.side == "py":
      import tinygrad
      print(f"# graph={a.graph} plant={a.plant or 'none'} tree={tinygrad.__file__}", file=sys.stderr)
      print("\n".join(emit_py(a.graph, a.plant)))
    else:
      # `probe` REACHES THIS CALL. It did not, and that is the THIRD instance of the same
      # defect in this file's flags -- `--graph` defaulted, `--plant-side` was never read,
      # and `--bend-probe` was read once and handed only to `diff`/`control`/`cross`, so
      # `emit --side bend --bend-probe <a file that prints nothing>` ran the REAL probe and
      # answered with 18 rows. MEASURED: the guard is meant to be SEEN TO FIRE
      # (`emit_bend`'s `probe` argument exists for exactly that) and the one command whose
      # job is to emit could not show it. A guard that only one of three commands can
      # exercise is a guard that will rot.
      rows, notes = emit_bend(a.dev, a.graph, probe=pathlib.Path(a.bend_probe) if a.bend_probe else None)
      print("\n".join("# " + n for n in notes), file=sys.stderr)
      print("\n".join(rows))
    return 0
  # `--bend-probe` is read ONCE, here, and every bend emission goes through it. MEASURED
  # before this line existed: the flag was parsed and then used by `diff` alone, so
  # `control --bend-probe X` and `cross --bend-probe X` silently ran the REAL probe. That is
  # the same defect as the `--graph` one this file was measured to already have -- a flag
  # that is accepted and then does not reach the code it names -- and it is worse in a
  # probe harness, because the whole point of a mutant probe is to be load-bearing somewhere.
  probe = pathlib.Path(a.bend_probe) if a.bend_probe else None

  if a.cmd == "control":
    # A differ never seen to agree with ITSELF is not known to work.
    ok = True
    for name, get in (("py", lambda: emit_py(a.graph, a.plant)),
                      ("bend", lambda: emit_bend(a.dev, a.graph, probe=probe)[0])):
      rc, txt = report(get(), get(), a.plant, name, name, a.equiv)
      print(f"== CONTROL {name} vs itself: rc={rc}\n{txt}")
      ok = ok and rc == 0
    print(f"# CONTROL VERDICT: {'OK' if ok else 'THE DIFFER DISAGREES WITH ITSELF'}")
    return 0 if ok else 1
  if a.cmd == "cross":
    # THE OTHER HALF OF "the differ has been SEEN to disagree". `control` shows it is quiet
    # on a side against itself; this shows it is LOUD on two DIFFERENT graphs. A differ that
    # answers AGREE to `matmul` and to `sum(axis=1)` is worse than no differ, and the only
    # way to know it is not that one is to ask.
    #
    # BOTH SIDES, and that is the fix rather than a nicety. MEASURED: `cross` used to ask
    # only the py side, and the py side is the one that cannot have this bug -- it is handed
    # `graph` by `emit_py` and selects on it. The bend side is the one that can silently
    # IGNORE its graph argument, and it did: `emit_bend` defaulted `graph` to `"matmul"` and
    # every call site passed only `dev`, so asking the bend side to render `reduce` returned
    # matmul's 18 nodes and `diff --graph reduce` reported DISAGREE with no cause. A check
    # that only exercises the side which cannot fail is not a check. Now the bend side is
    # asked for BOTH graphs and compared, so a `graph` argument that stops reaching it is
    # LOUD here instead of silent in `diff`.
    other = [g for g in sorted(GRAPHS) if g != a.graph]
    ok = True
    for name, get in (("py", lambda g: emit_py(g, None)),
                      ("bend", lambda g: emit_bend(a.dev, g, probe=probe)[0])):
      rc, txt = report(get(a.graph), get(other[0]), f"{a.graph}-vs-{other[0]}",
                       f"{name} {a.graph}", f"{name} {other[0]}")
      print(txt)
      ok = ok and bool(rc)
    print(f"# CROSS VERDICT: {'OK -- it disagrees' if ok else 'IT AGREED WITH A DIFFERENT GRAPH'}")
    return 0 if ok else 1
  bd, notes = emit_bend(a.dev, a.graph, probe=probe)
  py = emit_py(a.graph, a.plant)
  # THE EMISSION NOTES ARE PRINTED BEFORE THE PRECONDITION, NOT AFTER IT. They used to be
  # printed with the report, and a precondition refusal returns at the line below -- so every
  # refusal wrote NOTHING to stdout and its whole record was the `.err` beside it. MEASURED
  # 2026-10-18T18:04Z: `runs/graphcmp/D/D1-graph-loop.txt` was the single line `rc=2`, which
  # is also the shape `artefacts_ok()` calls a 0-row failure, so a refusal and a dead
  # emission were the same artifact. **A REFUSAL THAT NAMES ITSELF ONLY IN A `.err` IS A
  # REFUSAL NOBODY READS**, and `D1-verdicts.txt` then prints an empty verdict cell for it.
  print("\n".join("# " + n for n in notes))
  return diff_one(a, py, bd)


def diff_one(a, py: list[str], bd: list[str]) -> int:
  """THE COMPARISON, with both sides' ROWS already in hand.

  It is a DEF and not a block of `_dispatch` because `batch` calls it once per graph
  with the bend rows that ONE bend process emitted, and the per-graph `diff` command
  calls it with the rows that one bend process emitted. The rules -- the two
  preconditions and the report -- are therefore ONE implementation, and a batch run
  cannot compare something different from a single-graph run."""
  # THE PRECONDITION. The port's fixture names one device and the py graph carries
  # whatever `--dev` opened, so the two device sets must be EQUAL before the cores mean
  # anything: an ALLOC whose device differs has a different `core`, which propagates to
  # every consumer and reports as a cascade of `src` differences with the cause in none of
  # them. Exit 2 -- a FAILURE, never a verdict, on the same principle as the 0-row guard.
  pdev, bdev = sorted(devnames(py)), sorted(devnames(bd))
  if pdev != bdev:
    # **AND THE REFUSAL NAMES THE GAP IT CANNOT MEASURE, ON STDOUT.** It used to be printed
    # for `loop`, whose bend fixture modelled 25 of CPython's 52 nodes, carried 1 of its 4
    # `CALL`s and named NO device on its REG-addrspace PARAMs -- so `pdev` held the absence
    # token `N` and `bdev` did not, and the graph was refused with an empty verdict cell.
    # **NONE OF THAT IS TRUE ANY MORE (MEASURED 2026-10-18T18:57:01Z): the fixture was
    # rebuilt to all 52 nodes, the device sets are `['N', 'sCPU']` ON BOTH SIDES and the
    # graph is COMPARED.** The branch and the three COUNTED numbers under it are the general
    # guard and stay; the claim that names `loop` as its example does not, and a guard whose
    # worked example has stopped needing it is the way a guard stops being read.
    pcall, bcall = row_ops(py).get("CALL", 0), row_ops(bd).get("CALL", 0)
    only_p = sorted(set(devnames(py)) - set(devnames(bd)))
    only_b = sorted(set(devnames(bd)) - set(devnames(py)))
    print(f"# rows py={len(py)} bend={len(bd)}  "
          f"CALL nodes py={pcall} bend={bcall}  "
          f"device tokens only on py={only_p} only on bend={only_b}")
    if len(py) != len(bd):
      print(f"# PARTIAL FIXTURE: the bend side models {len(bd)} of the {len(py)} nodes CPython's "
            f"graph has ({len(py) - len(bd)} unmodelled), and it carries {bcall} of the {pcall} "
            f"`CALL` nodes. A fixture that models part of a graph and emits rows without "
            f"saying so is a fixture that reports a DIFFERENCE it manufactured, so this is "
            f"stated here and NOT compared: fix the fixture, or drop the graph, but do not "
            f"read this artifact as a verdict about the port.")
    print(f"# devices py={pdev} bend={bdev} -- NOT WELL-POSED, and this is NOT a verdict "
          f"(exit 2). The port's graph fixture is pinned at the arena tag 0 and the py graph "
          f"is on {pdev}, so every consumer of the ALLOC would carry a different `core` and "
          f"the report would be a cascade of `src` differences with the cause in none of "
          f"them. Re-run with --dev <the name the port resolved> -- or, if the name is not "
          f"in the port's table at all, that is a port gap to report, not a flag to set.")
    return 2
  # THE SECOND PRECONDITION, AND IT IS A WIDENING RATHER THAN A REPLACEMENT. `?` is
  # graphcmp.bend's `dt_str`/`shape_str` arm for the port-only state "the fold produced no
  # `Derived` for this node" (the LEDGER row), it CANNOT be produced by the py side, and a
  # node carrying it has no `dtype` and no `shape` to compare -- so a graph with one is a
  # graph with a hole in it, and a differ that pairs those nodes anyway reports a MISMATCH
  # per FIELD on a node it has not read. MEASURED on `--graph loop`, which is the only
  # member of the corpus that trips it: without this arm the run reads
  # `expect-moved=1 graphs-agree=33 byte-identical=33` and nine attempts of `repro` all
  # refuse (2026-10-18T19:00:39Z), i.e. the fixture's 36 CORRECT rows buy a permanently red
  # zero-tolerance pin and a `D1-verdicts.txt` cell reading DISAGREE, which says "the port
  # disagrees with CPython" where the truth is "the port cannot answer these nodes".
  #
  # **SO THE MARKER STAYS AND NAMES A MORE PRECISE CAUSE.** Before, `loop` was refused for
  # firing the arm above (its fixture carried 25 of 52 nodes and 1 of 4 `CALL`s, and named
  # no device on its REG-addrspace PARAMs, so `pdev` held the absence token and `bdev` did
  # not). The fixture is now all 52 (MEASURED 2026-10-18T18:57:01Z: `devices py=['N',
  # 'sCPU'] bend=['N', 'sCPU']`, `py rows=52 bend rows=52`, `CALL nodes py=4 bend=4`), and
  # what is left WAS the port: `thru0` (fold.bend:906, dispatched from fold.bend:2580) asks
  # `dt_of` (fold.bend:713), whose `None` arm returned the port-only outer `None` instead of
  # upstream's `(void, None)`, so `AFTER(NOOP, u64)` could not be rendered. `f251d80d` closed
  # it, so this arm NO LONGER FIRES on the live corpus; it is left standing because the shape
  # is real and the next node type the fold cannot answer will land here. **THIS IS A REFUSAL
  # EITHER WAY AND THE DIFFERENCE IS WHICH LIE IS AVAILABLE**: without the arm, the run's own
  # verdict cell asserts a disagreement nobody measured; with it, the artifact says "16 of 52
  # nodes are unreadable and here is the one node type that causes it", which is what the next
  # unit needs and what `selfcheck`'s `?=0` regression row keeps honest. The plant that can
  # move that row is `gates/questionmark-plant-gate.py`, and all three `fold.bend` line
  # numbers above are MEASURED -- the two this block used to cite were wrong.
  qbd = dict(ledger(bd))["?"]
  if qbd:
    bnodes = len(bd) - qbd // 2
    print(f"# rows py={len(py)} bend={len(bd)}  "
          f"nodes the port DID answer={bnodes}  nodes it did not={qbd // 2} "
          f"(`?` counts TWO columns per node, so `?={qbd}`)  "
          f"CALL nodes py={row_ops(py).get('CALL', 0)} bend={row_ops(bd).get('CALL', 0)}")
    print(f"# PORT LIMIT, NOT A PARTIAL FIXTURE: the bend side models {len(bd)} of the "
          f"{len(py)} nodes and every one of them pairs on its structural core, but "
          f"{qbd // 2} of them answer `?` in the dtype AND shape columns because "
          f"whose `src[0]` has NO SHAPE. `fold.bend`'s AFTER arm is `thru0` (fold.bend:906) "
          f"= `dt_of(src_dt(0), src_shape(0))` (fold.bend:713), and `dt_of`'s `None` arm "
          f"returns the PORT-ONLY outer `None` -- `?` -- where upstream returns "
          f"`self.src[0]._shape` (ops.py:377), which for a NOOP is `None` INSIDE a real "
          f"`(dtype, shape)` pair. `nil_ds.shape` (fold.bend:1133) already spells that pair "
          f"as `late()` (fold.bend:1114) for a void dtype; `dt_of` had no arm for it, and "
          f"`f251d80d` gave it one. The fix belongs in `fold.bend`, and `selfcheck` pins the "
          f"count at 0 so the hole cannot come back unnoticed -- and that pin CAN fire: "
          f"`gates/questionmark-plant-gate.py` reverts `dt_of`'s arm in a copy of the port and "
          f"measures it back at 32. This is stated here and NOT compared (exit 2, REFUSED, "
          f"never a verdict): do not read this artifact as a disagreement about the port.")
    return 2
  rc, txt = report(py, bd, a.plant, equiv=a.equiv)
  print(txt)
  return rc


if __name__ == "__main__":
  sys.exit(main())