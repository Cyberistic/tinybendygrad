
import Base
import ./LAWS/spec.bend as S
import ./helpers.bend as H
import ./base.bend as F


def dtypes.void() -> S.Dt: S.void()
def dtypes.weakint() -> S.Dt: S.weakint()
def dtypes.bool() -> S.Dt: S.boolean()
def dtypes.i8() -> S.Dt: S.int8()
def dtypes.u8() -> S.Dt: S.uint8()
def dtypes.i16() -> S.Dt: S.int16()
def dtypes.u16() -> S.Dt: S.uint16()
def dtypes.i32() -> S.Dt: S.int32()
def dtypes.u32() -> S.Dt: S.uint32()
def dtypes.i64() -> S.Dt: S.int64()
def dtypes.u64() -> S.Dt: S.uint64()
def dtypes.weakfloat() -> S.Dt: S.weakfloat()
def dtypes.fp8e4m3() -> S.Dt: S.fp8e4m3()
def dtypes.fp8e4m3fnuz() -> S.Dt: S.fp8e4m3fnuz()
def dtypes.fp8e5m2() -> S.Dt: S.fp8e5m2()
def dtypes.fp8e5m2fnuz() -> S.Dt: S.fp8e5m2fnuz()
def dtypes.f16() -> S.Dt: S.half()
def dtypes.bf16() -> S.Dt: S.bfloat16()
def dtypes.f32() -> S.Dt: S.single()
def dtypes.f64() -> S.Dt: S.double()

# the fp8 group, as dtype.py's `dtypes.fp8s`
def dtypes.fp8s() -> List<&2, S.Dt>:
  [S.fp8e4m3(), S.fp8e5m2(), S.fp8e4m3fnuz(), S.fp8e5m2fnuz()]

def dtypes.floats() -> List<&2, S.Dt>:
  List.append(&2, S.Dt, dtypes.fp8s(), [S.half(), S.bfloat16(), S.single(), S.double()])

def dtypes.uints() -> List<&2, S.Dt>:
  [S.uint8(), S.uint16(), S.uint32(), S.uint64()]

def dtypes.sints() -> List<&2, S.Dt>:
  [S.int8(), S.int16(), S.int32(), S.int64()]

def dtypes.ints() -> List<&2, S.Dt>:
  List.append(&2, S.Dt, dtypes.uints(), dtypes.sints())

# dtype.py's `dtypes.all`: every dtype a value can have.
def dtypes.all() -> List<&2, S.Dt>:
  List.append(&2, S.Dt, List.append(&2, S.Dt, dtypes.floats(), dtypes.ints()),
    [S.boolean()])


def promo_mask.void(nm: String) -> U32:
  match nm:
    case "void": 0
    case _: 0

def promo_mask(nm: String) -> U32:
  match nm:
    case "bool": 524287
    case "weakint": 524286
    case "i8": 523604
    case "u8": 524280
    case "i16": 523600
    case "u16": 524256
    case "i32": 523584
    case "u32": 524160
    case "i64": 523520
    case "u64": 523776
    case "weakfloat": 523264
    case "fp8e4m3": 493568
    case "fp8e4m3fnuz": 495616
    case "fp8e5m2": 499712
    case "fp8e5m2fnuz": 507904
    case "f16": 425984
    case "bf16": 458752
    case "f32": 393216
    case "f64": 262144
    case _: 0

def dt_name(d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}: nm

# the rank -> dtype half of the same order
def dt_by_rank(r: Nat) -> S.Dt:
  match r:
    case 0n: S.boolean()
    case 1n: S.weakint()
    case 2n: S.int8()
    case 3n: S.uint8()
    case 4n: S.int16()
    case 5n: S.uint16()
    case 6n: S.int32()
    case 7n: S.uint32()
    case 8n: S.int64()
    case 9n: S.uint64()
    case 10n: S.weakfloat()
    case 11n: S.fp8e4m3()
    case 12n: S.fp8e4m3fnuz()
    case 13n: S.fp8e5m2()
    case 14n: S.fp8e5m2fnuz()
    case 15n: S.half()
    case 16n: S.bfloat16()
    case 17n: S.single()
    case _: S.double()

def lowest(+m: U32) -> Nat:
  U32.log2(U32.and(m, U32.sub(0, m)))

def least_upper.pick(ok: Bool, m: U32) -> Maybe<&1, S.Dt>:
  match ok:
    case True{}: None{}
    case False{}: Some{dt_by_rank(lowest(m))}

def least_upper(+ma: U32, mb: U32) -> Maybe<&1, S.Dt>:
  least_upper.pick(U32.is_zero(ma), U32.and(ma, mb))

def least_upper.picked(m: Maybe<&1, S.Dt>) -> S.Dt:
  match m:
    case Some{d}: d
    case None{}: S.void()

def least_upper.of(a: S.Dt, b: S.Dt) -> S.Dt:
  least_upper.picked(least_upper(promo_mask(dt_name(a)), promo_mask(dt_name(b))))

def least_upper_mask(a: S.Dt, b: S.Dt) -> Maybe<&1, S.Dt>:
  least_upper(promo_mask(dt_name(a)), promo_mask(dt_name(b)))

def least_upper_dtypes.go(ds: List<&2, S.Dt>, a: S.Dt) -> S.Dt:
  match ds:
    case Nil{}: a
    case h <> t: least_upper_dtypes.go(t, least_upper.of(a, h))

def least_upper_dtypes.head(ds: List<&2, S.Dt>) -> S.Dt:
  match ds:
    case Nil{}: S.void()
    case h <> t: least_upper_dtypes.go(t, h)

def least_upper_dtypes(ds: List<&2, S.Dt>) -> S.Dt:
  least_upper_dtypes.head(ds)

def least_upper_float.cls(cls: S.Cls, dt: S.Dt, dflt: S.Dt) -> Maybe<&1, S.Dt>:
  match cls:
    case S.CWeakInt{}: Some{S.weakfloat()}
    case S.CFloat{}: Some{dt}
    case _: least_upper_mask(dt, dflt)

def least_upper_float(+dt: S.Dt, dflt: S.Dt) -> Maybe<&1, S.Dt>:
  least_upper_float.cls(S.Dt.cls(dt), dt, dflt)

# strong_dtype / weak_dtype

def strong_dtype.cls(cls: S.Cls, di: S.Dt, df: S.Dt, d: S.Dt) -> S.Dt:
  match cls:
    case S.CWeakInt{}: di
    case S.CWeakFloat{}: df
    case _: d

def strong_dtype(+d: S.Dt, di: S.Dt, df: S.Dt) -> S.Dt:
  strong_dtype.cls(S.Dt.cls(d), di, df, d)

def weak_dtype.cls(cls: S.Cls, dt: S.Dt) -> S.Dt:
  match cls:
    case S.CWeakFloat{}: S.weakfloat()
    case S.CWeakInt{}: S.weakint()
    case _: dt

def weak_dtype(+d: S.Dt) -> S.Dt:
  weak_dtype.cls(S.Dt.cls(d), d)


def can_lossless_cast.row(nm: String) -> U32:
  match nm:
    case "bool": 524287
    case "i8": 426326
    case "u8": 427002
    case "i16": 393554
    case "u16": 394210
    case "i32": 262466
    case "u32": 263042
    case "i64": 258
    case "u64": 514
    case "fp8e4m3": 428032
    case "fp8e4m3fnuz": 430080
    case "fp8e5m2": 434176
    case "fp8e5m2fnuz": 442368
    case "f16": 425984
    case "bf16": 458752
    case "f32": 393216
    case "f64": 262144
    case "weakint": 2
    case "weakfloat": 1024
    case _: 0

def rank_of(nm: String) -> Nat:
  match nm:
    case "bool": 0n
    case "weakint": 1n
    case "i8": 2n
    case "u8": 3n
    case "i16": 4n
    case "u16": 5n
    case "i32": 6n
    case "u32": 7n
    case "i64": 8n
    case "u64": 9n
    case "weakfloat": 10n
    case "fp8e4m3": 11n
    case "fp8e4m3fnuz": 12n
    case "fp8e5m2": 13n
    case "fp8e5m2fnuz": 14n
    case "f16": 15n
    case "bf16": 16n
    case "f32": 17n
    case _: 18n

def can_lossless_cast.hit(row: U32, +bit: U32) -> Bool:
  U32.is_eq(U32.and(row, bit), bit)

def can_lossless_cast.pair(row: U32, r: Nat) -> Bool:
  can_lossless_cast.hit(row, U32.shln(1, r))

def can_lossless_cast(d0: S.Dt, d1: S.Dt) -> Bool:
  can_lossless_cast.pair(can_lossless_cast.row(dt_name(d0)), rank_of(dt_name(d1)))


def sum_acc_dtype.cls(cls: S.Cls, dt: S.Dt, sum: S.Dt) -> S.Dt:
  match cls:
    case S.CUint{}: least_upper.of(dt, S.uint32())
    case S.CSint{}: least_upper.of(dt, S.int32())
    case S.CWeakInt{}: least_upper.of(dt, S.int32())
    case S.CBool{}: least_upper.of(dt, S.int32())
    case _: least_upper.of(dt, sum)

def sum_acc_dtype(+dt: S.Dt, sum: S.Dt) -> S.Dt:
  sum_acc_dtype.cls(S.Dt.cls(dt), dt, sum)

type Finfo is Data:
  Finfo{e: U32, m: U32}

def finfo.of(nm: String) -> Maybe<&1, Finfo>:
  match nm:
    case "f16": Some{Finfo{5, 10}}
    case "bf16": Some{Finfo{8, 7}}
    case "f32": Some{Finfo{8, 23}}
    case "f64": Some{Finfo{11, 52}}
    case "fp8e4m3": Some{Finfo{4, 3}}
    case "fp8e5m2": Some{Finfo{5, 2}}
    case "fp8e4m3fnuz": Some{Finfo{4, 3}}
    case "fp8e5m2fnuz": Some{Finfo{5, 2}}
    case _: None{}

def finfo.cls(cls: S.Cls, nm: String) -> Maybe<&1, Finfo>:
  match cls:
    case S.CWeakFloat{}: None{}
    case _: finfo.of(nm)

def finfo(+d: S.Dt) -> Maybe<&1, Finfo>:
  finfo.cls(S.Dt.cls(d), dt_name(d))


def i64_max_u(bits: U32) -> H.I64:
  match bits:
    case 8: H.i64_of_hi_lo(0, 255)
    case 16: H.i64_of_hi_lo(0, 65535)
    case 32: H.i64_of_hi_lo(0, 4294967295)
    case _: H.i64_of_hi_lo(2147483647, 4294967295)

def i64_min_s(bits: U32) -> H.I64:
  match bits:
    case 8: H.i64_of_hi_lo(4294967295, 4294967168)
    case 16: H.i64_of_hi_lo(4294967295, 4294934528)
    case 32: H.i64_of_hi_lo(4294967295, 2147483648)
    case _: H.i64_of_hi_lo(2147483648, 0)

def i64_max_s(bits: U32) -> H.I64:
  match bits:
    case 8: H.i64_of_hi_lo(0, 127)
    case 16: H.i64_of_hi_lo(0, 32767)
    case 32: H.i64_of_hi_lo(0, 2147483647)
    case _: H.i64_of_hi_lo(2147483647, 4294967295)

def dt_range.umag(top: Bool, bits: U32) -> H.I64:
  match top:
    case True{}: H.i64_of_hi_lo(0, 0)
    case False{}: i64_max_u(bits)

def dt_range.smag(top: Bool, bits: U32) -> H.I64:
  match top:
    case True{}: i64_min_s(bits)
    case False{}: i64_max_s(bits)

def dt_range.sgn(neg: Bool, top: Bool, bits: U32) -> H.I64:
  match neg:
    case True{}: dt_range.smag(top, bits)
    case False{}: dt_range.umag(top, bits)

def dt_range.cls(sgn: Maybe<&1, Bool>, top: Bool, bits: U32) -> Maybe<&1, H.I64>:
  match sgn:
    case None{}: None{}
    case Some{neg}: Some{dt_range.sgn(neg, top, bits)}

def dt_min(d: S.Dt) -> Maybe<&1, H.I64>:
  match d:
    case S.Dt{pri, bits, cls, nm}: dt_range.cls(S.Cls.sgn(cls), True{}, bits)

def dt_max(d: S.Dt) -> Maybe<&1, H.I64>:
  match d:
    case S.Dt{pri, bits, cls, nm}: dt_range.cls(S.Cls.sgn(cls), False{}, bits)


def fmax.of(nm: String) -> Maybe<&1, F32>:
  match nm:
    case "fp8e4m3": Some{448.0}
    case "fp8e4m3fnuz": Some{240.0}
    case "fp8e5m2fnuz": Some{57344.0}
    case _: None{}

def fmax.cls(cls: S.Cls, nm: String) -> Maybe<&1, F32>:
  match cls:
    case S.CFloat{}: fmax.of(nm)
    case _: None{}

def fmax(+d: S.Dt) -> Maybe<&1, F32>:
  fmax.cls(S.Dt.cls(d), dt_name(d))


def to_dtype_of(nm: String) -> Maybe<&1, S.Dt>:
  match nm:
    case "void": Some{S.void()}
    case "weakint": Some{S.weakint()}
    case "weakfloat": Some{S.weakfloat()}
    case "bool": Some{S.boolean()}
    case "i8": Some{S.int8()}
    case "u8": Some{S.uint8()}
    case "i16": Some{S.int16()}
    case "u16": Some{S.uint16()}
    case "i32": Some{S.int32()}
    case "u32": Some{S.uint32()}
    case "i64": Some{S.int64()}
    case "u64": Some{S.uint64()}
    case "f16": Some{S.half()}
    case "bf16": Some{S.bfloat16()}
    case "f32": Some{S.single()}
    case "f64": Some{S.double()}
    case "fp8e4m3": Some{S.fp8e4m3()}
    case "fp8e4m3fnuz": Some{S.fp8e4m3fnuz()}
    case "fp8e5m2": Some{S.fp8e5m2()}
    case "fp8e5m2fnuz": Some{S.fp8e5m2fnuz()}
    # the block upstream labels `# legacy dtype aliases`
    case "float16": Some{S.half()}
    case "half": Some{S.half()}
    case "bfloat16": Some{S.bfloat16()}
    case "float32": Some{S.single()}
    case "float": Some{S.single()}
    case "float64": Some{S.double()}
    case "double": Some{S.double()}
    case "int8": Some{S.int8()}
    case "char": Some{S.int8()}
    case "uint8": Some{S.uint8()}
    case "uchar": Some{S.uint8()}
    case "int16": Some{S.int16()}
    case "short": Some{S.int16()}
    case "uint16": Some{S.uint16()}
    case "ushort": Some{S.uint16()}
    case "int32": Some{S.int32()}
    case "int": Some{S.int32()}
    case "uint32": Some{S.uint32()}
    case "uint": Some{S.uint32()}
    case "int64": Some{S.int64()}
    case "long": Some{S.int64()}
    case "uint64": Some{S.uint64()}
    case "ulong": Some{S.uint64()}
    case _: None{}

def to_dtype(nm: String) -> Maybe<&1, S.Dt>:
  to_dtype_of(nm)

def i64_min_s32() -> H.I64: H.i64_of_hi_lo(4294967295, 2147483648)
def i64_max_s31() -> H.I64: H.i64_of_hi_lo(0, 2147483647)

def commit_int.i32fit(lo: H.I64, hi: H.I64) -> Bool:
  Bool.and(H.i64_le(i64_min_s32(), lo), H.i64_le(hi, i64_max_s31()))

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

def commit_int(+lo: H.I64, +hi: H.I64, +di: S.Dt) -> Maybe<&1, S.Dt>:
  commit_int.pick(commit_int.bounds(dt_min(di), dt_max(di), lo, hi), di,
    commit_int.i32fit(lo, hi))

# +infinity where dtype.py:230 answers x unchanged. MEASURED by this file's gate
def bf16.round(+bits: U32) -> U32:
  U32.and(U32.add(U32.add(bits, 32767), U32.and(U32.shrn(bits, 16n), 1)),
          4294901760)

def Dt.bf16(+bits: U32) -> F32:
  F.F32.from_bits(Bool.pick(U32, U32.is_eq(U32.and(bits, 2139095040),
                                           2139095040), bits,
                             bf16.round(bits)))

def fp16_encode.round(+half: U32, +rem: U32, +halfway: U32) -> U32:
  Bool.pick(U32, Bool.or(U32.is_gt(rem, halfway),
                         Bool.and(U32.is_eq(rem, halfway),
                                  U32.is_ne(U32.and(half, 1), 0))),
            U32.add(half, 1), half)

def fp16_encode.sub(+s: U32, +e: U32, +m: U32) -> U32:
  +big = U32.or(m, 8388608)
  +sh = U32.to_nat(U32.sub(126, e))
  U32.or(s, fp16_encode.round(U32.shrn(big, sh),
                              U32.and(big, U32.sub(U32.shln(1, sh), 1)),
                              U32.shrn(U32.shln(1, sh), 1n)))

def fp16_encode.norm(+s: U32, +e: U32, +m: U32) -> U32:
  U32.or(s, fp16_encode.round(U32.add(U32.shln(U32.sub(e, 112), 10n),
                                      U32.shrn(m, 13n)), U32.and(m, 8191),
                              4096))

def fp16_encode.arm(sub: Bool, +s: U32, +e: U32, +m: U32) -> U32:
  match sub:
    case True{}: fp16_encode.sub(s, e, m)
    case False{}: fp16_encode.norm(s, e, m)

def fp16_encode.small(sub: Bool, +s: U32, +e: U32, +m: U32) -> U32:
  match sub:
    case True{}: s
    case False{}: fp16_encode.arm(U32.is_le(e, 112), s, e, m)

def fp16_encode.ovf(ovf: Bool, +s: U32, +e: U32, +m: U32) -> U32:
  match ovf:
    case True{}: U32.or(s, 31744)
    case False{}: fp16_encode.small(U32.is_le(e, 101), s, e, m)

def fp16_encode.of(inf_nan: Bool, +s: U32, +e: U32, +m: U32) -> U32:
  match inf_nan:
    case True{}: U32.or(s, Bool.pick(U32, U32.is_ne(m, 0),
                                     U32.or(31744, 512),
                                     31744))
    case False{}: fp16_encode.ovf(U32.is_ge(e, 143), s, e, m)

def fp16_encode(+s: U32, +e: U32, +m: U32) -> U32:
  fp16_encode.of(U32.is_ge(e, 255), s, e, m)

def fp16_f32.norm(s: U32, +m: U32) -> U32:
  U32.or(U32.shln(s, 31n),
         U32.or(U32.shln(U32.add(U32.from_nat(U32.log2(m)), 103), 23n),
                U32.and(U32.shln(m, U32.to_nat(U32.sub(23,
                  U32.from_nat(U32.log2(m))))), 8388607)))

def fp16_f32.sub(z: Bool, s: U32, m: U32) -> U32:
  match z:
    case True{}: U32.shln(s, 31n)
    case False{}: fp16_f32.norm(s, m)

def fp16_f32.e(sub: Bool, s: U32, e: U32, +m: U32) -> U32:
  match sub:
    case True{}: fp16_f32.sub(U32.is_eq(m, 0), s, m)
    case False{}: U32.or(U32.shln(s, 31n),
                         U32.or(U32.shln(U32.add(e, 112), 23n),
                                U32.shln(m, 13n)))

def fp16_f32.go(inf_nan: Bool, s: U32, +e: U32, +m: U32) -> U32:
  match inf_nan:
    case True{}: U32.or(U32.shln(s, 31n),
                        Bool.pick(U32, U32.is_ne(m, 0),
                                  U32.or(2139095040, 4194304),
                                  2139095040))
    case False{}: fp16_f32.e(U32.is_eq(e, 0), s, e, m)

def fp16_f32(+h: U32) -> U32:
  fp16_f32.go(U32.is_eq(U32.and(U32.shrn(h, 10n), 31), 31),
              U32.and(U32.shrn(h, 15n), 1), U32.and(U32.shrn(h, 10n), 31),
              U32.and(h, 1023))

def Dt.fp16(+x: F32) -> F32:
  F.F32.from_bits(fp16_f32(fp16_encode(U32.and(U32.shrn(F32.bits(x), 16n), 32768),
                                   U32.and(U32.shrn(F32.bits(x), 23n), 255),
                                   U32.and(F32.bits(x), 8388607))))

def fp8_pick(kind: U32, k0: U32, k1: U32, k2: U32, k3: U32) -> U32:
  match kind:
    case 0: k0
    case 1: k1
    case 2: k2
    case _: k3

def fp8_bias(kind: U32) -> U32:
  fp8_pick(kind, 7, 15, 8, 16)

def fp8_sig(kind: U32) -> U32:
  fp8_pick(kind, 4, 3, 4, 3)

def fp8_exp_max(kind: U32) -> U32:
  U32.sub(U32.shln(1, U32.to_nat(U32.sub(8, fp8_sig(kind)))), 1)

def fp8_mant_max(kind: U32) -> U32:
  U32.sub(U32.shln(1, U32.to_nat(U32.sub(fp8_sig(kind), 1))), 1)

def fp8_is_fnuz(kind: U32) -> Bool:
  U32.is_ge(kind, 2)

def fp8_decode.sub_pat(sgn: U32, +mant: U32, bias: U32, sig: U32) -> U32:
  +k = U32.from_nat(U32.log2(mant))
  U32.or(U32.shln(sgn, 31n),
         U32.or(U32.shln(U32.add(U32.sub(U32.sub(129, bias), sig), k), 23n),
                U32.and(U32.shln(mant, U32.to_nat(U32.sub(23, k))), 8388607)))

def fp8_decode.norm_pat(sgn: U32, exp: U32, +mant: U32, bias: U32, sig: U32) -> U32:
  U32.or(U32.shln(sgn, 31n),
         U32.or(U32.shln(U32.add(U32.sub(U32.add(exp, 127), bias), 0), 23n),
                U32.shln(mant, U32.to_nat(U32.sub(24, sig)))))

def fp8_decode.value(sub: Bool, +sgn: U32, +exp: U32, +mant: U32, +bias: U32,
                     +sig: U32) -> U32:
  match sub:
    case True{}: fp8_decode.sub_pat(sgn, mant, bias, sig)
    case False{}: fp8_decode.norm_pat(sgn, exp, mant, bias, sig)

# dtype.py:272-277 is ONE guard and THREE answers inside it, and the third is a
def fp8_decode.inf_nan(e5m2: Bool, nan: Bool, inf_: Bool, +sgn: U32) -> U32:
  Bool.pick(U32, nan, Bool.pick(U32, Bool.and(e5m2, U32.is_eq(sgn, 1)),
                                4290772992, 2143289344),
            Bool.pick(U32, inf_, Bool.pick(U32, U32.is_eq(sgn, 1), 4286578688,
                                           2139095040), 0))

def fp8_decode.sat5(any_: Bool, e5m2: Bool, nan: Bool, inf_: Bool, +sgn: U32,
                    +exp: U32, +mant: U32, bias: U32, sig: U32) -> U32:
  match any_:
    case True{}: fp8_decode.inf_nan(e5m2, nan, inf_, sgn)
    case False{}: fp8_decode.value(U32.is_eq(exp, 0), sgn, exp, mant, bias, sig)

def fp8_decode.sat4(+e5m2: Bool, +nan: Bool, +inf_: Bool, +sgn: U32, +exp: U32,
                    +mant: U32, bias: U32, sig: U32) -> U32:
  fp8_decode.sat5(Bool.or(nan, inf_), e5m2, nan, inf_, sgn, exp, mant, bias, sig)

def fp8_decode.sat3(+e5m2: Bool, +mant_nz: Bool, +mant_all: Bool, +sgn: U32,
                    +exp: U32, +mant: U32, bias: U32, sig: U32) -> U32:
  fp8_decode.sat4(e5m2, Bool.pick(Bool, e5m2, mant_nz, mant_all),
                  Bool.and(e5m2, Bool.not(mant_nz)), sgn, exp, mant, bias, sig)

def fp8_decode.sat2(sat: Bool, +e5m2: Bool, +mant_nz: Bool, +mant_all: Bool,
                    +sgn: U32, +exp: U32, +mant: U32, bias: U32,
                    sig: U32) -> U32:
  match sat:
    case True{}: fp8_decode.sat3(e5m2, mant_nz, mant_all, sgn, exp, mant, bias,
                                 sig)
    case False{}: fp8_decode.value(U32.is_eq(exp, 0), sgn, exp, mant, bias, sig)

def fp8_decode.sat(e5m2: Bool, sat: Bool, +sgn: U32, +exp: U32, +mant: U32,
                   bias: U32, sig: U32, mant_max: U32) -> U32:
  fp8_decode.sat2(sat, e5m2, U32.is_ne(mant, 0), U32.is_eq(mant, mant_max), sgn,
                  exp, mant, bias, sig)

# The three fields dtype.py:274 reads off x, then the saturating arm -- whose
def fp8_decode.exp_max(+fnuz: Bool, +x: U32, +kind: U32) -> U32:
  +sig = fp8_sig(kind)
  +exp = U32.and(U32.shrn(x, U32.to_nat(U32.sub(sig, 1))), fp8_exp_max(kind))
  fp8_decode.sat(U32.is_eq(kind, 1),
                 Bool.and(Bool.not(fnuz), U32.is_eq(exp, fp8_exp_max(kind))),
                 U32.shrn(U32.and(x, 128), 7n), exp,
                 U32.and(x, fp8_mant_max(kind)), fp8_bias(kind), sig,
                 fp8_mant_max(kind))

def fp8_decode.zero(z: Bool, +neg_zero: U32, +x: U32, +kind: U32) -> U32:
  match z:
    case True{}: U32.shln(neg_zero, 24n)
    case False{}: fp8_decode.exp_max(fp8_is_fnuz(kind), x, kind)

def fp8_decode.finite(+neg_zero: U32, +x: U32, +kind: U32) -> U32:
  fp8_decode.zero(U32.is_eq(U32.and(x, 127), 0), neg_zero, x, kind)

def fp8_decode.nz(nan: Bool, neg_zero: U32, +x: U32, +kind: U32) -> U32:
  match nan:
    case True{}: 2143289344
    case False{}: fp8_decode.finite(neg_zero, x, kind)

def fp8_decode.pre(fnuz: Bool, neg_zero: U32, +x: U32, +kind: U32) -> U32:
  fp8_decode.nz(Bool.and(fnuz, U32.is_eq(x, 128)), neg_zero, x, kind)

def fp8_decode(+x: U32, +kind: U32) -> U32:
  fp8_decode.pre(fp8_is_fnuz(kind), U32.and(x, 128), x, kind)

def Dt.fp8_to(bits: U32, +kind: U32) -> F32:
  F.F32.from_bits(fp8_decode(U32.and(bits, 255), kind))


type Fp8 is Data:
  Fp8{bias: U32, sig: U32, mant: U32, denorm: U32, ovf: U32, max_norm: U32, min_norm: U32}

# dtype.py's `_fp8_cfg` (dtype.py:236-241), four rows, in decimal.
def fp8_cfg(kind: U32) -> Fp8:
  match kind:
    case 0: Fp8{7, 4, 7, 981467136, 1139277824, 126, 1015021568}
    case 1: Fp8{15, 3, 3, 922746880, 1198522367, 123, 947912704}
    case 2: Fp8{8, 4, 7, 973078528, 1131937791, 127, 1006632960}
    case _: Fp8{16, 3, 3, 914358272, 1198522367, 127, 939524096}

def Fp8.at(+cfg: Fp8, i: U32) -> U32:
  match cfg:
    case Fp8{bias, sig, mant, denorm, ovf, max_norm, min_norm}:
      match i:
        case 0: bias        # the exponent bias
        case 1: sig         # the fp8 significand width, 4 or 3
        case 2: mant        # the significand mask, 7 or 3
        case 3: denorm      # at or below this the answer is zero
        case 4: ovf         # above this the answer is max_norm; see fp8_cfg
        case 5: max_norm
        case _: min_norm    # at or above this the value is a normal

def fp8_enc.shl(a: U32, n: U32) -> U32: U32.shln(a, U32.to_nat(n))
def fp8_enc.shr(a: U32, n: U32) -> U32: U32.shrn(a, U32.to_nat(n))

def fp8_enc.is_fnuz(kind: U32) -> Bool: U32.is_ge(kind, 2)

def fp8_enc.hu(+cfg: Fp8) -> U32: fp8_enc.shl(1, U32.sub(23, Fp8.at(cfg, 1)))

def fp8_enc.exp_field(xb: U32) -> U32: U32.and(fp8_enc.shr(xb, 23), 255)
def fp8_enc.absx(xb: U32) -> U32: U32.and(xb, 2147483647)
def fp8_enc.exp(+cfg: Fp8, xb: U32) -> U32: U32.add(U32.sub(fp8_enc.exp_field(xb), 127), Fp8.at(cfg, 0))
def fp8_enc.mant(+cfg: Fp8, xb: U32) -> U32: U32.and(fp8_enc.shr(xb, U32.sub(24, Fp8.at(cfg, 1))), Fp8.at(cfg, 2))

def fp8_enc.round(+rb: U32, +tie: U32, +res: U32) -> U32:
  Bool.pick(U32, U32.is_gt(rb, tie), U32.add(res, 1),
    Bool.pick(U32, U32.is_eq(rb, tie), U32.add(res, Bool.to_u32(U32.is_eq(U32.and(res, 1), 1))), res))

def fp8_enc.nonfinite(+kind: U32, +xb: U32, +sgn: U32) -> U32:
  Bool.pick(U32, fp8_enc.is_fnuz(kind), 128,
    Bool.pick(U32, U32.is_eq(kind, 0), Bool.pick(U32, U32.is_zero(sgn), 127, 255),
      U32.or(Bool.pick(U32, U32.is_zero(U32.and(xb, 8388607)), 124, 127), sgn)))

def fp8_enc.norm(+cfg: Fp8, +xb: U32, +exp: U32, +mant: U32) -> U32:
  +hu = fp8_enc.hu(cfg)
  fp8_enc.round(U32.and(xb, U32.sub(fp8_enc.shl(hu, 1), 1)), hu, U32.or(fp8_enc.shl(exp, U32.sub(Fp8.at(cfg, 1), 1)), mant))

def fp8_enc.sh(exp: U32) -> U32:
  match exp:
    case 4294967293: 4
    case 4294967294: 3
    case 4294967295: 2
    case _: 1

def fp8_enc.sub(+cfg: Fp8, +xb: U32, +exp: U32, +mant: U32) -> U32:
  +sh = fp8_enc.sh(exp)
  +half = fp8_enc.shl(fp8_enc.hu(cfg), sh)
  +res = fp8_enc.shr(U32.or(mant, fp8_enc.shl(1, U32.sub(Fp8.at(cfg, 1), 1))), sh)
  fp8_enc.round(U32.and(U32.or(xb, 8388608), U32.sub(fp8_enc.shl(half, 1), 1)), half, res)

def fp8_enc.res(+cfg: Fp8, +absx: U32, +exp: U32, +mant: U32) -> U32:
  Bool.pick(U32, U32.is_le(absx, Fp8.at(cfg, 3)), 0,
    Bool.pick(U32, U32.is_gt(absx, Fp8.at(cfg, 4)), Fp8.at(cfg, 5),
      Bool.pick(U32, U32.is_ge(absx, Fp8.at(cfg, 6)), fp8_enc.norm(cfg, absx, exp, mant),
        fp8_enc.sub(cfg, absx, exp, mant))))

def fp8_enc.put(+kind: U32, +res: U32, +sgn: U32) -> U32:
  # fnuz has no negative zero, so a zero result carries no sign (dtype.c:86)
  Bool.pick(U32, fp8_enc.is_fnuz(kind), Bool.pick(U32, U32.is_zero(res), 0, U32.or(res, sgn)), U32.or(res, sgn))

def fp8_enc(+cfg: Fp8, +kind: U32, +xb: U32) -> U32:
  +sgn = fp8_enc.shl(U32.and(fp8_enc.shr(xb, 31), 1), 7)
  +exp = fp8_enc.exp(cfg, xb)
  +res = fp8_enc.res(cfg, fp8_enc.absx(xb), exp, fp8_enc.mant(cfg, xb))
  Bool.pick(U32, U32.is_eq(fp8_enc.exp_field(xb), 255), fp8_enc.nonfinite(kind, xb, sgn),
    fp8_enc.put(kind, res, sgn))

def Dt.fp8_from(bits: U32, +kind: U32) -> U32:
  fp8_enc(fp8_cfg(kind), kind, bits)

def Dt.i64_trunc(x: H.I64) -> H.I64:
  x

def Dt.i64_floor_div(a: H.I64, b: H.I64) -> H.I64:
  H.i64_div(a, b)

def Dt.i64_floor_mod(a: H.I64, b: H.I64) -> H.I64:
  H.i64_mod(a, b)

def Dt.i64_cdiv(+a: H.I64, +b: H.I64) -> H.I64:
  H.cdiv_i64(a, b)

def Dt.i64_cmod(+a: H.I64, +b: H.I64) -> H.I64:
  H.cmod_i64(a, b)

# what makes this def TOTAL where the spelling in helpers.py:66-69 is not.
def Dt.i64_ceildiv.above(an: Bool, bn: Bool) -> Bool:
  Bool.not(Bool.xor(an, bn))

def Dt.i64_ceildiv.of(zero: Bool, +q: H.I64, +r: H.I64, up: Bool) -> H.I64:
  Bool.pick(H.I64, zero, H.i64_zero(),
    H.i64_add(q, H.i64_bit(Bool.to_u32(Bool.and(up, Bool.not(H.i64_is_zero(r)))))))

def Dt.i64_ceildiv(+a: H.I64, +b: H.I64) -> H.I64:
  Dt.i64_ceildiv.of(H.i64_is_zero(b), H.cdiv_i64(a, b), H.cmod_i64(a, b),
    Dt.i64_ceildiv.above(H.i64_is_neg(a), H.i64_is_neg(b)))

def fp8_kind(nm: String) -> U32:
  match nm:
    case "fp8e4m3": 0
    case "fp8e5m2": 1
    case "fp8e4m3fnuz": 2
    case _: 3

def float_to_bf16(x: F32) -> F32:
  Dt.bf16(F32.bits(x))

def float_to_fp16(x: F32) -> F32:
  Dt.fp16(x)

def float_to_fp8(x: F32, dtype: S.Dt) -> U32:
  Dt.fp8_from(F32.bits(x), fp8_kind(dt_name(dtype)))

def fp8_to_float(x: U32, dtype: S.Dt) -> F32:
  Dt.fp8_to(x, fp8_kind(dt_name(dtype)))

# `truncate` -- dtype.py:296. THE FLOAT ARM, and the reason a float CONST can hold a

def truncate_float.of(nm: String, f: F32) -> F32:
  match nm:
    case "f16": Dt.fp16(f)
    case "bf16": Dt.bf16(F32.bits(f))
    # (dtype.py:292). `Dt.fp8_to` DECODES AN fp8 PATTERN -- it is not the f32 pattern --
    case "fp8e4m3": fp8_to_float(float_to_fp8(f, S.fp8e4m3()), S.fp8e4m3())
    case "fp8e5m2": fp8_to_float(float_to_fp8(f, S.fp8e5m2()), S.fp8e5m2())
    case "fp8e4m3fnuz": fp8_to_float(float_to_fp8(f, S.fp8e4m3fnuz()), S.fp8e4m3fnuz())
    case "fp8e5m2fnuz": fp8_to_float(float_to_fp8(f, S.fp8e5m2fnuz()), S.fp8e5m2fnuz())
    case _: f

def truncate_float(dt: S.Dt, f: F32) -> F32:
  truncate_float.of(dt_name(dt), f)
