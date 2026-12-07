# mixin/loss.bend -- tinygrad/mixin/op.py's LOSS SECTION: `_do_reduction` (:1725),
# `binary_crossentropy` (:1731) and `binary_crossentropy_logits` (:1745).
#
# A SIDE-B EXTRACTION (op.py 998-1980), not an append to `mixin/op.bend`, which is side A and
# owned by another unit. Nothing here re-declares an `mo_*` def: `mixin/op.bend` is IMPORTED
# and every reduction, product, log and negation below is a CALL.
#
# THE ARENA RULE is the whole difficulty. `mo_bin` merges its operands' arenas and the merge is
# the identity only on a CHAIN, so every build passes the arena of the node it was built from:
# `ls_one_minus` re-wraps `t` before interning its CONST because `mo_const_t` interns into the
# arena of the tensor it is GIVEN.
#
# THE GATE. `gates/mixin_loss-gate.py`, 54 rows over three lanes, against
# `gates/mixin_loss-oracle.py`: a graph SIGNATURE, a CONST's PAYLOAD, or a FOLDED SHAPE.

import Base
import ./../helpers.bend as H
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

# `binary_crossentropy_logits` -- op.py:1745-1760, the unreduced half (`(-log_p*y*... +
# ...)` under one negation), with `pos_weight` as upstream's `None`.
#     log_p, log_1_minus_p = self.logsigmoid(), (-self).logsigmoid()
#     -((1 if pos_weight is None else pos_weight) * Y * log_p + (1-Y) * log_1_minus_p)
# the `1 if ... else ...` is a VALUE choice between an int and a tensor, so it is
# `if_lazy` -- and lazily built, because the CONST arm must not be minted when a weight
# is given.
def ls_bce_logits(r: LsRed, +pw: Maybe<&2, T.Tensor>, +x: T.Tensor, +y: T.Tensor) -> T.Tensor:
  +lp = M.mo_logsigmoid(x)
  +l1 = M.mo_logsigmoid(M.mo_neg(x))
  +w = H.if_lazy(&2, T.Tensor, Maybe.is_some(&2, T.Tensor, pw),
    u => Maybe.default(&2, T.Tensor, pw, y), u => M.mo_const_t(y, M.mo_ki(1)))
  +a = M.mo_mul(M.mo_mul(w, y), lp)
  +b = M.mo_mul(ls_one_minus(T.Tensor.ar(a), y), l1)
  ls_do_reduction(r, M.mo_neg(M.mo_add(a, b)))

# TODO(p3) mixin/op.py:1785 `cross_entropy` -- `log_softmax(classes_dim)` then
#   `.mul(Y).sum(classes_dim)._do_reduction(reduction)`. The DAG is no longer the blocker
#   (`mixin/op_arange.bend` sits above `op` and `rand`, so its `an_one_hot` is callable
#   from here). The block is the FOLD: `sum(classes_dim)` over the hard-label arm's product
#   is a REDUCE over a one-hot, whose shape is an `arange`'s, and `fold.bend` cannot answer
#   it -- so `tn_rop` drops the REDUCE. The SOFT-label arm (`self.shape == Y.shape`, two
#   buffers) reduces a foldable shape and IS portable, but shipping the def with one arm
#   wrong is not.
# TODO(p3) mixin/op.py:1812 `nll_loss` -- blocked the same way through `gather`'s `sum(-1)`,
#   and on `squeeze`/`unsqueeze` over a rank-2 index.
# TODO(p3) mixin/op.py:1760 `sparse_categorical_crossentropy` -- blocked the same way through
#   `(log_probs * y).sum(-1)` over a one-hot.
