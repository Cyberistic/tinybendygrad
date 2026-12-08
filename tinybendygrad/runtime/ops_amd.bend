
#   * `pd.lds` used `ceildiv` where `tinygrad/runtime/ops_amd.py:522 symbol=_amd_program_image` uses `//`, i.e. FLOOR, so
import Base
import ../helpers.bend as H
import ../device.bend as D
import ./support/trace.bend as T

# ops_amd.py:36, "based on a comment in nvd.h".
def EVENT_INDEX_PARTIAL_FLUSH() -> U32: 4
# :37-39. The three `WAIT_REG_MEM_FUNCTION_*`.
def WAIT_REG_MEM_FUNCTION_EQ() -> U32: 3
def WAIT_REG_MEM_FUNCTION_NEQ() -> U32: 4
def WAIT_REG_MEM_FUNCTION_GEQ() -> U32: 5
def AQL_HDR() -> U32: 5376
def HSA_PACKET_HEADER_BARRIER_BIT() -> U32: 8
def HSA_FENCE_SCOPE_SYSTEM() -> U32: 4
def HSA_PACKET_HEADER_SCACQUIRE_FENCE_SCOPE_BIT() -> U32: 10
def HSA_PACKET_HEADER_SCRELEASE_FENCE_SCOPE_BIT() -> U32: 11
def HSA_PACKET_HEADER_TYPE() -> U32: 0
def HSA_PACKET_TYPE_KERNEL_DISPATCH() -> U32: 2
def HSA_PACKET_TYPE_VENDOR_SPECIFIC() -> U32: 0
def HSA_KERNEL_DISPATCH_PACKET_SETUP_DIMENSIONS() -> U32: 0
# `hsa.AMD_KERNEL_CODE_PROPERTIES_*`. The two bits :553 and :560 read.
def KPROPS_EDP_BIT() -> U32: 1
def KPROPS_EPS_BIT() -> U32: 0
# `hsa.amd_queue_t`, :929-930. `AMD_QUEUE_PROPERTIES_IS_PTR64 | ENABLE_PROFILING`.
def QPROP_IS_PTR64_BIT() -> U32: 1
def QPROP_PROFILING_BIT() -> U32: 3
def PKT_BYTES() -> U32: 64
def PKT_HEAD() -> U32: 12
def PKT_MID() -> U32: 8
def PKT_TAIL() -> U32: 16
def DESC_BYTES() -> U32: 64
def LDS_GRANULE() -> U32: 512
def LDS_MASK() -> U32: 511
# :556, `rsrc1 | ((1<<20) if dev.target[0]==11 else 0)` -- priv=1 for cwsr.
def RSRC1_PRIV_BIT_GFX11() -> U32: 20
# :557, `rsrc2 | (lds<<15)`.
def RSRC2_LDS_SHIFT() -> U32: 15
# :557, `wave32=bool(kernel_code_properties & 1024)`.
def WAVE32_BIT() -> U32: 10
# :883/:996, `mmap.PAGESIZE`.
def PAGESIZE() -> U32: 4096
# :976-977, the scratch alignment ladder, keyed on `target[0] != 9`.
def LANES_PER_WAVE() -> U32: 64
def GETADDR_BYTES() -> U32: 8
def MEM_ALIGN_GFX9() -> U32: 1024
def MEM_ALIGN_NEW() -> U32: 256
# :974/:990, the floor on a private segment.
def PRIV_FLOOR() -> U32: 128
# :951-952, the four per-CU sizes in `wg_data_size`.
def SGRP_PER_CU() -> U32: 16384
def HWREG_PER_CU() -> U32: 4096
def LDS_PER_CU_GFX9_5() -> U32: 65536
def VGPR_PER_CU_HEAVY() -> U32: 393216
def VGPR_PER_CU_GFX9() -> U32: 524288
def VGPR_PER_CU_LIGHT() -> U32: 262144
def CTL_WAVES_GFX9() -> U32: 8
def CTL_WAVES_NEW() -> U32: 12
# :956, the ring size, and :957 the eop buffer.
def RING_USB() -> U32: U32.shln(1, 20n)
def RING_HOST() -> U32: U32.shln(16, 20n)
def EOP_SIZE() -> U32: 4096
# :880, the two SDMA copy ceilings.
def MAXCOPY_BIG() -> U32: 1073741824
def MAXCOPY_SMALL() -> U32: 4194304
# :838-840, the three class attributes.
def TIMESTAMP_DIVIDER() -> U32: 100
def SLEEP_TIMEOUT_MS() -> U32: 200
def RTALLOC_USB() -> U32: U32.shln(4, 20n)
def RTALLOC_HOST() -> U32: U32.shln(64, 20n)
# :99, `wgp << 2 | (instance or 0)`.
def GRBM_WGP_SHIFT() -> U32: 2
# :378, the three architected SGPRs of a private segment.
def SCRATCH_FLAG_BIT() -> U32: 63
def UREG1_VALUE() -> U32: 4294967295
def UREG2_VALUE() -> U32: 549535744
# :891, `ctx.queue_buffer(b.tag)` and :944's allow-list, in Python's order.
def QF_RING() -> U32: 0
def QF_WRITE_PTR() -> U32: 1
def QF_DOORBELL() -> U32: 2
def QF_PUT_VALUE() -> U32: 3
# the four device-call kinds the trace carries, as a Tag per class
def IFACE_KFD() -> U32: 0
def IFACE_PCI() -> U32: 1
def IFACE_USB() -> U32: 2
def IFACE_MOCKKFD() -> U32: 3
def IFACE_MOCK() -> U32: 4
def IFACE_MOCKPCI() -> U32: 5
def IFACE_MOCKUSB() -> U32: 6
def MOD_OFFSETS() -> U32: 0
def MOD_SOC() -> U32: 1
def MOD_PM4() -> U32: 2
def MOD_SDMA() -> U32: 3
def MOD_GC() -> U32: 4
def MOD_NBIO() -> U32: 5
def MOD_N() -> U32: 6


type Tr is Data:
  Tr{calls: List<&2, T.Call>, next: U32, refused: Bool, nth: U32, at: U32}

type Pd is Data:
  Pd{desc_off: U32, entry_off: U32, rsrc1: U32, rsrc2: U32, rsrc3: U32,
     wave32: Bool, priv: U32, grp: U32, kaseg: U32, edp: U32, epsgpr: U32}

type E is Data:
  E{k: U32, n: U32}

type A is Data:
  A{at: U32, k: U32}

def A.at(a: A) -> U32:
  match a:
    case A{at, k}: at

def A.k(a: A) -> U32:
  match a:
    case A{at, k}: k

type Dev is Data:
  Dev{iface: U32, target: U32, t0: U32, t1: U32, t2: U32, xccs: U32,
      se_cnt: U32, cu_cnt: U32, waves_per_cu: U32, wave_cnt: U32,
      max_copy_size: U32, is_aql: Bool, ver: U32, sdma: U32, t: Tr}


def Tr.of() -> Tr: Tr{Nil{}, 0, False{}, 0, 0}

def Tr.calls(t: Tr) -> List<&2, T.Call>:
  match t:
    case Tr{calls, next, refused, nth, at}: calls

def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next, refused, nth, at}: next

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, refused, nth, at}: refused

def Tr.fail_at(t: Tr, n: U32) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}: Tr{calls, next, refused, nth, n}

def Tr.reset(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}: Tr{Nil{}, 0, False{}, nth, at}

def Tr.here(t: Tr) -> U32: Tr.next(t)

def Tr.emit.go(+refused: Bool, k: U32, arg: U32, +calls: List<&2, T.Call>,
               +next: U32, nth: U32, at: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{k, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), refused, nth, at}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}:
      Tr.emit.go(refused, k, arg, calls, next, nth, at)

def Tr.refuse.go(+refused: Bool, +nth: U32, +at: U32) -> Tr:
  Tr{Nil{}, 0, Bool.or(refused, U32.is_eq(U32.add(nth, 1), at)),
     Bool.pick(U32, refused, nth, U32.add(nth, 1)), at}

def Tr.refuse(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}: Tr.refuse.go(refused, nth, at)




def Tr.seen(t: Tr) -> U32: U32.from_nat(List.length(&2, T.Call, Tr.calls(t)))


def Tr.seq(t: Tr, pat: List<&2, T.Call>) -> Bool: T.Tr.has(Tr.calls(t), pat)

def args.glob.go(n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: args.glob.go(m, List.append(&2, U32, acc, [GETADDR_BYTES()]))

type Sig is Data:
  Sig{at: U32, next: U32}

def Sig.at(x: Sig) -> U32:
  match x:
    case Sig{at, next}: at

def Sig.nxt(x: Sig) -> U32:
  match x:
    case Sig{at, next}: next

def sig.slot(+off: U32, +k: U32) -> Sig:
  Sig{H.round_up_u32(off, k), U32.add(H.round_up_u32(off, k), k)}

def sig.step(s: Sig, acc: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, acc, [Sig.at(s)])

def sig.go(ks: List<&2, U32>, +off: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match ks:
    case Nil{}: acc
    case +k <> t: sig.go(t, Sig.nxt(sig.slot(off, k)), sig.step(sig.slot(off, k), acc))

# `(2)` again, as PAIRS, because `pack_args` needs the width beside each slot.
def args.slots(ks: List<&2, U32>, +off: U32, acc: List<&2, A>) -> List<&2, A>:
  match ks:
    case Nil{}: acc
    case +k <> t: args.slots(t, Sig.nxt(sig.slot(off, k)),
      List.append(&2, A, acc, [A{Sig.at(sig.slot(off, k)), k}]))

def pack.put(cont: Bool, gap: U32, w: U32, +acc: List<&2, E>) -> List<&2, E>:
  Bool.pick(List<&2, E>, cont, acc,
    List.append(&2, E, acc, [E{1, gap}]))

def pack.one(cont: Bool, gap: U32, +w: U32, acc: List<&2, E>) -> List<&2, E>:
  List.append(&2, E, pack.put(cont, gap, w, acc), [E{0, w}])

def pack.go(as: List<&2, A>, +end: U32, acc: List<&2, E>) -> List<&2, E>:
  match as:
    case Nil{}: acc
    case +a <> t: pack.go(t, U32.add(A.at(a), A.k(a)),
      pack.one(U32.is_eq(A.at(a), end), U32.sub(A.at(a), end), A.k(a), acc))

def pk_end.go(ks: List<&2, U32>, +off: U32) -> U32:
  match ks:
    case Nil{}: off
    case +k <> t: pk_end.go(t, Sig.nxt(sig.slot(off, k)))

def pack_end(ks: List<&2, U32>) -> U32: pk_end.go(ks, 0)

def pack.tail(end: U32, size: U32) -> List<&2, E>:
  List.append(&2, E, Nil{}, [E{1, U32.sub(size, end)}])

type Gr is Data:
  Gr{g: U32, l: U32}

def Gr.g(x: Gr) -> U32:
  match x:
    case Gr{g, l}: g

def Gr.l(x: Gr) -> U32:
  match x:
    case Gr{g, l}: l

def pkt.grid.go(n: Nat, +a: Gr, +b: Gr, +c: Gr, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: pkt.grid.go(m, b, c, Gr{0, 0},
      List.append(&2, U32, acc, [U32.mul(Gr.g(a), Gr.l(a))]))

def pkt.sh_seeds() -> List<&2, E>:
  List.append(&2, E, List.append(&2, E, List.append(&2, E, List.append(&2, E, List.append(&2, E, Nil{},
    [E{1, PKT_HEAD()}]), [E{0, 4}]), [E{0, 4}]), [E{0, 4}]), [E{1, PKT_MID()}])

def pkt.sh_tail(n: Nat, acc: List<&2, E>) -> List<&2, E>:
  match n:
    case 0n: acc
    case 1n+m: pkt.sh_tail(m, List.append(&2, E, acc, [E{0, 8}]))


def Pd.of() -> Pd: Pd{0, 0, 0, 0, 0, False{}, 0, 0, 0, 0, 0}

def Pd.desc_off(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: desc_off

def Pd.entry_off(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: entry_off

def Pd.rsrc1(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: rsrc1

def Pd.rsrc2(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: rsrc2

def Pd.rsrc3(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: rsrc3

def Pd.wave32(x: Pd) -> Bool:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: wave32

def Pd.priv(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: priv

def Pd.grp(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: grp

def Pd.kaseg(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: kaseg

def Pd.edp(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: edp

def Pd.epsgpr(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: epsgpr

def pd.lds(gs: U32) -> U32:
  U32.and(H.floordiv_u32(U32.add(gs, U32.sub(LDS_GRANULE(), 1)), LDS_GRANULE()), LDS_MASK())

def pd.lds_cap(lds_kb: U32) -> U32:
  U32.div(U32.mul(lds_kb, 1024), LDS_GRANULE())

# :556, `rsrc1 | ((1<<20) if dev.target[0]==11 else 0)`.
def pd.rsrc1_of(+r1: U32, t0: U32) -> U32:
  Bool.pick(U32, U32.is_eq(t0, 11), U32.or(r1, U32.shln(1, U32.to_nat(RSRC1_PRIV_BIT_GFX11()))), r1)

# :557, `rsrc2 | (lds<<15)`.
def pd.rsrc2_of(r2: U32, gs: U32) -> U32:
  U32.or(r2, U32.shln(pd.lds(gs), U32.to_nat(RSRC2_LDS_SHIFT())))

# :557, `wave32=bool(kernel_code_properties & 1024)`.
def pd.wave32_of(kp: U32) -> Bool:
  U32.is_ne(U32.and(kp, U32.shln(1, U32.to_nat(WAVE32_BIT()))), 0)

def pd.edp_of(kp: U32) -> U32: U32.and(kp, U32.shln(1, U32.to_nat(KPROPS_EDP_BIT())))
def pd.epsgpr_of(kp: U32) -> U32: U32.and(kp, U32.shln(1, U32.to_nat(KPROPS_EPS_BIT())))


type CKey is Data:
  CKey{lib: U32, ndev: U32}

def CKey.lib(k: CKey) -> U32:
  match k:
    case CKey{lib, ndev}: lib

def CKey.ndev(k: CKey) -> U32:
  match k:
    case CKey{lib, ndev}: ndev

def CKey.same(a: CKey, +b: CKey) -> Bool:
  match a:
    case CKey{+lib, +ndev}: Bool.and(U32.is_eq(lib, CKey.lib(b)), U32.is_eq(ndev, CKey.ndev(b)))

# (device.py:435), through a `BufferSpec`:
def flags_of(x: D.Bspec) -> D.Flags: D.Bspec.go(x)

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

def hx.digit(+v: U32) -> String:
  Bool.pick(String, U32.is_lt(v, 10), String.from_list([Char.from_u32(U32.add(48, v))]),
    String.from_list([Char.from_u32(U32.add(87, v))]))

def hx.lead(+v: U32) -> String:
  Bool.pick(String, U32.is_lt(v, 16), "", hx.digit(U32.div(v, 16)))

def hx.sh(+v: U32) -> String:
  String.concat([hx.lead(v), hx.digit(U32.mod(v, 16))])

type Ver is Data:
  Ver{ma: U32, mi: U32, st: U32}

def Ver.of(a: U32, b: U32, c: U32) -> Ver: Ver{a, b, c}

def Ver.ma(x: Ver) -> U32:
  match x:
    case Ver{ma, mi, st}: ma

def Ver.mi(x: Ver) -> U32:
  match x:
    case Ver{ma, mi, st}: mi

def Ver.st(x: Ver) -> U32:
  match x:
    case Ver{ma, mi, st}: st

def vge3(+x: Ver, +y: Ver) -> Bool:
  Bool.or(U32.is_gt(Ver.ma(x), Ver.ma(y)),
    Bool.and(U32.is_eq(Ver.ma(x), Ver.ma(y)),
      Bool.or(U32.is_gt(Ver.mi(x), Ver.mi(y)),
        Bool.and(U32.is_eq(Ver.mi(x), Ver.mi(y)), U32.is_ge(Ver.st(x), Ver.st(y))))))

def is_am(+iface: U32) -> Bool:
  Bool.or(U32.is_eq(iface, IFACE_PCI()),
    Bool.or(U32.is_eq(iface, IFACE_USB()),
      Bool.or(U32.is_eq(iface, IFACE_MOCKPCI()), U32.is_eq(iface, IFACE_MOCKUSB()))))

def scr_align(t0: U32) -> U32:
  Bool.pick(U32, U32.is_eq(t0, 9), MEM_ALIGN_GFX9(), MEM_ALIGN_NEW())

# :974, `private_segment_size = max(private_segment_size, 128)`.
def scr_floor(ps: U32) -> U32: U32.max(ps, PRIV_FLOOR())

def scr_per_thread(ps: U32, t0: U32) -> U32:
  H.round_up_u32(scr_floor(ps), U32.div(scr_align(t0), LANES_PER_WAVE()))

# :979, `size_per_xcc = size_per_thread * 64 * max_slots * cu_cnt`.
def scr_per_xcc(spt: U32, slots: U32, cu: U32) -> U32:
  U32.mul(U32.mul(U32.mul(spt, LANES_PER_WAVE()), slots), cu)

def scr_max_waves(cu: U32, slots: U32, xccs: U32) -> U32:
  U32.mul(U32.mul(cu, slots), xccs)

# :983, `wave_scratch = ceildiv(64 * size_per_thread, mem_alignment)`.
def scr_wave_scratch(spt: U32, t0: U32) -> U32:
  H.ceildiv_u32(U32.mul(LANES_PER_WAVE(), spt), scr_align(t0))

def scr_num_waves(spx: U32, wsc: U32, +t0: U32, se: U32) -> U32:
  U32.div(U32.div(spx, U32.mul(wsc, scr_align(t0))), Bool.pick(U32, U32.is_eq(t0, 9), 1, se))

def tmp_ring(nw: U32, msw: U32, wsc: U32) -> U32:
  U32.or(U32.and(U32.min(nw, msw), 4095), U32.shln(wsc, 12n))

def q_lds_per_cu(t0: U32, t1: U32, lds_kb: U32) -> U32:
  Bool.pick(U32, Bool.and(U32.is_eq(t0, 9), U32.is_eq(t1, 5)),
    U32.shln(lds_kb, 10n), LDS_PER_CU_GFX9_5())

def q_is_heavy(+t0: U32, +t1: U32, +t2: U32) -> Bool:
  Bool.or(Bool.or(Bool.or(
    Bool.and(Bool.and(U32.is_eq(t0, 11), U32.is_eq(t1, 0)), Bool.or(U32.is_eq(t2, 0), U32.is_eq(t2, 1))),
    Bool.and(Bool.and(U32.is_eq(t0, 11), U32.is_eq(t1, 5)), U32.is_eq(t2, 1))),
    Bool.and(Bool.and(U32.is_eq(t0, 12), U32.is_eq(t1, 0)), Bool.or(U32.is_eq(t2, 0), U32.is_eq(t2, 1)))),
    False{})

def q_vgpr_per_cu(+t0: U32, t1: U32, t2: U32) -> U32:
  Bool.pick(U32, q_is_heavy(t0, t1, t2), VGPR_PER_CU_HEAVY(),
    Bool.pick(U32, U32.is_eq(t0, 9), VGPR_PER_CU_GFX9(), VGPR_PER_CU_LIGHT()))

# THE QUEUE TAG GRAMMAR, :943-946 and hcq2.py:66.

def to_lower(+c: U32) -> U32: Bool.pick(U32, U32.is_ge(c, 65), U32.add(c, 32), c)

# the four field names, in :944's order, and their order is not alphabetical.
def qf_name(i: U32) -> String:
  match i:
    case 0: "ring"
    case 1: "write_ptr"
    case 2: "doorbell"
    case 3: "put_value"
    case _: ""

def fold_q(+q: String) -> String:
  Bool.pick(String, String.eq(q, "COMPUTE:0"), "compute_0",
    Bool.pick(String, String.eq(q, "SDMA:0"), "sdma_0",
      Bool.pick(String, String.eq(q, "SDMA:3"), "sdma_3",
        Bool.pick(String, String.eq(q, "SDMA:7"), "sdma_7",
          Bool.pick(String, String.eq(q, "COMPUTE:1"), "compute_1", "")))))

def to_name(f: U32, q: String) -> String:
  String.concat([qf_name(f), "_", fold_q(q)])

def qb_split(tag: String) -> List<&2, U32>:
  List.append(&2, U32, List.append(&2, U32, List.append(&2, U32, Nil{},
    [0]), [1]), [2])

def sq_shl5(+x: U32) -> H.I64:
  H.i64_of_hi_lo(U32.or(H.match_hi(H.i32_is_neg(x)), U32.shrn(x, 27n)), U32.shln(x, 5n))

def sq_masked(raw: U32) -> U32: U32.and(raw, 536870911)

def sq_cu_mask(gsize: U32, cu_cnt: U32, se_cnt: U32, i: U32) -> U32:
  U32.sub(U32.shln(1, U32.to_nat(U32.add(U32.div(gsize, U32.mul(U32.div(cu_cnt, se_cnt), 4)),
    Bool.pick(U32, U32.is_eq(i, 0), 1, 0)))), 1)

def sq_sa_mask(cpus: U32) -> U32: U32.sub(U32.shln(1, U32.to_nat(U32.div(cpus, 2))), 1)

type Mk is Data:
  Mk{cm: U32, sm: U32}

def sq_mk(gsize: U32, cu_cnt: U32, se_cnt: U32, cpus: U32, i: U32) -> Mk:
  Mk{sq_cu_mask(gsize, cu_cnt, se_cnt, i), sq_sa_mask(cpus)}

def Mk.cm(m: Mk) -> U32:
  match m:
    case Mk{cm, sm}: cm

def Mk.sm(m: Mk) -> U32:
  match m:
    case Mk{cm, sm}: sm

def sq_lo(+m: Mk) -> U32: U32.and(Mk.cm(m), Mk.sm(m))
def sq_hi(+m: Mk) -> U32: U32.shln(U32.and(U32.shln(Mk.cm(m), 16n), Mk.sm(m)), 16n)


def CALL_SELECT() -> U32: 0
def CALL_OPEN() -> U32: 1
def CALL_GET_VERSION() -> U32: 2
def CALL_ACQUIRE_VM() -> U32: 3
def CALL_RUNTIME_ENABLE() -> U32: 4
def CALL_IMPORT() -> U32: 5
def CALL_SUPER() -> U32: 6
def CALL_ALLOC() -> U32: 7
def CALL_SETUP_RING() -> U32: 8
def CALL_FINI() -> U32: 9

# the first five, before the arch is even known.
def dev.head(t: Tr, iface: U32) -> Tr:
  Tr.emit(CALL_SELECT(), iface, Tr.emit(CALL_OPEN(), 0,
    Tr.emit(CALL_GET_VERSION(), 0, Tr.emit(CALL_ACQUIRE_VM(), 0,
    Tr.emit(CALL_RUNTIME_ENABLE(), 0, t)))))

def dev.imports.go(n: Nat, +id: U32, acc: Tr) -> Tr:
  match n:
    case 0n: acc
    case 1n+m: dev.imports.go(m, id, Tr.emit(CALL_IMPORT(), id, acc))

def dev.imports(t: Tr) -> Tr: dev.imports.go(U32.to_nat(MOD_N()), 0, t)

def dev.tail(t: Tr, ring: U32, gart: U32) -> Tr:
  Tr.emit(CALL_SETUP_RING(), 0, Tr.emit(CALL_ALLOC(), gart,
    Tr.emit(CALL_ALLOC(), ring, Tr.emit(CALL_SUPER(), 0, t))))
