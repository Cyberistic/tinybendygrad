# (tinygrad/mixin/dtype.py:17 symbol=commit_dtype) reads `self._uop.vmin` and

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F

# THE READERS. `dtype` is `DTypeMixin.dtype` (tinygrad/dtype.py:10), a property every carrier

def md_dt(+fx: F.Folded, i: U32) -> S.Dt:
  Maybe.default(&2, S.Dt, F.fold.dt(F.Folded.ar(fx), F.Folded.t(fx), i), S.void())

def md_ar(fx: F.Folded) -> O.Arena: F.Folded.ar(fx)

def md_dt_eq(x: S.Dt, y: S.Dt) -> Bool: O.eq_dt(x, y)

#   `dtypes.weaks` (tinygrad/dtype.py:160) is `(weakint, weakfloat)`, and `bitcast` (tinygrad/dtype.py:52)
def md_weak.cls(cls: S.Cls) -> Bool:
  match cls:
    case S.CWeakInt{}: True{}
    case S.CWeakFloat{}: True{}
    case _: False{}

def md_weak(d: S.Dt) -> Bool: md_weak.cls(S.Dt.cls(d))

# `dtypes.weakint` alone -- tinygrad/dtype.py:17's test and ONLY tinygrad/dtype.py:17's test.
def md_weakint.cls(cls: S.Cls) -> Bool:
  match cls:
    case S.CWeakInt{}: True{}
    case _: False{}

def md_weakint(d: S.Dt) -> Bool: md_weakint.cls(S.Dt.cls(d))

# THE THREE `_eval` DTYPE SETS -- tinygrad/uop/ops.py:527-529, each spelled there as a tuple
def dt_is_bool.cls(cls: S.Cls) -> Bool:
  match cls:
    case S.CBool{}: True{}
    case _: False{}

def dt_is_bool(d: S.Dt) -> Bool: dt_is_bool.cls(S.Dt.cls(d))

def dt_is_int.cls(cls: S.Cls) -> Bool:
  match cls:
    case S.CSint{}: True{}
    case S.CUint{}: True{}
    case S.CWeakInt{}: True{}
    case _: False{}

def dt_is_int(d: S.Dt) -> Bool: dt_is_int.cls(S.Dt.cls(d))

def dt_is_float.cls(cls: S.Cls) -> Bool:
  match cls:
    case S.CFloat{}: True{}
    case S.CWeakFloat{}: True{}
    case _: False{}

def dt_is_float(d: S.Dt) -> Bool: dt_is_float.cls(S.Dt.cls(d))

# `dtypes.default_int` is `dtypes.i32` (tinygrad/dtype.py:139), which is what `default_int=None`
def md_default_int() -> S.Dt: S.int32()


def md_i64_max_u(bits: U32) -> H.I64:
  match bits:
    case 8: H.i64_of_hi_lo(0, 255)
    case 16: H.i64_of_hi_lo(0, 65535)
    case 32: H.i64_of_hi_lo(0, 4294967295)
    case _: H.i64_of_hi_lo(2147483647, 4294967295)

def md_i64_min_s(bits: U32) -> H.I64:
  match bits:
    case 8: H.i64_of_hi_lo(4294967295, 4294967168)
    case 16: H.i64_of_hi_lo(4294967295, 4294934528)
    case 32: H.i64_of_hi_lo(4294967295, 2147483648)
    case _: H.i64_of_hi_lo(2147483648, 0)

def md_i64_max_s(bits: U32) -> H.I64:
  match bits:
    case 8: H.i64_of_hi_lo(0, 127)
    case 16: H.i64_of_hi_lo(0, 32767)
    case 32: H.i64_of_hi_lo(0, 2147483647)
    case _: H.i64_of_hi_lo(2147483647, 4294967295)

def md_range.umag(top: Bool, bits: U32) -> H.I64:
  match top:
    case True{}: H.i64_of_hi_lo(0, 0)
    case False{}: md_i64_max_u(bits)

def md_range.smag(top: Bool, bits: U32) -> H.I64:
  match top:
    case True{}: md_i64_min_s(bits)
    case False{}: md_i64_max_s(bits)

def md_range.sgn(neg: Bool, top: Bool, bits: U32) -> H.I64:
  match neg:
    case True{}: md_range.smag(top, bits)
    case False{}: md_range.umag(top, bits)

def md_range.cls(sgn: Maybe<&1, Bool>, top: Bool, bits: U32) -> Maybe<&1, H.I64>:
  match sgn:
    case Some{neg}: Some{md_range.sgn(neg, top, bits)}
    case None{}: None{}

def md_dt_min(d: S.Dt) -> Maybe<&1, H.I64>:
  match d:
    case S.Dt{pri, bits, cls, nm}: md_range.cls(S.Cls.sgn(cls), True{}, bits)

def md_dt_max(d: S.Dt) -> Maybe<&1, H.I64>:
  match d:
    case S.Dt{pri, bits, cls, nm}: md_range.cls(S.Cls.sgn(cls), False{}, bits)

def commit_int.i32fit(lo: H.I64, hi: H.I64) -> Bool:
  Bool.and(H.i64_le(md_i64_min_s(32), lo), H.i64_le(hi, md_i64_max_s(32)))

def commit_int.i32(fit: Bool) -> Maybe<&1, S.Dt>:
  match fit:
    case True{}: Some{S.int32()}
    case False{}: Some{S.int64()}

def commit_int.hit(ok: Bool, di: S.Dt, fit: Bool) -> Maybe<&1, S.Dt>:
  match ok:
    case True{}: Some{di}
    case False{}: commit_int.i32(fit)

def commit_int.pick(m: Maybe<&1, Bool>, di: S.Dt, fit: Bool) -> Maybe<&1, S.Dt>:
  match m:
    case Some{ok}: commit_int.hit(ok, di, fit)
    case None{}: commit_int.hit(False{}, di, fit)

def commit_int.bounds(mn: Maybe<&1, H.I64>, mx: Maybe<&1, H.I64>, lo: H.I64,
  hi: H.I64) -> Maybe<&1, Bool>:
  match mn:
    case Some{a}:
      match mx:
        case Some{b}: Some{Bool.and(H.i64_le(a, lo), H.i64_le(hi, b))}
        case None{}: None{}
    case None{}: None{}

# commit_int -- tinygrad/dtype.py:171-174, hoisted. `next((dt for dt in ladder if dt.min <= lo
def commit_int(+lo: H.I64, +hi: H.I64, +di: S.Dt) -> Maybe<&1, S.Dt>:
  commit_int.pick(commit_int.bounds(md_dt_min(di), md_dt_max(di), lo, hi), di,
    commit_int.i32fit(lo, hi))

# strong_dtype -- tinygrad/dtype.py:169-170, hoisted. `{weakint: default_int, weakfloat:
def strong_dtype.cls(cls: S.Cls, di: S.Dt, df: S.Dt, d: S.Dt) -> S.Dt:
  match cls:
    case S.CWeakInt{}: di
    case S.CWeakFloat{}: df
    case _: d

def strong_dtype(+d: S.Dt, di: S.Dt, df: S.Dt) -> S.Dt:
  strong_dtype.cls(S.Dt.cls(d), di, df, d)

# THE TABLE IS IN `.agents/slop/tables/mixin-dtype-290.md` -- commit_dtype -- tinygrad/dtype.py:16-17.
def commit_dtype.weak(m: Maybe<&1, H.I64>, m2: Maybe<&1, H.I64>, di: S.Dt) -> Maybe<&1, S.Dt>:
  commit_int(
    Maybe.default(&1, H.I64, m, md_i64_min_s(64)),
    Maybe.default(&1, H.I64, m2, md_i64_max_s(64)),
    di)

def commit_dtype.of(weakint: Bool, +dt: S.Dt, m: Maybe<&1, H.I64>, m2: Maybe<&1, H.I64>, di: S.Dt) -> Maybe<&1, S.Dt>:
  match weakint:
    case True{}: commit_dtype.weak(m, m2, di)
    case False{}: Some{strong_dtype(dt, di, S.single())}

def commit_dtype(+dt: S.Dt, m: Maybe<&1, H.I64>, m2: Maybe<&1, H.I64>, di: S.Dt) -> Maybe<&1, S.Dt>:
  commit_dtype.of(md_weakint(dt), dt, m, m2, di)

# cast -- tinygrad/dtype.py:36.

def cast_at.of(same: Bool, +fx: F.Folded, +self: U32, +dt: S.Dt) -> O.Found:
  match same:
    case True{}: O.Found{md_ar(fx), self}
    case False{}: O.UOp.new(md_ar(fx), O.OpsCAST{}, [self], O.ADt{dt}, O.TNone{})

def cast_at(+fx: F.Folded, +self: U32, +dt: S.Dt) -> O.Found:
  cast_at.of(md_dt_eq(md_dt(fx, self), dt), fx, self, dt)

# bitcast -- tinygrad/dtype.py:51-53.

def bitcast_at.blocked(src: S.Dt, dt: S.Dt) -> Bool:
  Bool.or(md_weak(src), md_weak(dt))

def bitcast_at.of(blocked: Bool, same: Bool, +fx: F.Folded, +self: U32, +dt: S.Dt) -> Maybe<&2, O.Found>:
  match blocked:
    case True{}: None{}
    case False{}:
      match same:
        case True{}: Some{O.Found{md_ar(fx), self}}
        case False{}: Some{O.UOp.new(md_ar(fx), O.OpsBITCAST{}, [self], O.ADt{dt}, O.TNone{})}

def bitcast_at(+fx: F.Folded, +self: U32, +dt: S.Dt) -> Maybe<&2, O.Found>:
  bitcast_at.of(bitcast_at.blocked(md_dt(fx, self), dt), md_dt_eq(md_dt(fx, self), dt), fx, self, dt)

# THE EIGHT NAMED CASTS -- tinygrad/dtype.py:79-142. Python spells each as `return self.cast(dtypes.X)`

def cast_float(+fx: F.Folded, +self: U32) -> O.Found: cast_at(fx, self, S.single())
def cast_half(+fx: F.Folded, +self: U32) -> O.Found: cast_at(fx, self, S.half())
def cast_int(+fx: F.Folded, +self: U32) -> O.Found: cast_at(fx, self, S.int32())
def cast_bool(+fx: F.Folded, +self: U32) -> O.Found: cast_at(fx, self, S.boolean())
def cast_bfloat16(+fx: F.Folded, +self: U32) -> O.Found: cast_at(fx, self, S.bfloat16())
def cast_double(+fx: F.Folded, +self: U32) -> O.Found: cast_at(fx, self, S.double())
def cast_long(+fx: F.Folded, +self: U32) -> O.Found: cast_at(fx, self, S.int64())
def cast_short(+fx: F.Folded, +self: U32) -> O.Found: cast_at(fx, self, S.int16())


type Fix is Data:
  Fix{fx: F.Folded, wi: U32, ch: U32, wf: U32, i32: U32, ub: U32}

def fx_wi(ar: O.Arena) -> O.Found: O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(3)}}, O.TNone{})

def fx_wi2(ar: O.Arena, +a: O.Found) -> O.Found: O.UOp.new(O.Found.ar(a), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(5)}}, O.TNone{})

def f_i32(f: Fix) -> U32:
  match f:
    case Fix{fx, wi, ch, wf, i32, ub}: i32

def dtnm_b(m: Maybe<&1, S.Dt>) -> S.Dt:
  match m:
    case Some{d}: d
    case None{}: S.void()
