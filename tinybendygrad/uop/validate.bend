
#     (validate.py:97-100). The two branches print DIFFERENT text --

import Base
import ./../helpers.bend as H
import ./ops.bend as O
import ./fold.bend as F
import ./../LAWS/spec.bend as S


type Z is Data:
  ZSym{nm: String, is_b: Bool}      # z3.Int(name) / z3.Bool(name)
# `buf.index(r & -4)` is in tinygrad's own test, test_validate_oob.py:97.
  ZLit{v: U32, is_b: Bool}          # z3.IntVal(v) / z3.BoolVal(v)
  ZAdd{a: Z, b: Z}                  # a + b
  ZSub{a: Z, b: Z}                  # a - b
  ZMul{a: Z, b: Z}                  # a * b
  ZDiv{a: Z, b: Z}                  # a / b
  ZMod{a: Z, b: Z}                  # a % b
  ZNeg{a: Z}                        # -a
  ZIf{c: Z, a: Z, b: Z}             # z3.If(c, a, b)
  ZLt{a: Z, b: Z}                   # a < b
  ZLe{a: Z, b: Z}                   # a <= b
  ZGt{a: Z, b: Z}                   # a > b
  ZGe{a: Z, b: Z}                   # a >= b
  ZEq{a: Z, b: Z}                   # a == b
  ZNe{a: Z, b: Z}                   # a != b
  ZNeZ{a: Z}                        # a != 0
  ZAnd{a: Z, b: Z}                  # z3.And(a, b)
  ZOr{a: Z, b: Z}                   # z3.Or(a, b)
  ZXor{a: Z, b: Z}                  # z3.Xor(a, b)
  ZFresh{nm: String}                # z3.FreshInt(nm, ctx)
  ZBv{k: U32, w: U32, a: Z, b: Z}   # BV2Int(<k>(Int2BV(a,w), Int2BV(b,w)), is_signed=True)

type Bind is Data: Bind{u: U32, t: Z}

type MRng is Data: MRng{u: U32, lo: U32, hi: U32}

type Sol is Data:
  Sol{cs: List<&2, Z>, es: List<&2, Bind>, ms: List<&2, MRng>}

type MM is Data: MM{lo: U32, hi: U32}

type ZAt is Data: ZAt{hit: Bool, t: Z, v: String}

type Ren is Data: Ren{s: Sol, a: ZAt}

type DtMin is Data: DtMin{got: Bool, v: U32, isz: U32}

type RTag is Data: RTag{hit: Bool, tag: U32}

type VFr is Data: VFr{n: U32, seen: Bool}

type VTopo is Data: VTopo{cache: List<&2, U32>, stack: List<&2, VFr>}

type Vz is Data: Vz{s: Sol, vs: List<&2, String>}

type Wv is Data: Wv{got: Bool, w: U32}

type Rep is Data: Rep{sz: U32, vs: List<&2, String>, cs: String, term: String}

def bv_xor() -> U32: 2

def bv_and() -> U32: 0

def bv_or() -> U32: 1

def bit_len(+v: U32) -> U32:
  Bool.pick(U32, U32.is_eq(v, 0), 0, U32.from_nat(Nat.add(U32.log2(v), 1n)))

def Z.is_b(t: Z) -> Bool:
  match t:
    case ZSym{nm, b}: b
    case ZLit{v, b}: b
    case ZIf{c, a, b}: Z.is_b(a)
    case ZAnd{a, b}: True{}
    case ZOr{a, b}: True{}
    case ZXor{a, b}: True{}
    case ZLt{a, b}: True{}
    case ZLe{a, b}: True{}
    case ZGt{a, b}: True{}
    case ZGe{a, b}: True{}
    case ZEq{a, b}: True{}
    case ZNe{a, b}: True{}
    case ZNeZ{a}: True{}
    case _: False{}

def Z.num(t: Z) -> Maybe<&1, U32>:
  match t:
    case ZLit{v, b}: Some{v}
    case _: None{}

def Z.is_num(t: Z) -> Bool:
  match t:
    case ZLit{v, b}: Bool.not(b)
    case _: False{}

# and it has exactly two callers: `z3_alu[MAX]`'s `z3.If(a<b, b, a)` (validate.py:47) and
def z3_lt(+a: Z, +b: Z) -> Z:
  Bool.pick(Z, Bool.and(Z.is_num((b)), Bool.not(Z.is_num((a)))), ZGt{b, a}, ZLt{a, b})

def ZLit.str(+v: U32, is_b: Bool) -> String:
  Bool.pick(String, is_b, Bool.pick(String, U32.is_eq((v), 0), "False", "True"), Bool.pick(String, U32.is_eq(U32.and(v, 2147483648), 0), U32.show(v), String.concat(["-", U32.show(U32.sub(0, v))])))

def ZBv.str(+k: U32, w: U32, a: String, b: String) -> String:
  +base = String.concat(["int_to_bv(", a, ") ", Bool.pick(String, U32.is_eq(k, bv_and()), "&", Bool.pick(String, U32.is_eq(k, bv_or()), "|", "^")), " int_to_bv(", b, ")"])
  +core = String.concat(["BV2Int(", base, ")"])
  String.concat(["If(", base, " < 0, ", core, " - ", U32.show(U32.shln(1, U32.to_nat(w))), ", ", core, ")"])

#      `GE(right, left)`. validate.py:51's `(vmin <= s)` has a Python `int` `vmin`, so the
def Z.cls(t: Z) -> U32:
  match t:
    case ZAdd{a, b}: 1
    case ZMul{a, b}: 2
    case ZDiv{a, b}: 3
    case ZSub{a, b}: 4
    case ZMod{a, b}: 5
    case _: 0

def Z.str(t: Z) -> String:
  match t:
    case ZSym{nm, b}: nm
    case ZLit{v, b}: ZLit.str(v, b)
    case ZAdd{+a, +b}: String.concat([Bool.pick(String, Bool.pick(Bool, U32.is_eq(1, 1), False{}, Bool.pick(Bool, U32.is_eq(1, 4), Bool.and((False{}), (Bool.or(U32.is_eq((Z.cls(a)), 1), U32.is_eq((Z.cls(a)), 4)))), (Bool.not(U32.is_zero(Z.cls(a)))))), String.concat(["(", (Z.str(a)), ")"]), (Z.str(a))), " + ", Bool.pick(String, Bool.pick(Bool, U32.is_eq(1, 1), False{}, Bool.pick(Bool, U32.is_eq(1, 4), Bool.and((True{}), (Bool.or(U32.is_eq((Z.cls(b)), 1), U32.is_eq((Z.cls(b)), 4)))), (Bool.not(U32.is_zero(Z.cls(b)))))), String.concat(["(", (Z.str(b)), ")"]), (Z.str(b)))])
    case ZSub{+a, +b}: String.concat([Bool.pick(String, Bool.pick(Bool, U32.is_eq(4, 1), False{}, Bool.pick(Bool, U32.is_eq(4, 4), Bool.and((False{}), (Bool.or(U32.is_eq((Z.cls(a)), 1), U32.is_eq((Z.cls(a)), 4)))), (Bool.not(U32.is_zero(Z.cls(a)))))), String.concat(["(", (Z.str(a)), ")"]), (Z.str(a))), " - ", Bool.pick(String, Bool.pick(Bool, U32.is_eq(4, 1), False{}, Bool.pick(Bool, U32.is_eq(4, 4), Bool.and((True{}), (Bool.or(U32.is_eq((Z.cls(b)), 1), U32.is_eq((Z.cls(b)), 4)))), (Bool.not(U32.is_zero(Z.cls(b)))))), String.concat(["(", (Z.str(b)), ")"]), (Z.str(b)))])
    case ZMul{+a, +b}: String.concat([Bool.pick(String, Bool.pick(Bool, U32.is_eq(2, 1), False{}, Bool.pick(Bool, U32.is_eq(2, 4), Bool.and((False{}), (Bool.or(U32.is_eq((Z.cls(a)), 1), U32.is_eq((Z.cls(a)), 4)))), (Bool.not(U32.is_zero(Z.cls(a)))))), String.concat(["(", (Z.str(a)), ")"]), (Z.str(a))), "*", Bool.pick(String, Bool.pick(Bool, U32.is_eq(2, 1), False{}, Bool.pick(Bool, U32.is_eq(2, 4), Bool.and((True{}), (Bool.or(U32.is_eq((Z.cls(b)), 1), U32.is_eq((Z.cls(b)), 4)))), (Bool.not(U32.is_zero(Z.cls(b)))))), String.concat(["(", (Z.str(b)), ")"]), (Z.str(b)))])
    case ZDiv{+a, +b}: String.concat([Bool.pick(String, Bool.pick(Bool, U32.is_eq(3, 1), False{}, Bool.pick(Bool, U32.is_eq(3, 4), Bool.and((False{}), (Bool.or(U32.is_eq((Z.cls(a)), 1), U32.is_eq((Z.cls(a)), 4)))), (Bool.not(U32.is_zero(Z.cls(a)))))), String.concat(["(", (Z.str(a)), ")"]), (Z.str(a))), "/", Bool.pick(String, Bool.pick(Bool, U32.is_eq(3, 1), False{}, Bool.pick(Bool, U32.is_eq(3, 4), Bool.and((True{}), (Bool.or(U32.is_eq((Z.cls(b)), 1), U32.is_eq((Z.cls(b)), 4)))), (Bool.not(U32.is_zero(Z.cls(b)))))), String.concat(["(", (Z.str(b)), ")"]), (Z.str(b)))])
    case ZMod{+a, +b}: String.concat([Bool.pick(String, Bool.pick(Bool, U32.is_eq(5, 1), False{}, Bool.pick(Bool, U32.is_eq(5, 4), Bool.and((False{}), (Bool.or(U32.is_eq((Z.cls(a)), 1), U32.is_eq((Z.cls(a)), 4)))), (Bool.not(U32.is_zero(Z.cls(a)))))), String.concat(["(", (Z.str(a)), ")"]), (Z.str(a))), "%", Bool.pick(String, Bool.pick(Bool, U32.is_eq(5, 1), False{}, Bool.pick(Bool, U32.is_eq(5, 4), Bool.and((True{}), (Bool.or(U32.is_eq((Z.cls(b)), 1), U32.is_eq((Z.cls(b)), 4)))), (Bool.not(U32.is_zero(Z.cls(b)))))), String.concat(["(", (Z.str(b)), ")"]), (Z.str(b)))])
    case ZNeg{+a}:
      Bool.pick(String, U32.is_gt(Z.cls(a), 0), String.concat(["-(", Z.str(a), ")"]),
                                         String.concat(["-", Z.str(a)]))
    case ZIf{c, a, b}: String.concat(["If(", Z.str(c), ", ", Z.str(a), ", ", Z.str(b), ")"])
    case ZLe{a, b}: String.concat([Z.str(a), " <= ", Z.str(b)])
    case ZGe{a, b}: String.concat([Z.str(a), " >= ", Z.str(b)])
    case ZLt{a, b}: String.concat([Z.str(a), " < ", Z.str(b)])
    case ZGt{a, b}: String.concat([Z.str(a), " > ", Z.str(b)])
    case ZEq{a, b}: String.concat([Z.str(a), " == ", Z.str(b)])
    case ZNe{a, b}: String.concat([Z.str(a), " != ", Z.str(b)])
    case ZNeZ{a}: String.concat([Z.str(a), " != 0"])
    case ZAnd{a, b}: String.concat(["And(", Z.str(a), ", ", Z.str(b), ")"])
    case ZOr{a, b}: String.concat(["Or(", Z.str(a), ", ", Z.str(b), ")"])
    case ZXor{a, b}: String.concat(["Xor(", Z.str(a), ", ", Z.str(b), ")"])
    case ZFresh{nm}: nm
    case ZBv{k, w, a, b}: ZBv.str(k, w, Z.str(a), Z.str(b))
    case ZEq{a, b}: String.concat([Z.str(a), " == ", Z.str(b)])
    case ZNe{a, b}: String.concat([Z.str(a), " != ", Z.str(b)])
    case ZNeZ{a}: String.concat([Z.str(a), " != 0"])
    case ZAnd{a, b}: String.concat(["And(", Z.str(a), ", ", Z.str(b), ")"])
    case ZOr{a, b}: String.concat(["Or(", Z.str(a), ", ", Z.str(b), ")"])
    case ZXor{a, b}: String.concat(["Xor(", Z.str(a), ", ", Z.str(b), ")"])
    case ZFresh{nm}: nm
    case ZBv{k, w, a, b}: ZBv.str(k, w, Z.str(a), Z.str(b))

def cs_str.go(+cs: List<&2, Z>, +acc: String, sep: String) -> String:
  match cs:
    case Nil{}: String.concat(["[", acc, "]"])
    case h <> t: cs_str.go(t, String.concat([acc, sep, Z.str(h)]), ", ")

def Sol.es(+s: Sol) -> List<&2, Bind>:
  match s:
    case Sol{cs, es, ms}: es

def Sol.cs(+s: Sol) -> List<&2, Z>:
  match s:
    case Sol{cs, es, ms}: cs

def Sol.ms(+s: Sol) -> List<&2, MRng>:
  match s:
    case Sol{cs, es, ms}: ms

def Sol.n(+s: Sol) -> U32:
  U32.from_nat(List.length(&2, Bind, Sol.es(s)))

def Sol.find.go(+es: List<&2, Bind>, +k: U32) -> Maybe<&1, Z>:
  match es:
    case Nil{}: None{}
    case Bind{u, t} <> rest:
      Bool.pick(Maybe<&1, Z>, U32.is_eq(u, k), Some{t},
                Sol.find.go(rest, k))

def Sol.find(+s: Sol, u: U32) -> Maybe<&1, Z>:
  Sol.find.go(Sol.es(s), u)

# `z3map[u] = z3_rewritten` -- validate.py:88. THE MAP ONLY: CPython's `z3map` is a
def Sol.add(+s: Sol, +c: Z) -> Sol:
  Sol{List.append(&2, Z, Sol.cs(s), [c]), Sol.es(s), Sol.ms(s)}

def Sol.mm.go(+ms: List<&2, MRng>, +k: U32) -> Maybe<&1, MRng>:
  match ms:
    case Nil{}: None{}
    case MRng{u, lo, hi} <> rest:
      Bool.pick(Maybe<&1, MRng>, U32.is_eq(u, k), Some{MRng{u, lo, hi}},
                Sol.mm.go(rest, k))

def MM.lo(m: MM) -> U32:
  match m:
    case MM{lo, hi}: lo

def MM.hi(m: MM) -> U32:
  match m:
    case MM{lo, hi}: hi

def MRng.lo(m: MRng) -> U32:
  match m:
    case MRng{u, lo, hi}: lo

def MRng.hi(m: MRng) -> U32:
  match m:
    case MRng{u, lo, hi}: hi

def vz_lo(i: H.I64) -> U32:
  match i:
    case H.I64{hi, lo}: lo

# `z3.BoolVal(x.val)` if `x.dtype == dtypes.bool` else `z3.IntVal(x.val)` (validate.py:75), and
def vz_cint(c: O.Const) -> Maybe<&1, U32>:
  match c:
    case O.CInt{i}: Some{vz_lo(i)}
    case O.CBool{b}: Some{Bool.pick(U32, (b), 1, 0)}
    case _: None{}

def vz_cval.go(a: O.Arg) -> Maybe<&1, U32>:
  match a:
    case O.APy{v}: vz_cint(v)
    case _: None{}

def vz_cval(ar: O.Arena, i: U32) -> Maybe<&1, U32>:
  vz_cval.go(O.Node.arg(O.Arena.node(ar, i)))

def vz_mm.put(cval: Maybe<&1, U32>, m: Maybe<&1, MRng>) -> Maybe<&1, MM>:
  match cval:
    case Some{+v}: Some{MM{v, v}}
    case None{}:
      match m:
        case Some{+r}: Some{MM{MRng.lo(r), MRng.hi(r)}}
        case None{}: None{}

def vz_mm(ar: O.Arena, s: Sol, +i: U32) -> Maybe<&1, MM>:
  vz_mm.put(vz_cval(ar, i), Sol.mm.go(Sol.ms((s)), (i)))

# `range_str` (ops.py:95): the axis IDS joined by `_`, negatives as `m<n>`.
def rs_one(+v: U32) -> String:
  Bool.pick(String, U32.is_eq(U32.and(v, 2147483648), 0), U32.show(v),
            String.concat(["m", U32.show(U32.sub(0, v))]))

def rs_ids.go(+ids: List<&2, U32>, +acc: String, sep: String) -> String:
  match ids:
    case Nil{}: acc
    case h <> t: rs_ids.go(t, String.concat([acc, sep, rs_one(h)]), "_")

def zat.miss(v: String) -> ZAt:
  ZAt{False{}, ZLit{0, False{}}, v}

def zat.hit(t: Z) -> ZAt:
  ZAt{True{}, t, ""}

def zat.of(m: Maybe<&1, Z>, miss: String) -> ZAt:
  match m:
    case Some{t}: zat.hit(t)
    case None{}: zat.miss(miss)

def zm(m: Maybe<&1, Z>, miss: String) -> ZAt:
  match m:
    case Some{t}: zat.hit(t)
    case None{}: zat.miss(miss)

def ZAt.t(a: ZAt) -> Z:
  match a:
    case ZAt{hit, t, v}: t

def ZAt.hit(a: ZAt) -> Bool:
  match a:
    case ZAt{hit, t, v}: hit

def ZAt.v(a: ZAt) -> String:
  match a:
    case ZAt{hit, t, v}: v

def zat.src(+ar: O.Arena, +s: Sol, +self: U32, +n: U32, +rule: String) -> ZAt:
  Bool.pick(ZAt, U32.is_ge(n, U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self))))),
            zat.miss(String.concat([rule, ": ", O.Ops.name(O.Node.op(O.Arena.node(ar, self))), " has ", U32.show(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self))))), " srcs, needs ", U32.show(U32.add(n, 1))])),
            zat.of(Sol.find(s, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(n)), 0)), String.concat([rule, ": ", O.Ops.name(O.Node.op(O.Arena.node(ar, self))), " has ", U32.show(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self))))), " srcs, needs ", U32.show(U32.add(n, 1))])))

def zall(+a: ZAt, +b: ZAt) -> Bool:
  Bool.and(ZAt.hit(a), ZAt.hit(b))

def zwhy(+a: ZAt, +b: ZAt) -> String:
  Bool.pick(String, ZAt.hit(a), ZAt.v(b), ZAt.v(a))

# IDIV IS TRUNCATED, Z3 IS EUCLIDEAN. validate.py:11 -- z3 floors when the
def pow2(+m: U32) -> Bool:
  Bool.and(Bool.not(U32.is_zero(m)), U32.is_eq(U32.and(m, U32.sub(m, 1)), 0))

def bv_max(+a: U32, +b: U32) -> U32:
  Bool.pick(U32, U32.is_gt(a, b), a, b)

def z3_pow(k: U32) -> U32:
  U32.shln(1, U32.to_nat(k))

def z3_bv.put(k: U32, w: Maybe<&1, U32>, a: Z, b: Z) -> Maybe<&1, Z>:
  match w:
    case Some{n}: Some{ZBv{k, n, a, b}}
    case None{}: None{}

def z3_xor.m1(n: Maybe<&1, U32>, t: Z, rest: Maybe<&1, Z>) -> Maybe<&1, Z>:
  match n:
    case Some{v}: Bool.pick(Maybe<&1, Z>, U32.is_eq(v, 4294967295), Some{ZNeg{ZAdd{t, ZLit{1, False{}}}}}, rest)
    case None{}: rest

def z3_scale(is_shr: Bool, +a: Z, +f: U32) -> Z:
  Bool.pick(Z, is_shr, ZDiv{a, ZLit{f, False{}}}, ZMul{a, ZLit{f, False{}}})

def dt_in_ints.go(c: S.Cls) -> Bool:
  match c:
    case S.CUint{}: True{}
    case S.CSint{}: True{}
    case _: False{}

def dt_in_floats.go(c: S.Cls) -> Bool:
  match c:
    case S.CFloat{}: True{}
    case S.CWeakFloat{}: True{}
    case _: False{}

def create_bounded(+s: Sol, +nm: String, vmin: Z, vmax: Z) -> Ren:
  +sym: Z = ZSym{nm, False{}}
  Ren{Sol.add(s, ZAnd{ZGe{sym, vmin}, ZLe{sym, vmax}}), zat.hit(sym)}

def create_var.bound(+s: Sol, m: Maybe<&1, MM>, nm: String, miss: String) -> Ren:
  match m:
    case Some{+r}: create_bounded(s, nm, ZLit{MM.lo(r), False{}}, ZLit{MM.hi(r), False{}})
    case None{}: Ren{s, zat.miss(miss)}

def pa_name(a: O.Arg) -> Maybe<&2, String>:
  match a:
    case O.AParam{pa}: O.ParamArg.name(pa)
    case _: None{}

def DtMin.v(m: DtMin) -> U32:
  match m:
    case DtMin{got, v, isz}: v

def DtMin.isz(m: DtMin) -> U32:
  match m:
    case DtMin{got, v, isz}: isz

def DtMin.got(m: DtMin) -> Bool:
  match m:
    case DtMin{got, v, isz}: got

def ren_7.put(m: Maybe<&1, U32>, is_bool: Bool, +s: Sol) -> Ren:
  match m:
    case Some{v}: Ren{s, zat.hit(ZLit{v, is_bool})}
    case None{}: Ren{s, zat.miss("rule 7: a CONST with no value")}

# (validate.py:12) truncates toward zero and only its `a < 0` arm differs from `z3_floordiv`'s
# `validate.py:47`'s `Ops.MAX: lambda _,a,b: z3.If(a<b, b, a)` was rendered as
def z3why(+a: ZAt, w: String) -> String:
  Bool.pick(String, ZAt.hit(a), w, ZAt.v(a))

def t_invalid.c(c: O.Const) -> Bool:
  match c:
    case O.CInvalid{}: True{}
    case _: False{}

# `tuple(z3_alu)` -- the ELEVEN keys of validate.py:77-48. A list is the honest
def rt(hit: Bool, tag: U32) -> RTag: RTag{hit, tag}

def rt_first(+ts: List<&2, RTag>) -> U32:
  match ts:
    case Nil{}: 10
    case RTag{+hit, tag} <> rest: Bool.pick(U32, hit, tag, rt_first(rest))

def vz_push_srcs.go(+srcs: List<&2, U32>, st: List<&2, VFr>) -> List<&2, VFr>:
  match srcs:
    case Nil{}: st
    case s <> t: vz_push_srcs.go(t, VFr{s, False{}} <> st)

def vz_cache_add(n: U32, t: VTopo) -> VTopo:
  match t:
    case VTopo{cache, stack}: VTopo{List.append(&2, U32, cache, [n]), stack}

# `[:-1]` -- validate.py:37 drops the LAST element and says "assume it is the
def vz_drop_sink(+xs: List<&2, U32>, +ar: O.Arena, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case u <> t:
      vz_drop_sink(t, ar, Bool.pick(List<&2, U32>, O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsSINK{}),
                                    acc, List.append(&2, U32, acc, [u])))

# WALL(p3) validate.py:99  the `{solver.model()}` tail of the sat message. -- BLOCKED: needs `solver.model()`, a Z3 SOLVER OUTPUT on the `z3.sat` branch of the out-of-bounds report (`validate.py:98`). The port has no Z3, and a model cannot be rendered without solving -- which the file says two lines above, so this line is the marker for a documented wall rather than a new gap.
# WALL(p3) validate.py:100  the `{solver.reason_unknown()}` tail. -- BLOCKED: needs `solver.reason_unknown()` on the `z3.unknown` branch -- the same shape as `:99`, the other non-unsat arm.
def bv_max4(+p: MM, +q: MM) -> U32:
  bv_max(bv_max(bit_len(Bool.pick(U32, U32.is_eq(U32.and((MM.hi(p)), 2147483648), 0), (MM.hi(p)), U32.sub(0, (MM.hi(p))))), bit_len(Bool.pick(U32, U32.is_eq(U32.and((MM.hi(q)), 2147483648), 0), (MM.hi(q)), U32.sub(0, (MM.hi(q)))))), bv_max(bit_len(Bool.pick(U32, U32.is_eq(U32.and((MM.lo(p)), 2147483648), 0), (MM.lo(p)), U32.sub(0, (MM.lo(p))))), bit_len(Bool.pick(U32, U32.is_eq(U32.and((MM.lo(q)), 2147483648), 0), (MM.lo(q)), U32.sub(0, (MM.lo(q)))))))

# validate.py:14 -- THE WIDTH IS THE NARROWEST ONE THAT FITS BOTH SIDES IN
def wv(m: Maybe<&1, U32>) -> Wv:
  match m:
    case Some{w}: Wv{True{}, w}
    case None{}: Wv{False{}, 0}

def Wv.got(w: Wv) -> Bool:
  match w:
    case Wv{got, w}: got

def Wv.w(w: Wv) -> U32:
  match w:
    case Wv{got, w}: w

# `x ^ -1 = -(x+1)` IS BITWISE NOT. validate.py:20 -- the constant `-1` case
# FACTOR OUT THE MINIMUM COUNT, THEN THE VARYING BITS. validate.py:35 -- a
# GATE's dtype half, validate.py:83-84. It is `Dt.is_int or Dt.is_bool` and NOT
def vz_dt(fx: F.Folded, i: U32) -> S.Dt:
  match fx:
    case F.Folded{ar, tb}: Maybe.default(&2, S.Dt, (F.fold.dt(ar, tb, i)), S.void())

def ren_3_defines(op: O.Op) -> Bool:
  match op:
    case O.OpsPARAM{}: True{}
    case O.OpsBUFFER{}: True{}
    case O.OpsALLOC{}: True{}
    case _: False{}

def ren_5.dmin(m: Maybe<&2, U32>, +isz: U32) -> DtMin:
  match m:
    case Some{v}: DtMin{Bool.not(U32.is_gt(isz, 4)), v, isz}
    case None{}: DtMin{False{}, 0, isz}

def t_invalid.arg(a: O.Arg) -> Bool:
  match a:
    case O.APy{v}: t_invalid.c(v)
    case _: False{}

def vz_not_mem(op: O.Op) -> Bool:
  match op:
    case O.OpsAFTER{}: False{}
    case O.OpsSHRINK{}: False{}
    case O.OpsALLOC{}: False{}
    case O.OpsBUFFER{}: False{}
    case _: True{}

def vz_push_srcs(+srcs: List<&2, U32>, st: List<&2, VFr>) -> List<&2, VFr>:
  vz_push_srcs.go(List.reverse(&2, U32, srcs), st)

def vz_push(ar: O.Arena, +n: U32, +t: VTopo) -> VTopo:
  match t:
    case VTopo{cache, stack}: VTopo{cache, vz_push_srcs(O.Node.src(O.Arena.node(ar, n)), VFr{n, True{}} <> stack)}

# `ops.py:302` is `if node in cache: continue` -- a THIRD branch, checked on EVERY pop before
def vz_vs(acc: Vz) -> List<&2, String>:
  match acc:
    case Vz{s, vs}: vs

def vz_cs(acc: Vz) -> List<&2, Z>:
  match acc:
    case Vz{s, vs}: Sol.cs(s)

def vz_s(acc: Vz) -> Sol:
  match acc:
    case Vz{s, vs}: s

def z3_shift.go(k: Nat, +is_shr: Bool, +a: Z, +b: Z, +lo: U32, +i: U32) -> Z:
  match k:
    case 0n: ZIf{ZLt{(b), ZLit{0, False{}}}, ZFresh{"invalid_shift"}, (a)}
    case 1n+p: z3_shift.go(p, is_shr, ZIf{ZEq{ZMod{ZDiv{ZSub{b, ZLit{lo, False{}}}, ZLit{z3_pow(i), False{}}}, ZLit{1, False{}}}, ZLit{1, False{}}}, z3_scale((is_shr), (a), z3_pow(z3_pow((i)))), (a)}, b, lo, U32.add(i, 1))

def t_invalid.go(op: O.Op, a: O.Arg) -> Bool:
  match op:
    case O.OpsCONST{}: t_invalid.arg(a)
    case _: False{}

def ren_10.go(op: O.Op, +ar: O.Arena, +s: Sol, +self: U32) -> Ren:
  match op:
    case O.OpsADD{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))), Ren{s, zat.hit(Bool.pick(Z, U32.is_eq(1, 1), ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(1, 2), ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(1, 3), ZMul{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(1, 4), z3_lt((ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))), Bool.pick(Z, U32.is_eq(1, 5), ZNe{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, ZEq{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}))))))}, Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))))})
    case O.OpsSUB{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))), Ren{s, zat.hit(Bool.pick(Z, U32.is_eq(2, 1), ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(2, 2), ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(2, 3), ZMul{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(2, 4), z3_lt((ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))), Bool.pick(Z, U32.is_eq(2, 5), ZNe{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, ZEq{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}))))))}, Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))))})
    case O.OpsMUL{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))), Ren{s, zat.hit(Bool.pick(Z, U32.is_eq(3, 1), ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(3, 2), ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(3, 3), ZMul{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(3, 4), z3_lt((ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))), Bool.pick(Z, U32.is_eq(3, 5), ZNe{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, ZEq{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}))))))}, Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))))})
    case O.OpsCMPLT{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))), Ren{s, zat.hit(Bool.pick(Z, U32.is_eq(4, 1), ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(4, 2), ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(4, 3), ZMul{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(4, 4), z3_lt((ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))), Bool.pick(Z, U32.is_eq(4, 5), ZNe{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, ZEq{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}))))))}, Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))))})
    case O.OpsCMPNE{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))), Ren{s, zat.hit(Bool.pick(Z, U32.is_eq(5, 1), ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(5, 2), ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(5, 3), ZMul{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(5, 4), z3_lt((ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))), Bool.pick(Z, U32.is_eq(5, 5), ZNe{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, ZEq{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}))))))}, Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))))})
    case O.OpsCMPEQ{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))), Ren{s, zat.hit(Bool.pick(Z, U32.is_eq(6, 1), ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(6, 2), ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(6, 3), ZMul{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, Bool.pick(Z, U32.is_eq(6, 4), z3_lt((ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))), Bool.pick(Z, U32.is_eq(6, 5), ZNe{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}, ZEq{(ZAt.t(zat.src(ar, s, self, 0, "rule 10 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 10 src1")))}))))))}, Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))))})
    case O.OpsNEG{}: Bool.pick(Ren, ZAt.hit((zat.src((ar), (s), (self), 0, "rule 10 src0"))), Ren{((s)), zat.hit(ZNeg{ZAt.t((zat.src((ar), (s), (self), 0, "rule 10 src0")))})}, Ren{((s)), (zat.src((ar), (s), (self), 0, "rule 10 src0"))})
    case O.OpsMULACC{}:
                        Bool.pick(Ren, Bool.and(zall((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1"))), ZAt.hit((zat.src(ar, s, self, 2, "rule 10 src2")))), Ren{s, zat.hit(ZAdd{ZMul{ZAt.t((zat.src(ar, s, self, 0, "rule 10 src0"))), ZAt.t((zat.src(ar, s, self, 1, "rule 10 src1")))}, ZAt.t((zat.src(ar, s, self, 2, "rule 10 src2")))})}, Ren{s, zat.miss(z3why((zat.src(ar, s, self, 2, "rule 10 src2")), zwhy((zat.src(ar, s, self, 0, "rule 10 src0")), (zat.src(ar, s, self, 1, "rule 10 src1")))))})
    case _: Ren{s, zat.miss(String.concat([(O.Ops.name(O.Node.op(O.Arena.node(ar, self)))), " is not supported by z3"]))}

def vz_step.vis(+ar: O.Arena, +fx: F.Folded, +n: U32, visited: Bool, +rest: List<&2, VFr>, +cache: List<&2, U32>) -> VTopo:
  match visited:
    case True{}: vz_cache_add(n, VTopo{cache, rest})
    case False{}: Bool.pick(VTopo, List.contains(U32, U32.is_eq, cache, n), VTopo{cache, rest}, Bool.pick(VTopo, Bool.and(vz_not_mem((O.Node.op(O.Arena.node(ar, n)))), Bool.or(Bool.or(S.Dt.is_int(((vz_dt(fx, n)))), S.Dt.is_bool(((vz_dt(fx, n))))), O.eq_op((O.Node.op(O.Arena.node(ar, n))), O.OpsSINK{}))), vz_push(ar, n, VTopo{cache, rest}), VTopo{cache, rest}))

def vz_step(ar: O.Arena, +fx: F.Folded, t: VTopo) -> VTopo:
  match t:
    case VTopo{cache, stack}:
      match stack:
        case Nil{}: t
        case VFr{n, seen} <> rest: vz_step.vis(ar, fx, n, seen, rest, cache)

def vz_one.hit(+acc: Vz, +s: Sol, +a: ZAt, u: U32) -> Vz:
  Bool.pick(Vz, ZAt.hit(a),
            Vz{Sol{Sol.cs((s)), List.append(&2, Bind, Sol.es((s)), [Bind{(u), (ZAt.t(a))}]), Sol.ms((s))}, vz_vs(acc)},
            Vz{s, List.append(&2, String, vz_vs(acc), [ZAt.v(a)])})

# `solver.add(z3_mask)` -- validate.py:95, and it is the reason every CPython constraint list
# A BITCAST BETWEEN INTS WRAPS. validate.py:72 -- z3 integers are unbounded, so
def vz_topo(fuel: Nat, +ar: O.Arena, +fx: F.Folded, t: VTopo) -> List<&2, U32>:
  match fuel:
    case 0n:
             match t:
               case VTopo{cache, stack}: cache
    case 1n+p: vz_topo(p, ar, fx, vz_step(ar, fx, t))

def vz_one.put(+acc: Vz, r: Ren, u: U32) -> Vz:
  match r:
    case Ren{s, a}: vz_one.hit(acc, s, a, u)

def ren_9.sh.put(+is_shr: Bool, +a: ZAt, +b: ZAt, m: Maybe<&1, MM>, +s: Sol) -> Ren:
  match m:
    case Some{+r}: Bool.pick(Ren, zall((a), (b)), (Ren{(s), zat.hit(z3_shift.go(U32.to_nat(Bool.pick(U32, U32.is_le((MM.hi(r)), (Bool.pick(U32, U32.is_eq(U32.and((MM.lo(r)), 2147483648), 0), (MM.lo(r)), 0))), 0, bit_len(U32.sub((MM.hi(r)), (Bool.pick(U32, U32.is_eq(U32.and((MM.lo(r)), 2147483648), 0), (MM.lo(r)), 0)))))), is_shr, z3_scale(is_shr, (ZAt.t(a)), z3_pow(Bool.pick(U32, U32.is_eq(U32.and((MM.lo(r)), 2147483648), 0), (MM.lo(r)), 0))), (ZAt.t(b)), (Bool.pick(U32, U32.is_eq(U32.and((MM.lo(r)), 2147483648), 0), (MM.lo(r)), 0)), 0))}), Ren{(s), zat.miss(zwhy((a), (b)))})
    case None{}: Ren{s, zat.miss("rule 9 z3_shift: unknown bounds for src[1]")}

def z3_and.bv(+w: Wv, +a: Z, +b: Z) -> Maybe<&1, Z>:
  Bool.pick(Maybe<&1, Z>, Wv.got(w), z3_bv.put(bv_and(), Some{Wv.w(w)}, a, b), None{})

def z3_and.pw7(+v: U32, +w: Wv, +a: Z) -> Maybe<&1, Z>:
  Bool.pick(Maybe<&1, Z>, pow2(U32.add(v, 1)),
            Some{ZMod{a, ZLit{U32.add(v, 1), False{}}}}, Bool.pick(Maybe<&1, Z>, pow2(U32.sub(0, v)), Some{ZSub{a, ZMod{a, ZLit{U32.sub(0, v), False{}}}}}, z3_and.bv(w, a, ZLit{v, False{}})))

def wv0(w: Wv) -> Maybe<&1, U32>:
  match w:
    case Wv{got, w}: Some{w}
    case _: None{}

# MASKING IS ARITHMETIC WHEN THE MASK IS A POWER OF TWO. validate.py:28 --
def ren_9.bv.z(zero: Bool, one: Bool, +a: ZAt, +b: ZAt, +w: Wv) -> Maybe<&1, Z>:
  Bool.pick(Maybe<&1, Z>, zero, Bool.pick(Maybe<&1, Z>, Z.is_b((ZAt.t(a))), Some{ZAnd{(ZAt.t(a)), (ZAt.t(b))}}, Bool.pick(Maybe<&1, Z>, (Z.is_num((ZAt.t(a)))), Bool.pick(Maybe<&1, Z>, (Z.is_num(ZAt.t(b))), H.when_some(&1, &1, U32, Maybe<&1, Z>, (Z.num(ZAt.t(a))), v => z3_and.pw7(v, (wv(wv0(wv(wv0(w))))), (ZAt.t(b))), z3_and.bv((wv(wv0(wv(wv0(w))))), (ZAt.t(b)), ZLit{0, False{}})), z3_and.bv((wv(wv0(wv(wv0(w))))), (ZAt.t(b)), ZLit{0, False{}})), Bool.pick(Maybe<&1, Z>, (Z.is_num(ZAt.t(b))), H.when_some(&1, &1, U32, Maybe<&1, Z>, (Z.num(ZAt.t(b))), v => z3_and.pw7(v, (wv(wv0(wv(wv0(w))))), (ZAt.t(a))), z3_and.bv((wv(wv0(wv(wv0(w))))), (ZAt.t(a)), ZLit{0, False{}})), z3_and.bv((wv(wv0(wv(wv0(w))))), (ZAt.t(a)), ZLit{0, False{}})))),
    Bool.pick(Maybe<&1, Z>, one, Bool.pick(Maybe<&1, Z>, Z.is_b((ZAt.t(a))), Some{ZOr{(ZAt.t(a)), (ZAt.t(b))}}, z3_bv.put((bv_or()), ((wv0(w))), ((ZAt.t(a))), ((ZAt.t(b))))), Bool.pick(Maybe<&1, Z>, (Z.is_b((ZAt.t(a)))), Some{ZXor{(ZAt.t(a)), (ZAt.t(b))}}, z3_xor.m1((Z.num((ZAt.t(a)))), (ZAt.t(b)), (z3_xor.m1(Z.num((ZAt.t(b))), (ZAt.t(a)), Bool.pick(Maybe<&1, Z>, Wv.got(w), z3_bv.put((bv_xor()), Some{Wv.w(w)}, (ZAt.t(a)), (ZAt.t(b))), None{})))))))

def ren_9.go(op: O.Op, +ar: O.Arena, +s: Sol, +self: U32) -> Ren:
  match op:
    case O.OpsTRUNCMOD{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))), Ren{s, zat.hit(Bool.pick(Z, U32.is_eq(1, 2), ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZNeg{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0")))}, ZNeg{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}}, Bool.pick(Z, U32.is_eq(1, 1), ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZMul{ZIf{ZLt{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZLit{0, False{}}}, ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZSub{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZAdd{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, Bool.pick(Z, U32.is_eq(1, 4), ZIf{ZLt{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZLit{0, False{}}}, ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZSub{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZAdd{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZMul{ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZNeg{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0")))}, ZNeg{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}))))}, Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))))})
    case O.OpsTRUNCDIV{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))), Ren{s, zat.hit(Bool.pick(Z, U32.is_eq(4, 2), ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZNeg{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0")))}, ZNeg{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}}, Bool.pick(Z, U32.is_eq(4, 1), ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZMul{ZIf{ZLt{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZLit{0, False{}}}, ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZSub{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZAdd{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, Bool.pick(Z, U32.is_eq(4, 4), ZIf{ZLt{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZLit{0, False{}}}, ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZSub{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZAdd{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZMul{ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZNeg{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0")))}, ZNeg{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}))))}, Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))))})
    case O.OpsDIV{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))), Ren{s, zat.hit(Bool.pick(Z, U32.is_eq(2, 2), ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZNeg{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0")))}, ZNeg{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}}, Bool.pick(Z, U32.is_eq(2, 1), ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZMul{ZIf{ZLt{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZLit{0, False{}}}, ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZSub{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZAdd{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, Bool.pick(Z, U32.is_eq(2, 4), ZIf{ZLt{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZLit{0, False{}}}, ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZSub{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZAdd{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZMul{ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZNeg{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0")))}, ZNeg{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}))))}, Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))))})
    case O.OpsMOD{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))), Ren{s, zat.hit(Bool.pick(Z, U32.is_eq(3, 2), ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZNeg{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0")))}, ZNeg{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}}, Bool.pick(Z, U32.is_eq(3, 1), ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZMul{ZIf{ZLt{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZLit{0, False{}}}, ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZSub{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZAdd{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, Bool.pick(Z, U32.is_eq(3, 4), ZIf{ZLt{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZLit{0, False{}}}, ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{ZAdd{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZSub{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZAdd{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{1, False{}}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}, ZSub{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), ZMul{ZIf{ZGt{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), ZLit{0, False{}}}, ZDiv{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}, ZDiv{ZNeg{(ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0")))}, ZNeg{(ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}}, (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))}}))))}, Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))))})
    case O.OpsMAX{}:
                     Bool.pick(Ren, zall(zat.src(ar, s, self, 0, "rule 9 src0"), zat.src(ar, s, self, 1, "rule 9 src1")),
                               Ren{s, zat.hit(ZIf{z3_lt((ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0"))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1")))), (ZAt.t(zat.src(ar, s, self, 1, "rule 9 src1"))), (ZAt.t(zat.src(ar, s, self, 0, "rule 9 src0")))})},
                               Ren{s, zat.miss(zwhy(zat.src(ar, s, self, 0, "rule 9 src0"), zat.src(ar, s, self, 1, "rule 9 src1")))})
    case O.OpsWHERE{}: Bool.pick(Ren, Bool.and(ZAt.hit(zat.src(ar, s, self, 0, "rule 9 cond")), zall((zat.src(ar, s, self, 1, "rule 9 a")), (zat.src(ar, s, self, 2, "rule 9 b")))), Ren{(s), zat.hit(ZIf{ZAt.t(zat.src(ar, s, self, 0, "rule 9 cond")), ZAt.t(zat.src(ar, s, self, 1, "rule 9 a")), ZAt.t(zat.src(ar, s, self, 2, "rule 9 b"))})}, Ren{(s), zat.miss(z3why((zat.src(ar, s, self, 0, "rule 9 cond")), zwhy((zat.src(ar, s, self, 1, "rule 9 a")), (zat.src(ar, s, self, 2, "rule 9 b")))))})
    case O.OpsAND{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))), (Ren{s, zm(ren_9.bv.z(U32.is_eq((bv_and()), bv_and()), U32.is_eq((bv_and()), bv_or()), (zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1")), wv(H.when_some(&1, &1, MM, Maybe<&1, U32>, (vz_mm(ar, s, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), p => H.when_some(&1, &1, MM, Maybe<&1, U32>, (vz_mm(ar, s, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))), q => Some{U32.add(1, bv_max4((p), q))}, None{}), None{}))), "rule 9: unknown bounds for the bit-blast width")}), Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))))})
    case O.OpsOR{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))), (Ren{s, zm(ren_9.bv.z(U32.is_eq((bv_or()), bv_and()), U32.is_eq((bv_or()), bv_or()), (zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1")), wv(H.when_some(&1, &1, MM, Maybe<&1, U32>, (vz_mm(ar, s, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), p => H.when_some(&1, &1, MM, Maybe<&1, U32>, (vz_mm(ar, s, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))), q => Some{U32.add(1, bv_max4((p), q))}, None{}), None{}))), "rule 9: unknown bounds for the bit-blast width")}), Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))))})
    case O.OpsXOR{}: Bool.pick(Ren, zall((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))), (Ren{s, zm(ren_9.bv.z(U32.is_eq((bv_xor()), bv_and()), U32.is_eq((bv_xor()), bv_or()), (zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1")), wv(H.when_some(&1, &1, MM, Maybe<&1, U32>, (vz_mm(ar, s, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), p => H.when_some(&1, &1, MM, Maybe<&1, U32>, (vz_mm(ar, s, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))), q => Some{U32.add(1, bv_max4((p), q))}, None{}), None{}))), "rule 9: unknown bounds for the bit-blast width")}), Ren{s, zat.miss(zwhy((zat.src(ar, s, self, 0, "rule 9 src0")), (zat.src(ar, s, self, 1, "rule 9 src1"))))})
    case O.OpsSHL{}: ren_9.sh.put((False{}), zat.src(ar, s, self, 0, "rule 9 a"), zat.src(ar, s, self, 1, "rule 9 b"), vz_mm(ar, s, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0)), s)
    case O.OpsSHR{}: ren_9.sh.put((True{}), zat.src(ar, s, self, 0, "rule 9 a"), zat.src(ar, s, self, 1, "rule 9 b"), vz_mm(ar, s, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0)), s)
    case _: Bool.pick(Ren, Bool.and(ZAt.hit(zat.src(ar, s, self, 0, "rule 9 cond")), zall((zat.src(ar, s, self, 1, "rule 9 a")), (zat.src(ar, s, self, 2, "rule 9 b")))), Ren{(s), zat.hit(ZIf{ZAt.t(zat.src(ar, s, self, 0, "rule 9 cond")), ZAt.t(zat.src(ar, s, self, 1, "rule 9 a")), ZAt.t(zat.src(ar, s, self, 2, "rule 9 b"))})}, Ren{(s), zat.miss(z3why((zat.src(ar, s, self, 0, "rule 9 cond")), zwhy((zat.src(ar, s, self, 1, "rule 9 a")), (zat.src(ar, s, self, 2, "rule 9 b")))))})

def Rep.vs(r: Rep) -> List<&2, String>:
  match r:
    case Rep{sz, vs, cs, term}: vs

def Rep.cs(r: Rep) -> String:
  match r:
    case Rep{sz, vs, cs, term}: cs

def Rep.term(r: Rep) -> String:
  match r:
    case Rep{sz, vs, cs, term}: term

def vs_str.go(+vs: List<&2, String>, +acc: String, sep: String) -> String:
  match vs:
    case Nil{}: acc
    case h <> t: vs_str.go(t, String.concat([acc, sep, h]), "; ")

def vs_str(vs: List<&2, String>) -> String:
  vs_str.go(vs, "", "")

def n_vs(vs: List<&2, String>) -> U32:
  U32.from_nat(List.length(&2, String, vs))

def row(+r: Rep) -> String:
  String.concat([Rep.cs(r), " | ", Rep.term(r), " | ", vs_str(Rep.vs(r)), " | ",
                 U32.show(n_vs(Rep.vs(r)))])

# `UOp.variable(name, vmin, vmax)` -- ops.py:669. The node is a PARAM, so
def fx_var(+ar: O.Arena, slot: U32, nm: String, dtype: S.Dt) -> O.Found:
  O.UOp.new.param(ar, O.OpsPARAM{}, None{}, O.AParam{O.ParamArg{slot, dtype, None{}, Some{nm}, S.AGlobal{}, None{}, False{}, None{}, None{}, False{}, None{}, None{}}}, O.TNone{})

def mm_i(n: U32, lo: U32, hi: U32) -> List<&2, MRng>:
  [MRng{n, lo, hi}]

def fx_const(ar: O.Arena, v: U32) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_hi_lo(0, v)}}, O.TNone{})

def fx_const_bool(ar: O.Arena, b: Bool) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CBool{b}}, O.TNone{})

def fx_const_invalid(ar: O.Arena) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}}, O.TNone{})

# type (ops.py:97), which is why `dv_range_global` and `dv_range_loop` must print
def fx_range(+ar: O.Arena, n: U32, ids: List<&2, U32>, at: O.AxisType) -> O.Found:
  +e = fx_const(ar, n)
  O.UOp.new.shp(O.Found.ar(e), O.OpsRANGE{}, [O.Found.i(e)], O.ARange{ids, at}, O.TNone{}, 0)

def dv_bin(+ar: O.Arena, op: O.Op, hi: U32, k: U32) -> O.Found:
  +r = fx_range(ar, hi, [0], O.AXIS_GLOBAL{})
  +c = fx_const(O.Found.ar(r), k)
  O.UOp.new(O.Found.ar(c), op, [O.Found.i(r), O.Found.i(c)], O.ANone{}, O.TNone{})

def dv_and.mm2(+ar: O.Arena, +t: O.Found) -> List<&2, MRng>:
  mm_i(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, O.Found.i(t))), U32.to_nat(0)), 0), 0, 99)

def dv_and.mm(+ar: O.Arena, +t: O.Found) -> List<&2, MRng>:
  dv_and.mm2(ar, t)

def range_str.go(a: O.Arg) -> String:
  match a:
    case O.ARange{ids, at}: rs_ids.go((ids), "", "")
    case _: ""

def range_str(ar: O.Arena, i: U32) -> String:
  range_str.go(O.Node.arg(O.Arena.node(ar, i)))

def ren_2_name.go(op: O.Op, +ar: O.Arena, i: U32) -> String:
  match op:
    case O.OpsSPECIAL{}: range_str.go(O.Node.arg(O.Arena.node(ar, i)))
    case _: String.concat(["r", range_str(ar, i)])

def ren_dispatch(tag: U32, +ar: O.Arena, +fx: F.Folded, +s: Sol, +self: U32) -> Ren:
  match tag:
    case 0: Bool.pick(Ren, zall((zat.src((ar), (s), (self), 0, "rule 1 cond")), (zat.src((ar), (s), (self), 1, "rule 1 x"))), Ren{Sol.add(((s)), ZAt.t((zat.src((ar), (s), (self), 0, "rule 1 cond")))), (zat.src((ar), (s), (self), 1, "rule 1 x"))}, Ren{((s)), zat.miss(zwhy((zat.src((ar), (s), (self), 0, "rule 1 cond")), (zat.src((ar), (s), (self), 1, "rule 1 x"))))})
    case 1: Bool.pick(Ren, ZAt.hit((zat.src((ar), (s), (self), 0, "rule 2 vmax"))), create_bounded(((s)), (ren_2_name.go(O.Node.op(O.Arena.node(((ar)), ((self)))), ((ar)), ((self)))), ZLit{0, False{}}, ZSub{ZAt.t((zat.src((ar), (s), (self), 0, "rule 2 vmax"))), ZLit{1, False{}}}), Ren{((s)), (zat.src((ar), (s), (self), 0, "rule 2 vmax"))})
    case 2:
            Bool.pick(Ren, (S.Dt.is_bool(vz_dt(fx, self))), Ren{s, zat.hit(ZSym{(Bool.pick(String, ren_3_defines(O.Node.op(O.Arena.node(ar, self))), Maybe.default(&2, String, (pa_name(O.Node.arg(O.Arena.node((ar), (self))))), "null"), String.concat([String.to_lower(O.Ops.name.of(O.Node.op(O.Arena.node(ar, self)))), U32.show(Sol.n(s))]))), True{}})}, create_var.bound(s, (vz_mm(ar, s, self)), (Bool.pick(String, ren_3_defines(O.Node.op(O.Arena.node(ar, self))), Maybe.default(&2, String, (pa_name(O.Node.arg(O.Arena.node((ar), (self))))), "null"), String.concat([String.to_lower(O.Ops.name.of(O.Node.op(O.Arena.node(ar, self)))), U32.show(Sol.n(s))]))), ("rule 3 create_var: unknown bounds")))
    case 3:
            Bool.pick(Ren, (S.Dt.is_bool(vz_dt(fx, self))), Ren{s, zat.hit(ZSym{(String.concat([String.to_lower(O.Ops.name.of(O.Node.op(O.Arena.node(ar, self)))), U32.show(Sol.n(s))])), True{}})}, create_var.bound(s, (vz_mm(ar, s, self)), (String.concat([String.to_lower(O.Ops.name.of(O.Node.op(O.Arena.node(ar, self)))), U32.show(Sol.n(s))])), ("rule 4 create_var: unknown bounds")))
    case 4:
            Bool.pick(Ren, Bool.and(DtMin.got((ren_5.dmin(S.Dt.min(vz_dt(fx, self)), S.Dt.itemsize(vz_dt(fx, self))))), ZAt.hit((zat.src(ar, s, self, 0, "rule 5 x")))), (Ren{s, zat.hit(ZAdd{ZMod{ZSub{ZAt.t(zat.src(ar, s, self, 0, "rule 5 x")), ZLit{DtMin.v(ren_5.dmin(S.Dt.min(vz_dt(fx, self)), S.Dt.itemsize(vz_dt(fx, self)))), False{}}}, ZLit{z3_pow(U32.mul(8, DtMin.isz(ren_5.dmin(S.Dt.min(vz_dt(fx, self)), S.Dt.itemsize(vz_dt(fx, self)))))), False{}}}, ZLit{DtMin.v(ren_5.dmin(S.Dt.min(vz_dt(fx, self)), S.Dt.itemsize(vz_dt(fx, self)))), False{}}})}), (Ren{s, zat.miss(Bool.pick(String, DtMin.got(ren_5.dmin(S.Dt.min(vz_dt(fx, self)), S.Dt.itemsize(vz_dt(fx, self)))), String.concat(["rule 5: a ", U32.show(DtMin.isz(ren_5.dmin(S.Dt.min(vz_dt(fx, self)), S.Dt.itemsize(vz_dt(fx, self))))), "-byte dtype wraps mod 2^64, U32 cannot; ", (ZAt.v(zat.src(ar, s, self, 0, "rule 5 x")))]), String.concat(["rule 5: a ", U32.show(DtMin.isz(ren_5.dmin(S.Dt.min(vz_dt(fx, self)), S.Dt.itemsize(vz_dt(fx, self))))), "-byte dtype has no U32 min; ", (ZAt.v(zat.src(ar, s, self, 0, "rule 5 x")))])))}))
    case 5: Ren{(s), zat.hit(ZSym{"Invalid", False{}})}
    case 6: ren_7.put(vz_cval((ar), (self)), S.Dt.is_bool(vz_dt((fx), (self))), (s))
    case 7:
            Bool.pick(Ren, ZAt.hit((zat.src(ar, s, self, 0, "rule 8 x"))), Ren{s, zat.hit(Bool.pick(Z, Bool.pick(Bool, (S.Dt.is_bool(vz_dt(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))), (S.Dt.is_bool(vz_dt(fx, self))), Bool.not((S.Dt.is_bool(vz_dt(fx, self))))), (ZAt.t((zat.src(ar, s, self, 0, "rule 8 x")))), ZNeZ{(ZAt.t((zat.src(ar, s, self, 0, "rule 8 x"))))}))}, Ren{s, (zat.src(ar, s, self, 0, "rule 8 x"))})
    case 8: ren_9.go(O.Node.op(O.Arena.node((ar), (self))), (ar), (s), (self))
    case 9: ren_10.go(O.Node.op(O.Arena.node((ar), (self))), (ar), (s), (self))
    case _: Ren{(s), zat.miss(String.concat([O.Ops.name(O.Node.op(O.Arena.node((ar), (self)))), " is not supported by z3"]))}

def ren(+ar: O.Arena, +fx: F.Folded, +s: Sol, +self: U32) -> Ren:
  ren_dispatch(rt_first([rt(Bool.and(O.eq_op(O.Node.op(O.Arena.node((ar), (self))), O.OpsWHERE{}), Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((ar), (self))))), 3), t_invalid.go(O.Node.op(O.Arena.node(((ar)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((ar), (self))), U32.to_nat(2)), 0)))), O.Node.arg(O.Arena.node(((ar)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((ar), (self))), U32.to_nat(2)), 0))))))), 0), rt(Bool.or(O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsSPECIAL{}), O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsRANGE{})), 1), rt(Bool.or(O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsLOAD{}), ren_3_defines((O.Node.op(O.Arena.node((ar), (self)))))), 2), rt(Bool.and(Bool.and(Bool.or(Bool.or(O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsCAST{}), O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsBITCAST{})), Bool.or(O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsCMPLT{}), Bool.or(O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsCMPNE{}), O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsCMPEQ{})))), U32.is_ge(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((ar), (self))))), 1)), dt_in_floats.go(S.Dt.cls((vz_dt((fx), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((ar), (self))), U32.to_nat(0)), 0)))))), 3), rt(Bool.and(Bool.and(Bool.and(Bool.or(Bool.or(O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsCAST{}), O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsBITCAST{})), Bool.or(O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsCMPLT{}), Bool.or(O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsCMPNE{}), O.eq_op((O.Node.op(O.Arena.node((ar), (self)))), O.OpsCMPEQ{})))), U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((ar), (self))))), 1)), dt_in_ints.go(S.Dt.cls(vz_dt((fx), (self))))), dt_in_ints.go(S.Dt.cls(vz_dt((fx), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((ar), (self))), U32.to_nat(0)), 0))))), 4), rt(Bool.and(O.eq_op(O.Node.op(O.Arena.node((ar), (self))), O.OpsCONST{}), t_invalid.arg((O.Node.arg(O.Arena.node((ar), (self)))))), 5), rt(O.eq_op(O.Node.op(O.Arena.node((ar), (self))), O.OpsCONST{}), 6), rt(Bool.and(O.eq_op(O.Node.op(O.Arena.node((ar), (self))), O.OpsCAST{}), U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((ar), (self))))), 1)), 7), rt(List.contains(O.Op, O.eq_op, [O.OpsTRUNCMOD{}, O.OpsTRUNCDIV{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsWHERE{}, O.OpsMAX{}, O.OpsAND{}, O.OpsOR{}, O.OpsXOR{}, O.OpsSHL{}, O.OpsSHR{}], O.Node.op(O.Arena.node((ar), (self)))), 8), rt(O.GroupOp.alu(O.Node.op(O.Arena.node((ar), (self)))), 9)]), ar, fx, s, self)

def vz_walk(todo: List<&2, U32>, +ar: O.Arena, +fx: F.Folded, +acc: Vz) -> Vz:
  match todo:
    case Nil{}: acc
    case +u <> t: vz_walk(t, ar, fx, vz_one.put(acc, ren(ar, fx, vz_s(acc), u), u))

def uops_to_z3.sink(+ar: O.Arena, +ms: List<&2, MRng>, idx: U32, gate: U32) -> Vz:
  +gt: U32 = gate
  +snk: O.Found = O.UOp.new(ar, O.OpsSINK{}, [idx, gt], O.ANone{}, O.TNone{})
  +s: Sol = vz_s(vz_walk(vz_drop_sink(vz_topo(O.Arena.budget(O.Found.ar(snk)), (O.Found.ar(snk)), F.folded(O.Found.ar(snk)), VTopo{Nil{}, [VFr{O.Found.i(snk), False{}}]}), (O.Found.ar(snk)), Nil{}), (O.Found.ar(snk)), F.folded(O.Found.ar(snk)), Vz{Sol{Nil{}, Nil{}, (ms)}, Nil{}})) Vz{Sol.add(s, Maybe.default(&1, Z, (Sol.find(s, gt)), ZSym{String.concat(["dv_mask_missing@", U32.show(gt), "/n=", U32.show(Sol.n(s))]), False{}})), vz_vs(vz_walk(vz_drop_sink(vz_topo(O.Arena.budget(O.Found.ar(snk)), (O.Found.ar(snk)), F.folded(O.Found.ar(snk)), VTopo{Nil{}, [VFr{O.Found.i(snk), False{}}]}), (O.Found.ar(snk)), Nil{}), (O.Found.ar(snk)), F.folded(O.Found.ar(snk)), Vz{Sol{Nil{}, Nil{}, (ms)}, Nil{}}))}

def dv2(+nm: String, +t: O.Found, +g: O.Found, +ms: List<&2, MRng>) -> String:
  +r: Rep = Rep{(16), vz_vs(uops_to_z3.sink((O.Found.ar(g)), (ms), (O.Found.i(t)), (O.Found.i(g)))), cs_str.go((vz_cs(uops_to_z3.sink((O.Found.ar(g)), (ms), (O.Found.i(t)), (O.Found.i(g))))), "", ""), H.when_some(&1, &2, Z, String, (Sol.find(vz_s(uops_to_z3.sink((O.Found.ar(g)), (ms), (O.Found.i(t)), (O.Found.i(g)))), (O.Found.i(t)))), t => Z.str(t), "")} String.concat([nm, " = ", row(r), "\n", String.concat([nm, "_cs = ", Rep.cs(r), "\n"]), String.concat([nm, "_term = ", Rep.term(r), "\n", nm, "_term_nb = ", Rep.term(r), "\n"]), String.concat([nm, "_n = ", U32.show(n_vs(Rep.vs(r))), "\n"]), String.concat([nm, "_msg = ", vs_str(Rep.vs(r))])])

def dv_var.of(+ar: O.Arena, nm: String, lo: U32, hi: U32) -> String:
  +v = fx_var(ar, 0, "i", S.int32())
  +g = fx_const_bool(O.Found.ar(v), True{})
  dv2(nm, v, g, mm_i(O.Found.i(v), lo, hi))

# row is `ops.py:83-84`'s `lst` as an op SEQUENCE, so before the fix it read
def vz_ops.go(+xs: List<&2, U32>, +ar: O.Arena, acc: String) -> String:
  match xs:
    case Nil{}: acc
    case h <> t: vz_ops.go(t, ar, String.concat([acc, O.Ops.name(O.Node.op(O.Arena.node(ar, h))), " "]))

def vz_walk_ops(nm: String, +ar: O.Arena, idx: U32, gate: U32) -> String:
  +snk: O.Found = O.UOp.new(ar, O.OpsSINK{}, [idx, gate], O.ANone{}, O.TNone{})
  +a: O.Arena = O.Found.ar(snk)
  +b: String = nm
  String.concat(["\n", b, "_walk = ",
                 vz_ops.go(vz_drop_sink(vz_topo(O.Arena.budget(a), a, F.folded(a),
                                                VTopo{Nil{}, [VFr{O.Found.i(snk), False{}}]}), a, Nil{}), a, "")])

def dv_const_ok() -> String:
  +t = fx_const((O.Arena.empty()), 15)
  +g = fx_const_bool(O.Found.ar(t), True{})
  dv2(("dv_const_ok"), t, g, Nil{})

def dv_var() -> String:
  dv_var.of(O.Arena.empty(), "dv_var", 0, 15)

def dv_var_neg() -> String:
  dv_var.of(O.Arena.empty(), "dv_var_neg", 4294967291, 10)

def dv_shr2() -> String:
  +t = dv_bin((O.Arena.empty()), O.OpsSHR{}, 64, 2)
  +g = fx_const_bool(O.Found.ar(t), True{})
  dv2(("dv_shr2"), t, g, dv_and.mm2(O.Found.ar(t), t))

def dv_where() -> String:
  +b: String = ("dv_where")
  +v = fx_var((O.Arena.empty()), 0, "v", S.int32())
  +c8 = fx_const(O.Found.ar(v), 8)
  +cm = O.UOp.new(O.Found.ar(c8), O.OpsCMPLT{}, [O.Found.i(v), O.Found.i(c8)], O.ANone{}, O.TNone{})
  +inv = fx_const_invalid(O.Found.ar(cm))
  +t = O.UOp.new(O.Found.ar(inv), O.OpsWHERE{}, [O.Found.i(cm), O.Found.i(v), O.Found.i(inv)], O.ANone{}, O.TNone{})
  +g = fx_const_bool(O.Found.ar(t), True{})
  String.concat([dv2(b, t, g, mm_i(O.Found.i(v), 0, 15)),
                 vz_walk_ops(b, O.Found.ar(g), O.Found.i(t), O.Found.i(g))])

# DIFFERENT answers -- a free `Invalid` symbol against the value as a literal --
def dv_const_invalid() -> String:
  +t = fx_const_invalid((O.Arena.empty()))
  +g = fx_const_bool(O.Found.ar(t), True{})
  dv2(("dv_const_invalid"), t, g, Nil{})

# `NotImplementedError: Ops.STACK is not supported by z3`, and
def dv_unsup_stack() -> String:
  +c2 = fx_const((O.Arena.empty()), 2)
  +c3 = fx_const(O.Found.ar(c2), 3)
  +t = O.UOp.new(O.Found.ar(c3), O.OpsSTACK{}, [O.Found.i(c2), O.Found.i(c3)], O.ANone{}, O.TNone{})
  +g = fx_const_bool(O.Found.ar(t), True{})
  dv2(("dv_unsup_stack"), t, g, Nil{})

def dv_unsup_two() -> String:
  +b: String = ("dv_unsup_two")
  +c2 = fx_const((O.Arena.empty()), 2)
  +c3 = fx_const(O.Found.ar(c2), 3)
  +c5 = fx_const(O.Found.ar(c3), 5)
  +c7 = fx_const(O.Found.ar(c5), 7)
  +s1 = O.UOp.new(O.Found.ar(c7), O.OpsSTACK{}, [O.Found.i(c2), O.Found.i(c3)], O.ANone{}, O.TNone{})
  +s2 = O.UOp.new(O.Found.ar(s1), O.OpsSTACK{}, [O.Found.i(c5), O.Found.i(c7)], O.ANone{}, O.TNone{})
  +t = O.UOp.new(O.Found.ar(s2), O.OpsADD{}, [O.Found.i(s1), O.Found.i(s2)], O.ANone{}, O.TNone{})
  +g = fx_const_bool(O.Found.ar(t), True{})
  String.concat([dv2(b, t, g, Nil{}), vz_walk_ops(b, O.Found.ar(g), O.Found.i(t), O.Found.i(g))])

def dv_rank_shr1() -> String:
  +r = fx_range((O.Arena.empty()), 8, [0], O.AXIS_GLOBAL{})
  +t = O.UOp.new(O.Found.ar(r), O.OpsSHL{}, [O.Found.i(r)], O.ANone{}, O.TNone{})
  +g = fx_const_bool(O.Found.ar(t), True{})
  dv2(("dv_rank_shr1"), t, g, Nil{})

# unsupported -- a DIFFERENT text from `dv_rank_shr1` for a different op.
def dv_bad_dtype_bitcast() -> String:
  +b: String = ("dv_bad_dtype_bitcast")
  +r = fx_range((O.Arena.empty()), 16, [0], O.AXIS_GLOBAL{})
  +t = O.UOp.new(O.Found.ar(r), O.OpsBITCAST{}, [O.Found.i(r), O.Found.i(r)], O.ADt{S.boolean()}, O.TNone{})
  +g = fx_const_bool(O.Found.ar(t), True{})
  String.concat([dv2(b, t, g, Nil{}), vz_walk_ops(b, O.Found.ar(g), O.Found.i(t), O.Found.i(g))])

# anywhere in `.agents/slop/`. A hand-derivation of `validate.py:16` gives `w=8` -> bound 128,
def dv_and.of(+ar: O.Arena, nm: String, k: U32) -> String:
  +t = dv_bin((ar), O.OpsAND{}, 100, (k))
  +g = fx_const_bool(O.Found.ar(t), True{})
  dv2((nm), t, g, dv_and.mm(O.Found.ar(t), t))

# `validate.py:47` is `Ops.MAX: lambda _,a,b: z3.If(a<b, b, a)`, and `Ops.MAX` is one of the
# --- THE `z3_bv` WIDTH AS ITS OWN ROW. `validate.py:16` is the width, and the `- 1` -> `- 256`
def dv_alu.of(op: O.Op, k: U32, nm: String) -> String:
  +t = dv_bin(O.Arena.empty(), op, 100, k)
  +g = fx_const_bool(O.Found.ar(t), True{})
  dv2(nm, t, g, dv_and.mm(O.Found.ar(t), t))

# --- `Ops.TRUNCDIV` (validate.py:45), and the only row reaching `z3_cdiv` at all -- including its
def dv_cdiv4() -> String:
  dv_alu.of(O.OpsTRUNCDIV{}, 4, "dv_cdiv4")

def dv_cmod4() -> String:
  dv_alu.of(O.OpsTRUNCMOD{}, 4, "dv_cmod4")

# --- `Ops.DIV` (validate.py:46), the other `0<b`-shaped test and a different one.
def dv_floordiv4() -> String:
  dv_alu.of(O.OpsDIV{}, 4, "dv_floordiv4")

def dv_floormod4() -> String:
  dv_alu.of(O.OpsMOD{}, 4, "dv_floormod4")

# Python either, which is why `r | (r << 1)` in test_validate_oob.py:113 is a BV expression.
def dv_or21() -> String:
  dv_alu.of(O.OpsOR{}, 21, "dv_or21")

def dv_xor21() -> String:
  dv_alu.of(O.OpsXOR{}, 21, "dv_xor21")

# --- `z3_xor`'s CONSTANT arm, validate.py:21: `x ^ -1 = -(x+1)`, bitwise NOT. It needs no width
def dv_xor_m1() -> String:
  dv_alu.of(O.OpsXOR{}, 4294967295, "dv_xor_m1")

def dv_shl2() -> String:
  dv_alu.of(O.OpsSHL{}, 2, "dv_shl2")

def dv_max() -> String:
  +t = dv_bin((O.Arena.empty()), O.OpsMAX{}, 100, 21)
  +g = fx_const_bool(O.Found.ar(t), True{})
  dv2(("dv_max"), t, g, dv_and.mm(O.Found.ar(t), t))

def dv_and15() -> String:
  dv_and.of(O.Arena.empty(), "dv_and15", 15)

def dv_and_neg4() -> String:
  dv_and.of(O.Arena.empty(), "dv_and_neg4", 4294967292)

def dv_and21() -> String:
  dv_and.of(O.Arena.empty(), "dv_and21", 21)

# `c2d` -- `copy_to_device`'s REFUSALS, ops.py:759/761/763, AS GATE ROWS.
# `ops-501-oracle.py:61` sets 9. The second of the four differences. `sp0` IS the

# `ParamArg.device is None` on node 4's src0. `UOp.device` (ops.py:887-899) has no SHRINK arm,


