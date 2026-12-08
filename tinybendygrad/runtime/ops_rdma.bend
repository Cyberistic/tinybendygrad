#      `rdma_copies` (tinygrad/runtime/ops_rdma.py:107 symbol=rdma_copies) puts BOTH in every work queue element. So there is a


import Base
import ../helpers.bend as H
import ../device.bend as D
import ../LAWS/spec.bend as S
import ./support/trace.bend as T

# `tinygrad/runtime/support/rdma/bnxtdev.py:12` and the enums out of

def RDMA_CHUNK() -> U32: 1073741824
def PAGE() -> U32: 4096
def WQE_SIZE() -> U32: 128
def RING_ENTRIES() -> U32: 4096
def CQ_ENTRIES() -> U32: 4096
def MTU() -> U32: 4096

# `db_value` (bnxtdev.py:164). Two constants, one width, and confusing them is
def PSN_MASK() -> U32: 16777215
def DB_INDEX_MASK() -> U32: 16777215
def DB_EPOCH_SHIFT() -> U32: 24

def DBC_DBC_TYPE_SQ() -> U32: 0
def DBC_DBC_TYPE_RQ() -> U32: 268435456
def DBC_DBC_TYPE_CQ() -> U32: 1073741824
def DBC_DBC_XID_MASK() -> U32: 1048575
def DBC_DBC_PATH_ROCE() -> U32: 0
def BNXT_QPLIB_DBR_VALID() -> U32: 67108864
def SQ_SEND_FLAGS_SIGNAL_COMP() -> U32: 1

# ops_rdma.py:18 -- `BNXT_IDS = (0x14e4, ((0xffff, (0x1760,)),), 0x02)`.
def BNXT_VENDOR() -> U32: 5348
def BNXT_MASK() -> U32: 65535
def BNXT_DEVICE_ID() -> U32: 5984
def BNXT_BASE_CLASS() -> U32: 2
def VRAM_BAR() -> U32: 2

# `send_wqe`/`recv_wqe` (bnxtdev.py:18-19), `struct.pack("<BBB5xI20xQII", 0,
def WQE_KIND() -> U32: 3
def RECV_KIND() -> U32: 128
def HDR_WORDS() -> U32: 8
def SEND_SIZE_AT() -> U32: 2

# ops_rdma.py:48 -- `(12, 13, 16, 18, 20, 21, 22, 30)`, the page sizes the NIC
def LP_12() -> U32: 12
def LP_13() -> U32: 13
def LP_16() -> U32: 16
def LP_18() -> U32: 18
def LP_20() -> U32: 20
def LP_21() -> U32: 21
def LP_22() -> U32: 22
def LP_30() -> U32: 30

# the `None` answers.
def NO_KEY() -> U32: 0
def NO_LOG_PAGE() -> U32: 0

# ops_rdma.py:48 `if not align & ((1 << l) - 1)`, and ops_rdma.py:145's three
def LP_MASK_OF(l: U32) -> U32: U32.sub(U32.shln(1, U32.to_nat(l)), 1)
def MSN_PSN_AT() -> U32: 24
def MSN_SLOT_HI_AT() -> U32: 16

# `AddrSpace` (support/memory.py) is `[PHYS, SYS, PEER]`, so SYS is index 1.
def ASPACE_SYS() -> U32: 1

# ops_rdma.py:35 `& ~0xfff` and :129 `& 0xfff`. The same mask used twice, in
def PAGE_MASK() -> U32: 4095


def CALL_OPEN() -> U32: 0
def CALL_DEVICE() -> U32: 1
def CALL_MAP_BAR() -> U32: 2
def CALL_BAR_INFO() -> U32: 3
def CALL_ALLOC_SYSMEM() -> U32: 4
def CALL_ALLOC_VADDR() -> U32: 5
def CALL_REGISTER() -> U32: 6
def CALL_UNREGISTER() -> U32: 7
def CALL_QP_NEW() -> U32: 8
def CALL_QP_CONNECT() -> U32: 9
def CALL_FINI() -> U32: 10
def CALL_BUFFER() -> U32: 11
def CALL_INS_WRITE() -> U32: 12
def CALL_INS_WAIT() -> U32: 13
def CALL_INS_BARRIER() -> U32: 14
def CALL_REFUSE() -> U32: 15

def OBJ_NONE() -> U32: 0


type Tr is Data:
  Tr{calls: List<&2, T.Call>, next: U32, refused: Bool}

type PEnt is Data:
  PEnt{va: U32, key: U32}

type Pdt is Data:
  Pdt{es: List<&2, PEnt>}

# ops_rdma.py:20-36 `BNXTIface`, only what the file itself writes: the device it
type Iface is Data:
  Iface{dev: String, ix: U32, bar: U32, base_class: U32, db_off: U32, snooped: Bool, t: Tr}

# ops_rdma.py:66-71 `RDMADevice`: the device string, the ONE iface, the
type Rdma is Data:
  Rdma{dev: String, ifaces: U32, alloc: U32, runtime: U32, nrender: U32, did: U32, peer: String, t: Tr}

type Wqe is Data:
  Wqe{n: U32, p: U32, off: U32, size: U32}

def Wqe.n(w: Wqe) -> U32:
  match w:
    case Wqe{n, p, off, size}: n

def Wqe.p(w: Wqe) -> U32:
  match w:
    case Wqe{n, p, off, size}: p

def Wqe.off(w: Wqe) -> U32:
  match w:
    case Wqe{n, p, off, size}: off

def Wqe.size(w: Wqe) -> U32:
  match w:
    case Wqe{n, p, off, size}: size


def Tr.of() -> Tr: Tr{Nil{}, 0, False{}}

def Tr.calls(t: Tr) -> List<&2, T.Call>:
  match t:
    case Tr{calls, next, refused}: calls

def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next, refused}: next

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, refused}: refused

def Tr.ncalls(t: Tr) -> U32: U32.from_nat(List.length(&2, T.Call, Tr.calls(t)))

def Tr.here(t: Tr) -> U32: Tr.next(t)

def Tr.reset(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused}: Tr{Nil{}, 0, refused}

def Tr.emit.go(+refused: Bool, k: U32, arg: U32, +calls: List<&2, T.Call>, +next: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{k, arg}])), Bool.pick(U32, refused, next, U32.add(next, 1)), refused}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{+calls, +next, refused}: Tr.emit.go(refused, k, arg, calls, next)

def Tr.refuse.go(+refused: Bool, +calls: List<&2, T.Call>, +next: U32, which: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{CALL_REFUSE(), which}])), next, True{}}

def Tr.refuse(which: U32, t: Tr) -> Tr:
  match t:
    case Tr{+calls, +next, refused}: Tr.refuse.go(refused, calls, next, which)


# the four refusals, in the order the Python can reach them.
def REFUSE_MAP() -> U32: 0
def REFUSE_LOG_PAGE() -> U32: 1
def REFUSE_RING_CAP() -> U32: 2
def REFUSE_NO_KEY() -> U32: 3

def REFUSE_MAP_MSG() -> String: "RDMA requires memory on its node"
def REFUSE_RING_CAP_MSG() -> String: "a batch posts at most a ring of wqes per pair"



def u32_list_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, a)),
                     U32.from_nat(List.length(&2, U32, b))), H.u32_list_eq(a, b))

def ush(xs: List<&2, U32>, +sep: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ush(t, sep, U32.show(x) <> acc)

def ustr(xs: List<&2, U32>) -> String: String.join(ush(xs, ",", Nil{}), ",")


def Pdt.of() -> Pdt: Pdt{Nil{}}

def Pdt.put(+t: Pdt, e: PEnt) -> Pdt:
  match t:
    case Pdt{es}: Pdt{List.append(&2, PEnt, es, [e])}

def Pdt.put2(+va: U32, +key: U32, t: Pdt) -> Pdt: Pdt.put(t, PEnt{va, key})

def Pdt.es(+t: Pdt) -> List<&2, PEnt>:
  match t:
    case Pdt{es}: es

def PEnt.va(e: PEnt) -> U32:
  match e:
    case PEnt{va, key}: va

def PEnt.key(e: PEnt) -> U32:
  match e:
    case PEnt{va, key}: key

def Pdt.len(+t: Pdt) -> U32: U32.from_nat(List.length(&2, PEnt, Pdt.es(t)))

def key_of.put(+e: PEnt, +va: U32, +got: U32) -> U32:
  Bool.pick(U32, Bool.and(U32.is_zero(got), U32.is_eq(PEnt.va(e), va)), PEnt.key(e), got)

def key_of.go(n: Nat, es: List<&2, PEnt>, +va: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match es:
        case Nil{}: got
        case e <> r: key_of.go(m, r, va, key_of.put(e, va, got))

# the reverse direction, which is the same scan with the other field.
def va_of.put(+e: PEnt, +key: U32, +got: U32) -> U32:
  Bool.pick(U32, Bool.and(U32.is_zero(got), U32.is_eq(PEnt.key(e), key)), PEnt.va(e), got)

def va_of.go(n: Nat, es: List<&2, PEnt>, +key: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match es:
        case Nil{}: got
        case e <> r: va_of.go(m, r, key, va_of.put(e, key, got))

def key_of(+t: Pdt, +va: U32) -> U32:
  key_of.go(List.length(&2, PEnt, Pdt.es(t)), Pdt.es(t), va, 0)

def va_of(+t: Pdt, +key: U32) -> U32:
  va_of.go(List.length(&2, PEnt, Pdt.es(t)), Pdt.es(t), key, 0)

# ops_rdma.py:47-48 -- THE PAGE-SIZE DERIVATION, and it is the pure heart of
def align_or.put(pa: U32, sz: U32, acc: U32) -> U32:
  U32.or(acc, U32.or(pa, sz))

def align_or.go(n: Nat, ps: List<&2, U32>, ss: List<&2, U32>, acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match ps:
        case Nil{}: acc
        case p <> rp:
          match ss:
            case Nil{}: acc
            case s <> rs: align_or.go(m, rp, rs, align_or.put(p, s, acc))

def align_or(+va: U32, +ps: List<&2, U32>, +ss: List<&2, U32>) -> U32:
  align_or.go(List.length(&2, U32, ps), ps, ss, va)

# the eight candidates, ascending.
def lp_cands() -> List<&2, U32>:
  [LP_12(), LP_13(), LP_16(), LP_18(), LP_20(), LP_21(), LP_22(), LP_30()]

# `not align & ((1 << l) - 1)` -- one candidate.
def lp_hit(+align: U32, l: U32) -> Bool: U32.is_zero(U32.and(align, LP_MASK_OF(l)))

def log_page.put(+l: U32, align: U32, got: U32) -> U32:
  Bool.pick(U32, lp_hit(align, l), l, got)

def log_page.go(n: Nat, ls: List<&2, U32>, +align: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match ls:
        case Nil{}: got
        case l <> r: log_page.go(m, r, align, log_page.put(l, align, got))

def log_page(+align: U32) -> U32:
  log_page.go(List.length(&2, U32, lp_cands()), lp_cands(), align, NO_LOG_PAGE)

def has_page(align: U32) -> Bool: Bool.not(U32.is_zero(log_page(align)))

# ops_rdma.py:49 -- `[p + off for p, size in paddrs for off in range(0, size, 1 <<
def npages_of(+size: U32, +lp: U32) -> U32:
  Bool.pick(U32, U32.is_zero(lp), 0, U32.div(size, U32.shln(1, U32.to_nat(lp))))

def npages.go(n: Nat, ss: List<&2, U32>, +lp: U32, acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match ss:
        case Nil{}: acc
        case s <> r: npages.go(m, r, lp, U32.add(acc, npages_of(s, lp)))

def npages(+ss: List<&2, U32>, +lp: U32) -> U32:
  npages.go(List.length(&2, U32, ss), ss, lp, 0)

# ops_rdma.py:89-96 -- the six placeholder constructors. Their SIZES are the

def ring_elems.at(recv: Bool) -> U32:
  Bool.pick(U32, recv, WQE_SIZE(), U32.add(WQE_SIZE(), 8))

def ring_elems(+recv: Bool) -> U32: ring_elems.at(recv)

def seq_elems() -> U32: 1
def seq_bytes() -> U32: U32.mul(seq_elems(), S.Dt.itemsize(S.uint64()))
# ops_rdma.py:82-83 -- the EIGHT names `rdma_qp` builds buffers for, IN ORDER. Four
def QP_BUFS() -> List<&2, U32>: [1, 2, 3, 4, 5, 6, 7, 8]

def qp_name(k: U32) -> String:
  match k:
    case 1: "sq"
    case 2: "rq"
    case 3: "scq"
    case 4: "rcq"
    case 5: "sq_seq"
    case 6: "rq_seq"
    case 7: "psn"
    case _: "db"

def qp_name_at(i: Nat) -> String: qp_name(U32.from_nat(i))

def qp_len() -> U32: U32.from_nat(List.length(&2, U32, QP_BUFS()))

# ops_rdma.py:83 -- the three counters are `Buffer(dev, 1, uint64, initial_value=
def qp_is_counter(+k: U32) -> Bool: Bool.and(U32.is_ge(k, 5), U32.is_le(k, 7))

def qp_itemsize(+k: U32) -> U32:
  Bool.pick(U32, qp_is_counter(k), S.Dt.itemsize(S.uint64()), S.Dt.itemsize(S.uint8()))

# `to_name` (tinygrad/helpers.py:24) -- `"_".join(parts).replace(":", "_").lower()`.

def COLON_C() -> Char: Char.from_u32(58)
def UNDER_C() -> Char: Char.from_u32(95)

def tname.put(+h: Char, +acc: List<&2, Char>) -> List<&2, Char>:
  List.append(&2, Char, acc, [Bool.pick(Char, Char.is_eq(h, COLON_C()), UNDER_C(), h)])

def tname.go(n: Nat, cs: List<&2, Char>, acc: List<&2, Char>) -> List<&2, Char>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case h <> t: tname.go(m, t, tname.put(h, acc))

def tname(+s: String) -> String:
  String.to_lower(String.from_list(tname.go(List.length(&2, Char, String.to_list(s)), String.to_list(s), Nil{})))

# ops_rdma.py:20-24 -- `BNXTIface`, the ONE interface `RDMADevice.ifaces` names.

def Iface.of(dev: String, +index: U32, db_off: U32) -> Iface:
  Iface{dev, index, VRAM_BAR(), BNXT_BASE_CLASS(), db_off, True{}, Tr.emit(CALL_OPEN(), BNXT_VENDOR(), Tr.of())}

def Iface.tr(i: Iface) -> Tr:
  match i:
    case Iface{dev, ix, bar, base_class, db_off, snooped, t}: t

def Iface.dev(i: Iface) -> String:
  match i:
    case Iface{dev, ix, bar, base_class, db_off, snooped, t}: dev

def Iface.ix(i: Iface) -> U32:
  match i:
    case Iface{dev, ix, bar, base_class, db_off, snooped, t}: ix

def Iface.bar(i: Iface) -> U32:
  match i:
    case Iface{dev, ix, bar, base_class, db_off, snooped, t}: bar

def Iface.base_class(i: Iface) -> U32:
  match i:
    case Iface{dev, ix, bar, base_class, db_off, snooped, t}: base_class

def Iface.db_off(i: Iface) -> U32:
  match i:
    case Iface{dev, ix, bar, base_class, db_off, snooped, t}: db_off

def Iface.snooped(i: Iface) -> Bool:
  match i:
    case Iface{dev, ix, bar, base_class, db_off, snooped, t}: snooped

def Iface.va_owned(i: Iface) -> Bool: Bool.not(U32.is_zero(Iface.bar(i)))

def Iface.at(i: Iface, t: Tr) -> Iface:
  match i:
    case Iface{dev, ix, bar, base_class, db_off, snooped, _}:
      Iface{dev, ix, bar, base_class, db_off, snooped, t}

# ops_rdma.py:66-71 -- `RDMADevice`, and the ORDER of its two statements.

def ALLOC_BNXT() -> U32: 1
def RENDERERS_PASSED() -> U32: 0
def RENDERERS_EFFECTIVE() -> U32: 1
def RUNTIME_NONE() -> U32: 0

# NOT THE ANSWER. `PCIIfaceBase.peer_group` (support/system.py:297) is
def PEER_PCI() -> String: "PCIDevice"
def PEER_CLASS_NAME() -> U32: 0

def Rdma.of(+dev: String, +ix: U32) -> Rdma:
  Rdma{dev, 1, ALLOC_BNXT(), RUNTIME_NONE(), RENDERERS_EFFECTIVE(), ix, PEER_PCI(), Tr.of()}

def Rdma.dev(r: Rdma) -> String:
  match r:
    case Rdma{dev, ifaces, alloc, runtime, nrender, did, peer, t}: dev

def Rdma.ifaces(r: Rdma) -> U32:
  match r:
    case Rdma{dev, ifaces, alloc, runtime, nrender, did, peer, t}: ifaces

def Rdma.alloc(r: Rdma) -> U32:
  match r:
    case Rdma{dev, ifaces, alloc, runtime, nrender, did, peer, t}: alloc

def Rdma.runtime(r: Rdma) -> U32:
  match r:
    case Rdma{dev, ifaces, alloc, runtime, nrender, did, peer, t}: runtime

def Rdma.nrender(r: Rdma) -> U32:
  match r:
    case Rdma{dev, ifaces, alloc, runtime, nrender, did, peer, t}: nrender

def Rdma.did(r: Rdma) -> U32:
  match r:
    case Rdma{dev, ifaces, alloc, runtime, nrender, did, peer, t}: did

def Rdma.peer(r: Rdma) -> String:
  match r:
    case Rdma{dev, ifaces, alloc, runtime, nrender, did, peer, t}: peer

def Rdma.tr(r: Rdma) -> Tr:
  match r:
    case Rdma{dev, ifaces, alloc, runtime, nrender, did, peer, t}: t

def Rdma.at(r: Rdma, t: Tr) -> Rdma:
  match r:
    case Rdma{dev, ifaces, alloc, runtime, nrender, did, peer, _}:
      Rdma{dev, ifaces, alloc, runtime, nrender, did, peer, t}

# ops_rdma.py:26-31 -- `BNXTIface.storage` and `BNXTIface.buffer`, and THE

def VA_ALIGN() -> U32: 4096
def STORAGE_ARGS() -> U32: 3

def alloc.va_size(+nbytes: U32) -> U32: H.round_up_u32(nbytes, VA_ALIGN())

def alloc.va(+nbytes: U32, t: Tr) -> Tr:
  Tr.emit(CALL_ALLOC_VADDR(), alloc.va_size(nbytes), t)

def alloc.mem(nbytes: U32, t: Tr) -> Tr: alloc.va(nbytes, t)

def alloc.sysmem_size(+size: U32) -> U32: H.round_up_u32(size, VA_ALIGN())

def alloc.sysmem(+size: U32, t: Tr) -> Tr:
  Tr.emit(CALL_ALLOC_SYSMEM(), alloc.sysmem_size(size), t)

# ops_rdma.py:33-36 -- the DOORBELL, and the one flag that is False here and True

def db.off_down(+db_off: U32) -> U32: U32.and(db_off, U32.not(PAGE_MASK()))

def db.off_up(+db_off: U32) -> U32: U32.and(db_off, PAGE_MASK())

# ops_rdma.py:42-53 -- `BNXTAllocator._map`, and it is the whole buffer-registration

def map.peer_ok(+has_iface: Bool, src_peer: U32, dev_peer: U32) -> Bool:
  Bool.and(has_iface, U32.is_eq(src_peer, dev_peer))

def map.msg() -> String: REFUSE_MAP_MSG()

def map.paddrs(sys: Bool, +raw: List<&2, U32>, +translated: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, sys, raw, translated)

def map.call(+n: U32, t: Tr) -> Tr: Tr.emit(CALL_REGISTER(), n, t)

def map.guard2(ok: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, ok, t, Tr.refuse(REFUSE_MAP(), t))

def map.page_guard(ok: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, ok, t, Tr.refuse(REFUSE_LOG_PAGE(), t))

def MAP_ST_ARGS() -> U32: 2

# ops_rdma.py:76-87 -- `rdma_qp`, and it is FOUR claims.

def ANCHOR_MIN() -> U32: 1

def pmb_len() -> U32: 3

def qp.rules_len() -> U32: qp_len()

def qp.connect(+recv: Bool, t: Tr) -> Tr: Tr.emit(CALL_QP_CONNECT(), Bool.to_u32(recv), t)

def qp.new(t: Tr) -> Tr: Tr.emit(CALL_QP_NEW(), OBJ_NONE(), t)

# ops_rdma.py:98-106 -- `rdma_wire`, `is_rdma` and `queue_of`. The wire is the

def wire.is_call(+is_call: Bool) -> Bool: is_call

def wire.is_store(+is_store: Bool) -> Bool: is_store

def wire.of(+is_call: Bool, +is_store: Bool, n_rdma_args: U32) -> U32:
  Bool.pick(U32, Bool.and(is_call, is_store), n_rdma_args, NO_KEY())

# ops_rdma.py:117-118 -- THE CHUNKING, and it is the only place a size becomes a

def chunk_size(+nbytes: U32, +off: U32) -> U32:
  U32.min(RDMA_CHUNK(), U32.sub(nbytes, off))

def chunk_packets(+nbytes: U32, +off: U32) -> U32:
  H.ceildiv_u32(chunk_size(nbytes, off), MTU())

def chunks.go(n: Nat, +nbytes: U32, +off: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      Bool.pick(List<&2, U32>, U32.is_lt(off, nbytes), chunks.go(m, nbytes, U32.add(off, RDMA_CHUNK()), List.append(&2, U32, acc, [chunk_packets(nbytes, off)])), acc)

def nchunks(+nbytes: U32) -> U32:
  Bool.pick(U32, U32.is_zero(nbytes), 0, U32.add(U32.div(U32.sub(nbytes, 1), RDMA_CHUNK()), 1))

def chunks_of(+nbytes: U32) -> List<&2, U32>:
  chunks.go(U32.to_nat(nchunks(nbytes)), nbytes, 0, Nil{})

def sum_u32(n: Nat, +xs: List<&2, U32>, acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match xs:
        case Nil{}: acc
        case h <> t: sum_u32(m, t, U32.add(acc, h))

# the totals over a LIST OF BUFFER SIZES, i.e. :117-118 with the `for b in bufs`.
def packets.put(+x: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, acc, [x])

def packets.go(n: Nat, +nbs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match nbs:
        case Nil{}: acc
        case b <> r: packets.go(m, r, List.append(&2, U32, acc, chunks_of(b)))

def packets_all(+nbs: List<&2, U32>) -> List<&2, U32>:
  packets.go(List.length(&2, U32, nbs), nbs, Nil{})

def wqes.go(n: Nat, +nbs: List<&2, U32>, acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match nbs:
        case Nil{}: acc
        case b <> r: wqes.go(m, r, U32.add(acc, nchunks(b)))

def psns.go(n: Nat, +chunks: List<&2, U32>, +acc: U32, out: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: List.append(&2, U32, out, [acc])
    case 1n+m:
      match chunks:
        case Nil{}: List.append(&2, U32, out, [acc])
        case c <> r: psns.go(m, r, U32.add(acc, c), List.append(&2, U32, out, [acc]))

def psns_at(+ps: List<&2, U32>, i: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, ps, U32.to_nat(i)), 0)

def db_value.lo(+index: U32, +epoch: U32) -> U32:
  U32.or(U32.and(index, DB_INDEX_MASK()), U32.shln(epoch, 24n))


def db_slot(+n: U32) -> U32: U32.mod(U32.add(n, 1), RING_ENTRIES())

def db_epoch(+n: U32) -> U32: U32.and(U32.div(U32.add(n, 1), RING_ENTRIES()), 1)

def RING_EQ_CQ() -> Bool: U32.is_eq(RING_ENTRIES(), CQ_ENTRIES())

def cq_slot_of(+n: U32) -> U32: U32.mod(n, CQ_ENTRIES())

def cq_epoch_of(+n: U32) -> U32: U32.xor(U32.and(U32.div(n, CQ_ENTRIES()), 1), 1)

# bnxtdev.py:25 reads `cqe[24]`, so the offset is 24 and not 0, and that is the
def cq_wait_addr(+cq_addr: U32, n: U32) -> U32:
  U32.add(U32.add(cq_addr, U32.mul(cq_slot_of(n), 32)), 24)

def CQE_STATUS_AT() -> U32: 24
def CQE_SIZE() -> U32: 32


def msn_base(+ring_addr: U32) -> U32: U32.add(ring_addr, U32.mul(RING_ENTRIES(), WQE_SIZE()))

def msn_addr(+ring_addr: U32, n: U32) -> U32:
  U32.add(msn_base(ring_addr), U32.mul(U32.mod(n, RING_ENTRIES()), 8))

def MSN_FIELD() -> U32: 8
def MSN_SLOT_HI_AT_NAT() -> Nat: 16n
def MSN_PSN_AT_NAT() -> Nat: 24n

def msn.hi(+slot: U32, +next_psn: U32) -> U32:
  U32.or(U32.shln(U32.and(slot, PSN_MASK()), MSN_SLOT_HI_AT_NAT()), U32.shrn(U32.and(next_psn, PSN_MASK()), 8n))

def msn.lo(+next_psn: U32, +p: U32) -> U32:
  U32.or(U32.shln(U32.and(next_psn, PSN_MASK()), MSN_PSN_AT_NAT()), U32.and(p, PSN_MASK()))


def ring_slot(+n: U32) -> U32: U32.mul(U32.mod(n, RING_ENTRIES()), WQE_SIZE())

def ring_addr_of(+ring: U32, n: U32) -> U32: U32.add(ring, ring_slot(n))

def hdr0(+recv: Bool) -> U32:
  Bool.pick(U32, recv, U32.add(U32.shln(WQE_KIND(), 16n), RECV_KIND()),
            U32.or(U32.shln(WQE_KIND(), 16n), U32.shln(SQ_SEND_FLAGS_SIGNAL_COMP(), 8n)))

def hdr2(+recv: Bool, size: U32) -> U32:
  Bool.pick(U32, recv, 0, size)

def hdr.of(+recv: Bool, size: U32) -> List<&2, U32>:
  List.append(&2, U32, [hdr0(recv), 0, hdr2(recv, size)], [0, 0, 0, 0, 0])

def hdr_len() -> U32: HDR_WORDS()

def ins.write(+ring: U32, n: U32, t: Tr) -> Tr:
  Tr.emit(CALL_INS_WRITE(), ring_addr_of(ring, n), t)

# :144-145, and ONLY on a send. `recv` false.
def ins.msn(+ring: U32, n: U32, t: Tr) -> Tr:
  Tr.emit(CALL_INS_WRITE(), msn_addr(ring, n), t)

def ins.ring_db(+db: U32, n: U32, t: Tr) -> Tr: Tr.emit(CALL_INS_WRITE(), db, t)

def ins.cq_db(+db: U32, n: U32, t: Tr) -> Tr: Tr.emit(CALL_INS_WRITE(), db, t)

def ins.wait(+cq: U32, n: U32, t: Tr) -> Tr: Tr.emit(CALL_INS_WAIT(), cq_wait_addr(cq, n), t)

# :155 the receive-only cache invalidate, the LAST instruction of a receive copy.
def ins.barrier(t: Tr) -> Tr: Tr.emit(CALL_INS_BARRIER(), OBJ_NONE(), t)

def ops.msn_write(+recv: Bool, ring: U32, +n: U32, +t: Tr) -> Tr:
  Bool.pick(Tr, recv, t, ins.msn(ring, n, t))

def ops.wqe_at(recv: Bool, +ring: U32, cq: U32, +db: U32, +n: U32, t: Tr) -> Tr:
  ins.cq_db(db, n, ins.wait(cq, n, ins.ring_db(db, n, ops.msn_write(recv, ring, n, ins.write(ring, n, t)))))

def ops.chunk_size(+nbytes: U32, +off: U32) -> U32: chunk_size(nbytes, off)


def RING_CAP() -> U32: U32.min(RING_ENTRIES(), CQ_ENTRIES())

def copies.guard.at(ok: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, ok, t, Tr.refuse(REFUSE_RING_CAP(), t))

def REFUSE_CAP_MSG() -> String: REFUSE_RING_CAP_MSG()

# :164 -- every src starts as a one-element list holding ITSELF.
def submit.src_replaced(+n_srcs: U32, n_queues: U32) -> U32: n_queues
