# nvdev.py's REGISTER DESCRIPTORS and the two arithmetic answers it derives from
# them: the MMU version's VA width (:154) and the chip-name length (:31). The
# page-table codec's fixtures have no caller in this tree and are not restated.

import Base


# THE REGISTER DESCRIPTORS, one `List`. Each row is the tuple nvdev.py's
# `read_fields` walks: the tag, its mmio count, the bit width and the
# `wide` selector, plus the `addr` flag where the register has one.
type Rg is Data:
  Rg{tag: String, mmcnt: U32, maxw: U32, wide: U32, addr: U32}

def nv.regs() -> List<&2, Rg>:
  [Rg{"NV_PMC_BOOT_0", 5, 5, 0, 0},
   Rg{"NV_PMC_BOOT_42", 6, 10, 0, 0},
   Rg{"NV_PFB_PRI_MMU_WPR2_ADDR_HI", 1, 28, 0, 1},
   Rg{"NV_PGC6_AON_SECURE_SCRATCH_GROUP_42", 0, 0, 0, 1},
   Rg{"NV_VIRTUAL_FUNCTION_PRIV_MMU_INVALIDATE", 17, 28, 0, 1},
   Rg{"NV_MMU_VER2_PTE", 12, 46, 1, 0},
   Rg{"NV_MMU_VER2_PDE", 9, 46, 1, 0},
   Rg{"NV_MMU_VER2_DUAL_PDE", 14, 50, 2, 0},
   Rg{"NV_MMU_VER3_PTE", 9, 40, 3, 0},
   Rg{"NV_MMU_VER3_PDE", 5, 40, 1, 0},
   Rg{"NV_MMU_VER3_DUAL_PDE", 8, 44, 2, 0}]

def nv.chiplen(n: U32) -> String: U32.show(n)

# :154 `va_bits = 56 if mmu_ver == 3 else 48`.
def nv.va_bits(+v: U32) -> U32: Bool.pick(U32, U32.is_eq(v, 3), 56, 48)
