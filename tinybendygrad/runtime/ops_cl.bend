# (device.py:372) is the one entry point all three share. So the three files are
import Base
import ../helpers.bend as H


def V_CL() -> U32: 0

def OP_NONE() -> U32: 0
def OP_SET_DEVICE() -> U32: 1
def OP_GET_DEVICES() -> U32: 2
def OP_GET_DEVICE_COUNT() -> U32: 3
def OP_GET_DEVICE_INFO() -> U32: 4
def OP_GET_DEVICE_PROPS() -> U32: 5
def OP_INIT() -> U32: 6
def OP_CTX_CREATE() -> U32: 7
def OP_CTX_SET() -> U32: 8
def OP_QUEUE_CREATE() -> U32: 9
def OP_PRG_FROM_SRC() -> U32: 10
def OP_PRG_FROM_BIN() -> U32: 11
def OP_BUILD() -> U32: 12
def OP_BUILD_LOG() -> U32: 13
def OP_PRG_INFO() -> U32: 14
def OP_KERNEL() -> U32: 15
def OP_RELEASE_KERNEL() -> U32: 16
def OP_RELEASE_PRG() -> U32: 17
def OP_PLATFORMS() -> U32: 18
def OP_ALLOC() -> U32: 19
def OP_ALLOC_HOST() -> U32: 20
def OP_FREE() -> U32: 21
def OP_FREE_HOST() -> U32: 22
def OP_HOST_REGISTER() -> U32: 23
def OP_HOST_UNREGISTER() -> U32: 24
def OP_COPY_IN() -> U32: 25
def OP_COPY_OUT() -> U32: 26
def OP_FINISH() -> U32: 27
def OP_IMAGE() -> U32: 28
def OP_SET_ARG() -> U32: 29
def OP_LAUNCH() -> U32: 30
def OP_WAIT_EVENT() -> U32: 31
def OP_TIME_START() -> U32: 32
def OP_TIME_END() -> U32: 33
def OP_SIGNAL() -> U32: 34
def OP_WAIT_VALUE() -> U32: 35
def OP_HOST_FUNC() -> U32: 36
def OP_COMPUTE_CAP() -> U32: 37
def OP_ERRSTR() -> U32: 38
def OP_N() -> U32: 39

def vend.cl() -> List<&2, String>:
  ["", "", "clGetDeviceIDs", "", "clGetDeviceInfo", "", "", "clCreateContext", "",
   "clCreateCommandQueue", "clCreateProgramWithSource", "clCreateProgramWithBinary",
   "clBuildProgram", "clGetProgramBuildInfo", "clGetProgramInfo", "clCreateKernel",
   "clReleaseKernel", "clReleaseProgram", "clGetPlatformIDs", "clCreateBuffer",
   "", "clReleaseMemObject", "", "", "", "clEnqueueWriteBuffer",
   "clEnqueueReadBuffer", "clFinish", "clCreateImage", "clSetKernelArg",
   "clEnqueueNDRangeKernel", "clWaitForEvents", "", "clGetEventProfilingInfo", "",
   "", "", "", ""]

def vend.argname() -> List<&2, String>:
  ["", "device id", "device count", "device count", "info param", "props ptr",
   "", "context", "", "queue kind", "source", "binary", "build options",
   "build param", "program param", "kernel name", "", "", "num platforms",
   "size", "size", "", "", "size", "size", "size", "size", "queue", "queue",
   "arg index", "work dims", "event count", "", "profiling param", "signal value",
   "value", "slot", "major", "function"]

def one_s(+m: Maybe<&2, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "-"

def one_u(+m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{s}: s
    case None{}: 0
def vend.cl.of(+op: U32) -> String: one_s(List.get(&2, String, vend.cl(), U32.to_nat(op)))

def vend.name(+op: U32) -> String: vend.cl.of(op)

def vend.count.at(xs: List<&2, String>) -> U32:
  match xs:
    case Nil{}: 0
    case h <> t: U32.add(Bool.to_u32(Bool.not(String.eq(h, ""))), vend.count.at(t))

def vend.count() -> U32: vend.count.at(vend.cl())


def cl_unchecked() -> List<&2, U32>: Nil{}

def is_unchecked(+xs: List<&2, U32>, +op: U32) -> Bool: List.contains(~U32, ~U32.is_eq, xs, op)

def vend.checked(+op: U32) -> Bool: Bool.not(is_unchecked(cl_unchecked(), op))

def chk_count.at(n: Nat, +op: U32) -> U32:
  match n:
    case 0n: 0
    case 1n+m: U32.add(Bool.to_u32(vend.checked(op)), chk_count.at(m, U32.add(op, 1)))

def chk_count() -> U32: chk_count.at(U32.to_nat(OP_N()), 0)


def digits() -> List<&2, String>:
  ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]

def dgt(d: U32) -> String: one_s(List.get(&2, String, digits(), U32.to_nat(d)))

def p10s() -> List<&2, U32>:
  [10, 100, 1000, 10000, 100000, 1000000, 10000000, 100000000, 1000000000]

def dec_len.at(+ps: List<&2, U32>, +v: U32, +acc: U32) -> U32:
  match ps:
    case Nil{}: acc
    case p <> t: Bool.pick(U32, U32.is_lt(v, p), acc, dec_len.at(t, v, U32.add(acc, 1)))

def dec_len(v: U32) -> U32: dec_len.at(p10s(), v, 1)

def u32_dec.step(n: Nat, +v: U32, acc: String) -> String:
  match n:
    case 0n: acc
    case 1n+m: u32_dec.step(m, U32.div(v, 10), String.concat([dgt(U32.mod(v, 10)), acc]))

def u32_dec(+v: U32) -> String: u32_dec.step(U32.to_nat(dec_len(v)), v, "")

def u32s.at(is_neg: Bool, v: U32) -> String:
  match is_neg:
    case True{}: String.concat(["-", u32_dec(U32.sub(0, v))])
    case False{}: u32_dec(v)

# `0x80000000` is the sign bit. `U32.shrn` is LOGICAL, so this is the whole test.
def u32s(+v: U32) -> String: u32s.at(Bool.not(U32.is_zero(U32.and(v, 2147483648))), v)

def cl_err_code() -> List<&2, U32>:
  [0, 4294967295, 4294967294, 4294967293, 4294967292, 4294967291, 4294967290, 4294967289,
   4294967288, 4294967287, 4294967286, 4294967285, 4294967284, 4294967283, 4294967282, 4294967281,
   4294967280, 4294967279, 4294967278, 4294967277, 4294967266, 4294967265, 4294967264, 4294967263,
   4294967262, 4294967261, 4294967260, 4294967259, 4294967258, 4294967257, 4294967256, 4294967255,
   4294967254, 4294967253, 4294967252, 4294967251, 4294967250, 4294967249, 4294967248, 4294967247,
   4294967246, 4294967245, 4294967244, 4294967243, 4294967242, 4294967241, 4294967240, 4294967239,
   4294967238, 4294967237, 4294967236, 4294967235, 4294967234, 4294967233, 4294967232, 4294967231,
   4294967230, 4294967229, 4294967228, 4294967227, 4294967226, 4294967225, 4294967224]

def cl_err_name() -> List<&2, String>:
  ["CL_SUCCESS", "CL_DEVICE_NOT_FOUND", "CL_DEVICE_NOT_AVAILABLE",
   "CL_COMPILER_NOT_AVAILABLE", "CL_MEM_OBJECT_ALLOCATION_FAILURE",
   "CL_OUT_OF_RESOURCES", "CL_OUT_OF_HOST_MEMORY", "CL_PROFILING_INFO_NOT_AVAILABLE",
   "CL_MEM_COPY_OVERLAP", "CL_IMAGE_FORMAT_MISMATCH",
   "CL_IMAGE_FORMAT_NOT_SUPPORTED", "CL_BUILD_PROGRAM_FAILURE", "CL_MAP_FAILURE",
   "CL_MISALIGNED_SUB_BUFFER_OFFSET", "CL_EXEC_STATUS_ERROR_FOR_EVENTS_IN_WAIT_LIST",
   "CL_COMPILE_PROGRAM_FAILURE", "CL_LINKER_NOT_AVAILABLE",
   "CL_LINK_PROGRAM_FAILURE", "CL_DEVICE_PARTITION_FAILED",
   "CL_KERNEL_ARG_INFO_NOT_AVAILABLE", "CL_INVALID_VALUE", "CL_INVALID_DEVICE_TYPE",
   "CL_INVALID_PLATFORM", "CL_INVALID_DEVICE", "CL_INVALID_CONTEXT",
   "CL_INVALID_QUEUE_PROPERTIES", "CL_INVALID_COMMAND_QUEUE", "CL_INVALID_HOST_PTR",
   "CL_INVALID_MEM_OBJECT", "CL_INVALID_IMAGE_FORMAT_DESCRIPTOR",
   "CL_INVALID_IMAGE_SIZE", "CL_INVALID_SAMPLER", "CL_INVALID_BINARY",
   "CL_INVALID_BUILD_OPTIONS", "CL_INVALID_PROGRAM",
   "CL_INVALID_PROGRAM_EXECUTABLE", "CL_INVALID_KERNEL_NAME",
   "CL_INVALID_KERNEL_DEFINITION", "CL_INVALID_KERNEL", "CL_INVALID_ARG_INDEX",
   "CL_INVALID_ARG_VALUE", "CL_INVALID_ARG_SIZE", "CL_INVALID_KERNEL_ARGS",
   "CL_INVALID_WORK_DIMENSION", "CL_INVALID_WORK_GROUP_SIZE",
   "CL_INVALID_WORK_ITEM_SIZE", "CL_INVALID_GLOBAL_OFFSET",
   "CL_INVALID_EVENT_WAIT_LIST", "CL_INVALID_EVENT", "CL_INVALID_OPERATION",
   "CL_INVALID_GL_OBJECT", "CL_INVALID_BUFFER_SIZE", "CL_INVALID_MIP_LEVEL",
   "CL_INVALID_GLOBAL_WORK_SIZE", "CL_INVALID_PROPERTY",
   "CL_INVALID_IMAGE_DESCRIPTOR", "CL_INVALID_COMPILER_OPTIONS",
   "CL_INVALID_LINKER_OPTIONS", "CL_INVALID_DEVICE_PARTITION_COUNT",
   "CL_INVALID_PIPE_SIZE", "CL_INVALID_DEVICE_QUEUE", "CL_INVALID_SPEC_ID",
   "CL_MAX_SIZE_RESTRICTION_EXCEEDED"]

def cl_err_n() -> U32: 63

def cl_err_names_n() -> U32: 74

def cl_err_step(n: Nat, +status: U32, codes: List<&2, U32>, names: List<&2, String>,
                +found: Bool, got: String) -> String:
  match n:
    case 0n: got
    case 1n+m:
      match codes:
        case Nil{}: got
        case c <> ct:
          match names:
            case Nil{}: got
            case nm <> nt:
              +h = U32.is_eq(status, c)
              cl_err_step(m, status, ct, nt, Bool.or(found, h),
                          Bool.pick(String, Bool.and(Bool.not(found), h), nm, got))

def CL_UNKNOWN() -> String: "Unknown error"

def cl_err_of(+status: U32) -> String:
  cl_err_step(U32.to_nat(cl_err_n()), status, cl_err_code(), cl_err_name(), False{}, CL_UNKNOWN())

type Call is Data:
  Call{op: U32, arg: String}

type Tr is Data:
  Tr{calls: List<&2, Call>, next: U32, bad_at: U32, refused: Bool}

# ONE `(name, slot, dtype, shape)` of `TinyELF.signature` (device.py:360). `isimg`

type Sig is Data:
  Sig{slot: U32, bits: U32, isz: U32, isimg: Bool, h: U32, w: U32}

type Arg is Data:
  Arg{i: U32, slot: U32, kind: U32, size: U32, off: U32}

# ops_cl.py:83 `BufferStorage` reduced to what the three allocators and the three
type Buf is Data:
  Buf{id: U32, size: U32}

type Made is Data:
  Made{buf: Buf, t: Tr}


def Sig.of(slot: U32, bits: U32, isz: U32, isimg: Bool, h: U32, +w: U32) -> Sig:
  Sig{slot, bits, isz, isimg, h, w}

def Sig.slot(+s: Sig) -> U32:
  match s:
    case Sig{slot, bits, isz, isimg, w, h}: slot

def Sig.isz(+s: Sig) -> U32:
  match s:
    case Sig{slot, bits, isz, isimg, w, h}: isz

def Sig.isimg(+s: Sig) -> Bool:
  match s:
    case Sig{slot, bits, isz, isimg, w, h}: isimg

def Sig.w(+s: Sig) -> U32:
  match s:
    case Sig{slot, bits, isz, isimg, h, w}: w

def Sig.h(+s: Sig) -> U32:
  match s:
    case Sig{slot, bits, isz, isimg, h, w}: h

def Arg.i(+a: Arg) -> U32:
  match a:
    case Arg{i, slot, kind, size, off}: i

def Arg.slot(+a: Arg) -> U32:
  match a:
    case Arg{i, slot, kind, size, off}: slot

def Arg.kind(+a: Arg) -> U32:
  match a:
    case Arg{i, slot, kind, size, off}: kind

def Arg.size(+a: Arg) -> U32:
  match a:
    case Arg{i, slot, kind, size, off}: size

def Arg.off(+a: Arg) -> U32:
  match a:
    case Arg{i, slot, kind, size, off}: off

def Buf.id(b: Buf) -> U32:
  match b:
    case Buf{id, size}: id

def Buf.size(b: Buf) -> U32:
  match b:
    case Buf{id, size}: size

def Made.buf(+m: Made) -> Buf:
  match m:
    case Made{buf, t}: buf

def Made.tr(+m: Made) -> Tr:
  match m:
    case Made{buf, t}: t


def Tr.of() -> Tr: Tr{Nil{}, 0, 0, False{}}

def Tr.calls(+t: Tr) -> List<&2, Call>:
  match t:
    case Tr{calls, next, bad_at, refused}: calls

def Tr.next(+t: Tr) -> U32:
  match t:
    case Tr{calls, next, bad_at, refused}: next

def Tr.refused(+t: Tr) -> Bool:
  match t:
    case Tr{calls, next, bad_at, refused}: refused

def Tr.reset(+t: Tr) -> Tr:
  match t:
    case Tr{calls, next, bad_at, refused}: Tr{Nil{}, 0, bad_at, refused}

def Tr.fail_at(+t: Tr, n: U32) -> Tr:
  match t:
    case Tr{calls, next, bad_at, refused}: Tr{calls, next, n, refused}

def Tr.here(+t: Tr) -> U32: Tr.next(t)

# how many calls are in the trace, i.e. the ORDINAL the next emit will be.
def Tr.n(+t: Tr) -> U32: U32.from_nat(List.length(&2, Call, Tr.calls(t)))

def Tr.hit(+bad_at: U32, hits: U32) -> Bool: U32.is_eq(U32.add(hits, 1), bad_at)

def Tr.emit.go(+refused: Bool, op: U32, arg: String, +calls: List<&2, Call>,
               +next: U32, +bad_at: U32) -> Tr:
  +hits = U32.from_nat(List.length(&2, Call, calls))
  Tr{Bool.pick(List<&2, Call>, refused, calls,
               List.append(&2, Call, calls, [Call{op, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), bad_at,
     Bool.or(refused, Tr.hit(bad_at, hits))}

def Tr.emit(op: U32, arg: String, +t: Tr) -> Tr:
  match t:
    case Tr{+calls, +next, +bad_at, +refused}:
      Tr.emit.go(refused, op, arg, calls, next, bad_at)

def Tr.checked(op: U32, arg: String, +t: Tr) -> Tr: Tr.emit(op, arg, t)

def Call.op(+c: Call) -> U32:
  match c:
    case Call{op, arg}: op

def Call.arg(+c: Call) -> String:
  match c:
    case Call{op, arg}: arg


def Tr.count.go(n: Nat, +op: U32, cs: List<&2, Call>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match cs:
        case Nil{}: got
        case Call{oo, aa} <> t: Tr.count.go(m, op, t, U32.add(got, Bool.to_u32(U32.is_eq(oo, op))))

def Tr.count(op: U32, +cs: List<&2, Call>) -> U32:
  Tr.count.go(List.length(&2, Call, cs), op, cs, 0)

def Tr.ops.go(cs: List<&2, Call>, +acc: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}: acc
    case Call{oo, aa} <> t: Tr.ops.go(t, List.append(&2, U32, acc, [oo]))

def Tr.ops(+cs: List<&2, Call>) -> List<&2, U32>: Tr.ops.go(cs, Nil{})

def Tr.args.put(+c: Call, +op: U32, +acc: List<&2, String>) -> List<&2, String>:
  Bool.pick(List<&2, String>, U32.is_eq(Call.op(c), op),
    List.append(&2, String, acc, [Call.arg(c)]), acc)

def Tr.args.go(n: Nat, +op: U32, cs: List<&2, Call>, +acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{oo, aa} <> t: Tr.args.go(m, op, t, Tr.args.put(Call{oo, aa}, op, acc))

def Tr.args(op: U32, +cs: List<&2, Call>) -> List<&2, String>:
  Tr.args.go(List.length(&2, Call, cs), op, cs, Nil{})

def Tr.has.hit(same: Bool, at: Nat) -> Nat:
  match same:
    case True{}: Nat.add(at, 1n)
    case False{}: at

def Tr.has.step(+m: Maybe<&2, Call>, +c: Call, at: Nat) -> Nat:
  match m:
    case None{}: at
    case Some{+want}:
      Tr.has.hit(U32.is_eq(Call.op(c), Call.op(want)) && String.eq(Call.arg(c), Call.arg(want)), at)

def Tr.has.go(n: Nat, +patlen: Nat, cs: List<&2, Call>, +pat: List<&2, Call>, +at: Nat) -> Bool:
  match n:
    case 0n: Nat.is_eq(at, patlen)
    case 1n+m:
      match cs:
        case Nil{}: Nat.is_eq(at, patlen)
        case Call{oo, aa} <> t:
          Tr.has.go(m, patlen, t, pat, Tr.has.step(List.get(&2, Call, pat, at), Call{oo, aa}, at))

def Tr.has(+cs: List<&2, Call>, +pat: List<&2, Call>) -> Bool:
  Tr.has.go(List.length(&2, Call, cs), List.length(&2, Call, pat), cs, pat, 0n)

def vend.line(+c: Call) -> String:
  String.concat([vend.name(Call.op(c)), "(", Call.arg(c), ")"])

def vend.trace.put(c: Call, +acc: List<&2, String>) -> List<&2, String>:
  List.append(&2, String, acc, [vend.line(c)])

def vend.trace.go(cs: List<&2, Call>, +acc: List<&2, String>) -> List<&2, String>:
  match cs:
    case Nil{}: acc
    case c <> t: vend.trace.go(t, vend.trace.put(c, acc))

def vend.trace(cs: List<&2, Call>) -> String:
  String.join(vend.trace.go(cs, Nil{}), " ")

def CL_DEVICE_TYPE_GPU() -> U32: 4
def CL_DEVICE_TYPE_DEFAULT() -> U32: 1
def CL_MEM_OBJECT_IMAGE2D() -> U32: 4337
def CL_HALF_FLOAT() -> U32: 4317
def CL_FLOAT() -> U32: 4318
def CL_QUEUE_PROFILING_ENABLE() -> U32: 2
def CL_PROGRAM_BINARY_SIZES() -> U32: 4453
def CL_PROGRAM_BINARIES() -> U32: 4454
def CL_PROFILING_COMMAND_START() -> U32: 4738
def CL_PROFILING_COMMAND_END() -> U32: 4739
def CL_DEVICE_NAME() -> U32: 4139
def CL_DRIVER_VERSION() -> U32: 4141
def CL_DEVICE_EXTENSIONS() -> U32: 4144
def CL_DEVICE_IMAGE_PITCH_ALIGNMENT() -> U32: 4170

def cl_types() -> List<&2, U32>: [CL_DEVICE_TYPE_GPU(), CL_DEVICE_TYPE_DEFAULT()]

def NO_IDX() -> U32: 4294967295

type Prb is Data:
  Prb{idx: U32, n: U32, nd: List<&2, U32>, t: Tr}

def Prb.seed(nd: List<&2, U32>) -> Prb: Prb{NO_IDX(), 0, nd, Tr.of()}

def Prb.idx(+p: Prb) -> U32:
  match p:
    case Prb{idx, n, nd, t}: idx

def Prb.n(+p: Prb) -> U32:
  match p:
    case Prb{idx, n, nd, t}: n

def Prb.nd(+p: Prb) -> List<&2, U32>:
  match p:
    case Prb{idx, n, nd, t}: nd

def Prb.t(+p: Prb) -> Tr:
  match p:
    case Prb{idx, n, nd, t}: t

def Prb.hit(+p: Prb) -> Bool: Bool.not(U32.is_eq(Prb.idx(p), NO_IDX()))

def cl.probe.claim(ndev: U32, +i: U32) -> U32:
  Bool.pick(U32, Bool.not(U32.is_zero(ndev)), i, NO_IDX())

def cl.probe.at(+i: U32, +ndev: U32, +p: Prb) -> Prb:
  Prb{Bool.pick(U32, Prb.hit(p), Prb.idx(p), cl.probe.claim(ndev, i)),
      Bool.pick(U32, Prb.hit(p), Prb.n(p), ndev), Prb.nd(p),
      Tr.emit(OP_GET_DEVICES(), U32.show(ndev), Prb.t(p))}

def cl.probe.go(xs: List<&2, U32>, +nd: List<&2, U32>, +i: U32, +p: Prb) -> Prb:
  match xs:
    case Nil{}: p
    case _ <> t:
      match nd:
        case Nil{}: p
        case v <> vd: cl.probe.go(t, vd, U32.add(i, 1), cl.probe.at(i, v, p))

# cl:95 -- `check(cl.clGetPlatformIDs(0, None, num_platforms := c_uint32()))`.
def cl.platforms(n: U32, +t: Tr) -> Tr: Tr.emit(OP_PLATFORMS(), U32.show(n), t)

def cl.platform_ids(n: U32, +t: Tr) -> Tr: Tr.emit(OP_PLATFORMS(), U32.show(n), t)

def cl.device_ids(+p: Prb, +t: Tr) -> Tr: Tr.emit(OP_GET_DEVICES(), U32.show(Prb.n(p)), t)

def cl.probe_init(+p: Prb, +t: Tr) -> Prb:
  +t2 = cl.platform_ids(2, cl.platforms(2, t))
  +p2 = cl.probe.go(cl_types(), Prb.nd(p), 0, Prb{NO_IDX(), 0, Prb.nd(p), t2})
  Prb{Prb.idx(p2), Prb.n(p2), Prb.nd(p), cl.device_ids(p2, Prb.t(p2))}


def cl.IMG_EXT() -> String: "cl_khr_image2d_from_buffer"
def cl.ipa_prefix() -> String: ",IMAGE_PITCH_ALIGNMENT="

def cl.ext_join(+exts: List<&2, String>) -> String: String.join(exts, ",")

def cl.arch_suffix(has_ipa: Bool, ipa: U32) -> String:
  match has_ipa:
    case True{}: String.concat([cl.ipa_prefix(), U32.show(ipa)])
    case False{}: ""

def cl.arch_of(+exts: List<&2, String>, has_ipa: Bool, ipa: U32) -> String:
  String.concat([cl.ext_join(exts), cl.arch_suffix(has_ipa, ipa)])

def cl.has_img_ext(+exts: List<&2, String>) -> Bool: List.contains(~String, ~String.eq, exts, cl.IMG_EXT())

def cl.info_name(+t: Tr) -> Tr: Tr.emit(OP_GET_DEVICE_INFO(), U32.show(CL_DEVICE_NAME()), t)

# cl:107 the same shape for CL_DRIVER_VERSION.
def cl.info_drv(+t: Tr) -> Tr: Tr.emit(OP_GET_DEVICE_INFO(), U32.show(CL_DRIVER_VERSION()), t)

def cl.context(+t: Tr) -> Tr: Tr.checked(OP_CTX_CREATE(), "0", t)

def cl.queue(+t: Tr) -> Tr: Tr.checked(OP_QUEUE_CREATE(), U32.show(CL_QUEUE_PROFILING_ENABLE()), t)

def cl.exts_len(+t: Tr) -> Tr: Tr.emit(OP_GET_DEVICE_INFO(), U32.show(CL_DEVICE_EXTENSIONS()), t)

def cl.exts_get(len: U32, +t: Tr) -> Tr: Tr.emit(OP_GET_DEVICE_INFO(), U32.show(CL_DEVICE_EXTENSIONS()), t)

def cl.ipa_get(+t: Tr) -> Tr: Tr.emit(OP_GET_DEVICE_INFO(), U32.show(CL_DEVICE_IMAGE_PITCH_ALIGNMENT()), t)

def cl.ipa_get.at(has_ipa: Bool, +t: Tr) -> Tr:
  match has_ipa:
    case True{}: cl.ipa_get(t)
    case False{}: t

def CL_COLON() -> Char: Char.from_u32(58)

def cl_digits.at(+hit: Bool, c: Char, +acc: U32) -> U32:
  match hit:
    case True{}: U32.add(U32.mul(acc, 10), U32.sub(Char.to_u32(c), 48))
    case False{}: acc

def cl_digits(+cs: List<&2, Char>, +hit: Bool, acc: U32) -> U32:
  match cs:
    case Nil{}: acc
    case c <> t:
      +h2 = Bool.or(hit, Char.is_eq(c, CL_COLON()))
      cl_digits(t, h2, cl_digits.at(hit, c, acc))

def cl_dev_index(+device: String) -> U32: cl_digits(String.to_list(device), False{}, 0)

# `":" in device` -- one def, because `cl_dev_index` cannot be a scrutinee.
def cl_colon_at(+cs: List<&2, Char>, +hit: Bool) -> Bool:
  match cs:
    case Nil{}: hit
    case c <> t: cl_colon_at(t, Bool.or(hit, Char.is_eq(c, CL_COLON())))

def cl.pending_init() -> U32: 0

# `f"compile_cl_{compile_key}"` (tinygrad/runtime/ops_cl.py:24). The PREFIX and the two
def cl.key_prefix() -> String: "compile_cl_"
def cl.key_sep() -> String: "|"

def cl.key(+name: String, +drv: String) -> String:
  String.concat([cl.key_prefix(), name, cl.key_sep(), drv])

# the OpenCL DEVICE, ops_cl.py:104-124, and only the fields ops_cl.py writes.
type Dev is Data:
  Dev{didx: U32, ctx: U32, q0: U32, qflags: U32, name: String, drv: String,
      exts: List<&2, String>, ipa: U32, has_ipa: Bool, ckey: String,
      arch: String, pending: U32, t: Tr}

def Dev.didx(d: Dev) -> U32:
  match d:
    case Dev{didx, ctx, q0, qflags, name, drv, exts, ipa, has_ipa, ckey, arch, pending, t}: didx

def Dev.ctx(d: Dev) -> U32:
  match d:
    case Dev{didx, ctx, q0, qflags, name, drv, exts, ipa, has_ipa, ckey, arch, pending, t}: ctx

def Dev.q0(d: Dev) -> U32:
  match d:
    case Dev{didx, ctx, q0, qflags, name, drv, exts, ipa, has_ipa, ckey, arch, pending, t}: q0

def Dev.qflags(d: Dev) -> U32:
  match d:
    case Dev{didx, ctx, q0, qflags, name, drv, exts, ipa, has_ipa, ckey, arch, pending, t}: qflags

def Dev.ckey(d: Dev) -> String:
  match d:
    case Dev{didx, ctx, q0, qflags, name, drv, exts, ipa, has_ipa, ckey, arch, pending, t}: ckey

def Dev.arch(d: Dev) -> String:
  match d:
    case Dev{didx, ctx, q0, qflags, name, drv, exts, ipa, has_ipa, ckey, arch, pending, t}: arch

def Dev.pending(d: Dev) -> U32:
  match d:
    case Dev{didx, ctx, q0, qflags, name, drv, exts, ipa, has_ipa, ckey, arch, pending, t}: pending

def Dev.t(d: Dev) -> Tr:
  match d:
    case Dev{didx, ctx, q0, qflags, name, drv, exts, ipa, has_ipa, ckey, arch, pending, t}: t

def cl.init(+p: Prb, +device: String, +name: String, +drv: String,
            +exts: List<&2, String>, +ipa: U32, t: Tr) -> Dev:
  +p2 = cl.probe_init(p, t)
  +has = cl.has_img_ext(exts)
  +t2 = cl.info_drv(cl.info_name(Prb.t(p2)))
  +t3 = cl.context(t2)
  +t4 = cl.queue(t3)
  +t5 = cl.exts_len(t4)
  +t6 = cl.exts_get(0, t5)
  Dev{cl_dev_index(device), Tr.here(t2), Tr.here(t3), CL_QUEUE_PROFILING_ENABLE(),
      name, drv, exts, ipa, has, cl.key(name, drv),
      cl.arch_of(exts, has, ipa), cl.pending_init(), cl.ipa_get.at(has, t6)}

def comp.from_src(+t: Tr) -> Tr: Tr.checked(OP_PRG_FROM_SRC(), "0", t)

def comp.build(+t: Tr) -> Tr: Tr.emit(OP_BUILD(), "1", t)

def comp.build_log(size: U32, +t: Tr) -> Tr: Tr.emit(OP_BUILD_LOG(), U32.show(size), t)

def comp.prg_info(param: U32, +t: Tr) -> Tr: Tr.emit(OP_PRG_INFO(), U32.show(param), t)

# cl:36 `check(cl.clReleaseProgram(program))` -- the only release in the compiler.
def comp.release(+t: Tr) -> Tr: Tr.emit(OP_RELEASE_PRG(), "0", t)

def CL_COMPILE_ERR() -> String: "OpenCL Compile Error\n\n"

type Prog is Data:
  Prog{vendor: U32, unit: U32, ctx: U32, prg: U32, kernel: U32, entry: String,
       sig: List<&2, Sig>, args: List<&2, Arg>, gsx: U32, gsy: U32, gsz: U32,
       lsx: U32, lsy: U32, lsz: U32, want: Bool, t: Tr}

def Prog.of(v: U32, entry: String, +sig: List<&2, Sig>) -> Prog:
  Prog{v, 0, 0, 0, 0, entry, sig, Nil{}, 1, 1, 1, 1, 1, 1, False{}, Tr.of()}

def Prog.unit(+p: Prog) -> U32:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: unit

def Prog.ctx(+p: Prog) -> U32:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: ctx

def Prog.prg(+p: Prog) -> U32:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: prg

def Prog.kernel(+p: Prog) -> U32:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: kernel

def Prog.entry(+p: Prog) -> String:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: entry

def Prog.sig(+p: Prog) -> List<&2, Sig>:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: sig

def Prog.args(+p: Prog) -> List<&2, Arg>:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: args

def Prog.gsx(+p: Prog) -> U32:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: gsx

def Prog.gsy(+p: Prog) -> U32:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: gsy

def Prog.gsz(+p: Prog) -> U32:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: gsz

def Prog.lsx(+p: Prog) -> U32:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: lsx

def Prog.lsy(+p: Prog) -> U32:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: lsy

def Prog.lsz(+p: Prog) -> U32:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: lsz

def Prog.want(+p: Prog) -> Bool:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: want

def Prog.t(+p: Prog) -> Tr:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: t

def prog.with(+p: Prog, sig: List<&2, Sig>, args: List<&2, Arg>, gsx: U32, gsy: U32,
              gsz: U32, lsx: U32, lsy: U32, lsz: U32, want: Bool, t: Tr) -> Prog:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, s0, a0, x0, y0, z0, l0, m0, n0, w0, t0}:
      Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}

def prog.with_t(+p: Prog, +t: Tr) -> Prog:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t0}:
      Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}

def prog.from_bin(libn: U32, +t: Tr) -> Tr: Tr.checked(OP_PRG_FROM_BIN(), U32.show(libn), t)

def prog.binary_check(+t: Tr) -> Tr: Tr.emit(OP_PRG_FROM_BIN(), "0", t)

def prog.build(+t: Tr) -> Tr: Tr.emit(OP_BUILD(), "1", t)

def prog.kernel(name: String, +t: Tr) -> Tr: Tr.checked(OP_KERNEL(), name, t)

# :40-47, in order: from-bin, the binary-status check, build, kernel.
def PROG_INIT_N() -> U32: 4

def prog.del.prg(have_p: Bool, +t: Tr) -> Tr:
  match have_p:
    case True{}: Tr.emit(OP_RELEASE_PRG(), "0", t)
    case False{}: t

def prog.del.go(have_k: Bool, have_p: Bool, +t: Tr) -> Tr:
  match have_k:
    case True{}: prog.del.prg(have_p, Tr.emit(OP_RELEASE_KERNEL(), "0", t))
    case False{}: prog.del.prg(have_p, t)

def KIND_MEM() -> U32: 0
def KIND_IMAGE() -> U32: 1
def KIND_SCALAR() -> U32: 2

def PTR_SZ() -> U32: 8

# `ctypes.sizeof(c_int{bits})` is bits/8, which is `dt.itemsize`.
def arg.size(kind: U32, isz: U32) -> U32:
  match kind:
    case 0: PTR_SZ()
    case 1: PTR_SZ()
    case _: isz

def arg.is_buf(slot: U32, +nbufs: U32) -> Bool: U32.is_lt(slot, nbufs)

def arg.kind.at(isimg: Bool, +s: Sig, +nbufs: U32) -> U32:
  match isimg:
    case True{}: KIND_IMAGE()
    case False{}: Bool.pick(U32, arg.is_buf(Sig.slot(s), nbufs), KIND_MEM(), KIND_SCALAR())

# a `match` may not scrutinise a CALL, so `Sig.isimg(s)` crosses as a parameter.
def arg.kind(+s: Sig, +nbufs: U32) -> U32: arg.kind.at(Sig.isimg(s), s, nbufs)

def arg.of(+i: U32, +s: Sig, +nbufs: U32) -> Arg:
  +k = arg.kind(s, nbufs)
  Arg{i, Sig.slot(s), k, arg.size(k, Sig.isz(s)), 0}

def img.fmt_of(isz: U32) -> U32:
  match isz:
    case 2: CL_HALF_FLOAT()
    case 4: CL_FLOAT()
    case _: 0

def img.create(fmt: U32, +t: Tr) -> Tr: Tr.checked(OP_IMAGE(), U32.show(fmt), t)

def prog.image.at(isimg: Bool, fmt: U32, +p: Prog) -> Prog:
  match isimg:
    case True{}: prog.with_t(p, img.create(fmt, Prog.t(p)))
    case False{}: p

def prog.arg_at(+i: U32, +s: Sig, +nbufs: U32, +p: Prog) -> Prog:
  +p2 = prog.image.at(Sig.isimg(s), img.fmt_of(Sig.isz(s)), p)
  prog.with(p2, Prog.sig(p2), List.append(&2, Arg, Prog.args(p2), [arg.of(i, s, nbufs)]),
            Prog.gsx(p2), Prog.gsy(p2), Prog.gsz(p2), Prog.lsx(p2), Prog.lsy(p2),
            Prog.lsz(p2), Prog.want(p2), Tr.emit(OP_SET_ARG(), U32.show(i), Prog.t(p2)))

def prog.args.go(xs: List<&2, Sig>, +i: U32, +nbufs: U32, +p: Prog) -> Prog:
  match xs:
    case Nil{}: p
    case s <> t: prog.args.go(t, U32.add(i, 1), nbufs, prog.arg_at(i, s, nbufs, p))

def cl.PITCH_ALIGN() -> U32: 256
def IMAGE_CHANNELS() -> U32: 4

def cl.pitch.at(osx: Bool, +w: U32, isz: U32) -> U32:
  U32.mul(U32.mul(Bool.pick(U32, osx, H.round_up_u32(w, cl.PITCH_ALIGN()), w),
                  IMAGE_CHANNELS()), isz)

def cl.geom(g: U32, l: U32) -> U32: U32.mul(g, l)

def prog.geometry(+p: Prog, +sigs: List<&2, Sig>, gx: U32, gy: U32, gz: U32,
                  +lx: U32, +ly: U32, +lz: U32, +want: Bool) -> Prog:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, s0, a0, x0, y0, z0, l0, m0, n0, w0, t0}:
      Prog{vendor, unit, ctx, prg, kernel, entry, sigs, a0,
           cl.geom(gx, lx), cl.geom(gy, ly), cl.geom(gz, lz), lx, ly, lz, want, t0}

def cl.launch(dims: U32, +t: Tr) -> Tr: Tr.emit(OP_LAUNCH(), U32.show(dims), t)

# cl:72 `check(clWaitForEvents(1, event))` -- ONE event, so the arg is 1.
def cl.wait_events(n: U32, +t: Tr) -> Tr: Tr.emit(OP_WAIT_EVENT(), U32.show(n), t)

def cl.profiling(param: U32, +t: Tr) -> Tr: Tr.emit(OP_TIME_END(), U32.show(param), t)

def prog.time.at(+want: Bool, +p: Prog) -> Prog:
  match want:
    case False{}: p
    case True{}:
      +t1 = cl.wait_events(1, Prog.t(p))
      +t2 = cl.profiling(CL_PROFILING_COMMAND_START(), t1)
      prog.with_t(p, cl.profiling(CL_PROFILING_COMMAND_END(), t2))

def prog.launch(+want: Bool, +p: Prog) -> Prog:
  prog.time.at(want, prog.with_t(p, cl.launch(3, Prog.t(p))))

def alloc.of(+size: U32, +t: Tr) -> Made:
  Made{Buf{Tr.here(t), size}, Tr.checked(OP_ALLOC(), U32.show(size), t)}

def alloc.free(+m: Made) -> Tr: Tr.emit(OP_FREE(), U32.show(Buf.id(Made.buf(m))), Made.tr(m))

def copy.copyin(nbytes: U32, +t: Tr) -> Tr: Tr.emit(OP_COPY_IN(), U32.show(nbytes), t)

def cl.sync(+t: Tr) -> Tr: Tr.emit(OP_FINISH(), "0", t)

def copy.copyout(nbytes: U32, +t: Tr) -> Tr: cl.sync(Tr.emit(OP_COPY_OUT(), U32.show(nbytes), t))

# helpers.py:38 -- `is_image_shape(shape)` is `shape is not None and len(shape) ==
def timing.ratio(osx: Bool) -> F32: Bool.pick(F32, osx, 41.666666666666664, 1.0)

def arg.str(+a: Arg) -> String:
  String.concat([U32.show(Arg.i(a)), ":", U32.show(Arg.slot(a)), ":",
                 U32.show(Arg.kind(a)), ":", U32.show(Arg.size(a)), ":",
                 U32.show(Arg.off(a))])

def arg.strs.put(+a: Arg, +acc: List<&2, String>) -> List<&2, String>:
  List.append(&2, String, acc, [arg.str(a)])

def arg.strs.go(xs: List<&2, Arg>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case a <> t: arg.strs.go(t, arg.strs.put(a, acc))

def DEV17() -> String: "OPENCL:17"

def DEV2() -> String: "OPENCL:2"
def brow(nm: String, b: Bool) -> IO(Unit): IO.print(String.concat([nm, "=", Bool.show(b)]))
def DEV0() -> String: ""
def DRV() -> String: "4.0"
def EXTS_B() -> List<&2, String>: ["cl_khr_image2d_from_buffer", "cl_khr_fp16"]
def NAME() -> String: "Apple M2"
def fx_img() -> Dev: cl.init(Prb.seed([2, 1]), DEV0(), NAME(), DRV(), EXTS_B(), 128, Tr.of())
def ush(xs: List<&2, U32>, +sep: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ush(t, sep, U32.show(x) <> acc)

def lrow(nm: String, xs: List<&2, U32>) -> IO(Unit):
  IO.print(String.concat([nm, "=", String.join(ush(xs, ",", Nil{}), ",")]))

def srow(nm: String, v: String) -> IO(Unit): IO.print(String.concat([nm, "=", v]))

def ssh(xs: List<&2, String>, +sep: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ssh(t, sep, x <> acc)

def srowlist(nm: String, xs: List<&2, String>) -> IO(Unit):
  IO.print(String.concat([nm, "=", String.join(ssh(xs, ",", Nil{}), ",")]))
def urow(nm: String, v: U32) -> IO(Unit): IO.print(String.concat([nm, "=", U32.show(v)]))
