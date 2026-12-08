# gates/fixtures/movement.bend -- the 26 roots `tinybendygrad/uop/movement.bend`
# is measured on, moved out of the port. The port keeps the rules; here live the
# G record and the arena they are built on.
#
# `gates/movement-gate.bend` drives these rows and `gates/movement-gate.rows` is
# the baseline `gates/rows-gate.py` checks.

import Base
import ./../../tinybendygrad/uop/movement.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/uop/ops.bend as O
import ./../../tinybendygrad/uop/fold.bend as F

type G is Data:
  G{fx: F.Folded, ix: List<&2, U32>}

def G.fx(g: G) -> F.Folded:
  match g:
    case G{fx, ix}: fx

def G.ix(g: G) -> List<&2, U32>:
  match g:
    case G{fx, ix}: ix

def G.at.go(ix: List<&2, U32>, n: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, ix, n), 0)

def G.at(g: G, n: Nat) -> U32:
  G.at.go(G.ix(g), n)

def b2u(b: Bool) -> U32:
  match b:
    case True{} : 1
    case False{}: 0

def psize(n: Maybe<&2, U32>) -> O.ParamArg:
  O.ParamArg{0, S.int32(), None{}, None{}, S.AGlobal{}, None{}, False{}, None{},
             None{}, False{}, None{}, None{}}

def pimage(h: U32, w: U32) -> O.ParamArg:
  O.ParamArg{0, S.int32(), None{}, None{}, S.AGlobal{}, None{}, False{},
             Some{O.Img{h, w}}, None{}, False{}, None{}, None{}}

def g() -> G:
  +c0 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
  +c1 = O.UOp.new(O.Found.ar(c0), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +c2 = O.UOp.new(O.Found.ar(c1), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(2)}}, O.TNone{})
  +c4 = O.UOp.new(O.Found.ar(c2), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +sp = O.UOp.new(O.Found.ar(c4), O.OpsSPECIAL{}, [O.Found.i(c4)], O.AStr{"0"}, O.TNone{})
  +b4 = O.UOp.new.param(O.Found.ar(sp), O.OpsBUFFER{}, Some{4}, O.AParam{psize(Some{4})}, O.TNone{})
  +b0 = O.UOp.new.param(O.Found.ar(b4), O.OpsBUFFER{}, None{}, O.AParam{psize(None{})}, O.TNone{})
  +b24 = O.UOp.new.param(O.Found.ar(b0), O.OpsBUFFER{}, None{}, O.AParam{pimage(2, 4)}, O.TNone{})
  +big = O.UOp.new.param(O.Found.ar(b24), O.OpsBUFFER{}, None{}, O.AParam{pimage(2, 7)}, O.TNone{})
  +o1 = O.UOp.new.param(O.Found.ar(big), O.OpsBUFFER{}, Some{2}, O.AParam{psize(Some{2})}, O.TNone{})
  +o2 = O.UOp.new.param(O.Found.ar(o1), O.OpsBUFFER{}, Some{7}, O.AParam{psize(Some{7})}, O.TNone{})
  +s1 = O.UOp.new(O.Found.ar(o2), O.OpsSHRINK{}, [O.Found.i(b4), O.Found.i(c2), O.Found.i(c2)], O.ANone{}, O.TNone{})
  +s2 = O.UOp.new(O.Found.ar(s1), O.OpsSHRINK{}, [O.Found.i(s1), O.Found.i(c1), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +t2 = O.UOp.new(O.Found.ar(s2), O.OpsSTACK{}, [O.Found.i(c0), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +t11 = O.UOp.new(O.Found.ar(t2), O.OpsSTACK{}, [O.Found.i(c1), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +s3 = O.UOp.new(O.Found.ar(t11), O.OpsSHRINK{}, [O.Found.i(b24), O.Found.i(t2), O.Found.i(t11)], O.ANone{}, O.TNone{})
  +s4 = O.UOp.new(O.Found.ar(s3), O.OpsSHRINK{}, [O.Found.i(s3), O.Found.i(t11), O.Found.i(t11)], O.ANone{}, O.TNone{})
  +t4 = O.UOp.new(O.Found.ar(s4), O.OpsSTACK{}, [O.Found.i(c4)], O.ANone{}, O.TNone{})
  +r1 = O.UOp.new(O.Found.ar(t4), O.OpsRESHAPE{}, [O.Found.i(b4), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +r2 = O.UOp.new(O.Found.ar(r1), O.OpsRESHAPE{}, [O.Found.i(r1), O.Found.i(t4)], O.ANone{}, O.TNone{})
  +r3 = O.UOp.new(O.Found.ar(r2), O.OpsRESHAPE{}, [O.Found.i(b4), O.Found.i(t4)], O.ANone{}, O.TNone{})
  +o10 = O.shape_arg_found(O.Found.ar(r3), [1, 0])
  +p1 = O.UOp.new(O.Found.ar(o10), O.OpsPERMUTE{}, [O.Found.i(b24), O.Found.i(o10)], O.ANone{}, O.TNone{})
  +o10b = O.shape_arg_found(O.Found.ar(p1), [1, 0])
  +p2 = O.UOp.new(O.Found.ar(o10b), O.OpsPERMUTE{}, [O.Found.i(p1), O.Found.i(o10b)], O.ANone{}, O.TNone{})
  +o01 = O.shape_arg_found(O.Found.ar(p2), [0, 1])
  +p3 = O.UOp.new(O.Found.ar(o01), O.OpsPERMUTE{}, [O.Found.i(b24), O.Found.i(o01)], O.ANone{}, O.TNone{})
  +ss = O.UOp.new(O.Found.ar(p3), O.OpsSTACK{}, [O.Found.i(c0), O.Found.i(c1), O.Found.i(c2)], O.ANone{}, O.TNone{})
  +e0 = O.UOp.new(O.Found.ar(ss), O.OpsINDEX{}, [O.Found.i(big), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +e1 = O.UOp.new(O.Found.ar(e0), O.OpsINDEX{}, [O.Found.i(big), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +stk = O.UOp.new(O.Found.ar(e1), O.OpsSTACK{}, [O.Found.i(e0), O.Found.i(e1)], O.ANone{}, O.TNone{})
  +ix2 = O.UOp.new(O.Found.ar(stk), O.OpsINDEX{}, [O.Found.i(ss), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +ix3 = O.UOp.new(O.Found.ar(ix2), O.OpsINDEX{}, [O.Found.i(ss), O.Found.i(c1), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +ix5 = O.UOp.new(O.Found.ar(ix3), O.OpsINDEX{}, [O.Found.i(ss), O.Found.i(c0), O.Found.i(c0), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +j1 = O.UOp.new(O.Found.ar(ix5), O.OpsINDEX{}, [O.Found.i(b4), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +j2 = O.UOp.new(O.Found.ar(j1), O.OpsINDEX{}, [O.Found.i(j1), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +j3 = O.UOp.new(O.Found.ar(j2), O.OpsINDEX{}, [O.Found.i(ix2)], O.ANone{}, O.TNone{})
  +k1 = O.UOp.new(O.Found.ar(j3), O.OpsINDEX{}, [O.Found.i(b24), O.Found.i(o1)], O.ANone{}, O.TNone{})
  +k2 = O.UOp.new(O.Found.ar(k1), O.OpsINDEX{}, [O.Found.i(k1), O.Found.i(o2)], O.ANone{}, O.TNone{})
  +ki = O.UOp.new(O.Found.ar(k2), O.OpsINDEX{}, [O.Found.i(b24), O.Found.i(stk)], O.ANone{}, O.TNone{})
  +k3 = O.UOp.new(O.Found.ar(ki), O.OpsINDEX{}, [O.Found.i(ki), O.Found.i(o2)], O.ANone{}, O.TNone{})
  +add = O.UOp.new(O.Found.ar(k3), O.OpsADD{}, [O.Found.i(c0), O.Found.i(c1)], O.ANone{}, O.TNone{})
  G{F.folded(O.Found.ar(add)),
    [0,
     O.Found.i(c0), O.Found.i(c1), O.Found.i(c2), O.Found.i(c4), O.Found.i(sp),
     O.Found.i(b4), O.Found.i(b0), O.Found.i(b24), O.Found.i(big), O.Found.i(o1), O.Found.i(o2),
     O.Found.i(s1), O.Found.i(s2), O.Found.i(t2), O.Found.i(t11), O.Found.i(s3), O.Found.i(s4),
     O.Found.i(t4), O.Found.i(r1), O.Found.i(r2), O.Found.i(r3), O.Found.i(p1), O.Found.i(p2), O.Found.i(p3),
     O.Found.i(ss), O.Found.i(e0), O.Found.i(e1), O.Found.i(stk), O.Found.i(ix2), O.Found.i(ix3), O.Found.i(ix5),
     O.Found.i(j1), O.Found.i(j2), O.Found.i(j3), O.Found.i(k1), O.Found.i(k2), O.Found.i(k3), O.Found.i(add)]}

def rw(+gx: G, n: Nat) -> P.Hop:
  P.mop_cleanup(G.fx(gx), G.at(gx, n))

# The merged margin of `self` over its own src[0] -- `movement.py:8`'s generator for both
def g_fx() -> F.Folded:
  G.fx(g())

def g_ar() -> O.Arena:
  F.Folded.ar(g_fx())

def g_node(+n: Nat) -> U32:
  G.at(g(), n)

def g_marg(+n: Nat) -> Maybe<&1, List<&2, P.Marg>>:
  P.marg_add(g_ar(), g_node(n), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(g_ar(), g_node(n))), U32.to_nat(0)), 0))

def marg_n.go(m: Maybe<&1, List<&2, P.Marg>>) -> Nat:
  match m:
    case Some{ms}: List.length(&2, P.Marg, ms)
    case None{}   : 0n

def marg_un.go(m: Maybe<&1, List<&2, P.Marg>>) -> List<&2, P.Marg>:
  match m:
    case Some{ms}: ms
    case None{}   : Nil{}

def marg_pair(+o: H.I64, n: H.I64) -> U32:
  U32.add(U32.mul(P.i64_u32(o), 10), P.i64_u32(n))

def marg_pair.of(+m: P.Marg) -> U32:
  marg_pair(P.Marg.o(m), P.Marg.n(m))

def marg_enc.go(ms: List<&2, P.Marg>, acc: U32) -> U32:
  List.foldl(~&2, ~P.Marg, ~U32, (a: U32) => (m: P.Marg) => U32.add(U32.mul(a, 100), marg_pair.of(m)), ms, acc)

def t_mop_len() -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, P.mop_table()))

def t_shrink1_ns() -> U32:
  +h = rw(g(), 13n)
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(P.hop_ar(h), P.hop_ix(h)))))

def shr_o(+ar: O.Arena, r: U32) -> H.I64:
  P.mp_const_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, r)), U32.to_nat(1)), 0))

def shr_n(+ar: O.Arena, r: U32) -> H.I64:
  P.mp_const_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, r)), U32.to_nat(2)), 0))

def t_shrink1_marg() -> U32:
  +h = rw(g(), 13n)
  marg_pair(shr_o(P.hop_ar(h), P.hop_ix(h)), shr_n(P.hop_ar(h), P.hop_ix(h)))

def t_shrink2() -> U32:
  b2u(U32.is_zero(P.hop_ix(rw(g(), 17n))))

def t_shrink2_marg() -> U32:
  marg_enc.go(marg_un.go(g_marg(17n)), 0)

def t_marg_n1() -> U32:
  U32.from_nat(marg_n.go(g_marg(13n)))

def t_marg_n2() -> U32:
  U32.from_nat(marg_n.go(g_marg(17n)))

def t_reshape_pick() -> U32:
  +h = rw(g(), 20n)
  b2u(O.eq_op(O.Node.op(O.Arena.node(P.hop_ar(h), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(P.hop_ar(h), P.hop_ix(h))), U32.to_nat(1)), 0))), O.OpsSTACK{}))

def t_reshape_noop() -> U32:
  P.hop_ix(rw(g(), 21n))

def t_permute_merge() -> U32:
  P.hop_ix(rw(g(), 23n))

def t_permute_noop() -> U32:
  P.hop_ix(rw(g(), 24n))

def t_stack_idx() -> U32:
  P.hop_ix(rw(g(), 28n))

def t_const_idx2() -> U32:
  P.hop_ix(rw(g(), 29n))

def t_const_idx3() -> U32:
  +h = rw(g(), 30n)
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(P.hop_ar(h), P.hop_ix(h)))))

def t_const_idx5() -> U32:
  +h = rw(g(), 31n)
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(P.hop_ar(h), P.hop_ix(h)))))

def t_idx_idx() -> U32:
  +h = rw(g(), 33n)
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(P.hop_ar(h), P.hop_ix(h)))))

# `C1` -- one src, a CONST, on a STACK buffer, which is ops.py:223's early return. Reading 2
def t_idx_pick() -> U32:
  P.hop_ix(rw(g(), 34n))

def t_idx_shaped() -> U32:
  +h = rw(g(), 36n)
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(P.hop_ar(h), P.hop_ix(h)))))

def t_idx_shaped_bad() -> U32:
  b2u(U32.is_zero(P.hop_ix(rw(g(), 37n))))

def t_unclaimed() -> U32:
  b2u(U32.is_zero(P.hop_ix(rw(g(), 38n))))

def t_rej_pair() -> U32:
  P.hop_ix(rw(g(), 30n))

def t_grow_new() -> U32:
  +gx = g()
  +h = P.mop_cleanup(G.fx(gx), G.at(gx, 33n))
  U32.sub(O.Arena.n(P.hop_ar(h)), O.Arena.n(F.Folded.ar(G.fx(gx))))

def t_grow_same() -> U32:
  +gx = g()
  +h = P.mop_cleanup(G.fx(gx), G.at(gx, 29n))
  U32.sub(O.Arena.n(P.hop_ar(h)), O.Arena.n(F.Folded.ar(G.fx(gx))))

def t_twice() -> U32:
  +gx = g()
  +ts = P.mop_table()
  +tb = F.Folded.t(G.fx(gx))
  +ar = F.Folded.ar(G.fx(gx))
  +ler = O.pm_ler(ar, G.at(gx, 23n))
  +a = P.mp_scan(ts, tb, ler, G.at(gx, 23n), P.Hop{ar, 0})
  +b = P.mp_scan(ts, tb, ler, G.at(gx, 23n), P.Hop{ar, 0})
  b2u(U32.is_eq(P.hop_ix(a), P.hop_ix(b)))

# `ret is not uop`, ops.py:1611. The answer IS `self` -> `rewrite` returns None -> 1. This
def t_ret_self() -> U32:
  b2u(U32.is_zero(P.hop_ix(P.hop_self(P.Hop{O.Arena.empty(), 0}, 0))))

# A NEW index against a DIFFERENT self: `ret is not None and ret is not uop` holds, so the
def t_ret_new() -> U32:
  b2u(U32.is_zero(P.hop_ix(P.hop_self(P.Hop{O.Arena.empty(), 3}, 2))))
