# mixin/op_arange.bend -- the `mixin/op.py` methods whose bodies call `Tensor.arange`
# (op.py:166): `argmax` (:885), `argmin` (:909), `_one_hot_along_dim` (:1028), `one_hot`
# (:1041) and `gather` (:1046).
#
# WHY THIS FILE AND NOT `mixin/op.bend`. `arange`'s port is `mixin/rand.bend`'s
# `op_arange`/`op_arange_neg`, and `rand.bend` imports `mixin/op.bend` -- so a call from
# `op.bend` is an import cycle, which Bend refuses (measured). This module is ABOVE both:
# `op <- movement <- rand <- op_arange`.
#
# TWO CONVENTIONS COPIED, NOT INVENTED. `dev: S.Dev` is a parameter because `arange` builds
# a `full` on a device (`rand.bend` has it that way), and every def takes the arena
# explicitly for `mo_isfinite`'s reason: `mo_const_t`/`mo_cast_t` intern into the arena of
# the tensor they are GIVEN, so a stale operand silently overwrites a live node.

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../uop/weak.bend as W
import ./../tensor.bend as T
import ./op.bend as MO
import ./movement.bend as MX
import ./rand.bend as RD

# `arange(n)` -- op.py:187-195 with `start=0`, `step=1` and `dtype=None`, so
# `dt = commit_int(0, n-1)` and `acc_dtype = dt`. CPython's committed dtype is `int32` for
# every `n` that fits, and the accumulator and the cast-back are both in it.
# `rand.bend`'s `op_arange` is the SAME recipe for `dtype` GIVEN as `u32` -- the one arm
# `random_bits` calls -- so calling it here would put a `CAST` on every `eq` below.
# TODO(p3) op.py:190  `commit_int(lo, hi)` is not called: `int32` is hard-coded, and it is
#   wrong for `n > 2**31` (the same TODO `rand.bend` carries on its own arm).
def an_arange(+ar: O.Arena, n: U32, +dev: S.Dev) -> T.Tensor:
  +q: RD.U1 = RD.U1{n}
  RD.op_arange.put(MO.mo_ki(4294967295), S.int32(), ar,
    RD.op_arange.full(ar, q, dev, MO.mo_ki(1), S.int32()), q)

# `[1] * n` as shape CONSTs -- `_one_hot_along_dim`'s `(1,) * offset`.
def an_ones(n: Nat, +acc: List<&2, O.Const>) -> List<&2, O.Const>:
  match n:
    case 0n: acc
    case 1n+p: an_ones(p, List.append(&2, O.Const, acc, [MO.mo_ki(1)]))

# `argmax`'s `(self.shape[axis], *[1] * (self.ndim - axis - 1))` -- `ndim - axis` entries.
def an_rs(+ds: List<&2, O.Sint>, ax: U32, n: U32) -> List<&2, O.Const>:
  List.append(&2, O.Const, [MO.mo_ki(n)],
    an_ones(U32.to_nat(U32.sub(U32.sub(U32.from_nat(List.length(&2, O.Sint, ds)), ax), 1)), Nil{}))

# `unsqueeze(dim)` -- movement.py:301. `dim = self._resolve_dim(dim, extra=True)`, then
# `self.reshape(self.shape[:dim] + (1,) + self.shape[dim:])`; `extra` is what lets `dim` be
# `self.ndim`, which is what `-1` resolves to.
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

# `transpose(dim0, dim1)` -- movement.py:214. `order = list(range(ndim))`, swap the two
# entries, `self.permute(order)`; `MX.mxw_permute` folds the identity order as `_mop` does.
def an_tr.go(+xs: List<&2, U32>, +d0: U32, +d1: U32, +i: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t: an_tr.go(t, d0, d1, U32.add(i, 1), List.append(&2, U32, acc, [Bool.pick(U32,
      U32.is_eq(i, d0), d1, Bool.pick(U32, U32.is_eq(i, d1), d0, x))]))

def an_transpose(+ar: O.Arena, +t: T.Tensor, +d0: U32, +d1: U32) -> T.Tensor:
  +t2 = MO.mo_arena(ar, t)
  +nd = U32.from_nat(MO.mo_ndim(F.folded(T.Tensor.ar(t2)), T.Tensor.u(t2)))
  MX.mxw_permute(t2, an_tr.go(MO.mo_range(U32.to_nat(nd)), d0, d1, 0, Nil{}))

# `shrink_to(shape)` -- movement.py:186. A `None` entry is `(0, self.shape[d])`, the same
# size, which `mxw_shrink`'s identity test folds; the offsets are all 0.
def an_zero.go(+ds: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ds:
    case Nil{}: acc
    case d <> t: an_zero.go(t, List.append(&2, U32, acc, [0]))

def an_shrink(+ar: O.Arena, +t: T.Tensor, +ds: List<&2, U32>) -> T.Tensor:
  MX.mxw_shrink(MO.mo_arena(ar, t), an_zero.go(ds, Nil{}), ds)

# `flatten()` -- movement.py:352. `self.reshape((prod(self.shape),))`.
def an_flatten(+ar: O.Arena, +t: T.Tensor) -> T.Tensor:
  MX.mxw_reshape(MO.mo_arena(ar, t), [MO.mo_numel(t)])

# `gather`'s shrink target: `index.shape[d]` for every `d != dim`, and `self.shape[dim]` --
# a `None` entry in `shrink_to`, i.e. the full size, is the SOURCE's own dim.
def an_tgt.go(+ts: List<&2, O.Sint>, +js: List<&2, O.Sint>, +ax: U32, +i: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match ts:
    case Nil{}: acc
    case d <> ts2:
      match js:
        case j <> js2: an_tgt.go(ts2, js2, ax, U32.add(i, 1), List.append(&2, U32, acc, [Bool.pick(U32,
          U32.is_eq(i, ax), MO.mo_dim_u32(d), MO.mo_dim_u32(j))]))
        case Nil{}: acc

def an_tgt(+t: T.Tensor, +index: T.Tensor, ax: U32) -> List<&2, U32>:
  an_tgt.go(MO.mo_dims(F.folded(T.Tensor.ar(t)), T.Tensor.u(t)),
    MO.mo_dims(F.folded(T.Tensor.ar(index)), T.Tensor.u(index)), ax, 0, Nil{})

# `argmax` -- op.py:885-906.
#     if axis is None: return self.flatten().argmax(0)
#     axis = self._resolve_dim(axis)
#     m = self.eq(self.max(axis=axis, keepdim=True))
#     idx = m * self.arange(self.shape[axis], 0, -1).reshape(self.shape[axis], *[1]*(self.ndim-axis-1))
#     return (self.shape[axis] - idx.max(axis=axis, keepdim=keepdim)).cast(dtypes.int32)
# `arange(n, 0, -1)` is `[n, n-1, ..., 1]`, so `idx[j]` is `n - j` where `j` is a maximum and
# 0 elsewhere, and `idx.max` picks the LARGEST `n - j` -- the FIRST occurrence.
def an_argmax.at(kd: Bool, +ar: O.Arena, +t: T.Tensor, +axl: List<&2, U32>, +dev: S.Dev) -> T.Tensor:
  +t2 = MO.mo_arena(ar, t)
  +ax = MO.mo_first(axl)
  +n = MO.mo_dim_at(F.folded(T.Tensor.ar(t2)), T.Tensor.u(t2), ax)
  +m = MO.mo_eq(t2, MO.mo_max(True{}, t2, axl))
  +a = RD.op_arange_neg(T.Tensor.ar(m), n, dev)
  +rs = MO.mo_reshape(a, an_rs(MO.mo_dims(F.folded(T.Tensor.ar(t2)), T.Tensor.u(t2)), ax, n))
  +idx = MO.mo_mul(m, rs)
  +imx = MO.mo_max(kd, idx, axl)
  MO.mo_cast_t(MO.mo_sub(MO.mo_const_t(imx, MO.mo_ki(n)), imx), S.int32())

# `axis is None` is the `flatten().argmax(0)` arm -- the same four steps on a rank-1 source.
# The axis is `(neg, magnitude)` because `_resolve_dim` reads the sign and a `Maybe` cannot
# hold a negative `U32`.
def an_argmax.flat(+kd: Bool, +ar: O.Arena, +t: T.Tensor, +dev: S.Dev) -> T.Tensor:
  +f = an_flatten(ar, t)
  an_argmax.at(kd, T.Tensor.ar(f), f, [0], dev)

def an_argmax(+kd: Bool, +ar: O.Arena, +t: T.Tensor, +neg: Bool, +axis: Maybe<&2, U32>, +dev: S.Dev) -> T.Tensor:
  H.if_lazy(&2, T.Tensor, Maybe.is_none(&2, U32, axis),
    u => an_argmax.flat(kd, ar, t, dev),
    u => an_argmax.at(kd, ar, t, MO.mo_ax(neg, MO.mo_arena(ar, t), Maybe.default(&2, U32, axis, 0)), dev))

# `argmin` -- op.py:909. `self._inverse().argmax(axis=axis, keepdim=keepdim)`, and `_inverse`
# (elementwise.py:391) is `-self` for a float source and `~self` for an int one.
def an_argmin(kd: Bool, +ar: O.Arena, +t: T.Tensor, neg: Bool, +axis: Maybe<&2, U32>, +dev: S.Dev) -> T.Tensor:
  +n = MO.mo_inverse(S.Dt.is_float(W.wk_dt(F.folded(T.Tensor.ar(t)), T.Tensor.u(t))), MO.mo_arena(ar, t))
  an_argmax(kd, T.Tensor.ar(n), n, neg, axis, dev)

# `_one_hot_along_dim` -- op.py:1028-1030.
#     offset = self.ndim - self._resolve_dim(dim) - 1
#     return self.eq(self.arange(num_classes).reshape((num_classes,) + (1,) * offset))
# TODO(p3) op.py:1029  `dtypes.is_int(self.dtype)` is a `raise RuntimeError`, and Bend has
#   no exception: a float index tensor builds a graph instead of refusing.
def an_one_hot(+ar: O.Arena, +t: T.Tensor, +neg: Bool, +dim: U32, +num: U32, +dev: S.Dev) -> T.Tensor:
  +t2 = MO.mo_arena(ar, t)
  +nd = U32.from_nat(MO.mo_ndim(F.folded(T.Tensor.ar(t2)), T.Tensor.u(t2)))
  +off = U32.sub(U32.sub(nd, MO.mo_resolve(neg, dim, nd)), 1)
  +a = an_arange(T.Tensor.ar(t2), num, dev)
  MO.mo_eq(t2, MO.mo_reshape(a, List.append(&2, O.Const, [MO.mo_ki(num)], an_ones(U32.to_nat(off), Nil{}))))

# `one_hot` -- op.py:1041. `self[..., None]._one_hot_along_dim(num_classes).where(1, 0)`.
# TODO(p3) op.py:1042  the `dtypes.is_int` and `num_classes < 0` raises have no form here.
def an_one_hot_t(+ar: O.Arena, +t: T.Tensor, +num: U32, +dev: S.Dev) -> T.Tensor:
  +u = an_unsqueeze(ar, t, True{}, 1)
  +oh = an_one_hot(T.Tensor.ar(u), u, True{}, 1, num, dev)
  MO.mo_where(oh, MO.mo_const_t(oh, MO.mo_ki(1)), MO.mo_ki(0))

# `gather` -- op.py:1046-1073.
#     x = self.shrink_to(tuple(i if d != dim else None for d,i in enumerate(index.shape)))
#             .unsqueeze(-1).transpose(-1, dim)
#     return (index.unsqueeze(-1)._one_hot_along_dim(self.shape[dim]).where(x, 0)).sum(-1, dtype=self.dtype)
# TODO(p3) op.py:1057  the three preconditions -- same device, `index.ndim == self.ndim`, and
#   `self.shape[d] >= index.shape[d]` for `d != dim` -- are a `raise` and an `assert`.
# TODO(p3) op.py:1073  `sum(-1, dtype=self.dtype)`'s dtype is GIVEN, so a half/bfloat16/fp8
#   source accumulates in its own dtype upstream and in `sum_acc_dtype` here (`mo_sum`'s arm).
def an_gather(+ar: O.Arena, +t: T.Tensor, neg: Bool, +dim: U32, +index: T.Tensor, +dev: S.Dev) -> T.Tensor:
  +t2 = MO.mo_arena(ar, t)
  +i2 = MO.mo_arena(ar, index)
  +ax = MO.mo_first(MO.mo_ax(neg, t2, dim))
  +x0 = an_shrink(T.Tensor.ar(t2), t2, an_tgt(t2, i2, ax))
  +x1 = an_unsqueeze(T.Tensor.ar(x0), x0, True{}, 1)
  +x2 = an_transpose(T.Tensor.ar(x1), x1, U32.sub(U32.from_nat(MO.mo_ndim(F.folded(T.Tensor.ar(x1)), T.Tensor.u(x1))), 1), ax)
  +iu = an_unsqueeze(T.Tensor.ar(x2), i2, True{}, 1)
  +n = MO.mo_dim_at(F.folded(T.Tensor.ar(t2)), T.Tensor.u(t2), ax)
  +oh = an_one_hot(T.Tensor.ar(iu), iu, True{}, 1, n, dev)
  +w = MO.mo_where(oh, x2, MO.mo_ki(0))
  MO.mo_sum(False{}, w, MO.mo_ax(True{}, w, 1))
