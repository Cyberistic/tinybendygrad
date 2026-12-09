# (device.py:372) is the one entry point all three share. So the three files are
import Base
import ../helpers.bend as H

def OP_LAUNCH() -> U32: 30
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

def vend.name(+op: U32) -> String: one_s(List.get(&2, String, vend.cl(), U32.to_nat(op)))

def vend.count.at(xs: List<&2, String>) -> U32:
  match xs:
    case Nil{}: 0
    case h <> t: U32.add(Bool.to_u32(Bool.not(String.eq(h, ""))), vend.count.at(t))

def vend.count() -> U32: vend.count.at(vend.cl())





def digits() -> List<&2, String>:
  ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]

def dgt(d: U32) -> String: one_s(List.get(&2, String, digits(), U32.to_nat(d)))

def dec_len.at(+ps: List<&2, U32>, +v: U32, +acc: U32) -> U32:
  match ps:
    case Nil{}: acc
    case p <> t: Bool.pick(U32, U32.is_lt(v, p), acc, dec_len.at(t, v, U32.add(acc, 1)))

def dec_len(v: U32) -> U32: dec_len.at([10, 100, 1000, 10000, 100000, 1000000, 10000000, 100000000, 1000000000], v, 1)

def u32_dec.step(n: Nat, +v: U32, acc: String) -> String:
  match n:
    case 0n: acc
    case 1n+m: u32_dec.step(m, U32.div(v, 10), String.concat([dgt(U32.mod(v, 10)), acc]))

def u32_dec(+v: U32) -> String: u32_dec.step(U32.to_nat(dec_len(v)), v, "")


# `0x80000000` is the sign bit. `U32.shrn` is LOGICAL, so this is the whole test.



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




def Sig.w(+s: Sig) -> U32:
  match s:
    case Sig{slot, bits, isz, isimg, h, w}: w

def Sig.h(+s: Sig) -> U32:
  match s:
    case Sig{slot, bits, isz, isimg, h, w}: h

def Arg.kind(+a: Arg) -> U32:
  match a:
    case Arg{i, slot, kind, size, off}: kind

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

def Tr.emit.go(+refused: Bool, op: U32, arg: String, +calls: List<&2, Call>,
               +next: U32, +bad_at: U32) -> Tr:
  +hits = U32.from_nat(List.length(&2, Call, calls))
  Tr{Bool.pick(List<&2, Call>, refused, calls,
               List.append(&2, Call, calls, [Call{op, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), bad_at,
     Bool.or(refused, U32.is_eq(U32.add((hits), 1), (bad_at)))}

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


type Prb is Data:
  Prb{idx: U32, n: U32, nd: List<&2, U32>, t: Tr}








# cl:95 -- `check(cl.clGetPlatformIDs(0, None, num_platforms := c_uint32()))`.




# cl:107 the same shape for CL_DRIVER_VERSION.




# `":" in device` -- one def, because `cl_dev_index` cannot be a scrutinee.

# `f"compile_cl_{compile_key}"` (tinygrad/runtime/ops_cl.py:24). The PREFIX and the two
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


def Dev.pending(d: Dev) -> U32:
  match d:
    case Dev{didx, ctx, q0, qflags, name, drv, exts, ipa, has_ipa, ckey, arch, pending, t}: pending

def Dev.t(d: Dev) -> Tr:
  match d:
    case Dev{didx, ctx, q0, qflags, name, drv, exts, ipa, has_ipa, ckey, arch, pending, t}: t


def comp.from_src(+t: Tr) -> Tr: Tr.checked(10, "0", t)

def comp.build(+t: Tr) -> Tr: Tr.emit(12, "1", t)

def comp.build_log(size: U32, +t: Tr) -> Tr: Tr.emit(13, U32.show(size), t)

def comp.prg_info(param: U32, +t: Tr) -> Tr: Tr.emit(14, U32.show(param), t)

# cl:36 `check(cl.clReleaseProgram(program))` -- the only release in the compiler.
def comp.release(+t: Tr) -> Tr: Tr.emit(17, "0", t)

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










def Prog.t(+p: Prog) -> Tr:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: t


def prog.with_t(+p: Prog, +t: Tr) -> Prog:
  match p:
    case Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t0}:
      Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}

def prog.from_bin(libn: U32, +t: Tr) -> Tr: Tr.checked(11, U32.show(libn), t)

def prog.binary_check(+t: Tr) -> Tr: Tr.emit(11, "0", t)

def prog.build(+t: Tr) -> Tr: Tr.emit(12, "1", t)

def prog.kernel(name: String, +t: Tr) -> Tr: Tr.checked(15, name, t)

# :40-47, in order: from-bin, the binary-status check, build, kernel.
def prog.del.prg(have_p: Bool, +t: Tr) -> Tr:
  match have_p:
    case True{}: Tr.emit(17, "0", t)
    case False{}: t

def prog.del.go(have_k: Bool, have_p: Bool, +t: Tr) -> Tr:
  match have_k:
    case True{}: prog.del.prg(have_p, Tr.emit(16, "0", t))
    case False{}: prog.del.prg(have_p, t)

# `ctypes.sizeof(c_int{bits})` is bits/8, which is `dt.itemsize`.


# a `match` may not scrutinise a CALL, so `Sig.isimg(s)` crosses as a parameter.






def cl.pitch.at(osx: Bool, +w: U32, isz: U32) -> U32:
  U32.mul(U32.mul(Bool.pick(U32, osx, H.round_up_u32(w, 256), w),
                  4), isz)



# cl:72 `check(clWaitForEvents(1, event))` -- ONE event, so the arg is 1.
def cl.profiling(param: U32, +t: Tr) -> Tr: Tr.emit(33, U32.show(param), t)

def prog.time.at(+want: Bool, +p: Prog) -> Prog:
  match want:
    case False{}: p
    case True{}:
      +t1 = Tr.emit(31, U32.show((1)), (Prog.t(p)))
      +t2 = cl.profiling(4738, t1)
      prog.with_t(p, cl.profiling(4739, t2))

def prog.launch(+want: Bool, +p: Prog) -> Prog:
  prog.time.at(want, prog.with_t(p, Tr.emit(OP_LAUNCH(), U32.show((3)), (Prog.t(p)))))


def alloc.free(+m: Made) -> Tr: Tr.emit(21, U32.show(Buf.id(Made.buf(m))), Made.tr(m))


def cl.sync(+t: Tr) -> Tr: Tr.emit(27, "0", t)

def copy.copyout(nbytes: U32, +t: Tr) -> Tr: cl.sync(Tr.emit(26, U32.show(nbytes), t))

# helpers.py:38 -- `is_image_shape(shape)` is `shape is not None and len(shape) ==
def timing.ratio(osx: Bool) -> F32: Bool.pick(F32, osx, 41.666666666666664, 1.0)



def ush(xs: List<&2, U32>, +sep: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ush(t, sep, U32.show(x) <> acc)

def lrow(nm: String, xs: List<&2, U32>) -> IO(Unit):
  IO.print(String.concat([nm, "=", String.join(ush(xs, ",", Nil{}), ",")]))

def srow(nm: String, v: String) -> IO(Unit): IO.print(String.concat([nm, "=", v]))


def urow(nm: String, v: U32) -> IO(Unit): IO.print(String.concat([nm, "=", U32.show(v)]))

