# gates/fixtures/ops_dsp.bend -- the instrument moved out of `tinybendygrad/runtime/ops_dsp.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_dsp.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/device.bend as D
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/runtime/support/trace.bend as T

def ION_SYSTEM_HEAP_ID() -> Nat: 25n

def COMPILER_ARGS() -> String:
  "--target=hexagon -mcpu=hexagonv65 -fuse-ld=lld -nostdlib -mhvx=v65 -mhvx-length=128b"

def COMPILE_TAIL() -> String:
  "-O2 -Wall -Werror -fno-stack-protector -x c -fPIC -ffreestanding -nostdlib - -o <TMP>"

def Tr.refuse_now(+t: T.Tr) -> T.Tr:
  match t:
    case T.Tr{+calls, next, +refused, nth, at}: T.Tr{calls, next, True{}, nth, at}

def sc_method(sc: U32) -> U32: U32.shrn(sc, 24n)

def dt_fmt.si(bits: U32) -> String:
  match bits:
    case 8: "b"
    case 16: "h"
    case 32: "i"
    case 64: "q"
    case _: ""

def dt_fmt.su(bits: U32) -> String:
  match bits:
    case 8: "B"
    case 16: "H"
    case 32: "I"
    case 64: "Q"
    case _: ""

def dt_fmt.sf(bits: U32, pri: U32) -> String:
  match bits:
    case 16: Bool.pick(String, U32.is_eq(pri, 12), "e", "")
    case 32: Bool.pick(String, U32.is_eq(pri, 14), "f", "")
    case 64: Bool.pick(String, U32.is_eq(pri, 15), "d", "")
    case _: ""

def dt_fmt_dt(d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CBool{}  : "?"
        case S.CSint{}  : dt_fmt.si(bits)
        case S.CUint{}  : dt_fmt.su(bits)
        case S.CFloat{} : dt_fmt.sf(bits, pri)
        case _: ""

def dt_has_fmt_dt(d: S.Dt) -> Bool: Bool.not(String.eq(dt_fmt_dt(d), ""))

def dt_itemsize_dt(d: S.Dt) -> U32:
  match d:
    case S.Dt{pri, bits, cls, nm}: U32.div(U32.add(bits, 7), 8)

def dt_cname_global(+is_alu: Bool, +d: S.Dt) -> String:
  match is_alu:
    case True{}: P.dt_cname_dt(d)
    case False{}: "int"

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

def supported_names.of(+ix: List<&2, Nat>, acc: List<&2, String>) -> List<&2, String>:
  match ix:
    case Nil{}: acc
    case i <> t: supported_names.of(t, List.append(&2, String, acc, [P.dt_nm(P.supported_12.at(i))]))

def supported_names() -> List<&2, String>:
  supported_names.of(List.range(12n), Nil{})

def fds_head(n: Nat) -> List<&2, U32>: P.fill(n, 4294967295, Nil{})

def pra.pv_set(nbytes: U32) -> Bool: Bool.not(U32.is_zero(nbytes))

def pra.put(n: Nat, +mvs: List<&2, U32>, acc: List<&2, P.Pra>) -> List<&2, P.Pra>:
  match n:
    case 0n: acc
    case 1n+m:
      match mvs:
        case Nil{}: acc
        case nb <> t:
          pra.put(m, t, List.append(&2, P.Pra, acc,
            [P.Pra{False{}, Bool.to_u32(pra.pv_set(nb)), nb, 0}]))

def pra_dma(n: Nat, +fds: List<&2, U32>, acc: List<&2, P.Pra>) -> List<&2, P.Pra>:
  match n:
    case 0n: acc
    case 1n+m:
      match fds:
        case Nil{}: acc
        case fd <> t: pra_dma(m, t, List.append(&2, P.Pra, acc, [P.Pra{True{}, 0, 0, fd}]))

def Pra.pv(p: P.Pra) -> U32:
  match p:
    case P.Pra{is_dma, pv, len, fd}: pv

def pra_lens(+ps: List<&2, P.Pra>, acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case +p <> t:
      match p:
        case P.Pra{_is_dma, _pv, len, _fd}:
          pra_lens(t, List.append(&2, U32, acc, [len]))

def pra_pvs(+ps: List<&2, P.Pra>, acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case p <> t: pra_pvs(t, List.append(&2, U32, acc, [Pra.pv(p)]))

def pra_fds(+ps: List<&2, P.Pra>, acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case +p <> t:
      match p:
        case P.Pra{_is_dma, _pv, _len, fd}:
          pra_fds(t, List.append(&2, U32, acc, [fd]))

def vt_nbytes(+nbufs: U32, nvals: U32) -> U32: U32.mul(U32.add(nbufs, nvals), 8)

def off_nbytes(nbufs: U32) -> U32: U32.mul(nbufs, 4)

def vt_size_byte(i: U32) -> U32: U32.mul(i, 8)

def vt_hi_written(nbytes: U32) -> Bool: U32.is_eq(nbytes, 8)

def vt_lo_written(nbytes: U32) -> Bool: U32.is_ge(nbytes, 1)

def prog.exec_sc(nbufs: U32) -> U32:
  P.rpc_sc(2, 2, 1, nbufs)

def prog.call(over: Bool, +nbufs: U32, t: T.Tr) -> T.Tr:
  match over:
    case True{}: Tr.refuse_now(t)
    case False{}: T.Tr.emit(13, prog.exec_sc(nbufs), t)

def alloc.offset.va(va: U32, off: U32) -> U32: U32.add(va, off)

def alloc.offset.acc(offset: U32, off: U32) -> U32: U32.add(offset, off)

def alloc.offset(+b: P.DspBuf, nsz: U32, +off: U32) -> P.DspBuf:
  match b:
    case P.DspBuf{id, va, size, offset, share_fd, share_handle, has_share}:
      P.DspBuf{id, alloc.offset.va(va, off), nsz, alloc.offset.acc(offset, off),
             share_fd, share_handle, has_share}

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
  Bool.pick(String, mock, "-static", "-shared")

def compiler_args_has_T(mock: Bool) -> Bool: Bool.not(mock)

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
  link_section.of(List.range(U32.to_nat(15)), Nil{})

def link_line(+n: String) -> String:
  String.concat([".", n, " : ALIGN(4096) { *(.", n, ") }"])

def link_lines(+ns: List<&2, String>, +acc: String) -> String:
  match ns:
    case Nil{}: acc
    case n <> t: link_lines(t, String.concat([acc, "\n", link_line(n)]))

def link_body() -> String: String.drop(link_lines(link_sections(), ""), 1n)

def OPEN_LIB_NAMED_LEN() -> U32: U32.from_nat(String.length("file:///tinylib?entry&_modver=1.0&_dom=cdsp"))

def RPC_GREET() -> U32: 67240448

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

def rpc.cnt_table(+as: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match as:
    case Nil{}: acc
    case a <> t: rpc.cnt_table(t, List.append(&2, U32, List.append(&2, U32, acc, [rpc.nin(a)]), [rpc.nout(a)]))

def u32_hex.go(n: Nat, +v: U32, +acc: String) -> String:
  match n:
    case 0n: acc
    case 1n+m:
      match v:
        case 0: acc
        case _: u32_hex.go(m, U32.div(v, 16),
          String.append(acc, String.from_list([Maybe.default(&2, Char, String.get("0123456789ABCDEF", U32.to_nat((U32.mod(v, 16)))), Char.from_u32(63))])))

def u32_hex(+n: U32) -> String:
  match n:
    case 0: "0"
    case _: String.reverse(u32_hex.go(8n, n, ""))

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
