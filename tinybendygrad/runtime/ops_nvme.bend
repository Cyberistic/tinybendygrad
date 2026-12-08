import Base
import ../helpers.bend as H


# (`tinygrad/runtime/ops_nvme.py:20`) AND `NVME_NVM_IOSQES = 6`,

def NVME_NVM_IOSQES() -> U32: 6
def NVME_NVM_IOCQES() -> U32: 4

def SQE() -> U32: 64
def CQE() -> U32: 16

# `self.entries = 0x1000 // SQE` (`ops_nvme.py:23`). ONE PAGE OF
def PAGE_SIZE() -> U32: 4096
def QUEUE_ENTRIES() -> U32: 64

# (`ops_nvme.py:25`). the `2 * qid` stride is the rule: the two
def NVME_REG_CAP() -> U32: 0
def NVME_REG_CC() -> U32: 20
def NVME_REG_CSTS() -> U32: 28
def NVME_REG_AQA() -> U32: 36
def NVME_REG_ASQ() -> U32: 40
def NVME_REG_ACQ() -> U32: 48
def NVME_REG_DBS() -> U32: 4096

def NVME_CSTS_RDY() -> U32: 1
def NVME_CC_ENABLE() -> U32: 1
def NVME_CC_CSS_NVM() -> U32: 0
def NVME_CC_IOSQES() -> U32: 393216
def NVME_CC_IOCQES() -> U32: 4194304

def nvme_admin_identify() -> U32: 6
def nvme_admin_set_features() -> U32: 9
def nvme_admin_create_cq() -> U32: 5
def nvme_admin_create_sq() -> U32: 1
def nvme_cmd_read() -> U32: 2

def NVME_FEAT_NUM_QUEUES() -> U32: 7

# 0x01)` (`ops_nvme.py:19`): VENDOR `0x15b7`, A MASK `0xffff` OVER TWO DEVICE
def NVME_VENDOR() -> U32: 5559
def NVME_MASK() -> U32: 65535
def NVME_DEVICE_ID_1() -> U32: 20528
def NVME_DEVICE_ID_2() -> U32: 20560
def NVME_BASE_CLASS() -> U32: 1

# pci.PCI_COMMAND_MASTER` (`ops_nvme.py:37`). MEMORY IS BIT 1 AND MASTER IS
def PCI_COMMAND() -> U32: 4
def PCI_COMMAND_MEMORY() -> U32: 2
def PCI_COMMAND_MASTER() -> U32: 4

# `NVMEQueue.__init__`, `ops_nvme.py:22-25`. THE QUEUE'S GEOMETRY.

type Q is Data:
  Q{qid: U32, tail: U32, phase: U32, entries: U32, sq_addr: U32, cq_addr: U32,
     sq_db: U32, cq_db: U32, db_stride: U32}

def Q.of() -> Q: Q{0, 0, 1, QUEUE_ENTRIES(), 0, 0, 0, 0, 4}

def Q.phase(q: Q) -> U32:
  match q:
    case Q{_, _, phase, _, _, _, _, _, _}: phase


# (`ops_nvme.py:38`). so the doorbell address is a function of the device's
def q.sq_db(qid: U32, +db_stride: U32) -> U32:
  U32.add(NVME_REG_DBS(), U32.mul(U32.mul(2, qid), db_stride))

def q.cq_db(qid: U32, +db_stride: U32) -> U32:
  U32.add(NVME_REG_DBS(), U32.mul(U32.add(U32.mul(2, qid), 1), db_stride))

# self.regs[NVME_REG_CAP // 4 + 1] << 32` (`ops_nvme.py:38`): THE LOW DWORD
def cap_db_stride(+hi: U32) -> U32:
  U32.shln(4, U32.to_nat(U32.and(hi, 15)))

# THE TIMEOUT. `timeout_ms = (cap >> 24 & 0xff) * 500` (`ops_nvme.py:38`).
def cap_timeout_ms(+lo: U32) -> U32:
  U32.mul(U32.and(U32.shrn(lo, 24n), 255), 500)

# `NVMEQueue.submit`, `ops_nvme.py:27-35`. THE COMMAND WORD AND THE PHASE.

def q.next_tail(+tail: U32, +entries: U32) -> U32:
  U32.mod(U32.add(tail, 1), entries)

def cmd_word(+opcode: U32, +slot: U32) -> U32:
  U32.or(opcode, U32.shln(slot, 16n))

# the phase inversion, taken on the new tail.
def q.next_phase(+phase: U32, new_tail: U32) -> U32:
  Bool.pick(U32, U32.is_zero(new_tail), U32.xor(phase, 1), phase)

def sqe_words(opcode: U32, slot: U32, nsid: U32, prp1_hi: U32, prp1_lo: U32,
              cdw10: U32, cdw11: U32) -> List<&2, U32>:
  [cmd_word(opcode, slot), nsid, 0, 0, 0, 0, prp1_lo, prp1_hi,
   0, 0, cdw10, cdw11, 0, 0, 0, 0]

def SQE_WORDS() -> U32: 16

# `prp_table`, `ops_nvme.py:54-63`. THE PAGE TABLE.
def PRP_LIST_ENTRIES() -> U32: 256

def prp_list_pages(+n: U32) -> U32:
  H.ceildiv_u32(U32.add(n, 1), PRP_LIST_ENTRIES())

# THE LIST PAGES' BYTES.
def prp_list_bytes(+n: U32) -> U32:
  U32.mul(prp_list_pages(n), PAGE_SIZE())

def prp_table_bytes(+n: U32) -> U32:
  H.round_up_u32(U32.mul(16, n), PAGE_SIZE())

def prp_entry_count(+n: U32) -> U32:
  U32.mul(2, n)

def prp_ptr(list_addr: U32, +p: U32) -> U32:
  U32.add(list_addr, U32.mul(U32.mod(U32.add(p, 1), PRP_LIST_ENTRIES()), 8))

# which list page holds page `p + 1`'s slot.
def prp_ptr_page(+p: U32) -> U32:
  U32.div(U32.add(p, 1), PRP_LIST_ENTRIES())

def prp_entries.go(pages: List<&2, U32>, +list_addr: U32, +p: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match pages:
    case Nil{}: acc
    case +page <> t:
      prp_entries.go(t, list_addr, U32.add(p, 1),
        List.append(&2, U32, acc, [page, prp_ptr(list_addr, p)]))

def prp_entries(pages: List<&2, U32>, list_addr: U32) -> List<&2, U32>:
  prp_entries.go(pages, list_addr, 0, Nil{})

# `NVMEDev.__init__`, `ops_nvme.py:34-56`. THE DEVICE'S IDENTIFY.

def MPSZ_DEFAULT() -> U32: 8
def MPSZ_MAX() -> U32: 8

def max_xfer(+mpsz: U32) -> U32:
  U32.shln(4096, U32.to_nat(U32.min(mpsz, MPSZ_MAX())))

# the `or 8`, as a function. a zero means "not reported".
def mpsz_or_default(+mpsz: U32) -> U32:
  Bool.pick(U32, U32.is_zero(mpsz), MPSZ_DEFAULT(), mpsz)

# THE LBA SHIFT'S INDEX. `128 + 4 * (ident[26] & 0xf) + 2`.
def lba_shift_index(+nlbaf: U32) -> U32:
  U32.add(U32.add(128, U32.mul(4, U32.and(nlbaf, 15))), 2)

def ident_byte.maybe(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{g}: g
    case None{}: 0

def ident_byte(ident: List<&2, U32>, i: U32) -> U32:
  ident_byte.maybe(List.get(&2, U32, ident, U32.to_nat(i)))

def lba_shift(+ident: List<&2, U32>) -> U32:
  ident_byte(ident, lba_shift_index(ident_byte(ident, 26)))

def dev_size(+nsb: U32, +nsb_hi: U32, +lba: U32) -> U32:
  U32.shln(nsb, U32.to_nat(lba))

# `NVMEDev.new_queue`, `ops_nvme.py:58-62`. THE QUEUE CREATION.

def new_qid(+nqueues: U32) -> U32:
  U32.add(nqueues, 1)

# THE CREATE'S CDW10: `(q.entries - 1) << 16 | q.qid`.
def create_cdw10(+entries: U32, +qid: U32) -> U32:
  U32.or(U32.shln(U32.sub(entries, 1), 16n), qid)

# THE CREATE-CQ's CDW11: `1`. THE CREATE-SQ's IS `q.qid << 16 | 1`.
def create_cq_cdw11() -> U32: 1
def create_sq_cdw11(+qid: U32) -> U32:
  U32.or(U32.shln(qid, 16n), 1)

# `nvme_copies`, `ops_nvme.py:110-152`. THE COMMAND STREAM. THE LARGEST
def cmds_for(nbytes: U32, +max_xfer: U32) -> U32:
  H.ceildiv_u32(nbytes, max_xfer)

# the `(full, rem)` split. `full` is the number of full windows.
def full_windows(nbytes: U32, +max_xfer: U32) -> U32:
  U32.div(nbytes, max_xfer)

# THE LEFTOVER BYTES.
def rem_bytes(nbytes: U32, +max_xfer: U32) -> U32:
  U32.mod(nbytes, max_xfer)

def cmd_bytes(+c: U32, +full: U32, +rem: U32, +max_xfer: U32) -> U32:
  Bool.pick(U32, U32.is_eq(c, full), rem, max_xfer)

# the wave stride. one slot is left free.
def wave_stride(+entries: U32) -> U32:
  U32.sub(entries, 1)

def wave_slot(+n: U32, +k: U32, +j: U32, +entries: U32) -> U32:
  U32.mod(U32.add(U32.add(n, U32.mul(k, wave_stride(entries))), j), entries)

def wave_cmd(+k: U32, +j: U32, +entries: U32) -> U32:
  U32.add(U32.mul(k, wave_stride(entries)), j)

# the prp table's OFFSET for a page. sixteen bytes per page.
def prp_page_off(+page: U32) -> U32:
  U32.mul(page, 16)

def prp_base(dbase: U32, +doff: U32) -> U32:
  U32.add(dbase, prp_page_off(U32.div(doff, PAGE_SIZE())))

def lba0(src_addr: U32, +lba_shift: U32) -> U32:
  U32.shrn(src_addr, U32.to_nat(lba_shift))

# THE LBA STEP, IN BLOCKS. `dev.max_xfer >> dev.lba_shift`.
def lba_step(+max_xfer: U32, +lba_shift: U32) -> U32:
  U32.shrn(max_xfer, U32.to_nat(lba_shift))

# THE LBA OF COMMAND `c`. `lba0 + c * (dev.max_xfer >> dev.lba_shift)`.
def lba_of(lba0: U32, +c: U32, +max_xfer: U32, +lba_shift: U32) -> U32:
  U32.add(lba0, U32.mul(c, lba_step(max_xfer, lba_shift)))

def cmd_pages(+nb: U32) -> U32:
  H.ceildiv_u32(nb, PAGE_SIZE())

def has_third_prp(+nb: U32) -> Bool:
  U32.is_eq(cmd_pages(nb), 2)

def cqe_phase_off() -> U32: 12

# the completion's slot: the last slot of the wave.
def cqe_slot(+n: U32, +k: U32, size: U32, +entries: U32) -> U32:
  U32.mod(U32.add(U32.add(n, U32.mul(k, wave_stride(entries))), U32.sub(size, 1)), entries)

# the doorbell's value: the slot after the wave's last.
def db_end(+n: U32, +k: U32, size: U32, +entries: U32) -> U32:
  U32.mod(U32.add(U32.add(n, U32.mul(k, wave_stride(entries))), size), entries)

def cqe_phase(+cqe_word: U32) -> U32:
  U32.and(U32.shrn(cqe_word, 16n), 1)

def cqe_status(+cqe_word: U32) -> U32:
  U32.shrn(cqe_word, 17n)

def cqe_failed(+cqe_word: U32) -> Bool:
  Bool.not(U32.is_zero(cqe_status(cqe_word)))

# THE WAVES. `waves, last = full // (q.entries - 1), full % (q.entries - 1)
def wave_count(+full: U32, +entries: U32) -> U32:
  U32.div(full, wave_stride(entries))

def last_wave_size(+full: U32, +rem: U32, +entries: U32) -> U32:
  U32.add(U32.mod(full, wave_stride(entries)), Bool.to_u32(Bool.not(U32.is_zero(rem))))

# `loop`, `ops_nvme.py:105`. THE LOOP IN THE COMMAND BUFFER.

def loop_n(+n: U32) -> U32:
  Bool.pick(U32, U32.is_zero(n), 0, 1)

# `nvme_copies`'s ASSERTION, `ops_nvme.py:126-127`. THE THREE PRECONDITIONS

def aligned_page(+doff: U32) -> Bool:
  U32.is_eq(U32.mod(doff, PAGE_SIZE()), 0)

def aligned_block(+soff: U32, +nbytes: U32, +lba_shift: U32) -> Bool:
  U32.is_eq(U32.mod(U32.or(soff, nbytes), U32.shln(1, U32.to_nat(lba_shift))), 0)

def fits_device(+soff: U32, +nbytes: U32, size: U32) -> Bool:
  U32.is_le(U32.add(soff, nbytes), size)

# `NVMEAllocator`, `ops_nvme.py:73-82`. THE ALLOCATOR.

def ALLOCATOR_LRU() -> Bool: False{}

def page_list.expand_one(+n: Nat, +p: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: page_list.expand_one(m, U32.add(p, 1), List.append(&2, U32, acc, [p]))

def page_list.one(p: U32, size: U32) -> List<&2, U32>:
  page_list.expand_one(U32.to_nat(H.ceildiv_u32(size, PAGE_SIZE())), p, Nil{})

def page_list.size_at(+sizes: List<&2, U32>) -> U32:
  match sizes:
    case Nil{}: 0
    case +s <> _: s

def page_list.go(paddrs: List<&2, U32>, +sizes: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match paddrs:
    case Nil{}: acc
    case +p <> t:
      page_list.go(t, sizes,
        List.append(&2, U32, acc, page_list.one(p, page_list.size_at(sizes))))


# `NVMEIface`, `ops_nvme.py:66-71`. THE INTERFACE.

def IFACE_NVME() -> U32: 1
def dev.iface_names() -> List<&2, String>: ["NVMEIface"]
def dev.iface_count() -> U32: 1
def dev.ifaces() -> List<&2, U32>: [IFACE_NVME()]

def in_use(mounted: Bool, has_holders: Bool) -> Bool:
  Bool.or(mounted, has_holders)

# `NVMEDevice`, `ops_nvme.py:85-90`. THE DEVICE.

def dev.renderers() -> U32: 0
def dev.synchronize_is_noop() -> Bool: True{}

# `nvme_submit`, `ops_nvme.py:154-163`. THE DISPATCH.

def is_nvme_device(name: String) -> Bool:
  String.starts_with(name, "NVME")

def submit_applies(+n_nvme: U32) -> Bool:
  Bool.not(U32.is_zero(n_nvme))

def group_count(+n_calls: U32, +n_drives: U32) -> U32:
  U32.min(n_calls, n_drives)

