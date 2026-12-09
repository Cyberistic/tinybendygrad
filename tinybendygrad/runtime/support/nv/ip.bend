
#      the ring at `entryOff` but tinygrad/runtime/support/nv/ip.py:48 measures the wrap against `queue_mv`,

# tinygrad/runtime/support/nv/ip.py:1-661 (the whole file)

import Base

type Cn is Data:
  Cn{name: String, v: U32}

def Cn.of(n: String, v: U32) -> Cn:
  Cn{n, v}

def Cn.name(c: Cn) -> String:
  match c:
    case Cn{+name, v}: name


def cn_table() -> List<&2, Cn>:
  List.concat(&2, Cn, [
    [Cn.of("ADA_COMPUTE_A", 51648), Cn.of("AMPERE_CHANNEL_GPFIFO_A", 50543), Cn.of("AMPERE_COMPUTE_B",
    51136)], [Cn.of("AMPERE_DMA_COPY_B", 51125), Cn.of("BIT_DATA_FALCON_DATA_V2_SIZE_4", 4),
    Cn.of("BIT_TOKEN_FALCON_DATA", 112)], [Cn.of("BLACKWELL_CHANNEL_GPFIFO_A", 51567),
    Cn.of("BLACKWELL_COMPUTE_B", 52928), Cn.of("BLACKWELL_DMA_COPY_B", 51893)],
    [Cn.of("FALCON_APPLICATION_INTERFACE_ENTRY_ID_DMEMMAPPER", 4), Cn.of("FALCON_UCODE_DESC_V3_SIZE_44", 44),
    Cn.of("FALCON_UCODE_ENTRY_APPID_FWSEC_PROD", 133)], [Cn.of("FERMI_VASPACE_A", 37105),
    Cn.of("GSP_DMA_TARGET_COHERENT_SYSTEM", 1), Cn.of("GSP_FW_WPR_META_REVISION", 1)],
    [Cn.of("LIBOS_MEMORY_REGION_CONTIGUOUS", 1), Cn.of("LIBOS_MEMORY_REGION_LOC_SYSMEM", 1),
    Cn.of("LIBOS_MEMORY_REGION_RADIX_PAGE_LOG2", 12)],
    [Cn.of("NV0080_CTRL_FIFO_GET_ENGINE_CONTEXT_PROPERTIES_ENGINE_ID_GRAPHICS", 0),
    Cn.of("NV0080_CTRL_FIFO_GET_ENGINE_CONTEXT_PROPERTIES_ENGINE_ID_GRAPHICS_PATCH", 16),
    Cn.of("NV01_DEVICE_0", 128)], [Cn.of("NV01_MEMORY_LIST_SYSTEM", 129), Cn.of("NV1_ROOT", 0),
    Cn.of("NV2080_CTRL_CMD_FIFO_GET_DEVICE_INFO_TABLE", 545263890)], [Cn.of("NV2080_CTRL_CMD_GPU_PROMOTE_CTX",
    545259819), Cn.of("NV2080_CTRL_CMD_INTERNAL_STATIC_KGR_GET_CONTEXT_BUFFERS_INFO", 545262130),
    Cn.of("NV2080_ENGINE_TYPE_NVDEC0", 19)], [Cn.of("NV20_SUBDEVICE_0", 8320),
    Cn.of("NV90F1_CTRL_CMD_VASPACE_COPY_SERVER_RESERVED_PDES", 2431713542),
    Cn.of("NVB0CC_CTRL_CMD_ALLOC_PMA_STREAM", 2966159621)],
    [Cn.of("NVB0CC_CTRL_CMD_INTERNAL_PERMISSIONS_INIT", 2966159875),
    Cn.of("NVB0CC_CTRL_CMD_POWER_REQUEST_FEATURES", 2966160129),
    Cn.of("NVC36F_CTRL_CMD_GPFIFO_GET_WORK_SUBMIT_TOKEN", 3278831880)], [Cn.of("NVC9B0_VIDEO_DECODER", 51632),
    Cn.of("NVCFB0_VIDEO_DECODER", 53168), Cn.of("NVDM_TYPE_COT", 20)],
    [Cn.of("NVOS02_FLAGS_ALLOC_USER_READ_ONLY_YES", 1), Cn.of("NVOS02_FLAGS_MAPPING_NO_MAP", 1),
    Cn.of("NVOS02_FLAGS_PHYSICALITY_NONCONTIGUOUS", 1)], [Cn.of("NV_BCRT_HASH_INFO_BASE_CODE_TYPE_VBIOS_BASE",
    0), Cn.of("NV_BCRT_HASH_INFO_BASE_CODE_TYPE_VBIOS_EXT", 224), Cn.of("NV_VGPU_MSG_EVENT_GSP_INIT_DONE",
    4097)], [Cn.of("NV_VGPU_MSG_EVENT_GSP_RUN_CPU_SEQUENCER", 4098),
    Cn.of("NV_VGPU_MSG_EVENT_MMU_FAULT_QUEUED", 4101), Cn.of("NV_VGPU_MSG_EVENT_OS_ERROR_LOG", 4102)],
    [Cn.of("NV_VGPU_MSG_FUNCTION_ALLOC_MEMORY", 4), Cn.of("NV_VGPU_MSG_FUNCTION_CONTINUATION_RECORD", 71),
    Cn.of("NV_VGPU_MSG_FUNCTION_GSP_RM_ALLOC", 103)], [Cn.of("NV_VGPU_MSG_FUNCTION_GSP_RM_CONTROL", 76),
    Cn.of("NV_VGPU_MSG_FUNCTION_GSP_SET_SYSTEM_INFO", 72), Cn.of("NV_VGPU_MSG_FUNCTION_SET_PAGE_DIRECTORY",
    54)], [Cn.of("NV_VGPU_MSG_FUNCTION_SET_REGISTRY", 73),
    Cn.of("NV_VGPU_MSG_FUNCTION_UNLOADING_GUEST_DRIVER", 47), Cn.of("NV_VGPU_MSG_RESULT_RPC_PENDING",
    4294967295)], [Cn.of("NV_VGPU_MSG_SIGNATURE_VALID", 1129337430), Cn.of("NV_VGPU_PTEDESC_IDR_NONE", 0),
    Cn.of("OFFSETOF_PCI_DATA_STRUCT_CODE_TYPE", 20)], [Cn.of("OFFSETOF_PCI_DATA_STRUCT_IMAGE_LEN", 16),
    Cn.of("OFFSETOF_PCI_EXP_ROM_PCI_DATA_STRUCT_PTR", 24), Cn.of("PCI_REVISION_ID", 8)],
    [Cn.of("PCI_ROM_IMAGE_BLOCK_SIZE", 512), Cn.of("PCI_SUBSYSTEM_VENDOR_ID", 44), Cn.of("PCI_VENDOR_ID", 0)],
    [Cn.of("REGISTRY_TABLE_ENTRY_TYPE_DWORD", 1)],
  ])

type St is Data:
  St{nm: String, nf: U32, size: U32, fields: String}

def St.nm(s: St) -> String:
  match s:
    case St{+nm, nf, size, fields}: nm

def St.fields(s: St) -> String:
  match s:
    case St{nm, nf, size, +fields}: fields

def St.nf(s: St) -> U32:
  match s:
    case St{nm, +nf, size, fields}: nf

def St.size(s: St) -> U32:
  match s:
    case St{nm, nf, +size, fields}: size

type Ce is Data:
  Ce{id: U32, name: String}



def Ce.name(c: Ce) -> String:
  match c:
    case Ce{id, +name}: name




def bump(hit: Bool, +n: U32) -> U32: Bool.pick(U32, hit, U32.inc(n), n)

# THE FIRST-WINS LOOKUP. `List.find` takes its predicate as a COMPTIME argument,
# so a predicate closed over a runtime name cannot be one; these walk instead.
def const_of.go(+xs: List<&2, Cn>, +nm: String) -> Maybe<&2, Cn>:
  match xs:
    case Nil{}: None{}
    case c <> t:
      Bool.pick(Maybe<&2, Cn>, String.eq(Cn.name(c), nm), Some{c}, const_of.go(t, nm))

def const_of(nm: String) -> Cn:
  Maybe.default(&2, Cn, const_of.go(cn_table(), nm), Cn.of("", 0))








def nib(c: U32) -> String:
  match c:
    case 0: "0"
    case 1: "1"
    case 2: "2"
    case 3: "3"
    case 4: "4"
    case 5: "5"
    case 6: "6"
    case 7: "7"
    case 8: "8"
    case 9: "9"
    case 10: "a"
    case 11: "b"
    case 12: "c"
    case 13: "d"
    case 14: "e"
    case 15: "f"
    case _: "?"

def hex8(+n: U32) -> String:
  Bool.pick(String, U32.is_gt(n, 4095), (String.join([nib(U32.and(U32.shrn(n, 12n), 15)),
                          nib(U32.and(U32.shrn(n, 8n), 15)),
                          nib(U32.and(U32.shrn(n, 4n), 15)),
                          nib(U32.and(n, 15))], "")), Bool.pick(String, U32.is_gt(n, 255), String.drop((String.join([nib(U32.and(U32.shrn(n, 12n), 15)),
                          nib(U32.and(U32.shrn(n, 8n), 15)),
                          nib(U32.and(U32.shrn(n, 4n), 15)),
                          nib(U32.and(n, 15))], "")), 1n), Bool.pick(String, U32.is_gt(n, 15), String.drop((String.join([nib(U32.and(U32.shrn(n, 12n), 15)),
                          nib(U32.and(U32.shrn(n, 8n), 15)),
                          nib(U32.and(U32.shrn(n, 4n), 15)),
                          nib(U32.and(n, 15))], "")), 2n), String.drop((String.join([nib(U32.and(U32.shrn(n, 12n), 15)),
                          nib(U32.and(U32.shrn(n, 8n), 15)),
                          nib(U32.and(U32.shrn(n, 4n), 15)),
                          nib(U32.and(n, 15))], "")), 3n))))




