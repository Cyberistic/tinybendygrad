# gates/fixtures/ops_amd.bend -- the instrument moved out of `tinybendygrad/runtime/ops_amd.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_amd.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/device.bend as D
import ./../../tinybendygrad/runtime/support/trace.bend as T

def DESC_BYTES() -> U32: 64

def RING_USB() -> U32: U32.shln(1, 20n)

def RING_HOST() -> U32: U32.shln(16, 20n)

def RTALLOC_USB() -> U32: U32.shln(4, 20n)

def RTALLOC_HOST() -> U32: U32.shln(64, 20n)

def IFACE_KFD() -> U32: 0

def IFACE_PCI() -> U32: 1

def IFACE_USB() -> U32: 2

def A.at(a: P.A) -> U32:
  match a:
    case P.A{at, k}: at

def A.k(a: P.A) -> U32:
  match a:
    case P.A{at, k}: k

def Tr.seq(t: T.Tr, pat: List<&2, T.Call>) -> Bool: T.Tr.has(T.Tr.calls(t), pat)

def args.glob.go(n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: args.glob.go(m, List.append(&2, U32, acc, [8]))

def args.slots(ks: List<&2, U32>, +off: U32, acc: List<&2, P.A>) -> List<&2, P.A>:
  match ks:
    case Nil{}: acc
    case +k <> t: args.slots(t, P.Sig.nxt(P.sig.slot(off, k)),
      List.append(&2, P.A, acc, [P.A{P.Sig.at(P.sig.slot(off, k)), k}]))

def pack.put(cont: Bool, gap: U32, w: U32, +acc: List<&2, P.E>) -> List<&2, P.E>:
  Bool.pick(List<&2, P.E>, cont, acc,
    List.append(&2, P.E, acc, [P.E{1, gap}]))

def pack.go(as: List<&2, P.A>, +end: U32, acc: List<&2, P.E>) -> List<&2, P.E>:
  match as:
    case Nil{}: acc
    case +a <> t: pack.go(t, U32.add(A.at(a), A.k(a)),
      List.append(&2, P.E, pack.put((U32.is_eq(A.at(a), end)), (U32.sub(A.at(a), end)), (A.k(a)), acc), [P.E{0, (A.k(a))}]))

def Gr.g(x: P.Gr) -> U32:
  match x:
    case P.Gr{g, l}: g

def Gr.l(x: P.Gr) -> U32:
  match x:
    case P.Gr{g, l}: l

def pkt.grid.go(n: Nat, +a: P.Gr, +b: P.Gr, +c: P.Gr, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: pkt.grid.go(m, b, c, P.Gr{0, 0},
      List.append(&2, U32, acc, [U32.mul(Gr.g(a), Gr.l(a))]))

def pkt.sh_tail(n: Nat, acc: List<&2, P.E>) -> List<&2, P.E>:
  match n:
    case 0n: acc
    case 1n+m: pkt.sh_tail(m, List.append(&2, P.E, acc, [P.E{0, 8}]))

def nolru_of(f: D.Flags) -> Bool:
  match f:
    case D.Flags{nolru, ext}: nolru

def ext_of(f: D.Flags) -> Bool:
  match f:
    case D.Flags{nolru, ext}: ext

def spec_ring() -> D.Bspec: D.Bspec{True{}, True{}, True{}, False{}, False{}}

def spec_prog() -> D.Bspec: D.Bspec{False{}, True{}, False{}, True{}, False{}}

def spec_prof(+host: Bool) -> D.Bspec: D.Bspec{host, True{}, host, True{}, False{}}

def spec_scratch() -> D.Bspec: D.Bspec{False{}, False{}, False{}, True{}, False{}}

def Ver.ma(x: P.Ver) -> U32:
  match x:
    case P.Ver{ma, mi, st}: ma

def Ver.mi(x: P.Ver) -> U32:
  match x:
    case P.Ver{ma, mi, st}: mi

def Ver.st(x: P.Ver) -> U32:
  match x:
    case P.Ver{ma, mi, st}: st

def vge3(+x: P.Ver, +y: P.Ver) -> Bool:
  Bool.or(U32.is_gt(Ver.ma(x), Ver.ma(y)),
    Bool.and(U32.is_eq(Ver.ma(x), Ver.ma(y)),
      Bool.or(U32.is_gt(Ver.mi(x), Ver.mi(y)),
        Bool.and(U32.is_eq(Ver.mi(x), Ver.mi(y)), U32.is_ge(Ver.st(x), Ver.st(y))))))

def is_am(+iface: U32) -> Bool:
  Bool.or(U32.is_eq(iface, IFACE_PCI()),
    Bool.or(U32.is_eq(iface, IFACE_USB()),
      Bool.or(U32.is_eq(iface, 5), U32.is_eq(iface, 6))))

def scr_align(t0: U32) -> U32:
  Bool.pick(U32, U32.is_eq(t0, 9), 1024, 256)

def scr_per_thread(ps: U32, t0: U32) -> U32:
  H.round_up_u32(U32.max((ps), 128), U32.div(scr_align(t0), 64))

def scr_per_xcc(spt: U32, slots: U32, cu: U32) -> U32:
  U32.mul(U32.mul(U32.mul(spt, 64), slots), cu)

def scr_max_waves(cu: U32, slots: U32, xccs: U32) -> U32:
  U32.mul(U32.mul(cu, slots), xccs)

def scr_wave_scratch(spt: U32, t0: U32) -> U32:
  H.ceildiv_u32(U32.mul(64, spt), scr_align(t0))

def scr_num_waves(spx: U32, wsc: U32, +t0: U32, se: U32) -> U32:
  U32.div(U32.div(spx, U32.mul(wsc, scr_align(t0))), Bool.pick(U32, U32.is_eq(t0, 9), 1, se))

def tmp_ring(nw: U32, msw: U32, wsc: U32) -> U32:
  U32.or(U32.and(U32.min(nw, msw), 4095), U32.shln(wsc, 12n))

def q_lds_per_cu(t0: U32, t1: U32, lds_kb: U32) -> U32:
  Bool.pick(U32, Bool.and(U32.is_eq(t0, 9), U32.is_eq(t1, 5)),
    U32.shln(lds_kb, 10n), 65536)

def q_is_heavy(+t0: U32, +t1: U32, +t2: U32) -> Bool:
  Bool.or(Bool.or(Bool.or(
    Bool.and(Bool.and(U32.is_eq(t0, 11), U32.is_eq(t1, 0)), Bool.or(U32.is_eq(t2, 0), U32.is_eq(t2, 1))),
    Bool.and(Bool.and(U32.is_eq(t0, 11), U32.is_eq(t1, 5)), U32.is_eq(t2, 1))),
    Bool.and(Bool.and(U32.is_eq(t0, 12), U32.is_eq(t1, 0)), Bool.or(U32.is_eq(t2, 0), U32.is_eq(t2, 1)))),
    False{})

def q_vgpr_per_cu(+t0: U32, t1: U32, t2: U32) -> U32:
  Bool.pick(U32, q_is_heavy(t0, t1, t2), 393216,
    Bool.pick(U32, U32.is_eq(t0, 9), 524288, 262144))

def sq_shl5(+x: U32) -> H.I64:
  H.i64_of_hi_lo(U32.or(H.match_hi(H.i32_is_neg(x)), U32.shrn(x, 27n)), U32.shln(x, 5n))

def sq_masked(raw: U32) -> U32: U32.and(raw, 536870911)

def sq_mk(gsize: U32, cu_cnt: U32, se_cnt: U32, cpus: U32, i: U32) -> P.Mk:
  P.Mk{U32.sub(U32.shln(1, U32.to_nat(U32.add(U32.div(gsize, U32.mul(U32.div(cu_cnt, se_cnt), 4)), Bool.pick(U32, U32.is_eq(i, 0), 1, 0)))), 1), U32.sub(U32.shln(1, U32.to_nat(U32.div((cpus), 2))), 1)}

def Mk.cm(m: P.Mk) -> U32:
  match m:
    case P.Mk{cm, sm}: cm

def Mk.sm(m: P.Mk) -> U32:
  match m:
    case P.Mk{cm, sm}: sm

def sq_lo(+m: P.Mk) -> U32: U32.and(Mk.cm(m), Mk.sm(m))

def sq_hi(+m: P.Mk) -> U32: U32.shln(U32.and(U32.shln(Mk.cm(m), 16n), Mk.sm(m)), 16n)

def CALL_FINI() -> U32: 9
