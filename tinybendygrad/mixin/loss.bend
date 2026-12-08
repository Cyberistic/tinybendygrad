# mixin/loss.bend -- tinygrad/mixin/op.py's LOSS SECTION: `_do_reduction` (:1725),
# `binary_crossentropy` (:1731), `binary_crossentropy_logits` (:1745), `cross_entropy`
# (:1785), `sparse_categorical_crossentropy` (:1758) and `nll_loss` (:1811).
#
# A SIDE-B EXTRACTION (op.py 998-1980), not an append to `mixin/op.bend`, which is side A and
# owned by another unit. Nothing here re-declares an `mo_*` def: `mixin/op.bend` is IMPORTED
# and every reduction, product, log and negation below is a CALL.
#
# THE ARENA RULE is the whole difficulty. `mo_bin` merges its operands' arenas and the merge is
# the identity only on a CHAIN, so every build passes the arena of the node it was built from:
# `ls_one_minus` re-wraps `t` before interning its CONST because `mo_const_t` interns into the
# arena of the tensor it is GIVEN. An arena is a persistent CHUNKED LIST, so a node built into
# an OLD snapshot lands at the index the newer snapshot has already used -- it does not append,
# it OVERWRITES -- and every `mo_arena(T.Tensor.ar(prev), t)` below exists to keep the operand
# on the newest chain rather than to document an order.
#
# THE GATE. `gates/mixin_loss-gate.py`, 87 rows over three lanes, against
# `gates/mixin_loss-oracle.py`: a graph SIGNATURE, a CONST's PAYLOAD, or a FOLDED SHAPE.

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../tensor.bend as T
import ./op.bend as M
import ./op_arange.bend as AN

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

# `cross_entropy` -- op.py:1785-1810.
#     classes_dim = 0 if self.ndim == 1 else 1
#     if self.shape != Y.shape:
#       if self.shape[:cd] + self.shape[cd+1:] != Y.shape: raise RuntimeError(...)
#       Y = Y.unsqueeze(cd)._one_hot_along_dim(num_classes=self.shape[cd], dim=cd)
#     if label_smoothing > 0: Y = (1 - label_smoothing)*Y + label_smoothing / int(Y.shape[cd])
#     return -self.log_softmax(cd).mul(Y).sum(cd)._do_reduction(reduction)
# the two `if`s are VALUE choices between two tensors, so they are `H.if_lazy`.
# TODO(p3) op.py:1788  the shape-mismatch `raise RuntimeError` has no form here.
def ls_ce_one(+ar: O.Arena, +x: T.Tensor, +y: T.Tensor, +cd: U32, +dev: S.Dev) -> T.Tensor:
  +u = AN.an_unsqueeze(ar, y, False{}, cd)
  +n = M.mo_dim_at(F.folded(T.Tensor.ar(x)), T.Tensor.u(x), cd)
  AN.an_one_hot(T.Tensor.ar(u), u, False{}, cd, n, dev)

def ls_ce_y(+ar: O.Arena, +x: T.Tensor, +y: T.Tensor, +cd: U32, +dev: S.Dev) -> T.Tensor:
  H.if_lazy(&2, T.Tensor, F.eq_sints(M.mo_dims(F.folded(T.Tensor.ar(x)), T.Tensor.u(x)),
      M.mo_dims(F.folded(T.Tensor.ar(y)), T.Tensor.u(y))),
    u => M.mo_arena(ar, y),
    u => ls_ce_one(ar, x, y, cd, dev))

def ls_ce_sm.at(+ar: O.Arena, +t: T.Tensor, +cd: U32, +ls: F32) -> T.Tensor:
  +t2 = M.mo_arena(ar, t)
  +n = M.mo_dim_at(F.folded(ar), T.Tensor.u(t2), cd)
  +a = M.mo_bin(M.mo_const_t(t2, O.CFloat{F32.sub(1.0, ls)}), O.OpsMUL{}, t2)
  M.mo_bin(a, O.OpsADD{}, M.mo_const_t(a, O.CFloat{F32.div(ls, U32.to_f32(n))}))

def ls_ce_sm(+ar: O.Arena, +t: T.Tensor, +cd: U32, +ls: F32) -> T.Tensor:
  H.if_lazy(&2, T.Tensor, F32.is_gt(ls, 0.0), u => ls_ce_sm.at(ar, t, cd, ls), u => M.mo_arena(ar, t))

def ls_cross_entropy(r: LsRed, +ar: O.Arena, +x: T.Tensor, +y: T.Tensor, +ls: F32, +dev: S.Dev) -> T.Tensor:
  +cd = Bool.pick(U32, Nat.is_eq(M.mo_ndim(F.folded(T.Tensor.ar(x)), T.Tensor.u(x)), 1n), 0, 1)
  +y1 = ls_ce_y(ar, x, y, cd, dev)
  +y2 = ls_ce_sm(T.Tensor.ar(y1), y1, cd, ls)
  +axl: List<&2, U32> = [cd]
  +lp = M.mo_log_softmax(M.mo_arena(T.Tensor.ar(y2), x), axl)
  M.mo_neg(ls_do_reduction(r, M.mo_sum(False{}, M.mo_mul(lp, y2), axl)))

# `sparse_categorical_crossentropy` -- op.py:1758-1783, with `ignore_index = -1` and
# `label_smoothing = 0`, which is the arm this port has; a non-zero smoothing would take
# `log_probs.mean(-1)`, and `mean` is `mo_mean`, so the arm is one more `mo_bin`.
#     log_probs = self.log_softmax()
#     loss_mask = Y.ne(ignore_index)
#     y = Y.unsqueeze(-1)._one_hot_along_dim(self.shape[-1], dim=-1)
#     loss = (log_probs * y).sum(-1)
#     unreduced = loss_mask.where(loss, 0)
#     return -unreduced.sum() / loss_mask.sum() if reduction == "mean" else -unreduced._do_reduction(reduction)
#
# THE ARENA WALKS ONE BRANCH AT A TIME, and this is the whole of what is new here. Python
# builds `loss_mask` from `Y`, `y` from `Y`, and multiplies against `log_probs`, which is a
# THIRD branch; an arena is a chunked list, so an index from one branch names a different
# node in another. Every step below therefore re-wraps the older operand into the arena of
# the node built after it -- `mo_arena` -- and the order is Python's.
#
# TODO(p3) op.py:1769  `ignore_index` is a parameter here it is the ONE default, -1.
# TODO(p3) op.py:1772  the `label_smoothing > 0` arm adds `label_smoothing * log_probs.mean(-1)`
#   to a scaled `loss`; no row pins it.
# TODO(p3) op.py:1767  the `label_smoothing` range assert and the device-mismatch `raise` have
#   no form in Bend.
def ls_ignore() -> O.Const: O.CInt{H.i64_neg(True{}, H.i64_of_i32(1))}

def ls_sce_mask(+ar: O.Arena, +y: T.Tensor) -> T.Tensor:
  M.mo_neqc(M.mo_arena(ar, y), ls_ignore())

def ls_sce_one(+ar: O.Arena, +y: T.Tensor, +n: U32, +dev: S.Dev) -> T.Tensor:
  +u = AN.an_unsqueeze(ar, y, True{}, 1)
  AN.an_one_hot(T.Tensor.ar(u), u, True{}, 1, n, dev)

def ls_sce_mean(+u: T.Tensor, +mask: T.Tensor) -> T.Tensor:
  +num = M.mo_neg(M.mo_sum(False{}, u, M.mo_ax_all(u)))
  +den = M.mo_sum(False{}, M.mo_arena(T.Tensor.ar(num), mask), M.mo_ax_all(mask))
  M.mo_div(num, den)

# `-unreduced.sum() / loss_mask.sum() if reduction == "mean" else -unreduced._do_reduction
# (reduction)` -- op.py:1783. A `match` and not two `if_lazy` arms, because `r` would be
# read by both and a `Data` is linear.
def ls_sce_r(r: LsRed, +u: T.Tensor, +mask: T.Tensor) -> T.Tensor:
  match r:
    case LsMean{}: ls_sce_mean(u, mask)
    case LsNone{}: M.mo_neg(u)
    case LsSum{}: M.mo_neg(ls_do_reduction(r, u))

def ls_sce(r: LsRed, +ar: O.Arena, +x: T.Tensor, +y: T.Tensor, +dev: S.Dev) -> T.Tensor:
  +ax = M.mo_ax(True{}, x, 1)
  +lp = M.mo_log_softmax(M.mo_arena(ar, x), ax)
  +mask = ls_sce_mask(T.Tensor.ar(lp), y)
  +n = M.mo_dim_at(F.folded(T.Tensor.ar(lp)), T.Tensor.u(lp), M.mo_first(ax))
  +oh = ls_sce_one(T.Tensor.ar(mask), y, n, dev)
  +loss = M.mo_sum(False{}, M.mo_mul(lp, oh), ax)
  +un = M.mo_where(M.mo_arena(T.Tensor.ar(loss), mask), loss, M.mo_ki(0))
  ls_sce_r(r, un, M.mo_arena(T.Tensor.ar(un), mask))

# `nll_loss` -- op.py:1811-1832, with `weight = None` and `ignore_index = None`, so
# `weight = Y.const_like(1)` (a `CONST EXPAND`) and `masked_weight` is that tensor.
#
# TODO(p3) op.py:1819  a given `weight` takes `weight.gather(0, Y.flatten()).reshape(Y.shape)`.
# TODO(p3) op.py:1820  a given `ignore_index` multiplies the weight by `Y.ne(ignore_index)`.
def ls_nll_term(+ar: O.Arena, +lp: T.Tensor, +y: T.Tensor, +w: T.Tensor, +cd: U32,
    +dev: S.Dev) -> T.Tensor:
  +iy = AN.an_unsqueeze(ar, y, False{}, cd)
  +g = AN.an_gather(T.Tensor.ar(iy), lp, False{}, cd, iy, dev)
  M.mo_mul(M.mo_neg(M.mo_squeeze(g, cd)), w)

# `nll.sum() / masked_weight.sum()` -- op.py:1824. `w` is re-wrapped into `num`'s arena and
# NOT into `nll`'s, because `num`'s REDUCE already occupies the index `nll`'s arena would
# hand the weight's: the two sums then intern ONE node and `mo_div` reads its own numerator
# as the denominator, promoting nothing and printing 77 against CPython's 78.
def ls_nll_mean(+nll: T.Tensor, +w: T.Tensor) -> T.Tensor:
  +num = M.mo_sum(False{}, nll, M.mo_ax_all(nll))
  +den = M.mo_sum(False{}, M.mo_arena(T.Tensor.ar(num), w), M.mo_ax_all(w))
  M.mo_div(num, den)

def ls_nll_r(r: LsRed, +nll: T.Tensor, +w: T.Tensor) -> T.Tensor:
  match r:
    case LsMean{}: ls_nll_mean(nll, w)
    case LsNone{}: nll
    case LsSum{}: ls_do_reduction(r, nll)

def ls_nll(r: LsRed, +ar: O.Arena, +x: T.Tensor, +y: T.Tensor, +dev: S.Dev) -> T.Tensor:
  +cd = Bool.pick(U32, Nat.is_eq(M.mo_ndim(F.folded(T.Tensor.ar(x)), T.Tensor.u(x)), 1n), 0, 1)
  +w = M.mo_const_like(ar, y, M.mo_ki(1))
  ls_nll_r(r, ls_nll_term(T.Tensor.ar(w), x, y, w, cd, dev), w)
