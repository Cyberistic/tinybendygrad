
#    TODO(p3) runtime/ops_dsp.py:119  symbol=compile -- the clang spawn and the .so read-back.
import Base
import ../helpers.bend as H
import ../device.bend as D
import ../LAWS/spec.bend as S
import ./support/trace.bend as T

def SC_INS() -> Nat: 16n
def SC_OUTS() -> Nat: 8n
def CALL_MMAP() -> U32: 2
def CALL_MEMMOVE() -> U32: 3
def CALL_OS_CLOSE() -> U32: 4
def CALL_ADSP_OPEN() -> U32: 6
def CALL_RPC_GETINFO() -> U32: 7
def CALL_RPC_INIT() -> U32: 9
def CALL_RPC_INVOKE() -> U32: 10
def CALL_RPC_INVOKE_ATTRS() -> U32: 11
def CALL_CLOSE_LIB() -> U32: 14
# the method numbers of rpc_sc, as they are PASSED (:70,:146,:152,:169,:176)
# :100 the compiler flags, one string; :100/:111 what wraps it
def CACHEKEY() -> String: "compile_dsp"


type DspBuf is Data:
  DspBuf{id: U32, va: U32, size: U32, offset: U32, share_fd: U32,
         share_handle: U32, has_share: Bool}

type Made is Data:
  Made{buf: DspBuf, t: T.Tr}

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
def Tr.reset(+t: T.Tr) -> T.Tr: T.Tr{Nil{}, T.Tr.next(t), False{}, 0, 0}

# :63 / :221 / :239 -- the refusal is decided before the call, so NOTHING is added.

def u32_list_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, a)),
                     U32.from_nat(List.length(&2, U32, b))), H.u32_list_eq(a, b))

def dt_nm(d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}: nm

def rpc_sc(method: U32, ins: U32, outs: U32, fds: U32) -> U32:
  U32.or(U32.or(U32.or(U32.shln(method, 24n), U32.shln(ins, SC_INS())),
                U32.shln(outs, SC_OUTS())), fds)







# the TWO extra keys ops_dsp.py:15 adds. MEASURED: `ClangRenderer.type_map` has

# ClangRenderer's own filter (cstyle.py:315) drops the fp8s ALWAYS and drops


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



def fill(n: Nat, +v: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: fill(m, v, List.append(&2, U32, acc, [v]))




# the dma arms: one per in_fd, `is_dma` true, `len` 0, `fd` the buffer's share fd.







def prog.too_many(nbufs: U32) -> Bool: U32.is_ge(nbufs, 16)



def buf.of(id: U32, va: U32, size: U32, share_fd: U32, share_handle: U32,
           has_share: Bool) -> DspBuf:
  DspBuf{id, va, size, 0, share_fd, share_handle, has_share}

def buf.size(b: DspBuf) -> U32:
  match b:
    case DspBuf{id, va, size, offset, share_fd, share_handle, has_share}: size



def MAP_SHARED() -> U32: 1
def alloc.alloc.mock(+nbytes: U32, +t: T.Tr) -> Made:
  Made{buf.of(T.Tr.here(t), 0, nbytes, 0, 0, False{}),
       T.Tr.emit(CALL_MMAP(), nbytes, t)}

def alloc.alloc.real(+nbytes: U32, +t: T.Tr) -> Made:
  Made{buf.of(T.Tr.here(t), 0, nbytes, 4294967295, 1, True{}),
       T.Tr.emit(CALL_MMAP(), nbytes, T.Tr.emit(1, 1, T.Tr.emit(0, nbytes, t)))}

def alloc.alloc(nbytes: U32, mock: Bool, t: T.Tr) -> Made:
  match mock:
    case True{}: alloc.alloc.mock(nbytes, t)
    case False{}: alloc.alloc.real(nbytes, t)

def alloc.free_calls(has_share: Bool, +nbytes: U32, handle: U32) -> List<&2, T.Call>:
  Bool.pick(List<&2, T.Call>, has_share,
    [T.Call{CALL_MMAP, nbytes}, T.Call{CALL_OS_CLOSE, 4294967295},
     T.Call{5, handle}],
    [T.Call{CALL_MMAP, nbytes}])

def alloc.free.go(+cs: List<&2, T.Call>, t: T.Tr) -> T.Tr:
  match cs:
    case Nil{}: t
    case c <> rest: alloc.free.go(rest, T.Tr.emit(T.Call.k(c), T.Call.arg(c), t))

def alloc.free(has_share: Bool, nbytes: U32, handle: U32, t: T.Tr) -> T.Tr:
  alloc.free.go(alloc.free_calls(has_share, nbytes, handle), t)

def entry.dma_slot(i: U32) -> U32: U32.add(i, U32.add(2, 1))






# :113 `super().__init__(None if mock else "compile_dsp")`, and tinygrad/runtime/ops_dsp.py:113 then
def compiler.cachekey_of(+mock: Bool, +ccache: Bool) -> String:
  Bool.pick(String, Bool.and(Bool.not(mock), ccache), CACHEKEY(), "")




# :106 `[f'.{n} : ALIGN(4096) {{ *(.{n}) }}' for n in sections]` joined by '\n'.



def dev.shell_spec() -> D.Bspec: D.Bspec{False{}, False{}, False{}, True{}, False{}}

def SC_STALE() -> U32: rpc_sc(2, 0, 0, 0)
def SC_INIT_INVOKE() -> U32: rpc_sc(3, 0, 0, 0)

def dev.init_dsp.fresh(+t: T.Tr) -> T.Tr: T.Tr.emit(CALL_RPC_INVOKE(), SC_INIT_INVOKE(), T.Tr.emit(CALL_RPC_INIT(), 1, T.Tr.emit(8, 3, T.Tr.emit(CALL_RPC_GETINFO(), 3, T.Tr.emit(CALL_ADSP_OPEN(), 0, t)))))

def dev.init_dsp(have_fd: Bool, t: T.Tr) -> T.Tr:
  match have_fd:
    case True{}: dev.init_dsp.fresh((T.Tr.emit(CALL_OS_CLOSE(), 98, T.Tr.emit(CALL_RPC_INVOKE(), SC_STALE(), t))))
    case False{}: dev.init_dsp.fresh(t)

def dev.open_lib_sc() -> U32: rpc_sc(0, 2, 2, 0)

# :146 `FASTRPC_IOCTL_INVOKE(self.rpc_fd, handle=0, sc=..., pra=pra)`.
def dev.open_lib(+t: T.Tr) -> T.Tr: T.Tr.emit(12, dev.open_lib_sc(), t)

def dev.close_lib_sc() -> U32: rpc_sc(1, 1, 2, 0)

# shape as device.py:271-276, which device.bend already ports as `D.alloc_try`.
def exec_once(+sc: U32, fail: Bool, +t: T.Tr) -> T.Tr:
  match fail:
    case True{}: dev.open_lib(t)
    case False{}: T.Tr.emit(CALL_CLOSE_LIB(), dev.close_lib_sc(), (T.Tr.emit(CALL_RPC_INVOKE_ATTRS(), sc, dev.open_lib(t))))

def dev.exec_lib(+sc: U32, fail_first: Bool, fail_second: Bool, +t: T.Tr) -> T.Tr:
  match fail_first:
    case True{}: exec_once(sc, fail_second, dev.init_dsp(True{}, exec_once(sc, True{}, t)))
    case False{}: exec_once(sc, False{}, t)

def rpc.arm_open(sc: U32) -> U32:
  match sc:
    case 131584: 1
    case 319095040: 2
    case _: 0

def rpc.arm_close(sc: U32) -> U32:
  match sc:
    case 50397184: 3
    case 151060480: 4
    case _: rpc.arm_open(sc)

def rpc.arm_read(sc: U32) -> U32:
  match sc:
    case 67174912: 5
    case 520225024: 6
    case _: rpc.arm_close(sc)

def rpc.arm_ids.at(n: Nat) -> U32:
  match n:
    case 0n: 1
    case 1n: 2
    case 2n: 3
    case 3n: 4
    case 4n: 5
    case 5n: 6
    case _: 7

def rpc.arm_ids.of(+ix: List<&2, Nat>, acc: List<&2, U32>) -> List<&2, U32>:
  match ix:
    case Nil{}: acc
    case i <> t: rpc.arm_ids.of(t, List.append(&2, U32, acc, [rpc.arm_ids.at(i)]))

def rpc.arm_ids() -> List<&2, U32>: rpc.arm_ids.of(List.range(7n), Nil{})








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

def entry.count_sz.of(+ps: List<&2, Param>, got: U32) -> U32:
  match ps:
    case Nil{}: got
    case _ <> t: entry.count_sz.of(t, U32.add(got, 1))

def entry.count_go(+nat: Bool, +ps: List<&2, Param>, got: U32) -> U32:
  match ps:
    case Nil{}: got
    case p <> t:
      entry.count_go(nat, t, U32.add(got, Bool.to_u32(Bool.not(Bool.xor((Param.is_alu(p)), (nat))))))

# PER PARAM -- every one, ALU or not (:32 emits one for all of them).
def entry.count_sz_of(ps: List<&2, Param>) -> U32: entry.count_sz.of(ps, 0)

def entry.count_off(ps: List<&2, Param>) -> U32: entry.count_go(False{}, ps, 0)

def entry.count_munmap(ps: List<&2, Param>) -> U32: entry.count_off(ps)





def ush(xs: List<&2, U32>, +sep: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ush(t, sep, U32.show(x) <> acc)








