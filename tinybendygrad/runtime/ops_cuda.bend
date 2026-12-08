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

# device.py:89 `BufferSpec`, and only the three fields the three allocators read.
type Spec is Data:
  Spec{host: Bool, cpu: Bool, ext: U32}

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

# the CUDA DEVICE, ops_cuda.py:104-122. `didx` is cu:104's device id, `ctx` the
type CuDev is Data:
  CuDev{didx: U32, ctx: U32, maj: U32, min: U32, s0: U32, s1: U32,
        ncaps: U32, cap0: U32, cap1: U32, cap2: U32, cap3: U32,
        arch: String, tag: U32, t: CL.Tr}

# cu:106 `check(cuda.cuDeviceGet(ctypes.byref(x), device_id))`.
# TODO(p3) runtime/ops_cuda.py:57  symbol=cuda_submit  -- the rule's PATTERN also moved, from
# cu:112 `UPat(Ops.PARAM, tag="cuda")` and cu:113 `tag="stamp"` -- the two tags
def CU_KERNARGS_BASE() -> U32: 8

# `size = max([o + w.dtype.itemsize ...], default=8) - 8` -- the END of the last
def cu.launch_size.at(+end: U32, +best: U32) -> U32:
  Bool.pick(U32, U32.is_lt(best, end), end, best)

def cu.launch_size.go(ends: List<&2, U32>, best: U32) -> U32:
  match ends:
    case Nil{}: U32.sub(best, CU_KERNARGS_BASE())
    case e <> t: cu.launch_size.go(t, cu.launch_size.at(e, best))

# cu:49-52 `exec` -- `obj, bufs, vals = prg.to_elf(), get_call_arg_uops(call),
# cu:84-92 `_map` -- the branch that matters is `buf.device.startswith("CUDA")`
# PART 4 -- CUDA. cu:17-129.
