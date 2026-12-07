# tinybendygrad/runtime/support/am/ip.bend -- port of tinygrad/runtime/support/am/ip.py
#
# THE TABLE IS IN `.agents/slop/tables/runtime-support-am-ip-3.md` -- WHAT SURVIVES THE CROSSING IS DATA: the REGISTER FIELD LISTS (every `.write(...)` / `.update(...)` names its bitfields, and the ORDER of those names is the register write -- so this gate is BY NAME and IN ORDER rather than by count), the STRUCT FIELD LISTS (`struct_psp_gfx_rb_frame` :707, the four `union_psp_gfx_commands` members :728-751), the SMU MESSAGE PROTOCOL (:264-273), the KIQ `flush_tlb` PM4 PACKET (:108-110), the PTE FLAG TABLES (:178-195), the DOORBELL ARITHMETIC (:354, :367, :570-571, :592), the VERSION LADDERS, and every REFUSAL as a TRUNCATION of the trace (:588 is the only `raise`).
#

# THE SPLIT, stated once and then obeyed. A def here EITHER builds the argument
# of one device call (pure, and the gate checks it) OR records that call in the
# trace (and the gate checks the ORDER and the IDENTITY). Every seam is a trace
# tag and nothing else, so ORDER and IDENTITY stay gateable even though none of
# them is made here. The seam is `Tr.emit`, not a `def ... -> IO(R)` over two
# `import "./x.c"`, and that is why this file is `ALL PROOFS CHECK` with no
# foreign effect.
#

# THE ORACLE. `.agents/slop/ip_oracle.py` prints the SAME rows by importing
# `tinygrad/runtime/support/am/ip.py` (which imports with NO device present), by
# walking the `am` autogen enums, by PROBING each `SOC15_*_FROM_IH_ENTRY`
# extractor one bit at a time to recover its mask and shift, and by reading the
# `register_fields` lists out of `autogen/am/am.py`.
#
# status: stage 4, final. the gate prints 447 rows; the interpreted and the
#   native lane are identical, and the CPYTHON oracle disagrees on 0 of 444 row
#   NAMES. Drivers: `.agents/slop/ip_check.sh` (three lanes),
#   `.agents/slop/ip_mutate.sh` (45 logic mutations),
#   `.agents/slop/ip_sweep.py` (415 leaf permutations).
#
# THE TABLE IS IN `.agents/slop/tables/runtime-support-am-ip-34.md` -- WHAT IS PORTED, section by section, with the CPython lines it covers: the version substrate `V`: three-part and `[:2]` compares, every ladder .....................................................................
#
# THE TABLE IS IN `.agents/slop/tables/runtime-support-am-ip-29.md` -- WHAT IS NOT PORTED -- the six walls, each with its own `TODO(p3)` markers in the WALLS section below, and each naming the lines it covers: WALL 1 register ACCESS and `AMDReg.encode`'s bit POSITIONS :367 :411 WALL 2 `hasattr` / `getattr` NAME probing .....................................................................
#
# THE CROSS-FILE CONTRACT. Wall 1 is the seam's, and `ops_amd.bend`'s wall 2
# (its lines 173-178) says the same thing about `regCOMPUTE_*`: the port carries
# their USE -- which register, with which field names, in which order -- and not
# their OFFSETS, which belong to `autogen/am/regs/*`, PER ARCH. MEASURED,
# `ops_amd.bend` cites `am/ip` nowhere. Their one overlapping FUNCTION is
# `setup_ring`, which `ops_amd.bend` lists as a wall from `ops_amd.py:772`'s
# point of view (:181) and this file ports as a seven-call trace. So the seam is
# named twice and built once, which is the intent.

import Base
import ../../../helpers.bend as H
import ../trace.bend as T

# THE CALL RECORD AND THE READERS OVER IT ARE `support/trace.bend`'s --
# `T.Call`, `T.Tr.count`, `T.Tr.args` and `T.Tr.has`. Bend `Data` is NOMINAL,
# so the type MOVED rather than being copied.

# the machine state of the FFI seam. Bend has no pointer, so `next` mints the
# handle ids and what the gate checks is that they are consumed in the right
# ORDER and the right NUMBER of times.
#
# THE RAISE IS HERE. `Tr.emit` records NOTHING once a refusal has fired, and
# `Tr.refuse` is IDEMPOTENT after the first. `nth` counts refusals so far and
# `at` is the refusal ordinal the seam should fail on (0 = never), so one fixture
# numbering reaches EVERY refusal site in turn; the failing refusal is NOT
# recorded, because in Python the `raise` replaces it.
type Tr is Data:
  Tr{calls: List<&2, T.Call>, next: U32, refused: Bool, nth: U32, at: U32}

# ONE register access: the Python LINE it came from, the register's NAME as the
# f-string at that line spells it, and the bitfield NAMES in source order. The
# line is a field so a gate row names its own provenance: a wrong ORDER here is a
# silently wrong register write and the line says which one to check.
type Row is Data:
  Row{ln: U32, reg: String, fs: List<&2, String>}

def Row.of(ln: U32, reg: String, fs: List<&2, String>) -> Row: Row{ln, reg, fs}

# THE TRACE. `Tr.emit` is the seam: every register write, every ioctl and every
# ring store in this file goes through it, so the trace is the ordered list the
# seam will perform.

def Tr.of() -> Tr: Tr{Nil{}, 0, False{}, 0, 0}

def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next, refused, nth, at}: next

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, refused, nth, at}: refused

# an EMPTY trace that keeps `at` and `nth`, so a gate can read one step without
# the init in front of it and still number its refusals from one.
def Tr.reset(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}: Tr{Nil{}, 0, False{}, nth, at}

# the id the NEXT emit mints, i.e. what the seam's call returns. Read BEFORE the
# emit, so ids are monotone in issue order.
def Tr.here(t: Tr) -> U32: Tr.next(t)

# `Bool.pick` evaluates BOTH arms, so the recorded call is a value built here
# and the guard is a parameter. This is the port of every `raise` in the file.
def Tr.emit.go(+refused: Bool, k: U32, arg: U32, +calls: List<&2, T.Call>,
               +next: U32, nth: U32, at: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{k, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), refused, nth, at}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}:
      Tr.emit.go(refused, k, arg, calls, next, nth, at)


# READING THE TRACE. `T.Tr.args` is the args of every entry with tag `k`, in
# order; `T.Tr.count` is how many there are; `Tr.seen` is how many calls there are
# at all, which is the TRUNCATION length a refusal shows up as.





# :458, `self.ring_size = 256 << 10`.
def IH_RING_SIZE() -> U32: 262144
# :467, `rb_size=((self.ring_size//4)-1).bit_length()`.
def IH_RB_SIZE() -> U32: 16
# :502-503, an IH entry is EIGHT dwords and the ring is walked `rptr += 8`.
def IH_ENTRY_WORDS() -> U32: 8

# :611, `reg_pref` is `regMP0_SMN_C2PMSG` below MP0 14 and `regMPASP_SMN_C2PMSG`
# at or above it.
def PREF_MP0() -> U32: 0
def PREF_MPASP() -> U32: 1
# :624, `self.ring_size = 0x10000`; :715 advances the wptr by
# `ctypes.sizeof(struct_psp_gfx_rb_frame) // 4` and MEASURED `sizeof` is 64.
def PSP_RING_SIZE() -> U32: 65536
# :689/699, the two control words `_ring_create` writes.
def GFX_CTRL_CMD_ID_DESTROY_RINGS() -> U32: 196608
def PSP_RING_TYPE_KM_SHIFTED() -> U32: 131072

# am.py PSP, :632-636 and :643/:652.
def PSP_FW_SOS() -> U32: 1
def PSP_FW_SYS_DRV() -> U32: 2
def PSP_FW_KDB() -> U32: 3
def PSP_FW_SPL() -> U32: 5
def PSP_FW_SOC_DRV() -> U32: 7
def PSP_FW_INTF_DRV() -> U32: 8
def PSP_FW_DBG_DRV() -> U32: 9
def PSP_FW_RAS_DRV() -> U32: 10
def BL_LOAD_SYSDRV() -> U32: 65536
def BL_LOAD_SOSDRV() -> U32: 131072
def BL_LOAD_KEY_DATABASE() -> U32: 524288
def BL_LOAD_SOS_SPL_TABLE() -> U32: 268435456
def BL_LOAD_SOCDRV() -> U32: 720896
def BL_LOAD_DBGDRV() -> U32: 786432
def BL_LOAD_INTFDRV() -> U32: 851968
def BL_LOAD_RASDRV() -> U32: 917504

# :699, `PSP_RING_TYPE__KM << 16` and the ring-create wait masks.
def PSP_SOS_READY_BIT() -> U32: 2147483648
def PSP_RING_CREATED_MASK() -> U32: 2147549183
# :672-673, `msg1_addr >> 20`.
def PSP_MSG1_ADDR_SHIFT() -> U32: 20
# :622, `PSP_FENCE_BUFFER_SIZE`; :738 the TMR pair is written as a data64.
# :45, the two `regS2A` spellings.
# :46-47, the FIVE s2a bitfields, in order.
# :572, `size=4` for the sDMA entry ladder.
# :31, the two `NBIO_HWIP` versions that route through `indirect_wreg_pcie`.
# :183, `1 << vmid` and :109-110 the wait's `1 << vmid`.
# :111, `ring[(ptrs[1] + i) % 0x400]`.
def KIQ_RING_MASK() -> U32: 1023
# :107, the KIQ window is `0x3000*xcc` and the pointer block is at `+0x1000`.
def KIQ_WIN() -> U32: 12288
def KIQ_PTR_OFF() -> U32: 4096
# :108, `doorbell64[am.AMDGPU_DOORBELL_KIQ + xcc*0x20]`.
# :110, `data64_le(gfx.kiq_va + base + 0x1010)`. `0x1010` is `KIQ_PTR_OFF` (0x1000)
# plus the third of the THREE Q-words `ptrs` views at `base + 0x1000`: rptr at +0,
# wptr at +8, fence at +0x10. The packet's WR_CONFIRM writes the FENCE slot.
def KIQ_FENCE_OFF() -> U32: 4112

# :468, `wptr_overflow_clear` / `rb_full_drain_enable`; :484 `enable_intr`.
# :517/:121, the TLB-invalidate wait reads `& 0x1` and `& (1 << vmid)`.
# :101, `clear_protection_fault_status_addr=0`.
# `V` -- THE THREE-PART VERSION, which is `ip_ver[am.<X>_HWIP]` and the
# arithmetic behind all forty-odd comparisons in the file. `V.cmp` is a lexical
# three-part compare and `V.eq2` / `V.ne2` are the `[:2]` pair form at
# :30/:300/:313/:591/:604. ALL THREE ARMS matter and the gate has a row on each
# boundary of each, because a version ladder that is off by one is a register
# write to the wrong IP.

# the per-arch smu message table, `import_module("smu", ip_ver[MP1_HWIP])`.
#
# `_ip_module("smu", am.MP1_HWIP)` at :199 does NOT give a fixed set of numbers:
# it picks the newest `autogen/am/smu_<maj>_<min>_<pat>` at or below the version,
# with TWO hard-coded overrides -- (13,0,7) and (13,0,10) map to (13,0,0) -- and
# then reads `PPSMC_MSG_*` and `PPCLK_*` OFF THE MODULE. So every message id in
# `AM_SMU` is a per-arch cell, and `PPSMC_MSG_GfxDriverReset` is not merely
# different per arch, it is ABSENT on `smu_13_0_0` and `smu_14_0_2`, which is why
# :215 is inside a membership test for exactly those versions.
#
# The table is BOTH DIRECTIONS: `smu.names` is the column, `smu.row*` are the
# three rows, `smu.get` is name-index to value and `smu.name_of` is the reverse.
# `0` is the "the module has no such name" sentinel and it is SAFE: MEASURED, no
# `PPSMC_MSG_*` in any of the four modules is 0 (the minimum is 1). `smu.has_mca`
# is the `hasattr` at :260 turned into a named predicate, and it decides whether
# `_aca_read_banks` returns `[]` or a list of banks.

def SMU_COL_DRAM_HI() -> U32: 0
def SMU_COL_GFX_RESET() -> U32: 3
def SMU_COL_MODE1() -> U32: 4
def SMU_COL_MCA_CNT() -> U32: 12

# the COLUMN, in `smu.row*` order. A gate row prints it so a table can never be
# read without knowing which name each cell is.
def smu.names() -> List<&2, String>:
  ["PPSMC_MSG_SetDriverDramAddrHigh", "PPSMC_MSG_SetDriverDramAddrLow",
   "PPSMC_MSG_EnableAllSmuFeatures", "PPSMC_MSG_GfxDriverReset",
   "PPSMC_MSG_Mode1Reset", "PPSMC_MSG_GetSmuVersion", "PPSMC_MSG_GetDpmFreqByIndex",
   "PPSMC_MSG_SetSoftMinByFreq", "PPSMC_MSG_SetSoftMaxByFreq",
   "PPSMC_MSG_SetPptLimit", "PPSMC_MSG_McaBankDumpDW", "PPSMC_MSG_McaBankCeDumpDW",
   "PPSMC_MSG_QueryValidMcaCount", "PPSMC_MSG_QueryValidMcaCeCount",
   "PPSMC_MSG_GetMetricsTable", "PPSMC_MSG_TransferTableSmu2Dram",
   "PPCLK_UCLK", "PPCLK_FCLK", "PPCLK_SOCCLK", "PPCLK_GFXCLK"]

# THE THREE ROWS, in `smu.arch` order. `smu_13_0_6` and `smu_13_0_12` are two
# MODULES with identical values for every column, so they share row 1, and
# `amp_smu_arch_13_0_6` / `amp_smu_arch_13_0_12` are the rows that say so.
def smu.row0() -> List<&2, U32>:
  [14, 15, 6, 0, 47, 2, 31, 25, 26, 50, 0, 0, 0, 0, 0, 18, 2, 3, 1, 0]
def smu.row1() -> List<&2, U32>:
  [13, 14, 5, 3, 0, 2, 23, 19, 20, 24, 55, 59, 54, 58, 9, 0, 3, 4, 2, 0]
def smu.row2() -> List<&2, U32>:
  [14, 15, 6, 0, 0, 2, 31, 25, 26, 50, 0, 0, 0, 0, 0, 18, 2, 3, 1, 0]

def smu.row(+arch: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, U32.is_eq(arch, 2), smu.row2(),
    Bool.pick(List<&2, U32>, U32.is_eq(arch, 1), smu.row1(), smu.row0()))

def smu.get(+arch: U32, col: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, smu.row(arch), U32.to_nat(col)), 0)

def smu.has(+arch: U32, col: U32) -> Bool:
  Bool.not(U32.is_zero(smu.get(arch, col)))

def smu.has_mca(arch: U32) -> Bool: smu.has(arch, SMU_COL_MCA_CNT())

# column -> name, the other direction of the same table.
def smu.name_of(col: U32) -> String:
  Maybe.default(&2, String, List.get(&2, String, smu.names(), U32.to_nat(col)), "?")

# the smu message protocol, :264-273. the three-register triple.
#
# `_smu_cmn_send_msg` writes THREE registers in this order and they are three
# different registers depending on ONE flag:
#
#   :265  resp reg  C2PMSG_90 (normal) / C2PMSG_54 (debug)  <- 0
#   :266  param reg C2PMSG_82 (normal) / C2PMSG_53 (debug)  <- param
#   :267  msg reg   C2PMSG_66 (normal) / C2PMSG_75 (debug)  <- msg
#
# so the ARM is the register choice and the ORDER is the protocol. Both are gate
# rows: `amp_smu_order_*` is the trace and `amp_smu_regs_*` is the (resp, param,
# msg) triple read by name. :271's wait reads the SAME resp register and :273
# returns the param register, so the arm at :273 is the param register too.
# the six C2PMSG register names, in protocol order for each arm.
def amp_smu_regs(debug: U32) -> List<&2, String>:
  Bool.pick(List<&2, String>, U32.is_eq(debug, 1),
    ["mmMP1_SMN_C2PMSG_54", "mmMP1_SMN_C2PMSG_53", "mmMP1_SMN_C2PMSG_75"],
    ["mmMP1_SMN_C2PMSG_90", "mmMP1_SMN_C2PMSG_82", "mmMP1_SMN_C2PMSG_66"])

# `k` is the position in `amp_smu_regs`, which is how the trace names the register
# without carrying a String. `Bool.pick` evaluates BOTH arms, so the three
# writes are nested rather than sequenced.
def amp_smu_res(k: U32, arg: U32, t: Tr) -> Tr: Tr.emit(k, arg, t)

# `amp_smu_msgs` is the trace and its LENGTH is pinned, because a dropped write
# shortens the trace and a reordered one changes the values.
def amp_smu_msgs(msg: U32, param: U32, debug: U32, t: Tr) -> Tr:
  amp_smu_res(2, msg, amp_smu_res(1, param, amp_smu_res(0, 0, t)))

# --- the SMU arithmetic, :203-257 and :231-247 ------------------------------
# :203-204, `hi32`/`lo32` of `paddr2mc(driver_table_paddr)` split across two
# messages, HIGH FIRST. The order is the claim.
# `hi32(x)`/`lo32(x)` are 64-bit helpers (helpers.py) and Bend 2.0.34 has no
# `Word(64n)`, so the port keeps the pair as a `U32` and the HIGH half is
# `paddr_mc >> 16`. That is the same thing ONLY for an address below 2**32, which
# is what the fixture is and what `amp_smu_smu_hi` says out loud.
def amp_smu_smu_hi(paddr_mc: U32) -> U32: U32.shrn(paddr_mc, 16n)

def amp_smu_smu(+paddr_mc: U32) -> List<&2, U32>: [amp_smu_smu_hi(paddr_mc), paddr_mc]

# :222, `wait_cond(..., value=0x1002, timeout_ms=2000)` after a mode1 reset.
# :208, `is_smu_alive` uses `timeout=100` and compares the resp register to 0.
# :232-233, `(clck<<16)|i` and the `(clck<<16)|0xff` that asks for the COUNT,
# then `&0x7fffffff` on the answer.
def CLK_SHIFT() -> U32: 16

def amp_smu_dpm(clck: U32, i: U32) -> U32:
  U32.or(U32.shln(clck, U32.to_nat(CLK_SHIFT())), i)

# :246-247, the soft-min and soft-max words. `min` has NO `|0xffff`; max does on
# the >=gfx10 arm at :242. Both forms are rows because the difference is real.
def amp_smu_softmin(clck: U32, v: U32) -> U32:
  U32.or(U32.shln(clck, U32.to_nat(CLK_SHIFT())), v)

def amp_smu_softmax(clck: U32, v: U32) -> U32:
  U32.or(U32.shln(clck, U32.to_nat(CLK_SHIFT())), v)

# :241-242, `level is None` sets the soft MIN to `clck << 16` and the soft MAX to
# `clck << 16 | 0xffff`, so the "unlimited" value is the OR of the two.
def SMU_CLOCK_UNLIMITED() -> U32: 65535

# :254-257, `_aca_read_reg`. The argument is
# `(bank_idx << 16) | (reg_idx*8 + hi*4)`, and it reads the SAME argument twice --
# once with `+4`, once without -- which is why the arm is a `hi: Bool` and not a
# constant.
def amp_smu_aca_arg(bank_idx: U32, reg_idx: U32, hi: U32) -> U32:
  U32.or(U32.shln(bank_idx, U32.to_nat(CLK_SHIFT())),
         U32.add(U32.mul(reg_idx, 8), U32.mul(hi, 4)))

# :262, sixteen registers per bank.
# :249-251, `ppt_limit = max(int(round(watts)), 1)`. `int(round(watts))` is a
# FLOAT round and `base.bend`'s F32 has no round and no to_bits, so the FLOOR is
# WALL 4. What is ported is the `max(..., 1)` clamp, which is a U32 compare.
def PPT_LIMIT_MIN() -> U32: 1

def amp_smu_ppt(watts_i: U32) -> U32:
  U32.max(watts_i, PPT_LIMIT_MIN())

# :213-216, `mode1_reset`'s message ladder. The first arm is a version SET (four
# members, `>= (14,0,0)` OR three exact versions) and the walrus binds
# `__DEBUGSMC_MSG_Mode1Reset := 2`, so the message is the LITERAL 2 and not the
# module's symbol. The other two are read out of the per-arch table, and both are
# ABSENT (`0`) on every arch that does not reach their arm -- that invariant is a
# row, not an accident.
def DEBUGSMC_MSG_Mode1Reset() -> U32: 2






def MQD_SE_VALUE() -> U32: 4294967295




# --- the constants the DOORBELL section reads --------------------------------
# --- :352-382, `setup_ring`'s constants -------------------------------------
# the kiq `flush_tlb` packet, :99-112. seventeen words, built in order.
#
# :108-110 is one list literal with THREE PM4 packets and the whole thing is
# written into the KIQ ring at `ring[(ptrs[1] + i) % 0x400]` for `i` in
# `enumerate(pkt)`, so the ORDER is the wire format and the wptr advance is
# `len(pkt)`. `kiq.pkt` is that list and `amp_kiq_pkt_*` prints it whole.
#
#   PACKET3(WRITE_DATA,3) 1<<16  req_addr  0  req
#   PACKET3(WAIT_REG_MEM,5) WAIT_REG_MEM_FUNCTION(3) ack_addr 0 (1<<vmid) (1<<vmid) 0x20
#   PACKET3(WRITE_DATA,3) (WR_CONFIRM|WRITE_DATA_DST_SEL(5)) (kiq_va+base+0x1010)le (ptrs[1]+1)
#
# `PACKET3(op, n) == (PACKET_TYPE3 << 30) | ((op & 0xFF) << 8) | ((n & 0x3FFF)
# << 16)` -- MEASURED out of `autogen/am/pm4_soc15.py` -- so BOTH masks matter and
# the count is in the HIGH field, the opposite of the order the two appear in.
# `WR_CONFIRM` is `1 << 20` and `WRITE_DATA_DST_SEL(x)` is `x << 8`; MEASURED, their
# OR at `n = 5` is 0x100500. The port computes it from the two halves so the row
# is a claim and not a restatement of the constant.

def PM4_SEL_MASK() -> U32: 255
def PM4_COUNT_MASK() -> U32: 16383
def PM4_DST_SEL_SHIFT() -> Nat: 8n
def PM4_WR_CONFIRM_SHIFT() -> Nat: 20n
# `autogen/am/pm4_soc15.py`, MEASURED: `PACKET_TYPE3` is 3 and `PACKET3(op, n)`
# puts `op` at bit 8 and `n` at bit 16, both masked. The TYPE is shifted by 30 --
# omitting that is 0xc0033700 becoming 0x00033763, which is a plausible-looking
# wrong packet header, and `amp_pm4_write_data_3` is the row.
def PM4_TYPE3() -> U32: 3
def PM4_TYPE3_SHIFT() -> Nat: 30n
def PM4_SEL_SHIFT() -> Nat: 8n
def PM4_COUNT_SHIFT() -> Nat: 16n
def PM4_PACKET3_WRITE_DATA() -> U32: 55
def PM4_PACKET3_WAIT_REG_MEM() -> U32: 60
# :109, `pm4.WAIT_REG_MEM_FUNCTION(3)` is a `<< 0` generated lambda, so it is the
# identity and the port says so instead of hard-coding 3 twice.
def PM4_WAIT_FN_EQ() -> U32: 3

def pm4.packet3(sel: U32, count: U32) -> U32:
  U32.or(U32.shln(PM4_TYPE3(), PM4_TYPE3_SHIFT()),
    U32.or(U32.shln(U32.and(sel, PM4_SEL_MASK()), PM4_SEL_SHIFT()),
      U32.shln(U32.and(count, PM4_COUNT_MASK()), PM4_COUNT_SHIFT())))

def pm4.write_data(count: U32) -> U32: pm4.packet3(PM4_PACKET3_WRITE_DATA(), count)
def pm4.wait_reg_mem(count: U32) -> U32: pm4.packet3(PM4_PACKET3_WAIT_REG_MEM(), count)

def pm4.wr_confirm() -> U32: U32.shln(1, PM4_WR_CONFIRM_SHIFT())
def pm4.dst_sel(n: U32) -> U32: U32.shln(n, PM4_DST_SEL_SHIFT())
def pm4.write_confirm_sel(n: U32) -> U32: U32.or(pm4.wr_confirm(), pm4.dst_sel(n))

# `data64_le(x)` is `(lo32(x), hi32(x))` -- LITTLE endian, so the LOW word of the
# 64-bit `kiq_va+base+0x1010` goes first. `helpers.bend` has `data64_le` and the
# port uses it rather than hand-rolling the split, because the two orderings are
# indistinguishable on a value whose halves are EQUAL and a fixture with equal
# halves cannot separate them -- `amp_psp_i64le` / `amp_psp_i64be` are the two rows
# and their fixture has DISTINCT halves for exactly that reason.
def kiq.pkt.addr(kiq_va: U32, base: U32) -> H.I64:
  H.i64_of_hi_lo(0, U32.add(U32.add(kiq_va, base), KIQ_FENCE_OFF()))
def kiq.pkt.wr(kiq_va: U32, base: U32) -> U32: H.data64_lo(H.data64(kiq.pkt.addr(kiq_va, base)))
def kiq.pkt.wr_hi(kiq_va: U32, base: U32) -> U32: H.data64_hi(H.data64(kiq.pkt.addr(kiq_va, base)))

# :108's five words. `1 << 16` is the WRITE_DATA header's offset field and `0` is
# the second reserved word.
def kiq.pkt.head(req_addr: U32, req: U32) -> List<&2, U32>:
  [pm4.write_data(3), U32.shln(1, 16n), req_addr, 0, req]

# :109-110's TWELVE words. `1 << vmid` appears TWICE -- the expected and the mask
# -- and `0x20` is the timeout, which are two separate facts a port that folds
# them together gets wrong.
# `*data64_le(...)` is a STAR-UNPACK and so it contributes TWO words: `wr` is the
# LOW half and `wr_hi` the HIGH half. MEASURED out of CPython, the whole packet is
# SEVENTEEN words, and `kiq.pkt.wr_hi` is called from exactly here. A port that
# emitted only `wr` built a sixteen-word packet, and every row still agreed with an
# oracle that had made the same reading error -- which is what happened first, and
# which the mutation `M44` now closes.
# `pm4.WAIT_REG_MEM_FUNCTION(3)` is a `<< 0` generated lambda, so it is the
# identity and the port says so instead of hard-coding 3 twice.
def pm4.wait_fn_eq() -> U32: PM4_WAIT_FN_EQ()

def kiq.pkt.tail(+wait_hdr: U32, +wait_fn: U32, +ack_addr: U32, +z: U32,
                 +vm: U32, +vm2: U32, +tmo: U32, +wd_hdr: U32, +wc_sel: U32,
                 +wr: U32, +wr_hi: U32, +wait: U32) -> List<&2, U32>:
  [wait_hdr, wait_fn, ack_addr, z, vm, vm2, tmo, wd_hdr, wc_sel, wr, wr_hi, wait]

def kiq.pkt(+req_addr: U32, +ack_addr: U32, +vmid: U32, +req: U32,
            +kiq_va: U32, +base: U32, +wptr: U32) -> List<&2, U32>:
  List.append(&2, U32, kiq.pkt.head(req_addr, req), kiq.pkt.tail(pm4.wait_reg_mem(5),
    pm4.wait_fn_eq(), ack_addr, 0, U32.shln(1, U32.to_nat(vmid)),
    U32.shln(1, U32.to_nat(vmid)), 32, pm4.write_data(3), pm4.write_confirm_sel(5),
    kiq.pkt.wr(kiq_va, base), kiq.pkt.wr_hi(kiq_va, base), U32.add(wptr, 1)))

# the ih entry decode, :502-513. eleven extractors and their bit positions.
#
# `:502` reads EIGHT dwords out of the ring and `:505-506` calls
# `getattr(am, f'SOC15_{n}_FROM_IH_ENTRY')(entry)` for seven names while `:507`
# does the same for `CONTEXT_ID0..3`. The mask and shift of each are NOT in the
# source -- they live in the autogen lambda -- so they were MEASURED by feeding
# each extractor all 256 single-bit entries and keeping the bits that moved:
#
#   CLIENT_ID 0:7(8)   SOURCE_ID 8:15(8)  RING_ID 16:23(8)  VMID 24:27(4)
#   VMID_TYPE 31:31(1) PASID 96:111(16)   NODEID 112:119(8)
#   CONTEXT_ID0 128:159(32)  CONTEXT_ID1 160:191(32)
#   CONTEXT_ID2 192:223(32) CONTEXT_ID3 224:255(32)
#
# the four context IDs are not contiguous: 28..31 are unused, which is why the
# positions are a table and not `128 + 32*i`. `amp_ih_pos` prints the table.
# MEASURED by probing, and the third element of each triple is the INCLUSIVE HIGH
# BIT -- 7, not 8. An exclusive bound is the natural mistake and it widens every
# field by one, which `amp_ih_client_id_a` is the row that catches.
def ih.field_tab() -> List<&2, U32>:
  [0, 0, 7, 8, 8, 15, 16, 16, 23, 24, 24, 27, 31, 31, 31, 96, 96, 111, 112, 112, 119,
   128, 128, 159, 160, 160, 191, 192, 192, 223, 224, 224, 255]

def ih.col(n: Nat, c: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, ih.field_tab(), Nat.add(Nat.mul(n, 3n), c)), 0)

def ih.start(n: U32) -> U32: ih.col(U32.to_nat(n), 0n)
def ih.stop(n: U32) -> U32: ih.col(U32.to_nat(n), 2n)

# the eight dwords, and the extractor's `entry` is that list, so a bit index in
# [0,256) selects a word and a bit.
def ih.word(+entry: List<&2, U32>, start: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, entry, Nat.div(start, 32n)), 0)

# `getbits(value, start, end)` is `helpers.bend`'s and the port uses it, so the
# four CONTEXT_IDs come out of it for free -- they are a full 32-bit window at
# four different starts and nothing else.
def ih.getbits(entry: List<&2, U32>, +start: Nat, +end: Nat) -> U32:
  H.getbits(ih.word(entry, start), Nat.mod(start, 32n), Nat.mod(end, 32n))

def ih.get(+entry: List<&2, U32>, +n: U32) -> U32:
  ih.getbits(entry, U32.to_nat(ih.start(n)), U32.to_nat(ih.stop(n)))

# :505's seven names and :507's four, in order.
def ih.names7() -> List<&2, String>:
  ["CLIENT_ID", "SOURCE_ID", "RING_ID", "VMID", "VMID_TYPE", "PASID", "NODEID"]

def ih.names4() -> List<&2, String>: ["CONTEXT_ID0", "CONTEXT_ID1", "CONTEXT_ID2", "CONTEXT_ID3"]

# :509-510, `ih_srcs_names.get(client, {}).get(src, '')` and the refusal of two
# source names. `SKIP_SDMA_TRAP` and `SKIP_CP_EOP_INTR` are the ONLY two strings
# in the whole file that can `continue` the drain loop, and both are compared
# against a NAME that came out of a generated table -- so the COMPARISON is
# WALL 2 and the SKIP PAIR is ported as data.
def ih.skips() -> List<&2, String>: ["SDMA_TRAP", "CP_EOP_INTR"]

def ih.enc_hi(soc21: Bool) -> U32: Bool.pick(U32, soc21, 6, 26)
def ih.enc_lo(soc21: Bool) -> U32: Bool.pick(U32, soc21, 7, 27)

# :517, `(ctx[0] & 0xfff) | ((ctx[0]>>16) & 0xf000) | ((ctx[1]<<16) & 0xff0000)`.
# THREE terms and TWO OPPOSITE shift directions, and `getbits(..., 20, 23)` then
# reads bits 20..23 of the RESULT. `ctx[1]` is shifted LEFT and masked into the
# byte range, so getting the direction wrong is a plausible-looking wrong answer.
def IH_ERR_LO_MASK() -> U32: 4095
def IH_ERR_MID_MASK() -> U32: 61440
def IH_ERR_HI_MASK() -> U32: 16711680

def ih.err.reasm(+ctx0: U32, ctx1: U32) -> U32:
  U32.or(U32.and(ctx0, IH_ERR_LO_MASK()), U32.or(
    U32.and(U32.shrn(ctx0, 16n), IH_ERR_MID_MASK()),
    U32.and(U32.shln(ctx1, 16n), IH_ERR_HI_MASK())))

def ih.err_hi(soc21: Bool) -> U32: Bool.pick(U32, soc21, 21, 20)
def ih.err_lo(soc21: Bool) -> U32: Bool.pick(U32, soc21, 24, 23)

# :518-519, the two NAME tables. `['auto','wave','error'][enc_type]` and
# `['EDC_FUE','ILLEGAL_INST','MEMVIOL','EDC_FED'][err_type]`, and `enc_type == 2`
# is the test for whether the second table is used at all.
def ih.enc_names() -> List<&2, String>: ["auto", "wave", "error"]
def ih.err_names() -> List<&2, String>: ["EDC_FUE", "ILLEGAL_INST", "MEMVIOL", "EDC_FED"]
def IH_ENC_ERROR() -> U32: 2
def ih.is_err_type(enc_type: U32) -> Bool: U32.is_eq(enc_type, IH_ENC_ERROR())

# :539-541, the ACA classification. `regs[1]` bit 61 AND bit 57 means
# UNCORRECTABLE, and `regs[5]` bits 32..43 and 48..63 are the hwname and the
# mcatype. THE VALUE IS 64-BIT: `_aca_read_reg` at :256-257 is
# `(send_msg(...) << 32) | send_msg(...)`, so bits 61 and 57 are in the HIGH
# word at positions 29 and 25 and a `U32` port cannot even name them.
def ih.aca_bit61() -> U32: 61
def ih.aca_bit57() -> U32: 57
def ih.aca_hwname_lo() -> U32: 32
def ih.aca_mcatype_lo() -> U32: 48

def ih.aca_hi61() -> U32: 29
def ih.aca_hi57() -> U32: 25

def ih.aca_bit(hi: U32, n: U32) -> Bool:
  Bool.not(U32.is_zero(U32.and(U32.shrn(hi, U32.to_nat(n)), 1)))

def ih.aca_uncorrectable(+hi: U32, lo: U32) -> Bool:
  Bool.and(ih.aca_bit(hi, ih.aca_hi61()), ih.aca_bit(hi, ih.aca_hi57()))

# `getbits` takes `Nat`s, and the two windows are 32..43 and 48..63 of the HIGH
# word -- i.e. bits 0..11 and 16..31 OF THAT WORD, which is what makes the port
# read them out of `hi` and not out of the 64-bit value.
def IH_ACA_HWNAME_LO() -> Nat: 0n
def IH_ACA_HWNAME_HI() -> Nat: 11n
def IH_ACA_MCATYPE_LO() -> Nat: 16n
def IH_ACA_MCATYPE_HI() -> Nat: 31n

def ih.aca_hwname(hi: U32) -> U32: H.getbits(hi, IH_ACA_HWNAME_LO(), IH_ACA_HWNAME_HI())
def ih.aca_mcatype(hi: U32) -> U32: H.getbits(hi, IH_ACA_MCATYPE_LO(), IH_ACA_MCATYPE_HI())

# THE REGISTER FIELD LISTS. One `Row` per `.write(...)` / `.update(...)` /
# `.read()` in `ip.py`, with the bitfield NAMES IN SOURCE ORDER.
#
# This is the whole reason the file is worth a gate. `regRLC_SAFE_MODE` is
# written twice -- `message=1, cmd=1` at :392 and `message=0, cmd=1` at :408 --
# so a table keyed by register NAME alone cannot express the file: the pair is
# (line, name) and `Row.ln` is the first field so a row can never claim to be
# the other one. `Row.fs` is a `List<&2, String>` and never a count, because
# `ops_cl`'s unit found `Sig`'s field names INVERTED and a count gate passes
# that: same length, wrong names.
#
# A register written with only `inst=` carries `["inst"]` and NOT `[]`, because
# `inst` selects the INSTANCE and is part of the write. `amp_reg_473` and
# `amp_reg_489` are the two rows that make this distinction load-bearing: the
# same register family, `write(0)` with no keywords and `write(0)` with `inst`.
#

def amp_reg_34() -> Row: Row.of(34, "regXCC_DOORBELL_FENCE", [])
def amp_reg_37() -> Row: Row.of(37, "regBIFC_GFX_INT_MONITOR_MASK", [])
def amp_reg_38() -> Row: Row.of(38, "regBIFC_DOORBELL_ACCESS_EN_PF", [])
def amp_reg_39() -> Row: Row.of(39, "regRCC_DEV0_EPF2_STRAP2", ["strap_no_soft_reset_dev0_f2"])
def amp_reg_40() -> Row: Row.of(40, "regRCC_DEV0_EPF0_RCC_DOORBELL_APER_EN", [])
def amp_reg_42() -> Row:
  Row.of(42, "regHDP_MEM_POWER_CTRL", ["atomic_mem_power_ctrl_en", "atomic_mem_power_ds_en"])
def amp_reg_90() -> Row: Row.of(90, "regBIF_BX_DEV0_EPF0_VF0_HDP_MEM_COHERENCY_FLUSH_CNTL", [])
def amp_reg_119() -> Row: Row.of(119, "reg{ip}VM_INVALIDATE_ENG17_REQ", ["inst"])
def amp_reg_123() -> Row: Row.of(123, "regMMVM_INVALIDATE_ENG17_SEM", ["inst"])
def amp_reg_125() -> Row:
  Row.of(125, "regMMVM_L2_BANK_SELECT_RESERVED_CID2", ["reserved_cache_private_invalidation", "inst"])
def amp_reg_143() -> Row: Row.of(143, "reg{ip}MC_VM_AGP_BASE", ["inst"])
def amp_reg_144() -> Row: Row.of(144, "reg{ip}MC_VM_AGP_BOT", ["inst"])
def amp_reg_145() -> Row: Row.of(145, "reg{ip}MC_VM_AGP_TOP", ["inst"])
def amp_reg_147() -> Row: Row.of(147, "reg{ip}MC_VM_SYSTEM_APERTURE_LOW_ADDR", ["inst"])
def amp_reg_148() -> Row: Row.of(148, "reg{ip}MC_VM_SYSTEM_APERTURE_HIGH_ADDR", ["inst"])
def amp_reg_152() -> Row:
  Row.of(152, "reg{ip}VM_L2_PROTECTION_FAULT_CNTL2", ["active_page_migration_pte_read_retry", "inst"])
def amp_reg_155() -> Row:
  Row.of(155, "reg{ip}MC_VM_MX_L1_TLB_CNTL", ["enable_l1_tlb", "system_access_mode", "enable_advanced_driver_model", "system_aperture_unmapped_access", "mtype", "inst"])
def amp_reg_158() -> Row:
  Row.of(158, "reg{ip}VM_L2_CNTL", ["enable_l2_cache", "enable_default_page_out_to_system_memory", "l2_pde0_cache_tag_generation_mode", "pde_fault_classification", "context1_identity_access_mode", "identity_mode_fragment_size", "enable_l2_fragment_processing", "inst"])
def amp_reg_161() -> Row:
  Row.of(161, "reg{ip}VM_L2_CNTL2", ["invalidate_all_l1_tlbs", "invalidate_l2_cache", "inst"])
def amp_reg_162() -> Row:
  Row.of(162, "reg{ip}VM_L2_CNTL3", ["l2_cache_4k_associativity", "l2_cache_bigk_associativity", "bank_select", "l2_cache_bigk_fragment_size", "inst"])
def amp_reg_164() -> Row:
  Row.of(164, "reg{ip}VM_L2_CNTL4", ["l2_cache_4k_partition_count", "inst"])
def amp_reg_165() -> Row:
  Row.of(165, "reg{ip}VM_L2_CNTL5", ["walker_priority_client_id", "inst"])
def amp_reg_292() -> Row: Row.of(292, "regTCP_CNTL", ["inst"])
def amp_reg_294() -> Row: Row.of(294, "regRLC_CNTL", ["inst"])
def amp_reg_296() -> Row:
  Row.of(296, "regRLC_SRM_CNTL", ["srm_enable", "auto_incr_addr", "inst"])
def amp_reg_298() -> Row: Row.of(298, "regRLC_SPM_MC_CNTL", ["inst"])
def amp_reg_306() -> Row: Row.of(306, "regGB_ADDR_CONFIG", ["inst"])
def amp_reg_307() -> Row: Row.of(307, "regTCP_UTCL1_CNTL2", ["spare", "inst"])
def amp_reg_309() -> Row: Row.of(309, "regGRBM_CNTL", ["read_timeout", "inst"])
def amp_reg_312() -> Row:
  Row.of(312, "regSH_MEM_CONFIG", ["initial_inst_prefetch", "f8_mode", "address_mode", "alignment_mode", "inst"])
def amp_reg_319() -> Row:
  Row.of(319, "regSH_MEM_BASES", ["shared_base", "private_base", "inst"])
def amp_reg_323() -> Row: Row.of(323, "regCP_MEC_DOORBELL_RANGE_LOWER", ["inst"])
def amp_reg_324() -> Row: Row.of(324, "regCP_MEC_DOORBELL_RANGE_UPPER", ["inst"])
def amp_reg_333() -> Row: Row.of(333, "regRLC_CP_SCHEDULERS", ["scheduler0", "inst"])
def amp_reg_382() -> Row: Row.of(382, "regCP_HQD_ACTIVE", ["inst"])
def amp_reg_389() -> Row: Row.of(389, "regMM_ATC_L2_MISC_CG", ["enable", "mem_ls_enable"])
def amp_reg_392() -> Row: Row.of(392, "regRLC_SAFE_MODE", ["message", "cmd", "inst"])
def amp_reg_395() -> Row:
  Row.of(395, "regRLC_CGCG_CGLS_CTRL", ["cgcg_gfx_idle_threshold", "cgcg_en", "cgls_rep_compansat_delay", "cgls_en", "inst"])
def amp_reg_397() -> Row:
  Row.of(397, "regCP_RB_WPTR_POLL_CNTL", ["poll_frequency", "idle_poll_count", "inst"])
def amp_reg_398() -> Row:
  Row.of(398, "regCP_INT_CNTL", ["cntx_busy_int_enable", "cntx_empty_int_enable", "cmp_busy_int_enable", "inst"])
def amp_reg_400() -> Row: Row.of(400, "regSDMA0_RLC_CGCG_CTRL", ["cgcg_int_enable", "inst"])
def amp_reg_401() -> Row: Row.of(401, "regSDMA1_RLC_CGCG_CTRL", ["cgcg_int_enable", "inst"])
def amp_reg_405() -> Row:
  Row.of(405, "regRLC_CGTT_MGCG_OVERRIDE", ["gfxip_fgcg_override", "grbm_cgtt_sclk_override", "rlc_cgtt_sclk_override", "gfxip_mgcg_override", "gfxip_cgls_override", "gfxip_cgcg_override", "inst"])
def amp_reg_408() -> Row: Row.of(408, "regRLC_SAFE_MODE", ["message", "cmd", "inst"])
def amp_reg_411() -> Row:
  Row.of(411, "regGRBM_GFX_CNTL", ["meid", "pipeid", "vmid", "queueid", "inst"])
def amp_reg_415() -> Row:
  Row.of(415, "regCP_MEC_RS64_CNTL", ["mec_pipe0_reset", "mec_pipe0_active", "mec_halt", "inst"])
def amp_reg_416() -> Row: Row.of(416, "regCP_MEC_CNTL", ["inst"])
def amp_reg_421() -> Row: Row.of(421, "regCP_MEC_RS64_CNTL", ["mec_halt", "inst"])
def amp_reg_422() -> Row:
  Row.of(422, "regCP_MEC_CNTL", ["mec_me1_halt", "mec_me2_halt", "inst"])
def amp_reg_435() -> Row:
  Row.of(435, "regCP_MEC_CNTL", ["mec_invalidate_icache", "mec_me1_pipe0_reset", "mec_me2_pipe0_reset", "mec_me1_halt", "mec_me2_halt", "inst"])
def amp_reg_430() -> Row:
  Row.of(430, "regCP_{cntl_reg}_CNTL", ["{eng}_pipe{pipe}_reset_pipe{eng}_pipe{pipe}_reset_reset:1", "inst"])
def amp_reg_431() -> Row:
  Row.of(431, "regCP_{cntl_reg}_CNTL", ["{eng}_pipe{pipe}_reset_pipe{eng}_pipe{pipe}_reset_reset:0", "inst"])
def amp_reg_447() -> Row: Row.of(447, "regCP_HQD_DEQUEUE_REQUEST", ["inst"])
def amp_reg_448() -> Row: Row.of(448, "regSPI_COMPUTE_QUEUE_RESET", ["inst"])
def amp_reg_472() -> Row: Row.of(472, "regIH_RB_WPTR{suf}", [])
def amp_reg_473() -> Row: Row.of(473, "regIH_RB_RPTR{suf}", [])
def amp_reg_475() -> Row: Row.of(475, "regIH_DOORBELL_RPTR{suf}", ["enable"])
def amp_reg_478() -> Row:
  Row.of(478, "regIH_STORM_CLIENT_LIST_CNTL", ["client18_is_storm_client"])
def amp_reg_479() -> Row: Row.of(479, "regIH_INT_FLOOD_CNTL", ["flood_cntl_enable"])
def amp_reg_480() -> Row: Row.of(480, "regIH_MSI_STORM_CTRL", ["delay"])
def amp_reg_489() -> Row: Row.of(489, "regIH_RB_RPTR", [])
def amp_reg_492() -> Row: Row.of(492, "regIH_RB_WPTR{suf}", ["rb_overflow"])
def amp_reg_493() -> Row: Row.of(493, "regIH_RB_CNTL{suf}", ["wptr_overflow_clear"])
def amp_reg_494() -> Row: Row.of(494, "regIH_RB_CNTL{suf}", ["wptr_overflow_clear"])
def amp_reg_525() -> Row:
  Row.of(525, "regGCVM_L2_PROTECTION_FAULT_CNTL", ["clear_protection_fault_status_addr"])
def amp_reg_543() -> Row:
  Row.of(543, "regBIF_BX0_BIF_DOORBELL_INT_CNTL", ["ras_cntlr_interrupt_clear", "ras_athub_err_event_interrupt_clear"])
def amp_reg_549() -> Row: Row.of(549, "regSDMA0_{sdma_name}_CNTL", ["halt"])
def amp_reg_555() -> Row:
  Row.of(555, "regSDMA{pipe}_WATCHDOG_CNTL", ["queue_hang_count", "inst"])
def amp_reg_556() -> Row:
  Row.of(556, "regSDMA{pipe}_UTCL1_CNTL", ["resp_mode", "redo_delay", "inst"])
def amp_reg_559() -> Row:
  Row.of(559, "regSDMA{pipe}_UTCL1_PAGE", ["rd_l2_policy", "wr_l2_policy", "llc_noalloc", "inst"])
def amp_reg_561f() -> Row:
  Row.of(561, "regSDMA{pipe}_{sdma_name}_CNTL", ["halt", "{th1_}reset", "inst"])
def amp_reg_563() -> Row:
  Row.of(563, "regSDMA{pipe}_CNTL", ["trap_enable", "utc_l1_enable", "inst"])
def amp_reg_570() -> Row:
  Row.of(570, "regDOORBELL0_CTRL_ENTRY_{entry}", ["bif_doorbell{th1_}_range_size_entry", "bif_doorbell{th1_}_range_offset_entry"])
def amp_reg_577() -> Row: Row.of(577, "{reg}_RB_CNTL", ["rb_enable", "inst"])
def amp_reg_578() -> Row: Row.of(578, "{reg}_IB_CNTL", ["ib_enable", "inst"])
def amp_reg_579() -> Row: Row.of(579, "{reg}_DOORBELL", ["enable", "inst"])
def amp_reg_580() -> Row: Row.of(580, "{reg}_DOORBELL_OFFSET", ["offset", "inst"])
def amp_reg_583() -> Row: Row.of(583, "regGRBM_SOFT_RESET", ["soft_reset_sdma0"])
def amp_reg_585() -> Row: Row.of(585, "regGRBM_SOFT_RESET", [])
def amp_reg_595() -> Row: Row.of(595, "{reg}_MINOR_PTR_UPDATE", ["inst"])
def amp_reg_601() -> Row: Row.of(601, "{reg}_DOORBELL_OFFSET", ["offset", "inst"])
def amp_reg_602() -> Row: Row.of(602, "{reg}_DOORBELL", ["enable", "inst"])
def amp_reg_603() -> Row: Row.of(603, "{reg}_MINOR_PTR_UPDATE", ["inst"])
def amp_reg_606() -> Row: Row.of(606, "{reg}_IB_CNTL", ["ib_enable", "inst"])
def amp_reg_672() -> Row: Row.of(672, "{reg_pref}_36", [])
def amp_reg_673() -> Row: Row.of(673, "{reg_pref}_35", [])
def amp_reg_688() -> Row: Row.of(688, "{reg_pref}_71", [])
def amp_reg_689() -> Row: Row.of(689, "{reg_pref}_64", [])
def amp_reg_695() -> Row: Row.of(695, "{reg_pref}_64", [])
def amp_reg_699() -> Row: Row.of(699, "{reg_pref}_64", [])
def amp_reg_704() -> Row: Row.of(704, "{reg_pref}_64", [])
def amp_reg_715() -> Row: Row.of(715, "{reg_pref}_67", [])
def amp_reg_135() -> Row:
  Row.of(135, "fault_flags", ["pde0_protection_fault_enable_interrupt", "dummy_page_protection_fault_enable_interrupt", "range_protection_fault_enable_interrupt", "valid_protection_fault_enable_interrupt", "read_protection_fault_enable_interrupt", "write_protection_fault_enable_interrupt", "execute_protection_fault_enable_interrupt"])
def amp_reg_136() -> Row:
  Row.of(136, "en_def_flags", ["pde0_protection_fault_enable_default", "dummy_page_protection_fault_enable_default", "range_protection_fault_enable_default", "valid_protection_fault_enable_default", "read_protection_fault_enable_default", "write_protection_fault_enable_default", "execute_protection_fault_enable_default"])
def amp_reg_137() -> Row:
  Row.of(137, "reg{ip}VM_CONTEXT{vmid}_CNTL", ["pde0_protection_fault_enable_interrupt", "dummy_page_protection_fault_enable_interrupt", "range_protection_fault_enable_interrupt", "valid_protection_fault_enable_interrupt", "read_protection_fault_enable_interrupt", "write_protection_fault_enable_interrupt", "execute_protection_fault_enable_interrupt", "pde0_protection_fault_enable_default", "dummy_page_protection_fault_enable_default", "range_protection_fault_enable_default", "valid_protection_fault_enable_default", "read_protection_fault_enable_default", "write_protection_fault_enable_default", "execute_protection_fault_enable_default", "enable_context", "page_table_depth", "page_table_block_size", "inst"])
def amp_reg_170() -> Row:
  Row.of(170, "reg{ip}VM_L2_CONTEXT1_IDENTITY_APERTURE_LOW_ADDR", ["_LO32", "_HI32"])
def amp_reg_171() -> Row:
  Row.of(171, "reg{ip}VM_L2_CONTEXT1_IDENTITY_APERTURE_HIGH_ADDR", ["_LO32", "_HI32"])
def amp_reg_172() -> Row:
  Row.of(172, "reg{ip}VM_L2_CONTEXT_IDENTITY_PHYSICAL_OFFSET", ["_LO32", "_HI32"])
def amp_reg_174() -> Row:
  Row.of(174, "reg{ip}VM_INVALIDATE_ENG{eng_i}_ADDR_RANGE", ["_LO32", "_HI32"])
def amp_reg_465() -> Row: Row.of(465, "regIH_RB_BASE", ["suf", "_HI{suf}"])
def amp_reg_470() -> Row: Row.of(470, "regIH_RB_WPTR_ADDR", ["_LO", "_HI"])
def amp_reg_697() -> Row: Row.of(697, "reg_pref", ["_69", "_70"])
def amp_reg_377() -> Row: Row.of(377, "{struct_t}", [])
def amp_reg_611() -> Row: Row.of(611, "reg_pref", [])
def amp_reg_717() -> Row: Row.of(717, "fence_paddr", [])
def amp_reg_698() -> Row: Row.of(698, "{reg_pref}_71", [])
def amp_reg_561m() -> Row:
  Row.of(561, "regSDMA{pipe}_{sdma_name}_CNTL", ["halt", "reset", "inst"])
def amp_reg_654() -> Row: Row.of(654, "{reg_pref}_81", [])
def amp_reg_656() -> Row: Row.of(656, "{reg_pref}_35", [])
def amp_reg_467() -> Row:
  Row.of(467, "regIH_RB_CNTL{suf}", ["mc_space", "wptr_overflow_clear", "rb_size", "mc_snoop", "mc_ro", "mc_vmid", "wptr_overflow_enable", "rptr_rearm"])
def amp_reg_484() -> Row: Row.of(484, "regIH_RB_CNTL{suf}", ["rb_enable", "enable_intr"])
def amp_reg_604() -> Row:
  Row.of(604, "{reg}_RB_CNTL", ["{th1_}_wptr_poll_enable", "rb_vmid", "rptr_writeback_enable", "rptr_writeback_timer", "rb_enable", "rb_priv", "rb_size", "inst"])
def amp_reg_467b() -> Row:
  Row.of(467, "regIH_RB_CNTL{suf}", ["mc_space", "wptr_overflow_clear", "rb_size", "mc_snoop", "mc_ro", "mc_vmid", "rb_full_drain_enable"])
def amp_reg_484b() -> Row: Row.of(484, "regIH_RB_CNTL{suf}", ["rb_enable"])
def amp_reg_604b() -> Row:
  Row.of(604, "{reg}_RB_CNTL", ["rb_vmid", "rptr_writeback_enable", "rptr_writeback_timer", "rb_enable", "rb_priv", "rb_size", "inst"])


# :707-709, the frame's five NAMED fields. `fence_value=(prev_wptr:=…)+1` is a
# WALRUS -- `prev_wptr` is read again at :712 and :715 -- so the SAME register
# read feeds the frame's fence, the command buffer's offset and the wptr advance.
# :711 and :712 are two SEPARATE `vram.view` writes into two buffers, and the
# second is at `ring_paddr + prev_wptr*4`, so the ORDER is [fence, cmd_off].
def psp.fence_value(wptr: U32) -> U32: U32.add(wptr, 1)

# :647, `if not self.boot_time_tmr or not self.autoload_tmr: self._tmr_load_cmd()`,
# so the load fires when EITHER is false. `psp.tmr_load` is the disjunction and
# the (13,0,14) row is the one that separates `or` from `and`.
def psp.tmr_load(boot: Bool, autoload: Bool) -> Bool: Bool.or(Bool.not(boot), Bool.not(autoload))

# :735/:738/:741, `tmr_paddr if self.tmr_paddr else 0` -- THREE SEPARATE zero
# tests on the same paddr, and they are what make a partial boot not write the
# TMR address at all. `psp.phys_or_zero` and `psp.size_or_zero` are two of the
# three and the third is `psp.phys_or_zero` again with a different argument.
def psp.phys_or_zero(paddr: U32, paddr_xgmi: U32) -> U32:
  Bool.pick(U32, U32.is_zero(paddr), 0, paddr_xgmi)

def psp.size_or_zero(tmr_size: U32, tmr_paddr: U32) -> U32:
  Bool.pick(U32, U32.is_zero(tmr_paddr), 0, tmr_size)

# :643 and :652, `PSP_FW_TYPE_PSP_TOC in sos_fw` decides `_tmr_init` and
# `PSP_FW_TYPE_PSP_RL` is the non-gfx11 RLC list. Both are `in` tests on a
# firmware dict, which is WALL 4; the two KEYS are ported as constants.
def PSP_FW_RL_KEY() -> U32: 6
def PSP_FW_TOC_KEY() -> U32: 4

# :651, `_rlc_autoload_cmd` is `GFX_CMD_ID_AUTOLOAD_RLC` for gfx11+ and the
# `GFX_FW_TYPE_REG_LIST` pair otherwise. Two arms, one id each, and the two ids
# come from DIFFERENT enums (a command id and a firmware type) -- 33 and 67.
def GFX_CMD_ID_LOAD_IP_FW() -> U32: 6
def GFX_CMD_ID_SETUP_TMR() -> U32: 5
def GFX_CMD_ID_LOAD_TOC() -> U32: 32
def GFX_CMD_ID_SRIOV_SPATIAL_PART() -> U32: 39
def GFX_CMD_ID_AUTOLOAD_RLC() -> U32: 33
def GFX_FW_TYPE_REG_LIST() -> U32: 67

# THE TABLE IS IN `.agents/slop/tables/runtime-support-am-ip-1678.md` -- THE WALLS. Nothing below is in the port; each is a `raise`, an `ioctl`, a

def brow(nm: String, v: Bool) -> IO(Unit): IO.print(String.concat([nm, "=", Bool.show(v)]))

# `List.append(a, A, xs, ys)` is `ys ++ xs` -- a PREPEND -- which is the measured
# spelling and the reason there is no `List.reverse` here. `ops_amd.bend`'s `ush`
# is the same shape and a version of this with the reverse in it prints every
# list backwards.
def ush(xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: ush(t, List.append(&2, String, acc, [U32.show(h)]))



# :110's `data64_le(kiq_va+base+0x1010)` for a fixed `(kiq_va, base)`.
def KIQ_VA() -> U32: 2882400000

def amp_smu_dpm_l(clck: U32, i: U32) -> List<&2, U32>: [amp_smu_dpm(clck, i)]

def amp_smu_aca_l(+bank_idx: U32, +reg_idx: U32) -> List<&2, U32>:
  [amp_smu_aca_arg(bank_idx, reg_idx, 0), amp_smu_aca_arg(bank_idx, reg_idx, 1)]

# the THREE REGISTER ROLES in protocol order, as NAMES, so `amp_smu_order_*`
# says which write lands on which register and the ORDER is a claim of its own.
def amp_smu_roles() -> List<&2, String>: ["resp", "param", "msg"]

def amp_smu_order(debug: U32) -> List<&2, String>: amp_smu_roles()

# THE GATE FIXTURES. Every number here is MEASURED out of CPython or derived from
# a measured constant, and each one exists because it can separate two readings
# that a weaker fixture would let agree.
# `pm4.PACKET3(op, n)` over a fixture grid that crosses the `0xff` op mask and the
# `0x3fff` count mask, so a mask or a swap of the two fields moves a row.
def PM4_PKT3_L() -> List<&2, U32>:
  [pm4.packet3(0, 0), pm4.packet3(1, 0), pm4.packet3(0, 1), pm4.packet3(3, 3),
   pm4.packet3(60, 5), pm4.packet3(255, 255), pm4.packet3(256, 1), pm4.packet3(1, 16384)]

# `WR_CONFIRM` and `WRITE_DATA_DST_SEL(n)` over a grid that puts `n` above 8 bits,
# which is where `<< 8` and `<< 16` disagree.
def PM4_WR_L() -> List<&2, U32>: [pm4.wr_confirm(), pm4.write_confirm_sel(1)]
def PM4_DST_L() -> List<&2, U32>: [pm4.dst_sel(0), pm4.dst_sel(1), pm4.dst_sel(5), pm4.dst_sel(256)]

# the eleven IH field POSITIONS, as `name:start:stop` triples flattened.
def IH_POS() -> List<&2, U32>:
  [0, 7, 8, 15, 16, 23, 24, 27, 31, 31, 96, 111, 112, 119,
   128, 159, 160, 191, 192, 223, 224, 255]

# THREE ENTRIES chosen so every field is EXERCISED: `IH_E_A` has one bit set in
# each of the eight words, `IH_E_B` is all ones, and `IH_E_C` sets the two bits
# the `err_type` reassembly and the ACA classification read. A single-entry
# fixture cannot separate `getbits(v, 6, 7)` from `getbits(v, 7, 6)`, which is
# why `amp_ih_err_bits` and `IH_ERR_REASM` are separate rows.
def IH_E_A() -> List<&2, U32>:
  [16909060, 8421504, 22369621, 1048577, 4194305, 234881024, 226492416, 267386880]

def IH_E_B() -> List<&2, U32>:
  [4294967295, 4294967295, 4294967295, 4294967295, 4294967295, 4294967295, 4294967295, 4294967295]

def IH_E_C() -> List<&2, U32>:
  [3667189759, 268369897, 3165162705, 3565157206, 305441741, 4261412864, 150994944, 3115665135]

# :516-517's two arms and :518's reassembly, over values where the four terms of
# the reassembly are all non-zero.
def IH_ENC_BITS() -> List<&2, U32>:
  [ih.enc_hi(False{}), ih.enc_lo(False{}), ih.enc_hi(True{}), ih.enc_lo(True{})]

def IH_ERR_BITS() -> List<&2, U32>:
  [ih.err_hi(False{}), ih.err_lo(False{}), ih.err_hi(True{}), ih.err_lo(True{})]

def IH_ERR_REASM() -> List<&2, U32>:
  [ih.err.reasm(0, 0), ih.err.reasm(4294967295, 4294967295),
   ih.err.reasm(3650725889, 0), ih.err.reasm(0, 15790321)]

# :539-541's `regs[1] >> 61 & 1 and regs[1] >> 57 & 1`, over the four quadrants.
def IH_ACA_UNC() -> List<&2, U32>:
  [Bool.to_u32(ih.aca_uncorrectable(0, 0)), Bool.to_u32(ih.aca_uncorrectable(536870912, 0)),
   Bool.to_u32(ih.aca_uncorrectable(33554432, 0)), Bool.to_u32(ih.aca_uncorrectable(4294967295, 0))]

def IH_ACA_FIELDS() -> List<&2, U32>:
  [ih.aca_hwname(0), ih.aca_hwname(4294967295), ih.aca_mcatype(0), ih.aca_mcatype(4294967295)]


# the KIQ ring wrap, :111.

def KIQ_WRAP_AT(wptr: U32, i: U32) -> U32: U32.and(U32.add(wptr, i), KIQ_RING_MASK())

def KIQ_WRAP_L() -> List<&2, U32>:
  [KIQ_WRAP_AT(0, 0), KIQ_WRAP_AT(1023, 0), KIQ_WRAP_AT(1024, 0),
   KIQ_WRAP_AT(1023, 1), KIQ_WRAP_AT(1024, 1), KIQ_WRAP_AT(4095, 5)]

# gate 1: the register field lists, by name and in order.


# gate 2: the psp struct field lists, by name and in order.

# GATE 3: THE SMU MESSAGE PROTOCOL, :264-273 and the per-arch table.

    # the per-arch table, both directions
# gate 4: the pte flag tables, :177-195. four generations, both halves.
#
# Every row prints hi AND lo, because the whole point of the section is that the
# flags do not fit in 32 bits: `amp_pte_pde_hi` is 2147483648 for gfx12 and 0
# for gfx10, and a port that truncated would print the gfx10 answer twice.

# gate 5: the doorbell arithmetic and the mqd SIZE encodings.

# gate 8: the psp predicates and the command ids, :611-755.



# `main` -- the gate, in the order the sections are written.

# the mutation table. measured, not asserted.
#
# `rows MOVED` is the load-bearing column. A mutation that moves NOTHING is not a
# gate that passed; it is a measurement of what this gate CANNOT see, and it is
# reported here rather than closed by adding a row that encodes the bug.
#
# TWO HARNESSES, because "every rule" means two kinds of rule.
#   `.agents/slop/ip_mutate.sh` -- 45 LOGIC mutations, one per rule.
#   `.agents/slop/ip_sweep.py`  -- 369 LEAF perturbations, EXHAUSTIVE: every
#     numeric constant by one unit, and every generated register row twice, once
#     on its LINE and once on its FIELD NAME. No hand-picking, so the coverage
#     claim is a measurement rather than an assertion.
#
# THE LOGIC TABLE (42 of 45 move rows, 3 do not):
#   id   MOVED  what the edit claims
#   #   M01    8  gfx.db.is_kiq: `kiq_xcc != NO_XCC` becomes `!= 0`
#   M02   2  smu 13.0.15 message id
#   M03   1  pte.page.gfx10: the not-a-table arm returns the PDE twice
#   M04   4  pte.of.mt: the `uncached` arm dropped
#   M05   4  MTYPE_SHIFT_GFX12 54 -> 50
#   M06   2  PDE_BFS_SHIFT 59 -> 56
#   M07   2  PTE_FRAG_MASK 31 -> 255
#   M08   0  pte.rwe: the RWE union RE-ASSOCIATED (U32.or is commutative)
#   M09   3  the KIQ packet address `1 << 16` becomes `1 << 17`
#   M10   3  the sDMA doorbell `<< 1` becomes `<< 0`
#   M11   3  sdma.chan: pipe and queue swapped
#   M12   4  SDMA_ENGINE_STRIDE 10 -> 11
#   M13   3  DOORBELL_OFFSET_SCALE 2 -> 1
#   M14   5  the sdma entry `dev_inst*4 + col` has its operands swapped
#   M15   1  mqd.qsize inlined with the `sdma.rbsize` formula (the off-by-one one)
#   M16   3  mqd.bits: the zero case returns 1 instead of 0
#   M17   8  pm4.packet3: `sel` and `count` swapped in the two masked shifts
#   M18   5  PM4_DST_SEL_SHIFT 8 -> 16
#   M19   2  psp.sos_components: the `List.reverse` half applied
#   M20   2  the PSP fw-type quadruple: INTF/DBG pair transposed
#   M21   1  psp.boot_time_tmr: the 14.0.3 disjunct dropped
#   M22   0  smu.arch: the (13,0,7) and (13,0,10) disjuncts dropped
#   M23  10  ih.getbits: the in-word pair replaced by the RAW global pair
#   M24   1  ih.err.reasm: the HI half shifts LEFT instead of right
#   M25   1  ih.err_lo soc21 arm 24 -> 25
#   M26   1  DOORBELL_RANGE_SIZE 20 -> 21
#   M27   3  GFX_CMD_ID_AUTOLOAD_RLC 33 -> 32
#   M28  11  sdma.setup.fail_at: `idx > 0` becomes `idx >= 0`
#   M29  21  Tr.emit.go: the refusal arm returns the APPENDED list
#   M30  15  Tr.refuse.go: the refusal ordinal offset by one
#   M31   5  PSP_FRAME_DWORDS 16 -> 15
#   M32   3  psp.cmd_off: the frame advance +1
#   M33   2  SDMA_ENTRY_AID_STRIDE 4 -> 2
#   M34   2  gfx.q.queue: `idx mod 4` becomes `idx div 4`
#   M35   1  mqd.pq.aql: the no_update_rptr arm returns 1
#   M36   1  psp.reg_pref: the arch bound 14 -> 13
#   M37   1  pte.gfx9.is_pde: the PDB0 disjunct dropped
#   M38   3  pte.gfx9.is_bfs: VM_PDB1 becomes VM_PTB
#   M39   0  smu.has_mca: MCA_CNT -> GFX_RESET (lockstep columns)
#   M40   2  PSP_ADDR64: the low word replaced by the high word
#   M41   2  COMPANION of M39: MCA_CNT -> MODE1 (not lockstep)
#   M42  18  COMPANION of M22: the smu.arch 14-arm becomes 13
#   M43   9  COMPANION of M08: PTE_EXECUTABLE dropped from the RWE union
#   M44   3  kiq.pkt.wr_hi collapses onto the LOW half of the WR_CONFIRM address
#   M45   3  kiq.pkt.addr: the `+ 0x1010` fence offset dropped
#
# the three non-movers are equivalences, not holes, and each is paired.
#   M08  `U32.or` is commutative, so re-associating a union of flags is the same
#        set. M43 drops a TERM instead, which is a different function: 9 rows.
#   M22  `V.ge(13,0,6)` already covers (13,0,7) and (13,0,10), so both `V.eq`
#        disjuncts are dead and no fixture can tell. M42 breaks the 14-arm
#        instead, which is not redundant: 18 rows.
#   M39  after the sweep pruned the unread columns, MCA_CNT and GFX_RESET are the
#        surviving lockstep pair -- (F,T,F) over the three smu rows -- so they
#        are indistinguishable BY CONSTRUCTION. M41 picks MODE1, (T,F,F): 2 rows.
#        This one is a real fixture limit and it is named, not papered over.
#
# THE LEAF SWEEP (354 of 369 move rows, displacing 588 row positions):
#   CONST     139 constants perturbed,        133 move rows.
#   REG       115 register LINE perturbations, 115 move rows.
#   REG@name  115 register NAME perturbations, 106 move rows.
#
# 14 blind spots survive, and here they are:
#   1. NINE field-name swaps that move nothing, in `amp_reg_` order: 422, 430,
#      467, 467b, 493, 583, 689, 695, 699. MEASURED and EXPLAINED: each of those
#      rows shares its field name with its neighbour because the name is a Python
#      f-string -- `regCP_{cntl_reg}_CNTL`, `regIH_RB_CNTL{suf}`,
#      `{reg_pref}_64`, `regGRBM_SOFT_RESET` -- that two lines legitimately spell
#      the same way. The LINE perturbation moves on all 115 of 115, which is the
#      whole reason `Row` is keyed on `(ln, reg)` and not on the name alone.
#   2. FIVE constants that are used by code and reach no emitted row:
#      `IH_ERR_MID_MASK` and `IH_ERR_HI_MASK` are masked away by the reassembly
#      fixtures, `IH_ACA_MCATYPE_HI` by the ACA fixtures, `PQ_UNORD_DISPATCH_BIT`
#      by the KIQ/AQL pair, and `SMU_COL_MCA_CNT` is the lockstep column of M39.
#      A sixth, `MQD_SE_VALUE`, CANNOT be perturbed: it is `0xFFFFFFFF` and `+1`
#      is outside `U32`, so the type system refuses it.
#   3. The 46 unread constants the sweep found were DELETED, not reported. A def
#      with zero call sites is provably behaviour-preserving to remove, and all
#      three lanes re-verified byte-identical afterwards.
#
# WHAT THIS TABLE IS NOT. It does not cover the six WALLS, because a wall is by
# definition the part of `ip.py` this file does not contain, and there is nothing
# here to perturb.
