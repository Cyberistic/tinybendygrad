# THE WEAK-DTYPE RULES -- `tinygrad/uop/weak.py`, the const commits, and `UOp._eval`.
#
# A rule here used to be a `.hit` predicate, a `.put`/`.ans` body and the `.go`/`.2` chain
# between them. Each is ONE def now: the gate is the `Bool.pick` condition, the `None` early
# return is the other arm, and a walk over a src list recurses on its tail (Bend's `~f` is
# comptime, so a closure may not capture the arena).
#
# THE SURFACE. `dtype.bend` and `mixin/*` read `weak_dtype`, `strong_dtype.cls`, `wk_dt`,
# `wk_cast_at`, `wk_remint`, `wk_is_weak_const`; `runtime/device.bend` reads `wk_commit`;
# `uop/symbolic.bend` reads `Dts`, `derived_dtypes` and `dt_weak`; `gates/weak-gate.bend`
# drives the commit tables and the fields of the walk.

import Base
import ./../LAWS/spec.bend as S
import ./../helpers.bend as H
import ./ops.bend as O
import ./fold.bend as F
import ./../mixin/dtype.bend as D

# ---- dtypes: strong, weak, sealed, equal ----------------------------------------------
# strong_dtype -- dtype.py:169-170, `{weakint: default_int, weakfloat: default_float}`
def strong_dtype.cls(cls: S.Cls, di: S.Dt, df: S.Dt, d: S.Dt) -> S.Dt:
  match cls:
    case S.CWeakInt{}: di
    case S.CWeakFloat{}: df
    case _: d

# weak_dtype -- dtype.py:175-176, `weakfloat if is_float(dtype) else weakint if is_int`
def weak_dtype(+d: S.Dt) -> S.Dt:
  match d:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CFloat{}: S.weakfloat()
        case S.CWeakFloat{}: S.weakfloat()
        case S.CUint{}: S.weakint()
        case S.CSint{}: S.weakint()
        case S.CWeakInt{}: S.weakint()
        case _: d

# `dtypes.weaks` (dtype.py:160) is `(weakint, weakfloat)`
def dt_weak(d: S.Dt) -> Bool:
  match d:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CWeakInt{}: True{}
        case S.CWeakFloat{}: True{}
        case _: False{}

def wk_sealed(d: S.Dt) -> Bool:
  match d:
    case S.Dt{12, 16, S.CFloat{}, _}: True{}    # float16
    case S.Dt{13, 16, S.CFloat{}, _}: True{}    # bfloat16
    case S.Dt{10, 8, S.CFloat{}, _}: True{}     # fp8 e4m3, e4m3fnuz
    case S.Dt{11, 8, S.CFloat{}, _}: True{}     # fp8 e5m2, e5m2fnuz
    case _: False{}

def wk_eq_cls(c: S.Cls) -> U32:
  match c:
    case S.CVoid{}: 0
    case S.CWeakInt{}: 1
    case S.CBool{}: 2
    case S.CUint{}: 3
    case S.CSint{}: 4
    case S.CFloat{}: 5
    case _: 6

def wk_eq_dt(+x: S.Dt, +y: S.Dt) -> Bool:
  match x y:
    case S.Dt{p, b, c, n} S.Dt{p2, b2, c2, n2}:
      Bool.and(Bool.and(U32.is_eq(p, p2), U32.is_eq(b, b2)),
        Bool.and(U32.is_eq(wk_eq_cls(c), wk_eq_cls(c2)), String.eq(n, n2)))
    case _ _: False{}

# ---- the reads ------------------------------------------------------------------------
def wk_dt(+fx: F.Folded, i: U32) -> S.Dt:
  Maybe.default(&2, S.Dt, F.fold.dt(F.Folded.ar(fx), F.Folded.t(fx), i), S.void())

def wk_srcs(fx: F.Folded, self: U32) -> List<&2, U32>: O.Node.src(O.Arena.node(F.Folded.ar(fx), self))

def wk_src1(fx: F.Folded, self: U32) -> U32: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), self)), U32.to_nat(1)), 0)

def wk_op_is(fx: F.Folded, self: U32, want: O.Op) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(F.Folded.ar(fx), self)), want)

def wk_is_weak(fx: F.Folded, i: U32) -> Bool: dt_weak(wk_dt(fx, i))

def wk_is_weak_const(+fx: F.Folded, +i: U32) -> Bool:
  Bool.and(wk_op_is(fx, i, O.OpsCONST{}), wk_is_weak(fx, i))

def wk_known(+fx: F.Folded, i: U32) -> Bool:
  Maybe.is_some(&2, S.Dt, F.fold.dt(F.Folded.ar(fx), F.Folded.t(fx), i))

def wk_ready_srcs(+fx: F.Folded, ss: List<&2, U32>) -> Bool:
  match ss:
    case Nil{}: True{}
    case s <> t: Bool.and(wk_known(fx, s), wk_ready_srcs(fx, t))

def wk_ready(+fx: F.Folded, +self: U32) -> Bool:
  Bool.and(wk_known(fx, self), wk_ready_srcs(fx, wk_srcs(fx, self)))

# `UOp.const` -- ops.py:629-635. `wk_bare_const` and this read the same value truncation
def replace_in(+ar: O.Arena, +self: U32, +src: List<&2, U32>) -> O.Found:
  O.UOp.new(ar, O.Node.op(O.Arena.node(ar, self)), src, O.Node.arg(O.Arena.node(ar, self)), O.Node.tag(O.Arena.node(ar, self)))

def wk_replace(+fx: F.Folded, +self: U32, +src: List<&2, U32>) -> O.Found:
  replace_in(F.Folded.ar(fx), self, src)

# ---- the bounds a dtype is committed from ---------------------------------------------
def wk_bnd(m: Maybe<&2, F.Bnd>) -> Maybe<&1, H.I64>:
  match m:
    case Some{b}:
      match b:
        case F.BndInt{neg, mag}: Some{H.i64_neg(neg, mag)}
        case _: None{}
    case None{}: None{}

def wk_bnd_f(m: Maybe<&2, F.Bnd>) -> Maybe<&1, F32>:
  match m:
    case Some{b}:
      match b:
        case F.BndFlt{v}: Some{v}
        case _: None{}
    case None{}: None{}

def wk_same(lo: Maybe<&1, H.I64>, hi: Maybe<&1, H.I64>) -> Bool:
  match lo hi:
    case Some{a} Some{b}: Cmp.is_eq(H.i64_cmp(a, b))
    case _ _: False{}

def wk_same_f(lo: Maybe<&1, F32>, hi: Maybe<&1, F32>) -> Bool:
  match lo hi:
    case Some{a} Some{b}: F32.is_eq(a, b)
    case _ _: False{}

# `UOp._eval` -- ops.py:521. THREE CHECKS, IN PYTHON'S ORDER: the dtype, the two bounds equal
def wk_eval_int(+fx: F.Folded, +bt: F.BTable, +i: U32) -> Maybe<&1, H.I64>:
  +ar = F.Folded.ar(fx)
  Bool.pick(Maybe<&1, H.I64>,
    Bool.and(D.dt_is_int(wk_dt(fx, i)),
      wk_same(wk_bnd(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, i)))), wk_bnd(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, i)))))),
    wk_bnd(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, i)))), None{})

def wk_eval_float(+fx: F.Folded, +bt: F.BTable, +i: U32) -> Maybe<&1, F32>:
  +ar = F.Folded.ar(fx)
  Bool.pick(Maybe<&1, F32>,
    Bool.and(D.dt_is_float(wk_dt(fx, i)),
      wk_same_f(wk_bnd_f(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, i)))), wk_bnd_f(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, i)))))),
    wk_bnd_f(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, i)))), None{})

def wk_eval_bool(+fx: F.Folded, +bt: F.BTable, +i: U32) -> Maybe<&1, H.I64>:
  +ar = F.Folded.ar(fx)
  Bool.pick(Maybe<&1, H.I64>,
    Bool.and(D.dt_is_bool(wk_dt(fx, i)),
      wk_same(wk_bnd(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, i)))), wk_bnd(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, i)))))),
    wk_bnd(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, i)))), None{})

# `commit_dtype` (dtype.py:16) -- `commit_int(self._uop.vmin, self._uop.vmax, default_int)`
def wk_commit_dtype(+fx: F.Folded, +bt: F.BTable, +i: U32) -> Maybe<&1, S.Dt>:
  D.commit_dtype(wk_dt(fx, i),
    wk_bnd(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, i)))),
    wk_bnd(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, i)))), S.int32())

# `UOp.is_virtual` -- ops.py:902, `self.device is None or self.dtype in dtypes.weaks`
def no_dev(m: Maybe<&2, Maybe<&2, S.Dev>>) -> Bool:
  match m:
    case Some{s}:
      match s:
        case Some{d}: False{}
        case _: True{}
    case _: True{}

def wk_is_virtual(+fx: F.Folded, +i: U32) -> Bool:
  Bool.or(no_dev(F.fold.device(F.Folded.ar(fx), F.Folded.t(fx), i)), D.md_weak(wk_dt(fx, i)))

# `UOp.param` -- ops.py:1229, THE SHAPE-LESS ARM. A weakint PARAM is not a value here.
def wk_param_noshape(+ar: O.Arena, slot: U32, +dt: S.Dt, vmm: Maybe<&2, O.PyRange>) -> Maybe<&1, O.Found>:
  Bool.pick(Maybe<&1, O.Found>, Bool.not(D.md_weak(dt)),
    Some{O.UOp.new.param(ar, O.OpsPARAM{}, None{},
      O.AParam{O.ParamArg{slot, dt, vmm, None{}, S.AGlobal{}, None{}, False{}, None{}, None{}, False{}, None{}, None{}}},
      O.TNone{})},
    None{})

# ---- the const a dtype states ---------------------------------------------------------
def wk_i64_to_f32(+x: H.I64) -> F32:
  +neg = H.i64_is_neg(x)
  +m = H.i64_neg(neg, x)
  +lo = H.lo32(m)
  +hi = H.hi32(m)
  +v = F32.mul(F32.add(F32.mul(U32.to_f32(U32.and(U32.shrn(hi, 16n), 65535)), 16777216.0),
    U32.to_f32(U32.or(U32.and(U32.shrn(lo, 24n), 255), U32.shln(U32.and(hi, 65535), 8n)))), 16777216.0)
  Bool.pick(F32, neg, F32.neg(F32.add(v, U32.to_f32(U32.and(lo, 16777215)))),
    F32.add(v, U32.to_f32(U32.and(lo, 16777215))))

def wk_fpure(v: O.Const) -> O.Const:
  match v:
    case O.CInvalid{}: O.CInvalid{}
    case O.CBool{b}: O.CFloat{U32.to_f32(Bool.to_u32(b))}
    case O.CInt{i}: O.CFloat{wk_i64_to_f32(i)}
    case O.CFloat{f}: O.CFloat{f}

def wk_to_bool(v: O.Const) -> Maybe<&1, O.Const>:
  match v:
    case O.CInvalid{}: Some{O.CInvalid{}}
    case O.CBool{b}: Some{O.CBool{b}}
    case O.CInt{i}: Some{O.CBool{Bool.not(U32.is_zero(H.lo32(i)))}}
    case O.CFloat{f}: Some{O.CBool{Bool.not(U32.is_zero(F32.to_u32(f)))}}

def wk_to_int(v: O.Const) -> Maybe<&1, O.Const>:
  match v:
    case O.CInvalid{}: Some{O.CInvalid{}}
    case O.CBool{b}: Some{O.CInt{H.i64_of_i32(Bool.to_u32(b))}}
    case O.CInt{i}: Some{O.CInt{i}}
    case O.CFloat{f}: Some{O.CInt{H.i64_of_i32(F32.to_u32(F32.trunc(f)))}}

# `DType.const` -- dtype.py:79-84. A float destination is `truncate.get(self, float)(float(val))`
def wk_dt_const(+dt: S.Dt, v: O.Const) -> Maybe<&1, O.Const>:
  match dt:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CFloat{}: Bool.pick(Maybe<&1, O.Const>, wk_sealed(dt), None{}, Some{wk_fpure(v)})
        case S.CWeakFloat{}: Some{wk_fpure(v)}
        case S.CBool{}: wk_to_bool(v)
        case _: wk_to_int(v)

def wk_const_of(m: Maybe<&1, O.Const>) -> O.Const:
  match m:
    case Some{c}: c
    case None{}: O.CInvalid{}

def cconst_val.of(a: O.Arg) -> O.Const:
  match a:
    case O.APy{v}: v
    case _: O.CInvalid{}

def cconst_val(ar: O.Arena, self: U32) -> O.Const: cconst_val.of(O.Node.arg(O.Arena.node(ar, self)))

# mixin/dtype.py:36 `cast`: `self if self.dtype == (dt := to_dtype(dtype)) else CAST(self, dt)`
# THE ARENA IS A VALUE: a mint answers the arena it grew, so a walk over a src list threads
# it, and these three take the arena instead of reading it off the fold.
def wk_cast_in(+ar: O.Arena, +fx: F.Folded, +self: U32, +dt: S.Dt) -> O.Found:
  Bool.pick(O.Found, wk_eq_dt(wk_dt(fx, self), dt), O.Found{ar, self},
    O.UOp.new(ar, O.OpsCAST{}, [self], O.ADt{dt}, O.TNone{}))

def wk_cc_in(+ar: O.Arena, +fx: F.Folded, +self: U32, +dt: S.Dt) -> O.Found:
  +v = wk_const_of(wk_dt_const(dt, cconst_val(ar, self)))
  Bool.pick(O.Found, wk_op_is(fx, self, O.OpsCONST{}),
    O.UOp.new(ar, O.OpsCAST{}, [O.Found.i(O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{v}, O.TNone{}))], O.ADt{dt}, O.TNone{}),
    wk_cast_in(ar, fx, self, dt))

def wk_bare_in(+ar: O.Arena, +fx: F.Folded, +s: U32, +dt: S.Dt) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{wk_const_of(wk_dt_const(dt, cconst_val(ar, s)))}, O.TNone{})

def wk_cast_at(+fx: F.Folded, +self: U32, +dt: S.Dt) -> O.Found:
  Bool.pick(O.Found, wk_eq_dt(wk_dt(fx, self), dt), O.Found{F.Folded.ar(fx), self},
    O.UOp.new(F.Folded.ar(fx), O.OpsCAST{}, [self], O.ADt{dt}, O.TNone{}))

# ops.py:640 `ccast`: `UOp.const(self.val, dtype) if self.op is Ops.CONST else self.cast(dtype)`
def wk_ccast(+fx: F.Folded, +self: U32, +dt: S.Dt) -> O.Found:
  +v = wk_const_of(wk_dt_const(dt, cconst_val(F.Folded.ar(fx), self)))
  Bool.pick(O.Found, wk_op_is(fx, self, O.OpsCONST{}),
    O.UOp.new(F.Folded.ar(fx), O.OpsCAST{},
      [O.Found.i(O.UOp.new(F.Folded.ar(fx), O.OpsCONST{}, Nil{}, O.APy{v}, O.TNone{}))], O.ADt{dt}, O.TNone{}),
    wk_cast_at(fx, self, dt))

def wk_const_at(+fx: F.Folded, +dt: S.Dt, cv: Maybe<&1, O.Const>) -> O.Found:
  O.UOp.new(F.Folded.ar(fx), O.OpsCAST{},
    [O.Found.i(O.UOp.new(F.Folded.ar(fx), O.OpsCONST{}, Nil{}, O.APy{wk_const_of(cv)}, O.TNone{}))], O.ADt{dt}, O.TNone{})

def wk_bare_const(+fx: F.Folded, +s: U32, +dt: S.Dt) -> O.Found:
  O.UOp.new(F.Folded.ar(fx), O.OpsCONST{}, Nil{}, O.APy{wk_const_of(wk_dt_const(dt, cconst_val(F.Folded.ar(fx), s)))}, O.TNone{})

def wk_remint_folds(dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, bits, S.CWeakInt{}, nm}: True{}
    case S.Dt{pri, bits, S.CWeakFloat{}, nm}: True{}
    case S.Dt{pri, bits, S.CBool{}, nm}: True{}
    case _: False{}

# `remint` -- elementwise.py:12. A const head is re-stated at `dt`; anything else recurses
def wk_remint_cast(+ar: O.Arena, +u: U32, +dt: S.Dt) -> O.Found:
  +c = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{wk_const_of(wk_dt_const(dt, cconst_val(ar, u)))}, O.TNone{})
  Bool.pick(O.Found, wk_remint_folds(dt), c,
    O.UOp.new(ar, O.OpsCAST{}, [O.Found.i(c)], O.ADt{dt}, O.TNone{}))

def wk_remint_go(fuel: Nat, isc: Bool, +ar: O.Arena, +u: U32, +dt: S.Dt) -> O.Found:
  match fuel isc:
    case 0n _        : O.Found{ar, u}
    case 1n+p True{} : wk_remint_cast(ar, u, dt)
    case 1n+p False{}:
      +it = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)
      +r = wk_remint_go(p, O.eq_op(O.Node.op(O.Arena.node(ar, it)), O.OpsCONST{}), ar, it, dt)
      replace_in(O.Found.ar(r), u, List.append(&2, U32, [O.Found.i(r)], O.Arena.src_from(ar, u, 1)))

def wk_remint(fuel: Nat, +ar: O.Arena, +u: U32, +dt: S.Dt) -> O.Found:
  wk_remint_go(fuel, O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsCONST{}), ar, u, dt)

# ---- derived_dtypes -- weak.py:11-14 --------------------------------------------------
type Dts is Data:
  Dts{dts_some: Bool, meet: S.Dt, result: S.Dt}

def Dts.some(d: Dts) -> Bool:
  match d:
    case Dts{dts_some, meet, result}: dts_some

def Dts.meet(d: Dts) -> S.Dt:
  match d:
    case Dts{dts_some, meet, result}: meet

def Dts.result(d: Dts) -> S.Dt:
  match d:
    case Dts{dts_some, meet, result}: result

def wk_dts(+fx: F.Folded, ss: List<&2, U32>) -> List<&2, S.Dt>:
  match ss:
    case Nil{}: Nil{}
    case s <> t: List.append(&2, S.Dt, [wk_dt(fx, s)], wk_dts(fx, t))

# promo_dtype -- ops.py:120, which the port hoisted into `fold.bend`.
def wk_meet(+fx: F.Folded, ss: List<&2, U32>) -> S.Dt: F.least_upper_dtypes(wk_dts(fx, ss))

def wk_flat(~A: Data, m: Maybe<&2, Maybe<&2, A>>) -> Maybe<&2, A>:
  match m:
    case Some{s}: s
    case None{}: None{}

def wk_ended_of(m: Maybe<&2, List<&2, U32>>) -> List<&2, U32>:
  Maybe.default(&2, List<&2, U32>, m, Nil{})

def wk_derived(+fx: F.Folded, +i: U32) -> F.Derived:
  F.Derived{wk_dt(fx, i),
    wk_flat(List<&2, O.Sint>, F.fold.shape(F.Folded.ar(fx), F.Folded.t(fx), i)),
    wk_flat(S.Dev, F.fold.device(F.Folded.ar(fx), F.Folded.t(fx), i)),
    wk_flat(S.Addr, F.fold.addr(F.Folded.ar(fx), F.Folded.t(fx), i)),
    Maybe.default(&1, U32, F.fold.base(F.Folded.ar(fx), F.Folded.t(fx), i), 0),
    Maybe.default(&1, U32, F.fold.unbase(F.Folded.ar(fx), F.Folded.t(fx), i), 0),
    Maybe.default(&1, U32, F.fold.sbase(F.Folded.ar(fx), F.Folded.t(fx), i), 0),
    wk_ended_of(F.fold.ended(F.Folded.ar(fx), F.Folded.t(fx), i))}

def wk_deriveds(+fx: F.Folded, ss: List<&2, U32>) -> List<&2, F.Derived>:
  match ss:
    case Nil{}: Nil{}
    case s <> t: List.append(&2, F.Derived, [wk_derived(fx, s)], wk_deriveds(fx, t))

def wk_dtshape_dt(m: Maybe<&2, F.DtShape>) -> Maybe<&2, S.Dt>:
  match m:
    case Some{F.DtShape{dt, shape}}: Some{dt}
    case None{}: None{}

# dtype_from_uop(u.op, src, u.arg) with the node's OWN op and arg
def wk_dtype_at(+fx: F.Folded, +self: U32, dss: List<&2, F.Derived>) -> Maybe<&2, S.Dt>:
  wk_dtshape_dt(F.dt_shape(F.Folded.ar(fx), self, O.Node.op(O.Arena.node(F.Folded.ar(fx), self)),
    O.Node.arg(O.Arena.node(F.Folded.ar(fx), self)), dss))

def derived_dtypes(+fx: F.Folded, +self: U32, +ss: List<&2, U32>) -> Dts:
  +meet = wk_meet(fx, ss)
  +rdt = Maybe.default(&2, S.Dt, wk_dtype_at(fx, self, wk_deriveds(fx, ss)), S.void())
  +ok = Bool.and(O.GroupOp.broadcastable(O.Node.op(O.Arena.node(F.Folded.ar(fx), self))), Bool.not(dt_weak(meet)))
  Bool.pick(Dts, Bool.and(ok, Bool.not(dt_weak(rdt))),
    Dts{True{}, meet, rdt}, Dts{False{}, S.void(), S.void()})

def wk_any_weak_const(+fx: F.Folded, ss: List<&2, U32>) -> Bool:
  match ss:
    case Nil{}: False{}
    case s <> t: Bool.or(wk_is_weak_const(fx, s), wk_any_weak_const(fx, t))

def wk_any_weak(+fx: F.Folded, ss: List<&2, U32>) -> Bool:
  match ss:
    case Nil{}: False{}
    case s <> t: Bool.or(wk_is_weak(fx, s), wk_any_weak(fx, t))

def wk_blocked(+fx: F.Folded, dt: S.Dt, bare: Bool, +ss: List<&2, U32>) -> Bool:
  Bool.pick(Bool, wk_sealed(dt), Bool.or(Bool.not(bare), wk_any_weak_const(fx, ss)), False{})

# ---- commit_srcs_at -- weak.py:16-20 --------------------------------------------------
# THE ROOT RE-DERIVES: a shift's dtype is its lhs's, so committing the lhs commits the node.
# `bare` is the derived_dtypes answer: a bare const commits as a CONST, anything else as a CAST.
def commit_srcs(+fx: F.Folded, ss: List<&2, U32>, +dt: S.Dt, +bare: Bool,
  acc: (O.Arena & List<&2, U32>)) -> (O.Arena & List<&2, U32>):
  match ss acc:
    case Nil{} _: acc
    case +s <> t, (+ar, +done):
      +head = Bool.pick(O.Found, wk_is_weak(fx, s),
        Bool.pick(O.Found, Bool.and(bare, wk_is_weak_const(fx, s)),
          wk_bare_in(ar, fx, s, dt), wk_cc_in(ar, fx, s, dt)),
        O.Found{ar, s})
      commit_srcs(fx, t, dt, bare, (O.Found.ar(head), List.append(&2, U32, done, [O.Found.i(head)])))

def commit_srcs_list(+fx: F.Folded, ss: List<&2, U32>, +dt: S.Dt, +bare: Bool) -> (O.Arena & List<&2, U32>):
  commit_srcs(fx, ss, dt, bare, (F.Folded.ar(fx), Nil{}))

def commit_put(p: (O.Arena & List<&2, U32>), +self: U32) -> O.Found:
  match p:
    case (+ar, +srcs): replace_in(ar, self, srcs)

def commit_srcs_at(+fx: F.Folded, +self: U32, +dt: S.Dt) -> Maybe<&2, O.Found>:
  +ss = wk_srcs(fx, self)
  +d = derived_dtypes(fx, self, ss)
  +f = commit_put(commit_srcs_list(fx, ss, dt, Dts.some(d)), self)
  Bool.pick(Maybe<&2, O.Found>,
    Bool.and(Bool.not(wk_blocked(fx, dt, Dts.some(d), ss)), Bool.not(U32.is_eq(O.Found.i(f), self))),
    Some{f}, None{})

# commit_weak_srcs -- weak.py:22-24
def commit_weak_srcs(+fx: F.Folded, +self: U32) -> Maybe<&2, O.Found>:
  +ss = wk_srcs(fx, self)
  +dt = wk_meet(fx, ss)
  Bool.pick(Maybe<&2, O.Found>, Bool.and(wk_any_weak(fx, ss), Bool.not(dt_weak(dt))),
    commit_srcs_at(fx, self, dt), None{})

# a store's value is committed at the dtype its index states -- weak.py:37-38
def wk_store_cast(+fx: F.Folded, +self: U32) -> Maybe<&2, O.Found>:
  +dt = wk_dt(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), self)), U32.to_nat(0)), 0))
  +hit = wk_ccast(fx, wk_src1(fx, self), dt)
  Bool.pick(Maybe<&2, O.Found>,
    Bool.and(wk_sealed(dt), wk_op_is(fx, wk_src1(fx, self), O.OpsCONST{})),
    None{},
    Some{replace_in(O.Found.ar(hit), self,
      List.append(&2, U32, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), self)), U32.to_nat(0)), 0), O.Found.i(hit)],
        O.Arena.src_from(F.Folded.ar(fx), self, 2)))})

# ---- commit_weak_consts -- weak.py:7-8 ------------------------------------------------
type ODt is Data:
  ODt{od_some: Bool, od_dt: S.Dt}

def ODt.some(d: ODt) -> Bool:
  match d:
    case ODt{od_some, od_dt}: od_some

def od_of(m: Maybe<&1, S.Dt>) -> ODt:
  match m:
    case Some{d}: ODt{True{}, d}
    case None{}: ODt{False{}, S.void()}

def commit_weak_list(+fx: F.Folded, ss: List<&2, U32>, +dt: S.Dt,
  acc: (O.Arena & List<&2, U32>)) -> (O.Arena & List<&2, U32>):
  match ss acc:
    case Nil{} _: acc
    case +s <> t, (+ar, +done):
      +head = Bool.pick(O.Found, Bool.and(wk_op_is(fx, s, O.OpsCONST{}), wk_is_weak(fx, s)),
        wk_cc_in(ar, fx, s, dt), O.Found{ar, s})
      commit_weak_list(fx, t, dt, (O.Found.ar(head), List.append(&2, U32, done, [O.Found.i(head)])))

def commit_weak_consts.walked(some: Bool, dt: ODt, +fx: F.Folded, +self: U32, +ss: List<&2, U32>) -> O.Found:
  match dt:
    case ODt{od_some, od_dt}:
      Bool.pick(O.Found, some,
        commit_put(commit_weak_list(fx, ss, od_dt, (F.Folded.ar(fx), Nil{})), self),
        O.Found{F.Folded.ar(fx), self})

# ---- uncast_const -- weak.py:80-87 ---------------------------------------------------
def uncast_hit(+fx: F.Folded, +s: U32) -> Bool:
  Bool.and(Bool.and(wk_op_is(fx, s, O.OpsCAST{}), Bool.not(wk_is_weak(fx, s))),
    wk_is_weak_const(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), s)), U32.to_nat(0)), 0)))

def uncast_walk(+fx: F.Folded, ss: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}: Nil{}
    case +s <> t:
      +head = Bool.pick(U32, uncast_hit(fx, s), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), s)), U32.to_nat(0)), 0), s)
      List.append(&2, U32, [head], uncast_walk(fx, t))

def uncast_const(+src: List<&2, U32>, +fx: F.Folded, +self: U32, +ss: List<&2, U32>) -> Maybe<&2, O.Found>:
  +d = derived_dtypes(fx, self, src)
  +bad = Bool.or(Bool.or(H.u32_list_eq(src, ss), Bool.not(Dts.some(d))),
    Bool.or(Bool.not(wk_eq_dt(Dts.meet(d), wk_meet(fx, ss))),
      Bool.not(wk_eq_dt(Dts.result(d), wk_dt(fx, self)))))
  Bool.pick(Maybe<&2, O.Found>, bad, None{}, Some{wk_replace(fx, self, src)})

def uncast_const_fx(+fx: F.Folded, +self: U32) -> Maybe<&2, O.Found>:
  uncast_const(uncast_walk(fx, wk_srcs(fx, self)), fx, self, wk_srcs(fx, self))

# ---- cast_consts -- weak.py:89-96 ----------------------------------------------------
def wk_cdt(+d: S.Dt) -> S.Dt:
  match d:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CWeakInt{}: S.int32()
        case S.CWeakFloat{}: S.single()
        case _: d

def wk_cc_list(+fx: F.Folded, ss: List<&2, U32>, acc: (O.Arena & List<&2, U32>)) -> (O.Arena & List<&2, U32>):
  match ss acc:
    case Nil{} _: acc
    case +s <> t, (+ar, +done):
      +head = Bool.pick(O.Found, Bool.and(wk_op_is(fx, s, O.OpsCONST{}), Bool.not(F.is_invalid(ar, s))),
        O.UOp.cconst(ar, cconst_val(ar, s), wk_cdt(wk_dt(fx, s))), O.Found{ar, s})
      wk_cc_list(fx, t, (O.Found.ar(head), List.append(&2, U32, done, [O.Found.i(head)])))

def wk_cast_consts(+fx: F.Folded, +self: U32) -> Maybe<&2, O.Found>:
  +ss = wk_srcs(fx, self)
  +d = derived_dtypes(fx, self, ss)
  +f0 = commit_weak_consts.walked(Dts.some(d), ODt{Dts.some(d), Dts.meet(d)}, fx, self, ss)
  +fx2 = F.folded.from(O.Found.ar(f0), F.Folded.t(fx), O.Arena.n(F.Folded.ar(fx)))
  Bool.pick(Maybe<&2, O.Found>,
    Bool.and(wk_op_is(fx, self, O.OpsCAST{}), wk_op_is(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), self)), U32.to_nat(0)), 0), O.OpsCONST{})),
    None{},
    Some{commit_put(wk_cc_list(fx2, wk_srcs(fx2, O.Found.i(f0)), (O.Found.ar(f0), Nil{})), O.Found.i(f0))})

# ---- the matcher: three tables, one dispatch, one sweep -------------------------------
# GroupOp.Broadcastable == GroupOp.Binary | GroupOp.Ternary (tinygrad/uop/__init__.py:110)
def OP_BC() -> List<&2, O.Op>:
  [O.OpsADD{}, O.OpsMUL{}, O.OpsTRUNCDIV{}, O.OpsMAX{}, O.OpsTRUNCMOD{}, O.OpsCMPLT{},
   O.OpsCMPNE{}, O.OpsCMPEQ{}, O.OpsXOR{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsOR{},
   O.OpsAND{}, O.OpsTHREEFRY{}, O.OpsSUB{}, O.OpsFDIV{}, O.OpsPOW{}, O.OpsDIV{},
   O.OpsMOD{}, O.OpsWHERE{}, O.OpsMULACC{}]

# TODO(p3) weak.py:40  pm_commit_weak rule 2 -- (UPat(Ops.CAST, src=(UPat(GroupOp.ALU, dtype=dtypes.weaks,
def LOWER_OPS() -> List<&2, O.Op>:
  [O.OpsADD{}, O.OpsMUL{}, O.OpsTRUNCDIV{}, O.OpsMAX{}, O.OpsTRUNCMOD{}, O.OpsCMPLT{},
   O.OpsCMPNE{}, O.OpsCMPEQ{}, O.OpsXOR{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsOR{},
   O.OpsAND{}, O.OpsTHREEFRY{}, O.OpsSUB{}, O.OpsFDIV{}, O.OpsPOW{}, O.OpsDIV{},
   O.OpsMOD{}, O.OpsEXP2{}, O.OpsLOG2{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsRECIP{},
   O.OpsNEG{}, O.OpsTRUNC{}, O.OpsWHERE{}, O.OpsRANGE{}, O.OpsSTACK{}, O.OpsSPECIAL{}]

# pm_commit_weak -- weak.py:35-41. Tag 2 is the `# TODO(p3)` above and does not route.
def wk_commit_table() -> O.PMEntrys:
  O.PMEntrys{[
    O.PMEntry{0, OP_BC(),        Nil{}},   # 36  commit_weak_srcs
    O.PMEntry{1, [O.OpsSTORE{}], Nil{}}]}  # 38  the STORE lambda

# pm_uncast_const -- weak.py:89. ONE rule in Python; ONE here.
def wk_uncast_table() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{0, OP_BC(), Nil{}}]}   # 89

def wk_cast_table() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{0, Nil{}, Nil{}}]}

def wk_rule(ok: Bool, tag: U32, which: Bool, +fx: F.Folded, +self: U32) -> Maybe<&2, O.Found>:
  match ok:
    case False{}: None{}
    case True{}:
      match tag which:
        case 0 True{}: commit_weak_srcs(fx, self)
        case 2 False{}: wk_cast_consts(fx, self)
        case _ True{}: wk_store_cast(fx, self)
        case _ False{}: uncast_const_fx(fx, self)

def wk_keep(acc: Maybe<&2, O.Found>, v: Maybe<&2, O.Found>) -> Maybe<&2, O.Found>:
  match acc:
    case Some{f}: Some{f}
    case _: v

def wk_scan(+ts: O.PMEntrys, +which: Bool, +fx: F.Folded, +self: U32, todo: List<&2, O.PMEntry>,
  acc: Maybe<&2, O.Found>) -> Maybe<&2, O.Found>:
  match todo:
    case Nil{}: acc
    case +e <> t:
      +ok = Bool.and(O.op_in(O.PMEntry.ops(e), O.Node.op(O.Arena.node(F.Folded.ar(fx), self))),
        O.pm_early(ts, F.Folded.ar(fx), self, O.PMEntry.rej(e)))
      wk_scan(ts, which, fx, self, t, wk_keep(acc, wk_rule(ok, O.PMEntry.tag(e), which, fx, self)))

def pm_go(ready: Bool, m: Maybe<&2, O.Found>) -> Maybe<&2, O.Found>:
  match ready:
    case True{}: m
    case False{}: None{}

# `if u.op is CAST and u.src[0].op is CONST: return None` -- a committed const's CONST is its
# value, not an edge, so it is not a cast_consts consumer.
def wk_norm(m: Maybe<&2, O.Found>, u: U32) -> Maybe<&2, O.Found>:
  match m:
    case Some{+f}: Bool.pick(Maybe<&2, O.Found>, U32.is_eq(O.Found.i(f), u), None{}, Some{f})
    case None{}: None{}

def wk_once(+ts: O.PMEntrys, +which: U32, +fx: F.Folded, +u: U32) -> Maybe<&2, O.Found>:
  match which:
    case 2: wk_norm(wk_cast_consts(fx, u), u)
    case _: wk_norm(wk_scan(ts, U32.is_zero(which), fx, u, O.PMEntrys.es(ts), None{}), u)

def wk_fix(fuel: Nat, stop: Bool, +ts: O.PMEntrys, +which: U32, +fx: F.Folded, +u: U32,
  last: Maybe<&2, O.Found>) -> Maybe<&2, O.Found>:
  match fuel stop:
    case 0n _: last
    case 1n+p True{}: last
    case 1n+p False{}:
      +m = wk_once(ts, which, fx, u)
      +hit = Maybe.is_some(&2, O.Found, m)
      +f = Maybe.default(&2, O.Found, m, O.Found{F.Folded.ar(fx), u})
      +fx2 = F.folded.from(O.Found.ar(f), F.Folded.t(fx), O.Arena.n(F.Folded.ar(fx)))
      wk_fix(p, Bool.not(hit), ts, which, fx2, O.Found.i(f),
        Bool.pick(Maybe<&2, O.Found>, hit, Some{f}, last))

type WRep is Data:
  WRep{old: U32, new: U32}

def wrep_get(+rs: List<&2, WRep>, +k: U32) -> U32:
  match rs:
    case Nil{}: k
    case WRep{old, new} <> t: Bool.pick(U32, U32.is_eq(old, k), new, wrep_get(t, k))

def wrep_srcs(ss: List<&2, U32>, +rep: List<&2, WRep>) -> List<&2, U32>:
  match ss:
    case Nil{}: Nil{}
    case s <> t: List.append(&2, U32, [wrep_get(rep, s)], wrep_srcs(t, rep))

def wk_sweep(+ts: O.PMEntrys, +which: U32, nodes: List<&2, U32>, +ar: O.Arena, +root: U32,
  +rep: List<&2, WRep>, +fx: F.Folded) -> O.Found:
  match nodes:
    case Nil{}: O.Found{ar, wrep_get(rep, root)}
    case +n <> t:
      +f = O.UOp.new(ar, O.Node.op(O.Arena.node(ar, n)), wrep_srcs(O.Node.src(O.Arena.node(ar, n)), rep), O.Node.arg(O.Arena.node(ar, n)),
        O.Node.tag(O.Arena.node(ar, n)))
      +fx1 = F.folded.from(O.Found.ar(f), F.Folded.t(fx), O.Arena.n(F.Folded.ar(fx)))
      +m = wk_fix(O.Arena.budget(ar), False{}, ts, which, fx1, O.Found.i(f), None{})
      +g = Maybe.default(&2, O.Found, m, f)
      +fx2 = F.folded.from(O.Found.ar(g), F.Folded.t(fx1), O.Arena.n(F.Folded.ar(fx1)))
      wk_sweep(ts, which, t, O.Found.ar(g), root,
        WRep{n, Maybe.default(&2, U32, Maybe.map(&2, O.Found, U32, z => O.Found.i(z), m), O.Found.i(f))} <> rep, fx2)

# `weak.py:35` then `:89` then `:98`, each to fixpoint over its own table
def wk_commit(+ar: O.Arena, +root: U32) -> O.Found:
  +c = wk_sweep(wk_commit_table(), 0, O.toposort(O.Arena.budget(ar), ar, O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{root, False{}}]), False{}}), ar, root, Nil{},
    F.folded(ar))
  +u = wk_sweep(wk_cast_table(), 2, O.toposort(O.Arena.budget(O.Found.ar(c)), O.Found.ar(c), O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{O.Found.i(c), False{}}]), False{}}),
    O.Found.ar(c), O.Found.i(c), Nil{}, F.folded(O.Found.ar(c)))
  wk_sweep(wk_uncast_table(), 1, O.toposort(O.Arena.budget(O.Found.ar(u)), O.Found.ar(u), O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{O.Found.i(u), False{}}]), False{}}),
    O.Found.ar(u), O.Found.i(u), Nil{}, F.folded(O.Found.ar(u)))
