#!/usr/bin/env python3
"""mo_graph_census-gate.py -- THE GRAPH CENSUS over the public `mo_*` layer.

    .venv/bin/python gates/mo_graph_census-gate.py

40 PUBLIC DEFS, 50 ROWS, THREE LANES, NO DECLARED DIVERGENCE.

THE POPULATION IS DISCOVERED, NOT REMEMBERED. Every `mo_*` name in the file is enumerated by

    grep -o '^def mo_[a-z_0-9]*' tinybendygrad/mixin/op.bend | sort -u    # 115 distinct names

(150 `def mo_*` lines, the extra 35 being the `.go`/`.at` sub-defs of a public def). Of those
115, a name is IN the population iff its body is the port of a CPython METHOD -- the recipes
`op.bend` ports from `tinygrad/mixin/op.py` plus the `reduce.py` / `elementwise.py` /
`movement.py` methods it HOISTS (its own header calls them hoists). That leaves 40:

    op.py        min, mean, var, var_mean, std, std_mean, normalize->mo_norm0, logsumexp,
                 _softmax->mo_softmax3, softmax, log_softmax, softmin, allclose,
                 item                                                            (14)
    reduce.py    max, sum, prod, all                                                (4)
    elementwise  neg, logical_not->mo_notb, eq->mo_eqc, isfinite, isnan, exp, log,
                 reciprocal->mo_recip, _inverse->mo_inverse, sub, div, where, sign,
                 abs, isinf, isclose, logaddexp, softplus, logsigmoid              (19)
    movement.py  reshape, permute, squeeze                                         (3)

The other 75 names fall out as SUBSTRATE (`mo_bin`, `mo_promote`, `mo_alu2`, `mo_const_t`,
`mo_dims`, ...), PRINTERS (`mo_sig`, `mo_row`, `mo_shape`), FIXTURES (`mo_fx1d`, `mo_buf4`)
and CONSTANTS (`mo_log2e`, `mo_inf`, `mo_eps`). `mo_reduce`/`mo_bin` are `_reduce`/`_binop`
-- private, and reached only through a public method, so they are out by the same rule
`ew_graph_census` uses to drop `_broadcasted`.

TWO PRIVATE METHODS ARE IN, AND SAYING WHY IS THE POINT. `mo_inverse` is `_inverse`
(elementwise.py:391) and `mo_softmax3` is `_softmax` (op.py:657). Each has a FIXED body and
the port gives it its own def; `mixin-op-gate` already rows `_softmax`. The excluded private
pair takes the op as a PARAMETER (`_reduce(op, ...)`, `_binop(op, ...)`), so its effect is
visible only through a recipe and a standalone row would be a second reading of one graph.

WHAT IT ASSERTS. The port's toposort OP SEQUENCE against CPython's, for the method each def
mirrors. The printer is the port's OWN `M.mo_sig_t` (`op.bend:1146`) -- the deep toposort
sequence, bare op names -- and the oracle is the deep `sig()` the sibling `mixin-op-gate`
already uses, so a wrong node ANYWHERE in the graph moves a row and not only the root.

THE `permute0` ROW HAS CAUGHT TWO DIFFERENT DEFECTS AND IS A COMPARED ROW. The first was an
arena read before the build that grows it: `T.tn_new(T.Tensor.ar(t), O.Found.i(T.tn_mop(...)))`
read `Tensor.ar(t)` before the PERMUTE was interned, so the result named the `NOOP` bottom. The
second -- measured on `5d705b5d9` and fixed in the same commit as this row set -- was the ORDER
ITSELF: `T.AOrder` carries arena INDICES of shape CONSTs, and `mo_permute` handed it the order's
ints, so a `[1,0]` order read node 0 (the `NOOP` bottom) and the row printed
`8 ... NOOP/0 STACK/2 PERMUTE/2` against CPython's
`9 ... CONST/0 CONST/0 STACK/2 PERMUTE/2`. It now interns them with `O.shape_arg_found`, which
IS upstream's `shape_to_shape_arg` (ops.py:108-112) and what `mxw_permute` calls. `mo_permute`
has NO caller in the tree (the movement wrapper is `mixin/movement.bend`'s `mxw_permute`), so
the defect was LATENT.

THE `exp_i32` ROW IS A STRONG-int32 FIXTURE AND IT IS THE ONLY ROW THAT SEES `mo_exp`'s THIRD
CAST. `elementwise.py:521-522` REBINDS `self` on its first line, so the three casts are
`least_upper_float(d0)`, then `least_upper_dtype(d1, float32)`, then `.cast(d1)` -- NOT `.cast(d0)`.
For a float32 source all three are the identity and `exp0` prints `4 BUFFER/0 CONST/0 MUL/2 EXP2/1`
on BOTH sides, so the wrong cast-back target was invisible. For `mo_i1d` (int32) the port emitted 6
nodes with a final CAST back to `int32` where CPython's `Tensor([1,2,3,4]).exp()` is
`5 BUFFER/0 CAST/1 CONST/0 MUL/2 EXP2/1`. Fixed by binding `d1` once and casting back to it, the
same shape `mixin/elementwise.bend`'s `ew_exp` already has.

EXIT STATUS: 0 all three lanes identical · 1 a lane took the wrong row count, the oracle failed,
the native compile failed, or the lanes disagree · 3 a precondition was absent (the output
directory, the substrate, or the oracle). `DEAD`/`SKIP` are `gatekit`'s 5/4 and this gate does
not produce them.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gatekit import Gate, main

ROWS = (
    # reduce.py
    "max0",
    "max0kd",
    "sum0",
    "sum0kd",
    "prod0",
    # elementwise.py -- unary
    "neg0",
    "notb0",
    "eqc0",
    "isfinite0",
    "isnan0",
    "exp0",
    "exp_i32",
    "log0",
    "recip0",
    "inverse0",
    # elementwise.py -- binary
    "sub00",
    "div00",
    "where0",
    # movement.py
    "reshape0",
    "permute0",
    "squeeze0",
    # op.py
    "min0",
    "mean0",
    "var0",
    "std0",
    "varmean0_v",
    "varmean0_m",
    "stdmean0_s",
    "stdmean0_m",
    "norm0",
    "lse0",
    "lse0kd",
    "softmax0",
    "logsoftmax0",
    "softmin0",
    "softmax3_m",
    "softmax3_e",
    "softmax3_ss",
    # elementwise.py -- `isclose`'s branches, and `item`
    "sign0",
    "abs0",
    "isinf0",
    "isinf_p",
    "isinf_n",
    "logsig0",
    "softplus0",
    "logaddexp0",
    "isclose0",
    "allclose0",
    "item0",
    "item_multi",
)

# No declared divergence: the `permute0` NOOP defect was fixed (see the module docstring), so
# every row is COMPARED.
DIVERGES = {}

GATE = Gate(
    "mo_graph_census-gate",
    bend="mo_graph_census.bend",
    oracle="mo_graph_census-oracle.py",
    rows=len(ROWS),
    compared=len(ROWS) - len(DIVERGES),
    diverges=DIVERGES,
    pins=[(lane, r) for lane in ("py", "bd", "bn") for r in ROWS],
)

if __name__ == "__main__":
    sys.exit(main(GATE, "mo_graph_census-gate: 50 rows, 3 lanes, 40 public mo_* defs -- "
                        "all 50 rows match CPython byte-for-byte (`exp_i32` is the "
                        "strong-int32 row that separates `mo_exp`'s three casts; `sign`/`isclose`/"
                        "`logaddexp` are `isclose`'s branches and `item` is the value read)"))
