# (op.py:166): `argmax` (:885), `argmin` (:909), `_one_hot_along_dim` (:1028), `one_hot`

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
# `unsqueeze(dim)` -- movement.py:301. `dim = self._resolve_dim(dim, extra=True)`, then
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
def an_zero.go(+ds: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ds:
    case Nil{}: acc
    case d <> t: an_zero.go(t, List.append(&2, U32, acc, [0]))

def an_shrink(+ar: O.Arena, +t: T.Tensor, +ds: List<&2, U32>) -> T.Tensor:
  MX.mxw_shrink(MO.mo_arena(ar, t), an_zero.go(ds, Nil{}), ds)

# `flatten()` -- movement.py:352. `self.reshape((prod(self.shape),))`.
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
# `argmin` -- op.py:909. `self._inverse().argmax(axis=axis, keepdim=keepdim)`, and `_inverse`
# `_one_hot_along_dim` -- op.py:1028-1030.
def an_one_hot(+ar: O.Arena, +t: T.Tensor, +neg: Bool, +dim: U32, +num: U32, +dev: S.Dev) -> T.Tensor:
  +t2 = MO.mo_arena(ar, t)
  +nd = U32.from_nat(MO.mo_ndim(F.folded(T.Tensor.ar(t2)), T.Tensor.u(t2)))
  +off = U32.sub(U32.sub(nd, MO.mo_resolve(neg, dim, nd)), 1)
  +a = an_arange(T.Tensor.ar(t2), num, dev)
  MO.mo_eq(t2, MO.mo_reshape(a, List.append(&2, O.Const, [MO.mo_ki(num)], an_ones(U32.to_nat(off), Nil{}))))

# `one_hot` -- op.py:1041. `self[..., None]._one_hot_along_dim(num_classes).where(1, 0)`.
# `gather` -- op.py:1046-1073.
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
