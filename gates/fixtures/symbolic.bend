# gates/fixtures/symbolic.bend -- the fifteen nested-div rows
# `tinybendygrad/uop/symbolic.bend` is measured on, moved out of the port. The
# port keeps `dm_nd` and the rewrites; these rows read them through `P.`.
#
# `gates/ops-core.bend` drives them.

import Base
import ./../../tinybendygrad/uop/symbolic.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/uop/ops.bend as O
import ./../../tinybendygrad/uop/fold.bend as F

def t_nd.isconst4.go(isconst: Bool, arg: O.Arg) -> Bool:
  match arg:
    case O.APy{O.CInt{i}}: Bool.and(isconst, Cmp.is_eq(H.i64_cmp(i, H.i64_of_i32(4))))
    case _: False{}

def t_nd.isconst4(+ar: O.Arena, +i: U32) -> Bool:
  t_nd.isconst4.go(O.eq_op(O.Node.op(O.Arena.node(ar, i)), O.OpsCONST{}), O.Node.arg(O.Arena.node(ar, i)))

def t_nd.isconst2.go(isconst: Bool, arg: O.Arg) -> Bool:
  match arg:
    case O.APy{O.CInt{i}}: Bool.and(isconst, Cmp.is_eq(H.i64_cmp(i, H.i64_of_i32(2))))
    case _: False{}

def t_nd.isconst2(+ar: O.Arena, +i: U32) -> Bool:
  t_nd.isconst2.go(O.eq_op(O.Node.op(O.Arena.node(ar, i)), O.OpsCONST{}), O.Node.arg(O.Arena.node(ar, i)))

def t_nd.shape8(+f: O.Found, +ans: O.Node, a1: U32, d0: U32, d1: U32) -> Bool:
  +ar = O.Found.ar(f)
  Bool.and(Bool.and(O.eq_op(O.Node.op(ans), O.OpsMOD{}),
                    O.eq_op(O.Node.op(O.Arena.node(ar, d0)), O.OpsPARAM{})),
           Bool.and(t_nd.isconst4(ar, d1), t_nd.isconst2(ar, a1)))

def t_nd.shape7(+f: O.Found, +ans: O.Node, a1: U32, d0: U32, d1: U32) -> Bool:
  t_nd.shape8(f, ans, a1, d0, d1)

def t_nd.shape6(+f: O.Found, +ans: O.Node, a1: U32, +div: O.Node, div_srcs: List<&2, U32>) -> Bool:
  match div_srcs:
    case d0 <> d1 <> _:
      t_nd.shape7(f, ans, a1, d0, d1)
    case _: False{}

def t_nd.shape5(+f: O.Found, +ans: O.Node, ans_srcs: List<&2, U32>) -> Bool:
  match ans_srcs:
    case a0 <> a1 <> _:
      +div = O.Arena.node(O.Found.ar(f), a0)
      t_nd.shape6(f, ans, a1, div, O.Node.src(div))
    case _: False{}

def t_nd.shape.go2(+f: O.Found) -> Bool:
  match f:
    case O.Found{ar, i}:
      +nd = O.Arena.node(ar, i)
      t_nd.shape5(f, nd, O.Node.src(nd))

def t_nd.shape.go(m: Maybe<&1, O.Found>) -> Bool:
  match m:
    case Some{f}: t_nd.shape.go2(f)
    case None{}: False{}

def t_nd.some(m: Maybe<&1, O.Found>) -> Bool:
  match m:
    case Some{f}: True{}
    case None{}: False{}

def t_nd.graph(+k: H.I64, +c: H.I64) -> O.Found:
  +ar0 = O.Arena.empty()
  +fx = O.UOp.variable(ar0, "x", H.i64_of_i32(0), H.i64_of_i32(20), S.weakint())
  +ar1 = O.Found.ar(fx)
  +ck = O.UOp.new(ar1, O.OpsCONST{}, Nil{}, O.APy{O.CInt{k}}, O.TNone{})
  +ar2 = O.Found.ar(ck)
  +cc = O.UOp.new(ar2, O.OpsCONST{}, Nil{}, O.APy{O.CInt{c}}, O.TNone{})
  +ar3 = O.Found.ar(cc)
  +m = O.UOp.new(ar3, O.OpsMOD{}, [O.Found.i(fx), O.Found.i(ck)], O.ANone{}, O.TNone{})
  +ar4 = O.Found.ar(m)
  O.UOp.new(ar4, O.OpsDIV{}, [O.Found.i(m), O.Found.i(cc)], O.ANone{}, O.TNone{})

def t_nd_rewrite() -> Bool:
  +f = t_nd.graph(H.i64_of_i32(8), H.i64_of_i32(4))
  +x = F.folded(O.Found.ar(f))
  +u = O.Found.i(f)
  t_nd.shape.go(P.dm_nd.ans(x, u))

def t_nd_neg() -> Bool:
  +f = t_nd.graph(H.i64_neg(True{}, H.i64_of_i32(4)), H.i64_of_i32(4))
  +x = F.folded(O.Found.ar(f))
  +u = O.Found.i(f)
  Bool.not(t_nd.some(P.dm_nd.ans(x, u)))

def t_nd_nodiv() -> Bool:
  +f = t_nd.graph(H.i64_of_i32(2), H.i64_of_i32(4))
  +x = F.folded(O.Found.ar(f))
  +u = O.Found.i(f)
  Bool.not(t_nd.some(P.dm_nd.ans(x, u)))
