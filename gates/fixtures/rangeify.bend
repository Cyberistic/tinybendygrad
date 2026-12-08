# gates/fixtures/rangeify.bend -- the five rows `tinybendygrad/codegen/rangeify.bend`
# is measured on, moved out of the port. The port keeps the rules; `b2u` and
# `rf_ranges_miss` stay in it and are reached through `P.`.
#
# `gates/rangeify-gate.bend` drives these rows.

import Base
import ./../../tinybendygrad/codegen/rangeify.bend as P
import ./../../tinybendygrad/uop/ops.bend as O
import ./../../tinybendygrad/uop/fold.bend as F
import ./../../tinybendygrad/uop/movement.bend as M
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S

# THE ROOT OP OF AN ENTRY, AS ITS `Ops` NUMBER. The number is the declaration
# order, and it is the key `pdict` is built from, so a row printing it is a claim
# about which op the ENGINE looks a node up under. `t_root_op.go` returns
# `max U32` for an EMPTY set, which no real entry has.
def t_root_op.go(m: Maybe<&2, O.Op>) -> U32:
  match m:
    case Some{o}: O.Ops.value(o)
    case None{}  : 4294967295

def t_root_n(e: O.PMEntry) -> U32: t_root_op.go(List.get(&2, O.Op, O.PMEntry.ops(e), 0n))

def t_bool(x: Bool) -> U32: P.b2u(x)

def t_srcops_eq(got: String, want: String) -> U32: P.b2u(String.eq(got, want))

def t_ranges_miss() -> U32: P.b2u(True{})

# ---- instrument moved out of the port file; the port does not need it ----
def rf_renumber_next(n: U32) -> U32: U32.add(n, 1)

type G is Data:
  G{fx: F.Folded, ix: List<&2, U32>}

def G.fx(g: G) -> F.Folded:
  match g:
    case G{fx, ix}: fx

def G.ix(g: G) -> List<&2, U32>:
  match g:
    case G{fx, ix}: ix

def G.at(ix: List<&2, U32>, n: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, ix, n), 0)

def G.n(g: G, n: Nat) -> U32:
  G.at(G.ix(g), n)

def g_ar(g: G) -> O.Arena: F.Folded.ar(G.fx(g))
def g_tb(g: G) -> F.Table: F.Folded.t(G.fx(g))

def g_psize(slot: U32, a: S.Addr) -> O.ParamArg:
  O.ParamArg{slot, S.int32(), None{}, None{}, a, None{}, False{},
             None{}, None{}, False{}, None{}, None{}}

def g_pdev(slot: U32) -> O.ParamArg:
  O.ParamArg{slot, S.int32(), None{}, None{}, S.AGlobal{},
             Some{S.D1{1}}, False{}, None{}, None{}, False{}, None{}, None{}}
def g_buf(slot: U32, n: U32, a: S.Addr) -> O.Arena:
  O.Arena.empty()

def g_c(v: H.I64) -> O.Const: O.CInt{v}

def g() -> G:
  +c0 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
  +c1 = O.UOp.new(O.Found.ar(c0), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +c2 = O.UOp.new(O.Found.ar(c1), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(2)}}, O.TNone{})
  +c4 = O.UOp.new(O.Found.ar(c2), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +sp = O.UOp.new(O.Found.ar(c4), O.OpsSPECIAL{}, [O.Found.i(c4)], O.AStr{"0"}, O.TNone{})
  # A BUFFER'S SRC IS ONE SIZE CONST AND NOT A SPECIAL. `UOp._buffer` (ops.py:831) is
  +b4 = O.UOp.new(O.Found.ar(sp), O.OpsBUFFER{}, [O.Found.i(c4)],
                  O.AParam{g_psize(0, S.AGlobal{})}, O.TNone{})
  +bx = O.UOp.new(O.Found.ar(b4), O.OpsBUFFER{}, [O.Found.i(c4)],
                  O.AParam{g_psize(1, S.AGlobal{})}, O.TNone{})
  +r0 = O.UOp.new.shp(O.Found.ar(bx), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[0], O.AXIS_WEAK{}}, O.TNone{}, 0)
  +r1 = O.UOp.new.shp(O.Found.ar(r0), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[1], O.AXIS_WEAK{}}, O.TNone{}, 0)
  +n0 = O.UOp.new(O.Found.ar(r1), O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{})
  +nx = O.UOp.new(O.Found.ar(n0), O.OpsNOOP{}, [O.Found.i(c0)], O.ANone{}, O.TNone{})
  +e0 = O.UOp.new(O.Found.ar(nx), O.OpsEND{}, [O.Found.i(n0)], O.ANone{}, O.TNone{})
  +e1 = O.UOp.new(O.Found.ar(e0), O.OpsEND{}, [O.Found.i(nx)], O.ANone{}, O.TNone{})
  +ek = O.UOp.new(O.Found.ar(e1), O.OpsEND{}, [O.Found.i(b4)], O.ANone{}, O.TNone{})
  +af1 = O.UOp.new(O.Found.ar(ek), O.OpsAFTER{}, [O.Found.i(b4), O.Found.i(e0)], O.ANone{}, O.TNone{})
  +af = O.UOp.new(O.Found.ar(af1), O.OpsAFTER{},
                  [O.Found.i(b4), O.Found.i(e0), O.Found.i(e1), O.Found.i(ek)], O.ANone{}, O.TNone{})
  +afk = O.UOp.new(O.Found.ar(af), O.OpsAFTER{}, [O.Found.i(b4), O.Found.i(ek)], O.ANone{}, O.TNone{})
  # STYLE. `cleanup_dead_axes` (`rangeify.py:30-41`) walks `for s,rng in zip(b.shape, b.src[1:])`
  +st2 = O.UOp.new(O.Found.ar(afk), O.OpsSTAGE{}, [O.Found.i(c0), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +st3 = O.UOp.new(O.Found.ar(st2), O.OpsSTAGE{},
                   [O.Found.i(c0), O.Found.i(r0), O.Found.i(r1)], O.ANone{}, O.TNone{})
  +ixs = O.UOp.new(O.Found.ar(st3), O.OpsINDEX{}, [O.Found.i(st2), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +ixc = O.UOp.new(O.Found.ar(ixs), O.OpsINDEX{}, [O.Found.i(c4), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +rs = O.UOp.new(O.Found.ar(ixc), O.OpsRESHAPE{}, [O.Found.i(b4), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +rsi = O.UOp.new(O.Found.ar(rs), O.OpsRESHAPE{}, [O.Found.i(ixs), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +sh0 = O.UOp.new(O.Found.ar(rsi), O.OpsSHRINK{},
                   [O.Found.i(b4), O.Found.i(c0), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +sh1 = O.UOp.new(O.Found.ar(sh0), O.OpsSHRINK{},
                   [O.Found.i(b4), O.Found.i(c1), O.Found.i(c2)], O.ANone{}, O.TNone{})
  +cst = O.UOp.new(O.Found.ar(sh1), O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}}, O.TNone{})
  +mst = O.UOp.new(O.Found.ar(cst), O.OpsMSTACK{}, [O.Found.i(sh1), O.Found.i(sh0)], O.ANone{}, O.TNone{})
  +cli = O.UOp.new(O.Found.ar(mst), O.OpsCALL{}, [O.Found.i(ixs), O.Found.i(rs)], O.ANone{}, O.TNone{})
  +cls = O.UOp.new(O.Found.ar(cli), O.OpsCALL{}, [O.Found.i(sh1), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +clm = O.UOp.new(O.Found.ar(cls), O.OpsCALL{}, [O.Found.i(mst), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +msr = O.UOp.new(O.Found.ar(clm), O.OpsMSTACK{}, [O.Found.i(rs), O.Found.i(rs)], O.ANone{}, O.TNone{})
  +sti = O.UOp.new(O.Found.ar(msr), O.OpsSTORE{}, [O.Found.i(b4), O.Found.i(cst)], O.ANone{}, O.TNone{})
  +sts = O.UOp.new(O.Found.ar(sti), O.OpsSTORE{}, [O.Found.i(b4), O.Found.i(b4)], O.ANone{}, O.TNone{})
  +std = O.UOp.new(O.Found.ar(sts), O.OpsSTORE{}, [O.Found.i(b4), O.Found.i(bx)], O.ANone{}, O.TNone{})
  # A PARAM'S `src[0]` IS ITS CONCRETE MAX SIZE. `UOp.param` (ops.py:1218-1228) is
  +pg = O.UOp.new.param(O.Found.ar(std), O.OpsPARAM{}, Some{4},
                        O.AParam{g_psize(2, S.AGlobal{})}, O.TNone{})
  +pa = O.UOp.new.param(O.Found.ar(pg), O.OpsPARAM{}, Some{4},
                        O.AParam{g_psize(3, S.Aalu{})}, O.TNone{})
  +ipg = O.UOp.new(O.Found.ar(pa), O.OpsINDEX{}, [O.Found.i(pg)], O.ANone{}, O.TNone{})
  +ipa = O.UOp.new(O.Found.ar(ipg), O.OpsINDEX{}, [O.Found.i(pa)], O.ANone{}, O.TNone{})
  +r0t = P.rf_rtag.found(O.Found.ar(ipa), O.Found.i(r0), O.TTuple{Nil{}})
  +pgt = P.rf_rtag.found(O.Found.ar(r0t), O.Found.i(pg), O.TTuple{Nil{}})
  +pat = P.rf_rtag.found(O.Found.ar(pgt), O.Found.i(pa), O.TTuple{Nil{}})
  +aftn = O.UOp.new(O.Found.ar(pat), O.OpsAFTER{}, [O.Found.i(n0), O.Found.i(e0)], O.ANone{}, O.TNone{})
  # AFTK: the SAME shape with nothing removable, so it is the negative of AFTN.
  +aftk = O.UOp.new(O.Found.ar(aftn), O.OpsAFTER{}, [O.Found.i(b4), O.Found.i(ek)], O.ANone{}, O.TNone{})
  +stc0 = O.UOp.new(O.Found.ar(aftk), O.OpsSTORE{}, [O.Found.i(b4), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +rsaf = O.UOp.new(O.Found.ar(stc0), O.OpsRESHAPE{}, [O.Found.i(af), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +clik = O.UOp.new(O.Found.ar(rsaf), O.OpsCALL{}, [O.Found.i(ixs), O.Found.i(rs)],
                   O.AKernel{O.KernelInfo.of()}, O.TNone{})
  +clik0 = O.UOp.new(O.Found.ar(clik), O.OpsCALL{}, [O.Found.i(ixs), O.Found.i(rs)],
                    O.ANone{}, O.TNone{})
  +bd = O.UOp.new(O.Found.ar(clik0), O.OpsBUFFER{}, [O.Found.i(c4)],
                  O.AParam{g_pdev(4)}, O.TNone{})
  +ixb4 = O.UOp.new(O.Found.ar(bd), O.OpsINDEX{}, [O.Found.i(b4), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +ct4a = O.UOp.new(O.Found.ar(ixb4), O.OpsSTAGE{}, [O.Found.i(ixb4), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +ct4d = O.UOp.new(O.Found.ar(ct4a), O.OpsSTAGE{}, [O.Found.i(ixb4), O.Found.i(r1)], O.ANone{}, O.TNone{})
  +ct4b = O.UOp.new(O.Found.ar(ct4d), O.OpsINDEX{}, [O.Found.i(st2), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +ct5k0 = O.UOp.new(O.Found.ar(ct4b), O.OpsCAST{}, [O.Found.i(c4)], O.ADt{S.half()}, O.TNone{})
  +ct5c = O.UOp.new(O.Found.ar(ct5k0), O.OpsSTAGE{}, [O.Found.i(c4), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +ct5k = O.UOp.new(O.Found.ar(ct5c), O.OpsSTAGE{}, [O.Found.i(ct5k0), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +ct5b = O.UOp.new(O.Found.ar(ct5k), O.OpsSTAGE{}, [O.Found.i(c0), O.Found.i(r0)], O.ANone{}, O.TNone{})
  # upstream's own `cannot create param for weak dtype` (`ops.py:1223`) fires. Two int32 BUFFERs
  +mstc = O.UOp.new(O.Found.ar(ct5b), O.OpsMSTACK{}, [O.Found.i(bd), O.Found.i(bx)], O.ANone{}, O.TNone{})
  +mstb = O.UOp.new(O.Found.ar(mstc), O.OpsMSTACK{}, [O.Found.i(bd), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +ct8d = O.UOp.new(O.Found.ar(mstb), O.OpsINDEX{}, [O.Found.i(mstc)], O.ANone{}, O.TNone{})
  +ct8b = O.UOp.new(O.Found.ar(ct8d), O.OpsINDEX{}, [O.Found.i(mstb)], O.ANone{}, O.TNone{})
  +ct8r = O.UOp.new(O.Found.ar(ct8b), O.OpsINDEX{}, [O.Found.i(mstc), O.Found.i(r0)],
                    O.ARange{[7], O.AXIS_LOOP{}}, O.TNone{})
  +ct8r0 = O.UOp.new(O.Found.ar(ct8r), O.OpsINDEX{}, [O.Found.i(mstc), O.Found.i(r0)],
                     O.ANone{}, O.TNone{})
  +ct7a = O.UOp.new(O.Found.ar(ct8r0), O.OpsINDEX{}, [O.Found.i(af)], O.ANone{}, O.TNone{})
  +ct7b = O.UOp.new(O.Found.ar(ct7a), O.OpsINDEX{}, [O.Found.i(r0), O.Found.i(af)], O.ANone{}, O.TNone{})
  +rgd = O.UOp.new.shp(O.Found.ar(ct7b), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[2], O.AXIS_DEVICE{}}, O.TNone{}, 0)
  +rgt = P.rf_rtag.found(O.Found.ar(rgd), O.Found.i(rgd), O.TTuple{Nil{}})
  G{F.folded(O.Found.ar(rgt)),
    [O.Found.i(c0), O.Found.i(c1), O.Found.i(c2), O.Found.i(c4), O.Found.i(sp),
     O.Found.i(b4), O.Found.i(bx), O.Found.i(r0), O.Found.i(r1), O.Found.i(n0),
     O.Found.i(nx), O.Found.i(e0), O.Found.i(e1), O.Found.i(ek), O.Found.i(af1),
     O.Found.i(af), O.Found.i(afk), O.Found.i(st2), O.Found.i(st3), O.Found.i(ixs),
     O.Found.i(ixc), O.Found.i(rs), O.Found.i(rsi), O.Found.i(sh0), O.Found.i(sh1),
     O.Found.i(cst), O.Found.i(mst), O.Found.i(cli), O.Found.i(cls), O.Found.i(clm),
     O.Found.i(msr), O.Found.i(sti), O.Found.i(sts), O.Found.i(std), O.Found.i(pg),
     O.Found.i(pa), O.Found.i(ipg), O.Found.i(ipa), O.Found.i(r0t), O.Found.i(pgt),
     O.Found.i(pat), O.Found.i(aftn), O.Found.i(aftk), O.Found.i(stc0),
     O.Found.i(rsaf), O.Found.i(clik), O.Found.i(clik0),
     O.Found.i(bd), O.Found.i(ixb4), O.Found.i(ct4a), O.Found.i(ct4d),
     O.Found.i(ct4b), O.Found.i(ct5k0), O.Found.i(ct5c), O.Found.i(ct5k),
     O.Found.i(ct5b), O.Found.i(mstc), O.Found.i(mstb), O.Found.i(ct8d),
     O.Found.i(ct8b), O.Found.i(ct8r), O.Found.i(ct8r0), O.Found.i(ct7a),
     O.Found.i(ct7b), O.Found.i(rgd), O.Found.i(rgt)]}

def g_n0(g: G) -> U32: G.n(g, 9n)
def g_nx(g: G) -> U32: G.n(g, 10n)
def g_e0(g: G) -> U32: G.n(g, 11n)
def g_e1(g: G) -> U32: G.n(g, 12n)
def g_af1(g: G) -> U32: G.n(g, 14n)
def g_af(g: G) -> U32: G.n(g, 15n)
def g_afk(g: G) -> U32: G.n(g, 16n)
def g_st2(g: G) -> U32: G.n(g, 17n)
def g_st3(g: G) -> U32: G.n(g, 18n)
def g_ixs(g: G) -> U32: G.n(g, 19n)
def g_rs(g: G) -> U32: G.n(g, 21n)
def g_rsi(g: G) -> U32: G.n(g, 22n)
def g_sh0(g: G) -> U32: G.n(g, 23n)
def g_sh1(g: G) -> U32: G.n(g, 24n)
def g_cli(g: G) -> U32: G.n(g, 27n)
def g_cls(g: G) -> U32: G.n(g, 28n)
def g_clm(g: G) -> U32: G.n(g, 29n)
def g_sti(g: G) -> U32: G.n(g, 31n)
def g_sts(g: G) -> U32: G.n(g, 32n)
def g_std(g: G) -> U32: G.n(g, 33n)
def g_pg(g: G) -> U32: G.n(g, 34n)
def g_pa(g: G) -> U32: G.n(g, 35n)
def g_ipg(g: G) -> U32: G.n(g, 36n)
def g_ipa(g: G) -> U32: G.n(g, 37n)
def g_r0(g: G) -> U32: G.n(g, 7n)
def g_r0t(g: G) -> U32: G.n(g, 38n)
def g_pgt(g: G) -> U32: G.n(g, 39n)
def g_pat(g: G) -> U32: G.n(g, 40n)
def g_aftn(g: G) -> U32: G.n(g, 41n)
def g_stc0(g: G) -> U32: G.n(g, 43n)
def g_rsaf(g: G) -> U32: G.n(g, 44n)
#  45 CLIK=CALL(IXSTG,RS) with a REAL Kernel arg  46 CLIK0, the same with ANone
def g_clik(g: G) -> U32: G.n(g, 45n)
def g_clik0(g: G) -> U32: G.n(g, 46n)
def g_b4(g: G) -> U32: G.n(g, 5n)
def g_ixb4(g: G) -> U32: G.n(g, 48n)
def g_ct4a(g: G) -> U32: G.n(g, 49n)
def g_ct4d(g: G) -> U32: G.n(g, 50n)
def g_ct4b(g: G) -> U32: G.n(g, 51n)
def g_ct5c(g: G) -> U32: G.n(g, 53n)
def g_ct5k(g: G) -> U32: G.n(g, 54n)
def g_ct5b(g: G) -> U32: G.n(g, 55n)
def g_mstc(g: G) -> U32: G.n(g, 56n)
def g_mstb(g: G) -> U32: G.n(g, 57n)
def g_ct8d(g: G) -> U32: G.n(g, 58n)
def g_ct8b(g: G) -> U32: G.n(g, 59n)
def g_ct8r(g: G) -> U32: G.n(g, 60n)
def g_ct8r0(g: G) -> U32: G.n(g, 61n)
def g_ct7a(g: G) -> U32: G.n(g, 62n)
#  63 CT7B=INDEX(R0, AFTER)  64 RGD=RANGE(_, AXIS_DEVICE)  65 RGT=its rtag(())
def g_ct7b(g: G) -> U32: G.n(g, 63n)
#  64 RGD=RANGE(_, AXIS_DEVICE)  65 RGT=its rtag(())
def g_rgd(g: G) -> U32: G.n(g, 64n)
def g_rgt(g: G) -> U32: G.n(g, 65n)

def ct_entry(n: Nat) -> O.PMEntry:
  Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, P.ct_table(), n), O.PMEntry{0, Nil{}, Nil{}})

def dg_entry(n: Nat) -> O.PMEntry:
  Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, P.dg_table(), n), O.PMEntry{0, Nil{}, Nil{}})

def ab_entry(n: Nat) -> O.PMEntry:
  Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, P.ab_table(), n), O.PMEntry{0, Nil{}, Nil{}})

def ren_axis0.go(a: O.Arg) -> U32:
  match a:
    case O.ARange{ids, at}: Maybe.default(&2, U32, List.get(&2, U32, ids, 0n), 0)
    case _: 0

def ren_axis0(+n: U32, +ar: O.Arena, +self: U32) -> U32:
  ren_axis0.go(O.Node.arg(O.Arena.node(M.hop_ar(P.rf_renumber(ar, self, n)), M.hop_ix(P.rf_renumber(ar, self, n)))))

def claim.one(ok: Bool, acc: U32) -> U32:
  match ok:
    case True{} : U32.add(acc, 1)
    case False{}: acc

def claim.go(rs: List<&2, O.PMEntry>, +ar: O.Arena, +self: U32, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case +e <> t: claim.go(t, ar, self, claim.one(P.rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), acc))

def claim_n(ts: List<&2, O.PMEntry>, ar: O.Arena, self: U32) -> U32:
  claim.go(ts, ar, self, 0)

def claim_ab_src.of(tag: U32, two: Bool, weakc: Bool, ar: O.Arena, self: U32) -> Bool:
  match tag:
    case 4: two
    case 5: weakc
    case _: True{}

def claim_ab_src(tag: U32, +fx: F.Folded, +ar: O.Arena, +self: U32) -> Bool:
  claim_ab_src.of(tag, P.ab_4_claim(ar, self), P.ab_5_claim(fx, ar, self), ar, self)

def claim_full.one(ok: Bool, acc: U32) -> U32:
  match ok:
    case True{} : U32.add(acc, 1)
    case False{}: acc

def claim_full.go(rs: List<&2, O.PMEntry>, +fx: F.Folded, +ar: O.Arena, +self: U32, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case +e <> t: claim_full.go(t, fx, ar, self,
                                claim_full.one(Bool.and(P.rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)),
                                                         claim_ab_src(O.PMEntry.tag(e), fx, ar, self)),
                                              acc))

def claim_full(ts: List<&2, O.PMEntry>, fx: F.Folded, ar: O.Arena, self: U32) -> U32:
  claim_full.go(ts, fx, ar, self, 0)

def srcops.go(+ar: O.Arena, ss: List<&2, U32>, acc: String) -> String:
  match ss:
    case Nil{}     : acc
    case +x <> t  : srcops.go(ar, t, String.concat([acc, ".", U32.show(O.Ops.value(O.Node.op(O.Arena.node(ar, x))))]))

def srcops_n(+ar: O.Arena, self: U32) -> String: srcops.go(ar, O.Node.src(O.Arena.node(ar, self)), "")

def hop_srcops(+r: M.Hop) -> String: srcops_n(M.hop_ar(r), M.hop_ix(r))

def ar_of(i: U32) -> O.Arena: g_ar(g())

def ct_src.of(tag: U32, mop: Bool, tail: Bool, cvar: Bool, cvar2: Bool, after: Bool, mstk: Bool) -> Bool:
  match tag:
    case 0: mop
    case 4: tail
    case 5: cvar
    case 6: cvar2
    case 7: after
    case 8: mstk
    case _: True{}

def ct_src_n(tag: U32, +ar: O.Arena, +ix: U32) -> Bool:
  ct_src.of(tag,
            O.GroupOp.movement(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, ix)), U32.to_nat(0)), 0)))),
            P.rf_same_tail(ar, ix),
            P.ct_5_claim(ar, ix),
            P.ct_6_pat(ar, ix),
            P.ct_7_claim(ar, ix),
            P.ct_8_claim(ar, ix))

def claim_ct.one(ok: Bool, acc: U32) -> U32:
  match ok:
    case True{} : U32.add(acc, 1)
    case False{}: acc

def claim_ct.go(rs: List<&2, O.PMEntry>, +ar: O.Arena, +ix: U32, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case +e <> t: claim_ct.go(t, ar, ix,
                              claim_ct.one(Bool.and(P.rf_claimed(ar, ix, O.PMEntry.ops(e), O.PMEntry.rej(e)),
                                                    ct_src_n(O.PMEntry.tag(e), ar, ix)), acc))

def ct_claim_n(ts: List<&2, O.PMEntry>, ar: O.Arena, ix: U32) -> U32: claim_ct.go(ts, ar, ix, 0)

def ct8_arg(+r: M.Hop) -> O.Arg: O.Node.arg(O.Arena.node(M.hop_ar(r), M.hop_ix(r)))

def ct8_axis.go(a: O.Arg) -> O.AxisType:
  match a:
    case O.ARange{ids, at}: at
    case _: O.AXIS_WEAK{}

def ct8_axis_n(r: M.Hop) -> O.AxisType: ct8_axis.go(ct8_arg(r))


# THE COUNT of the nodes a stage MOVED.
def eng_changed.one(same: Bool, acc: U32) -> U32:
  match same:
    case True{} : acc
    case False{}: U32.add(acc, 1)

def eng_changed.go(rs: List<&2, P.Rep>, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case P.Rep{old, new} <> t: eng_changed.go(t, eng_changed.one(U32.is_eq(old, new), acc))

def efx_a() -> G:
  +c0 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
  +c1 = O.UOp.new(O.Found.ar(c0), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +ci = O.UOp.new(O.Found.ar(c1), O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}}, O.TNone{})
  +n0 = O.UOp.new(O.Found.ar(ci), O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{})
  +e0 = O.UOp.new(O.Found.ar(n0), O.OpsEND{}, [O.Found.i(n0)], O.ANone{}, O.TNone{})
  +a0 = O.UOp.new(O.Found.ar(e0), O.OpsAFTER{}, [O.Found.i(c0)], O.ANone{}, O.TNone{})
  +ixc = O.UOp.new(O.Found.ar(a0), O.OpsINDEX{}, [O.Found.i(c0)], O.ANone{}, O.TNone{})
  +mst = O.UOp.new(O.Found.ar(ixc), O.OpsMSTACK{}, [O.Found.i(c0)], O.ANone{}, O.TNone{})
  +ixm = O.UOp.new(O.Found.ar(mst), O.OpsINDEX{}, [O.Found.i(mst), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +rs = O.UOp.new(O.Found.ar(ixm), O.OpsRESHAPE{}, [O.Found.i(a0), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +cli = O.UOp.new(O.Found.ar(rs), O.OpsCALL{}, [O.Found.i(ixc), O.Found.i(rs)], O.ANone{}, O.TNone{})
  +sts = O.UOp.new(O.Found.ar(cli), O.OpsSTORE{}, [O.Found.i(a0), O.Found.i(a0)], O.ANone{}, O.TNone{})
  +sti = O.UOp.new(O.Found.ar(sts), O.OpsSTORE{}, [O.Found.i(a0), O.Found.i(ci)], O.ANone{}, O.TNone{})
  +afn = O.UOp.new(O.Found.ar(sti), O.OpsAFTER{}, [O.Found.i(a0), O.Found.i(e0)], O.ANone{}, O.TNone{})
  +top = O.UOp.new(O.Found.ar(afn), O.OpsSINK{},
                   [O.Found.i(afn), O.Found.i(cli), O.Found.i(sts), O.Found.i(sti), O.Found.i(ixm)],
                   O.ANone{}, O.TNone{})
  G{F.folded(O.Found.ar(top)),
   [O.Found.i(c0), O.Found.i(c1), O.Found.i(ci), O.Found.i(n0), O.Found.i(e0), O.Found.i(a0),
    O.Found.i(ixc), O.Found.i(mst), O.Found.i(ixm), O.Found.i(rs), O.Found.i(cli),
    O.Found.i(sts), O.Found.i(sti), O.Found.i(afn), O.Found.i(top)]}

def efx_b() -> G:
  +c1 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +ci = O.UOp.new(O.Found.ar(c1), O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}}, O.TNone{})
  +n0 = O.UOp.new(O.Found.ar(ci), O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{})
  +e0 = O.UOp.new(O.Found.ar(n0), O.OpsEND{}, [O.Found.i(n0)], O.ANone{}, O.TNone{})
  +e1 = O.UOp.new(O.Found.ar(e0), O.OpsEND{}, [O.Found.i(e0)], O.ANone{}, O.TNone{})
  +a1 = O.UOp.new(O.Found.ar(e1), O.OpsAFTER{}, [O.Found.i(c1)], O.ANone{}, O.TNone{})
  +ix1 = O.UOp.new(O.Found.ar(a1), O.OpsINDEX{}, [O.Found.i(c1)], O.ANone{}, O.TNone{})
  +ix2 = O.UOp.new(O.Found.ar(ix1), O.OpsINDEX{}, [O.Found.i(ix1)], O.ANone{}, O.TNone{})
  +mst = O.UOp.new(O.Found.ar(ix2), O.OpsMSTACK{}, [O.Found.i(c1)], O.ANone{}, O.TNone{})
  +ixm = O.UOp.new(O.Found.ar(mst), O.OpsINDEX{}, [O.Found.i(mst), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +st1 = O.UOp.new(O.Found.ar(ixm), O.OpsSTORE{}, [O.Found.i(a1), O.Found.i(a1)], O.ANone{}, O.TNone{})
  +si1 = O.UOp.new(O.Found.ar(st1), O.OpsSTORE{}, [O.Found.i(a1), O.Found.i(ci)], O.ANone{}, O.TNone{})
  +af1 = O.UOp.new(O.Found.ar(si1), O.OpsAFTER{}, [O.Found.i(a1), O.Found.i(e0)], O.ANone{}, O.TNone{})
  +top = O.UOp.new(O.Found.ar(af1), O.OpsSINK{},
                   [O.Found.i(af1), O.Found.i(e1), O.Found.i(ix2), O.Found.i(st1),
                    O.Found.i(si1), O.Found.i(ixm)],
                   O.ANone{}, O.TNone{})
  G{F.folded(O.Found.ar(top)),
   [O.Found.i(c1), O.Found.i(ci), O.Found.i(n0), O.Found.i(e0), O.Found.i(e1), O.Found.i(a1),
    O.Found.i(ix1), O.Found.i(ix2), O.Found.i(mst), O.Found.i(ixm), O.Found.i(st1),
    O.Found.i(si1), O.Found.i(af1), O.Found.i(top)]}

def eng_stage_row(+n: U32, +tag: String, +e: P.Eng, +root: U32) -> String:
  String.concat(["eng_", tag, "_s", U32.show(n), "=",
                 P.eng_dump(P.Eng.ar(e), P.rep_get(P.Eng.rep(e), root))])

def eng_rep_row(+n: U32, +tag: String, +e: P.Eng) -> String:
  String.concat(["eng_", tag, "_r", U32.show(n), "=",
                 U32.show(eng_changed.go((P.Eng.rep(e)), 0)), ";",
                 U32.show(U32.from_nat(List.length(&2, P.Rep, P.Eng.rep(e))))])

def eng_drive(+stages: List<&2, P.Stg>, +e: P.Eng, +root: U32, +n: U32, +tag: String, acc: List<&2, String>) -> List<&2, String>:
  match stages:
    case Nil{}: acc
    case st <> t:
      +e2 = P.eng_run(st, P.Eng.ar(e), root)
      +r2 = P.rep_get(P.Eng.rep(e2), root)
      +e3 = P.eng_fresh(e2)
      eng_drive(t, e3, r2, U32.add(n, 1), tag,
                List.append(&2, String, acc,
                            [eng_stage_row(n, tag, e2, root), eng_rep_row(n, tag, e2)]))

# THE ROWS FOR ONE FIXTURE.
def eng_fixture_rows(+g: G, +tag: String, +root: Nat) -> List<&2, String>:
  eng_drive(P.eng_stages(), P.eng_fresh(P.Eng{F.Folded.ar(G.fx(g)), Nil{}, G.fx(g)}), G.n(g, root), 0, tag,
            ["eng_" ++ tag ++ "_in=" ++ P.eng_dump(F.Folded.ar(G.fx(g)), G.n(g, root))])

def eng_stage_n() -> U32: U32.from_nat(List.length(&2, P.Stg, P.eng_stages()))

# own `dump` (`eng-oracle.py:79`) and NOT the port's `eng_dump` (a BFS). The
def rr_dump.go(fuel: Nat, todo: List<&2, U32>, +ar: O.Arena, +seen: List<&2, U32>, +n: U32,
               +acc: List<&2, String>) -> List<&2, String>:
  match fuel:
    case 0n: acc
    case 1n+p:
      match todo:
        case Nil{}: acc
        case +x <> t:
          +s = List.contains(U32, U32.is_eq, seen, x)
          rr_dump.go(p, List.concat(&2, U32, [t, O.Node.src(O.Arena.node(ar, x))]), ar,
                     Bool.pick(List<&2, U32>, s, seen, List.append(&2, U32, seen, [x])),
                     x,
                     Bool.pick(List<&2, String>, s, acc,
                       List.append(&2, String, acc, [P.rr_node_str(ar, x)])))

def rr_dump(+ar: O.Arena, +root: U32) -> String:
  String.join(rr_dump.go(O.Arena.budget(ar), [root], ar, Nil{}, root, Nil{}), ";")

def rr_map_str(+xs: List<&2, P.ApRep>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: rr_map_str(t, List.append(&2, String, acc,
      [String.concat([U32.show(P.ApRep.old(h)), "->", U32.show(P.ApRep.new(h))])]))
# the last element of a list -- the row's spelling of the walk's end.
def rr_list_last(+xs: List<&2, U32>, acc: U32) -> U32:
  match xs:
    case Nil{}: acc
    case h <> t: rr_list_last(t, h)
