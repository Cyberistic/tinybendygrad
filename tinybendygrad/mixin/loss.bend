# mixin/loss.bend -- tinygrad/mixin/op.py's LOSS SECTION: `_do_reduction` (:1725) and
# `binary_crossentropy` (:1731).
#
# WHY THIS IS ITS OWN FILE and not a section of `mixin/op.bend`. `op.bend` is SIDE A --
# op.py lines 1-997 -- and its own header says side B's section goes BELOW its `main` and
# "must not touch anything above this line", so the file is owned by two units at once. These
# two names are in side B's range (op.py 998-1980) and this file is a side-B EXTRACTION rather
# than an append, because appending to a file another unit is editing is how two agents land
# each other's bytes. Nothing here re-declares an `mo_*` def: `mixin/op.bend` is IMPORTED, and
# every reduction, product, log and negation below is a CALL.
#
# WHAT IS PORTED, and what each one needs.
#
#   `_do_reduction`        op.py:1725-1729. `none` is the identity, `sum` and `mean` are the
#                          whole-tensor reductions (`axis=None`, reduce.py:15). `raise
#                          ValueError` for a fourth spelling has NO FORM here -- Bend has no
#                          exception -- so the reduction is a THREE-ARMED `Data` sum and an
#                          unrepresentable reduction is unrepresentable rather than a runtime
#                          refusal. That is the same choice `elementwise.bend` made for `div`'s
#                          `rounding_mode`.
#   `binary_crossentropy`  op.py:1731-1743. `(-Y*self.log() - (1-Y)*(1-self).log())`, then
#                          `_do_reduction`. Every primitive it needs is already gated in
#                          `mixin/op.bend`: `mo_neg`, `mo_log`, `mo_mul`, `mo_sub`,
#                          `mo_const_t`, `mo_sum`, `mo_mean`, `mo_ax_all`.
#
# WHY NOT THE OTHER TWO LOSSES. `cross_entropy` (op.py:1785) and `nll_loss` (op.py:1812) both
# reach `_one_hot_along_dim` (op.py:1028) or `gather` (op.py:1046), and `_one_hot_along_dim`
# is `self.eq(arange(num_classes).reshape(...))` -- `arange` is WALL W4 in
# `.agents/slop/tables/mixin-op-40.md`, blocked because `_pool` is buildable but not CHECKABLE
# (`fold.bend`'s `dt_shape` leaves PERMUTE/EXPAND/PAD/SHRINK/FLIP unanswered). `gather` is not
# ported at all. Both are TODO at the foot of this file. `_do_reduction` is ported FIRST and on
# its own because all three losses call it, so a defect in it is a defect in three losses.
#
# THE ARENA RULE, which is the whole difficulty. `mo_bin` MERGES its two operands' arenas
# (`O.Arena.merge`) and that merge is the IDENTITY only on a CHAIN -- one arena descending from
# the other. `binary_crossentropy` multiplies a tensor built from `Y` by a tensor built from
# `X`, and X and Y are two INDEPENDENT roots, so the merge REMAPS and a stale index would name
# the wrong node. Two consequences, both load-bearing:
#
#   1. `ls_one_minus` takes the ARENA explicitly and re-wraps `t` into it before interning its
#      CONST, because `mo_const_t` interns into the arena of the tensor it is GIVEN.
#   2. `mo_sub` folds `T.Tensor.ar(y)`, so the right-hand operand is re-wrapped into the
#      CONST's arena BEFORE the call. Written inline, the fold is one node short of the CONST
#      and the ADD is interned over its own source -- `op.bend`'s W9, which is why every build
#      below is a `+` binding.
#
# THE GATE. `gates/mixin_loss-gate.py`, 36 rows over three lanes, against
# `gates/mixin_loss-oracle.py`. Nothing is executed: every row is the SIGNATURE of the lazy
# graph, a CONST's PAYLOAD, or a FOLDED SHAPE.

import Base
import ./../uop/ops.bend as O
import ./../tensor.bend as T
import ./op.bend as M

# THE THREE REDUCTIONS. A `Data` sum rather than two `Bool`s, because `none`/`sum`/`mean` are
# three states and not two independent flags -- a `Bool` pair admits a fourth state that
# upstream's `raise ValueError` exists to reject.
type LsRed is Data:
  LsNone{}
  LsSum{}
  LsMean{}

# `_do_reduction` -- op.py:1725-1729.
#     if reduction == "none": return self
#     if reduction == "sum":  return self.sum()
#     if reduction == "mean": return self.mean()
# `self.sum()` with no axis is `axis=None`, which is `range(self.ndim)` (reduce.py:15), and
# `mo_ax_all` IS that line. `keepdim` is False on both arms.
def ls_do_reduction(r: LsRed, +t: T.Tensor) -> T.Tensor:
  match r:
    case LsNone{}: t
    case LsSum{}: M.mo_sum(False{}, t, M.mo_ax_all(t))
    case LsMean{}: M.mo_mean(False{}, t, M.mo_ax_all(t))

# `1 - t` -- op.py:1731's `(1-Y)` and `(1-self)`.
#
# `sub` (elementwise.py:270) is NOT a SUB node: it is
#     a, b = self._broadcasted(x, reverse);  return a.alu(Ops.ADD, -b)
# and with `reverse` the CONST is `a` and `t` is `b`, so the node is
# `ADD(CONST 1.0, MUL(t, -1))` -- an ADD whose right-hand side is the SAME `MUL(t, -1)` that
# `-t` interns, which is why `binary_crossentropy`'s graph has one negation of `Y` and not two.
# `mo_sub` already spells `a + (-b)`; this def's only job is the arena.
def ls_one_minus(+ar: O.Arena, +t: T.Tensor) -> T.Tensor:
  +t2 = M.mo_arena(ar, t)
  +c1 = M.mo_const_t(t2, O.CFloat{1.0})
  M.mo_sub(c1, M.mo_arena(T.Tensor.ar(c1), t2))

# `(-Y*self.log() - (1-Y)*(1-self).log())` -- op.py:1743, the unreduced half.
#
# Python's evaluation order is left to right and it is the order the graph is BUILT in:
# `-Y`, then `self.log()`, then the product; then `(1-Y)`, then `(1-self)`, then its `log`,
# then the product; then the subtraction. `mo_neg` before `mo_log` is therefore not a style
# choice -- CPython's `sub` reuses `-Y`'s node for `(1-Y)`, and building `log(X)` first would
# intern it before that node exists.
#
# THERE IS NO `mo_arena` AROUND `x` HERE, AND THAT IS MEASURED RATHER THAN ASSUMED. `mo_neg(y)`
# grows the arena and `x` carries an older snapshot, so `mo_log(x)` looks like the stale-arena
# hazard `op.bend`'s W9 describes -- and an earlier draft of this def re-wrapped `x` into `ny`'s
# arena to defend against it. `gates/mixin_loss-mutate.py`'s M1 row REMOVES that re-wrap and
# the gate stays green on all 36 rows, because `mo_log`'s result is consumed by `mo_mul` and
# `mo_bin` MERGES its two operands' arenas (`O.Arena.merge` flattens `other` onto `base` and
# returns the map), so both operands are named in ONE arena whatever their order. The re-wrap
# was dead code and is gone; `ls_one_minus` below keeps its explicit arena because its CONST is
# interned with `mo_const_t` and `mo_sub` folds the RIGHT-hand operand's arena, which is a
# different question -- see M1 there.
def ls_bce_unreduced(+x: T.Tensor, +y: T.Tensor) -> T.Tensor:
  +ny = M.mo_neg(y)
  +lx = M.mo_log(x)
  +a = M.mo_mul(ny, lx)
  +omy = ls_one_minus(T.Tensor.ar(a), y)
  +omx = ls_one_minus(T.Tensor.ar(omy), x)
  +lomx = M.mo_log(omx)
  +b = M.mo_mul(omy, lomx)
  M.mo_sub(a, b)

# `binary_crossentropy` -- op.py:1731-1743.
def ls_bce(r: LsRed, +x: T.Tensor, +y: T.Tensor) -> T.Tensor:
  ls_do_reduction(r, ls_bce_unreduced(x, y))

# TODO(p3) mixin/op.py:1785 `cross_entropy` -- blocked on `_one_hot_along_dim` (op.py:1028),
#   which is `self.eq(arange(num_classes).reshape(...))`, and `arange` is WALL W4
#   (`.agents/slop/tables/mixin-op-40.md`): `_pool` is buildable but not CHECKABLE because
#   `fold.bend`'s `dt_shape` leaves PERMUTE/EXPAND/PAD/SHRINK/FLIP unanswered. Its soft-label
#   arm (`self.shape == Y.shape`, no one-hot) needs only `log_softmax`/`mul`/`sum` and is
#   portable on its own; its hard-label arm is not.
# TODO(p3) mixin/op.py:1812 `nll_loss` -- blocked on `gather` (op.py:1046), which is NOT
#   ported at all, and on `squeeze`/`unsqueeze` over a rank-2 index.
# TODO(p3) mixin/op.py:1745 `binary_crossentropy_logits` -- needs `logsigmoid`
#   (elementwise.py), which is not in `elementwise.bend`.
# TODO(p3) mixin/op.py:1760 `sparse_categorical_crossentropy` -- blocked on
#   `_one_hot_along_dim`, so on W4, exactly as `cross_entropy` is.
# TODO(p3) mixin/op.py:1021 `allclose` -- `self.isclose(...).all()`, and `isclose`
#   (elementwise.py:631) needs `abs` (elementwise.py:909) and `isinf` (:611) as REUSABLE
#   defs. Neither is in `elementwise.bend`; `mo_isfinite` reimplements `isinf` inline for
#   `logsumexp`'s sake, and `abs` has no spelling anywhere in the port.
