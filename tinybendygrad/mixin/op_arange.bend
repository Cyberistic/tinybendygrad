# mixin/op_arange.bend -- the `mixin/op.py` methods whose bodies call `Tensor.arange`
# (op.py:166). `_one_hot_along_dim` (:1028) and `one_hot` (:1041) are ported here;
# `argmax` (:885), `argmin` (:909) and `gather` (:1046) are TODO at the foot.
#
# WHY THIS FILE AND NOT `mixin/op.bend`. `arange`'s port is `mixin/rand.bend`'s
# `op_arange`, and `rand.bend` imports `mixin/op.bend` -- so a call from `op.bend` is an
# import cycle, which Bend refuses (measured). This module is ABOVE both:
# `op <- movement <- rand <- op_arange`.
#
# WHY THE OTHER THREE ARE STILL NOT PORTED, MEASURED: the layer was the SMALLER blocker.
# All three REDUCE over an `arange`-derived tensor, and `fold.bend`'s `dt_shape` cannot
# answer an `arange`'s shape -- the port's `op_arange(4)` folds to `(1) u32` where CPython's
# `Tensor.arange(4)` is `(4) i32`, `MX.mxw_shrink`/`MX.mxw_permute` of a `(4,) f32` buffer
# fold to `void`, and `RD.op_cumalu(full, PK{4,4})` folds to `(1)`. `mo_max`'s `tn_rop`
# filters the reduced axes against a shape it cannot read and DROPS the REDUCE: a rank-2
# `argmax` prints 43 nodes against CPython's 46 and the missing three are
# `PERMUTE REDUCE MUL`. RANK 1 SURVIVES and that is the trap -- the same def would be
# right for one rank and silently wrong for the next.
#
# `dev: S.Dev` is a parameter because `arange` builds a `full` on a device, the same way
# `rand.bend` carries it. `+ar` is the arena for `mo_const_t`'s reason: it interns into
# the arena of the tensor it is GIVEN, so a stale operand overwrites a live node.

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../tensor.bend as T
import ./op.bend as MO
import ./rand.bend as RD

# `[1] * n` as shape CONSTs -- `_one_hot_along_dim`'s `(1,) * offset`.
def an_ones(n: Nat, +acc: List<&2, O.Const>) -> List<&2, O.Const>:
  match n:
    case 0n: acc
    case 1n+p: an_ones(p, List.append(&2, O.Const, acc, [MO.mo_ki(1)]))

# `unsqueeze(dim)` -- movement.py:301. `dim = self._resolve_dim(dim, extra=True)`, then
# `self.reshape(self.shape[:dim] + (1,) + self.shape[dim:])`; `extra` is what lets `dim` be
# `self.ndim`, which is what `one_hot`'s `self[..., None]` resolves `-1` to.
def an_unsq.go(+ds: List<&2, O.Sint>, +dim: U32, +i: U32, +acc: List<&2, O.Const>) -> List<&2, O.Const>:
  match ds:
    case Nil{}: Bool.pick(List<&2, O.Const>, U32.is_eq(i, dim), List.append(&2, O.Const, acc, [MO.mo_ki(1)]), acc)
    case d <> t: an_unsq.go(t, dim, U32.add(i, 1), Bool.pick(List<&2, O.Const>, U32.is_eq(i, dim),
      List.append(&2, O.Const, acc, [MO.mo_ki(1), MO.mo_ki(MO.mo_dim_u32(d))]),
      List.append(&2, O.Const, acc, [MO.mo_ki(MO.mo_dim_u32(d))])))

def an_unsqueeze(+ar: O.Arena, +t: T.Tensor, neg: Bool, +dim: U32) -> T.Tensor:
  +t2 = MO.mo_arena(ar, t)
  +fx = F.folded(T.Tensor.ar(t2))
  +nd = U32.from_nat(MO.mo_ndim(fx, T.Tensor.u(t2)))
  MO.mo_reshape(t2, an_unsq.go(MO.mo_dims(fx, T.Tensor.u(t2)), MO.mo_resolve(neg, dim, U32.add(nd, 1)), 0, Nil{}))

# `_one_hot_along_dim` -- op.py:1028-1030.
#     offset = self.ndim - self._resolve_dim(dim) - 1
#     return self.eq(self.arange(num_classes).reshape((num_classes,) + (1,) * offset))
# TODO(p3) op.py:1029  `dtypes.is_int(self.dtype)` is a `raise RuntimeError`, and Bend has
#   no exception: a float index tensor builds a graph instead of refusing.
def an_one_hot(+ar: O.Arena, +t: T.Tensor, +neg: Bool, +dim: U32, +num: U32, +dev: S.Dev) -> T.Tensor:
  +t2 = MO.mo_arena(ar, t)
  +nd = U32.from_nat(MO.mo_ndim(F.folded(T.Tensor.ar(t2)), T.Tensor.u(t2)))
  +off = U32.sub(U32.sub(nd, MO.mo_resolve(neg, dim, nd)), 1)
  +a = RD.op_arange(T.Tensor.ar(t2), num, dev)
  MO.mo_eq(t2, MO.mo_reshape(a, List.append(&2, O.Const, [MO.mo_ki(num)], an_ones(U32.to_nat(off), Nil{}))))

# `one_hot` -- op.py:1041. `self[..., None]._one_hot_along_dim(num_classes).where(1, 0)`.
# TODO(p3) op.py:1042  the `dtypes.is_int` and `num_classes < 0` raises have no form here.
def an_one_hot_t(+ar: O.Arena, +t: T.Tensor, +num: U32, +dev: S.Dev) -> T.Tensor:
  +u = an_unsqueeze(ar, t, True{}, 1)
  +oh = an_one_hot(T.Tensor.ar(u), u, True{}, 1, num, dev)
  MO.mo_where(oh, MO.mo_const_t(oh, MO.mo_ki(1)), MO.mo_ki(0))

# TODO(p3) mixin/op.py:885 `argmax` -- 1:1 body:
#     if axis is None: return self.flatten().argmax(0)
#     m = self.eq(self.max(axis=axis, keepdim=True))
#     idx = m * self.arange(self.shape[axis], 0, -1).reshape(self.shape[axis], *[1]*(self.ndim-axis-1))
#     return (self.shape[axis] - idx.max(axis=axis, keepdim=keepdim)).cast(dtypes.int32)
#   BLOCKED ON THE FOLD, not on this layer: `idx.max` is a REDUCE whose axes `tn_rop`
#   filters against a shape `fold.bend` cannot read -- see the header.
# TODO(p3) mixin/op.py:909 `argmin` -- `self._inverse().argmax(...)`, so the same block.
# TODO(p3) mixin/op.py:1046 `gather` -- the same block through `sum(-1)` and `unsqueeze`/
#   `transpose`/`shrink_to` over a rank-2 index; its three preconditions are a `raise` and
#   an `assert` with no form here.
