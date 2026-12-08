# gates/fixtures/decomp_dtype.bend -- the `l2i`/`f2f` ROW TABLE that
# `tinybendygrad/codegen/decomp/dtype.bend` carried as `dd_cval` ... `gate()`.
#
# The port keeps the rules: `l2i`, `f2f`, `commit_dtype`, the two rewrite stubs.
# This file keeps the instrument -- the node labeller, the cone walk and its two
# signatures, the `Ga`/`Nd`/`Fx` fixture records, the `l2i`/`f2f` row builders and
# the pool they are read through. Nothing here is reached from the port.
#
# RUN IT: `bin/bend gates/fixtures/decomp_dtype.bend` prints the table. The rows are
# the same bytes the port's own `gate()` printed; that entry point is now `main`
# here, which is the only change to the moved text besides qualification.
#
# `decomp_op.bend` is imported as `Q` because `P` is the port, exactly as
# `dtype.bend` itself aliases it.

import Base
import ./../../tinybendygrad/codegen/decomp/dtype.bend as P
import ./../../tinybendygrad/codegen/decomp/op.bend as Q
import ./../../tinybendygrad/codegen/decomp/transcendental.bend as T
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/uop/ops.bend as O


# THE TABLE IS IN `.agents/slop/tables/codegen-decomp-dtype-2159.md` -- `do_dtype_decomps` -- dtype.py:208-216. The one thing here that is NOT the

# THE TABLE IS IN `.agents/slop/tables/codegen-decomp-dtype-2159.md` -- `do_dtype_decomps` -- dtype.py:208-216. The one thing here that is NOT the

def dd_cval(i: H.I64) -> String:
  match i:
    case H.I64{+hi, +lo}: H.if_lazy(&2, String, (H.i32_is_neg(hi)), w0 => String.concat(["C(-", U32.show(U32.sub(0, lo)), ")"]), w0 => String.concat(["C(", Bool.pick(String, U32.is_zero(hi), U32.show(lo), String.concat([U32.show(hi), ":", U32.show(lo)])), ")"]))

def dd_lab.name(m: Maybe<&2, String>, +k: String) -> String:
  match m:
    case Some{+s}: String.concat(["P", s])
    case None{}: k

def dd_lab.node(+op: O.Op, +arg: O.Arg) -> String:
  match arg:
    case O.AParam{+pa}: dd_lab.name(O.ParamArg.name(pa), Q.dc_opname(op))
    case O.APy{O.CInt{i}}: dd_cval(i)
    case O.APy{O.CFloat{f}}: String.concat(["F(", U32.show(F32.bits(f)), ")"])
    case O.APy{O.CBool{+b}}: dd_cval(H.i64_of_i32(Bool.pick(U32, b, 1, 0)))
    case _: Q.dc_opname(op)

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

def dd_sh1(+ar: O.Arena, +u: U32) -> String:
  H.if_lazy(&2, String, (U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u)))))), w0 => dd_lab(ar, u), w0 => String.concat([dd_lab(ar, u), "(", dd_sfx1.put(ar, u, U32.sub(U32.min(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u)))), 3), 1)), ")"]))

def dd_sfx2.put(+ar: O.Arena, +u: U32, k: U32) -> String:
  match k:
    case 0: dd_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))
    case 2: String.concat([dd_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ",",
                           dd_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ",",
                           dd_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(2)), 0))])
    case _: String.concat([dd_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ",",
                           dd_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))])

def dd_tree(+ar: O.Arena, +u: U32) -> String:
  H.if_lazy(&2, String, (U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u)))))), w0 => dd_lab(ar, u), w0 => String.concat([dd_lab(ar, u), "(", dd_sfx2.put(ar, u, U32.sub(U32.min(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u)))), 3), 1)), ")"]))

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
          s = dd_join.add(first, acc, String.concat([Q.dc_opname(O.Node.op(O.Arena.node(ar, u))), "/", U32.show(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u)))))]))
          dd_esig(ar, q, t, False{}, s)

def dd_ck.arg(+arg: O.Arg) -> Bool:
  match arg:
    case O.APy{O.CInt{i}}: True{}
    case O.APy{O.CFloat{f}}: True{}
    case O.APy{O.CBool{+b}}: True{}
    case _: False{}

def dd_eck(+ar: O.Arena, f: Nat, +xs: List<&2, U32>, +first: Bool, +acc: String) -> String:
  match f:
    case 0n: dd_join.dash(first, acc)
    case 1n+q:
      match xs:
        case Nil{}: dd_join.dash(first, acc)
        case u <> t:
          +k = dd_ck.arg(O.Node.arg(O.Arena.node((ar), (u))))
          nf = Bool.and(first, Bool.not(k))
          s = H.if_lazy(&2, String, k, w0 => dd_join.add(first, acc, (dd_lab(ar, u))), w0 => acc)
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

# (`NotImplementedError`, dtype.py:81). An arm this file does not build names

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
    case False{}: String.concat([nm, "=refused:", "NotImplementedError", "\n", nm, "n=", U32.show(U32.sub(to, from)), "\n"])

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

# `WORD`: one word per `f2f_dt` VALUE, so u8 stands for all four fp8 layouts.

type Nd is Data:
  Nd{ar: O.Arena, ns: List<&2, U32>}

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

def dd_wpool.node(+ar: O.Arena, isw: Bool, +slot: U32, +k: U32) -> O.Found:
  match isw:
    case True{}: dd_par(ar, "w", dd_wpool.words1(k))
    case False{}: dd_par(ar, String.concat([dd_wpool.pname((slot)), U32.show(U32.mod(U32.sub((k), 4), 5))]), dd_wpool.pool1(slot))

def dd_wpool.go(n: Nat, +ar: O.Arena, +ns: List<&2, U32>, isw: Bool, +slot: U32, +k: U32) -> Nd:
  match n:
    case 0n: Nd{ar, ns}
    case 1n+p:
      +k2 = U32.add(k, 1)
      +f = dd_wpool.node(ar, isw, slot, k)
      dd_wpool.go(p, O.Found.ar(f), List.append(&2, U32, ns, [O.Found.i(f)]),
                  U32.is_lt((k2), 4), U32.div(U32.sub((k2), 4), 5), k2)

def Ga.pool(ga: Ga, k: Nat) -> U32:
  match ga:
    case Ga{+ar, n, s, +ps, +w, z, o}: P.nth(w, k)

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
  String.concat([nm, "=", dd_dtb.to(k, P.l2i_dt(k)), "\n"])

def dd_f2f.row(nm: String, +k: S.Dt) -> String:
  String.concat([nm, "=", dd_dtb.to(k, P.f2f_dt(k)), "\n"])

def fixtures.put(+ar: O.Arena, +ns: List<&2, U32>) -> Ga:
  Ga{ar, O.Arena.n(ar), String.concat([dd_l2i.row("l2idt0", S.int64()), dd_l2i.row("l2idt1", S.uint64()), dd_f2f.row("f2fdt0", S.fp8e4m3()), dd_f2f.row("f2fdt1", S.fp8e5m2()), dd_f2f.row("f2fdt2", S.fp8e4m3fnuz()), dd_f2f.row("f2fdt3", S.fp8e5m2fnuz()), dd_f2f.row("f2fdt4", S.half()), dd_f2f.row("f2fdt5", S.bfloat16()), dd_f2f.row("f2fdt6", S.single()), dd_f2f.row("f2fdt7", S.double()), dd_f2f.row("f2fdt8", S.int32()), "# l2i\n"]), ns, ns, 0, 0}

def fixtures.nd(nd: Nd) -> Ga:
  match nd:
    case Nd{+ar, +ns}: fixtures.put(ar, ns)

def fixtures() -> Ga:
  fixtures.nd(dd_wpool.go(24n, (O.Arena.empty()), (Nil{}), U32.is_lt(0, 4), 0, 0))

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
    case 1n+p: dd_ws.go(p, U32.add(k, 1), ps, List.append(&2, U32, acc, [P.nth(ps, U32.to_nat(k))]))

# the first `nw` pool words from `base`; the oracle's `ws(xdt, n)`.

def dd_ws(ga: Ga, base: Nat, nw: U32) -> List<&2, U32>:
  match ga:
    case Ga{+ar, n, s, +ps, +w, z, o}: dd_ws.go(U32.to_nat(nw), U32.from_nat(base), ps, Nil{})

def l2i.roots(two: Bool, lo: U32, hi: U32) -> List<&2, U32>:
  match two:
    case True{}: [lo, hi]
    case False{}: [lo]

def l2i.put(+nm: String, +two: Bool, +lo: U32, +hi: U32, +ar: O.Arena, +from: U32, +to: U32) -> String:
  +f = dd_fuel(ar)
  +a = String.concat([nm, "=", dd_tree(ar, lo), "\n"])
  +b = H.if_lazy(&2, String, two, w0 => String.concat([nm, "p=", dd_tree(ar, hi), "\n"]), w0 => "")
  +c = String.concat([nm, "n=", U32.show(U32.sub(to, from)), "\n"])
  +g = dd_cone(f, ar, l2i.roots(two, lo, hi))
  +d = String.concat([nm, "sig=", dd_esig(ar, f, g, True{}, ""), "\n"])
  +e = String.concat([nm, "k=", dd_eck(ar, f, g, True{}, ""), "\n"])
  String.concat([a, b, c, d, e])

def l2i.gone(nm: String, +ga: Ga) -> Ga:
  match ga:
    case Ga{+ar, +n, +s, +ps, +w, z, o}: Ga{ar, n, String.concat([s, rows.put(nm, False{}, 0, ar, n)]), ps, w, z, o}

# `l2i` returned `None`. Not dtype.py:81. The float-target CAST arm is the only

def l2i.gap(nm: String, +ga: Ga) -> Ga:
  match ga:
    case Ga{+ar, +n, +s, +ps, +w, z, o}:
      Ga{ar, n, String.concat([s, dd_gap(ar, n, O.Arena.n(ar), nm)]), ps, w, z, o}

def l2i.two(nm: String, w: P.W2, +ga: Ga, from: U32) -> Ga:
  match w:
    case P.W2{+ar, +lo, +hi}:
      match ga:
        case Ga{a, +n, +t, +ps, +w2, z, o}:
          +k = O.Arena.n(ar)
          Ga{ar, k, String.concat([(t), l2i.put(((nm)), ((U32.is_ne(hi, 0))), ((lo)), ((hi)), ((ar)), ((from)), O.Arena.n(((ar))))]), ps, w2, z, o}

def l2i.got(nm: String, r: Maybe<&2, P.W2>, +ga: Ga, from: U32) -> Ga:
  match r:
    case Some{w}: l2i.two(nm, w, ga, from)
    case None{}: l2i.gap(nm, ga)

def l2i.went(nm: String, ok: Bool, +op: O.Op, +dt: S.Dt, +xdt: S.Dt, base: Nat, nw: U32, +ga: Ga) -> Ga:
  match ok:
    case True{}:
      +from = Ga.n(ga)
      +ws = dd_ws(ga, base, nw)
      l2i.got(nm, P.l2i(Ga.ar(ga), op, dt, xdt, ws), ga, from)
    case False{}: l2i.gone(nm, ga)

def l2i.one(nm: String, +op: O.Op, +dt: S.Dt, +xdt: S.Dt, base: Nat, nw: U32, +ga: Ga) -> Ga:
  l2i.went(nm, dd_l2i_ok(op), op, dt, xdt, base, nw, ga)

# `n=` counts only what the call interns. dtype.py:28-32. `long` is `dtypes.i64`

def l2i.const.put(+nm: String, +dt: S.Dt, +xdt: S.Dt, +c: O.Found, +ga: Ga) -> Ga:
  match c:
    case O.Found{+ar, +i}:
      +from = O.Arena.n(ar)
      l2i.got(nm, P.l2i(ar, O.OpsCAST{}, dt, xdt, [i]), ga, from)

def l2i.const(+nm: String, +v: U32, +dt: S.Dt, +xdt: S.Dt, +ga: Ga) -> Ga:
  l2i.const.put(nm, dt, xdt, P.dd_const.int(Ga.ar(ga), H.i64_of_i32(v), xdt), ga)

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
  l2i.two(nm, P.unpack32(Ga.ar(ga), Ga.pool(ga, 9n), S.uint32()), ga, from)

# ---- `hi42`: the `hi` of `dtype.py:42` AS THE ANSWER of a fixture

def l2i.hi.put(nm: String, r: Maybe<&2, P.W2>, +ga: Ga, from: U32) -> Ga:
  match r:
    case Some{P.W2{+ar, +lo, +hi}}: l2i.two(nm, P.W2{ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, hi)), U32.to_nat(2)), 0), 0}, ga, from)
    case None{}: l2i.gap(nm, ga)

def l2i.hi42(nm: String, +ga: Ga) -> Ga:
  +from = Ga.n(ga)
  +ws = dd_ws(ga, 4n, 3)
  l2i.hi.put(nm, P.l2i(Ga.ar(ga), O.OpsSHL{}, S.uint32(), S.int32(), ws), ga, from)

# ---- the `c*` rows: `f2f_clamp`'s `mx` CONSTANT (tinygrad/codegen/decomp/dtype.py:127), as a VALUE

def dd_cmx.row(nm: String, m: Maybe<&2, F32>) -> String:
  match m:
    case Some{f}: String.concat([nm, "=F(", U32.show(F32.bits(f)), ")\n"])
    case None{}: String.concat([nm, "=refused:unported\n"])

def dd_cmx.put(nm: String, +dt: S.Dt, +ga: Ga) -> Ga:
  match ga:
    case Ga{+ar, +n, +s, +ps, +w, z, o}:
      Ga{ar, n, String.concat([s, dd_cmx.row(nm, P.f2f_clamp_max(dt))]), ps, w, z, o}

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
      +p = dd_par(ar, nmv, P.f2f.udt(fr))
      +pa = O.Found.ar(p)
      +from = O.Arena.n(pa)
      f2f.got(nm, P.f2f(pa, O.Found.i(p), fr, to, True{}), Ga{pa, n, s, ps, w, z, o}, from)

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

def main() -> IO(Unit):
  IO.print(Ga.s(f2f.rows(7n, 0, dd_cmx.rows(8n, 0, l2i.hi42("hi42", unpack.one("up", l2i.rows(33n, 0, fixtures())))))))
