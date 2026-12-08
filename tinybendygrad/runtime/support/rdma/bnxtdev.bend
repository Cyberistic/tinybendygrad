#   1. THE DOORBELL AND THE RING: upstream's `db_value` (tinygrad/runtime/support/rdma/bnxtdev.py:13-16 symbol=db_value),

import Base

# THE CONSTANTS ARE ONE TABLE. The port's own arithmetic writes the literal at
# its use (a comment on each def names it); the gate asks for a value BY NAME.
type Cs is Data:
  Cs{nm: String, v: U32}

def consts() -> List<&2, Cs>:
  [Cs{"BNXT_DEBUG", 0},
  Cs{"BNXT_ACCESS", 3},
  Cs{"BNXT_INIT_MASK", 13},
  Cs{"BNXT_RTR_MASK", 68490669},
  Cs{"BNXT_RTS_MASK", 712709},
  Cs{"BNXT_CHIMP_COMM", 0},
  Cs{"BNXT_CHIMP_COMM_TRIGGER", 256},
  Cs{"WQE_SIZE", 128},
  Cs{"RING_ENTRIES", 4096},
  Cs{"CQ_ENTRIES", 4096},
  Cs{"MTU", 4096},
  Cs{"DBC_DBC_XID_MASK", 1048575},
  Cs{"DBC_DBC_PATH_ROCE", 0},
  Cs{"BNXT_QPLIB_DBR_VALID", 67108864},
  Cs{"DBC_DBC_INDEX_MASK", 16777215},
  Cs{"BNXT_QPLIB_DBR_EPOCH_SHIFT", 24},
  Cs{"SQ_SEND_FLAGS_SIGNAL_COMP", 1},
  Cs{"SQ_MSN_SEARCH_START_IDX_SFT", 48},
  Cs{"SQ_MSN_SEARCH_NEXT_PSN_SFT", 24},
  Cs{"CQ_BASE_TOGGLE", 1},
  Cs{"PTU_PTE_VALID", 1},
  Cs{"PTU_PTE_LAST", 2},
  Cs{"PTU_PTE_NEXT_TO_LAST", 4},
  Cs{"DBC_DBC_TYPE_SQ", 0},
  Cs{"DBC_DBC_TYPE_NQ_ARM", 2952790016},
  Cs{"DBC_DBC_TYPE_RQ", 268435456},
  Cs{"DBC_DBC_TYPE_CQ", 1073741824},
  Cs{"CMDQ_INIT_CMDQ_SIZE_SFT", 2},
  Cs{"RCFW_COMM_BASE_OFFSET", 1536},
  Cs{"RCFW_PF_VF_COMM_PROD_OFFSET", 12},
  Cs{"RCFW_COMM_TRIG_OFFSET", 256},
  Cs{"RCFW_CMDQ_TRIG_VAL", 1},
  Cs{"FIRMWARE_FIRST_FLAG", 31},
  Cs{"BNXT_HWRM_NO_CMPL_RING", 4294967295},
  Cs{"BNXT_HWRM_TARGET", 65535},
  Cs{"HWRM_MAX_REQ_LEN", 128},
  Cs{"SIZEOF_RESP_HDR", 8},
  Cs{"CREQ_BASE_V", 1},
  Cs{"CREQ_BASE_TYPE_QP_EVENT", 56},
  Cs{"CREQ_QP_EVENT_EVENT_QP_ERROR_NOTIFICATION", 192},
  Cs{"SIZEOF_CQ_BASE", 32},
  Cs{"RING_ALLOC_REQ_RING_TYPE_NQ", 5},
  Cs{"RING_ALLOC_REQ_RING_TYPE_L2_CMPL", 0},
  Cs{"RING_ALLOC_REQ_RING_TYPE_RX", 2},
  Cs{"RING_ALLOC_REQ_ENABLES_NQ_RING_ID_VALID", 128},
  Cs{"RING_ALLOC_REQ_ENABLES_RX_BUF_SIZE_VALID", 256},
  Cs{"RING_ALLOC_REQ_INT_MODE_MSIX", 2},
  Cs{"VNIC_CFG_REQ_ENABLES_MRU", 16},
  Cs{"VNIC_CFG_REQ_ENABLES_DEFAULT_RX_RING_ID", 32},
  Cs{"VNIC_CFG_REQ_ENABLES_DEFAULT_CMPL_RING_ID", 64},
  Cs{"CFA_L2_FILTER_ALLOC_REQ_FLAGS_PATH_RX", 1},
  Cs{"CFA_L2_FILTER_ALLOC_REQ_ENABLES_L2_ADDR", 1},
  Cs{"CFA_L2_FILTER_ALLOC_REQ_ENABLES_L2_ADDR_MASK", 2},
  Cs{"CFA_L2_FILTER_ALLOC_REQ_ENABLES_DST_ID", 32768},
  Cs{"FUNC_BACKING_STORE_CFG_V2_REQ_FLAGS_BS_CFG_ALL_DONE", 2},
  Cs{"CMDQ_REGISTER_MR_LVL_SFT", 0},
  Cs{"CMDQ_REGISTER_MR_LOG2_PG_SIZE_SFT", 2},
  Cs{"CMDQ_REGISTER_MR_ACCESS_LOCAL_WRITE", 1},
  Cs{"CMDQ_REGISTER_MR_ACCESS_REMOTE_WRITE", 4},
  Cs{"CMDQ_REGISTER_MR_FLAGS_ALLOC_MR", 1},
  Cs{"CMDQ_INITIALIZE_FW_FLAGS_HW_REQUESTER_RETX_SUPPORTED", 2},
  Cs{"CMDQ_CREATE_QP_TYPE_RC", 2},
  Cs{"CMDQ_MODIFY_QP_QP_TYPE_RC", 2},
  Cs{"CMDQ_MODIFY_QP_NETWORK_TYPE_ROCEV2_IPV4", 128},
  Cs{"CMDQ_MODIFY_QP_PATH_MTU_MTU_4096", 64},
  Cs{"SIZEOF_CMDQ_ADD_GID", 48},
  Cs{"SIZEOF_CMDQ_INITIALIZE_FW", 112},
  Cs{"SIZEOF_CMDQ_CREATE_CQ", 64},
  Cs{"SIZEOF_CMDQ_CREATE_QP", 104},
  Cs{"SIZEOF_CMDQ_MODIFY_QP", 144},
  Cs{"SIZEOF_CMDQ_REGISTER_MR", 56},
  Cs{"SIZEOF_CMDQ_DEREGISTER_MR", 24},
  Cs{"SIZEOF_CMDQ_INIT", 16},
  Cs{"PAGE", 4096},
  Cs{"QUEUE_PAGE", 4096},
  Cs{"MSN_MASK", 16777215},
  Cs{"AUX_ENTRY", 8},
  Cs{"SLOT16", 16},
  Cs{"SLOT64", 64},
  Cs{"CMDQ_LVL", 256},
  Cs{"CREQ_LEN", 256},
  Cs{"NQ_LEN", 16},
  Cs{"CREQ_TOGGLE_AT", 8},
  Cs{"CREQ_CONSUME", 256},
  Cs{"CQE_STATUS_AT", 25},
  Cs{"RESP_BYTES", 4096},
  Cs{"DEV_PCI_COMMAND", 4},
  Cs{"DEV_FID", 65535},
  Cs{"CQ_STRIDE", 32},
  Cs{"WQE_KIND", 3},
  Cs{"RECV_KIND", 128},
  Cs{"HDR_WORDS", 8},
  Cs{"WQE_BYTES", 48},
  Cs{"WQE_TOTAL_WORDS", 12},
  Cs{"MSN_SLOT_HI_AT", 16},
  Cs{"MSN_NEXT_AT", 24},
  Cs{"CQE_TOGGLE_AT", 24},
  Cs{"PBL_PAGES_PER_TABLE", 512},
  Cs{"PBL_MAX_PAGES", 512},
  Cs{"PBL_TOP_BYTES", 4096},
  Cs{"PBL_REFUSED", 3}]

def const.go(+xs: List<&2, Cs>, +nm: String) -> Maybe<&2, U32>:
  match xs:
    case Nil{}: None{}
    case c <> t:
      match c:
        case Cs{cn, cv}:
          Bool.pick(Maybe<&2, U32>, String.eq(cn, nm), Some{cv}, const.go(t, nm))

def const(nm: String) -> U32:
  Maybe.default(&2, U32, const.go(consts(), nm), 0)


# THE LAYOUTS: the six command structs and the two WQE packs, as `names`, byte
# `at` and word-width `w` lists over the same index.
type Lay is Data:
  Lay{names: List<&2, String>, at: List<&2, U32>, w: List<&2, U32>}

def layouts() -> List<&2, Lay>:
  [Lay{["reserved64_1", "reserved64_2", "reserved64_3", "cqe_type_toggle", "status", "reserved16", "opaque"],
        [0, 8, 16, 24, 25, 26, 28], [8, 8, 8, 1, 1, 2, 4]},
   Lay{["error_code", "req_type", "seq_id", "resp_len"], [0, 2, 4, 6], [2, 2, 2, 2]},
   Lay{["cmdq_pbl", "cmdq_size_cmdq_lvl", "creq_ring_id", "prod_idx"], [0, 8, 10, 12], [8, 2, 2, 4]},
   Lay{["opcode", "cmd_size", "flags", "cookie", "resp_size", "reserved8", "resp_addr"], [0, 1, 2, 4, 6, 7, 8], [1, 1, 2, 2, 1, 1, 8]},
   Lay{["type", "flags", "kind", "pad5", "size", "pad20", "va", "key", "size"], [0, 1, 2, 3, 8, 12, 32, 40, 44], [1, 1, 1, 5, 4, 20, 8, 4, 4]},
   Lay{["type", "flags", "kind", "pad29", "va", "key", "size"], [0, 1, 2, 3, 32, 40, 44], [1, 1, 1, 29, 8, 4, 4]}]

def layouts.get(i: Nat) -> Lay:
  Maybe.default(&2, Lay, List.get(&2, Lay, layouts(), i), Lay{[], [], []})

def layout.names(l: Lay) -> List<&2, String>:
  match l:
    case Lay{+names, at, w}: names

def layout.at(l: Lay) -> List<&2, U32>:
  match l:
    case Lay{names, +at, w}: at

def layout.w(l: Lay) -> List<&2, U32>:
  match l:
    case Lay{names, at, +w}: w


# db_value (:13-15): xid, path and the valid bit.
def db.hi(+xid: U32, typ: U32) -> U32:
  U32.or(U32.or(U32.and(xid, 1048575), typ), 67108864)

def db.lo(+index: U32, +epoch: U32) -> U32:
  U32.or(U32.and(index, 16777215), U32.shln(epoch, 24n))


# send_wqe / recv_wqe: word 0 from the three bytes the pack spells.
def wqe.hdr0(+recv: Bool) -> U32:
  Bool.pick(U32, recv,
    U32.add(U32.shln(3, 16n), 128),
    U32.or(U32.shln(3, 16n), U32.shln(1, 8n)))

def wqe.hdr2(+recv: Bool, size: U32) -> U32: Bool.pick(U32, recv, 0, size)

def wqe.words(+recv: Bool, +size: U32, va_lo: U32, va_hi: U32, key: U32) -> List<&2, U32>:
  [wqe.hdr0(recv), 0, wqe.hdr2(recv, size), 0, 0, 0, 0, 0, va_lo, va_hi, key, size]


def ceildiv(+a: U32, +b: U32) -> U32: U32.div(U32.add(U32.add(a, U32.sub(b, 1)), 0), b)

# THE MSN ENTRY, at 4096-byte packets and a 24-bit sequence space.
def msn.pkts(size: U32) -> U32:
  U32.max(1, ceildiv(size, 4096))

def msn.mask(psn: U32) -> U32: U32.and(psn, 16777215)

def msn.next_of(+psn: U32, size: U32) -> U32:
  U32.and(U32.add(psn, msn.pkts(size)), 16777215)

def msn.slot_of(wqe_idx: U32) -> U32: U32.mod(wqe_idx, 4096)

def msn.hi(slot: U32, nxt: U32) -> U32:
  U32.or(U32.shln(slot, 16n), U32.shrn(nxt, 8n))

def msn.lo(nxt: U32, psn: U32) -> U32:
  U32.or(U32.shln(nxt, 24n), psn)


# THE CQE TOGGLE: one bit, flipped once per ring lap.
def cqe.ready(toggle: U32, cons: U32) -> Bool:
  Bool.not(U32.is_eq(U32.and(toggle, 1), U32.and(U32.div(cons, 4096), 1)))

def cqe.epoch(cons: U32) -> U32: U32.and(U32.div(cons, 4096), 1)


# build_pbl (:29-30): 512 pages per table, 0x1000 bytes each.
def pbl.table_bytes(n: U32) -> U32: U32.mul(ceildiv(n, 512), 4096)
def pbl.table_pages(n: U32) -> U32: ceildiv(n, 512)

def pbl.level_of(+n: U32) -> U32:
  Bool.pick(U32, U32.is_eq(n, 1), 0,
    Bool.pick(U32, U32.is_eq(pbl.table_pages(n), 1), 1,
      Bool.pick(U32, U32.is_le(pbl.table_pages(n), 512), 2, 3)))

def pbl.entry_hi(paddr_hi: U32) -> U32: paddr_hi

def pbl.encode(+paddr_lo: U32, queue: Bool, +last: Bool) -> U32:
  Bool.pick(U32, Bool.not(Bool.and(queue, last)), U32.or(paddr_lo, 1),
    Bool.pick(U32, last, U32.or(paddr_lo, U32.or(1, 2)),
      U32.or(paddr_lo, U32.or(1, 4))))

def pbl.valid_of(entry: U32) -> Bool: U32.is_ne(U32.and(entry, 1), 0)
def pbl.has_last(entry: U32) -> Bool: U32.is_ne(U32.and(entry, 2), 0)
def pbl.has_ntl(entry: U32) -> Bool: U32.is_ne(U32.and(entry, 4), 0)
def pbl.addr_of(entry: U32) -> U32: U32.and(entry, U32.not(U32.or(2, 4)))
def pbl.flags_exclusive(+entry: U32) -> Bool: Bool.not(Bool.xor(pbl.has_last(entry), pbl.has_ntl(entry)))

def pbl.is_last(i: U32, n: U32) -> Bool: U32.is_eq(i, U32.sub(n, 1))
def pbl.is_ntl(i: U32, n: U32) -> Bool: U32.is_eq(i, U32.sub(n, 2))

def pbl.entry_lo_at(+paddr_lo: U32, queue: Bool, +i: U32, +n: U32) -> U32:
  Bool.pick(U32, Bool.not(queue), U32.or(paddr_lo, 1),
    Bool.pick(U32, pbl.is_last(i, n), U32.or(paddr_lo, U32.or(1, 2)),
      Bool.pick(U32, pbl.is_ntl(i, n),
        U32.or(paddr_lo, U32.or(1, 4)),
        U32.or(paddr_lo, 1))))

def pbl.refuses(n: U32) -> Bool: U32.is_gt(pbl.table_pages(n), 512)


# THE RING GEOMETRY: a 0x1000 page and an 8-byte aux slot.
def q.slots(size: U32, +stride: U32) -> U32: U32.div(size, stride)

def q.read_off(i: U32, size: U32, +stride: U32) -> U32:
  U32.mul(U32.mod(i, q.slots(size, stride)), stride)

def q.read_len(size: U32, stride: U32) -> U32: stride

def q.write_off(+i: U32, +size: U32, +stride: U32, aux: Bool) -> U32:
  Bool.pick(U32, aux,
    U32.add(size, U32.mul(U32.mod(i, q.slots(size, stride)), 8)),
    q.read_off(i, size, stride))

def q.write_len(+size: U32, +stride: U32, aux: Bool, nbytes: U32) -> U32: nbytes

def q.entries_of(stride: U32, +entries: U32) -> U32:
  Bool.pick(U32, U32.is_zero(entries), U32.div(4096, stride), entries)

def q.size_of(+stride: U32, entries: U32) -> U32: U32.mul(q.entries_of(stride, entries), stride)

def q.alloc_of(+stride: U32, aux: Bool, +entries: U32) -> U32:
  U32.add(q.size_of(stride, entries),
          U32.mul(Bool.to_u32(aux), U32.mul(q.entries_of(stride, entries), 8)))

def q.pbl_pages_of(alloc_bytes: U32) -> U32: ceildiv(alloc_bytes, 4096)


def cqe_toggle_field(nm: String) -> Bool: String.eq(nm, "cqe_type_toggle")
def cqe_status_field(nm: String) -> Bool: String.eq(nm, "status")
