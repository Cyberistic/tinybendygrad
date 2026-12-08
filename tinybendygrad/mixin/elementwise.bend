# FACT. `_broadcasted`'s promotion (elementwise.py:24-34), `_binop` (:36), `remint`

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../uop/weak.bend as W
import ./../tensor.bend as T

# THE READERS `promote` NEEDS. `elementwise.py:30-33` reads four things off a

def ew_base.pick(m: Maybe<&1, U32>, i: U32) -> U32:
  match m:
    case Some{b}: b
    case None{}: i

def ew_base(+fx: F.Folded, +i: U32) -> U32:
  ew_base.pick(F.UOp.base(F.Folded.ar(fx), F.Folded.t(fx), i), i)

# `UOp.is_invalid` -- ops.py:267, `self.op is Ops.CONST and self.val is Invalid`.
def ew_is_invalid.go(op: O.Op, arg: O.Arg) -> Bool:
  match op arg:
    case O.OpsCONST{} O.APy{O.CInvalid{}}: True{}
    case _ _: False{}

def ew_is_invalid(+fx: F.Folded, +b: U32) -> Bool:
  ew_is_invalid.go(O.Arena.op(F.Folded.ar(fx), b), O.Arena.arg(F.Folded.ar(fx), b))

def ew_is_const(+fx: F.Folded, +b: U32) -> Bool:
  O.eq_op(O.Arena.op(F.Folded.ar(fx), b), O.OpsCONST{})

def ew_of(+f: O.Found) -> T.Tensor:
  T.tn_wrap_uop(O.Found.ar(f), O.Found.i(f))

def ew_fx(+t: T.Tensor) -> F.Folded:
  F.folded(T.Tensor.ar(t))

def ew_dt(+t: T.Tensor) -> S.Dt:
  W.wk_dt(ew_fx(t), T.Tensor.u(t))

# `t.cast(dt)` -- mixin/dtype.py:19, `self if self.dtype == dt else
def ew_cast.at(+ar: O.Arena, +t: T.Tensor, +dt: S.Dt) -> T.Tensor:
  +f = W.wk_cast_at(F.folded(ar), T.Tensor.u(t), dt)
  ew_of(f)

def ew_cast(+t: T.Tensor, +dt: S.Dt) -> T.Tensor:
  ew_cast.at(T.Tensor.ar(t), t, dt)

# `ufix` -- elementwise.py:21. `x if isinstance(x, type(self)) else

type Ew is Data:
  ETen{t: T.Tensor}
  ECon{v: O.Const}

def ew_is_t(e: Ew) -> Bool:
  match e:
    case ETen{t}: True{}
    case _: False{}

def ew_con(e: Ew) -> O.Const:
  match e:
    case ECon{v}: v
    case _: O.CInvalid{}

def ew_ten(e: Ew) -> T.Tensor:
  match e:
    case ETen{t}: t
    case _: T.tn_new(O.Arena.empty(), 0)

def ew_rebase(ar: O.Arena, +t: T.Tensor) -> T.Tensor:
  T.tn_new(ar, T.Tensor.u(t))

# the rebased INDEX needs a spelling of its own once the arena is a merge: after
def ew_rebase.at(ar: O.Arena, u: U32) -> T.Tensor:
  T.tn_new(ar, u)

def ew_newer(longer: Bool, +a: O.Arena, +b: O.Arena) -> O.Arena:
  match longer:
    case True{}: a
    case _: b

def ew_newer.of(+a: O.Arena, +b: O.Arena) -> O.Arena:
  ew_newer(U32.is_ge(O.Arena.next(a), O.Arena.next(b)), a, b)

type Tw is Data:
  Tw{a: T.Tensor, b: T.Tensor}

def Tw.a(x: Tw) -> T.Tensor:
  match x:
    case Tw{a, b}: a

def Tw.b(x: Tw) -> T.Tensor:
  match x:
    case Tw{a, b}: b

def ew_join(+x: T.Tensor, +y: T.Tensor) -> Tw:
  +m = O.Arena.merge(T.Tensor.ar(x), T.Tensor.ar(y))
  Tw{ew_rebase.at(O.Merge.ar(m), T.Tensor.u(x)),
     ew_rebase.at(O.Merge.ar(m), O.Merge.at(m, T.Tensor.u(y)))}

def ew_alu2(op: O.Op, +x: T.Tensor, +y: T.Tensor) -> T.Tensor:
  +j = ew_join(x, y)
  T.tn_alu(Tw.a(j), op, [T.Tensor.u(Tw.b(j))])

def ew_alu3(op: O.Op, +c: T.Tensor, +x: T.Tensor, +y: T.Tensor) -> T.Tensor:
  +m1 = O.Arena.merge(T.Tensor.ar(c), T.Tensor.ar(x))
  +m2 = O.Arena.merge(O.Merge.ar(m1), T.Tensor.ar(y))
  +cr = ew_rebase.at(O.Merge.ar(m2), T.Tensor.u(c))
  T.tn_alu(cr, op,
    [T.Tensor.u(ew_rebase.at(O.Merge.ar(m2), O.Merge.at(m1, T.Tensor.u(x)))),
     T.Tensor.u(ew_rebase.at(O.Merge.ar(m2), O.Merge.at(m2, T.Tensor.u(y))))])

def ew_ufix.at(ist: Bool, +t: T.Tensor, +e: Ew) -> T.Tensor:
  match ist:
    case True{}: ew_ten(e)
    case False{}: T.tn_const(T.Tensor.ar(t), ew_con(e))

def ew_ufix(+t: T.Tensor, +e: Ew) -> T.Tensor:
  ew_ufix.at(ew_is_t(e), t, e)

# `remint` -- elementwise.py:12. IT MOVED DOWN TO `uop/weak.bend` AS `W.wk_remint`,

def ew_remint(fuel: Nat, +ar: O.Arena, +u: U32, +dt: S.Dt) -> O.Found:
  W.wk_remint(fuel, ar, u, dt)

# `promote` -- elementwise.py:29-33, the inner closure of `_broadcasted`.
def ew_promote.b(same: Bool, +ar: O.Arena, +t: T.Tensor, +wd: S.Dt) -> T.Tensor:
  match same:
    case True{}: ew_rebase(ar, t)
    case False{}: ew_of(ew_remint(4n, ar, T.Tensor.u(t), wd))

def ew_promote.at(inv: Bool, wc: Bool, same: Bool, +ar: O.Arena, +t: T.Tensor, +od: S.Dt, +wd: S.Dt) -> T.Tensor:
  match inv wc:
    case True{}  _        : ew_rebase(ar, t)
    case False{} True{}   : ew_promote.b(same, ar, t, wd)
    case False{} False{}  : ew_cast.at(ar, t, od)

def ew_promote(+ar: O.Arena, +t: T.Tensor, +od: S.Dt) -> T.Tensor:
  +wd = W.weak_dtype(od)
  +fx = F.folded(ar)
  +b = ew_base(fx, T.Tensor.u(t))
  +dt = W.wk_dt(fx, T.Tensor.u(t))
  ew_promote.at(ew_is_invalid(fx, b), Bool.and(W.dt_weak(dt), ew_is_const(fx, b)),
    O.eq_dt(dt, wd), ar, t, od, wd)

# `_broadcasted` -- elementwise.py:24-34, and `_binop` -- elementwise.py:36.

type Br is Data:
  Br{l: T.Tensor, r: T.Tensor}

def ew_br_l(b: Br) -> T.Tensor:
  match b:
    case Br{x, y}: x

def ew_br_r(b: Br) -> T.Tensor:
  match b:
    case Br{x, y}: y

def ew_pair(rev: Bool, a: T.Tensor, b: T.Tensor) -> Br:
  match rev:
    case True{}: Br{b, a}
    case False{}: Br{a, b}

def ew_promo2(+od: S.Dt, +p: Br) -> Br:
  +l = ew_promote(T.Tensor.ar(ew_br_l(p)), ew_br_l(p), od)
  Br{l, ew_promote(T.Tensor.ar(l), ew_br_r(p), od)}

def ew_broadcasted.of(rev: Bool, +t: T.Tensor, +e: Ew) -> Br:
  +u = ew_ufix(t, e)
  +j = ew_join(t, u)
  +tf = Tw.a(j)
  +uf = Tw.b(j)
  +fx = ew_fx(tf)
  +od = F.least_upper.of(W.wk_dt(fx, T.Tensor.u(tf)), W.wk_dt(fx, T.Tensor.u(uf)))
  ew_promo2(od, ew_pair(rev, tf, uf))

def ew_broadcasted(+t: T.Tensor, +e: Ew, rev: Bool) -> Br:
  ew_broadcasted.of(rev, t, e)

def ew_binop(op: O.Op, +t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor:
  +p = ew_broadcasted(t, e, rev)
  ew_alu2(op, ew_br_l(p), ew_br_r(p))

# `logical_not` -- elementwise.py:57 AT `f5ac54685074` -- is
def ew_logical_not(+t: T.Tensor) -> T.Tensor:
  ew_binop(O.OpsCMPEQ{}, ew_cast(t, S.boolean()), ECon{O.CBool{False{}}}, False{})

# `neg` -- elementwise.py:82 -- is `self.logical_not() if self.dtype == bool else
def ew_neg.go(isbool: Bool, +t: T.Tensor) -> T.Tensor:
  match isbool:
    case True{}: ew_logical_not(t)
    case False{}: ew_binop(O.OpsMUL{}, t, ECon{O.CInt{H.i64_of_i32(4294967295)}}, False{})

def ew_neg(+t: T.Tensor) -> T.Tensor:
  +fx = ew_fx(t)
  ew_neg.go(S.Dt.is_bool(W.wk_dt(fx, T.Tensor.u(t))), t)

# `__ge__` -- elementwise.py:327 -- is `(self < x).logical_not()`, and `__le__` is
def ew_ge(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor:
  ew_logical_not(ew_binop(O.OpsCMPLT{}, t, e, rev))

# `eq` -- elementwise.py:335 AT `f5ac54685074` -- is
def ew_eq(+t: T.Tensor, +e: Ew) -> T.Tensor:
  ew_binop(O.OpsCMPEQ{}, t, e, False{})

# `bitwise_not` -- elementwise.py:157 -- is `self ^ self.dtype.max` when UNSIGNED
def ew_dt_max(+t: T.Tensor) -> Maybe<&2, U32>:
  +fx = ew_fx(t)
  S.Dt.max(W.wk_dt(fx, T.Tensor.u(t)))

def ew_dt_max_i64.of(m: Maybe<&2, U32>, d: H.I64) -> H.I64:
  match m:
    case Some{v}: H.i64_of_i32(v)
    case _: d

def ew_dt_max_i64(+t: T.Tensor) -> H.I64:
  ew_dt_max_i64.of(ew_dt_max(t), H.i64_of_i32(4294967295))

def ew_xor_const(un: Bool, +t: T.Tensor) -> T.Tensor:
  match un:
    case True{}: ew_binop(O.OpsXOR{}, t, ECon{O.CInt{ew_dt_max_i64(t)}}, False{})
    case _: ew_binop(O.OpsXOR{}, t, ECon{O.CInt{H.i64_of_i32(4294967295)}}, False{})

def ew_bitwise_not.go(b: Bool, un: Bool, +t: T.Tensor) -> T.Tensor:
  match b:
    case True{}: ew_logical_not(t)
    case _: ew_xor_const(un, t)

def ew_bitwise_not(+t: T.Tensor) -> T.Tensor:
  +fx = ew_fx(t)
  ew_bitwise_not.go(S.Dt.is_bool(W.wk_dt(fx, T.Tensor.u(t))),
    S.Dt.is_unsigned(W.wk_dt(fx, T.Tensor.u(t))), t)

# its twelve call sites. `elementwise.py:103` and `:123` spell out that `sub` is

def ew_add(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor: ew_binop(O.OpsADD{}, t, e, rev)
def ew_mul(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor: ew_binop(O.OpsMUL{}, t, e, rev)
def ew_mul2(+t: T.Tensor, +e: T.Tensor, rev: Bool) -> T.Tensor: ew_binop(O.OpsMUL{}, t, ETen{e}, rev)
def ew_bitwise_and(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor: ew_binop(O.OpsAND{}, t, e, rev)
def ew_bitwise_or(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor: ew_binop(O.OpsOR{}, t, e, rev)
def ew_bitwise_xor(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor: ew_binop(O.OpsXOR{}, t, e, rev)
def ew_lshift(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor: ew_binop(O.OpsSHL{}, t, e, rev)
def ew_rshift(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor: ew_binop(O.OpsSHR{}, t, e, rev)
def ew_maximum(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor: ew_binop(O.OpsMAX{}, t, e, rev)
def ew_pow(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor: ew_binop(O.OpsPOW{}, t, e, rev)
def ew_lt(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor: ew_binop(O.OpsCMPLT{}, t, e, rev)
# `ne` -- elementwise.py:332 AT `f5ac54685074` -- is `self.eq(x).logical_not()`, and
def ew_ne(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor:
  ew_logical_not(ew_binop(O.OpsCMPEQ{}, t, e, rev))

# `__gt__` -- elementwise.py:324 -- is `self._binop(Ops.CMPLT, x, True)`: the SAME op
def ew_gt(+t: T.Tensor, +e: Ew) -> T.Tensor: ew_binop(O.OpsCMPLT{}, t, e, True{})

# `sub` -- elementwise.py:121-123. `_broadcasted`, then `a.alu(Ops.ADD, -b)`, and
def ew_sub.of(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor:
  +p = ew_broadcasted(t, e, rev)
  +b = ew_neg(ew_br_r(p))
  ew_alu2(O.OpsADD{}, ew_br_l(p), b)

def ew_sub(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor:
  ew_sub.of(t, e, rev)


def ew_detach(+t: T.Tensor) -> T.Tensor: T.tn_alu(t, O.OpsDETACH{}, Nil{})
def ew_contiguous_backward(+t: T.Tensor) -> T.Tensor: T.tn_alu(t, O.OpsCONTIGUOUS_BACKWARD{}, Nil{})
def ew_reciprocal(+t: T.Tensor) -> T.Tensor: T.tn_alu(t, O.OpsRECIP{}, Nil{})
def ew_trunc(+t: T.Tensor) -> T.Tensor: T.tn_alu(t, O.OpsTRUNC{}, Nil{})
def ew_sqrt(+t: T.Tensor) -> T.Tensor: T.tn_alu(t, O.OpsSQRT{}, Nil{})
def ew_sin(+t: T.Tensor) -> T.Tensor: T.tn_alu(t, O.OpsSIN{}, Nil{})
def ew_log2(+t: T.Tensor) -> T.Tensor: T.tn_alu(t, O.OpsLOG2{}, Nil{})
def ew_exp2(+t: T.Tensor) -> T.Tensor: T.tn_alu(t, O.OpsEXP2{}, Nil{})
# `square` -- elementwise.py:584 -- is `self * self`, so it is a `_binop` whose two
def ew_square(+t: T.Tensor) -> T.Tensor: ew_binop(O.OpsMUL{}, t, ETen{t}, False{})

# `where` -- elementwise.py:436-437. `x, y = self.ufix(x)._broadcasted(y)` and then
def ew_where.of(+t: T.Tensor, +x: Ew, +y: Ew) -> T.Tensor:
  +p = ew_broadcasted(ew_ufix(t, x), y, False{})
  ew_alu3(O.OpsWHERE{}, t, ew_br_l(p), ew_br_r(p))

def ew_where(+t: T.Tensor, +x: Ew, +y: Ew) -> T.Tensor:
  ew_where.of(t, x, y)

# `masked_fill` -- elementwise.py:455 -- is `mask.where(value, self)`.
def ew_masked_fill(+t: T.Tensor, +mask: T.Tensor, +value: Ew) -> T.Tensor:
  ew_where(mask, value, ETen{t})

# `div` -- elementwise.py:229-259. `rounding_mode` is `None | "trunc" | "floor"`, so
type Rm is Data:
  RNone{}
  RTrunc{}
  RFloor{}

# `floor` -- elementwise.py:672 -- is `(self < (b := self.trunc())).where(b-1, b)`.
def ew_floor(+t: T.Tensor) -> T.Tensor:
  +b = ew_trunc(t)
  +l = ew_binop(O.OpsCMPLT{}, t, ETen{b}, False{})
  +bb = ew_rebase(T.Tensor.ar(l), b)
  +bm1 = ew_sub(bb, ECon{O.CInt{H.i64_of_i32(1)}}, False{})
  ew_where.of(l, ETen{bm1}, ETen{bb})

def ew_needs_float(+t: T.Tensor) -> Bool:
  +dt = ew_dt(t)
  Bool.or(S.Dt.is_int(dt), S.Dt.is_bool(dt))

def ew_cast_if_int.at(need: Bool, +t: T.Tensor) -> T.Tensor:
  match need:
    case True{}: ew_cast(t, S.single())
    case _: t

def ew_cast_if_int(+t: T.Tensor) -> T.Tensor:
  ew_cast_if_int.at(ew_needs_float(t), t)

def ew_div_round(rm: Rm, +d: T.Tensor) -> T.Tensor:
  match rm:
    case RTrunc{}: ew_trunc(d)
    case RFloor{}: ew_floor(d)
    case _: d

def ew_div_float(rm: Rm, +a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  +c = ew_cast_if_int(a)
  +r = ew_reciprocal(ew_rebase(T.Tensor.ar(c), b))
  ew_div_round(rm, ew_alu2(O.OpsMUL{}, c, r))

def ew_div_int(rm: Rm, +a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  match rm:
    case RTrunc{}: ew_alu2(O.OpsTRUNCDIV{}, a, b)
    case RFloor{}: ew_alu2(O.OpsDIV{}, a, b)
    case _: ew_div_float(rm, a, b)

def ew_div.go(ai: Bool, bi: Bool, rm: Rm, +a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  match ai bi:
    case True{} True{}  : ew_div_int(rm, a, b)
    case _ _            : ew_div_float(rm, a, b)

def ew_div.p(rm: Rm, +a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  +fx = ew_fx(a)
  +da = W.wk_dt(fx, T.Tensor.u(a))
  ew_div.go(S.Dt.is_int(da), S.Dt.is_int(da), rm, a, b)

def ew_div(+t: T.Tensor, +e: Ew, rev: Bool, rm: Rm) -> T.Tensor:
  +p = ew_broadcasted(t, e, rev)
  ew_div.p(rm, ew_br_l(p), ew_br_r(p))

# `mod` -- elementwise.py:212-214. `a, b = self._broadcasted(x, reverse)` and THEN
def ew_mod.float(+a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  +d = ew_div.p(RFloor{}, a, b)
  +m = ew_mul2(d, b, False{})
  ew_sub.of(a, ETen{m}, False{})

def ew_mod.go(isint: Bool, +a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  match isint:
    case True{}: ew_alu2(O.OpsMOD{}, a, b)
    case _: ew_mod.float(a, b)

def ew_mod.p(+a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  +fx = ew_fx(a)
  +da = W.wk_dt(fx, T.Tensor.u(a))
  ew_mod.go(S.Dt.is_int(da), a, b)

def ew_mod(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor:
  +p = ew_broadcasted(t, e, rev)
  ew_mod.p(ew_br_l(p), ew_br_r(p))

# `fmod` -- elementwise.py:225-227. The same shape with `Ops.TRUNCMOD` and a TRUNCATING
def ew_fmod.float(+a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  +d = ew_div.p(RTrunc{}, a, b)
  +m = ew_mul2(d, b, False{})
  ew_sub.of(a, ETen{m}, False{})

def ew_fmod.go(isint: Bool, +a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  match isint:
    case True{}: ew_alu2(O.OpsTRUNCMOD{}, a, b)
    case _: ew_fmod.float(a, b)

def ew_fmod.p(+a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  +fx = ew_fx(a)
  +da = W.wk_dt(fx, T.Tensor.u(a))
  ew_fmod.go(S.Dt.is_int(da), a, b)

def ew_fmod(+t: T.Tensor, +e: Ew, rev: Bool) -> T.Tensor:
  +p = ew_broadcasted(t, e, rev)
  ew_fmod.p(ew_br_l(p), ew_br_r(p))

def ew_k.log2() -> F32: 0.6931472

def ew_k.log10_2() -> F32: 0.30103

def ew_k.inv_log2() -> F32: F32.div(1.0, ew_k.log2())

def ew_k.sqrt_2() -> F32: F32.sqrt(2.0)

def ew_k.sqrt_2_over_pi() -> F32: 0.7978846

def ew_k.gelu() -> F32: 0.044715

def ew_k.quick_gelu() -> F32: 1.702

def ew_k.pi_2() -> F32: F32.div(F32.pi(), 2.0)

# `elu`'s AND `celu`'s DEFAULT `alpha` -- elementwise.py:962 and :974, both `alpha=1.0`.
def ew_k.elu_alpha() -> F32: 1.0

def ew_k.selu_alpha() -> F32: 1.6732632

def ew_k.selu_gamma() -> F32: 1.050701


def ew_row(nm: String, b: Bool) -> IO(Unit):
  IO.print(String.concat([nm, "=", Bool.show(b)]))

def ew_sig.bits.of(a: O.Arg) -> String:
  match a:
    case O.APy{O.CFloat{f}}: String.concat(["=", U32.show(F32.bits(f))])
    case _: SNil{}

def ew_sig.bits(+ar: O.Arena, u: U32) -> String: ew_sig.bits.of(O.Arena.arg(ar, u))

def ew_sig.go(xs: List<&2, U32>, +ar: O.Arena, acc: String) -> String:
  match xs:
    case Nil{}: acc
    case +u <> t: ew_sig.go(t, ar,
      String.concat([acc, O.Ops.name.of(O.Arena.op(ar, u)), "/", U32.show(O.Arena.nsrc(ar, u)),
        ew_sig.bits(ar, u), " "]))

def ew_sig.print(nm: String, +xs: List<&2, U32>, +ar: O.Arena) -> IO(Unit):
  IO.print(String.concat([nm, "=", ew_sig.go(xs, ar,
    String.concat([U32.show(U32.from_nat(List.length(&2, U32, xs))), " "]))]))

def ew_nnodes(+ar: O.Arena, i: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.UOp.toposort(O.Arena.budget(ar), ar, i)))

def ew_sig(nm: String, +t: T.Tensor) -> IO(Unit):
  ew_sig.print(nm, O.UOp.toposort(O.Arena.budget(T.Tensor.ar(t)), T.Tensor.ar(t), T.Tensor.u(t)), T.Tensor.ar(t))

def ew_cnt(nm: String, +t: T.Tensor) -> IO(Unit):
  IO.print(String.concat([nm, "=", U32.show(ew_nnodes(T.Tensor.ar(t), T.Tensor.u(t)))]))

def ew_opname(nm: String, +t: T.Tensor, u: U32) -> IO(Unit):
  IO.print(String.concat([nm, "=", O.Ops.name.of(O.Arena.op(T.Tensor.ar(t), u))]))

def ew_dtnm(dt: S.Dt) -> String:
  match dt:
    case S.Dt{pri, bits, cls, nm}: nm

def ew_dtsrc(nm: String, +t: T.Tensor, k: U32) -> IO(Unit):
  +fx = F.folded(T.Tensor.ar(t))
  IO.print(String.concat([nm, "=", ew_dtnm(W.wk_dt(fx, O.Arena.src(F.Folded.ar(fx), T.Tensor.u(t), k)))]))

def ew_buf.arg(slot: U32, dt: S.Dt) -> O.ParamArg:
  O.ParamArg{slot, dt, None{}, None{}, S.AGlobal{}, Some{S.D1{0}},
    False{}, None{}, None{}, False{}, None{}, None{}}

def ew_buf(+ar: O.Arena, dt: S.Dt) -> O.Found:
  O.UOp.new.param(ar, O.OpsBUFFER{}, Some{4}, O.AParam{ew_buf.arg(0, dt)}, O.TNone{})

def ew_f32(ar: O.Arena) -> O.Found: ew_buf(ar, S.single())
def ew_i8(ar: O.Arena) -> O.Found: ew_buf(ar, S.int8())
def ew_i32(ar: O.Arena) -> O.Found: ew_buf(ar, S.int32())

def ew_ci(ar: O.Arena, v: U32) -> O.Found: O.UOp.const(ar, O.CInt{H.i64_of_i32(v)})

def ew_cf(ar: O.Arena, +f: F32) -> O.Found: O.UOp.const(ar, O.CFloat{f})
def ew_cbool(ar: O.Arena, b: Bool) -> O.Found: O.UOp.const(ar, O.CBool{b})

# `Invalid` -- tinygrad/dtype.py:36, the singleton an OPTIONAL dtype's absent
def ew_cinvalid(ar: O.Arena) -> O.Found: O.UOp.const(ar, O.CInvalid{})

def ew_t(+f: O.Found) -> T.Tensor: T.tn_new(O.Found.ar(f), O.Found.i(f))
def ew_ct(+b: O.Found) -> T.Tensor: T.tn_wrap_uop(O.Found.ar(b), O.Found.i(b))

def ew_ctrue() -> Ew: ECon{O.CBool{True{}}}
def ew_cfalse() -> Ew: ECon{O.CBool{False{}}}

# --- 1: THE TWELVE OPS tensor.bend's dunder table names -------------------------
def g_add() -> T.Tensor:
  +c5 = ew_ci(O.Arena.empty(), 5)
  +c3 = ew_ci(O.Found.ar(c5), 3)
  ew_add(ew_ct(c3), ETen{ew_ct(c5)}, False{})

def t_add() -> IO(Unit): ew_sig("ew_add", g_add())

def g_add_f() -> T.Tensor:
  +b = ew_f32(O.Arena.empty())
  +c = ew_ci(O.Found.ar(b), 3)
  ew_add(ew_ct(b), ETen{ew_ct(c)}, False{})

def g_add_rev() -> T.Tensor:
  +c = ew_ci(O.Arena.empty(), 3)
  +b = ew_f32(O.Found.ar(c))
  ew_add(ew_ct(b), ETen{ew_ct(c)}, True{})

def g_add_int8() -> T.Tensor:
  +a = ew_i8(O.Arena.empty())
  +b = ew_i32(O.Found.ar(a))
  ew_add(ew_ct(a), ETen{ew_ct(b)}, False{})

def g_mul() -> T.Tensor:
  +c5 = ew_ci(O.Arena.empty(), 5)
  +c3 = ew_ci(O.Found.ar(c5), 3)
  ew_mul(ew_ct(c3), ETen{ew_ct(c5)}, False{})

def t_mul() -> IO(Unit): ew_sig("ew_mul", g_mul())

def g_bin1(op: O.Op, v: U32) -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  +c = ew_ci(O.Found.ar(b), v)
  ew_binop(op, ew_ct(b), ETen{ew_ct(c)}, False{})

def t_xor() -> IO(Unit): ew_sig("ew_xor", g_bin1(O.OpsXOR{}, 3))
def t_max() -> IO(Unit): ew_sig("ew_max", g_bin1(O.OpsMAX{}, 3))
def t_pow() -> IO(Unit): ew_sig("ew_pow", g_bin1(O.OpsPOW{}, 2))
def g_ne() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  +c = ew_ci(O.Found.ar(b), 3)
  ew_ne(ew_ct(b), ETen{ew_ct(c)}, False{})

def g_rev(+t: T.Tensor, +e: Ew) -> T.Tensor:
  ew_ge(t, e, True{})

def g_gt() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  +c = ew_ci(O.Found.ar(b), 3)
  ew_gt(ew_ct(c), ETen{ew_ct(b)})

def g_le() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  +c = ew_ci(O.Found.ar(b), 3)
  g_rev(ew_ct(c), ETen{ew_ct(b)})

def g_ge() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  +c = ew_ci(O.Found.ar(b), 3)
  ew_ge(ew_ct(b), ETen{ew_ct(c)}, False{})

def g_eq() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  +c = ew_ci(O.Found.ar(b), 3)
  ew_eq(ew_ct(b), ETen{ew_ct(c)})

type Un is Data:
  UDetach{}
  UContigBwd{}
  URecip{}
  UTrunc{}
  USqrt{}
  USin{}
  ULog2{}
  UExp2{}

def ew_unary.at(u: Un, +t: T.Tensor) -> T.Tensor:
  match u:
    case UDetach{}: ew_detach(t)
    case UContigBwd{}: ew_contiguous_backward(t)
    case URecip{}: ew_reciprocal(t)
    case UTrunc{}: ew_trunc(t)
    case USqrt{}: ew_sqrt(t)
    case USin{}: ew_sin(t)
    case ULog2{}: ew_log2(t)
    case _: ew_exp2(t)

def g_unary(u: Un) -> T.Tensor:
  b = ew_i32(O.Arena.empty())
  ew_unary.at(u, ew_ct(b))

# `sigmoid` is `(1 + (self * (-1/math.log(2))).exp2()).reciprocal()` (elementwise.py:695),
def ew_sigmoid(+t: T.Tensor) -> T.Tensor:
  ew_reciprocal(ew_add(ew_exp2(ew_mul2(t, ew_ct(ew_cf(T.Tensor.ar(t), F32.neg(ew_k.inv_log2()))), False{})), ECon{O.CInt{H.i64_of_i32(1)}}, True{}))

def ew_threefry(+t: T.Tensor, +e: Ew) -> T.Tensor: ew_binop(O.OpsTHREEFRY{}, t, e, False{})

# `swish` is `self * self.sigmoid()` (elementwise.py:806) and `silu` is `self.swish()`
def ew_swish(+t: T.Tensor) -> T.Tensor: ew_mul2(t, ew_sigmoid(t), False{})
def ew_silu(+t: T.Tensor) -> T.Tensor: ew_swish(t)

# `quick_gelu` (elementwise.py:769) and `tanh` (:757) are one line each over the landed
def ew_quick_gelu(+t: T.Tensor) -> T.Tensor: ew_mul2(t, ew_sigmoid(ew_mul2(t, ew_ct(ew_cf(T.Tensor.ar(t), ew_k.quick_gelu())), False{})), False{})

# `tanh` is `2.0 * ((2.0 * self).sigmoid()) - 1.0` (elementwise.py:757) -- one line over
def ew_tanh(+t: T.Tensor) -> T.Tensor:
  +c2 = ew_ct(ew_cf(T.Tensor.ar(t), 2.0))
  +s = ew_sigmoid(ew_mul2(t, c2, True{}))
  ew_sub(ew_mul2(s, c2, True{}), ECon{O.CFloat{1.0}}, False{})

# `log`, `log10` and `exp` (elementwise.py:840, :852, :511) are the first three methods the
def ew_log.mul(+t: T.Tensor, +c: F32) -> T.Tensor:
  ew_mul2(t, ew_ct(ew_cf(T.Tensor.ar(t), c)), False{})

def ew_log(+t: T.Tensor) -> T.Tensor:
  ew_log.mul(ew_log2(t), ew_k.log2())

def ew_log10(+t: T.Tensor) -> T.Tensor:
  ew_log.mul(ew_log2(t), ew_k.log10_2())

# `exp` -- elementwise.py:511-522, and it is THREE casts, not one:
def ew_exp.mul(+t: T.Tensor, +c: F32) -> T.Tensor:
  ew_mul2(t, ew_ct(ew_cf(T.Tensor.ar(t), c)), False{})

def ew_exp(+t: T.Tensor) -> T.Tensor:
  +d1 = F.least_upper_float(ew_dt(t))
  +a = ew_cast(t, d1)
  +b = ew_cast(a, F.least_upper.of(ew_dt(a), S.single()))
  ew_cast(ew_exp2(ew_exp.mul(b, ew_k.inv_log2())), d1)

# THE ACTIVATION FAMILY -- elementwise.py:672-1068. Upstream has EIGHTEEN
def ew_relu(+t: T.Tensor) -> T.Tensor:
  ew_where.of(ew_gt(t, ECon{O.CInt{H.i64_of_i32(0)}}), ETen{t}, ECon{O.CInt{H.i64_of_i32(0)}})

# `asin` -- elementwise.py:929-940.
def ew_asin.poly(+a: T.Tensor) -> T.Tensor:
  +p1 = ew_add(ew_mul2(ew_ct(ew_cf(T.Tensor.ar(a), 0.0)), a, False{}), ECon{O.CFloat{F32.neg(0.0012624911)}}, False{})
  +p2 = ew_add(ew_mul2(p1, a, False{}), ECon{O.CFloat{0.0066700901}}, False{})
  +p3 = ew_add(ew_mul2(p2, a, False{}), ECon{O.CFloat{F32.neg(0.0170881256)}}, False{})
  +p4 = ew_add(ew_mul2(p3, a, False{}), ECon{O.CFloat{0.030891881}}, False{})
  +p5 = ew_add(ew_mul2(p4, a, False{}), ECon{O.CFloat{F32.neg(0.0501743046)}}, False{})
  +p6 = ew_add(ew_mul2(p5, a, False{}), ECon{O.CFloat{0.0889789874}}, False{})
  +p7 = ew_add(ew_mul2(p6, a, False{}), ECon{O.CFloat{F32.neg(0.2145988016)}}, False{})
  ew_add(ew_mul2(p7, a, False{}), ECon{O.CFloat{ew_k.pi_2()}}, False{})

# `asin` -- elementwise.py:929-940.  the domain is not clamped, and that is
def ew_asin(+t: T.Tensor) -> T.Tensor:
  +s = ew_where.of(ew_ge(t, ECon{O.CInt{H.i64_of_i32(0)}}, False{}), ECon{O.CFloat{1.0}}, ECon{O.CFloat{F32.neg(1.0)}})
  +a = ew_mul2(s, t, False{})
  +p = ew_asin.poly(a)
  +r = ew_mul2(ew_sqrt(ew_sub.of(a, ECon{O.CFloat{1.0}}, True{})), p, False{})
  ew_mul2(s, ew_sub.of(r, ECon{O.CFloat{ew_k.pi_2()}}, True{}), False{})

# `acos` -- elementwise.py:942-950. `math.pi / 2 - self.asin()`.  The MINUS IS
def ew_acos(+t: T.Tensor) -> T.Tensor:
  ew_sub.of(ew_asin(t), ECon{O.CFloat{ew_k.pi_2()}}, True{})

# `atan` -- elementwise.py:952-960. `(self / (1 + self * self).sqrt()).asin()`.
def ew_atan(+t: T.Tensor) -> T.Tensor:
  +ss = ew_mul2(t, t, False{})
  +q = ew_div(t, ETen{ew_sqrt(ew_add(ss, ECon{O.CInt{H.i64_of_i32(1)}}, True{}))}, False{}, RNone{})
  ew_asin(q)

# `elu` -- elementwise.py:962-972. `(self > 0).where(self, alpha*((self -
def ew_elu(+t: T.Tensor, +alpha: F32) -> T.Tensor:
  +g = ew_gt(t, ECon{O.CInt{H.i64_of_i32(0)}})
  +r = ew_relu(t)
  +e = ew_exp(ew_sub.of(t, ETen{r}, False{}))
  +m = ew_sub.of(e, ECon{O.CInt{H.i64_of_i32(1)}}, False{})
  +am = ew_mul2(m, ew_ct(ew_cf(T.Tensor.ar(m), alpha)), True{})
  ew_where.of(g, ETen{t}, ETen{am})

# `celu` -- elementwise.py:974-984. `alpha * (self / alpha).elu()`.  THE
def ew_celu(+t: T.Tensor, +alpha: F32) -> T.Tensor:
  +q = ew_div(t, ETen{ew_ct(ew_cf(T.Tensor.ar(t), alpha))}, False{}, RNone{})
  +e = ew_elu(q, ew_k.elu_alpha())
  ew_mul2(e, ew_ct(ew_cf(T.Tensor.ar(e), alpha)), True{})

# `selu` -- elementwise.py:986-996. `gamma * self.elu(alpha)`.  TWO PARAMETERS
def ew_selu(+t: T.Tensor, +alpha: F32, +gamma: F32) -> T.Tensor:
  +e = ew_elu(t, alpha)
  ew_mul2(e, ew_ct(ew_cf(T.Tensor.ar(e), gamma)), True{})

def g_i32() -> T.Tensor: ew_ct(ew_ci(O.Arena.empty(), 5))

def g_f32c() -> T.Tensor: ew_ct(ew_cf(O.Arena.empty(), 1.0))
def g_i32c(v: U32, +t: T.Tensor) -> T.Tensor: ew_ct(ew_ci(T.Tensor.ar(t), v))

def t_log() -> IO(Unit): ew_sig("ew_log", ew_log(g_i32()))
def t_log10() -> IO(Unit): ew_sig("ew_log10", ew_log10(g_i32()))
def t_exp() -> IO(Unit): ew_sig("ew_exp", ew_exp(g_i32()))
def g_wf_wi() -> T.Tensor:
  +f = g_f32c()
  g_i32c(2, f)

def t_recip() -> IO(Unit): ew_sig("ew_recip", g_unary(URecip{}))
def t_trunc() -> IO(Unit): ew_sig("ew_trunc", g_unary(UTrunc{}))
def t_sqrt() -> IO(Unit): ew_sig("ew_sqrt", g_unary(USqrt{}))
def t_sin() -> IO(Unit): ew_sig("ew_sin", g_unary(USin{}))
def t_log2() -> IO(Unit): ew_sig("ew_log2", g_unary(ULog2{}))
def t_exp2() -> IO(Unit): ew_sig("ew_exp2", g_unary(UExp2{}))

def g_threefry() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  c = ew_ci(O.Found.ar(b), 3)
  ew_threefry(ew_ct(b), ETen{ew_ct(c)})

def g_neg_i() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  ew_neg(ew_ct(b))

def g_neg_b() -> T.Tensor:
  +n = ew_cbool(O.Arena.empty(), True{})
  ew_neg(ew_ct(n))

def g_lnot_b() -> T.Tensor:
  +n = ew_cbool(O.Arena.empty(), True{})
  ew_logical_not(ew_ct(n))

# the int row is the one with a CAST in it: `cast(bool)` on a non-bool.
def g_lnot_i() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  ew_logical_not(ew_ct(b))

def g_where() -> T.Tensor:
  +ct = ew_cbool(O.Arena.empty(), True{})
  +c1 = ew_ci(O.Found.ar(ct), 1)
  c2 = ew_ci(O.Found.ar(c1), 2)
  ew_where(ew_ct(ct), ETen{ew_ct(c1)}, ETen{ew_ct(c2)})

def t_where() -> IO(Unit): ew_sig("ew_where", g_where())

def g_square() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  ew_square(ew_ct(b))

def g_mod() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  +c = ew_ci(O.Found.ar(b), 3)
  t = ew_ct(b)
  fx = F.folded(O.Found.ar(c))
  ew_mod(t, ETen{ew_ct(c)}, False{})

def t_mod() -> IO(Unit): ew_sig("ew_mod", g_mod())

def g_fmod() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  +c = ew_ci(O.Found.ar(b), 3)
  t = ew_ct(b)
  fx = F.folded(O.Found.ar(c))
  ew_fmod(t, ETen{ew_ct(c)}, False{})

def g_promo_weak_keep() -> T.Tensor:
  +c5 = ew_ci(O.Arena.empty(), 5)
  c3 = ew_ci(O.Found.ar(c5), 3)
  ew_add(ew_ct(c3), ETen{ew_ct(c5)}, False{})

def g_promo_weak_keep2() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  c = ew_ci(O.Found.ar(b), 3)
  ew_add(ew_ct(b), ETen{ew_ct(c)}, False{})

def g_promo_remint() -> T.Tensor:
  +b = ew_f32(O.Arena.empty())
  c = ew_ci(O.Found.ar(b), 3)
  ew_add(ew_ct(b), ETen{ew_ct(c)}, False{})

def g_promo_cast() -> T.Tensor:
  +a = ew_i8(O.Arena.empty())
  b = ew_i32(O.Found.ar(a))
  ew_add(ew_ct(a), ETen{ew_ct(b)}, False{})

def g_promo_bool_cast() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  n = ew_cbool(O.Found.ar(b), True{})
  ew_add(ew_ct(b), ETen{ew_ct(n)}, False{})

def g_promo_bool_keep() -> T.Tensor:
  +ct = ew_cbool(O.Arena.empty(), True{})
  cf = ew_cbool(O.Found.ar(ct), False{})
  ew_add(ew_ct(ct), ETen{ew_ct(cf)}, False{})

def g_promo_invalid() -> T.Tensor:
  +b = ew_f32(O.Arena.empty())
  n = ew_cinvalid(O.Found.ar(b))
  ew_add(ew_ct(b), ETen{ew_ct(n)}, False{})

# and mutation M5 measured zero. `DETACH` is the node for this: ops.py:787 says
def g_remint_recurse() -> T.Tensor:
  +b = ew_f32(O.Arena.empty())
  +c = ew_ci(O.Found.ar(b), 3)
  +m = ew_detach(ew_ct(c))
  ew_add(ew_ct(b), ETen{m}, False{})

def g_both() -> T.Tensor:
  +b = ew_i32(O.Arena.empty())
  +t = ew_ct(b)
  ew_add(t, ETen{t}, False{})

def g_sub8() -> T.Tensor:
  +a = ew_i8(O.Arena.empty())
  +b = ew_i32(O.Found.ar(a))
  ew_sub.of(ew_ct(a), ETen{ew_ct(b)}, False{})

def g_sub() -> T.Tensor:
  +c5 = ew_ci(O.Arena.empty(), 5)
  c3 = ew_ci(O.Found.ar(c5), 3)
  ew_sub.of(ew_ct(c3), ETen{ew_ct(c5)}, False{})

def ew_opname_root(nm: String, +t: T.Tensor) -> IO(Unit):
  ew_opname(nm, t, T.Tensor.u(t))

def ew_opname_src(nm: String, +t: T.Tensor, k: U32) -> IO(Unit):
  ew_opname(nm, t, O.Arena.src(T.Tensor.ar(t), T.Tensor.u(t), k))

# (elementwise.py:31) is a CONJUNCTION, and every other fixture in this file holds a
def g_promo_nonconst() -> T.Tensor:
  +w = ew_buf(O.Arena.empty(), S.weakint())
  +s = ew_add(ew_ct(w), ETen{ew_ct(w)}, False{})
  +b = ew_i32(T.Tensor.ar(s))
  ew_add(s, ETen{ew_ct(b)}, False{})

