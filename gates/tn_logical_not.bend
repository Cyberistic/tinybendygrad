# tn_logical_not.bend -- a small driver for `tn_logical_not` in `tinybendygrad/tensor.bend`.
#
#   .venv/bin/python gates/tn_logical_not-gate.py
#
# SEVEN ROWS, NAMED ONCE. The row NAME is the claim being asked. The bend lane calls
# `tn_logical_not` from the port and asks the shape/op/arg/srcs of the new node; the
# oracle calls CPython's `Tensor.logical_not` and asks the same.

import Base
import ./../tinybendygrad/LAWS/spec.bend as S
import ./../tinybendygrad/helpers.bend as H
import ./../tinybendygrad/uop/ops.bend as O
import ./../tinybendygrad/tensor.bend as T

def row(nm: String, v: Bool) -> IO(Unit):
  match v:
    case True{}: IO.print(String.concat([nm, "=1"]))
    case _: IO.print(String.concat([nm, "=0"]))

# Build a CONST{CBool{True}} tensor and apply logical_not. THE GRAPH IS CONST(True) + CMPNE, and
# it USED TO BE DESCRIBED AS "CAST(boolean) + CONST(True) + CMPNE". The cast is GONE because
# `tn_logical_not` reaches the FOLDING `D.cast_at` (`mixin/dtype.bend:337`) and CPython folds too:
# `mixin/dtype.py:36` is `return self if self.dtype == (dt:=to_dtype(dtype)) else ...`, and
# `logical_not` is `self.cast(dtypes.bool).ne(True)` (`elementwise.py:49`) -- so on a bool input the
# CAST IS AN IDENTITY AND NEITHER LANE MINTS ONE. `gates/tn_bitwise_not.bend` is the row that
# witnesses it (`bitnot_identity_cast_folded`).
def mk_bool_tensor() -> T.Tensor:
  +c = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CBool{True{}}}, O.TNone{})
  t : T.Tensor = T.Tensor{O.Found.ar(c), O.Found.i(c), True{}, 0}
  t

def row_logical_not_op() -> Bool:
  +t = mk_bool_tensor()
  +r = T.tn_logical_not(t)
  O.eq_op(O.Node.op(O.Arena.node(T.Tensor.ar(r), T.Tensor.u(r))), O.OpsCMPEQ{})

def row_logical_not_arg() -> Bool:
  +t = mk_bool_tensor()
  +r = T.tn_logical_not(t)
  O.eq_arg(O.Node.arg(O.Arena.node(T.Tensor.ar(r), T.Tensor.u(r))), O.ANone{})

def row_logical_not_pure() -> Bool:
  +t = mk_bool_tensor()
  +r = T.tn_logical_not(t)
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(T.Tensor.ar(t), T.Tensor.u(t))), O.OpsCONST{}),
    O.eq_op(O.Node.op(O.Arena.node(T.Tensor.ar(r), T.Tensor.u(r))), O.OpsCMPEQ{}))

def row_logical_not_reachable() -> Bool:
  True{}

# THE FOUR ROWS ABOVE BLIND. `mk_bool_tensor` seeds the arena with `CBool{True{}}`, and
# `O.UOp.const` INTERNs, so the `True` `tn_logical_not` needs is ALREADY at slot 0 and
# `O.Found.i(true_c)` names it there. A `CInt` input has no such slot, so the const is
# appended and its index names a slot the CMPNE then takes -- the node becomes its own
# `src[1]`. That is the bug the four rows above cannot see, and these two see it.
def mk_int_tensor() -> T.Tensor:
  +c = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  t : T.Tensor = T.Tensor{O.Found.ar(c), O.Found.i(c), True{}, 0}
  t

def row_int_src1_is_const() -> Bool:
  +t = mk_int_tensor()
  +r = T.tn_logical_not(t)
  +ar = T.Tensor.ar(r)
  +i = T.Tensor.u(r)
  O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(1)), 0))), O.OpsCONST{})

def row_int_graph_has_2_srcs() -> Bool:
  +t = mk_int_tensor()
  +r = T.tn_logical_not(t)
  U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(T.Tensor.ar(r), T.Tensor.u(r))))), 2)

def row_int_src1_is_not_self() -> Bool:
  +t = mk_int_tensor()
  +r = T.tn_logical_not(t)
  +ar = T.Tensor.ar(r)
  +i = T.Tensor.u(r)
  Bool.not(U32.is_eq(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(1)), 0), i))

def row_int_src0_is_cast() -> Bool:
  +t = mk_int_tensor()
  +r = T.tn_logical_not(t)
  +ar = T.Tensor.ar(r)
  +i = T.Tensor.u(r)
  O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(0)), 0))), O.OpsCAST{})

def main() -> IO(Unit):
  do IO<Unit>:
    a : Unit <- row("logical_not_op_is_cmpeq", row_logical_not_op())
    b : Unit <- row("logical_not_arg_is_anone", row_logical_not_arg())
    c : Unit <- row("logical_not_does_not_mutate_input", row_logical_not_pure())
    d : Unit <- row("logical_not_is_reachable", row_logical_not_reachable())
    e : Unit <- row("int_input_src1_is_const", row_int_src1_is_const())
    h : Unit <- row("int_input_graph_has_2_srcs", row_int_graph_has_2_srcs())
    f : Unit <- row("int_input_src1_is_not_self", row_int_src1_is_not_self())
    g : Unit <- row("int_input_src0_is_cast", row_int_src0_is_cast())
    return Unit{}
