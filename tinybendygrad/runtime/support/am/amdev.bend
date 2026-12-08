# THE DEVICE SIDE OF `/dev/kfd`, which is NOT the /dev/kfd surface. `ops_amd.py:579-735`

#   * tinygrad/runtime/support/am/amdev.py:364's window is `(10 << 10)` bytes -- upstream's `tmr_size` -- so a `table_list[].offset` past it
import Base

# :163 the 2-byte mailbox view at the control register's byte offset.
# :272 `self.mmio[am.mmMAILBOX_MSGBUF_TRN_DW0 + i]` for i in 0..3.
# :278 `self.mmio[am.mmMAILBOX_MSGBUF_RCV_DW0]`.
# :164/:257/:266-267 the two mailbox requests, and :279 the READY the PF writes.
# :271/:275 the three `wait_cond` timeouts, in ms.
# :131/:133 the two PTE bits, and :135/:136 the two level ids.
# :379 `for hw_ip in range(1, am.MAX_HWIP)` -- the UPPER bound, exclusive.
# amdev.py:387 -- "HARV(EST) table: harvested instances must be excluded (like
def MP0_HWIP() -> U32: 15
def MP1_HWIP() -> U32: 16
def GC_HWIP() -> U32: 1
def HDP_HWIP() -> U32: 2
def MMHUB_HWIP() -> U32: 12
def OSSSYS_HWIP() -> U32: 23
def NBIO_HWIP() -> U32: 14
def SDMA0_HWIP() -> U32: 3
# :194/:205 the PCIe command register and its bus-master bit.
# :145 `AMDev.Version`, written to regSCRATCH_REG7 at :222 and read at :183/:189.
# amdev.py:358 -- "NOTE: Fixed register to query memory size without known ip
# :362 `tmr_offset, tmr_size = self.vram_size - (64 << 10), (10 << 10)`.
# :360 `<< 20` -- the memory size is in MiB.
# :232 the MemoryManager's seven literal arguments.
def VA_BITS() -> U32: 48
def BOOT_SIZE() -> U32: 3145728
# :397 the two reserved-vram sizes.
# :352 the VRAM window's `(caddr & 0x7FFFFFFF) | 0x80000000` and its :351/:353 peers.
# :150/:151/:154 the ASPM capability walk.
# :320 `0x1 << 28 if read else 0`, :322's poll mask and :324's error mask.
def RLCG_RSV_MASK() -> U32: 1048575
def RLCG_ERR_MASK() -> U32: 251658240
# :341 `((aid & 0b11) << 32) | (1 << 34)`, and :343's `& 0xff`.
# :348/:350 the `_read_vram` alignment and step.
# :417-421 the AID alive-mask set, and :419's group width.
def AID_ALIVE_C() -> U32: 12
# :272 `(req, 0, 0, 0)` -- the mailbox word count.
# :125-126 `AddrSpace.SYS` / `AddrSpace.PHYS`, and :136's `lv >=` on them.
def VA_SHIFT0() -> U32: 12
def VA_SHIFT1() -> U32: 21
def VA_SHIFT2() -> U32: 30
def VA_SHIFT3() -> U32: 39
def PALLOC_NLV() -> U32: 27
def PALLOC_LEN() -> Nat: 28n


def hwid.names() -> List<&2, String>: ["MP1", "MP2", "THM", "SMUIO", "FUSE", "CLKA", "PWR", "GC", "UVD", "VCN", "AUDIO_AZ", "ACP", "DCI", "DMU", "DCO", "DIO", "XDMA", "DCEAZ", "DAZ", "SDPMUX", "NTB", "VPE", "IOHC", "L2IMU", "VCE", "MMHUB", "ATHUB", "DBGU_NBIO", "DFX", "DBGU0", "DBGU1", "OSSSYS", "HDP", "SDMA0", "SDMA1", "ISP", "DBGU_IO", "DF", "CLKB", "FCH", "DFX_DAP", "L1IMU_PCIE", "L1IMU_NBIF", "L1IMU_IOAGR", "L1IMU3", "L1IMU4", "L1IMU5", "L1IMU6", "L1IMU7", "L1IMU8", "L1IMU9", "L1IMU10", "L1IMU11", "L1IMU12", "L1IMU13", "L1IMU14", "L1IMU15", "WAFLC", "FCH_USB_PD", "SDMA2", "SDMA3", "PCIE", "PCS", "DDCL", "SST", "LSDMA", "IOAGR", "NBIF", "IOAPIC", "SYSTEMHUB", "NTBCCP", "UMC", "SATA", "USB", "CCXSEC", "XGMI", "XGBE", "MP0"]
def hwid.vals() -> List<&2, U32>: [1, 2, 3, 4, 5, 6, 10, 11, 12, 12, 13, 14, 15, 271, 16, 272, 17, 18, 274, 19, 20, 21, 24, 28, 32, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 80, 89, 90, 91, 100, 108, 124, 128, 144, 150, 168, 170, 176, 200, 216, 255]
def hwid.nkeys() -> U32: 78
def hwid.ndistinct() -> U32: 77
def hwid.ncollision() -> U32: 1
def hwid.collision() -> U32: 12
def hwid.collision_names() -> List<&2, String>: ["UVD", "VCN"]

def hwip.hwips() -> List<&2, U32>: [1, 2, 3, 4, 5, 6, 11, 12, 13, 14, 15, 16, 17, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 31, 32, 33, 34]
def hwip.ids() -> List<&2, U32>: [11, 41, 42, 43, 68, 69, 91, 34, 35, 108, 255, 1, 12, 32, 21, 46, 271, 40, 4, 10, 108, 3, 6, 150, 200, 15, 70, 44]
def hwip.n() -> U32: 28
def hwip.inv_n() -> U32: 27
def hwip.inv_108() -> U32: 26
def hwip.dupvals() -> List<&2, U32>: [108]
def hwip.max() -> U32: 34
def hwip.in_range() -> U32: 28

# `dev_max_copy` comparing a three-part COMPONENTWISE where ops_amd.py:880
def v.ge2(+an: U32, +ax: U32, +bn: U32, +bx: U32) -> Bool:
  Bool.or(U32.is_gt(an, bn), Bool.and(U32.is_eq(an, bn), U32.is_ge(ax, bx)))

def v.ge3(+am: U32, +an: U32, +ax: U32, +bm: U32, +bn: U32, +bx: U32) -> Bool:
  Bool.or(U32.is_gt(am, bm), Bool.and(U32.is_eq(am, bm), v.ge2(an, ax, bn, bx)))

def v.lt3(am: U32, an: U32, ax: U32, bm: U32, bn: U32, bx: U32) -> Bool:
  Bool.not(v.ge3(am, an, ax, bm, bn, bx))

def v.eq3(am: U32, an: U32, ax: U32, bm: U32, bn: U32, bx: U32) -> Bool:
  Bool.and(Bool.and(U32.is_eq(am, bm), U32.is_eq(an, bn)), U32.is_eq(ax, bx))

def v.ne3(am: U32, an: U32, ax: U32, bm: U32, bn: U32, bx: U32) -> Bool:
  Bool.not(v.eq3(am, an, ax, bm, bn, bx))

def v.p2_is(+a: U32, +b: U32, x: U32, y: U32) -> Bool:
  Bool.and(U32.is_eq(a, x), U32.is_eq(b, y))

def v.p2_in_94_95(+maj: U32, +min: U32) -> Bool:
  Bool.or(v.p2_is(maj, min, 9, 4), v.p2_is(maj, min, 9, 5))

def v.fmt2(+maj: U32, +min: U32) -> String:
  String.concat([U32.show(maj), "_", U32.show(min)])

def v.fmt3(+maj: U32, +min: U32, +rev: U32) -> String:
  String.concat([U32.show(maj), "_", U32.show(min), "_", U32.show(rev)])

# :397's ladder, as a number, so the row is a VALUE and not a boolean.
def v.reserved(maj: U32, min: U32, rev: U32) -> U32:
  Bool.pick(U32, v.p2_in_94_95(maj, min), 402653184, 67108864)



# THE FIRMWARE STRUCT LAYOUTS, one row each. `names` is every field in order,
# `offs` its byte offsets, `onnames` the SCALAR prefix (`register_fields`'s
# order) and the last three the counts and the record's own size.
type Sf is Data:
  Sf{nm: String, names: List<&2, String>, offs: List<&2, U32>,
     onnames: List<&2, String>, n: U32, nscalar: U32, size: U32, maxoff: U32}

def sf.tab() -> List<&2, Sf>:
  [  Sf{"common_firmware_header", ["size_bytes", "header_size_bytes", "header_version_major", "header_version_minor", "ip_version_major", "ip_version_minor", "ucode_version", "ucode_size_bytes", "ucode_array_offset_bytes", "crc32"], [0, 4, 8, 10, 12, 14, 16, 20, 24, 28], ["size_bytes", "header_size_bytes", "header_version_major", "header_version_minor", "ip_version_major", "ip_version_minor", "ucode_version", "ucode_size_bytes", "ucode_array_offset_bytes", "crc32"], 10, 10, 32, 28},
  # :365 the discovery image's root; table_list is indexed by IP_DISCOVERY/HARVEST_INFO/GC
  Sf{"binary_header", ["binary_signature", "version_major", "version_minor", "binary_checksum", "binary_size", "table_list"], [0, 4, 6, 8, 10], ["binary_signature", "version_major", "version_minor", "binary_checksum", "binary_size"], 6, 5, 60, 10},
  Sf{"ip_discovery_header", ["signature", "version", "size", "id", "num_dies", "die_info", "padding", "base_addr_64_bit", "reserved", "reserved2"], [0, 4, 6, 8, 12, 79], ["signature", "version", "size", "id", "num_dies", "reserved2"], 10, 6, 80, 79},
  Sf{"die_header", ["die_id", "num_ips"], [0, 2], ["die_id", "num_ips"], 2, 2, 4, 2},
  Sf{"ip_v4", ["hw_id", "instance_number", "num_base_address", "major", "minor", "revision"], [0, 2, 3, 4, 5, 6], ["hw_id", "instance_number", "num_base_address", "major", "minor", "revision"], 6, 6, 7, 6},
  # :395-396 the GC table, re-read as struct_gc_info_v{major}_{minor}
  Sf{"gc_info_v1_0", ["header", "gc_num_se", "gc_num_wgp0_per_sa", "gc_num_wgp1_per_sa", "gc_num_rb_per_se", "gc_num_gl2c", "gc_num_gprs", "gc_num_max_gs_thds", "gc_gs_table_depth", "gc_gsprim_buff_depth", "gc_parameter_cache_depth", "gc_double_offchip_lds_buffer", "gc_wave_size", "gc_max_waves_per_simd", "gc_max_scratch_slots_per_cu", "gc_lds_size", "gc_num_sc_per_se", "gc_num_sa_per_se", "gc_num_packer_per_sc", "gc_num_gl2a"], [0, 12, 16, 20, 24, 28, 32, 36, 40, 44, 48, 52, 56, 60, 64, 68, 72, 76, 80, 84], ["header", "gc_num_se", "gc_num_wgp0_per_sa", "gc_num_wgp1_per_sa", "gc_num_rb_per_se", "gc_num_gl2c", "gc_num_gprs", "gc_num_max_gs_thds", "gc_gs_table_depth", "gc_gsprim_buff_depth", "gc_parameter_cache_depth", "gc_double_offchip_lds_buffer", "gc_wave_size", "gc_max_waves_per_simd", "gc_max_scratch_slots_per_cu", "gc_lds_size", "gc_num_sc_per_se", "gc_num_sa_per_se", "gc_num_packer_per_sc", "gc_num_gl2a"], 20, 20, 88, 84},
  # :37 ONE entry of the SOS bin array; the four members are read at :38-39
  Sf{"psp_fw_bin_desc", ["fw_type", "fw_version", "offset_bytes", "size_bytes"], [0, 4, 8, 12], ["fw_type", "fw_version", "offset_bytes", "size_bytes"], 4, 4, 16, 12},
  # :51 one soft-pptable entry; :53 matches `id` against the P2S magic
  Sf{"smc_soft_pptable_entry", ["id", "ppt_offset_bytes", "ppt_size_bytes"], [0, 4, 8], ["id", "ppt_offset_bytes", "ppt_size_bytes"], 3, 3, 12, 8},
  # :33-36 psp_fw_bin_count and, when header_version_minor == 1, psp_aux_fw_bin_index
  Sf{"psp_firmware_v2_1", ["header", "psp_fw_bin_count", "psp_aux_fw_bin_index", "psp_fw_bin"], [0, 32, 36], ["header", "psp_fw_bin_count", "psp_aux_fw_bin_index"], 4, 3, 56, 36},
  # :47-51 pptable_count and pptable_entry_offset; the v1_0 prefix is at 0
  Sf{"smc_firmware_v2_1", ["v1_0", "pptable_count", "pptable_entry_offset"], [0, 36, 40], ["v1_0", "pptable_count", "pptable_entry_offset"], 3, 3, 44, 40},
  # :57-60 the v1 arm: header.ucode_array_offset_bytes and header.ucode_size_bytes
  Sf{"sdma_firmware_v1_0", ["header", "ucode_feature_version", "ucode_change_version", "jt_offset", "jt_size"], [0, 32, 36, 40, 44], ["header", "ucode_feature_version", "ucode_change_version", "jt_offset", "jt_size"], 5, 5, 48, 44},
  Sf{"sdma_firmware_v2_0", ["header", "ucode_feature_version", "ctx_ucode_size_bytes", "ctx_jt_offset", "ctx_jt_size", "ctl_ucode_offset", "ctl_ucode_size_bytes", "ctl_jt_offset", "ctl_jt_size"], [0, 32, 36, 40, 44, 48, 52, 56, 60], ["header", "ucode_feature_version", "ctx_ucode_size_bytes", "ctx_jt_offset", "ctx_jt_size", "ctl_ucode_offset", "ctl_ucode_size_bytes", "ctl_jt_offset", "ctl_jt_size"], 9, 9, 64, 60},
  Sf{"gfx_firmware_v1_0", ["header", "ucode_feature_version", "jt_offset", "jt_size"], [0, 32, 36, 40], ["header", "ucode_feature_version", "jt_offset", "jt_size"], 4, 4, 44, 40},
  Sf{"gfx_firmware_v2_0", ["header", "ucode_feature_version", "ucode_size_bytes", "ucode_offset_bytes", "data_size_bytes", "data_offset_bytes", "ucode_start_addr_lo", "ucode_start_addr_hi"], [0, 32, 36, 40, 44, 48, 52, 56], ["header", "ucode_feature_version", "ucode_size_bytes", "ucode_offset_bytes", "data_size_bytes", "data_offset_bytes", "ucode_start_addr_lo", "ucode_start_addr_hi"], 8, 8, 60, 56},
  # :86-88 IMU_I at iram and IMU_D at iram_offset + iram_size
  Sf{"imu_firmware_v1_0", ["header", "imu_iram_ucode_size_bytes", "imu_iram_ucode_offset_bytes", "imu_dram_ucode_size_bytes", "imu_dram_ucode_offset_bytes"], [0, 32, 36, 40, 44], ["header", "imu_iram_ucode_size_bytes", "imu_iram_ucode_offset_bytes", "imu_dram_ucode_size_bytes", "imu_dram_ucode_offset_bytes"], 5, 5, 48, 44},
  # :95-97 the three LIST_SRM_CNTL/LIST_GPM_MEM/LIST_SRM_MEM save-restore pairs
  Sf{"rlc_firmware_v2_1", ["v2_0", "reg_list_format_direct_reg_list_length", "save_restore_list_cntl_ucode_ver", "save_restore_list_cntl_feature_ver", "save_restore_list_cntl_size_bytes", "save_restore_list_cntl_offset_bytes", "save_restore_list_gpm_ucode_ver", "save_restore_list_gpm_feature_ver", "save_restore_list_gpm_size_bytes", "save_restore_list_gpm_offset_bytes", "save_restore_list_srm_ucode_ver", "save_restore_list_srm_feature_ver", "save_restore_list_srm_size_bytes", "save_restore_list_srm_offset_bytes"], [0, 104, 108, 112, 116, 120, 124, 128, 132, 136, 140, 144, 148, 152], ["v2_0", "reg_list_format_direct_reg_list_length", "save_restore_list_cntl_ucode_ver", "save_restore_list_cntl_feature_ver", "save_restore_list_cntl_size_bytes", "save_restore_list_cntl_offset_bytes", "save_restore_list_gpm_ucode_ver", "save_restore_list_gpm_feature_ver", "save_restore_list_gpm_size_bytes", "save_restore_list_gpm_offset_bytes", "save_restore_list_srm_ucode_ver", "save_restore_list_srm_feature_ver", "save_restore_list_srm_size_bytes", "save_restore_list_srm_offset_bytes"], 14, 14, 156, 152},
  # :100-101 the IRAM and DRAM_BOOT pairs
  Sf{"rlc_firmware_v2_2", ["v2_1", "rlc_iram_ucode_size_bytes", "rlc_iram_ucode_offset_bytes", "rlc_dram_ucode_size_bytes", "rlc_dram_ucode_offset_bytes"], [0, 156, 160, 164, 168], ["v2_1", "rlc_iram_ucode_size_bytes", "rlc_iram_ucode_offset_bytes", "rlc_dram_ucode_size_bytes", "rlc_dram_ucode_offset_bytes"], 5, 5, 172, 168},
  # :104-107 the P and V pairs
  Sf{"rlc_firmware_v2_3", ["v2_2", "rlcp_ucode_version", "rlcp_ucode_feature_version", "rlcp_ucode_size_bytes", "rlcp_ucode_offset_bytes", "rlcv_ucode_version", "rlcv_ucode_feature_version", "rlcv_ucode_size_bytes", "rlcv_ucode_offset_bytes"], [0, 172, 176, 180, 184, 188, 192, 196, 200], ["v2_2", "rlcp_ucode_version", "rlcp_ucode_feature_version", "rlcp_ucode_size_bytes", "rlcp_ucode_offset_bytes", "rlcv_ucode_version", "rlcv_ucode_feature_version", "rlcv_ucode_size_bytes", "rlcv_ucode_offset_bytes"], 9, 9, 204, 200}]

def sf.get(i: Nat) -> Sf:
  Maybe.default(&2, Sf, List.get(&2, Sf, sf.tab(), i),
    Sf{"", [], [], [], 0, 0, 0, 0})

def sf.names(s: Sf) -> List<&2, String>:
  match s:
    case Sf{nm, +names, offs, onnames, n, nscalar, size, maxoff}: names
def sf.offs(s: Sf) -> List<&2, U32>:
  match s:
    case Sf{nm, names, +offs, onnames, n, nscalar, size, maxoff}: offs
def sf.onnames(s: Sf) -> List<&2, String>:
  match s:
    case Sf{nm, names, offs, +onnames, n, nscalar, size, maxoff}: onnames
def sf.n(s: Sf) -> U32:
  match s:
    case Sf{nm, names, offs, onnames, +n, nscalar, size, maxoff}: n
def sf.nscalar(s: Sf) -> U32:
  match s:
    case Sf{nm, names, offs, onnames, n, +nscalar, size, maxoff}: nscalar
def sf.size(s: Sf) -> U32:
  match s:
    case Sf{nm, names, offs, onnames, n, nscalar, +size, maxoff}: size
def sf.maxoff(s: Sf) -> U32:
  match s:
    case Sf{nm, names, offs, onnames, n, nscalar, size, +maxoff}: maxoff


type Call is Data:
  Call{k: U32, a: U32, b: U32, c: U32}

type Tr is Data:
  Tr{calls: List<&2, Call>, refused: Bool, nth: U32, at: U32}

def Tr.of() -> Tr: Tr{Nil{}, False{}, 0, 0}

def Tr.calls(t: Tr) -> List<&2, Call>:
  match t:
    case Tr{calls, refused, nth, at}: calls

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, refused, nth, at}: refused



def Tr.emit.go(+refused: Bool, k: U32, a: U32, b: U32, c: U32, +calls: List<&2, Call>,
               nth: U32, at: U32) -> Tr:
  Tr{Bool.pick(List<&2, Call>, refused, calls,
    List.append(&2, Call, calls, [Call{k, a, b, c}])), refused, nth, at}

def Tr.emit(k: U32, a: U32, b: U32, c: U32, t: Tr) -> Tr:
  match t:
    case Tr{+calls, +refused, nth, at}: Tr.emit.go(refused, k, a, b, c, calls, nth, at)

# THE RAISE. Records nothing, and is idempotent after the first.
def Tr.refuse.go(+refused: Bool, +nth: U32, +at: U32) -> Tr:
  Tr{Nil{}, Bool.or(refused, U32.is_eq(U32.add(nth, 1), at)),
    Bool.pick(U32, refused, nth, U32.add(nth, 1)), at}

def Tr.refuse(t: Tr) -> Tr:
  match t:
    case Tr{calls, +refused, +nth, +at}: Tr.refuse.go(refused, nth, at)



def Tr.rd_cfg(addr: U32, size: U32, t: Tr) -> Tr: Tr.emit(0, addr, size, 0, t)
def Tr.wr_cfg(addr: U32, size: U32, val: U32, t: Tr) -> Tr: Tr.emit(1, addr, size, val, t)
def Tr.mb_rd(slot: U32, t: Tr) -> Tr: Tr.emit(2, slot, 0, 0, t)
def Tr.mb_wr(slot: U32, val: U32, t: Tr) -> Tr: Tr.emit(3, slot, 0, val, t)
def Tr.mm_rd(addr: U32, t: Tr) -> Tr: Tr.emit(4, addr, 4, 0, t)
def Tr.mm_wr(addr: U32, val: U32, t: Tr) -> Tr: Tr.emit(5, addr, 4, val, t)
def Tr.wreg(reg: U32, val: U32, t: Tr) -> Tr: Tr.emit(6, reg, 4, val, t)
def Tr.rreg(reg: U32, t: Tr) -> Tr: Tr.emit(7, reg, 4, 0, t)
def Tr.pair(slot: U32, val: U32, t: Tr) -> Tr: Tr.emit(Bool.pick(U32, U32.is_eq(slot, 0), 8, 9), 0, 4, val, t)
def Tr.reg_wr(reg: U32, val: U32, t: Tr) -> Tr: Tr.emit(10, reg, 4, val, t)
def Tr.reg_rd(reg: U32, t: Tr) -> Tr: Tr.emit(11, reg, 4, 0, t)
def Tr.wait(value: U32, tmo: U32, t: Tr) -> Tr: Tr.emit(12, value, tmo, 0, t)

def mb.poll(slot: U32, mm: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, mm, Tr.mm_rd(3674, t), Tr.mb_rd(slot, t))

def Call.k(c: Call) -> U32:
  match c:
    case Call{k, a, b, c}: k

def Call.a(c: Call) -> U32:
  match c:
    case Call{k, a, b, c}: a




def Tr.seq.step.same(k1: U32, k2: U32, a1: U32, a2: U32) -> Bool:
  Bool.and(U32.is_eq(k1, k2), U32.is_eq(a1, a2))

def Tr.seq.step.hit(same: Bool, at: Nat) -> Nat:
  match same:
    case True{}: Nat.add(at, 1n)
    case False{}: at

def Tr.seq.step(m: Maybe<&2, Call>, +c: Call, at: Nat) -> Nat:
  match m:
    case None{}: at
    case Some{+want}:
      Tr.seq.step.hit(Tr.seq.step.same(Call.k(c), Call.k(want), Call.a(c), Call.a(want)), at)

def Tr.seq.go(n: Nat, +patlen: Nat, cs: List<&2, Call>, +pat: List<&2, Call>, +at: Nat) -> Bool:
  match n:
    case 0n: Nat.is_eq(at, patlen)
    case 1n+m:
      match cs:
        case Nil{}: Nat.is_eq(at, patlen)
        case Call{kk, aa, bb, cc} <> t:
          Tr.seq.go(m, patlen, t, pat, Tr.seq.step(List.get(&2, Call, pat, at), Call{kk, aa, bb, cc}, at))


#   amdev.py:148 -- "L1 across retimers makes reads oscillate to 0xffffffff;
def aspm.seen.go(n: Nat, +c: U32, cs: List<&2, U32>, hit: Bool) -> Bool:
  match n:
    case 0n: hit
    case 1n+m:
      match cs:
        case Nil{}: hit
        case h <> t: aspm.seen.go(m, c, t, Bool.or(hit, U32.is_eq(h, c)))

def aspm.seen(c: U32, +cs: List<&2, U32>) -> Bool:
  aspm.seen.go(List.length(&2, U32, cs), c, cs, False{})

def aspm.seen_add(+seen: List<&2, U32>, cap: U32) -> List<&2, U32>:
  List.append(&2, U32, seen, [cap])

# the seam's answer at step `i`; 0 once the fixture runs out.
def aspm.at(+xs: List<&2, U32>, +i: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, xs, i), 0)

def aspm.more(+links: List<&2, U32>, +seen: List<&2, U32>, +cap: U32, i: Nat) -> Bool:
  Bool.and(Bool.and(U32.is_ne(cap, 0), Bool.not(aspm.seen(cap, seen))),
    U32.is_ne(aspm.at(links, i), 16))

# the three things the body does, each gated by the condition. a `Bool.pick`
def aspm.take(+seen: List<&2, U32>, more: Bool, +cap: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, more, aspm.seen_add(seen, cap), seen)

def aspm.advance(+nexts: List<&2, U32>, more: Bool, +cap: U32, i: Nat) -> U32:
  Bool.pick(U32, more, U32.and(aspm.at(nexts, i), 252), cap)

# PYTHON SHORT-CIRCUITS. `while cap and cap not in seen and
def aspm.pre(+links: List<&2, U32>, +seen: List<&2, U32>, +cap: U32, i: Nat) -> Bool:
  Bool.and(U32.is_ne(cap, 0), Bool.not(aspm.seen(cap, seen)))

def aspm.probe(+nexts: List<&2, U32>, pre: Bool, more: Bool, +cap: U32, i: Nat, +t: Tr) -> Tr:
  # THE ORDER IS cap THEN cap + 1, and `Bool.pick`'s arm is a VALUE, so the
  Bool.pick(Tr, pre, Bool.pick(Tr, more,
    Tr.rd_cfg(U32.add(cap, 1), 1, Tr.rd_cfg(cap, 1, t)),
    Tr.rd_cfg(cap, 1, t)), t)

def aspm.go(fuel: Nat, +links: List<&2, U32>, +nexts: List<&2, U32>, +seen: List<&2, U32>,
            +cap: U32, +i: Nat, +t: Tr) -> Go:
  match fuel:
    case 0n: Go{cap, seen, t}
    case 1n+m:
      +pre = aspm.pre(links, seen, cap, i)
      +more = aspm.more(links, seen, cap, i)
      aspm.go(m, links, nexts, aspm.take(seen, more, cap),
        aspm.advance(nexts, more, cap, i), Nat.add(i, 1n),
        aspm.probe(nexts, pre, more, cap, i, t))

type Go is Data:
  Go{cap: U32, seen: List<&2, U32>, t: Tr}

def aspm.flush(g: Go, raw: U32) -> Tr:
  match g:
    case Go{+cap, +seen, +t}:
      Bool.pick(Tr, Bool.and(U32.is_ne(cap, 0), Bool.not(aspm.seen(cap, seen))),
        Tr.wr_cfg(U32.add(cap, 16), 2, U32.and(raw, 4294967292),
          Tr.rd_cfg(U32.add(cap, 16), 2, t)),
        t)




def aspm.walk(first: U32, +links: List<&2, U32>, +nexts: List<&2, U32>, raw: U32, t: Tr) -> Tr:
  aspm.flush(aspm.go(List.length(&2, U32, links), links, nexts, Nil{},
    U32.and(first, 252), 0n, Tr.rd_cfg(52, 1, t)), raw)

def mb.first() -> U32: 3670
def mb.last() -> U32: U32.add(3670, 3)

def mb.word_of(req: U32, addr: U32) -> U32:
  Bool.pick(U32, U32.is_eq(addr, mb.first()), req, 0)

def mb.msgbuf(i: Nat, +req: U32, +addr: U32, +t: Tr) -> Tr:
  match i:
    case 0n: t
    case 1n+m: mb.msgbuf(m, req, U32.add(addr, 1), Tr.mm_wr(addr, mb.word_of(req, addr), t))


def mb.req(wait_ready: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, wait_ready,
    Tr.mb_wr(1, 2,
      Tr.wait(1, 15000,
        mb.poll(0, True{}, Tr.mb_wr(0, 0, t)))),
    Tr.mb_wr(0, 0, t))

# THE WHOLE OF `_vf_mailbox_request`, in order.
def mb.request(+req: U32, wait_ready: Bool, +t: Tr) -> Tr:
  mb.msgbuf(4n, req, mb.first(),
    mb.req(wait_ready,
      Tr.wait(2, 500,
        Tr.mb_wr(0, 1,
          mb.poll(0, False{},
            Tr.mb_wr(0, 0,
              mb.poll(0, False{},
                Tr.wait(0, 1000, t))))))))

# amdev.py:254 -- "a VF may only touch the engines inside an access window, take
def mb.lease(req: U32) -> U32: U32.add(req, 1)


def rv.hi(caddr: U32) -> U32: U32.shrn(caddr, 31n)
def rv.lo(caddr: U32) -> U32: U32.or(U32.and(caddr, 2147483647), 2147483648)

def rv.word(+caddr: U32, t: Tr) -> Tr:
  Tr.rreg(1, Tr.wreg(0, rv.lo(caddr), Tr.wreg(6, rv.hi(caddr), t)))

def rv.go(n: Nat, +caddr: U32, +t: Tr) -> Tr:
  match n:
    case 0n: t
    case 1n+m: rv.go(m, U32.add(caddr, 4), rv.word(caddr, t))

def rv.read(+addr: U32, +size: U32, +t: Tr) -> Tr:
  Bool.pick(Tr, Bool.and(U32.is_eq(U32.and(addr, 4), 0),
                         U32.is_eq(U32.and(size, 4), 0)),
    rv.go(U32.to_nat(U32.div(size, 4)), addr, t),
    Tr.refuse(t))


def pc.has_aid(aid: U32) -> Bool: U32.is_gt(aid, 0)

# the INDEX the PCIe window computes, as its two words.
def pc.addr_hi(+reg: U32, +aid: U32) -> U32:
  Bool.pick(U32, pc.has_aid(aid),
    U32.or(U32.and(aid, 3),
      U32.shln(1, U32.to_nat(U32.sub(34, 32)))), 0)

def pc.addr_lo(reg: U32, aid: U32) -> U32: U32.shln(reg, 2n)

def pc.has_hi(hi: U32) -> Bool: U32.is_gt(hi, 0)
def pc.mask_hi(hi: U32) -> U32: U32.and(hi, 255)

def pc.write(+reg: U32, +val: U32, +aid: U32, +t: Tr) -> Tr:
  Bool.pick(Tr, pc.has_hi(pc.addr_hi(reg, aid)),
    Tr.reg_wr(10, 0,
      Tr.reg_wr(11, val,
        Tr.reg_wr(10, pc.mask_hi(pc.addr_hi(reg, aid)),
          Tr.reg_wr(9, pc.addr_lo(reg, aid), t)))),
    Tr.reg_wr(11, val, Tr.reg_wr(9, pc.addr_lo(reg, aid), t)))

# :333-338, the PF indirect window: `INDEX = reg * 4` then the DATA read/write.
def pc.index(reg: U32) -> U32: U32.shln(reg, 2n)

def pc.wreg(reg: U32, val: U32, t: Tr) -> Tr:
  Tr.reg_wr(8, val, Tr.reg_wr(7, pc.index(reg), t))

def pc.rreg(reg: U32, t: Tr) -> Tr:
  Tr.reg_rd(8, Tr.reg_wr(7, pc.index(reg), t))


# amdev.py:316 -- the rlc gateway takes the GRBM selection through its own
# index register: `addr == base + (inst << 16)` for the CNTL and INDEX bases.
def rlcg.is_grbm(+addr: U32, +inst: U32) -> Bool:
  Bool.or(U32.is_eq(addr, U32.add(0, U32.shln(inst, 16n))),
          U32.is_eq(addr, U32.add(65536, U32.shln(inst, 16n))))

def rlcg.scratch_of(+addr: U32, +inst: U32) -> U32:
  Bool.pick(U32, U32.is_eq(addr, U32.add(0, U32.shln(inst, 16n))),
    4, 5)

# the 64-bit scratch word: `(addr | (0x1 << 28 if read else 0)) << 32 | val`.
def rlcg.pair_hi(+addr: U32, read: Bool) -> U32:
  Bool.pick(U32, read, U32.or(addr, U32.shln(1, U32.to_nat(28))), addr)

def rlcg.write(lo: U32, hi: U32, t: Tr) -> Tr: Tr.pair(1, hi, Tr.pair(0, lo, t))


def aid.slot(i: U32) -> U32: U32.and(i, 3)
def aid.of(i: U32) -> U32: U32.shrn(i, 2n)

# the four slots: `sum(1 << slot)` over which of them are live.
def aid.alive(+mask: U32) -> Bool:
  Bool.or(U32.is_eq(mask, 15),
    Bool.or(U32.is_eq(mask, 3), U32.is_eq(mask, AID_ALIVE_C())))

def aid.mask(+live0: U32, +live1: U32, +live2: U32, +live3: U32) -> U32:
  U32.add(U32.add(Bool.pick(U32, U32.is_eq(live0, 1), 1, 0),
    Bool.pick(U32, U32.is_eq(live1, 1), 2, 0)),
    U32.add(Bool.pick(U32, U32.is_eq(live2, 1), 4, 0),
      Bool.pick(U32, U32.is_eq(live3, 1), 8, 0)))

def aid.max_aid.go(n: Nat, +insts: List<&2, U32>, acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match insts:
        case Nil{}: acc
        case i <> t: aid.max_aid.go(m, t, U32.max(acc, aid.of(i)))

def aid.max_aid(+insts: List<&2, U32>) -> U32:
  aid.max_aid.go(List.length(&2, U32, insts), insts, 0)

def aid.base(+aidn: U32) -> Nat: Nat.mul(U32.to_nat(aidn), 4n)
def aid.of_group(+aidn: U32, +flags: List<&2, U32>) -> U32:
  +b = Nat.mul(U32.to_nat(aidn), 4n)
  aid.mask(aspm.at(flags, b), aspm.at(flags, Nat.add(b, 1n)),
    aspm.at(flags, Nat.add(b, 2n)), aspm.at(flags, Nat.add(b, 3n)))

def aid.keep1(+aidn: U32, maxa: U32, +flags: List<&2, U32>) -> Bool:
  Bool.and(U32.is_le(aidn, maxa), aid.alive(aid.of_group(aidn, flags)))

def aid.keep(n: Nat, +aidn: U32, +maxa: U32, +flags: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: aid.keep(m, U32.add(aidn, 1), maxa, flags,
      Bool.pick(List<&2, U32>, aid.keep1(aidn, maxa, flags),
        List.append(&2, U32, acc, [aidn]), acc))


def mods.nb(gcmaj: U32, gcmin: U32, gcrev: U32) -> String:
  Bool.pick(String, v.lt3(gcmaj, gcmin, gcrev, 12, 0, 0), "nbio", "nbif")

# the six modules :405 names, in order, with the HWIP each one is keyed by.
def mods.names() -> List<&2, String>: ["mp", "hdp", "gc", "mmhub", "osssys"]
def mods.hwips() -> List<&2, U32>: [MP0_HWIP(), HDP_HWIP(), GC_HWIP(), MMHUB_HWIP(), OSSSYS_HWIP(), NBIO_HWIP()]
def mods.nbase() -> U32: 6


# each arm gets its own def, because `Bool.or` needs `sdrev` on both sides.
def mods.sdma(+sdmaj: U32, +sdmin: U32, +sdrev: U32) -> Bool:
  Bool.or(v.eq3(sdmaj, sdmin, sdrev, 4, 4, 2), v.eq3(sdmaj, sdmin, sdrev, 4, 4, 4))

def palloc.align(+i: U32) -> U32: Bool.pick(U32, U32.is_ge(i, 9), 2097152, 4096)

def palloc.size_hi(+i: U32) -> U32: Bool.pick(U32, U32.is_ge(U32.add(i, 12), 32), U32.shln(1, U32.to_nat(U32.sub(U32.add(i, 12), 32))), 0)
def palloc.size_lo(+i: U32) -> U32: Bool.pick(U32, U32.is_ge(U32.add(i, 12), 32), 0, U32.shln(1, U32.to_nat(U32.add(i, 12))))
def palloc.nbig.at(+i: U32, got: U32) -> U32: U32.add(got, Bool.to_u32(U32.is_ge(U32.add(i, 12), 32)))

def palloc.nbig.go(n: Nat, +i: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m: palloc.nbig.go(m, U32.sub(i, 1), palloc.nbig.at(i, got))

def palloc.nbig() -> U32: palloc.nbig.go(PALLOC_LEN(), PALLOC_NLV(), 0)

def va.shifts() -> List<&2, U32>: [VA_SHIFT0(), VA_SHIFT1(), VA_SHIFT2(), VA_SHIFT3()]

def mods.names.at(+nb: String) -> List<&2, String>:
  List.append(&2, String, mods.names(), [nb])

def mods.names6(maj: U32, min: U32, rev: U32) -> List<&2, String>:
  mods.names.at(mods.nb(maj, min, rev))

def mods.n_of(add: Bool) -> U32: Bool.pick(U32, add, 7, 6)


def aid.list4(+flags: List<&2, U32>) -> List<&2, U32>:
  aid.keep(3n, 1, 3, flags, [0])
