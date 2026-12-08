# gates/fixtures/decomp_transcendental.bend -- the instrument moved out of `tinybendygrad/codegen/decomp/transcendental.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/codegen/decomp/transcendental.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/uop/ops.bend as O

def tx_opname(+op: O.Op) -> String: String.drop(O.Ops.name(op), 4n)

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
    case O.APy{O.CBool{b}}: H.if_lazy(&2, String, (b), u => "cb1", u => "cb0")
    case O.APy{O.CFloat{f}}: String.concat(["cf", U32.show(tx_fbits(f))])
    case O.APy{O.CInt{i}}: String.concat(["ci", H.i64_text(i)])
    case O.AParam{pa}: tx_carg.pa(pa)
    case O.ADt{dt}: tx_carg.dt(dt)
    case _: k

def tx_carg(+ar: O.Arena, +u: U32) -> String:
  tx_carg.put(O.Node.arg(O.Arena.node(ar, u)), "-")

def tx_srcs.step(+xs: List<&2, U32>, +ar: O.Arena, acc: String, first: Bool) -> String:
  match xs:
    case Nil{}: acc
    case s <> t: tx_srcs.step(t, ar, H.if_lazy(&2, String, (first), u => U32.show((s)), u => String.concat([(acc), ",", U32.show((s))])), False{})

def tx_row(+ar: O.Arena, +u: U32) -> String:
  String.concat([U32.show(u), ",", tx_opname(O.Node.op(O.Arena.node(ar, u))), ",",
                 tx_carg(ar, u), ",", tx_srcs.step(O.Node.src(O.Arena.node(ar, u)), ar, "-", True{})])

def tx_win.go(+tag: String, +k: Nat, +i: U32, +ar: O.Arena, acc: String,
              first: Bool) -> String:
  match k:
    case 0n: acc
    case 1n+p: tx_win.go(tag, p, U32.add(i, 1), ar, H.if_lazy(&2, String, first, w0 => String.concat(["a_", tag, "=", tx_row(ar, i)]), w0 => String.concat([acc, "\na_", tag, "=", tx_row(ar, i)])), False{})

def tx_win(+tag: String, +ar: O.Arena) -> String:
  tx_win.go(tag, U32.to_nat(O.Arena.n(ar)), 0, ar, "", True{})

def tx_n(+ar: O.Arena) -> U32: O.Arena.n(ar)

def tx_dt_nm.fnuz(nm: String, +base: String) -> String:
  H.if_lazy(&2, String, P.tx_is_fnuz.nm(nm), z => String.concat([base, "fnuz"]), z => base)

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

def tx_tab.rejstr.empty(l: List<&2, O.Op>) -> Bool:
  match l:
    case Nil{}: True{}
    case _: False{}

def tx_tab.rejstr.go(+l: List<&2, O.Op>, +acc: String, first: Bool) -> String:
  match l:
    case Nil{}: acc
    case o <> t: tx_tab.rejstr.go(t, H.if_lazy(&2, String, first, w0 => (tx_opname(o)), w0 => String.concat([acc, ",", (tx_opname(o))])), False{})

def tx_tab.rejstr(+l: List<&2, O.Op>) -> String:
  H.if_lazy(&2, String, (tx_tab.rejstr.empty(l)), u => "-", u => (tx_tab.rejstr.go(l, "", tx_tab.rejstr.empty(l))))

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
  +e = Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, O.PMEntrys.es(t), U32.to_nat(i)), O.PMEntry{0, Nil{}, Nil{}})
  +x = U32.is_eq(U32.mod((O.PMEntry.tag(e)), 2), 1)
  +sq = tx_tab.issq(O.PMEntry.ops(e))
  String.concat([tx_opname(tx_tab.head(O.PMEntry.ops(e))), "|",
                 tx_tab.rejstr(O.PMEntry.rej(e)), "|", H.if_lazy(&2, String, (sq), u => "-", u => H.if_lazy(&2, String, ((x)), u => String.concat([tx_dt_nm(S.fp8e4m3()), ",", tx_dt_nm(S.fp8e5m2()), ",", tx_dt_nm(S.fp8e4m3fnuz()), ",", tx_dt_nm(S.fp8e5m2fnuz()), ",", tx_dt_nm(S.bfloat16())]), u => String.concat([tx_dt_nm(S.half()), ",", tx_dt_nm(S.single()), ",", tx_dt_nm(S.double())]))), "|",
                 H.if_lazy(&2, String, (x), u => "x", u => "-")])
