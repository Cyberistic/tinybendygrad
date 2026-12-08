

# `setup_ring`, which `ops_amd.bend` lists as a wall from `ops_amd.py:772`'s

import Base
import ../../../helpers.bend as H
import ../trace.bend as T


type Tr is Data:
  Tr{calls: List<&2, T.Call>, next: U32, refused: Bool, nth: U32, at: U32}

type Row is Data:
  Row{ln: U32, reg: String, fs: List<&2, String>}

def Row.of(ln: U32, reg: String, fs: List<&2, String>) -> Row: Row{ln, reg, fs}


def Tr.of() -> Tr: Tr{Nil{}, 0, False{}, 0, 0}

def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next, refused, nth, at}: next

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, refused, nth, at}: refused

def Tr.reset(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}: Tr{Nil{}, 0, False{}, nth, at}

def Tr.here(t: Tr) -> U32: Tr.next(t)

def Tr.emit.go(+refused: Bool, k: U32, arg: U32, +calls: List<&2, T.Call>,
               +next: U32, nth: U32, at: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{k, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), refused, nth, at}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}:
      Tr.emit.go(refused, k, arg, calls, next, nth, at)







# :458, `self.ring_size = 256 << 10`.
def IH_RING_SIZE() -> U32: 262144
# :467, `rb_size=((self.ring_size//4)-1).bit_length()`.
def IH_RB_SIZE() -> U32: 16
def IH_ENTRY_WORDS() -> U32: 8

def PREF_MP0() -> U32: 0
def PREF_MPASP() -> U32: 1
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

def PSP_SOS_READY_BIT() -> U32: 2147483648
def PSP_RING_CREATED_MASK() -> U32: 2147549183
# :672-673, `msg1_addr >> 20`.
def PSP_MSG1_ADDR_SHIFT() -> U32: 20
def KIQ_RING_MASK() -> U32: 1023
def KIQ_WIN() -> U32: 12288
def KIQ_PTR_OFF() -> U32: 4096
def KIQ_FENCE_OFF() -> U32: 4112



def SMU_COL_DRAM_HI() -> U32: 0
def SMU_COL_GFX_RESET() -> U32: 3
def SMU_COL_MODE1() -> U32: 4
def SMU_COL_MCA_CNT() -> U32: 12

def smu.names() -> List<&2, String>:
  ["PPSMC_MSG_SetDriverDramAddrHigh", "PPSMC_MSG_SetDriverDramAddrLow",
   "PPSMC_MSG_EnableAllSmuFeatures", "PPSMC_MSG_GfxDriverReset",
   "PPSMC_MSG_Mode1Reset", "PPSMC_MSG_GetSmuVersion", "PPSMC_MSG_GetDpmFreqByIndex",
   "PPSMC_MSG_SetSoftMinByFreq", "PPSMC_MSG_SetSoftMaxByFreq",
   "PPSMC_MSG_SetPptLimit", "PPSMC_MSG_McaBankDumpDW", "PPSMC_MSG_McaBankCeDumpDW",
   "PPSMC_MSG_QueryValidMcaCount", "PPSMC_MSG_QueryValidMcaCeCount",
   "PPSMC_MSG_GetMetricsTable", "PPSMC_MSG_TransferTableSmu2Dram",
   "PPCLK_UCLK", "PPCLK_FCLK", "PPCLK_SOCCLK", "PPCLK_GFXCLK"]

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

def amp_smu_regs(debug: U32) -> List<&2, String>:
  Bool.pick(List<&2, String>, U32.is_eq(debug, 1),
    ["mmMP1_SMN_C2PMSG_54", "mmMP1_SMN_C2PMSG_53", "mmMP1_SMN_C2PMSG_75"],
    ["mmMP1_SMN_C2PMSG_90", "mmMP1_SMN_C2PMSG_82", "mmMP1_SMN_C2PMSG_66"])

def amp_smu_res(k: U32, arg: U32, t: Tr) -> Tr: Tr.emit(k, arg, t)

def amp_smu_msgs(msg: U32, param: U32, debug: U32, t: Tr) -> Tr:
  amp_smu_res(2, msg, amp_smu_res(1, param, amp_smu_res(0, 0, t)))

def amp_smu_smu_hi(paddr_mc: U32) -> U32: U32.shrn(paddr_mc, 16n)

def amp_smu_smu(+paddr_mc: U32) -> List<&2, U32>: [amp_smu_smu_hi(paddr_mc), paddr_mc]

def CLK_SHIFT() -> U32: 16

def amp_smu_dpm(clck: U32, i: U32) -> U32:
  U32.or(U32.shln(clck, U32.to_nat(CLK_SHIFT())), i)

def amp_smu_softmin(clck: U32, v: U32) -> U32:
  U32.or(U32.shln(clck, U32.to_nat(CLK_SHIFT())), v)

def amp_smu_softmax(clck: U32, v: U32) -> U32:
  U32.or(U32.shln(clck, U32.to_nat(CLK_SHIFT())), v)

def SMU_CLOCK_UNLIMITED() -> U32: 65535

def amp_smu_aca_arg(bank_idx: U32, reg_idx: U32, hi: U32) -> U32:
  U32.or(U32.shln(bank_idx, U32.to_nat(CLK_SHIFT())),
         U32.add(U32.mul(reg_idx, 8), U32.mul(hi, 4)))

def PPT_LIMIT_MIN() -> U32: 1

def amp_smu_ppt(watts_i: U32) -> U32:
  U32.max(watts_i, PPT_LIMIT_MIN())

def DEBUGSMC_MSG_Mode1Reset() -> U32: 2






def MQD_SE_VALUE() -> U32: 4294967295





def PM4_SEL_MASK() -> U32: 255
def PM4_COUNT_MASK() -> U32: 16383
def PM4_DST_SEL_SHIFT() -> Nat: 8n
def PM4_WR_CONFIRM_SHIFT() -> Nat: 20n
def PM4_TYPE3() -> U32: 3
def PM4_TYPE3_SHIFT() -> Nat: 30n
def PM4_SEL_SHIFT() -> Nat: 8n
def PM4_COUNT_SHIFT() -> Nat: 16n
def PM4_PACKET3_WRITE_DATA() -> U32: 55
def PM4_PACKET3_WAIT_REG_MEM() -> U32: 60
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

def kiq.pkt.addr(kiq_va: U32, base: U32) -> H.I64:
  H.i64_of_hi_lo(0, U32.add(U32.add(kiq_va, base), KIQ_FENCE_OFF()))
def kiq.pkt.wr(kiq_va: U32, base: U32) -> U32: H.data64_lo(H.data64(kiq.pkt.addr(kiq_va, base)))
def kiq.pkt.wr_hi(kiq_va: U32, base: U32) -> U32: H.data64_hi(H.data64(kiq.pkt.addr(kiq_va, base)))

def kiq.pkt.head(req_addr: U32, req: U32) -> List<&2, U32>:
  [pm4.write_data(3), U32.shln(1, 16n), req_addr, 0, req]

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

def ih.field_tab() -> List<&2, U32>:
  [0, 0, 7, 8, 8, 15, 16, 16, 23, 24, 24, 27, 31, 31, 31, 96, 96, 111, 112, 112, 119,
   128, 128, 159, 160, 160, 191, 192, 192, 223, 224, 224, 255]

def ih.col(n: Nat, c: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, ih.field_tab(), Nat.add(Nat.mul(n, 3n), c)), 0)

def ih.start(n: U32) -> U32: ih.col(U32.to_nat(n), 0n)
def ih.stop(n: U32) -> U32: ih.col(U32.to_nat(n), 2n)

def ih.word(+entry: List<&2, U32>, start: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, entry, Nat.div(start, 32n)), 0)

def ih.getbits(entry: List<&2, U32>, +start: Nat, +end: Nat) -> U32:
  H.getbits(ih.word(entry, start), Nat.mod(start, 32n), Nat.mod(end, 32n))

def ih.get(+entry: List<&2, U32>, +n: U32) -> U32:
  ih.getbits(entry, U32.to_nat(ih.start(n)), U32.to_nat(ih.stop(n)))

# :505's seven names and :507's four, in order.
def ih.names7() -> List<&2, String>:
  ["CLIENT_ID", "SOURCE_ID", "RING_ID", "VMID", "VMID_TYPE", "PASID", "NODEID"]

def ih.names4() -> List<&2, String>: ["CONTEXT_ID0", "CONTEXT_ID1", "CONTEXT_ID2", "CONTEXT_ID3"]

def ih.skips() -> List<&2, String>: ["SDMA_TRAP", "CP_EOP_INTR"]

def ih.enc_hi(soc21: Bool) -> U32: Bool.pick(U32, soc21, 6, 26)
def ih.enc_lo(soc21: Bool) -> U32: Bool.pick(U32, soc21, 7, 27)

def IH_ERR_LO_MASK() -> U32: 4095
def IH_ERR_MID_MASK() -> U32: 61440
def IH_ERR_HI_MASK() -> U32: 16711680

def ih.err.reasm(+ctx0: U32, ctx1: U32) -> U32:
  U32.or(U32.and(ctx0, IH_ERR_LO_MASK()), U32.or(
    U32.and(U32.shrn(ctx0, 16n), IH_ERR_MID_MASK()),
    U32.and(U32.shln(ctx1, 16n), IH_ERR_HI_MASK())))

def ih.err_hi(soc21: Bool) -> U32: Bool.pick(U32, soc21, 21, 20)
def ih.err_lo(soc21: Bool) -> U32: Bool.pick(U32, soc21, 24, 23)

def ih.enc_names() -> List<&2, String>: ["auto", "wave", "error"]
def ih.err_names() -> List<&2, String>: ["EDC_FUE", "ILLEGAL_INST", "MEMVIOL", "EDC_FED"]
def IH_ENC_ERROR() -> U32: 2
def ih.is_err_type(enc_type: U32) -> Bool: U32.is_eq(enc_type, IH_ENC_ERROR())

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

def IH_ACA_HWNAME_LO() -> Nat: 0n
def IH_ACA_HWNAME_HI() -> Nat: 11n
def IH_ACA_MCATYPE_LO() -> Nat: 16n
def IH_ACA_MCATYPE_HI() -> Nat: 31n

def ih.aca_hwname(hi: U32) -> U32: H.getbits(hi, IH_ACA_HWNAME_LO(), IH_ACA_HWNAME_HI())
def ih.aca_mcatype(hi: U32) -> U32: H.getbits(hi, IH_ACA_MCATYPE_LO(), IH_ACA_MCATYPE_HI())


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


def psp.fence_value(wptr: U32) -> U32: U32.add(wptr, 1)

def psp.tmr_load(boot: Bool, autoload: Bool) -> Bool: Bool.or(Bool.not(boot), Bool.not(autoload))

def psp.phys_or_zero(paddr: U32, paddr_xgmi: U32) -> U32:
  Bool.pick(U32, U32.is_zero(paddr), 0, paddr_xgmi)

def psp.size_or_zero(tmr_size: U32, tmr_paddr: U32) -> U32:
  Bool.pick(U32, U32.is_zero(tmr_paddr), 0, tmr_size)

def PSP_FW_RL_KEY() -> U32: 6
def PSP_FW_TOC_KEY() -> U32: 4

def GFX_CMD_ID_LOAD_IP_FW() -> U32: 6
def GFX_CMD_ID_SETUP_TMR() -> U32: 5
def GFX_CMD_ID_LOAD_TOC() -> U32: 32
def GFX_CMD_ID_SRIOV_SPATIAL_PART() -> U32: 39
def GFX_CMD_ID_AUTOLOAD_RLC() -> U32: 33
def GFX_FW_TYPE_REG_LIST() -> U32: 67


def brow(nm: String, v: Bool) -> IO(Unit): IO.print(String.concat([nm, "=", Bool.show(v)]))

def ush(xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: ush(t, List.append(&2, String, acc, [U32.show(h)]))



# :110's `data64_le(kiq_va+base+0x1010)` for a fixed `(kiq_va, base)`.
def KIQ_VA() -> U32: 2882400000

def amp_smu_dpm_l(clck: U32, i: U32) -> List<&2, U32>: [amp_smu_dpm(clck, i)]

def amp_smu_aca_l(+bank_idx: U32, +reg_idx: U32) -> List<&2, U32>:
  [amp_smu_aca_arg(bank_idx, reg_idx, 0), amp_smu_aca_arg(bank_idx, reg_idx, 1)]

def amp_smu_roles() -> List<&2, String>: ["resp", "param", "msg"]

def amp_smu_order(debug: U32) -> List<&2, String>: amp_smu_roles()

def PM4_PKT3_L() -> List<&2, U32>:
  [pm4.packet3(0, 0), pm4.packet3(1, 0), pm4.packet3(0, 1), pm4.packet3(3, 3),
   pm4.packet3(60, 5), pm4.packet3(255, 255), pm4.packet3(256, 1), pm4.packet3(1, 16384)]

def PM4_WR_L() -> List<&2, U32>: [pm4.wr_confirm(), pm4.write_confirm_sel(1)]
def PM4_DST_L() -> List<&2, U32>: [pm4.dst_sel(0), pm4.dst_sel(1), pm4.dst_sel(5), pm4.dst_sel(256)]

# the eleven IH field POSITIONS, as `name:start:stop` triples flattened.
def IH_POS() -> List<&2, U32>:
  [0, 7, 8, 15, 16, 23, 24, 27, 31, 31, 96, 111, 112, 119,
   128, 159, 160, 191, 192, 223, 224, 255]

def IH_E_A() -> List<&2, U32>:
  [16909060, 8421504, 22369621, 1048577, 4194305, 234881024, 226492416, 267386880]

def IH_E_B() -> List<&2, U32>:
  [4294967295, 4294967295, 4294967295, 4294967295, 4294967295, 4294967295, 4294967295, 4294967295]

def IH_E_C() -> List<&2, U32>:
  [3667189759, 268369897, 3165162705, 3565157206, 305441741, 4261412864, 150994944, 3115665135]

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







# `main` -- the gate, in the order the sections are written.

