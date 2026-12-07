
# tinybendygrad/runtime/support/nv/nvdev.bend
#   port of tinygrad/runtime/support/nv/nvdev.py (163 lines)
#

# WHAT THIS FILE IS. The MMIO REGISTER file (`NVReg`,
# tinygrad/runtime/support/nv/nvdev.py:12-19), the PAGE TABLE entry codec
# (`NVPageTableEntry`, :33-67), the device's early MMIO/MMU bring-up
# (`NVDev._early_ip_init` :97-121, `_early_mmu_init` :123-147) and a boot-memory
# allocator (`_alloc_boot_mem`, the generated-register loader `include` :158).
#
# WHAT IT IS NOT. `nvdev.py` has NO ctypes and NO ioctl -- MEASURED, `rg -c
# 'ioctl|nvidiactl|NVOS21|NVOS54' tinygrad/runtime/support/nv/nvdev.py` answers 0.
# The ioctl layer is `ops_nv.py`'s `NVKIface` (:337-399), a different `.py` in a
# different directory, so this port closes NEITHER of `ops_nv.bend`'s two live
# `TODO(p3)` walls.
#
# THE FFI SEAM, measured, and the answer is "NONE, and NONE is needed".
# `find tinybendygrad -name '*.c' -o -name '*.js'` returns FOUR files:
# `runtime/dtype.{c,js}` and `runtime/sz.{c,js}`, and every one is a NUMERIC
# CONVERSION -- not a syscall, an `mmap`, an `open`, or an `ioctl`.
# `runtime/support/system.bend:475` HAS an `ioctl`, but `rg 'def sys.ioctl'
# tinybendygrad/runtime/support/system.bend` returns ZERO hits: it is a NAME IN A
# TABLE, i.e. a trace tag, not a binding.
#
# THE FIELD-ORDER GATE. A register's field table is an ORDERED
# `dict[str, (start, end)]`, and `decode` (:31) walks it in insertion order.
# `NV_PMC_BOOT_0`'s order is
#     minor_revision, major_revision, architecture_1, implementation, architecture_0
# which is NOT sorted by bit position: `architecture_1` sits at bit 8 between
# `major_revision` (4:7) and `implementation` (20:23). A port that SORTS the
# fields is wrong, and a count-based gate -- `nf`, the number of fields -- cannot
# see it. So `nv_reg_*_names` and `nv_reg_*_ranges` are rows, and `nv_dec_*` is
# the ordered `name=value,...` string.
#
# On `NV_PMC_BOOT_42`, `implementation` is bits 20:23, `architecture` is 24:29,
# and `chip_id` is 20:29 -- it SPANS BOTH. So `mask("implementation",
# "architecture")` and `mask("chip_id")` are the SAME NUMBER (1072693248,
# measured) and differ only in the names. Two different `update()` calls with
# different names write the same bits. A gate on masks alone cannot tell them
# apart; a gate on names can.
#
# THE WALLS. Four, each one named with the thing that does not fit and the row
# that measures it. A wall that is not written down is a bug waiting for a reader.
#
# W1. THE 32-BIT WALL, in FOUR places, and they are not the same place.
#   a. `pte_covers = [1 << x for x in va_shifts][::-1]` -- 1<<38, 1<<47 and 1<<56 do
#      NOT FIT, so `nv.covers` wraps them to 0 and `supports_huge_page` at lv 0/1
#      becomes a `% 0`, i.e. the ZERO-DIVISOR branch. Counted by `nv_cover_wide_*`
#      (2 on ver 2, 3 on ver 3, MEASURED) and gated per level by
#      `nv_d_*_cover_fits` against the oracle's `nv_d_*_cover_exact`.
#   b. `vram_size = NV_PGC6_AON_SECURE_SCRATCH_GROUP_42.read() << 20` -- MEASURED
#      COLLISION: raw 0xffff and raw 0xffffff BOTH answer 4293918720 as the low
#      word and differ only above it (15 vs 4095). The rows `nv_vramsize_k` /
#      `nv_vramsize_k_hi` and `nv_vramsize_collide` / `nv_vramsize_hi_differ` make
#      the truncation a property rather than a sentence.
#   c. `TLSFAllocator((1 << 44), base=0x1000000000)` and `bar_info(1)[0] + paddr`:
#      both are past 32 bits, so the port carries the HIGH word as a separate row
#      (`nv_tlsf_size_hi`, `nv_bar1_hi`) and the `sysaddr` HIGH word under-answers by
#      the carry, which is unrepresentable once the low word has wrapped.
#   d. `U32.shln` SATURATES past 31, so `nv.pw` DOUBLES instead. See NV1 in
#      bend2-constraints.md.
#
# W2. THE 128-BIT PAGE-TABLE ENTRY. `NV_MMU_VER2_DUAL_PDE.address_small_sys` is
#     64 bits and `entry()` (tinygrad/runtime/support/nv/nvdev.py:51 symbol=entry)
#     recombines two 64-bit halves as `(entries[2e+1] << 64) | entries[2e]`. Bend
#     has no 64-bit integer, so `nv.pte_idx` ports the INDEX (`2e+1` for a dual
#     level, `e` otherwise) and NOT the value. MEASURED: 10 of the 86 fields
#     across the eleven registers are WIDER THAN 32 BITS, and every one of them is
#     an `address*` field -- `nv_reg_*_wide` and `nv_reg_*_wide_names` name all
#     ten. THE NAMES MATTER MORE THAN THE COUNT: `address_sys` is 46 bits,
#     `address_big_sys` is 50, `address_small` is 40, and a port that transposed
#     two of them would have the right count.
#
# W3. THE DEVICE MEMORY. Everything `nvdev.py` READS or WRITES is behind a seam.
#
# W4. `time.sleep(0.1)` at :109. A time gap, not a call, so it has no trace tag and
#     no tag claims to be it. Reported here rather than left as a missing row.
#
# ONE THING THAT IS NOT A WALL, because it looks like one: the six mmu_ver
# descriptors have NO REGISTER ADDRESS. They are `(None, None, {fields})` in
# dev_mmu.py, and nvdev.py never reads them -- :128 hands them to
# `NVPageTableEntry`, which uses them only for `.encode`/`.decode`/`.mask`. So
# `nv_addr_v2_pte` .. `nv_addr_v3_dpd` are all ZERO and that is the port being
# correct, not the port being unable to find an address.

import ./ip.bend as IP

# THE SEAM CALL IDS. 11.., continuing ip.bend's 0..10.

type Fld is Data:
  Fld{n: String, s: U32, e: U32}

# THE BIT CODEC, which is `NVReg.mask` (:27), `encode` (:30) and `decode` (:31)
# plus tinygrad's `getbits`. All pure.
# (end - start) + 1 -- the WIDTH, :27's `(1 << (end - start + 1)) - 1`.

# (1 << w) - 1. THE WIDTH WALL, and it is the ONLY arithmetic wall in this file:
# `U32.shln` SATURATES TO 0 PAST 31, so for w >= 32 this returns `0 - 1`, which is
# 0xffffffff -- correct for w == 32 by luck and WRONG for every w > 32. Every
# register this file ports has maxw <= 28 (measured, `nv_reg_*_maxw`), so no
# gated row reaches it. The MMU_VER structs DO: `address_sys` is 46 bits wide and
# `address_small_sys` is 46, so `mask`/`encode` over them is the WALL below.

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
# total fields across the eleven registers: 86
# total fields WIDER THAN 32 bits: 10
# :27 -- one field's mask: `((1 << (end - start + 1)) - 1) << start`.

# :31 via `getbits(val, start, end)` -- `(val >> start) & ((1 << width) - 1)`.

type Kv is Data:
  Kv{n: String, v: U32}

def nv.chiplen(n: U32) -> String: U32.show(n)

# `chip_name = {0x17:"GA1", 0x19:"AD1", 0x1b:"GB2"}[architecture] +
#              f"{implementation:02d}"` -- :114. THE DICT HAS THREE KEYS and the
# `+ 0x17`, `+ 0x19`, `+ 0x1b` below are those three keys, not a pattern.

# :115 `fw_name = {"GB2":"gb202","AD1":"ad102","GA1":"ga102"}[chip_name[:3]]`
# -- keyed on the FIRST THREE CHARACTERS of the chip name, so `GA100` and `GA131`
# both give `ga102` and the suffix is not part of the lookup.

# :112 `chip_id = NV_PMC_BOOT_0.read()` -- a RAW word at base+off, NOT a decode.
# `chip_details` (:113) is the decode of BOOT_42's word. Two registers, two
# offsets, and the raw one has no `chip_id` field at all.

# THE MMU TABLES, :143 and memory.py's :186-188. `bits, shifts = (56, [12, 21, 29,
# 38, 47, 56]) if mmu_ver == 3 else (48, [12, 21, 29, 38, 47])`.
# THE ORDER IS LOAD-BEARING: memory.py REVERSES it into `pte_covers`, so
# `va_shifts[0]` is the SMALLEST and `pte_covers[0]` is the LARGEST. A port that
# reverses once too many reads a 2 GiB page where the driver wrote a 4 KiB one.

def nv.va_bits(+v: U32) -> U32: Bool.pick(U32, U32.is_eq(v, 3), 56, 48)

# :188 `self.level_cnt = len(va_shifts)` -- the shifts WITHOUT the extra that
# `lvl_msb` gets, so level_cnt is one SHORTER than lvl_msb.

# memory.py :187 `pte_covers = [1 << x for x in va_shifts][::-1]` -- the REVERSAL.

# :146 `vram_size - (64 << 20)` and `boot_size=(2 << 20)`.

# :147 `palloc_ranges=[(x, x) for x in [512 << 20, 2 << 20, 4 << 10]]` -- THREE
# ranges, each a PAIR OF THE SAME VALUE, largest first. The nesting is the order.

# :134 `large_bar = self.vram.nbytes >= self.vram_size` and its two consequences
# :147 `reserve_ptable=not self.large_bar` and :151 the sysmem DEFAULT.

# :151 `sysmem is True or (sysmem is None and not self.large_bar)`. `sm` is 0 for
# None, 1 for True, 2 for False -- a THREE-valued argument, because the predicate
# distinguishes None from False and a Bool cannot.

# NVPageTableEntry's DECISIONS, :36,:58,:59,:63,:66 and the field NAME each one
# selects. These are pure functions of (mmu_ver, lv) and they are where a
# transposed level bound lands on a different STRUCT -- a silently wrong page
# table entry, not a fault -- so all 14 (ver, lv) pairs are gated.
# :36 `self.lv == self.nvdev.mm.level_cnt - 2` -- the dual-PDE level.

# THE TABLE IS IN `.agents/slop/tables/runtime-support-nv-nvdev-497.md` -- :58 `(self.entry(entry_id) & 1 == 1) if self.lv < level_cnt - 1 else True`.

# :59 `lv >= level_cnt - 3 and paddr % pte_covers[lv] == 0`.
# `entry(entry_id) & 1 == 1`. Bit 0 is bit 0 of the low half in BOTH layouts: a
# dual level's `entry` is `(entries[2e+1] << 64) | entries[2e]` (:52) and bit 0 of
# that is bit 0 of `entries[2e]`. So there is NO dual case here -- an earlier
# version added `Bool.or(Bool.not(dual), ...)` and answered True at every non-dual
# level whatever the word was, which is what `nv_d_*_ispage` caught.

# the word `is_page` reads. Only the low bit is load-bearing, and it is bit 0 of
# the low half in BOTH the dual and the plain layout, so one def serves both.
# :58 `return (self.entry(entry_id) & 1 == 1) if self.lv < self.nvdev.mm.level_cnt - 1
# else True` -- THE BOUND IS `level_cnt - 1`, NOT `level_cnt`. This is the off-by-one
# that `nv_d_2_l4_ispage` and `nv_d_3_l5_ispage` caught: with `lv < level_cnt` the
# top level fell into the word test and answered False on a fresh table, where
# nvdev.py's `else True` answers True for EVERY entry. `nv.ispage_top` had the
# `- 1` right all along, so the file carried two spellings of one bound and only
# one of them was tested -- which is exactly the shape of the bug the field-ORDER
# rows are there to catch.

# :44,:45,:66 the `small` and `sys` suffixes. `_small` is the dual test; `_sys` is
# `mmu_ver == 2 OR lv == level_cnt - 1` -- an OR, not an if/else, and the
# ver-2 column is `_sys` at EVERY level (measured: v2_l0..l5 all `_sys`).

# `nv_is_page_lvmax_*` and `nv_huge_lvmin_*` are :58's `level_cnt - 1` and :59's
# `level_cnt - 3`. THREE BOUNDS OFF ONE NUMBER, and the port keeps them as three
# named defs on purpose: a port that derived all three from one helper could be
# wrong in all three together and a single row would catch it.

# The `& 1 == 1` half, which needs the stored word. It is only ever asked of a
# NON-DUAL level by `is_page` (:58 calls `entry`, which for a dual level reads
# bits 0..63 -- so bit 0 is `is_pte`/`is_pde`/`valid` all aliased at (0,0)).

# :67 `read_fields(entry_id)[f'address{small}{sys}'] << 12`.

# :40,:45 `paddr >> 12` -- the shift applied to BOTH the address and the value.

# :48,:49 `entries[2*entry_id], entries[2*entry_id+1] = x & ~0, x >> 64` for a
# dual level, `entries[entry_id] = x` otherwise. THE INDEX IS THE BRANCH: a dual
# level writes TWO 64-bit halves at 2e and 2e+1, so `entry_id` 1 and 2 land on
# the same PAIR of words as 0 and 1 offset by one.

# :41 `{'pcf': int(uncached)} if mmu_ver == 3 else {'vol': uncached}` -- a PTE.

# :46 `{'pcf_small': 0b10} if mmu_ver == 3 else {'no_ats': 1}` -- a DIRECTORY.
# NOTE THE VALUES DIFFER: a PTE stores the CACHED bit, a directory stores the
# TWO-BIT pcf code 0b10 on ver 3 and the CONSTANT 1 on ver 2. `uncached` is not
# even consulted on either path.

# :40 `aperture = 2 if aspace is AddrSpace.SYS else 0`, and `kind=6`.

# NVMemoryManager :70 -- `TLSFAllocator((1 << 44), base=0x1000000000)`.

# :72 -- `(1 << 0) | (1 << 1) | (1 << 6) | (1 << 31)`, written through
# NV_VIRTUAL_FUNCTION_PRIV_MMU_INVALIDATE. Bit 31 IS THE SIGN BIT of a signed
# write and the value is 0x80000003, so this is the one register write in the
# file whose value does not fit a positive int.

# :150 `round_up(size, 0x1000)` -- and :157 divides by 0x1000 to get the page
# COUNT, so the two are one fact and the trace must not disagree with them.

# :157 `sysaddr = [self.pci_dev.bar_info(1)[0] + paddr + i * 0x1000 for i in
# range(sz // 0x1000)]`. BAR1's base is 0x100000000, which is 2^32 -- so the
# FIRST element alone overflows a U32 and the list is the seam past element 0.

type Cal is Data:
  Cal{k: U32, a: U32, b: U32, c: U32}

# --- THE MMU TABLES: shifts, the REVERSAL, level_cnt, and the bounds.

# --- THE PAGE-TABLE DECISIONS. All 14 (ver, lv) pairs, complete.

# `is_page` does not depend on `entry_id` -- :58's test is on the WORD -- so the
# second entry's answer is the first's with a different word. It is a separate def
# so the gate can pass a different word per entry rather than proving a theorem
# with one fixture.

# --- _alloc_boot_mem's arithmetic.

# `tr.one` for a call this file made, so the trace string names ITS calls too.

def Fld.of(n: String, s: U32, e: U32) -> Fld:
  Fld{n, s, e}

type Rgv is Data:
  Rgv{base: U32, off: U32, fs: List<&2, Fld>}

# THE SATURATION WALL, made explicit. `U32.shln` SATURATES TO 0 PAST 31, so
# `(1 << 56) - 1` is NOT `U32.sub(U32.shln(1, 56n), 1)` -- that is `0 - 1`, which
# wraps to 0xffffffff and is a 32-bit answer for a 56-bit mask. `nv.pw` is the
# only correct spelling: build the power of two by DOUBLING, which wraps the way
# a U32 is supposed to, and the width wall is then only ever a QUESTION about
# which fields are wider than 32 bits -- which `nv.wide` counts and `nv.wide_names`
# names, rather than something the arithmetic silently gets wrong.

# `ones(w)` for a width that FITS a U32 is `pw(w) - 1`, and `pw` doubles, so this
# is exact for w <= 32 and is the wall for w > 32 (where it saturates to
# 0xffffffff, which is the honest "does not fit" answer rather than a wrong one).

# `pte_covers = [1 << x for x in va_shifts][::-1]` -- and THIS IS THE 32-BIT WALL.
# `1 << 38`, `1 << 47` and `1 << 56` DO NOT FIT A U32: `nv.pw` wraps them to 0, so
# `covers[0]` and `covers[1]` read 0 for ver 3 and `covers[0]` reads 0 for ver 2.
# That is not a typo to be fixed -- `pte_covers[lv]` is INDEXED BY lv in
# nvdev.py:59 and `mm.pte_covers` in memory.py, and the two entries that do not
# fit are exactly the ones a U32 cannot hold. The rows `nv_covers_2/_3` print the
# wrapped list, `nv_cover_wide_*` counts how many entries wrapped, and the ORACLE
# prints both halves so the wall is a measurement and not an excuse.

# THE REGISTER TABLES. GENERATED -- see .agents/slop/nv_nvdev_gen.py, which
# reads the CPython oracle's output and refuses to run if a row is missing.
#
# 11 registers, 86 fields, and 10 of those fields are WIDER THAN 32 BITS. Those
# 10 are `address_sys` (46), `address_big_sys` (50), `address_small_sys` (46) on
# the ver-2 structs and `address` (40), `address_big` (44), `address_small` (40)
# on the ver-3 ones. `nv.ones` cannot build their mask and `nv.fenc` cannot place
# their value, so `mask`/`encode`/`decode` over any of them is THE WALL. See the
# WALLS section at the end; the count is gated as `nv_wide_*`.
#
# `nv.addr_*` IS 0 for all six MMU_VER structs, and that is not a transcription
# slip: those six entries in dev_mmu.py are `(None, None, {fields})`. They have
# NO register address, because nvdev.py never reads them -- :128 hands them to
# NVPageTableEntry, which uses them only for `.encode`/`.decode`/`.mask`. So
# "has no address" is a PROPERTY of the port, not a gap in it.

# `mask` (:27) as an OR-fold over the ORDERED fields. OR is commutative, so the
# fold's accumulator direction is not observable here -- unlike `encode`, whose
# order IS observable when two fields overlap (they do: `chip_id` spans
# `implementation` and `architecture`), which is why `decode` below rebuilds the
# order into a string instead.

# :30 -- one field's encode: `value << start`.

type Fld2 is Data:
  Fld2{n: String, fs: List<&2, Fld>}

# the `(start,end)` pairs in the SAME order -- the second transcription, so a
# wrong OFFSET is caught even where the NAME list is right.
# the WIDTHS, widest first, so a MAX row is a fold rather than a constant.

# :116 `(3, True) if architecture >= 0x1a else (2, False)`. ONE comparison
# drives BOTH halves, so a port that branches them separately can disagree with
# itself; `nv.mmuver` and `nv.fmcboot` both call `nv.is_v3`.

# :131 `vram_size = NV_PGC6_AON_SECURE_SCRATCH_GROUP_42.read() << 20` -- and
# `<< 20` ON A U32 IS THE 32-BIT WALL. MEASURED: raw 0xffff and raw 0xffffff
# BOTH give 4293918720 as the low word, and differ only in the high word (15 vs
# 4095). A U32 that carries only the low word reads a 4 GiB device as 64 KiB.
# The 64-bit `read()` itself is the seam; `nv.vram_hi` is what a U32 loses.

# the `i`th element of a U32 list. The list is `+`, so the walk may read it again
# after the head; the decrement is on the Nat fuel, never on the index.

# :59 `lv >= level_cnt - 3 and paddr % pte_covers[lv] == 0`. TWO SEPARATE THINGS
# live in that one line and each needs its own fixture:
#
#  * the `lv >= level_cnt - 3` BOUND, which is `lvmin` -- ver 2 answers 2 over five
#
# AND THE ORDER MATTERS: nvdev.py evaluates `lv >= level_cnt - 3` FIRST, so at
# `lv == level_cnt` the `and` short-circuits and `pte_covers[lv]` is NEVER
# evaluated -- which is why :59 does NOT raise at lv == level_cnt while
# `supports_huge_page` DOES. Measured: v2_l5 and v3_l6 answer ERR:IndexError for
# every paddr, and v2_l5's huge_lvmin is 2 so the bound IS satisfied. That means
# nvdev.py evaluates BOTH operands, and the IndexError is real behaviour the port
# must name rather than smooth over.

# `nv.huge_at` -- is the index in range. Separated from `pte_huge_ok` because the
# IndexError at lv == level_cnt is a property of the INDEX and not of the bound,
# and a row that cannot see it cannot report it.

# :58's `else True` is the TOP-LEVEL branch and it is the row that pins it: at and
# above `level_cnt - 1` EVERY entry is a page whatever the word says, and getting
# the comparison the wrong way round makes the top level a directory.

# "fits" is `sh <= 32`, and `sh` is read out of the shift list the same way every

# --- set_entry's FIELD NAMES and the two branch encodings. This is where a
# --- transposed `pcf`/`vol` or `pcf_small`/`no_ats` lands on a different field.

# :92-95 -- `self.mmio[addr // 4] = value` and `return self.mmio[addr // 4]`. The
# trace carries the WORD INDEX, not the byte address, because `addr // 4` is where
# a wrong division would show up and the index is what the device sees.

# :23 `write(_ini_val=0, kwargs)` -- `nvdev.wreg(base + off, _ini | encode(kw))`.

# :85-86 `for ip in [self.flcn, self.gsp]: ip.init_sw()` then the same for
# `init_hw()`. FLCN FIRST, and ALL FOUR init calls run before `__init__` clears
# `is_booting` (:83).

# :161-163 `include` is a flat overwrite into one dict, so the ORDER of the
# include calls DECIDES WHICH MODULE WINS A NAME. :101-103 is nv_ref, dev_fb,
# dev_gc6_island; `c` carries the position in that list, which is the value.

# :124,:127 -- dev_vm, then dev_mmu with the ARCH CHOSEN BY mmu_ver. `b` is the
# mmu_ver, so the trace says which of gh100/tu102 was loaded.

# :105-111 -- read WPR2, and ONLY IF it was nonzero: clear PCI_COMMAND, reset,
# sleep, set PCI_COMMAND. `time.sleep(0.1)` (:109) is a time gap and has no trace
# tag: it is the seam, and no tag claims to be it.

# :152,:155,:157 `_alloc_boot_mem`'s two branches. `sysmem` picks between
# `alloc_sysmem` -- which yields NO paddr and a driver-supplied sysaddr list -- and
# `palloc`, which yields a paddr, a vram view, and a sysaddr list COMPUTED at
# :157 as `bar_info(1)[0] + paddr + i * 0x1000`.

# :158 `if data is not None: view[:size] = data` -- the only write into the view,
# and it is LENGTH `size`, not the rounded `sz`.

# :121 `self.flcn.wait_for_reset()` -- the LAST thing _early_ip_init does.

# THE GATE. Every `py=` value below is a row the CPython oracle emitted by
# CALLING the real `NVReg` / `NVPageTableEntry` classes over the real
# `tinygrad/runtime/autogen/nv_regs/` tables. Nothing here is transcribed.
#
# The shape of a gate row in this file is four facts plus the answer as one
# string wherever a count would not do it:
#
#   * `nv_reg_*_names`  -- the field ORDER. `nv_reg_*_nf` is the COUNT, and the
#     count is CONSTANT over the whole suite: a transposition leaves it unchanged.
#     The names row is the one that moves.
#   * `nv_reg_*_ranges` -- the OFFSETS, in the same order. A second transcription
#     of the same table, so a wrong bit position is caught even where the names
#     are right.
#   * `nv_dec_*`         -- name AND decoded value together, which is the row a
#     shifted offset actually breaks.
#   * `nv_upd_*_w`       -- the read-modify-write RESULT, not its parts.
#
# The fixtures are NON-UNIFORM BY CONSTRUCTION, and this is measured rather than
# asserted: `NV_PMC_BOOT_42`'s five named fields have widths 4,4,4,4,6 and starts
# 8,12,16,20,24, so a fixture that sets one field to a constant cannot equal one
# that sets it to another. `NV_PMC_BOOT_0`'s are 4,4,1,4,5. There is no all-equal
# fixture in this file, because an all-equal fixture cannot detect order -- that
# was proven by mutation elsewhere in this project (six rows printing `1,1`, and a
# list reversal moving none of them).
# --- ONE def per register, so a row NAMES its register and a mutation that
# --- touches one register cannot move another's row.

# --- THE BIT CODEC: mask / encode / decode / update, over NON-UNIFORM fixtures.

# `covers` is a pure function of the shifts, so its invariant is a fact about the
# ladder: every `covers[i] * (covers[i-1] // covers[i])` EQUALS `covers[i-1]`.

# `is_page` for entry 2 as well as entry 0. In nvdev.py it depends on the stored
# word's bit 0, which is DEVICE state; with no word the port answers the branch
# (:58's `lv < level_cnt - 1`) and `nv.pte_ispage2` is that branch at entry 2.

# --- THE TRACE: refusals as TRUNCATED traces, and ORDER as a first-class fact.

# `nv.nat_str` -- a Nat as decimal text. `U32.show` answers a U32 and a page count
# is a Nat (it is `sz // 0x1000`, a length), so the two are not interchangeable and
# the conversion has to be explicit. Measured from the interpreter, not assumed.

# `nf` is `nat` seen as a number, for the `nv_reg_*_nf` rows.

# `with_base` (:18) -- base + self.base, same off, same field list.

# :20 `read` -- `self.nvdev.rreg(self.base + self.off)`. The pure half is the
# ADDRESS; the call itself is the seam and is `nv.rreg` below.

# :92-93 `wreg` -- `self.mmio[addr // 4] = value`. THE WORD INDEX IS `addr // 4`,
# not `addr`, and a register at 0xA00 is mmio element 0x280.

# `emit` -- ip.bend's own row printer, one `IO.print` for a whole list. A `do

# THE CHIP TABLES, :114-116. `chip_details` is `NV_PMC_BOOT_42.read_bitfields()`
# -- so the `architecture` here is BOOT_42's field, bits (24,29), SIX bits wide.
# NV_PMC_BOOT_0 has a field also called architecture-ish, `architecture_0` at
# (24,28), FIVE bits, and it is a DIFFERENT register read at a different offset
# (BOOT_0 is 0x0, BOOT_42 is 0xA00). The first draft of the oracle read BOOT_0's
# and every `>= 0x1a` verdict above 0x1f moved. That is why the row is `nv_arch_*`
# OFF BOOT_42 and the offset is a separate row, `nv_reg_boot42_off`.

# :105 `NV_PFB_PRI_MMU_WPR2_ADDR_HI.read() != 0` -- the WPR2-IS-UP test. The
# REGISTER lives in dev_fb (not dev_bus), and its single field `val` is bits
# 4:31, so `!= 0` is NOT the same test as `mask("val") != 0`: bits 0..3 are
# outside the field and a word of 0x8 reads as 0 here and as 8 raw.

# :131 `vram_size = NV_PGC6_AON_SECURE_SCRATCH_GROUP_42.read() << 20` -- the
# register is a RAW read (it has NO fields at all, `nv_mmcnt_scratch` is 0), and
# the `<< 20` is the 32-bit wall: see `nv_vram_lo`/`nv_vram_hi`.

# :112-113 -- chip_id is a RAW read of BOOT_0, chip_details a read of BOOT_42, and
# they are TWO DIFFERENT ADDRESSES (:112's off is 0, :113's is 0xA00). Swapping
# them is a chip that identifies as a different one.

# :106,:111 -- `write_config_flush(pci.PCI_COMMAND, read_config(pci.PCI_COMMAND, 2)
# & ~pci.PCI_COMMAND_MASTER, 2)` then the same with `|`. BOTH operands are 4
# (PCI_COMMAND == PCI_COMMAND_MASTER == 4), which makes the clear a no-op on the
# master bit and is itself worth a row.

# :133 -- `self.vram, self.mmio = self.pci_dev.map_bar(1),
# self.pci_dev.map_bar(0, fmt='I')`. BAR 1 THEN BAR 0, with a format on the second
# and not the first; `b` carries that.
# the high WORD is the 32-bit wall, stated. `bar1_hi` is 1 for every element --
# `bar_info(1)[0]` is 2^32, so `bar + paddr + i*0x1000` is a 33-bit value whose
# high word is 1 whatever the offset. The only thing that could make it 2 is a
# CARRY out of `paddr + i*0x1000`, and a U32 that already wrapped cannot be told
# from one that did not, so the carry is unrepresentable. Every paddr a page-table
# walk sees comes from `palloc` inside a vram window and so `paddr + sz < 2^32`;
# outside that range this UNDER-answers by one, and that is the wall, not a bug.

# THE TRACE. Every def below EITHER builds the argument of ONE call (above) OR
# records that call (here). There is no third kind, and the raise lives in the
# trace, so a refusal is a TRUNCATED trace and no step needs a guard of its own.
#

# `nv.chain` is the only sequencing device, and it is a list fold rather than a
# nest of `Bool.pick`s for a measured reason: `Bool.pick` CHOOSES an arm and
# `IP.Tr.emit` is pure, so a chain written as nested picks would work but a chain
# written as nested `match`es cannot -- a `match` may not scrutinise a computed
# value, and `Tr.emit(...)` is one. The fold states the ORDER in the literal.

# --- per-field rows. the order-inside-a-pair check, per site.
#
# `Se` is `(start, end)` as a VALUE rather than two lookups, and it exists for a
# linearity reason, not a taste one: a `String` in Bend 2 is consumed by its one
# use, so a helper that needed the field name twice to read two elements could
# not exist. One fold, one use of the name, both elements out.
type Se is Data:
  Se{s: U32, e: U32}

# the round trip, and it needs the all-ones WORD. Measured: the two naive probes
# are provably BLIND to a transposition, i.e. as gates they cannot fail --
#   getb(enc(1))       = 1 under (8,11) AND 1 under (11,8)
#   getb(enc(pw(w-1))) = 8 under (8,11) AND 0 under (11,8), and the expected
#                        pw(w-1) is 0 there too, because pw saturates to 0
# `nv.fenc(4294967295, s)` loses the top s bits, so `getb` of it is `ones(w)`
# whatever w is. That is the point: the round trip's expected value must come
# from CPython's `w`, and any probe whose expectation is derived from the SAME
# (s,e) is a tautology -- the port agreeing with itself.

# `t_end` -- the bare term that closes every `do IO<Unit>:` whose last statement

# `NVReg` (:12-31) as two records. `Fld` is one `(name, start, end)`; `Rgv` is a
# register's `(base, off, fields)`. `fs` is the ORDERED field list and its order
# IS the contract -- see the header.

# `encode` (:30) over `(name, value)` pairs in the register's own field order.
# :25 `self.write(self.read() & ~self.mask(*kwargs.keys()), kwargs)` -- the mask
# is over THE NAMES GIVEN. `nv.mask_named` used to answer `nv.mask(r)`, which masks
# EVERY field, and `~` of that clears every OTHER bit: with a four-bit
# `implementation` update on a word of all ones the ini came out 0xC00000FF, which
# ORACLE WAS RIGHT, and the row that caught it is `nv_upd_u1_ini`.

# `nv.has` -- is `nm` one of a field list's names. Fld2 is the name-plus-list
# record that a `match` scrutinee needs, since a match may not examine a call.

# `kv.stray` -- the kwargs names that are NOT fields of `r`. Python's `encode`
# raises KeyError on those (:30 does `self.fields[name][0]`). This answers the
# list so the gate can pin it EMPTY, and a non-empty answer IS that KeyError.
# Reported and gated, not raised: nvdev.py has no exceptions to port.

# the count of fields WIDER THAN 32 bits -- the WALL COUNT. Not zero for the
# MMU_VER structs, and every one of them is a `mask`/`encode` this file cannot do.

def emit(xs: List<&2, String>) -> IO(Unit): IO.print(String.join(xs, "\n"))

# The eleven `t_reg_*` groups were folded into `t_regs` by the ordering passes and
# then lost. They are restored here because ONE DEF PER REGISTER is the whole
# point of the register rows: a mutation that touches one register's field table
# must move that register's rows and no other.

# THE PER-VER-INDEPENDENT ROWS. `nv_pte_kind`, `nv_pte_aperture` and the level-0
# `addrkey` do not read `v` at all, so inside `t_sf_v` -- which runs for ver 2
# AND ver 3 -- each would print twice and a differ would see a duplicate. They
# are here, once, and `nv_sf_addrkey_2000` is labelled with the level it names.

def nv.rd(+r: Rgv) -> U32: 0

# :25 `update` -- READ THEN WRITE. `mask` is over the NAMES GIVEN, and
# `nv.mask_named` is the mask of THOSE fields; `nv.rd` is the word, so the written
# value is `(word & ~mask_of_these) | encode_of_these`. The OR is on the value,
# the AND is on the read, and swapping them is a silently wrong register write.

# `mask` restricted to a SUBSET -- :27's `mask(*names)`. The whole-register mask
# is the empty-subset case and `nv.mask` answers it.

def Kv.v(k: Kv) -> U32:
  match k:
    case Kv{n, +v}: v

# `kv.val` -- the value kwargs gives for a field name, 0 if it gives none. This is
# the U32 arm of Python's `self.fields[name][0]` at :30, and the walk is over the
# REGISTER's field order, which is what turns the overlapping-field case
# (`chip_id` over `implementation`+`architecture`) into a definite number instead
# of an order-dependent one.

# `decode` (:31) -- the ORDERED `name=value,...` string. This is the row that
# sees a transposed field, because it prints names AND bits together.

# `update` (:25) -- READ THEN WRITE, and the value is the ANSWER, not its parts.

# The `read()` answer `update` needs, INJECTED. :25 is
# `self.write(self.read() & ~self.mask(*kwargs.keys()), kwargs)`, and the read
# is device memory, so it is a parameter rather than a second trace call: one
# update is ONE write plus one read it already knows.

# :88-89 `fini` -- `for ip in [self.gsp, self.flcn]: ip.fini_hw()`, so GSP FIRST
# and FLCN SECOND. That is the REVERSE of `__init__`'s init order (:85-86 loop
# over [flcn, gsp]), and the reversal is the whole of the two lines.

# :72 `on_range_mapped` -- ONE register write of (1<<0)|(1<<1)|(1<<6)|(1<<31) =
# 0x80000003, through NV_VIRTUAL_FUNCTION_PRIV_MMU_INVALIDATE. Bit 31 is the top
# bit of the word, and that register's OWN field table names bits 0, 1, 6 and 31
# `all_va`, `all_pdb`, `sys_membar`, `trigger` -- so the write is expressed as
# four named fields, which is the only representation in which it is checkable.

# `fld_of` -- one field's start (which=0) or end (which=1) BY NAME. The name is
# the input, so a transposed NAME in the table moves this and nothing else.

# `arch_val` -- the ROUND TRIP: encode `architecture` into BOOT_42's word and read
# it back out of the `architecture` field. This is :113's `read_bitfields()` and
# it is a ROUND TRIP on purpose: an encode and a decode that share a wrong offset
# would cancel, so the row that matters is the WORD (`nv_encode_*`), and this one
# proves the port's decode agrees with its own encode at the field's own place.

# --- THE CHIP TABLES. Three architectures in the dict, and the `>= 0x1a` branch.

# `nv.cover_fits` -- does this level's page size fit a U32? `1 << 38`, `1 << 47`
#
# The check is on the SHIFT (`sh <= 32`), read from the REVERSED shift list, so it
# agrees with `nv.covers` by construction rather than by being a second ladder.

# `nv.revs` -- `va_shifts[::-1]` and NOTHING ELSE. `nv.rev.go` is the SAME fold with
# `pw_of` on each element, because it was written for `pte_covers`; reusing it here
# gave `shift_at(v, 0) == 2^47` instead of `47`, so `cover_fits` was the complement
# of the truth at EVERY level and the gate caught all fourteen. Two folds that
# differ only in a per-element map are two defs, not one parameter -- a Bool
# parameter would have been a runtime branch in a hot walk for nothing.

# `va_shifts` REVERSED, so index 0 is the largest shift and index n-1 the page

# `nv.pow_shifts` -- `[1 << x for x in va_shifts]` with NO `[::-1]`. It exists
# ONLY so the mutation "drop the reversal" has a real alternative to swap in; it
# has no caller, which is stated here rather than left to be discovered.

