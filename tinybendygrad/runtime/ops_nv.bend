#                                dtypes.uint64`, `tinygrad/device.py:359-363`),

import Base
import ../helpers.bend as H
import ../LAWS/spec.bend as S
import ../device.bend as D
import ./support/trace.bend as T

def CLASS_TURING_USERMODE() -> U32: 50273
def CLASS_HOPPER_USERMODE() -> U32: 50785
def CLASS_AMPERE_GPFIFO() -> U32: 50543
def CLASS_BLACKWELL_GPFIFO() -> U32: 51567
def CLASS_AMPERE_COMPUTE_B() -> U32: 51136
def CLASS_ADA_COMPUTE_A() -> U32: 51648
def CLASS_BLACKWELL_COMPUTE_B() -> U32: 52928
def CLASS_AMPERE_DMA_COPY_B() -> U32: 51125
def CLASS_BLACKWELL_DMA_COPY_B() -> U32: 51893
def CLASS_NVC9B0_VIDEO_DECODER() -> U32: 51632
def CLASS_NVCFB0_VIDEO_DECODER() -> U32: 53168

def CLASS_BLACKWELL_COMPUTE_A() -> U32: 52672
def QMD_VER3() -> U32: 3
def QMD_VER5() -> U32: 5
def QMD_SZ3() -> U32: 64
def QMD_SZ5() -> U32: 96

def NV01_ROOT_CLIENT() -> U32: 2
def NV01_DEVICE_0() -> U32: 3
def NV20_SUBDEVICE_0() -> U32: 4
def NV01_MEMORY_VIRTUAL() -> U32: 5
def FERMI_VASPACE_A() -> U32: 6
def KEPLER_CHANNEL_GROUP_A() -> U32: 7
def FERMI_CONTEXT_SHARE_A() -> U32: 8

def GT200_DEBUGGER() -> U32: 33758
def MAXWELL_PROFILER_DEVICE() -> U32: 45772

def PCI_GPU_INSTANCE() -> U32: 0

# :649-651 `_gpu_map_to_cpu`'s mmio size and `setup_usermode`'s.
def MMIO_SZ() -> U32: 65536
# MEASURED: ops_nv.py:545 is `map_bar(bar=0, fmt='I', off=0xbb0000, size=0x10000)`.
def PCI_MMIO_OFF() -> U32: 12255232

def M_SEM_ADDR_LO() -> U32: 92
def M_NON_STALL_INTERRUPT() -> U32: 32
def M_SET_OBJECT() -> U32: 0
def M_SEND_PCAS_A() -> U32: 692
def M_SEND_SIGNALING_PCAS2_B() -> U32: 704
def M_PM_TRIGGER() -> U32: 320
def M_INVALIDATE_SHADER_CACHES_NO_WFI() -> U32: 5784
def M_SET_SHADER_LOCAL_MEMORY_WINDOW_A() -> U32: 1968
def M_SET_SHADER_SHARED_MEMORY_WINDOW_A() -> U32: 672
def M_SET_SHADER_LOCAL_MEMORY_A() -> U32: 1936
def M_SET_SHADER_LOCAL_MEMORY_NON_THROTTLED_A() -> U32: 740
def M_OFFSET_IN_UPPER() -> U32: 1024
def M_LINE_LENGTH_IN() -> U32: 1048
def M_LAUNCH_DMA() -> U32: 768
def M_SET_SEMAPHORE_A() -> U32: 576
def M_SET_APPLICATION_ID() -> U32: 512
def M_SET_CONTROL_PARAMS() -> U32: 1024
def M_SET_DRV_PIC_SETUP_OFFSET() -> U32: 1028
def M_SET_PICTURE_LUMA_OFFSET0() -> U32: 1072
def M_SET_PICTURE_CHROMA_OFFSET0() -> U32: 1140
def M_SET_COLOC_DATA_OFFSET() -> U32: 1044
def M_SET_NVDEC_STATUS_OFFSET() -> U32: 1060
def M_HEVC_SET_TILE_SIZES_OFFSET() -> U32: 1412
def M_SET_INTRA_TOP_BUF_OFFSET() -> U32: 1224
def M_EXECUTE() -> U32: 768

# :183 the one immediate operand of M_SEND_SIGNALING_PCAS2_B.
def PCAS_ACTION_PREFETCH_SCHEDULE() -> U32: 9

# :214-215 the NVC9B0 control params values, and :213 the application id.
def APP_ID_HEVC() -> U32: 7
def CODEC_TYPE_HEVC() -> U32: 7
def TESTRUN_ENV_PROD_RUN() -> U32: 1

# :299 the QMD's cwd_membar_type and :286 the QMD type.
def CWD_MEMBAR_TYPE_L1_SYSMEMBAR() -> U32: 1
def QMD_TYPE_GRID_CTA() -> U32: 2

def CALL_ALLOC() -> U32: 1
def CALL_CONTROL() -> U32: 2
def CALL_UVM() -> U32: 3
def CALL_IOWR() -> U32: 4
def CALL_ESC() -> U32: 5
def CALL_SUBMIT() -> U32: 6
def CALL_MMAP() -> U32: 7
def CALL_MUNMAP() -> U32: 8
def CALL_PROF() -> U32: 9

def ESC_RM_ALLOC() -> U32: 2
def ESC_RM_CONTROL() -> U32: 3
def ESC_RM_FREE() -> U32: 5
def ESC_REGISTER_FD() -> U32: 7
def ESC_CARD_INFO() -> U32: 43

def UVM_INITIALIZE() -> U32: 1
def UVM_MM_INITIALIZE() -> U32: 2
def UVM_REGISTER_GPU() -> U32: 3
def UVM_REGISTER_GPU_VASPACE() -> U32: 4
def UVM_CREATE_EXTERNAL_RANGE() -> U32: 5
def UVM_MAP_EXTERNAL_ALLOCATION() -> U32: 6
def UVM_ENABLE_PEER_ACCESS() -> U32: 7
def UVM_FREE() -> U32: 8
def UVM_REGISTER_CHANNEL() -> U32: 9
def UVMTYPE_REGISTRATION() -> U32: 1

def LOW_VA_HI() -> U32: 16
def LOW_VA_LO() -> U32: 0
def LOW_VA_BASE_OSX_HI() -> U32: 128
def UVM_SIZE_HI() -> U32: 65535
def UVM_SIZE_LO() -> U32: 4294967295
def va.low_size() -> H.I64: H.i64_of_hi_lo(LOW_VA_HI(), LOW_VA_LO())
def va.low_base_osx() -> H.I64: H.i64_of_hi_lo(LOW_VA_BASE_OSX_HI(), 0)
def va.low_base_linux() -> H.I64: H.i64_of_hi_lo(LOW_VA_HI(), LOW_VA_LO())
def va.uvm_size() -> H.I64: H.i64_of_hi_lo(UVM_SIZE_HI(), UVM_SIZE_LO())
# the uvm base is low.base + low.size, computed, not transcribed.
def va.uvm_base_osx() -> H.I64: H.i64_add(va.low_base_osx(), va.low_size())
def va.uvm_base_linux() -> H.I64: H.i64_add(va.low_base_linux(), va.low_size())

def VIRT_LIMIT_HI() -> U32: 131071
def VIRT_LIMIT_LO() -> U32: 4294967295
def GPFIFO_SPAN() -> U32: 67108864
def GPFIFO_ALLOC() -> U32: 3145728

type Tr is Data:
  Tr{calls: List<&2, T.Call>, next: U32, bad_at: U32, seen: U32, refused: Bool}

type Dev is Data:
  Dev{sm: U32, compute: U32, gpfifo: U32, dma: U32, viddec: U32, usermode: U32,
      iface: U32, slm: U32, pma: Bool, next_qmd: U32, t: Tr}

type Fifo is Data:
  Fifo{name: String, off: U32, entries: U32, ctxshare: Bool, ring_n: U32,
       ring_dt: U32, gpput_n: U32, gpput_dt: U32, notifier: U32, video: Bool,
       compute: Bool, t: Tr}

def Tr.of() -> Tr: Tr{Nil{}, 0, 0, 0, False{}}

def Tr.calls(t: Tr) -> List<&2, T.Call>:
  match t:
    case Tr{calls, next, bad_at, seen, refused}: calls

def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next, bad_at, seen, refused}: next

def Tr.seen(t: Tr) -> U32:
  match t:
    case Tr{calls, next, bad_at, seen, refused}: seen

def Tr.reset(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, bad_at, seen, refused}: Tr{Nil{}, 0, bad_at, seen, False{}}

def Tr.here(t: Tr) -> U32: Tr.next(t)

def Tr.step.go(+refuse: Bool, +refused: Bool, k: U32, arg: U32,
               +calls: List<&2, T.Call>, +next: U32, +bad_at: U32,
               +seen: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{k, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), bad_at,
     Bool.pick(U32, refused, seen, U32.add(seen, 1)),
     Bool.or(refused, refuse)}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, bad_at, seen, refused}:
      Tr.step.go(False{}, refused, k, arg, calls, next, bad_at, seen)

# THE RAISE SITE. The `bad_at`-th emit is the one that raises: it is still
def Tr.raise(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, +bad_at, +seen, +refused}:
      Tr.step.go(U32.is_eq(U32.add(seen, 1), bad_at), refused, k, arg, calls,
                 next, bad_at, seen)


# ===========================================================================


def ENC_COMPUTE() -> String: "submit_nv_compute"
def ENC_COPY() -> String: "submit_nv_copy"
def ENC_ENCDEC() -> String: "submit_nv_encdec"
def ENC_RAW() -> String: "submit_nv_raw"

def IFACE_NVK() -> U32: 1
def IFACE_MOCK() -> U32: 3

def dev.iface_n() -> U32: 3

def dev.is_mock(iface: U32) -> Bool: U32.is_eq(iface, IFACE_MOCK())

def dev.iface_ok(iface: U32, want_mock: Bool) -> Bool:
  Bool.or(want_mock, Bool.not(dev.is_mock(iface)))

# THE SELECTION, AS A LENGTH. `device.py:472-474` filters BY NAME and THEN
def dev.iface_filtered_n.go(n: Nat, +i: U32, +want_mock: Bool, acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m: dev.iface_filtered_n.go(m, U32.add(i, 1), want_mock,
      U32.add(acc, Bool.to_u32(dev.iface_ok(i, want_mock))))

def dev.iface_filtered_n(want_mock: Bool) -> U32:
  dev.iface_filtered_n.go(3n, 1, want_mock, 0)

def dev.iface_ix(i: U32) -> U32: U32.add(i, 1)

# THE DRIVER VERSION. `nvdriver.py:208` ANSWERS

def MOCK_DRV_MINOR() -> U32: 0
def MOCK_DRV_PATCH() -> U32: 0

def MOCK_INIT_SM() -> U32: 0

def SM_A04() -> U32: 2564

def arch_low.at(v: U32, hexish: Bool) -> U32:
  match hexish:
    case True{}: U32.shrn(v, 4n)
    case False{}: v

def arch_low(+sm: U32) -> U32:
  arch_low.at(U32.and(sm, 255), U32.is_gt(U32.and(sm, 255), 15))

# the HIGH digit: `(sm_version>>8)&0xff`.
def arch_high(sm: U32) -> U32: U32.and(U32.shrn(sm, 8n), 255)

def arch_of.at(a04: Bool, hi: U32, lo: U32) -> String:
  Bool.pick(String, a04, "sm_120", String.concat(["sm_", U32.show(hi), U32.show(lo)]))

def arch_of(+sm: U32) -> String:
  arch_of.at(U32.is_eq(sm, SM_A04()), arch_high(sm), arch_low(sm))

def sass_of(+sm: U32) -> U32:
  U32.or(U32.shrn(U32.and(sm, 3840), 4n), U32.and(sm, 15))

def win_shared() -> H.I64: H.i64_of_hi_lo(29332, 0)
def win_local() -> H.I64: H.i64_of_hi_lo(29331, 0)

def iface.want(ix: U32) -> U32:
  match ix:
    case 1: CLASS_HOPPER_USERMODE()
    case 2: CLASS_BLACKWELL_GPFIFO()
    case 3: CLASS_BLACKWELL_COMPUTE_B()
    case 4: CLASS_BLACKWELL_DMA_COPY_B()
    case 5: CLASS_NVCFB0_VIDEO_DECODER()
    case 6: CLASS_TURING_USERMODE()
    case 7: CLASS_AMPERE_GPFIFO()
    case 8: CLASS_AMPERE_COMPUTE_B()
    case 9: CLASS_AMPERE_DMA_COPY_B()
    case 10: CLASS_NVC9B0_VIDEO_DECODER()
    case _: 0

def iface.alt(ix: U32) -> U32:
  match ix:
    case 1: CLASS_TURING_USERMODE()
    case 2: CLASS_AMPERE_GPFIFO()
    case 3: CLASS_AMPERE_COMPUTE_B()
    case 4: CLASS_AMPERE_DMA_COPY_B()
    case 5: CLASS_NVC9B0_VIDEO_DECODER()
    case 6: CLASS_HOPPER_USERMODE()
    case 7: CLASS_BLACKWELL_GPFIFO()
    case 8: CLASS_BLACKWELL_COMPUTE_B()
    case 9: CLASS_BLACKWELL_DMA_COPY_B()
    case 10: CLASS_NVCFB0_VIDEO_DECODER()
    case _: 0

def iface.mid(ix: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, U32.is_eq(ix, 3), [CLASS_ADA_COMPUTE_A()], Nil{})

def iface.ladder3(ix: U32, +tail: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, [iface.want(ix)], tail)

def iface.ladder(+ix: U32) -> List<&2, U32>:
  iface.ladder3(ix, List.append(&2, U32, iface.mid(ix), [iface.alt(ix)]))

def CLS_HOPPER_USERMODE() -> U32: 1
def CLS_TURING_USERMODE() -> U32: 2
def CLS_BLACKWELL_GPFIFO() -> U32: 3
def CLS_AMPERE_GPFIFO() -> U32: 4
def CLS_BLACKWELL_COMPUTE_B() -> U32: 5
def CLS_ADA_COMPUTE_A() -> U32: 6
def CLS_AMPERE_COMPUTE_B() -> U32: 7
def CLS_BLACKWELL_DMA_COPY_B() -> U32: 8
def CLS_AMPERE_DMA_COPY_B() -> U32: 9
def CLS_NVCFB0_VIDEO_DECODER() -> U32: 10
def CLS_NVC9B0_VIDEO_DECODER() -> U32: 11

type Hav is Data:
  Hav{m: U32}

def Hav.m(+x: Hav) -> U32:
  match x:
    case Hav{m}: m

def iface.bit(c: U32) -> U32:
  match c:
    case 50273: CLS_TURING_USERMODE()
    case 50543: CLS_AMPERE_GPFIFO()
    case 50785: CLS_HOPPER_USERMODE()
    case 51125: CLS_AMPERE_DMA_COPY_B()
    case 51136: CLS_AMPERE_COMPUTE_B()
    case 51567: CLS_BLACKWELL_GPFIFO()
    case 51632: CLS_NVC9B0_VIDEO_DECODER()
    case 51648: CLS_ADA_COMPUTE_A()
    case 51893: CLS_BLACKWELL_DMA_COPY_B()
    case 52928: CLS_BLACKWELL_COMPUTE_B()
    case 53168: CLS_NVCFB0_VIDEO_DECODER()
    case _: 31

def iface.has(h: Hav, c: U32) -> Bool:
  U32.is_eq(U32.and(U32.shrn(Hav.m(h), U32.to_nat(U32.sub(iface.bit(c), 1))), 1), 1)

def iface.pick.go(ix: U32, +h: Hav, cs: List<&2, U32>) -> U32:
  match cs:
    case Nil{}: 0
    case +c <> t: Bool.pick(U32, iface.has(h, c), c, iface.pick.go(ix, h, t))

def iface.pick(+ix: U32, m: U32) -> U32:
  iface.pick.go(ix, Hav{m}, iface.ladder(ix))

def Dev.tr(d: Dev) -> Tr:
  match d:
    case Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd, t}: t

def Dev.at(d: Dev, t: Tr) -> Dev:
  match d:
    case Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd, _}:
      Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd, t}


def Dev.viddec(d: Dev) -> U32:
  match d:
    case Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd, t}: viddec

def dev.select(d: Dev, iface: U32) -> Dev:
  match d:
    case Dev{sm, compute, gpfifo, dma, viddec, usermode, _, slm, pma, next_qmd, +t}:
      Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd, t}

def dev.rm3(d: Dev, root: U32, c1: U32, c2: U32, c3: U32) -> Dev:
  match d:
    case Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd, t}:
      Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd,
          Tr.emit(CALL_ALLOC, c3, Tr.emit(CALL_ALLOC, c2, Tr.emit(CALL_ALLOC, c1, t)))}

def dev.mmio(d: Dev, +usrmode: U32) -> Dev:
  match d:
    case Dev{sm, compute, gpfifo, dma, viddec, _, iface, slm, pma, next_qmd, +t}:
      Dev{sm, compute, gpfifo, dma, viddec, usrmode, iface, slm, pma, next_qmd,
          Tr.emit(CALL_MMAP, MMIO_SZ(), Tr.emit(CALL_ALLOC, usrmode, t))}

def dev.boost(d: Dev) -> Dev:
  match d:
    case Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd, +t}:
      Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd,
          Tr.raise(CALL_CONTROL, 0, t)}

def VAS_BASE() -> U32: 4096
def VAS_SIZE_HI() -> U32: 131071
def VAS_SIZE_LO() -> U32: 4211081216

def dev.vaspace(d: Dev, vas: U32) -> Dev:
  match d:
    case Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd, +t}:
      Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd,
          Tr.emit(CALL_ALLOC, vas, t)}

def dev.vm(d: Dev, peer: Bool) -> Dev:
  match d:
    case Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd, +t}:
      Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd,
          Tr.emit(CALL_UVM, UVM_ENABLE_PEER_ACCESS(),
            Tr.emit(CALL_UVM, UVM_REGISTER_GPU_VASPACE(),
              Tr.emit(CALL_UVM, UVM_REGISTER_GPU(), t)))}

def dev.channels(d: Dev, group: U32, ctxshare: U32) -> Dev:
  match d:
    case Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd, +t}:
      Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd,
          Tr.emit(CALL_ALLOC, ctxshare, Tr.emit(CALL_ALLOC, group, t))}

def QUERY_N() -> U32: 5
def dev.query(d: Dev, sm: U32) -> Dev:
  match d:
    case Dev{_, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd, +t}:
      Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd,
          Tr.emit(CALL_CONTROL, QUERY_N(),
            Tr.emit(CALL_CONTROL, 0,
              Tr.emit(CALL_CONTROL, 0,
                Tr.emit(CALL_CONTROL, 0,
                  Tr.emit(CALL_CONTROL, 0, t)))))}

def dev.windows(d: Dev) -> Dev:
  match d:
    case Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, slm, pma, next_qmd, +t}:
      Dev{sm, compute, gpfifo, dma, viddec, usermode, iface, 0, pma, next_qmd, t}

def dev.init.at(sm: U32, +iface: U32, +peer: Bool, pma: Bool, +t0: Tr) -> Dev:
  d1 = dev.select(Dev{0, 0, 0, 0, 0, 0, iface, 0, pma, 0, t0}, iface)
  d2 = dev.rm3(d1, NV01_ROOT_CLIENT(), NV01_DEVICE_0(), NV20_SUBDEVICE_0(), NV01_MEMORY_VIRTUAL())
  d3 = dev.mmio(d2, CLASS_TURING_USERMODE())
  d4 = dev.boost(d3)
  d5 = dev.vaspace(d4, FERMI_VASPACE_A())
  d6 = dev.vm(d5, peer)
  d7 = dev.channels(d6, KEPLER_CHANNEL_GROUP_A(), FERMI_CONTEXT_SHARE_A())
  d8 = dev.query(d7, sm)
  +d9 : Dev = dev.windows(d8)
  Dev.at(d9, Tr.emit(CALL_ALLOC, GT200_DEBUGGER(),
    Tr.emit(CALL_PROF, MAXWELL_PROFILER_DEVICE(), Dev.tr(d9))))

def dev.init(sm: U32, iface: U32, peer: Bool, pma: Bool) -> Dev:
  dev.init.at(sm, iface, peer, pma, Tr.of())

def dev.mock_init(sm: U32) -> Dev:
  dev.init(sm, IFACE_MOCK(), False{}, False{})

def CALL_WORD() -> U32: 10
def NVM_TYP2() -> U32: 2

def nvm.word(subc: U32, mthd: U32, nvals: U32, typ: U32) -> U32:
  U32.or(U32.or(U32.shln(typ, 28n), U32.shln(nvals, 16n)),
         U32.or(U32.shln(subc, 13n), U32.shrn(mthd, 2n)))

def nvm.nvals32(n: U32) -> U32: n


# THE EMIT. The header is the argument of one driver call and each payload word
def nvm.words(ws: List<&2, U32>, h: U32, acc: List<&2, T.Call>) -> List<&2, T.Call>:
  match ws:
    case Nil{}: acc
    case w <> t: nvm.words(t, h, List.append(&2, T.Call, acc, [T.Call{CALL_WORD(), w}]))

def nvm.words.of(ws: List<&2, U32>, +h: U32) -> List<&2, T.Call>:
  nvm.words(ws, h, [T.Call{CALL_WORD(), h}])

def nvm.emit.go(+refused: Bool, +h: U32, ws: List<&2, U32>, +calls: List<&2, T.Call>,
                +next: U32, +bad_at: U32, +seen: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, nvm.words.of(ws, h))), next,
     bad_at, seen, refused}

def nvm.emit(subc: U32, mthd: U32, nvals: U32, typ: U32, ws: List<&2, U32>,
             t: Tr) -> Tr:
  match t:
    case Tr{calls, next, bad_at, seen, refused}:
      nvm.emit.go(refused, nvm.word(subc, mthd, nvals, typ), ws, calls, next,
                  bad_at, seen)


def FLD_SEM_PAYLOAD_SIZE() -> U32: 24
def FLD_SEM_OPERATION() -> U32: 0
def FLD_SEM_RELEASE_WFI() -> U32: 20
def FLD_SEM_RELEASE_TIMESTAMP() -> U32: 25
def V_SEM_PAYLOAD_SIZE_64BIT() -> U32: 1
def V_SEM_PAYLOAD_SIZE_32BIT() -> U32: 0
def V_SEM_OPERATION_ACQ_CIRC_GEQ() -> U32: 3
def V_SEM_OPERATION_RELEASE() -> U32: 1
def V_SEM_RELEASE_WFI_EN() -> U32: 1
def V_SEM_RELEASE_WFI_DIS() -> U32: 0
def V_SEM_RELEASE_TIMESTAMP_EN() -> U32: 1
def V_SEM_RELEASE_TIMESTAMP_DIS() -> U32: 0

def FLD_INV_INSTRUCTION() -> U32: 0
def FLD_INV_GLOBAL_DATA() -> U32: 4
def FLD_INV_CONSTANT() -> U32: 12
def V_TRUE() -> U32: 1

def FLD_DMA_DATA_TRANSFER_TYPE() -> U32: 0
def FLD_DMA_SRC_MEMORY_LAYOUT() -> U32: 7
def FLD_DMA_DST_MEMORY_LAYOUT() -> U32: 8
def FLD_DMA_FLUSH_ENABLE() -> U32: 2
def FLD_DMA_SEMAPHORE_TYPE() -> U32: 3
def V_DMA_NON_PIPELINED() -> U32: 2
def V_DMA_PITCH() -> U32: 1
def V_DMA_RELEASE_ONE_WORD() -> U32: 1
def V_DMA_RELEASE_FOUR_WORD() -> U32: 2

def FLD_CTRL_CODEC_TYPE() -> U32: 0
def FLD_CTRL_TESTRUN_ENV() -> U32: 18
def FLD_CTRL_GPTIMER_ON() -> U32: 4
def FLD_CTRL_ERR_CONCEAL_ON() -> U32: 6
def FLD_CTRL_MBTIMER_ON() -> U32: 13
def FLD_CTRL_EVENT_TRACE_LOGGING_ON() -> U32: 16
def V_CTRL_HEVC() -> U32: 7
def V_CTRL_PROD_RUN() -> U32: 1

def flags.term(v: U32, lo: U32) -> U32: U32.shln(v, U32.to_nat(lo))

def flags.or(a: U32, b: U32) -> U32: U32.or(a, b)
def flags.go(terms: List<&2, U32>, acc: U32) -> U32:
  match terms:
    case Nil{}: acc
    case x <> t: flags.go(t, flags.or(acc, x))

def flags.wait() -> U32:
  flags.go([flags.term(V_SEM_PAYLOAD_SIZE_64BIT(), FLD_SEM_PAYLOAD_SIZE()),
            flags.term(V_SEM_OPERATION_ACQ_CIRC_GEQ(), FLD_SEM_OPERATION())], 0)

def flags.release(tstamp: U32) -> U32:
  flags.go([flags.term(V_SEM_PAYLOAD_SIZE_64BIT(), FLD_SEM_PAYLOAD_SIZE()),
            flags.term(V_SEM_OPERATION_RELEASE(), FLD_SEM_OPERATION()),
            flags.term(V_SEM_RELEASE_WFI_EN(), FLD_SEM_RELEASE_WFI()),
            flags.term(tstamp, FLD_SEM_RELEASE_TIMESTAMP())], 0)

def flags.copy_dma() -> U32:
  flags.go([flags.term(V_DMA_NON_PIPELINED(), FLD_DMA_DATA_TRANSFER_TYPE()),
            flags.term(V_DMA_PITCH(), FLD_DMA_SRC_MEMORY_LAYOUT()),
            flags.term(V_DMA_PITCH(), FLD_DMA_DST_MEMORY_LAYOUT())], 0)

def flags.dma_sem(typ: U32) -> U32:
  flags.go([flags.term(V_TRUE(), FLD_DMA_FLUSH_ENABLE()),
            flags.term(typ, FLD_DMA_SEMAPHORE_TYPE())], 0)

def hilo.hi(x: H.I64) -> U32: H.hi32(x)
def hilo.lo(x: H.I64) -> U32: H.lo32(x)

def hilo.pair(+x: H.I64) -> List<&2, U32>:
  [hilo.hi(x), hilo.lo(x)]

def nvm.weights(ws: List<&2, U32>, acc: U32) -> U32:
  match ws:
    case Nil{}: acc
    case w <> t: nvm.weights(t, U32.add(acc, w))

def nvm.words_of(ws: List<&2, U32>) -> U32: nvm.weights(ws, 0)

# the three `nvm` shapes this file emits, named.
def NVALS_SEM() -> List<&2, U32>: [2, 2, 1]
def NVALS_HILO3() -> List<&2, U32>: [1, 1, 1]
def NVALS_HILO4() -> List<&2, U32>: [1, 1, 1, 1]
def NVALS_ONE() -> List<&2, U32>: [1]
def NVALS_ONE_INT() -> List<&2, U32>: [1]
def NVALS_TWO_INT() -> List<&2, U32>: [1, 1]
def NVALS_THREE_INT() -> List<&2, U32>: [1, 1, 1]

def q.sem(addr: U32, value: U32, fl: U32, t: Tr) -> Tr:
  nvm.emit(0, M_SEM_ADDR_LO(), nvm.words_of(NVALS_SEM()), NVM_TYP2(),
           [addr, value, fl], t)

def stamp.v(s: Bool) -> U32:
  Bool.pick(U32, s, V_SEM_RELEASE_TIMESTAMP_EN(), V_SEM_RELEASE_TIMESTAMP_DIS())

def q.nsi.at(stamp: Bool, t: Tr) -> Tr:
  match stamp:
    case True{}: t
    case False{}: nvm.emit(0, M_NON_STALL_INTERRUPT(), nvm.words_of(NVALS_ONE_INT()),
                           NVM_TYP2(), [0], t)

def q.release(addr: U32, value: U32, +stamp: Bool, t: Tr) -> Tr:
  q.nsi.at(stamp, q.sem(addr, value, flags.release(stamp.v(stamp)), t))

def COPY_STEP() -> U32: 2147483648

type Rem is Data:
  Rem{r: U32}

def Rem.r(+x: Rem) -> U32:
  match x:
    case Rem{r}: r

def copy.step(+rem: Rem) -> U32:
  Bool.pick(U32, U32.is_gt(Rem.r(rem), COPY_STEP()), COPY_STEP(), Rem.r(rem))

def copy.step.of(sz: U32, off: U32) -> U32: copy.step(Rem{U32.sub(sz, off)})

def copy.nsteps(sz: U32) -> U32: H.ceildiv_u32(sz, COPY_STEP())

def cq.copy.step(sh: U32, sl: U32, dh: U32, dl: U32, len: U32, t: Tr) -> Tr:
  t2 = nvm.emit(4, M_OFFSET_IN_UPPER(), nvm.words_of(NVALS_HILO4()), NVM_TYP2(),
                [sh, sl, dh, dl], t)
  t3 = nvm.emit(4, M_LINE_LENGTH_IN(), nvm.words_of(NVALS_ONE()), NVM_TYP2(),
                [len], t2)
  nvm.emit(4, M_LAUNCH_DMA(), nvm.words_of(NVALS_ONE()), NVM_TYP2(),
           [flags.copy_dma()], t3)

def cq.copy.at(n: U32, sh: U32, sl: U32, dh: U32, dl: U32, len: U32, +t: Tr) -> Tr:
  Bool.pick(Tr, U32.is_zero(n), t, cq.copy.step(sh, sl, dh, dl, len, t))

def cq.copy(+sz: U32, sh: U32, sl: U32, dh: U32, dl: U32, t: Tr) -> Tr:
  cq.copy.at(copy.nsteps(sz), sh, sl, dh, dl, copy.step.of(sz, 0), t)

def cq.sem2(h: U32, l: U32, v: U32, typ: U32, t: Tr) -> Tr:
  nvm.emit(4, M_LAUNCH_DMA(), nvm.words_of(NVALS_ONE()), NVM_TYP2(),
           [flags.dma_sem(typ)], t)

def cq.semaphore(+h: U32, +l: U32, +v: U32, typ: U32, t: Tr) -> Tr:
  cq.sem2(h, l, v, typ,
    nvm.emit(4, M_SET_SEMAPHORE_A(), nvm.words_of(NVALS_HILO3()), NVM_TYP2(),
             [h, l, v], t))

def DMA_SEM_ONE() -> U32: 1
def DMA_SEM_FOUR() -> U32: 2

type Slot is Data:
  Slot{at: U32, next: U32}

def Slot.at(x: Slot) -> U32:
  match x:
    case Slot{at, next}: at

def Slot.next(x: Slot) -> U32:
  match x:
    case Slot{at, next}: next

def sig.slot(+off: U32, +k: U32) -> Slot:
  Slot{H.round_up_u32(off, k), U32.add(H.round_up_u32(off, k), k)}

def sig.go(ks: List<&2, U32>, +off: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match ks:
    case Nil{}: acc
    case +k <> t: sig.go(t, Slot.next(sig.slot(off, k)),
                         List.append(&2, U32, acc, [Slot.at(sig.slot(off, k))]))

def sig.slots(ks: List<&2, U32>, off: U32) -> List<&2, U32>:
  sig.go(ks, off, Nil{})

def W64() -> U32: 8
def W32() -> U32: 4
def W16() -> U32: 2
def W8() -> U32: 1

def ush(xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ush(t, U32.show(x) <> acc)

def ssh(xs: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ssh(t, x <> acc)

type Wv is Data:
  Wv{v: U32}

def Wv.at(m: Maybe<&2, U32>, d: U32) -> U32:
  match m:
    case None{}: d
    case Some{+x}: x

def allocs(t: Tr) -> List<&2, U32>: T.Tr.args(CALL_ALLOC(), Tr.calls(t))
def seen(t: Tr) -> U32: U32.from_nat(List.length(&2, T.Call, Tr.calls(t)))
def ADDR_HI() -> U32: 0
def IOWR_READ() -> U32: 3
def IOWR_F() -> U32: 70
def IOWR_SIZE_MASK() -> U32: 8191
def IOWR_NR_MASK() -> U32: 255

def iowr.pack(sz: U32, nr: U32) -> U32:
  U32.or(U32.or(U32.shln(IOWR_READ(), 30n), U32.shln(sz, 16n)),
         U32.or(U32.shln(IOWR_F(), 8n), nr))

def iowr.cmd(nbytes: U32, nr: U32) -> U32:
  iowr.pack(U32.and(nbytes, IOWR_SIZE_MASK()), U32.and(nr, IOWR_NR_MASK()))

def qmd.ver.of(compute: U32) -> U32:
  Bool.pick(U32, U32.is_ge(compute, CLASS_BLACKWELL_COMPUTE_A()), QMD_VER5(), QMD_VER3())

def qmd.sz.of(+v: U32) -> U32:
  Bool.pick(U32, U32.is_eq(v, QMD_VER5()), QMD_SZ5(), QMD_SZ3())

def qmd.words(v: U32) -> U32: U32.mul(qmd.sz.of(v), 4)

def qmd.grid.a(+v: U32) -> String:
  match v:
    case 3: "cta_raster_width"
    case _: "grid_width"

def qmd.grid.b(+v: U32) -> String:
  match v:
    case 3: "cta_raster_height"
    case _: "grid_height"

def qmd.grid.c(+v: U32) -> String:
  match v:
    case 3: "cta_raster_depth"
    case _: "grid_depth"

def qmd.grid(+v: U32) -> List<&2, String>:
  [qmd.grid.a(v), qmd.grid.b(v), qmd.grid.c(v)]

def qmd.slot(busy0: Bool, busy1: Bool) -> U32:
  Bool.pick(U32, busy0, Bool.pick(U32, busy1, 3, 1), 0)

type PData is Data:
  PData{ver: U32, regs: U32, shmem: U32, cbuf0: U32, nsig: U32, nbufs: U32,
        nvars: U32, img: U32, mock: Bool}

def pd.of(compute: U32, regs: U32, shmem: U32, cbuf0: U32, nsig: U32, nbufs: U32,
          nvars: U32, img: U32, mock: Bool) -> PData:
  PData{qmd.ver.of(compute), regs, shmem, cbuf0, nsig, nbufs, nvars, img, mock}

def PData.ver(p: PData) -> U32:
  match p:
    case PData{ver, regs, shmem, cbuf0, nsig, nbufs, nvars, img, mock}: ver


def PData.cbuf0(+p: PData) -> U32:
  match p:
    case PData{ver, regs, shmem, cbuf0, nsig, nbufs, nvars, img, mock}: cbuf0

def PData.nsig(p: PData) -> U32:
  match p:
    case PData{ver, regs, shmem, cbuf0, nsig, nbufs, nvars, img, mock}: nsig


def PData.mock(p: PData) -> Bool:
  match p:
    case PData{ver, regs, shmem, cbuf0, nsig, nbufs, nvars, img, mock}: mock

def pd.min_cbuf0(ver: U32) -> U32:
  Bool.pick(U32, U32.is_eq(ver, QMD_VER5()), 224, 12)

def pd.max2(+a: U32, +b: U32) -> U32:
  Bool.pick(U32, U32.is_gt(a, b), a, b)

# :269, above.
def pd.cbuf0_len(+p: PData) -> U32:
  pd.max2(U32.div(PData.cbuf0(p), 4), pd.min_cbuf0(PData.ver(p)))

def pd.r1(+regs: U32) -> U32: Bool.pick(U32, U32.is_zero(regs), 1, regs)


def smemcfg.ok(shmem: U32) -> Bool: U32.is_le(shmem, 102400)

def smemcfg.cand(+shmem: U32) -> U32:
  Bool.pick(U32, U32.is_le(shmem, 32768), 32768,
    Bool.pick(U32, U32.is_le(shmem, 65536), 65536, 102400))

def pd.smem_cfg(shmem: U32) -> U32: U32.add(U32.div(smemcfg.cand(shmem), 4096), 1)

def RELOC_NONE() -> U32: 0
def RELOC_64() -> U32: 2
def RELOC_32() -> U32: 56
def RELOC_32_HI() -> U32: 57

type Rl is Data:
  Rl{off: U32, sym: U32, isize: U32, shift: U32}

def Rl.off(r: Rl) -> U32:
  match r:
    case Rl{off, sym, isize, shift}: off


def Rl.isize(r: Rl) -> U32:
  match r:
    case Rl{off, sym, isize, shift}: isize

def Rl.shift(r: Rl) -> U32:
  match r:
    case Rl{off, sym, isize, shift}: shift

def reloc.claims(+typ: U32, arm: U32) -> Bool: U32.is_eq(typ, arm)

def pd.reloc_kind(+typ: U32) -> U32:
  Bool.pick(U32, reloc.claims(typ, RELOC_64()), RELOC_64(),
    Bool.pick(U32, reloc.claims(typ, RELOC_32()), RELOC_32(),
      Bool.pick(U32, reloc.claims(typ, RELOC_32_HI()), RELOC_32_HI(), RELOC_NONE())))

def pd.reloc.off(+a: U32, kind: U32) -> U32:
  Bool.pick(U32, U32.is_eq(kind, RELOC_64()), a, U32.add(a, 4))

def pd.reloc.isize(kind: U32) -> U32:
  Bool.pick(U32, U32.is_eq(kind, RELOC_64()), W64(), W32())

def pd.reloc.shift(kind: U32) -> U32:
  Bool.pick(U32, U32.is_eq(kind, RELOC_32_HI()), 32, 0)

type Rf is Data:
  Rf{rs: List<&2, Rl>, refused: Bool}

def Rf.put.at(+kind: U32, a: U32, sym: U32, rf: Rf) -> Rf:
  match rf:
    case Rf{+rs, +refused}:
      Bool.pick(Rf, Bool.or(refused, U32.is_zero(kind)), Rf{Nil{}, True{}},
                Rf{List.append(&2, Rl, rs,
                      [Rl{pd.reloc.off(a, kind), sym, pd.reloc.isize(kind),
                          pd.reloc.shift(kind)}]), refused})


type Rb is Data:
  Rb{a: U32, sym: U32, typ: U32}

def Rf.go(ts: List<&2, Rb>, +rf: Rf) -> Rf:
  match ts:
    case Nil{}: rf
    case Rb{a, sym, typ} <> t: Rf.go(t, Rf.put.at(pd.reloc_kind(typ), a, sym, rf))

def GLOBAL_MAX_X() -> U32: 2147483647
def GLOBAL_MAX_Y() -> U32: 65535
def GLOBAL_MAX_Z() -> U32: 65535
def LOCAL_MAX_X() -> U32: 1024
def LOCAL_MAX_Y() -> U32: 1024
def LOCAL_MAX_Z() -> U32: 64
def THREADS_MAX() -> U32: 1024

def exec.ok.prod(+pr: U32, max_threads: U32) -> Bool:
  Bool.not(Bool.or(U32.is_gt(pr, THREADS_MAX()), U32.is_lt(max_threads, pr)))

def exec.gmax(ix: U32) -> U32:
  match ix:
    case 0: GLOBAL_MAX_X()
    case 1: GLOBAL_MAX_Y()
    case 2: GLOBAL_MAX_Z()
    case _: 0

def exec.lmax(ix: U32) -> U32:
  match ix:
    case 0: LOCAL_MAX_X()
    case 1: LOCAL_MAX_Y()
    case 2: LOCAL_MAX_Z()
    case _: 0

def exec.g_ok(v: U32, ix: U32) -> Bool: Bool.not(U32.is_gt(v, exec.gmax(ix)))
def exec.l_ok(v: U32, ix: U32) -> Bool: Bool.not(U32.is_gt(v, exec.lmax(ix)))

type Dim is Data:
  Dim{gx: U32, gy: U32, gz: U32, lx: U32, ly: U32, lz: U32}

def Dim.gx(+d: Dim) -> U32:
  match d:
    case Dim{gx, gy, gz, lx, ly, lz}: gx

def Dim.gy(+d: Dim) -> U32:
  match d:
    case Dim{gx, gy, gz, lx, ly, lz}: gy

def Dim.gz(+d: Dim) -> U32:
  match d:
    case Dim{gx, gy, gz, lx, ly, lz}: gz

def Dim.lx(+d: Dim) -> U32:
  match d:
    case Dim{gx, gy, gz, lx, ly, lz}: lx

def Dim.ly(+d: Dim) -> U32:
  match d:
    case Dim{gx, gy, gz, lx, ly, lz}: ly

def Dim.lz(+d: Dim) -> U32:
  match d:
    case Dim{gx, gy, gz, lx, ly, lz}: lz

def exec.ok.dims(+d: Dim) -> Bool:
  Bool.and(Bool.and(exec.g_ok(Dim.gx(d), 0), exec.g_ok(Dim.gy(d), 1)),
    Bool.and(Bool.and(exec.g_ok(Dim.gz(d), 2), exec.l_ok(Dim.lx(d), 0)),
      Bool.and(exec.l_ok(Dim.ly(d), 1), exec.l_ok(Dim.lz(d), 2))))

def DEPENDENT_ACTION() -> U32: 1
def DEPENDENT_PREFETCH() -> U32: 1
def DEPENDENT_ENABLE() -> U32: 1

def cq.pm.at(pma: Bool, t: Tr) -> Tr:
  match pma:
    case True{}: nvm.emit(1, M_PM_TRIGGER(), nvm.words_of(NVALS_ONE()), NVM_TYP2(), [0], t)
    case False{}: t

def cq.pcas.at(qmd_addr_hi: U32, t: Tr) -> Tr:
  nvm.emit(1, M_SEND_PCAS_A(), nvm.words_of(NVALS_ONE()), NVM_TYP2(), [qmd_addr_hi], t)

def cq.pcas2.at(pcas2: U32, t: Tr) -> Tr:
  nvm.emit(1, M_SEND_SIGNALING_PCAS2_B(), nvm.words_of(NVALS_ONE()), NVM_TYP2(),
           [pcas2], t)

def cq.exec.open(pma: Bool, qmd_addr_hi: U32, pcas2: U32, t: Tr) -> Tr:
  cq.pcas2.at(pcas2, cq.pcas.at(qmd_addr_hi, cq.pm.at(pma, t)))

def cq.exec.at(prev: Bool, pma: Bool, qmd_addr_hi: U32, pcas2: U32, +t: Tr) -> Tr:
  Bool.pick(Tr, prev, t, cq.exec.open(pma, qmd_addr_hi, pcas2, t))

def cq.exec(prev: Bool, pma: Bool, qmd_addr_hi: U32, pcas2: U32, t: Tr) -> Tr:
  cq.exec.at(prev, pma, qmd_addr_hi, pcas2, t)

type PKey is Data:
  PKey{src3: U32, dev0: U32, dev1: U32}

def PKey.src3(+k: PKey) -> U32:
  match k:
    case PKey{src3, dev0, dev1}: src3

def PKey.dev0(k: PKey) -> U32:
  match k:
    case PKey{src3, dev0, dev1}: dev0


def pc.same(+a: PKey, +b: PKey) -> Bool:
  Bool.and(U32.is_eq(PKey.src3(a), PKey.src3(b)), U32.is_eq(PKey.dev0(a), PKey.dev0(b)))

def pc.find.go(+k: PKey, ks: List<&2, PKey>, +at: U32, got: U32) -> U32:
  match ks:
    case Nil{}: got
    case +x <> t: pc.find.go(k, t, U32.add(at, 1), Bool.pick(U32, pc.same(k, x), at, got))

def pc.find.at(+k: PKey, +ks: List<&2, PKey>) -> U32:
  pc.find.go(k, ks, 0, U32.from_nat(List.length(&2, PKey, ks)))

def pc.find(k: PKey, ks: List<&2, PKey>) -> U32: pc.find.at(k, ks)

type PC is Data:
  PC{cnt: U32, uid: U32, misses: U32, hits: U32, keys: List<&2, PKey>, ords: List<&2, U32>}

def PC.of() -> PC: PC{0, 0, 0, 0, Nil{}, Nil{}}

def PC.n(p: PC) -> U32:
  match p:
    case PC{cnt, uid, misses, hits, keys, ords}: cnt

def PC.next(p: PC) -> U32:
  match p:
    case PC{cnt, uid, misses, hits, keys, ords}: uid

def PC.miss(p: PC) -> U32:
  match p:
    case PC{cnt, uid, misses, hits, keys, ords}: misses

def PC.hit(p: PC) -> U32:
  match p:
    case PC{cnt, uid, misses, hits, keys, ords}: hits

def PC.ks(p: PC) -> List<&2, PKey>:
  match p:
    case PC{cnt, uid, misses, hits, keys, ords}: keys

def PC.ord(p: PC) -> List<&2, U32>:
  match p:
    case PC{cnt, uid, misses, hits, keys, ords}: ords

def PC.at(+p: PC, cnt: U32, ks: List<&2, PKey>, misses: U32, hits: U32,
          ords: List<&2, U32>, uid: U32) -> PC:
  PC{cnt, uid, misses, hits, ks, ords}

def pc.new_id(p: PC) -> U32: PC.next(p)

# `if (cached := cache.get(key)) is None: ... cache[key] = ...` -- the branch is a
def pc.hit_arm(+p: PC) -> PC:
  PC.at(p, PC.n(p), PC.ks(p), PC.miss(p), U32.add(PC.hit(p), 1), PC.ord(p), PC.next(p))

def pc.miss_arm(k: PKey, +p: PC) -> PC:
  PC.at(p, U32.add(PC.n(p), 1), List.append(&2, PKey, PC.ks(p), [k]),
        U32.add(PC.miss(p), 1), PC.hit(p),
        List.append(&2, U32, PC.ord(p), [pc.new_id(p)]), U32.add(PC.next(p), 1))

def pc.put.at(found: U32, +k: PKey, +p: PC) -> PC:
  Bool.pick(PC, U32.is_lt(found, U32.from_nat(List.length(&2, PKey, PC.ks(p)))),
            pc.hit_arm(p), pc.miss_arm(k, p))

def pc.put(+k: PKey, +p: PC) -> PC: pc.put.at(pc.find(k, PC.ks(p)), k, p)


def GPPUT_OFF() -> U32: 140

def dev.gpput_off(off: U32, entries: U32) -> U32:
  U32.add(U32.add(off, U32.mul(entries, 8)), GPPUT_OFF())

def dev.fifos_ring(+r: D.BFound, entries: U32, off: U32) -> D.BFound:
  D.bview(D.BFound.ar(r), 0, entries, S.uint64(), off)

def dev.fifos_pair(+r: D.BFound, entries: U32, off: U32) -> D.BFound:
  D.bview(D.BFound.ar(r), 0, 1, S.uint32(), dev.gpput_off(off, entries))

def dev.fifos_root(+entries: U32, +off: U32) -> D.BFound:
  dev.fifos_ring(D.bnew(D.bar_empty(),
                  D.root(3, GPFIFO_ALLOC(), S.uint8(), D.spec())), entries, off)

def SLM_GRAN() -> U32: 32
def BPT_GRAN() -> U32: 512
def BPT_ROUND() -> U32: 32768
def TOT_ROUND() -> U32: 131072
def WARP_THREADS() -> U32: 32

def HOST_PAGESIZE() -> U32: 16384
def HUGE_PAGESIZE() -> U32: 2097152
def HUGE_THRESHOLD() -> U32: 8388608
def DEV_PAGESIZE() -> U32: 4096

def alloc.page_size(+size: U32, uncached: Bool, host: Bool, mock: Bool) -> U32:
  Bool.pick(U32, Bool.or(uncached, host), HOST_PAGESIZE(),
    Bool.pick(U32, U32.is_ge(size, HUGE_THRESHOLD()), HUGE_PAGESIZE(),
      Bool.pick(U32, mock, HOST_PAGESIZE(), DEV_PAGESIZE())))

def VID_ROUND() -> U32: 2097152
def VID_TOP_ROUND() -> U32: 65536
def VID_PAD() -> U32: 65536
def VID_ROW_BYTES() -> U32: 608
def VID_UNK_SIZE() -> U32: 2097152
def DEV_ERR_VID() -> String: "Video decoder class not available."

def dev.vid_ok(viddec: U32) -> Bool: Bool.not(U32.is_zero(viddec))

def vid64(n: U32) -> U32: H.round_up_u32(n, 64)

def iface.unknown() -> String: "Unknown error"

def iface.err_str.at(+status: U32, +name: String) -> String:
  String.concat([U32.show(status), ": ", name])

def iface.err_str_of(status: U32, name: String) -> String:
  iface.err_str.at(status, name)

def ACCESS_READ() -> String: "READ"
def ACCESS_STRONG() -> String: "STRONG"
def ACCESS_WEAK() -> String: "WEAK"

def to_name.join.parts(parts: List<&2, String>, +acc: List<&2, String>) -> String:
  match parts:
    case Nil{}: String.concat(acc)
    case h <> Nil{}: to_name.join.parts(Nil{}, List.append(&2, String, acc, [h]))
    case h <> t: to_name.join.parts(t, List.append(&2, String, acc, [String.concat([h, "_"])]))

def to_name.norm(+s: String) -> String:
  String.to_lower(to_name.join.parts(String.split(s, ':'), Nil{}))

def to_name.join.go(parts: List<&2, String>, acc: List<&2, String>) -> String:
  match parts:
    case Nil{}: String.join(List.reverse(&2, String, acc), "_")
    case h <> t: to_name.join.go(t, to_name.norm(h) <> acc)

def to_name(+parts: List<&2, String>) -> String:
  to_name.join.go(parts, Nil{})

def REG_CHUNK() -> U32: 124
def REG_MASK_LO() -> U32: 4294967295

def dev.reg_nchunks(n: U32) -> U32: H.ceildiv_u32(n, REG_CHUNK())

def dev.reg_clen.at(rem: U32, chunks: U32) -> U32:
  Bool.pick(U32, U32.is_zero(chunks), 0, rem)

def dev.reg_clen(+n: U32) -> U32:
  dev.reg_clen.at(U32.sub(n, U32.mul(U32.sub(dev.reg_nchunks(n), 1), REG_CHUNK())),
                  dev.reg_nchunks(n))

def PROF_BW_GPC_BASE() -> U32: 2097152
def PROF_PRE_GPC_BASE() -> U32: 1572864
def PROF_GPC_STRIDE() -> U32: 16384
def PROF_TPC_STRIDE_PRE() -> U32: 512
def PROF_SM_BASE_BW() -> U32: 2048
def PROF_SM_STRIDE() -> U32: 512

def prof.sm_base(sm: U32) -> U32:
  match sm:
    case 0: 1024
    case _: 4096

def prof.tpc_cnt.go(n: Nat, +mask: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m: prof.tpc_cnt.go(m, U32.shrn(mask, 1n),
      U32.add(got, U32.and(mask, 1)))

def prof.tpc_cnt(mask: U32) -> U32: prof.tpc_cnt.go(32n, mask, 0)

def query_litter.at(+ix: U32) -> Bool:
  Bool.or(U32.is_eq(ix, 0), Bool.or(U32.is_eq(ix, 1), U32.is_eq(ix, 2)))

def query_litter(ix: U32) -> Bool: query_litter.at(ix)

def query_name.at(lit: Bool) -> String:
  Bool.pick(String, lit, "NV2080_CTRL_GR_INFO_INDEX_LITTER_",
    "NV2080_CTRL_GR_INFO_INDEX_")

def query_name(ix: U32) -> String: query_name.at(query_litter(ix))

def query_ix.at(+ix: U32) -> U32:
  Bool.pick(U32, U32.is_eq(ix, 0), 20, Bool.pick(U32, U32.is_eq(ix, 1), 23,
    Bool.pick(U32, U32.is_eq(ix, 2), 32, Bool.pick(U32, U32.is_eq(ix, 3), 13, 12))))

def query_ix(ix: U32) -> U32: query_ix.at(ix)

# ===========================================================================

def Rf.rs(+r: Rf) -> List<&2, Rl>:
  match r:
    case Rf{rs, refused}: rs

def rl_at.at(m: Maybe<&2, Rl>) -> Rl:
  match m:
    case None{}: Rl{0, 0, 0, 0}
    case Some{+x}: x

def rl_at(rs: List<&2, Rl>, n: Nat) -> Rl:
  rl_at.at(List.get(&2, Rl, rs, n))

def K1() -> PKey: PKey{100, 0, 0}
def K2() -> PKey: PKey{200, 0, 0}
def K1_OTHER_DEV() -> PKey: PKey{100, 1, 0}

def pc_one(p: PC, k: PKey) -> PC: pc.put(k, p)

def pc_two() -> PC: pc_one(pc_one(PC.of(), K1()), K2())

