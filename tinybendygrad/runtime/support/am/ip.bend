# `setup_ring`, which `ops_amd.bend` lists as a wall from `ops_amd.py:772`'s
#
# THE SMU, PM4, KIQ AND IH ARITHMETIC AS FUNCTIONS. Every literal the port needs
# on more than one line is inlined at its use; the two tables that ARE data --
# the SMU message grid and the upstream register rows -- are `List`s, so a value
# is an entry and not a def.

import Base
import ../../../helpers.bend as H
import ../trace.bend as T


type Tr is Data:
  Tr{calls: List<&2, T.Call>, next: U32, refused: Bool, nth: U32, at: U32}

type Row is Data:
  Row{ln: U32, reg: String, fs: List<&2, String>}

def Tr.of() -> Tr: Tr{Nil{}, 0, False{}, 0, 0}

def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next, refused, nth, at}: next

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, refused, nth, at}: refused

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



def KIQ_FENCE_OFF() -> U32: 4112


# THE SMU GRID. `smu.names` is the column -> message-name direction and `cells`
# the three architecture rows, flattened: `arch * 20 + col`.
def smu.names() -> List<&2, String>:
  ["PPSMC_MSG_SetDriverDramAddrHigh", "PPSMC_MSG_SetDriverDramAddrLow",
   "PPSMC_MSG_EnableAllSmuFeatures", "PPSMC_MSG_GfxDriverReset",
   "PPSMC_MSG_Mode1Reset", "PPSMC_MSG_GetSmuVersion", "PPSMC_MSG_GetDpmFreqByIndex",
   "PPSMC_MSG_SetSoftMinByFreq", "PPSMC_MSG_SetSoftMaxByFreq",
   "PPSMC_MSG_SetPptLimit", "PPSMC_MSG_McaBankDumpDW", "PPSMC_MSG_McaBankCeDumpDW",
   "PPSMC_MSG_QueryValidMcaCount", "PPSMC_MSG_QueryValidMcaCeCount",
   "PPSMC_MSG_GetMetricsTable", "PPSMC_MSG_TransferTableSmu2Dram",
   "PPCLK_UCLK", "PPCLK_FCLK", "PPCLK_SOCCLK", "PPCLK_GFXCLK"]

def smu.cells() -> List<&2, U32>:
  [14, 15, 6, 0, 47, 2, 31, 25, 26, 50, 0, 0, 0, 0, 0, 18, 2, 3, 1, 0,
   13, 14, 5, 3, 0, 2, 23, 19, 20, 24, 55, 59, 54, 58, 9, 0, 3, 4, 2, 0,
   14, 15, 6, 0, 0, 2, 31, 25, 26, 50, 0, 0, 0, 0, 0, 18, 2, 3, 1, 0]

def smu.get(+arch: U32, col: U32) -> U32:
  Maybe.default(&2, U32,
    List.get(&2, U32, smu.cells(), Nat.add(Nat.mul(U32.to_nat(arch), 20n), U32.to_nat(col))), 0)

def amp_smu_regs(debug: U32) -> List<&2, String>:
  Bool.pick(List<&2, String>, U32.is_eq(debug, 1),
    ["mmMP1_SMN_C2PMSG_54", "mmMP1_SMN_C2PMSG_53", "mmMP1_SMN_C2PMSG_75"],
    ["mmMP1_SMN_C2PMSG_90", "mmMP1_SMN_C2PMSG_82", "mmMP1_SMN_C2PMSG_66"])

def amp_smu_res(k: U32, arg: U32, t: Tr) -> Tr: Tr.emit(k, arg, t)

def amp_smu_msgs(msg: U32, param: U32, debug: U32, t: Tr) -> Tr:
  amp_smu_res(2, msg, amp_smu_res(1, param, amp_smu_res(0, 0, t)))

def amp_smu_smu_hi(paddr_mc: U32) -> U32: U32.shrn(paddr_mc, 16n)

def amp_smu_smu(+paddr_mc: U32) -> List<&2, U32>: [amp_smu_smu_hi(paddr_mc), paddr_mc]

# `clck << 16 | value` -- the shift every SMU parameter shares.
def amp_smu_dpm(clck: U32, i: U32) -> U32:
  U32.or(U32.shln(clck, 16n), i)

def amp_smu_softmin(clck: U32, v: U32) -> U32: amp_smu_dpm(clck, v)

def amp_smu_softmax(clck: U32, v: U32) -> U32: amp_smu_dpm(clck, v)

def amp_smu_aca_arg(bank_idx: U32, reg_idx: U32, hi: U32) -> U32:
  U32.or(U32.shln(bank_idx, 16n), U32.add(U32.mul(reg_idx, 8), U32.mul(hi, 4)))

def amp_smu_ppt(watts_i: U32) -> U32: U32.max(watts_i, 1)


# THE PM4 PACKET BUILDER. Type-3 header: `3 << 30 | sel << 8 | count << 16`.
def pm4.packet3(sel: U32, count: U32) -> U32:
  U32.or(U32.shln(3, 30n),
    U32.or(U32.shln(U32.and(sel, 255), 8n),
      U32.shln(U32.and(count, 16383), 16n)))

def pm4.write_data(count: U32) -> U32: pm4.packet3(55, count)
def pm4.wait_reg_mem(count: U32) -> U32: pm4.packet3(60, count)
def pm4.wr_confirm() -> U32: U32.shln(1, 20n)
def pm4.dst_sel(n: U32) -> U32: U32.shln(n, 8n)
def pm4.write_confirm_sel(n: U32) -> U32: U32.or(pm4.wr_confirm(), pm4.dst_sel(n))
def pm4.wait_fn_eq() -> U32: 3


# :110's `data64_le(kiq_va+base+0x1010)`, and :111's ring wrap.
def kiq.pkt.addr(kiq_va: U32, base: U32) -> H.I64:
  H.i64_of_hi_lo(0, U32.add(U32.add(kiq_va, base), KIQ_FENCE_OFF()))
def kiq.pkt.wr(kiq_va: U32, base: U32) -> U32: H.data64_lo(H.data64(kiq.pkt.addr(kiq_va, base)))
def kiq.pkt.wr_hi(kiq_va: U32, base: U32) -> U32: H.data64_hi(H.data64(kiq.pkt.addr(kiq_va, base)))

def kiq.pkt.head(req_addr: U32, req: U32) -> List<&2, U32>:
  [pm4.write_data(3), U32.shln(1, 16n), req_addr, 0, req]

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

def KIQ_WRAP_AT(wptr: U32, i: U32) -> U32: U32.and(U32.add(wptr, i), 1023)


# THE IH FIELD DECODER. `field_tab` is `start:stop:word` triples, flattened.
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

def ih.err.reasm(+ctx0: U32, ctx1: U32) -> U32:
  U32.or(U32.and(ctx0, 4095), U32.or(
    U32.and(U32.shrn(ctx0, 16n), 61440),
    U32.and(U32.shln(ctx1, 16n), 16711680)))

def ih.err_hi(soc21: Bool) -> U32: Bool.pick(U32, soc21, 21, 20)
def ih.err_lo(soc21: Bool) -> U32: Bool.pick(U32, soc21, 24, 23)

def ih.enc_names() -> List<&2, String>: ["auto", "wave", "error"]
def ih.err_names() -> List<&2, String>: ["EDC_FUE", "ILLEGAL_INST", "MEMVIOL", "EDC_FED"]

def ih.aca_bit(hi: U32, n: U32) -> Bool:
  Bool.not(U32.is_zero(U32.and(U32.shrn(hi, U32.to_nat(n)), 1)))

def ih.aca_uncorrectable(+hi: U32, lo: U32) -> Bool:
  Bool.and(ih.aca_bit(hi, 29), ih.aca_bit(hi, 25))

def ih.aca_hwname(hi: U32) -> U32: H.getbits(hi, 0n, 11n)
def ih.aca_mcatype(hi: U32) -> U32: H.getbits(hi, 16n, 31n)


# THE UPSTREAM REGISTER ROWS, one `List`: `ln`, `reg`, and the field names.
def amp_regs() -> List<&2, Row>:
  [
  Row{34, "regXCC_DOORBELL_FENCE", []},
  Row{37, "regBIFC_GFX_INT_MONITOR_MASK", []},
  Row{38, "regBIFC_DOORBELL_ACCESS_EN_PF", []},
  Row{39, "regRCC_DEV0_EPF2_STRAP2", ["strap_no_soft_reset_dev0_f2"]},
  Row{40, "regRCC_DEV0_EPF0_RCC_DOORBELL_APER_EN", []},
  Row{42, "regHDP_MEM_POWER_CTRL", ["atomic_mem_power_ctrl_en", "atomic_mem_power_ds_en"]},
  Row{90, "regBIF_BX_DEV0_EPF0_VF0_HDP_MEM_COHERENCY_FLUSH_CNTL", []},
  Row{119, "reg{ip}VM_INVALIDATE_ENG17_REQ", ["inst"]},
  Row{123, "regMMVM_INVALIDATE_ENG17_SEM", ["inst"]},
  Row{125, "regMMVM_L2_BANK_SELECT_RESERVED_CID2", ["reserved_cache_private_invalidation", "inst"]},
  Row{143, "reg{ip}MC_VM_AGP_BASE", ["inst"]},
  Row{144, "reg{ip}MC_VM_AGP_BOT", ["inst"]},
  Row{145, "reg{ip}MC_VM_AGP_TOP", ["inst"]},
  Row{147, "reg{ip}MC_VM_SYSTEM_APERTURE_LOW_ADDR", ["inst"]},
  Row{148, "reg{ip}MC_VM_SYSTEM_APERTURE_HIGH_ADDR", ["inst"]},
  Row{152, "reg{ip}VM_L2_PROTECTION_FAULT_CNTL2", ["active_page_migration_pte_read_retry", "inst"]},
  Row{155, "reg{ip}MC_VM_MX_L1_TLB_CNTL", ["enable_l1_tlb", "system_access_mode", "enable_advanced_driver_model", "system_aperture_unmapped_access", "mtype", "inst"]},
  Row{158, "reg{ip}VM_L2_CNTL", ["enable_l2_cache", "enable_default_page_out_to_system_memory", "l2_pde0_cache_tag_generation_mode", "pde_fault_classification", "context1_identity_access_mode", "identity_mode_fragment_size", "enable_l2_fragment_processing", "inst"]},
  Row{161, "reg{ip}VM_L2_CNTL2", ["invalidate_all_l1_tlbs", "invalidate_l2_cache", "inst"]},
  Row{162, "reg{ip}VM_L2_CNTL3", ["l2_cache_4k_associativity", "l2_cache_bigk_associativity", "bank_select", "l2_cache_bigk_fragment_size", "inst"]},
  Row{164, "reg{ip}VM_L2_CNTL4", ["l2_cache_4k_partition_count", "inst"]},
  Row{165, "reg{ip}VM_L2_CNTL5", ["walker_priority_client_id", "inst"]},
  Row{292, "regTCP_CNTL", ["inst"]},
  Row{294, "regRLC_CNTL", ["inst"]},
  Row{296, "regRLC_SRM_CNTL", ["srm_enable", "auto_incr_addr", "inst"]},
  Row{298, "regRLC_SPM_MC_CNTL", ["inst"]},
  Row{306, "regGB_ADDR_CONFIG", ["inst"]},
  Row{307, "regTCP_UTCL1_CNTL2", ["spare", "inst"]},
  Row{309, "regGRBM_CNTL", ["read_timeout", "inst"]},
  Row{312, "regSH_MEM_CONFIG", ["initial_inst_prefetch", "f8_mode", "address_mode", "alignment_mode", "inst"]},
  Row{319, "regSH_MEM_BASES", ["shared_base", "private_base", "inst"]},
  Row{323, "regCP_MEC_DOORBELL_RANGE_LOWER", ["inst"]},
  Row{324, "regCP_MEC_DOORBELL_RANGE_UPPER", ["inst"]},
  Row{333, "regRLC_CP_SCHEDULERS", ["scheduler0", "inst"]},
  Row{382, "regCP_HQD_ACTIVE", ["inst"]},
  Row{389, "regMM_ATC_L2_MISC_CG", ["enable", "mem_ls_enable"]},
  Row{392, "regRLC_SAFE_MODE", ["message", "cmd", "inst"]},
  Row{395, "regRLC_CGCG_CGLS_CTRL", ["cgcg_gfx_idle_threshold", "cgcg_en", "cgls_rep_compansat_delay", "cgls_en", "inst"]},
  Row{397, "regCP_RB_WPTR_POLL_CNTL", ["poll_frequency", "idle_poll_count", "inst"]},
  Row{398, "regCP_INT_CNTL", ["cntx_busy_int_enable", "cntx_empty_int_enable", "cmp_busy_int_enable", "inst"]},
  Row{400, "regSDMA0_RLC_CGCG_CTRL", ["cgcg_int_enable", "inst"]},
  Row{401, "regSDMA1_RLC_CGCG_CTRL", ["cgcg_int_enable", "inst"]},
  Row{405, "regRLC_CGTT_MGCG_OVERRIDE", ["gfxip_fgcg_override", "grbm_cgtt_sclk_override", "rlc_cgtt_sclk_override", "gfxip_mgcg_override", "gfxip_cgls_override", "gfxip_cgcg_override", "inst"]},
  Row{408, "regRLC_SAFE_MODE", ["message", "cmd", "inst"]},
  Row{411, "regGRBM_GFX_CNTL", ["meid", "pipeid", "vmid", "queueid", "inst"]},
  Row{415, "regCP_MEC_RS64_CNTL", ["mec_pipe0_reset", "mec_pipe0_active", "mec_halt", "inst"]},
  Row{416, "regCP_MEC_CNTL", ["inst"]},
  Row{421, "regCP_MEC_RS64_CNTL", ["mec_halt", "inst"]},
  Row{422, "regCP_MEC_CNTL", ["mec_me1_halt", "mec_me2_halt", "inst"]},
  Row{435, "regCP_MEC_CNTL", ["mec_invalidate_icache", "mec_me1_pipe0_reset", "mec_me2_pipe0_reset", "mec_me1_halt", "mec_me2_halt", "inst"]},
  Row{430, "regCP_{cntl_reg}_CNTL", ["{eng}_pipe{pipe}_reset_pipe{eng}_pipe{pipe}_reset_reset:1", "inst"]},
  Row{431, "regCP_{cntl_reg}_CNTL", ["{eng}_pipe{pipe}_reset_pipe{eng}_pipe{pipe}_reset_reset:0", "inst"]},
  Row{447, "regCP_HQD_DEQUEUE_REQUEST", ["inst"]},
  Row{448, "regSPI_COMPUTE_QUEUE_RESET", ["inst"]},
  Row{472, "regIH_RB_WPTR{suf}", []},
  Row{473, "regIH_RB_RPTR{suf}", []},
  Row{475, "regIH_DOORBELL_RPTR{suf}", ["enable"]},
  Row{478, "regIH_STORM_CLIENT_LIST_CNTL", ["client18_is_storm_client"]},
  Row{479, "regIH_INT_FLOOD_CNTL", ["flood_cntl_enable"]},
  Row{480, "regIH_MSI_STORM_CTRL", ["delay"]},
  Row{489, "regIH_RB_RPTR", []},
  Row{492, "regIH_RB_WPTR{suf}", ["rb_overflow"]},
  Row{493, "regIH_RB_CNTL{suf}", ["wptr_overflow_clear"]},
  Row{494, "regIH_RB_CNTL{suf}", ["wptr_overflow_clear"]},
  Row{525, "regGCVM_L2_PROTECTION_FAULT_CNTL", ["clear_protection_fault_status_addr"]},
  Row{543, "regBIF_BX0_BIF_DOORBELL_INT_CNTL", ["ras_cntlr_interrupt_clear", "ras_athub_err_event_interrupt_clear"]},
  Row{549, "regSDMA0_{sdma_name}_CNTL", ["halt"]},
  Row{555, "regSDMA{pipe}_WATCHDOG_CNTL", ["queue_hang_count", "inst"]},
  Row{556, "regSDMA{pipe}_UTCL1_CNTL", ["resp_mode", "redo_delay", "inst"]},
  Row{559, "regSDMA{pipe}_UTCL1_PAGE", ["rd_l2_policy", "wr_l2_policy", "llc_noalloc", "inst"]},
  Row{561, "regSDMA{pipe}_{sdma_name}_CNTL", ["halt", "{th1_}reset", "inst"]},
  Row{563, "regSDMA{pipe}_CNTL", ["trap_enable", "utc_l1_enable", "inst"]},
  Row{570, "regDOORBELL0_CTRL_ENTRY_{entry}", ["bif_doorbell{th1_}_range_size_entry", "bif_doorbell{th1_}_range_offset_entry"]},
  Row{577, "{reg}_RB_CNTL", ["rb_enable", "inst"]},
  Row{578, "{reg}_IB_CNTL", ["ib_enable", "inst"]},
  Row{579, "{reg}_DOORBELL", ["enable", "inst"]},
  Row{580, "{reg}_DOORBELL_OFFSET", ["offset", "inst"]},
  Row{583, "regGRBM_SOFT_RESET", ["soft_reset_sdma0"]},
  Row{585, "regGRBM_SOFT_RESET", []},
  Row{595, "{reg}_MINOR_PTR_UPDATE", ["inst"]},
  Row{601, "{reg}_DOORBELL_OFFSET", ["offset", "inst"]},
  Row{602, "{reg}_DOORBELL", ["enable", "inst"]},
  Row{603, "{reg}_MINOR_PTR_UPDATE", ["inst"]},
  Row{606, "{reg}_IB_CNTL", ["ib_enable", "inst"]},
  Row{672, "{reg_pref}_36", []},
  Row{673, "{reg_pref}_35", []},
  Row{688, "{reg_pref}_71", []},
  Row{689, "{reg_pref}_64", []},
  Row{695, "{reg_pref}_64", []},
  Row{699, "{reg_pref}_64", []},
  Row{704, "{reg_pref}_64", []},
  Row{715, "{reg_pref}_67", []},
  Row{135, "fault_flags", ["pde0_protection_fault_enable_interrupt", "dummy_page_protection_fault_enable_interrupt", "range_protection_fault_enable_interrupt", "valid_protection_fault_enable_interrupt", "read_protection_fault_enable_interrupt", "write_protection_fault_enable_interrupt", "execute_protection_fault_enable_interrupt"]},
  Row{136, "en_def_flags", ["pde0_protection_fault_enable_default", "dummy_page_protection_fault_enable_default", "range_protection_fault_enable_default", "valid_protection_fault_enable_default", "read_protection_fault_enable_default", "write_protection_fault_enable_default", "execute_protection_fault_enable_default"]},
  Row{137, "reg{ip}VM_CONTEXT{vmid}_CNTL", ["pde0_protection_fault_enable_interrupt", "dummy_page_protection_fault_enable_interrupt", "range_protection_fault_enable_interrupt", "valid_protection_fault_enable_interrupt", "read_protection_fault_enable_interrupt", "write_protection_fault_enable_interrupt", "execute_protection_fault_enable_interrupt", "pde0_protection_fault_enable_default", "dummy_page_protection_fault_enable_default", "range_protection_fault_enable_default", "valid_protection_fault_enable_default", "read_protection_fault_enable_default", "write_protection_fault_enable_default", "execute_protection_fault_enable_default", "enable_context", "page_table_depth", "page_table_block_size", "inst"]},
  Row{170, "reg{ip}VM_L2_CONTEXT1_IDENTITY_APERTURE_LOW_ADDR", ["_LO32", "_HI32"]},
  Row{171, "reg{ip}VM_L2_CONTEXT1_IDENTITY_APERTURE_HIGH_ADDR", ["_LO32", "_HI32"]},
  Row{172, "reg{ip}VM_L2_CONTEXT_IDENTITY_PHYSICAL_OFFSET", ["_LO32", "_HI32"]},
  Row{174, "reg{ip}VM_INVALIDATE_ENG{eng_i}_ADDR_RANGE", ["_LO32", "_HI32"]},
  Row{465, "regIH_RB_BASE", ["suf", "_HI{suf}"]},
  Row{470, "regIH_RB_WPTR_ADDR", ["_LO", "_HI"]},
  Row{697, "reg_pref", ["_69", "_70"]},
  Row{377, "{struct_t}", []},
  Row{611, "reg_pref", []},
  Row{717, "fence_paddr", []},
  Row{698, "{reg_pref}_71", []},
  Row{561, "regSDMA{pipe}_{sdma_name}_CNTL", ["halt", "reset", "inst"]},
  Row{654, "{reg_pref}_81", []},
  Row{656, "{reg_pref}_35", []},
  Row{467, "regIH_RB_CNTL{suf}", ["mc_space", "wptr_overflow_clear", "rb_size", "mc_snoop", "mc_ro", "mc_vmid", "wptr_overflow_enable", "rptr_rearm"]},
  Row{484, "regIH_RB_CNTL{suf}", ["rb_enable", "enable_intr"]},
  Row{604, "{reg}_RB_CNTL", ["{th1_}_wptr_poll_enable", "rb_vmid", "rptr_writeback_enable", "rptr_writeback_timer", "rb_enable", "rb_priv", "rb_size", "inst"]},
  Row{467, "regIH_RB_CNTL{suf}", ["mc_space", "wptr_overflow_clear", "rb_size", "mc_snoop", "mc_ro", "mc_vmid", "rb_full_drain_enable"]},
  Row{484, "regIH_RB_CNTL{suf}", ["rb_enable"]},
  Row{604, "{reg}_RB_CNTL", ["rb_vmid", "rptr_writeback_enable", "rptr_writeback_timer", "rb_enable", "rb_priv", "rb_size", "inst"]}
  ]
