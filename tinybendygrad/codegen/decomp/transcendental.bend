
#  26  helpers   fold    polyN                      PORTED IN FULL (helpers.py:153)


# 5. `dtypes.finfo` (dtype.py:202) IS NOT `(bits-1-x, ...)`: bfloat16 and

#    `ops.py:233` writes `UOp.const` as `CONST(b).cast(dtype)`. `ops.bend`'s

# WHERE THE GATES COME FROM. `codegen/__init__.py:360` calls

import Base
import ./../../helpers.bend as H
import ./../../LAWS/spec.bend as S
import ./../../uop/ops.bend as O


def tx_ci(+ar: O.Arena, +v: U32) -> O.Found:
  O.UOp.const(ar, O.CInt{H.i64_of_i32(v)})

def tx_ci64(+ar: O.Arena, +x: H.I64) -> O.Found:
  O.UOp.const(ar, O.CInt{x})

def tx_cf(+ar: O.Arena, +v: F32) -> O.Found:
  O.UOp.const(ar, O.CFloat{v})

def tx_cf_neg0(+ar: O.Arena) -> O.Found:
  +i = O.Arena.next(ar)
  O.Found{O.intern.put(ar, O.Node{O.OpsCONST{}, Nil{}, O.APy{O.CFloat{F32.neg(0.0)}}, O.TNone{}, 0, O.Ops.value(O.OpsCONST{})}), i}

def tx_powi.go(wide: Bool, +y: U32) -> H.I64:
  match wide:
    case True{}: H.i64_of_hi_lo(U32.shln(1, U32.to_nat(U32.sub(y, 32))), 0)
    case False{}: H.i64_of_hi_lo(0, U32.shln(1, U32.to_nat(y)))

def tx_powi(+y: U32) -> H.I64:
  tx_powi.go(U32.is_ge(y, 32), y)

def tx_pow2(+ar: O.Arena, +y: U32) -> O.Found:
  +p = tx_powi(y)
  tx_ci64(ar, p)

def tx_alu1(+ar: O.Arena, +op: O.Op, +x: U32) -> O.Found:
  O.UOp.alu(ar, op, [x])

def tx_alu2(+ar: O.Arena, +op: O.Op, +x: U32, +y: U32) -> O.Found:
  O.UOp.alu(ar, op, [x, y])

def tx_alu3(+ar: O.Arena, +op: O.Op, +x: U32, +y: U32, +z: U32) -> O.Found:
  O.UOp.alu(ar, op, [x, y, z])

def tx_cbo(+ar: O.Arena, b: Bool) -> O.Found:
  match b:
    case True{}: O.UOp.const(ar, O.CBool{True{}})
    case False{}: O.UOp.const(ar, O.CBool{False{}})

def tx_cb(+ar: O.Arena, b: Bool) -> O.Found:
  tx_cbo(ar, b)

# `eq` / `ne` / `logical_not` -- mixin/elementwise.py:332-336 and :57 AT THE PIN.
def tx_eq(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  tx_alu2(ar, O.OpsCMPEQ{}, x, y)

# `logical_not` -- mixin/elementwise.py:57 AT THE PIN, `self.cast(dtypes.bool).eq(False)`.
def tx_lnot(+ar: O.Arena, +x: U32) -> O.Found:
  +f = tx_cb(ar, False{})
  tx_alu2(O.Found.ar(f), O.OpsCMPEQ{}, x, O.Found.i(f))

# `ne(x, y)` IS `eq(x, y).logical_not()` AT THE PIN, SO IT IS `CMPEQ(CMPEQ(x, y), False)`.
def tx_ne(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  +eq = tx_eq(ar, x, y)
  tx_lnot(O.Found.ar(eq), O.Found.i(eq))

def tx_cast(+ar: O.Arena, +x: U32, +dt: S.Dt) -> O.Found:
  O.UOp.new(ar, O.OpsCAST{}, [x], O.ADt{dt}, O.TNone{})

def tx_bitcast(+ar: O.Arena, +x: U32, +dt: S.Dt) -> O.Found:
  O.UOp.new(ar, O.OpsBITCAST{}, [x], O.ADt{dt}, O.TNone{})

# `shr`/`shl` -- lines 19-20, and header note 1.
def tx_shr(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  +c = tx_pow2(ar, y)
  tx_alu2(O.Found.ar(c), O.OpsDIV{}, x, O.Found.i(c))

def tx_shl(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  +c = tx_pow2(ar, y)
  tx_alu2(O.Found.ar(c), O.OpsMUL{}, x, O.Found.i(c))

# `dtypes.finfo` -- tinygrad/dtype.py:114, `(exponent, mantissa)`. A TABLE, not a

def tx_finfo_e(dt: S.Dt) -> U32:
  match dt:
    case S.Dt{pri, bits, cls, nm}:
      match pri:
        case 10: 4
        case 11: 5
        case 12: 5
        case 13: 8
        case 14: 8
        case _: 11

def tx_finfo_m(dt: S.Dt) -> U32:
  match dt:
    case S.Dt{pri, bits, cls, nm}:
      match pri:
        case 10: 3
        case 11: 2
        case 12: 10
        case 13: 7
        case 14: 23
        case _: 52

def tx_is_fnuz.nm(nm: String) -> Bool:
  match nm:
    case "fp8e4m3fnuz": True{}
    case "fp8e5m2fnuz": True{}
    case _: False{}

def tx_is_fnuz(dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, bits, cls, nm}: tx_is_fnuz.nm(nm)

def tx_powi32(+y: U32) -> U32:
  U32.shln(1, U32.to_nat(y))

def exponent_bias.go(bias0: Bool, dt: S.Dt) -> U32:
  match bias0:
    case True{}: tx_powi32(U32.sub(tx_finfo_e(dt), 1))
    case False{}: U32.sub(tx_powi32(U32.sub(tx_finfo_e(dt), 1)), 1)

def exponent_bias(+dt: S.Dt) -> U32:
  exponent_bias.go(tx_is_fnuz(dt), dt)

def mantissa_bits(dt: S.Dt) -> U32:
  tx_finfo_m(dt)

def exponent_mask(dt: S.Dt) -> U32:
  U32.sub(tx_powi32(tx_finfo_e(dt)), 1)

def tx_is_tt.pri(pri: U32) -> Bool:
  match pri:
    case 12: True{}
    case 14: True{}
    case _: U32.is_eq(pri, 15)

def tx_is_tt(dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, bits, cls, nm}: tx_is_tt.pri(pri)

def tx_same(dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, bits, cls, nm}: U32.is_ne(pri, 12)

def tx_f16(dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, bits, cls, nm}: U32.is_eq(pri, 12)

def tx_d64(dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, bits, cls, nm}: U32.is_eq(pri, 15)


def tx_int_dt(dt: S.Dt) -> S.Dt:
  match dt:
    case S.Dt{pri, bits, cls, nm}:
      match pri:
        case 12: S.int16()
        case 14: S.int32()
        case _: S.int64()

def rintk(+ar: O.Arena, +d: U32, +dt: S.Dt) -> O.Found:
  +z = tx_cf(ar, 0.0)
  +c = tx_alu2(O.Found.ar(z), O.OpsCMPLT{}, d, O.Found.i(z))
  +nm = tx_cf(O.Found.ar(c), F32.neg(0.5))
  +ph = tx_cf(O.Found.ar(nm), 0.5)
  +w = tx_alu3(O.Found.ar(ph), O.OpsWHERE{}, O.Found.i(c), O.Found.i(nm), O.Found.i(ph))
  +s = tx_alu2(O.Found.ar(w), O.OpsADD{}, d, O.Found.i(w))
  tx_cast(O.Found.ar(s), O.Found.i(s), tx_int_dt(dt))

def tx_sub.i(+ar: O.Arena, +x: U32, +y: U32, +n: O.Found) -> O.Found:
  +m = tx_alu2(O.Found.ar(n), O.OpsMUL{}, y, O.Found.i(n))
  tx_alu2(O.Found.ar(m), O.OpsADD{}, x, O.Found.i(m))

# `self * (-1)` -- elementwise.py:77, `neg`. `-1` IS A PYTHON INT, so `_broadcasted`
def tx_negf(+ar: O.Arena) -> O.Found:
  tx_cf(O.Found.ar(tx_ci(ar, H.i32_neg(1))), F32.neg(1.0))

def tx_sub.f(+ar: O.Arena, +x: U32, +y: U32, +n: O.Found) -> O.Found:
  +f = tx_negf(O.Found.ar(n))
  +m = tx_alu2(O.Found.ar(f), O.OpsMUL{}, y, O.Found.i(f))
  tx_alu2(O.Found.ar(m), O.OpsADD{}, x, O.Found.i(m))

def tx_sub.go(+ar: O.Arena, +x: U32, +y: U32, +n: O.Found, pf: Bool) -> O.Found:
  match pf:
    case True{}: tx_sub.f(ar, x, y, n)
    case False{}: tx_sub.i(ar, x, y, n)

def tx_sub(+ar: O.Arena, +x: U32, +y: U32, pf: Bool) -> O.Found:
  tx_sub.go(ar, x, y, tx_ci(ar, H.i32_neg(1)), pf)

def pow2if(+ar: O.Arena, +q: U32, +out: S.Dt) -> O.Found:
  +b = tx_ci(ar, exponent_bias(out))
  +s = tx_alu2(O.Found.ar(b), O.OpsADD{}, q, O.Found.i(b))
  +m = tx_shl(O.Found.ar(s), O.Found.i(s), mantissa_bits(out))
  tx_bitcast(O.Found.ar(m), O.Found.i(m), out)

def ilogb2k(+ar: O.Arena, +d: U32, +dt: S.Dt) -> O.Found:
  +b = tx_bitcast(ar, d, tx_int_dt(dt))
  +f = tx_shr(O.Found.ar(b), O.Found.i(b), mantissa_bits(dt))
  +m = tx_ci(O.Found.ar(f), exponent_mask(dt))
  +a = tx_alu2(O.Found.ar(m), O.OpsAND{}, O.Found.i(f), O.Found.i(m))
  +c = tx_ci(O.Found.ar(a), exponent_bias(dt))
  +n = tx_ci(O.Found.ar(c), H.i32_neg(1))
  +x = tx_alu2(O.Found.ar(n), O.OpsMUL{}, O.Found.i(c), O.Found.i(n))
  tx_alu2(O.Found.ar(x), O.OpsADD{}, O.Found.i(a), O.Found.i(x))

def ldexp3k(+ar: O.Arena, +d: U32, +e: U32, +dt: S.Dt) -> O.Found:
  +m1 = tx_bitcast(ar, d, tx_int_dt(dt))
  +ec = tx_cast(O.Found.ar(m1), e, tx_int_dt(dt))
  +m2 = tx_shl(O.Found.ar(ec), O.Found.i(ec), mantissa_bits(dt))
  +s = tx_alu2(O.Found.ar(m2), O.OpsADD{}, O.Found.i(m1), O.Found.i(m2))
  tx_bitcast(O.Found.ar(s), O.Found.i(s), dt)

def ldexp2k(+ar: O.Arena, +d: U32, +e: U32, +dt: S.Dt) -> O.Found:
  +h = tx_shr(ar, e, 1)
  +a = pow2if(O.Found.ar(h), O.Found.i(h), dt)
  +m = tx_alu2(O.Found.ar(a), O.OpsMUL{}, d, O.Found.i(a))
  +r = tx_sub(O.Found.ar(m), e, O.Found.i(h), False{})
  +b = pow2if(O.Found.ar(r), O.Found.i(r), dt)
  tx_alu2(O.Found.ar(b), O.OpsMUL{}, O.Found.i(m), O.Found.i(b))

type Frexp is Data:
  Frexp{ar: O.Arena, m: U32, e: U32}

def Frexp.ar(+x: Frexp) -> O.Arena:
  match x:
    case Frexp{ar, m, e}: ar

def Frexp.m(+x: Frexp) -> U32:
  match x:
    case Frexp{ar, m, e}: m

def Frexp.e(+x: Frexp) -> U32:
  match x:
    case Frexp{ar, m, e}: e

def frexp.exponent(+ar: O.Arena, +bits: U32, +dt: S.Dt) -> O.Found:
  +f = tx_shr(ar, bits, mantissa_bits(dt))
  +m = tx_ci(O.Found.ar(f), exponent_mask(dt))
  tx_alu2(O.Found.ar(m), O.OpsAND{}, O.Found.i(f), O.Found.i(m))


def frexp.m1(dt: S.Dt) -> H.I64:
  match dt:
    case S.Dt{pri, bits, cls, nm}:
      match pri:
        case 12: H.i64_of_hi_lo(0, 14336)
        case 14: H.i64_of_hi_lo(0, 2155872255)
        case _: H.i64_of_hi_lo(1048575, 4294967295)

def frexp.m2(dt: S.Dt) -> H.I64:
  match dt:
    case S.Dt{pri, bits, cls, nm}:
      match pri:
        case 12: H.i64_of_hi_lo(0, 14336)
        case 14: H.i64_of_hi_lo(0, 1056964608)
        case _: H.i64_of_hi_lo(1073217536, 0)

# The normalised mantissa -- `((bits & m1) | m2).bitcast(d.dtype)`.
def frexp.mantissa(+ar: O.Arena, +bits: U32, +dt: S.Dt) -> O.Found:
  +k = tx_ci64(ar, frexp.m1(dt))
  +n = tx_alu2(O.Found.ar(k), O.OpsAND{}, bits, O.Found.i(k))
  +z = tx_ci64(O.Found.ar(n), frexp.m2(dt))
  +o = tx_alu2(O.Found.ar(z), O.OpsOR{}, O.Found.i(n), O.Found.i(z))
  tx_bitcast(O.Found.ar(o), O.Found.i(o), dt)

def frexp(+ar: O.Arena, +v: U32, +dt: S.Dt, +idt: S.Dt) -> Frexp:
  +b = tx_bitcast(ar, v, idt)
  +x = frexp.exponent(O.Found.ar(b), O.Found.i(b), dt)
  +m = frexp.mantissa(O.Found.ar(x), O.Found.i(b), dt)
  +c = tx_ci(O.Found.ar(m), exponent_bias(dt))
  +n = tx_ci(O.Found.ar(c), H.i32_neg(1))
  +p = tx_alu2(O.Found.ar(n), O.OpsMUL{}, O.Found.i(c), O.Found.i(n))
  +s = tx_alu2(O.Found.ar(p), O.OpsADD{}, O.Found.i(x), O.Found.i(p))
  +o = tx_ci(O.Found.ar(s), 1)
  +r = tx_alu2(O.Found.ar(o), O.OpsADD{}, O.Found.i(s), O.Found.i(o))
  Frexp{O.Found.ar(r), O.Found.i(m), O.Found.i(r)}

# `_broadcasted`'s TWO STEPS, AS ONE DEF. `mixin/elementwise.py:25-34` is

def tx_pintf(+ar: O.Arena, +v: U32) -> O.Found:
  +i = tx_ci(ar, v)
  tx_cf(O.Found.ar(i), U32.to_f32(v))

def tx_cast_same.go(+ar: O.Arena, +x: U32, +dt: S.Dt, same: Bool) -> O.Found:
  match same:
    case True{}: O.Found{ar, x}
    case False{}: tx_cast(ar, x, dt)

def tx_cast_same(+ar: O.Arena, +x: U32, +dt: S.Dt, same: Bool) -> O.Found:
  tx_cast_same.go(ar, x, dt, same)

# the operand's dtype (`dtype.py:84`), so a coefficient is an F32 bit pattern and

def SIN32() -> List<&2, F32>:
  [0.0000026083159809786593541503, F32.neg(0.0001981069071916863322258),
   0.00833307858556509017944336, F32.neg(0.166666597127914428710938), 1.0]

def SIN64() -> List<&2, F32>:
  [0.00000000000000000000797255955009037868891952,
   0.00000000000000000281009972710863200091251,
   F32.neg(0.000000000000000000764712219118158833288484),
   0.000000000160590430605664501629054,
   F32.neg(0.0000000250521083763502045810755),
   0.00000275573192239198747630416,
   F32.neg(0.000198412698412696162806809),
   0.00833333333333332974823815,
   F32.neg(0.166666666666666657414808), 1.0]

def EXP232() -> List<&2, F32>:
  [0.0001535920892, 0.001339262701, 0.009618384764, 0.05550347269,
   0.2402264476, 0.6931471825, 1.0]

def EXP264() -> List<&2, F32>:
  [0.0000000004434359082926529454, 0.000000007073164598085707425,
   0.0000001017819260921760451, 0.000001321543872511327615,
   0.0000152527335351758473, 0.0001540353045101147808,
   0.001333355814670499073, 0.009618129107597600536,
   0.05550410866482046596, 0.2402265069591012214,
   0.6931471805599452862, 1.0]

def LOG232() -> List<&2, F32>:
  [0.4374550283, 0.5764790177, 0.961801290512]

def LOG264() -> List<&2, F32>:
  [0.2211941750456081490, 0.2200768693152277689, 0.2623708057488514656,
   0.3205977477944495502, 0.4121985945485324709, 0.5770780162997058982,
   0.96179669392608091449]

# `polyN` -- helpers.py:153, `functools.reduce(lambda acc,c: acc*x+c, p, 0.0)`.

def tx_poly.go(cs: List<&2, F32>, +ar: O.Arena, +acc: U32, +x: U32) -> O.Found:
  match cs:
    case Nil{}: O.Found{ar, acc}
    case c <> t:
      +m = tx_alu2(ar, O.OpsMUL{}, acc, x)
      +k = tx_cf(O.Found.ar(m), c)
      +a = tx_alu2(O.Found.ar(k), O.OpsADD{}, O.Found.i(m), O.Found.i(k))
      tx_poly.go(t, O.Found.ar(a), O.Found.i(a), x)

def tx_poly(+ar: O.Arena, +x: U32, cs: List<&2, F32>) -> O.Found:
  +z = tx_cf(ar, 0.0)
  tx_poly.go(cs, O.Found.ar(z), O.Found.i(z), x)

def trig_coeffs(d64: Bool) -> List<&2, F32>:
  match d64:
    case True{}: SIN64()
    case False{}: SIN32()

def trig_poly(+ar: O.Arena, +d: U32, cs: List<&2, F32>) -> O.Found:
  +sq = tx_alu2(ar, O.OpsMUL{}, d, d)
  +p = tx_poly(O.Found.ar(sq), O.Found.i(sq), cs)
  tx_alu2(O.Found.ar(p), O.OpsMUL{}, d, O.Found.i(p))

def sin_poly(+ar: O.Arena, +d: U32, +d64: Bool) -> O.Found:
  trig_poly(ar, d, trig_coeffs(d64))


def _ifand.and(+ar: O.Arena, +q: U32, +n: U32) -> O.Found:
  +k = tx_ci(ar, n)
  tx_alu2(O.Found.ar(k), O.OpsAND{}, q, O.Found.i(k))

def _ifand.ne(+b: O.Found, +bi: U32) -> O.Found:
  +z = tx_ci(O.Found.ar(b), 0)
  tx_ne(O.Found.ar(z), bi, O.Found.i(z))

def _ifand(+ar: O.Arena, +q: U32, +n: U32) -> O.Found:
  +b = _ifand.and(ar, q, n)
  _ifand.ne(b, O.Found.i(b))

def sin_poly_small(+ar: O.Arena, +d: U32, +q: U32, +d64: Bool) -> O.Found:
  +r = sin_poly(ar, d, d64)
  +c = _ifand(O.Found.ar(r), q, 1)
  +nm = tx_cf(O.Found.ar(c), F32.neg(1.0))
  +ph = tx_cf(O.Found.ar(nm), 1.0)
  +w = tx_alu3(O.Found.ar(ph), O.OpsWHERE{}, O.Found.i(c), O.Found.i(nm), O.Found.i(ph))
  tx_alu2(O.Found.ar(w), O.OpsMUL{}, O.Found.i(r), O.Found.i(w))

def sin_poly_large(+ar: O.Arena, +d: U32, +q: U32, +d64: Bool) -> O.Found:
  +c = _ifand(ar, q, 1)
  +hp = tx_cf(O.Found.ar(c), F32.div(F32.pi(), 2.0))
  +z = tx_cf(O.Found.ar(hp), 0.0)
  +w = tx_alu3(O.Found.ar(z), O.OpsWHERE{}, O.Found.i(c), O.Found.i(hp), O.Found.i(z))
  +s = tx_alu2(O.Found.ar(w), O.OpsADD{}, d, O.Found.i(w))
  +r = sin_poly(O.Found.ar(s), O.Found.i(s), d64)
  +c2 = _ifand(O.Found.ar(r), q, 2)
  +nm = tx_cf(O.Found.ar(c2), F32.neg(1.0))
  +ph = tx_cf(O.Found.ar(nm), 1.0)
  +w2 = tx_alu3(O.Found.ar(ph), O.OpsWHERE{}, O.Found.i(c2), O.Found.i(nm), O.Found.i(ph))
  tx_alu2(O.Found.ar(w2), O.OpsMUL{}, O.Found.i(r), O.Found.i(w2))


type Red is Data:
  Red{ar: O.Arena, r: U32, q: U32}

def Red.ar(+x: Red) -> O.Arena:
  match x:
    case Red{ar, r, q}: ar

def Red.r(+x: Red) -> U32:
  match x:
    case Red{ar, r, q}: r

def Red.q(+x: Red) -> U32:
  match x:
    case Red{ar, r, q}: q

def TWO_OVER_PI() -> List<&2, U32>:
  [0, 683565275, 2475754826, 2131351028, 2102212464, 920167782, 1326507024]

def two_over_pi(+k: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, TWO_OVER_PI(), U32.to_nat(k)), 0)

def ph_take(+k: Nat, +c: U32, +ar: O.Arena, +i: U32, +an: O.Found,
             +off: U32) -> O.Found:
  match k:
    case 0n: O.Found{ar, O.Found.i(an)}
    case 1n+p:
      +cc = tx_ci(ar, c)
      +ne = tx_ne(O.Found.ar(cc), i, O.Found.i(cc))
      +in = ph_take(p, U32.add(c, 1), O.Found.ar(ne), i, an, off)
      +t = tx_ci64(O.Found.ar(in), H.i64_of_hi_lo(0, two_over_pi(U32.add(c, off))))
      tx_alu3(O.Found.ar(t), O.OpsWHERE{}, O.Found.i(ne), O.Found.i(in), O.Found.i(t))

def shl_lazy(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  +a = tx_cast(ar, x, S.uint64())
  +b = tx_cast(O.Found.ar(a), y, S.uint64())
  +s = tx_alu2(O.Found.ar(b), O.OpsSHL{}, O.Found.i(a), O.Found.i(b))
  tx_cast(O.Found.ar(s), O.Found.i(s), S.uint32())

def shr_lazy(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  +a = tx_cast(ar, x, S.uint64())
  +b = tx_cast(O.Found.ar(a), y, S.uint64())
  +s = tx_alu2(O.Found.ar(b), O.OpsSHR{}, O.Found.i(a), O.Found.i(b))
  tx_cast(O.Found.ar(s), O.Found.i(s), S.uint32())

# so `x.cast(dtypes.u64)` ELIDES (mixin/dtype.py:19) and only `y` casts, and
def hp_mul(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  +b = tx_cast(ar, y, S.uint64())
  tx_alu2(O.Found.ar(b), O.OpsMUL{}, x, O.Found.i(b))

def tx_pa0(+ar: O.Arena, +i: U32, +an: O.Found) -> O.Found: ph_take(6n, 0, ar, i, an, 0)
def tx_pa1(+ar: O.Arena, +i: U32, +an: O.Found) -> O.Found: ph_take(5n, 0, ar, i, an, 1)
def tx_pa2(+ar: O.Arena, +i: U32, +an: O.Found) -> O.Found: ph_take(4n, 0, ar, i, an, 2)
def tx_pa3(+ar: O.Arena, +i: U32, +an: O.Found) -> O.Found: ph_take(3n, 0, ar, i, an, 3)

type As is Data:
  As{ar: O.Arena, a0: U32, a1: U32, a2: U32, a3: U32}

def As.ar(+x: As) -> O.Arena:
  match x:
    case As{ar, a0, a1, a2, a3}: ar

def As.a0(+x: As) -> U32:
  match x:
    case As{ar, a0, a1, a2, a3}: a0

def As.a1(+x: As) -> U32:
  match x:
    case As{ar, a0, a1, a2, a3}: a1

def As.a2(+x: As) -> U32:
  match x:
    case As{ar, a0, a1, a2, a3}: a2

def As.a3(+x: As) -> U32:
  match x:
    case As{ar, a0, a1, a2, a3}: a3

def As.ax(+x: As, k: U32) -> U32:
  match k:
    case 2: As.a2(x)
    case _: As.a3(x)

def As.at(+x: As, k: U32) -> U32:
  match k:
    case 0: As.a0(x)
    case 1: As.a1(x)
    case _: As.ax(x, k)

def tx_pas(+ar: O.Arena, +i: U32) -> As:
  +z = tx_ci(ar, 0)
  +a0 = tx_pa0(O.Found.ar(z), i, z)
  +a1 = tx_pa1(O.Found.ar(a0), i, z)
  +a2 = tx_pa2(O.Found.ar(a1), i, z)
  +a3 = tx_pa3(O.Found.ar(a2), i, z)
  As{O.Found.ar(a3), O.Found.i(a0), O.Found.i(a1), O.Found.i(a2), O.Found.i(a3)}

def ph_mix(+ar: O.Arena, +az: As, +e: U32, +off: U32, +k: U32) -> O.Found:
  +s = shl_lazy(ar, As.at(az, k), e)
  +t = shr_lazy(O.Found.ar(s), As.at(az, U32.add(k, 1)), off)
  tx_alu2(O.Found.ar(t), O.OpsOR{}, O.Found.i(s), O.Found.i(t))

def ph_hi(+ar: O.Arena, +az: As, +e: U32, +off: U32) -> O.Found:
  ph_mix(ar, az, e, off, 0)

def ph_mi(+ar: O.Arena, +az: As, +e: U32, +off: U32) -> O.Found:
  ph_mix(ar, az, e, off, 1)

def ph_lo(+ar: O.Arena, +az: As, +e: U32, +off: U32) -> O.Found:
  ph_mix(ar, az, e, off, 2)

def ph_p(+ar: O.Arena, +ia: O.Found, +hi: O.Found, +mi: O.Found, +lo: O.Found) -> O.Found:
  +a = hp_mul(ar, O.Found.i(ia), O.Found.i(hi))
  +c = tx_ci64(O.Found.ar(a), tx_powi(32))
  +s = tx_alu2(O.Found.ar(c), O.OpsMUL{}, O.Found.i(a), O.Found.i(c))
  +b = hp_mul(O.Found.ar(s), O.Found.i(ia), O.Found.i(mi))
  +x = tx_alu2(O.Found.ar(b), O.OpsADD{}, O.Found.i(s), O.Found.i(b))
  +d2 = hp_mul(O.Found.ar(x), O.Found.i(ia), O.Found.i(lo))
  +y = tx_shr(O.Found.ar(d2), O.Found.i(d2), 32)
  tx_alu2(O.Found.ar(y), O.OpsADD{}, O.Found.i(x), O.Found.i(y))

def ph_qr(+ar: O.Arena, +p: U32, +f: U32, +inter: S.Dt, +same: Bool, +dt: S.Dt) -> Red:
  +c = tx_ci64(ar, tx_powi(62))
  +d = tx_alu2(O.Found.ar(c), O.OpsDIV{}, p, O.Found.i(c))
  +q = tx_cast(O.Found.ar(d), O.Found.i(d), S.int32())
  +pq = O.Found.i(q)
  +m = tx_ci64(O.Found.ar(q), H.i64_of_hi_lo(1073741823, 4294967295))
  +pm = tx_alu2(O.Found.ar(m), O.OpsAND{}, p, O.Found.i(m))
  +pf = tx_cast(O.Found.ar(pm), O.Found.i(pm), inter)
  +k = tx_cf(O.Found.ar(pf), 0.00000000000000000034061215800865545)
  +r0 = tx_alu2(O.Found.ar(k), O.OpsMUL{}, O.Found.i(pf), O.Found.i(k))
  +h = tx_cf(O.Found.ar(r0), 0.5)
  +rc = tx_cast_same(O.Found.ar(h), O.Found.i(r0), dt, same)
  +lt = tx_alu2(O.Found.ar(rc), O.OpsCMPLT{}, f, O.Found.i(h))
  +pi = tx_cf(O.Found.ar(lt), F32.div(F32.pi(), 2.0))
  +n1 = tx_cf(O.Found.ar(pi), F32.neg(1.0))
  +pmul = tx_alu2(O.Found.ar(n1), O.OpsMUL{}, O.Found.i(pi), O.Found.i(n1))
  +rsub = tx_alu2(O.Found.ar(pmul), O.OpsADD{}, O.Found.i(rc), O.Found.i(pmul))
  +w = tx_alu3(O.Found.ar(rsub), O.OpsWHERE{}, O.Found.i(lt), O.Found.i(rc), O.Found.i(rsub))
  +one = tx_ci(O.Found.ar(w), 1)
  +qa = tx_alu2(O.Found.ar(one), O.OpsADD{}, pq, O.Found.i(one))
  +w2 = tx_alu3(O.Found.ar(qa), O.OpsWHERE{}, O.Found.i(lt), pq, O.Found.i(qa))
  Red{O.Found.ar(w2), O.Found.i(w), O.Found.i(w2)}

# `mixin/dtype.py:19`), which is what `same` says. `a_ph25` is the row.
def ph_ia(+ar: O.Arena, +f: U32, +inter: S.Dt, +same: Bool) -> O.Found:
  +c = tx_cf(ar, 4294967296.0)
  +fc = tx_cast_same(O.Found.ar(c), f, inter, same)
  +m = tx_alu2(O.Found.ar(fc), O.OpsMUL{}, O.Found.i(fc), O.Found.i(c))
  tx_cast(O.Found.ar(m), O.Found.i(m), S.uint64())

def ph_i(+ar: O.Arena, +e: U32) -> O.Found:
  +a = tx_cast(ar, e, S.uint64())
  +b = tx_ci(O.Found.ar(a), 32)
  tx_alu2(O.Found.ar(b), O.OpsDIV{}, O.Found.i(a), O.Found.i(b))

def ph_ec(+ar: O.Arena, +e: U32) -> O.Found:
  +a = tx_cast(ar, e, S.int32())
  +b = tx_ci(O.Found.ar(a), 31)
  tx_alu2(O.Found.ar(b), O.OpsAND{}, O.Found.i(a), O.Found.i(b))

# `offset = 32 - e` -- line 86 -- on the REBOUND `e`, and `-` is `ADD(32, MUL(e,-1))`.
def ph_off(+ar: O.Arena, +ec: O.Found) -> O.Found:
  +c = tx_ci(ar, 32)
  +n = tx_ci(O.Found.ar(c), H.i32_neg(1))
  +m = tx_alu2(O.Found.ar(n), O.OpsMUL{}, O.Found.i(ec), O.Found.i(n))
  tx_alu2(O.Found.ar(m), O.OpsADD{}, O.Found.i(c), O.Found.i(m))

def payne_hanek_reduction(+ar: O.Arena, +d: U32, +dt: S.Dt, +same: Bool,
                           +inter: S.Dt) -> Red:
  +fx = frexp(ar, d, dt, S.uint32())
  +f = Frexp.m(fx)
  +e = Frexp.e(fx)
  +ia = ph_ia(Frexp.ar(fx), f, inter, same)
  +i = ph_i(O.Found.ar(ia), e)
  +ec = ph_ec(O.Found.ar(i), e)
  +off = ph_off(O.Found.ar(ec), ec)
  +az = tx_pas(O.Found.ar(off), O.Found.i(i))
  +hi = ph_hi(As.ar(az), az, O.Found.i(ec), O.Found.i(off))
  +mi = ph_mi(O.Found.ar(hi), az, O.Found.i(ec), O.Found.i(off))
  +lo = ph_lo(O.Found.ar(mi), az, O.Found.i(ec), O.Found.i(off))
  +p = ph_p(O.Found.ar(lo), ia, hi, mi, lo)
  ph_qr(O.Found.ar(p), O.Found.i(p), f, inter, same, dt)


# LAST addend is `(qdh + q) * -PI_D`, i.e. the quadrant sum is formed ONCE.
def tx_cw32.rest3(+ar: O.Arena, +q: U32, +s: O.Found) -> O.Found:
  +a = tx_cf(ar, F32.neg(0.00000000012154201256553420762))
  +m = tx_alu2(O.Found.ar(a), O.OpsMUL{}, q, O.Found.i(a))
  tx_alu2(O.Found.ar(m), O.OpsADD{}, O.Found.i(m), O.Found.i(s))
def tx_cw32.rest2(+ar: O.Arena, +q: U32, +s: O.Found) -> O.Found:
  +a = tx_cf(ar, F32.neg(0.0000000019841872589410058936))
  +m = tx_alu2(O.Found.ar(a), O.OpsMUL{}, q, O.Found.i(a))
  +s2 = tx_alu2(O.Found.ar(m), O.OpsADD{}, O.Found.i(m), O.Found.i(s))
  tx_cw32.rest3(O.Found.ar(s2), q, s2)

def tx_cw32.rest(+ar: O.Arena, +q: U32, +s: O.Found) -> O.Found:
  +a = tx_cf(ar, F32.neg(0.00011315941810607910156))
  +m = tx_alu2(O.Found.ar(a), O.OpsMUL{}, q, O.Found.i(a))
  +s2 = tx_alu2(O.Found.ar(m), O.OpsADD{}, O.Found.i(m), O.Found.i(s))
  tx_cw32.rest2(O.Found.ar(s2), q, s2)

def tx_cw32.chain(+ar: O.Arena, +x: U32, +q: U32) -> O.Found:
  +a = tx_cf(ar, F32.neg(3.1414794921875))
  +d = tx_alu2(O.Found.ar(a), O.OpsMUL{}, q, O.Found.i(a))
  +s = tx_alu2(O.Found.ar(d), O.OpsADD{}, O.Found.i(d), x)
  tx_cw32.rest(O.Found.ar(s), q, s)

def cw_qdh(+ar: O.Arena, +d: U32, +dt: S.Dt) -> O.Found:
  +c = tx_cf(ar, F32.div(0.318309886183790671537767526745028724, 16777216.0))
  +m = tx_alu2(O.Found.ar(c), O.OpsMUL{}, d, O.Found.i(c))
  +l = tx_cast(O.Found.ar(m), O.Found.i(m), S.int64())
  +f = tx_cast(O.Found.ar(l), O.Found.i(l), dt)
  +p = tx_cf(O.Found.ar(f), 16777216.0)
  tx_alu2(O.Found.ar(p), O.OpsMUL{}, O.Found.i(f), O.Found.i(p))

def cw_quadrant.f32(+ar: O.Arena, +d: U32, +dt: S.Dt) -> O.Found:
  +a = tx_cf(ar, 0.318309886183790671537767526745028724)
  +m = tx_alu2(O.Found.ar(a), O.OpsMUL{}, d, O.Found.i(a))
  rintk(O.Found.ar(m), O.Found.i(m), dt)

def cw_quadrant.d64(+ar: O.Arena, +d: U32, +qdh: U32) -> O.Found:
  +a = tx_cf(ar, 0.318309886183790671537767526745028724)
  +m = tx_alu2(O.Found.ar(a), O.OpsMUL{}, d, O.Found.i(a))
  +s = tx_sub(O.Found.ar(m), O.Found.i(m), qdh, True{})
  rintk(O.Found.ar(s), O.Found.i(s), S.double())

def cw_quadrant(+ar: O.Arena, +d: U32, +dt: S.Dt, +qdh: U32, d64: Bool) -> O.Found:
  match d64:
    case True{}: cw_quadrant.d64(ar, d, qdh)
    case False{}: cw_quadrant.f32(ar, d, dt)

def tx_cw64.rest3(+ar: O.Arena, +q: U32, +qdh: U32, +s: O.Found) -> O.Found:
  +a = tx_cf(ar, F32.neg(0.0000000000000000000012736634327021899816))
  +m = tx_alu2(O.Found.ar(a), O.OpsMUL{}, qdh, O.Found.i(a))
  +s2 = tx_alu2(O.Found.ar(m), O.OpsADD{}, O.Found.i(m), O.Found.i(s))
  +q2 = tx_alu2(O.Found.ar(s2), O.OpsADD{}, qdh, q)
  +m2 = tx_alu2(O.Found.ar(q2), O.OpsMUL{}, O.Found.i(q2), O.Found.i(a))
  tx_alu2(O.Found.ar(m2), O.OpsADD{}, O.Found.i(m2), O.Found.i(s2))

def tx_cw64.rest2(+ar: O.Arena, +q: U32, +qdh: U32, +s: O.Found) -> O.Found:
  +a = tx_cf(ar, F32.neg(0.00000000000000012246467864107188502))
  +m = tx_alu2(O.Found.ar(a), O.OpsMUL{}, qdh, O.Found.i(a))
  +s2 = tx_alu2(O.Found.ar(m), O.OpsADD{}, O.Found.i(m), O.Found.i(s))
  +b = tx_alu2(O.Found.ar(s2), O.OpsMUL{}, q, O.Found.i(a))
  tx_cw64.rest3(O.Found.ar(b), q, qdh, s2)

def tx_cw64.rest(+ar: O.Arena, +x: U32, +q: U32, +qdh: U32, +s: O.Found) -> O.Found:
  +a = tx_cf(ar, F32.neg(3.1786509424591713469e-08))
  +m = tx_alu2(O.Found.ar(a), O.OpsMUL{}, qdh, O.Found.i(a))
  +s2 = tx_alu2(O.Found.ar(m), O.OpsADD{}, O.Found.i(m), O.Found.i(s))
  +b = tx_alu2(O.Found.ar(s2), O.OpsMUL{}, q, O.Found.i(a))
  tx_cw64.rest2(O.Found.ar(b), q, qdh, s2)

def tx_cw64.chain(+ar: O.Arena, +x: U32, +q: U32, +qdh: U32) -> O.Found:
  +a = tx_cf(ar, F32.neg(3.1415926218032836914))
  +m = tx_alu2(O.Found.ar(a), O.OpsMUL{}, qdh, O.Found.i(a))
  +s = tx_alu2(O.Found.ar(m), O.OpsADD{}, O.Found.i(m), x)
  +b = tx_alu2(O.Found.ar(s), O.OpsMUL{}, q, O.Found.i(a))
  tx_cw64.rest(O.Found.ar(b), x, q, qdh, s)

def tx_cw16.chain(+ar: O.Arena, +x: U32, +q: U32, +dt: S.Dt) -> O.Found:
  +xf = tx_cast(ar, x, S.single())
  +qf = tx_cast(O.Found.ar(xf), q, S.single())
  +r = tx_cw32.chain(O.Found.ar(qf), O.Found.i(xf), O.Found.i(qf))
  tx_cast(O.Found.ar(r), O.Found.i(r), dt)

def cody_waite_reduction.reduce2(+ar: O.Arena, +d: U32, +d64: Bool, +qdh: U32,
                                 +quad: O.Found) -> O.Found:
  match d64:
    case True{}: tx_cw64.chain(ar, d, O.Found.i(quad), qdh)
    case False{}: tx_cw32.chain(ar, d, O.Found.i(quad))

def cody_waite_reduction.reduce(+ar: O.Arena, +d: U32, +d64: Bool, +f16: Bool,
                                +dt: S.Dt, +qdh: U32, +quad: O.Found) -> O.Found:
  match f16:
    case True{}: tx_cw16.chain(ar, d, O.Found.i(quad), dt)
    case False{}: cody_waite_reduction.reduce2(ar, d, d64, qdh, quad)

def cody_waite_reduction.tail(+qf: O.Found, +quad: O.Found, +d: U32,
                             +d64: Bool, +f16: Bool, +dt: S.Dt,
                             +qdh: O.Found) -> Red:
  +r = cody_waite_reduction.reduce(O.Found.ar(qf), d, d64, f16, dt, O.Found.i(qdh), qf)
  +q = tx_cast_same(O.Found.ar(r), O.Found.i(quad), S.int32(), Bool.not(f16))
  Red{O.Found.ar(q), O.Found.i(r), O.Found.i(q)}

def cody_waite_reduction(+ar: O.Arena, +d: U32, +dt: S.Dt) -> Red:
  +qdh = cw_qdh(ar, d, dt)
  +quad = cw_quadrant(O.Found.ar(qdh), d, dt, O.Found.i(qdh), tx_d64(dt))
  cody_waite_reduction.tail(tx_cast(O.Found.ar(quad), O.Found.i(quad), dt), quad, d,
                            tx_d64(dt), tx_f16(dt), dt, qdh)

def tx_inf() -> F32: F32.div(1.0, 0.0)
def tx_ninf() -> F32: F32.neg(tx_inf())
def tx_nan() -> F32: F32.div(0.0, 0.0)


def tx_lazy_map(+ar: O.Arena, +x: U32, +inf: U32, +_inf: U32, +nan: U32,
               +ratio: U32) -> O.Found:
  +pi = tx_cf(ar, tx_inf())
  +n1 = tx_ne(O.Found.ar(pi), x, O.Found.i(pi))
  +n2 = tx_ne(O.Found.ar(n1), x, x)
  +ni = tx_cf(O.Found.ar(n2), tx_ninf())
  +n3 = tx_ne(O.Found.ar(ni), x, O.Found.i(ni))
  +w1 = tx_alu3(O.Found.ar(n3), O.OpsWHERE{}, O.Found.i(n3), ratio, _inf)
  +w2 = tx_alu3(O.Found.ar(w1), O.OpsWHERE{}, O.Found.i(n2), nan, O.Found.i(w1))
  tx_alu3(O.Found.ar(w2), O.OpsWHERE{}, O.Found.i(n1), O.Found.i(w2), inf)

def xsin.sign(+ar: O.Arena, +x: U32) -> O.Found:
  +z = tx_pintf(ar, 0)
  +n1 = tx_ne(O.Found.ar(z), x, O.Found.i(z))
  +lt = tx_alu2(O.Found.ar(n1), O.OpsCMPLT{}, x, O.Found.i(z))
  +nm = tx_cf(O.Found.ar(lt), F32.neg(1.0))
  +ph = tx_cf(O.Found.ar(nm), 1.0)
  +w1 = tx_alu3(O.Found.ar(ph), O.OpsWHERE{}, O.Found.i(lt), O.Found.i(nm), O.Found.i(ph))
  tx_alu3(O.Found.ar(w1), O.OpsWHERE{}, O.Found.i(n1), O.Found.i(w1), O.Found.i(z))


def xsin.slow(+ar: O.Arena, +xa: U32, +dt: S.Dt, +d64: Bool, +sw: F32,
              +xs: U32) -> O.Found:
  +ph = payne_hanek_reduction(ar, xa, dt, tx_same(dt), dt)
  +cw = cody_waite_reduction(Red.ar(ph), xa, dt)
  +c = tx_cf(Red.ar(cw), sw)
  +lt = tx_alu2(O.Found.ar(c), O.OpsCMPLT{}, xa, O.Found.i(c))
  +ss = sin_poly_small(O.Found.ar(lt), Red.r(cw), Red.q(cw), d64)
  +sl = sin_poly_large(O.Found.ar(ss), Red.r(ph), Red.q(ph), d64)
  +w = tx_alu3(O.Found.ar(sl), O.OpsWHERE{}, O.Found.i(lt), O.Found.i(ss), O.Found.i(sl))
  tx_alu2(O.Found.ar(w), O.OpsMUL{}, O.Found.i(w), xs)

def xsin.fast(+ar: O.Arena, +xa: U32, +dt: S.Dt, +d64: Bool, +xs: U32) -> O.Found:
  +cw = cody_waite_reduction(ar, xa, dt)
  +ss = sin_poly_small(Red.ar(cw), Red.r(cw), Red.q(cw), d64)
  tx_alu2(O.Found.ar(ss), O.OpsMUL{}, O.Found.i(ss), xs)

def xsin.result(fast: Bool, +ar: O.Arena, +xa: U32, +dt: S.Dt, +d64: Bool,
                +sw: F32, +xs: U32) -> O.Found:
  match fast:
    case True{}: xsin.fast(ar, xa, dt, d64, xs)
    case False{}: xsin.slow(ar, xa, dt, d64, sw, xs)

def xsin.tail(+ar: O.Arena, +d: U32, +r: U32) -> O.Found:
  +nan = tx_cf(ar, tx_nan())
  tx_lazy_map(O.Found.ar(nan), d, O.Found.i(nan), O.Found.i(nan), O.Found.i(nan), r)

def xsin(+ar: O.Arena, +d: U32, +dt: S.Dt, +d64: Bool, +fast: Bool,
         +sw: F32) -> O.Found:
  +zero = tx_cf(ar, 0.0)
  +inf = tx_cf(O.Found.ar(zero), tx_inf())
  +x = tx_lazy_map(O.Found.ar(inf), d, O.Found.i(zero), O.Found.i(zero), O.Found.i(zero), d)
  +xs = xsin.sign(O.Found.ar(x), O.Found.i(x))
  +xa = tx_alu2(O.Found.ar(xs), O.OpsMUL{}, O.Found.i(x), O.Found.i(xs))
  +r = xsin.result(fast, O.Found.ar(xa), O.Found.i(xa), dt, d64, sw, O.Found.i(xs))
  xsin.tail(O.Found.ar(r), d, O.Found.i(r))

def exp_coeffs(d64: Bool) -> List<&2, F32>:
  match d64:
    case True{}: EXP264()
    case False{}: EXP232()

def xexp2.tail.nan(+ar: O.Arena, +u: U32, +d: U32) -> O.Found:
  +nn = tx_ne(ar, d, d)
  +nan = tx_cf(O.Found.ar(nn), tx_nan())
  tx_alu3(O.Found.ar(nan), O.OpsWHERE{}, O.Found.i(nn), O.Found.i(nan), u)

def xexp2.tail.lower(+ar: O.Arena, +u: U32, +d: U32) -> O.Found:
  +i1 = tx_ci(ar, H.i32_neg(150))
  +f1 = tx_cf(O.Found.ar(i1), F32.neg(U32.to_f32(150)))
  +lt = tx_alu2(O.Found.ar(f1), O.OpsCMPLT{}, d, O.Found.i(f1))
  +z = tx_cf(O.Found.ar(lt), 0.0)
  +w = tx_alu3(O.Found.ar(z), O.OpsWHERE{}, O.Found.i(lt), O.Found.i(z), u)
  xexp2.tail.nan(O.Found.ar(w), O.Found.i(w), d)

def xexp2.tail.upper(+ar: O.Arena, +u: U32, +d: U32) -> O.Found:
  +i0 = tx_ci(ar, 128)
  +f0 = tx_cf(O.Found.ar(i0), U32.to_f32(128))
  +lt = tx_alu2(O.Found.ar(f0), O.OpsCMPLT{}, d, O.Found.i(f0))
  +ge = tx_lnot(O.Found.ar(lt), O.Found.i(lt))
  +inf = tx_cf(O.Found.ar(ge), tx_inf())
  +w = tx_alu3(O.Found.ar(inf), O.OpsWHERE{}, O.Found.i(ge), O.Found.i(inf), u)
  xexp2.tail.lower(O.Found.ar(w), O.Found.i(w), d)

def xexp2.tail(+ar: O.Arena, +u: U32, +d: U32) -> O.Found:
  xexp2.tail.upper(ar, u, d)

def xexp2(+ar: O.Arena, +d: U32, +d64: Bool) -> O.Found:
  +zero = tx_cf(ar, 0.0)
  +inf = tx_cf(O.Found.ar(zero), tx_inf())
  +x = tx_lazy_map(O.Found.ar(inf), d, O.Found.i(zero), O.Found.i(zero), O.Found.i(zero), d)
  +q = rintk(O.Found.ar(x), O.Found.i(x), S.single())
  +s = tx_sub(O.Found.ar(q), O.Found.i(x), O.Found.i(q), True{})
  +u = tx_poly(O.Found.ar(s), O.Found.i(s), exp_coeffs(d64))
  +l = ldexp2k(O.Found.ar(u), O.Found.i(u), O.Found.i(q), S.single())
  xexp2.tail(O.Found.ar(l), O.Found.i(l), d)



def log_coeffs(d64: Bool) -> List<&2, F32>:
  match d64:
    case True{}: LOG264()
    case False{}: LOG232()

def xlog2.recip(+ar: O.Arena, +rc: U32, +w4: O.Found, +ninf: U32) -> O.Found:
  +c = tx_ne(ar, rc, ninf)
  tx_alu3(O.Found.ar(c), O.OpsWHERE{}, O.Found.i(c), O.Found.i(w4), ninf)

def xlog2.negzero(+ar: O.Arena, +r: U32, +d: U32, +ninf: U32) -> O.Found:
  +nz = tx_cf_neg0(ar)
  +lt = tx_alu2(O.Found.ar(nz), O.OpsCMPLT{}, d, O.Found.i(nz))
  +nan = tx_cf(O.Found.ar(lt), tx_nan())
  +w3 = tx_alu3(O.Found.ar(nan), O.OpsWHERE{}, O.Found.i(lt), O.Found.i(nan), r)
  +c4 = tx_ne(O.Found.ar(w3), d, d)
  +w4 = tx_alu3(O.Found.ar(c4), O.OpsWHERE{}, O.Found.i(c4), O.Found.i(nan), O.Found.i(w3))
  +rc = tx_alu1(O.Found.ar(w4), O.OpsRECIP{}, d)
  xlog2.recip(O.Found.ar(rc), O.Found.i(rc), w4, ninf)

def xlog2.clamp(+ar: O.Arena, +r: U32, +d: U32, +lt: O.Found) -> O.Found:
  +inf = tx_cf(ar, tx_inf())
  +c1 = tx_ne(O.Found.ar(inf), d, O.Found.i(inf))
  +w1 = tx_alu3(O.Found.ar(c1), O.OpsWHERE{}, O.Found.i(c1), r, O.Found.i(inf))
  +z = tx_cf(O.Found.ar(w1), 0.0)
  +c2 = tx_ne(O.Found.ar(z), d, O.Found.i(z))
  +ninf = tx_cf(O.Found.ar(c2), tx_ninf())
  +w2 = tx_alu3(O.Found.ar(ninf), O.OpsWHERE{}, O.Found.i(c2), O.Found.i(w1), O.Found.i(ninf))
  xlog2.negzero(O.Found.ar(w2), O.Found.i(w2), d, O.Found.i(ninf))

def xlog2.slo(+ar: O.Arena, +x: U32, +r2: U32, +sl: U32, +d: U32, +lt: O.Found) -> O.Found:
  +sx = tx_alu2(ar, O.OpsMUL{}, x, sl)
  +r3 = tx_alu2(O.Found.ar(sx), O.OpsADD{}, r2, O.Found.i(sx))
  xlog2.clamp(O.Found.ar(r3), O.Found.i(r3), d, lt)


def xlog2.head(+ar: O.Arena, +d: U32, +d64: Bool) -> O.Found:
  +fm = tx_cf(ar, 0.0001)
  +lt = tx_alu2(O.Found.ar(fm), O.OpsCMPLT{}, d, O.Found.i(fm))
  +p2 = tx_cf(O.Found.ar(lt), 18446744073709551616.0)
  +m1 = tx_alu2(O.Found.ar(p2), O.OpsMUL{}, d, O.Found.i(p2))
  +a = tx_alu3(O.Found.ar(m1), O.OpsWHERE{}, O.Found.i(lt), O.Found.i(m1), d)
  +q = tx_cf(O.Found.ar(a), F32.div(1.0, 0.75))
  +qa = tx_alu2(O.Found.ar(q), O.OpsMUL{}, O.Found.i(a), O.Found.i(q))
  +ig = ilogb2k(O.Found.ar(qa), O.Found.i(qa), S.single())
  +e0 = tx_cast(O.Found.ar(ig), O.Found.i(ig), S.single())
  +nm = tx_cf(O.Found.ar(e0), F32.neg(1.0))
  +ne = tx_alu2(O.Found.ar(nm), O.OpsMUL{}, O.Found.i(e0), O.Found.i(nm))
  +m = ldexp3k(O.Found.ar(ne), O.Found.i(a), O.Found.i(ne), S.single())
  +de = tx_pintf(O.Found.ar(m), 64)
  +es = tx_sub(O.Found.ar(de), O.Found.i(e0), O.Found.i(de), True{})
  +e = tx_alu3(O.Found.ar(es), O.OpsWHERE{}, O.Found.i(lt), O.Found.i(es), O.Found.i(e0))
  +one = tx_cf(O.Found.ar(e), 1.0)
  +mn = tx_alu2(O.Found.ar(one), O.OpsMUL{}, O.Found.i(one), O.Found.i(nm))
  +mo = tx_alu2(O.Found.ar(mn), O.OpsADD{}, O.Found.i(m), O.Found.i(mn))
  +mp = tx_alu2(O.Found.ar(mo), O.OpsADD{}, O.Found.i(m), O.Found.i(one))
  +rc = tx_alu1(O.Found.ar(mp), O.OpsRECIP{}, O.Found.i(mp))
  +x = tx_alu2(O.Found.ar(rc), O.OpsMUL{}, O.Found.i(mo), O.Found.i(rc))
  +x2 = tx_alu2(O.Found.ar(x), O.OpsMUL{}, O.Found.i(x), O.Found.i(x))
  +ta = O.Found.ar(x2)
  +t = tx_poly(ta, O.Found.i(x2), log_coeffs(d64))
  +xx = tx_alu2(O.Found.ar(t), O.OpsMUL{}, O.Found.i(x), O.Found.i(x2))
  +r0 = tx_alu2(O.Found.ar(xx), O.OpsMUL{}, O.Found.i(t), O.Found.i(xx))
  +r1 = tx_alu2(O.Found.ar(r0), O.OpsADD{}, O.Found.i(r0), O.Found.i(e))
  +lg = tx_cf(O.Found.ar(r1), 2.8853900432586669922)
  +lx = tx_alu2(O.Found.ar(lg), O.OpsMUL{}, O.Found.i(x), O.Found.i(lg))
  +r2 = tx_alu2(O.Found.ar(lx), O.OpsADD{}, O.Found.i(r1), O.Found.i(lx))
  +sl = tx_cf(O.Found.ar(r2), 3.2734474483568488616e-08)
  xlog2.slo(O.Found.ar(sl), O.Found.i(x), O.Found.i(r2), O.Found.i(sl), d, lt)

def xlog2(+ar: O.Arena, +d: U32, +d64: Bool) -> O.Found:
  xlog2.head(ar, d, d64)

# (elementwise.py:426), so `neg_base`'s two inner WHEREs precede its outer one.

type Xp is Data:
  Xp{ar: O.Arena, ret: U32, ni: U32, io: U32}

def Xp.ar(+x: Xp) -> O.Arena:
  match x:
    case Xp{ar, ret, ni, io}: ar

def Xp.ret(+x: Xp) -> U32:
  match x:
    case Xp{ar, ret, ni, io}: ret

def Xp.ni(+x: Xp) -> U32:
  match x:
    case Xp{ar, ret, ni, io}: ni

def Xp.io(+x: Xp) -> U32:
  match x:
    case Xp{ar, ret, ni, io}: io

# `ret = (base < 0).where(-base, base).log2().mul(exponent).exp2()` -- line 258.
def xpow.ret(+ar: O.Arena, +base: U32, +ex: U32) -> Xp:
  +z = tx_pintf(ar, 0)
  +lt = tx_alu2(O.Found.ar(z), O.OpsCMPLT{}, base, O.Found.i(z))
  +ni = tx_ci(O.Found.ar(lt), H.i32_neg(1))
  +nf = tx_cf(O.Found.ar(ni), F32.neg(1.0))
  +nb = tx_alu2(O.Found.ar(nf), O.OpsMUL{}, base, O.Found.i(nf))
  +ab = tx_alu3(O.Found.ar(nb), O.OpsWHERE{}, O.Found.i(lt), O.Found.i(nb), base)
  +lg = tx_alu1(O.Found.ar(ab), O.OpsLOG2{}, O.Found.i(ab))
  +ml = tx_alu2(O.Found.ar(lg), O.OpsMUL{}, O.Found.i(lg), ex)
  +rt = tx_alu1(O.Found.ar(ml), O.OpsEXP2{}, O.Found.i(ml))
  Xp{O.Found.ar(rt), O.Found.i(rt), 0, 0}

# int32 CAST both operands are ints (elementwise.py:216), and its `2` is the
def xpow.flags(+xp: Xp, +ex: U32, +edt: S.Dt) -> Xp:
  +ci = tx_cast(Xp.ar(xp), ex, S.int32())
  +cf = tx_cast(O.Found.ar(ci), O.Found.i(ci), edt)
  +ni = tx_ne(O.Found.ar(cf), ex, O.Found.i(cf))
  +z = tx_pintf(O.Found.ar(ni), 0)
  +lo = tx_alu2(O.Found.ar(z), O.OpsCMPLT{}, ex, O.Found.i(z))
  +n1 = tx_ci(O.Found.ar(lo), H.i32_neg(1))
  +nf = tx_cf(O.Found.ar(n1), F32.neg(1.0))
  +ne = tx_alu2(O.Found.ar(nf), O.OpsMUL{}, ex, O.Found.i(nf))
  +w = tx_alu3(O.Found.ar(ne), O.OpsWHERE{}, O.Found.i(lo), O.Found.i(ne), ex)
  +wj = tx_cast(O.Found.ar(w), O.Found.i(w), S.int32())
  +c2 = tx_ci(O.Found.ar(wj), 2)
  +fm = tx_alu2(O.Found.ar(c2), O.OpsMOD{}, O.Found.i(wj), O.Found.i(c2))
  +io = tx_cast(O.Found.ar(fm), O.Found.i(fm), S.boolean())
  Xp{O.Found.ar(io), Xp.ret(xp), O.Found.i(ni), O.Found.i(io)}

def xpow.negbase(+xp: Xp, +base: U32) -> O.Found:
  +ret = Xp.ret(xp)
  +linf = tx_cf(Xp.ar(xp), tx_ninf())
  +ne = tx_ne(O.Found.ar(linf), base, O.Found.i(linf))
  +nn = tx_cf(O.Found.ar(ne), tx_nan())
  +w1 = tx_alu3(O.Found.ar(nn), O.OpsWHERE{}, O.Found.i(ne), O.Found.i(nn), ret)
  +nr = tx_alu2(O.Found.ar(w1), O.OpsMUL{}, ret, O.Found.i(tx_negf(O.Found.ar(w1))))
  +w2 = tx_alu3(O.Found.ar(nr), O.OpsWHERE{}, Xp.io(xp), O.Found.i(nr), ret)
  tx_alu3(O.Found.ar(w2), O.OpsWHERE{}, Xp.ni(xp), O.Found.i(w1), O.Found.i(w2))

#   def eq(self, x):  return self._binop(Ops.CMPEQ, x, False)   # elementwise.py:335
def xpow.zero(+ar: O.Arena, +ex: U32) -> O.Found:
  +z = tx_pintf(ar, 0)
  tx_eq(O.Found.ar(z), ex, O.Found.i(z))

def xpow.tail(+xp: Xp, +nb: O.Found, +base: U32, +ex: U32) -> O.Found:
  +z = xpow.zero(O.Found.ar(nb), ex)
  +one = tx_cf(O.Found.ar(z), 1.0)
  +z2 = tx_pintf(O.Found.ar(one), 0)
  +lt = tx_alu2(O.Found.ar(z2), O.OpsCMPLT{}, base, O.Found.i(z2))
  +w1 = tx_alu3(O.Found.ar(lt), O.OpsWHERE{}, O.Found.i(lt), O.Found.i(nb), Xp.ret(xp))
  tx_alu3(O.Found.ar(w1), O.OpsWHERE{}, O.Found.i(z), O.Found.i(one), O.Found.i(w1))

def xpow(+ar: O.Arena, +base: U32, +ex: U32, +edt: S.Dt) -> O.Found:
  +xp = xpow.ret(ar, base, ex)
  +fp = xpow.flags(xp, ex, edt)
  +nb = xpow.negbase(fp, base)
  xpow.tail(fp, nb, base, ex)

# `force_transcendental` ARE PARAMETERS: `codegen/__init__.py:360` calls it as

def tx_tab.keep(has: Bool, force: Bool) -> Bool:
  match force:
    case True{}: True{}
    case False{}: Bool.not(has)

def tx_tab.exp2.go(k: Bool) -> List<&2, O.PMEntry>:
  match k:
    case True{}: [O.PMEntry{0, [O.OpsEXP2{}], Nil{}}, O.PMEntry{1, [O.OpsEXP2{}], Nil{}}]
    case False{}: Nil{}

def tx_tab.exp2(+has: Bool, +force: Bool) -> List<&2, O.PMEntry>:
  tx_tab.exp2.go(tx_tab.keep(has, force))

def tx_tab.log2.go(k: Bool, +base: U32) -> List<&2, O.PMEntry>:
  match k:
    case True{}: [O.PMEntry{base, [O.OpsLOG2{}], Nil{}},
                  O.PMEntry{U32.add(base, 1), [O.OpsLOG2{}], Nil{}}]
    case False{}: Nil{}

def tx_tab.log2(+has: Bool, +force: Bool, +base: U32) -> List<&2, O.PMEntry>:
  tx_tab.log2.go(tx_tab.keep(has, force), base)

def tx_tab.sin.go(k: Bool, +base: U32) -> List<&2, O.PMEntry>:
  match k:
    case True{}: [O.PMEntry{base, [O.OpsSIN{}], Nil{}},
                  O.PMEntry{U32.add(base, 1), [O.OpsSIN{}], Nil{}}]
    case False{}: Nil{}

def tx_tab.sin(+has: Bool, +force: Bool, +base: U32) -> List<&2, O.PMEntry>:
  tx_tab.sin.go(tx_tab.keep(has, force), base)

def tx_tab.sqrt.go(k: Bool, +base: U32) -> List<&2, O.PMEntry>:
  match k:
    case True{}: [O.PMEntry{base, [O.OpsSQRT{}], Nil{}}]
    case False{}: Nil{}

def tx_tab.sqrt(+has: Bool, +force: Bool, +base: U32) -> List<&2, O.PMEntry>:
  tx_tab.sqrt.go(tx_tab.keep(has, force), base)

def tx_tab.len(+a: List<&2, O.PMEntry>, +b: List<&2, O.PMEntry>,
               +c: List<&2, O.PMEntry>, +d: List<&2, O.PMEntry>) -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, List.append(&2, O.PMEntry, a, List.append(&2, O.PMEntry, b, List.append(&2, O.PMEntry, c, d)))))

def tx_tab(+e2: Bool, +l2: Bool, +sn: Bool, +sq: Bool, +f: Bool) -> O.PMEntrys:
  +a = tx_tab.exp2(e2, f)
  +b = tx_tab.log2(l2, f, U32.from_nat(List.length(&2, O.PMEntry, a)))
  +c = tx_tab.sin(sn, f, tx_tab.len(a, b, Nil{}, Nil{}))
  +d = tx_tab.sqrt(sq, f, tx_tab.len(a, b, c, Nil{}))
  O.PMEntrys{List.append(&2, O.PMEntry, a, List.append(&2, O.PMEntry, b, List.append(&2, O.PMEntry, c, d)))}

def tx_tab.n(+t: O.PMEntrys) -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, O.PMEntrys.es(t)))

def tx_tab.at(+t: O.PMEntrys, +i: U32) -> O.PMEntry:
  Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, O.PMEntrys.es(t), U32.to_nat(i)),
                O.PMEntry{0, Nil{}, Nil{}})

def tx_t_apply.sqrt(+ar: O.Arena, +d: U32, +dt: S.Dt) -> O.Found:
  +h = tx_cf(ar, 0.5)
  xpow(O.Found.ar(h), d, O.Found.i(h), dt)

def tx_t_apply(+op: O.Op, +ar: O.Arena, +d: U32, +dt: S.Dt) -> O.Found:
  match op:
    case O.OpsEXP2{}: xexp2(ar, d, tx_d64(dt))
    case O.OpsLOG2{}: xlog2(ar, d, tx_d64(dt))
    case O.OpsSIN{}: xsin(ar, d, dt, tx_d64(dt), False{}, 30.0)
    case _: tx_t_apply.sqrt(ar, d, dt)


def txp.range(+dt: S.Dt, +lo: U32, +vmax: U32, +nm: String) -> O.ParamArg:
  O.ParamArg{0, dt, Some{O.PyRange{H.i64_of_i32(lo), H.i64_of_i32(vmax)}}, Some{nm}, S.AGlobal{}, None{}, False{}, None{}, None{}, False{}, None{}, None{}}

def t_fixtures() -> O.Arena:
  +a = O.Arena.empty()
  +d = O.UOp.new(a, O.OpsPARAM{}, Nil{}, O.AParam{txp.range(S.single(), 0, 100, "d")}, O.TNone{})
  +x = O.UOp.new(O.Found.ar(d), O.OpsPARAM{}, Nil{}, O.AParam{txp.range(S.single(), H.i32_neg(1), 1, "x")}, O.TNone{})
  +c3 = tx_ci(O.Found.ar(x), 3)
  +cm2 = tx_ci(O.Found.ar(c3), H.i32_neg(2))
  +cm2f = tx_cf(O.Found.ar(cm2), F32.neg(2.0))
  +c1 = tx_ci(O.Found.ar(cm2f), 1)
  +c2 = tx_ci(O.Found.ar(c1), 2)
  +c2f = tx_cf(O.Found.ar(c2), 2.0)
  O.Found.ar(c2f)


def tx_opname(+op: O.Op) -> String: String.drop(O.Ops.name(op), 4n)

def tx_cbool(+b: Bool) -> String:
  match b:
    case True{}: "cb1"
    case False{}: "cb0"

def tx_carg.dt(dt: S.Dt) -> String:
  match dt:
    case S.Dt{pri, bits, cls, nm}: nm

def tx_carg.pn(m: Maybe<&2, String>) -> String:
  match m:
    case Some{+s}: String.concat(["p", s])
    case None{}: "p-"

def tx_carg.pa(pa: O.ParamArg) -> String:
  match pa:
    case O.ParamArg{slot, dtype, vmin_vmax, name, addrspace,
                   device, volatile, image, buffer, bind_on_realize, val, spec}:
      tx_carg.pn(name)

def tx_fbits(f: F32) -> U32:
  match f:
    case F32{data}: U32{data}

def tx_carg.put(+arg: O.Arg, k: String) -> String:
  match arg:
    case O.APy{O.CBool{b}}: tx_cbool(b)
    case O.APy{O.CFloat{f}}: String.concat(["cf", U32.show(tx_fbits(f))])
    case O.APy{O.CInt{i}}: String.concat(["ci", H.i64_text(i)])
    case O.AParam{pa}: tx_carg.pa(pa)
    case O.ADt{dt}: tx_carg.dt(dt)
    case _: k

def tx_carg(+ar: O.Arena, +u: U32) -> String:
  tx_carg.put(O.Arena.arg(ar, u), "-")

def tx_srcs.add(acc: String, s: U32, first: Bool) -> String:
  match first:
    case True{}: U32.show(s)
    case False{}: String.concat([acc, ",", U32.show(s)])

def tx_srcs.step(+xs: List<&2, U32>, +ar: O.Arena, acc: String, first: Bool) -> String:
  match xs:
    case Nil{}: acc
    case s <> t: tx_srcs.step(t, ar, tx_srcs.add(acc, s, first), False{})

def tx_row(+ar: O.Arena, +u: U32) -> String:
  String.concat([U32.show(u), ",", tx_opname(O.Arena.op(ar, u)), ",",
                 tx_carg(ar, u), ",", tx_srcs.step(O.Arena.srcs(ar, u), ar, "-", True{})])

def tx_win.add(acc: String, +tag: String, +i: U32, +ar: O.Arena, first: Bool) -> String:
  match first:
    case True{}: String.concat(["a_", tag, "=", tx_row(ar, i)])
    case False{}: String.concat([acc, "\na_", tag, "=", tx_row(ar, i)])

def tx_win.go(+tag: String, +k: Nat, +i: U32, +ar: O.Arena, acc: String,
              first: Bool) -> String:
  match k:
    case 0n: acc
    case 1n+p: tx_win.go(tag, p, U32.add(i, 1), ar, tx_win.add(acc, tag, i, ar, first), False{})

def tx_win(+tag: String, +ar: O.Arena) -> String:
  tx_win.go(tag, U32.to_nat(O.Arena.next(ar)), 0, ar, "", True{})

def tx_n(+ar: O.Arena) -> U32: O.Arena.next(ar)


def t_d() -> U32: 1
def t_x() -> U32: 2
def t_c3() -> U32: 3
def t_cm2() -> U32: 4
def t_cm2f() -> U32: 5
def t_c1() -> U32: 6
def t_c2() -> U32: 7
def t_c2f() -> U32: 8

def w_rintk() -> O.Arena:
  O.Found.ar(rintk(t_fixtures(), t_d(), S.single()))

def w_pow2if() -> O.Arena:
  O.Found.ar(pow2if(t_fixtures(), t_c3(), S.single()))

def w_ilogb() -> O.Arena:
  O.Found.ar(ilogb2k(t_fixtures(), t_d(), S.single()))

def w_ldexp3() -> O.Arena:
  O.Found.ar(ldexp3k(t_fixtures(), t_d(), t_cm2f(), S.single()))

def w_ldexp2() -> O.Arena:
  O.Found.ar(ldexp2k(t_fixtures(), t_d(), t_cm2(), S.single()))

def w_frexp() -> O.Arena:
  Frexp.ar(frexp(t_fixtures(), t_d(), S.single(), S.uint32()))

def w_cw() -> O.Arena:
  Red.ar(cody_waite_reduction(t_fixtures(), t_d(), S.single()))

def w_ph() -> O.Arena:
  Red.ar(payne_hanek_reduction(t_fixtures(), t_d(), S.single(), True{}, S.single()))

def w_sp() -> O.Arena:
  O.Found.ar(sin_poly(t_fixtures(), t_d(), False{}))

def w_sps() -> O.Arena:
  O.Found.ar(sin_poly_small(t_fixtures(), t_x(), t_c1(), False{}))

def w_spl() -> O.Arena:
  O.Found.ar(sin_poly_large(t_fixtures(), t_x(), t_c2(), False{}))

def w_xsinf() -> O.Arena:
  O.Found.ar(xsin(t_fixtures(), t_d(), S.single(), False{}, True{}, 30.0))

def w_xsin() -> O.Arena:
  O.Found.ar(xsin(t_fixtures(), t_d(), S.single(), False{}, False{}, 30.0))

def w_xexp2() -> O.Arena:
  O.Found.ar(xexp2(t_fixtures(), t_d(), False{}))

def w_xlog2() -> O.Arena:
  O.Found.ar(xlog2(t_fixtures(), t_d(), False{}))

def w_xpow() -> O.Arena:
  O.Found.ar(xpow(t_fixtures(), t_d(), t_c2f(), S.single()))

# `dtypes.floats` -- dtype.py:213 -- IS A TABLE in this order, and BOTH `dtype=`
def tx_dt_nm.fnuz.f(f: Bool, base: String) -> String:
  match f:
    case True{}: String.concat([base, "fnuz"])
    case False{}: base

def tx_dt_nm.fnuz(nm: String, base: String) -> String:
  tx_dt_nm.fnuz.f(tx_is_fnuz.nm(nm), base)

def tx_dt_nm.wide(pri: U32) -> String:
  match pri:
    case 14: "f32"
    case _: "f64"

def tx_dt_nm.pri(+pri: U32, +nm: String) -> String:
  match pri:
    case 10: tx_dt_nm.fnuz(nm, "fp8e4m3")
    case 11: tx_dt_nm.fnuz(nm, "fp8e5m2")
    case 12: "f16"
    case 13: "bf16"
    case _: tx_dt_nm.wide(pri)

def tx_dt_nm(dt: S.Dt) -> String:
  match dt:
    case S.Dt{pri, bits, cls, nm}: tx_dt_nm.pri(pri, nm)

def tx_tab.tt() -> String:
  String.concat([tx_dt_nm(S.half()), ",", tx_dt_nm(S.single()), ",", tx_dt_nm(S.double())])

def tx_tab.ot() -> String:
  String.concat([tx_dt_nm(S.fp8e4m3()), ",", tx_dt_nm(S.fp8e5m2()), ",",
                 tx_dt_nm(S.fp8e4m3fnuz()), ",", tx_dt_nm(S.fp8e5m2fnuz()), ",",
                 tx_dt_nm(S.bfloat16())])

def tx_tab.mdx(x: Bool) -> String:
  match x:
    case True{}: tx_tab.ot()
    case False{}: tx_tab.tt()

def tx_tab.md(x: Bool, sq: Bool) -> String:
  match sq:
    case True{}: "-"
    case False{}: tx_tab.mdx(x)

def tx_tab.nm(x: Bool) -> String:
  match x:
    case True{}: "x"
    case False{}: "-"

def tx_tab.rej.add(+acc: String, +nm: String, first: Bool) -> String:
  match first:
    case True{}: nm
    case False{}: String.concat([acc, ",", nm])

def tx_tab.rejstr.empty(l: List<&2, O.Op>) -> Bool:
  match l:
    case Nil{}: True{}
    case _: False{}

def tx_tab.rejstr.go(+l: List<&2, O.Op>, +acc: String, first: Bool) -> String:
  match l:
    case Nil{}: acc
    case o <> t: tx_tab.rejstr.go(t, tx_tab.rej.add(acc, tx_opname(o), first), False{})

def tx_tab.rej.dash(first: Bool, acc: String) -> String:
  match first:
    case True{}: "-"
    case False{}: acc

def tx_tab.rejstr(+l: List<&2, O.Op>) -> String:
  tx_tab.rej.dash(tx_tab.rejstr.empty(l), tx_tab.rejstr.go(l, "", tx_tab.rejstr.empty(l)))

def tx_tab.oddf(t: U32) -> Bool: U32.is_eq(U32.mod(t, 2), 1)

def tx_tab.head(l: List<&2, O.Op>) -> O.Op:
  match l:
    case o <> _: o
    case Nil{}: O.OpsEXP2{}

def tx_tab.issq1(o: O.Op) -> Bool:
  match o:
    case O.OpsSQRT{}: True{}
    case _: False{}

def tx_tab.issq(l: List<&2, O.Op>) -> Bool:
  match l:
    case o <> _: tx_tab.issq1(o)
    case Nil{}: False{}

def tx_tab.row(+t: O.PMEntrys, +i: U32) -> String:
  +e = tx_tab.at(t, i)
  +x = tx_tab.oddf(O.PMEntry.tag(e))
  +sq = tx_tab.issq(O.PMEntry.ops(e))
  String.concat([tx_opname(tx_tab.head(O.PMEntry.ops(e))), "|",
                 tx_tab.rejstr(O.PMEntry.rej(e)), "|", tx_tab.md(x, sq), "|",
                 tx_tab.nm(x)])

def w_xsin7() -> O.Arena:
  O.Found.ar(xsin(t_fixtures(), t_d(), S.single(), False{}, False{}, 7.0))

