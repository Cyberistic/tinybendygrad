#   HERE     `rc_rop` (the abstract `_rop`, reduce.py:10), `rc_sum_dt`/`rc_prod_dt`

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../uop/weak.bend as W
import ./../tensor.bend as T
import ./dtype.bend as D
import ./elementwise.bend as E
import ./op.bend as M

# `rc_axs` -- reduce.py:15, the `Sequence[int]` arm.

type Ax is Data:
  Ax{neg: Bool, dim: U32}

def Ax.neg(a: Ax) -> Bool:
  match a:
    case Ax{neg, dim}: neg

def Ax.dim(a: Ax) -> U32:
  match a:
    case Ax{neg, dim}: dim

def rc_axs.go(+td: U32, xs: List<&2, Ax>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case +a <> t: rc_axs.go(td, t, List.append(&2, U32, acc,
      [M.mo_resolve(Ax.neg(a), Ax.dim(a), td)]))

# `total = self.ndim` is `_resolve_dim`'s `extra=0` total (movement.py:82), so it is
def rc_axs(+t: T.Tensor, xs: List<&2, Ax>) -> List<&2, U32>:
  rc_axs.go(U32.from_nat(M.mo_ndim(F.folded(T.Tensor.ar(t)), T.Tensor.u(t))), xs, Nil{})

# `rc_sum_dt` -- reduce.py:44-45 with `dtype` GIVEN.

def rc_sum_dt(+t: T.Tensor, dt: S.Dt, kd: Bool, +axis: List<&2, U32>) -> T.Tensor:
  M.mo_reduce(kd, M.mo_cast_t(t, dt), O.OpsADD{}, axis)

# `rc_prod_dt` -- reduce.py:71, `self.cast(dtype if dtype is not None else
def rc_prod_dt(+t: T.Tensor, dt: S.Dt, kd: Bool, +axis: List<&2, U32>) -> T.Tensor:
  M.mo_reduce(kd, M.mo_cast_t(t, dt), O.OpsMUL{}, axis)

# `rc_any` -- reduce.py:116. `return self.bool().max(axis, keepdim)`.

def rc_any(kd: Bool, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  M.mo_max(kd, M.mo_cast_t(t, S.boolean()), axis)

# `rc_all` -- reduce.py:138. `return self.bool().prod(axis, keepdim)`. `prod` is
def rc_all(kd: Bool, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  M.mo_prod(kd, M.mo_cast_t(t, S.boolean()), axis)

# `_rop` -- reduce.py:10-11. `raise NotImplementedError`: a DECLARATION, not a
def rc_rop(+ar: O.Arena, self: U32, op: O.Op, +axis: List<&2, U32>) -> O.Found:
  T.tn_rop(ar, self, op, axis)

type RcRed is Data:
  RcRed{ok: Bool, op: O.Op, n: U32}

def rc_b1d() -> T.Tensor:
  +b = M.mo_buf4(O.Arena.empty(), S.boolean())
  T.tn_wrap_uop(O.Found.ar(b), O.Found.i(b))

# the fixture for `reduce.py:16`'s `if self.ndim == 0: axis = ()` -- which
def rc_z0() -> T.Tensor:
  +x = M.mo_fx1d()
  +c = M.mo_const_t(x, O.CFloat{7.0})
  c

# for the reduce over a NON-REDUCE axis: `ops.py:657`'s `resolve(self.shape[x]
def rc_14() -> T.Tensor:
  +x = M.mo_fx1d()
  +r = T.tn_mop(T.Tensor.ar(x), T.Tensor.u(x), O.OpsRESHAPE{}, T.ADims{[M.mo_ki(1), M.mo_ki(4)]})
  T.tn_new(O.Found.ar(r), O.Found.i(r))


