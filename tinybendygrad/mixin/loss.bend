
import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../tensor.bend as T
import ./op.bend as M
import ./op_arange.bend as AN

type LsRed is Data:
  LsNone{}
  LsSum{}
  LsMean{}

# `_do_reduction` -- op.py:1725-1729.
def ls_do_reduction(r: LsRed, +t: T.Tensor) -> T.Tensor:
  match r:
    case LsNone{}: t
    case LsSum{}: M.mo_sum(False{}, t, M.mo_ax_all(t))
    case LsMean{}: M.mo_mean(False{}, t, M.mo_ax_all(t))

# `1 - t` -- op.py:1731's `(1-Y)` and `(1-self)`.
def ls_one_minus(+ar: O.Arena, +t: T.Tensor) -> T.Tensor:
  +t2 = M.mo_arena(ar, t)
  +c1 = M.mo_const_t(t2, O.CFloat{1.0})
  M.mo_sub(c1, M.mo_arena(T.Tensor.ar(c1), t2))

# `(-Y*self.log() - (1-Y)*(1-self).log())` -- op.py:1743, the unreduced half.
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
def ls_bce_logits(r: LsRed, +pw: Maybe<&2, T.Tensor>, +x: T.Tensor, +y: T.Tensor) -> T.Tensor:
  +lp = M.mo_logsigmoid(x)
  +l1 = M.mo_logsigmoid(M.mo_neg(x))
  +w = H.if_lazy(&2, T.Tensor, Maybe.is_some(&2, T.Tensor, pw),
    u => Maybe.default(&2, T.Tensor, pw, y), u => M.mo_const_t(y, M.mo_ki(1)))
  +a = M.mo_mul(M.mo_mul(w, y), lp)
  +b = M.mo_mul(ls_one_minus(T.Tensor.ar(a), y), l1)
  ls_do_reduction(r, M.mo_neg(M.mo_add(a, b)))

# `cross_entropy` -- op.py:1785-1810.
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

# (reduction)` -- op.py:1783. A `match` and not two `if_lazy` arms, because `r` would be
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
def ls_nll_term(+ar: O.Arena, +lp: T.Tensor, +y: T.Tensor, +w: T.Tensor, +cd: U32,
    +dev: S.Dev) -> T.Tensor:
  +iy = AN.an_unsqueeze(ar, y, False{}, cd)
  +g = AN.an_gather(T.Tensor.ar(iy), lp, False{}, cd, iy, dev)
  M.mo_mul(M.mo_neg(M.mo_squeeze(g, cd)), w)

# `nll.sum() / masked_weight.sum()` -- op.py:1824. `w` is re-wrapped into `num`'s arena and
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
