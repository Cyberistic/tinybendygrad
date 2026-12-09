# gates/fixtures/ops_nvme.bend -- the instrument moved out of `tinybendygrad/runtime/ops_nvme.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_nvme.bend as P
import ./../../tinybendygrad/helpers.bend as H

def Q.of() -> P.Q: P.Q{0, 0, 1, 64, 0, 0, 0, 0, 4}

def cap_db_stride(+hi: U32) -> U32:
  U32.shln(4, U32.to_nat(U32.and(hi, 15)))

def cap_timeout_ms(+lo: U32) -> U32:
  U32.mul(U32.and(U32.shrn(lo, 24n), 255), 500)

def cmd_word(+opcode: U32, +slot: U32) -> U32:
  U32.or(opcode, U32.shln(slot, 16n))

def sqe_words(opcode: U32, slot: U32, nsid: U32, prp1_hi: U32, prp1_lo: U32,
              cdw10: U32, cdw11: U32) -> List<&2, U32>:
  [cmd_word(opcode, slot), nsid, 0, 0, 0, 0, prp1_lo, prp1_hi,
   0, 0, cdw10, cdw11, 0, 0, 0, 0]

def prp_list_pages(+n: U32) -> U32:
  H.ceildiv_u32(U32.add(n, 1), 256)

def prp_table_bytes(+n: U32) -> U32:
  H.round_up_u32(U32.mul(16, n), 4096)

def prp_entry_count(+n: U32) -> U32:
  U32.mul(2, n)

def prp_ptr(list_addr: U32, +p: U32) -> U32:
  U32.add(list_addr, U32.mul(U32.mod(U32.add(p, 1), 256), 8))

def prp_ptr_page(+p: U32) -> U32:
  U32.div(U32.add(p, 1), 256)

def prp_entries.go(pages: List<&2, U32>, +list_addr: U32, +p: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match pages:
    case Nil{}: acc
    case +page <> t:
      prp_entries.go(t, list_addr, U32.add(p, 1),
        List.append(&2, U32, acc, [page, prp_ptr(list_addr, p)]))

def prp_entries(pages: List<&2, U32>, list_addr: U32) -> List<&2, U32>:
  prp_entries.go(pages, list_addr, 0, Nil{})

def max_xfer(+mpsz: U32) -> U32:
  U32.shln(4096, U32.to_nat(U32.min(mpsz, 8)))

def mpsz_or_default(+mpsz: U32) -> U32:
  Bool.pick(U32, U32.is_zero(mpsz), 8, mpsz)

def lba_shift_index(+nlbaf: U32) -> U32:
  U32.add(U32.add(128, U32.mul(4, U32.and(nlbaf, 15))), 2)

def ident_byte(ident: List<&2, U32>, i: U32) -> U32:
  Maybe.default(&2, U32, (List.get(&2, U32, ident, U32.to_nat(i))), 0)

def lba_shift(+ident: List<&2, U32>) -> U32:
  ident_byte(ident, lba_shift_index(ident_byte(ident, 26)))

def dev_size(+nsb: U32, +nsb_hi: U32, +lba: U32) -> U32:
  U32.shln(nsb, U32.to_nat(lba))

def new_qid(+nqueues: U32) -> U32:
  U32.add(nqueues, 1)

def create_cdw10(+entries: U32, +qid: U32) -> U32:
  U32.or(U32.shln(U32.sub(entries, 1), 16n), qid)

def create_sq_cdw11(+qid: U32) -> U32:
  U32.or(U32.shln(qid, 16n), 1)

def cmds_for(nbytes: U32, +max_xfer: U32) -> U32:
  H.ceildiv_u32(nbytes, max_xfer)

def full_windows(nbytes: U32, +max_xfer: U32) -> U32:
  U32.div(nbytes, max_xfer)

def rem_bytes(nbytes: U32, +max_xfer: U32) -> U32:
  U32.mod(nbytes, max_xfer)

def cmd_bytes(+c: U32, +full: U32, +rem: U32, +max_xfer: U32) -> U32:
  Bool.pick(U32, U32.is_eq(c, full), rem, max_xfer)

def wave_stride(+entries: U32) -> U32:
  U32.sub(entries, 1)

def wave_slot(+n: U32, +k: U32, +j: U32, +entries: U32) -> U32:
  U32.mod(U32.add(U32.add(n, U32.mul(k, wave_stride(entries))), j), entries)

def wave_cmd(+k: U32, +j: U32, +entries: U32) -> U32:
  U32.add(U32.mul(k, wave_stride(entries)), j)

def prp_page_off(+page: U32) -> U32:
  U32.mul(page, 16)

def prp_base(dbase: U32, +doff: U32) -> U32:
  U32.add(dbase, prp_page_off(U32.div(doff, 4096)))

def lba0(src_addr: U32, +lba_shift: U32) -> U32:
  U32.shrn(src_addr, U32.to_nat(lba_shift))

def lba_step(+max_xfer: U32, +lba_shift: U32) -> U32:
  U32.shrn(max_xfer, U32.to_nat(lba_shift))

def lba_of(lba0: U32, +c: U32, +max_xfer: U32, +lba_shift: U32) -> U32:
  U32.add(lba0, U32.mul(c, lba_step(max_xfer, lba_shift)))

def cmd_pages(+nb: U32) -> U32:
  H.ceildiv_u32(nb, 4096)

def has_third_prp(+nb: U32) -> Bool:
  U32.is_eq(cmd_pages(nb), 2)

def cqe_slot(+n: U32, +k: U32, size: U32, +entries: U32) -> U32:
  U32.mod(U32.add(U32.add(n, U32.mul(k, wave_stride(entries))), U32.sub(size, 1)), entries)

def db_end(+n: U32, +k: U32, size: U32, +entries: U32) -> U32:
  U32.mod(U32.add(U32.add(n, U32.mul(k, wave_stride(entries))), size), entries)

def cqe_phase(+cqe_word: U32) -> U32:
  U32.and(U32.shrn(cqe_word, 16n), 1)

def cqe_status(+cqe_word: U32) -> U32:
  U32.shrn(cqe_word, 17n)

def cqe_failed(+cqe_word: U32) -> Bool:
  Bool.not(U32.is_zero(cqe_status(cqe_word)))

def wave_count(+full: U32, +entries: U32) -> U32:
  U32.div(full, wave_stride(entries))

def last_wave_size(+full: U32, +rem: U32, +entries: U32) -> U32:
  U32.add(U32.mod(full, wave_stride(entries)), Bool.to_u32(Bool.not(U32.is_zero(rem))))

def loop_n(+n: U32) -> U32:
  Bool.pick(U32, U32.is_zero(n), 0, 1)

def aligned_page(+doff: U32) -> Bool:
  U32.is_eq(U32.mod(doff, 4096), 0)

def aligned_block(+soff: U32, +nbytes: U32, +lba_shift: U32) -> Bool:
  U32.is_eq(U32.mod(U32.or(soff, nbytes), U32.shln(1, U32.to_nat(lba_shift))), 0)

def fits_device(+soff: U32, +nbytes: U32, size: U32) -> Bool:
  U32.is_le(U32.add(soff, nbytes), size)

def page_list.expand_one(+n: Nat, +p: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: page_list.expand_one(m, U32.add(p, 1), List.append(&2, U32, acc, [p]))

def page_list.size_at(+sizes: List<&2, U32>) -> U32:
  match sizes:
    case Nil{}: 0
    case +s <> _: s

def page_list.go(paddrs: List<&2, U32>, +sizes: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match paddrs:
    case Nil{}: acc
    case +p <> t:
      page_list.go(t, sizes,
        List.append(&2, U32, acc, page_list.expand_one(U32.to_nat(H.ceildiv_u32(page_list.size_at(sizes), 4096)), p, Nil{})))

def dev.iface_names() -> List<&2, String>: ["NVMEIface"]

def dev.iface_count() -> U32: 1

def in_use(mounted: Bool, has_holders: Bool) -> Bool:
  Bool.or(mounted, has_holders)

def dev.renderers() -> U32: 0

def is_nvme_device(name: String) -> Bool:
  String.starts_with(name, "NVME")

def submit_applies(+n_nvme: U32) -> Bool:
  Bool.not(U32.is_zero(n_nvme))
