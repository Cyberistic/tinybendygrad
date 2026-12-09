#      `rdma_copies` (tinygrad/runtime/ops_rdma.py:107 symbol=rdma_copies) puts BOTH in every work queue element. So there is a

import Base
import ../helpers.bend as H
import ../device.bend as D
import ../LAWS/spec.bend as S
import ./support/trace.bend as T

# `tinygrad/runtime/support/rdma/bnxtdev.py:12` and the enums out of

def RING_ENTRIES() -> U32: 4096
def CQ_ENTRIES() -> U32: 4096
# `db_value` (bnxtdev.py:164). Two constants, one width, and confusing them is
# ops_rdma.py:18 -- `BNXT_IDS = (0x14e4, ((0xffff, (0x1760,)),), 0x02)`.
# `send_wqe`/`recv_wqe` (bnxtdev.py:18-19), `struct.pack("<BBB5xI20xQII", 0,
# ops_rdma.py:48 -- `(12, 13, 16, 18, 20, 21, 22, 30)`, the page sizes the NIC
# the `None` answers.
# ops_rdma.py:48 `if not align & ((1 << l) - 1)`, and ops_rdma.py:145's three
# `AddrSpace` (support/memory.py) is `[PHYS, SYS, PEER]`, so SYS is index 1.
# ops_rdma.py:35 `& ~0xfff` and :129 `& 0xfff`. The same mask used twice, in
def CALL_OPEN() -> U32: 0
def CALL_REGISTER() -> U32: 6
def CALL_INS_WRITE() -> U32: 12
def CALL_REFUSE() -> U32: 15

type PEnt is Data:
  PEnt{va: U32, key: U32}

type Pdt is Data:
  Pdt{es: List<&2, PEnt>}

# ops_rdma.py:20-36 `BNXTIface`, only what the file itself writes: the device it
type Iface is Data:
  Iface{dev: String, ix: U32, bar: U32, base_class: U32, db_off: U32, snooped: Bool, t: T.Tr}

# ops_rdma.py:66-71 `RDMADevice`: the device string, the ONE iface, the
type Rdma is Data:
  Rdma{dev: String, ifaces: U32, alloc: U32, runtime: U32, nrender: U32, did: U32, peer: String, t: T.Tr}

type Wqe is Data:
  Wqe{n: U32, p: U32, off: U32, size: U32}

def Tr.of() -> T.Tr: T.Tr{Nil{}, 0, False{}, 0, 0}

def Tr.reset(+t: T.Tr) -> T.Tr:
  match t:
    case T.Tr{calls, next, refused, nth, at}: T.Tr{Nil{}, 0, refused, 0, 0}

def Tr.refuse(which: U32, t: T.Tr) -> T.Tr:
  match t:
    case T.Tr{+calls, +next, refused, nth, at}:
      T.Tr{Bool.pick(List<&2, T.Call>, refused, calls,
                     List.append(&2, T.Call, calls, [T.Call{CALL_REFUSE(), which}])),
           next, True{}, nth, at}

# the four refusals, in the order the Python can reach them.
def REFUSE_MAP() -> U32: 0
def u32_list_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, a)),
                     U32.from_nat(List.length(&2, U32, b))), H.u32_list_eq(a, b))

def ush(xs: List<&2, U32>, +sep: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ush(t, sep, U32.show(x) <> acc)


def Pdt.of() -> Pdt: Pdt{Nil{}}

def Pdt.put(+t: Pdt, e: PEnt) -> Pdt:
  match t:
    case Pdt{es}: Pdt{List.append(&2, PEnt, es, [e])}

def Pdt.put2(+va: U32, +key: U32, t: Pdt) -> Pdt: Pdt.put(t, PEnt{va, key})

def Pdt.es(+t: Pdt) -> List<&2, PEnt>:
  match t:
    case Pdt{es}: es



def Pdt.len(+t: Pdt) -> U32: U32.from_nat(List.length(&2, PEnt, Pdt.es(t)))



# the reverse direction, which is the same scan with the other field.




# ops_rdma.py:47-48 -- THE PAGE-SIZE DERIVATION, and it is the pure heart of


# the eight candidates, ascending.

# `not align & ((1 << l) - 1)` -- one candidate.




# ops_rdma.py:49 -- `[p + off for p, size in paddrs for off in range(0, size, 1 <<
def npages.go(n: Nat, ss: List<&2, U32>, +lp: U32, acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match ss:
        case Nil{}: acc
        case s <> r: npages.go(m, r, lp, U32.add(acc, Bool.pick(U32, U32.is_zero(lp), 0, U32.div(s, U32.shln(1, U32.to_nat(lp))))))

def npages(+ss: List<&2, U32>, +lp: U32) -> U32:
  npages.go(List.length(&2, U32, ss), ss, lp, 0)

# ops_rdma.py:89-96 -- the six placeholder constructors. Their SIZES are the

def ring_elems.at(recv: Bool) -> U32:
  Bool.pick(U32, recv, 128, U32.add(128, 8))

# ops_rdma.py:82-83 -- the EIGHT names `rdma_qp` builds buffers for, IN ORDER. Four


# ops_rdma.py:83 -- the three counters are `Buffer(dev, 1, uint64, initial_value=
# `to_name` (tinygrad/helpers.py:24) -- `"_".join(parts).replace(":", "_").lower()`.

def COLON_C() -> Char: Char.from_u32(58)
def UNDER_C() -> Char: Char.from_u32(95)




# ops_rdma.py:20-24 -- `BNXTIface`, the ONE interface `RDMADevice.ifaces` names.

def Iface.of(dev: String, +index: U32, db_off: U32) -> Iface:
  Iface{dev, index, 2, 2, db_off, True{}, T.Tr.emit(CALL_OPEN(), 5348, Tr.of())}

def Iface.tr(i: Iface) -> T.Tr:
  match i:
    case Iface{dev, ix, bar, base_class, db_off, snooped, t}: t

def Iface.bar(i: Iface) -> U32:
  match i:
    case Iface{dev, ix, bar, base_class, db_off, snooped, t}: bar

def Iface.at(i: Iface, t: T.Tr) -> Iface:
  match i:
    case Iface{dev, ix, bar, base_class, db_off, snooped, _}:
      Iface{dev, ix, bar, base_class, db_off, snooped, t}

# ops_rdma.py:66-71 -- `RDMADevice`, and the ORDER of its two statements.

def RENDERERS_EFFECTIVE() -> U32: 1
def RUNTIME_NONE() -> U32: 0

# NOT THE ANSWER. `PCIIfaceBase.peer_group` (support/system.py:297) is
def Rdma.of(+dev: String, +ix: U32) -> Rdma:
  Rdma{dev, 1, 1, RUNTIME_NONE(), RENDERERS_EFFECTIVE(), ix, "PCIDevice", Tr.of()}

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

# ops_rdma.py:26-31 -- `BNXTIface.storage` and `BNXTIface.buffer`, and THE

def alloc.va_size(+nbytes: U32) -> U32: H.round_up_u32(nbytes, 4096)

def alloc.mem(nbytes: U32, t: T.Tr) -> T.Tr: T.Tr.emit(5, alloc.va_size(nbytes), t)

def alloc.sysmem_size(+size: U32) -> U32: H.round_up_u32(size, 4096)

def alloc.sysmem(+size: U32, t: T.Tr) -> T.Tr:
  T.Tr.emit(4, alloc.sysmem_size(size), t)

# ops_rdma.py:33-36 -- the DOORBELL, and the one flag that is False here and True

def db.off_down(+db_off: U32) -> U32: U32.and(db_off, U32.not(4095))

def db.off_up(+db_off: U32) -> U32: U32.and(db_off, 4095)

# ops_rdma.py:42-53 -- `BNXTAllocator._map`, and it is the whole buffer-registration

def map.peer_ok(+has_iface: Bool, src_peer: U32, dev_peer: U32) -> Bool:
  Bool.and(has_iface, U32.is_eq(src_peer, dev_peer))

def map.paddrs(sys: Bool, +raw: List<&2, U32>, +translated: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, sys, raw, translated)

def map.call(+n: U32, t: T.Tr) -> T.Tr: T.Tr.emit(CALL_REGISTER(), n, t)

def map.guard2(ok: Bool, +t: T.Tr) -> T.Tr:
  Bool.pick(T.Tr, ok, t, Tr.refuse(REFUSE_MAP(), t))

def map.page_guard(ok: Bool, +t: T.Tr) -> T.Tr:
  Bool.pick(T.Tr, ok, t, Tr.refuse(1, t))

# ops_rdma.py:76-87 -- `rdma_qp`, and it is FOUR claims.

# ops_rdma.py:98-106 -- `rdma_wire`, `is_rdma` and `queue_of`. The wire is the

def wire.of(+is_call: Bool, +is_store: Bool, n_rdma_args: U32) -> U32:
  Bool.pick(U32, Bool.and(is_call, is_store), n_rdma_args, 0)

# ops_rdma.py:117-118 -- THE CHUNKING, and it is the only place a size becomes a

def chunks.go(n: Nat, +nbytes: U32, +off: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      Bool.pick(List<&2, U32>, U32.is_lt(off, nbytes), chunks.go(m, nbytes, U32.add(off, 1073741824), List.append(&2, U32, acc, [H.ceildiv_u32(U32.min(1073741824, U32.sub(nbytes, off)), 4096)])), acc)

def nchunks(+nbytes: U32) -> U32:
  Bool.pick(U32, U32.is_zero(nbytes), 0, U32.add(U32.div(U32.sub(nbytes, 1), 1073741824), 1))

def chunks_of(+nbytes: U32) -> List<&2, U32>:
  chunks.go(U32.to_nat(nchunks(nbytes)), nbytes, 0, Nil{})


# the totals over a LIST OF BUFFER SIZES, i.e. :117-118 with the `for b in bufs`.





def db_value.lo(+index: U32, +epoch: U32) -> U32:
  U32.or(U32.and(index, 16777215), U32.shln(epoch, 24n))




def cq_slot_of(+n: U32) -> U32: U32.mod(n, CQ_ENTRIES())


# bnxtdev.py:25 reads `cqe[24]`, so the offset is 24 and not 0, and that is the
def cq_wait_addr(+cq_addr: U32, n: U32) -> U32:
  U32.add(U32.add(cq_addr, U32.mul(cq_slot_of(n), 32)), 24)

def msn_base(+ring_addr: U32) -> U32: U32.add(ring_addr, U32.mul(RING_ENTRIES(), 128))

def msn_addr(+ring_addr: U32, n: U32) -> U32:
  U32.add(msn_base(ring_addr), U32.mul(U32.mod(n, RING_ENTRIES()), 8))

def msn.hi(+slot: U32, +next_psn: U32) -> U32:
  U32.or(U32.shln(U32.and(slot, 16777215), 16n), U32.shrn(U32.and(next_psn, 16777215), 8n))

def msn.lo(+next_psn: U32, +p: U32) -> U32:
  U32.or(U32.shln(U32.and(next_psn, 16777215), 24n), U32.and(p, 16777215))

def hdr0(+recv: Bool) -> U32:
  Bool.pick(U32, recv, U32.add(U32.shln(3, 16n), 128),
            U32.or(U32.shln(3, 16n), U32.shln(1, 8n)))

def hdr2(+recv: Bool, size: U32) -> U32:
  Bool.pick(U32, recv, 0, size)

def hdr.of(+recv: Bool, size: U32) -> List<&2, U32>:
  List.append(&2, U32, [hdr0(recv), 0, hdr2(recv, size)], [0, 0, 0, 0, 0])

# :144-145, and ONLY on a send. `recv` false.
# :155 the receive-only cache invalidate, the LAST instruction of a receive copy.
def ins.barrier(t: T.Tr) -> T.Tr: T.Tr.emit(14, 0, t)

def ops.msn_write(+recv: Bool, ring: U32, +n: U32, +t: T.Tr) -> T.Tr:
  Bool.pick(T.Tr, recv, t, T.Tr.emit(CALL_INS_WRITE(), msn_addr(ring, n), t))

def ops.wqe_at(recv: Bool, +ring: U32, cq: U32, +db: U32, +n: U32, t: T.Tr) -> T.Tr:
  T.Tr.emit(CALL_INS_WRITE(), (db), (T.Tr.emit(13, cq_wait_addr((cq), (n)), (T.Tr.emit(CALL_INS_WRITE(), (db), (ops.msn_write(recv, ring, n, T.Tr.emit(CALL_INS_WRITE(), U32.add((ring), U32.mul(U32.mod(((n)), RING_ENTRIES()), 128)), t))))))))


def copies.guard.at(ok: Bool, +t: T.Tr) -> T.Tr:
  Bool.pick(T.Tr, ok, t, Tr.refuse(2, t))

# :164 -- every src starts as a one-element list holding ITSELF.
def submit.src_replaced(+n_srcs: U32, n_queues: U32) -> U32: n_queues

