
#    TODO(p3) runtime/ops_dsp.py:119  symbol=compile -- the clang spawn and the .so read-back.
import Base
import ../helpers.bend as H
import ../device.bend as D
import ../LAWS/spec.bend as S
import ./support/trace.bend as T

def SC_METHOD() -> Nat: 24n
def SC_INS() -> Nat: 16n
def SC_OUTS() -> Nat: 8n
def SC_BYTE_MASK() -> U32: 255

def CALL_ION_ALLOC() -> U32: 0
def CALL_ION_SHARE() -> U32: 1
def CALL_MMAP() -> U32: 2
def CALL_MEMMOVE() -> U32: 3
def CALL_OS_CLOSE() -> U32: 4
def CALL_ION_FREE() -> U32: 5
def CALL_ADSP_OPEN() -> U32: 6
def CALL_RPC_GETINFO() -> U32: 7
def CALL_RPC_CONTROL() -> U32: 8
def CALL_RPC_INIT() -> U32: 9
def CALL_RPC_INVOKE() -> U32: 10
def CALL_RPC_INVOKE_ATTRS() -> U32: 11
def CALL_OPEN_LIB() -> U32: 12
def CALL_EXEC_LIB() -> U32: 13
def CALL_CLOSE_LIB() -> U32: 14
def CALL_OPEN_ION() -> U32: 15

# the method numbers of rpc_sc, as they are PASSED (:70,:146,:152,:169,:176)
def M_OPEN() -> U32: 0
def M_CLOSE() -> U32: 1
def M_INVOKE() -> U32: 2
def M_INIT() -> U32: 3

def H_INIT() -> U32: 3
def H_DSP_STOP() -> U32: 4
def ARGPTR_SIZE() -> U32: 3
def CONTROL_REQ() -> U32: 3
def INIT_FLAGS() -> U32: 1

def ION_ALIGN() -> U32: 512
def ION_SYSTEM_HEAP_ID() -> Nat: 25n
def ION_FLAG_CACHED() -> U32: 1

def SHELL_ALIGN() -> U32: 4096

def MAX_BUFS() -> U32: 16

# :100 the compiler flags, one string; :100/:111 what wraps it
def COMPILER_ARGS() -> String:
  "--target=hexagon -mcpu=hexagonv65 -fuse-ld=lld -nostdlib -mhvx=v65 -mhvx-length=128b"
def ARG_SHARED() -> String: "-shared"
def ARG_STATIC() -> String: "-static"
def CACHEKEY() -> String: "compile_dsp"

def COMPILE_TAIL() -> String:
  "-O2 -Wall -Werror -fno-stack-protector -x c -fPIC -ffreestanding -nostdlib - -o <TMP>"

def OPEN_LIB_FP() -> String: "file:///tinylib?entry&_modver=1.0&_dom=cdsp"
def OPEN_LIB_NUL_LEN() -> U32: 1
def OPEN_LIB_SENTINEL() -> U32: 255


type DspBuf is Data:
  DspBuf{id: U32, va: U32, size: U32, offset: U32, share_fd: U32,
         share_handle: U32, has_share: Bool}

type Made is Data:
  Made{buf: DspBuf, t: Tr}

type Tr is Data:
  Tr{calls: List<&2, T.Call>, next: U32, refused: Bool}

type Pra is Data:
  Pra{is_dma: Bool, pv: U32, len: U32, fd: U32}

type Slot is Data:
  Slot{lo: U32, hi: U32, nbytes: U32}

def dt_cname.si(bits: U32) -> String:
  match bits:
    case 8: "signed char"
    case 16: "short"
    case 32: "int"
    case 64: "long long"
    case _: "KeyError"

def dt_cname.su(bits: U32) -> String:
  match bits:
    case 8: "unsigned char"
    case 16: "unsigned short"
    case 32: "unsigned int"
    case 64: "unsigned long long"
    case _: "KeyError"

def dt_cname.sf(bits: U32, pri: U32) -> String:
  match bits:
    case 16: Bool.pick(String, U32.is_eq(pri, 12), "__fp16", "__bf16")
    case 32: "float"
    case 64: "double"
    case _: "KeyError"

def dt_cname_dt(d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CVoid{}  : "void"
        case S.CBool{}  : "_Bool"
        case S.CSint{}  : dt_cname.si(bits)
        case S.CUint{}  : dt_cname.su(bits)
        case S.CFloat{} : dt_cname.sf(bits, pri)
        case _: "KeyError"

type Param is Data:
  Param{is_alu: Bool, dt: S.Dt, numel: U32}

def Param.is_alu(p: Param) -> Bool:
  match p:
    case Param{is_alu, dt, numel}: is_alu

# The C SPELLING, `self.type_map.get(dt, dt.name)` (:15,:32). Read off the DTYPE.
def Param.cn(p: Param) -> String:
  match p:
    case Param{is_alu, dt, numel}: dt_cname_dt(dt)

def Param.dt(p: Param) -> S.Dt:
  match p:
    case Param{is_alu, dt, numel}: dt

def Param.numel(p: Param) -> U32:
  match p:
    case Param{is_alu, dt, numel}: numel

def fx.g(dt: S.Dt, numel: U32) -> Param: Param{False{}, dt, numel}
def fx.a(dt: S.Dt, numel: U32) -> Param: Param{True{}, dt, numel}

def fx.bufs3() -> List<&2, U32>: [1, 2, 3]
def Tr.calls(+t: Tr) -> List<&2, T.Call>:
  match t:
    case Tr{calls, next, refused}: calls

def Tr.next(+t: Tr) -> U32:
  match t:
    case Tr{calls, next, refused}: next

def Tr.reset(+t: Tr) -> Tr: Tr{Nil{}, Tr.next(t), False{}}

# :63 / :221 / :239 -- the refusal is decided before the call, so NOTHING is added.
def Tr.refuse_now(+t: Tr) -> Tr:
  match t:
    case Tr{+calls, next, +refused}: Tr{calls, next, True{}}

def Tr.here(+t: Tr) -> U32: Tr.next(t)

def Tr.emit.go(+refused: Bool, +calls: List<&2, T.Call>, +next: U32, k: U32,
               arg: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{k, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), refused}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{+calls, next, +refused}: Tr.emit.go(refused, calls, next, k, arg)




def u32_list_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, a)),
                     U32.from_nat(List.length(&2, U32, b))), H.u32_list_eq(a, b))

def dt_nm(d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}: nm

def rpc_sc(method: U32, ins: U32, outs: U32, fds: U32) -> U32:
  U32.or(U32.or(U32.or(U32.shln(method, SC_METHOD()), U32.shln(ins, SC_INS())),
                U32.shln(outs, SC_OUTS())), fds)

def sc_method(sc: U32) -> U32: U32.shrn(sc, SC_METHOD())
def dt_fmt_none() -> String: ""

def dt_fmt.si(bits: U32) -> String:
  match bits:
    case 8: "b"
    case 16: "h"
    case 32: "i"
    case 64: "q"
    case _: dt_fmt_none()

def dt_fmt.su(bits: U32) -> String:
  match bits:
    case 8: "B"
    case 16: "H"
    case 32: "I"
    case 64: "Q"
    case _: dt_fmt_none()

def dt_fmt.sf(bits: U32, pri: U32) -> String:
  match bits:
    case 16: Bool.pick(String, U32.is_eq(pri, 12), "e", dt_fmt_none())
    case 32: Bool.pick(String, U32.is_eq(pri, 14), "f", dt_fmt_none())
    case 64: Bool.pick(String, U32.is_eq(pri, 15), "d", dt_fmt_none())
    case _: dt_fmt_none()

def dt_fmt_dt(d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CBool{}  : "?"
        case S.CSint{}  : dt_fmt.si(bits)
        case S.CUint{}  : dt_fmt.su(bits)
        case S.CFloat{} : dt_fmt.sf(bits, pri)
        case _: dt_fmt_none()

def dt_has_fmt_dt(d: S.Dt) -> Bool: Bool.not(String.eq(dt_fmt_dt(d), dt_fmt_none()))

def dt_itemsize_dt(d: S.Dt) -> U32:
  match d:
    case S.Dt{pri, bits, cls, nm}: U32.div(U32.add(bits, 7), 8)

# the TWO extra keys ops_dsp.py:15 adds. MEASURED: `ClangRenderer.type_map` has
def dt_cname_global(+is_alu: Bool, +d: S.Dt) -> String:
  match is_alu:
    case True{}: dt_cname_dt(d)
    case False{}: "int"

# ClangRenderer's own filter (cstyle.py:315) drops the fp8s ALWAYS and drops
def dt_is_fp8_dt(d: S.Dt) -> Bool:
  match d:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CFloat{}: U32.is_eq(bits, 8)
        case _: False{}

def dt_is_bf16_dt(d: S.Dt) -> Bool:
  match d:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CFloat{}: Bool.and(U32.is_eq(bits, 16), U32.is_eq(pri, 13))
        case _: False{}

def supported_12.at(n: Nat) -> S.Dt:
  match n:
    case 0n: S.boolean()
    case 1n: S.int8()
    case 2n: S.uint8()
    case 3n: S.int16()
    case 4n: S.uint16()
    case 5n: S.int32()
    case 6n: S.uint32()
    case 7n: S.int64()
    case 8n: S.uint64()
    case 9n: S.half()
    case 10n: S.single()
    case _: S.double()

def supported_12.of(+ix: List<&2, Nat>, acc: List<&2, S.Dt>) -> List<&2, S.Dt>:
  match ix:
    case Nil{}: acc
    case i <> t: supported_12.of(t, List.append(&2, S.Dt, acc, [supported_12.at(i)]))

def supported_dtypes() -> List<&2, S.Dt>:
  supported_12.of(List.range(12n), Nil{})

def supported_names.of(+ix: List<&2, Nat>, acc: List<&2, String>) -> List<&2, String>:
  match ix:
    case Nil{}: acc
    case i <> t: supported_names.of(t, List.append(&2, String, acc, [dt_nm(supported_12.at(i))]))

def supported_names() -> List<&2, String>:
  supported_names.of(List.range(12n), Nil{})

def CFOP_CLANG() -> U32: 18
def CFOP_DSP() -> U32: 17
def FD_NONE() -> U32: 4294967295

def fill(n: Nat, +v: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: fill(m, v, List.append(&2, U32, acc, [v]))

def fds_head(n: Nat) -> List<&2, U32>: fill(n, FD_NONE(), Nil{})

def ATTR_BUF() -> U32: 0
def ATTR_DMA() -> U32: 1

def pra.pv_set(nbytes: U32) -> Bool: Bool.not(U32.is_zero(nbytes))

def pra.put(n: Nat, +mvs: List<&2, U32>, acc: List<&2, Pra>) -> List<&2, Pra>:
  match n:
    case 0n: acc
    case 1n+m:
      match mvs:
        case Nil{}: acc
        case nb <> t:
          pra.put(m, t, List.append(&2, Pra, acc,
            [Pra{False{}, Bool.to_u32(pra.pv_set(nb)), nb, 0}]))

# the dma arms: one per in_fd, `is_dma` true, `len` 0, `fd` the buffer's share fd.
def pra_dma(n: Nat, +fds: List<&2, U32>, acc: List<&2, Pra>) -> List<&2, Pra>:
  match n:
    case 0n: acc
    case 1n+m:
      match fds:
        case Nil{}: acc
        case fd <> t: pra_dma(m, t, List.append(&2, Pra, acc, [Pra{True{}, 0, 0, fd}]))

def Pra.is_dma(p: Pra) -> Bool:
  match p:
    case Pra{is_dma, pv, len, fd}: is_dma

def Pra.pv(p: Pra) -> U32:
  match p:
    case Pra{is_dma, pv, len, fd}: pv

def Pra.len(p: Pra) -> U32:
  match p:
    case Pra{is_dma, pv, len, fd}: len

def Pra.fd(p: Pra) -> U32:
  match p:
    case Pra{is_dma, pv, len, fd}: fd

def pra_lens(+ps: List<&2, Pra>, acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case p <> t: pra_lens(t, List.append(&2, U32, acc, [Pra.len(p)]))

def pra_pvs(+ps: List<&2, Pra>, acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case p <> t: pra_pvs(t, List.append(&2, U32, acc, [Pra.pv(p)]))

def pra_fds(+ps: List<&2, Pra>, acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case p <> t: pra_fds(t, List.append(&2, U32, acc, [Pra.fd(p)]))

def vt_nbytes(+nbufs: U32, nvals: U32) -> U32: U32.mul(U32.add(nbufs, nvals), 8)
def off_nbytes(nbufs: U32) -> U32: U32.mul(nbufs, 4)

def vt_size_byte(i: U32) -> U32: U32.mul(i, 8)

def vt_hi_written(nbytes: U32) -> Bool: U32.is_eq(nbytes, 8)
def vt_lo_written(nbytes: U32) -> Bool: U32.is_ge(nbytes, 1)
def prog.too_many(nbufs: U32) -> Bool: U32.is_ge(nbufs, MAX_BUFS())

def TIMER_BYTES() -> U32: 8
def prog.nins() -> U32: 2
def prog.nouts() -> U32: 1

def prog.exec_sc(nbufs: U32) -> U32:
  rpc_sc(M_INVOKE(), prog.nins(), prog.nouts(), nbufs)

def prog.call(over: Bool, +nbufs: U32, t: Tr) -> Tr:
  match over:
    case True{}: Tr.refuse_now(t)
    case False{}: Tr.emit(CALL_EXEC_LIB(), prog.exec_sc(nbufs), t)

def buf.of(id: U32, va: U32, size: U32, share_fd: U32, share_handle: U32,
           has_share: Bool) -> DspBuf:
  DspBuf{id, va, size, 0, share_fd, share_handle, has_share}

def buf.size(b: DspBuf) -> U32:
  match b:
    case DspBuf{id, va, size, offset, share_fd, share_handle, has_share}: size

def alloc.offset.va(va: U32, off: U32) -> U32: U32.add(va, off)
def alloc.offset.acc(offset: U32, off: U32) -> U32: U32.add(offset, off)

def alloc.offset(+b: DspBuf, nsz: U32, +off: U32) -> DspBuf:
  match b:
    case DspBuf{id, va, size, offset, share_fd, share_handle, has_share}:
      DspBuf{id, alloc.offset.va(va, off), nsz, alloc.offset.acc(offset, off),
             share_fd, share_handle, has_share}

def MMAP_PROT() -> U32: 3
def MAP_SHARED() -> U32: 1
def MAP_ANONYMOUS() -> U32: 32

def alloc.alloc.mock(+nbytes: U32, +t: Tr) -> Made:
  Made{buf.of(Tr.here(t), 0, nbytes, 0, 0, False{}),
       Tr.emit(CALL_MMAP(), nbytes, t)}

def alloc.alloc.real.go(+nbytes: U32, +t: Tr) -> Tr:
  Tr.emit(CALL_MMAP(), nbytes,
    Tr.emit(CALL_ION_SHARE(), ION_FLAG_CACHED(),
      Tr.emit(CALL_ION_ALLOC(), nbytes, t)))

def alloc.alloc.real(+nbytes: U32, +t: Tr) -> Made:
  Made{buf.of(Tr.here(t), 0, nbytes, FD_NONE(), ION_FLAG_CACHED(), True{}),
       alloc.alloc.real.go(nbytes, t)}

def alloc.alloc(nbytes: U32, mock: Bool, t: Tr) -> Made:
  match mock:
    case True{}: alloc.alloc.mock(nbytes, t)
    case False{}: alloc.alloc.real(nbytes, t)

def alloc.free_calls(has_share: Bool, +nbytes: U32, handle: U32) -> List<&2, T.Call>:
  Bool.pick(List<&2, T.Call>, has_share,
    [T.Call{CALL_MMAP, nbytes}, T.Call{CALL_OS_CLOSE, FD_NONE()},
     T.Call{CALL_ION_FREE, handle}],
    [T.Call{CALL_MMAP, nbytes}])

def alloc.free.go(+cs: List<&2, T.Call>, t: Tr) -> Tr:
  match cs:
    case Nil{}: t
    case c <> rest: alloc.free.go(rest, Tr.emit(T.Call.k(c), T.Call.arg(c), t))

def alloc.free(has_share: Bool, nbytes: U32, handle: U32, t: Tr) -> Tr:
  alloc.free.go(alloc.free_calls(has_share, nbytes, handle), t)


def ENTRY_FIXED() -> U32: 4
def ENTRY_TAIL() -> U32: 4

def entry.head1() -> String:
  "struct dcvs_v2_req req = {.type=7, .dcvs_enable=0, .set_latency=1, .latency=100, .set_dcvs_params=1, .target_corner = 6 /* TURBO */};"
def entry.dma_slot(i: U32) -> U32: U32.add(i, U32.add(prog.nins(), prog.nouts()))

def mockdsp_boilerplate() -> String:
  String.concat([
    "/* DSP boilerplate */ static long syscall(long r0, long r1, long r2, long r3, long r4, long r5, long r6) {",
    "\nlong retval; __asm__ volatile(\"r0 = %1; r1 = %2; r2 = %3; r3 = %4; r4 = %5; r5 = %6; r6 = %7; trap0(#1); %0 = r0\" : \"=r\" (retval)",
    "\n  : \"r\" (r0), \"r\" (r1), \"r\" (r2), \"r\" (r3), \"r\" (r4), \"r\" (r5), \"r\" (r6) : \"r0\", \"r1\", \"r2\", \"r3\", \"r4\", \"r5\", \"r6\"); return retval; }",
    "\nstatic int read(int fd, void* buf, int len) {{ return syscall(fd, (long)buf, len, 0, 0, 0, 63); }}",
    "\nstatic int write(int fd, void* buf, int len) {{ return syscall(fd, (long)buf, len, 0, 0, 0, 64); }}",
    "\nstatic int exit(int ret) {{ return syscall(ret, 0, 0, 0, 0, 0, 93); }}",
    "\nstatic unsigned int inscount(void) {{ unsigned int ret; __asm__ volatile(\".word 0x6a15c000; %0 = R0\" : \"=r\" (ret) : : \"r0\"); return ret; }}",
    "\nstatic void *mmap2(void *addr, unsigned int length, int prot, int flags, int fd, unsigned long offset) {{",
    "\nreturn (void*)syscall((long)addr, length, prot, flags, fd, offset, 222); }}"])

def boiler_first_len.go(m: Maybe<&2, String>) -> U32:
  match m:
    case None{}: 0
    case Some{+l}: U32.from_nat(String.length(l))

def boiler_first_len() -> U32:
  boiler_first_len.go(List.get(&2, String, String.lines(mockdsp_boilerplate()), 0n))

def compiler_args_first(mock: Bool) -> String:
  Bool.pick(String, mock, ARG_STATIC(), ARG_SHARED())

def compiler_args_has_T(mock: Bool) -> Bool: Bool.not(mock)

# :113 `super().__init__(None if mock else "compile_dsp")`, and tinygrad/runtime/ops_dsp.py:113 then
def compiler.cachekey_of(+mock: Bool, +ccache: Bool) -> String:
  Bool.pick(String, Bool.and(Bool.not(mock), ccache), CACHEKEY(), "")

def LINK_N() -> U32: 15

def link_section(n: Nat) -> String:
  match n:
    case 0n: "text"
    case 1n: "rela.plt"
    case 2n: "rela.dyn"
    case 3n: "plt"
    case 4n: "data"
    case 5n: "bss"
    case 6n: "hash"
    case 7n: "dynamic"
    case 8n: "got"
    case 9n: "got.plt"
    case 10n: "dynsym"
    case 11n: "dynstr"
    case 12n: "symtab"
    case 13n: "shstrtab"
    case _: "strtab"

def link_section.of(+ix: List<&2, Nat>, acc: List<&2, String>) -> List<&2, String>:
  match ix:
    case Nil{}: acc
    case i <> t: link_section.of(t, List.append(&2, String, acc, [link_section(i)]))

def link_sections() -> List<&2, String>:
  link_section.of(List.range(U32.to_nat(LINK_N())), Nil{})

# :106 `[f'.{n} : ALIGN(4096) {{ *(.{n}) }}' for n in sections]` joined by '\n'.
def link_line(+n: String) -> String:
  String.concat([".", n, " : ALIGN(4096) { *(.", n, ") }"])

def link_lines(+ns: List<&2, String>, +acc: String) -> String:
  match ns:
    case Nil{}: acc
    case n <> t: link_lines(t, String.concat([acc, "\n", link_line(n)]))

def link_body() -> String: String.drop(link_lines(link_sections(), ""), 1n)

def LINK_SCRIPT_ARG() -> String: " -T<TMP>"

def dev.open_ion(+t: Tr) -> Tr: Tr.emit(CALL_OPEN_ION(), 0, t)

def dev.shell_spec() -> D.Bspec: D.Bspec{False{}, False{}, False{}, True{}, False{}}

def SC_STALE() -> U32: rpc_sc(M_INVOKE(), 0, 0, 0)
def SC_INIT_INVOKE() -> U32: rpc_sc(M_INIT(), 0, 0, 0)

def dev.init_dsp.stale(+t: Tr) -> Tr:
  Tr.emit(CALL_OS_CLOSE(), 98, t)

def dev.init_dsp.fresh.go(+t: Tr) -> Tr:
  Tr.emit(CALL_RPC_INVOKE(), SC_INIT_INVOKE(),
    Tr.emit(CALL_RPC_INIT(), INIT_FLAGS(),
      Tr.emit(CALL_RPC_CONTROL(), CONTROL_REQ(),
        Tr.emit(CALL_RPC_GETINFO(), ARGPTR_SIZE(),
          Tr.emit(CALL_ADSP_OPEN(), 0, t)))))

def dev.init_dsp.fresh(+t: Tr) -> Tr: dev.init_dsp.fresh.go(t)

def dev.init_dsp.after_stale(+t: Tr) -> Tr: dev.init_dsp.fresh(t)

def dev.init_dsp.again(+t: Tr) -> Tr:
  dev.init_dsp.after_stale(dev.init_dsp.stale(Tr.emit(CALL_RPC_INVOKE(), SC_STALE(), t)))

def dev.init_dsp(have_fd: Bool, t: Tr) -> Tr:
  match have_fd:
    case True{}: dev.init_dsp.again(t)
    case False{}: dev.init_dsp.fresh(t)

def OPEN_LIB_NAMED_LEN() -> U32: U32.from_nat(String.length(OPEN_LIB_FP()))
def dev.open_lib_sc() -> U32: rpc_sc(M_OPEN(), 2, 2, 0)

# :146 `FASTRPC_IOCTL_INVOKE(self.rpc_fd, handle=0, sc=..., pra=pra)`.
def dev.open_lib(+t: Tr) -> Tr: Tr.emit(CALL_OPEN_LIB(), dev.open_lib_sc(), t)

def dev.close_lib_sc() -> U32: rpc_sc(M_CLOSE(), 1, 2, 0)

def dev.close_lib(+t: Tr) -> Tr: Tr.emit(CALL_CLOSE_LIB(), dev.close_lib_sc(), t)

# shape as device.py:271-276, which device.bend already ports as `D.alloc_try`.
def dev.invoke_attrs(+sc: U32, +t: Tr) -> Tr:
  Tr.emit(CALL_RPC_INVOKE_ATTRS(), sc, t)

def exec_full(+sc: U32, +t: Tr) -> Tr:
  dev.close_lib(dev.invoke_attrs(sc, dev.open_lib(t)))

def exec_once(+sc: U32, fail: Bool, +t: Tr) -> Tr:
  match fail:
    case True{}: dev.open_lib(t)
    case False{}: exec_full(sc, t)

def dev.exec_lib.retry(+sc: U32, fail_second: Bool, +t: Tr) -> Tr:
  exec_once(sc, fail_second, dev.init_dsp(True{}, exec_once(sc, True{}, t)))

def dev.exec_lib(+sc: U32, fail_first: Bool, fail_second: Bool, +t: Tr) -> Tr:
  match fail_first:
    case True{}: dev.exec_lib.retry(sc, fail_second, t)
    case False{}: exec_once(sc, False{}, t)


def RPC_GREET() -> U32: 67240448
def ARM_NONE() -> U32: 0
def ARM_HELLO() -> U32: 1
def ARM_OPEN() -> U32: 2
def ARM_CLOSE() -> U32: 3
def ARM_SEEK() -> U32: 4
def ARM_READ() -> U32: 5
def ARM_STAT() -> U32: 6
def ARM_MMAP() -> U32: 7

def rpc.arm_open(sc: U32) -> U32:
  match sc:
    case 131584: ARM_HELLO()
    case 319095040: ARM_OPEN()
    case _: ARM_NONE()

def rpc.arm_close(sc: U32) -> U32:
  match sc:
    case 50397184: ARM_CLOSE()
    case 151060480: ARM_SEEK()
    case _: rpc.arm_open(sc)

def rpc.arm_read(sc: U32) -> U32:
  match sc:
    case 67174912: ARM_READ()
    case 520225024: ARM_STAT()
    case _: rpc.arm_close(sc)

def rpc.arm_ids.at(n: Nat) -> U32:
  match n:
    case 0n: ARM_HELLO()
    case 1n: ARM_OPEN()
    case 2n: ARM_CLOSE()
    case 3n: ARM_SEEK()
    case 4n: ARM_READ()
    case 5n: ARM_STAT()
    case _: ARM_MMAP()

def rpc.arm_ids.of(+ix: List<&2, Nat>, acc: List<&2, U32>) -> List<&2, U32>:
  match ix:
    case Nil{}: acc
    case i <> t: rpc.arm_ids.of(t, List.append(&2, U32, acc, [rpc.arm_ids.at(i)]))

def rpc.arm_ids() -> List<&2, U32>: rpc.arm_ids.of(List.range(7n), Nil{})

def RPC_MSG_BYTES() -> U32: 16
def RPC_BUF_BYTES() -> U32: 65536
def RPC_OBJ_ALIGN() -> U32: 8
def RPC_SIZE_BYTES() -> U32: 4

def rpc.nin.arm(a: U32) -> U32:
  match a:
    case 2: 4
    case 3: 1
    case 4: 1
    case 5: 1
    case _: 2

def rpc.nin(a: U32) -> U32:
  match a:
    case 1: 0
    case 7: 1
    case _: rpc.nin.arm(a)

def rpc.nout.arm(a: U32) -> U32:
  match a:
    case 2: 1
    case 5: 2
    case _: 1

def rpc.nout(a: U32) -> U32:
  match a:
    case 1: 0
    case 3: 0
    case 4: 0
    case _: rpc.nout.arm(a)

def rpc.arm_cnts(+a: U32, acc: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, List.append(&2, U32, acc, [rpc.nin(a)]), [rpc.nout(a)])

def rpc.cnt_table(+as: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match as:
    case Nil{}: acc
    case a <> t: rpc.cnt_table(t, rpc.arm_cnts(a, acc))

def APPS_STD_SEEK_SET() -> U32: 0

def HEX_DIGITS() -> String: "0123456789ABCDEF"

def u32_hex_digit(n: U32) -> String:
  String.from_list([Maybe.default(&2, Char, String.get(HEX_DIGITS(), U32.to_nat(n)),
    Char.from_u32(63))])

def u32_hex.go(n: Nat, +v: U32, +acc: String) -> String:
  match n:
    case 0n: acc
    case 1n+m:
      match v:
        case 0: acc
        case _: u32_hex.go(m, U32.div(v, 16),
          String.append(acc, u32_hex_digit(U32.mod(v, 16))))

def u32_hex(+n: U32) -> String:
  match n:
    case 0: "0"
    case _: String.reverse(u32_hex.go(8n, n, ""))

def mprog.stdin_bytes.go(+bs: List<&2, U32>, acc: U32) -> U32:
  match bs:
    case Nil{}: acc
    case b <> t: mprog.stdin_bytes.go(t, U32.add(acc, b))

def mprog.stdin_bytes(bs: List<&2, U32>) -> U32:
  mprog.stdin_bytes.go(bs, 0)

def mprog.bufs_prefix.go(n: Nat, +bs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match bs:
        case Nil{}: acc
        case b <> t: mprog.bufs_prefix.go(m, t, List.append(&2, U32, acc, [b]))

def mprog.bufs_prefix(nbufs: U32) -> List<&2, U32>:
  mprog.bufs_prefix.go(U32.to_nat(nbufs), fx.bufs3(), Nil{})

def MPROG_HEAD() -> U32: 4

def entry.count_sz.of(+ps: List<&2, Param>, got: U32) -> U32:
  match ps:
    case Nil{}: got
    case _ <> t: entry.count_sz.of(t, U32.add(got, 1))

def entry.count_sz(ps: List<&2, Param>) -> U32: entry.count_sz.of(ps, 0)

def bool_eq(a: Bool, b: Bool) -> Bool: Bool.not(Bool.xor(a, b))

def entry.count_go(+nat: Bool, +ps: List<&2, Param>, got: U32) -> U32:
  match ps:
    case Nil{}: got
    case p <> t:
      entry.count_go(nat, t, U32.add(got, Bool.to_u32(bool_eq(Param.is_alu(p), nat))))

# PER PARAM -- every one, ALU or not (:32 emits one for all of them).
def entry.count_sz_of(ps: List<&2, Param>) -> U32: entry.count_sz(ps)

def entry.count_off(ps: List<&2, Param>) -> U32: entry.count_go(False{}, ps, 0)

def entry.count_munmap(ps: List<&2, Param>) -> U32: entry.count_off(ps)
def NAMES.at(n: Nat) -> S.Dt:
  match n:
    case 0n: S.void()
    case 1n: S.boolean()
    case 2n: S.weakint()
    case 3n: S.int8()
    case 4n: S.uint8()
    case 5n: S.int16()
    case 6n: S.uint16()
    case 7n: S.int32()
    case 8n: S.uint32()
    case 9n: S.int64()
    case 10n: S.uint64()
    case 11n: S.weakfloat()
    case 12n: S.fp8e4m3()
    case 13n: S.fp8e4m3fnuz()
    case 14n: S.fp8e5m2()
    case 15n: S.fp8e5m2fnuz()
    case 16n: S.half()
    case 17n: S.bfloat16()
    case 18n: S.single()
    case _: S.double()

def NAMES.of(+ix: List<&2, Nat>, acc: List<&2, S.Dt>) -> List<&2, S.Dt>:
  match ix:
    case Nil{}: acc
    case i <> t: NAMES.of(t, List.append(&2, S.Dt, acc, [NAMES.at(i)]))

def NAMES() -> List<&2, S.Dt>: NAMES.of(List.range(20n), Nil{})

def count_all(+ns: List<&2, S.Dt>, got: U32) -> U32:
  match ns:
    case Nil{}: got
    case _ <> t: count_all(t, U32.add(got, 1))

def count_fmt(+ns: List<&2, S.Dt>, got: U32) -> U32:
  match ns:
    case Nil{}: got
    case n <> t: count_fmt(t, U32.add(got, Bool.to_u32(dt_has_fmt_dt(n))))

def ush(xs: List<&2, U32>, +sep: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ush(t, sep, U32.show(x) <> acc)

def first_k(cs: List<&2, T.Call>) -> U32:
  match cs:
    case Nil{}: 0
    case c <> _: T.Call.k(c)

def second_k.go(cs: List<&2, T.Call>) -> U32:
  match cs:
    case Nil{}: 0
    case _ <> Nil{}: 0
    case _ <> t: first_k(t)

def second_k(cs: List<&2, T.Call>) -> U32: second_k.go(cs)

def last_k.go(cs: List<&2, T.Call>, last: U32) -> U32:
  match cs:
    case Nil{}: last
    case c <> t: last_k.go(t, T.Call.k(c))

def last_k(cs: List<&2, T.Call>) -> U32: last_k.go(cs, 0)

def kind_list.go(+cs: List<&2, T.Call>, acc: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}: acc
    case c <> t: kind_list.go(t, List.append(&2, U32, acc, [T.Call.k(c)]))

def kind_list(cs: List<&2, T.Call>) -> List<&2, U32>: kind_list.go(cs, Nil{})
