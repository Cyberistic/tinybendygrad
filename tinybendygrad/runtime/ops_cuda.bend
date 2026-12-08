import Base
import ../helpers.bend as H
import ./ops_cl.bend as CL

# tree `ops_cuda.py` is 126 lines: `count` is at tinygrad/runtime/ops_cuda.py:122 symbol=count and

def vend.cu() -> List<&2, String>:
  ["", "", "cuDeviceGet", "cuDeviceGetCount", "", "", "cuInit", "cuCtxCreate_v2",
   "cuCtxSetCurrent", "cuStreamCreate", "", "cuModuleLoadData", "", "", "",
   "cuModuleGetFunction", "", "", "", "cuMemAlloc_v2", "cuMemHostAlloc",
   "cuMemFree_v2", "cuMemFreeHost", "cuMemHostRegister_v2", "cuMemHostUnregister",
   "cuMemcpyAsync", "cuMemcpyAsync", "cuCtxSynchronize", "", "", "cuLaunchKernel",
   "", "", "", "cuStreamWriteValue64_v2", "cuStreamWaitValue64_v2",
   "cuLaunchHostFunc", "cuDeviceComputeCapability", ""]

def vend.cu.of(+op: U32) -> String: CL.one_s(List.get(&2, String, vend.cu(), U32.to_nat(op)))

def vend.name(+op: U32) -> String: vend.cu.of(op)

def cu_err_n() -> U32: 92

def CUDA_SUCCESS() -> U32: 0

def cu_handle_words() -> U32: 4
def cu_handles_tail() -> U32: 0
def cu_nstreams() -> U32: 2

# device.py:89 `BufferSpec`, and only the three fields the three allocators read.
type Spec is Data:
  Spec{host: Bool, cpu: Bool, ext: U32}

def Spec.host(+s: Spec) -> Bool:
  match s:
    case Spec{host, cpu, ext}: host

def Spec.cpu(+s: Spec) -> Bool:
  match s:
    case Spec{host, cpu, ext}: cpu

def Spec.ext(+s: Spec) -> U32:
  match s:
    case Spec{host, cpu, ext}: ext

def Spec.of(host: Bool, cpu: Bool, ext: U32) -> Spec: Spec{host, cpu, ext}

def cu.sync(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_FINISH(), "0", t)

def vend.line(+c: CL.Call) -> String:
  String.concat([vend.name(CL.Call.op(c)), "(", CL.Call.arg(c), ")"])

def vend.trace.put(c: CL.Call, +acc: List<&2, String>) -> List<&2, String>:
  List.append(&2, String, acc, [vend.line(c)])

def vend.trace.go(cs: List<&2, CL.Call>, +acc: List<&2, String>) -> List<&2, String>:
  match cs:
    case Nil{}: acc
    case c <> t: vend.trace.go(t, vend.trace.put(c, acc))

def vend.trace(cs: List<&2, CL.Call>) -> String:
  String.join(vend.trace.go(cs, Nil{}), " ")

def CU_STREAM_NON_BLOCKING() -> U32: 1
def CU_STREAM_WAIT_VALUE_GEQ() -> U32: 0
def CU_STREAM_WRITE_VALUE_DEFAULT() -> U32: 0

def CU_RT_VARS() -> U32: 4
def CU_IDX_CTX() -> U32: 0
def CU_IDX_COMPUTE() -> U32: 1
def CU_IDX_COPY() -> U32: 2
def CU_IDX_STATUS() -> U32: 3

def CU_KERNARGS_BYTES() -> U32: 8
def CU_DESC_WORDS() -> U32: 5
def CU_DESC_BYTES() -> U32: 40

# the CUDA DEVICE, ops_cuda.py:104-122. `didx` is cu:104's device id, `ctx` the
type CuDev is Data:
  CuDev{didx: U32, ctx: U32, maj: U32, min: U32, s0: U32, s1: U32,
        ncaps: U32, cap0: U32, cap1: U32, cap2: U32, cap3: U32,
        arch: String, tag: U32, t: CL.Tr}

def CuDev.ctx(d: CuDev) -> U32:
  match d:
    case CuDev{didx, ctx, maj, min, s0, s1, ncaps, cap0, cap1, cap2, cap3, arch, tag, t}: ctx

def CuDev.t(d: CuDev) -> CL.Tr:
  match d:
    case CuDev{didx, ctx, maj, min, s0, s1, ncaps, cap0, cap1, cap2, cap3, arch, tag, t}: t

def cu_didx(+device: String) -> U32: CL.cl_dev_index(device)

# cu:106 `check(cuda.cuDeviceGet(ctypes.byref(x), device_id))`.
def CU_TAG_CUDA() -> U32: 1
def CU_TAG_STAMP() -> U32: 2
def CU_TAG_FUNC() -> U32: 3
def CU_TAG_NONE() -> U32: 0

def CU_NAME_FN() -> String: "b"
def CU_TAGWORD_FUNCTION() -> String: "function"
def CU_TAGWORD_COMPUTE() -> String: "submit_cuda_compute"
def CU_TAGWORD_COPY() -> String: "submit_cuda_copy"

# TODO(p3) runtime/ops_cuda.py:57  symbol=cuda_submit  -- the rule's PATTERN also moved, from
def cu.encode_tags() -> List<&2, String>: [CU_TAGWORD_COMPUTE(), CU_TAGWORD_COPY()]

def cu.encode_pick.at(is_cp: Bool, is_cc: Bool, a: U32, b: U32, c: U32) -> U32:
  match is_cp:
    case True{}: b
    case False{}: Bool.pick(U32, is_cc, c, a)

def cu.encode_pick(+tag: U32) -> U32:
  cu.encode_pick.at(U32.is_eq(tag, CU_TAG_CUDA()), U32.is_eq(tag, CU_TAG_STAMP()),
                    CU_TAG_NONE(), CU_TAG_CUDA(), CU_TAG_STAMP())

def cu.init.dev(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_GET_DEVICES(), U32.show(0), t)

def cu.init.ctx(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_CTX_CREATE(), "0", t)

def cu.init.drv(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_INIT(), "0", t)

def cu.compute_cap(did: U32, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_COMPUTE_CAP(), U32.show(did), t)

def cu.stream_create(i: U32, +t: CL.Tr) -> CL.Tr:
  CL.Tr.emit(CL.OP_QUEUE_CREATE(), U32.show(CU_STREAM_NON_BLOCKING()), t)

def cu.arch_prefix() -> String: "sm_"

def cu.arch_of(+maj: U32, +min: U32) -> String:
  String.concat([cu.arch_prefix(), U32.show(maj), U32.show(min)])

def cu.init(+device: String, +maj: U32, +min: U32, +t: CL.Tr) -> CuDev:
  +t1 = cu.init.drv(t)
  +t2 = cu.init.dev(t1)
  +t3 = cu.init.ctx(t2)
  +t4 = cu.compute_cap(cu_didx(device), t3)
  +t5 = cu.stream_create(0, t4)
  +t6 = cu.stream_create(1, t5)
  CuDev{cu_didx(device), CL.Tr.here(t2), maj, min, CL.Tr.here(t4), CL.Tr.here(t5),
        cu_handle_words(), CL.Tr.here(t1), CL.Tr.here(t4), CL.Tr.here(t5), cu_handles_tail(),
        cu.arch_of(maj, min), CU_TAG_CUDA(), t6}

# cu:112 `UPat(Ops.PARAM, tag="cuda")` and cu:113 `tag="stamp"` -- the two tags
def cu.stream_slot.at(is_copy: Bool) -> U32: Bool.pick(U32, is_copy, CU_IDX_COPY(), CU_IDX_COMPUTE())

def cu.stream_slot(queue: String) -> U32:
  cu.stream_slot.at(String.starts_with(queue, "COPY"))
def cu.q_init(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_CTX_SET(), U32.show(CU_IDX_CTX()), t)

def CU_KERNARGS_BASE() -> U32: 8

# `size = max([o + w.dtype.itemsize ...], default=8) - 8` -- the END of the last
def cu.launch_size.at(+end: U32, +best: U32) -> U32:
  Bool.pick(U32, U32.is_lt(best, end), end, best)

def cu.launch_size.go(ends: List<&2, U32>, best: U32) -> U32:
  match ends:
    case Nil{}: U32.sub(best, CU_KERNARGS_BASE())
    case e <> t: cu.launch_size.go(t, cu.launch_size.at(e, best))

def cu.launch_size(ends: List<&2, U32>) -> U32:
  cu.launch_size.go(ends, CU_KERNARGS_BASE())

def CU_DESC_OFF() -> U32: 40

def cu.kernarg_extra(blob_after: U32) -> U32: U32.sub(blob_after, CU_DESC_OFF())

def cu.desc_words() -> List<&2, U32>: [1, 0, 2, 0, 0]

def cu.launch(extra: U32, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_LAUNCH(), U32.show(extra), t)

def cu.copy(sz: U32, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_COPY_IN(), U32.show(sz), t)

def cu.wait(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_WAIT_VALUE(), U32.show(CU_STREAM_WAIT_VALUE_GEQ()), t)

def cu.signal(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_SIGNAL(), U32.show(CU_STREAM_WRITE_VALUE_DEFAULT()), t)

def CU_SIGNAL_SLOT() -> U32: 1

def cu.timestamp(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_HOST_FUNC(), U32.show(CU_SIGNAL_SLOT()), t)

def cu.submit(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_SIGNAL(), U32.show(CU_IDX_STATUS()), t)

# cu:49-52 `exec` -- `obj, bufs, vals = prg.to_elf(), get_call_arg_uops(call),
def cu.exec(nbufs: U32, nvals: U32, +t: CL.Tr) -> CL.Tr:
  cu.launch(0, t)

def cu.alloc.ext(ptr: U32, +t: CL.Tr) -> CL.Tr: t

def cu.alloc.host(size: U32, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_ALLOC_HOST(), U32.show(size), t)

def cu.alloc.dev(size: U32, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_ALLOC(), U32.show(size), t)

def spec.is_host(+s: Spec) -> Bool: Bool.or(Spec.host(s), Spec.cpu(s))

def cu.alloc.at(is_ext: Bool, is_host: Bool, size: U32, ptr: U32, +t: CL.Tr) -> CL.Tr:
  match is_ext:
    case True{}: cu.alloc.ext(ptr, t)
    case False{}:
      match is_host:
        case True{}: cu.alloc.host(size, t)
        case False{}: cu.alloc.dev(size, t)

def cu.alloc(size: U32, +s: Spec, +t: CL.Tr) -> CL.Tr:
  cu.alloc.at(Bool.not(U32.is_zero(Spec.ext(s))), spec.is_host(s), size, Spec.ext(s), t)

def cu.free.at(is_host: Bool, host: U32, dev: U32, +t: CL.Tr) -> CL.Tr:
  match is_host:
    case True{}: CL.Tr.emit(CL.OP_FREE_HOST(), U32.show(host), t)
    case False{}: CL.Tr.emit(CL.OP_FREE(), U32.show(dev), t)

def cu.free(+s: Spec, +buf: U32, +t: CL.Tr) -> CL.Tr:
  cu.free.at(spec.is_host(s), buf, buf, cu.sync(t))

# cu:84-92 `_map` -- the branch that matters is `buf.device.startswith("CUDA")`
def cu.map_err_ctx() -> String: " device memory is only reachable through the host"
def cu.map_err_align() -> String: " memory is not page aligned host memory"
def NO_REFUSAL() -> String: ""


def cu.map_err.at(is_cuda: Bool, has_host: Bool, aligned: Bool, +device: String) -> String:
  +no_host = Bool.not(has_host)
  +unusable = Bool.or(no_host, Bool.not(aligned))
  Bool.pick(String, is_cuda,
    Bool.pick(String, no_host, String.concat([device, cu.map_err_ctx()]), NO_REFUSAL()),
    Bool.pick(String, unusable, String.concat([device, cu.map_err_align()]), NO_REFUSAL()))

def cu.map_err(+device: String, is_cuda: Bool, has_host: Bool, aligned: Bool) -> String:
  cu.map_err.at(is_cuda, has_host, aligned, device)

def cu.map.at(registered: Bool, nbytes: U32, +t: CL.Tr) -> CL.Tr:
  match registered:
    case True{}: CL.Tr.emit(CL.OP_HOST_REGISTER(), U32.show(nbytes), t)
    case False{}: CL.Tr.emit(CL.OP_HOST_REGISTER(), U32.show(nbytes), t)

def cu.map_ok(registered: Bool) -> Bool: Bool.not(registered)

def cu.unmap.at(ours: Bool, buf: U32, +t: CL.Tr) -> CL.Tr:
  match ours:
    case True{}: CL.Tr.emit(CL.OP_HOST_UNREGISTER(), U32.show(buf), t)
    case False{}: t

def cu.handles(d: CuDev) -> List<&2, U32>: [CuDev.ctx(d), 0, 0, 0]

def cu.build.after(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_KERNEL(), "0", t)

def cu.function(libn: U32, +t: CL.Tr) -> CL.Tr: cu.build.after(CL.Tr.emit(CL.OP_PRG_FROM_BIN(), U32.show(libn), t))
def cu.count(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_GET_DEVICE_COUNT(), "0", t)

def cu.wait_signal(+t: CL.Tr) -> CL.Tr: cu.sync(CL.Tr.emit(CL.OP_CTX_SET(), "0", t))

# PART 4 -- CUDA. cu:17-129.

def CUDEV0() -> String: ""
def CUDEV1() -> String: "CUDA:1"

def fx_cu() -> CuDev: cu.init(CUDEV1(), 8, 6, CL.Tr.of())

def cu_alloc_trace(s: Spec, size: U32) -> CL.Tr: cu.alloc(size, s, CL.Tr.of())

