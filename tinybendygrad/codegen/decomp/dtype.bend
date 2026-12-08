
# A. `UOp.const(v, dt)` IS A PAIR. `ops.py:630` is `UOp(Ops.CONST, arg=dt.const(v),

import Base
import ./../../helpers.bend as H
import ./../../LAWS/spec.bend as S
import ./../../uop/ops.bend as O
import ./op.bend as P
import ./transcendental.bend as T

type W2 is Data:
  W2{ar: O.Arena, lo: U32, hi: U32}

def W2.ar(x: W2) -> O.Arena:
  match x:
    case W2{ar, lo, hi}: ar

def W2.lo(x: W2) -> U32:
  match x:
    case W2{ar, lo, hi}: lo

def W2.hi(x: W2) -> U32:
  match x:
    case W2{ar, lo, hi}: hi


def nth.go(ws: List<&2, U32>, n: Nat, k: U32) -> U32:
  match ws:
    case Nil{}: k
    case w <> t:
      match n:
        case 0n: w
        case 1n+p: nth.go(t, p, k)

def nth(ws: List<&2, U32>, n: Nat) -> U32:
  nth.go(ws, n, 0)

def ws2(+a: U32, +b: U32) -> List<&2, U32>: [a, b]

def ws4(+a: U32, +b: U32, +c: U32, +d: U32) -> List<&2, U32>: [a, b, c, d]

def ws5(+a: U32, +b: U32, +c: U32, +d: U32, +e: U32) -> List<&2, U32>: [a, b, c, d, e]


def dd_is_long(+dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, +bits, cls, nm}: U32.is_eq(bits, 64)

def dd_is_float(+dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, +bits, +cls, nm}: Bool.and(S.Cls.is_float(cls), U32.is_ne(bits, 800))

def dd_is_fp8(+dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, +bits, +cls, nm}: Bool.and(S.Cls.is_float(cls), U32.is_eq(bits, 8))


def dd_is_e4m3(+dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, bits, cls, nm}:
      Bool.and(U32.is_eq(T.tx_finfo_e(dt), 4), Bool.not(T.tx_is_fnuz(dt)))

def dd_is_i32(+dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, bits, cls, nm}: U32.is_eq(pri, 5)

def dd_is_f64(+dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, bits, cls, nm}: U32.is_eq(pri, 15)

def dd_is_uint(+dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, bits, cls, nm}: S.Cls.is_unsigned(cls)

def dd_is_bool(+dt: S.Dt) -> Bool:
  match dt:
    case S.Dt{pri, bits, cls, nm}: S.Cls.is_bool(cls)

# `l2i_dt` -- dtype.py:12, `{long: int, ulong: uint}`, and NOTHING ELSE. So

def l2i_dt.wide(wide: Bool, +cls: S.Cls) -> Maybe<&2, S.Dt>:
  match wide:
    case True{}:
      match cls:
        case S.CSint{}: Some{S.int32()}
        case S.CUint{}: Some{S.uint32()}
        case _: None{}
    case False{}: None{}

def l2i_dt(+dt: S.Dt) -> Maybe<&2, S.Dt>:
  match dt:
    case S.Dt{pri, +bits, +cls, nm}: l2i_dt.wide(U32.is_eq(bits, 64), cls)

# `f2f_dt` -- dtype.py:97, `{f: getattr(dtypes, f"uint{f.bitsize}") for f in

def f2f_dt.w(+bits: U32) -> Maybe<&2, S.Dt>:
  match bits:
    case 8: Some{S.uint8()}
    case 16: Some{S.uint16()}
    case 32: Some{S.uint32()}
    case 64: Some{S.uint64()}
    case _: None{}

def f2f_dt.of(ok: Bool, m: Maybe<&2, S.Dt>) -> Maybe<&2, S.Dt>:
  match ok:
    case True{}: m
    case False{}: None{}

def f2f_dt(+dt: S.Dt) -> Maybe<&2, S.Dt>:
  match dt:
    case S.Dt{pri, +bits, cls, nm}: f2f_dt.of(dd_is_float(dt), f2f_dt.w(bits))

# MEASURED, not read off `truncate`: `DType.const` (tinygrad/dtype.py:79-84) ends `... else

def dd_const.int(+ar: O.Arena, +v: H.I64, +dt: S.Dt) -> O.Found:
  +c = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{v}}, O.TNone{})
  O.UOp.new(O.Found.ar(c), O.OpsCAST{}, [O.Found.i(c)], O.ADt{dt}, O.TNone{})


def dd_wk(+ar: O.Arena, +v: H.I64) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{v}}, O.TNone{})

# `remint`'s RESULT -- `mixin/elementwise.py:29-31` promotes a weak CONST to
def dd_wf(+ar: O.Arena, +v: F32) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CFloat{v}}, O.TNone{})


def dd_cf(+ar: O.Arena, +v: F32, +dt: S.Dt) -> O.Found:
  +c = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CFloat{v}}, O.TNone{})
  O.UOp.new(O.Found.ar(c), O.OpsCAST{}, [O.Found.i(c)], O.ADt{dt}, O.TNone{})


def dd_clike(+ar: O.Arena, +v: H.I64, +dt: S.Dt) -> O.Found:
  dd_const.int(ar, v, dt)

# `x.bitcast(dt)` -- mixin/dtype.py:53, `return self if self.dtype == dt else
def dd_bcast(isu: Bool, +ar: O.Arena, +x: U32, +dt: S.Dt) -> O.Found:
  match isu:
    case True{}: O.Found{ar, x}
    case False{}: T.tx_bitcast(ar, x, dt)

# `a == b` IS NOT A `CMPEQ`: `elementwise.py:337` is `self.ne(x).logical_not()`

def dd_ne(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  T.tx_alu2(ar, O.OpsCMPNE{}, x, y)

def dd_eq1(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  +n = dd_ne(ar, x, y)
  T.tx_lnot(O.Found.ar(n), O.Found.i(n))

def dd_lt1(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  T.tx_alu2(ar, O.OpsCMPLT{}, x, y)

def dd_ge1(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  +l = dd_lt1(ar, x, y)
  T.tx_lnot(O.Found.ar(l), O.Found.i(l))

def dd_where(+ar: O.Arena, +c: U32, +x: U32, +y: U32) -> O.Found:
  T.tx_alu3(ar, O.OpsWHERE{}, c, x, y)

def dd_and(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  T.tx_alu2(ar, O.OpsAND{}, x, y)

def dd_or(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  T.tx_alu2(ar, O.OpsOR{}, x, y)

def dd_add(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  T.tx_alu2(ar, O.OpsADD{}, x, y)

def dd_mul(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  T.tx_alu2(ar, O.OpsMUL{}, x, y)

def dd_shl(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  T.tx_alu2(ar, O.OpsSHL{}, x, y)

def dd_shr(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  T.tx_alu2(ar, O.OpsSHR{}, x, y)

def dd_xor(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  T.tx_alu2(ar, O.OpsXOR{}, x, y)

# `(b0 & 31)` -- `op.bend`'s `dc_band`, which is the same shape.

def dd_band(+ar: O.Arena, +x: U32, +k: U32) -> O.Found:
  P.dc_band(ar, x, k)

# `x.cast(dt)` FOLDS to `x` when the dtypes already agree (`mixin/dtype.py:36`),

def dd_cast_fold(+ar: O.Arena, +x: U32, +dt: S.Dt, same: Bool) -> O.Found:
  match same:
    case True{}: O.Found{ar, x}
    case False{}: P.dc_cast(ar, x, dt)

def dd_cast_bool(+ar: O.Arena, +x: U32, isb: Bool) -> O.Found:
  match isb:
    case True{}: P.dc_cast(ar, x, S.single())
    case False{}: O.Found{ar, x}

# `31 - n`, which is `n.__rsub__(31)`: `elementwise.py:297` REVERSES, so the
def dd_rsub31(+ar: O.Arena, +n: U32) -> O.Found:
  +c = dd_wk(ar, H.i64_of_i32(31))
  +m = dd_wk(O.Found.ar(c), H.i64_of_i32(4294967295))
  +mn = dd_mul(O.Found.ar(m), n, O.Found.i(m))
  dd_add(O.Found.ar(mn), O.Found.i(c), O.Found.i(mn))

# `unpack32` -- dtype.py:13. `v.bitcast(dtypes.uint) & 0xFFFF` and

def unpack32.bc(isu: Bool, +ar: O.Arena, +v: U32) -> O.Found:
  dd_bcast(isu, ar, v, S.uint32())

def unpack32(+ar: O.Arena, +v: U32, +xdt: S.Dt) -> W2:
  +bc = unpack32.bc(O.eq_dt(xdt, S.uint32()), ar, v)
  +lo = dd_band(O.Found.ar(bc), O.Found.i(bc), 65535)
  +hi = T.tx_shr(O.Found.ar(lo), O.Found.i(bc), 16)
  W2{O.Found.ar(hi), O.Found.i(lo), O.Found.i(hi)}

# `reindex` -- dtype.py:14-18. The SHRINK arm's `assert mul == 1` is a `raise`

def reindex.plus(+ar: O.Arena, +i1: U32, +off: U32) -> O.Found:
  +c = dd_wk(ar, H.i64_of_i32(off))
  dd_add(O.Found.ar(c), i1, O.Found.i(c))

# `i1 * mul` for a Python-int `mul`. NOT a `SHL`: dtype.py writes `*`.

def reindex.scaled(+ar: O.Arena, +i1: U32, +off: U32, +mul: U32) -> O.Found:
  +cm = dd_wk(ar, H.i64_of_i32(mul))
  +m = dd_mul(O.Found.ar(cm), i1, O.Found.i(cm))
  +co = dd_wk(O.Found.ar(m), H.i64_of_i32(off))
  dd_add(O.Found.ar(co), O.Found.i(m), O.Found.i(co))

def reindex.new1(shrink: Bool, +ar: O.Arena, +i1: U32, +off: U32, +mul: U32) -> O.Found:
  match shrink:
    case True{}: reindex.plus(ar, i1, off)
    case False{}: reindex.scaled(ar, i1, off, mul)

def reindex.go(shrink: Bool, +ar: O.Arena, +idx: U32, +new1: O.Found, +one: Bool) -> Maybe<&2, O.Found>:
  match shrink:
    case True{}:
      match one:
        case True{}: Some{O.UOp.new(ar, O.OpsINDEX{}, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, idx)), U32.to_nat(0)), 0), O.Found.i(new1)],
          O.Node.arg(O.Arena.node(ar, idx)), O.Node.tag(O.Arena.node(ar, idx)))}
        case False{}: None{}
    case False{}: Some{O.UOp.new(ar, O.Node.op(O.Arena.node(ar, idx)),
      List.append(&2, U32, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, idx)), U32.to_nat(0)), 0), O.Found.i(new1)], O.Arena.src_from(ar, idx, 2)),
      O.Node.arg(O.Arena.node(ar, idx)), O.Node.tag(O.Arena.node(ar, idx)))}

def reindex(+ar: O.Arena, +idx: U32, +off: U32, +mul: U32) -> Maybe<&2, O.Found>:
  +shrink = O.eq_op(O.Node.op(O.Arena.node(ar, idx)), O.OpsSHRINK{})
  reindex.go(shrink, ar, idx,
    reindex.new1(shrink, ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, idx)), U32.to_nat(1)), 0), off, mul), U32.is_eq(mul, 1))

# `l2i` -- dtype.py:21-81, "long as 2 ints". TAOCP 4.3.1.
def dd_cast_sel(lng: Bool, srcfl: Bool, flt: Bool) -> U32:
  match lng:
    case True{}: Bool.pick(U32, srcfl, 1, 0)
    case False{}: Bool.pick(U32, flt, 2, 3)

# `(x < x.const_like(0)).where(lo.const_like(-1), lo.const_like(0))` -- dtype.py:32.

def l2i_cast0.sgn(+ar: O.Arena, +x: U32, +ldt: S.Dt, +xdt: S.Dt) -> O.Found:
  +x0 = dd_clike(ar, H.i64_of_i32(0), xdt)
  +c = dd_lt1(O.Found.ar(x0), x, O.Found.i(x0))
  +cm = dd_clike(O.Found.ar(c), H.i64_of_i32(4294967295), ldt)
  +cmi = O.Found.i(cm)
  +c0 = dd_clike(O.Found.ar(cm), H.i64_of_i32(0), ldt)
  dd_where(O.Found.ar(c0), O.Found.i(c), cmi, O.Found.i(c0))

def l2i_cast0.pick(zeroext: Bool, +ar: O.Arena, +z: O.Found, +s: O.Found) -> O.Found:
  match zeroext:
    case True{}: z
    case False{}: s

# -- arm 0: a long CAST off an integer source (dtype.py:28-32)

def l2i_cast0(+ar: O.Arena, +x: U32, +ldt: S.Dt, +zeroext: Bool, +xdt: S.Dt) -> W2:
  +lo = dd_cast_fold(ar, x, ldt, O.eq_dt(xdt, ldt))
  +loi = O.Found.i(lo)
  +loar = O.Found.ar(lo)
  +z = dd_clike(loar, H.i64_of_i32(0), ldt)
  +s = l2i_cast0.sgn(O.Found.ar(z), x, ldt, xdt)
  +l = l2i_cast0.pick(zeroext, loar, z, s)
  W2{O.Found.ar(l), loi, O.Found.i(l)}

# -- arm 1: a long CAST off a float source (dtype.py:33-34)

def l2i_cast1.quo(+ar: O.Arena, +x: U32, +ldt: S.Dt, +xdt: S.Dt, +loi: U32) -> O.Found:
  # ⚠ dtype.py:34's `2**32` and `0` are python integers and both go through
  +ci = dd_wk(ar, T.tx_powi(32))
  +c = dd_wf(O.Found.ar(ci), F32.pow(2.0, F32.from_nat(32n)))
  +rc = T.tx_alu1(O.Found.ar(c), O.OpsRECIP{}, O.Found.i(c))
  +xf = dd_cast_bool(O.Found.ar(rc), x, dd_is_bool(xdt))
  +m = dd_mul(O.Found.ar(xf), O.Found.i(xf), O.Found.i(rc))
  +hi = P.dc_cast(O.Found.ar(m), O.Found.i(m), ldt)
  +z0 = dd_wk(O.Found.ar(hi), H.i64_of_i32(0))
  +x0 = dd_wf(O.Found.ar(z0), 0.0)
  +lt = dd_lt1(O.Found.ar(x0), x, O.Found.i(x0))
  +nz = dd_ne(O.Found.ar(lt), loi, O.Found.i(z0))
  +an = dd_and(O.Found.ar(nz), O.Found.i(lt), O.Found.i(nz))
  P.dc_sub(O.Found.ar(an), O.Found.i(hi), O.Found.i(an))

# -- arm 3: the `else` CAST (dtype.py:39), `a0.bitcast(dtypes.uint).cast(dt)`

def l2i_cast1(+ar: O.Arena, +x: U32, +ldt: S.Dt, +xdt: S.Dt) -> W2:
  +lo = dd_cast_fold(ar, x, ldt, O.eq_dt(xdt, ldt))
  +loi = O.Found.i(lo)
  +hi = l2i_cast1.quo(O.Found.ar(lo), x, ldt, xdt, loi)
  W2{O.Found.ar(hi), loi, O.Found.i(hi)}

# `elementwise.py:255`: both operands are integers so the `TRUNCDIV`/`DIV`
def l2i_cast3.bitc(isu: Bool, +ar: O.Arena, +a0: U32) -> O.Found:
  dd_bcast(isu, ar, a0, S.uint32())

def l2i_cast3(+ar: O.Arena, +a0: U32, +dt: S.Dt, +xdt: S.Dt) -> W2:
  +bc = l2i_cast3.bitc(O.eq_dt(xdt, S.uint32()), ar, a0)
  +c = P.dc_cast(O.Found.ar(bc), O.Found.i(bc), dt)
  W2{O.Found.ar(c), O.Found.i(c), 0}

def l2i_cast.got(sel: U32, +ar: O.Arena, +a0: U32, +dt: S.Dt, +ldt: S.Dt, +xdt: S.Dt) -> Maybe<&2, W2>:
  match sel:
    case 0: Some{l2i_cast0(ar, a0, ldt, Bool.or(dd_is_bool(xdt), dd_is_uint(xdt)), xdt)}
    case 1: Some{l2i_cast1(ar, a0, ldt, xdt)}
    case 3: Some{l2i_cast3(ar, a0, dt, xdt)}
    case _: None{}

# `lg7` measured -- the `else` at dtype.py:39 is `a0.bitcast(dtypes.uint).cast(dt)`
def l2i_cast.wide(sel: U32, m: Maybe<&2, S.Dt>, +ar: O.Arena, +a0: U32, +dt: S.Dt, +xdt: S.Dt) -> Maybe<&2, W2>:
  match m:
    case Some{d}: l2i_cast.got(sel, ar, a0, dt, d, xdt)
    case None{}: None{}

def l2i_cast.ldt(sel: U32, m: Maybe<&2, S.Dt>, +ar: O.Arena, +a0: U32, +dt: S.Dt, +xdt: S.Dt) -> Maybe<&2, W2>:
  match sel:
    case 3: Some{l2i_cast3(ar, a0, dt, xdt)}
    case _: l2i_cast.wide(sel, m, ar, a0, dt, xdt)

def l2i_cast(+ar: O.Arena, +dt: S.Dt, +xdt: S.Dt, +ws: List<&2, U32>) -> Maybe<&2, W2>:
  l2i_cast.ldt(dd_cast_sel(dd_is_long(dt), dd_is_float(xdt), dd_is_float(dt)),
    l2i_dt(dt), ar, nth(ws, 0n), dt, xdt)

# -- BITCAST (dtype.py:40)

def l2i_bitcast(+ar: O.Arena, +dt: S.Dt, +ws: List<&2, U32>) -> W2:
  +lo = T.tx_bitcast(ar, nth(ws, 0n), dt)
  +li = O.Found.i(lo)
  +hi = T.tx_bitcast(O.Found.ar(lo), nth(ws, 1n), dt)
  W2{O.Found.ar(hi), li, O.Found.i(hi)}

# -- SHL (dtype.py:41-44)
def l2i_shift.band(+isu: Bool, +ar: O.Arena, +b0: U32) -> O.Found:
  +m = dd_band(ar, b0, 31)
  dd_cast_fold(O.Found.ar(m), O.Found.i(m), S.uint32(), isu)

def l2i_shift.words(+isu: Bool, +ar: O.Arena, +ws: List<&2, U32>) -> W2:
  +a0u = dd_bcast(isu, ar, nth(ws, 0n), S.uint32())
  +a1u = dd_bcast(isu, O.Found.ar(a0u), nth(ws, 1n), S.uint32())
  W2{O.Found.ar(a1u), O.Found.i(a0u), O.Found.i(a1u)}

def l2i_shl.hi(+ar: O.Arena, +a1u: U32, +n: U32, +a0u: U32) -> O.Found:
  +s = dd_shl(ar, a1u, n)
  +c1 = dd_wk(O.Found.ar(s), H.i64_of_i32(1))
  +o = dd_shr(O.Found.ar(c1), a0u, O.Found.i(c1))
  +k = dd_rsub31(O.Found.ar(o), n)
  +t = dd_shr(O.Found.ar(k), O.Found.i(o), O.Found.i(k))
  dd_or(O.Found.ar(t), O.Found.i(s), O.Found.i(t))

def l2i_shl.ge(+ar: O.Arena, +b0: U32) -> O.Found:
  +c = dd_wk(ar, H.i64_of_i32(32))
  dd_ge1(O.Found.ar(c), b0, O.Found.i(c))

# -- SHR (dtype.py:45-49)

def l2i_shl(+ar: O.Arena, +dt: S.Dt, +xdt: S.Dt, +zero: U32, +ws: List<&2, U32>) -> W2:
  +isu = O.eq_dt(xdt, S.uint32())
  +w = l2i_shift.words(isu, ar, ws)
  +a0u = W2.lo(w)
  +a1u = W2.hi(w)
  +b0 = nth(ws, 2n)
  +nn = l2i_shift.band(isu, W2.ar(w), b0)
  +sh1 = dd_shl(O.Found.ar(nn), a0u, O.Found.i(nn))
  +lo = dd_bcast(O.eq_dt(dt, S.uint32()), O.Found.ar(sh1), O.Found.i(sh1), dt)
  +loi = O.Found.i(lo)
  +loar = O.Found.ar(lo)
  +hib = l2i_shl.hi(loar, a1u, O.Found.i(nn), a0u)
  +hi = dd_bcast(O.eq_dt(dt, S.uint32()), O.Found.ar(hib), O.Found.i(hib), dt)
  +ge = l2i_shl.ge(O.Found.ar(hi), b0)
  +gei = O.Found.i(ge)
  +r0 = dd_where(O.Found.ar(ge), gei, zero, loi)
  +r1 = dd_where(O.Found.ar(r0), gei, loi, O.Found.i(hi))
  W2{O.Found.ar(r1), O.Found.i(r0), O.Found.i(r1)}

# `(a1u << n) | ((a0u >> 1) >> (31 - n))`

def l2i_shr.fill(+ar: O.Arena, +a1: U32, +zero: U32, signed: Bool) -> O.Found:
  match signed:
    case True{}:
      +c = dd_wk(ar, H.i64_of_i32(31))
      dd_shr(O.Found.ar(c), a1, O.Found.i(c))
    case False{}: O.Found{ar, zero}

# -- ADD (dtype.py:50)
def l2i_shr(+ar: O.Arena, +dt: S.Dt, +xdt: S.Dt, +zero: U32, +ws: List<&2, U32>) -> W2:
  +isu = O.eq_dt(xdt, S.uint32())
  +w = l2i_shift.words(isu, ar, ws)
  +a0u = W2.lo(w)
  +a1u = W2.hi(w)
  +a1 = nth(ws, 1n)
  +b0 = nth(ws, 2n)
  +m31 = dd_band(W2.ar(w), b0, 31)
  +nn = dd_cast_fold(O.Found.ar(m31), O.Found.i(m31), S.uint32(), isu)
  +c1 = dd_wk(O.Found.ar(nn), H.i64_of_i32(1))
  +l1 = dd_shl(O.Found.ar(c1), a1u, O.Found.i(c1))
  +k = dd_rsub31(O.Found.ar(l1), O.Found.i(nn))
  +l2 = dd_shl(O.Found.ar(k), O.Found.i(l1), O.Found.i(k))
  +r0 = dd_shr(O.Found.ar(l2), a0u, O.Found.i(nn))
  +o = dd_or(O.Found.ar(r0), O.Found.i(r0), O.Found.i(l2))
  +lo = dd_bcast(O.eq_dt(dt, S.uint32()), O.Found.ar(o), O.Found.i(o), dt)
  +hi = dd_shr(O.Found.ar(lo), a1, O.Found.i(m31))
  +hii = O.Found.i(hi)
  +ge = l2i_shl.ge(O.Found.ar(hi), b0)
  +r0b = dd_where(O.Found.ar(ge), O.Found.i(ge), O.Found.i(hi), O.Found.i(lo))
  +fill = l2i_shr.fill(O.Found.ar(r0b), a1, zero, dd_is_i32(dt))
  +r1 = dd_where(O.Found.ar(fill), O.Found.i(ge), O.Found.i(fill), O.Found.i(hi))
  W2{O.Found.ar(r1), O.Found.i(r0b), O.Found.i(r1)}

# `low.bitcast(dtypes.uint) < a0.bitcast(dtypes.uint)` at dtype.py:50 and
def dd_bc(isu: Bool, +ar: O.Arena, +x: U32) -> O.Found:
  match isu:
    case True{}: O.Found{ar, x}
    case False{}: T.tx_bitcast(ar, x, S.uint32())

def l2i_add(+ar: O.Arena, +ad: S.Dt, +bd: S.Dt, +ws: List<&2, U32>) -> W2:
  +a0 = nth(ws, 0n)
  +b0 = nth(ws, 2n)
  +lo = dd_add(ar, a0, b0)
  +s1 = dd_add(O.Found.ar(lo), nth(ws, 1n), nth(ws, 3n))
  +ua = O.eq_dt(ad, S.uint32())
  +bl = dd_bc(ua, O.Found.ar(s1), O.Found.i(lo))
  +ba = dd_bc(ua, O.Found.ar(bl), a0)
  +lt = dd_lt1(O.Found.ar(ba), O.Found.i(bl), O.Found.i(ba))
  +hi = dd_add(O.Found.ar(lt), O.Found.i(s1), O.Found.i(lt))
  W2{O.Found.ar(hi), O.Found.i(lo), O.Found.i(hi)}

# -- SUB (dtype.py:51)

def l2i_sub(+ar: O.Arena, +ad: S.Dt, +bd: S.Dt, +ws: List<&2, U32>) -> W2:
  +a0 = nth(ws, 0n)
  +b0 = nth(ws, 2n)
  +lo = P.dc_sub(ar, a0, b0)
  +s1 = P.dc_sub(O.Found.ar(lo), nth(ws, 1n), nth(ws, 3n))
  +ua = O.eq_dt(ad, S.uint32())
  +ub = O.eq_dt(bd, S.uint32())
  +ba = dd_bc(ua, O.Found.ar(s1), a0)
  +bb = dd_bc(ub, O.Found.ar(ba), b0)
  +lt = dd_lt1(O.Found.ar(bb), O.Found.i(ba), O.Found.i(bb))
  +hi = P.dc_sub(O.Found.ar(lt), O.Found.i(s1), O.Found.i(lt))
  W2{O.Found.ar(hi), O.Found.i(lo), O.Found.i(hi)}

# -- MUL (dtype.py:52-55)
def l2i_mul.w(+ar: O.Arena, +dt: S.Dt, +x: U32, +y: U32) -> W2:
  +m = dd_mul(ar, x, y)
  +mar = O.Found.ar(m)
  +mi = O.Found.i(m)
  +hi = T.tx_shl(mar, mi, 16)
  +hi2 = T.tx_bitcast(O.Found.ar(hi), O.Found.i(hi), dt)
  +lo = T.tx_shr(O.Found.ar(hi2), mi, 16)
  +lo2 = T.tx_bitcast(O.Found.ar(lo), O.Found.i(lo), dt)
  W2{O.Found.ar(lo2), O.Found.i(hi2), O.Found.i(lo2)}

# the outer half of dtype.py:55 -- `(a00*b00).bitcast(dt)` and
def l2i_mul.p(+ar: O.Arena, +dt: S.Dt, +a0: U32, +a1: U32, +b0: U32, +b1: U32, +a00: U32, +b00: U32, +a01: U32, +b01: U32) -> W2:
  +p0 = dd_mul(ar, a00, b00)
  +p = T.tx_bitcast(O.Found.ar(p0), O.Found.i(p0), dt)
  +q0 = dd_mul(O.Found.ar(p), a01, b01)
  +q = T.tx_bitcast(O.Found.ar(q0), O.Found.i(q0), dt)
  +x1 = dd_mul(O.Found.ar(q), a0, b1)
  +s0 = dd_add(O.Found.ar(x1), O.Found.i(q), O.Found.i(x1))
  +y1 = dd_mul(O.Found.ar(s0), a1, b0)
  +w4 = dd_add(O.Found.ar(y1), O.Found.i(s0), O.Found.i(y1))
  W2{O.Found.ar(w4), O.Found.i(p), O.Found.i(w4)}

# dtype.py:54 hands `l2i` FOUR words, in this order:
def l2i_mul(+ar: O.Arena, +dt: S.Dt, +xdt: S.Dt, +ws: List<&2, U32>) -> W2:
  +ua = unpack32(ar, nth(ws, 0n), xdt)
  +ub = unpack32(W2.ar(ua), nth(ws, 2n), xdt)
  +p1 = l2i_mul.w(W2.ar(ub), dt, W2.lo(ua), W2.hi(ub))
  +p2 = l2i_mul.w(W2.ar(p1), dt, W2.hi(ua), W2.lo(ub))
  +am = W2.ar(p2)
  +mid = l2i_add(am, dt, dt, ws4(W2.lo(p1), W2.hi(p1), W2.lo(p2), W2.hi(p2)))
  +pw = l2i_mul.p(W2.ar(mid), dt, nth(ws, 0n), nth(ws, 1n), nth(ws, 2n), nth(ws, 3n),
    W2.lo(ua), W2.lo(ub), W2.hi(ua), W2.hi(ub))
  +ml = W2.lo(mid)
  +mh = W2.hi(mid)
  l2i_add(W2.ar(pw), dt, dt, ws4(ml, mh, W2.lo(pw), W2.hi(pw)))

# -- comparisons (dtype.py:75-77)
def l2i_cmplt(+ar: O.Arena, +xdt: S.Dt, +ws: List<&2, U32>) -> W2:
  +isu = O.eq_dt(xdt, S.uint32())
  +lt = dd_lt1(ar, nth(ws, 1n), nth(ws, 3n))
  +eq = dd_eq1(O.Found.ar(lt), nth(ws, 1n), nth(ws, 3n))
  +ba = dd_bc(isu, O.Found.ar(eq), nth(ws, 0n))
  +bb = dd_bc(isu, O.Found.ar(ba), nth(ws, 2n))
  +lo = dd_lt1(O.Found.ar(bb), O.Found.i(ba), O.Found.i(bb))
  +an = dd_and(O.Found.ar(lo), O.Found.i(eq), O.Found.i(lo))
  +r = dd_or(O.Found.ar(an), O.Found.i(lt), O.Found.i(an))
  W2{O.Found.ar(r), O.Found.i(r), 0}

def l2i_cmpeq(+ar: O.Arena, +ws: List<&2, U32>) -> W2:
  +a = dd_eq1(ar, nth(ws, 0n), nth(ws, 2n))
  +b = dd_eq1(O.Found.ar(a), nth(ws, 1n), nth(ws, 3n))
  +r = dd_and(O.Found.ar(b), O.Found.i(a), O.Found.i(b))
  W2{O.Found.ar(r), O.Found.i(r), 0}

def l2i_cmpne(+ar: O.Arena, +ws: List<&2, U32>) -> W2:
  +a = dd_ne(ar, nth(ws, 0n), nth(ws, 2n))
  +b = dd_ne(O.Found.ar(a), nth(ws, 1n), nth(ws, 3n))
  +r = dd_or(O.Found.ar(b), O.Found.i(a), O.Found.i(b))
  W2{O.Found.ar(r), O.Found.i(r), 0}

# -- XOR / OR / AND (dtype.py:78): the SAME op on both halves, so this is one def

def l2i_binop(+ar: O.Arena, +op: O.Op, +ws: List<&2, U32>) -> W2:
  +r = T.tx_alu2(ar, op, nth(ws, 0n), nth(ws, 2n))
  +s = T.tx_alu2(O.Found.ar(r), op, nth(ws, 1n), nth(ws, 3n))
  W2{O.Found.ar(s), O.Found.i(r), O.Found.i(s)}

# -- WHERE (dtype.py:79): `uops[0]` is the COND and `uops[1..4]` are the two

def l2i_where(+ar: O.Arena, +ws: List<&2, U32>) -> W2:
  +c = nth(ws, 0n)
  +r0 = dd_where(ar, c, nth(ws, 1n), nth(ws, 3n))
  +r1 = dd_where(O.Found.ar(r0), c, nth(ws, 2n), nth(ws, 4n))
  W2{O.Found.ar(r1), O.Found.i(r0), O.Found.i(r1)}

# -- MAX (dtype.py:80), which is `l2i(WHERE, l2i(CMPLT), ...)`

def l2i_max(+ar: O.Arena, +xdt: S.Dt, +ws: List<&2, U32>) -> W2:
  +c = l2i_cmplt(ar, xdt, ws)
  +ac = W2.ar(c)
  +cc = W2.lo(c)
  +r0 = dd_where(ac, cc, nth(ws, 2n), nth(ws, 0n))
  +ar0 = O.Found.ar(r0)
  +r1 = dd_where(ar0, cc, nth(ws, 3n), nth(ws, 1n))
  W2{O.Found.ar(r1), O.Found.i(r0), O.Found.i(r1)}

# TRUNCDIV / TRUNCMOD (dtype.py:56-74). TAOCP 4.3.1D, unrolled 64 times by a `Nat`

type Cd is Data:
  Cd{ar: O.Arena, z: U32, a0: U32, a1: U32, b0: U32, b1: U32, r0: U32, r1: U32, q0: U32, q1: U32,
    an: U32, bn: U32}

def Cd.ar(x: Cd) -> O.Arena:
  match x:
    case Cd{ar, z, a0, a1, b0, b1, r0, r1, q0, q1, an, bn}: ar

def Cd.z(x: Cd) -> U32:
  match x:
    case Cd{ar, z, a0, a1, b0, b1, r0, r1, q0, q1, an, bn}: z

def Cd.a0(x: Cd) -> U32:
  match x:
    case Cd{ar, z, a0, a1, b0, b1, r0, r1, q0, q1, an, bn}: a0

def Cd.a1(x: Cd) -> U32:
  match x:
    case Cd{ar, z, a0, a1, b0, b1, r0, r1, q0, q1, an, bn}: a1

def Cd.b0(x: Cd) -> U32:
  match x:
    case Cd{ar, z, a0, a1, b0, b1, r0, r1, q0, q1, an, bn}: b0

def Cd.b1(x: Cd) -> U32:
  match x:
    case Cd{ar, z, a0, a1, b0, b1, r0, r1, q0, q1, an, bn}: b1

def Cd.r0(x: Cd) -> U32:
  match x:
    case Cd{ar, z, a0, a1, b0, b1, r0, r1, q0, q1, an, bn}: r0

def Cd.r1(x: Cd) -> U32:
  match x:
    case Cd{ar, z, a0, a1, b0, b1, r0, r1, q0, q1, an, bn}: r1

def Cd.q0(x: Cd) -> U32:
  match x:
    case Cd{ar, z, a0, a1, b0, b1, r0, r1, q0, q1, an, bn}: q0

def Cd.q1(x: Cd) -> U32:
  match x:
    case Cd{ar, z, a0, a1, b0, b1, r0, r1, q0, q1, an, bn}: q1

def Cd.an(x: Cd) -> U32:
  match x:
    case Cd{ar, z, a0, a1, b0, b1, r0, r1, q0, q1, an, bn}: an

def Cd.bn(x: Cd) -> U32:
  match x:
    case Cd{ar, z, a0, a1, b0, b1, r0, r1, q0, q1, an, bn}: bn

def l2i_cdiv.neg(+ar: O.Arena, +z: U32, +a0: U32, +a1: U32) -> W2:
  l2i_sub(ar, S.uint32(), S.uint32(), ws4(z, z, a0, a1))


def l2i_cdiv.abs.c(+ar: O.Arena, +bni: U32, +zi: U32, +ub0: U32, +ub1: U32, +ani: U32, +zr: U32, +ai: U32, +a1i: U32) -> Cd:
  # dtype.py:61's `n` IS THE B-SIDE NEGATION -- `(n:=l2i(Ops.NEG, dtypes.uint, ub0,
  +nb = l2i_cdiv.neg(ar, zi, ub0, ub1)
  +b = dd_where(W2.ar(nb), bni, W2.lo(nb), ub0)
  +b1a = dd_where(O.Found.ar(b), bni, W2.hi(nb), ub1)
  +bar = O.Found.ar(b1a)
  +bi = O.Found.i(b)
  +b1i = O.Found.i(b1a)
  Cd{bar, zr, ai, a1i, bi, b1i, zr, zr, zr, zr, ani, bni}


def l2i_cdiv.abs.b(+ar: O.Arena, +ani: U32, +zi: U32, +ua0: U32, +ua1: U32, +n0: U32, +n1: U32, +zero: U32, +b1: U32, +zr: U32, +ub0: U32, +ub1: U32, +na: W2) -> Cd:
  +a = dd_where(ar, ani, n0, ua0)
  +a1a = dd_where(O.Found.ar(a), ani, n1, ua1)
  +bn = dd_lt1(O.Found.ar(a1a), b1, zero)
  l2i_cdiv.abs.c(O.Found.ar(bn), O.Found.i(bn), zi, ub0, ub1, ani, zr, O.Found.i(a), O.Found.i(a1a))

def l2i_cdiv.abs(+ar: O.Arena, +xdt: S.Dt, +zero: U32, +a0: U32, +a1: U32, +b0: U32, +b1: U32) -> Cd:
  # dtype.py:59's FOUR BITCASTS FOLD on a `u32` source -- `mixin/dtype.py:53` returns
  +isu = O.eq_dt(xdt, S.uint32())
  +ua0 = dd_bcast(isu, ar, a0, S.uint32())
  +ua1 = dd_bcast(isu, O.Found.ar(ua0), a1, S.uint32())
  +ub0 = dd_bcast(isu, O.Found.ar(ua1), b0, S.uint32())
  +ub1 = dd_bcast(isu, O.Found.ar(ub0), b1, S.uint32())
  +an = dd_lt1(O.Found.ar(ub1), a1, zero)
  +z = dd_const.int(O.Found.ar(an), H.i64_of_i32(0), S.uint32())
  +zi = O.Found.i(z)
  +na = l2i_cdiv.neg(O.Found.ar(z), zi, O.Found.i(ua0), O.Found.i(ua1))
  l2i_cdiv.abs.b(W2.ar(na), O.Found.i(an), zi, O.Found.i(ua0), O.Found.i(ua1), W2.lo(na), W2.hi(na), zero, b1, zi, O.Found.i(ub0), O.Found.i(ub1), na)

def l2i_cdiv.q.lo(+ar: O.Arena, +cond: U32, +c: Cd, +i: U32) -> Cd:
  +ci = P.dc_cast(ar, cond, S.uint32())
  +b = T.tx_shl(O.Found.ar(ci), O.Found.i(ci), U32.mod(i, 32))
  +o = dd_or(O.Found.ar(b), Cd.q0(c), O.Found.i(b))
  Cd{O.Found.ar(o), Cd.z(c), Cd.a0(c), Cd.a1(c), Cd.b0(c), Cd.b1(c), Cd.r0(c), Cd.r1(c),
    O.Found.i(o), Cd.q1(c), Cd.an(c), Cd.bn(c)}

def l2i_cdiv.q.hi(+ar: O.Arena, +cond: U32, +c: Cd, +i: U32) -> Cd:
  +ci = P.dc_cast(ar, cond, S.uint32())
  +b = T.tx_shl(O.Found.ar(ci), O.Found.i(ci), U32.mod(i, 32))
  +o = dd_or(O.Found.ar(b), Cd.q1(c), O.Found.i(b))
  Cd{O.Found.ar(o), Cd.z(c), Cd.a0(c), Cd.a1(c), Cd.b0(c), Cd.b1(c), Cd.r0(c), Cd.r1(c),
    Cd.q0(c), O.Found.i(o), Cd.an(c), Cd.bn(c)}

def l2i_cdiv.q.sel(lo: Bool, +ar: O.Arena, +cond: U32, +c: Cd, +i: U32) -> Cd:
  match lo:
    case True{}: l2i_cdiv.q.lo(ar, cond, c, i)
    case False{}: l2i_cdiv.q.hi(ar, cond, c, i)

# the 64 iterations, `k` counting down

def l2i_cdiv.q(+ar: O.Arena, +cond: U32, +c: Cd, +i: U32) -> Cd:
  +lo = U32.is_lt(i, 32)
  l2i_cdiv.q.sel(lo, ar, cond, c, i)

def l2i_cdiv.step(+ar: O.Arena, +c: Cd, +i: U32) -> Cd:
  +z = Cd.z(c)
  +one = dd_const.int(ar, H.i64_of_i32(1), S.uint32())
  +onei = O.Found.i(one)
  +onear = O.Found.ar(one)
  +sh = l2i_shl(onear, S.uint32(), S.uint32(), z, ws4(Cd.r0(c), Cd.r1(c), onei, z))
  +shl = W2.lo(sh)
  +shh = W2.hi(sh)
  +shar = W2.ar(sh)
  +ci = dd_const.int(shar, H.i64_of_i32(i), S.uint32())
  +cii = O.Found.i(ci)
  +sr = l2i_shr(O.Found.ar(ci), S.uint32(), S.uint32(), z, ws4(Cd.a0(c), Cd.a1(c), cii, z))
  +srl = W2.lo(sr)
  +an = dd_band(W2.ar(sr), srl, 1)
  +r0 = dd_or(O.Found.ar(an), shl, O.Found.i(an))
  +r0i = O.Found.i(r0)
  +r = l2i_cmplt(O.Found.ar(r0), S.uint32(), ws4(r0i, shh, Cd.b0(c), Cd.b1(c)))
  +rlo = W2.lo(r)
  +rar = W2.ar(r)
  # dtype.py:66, `cond = l2i(Ops.CMPLT, dtypes.uint, *r, b0, b1).logical_not()`.
  +cond = T.tx_lnot(rar, rlo)
  +condi = O.Found.i(cond)
  # ⚠ dtype.py:67's `*r` IS THE SAME TUPLE dtype.py:66 SPELLED, and this handed it
  +diff = l2i_sub(O.Found.ar(cond), S.uint32(), S.uint32(), ws4(r0i, shh, Cd.b0(c), Cd.b1(c)))
  +dar = W2.ar(diff)
  +q = l2i_cdiv.q(dar, condi, c, i)
  +dl = W2.lo(diff)
  +dh = W2.hi(diff)
  +qar = Cd.ar(q)
  +w = l2i_where(qar, ws5(condi, dl, dh, r0i, shh))
  +wl = W2.lo(w)
  +wh = W2.hi(w)
  +war = W2.ar(w)
  Cd{war, z, Cd.a0(c), Cd.a1(c), Cd.b0(c), Cd.b1(c), wl, wh, Cd.q0(q), Cd.q1(q), Cd.an(c), Cd.bn(c)}


def l2i_cdiv.loop(k: Nat, +c: Cd, +i: U32) -> Cd:
  match k:
    case 0n: c
    case 1n+p:
      +d = l2i_cdiv.step(Cd.ar(c), c, i)
      l2i_cdiv.loop(p, d, U32.sub(i, 1))

# `return r if op is Ops.TRUNCMOD else q` -- dtype.py:74. SO `isdiv` ANSWERS `q` AND
def l2i_cdiv.uns(isdiv: Bool, +ar: O.Arena, +c: Cd) -> W2:
  match isdiv:
    case True{}: W2{ar, Cd.q0(c), Cd.q1(c)}
    case False{}: W2{ar, Cd.r0(c), Cd.r1(c)}


def l2i_cdiv.cdiv(+ar: O.Arena, +an: U32, +bn: U32, +nq: W2, +qq: W2) -> W2:
  +s = dd_xor(ar, an, bn)
  +si = O.Found.i(s)
  +r0 = dd_where(O.Found.ar(s), si, W2.lo(nq), W2.lo(qq))
  +r1 = dd_where(O.Found.ar(r0), si, W2.hi(nq), W2.hi(qq))
  W2{O.Found.ar(r1), O.Found.i(r0), O.Found.i(r1)}


def l2i_cdiv.cmod(+ar: O.Arena, +an: U32, +nr: W2, +rr: W2) -> W2:
  +r0 = dd_where(ar, an, W2.lo(nr), W2.lo(rr))
  +r1 = dd_where(O.Found.ar(r0), an, W2.hi(nr), W2.hi(rr))
  W2{O.Found.ar(r1), O.Found.i(r0), O.Found.i(r1)}

def l2i_cdiv.tail(isdiv: Bool, +ar: O.Arena, +an: U32, +bn: U32, +nq: W2, +qq: W2, +nr: W2, +rr: W2) -> W2:
  match isdiv:
    case True{}: l2i_cdiv.cdiv(ar, an, bn, nq, qq)
    case False{}: l2i_cdiv.cmod(ar, an, nr, rr)


def l2i_cdiv.signed(isdiv: Bool, +ar: O.Arena, +dt: S.Dt, +c: Cd) -> W2:
  +z = Cd.z(c)
  +car = Cd.ar(c)
  +q0 = Cd.q0(c)
  +q1 = Cd.q1(c)
  +r0 = Cd.r0(c)
  +r1 = Cd.r1(c)
  +ani = Cd.an(c)
  +bni = Cd.bn(c)
  +negq = l2i_cdiv.neg(car, z, q0, q1)
  +nq = l2i_bitcast(W2.ar(negq), dt, ws2(W2.lo(negq), W2.hi(negq)))
  +nar = W2.ar(nq)
  +negr = l2i_cdiv.neg(nar, z, r0, r1)
  +nr = l2i_bitcast(W2.ar(negr), dt, ws2(W2.lo(negr), W2.hi(negr)))
  +qar = W2.ar(nr)
  +qq = l2i_bitcast(qar, dt, ws2(q0, q1))
  +rar = W2.ar(qq)
  +rr = l2i_bitcast(rar, dt, ws2(r0, r1))
  +rrar = W2.ar(rr)
  l2i_cdiv.tail(isdiv, rrar, ani, bni, nq, qq, nr, rr)

def l2i_cdiv.finish(sgn: Bool, isdiv: Bool, +ar: O.Arena, +dt: S.Dt, +e: Cd) -> W2:
  match sgn:
    case True{}: l2i_cdiv.signed(isdiv, ar, dt, e)
    case False{}: l2i_cdiv.uns(isdiv, ar, e)

def l2i_cdiv.sign(sgn: Bool, +ar: O.Arena, +xdt: S.Dt, +zero: U32, +a0: U32, +a1: U32, +b0: U32, +b1: U32) -> Cd:
  match sgn:
    case True{}: l2i_cdiv.abs(ar, xdt, zero, a0, a1, b0, b1)
    case False{}:
      +z = dd_const.int(ar, H.i64_of_i32(0), S.uint32())
      +zi = O.Found.i(z)
      +zar = O.Found.ar(z)
      Cd{zar, zi, a0, a1, b0, b1, zi, zi, zi, zi, zi, zi}


def l2i_cdiv(isdiv: Bool, +ar: O.Arena, +dt: S.Dt, +xdt: S.Dt, +zero: U32, +ws: List<&2, U32>) -> W2:
  +sgn = dd_is_i32(dt)
  +c = l2i_cdiv.sign(sgn, ar, xdt, zero, nth(ws, 0n), nth(ws, 1n), nth(ws, 2n), nth(ws, 3n))
  +e = l2i_cdiv.loop(64n, c, 63)
  l2i_cdiv.finish(sgn, isdiv, Cd.ar(e), dt, e)

def l2i.go(+ar: O.Arena, +zero: U32, +op: O.Op, +dt: S.Dt, +xdt: S.Dt, +ws: List<&2, U32>) -> Maybe<&2, W2>:
  match op:
    case O.OpsNEG{}: Some{l2i_sub(ar, dt, xdt, ws4(zero, zero, nth(ws, 0n), nth(ws, 1n)))}
    case O.OpsCAST{}: l2i_cast(ar, dt, xdt, ws)
    case O.OpsBITCAST{}: Some{l2i_bitcast(ar, dt, ws)}
    case O.OpsSHL{}: Some{l2i_shl(ar, dt, xdt, zero, ws)}
    case O.OpsSHR{}: Some{l2i_shr(ar, dt, xdt, zero, ws)}
    case O.OpsADD{}: Some{l2i_add(ar, xdt, xdt, ws)}
    case O.OpsSUB{}: Some{l2i_sub(ar, xdt, xdt, ws)}
    case O.OpsMUL{}: Some{l2i_mul(ar, dt, xdt, ws)}
    case O.OpsCMPLT{}: Some{l2i_cmplt(ar, xdt, ws)}
    case O.OpsCMPEQ{}: Some{l2i_cmpeq(ar, ws)}
    case O.OpsCMPNE{}: Some{l2i_cmpne(ar, ws)}
    case O.OpsXOR{}: Some{l2i_binop(ar, O.OpsXOR{}, ws)}
    case O.OpsOR{}: Some{l2i_binop(ar, O.OpsOR{}, ws)}
    case O.OpsAND{}: Some{l2i_binop(ar, O.OpsAND{}, ws)}
    case O.OpsWHERE{}: Some{l2i_where(ar, ws)}
    case O.OpsMAX{}: Some{l2i_max(ar, xdt, ws)}
    case O.OpsTRUNCDIV{}: Some{l2i_cdiv(True{}, ar, dt, xdt, zero, ws)}
    case O.OpsTRUNCMOD{}: Some{l2i_cdiv(False{}, ar, dt, xdt, zero, ws)}
    case _: None{}

def l2i(+ar: O.Arena, +op: O.Op, +dt: S.Dt, +xdt: S.Dt, +ws: List<&2, U32>) -> Maybe<&2, W2>:
  # `zero = UOp.const(0, dt)` at dtype.py:22, BEFORE the arity unpacking at
  +zero = dd_const.int(ar, H.i64_of_i32(0), dt)
  l2i.go(O.Found.ar(zero), O.Found.i(zero), op, dt, xdt, ws)

# `l2i_define` -- dtype.py:83-86. A DEFINES node becomes one with the 32-bit
def l2i_define.size2(m: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match m:
    case Some{n}: Some{U32.mul(n, 2)}
    case None{}: None{}


def l2i_define.arg(dt: S.Dt, +pa: O.ParamArg) -> O.Arg:
  O.AParam{O.ParamArg{O.ParamArg.slot(pa), dt,
    O.ParamArg.vmin_vmax(pa), O.ParamArg.name(pa),
    O.ParamArg.addrspace(pa), O.ParamArg.device(pa), O.ParamArg.volatile(pa),
    O.ParamArg.image(pa), O.ParamArg.buffer(pa), O.ParamArg.bind_on_realize(pa),
    O.ParamArg.val(pa), O.ParamArg.spec(pa)}}

def l2i_define.put(m: Maybe<&2, S.Dt>, +ar: O.Arena, +self: U32, +tag: O.Tag, +pa: O.ParamArg) -> Maybe<&2, O.Found>:
  match m:
    case None{}: None{}
    case Some{dt}: Some{O.UOp.new(ar, O.Node.op(O.Arena.node(ar, self)), Nil{}, l2i_define.arg(dt, pa), tag)}

def l2i_define.sel(alu: Bool, m: Maybe<&2, S.Dt>, +ar: O.Arena, +self: U32, +tag: O.Tag, +pa: O.ParamArg) -> Maybe<&2, O.Found>:
  match alu:
    case True{}: None{}
    case False{}: l2i_define.put(m, ar, self, tag, pa)


def l2i_define.isalu(a: S.Addr) -> Bool:
  match a:
    case S.Aalu{}: True{}
    case _: False{}

def l2i_define(+ar: O.Arena, +self: U32, +pa: O.ParamArg) -> Maybe<&2, O.Found>:
  l2i_define.sel(l2i_define.isalu(O.ParamArg.addrspace(pa)),
    l2i_dt(O.ParamArg.dtype(pa)), ar, self, O.Node.tag(O.Arena.node(ar, self)), pa)

# `rne` -- dtype.py:99, "round to nearest even" on a fixed-point word.
def dd_mask1(+k: U32) -> U32:
  U32.sub(T.tx_powi32(k), 1)

def dd_mask1.node(+ar: O.Arena, +k: U32) -> O.Found:
  dd_wk(ar, H.i64_of_i32(dd_mask1(k)))

def rne.go(+ar: O.Arena, +v: U32, +s: U32) -> O.Found:
  +a = T.tx_shr(ar, v, s)
  +sm = U32.sub(s, 1)
  +b = T.tx_shr(O.Found.ar(a), v, sm)
  +c = dd_band(O.Found.ar(b), O.Found.i(b), 1)
  # ⚠ `+d` ANDed WITH `1`. dtype.py:98 is `(v & ((1 << (s - 1)) - 1)).ne(0)`, so the mask
  +d = dd_band(O.Found.ar(c), v, dd_mask1(sm))
  +z = dd_wk(O.Found.ar(d), H.i64_of_i32(0))
  +e = dd_ne(O.Found.ar(z), O.Found.i(d), O.Found.i(z))
  +f = dd_band(O.Found.ar(e), O.Found.i(a), 1)
  +g = dd_or(O.Found.ar(f), O.Found.i(e), O.Found.i(f))
  +h = dd_and(O.Found.ar(g), O.Found.i(c), O.Found.i(g))
  dd_add(O.Found.ar(h), O.Found.i(a), O.Found.i(h))

# `f2f_clamp_max` -- the `mx` CONSTANT of `f2f_clamp` (dtype.py:131), factored

def rne.sel(zero: Bool, +ar: O.Arena, +v: U32, +s: U32) -> Maybe<&2, O.Found>:
  match zero:
    case True{}: None{}
    case False{}: Some{rne.go(ar, v, s)}

def rne(+ar: O.Arena, +v: U32, +s: U32) -> Maybe<&2, O.Found>:
  rne.sel(U32.is_zero(s), ar, v, s)

def f2f_clamp_max.put(+dt: S.Dt) -> Maybe<&2, F32>:
  +e = T.tx_finfo_e(dt)
  +m = T.tx_finfo_m(dt)
  # dtype.py:129-130 is TWO PREDICATES AND NOT ONE. `max_exp` is `(1 << e) - 1`
  +e4m = dd_is_e4m3(dt)
  +ocp = Bool.or(T.tx_is_fnuz(dt), e4m)
  +me = U32.sub(T.tx_powi32(e), Bool.pick(U32, ocp, 1, 2))
  +mm = U32.sub(T.tx_powi32(m), Bool.pick(U32, e4m, 2, 1))
  +num = U32.add(T.tx_powi32(m), mm)
  +ex = U32.sub(U32.sub(me, T.exponent_bias(dt)), m)
  +nn = U32.to_nat(num)
  Some{F32.mul(F32.from_nat(nn), F32.pow(2.0, F32.from_nat(U32.to_nat(ex))))}

# into `ConstFloat(-1.0)` at elementwise.py:31-32, and that value is exact in

def f2f_clamp_max.sel(small: Bool, +dt: S.Dt) -> Maybe<&2, F32>:
  match small:
    case True{}: f2f_clamp_max.put(dt)
    case False{}: None{}

def f2f_clamp_max(+dt: S.Dt) -> Maybe<&2, F32>:
  f2f_clamp_max.sel(U32.is_le(T.tx_finfo_m(dt), 23), dt)

def dd_wkf(+ar: O.Arena, +v: F32) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CFloat{v}}, O.TNone{})


def dd_inf() -> F32:
  F32.pow(10.0, F32.from_nat(40n))

# `f2f_clamp` -- dtype.py:127-134. The `mx` CONST is `val.const_like(...)` and

def f2f_clamp.sat(sat: Bool, +mx: O.Found, +inf: O.Found) -> O.Found:
  match sat:
    case True{}: mx
    case False{}: inf

# `f2f` -- dtype.py:101-125. THREE answers: widen, narrow, or `raise

def f2f_clamp.mx(mx: Maybe<&2, F32>, sat: Bool, +fr: S.Dt, +ar: O.Arena, +v: U32) -> Maybe<&2, O.Found>:
  match mx:
    case None{}: None{}
    case Some{f}:
      +mxc = dd_cf(ar, f, fr)
      +inf = dd_cf(O.Found.ar(mxc), dd_inf(), fr)
      +s = f2f_clamp.sat(sat, mxc, inf)
      +ne = dd_ne(O.Found.ar(s), v, v)
      +n1 = dd_wkf(O.Found.ar(ne), F32.neg(1.0))
      +nm = dd_mul(O.Found.ar(n1), O.Found.i(mxc), O.Found.i(n1))
      +lt = dd_lt1(O.Found.ar(nm), v, O.Found.i(nm))
      +ns = dd_mul(O.Found.ar(lt), O.Found.i(s), O.Found.i(n1))
      +in = dd_lt1(O.Found.ar(ns), O.Found.i(mxc), v)
      +iw = dd_where(O.Found.ar(in), O.Found.i(in), O.Found.i(s), v)
      +mw = dd_where(O.Found.ar(iw), O.Found.i(lt), O.Found.i(ns), O.Found.i(iw))
      Some{dd_where(O.Found.ar(mw), O.Found.i(ne), v, O.Found.i(mw))}

# `sat = mx if dt in dtypes.fp8s and sat else val.const_like(float('inf'))`

def f2f_clamp(+ar: O.Arena, +v: U32, +fr: S.Dt, +dt: S.Dt, +sat: Bool) -> Maybe<&2, O.Found>:
  f2f_clamp.mx(f2f_clamp_max(dt), sat, fr, ar, v)

def f2f.sel3(down: Bool) -> U32:
  match down:
    case True{}: 1
    case False{}: 2


def f2f.sel2(wide: Bool, down: Bool) -> U32:
  match wide:
    case True{}: 0
    case False{}: f2f.sel3(down)

def f2f.udt.of(m: Maybe<&2, S.Dt>, k: S.Dt) -> S.Dt:
  match m:
    case Some{d}: d
    case None{}: k

# ---- WIDENING: `sign, nosign`, `exp, norm`, `nan`, then one of two answers.

def f2f.udt(+to: S.Dt) -> S.Dt:
  f2f.udt.of(f2f_dt(to), S.uint32())

def f2f.qmask(+ar: O.Arena, +k: U32, +j: U32) -> O.Found:
  dd_wk(ar, H.i64_shl(H.i64_of_i32(dd_mask1(k)), U32.to_nat(j)))

# `qnan = shl(shl(1, te) - 1, tm) | shl(1, tm - 1)`, dtype.py:108. BOTH operands of that
def f2f.qnan.c(+ar: O.Arena, +k: U32, +j: U32) -> O.Found:
  +m = H.i64_shl(H.i64_of_i32(dd_mask1(k)), U32.to_nat(j))
  +o = H.i64_shl(H.i64_of_i32(1), U32.to_nat(U32.sub(j, 1)))
  dd_wk(ar, H.i64_or(m, o))

# `shl(shl(1, k) - 1, j)`, the `nan` pattern of dtype.py:106 and :120. `shl` is
def f2f.sign(+ar: O.Arena, +udt: S.Dt, +v: U32, +fs: U32, +ts: U32) -> O.Found:
  +s = dd_wk(ar, T.tx_powi(U32.sub(fs, 1)))
  +a = T.tx_alu2(O.Found.ar(s), O.OpsAND{}, v, O.Found.i(s))
  +c = P.dc_cast(O.Found.ar(a), O.Found.i(a), udt)
  T.tx_shl(O.Found.ar(c), O.Found.i(c), U32.sub(ts, fs))


def f2f.nosign(+ar: O.Arena, +udt: S.Dt, +v: U32, +fs: U32) -> O.Found:
  +a = dd_band(ar, v, dd_mask1(U32.sub(fs, 1)))
  P.dc_cast(O.Found.ar(a), O.Found.i(a), udt)


def f2f.norm(+ar: O.Arena, +ns: O.Found, +fm: U32, +tm: U32, +fr: S.Dt, +to: S.Dt) -> O.Found:
  +a = T.tx_shl(ar, O.Found.i(ns), U32.sub(tm, fm))
  +bf = dd_wk(O.Found.ar(a), H.i64_shl(H.i64_sub(H.i64_of_i32(T.exponent_bias(to)),
                                                H.i64_of_i32(T.exponent_bias(fr))),
                                     U32.to_nat(tm)))
  dd_add(O.Found.ar(bf), O.Found.i(a), O.Found.i(bf))


def f2f.qnan(+ar: O.Arena, +ns: O.Found, +fm: U32, +tm: U32, +te: U32) -> O.Found:
  +a = T.tx_shl(ar, O.Found.i(ns), U32.sub(tm, fm))
  +qm = f2f.qmask(O.Found.ar(a), te, tm)
  dd_or(O.Found.ar(qm), O.Found.i(a), O.Found.i(qm))


def f2f.fnuz(+ar: O.Arena, +ns: O.Found, +sg: O.Found, +ex: O.Found, +nm: O.Found, +te: U32, +tm: U32) -> O.Found:
  +z = dd_wk(ar, H.i64_of_i32(0))
  +a = dd_ne(O.Found.ar(z), O.Found.i(sg), O.Found.i(z))
  +b = dd_eq1(O.Found.ar(a), O.Found.i(ns), O.Found.i(z))
  +fn = dd_and(O.Found.ar(b), O.Found.i(a), O.Found.i(b))
  +q = f2f.qnan.c(O.Found.ar(fn), te, tm)
  +e = dd_eq1(O.Found.ar(q), O.Found.i(ex), O.Found.i(z))
  +w = dd_where(O.Found.ar(e), O.Found.i(e), O.Found.i(z), O.Found.i(nm))
  +s = dd_or(O.Found.ar(w), O.Found.i(sg), O.Found.i(w))
  dd_where(O.Found.ar(s), O.Found.i(fn), O.Found.i(q), O.Found.i(s))


def f2f.isnan(+ar: O.Arena, +ns: O.Found, +ex: O.Found, +fe: U32, +fm: U32, e4m3: Bool) -> O.Found:
  match e4m3:
    case True{}:
      +m = dd_mask1.node(ar, U32.add(fm, fe))
      dd_eq1(O.Found.ar(m), O.Found.i(ns), O.Found.i(m))
    case False{}:
      +m = dd_mask1.node(ar, fe)
      dd_eq1(O.Found.ar(m), O.Found.i(ex), O.Found.i(m))

def f2f.ocp(e4m3: Bool, +ar: O.Arena, +ns: O.Found, +sg: O.Found, +ex: O.Found, +nm: O.Found, +nn: O.Found, +fe: U32, +fm: U32) -> O.Found:
  +i = f2f.isnan(ar, ns, ex, fe, fm, e4m3)
  +z = dd_wk(O.Found.ar(i), H.i64_of_i32(0))
  +e = dd_eq1(O.Found.ar(z), O.Found.i(ex), O.Found.i(z))
  +iu = dd_where(O.Found.ar(e), O.Found.i(i), O.Found.i(nn), O.Found.i(nm))
  +w = dd_where(O.Found.ar(iu), O.Found.i(e), O.Found.i(z), O.Found.i(iu))
  dd_or(O.Found.ar(w), O.Found.i(sg), O.Found.i(w))

def f2f.up.tail(fnuz: Bool, e4m3: Bool, +ar: O.Arena, +ns: O.Found, +sg: O.Found, +ex: O.Found, +nm: O.Found, +nn: O.Found, +fe: U32, +fm: U32, +te: U32, +tm: U32) -> O.Found:
  match fnuz:
    case True{}: f2f.fnuz(ar, ns, sg, ex, nm, te, tm)
    case False{}: f2f.ocp(e4m3, ar, ns, sg, ex, nm, nn, fe, fm)

def f2f.up(+fe: U32, +fm: U32, +te: U32, +tm: U32, +ar: O.Arena, +v: U32, +fr: S.Dt, +to: S.Dt) -> O.Found:
  +udt = f2f.udt(to)
  +fs = S.Dt.bits(fr)
  +ts = S.Dt.bits(to)
  +sg = f2f.sign(ar, udt, v, fs, ts)
  +ns = f2f.nosign(O.Found.ar(sg), udt, v, fs)
  +ex = T.tx_shr(O.Found.ar(ns), O.Found.i(ns), fm)
  +nm = f2f.norm(O.Found.ar(ex), ns, fm, tm, fr, to)
  +nq = f2f.qnan(O.Found.ar(nm), ns, fm, tm, te)
  +w = f2f.up.tail(T.tx_is_fnuz(fr), dd_is_e4m3(fr), O.Found.ar(nq), ns, sg, ex, nm, nq, fe, fm, te, tm)
  T.tx_bitcast(O.Found.ar(w), O.Found.i(w), to)

def f2f.down.sign(+ar: O.Arena, +v: O.Found, +fs: U32, +ts: U32) -> O.Found:
  +a = T.tx_shr(ar, O.Found.i(v), U32.sub(fs, ts))
  +b = dd_wk(O.Found.ar(a), T.tx_powi(U32.sub(ts, 1)))
  T.tx_alu2(O.Found.ar(b), O.OpsAND{}, O.Found.i(a), O.Found.i(b))


def f2f.down.nosign(+ar: O.Arena, +v: O.Found, +fs: U32) -> O.Found:
  dd_band(ar, O.Found.i(v), dd_mask1(U32.sub(fs, 1)))

# arguments Python ints (transcendental.py:20), so the whole offset is one CONST and the
def f2f.down.norm.put(+tudt: S.Dt, +ar: O.Arena, +xi: U32, +fr: S.Dt, +to: S.Dt) -> O.Found:
  +k = dd_wk(ar, H.i64_shl(H.i64_sub(H.i64_of_i32(T.exponent_bias(fr)), H.i64_of_i32(T.exponent_bias(to))),
                           U32.to_nat(T.tx_finfo_m(to))))
  +d = P.dc_sub(O.Found.ar(k), xi, O.Found.i(k))
  P.dc_cast(O.Found.ar(d), O.Found.i(d), tudt)

def f2f.down.norm.g(r: Maybe<&2, O.Found>, +tudt: S.Dt, +ar: O.Arena, +fr: S.Dt, +to: S.Dt) -> O.Found:
  match r:
    case Some{O.Found{+xa, +xi}}: f2f.down.norm.put(tudt, xa, xi, fr, to)
    case None{}: dd_const.int(ar, H.i64_of_i32(0), tudt)


def f2f.down.norm(+ar: O.Arena, +ns: O.Found, +fm: U32, +tm: U32, +fr: S.Dt, +to: S.Dt) -> O.Found:
  f2f.down.norm.g(rne(ar, O.Found.i(ns), U32.sub(fm, tm)), f2f.udt(to), ar, fr, to)

def f2f.down.uf(+ar: O.Arena, +v: O.Found, +fm: U32, +fe: U32, +fr: S.Dt, +to: S.Dt) -> O.Found:
  +a = T.tx_shr(ar, O.Found.i(v), fm)
  +b = dd_band(O.Found.ar(a), O.Found.i(a), dd_mask1(fe))
  +c = dd_wk(O.Found.ar(b), H.i64_of_i32(U32.add(U32.sub(T.exponent_bias(fr), T.exponent_bias(to)), 1)))
  dd_lt1(O.Found.ar(c), O.Found.i(b), O.Found.i(c))

def f2f.down.m1(+ar: O.Arena, +tm: U32) -> O.Found:
  dd_mask1.node(ar, tm)

def f2f.down.m2(+ar: O.Arena, +ns: O.Found, +fm: U32, +tm: U32) -> O.Found:
  +a = T.tx_shr(ar, O.Found.i(ns), U32.sub(fm, tm))
  dd_band(O.Found.ar(a), O.Found.i(a), dd_mask1(tm))

# `(sign | nan_mantissa | shl(shl(1, te) - 1, tm)).cast(f2f_dt[to])`

def f2f.down.mant(+ar: O.Arena, +ns: O.Found, +fm: U32, +tm: U32, e4m3: Bool) -> O.Found:
  match e4m3:
    case True{}: f2f.down.m1(ar, tm)
    case False{}: f2f.down.m2(ar, ns, fm, tm)

def f2f.down.npat(+ar: O.Arena, +sg: O.Found, +nm: O.Found, +te: U32, +tm: U32, +to: S.Dt) -> O.Found:
  +tudt = f2f.udt(to)
  +a = dd_or(ar, O.Found.i(sg), O.Found.i(nm))
  +qm = f2f.qmask(O.Found.ar(a), te, tm)
  +c = dd_or(O.Found.ar(qm), O.Found.i(a), O.Found.i(qm))
  P.dc_cast(O.Found.ar(c), O.Found.i(c), tudt)

def f2f.down.isnan(+ar: O.Arena, +v: O.Found, +fm: U32, +fe: U32) -> O.Found:
  +a = T.tx_shr(ar, O.Found.i(v), fm)
  +mc = dd_mask1.node(O.Found.ar(a), fe)
  +b = dd_band(O.Found.ar(mc), O.Found.i(a), dd_mask1(fe))
  dd_eq1(O.Found.ar(b), O.Found.i(b), O.Found.i(mc))

# `sign.cast(f2f_dt[to]) | norm`, which the fnuz return wraps.

def f2f.down.inner(+ar: O.Arena, +sg: O.Found, +nr: O.Found, +to: S.Dt) -> O.Found:
  +c = P.dc_cast(ar, O.Found.i(sg), f2f.udt(to))
  dd_or(O.Found.ar(c), O.Found.i(c), O.Found.i(nr))

def f2f.down.fnuz(+ar: O.Arena, +sg: O.Found, +nr: O.Found, +uf: O.Found, +ii: O.Found, +ts: U32, +to: S.Dt) -> O.Found:
  +k = dd_wk(ar, T.tx_powi(U32.sub(ts, 1)))
  +in = f2f.down.inner(O.Found.ar(k), sg, nr, to)
  +z = dd_wk(O.Found.ar(in), H.i64_of_i32(0))
  +w = dd_where(O.Found.ar(z), O.Found.i(uf), O.Found.i(z), O.Found.i(in))
  dd_where(O.Found.ar(w), O.Found.i(ii), O.Found.i(k), O.Found.i(w))

def f2f.down.ocp(+ar: O.Arena, +sg: O.Found, +nr: O.Found, +uf: O.Found, +ii: O.Found, +nm: O.Found, +to: S.Dt) -> O.Found:
  +c = P.dc_cast(ar, O.Found.i(sg), f2f.udt(to))
  +z = dd_wk(O.Found.ar(c), H.i64_of_i32(0))
  # ⚠ `O.Found.ar(c)` IS ONE NODE STALE: `dd_wk` grew it into `z`.
  +w = dd_where(O.Found.ar(z), O.Found.i(uf), O.Found.i(z), O.Found.i(nr))
  +o = dd_or(O.Found.ar(w), O.Found.i(c), O.Found.i(w))
  dd_where(O.Found.ar(o), O.Found.i(ii), O.Found.i(nm), O.Found.i(o))

# THE THREE PATTERN TABLES -- dtype.py:148, :181 and :218. They are

def f2f.down.tail(fnuz: Bool, +ar: O.Arena, +sg: O.Found, +nr: O.Found, +uf: O.Found, +ii: O.Found, +nm: O.Found, +ts: U32, +to: S.Dt) -> O.Found:
  match fnuz:
    case True{}: f2f.down.fnuz(ar, sg, nr, uf, ii, ts, to)
    case False{}: f2f.down.ocp(ar, sg, nr, uf, ii, nm, to)

def f2f.narrow(+v: O.Found, +udt: S.Dt, +fe: U32, +fm: U32, +te: U32, +tm: U32, +ar: O.Arena, +fr: S.Dt, +to: S.Dt) -> O.Found:
  +fs = S.Dt.bits(fr)
  +ts = S.Dt.bits(to)
  +sg = f2f.down.sign(O.Found.ar(v), v, fs, ts)
  +ns = f2f.down.nosign(O.Found.ar(sg), v, fs)
  +nr = f2f.down.norm(O.Found.ar(ns), ns, fm, tm, fr, to)
  +uf = f2f.down.uf(O.Found.ar(nr), v, fm, fe, fr, to)
  +nm = f2f.down.mant(O.Found.ar(uf), ns, fm, tm, dd_is_e4m3(to))
  +nn = f2f.down.npat(O.Found.ar(nm), sg, nm, te, tm, to)
  +ii = f2f.down.isnan(O.Found.ar(nn), v, fm, fe)
  f2f.down.tail(T.tx_is_fnuz(to), O.Found.ar(ii), sg, nr, uf, ii, nm, ts, to)

def f2f.clamped.put(+udt: S.Dt, +fe: U32, +fm: U32, +te: U32, +tm: U32, +ca: O.Arena, +ci: U32, +fr: S.Dt, +to: S.Dt) -> Maybe<&2, O.Found>:
  +bc = T.tx_bitcast(ca, ci, udt)
  Some{f2f.narrow(bc, udt, fe, fm, te, tm, O.Found.ar(bc), fr, to)}

def f2f.clamped(m: Maybe<&2, O.Found>, +udt: S.Dt, +fe: U32, +fm: U32, +te: U32, +tm: U32, +fr: S.Dt, +to: S.Dt) -> Maybe<&2, O.Found>:
  match m:
    case None{}: None{}
    case Some{O.Found{+ca, +ci}}: f2f.clamped.put(udt, fe, fm, te, tm, ca, ci, fr, to)


def f2f.down.has(mx: Maybe<&2, F32>, sat: Bool, +fe: U32, +fm: U32, +te: U32, +tm: U32, +ar: O.Arena, +v: U32, +fr: S.Dt, +to: S.Dt) -> Maybe<&2, O.Found>:
  match mx:
    case None{}: None{}
    case Some{+m}:
      +bc = T.tx_bitcast(ar, v, fr)
      f2f.clamped(f2f_clamp(O.Found.ar(bc), O.Found.i(bc), fr, to, dd_is_fp8(to)), f2f.udt(fr), fe, fm, te, tm, fr, to)

def f2f.down(sat: Bool, +fe: U32, +fm: U32, +te: U32, +tm: U32, +ar: O.Arena, +v: U32, +fr: S.Dt, +to: S.Dt) -> Maybe<&2, O.Found>:
  f2f.down.has(f2f_clamp_max(to), sat, fe, fm, te, tm, ar, v, fr, to)

def f2f.sel(sel: U32, +fe: U32, +fm: U32, +te: U32, +tm: U32, +ar: O.Arena, +v: U32, +fr: S.Dt, +to: S.Dt, +sat: Bool) -> Maybe<&2, O.Found>:
  match sel:
    case 0: Some{f2f.up(fe, fm, te, tm, ar, v, fr, to)}
    case 1: f2f.down(sat, fe, fm, te, tm, ar, v, fr, to)
    case _: None{}

def f2f(+ar: O.Arena, +v: U32, +fr: S.Dt, +to: S.Dt, +sat: Bool) -> Maybe<&2, O.Found>:
  +fe = T.tx_finfo_e(fr)
  +fm = T.tx_finfo_m(fr)
  +te = T.tx_finfo_e(to)
  +tm = T.tx_finfo_m(to)
  +wide = Bool.and(U32.is_le(fe, te), U32.is_lt(fm, tm))
  +down = Bool.and(U32.is_ge(fe, te), U32.is_gt(fm, tm))
  f2f.sel(f2f.sel2(wide, down), fe, fm, te, tm, ar, v, fr, to, sat)


def dd_ops.cmp() -> List<&2, O.Op>:
  [O.OpsCMPEQ{}, O.OpsCMPLT{}, O.OpsCMPNE{}]

# catch-all ARM at dtype.py:173, and the only set that is a DIFFERENCE, so it

def dd_ops.alu11() -> List<&2, O.Op>:
  [O.OpsADD{}, O.OpsAND{}, O.OpsBITCAST{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsEXP2{}, O.OpsFDIV{}, O.OpsDIV{},
   O.OpsMOD{}, O.OpsLOG2{}, O.OpsMAX{}, O.OpsMUL{}, O.OpsMULACC{}, O.OpsNEG{}, O.OpsOR{}, O.OpsPOW{},
   O.OpsRECIP{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsSUB{}, O.OpsTHREEFRY{}, O.OpsTRUNC{}, O.OpsXOR{}]

def dd_ops.alu() -> List<&2, O.Op>:
  [O.OpsADD{}, O.OpsAND{}, O.OpsBITCAST{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsCMPEQ{}, O.OpsCMPLT{}, O.OpsCMPNE{},
   O.OpsEXP2{}, O.OpsFDIV{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsINDEX{}, O.OpsLOG2{}, O.OpsMAX{}, O.OpsMUL{},
   O.OpsMULACC{}, O.OpsNEG{}, O.OpsOR{}, O.OpsPOW{}, O.OpsRECIP{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsSIN{},
   O.OpsSQRT{}, O.OpsSTACK{}, O.OpsSUB{}, O.OpsTHREEFRY{}, O.OpsTRUNC{}, O.OpsWHERE{}, O.OpsXOR{}]

def dd_ops.all() -> List<&2, O.Op>:
  [O.OpsADD{}, O.OpsAFTER{}, O.OpsALLOC{}, O.OpsALLREDUCE{}, O.OpsAND{}, O.OpsBACKEDGE{}, O.OpsBARRIER{},
   O.OpsBINARY{}, O.OpsBITCAST{}, O.OpsBUFFER{}, O.OpsCALL{}, O.OpsCAST{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsCMPEQ{},
   O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCONST{}, O.OpsCONTIGUOUS_BACKWARD{}, O.OpsCOPY{},
   O.OpsDETACH{}, O.OpsEND{}, O.OpsENDIF{}, O.OpsEXP2{}, O.OpsEXPAND{}, O.OpsEXTERN{}, O.OpsFDIV{},
   O.OpsDIV{}, O.OpsMOD{}, O.OpsGETADDR{}, O.OpsIF{}, O.OpsINDEX{},
   O.OpsLINEAR{}, O.OpsLOAD{}, O.OpsLOG2{}, O.OpsMAX{}, O.OpsMSELECT{}, O.OpsMSTACK{}, O.OpsMUL{},
   O.OpsMULACC{}, O.OpsNATIVE{}, O.OpsNEG{}, O.OpsNOOP{}, O.OpsOR{}, O.OpsPAD{}, O.OpsPARAM{}, O.OpsPERMUTE{}, O.OpsPOW{},
   O.OpsPROGRAM{}, O.OpsPYLITERAL{}, O.OpsRANGE{}, O.OpsRECIP{}, O.OpsREDUCE{}, O.OpsREFPARAM{},
   O.OpsRESHAPE{},
   O.OpsREWRITE_ERROR{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsSHRINK{}, O.OpsSIN{}, O.OpsSINK{}, O.OpsSOURCE{},
   O.OpsSPECIAL{}, O.OpsSQRT{}, O.OpsSTACK{}, O.OpsSTAGE{}, O.OpsSTORE{}, O.OpsSUB{}, O.OpsTHREEFRY{},
   O.OpsTRUNC{}, O.OpsUNSHARD{}, O.OpsWHERE{}, O.OpsWMMA{}, O.OpsXOR{}]

def pm_long_decomp() -> O.PMEntrys:
  O.PMEntrys{[
    # 150  GroupOp.All, any dtype
    O.PMEntry{0,  dd_ops.all(), Nil{}},
    # 151  GroupOp.Defines at a long dtype
    O.PMEntry{1,  [O.OpsALLOC{}, O.OpsBINARY{}, O.OpsBUFFER{}, O.OpsPARAM{}, O.OpsREFPARAM{}], Nil{}},
    # 152  INDEX at a long dtype
    O.PMEntry{2,  [O.OpsINDEX{}], Nil{}},
    # 154  STORE of an index at a long dtype
    O.PMEntry{3,  [O.OpsSTORE{}], Nil{}},
    # 157  a Comparison over long-dtype operands
    O.PMEntry{4,  dd_ops.cmp(), Nil{}},
    # 159  CAST from a long word
    O.PMEntry{5,  [O.OpsCAST{}], Nil{}},
    # 162  CAST of a CONST, rejected on CONST -- the ONLY entry with a reject
    O.PMEntry{6,  [O.OpsCAST{}], [O.OpsCONST{}]},
    # 164  CAST from a long word, long target
    O.PMEntry{7,  [O.OpsCAST{}], Nil{}},
    # 166  CAST into a long from anywhere
    O.PMEntry{8,  [O.OpsCAST{}], Nil{}},
    # 168  SHL / SHR at a long dtype
    O.PMEntry{9,  [O.OpsSHL{}, O.OpsSHR{}], Nil{}},
    # 170  WHERE at a long dtype
    O.PMEntry{10, [O.OpsWHERE{}], Nil{}},
    # 173  ALU minus Comparison minus SHL/SHR/WHERE, plus BITCAST
    O.PMEntry{11, dd_ops.alu11(), Nil{}},
    # 176  LOAD at a long dtype
    O.PMEntry{12, [O.OpsLOAD{}], Nil{}}]}

def pm_float_decomp() -> O.PMEntrys:
  O.PMEntrys{[
    # 182  GroupOp.Defines at a float dtype
    O.PMEntry{0,  [O.OpsALLOC{}, O.OpsBUFFER{}, O.OpsPARAM{}], Nil{}},
    # 185  INDEX / SHRINK over a converted node
    O.PMEntry{1,  [O.OpsINDEX{}, O.OpsSHRINK{}], Nil{}},
    # 188  LOAD at a float dtype
    O.PMEntry{2,  [O.OpsLOAD{}], Nil{}},
    # 190  BITCAST over a LOAD, rejected on LOAD
    O.PMEntry{3,  [O.OpsBITCAST{}], [O.OpsLOAD{}]},
    # 193  BITCAST from a float
    O.PMEntry{4,  [O.OpsBITCAST{}], Nil{}},
    # 196  BITCAST to a float
    O.PMEntry{5,  [O.OpsBITCAST{}], Nil{}},
    # 198  CAST to a float
    O.PMEntry{6,  [O.OpsCAST{}], Nil{}},
    # 200  ALU, plus STACK and INDEX
    O.PMEntry{7,  dd_ops.alu(), Nil{}},
    # 202  STORE of a converted value
    O.PMEntry{8,  [O.OpsSTORE{}], [O.OpsBITCAST{}]},
    # 204  STORE of a float value
    O.PMEntry{9,  [O.OpsSTORE{}], Nil{}}]}

def pm_dtype_decomps() -> O.PMEntrys:
  O.PMEntrys{[
    # 220  GroupOp.All restricted by DTYPE
    O.PMEntry{0,  dd_ops.all(), Nil{}},
    # 223  the SINK that runs the whole pass
    O.PMEntry{1,  [O.OpsSINK{}], Nil{}}]}


def graph_rewrite.wall(x: U32) -> Maybe<&2, U32>:
  None{}

# `split_l2i` -- dtype.py:88-92. Both word halves of a node ask for the same

def graph_rewrite(x: U32, pm: O.PMEntrys, ctx: U32, bottom_up: Bool) -> Maybe<&2, U32>:
  graph_rewrite.wall(x)

def split_l2i(ctx: U32, op: O.Op, dt: S.Dt, ws: List<&2, U32>) -> Maybe<&2, W2>:
  None{}

# `l2i_rewrite_idx` -- dtype.py:94

def l2i_rewrite_idx(ctx: U32, idx: U32) -> Maybe<&2, U32>:
  graph_rewrite(idx, pm_long_decomp(), 0, True{})

# `f2f_load` -- dtype.py:136-139. `x.max_numel()` picks the single-value arm or

def f2f_load(x: U32, fr: S.Dt, to: S.Dt) -> Maybe<&2, U32>:
  graph_rewrite(x, pm_float_decomp(), 0, True{})

# `f2f_store` -- dtype.py:141-143

def f2f_store(st: U32, idx: U32, val: U32, fr: S.Dt, to: S.Dt) -> Maybe<&2, U32>:
  graph_rewrite(st, pm_float_decomp(), 0, True{})

# `f2f_rewrite` -- dtype.py:145

def f2f_rewrite(ctx: U32, x: U32) -> Maybe<&2, U32>:
  graph_rewrite(x, pm_float_decomp(), 0, True{})

# THE TABLE IS IN `.agents/slop/tables/codegen-decomp-dtype-2159.md` -- `do_dtype_decomps` -- dtype.py:208-216. The one thing here that is NOT the

def do_dtype_decomps.pmf(isfl: Bool, fr: S.Dt, c: U32) -> O.PMEntrys:
  match isfl:
    case True{}: pm_float_decomp()
    case False{}: pm_long_decomp()

def do_dtype_decomps(sink: U32, ctx: U32) -> Maybe<&2, U32>:
  graph_rewrite(sink, do_dtype_decomps.pmf(False{}, S.uint32(), 0), 0, True{})


def dd_cval.go(neg: Bool, +lo: U32, +hi: U32) -> String:
  match neg:
    case True{}: String.concat(["C(-", U32.show(U32.sub(0, lo)), ")"])
    case False{}: String.concat(["C(", Bool.pick(String, U32.is_zero(hi), U32.show(lo),
      String.concat([U32.show(hi), ":", U32.show(lo)])), ")"])

def dd_cval(i: H.I64) -> String:
  match i:
    case H.I64{+hi, +lo}: dd_cval.go(H.i32_is_neg(hi), lo, hi)

def dd_lab.name(m: Maybe<&2, String>, +k: String) -> String:
  match m:
    case Some{+s}: String.concat(["P", s])
    case None{}: k

def dd_lab.node(+op: O.Op, +arg: O.Arg) -> String:
  match arg:
    case O.AParam{+pa}: dd_lab.name(O.ParamArg.name(pa), P.dc_opname(op))
    case O.APy{O.CInt{i}}: dd_cval(i)
    case O.APy{O.CFloat{f}}: String.concat(["F(", U32.show(F32.bits(f)), ")"])
    case O.APy{O.CBool{+b}}: dd_cval(H.i64_of_i32(Bool.pick(U32, b, 1, 0)))
    case _: P.dc_opname(op)

def dd_lab.nd(nd: O.Node) -> String:
  match nd:
    case O.Node{+op, +src, +arg, +tag, _, _}: dd_lab.node(op, arg)

def dd_lab(ar: O.Arena, u: U32) -> String:
  dd_lab.nd(O.Arena.node(ar, u))

def dd_sfx1.go(+ar: O.Arena, +u: U32, wide: Bool) -> String:
  match wide:
    case True{}: String.concat([dd_lab(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ",",
                                dd_lab(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ",",
                                dd_lab(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(2)), 0))])
    case False{}: String.concat([dd_lab(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ",",
                                 dd_lab(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))])

def dd_sfx1.put(+ar: O.Arena, +u: U32, k: U32) -> String:
  match k:
    case 0: dd_lab(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))
    case 2: dd_sfx1.go(ar, u, True{})
    case _: dd_sfx1.go(ar, u, False{})

def dd_sh1.go(+ar: O.Arena, +u: U32, leaf: Bool) -> String:
  match leaf:
    case True{}: dd_lab(ar, u)
    case False{}: String.concat([dd_lab(ar, u), "(", dd_sfx1.put(ar, u,
                                 U32.sub(U32.min(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u)))), 3), 1)), ")"])

def dd_sh1(+ar: O.Arena, +u: U32) -> String:
  dd_sh1.go(ar, u, U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))))

def dd_sfx2.put(+ar: O.Arena, +u: U32, k: U32) -> String:
  match k:
    case 0: dd_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))
    case 2: String.concat([dd_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ",",
                           dd_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ",",
                           dd_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(2)), 0))])
    case _: String.concat([dd_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ",",
                           dd_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))])

def dd_tree.go(+ar: O.Arena, +u: U32, leaf: Bool) -> String:
  match leaf:
    case True{}: dd_lab(ar, u)
    case False{}: String.concat([dd_lab(ar, u), "(", dd_sfx2.put(ar, u,
                                  U32.sub(U32.min(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u)))), 3), 1)), ")"])

def dd_tree(+ar: O.Arena, +u: U32) -> String:
  dd_tree.go(ar, u, U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))))

def dd_fuel(+ar: O.Arena) -> Nat:
  U32.to_nat(U32.add(U32.shln(O.Arena.n(ar), 5n), 64))

def dd_join.add(first: Bool, +acc: String, +s: String) -> String:
  match first:
    case True{}: s
    case False{}: String.concat([acc, ",", s])

def dd_join.dash(first: Bool, acc: String) -> String:
  match first:
    case True{}: "-"
    case False{}: acc

def dd_sig1(+ar: O.Arena, +u: U32) -> String:
  String.concat([P.dc_opname(O.Node.op(O.Arena.node(ar, u))), "/", U32.show(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u)))))])

#     `dtype.py:22`'s `zero = UOp.const(0, dt)` is interned by `ucache` the first

def dd_rs.cat(h: U32, st: List<&2, U32>) -> List<&2, U32>:
  h <> st

def dd_rs.push(f: Nat, srcs: List<&2, U32>, st: List<&2, U32>) -> List<&2, U32>:
  match f:
    case 0n: st
    case 1n+q:
      match srcs:
        case Nil{}: st
        case s <> t: dd_rs.cat(s, dd_rs.push(q, t, st))

def dd_rs.has(f: Nat, xs: List<&2, U32>, +u: U32) -> Bool:
  match f:
    case 0n: False{}
    case 1n+q:
      match xs:
        case Nil{}: False{}
        case h <> t:
          r = dd_rs.has(q, t, u)
          Bool.or(U32.is_eq(h, u), r)

def dd_rs.add(nat: Bool, u: U32, xs: List<&2, U32>) -> List<&2, U32>:
  match nat:
    case True{}: dd_rs.cat(u, xs)
    case False{}: xs

def dd_seen(ar: O.Arena) -> Nat:
  U32.to_nat(O.Arena.n(ar))

def dd_rs.more(nat: Bool, +ar: O.Arena, +u: U32, st: List<&2, U32>) -> List<&2, U32>:
  match nat:
    case True{}: dd_rs.push(U32.to_nat(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))), O.Node.src(O.Arena.node(ar, u)), st)
    case False{}: st

def dd_rs.go(f: Nat, +ar: O.Arena, +st: List<&2, U32>, +seen: List<&2, U32>) -> List<&2, U32>:
  match f:
    case 0n: seen
    case 1n+q:
      match st:
        case Nil{}: seen
        case +u <> rest:
          st2 = dd_rs.more(Bool.not(dd_rs.has(dd_seen(ar), seen, u)), ar, u, rest)
          sn = dd_rs.add(Bool.not(dd_rs.has(dd_seen(ar), seen, u)), u, seen)
          dd_rs.go(q, ar, st2, sn)

def dd_cone(n: Nat, +ar: O.Arena, +roots: List<&2, U32>) -> List<&2, U32>:
  List.reverse(&2, U32, dd_rs.go(n, ar, roots, Nil{}))

def dd_esig(+ar: O.Arena, f: Nat, +xs: List<&2, U32>, +first: Bool, +acc: String) -> String:
  match f:
    case 0n: acc
    case 1n+q:
      match xs:
        case Nil{}: acc
        case u <> t:
          s = dd_join.add(first, acc, dd_sig1(ar, u))
          dd_esig(ar, q, t, False{}, s)


def dd_ck.arg(+arg: O.Arg) -> Bool:
  match arg:
    case O.APy{O.CInt{i}}: True{}
    case O.APy{O.CFloat{f}}: True{}
    case O.APy{O.CBool{+b}}: True{}
    case _: False{}

def dd_ck(+ar: O.Arena, +u: U32) -> Bool:
  dd_ck.arg(O.Node.arg(O.Arena.node(ar, u)))

def dd_join.ck(first: Bool, k: Bool, +acc: String, +s: String) -> String:
  match k:
    case True{}: dd_join.add(first, acc, s)
    case False{}: acc


def dd_eck(+ar: O.Arena, f: Nat, +xs: List<&2, U32>, +first: Bool, +acc: String) -> String:
  match f:
    case 0n: dd_join.dash(first, acc)
    case 1n+q:
      match xs:
        case Nil{}: dd_join.dash(first, acc)
        case u <> t:
          +k = dd_ck(ar, u)
          nf = Bool.and(first, Bool.not(k))
          s = dd_join.ck(first, k, acc, dd_lab(ar, u))
          dd_eck(ar, q, t, nf, s)


type Ga is Data:
  Ga{ar: O.Arena, n: U32, s: String, ps: List<&2, U32>, w: List<&2, U32>, z: U32, o: U32}

def Ga.ar(ga: Ga) -> O.Arena:
  match ga:
    case Ga{ar, n, s, ps, w, z, o}: ar

def Ga.n(ga: Ga) -> U32:
  match ga:
    case Ga{ar, n, s, ps, w, z, o}: n

def Ga.s(ga: Ga) -> String:
  match ga:
    case Ga{ar, n, s, ps, w, z, o}: s

def Ga.ps(ga: Ga) -> List<&2, U32>:
  match ga:
    case Ga{ar, n, s, ps, w, z, o}: ps

def Ga.w(ga: Ga, k: Nat) -> U32:
  match ga:
    case Ga{ar, n, s, ps, +w, z, o}: nth(w, k)

def Ga.z(ga: Ga) -> U32:
  match ga:
    case Ga{ar, n, s, ps, w, z, o}: z

def Ga.o(ga: Ga) -> U32:
  match ga:
    case Ga{ar, n, s, ps, w, z, o}: o

def Ga.bare(ga: Ga, ar: O.Arena, n: U32, s: String) -> Ga:
  match ga:
    case Ga{a, _, t, ps, w, z, o}: Ga{ar, n, s, ps, w, z, o}

def Ga.mark(ga: Ga) -> Ga:
  match ga:
    case Ga{+ar, n, s, ps, w, z, o}:
      +k = O.Arena.n(ar)
      Ga{ar, k, s, ps, w, z, o}

def Ga.acc(ga: Ga, ar: O.Arena, n: U32, s: String) -> Ga:
  match ga:
    case Ga{a, _, t, ps, w, z, o}: Ga{ar, n, String.concat([t, s]), ps, w, z, o}

# (`NotImplementedError`, dtype.py:81). An arm this file does not build names
def dd_ref(ar: O.Arena, from: U32, to: U32, +nm: String) -> String:
  String.concat([nm, "=refused:", "NotImplementedError", "\n", nm, "n=", U32.show(U32.sub(to, from)), "\n"])

def dd_gap(ar: O.Arena, from: U32, to: U32, +nm: String) -> String:
  String.concat([nm, "=refused:", "unported", "\n", nm, "n=", U32.show(U32.sub(to, from)), "\n"])

def rows.body(+nm: String, ok: Bool, +u: U32, +ar: O.Arena, +from: U32, +to: U32) -> String:
  match ok:
    case True{}:
      +f = dd_fuel(ar)
      +c = dd_cone(f, ar, [u])
      String.concat([nm, "=", dd_tree(ar, u), "\n", nm, "n=", U32.show(U32.sub(to, from)),
                     "\n", nm, "sig=", dd_esig(ar, f, c, True{}, ""),
                     "\n", nm, "k=", dd_eck(ar, f, c, True{}, ""), "\n"])
    case False{}: dd_ref(ar, from, to, nm)

def rows.put(+nm: String, ok: Bool, u: U32, +ar: O.Arena, +from: U32) -> String:
  rows.body(nm, ok, u, ar, from, O.Arena.n(ar))


def dd_par(+ar: O.Arena, +nm: String, +dt: S.Dt) -> O.Found:
  O.UOp.new(ar, O.OpsPARAM{}, Nil{}, O.AParam{O.ParamArg{0, dt,
    Some{O.PyRange{H.i64_of_i32(0), H.i64_of_i32(0)}}, Some{nm}, S.Aalu{}, None{},
    False{}, None{}, None{}, False{}, None{}, None{}}}, O.TNone{})

def dd_pool.go(n: Nat, +ar: O.Arena, +nm: String, +dt: S.Dt, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p:
      +k = U32.from_nat(List.length(&2, U32, acc))
      +nm2 = String.concat([nm, U32.show(k)])
      +f = dd_par(ar, nm2, dt)
      dd_pool.go(p, O.Found.ar(f), nm, dt, List.append(&2, U32, acc, [O.Found.i(f)]))

def dd_pool5(+ar: O.Arena, +nm: String, +dt: S.Dt) -> List<&2, U32>:
  dd_pool.go(5n, ar, nm, dt, Nil{})

# `WORD`: one word per `f2f_dt` VALUE, so u8 stands for all four fp8 layouts.
def dd_words(+ar: O.Arena) -> List<&2, U32>:
  +a = dd_par(ar, "w", S.uint8())
  +b = dd_par(O.Found.ar(a), "w", S.uint16())
  +c = dd_par(O.Found.ar(b), "w", S.uint32())
  +d = dd_par(O.Found.ar(c), "w", S.uint64())
  [O.Found.i(a), O.Found.i(b), O.Found.i(c), O.Found.i(d)]


type Nd is Data:
  Nd{ar: O.Arena, ns: List<&2, U32>}

def Nd.ar(nd: Nd) -> O.Arena:
  match nd:
    case Nd{ar, ns}: ar

def Nd.ns(nd: Nd) -> List<&2, U32>:
  match nd:
    case Nd{ar, ns}: ns

def dd_wpool.slot(k: U32) -> U32:
  U32.div(U32.sub(k, 4), 5)

def dd_wpool.words1(k: U32) -> S.Dt:
  match k:
    case 0: S.uint8()
    case 1: S.uint16()
    case 2: S.uint32()
    case _: S.uint64()

def dd_wpool.pool1(slot: U32) -> S.Dt:
  match slot:
    case 0: S.int32()
    case 1: S.uint32()
    case 2: S.boolean()
    case _: S.single()

def dd_wpool.pname(slot: U32) -> String:
  match slot:
    case 0: "i32"
    case 1: "u32"
    case 2: "bool"
    case _: "f32"

def dd_wpool.isw(k: U32) -> Bool:
  U32.is_lt(k, 4)

def dd_wpool.name(slot: U32, k: U32) -> String:
  String.concat([dd_wpool.pname(slot), U32.show(U32.mod(U32.sub(k, 4), 5))])

def dd_wpool.node(+ar: O.Arena, isw: Bool, +slot: U32, +k: U32) -> O.Found:
  match isw:
    case True{}: dd_par(ar, "w", dd_wpool.words1(k))
    case False{}: dd_par(ar, dd_wpool.name(slot, k), dd_wpool.pool1(slot))

def dd_wpool.go(n: Nat, +ar: O.Arena, +ns: List<&2, U32>, isw: Bool, +slot: U32, +k: U32) -> Nd:
  match n:
    case 0n: Nd{ar, ns}
    case 1n+p:
      +k2 = U32.add(k, 1)
      +f = dd_wpool.node(ar, isw, slot, k)
      dd_wpool.go(p, O.Found.ar(f), List.append(&2, U32, ns, [O.Found.i(f)]),
                  dd_wpool.isw(k2), dd_wpool.slot(k2), k2)

def dd_wpool.step(n: Nat, +ar: O.Arena, +ns: List<&2, U32>, +slot: U32, +k: U32) -> Nd:
  dd_wpool.go(n, ar, ns, U32.is_lt(k, 4), slot, k)

def Ga.pool(ga: Ga, k: Nat) -> U32:
  match ga:
    case Ga{+ar, n, s, +ps, +w, z, o}: nth(w, k)

def Ga.word(ga: Ga, k: Nat) -> U32:
  Ga.pool(ga, k)

# THE ROWS. One def per fixture family, each a PURE fold over the text.

def dd_dtb.nm(k: S.Dt) -> String:
  match k:
    case S.Dt{pri, bits, cls, +nm}: nm

def dd_dtb.maybe(key: S.Dt, d: Maybe<&2, S.Dt>) -> String:
  match d:
    case Some{+t}: String.concat([dd_dtb.nm(key), "->", dd_dtb.nm(t)])
    case None{}: "none"

def dd_dtb.to(key: S.Dt, m: Maybe<&2, S.Dt>) -> String:
  dd_dtb.maybe(key, m)


def dd_l2i.row(nm: String, +k: S.Dt) -> String:
  String.concat([nm, "=", dd_dtb.to(k, l2i_dt(k)), "\n"])

def dd_f2f.row(nm: String, +k: S.Dt) -> String:
  String.concat([nm, "=", dd_dtb.to(k, f2f_dt(k)), "\n"])

def dd_text.head() -> String:
  String.concat([dd_l2i.row("l2idt0", S.int64()), dd_l2i.row("l2idt1", S.uint64()),
    dd_f2f.row("f2fdt0", S.fp8e4m3()), dd_f2f.row("f2fdt1", S.fp8e5m2()),
    dd_f2f.row("f2fdt2", S.fp8e4m3fnuz()), dd_f2f.row("f2fdt3", S.fp8e5m2fnuz()),
    dd_f2f.row("f2fdt4", S.half()), dd_f2f.row("f2fdt5", S.bfloat16()),
    dd_f2f.row("f2fdt6", S.single()), dd_f2f.row("f2fdt7", S.double()),
    dd_f2f.row("f2fdt8", S.int32()), "# l2i\n"])

def fixtures.put(+ar: O.Arena, +ns: List<&2, U32>) -> Ga:
  Ga{ar, O.Arena.n(ar), dd_text.head(), ns, ns, 0, 0}

def fixtures.nd(nd: Nd) -> Ga:
  match nd:
    case Nd{+ar, +ns}: fixtures.put(ar, ns)

def fixtures() -> Ga:
  fixtures.nd(dd_wpool.step(24n, O.Arena.empty(), Nil{}, 0, 0))

# `l2i`'s ONE tinygrad refusal is `case _: raise NotImplementedError` (dtype.py:81),

def dd_l2i_ok(op: O.Op) -> Bool:
  match op:
    case O.OpsNEG{}: True{}
    case O.OpsCAST{}: True{}
    case O.OpsBITCAST{}: True{}
    case O.OpsSHL{}: True{}
    case O.OpsSHR{}: True{}
    case O.OpsADD{}: True{}
    case O.OpsSUB{}: True{}
    case O.OpsMUL{}: True{}
    case O.OpsCMPLT{}: True{}
    case O.OpsCMPEQ{}: True{}
    case O.OpsCMPNE{}: True{}
    case O.OpsXOR{}: True{}
    case O.OpsOR{}: True{}
    case O.OpsAND{}: True{}
    case O.OpsWHERE{}: True{}
    case O.OpsMAX{}: True{}
    case O.OpsTRUNCDIV{}: True{}
    case O.OpsTRUNCMOD{}: True{}
    case _: False{}

def dd_ws.go(n: Nat, +k: U32, +ps: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: dd_ws.go(p, U32.add(k, 1), ps, List.append(&2, U32, acc, [nth(ps, U32.to_nat(k))]))

# the first `nw` pool words from `base`; the oracle's `ws(xdt, n)`.
def dd_ws(ga: Ga, base: Nat, nw: U32) -> List<&2, U32>:
  match ga:
    case Ga{+ar, n, s, +ps, +w, z, o}: dd_ws.go(U32.to_nat(nw), U32.from_nat(base), ps, Nil{})

def l2i.ph(+nm: String, two: Bool, hi: U32, +ar: O.Arena) -> String:
  match two:
    case True{}: String.concat([nm, "p=", dd_tree(ar, hi), "\n"])
    case False{}: ""

def l2i.roots(two: Bool, lo: U32, hi: U32) -> List<&2, U32>:
  match two:
    case True{}: [lo, hi]
    case False{}: [lo]

def l2i.put(+nm: String, +two: Bool, +lo: U32, +hi: U32, +ar: O.Arena, +from: U32, +to: U32) -> String:
  +f = dd_fuel(ar)
  +a = String.concat([nm, "=", dd_tree(ar, lo), "\n"])
  +b = l2i.ph(nm, two, hi, ar)
  +c = String.concat([nm, "n=", U32.show(U32.sub(to, from)), "\n"])
  +g = dd_cone(f, ar, l2i.roots(two, lo, hi))
  +d = String.concat([nm, "sig=", dd_esig(ar, f, g, True{}, ""), "\n"])
  +e = String.concat([nm, "k=", dd_eck(ar, f, g, True{}, ""), "\n"])
  String.concat([a, b, c, d, e])

def l2i.put.put2(+nm: String, two: Bool, lo: U32, hi: U32, +ar: O.Arena, +from: U32) -> String:
  l2i.put(nm, two, lo, hi, ar, from, O.Arena.n(ar))

def l2i.gone(nm: String, +ga: Ga) -> Ga:
  match ga:
    case Ga{+ar, +n, +s, +ps, +w, z, o}: Ga{ar, n, String.concat([s, rows.put(nm, False{}, 0, ar, n)]), ps, w, z, o}

# `l2i` returned `None`. Not dtype.py:81. The float-target CAST arm is the only
def l2i.gap(nm: String, +ga: Ga) -> Ga:
  match ga:
    case Ga{+ar, +n, +s, +ps, +w, z, o}:
      Ga{ar, n, String.concat([s, dd_gap(ar, n, O.Arena.n(ar), nm)]), ps, w, z, o}

def l2i.put3(+nm: String, two: Bool, lo: U32, hi: U32, ar: O.Arena, from: U32, +t: String) -> String:
  String.concat([t, l2i.put.put2(nm, two, lo, hi, ar, from)])

def l2i.two(nm: String, w: W2, +ga: Ga, from: U32) -> Ga:
  match w:
    case W2{+ar, +lo, +hi}:
      match ga:
        case Ga{a, +n, +t, +ps, +w2, z, o}:
          +k = O.Arena.n(ar)
          Ga{ar, k, l2i.put3(nm, U32.is_ne(hi, 0), lo, hi, ar, from, t), ps, w2, z, o}

def l2i.got(nm: String, r: Maybe<&2, W2>, +ga: Ga, from: U32) -> Ga:
  match r:
    case Some{w}: l2i.two(nm, w, ga, from)
    case None{}: l2i.gap(nm, ga)

def l2i.went(nm: String, ok: Bool, +op: O.Op, +dt: S.Dt, +xdt: S.Dt, base: Nat, nw: U32, +ga: Ga) -> Ga:
  match ok:
    case True{}:
      +from = Ga.n(ga)
      +ws = dd_ws(ga, base, nw)
      l2i.got(nm, l2i(Ga.ar(ga), op, dt, xdt, ws), ga, from)
    case False{}: l2i.gone(nm, ga)

def l2i.one(nm: String, +op: O.Op, +dt: S.Dt, +xdt: S.Dt, base: Nat, nw: U32, +ga: Ga) -> Ga:
  l2i.went(nm, dd_l2i_ok(op), op, dt, xdt, base, nw, ga)

# `n=` counts only what the call interns. dtype.py:28-32. `long` is `dtypes.i64`
def l2i.const.put(+nm: String, +dt: S.Dt, +xdt: S.Dt, +c: O.Found, +ga: Ga) -> Ga:
  match c:
    case O.Found{+ar, +i}:
      +from = O.Arena.n(ar)
      l2i.got(nm, l2i(ar, O.OpsCAST{}, dt, xdt, [i]), ga, from)

def l2i.const(+nm: String, +v: U32, +dt: S.Dt, +xdt: S.Dt, +ga: Ga) -> Ga:
  l2i.const.put(nm, dt, xdt, dd_const.int(Ga.ar(ga), H.i64_of_i32(v), xdt), ga)

def l2i.pick(+i: U32, +ga: Ga) -> Ga:
  match i:
    case 0: l2i.one("lg1", O.OpsNEG{}, S.int32(), S.uint32(), 9n, 2, ga)
    case 1: l2i.one("lg2", O.OpsCAST{}, S.int64(), S.int32(), 4n, 2, ga)
    case 2: l2i.one("lg3", O.OpsCAST{}, S.int64(), S.uint32(), 9n, 2, ga)
    case 3: l2i.one("lg4", O.OpsCAST{}, S.int64(), S.boolean(), 14n, 2, ga)
    case 4: l2i.one("lg5", O.OpsCAST{}, S.int64(), S.single(), 19n, 2, ga)
    case 5: l2i.one("lg6", O.OpsCAST{}, S.uint64(), S.int32(), 4n, 2, ga)
    case 6: l2i.one("lg7", O.OpsCAST{}, S.int32(), S.uint32(), 9n, 2, ga)
    case 7: l2i.one("lg8", O.OpsBITCAST{}, S.int64(), S.uint32(), 9n, 2, ga)
    case 8: l2i.one("lg9", O.OpsSHL{}, S.int32(), S.uint32(), 9n, 3, ga)
    case 9: l2i.one("lga", O.OpsSHR{}, S.int32(), S.uint32(), 9n, 3, ga)
    case 10: l2i.one("lgb", O.OpsSHR{}, S.uint32(), S.uint32(), 9n, 3, ga)
    case 11: l2i.one("lgc", O.OpsADD{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 12: l2i.one("lgd", O.OpsSUB{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 13: l2i.one("lge", O.OpsMUL{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 14: l2i.one("lgf", O.OpsCMPLT{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 15: l2i.one("lgg", O.OpsCMPEQ{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 16: l2i.one("lgh", O.OpsCMPNE{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 17: l2i.one("lgi", O.OpsXOR{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 18: l2i.one("lgj", O.OpsOR{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 19: l2i.one("lgk", O.OpsAND{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 20: l2i.one("lgl", O.OpsWHERE{}, S.int32(), S.uint32(), 9n, 5, ga)
    case 21: l2i.one("lgm", O.OpsMAX{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 22: l2i.one("lgn", O.OpsDIV{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 23: l2i.one("lgo", O.OpsCAST{}, S.int64(), S.uint32(), 9n, 1, ga)
    case 24: l2i.one("lgq", O.OpsTRUNCDIV{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 25: l2i.one("lgr", O.OpsTRUNCMOD{}, S.int32(), S.uint32(), 9n, 4, ga)
    case 26: l2i.one("lgs", O.OpsTRUNCDIV{}, S.uint32(), S.uint32(), 9n, 4, ga)
    case 27: l2i.one("lgt", O.OpsTRUNCMOD{}, S.uint32(), S.uint32(), 9n, 4, ga)
    # dtype.py:28-32, source not a float, unsigned: zero-extend. CPython:
    case 28: l2i.const("lgv", 0, S.int64(), S.uint32(), ga)
    # dtype.py:31 and mixin/dtype.py:36. `l2i_dt[ulong]` is `uint`, so the cast
    case 29: l2i.const("lgw", 0, S.uint64(), S.uint32(), ga)
    case 30: l2i.const("lgx", 1, S.uint64(), S.uint32(), ga)
    # dtype.py:35-38. CPython returns one node,
    case 31: l2i.one("lgu", O.OpsCAST{}, S.single(), S.single(), 19n, 2, ga)
    # dtype.py:39, `case Ops.CAST: return a0.bitcast(dtypes.uint).cast(dt)`, on a
    case 32: l2i.one("lgy", O.OpsCAST{}, S.int32(), S.int32(), 4n, 2, ga)
    case _: l2i.one("lgt", O.OpsTRUNCMOD{}, S.uint32(), S.uint32(), 9n, 4, ga)

def l2i.rows(n: Nat, +i: U32, +ga: Ga) -> Ga:
  match n:
    case 0n: ga
    case 1n+p:
      +g2 = l2i.pick(i, ga)
      l2i.rows(p, U32.add(i, 1), g2)

# ---- `unpack32` (dtype.py:13) over `WPOOL[u32][0]`, the pool word at 9. It is

def unpack.one(nm: String, +ga: Ga) -> Ga:
  +from = Ga.n(ga)
  l2i.two(nm, unpack32(Ga.ar(ga), Ga.pool(ga, 9n), S.uint32()), ga, from)

# ---- `hi42`: the `hi` of `dtype.py:42` AS THE ANSWER of a fixture
def l2i.hi.put(nm: String, r: Maybe<&2, W2>, +ga: Ga, from: U32) -> Ga:
  match r:
    case Some{W2{+ar, +lo, +hi}}: l2i.two(nm, W2{ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, hi)), U32.to_nat(2)), 0), 0}, ga, from)
    case None{}: l2i.gap(nm, ga)

def l2i.hi42(nm: String, +ga: Ga) -> Ga:
  +from = Ga.n(ga)
  +ws = dd_ws(ga, 4n, 3)
  l2i.hi.put(nm, l2i(Ga.ar(ga), O.OpsSHL{}, S.uint32(), S.int32(), ws), ga, from)

# ---- the `c*` rows: `f2f_clamp`'s `mx` CONSTANT (tinygrad/codegen/decomp/dtype.py:127), as a VALUE

def dd_cmx.row(nm: String, m: Maybe<&2, F32>) -> String:
  match m:
    case Some{f}: String.concat([nm, "=F(", U32.show(F32.bits(f)), ")\n"])
    case None{}: String.concat([nm, "=refused:unported\n"])

def dd_cmx.put(nm: String, +dt: S.Dt, +ga: Ga) -> Ga:
  match ga:
    case Ga{+ar, +n, +s, +ps, +w, z, o}:
      Ga{ar, n, String.concat([s, dd_cmx.row(nm, f2f_clamp_max(dt))]), ps, w, z, o}

def dd_cmx.pick(i: U32, +ga: Ga) -> Ga:
  match i:
    case 0: dd_cmx.put("c0", S.fp8e4m3(), ga)
    case 1: dd_cmx.put("c1", S.fp8e4m3fnuz(), ga)
    case 2: dd_cmx.put("c2", S.fp8e5m2(), ga)
    case 3: dd_cmx.put("c3", S.fp8e5m2fnuz(), ga)
    case 4: dd_cmx.put("c4", S.half(), ga)
    case 5: dd_cmx.put("c5", S.bfloat16(), ga)
    case 6: dd_cmx.put("c6", S.single(), ga)
    case _: dd_cmx.put("c7", S.double(), ga)

def dd_cmx.rows(n: Nat, +i: U32, +ga: Ga) -> Ga:
  match n:
    case 0n: ga
    case 1n+p: dd_cmx.rows(p, U32.add(i, 1), dd_cmx.pick(i, ga))

# the `f2f` rows -- dtype.py:101-125, the whole region, which had no row at all.
type Fx is Data:
  Fx{ar: O.Arena, i: U32}

def f2f.fx(r: Maybe<&2, O.Found>, +ar: O.Arena) -> Fx:
  match r:
    case Some{+f}: Fx{O.Found.ar(f), O.Found.i(f)}
    case None{}: Fx{ar, 0}

def f2f.got.put(nm: String, r: Maybe<&2, O.Found>, +s: String, +ar: O.Arena, +ps: List<&2, U32>, +w: List<&2, U32>, n: U32, z: U32, o: U32, from: U32) -> Ga:
  match r:
    case Some{+f}: Ga{O.Found.ar(f), n, String.concat([s, rows.put(nm, True{}, O.Found.i(f), O.Found.ar(f), from)]), ps, w, z, o}
    case None{}: Ga{ar, n, String.concat([s, dd_gap(ar, from, O.Arena.n(ar), nm)]), ps, w, z, o}

def f2f.got(nm: String, r: Maybe<&2, O.Found>, +ga: Ga, from: U32) -> Ga:
  match ga:
    case Ga{+ar, n, +s, +ps, +w, z, o}: f2f.got.put(nm, r, s, ar, ps, w, n, z, o, from)

# UINT: dtype.py:142 `f2f(val.bitcast(f2f_dt[to]), to, fr)` and dtype.py:196
def f2f.one(nm: String, +nmv: String, +fr: S.Dt, +to: S.Dt, +ga: Ga) -> Ga:
  match ga:
    case Ga{+ar, n, s, ps, w, z, o}:
      +p = dd_par(ar, nmv, f2f.udt(fr))
      +pa = O.Found.ar(p)
      +from = O.Arena.n(pa)
      f2f.got(nm, f2f(pa, O.Found.i(p), fr, to, True{}), Ga{pa, n, s, ps, w, z, o}, from)

def f2f.pick(i: U32, +ga: Ga) -> Ga:
  match i:
    case 0: f2f.one("q1", "q1", S.fp8e4m3(), S.single(), ga)
    case 1: f2f.one("q2", "q2", S.single(), S.fp8e4m3(), ga)
    case 2: f2f.one("q3", "q3", S.single(), S.fp8e5m2(), ga)
    case 3: f2f.one("q4", "q4", S.fp8e4m3fnuz(), S.single(), ga)
    case 4: f2f.one("q5", "q5", S.single(), S.fp8e5m2fnuz(), ga)
    case 5: f2f.one("q6", "q6", S.half(), S.bfloat16(), ga)
    case _: f2f.one("q7", "q7", S.single(), S.double(), ga)

def f2f.rows(n: Nat, +i: U32, +ga: Ga) -> Ga:
  match n:
    case 0n: ga
    case 1n+p: f2f.rows(p, U32.add(i, 1), f2f.pick(i, ga))

def gate() -> IO(Unit):
  IO.print(Ga.s(f2f.rows(7n, 0, dd_cmx.rows(8n, 0, l2i.hi42("hi42", unpack.one("up", l2i.rows(33n, 0, fixtures())))))))

