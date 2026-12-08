# gates/fixtures/ops.bend -- the thirty-five rows `tinybendygrad/uop/ops.bend` is
# measured on, moved out of the port. The port keeps the arena, the intern table,
# the `g_*` builders and `pat_*`; these rows read them through `P.`.
#
# `gates/ops-gate.bend` and `gates/ops-core.bend` drive them.

import Base
import ./../../tinybendygrad/uop/ops.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S

def t_hashcons() -> Bool:
  +f = P.g_const()
  +again = P.UOp.new(P.Found.ar(f), P.OpsCONST{}, Nil{}, P.APy{P.CInt{H.i64_of_i32(3)}}, P.TNone{})
  Bool.and(U32.is_eq(P.Found.i(f), P.Found.i(again)),
    U32.is_eq(P.Arena.n(P.Found.ar(again)), U32.add(P.Found.i(f), 1)))

def t_dtype_key() -> Bool:
  +f = P.g_const()
  +b = P.UOp.new(P.Found.ar(f), P.OpsCONST{}, Nil{}, P.APy{P.CBool{True{}}}, P.TNone{})
  Bool.not(U32.is_eq(P.Found.i(f), P.Found.i(b)))

def t_float_zeros_differ() -> Bool:
  +f = P.UOp.new(P.Arena.empty(), P.OpsCONST{}, Nil{}, P.APy{P.CFloat{0.0}}, P.TNone{})
  +g = P.UOp.new(P.Found.ar(f), P.OpsCONST{}, Nil{}, P.APy{P.CFloat{F32.neg(0.0)}}, P.TNone{})
  Bool.not(U32.is_eq(P.Found.i(f), P.Found.i(g)))

def t_float_nan_interns() -> Bool:
  +nan: F32 = F32.div(0.0, 0.0)
  +f = P.UOp.new(P.Arena.empty(), P.OpsCONST{}, Nil{}, P.APy{P.CFloat{nan}}, P.TNone{})
  +g = P.UOp.new(P.Found.ar(f), P.OpsCONST{}, Nil{}, P.APy{P.CFloat{nan}}, P.TNone{})
  U32.is_eq(P.Found.i(f), P.Found.i(g))

def t_cycle() -> Bool:
  +f = P.g_cycle()
  +ar = P.Found.ar(f)
  +sp = P.g_special()
  +s = P.Found.i(sp)
  +be = P.Found.i(f)
  Bool.and(Bool.and(Bool.and(U32.is_eq(Maybe.default(&2, U32, List.get(&2, U32, P.Node.src(P.Arena.node(ar, be)), U32.to_nat(0)), 0), s), U32.is_eq(Maybe.default(&2, U32, List.get(&2, U32, P.Node.src(P.Arena.node(ar, be)), U32.to_nat(1)), 0), P.Found.i(P.g_rng()))),
    P.eq_op(P.Node.op(P.Arena.node(ar, s)), P.OpsSPECIAL{})), P.eq_op(P.Node.op(P.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, P.Node.src(P.Arena.node(ar, be)), U32.to_nat(1)), 0))), P.OpsRANGE{}))

def t_var_interns.y(+x1: P.PatFound, +x2: P.PatFound, y1: P.PatFound) -> Bool:
  Bool.and(U32.is_eq(P.PatFound.i(x1), P.PatFound.i(x2)),
           Bool.not(U32.is_eq(P.PatFound.i(x2), P.PatFound.i(y1))))

def t_var_interns.go(+x1: P.PatFound, +x2: P.PatFound) -> Bool:
  t_var_interns.y(x1, x2, P.UPat.of(P.PatFound.pat(x2), None{}, P.opt_dts(None{}), P.SNone{}, None{}, Some{"y"}, False{}, None{}, False{}))

def t_var_interns.of(+x1: P.PatFound) -> Bool:
  t_var_interns.go(x1, P.UPat.of(P.PatFound.pat(x1), None{}, P.opt_dts(None{}), P.SNone{}, None{}, Some{"x"}, False{}, None{}, False{}))

def t_broadcast_repeats.of(alts: List<&2, P.UpAlt>) -> Bool:
  match alts:
    case Nil{}: False{}
    case P.UpRepeat{x} <> _: U32.is_eq(x, 0)
    case P.UpFixed{_} <> _: False{}

def t_broadcast_repeats.go(+f: P.PatFound) -> Bool:
  t_broadcast_repeats.of(P.UPat.src(P.pat_nth(f, P.PatFound.i(f))))

def t_required_len.of(rep: P.UPat, tup: P.UPat) -> Bool:
  Bool.and(U32.is_eq(P.UPat.required_len(rep), 0), U32.is_eq(P.UPat.required_len(tup), 1))

def t_alu_permutes.n(+f: P.PatFound, want: U32) -> Bool:
  U32.is_eq(P.n_alts_of(P.UPat.src(P.pat_nth(f, P.PatFound.i(f)))), want)

def t_alu_permutes.of(+comm: P.PatFound, +plain: P.PatFound) -> Bool:
  Bool.and(t_alu_permutes.n(comm, 2), t_alu_permutes.n(plain, 1))

def t_early_reject.of(ers: List<&2, P.Op>) -> Bool:
  U32.is_eq(U32.from_nat(List.length(&2, P.Op, ers)), 1)

def t_ler_len.go(have: List<&2, P.Op>, want: U32) -> Bool:
  U32.is_eq(U32.from_nat(List.length(&2, P.Op, have)), want)

def t_ler_len.of(+f: P.Found) -> Bool:
  t_ler_len.go(P.pm_ler(P.Found.ar(f), P.Found.i(f)), U32.from_nat(List.length(&2, U32, P.Node.src(P.Arena.node(P.Found.ar(f), P.Found.i(f))))))

# blob -- the intern key's bytes half. ops.py:201, spec.py:96, ops.py:365.
def t_const_bool_vs_int_splits() -> Bool:
  +u = P.UOp.new(P.Arena.empty(), P.OpsCONST{}, Nil{}, P.APy{P.CBool{True{}}}, P.TNone{})
  +v = P.UOp.new(P.Found.ar(u), P.OpsCONST{}, Nil{}, P.APy{P.CInt{H.i64_of_i32(1)}}, P.TNone{})
  Bool.not(U32.is_eq(P.Found.i(u), P.Found.i(v)))

def t_pynest_bool_vs_int_interns() -> Bool: P.pynest_same(Some{P.CBool{True{}}}, Some{P.CInt{H.i64_of_i32(1)}})

def t_pynest_int_distinct_interns() -> Bool: P.pynest_same(Some{P.CInt{H.i64_of_i32(1)}}, Some{P.CInt{H.i64_of_i32(2)}})

def t_pynest_none_vs_zero_interns() -> Bool: P.pynest_same(None{}, Some{P.CInt{H.i64_of_i32(0)}})

# `ConstFloat.__hash__` is `hash(self.bits)` (dtype.py:21) and
def t_pynest_cfloat_vs_int_interns() -> Bool:
  P.pynest_same(Some{P.CFloat{1.0}}, Some{P.CInt{H.i64_of_i32(1)}})

def t_pynest_signed_zero_interns() -> Bool:
  P.pynest_same(Some{P.CFloat{F32.neg(0.0)}}, Some{P.CFloat{0.0}})

#                  DISTINCT KEYS INSTEAD OF OCCURRENCES, which is the difference between a
def t_ctr_bump() -> Bool:
  +c = P.ctr_of([1, 2, 3, 2])
  Bool.and(U32.is_eq(P.ctr_find(c, 1), 1),
    Bool.and(U32.is_eq(P.ctr_find(c, 2), 2),
      U32.is_eq(P.ctr_find(c, 3), 1)))

def t_ctr_find() -> Bool:
  +c = P.ctr_of([7, 7, 9])
  Bool.and(U32.is_eq(P.ctr_find(c, 7), 2),
    Bool.and(U32.is_eq(P.ctr_find(c, 9), 1),
      U32.is_eq(P.ctr_find(c, 4), 0)))

def t_ctr_inter() -> Bool:
  +i = P.ctr_inter([P.ctr_of([1, 1, 2]), P.ctr_of([1, 2, 2])])
  Bool.and(U32.is_eq(P.ctr_find(i, 1), 1),
    Bool.and(U32.is_eq(P.ctr_find(i, 2), 1),
      U32.is_eq(P.ctr_find(i, 3), 0)))

def t_gcd_const() -> Bool:
  +ar0 = P.Arena.empty()
  +fx = P.UOp.variable(ar0, "x", H.i64_of_i32(0), H.i64_of_i32(4), S.weakint())
  +ar1 = P.Found.ar(fx)
  +fy = P.UOp.variable(ar1, "y", H.i64_of_i32(0), H.i64_of_i32(4), S.weakint())
  +ar2 = P.Found.ar(fy)
  +g = P.UOp.gcd(ar2, [P.Found.i(fx), P.Found.i(fy)])
  +ga = P.Found.ar(g)
  Bool.and(P.eq_op(P.Node.op(P.Arena.node(ga, P.Found.i(g))), P.OpsCONST{}), U32.is_eq(U32.from_nat(List.length(&2, U32, P.Node.src(P.Arena.node(ga, P.Found.i(g))))), 0))

def t_gcd_shared() -> Bool:
  +ar0 = P.Arena.empty()
  +fx = P.UOp.variable(ar0, "x", H.i64_of_i32(0), H.i64_of_i32(4), S.weakint())
  +ar1 = P.Found.ar(fx)
  +fz = P.UOp.variable(ar1, "z", H.i64_of_i32(0), H.i64_of_i32(4), S.weakint())
  +ar2 = P.Found.ar(fz)
  +mxz = P.UOp.new(ar2, P.OpsMUL{}, [P.Found.i(fx), P.Found.i(fz)], P.ANone{}, P.TNone{})
  +ar3 = P.Found.ar(mxz)
  +g = P.UOp.gcd(ar3, [P.Found.i(mxz), P.Found.i(mxz)])
  +ga = P.Found.ar(g)
  P.eq_op(P.Node.op(P.Arena.node(ga, P.Found.i(g))), P.OpsMUL{})

def t_arg_bool_vs_int_splits() -> Bool:
  Bool.not(P.arg_same(P.APy{P.CBool{True{}}}, P.APy{P.CInt{H.i64_of_i32(1)}}))

def t_arg_none_vs_int_splits() -> Bool:
  Bool.not(P.arg_same(P.ANone{}, P.APy{P.CInt{H.i64_of_i32(0)}}))

def t_arg_int_same_interns() -> Bool:
  P.arg_same(P.APy{P.CInt{H.i64_of_i32(1)}}, P.APy{P.CInt{H.i64_of_i32(1)}})

# `UOp.divide_exact` -- ops.py:1038-1047. AND CPYTHON's OWN `UOp.divide_exact` IS THE
def t_de_same() -> Bool:
  +ar0 = P.Arena.empty()
  +fx = P.UOp.variable(ar0, "x", H.i64_of_i32(0), H.i64_of_i32(4), S.weakint())
  +ar1 = P.Found.ar(fx)
  +d = P.UOp.divide_exact(ar1, P.Found.i(fx), P.Found.i(fx))
  +ga = P.Found.ar(P.Dq.f(d))
  Bool.and(P.Dq.ok(d), P.eq_op(P.Node.op(P.Arena.node(ga, P.Found.i(P.Dq.f(d)))), P.OpsCONST{}))

def t_de_const_none() -> Bool:
  +ar0 = P.Arena.empty()
  +fx = P.UOp.variable(ar0, "x", H.i64_of_i32(0), H.i64_of_i32(4), S.weakint())
  +ar1 = P.Found.ar(fx)
  +c2 = P.UOp.new(ar1, P.OpsCONST{}, Nil{}, P.APy{P.CInt{H.i64_of_i32(2)}}, P.TNone{})
  +d = P.UOp.divide_exact(P.Found.ar(c2), P.Found.i(fx), P.Found.i(c2))
  Bool.not(P.Dq.ok(d))

def t_de_mul() -> Bool:
  +ar0 = P.Arena.empty()
  +fx = P.UOp.variable(ar0, "x", H.i64_of_i32(0), H.i64_of_i32(4), S.weakint())
  +ar1 = P.Found.ar(fx)
  +fy = P.UOp.variable(ar1, "y", H.i64_of_i32(0), H.i64_of_i32(4), S.weakint())
  +ar2 = P.Found.ar(fy)
  +mxy = P.UOp.new(ar2, P.OpsMUL{}, [P.Found.i(fx), P.Found.i(fy)], P.ANone{}, P.TNone{})
  +ar3 = P.Found.ar(mxy)
  +d = P.UOp.divide_exact(ar3, P.Found.i(mxy), P.Found.i(fy))
  +ga = P.Found.ar(P.Dq.f(d))
  +gi = P.Found.i(P.Dq.f(d))
  +left = Maybe.default(&2, U32, List.get(&2, U32, P.Node.src(P.Arena.node(ga, gi)), U32.to_nat(0)), 0)
  Bool.and(P.Dq.ok(d),
           Bool.and(P.eq_op(P.Node.op(P.Arena.node(ga, gi)), P.OpsMUL{}),
                    Bool.and(P.eq_op(P.Node.op(P.Arena.node(ga, left)), P.OpsCONST{}),
                             Cmp.is_eq(H.i64_cmp(P.cf.cv(P.cval_arg(P.Node.arg(P.Arena.node(ga, left)))), H.i64_of_i32(1))))))

#     only writer is `codegen/__init__.py:446` and `do_estimates` is a WALL in
def t_de_den() -> Bool:
  +ar0 = P.Arena.empty()
  +fx = P.UOp.variable(ar0, "x", H.i64_of_i32(0), H.i64_of_i32(4), S.weakint())
  +ar1 = P.Found.ar(fx)
  +fy = P.UOp.variable(ar1, "y", H.i64_of_i32(0), H.i64_of_i32(4), S.weakint())
  +ar2 = P.Found.ar(fy)
  +c6 = P.UOp.new(ar2, P.OpsCONST{}, Nil{}, P.APy{P.CInt{H.i64_of_i32(6)}}, P.TNone{})
  +ar3 = P.Found.ar(c6)
  +mx6 = P.UOp.new(ar3, P.OpsMUL{}, [P.Found.i(fx), P.Found.i(c6)], P.ANone{}, P.TNone{})
  +ar4 = P.Found.ar(mx6)
  +d = P.UOp.divide_exact(ar4, P.Found.i(mx6), P.Found.i(fy))
  Bool.not(P.Dq.ok(d))

def t_de_const_out() -> Bool:
  +ar0 = P.Arena.empty()
  +fx = P.UOp.variable(ar0, "x", H.i64_of_i32(0), H.i64_of_i32(4), S.weakint())
  +ar1 = P.Found.ar(fx)
  +c2 = P.UOp.new(ar1, P.OpsCONST{}, Nil{}, P.APy{P.CInt{H.i64_of_i32(2)}}, P.TNone{})
  +ar2 = P.Found.ar(c2)
  +mx2 = P.UOp.new(ar2, P.OpsMUL{}, [P.Found.i(fx), P.Found.i(c2)], P.ANone{}, P.TNone{})
  +ar3 = P.Found.ar(mx2)
  +d = P.UOp.divide_exact(ar3, P.Found.i(mx2), P.Found.i(fx))
  +ga = P.Found.ar(P.Dq.f(d))
  Bool.and(P.Dq.ok(d),
           Bool.and(P.eq_op(P.Node.op(P.Arena.node(ga, P.Found.i(P.Dq.f(d)))), P.OpsCONST{}),
                    Cmp.is_eq(H.i64_cmp(P.cf.cv(P.cval_arg(P.Node.arg(P.Arena.node(ga, P.Found.i(P.Dq.f(d)))))), H.i64_of_i32(2)))))
