# f32_repr.bend -- `repr(float)` FOR AN F32, COMPUTED EXACTLY.

import Base
import ./../helpers.bend as H


def i64u(+x: U32) -> H.I64: H.i64_of_i32(x)
def i64n(+n: U32) -> H.I64: H.i64_neg(True{}, H.i64_of_i32(n))

def nat_of64(+x: H.I64) -> Nat: U32.to_nat(H.lo32(x))


def ds_of(+s: String) -> List<&2, U32>:
  List.foldr(~&2, ~Char, ~List<&2, U32>,
    (c: Char) => (a: List<&2, U32>) => U32.sub(Char.to_u32(c), 48) <> a,
    String.to_list(s), Nil{})

def ds_str(+ds: List<&2, U32>) -> String:
  String.from_list(List.foldr(~&2, ~U32, ~List<&2, Char>,
    (d: U32) => (a: List<&2, Char>) => Char.from_u32(U32.add(48, d)) <> a, ds, Nil{}))


def big_mul.go(ds: List<&2, U32>, +k: U32, +c: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match ds:
    case Nil{}: Bool.pick(List<&2, U32>, U32.is_zero(c), acc, c <> acc)
    case h <> t:
      +v = U32.add(U32.mul(h, k), c)
      big_mul.go(t, k, U32.div(v, 10), U32.mod(v, 10) <> acc)

def big_mul(+k: U32, +ds: List<&2, U32>) -> List<&2, U32>:
  big_mul.go(List.reverse(&2, U32, ds), k, 0, Nil{})

def big_n(+k: U32, +f: Nat, +ds: List<&2, U32>) -> List<&2, U32>:
  match f:
    case 0n: ds
    case 1n+g: big_n(k, g, big_mul(k, ds))

def add1.go(ds: List<&2, U32>, +carry: U32) -> List<&2, U32>:
  match ds:
    case Nil{}: Bool.pick(List<&2, U32>, U32.is_zero(carry), Nil{}, [1])
    case h <> t:
      +v = U32.add(h, carry)
      U32.mod(v, 10) <> add1.go(t, U32.div(v, 10))

def big_add1(+ds: List<&2, U32>) -> List<&2, U32>:
  List.reverse(&2, U32, add1.go(List.reverse(&2, U32, ds), 1))

def sub1.go(ds: List<&2, U32>, +brw: U32) -> List<&2, U32>:
  match ds:
    case Nil{}: Nil{}
    case h <> t:
      +v = U32.sub(U32.add(h, 10), brw)
      U32.mod(v, 10) <> sub1.go(t, U32.sub(1, U32.div(v, 10)))

def big_sub1(+ds: List<&2, U32>) -> List<&2, U32>:
  List.reverse(&2, U32, sub1.go(List.reverse(&2, U32, ds), 1))

def blen.go(f: Nat, +x: U32, +n: U32) -> U32:
  match f:
    case 0n: n
    case 1n+g: blen.go(g, U32.shrn(x, 1n), U32.add(n, Bool.pick(U32, U32.is_zero(x), 0, 1)))

def blen(+x: U32) -> U32: blen.go(32n, x, 0)

def is_pow2(+m: U32) -> Bool:
  U32.is_eq(m, U32.shln(1, Nat.sub(U32.to_nat(blen(m)), 1n)))


type Scaled is Data:
  Scaled{+dg: List<&2, U32>, +ex: H.I64}

def scale(+ds: List<&2, U32>, +t: H.I64) -> Scaled:
  H.if_lazy(&2, Scaled, H.i64_is_neg(t),
    u => Scaled{big_n(5, nat_of64(H.i64_neg(True{}, t)), ds), t},
    u => Scaled{big_n(2, nat_of64(t), ds), i64u(0)})

def dec2(+m: U32, +e: H.I64) -> Scaled:
  scale(ds_of(U32.show(m)), e)


def bound.num(+plus: Bool, +num: List<&2, U32>) -> List<&2, U32>:
  H.if_lazy(&2, List<&2, U32>, plus, u => big_add1(num), u => big_sub1(num))

def bound.step(+m: U32) -> U32: Bool.pick(U32, is_pow2(m), 55, 54)

def bound(+m: U32, +e: H.I64, +plus: Bool, +step: U32) -> Scaled:
  +b = blen(m)
  +num = big_n(2, U32.to_nat(U32.sub(step, b)), ds_of(U32.show(m)))
  scale(bound.num(plus, num), H.i64_sub(H.i64_add(e, i64u(b)), i64u(step)))


def shead(+s: String) -> Char:
  match s:
    case SNil{}: '0'
    case SCon{h, t}: h

def stail(+s: String) -> String:
  match s:
    case SNil{}: SNil{}
    case SCon{h, t}: t

def all0(+s: String) -> Bool:
  List.all(~&2, ~Char, (c: Char) => U32.is_eq(Char.to_u32(c), 48), String.to_list(s))

def last_dig(+s: String) -> U32:
  List.foldl(~&2, ~Char, ~U32, (a: U32) => (c: Char) => U32.sub(Char.to_u32(c), 48),
    String.to_list(s), 0)

def pad_n(+s: String, +n: Nat) -> String: String.append(s, String.repeat("0", n))

def pad_a(lt: Bool, +a: String, +b: String) -> String:
  Bool.pick(String, lt, pad_n(a, Nat.sub(String.length(b), String.length(a))), a)

def str_cmp(+a: String, +b: String) -> Cmp:
  match a b:
    case SNil{} SNil{}: EQ{}
    case SNil{} SCon{h, t}: LT{}
    case SCon{h, t} SNil{}: GT{}
    case SCon{ha, ta} SCon{hb, tb}:
      Bool.pick(Cmp, Char.is_eq(ha, hb), str_cmp(ta, tb),
        U32.cmp(Char.to_u32(ha), Char.to_u32(hb)))

def dec_pos(+s: String, +e: H.I64) -> H.I64:
  H.i64_add(i64u(U32.from_nat(String.length(s))), e)

def dec_cmp(+a: String, +ae: H.I64, +b: String, +be: H.I64) -> Cmp:
  +h = H.i64_cmp(dec_pos(a, ae), dec_pos(b, be))
  Bool.pick(Cmp, Cmp.is_eq(h),
    str_cmp(pad_a(Nat.is_lt(String.length(a), String.length(b)), a, b),
      pad_a(Nat.is_lt(String.length(b), String.length(a)), b, a)),
    Bool.pick(Cmp, Cmp.is_lt(h), LT{}, GT{}))


def fmt.sci_exp(+n: Nat) -> String:
  Bool.pick(String, Nat.is_lt(n, 10n), String.concat(["0", Nat.show(n)]), Nat.show(n))

def fmt(+d: String, +e: H.I64) -> String:
  +dp = dec_pos(d, e)
  +n = nat_of64(dp)
  H.if_lazy(&2, String, Bool.and(H.i64_le(i64n(3), dp), H.i64_le(dp, i64u(16))),
    u => H.if_lazy(&2, String, H.i64_le(dp, i64u(0)),
      u => String.concat(["0.", String.repeat("0", nat_of64(H.i64_neg(True{}, dp))), d]),
      u => H.if_lazy(&2, String, Nat.is_le(String.length(d), n),
        u => String.concat([d, String.repeat("0", Nat.sub(n, String.length(d))), ".0"]),
        u => String.concat([String.take(d, n), ".", String.drop(d, n)]))),
    u => String.concat([String.take(d, 1n),
      Bool.pick(String, Nat.is_le(2n, String.length(d)), String.concat([".", String.drop(d, 1n)]), ""),
      "e", Bool.pick(String, H.i64_is_neg(H.i64_sub(dp, i64u(1))), "-", "+"),
      fmt.sci_exp(nat_of64(H.i64_abs(H.i64_sub(dp, i64u(1)))))]))

type Ctx is Data:
  Ctx{+d: String, +e: H.I64, +lo: String, +le: H.I64, +hi: String, +he: H.I64, +neg: Bool}

def sign_of(+c: Ctx) -> String:
  match c:
    case Ctx{_, _, _, _, _, _, neg}: Bool.pick(String, neg, "-", "")

def inside(+d: String, +e: H.I64, +c: Ctx) -> Bool:
  match c:
    case Ctx{_, _, lo, le, hi, he, _}:
      Bool.and(Bool.not(Cmp.is_lt(dec_cmp(d, e, lo, le))),
        Bool.not(Cmp.is_gt(dec_cmp(d, e, hi, he))))

def pick_one(+d: String, +e: H.I64, +c: Ctx) -> Maybe<&2, String>:
  Bool.pick(Maybe<&2, String>, inside(d, e, c),
    Some{String.concat([sign_of(c), fmt(d, e)])}, None{})

def alt(a: Maybe<&2, String>, +b: Maybe<&2, String>) -> Maybe<&2, String>:
  match a:
    case Some{x}: Some{x}
    case None{}: b

def pref(+r: String, +h: String) -> Bool:
  +c = U32.cmp(U32.sub(Char.to_u32(shead(r)), 48), 5)
  Bool.pick(Bool, Cmp.is_gt(c), True{},
    Bool.pick(Bool, Cmp.is_lt(c), False{},
      Bool.or(Bool.not(all0(stail(r))), U32.is_eq(U32.mod(last_dig(h), 2), 1))))

def step(+p: Nat, +c: Ctx) -> Maybe<&2, String>:
  match c:
    case Ctx{d, e, _, _, _, _, _}:
      +h = String.take(d, p)
      +up = ds_str(big_add1(ds_of(h)))
      +ce = H.i64_add(e, i64u(U32.from_nat(Nat.sub(String.length(d), p))))
      +upd = String.take(up, p)
      +upe = Bool.pick(H.I64, Nat.is_gt(String.length(up), p), H.i64_add(ce, i64u(1)), ce)
      Bool.pick(Maybe<&2, String>, Nat.is_le(String.length(d), p), pick_one(d, e, c),
        Bool.pick(Maybe<&2, String>, pref(String.drop(d, p), h),
          alt(pick_one(upd, upe, c), pick_one(h, ce, c)),
          alt(pick_one(h, ce, c), pick_one(upd, upe, c))))

def search(+f: Nat, +m: Maybe<&2, String>, +c: Ctx) -> String:
  match f m:
    case f0 Some{x}: x
    case 0n None{}:
      match c:
        case Ctx{d, e, _, _, _, _, _}: String.concat([sign_of(c), fmt(d, e)])
    case 1n+g None{}: search(g, step(Nat.sub(18n, f), c), c)


def sign_of2(neg: Bool) -> String: Bool.pick(String, neg, "-", "")

def tz(+m: U32) -> Nat: Nat.sub(U32.to_nat(blen(U32.and(m, U32.sub(0, m)))), 1n)

type Bounds is Data:
  Bounds{+lod: List<&2, U32>, +loe: H.I64, +hid: List<&2, U32>, +hie: H.I64}

def mk_bounds(lb: Scaled, hb: Scaled) -> Bounds:
  match lb hb:
    case Scaled{dg, ex} Scaled{hd, hx}: Bounds{dg, ex, hd, hx}

def repr_num(sc: Scaled, b: Bounds, +neg: Bool) -> String:
  match sc b:
    case Scaled{dg, ex} Bounds{lod, loe, hid, hie}:
      search(17n, None{}, Ctx{ds_str(dg), ex, ds_str(lod), loe, ds_str(hid), hie, neg})

def repr(+x: F32) -> String:
  +b = F32.bits(x)
  +neg = Bool.not(U32.is_zero(U32.and(b, 2147483648)))
  +be = U32.and(U32.shrn(b, 23n), 255)
  +frac = U32.and(b, 8388607)
  +m0 = Bool.pick(U32, U32.is_zero(be), frac, U32.or(frac, 8388608))
  +e0 = Bool.pick(H.I64, U32.is_zero(be), i64n(149), H.i64_sub(i64u(be), i64u(150)))
  +k = tz(m0)
  +m = U32.shrn(m0, k)
  +e = H.i64_add(e0, i64u(U32.from_nat(k)))
  H.if_lazy(&2, String, U32.is_eq(be, 255),
    u => H.if_lazy(&2, String, U32.is_zero(frac),
      u => String.concat([sign_of2(neg), "inf"]), u => "nan"),
    u => H.if_lazy(&2, String, U32.is_zero(U32.or(be, frac)),
      u => String.concat([sign_of2(neg), "0.0"]),
      u => repr_num(scale(ds_of(U32.show(m)), e),
        mk_bounds(bound(m, e, False{}, bound.step(m)), bound(m, e, True{}, 54)), neg)))
