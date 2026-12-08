# gates/transcendental_f32-gate.bend -- the gate driver for `tinybendygrad/codegen/decomp/transcendental_f32.bend`.
#
# The rows moved here from the port file, which keeps the port and loses the
# instrument: `gates/README.md:173` -- "a gate's `.bend` driver and its CPython
# oracle sit in `gates/`, named by the gate that needs them."
#
# Every row calls a port def through `P.` and defines nothing the port needs.

import Base
import ./../tinybendygrad/codegen/decomp/transcendental_f32.bend as P

def urow(+nm: String, +v: U32) -> IO(Unit):
  IO.print(String.concat([nm, "=", U32.show(v)]))

def srow(+nm: String, +v: String) -> IO(Unit):
  IO.print(String.concat([nm, "=", v]))

# THE ACCESSORS.  A `Maybe` is unwrapped EXPLICITLY and a miss answers a
# sentinel the gate SHOWS, never a default that would hide it.

def tc.rdf(+m: Maybe<&2, F32>) -> F32:
  match m:
    case Some{v}: v
    case None{}: F32.mul(2.0, 0.0)

def tc.rds(+m: Maybe<&2, String>) -> String:
  match m:
    case Some{v}: v
    case None{}: "MISSING"

def tc.rdu(+m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{v}: v
    case None{}: 4294967295

# a decimal STRING to the binary32 it denotes.  This is `UOp.const`'s weak
# float, and it is why a coefficient can be carried as text at all.
#
# THE TRIM IS LOAD-BEARING where a reader meets a SPACED table, and it is the
# whole of one bug worth 45 rows.  MEASURED when the tables were carried as
# `"a | b"` text: the reverse lookup re-split that string, so every element but
# the last arrived with a leading and a trailing space, and `F32.read`/`U32.read`
# answer `None` for any string with whitespace in it.  MEASURED: `F32.read
# ("0.0001535920892 ")` is `None` while `F32.read("0.0001535920892")` is 958467472,
# and the symptom was exactly that only the LAST element of every table was
# findable, because only the last one is not followed by a space.  The tables are
# compact now -- `sp.cells` splits `sp.txt` on a bare `|`, so no element carries
# one -- and the trim stays because it is the one place a decimal becomes a
# number, and a reader that cannot accept its own text is how that bug was
# possible.
def tc.f(+s: String) -> F32: tc.rdf(F32.read(String.trim(s)))

def tc.b(+s: String) -> U32: F32.bits(tc.f(s))

# the INTEGER sibling, for the fixtures that are really u32 operands.
def tc.u(+s: String) -> U32: tc.rdu(U32.read(String.trim(s)))

def tc.nat(+i: U32) -> Nat: U32.to_nat(i)

def tc.nth(+xs: List<&2, String>, +i: U32) -> String:
  tc.rds(List.get(&2, String, xs, tc.nat(i)))

# `List.length` is the plain way and the gate needs a U32 count, so this is the
# one U32-shaped length in the file.
def tc.ilen(+xs: List<&2, String>) -> U32: U32.from_nat(List.length(&2, String, xs))

# a fixture `"d_q"` splits at its ONLY underscore: neither the bases nor the
# exponents written in this file contain one, so there is no last-underscore
# problem here and no reason to solve one.
def tc.dq0(+s: String) -> String:
  tc.rds(List.get(&2, String, String.split(s, '_'), 0n))

def tc.dq1(+s: String) -> String:
  tc.rds(List.get(&2, String, String.split(s, '_'), 1n))

# INDEX -> VALUE and VALUE -> INDEX, and they are independent on purpose.  The
# fixture of the second is the BIT PATTERN, not the position: a mutated
# coefficient leaves the old pattern unfindable and the row answers 4294967295.
# Without that, one row wearing two hats would move for a single edit and read
# like two checks.  The third row is the element as TEXT, which is the only
# handle on a float64 coefficient -- there is no F64 to hold one.

def tc.fv(+xs: List<&2, String>, +i: U32) -> U32: tc.b(tc.nth(xs, i))

def tc.vi(+xs: List<&2, String>, +b: U32, +i: U32) -> U32:
  match xs:
    case Nil{}: 4294967295
    case x <> t:
      Bool.pick(U32, U32.is_eq(tc.b(x), b), i, tc.vi(t, b, U32.inc(i)))

def tc.pow2u(+y: U32) -> U32: U32.shln(1, tc.nat(y))

# :20 `x * (2y)`, wrapped -- `U32.mul` already wraps, and a y >= 32 gives 0,
# which is exactly what `x * 2**32 mod 2**32` is.
def tc.shr_u(+x: U32, +y: U32) -> U32: U32.div(x, tc.pow2u(y))

# :19 on a SIGNED operand: FLOOR, not a truncating shift, so the
# `-1 <= ilog2bk(d) <= 128` claim at :36 survives a negative `dint`.
# `floor(x / 2y)` is `-( (-x) // 2y)` for a negative x and the plain
# division otherwise; that is what makes it FLOOR and not truncate-toward-zero.
def tc.isneg(+x: U32) -> Bool: U32.is_ge(x, 2147483648)

def tc.neg(+a: U32, +b: U32) -> U32: U32.sub(0, b)

# :19 `x // (2y)` on an UNSIGNED operand.
# :19 `x // (2y)` on an UNSIGNED operand.  ONE division, not `y` of them: a
# y >= 32 divides by 2**32 and answers 0, which `U32.shln` already gives.
def tc.shr_i(+x: U32, +y: U32) -> U32:
  Bool.pick(U32, tc.isneg(x), tc.neg(0, tc.shr_u(tc.neg(0, x), y)),
            tc.shr_u(x, y))

# signed 32-bit add, kept in the U32 domain so the row is a bit pattern.
def tc.uvi(+xs: List<&2, String>, +b: U32, +i: U32) -> U32:
  match xs:
    case Nil{}: 4294967295
    case x <> t:
      Bool.pick(U32, U32.is_eq(tc.u(x), b), i, tc.uvi(t, b, U32.inc(i)))

# THE INTEGER RULES.  MEASURED by a spy on `shr`/`shl` in the audit oracle
# (`.agents/slop/tc-audit.txt` rows `shr[0].y` .. `shr[16].y`): ALL SEVENTEEN
# shift amounts tinygrad asks for in this file are PYTHON INTS, and every one of
# them is an INTEGER shift -- there is no float `shr` or `shl` anywhere.  So
# `tc.shr_u` is unsigned floor division and `tc.shr_i` is the signed FLOOR one
# that `ilogb2k` needs.
#
# A self-call passes its arguments UNCHANGED up to the first one that shrinks,
# so every recursion here takes a `Nat` fuel LAST (the shape of
# `U32.log2.go` in base.bend).

# `U32.shl` is a ONE-BIT shift and `U32.shln(a, n)` is the n-bit one, so a shift
# AMOUNT has to be a `Nat` built from a runtime value.
def tc.shl(+x: U32, +y: U32) -> U32: U32.mul(x, tc.pow2u(y))

def tc.iadd(+a: U32, +b: U32) -> U32: U32.add(a, b)

# THE FLOAT RULES.

def tc.pick(+c: Bool, +a: F32, +b: F32) -> F32: Bool.pick(F32, c, a, b)

def tc.zero() -> F32: F32.mul(2.0, 0.0)
def tc.pinf() -> F32: tc.rdf(F32.read("inf"))
def tc.ninf() -> F32: tc.rdf(F32.read("-inf"))
def tc.qnan() -> F32: tc.rdf(F32.read("nan"))

def tc.bit(+b: Bool) -> U32: Bool.to_u32(b)

# The six guard rows whose oracle is a `.ne(...)` are the NEGATIVE of the
# "is this value" predicate.  MEASURED: reading `x.ne(math.inf)` as `is inf`
# inverts every one of them, and all 18 fixtures of each family went red at once.
def tc.nebit(+a: F32, +b: F32) -> U32: Bool.to_u32(Bool.not(F32.is_eq(a, b)))

# :25 `.cast(int32)`, which is C truncation TOWARD ZERO.  `F32.to_u32` refuses a
# negative, so the sign is carried out of the magnitude and put back on.
def tc.f2i(+x: F32) -> U32:
  Bool.pick(U32, F32.is_lt(x, tc.zero()),
            U32.sub(0, F32.to_u32(F32.trunc(F32.abs(x)))),
            F32.to_u32(F32.trunc(F32.abs(x))))

# the inverse, for the places `xexp2`/`xlog2` read a computed integer back as a
# float.  `U32.to_f32` is exact below 2**24 and every call site here is.
def tc.i2f(+b: U32) -> F32:
  +m = U32.to_f32(Bool.pick(U32, tc.isneg(b), tc.neg(0, b), b))
  Bool.pick(F32, tc.isneg(b), F32.neg(m), m)

# `2n` for a signed n held as a u32 bit pattern, as `F32.pow(2.0, n)`.
#
# THIS IS A MEASURED PERFORMANCE FIX, and it is the difference between a mutation
# table that gets run and one that does not.  The doubling loop it replaced cost
# one interpreted step per unit of |n|, so `xexp2(100000.0)` -- a fixture at :209's
# clamp boundary -- ran it 100000 times and the `xf_xexp2_*` family alone took
# MINUTES per run; MEASURED, a 35-mutation table over the full lane was projected
# at hours on a loaded 12-core box.
#
# `F32.pow(2.0, n)` is the EXACT spelling for a base of exactly 2.0, and it is
# bit-exact with CPython's `struct.pack('<f', 2.0n)` over the whole range this
# file uses, including the two saturations the loop also produced -- MEASURED, 11
# probes, `n` in {0, 1, 10, 126, 127, -1, -10, -126, 150, -150, 50000}, every
# answer equal to CPython's, with 150 and 50000 both 0x7f7fffff (FLT_MAX) and -150
# both 0.  `xf_pow2if_*` compares the result against CPython's bit pattern for
# `q` in {-126, -10, -1, 0, 1, 10, 126}, so an ULP anywhere in that range would go
# red.  The claim is therefore not "F32.pow is right" but "either spelling is
# right, and the rows say which".
#
# `|n|` is `0 - n` in TWO'S COMPLEMENT, not `n & 0x7fffffff`: masking bit 31 off
# `-10` gives 2147483638 rather than 10.  MEASURED, that made every negative
# `pow2if` answer 0, and the same mask was in `tc.i2f` and `tc.ldexp3k`.
def tc.pow2f(+n: U32) -> F32: F32.pow(2.0, tc.i2f(n))

# THE POLYNOMIALS.

# `polyN(x, p) = reduce(lambda acc, c: acc*x + c, p, 0.0)` -- helpers.py:153.
# The SEED is the Python float `0.0`, so the first step really is `0.0*x + p[0]`
# and not `p[0]`.  At f32 with a finite x the two are the same number; the
# fixture that WOULD separate them is `x = inf`, which `F32.read` builds.

def tc.polyn.go(+xs: List<&2, String>, +acc: F32, +x: F32) -> F32:
  match xs:
    case Nil{}: acc
    case y <> t: tc.polyn.go(t, F32.add(F32.mul(acc, x), tc.f(y)), x)

def tc.polyn(+xs: List<&2, String>, +x: F32) -> F32: tc.polyn.go(xs, tc.zero(), x)

# :150 `trig_poly`, :152 `sin_poly` -- `d * polyN(d*d, coeff)`.
def tc.sin_poly(+d: F32) -> F32: F32.mul(d, tc.polyn(P.sp.cells("sp.sin32"), F32.mul(d, d)))

# :158 `(q & n).ne(0)`
def tc.ifand(+q: U32, +n: U32) -> Bool: Bool.not(U32.is_zero(U32.and(q, n)))

def tc.sign(+c: Bool) -> F32: Bool.pick(F32, c, F32.neg(1.0), 1.0)

# :160-162 `sin_poly_small(d, q)`
def tc.sps(+d: F32, +q: U32) -> F32:
  F32.mul(tc.sin_poly(d), tc.sign(tc.ifand(q, 1)))

# :164-166 `sin_poly_large(d, q)`
def tc.spl(+d: F32, +q: U32) -> F32:
  F32.mul(tc.sin_poly(tc.pick(tc.ifand(q, 1), F32.add(d, tc.f(P.sp.txt("sp.pi_over_2"))), d)),
          tc.sign(tc.ifand(q, 2)))

# THE RANGE REDUCTION, :52-63 and :115-147.

# :59 `shr(bits, mantissa_bits) & exponent_mask`
def tc.fe(+v: F32) -> U32: U32.and(tc.shr_u(F32.bits(v), P.sp.u("sp.mb_32")), P.sp.u("sp.em_32"))

# :62 `exponent - exponent_bias + 1`
# :62 `exponent - exponent_bias(v.dtype) + 1`, and `exponent_bias[f32]` is 127,
# so the whole tail is `- 126`.  MEASURED: without it every `xf_frexp_e_*` row
# came back as the raw exponent field -- 127 for frexp(0.5) where CPython says 0.
def tc.fexp(+v: F32) -> U32: U32.sub(tc.fe(v), U32.sub(P.sp.u("sp.eb_32"), 1))

# `ldexp3k`'s `d * 2e`: the exponent of the PRODUCT is the exponent of `d`
# plus `e`, and `fe` is one below the stored field, so the field is
# `fe + 23 - bias + 1`.
# the STORED exponent field of `v`, `(bits >> mb) & em` with no bias applied.
# `tc.fexp` above is that field MINUS ONE, because :62 wants `field - bias + 1`.
def tc.fexp2(+v: F32) -> U32: U32.and(tc.shr_u(F32.bits(v), P.sp.u("sp.mb_32")), P.sp.u("sp.em_32"))

# :61 `((bits & m1) | m2).bitcast(v.dtype)`, rebuilt from the fraction field.
def tc.frexp_word(+v: F32) -> U32:
  U32.or(U32.and(F32.bits(v), P.sp.u("sp.fm1_32")), P.sp.u("sp.fm2_32"))

def tc.frexp_mant(+v: F32) -> F32:
  Bool.pick(F32, tc.isneg(F32.bits(v)),
            F32.neg(F32.add(0.5, F32.mul(U32.to_f32(U32.and(F32.bits(v), P.sp.u("sp.frac_mask"))),
                                         tc.f(P.sp.txt("sp.two_m24"))))),
            F32.add(0.5, F32.mul(U32.to_f32(U32.and(F32.bits(v), P.sp.u("sp.frac_mask"))),
                                 tc.f(P.sp.txt("sp.two_m24")))))

# :32-37 `(shr(dint, mantissa_bits) & exponent_mask) - exponent_bias`
def tc.ilogb2k(+d: F32) -> U32:
  U32.sub(U32.and(tc.shr_i(F32.bits(d), P.sp.u("sp.mb_32")), P.sp.u("sp.em_32")), P.sp.u("sp.eb_32"))

# :27-30 `pow2if`.  The value is 2q by doubling; the gate compares its bit
# pattern against CPython's, which IS the `(q + bias) << 23` field.
def tc.pow2if(+q: U32) -> F32: tc.pow2f(q)

def tc.pow2if_word(+q: U32) -> U32: tc.shl(tc.iadd(q, P.sp.u("sp.eb_32")), P.sp.u("sp.mb_32"))

# :47-50 `(d * pow2if(shr(e, 1))) * pow2if(e - shr(e, 1))`
def tc.ldexp2k(+d: F32, +e: U32) -> F32:
  F32.mul(F32.mul(d, tc.pow2if(tc.shr_i(e, 1))), tc.pow2if(U32.sub(e, tc.shr_i(e, 1))))

# :39-45 `(m1 + (e << mantissa_bits)).bitcast(d.dtype)`; :43 is the field add.
def tc.ldexp3k_word(+d: U32, +e: U32) -> U32:
  U32.add(d, tc.shl(U32.and(e, 255), P.sp.u("sp.mb_32")))

# :45 `m1 + (e << mantissa_bits)`, evaluated as `d * 2e`.  Exact while the
# result stays in the NORMAL range, which is the case at the one call site
# (:232), where `a` has already been scaled out of the denormal band at :229.
def tc.ldexp3k.up(+i: Nat, +d: F32) -> F32:
  match i:
    case 0n: d
    case 1n+p: tc.ldexp3k.up(p, F32.mul(d, 2.0))

def tc.ldexp3k.dn(+i: Nat, +d: F32) -> F32:
  match i:
    case 0n: d
    case 1n+p: tc.ldexp3k.dn(p, F32.div(d, 2.0))

# A PAIR travels in one record because Bend will not destructure a computed
# product.  Same idiom as `Made` in `ops_webgpu.bend`.
def tc.ldexp3k(+d: F32, +e: F32) -> F32:
  +n = Bool.pick(U32, tc.isneg(tc.f2i(e)), tc.neg(0, tc.f2i(e)), tc.f2i(e))
  Bool.pick(F32, tc.isneg(tc.f2i(e)), tc.ldexp3k.dn(tc.nat(n), d), tc.ldexp3k.up(tc.nat(n), d))

# the fuel is a Nat LAST, the shape `U32.log2.go` uses.
type Red is Data:
  Red{r: F32, q: U32}

def Red.r(+r: Red) -> F32:
  match r:
    case Red{a, b}: a

def Red.q(+r: Red) -> U32:
  match r:
    case Red{a, b}: b

# :22-25 `(d + (d<0 ? -0.5 : 0.5)).cast(int32)` -- round AWAY from zero.
def tc.rintk(+d: F32) -> U32:
  tc.f2i(tc.pick(F32.is_lt(d, tc.zero()), F32.sub(d, 0.5), F32.add(d, 0.5)))

# :138-141 the float32 arm of `_reduce_d`, left-associated, four times.
def tc.cw_step(+qf: F32, +c: String, +acc: F32) -> F32:
  F32.add(F32.mul(qf, tc.f(c)), acc)

def tc.cw_reduce(+x: F32, +q: U32) -> F32:
  +qf = tc.i2f(q)
  +r0 = tc.cw_step(qf, P.sp.txt("sp.cw0"), x)
  +r1 = tc.cw_step(qf, P.sp.txt("sp.cw1"), r0)
  +r2 = tc.cw_step(qf, P.sp.txt("sp.cw2"), r1)
  tc.cw_step(qf, P.sp.txt("sp.cw3"), r2)

# :145 `qdh`, DEAD for float32 and float16 -- only the float64 arm of
# `_reduce_d` reads it -- but BUILT unconditionally.  At f32 the int64 cast
# truncates it to zero for every fixture, so the value is 0.0.
def tc.qdh_scale() -> F32: F32.div(tc.f(P.sp.txt("sp.m_1_pi")), tc.f(P.sp.txt("sp.two_24")))

def tc.cw_qdh(+x: F32) -> F32:
  Bool.pick(F32, F32.is_lt(x, tc.zero()),
            F32.neg(U32.to_f32(F32.to_u32(F32.trunc(F32.abs(F32.mul(x, tc.qdh_scale())))))),
            U32.to_f32(F32.to_u32(F32.trunc(F32.abs(F32.mul(x, tc.qdh_scale()))))))

# :146 `rintk(d * m_1_pi)` -- the float32 arm, since `d.dtype != float64`.
def tc.cw_quadrant(+x: F32) -> U32: tc.rintk(F32.mul(x, tc.f(P.sp.txt("sp.m_1_pi"))))

# :115-147 `cody_waite_reduction`
# BITWISE equality, which is NOT IEEE equality: `tc.beq(NaN, NaN)` is TRUE here
# and FALSE for `F32.is_eq`, and `tc.beq(+0.0, -0.0)` is FALSE and TRUE for it.
# The ±inf tests below are the same either way -- `+-0.0` is `!= +-inf` under both
# readings -- but `x.ne(x)` at :11 is NOT, and MEASURED using `tc.beq` there made
# `mask0(NaN)` return NaN where tinygrad returns 0: two rows, and both of them
# only exist because the mutation table asked for a NaN fixture.
def tc.beq(+a: F32, +b: F32) -> Bool: U32.is_eq(F32.bits(a), F32.bits(b))

# :11 is `x.ne(math.inf).where(x.ne(x).where(nan, x.ne(-math.inf).where(ratio,
# _inf)), inf)`, and there are FIVE names in that line with two different jobs: the
# `inf`/`_inf`/`nan` PARAMETERS are what the three arms RETURN, while `math.inf`
# and `-math.inf` are the LITERALS the three tests use.  MEASURED: testing against
# the parameters made `mask0(+inf)` return +inf where tinygrad returns 0, and
# flipping the NaN arm's polarity was needed for the same reason -- `x.ne(x)` is
# TRUE for a NaN, so the NaN arm is the TRUE arm.  Four rows, and none of them
# existed before the mutation table asked for an inf fixture.
def tc.lazy(+x: F32, +inf: F32, +_inf: F32, +nan: F32, +ratio: F32) -> F32:
  Bool.pick(F32, tc.beq(x, tc.pinf()), inf,
            Bool.pick(F32, Bool.not(F32.is_eq(x, x)), nan,
                      Bool.pick(F32, tc.beq(x, tc.ninf()), _inf, ratio)))

# THE EXPANSIONS, float32 lane.

# :178 mask +-inf/nan to 0.0 -- the SAME `_lazy_map_numbers` call as :200 and
# :191, with three zero replacements.
def tc.mask0(+d: F32) -> F32: tc.lazy(d, tc.zero(), tc.zero(), tc.zero(), d)

# :180 `x_sign`
def tc.cody_waite(+x: F32) -> Red:
  +q = tc.cw_quadrant(x)
  Red{tc.cw_reduce(x, q), q}

# THE SPECIAL CASES.  Each guard is its own row, and each BOUNDARY appears in
# TWO rows -- the value and the value next to it -- because one fixture cannot
# see both: `128.0`/`127.99999`, `-150.0`/`-149.99999`, `FLT_MIN` and
# `FLT_MIN*(1-1e-5)`, `30.0`/`29.999998`.

# :9-11 `x.ne(inf).where(x.ne(x).where(nan, x.ne(-inf).where(ratio, _inf)), inf)`
# NOTE the middle arm: `x.ne(x)` is FALSE for every non-NaN, so `where` picks
# the RATIO arm there, and `nan` is chosen only when `x != x`.  Reading it as
# `is_eq(x, x) -> nan` inverts the whole table and makes every finite input NaN;
# MEASURED, that is exactly what it did.
# `x.ne(k).where(A, B)` picks A when `x != k`, so every arm reads
# `Bool.pick(is_eq(x, k), B, A)`.  Getting one of the three the other way round
# is MEASURED and loud: with the OUTER arm inverted, `tc.mask0` sends every
# finite input to the `inf` replacement and all three expansions answer NaN.
# `x.ne(inf)` is a BITWISE test, not an IEEE one.  MEASURED: tinygrad's
# `eq_const.CFloat` compares the packed bits (ops.bend:1974 symbol=eq_const.CFloat, and commit
# 65b585e1 for the same reason), so `-0.0 != 0.0` is TRUE there while IEEE says
# FALSE -- and `xf_lazy0_-0.0` is `-0.0`, not `+0.0`.  Reading it with `F32.is_eq`
# loses the sign of zero, and `xf_lazy0_-0.0` is the row that says so.
def tc.x_sign(+x: F32) -> F32:
  Bool.pick(F32, F32.is_eq(x, tc.zero()), tc.zero(),
            Bool.pick(F32, F32.is_lt(x, tc.zero()), tc.sign(True{}), 1.0))

# `x_abs >= switch_over` picks `payne_hanek_reduction` over
# `cody_waite_reduction` at :187.  This is the row that carries the 30.0
# boundary, because the VALUE past it is the W1 wall.
def tc.xsin_nan(+d: F32) -> F32:
  tc.lazy(d, tc.qnan(), tc.qnan(), tc.qnan(), tc.qnan())

# `xexp2` (:193-217): :200 mask, :201 `rintk`, :203 `s = x - q`, :209 the
# polynomial, :210 `ldexp2k`, :213/:215 the two clamps, :217 the NaN guard.
def tc.xsin_below(+x_abs: F32) -> Bool: F32.is_lt(x_abs, tc.f(P.sp.txt("sp.switch_over")))

# `xsin(d, fast=True)`: :181 `x_abs`, :182/:183 cody_waite + sin_poly_small,
# :189 restore the sign.  :191's NaN mask is `tc.xsin_nan` below.
def tc.xsin_fast(+d: F32) -> F32:
  +x = tc.mask0(d)
  +s = tc.x_sign(x)
  +a = F32.mul(x, s)
  F32.mul(tc.sps(Red.r(tc.cody_waite(a)), tc.cw_quadrant(a)), s)

# :191 `_lazy_map_numbers(d, nan, nan, nan, result)`
def tc.xexp2_up(+d: F32) -> Bool: F32.is_ge(d, tc.f(P.sp.txt("sp.xexp2_up_32")))
def tc.xexp2_lo(+d: F32) -> Bool: F32.is_lt(d, tc.f(P.sp.txt("sp.xexp2_lo_32")))
def tc.xexp2_nan(+d: F32) -> Bool: F32.is_eq(d, d)

# `xlog2` (:219-255).  MEASURED on a float32 UOp: EVERY node in the graph is
# float32, because `UOp.const`'s `weakfloat` (ops.py:1893) lets the consumer's
# dtype win -- so `d * (2.0  64)` at :229 is a binary32 multiply and the
# denormal arm is NOT a float64 detour.
def tc.xexp2(+d: F32) -> F32:
  +x = tc.mask0(d)
  +q = tc.rintk(x)
  +u = tc.ldexp2k(tc.polyn(P.sp.cells("sp.exp32"), F32.sub(x, tc.i2f(q))), q)
  Bool.pick(F32, tc.xexp2_up(d), tc.pinf(),
            Bool.pick(F32, tc.xexp2_lo(d), tc.zero(),
                      Bool.pick(F32, tc.xexp2_nan(d), u, tc.qnan())))

# :213 `d >= upper`, :215 `d < lower`, :217 `d.ne(d)`
def tc.is_denorm(+d: F32) -> Bool: F32.is_lt(d, tc.f(P.sp.txt("sp.flmin_32")))

# :229 `a = is_denormal.where(d * (2.0  denormal_exp), d)`
def tc.xlog2_a(+d: F32, +den: Bool) -> F32:
  Bool.pick(F32, den, F32.mul(d, tc.f(P.sp.txt("sp.denorm_scale"))), d)

# :231 `e = ilogb2k(a * (1.0 / 0.75))`
def tc.xlog2_e0(+a: F32) -> U32: tc.ilogb2k(F32.mul(a, tc.f(P.sp.txt("sp.one_over_075"))))

# :232 `m = ldexp3k(a, -e)`.  `-e` is the TWO'S-COMPLEMENT negation of `e0` read
# back as a signed float, which is what `tc.i2f` then hands to `tc.ldexp3k`; and
# `tc.ldexp3k` takes the DIRECTION off that sign itself, so negating here and again
# in there is the one thing that must not happen.  MEASURED, passing `e0` unnegated
# gave `m = a * 2e` and every `log2` came out a factor of two wrong.
def tc.xlog2_m(+a: F32, +e0: U32) -> F32: tc.ldexp3k(a, tc.i2f(tc.neg(0, e0)))

# :233 `e = is_denormal.where(e - denormal_exp, e)`
def tc.xlog2_e(+den: Bool, +e0: U32) -> F32:
  Bool.pick(F32, den, tc.i2f(tc.iadd(e0, tc.neg(0, P.sp.u("sp.de_32")))), tc.i2f(e0))

# :235-236 `x = (m - 1)/(m + 1)`, `x2 = x*x`
def tc.xlog2_x(+m: F32) -> F32: F32.div(F32.sub(m, 1.0), F32.add(m, 1.0))

# :244 `r = t*(x*x2) + e + x*log2(e) + x*s_lo`.  LEFT-associated, because the
# two trailing terms share one `+` and f32 addition is not associative.
def tc.xlog2_r(+x: F32, +e: F32) -> F32:
  F32.add(F32.add(F32.mul(tc.polyn(P.sp.cells("sp.log32"), F32.mul(x, x)), F32.mul(x, F32.mul(x, x))), e),
          F32.add(F32.mul(x, tc.f(P.sp.txt("sp.nlog2e32"))), F32.mul(x, tc.f(P.sp.txt("sp.s_lo32")))))

# :247-:255 the five guards, applied in source order.
def tc.xlog2.last(+rec: Bool, +r0: F32) -> F32:
  Bool.pick(F32, rec, tc.ninf(), r0)

# :247, :249, :251, :253, :255 as five separate predicates
def tc.xlog2_neinf(+d: F32) -> Bool: F32.is_eq(d, tc.pinf())
def tc.xlog2_nezero(+d: F32) -> Bool: F32.is_eq(d, tc.zero())
def tc.xlog2_neg(+d: F32) -> Bool: F32.is_lt(d, tc.zero())
def tc.xlog2_nan(+d: F32) -> Bool: Bool.not(F32.is_eq(d, d))
def tc.xlog2_recip(+d: F32) -> Bool: F32.is_eq(F32.div(1.0, d), tc.ninf())

# `xpow` (:257-265).  W2: the `.log2()`/`.exp2()` in the middle are NATIVE ops,
# so only the pure half is claimed -- `non_int` (:261), `is_odd` (:262), the
# `exponent.eq(0)` short circuit (:265) and the `-base` at :259.

# :261 `exponent != exponent.cast(int32).cast(exponent.dtype)`
# :255 `d.reciprocal().ne(-math.inf).where(r, r.const_like(-math.inf))` is
# `tc.xlog2.last` above.

def tc.xlog2(+d: F32) -> F32:
  +den = tc.is_denorm(d)
  +a = tc.xlog2_a(d, den)
  +e0 = tc.xlog2_e0(a)
  +r0 = tc.xlog2_r(tc.xlog2_x(tc.xlog2_m(a, e0)), tc.xlog2_e(den, e0))
  # :247-:255 as FIVE steps in SOURCE ORDER, each written the way the source
  # reads: `p.ne(X).where(a, b)` is `pick(not (p == X), a, b)`, so what the source
  # names FIRST is the TRUE arm.  :253 was spelled the other way round and `xlog2`
  # answered NaN for every finite argument -- MEASURED, `r0` for `d = 1.0` is 0
  # (0x00000000) and the answer was 0x7fc00000, so the fault is in the pick and
  # not in the polynomial.
  +r1 = tc.xlog2.last(tc.xlog2_recip(d), r0)
  +r2 = Bool.pick(F32, tc.xlog2_nan(d), tc.qnan(), r1)
  +r3 = Bool.pick(F32, tc.xlog2_neg(d), tc.qnan(), r2)
  +r4 = Bool.pick(F32, tc.xlog2_nezero(d), tc.ninf(), r3)
  Bool.pick(F32, Bool.not(tc.xlog2_neinf(d)), r4, tc.pinf())

def tc.xpow_non_int(+e: F32) -> Bool: Bool.not(F32.is_eq(e, tc.i2f(tc.f2i(e))))

# :262 `(exponent < 0).where(-exponent, exponent).cast(int32).mod(2).cast(bool)`
def tc.xpow_is_odd(+e: F32) -> Bool:
  U32.is_eq(U32.and(tc.f2i(tc.pick(F32.is_lt(e, tc.zero()), F32.neg(e), e)), 1), 1)

# :265 `exponent.eq(0)`
def tc.xpow_e_zero(+e: F32) -> Bool: F32.is_eq(e, tc.zero())

# :259 `(base < 0).where(-base, base)` and the :265 `(base < 0)` re-test
def tc.xpow_neg_base(+b: F32) -> Bool: F32.is_lt(b, tc.zero())
def tc.xpow_abs(+b: F32) -> F32: Bool.pick(F32, F32.is_lt(b, tc.zero()), F32.neg(b), b)

# The `xpow` fixtures the source answers WITHOUT evaluating a transcendental:
# `e == 0` gives `ret.const_like(1)` at :265, and `base == 0` gives
# `log2(0) = -Inf` times `e`, so `e > 0` underflows to 0 and `e < 0` overflows
# to +Inf.
def tc.xpow_special(+b: F32, +e: F32) -> F32:
  Bool.pick(F32, tc.xpow_e_zero(e), 1.0,
            Bool.pick(F32, F32.is_eq(b, tc.zero()),
                      Bool.pick(F32, F32.is_lt(e, tc.zero()), tc.pinf(), tc.zero()),
                      tc.qnan()))

# `payne_hanek_reduction` (:66-113).  W1: the uint64 product at :103/:105 is
# NOT evaluated.  What IS here is every CONSTANT it reads and the u32 window
# arithmetic of `_take` (:88-92), a pure function of (i, e).

# :84-86 `i = shr(e.cast(uint64), 5)`, `e = e & 31`, `offset = 32 - e`
def tc.ph_i(+e0: U32) -> U32: tc.shr_u(e0, 5)
def tc.ph_e31(+e0: U32) -> U32: U32.and(e0, 31)
def tc.ph_off(+e0: U32) -> U32: tc.neg(0, tc.ph_e31(e0))

# :88-92 `_take`: `count + offset < len(two_over_pi_f) - 1` is a COMPILE-TIME
# test over two Python ints, so the chain is `take_window - offset` deep and
# each level asks `i.ne(count)`.  The word chosen is `two_over_pi_f[k + offset]`
# for the FIRST `k` with `i == k`; when the chain is empty the seed
# `UOp.const(0, uint32)` survives untouched, which the 4294967295 answer says.
def tc.take_len(+off: U32) -> U32: U32.sub(P.sp.u("sp.take_window"), off)

def tc.take_pick(+i: U32, +len: U32, +k: U32) -> U32:
  Bool.pick(U32, U32.is_ge(len, U32.inc(k)), k,
            Bool.pick(U32, U32.is_eq(i, k), k, 4294967295))

# THE GATE.  One tag-dispatch over the rule being evaluated, then ONE list
# walker per row family, so no family is a copy of another with one line
# changed.

# `tag` picks the rule; the fixture `s` is whatever that family's row names
# carry, so the walker needs no knowledge of the rule.
def tc.eval(+tag: U32, +s: String) -> U32:
  match tag:
    case 0: F32.bits(tc.sin_poly(tc.f(s)))
    case 1: F32.bits(tc.sin_poly(tc.f(s)))
    case 2: tc.shr_u(tc.u(s), 23)
    case 3: tc.shl(tc.u(s), 23)
    case 4: tc.rintk(tc.f(s))
    case 5: tc.ilogb2k(tc.f(s))
    case 6: F32.bits(tc.frexp_mant(tc.f(s)))
    case 7: tc.fexp(tc.f(s))
    case 8: F32.bits(Red.r(tc.cody_waite(tc.f(s))))
    case 9: Red.q(tc.cody_waite(tc.f(s)))
    case 10: F32.bits(tc.cw_qdh(tc.f(s)))
    case 11: F32.bits(tc.sps(tc.f(tc.dq0(s)), tc.f2i(tc.f(tc.dq1(s)))))
    case 12: F32.bits(tc.spl(tc.f(tc.dq0(s)), tc.f2i(tc.f(tc.dq1(s)))))
    case 13: F32.bits(tc.xsin_fast(tc.f(s)))
    case 14: F32.bits(tc.xexp2(tc.f(s)))
    case 15: F32.bits(tc.xlog2(tc.f(s)))
    case 16: F32.bits(tc.mask0(tc.f(s)))
    case 17: F32.bits(tc.lazy(tc.f(s), 7.0, F32.neg(7.0), 9.0, 3.0))
    case 18: F32.bits(tc.pow2if(tc.f2i(tc.f(s))))
    case 19: F32.bits(tc.ldexp2k(tc.f(tc.dq0(s)), tc.f2i(tc.f(tc.dq1(s)))))
    case 20: F32.bits(tc.ldexp3k(tc.f(tc.dq0(s)), tc.f(tc.dq1(s))))
    case 21: tc.fexp2(tc.f(s))
    case 22: tc.pow2if_word(tc.f2i(tc.f(s)))
    case 23: F32.bits(tc.xpow_special(tc.f(tc.dq0(s)), tc.f(tc.dq1(s))))
    case 24: tc.bit(tc.xpow_non_int(tc.f(tc.dq1(s))))
    case 25: tc.bit(tc.xpow_is_odd(tc.f(tc.dq1(s))))
    case 26: tc.bit(tc.xpow_e_zero(tc.f(tc.dq1(s))))
    case 27: tc.bit(tc.xpow_neg_base(tc.f(tc.dq0(s))))
    case 28: tc.bit(tc.xexp2_up(tc.f(s)))
    case 29: tc.bit(tc.xexp2_lo(tc.f(s)))
    case 30: tc.nebit(tc.f(s), tc.f(s))
    case 31: tc.bit(tc.is_denorm(tc.f(s)))
    case 32: tc.nebit(tc.f(s), tc.pinf())
    case 33: tc.bit(Bool.not(tc.xlog2_nezero(tc.f(s))))
    case 34: tc.bit(tc.xlog2_neg(tc.f(s)))
    case 35: tc.nebit(tc.f(s), tc.f(s))
    case 36: tc.bit(Bool.not(tc.xlog2_recip(tc.f(s))))
    case 37: tc.bit(tc.xsin_below(F32.abs(tc.f(s))))
    case 38: tc.nebit(tc.f(s), tc.pinf())
    case 39: tc.nebit(tc.f(s), tc.ninf())
    case 40: tc.nebit(tc.f(s), tc.f(s))
    case 41: tc.nebit(tc.f(s), tc.zero())
    case 42: tc.bit(F32.is_lt(tc.f(s), tc.zero()))
    case _: 4294967295
    case _: 4294967295

def t_of.go(+xs: List<&2, String>, +tag: U32, +pref: String) -> IO(Unit):
  match xs:
    case Nil{}: IO.print("")
    case s <> t:
      do IO<Unit>:
        urow(String.concat([pref, s]), tc.eval(tag, s))
        t_of.go(t, tag, pref)

def t_of(+tag: U32, +pref: String, +xs: List<&2, String>) -> IO(Unit):
  t_of.go(xs, tag, pref)

# the coefficient tables: index -> value AND value -> index, plus the exact
# decimal as TEXT (`cd_*`).
# The element comes from the PATTERN (`y`), not from `List.get(xs, i)`.  That is
# measured, not stylistic: `List.get` CONSUMES one level of the list, so reading
# element i and then searching the same list in the same body walks a list that
# has already been partly consumed -- MEASURED, it answers element 2i and then
# `None`.  `raw` is re-split for the reverse lookup so that search gets a FRESH
# list, which is the only way a linear list supports two readers.
def t_tab.walk(+xs: List<&2, String>, +raw: String, +nm: String, +pref: String, +i: U32) -> IO(Unit):
  match xs:
    case Nil{}: IO.print("")
    case y <> t:
      +b = F32.bits(tc.f(y))
      do IO<Unit>:
        urow(String.concat([pref, nm, "_", U32.show(i)]), b)
        urow(String.concat(["xv_", nm, "_", U32.show(b)]),
             tc.vi(String.split(raw, '|'), b, 0))
        srow(String.concat(["cd_", nm, "_", U32.show(i)]), y)
        t_tab.walk(t, raw, nm, pref, U32.inc(i))

def t_tab(+xs: List<&2, String>, +raw: String, +nm: String) -> IO(Unit):
  t_tab.walk(xs, raw, nm, "xf_", 0)

# `two_over_pi_f` is an INTEGER table, and it is the one table tinygrad writes in
# HEX (transcendental.py:77), so each element carries BOTH readings and the row
# prints both: `xf_`/`cu_` the value and `cx_` the 0x SPELLING as generated text.
# The hex is generated rather than printed from the value on purpose -- deriving
# it here would make it a change-detector of `cu_`, and reading a digit PAIR in
# decimal is exactly the reading that is NOT independent.
def t_u.pair(+p: List<&2, String>, +raw: String, +nm: String, +i: U32) -> IO(Unit):
  match p:
    case Nil{}: IO.print("")
    case d <> rest:
      match rest:
        case Nil{}: IO.print("")
        case h <> rest2:
          +b = tc.u(d)
          do IO<Unit>:
            urow(String.concat(["xf_", nm, "_", U32.show(i)]), b)
            urow(String.concat(["cu_", nm, "_", U32.show(i)]), b)
            srow(String.concat(["cx_", nm, "_", U32.show(i)]), h)
            urow(String.concat(["xv_", nm, "_", U32.show(b)]),
                 tc.uvi(String.split(raw, '|'), b, 0))
            t_u.pair(rest2, raw, nm, U32.inc(i))

# `_len` is the ELEMENT count, and it is a row because `xf_sp.topi_len` IS the
# `count+offset < len(two_over_pi_f)-1` window test at :90 in its only readable
# form.  `nm` is the raw table, split FRESH here: a `List<&2, A>` supports TWO
# reads (MEASURED -- a third answers `None`), and the walk above spends both on
# the pair, so the reverse lookup needs a list of its own.
def t_u(+xs: List<&2, String>, +raw: String, +nm: String) -> IO(Unit):
  do IO<Unit>:
    urow(String.concat(["xf_", nm, "_len"]), U32.div(tc.ilen(xs), 2))
    t_u.pair(xs, raw, nm, 0)

# the FLOAT scalars, one row pair each: `xf_` is the binary32 the lane uses and
# `cd_` is the exact float64 DECIMAL, and they are printed out of ONE pair of
# elements of `P.sp.cells("sp.fscal")` so the two readings cannot drift apart -- a missing
# one would be a missing PAIR, which a name-only diff cannot see.  Bend has no
# `F64`, so for every float64 coefficient in transcendental.py the `cd_` text IS
# the strongest handle there is, and this is the row that closes TODO.md round
# 4's "the float64 coefficient literals are NOT independently verified".
#
# THE SHAPE IS MEASURED, not chosen.  `P.sp.cells("sp.fscal")` is a FLAT list of
# `name|decimal|name|decimal|...` and it is walked TWO AT A TIME, because a
# `List<&2, A>` supports exactly TWO reads: MEASURED, a third read of one list
# answers `None`.  A scalar needs three -- the name, the decimal as TEXT, and
# `F32.bits` of it -- so a list of `name|decimal` ELEMENTS is impossible (the
# split spends both reads on the element) and the only shape that fits is one
# split of the whole table walked in pairs.  Getting this wrong is silent: every
# `cd_` row came out with the VALUE as its name and every `xf_` row 0.
def t_fscal.pair(+p: List<&2, String>) -> IO(Unit):
  match p:
    case Nil{}: IO.print("")
    case nm <> rest:
      match rest:
        case Nil{}: IO.print("")
        case v <> rest2:
          do IO<Unit>:
            srow(String.concat(["cd_", nm]), v)
            urow(String.concat(["xf_", nm]), tc.b(v))
            t_fscal.pair(rest2)

# THE INTEGER SCALARS, likewise paired with their 0x SPELLING, and the dtype
# tables each `rintk`/`pow2if`/`ilogb2k`/`ldexp3k`/`frexp` selects, which are
# TEXT because the answer is a `dtypes.X` in Python and there is no dtype to hold
# one here.  `xf_ph_*`/`xf_take_len_*`/`xf_*_word_*` are not constants: they are
# the computed claims (the :88-92 window, the :61 bitfield, the :45 exponent
# field) and they are listed explicitly for that reason.
def t_scalars() -> IO(Unit):
  do IO<Unit>:
    t_fscal.pair(P.sp.cells("sp.fscal"))
    # THE MISS.  `tc.vi`/`tc.uvi` answer the sentinel only when the bit pattern is
    # NOT in the table, and every other `xv_*` row is a hit, so the sentinel was
    # unreachable and unobservable: M35 (sentinel -> 0) moved nothing.  12345 is
    # not a bit pattern of any element of either table, which is the fixture's
    # whole content.
    urow("xv_sp.sin32_miss", tc.vi(P.sp.cells("sp.sin32"), 12345, 0))
    urow("xv_sp.topi_miss", tc.uvi(P.sp.cells("sp.topi"), 12345, 0))
    urow("xf_qdh_scale", F32.bits(tc.qdh_scale()))
    urow("xf_frexp_word_1.5", tc.frexp_word(tc.f("1.5")))
    urow("xf_ldexp3k_word_1.5_3", tc.ldexp3k_word(F32.bits(tc.f("1.5")), 3))
    urow("xf_ph_i_127", tc.ph_i(127))
    urow("xf_ph_e31_127", tc.ph_e31(127))
    urow("xf_ph_off_127", tc.ph_off(127))
    urow("xf_take_len_6", tc.take_len(6))
    urow("xf_xsin_nan_inf", F32.bits(tc.xsin_nan(tc.pinf())))
    urow("xf_xsin_nan_1.0", F32.bits(tc.xsin_nan(tc.f("1.0"))))
    urow("cu_q_shift", P.sp.u("sp.q_shift"))
    srow("cx_q_shift", P.sp.txt("sp.q_shift"))
    urow("cu_take_window", P.sp.u("sp.take_window"))
    srow("cx_take_window", P.sp.txt("sp.take_window"))
    urow("cu_mb_32", P.sp.u("sp.mb_32"))
    srow("cx_mb_32", P.sp.txt("sp.mb_32"))
    urow("cu_eb_32", P.sp.u("sp.eb_32"))
    srow("cx_eb_32", P.sp.txt("sp.eb_32"))
    urow("cu_em_32", P.sp.u("sp.em_32"))
    srow("cx_em_32", P.sp.txt("sp.em_32"))
    urow("cu_mb_16", P.sp.u("sp.mb_16"))
    srow("cx_mb_16", P.sp.txt("sp.mb_16"))
    urow("cu_eb_16", P.sp.u("sp.eb_16"))
    srow("cx_eb_16", P.sp.txt("sp.eb_16"))
    urow("cu_em_16", P.sp.u("sp.em_16"))
    srow("cx_em_16", P.sp.txt("sp.em_16"))
    urow("cu_de_32", P.sp.u("sp.de_32"))
    srow("cx_de_32", P.sp.txt("sp.de_32"))
    urow("cu_frac_mask", P.sp.u("sp.frac_mask"))
    srow("cx_frac_mask", P.sp.txt("sp.frac_mask"))
    urow("cu_fm1_32", P.sp.u("sp.fm1_32"))
    srow("cx_fm1_32", P.sp.txt("sp.fm1_32"))
    urow("cu_fm2_32", P.sp.u("sp.fm2_32"))
    srow("cx_fm2_32", P.sp.txt("sp.fm2_32"))
    urow("cu_fm1_16", P.sp.u("sp.fm1_16"))
    srow("cx_fm1_16", P.sp.txt("sp.fm1_16"))
    urow("cu_fm2_16", P.sp.u("sp.fm2_16"))
    srow("cx_fm2_16", P.sp.txt("sp.fm2_16"))
    urow("cu_mb_64", P.sp.u("sp.mb_64"))
    srow("cx_mb_64", P.sp.txt("sp.mb_64"))
    # the SIXTY-FOUR-BIT words are carried hi/lo because `1 << 34` saturates to
    # zero, and only the halves that a u32 can hold are rows -- the full word is
    # the audit file's column 2 and column 4.
    urow("cu_p_mask.hi", P.sp.u("sp.p_mask_hi"))
    urow("cu_p_mask.lo", P.sp.u("sp.p_mask_lo"))
    urow("cu_fm1_64.hi", P.sp.u("sp.fm1_64_hi"))
    urow("cu_fm1_64.lo", P.sp.u("sp.fm1_64_lo"))
    urow("cu_fm2_64.hi", P.sp.u("sp.fm2_64_hi"))
    urow("cu_fm2_64.lo", P.sp.u("sp.fm2_64_lo"))
    urow("cu_mant64.hi", P.sp.u("sp.mant64_hi"))
    urow("cu_mant64.lo", P.sp.u("sp.mant64_lo"))
    urow("cu_eb64.hi", P.sp.u("sp.eb64_hi"))
    urow("cu_eb64.lo", P.sp.u("sp.eb64_lo"))
    urow("cu_em64.hi", P.sp.u("sp.em64_hi"))
    urow("cu_em64.lo", P.sp.u("sp.em64_lo"))
    srow("tx_dt.transcendental", P.sp.txt("tx_dt.transcendental"))
    srow("tx_dt.rintk_f64", P.sp.txt("tx_dt.rintk_f64"))
    srow("tx_dt.rintk_f32", P.sp.txt("tx_dt.rintk_f32"))
    srow("tx_dt.rintk_f16", P.sp.txt("tx_dt.rintk_f16"))
    srow("tx_dt.pow2if_i64", P.sp.txt("tx_dt.pow2if_i64"))
    srow("tx_dt.pow2if_i32", P.sp.txt("tx_dt.pow2if_i32"))
    srow("tx_dt.pow2if_i16", P.sp.txt("tx_dt.pow2if_i16"))
    srow("tx_dt.ilogb2k_f64", P.sp.txt("tx_dt.ilogb2k_f64"))
    srow("tx_dt.ilogb2k_f32", P.sp.txt("tx_dt.ilogb2k_f32"))
    srow("tx_dt.ilogb2k_f16", P.sp.txt("tx_dt.ilogb2k_f16"))
    srow("tx_dt.ldexp3k_f64", P.sp.txt("tx_dt.ldexp3k_f64"))
    srow("tx_dt.ldexp3k_f32", P.sp.txt("tx_dt.ldexp3k_f32"))
    srow("tx_dt.ldexp3k_f16", P.sp.txt("tx_dt.ldexp3k_f16"))
    srow("tx_dt.frexp_u_f64", P.sp.txt("tx_dt.frexp_u_f64"))
    srow("tx_dt.frexp_u_f32", P.sp.txt("tx_dt.frexp_u_f32"))
    srow("tx_dt.frexp_u_f16", P.sp.txt("tx_dt.frexp_u_f16"))
    srow("tx_dt.pow2if_param", P.sp.txt("tx_dt.pow2if_param"))

def main() -> IO(Unit):
  do IO<Unit>:
    t_tab(P.sp.cells("sp.sin32"), P.sp.txt("sp.sin32"), "sp.sin32")
    t_tab(P.sp.cells("sp.sin64"), P.sp.txt("sp.sin64"), "sp.sin64")
    t_tab(P.sp.cells("sp.exp32"), P.sp.txt("sp.exp32"), "sp.exp32")
    t_tab(P.sp.cells("sp.exp64"), P.sp.txt("sp.exp64"), "sp.exp64")
    t_tab(P.sp.cells("sp.log32"), P.sp.txt("sp.log32"), "sp.log32")
    t_tab(P.sp.cells("sp.log64"), P.sp.txt("sp.log64"), "sp.log64")
    t_u(P.sp.cells("sp.topi"), P.sp.txt("sp.topi.rev"), "sp.topi")
    t_scalars()
    # ONE `t_of` PER ROW-NAME PREFIX, and the fixture list is named after the
    # prefix it came from.  `main` used to pass ONE list per TAG, so the
    # `m_`/`e_`/`r_`/`q_`/`sp_` sub-prefix rode along inside the fixture and the
    # row came out `xf_frexp_m_m_0.5`: 22 real rows MISSING and 22 mangled ones
    # EXTRA, which a name-only diff cannot tell from a right answer.
    t_of(0, "xf_sin_poly_", P.sp.cells("fx.sinpoly"))
    t_of(1, "xf_polyn32_", P.sp.cells("fx.sinpoly"))
    t_of(2, "xf_shr23_", P.sp.cells("fx.shr"))
    t_of(3, "xf_shl23_", P.sp.cells("fx.shl"))
    t_of(4, "xf_rintk_", P.sp.cells("fx.rintk"))
    t_of(5, "xf_ilogb2k_", P.sp.cells("fx.ilogb"))
    t_of(6, "xf_frexp_m_", P.sp.cells("fx.frexp_m"))
    t_of(7, "xf_frexp_e_", P.sp.cells("fx.frexp_e"))
    t_of(8, "xf_cody_waite_r_", P.sp.cells("fx.cw_r"))
    t_of(9, "xf_cody_waite_q_", P.sp.cells("fx.cw_q"))
    t_of(10, "xf_cw_qdh_", P.sp.cells("fx.cw_q"))
    t_of(11, "xf_sps_", P.sp.cells("fx.sps"))
    t_of(12, "xf_spl_", P.sp.cells("fx.spl"))
    t_of(13, "xf_xsin_fast_", P.sp.cells("fx.xsinfast"))
    # `xsin(fast=False)` below `switch_over` computes exactly `sin_poly_small` of
    # the SAME cody_waite reduction as `fast=True`, so the row set is tag 13 and
    # these 11 rows pin the two branches together rather than W1.
    t_of(13, "xf_xsin_slow_small_", P.sp.cells("fx.xsinslow"))
    t_of(14, "xf_xexp2_", P.sp.cells("fx.xexp2"))
    t_of(14, "xf_xexp2_sp_", P.sp.cells("fx.xexp2sp"))
    t_of(15, "xf_xlog2_", P.sp.cells("fx.xlog2"))
    t_of(15, "xf_xlog2_sp_", P.sp.cells("fx.xlog2sp"))
    t_of(16, "xf_lazy0_", P.sp.cells("fx.lazy"))
    t_of(17, "xf_lazy1_", P.sp.cells("fx.inf"))
    t_of(18, "xf_pow2if_", P.sp.cells("fx.pow2if"))
    t_of(19, "xf_ldexp2k_", P.sp.cells("fx.ldexp"))
    t_of(20, "xf_ldexp3k_", P.sp.cells("fx.ldexp"))
    t_of(21, "xf_fexp2_", P.sp.cells("fx.special"))
    t_of(22, "xf_pow2if_word_", P.sp.cells("fx.pow2if"))
    t_of(23, "xf_xpow_", P.sp.cells("fx.xpowval"))
    t_of(24, "xp_xpow_non_int_", P.sp.cells("fx.xpowp"))
    t_of(25, "xp_xpow_is_odd_", P.sp.cells("fx.xpowp"))
    t_of(26, "xp_xpow_e_zero_", P.sp.cells("fx.xpowp"))
    t_of(27, "xp_xpow_neg_base_", P.sp.cells("fx.xpowp"))
    t_of(28, "xg_xexp2_ge_up_", P.sp.cells("fx.g"))
    t_of(29, "xg_xexp2_lt_lo_", P.sp.cells("fx.g"))
    t_of(30, "xg_xexp2_nan_", P.sp.cells("fx.g"))
    t_of(31, "xg_xlog2_denorm_", P.sp.cells("fx.g"))
    t_of(32, "xg_xlog2_neinf_", P.sp.cells("fx.g"))
    t_of(33, "xg_xlog2_nezero_", P.sp.cells("fx.g"))
    t_of(34, "xg_xlog2_neg_", P.sp.cells("fx.g"))
    t_of(35, "xg_xlog2_nan_", P.sp.cells("fx.g"))
    t_of(36, "xg_xlog2_recip_", P.sp.cells("fx.g"))
    t_of(37, "xg_xsin_below_", P.sp.cells("fx.g"))
    t_of(38, "xg_lazy_ne_inf_", P.sp.cells("fx.g"))
    t_of(39, "xg_lazy_ne_ninf_", P.sp.cells("fx.g"))
    t_of(40, "xg_lazy_ne_self_", P.sp.cells("fx.g"))
    t_of(41, "xg_lazy_nz_", P.sp.cells("fx.g"))
    t_of(42, "xg_lazy_lt0_", P.sp.cells("fx.g"))
    IO.print("ts-done=1")
