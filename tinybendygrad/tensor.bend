import Base
import ./helpers.bend as H
import ./LAWS/spec.bend as S
import ./uop/ops.bend as O
import ./uop/fold.bend as F
import ./uop/weak.bend as W
import ./mixin/gradient.bend as G
import ./mixin/dtype.bend as D

type Tensors is Data:
  Tensors{ts: List<&2, U32>}

def Tensors.of() -> Tensors:
  Tensors{Nil{}}

def Tensors.of_list(ts: List<&2, U32>) -> Tensors:
  Tensors{ts}

def Tensors.ts(xs: Tensors) -> List<&2, U32>:
  match xs:
    case Tensors{ts}: ts

# `t.uop is u` -- tensor.py:34's `_tensor_holds`. An index identity in this port, so it is a
def Tensors.holds.go(+u: U32, +ts: List<&2, U32>) -> Bool:
  match ts:
    case Nil{}: False{}
    case t <> rest: Bool.pick(Bool, U32.is_eq(u, t), True{}, Tensors.holds.go(u, rest))

def Tensors.holds(xs: Tensors, +u: U32) -> Bool:
  Tensors.holds.go(u, Tensors.ts(xs))

# `u in all_uops` -- tensor.py:488's `t.uop in all_uops`. The same walk, and it is
def Tensors.member(+u: U32, xs: List<&2, U32>) -> Bool:
  Tensors.holds.go(u, xs)

# THE TENSOR -- tensor.py:44, `__slots__ = "uop", "is_param", "grad"` (:55). It carries the

type Tensor is Data:
  Tensor{ar: O.Arena, uop: U32, is_param: Bool, grad: U32}

def Tensor.ar(+t: Tensor) -> O.Arena:
  match t:
    case Tensor{ar, uop, is_param, grad}: ar

# `_uop` -- tensor.py:118. The `uop` FIELD, and it is what every graph-building
def Tensor.u(+t: Tensor) -> U32:
  match t:
    case Tensor{ar, uop, is_param, grad}: uop

def tn_device(+t: Tensor) -> Maybe<&2, Maybe<&2, S.Dev>>:
  F.fold.device(Tensor.ar(t), F.UOp.fold(Tensor.ar(t)), Tensor.u(t))

def tn_shape(+t: Tensor) -> Maybe<&2, Maybe<&2, List<&2, O.Sint>>>:
  F.fold.shape(Tensor.ar(t), F.UOp.fold(Tensor.ar(t)), Tensor.u(t))

def tn_dtype(+t: Tensor) -> Maybe<&2, S.Dt>:
  F.fold.dt(Tensor.ar(t), F.UOp.fold(Tensor.ar(t)), Tensor.u(t))


def tn_dims.put(m: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case Some{ds}: Some{ds}
    case _: None{}
def tn_dims.go(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case Some{ds}: tn_dims.put(ds)
    case _: None{}
def tn_dims.of(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Maybe<&2, List<&2, O.Sint>>:
  tn_dims.go(m)


def tn_dims(+t: Tensor) -> Maybe<&2, List<&2, O.Sint>>:
  tn_dims.of(tn_shape(t))


def tn_dev.put(m: Maybe<&2, S.Dev>) -> Maybe<&2, S.Dev>:
  match m:
    case Some{d}: Some{d}
    case _: None{}

def tn_dev.go(m: Maybe<&2, Maybe<&2, S.Dev>>) -> Maybe<&2, S.Dev>:
  match m:
    case Some{d}: tn_dev.put(d)
    case _: None{}
def tn_dev.of(m: Maybe<&2, Maybe<&2, S.Dev>>) -> Maybe<&2, S.Dev>:
  tn_dev.go(m)

def tn_dev(+t: Tensor) -> Maybe<&2, S.Dev>:
  tn_dev.of(tn_device(t))

# `alu` -- tensor.py:116, and `UOp.alu` is `UOp(op, src=(self, *src))` (ops.py:630), which
def tn_new(+ar: O.Arena, uop: U32) -> Tensor:
  Tensor{ar, uop, True{}, 0}
def tn_alu.put(+f: O.Found) -> Tensor:
  tn_new(O.Found.ar(f), O.Found.i(f))


def tn_alu.of(+ar: O.Arena, uop: U32, +op: O.Op, srcs: List<&2, U32>) -> Tensor:
  tn_alu.put(O.UOp.new(ar, op, List.append(&2, U32, [uop], srcs), O.ANone{}, O.TNone{}))

def tn_binop(+base: Tensor, +other: Tensor, +op: O.Op) -> Tensor:
  +m = O.Merge.go(O.Arena.flat(Tensor.ar(other)), Tensor.ar(base), Nil{})
  tn_alu.of(O.Merge.ar(m), Tensor.u(base), op, [Maybe.default(&2, U32, List.get(&2, U32, O.Merge.map(m), U32.to_nat(Tensor.u(other))), 0)])

def tn_srcs_are(+r: Tensor, +c: Tensor, +d: Tensor) -> Bool:
  +m = O.Merge.go(O.Arena.flat(Tensor.ar(d)), Tensor.ar(c), Nil{})
  O.eq_u32(O.Node.src(O.Arena.node(Tensor.ar(r), Tensor.u(r))), [Tensor.u(c), Maybe.default(&2, U32, List.get(&2, U32, O.Merge.map(m), U32.to_nat(Tensor.u(d))), 0)])

def tn_where_srcs_are(+r: Tensor, +cond: Tensor, +x: Tensor, +y: Tensor) -> Bool:
  +mx = O.Merge.go(O.Arena.flat(Tensor.ar(x)), Tensor.ar(cond), Nil{})
  +my = O.Merge.go(O.Arena.flat(Tensor.ar(y)), O.Merge.ar(mx), Nil{})
  O.eq_u32(O.Node.src(O.Arena.node(Tensor.ar(r), Tensor.u(r))),
    [Tensor.u(cond), Maybe.default(&2, U32, List.get(&2, U32, O.Merge.map(mx), U32.to_nat(Tensor.u(x))), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Merge.map(my), U32.to_nat(Tensor.u(y))), 0)])


def Tensor.flag(+t: Tensor) -> Bool:
  match t:
    case Tensor{ar, uop, is_param, grad}: is_param

def Tensor.grad_of(+t: Tensor) -> U32:
  match t:
    case Tensor{ar, uop, is_param, grad}: grad

def Tensor.grad_set(+t: Tensor, g: U32) -> Tensor:
  Tensor{Tensor.ar(t), Tensor.u(t), Tensor.flag(t), g}

# `_apply_uop`'s tail -- tensor.py:500-113. `ret = Tensor.__new__(Tensor); ret.uop,

def tn_alu(+t: Tensor, +op: O.Op, srcs: List<&2, U32>) -> Tensor:
  tn_alu.of(Tensor.ar(t), Tensor.u(t), op, srcs)

# `sqrt` -- elementwise.py:480. `return self.alu(Ops.SQRT)`. The body is a single
def tn_sqrt(+t: Tensor) -> Tensor:
  tn_alu(t, O.OpsSQRT{}, Nil{})

# `detach` -- elementwise.py:43. `return self.alu(Ops.DETACH)`. Same shape as `sqrt`:
def tn_detach(+t: Tensor) -> Tensor:
  tn_alu(t, O.OpsDETACH{}, Nil{})

# `contiguous_backward` -- elementwise.py:68. `return self.alu(Ops.CONTIGUOUS_BACKWARD)`.
def tn_contiguous_backward(+t: Tensor) -> Tensor:
  tn_alu(t, O.OpsCONTIGUOUS_BACKWARD{}, Nil{})

# `trunc` -- elementwise.py:474. `return self.alu(Ops.TRUNC)`. Same shape as
def tn_trunc(+t: Tensor) -> Tensor:
  tn_alu(t, O.OpsTRUNC{}, Nil{})

# `reciprocal` -- elementwise.py:460. `return self.alu(Ops.RECIP)`. Same shape
def tn_reciprocal(+t: Tensor) -> Tensor:
  tn_alu(t, O.OpsRECIP{}, Nil{})

# `threefry` -- elementwise.py:457. `return self.alu(Ops.THREEFRY, seed)`. The seed
def tn_threefry(+t: Tensor, +seed: Tensor) -> Tensor:
  +m = O.Merge.go(O.Arena.flat(Tensor.ar(seed)), Tensor.ar(t), Nil{})
  tn_alu.of(O.Merge.ar(m), Tensor.u(t), O.OpsTHREEFRY{}, [Maybe.default(&2, U32, List.get(&2, U32, O.Merge.map(m), U32.to_nat(Tensor.u(seed))), 0)])

# `sin` -- elementwise.py:494. `return self.alu(Ops.SIN)`. Same shape as `tn_trunc`.
def tn_sin(+t: Tensor) -> Tensor:
  tn_alu(t, O.OpsSIN{}, Nil{})

# `log2` -- elementwise.py:531. `return self.alu(Ops.LOG2)`. Same shape.
def tn_log2(+t: Tensor) -> Tensor:
  tn_alu(t, O.OpsLOG2{}, Nil{})

# `exp2` -- elementwise.py:543. `return self.alu(Ops.EXP2)`. Same shape.
def tn_exp2(+t: Tensor) -> Tensor:
  tn_alu(t, O.OpsEXP2{}, Nil{})

# `rsqrt` -- elementwise.py:820. `return self.sqrt().reciprocal()`. The wall text calls this
def tn_rsqrt(+t: Tensor) -> Tensor:
  +sqrt = tn_sqrt(t)
  tn_alu(sqrt, O.OpsRECIP{}, Nil{})

# `where` -- elementwise.py:426. The no-broadcasting case (both x and y are already Tensors of
def tn_where(+cond: Tensor, +x: Tensor, +y: Tensor) -> Tensor:
  +mx = O.Merge.go(O.Arena.flat(Tensor.ar(x)), Tensor.ar(cond), Nil{})
  +my = O.Merge.go(O.Arena.flat(Tensor.ar(y)), O.Merge.ar(mx), Nil{})
  tn_alu.of(O.Merge.ar(my), Tensor.u(cond), O.OpsWHERE{},
    [Maybe.default(&2, U32, List.get(&2, U32, O.Merge.map(mx), U32.to_nat(Tensor.u(x))), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Merge.map(my), U32.to_nat(Tensor.u(y))), 0)])

# THE TABLE IS IN `.agents/slop/tables/tensor-453.md` -- `logical_not` -- elementwise.py:57 AT `f5ac54685074`. `return
def tn_logical_not.cmpeq(+cast: O.Found, +false_c: O.Found) -> Tensor:
  tn_alu.of(O.Found.ar(false_c), O.Found.i(cast), O.OpsCMPEQ{}, [O.Found.i(false_c)])

def tn_logical_not(+t: Tensor) -> Tensor:
  +cast = D.cast_at(F.folded(Tensor.ar(t)), Tensor.u(t), S.boolean())
  +false_c = O.UOp.new(O.Found.ar(cast), O.OpsCONST{}, Nil{}, O.APy{O.CBool{False{}}}, O.TNone{})
  tn_logical_not.cmpeq(cast, false_c)

# `bitwise_not` -- elementwise.py:145, body at :156-157. three arms, and all three are
def tn_bitwise_not.cast(+ar: O.Arena, +u: U32) -> O.Found:
  O.UOp.new(ar, O.OpsCAST{}, [u], O.ADt{S.boolean()}, O.TNone{})

# src[1], which is `_binop`'s `lhs.alu(op, rhs)` (elementwise.py:37).
def tn_bitwise_not.xor(lit: H.I64, +t: Tensor) -> Tensor:
  +c = O.UOp.new(Tensor.ar(t), O.OpsCONST{}, Nil{}, O.APy{O.CInt{lit}}, O.TNone{})
  tn_alu.of(O.Found.ar(c), Tensor.u(t), O.OpsXOR{}, [O.Found.i(c)])

def tn_bitwise_not.signed(+t: Tensor) -> Tensor:
  tn_bitwise_not.xor(H.i64_of_i32(4294967295), t)

def tn_bitwise_not.unsigned.of(umax: Maybe<&2, U32>, +t: Tensor) -> Maybe<&2, Tensor>:
  match umax:
    case Some{v}: Some{tn_bitwise_not.xor(H.i64_of_hi_lo(0, v), t)}
    case None{}: None{}

def tn_bitwise_not.arith.of(unsigned: Bool, umax: Maybe<&2, U32>, +t: Tensor) -> Maybe<&2, Tensor>:
  match unsigned:
    case True{}: tn_bitwise_not.unsigned.of(umax, t)
    case False{}: Some{tn_bitwise_not.signed(t)}

def tn_bitwise_not.of(is_bool: Bool, unsigned: Bool, umax: Maybe<&2, U32>, +t: Tensor) -> Maybe<&2, Tensor>:
  match is_bool:
    case True{}: Some{tn_logical_not(t)}
    case False{}: tn_bitwise_not.arith.of(unsigned, umax, t)

def tn_bitwise_not.go(dt: Maybe<&2, S.Dt>, +t: Tensor) -> Maybe<&2, Tensor>:
  match dt:
    case None{}: Some{tn_bitwise_not.signed(t)}
    case Some{+x}: tn_bitwise_not.of(S.Dt.is_bool(x), S.Dt.is_unsigned(x), S.Dt.max(x), t)

def tn_bitwise_not(+t: Tensor) -> Maybe<&2, Tensor>:
  tn_bitwise_not.go(tn_dtype(t), t)

# `neg` -- elementwise.py:74. TWO ARMS, and BOTH are ported here. The bool arm IS
def tn_neg.arith(+t: Tensor) -> Tensor:
  +m1 = O.UOp.new(Tensor.ar(t), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4294967295)}}, O.TNone{})
  tn_alu.of(O.Found.ar(m1), Tensor.u(t), O.OpsMUL{}, [O.Found.i(m1)])

def tn_neg.go(is_bool: Bool, +t: Tensor) -> Tensor:
  match is_bool:
    case True{}: tn_logical_not(t)
    case False{}: tn_neg.arith(t)

def tn_neg.is_bool.of(m: Maybe<&2, S.Dt>) -> Bool:
  match m:
    case Some{dt}: S.Dt.is_bool(dt)
    case None{}: False{}

def tn_neg(+t: Tensor) -> Tensor:
  tn_neg.go(tn_neg.is_bool.of(tn_dtype(t)), t)

# `__neg__` -- elementwise.py:261. `return self.neg()`. The dunder is a ONE-LINE
def tn_dunder_neg(+t: Tensor) -> Tensor:
  tn_neg(t)

# `__invert__` -- elementwise.py:264. `return self.bitwise_not()`. The arith arms (`self ^
def tn_dunder_invert.is_bool.of(m: Maybe<&2, S.Dt>) -> Bool:
  match m:
    case Some{dt}: S.Dt.is_bool(dt)
    case None{}: False{}

def tn_dunder_invert.go(is_bool: Bool, +t: Tensor) -> Maybe<&2, Tensor>:
  match is_bool:
    case True{}: Some{tn_logical_not(t)}
    case False{}: None{}

def tn_dunder_invert(+t: Tensor) -> Maybe<&2, Tensor>:
  tn_dunder_invert.go(tn_dunder_invert.is_bool.of(tn_dtype(t)), t)

# `__mul__` -- elementwise.py:125. `return self._binop(Ops.MUL, x, reverse)`. For a TENSOR rhs
def tn_mul.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsMUL{})
    case False{}: tn_binop(lhs, rhs, O.OpsMUL{})

def tn_mul(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_mul.go(False{}, lhs, rhs)

def tn_rmul(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_mul.go(True{}, lhs, rhs)

# `square` -- elementwise.py:575. `return self * self`. The body is `tn_mul(self, self)`.
def tn_square(+t: Tensor) -> Tensor:
  tn_mul(t, t)

# `__add__` -- elementwise.py:267. `return self.add(x)`. The no-broadcasting case (both `self`
def tn_add.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsADD{})
    case False{}: tn_binop(lhs, rhs, O.OpsADD{})

def tn_add(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_add.go(False{}, lhs, rhs)

def tn_radd(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_add.go(True{}, lhs, rhs)

# `__sub__` -- elementwise.py:270. `return self.sub(x)`. The no-broadcasting case is portable:
def tn_sub.m1(+b: Tensor) -> Tensor:
  +c = O.UOp.new(Tensor.ar(b), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4294967295)}}, O.TNone{})
  tn_new(O.Found.ar(c), O.Found.i(c))

def tn_sub.neg(+b: Tensor) -> Tensor:
  +c = tn_sub.m1(b)
  tn_binop(b, c, O.OpsMUL{})

# CPYTHON'S `sub` IS NOT `alu(SUB)`. `elementwise.py:103` reads, with the docstring
def tn_sub.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, tn_sub.neg(lhs), O.OpsADD{})
    case False{}: tn_binop(lhs, tn_sub.neg(rhs), O.OpsADD{})

def tn_sub(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_sub.go(False{}, lhs, rhs)

def tn_rsub(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_sub.go(True{}, lhs, rhs)

# `__lt__` -- elementwise.py:321. `return self._binop(Ops.CMPLT, x, False)`. The
def tn_cmplt.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsCMPLT{})
    case False{}: tn_binop(lhs, rhs, O.OpsCMPLT{})

def tn_cmplt(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_cmplt.go(False{}, lhs, rhs)

# `relu` -- elementwise.py:674. `(self > 0).where(self, 0)`. The wall text at
def tn_rcmplt(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_cmplt.go(True{}, lhs, rhs)

# `relu` -- elementwise.py:674. `(self > 0).where(self, 0)`. The wall text at
def tn_relu.c0(+t: Tensor) -> O.Found:
  O.UOp.new(Tensor.ar(t), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})

def tn_relu.c0t(+c0: O.Found) -> Tensor:
  tn_alu.put(c0)

def tn_relu.gt0(+t: Tensor, +c0: O.Found) -> Tensor:
  tn_rcmplt(t, tn_relu.c0t(c0))

def tn_relu.go(+t: Tensor, +gt0: Tensor, +c0: O.Found) -> Tensor:
  tn_where(gt0, t, tn_relu.c0t(c0))

def tn_relu(+t: Tensor) -> Tensor:
  +c0 = tn_relu.c0(t)
  tn_relu.go(t, tn_relu.gt0(t, c0), c0)

# `relu6` -- elementwise.py:697. `((r := self.relu()) < 6).where(r, 6)`. Same shape as
def tn_relu6.c6(+t: Tensor) -> O.Found:
  O.UOp.new(Tensor.ar(t), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(6)}}, O.TNone{})

def tn_relu6.c6t(+c6: O.Found) -> Tensor:
  tn_alu.put(c6)

def tn_relu6.lt6(+t: Tensor, +r: Tensor, +c6: O.Found) -> Tensor:
  tn_rcmplt(r, tn_relu6.c6t(c6))

def tn_relu6.go(+t: Tensor, +r: Tensor, +lt6: Tensor, +c6: O.Found) -> Tensor:
  tn_where(lt6, r, tn_relu6.c6t(c6))

def tn_relu6(+t: Tensor) -> Tensor:
  +c6 = tn_relu6.c6(t)
  +r = tn_relu(t)
  tn_relu6.go(t, r, tn_relu6.lt6(t, r, c6), c6)

# `ceil` -- elementwise.py:656. `(self > (b := self.trunc())).where(b+1, b)`. `tn_trunc` is
def tn_ceil.b(+t: Tensor) -> Tensor:
  tn_trunc(t)

def tn_ceil.gt(+t: Tensor, +b: Tensor) -> Tensor:
  tn_rcmplt(t, b)

def tn_ceil.c1(+t: Tensor) -> O.Found:
  O.UOp.new(Tensor.ar(t), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})

def tn_ceil.c1t(+c1: O.Found) -> Tensor:
  tn_alu.put(c1)

def tn_ceil.bp1(+t: Tensor, +b: Tensor, +c1: O.Found) -> Tensor:
  tn_add(b, tn_ceil.c1t(c1))

def tn_ceil.go(+t: Tensor, +gt: Tensor, +bp1: Tensor, +b: Tensor) -> Tensor:
  tn_where(gt, bp1, b)

def tn_ceil(+t: Tensor) -> Tensor:
  +c1 = tn_ceil.c1(t)
  +b = tn_ceil.b(t)
  tn_ceil.go(t, tn_ceil.gt(t, b), tn_ceil.bp1(t, b, c1), b)

# `floor` -- elementwise.py:662. `(self < (b := self.trunc())).where(b-1, b)`. Same shape as
def tn_floor.b(+t: Tensor) -> Tensor:
  tn_trunc(t)

def tn_floor.lt(+t: Tensor, +b: Tensor) -> Tensor:
  tn_cmplt(t, b)

def tn_floor.c1(+t: Tensor) -> O.Found:
  O.UOp.new(Tensor.ar(t), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})

def tn_floor.c1t(+c1: O.Found) -> Tensor:
  tn_alu.put(c1)

def tn_floor.bm1(+t: Tensor, +b: Tensor, +c1: O.Found) -> Tensor:
  tn_sub(b, tn_floor.c1t(c1))

def tn_floor.go(+t: Tensor, +lt: Tensor, +bm1: Tensor, +b: Tensor) -> Tensor:
  tn_where(lt, bm1, b)

def tn_floor(+t: Tensor) -> Tensor:
  +c1 = tn_floor.c1(t)
  +b = tn_floor.b(t)
  tn_floor.go(t, tn_floor.lt(t, b), tn_floor.bm1(t, b, c1), b)

# `maximum` -- elementwise.py:378. `self._binop(Ops.MAX, x, False)`. Same shape as
def tn_maximum.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsMAX{})
    case False{}: tn_binop(lhs, rhs, O.OpsMAX{})

def tn_maximum(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_maximum.go(False{}, lhs, rhs)

# `lshift` -- elementwise.py:347. `self._binop(Ops.SHL, x, False)`. Same shape as
def tn_lshift.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsSHL{})
    case False{}: tn_binop(lhs, rhs, O.OpsSHL{})

def tn_lshift(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_lshift.go(False{}, lhs, rhs)

def tn_rlshift(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_lshift.go(True{}, lhs, rhs)

# `rshift` -- elementwise.py:355. Same shape with `OpsSHR{}` instead.
def tn_rshift.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsSHR{})
    case False{}: tn_binop(lhs, rhs, O.OpsSHR{})

def tn_rshift(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_rshift.go(False{}, lhs, rhs)

def tn_rrshift(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_rshift.go(True{}, lhs, rhs)

# (mixin/elementwise.py:393) has NO MIN -- it is `self._broadcasted(x)` then a dtype branch, and
def tn_cmpeq.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsCMPEQ{})
    case False{}: tn_binop(lhs, rhs, O.OpsCMPEQ{})

def tn_cmpeq(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_cmpeq.go(False{}, lhs, rhs)

# `ne` -- elementwise.py:332 AT `f5ac54685074` -- is `self.eq(x).logical_not()`, and
def tn_cmpne.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_logical_not(tn_binop(rhs, lhs, O.OpsCMPEQ{}))
    case False{}: tn_logical_not(tn_binop(lhs, rhs, O.OpsCMPEQ{}))

def tn_cmpne(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_cmpne.go(False{}, lhs, rhs)

# `__and__` -- elementwise.py:285, via `bitwise_and` at elementwise.py:159
def tn_and.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsAND{})
    case False{}: tn_binop(lhs, rhs, O.OpsAND{})

def tn_and(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_and.go(False{}, lhs, rhs)

def tn_rand(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_and.go(True{}, lhs, rhs)

# `__or__` -- elementwise.py:288, via `bitwise_or` at elementwise.py:173
def tn_or.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsOR{})
    case False{}: tn_binop(lhs, rhs, O.OpsOR{})

def tn_or(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_or.go(False{}, lhs, rhs)

def tn_ror(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_or.go(True{}, lhs, rhs)

# `__xor__` -- elementwise.py:291, via `bitwise_xor` at elementwise.py:187
def tn_xor.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsXOR{})
    case False{}: tn_binop(lhs, rhs, O.OpsXOR{})

def tn_xor(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_xor.go(False{}, lhs, rhs)

def tn_rxor(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_xor.go(True{}, lhs, rhs)

# `maximum` -- elementwise.py:378. `return self._binop(Ops.MAX, x, False)`. The
def tn_max(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_binop(lhs, rhs, O.OpsMAX{})

# `__lshift__` -- elementwise.py:366, via `lshift` at elementwise.py:344
def tn_pow.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsPOW{})
    case False{}: tn_binop(lhs, rhs, O.OpsPOW{})

def tn_pow(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_pow.go(False{}, lhs, rhs)

def tn_rpow(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_pow.go(True{}, lhs, rhs)

# `__floordiv__` -- elementwise.py:279. `return self.div(x, rounding_mode="floor")`, and
def tn_fdiv.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsDIV{})
    case False{}: tn_binop(lhs, rhs, O.OpsDIV{})

def tn_fdiv(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_fdiv.go(False{}, lhs, rhs)

def tn_rfdiv(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_fdiv.go(True{}, lhs, rhs)

# `__mod__` -- elementwise.py:282, via `mod` at elementwise.py:202
def tn_mod.go(reverse: Bool, +lhs: Tensor, +rhs: Tensor) -> Tensor:
  match reverse:
    case True{}: tn_binop(rhs, lhs, O.OpsMOD{})
    case False{}: tn_binop(lhs, rhs, O.OpsMOD{})

def tn_mod(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_mod.go(False{}, lhs, rhs)

def tn_rmod(+lhs: Tensor, +rhs: Tensor) -> Tensor:
  tn_mod.go(True{}, lhs, rhs)

# `__ge__` -- elementwise.py:327. `return (self < x).logical_not()`. `logical_not`
def tn_dunder_ge(+t: Tensor, +x: Tensor) -> Tensor:
  tn_logical_not(tn_cmplt(t, x))

# `__le__` -- elementwise.py:330. `return (self > x).logical_not()`. The chain
def tn_dunder_le(+t: Tensor, +x: Tensor) -> Tensor:
  tn_logical_not(tn_rcmplt(t, x))

# `eq` -- elementwise.py:335 AT `f5ac54685074` -- is `self._binop(Ops.CMPEQ, x, False)`, so
def tn_eq(+t: Tensor, +x: Tensor) -> Tensor:
  tn_cmpeq(t, x)

# `isnan` -- elementwise.py:603. `return self != self`. The CMPNE node has the
def tn_isnan(+t: Tensor) -> Tensor:
  tn_cmpne(t, t)

# `isfinite` -- elementwise.py:623. `(self.isinf() | self.isnan()).logical_not()`.
def tn_isfinite.cinf(+ar: O.Arena) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CFloat{F32.mul(1.0e30, 1.0e30)}}, O.TNone{})
def tn_isfinite.cneginf(+ar: O.Arena) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CFloat{F32.neg(F32.mul(1.0e30, 1.0e30))}}, O.TNone{})
def tn_isfinite.ct(+c: O.Found) -> Tensor:
  tn_new(O.Found.ar(c), O.Found.i(c))
# `self.eq(inf)` -- `eq` IS `_binop(Ops.CMPEQ, x, False)` (`mixin/elementwise.py:335-336` AT
def tn_isfinite.eqarm(+t: Tensor, +c: Tensor) -> Tensor:
  tn_binop(t, c, O.OpsCMPEQ{})
def tn_isfinite.armul(+eq: Tensor) -> Tensor:
  +tc = O.UOp.new(Tensor.ar(eq), O.OpsCONST{}, Nil{}, O.APy{O.CBool{True{}}}, O.TNone{})
  tn_alu.of(O.Found.ar(tc), Tensor.u(eq), O.OpsMUL{}, [O.Found.i(tc)])

# `promote` -- elementwise.py:29-33, `_broadcasted`'s inner closure, for `self` ALONE against
def tn_isfinite.promote.arm(same: Bool, isc: Bool, +fx: F.Folded, +t: Tensor, +od: S.Dt, +wd: S.Dt) -> Tensor:
  match same isc:
    case True{}  _       : t
    case False{} True{}  : tn_alu.put(W.wk_remint(4n, D.md_ar(fx), Tensor.u(t), wd))
    case False{} False{} : tn_alu.put(D.cast_at(fx, Tensor.u(t), od))

def tn_isfinite.promote.at(inv: Bool, wc: Bool, same: Bool, +fx: F.Folded, +t: Tensor, +od: S.Dt, +wd: S.Dt) -> Tensor:
  match inv wc:
    case True{}  _        : t
    case False{} True{}   : tn_isfinite.promote.arm(same, True{}, fx, t, od, wd)
    case False{} False{}  : tn_alu.put(D.cast_at(fx, Tensor.u(t), od))

def tn_isfinite.promote(+t: Tensor) -> Tensor:
  +fx = F.folded(Tensor.ar(t))
  +od = F.least_upper.of(D.md_dt(fx, Tensor.u(t)), S.weakfloat())
  +wd = W.weak_dtype(od)
  tn_isfinite.promote.at(O.UOp.is_invalid(D.md_ar(fx), Tensor.u(t)),
    W.wk_is_weak_const(fx, Tensor.u(t)), D.md_dt_eq(D.md_dt(fx, Tensor.u(t)), wd), fx, t, od, wd)

def tn_isfinite.isinf_part(+t: Tensor) -> Tensor:
  +p = tn_isfinite.promote(t)
  +ep = tn_isfinite.armul(tn_isfinite.eqarm(p, tn_isfinite.ct(tn_isfinite.cinf(Tensor.ar(p)))))
  +en = tn_isfinite.armul(tn_isfinite.eqarm(p, tn_isfinite.ct(tn_isfinite.cneginf(Tensor.ar(ep)))))
  tn_alu.of(Tensor.ar(en), Tensor.u(ep), O.OpsADD{}, [Tensor.u(en)])
def tn_isfinite.nan_in(+ar: O.Arena, uop: U32) -> Tensor:
  tn_isnan(tn_new(ar, uop))
def tn_isfinite(+t: Tensor) -> Tensor:
  +inf_part = tn_isfinite.isinf_part(t)
  tn_logical_not(tn_binop(inf_part, tn_isfinite.nan_in(Tensor.ar(inf_part), Tensor.u(t)), O.OpsOR{}))

# `_apply_uop` -- tensor.py:104-113. `new_uop: UOp = fxn(*[t.uop for t in srcs], kwargs)`
def tn_wrap_uop(+ar: O.Arena, uop: U32) -> Tensor:
  tn_new(ar, uop)

# `const` -- tensor.py:122. `Tensor(UOp.const(b, dtype))`.
def tn_const(+ar: O.Arena, v: O.Const) -> Tensor:
  tn_alu.put(O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{v}, O.TNone{}))

# `is_param_` -- tensor.py:124-126. `self.is_param = is_param; return self` is
def tn_is_param_(+t: Tensor, is_param: Bool) -> Tensor:
  Tensor{Tensor.ar(t), Tensor.u(t), is_param, Tensor.grad_of(t)}

# `__hash__` -- tensor.py:134. `return id(self)`, and an arena index IS a graph node's
def tn_hash(+t: Tensor) -> U32:
  Tensor.u(t)

# `__bool__` -- tensor.py:136. `raise TypeError("__bool__ on Tensor is not defined")`.
def tn_len.first(ds: List<&2, O.Sint>) -> Maybe<&2, U32>:
  match ds:
    case Nil{}: None{}
    case d <> _: Some{O.SInt.u(d)}

def tn_len.of(m: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, U32>:
  match m:
    case Some{ds}: tn_len.first(ds)
    case None{}: None{}

def tn_len(+t: Tensor) -> Maybe<&2, U32>:
  tn_len.of(tn_dims(t))

# `__repr__` -- tinygrad/tensor.py:127-130. `f"<UOp {ld.device} {ld.shape}

def dt_name.of(dt: S.Dt) -> String:
  match dt:
    case S.Dt{pri, bits, cls, nm}: nm

def dt_name(dt: S.Dt) -> String:
  dt_name.of(dt)

def sint_text.of(s: O.Sint) -> String:
  match s:
    case O.SI{i}: H.i64_text(i)
    case _: "0"

def sint_text(s: O.Sint) -> String:
  sint_text.of(s)

def tn_repr.dims.go(ds: List<&2, O.Sint>, +acc: String) -> String:
  match ds:
    case Nil{}: acc
    case d <> t: tn_repr.dims.go(t, String.concat([acc, sint_text(d), ", "]))

def tn_repr.dims(shape: Maybe<&2, List<&2, O.Sint>>) -> String:
  match shape:
    case Some{ds}: String.concat(["(", tn_repr.dims.go(ds, ""), ")"])
    case _: "()"

def tn_repr.devname(+dev: Maybe<&2, S.Dev>) -> String:
  match dev:
    case Some{S.D1{tag}}: U32.show(tag)
    case _: "None"

def tn_repr.grad.of(none: Bool) -> String:
  match none:
    case True{}: "None"
    case _: "0"

def tn_repr.grad(g: U32) -> String:
  tn_repr.grad.of(U32.is_zero(g))

def tn_repr.dt.of(m: Maybe<&2, S.Dt>) -> S.Dt:
  match m:
    case Some{d}: d
    case None{}: S.void()

def tn_repr.dt(+t: Tensor) -> S.Dt:
  tn_repr.dt.of(tn_dtype(t))

def tn_repr.of(+dev: Maybe<&2, S.Dev>, shape: Maybe<&2, List<&2, O.Sint>>, dt: S.Dt, g: U32) -> String:
  String.concat(["<Tensor <UOp ", tn_repr.devname(dev), " ", tn_repr.dims(shape), " ", dt_name(dt),
    "> on ", tn_repr.devname(dev), " with grad ", tn_repr.grad(g), ">"])

def tn_repr(+t: Tensor) -> String:
  tn_repr.of(tn_dev(t), tn_dims(t), tn_repr.dt(t), Tensor.grad_of(t))

# __init__ -- tensor.py:57-99. The dispatch over what `data` IS. The isinstance ladder over

type Data1 is Data:
  DNone{}                    # data is None                     -- tensor.py:72
  DConst{v: O.Const}         # isinstance(data, ConstType)      -- tensor.py:74
  DMade{i: O.Found}          # list/tuple/bytes/ndarray/Path: the uop the maker already
# TODO(p3) ops.py:610  symbol=UOp.const  -- `UOp.const(0.0, _dtype)`, an F32 literal.
def tn_init.none() -> Maybe<&2, O.Found>:
  None{}

def tn_init.arm(+d: Data1) -> Maybe<&2, O.Found>:
  match d:
    case DNone{}: tn_init.none()
    case DConst{v}: Some{O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{v}, O.TNone{})}
    case DMade{i}: Some{i}

def tn_init.keep(+i: O.Found) -> Maybe<&2, U32>:
  Some{O.Found.i(i)}

# `if self.match_dtype == (dtype,): return self` (ops.py:1512) -- the early-out IS
def tn_cast.dt_is.of(m: Maybe<&2, S.Dt>, +d: S.Dt) -> Bool:
  match m:
    case Some{got}: O.eq_dt(got, d)
    case None{}: False{}

def tn_cast.dt_is(+ar: O.Arena, +i: U32, +d: S.Dt) -> Bool:
  tn_cast.dt_is.of(tn_dtype(tn_wrap_uop(ar, i)), d)

def tn_cast.node(+ar: O.Arena, +i: U32, +d: S.Dt) -> Tensor:
  tn_alu.put(O.UOp.new(ar, O.OpsCAST{}, [i], O.ADt{d}, O.TNone{}))

def tn_cast.put.of(same: Bool, +ar: O.Arena, +i: U32, +d: S.Dt) -> Maybe<&2, Tensor>:
  match same:
    case True{}: Some{tn_wrap_uop(ar, i)}
    case _: Some{tn_cast.node(ar, i, d)}

def tn_cast.put(+ar: O.Arena, +i: U32, +d: S.Dt) -> Maybe<&2, Tensor>:
  tn_cast.put.of(tn_cast.dt_is(ar, i, d), ar, i, d)

def tn_cast.go(ar: O.Arena, i: U32, dt: Maybe<&2, S.Dt>) -> Maybe<&2, Tensor>:
  match dt:
    case Some{d}: tn_cast.put(ar, i, d)
    case _: Some{tn_wrap_uop(ar, i)}

def tn_cast.of(ar: O.Arena, m: Maybe<&2, U32>, dt: Maybe<&2, S.Dt>) -> Maybe<&2, Tensor>:
  match m:
    case Some{i}: tn_cast.go(ar, i, dt)
    case None{}: None{}

# data.copy_to_device(_device)` (tensor.py:94) is WALL 2 (`copy_to_device` is
def tn_init.of(m: Maybe<&2, O.Found>, dt: Maybe<&2, S.Dt>) -> Maybe<&2, Tensor>:
  match m:
    case Some{+i}: tn_cast.of(O.Found.ar(i), tn_init.keep(i), dt)
    case None{}: None{}

def tn_init(d: Data1, dt: Maybe<&2, S.Dt>) -> Maybe<&2, Tensor>:
  tn_init.of(tn_init.arm(d), dt)

# `replace` -- tensor.py:227-234. `assert self.shape == x.shape, f"replace shape

def tn_replace.same.go(xs: List<&2, O.Sint>, b: Maybe<&2, List<&2, O.Sint>>) -> Bool:
  match b:
    case Some{ys}: F.eq_sints(xs, ys)
    case None{}: False{}

def tn_replace.same.of(+a: Maybe<&2, List<&2, O.Sint>>, b: Maybe<&2, List<&2, O.Sint>>) -> Bool:
  match a:
    case Some{xs}: tn_replace.same.go(xs, b)
    case None{}: False{}

def tn_replace.same(+t: Tensor, +x: Tensor) -> Bool:
  tn_replace.same.of(tn_dims(t), tn_dims(x))

def tn_replace.of(same: Bool, +t: Tensor, +x: Tensor) -> Maybe<&2, Tensor>:
  match same:
    case True{}: Some{tn_new(Tensor.ar(t), Tensor.u(x))}
    case _: None{}
def tn_replace(+t: Tensor, +x: Tensor) -> Maybe<&2, Tensor>:
  tn_replace.of(tn_replace.same(t, x), t, x)

# `as_param` -- tensor.py:153-154. `def as_param(self, slot): return
def tn_as_param.of(slot: U32, +src: O.ParamArg) -> O.ParamArg:
  # states), and `param_like` CLEARS `val` upstream (ops.py:1300) so re-slotting a bound
  O.ParamArg{slot, O.ParamArg.dtype(src), None{}, None{},
    S.AGlobal{}, O.ParamArg.device(src), False{}, None{}, None{}, False{}, None{}, None{}}

def tn_as_param.go(pa: O.ParamArg, +ar: O.Arena, slot: U32) -> Maybe<&2, Tensor>:
  +ns = O.UOp.new(ar, O.OpsPARAM{}, Nil{},
    O.AParam{tn_as_param.of(slot, pa)}, O.TNone{})
  Some{tn_new(O.Found.ar(ns), O.Found.i(ns))}

def tn_as_param.src(arg: O.Arg, +ar: O.Arena, slot: U32) -> Maybe<&2, Tensor>:
  match arg:
    case O.AParam{pa}: tn_as_param.go(pa, ar, slot)
    case _: None{}

def tn_as_param(+ar: O.Arena, +t: Tensor, slot: U32) -> Maybe<&2, Tensor>:
  tn_as_param.src(O.Node.arg(O.Arena.node(ar, Tensor.u(t))), ar, slot)

# `shape_to_shape_arg` -- ops.py:104. `src = tuple(x if isinstance(x, UOp) else

type SArg is Data:
  SArg{ar: O.Arena, ys: List<&2, U32>}

def SArg.ar(+a: SArg) -> O.Arena:
  match a:
    case SArg{ar, ys}: ar

def SArg.ys(+a: SArg) -> List<&2, U32>:
  match a:
    case SArg{ar, ys}: ys

def tn_sarg.push(+a: SArg, c: O.Const) -> SArg:
  +k = O.UOp.new(SArg.ar(a), O.OpsCONST{}, Nil{}, O.APy{c}, O.TNone{})
  SArg{O.Found.ar(k), List.append(&2, U32, SArg.ys(a), [O.Found.i(k)])}

def tn_sarg.acc(ds: List<&2, O.Const>, +a: SArg) -> SArg:
  match ds:
    case Nil{}: a
    case c <> t: tn_sarg.acc(t, tn_sarg.push(a, c))

def tn_shape_arg.k(+ys: List<&2, U32>, +ar: O.Arena, one: Bool) -> O.Found:
  match one:
    case True{}: O.Found{ar, Maybe.default(&2, U32, List.get(&2, U32, ys, 0n), 0)}
    case _: O.UOp.new(ar, O.OpsSTACK{}, ys, O.ANone{}, O.TNone{})

def tn_shape_arg.n(+ys: List<&2, U32>, +ar: O.Arena, n: Nat) -> O.Found:
  match n:
    case 0n: O.UOp.new(ar, O.OpsSTACK{}, ys, O.ANone{}, O.TNone{})
    case _: tn_shape_arg.k(ys, ar, Nat.is_eq(n, 1n))

def tn_shape_arg.of(+ys: List<&2, U32>, +ar: O.Arena) -> O.Found:
  tn_shape_arg.n(ys, ar, List.length(&2, U32, ys))

def tn_shape_arg(+a: SArg) -> O.Found:
  tn_shape_arg.of(SArg.ys(a), SArg.ar(a))

# THE TABLE IS IN `.agents/slop/tables/tensor-1615.md` -- THE MOVEMENT DISPATCH. `_mop` (tensor.py:499) is
type MopArg is Data:
  ADims{ds: List<&2, O.Const>}                 # RESHAPE / EXPAND: `src_args = [arg]`
  APairs{lo: List<&2, O.Const>, hi: List<&2, O.Const>}  # PAD / SHRINK: `list(zip(*arg))`
  AOrder{ys: List<&2, U32>}                    # PERMUTE / FLIP: `src_args = []`

# (ops.py:823-826). The `assert` is the fold's RESHAPE gap again, so the LENGTH is
def tn_mop.noop.of(+op: O.Op, n: Nat) -> Bool:
  match n:
    case 0n: O.op_in([O.OpsEXPAND{}, O.OpsSHRINK{}, O.OpsPAD{}], op)
    case _: False{}

def tn_mop.arg_len.of(+arg: MopArg) -> Nat:
  match arg:
    case ADims{ds}: List.length(&2, O.Const, ds)
    case APairs{lo, hi}: List.length(&2, O.Const, lo)
    case AOrder{ys}: List.length(&2, U32, ys)

def tn_mop.arg_len(+arg: MopArg) -> Nat:
  tn_mop.arg_len.of(arg)

def tn_mop.noop(+op: O.Op, +arg: MopArg) -> Bool:
  tn_mop.noop.of(op, tn_mop.arg_len(arg))

def tn_mop.usr1(+ar: O.Arena, ds: List<&2, O.Const>) -> O.Found:
  tn_shape_arg(tn_sarg.acc(ds, SArg{ar, Nil{}}))

def tn_mop.node2(+ar: O.Arena, +self: U32, +op: O.Op, srcs: List<&2, U32>) -> O.Found:
  O.UOp.new(ar, op, List.append(&2, U32, [self], srcs), O.ANone{}, O.TNone{})

# `UOp(op, src=(self,)+UOp.sink(*usrcs).simplify().src)` (ops.py:835), and it takes

def tn_mop.node.of(+ar: O.Arena, +self: U32, +op: O.Op, +usrcs: List<&2, U32>, +sk: O.Found) -> O.Found:
  tn_mop.node2(O.Found.ar(sk), self, op, O.Node.src(O.Arena.node(O.Found.ar(sk), O.Found.i(sk))))
def tn_mop.node(+ar: O.Arena, +self: U32, +op: O.Op, +usrcs: List<&2, U32>) -> O.Found:
  tn_mop.node.of(ar, self, op, usrcs, O.UOp.new(ar, O.OpsSINK{}, usrcs, O.ANone{}, O.TNone{}))
def tn_mop.dims2(+self: U32, +op: O.Op, +f: O.Found) -> O.Found:
  tn_mop.node(O.Found.ar(f), self, op, [O.Found.i(f)])

# `[shape_to_shape_arg(a) for a in src_args]` (ops.py:832-834). Concatenating the raw

def tn_mop.dims(+ar: O.Arena, +self: U32, +op: O.Op, ds: List<&2, O.Const>) -> O.Found:
  tn_mop.dims2(self, op, tn_mop.usr1(ar, ds))


def tn_mop.pairs2(+ar: O.Arena, +self: U32, +op: O.Op, usrcs: List<&2, U32>) -> O.Found:
  tn_mop.node(ar, self, op, usrcs)

# `if len(usrcs) == 0: return UOp(op, src=(self,), arg=arg)` (ops.py:834) -- `arg` is
def tn_mop.pairs(+ar: O.Arena, +self: U32, +op: O.Op, lo: List<&2, O.Const>, hi: List<&2, O.Const>) -> O.Found:
  +a = tn_shape_arg(tn_sarg.acc(lo, SArg{ar, Nil{}}))
  +b = tn_shape_arg(tn_sarg.acc(hi, SArg{O.Found.ar(a), Nil{}}))
  tn_mop.pairs2(O.Found.ar(b), self, op, [O.Found.i(a), O.Found.i(b)])
# NOT AN `arg` -- AND THIS IS UPSTREAM's `_mop` (`ops.py:784-791`):
def tn_mop.order(+ar: O.Arena, +self: U32, +op: O.Op, ys: List<&2, U32>) -> O.Found:
  +a = tn_shape_arg.of(ys, ar)
  tn_mop.node(O.Found.ar(a), self, op, [O.Found.i(a)])

def tn_mop.usr(+ar: O.Arena, +self: U32, +op: O.Op, +arg: MopArg) -> O.Found:
  match arg:
    case ADims{ds}: tn_mop.dims(ar, self, op, ds)
    case APairs{lo, hi}: tn_mop.pairs(ar, self, op, lo, hi)
    case AOrder{ys}: tn_mop.order(ar, self, op, ys)

def tn_mop.of(noop: Bool, +ar: O.Arena, +self: U32, +op: O.Op, +arg: MopArg) -> O.Found:
  match noop:
    case True{}: O.Found{ar, self}
    case _: tn_mop.usr(ar, self, op, arg)

def tn_mop(+ar: O.Arena, +self: U32, +op: O.Op, +arg: MopArg) -> O.Found:
  tn_mop.of(tn_mop.noop(op, arg), ar, self, op, arg)

# `_rop` -- ops.py:655, hoisted. Six steps:
def tn_rop.ins(+x: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match acc:
    case Nil{}: [x]
    case y <> t: List.append(&2, U32, [Bool.pick(U32, U32.is_lt(x, y), x, y)],
      Bool.pick(List<&2, U32>, U32.is_lt(x, y), acc, tn_rop.ins(x, t)))


def tn_rop.sorted.go(+axis: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match axis:
    case Nil{}: acc
    case x <> t: tn_rop.sorted.go(t, tn_rop.ins(x, acc))

def tn_rop.sorted(+axis: List<&2, U32>) -> List<&2, U32>:
  tn_rop.sorted.go(axis, Nil{})

def tn_rop.len(+axis: List<&2, U32>) -> Nat:
  List.length(&2, U32, axis)

def tn_rop.dim.of(m: Maybe<&2, O.Sint>) -> O.Sint:
  match m:
    case Some{s}: s
    case _: F.sint_of(1)

def tn_rop.dim(+k: List<&2, O.Sint>, +x: U32) -> O.Sint:
  tn_rop.dim.of(List.get(&2, O.Sint, k, U32.to_nat(x)))

def tn_rop.ne1(+axis: List<&2, U32>, +acc: List<&2, U32>, +k: List<&2, O.Sint>) -> List<&2, U32>:
  match axis:
    case Nil{}: acc
    case +x <> t: tn_rop.ne1(t, Bool.pick(List<&2, U32>, F.bcast_dim.is_uop_or_ne_1(tn_rop.dim(k, x)),
      List.append(&2, U32, acc, [x]), acc), k)

def tn_rop.ne1.of(ds: Maybe<&2, List<&2, O.Sint>>, +axis: List<&2, U32>) -> Maybe<&2, List<&2, U32>>:
  match ds:
    case Some{k}: Some{tn_rop.ne1(axis, Nil{}, k)}
    case _: None{}

def tn_rop.red2.of(src: U32, +ar: O.Arena, op: O.Op, +rn: List<&2, U32>) -> O.Found:
  O.UOp.new(ar, O.OpsREDUCE{}, [src], O.AReduce{op, U32.from_nat(tn_rop.len(rn))}, O.TNone{})

# (ops.py:631), and mixin/movement.py:229's identity test hoisted. THE PERMUTE IS THE
def tn_rop.cnt.of(m: Maybe<&2, List<&2, O.Sint>>) -> U32:
  match m:
    case Some{ds}: U32.from_nat(List.length(&2, O.Sint, ds))
    case _: 0

def tn_rop.cnt(m: Maybe<&2, List<&2, O.Sint>>) -> U32: tn_rop.cnt.of(m)

def tn_rop.nd(ar: O.Arena, +self: U32) -> U32:
  tn_rop.cnt(tn_dims(tn_new(ar, self)))

# the complement of the reduce axes, in order: `i for i in range(ndim) if i not in rn`.
def tn_rop.has(+xs: List<&2, U32>, +k: U32) -> Bool:
  match xs:
    case Nil{}: False{}
    case +x <> t: Bool.or(U32.is_eq(x, k), tn_rop.has(t, k))

def tn_rop.others.go(+ks: List<&2, U32>, +rn: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ks:
    case Nil{}: acc
    case +k <> t:
      tn_rop.others.go(t, rn,
        Bool.pick(List<&2, U32>, tn_rop.has(rn, k), acc, List.append(&2, U32, acc, [k])))

def tn_rop.range.go(fuel: Nat, +n: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match fuel:
    case 0n: acc
    case 1n++p:
      +v = U32.sub(U32.sub(n, U32.from_nat(p)), 1)
      tn_rop.range.go(p, n, List.append(&2, U32, acc, [v]))

def tn_rop.perm.list(+ar: O.Arena, +self: U32, +rn: List<&2, U32>) -> List<&2, U32>:
  +nd = tn_rop.nd(ar, self)
  List.concat(&2, U32, [rn, tn_rop.others.go(tn_rop.range.go(U32.to_nat(nd), nd, Nil{}), rn, Nil{})])

def tn_rop.perm.of(is_id: Bool, +ar: O.Arena, +self: U32, +pn: List<&2, U32>) -> O.Found:
  match is_id:
    case True{}: O.Found{ar, self}
    case _:
      +sk = O.shape_arg_found(ar, pn)
      O.UOp.new(O.Found.ar(sk), O.OpsPERMUTE{}, [self, O.Found.i(sk)], O.ANone{}, O.TNone{})

def tn_rop.lead.go(+rn: List<&2, U32>, +i: U32, ok: Bool) -> Bool:
  match rn:
    case Nil{}: ok
    case +x <> t: tn_rop.lead.go(t, U32.add(i, 1), Bool.and(ok, U32.is_eq(x, i)))

def tn_rop.lead(+rn: List<&2, U32>) -> Bool: tn_rop.lead.go(rn, 0, True{})

def tn_rop.perm(+ar: O.Arena, +self: U32, +axis: List<&2, U32>, +rn: List<&2, U32>) -> O.Found:
  tn_rop.perm.of(tn_rop.lead(rn), ar, self, tn_rop.perm.list(ar, self, rn))

def tn_rop.red2(+ar: O.Arena, +self: U32, op: O.Op, +axis: List<&2, U32>, +rn: List<&2, U32>) -> O.Found:
  +p = tn_rop.perm(ar, self, axis, rn)
  tn_rop.red2.of(O.Found.i(p), O.Found.ar(p), op, rn)

def tn_rop.reduce.of(r: Maybe<&2, List<&2, U32>>, +ar: O.Arena, +self: U32, op: O.Op, +axis: List<&2, U32>) -> O.Found:
  match r:
    case Some{rn}: tn_rop.red2(ar, self, op, axis, rn)
    case None{}: O.Found{ar, self}

def tn_rop.reduce(+ar: O.Arena, +self: U32, op: O.Op, +axis: List<&2, U32>) -> O.Found:
  tn_rop.reduce.of(tn_rop.ne1.of(tn_dims(tn_new(ar, self)), axis), ar, self, op, axis)

def tn_rop.of(saxis: List<&2, U32>, n: Nat, +ar: O.Arena, +self: U32, op: O.Op) -> O.Found:
  match n:
    case 0n: O.Found{ar, self}
    case _: tn_rop.reduce(ar, self, op, saxis)

def tn_rop(+ar: O.Arena, +self: U32, op: O.Op, +axis: List<&2, U32>) -> O.Found:
  tn_rop.of(tn_rop.sorted(axis), tn_rop.len(axis), ar, self, op)

# `assign` -- tensor.py:236-274. NINE branches, and the SPINE is the only one that
def tn_assign_store(+ar: O.Arena, +self: U32, +x: U32) -> O.Found:
  +st = O.UOp.new(ar, O.OpsSTORE{}, [self, x], O.ANone{}, O.TNone{})
  O.UOp.after(O.Found.ar(st), self, [O.Found.i(st)])

# the `ib` walk, tensor.py:261. `GroupOp.movement` IS ported, so the op test is ported
def tn_ib_walk.of(mv: Bool, +ar: O.Arena, +self: U32) -> U32:
  match mv:
    case True{}: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)
    case _: self

def tn_ib_walk(+ar: O.Arena, +self: U32) -> U32:
  tn_ib_walk.of(O.GroupOp.movement(O.Node.op(O.Arena.node(ar, self))), ar, self)

# TODO(p3) tensor.py:236  assign's other eight arms -- WALL 2 (`_buffer`,

def tn_need_grad.is_float.go(m: Maybe<&2, S.Dt>) -> Bool:
  match m:
    case Some{dt}: S.Dt.is_float(dt)
    case None{}: False{}

def tn_need_grad.wanted.of(in_graph: Bool, m: Maybe<&2, S.Dt>) -> Bool:
  match in_graph:
    case True{}: tn_need_grad.is_float.go(m)
    case _: False{}

def tn_need_grad.wanted(+all_uops: List<&2, U32>, +ar: O.Arena, +u: U32) -> Bool:
  tn_need_grad.wanted.of(Tensors.member(u, all_uops), tn_dtype(tn_new(ar, u)))

def tn_need_grad.put.of(keep: Bool, +u: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match keep:
    case True{}: List.append(&2, U32, acc, [u])
    case _: acc

def tn_need_grad.put(+all_uops: List<&2, U32>, +ar: O.Arena, +u: U32, acc: List<&2, U32>) -> List<&2, U32>:
  tn_need_grad.put.of(tn_need_grad.wanted(all_uops, ar, u), u, acc)

def tn_need_grad.go(+all_uops: List<&2, U32>, +ar: O.Arena, +ts: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ts:
    case Nil{}: acc
    case u <> t: tn_need_grad.go(all_uops, ar, t, tn_need_grad.put(all_uops, ar, u, acc))

def tn_need_grad(+ar: O.Arena, self: U32, scope: Tensors) -> List<&2, U32>:
  tn_need_grad.go(O.UOp.toposort(O.Arena.budget(ar), ar, self), ar, Tensors.ts(scope), Nil{})

# THE ZIP -- tensor.py:490-494. `zip(tensors_need_grad, self.gradient(*tensors_need_grad,
def tn_bwd_slot(hit: Maybe<&2, G.GSlot>) -> U32:
  match hit:
    case Some{sl}: G.GSlot.v_of(sl)
    case _: 0

def tn_bwd_gs.go(+g: G.Grads, ts: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ts:
    case Nil{}: acc
    case u <> t: List.append(&2, U32, [tn_bwd_slot(G.gslot(g, u))], tn_bwd_gs.go(g, t, acc))

def tn_bwd_gs(+g: G.Grads, ts: List<&2, U32>) -> List<&2, U32>:
  tn_bwd_gs.go(g, ts, Nil{})

def tn_bwd_write.go(+ar: O.Arena, +t: Tensor, g: U32, acc: List<&2, Tensor>) -> List<&2, Tensor>:
  List.append(&2, Tensor, [Tensor.grad_set(t, g)], acc)

def tn_bwd_pair.go(+ar: O.Arena, ts: List<&2, U32>, gs: List<&2, U32>, acc: List<&2, Tensor>) -> List<&2, Tensor>:
  match ts gs:
    case Nil{} _: acc
    case Nil{} _ <> _: acc
    case _ <> _ Nil{}: acc
    case u <> t g <> r: tn_bwd_write.go(ar, tn_new(ar, u), g, tn_bwd_pair.go(ar, t, r, acc))

def tn_bwd_pair(+ar: O.Arena, ts: List<&2, U32>, gs: List<&2, U32>) -> List<&2, Tensor>:
  tn_bwd_pair.go(ar, ts, gs, Nil{})

type Bwd is Data:
  Bwd{ar: O.Arena, gs: List<&2, U32>, ts: List<&2, Tensor>}

# `backward`'s zip -- tensor.py:490-494. `ts` is `tensors_need_grad` (the filter above, in
def tn_backward.of(+ar: O.Arena, +ts: List<&2, U32>, +root: U32, root_grad: U32) -> Bwd:
  +cs = G.compute_gradient(root, root_grad, ts, ar)
  +ga = G.CState.ar_of(cs)
  Bwd{ga, tn_bwd_gs(G.CState.g_of(cs), ts), tn_bwd_pair(ga, ts, tn_bwd_gs(G.CState.g_of(cs), ts))}

def tn_backward(+ar: O.Arena, +root: U32, scope: Tensors, root_grad: U32) -> Bwd:
  tn_backward.of(ar, tn_need_grad(ar, root, scope), root, root_grad)

# TODO(p3) tensor.py:447  backward's other three arms -- `g.clone(device=t.device)` is
type MetaCell is Data:
  MetaCell{st: Maybe<&2, O.Metadata>}

type MetaScope is Data:
  MetaScope{eff: Maybe<&2, O.Metadata>, token: Maybe<&2, O.Metadata>}

type MetaSwap is Data:
  MetaSwap{now: MetaCell, old: Maybe<&2, O.Metadata>}

# `_ContextVar.get` -- tensor.py:570.
def tn_meta_get(c: MetaCell) -> Maybe<&2, O.Metadata>:
  match c:
    case MetaCell{st}: st

# `_ContextVar.set` -- tensor.py:571-573.
def tn_meta_set(c: MetaCell, x: Maybe<&2, O.Metadata>) -> MetaSwap:
  match c:
    case MetaCell{st}: MetaSwap{MetaCell{x}, st}

def MetaSwap.now(s: MetaSwap) -> MetaCell:
  match s:
    case MetaSwap{now, old}: now

def MetaSwap.old(s: MetaSwap) -> Maybe<&2, O.Metadata>:
  match s:
    case MetaSwap{now, old}: old

def MetaScope.eff(s: MetaScope) -> Maybe<&2, O.Metadata>:
  match s:
    case MetaScope{eff, token}: eff

def MetaScope.token(s: MetaScope) -> Maybe<&2, O.Metadata>:
  match s:
    case MetaScope{eff, token}: token

def md_name(m: O.Metadata) -> String:
  match m:
    case O.Metadata{name, backward}: name

def md_show(m: Maybe<&2, O.Metadata>) -> String:
  match m:
    case Some{x}: md_name(x)
    case _: "none"

# `TRACEMETA < 1` -- the guard's FIRST term, tensor.py:578.
def tn_meta_off(tm: U32) -> Bool:
  U32.is_lt(tm, 1)

# `_METADATA.get() is not None` -- the guard's SECOND term.
def tn_meta_is_set(cur: Maybe<&2, O.Metadata>) -> Bool:
  match cur:
    case Some{m}: True{}
    case None{}: False{}

# the guard, tensor.py:578. both terms matter: the first is "tracemeta is off"
def tn_meta_guarded(tm: U32, cur: Maybe<&2, O.Metadata>) -> Bool:
  Bool.or(tn_meta_off(tm), tn_meta_is_set(cur))

# the wrapper, tensor.py:576-584. the call is the caller's, because Bend has
def tn_meta_enter(tm: U32, +c: MetaCell, name: String) -> MetaScope:
  +sw = tn_meta_set(c, Some{O.Metadata{name, False{}}})
  Bool.pick(MetaScope, tn_meta_guarded(tm, tn_meta_get(c)),
    MetaScope{tn_meta_get(c), MetaSwap.old(sw)},
    MetaScope{tn_meta_get(MetaSwap.now(sw)), MetaSwap.old(sw)})

# the skip list, tensor.py:588. upstream's own literal, and it is the portable
def tn_meta_skip() -> List<&2, String>:
  ["__class__", "__del__", "__init__", "__new__", "__repr__", "backward", "sequential", "gradient"]

def tn_meta_excluded(name: String) -> Bool:
  List.contains(String, String.eq, tn_meta_skip(), name)

# at tensor.py:106 and its reader is `UOp.metadata` (ops.py:752), which is
def tn_meta_carries(tm: U32, c: MetaCell, +name: String) -> Maybe<&2, O.Metadata>:
  Bool.pick(Maybe<&2, O.Metadata>, tn_meta_excluded(name),
    None{},
    MetaScope.eff(tn_meta_enter(tm, c, name)))

def g_buf.arg(slot: U32, dt: S.Dt) -> O.ParamArg:
  O.ParamArg{slot, dt, None{}, None{}, S.AGlobal{}, Some{S.D1{0}},
    False{}, None{}, None{}, False{}, None{}, None{}}

def g_buf(+ar: O.Arena, slot: U32, size: U32, dt: S.Dt) -> O.Found:
  O.UOp.new.param(ar, O.OpsBUFFER{}, Some{size}, O.AParam{g_buf.arg(slot, dt)}, O.TNone{})

def g_t4a(+ar: O.Found) -> O.Found:
  g_buf(O.Found.ar(ar), 0, 4, S.int32())

# `oracle-cg.py:36`'s `ParamArg(0, dtypes.float32)` builds and what answers shape `()`.
def g_sbuf(+ar: O.Arena, slot: U32) -> O.Found:
  O.UOp.new.param(ar, O.OpsBUFFER{}, Some{1},
    O.AParam{O.ParamArg{slot, S.single(), None{}, None{}, S.AGlobal{},
      Some{S.D1{0}}, False{}, None{}, None{}, False{}, None{}, None{}}}, O.TNone{})

def g_c1(+f: O.Found) -> O.Found:
  O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})

# --- the printers, and they are ABOVE every row that uses them (see the header) ---

def tn_none(m: Maybe<&2, U32>) -> Bool:
  match m:
    case Some{x}: False{}
    case _: True{}

def tn_none_t(m: Maybe<&2, Tensor>) -> Bool:
  match m:
    case Some{x}: False{}
    case _: True{}

# --- 1-5: the const and alu rows -------------------------------------------------





def tn_rop_arg.put(rop: O.Op, num_axes: U32) -> IO(Unit):
  IO.print(String.concat(["tn_rop_arg=", O.Ops.name.of(rop), "/", U32.show(num_axes)]))

def tn_rop_arg.go(arg: O.Arg) -> IO(Unit):
  match arg:
    case O.AReduce{rop, num_axes}: tn_rop_arg.put(rop, num_axes)
    case _: IO.print("tn_rop_arg=not-a-reduce")
def tn_rop_arg.of(ar: O.Arena, i: U32) -> IO(Unit):
  tn_rop_arg.go(O.Node.arg(O.Arena.node(ar, i)))

# --- 18: the assign spine -------------------------------------------------------

def tn_hash.of(+x: Tensor, y: Tensor, z: Tensor) -> Bool:
  Bool.and(U32.is_eq(tn_hash(x), tn_hash(y)), Bool.not(U32.is_eq(tn_hash(x), tn_hash(z))))

# --- `as_param` -- tensor.py:153-154. TWO ROWS, and neither is enough alone. ---------
def tn_param_slot.of(arg: O.Arg) -> U32:
  match arg:
    case O.AParam{pa}: O.ParamArg.slot(pa)
    case _: O.ParamArg.no_slot()

def tn_asparam_sig.slot(m: Maybe<&2, Tensor>) -> String:
  match m:
    case Some{+t}:
      String.concat(["tn_asparam_slot=",
        U32.show(tn_param_slot.of(O.Node.arg(O.Arena.node(Tensor.ar(t), Tensor.u(t)))))])
    case None{}: "tn_asparam_slot=declined"

def tn_asparam_sig.ne(m: Maybe<&2, Tensor>, src: U32) -> String:
  match m:
    case Some{+t}: String.concat(["tn_asparam_ne=",
      Bool.show(Bool.not(U32.is_eq(tn_param_slot.of(O.Node.arg(O.Arena.node(Tensor.ar(t), Tensor.u(t)))), src)))])
    case None{}: "tn_asparam_ne=declined"

def tn_need_grad.n.of(xs: List<&2, U32>) -> IO(Unit):
  IO.print(String.concat(["tn_needgrad=", U32.show(U32.from_nat(List.length(&2, U32, xs)))]))

def tn_need_grad.n(ar: O.Arena, self: U32, scope: Tensors) -> IO(Unit):
  tn_need_grad.n.of(tn_need_grad(ar, self, scope))

def tn_bwd_last.go(ws: List<&2, Tensor>, acc: U32) -> U32:
  match ws:
    case Nil{}: acc
    case w <> t: tn_bwd_last.go(t, Tensor.grad_of(w))

def tn_holds.of(+x: O.Found, y: O.Found) -> Bool:
  Bool.and(Tensors.holds(Tensors.of_list([O.Found.i(x)]), O.Found.i(x)),
    Bool.not(Tensors.holds(Tensors.of_list([O.Found.i(x)]), O.Found.i(y))))

# --- the metadata lane: tensor.py:567-589 ------------------------------------
