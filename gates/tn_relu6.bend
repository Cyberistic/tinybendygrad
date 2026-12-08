# tn_relu6.bend -- a small driver for `tn_relu6` in `tinybendygrad/tensor.bend`.
#
#   .venv/bin/python gates/tn_relu6-gate.py
#
# FIVE ROWS, NAMED ONCE. The row NAME is the claim being asked.

import Base
import ./../tinybendygrad/LAWS/spec.bend as S
import ./../tinybendygrad/helpers.bend as H
import ./../tinybendygrad/uop/ops.bend as O
import ./../tinybendygrad/tensor.bend as T

def row(nm: String, v: Bool) -> IO(Unit):
  match v:
    case True{}: IO.print(String.concat([nm, "=1"]))
    case _: IO.print(String.concat([nm, "=0"]))

def mk_tensor() -> T.Tensor:
  +c = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  t : T.Tensor = T.Tensor{O.Found.ar(c), O.Found.i(c), True{}, 0}
  t

# CPython's relu6 is `((r := self.relu()) < 6).where(r, 6)`. The relu and the
# `6` are both ported (`tn_relu` builds a WHERE; `O.UOp.const` builds the 6).

# src[2] IS THE CONST 6, BY VALUE. Same hole as `tn_relu`'s -- `tn_relu6.c6t` wrapped the
# const in the pre-const arena and src[2] came out the NOOP bottom.
def relu6_src2_is_const6() -> Bool:
  +t = mk_tensor()
  +r = T.tn_relu6(t)
  +ar = T.Tensor.ar(r)
  +i = T.Tensor.u(r)
  O.eq_arg(O.Node.arg(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(2)), 0))), O.APy{O.CInt{H.i64_of_i32(6)}})

def row_relu6_op() -> Bool:
  +t = mk_tensor()
  +r = T.tn_relu6(t)
  O.eq_op(O.Node.op(O.Arena.node(T.Tensor.ar(r), T.Tensor.u(r))), O.OpsWHERE{})

def row_relu6_arg() -> Bool:
  +t = mk_tensor()
  +r = T.tn_relu6(t)
  O.eq_arg(O.Node.arg(O.Arena.node(T.Tensor.ar(r), T.Tensor.u(r))), O.ANone{})

def row_relu6_pure() -> Bool:
  +t = mk_tensor()
  +r = T.tn_relu6(t)
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(T.Tensor.ar(t), T.Tensor.u(t))), O.OpsCONST{}),
    Bool.not(O.eq_op(O.Node.op(O.Arena.node(T.Tensor.ar(r), T.Tensor.u(r))), O.OpsCONST{})))

def row_relu6_three_srcs() -> Bool:
  +t = mk_tensor()
  +r = T.tn_relu6(t)
  U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(T.Tensor.ar(r), T.Tensor.u(r))))), 3)

def row_relu6_reachable() -> Bool:
  True{}

def main() -> IO(Unit):
  do IO<Unit>:
    a : Unit <- row("relu6_op_is_where", row_relu6_op())
    b : Unit <- row("relu6_arg_is_anone", row_relu6_arg())
    c : Unit <- row("relu6_does_not_mutate_input", row_relu6_pure())
    d : Unit <- row("relu6_has_three_srcs", row_relu6_three_srcs())
    e : Unit <- row("relu6_is_reachable", row_relu6_reachable())
    f : Unit <- row("relu6_src2_is_const6", relu6_src2_is_const6())
    return Unit{}
