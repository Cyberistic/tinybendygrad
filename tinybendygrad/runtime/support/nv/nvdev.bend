# nvdev.py's REGISTER DESCRIPTORS and the two arithmetic answers it derives from
# them: the MMU version's VA width (:154) and the chip-name length (:31). The
# page-table codec's fixtures have no caller in this tree and are not restated.

import Base


# THE REGISTER DESCRIPTORS, one `List`. Each row is the tuple nvdev.py's
# `read_fields` walks: the tag, its mmio count, the bit width and the
# `wide` selector, plus the `addr` flag where the register has one.
type Rg is Data:
  Rg{tag: String, mmcnt: U32, maxw: U32, wide: U32, addr: U32}

# :154 `va_bits = 56 if mmu_ver == 3 else 48`.