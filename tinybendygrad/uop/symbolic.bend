# the first-wins FOLD and the `ret is not uop` test. ops.py:1605 is

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./ops.bend as O
import ./fold.bend as F
import ./render.bend as R
import ./../dtype.bend as D
import ./weak.bend as W
import ./movement.bend as M
import ./../codegen/decomp/transcendental.bend as T

def sy_ar(x: F.Folded) -> O.Arena: F.Folded.ar(x)

# `UOp.dtype` -- ops.py:246, which is `fold.bend`'s table read, so it is a `Maybe`
# `UPat.dtype`'s default IS `dtypes.void` (ops.py:1486), so a node the fold does
def sy_dt1(+x: F.Folded, +u: U32) -> S.Dt: Maybe.default(&2, S.Dt, (F.fold.dt(sy_ar((x)), F.Folded.t(((x))), (u))), S.void())

def sy_dt_is(+x: F.Folded, +u: U32, want: S.Dt) -> Bool: F.dt_is(x, u, want)

def sy_op(+x: F.Folded, +u: U32) -> O.Op: O.Node.op(O.Arena.node(F.Folded.ar(x), u))

def sy_src0(+x: F.Folded, +u: U32) -> U32: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(x), u)), U32.to_nat(0)), 0)

def sy_src1(+x: F.Folded, +u: U32) -> U32: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(x), u)), U32.to_nat(1)), 0)

def sy_src2(+x: F.Folded, +u: U32) -> U32: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(x), u)), U32.to_nat(2)), 0)

def sy_srcs(+x: F.Folded, +u: U32) -> List<&2, U32>: O.Node.src(O.Arena.node(F.Folded.ar(x), u))

def sy_nsrc(+x: F.Folded, +u: U32) -> U32: U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(x), u))))

def sy_arg(+x: F.Folded, +u: U32) -> O.Arg: O.Node.arg(O.Arena.node(F.Folded.ar(x), u))

def sy_nsrc_is(+x: F.Folded, +u: U32, n: U32) -> Bool: U32.is_eq(sy_nsrc(x, u), n)

def sy_nsrc_ge(+x: F.Folded, +u: U32, n: U32) -> Bool: U32.is_ge(sy_nsrc(x, u), n)

def sy_op_in(+x: F.Folded, +u: U32, ops: List<&2, O.Op>) -> Bool:
  O.op_in(ops, sy_op(x, u))

def sy_is_op(+x: F.Folded, +u: U32, want: O.Op) -> Bool: O.eq_op(sy_op(x, u), want)

def sy_pat_is(+x: F.Folded, +u: U32, want: O.Op, n: U32, rest: Bool) -> Bool:
  Bool.and(Bool.and(sy_is_op(x, u, want), sy_nsrc_is(x, u, n)), rest)

def sy_pat_ge(+x: F.Folded, +u: U32, want: O.Op, n: U32, rest: Bool) -> Bool:
  Bool.and(Bool.and(sy_is_op(x, u, want), sy_nsrc_ge(x, u, n)), rest)

# the two-scrutinee group tests, as op sets. `GroupOp.Unary - {CAST, BITCAST}` and
def OP_CASTS() -> List<&2, O.Op>: [O.OpsCAST{}, O.OpsBITCAST{}]
def OP_UNARY() -> List<&2, O.Op>:
  [O.OpsCAST{}, O.OpsBITCAST{}, O.OpsNEG{}, O.OpsRECIP{}, O.OpsEXP2{},
   O.OpsLOG2{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsTRUNC{}]

def OP_SELF() -> List<&2, O.Op>: [O.OpsADD{}, O.OpsXOR{}, O.OpsOR{}]

def OP_SHIFTS() -> List<&2, O.Op>: [O.OpsSHL{}, O.OpsSHR{}]

# `GroupOp.ALU - {Ops.THREEFRY}` -- TWENTY-SEVEN ops, and it is the op set of `symbolic.py:158`,
# `up if bool(x) else None` -- the shape of most of symbolic.py's rule bodies. A `match`
# A statement block read as a value. `+x = e` is a statement, so a body that needs one
# at an expression position is handed to a thunk that is applied at once.
def sy_now(a, -A: Kind(a), f: Unit -> A) -> A: f(Unit{})

def sy_tri(b: Bool, v: Maybe<&1, U32>) -> Maybe<&1, U32>:
  match b:
    case True{}: v
    case False{}: None{}

def sy_tri_f(b: Bool, v: Maybe<&1, O.Found>) -> Maybe<&1, O.Found>:
  match b:
    case True{}: v
    case False{}: None{}

# THE VALUE OF A CONST NODE, and `val` is ops.py:257 -- it reads THROUGH a CAST,
def sy_val1(a: O.Arg, op: O.Op) -> Maybe<&2, O.Const>:
  match a op:
    case O.APy{v} O.OpsCONST{}: Some{v}
    case _ _: None{}

# `UOp.val`'s CAST arm is `return self.src[0].val` (ops.py:252-257), NOT the cast's own
def sy_val.dispatch(op: O.Op, a: O.Arg, +x: F.Folded, +u: U32) -> Maybe<&2, O.Const>:
  match op:
    case O.OpsCONST{}: sy_val1(a, op)
    case O.OpsCAST{}:
                      +s = sy_src0(x, u)
                      Bool.pick(Maybe<&2, O.Const>, Bool.and(sy_nsrc_is(x, u, 1), sy_is_op(x, s, O.OpsCONST{})),
                        sy_val1(sy_arg(x, s), sy_op(x, s)), None{})
    case _: None{}

def sy_val(+x: F.Folded, +u: U32) -> Maybe<&2, O.Const>:
  sy_val.dispatch(sy_op(x, u), sy_arg(x, u), x, u)

def sy_is_invalid.go(m: Maybe<&2, O.Const>) -> Bool:
  match m:
    case Some{O.CInvalid{}}: True{}
    case _ : False{}

# `UOp.is_invalid` -- ops.py:267, `self.op is Ops.CONST and self.val is Invalid`
def sy_is_invalid(+x: F.Folded, +u: U32) -> Bool: sy_is_invalid.go(sy_val(x, u))

def sy_is_const(+x: F.Folded, +u: U32) -> Bool: sy_is_op(x, u, O.OpsCONST{})

def sy_is_invalid_const(+x: F.Folded, +u: U32) -> Bool:
  Bool.and(sy_is_const(x, u), sy_is_invalid(x, u))

# `bool(v)` for a PyConst, which is what `if c.val` reads in symbolic.py:127-128
def sy_truthy.go(v: O.Const) -> Bool:
  match v:
    case O.CInvalid{}: False{}
    case O.CBool{b}: b
    case O.CInt{i}: Bool.not(Cmp.is_eq(H.i64_cmp(H.i64_of_i32(0), i)))
    case O.CFloat{f}: F32.is_ne(f, 0.0)

def sy_val_truthy(+x: F.Folded, +u: U32) -> Bool: H.when_some(&2, &2, O.Const, Bool, (sy_val(x, u)), v => sy_truthy.go(v), False{})

def sy_maybe_c2(m: Maybe<&2, O.Const>) -> O.Const:
  match m:
    case Some{v}: v
    case None{}: O.CInt{H.i64_of_i32(0)}

def sy_maybe_c(m: Maybe<&1, O.Const>) -> O.Const:
  match m:
    case Some{v}: v
    case None{}: O.CInt{H.i64_of_i32(0)}

# `truncate` -- dtype.py:297, and the table is where `exec_alu` and `const_like`
def sy_wrap_u(v: O.Const, +mask: U32) -> U32:
  match v:
    case O.CInt{i}: U32.and(H.lo32(i), mask)
    case _: 0

def sy_trunc(dt: S.Dt, +v: O.Const) -> Maybe<&1, O.Const>:
  match dt:
    case S.Dt{0, 1, S.CBool{}, _}: Some{O.CBool{sy_truthy.go(v)}}
    case S.Dt{0, 800, S.CWeakInt{}, _}: Some{v}
    case S.Dt{9, 800, S.CWeakFloat{}, _}: Some{v}
    case S.Dt{5, 32, S.CSint{}, _}: Some{v}
    case S.Dt{6, 32, S.CUint{}, _}: Some{v}
    case S.Dt{14, 32, S.CFloat{}, _}: Some{v}
    # THE TABLE IN `tinygrad/dtype.py:293` HAS EVERY INT WIDTH -- `int8..uint64` are all
    case S.Dt{_, 8, S.CSint{}, _}: Some{O.CInt{H.i64_sub(H.i64_of_i32(sy_wrap_u(v, 255)), Bool.pick(H.I64, U32.is_lt((sy_wrap_u(v, 255)), 128), H.i64_of_i32(0), H.i64_of_i32(256)))}}
    case S.Dt{_, 16, S.CSint{}, _}: Some{O.CInt{H.i64_sub(H.i64_of_i32(sy_wrap_u(v, 65535)), Bool.pick(H.I64, U32.is_lt((sy_wrap_u(v, 65535)), 32768), H.i64_of_i32(0), H.i64_of_i32(65536)))}}
    case S.Dt{_, 64, S.CSint{}, _}: Some{v}
    case S.Dt{_, 8, S.CUint{}, _}: Some{O.CInt{H.i64_of_hi_lo(0, sy_wrap_u(v, 255))}}
    case S.Dt{_, 16, S.CUint{}, _}: Some{O.CInt{H.i64_of_hi_lo(0, sy_wrap_u(v, 65535))}}
    case S.Dt{_, 64, S.CUint{}, _}: Some{v}
    case _: None{}

def sy_needs_cast(dt: S.Dt, v: O.Const) -> Bool:
  match v:
    case O.CInvalid{}: Bool.not(O.eq_dt(dt, S.boolean()))
    case O.CBool{b}: Bool.not(O.eq_dt(dt, S.boolean()))
    case O.CInt{i}: Bool.not(O.eq_dt(dt, S.weakint()))
    case O.CFloat{f}: Bool.not(O.eq_dt(dt, S.weakfloat()))

# `-x` -- mixin/elementwise.py:79 is `x * (-1)` for a non-bool, and the rule at
# `x.logical_not()` -- mixin/elementwise.py:57 AT THE PIN `f5ac54685074`, WHICH IS
# RECOGNISES (`tinygrad/uop/symbolic.py:349`: `neg = v.op is Ops.CMPEQ and v.src[1].op
# `x.cast(dt)` -- mixin/dtype.py:19, `self if self.dtype == dt else
# `x.trunc()` -- mixin/elementwise.py:470, a `TRUNC` node on the one src.
# `x.replace(src=...)` -- ops.py:252, with the op/arg/tag forwarded. Python's
# `UOp(Ops.NOOP)` -- symbolic.py:99, :459 and the fold at :454.
# `UOp.const(b, dtype)` -- ops.py:631. `ops.bend`'s own `UOp.const` interns the
def sy_const_put(+dt: S.Dt, +v: O.Const, +ar: O.Arena) -> U32:
  H.if_lazy(&2, U32, (sy_needs_cast(dt, v)), u => O.Found.i(O.UOp.new(((ar)), O.OpsCAST{}, [((O.Found.i(O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{v}, O.TNone{}))))], O.ADt{((dt))}, O.TNone{})), u => (O.Found.i(O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{v}, O.TNone{}))))

# `UOp.const_like(b, dtype=None)` -- ops.py:603. The `_mop` half
def sy_const_like(+x: F.Folded, +u: U32, v: O.Const) -> Maybe<&1, U32>:
  H.when_some(&1, &1, O.Const, Maybe<&1, U32>, (sy_trunc((sy_dt1(x, u)), v)), v => Some{sy_const_put(((sy_dt1(x, u))), v, ((sy_ar(x))))}, None{})

# `UOp.cconst(b, dtype)` -- ops.py:646, "a forced CAST for bool: .cast(bool)
# `UOp.ccast(dtype)` -- ops.py:640, `UOp.const(self.val, dtype) if self.op is
# `UOp.usum(*us)` / `UOp.uprod(*us)` -- mixin/elementwise.py:40-41:
def sy_usum.op(orb: Bool) -> O.Op:
  match orb:
    case True{}: O.OpsOR{}
    case _: O.OpsADD{}

def sy_usum.go(t: List<&2, U32>, +ar: O.Arena, base: U32, +orb: Bool) -> U32:
  match t:
    case Nil{}: base
    case u <> r: sy_usum.go(r, ar, O.Found.i(O.UOp.new((ar), (sy_usum.op(orb)), [(base), (u)], O.ANone{}, O.TNone{})), orb)

# `UOp.split_uop` -- ops.py:685,
type SplitSt is Data:
  SplitSt{todo: List<&2, U32>, acc: List<&2, U32>}

def SplitSt.todo(s: SplitSt) -> List<&2, U32>:
  match s:
    case SplitSt{todo, acc}: todo

def SplitSt.acc(s: SplitSt) -> List<&2, U32>:
  match s:
    case SplitSt{todo, acc}: acc

def sy_split.step(hit: Bool, ar: O.Arena, h: U32) -> SplitSt:
  match hit:
    case True{}: SplitSt{O.Node.src(O.Arena.node(ar, h)), Nil{}}
    case False{}: SplitSt{Nil{}, [h]}

def sy_split.at(+ar: O.Arena, +h: U32, want: O.Op) -> SplitSt:
  sy_split.step(O.eq_op(O.Node.op(O.Arena.node(ar, h)), want), ar, h)

def sy_split.go(fuel: Nat, +ar: O.Arena, todo: List<&2, U32>, +want: O.Op, acc: List<&2, U32>) -> List<&2, U32>:
  match fuel todo:
    case 0n Nil{}: List.reverse(&2, U32, acc)
    case 0n _ <> _: List.reverse(&2, U32, acc)
    case 1n+p Nil{}: List.reverse(&2, U32, acc)
    case 1n+p h <> t:
      +st = sy_split.at(ar, h, want)
      sy_split.go(p, ar, List.append(&2, U32, t, SplitSt.todo(st)), want,
        List.append(&2, U32, acc, SplitSt.acc(st)))

# `identity_element` -- ops.py:61, `dt.const({ADD:0, MUL:1, MAX:dt.min}[op])`. It
# `UOp.pop_const(op=Ops.ADD)` -- ops.py:1080,
type Popped is Data:
  Popped{t: U32, v: O.Const}

# `exec_alu` -- ops.py:1433, and the answer is two lanes, `U32` and `F32`, with

# THE INVALID POISON. ops.py:1432 is
def sy_is_invalid_c(v: O.Const) -> Bool:
  match v:
    case O.CInvalid{}: True{}
    case _ : False{}

# `const_arg` -- symbolic.py:69-70,
def sy_const_arg.go(fuel: Nat, is_stack: Bool, m: Maybe<&2, O.Const>) -> Maybe<&2, O.Const>:
  match fuel:
    case 0n: None{}
    case 1n+p: H.if_lazy(&2, Maybe<&2, O.Const>, (is_stack), u => None{}, u => (m))

type I3 is Data:
  I3{n: U32, a: U32, b: U32, c: U32}

def I3.a(+o: I3) -> U32:
  match o:
    case I3{n, a, b, c}: a

type F3 is Data:
  F3{n: U32, a: F32, b: F32, c: F32}

def i32_lt(uns: Bool, +x: U32, +y: U32) -> Bool:
  Bool.pick(Bool, uns, U32.is_lt(x, y), Cmp.is_lt(H.i64_cmp(H.i64_of_i32(x), H.i64_of_i32(y))))

# "y if y < x else x", WHICH IS min(x, y). (the executor's
# `H.floordiv_i32` / `H.floormod_i32` ARE NOT USED because they are WRONG for a
# is `None{}` rather than a wrapped one, because a wrapped answer is a WRONG
def i32_const.of(i: H.I64) -> O.Const: O.CInt{i}

def i64_of_c(uns: Bool, +v: U32) -> O.Const:
  Bool.pick(O.Const, uns, i32_const.of(H.i64_of_hi_lo(0, v)), i32_const.of(H.i64_of_i32((v))))

def sy_bool_c(b: Bool) -> O.Const: O.CBool{b}

def exec_alu_i32.bit(+uns: Bool, op: O.Op, o: I3) -> Maybe<&1, O.Const>:
  match op o:
    case O.OpsAND{} I3{2, +a, +b, _}: Some{i64_of_c(uns, U32.and(a, b))}
    case O.OpsOR{} I3{2, +a, +b, _}: Some{i64_of_c(uns, U32.or(a, b))}
    case O.OpsXOR{} I3{2, +a, +b, _}: Some{i64_of_c(uns, U32.xor(a, b))}
    case O.OpsSHL{} I3{2, +a, +b, _}: H.when_some(&1, &1, U32, Maybe<&1, O.Const>, (Bool.pick(Maybe<&1, U32>, (U32.is_ge(b, 32)), H.if_lazy(&1, Maybe<&1, U32>, (U32.is_ge(b, 32)), u => None{}, u => Some{0}), Some{U32.shln(a, U32.to_nat(b))})), v => Some{i64_of_c((uns), v)}, None{})
    case O.OpsSHR{} I3{2, +a, +b, _}: Some{i64_of_c(uns, Bool.pick(U32, (uns), U32.shrn((a), U32.to_nat((b))), H.asr((a), U32.to_nat((b)))))}
    case _ _: None{}

# `python_alu`'s COMPARISONS (ops.py:1416-1417) are `operator.lt`, `operator.eq` and
def exec_alu_i32.cmp(+uns: Bool, op: O.Op, o: I3) -> Maybe<&1, O.Const>:
  match op o:
    case O.OpsCMPLT{} I3{2, +a, +b, _}: Some{sy_bool_c(i32_lt(uns, a, b))}
    case O.OpsCMPEQ{} I3{2, +a, +b, _}: Some{sy_bool_c(U32.is_eq(a, b))}
    case O.OpsCMPNE{} I3{2, +a, +b, _}: Some{sy_bool_c(U32.is_ne(a, b))}
    case _ _: None{}

def exec_alu_i32.div(+uns: Bool, op: O.Op, o: I3) -> Maybe<&1, O.Const>:
  match op o:
    case O.OpsDIV{} I3{2, +a, +b, _}: Some{i64_of_c(uns, Bool.pick(U32, (uns), H.floordiv_u32((a), (b)), Bool.pick(U32, (U32.is_zero(b)), 0, Bool.pick(U32, Bool.and(Bool.not(U32.is_zero(U32.sub(a, U32.mul(H.cdiv_i32_go(a, b), b)))), Bool.xor(H.i32_is_neg(U32.sub(a, U32.mul(H.cdiv_i32_go(a, b), b))), H.i32_is_neg(b))), U32.sub((H.cdiv_i32_go(a, b)), 1), (H.cdiv_i32_go(a, b))))))}
    case O.OpsMOD{} I3{2, +a, +b, _}: Some{i64_of_c(uns, Bool.pick(U32, (uns), H.floormod_u32((a), (b)), U32.sub((a), U32.mul(Bool.pick(U32, (U32.is_zero(b)), 0, Bool.pick(U32, Bool.and(Bool.not(U32.is_zero(U32.sub(a, U32.mul(H.cdiv_i32_go(a, b), b)))), Bool.xor(H.i32_is_neg(U32.sub(a, U32.mul(H.cdiv_i32_go(a, b), b))), H.i32_is_neg(b))), U32.sub((H.cdiv_i32_go(a, b)), 1), (H.cdiv_i32_go(a, b)))), (b)))))}
    case O.OpsTRUNCDIV{} I3{2, +a, +b, _}: Some{i64_of_c(uns, Bool.pick(U32, (uns), H.cdiv_u32((a), (b)), H.cdiv_i32_go((a), (b))))}
    case O.OpsTRUNCMOD{} I3{2, +a, +b, _}: Some{i64_of_c(uns, Bool.pick(U32, (uns), H.cmod_u32((a), (b)), H.cmod_i32((a), (b))))}
    case _ _: None{}

def exec_alu_i32.arith(+uns: Bool, op: O.Op, o: I3) -> Maybe<&1, O.Const>:
  match op o:
    case O.OpsADD{} I3{2, +a, +b, _}: Some{i64_of_c(uns, U32.add(a, b))}
    case O.OpsSUB{} I3{2, +a, +b, _}: Some{i64_of_c(uns, U32.sub(a, b))}
    case O.OpsMUL{} I3{2, +a, +b, _}: Some{i64_of_c(uns, U32.mul(a, b))}
    case O.OpsMAX{} I3{2, +a, +b, _}: Some{i64_of_c(uns, Bool.pick(U32, i32_lt((uns), (a), (b)), (b), (a)))}
    case O.OpsMULACC{} I3{3, +a, +b, +c}: Some{i64_of_c(uns, U32.add(U32.mul(a, b), c))}
    case _ _: None{}

def exec_alu_i32.neg(+uns: Bool, +o: I3) -> Maybe<&1, O.Const>:
  match o:
    case I3{1, +a, _, _}: Some{i64_of_c(uns, H.i32_neg(a))}
    case _: None{}

def exec_alu_i32.where(+uns: Bool, +o: I3) -> Maybe<&1, O.Const>:
  match o:
    case I3{3, +a, +b, +c}: Some{i64_of_c(uns, Bool.pick(U32, U32.is_zero(a), c, b))}
    case _: None{}

def exec_alu_i32(+uns: Bool, +op: O.Op, +o: I3) -> Maybe<&1, O.Const>:
  Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), exec_alu_i32.neg(uns, o),
    Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsWHERE{}), exec_alu_i32.where(uns, o),
      Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsTRUNC{}), Some{i64_of_c(uns, I3.a(o))},
        Bool.pick(Maybe<&1, O.Const>, O.GroupOp.comparison(op), exec_alu_i32.cmp(uns, op, o),
          Bool.pick(Maybe<&1, O.Const>, O.op_in([O.OpsDIV{}, O.OpsMOD{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}], (op)), exec_alu_i32.div(uns, op, o),
            Bool.pick(Maybe<&1, O.Const>, O.op_in([O.OpsAND{}, O.OpsOR{}, O.OpsXOR{}, O.OpsSHL{}, O.OpsSHR{}], (op)), exec_alu_i32.bit(uns, op, o),
              exec_alu_i32.arith(uns, op, o)))))))

def f32_inf() -> F32: F32.div(1.0, 0.0)

def f32_nan() -> F32: F32.sub(f32_inf(), f32_inf())

# `max(a, b)` on Python floats is `a if a > b else b`, and `math.trunc` toward zero is
def f32_cdiv(x: F32, y: F32) -> F32: F32.trunc(F32.div(x, y))

def exec_alu_f32.unary(op: O.Op, +a: F32) -> Maybe<&1, O.Const>:
  match op:
    case O.OpsLOG2{}: Some{O.CFloat{Bool.pick(F32, F32.is_gt(a, 0.0), F32.log2(a), Bool.pick(F32, F32.is_eq(a, 0.0), F32.neg(f32_inf()), f32_nan()))}}
    case O.OpsEXP2{}: Some{O.CFloat{F32.pow(2.0, (a))}}
    case O.OpsSQRT{}: Some{O.CFloat{F32.sqrt(a)}}
    case O.OpsRECIP{}: Some{O.CFloat{F32.div(1.0, (a))}}
    case O.OpsSIN{}: Some{O.CFloat{Bool.pick(F32, H.f32_is_finite(a), F32.sin(a), f32_nan())}}
    case O.OpsTRUNC{}: Some{O.CFloat{Bool.pick(F32, H.f32_is_finite(a), F32.trunc(a), a)}}
    case _: None{}

def exec_alu_f32.cmp(op: O.Op, a: F32, b: F32) -> Maybe<&1, O.Const>:
  match op:
    case O.OpsCMPLT{}: Some{sy_bool_c(F32.is_lt(a, b))}
    case O.OpsCMPEQ{}: Some{sy_bool_c(F32.is_eq(a, b))}
    case O.OpsCMPNE{}: Some{sy_bool_c(F32.is_ne(a, b))}
    case _: None{}

def exec_alu_f32.arith(op: O.Op, +a: F32, +b: F32) -> Maybe<&1, O.Const>:
  match op:
    case O.OpsADD{}: Some{O.CFloat{F32.add(a, b)}}
    case O.OpsSUB{}: Some{O.CFloat{F32.sub(a, b)}}
    case O.OpsMUL{}: Some{O.CFloat{F32.mul(a, b)}}
    case O.OpsMAX{}: Some{O.CFloat{Bool.pick(F32, F32.is_lt(a, b), b, a)}}
    case O.OpsDIV{}: Some{O.CFloat{F32.floor(F32.div((a), (b)))}}
    case O.OpsMOD{}: Some{O.CFloat{F32.sub(a, F32.mul(F32.floor(F32.div(a, b)), b))}}
    case O.OpsTRUNCDIV{}: Some{O.CFloat{f32_cdiv(a, b)}}
    case O.OpsTRUNCMOD{}: Some{O.CFloat{F32.sub(a, F32.mul(f32_cdiv(a, b), b))}}
    case O.OpsPOW{}: Some{O.CFloat{F32.pow((a), (b))}}
    case _ : exec_alu_f32.cmp(op, a, b)

def exec_alu_f32.tern(op: O.Op, +a: F32, +b: F32, +c: F32) -> Maybe<&1, O.Const>:
  match op:
    case O.OpsMULACC{}: Some{O.CFloat{F32.add(F32.mul(a, b), c)}}
    case O.OpsWHERE{}: Some{O.CFloat{Bool.pick(F32, (F32.is_ne(a, 0.0)), (b), (c))}}
    case _: None{}

def i64_big(+i: H.I64) -> Bool:
  Bool.or(H.i64_is_neg(i), Cmp.is_ge(H.i64_cmp(i, H.i64_of_i32(2147483647))))

# `exec_alu.of2` reads `ci_fits` as "fits", which is what ops.py:1432's lane choice
def i64_fits_i32(i: H.I64) -> Bool: Bool.not(i64_big(i))

def ci_bits(v: O.Const) -> U32:
  match v:
    case O.CInt{i}: H.lo32(i)
    case O.CBool{b}: Bool.to_u32(b)
    case _ : 0

def ci_fits(v: O.Const) -> Bool:
  match v:
    case O.CInt{i}: i64_fits_i32(i)
    case O.CBool{b}: True{}
    case _ : False{}

def cf_of_i.go(+i: H.I64) -> Maybe<&1, F32>:
  H.if_lazy(&1, Maybe<&1, F32>, (i64_big(i)), u => None{}, u => Some{U32.to_f32(H.lo32((i)))})

def cf(v: O.Const) -> Maybe<&1, F32>:
  match v:
    case O.CFloat{f}: Some{f}
    case O.CBool{b}: Some{U32.to_f32(Bool.to_u32(b))}
    case O.CInt{i}: cf_of_i.go(i)
    case _: None{}

# THE TRUNCATE LINE. ops.py:1434-1435 is
# `exec_alu` -- ops.py:1433, the scalar spine in Python's order, one def per
type Opr is Data:
  Opr{fits: Bool, bits: U32, f: F32}

def opr(+v: O.Const) -> Opr: Opr{ci_fits(v), ci_bits(v), Maybe.default(&1, F32, (cf(v)), 0.0)}

def Opr.fits(o: Opr) -> Bool:
  match o:
    case Opr{fits, bits, f}: fits

def Opr.f(o: Opr) -> F32:
  match o:
    case Opr{fits, bits, f}: f

def opr_f(v: O.Const) -> Bool: Opr.fits(opr(v))

# THE LANE CHOICE, and it is Python's `if ... else` in the order ops.py:1432-1435
# symbolic.py:63-68 spells out. Invalid poisons the value: ops move inside the gate
def p_invalid(+x: F.Folded, +u: U32) -> Bool: sy_is_invalid_const(x, u)

def p_gate(+x: F.Folded, +u: U32) -> Bool:
  Bool.and(Bool.and(sy_is_op(x, u, O.OpsWHERE{}), sy_nsrc_is(x, u, 3)), sy_is_invalid(x, sy_src2(x, u)))

# `UPat.cvar("gate")` IS `UPat(Ops.CONST)` (`ops.py:1492`, the one definition of `cvar`) and the
def p_where_gate(+x: F.Folded, u: U32, n: U32) -> Bool: p_gate(x, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar((x)), (u))), U32.to_nat((n))), 0))

def all_const.go(srcs: List<&2, U32>, +x: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: all_const.go(t, x, Bool.and(acc, sy_is_op(x, s, O.OpsCONST{})))

def p_bare_const(+x: F.Folded, +u: U32) -> Bool:
  Bool.or(sy_is_op(x, u, O.OpsCONST{}), Bool.and(sy_is_op(x, u, O.OpsSTACK{}), all_const.go((sy_srcs(x, u)), (x), True{})))

def is_cast_const(+x: F.Folded, +u: U32) -> Bool:
  Bool.and(Bool.and(sy_is_op(x, u, O.OpsCAST{}), sy_nsrc_is(x, u, 1)),
    sy_is_op(x, sy_src0(x, u), O.OpsCONST{}))

def all_cast_or_bad.go(srcs: List<&2, U32>, +x: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case +s <> t: all_cast_or_bad.go(t, x, Bool.and(acc, Bool.or(is_cast_const(x, s), p_invalid(x, s))))

def p_casted_const(+x: F.Folded, +u: U32) -> Bool:
  Bool.or(is_cast_const(x, u), Bool.and(sy_is_op(x, u, O.OpsSTACK{}), all_cast_or_bad.go((sy_srcs(x, u)), (x), True{})))

def p_all_casted.go(srcs: List<&2, U32>, +x: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: p_all_casted.go(t, x, Bool.and(acc, p_casted_const(x, s)))

def p_same(a: U32, b: U32) -> Bool: U32.is_eq(a, b)

# THE DTYPE SETS. `dtypes.ints` is a Python TUPLE (tinygrad/dtype.py:159, `uints + sints`)
def DTS_INTS() -> List<&2, S.Dt>:
  [S.uint8(), S.uint16(), S.uint32(), S.uint64(), S.int8(), S.int16(), S.int32(), S.int64()]

def DTS_SINTS() -> List<&2, S.Dt>: [S.int8(), S.int16(), S.int32(), S.int64()]

def DTS_INTWEAK() -> List<&2, S.Dt>:
  List.append(&2, S.Dt, DTS_INTS(), [S.weakint()])

# MEMBERSHIP IN A DTYPE LIST. `ops.bend` has `op_in` and no `dt_in`, and `fold.bend`'s
def dt_in(ds: List<&2, S.Dt>, +want: S.Dt) -> Bool:
  match ds:
    case Nil{}: False{}
    case d <> t: Bool.or(O.eq_dt(want, d), dt_in(t, want))

def p_intish(x: F.Folded, u: U32) -> Bool: dt_in(List.append(&2, S.Dt, List.append(&2, S.Dt, DTS_INTS(), [S.boolean()]), [S.weakint()]), (sy_dt1(x, u)))

# `dtypes.ints + (dtypes.weakint,)` -- tinygrad/dtype.py:93 and :307, NINE of them.
def dt_intweak(d: S.Dt) -> Bool: dt_in(DTS_INTWEAK(), d)

def p_intweak(x: F.Folded, u: U32) -> Bool: dt_intweak(sy_dt1(x, u))

# (ops.py:246) reaches it through the fold; the three `cast(...)` rules below
def sy_arg_dt.of(a: O.Arg) -> Maybe<&1, S.Dt>:
  match a:
    case O.ADt{d}: Some{d}
    case _: None{}

def sy_arg_dt(x: F.Folded, u: U32) -> Maybe<&1, S.Dt>: sy_arg_dt.of(sy_arg(x, u))

def p_dt1(m: Maybe<&1, S.Dt>, want: S.Dt) -> Bool:
  match m:
    case Some{d}: O.eq_dt(d, want)
    case None{}: False{}

# symbolic.py:32  `def fits(x, v): return x.dtype not in dtypes.sints or x.dtype.min <= v <= x.dtype.max`
def fits(+dt: S.Dt, +v: H.I64) -> Bool: H.if_lazy(&2, Bool, (dt_in(DTS_SINTS(), dt)), u => Bool.and(H.when_some(&2, &2, U32, Bool, (S.Dt.min(dt)), w0 =>
                                                                                                        +m = w0
                                                                                                        H.i64_le(H.i64_neg(True{}, H.i64_of_hi_lo(0, m)), v), True{}), H.when_some(&2, &2, U32, Bool, (S.Dt.max(dt)), w0 =>
                                                                                                                                                                           +t = w0
                                                                                                                                                                           H.i64_le(v, H.i64_of_hi_lo(0, t)), True{})), u => True{})

def p_bool(x: F.Folded, u: U32) -> Bool: sy_dt_is(x, u, S.boolean())

def p_weakint(x: F.Folded, u: U32) -> Bool: sy_dt_is(x, u, S.weakint())

def dt_weak(c: S.Cls) -> Bool:
  match c:
    case S.CWeakInt{}: True{}
    case S.CWeakFloat{}: True{}
    case _: False{}

def dt_weak_of(d: S.Dt) -> Bool: dt_weak(S.Dt.cls(d))

def const_i64(m: Maybe<&2, O.Const>, n: H.I64) -> Bool:
  match m:
    case Some{O.CInt{i}}: Cmp.is_eq(H.i64_cmp(i, n))
    case _: False{}

def p_is_const_i(x: F.Folded, u: U32, n: H.I64) -> Bool: const_i64(sy_val(x, u), n)

def cb_true(m: Maybe<&2, O.Const>) -> Bool:
  match m:
    case Some{O.CBool{True{}}}: True{}
    case _: False{}

def cb_false(m: Maybe<&2, O.Const>) -> Bool:
  match m:
    case Some{O.CBool{False{}}}: True{}
    case _: False{}

def p_is_const_true(x: F.Folded, u: U32) -> Bool: cb_true(sy_val(x, u))

def p_is_const_false(x: F.Folded, u: U32) -> Bool: cb_false(sy_val(x, u))

def p_is_const_0(x: F.Folded, u: U32) -> Bool: p_is_const_i(x, u, H.i64_of_i32(0))

def p_is_const_1(x: F.Folded, u: U32) -> Bool: p_is_const_i(x, u, H.i64_of_i32(1))

def p_is_const_neg1(x: F.Folded, u: U32) -> Bool: p_is_const_i(x, u, H.i64_of_i32(4294967295))

def const_i32(v: O.Const) -> Maybe<&1, U32>:
  match v:
    case O.CInt{+i}: H.if_lazy(&1, Maybe<&1, U32>, ((Bool.and(H.i64_le(H.i64_of_hi_lo(2147483648, 0), (i)), H.i64_le((i), H.i64_of_i32(2147483647))))), u => Some{(H.lo32((i)))}, u => None{})
    case O.CBool{b}: Some{Bool.to_u32(b)}
    case _: None{}

# `c.val == 0` / `== 1` / NEITHER, as ONE Nat, which is the three-way symbolic.py:136
def sy_cval3.go(v: O.Const) -> U32:
  match v:
    case O.CInvalid{}: 2
    case O.CBool{b}: Bool.pick(U32, b, 1, 0)
    case O.CInt{+i}: Bool.pick(U32, Cmp.is_eq(H.i64_cmp(i, H.i64_of_i32(0))), 0,
      Bool.pick(U32, Cmp.is_eq(H.i64_cmp(i, H.i64_of_i32(1))), 1, 2))
    case O.CFloat{+f}: Bool.pick(U32, F32.is_eq(f, 0.0), 0, Bool.pick(U32, F32.is_eq(f, 1.0), 1, 2))

def sy_is_cint(m: Maybe<&2, O.Const>) -> Bool:
  match m:
    case Some{O.CInt{i}}: True{}
    case _: False{}

# A CONST at a dtype, value already in range. `sy_const_put` rather than `sy_const`
def sp_const(dt: S.Dt, i: H.I64, +ar: O.Arena) -> U32: sy_const_put(dt, O.CInt{i}, ar)

# `const_like(False, dtypes.bool)` and `const_like(0)`, which the zero-folding rules
# `simplify_pow` -- symbolic.py:16-21. TWO of its FIVE arms are ported; the other
# `fold_bitcast` -- symbolic.py:23-26,
def fold_bitcast.v(m: Maybe<&2, O.Const>, +x: F.Folded, u: U32) -> Maybe<&1, U32>:
  match m:
    case Some{O.CInt{i}}: Some{sp_const(sy_dt1(x, u), i, sy_ar(x))}
    case _: None{}

# `fold_const_alu` -- symbolic.py:29,
# the rules. a rule's captures are `src[k]` of the node it matched -- Python's compiled

# symbolic.py:80  (invalid_pat.broadcast(), lambda i: i)
def mint_ar(ar: O.Arena) -> O.Found: O.Found{ar, 0}

def mint_bin(+f: O.Found, op: O.Op, a: U32, b: U32) -> O.Found:
  O.UOp.new(O.Found.ar(f), op, [a, b], O.ANone{}, O.TNone{})

def mint_cast(+f: O.Found, a: U32, dt: S.Dt) -> O.Found:
  O.UOp.new(O.Found.ar(f), O.OpsCAST{}, [a], O.ADt{dt}, O.TNone{})

# `UOp.const(v, dt)` at an explicit arena, and `O.UOp.const` has already interned the BARE
def mint_cst(needs: Bool, +f: O.Found, dt: S.Dt) -> O.Found:
  match needs:
    case True{}: mint_cast(f, O.Found.i(f), dt)
    case False{}: f

def mint_const(+f: O.Found, v: O.Const, +dt: S.Dt) -> O.Found:
  mint_cst(sy_needs_cast(dt, v), f, dt)

def mint_replace(+f: O.Found, +x: F.Folded, +u: U32, src: List<&2, U32>) -> O.Found:
  O.UOp.new(O.Found.ar(f), O.Node.op(O.Arena.node(sy_ar(x), u)), src, O.Node.arg(O.Arena.node(sy_ar(x), u)), O.Node.tag(O.Arena.node(sy_ar(x), u)))

# `CMPEQ(x, CONST(False))`. the name did not change and the node did -- see `symbolic.py:140`.
def mint_not(+f: O.Found, v: U32) -> O.Found:
  +c = O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CBool{False{}}}, O.TNone{})
  mint_bin(c, O.OpsCMPEQ{}, v, O.Found.i(c))

# `x.ne(y)` AT THE PIN IS `x.eq(y).logical_not()` (mixin/elementwise.py:332-336 AT
def mint_ne(+f: O.Found, x: U32, y: U32) -> O.Found:
  +eq = mint_bin(f, O.OpsCMPEQ{}, x, y)
  mint_not(eq, O.Found.i(eq))

# symbolic.py:462  ((UPat.var("x") * UPat.var("x")).reciprocal(),
# symbolic.py:439-442 -- `# this is symbolic 2.0` -- the SINK cleanup, upstream's
def p_sink_like(x: F.Folded, s: U32) -> Bool:
  sy_op_in(x, s, [O.OpsNOOP{}, O.OpsSTACK{}, O.OpsSINK{}, O.OpsAFTER{}])

def any_sink_like(srcs: List<&2, U32>, +x: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: any_sink_like(t, x, Bool.or(acc, p_sink_like(x, s)))

def sink_srcs.go(srcs: List<&2, U32>, +x: F.Folded, acc: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match srcs:
    case Nil{}: acc
    case +s <> t: sink_srcs.go(t, x, List.append(&2, List<&2, U32>, acc, [Bool.pick(List<&2, U32>, p_sink_like(x, s), sy_srcs(x, s), [s])]))

# `UPat.alu` (ops.py:1543) hands a COMMUTATIVE op a LIST `src`, and a list is
type Sw is Data:
  Sw{ok: Bool, a: U32, b: U32}

def Sw.ok(p: Sw) -> Bool:
  match p:
    case Sw{ok, a, b}: ok

def Sw.a(p: Sw) -> U32:
  match p:
    case Sw{ok, a, b}: a

def Sw.b(p: Sw) -> U32:
  match p:
    case Sw{ok, a, b}: b

def sw.of(t0: Bool, +t1: Bool, +s0: U32, +s1: U32) -> Sw:
  Sw{Bool.or(t0, t1), Bool.pick(U32, (t1), (s1), (s0)), Bool.pick(U32, (t1), (s0), (s1))}

def mint_neg(+f: O.Found, v: U32) -> O.Found:
  +m1 = O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(U32.sub(0, 1))}}, O.TNone{})
  mint_bin(m1, O.OpsMUL{}, v, O.Found.i(m1))

def mint_const_like.go(tv: Maybe<&1, O.Const>, +f: O.Found, dt: S.Dt) -> Maybe<&1, O.Found>:
  match tv:
    case Some{+w}: Some{mint_const(O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{w}, O.TNone{}), w, dt)}
    case None{}: None{}

def mint_const_like(+f: O.Found, +x: F.Folded, +u: U32, v: O.Const) -> Maybe<&1, O.Found>:
  mint_const_like.go(sy_trunc(sy_dt1(x, u), v), f, sy_dt1(x, u))

def mint_alu(+op: O.Op, +f: O.Found, +srcs: List<&2, U32>) -> O.Found:
  O.UOp.new(O.Found.ar(f), op, srcs, O.ANone{}, O.TNone{})

def mint_where(+f: O.Found, c: U32, t: U32, e: U32) -> O.Found:
  mint_alu(O.OpsWHERE{}, f, [c, t, e])

def sp_pow.cint_f(+i: H.I64, +x: F.Folded, +u: U32, +f: O.Found) -> Maybe<&1, O.Found>:
  Bool.pick(Maybe<&1, O.Found>, H.i64_is_neg(i), sy_now(&1, Maybe<&1, O.Found>, w1 => 
                                                     +r = O.UOp.new(O.Found.ar(f), (O.OpsRECIP{}), [(u)], O.ANone{}, O.TNone{})
                                                     H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like(r, x, u, O.CInt{H.i64_sub(H.i64_of_i32(0), i)})), w0 =>
                                                     +c = w0
                                                     Some{mint_bin(c, O.OpsPOW{}, O.Found.i(r), O.Found.i(c))}, None{})),
    Bool.pick(Maybe<&1, O.Found>, Cmp.is_eq(H.i64_cmp(i, H.i64_of_i32(0))),
      mint_const_like(f, x, u, O.CInt{H.i64_of_i32(1)}), None{}))

def simplify_pow_f.val(m: Maybe<&2, O.Const>, +x: F.Folded, +u: U32, +f: O.Found) -> Maybe<&1, O.Found>:
  match m:
    case Some{O.CInt{i}}: sp_pow.cint_f(i, x, u, f)
    case _: None{}

# (`ops.py:1481`) -- a stack with one SRC -- so the pattern matches a stack of one or
def all_invalid.go(srcs: List<&2, U32>, +x: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: all_invalid.go(t, x, Bool.and(acc, p_invalid(x, s)))

def sym_82.put(+x: F.Folded, +u: U32, +f: O.Found) -> O.Found:
  +inv = O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}}, O.TNone{})
  +sh = O.UOp.new(O.Found.ar((inv)), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32((sy_nsrc(x, u)))}}, O.TNone{})
  O.UOp.new(O.Found.ar(sh), O.OpsEXPAND{}, [O.Found.i(inv), O.Found.i(sh)], O.ANone{}, O.TNone{})

# symbolic.py:81  (UPat(GroupOp.Unary|{CAST, BITCAST}, src=(invalid_pat,)), lambda i: i)
# symbolic.py:90  (invalid_pat.where(UPat(), UPat()), lambda i: i)
# symbolic.py:91  (invalid_gate.where(UPat.var("a"), UPat.var("b")),
# symbolic.py:99  (UPat(Ops.STORE, src=(UPat(Ops.INDEX, src=(UPat(), invalid_pat),
# symbolic.py:100-101  (UPat(Ops.LOAD, src=(UPat(Ops.INDEX, ...).or_casted(),),
# symbolic.py:117  (UPat({ADD, XOR, OR}, src=[UPat.var("x"), UPat.const(0)]),
# symbolic.py:120  (UPat.var("x") // UPat.var("x"), lambda x: x.const_like(1))
# THE REBIND SHAPE, ONCE. `sym_126` (symbolic.py:123, `(x^y)^y`) and `sym_127`
# symbolic.py:123  ((UPat.var("x") ^ UPat.var("y")) ^ UPat.var("y"), lambda x,y: x)
def p_all_bare.go(srcs: List<&2, U32>, +x: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: p_all_bare.go(t, x, Bool.and(acc, p_bare_const(x, s)))

# symbolic.py:158  (UPat(GroupOp.ALU-{THREEFRY}, src=bare_const, name="a"),
def mint_const_v(m: Maybe<&2, O.Const>, +f: O.Found, +dt: S.Dt) -> Maybe<&1, O.Found>:
  match m:
    case Some{v}: mint_const_like.go(sy_trunc(dt, v), f, dt)
    case None{}: None{}

# symbolic.py:155  (UPat(Ops.CAST, dtypes.all, name="root", src=(UPat.cvar("c"),)),
# symbolic.py:157  (UPat(Ops.CAST, dtypes.all, name="root",
# symbolic.py:162 -- the CASTED spelling of `:161`. The two rules differ in the PATTERN only
def p_const(+x: F.Folded, +u: U32) -> Sw:
  sw.of(sy_is_const(x, sy_src0(x, u)), sy_is_const(x, sy_src1(x, u)), sy_src0(x, u), sy_src1(x, u))

# `UOp.dtype` (ops.py:246) reads a CAST's `arg`, and a PATTERN CONSTRAINT is not
def p_cast1(+x: F.Folded, +s: U32) -> Bool:
  Bool.and(sy_is_op(x, s, O.OpsCAST{}), sy_nsrc_is(x, s, 1))

def p_cast_at(+x: F.Folded, +s: U32, want: S.Dt) -> Bool:
  Bool.and(p_cast1(x, s), p_dt1(sy_arg_dt(x, s), want))

# symbolic.py:124  ((UPat.var() % UPat.var("y")).named("base") % UPat.var("y"),
# symbolic.py:138  (UPat.var("x", dtype=dtypes.bool).eq(UPat.const(True, dtypes.bool)),
# symbolic.py:144  (UPat.var("x", dtype=dtypes.bool).cast(dtypes.wints).eq(UPat.cvar("c")),
def sym_144c.hit(hit: Bool, +c3: U32, +p: Sw, +x: F.Folded) -> Maybe<&1, O.Found>:
  match hit:
    case True{}: Some{Bool.pick(O.Found, U32.is_eq(c3, 0), mint_not((mint_ar(sy_ar(x))), (sy_src0(x, Sw.a(p)))), Bool.pick(O.Found, U32.is_eq(c3, 1), O.Found{O.Found.ar((mint_ar(sy_ar(x)))), (sy_src0(x, Sw.a(p)))}, mint_const(O.UOp.new(O.Found.ar((mint_ar(sy_ar(x)))), O.OpsCONST{}, Nil{}, O.APy{O.CBool{False{}}}, O.TNone{}), O.CBool{False{}}, S.boolean())))}
    case _: None{}

# symbolic.py:137  (UPat.var("x", dtype=dtypes.ints+(dtypes.bool, dtypes.weakint)).trunc(),
# symbolic.py:144-145  ((UPat.var("x") & UPat.cvar("mask")) >> UPat.cvar("k"),
type Mc is Data:
  Mc{ok: Bool, m: U32, k: U32}

def Mc.ok(c: Mc) -> Bool:
  match c:
    case Mc{ok, m, k}: ok

def Mc.m(c: Mc) -> U32:
  match c:
    case Mc{ok, m, k}: m

def Mc.k(c: Mc) -> U32:
  match c:
    case Mc{ok, m, k}: k

def mc32.mask(mo: Maybe<&2, O.Const>, k: Maybe<&1, U32>) -> Mc:
  match mo:
    case Some{v}: Mc{(True{}), Maybe.default(&1, U32, (const_i32(v)), 0), Maybe.default(&1, U32, k, 0)}
    case None{}: Mc{(False{}), Maybe.default(&1, U32, (None{}), 0), Maybe.default(&1, U32, k, 0)}

def mc32.of(mo: Maybe<&2, O.Const>, ko: Maybe<&2, O.Const>) -> Mc:
  match ko:
    case Some{v}: mc32.mask(mo, const_i32(v))
    case None{}: mc32.mask(mo, None{})

def sym_147.put(+k: U32, v: U32, +f: O.Found) -> O.Found:
  +c = mint_const(O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(k)}}, O.TNone{}), O.CInt{H.i64_of_i32(k)}, S.weakint())
  mint_bin(c, O.OpsSHR{}, v, O.Found.i(c))

# symbolic.py:160-162  (UPat(GroupOp.Binary-{Ops.THREEFRY}, src=[casted_const, bare_const], name="a"),
# `dt = promo_dtype(a.src)` -- ops.py:120 -- and `F.promo_dtype` is the same lattice
def ccast_cst.of(m: Maybe<&1, O.Const>, +f: O.Found, dt: S.Dt) -> Maybe<&1, O.Found>:
  match m:
    case Some{+v}: Some{mint_const(O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{v}, O.TNone{}), v, dt)}
    case _: None{}

def ccast_cst(v: Maybe<&2, O.Const>, +f: O.Found, +dt: S.Dt) -> Maybe<&1, O.Found>:
  ccast_cst.of(H.when_some(&2, &1, O.Const, Maybe<&1, O.Const>, (v), v => sy_trunc(((dt)), (v)), None{}), f, dt)

# way past, which is a dead node here and a WRONG rewrite if the arena ever grows.
# symbolic.py:192  (((UPat.var(None, dtypes.uint64)<<32)
# symbolic.py:463  ((UPat.var("x") * UPat.var("x") * UPat.var("x")).reciprocal(),
# symbolic.py:464  ((UPat.var("x") * UPat.cvar("c")).reciprocal(),
def OP_BINARY_NC() -> List<&2, O.Op>:
  [O.OpsADD{}, O.OpsMUL{}, O.OpsTRUNCDIV{}, O.OpsMAX{}, O.OpsTRUNCMOD{}, O.OpsXOR{},
   O.OpsSHL{}, O.OpsSHR{}, O.OpsOR{}, O.OpsAND{}, O.OpsSUB{}, O.OpsFDIV{},
   O.OpsPOW{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsTHREEFRY{}]

def OP_IDEMPOTENT() -> List<&2, O.Op>: [O.OpsAND{}, O.OpsMAX{}, O.OpsOR{}]

# symbolic.py:84  (UPat(GroupOp.Unary|{Ops.CAST, Ops.BITCAST}, src=(invalid_gate,), name="op"),
def mint_bitcast(+f: O.Found, a: U32, dt: S.Dt) -> O.Found:
  O.UOp.new(O.Found.ar(f), O.OpsBITCAST{}, [a], O.ADt{dt}, O.TNone{})

def sym_84.inner(+f: O.Found, +a: U32, +dt: S.Dt, +is_cast: Bool) -> O.Found:
  match is_cast:
    case True{}: mint_cast(f, a, dt)
    case _: mint_bitcast(f, a, dt)

def sym_84.put(+x: F.Folded, +u: U32, +f: O.Found) -> O.Found:
  +g = sy_src0(x, u)
  +v = sy_src1(x, g)
  +i = sy_src2(x, g)
  +inner = sym_84.inner(f, v, sy_dt1(x, u), O.eq_op(sy_op((x), (u)), O.OpsCAST{}))
  mint_where(inner, sy_src0(x, g), O.Found.i(inner), i)

# symbolic.py:89  (UPat(GroupOp.Binary-GroupOp.Comparison, src=[invalid_pat, UPat()]),
# symbolic.py:95  (UPat.var("cond").where(invalid_pat, UPat.var("val")),
def sym_95.put(+x: F.Folded, +u: U32, +f: O.Found) -> O.Found:
  +n = mint_not(f, sy_src0(x, u))
  mint_where(n, O.Found.i(n), sy_src2(x, u), sy_src1(x, u))

def sym_95.hit(hit: Bool, val_bad: Bool, +x: F.Folded, +u: U32) -> Maybe<&1, O.Found>:
  match hit:
    case True{}:
      match val_bad:
        case True{}: Some{O.Found{sy_ar(x), sy_src1(x, u)}}
        case _: Some{sym_95.put(x, u, mint_ar(sy_ar(x)))}
    case _: None{}

# symbolic.py:97  (UPat.var("a").where(invalid_gate, UPat.var("c")), lambda cond,i,x,a,c:
def sym_97.put(+x: F.Folded, +u: U32, +f: O.Found) -> O.Found:
  +g = sy_src1(x, u)
  +a = sy_src0(x, u)
  +n = mint_not(f, a)
  +o = mint_bin(n, O.OpsOR{}, O.Found.i(n), sy_src0(x, g))
  +w = mint_where(o, a, sy_src1(x, g), sy_src2(x, u))
  mint_where(w, O.Found.i(o), O.Found.i(w), sy_src2(x, g))

# symbolic.py:99  (UPat.var("a").where(UPat.var("b"), invalid_gate), lambda cond,i,x,a,b:
def sym_99.put(+x: F.Folded, +u: U32, +f: O.Found) -> O.Found:
  +g = sy_src2(x, u)
  +a = sy_src0(x, u)
  +b = sy_src1(x, u)
  +o = mint_bin(f, O.OpsOR{}, a, sy_src0(x, g))
  +w = mint_where(o, a, b, sy_src1(x, g))
  mint_where(w, O.Found.i(o), O.Found.i(w), sy_src2(x, g))

# symbolic.py:121  (UPat({Ops.SHL, Ops.SHR}, src=(UPat.var("x"), UPat.const(0))), lambda x: x)
# symbolic.py:122  (UPat.var("x") * 1, lambda x: x)
# symbolic.py:124  (UPat.var("x") // 1, lambda x: x)
# symbolic.py:125  (UPat.var("x") // -1, lambda x: -x)
# symbolic.py:130  (UPat.var("x", dtype=dtypes.bool) & UPat.cvar("c"),
# symbolic.py:131  (UPat.var("x", dtype=dtypes.bool) | UPat.cvar("c"),
# symbolic.py:133  (UPat(GroupOp.Idempotent, src=(UPat.var("x"), UPat.var("x"))), lambda x: x)
# symbolic.py:135  (UPat.var("x", dtype=dtypes.bool).where(UPat.const(True, dtypes.bool),
# symbolic.py:136  (UPat.var("x", dtype=dtypes.bool).where(UPat.const(False, dtypes.bool),
# symbolic.py:142  (UPat.var("x") < UPat.var("x"), lambda x: x.const_like(False, dtypes.bool))
# symbolic.py:143  (UPat.var("x") % UPat.var("x"), lambda x: x.const_like(0))
# symbolic.py:144  (UPat.var("x") ^ UPat.var("x"), lambda x: x.const_like(0))
# symbolic.py:145  (UPat.var("x") & 0, lambda x: x.const_like(0))
# symbolic.py:155  (UPat.var("x", dtype=dtypes.ints+(dtypes.bool, dtypes.weakint))
# symbolic.py:167  (UPat.var('x', dtype=dtypes.bool) * UPat.var('y', dtype=dtypes.bool),
# symbolic.py:168  (UPat.var('x', dtype=dtypes.bool) + UPat.var('y', dtype=dtypes.bool),
# symbolic.py:169  (UPat.var('x', dtype=dtypes.bool).maximum(UPat.var('y', dtype=dtypes.bool)),
# symbolic.py:173  (UPat.var("x") / UPat.var("x"), lambda x: x.const_like(1))
# symbolic.py:186  (UPat.var('x').cast(name="a").cast(name="b"),
# symbolic.py:188  (UPat(Ops.BITCAST, name="b", src=(UPat.var('x').bitcast(),)),
# `mixin/elementwise.py:57` AT `f5ac54685074` IS `self.cast(dtypes.bool).eq(False)`.
# symbolic.py:243  (UPat.var("x", dtype=dtypes.bool) | UPat.var("x", dtype=dtypes.bool).logical_not(),
# symbolic.py:250  (UPat.var("x") + UPat.var("x"), lambda x: x*2)
# symbolic.py:256  (UPat.var("cond", dtype=dtypes.bool).logical_not().where(UPat.var("t"), UPat.var("f")),
# symbolic.py:262  a.where(b.where(c, d), d) -> (a&b).where(c, d)
# symbolic.py:264  a.where(c, b.where(c, d)) -> (a|b).where(c, d)
# symbolic.py:273  (UPat.var("a").where(UPat.var("b").where(UPat.var("c"), UPat.var("d")),
# symbolic.py:271  (UPat.var("gate").where(UPat.var("x"), 0) != 0, lambda gate,x: gate & (x != 0))
def p_mul_c(+x: F.Folded, +m: U32) -> Bool:
  Bool.and(Bool.and(sy_is_op(x, m, O.OpsMUL{}), sy_nsrc_is(x, m, 2)), Sw.ok(p_const(x, m)))

def sym_245.vside(+x: F.Folded, +m: U32) -> U32: Sw.b(p_const(x, m))

def sym_245.cside(+x: F.Folded, +m: U32) -> U32: Sw.a(p_const(x, m))

# symbolic.py:245  (UPat.var("x") * UPat.cvar("c0") + UPat.var("x") * UPat.cvar("c1"),
def sym_245.iv(m: Maybe<&2, O.Const>) -> Maybe<&1, H.I64>:
  match m:
    case Some{O.CInt{i}}: Some{i}
    case _: None{}

def sym_245.sum(a: Maybe<&1, H.I64>, b: Maybe<&1, H.I64>) -> Maybe<&1, H.I64>:
  match a:
    case Some{+p}:
      match b:
        case Some{+q}: Some{H.i64_add(p, q)}
        case None{}: None{}
    case None{}: None{}

def sym_245.hit(ok: Bool, +x: F.Folded, +u: U32) -> Maybe<&1, O.Found>:
  match ok:
    case True{}:
                 +m0 = sy_src0(x, u)
                 +s = mint_bin(mint_ar(sy_ar(x)), O.OpsADD{}, sym_245.cside(x, m0), sym_245.cside(x, sy_src1(x, u)))
                 Some{mint_bin(s, O.OpsMUL{}, sym_245.vside(x, m0), O.Found.i(s))}
    case _: None{}

# symbolic.py:247  (UPat.var("x") + UPat.var("x") * UPat.cvar("c"), lambda x,c: x*(c+1))
def sym_247.iv(m: Maybe<&2, O.Const>, +dt: S.Dt) -> Bool:
  match m:
    case Some{O.CInt{i}}: fits(dt, H.i64_add(i, H.i64_of_i32(1)))
    case _: False{}

def p_add2(+x: F.Folded, +s: U32) -> Bool:
  Bool.and(sy_is_op(x, s, O.OpsADD{}), sy_nsrc_is(x, s, 2))

def sym_251.inner(+x: F.Folded, +u: U32) -> U32:
  Bool.pick(U32, p_add2(x, sy_src0(x, u)), sy_src0(x, u), sy_src1(x, u))

def sym_251.z(+x: F.Folded, +u: U32) -> U32:
  Bool.pick(U32, p_add2(x, sy_src0(x, u)), sy_src1(x, u), sy_src0(x, u))

def sym_251.fb(b: F.Bnd, +dt: S.Dt) -> Bool:
  match b:
    case F.BndInt{neg, mag}: fits(dt, H.i64_mul(H.i64_neg(neg, mag), H.i64_of_i32(2)))
    case _: Bool.not(dt_in(DTS_SINTS(), dt))

# symbolic.py:230 -- `commutative`, and it is a composition and not a rule of its own.
# symbolic.py:248  ((UPat.var("y") + UPat.var("x")) + UPat.var("x") * UPat.cvar("c"),
def sym_248.prod(+x: F.Folded, +u: U32) -> U32:
  +i = sym_251.inner(x, u)
  Bool.pick(U32, p_mul_c(x, sym_251.z(x, u)), sym_251.z(x, u),
    Bool.pick(U32, p_mul_c(x, sy_src0(x, i)), sy_src0(x, i), sy_src1(x, i)))

def sym_248.v(+x: F.Folded, +u: U32) -> U32: sym_245.vside(x, sym_248.prod(x, u))

def sym_248.k(+x: F.Folded, +u: U32) -> U32: sym_245.cside(x, sym_248.prod(x, u))

def sym_248.iv(m: Maybe<&2, O.Const>, +dt: S.Dt) -> Bool:
  match m:
    case Some{O.CInt{i}}: fits(dt, H.i64_add(i, H.i64_of_i32(1)))
    case _: False{}

def sym_248.fitc(c: O.Const, +dt: S.Dt) -> Bool:
  match c:
    case O.CInt{i}: fits(dt, i)
    case _: Bool.not(dt_in(DTS_SINTS(), dt))

def sym_248.bc(b: F.Bnd) -> O.Const:
  match b:
    case F.BndInt{neg, mag}: O.CInt{H.i64_neg(neg, mag)}
    case _: O.CInvalid{}

# symbolic.py:246  ((UPat.var("y") + UPat.var("x") * UPat.cvar("c0")) + UPat.var("x") * UPat.cvar("c1"),
def sym_246.cv(m: Maybe<&2, O.Const>) -> Maybe<&1, H.I64>:
  match m:
    case Some{O.CInt{i}}: Some{i}
    case _: None{}

def sym_246.add(m: Maybe<&1, H.I64>, n: Maybe<&1, H.I64>) -> Maybe<&1, H.I64>:
  match m:
    case Some{+a}:
      match n:
        case Some{+b}: Some{H.i64_add(a, b)}
        case None{}: None{}
    case None{}: None{}

# symbolic.py:254  (UPat.cvar("y") * (UPat.var("x", dtype=dtypes.weakint) + UPat.cvar("c")),
def sym_254.add_side(+x: F.Folded, +u: U32) -> U32: Sw.b(p_const(x, u))

# symbolic.py:266 and :269 -- two wheres under the same condition combine.
# symbolic.py:269  ((UPat.var("y") + UPat.var("c").where(UPat.var("t"), UPat.var("f")))
# symbolic.py:272  (UPat.var("c").where(UPat.var("t"), 0) + UPat.var("c").where(0, UPat.var("f")),
# symbolic.py:284 -- `x.alu(op, c1).alu(op, c2) -> x.alu(op, c1.alu(op, c2))`, ONE RULE PER
def assoc_op(op: O.Op) -> Bool:
  match op:
    case O.OpsADD{}: True{}
    case O.OpsMAX{}: True{}
    case O.OpsMUL{}: True{}
    case O.OpsOR{} : True{}
    case O.OpsXOR{}: True{}
    case _         : False{}

def sym_284.v(+x: F.Folded, +u: U32) -> U32: Sw.b(p_const(x, u))

def sym_284.c(+x: F.Folded, +u: U32) -> U32: Sw.a(p_const(x, u))

def sym_284.gk(m: Maybe<&1, O.Const>) -> Maybe<&1, H.I64>:
  match m:
    case Some{O.CInt{i}}: Some{i}
    case _: None{}

# ---- `symbolic.py:129`, `fold_add_divmod_recombine` -----------------------------
def pc_v.go(m: Maybe<&1, O.Const>, op: O.Op) -> H.I64:
  match m:
    case Some{O.CInt{i}}: i
    case _: Bool.pick(H.I64, O.eq_op((op), O.OpsMUL{}), H.i64_of_i32(1), H.i64_of_i32(0))

def pc_v(+ar: O.Arena, +i: U32, +op: O.Op) -> H.I64: pc_v.go(O.UOp.pop_const_val(ar, i, op), op)

def pc_n(+ar: O.Arena, +i: U32, op: O.Op) -> U32:
  Bool.pick(U32, O.UOp.pop_const_hits(ar, i, op), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(0)), 0), i)

def pc_cv.some(m: Maybe<&1, O.Const>) -> Maybe<&1, H.I64>:
  match m:
    case Some{O.CInt{i}}: Some{i}
    case _: None{}

def cval.go(m: Maybe<&1, O.Const>) -> H.I64:
  match m:
    case Some{O.CInt{i}}: i
    case _: H.i64_of_i32(0)

def cval(+ar: O.Arena, +i: U32) -> H.I64: cval.go(O.UOp.ssimplify_val(ar, i))

def pc_cv(+ar: O.Arena, +i: U32, op: O.Op) -> Maybe<&1, H.I64>:
  Bool.pick(Maybe<&1, H.I64>,
    Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, i)), op),
             O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(1)), 0))), O.OpsCONST{})),
    pc_cv.some(O.UOp.ssimplify_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(1)), 0))), None{})

# `_quotient_base(q, base, div)` -- divandmod.py:32-42: `base` or `base - k*div`, and the second
def qb.mc(mc: Maybe<&1, H.I64>, +ar: O.Arena, +q0: U32, +base: U32, +div: H.I64, +s: H.I64, +qv: H.I64, +num0: U32, a0: H.I64, +x: F.Folded) -> Maybe<&1, O.Found>:
  match mc:
    case Some{+c}:
                   H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(Bool.not(H.i64_is_neg(div)), Cmp.is_eq(H.i64_cmp(qv, H.i64_mul(c, div))))), w0 => sy_now(&1, Maybe<&1, O.Found>, w2 => 
                                                                                                                                                     +t = H.i64_add(H.i64_sub(pc_v(ar, (pc_n(ar, num0, O.OpsADD{})), O.OpsADD{}), pc_v(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, q0)), U32.to_nat(0)), 0), O.OpsADD{})), c)
                                                                                                                                                     H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(U32.is_eq(pc_n(ar, (pc_n(ar, num0, O.OpsADD{})), O.OpsADD{}), pc_n(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, q0)), U32.to_nat(0)), 0), O.OpsADD{})),
                                                                                                                                                     Cmp.is_eq(H.i64_cmp(H.i64_mod(t, (H.i64_mul(c, div))), H.i64_of_i32(0))))), w0 => sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                                                                                     H.if_lazy(&1, Maybe<&1, O.Found>, (Cmp.is_eq(H.i64_cmp((H.i64_sub(H.i64_div(t, (H.i64_mul(c, div))), s)), H.i64_of_i32(0)))), w0 => Some{O.Found{O.Found.ar(mint_ar(ar)), base}}, w0 => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like((mint_ar(ar)), x, base, O.CInt{H.i64_mul((H.i64_sub(H.i64_div(t, (H.i64_mul(c, div))), s)), (H.i64_mul(c, div)))})), w0 =>
                                                                                                                                                     +c = w0
                                                                                                                                                     Some{mint_bin(c, O.OpsSUB{}, base, O.Found.i(c))}, None{}))), w0 => None{})), w0 => H.if_lazy(&1, Maybe<&1, O.Found>, (Cmp.is_eq(H.i64_cmp(qv, div))), w0 => sy_now(&1, Maybe<&1, O.Found>, w2 => 
                                                                                                                                                                                                                                                                                                                  +t = H.i64_add(H.i64_sub(pc_v(ar, num0, O.OpsADD{}), pc_v(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, q0)), U32.to_nat(0)), 0), O.OpsADD{})), a0)
                                                                                                                                                                                                                                                                                                                  H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(U32.is_eq(pc_n(ar, num0, O.OpsADD{}), pc_n(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, q0)), U32.to_nat(0)), 0), O.OpsADD{})),
                                                                                                                                                                                                                                                                                                                  Cmp.is_eq(H.i64_cmp(H.i64_mod(t, div), H.i64_of_i32(0))))), w0 => sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                                                                                                                                                                                                                                                  H.if_lazy(&1, Maybe<&1, O.Found>, (Cmp.is_eq(H.i64_cmp((H.i64_sub(H.i64_div(t, div), s)), H.i64_of_i32(0)))), w0 => Some{O.Found{O.Found.ar(mint_ar(ar)), base}}, w0 => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like((mint_ar(ar)), x, base, O.CInt{H.i64_mul((H.i64_sub(H.i64_div(t, div), s)), div)})), w0 =>
                                                                                                                                                                                                                                                                                                                  +c = w0
                                                                                                                                                                                                                                                                                                                  Some{mint_bin(c, O.OpsSUB{}, base, O.Found.i(c))}, None{}))), w0 => None{})), w0 => None{}))
    case None{}  : H.if_lazy(&1, Maybe<&1, O.Found>, (Cmp.is_eq(H.i64_cmp(qv, div))), w0 => sy_now(&1, Maybe<&1, O.Found>, w2 => 
                                                                                                +t = H.i64_add(H.i64_sub(pc_v(ar, num0, O.OpsADD{}), pc_v(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, q0)), U32.to_nat(0)), 0), O.OpsADD{})), a0)
                                                                                                H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(U32.is_eq(pc_n(ar, num0, O.OpsADD{}), pc_n(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, q0)), U32.to_nat(0)), 0), O.OpsADD{})),
                                                                                                Cmp.is_eq(H.i64_cmp(H.i64_mod(t, div), H.i64_of_i32(0))))), w0 => sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                                H.if_lazy(&1, Maybe<&1, O.Found>, (Cmp.is_eq(H.i64_cmp((H.i64_sub(H.i64_div(t, div), s)), H.i64_of_i32(0)))), w0 => Some{O.Found{O.Found.ar(mint_ar(ar)), base}}, w0 => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like((mint_ar(ar)), x, base, O.CInt{H.i64_mul((H.i64_sub(H.i64_div(t, div), s)), div)})), w0 =>
                                                                                                +c = w0
                                                                                                Some{mint_bin(c, O.OpsSUB{}, base, O.Found.i(c))}, None{}))), w0 => None{})), w0 => None{})

def qb.go(+x: F.Folded, +q: U32, +base: U32, +div: H.I64) -> Maybe<&1, O.Found>:
  +ar = F.Folded.ar(x)
  +q0 = pc_n(ar, q, O.OpsADD{})
  H.when_some(&1, &1, H.I64, Maybe<&1, O.Found>, (pc_cv(ar, q0, O.OpsDIV{})), w0 =>
      +qv = w0
      +num0 = pc_n(ar, base, O.OpsADD{})
      qb.mc(pc_cv(ar, num0, O.OpsDIV{}), ar, q0, base, div, (pc_v(ar, q, O.OpsADD{})), qv, num0, pc_v(ar, base, O.OpsADD{}), x), None{})

def sym_129.rest(ts: List<&2, U32>, +it: U32, +v: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match ts:
    case Nil{}: acc
    case +t <> r:
      sym_129.rest(r, it, v, Bool.pick(List<&2, U32>, Bool.or(U32.is_eq(t, it), U32.is_eq(t, v)),
        acc, List.append(&2, U32, acc, [t])))

def sym_129.sum(ts: List<&2, U32>, +f: O.Found, +x: F.Folded, first: Maybe<&1, O.Found>) -> Maybe<&1, O.Found>:
  match ts:
    case Nil{}: first
    case t <> rest: sym_129.sum(rest, f, x, H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, first, w0 =>
                                                +a = w0
                                                Some{mint_bin(a, O.OpsADD{}, O.Found.i(a), t)}, None{}))

def sym_129.jqq(b: Maybe<&1, O.Found>, +q: U32, v: U32, terms: List<&2, U32>, it: U32, +div: H.I64, +mul: H.I64, +base: U32, +x: F.Folded) -> Maybe<&1, O.Found>:
  match b:
    case Some{+f}: H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (Some{f}), w1 =>
                       +f = w1
                       H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like(f, x, base, O.CInt{mul})), w0 =>
                       +c = w0
                       +p = mint_bin(c, O.OpsMUL{}, O.Found.i(f), O.Found.i(c))
                       sym_129.sum((sym_129.rest(terms, it, v, Nil{})), p, x, Some{p}), None{}), None{})
    case None{}  : H.when_some(&1, &1, H.I64, Maybe<&1, O.Found>, (pc_cv(F.Folded.ar(x), (q), O.OpsMOD{})), w3 =>
                       +d0 = w3
                       H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.not(H.i64_is_neg(d0))), w0 => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (qb.go(x, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(x), q)), U32.to_nat(0)), 0), base, div)), w2 =>
                       +f = w2
                       H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (Some{f}), w1 =>
                       +z = w1
                       H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like(z, x, O.Found.i(f), O.CInt{H.i64_mul(div, d0)})), w0 =>
                       +c = w0
                       +r = mint_bin(c, O.OpsMOD{}, O.Found.i(f), O.Found.i(c))
                       H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (Some{r}), w1 =>
                           +f = w1
                           H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like(f, x, (O.Found.i(r)), O.CInt{mul})), w0 =>
                           +c = w0
                           +p = mint_bin(c, O.OpsMUL{}, O.Found.i(f), O.Found.i(c))
                           sym_129.sum((sym_129.rest(terms, it, v, Nil{})), p, x, Some{p}), None{}), None{}), None{}), None{}), None{}), w0 => None{}), None{})

def sym_129.keep(acc: Maybe<&1, O.Found>, m: Maybe<&1, O.Found>) -> Maybe<&1, O.Found>:
  match acc:
    case Some{+f}: Some{f}
    case None{}  : H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, m, w0 =>
                       +f = w0
                       Some{f}, None{})

def sym_129.jloop(vs: List<&2, U32>, +terms: List<&2, U32>, +it: U32, +div: H.I64, +mul: H.I64, +base: U32, +x: F.Folded, acc: Maybe<&1, O.Found>) -> Maybe<&1, O.Found>:
  match vs:
    case Nil{}: acc
    case +v <> rest:
      sym_129.jloop(rest, terms, it, div, mul, base, x,
        sym_129.keep(acc, sy_now(&1, Maybe<&1, O.Found>, w1 => 
                              +ar = F.Folded.ar(x)
                              H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(Bool.not(U32.is_eq(v, it)),
                              Cmp.is_eq(H.i64_cmp(pc_v(ar, v, O.OpsMUL{}), H.i64_mul(div, mul))))), w0 => sy_now(&1, Maybe<&1, O.Found>, w0 =>
                              +q = pc_n(F.Folded.ar(x), v, O.OpsMUL{})
                              sym_129.jqq(qb.go(x, q, base, div), q, v, terms, it, div, mul, base, x)), w0 => None{}))))

def sym_129.iloop(ts: List<&2, U32>, +terms: List<&2, U32>, +x: F.Folded, acc: Maybe<&1, O.Found>) -> Maybe<&1, O.Found>:
  match ts:
    case Nil{}: acc
    case +u <> rest:
      sym_129.iloop(rest, terms, x, sym_129.keep(acc, sy_now(&1, Maybe<&1, O.Found>, w1 => 
                                                          +ar = F.Folded.ar(x)
                                                          +mod = pc_n(ar, u, O.OpsMUL{})
                                                          H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, mod)), O.OpsMOD{}),
                                                          O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, mod)), U32.to_nat(1)), 0))), O.OpsCONST{}))), w0 =>
                                                          +ar = F.Folded.ar(x)
                                                          sym_129.jloop(terms, terms, u, cval(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, mod)), U32.to_nat(1)), 0)),
                                                          pc_v(ar, u, O.OpsMUL{}), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, mod)), U32.to_nat(0)), 0), x, None{}), w0 => None{}))))

def sy_is_float_const.go(m: Maybe<&2, O.Const>) -> Bool:
  match m:
    case Some{O.CFloat{f}}: True{}
    case _: False{}

# symbolic.py:178  (UPat.var("x") * 0,
# symbolic.py:181  (UPat((Ops.CAST, Ops.BITCAST), name="root"),
# symbolic.py:183  (UPat(Ops.BITCAST, name="root",
# symbolic.py:196  (UPat.var("x").cast(dtypes.bool), lambda x: x != 0)
def sym_189.put(+x: F.Folded, +u: U32, +f: O.Found) -> O.Found:
  +z = O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
  +eq = mint_bin(z, O.OpsCMPEQ{}, sy_src0(x, u), O.Found.i(z))
  mint_not(eq, O.Found.i(eq))

# symbolic.py:191  (UPat.var("x").alu(Ops.POW, UPat.cvar("c")), simplify_pow)
def p_const_neg.go(m: Maybe<&2, O.Const>) -> Bool:
  match m:
    case Some{O.CInt{i}}: H.i64_is_neg(i)
    case _: False{}

def p_const_neg(+x: F.Folded, +u: U32) -> Bool: p_const_neg.go(sy_val(x, u))

# symbolic.py:253  (-1 * (UPat.var("x") + UPat.cvar("c")), lambda x,c: (-x)+(-c))
# symbolic.py:292  ((UPat.var("x", dtype=dtypes.weakint)//UPat.cvar("d"))<UPat.cvar("c"),
def sym_292.put(m: Maybe<&1, O.Found>, neg: Bool, +d: U32) -> Maybe<&1, O.Found>:
  match m:
    case Some{+f}:
      match neg:
        case True{} : Some{mint_bin(f, O.OpsCMPLT{}, O.Found.i(f), d)}
        case False{}: Some{mint_bin(f, O.OpsCMPLT{}, d, O.Found.i(f))}
    case None{}: None{}

def sym_292.d(ma: Maybe<&2, O.Const>, +j: H.I64, +x: F.Folded, +u: U32) -> Maybe<&1, O.Found>:
  match ma:
    case Some{O.CInt{i}}:
                          +d = sy_src0(x, sy_src0(x, u))
                          sym_292.put(mint_const_like(mint_ar(sy_ar(x)), x, d, O.CInt{(H.i64_mul(i, j))}), (H.i64_is_neg(j)), d)
    case _: None{}

def sym_292.c(mb: Maybe<&2, O.Const>, +x: F.Folded, +u: U32) -> Maybe<&1, O.Found>:
  match mb:
    case Some{O.CInt{j}}: sym_292.d(sy_val(x, sy_src1(x, sy_src0(x, u))), j, x, u)
    case _: None{}

# symbolic.py:460  (UPat(Ops.STORE, src=(UPat(Ops.INDEX, name="index"),
# symbolic.py:471  (-1 * (UPat.var("x") + UPat.var("y")), lambda x,y: (-x)+(-y))
# symbolic.py:473  ((UPat.var("x", dtypes.weakint) + UPat.var("y")) * UPat.cvar("c"),
def sym_473.inner(+x: F.Folded, +u: U32) -> U32: Sw.b(p_const(x, u))

def sym_473.fb(b: F.Bnd, +dt: S.Dt, +cv: H.I64) -> Bool:
  match b:
    case F.BndInt{neg, mag}: fits(dt, H.i64_mul(H.i64_neg(neg, mag), cv))
    case _: Bool.not(dt_in(DTS_SINTS(), dt))

def sym_473.cv0(m: Maybe<&2, O.Const>) -> H.I64:
  match m:
    case Some{O.CInt{i}}: i
    case _: H.i64_of_i32(1)

# symbolic.py:467  (UPat.store(UPat(Ops.INDEX, name="index"), UPat.load(UPat(Ops.INDEX, name="index"))),
# symbolic.py:454  (UPat.store(UPat(Ops.INDEX, name="index"),
# symbolic.py:471  (UPat.store(UPat(Ops.INDEX, name="index"),
# symbolic.py:280  (UPat.maximum(UPat.var("x"), UPat.var("y")),
def sym_280.bt(+x: F.Folded) -> F.BTable: F.mm.sweep(F.Folded.ar(x), F.Folded.t(x))

def sym_280.ge(a: Maybe<&2, F.Bnd>, b: Maybe<&2, F.Bnd>) -> Bool:
  match a:
    case Some{+av}:
      match b:
        case Some{+bv}: Bool.not(F.bnd.lt(av, bv))
        case None{}: False{}
    case None{}: False{}

def sym_280.le(a: Maybe<&2, F.Bnd>, b: Maybe<&2, F.Bnd>) -> Bool:
  match a:
    case Some{+av}:
      match b:
        case Some{+bv}: Bool.not(F.bnd.lt(bv, av))
        case None{}: False{}
    case None{}: False{}

def bnd_const(b: F.Bnd) -> Maybe<&2, O.Const>:
  match b:
    case F.BndInt{neg, +mag}: Some{O.CInt{Bool.pick(H.I64, neg, H.i64_sub(H.i64_of_i32(0), mag), mag)}}
    case F.BndFlt{v}: Some{O.CFloat{v}}
    case F.Bnd{i}: None{}

# symbolic.py:287  (UPat({Ops.CMPLT, Ops.CMPEQ, Ops.DIV, Ops.MOD, Ops.PARAM, Ops.SPECIAL},
def op_274(op: O.Op) -> Bool:
  match op:
    case O.OpsCMPLT{}   : True{}
    case O.OpsCMPEQ{}   : True{}
    case O.OpsDIV{}: True{}
    case O.OpsMOD{}: True{}
    case O.OpsPARAM{}   : True{}
    case O.OpsSPECIAL{} : True{}
    case _              : False{}

# symbolic.py:276  (UPat(Ops.RANGE, src=(UPat.cvar().or_casted(),), name="x"),
# divandmod.py:101 -- `(x//c + a)//d -> (x + a*c)//(c*d)` for `c>0, d>0`.
def dm_101.i(+x: F.Folded, +u: U32) -> U32: sy_src0(x, u)

def dm_101.v(+x: F.Folded, +u: U32) -> U32: Sw.b(p_const(x, dm_101.i(x, u)))

# divandmod.py:103 -- `(x+c)//d -> (x + c%d)//d + c//d` and `(x+c)%d -> (x + c%d)%d`, for any
def dm_103.n(+x: F.Folded, +u: U32) -> U32: Sw.b(p_const(x, sy_src0(x, u)))

# A LINEAR `Maybe` IS A `Type` AND NOT A `Data`, so it cannot be bound with `+` and read
def dm_103.dv(m: Maybe<&2, O.Const>, +c: H.I64, +x: F.Folded, +u: U32) -> Maybe<&1, O.Found>:
  match m:
    case Some{O.CInt{+j}}:
      H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(Bool.not(Cmp.is_eq(H.i64_cmp(j, H.i64_of_i32(0)))),
                          Bool.not(Cmp.is_eq(H.i64_cmp(H.i64_mod(c, j), c))))), w0 => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like(mint_ar(sy_ar(x)), x, dm_103.n(x, u), O.CInt{H.i64_mod(c, j)})), w1 =>
                                                                                          +r = w1
                                                                                          H.if_lazy(&1, Maybe<&1, O.Found>, (sy_is_op(x, u, O.OpsMOD{})), w0 => Some{mint_bin((mint_bin(r, O.OpsADD{}, dm_103.n(x, u), O.Found.i(r))), O.OpsMOD{}, O.Found.i(mint_bin(r, O.OpsADD{}, dm_103.n(x, u), O.Found.i(r))), sy_src1(x, u))}, w0 => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like((mint_bin(r, O.OpsADD{}, dm_103.n(x, u), O.Found.i(r))), (x), dm_103.n((x), (u)), O.CInt{H.i64_div((c), (j))})), w0 =>
                                                                                          +k = w0
                                                                                          +d = mint_bin(k, O.OpsDIV{}, O.Found.i(mint_bin(r, O.OpsADD{}, dm_103.n(x, u), O.Found.i(r))), sy_src1(x, u))
                                                                                          Some{mint_bin(d, O.OpsADD{}, O.Found.i(d), O.Found.i(k))}, None{})), None{}), w0 => None{})
    case _: None{}

def dm_103.cv(m: Maybe<&2, O.Const>, +x: F.Folded, +u: U32) -> Maybe<&1, O.Found>:
  match m:
    case Some{O.CInt{c}}: dm_103.dv(sy_val(x, sy_src1(x, u)), c, x, u)
    case _: None{}

# symbolic.py:458  (UPat(Ops.STORE, src=(UPat(), invalid_pat), name="x"),
# symbolic.py:318  an AFTER waits only on the EFFECT ops; any other dependency is replaced by
def fence_op(op: O.Op) -> Bool:
  match op:
    case O.OpsRANGE{}   : True{}
    case O.OpsSTORE{}   : True{}
    case O.OpsCALL{}    : True{}
    case O.OpsBARRIER{} : True{}
    case O.OpsEND{}     : True{}
    case O.OpsBACKEDGE{}: True{}
    case O.OpsLINEAR{}  : True{}
    case O.OpsSTAGE{}   : True{}
    case _              : False{}

def sym_318.push(ps: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case p <> t: sym_318.push(t, List.append(&2, U32, acc, [p]))

def sym_318.gather(ys: List<&2, U32>, +x: F.Folded, +acc: List<&2, U32>) -> List<&2, U32>:
  match ys:
    case Nil{}: acc
    case +y <> t: sym_318.gather(t, x, sym_318.push(Bool.pick(List<&2, U32>, fence_op(sy_op(x, y)), [y], O.Node.src(O.Arena.node(sy_ar(x), y))), acc))

# symbolic.py:322  (UPat((Ops.AFTER, Ops.END), src=(UPat.var("s"),)), lambda s: s)
# ---- `symbolic.py:302`, `canonicalize_simplex` ----------------------------------
def sym_302.irr(op: O.Op) -> Bool:
  match op:
    case O.OpsCONST{}  : True{}
    case O.OpsGETADDR{}: True{}
    case O.OpsPARAM{}  : True{}
    case O.OpsRANGE{}  : True{}
    case O.OpsSPECIAL{}: True{}
    case _             : False{}

def sym_302.posmul(+x: F.Folded, +u: U32) -> Bool:
  +ar = F.Folded.ar(x)
  Bool.and(Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsMUL{}),
                    O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), O.OpsCONST{})),
           Bool.not(H.i64_is_neg(cval(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))))

def sym_302.vals(ts: List<&2, U32>, +x: F.Folded, +bt: F.BTable, acc: Maybe<&2, List<&2, U32>>) -> Maybe<&2, List<&2, U32>>:
  match ts:
    case Nil{}: acc
    case +u <> rest:
      sym_302.vals(rest, x, bt, H.if_lazy(&2, Maybe<&2, List<&2, U32>>, (sy_now(&2, Bool, w1 => 
                                                                             +v = Bool.pick(U32, sym_302.posmul(x, u), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(x), u)), U32.to_nat(0)), 0), u)
                                                                             Bool.and(sym_302.irr(O.Node.op(O.Arena.node(F.Folded.ar(x), v))),
                                                                             H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, v)))), w0 =>
                                                                             +b = w0
                                                                             Bool.not(F.bnd.lt(b, F.bnd_zero())), False{})))), w0 => H.when_some(&2, &2, List<&2, U32>, Maybe<&2, List<&2, U32>>, acc, w0 =>
                                                                                                                                         +l = w0
                                                                                                                                         Some{List.append(&2, U32, l, [(Bool.pick(U32, sym_302.posmul(x, u), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(x), u)), U32.to_nat(0)), 0), u))])}, Some{[(Bool.pick(U32, sym_302.posmul(x, u), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(x), u)), U32.to_nat(0)), 0), u))]}), w0 => None{}))

def sym_302.chg(ts: List<&2, U32>, +x: F.Folded, acc: Bool) -> Bool:
  match ts:
    case Nil{}: acc
    case +u <> rest: sym_302.chg(rest, x, Bool.or(acc, sym_302.posmul(x, u)))

def sym_302.adds(ts: List<&2, U32>, +f: O.Found, acc: Maybe<&1, O.Found>) -> Maybe<&1, O.Found>:
  match ts:
    case Nil{}: acc
    case +t <> rest: sym_302.adds(rest, f, H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, acc, w0 =>
                                              +a = w0
                                              Some{mint_bin(a, O.OpsADD{}, O.Found.i(a), t)}, Some{O.Found{O.Found.ar(f), t}}))

def mint_cst_dt(+f: O.Found, +dt: S.Dt, +v: O.Const) -> Maybe<&1, O.Found>:
  Some{mint_cst(sy_needs_cast(dt, v), O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{v}, O.TNone{}), dt)}

# ---- `weak.py:89`, `pm_uncast_const` -------------------------------------------
def p_uncastable(+x: F.Folded, +s: U32) -> Bool:
  +ar = F.Folded.ar(x)
  Bool.and(Bool.and(sy_is_op(x, s, O.OpsCAST{}), sy_nsrc_is(x, s, 1)),
    Bool.and(Bool.not(dt_weak_of(sy_dt1(x, s))),
      Bool.and(sy_is_op(x, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(0)), 0), O.OpsCONST{}),
               dt_weak_of(sy_dt1(x, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(0)), 0))))))

def uc.srcs(ss: List<&2, U32>, +ar: O.Arena, +x: F.Folded, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}: acc
    case +s <> rest: uc.srcs(rest, ar, x, H.if_lazy(&2, List<&2, U32>, (p_uncastable(x, s)), w0 => List.append(&2, U32, acc, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(0)), 0)]), w0 => List.append(&2, U32, acc, [s])))

def uc.any(ss: List<&2, U32>, +x: F.Folded, acc: Bool) -> Bool:
  match ss:
    case Nil{}: acc
    case +s <> rest: uc.any(rest, x, Bool.or(acc, p_uncastable(x, s)))

def dt_list(ss: List<&2, U32>, +x: F.Folded, +acc: List<&2, S.Dt>) -> List<&2, S.Dt>:
  match ss:
    case Nil{}: acc
    case +s <> rest: dt_list(rest, x, List.append(&2, S.Dt, acc, [sy_dt1(x, s)]))

def uncast.go(diff: Bool, ok: Bool, +new: List<&2, U32>, +old: List<&2, U32>, +x: F.Folded, +u: U32) -> Maybe<&1, O.Found>:
  match diff:
    case True{} :
                  match ok:
                    case True{} : H.if_lazy(&1, Maybe<&1, O.Found>, (W.Dts.some(W.derived_dtypes(x, u, new))), w1 =>
                                      H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(O.eq_dt(W.Dts.meet(W.derived_dtypes(x, u, new)), F.least_upper_dtypes(dt_list(old, x, Nil{}))),
                                      O.eq_dt(W.Dts.result(W.derived_dtypes(x, u, new)), sy_dt1(x, u)))), w0 => Some{mint_replace(mint_ar(F.Folded.ar(x)), x, u, new)}, w0 => None{}), w1 => None{})
                    case False{}: None{}
    case False{}: None{}

# ---- `movement.py:5-29`, `mop_cleanup` -- NINE RULES AND ONE TABLE ------------------
# ---- `symbolic.py:469`, `reduce_mul_chain` ----------------------------------------
def rm469.has(us: List<&2, U32>, +k: U32) -> Bool:
  match us:
    case Nil{}: False{}
    case h <> t: Bool.or(U32.is_eq(h, k), rm469.has(t, k))

def rm469.none_in(axes: List<&2, U32>, +ps: List<&2, U32>, acc: Bool) -> Bool:
  match axes:
    case Nil{}: acc
    case h <> t: rm469.none_in(t, ps, Bool.and(acc, Bool.not(rm469.has(ps, h))))

type Rm469 is Data:
  Rm469{ins: List<&2, U32>, outs: List<&2, U32>}

def Rm469.ins(p: Rm469) -> List<&2, U32>:
  match p:
    case Rm469{ins, outs}: ins

def Rm469.outs(p: Rm469) -> List<&2, U32>:
  match p:
    case Rm469{ins, outs}: outs

def rm469.put(out: Bool, t: U32, +acc: Rm469) -> Rm469:
  match out:
    case True{} : Rm469{Rm469.ins(acc), List.append(&2, U32, Rm469.outs(acc), [t])}
    case False{}: Rm469{List.append(&2, U32, Rm469.ins(acc), [t]), Rm469.outs(acc)}

def rm469.part(ts: List<&2, U32>, +rop: O.Op, +axes: List<&2, U32>, +x: F.Folded, +acc: Rm469) -> Rm469:
  match ts:
    case Nil{}: acc
    case +t <> rest: rm469.part(rest, rop, axes, x, rm469.put(sy_now(&2, Bool, w0 =>
                                                                  +ar = F.Folded.ar(x)
                                                                  Bool.and(Bool.not(rm469.has(axes, t)),
                                                                  Bool.and(rm469.none_in(axes, O.UOp.backward_slice(O.Arena.budget(ar), ar, t), True{}),
                                                                  Bool.or(Bool.not(O.eq_op(rop, O.OpsMAX{})), H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(sym_280.bt(x), t)))), w0 =>
                                                                                                                  +b = w0
                                                                                                                  Bool.not(F.bnd.lt(b, F.bnd_zero())), False{}))))), t, acc))

def rm469.empty(xs: List<&2, U32>) -> Bool:
  match xs:
    case Nil{}: True{}
    case _: False{}

def rm469.prod(xs: List<&2, U32>, +f: O.Found, acc: U32) -> O.Found:
  match xs:
    case Nil{}: f
    case +h <> t:
      +f2 = mint_bin(f, O.OpsMUL{}, acc, h)
      rm469.prod(t, f2, O.Found.i(f2))

def rm469.first(+x: F.Folded, +u: U32, +ins: List<&2, U32>, +f: O.Found) -> Maybe<&1, O.Found>:
  match ins:
    case Nil{}: mint_cst_dt(f, sy_dt1(x, sy_src0(x, u)), O.CInt{H.i64_of_i32(1)})
    case _   : Some{rm469.prod(ins, f, O.Found.i(f))}

def rm469.rop(a: O.Arg) -> O.Op:
  match a:
    case O.AReduce{rop, num_axes}: rop
    case _: O.OpsNOOP{}

# ---- `symbolic.py:171`, bool MUL is AND -------------------------------------------
def c_f1(m: Maybe<&2, O.Const>) -> Bool:
  match m:
    case Some{O.CFloat{f}}: F32.is_eq(f, 1.0)
    case _: False{}

# ---- `symbolic.py:465-467`, the three `x/(1+x)` rules -----------------------------
def mint_one_sub(+f: O.Found, d: U32) -> O.Found:
  +one = O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CFloat{1.0}}, O.TNone{})
  +neg = O.UOp.new(O.Found.ar(one), O.OpsCONST{}, Nil{}, O.APy{O.CFloat{F32.neg(1.0)}}, O.TNone{})
  +m = mint_bin(neg, O.OpsMUL{}, d, O.Found.i(neg))
  mint_bin(m, O.OpsADD{}, O.Found.i(one), O.Found.i(m))

# ---- `symbolic.py:309`, the long-to-int cast fold ---------------------------------
def dt_iw(+d: S.Dt) -> Bool: Bool.or(dt_in(DTS_INTS(), d), dt_intweak(d))

def mint_ccast.go(is_const: Bool, ar: O.Arena, u: U32, m: Maybe<&2, O.Const>, dt: S.Dt) -> Maybe<&1, O.Found>:
  match is_const:
    case True{} :
                  match m:
                    case Some{+v}: Some{O.UOp.cconst(ar, v, dt)}
                    case None{}  : None{}
    case False{}: Some{O.UOp.new(ar, O.OpsCAST{}, [u], O.ADt{dt}, O.TNone{})}

# ---- `symbolic.py:312`, "try to do math in int instead of long" -------------------
def dt_lw(+d: S.Dt) -> Bool: Bool.or(O.eq_dt(d, S.int64()), dt_intweak(d))

def sym_312.side(k: Bool, +f: O.Found, +ar: O.Arena, +s: U32) -> O.Found:
  match k:
    case True{} : O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CInt{cval(ar, s)}}, O.TNone{})
    case False{}: O.UOp.new(O.Found.ar(f), O.OpsCAST{}, [s], O.ADt{S.int32()}, O.TNone{})

# ---- `symbolic.py:299`, `lt_folding` ----------------------------------------------
def bnd_i64.go(neg: Bool, +mag: H.I64) -> H.I64:
  match neg:
    case True{} : H.i64_neg(True{}, mag)
    case False{}: mag

def bnd_i64(b: F.Bnd) -> H.I64:
  match b:
    case F.BndInt{neg, mag}: bnd_i64.go(neg, mag)
    case F.Bnd{inf}: H.i64_zero()
    case F.BndFlt{v}: H.i64_zero()

def vmin_i64(+ar: O.Arena, +bt: F.BTable, t: U32) -> H.I64:
  bnd_i64(Maybe.default(&2, F.Bnd, Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, t))), F.bnd_zero()))

def vmax_i64(+ar: O.Arena, +bt: F.BTable, t: U32) -> H.I64:
  bnd_i64(Maybe.default(&2, F.Bnd, Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, t))), F.bnd_zero()))

def ceil_i64.go(neg: Bool, +a: H.I64, +d: H.I64) -> H.I64:
  match neg:
    case True{} : H.i64_neg(True{}, H.i64_div(H.i64_neg(True{}, a), d))
    case False{}: H.i64_div(H.i64_add(a, H.i64_sub(d, H.i64_one())), d)

def ceil_i64(+a: H.I64, +d: H.I64) -> H.I64: ceil_i64.go(H.i64_is_neg(a), a, d)

type Lt is Data:
  Lt{g: H.I64, lo: H.I64, hi: H.I64, ok: Bool, ps: List<&2, U32>, ns: List<&2, U32>}

def Lt.g(l: Lt) -> H.I64:
  match l:
    case Lt{g, lo, hi, ok, ps, ns}: g

def Lt.lo(l: Lt) -> H.I64:
  match l:
    case Lt{g, lo, hi, ok, ps, ns}: lo

def Lt.hi(l: Lt) -> H.I64:
  match l:
    case Lt{g, lo, hi, ok, ps, ns}: hi

def Lt.ok(l: Lt) -> Bool:
  match l:
    case Lt{g, lo, hi, ok, ps, ns}: ok

def Lt.ps(l: Lt) -> List<&2, U32>:
  match l:
    case Lt{g, lo, hi, ok, ps, ns}: ps

def Lt.ns(l: Lt) -> List<&2, U32>:
  match l:
    case Lt{g, lo, hi, ok, ps, ns}: ns

def lt299.bound(+l: Lt, lo: H.I64, hi: H.I64, ok: Bool) -> Lt:
  Lt{Lt.g(l), H.i64_add(Lt.lo(l), lo), H.i64_add(Lt.hi(l), hi),
     Bool.and(Lt.ok(l), ok), Lt.ps(l), Lt.ns(l)}

def lt299.step(plain: Bool, f: H.I64, +t: U32, +u: U32, lo: H.I64, hi: H.I64, ok: Bool, +l: Lt) -> Lt:
  match plain:
    case True{} : lt299.bound(Lt{Lt.g((l)), Lt.lo((l)), Lt.hi((l)), Lt.ok((l)), List.append(&2, U32, Lt.ps((l)), [(u)]), Lt.ns((l))}, lo, hi, ok)
    case False{}: Lt{H.gcd(Lt.g((l)), (f)), Lt.lo((l)), Lt.hi((l)), Lt.ok((l)), Lt.ps((l)), List.append(&2, U32, Lt.ns((l)), [(t)])}

def lt299.scan(ts: List<&2, U32>, +ar: O.Arena, +bt: F.BTable, +l: Lt) -> Lt:
  match ts:
    case Nil{}: l
    case +t <> rest:
      +f = pc_v(ar, t, O.OpsMUL{})
      +u = pc_n(ar, t, O.OpsMUL{})
      lt299.scan(rest, ar, bt,
        lt299.step(Cmp.is_eq(H.i64_cmp((f), H.i64_of_i32(1))), f, t, u, vmin_i64(ar, bt, u), vmax_i64(ar, bt, u),
          Bool.and(H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, u)))), w0 =>
                       +b = w0
                       True{}, False{}), H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, u)))), w0 =>
                                                                                                     +b = w0
                                                                                                     True{}, False{})), l))

def lt299.mul(+d: H.I64, +t: U32, +ar: O.Arena) -> O.Found:
  +k = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_div(pc_v(ar, t, O.OpsMUL{}), d)}}, O.TNone{})
  O.UOp.new(O.Found.ar(k), O.OpsMUL{}, [pc_n(ar, t, O.OpsMUL{}), O.Found.i(k)], O.ANone{}, O.TNone{})

type Bu is Data:
  Bu{us: List<&2, U32>, f: O.Found}

def Bu.us(b: Bu) -> List<&2, U32>:
  match b:
    case Bu{us, f}: us

def Bu.f(b: Bu) -> O.Found:
  match b:
    case Bu{us, f}: f

def lt299.bu(ts: List<&2, U32>, +d: H.I64, +ar: O.Arena, +b: Bu) -> Bu:
  match ts:
    case Nil{}: b
    case t <> rest:
      +m = lt299.mul(d, t, O.Found.ar(Bu.f(b)))
      lt299.bu(rest, d, ar, Bu{List.append(&2, U32, Bu.us(b), [O.Found.i(m)]), m})

type Ad is Data:
  Ad{has: Bool, i: U32, f: O.Found}

def Ad.has(a: Ad) -> Bool:
  match a:
    case Ad{has, i, f}: has

def Ad.i(a: Ad) -> U32:
  match a:
    case Ad{has, i, f}: i

def Ad.f(a: Ad) -> O.Found:
  match a:
    case Ad{has, i, f}: f

def lt299.ad.one(has: Bool, +j: U32, +a: Ad) -> Ad:
  match has:
    case True{} :
                  +m = O.UOp.new(O.Found.ar(Ad.f(a)), O.OpsADD{}, [Ad.i(a), j], O.ANone{}, O.TNone{})
                  Ad{True{}, O.Found.i(m), m}
    case False{}: Ad{True{}, j, Ad.f(a)}

def lt299.adds(us: List<&2, U32>, +a: Ad) -> Ad:
  match us:
    case Nil{}: a
    case j <> rest: lt299.adds(rest, lt299.ad.one(Ad.has(a), j, a))

# ---- `symbolic.py:200`, a positive const to the power of x -------------------------
def sym_193.pos(c: O.Const) -> Bool:
  match c:
    case O.CInt{i}: Cmp.is_gt(H.i64_cmp(i, H.i64_of_i32(0)))
    case O.CFloat{f}: F32.is_gt(f, 0.0)
    case _: False{}

def sym_193.lg(c: O.Const) -> F32:
  match c:
    case O.CInt{i}: F32.log2(U32.to_f32(H.lo32(i)))
    case O.CFloat{f}: F32.log2(f)
    case _: 0.0

# ---- `transcendental.py:267`, `xpow_int` -------------------------------------------
def xi.udt.sleep(uns: Bool, +dt: S.Dt, bits: U32) -> Maybe<&2, S.Dt>:
  match uns:
    case True{} : Some{dt}
    case False{}:
                  match bits:
                    case 8: Some{S.uint8()}
                    case 16: Some{S.uint16()}
                    case 32: Some{S.uint32()}
                    case 64: Some{S.uint64()}
                    case _: None{}

def xi.masked(+f: O.Found, v: U32, bits: U32) -> O.Found:
  +k = O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_sub(H.i64_shl(H.i64_of_i32(1), U32.to_nat((bits))), H.i64_of_i32(1))}}, O.TNone{})
  mint_bin(k, O.OpsAND{}, v, O.Found.i(k))

def xi.cond(+f: O.Found, ex: U32, i: U32) -> O.Found:
  +ci = O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(i)}}, O.TNone{})
  +sh = mint_bin(ci, O.OpsSHR{}, ex, O.Found.i(ci))
  +o1 = O.UOp.new(O.Found.ar(sh), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +an = mint_bin(o1, O.OpsAND{}, O.Found.i(sh), O.Found.i(o1))
  +z = O.UOp.new(O.Found.ar(an), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
  mint_ne(z, O.Found.i(an), O.Found.i(z))

def xi.bitlen.n(n: Nat, +v: H.I64, +acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+p: Bool.pick(U32, H.i64_is_zero(v), acc, xi.bitlen.n(p, H.i64_shr(v, 1n), U32.add(acc, 1)))

type Xs is Data:
  Xs{f: O.Found, ret: U32, sq: U32}

def Xs.f(s: Xs) -> O.Found:
  match s:
    case Xs{f, ret, sq}: f

def Xs.ret(s: Xs) -> U32:
  match s:
    case Xs{f, ret, sq}: ret

def Xs.sq(s: Xs) -> U32:
  match s:
    case Xs{f, ret, sq}: sq

def xi.step(i: U32, +s: Xs, +ex: U32, +bits: U32) -> Xs:
  +c = xi.cond(Xs.f(s), ex, i)
  +mu = mint_bin(c, O.OpsMUL{}, Xs.ret(s), Xs.sq(s))
  +an = xi.masked(mu, O.Found.i(mu), bits)
  +wh = mint_where(an, O.Found.i(c), O.Found.i(an), Xs.ret(s))
  Xs{wh, O.Found.i(wh), Xs.sq(s)}

def xi.squp(more: Bool, +s: Xs, +bits: U32) -> Xs:
  match more:
    case True{} :
                  +mu = mint_bin(Xs.f(s), O.OpsMUL{}, Xs.sq(s), Xs.sq(s))
                  +an = xi.masked(mu, O.Found.i(mu), bits)
                  Xs{an, Xs.ret(s), O.Found.i(an)}
    case False{}: s

def xi.loop(n: Nat, +i: U32, +s: Xs, +ex: U32, +bits: U32, +nb: U32) -> Xs:
  match n:
    case 0n: s
    case 1n+p:
      +s1 = xi.step(i, s, ex, bits)
      +s2 = xi.squp(U32.is_le(U32.add(i, U32.from_nat(1n)), U32.sub(nb, U32.from_nat(1n))), s1, bits)
      xi.loop(p, U32.add(i, U32.from_nat(1n)), s2, ex, bits, nb)

def xi.lo(ofl: Bool, +x: F.Folded, +u: U32) -> H.I64:
  match ofl:
    case True{} : bnd_i64(F.ovf.min_b(Maybe.default(&1, Bool, S.Cls.sgn(S.Dt.cls(sy_dt1(x, sy_src1(x, u)))), False{}),
                                 S.Dt.bits(sy_dt1(x, sy_src1(x, u)))))
    case False{}: vmin_i64(F.Folded.ar(x), sym_280.bt(x), sy_src1(x, u))

def xi.hi(ofl: Bool, +x: F.Folded, +u: U32) -> H.I64:
  match ofl:
    case True{} : bnd_i64(F.ovf.max_b(Maybe.default(&1, Bool, S.Cls.sgn(S.Dt.cls(sy_dt1(x, sy_src1(x, u)))), False{}),
                                 S.Dt.bits(sy_dt1(x, sy_src1(x, u)))))
    case False{}: vmax_i64(F.Folded.ar(x), sym_280.bt(x), sy_src1(x, u))

def xi.eq2(+f: O.Found, x: U32, v: H.I64) -> O.Found:
  +c = O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CInt{v}}, O.TNone{})
  mint_bin(c, O.OpsCMPEQ{}, x, O.Found.i(c))

def xi.one_like(+f: O.Found, dt: S.Dt) -> O.Found:
  +c = O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  O.UOp.new(O.Found.ar(c), O.OpsCAST{}, [O.Found.i(c)], O.ADt{dt}, O.TNone{})

# ---- `symbolic.py:451`, the pow rule ----------------------------------------------
# `t.substitute({key: val})`, which is what `symbolic.py:235` needs, reached WITHOUT Bend's `Map`:
type Ky is Data:
  Ky{k: U32, n: U32}

def Ky.k(x: Ky) -> U32:
  match x:
    case Ky{k, n}: k

def Ky.n(x: Ky) -> U32:
  match x:
    case Ky{k, n}: n

type S1 is Data:
  S1{t: List<&2, Ky>, f: O.Found}

def S1.t(x: S1) -> List<&2, Ky>:
  match x:
    case S1{t, f}: t

def S1.f(x: S1) -> O.Found:
  match x:
    case S1{t, f}: f

type S1s is Data:
  S1s{l: List<&2, U32>, ch: Bool}

def S1s.l(x: S1s) -> List<&2, U32>:
  match x:
    case S1s{l, ch}: l

def S1s.ch(x: S1s) -> Bool:
  match x:
    case S1s{l, ch}: ch

def s1.get(tbl: List<&2, Ky>, +k: U32) -> U32:
  match tbl:
    case Nil{}: k
    case +h <> t: Bool.pick(U32, U32.is_eq(Ky.k(h), k), Ky.n(h), s1.get(t, k))

def s1.ss(ss: List<&2, U32>, +tbl: List<&2, Ky>, +acc: S1s) -> S1s:
  match ss:
    case Nil{}: acc
    case +s <> t: s1.ss(t, tbl, S1s{List.append(&2, U32, S1s.l(acc), [(s1.get(tbl, s))]), Bool.or(S1s.ch(acc), Bool.not(U32.is_eq((s1.get(tbl, s)), s)))})

def s1.put.t(tbl: List<&2, Ky>, +i: U32, +n: U32, +f: O.Found) -> S1:
  S1{List.append(&2, Ky, tbl, [Ky{i, n}]), f}

def s1.one.ch(ch: Bool, +i: U32, +s: S1s, +st: S1) -> S1:
  match ch:
    case False{}: s1.put.t(S1.t(st), i, i, S1.f(st))
    case True{} :
                  +ar = O.Found.ar(S1.f(st))
                  +m = O.UOp.new(ar, O.Node.op(O.Arena.node(ar, i)), S1s.l(s), O.Node.arg(O.Arena.node(ar, i)), O.Node.tag(O.Arena.node(ar, i)))
                  s1.put.t(S1.t(st), i, O.Found.i(m), m)

def s1.one.eq(eq: Bool, +i: U32, +val: U32, +s: S1s, +st: S1) -> S1:
  match eq:
    case True{} : s1.put.t(S1.t(st), i, val, S1.f(st))
    case False{}: s1.one.ch(S1s.ch(s), i, s, st)

def s1.fold(ts: List<&2, U32>, +st: S1, +key: U32, +val: U32) -> S1:
  match ts:
    case Nil{}: st
    case +i <> rest:
      +s = s1.ss(O.Node.src(O.Arena.node(O.Found.ar(S1.f(st)), i)), S1.t(st), S1s{Nil{}, False{}})
      s1.fold(rest, s1.one.eq(U32.is_eq(i, key), i, val, s, st), key, val)

def s1.sub(+ar: O.Arena, +sink: U32, +key: U32, +val: U32) -> O.Found:
  +st = s1.fold(O.toposort(O.Arena.budget(ar), ar, O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{sink, False{}}]), False{}}), S1{Nil{}, mint_ar(ar)}, key, val)
  +n = s1.get(S1.t(st), sink)
  O.Found{O.Found.ar(S1.f(st)), n}

def s1.find(tbl: List<&2, Ky>, +k: U32) -> Maybe<&2, U32>:
  match tbl:
    case Nil{}: None{}
    case +h <> t: Bool.pick(Maybe<&2, U32>, U32.is_eq(Ky.k(h), k), Some{Ky.n(h)}, s1.find(t, k))

def s1.multi.one(found: Maybe<&2, U32>, +i: U32, +s: S1s, +st: S1) -> S1:
  match found:
    case Some{+n}: s1.one.eq(True{}, i, n, s, st)
    case None{}: s1.one.eq(False{}, i, i, s, st)

def s1.multi.fold(ts: List<&2, U32>, +st: S1, +tbl: List<&2, Ky>) -> S1:
  match ts:
    case Nil{}: st
    case +i <> rest:
      +s = s1.ss(O.Node.src(O.Arena.node(O.Found.ar(S1.f(st)), i)), S1.t(st), S1s{Nil{}, False{}})
      s1.multi.fold(rest, s1.multi.one(s1.find(tbl, i), i, s, st), tbl)

# ---- `symbolic.py:259`, `fold_where_closure` ---------------------------------------
def sym_259.ix(bs: List<&2, U32>, +ar: O.Arena, acc: Bool) -> Bool:
  match bs:
    case Nil{}: acc
    case h <> t: sym_259.ix(t, ar, Bool.or(acc, O.eq_op(O.Node.op(O.Arena.node(ar, h)), O.OpsINDEX{})))

# symbolic.py:308  (UPat.var('x').cast(name="a").cast(name="b"),
# symbolic.py:316  ((UPat.var("x", dtypes.weakint) + UPat.cvar("c")).cast(dtypes.sints, name="cast"),
# symbolic.py:300  (UPat.var("x", dtypes.weakint)*-1 < UPat.var("y")*-1, lambda x,y: y<x)
def p_mul_neg1.v(+x: F.Folded, +s: U32) -> U32: Sw.b(p_const(x, s))

# symbolic.py:316  (UPat.var("x", dtypes.sints+(dtypes.weakint,))*-1 < UPat.cvar("c"),
def sym_316c.iv(m: Maybe<&2, O.Const>) -> Maybe<&1, H.I64>:
  match m:
    case Some{O.CInt{i}}: Some{i}
    case _: None{}

def sym_316c.mk(m: Maybe<&1, H.I64>, +x: F.Folded, +u: U32) -> Maybe<&1, O.Found>:
  match m:
    case Some{+val}:
      +v = p_mul_neg1.v(x, sy_src0(x, u))
      H.if_lazy(&1, Maybe<&1, O.Found>, (fits(sy_dt1(x, v), H.i64_neg(True{}, val))), w0 =>
          +f = mint_ar(sy_ar(x))
          +n1 = O.UOp.new(O.Found.ar(f), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_neg(True{}, H.i64_of_i32(1))}}, O.TNone{})
          +c = O.UOp.new(O.Found.ar(n1), O.OpsCONST{}, Nil{}, O.APy{O.CInt{val}}, O.TNone{})
          +m = mint_bin(c, O.OpsMUL{}, O.Found.i(c), O.Found.i(n1))
          Some{mint_bin(m, O.OpsCMPLT{}, O.Found.i(m), v)}, w0 => None{})
    case None{}: None{}

def p_range_of(+x: F.Folded, +r: U32, +e: U32) -> Bool:
  Bool.or(Bool.and(sy_is_op(x, r, O.OpsRANGE{}), sy_nsrc_ge(x, r, 1)),
    False{})

# symbolic.py:304  RANGE(end) % end is the RANGE itself: an index over its own upper bound.
# symbolic.py:305  RANGE(end) // end is 0, and the 0 is minted at the RANGE's dtype.
# symbolic.py:295  ((UPat.var("x") + UPat.cvar("c1")) + UPat.var("y"),
def sym_295.fitc(c: O.Const, +dt: S.Dt) -> Bool:
  match c:
    case O.CInt{i}: fits(dt, i)
    case _: Bool.not(dt_in(DTS_SINTS(), dt))

# symbolic.py:290  ((UPat.cvar("c0") + UPat.var("x", dtype=dtypes.sints+(dtypes.weakint,)))
def sym_290.cv(m: Maybe<&2, O.Const>) -> Maybe<&1, H.I64>:
  match m:
    case Some{O.CInt{i}}: Some{i}
    case _: None{}

def sym_290.sub(m: Maybe<&1, H.I64>, n: Maybe<&1, H.I64>) -> Maybe<&1, H.I64>:
  match m:
    case Some{+p}:
      match n:
        case Some{+q}: Some{H.i64_sub(p, q)}
        case None{}: None{}
    case None{}: None{}

def p_consteq(+x: F.Folded, +u: U32, +w: U32) -> Bool: H.when_some(&2, &2, O.Const, Bool, (sy_val(x, u)), a => H.when_some(&2, &2, O.Const, Bool, ((sy_val(x, w))), b => O.eq_const((a), b), False{}), False{})

# symbolic.py:278  ((UPat.cvar("a") < UPat.var("b")).where(UPat.var("b"), UPat.cvar("c")),
# symbolic.py:279  ((UPat.var("a") < UPat.cvar("b")).where(UPat.cvar("c"), UPat.var("a")),
# symbolic.py:287  ((UPat.var("x") // UPat.cvar("c1")) // UPat.cvar("c2"),
# THE REWRITER. `PatternMatcher.rewrite` -- ops.py:1603-1610:
# src is a SINGLE-op UPat (ops.py:1475-1478).
def OP_INVALID() -> List<&2, O.Op>: [O.OpsCONST{}]

# `symbolic.py:201` -- `(UPat.var().where(UPat.var("val"), UPat.var("val")), lambda val: val)`.
def sy_wself.of(is_where: Bool, differ: Bool, +v: U32) -> Maybe<&1, U32>:
  match is_where differ:
    case True{}  False{}: Some{v}
    case _       _      : None{}

# `fold_const_where` -- symbolic.py:113, THE BODY OF THE RULE AT :202.
# `symbolic.py:174` -- `((UPat.var("x") * UPat.var("x2")) / UPat.var("x2"), lambda x,x2: x)`.
def sym_table() -> O.PMEntrys:
  O.PMEntrys{[
    O.PMEntry{0, [O.OpsSTACK{}],                   OP_INVALID(),                    },   # 89
    O.PMEntry{1, OP_UNARY(),                       OP_INVALID(),                    },   # 90
    O.PMEntry{2, OP_UNARY(),                       [O.OpsWHERE{}],                  },   # 91
    O.PMEntry{3, [O.OpsADD{}, O.OpsAND{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsCMPEQ{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsFDIV{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsMAX{}, O.OpsMUL{}, O.OpsOR{}, O.OpsPOW{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsSUB{}, O.OpsTHREEFRY{}, O.OpsXOR{}],                     [O.OpsWHERE{}],                  },   # 94
    O.PMEntry{4, [O.OpsADD{}, O.OpsAND{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsCMPEQ{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsFDIV{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsMAX{}, O.OpsMUL{}, O.OpsOR{}, O.OpsPOW{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsSUB{}, O.OpsTHREEFRY{}, O.OpsXOR{}],                     [O.OpsWHERE{}],                  },   # 95
    O.PMEntry{5, OP_BINARY_NC(),                   OP_INVALID(),                    },   # 96
    O.PMEntry{6, [O.OpsREDUCE{}],                   Nil{},                           },   # 97
    O.PMEntry{7, [O.OpsWHERE{}],                   OP_INVALID(),                    },   # 99
    O.PMEntry{8, [O.OpsWHERE{}],                   [O.OpsWHERE{}],                    },   # 100
    O.PMEntry{9, [O.OpsWHERE{}],                   Nil{},                           },   # 102
    O.PMEntry{10, [O.OpsWHERE{}], Nil{}, },   # 104
    O.PMEntry{11, [O.OpsWHERE{}], [O.OpsWHERE{}], },   # 106
    O.PMEntry{12, [O.OpsSTORE{}],                   Nil{},                           },   # 108
    O.PMEntry{13, [O.OpsLOAD{}],                    Nil{},                           },   # 110
    O.PMEntry{14, OP_SELF(),                        Nil{},                           },   # 126
    O.PMEntry{15, OP_SHIFTS(),                      Nil{},                           },   # 127
    O.PMEntry{16, [O.OpsMUL{}],                     Nil{},                           },   # 128
    O.PMEntry{17, [O.OpsDIV{}],                Nil{},                           },   # 129
    O.PMEntry{18, [O.OpsDIV{}],                Nil{},                           },   # 130
    O.PMEntry{19, [O.OpsDIV{}],                Nil{},                           },   # 131
    O.PMEntry{20, [O.OpsXOR{}],                     Nil{},                           },   # 132
    O.PMEntry{21, [O.OpsMOD{}],                [O.OpsMOD{}],               },   # 133
    O.PMEntry{22, [O.OpsADD{}], Nil{}, },   # 135
    O.PMEntry{23, [O.OpsAND{}],                     Nil{},                           },   # 136
    O.PMEntry{24, [O.OpsOR{}],                      Nil{},                           },   # 137
    O.PMEntry{25, [O.OpsCMPEQ{}], Nil{}, },   # 138
    O.PMEntry{26, OP_IDEMPOTENT(),                  Nil{},                           },   # 139
    O.PMEntry{27, [O.OpsCMPEQ{}], Nil{}, },   # 140
    O.PMEntry{28, [O.OpsWHERE{}],                   Nil{},                           },   # 141
    O.PMEntry{29, [O.OpsWHERE{}],                   Nil{},                           },   # 142
    O.PMEntry{30, [O.OpsCMPEQ{}],                   [O.OpsCAST{}, O.OpsCONST{}],     },   # 144
    O.PMEntry{31, [O.OpsTRUNC{}],                   Nil{},                           },   # 146
    O.PMEntry{32, [O.OpsCMPLT{}],                   Nil{},                           },   # 148
    O.PMEntry{33, [O.OpsMOD{}],                Nil{},                           },   # 149
    O.PMEntry{34, [O.OpsXOR{}],                     Nil{},                           },   # 150
    O.PMEntry{35, [O.OpsAND{}],                     Nil{},                           },   # 151
    O.PMEntry{36, [O.OpsSHR{}],                     [O.OpsAND{}, O.OpsCONST{}],      },   # 153
    O.PMEntry{37, [O.OpsCMPEQ{}],                   Nil{},                           },   # 155
    O.PMEntry{38, [O.OpsCAST{}], Nil{}, },   # 159
    O.PMEntry{39, [O.OpsCAST{}], Nil{}, },   # 161
    O.PMEntry{40, [O.OpsADD{}, O.OpsAND{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsCMPEQ{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsEXP2{}, O.OpsFDIV{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsLOG2{}, O.OpsMAX{}, O.OpsMUL{}, O.OpsMULACC{}, O.OpsNEG{}, O.OpsOR{}, O.OpsPOW{}, O.OpsRECIP{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsSUB{}, O.OpsTRUNC{}, O.OpsWHERE{}, O.OpsXOR{}],                     Nil{},                           },   # 165
    O.PMEntry{41, [O.OpsADD{}, O.OpsAND{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsCMPEQ{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsEXP2{}, O.OpsFDIV{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsLOG2{}, O.OpsMAX{}, O.OpsMUL{}, O.OpsMULACC{}, O.OpsNEG{}, O.OpsOR{}, O.OpsPOW{}, O.OpsRECIP{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsSUB{}, O.OpsTRUNC{}, O.OpsWHERE{}, O.OpsXOR{}], Nil{}, },   # 166
    O.PMEntry{42, [O.OpsADD{}, O.OpsMUL{}, O.OpsTRUNCDIV{}, O.OpsMAX{}, O.OpsTRUNCMOD{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCMPEQ{}, O.OpsXOR{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsOR{}, O.OpsAND{}, O.OpsSUB{}, O.OpsFDIV{}, O.OpsPOW{}, O.OpsDIV{}, O.OpsMOD{}],                   Nil{},                           },   # 167
    O.PMEntry{43, [O.OpsMAX{}], Nil{}, },   # 171
    O.PMEntry{44, [O.OpsOR{}], Nil{}, },   # 171
    O.PMEntry{45, [O.OpsAND{}], Nil{}, },   # 171
    O.PMEntry{46, [O.OpsADD{}], Nil{}, },   # 171
    O.PMEntry{47, [O.OpsMUL{}], Nil{}, },   # 171
    O.PMEntry{48, [O.OpsXOR{}], Nil{}, },   # 171
    O.PMEntry{49, [O.OpsMUL{}], Nil{}, },   # 175
    O.PMEntry{50, [O.OpsADD{}],                     Nil{},                           },   # 176
    O.PMEntry{51, [O.OpsMAX{}],                     Nil{},                           },   # 177
    O.PMEntry{52, [O.OpsMUL{}],                     Nil{},                           },   # 179
    O.PMEntry{53, [O.OpsMUL{}],                     Nil{},                           },   # 181
    O.PMEntry{54, [O.OpsMUL{}],                     Nil{},                           },   # 185
    O.PMEntry{55, OP_CASTS(),                       Nil{},                           },   # 188
    O.PMEntry{56, [O.OpsBITCAST{}],                 Nil{},                           },   # 190
    O.PMEntry{57, [O.OpsCAST{}], Nil{}, },   # 193
    O.PMEntry{58, [O.OpsBITCAST{}], Nil{}, },   # 195
    O.PMEntry{59, [O.OpsCAST{}],                    Nil{},                           },   # 196
    O.PMEntry{60, [O.OpsPOW{}],                     Nil{},                           },   # 198
    O.PMEntry{61, [O.OpsPOW{}], Nil{}, },   # symbolic.py:200
    O.PMEntry{62, [O.OpsCAST{}],                    [O.OpsOR{}],                     },   # 203
    O.PMEntry{63, [O.OpsSHR{}],                     [O.OpsOR{}, O.OpsCONST{}],       },   # 204
    O.PMEntry{64, [O.OpsWHERE{}],                  Nil{},                           },   # 208
    O.PMEntry{65, [O.OpsWHERE{}],                  Nil{},                           },   # 209
    O.PMEntry{66, [O.OpsSHRINK{}], Nil{}, },   # movement.py:7
    O.PMEntry{67, [O.OpsRESHAPE{}], Nil{}, },   # movement.py:10
    O.PMEntry{68, [O.OpsRESHAPE{}], Nil{}, },   # movement.py:12
    O.PMEntry{69, [O.OpsPERMUTE{}], Nil{}, },   # movement.py:14
    O.PMEntry{70, [O.OpsSTACK{}], Nil{}, },   # movement.py:17
    O.PMEntry{71, [O.OpsINDEX{}], Nil{}, },   # movement.py:20
    O.PMEntry{72, [O.OpsINDEX{}], Nil{}, },   # movement.py:23
    O.PMEntry{73, [O.OpsINDEX{}], Nil{}, },   # movement.py:26
    O.PMEntry{74, [O.OpsADD{}, O.OpsAND{}, O.OpsCMPEQ{}, O.OpsCMPNE{}, O.OpsMAX{}, O.OpsMUL{}, O.OpsOR{}, O.OpsXOR{}], Nil{}, },   # 237
    O.PMEntry{75, [O.OpsOR{}], Nil{}, },   # 250
    O.PMEntry{76, [O.OpsADD{}], Nil{}, },   # 253
    O.PMEntry{77, [O.OpsADD{}], Nil{}, },   # 254
    O.PMEntry{78, [O.OpsADD{}], Nil{}, },   # 256
    O.PMEntry{79, [O.OpsADD{}], Nil{}, },   # 258
    O.PMEntry{80, [O.OpsADD{}], Nil{}, },   # 260
    O.PMEntry{81, [O.OpsADD{}], Nil{}, },   # 262
    O.PMEntry{82, [O.OpsADD{}], Nil{}, },   # 263
    O.PMEntry{83, [O.OpsMUL{}], Nil{}, },   # 265
    O.PMEntry{84, [O.OpsWHERE{}], Nil{}, },   # 267
    O.PMEntry{85, [O.OpsWHERE{}], Nil{}, },   # symbolic.py:270
    O.PMEntry{86, [O.OpsCMPEQ{}], Nil{}, },   # 271
    O.PMEntry{87, [O.OpsWHERE{}], Nil{}, },   # 273
    O.PMEntry{88, [O.OpsWHERE{}], Nil{}, },   # 275
    O.PMEntry{89, [O.OpsWHERE{}], Nil{}, },   # 277
    O.PMEntry{90, [O.OpsADD{}, O.OpsAND{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsCMPEQ{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsFDIV{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsMAX{}, O.OpsMUL{}, O.OpsOR{}, O.OpsPOW{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsSUB{}, O.OpsTHREEFRY{}, O.OpsXOR{}], Nil{}, },   # 279
    O.PMEntry{91, [O.OpsADD{}], Nil{}, },   # 282
    O.PMEntry{92, [O.OpsADD{}], Nil{}, },   # 285
    O.PMEntry{93, [O.OpsCMPLT{}, O.OpsCMPEQ{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsPARAM{}, O.OpsSPECIAL{}], Nil{}, },   # 287
    O.PMEntry{94, [O.OpsRANGE{}], Nil{}, },   # 289
    O.PMEntry{95, [O.OpsWHERE{}], Nil{}, },   # 291
    O.PMEntry{96, [O.OpsWHERE{}], Nil{}, },   # 293
    O.PMEntry{97, [O.OpsMAX{}], Nil{}, },   # 295
    O.PMEntry{98, [O.OpsDIV{}], Nil{}, },   # 299
    O.PMEntry{99, [O.OpsCMPLT{}], Nil{}, },   # 303
    O.PMEntry{100, [O.OpsCMPLT{}], Nil{}, },   # 306
    O.PMEntry{101, [O.OpsADD{}], Nil{}, },   # 309
    O.PMEntry{102, [O.OpsMUL{}], Nil{}, },   # 310
    O.PMEntry{103, [O.OpsCMPLT{}], Nil{}, },   # symbolic.py:314
    O.PMEntry{104, [O.OpsCMPLT{}], Nil{}, },   # 315
    O.PMEntry{105, [O.OpsCMPLT{}], Nil{}, },   # 316
    O.PMEntry{106, [O.OpsCMPEQ{}], Nil{}, },   # 318
    O.PMEntry{107, [O.OpsMOD{}], Nil{}, },   # 320
    O.PMEntry{108, [O.OpsDIV{}], Nil{}, },   # 321
    O.PMEntry{109, [O.OpsCAST{}], Nil{}, },   # 324
    O.PMEntry{110, [O.OpsCAST{}], Nil{}, },   # symbolic.py:325
    O.PMEntry{111, [O.OpsADD{}, O.OpsAND{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsCMPEQ{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsFDIV{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsMAX{}, O.OpsMUL{}, O.OpsOR{}, O.OpsPOW{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsSUB{}, O.OpsTHREEFRY{}, O.OpsXOR{}], Nil{}, },   # symbolic.py:327
    O.PMEntry{112, [O.OpsCAST{}], Nil{}, },   # 332
    O.PMEntry{113, [O.OpsAFTER{}], Nil{}, },   # 334
    O.PMEntry{114, [O.OpsAFTER{}, O.OpsEND{}], Nil{}, },   # 338
    O.PMEntry{115, [O.OpsDIV{}], Nil{}, },   # divandmod.py:96
    O.PMEntry{116, [O.OpsDIV{}, O.OpsMOD{}], Nil{}, },   # divandmod.py:98
    O.PMEntry{117, [O.OpsDIV{}, O.OpsMOD{}], Nil{}, },   # divandmod.py:103
    O.PMEntry{118, [O.OpsADD{}, O.OpsAND{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsCMPEQ{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsFDIV{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsMAX{}, O.OpsMULACC{}, O.OpsMUL{}, O.OpsOR{}, O.OpsPOW{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsSUB{}, O.OpsTHREEFRY{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsXOR{}, O.OpsWHERE{}], Nil{}, },   # weak.py:97
    O.PMEntry{119, [O.OpsPOW{}], Nil{}, },   # symbolic.py:465
    O.PMEntry{120, [O.OpsSTORE{}], Nil{}, },   # 467
    O.PMEntry{121, [O.OpsSTORE{}], Nil{}, },   # 468
    O.PMEntry{130, [O.OpsSTORE{}], Nil{}, },   # 471
    O.PMEntry{122, [O.OpsSTORE{}], Nil{}, },   # 474
    O.PMEntry{123, [O.OpsSTORE{}], Nil{}, },   # 476
    O.PMEntry{124, [O.OpsMUL{}], Nil{}, },   # symbolic.py:478
    O.PMEntry{125, [O.OpsMUL{}], Nil{}, },   # symbolic.py:479
    O.PMEntry{126, [O.OpsMUL{}], Nil{}, },   # symbolic.py:480
    O.PMEntry{127, [O.OpsREDUCE{}], Nil{}, },   # symbolic.py:482
    O.PMEntry{128, [O.OpsMUL{}], Nil{}, },   # 485
    O.PMEntry{129, [O.OpsSINK{}],                    Nil{},                           }]}   # 458

# `pm_remove_invalid` is a SEPARATE MATCHER in Python -- `codegen/__init__.py:367`
def rm_table() -> O.PMEntrys:
  O.PMEntrys{[
    O.PMEntry{0, [O.OpsWHERE{}], OP_INVALID()},                            # 115
    O.PMEntry{1, [O.OpsSTACK{}], Nil{}}]}                                 # 116

def nats.go(xs: List<&2, Nat>, n: Nat) -> Nat:
  match xs:
    case Nil{}: n
    case a <> t: nats.go(t, Nat.add(n, a))

def nats(xs: List<&2, Nat>) -> Nat: nats.go(xs, 0n)

def sym_dispatch(tag: U32, +x: F.Folded, +u: U32) -> Maybe<&1, U32>:
  match tag:
    case 1: sy_tri(Bool.and(Bool.and(sy_op_in(((x)), ((u)), OP_UNARY()), sy_nsrc_is(((x)), ((u)), 1)), p_invalid(((x)), sy_src0(((x)), ((u))))), Some{sy_src0((x), (u))})
    case 5:
            sy_tri(Bool.and(Bool.and(sy_op_in(x, u, OP_BINARY_NC()), sy_nsrc_is(x, u, 2)), Bool.or(p_invalid(x, sy_src0(x, u)), p_invalid(x, sy_src1(x, u)))),
              Some{Bool.pick(U32, p_invalid(x, sy_src0(x, u)), sy_src0(x, u), sy_src1(x, u))})
    case 7: sy_tri(sy_pat_is(((x)), ((u)), O.OpsWHERE{}, 3, p_invalid(((x)), sy_src0(((x)), ((u))))), Some{sy_src0((x), (u))})
    case 12: sy_tri((sy_pat_is(((x)), ((u)), O.OpsSTORE{}, 2, Bool.or(Bool.and(Bool.and(sy_is_op(x, (sy_src0(x, u)), O.OpsINDEX{}), sy_nsrc_ge(x, (sy_src0(x, u)), 2)), p_invalid(x, sy_src1(x, (sy_src0(x, u))))), Bool.and(Bool.and(sy_is_op(x, (sy_src0(x, u)), O.OpsCAST{}), sy_nsrc_is(x, (sy_src0(x, u)), 1)), Bool.and(Bool.and(sy_is_op(x, (sy_src0(x, (sy_src0(x, u)))), O.OpsINDEX{}), sy_nsrc_ge(x, (sy_src0(x, (sy_src0(x, u)))), 2)), p_invalid(x, sy_src1(x, (sy_src0(x, (sy_src0(x, u))))))))))), Some{O.Found.i(O.UOp.new((sy_ar(((x)))), O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{}))})
    case 13: sy_tri((sy_pat_ge(((x)), ((u)), O.OpsLOAD{}, 1, Bool.or(Bool.and(Bool.and(sy_is_op(x, (sy_src0(x, u)), O.OpsINDEX{}), sy_nsrc_ge(x, (sy_src0(x, u)), 2)), p_invalid(x, sy_src1(x, (sy_src0(x, u))))), Bool.and(Bool.and(sy_is_op(x, (sy_src0(x, u)), O.OpsCAST{}), sy_nsrc_is(x, (sy_src0(x, u)), 1)), Bool.and(Bool.and(sy_is_op(x, (sy_src0(x, (sy_src0(x, u)))), O.OpsINDEX{}), sy_nsrc_ge(x, (sy_src0(x, (sy_src0(x, u)))), 2)), p_invalid(x, sy_src1(x, (sy_src0(x, (sy_src0(x, u))))))))))), Bool.pick(Maybe<&1, U32>, ((U32.is_eq(sy_nsrc(((x)), ((u))), 1))), sy_const_like(((((x)))), ((((u)))), O.CInt{H.i64_of_i32(0)}), Some{sy_src1((((x))), (((u))))}))
    case 14: sy_tri(Bool.and(Bool.and(sy_op_in(((x)), ((u)), OP_SELF()), sy_nsrc_is(((x)), ((u)), 2)), Bool.or(p_is_const_0(((x)), sy_src0(((x)), ((u)))), p_is_const_0(((x)), sy_src1(((x)), ((u)))))), Some{Bool.pick(U32, (p_is_const_0((x), sy_src0((x), (u)))), (sy_src1((x), (u))), (sy_src0((x), (u))))})
    case 15: sy_tri(Bool.and(Bool.and(sy_op_in(((x)), ((u)), OP_SHIFTS()), sy_nsrc_is(((x)), ((u)), 2)), p_is_const_0(((x)), sy_src1(((x)), ((u))))), Some{sy_src0((x), (u))})
    case 16:
             +p = sw.of(p_is_const_1(x, sy_src0(x, u)), p_is_const_1(x, sy_src1(x, u)), sy_src0(x, u), sy_src1(x, u))
             sy_tri(Bool.and(Bool.and(sy_is_op((x), (u), O.OpsMUL{}), sy_nsrc_is((x), (u), 2)), Sw.ok((p))), Some{Sw.b(p)})
    case 18: sy_tri(sy_pat_is(((x)), ((u)), O.OpsDIV{}, 2, p_is_const_1(((x)), sy_src1(((x)), ((u))))), Some{sy_src0((x), (u))})
    case 20: sy_tri(sy_now(&2, Bool, w0 =>
                        +m = sy_src0(x, u)
                        Bool.and(Bool.and(sy_is_op(x, u, (O.OpsXOR{})), sy_nsrc_is(x, u, 2)),
                        Bool.and(sy_is_op(x, m, (O.OpsXOR{})), Bool.and(sy_nsrc_is(x, m, 2), p_same(sy_src1(x, u), sy_src1(x, m)))))), Some{sy_src0((x), sy_src0((x), (u)))})
    case 21: sy_tri(sy_now(&2, Bool, w0 =>
                        +m = sy_src0(x, u)
                        Bool.and(Bool.and(sy_is_op(x, u, (O.OpsMOD{})), sy_nsrc_is(x, u, 2)),
                        Bool.and(sy_is_op(x, m, (O.OpsMOD{})), Bool.and(sy_nsrc_is(x, m, 2), p_same(sy_src1(x, u), sy_src1(x, m)))))), Some{sy_src0((x), (u))})
    case 23: sy_now(&1, Maybe<&1, U32>, w1 =>
                 +p = p_const(x, u)
                 H.if_lazy(&1, Maybe<&1, U32>, (Bool.and(Bool.and(sy_is_op(x, u, O.OpsAND{}), sy_nsrc_is(x, u, 2)), Bool.and(Sw.ok(p), sy_dt_is(x, Sw.b(p), S.boolean())))), w0 => Some{Bool.pick(U32, (sy_val_truthy(x, Sw.a(p))), Sw.b(p), Sw.a(p))}, w0 => None{}))
    case 24: sy_now(&1, Maybe<&1, U32>, w1 =>
                 +p = p_const(x, u)
                 H.if_lazy(&1, Maybe<&1, U32>, (Bool.and(Bool.and(sy_is_op(x, u, O.OpsOR{}), sy_nsrc_is(x, u, 2)), Bool.and(Sw.ok(p), sy_dt_is(x, Sw.b(p), S.boolean())))), w0 => Some{Bool.pick(U32, (sy_val_truthy(x, Sw.a(p))), Sw.a(p), Sw.b(p))}, w0 => None{}))
    case 26: sy_tri(Bool.and(Bool.and(sy_op_in(((x)), ((u)), OP_IDEMPOTENT()), sy_nsrc_is(((x)), ((u)), 2)), p_same(sy_src0(((x)), ((u))), sy_src1(((x)), ((u))))), Some{sy_src0((x), (u))})
    case 27: sy_tri((sy_pat_is(x, u, O.OpsCMPEQ{}, 2, Bool.and(p_is_const_false(x, sy_src1(x, u)), sy_now(&2, Bool, w0 =>
                                                                                                       +i = sy_src0(x, u)
                                                                                                       Bool.and(sy_is_op(x, i, O.OpsCMPEQ{}),
                                                                                                       Bool.and(sy_nsrc_is(x, i, 2),
                                                                                                       Bool.and(p_is_const_false(x, sy_src1(x, i)), sy_dt_is(x, sy_src0(x, i), S.boolean())))))))), Some{(sy_src0(x, sy_src0(x, u)))})
    case 25: sy_tri(sy_pat_is(((x)), ((u)), O.OpsCMPEQ{}, 2, Bool.and(sy_dt_is(((x)), ((u)), S.boolean()), p_is_const_true(((x)), sy_src1(((x)), ((u)))))), Some{sy_src0((x), (u))})
    case 28: sy_tri(sy_pat_is(((x)), ((u)), O.OpsWHERE{}, 3, Bool.and(p_is_const_true(((x)), sy_src1(((x)), ((u)))), p_is_const_false(((x)), sy_src2(((x)), ((u)))))), Some{sy_src0((x), (u))})
    case 31: sy_tri(sy_pat_is(((x)), ((u)), O.OpsTRUNC{}, 1, p_intish(((x)), sy_src0(((x)), ((u))))), Some{sy_src0((x), (u))})
    case 35: sy_now(&1, Maybe<&1, U32>, w0 =>
                 +p = p_const(x, u)
                 sy_tri(Bool.and(Bool.and(sy_is_op(x, u, O.OpsAND{}), sy_nsrc_is(x, u, 2)), Bool.and(Sw.ok(p), p_is_const_0(x, Sw.a(p)))), sy_const_like(x, Sw.b(p), O.CInt{H.i64_of_i32(0)})))
    case 53: sy_tri(sy_pat_is(x, u, O.OpsMUL{}, 2, Bool.and(p_weakint(x, u), Bool.and(Bool.and(sy_is_op(x, (sy_src0(x, u)), O.OpsMUL{}), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Bool.and(sy_is_op(x, (sy_src1(x, u)), O.OpsRECIP{}), Bool.and(U32.is_eq(sy_src0(x, (sy_src1(x, u))), sy_src1(x, (sy_src0(x, u)))), Bool.not(p_is_const_0(x, sy_src1(x, (sy_src0(x, u)))))))))), Some{sy_src0((x), sy_src0((x), (u)))})
    case 54: sy_now(&1, Maybe<&1, U32>, w0 =>
                 +p = p_const(x, u)
                 sy_tri(Bool.and(Bool.and(sy_is_op(x, u, O.OpsMUL{}), sy_nsrc_is(x, u, 2)), Bool.and(Sw.ok(p), Bool.and(p_is_const_0(x, Sw.a(p)), Bool.not(sy_is_float_const.go(sy_val((x), (Sw.b(p)))))))), sy_const_like(x, Sw.b(p), O.CInt{H.i64_of_i32(0)})))
    case 55: sy_tri(Bool.and(Bool.and(sy_op_in(((x)), ((u)), OP_CASTS()), sy_nsrc_is(((x)), ((u)), 1)), O.eq_dt(sy_dt1(((x)), ((u))), sy_dt1(((x)), sy_src0(((x)), ((u)))))), Some{sy_src0((x), (u))})
    case 56: sy_tri(sy_pat_is(((x)), ((u)), O.OpsBITCAST{}, 1, Bool.and(sy_is_const((((x))), (sy_src0(((x)), ((u))))), sy_dt_is((((x))), (sy_src0(((x)), ((u)))), S.boolean()))), H.if_lazy(&1, Maybe<&1, U32>, (O.eq_dt(sy_dt1(x, u), sy_dt1(x, (sy_src0(x, u))))), w0 => fold_bitcast.v((sy_val(x, (sy_src0(x, u)))), x, u), w0 => None{}))
    case 57: sy_tri((sy_now(&2, Bool, w0 =>
                         +i = sy_src0(x, u)
                         Bool.and(Bool.and(sy_is_op(x, u, O.OpsCAST{}), sy_nsrc_is(x, u, 1)),
                         Bool.and(Bool.and(sy_is_op(x, i, O.OpsCAST{}), sy_nsrc_is(x, i, 1)),
                         Bool.and(O.eq_dt(sy_dt1(x, sy_src0(x, i)), sy_dt1(x, u)),
                         D.can_lossless_cast(sy_dt1(x, u), sy_dt1(x, i))))))), Some{(sy_src0(x, sy_src0(x, u)))})
    case 62: sy_now(&1, Maybe<&1, U32>, w0 =>
                 +p = sw.of(sy_is_op(x, sy_src0(x, (sy_src0(x, u))), O.OpsSHL{}), sy_is_op(x, sy_src1(x, (sy_src0(x, u))), O.OpsSHL{}), sy_src0(x, (sy_src0(x, u))), sy_src1(x, (sy_src0(x, u))))
                 sy_tri((Bool.and(Bool.and(sy_is_op(x, u, O.OpsCAST{}), sy_nsrc_is(x, u, 1)), Bool.and(p_dt1(sy_arg_dt(x, u), S.uint32()), Bool.and(Bool.and(sy_is_op(x, (sy_src0(x, u)), O.OpsOR{}), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Bool.and(Sw.ok(p), Bool.and(sy_dt_is(x, sy_src0(x, Sw.a(p)), S.uint64()), Bool.and(Bool.and(Bool.and(sy_is_op(x, (Sw.a(p)), O.OpsSHL{}), sy_nsrc_is(x, (Sw.a(p)), 2)), p_is_const_i(x, sy_src1(x, (Sw.a(p))), H.i64_of_i32(32))), Bool.and(p_cast_at(x, Sw.b(p), S.uint64()), sy_dt_is(x, sy_src0(x, Sw.b(p)), S.uint32()))))))))), Some{sy_src0((x), Sw.b(p))}))
    case 63: sy_now(&1, Maybe<&1, U32>, w0 =>
                 +p = sw.of(sy_is_op(x, sy_src0(x, (sy_src0(x, u))), O.OpsSHL{}), sy_is_op(x, sy_src1(x, (sy_src0(x, u))), O.OpsSHL{}), sy_src0(x, (sy_src0(x, u))), sy_src1(x, (sy_src0(x, u))))
                 sy_tri((Bool.and(Bool.and(sy_is_op(x, u, O.OpsSHR{}), sy_nsrc_is(x, u, 2)), Bool.and(p_is_const_i(x, sy_src1(x, u), H.i64_of_i32(32)), Bool.and(Bool.and(sy_is_op(x, (sy_src0(x, u)), O.OpsOR{}), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Bool.and(Sw.ok(p), Bool.and(Bool.and(Bool.and(sy_is_op(x, (Sw.a(p)), O.OpsSHL{}), sy_nsrc_is(x, (Sw.a(p)), 2)), p_is_const_i(x, sy_src1(x, (Sw.a(p))), H.i64_of_i32(32))), Bool.and(p_cast_at(x, sy_src0(x, Sw.a(p)), S.uint64()), Bool.and(sy_dt_is(x, sy_src0(x, sy_src0(x, Sw.a(p))), S.uint32()), Bool.and(p_cast_at(x, Sw.b(p), S.uint64()), sy_dt_is(x, sy_src0(x, Sw.b(p)), S.uint32())))))))))), Some{sy_src0((x), Sw.a(p))}))
    case 64:
             sy_wself.of(Bool.and(sy_is_op(x, u, O.OpsWHERE{}), sy_nsrc_is(x, u, 3)),
                         Bool.not(U32.is_eq(sy_src1(x, u), sy_src2(x, u))), sy_src1(x, u))
    case 97: sy_tri((sy_now(&2, Bool, w0 =>
                         +bt = F.mm.sweep(F.Folded.ar(x), F.Folded.t(x))
                         Bool.and(Bool.and(sy_is_op(x, u, O.OpsMAX{}), sy_nsrc_is(x, u, 2)),
                         Bool.or(sy_now(&2, Bool, w0 =>
                                     +ar = F.Folded.ar(x)
                                     sym_280.ge(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, sy_src0(x, u)))), Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, sy_src1(x, u)))))), sy_now(&2, Bool, w0 =>
                                                                                                                                                                                                                            +ar = F.Folded.ar(x)
                                                                                                                                                                                                                            sym_280.le(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, sy_src0(x, u)))), Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, sy_src1(x, u)))))))))), Some{(Bool.pick(U32, sy_now(&2, Bool, w0 =>
                                                                                                                 +ar = F.Folded.ar(x)
                                                                                                                 sym_280.ge(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get((sym_280.bt(x)), sy_src0(x, u)))), Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get((sym_280.bt(x)), sy_src1(x, u)))))), sy_src0(x, u), Bool.pick(U32, sy_now(&2, Bool, w0 =>
                                                                                                                                                                                                                                                                                                                                                                +ar = F.Folded.ar(x)
                                                                                                                                                                                                                                                                                                                                                                sym_280.le(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get((sym_280.bt(x)), sy_src0(x, u)))), Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get((sym_280.bt(x)), sy_src1(x, u)))))), sy_src1(x, u), sy_src0(x, u))))})
    case 107: sy_tri((sy_now(&2, Bool, w0 =>
                          +r = sy_src0(x, u)
                          Bool.and(Bool.and(sy_is_op(x, u, O.OpsMOD{}), sy_nsrc_is(x, u, 2)),
                          Bool.and(p_range_of(x, r, sy_src1(x, u)), p_same(sy_src0(x, r), sy_src1(x, u)))))), Some{(sy_src0(x, u))})
    case 114: sy_tri((Bool.and(Bool.or(sy_is_op(x, u, O.OpsAFTER{}), sy_is_op(x, u, O.OpsEND{})), sy_nsrc_is(x, u, 1))), Some{(sy_src0(x, u))})
    case _: None{}

# `sy_lift` wraps an index answer into the `Found` the mint path carries.
def sy_lift(m: Maybe<&1, U32>, +ar: O.Arena) -> Maybe<&1, O.Found>:
  match m:
    case None{} : None{}
    case Some{i}: Some{O.Found{ar, i}}

def sy_cconst_f.mk(+f: O.Found, dt: S.Dt) -> Maybe<&1, O.Found>:
  Some{mint_cast(f, O.Found.i(f), dt)}

# `fold_const_where` answering with the arena -- `symbolic.py:202`'s `ccast` branch, which is the
def sy_fcw_f.cast(go: Bool, +ret: U32, +x: F.Folded, +u: U32, +dt: S.Dt) -> Maybe<&1, O.Found>:
  match go:
    case False{}: Some{O.Found{sy_ar(x), ret}}
    case True{} : H.if_lazy(&1, Maybe<&1, O.Found>, (sy_is_const(x, ret)), w0 => H.when_some(&1, &1, O.Const, Maybe<&1, O.Found>, (sy_trunc(dt, (sy_maybe_c2(sy_val(x, ret))))), w => sy_cconst_f.mk(O.UOp.new((sy_ar(x)), O.OpsCONST{}, Nil{}, O.APy{w}, O.TNone{}), (dt)), None{}), w0 => Some{mint_cast(O.Found{(sy_ar(x)), ret}, ret, dt)})

def sy_fcw_f.emit(hit: Bool, go: Bool, ret: U32, +x: F.Folded, +u: U32, dt: S.Dt) -> Maybe<&1, O.Found>:
  match hit:
    case False{}: None{}
    case True{} : sy_fcw_f.cast(go, ret, x, u, dt)

# `symbolic.py:87` AND `:88` -- `invalid_gate` LIFTED THROUGH A BINARY OP.
def sy_uprod_f(xs: List<&2, U32>, +f: O.Found, +op: O.Op, acc: U32) -> O.Found:
  match xs:
    case Nil{}  : f
    case x <> t :
      +f2 = mint_alu(op, f, [acc, x])
      sy_uprod_f(t, f2, op, O.Found.i(f2))

def sym_87.mk(+f: O.Found, +op: O.Op, +g: U32, +y: U32) -> Maybe<&1, O.Found>:
  +ar = O.Found.ar(f)
  +f1 = mint_alu(op, f, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, g)), U32.to_nat(1)), 0), y])
  Some{mint_where(f1, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, g)), U32.to_nat(0)), 0), O.Found.i(f1), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, g)), U32.to_nat(2)), 0))}

# whatever `src0` was. `(cmpne (where gb x c0) c0)` answered
def sym_88.mk(+f: O.Found, +op: O.Op, +g: U32, +y: U32) -> Maybe<&1, O.Found>:
  +ar = O.Found.ar(f)
  +f1 = mint_alu(op, f, [y, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, g)), U32.to_nat(1)), 0)])
  Some{mint_where(f1, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, g)), U32.to_nat(0)), 0), O.Found.i(f1), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, g)), U32.to_nat(2)), 0))}

# `symbolic.py:90` -- `(invalid_gate.reduce(allow_any_len=True, name="red"), lift_reduce_gate)`
type KS is Data:
  KS{keep: List<&2, U32>, lift: List<&2, U32>}

def KS.keep(x: KS) -> List<&2, U32>:
  match x:
    case KS{k, l}: k

def KS.lift(x: KS) -> List<&2, U32>:
  match x:
    case KS{k, l}: l

# purpose: wiring it to `case 5` would dispatch `symbolic.py:89`'s nodes to THIS body, and `:89`
def sym_90.any(+ar: O.Arena, +rt: F.RTable, +c: U32, +rs: List<&2, U32>) -> Bool:
  match rs:
    case Nil{} : False{}
    case r <> t: Bool.or(F.mem_u32(F.Rng.rs(F.rng_of((ar), (rt), (c))), (r)), sym_90.any(ar, rt, c, t))

def sym_90.put(hit: Bool, +c: U32, +acc: KS) -> KS:
  match hit:
    case True{} : KS{List.append(&2, U32, KS.keep(acc), [c]), KS.lift(acc)}
    case False{}: KS{KS.keep(acc), List.append(&2, U32, KS.lift(acc), [c])}

def sym_90.part(ts: List<&2, U32>, +rs: List<&2, U32>, +ar: O.Arena, +rt: F.RTable, +acc: KS) -> KS:
  match ts:
    case Nil{} : acc
    case +c <> t: sym_90.part(t, rs, ar, rt, sym_90.put(sym_90.any(ar, rt, c, rs), c, acc))

def sym_90.up(xs: List<&2, U32>, +f: O.Found, +op: O.Op) -> O.Found:
  match xs:
    case Nil{} : f
    case +x <> t: sy_uprod_f(t, O.Found{O.Found.ar(f), x}, op, x)

def sym_90.inner(keep: List<&2, U32>, +f: O.Found, +op: O.Op, +ar: O.Arena, +xa: U32, +inv: U32) -> U32:
  match keep:
    case Nil{} : xa
    case _ <> _:
      +fw = sym_90.up(keep, f, op)
      O.Found.i(mint_where(fw, O.Found.i(fw), xa, inv))

def sym_90.out(lift: List<&2, U32>, +f: O.Found, +op: O.Op, +ar: O.Arena, +red: U32, +in2: U32, +inv: U32) -> Maybe<&1, O.Found>:
  match lift:
    case Nil{}: None{}
    case _ <> _:
      +fl = sym_90.up(lift, f, op)
      +fr = O.UOp.new(ar, O.Node.op(O.Arena.node(ar, red)), List.append(&2, U32, [in2], O.Arena.src_from(ar, red, 1)), O.Node.arg(O.Arena.node(ar, red)), O.Node.tag(O.Arena.node(ar, red)))
      Some{mint_where(fr, O.Found.i(fl), O.Found.i(fr), inv)}

def sym_90.zero.of(a: O.Arg) -> Bool:
  match a:
    case O.AReduce{rop, n}: U32.is_zero(n)
    case _               : False{}

def sym_90.go(ok: Bool, +x: F.Folded, +u: U32) -> Maybe<&1, O.Found>:
  match ok:
    case False{}: None{}
    case True{} :
      +ar = sy_ar(x)
      +rt = F.Ranged.rt(F.ranged(ar))
      +gate = sy_src0(x, u)
      +cond = sy_src0(x, gate)
      +xa   = sy_src1(x, gate)
      +inv  = sy_src2(x, gate)
      +ks = sym_90.part(O.UOp.split_uop(O.Arena.budget(ar), ar, cond, O.OpsAND{}),
                        O.Arena.src_from(ar, u, 1), ar, rt, KS{Nil{}, Nil{}})
      +in2 = sym_90.inner(KS.keep(ks), O.Found{ar, u}, O.OpsMUL{}, ar, xa, inv)
      sym_90.out(KS.lift(ks), O.Found{ar, u}, O.OpsMUL{}, ar, u, in2, inv)

# `nested_div` -- divandmod.py:23. AND IT IS THE NEXT UNPORTED ARM OF

def dm_nd_val.of(m: Maybe<&2, O.Const>) -> Maybe<&2, U32>:
  match m:
    case Some{O.CInt{i}}: Some{H.lo32(i)}
    case _: None{}

def dm_nd_val64.go(v: Maybe<&2, U32>) -> H.I64:
  match v:
    case Some{n}: H.i64_of_i32(n)
    case None{}: H.i64_of_i32(0)

def dm_nd_val_of.go(arg: O.Arg) -> H.I64:
  match arg:
    case O.APy{O.CInt{i}}: i
    case _: H.i64_of_i32(0)

def dm_nd_val_of(+k: O.Found) -> H.I64:
  dm_nd_val_of.go(O.Node.arg(O.Arena.node(O.Found.ar(k), O.Found.i(k))))

def dm_nd_answer(+x: F.Folded, +u: U32, +k: O.Found) -> O.Found:
  +q = mint_bin(mint_ar(O.Found.ar(k)), O.OpsDIV{}, sy_src0((x), sy_src0((x), (u))), sy_src1(x, u))
  mint_bin(q, O.OpsMOD{}, O.Found.i(q), O.Found.i(k))

def dm_nd.k.go(k: Maybe<&1, O.Found>, positive: Bool) -> Maybe<&1, O.Found>:
  match k:
    case Some{kk}: H.if_lazy(&1, Maybe<&1, O.Found>, (positive), u => Some{(kk)}, u => None{})
    case None{}: None{}

def dm_nd.mk(+x: F.Folded, +u: U32) -> Maybe<&1, O.Found>:
  H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (dm_nd.k.go(sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                   +d = O.UOp.divides(U32.to_nat(O.Arena.n(sy_ar(x))), sy_ar(x), (dm_nd_val64.go(dm_nd_val.of(sy_val(x, (sy_src1(x, u)))))), sy_src1((x), sy_src0((x), (u))))
                                                                   H.if_lazy(&1, Maybe<&1, O.Found>, (O.Dv.ok(d)), u => Some{O.Dv.f(d)}, u => None{})), H.when_some(&1, &2, O.Found, Bool, (sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                                                                +d = O.UOp.divides(U32.to_nat(O.Arena.n(sy_ar(x))), sy_ar(x), (dm_nd_val64.go(dm_nd_val.of(sy_val(x, (sy_src1(x, u)))))), sy_src1((x), sy_src0((x), (u))))
                                                                                                                                                                                H.if_lazy(&1, Maybe<&1, O.Found>, (O.Dv.ok(d)), u => Some{O.Dv.f(d)}, u => None{}))), kk => Cmp.is_le(H.i64_cmp(H.i64_of_i32(0), (dm_nd_val_of(kk)))), False{}))), kk => Some{dm_nd_answer((x), (u), kk)}, None{})

# the `nested_div` rows -- divandmod.py:23. and they are CPYTHON-confirmed against
def dm_nd.ans(+x: F.Folded, +u: U32) -> Maybe<&1, O.Found>:
  dm_nd.mk(x, u)

# `divandmod.py:103` -- THE SLOW RULE, `(UPat((Ops.DIV, Ops.MOD), dtypes.weakint,

def p_is_const_1_of.arg(arg: O.Arg) -> Bool:
  match arg:
    case O.APy{O.CInt{i}}: Cmp.is_eq(H.i64_cmp(i, H.i64_of_i32(1)))
    case _: False{}

def dm_gcd_fold.src(+ar: O.Arena, +u: U32, k: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(k)), 0)

# `l` picks src[1], `r` picks src[0], and neither leaves `u` -- generate.py's
# `a if b else c` chain over the two CONST-1 sources.
def dm_gcd_fold.apply(+ar: O.Arena, +u: U32, l: Bool, r: Bool) -> U32:
  H.if_lazy(&2, U32, l, z => dm_gcd_fold.src(ar, u, 1),
    z => H.if_lazy(&2, U32, r, z => dm_gcd_fold.src(ar, u, 0), z => u))

def dm_gcd_uops.go(+l: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match l:
    case Nil{}: acc
    case h <> t: dm_gcd_uops.go(t, List.append(&2, U32, acc, [h]))

# ARE TWO CONSUMPTIONS ("expected : fa / observed : fa (consumed more than
def dm_gcd_ret.go2(f: O.Found, b: Maybe<&1, O.Found>) -> Maybe<&1, O.Found>:
  match f:
    case O.Found{ar, i}: H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (b), fb => Some{O.UOp.new((ar), O.OpsDIV{}, [(i), O.Found.i(fb)], O.ANone{}, O.TNone{})}, None{})

def dm_gcd_arm(+ar: O.Arena, +d: U32) -> Maybe<&1, O.Found>:
  +g = sy_now(&2, U32, w0 =>
           +g = O.UOp.gcd(ar, dm_gcd_uops.go(sy_split.go(U32.to_nat(O.Arena.n(ar)), (ar), [(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0))], (O.OpsADD{}), Nil{}), List.append(&2, U32, Nil{}, [(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0))])))
           sy_now(&2, U32, w0 =>
               +two = U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((O.Found.ar(g)), (O.Found.i(g)))))), 2)
               H.if_lazy(&2, U32, O.eq_op(O.Node.op(O.Arena.node((O.Found.ar(g)), (O.Found.i(g)))), O.OpsMUL{}),
               z => H.if_lazy(&2, U32, two,
               z => dm_gcd_fold.apply((O.Found.ar(g)), (O.Found.i(g)), sy_now(&2, Bool, w0 =>
                                                                           H.if_lazy(&2, Bool, O.eq_op(O.Node.op(O.Arena.node((O.Found.ar(g)), (dm_gcd_fold.src((O.Found.ar(g)), (O.Found.i(g)), 0)))), O.OpsCONST{}),
                                                                           z => p_is_const_1_of.arg(O.Node.arg(O.Arena.node((O.Found.ar(g)), (dm_gcd_fold.src((O.Found.ar(g)), (O.Found.i(g)), 0))))), z => False{})),
               sy_now(&2, Bool, w0 =>
                   H.if_lazy(&2, Bool, O.eq_op(O.Node.op(O.Arena.node((O.Found.ar(g)), (dm_gcd_fold.src((O.Found.ar(g)), (O.Found.i(g)), 1)))), O.OpsCONST{}),
                   z => p_is_const_1_of.arg(O.Node.arg(O.Arena.node((O.Found.ar(g)), (dm_gcd_fold.src((O.Found.ar(g)), (O.Found.i(g)), 1))))), z => False{}))),
               z => (O.Found.i(g))),
               z => (O.Found.i(g)))))
  H.if_lazy(&1, Maybe<&1, O.Found>, (sy_now(&2, Bool, w0 =>
                                         H.if_lazy(&2, Bool, O.eq_op(O.Node.op(O.Arena.node(ar, g)), O.OpsCONST{}),
                                         z => p_is_const_1_of.arg(O.Node.arg(O.Arena.node(ar, g))), z => False{}))), u => None{}, u => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                                                                             +d = O.UOp.divide_exact(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((ar), (d))), U32.to_nat(0)), 0)), g)
                                                                                                                                                                                             H.if_lazy(&1, Maybe<&1, O.Found>, (O.Dq.ok(d)), u => Some{O.Dq.f(d)}, u => None{}))), f => dm_gcd_ret.go2(f, (sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                                                                                                                                                                                                                             +d = O.UOp.divide_exact(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((ar), (d))), U32.to_nat(1)), 0)), g)
                                                                                                                                                                                                                                                                                                                                             H.if_lazy(&1, Maybe<&1, O.Found>, (O.Dq.ok(d)), u => Some{O.Dq.f(d)}, u => None{})))), None{}))

# (`divandmod.py:19-21` and `:72-96`) -- and the port's own convention is a leaf over two
def sym_mint_f(+tag: U32, +x: F.Folded, +u: U32) -> Maybe<&1, O.Found>:
  match tag:
    case 0:
            sy_tri_f(sy_pat_ge((x), (u), O.OpsSTACK{}, 1, all_invalid.go(sy_srcs((x), (u)), (x), True{})),
              Some{sym_82.put(x, u, mint_ar(sy_ar(x)))})
    case 2: H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(Bool.and(sy_op_in(((x)), ((u)), OP_UNARY()), sy_nsrc_is(((x)), ((u)), 1)), p_where_gate(((x)), ((u)), 0))), w0 => Some{sym_84.put(((x)), ((u)), mint_ar(sy_ar(((x)))))}, w0 => None{})
    case 3: sy_tri_f(Bool.and(Bool.and(O.GroupOp.binary(sy_op(((x)), ((u)))), sy_nsrc_is(((x)), ((u)), 2)), Bool.and(Bool.and(sy_is_op(x, (sy_src0(x, u)), O.OpsWHERE{}), sy_nsrc_is(x, (sy_src0(x, u)), 3)), sy_is_invalid_const(x, sy_src2(x, (sy_src0(x, u)))))), sym_87.mk(O.Found{sy_ar((x)), (u)}, sy_op((x), (u)), sy_src0((x), (u)), sy_src1((x), (u))))
    case 4: sy_tri_f(Bool.and(Bool.and(O.GroupOp.binary(sy_op(((x)), ((u)))), sy_nsrc_is(((x)), ((u)), 2)), Bool.and(Bool.and(sy_is_op(x, (sy_src1(x, u)), O.OpsWHERE{}), sy_nsrc_is(x, (sy_src1(x, u)), 3)), sy_is_invalid_const(x, sy_src2(x, (sy_src1(x, u)))))), sym_88.mk(O.Found{sy_ar((x)), (u)}, sy_op((x), (u)), sy_src1((x), (u)), sy_src0((x), (u))))
    case 6: sym_90.go(sy_pat_ge(((x)), ((u)), O.OpsREDUCE{}, 1, sym_90.zero.of(sy_arg((((x))), (((u)))))), (x), (u))
    case 8: H.if_lazy(&1, Maybe<&1, O.Found>, (sy_pat_is(x, u, O.OpsWHERE{}, 3, p_where_gate(x, u, 0))), w0 =>
                +g = sy_src0(x, u)
                +inner = mint_where(mint_ar(sy_ar(x)), sy_src1(x, g), sy_src1(x, u), sy_src2(x, u))
                Some{mint_where(inner, sy_src0(x, g), O.Found.i(inner), sy_src2(x, g))}, w0 => None{})
    case 9: sym_95.hit(sy_pat_is(((x)), ((u)), O.OpsWHERE{}, 3, p_invalid(((x)), sy_src1(((x)), ((u))))), p_invalid((x), sy_src2((x), (u))), (x), (u))
    case 10: H.if_lazy(&1, Maybe<&1, O.Found>, (sy_pat_is(((x)), ((u)), O.OpsWHERE{}, 3, Bool.and(p_gate(((x)), sy_src1(((x)), ((u)))), Bool.not(p_invalid(((x)), sy_src2(((x)), ((u)))))))), w0 => Some{sym_97.put(((x)), ((u)), mint_ar(sy_ar(((x)))))}, w0 => None{})
    case 11: H.if_lazy(&1, Maybe<&1, O.Found>, (sy_pat_is(((x)), ((u)), O.OpsWHERE{}, 3, Bool.and(p_gate(((x)), sy_src2(((x)), ((u)))), Bool.not(p_invalid(((x)), sy_src1(((x)), ((u)))))))), w0 => Some{sym_99.put(((x)), ((u)), mint_ar(sy_ar(((x)))))}, w0 => None{})
    case 17: sy_tri_f((sy_pat_is(((x)), ((u)), O.OpsDIV{}, 2, p_same(sy_src0(((x)), ((u))), sy_src1(((x)), ((u)))))), mint_const_like(mint_ar(sy_ar(((x)))), ((x)), sy_src0(((x)), ((u))), O.CInt{H.i64_of_i32(1)}))
    case 19: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsDIV{}, 2, p_is_const_i((((x))), (sy_src1(((x)), ((u)))), H.i64_sub(H.i64_of_i32(0), H.i64_of_i32(1)))), Some{mint_neg(mint_ar(sy_ar((x))), sy_src0((x), (u)))})
    case 22: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsADD{}, 2, p_intweak(((x)), ((u)))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                           +terms = O.UOp.split_uop(U32.to_nat(O.Arena.n(F.Folded.ar(x))), F.Folded.ar(x), u, O.OpsADD{})
                                                                                           sym_129.iloop(terms, terms, x, None{})))
    case 29: H.if_lazy(&1, Maybe<&1, O.Found>, (sy_pat_is(((x)), ((u)), O.OpsWHERE{}, 3, Bool.and(p_is_const_false(((x)), sy_src1(((x)), ((u)))), p_is_const_true(((x)), sy_src2(((x)), ((u))))))), w0 => Some{mint_not((mint_ar(sy_ar(((x))))), sy_src0((((x))), (((u)))))}, w0 => None{})
    case 30:
             +p = sw.of(sy_is_op(x, sy_src0(x, u), O.OpsCAST{}), sy_is_op(x, sy_src1(x, u), O.OpsCAST{}), sy_src0(x, u), sy_src1(x, u))
             sym_144c.hit(Bool.and(Bool.and(sy_is_op(x, u, O.OpsCMPEQ{}), sy_nsrc_is(x, u, 2)), Bool.and(Sw.ok(p), Bool.and(Bool.and(p_cast1(x, (Sw.a(p))), H.when_some(&1, &2, S.Dt, Bool, (sy_arg_dt(x, (Sw.a(p)))), w0 =>
                                                                                                                                                                +d = w0
                                                                                                                                                                dt_in((DTS_INTWEAK()), d), False{})), sy_dt_is(x, sy_src0(x, Sw.a(p)), S.boolean())))), H.when_some(&2, &2, O.Const, U32, (sy_val(x, Sw.b(p))), v => sy_cval3.go(v), 2), p, x)
    case 32: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsCMPLT{}, 2, p_same(sy_src0(((x)), ((u))), sy_src1(((x)), ((u))))), Some{mint_cst(Bool.not(O.eq_dt((S.boolean()), S.boolean())), O.UOp.new(O.Found.ar((mint_ar(sy_ar((x))))), O.OpsCONST{}, Nil{}, O.APy{O.CBool{False{}}}, O.TNone{}), (S.boolean()))})
    case 33: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsMOD{}, 2, p_same(sy_src0(((x)), ((u))), sy_src1(((x)), ((u))))), mint_const_like(mint_ar(sy_ar((x))), (x), sy_src0((x), (u)), O.CInt{H.i64_of_i32(0)}))
    case 34: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsXOR{}, 2, p_same(sy_src0(((x)), ((u))), sy_src1(((x)), ((u))))), mint_const_like(mint_ar(sy_ar((x))), (x), sy_src0((x), (u)), O.CInt{H.i64_of_i32(0)}))
    case 36: sy_now(&1, Maybe<&1, O.Found>, w1 =>
                 +p = p_const(x, sy_src0(x, u))
                 +c = mc32.of(sy_val(x, Sw.a(p)), sy_val(x, sy_src1(x, u)))
                 H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(Bool.and(Bool.and(sy_is_op(x, u, (O.OpsSHR{})), sy_nsrc_is(x, u, 2)), Bool.and(sy_is_op(x, sy_src0(x, u), O.OpsAND{}), Bool.and(sy_nsrc_is(x, sy_src0(x, u), 2), Sw.ok(p)))), Bool.and(Mc.ok(c), Bool.and(U32.is_le(Mc.k(c), 31), U32.is_eq(U32.or(Mc.m(c), U32.sub(U32.shln(1, U32.to_nat(Mc.k(c))), 1)), 4294967295))))), w0 => Some{sym_147.put(Mc.k(c), (Sw.b(p)), mint_ar(sy_ar(x)))}, w0 => None{}))
    case 37: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsCMPEQ{}, 2, Bool.and(p_same(sy_src0(((x)), ((u))), sy_src1(((x)), ((u)))), p_intish(((x)), sy_src0(((x)), ((u)))))), Some{mint_cst(Bool.not(O.eq_dt((S.boolean()), S.boolean())), O.UOp.new(O.Found.ar((mint_ar(sy_ar((x))))), O.OpsCONST{}, Nil{}, O.APy{O.CBool{True{}}}, O.TNone{}), (S.boolean()))})
    case 38: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsCAST{}, 1, sy_is_const(((x)), sy_src0(((x)), ((u))))), mint_const_v(sy_val((x), sy_src0((x), (u))), mint_ar(sy_ar((x))), sy_dt1((x), (u))))
    case 39:
             sy_tri_f(sy_pat_is((x), (u), O.OpsCAST{}, 1, Bool.and(sy_is_op((x), sy_src0((x), (u)), O.OpsCAST{}), Bool.and(sy_nsrc_is((x), sy_src0((x), (u)), 1), sy_is_const((x), sy_src0((x), sy_src0((x), (u))))))),
               mint_const_v(sy_val(x, sy_src0(x, sy_src0(x, u))), mint_ar(sy_ar(x)), sy_dt1(x, u)))
    case 40: sy_tri_f((Bool.and(Bool.and(O.GroupOp.alu(sy_op(((x)), ((u)))), Bool.not(O.eq_op(sy_op(((x)), ((u))), O.OpsTHREEFRY{}))), p_all_bare.go(sy_srcs((((x))), (((u)))), (((x))), True{}))), mint_const_like(((mint_ar(sy_ar(x)))), x, u, sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, U32.is_eq(((sy_nsrc(x, u))), 1), Bool.pick(Maybe<&1, O.Const>, (Maybe.is_some(&2, O.Const, (sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (H.if_lazy(&1, Maybe<&1, O.Const>, (False{}), w0 => sy_trunc((sy_dt1(x, u)), sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(sy_op(x, u)), sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(sy_dt1(x, u)), (sy_op(x, u)), I3{1, ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), 0, 0})), Bool.pick(Maybe<&1, O.Const>, (opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(1, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op((sy_op(x, u)), O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))))}}, exec_alu_f32.unary((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(1, 3), exec_alu_f32.tern((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), 0.0, 0.0), exec_alu_f32.arith((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), 0.0)))), None{}))))), w0 => (Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(sy_op(x, u)), sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(sy_dt1(x, u)), (sy_op(x, u)), I3{1, ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), 0, 0})), Bool.pick(Maybe<&1, O.Const>, (opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(1, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op((sy_op(x, u)), O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))))}}, exec_alu_f32.unary((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(1, 3), exec_alu_f32.tern((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), 0.0, 0.0), exec_alu_f32.arith((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), 0.0)))), None{})))))), None{}), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(((sy_nsrc(x, u))), 2), Bool.pick(Maybe<&1, O.Const>, (Maybe.is_some(&2, O.Const, (sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (H.if_lazy(&1, Maybe<&1, O.Const>, (False{}), w0 => sy_trunc((sy_dt1(x, u)), sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(sy_op(x, u)), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u))))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), (exec_alu_i32(S.Dt.is_unsigned(sy_dt1(x, u)), (sy_op(x, u)), I3{2, ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op((sy_op(x, u)), O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))))}}, exec_alu_f32.unary((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), 0.0), exec_alu_f32.arith((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))))))), None{}))))), w0 => (Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(sy_op(x, u)), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u))))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), (exec_alu_i32(S.Dt.is_unsigned(sy_dt1(x, u)), (sy_op(x, u)), I3{2, ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op((sy_op(x, u)), O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))))}}, exec_alu_f32.unary((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), 0.0), exec_alu_f32.arith((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))))))), None{})))))), None{}), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(((sy_nsrc(x, u))), 3), Bool.pick(Maybe<&1, O.Const>, (Maybe.is_some(&2, O.Const, (sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (H.if_lazy(&1, Maybe<&1, O.Const>, (False{}), w0 => sy_trunc((sy_dt1(x, u)), sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(sy_op(x, u)), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u)))))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), Bool.and(ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))))), (exec_alu_i32(S.Dt.is_unsigned(sy_dt1(x, u)), (sy_op(x, u)), I3{3, ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), Bool.and(opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(3, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op((sy_op(x, u)), O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))))}}, exec_alu_f32.unary((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(3, 3), exec_alu_f32.tern((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))))), exec_alu_f32.arith((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))))))), None{}))))), w0 => (Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(sy_op(x, u)), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u)))))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), Bool.and(ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))))), (exec_alu_i32(S.Dt.is_unsigned(sy_dt1(x, u)), (sy_op(x, u)), I3{3, ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), Bool.and(opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(3, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op((sy_op(x, u)), O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))))}}, exec_alu_f32.unary((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(3, 3), exec_alu_f32.tern((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))))), exec_alu_f32.arith((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))))))), None{})))))), None{}), None{}))))))
    case 41: sy_tri_f((Bool.and(Bool.and(O.GroupOp.alu(sy_op(((x)), ((u)))), Bool.not(O.eq_op(sy_op(((x)), ((u))), O.OpsTHREEFRY{}))), p_all_casted.go(sy_srcs((((x))), (((u)))), (((x))), True{}))), mint_const_like(((mint_ar(sy_ar(x)))), x, u, sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, U32.is_eq(((sy_nsrc(x, u))), 1), Bool.pick(Maybe<&1, O.Const>, (Maybe.is_some(&2, O.Const, (sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (H.if_lazy(&1, Maybe<&1, O.Const>, (False{}), w0 => sy_trunc((sy_dt1(x, u)), sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(sy_op(x, u)), sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(sy_dt1(x, u)), (sy_op(x, u)), I3{1, ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), 0, 0})), Bool.pick(Maybe<&1, O.Const>, (opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(1, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op((sy_op(x, u)), O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))))}}, exec_alu_f32.unary((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(1, 3), exec_alu_f32.tern((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), 0.0, 0.0), exec_alu_f32.arith((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), 0.0)))), None{}))))), w0 => (Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(sy_op(x, u)), sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(sy_dt1(x, u)), (sy_op(x, u)), I3{1, ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), 0, 0})), Bool.pick(Maybe<&1, O.Const>, (opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(1, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op((sy_op(x, u)), O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))))}}, exec_alu_f32.unary((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(1, 3), exec_alu_f32.tern((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), 0.0, 0.0), exec_alu_f32.arith((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), 0.0)))), None{})))))), None{}), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(((sy_nsrc(x, u))), 2), Bool.pick(Maybe<&1, O.Const>, (Maybe.is_some(&2, O.Const, (sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (H.if_lazy(&1, Maybe<&1, O.Const>, (False{}), w0 => sy_trunc((sy_dt1(x, u)), sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(sy_op(x, u)), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u))))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), (exec_alu_i32(S.Dt.is_unsigned(sy_dt1(x, u)), (sy_op(x, u)), I3{2, ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op((sy_op(x, u)), O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))))}}, exec_alu_f32.unary((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), 0.0), exec_alu_f32.arith((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))))))), None{}))))), w0 => (Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(sy_op(x, u)), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u))))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), (exec_alu_i32(S.Dt.is_unsigned(sy_dt1(x, u)), (sy_op(x, u)), I3{2, ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op((sy_op(x, u)), O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))))}}, exec_alu_f32.unary((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), 0.0), exec_alu_f32.arith((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))))))), None{})))))), None{}), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(((sy_nsrc(x, u))), 3), Bool.pick(Maybe<&1, O.Const>, (Maybe.is_some(&2, O.Const, (sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))), (H.if_lazy(&1, Maybe<&1, O.Const>, (False{}), w0 => sy_trunc((sy_dt1(x, u)), sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(sy_op(x, u)), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u)))))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), Bool.and(ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))))), (exec_alu_i32(S.Dt.is_unsigned(sy_dt1(x, u)), (sy_op(x, u)), I3{3, ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), Bool.and(opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(3, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op((sy_op(x, u)), O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))))}}, exec_alu_f32.unary((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(3, 3), exec_alu_f32.tern((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))))), exec_alu_f32.arith((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))))))), None{}))))), w0 => (Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(sy_op(x, u)), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), sy_is_invalid_c(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u)))))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), Bool.and(ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), ci_fits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))))), (exec_alu_i32(S.Dt.is_unsigned(sy_dt1(x, u)), (sy_op(x, u)), I3{3, ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), ci_bits(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))), Bool.and(opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))), opr_f(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(3, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op((sy_op(x, u)), O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u))))))))}}, exec_alu_f32.unary((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(3, 3), exec_alu_f32.tern((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src2(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src2(x, u))))))))), exec_alu_f32.arith((sy_op(x, u)), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src0(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src0(x, u)))))))), (Opr.f(opr(sy_maybe_c2(sy_const_arg.go(U32.to_nat(O.Arena.n(sy_ar(x))), sy_is_op(x, (sy_src1(x, u)), O.OpsSTACK{}), sy_val(x, (sy_src1(x, u)))))))))))), None{})))))), None{}), None{}))))))
    case 42: H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(Bool.and(sy_nsrc_is(((x)), ((u)), 2), Bool.and(Bool.not(O.eq_op(sy_op(((x)), ((u))), O.OpsTHREEFRY{})), Bool.or(Bool.and(p_casted_const((((x))), sy_src0((((x))), (((u))))), p_bare_const((((x))), sy_src1((((x))), (((u)))))), Bool.and(p_bare_const((((x))), sy_src0((((x))), (((u))))), p_casted_const((((x))), sy_src1((((x))), (((u))))))))), Bool.not(dt_weak_of(F.least_upper_dtypes([sy_dt1(x, sy_src0(x, u)), sy_dt1(x, sy_src1(x, u))]))))), w0 => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (H.if_lazy(&1, Maybe<&1, O.Found>, (dt_weak_of(sy_dt1(x, (sy_src0(x, u))))), w0 => H.if_lazy(&1, Maybe<&1, O.Found>, (sy_is_const(x, (sy_src0(x, u)))), w0 => ccast_cst((sy_val(x, (sy_src0(x, u)))), (mint_ar(sy_ar(x))), (F.least_upper_dtypes([sy_dt1(x, sy_src0(x, u)), sy_dt1(x, sy_src1(x, u))]))), w0 => Some{mint_cast((mint_ar(sy_ar(x))), (sy_src0(x, u)), (F.least_upper_dtypes([sy_dt1(x, sy_src0(x, u)), sy_dt1(x, sy_src1(x, u))])))}), w0 => Some{O.Found{O.Found.ar((mint_ar(sy_ar(x)))), (sy_src0(x, u))}})), w1 =>
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          +a = w1
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (H.if_lazy(&1, Maybe<&1, O.Found>, (dt_weak_of(sy_dt1(x, (sy_src1(x, u))))), w0 => H.if_lazy(&1, Maybe<&1, O.Found>, (sy_is_const(x, (sy_src1(x, u)))), w0 => ccast_cst((sy_val(x, (sy_src1(x, u)))), a, (F.least_upper_dtypes([sy_dt1(x, sy_src0(x, u)), sy_dt1(x, sy_src1(x, u))]))), w0 => Some{mint_cast(a, (sy_src1(x, u)), (F.least_upper_dtypes([sy_dt1(x, sy_src0(x, u)), sy_dt1(x, sy_src1(x, u))])))}), w0 => Some{O.Found{O.Found.ar(a), (sy_src1(x, u))}})), w0 =>
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          +b = w0
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          Some{mint_replace(b, x, u, [(O.Found.i(a)), O.Found.i(b)])}, None{}), None{}), w0 => None{})
    case 50: H.if_lazy(&1, Maybe<&1, O.Found>, (sy_pat_is(((x)), ((u)), O.OpsADD{}, 2, Bool.and(sy_dt_is(((x)), sy_src0(((x)), ((u))), S.boolean()), sy_dt_is(((x)), sy_src1(((x)), ((u))), S.boolean())))), w0 => Some{mint_bin((mint_ar(sy_ar(((x))))), O.OpsOR{}, sy_src0((((x))), (((u)))), sy_src1((((x))), (((u)))))}, w0 => None{})
    case 51: H.if_lazy(&1, Maybe<&1, O.Found>, (sy_pat_is(((x)), ((u)), O.OpsMAX{}, 2, Bool.and(sy_dt_is(((x)), sy_src0(((x)), ((u))), S.boolean()), sy_dt_is(((x)), sy_src1(((x)), ((u))), S.boolean())))), w0 => Some{mint_bin((mint_ar(sy_ar(((x))))), O.OpsOR{}, sy_src0((((x))), (((u)))), sy_src1((((x))), (((u)))))}, w0 => None{})
    case 49: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsMUL{}, 2, Bool.and(sy_dt_is(((x)), sy_src0(((x)), ((u))), S.boolean()), sy_dt_is(((x)), sy_src1(((x)), ((u))), S.boolean()))), Some{mint_bin(mint_ar(sy_ar(((x)))), O.OpsAND{}, sy_src0(((x)), ((u))), sy_src1(((x)), ((u))))})
    case 52: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsMUL{}, 2, Bool.or(sy_now(&2, Bool, w0 =>
                                                                         +r = Bool.pick(U32, (True{}), sy_src0(x, u), sy_src1(x, u))
                                                                         +o = Bool.pick(U32, (True{}), sy_src1(x, u), sy_src0(x, u))
                                                                         Bool.and(sy_is_op(x, r, O.OpsRECIP{}),
                                                                         Bool.and(sy_nsrc_is(x, r, 1), p_same(sy_src0(x, r), o)))), sy_now(&2, Bool, w0 =>
                                                                                                           +r = Bool.pick(U32, (False{}), sy_src0(x, u), sy_src1(x, u))
                                                                                                           +o = Bool.pick(U32, (False{}), sy_src1(x, u), sy_src0(x, u))
                                                                                                           Bool.and(sy_is_op(x, r, O.OpsRECIP{}),
                                                                                                           Bool.and(sy_nsrc_is(x, r, 1), p_same(sy_src0(x, r), o)))))), mint_const_like(mint_ar(sy_ar((x))), (x), Bool.pick(U32, sy_is_op(((x)), sy_src0(((x)), ((u))), O.OpsRECIP{}), sy_src1(((x)), ((u))), sy_src0(((x)), ((u)))), O.CInt{H.i64_of_i32(1)}))
    case 58:
             sy_tri_f(sy_pat_is((x), (u), O.OpsBITCAST{}, 1, Bool.and(sy_is_op((x), sy_src0((x), (u)), O.OpsBITCAST{}), sy_nsrc_is((x), sy_src0((x), (u)), 1))),
               Some{mint_bitcast(mint_ar(sy_ar(x)), sy_src0(x, sy_src0(x, u)), sy_dt1(x, u))})
    case 59: H.if_lazy(&1, Maybe<&1, O.Found>, (sy_pat_is(((x)), ((u)), O.OpsCAST{}, 1, p_cast_at(((x)), ((u)), S.boolean()))), w0 => Some{sym_189.put(((x)), ((u)), mint_ar(sy_ar(((x)))))}, w0 => None{})
    case 60: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsPOW{}, 2, Bool.and(sy_is_const(((x)), sy_src1(((x)), ((u)))), Bool.not(Bool.and(p_const_neg(((x)), sy_src1(((x)), ((u)))), p_intweak(((x)), sy_src0(((x)), ((u)))))))), simplify_pow_f.val(sy_val(((x)), (sy_src1((x), (u)))), ((x)), (sy_src0((x), (u))), (mint_ar(sy_ar((x))))))
    case 61: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsPOW{}, 2, sy_is_const(((x)), sy_src0(((x)), ((u))))), H.if_lazy(&1, Maybe<&1, O.Found>, (sym_193.pos(sy_maybe_c2(sy_val(((x)), sy_src0(((x)), ((u))))))), w0 => H.if_lazy(&1, Maybe<&1, O.Found>, (S.Cls.is_float(S.Dt.cls(sy_dt1(x, sy_src1(x, u))))), w0 =>
                                                                                                                                                                                                                       +k = O.UOp.new(sy_ar(x), O.OpsCONST{}, Nil{}, O.APy{O.CFloat{sym_193.lg(sy_maybe_c2(sy_val(x, sy_src0(x, u))))}}, O.TNone{})
                                                                                                                                                                                                                       +m = mint_bin(k, O.OpsMUL{}, sy_src1(x, u), O.Found.i(k))
                                                                                                                                                                                                                       Some{mint_alu(O.OpsEXP2{}, m, [O.Found.i(m)])}, w0 => None{}), w0 => None{}))
    case 65:
             +ret = H.if_lazy(&2, U32, (sy_val_truthy(x, sy_src0(x, u))), w0 => (sy_src1(x, u)), w0 => (sy_src2(x, u)))
             sy_fcw_f.emit(sy_is_const((x), sy_src0((x), (u))),
                           Bool.and(sy_is_const(x, ret),
                                    Bool.and(dt_weak_of(sy_dt1(x, ret)),
                                             Bool.not(dt_weak_of(sy_dt1(x, u))))),
                           ret, x, u, sy_dt1(x, u))
    case 66: H.if_lazy(&1, Maybe<&1, O.Found>, (U32.is_zero(M.hop_ix((M.hop_self(M.mp_dispatch(0, F.Folded.t(x), F.Folded.ar(x), u), u))))), w0 => None{}, w0 => Some{O.Found{M.hop_ar((M.hop_self(M.mp_dispatch(0, F.Folded.t(x), F.Folded.ar(x), u), u))), M.hop_ix((M.hop_self(M.mp_dispatch(0, F.Folded.t(x), F.Folded.ar(x), u), u)))}})
    case 67: H.if_lazy(&1, Maybe<&1, O.Found>, (U32.is_zero(M.hop_ix((M.hop_self(M.mp_dispatch(1, F.Folded.t(x), F.Folded.ar(x), u), u))))), w0 => None{}, w0 => Some{O.Found{M.hop_ar((M.hop_self(M.mp_dispatch(1, F.Folded.t(x), F.Folded.ar(x), u), u))), M.hop_ix((M.hop_self(M.mp_dispatch(1, F.Folded.t(x), F.Folded.ar(x), u), u)))}})
    case 68: H.if_lazy(&1, Maybe<&1, O.Found>, (U32.is_zero(M.hop_ix((M.hop_self(M.mp_dispatch(2, F.Folded.t(x), F.Folded.ar(x), u), u))))), w0 => None{}, w0 => Some{O.Found{M.hop_ar((M.hop_self(M.mp_dispatch(2, F.Folded.t(x), F.Folded.ar(x), u), u))), M.hop_ix((M.hop_self(M.mp_dispatch(2, F.Folded.t(x), F.Folded.ar(x), u), u)))}})
    case 69: H.if_lazy(&1, Maybe<&1, O.Found>, (U32.is_zero(M.hop_ix((M.hop_self(M.mp_dispatch(3, F.Folded.t(x), F.Folded.ar(x), u), u))))), w0 => None{}, w0 => Some{O.Found{M.hop_ar((M.hop_self(M.mp_dispatch(3, F.Folded.t(x), F.Folded.ar(x), u), u))), M.hop_ix((M.hop_self(M.mp_dispatch(3, F.Folded.t(x), F.Folded.ar(x), u), u)))}})
    case 70: H.if_lazy(&1, Maybe<&1, O.Found>, (U32.is_zero(M.hop_ix((M.hop_self(M.mp_dispatch(5, F.Folded.t(x), F.Folded.ar(x), u), u))))), w0 => None{}, w0 => Some{O.Found{M.hop_ar((M.hop_self(M.mp_dispatch(5, F.Folded.t(x), F.Folded.ar(x), u), u))), M.hop_ix((M.hop_self(M.mp_dispatch(5, F.Folded.t(x), F.Folded.ar(x), u), u)))}})
    case 71: H.if_lazy(&1, Maybe<&1, O.Found>, (U32.is_zero(M.hop_ix((M.hop_self(M.mp_dispatch(6, F.Folded.t(x), F.Folded.ar(x), u), u))))), w0 => None{}, w0 => Some{O.Found{M.hop_ar((M.hop_self(M.mp_dispatch(6, F.Folded.t(x), F.Folded.ar(x), u), u))), M.hop_ix((M.hop_self(M.mp_dispatch(6, F.Folded.t(x), F.Folded.ar(x), u), u)))}})
    case 72: H.if_lazy(&1, Maybe<&1, O.Found>, (U32.is_zero(M.hop_ix((M.hop_self(M.mp_dispatch(7, F.Folded.t(x), F.Folded.ar(x), u), u))))), w0 => None{}, w0 => Some{O.Found{M.hop_ar((M.hop_self(M.mp_dispatch(7, F.Folded.t(x), F.Folded.ar(x), u), u))), M.hop_ix((M.hop_self(M.mp_dispatch(7, F.Folded.t(x), F.Folded.ar(x), u), u)))}})
    case 73: H.if_lazy(&1, Maybe<&1, O.Found>, (U32.is_zero(M.hop_ix((M.hop_self(M.mp_dispatch(8, F.Folded.t(x), F.Folded.ar(x), u), u))))), w0 => None{}, w0 => Some{O.Found{M.hop_ar((M.hop_self(M.mp_dispatch(8, F.Folded.t(x), F.Folded.ar(x), u), u))), M.hop_ix((M.hop_self(M.mp_dispatch(8, F.Folded.t(x), F.Folded.ar(x), u), u)))}})
    case 74:
             H.when_some(&2, &1, O.Found, Maybe<&1, O.Found>, (R.commutative(F.Folded.t(x), sy_ar(x), u)), f => Some{f}, None{})
    case 75: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsOR{}, 2, Bool.and(sy_dt_is(((x)), sy_src0(((x)), ((u))), S.boolean()), Bool.or(Bool.and(sy_is_op(x, (sy_src0((x), (u))), O.OpsCMPEQ{}), Bool.and(sy_nsrc_is(x, (sy_src0((x), (u))), 2), Bool.and(p_is_const_false(x, sy_src1(x, (sy_src0((x), (u))))), p_same(sy_src0(x, (sy_src0((x), (u)))), (sy_src1((x), (u))))))), Bool.and(sy_is_op(x, (sy_src1((x), (u))), O.OpsCMPEQ{}), Bool.and(sy_nsrc_is(x, (sy_src1((x), (u))), 2), Bool.and(p_is_const_false(x, sy_src1(x, (sy_src1((x), (u))))), p_same(sy_src0(x, (sy_src1((x), (u)))), (sy_src0((x), (u)))))))))), mint_const_like(mint_ar(sy_ar((x))), (x), sy_src0((x), (u)), O.CBool{True{}}))
    case 76:
             +m0 = sy_src0(x, u)
             +v = sym_245.vside(x, m0)
             sym_245.hit(Bool.and(sy_now(&2, Bool, w0 =>
                                      +m0 = sy_src0(x, u)
                                      +m1 = sy_src1(x, u)
                                      Bool.and(Bool.and(sy_is_op(x, u, O.OpsADD{}), sy_nsrc_is(x, u, 2)),
                                      Bool.and(Bool.and(p_mul_c(x, m0), p_mul_c(x, m1)),
                                      p_same(sym_245.vside(x, m0), sym_245.vside(x, m1))))),
               H.when_some(&1, &2, H.I64, Bool, (sym_245.sum(sym_245.iv(sy_val(x, sym_245.cside(x, m0))),
                                                       sym_245.iv(sy_val(x, sym_245.cside(x, sy_src1(x, u)))))), w0 =>
                   +s = w0
                   fits((sy_dt1(x, v)), s), False{})), x, u)
    case 77: sy_tri_f(sy_now(&2, Bool, w0 =>
                          +i = sym_251.inner(x, u)
                          +z = sym_251.z(x, u)
                          +p2 = sy_now(&2, U32, w0 =>
                                    +i = sym_251.inner(x, u)
                                    Bool.pick(U32, p_mul_c(x, sy_src0(x, i)), sy_src0(x, i), sy_src1(x, i)))
                          Bool.and(Bool.and(sy_is_op(x, u, O.OpsADD{}), sy_nsrc_is(x, u, 2)),
                          Bool.and(p_add2(x, i),
                          Bool.and(p_mul_c(x, z), Bool.and(p_mul_c(x, p2),
                          p_same(sym_245.vside(x, z), sym_245.vside(x, p2))))))), sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                      +z = sym_251.z(x, u)
                                                                                      +p2 = sy_now(&2, U32, w0 =>
                                                                                                +i = sym_251.inner(x, u)
                                                                                                Bool.pick(U32, p_mul_c(x, sy_src0(x, i)), sy_src0(x, i), sy_src1(x, i)))
                                                                                      +s = mint_bin(mint_ar(sy_ar(x)), O.OpsADD{}, sym_245.cside(x, p2), sym_245.cside(x, z))
                                                                                      +d = mint_bin(s, O.OpsMUL{}, sym_245.vside(x, z), O.Found.i(s))
                                                                                      H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(H.when_some(&1, &2, H.I64, Bool, (sym_246.add(sym_246.cv(sy_val(x, sym_245.cside(x, p2))),
                                                                                      sym_246.cv(sy_val(x, sym_245.cside(x, z))))), w0 =>
                                                                                      +s = w0
                                                                                      fits((sy_dt1(x, sym_245.vside(x, z))), s), False{}),
                                                                                      sy_now(&2, Bool, w0 =>
                                                                                          +fd: F.Folded = F.folded(O.Found.ar(d))
                                                                                          +bt = F.mm.sweep(F.Folded.ar(fd), F.Folded.t(fd))
                                                                                          +dt = sy_dt1(fd, (O.Found.i(d)))
                                                                                          Bool.and(H.when_some(&2, &2, O.Const, Bool, (H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, (O.Found.i(d)))))), w0 =>
                                                                                                                                           +b = w0
                                                                                                                                           Some{sym_248.bc(b)}, None{})), w0 =>
                                                                                                       +c = w0
                                                                                                       sym_248.fitc(c, dt), False{}),
                                                                                          H.when_some(&2, &2, O.Const, Bool, (H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, (O.Found.i(d)))))), w0 =>
                                                                                                                                  +b = w0
                                                                                                                                  Some{sym_248.bc(b)}, None{})), w0 =>
                                                                                              +c = w0
                                                                                              sym_248.fitc(c, dt), False{}))))), w0 => Some{mint_bin(d, O.OpsADD{}, sy_now(&2, U32, w0 =>
                                                                                      +i = sym_251.inner(x, u)
                                                                                      Bool.pick(U32, p_mul_c(x, sy_src0(x, i)), sy_src1(x, i), sy_src0(x, i))), O.Found.i(d))}, w0 => None{})))
    case 78: H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(sy_now(&2, Bool, w0 =>
                                                             +a = sy_src0(x, u)
                                                             +b = sy_src1(x, u)
                                                             Bool.and(Bool.and(sy_is_op(x, u, O.OpsADD{}), sy_nsrc_is(x, u, 2)),
                                                             Bool.or(Bool.and(p_mul_c(x, a), Bool.and(Bool.not(p_mul_c(x, b)), p_same(sym_245.vside(x, a), b))),
                                                             Bool.and(p_mul_c(x, b), Bool.and(Bool.not(p_mul_c(x, a)), p_same(sym_245.vside(x, b), a)))))), sy_now(&2, Bool, w0 =>
                                                                                                                                                                +p = Bool.pick(U32, p_mul_c(x, sy_src0(x, u)), sy_src0(x, u), sy_src1(x, u))
                                                                                                                                                                +v = Bool.pick(U32, p_mul_c(x, sy_src0(x, u)), sy_src1(x, u), sy_src0(x, u))
                                                                                                                                                                Bool.and(Bool.or(dt_in(DTS_INTWEAK(), sy_dt1(x, v)), p_is_const_neg1(x, sym_245.cside(x, p))),
                                                                                                                                                                sym_247.iv(sy_val(x, sym_245.cside(x, p)), sy_dt1(x, v)))))), w0 => sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                                                                                                                                                                        +p = Bool.pick(U32, p_mul_c(x, sy_src0(x, u)), sy_src0(x, u), sy_src1(x, u))
                                                                                                                                                                                                                                        +v = Bool.pick(U32, p_mul_c(x, sy_src0(x, u)), sy_src1(x, u), sy_src0(x, u))
                                                                                                                                                                                                                                        H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like(mint_ar(sy_ar(x)), x, v, O.CInt{H.i64_of_i32(1)})), w0 =>
                                                                                                                                                                                                                                        +k = w0
                                                                                                                                                                                                                                        +s = mint_bin(k, O.OpsADD{}, sym_245.cside(x, p), O.Found.i(k))
                                                                                                                                                                                                                                        Some{mint_bin(s, O.OpsMUL{}, v, O.Found.i(s))}, None{})), w0 => None{})
    case 79: sy_now(&1, Maybe<&1, O.Found>, w2 =>
                 H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(sy_now(&2, Bool, w0 =>
                 +i = sym_251.inner(x, u)
                 +z = sym_251.z(x, u)
                 Bool.and(Bool.and(sy_is_op(x, u, O.OpsADD{}), sy_nsrc_is(x, u, 2)),
                 Bool.and(p_add2(x, i),
                 Bool.or(Bool.and(p_mul_c(x, z), Bool.or(p_same(sy_src0(x, i), (sym_245.vside(x, z))), p_same(sy_src1(x, i), (sym_245.vside(x, z))))),
                 Bool.and(Bool.not(p_mul_c(x, z)),
                 Bool.or(Bool.and(p_mul_c(x, sy_src0(x, i)), p_same(sym_245.vside(x, sy_src0(x, i)), z)),
                 Bool.and(p_mul_c(x, sy_src1(x, i)), p_same(sym_245.vside(x, sy_src1(x, i)), z)))))))),
                 sym_248.iv(sy_val(x, sym_248.k(x, u)), sy_dt1(x, sym_248.v(x, u))))), w0 => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like(mint_ar(sy_ar(x)), x, sym_248.v(x, u), O.CInt{H.i64_of_i32(1)})), w1 =>
                 +c1 = w1
                 +v = sym_248.v(x, u)
                 +c = sym_248.k(x, u)
                 +s = mint_bin(c1, O.OpsADD{}, c, O.Found.i(c1))
                 +d = mint_bin(s, O.OpsMUL{}, v, O.Found.i(s))
                 H.if_lazy(&1, Maybe<&1, O.Found>, (sy_now(&2, Bool, w0 =>
                                                        +fd: F.Folded = F.folded(O.Found.ar(d))
                                                        +bt = F.mm.sweep(F.Folded.ar(fd), F.Folded.t(fd))
                                                        +dt = sy_dt1(fd, (O.Found.i(d)))
                                                        Bool.and(H.when_some(&2, &2, O.Const, Bool, (H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, (O.Found.i(d)))))), w0 =>
                                                                                                         +b = w0
                                                                                                         Some{sym_248.bc(b)}, None{})), w0 =>
                                                                     +c = w0
                                                                     sym_248.fitc(c, dt), False{}),
                                                        H.when_some(&2, &2, O.Const, Bool, (H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, (O.Found.i(d)))))), w0 =>
                                                                                                +b = w0
                                                                                                Some{sym_248.bc(b)}, None{})), w0 =>
                                                            +c = w0
                                                            sym_248.fitc(c, dt), False{})))), w0 => Some{mint_bin(d, O.OpsADD{}, sy_now(&2, U32, w0 =>
                 +i = sym_251.inner(x, u)
                 +v = sym_248.v(x, u)
                 +p = sym_248.prod(x, u)
                 +a = sy_src0(x, i)
                 Bool.pick(U32, Bool.and(Bool.not(p_same(a, v)), Bool.not(p_same(a, p))), a, sy_src1(x, i))), O.Found.i(d))}, w0 => None{}), None{}), w0 => None{}))
    case 80: sy_now(&1, Maybe<&1, O.Found>, w2 =>
                 H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(sy_now(&2, Bool, w0 =>
                 +i = sym_251.inner(x, u)
                 +z = sym_251.z(x, u)
                 Bool.and(Bool.and(sy_is_op(x, u, O.OpsADD{}), sy_nsrc_is(x, u, 2)),
                 Bool.and(p_add2(x, i),
                 Bool.or(Bool.and(p_mul_c(x, z), Bool.or(p_same(sy_src0(x, i), (sym_245.vside(x, z))), p_same(sy_src1(x, i), (sym_245.vside(x, z))))),
                 Bool.and(Bool.not(p_mul_c(x, z)),
                 Bool.or(Bool.and(p_mul_c(x, sy_src0(x, i)), p_same(sym_245.vside(x, sy_src0(x, i)), z)),
                 Bool.and(p_mul_c(x, sy_src1(x, i)), p_same(sym_245.vside(x, sy_src1(x, i)), z)))))))),
                 sym_248.iv(sy_val(x, sym_248.k(x, u)), sy_dt1(x, sym_248.v(x, u))))), w0 => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like(mint_ar(sy_ar(x)), x, sym_248.v(x, u), O.CInt{H.i64_of_i32(1)})), w1 =>
                 +c1 = w1
                 +v = sym_248.v(x, u)
                 +c = sym_248.k(x, u)
                 +s = mint_bin(c1, O.OpsADD{}, c, O.Found.i(c1))
                 +d = mint_bin(s, O.OpsMUL{}, v, O.Found.i(s))
                 H.if_lazy(&1, Maybe<&1, O.Found>, (sy_now(&2, Bool, w0 =>
                                                        +fd: F.Folded = F.folded(O.Found.ar(d))
                                                        +bt = F.mm.sweep(F.Folded.ar(fd), F.Folded.t(fd))
                                                        +dt = sy_dt1(fd, (O.Found.i(d)))
                                                        Bool.and(H.when_some(&2, &2, O.Const, Bool, (H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, (O.Found.i(d)))))), w0 =>
                                                                                                         +b = w0
                                                                                                         Some{sym_248.bc(b)}, None{})), w0 =>
                                                                     +c = w0
                                                                     sym_248.fitc(c, dt), False{}),
                                                        H.when_some(&2, &2, O.Const, Bool, (H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, (O.Found.i(d)))))), w0 =>
                                                                                                +b = w0
                                                                                                Some{sym_248.bc(b)}, None{})), w0 =>
                                                            +c = w0
                                                            sym_248.fitc(c, dt), False{})))), w0 => Some{mint_bin(d, O.OpsADD{}, sy_now(&2, U32, w0 =>
                 +i = sym_251.inner(x, u)
                 +v = sym_248.v(x, u)
                 +p = sym_248.prod(x, u)
                 +a = sy_src0(x, i)
                 Bool.pick(U32, Bool.and(Bool.not(p_same(a, v)), Bool.not(p_same(a, p))), a, sy_src1(x, i))), O.Found.i(d))}, w0 => None{}), None{}), w0 => None{}))
    case 81: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsADD{}, 2, p_same(sy_src0(((x)), ((u))), sy_src1(((x)), ((u))))), H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like((mint_ar(sy_ar(x))), x, sy_src0(x, u), O.CInt{H.i64_of_i32(2)})), w0 =>
                                                                                                                        +c = w0
                                                                                                                        Some{mint_bin(c, O.OpsMUL{}, sy_src0(x, u), O.Found.i(c))}, None{}))
    case 82: H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(sy_now(&2, Bool, w0 =>
                                                             +a = sy_src0(x, u)
                                                             +b = sy_src1(x, u)
                                                             Bool.and(Bool.and(sy_is_op(x, u, O.OpsADD{}), sy_nsrc_is(x, u, 2)),
                                                             Bool.or(Bool.and(p_add2(x, a), Bool.or(p_same(sy_src0(x, a), b), p_same(sy_src1(x, a), b))),
                                                             Bool.and(p_add2(x, b), Bool.or(p_same(sy_src0(x, b), a), p_same(sy_src1(x, b), a)))))), sy_now(&2, Bool, w1 =>
                                                                                                                                                         +z = sym_251.z(x, u)
                                                                                                                                                         +ar = sy_ar(x)
                                                                                                                                                         +bt = F.mm.sweep(F.Folded.ar(x), F.Folded.t(x))
                                                                                                                                                         +dt = sy_dt1(x, u)
                                                                                                                                                         Bool.and(H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, z)))), w0 =>
                                                                                                                                                         +b = w0
                                                                                                                                                         sym_251.fb(b, dt), False{}), H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, z)))), w0 =>
                                                                                                                                                         +b = w0
                                                                                                                                                         sym_251.fb(b, dt), False{}))))), w0 => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like(mint_ar(sy_ar(x)), x, sym_251.z(x, u), O.CInt{H.i64_of_i32(2)})), w0 =>
                                                                                                                  +k = w0
                                                                                                                  +z = sym_251.z(x, u)
                                                                                                                  +d = mint_bin(k, O.OpsMUL{}, z, O.Found.i(k))
                                                                                                                  Some{mint_bin(d, O.OpsADD{}, sy_now(&2, U32, w0 =>
                                                                                                                                                   +s = sym_251.inner(x, u)
                                                                                                                                                   +z = sym_251.z(x, u)
                                                                                                                                                   Bool.pick(U32, p_same(sy_src0(x, s), z), sy_src1(x, s), sy_src0(x, s))), O.Found.i(d))}, None{}), w0 => None{})
    case 83: sy_tri_f(sy_now(&2, Bool, w0 =>
                          +a = sym_254.add_side(x, u)
                          Bool.and(Bool.and(sy_is_op(x, u, O.OpsMUL{}), sy_nsrc_is(x, u, 2)),
                          Bool.and(Sw.ok(p_const(x, u)),
                          Bool.and(Bool.and(sy_is_op(x, a, O.OpsADD{}), sy_nsrc_is(x, a, 2)), Sw.ok(p_const(x, a)))))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                            +y = Sw.a(p_const((x), (u)))
                                                                                                                            +m1 = mint_bin(mint_ar(sy_ar(x)), O.OpsMUL{}, y, Sw.b(p_const((x), sym_254.add_side((x), (u)))))
                                                                                                                            +m2 = mint_bin(m1, O.OpsMUL{}, y, Sw.a(p_const((x), sym_254.add_side((x), (u)))))
                                                                                                                            Some{mint_bin(m2, O.OpsADD{}, O.Found.i(m1), O.Found.i(m2))}))
    case 84:
             +g = sy_src0(x, u)
             sy_tri_f(sy_now(&2, Bool, w0 =>
                          +g = sy_src0(x, u)
                          Bool.and(Bool.and(sy_is_op(x, u, O.OpsWHERE{}), sy_nsrc_is(x, u, 3)),
                          Bool.and(Bool.and(sy_is_op(x, g, O.OpsCMPEQ{}), Bool.and(sy_nsrc_is(x, g, 2), Bool.and(p_is_const_false(x, sy_src1(x, g)), p_same(sy_src0(x, g), (sy_src0(x, g)))))),
                          Bool.and(sy_nsrc_is(x, g, 2), Bool.not(p_invalid(x, sy_src2(x, u))))))),
               Some{mint_where(mint_ar(sy_ar(x)), sy_src0(x, g), sy_src2(x, u), sy_src1(x, u))})
    case 85: sy_tri_f(Bool.and(sy_is_op(((x)), ((u)), O.OpsWHERE{}), sy_nsrc_is(((x)), ((u)), 3)), H.if_lazy(&1, Maybe<&1, O.Found>, (sy_now(&2, Bool, w0 =>
                                                                                                                                          +ar = F.Folded.ar(x)
                                                                                                                                          +bt = F.mm.sweep(F.Folded.ar(x), F.Folded.t(x))
                                                                                                                                          +fu = O.Arena.budget(ar)
                                                                                                                                          +c = sy_src0(x, u)
                                                                                                                                          Bool.or(F.UOp.bool_slice_has(fu, ar, bt, sy_src1(x, u), c),
                                                                                                                                          F.UOp.bool_slice_has(fu, ar, bt, sy_src2(x, u), c)))), w0 => H.if_lazy(&1, Maybe<&1, O.Found>, (sy_now(&2, Bool, w0 =>
                                                                                                                                                                                                           +ar = F.Folded.ar(x)
                                                                                                                                                                                                           +fu = O.Arena.budget(ar)
                                                                                                                                                                                                           Bool.or(sym_259.ix(O.UOp.backward_slice_with_self(fu, ar, sy_src0(x, u)), ar, False{}),
                                                                                                                                                                                                           Bool.or(sym_259.ix(O.UOp.backward_slice_with_self(fu, ar, sy_src1(x, u)), ar, False{}),
                                                                                                                                                                                                           sym_259.ix(O.UOp.backward_slice_with_self(fu, ar, sy_src2(x, u)), ar, False{}))))), w0 => None{}, w0 =>
                                                                                                                                                                        +ar = F.Folded.ar(x)
                                                                                                                                                                        +c = sy_src0(x, u)
                                                                                                                                                                        +bt = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CBool{True{}}}, O.TNone{})
                                                                                                                                                                        +bf = O.UOp.new(O.Found.ar(bt), O.OpsCONST{}, Nil{}, O.APy{O.CBool{False{}}}, O.TNone{})
                                                                                                                                                                        +tt = s1.sub(O.Found.ar(bf), sy_src1(x, u), c, O.Found.i(bt))
                                                                                                                                                                        +ff = s1.sub(O.Found.ar(tt), sy_src2(x, u), c, O.Found.i(bf))
                                                                                                                                                                        Some{mint_where(ff, c, O.Found.i(tt), O.Found.i(ff))}), w0 => None{}))
    case 86:
             sy_tri_f(sy_pat_is((x), (u), O.OpsCMPEQ{}, 2, Bool.and(p_is_const_false((x), sy_src1((x), (u))), sy_now(&2, Bool, w0 =>
                                                                                                                  +w = sy_src0(x, (sy_src0((x), (u))))
                                                                                                                  Bool.and(Bool.and(sy_is_op(x, (sy_src0((x), (u))), O.OpsCMPEQ{}), sy_nsrc_is(x, (sy_src0((x), (u))), 2)),
                                                                                                                  Bool.and(p_is_const_0(x, sy_src1(x, (sy_src0((x), (u))))),
                                                                                                                  Bool.and(Bool.and(sy_is_op(x, w, O.OpsWHERE{}), sy_nsrc_is(x, w, 3)),
                                                                                                                  p_is_const_0(x, sy_src2(x, w)))))))),
               H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like(mint_ar(sy_ar(x)), x, sy_src1(x, sy_src0(x, u)), O.CInt{H.i64_of_i32(0)})), w0 =>
                   +z = w0
                   +w = sy_src0(x, sy_src0(x, u))
                   +v = sy_src1(x, w)
                   +n0 = mint_bin(z, O.OpsCMPEQ{}, v, O.Found.i(z))
                   +n = mint_not(n0, O.Found.i(n0))
                   Some{mint_bin(n, O.OpsAND{}, sy_src0(x, w), O.Found.i(n))}, None{}))
    case 87:
             +w = sy_src1(x, u)
             +n = mint_bin(mint_ar(sy_ar(x)), O.OpsAND{}, sy_src0(x, u), sy_src0(x, w))
             sy_tri_f(sy_now(&2, Bool, w0 =>
                          +w = sy_src1(x, u)
                          Bool.and(Bool.and(sy_is_op(x, u, O.OpsWHERE{}), sy_nsrc_is(x, u, 3)),
                          Bool.and(Bool.and(sy_is_op(x, w, O.OpsWHERE{}), sy_nsrc_is(x, w, 3)),
                          p_same(sy_src2(x, u), sy_src2(x, w))))),
               Some{mint_where(n, O.Found.i(n), sy_src1(x, w), sy_src2(x, w))})
    case 88: sy_now(&1, Maybe<&1, O.Found>, w1 =>
                 +i = sy_src1(x, u)
                 +n = mint_bin(mint_ar(sy_ar(x)), O.OpsAND{}, sy_src0(x, u), sy_src0(x, i))
                 sy_tri_f(sy_now(&2, Bool, w0 =>
                 +i = sy_src1(x, u)
                 Bool.and(Bool.and(sy_is_op(x, u, O.OpsWHERE{}), sy_nsrc_is(x, u, 3)),
                 Bool.and(Bool.and(sy_is_op(x, i, O.OpsWHERE{}), sy_nsrc_is(x, i, 3)),
                 p_same(sy_src2(x, i), sy_src2(x, u))))),
                 Some{mint_where(n, O.Found.i(n), sy_src1(x, i), sy_src2(x, i))}))
    case 89:
             +i = sy_src2(x, u)
             +o = mint_bin(mint_ar(sy_ar(x)), O.OpsOR{}, sy_src0(x, u), sy_src0(x, i))
             sy_tri_f(sy_now(&2, Bool, w0 =>
                          +i = sy_src2(x, u)
                          Bool.and(Bool.and(sy_is_op(x, u, O.OpsWHERE{}), sy_nsrc_is(x, u, 3)),
                          Bool.and(Bool.and(sy_is_op(x, i, O.OpsWHERE{}), sy_nsrc_is(x, i, 3)),
                          p_same(sy_src1(x, u), sy_src1(x, i))))),
               Some{mint_where(o, O.Found.i(o), sy_src1(x, u), sy_src2(x, i))})
    case 90: sy_tri_f(sy_now(&2, Bool, w0 =>
                          +a = sy_src0(x, u)
                          +b = sy_src1(x, u)
                          Bool.and(Bool.and(O.GroupOp.binary(sy_op(x, u)), sy_nsrc_is(x, u, 2)),
                          Bool.and(Bool.and(Bool.and(sy_is_op(x, a, O.OpsWHERE{}), sy_nsrc_is(x, a, 3)), Bool.and(sy_is_op(x, b, O.OpsWHERE{}), sy_nsrc_is(x, b, 3))),
                          Bool.and(p_same(sy_src0(x, a), sy_src0(x, b)), Bool.or(Bool.and(sy_is_const(x, (sy_src1(x, a))), sy_is_const(x, (sy_src1(x, b)))), Bool.and(sy_is_const(x, (sy_src2(x, a))), sy_is_const(x, (sy_src2(x, b))))))))), sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                                         +a = sy_src0(x, u)
                                                                                                         +b = sy_src1(x, u)
                                                                                                         +l = mint_bin(mint_ar(sy_ar(x)), sy_op(x, u), sy_src1(x, a), sy_src1(x, b))
                                                                                                         +r = mint_bin(l, sy_op(x, u), sy_src2(x, a), sy_src2(x, b))
                                                                                                         +w = mint_where(r, sy_src0(x, a), O.Found.i(l), O.Found.i(r))
                                                                                                         H.if_lazy(&1, Maybe<&1, O.Found>, (sy_now(&2, Bool, w0 =>
                                                                                                                                                +fd: F.Folded = F.folded(O.Found.ar(w))
                                                                                                                                                +bt = F.mm.sweep(F.Folded.ar(fd), F.Folded.t(fd))
                                                                                                                                                +dt = sy_dt1(fd, (O.Found.i(w)))
                                                                                                                                                Bool.and(H.when_some(&2, &2, O.Const, Bool, (H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, (O.Found.i(w)))))), w0 =>
                                                                                                                                                                                                 +b = w0
                                                                                                                                                                                                 Some{sym_248.bc(b)}, None{})), w0 =>
                                                                                                                                                             +c = w0
                                                                                                                                                             sym_248.fitc(c, dt), False{}),
                                                                                                                                                H.when_some(&2, &2, O.Const, Bool, (H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, (O.Found.i(w)))))), w0 =>
                                                                                                                                                                                        +b = w0
                                                                                                                                                                                        Some{sym_248.bc(b)}, None{})), w0 =>
                                                                                                                                                    +c = w0
                                                                                                                                                    sym_248.fitc(c, dt), False{})))), w0 => Some{(w)}, w0 => None{})))
    case 91: sy_tri_f(sy_now(&2, Bool, w0 =>
                          +w1 = sy_now(&2, U32, w0 =>
                                    +i = Bool.pick(U32, p_add2(x, sy_src0(x, u)), sy_src0(x, u), sy_src1(x, u))
                                    Bool.pick(U32, Bool.and(sy_is_op(x, (sy_src0(x, i)), O.OpsWHERE{}), sy_nsrc_is(x, (sy_src0(x, i)), 3)), sy_src0(x, i), sy_src1(x, i)))
                          +w2 = Bool.pick(U32, p_add2(x, sy_src0(x, u)), sy_src1(x, u), sy_src0(x, u))
                          Bool.and(Bool.and(sy_is_op(x, u, O.OpsADD{}), sy_nsrc_is(x, u, 2)),
                          Bool.and(Bool.and(p_add2(x, Bool.pick(U32, p_add2(x, sy_src0(x, u)), sy_src0(x, u), sy_src1(x, u))), Bool.and(sy_is_op(x, w1, O.OpsWHERE{}), sy_nsrc_is(x, w1, 3))),
                          Bool.and(Bool.and(sy_is_op(x, w2, O.OpsWHERE{}), sy_nsrc_is(x, w2, 3)),
                          Bool.and(p_same(sy_src0(x, w1), sy_src0(x, w2)), Bool.or(Bool.and(sy_is_const(x, (sy_src1(x, w1))), sy_is_const(x, (sy_src1(x, w2)))), Bool.and(sy_is_const(x, (sy_src2(x, w1))), sy_is_const(x, (sy_src2(x, w2)))))))))), sy_now(&1, Maybe<&1, O.Found>, w3 =>
                                                                                                                                                                                                                                                         +w1 = sy_now(&2, U32, w0 =>
                                                                                                                                                                                                                                                                   +i = Bool.pick(U32, p_add2(x, sy_src0(x, u)), sy_src0(x, u), sy_src1(x, u))
                                                                                                                                                                                                                                                                   Bool.pick(U32, Bool.and(sy_is_op(x, (sy_src0(x, i)), O.OpsWHERE{}), sy_nsrc_is(x, (sy_src0(x, i)), 3)), sy_src0(x, i), sy_src1(x, i)))
                                                                                                                                                                                                                                                         +w2 = Bool.pick(U32, p_add2(x, sy_src0(x, u)), sy_src1(x, u), sy_src0(x, u))
                                                                                                                                                                                                                                                         +l = mint_bin(mint_ar(sy_ar(x)), O.OpsADD{}, sy_src1(x, w1), sy_src1(x, w2))
                                                                                                                                                                                                                                                         +r = mint_bin(l, O.OpsADD{}, sy_src2(x, w1), sy_src2(x, w2))
                                                                                                                                                                                                                                                         +c = mint_where(r, sy_src0(x, w1), O.Found.i(l), O.Found.i(r))
                                                                                                                                                                                                                                                         Some{mint_bin(c, O.OpsADD{}, sy_now(&2, U32, w0 =>
                                                                                                                                                                                                                                                         +i = Bool.pick(U32, p_add2(x, sy_src0(x, u)), sy_src0(x, u), sy_src1(x, u))
                                                                                                                                                                                                                                                         Bool.pick(U32, Bool.and(sy_is_op(x, (sy_src0(x, i)), O.OpsWHERE{}), sy_nsrc_is(x, (sy_src0(x, i)), 3)), sy_src1(x, i), sy_src0(x, i))), O.Found.i(c))}))
    case 92:
             +a = Bool.pick(U32, Bool.and(Bool.and(Bool.and(sy_is_op(x, (sy_src0((x), (u))), O.OpsWHERE{}), sy_nsrc_is(x, (sy_src0((x), (u))), 3)), Bool.and(sy_is_op(x, (sy_src1((x), (u))), O.OpsWHERE{}), sy_nsrc_is(x, (sy_src1((x), (u))), 3))), Bool.and(p_same(sy_src0(x, (sy_src0((x), (u)))), sy_src0(x, (sy_src1((x), (u))))), Bool.and(p_is_const_0(x, sy_src2(x, (sy_src0((x), (u))))), p_is_const_0(x, sy_src1(x, (sy_src1((x), (u)))))))), sy_src0((x), (u)), sy_src1((x), (u)))
             sy_tri_f(sy_now(&2, Bool, w0 =>
                          +a = sy_src0(x, u)
                          +b = sy_src1(x, u)
                          Bool.and(Bool.and(sy_is_op(x, u, O.OpsADD{}), sy_nsrc_is(x, u, 2)),
                          Bool.or(Bool.and(Bool.and(Bool.and(sy_is_op(x, a, O.OpsWHERE{}), sy_nsrc_is(x, a, 3)), Bool.and(sy_is_op(x, b, O.OpsWHERE{}), sy_nsrc_is(x, b, 3))), Bool.and(p_same(sy_src0(x, a), sy_src0(x, b)), Bool.and(p_is_const_0(x, sy_src2(x, a)), p_is_const_0(x, sy_src1(x, b))))), Bool.and(Bool.and(Bool.and(sy_is_op(x, b, O.OpsWHERE{}), sy_nsrc_is(x, b, 3)), Bool.and(sy_is_op(x, a, O.OpsWHERE{}), sy_nsrc_is(x, a, 3))), Bool.and(p_same(sy_src0(x, b), sy_src0(x, a)), Bool.and(p_is_const_0(x, sy_src2(x, b)), p_is_const_0(x, sy_src1(x, a)))))))),
               Some{mint_where(mint_ar(sy_ar(x)), sy_src0(x, a), sy_src1(x, a), sy_src2(x, Bool.pick(U32, Bool.and(Bool.and(Bool.and(sy_is_op(x, (sy_src0((x), (u))), O.OpsWHERE{}), sy_nsrc_is(x, (sy_src0((x), (u))), 3)), Bool.and(sy_is_op(x, (sy_src1((x), (u))), O.OpsWHERE{}), sy_nsrc_is(x, (sy_src1((x), (u))), 3))), Bool.and(p_same(sy_src0(x, (sy_src0((x), (u)))), sy_src0(x, (sy_src1((x), (u))))), Bool.and(p_is_const_0(x, sy_src2(x, (sy_src0((x), (u))))), p_is_const_0(x, sy_src1(x, (sy_src1((x), (u)))))))), sy_src1((x), (u)), sy_src0((x), (u)))))})
    case 93:
             +ar = F.Folded.ar(x)
             +bt = F.mm.sweep(F.Folded.ar(x), F.Folded.t(x))
             sy_tri_f(Bool.and(Bool.and(op_274(sy_op(x, u)), Bool.not(O.eq_dt(sy_dt1(x, u), S.void()))), sy_now(&2, Bool, w1 =>
                                                                                                             H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get((sym_280.bt(x)), u)))), w0 =>
                                                                                                             +a = w0
                                                                                                             H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get((sym_280.bt(x)), u)))), w0 =>
                                                                                                             +b = w0
                                                                                                             F.bnd.eq(a, b), False{}), False{}))),
               mint_const_v(H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, u)))), w0 =>
                                +b = w0
                                bnd_const(b), None{}), mint_ar(ar), sy_dt1(x, u)))
    case 94: sy_now(&1, Maybe<&1, O.Found>, w0 =>
                 +ar = F.Folded.ar(x)
                 +bt = F.mm.sweep(F.Folded.ar(x), F.Folded.t(x))
                 sy_tri_f(sy_pat_ge((x), (u), O.OpsRANGE{}, 1, Bool.and(Bool.or(sy_is_const((x), (sy_src0((x), (u)))), is_cast_const((x), (sy_src0((x), (u))))), sy_now(&2, Bool, w1 =>
                                                                                                                                                                     H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get((sym_280.bt(x)), u)))), w0 =>
                                                                                                                                                                     +a = w0
                                                                                                                                                                     H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get((sym_280.bt(x)), u)))), w0 =>
                                                                                                                                                                     +b = w0
                                                                                                                                                                     F.bnd.eq(a, b), False{}), False{})))), mint_const_v(H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, u)))), w0 =>
                                                                                                                                                                                                                                      +b = w0
                                                                                                                                                                                                                                      bnd_const(b), None{}), mint_ar(ar), sy_dt1(x, u))))
    case 95:
             +c = sy_src0(x, u)
             sy_tri_f(sy_now(&2, Bool, w0 =>
                          +c = sy_src0(x, u)
                          Bool.and(Bool.and(sy_is_op(x, u, O.OpsWHERE{}), sy_nsrc_is(x, u, 3)),
                          Bool.and(Bool.and(sy_is_op(x, c, O.OpsCMPLT{}), sy_nsrc_is(x, c, 2)),
                          Bool.and(sy_is_const(x, sy_src0(x, c)),
                          Bool.and(p_same(sy_src1(x, c), sy_src1(x, u)),
                          Bool.and(sy_is_const(x, sy_src2(x, u)),
                          p_consteq(x, sy_src0(x, c), sy_src2(x, u)))))))),
               Some{mint_bin(mint_ar(sy_ar(x)), O.OpsMAX{}, sy_src0(x, c), sy_src1(x, c))})
    case 96: sy_now(&1, Maybe<&1, O.Found>, w1 =>
                 +c = sy_src0(x, u)
                 sy_tri_f(sy_now(&2, Bool, w0 =>
                 +c = sy_src0(x, u)
                 Bool.and(Bool.and(sy_is_op(x, u, O.OpsWHERE{}), sy_nsrc_is(x, u, 3)),
                 Bool.and(Bool.and(sy_is_op(x, c, O.OpsCMPLT{}), sy_nsrc_is(x, c, 2)),
                 Bool.and(p_same(sy_src0(x, c), sy_src2(x, u)),
                 Bool.and(sy_is_const(x, sy_src1(x, c)),
                 Bool.and(sy_is_const(x, sy_src1(x, u)),
                 p_consteq(x, sy_src1(x, c), sy_src1(x, u)))))))),
                 Some{mint_bin(mint_ar(sy_ar(x)), O.OpsMAX{}, sy_src0(x, c), sy_src1(x, c))}))
    case 43: sy_tri_f(Bool.and(sy_now(&2, Bool, w0 =>
                                   +op = sy_op(x, u)
                                   +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), op), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                   Bool.and(Bool.and(assoc_op(op), sy_nsrc_is(x, u, 2)),
                                   Bool.and(Bool.and(Bool.and(O.eq_op(sy_op(x, i), op), sy_nsrc_is(x, i, 2)), Sw.ok(p_const(x, i))), sy_is_const(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))), sy_now(&2, Bool, w1 =>
                                                                                                                 +op = sy_op(x, u)
                                                                                                                 +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), op), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                                                 H.when_some(&1, &2, H.I64, Bool, (sym_284.gk(H.if_lazy(&1, Maybe<&1, O.Const>, (True{}), w0 => sy_trunc((S.weakint()), sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(op), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), sy_is_invalid_c(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_fits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(S.weakint()), op, I3{2, ci_bits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_bits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), opr_f(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i))))))}}, exec_alu_f32.unary(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), 0.0), exec_alu_f32.arith(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))))))), None{}))))), w0 => (Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(op), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), sy_is_invalid_c(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_fits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(S.weakint()), op, I3{2, ci_bits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_bits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), opr_f(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i))))))}}, exec_alu_f32.unary(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), 0.0), exec_alu_f32.arith(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))))))), None{}))))))), w0 =>
                                                                                                                 +s = w0
                                                                                                                 fits((sy_dt1(x, sym_284.v(x, i))), s), False{}))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                       +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                                                                       +k = mint_bin(mint_ar(sy_ar(x)), sy_op(x, u), sym_284.c(x, i), Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))
                                                                                                                                       Some{mint_bin(k, sy_op(x, u), sym_284.v(x, i), O.Found.i(k))}))
    case 44: sy_tri_f(Bool.and(sy_now(&2, Bool, w0 =>
                                   +op = sy_op(x, u)
                                   +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), op), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                   Bool.and(Bool.and(assoc_op(op), sy_nsrc_is(x, u, 2)),
                                   Bool.and(Bool.and(Bool.and(O.eq_op(sy_op(x, i), op), sy_nsrc_is(x, i, 2)), Sw.ok(p_const(x, i))), sy_is_const(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))), sy_now(&2, Bool, w1 =>
                                                                                                                 +op = sy_op(x, u)
                                                                                                                 +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), op), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                                                 H.when_some(&1, &2, H.I64, Bool, (sym_284.gk(H.if_lazy(&1, Maybe<&1, O.Const>, (True{}), w0 => sy_trunc((S.weakint()), sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(op), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), sy_is_invalid_c(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_fits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(S.weakint()), op, I3{2, ci_bits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_bits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), opr_f(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i))))))}}, exec_alu_f32.unary(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), 0.0), exec_alu_f32.arith(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))))))), None{}))))), w0 => (Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(op), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), sy_is_invalid_c(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_fits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(S.weakint()), op, I3{2, ci_bits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_bits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), opr_f(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i))))))}}, exec_alu_f32.unary(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), 0.0), exec_alu_f32.arith(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))))))), None{}))))))), w0 =>
                                                                                                                 +s = w0
                                                                                                                 fits((sy_dt1(x, sym_284.v(x, i))), s), False{}))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                       +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                                                                       +k = mint_bin(mint_ar(sy_ar(x)), sy_op(x, u), sym_284.c(x, i), Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))
                                                                                                                                       Some{mint_bin(k, sy_op(x, u), sym_284.v(x, i), O.Found.i(k))}))
    case 45: sy_tri_f(Bool.and(sy_now(&2, Bool, w0 =>
                                   +op = sy_op(x, u)
                                   +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), op), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                   Bool.and(Bool.and(assoc_op(op), sy_nsrc_is(x, u, 2)),
                                   Bool.and(Bool.and(Bool.and(O.eq_op(sy_op(x, i), op), sy_nsrc_is(x, i, 2)), Sw.ok(p_const(x, i))), sy_is_const(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))), sy_now(&2, Bool, w1 =>
                                                                                                                 +op = sy_op(x, u)
                                                                                                                 +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), op), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                                                 H.when_some(&1, &2, H.I64, Bool, (sym_284.gk(H.if_lazy(&1, Maybe<&1, O.Const>, (True{}), w0 => sy_trunc((S.weakint()), sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(op), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), sy_is_invalid_c(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_fits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(S.weakint()), op, I3{2, ci_bits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_bits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), opr_f(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i))))))}}, exec_alu_f32.unary(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), 0.0), exec_alu_f32.arith(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))))))), None{}))))), w0 => (Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(op), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), sy_is_invalid_c(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_fits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(S.weakint()), op, I3{2, ci_bits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_bits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), opr_f(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i))))))}}, exec_alu_f32.unary(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), 0.0), exec_alu_f32.arith(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))))))), None{}))))))), w0 =>
                                                                                                                 +s = w0
                                                                                                                 fits((sy_dt1(x, sym_284.v(x, i))), s), False{}))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                       +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                                                                       +k = mint_bin(mint_ar(sy_ar(x)), sy_op(x, u), sym_284.c(x, i), Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))
                                                                                                                                       Some{mint_bin(k, sy_op(x, u), sym_284.v(x, i), O.Found.i(k))}))
    case 46: sy_tri_f(Bool.and(sy_now(&2, Bool, w0 =>
                                   +op = sy_op(x, u)
                                   +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), op), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                   Bool.and(Bool.and(assoc_op(op), sy_nsrc_is(x, u, 2)),
                                   Bool.and(Bool.and(Bool.and(O.eq_op(sy_op(x, i), op), sy_nsrc_is(x, i, 2)), Sw.ok(p_const(x, i))), sy_is_const(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))), sy_now(&2, Bool, w1 =>
                                                                                                                 +op = sy_op(x, u)
                                                                                                                 +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), op), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                                                 H.when_some(&1, &2, H.I64, Bool, (sym_284.gk(H.if_lazy(&1, Maybe<&1, O.Const>, (True{}), w0 => sy_trunc((S.weakint()), sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(op), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), sy_is_invalid_c(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_fits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(S.weakint()), op, I3{2, ci_bits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_bits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), opr_f(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i))))))}}, exec_alu_f32.unary(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), 0.0), exec_alu_f32.arith(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))))))), None{}))))), w0 => (Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(op), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), sy_is_invalid_c(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_fits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(S.weakint()), op, I3{2, ci_bits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_bits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), opr_f(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i))))))}}, exec_alu_f32.unary(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), 0.0), exec_alu_f32.arith(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))))))), None{}))))))), w0 =>
                                                                                                                 +s = w0
                                                                                                                 fits((sy_dt1(x, sym_284.v(x, i))), s), False{}))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                       +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                                                                       +k = mint_bin(mint_ar(sy_ar(x)), sy_op(x, u), sym_284.c(x, i), Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))
                                                                                                                                       Some{mint_bin(k, sy_op(x, u), sym_284.v(x, i), O.Found.i(k))}))
    case 47: sy_tri_f(Bool.and(sy_now(&2, Bool, w0 =>
                                   +op = sy_op(x, u)
                                   +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), op), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                   Bool.and(Bool.and(assoc_op(op), sy_nsrc_is(x, u, 2)),
                                   Bool.and(Bool.and(Bool.and(O.eq_op(sy_op(x, i), op), sy_nsrc_is(x, i, 2)), Sw.ok(p_const(x, i))), sy_is_const(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))), sy_now(&2, Bool, w1 =>
                                                                                                                 +op = sy_op(x, u)
                                                                                                                 +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), op), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                                                 H.when_some(&1, &2, H.I64, Bool, (sym_284.gk(H.if_lazy(&1, Maybe<&1, O.Const>, (True{}), w0 => sy_trunc((S.weakint()), sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(op), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), sy_is_invalid_c(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_fits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(S.weakint()), op, I3{2, ci_bits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_bits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), opr_f(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i))))))}}, exec_alu_f32.unary(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), 0.0), exec_alu_f32.arith(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))))))), None{}))))), w0 => (Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(op), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), sy_is_invalid_c(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_fits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(S.weakint()), op, I3{2, ci_bits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_bits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), opr_f(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i))))))}}, exec_alu_f32.unary(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), 0.0), exec_alu_f32.arith(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))))))), None{}))))))), w0 =>
                                                                                                                 +s = w0
                                                                                                                 fits((sy_dt1(x, sym_284.v(x, i))), s), False{}))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                       +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                                                                       +k = mint_bin(mint_ar(sy_ar(x)), sy_op(x, u), sym_284.c(x, i), Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))
                                                                                                                                       Some{mint_bin(k, sy_op(x, u), sym_284.v(x, i), O.Found.i(k))}))
    case 48: sy_tri_f(Bool.and(sy_now(&2, Bool, w0 =>
                                   +op = sy_op(x, u)
                                   +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), op), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                   Bool.and(Bool.and(assoc_op(op), sy_nsrc_is(x, u, 2)),
                                   Bool.and(Bool.and(Bool.and(O.eq_op(sy_op(x, i), op), sy_nsrc_is(x, i, 2)), Sw.ok(p_const(x, i))), sy_is_const(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))), sy_now(&2, Bool, w1 =>
                                                                                                                 +op = sy_op(x, u)
                                                                                                                 +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), op), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                                                 H.when_some(&1, &2, H.I64, Bool, (sym_284.gk(H.if_lazy(&1, Maybe<&1, O.Const>, (True{}), w0 => sy_trunc((S.weakint()), sy_maybe_c(Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(op), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), sy_is_invalid_c(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_fits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(S.weakint()), op, I3{2, ci_bits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_bits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), opr_f(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i))))))}}, exec_alu_f32.unary(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), 0.0), exec_alu_f32.arith(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))))))), None{}))))), w0 => (Bool.pick(Maybe<&1, O.Const>, (Bool.and(O.GroupOp.binary(op), Bool.or(sy_is_invalid_c(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), sy_is_invalid_c(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))))))), Some{O.CInvalid{}}, Bool.pick(Maybe<&1, O.Const>, (Bool.and(ci_fits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_fits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (exec_alu_i32(S.Dt.is_unsigned(S.weakint()), op, I3{2, ci_bits(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), ci_bits(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))), 0})), Bool.pick(Maybe<&1, O.Const>, (Bool.and(opr_f(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))), opr_f(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), (Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 1), Bool.pick(Maybe<&1, O.Const>, O.eq_op(op, O.OpsNEG{}), Some{O.CFloat{F32.neg(Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i))))))}}, exec_alu_f32.unary(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))))), Bool.pick(Maybe<&1, O.Const>, U32.is_eq(2, 3), exec_alu_f32.tern(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))), 0.0), exec_alu_f32.arith(op, (Opr.f(opr(sy_maybe_c2(sy_val(x, sym_284.c(x, i)))))), (Opr.f(opr(sy_maybe_c2(sy_val(x, Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u))))))))))), None{}))))))), w0 =>
                                                                                                                 +s = w0
                                                                                                                 fits((sy_dt1(x, sym_284.v(x, i))), s), False{}))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                       +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                                                                       +k = mint_bin(mint_ar(sy_ar(x)), sy_op(x, u), sym_284.c(x, i), Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src1(x, u), sy_src0(x, u)))
                                                                                                                                       Some{mint_bin(k, sy_op(x, u), sym_284.v(x, i), O.Found.i(k))}))
    case 98: sy_tri_f(sy_now(&2, Bool, w0 =>
                          +i = sy_src0(x, u)
                          Bool.and(Bool.and(sy_is_op(x, u, O.OpsDIV{}), sy_nsrc_is(x, u, 2)),
                          Bool.and(sy_is_const(x, sy_src1(x, u)),
                          Bool.and(Bool.and(Bool.not(p_const_neg(x, (sy_src1(x, u)))), Bool.not(p_is_const_0(x, (sy_src1(x, u))))),
                          Bool.and(Bool.and(sy_is_op(x, i, O.OpsDIV{}), sy_nsrc_is(x, i, 2)),
                          sy_is_const(x, sy_src1(x, i))))))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                  +i = sy_src0(x, u)
                                                                  +m = mint_bin(mint_ar(sy_ar(x)), O.OpsMUL{}, sy_src1(x, i), sy_src1(x, u))
                                                                  Some{mint_bin(m, O.OpsDIV{}, sy_src0(x, i), O.Found.i(m))}))
    case 99: sy_tri_f(sy_now(&2, Bool, w0 =>
                          +a = sy_src0(x, u)
                          Bool.and(Bool.and(sy_is_op(x, u, O.OpsCMPLT{}), sy_nsrc_is(x, u, 2)),
                          Bool.and(sy_is_const(x, sy_src1(x, u)),
                          Bool.and(Bool.and(sy_is_op(x, a, O.OpsADD{}), sy_nsrc_is(x, a, 2)),
                          Bool.and(sy_is_const(x, sy_src0(x, a)), p_intish(x, sy_src1(x, a))))))), sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                                       +a = sy_src0(x, u)
                                                                                                       H.if_lazy(&1, Maybe<&1, O.Found>, (H.when_some(&1, &2, H.I64, Bool, (sym_290.sub(sym_290.cv(sy_val(x, sy_src1(x, u))),
                                                                                                       sym_290.cv(sy_val(x, sy_src0(x, a))))), w0 =>
                                                                                                       +v = w0
                                                                                                       fits((sy_dt1(x, sy_src1(x, a))), v), False{})), w0 => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_like(mint_ar(sy_ar(x)), x, sy_src0(x, a), O.CInt{H.i64_of_i32(4294967295)})), w0 =>
                                                                                                       +n = w0
                                                                                                       +d = mint_bin(n, O.OpsMUL{}, sy_src0(x, a), O.Found.i(n))
                                                                                                       +s = mint_bin(d, O.OpsADD{}, sy_src1(x, u), O.Found.i(d))
                                                                                                       Some{mint_bin(s, O.OpsCMPLT{}, sy_src1(x, a), O.Found.i(s))}, None{}), w0 => None{})))
    case 100: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +i = sy_src0(x, u)
                           +d = sy_src1(x, i)
                           Bool.and(Bool.and(sy_is_op(x, u, O.OpsCMPLT{}), sy_nsrc_is(x, u, 2)),
                           Bool.and(sy_is_cint(sy_val(x, sy_src1(x, u))),
                           Bool.and(Bool.and(sy_is_op(x, i, O.OpsDIV{}), sy_nsrc_is(x, i, 2)),
                           Bool.and(sy_is_cint(sy_val(x, d)), Bool.not(p_is_const_0(x, d))))))), sym_292.c(sy_val((x), sy_src1((x), (u))), (x), (u)))
    case 101: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                           Bool.and(Bool.and(sy_nsrc_is(x, u, 2), Bool.and(Bool.and(O.eq_op(sy_op(x, i), (sy_op(x, u))), sy_nsrc_is(x, i, 2)), Sw.ok(p_const(x, i)))),
                           Bool.not(sy_is_const(x, Bool.pick(U32, U32.is_eq(i, sy_src0(x, u)), sy_src1(x, u), sy_src0(x, u)))))), sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                   +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                   +s = mint_bin(mint_ar(sy_ar(x)), sy_op(x, u), sym_284.v(x, i), Bool.pick(U32, U32.is_eq(i, sy_src0(x, u)), sy_src1(x, u), sy_src0(x, u)))
                                                                                   H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(Bool.or(O.eq_op(sy_op(x, u), O.OpsADD{}), Bool.or(dt_in(DTS_INTWEAK(), sy_dt1(x, sym_284.v(x, i))), p_is_const_neg1(x, sym_284.c(x, i)))), sy_now(&2, Bool, w0 =>
                                                                                   +bt = sym_280.bt(F.folded(O.Found.ar(s)))
                                                                                   +dt = sy_dt1(F.folded(O.Found.ar(s)), (O.Found.i(s)))
                                                                                   Bool.and(H.when_some(&2, &2, O.Const, Bool, (H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, (O.Found.i(s)))))), w0 =>
                                                                                                                                    +b = w0
                                                                                                                                    bnd_const(b), None{})), w0 =>
                                                                                   +c = w0
                                                                                   sym_295.fitc(c, dt), False{}),
                                                                                   H.when_some(&2, &2, O.Const, Bool, (H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, (O.Found.i(s)))))), w0 =>
                                                                                                                           +b = w0
                                                                                                                           bnd_const(b), None{})), w0 =>
                                                                                   +c = w0
                                                                                   sym_295.fitc(c, dt), False{}))))), w0 => Some{mint_bin((s), sy_op((x), (u)), O.Found.i(s), sym_284.c((x), (i)))}, w0 => None{})))
    case 102: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                           Bool.and(Bool.and(sy_nsrc_is(x, u, 2), Bool.and(Bool.and(O.eq_op(sy_op(x, i), (sy_op(x, u))), sy_nsrc_is(x, i, 2)), Sw.ok(p_const(x, i)))),
                           Bool.not(sy_is_const(x, Bool.pick(U32, U32.is_eq(i, sy_src0(x, u)), sy_src1(x, u), sy_src0(x, u)))))), sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                   +i = Bool.pick(U32, Bool.and(Bool.and(O.eq_op(sy_op(x, (sy_src0(x, u))), (sy_op(x, u))), sy_nsrc_is(x, (sy_src0(x, u)), 2)), Sw.ok(p_const(x, (sy_src0(x, u))))), sy_src0(x, u), sy_src1(x, u))
                                                                                   +s = mint_bin(mint_ar(sy_ar(x)), sy_op(x, u), sym_284.v(x, i), Bool.pick(U32, U32.is_eq(i, sy_src0(x, u)), sy_src1(x, u), sy_src0(x, u)))
                                                                                   H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(Bool.or(O.eq_op(sy_op(x, u), O.OpsADD{}), Bool.or(dt_in(DTS_INTWEAK(), sy_dt1(x, sym_284.v(x, i))), p_is_const_neg1(x, sym_284.c(x, i)))), sy_now(&2, Bool, w0 =>
                                                                                   +bt = sym_280.bt(F.folded(O.Found.ar(s)))
                                                                                   +dt = sy_dt1(F.folded(O.Found.ar(s)), (O.Found.i(s)))
                                                                                   Bool.and(H.when_some(&2, &2, O.Const, Bool, (H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, (O.Found.i(s)))))), w0 =>
                                                                                                                                    +b = w0
                                                                                                                                    bnd_const(b), None{})), w0 =>
                                                                                   +c = w0
                                                                                   sym_295.fitc(c, dt), False{}),
                                                                                   H.when_some(&2, &2, O.Const, Bool, (H.when_some(&2, &2, F.Bnd, Maybe<&2, O.Const>, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, (O.Found.i(s)))))), w0 =>
                                                                                                                           +b = w0
                                                                                                                           bnd_const(b), None{})), w0 =>
                                                                                   +c = w0
                                                                                   sym_295.fitc(c, dt), False{}))))), w0 => Some{mint_bin((s), sy_op((x), (u)), O.Found.i(s), sym_284.c((x), (i)))}, w0 => None{})))
    case 103: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsCMPLT{}, 2, Bool.and(dt_intweak(sy_dt1(((x)), sy_src0(((x)), ((u))))), sy_is_const(((x)), sy_src1(((x)), ((u)))))), sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                                                                                                            +ar = sy_ar(x)
                                                                                                                                                                            +l = lt299.scan(O.UOp.split_uop(O.Arena.budget(ar), ar, sy_src0(x, u), O.OpsADD{}), ar, sym_280.bt(x),
                                                                                                                                                                            Lt{H.i64_zero(), H.i64_zero(), H.i64_zero(), True{}, Nil{}, Nil{}})
                                                                                                                                                                            H.if_lazy(&1, Maybe<&1, O.Found>, (sy_now(&2, Bool, w0 =>
                                                                                                                                                                            +d = Lt.g(l)
                                                                                                                                                                            Bool.and(Bool.and(Lt.ok(l), Cmp.is_gt(H.i64_cmp((d), H.i64_of_i32(1)))),
                                                                                                                                                                            Cmp.is_eq(H.i64_cmp(ceil_i64(H.i64_sub((cval(ar, sy_src1(x, u))), Lt.lo(l)), d), ceil_i64(H.i64_sub((cval(ar, sy_src1(x, u))), Lt.hi(l)), d)))))), w0 =>
                                                                                                                                                                            +d = Lt.g(l)
                                                                                                                                                                            +b = lt299.bu(Lt.ns(l), d, ar, Bu{Nil{}, mint_ar(ar)})
                                                                                                                                                                            sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                                                            +k = O.UOp.new(O.Found.ar(Ad.f(lt299.adds(Bu.us(b), Ad{False{}, 0, Bu.f(b)}))), O.OpsCONST{}, Nil{}, O.APy{O.CInt{(ceil_i64(H.i64_sub((cval(ar, sy_src1(x, u))), Lt.lo(l)), d))}}, O.TNone{})
                                                                                                                                                                            Some{O.UOp.new(O.Found.ar(k), O.OpsCMPLT{}, [Ad.i(lt299.adds(Bu.us(b), Ad{False{}, 0, Bu.f(b)})), O.Found.i(k)], O.ANone{}, O.TNone{})}), w0 => None{})))
    case 104: sy_now(&1, Maybe<&1, O.Found>, w1 =>
                  +a = sy_src0(x, u)
                  sy_tri_f(sy_now(&2, Bool, w0 =>
                  +a = sy_src0(x, u)
                  +b = sy_src1(x, u)
                  Bool.and(Bool.and(sy_is_op(x, u, O.OpsCMPLT{}), sy_nsrc_is(x, u, 2)),
                  Bool.and(Bool.and(Bool.and(sy_is_op(x, a, O.OpsMUL{}), sy_nsrc_is(x, a, 2)), p_is_const_neg1(x, Sw.a(p_const(x, a)))), Bool.and(Bool.and(sy_is_op(x, b, O.OpsMUL{}), sy_nsrc_is(x, b, 2)), p_is_const_neg1(x, Sw.a(p_const(x, b))))))),
                  Some{mint_bin(mint_ar(sy_ar(x)), O.OpsCMPLT{}, p_mul_neg1.v(x, sy_src1(x, u)), p_mul_neg1.v(x, a))}))
    case 105: sym_316c.mk(Bool.pick(Maybe<&1, H.I64>, Bool.and(Bool.and(sy_is_op(((x)), ((u)), O.OpsCMPLT{}), sy_nsrc_is(((x)), ((u)), 2)), Bool.and(Bool.and(Bool.and(sy_is_op(x, (sy_src0((x), (u))), O.OpsMUL{}), sy_nsrc_is(x, (sy_src0((x), (u))), 2)), p_is_const_neg1(x, Sw.a(p_const(x, (sy_src0((x), (u))))))), Sw.ok(p_const(((x)), ((u)))))), sym_316c.iv(sy_val((x), sy_src1((x), (u)))), None{}), (x), (u))
    case 106: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +l = sy_src0(x, u)
                           Bool.and(Bool.and(sy_is_op(x, u, O.OpsCMPEQ{}), sy_nsrc_is(x, u, 2)),
                           Bool.and(Bool.and(sy_is_op(x, l, O.OpsCMPLT{}), sy_nsrc_is(x, l, 2)),
                           Bool.and(p_intweak(x, sy_src0(x, l)), p_is_const_false(x, sy_src1(x, u)))))), sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                                             +l = sy_src0(x, u)
                                                                                                             +ts = O.UOp.split_uop(U32.to_nat(O.Arena.n(F.Folded.ar(x))), F.Folded.ar(x), sy_src0(x, l), O.OpsADD{})
                                                                                                             H.if_lazy(&1, Maybe<&1, O.Found>, (sym_302.chg(ts, x, False{})), w0 => H.when_some(&2, &1, List<&2, U32>, Maybe<&1, O.Found>, (sym_302.vals(ts, x, sym_280.bt(x), None{})), w0 =>
                                                                                                             +ts = w0
                                                                                                             H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (sym_302.adds(ts, mint_ar(F.Folded.ar(x)), None{})), w0 =>
                                                                                                             +s = w0
                                                                                                             H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_cst_dt(s, Bool.pick(S.Dt, O.eq_dt(sy_dt1(x, (O.Found.i(s))), S.void()), S.weakint(), sy_dt1(x, (O.Found.i(s)))), O.CInt{H.i64_of_i32(1)})), w0 =>
                                                                                                             +c = w0
                                                                                                             +lt = mint_bin(c, O.OpsCMPLT{}, O.Found.i(s), O.Found.i(c))
                                                                                                             H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_cst_dt(lt, S.boolean(), O.CBool{False{}})), w0 =>
                                                                                                             +c = w0
                                                                                                             Some{mint_bin(c, O.OpsCMPEQ{}, O.Found.i(lt), O.Found.i(c))}, None{}), None{}), None{}), None{}), w0 => None{})))
    case 108:
              sy_tri_f(sy_now(&2, Bool, w0 =>
                           +r = sy_src0(x, u)
                           Bool.and(Bool.and(sy_is_op(x, u, O.OpsDIV{}), sy_nsrc_is(x, u, 2)),
                           Bool.and(p_range_of(x, r, sy_src1(x, u)), p_same(sy_src0(x, r), sy_src1(x, u))))),
                mint_const_like(mint_ar(sy_ar(x)), x, sy_src0(x, u), O.CInt{H.i64_of_i32(0)}))
    case 109: sy_now(&1, Maybe<&1, O.Found>, w1 =>
                  +v = sy_src0(x, sy_src0(x, u))
                  sy_tri_f(sy_now(&2, Bool, w0 =>
                  +i = sy_src0(x, u)
                  Bool.and(Bool.and(sy_is_op(x, u, O.OpsCAST{}), sy_nsrc_is(x, u, 1)),
                  Bool.and(Bool.and(sy_is_op(x, i, O.OpsCAST{}), sy_nsrc_is(x, i, 1)),
                  D.can_lossless_cast(sy_dt1(x, sy_src0(x, i)), sy_dt1(x, i))))),
                  Bool.pick(Maybe<&1, O.Found>, O.eq_dt(sy_dt1(x, v), sy_dt1(x, u)),
                  Some{O.Found{sy_ar(x), v}},
                  Some{mint_cast(mint_ar(sy_ar(x)), v, sy_dt1(x, u))})))
    case 110: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +a = sy_src0(x, u)
                           Bool.and(Bool.and(sy_is_op(x, u, O.OpsCAST{}), sy_nsrc_is(x, u, 1)),
                           Bool.and(Bool.and(sy_is_op(x, a, O.OpsCAST{}), sy_nsrc_is(x, a, 1)),
                           Bool.and(dt_iw(sy_dt1(x, sy_src0(x, a))), dt_iw(sy_dt1(x, a)))))), H.if_lazy(&1, Maybe<&1, O.Found>, (F.UOp.overflows(sy_ar(((x))), sym_280.bt(((x))), sy_src0(((x)), sy_src0(((x)), ((u)))), sy_dt1(((x)), sy_src0(((x)), ((u)))))), w0 => None{}, w0 => mint_ccast.go(sy_is_const((((x))), (sy_src0((((x))), sy_src0((((x))), (((u))))))), sy_ar((((x)))), (sy_src0((((x))), sy_src0((((x))), (((u)))))), sy_val((((x))), (sy_src0((((x))), sy_src0((((x))), (((u))))))), Maybe.default(&1, S.Dt, sy_arg_dt((((x))), (((u)))), S.void()))))
    case 111: sy_tri_f(Bool.and(Bool.and(O.GroupOp.binary(sy_op(((x)), ((u)))), sy_nsrc_is(((x)), ((u)), 2)), Bool.and(dt_lw(sy_dt1(((x)), sy_src0(((x)), ((u))))), dt_lw(sy_dt1(((x)), sy_src1(((x)), ((u))))))), H.if_lazy(&1, Maybe<&1, O.Found>, (sy_now(&2, Bool, w0 =>
                                                                                                                                                                                                                                                          +ar = F.Folded.ar(x)
                                                                                                                                                                                                                                                          +bt = F.mm.sweep(F.Folded.ar(x), F.Folded.t(x))
                                                                                                                                                                                                                                                          +a = sy_src0(x, u)
                                                                                                                                                                                                                                                          +b = sy_src1(x, u)
                                                                                                                                                                                                                                                          Bool.and(Bool.or(O.eq_dt(sy_dt1(x, a), S.int64()), O.eq_dt(sy_dt1(x, b), S.int64())),
                                                                                                                                                                                                                                                          Bool.and(Bool.not(F.UOp.overflows(ar, bt, u, S.int32())),
                                                                                                                                                                                                                                                          Bool.and(Bool.not(F.UOp.overflows(ar, bt, a, S.int32())),
                                                                                                                                                                                                                                                          Bool.not(F.UOp.overflows(ar, bt, b, S.int32()))))))), w0 =>
                                                                                                                                                                                                                       +ar = sy_ar(x)
                                                                                                                                                                                                                       +a = sy_src0(x, u)
                                                                                                                                                                                                                       +b = sy_src1(x, u)
                                                                                                                                                                                                                       +fa = sym_312.side(sy_is_const(x, a), mint_ar(ar), ar, a)
                                                                                                                                                                                                                       +fb = sym_312.side(sy_is_const(x, b), fa, ar, b)
                                                                                                                                                                                                                       +m = O.UOp.new(O.Found.ar(fb), O.Node.op(O.Arena.node(ar, u)), [O.Found.i(fa), O.Found.i(fb)], O.ANone{}, O.TNone{})
                                                                                                                                                                                                                       Some{O.UOp.new(O.Found.ar(m), O.OpsCAST{}, [O.Found.i(m)], O.ADt{sy_dt1(x, u)}, O.TNone{})}, w0 => None{}))
    case 112: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +i = sy_src0(x, u)
                           Bool.and(Bool.and(sy_is_op(x, u, O.OpsCAST{}), sy_nsrc_is(x, u, 1)),
                           Bool.and(H.when_some(&1, &2, S.Dt, Bool, (sy_arg_dt(x, u)), w0 =>
                                        +d = w0
                                        dt_in((DTS_SINTS()), d), False{}),
                           Bool.and(Bool.and(sy_is_op(x, i, O.OpsADD{}), sy_nsrc_is(x, i, 2)),
                           Bool.and(Sw.ok(p_const(x, i)), p_weakint(x, Sw.b(p_const(x, i)))))))), sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                                      +i = sy_src0(x, u)
                                                                                                      H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (Some{mint_cast(mint_ar(sy_ar(x)), Sw.b(p_const(x, i)), sy_dt1(x, u))}), w0 =>
                                                                                                      +c = w0
                                                                                                      H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (mint_const_v(sy_val(x, Sw.a(p_const(x, i))), c, sy_dt1(x, u))), w0 =>
                                                                                                      +k = w0
                                                                                                      Some{mint_bin(k, O.OpsADD{}, O.Found.i(c), O.Found.i(k))}, None{}), None{})))
    case 113: sy_tri_f(Bool.and(sy_is_op(((x)), ((u)), O.OpsAFTER{}), sy_nsrc_ge(((x)), ((u)), 1)), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                        +rest = O.Node.src(O.Arena.node(sy_ar(x), u))
                                                                                                        Some{mint_replace(mint_ar(sy_ar(x)), x, u,
                                                                                                        List.append(&2, U32, [sy_src0(x, u)],
                                                                                                        H.dedup_u32(sym_318.gather(List.tail(&2, U32, rest), x, Nil{}))))}))
    case 115: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +i = dm_101.i(x, u)
                           +v = dm_101.v(x, u)
                           Bool.and(Bool.and(sy_is_op(x, u, O.OpsDIV{}), sy_nsrc_is(x, u, 2)),
                           Bool.and(Bool.and(sy_is_const(x, sy_src1(x, u)), Bool.and(Bool.not(p_const_neg(x, (sy_src1(x, u)))), Bool.not(p_is_const_0(x, (sy_src1(x, u)))))),
                           Bool.and(Bool.and(sy_is_op(x, i, O.OpsADD{}), sy_nsrc_is(x, i, 2)),
                           Bool.and(Sw.ok(p_const(x, i)),
                           Bool.and(Bool.and(sy_is_op(x, v, O.OpsDIV{}), sy_nsrc_is(x, v, 2)),
                           sy_is_const(x, sy_src1(x, v)))))))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                    +v = dm_101.v(x, u)
                                                                    +m1 = mint_bin(mint_ar(sy_ar(x)), O.OpsMUL{}, Sw.a(p_const((x), dm_101.i((x), (u)))), sy_src1(x, v))
                                                                    +s1 = mint_bin(m1, O.OpsADD{}, sy_src0(x, v), O.Found.i(m1))
                                                                    +m2 = mint_bin(s1, O.OpsMUL{}, sy_src1(x, v), sy_src1(x, u))
                                                                    Some{mint_bin(m2, O.OpsDIV{}, O.Found.i(s1), O.Found.i(m2))}))
    case 116: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +n = sy_src0(x, u)
                           Bool.and(Bool.or(sy_is_op(x, u, O.OpsDIV{}), sy_is_op(x, u, O.OpsMOD{})),
                           Bool.and(Bool.and(sy_nsrc_is(x, u, 2), sy_is_const(x, sy_src1(x, u))),
                           Bool.and(Bool.and(sy_is_op(x, n, O.OpsADD{}), sy_nsrc_is(x, n, 2)), Sw.ok(p_const(x, n)))))), dm_103.cv(sy_val((x), Sw.a(p_const(((x)), sy_src0(((x)), ((u)))))), (x), (u)))
    case 117: sy_tri_f(Bool.and(Bool.or(sy_is_op(((x)), ((u)), O.OpsDIV{}), sy_is_op(((x)), ((u)), O.OpsMOD{})), Bool.and(sy_nsrc_is(((x)), ((u)), 2), p_weakint(((x)), ((u))))), H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (sy_tri_f(Bool.and(Bool.and(sy_is_op(x, u, O.OpsDIV{}), sy_is_op(x, sy_src0(x, u), O.OpsMOD{})), Bool.and((sy_is_const(x, sy_src1(x, u))), U32.is_gt(((Maybe.default(&2, U32, (dm_nd_val.of(sy_val(x, (sy_src1(x, u))))), 0))), 0))), dm_nd.mk(x, u))), f => Some{f}, (dm_gcd_arm(sy_ar(x), u))))
    case 118: sy_tri_f(O.GroupOp.broadcastable(sy_op(((x)), ((u)))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                         +ar = F.Folded.ar(x)
                                                                         +old = O.Node.src(O.Arena.node(ar, u))
                                                                         +new = uc.srcs(old, ar, x, Nil{})
                                                                         uncast.go(uc.any(old, x, False{}), True{}, new, old, x, u)))
    case 119: sy_tri_f(Bool.and(sy_is_op(((x)), ((u)), O.OpsPOW{}), sy_nsrc_is(((x)), ((u)), 2)), H.if_lazy(&1, Maybe<&1, O.Found>, (S.Cls.is_int(S.Dt.cls(sy_dt1(x, u)))), w1 =>
                                                                                                      +dt = sy_dt1(x, u)
                                                                                                      H.if_lazy(&1, Maybe<&1, O.Found>, (dt_in(DTS_INTS(), dt)), w0 => H.when_some(&2, &1, S.Dt, Maybe<&1, O.Found>, (xi.udt.sleep(S.Dt.is_unsigned(dt), dt, S.Dt.bits(dt))), w0 =>
                                                                                                      +du = w0
                                                                                                      +b0 = Bool.pick(O.Found, O.eq_dt((sy_dt1(x, sy_src0(x, u))), dt), O.Found{(sy_ar(x)), (sy_src0(x, u))}, O.UOp.new((sy_ar(x)), O.OpsCAST{}, [(sy_src0(x, u))], O.ADt{dt}, O.TNone{}))
                                                                                                      +bc = O.UOp.new(O.Found.ar(b0), O.OpsBITCAST{}, [(O.Found.i(b0))], O.ADt{du}, O.TNone{})
                                                                                                      +one = xi.one_like(bc, du)
                                                                                                      +bits = S.Dt.bits(dt)
                                                                                                      +edt = sy_dt1(x, sy_src1(x, u))
                                                                                                      +ofl = Bool.and(dt_in(DTS_INTS(), edt),
                                                                                                      F.UOp.overflows(F.Folded.ar(x), sym_280.bt(x), sy_src1(x, u), edt))
                                                                                                      +lo = xi.lo(ofl, x, u)
                                                                                                      +hi = xi.hi(ofl, x, u)
                                                                                                      +nb = xi.bitlen.n(64n, (Bool.pick(H.I64, H.i64_is_neg(hi), H.i64_of_i32(0), hi)), 0)
                                                                                                      +s = xi.loop(U32.to_nat(nb), U32.from_nat(0n), Xs{one, O.Found.i(one), O.Found.i(bc)},
                                                                                                      sy_src1(x, u), bits, nb)
                                                                                                      +r = O.UOp.new(O.Found.ar((Xs.f(s))), O.OpsBITCAST{}, [(Xs.ret(s))], O.ADt{dt}, O.TNone{})
                                                                                                      H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.not(H.i64_is_neg(lo))), w0 => Some{r}, w0 =>
                                                                                                      +ex = sy_src1(x, u)
                                                                                                      +sb = O.UOp.new(O.Found.ar(r), O.OpsBITCAST{}, [(O.Found.i(bc))], O.ADt{dt}, O.TNone{})
                                                                                                      +one = xi.one_like(sb, dt)
                                                                                                      +k1 = O.UOp.new(O.Found.ar(one), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
                                                                                                      +an = mint_bin(k1, O.OpsAND{}, ex, O.Found.i(k1))
                                                                                                      +z0 = O.UOp.new(O.Found.ar(an), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
                                                                                                      +nz = mint_ne(z0, O.Found.i(an), O.Found.i(z0))
                                                                                                      +n1 = O.UOp.new(O.Found.ar(nz), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_neg(True{}, H.i64_of_i32(1))}}, O.TNone{})
                                                                                                      +mo = mint_bin(n1, O.OpsMUL{}, O.Found.i(one), O.Found.i(n1))
                                                                                                      +in1 = mint_where(mo, O.Found.i(nz), O.Found.i(mo), O.Found.i(one))
                                                                                                      +e1 = xi.eq2(in1, O.Found.i(sb), H.i64_neg(True{}, H.i64_of_i32(1)))
                                                                                                      +e2 = xi.eq2(e1, O.Found.i(sb), H.i64_of_i32(1))
                                                                                                      +z1 = O.UOp.new(O.Found.ar(e2), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
                                                                                                      +el2 = mint_where(z1, O.Found.i(e2), O.Found.i(one), O.Found.i(z1))
                                                                                                      +ng = mint_where(el2, O.Found.i(e1), O.Found.i(in1), O.Found.i(el2))
                                                                                                      +z2 = O.UOp.new(O.Found.ar(ng), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
                                                                                                      +lt = mint_bin(z2, O.OpsCMPLT{}, ex, O.Found.i(z2))
                                                                                                      Some{mint_where(lt, O.Found.i(lt), O.Found.i(ng), O.Found.i(r))}), None{}), w0 => None{}), w1 => Some{T.xpow(sy_ar(x), sy_src0(x, u), sy_src1(x, u), sy_dt1(x, sy_src1(x, u)))}))
    case 120: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +k = sy_src0(x, u)
                           Bool.and(Bool.and(sy_is_op(x, u, O.OpsSTORE{}), sy_nsrc_is(x, u, 2)),
                           Bool.and(sy_is_op(x, k, O.OpsINDEX{}), Bool.and(sy_is_op(x, (sy_src1(x, u)), O.OpsLOAD{}), Bool.and(sy_nsrc_ge(x, (sy_src1(x, u)), 1), p_same(sy_src0(x, (sy_src1(x, u))), k)))))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                         +n = O.UOp.new(sy_ar(x), O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{})
                                                                                                         Some{O.UOp.new(O.Found.ar(n), O.OpsAFTER{},
                                                                                                         List.append(&2, U32, [O.Found.i(n)], [sy_src0(x, u)]), O.ANone{}, O.TNone{})}))
    case 130: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +k = sy_src0(x, u)
                           +v = sy_src1(x, u)
                           Bool.and(Bool.and(sy_is_op(x, u, O.OpsSTORE{}), sy_nsrc_is(x, u, 2)),
                           Bool.and(Bool.and(sy_is_op(x, k, O.OpsINDEX{}), sy_nsrc_ge(x, k, 2)),
                           Bool.and(Bool.and(sy_is_op(x, v, O.OpsWHERE{}), sy_nsrc_is(x, v, 3)),
                           Bool.and(sy_is_op(x, (sy_src1(x, v)), O.OpsLOAD{}), Bool.and(sy_nsrc_ge(x, (sy_src1(x, v)), 1), p_same(sy_src0(x, (sy_src1(x, v))), k))))))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                                                             +k = sy_src0(x, u)
                                                                                                                                                                             +v = sy_src1(x, u)
                                                                                                                                                                             +z = O.UOp.new(sy_ar(x), O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}}, O.TNone{})
                                                                                                                                                                             +n = mint_not(z, sy_src0(x, v))
                                                                                                                                                                             +g = mint_where(n, O.Found.i(n), sy_src1(x, k), O.Found.i(z))
                                                                                                                                                                             +i = mint_bin(g, O.OpsINDEX{}, sy_src0(x, k), O.Found.i(g))
                                                                                                                                                                             Some{mint_bin(i, O.OpsSTORE{}, O.Found.i(i), sy_src2(x, v))}))
    case 121: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +k = sy_src0(x, u)
                           +v = sy_src1(x, u)
                           Bool.and(Bool.and(sy_is_op(x, u, O.OpsSTORE{}), sy_nsrc_is(x, u, 2)),
                           Bool.and(Bool.and(sy_is_op(x, k, O.OpsINDEX{}), sy_nsrc_ge(x, k, 2)),
                           Bool.and(Bool.and(sy_is_op(x, v, O.OpsWHERE{}), sy_nsrc_is(x, v, 3)),
                           Bool.and(sy_is_op(x, (sy_src2(x, v)), O.OpsLOAD{}), Bool.and(sy_nsrc_ge(x, (sy_src2(x, v)), 1), p_same(sy_src0(x, (sy_src2(x, v))), k))))))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                   +k = sy_src0(x, u)
                                                                   +v = sy_src1(x, u)
                                                                   +z = O.UOp.new(sy_ar(x), O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}}, O.TNone{})
                                                                   +g = mint_where(z, sy_src0(x, v), sy_src1(x, k), O.Found.i(z))
                                                                   +i = mint_bin(g, O.OpsINDEX{}, sy_src0(x, k), O.Found.i(g))
                                                                   Some{mint_bin(i, O.OpsSTORE{}, O.Found.i(i), sy_src1(x, v))}))
    case 122: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsSTORE{}, 2, p_invalid(((x)), sy_src1(((x)), ((u))))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                              +n = O.UOp.new(sy_ar(x), O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{})
                                                                                                              Some{O.UOp.new(O.Found.ar(n), O.OpsAFTER{},
                                                                                                              List.append(&2, U32, [O.Found.i(n)], O.Node.src(O.Arena.node(O.Found.ar(n), u))), O.ANone{}, O.TNone{})}))
    case 123: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +k = sy_src0(x, u)
                           +v = sy_src1(x, u)
                           Bool.and(Bool.and(sy_is_op(x, u, O.OpsSTORE{}), sy_nsrc_is(x, u, 2)),
                           Bool.and(Bool.and(sy_is_op(x, k, O.OpsINDEX{}), sy_nsrc_ge(x, k, 2)),
                           Bool.and(Bool.and(sy_is_op(x, v, O.OpsWHERE{}), sy_nsrc_is(x, v, 3)), p_invalid(x, sy_src2(x, v)))))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                      +k = sy_src0(x, u)
                                                                                                                                      +v = sy_src1(x, u)
                                                                                                                                      +g = mint_where(mint_ar(sy_ar(x)), sy_src0(x, v), sy_src1(x, k), sy_src2(x, v))
                                                                                                                                      +i = mint_bin(g, O.OpsINDEX{}, sy_src0(x, k), O.Found.i(g))
                                                                                                                                      Some{mint_bin(i, O.OpsSTORE{}, O.Found.i(i), sy_src1(x, v))}))    case 124: sy_tri_f(sy_pat_is(((x)), ((u)), O.OpsMUL{}, 2, sy_now(&2, Bool, w0 =>
                                                                                                                                                                                                                                                                      +a = sy_src0(x, (sy_src1((x), (u))))
                                                                                                                                                                                                                                                                      Bool.and(Bool.and(sy_is_op(x, (sy_src1((x), (u))), O.OpsRECIP{}), sy_nsrc_is(x, (sy_src1((x), (u))), 1)),
                                                                                                                                                                                                                                                                      Bool.and(sy_is_op(x, a, O.OpsADD{}), Bool.and(sy_nsrc_is(x, a, 2),
                                                                                                                                                                                                                                                                      Bool.and(Bool.or(p_is_const_i(x, (sy_src0(x, a)), H.i64_of_i32(1)), c_f1(sy_val((x), (sy_src0(x, a))))), p_same(sy_src1(x, a), (sy_src0((x), (u)))))))))), Some{mint_one_sub(mint_ar(sy_ar(((x)))), sy_src1(((x)), ((u))))})
    case 125: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +inner = sy_src1(x, u)
                           Bool.and(Bool.and(sy_is_op(x, u, O.OpsMUL{}), sy_nsrc_is(x, u, 2)),
                           Bool.and(sy_is_op(x, inner, O.OpsMUL{}), Bool.and(sy_nsrc_is(x, inner, 2),
                           sy_now(&2, Bool, w0 =>
                               +a = sy_src0(x, (sy_src0(x, inner)))
                               Bool.and(Bool.and(sy_is_op(x, (sy_src0(x, inner)), O.OpsRECIP{}), sy_nsrc_is(x, (sy_src0(x, inner)), 1)),
                               Bool.and(sy_is_op(x, a, O.OpsADD{}), Bool.and(sy_nsrc_is(x, a, 2),
                               Bool.and(Bool.or(p_is_const_i(x, (sy_src0(x, a)), H.i64_of_i32(1)), c_f1(sy_val((x), (sy_src0(x, a))))), p_same(sy_src1(x, a), (sy_src0(x, u)))))))))))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                   +inner = sy_src1(x, u)
                                                                                   +s = mint_one_sub(mint_ar(sy_ar(x)), sy_src0(x, inner))
                                                                                   Some{mint_bin(s, O.OpsMUL{}, sy_src1(x, inner), O.Found.i(s))}))
    case 126: sy_tri_f(sy_now(&2, Bool, w0 =>
                           +inner = sy_src1(x, u)
                           Bool.and(Bool.and(sy_is_op(x, u, O.OpsMUL{}), sy_nsrc_is(x, u, 2)),
                           Bool.and(sy_is_op(x, inner, O.OpsADD{}), Bool.and(sy_nsrc_is(x, inner, 2),
                           sy_now(&2, Bool, w0 =>
                               +a = sy_src0(x, (sy_src0(x, inner)))
                               Bool.and(Bool.and(sy_is_op(x, (sy_src0(x, inner)), O.OpsRECIP{}), sy_nsrc_is(x, (sy_src0(x, inner)), 1)),
                               Bool.and(sy_is_op(x, a, O.OpsADD{}), Bool.and(sy_nsrc_is(x, a, 2),
                               Bool.and(Bool.or(p_is_const_i(x, (sy_src0(x, a)), H.i64_of_i32(1)), c_f1(sy_val((x), (sy_src0(x, a))))), p_same(sy_src1(x, a), (sy_src0(x, u)))))))))))), sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                                                                             +inner = sy_src1(x, u)
                                                                                                                                                                                             +s = mint_one_sub(mint_ar(sy_ar(x)), sy_src0(x, inner))
                                                                                                                                                                                             +m = mint_bin(s, O.OpsMUL{}, sy_src0(x, u), sy_src1(x, inner))
                                                                                                                                                                                             Some{mint_bin(m, O.OpsADD{}, O.Found.i(s), O.Found.i(m))}))
    case 127: sy_tri_f(Bool.and(Bool.and(sy_is_op(((x)), ((u)), O.OpsREDUCE{}), sy_nsrc_ge(((x)), ((u)), 2)), sy_is_op(((x)), sy_src0(((x)), ((u))), O.OpsMUL{})), H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(Bool.or(O.eq_op((rm469.rop(sy_arg(x, u))), O.OpsADD{}), O.eq_op((rm469.rop(sy_arg(x, u))), O.OpsMAX{})), Bool.or(Bool.not(O.eq_op((rm469.rop(sy_arg(x, u))), O.OpsMAX{})), Bool.not(S.Dt.is_unsigned(sy_dt1(x, u)))))), w1 =>
                                                                                                                                                                       +ar = F.Folded.ar(x)
                                                                                                                                                                       +axes = O.Arena.src_from(ar, u, 1)
                                                                                                                                                                       +ts = O.UOp.split_uop(O.Arena.budget(ar), ar, sy_src0(x, u), O.OpsMUL{})
                                                                                                                                                                       +p = rm469.part(ts, rm469.rop(sy_arg(x, u)), axes, x, Rm469{Nil{}, Nil{}})
                                                                                                                                                                       H.if_lazy(&1, Maybe<&1, O.Found>, (rm469.empty(Rm469.outs(p))), w0 => None{}, w0 => H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, (rm469.first(x, u, Rm469.ins(p), (O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})))), w0 =>
                                                                                                                                                                       +v = w0
                                                                                                                                                                       sy_now(&1, Maybe<&1, O.Found>, w0 =>
                                                                                                                                                                           +po = rm469.prod(Rm469.outs(p), (mint_replace(v, x, u, List.append(&2, U32, [O.Found.i(v)], axes))), O.Found.i(O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})))
                                                                                                                                                                           Some{mint_bin(po, O.OpsMUL{}, O.Found.i(mint_replace(v, x, u, List.append(&2, U32, [O.Found.i(v)], axes))), O.Found.i(po))}), None{})), w1 => None{}))    case 128: sy_tri_f(sy_now(&2, Bool, w0 =>
                                                                                                                                                                                                                                                                                                                                                                                             +i = sym_473.inner(x, u)
                                                                                                                                                                                                                                                                                                                                                                                             Bool.and(Bool.and(sy_is_op(x, u, O.OpsMUL{}), sy_nsrc_is(x, u, 2)),
                                                                                                                                                                                                                                                                                                                                                                                             Bool.and(Sw.ok(p_const(x, u)),
                                                                                                                                                                                                                                                                                                                                                                                             Bool.and(Bool.and(sy_is_op(x, i, O.OpsADD{}), sy_nsrc_is(x, i, 2)),
                                                                                                                                                                                                                                                                                                                                                                                             p_weakint(x, sy_src0(x, i)))))), sy_now(&1, Maybe<&1, O.Found>, w1 =>
                                                                                                                                                                                                                                                                                                                                                                                                                                  +i = sym_473.inner(x, u)
                                                                                                                                                                                                                                                                                                                                                                                                                                  +c = Sw.a(p_const((x), (u)))
                                                                                                                                                                                                                                                                                                                                                                                                                                  +ar = sy_ar(x)
                                                                                                                                                                                                                                                                                                                                                                                                                                  +bt = F.mm.sweep(F.Folded.ar(x), F.Folded.t(x))
                                                                                                                                                                                                                                                                                                                                                                                                                                  +dt = sy_dt1(x, i)
                                                                                                                                                                                                                                                                                                                                                                                                                                  +cv = sym_473.cv0(sy_val(x, c))
                                                                                                                                                                                                                                                                                                                                                                                                                                  +ok = Bool.and(Bool.and(H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, sy_src0(x, i))))), w0 =>
                                                                                                                                                                                                                                                                                                                                                                                                                                  +b = w0
                                                                                                                                                                                                                                                                                                                                                                                                                                  sym_473.fb(b, dt, cv), False{}),
                                                                                                                                                                                                                                                                                                                                                                                                                                  H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, sy_src0(x, i))))), w0 =>
                                                                                                                                                                                                                                                                                                                                                                                                                                  +b = w0
                                                                                                                                                                                                                                                                                                                                                                                                                                  sym_473.fb(b, dt, cv), False{})),
                                                                                                                                                                                                                                                                                                                                                                                                                                  Bool.and(H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, sy_src1(x, i))))), w0 =>
                                                                                                                                                                                                                                                                                                                                                                                                                                  +b = w0
                                                                                                                                                                                                                                                                                                                                                                                                                                  sym_473.fb(b, dt, cv), False{}),
                                                                                                                                                                                                                                                                                                                                                                                                                                  H.when_some(&2, &2, F.Bnd, Bool, (Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, sy_src1(x, i))))), w0 =>
                                                                                                                                                                                                                                                                                                                                                                                                                                  +b = w0
                                                                                                                                                                                                                                                                                                                                                                                                                                  sym_473.fb(b, dt, cv), False{})))
                                                                                                                                                                                                                                                                                                                                                                                                                                  +m1 = mint_bin(mint_ar(ar), O.OpsMUL{}, sy_src0(x, i), c)
                                                                                                                                                                                                                                                                                                                                                                                                                                  +m2 = mint_bin(m1, O.OpsMUL{}, sy_src1(x, i), c)
                                                                                                                                                                                                                                                                                                                                                                                                                                  H.if_lazy(&1, Maybe<&1, O.Found>, (ok), w0 => Some{mint_bin((m2), O.OpsADD{}, O.Found.i(m1), O.Found.i(m2))}, w0 => None{})))
    case 129: H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(sy_op_in(((x)), ((u)), [O.OpsSINK{}]), any_sink_like(sy_srcs(((x)), ((u))), ((x)), False{}))), w0 => Some{O.UOp.new((sy_ar(((x)))), O.Node.op(O.Arena.node((sy_ar(((x)))), ((u)))), (H.flatten_u32(sink_srcs.go(sy_srcs(((x)), ((u))), ((x)), Nil{}))), O.Node.arg(O.Arena.node((sy_ar(((x)))), ((u)))), O.Node.tag(O.Arena.node((sy_ar(((x)))), ((u)))))}, w0 => None{})
    case _ : None{}

# The `ret is not uop` test, `ops.py:1605`, on the FOUND's index.
def sy_novel_f(+self: U32, m: Maybe<&1, O.Found>) -> Maybe<&1, O.Found>:
  match m:
    case Some{+f}: H.if_lazy(&1, Maybe<&1, O.Found>, (U32.is_eq(O.Found.i(f), self)), w0 => None{}, w0 => Some{f})
    case None{} : None{}

def sym_scan_f(+ts: O.PMEntrys, +x: F.Folded, +u: U32, todo: List<&2, O.PMEntry>, acc: Maybe<&1, O.Found>) -> Maybe<&1, O.Found>:
  match todo:
    case Nil{}  : acc
    case +e <> t : sym_scan_f(ts, x, u, t, H.when_some(&1, &1, O.Found, Maybe<&1, O.Found>, acc, f => Some{f}, (H.if_lazy(&1, Maybe<&1, O.Found>, (Bool.and(O.op_in(O.PMEntry.ops(e), O.Node.op(O.Arena.node(sy_ar(x), u))), O.pm_early(ts, sy_ar(x), u, O.PMEntry.rej(e)))), w0 => sy_novel_f(u, H.if_lazy(&1, Maybe<&1, O.Found>, List.contains(U32, U32.is_eq, [0,2,3,4,6,8,9,10,11,17,19,22,29,30,32,33,34,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,58,59,60,61,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,98,99,100,101,102,103,104,105,106,108,109,110,111,112,113,115,116,117,118,119,120,121,122,123,124,125,126,127,128,129,130], (O.PMEntry.tag(e))), z => sym_mint_f((O.PMEntry.tag(e)), x, u), z => sy_lift(sym_dispatch((O.PMEntry.tag(e)), x, u), sy_ar(x)))), w0 => None{}))))

def sym(+x: F.Folded, +u: U32) -> Maybe<&1, U32>: H.when_some(&1, &1, O.Found, Maybe<&1, U32>, (sym_scan_f((sym_table()), (x), (u), O.PMEntrys.es(sym_table()), None{})), w0 =>
                                                      +f = w0
                                                      Some{O.Found.i(f)}, None{})

# `pm_remove_invalid` -- symbolic.py:104-108, and BOTH rules are ported.
# symbolic.py:106-107  (UPat(Ops.STACK, name="s"),
def any_invalid.go(srcs: List<&2, U32>, +x: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: any_invalid.go(t, x, Bool.or(acc, p_invalid(x, s)))

def rm_109.go(srcs: List<&2, U32>, +x: F.Folded, +dt: S.Dt, +ar: O.Arena) -> List<&2, U32>:
  match srcs:
    case Nil{}: Nil{}
    case +s <> t: List.append(&2, U32, rm_109.go(t, x, dt, ar), [Bool.pick(U32, p_invalid(x, s), sp_const(dt, H.i64_of_i32(0), ar), s)])

# than a saving: it would let `symbolic.py:91` claim the node and make
def rm_dispatch(tag: U32, +x: F.Folded, +u: U32) -> Maybe<&1, U32>:
  match tag:
    case 0: H.when_some(&1, &1, U32, Maybe<&1, U32>, (sy_const_like((x), (u), O.CInt{H.i64_of_i32(0)})), w0 =>
                +v = w0
                Bool.pick(Maybe<&1, U32>, Bool.and((Bool.and(Bool.and(sy_is_op((x), (u), O.OpsWHERE{}), sy_nsrc_is((x), (u), 3)), p_invalid((x), sy_src2((x), (u))))), (True{})), Some{O.Found.i(O.UOp.new((sy_ar(x)), O.Node.op(O.Arena.node((sy_ar(x)), u)), ([sy_src0(x, u), sy_src1(x, u), v]), O.Node.arg(O.Arena.node((sy_ar(x)), u)), O.Node.tag(O.Arena.node((sy_ar(x)), u))))}, None{}), Bool.pick(Maybe<&1, U32>, Bool.and((Bool.and(Bool.and(sy_is_op((x), (u), O.OpsWHERE{}), sy_nsrc_is((x), (u), 3)), p_invalid((x), sy_src2((x), (u))))), (False{})), Some{O.Found.i(O.UOp.new((sy_ar(x)), O.Node.op(O.Arena.node((sy_ar(x)), u)), ([sy_src0(x, u), sy_src1(x, u), 0]), O.Node.arg(O.Arena.node((sy_ar(x)), u)), O.Node.tag(O.Arena.node((sy_ar(x)), u))))}, None{}))
    case 1: sy_tri((Bool.and(Bool.and(sy_is_op(((x)), ((u)), O.OpsSTACK{}), sy_nsrc_ge(((x)), ((u)), 1)), any_invalid.go(sy_srcs(((x)), ((u))), ((x)), False{}))), Some{O.Found.i(O.UOp.new((sy_ar(x)), O.Node.op(O.Arena.node((sy_ar(x)), u)), (rm_109.go(sy_srcs((x), (u)), (x), sy_dt1((x), (u)), sy_ar(x))), O.Node.arg(O.Arena.node((sy_ar(x)), u)), O.Node.tag(O.Arena.node((sy_ar(x)), u))))})
    case _: None{}

def rm_scan(+ts: O.PMEntrys, +x: F.Folded, +u: U32, todo: List<&2, O.PMEntry>, acc: Maybe<&1, U32>) -> Maybe<&1, U32>:
  match todo:
    case Nil{}: acc
    case +e <> t: rm_scan(ts, x, u, t, H.when_some(&1, &1, U32, Maybe<&1, U32>, (acc), i => Some{i}, (sy_now(&1, Maybe<&1, U32>, w2 => 
                                                                                                         H.if_lazy(&1, Maybe<&1, U32>, (Bool.and(O.op_in(O.PMEntry.ops(e), O.Node.op(O.Arena.node(sy_ar(x), u))),
                                                                                                         O.pm_early(ts, sy_ar(x), u, O.PMEntry.rej(e)))), w0 => H.when_some(&1, &1, U32, Maybe<&1, U32>, (rm_dispatch((O.PMEntry.tag(e)), x, u)), w1 =>
                                                                                                         +i = w1
                                                                                                         H.if_lazy(&1, Maybe<&1, U32>, (U32.is_eq(i, u)), w0 => None{}, w0 => Some{(i)}), None{}), w0 => None{})))))

def pm_remove_invalid(+x: F.Folded, +u: U32) -> Maybe<&1, U32>:
  rm_scan((rm_table()), x, u, O.PMEntrys.es((rm_table())), None{})

#   :194's `x.cast(uint64)` IS the node `x` sits under, because `mixin/dtype.py:19`'s
