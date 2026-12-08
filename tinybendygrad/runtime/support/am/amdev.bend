# THE DEVICE SIDE OF `/dev/kfd`, which is NOT the /dev/kfd surface. `ops_amd.py:579-735`

#   * tinygrad/runtime/support/am/amdev.py:364's window is `(10 << 10)` bytes -- upstream's `tmr_size` -- so a `table_list[].offset` past it
import ../../../helpers.bend as H

def MMIOV_FUNC_IDENTIFIER() -> U32: 3557
# :163 the 2-byte mailbox view at the control register's byte offset.
def NV_MAIBOX_CONTROL_TRN_OFFSET_BYTE() -> U32: 14712
# :272 `self.mmio[am.mmMAILBOX_MSGBUF_TRN_DW0 + i]` for i in 0..3.
def MAILBOX_MSGBUF_TRN_DW0() -> U32: 3670
# :278 `self.mmio[am.mmMAILBOX_MSGBUF_RCV_DW0]`.
def MAILBOX_MSGBUF_RCV_DW0() -> U32: 3674
# :164/:257/:266-267 the two mailbox requests, and :279 the READY the PF writes.
def IDH_REQ_GPU_INIT_ACCESS() -> U32: 1
def IDH_REQ_GPU_FINI_ACCESS() -> U32: 3
def IDH_READY_TO_ACCESS_GPU() -> U32: 1
# :271/:275 the three `wait_cond` timeouts, in ms.
def MAILBOX_CLEAR_MS() -> U32: 1000
def MAILBOX_ACK_TIMEDOUT() -> U32: 500
def MAILBOX_MSG_TIMEDOUT() -> U32: 15000
# :131/:133 the two PTE bits, and :135/:136 the two level ids.
def AMDGPU_PTE_VALID() -> U32: 1
def AMDGPU_PTE_SYSTEM() -> U32: 2
def AMDGPU_VM_PTB() -> U32: 3
def AMDGPU_VM_PDB2() -> U32: 0
def IP_DISCOVERY() -> U32: 0
def HARVEST_INFO() -> U32: 2
def GC() -> U32: 1
def BINARY_SIGNATURE() -> U32: 673256455
def DISCOVERY_TABLE_SIGNATURE() -> U32: 1396985929
def HARVEST_TABLE_SIGNATURE() -> U32: 1448231240
# :379 `for hw_ip in range(1, am.MAX_HWIP)` -- the UPPER bound, exclusive.
def MAX_HWIP() -> U32: 35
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
def PCI_COMMAND() -> U32: 4
def PCI_COMMAND_MASTER() -> U32: 4
# :145 `AMDev.Version`, written to regSCRATCH_REG7 at :222 and read at :183/:189.
def AMDEV_VERSION() -> U32: 2684354573
# amdev.py:358 -- "NOTE: Fixed register to query memory size without known ip
def MMRCC_CONFIG_MEMSIZE() -> U32: 3555
# :362 `tmr_offset, tmr_size = self.vram_size - (64 << 10), (10 << 10)`.
def TMR_OFF_KB() -> U32: 64
def TMR_SZ_KB() -> U32: 10
# :360 `<< 20` -- the memory size is in MiB.
def VRAM_SHIFT() -> U32: 20
# :232 the MemoryManager's seven literal arguments.
def VA_BITS() -> U32: 48
def BOOT_SIZE() -> U32: 3145728
# :397 the two reserved-vram sizes.
def RESERVED_BIG() -> U32: 402653184
def RESERVED_SMALL() -> U32: 67108864
def PTE_ADDR_MASK_LO() -> U32: 4294963200
def PTE_ADDR_MASK_HI() -> U32: 65535
# :352 the VRAM window's `(caddr & 0x7FFFFFFF) | 0x80000000` and its :351/:353 peers.
def VRAM_WIN_FLAG() -> U32: 2147483648
def VRAM_WIN_MASK() -> U32: 2147483647
def RREG_LO() -> U32: 0
def RREG_HI() -> U32: 6
def RREG_DATA() -> U32: 1
def P2S_TABLE_ID_X() -> U32: 1345475416
# :150/:151/:154 the ASPM capability walk.
def ASPM_CAP0() -> U32: 52
def ASPM_MASK() -> U32: 252
def ASPM_LINK_CAP() -> U32: 16
def ASPM_LNKCTL() -> U32: 16
def ASPM_LNKCTL_MASK() -> U32: 4294967292
# :320 `0x1 << 28 if read else 0`, :322's poll mask and :324's error mask.
def RLCG_READ_BIT() -> U32: 1
def RLCG_READ_SHIFT() -> U32: 28
def RLCG_RSV_MASK() -> U32: 1048575
def RLCG_ERR_MASK() -> U32: 251658240
# :341 `((aid & 0b11) << 32) | (1 << 34)`, and :343's `& 0xff`.
def PCIE_AID_MASK() -> U32: 3
def PCIE_AID_SHIFT() -> U32: 32
def PCIE_EXT_SHIFT() -> U32: 34
def PCIE_HI_MASK() -> U32: 255
# :348/:350 the `_read_vram` alignment and step.
def VRAM_WIN_STEP() -> U32: 4
def HARVEST_BYTES() -> U32: 136
def HARVEST_ENTS() -> U32: 32
# :417-421 the AID alive-mask set, and :419's group width.
def AID_ALIVE_F() -> U32: 15
def AID_ALIVE_3() -> U32: 3
def AID_ALIVE_C() -> U32: 12
def AID_GROUP() -> U32: 4
# :272 `(req, 0, 0, 0)` -- the mailbox word count.
def MAILBOX_NWORDS() -> Nat: 4n
# :125-126 `AddrSpace.SYS` / `AddrSpace.PHYS`, and :136's `lv >=` on them.
def ADDRSPACE_SYS() -> U32: 2
def ADDRSPACE_PHYS() -> U32: 1
def VA_SHIFT0() -> U32: 12
def VA_SHIFT1() -> U32: 21
def VA_SHIFT2() -> U32: 30
def VA_SHIFT3() -> U32: 39
def PALLOC_NLV() -> U32: 27
def PALLOC_LEN() -> Nat: 28n
def PALLOC_BIG_I() -> U32: 9
def PALLOC_SMALL() -> U32: 4096
def PALLOC_BIG() -> U32: 2097152

def sf.common_firmware_header.names() -> List<&2, String>: ["size_bytes", "header_size_bytes", "header_version_major", "header_version_minor", "ip_version_major", "ip_version_minor", "ucode_version", "ucode_size_bytes", "ucode_array_offset_bytes", "crc32"]
def sf.common_firmware_header.offs() -> List<&2, U32>: [0, 4, 8, 10, 12, 14, 16, 20, 24, 28]
def sf.common_firmware_header.onnames() -> List<&2, String>: ["size_bytes", "header_size_bytes", "header_version_major", "header_version_minor", "ip_version_major", "ip_version_minor", "ucode_version", "ucode_size_bytes", "ucode_array_offset_bytes", "crc32"]
def sf.common_firmware_header.n() -> U32: 10
def sf.common_firmware_header.nscalar() -> U32: 10
def sf.common_firmware_header.size() -> U32: 32
def sf.common_firmware_header.maxoff() -> U32: 28

# :365 the discovery image's root; table_list is indexed by IP_DISCOVERY/HARVEST_INFO/GC
def sf.binary_header.names() -> List<&2, String>: ["binary_signature", "version_major", "version_minor", "binary_checksum", "binary_size", "table_list"]
def sf.binary_header.offs() -> List<&2, U32>: [0, 4, 6, 8, 10]
def sf.binary_header.onnames() -> List<&2, String>: ["binary_signature", "version_major", "version_minor", "binary_checksum", "binary_size"]
def sf.binary_header.n() -> U32: 6
def sf.binary_header.nscalar() -> U32: 5
def sf.binary_header.size() -> U32: 60
def sf.binary_header.maxoff() -> U32: 10

def sf.ip_discovery_header.names() -> List<&2, String>: ["signature", "version", "size", "id", "num_dies", "die_info", "padding", "base_addr_64_bit", "reserved", "reserved2"]
def sf.ip_discovery_header.offs() -> List<&2, U32>: [0, 4, 6, 8, 12, 79]
def sf.ip_discovery_header.onnames() -> List<&2, String>: ["signature", "version", "size", "id", "num_dies", "reserved2"]
def sf.ip_discovery_header.n() -> U32: 10
def sf.ip_discovery_header.nscalar() -> U32: 6
def sf.ip_discovery_header.size() -> U32: 80
def sf.ip_discovery_header.maxoff() -> U32: 79

def sf.die_header.names() -> List<&2, String>: ["die_id", "num_ips"]
def sf.die_header.offs() -> List<&2, U32>: [0, 2]
def sf.die_header.onnames() -> List<&2, String>: ["die_id", "num_ips"]
def sf.die_header.n() -> U32: 2
def sf.die_header.nscalar() -> U32: 2
def sf.die_header.size() -> U32: 4
def sf.die_header.maxoff() -> U32: 2

def sf.ip_v4.names() -> List<&2, String>: ["hw_id", "instance_number", "num_base_address", "major", "minor", "revision"]
def sf.ip_v4.offs() -> List<&2, U32>: [0, 2, 3, 4, 5, 6]
def sf.ip_v4.onnames() -> List<&2, String>: ["hw_id", "instance_number", "num_base_address", "major", "minor", "revision"]
def sf.ip_v4.n() -> U32: 6
def sf.ip_v4.nscalar() -> U32: 6
def sf.ip_v4.size() -> U32: 7
def sf.ip_v4.maxoff() -> U32: 6

# :395-396 the GC table, re-read as struct_gc_info_v{major}_{minor}
def sf.gc_info_v1_0.names() -> List<&2, String>: ["header", "gc_num_se", "gc_num_wgp0_per_sa", "gc_num_wgp1_per_sa", "gc_num_rb_per_se", "gc_num_gl2c", "gc_num_gprs", "gc_num_max_gs_thds", "gc_gs_table_depth", "gc_gsprim_buff_depth", "gc_parameter_cache_depth", "gc_double_offchip_lds_buffer", "gc_wave_size", "gc_max_waves_per_simd", "gc_max_scratch_slots_per_cu", "gc_lds_size", "gc_num_sc_per_se", "gc_num_sa_per_se", "gc_num_packer_per_sc", "gc_num_gl2a"]
def sf.gc_info_v1_0.offs() -> List<&2, U32>: [0, 12, 16, 20, 24, 28, 32, 36, 40, 44, 48, 52, 56, 60, 64, 68, 72, 76, 80, 84]
def sf.gc_info_v1_0.onnames() -> List<&2, String>: ["header", "gc_num_se", "gc_num_wgp0_per_sa", "gc_num_wgp1_per_sa", "gc_num_rb_per_se", "gc_num_gl2c", "gc_num_gprs", "gc_num_max_gs_thds", "gc_gs_table_depth", "gc_gsprim_buff_depth", "gc_parameter_cache_depth", "gc_double_offchip_lds_buffer", "gc_wave_size", "gc_max_waves_per_simd", "gc_max_scratch_slots_per_cu", "gc_lds_size", "gc_num_sc_per_se", "gc_num_sa_per_se", "gc_num_packer_per_sc", "gc_num_gl2a"]
def sf.gc_info_v1_0.n() -> U32: 20
def sf.gc_info_v1_0.nscalar() -> U32: 20
def sf.gc_info_v1_0.size() -> U32: 88
def sf.gc_info_v1_0.maxoff() -> U32: 84

# :37 ONE entry of the SOS bin array; the four members are read at :38-39
def sf.psp_fw_bin_desc.names() -> List<&2, String>: ["fw_type", "fw_version", "offset_bytes", "size_bytes"]
def sf.psp_fw_bin_desc.offs() -> List<&2, U32>: [0, 4, 8, 12]
def sf.psp_fw_bin_desc.onnames() -> List<&2, String>: ["fw_type", "fw_version", "offset_bytes", "size_bytes"]
def sf.psp_fw_bin_desc.n() -> U32: 4
def sf.psp_fw_bin_desc.nscalar() -> U32: 4
def sf.psp_fw_bin_desc.size() -> U32: 16
def sf.psp_fw_bin_desc.maxoff() -> U32: 12

# :51 one soft-pptable entry; :53 matches `id` against the P2S magic
def sf.smc_soft_pptable_entry.names() -> List<&2, String>: ["id", "ppt_offset_bytes", "ppt_size_bytes"]
def sf.smc_soft_pptable_entry.offs() -> List<&2, U32>: [0, 4, 8]
def sf.smc_soft_pptable_entry.onnames() -> List<&2, String>: ["id", "ppt_offset_bytes", "ppt_size_bytes"]
def sf.smc_soft_pptable_entry.n() -> U32: 3
def sf.smc_soft_pptable_entry.nscalar() -> U32: 3
def sf.smc_soft_pptable_entry.size() -> U32: 12
def sf.smc_soft_pptable_entry.maxoff() -> U32: 8

# :33-36 psp_fw_bin_count and, when header_version_minor == 1, psp_aux_fw_bin_index
def sf.psp_firmware_v2_1.names() -> List<&2, String>: ["header", "psp_fw_bin_count", "psp_aux_fw_bin_index", "psp_fw_bin"]
def sf.psp_firmware_v2_1.offs() -> List<&2, U32>: [0, 32, 36]
def sf.psp_firmware_v2_1.onnames() -> List<&2, String>: ["header", "psp_fw_bin_count", "psp_aux_fw_bin_index"]
def sf.psp_firmware_v2_1.n() -> U32: 4
def sf.psp_firmware_v2_1.nscalar() -> U32: 3
def sf.psp_firmware_v2_1.size() -> U32: 56
def sf.psp_firmware_v2_1.maxoff() -> U32: 36

# :47-51 pptable_count and pptable_entry_offset; the v1_0 prefix is at 0
def sf.smc_firmware_v2_1.names() -> List<&2, String>: ["v1_0", "pptable_count", "pptable_entry_offset"]
def sf.smc_firmware_v2_1.offs() -> List<&2, U32>: [0, 36, 40]
def sf.smc_firmware_v2_1.onnames() -> List<&2, String>: ["v1_0", "pptable_count", "pptable_entry_offset"]
def sf.smc_firmware_v2_1.n() -> U32: 3
def sf.smc_firmware_v2_1.nscalar() -> U32: 3
def sf.smc_firmware_v2_1.size() -> U32: 44
def sf.smc_firmware_v2_1.maxoff() -> U32: 40

# :57-60 the v1 arm: header.ucode_array_offset_bytes and header.ucode_size_bytes
def sf.sdma_firmware_v1_0.names() -> List<&2, String>: ["header", "ucode_feature_version", "ucode_change_version", "jt_offset", "jt_size"]
def sf.sdma_firmware_v1_0.offs() -> List<&2, U32>: [0, 32, 36, 40, 44]
def sf.sdma_firmware_v1_0.onnames() -> List<&2, String>: ["header", "ucode_feature_version", "ucode_change_version", "jt_offset", "jt_size"]
def sf.sdma_firmware_v1_0.n() -> U32: 5
def sf.sdma_firmware_v1_0.nscalar() -> U32: 5
def sf.sdma_firmware_v1_0.size() -> U32: 48
def sf.sdma_firmware_v1_0.maxoff() -> U32: 44

def sf.sdma_firmware_v2_0.names() -> List<&2, String>: ["header", "ucode_feature_version", "ctx_ucode_size_bytes", "ctx_jt_offset", "ctx_jt_size", "ctl_ucode_offset", "ctl_ucode_size_bytes", "ctl_jt_offset", "ctl_jt_size"]
def sf.sdma_firmware_v2_0.offs() -> List<&2, U32>: [0, 32, 36, 40, 44, 48, 52, 56, 60]
def sf.sdma_firmware_v2_0.onnames() -> List<&2, String>: ["header", "ucode_feature_version", "ctx_ucode_size_bytes", "ctx_jt_offset", "ctx_jt_size", "ctl_ucode_offset", "ctl_ucode_size_bytes", "ctl_jt_offset", "ctl_jt_size"]
def sf.sdma_firmware_v2_0.n() -> U32: 9
def sf.sdma_firmware_v2_0.nscalar() -> U32: 9
def sf.sdma_firmware_v2_0.size() -> U32: 64
def sf.sdma_firmware_v2_0.maxoff() -> U32: 60

def sf.gfx_firmware_v1_0.names() -> List<&2, String>: ["header", "ucode_feature_version", "jt_offset", "jt_size"]
def sf.gfx_firmware_v1_0.offs() -> List<&2, U32>: [0, 32, 36, 40]
def sf.gfx_firmware_v1_0.onnames() -> List<&2, String>: ["header", "ucode_feature_version", "jt_offset", "jt_size"]
def sf.gfx_firmware_v1_0.n() -> U32: 4
def sf.gfx_firmware_v1_0.nscalar() -> U32: 4
def sf.gfx_firmware_v1_0.size() -> U32: 44
def sf.gfx_firmware_v1_0.maxoff() -> U32: 40

def sf.gfx_firmware_v2_0.names() -> List<&2, String>: ["header", "ucode_feature_version", "ucode_size_bytes", "ucode_offset_bytes", "data_size_bytes", "data_offset_bytes", "ucode_start_addr_lo", "ucode_start_addr_hi"]
def sf.gfx_firmware_v2_0.offs() -> List<&2, U32>: [0, 32, 36, 40, 44, 48, 52, 56]
def sf.gfx_firmware_v2_0.onnames() -> List<&2, String>: ["header", "ucode_feature_version", "ucode_size_bytes", "ucode_offset_bytes", "data_size_bytes", "data_offset_bytes", "ucode_start_addr_lo", "ucode_start_addr_hi"]
def sf.gfx_firmware_v2_0.n() -> U32: 8
def sf.gfx_firmware_v2_0.nscalar() -> U32: 8
def sf.gfx_firmware_v2_0.size() -> U32: 60
def sf.gfx_firmware_v2_0.maxoff() -> U32: 56

# :86-88 IMU_I at iram and IMU_D at iram_offset + iram_size
def sf.imu_firmware_v1_0.names() -> List<&2, String>: ["header", "imu_iram_ucode_size_bytes", "imu_iram_ucode_offset_bytes", "imu_dram_ucode_size_bytes", "imu_dram_ucode_offset_bytes"]
def sf.imu_firmware_v1_0.offs() -> List<&2, U32>: [0, 32, 36, 40, 44]
def sf.imu_firmware_v1_0.onnames() -> List<&2, String>: ["header", "imu_iram_ucode_size_bytes", "imu_iram_ucode_offset_bytes", "imu_dram_ucode_size_bytes", "imu_dram_ucode_offset_bytes"]
def sf.imu_firmware_v1_0.n() -> U32: 5
def sf.imu_firmware_v1_0.nscalar() -> U32: 5
def sf.imu_firmware_v1_0.size() -> U32: 48
def sf.imu_firmware_v1_0.maxoff() -> U32: 44

# :95-97 the three LIST_SRM_CNTL/LIST_GPM_MEM/LIST_SRM_MEM save-restore pairs
def sf.rlc_firmware_v2_1.names() -> List<&2, String>: ["v2_0", "reg_list_format_direct_reg_list_length", "save_restore_list_cntl_ucode_ver", "save_restore_list_cntl_feature_ver", "save_restore_list_cntl_size_bytes", "save_restore_list_cntl_offset_bytes", "save_restore_list_gpm_ucode_ver", "save_restore_list_gpm_feature_ver", "save_restore_list_gpm_size_bytes", "save_restore_list_gpm_offset_bytes", "save_restore_list_srm_ucode_ver", "save_restore_list_srm_feature_ver", "save_restore_list_srm_size_bytes", "save_restore_list_srm_offset_bytes"]
def sf.rlc_firmware_v2_1.offs() -> List<&2, U32>: [0, 104, 108, 112, 116, 120, 124, 128, 132, 136, 140, 144, 148, 152]
def sf.rlc_firmware_v2_1.onnames() -> List<&2, String>: ["v2_0", "reg_list_format_direct_reg_list_length", "save_restore_list_cntl_ucode_ver", "save_restore_list_cntl_feature_ver", "save_restore_list_cntl_size_bytes", "save_restore_list_cntl_offset_bytes", "save_restore_list_gpm_ucode_ver", "save_restore_list_gpm_feature_ver", "save_restore_list_gpm_size_bytes", "save_restore_list_gpm_offset_bytes", "save_restore_list_srm_ucode_ver", "save_restore_list_srm_feature_ver", "save_restore_list_srm_size_bytes", "save_restore_list_srm_offset_bytes"]
def sf.rlc_firmware_v2_1.n() -> U32: 14
def sf.rlc_firmware_v2_1.nscalar() -> U32: 14
def sf.rlc_firmware_v2_1.size() -> U32: 156
def sf.rlc_firmware_v2_1.maxoff() -> U32: 152

# :100-101 the IRAM and DRAM_BOOT pairs
def sf.rlc_firmware_v2_2.names() -> List<&2, String>: ["v2_1", "rlc_iram_ucode_size_bytes", "rlc_iram_ucode_offset_bytes", "rlc_dram_ucode_size_bytes", "rlc_dram_ucode_offset_bytes"]
def sf.rlc_firmware_v2_2.offs() -> List<&2, U32>: [0, 156, 160, 164, 168]
def sf.rlc_firmware_v2_2.onnames() -> List<&2, String>: ["v2_1", "rlc_iram_ucode_size_bytes", "rlc_iram_ucode_offset_bytes", "rlc_dram_ucode_size_bytes", "rlc_dram_ucode_offset_bytes"]
def sf.rlc_firmware_v2_2.n() -> U32: 5
def sf.rlc_firmware_v2_2.nscalar() -> U32: 5
def sf.rlc_firmware_v2_2.size() -> U32: 172
def sf.rlc_firmware_v2_2.maxoff() -> U32: 168

# :104-107 the P and V pairs
def sf.rlc_firmware_v2_3.names() -> List<&2, String>: ["v2_2", "rlcp_ucode_version", "rlcp_ucode_feature_version", "rlcp_ucode_size_bytes", "rlcp_ucode_offset_bytes", "rlcv_ucode_version", "rlcv_ucode_feature_version", "rlcv_ucode_size_bytes", "rlcv_ucode_offset_bytes"]
def sf.rlc_firmware_v2_3.offs() -> List<&2, U32>: [0, 172, 176, 180, 184, 188, 192, 196, 200]
def sf.rlc_firmware_v2_3.onnames() -> List<&2, String>: ["v2_2", "rlcp_ucode_version", "rlcp_ucode_feature_version", "rlcp_ucode_size_bytes", "rlcp_ucode_offset_bytes", "rlcv_ucode_version", "rlcv_ucode_feature_version", "rlcv_ucode_size_bytes", "rlcv_ucode_offset_bytes"]
def sf.rlc_firmware_v2_3.n() -> U32: 9
def sf.rlc_firmware_v2_3.nscalar() -> U32: 9
def sf.rlc_firmware_v2_3.size() -> U32: 204
def sf.rlc_firmware_v2_3.maxoff() -> U32: 200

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
  Bool.pick(U32, v.p2_in_94_95(maj, min), RESERVED_BIG(), RESERVED_SMALL())


type Call is Data:
  Call{k: U32, a: U32, b: U32, c: U32}

type Tr is Data:
  Tr{calls: List<&2, Call>, refused: Bool, nth: U32, at: U32}

def Tr.of() -> Tr: Tr{Nil{}, False{}, 0, 0}
def Tr.of.at(n: U32) -> Tr: Tr{Nil{}, False{}, 0, n}

def Tr.calls(t: Tr) -> List<&2, Call>:
  match t:
    case Tr{calls, refused, nth, at}: calls

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, refused, nth, at}: refused

def Tr.fail_at(t: Tr, n: U32) -> Tr:
  match t:
    case Tr{calls, refused, nth, at}: Tr{calls, refused, nth, n}

def Tr.here(t: Tr) -> U32: U32.from_nat(List.length(&2, Call, Tr.calls(t)))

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


def OP_CFG_RD() -> U32: 0
def OP_CFG_WR() -> U32: 1
def OP_MB_RD() -> U32: 2
def OP_MB_WR() -> U32: 3
def OP_MM_RD() -> U32: 4
def OP_MM_WR() -> U32: 5
def OP_WREG() -> U32: 6
def OP_RREG() -> U32: 7
def OP_PAIR_LO() -> U32: 8
def OP_PAIR_HI() -> U32: 9
def OP_REG_WR() -> U32: 10
def OP_REG_RD() -> U32: 11
def OP_WAIT() -> U32: 12

def REG_GRBM_GFX_CNTL() -> U32: 0
def REG_GRBM_GFX_INDEX() -> U32: 1
# :322/:326 the two scratch registers the gateway answers through.
def REG_SCRATCH_REG0() -> U32: 2
def REG_SCRATCH_REG1() -> U32: 3
# :317 the two scratch registers the GRBM shortcut selects between.
def REG_SCRATCH_REG2() -> U32: 4
def REG_SCRATCH_REG3() -> U32: 5
# :321 the spare interrupt that kicks the gateway.
def REG_RLC_SPARE_INT() -> U32: 6
# :333/:337 the indirect index/data pair.
def REG_RSMU_INDEX() -> U32: 7
def REG_RSMU_DATA() -> U32: 8
# :342-345 the PCIe indirect index/data pair and its high half.
def REG_PCIE_INDEX2() -> U32: 9
def REG_PCIE_INDEX2_HI() -> U32: 10
def REG_PCIE_DATA2() -> U32: 11

def Tr.rd_cfg(addr: U32, size: U32, t: Tr) -> Tr: Tr.emit(OP_CFG_RD(), addr, size, 0, t)
def Tr.wr_cfg(addr: U32, size: U32, val: U32, t: Tr) -> Tr: Tr.emit(OP_CFG_WR(), addr, size, val, t)
def Tr.mb_rd(slot: U32, t: Tr) -> Tr: Tr.emit(OP_MB_RD(), slot, 0, 0, t)
def Tr.mb_wr(slot: U32, val: U32, t: Tr) -> Tr: Tr.emit(OP_MB_WR(), slot, 0, val, t)
def Tr.mm_rd(addr: U32, t: Tr) -> Tr: Tr.emit(OP_MM_RD(), addr, 4, 0, t)
def Tr.mm_wr(addr: U32, val: U32, t: Tr) -> Tr: Tr.emit(OP_MM_WR(), addr, 4, val, t)
def Tr.wreg(reg: U32, val: U32, t: Tr) -> Tr: Tr.emit(OP_WREG(), reg, 4, val, t)
def Tr.rreg(reg: U32, t: Tr) -> Tr: Tr.emit(OP_RREG(), reg, 4, 0, t)
def Tr.pair(slot: U32, val: U32, t: Tr) -> Tr: Tr.emit(Bool.pick(U32, U32.is_eq(slot, 0), OP_PAIR_LO(), OP_PAIR_HI()), 0, 4, val, t)
def Tr.reg_wr(reg: U32, val: U32, t: Tr) -> Tr: Tr.emit(OP_REG_WR(), reg, 4, val, t)
def Tr.reg_rd(reg: U32, t: Tr) -> Tr: Tr.emit(OP_REG_RD(), reg, 4, 0, t)
def Tr.wait(value: U32, tmo: U32, t: Tr) -> Tr: Tr.emit(OP_WAIT(), value, tmo, 0, t)

def mb.poll_mask() -> U32: 2
def mb.poll(slot: U32, mm: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, mm, Tr.mm_rd(MAILBOX_MSGBUF_RCV_DW0(), t), Tr.mb_rd(slot, t))

def Call.k(c: Call) -> U32:
  match c:
    case Call{k, a, b, c}: k

def Call.a(c: Call) -> U32:
  match c:
    case Call{k, a, b, c}: a

def Call.b(c: Call) -> U32:
  match c:
    case Call{k, a, b, c}: b

def Call.c(c: Call) -> U32:
  match c:
    case Call{k, a, b, c}: c


def Tr.n(t: Tr) -> U32: U32.from_nat(List.length(&2, Call, Tr.calls(t)))

def Tr.count.go(n: Nat, +k: U32, cs: List<&2, Call>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match cs:
        case Nil{}: got
        case Call{kk, aa, bb, cc} <> t: Tr.count.go(m, k, t,
          U32.add(got, Bool.to_u32(U32.is_eq(kk, k))))

def Tr.count(k: U32, +cs: List<&2, Call>) -> U32:
  Tr.count.go(List.length(&2, Call, cs), k, cs, 0)

def Tr.addrs.go(n: Nat, +k: U32, cs: List<&2, Call>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{kk, aa, bb, cc} <> t: Tr.addrs.go(m, k, t,
          Bool.pick(List<&2, U32>, U32.is_eq(kk, k),
            List.append(&2, U32, acc, [aa]), acc))

def Tr.addrs(k: U32, +cs: List<&2, Call>) -> List<&2, U32>:
  Tr.addrs.go(List.length(&2, Call, cs), k, cs, Nil{})

def Tr.vals.go(n: Nat, +k: U32, cs: List<&2, Call>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{kk, aa, bb, cc} <> t: Tr.vals.go(m, k, t,
          Bool.pick(List<&2, U32>, U32.is_eq(kk, k),
            List.append(&2, U32, acc, [cc]), acc))

def Tr.vals(k: U32, +cs: List<&2, Call>) -> List<&2, U32>:
  Tr.vals.go(List.length(&2, Call, cs), k, cs, Nil{})

def Tr.sizes.go(n: Nat, +k: U32, cs: List<&2, Call>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{kk, aa, bb, cc} <> t: Tr.sizes.go(m, k, t,
          Bool.pick(List<&2, U32>, U32.is_eq(kk, k),
            List.append(&2, U32, acc, [bb]), acc))

def Tr.sizes(k: U32, +cs: List<&2, Call>) -> List<&2, U32>:
  Tr.sizes.go(List.length(&2, Call, cs), k, cs, Nil{})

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

def Tr.seq(+cs: List<&2, Call>, +pat: List<&2, Call>) -> Bool:
  Tr.seq.go(List.length(&2, Call, cs), List.length(&2, Call, pat), cs, pat, 0n)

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
    U32.is_ne(aspm.at(links, i), ASPM_LINK_CAP()))

# the three things the body does, each gated by the condition. a `Bool.pick`
def aspm.take(+seen: List<&2, U32>, more: Bool, +cap: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, more, aspm.seen_add(seen, cap), seen)

def aspm.advance(+nexts: List<&2, U32>, more: Bool, +cap: U32, i: Nat) -> U32:
  Bool.pick(U32, more, U32.and(aspm.at(nexts, i), ASPM_MASK()), cap)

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
        Tr.wr_cfg(U32.add(cap, ASPM_LNKCTL()), 2, U32.and(raw, ASPM_LNKCTL_MASK()),
          Tr.rd_cfg(U32.add(cap, ASPM_LNKCTL()), 2, t)),
        t)

def aspm.cap_of(g: Go) -> U32:
  match g:
    case Go{cap, seen, t}: cap

def aspm.seen_of(+g: Go) -> List<&2, U32>:
  match g:
    case Go{cap, +seen, t}: seen

def aspm.t_of(g: Go) -> Tr:
  match g:
    case Go{cap, seen, +t}: t

def aspm.walk(first: U32, +links: List<&2, U32>, +nexts: List<&2, U32>, raw: U32, t: Tr) -> Tr:
  aspm.flush(aspm.go(List.length(&2, U32, links), links, nexts, Nil{},
    U32.and(first, ASPM_MASK()), 0n, Tr.rd_cfg(ASPM_CAP0(), 1, t)), raw)

def mb.first() -> U32: MAILBOX_MSGBUF_TRN_DW0()
def mb.last() -> U32: U32.add(MAILBOX_MSGBUF_TRN_DW0(), 3)

def mb.word_of(req: U32, addr: U32) -> U32:
  Bool.pick(U32, U32.is_eq(addr, mb.first()), req, 0)

def mb.msgbuf(i: Nat, +req: U32, +addr: U32, +t: Tr) -> Tr:
  match i:
    case 0n: t
    case 1n+m: mb.msgbuf(m, req, U32.add(addr, 1), Tr.mm_wr(addr, mb.word_of(req, addr), t))

def MB_WAIT_CLEAR() -> U32: 0
def MB_WAIT_ACK() -> U32: 2
def MB_WAIT_READY() -> U32: 1

def mb.req(wait_ready: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, wait_ready,
    Tr.mb_wr(1, 2,
      Tr.wait(MB_WAIT_READY(), MAILBOX_MSG_TIMEDOUT(),
        mb.poll(0, True{}, Tr.mb_wr(0, 0, t)))),
    Tr.mb_wr(0, 0, t))

# THE WHOLE OF `_vf_mailbox_request`, in order.
def mb.request(+req: U32, wait_ready: Bool, +t: Tr) -> Tr:
  mb.msgbuf(MAILBOX_NWORDS(), req, mb.first(),
    mb.req(wait_ready,
      Tr.wait(MB_WAIT_ACK(), MAILBOX_ACK_TIMEDOUT(),
        Tr.mb_wr(0, 1,
          mb.poll(0, False{},
            Tr.mb_wr(0, 0,
              mb.poll(0, False{},
                Tr.wait(MB_WAIT_CLEAR(), MAILBOX_CLEAR_MS(), t))))))))

# amdev.py:254 -- "a VF may only touch the engines inside an access window, take
def mb.lease(req: U32) -> U32: U32.add(req, 1)


def rv.hi(caddr: U32) -> U32: U32.shrn(caddr, 31n)
def rv.lo(caddr: U32) -> U32: U32.or(U32.and(caddr, VRAM_WIN_MASK()), VRAM_WIN_FLAG())

def rv.word(+caddr: U32, t: Tr) -> Tr:
  Tr.rreg(RREG_DATA(), Tr.wreg(RREG_LO(), rv.lo(caddr), Tr.wreg(RREG_HI(), rv.hi(caddr), t)))

def rv.go(n: Nat, +caddr: U32, +t: Tr) -> Tr:
  match n:
    case 0n: t
    case 1n+m: rv.go(m, U32.add(caddr, VRAM_WIN_STEP()), rv.word(caddr, t))

def rv.read(+addr: U32, +size: U32, +t: Tr) -> Tr:
  Bool.pick(Tr, Bool.and(U32.is_eq(U32.and(addr, VRAM_WIN_STEP()), 0),
                         U32.is_eq(U32.and(size, VRAM_WIN_STEP()), 0)),
    rv.go(U32.to_nat(U32.div(size, VRAM_WIN_STEP())), addr, t),
    Tr.refuse(t))


def pc.has_aid(aid: U32) -> Bool: U32.is_gt(aid, 0)

# the INDEX the PCIe window computes, as its two words.
def pc.addr_hi(+reg: U32, +aid: U32) -> U32:
  Bool.pick(U32, pc.has_aid(aid),
    U32.or(U32.and(aid, PCIE_AID_MASK()),
      U32.shln(1, U32.to_nat(U32.sub(PCIE_EXT_SHIFT(), PCIE_AID_SHIFT())))), 0)

def pc.addr_lo(reg: U32, aid: U32) -> U32: U32.shln(reg, 2n)

def pc.has_hi(hi: U32) -> Bool: U32.is_gt(hi, 0)
def pc.mask_hi(hi: U32) -> U32: U32.and(hi, PCIE_HI_MASK())

def pc.write(+reg: U32, +val: U32, +aid: U32, +t: Tr) -> Tr:
  Bool.pick(Tr, pc.has_hi(pc.addr_hi(reg, aid)),
    Tr.reg_wr(REG_PCIE_INDEX2_HI(), 0,
      Tr.reg_wr(REG_PCIE_DATA2(), val,
        Tr.reg_wr(REG_PCIE_INDEX2_HI(), pc.mask_hi(pc.addr_hi(reg, aid)),
          Tr.reg_wr(REG_PCIE_INDEX2(), pc.addr_lo(reg, aid), t)))),
    Tr.reg_wr(REG_PCIE_DATA2(), val, Tr.reg_wr(REG_PCIE_INDEX2(), pc.addr_lo(reg, aid), t)))

# :333-338, the PF indirect window: `INDEX = reg * 4` then the DATA read/write.
def pc.index(reg: U32) -> U32: U32.shln(reg, 2n)

def pc.wreg(reg: U32, val: U32, t: Tr) -> Tr:
  Tr.reg_wr(REG_RSMU_DATA(), val, Tr.reg_wr(REG_RSMU_INDEX(), pc.index(reg), t))

def pc.rreg(reg: U32, t: Tr) -> Tr:
  Tr.reg_rd(REG_RSMU_DATA(), Tr.reg_wr(REG_RSMU_INDEX(), pc.index(reg), t))

def pc.rreg2(reg: U32, t: Tr) -> Tr:
  Tr.reg_rd(REG_RSMU_DATA(), Tr.reg_wr(REG_RSMU_INDEX(), pc.index(reg), t))

# amdev.py:316 -- "the rlc gateway takes the grbm selection through its own
def rlcg.base_cntl() -> U32: 0
def rlcg.base_index() -> U32: 65536

def rlcg.is_grbm(+addr: U32, +inst: U32) -> Bool:
  Bool.or(U32.is_eq(addr, U32.add(rlcg.base_cntl(), U32.shln(inst, 16n))),
          U32.is_eq(addr, U32.add(rlcg.base_index(), U32.shln(inst, 16n))))

def rlcg.scratch_of(+addr: U32, +inst: U32) -> U32:
  Bool.pick(U32, U32.is_eq(addr, U32.add(rlcg.base_cntl(), U32.shln(inst, 16n))),
    REG_SCRATCH_REG2(), REG_SCRATCH_REG3())

# the 64-bit scratch word: `(addr | (0x1 << 28 if read else 0)) << 32 | val`.
def rlcg.pair_hi(+addr: U32, read: Bool) -> U32:
  Bool.pick(U32, read, U32.or(addr, U32.shln(RLCG_READ_BIT(), U32.to_nat(RLCG_READ_SHIFT()))), addr)

def rlcg.write(lo: U32, hi: U32, t: Tr) -> Tr: Tr.pair(1, hi, Tr.pair(0, lo, t))

def rlcg.access(addr: U32, val: U32, read: Bool, t: Tr) -> Tr:
  rlcg.write(val, rlcg.pair_hi(addr, read), Tr.reg_rd(REG_SCRATCH_REG0(),
    Tr.wait(0, 0, Tr.reg_wr(REG_RLC_SPARE_INT(), 1, Tr.reg_rd(REG_RLC_SPARE_INT(), t)))))

def aid.slot(i: U32) -> U32: U32.and(i, 3)
def aid.of(i: U32) -> U32: U32.shrn(i, 2n)

# the four slots: `sum(1 << slot)` over which of them are live.
def AID_SLOT0() -> U32: 1
def AID_SLOT1() -> U32: 2
def AID_SLOT2() -> U32: 4
def AID_SLOT3() -> U32: 8

def aid.is_mask(m: U32, x: U32) -> Bool: U32.is_eq(m, x)

def aid.alive(+mask: U32) -> Bool:
  Bool.or(aid.is_mask(mask, AID_ALIVE_F()),
    Bool.or(aid.is_mask(mask, AID_ALIVE_3()), aid.is_mask(mask, AID_ALIVE_C())))

def aid.mask(+live0: U32, +live1: U32, +live2: U32, +live3: U32) -> U32:
  U32.add(U32.add(Bool.pick(U32, U32.is_eq(live0, 1), AID_SLOT0(), 0),
    Bool.pick(U32, U32.is_eq(live1, 1), AID_SLOT1(), 0)),
    U32.add(Bool.pick(U32, U32.is_eq(live2, 1), AID_SLOT2(), 0),
      Bool.pick(U32, U32.is_eq(live3, 1), AID_SLOT3(), 0)))

def aid.bigger(acc: U32, x: U32) -> Bool: U32.is_gt(acc, x)

def aid.max_better(+acc: U32, +x: U32) -> U32:
  Bool.pick(U32, aid.bigger(acc, x), acc, x)

def aid.max_aid.go(n: Nat, +insts: List<&2, U32>, acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match insts:
        case Nil{}: acc
        case i <> t: aid.max_aid.go(m, t, aid.max_better(acc, aid.of(i)))

def aid.max_aid(+insts: List<&2, U32>) -> U32:
  aid.max_aid.go(List.length(&2, U32, insts), insts, 0)

def aid.base(+aidn: U32) -> Nat: Nat.mul(U32.to_nat(aidn), 4n)
def aid.slot_at(aidn: U32, slot: U32) -> Nat: Nat.add(aid.base(aidn), U32.to_nat(slot))

def aid.of_group(+aidn: U32, +flags: List<&2, U32>) -> U32:
  aid.mask(aspm.at(flags, aid.slot_at(aidn, 0)), aspm.at(flags, aid.slot_at(aidn, 1)),
    aspm.at(flags, aid.slot_at(aidn, 2)), aspm.at(flags, aid.slot_at(aidn, 3)))

def aid.keep1(+aidn: U32, maxa: U32, +flags: List<&2, U32>) -> Bool:
  Bool.and(U32.is_le(aidn, maxa), aid.alive(aid.of_group(aidn, flags)))

def aid.keep(n: Nat, +aidn: U32, +maxa: U32, +flags: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: aid.keep(m, U32.add(aidn, 1), maxa, flags,
      Bool.pick(List<&2, U32>, aid.keep1(aidn, maxa, flags),
        List.append(&2, U32, acc, [aidn]), acc))

def MOD_NBIO() -> String: "nbio"
def MOD_NBIF() -> String: "nbif"

def mods.nb(gcmaj: U32, gcmin: U32, gcrev: U32) -> String:
  Bool.pick(String, v.lt3(gcmaj, gcmin, gcrev, 12, 0, 0), MOD_NBIO(), MOD_NBIF())

# the six modules :405 names, in order, with the HWIP each one is keyed by.
def mods.names() -> List<&2, String>: ["mp", "hdp", "gc", "mmhub", "osssys"]
def mods.hwips() -> List<&2, U32>: [MP0_HWIP(), HDP_HWIP(), GC_HWIP(), MMHUB_HWIP(), OSSSYS_HWIP(), NBIO_HWIP()]
def mods.nbase() -> U32: 6
def MOD_SDMA() -> String: "sdma"

def SDMA_V_A0() -> U32: 4
def SDMA_V_A1() -> U32: 4
def SDMA_V_B0() -> U32: 4
def SDMA_V_A2() -> U32: 2
def SDMA_V_B2() -> U32: 4

# each arm gets its own def, because `Bool.or` needs `sdrev` on both sides.
def mods.sdma_a(sdmaj: U32, sdmin: U32, sdrev: U32) -> Bool:
  v.eq3(sdmaj, sdmin, sdrev, SDMA_V_A0(), SDMA_V_A1(), SDMA_V_A2())

def mods.sdma_b(sdmaj: U32, sdmin: U32, sdrev: U32) -> Bool:
  v.eq3(sdmaj, sdmin, sdrev, SDMA_V_B0(), SDMA_V_A1(), SDMA_V_B2())

def mods.sdma(+sdmaj: U32, +sdmin: U32, +sdrev: U32) -> Bool:
  Bool.or(mods.sdma_a(sdmaj, sdmin, sdrev), mods.sdma_b(sdmaj, sdmin, sdrev))

def palloc.align(+i: U32) -> U32: Bool.pick(U32, U32.is_ge(i, PALLOC_BIG_I()), PALLOC_BIG(), PALLOC_SMALL())

def palloc.shift(i: U32) -> U32: U32.add(i, 12)
def palloc.big(i: U32) -> Bool: U32.is_ge(palloc.shift(i), 32)
def palloc.size_hi(+i: U32) -> U32: Bool.pick(U32, palloc.big(i), U32.shln(1, U32.to_nat(U32.sub(palloc.shift(i), 32))), 0)
def palloc.size_lo(+i: U32) -> U32: Bool.pick(U32, palloc.big(i), 0, U32.shln(1, U32.to_nat(palloc.shift(i))))
def palloc.nbig.at(+i: U32, got: U32) -> U32: U32.add(got, Bool.to_u32(palloc.big(i)))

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

def mods.names_sd.at(add: Bool, +six: List<&2, String>) -> List<&2, String>:
  Bool.pick(List<&2, String>, add, List.append(&2, String, six, [MOD_SDMA()]), six)

def mods.n_of(add: Bool) -> U32: Bool.pick(U32, add, 7, 6)

def mods.names_sd(add: Bool, maj: U32, min: U32, +rev: U32) -> List<&2, String>:
  mods.names_sd.at(add, mods.names6(maj, min, rev))

def aid.keep4(n: Nat, +aidn: U32, +maxa: U32, +flags: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: aid.keep4(m, U32.add(aidn, 1), maxa, flags,
      Bool.pick(List<&2, U32>, aid.keep1(aidn, maxa, flags),
        List.append(&2, U32, acc, [aidn]), acc))

def aid.list4(+flags: List<&2, U32>) -> List<&2, U32>:
  aid.keep4(3n, 1, 3, flags, [0])

def aspm_fx.link_first() -> U32: 60
def aspm_fx.link_links() -> List<&2, U32>: [16]
def aspm_fx.link_nexts() -> List<&2, U32>: [0]
def aspm_fx.chain_first() -> U32: 64
def aspm_fx.chain_links() -> List<&2, U32>: [17]
def aspm_fx.chain_nexts() -> List<&2, U32>: [1]
def aspm_fx.zero_first() -> U32: 0
def aspm_fx.zero_links() -> List<&2, U32>: [0]
def aspm_fx.zero_nexts() -> List<&2, U32>: [0]
def aspm_fx.loop_first() -> U32: 60
def aspm_fx.loop_links() -> List<&2, U32>: [17]
def aspm_fx.loop_nexts() -> List<&2, U32>: [60]

def aspm_fx.lnkctl() -> U32: 65535

# THE FOUR `DEBUG >= 2` SITES -- amdev.py:185, :225, :251, :254.

def am_dbg_prefix(devfmt: String) -> String:
  String.concat(["am ", devfmt, ": "])

def am_dbg_tail.of(v: String, tail: String) -> String:
  String.concat([am_dbg_prefix(v), tail])

def am_dbg_malformed(devfmt: String) -> String:
  am_dbg_tail.of(devfmt, "Malformed state. Issuing a full reset.")

def am_dbg_boot(devfmt: String) -> String:
  am_dbg_tail.of(devfmt, "boot done")

def am_dbg_ip(devfmt: String, ip: String) -> String:
  am_dbg_tail.of(devfmt, String.concat([ip, " initialized"]))

def am_dbg_final(devfmt: String) -> String:
  am_dbg_tail.of(devfmt, "Finalizing")

def am_dbg_text.gate(open: Bool, t: String) -> String:
  match open:
    case True{}: t
    case _: ""

def am_dbg_malformed_of(dbg: U32, devfmt: String) -> String:
  am_dbg_text.gate(H.debug_ge(dbg, 2), am_dbg_malformed(devfmt))

def am_dbg_boot_of(dbg: U32, devfmt: String) -> String:
  am_dbg_text.gate(H.debug_ge(dbg, 2), am_dbg_boot(devfmt))

def am_dbg_ip_of(dbg: U32, devfmt: String, ip: String) -> String:
  am_dbg_text.gate(H.debug_ge(dbg, 2), am_dbg_ip(devfmt, ip))

def am_dbg_final_of(dbg: U32, devfmt: String) -> String:
  am_dbg_text.gate(H.debug_ge(dbg, 2), am_dbg_final(devfmt))

