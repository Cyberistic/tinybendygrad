#   1. THE DOORBELL AND THE RING: upstream's `db_value` (tinygrad/runtime/support/rdma/bnxtdev.py:13-16 symbol=db_value),

import Base

# bnxtdev.py:8-12 -- the module's own five lines.

def BNXT_DEBUG() -> U32: 0
def BNXT_ACCESS() -> U32: 3
def BNXT_INIT_MASK() -> U32: 13
def BNXT_RTR_MASK() -> U32: 68490669
def BNXT_RTS_MASK() -> U32: 712709
def BNXT_CHIMP_COMM() -> U32: 0
def BNXT_CHIMP_COMM_TRIGGER() -> U32: 256
def WQE_SIZE() -> U32: 128
def RING_ENTRIES() -> U32: 4096
def CQ_ENTRIES() -> U32: 4096
def MTU() -> U32: 4096

# db_value (:13-15).
def DBC_DBC_XID_MASK() -> U32: 1048575
def DBC_DBC_PATH_ROCE() -> U32: 0
def BNXT_QPLIB_DBR_VALID() -> U32: 67108864
def DBC_DBC_INDEX_MASK() -> U32: 16777215
def BNXT_QPLIB_DBR_EPOCH_SHIFT() -> U32: 24

# send_wqe / recv_wqe / msn_entry / cqe_ready (:18-25).
def SQ_SEND_FLAGS_SIGNAL_COMP() -> U32: 1
def SQ_MSN_SEARCH_START_IDX_SFT() -> U32: 48
def SQ_MSN_SEARCH_NEXT_PSN_SFT() -> U32: 24
def CQ_BASE_TOGGLE() -> U32: 1

# build_pbl (:29-30).
def PTU_PTE_VALID() -> U32: 1
def PTU_PTE_LAST() -> U32: 2
def PTU_PTE_NEXT_TO_LAST() -> U32: 4

def DBC_DBC_TYPE_SQ() -> U32: 0
def DBC_DBC_TYPE_NQ_ARM() -> U32: 2952790016
def DBC_DBC_TYPE_RQ() -> U32: 268435456
def DBC_DBC_TYPE_CQ() -> U32: 1073741824
def CMDQ_INIT_CMDQ_SIZE_SFT() -> U32: 2
def RCFW_COMM_BASE_OFFSET() -> U32: 1536
def RCFW_PF_VF_COMM_PROD_OFFSET() -> U32: 12
def RCFW_COMM_TRIG_OFFSET() -> U32: 256
def RCFW_CMDQ_TRIG_VAL() -> U32: 1
def FIRMWARE_FIRST_FLAG() -> U32: 31

# hwrm (:79-87).
def BNXT_HWRM_NO_CMPL_RING() -> U32: 4294967295
def BNXT_HWRM_TARGET() -> U32: 65535
def HWRM_MAX_REQ_LEN() -> U32: 128
def SIZEOF_RESP_HDR() -> U32: 8

def CREQ_BASE_V() -> U32: 1
def CREQ_BASE_TYPE_QP_EVENT() -> U32: 56
def CREQ_QP_EVENT_EVENT_QP_ERROR_NOTIFICATION() -> U32: 192
def SIZEOF_CQ_BASE() -> U32: 32

# ring_alloc / vnic / cfa_l2 (:112-180).
def RING_ALLOC_REQ_RING_TYPE_NQ() -> U32: 5
def RING_ALLOC_REQ_RING_TYPE_L2_CMPL() -> U32: 0
def RING_ALLOC_REQ_RING_TYPE_RX() -> U32: 2
def RING_ALLOC_REQ_ENABLES_NQ_RING_ID_VALID() -> U32: 128
def RING_ALLOC_REQ_ENABLES_RX_BUF_SIZE_VALID() -> U32: 256
def RING_ALLOC_REQ_INT_MODE_MSIX() -> U32: 2
def VNIC_CFG_REQ_ENABLES_MRU() -> U32: 16
def VNIC_CFG_REQ_ENABLES_DEFAULT_RX_RING_ID() -> U32: 32
def VNIC_CFG_REQ_ENABLES_DEFAULT_CMPL_RING_ID() -> U32: 64
def CFA_L2_FILTER_ALLOC_REQ_FLAGS_PATH_RX() -> U32: 1
def CFA_L2_FILTER_ALLOC_REQ_ENABLES_L2_ADDR() -> U32: 1
def CFA_L2_FILTER_ALLOC_REQ_ENABLES_L2_ADDR_MASK() -> U32: 2
def CFA_L2_FILTER_ALLOC_REQ_ENABLES_DST_ID() -> U32: 32768
def FUNC_BACKING_STORE_CFG_V2_REQ_FLAGS_BS_CFG_ALL_DONE() -> U32: 2

# setup_backing_store (:107) and register_mem (:185-187).
def CMDQ_REGISTER_MR_LVL_SFT() -> U32: 0
def CMDQ_REGISTER_MR_LOG2_PG_SIZE_SFT() -> U32: 2
def CMDQ_REGISTER_MR_ACCESS_LOCAL_WRITE() -> U32: 1
def CMDQ_REGISTER_MR_ACCESS_REMOTE_WRITE() -> U32: 4
def CMDQ_REGISTER_MR_FLAGS_ALLOC_MR() -> U32: 1
def CMDQ_INITIALIZE_FW_FLAGS_HW_REQUESTER_RETX_SUPPORTED() -> U32: 2

# BNXTQP (:198-212).
def CMDQ_CREATE_QP_TYPE_RC() -> U32: 2
def CMDQ_MODIFY_QP_QP_TYPE_RC() -> U32: 2
def CMDQ_MODIFY_QP_NETWORK_TYPE_ROCEV2_IPV4() -> U32: 128
def CMDQ_MODIFY_QP_PATH_MTU_MTU_4096() -> U32: 64

# ctypes.sizeof of the command structs (:72,:116,:122,:133,:185,:189,:195,:198,:204).
def SIZEOF_CMDQ_ADD_GID() -> U32: 48
def SIZEOF_CMDQ_INITIALIZE_FW() -> U32: 112
def SIZEOF_CMDQ_CREATE_CQ() -> U32: 64
def SIZEOF_CMDQ_CREATE_QP() -> U32: 104
def SIZEOF_CMDQ_MODIFY_QP() -> U32: 144
def SIZEOF_CMDQ_REGISTER_MR() -> U32: 56
def SIZEOF_CMDQ_DEREGISTER_MR() -> U32: 24
def SIZEOF_CMDQ_INIT() -> U32: 16

def PAGE() -> U32: 4096
def QUEUE_PAGE() -> U32: 4096
def MSN_MASK() -> U32: 16777215
def AUX_ENTRY() -> U32: 8
def SLOT16() -> U32: 16
def SLOT64() -> U32: 64
def CMDQ_LVL() -> U32: 256
def CREQ_LEN() -> U32: 256
def NQ_LEN() -> U32: 16
def CREQ_TOGGLE_AT() -> U32: 8
def CREQ_CONSUME() -> U32: 256
def CQE_STATUS_AT() -> U32: 25
def RESP_BYTES() -> U32: 4096
def DEV_PCI_COMMAND() -> U32: 4
def DEV_FID() -> U32: 65535


def struct_cq_base_names() -> List<&2, String>:
  ["reserved64_1", "reserved64_2", "reserved64_3", "cqe_type_toggle", "status", "reserved16", "opaque"]

def struct_cq_base_at() -> List<&2, U32>: [0, 8, 16, 24, 25, 26, 28]
def struct_cq_base_w() -> List<&2, U32>: [8, 8, 8, 1, 1, 2, 4]

def struct_hwrm_resp_hdr_names() -> List<&2, String>: ["error_code", "req_type", "seq_id", "resp_len"]
def struct_hwrm_resp_hdr_at() -> List<&2, U32>: [0, 2, 4, 6]
def struct_hwrm_resp_hdr_w() -> List<&2, U32>: [2, 2, 2, 2]

def struct_cmdq_init_names() -> List<&2, String>:
  ["cmdq_pbl", "cmdq_size_cmdq_lvl", "creq_ring_id", "prod_idx"]
def struct_cmdq_init_at() -> List<&2, U32>: [0, 8, 10, 12]
def struct_cmdq_init_w() -> List<&2, U32>: [8, 2, 2, 4]

def struct_cmdq_base_names() -> List<&2, String>:
  ["opcode", "cmd_size", "flags", "cookie", "resp_size", "reserved8", "resp_addr"]
def struct_cmdq_base_at() -> List<&2, U32>: [0, 1, 2, 4, 6, 7, 8]
def struct_cmdq_base_w() -> List<&2, U32>: [1, 1, 2, 2, 1, 1, 8]

# the two names, addressed through the list so a wrong INDEX is a wrong NAME.
def cqe_toggle_field(nm: String) -> Bool: String.eq(nm, "cqe_type_toggle")
def cqe_status_field(nm: String) -> Bool: String.eq(nm, "status")

def CQ_STRIDE() -> U32: SIZEOF_CQ_BASE()


def db.hi(+xid: U32, typ: U32) -> U32:
  U32.or(U32.or(U32.and(xid, DBC_DBC_XID_MASK()), U32.or(DBC_DBC_PATH_ROCE(), typ)),
         BNXT_QPLIB_DBR_VALID())

def db.lo(+index: U32, +epoch: U32) -> U32:
  U32.or(U32.and(index, DBC_DBC_INDEX_MASK()),
         U32.shln(epoch, U32.to_nat(BNXT_QPLIB_DBR_EPOCH_SHIFT())))


def WQE_KIND() -> U32: 3
def RECV_KIND() -> U32: 128
def HDR_WORDS() -> U32: 8
def WQE_BYTES() -> U32: 48
def WQE_TOTAL_WORDS() -> U32: 12

def send_pack_names() -> List<&2, String>:
  ["type", "flags", "kind", "pad5", "size", "pad20", "va", "key", "size"]
def send_pack_at() -> List<&2, U32>: [0, 1, 2, 3, 8, 12, 32, 40, 44]
def send_pack_w() -> List<&2, U32>: [1, 1, 1, 5, 4, 20, 8, 4, 4]

def recv_pack_names() -> List<&2, String>:
  ["type", "flags", "kind", "pad29", "va", "key", "size"]
def recv_pack_at() -> List<&2, U32>: [0, 1, 2, 3, 32, 40, 44]
def recv_pack_w() -> List<&2, U32>: [1, 1, 1, 29, 8, 4, 4]

# word 0, from the THREE BYTES the pack spells.
def wqe.hdr0(+recv: Bool) -> U32:
  Bool.pick(U32, recv,
    U32.add(U32.shln(WQE_KIND(), 16n), RECV_KIND()),
    U32.or(U32.shln(WQE_KIND(), 16n), U32.shln(SQ_SEND_FLAGS_SIGNAL_COMP(), 8n)))

def wqe.hdr2(+recv: Bool, size: U32) -> U32: Bool.pick(U32, recv, 0, size)

def wqe.words(+recv: Bool, +size: U32, va_lo: U32, va_hi: U32, key: U32) -> List<&2, U32>:
  [wqe.hdr0(recv), 0, wqe.hdr2(recv, size), 0, 0, 0, 0, 0, va_lo, va_hi, key, size]


def ceildiv(+a: U32, +b: U32) -> U32: U32.div(U32.add(U32.add(a, U32.sub(b, 1)), 0), b)

def msn.pkts(size: U32) -> U32:
  U32.max(1, ceildiv(size, MTU()))

def msn.mask(psn: U32) -> U32: U32.and(psn, MSN_MASK())

def msn.next_of(+psn: U32, size: U32) -> U32:
  U32.and(U32.add(psn, msn.pkts(size)), MSN_MASK())

def msn.slot_of(wqe_idx: U32) -> U32: U32.mod(wqe_idx, RING_ENTRIES())

def MSN_SLOT_HI_AT() -> U32: 16
def MSN_NEXT_AT() -> U32: 24

def msn.hi(slot: U32, nxt: U32) -> U32:
  U32.or(U32.shln(slot, U32.to_nat(MSN_SLOT_HI_AT())), U32.shrn(nxt, 8n))

def msn.lo(nxt: U32, psn: U32) -> U32:
  U32.or(U32.shln(nxt, U32.to_nat(MSN_NEXT_AT())), psn)


def CQE_TOGGLE_AT() -> U32: 24

def cqe.ready(toggle: U32, cons: U32) -> Bool:
  Bool.not(U32.is_eq(U32.and(toggle, CQ_BASE_TOGGLE()), U32.and(U32.div(cons, CQ_ENTRIES()), 1)))

def cqe.epoch(cons: U32) -> U32: U32.and(U32.div(cons, CQ_ENTRIES()), 1)


def PBL_PAGES_PER_TABLE() -> U32: 512
def PBL_MAX_PAGES() -> U32: 512
def PBL_TOP_BYTES() -> U32: 4096

# `ceildiv(len(values), 512) * 0x1000` -- :31. The table's byte count.
def pbl.table_bytes(n: U32) -> U32: U32.mul(ceildiv(n, PBL_PAGES_PER_TABLE()), PAGE())

# and how many `table_paddrs` that allocation yields: one per 0x1000 bytes.
def pbl.table_pages(n: U32) -> U32: ceildiv(n, PBL_PAGES_PER_TABLE())

def PBL_REFUSED() -> U32: 3

def pbl.level_of(+n: U32) -> U32:
  Bool.pick(U32, U32.is_eq(n, 1), 0,
    Bool.pick(U32, U32.is_eq(pbl.table_pages(n), 1), 1,
      Bool.pick(U32, U32.is_le(pbl.table_pages(n), PBL_MAX_PAGES()), 2, PBL_REFUSED())))

def pbl.entry_hi(paddr_hi: U32) -> U32: paddr_hi

def pbl.encode(+paddr_lo: U32, queue: Bool, +last: Bool) -> U32:
  Bool.pick(U32, Bool.not(Bool.and(queue, last)), U32.or(paddr_lo, PTU_PTE_VALID()),
    Bool.pick(U32, last, U32.or(paddr_lo, U32.or(PTU_PTE_VALID(), PTU_PTE_LAST())),
      U32.or(paddr_lo, U32.or(PTU_PTE_VALID(), PTU_PTE_NEXT_TO_LAST()))))

def pbl.valid_of(entry: U32) -> Bool: U32.is_ne(U32.and(entry, PTU_PTE_VALID()), 0)
def pbl.has_last(entry: U32) -> Bool: U32.is_ne(U32.and(entry, PTU_PTE_LAST()), 0)
def pbl.has_ntl(entry: U32) -> Bool: U32.is_ne(U32.and(entry, PTU_PTE_NEXT_TO_LAST()), 0)
def pbl.addr_of(entry: U32) -> U32: U32.and(entry, U32.not(U32.or(PTU_PTE_LAST(), PTU_PTE_NEXT_TO_LAST())))
def pbl.flags_exclusive(+entry: U32) -> Bool: Bool.not(Bool.xor(pbl.has_last(entry), pbl.has_ntl(entry)))

def pbl.is_last(i: U32, n: U32) -> Bool: U32.is_eq(i, U32.sub(n, 1))
def pbl.is_ntl(i: U32, n: U32) -> Bool: U32.is_eq(i, U32.sub(n, 2))

def pbl.entry_lo_at(+paddr_lo: U32, queue: Bool, +i: U32, +n: U32) -> U32:
  Bool.pick(U32, Bool.not(queue), U32.or(paddr_lo, PTU_PTE_VALID()),
    Bool.pick(U32, pbl.is_last(i, n), U32.or(paddr_lo, U32.or(PTU_PTE_VALID(), PTU_PTE_LAST())),
      Bool.pick(U32, pbl.is_ntl(i, n),
        U32.or(paddr_lo, U32.or(PTU_PTE_VALID(), PTU_PTE_NEXT_TO_LAST())),
        U32.or(paddr_lo, PTU_PTE_VALID()))))

def pbl.refuses(n: U32) -> Bool: U32.is_gt(pbl.table_pages(n), PBL_MAX_PAGES())


def q.slots(size: U32, +stride: U32) -> U32: U32.div(size, stride)

def q.read_off(i: U32, size: U32, +stride: U32) -> U32:
  U32.mul(U32.mod(i, q.slots(size, stride)), stride)

def q.read_len(size: U32, stride: U32) -> U32: stride

def q.write_off(+i: U32, +size: U32, +stride: U32, aux: Bool) -> U32:
  Bool.pick(U32, aux,
    U32.add(size, U32.mul(U32.mod(i, q.slots(size, stride)), AUX_ENTRY())),
    q.read_off(i, size, stride))

def q.write_len(+size: U32, +stride: U32, aux: Bool, nbytes: U32) -> U32: nbytes

def q.entries_of(stride: U32, +entries: U32) -> U32:
  Bool.pick(U32, U32.is_zero(entries), U32.div(QUEUE_PAGE(), stride), entries)

def q.size_of(+stride: U32, entries: U32) -> U32: U32.mul(q.entries_of(stride, entries), stride)

def q.alloc_of(+stride: U32, aux: Bool, +entries: U32) -> U32:
  U32.add(q.size_of(stride, entries),
          U32.mul(Bool.to_u32(aux), U32.mul(q.entries_of(stride, entries), AUX_ENTRY())))

def q.pbl_pages_of(alloc_bytes: U32) -> U32: ceildiv(alloc_bytes, PAGE())

