
# op.py:997, A DEF BOUNDARY, SO NOTHING IS PORTED TWICE.

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../uop/weak.bend as W
import ./../tensor.bend as T
import ./dtype.bend as D
import ./elementwise.bend as E


def mo_dt(+fx: F.Folded, i: U32) -> S.Dt:
  Maybe.default(&2, S.Dt, F.fold.dt(F.Folded.ar(fx), F.Folded.t(fx), i), S.void())

def mo_dims.put(m: Maybe<&2, List<&2, O.Sint>>) -> List<&2, O.Sint>:
  match m:
    case Some{ds}: ds
    case _: Nil{}

def mo_dims.of(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> List<&2, O.Sint>:
  match m:
    case Some{ds}: mo_dims.put(ds)
    case _: Nil{}

def mo_dims(+fx: F.Folded, i: U32) -> List<&2, O.Sint>:
  mo_dims.of(F.fold.shape(F.Folded.ar(fx), F.Folded.t(fx), i))

# `self.ndim` (mixin/movement.py:599) -- `len(self.shape)`.
def mo_ndim(+fx: F.Folded, i: U32) -> Nat:
  List.length(&2, O.Sint, mo_dims(fx, i))

# `self.shape[k]` (mixin/movement.py:18) for a CONCRETE dim. `O.SI` is the image
def mo_dim_u32(d: O.Sint) -> U32:
  match d:
    case O.SI{i}: H.lo32(i)
    case _: 0

def mo_dim_at(+fx: F.Folded, +i: U32, k: U32) -> U32:
  mo_dim_u32(Maybe.default(&2, O.Sint, List.get(&2, O.Sint, mo_dims(fx, i), U32.to_nat(k)), F.sint_of(1)))

# NEGATIVE AXIS (UPSTREAM'S `_resolve_dim`, reduce.py:15), AND `mo_range` BUILDS
def mo_at(+ds: List<&2, O.Sint>, +n: U32) -> U32:
  U32.sub(n, U32.from_nat(List.length(&2, O.Sint, ds)))

# `tuple(range(n))` -- `permute`'s identity test (movement.py:214) and
def mo_range.go(n: Nat, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: mo_range.go(p, List.append(&2, U32, acc, [U32.from_nat(List.length(&2, U32, acc))]))

def mo_range(n: Nat) -> List<&2, U32>: mo_range.go(n, Nil{})

# THE CONSTS. `UOp.const` (ops.py:630) is a BARE CONST here because `dtypes.from_py`

def mo_ki(n: U32) -> O.Const: O.CInt{H.i64_of_i32(n)}

def mo_const_t(+t: T.Tensor, v: O.Const) -> T.Tensor:
  +f = O.UOp.new(T.Tensor.ar(t), O.OpsCONST{}, Nil{}, O.APy{v}, O.TNone{})
  T.tn_new(O.Found.ar(f), O.Found.i(f))

def mo_cast_in(+fx: F.Folded, +t: T.Tensor, +dt: S.Dt) -> T.Tensor:
  +f = W.wk_cast_at(fx, T.Tensor.u(t), dt)
  T.tn_new(O.Found.ar(f), O.Found.i(f))

def mo_cast_t(+t: T.Tensor, +dt: S.Dt) -> T.Tensor:
  mo_cast_in(F.folded(T.Tensor.ar(t)), t, dt)

# the I64 inside a shape CONST, which is what a `Sint` index is built from.
def mo_c_i64(v: O.Const) -> H.I64:
  match v:
    case O.CInt{i}: i
    case _: H.i64_of_i32(1)

# `1/math.log(2)` and `math.log(2)` -- elementwise.py:695 and :830. Both are the
def mo_log2e() -> F32: 1.4426950408889634
def mo_ln2() -> F32: 0.6931471805599453

# `float("inf")` and `float("-inf")` -- elementwise.py:613. `F32.mul(1e30, 1e30)`
def mo_inf() -> F32: F32.mul(1.0e30, 1.0e30)
def mo_neginf() -> F32: F32.neg(mo_inf())

# `self.const_like(v)` (mixin/creation.py:14) is a bare CONST here for the same reason,
def mo_commit_dt(+fx: F.Folded, +t: T.Tensor) -> S.Dt:
  Maybe.default(&1, S.Dt, D.commit_dtype(mo_dt(fx, T.Tensor.u(t)), None{}, None{}, S.int32()),
    mo_dt(fx, T.Tensor.u(t)))

# `sum_acc_dtype` -- tinygrad/dtype.py:213. The float arm reads `getenv("SUM_DTYPE",
def mo_sum_acc.cls(cls: S.Cls, +dt: S.Dt) -> S.Dt:
  match cls:
    case S.CUint{}: F.least_upper.of(dt, S.uint32())
    case S.CSint{}: F.least_upper.of(dt, S.int32())
    case S.CBool{}: F.least_upper.of(dt, S.int32())
    case _: F.least_upper.of(dt, S.single())

def mo_sum_acc(+dt: S.Dt) -> S.Dt: mo_sum_acc.cls(S.Dt.cls(dt), dt)

# `dtypes.f16 | bfloat16 | *fp8s` -- reduce.py:45's trailing cast test. The fp8
def mo_downcast(+dt: S.Dt) -> Bool:
  Bool.or(D.md_dt_eq(dt, S.half()), Bool.or(D.md_dt_eq(dt, S.bfloat16()), U32.is_eq(S.Dt.bits(dt), 8)))

# `promote` -- elementwise.py:29-33, and it is HERE rather than `E.ew_promote`

def mo_weakconst.cls(cls: S.Cls, +isc: Bool) -> Bool:
  match cls:
    case S.CWeakInt{}: isc
    case S.CWeakFloat{}: isc
    case _: False{}

def mo_weakconst(+fx: F.Folded, +t: T.Tensor) -> Bool:
  mo_weakconst.cls(S.Dt.cls(W.wk_dt(fx, T.Tensor.u(t))), E.ew_is_const(fx, E.ew_base(fx, T.Tensor.u(t))))

def mo_arena(+ar: O.Arena, +t: T.Tensor) -> T.Tensor: T.tn_new(ar, T.Tensor.u(t))

def mo_remint.at(same: Bool, +fx: F.Folded, +t: T.Tensor, +wd: S.Dt) -> T.Tensor:
  match same:
    case True{}: mo_arena(F.Folded.ar(fx), t)
    case _: +f = E.ew_remint(4n, F.Folded.ar(fx), T.Tensor.u(t), wd)
             T.tn_new(O.Found.ar(f), O.Found.i(f))

def mo_remint(+fx: F.Folded, +t: T.Tensor, +wd: S.Dt) -> T.Tensor:
  mo_remint.at(D.md_dt_eq(W.wk_dt(fx, T.Tensor.u(t)), wd), fx, t, wd)

def mo_promote.at(inv: Bool, wc: Bool, same: Bool, +fx: F.Folded, +t: T.Tensor, od: S.Dt, +wd: S.Dt) -> T.Tensor:
  match inv wc:
    case True{}  _       : mo_arena(F.Folded.ar(fx), t)
    case False{} True{}  : mo_remint.at(same, fx, t, wd)
    case False{} False{} : mo_cast_in(fx, t, od)

def mo_promote(+fx: F.Folded, +t: T.Tensor, +od: S.Dt) -> T.Tensor:
  +wd = W.weak_dtype(od)
  mo_promote.at(F.is_invalid(F.Folded.ar(fx), T.Tensor.u(t)), mo_weakconst(fx, t),
    D.md_dt_eq(W.wk_dt(fx, T.Tensor.u(t)), wd), fx, t, od, wd)

# `_broadcasted` (elementwise.py:24-34) and `_binop` (:36), hoisted because W9 took
def mo_alu2(+ar: O.Arena, lhs: U32, op: O.Op, rhs: U32) -> T.Tensor:
  +f = O.UOp.new(ar, op, [lhs, rhs], O.ANone{}, O.TNone{})
  T.tn_new(O.Found.ar(f), O.Found.i(f))

def mo_alu3(+ar: O.Arena, c: U32, op: O.Op, x: U32, y: U32) -> T.Tensor:
  +f = O.UOp.new(ar, op, [c, x, y], O.ANone{}, O.TNone{})
  T.tn_new(O.Found.ar(f), O.Found.i(f))

def mo_bin_out(+fx: F.Folded, +t: T.Tensor, +y: T.Tensor) -> S.Dt:
  F.least_upper.of(W.wk_dt(fx, T.Tensor.u(t)), W.wk_dt(fx, T.Tensor.u(y)))

# `lhs.alu(op, rhs)` is `UOp(op, src=(self, *src))` (tensor.py:116, ops.py:627), so
def mo_bin(+t: T.Tensor, op: O.Op, +y: T.Tensor) -> T.Tensor:
  +m = O.Merge.go(O.Arena.flat(T.Tensor.ar(y)), T.Tensor.ar(t), Nil{})
  +y2 = T.tn_new(O.Merge.ar(m), Maybe.default(&2, U32, List.get(&2, U32, O.Merge.map(m), U32.to_nat(T.Tensor.u(y))), 0))
  +fx = F.folded(O.Merge.ar(m))
  +od = mo_bin_out(fx, t, y2)
  +l = mo_promote(fx, t, od)
  +r = mo_promote(F.folded(T.Tensor.ar(l)), y2, od)
  mo_alu2(T.Tensor.ar(r), T.Tensor.u(l), op, T.Tensor.u(r))

# `div`. `mo_bin` IS `_binop` (elementwise.py:36) -- promote both, then `alu` -- and
def mo_alu(+t: T.Tensor, op: O.Op, +y: T.Tensor) -> T.Tensor:
  +m = O.Merge.go(O.Arena.flat(T.Tensor.ar(y)), T.Tensor.ar(t), Nil{})
  +y2 = T.tn_new(O.Merge.ar(m), Maybe.default(&2, U32, List.get(&2, U32, O.Merge.map(m), U32.to_nat(T.Tensor.u(y))), 0))
  +fx = F.folded(O.Merge.ar(m))
  +l = mo_promote(fx, t, mo_bin_out(fx, t, y2))
  mo_alu2(T.Tensor.ar(l), T.Tensor.u(l), op, T.Tensor.u(y2))

# the pre-remint arena), so every `x * (-1)` -- `neg` (elementwise.py:82), and therefore
def mo_bin_c(+t: T.Tensor, op: O.Op, v: O.Const) -> T.Tensor:
  mo_bin(t, op, mo_const_t(t, v))

# `neg` (elementwise.py:82) -- `self * (-1)`, and the `-1` is the two's complement pair
def mo_neg(+t: T.Tensor) -> T.Tensor: mo_bin_c(t, O.OpsMUL{}, mo_ki(4294967295))

def mo_or(+t: T.Tensor, +y: T.Tensor) -> T.Tensor: mo_bin(t, O.OpsOR{}, y)
def mo_and(+t: T.Tensor, +y: T.Tensor) -> T.Tensor: mo_bin(t, O.OpsAND{}, y)
def mo_add(+t: T.Tensor, +y: T.Tensor) -> T.Tensor: mo_bin(t, O.OpsADD{}, y)
def mo_mul(+t: T.Tensor, +y: T.Tensor) -> T.Tensor: mo_bin(t, O.OpsMUL{}, y)
def mo_maxc(+t: T.Tensor, f: F32) -> T.Tensor: mo_bin_c(t, O.OpsMAX{}, O.CFloat{f})

# `tinygrad/mixin/elementwise.py:49-57`   `logical_not` IS
def mo_eq(+t: T.Tensor, +y: T.Tensor) -> T.Tensor: mo_bin(t, O.OpsCMPEQ{}, y)
def mo_eqc(+t: T.Tensor, v: O.Const) -> T.Tensor: mo_bin_c(t, O.OpsCMPEQ{}, v)

# `logical_not` -- `self.cast(dtypes.bool).eq(False)` (`elementwise.py:57`) -- IS
def mo_notb(+t: T.Tensor) -> T.Tensor: mo_eqc(mo_cast_t(t, S.boolean()), O.CBool{False{}})

def mo_neq(+t: T.Tensor, +y: T.Tensor) -> T.Tensor: mo_notb(mo_eq(t, y))
def mo_neqc(+t: T.Tensor, v: O.Const) -> T.Tensor: mo_notb(mo_eqc(t, v))

# `sub` -- elementwise.py:121-123. `a, b = self._broadcasted(x, reverse)` and then
def mo_sub(+t: T.Tensor, +y: T.Tensor) -> T.Tensor:
  +od = mo_bin_out(F.folded(T.Tensor.ar(y)), t, y)
  +a = mo_promote(F.folded(T.Tensor.ar(y)), t, od)
  +b = mo_neg(mo_promote(F.folded(T.Tensor.ar(y)), y, od))
  mo_alu2(T.Tensor.ar(b), T.Tensor.u(a), O.OpsADD{}, T.Tensor.u(b))

# `where(x, y)` -- elementwise.py:436-437. `x, y = self.ufix(x)._broadcasted(y)` and
def mo_where(+t: T.Tensor, +x: T.Tensor, v: O.Const) -> T.Tensor:
  +k = mo_const_t(t, v)
  +b = mo_promote(F.folded(T.Tensor.ar(k)), k, mo_bin_out(F.folded(T.Tensor.ar(k)), x, k))
  mo_alu3(T.Tensor.ar(b), T.Tensor.u(t), O.OpsWHERE{}, T.Tensor.u(x), T.Tensor.u(b))

# THE MOVEMENT DISPATCH, hoisted. `mixin/movement.py`'s `_mop` is `ops.py:821`, and
def mo_sints.go(+ds: List<&2, O.Const>, acc: List<&2, O.Sint>) -> List<&2, O.Sint>:
  match ds:
    case Nil{}: acc
    case c <> t: mo_sints.go(t, List.append(&2, O.Sint, acc, [F.sint_of(H.lo32(mo_c_i64(c)))]))

def mo_sints(+ds: List<&2, O.Const>) -> List<&2, O.Sint>: mo_sints.go(ds, Nil{})

def mo_reshape.pick(same: Bool, +t: T.Tensor, +made: T.Tensor) -> T.Tensor:
  match same:
    case True{}: t
    case _: made

def mo_reshape(+t: T.Tensor, +ds: List<&2, O.Const>) -> T.Tensor:
  +n = T.tn_mop(T.Tensor.ar(t), T.Tensor.u(t), O.OpsRESHAPE{}, T.ADims{ds})
  +made = T.tn_new(O.Found.ar(n), O.Found.i(n))
  mo_reshape.pick(F.eq_sints(mo_sints(ds), mo_dims(F.folded(T.Tensor.ar(t)), T.Tensor.u(t))), t, made)

# `permute` -- movement.py:214. `order_arg != tuple(range(self.ndim))` is `O.eq_u32`
def mo_permute.pick(isid: Bool, +t: T.Tensor, +ys: List<&2, U32>) -> T.Tensor:
  match isid:
    case True{}: t
    case _:
      +sk = O.shape_arg_found(T.Tensor.ar(t), ys)
      T.tn_alu.put(O.UOp.new(O.Found.ar(sk), O.OpsPERMUTE{},
        [T.Tensor.u(t), O.Found.i(sk)], O.ANone{}, O.TNone{}))

def mo_permute(+t: T.Tensor, +ys: List<&2, U32>) -> T.Tensor:
  mo_permute.pick(O.eq_u32(ys, mo_range(mo_ndim(F.folded(T.Tensor.ar(t)), T.Tensor.u(t)))), t, ys)

# `squeeze(dim)` -- tinygrad/mixin/movement.py:287. `self if not self.ndim or self.shape[dim] != 1
def mo_squeeze.go(+ds: List<&2, O.Sint>, +dim: U32, +n: U32, +acc: List<&2, O.Const>) -> List<&2, O.Const>:
  match ds:
    case Nil{}: acc
    case c <> +t: mo_squeeze.go(t, dim, n,
      Bool.pick(List<&2, O.Const>, U32.is_eq(mo_at(ds, n), dim), acc,
        List.append(&2, O.Const, acc, [mo_ki(mo_dim_u32(c))])))

def mo_squeeze_dims(+t: T.Tensor, +dim: U32) -> List<&2, O.Const>:
  +ds = mo_dims(F.folded(T.Tensor.ar(t)), T.Tensor.u(t))
  mo_squeeze.go(ds, dim, U32.from_nat(List.length(&2, O.Sint, ds)), Nil{})

def mo_squeeze.pick(keep: Bool, +t: T.Tensor, +dim: U32) -> T.Tensor:
  match keep:
    case True{}: t
    case _: mo_reshape(t, mo_squeeze_dims(t, dim))

# THE TEST IS NEGATED, and movement.py:308 reads `return self if not self.ndim or
def mo_squeeze(+t: T.Tensor, +dim: U32) -> T.Tensor:
  +fx = F.folded(T.Tensor.ar(t))
  mo_squeeze.pick(Bool.not(Bool.or(Nat.is_eq(mo_ndim(fx, T.Tensor.u(t)), 0n),
    U32.is_eq(mo_dim_at(fx, T.Tensor.u(t), dim), 1))), t, dim)

# `_resolve_dim` -- movement.py:81. `return dim + total if dim < 0 else dim`. `neg` is
def mo_resolve(neg: Bool, +dim: U32, total: U32) -> U32:
  Bool.pick(U32, neg, U32.sub(total, dim), dim)

# hoisting `_rop` (ops.py:655) as `T.tn_rop`:
def mo_axis0(zero: Bool, +axis: List<&2, U32>) -> List<&2, U32>:
  match zero:
    case True{}: Nil{}
    case _: axis

# (reduce.py:15, movement.py:81).
def mo_ax(neg: Bool, +t: T.Tensor, +axis: U32) -> List<&2, U32>:
  [mo_resolve(neg, axis, U32.from_nat(mo_ndim(F.folded(T.Tensor.ar(t)), T.Tensor.u(t))))]

# `range(self.ndim)`, which is what `axis is None` means (reduce.py:15).
def mo_ax_all(+t: T.Tensor) -> List<&2, U32>:
  mo_range(mo_ndim(F.folded(T.Tensor.ar(t)), T.Tensor.u(t)))

# (reduce.py:18). It is `RESHAPE` and the fold answers its shape, so
def mo_iaxis.go(axis: List<&2, U32>, +i: U32) -> Bool:
  match axis:
    case Nil{}: False{}
    case a <> rest: Bool.pick(Bool, U32.is_eq(a, i), True{}, mo_iaxis.go(rest, i))

def mo_iaxis(+axis: List<&2, U32>, i: U32) -> Bool: mo_iaxis.go(axis, i)

def mo_keep_one(inaxis: Bool, d: O.Sint) -> U32:
  Bool.pick(U32, inaxis, 1, mo_dim_u32(d))

def mo_keep_ds.go(+ds: List<&2, O.Sint>, +axis: List<&2, U32>, +n: U32, +acc: List<&2, O.Const>) -> List<&2, O.Const>:
  match ds:
    case Nil{}: acc
    case d <> +t: mo_keep_ds.go(t, axis, n,
      List.append(&2, O.Const, acc, [mo_ki(mo_keep_one(mo_iaxis(axis, mo_at(ds, n)), d))]))

def mo_keep_ds(+t: T.Tensor, +axis: List<&2, U32>) -> List<&2, O.Const>:
  +ds = mo_dims(F.folded(T.Tensor.ar(t)), T.Tensor.u(t))
  mo_keep_ds.go(ds, axis, U32.from_nat(List.length(&2, O.Sint, ds)), Nil{})

# `_reduce` -- reduce.py:13-18. `self.cast(self.commit_dtype())`, then `_rop`, then the
def mo_reduce.keep(kd: Bool, +src: T.Tensor, +r: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  match kd:
    case True{}: mo_reshape(r, mo_keep_ds(src, axis))
    case _: r

def mo_reduce(kd: Bool, +t: T.Tensor, op: O.Op, +axis: List<&2, U32>) -> T.Tensor:
  +fx = F.folded(T.Tensor.ar(t))
  +a = mo_axis0(Nat.is_eq(mo_ndim(fx, T.Tensor.u(t)), 0n), axis)
  +c = mo_cast_t(t, mo_commit_dt(fx, t))
  +n = T.tn_rop(T.Tensor.ar(c), T.Tensor.u(c), op, a)
  mo_reduce.keep(kd, c, T.tn_new(O.Found.ar(n), O.Found.i(n)), a)

# `sum` -- reduce.py:20-45. `self.cast(sum_acc_dtype(self.commit_dtype()) if dtype is
def mo_sum.castback(uns: Bool, +t: T.Tensor) -> T.Tensor:
  match uns:
    case True{}: mo_cast_t(t, W.wk_dt(F.folded(T.Tensor.ar(t)), T.Tensor.u(t)))
    case _: t

def mo_sum(kd: Bool, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  +uns = mo_downcast(W.wk_dt(F.folded(T.Tensor.ar(t)), T.Tensor.u(t)))
  +c = mo_cast_t(t, mo_sum_acc(mo_commit_dt(F.folded(T.Tensor.ar(t)), t)))
  mo_sum.castback(uns, mo_reduce(kd, c, O.OpsADD{}, axis))

# `prod` -- reduce.py:47-71. `self.cast(dtype if dtype is not None else self.dtype)
def mo_prod(kd: Bool, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  mo_reduce(kd, t, O.OpsMUL{}, axis)

# `max` -- reduce.py:73-94. `self._reduce(Ops.MAX, axis, keepdim)`, one line, with no
def mo_max(kd: Bool, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  mo_reduce(kd, t, O.OpsMAX{}, axis)

# `reciprocal` -- elementwise.py:468. `self.alu(Ops.RECIP)`, and `E.ew_reciprocal`
def mo_recip(+t: T.Tensor) -> T.Tensor: E.ew_reciprocal(t)

# `div` -- elementwise.py:229-259, the `rounding_mode is None` path, with a FLOAT
def mo_div(+t: T.Tensor, +c: T.Tensor) -> T.Tensor:
  +b = mo_promote(F.folded(T.Tensor.ar(c)), c, mo_bin_out(F.folded(T.Tensor.ar(c)), t, c))
  mo_alu(t, O.OpsMUL{}, mo_recip(b))

# `smax(n - correction, 0)`. `ufix` (ops.py:606) turns it into a weakint CONST and
def mo_divn(+t: T.Tensor, n: U32) -> T.Tensor:
  mo_div(t, mo_const_t(t, mo_ki(n)))

# `prod([si for si, so in zip(shape, sum.shape) if resolve(si != so)])` (op.py:520,
def mo_reduced.go(+ds: List<&2, O.Sint>, +axis: List<&2, U32>, +n: U32, +acc: U32) -> U32:
  match ds:
    case Nil{}: acc
    case d <> +t: mo_reduced.go(t, axis, n,
      Bool.pick(U32, mo_iaxis(axis, mo_at(ds, n)), U32.mul(acc, mo_dim_u32(d)), acc))

def mo_reduced(+t: T.Tensor, +axis: List<&2, U32>) -> U32:
  +ds = mo_dims(F.folded(T.Tensor.ar(t)), T.Tensor.u(t))
  mo_reduced.go(ds, axis, U32.from_nat(List.length(&2, O.Sint, ds)), 1)

# `self.dtype if is_float(self.dtype) else float32` (op.py:518, :545).
def mo_out_dt(float: Bool, +t: T.Tensor) -> S.Dt:
  match float:
    case True{}: W.wk_dt(F.folded(T.Tensor.ar(t)), T.Tensor.u(t))
    case _: S.single()

# `mean` -- op.py:496-521.
def mo_mean(kd: Bool, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  +od = mo_out_dt(S.Dt.is_float(W.wk_dt(F.folded(T.Tensor.ar(t)), T.Tensor.u(t))), t)
  +n = mo_sum(kd, t, axis)
  mo_cast_t(mo_divn(n, mo_reduced(t, axis)), od)

# `var` -- op.py:523-549.
def mo_n_minus.at(hi: Bool, +cor: U32, +n: U32) -> U32:
  match hi:
    case True{}: U32.sub(n, cor)
    case _: 0

def mo_n_minus(+cor: U32, +n: U32) -> U32: mo_n_minus.at(U32.is_lt(cor, n), cor, n)

def mo_var(kd: Bool, +cor: U32, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  +od = mo_out_dt(S.Dt.is_float(W.wk_dt(F.folded(T.Tensor.ar(t)), T.Tensor.u(t))), t)
  +m = mo_mean(True{}, t, axis)
  +s = E.ew_square(mo_sub(t, m))
  +c = mo_cast_t(s, mo_sum_acc(W.wk_dt(F.folded(T.Tensor.ar(s)), T.Tensor.u(s))))
  +nm = mo_sum(kd, c, axis)
  mo_cast_t(mo_divn(nm, mo_n_minus(cor, mo_reduced(s, axis))), od)

# `var_mean` -- op.py:551-566. `return self.var(axis, keepdim, correction),
type VarMean is Data:
  VarMean{v: T.Tensor, m: T.Tensor}

def mo_var_mean(+kd: Bool, +cor: U32, +t: T.Tensor, +axis: List<&2, U32>) -> VarMean:
  VarMean{mo_var(kd, cor, t, axis), mo_mean(kd, t, axis)}

def VarMean.v(x: VarMean) -> T.Tensor:
  match x:
    case VarMean{v, m}: v

def VarMean.m(x: VarMean) -> T.Tensor:
  match x:
    case VarMean{v, m}: m

# `std` -- op.py:568-590. `return self.var(axis, keepdim, correction).sqrt()`.
def mo_std(kd: Bool, +cor: U32, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  E.ew_sqrt(mo_var(kd, cor, t, axis))

# `std_mean` -- op.py:592-607. `return self.std(axis, keepdim, correction),
type StdMean is Data:
  StdMean{s: T.Tensor, m: T.Tensor}

def mo_std_mean(+kd: Bool, +cor: U32, +t: T.Tensor, +axis: List<&2, U32>) -> StdMean:
  StdMean{mo_std(kd, cor, t, axis), mo_mean(kd, t, axis)}

def StdMean.s(x: StdMean) -> T.Tensor:
  match x:
    case StdMean{s, m}: s

def StdMean.m(x: StdMean) -> T.Tensor:
  match x:
    case StdMean{s, m}: m

# `normalize` -- op.py:609-628, the `p == 0` arm ONLY (W7).
def mo_eps() -> F32: 0.000000000001

def mo_norm0(+axis: List<&2, U32>, +t: T.Tensor) -> T.Tensor:
  +d = mo_sum(True{}, mo_neqc(t, O.CFloat{0.0}), axis)
  mo_div(t, mo_maxc(d, mo_eps()))

# `exp` -- elementwise.py:511, hoisted because `mixin/elementwise.bend` carries it as

def mo_exp(+t: T.Tensor) -> T.Tensor:
  +d1 = F.least_upper_float(W.wk_dt(F.folded(T.Tensor.ar(t)), T.Tensor.u(t)))
  +a = mo_cast_t(t, d1)
  +b = mo_cast_t(a, F.least_upper.of(W.wk_dt(F.folded(T.Tensor.ar(a)), T.Tensor.u(a)), S.single()))
  mo_cast_t(E.ew_exp2(mo_mul(b, mo_const_t(b, O.CFloat{mo_log2e()}))), d1)

# `log` -- elementwise.py:830. `return self.log2()*math.log(2)`.
def mo_log(+t: T.Tensor) -> T.Tensor:
  +l = E.ew_log2(t)
  mo_mul(l, mo_const_t(l, O.CFloat{mo_ln2()}))

# `isnan` -- mixin/elementwise.py:610. `self != self`, and `E.ew_ne(t, ETen{t})` IS that.
def mo_isnan(+t: T.Tensor) -> T.Tensor: mo_neq(t, t)

# `eq(x) * detect_positive` -- one arm of `isinf` (elementwise.py:612).
def mo_eqmul(+t: T.Tensor, f: F32, on: Bool) -> T.Tensor:
  +eq = mo_eqc(t, O.CFloat{f})
  mo_mul(eq, mo_const_t(eq, O.CBool{on}))

# `isinf` -- elementwise.py:611-613. `self.eq(inf) * detect_positive +
def mo_isinf(+ar: O.Arena, dp: Bool, dn: Bool, +t: T.Tensor) -> T.Tensor:
  +em = mo_eqmul(mo_arena(ar, t), mo_inf(), dp)
  +ei = mo_eqmul(mo_arena(T.Tensor.ar(em), t), mo_neginf(), dn)
  mo_add(em, ei)

# `isfinite` -- elementwise.py:623. `(self.isinf() | self.isnan()).logical_not()`.
def mo_isfinite(+ar: O.Arena, +t: T.Tensor) -> T.Tensor:
  +inf = mo_isinf(ar, True{}, True{}, t)
  mo_notb(mo_or(inf, mo_isnan(mo_arena(T.Tensor.ar(inf), t))))
# `(m if keepdim else m.squeeze(axis))` (op.py:655). `m.squeeze(axis)` reads
def mo_first(+axis: List<&2, U32>) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, axis, 0n), 0)

# op.py:655, and every build inside `mo_squeeze` reads `Tensor.ar` of whatever it is
def mo_lse.keep(kd: Bool, +ar: O.Arena, +m: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  match kd:
    case True{}: mo_arena(ar, m)
    case _: mo_squeeze(mo_arena(ar, m), mo_first(axis))

# `logsumexp` -- op.py:630-655.
def mo_logsumexp(+kd: Bool, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  +mx = E.ew_detach(mo_max(True{}, t, axis))
  +m = mo_where(mo_isfinite(T.Tensor.ar(mx), mx), mx, O.CFloat{0.0})
  +d = mo_exp(mo_sub(t, m))
  +lg = mo_log(mo_sum(kd, d, axis))
  mo_add(lg, mo_lse.keep(kd, T.Tensor.ar(lg), m, axis))

# `_softmax` -- op.py:657-661.
type Softmax3 is Data:
  Softmax3{m: T.Tensor, e: T.Tensor, ss: T.Tensor}

def mo_softmax3(+t: T.Tensor, +axis: List<&2, U32>) -> Softmax3:
  +md = E.ew_detach(mo_max(True{}, t, axis))
  +mm = mo_sub(t, md)
  +ee = mo_exp(mm)
  Softmax3{mm, ee, mo_sum(True{}, ee, axis)}

# `softmax` -- op.py:663-684. `_, e, ss = self._softmax(axis, dtype)` and then
def Softmax3.e(s: Softmax3) -> T.Tensor:
  match s:
    case Softmax3{m, e, ss}: e

def Softmax3.ss(s: Softmax3) -> T.Tensor:
  match s:
    case Softmax3{m, e, ss}: ss

def mo_softmax(+t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  +sx = mo_softmax3(t, axis)
  +ee = Softmax3.e(sx)
  +ss = Softmax3.ss(sx)
  +r = mo_recip(ss)
  mo_alu2(T.Tensor.ar(r), T.Tensor.u(ee), O.OpsMUL{}, T.Tensor.u(r))

# `log_softmax` -- op.py:686-707. `m, _, ss = self._softmax(axis, dtype)` and then
def Softmax3.m(s: Softmax3) -> T.Tensor:
  match s:
    case Softmax3{m, e, ss}: m

def mo_log_softmax(+t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  +sx = mo_softmax3(t, axis)
  +mm = Softmax3.m(sx)
  mo_sub(mm, mo_log(Softmax3.ss(sx)))

# `softmin` -- op.py:709-729. `return (-self).softmax(axis, dtype)`.
def mo_softmin(+t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  mo_softmax(mo_neg(t), axis)

# `_inverse` -- elementwise.py:391. `-self if self.is_floating_point() else ~self`,
def mo_inverse(float: Bool, +t: T.Tensor) -> T.Tensor:
  match float:
    case True{}: mo_neg(t)
    case _: E.ew_bitwise_not(t)

# `min` -- op.py:473-494. `return self._inverse().max(axis=axis,
def mo_min(kd: Bool, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  +f = S.Dt.is_float(W.wk_dt(F.folded(T.Tensor.ar(t)), T.Tensor.u(t)))
  mo_inverse(f, mo_max(kd, mo_inverse(f, t), axis))

# `prod(self.shape)` -- movement.py:38 `numel()`. A symbolic dim reads 0, so a symbolic
def mo_numel.go(+ds: List<&2, O.Sint>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ds:
    case Nil{}: acc
    case d <> t: mo_numel.go(t, List.append(&2, U32, acc, [mo_dim_u32(d)]))

def mo_numel(+t: T.Tensor) -> U32:
  H.prod_u32(mo_numel.go(mo_dims(F.folded(T.Tensor.ar(t)), T.Tensor.u(t)), Nil{}))

# `item` -- op.py:22-33. `assert self.numel() == 1; return self.data()[(0,)*len(self.shape)]`.
type MoItem is Data:
  MoItVal{dt: S.Dt, v: O.Const}
  MoItNotOne{n: U32}
  MoItNoRead{}

def mo_item_const.of(op: O.Op, a: O.Arg) -> Maybe<&2, O.Const>:
  match op:
    case O.OpsCONST{}:
      match a:
        case O.APy{v}: Some{v}
        case _: None{}
    case _: None{}

def mo_item_const(+t: T.Tensor) -> Maybe<&2, O.Const>:
  mo_item_const.of(O.Node.op(O.Arena.node(T.Tensor.ar(t), T.Tensor.u(t))), O.Node.arg(O.Arena.node(T.Tensor.ar(t), T.Tensor.u(t))))

def mo_item_bounds.of(m: Maybe<&2, H.I64>) -> Maybe<&1, H.I64>:
  match m:
    case Some{i}: Some{i}
    case None{}: None{}

def mo_item_bounds(v: O.Const) -> Maybe<&1, H.I64>: mo_item_bounds.of(F.const_i64.go(v))

def mo_item_dt.p(weak: Bool, +dt: S.Dt, +v: O.Const) -> S.Dt:
  match weak:
    case True{}: D.dtnm_b(D.commit_dtype(dt, mo_item_bounds(v), mo_item_bounds(v), D.md_default_int()))
    case False{}: dt

def mo_item_dt(+dt: S.Dt, +v: O.Const) -> S.Dt: mo_item_dt.p(D.md_weak(dt), dt, v)

def mo_item_read.dt(d: Maybe<&2, S.Dt>, +v: O.Const) -> MoItem:
  match d:
    case Some{dt}: MoItVal{mo_item_dt(dt, v), v}
    case None{}: MoItNoRead{}

def mo_item_read.c(c: Maybe<&2, O.Const>, +t: T.Tensor) -> MoItem:
  match c:
    case Some{v}: mo_item_read.dt(T.tn_dtype(t), v)
    case None{}: MoItNoRead{}

def mo_item_read(+t: T.Tensor) -> MoItem: mo_item_read.c(mo_item_const(t), t)

def mo_item.of.p(one: Bool, +n: U32, +t: T.Tensor) -> MoItem:
  match one:
    case True{}: mo_item_read(t)
    case False{}: MoItNotOne{n}

def mo_item.of(+n: U32, +t: T.Tensor) -> MoItem: mo_item.of.p(U32.is_eq(n, 1), n, t)

def mo_item(+t: T.Tensor) -> MoItem: mo_item.of(mo_numel(t), t)

# `self.const_like(v)` -- creation.py:14 = ops.py:566-568: `UOp.const(v, self.dtype)`,
def mo_kis.go(+ds: List<&2, O.Sint>, +acc: List<&2, O.Const>) -> List<&2, O.Const>:
  match ds:
    case Nil{}: acc
    case d <> t: mo_kis.go(t, List.append(&2, O.Const, acc, [mo_ki(mo_dim_u32(d))]))

def mo_kis(+ds: List<&2, O.Sint>) -> List<&2, O.Const>: mo_kis.go(ds, Nil{})

def mo_const_like(+ar: O.Arena, +t: T.Tensor, v: O.Const) -> T.Tensor:
  +ds = mo_dims(F.folded(T.Tensor.ar(t)), T.Tensor.u(t))
  +c = mo_const_t(mo_arena(ar, t), v)
  +s = mo_cast_t(c, W.wk_dt(F.folded(T.Tensor.ar(t)), T.Tensor.u(t)))
  T.tn_alu.put(T.tn_mop(T.Tensor.ar(s), T.Tensor.u(s), O.OpsEXPAND{}, T.ADims{mo_kis(ds)}))

# `where(x, y)` -- elementwise.py:436-437 -- with a TENSOR false branch, which `mo_where`
def mo_where2(+t: T.Tensor, +x: T.Tensor, +y: T.Tensor) -> T.Tensor:
  +od = mo_bin_out(F.folded(T.Tensor.ar(y)), x, y)
  +b = mo_promote(F.folded(T.Tensor.ar(y)), y, od)
  +a = mo_promote(F.folded(T.Tensor.ar(b)), x, od)
  mo_alu3(T.Tensor.ar(a), T.Tensor.u(t), O.OpsWHERE{}, T.Tensor.u(a), T.Tensor.u(b))

# `sign` -- elementwise.py:907-909. `self.ne(0).where((self < 0).where(self.const_like(-1),
def mo_sign(+t: T.Tensor) -> T.Tensor:
  +nz = mo_neqc(t, mo_ki(0))
  +neg = mo_bin_c(mo_arena(T.Tensor.ar(nz), t), O.OpsCMPLT{}, mo_ki(0))
  +m1 = mo_const_like(T.Tensor.ar(neg), t, O.CFloat{F32.neg(1.0)})
  +p1 = mo_const_like(T.Tensor.ar(m1), t, O.CFloat{1.0})
  +inner = mo_where2(neg, m1, p1)
  +c0 = mo_const_like(T.Tensor.ar(inner), t, O.CFloat{0.0})
  mo_where2(nz, inner, c0)

# `abs` -- elementwise.py:914. `self * self.sign()`.
def mo_abs(+t: T.Tensor) -> T.Tensor: mo_mul(t, mo_sign(t))

# `isclose` -- elementwise.py:636-657.
def mo_isclose(+ar: O.Arena, +t: T.Tensor, +y: T.Tensor, rtol: F32, atol: F32, eqnan: Bool) -> T.Tensor:
  +f1 = mo_isfinite(ar, t)
  +f2 = mo_isfinite(T.Tensor.ar(f1), y)
  +fin = mo_and(f1, f2)
  +a1 = T.Tensor.ar(fin)
  +dif = mo_sub(mo_arena(a1, t), mo_arena(a1, y))
  +absd = mo_abs(mo_arena(T.Tensor.ar(dif), dif))
  +absy = mo_abs(mo_arena(T.Tensor.ar(absd), y))
  +prod = mo_bin(mo_const_t(absy, O.CFloat{rtol}), O.OpsMUL{}, absy)
  +rhs = mo_bin(mo_const_t(prod, O.CFloat{atol}), O.OpsADD{}, prod)
  +le = mo_notb(mo_bin(rhs, O.OpsCMPLT{}, absd))
  +fc = mo_and(fin, le)
  +a3 = T.Tensor.ar(fc)
  +i1 = mo_isinf(a3, True{}, True{}, t)
  +i2 = mo_isinf(T.Tensor.ar(i1), True{}, True{}, y)
  +ioc = mo_and(mo_or(i1, i2), mo_eq(t, y))
  +nn = mo_and(mo_isnan(t), mo_isnan(y))
  +nc = mo_and(nn, mo_const_t(nn, O.CBool{eqnan}))
  mo_or(mo_or(fc, ioc), nc)

# `all` -- reduce.py:117-132. `self.bool().max(axis, keepdim)`.
def mo_all(kd: Bool, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  mo_max(kd, mo_cast_t(t, S.boolean()), axis)

# `allclose` -- op.py:1021. `self.isclose(other, ...).all()`.
def mo_allclose(+ar: O.Arena, +t: T.Tensor, +y: T.Tensor, rtol: F32, atol: F32, eqnan: Bool) -> T.Tensor:
  +c = mo_isclose(ar, t, y, rtol, atol, eqnan)
  mo_all(False{}, c, mo_ax_all(c))

# `logaddexp` -- elementwise.py:594-598.
def mo_logaddexp(+t: T.Tensor, other: E.Ew) -> T.Tensor:
  +p = E.ew_broadcasted(t, other, False{})
  +a = E.ew_br_l(p)
  +b = E.ew_br_r(p)
  +mx = mo_bin(a, O.OpsMAX{}, b)
  +m = mo_where(mo_isfinite(T.Tensor.ar(mx), mx), mx, mo_ki(0))
  mo_add(mo_log(mo_add(mo_exp(mo_sub(a, m)), mo_exp(mo_sub(b, m)))), m)

# `softplus` -- elementwise.py:998-1008. `(1/beta) * (self*beta).logaddexp(0.0)`.
def mo_softplus(+t: T.Tensor, +beta: F32) -> T.Tensor:
  +mb = mo_mul(t, mo_const_t(t, O.CFloat{beta}))
  +la = mo_logaddexp(mb, E.ECon{O.CFloat{0.0}})
  mo_mul(mo_const_t(la, O.CFloat{F32.div(1.0, beta)}), la)

# `logsigmoid` -- elementwise.py:1025. `-(-self).softplus()`.
def mo_logsigmoid(+t: T.Tensor) -> T.Tensor: mo_neg(mo_softplus(mo_neg(t), 1.0))

# REDUCED dims (op.py:520) -- and a wrong product is a wrong MEAN with every

def mo_i64s(+i: H.I64) -> String:
  Bool.pick(String, H.i64_is_neg(i), String.concat(["-", O.fs.i64_dec(H.i64_abs(i))]), O.fs.i64_dec(i))

def mo_cval(v: O.Const) -> String:
  match v:
    case O.CInt{i}: String.concat(["i", mo_i64s(i)])
    case O.CFloat{f}: String.concat(["f", H.f32_fixed(f, 6n)])
    case O.CBool{b}: Bool.show(b)
    case O.CInvalid{}: "x"

def mo_cval_of.arg(arg: O.Arg) -> String:
  match arg:
    case O.APy{v}: mo_cval(v)
    case _: ""

# the value of the node at `u`, or "" when it is not a CONST.
def mo_cval_of.op(op: O.Op, +ar: O.Arena, u: U32) -> String:
  match op:
    case O.OpsCONST{}: String.concat(["=", mo_cval_of.arg(O.Node.arg(O.Arena.node(ar, u)))])
    case _: ""

def mo_cval_of(+ar: O.Arena, +u: U32) -> String:
  mo_cval_of.op(O.Node.op(O.Arena.node(ar, u)), ar, u)

def mo_valsig.go(xs: List<&2, U32>, +ar: O.Arena, acc: String) -> String:
  match xs:
    case Nil{}: acc
    case +u <> t: mo_valsig.go(t, ar, String.concat([acc,
      O.Ops.name.of(O.Node.op(O.Arena.node(ar, u))), "/", U32.show(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))),
      mo_cval_of(ar, u), " "]))

def mo_valsig.of(+ar: O.Arena, i: U32) -> String:
  +xs = O.UOp.toposort(O.Arena.budget(ar), ar, i)
  String.concat([U32.show(U32.from_nat(List.length(&2, U32, xs))), " ", mo_valsig.go(xs, ar, "")])

def mo_valsig(nm: String, +ar: O.Arena, i: U32) -> IO(Unit):
  IO.print(String.concat([nm, "=", mo_valsig.of(ar, i)]))

def mo_sig.go(xs: List<&2, U32>, +ar: O.Arena, acc: String) -> String:
  match xs:
    case Nil{}: acc
    case +u <> t: mo_sig.go(t, ar, String.concat([acc,
      O.Ops.name.of(O.Node.op(O.Arena.node(ar, u))), "/", U32.show(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))), " "]))

def mo_sig.of(+ar: O.Arena, i: U32) -> String:
  +xs = O.UOp.toposort(O.Arena.budget(ar), ar, i)
  String.concat([U32.show(U32.from_nat(List.length(&2, U32, xs))), " ", mo_sig.go(xs, ar, "")])

def mo_sig(nm: String, +ar: O.Arena, i: U32) -> IO(Unit):
  IO.print(String.concat([nm, "=", mo_sig.of(ar, i)]))

def mo_sig_t(nm: String, +t: T.Tensor) -> IO(Unit):
  mo_sig(nm, T.Tensor.ar(t), T.Tensor.u(t))

def mo_row(nm: String, b: Bool) -> IO(Unit):
  IO.print(String.concat([nm, "=", Bool.show(b)]))


def mo_buf.arg(slot: U32, dt: S.Dt) -> O.ParamArg:
  O.ParamArg{slot, dt, None{}, None{}, S.AGlobal{}, Some{S.D1{0}},
    False{}, None{}, None{}, False{}, None{}, None{}}

def mo_buf4(+ar: O.Arena, dt: S.Dt) -> O.Found:
  O.UOp.new.param(ar, O.OpsBUFFER{}, Some{4}, O.AParam{mo_buf.arg(0, dt)}, O.TNone{})

def mo_fx1d() -> T.Tensor:
  +b = mo_buf4(O.Arena.empty(), S.single())
  T.tn_wrap_uop(O.Found.ar(b), O.Found.i(b))

def mo_i1d() -> T.Tensor:
  +b = mo_buf4(O.Arena.empty(), S.int32())
  T.tn_wrap_uop(O.Found.ar(b), O.Found.i(b))

def mo_fx2d() -> T.Tensor:
  +b = mo_buf4(O.Arena.empty(), S.single())
  +x = T.tn_wrap_uop(O.Found.ar(b), O.Found.i(b))
  +r = T.tn_mop(T.Tensor.ar(x), T.Tensor.u(x), O.OpsRESHAPE{}, T.ADims{[mo_ki(2), mo_ki(2)]})
  T.tn_new(O.Found.ar(r), O.Found.i(r))



# --- 4-7: the reduce hoist, in `mixin/reduce.py`'s order.






# --- 22-25: the softmax family, and `t_two_rules`.

def mo_shape.go(ds: List<&2, O.Sint>, acc: String) -> String:
  List.foldl(~&2, ~O.Sint, ~String, (a: String) => (d: O.Sint) => String.concat([a, "(", U32.show(mo_dim_u32(d)), ")"]), ds, acc)

def mo_shape.put(nm: String, sh: String, dt: String) -> IO(Unit):
  IO.print(String.concat([nm, "=", sh, " ", dt]))

def mo_shape(nm: String, +fx: F.Folded, +i: U32) -> IO(Unit):
  mo_shape.put(nm, mo_shape.go(mo_dims(fx, i), ""), E.ew_dtnm(mo_dt(fx, i)))

# TODO(p3) mixin/op.py:885 `argmax` -- blocked on `Tensor.arange` (op.py:166), whose port is
