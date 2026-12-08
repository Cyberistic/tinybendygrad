

# tinygrad/runtime/support/nv/nvdev.py:12-19), the PAGE TABLE entry codec

import ./ip.bend as IP

# THE SEAM CALL IDS. 11.., continuing ip.bend's 0..10.

type Fld is Data:
  Fld{n: String, s: U32, e: U32}



def nv.tag_boot0() -> String: "NV_PMC_BOOT_0"

def nv.mmcnt_boot0() -> U32: 5

def nv.maxw_boot0() -> U32: 5

def nv.wide_boot0() -> U32: 0

def nv.tag_boot42() -> String: "NV_PMC_BOOT_42"

def nv.mmcnt_boot42() -> U32: 6

def nv.maxw_boot42() -> U32: 10

def nv.wide_boot42() -> U32: 0

def nv.addr_wpr2() -> U32: 1

def nv.tag_wpr2() -> String: "NV_PFB_PRI_MMU_WPR2_ADDR_HI"

def nv.mmcnt_wpr2() -> U32: 1

def nv.maxw_wpr2() -> U32: 28

def nv.wide_wpr2() -> U32: 0

def nv.addr_scratch() -> U32: 1

def nv.tag_scratch() -> String: "NV_PGC6_AON_SECURE_SCRATCH_GROUP_42"

def nv.mmcnt_scratch() -> U32: 0

def nv.maxw_scratch() -> U32: 0

def nv.wide_scratch() -> U32: 0

def nv.addr_inval() -> U32: 1

def nv.tag_inval() -> String: "NV_VIRTUAL_FUNCTION_PRIV_MMU_INVALIDATE"

def nv.mmcnt_inval() -> U32: 17

def nv.maxw_inval() -> U32: 28

def nv.wide_inval() -> U32: 0

def nv.tag_v2_pte() -> String: "NV_MMU_VER2_PTE"

def nv.mmcnt_v2_pte() -> U32: 12

def nv.maxw_v2_pte() -> U32: 46

def nv.wide_v2_pte() -> U32: 1

def nv.tag_v2_pde() -> String: "NV_MMU_VER2_PDE"

def nv.mmcnt_v2_pde() -> U32: 9

def nv.maxw_v2_pde() -> U32: 46

def nv.wide_v2_pde() -> U32: 1

def nv.tag_v2_dpd() -> String: "NV_MMU_VER2_DUAL_PDE"

def nv.mmcnt_v2_dpd() -> U32: 14

def nv.maxw_v2_dpd() -> U32: 50

def nv.wide_v2_dpd() -> U32: 2

def nv.tag_v3_pte() -> String: "NV_MMU_VER3_PTE"

def nv.mmcnt_v3_pte() -> U32: 9

def nv.maxw_v3_pte() -> U32: 40

def nv.wide_v3_pte() -> U32: 3

def nv.tag_v3_pde() -> String: "NV_MMU_VER3_PDE"

def nv.mmcnt_v3_pde() -> U32: 5

def nv.maxw_v3_pde() -> U32: 40

def nv.wide_v3_pde() -> U32: 1

def nv.tag_v3_dpd() -> String: "NV_MMU_VER3_DUAL_PDE"

def nv.mmcnt_v3_dpd() -> U32: 8

def nv.maxw_v3_dpd() -> U32: 44

def nv.wide_v3_dpd() -> U32: 2

# :31 via `getbits(val, start, end)` -- `(val >> start) & ((1 << width) - 1)`.

type Kv is Data:
  Kv{n: String, v: U32}

def nv.chiplen(n: U32) -> String: U32.show(n)





def nv.va_bits(+v: U32) -> U32: Bool.pick(U32, U32.is_eq(v, 3), 56, 48)


# memory.py :187 `pte_covers = [1 << x for x in va_shifts][::-1]` -- the REVERSAL.

# :146 `vram_size - (64 << 20)` and `boot_size=(2 << 20)`.











# :67 `read_fields(entry_id)[f'address{small}{sys}'] << 12`.



# :41 `{'pcf': int(uncached)} if mmu_ver == 3 else {'vol': uncached}` -- a PTE.


# :40 `aperture = 2 if aspace is AddrSpace.SYS else 0`, and `kind=6`.

# NVMemoryManager :70 -- `TLSFAllocator((1 << 44), base=0x1000000000)`.




type Cal is Data:
  Cal{k: U32, a: U32, b: U32, c: U32}


# --- THE PAGE-TABLE DECISIONS. All 14 (ver, lv) pairs, complete.


# --- _alloc_boot_mem's arithmetic.

# `tr.one` for a call this file made, so the trace string names ITS calls too.

def Fld.of(n: String, s: U32, e: U32) -> Fld:
  Fld{n, s, e}

type Rgv is Data:
  Rgv{base: U32, off: U32, fs: List<&2, Fld>}



# nvdev.py:59 and `mm.pte_covers` in memory.py, and the two entries that do not



# :30 -- one field's encode: `value << start`.

type Fld2 is Data:
  Fld2{n: String, fs: List<&2, Fld>}








# "fits" is `sh <= 32`, and `sh` is read out of the shift list the same way every



# :23 `write(_ini_val=0, kwargs)` -- `nvdev.wreg(base + off, _ini | encode(kw))`.







# :121 `self.flcn.wait_for_reset()` -- the LAST thing _early_ip_init does.


# --- THE BIT CODEC: mask / encode / decode / update, over NON-UNIFORM fixtures.



# --- THE TRACE: refusals as TRUNCATED traces, and ORDER as a first-class fact.


# `nf` is `nat` seen as a number, for the `nv_reg_*_nf` rows.

# `with_base` (:18) -- base + self.base, same off, same field list.



# `emit` -- ip.bend's own row printer, one `IO.print` for a whole list. A `do









type Se is Data:
  Se{s: U32, e: U32}


# `t_end` -- the bare term that closes every `do IO<Unit>:` whose last statement






def emit(xs: List<&2, String>) -> IO(Unit): IO.print(String.join(xs, "\n"))



def nv.rd(+r: Rgv) -> U32: 0



def Kv.v(k: Kv) -> U32:
  match k:
    case Kv{n, +v}: v












# `va_shifts` REVERSED, so index 0 is the largest shift and index n-1 the page


