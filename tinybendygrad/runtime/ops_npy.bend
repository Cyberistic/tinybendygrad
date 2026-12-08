#     device   -> self.device                                  device.py:396

import Base
import ../helpers.bend as H
import ../device.bend as D
import ../LAWS/spec.bend as S
import ./support/trace.bend as T

def CALL_SYNC() -> U32: 0
def CALL_MMAP() -> U32: 1
def CALL_MVIEW() -> U32: 2
def CALL_MVWRITE() -> U32: 3
def CALL_MUNMAP() -> U32: 4
def CALL_REFUSE() -> U32: 5

# which of the two refusals. `npy_refuse_n` counts them.
def REFUSE_ALLOC() -> U32: 0
def REFUSE_MAP() -> U32: 1

def ALLOC_HOST() -> U32: 1
def RUNTIME_NONE() -> U32: 0
# `[]` as it is WRITTEN, and `[Renderer]` as it is USED. device.py:396 is
def RENDERERS_PASSED() -> U32: 0
def RENDERERS_EFFECTIVE() -> U32: 1
# `self.arch` is None, and device.py:483 asks `if self.arch` -- so NO arch kwarg
def ARCH_KWARG() -> U32: 0

# `Compiled.host` (device.py:418) is "CPU" for any local peer group. Two tags
def HOST_CPU() -> U32: 1
def HOST_OTHER() -> U32: 2

def hcq() -> String: "CPU"

# the two refusal messages, `f"…{size}"` and `f"…{self.dev.device}"`.
def MSG_ALLOC_HEAD() -> String: "alloc size must be positive, getting "
def MSG_MAP_HEAD() -> String: "host memory is not on the node of "

def FMT_B() -> U32: 1


type Tr is Data:
  Tr{calls: List<&2, T.Call>, refused: Bool}

# interned arguments; `did`, `peer` and `host` are what device.py:397-398 and
type Npy is Data:
  Npy{dev: String, alloc: U32, runtime: U32, nrender: U32, sup_disk: Bool,
      sup_xfer: Bool, did: U32, peer: String, host: String, t: Tr}

# THE TRACE.

def Tr.of() -> Tr: Tr{Nil{}, False{}}

def Tr.calls(t: Tr) -> List<&2, T.Call>:
  match t:
    case Tr{calls, refused}: calls

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, refused}: refused

def Tr.ncalls(t: Tr) -> U32: U32.from_nat(List.length(&2, T.Call, Tr.calls(t)))

def Tr.emit.go(+refused: Bool, k: U32, arg: U32, +calls: List<&2, T.Call>) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{k, arg}])), refused}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, refused}: Tr.emit.go(refused, k, arg, calls)

# a refusal is recorded and is also the thing that truncates. `calls` and
def Tr.refuse.at(which: U32, t: Tr) -> Tr:
  match t:
    case Tr{+calls, +refused}:
      Tr{Bool.pick(List<&2, T.Call>, refused, calls,
                   List.append(&2, T.Call, calls, [T.Call{CALL_REFUSE(), which}])), True{}}

def Tr.refuse(which: U32, t: Tr) -> Tr: Tr.refuse.at(which, t)




def u32_list_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, a)),
                     U32.from_nat(List.length(&2, U32, b))), H.u32_list_eq(a, b))

def ush(xs: List<&2, U32>, +sep: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ush(t, sep, U32.show(x) <> acc)

def ustr(xs: List<&2, U32>) -> String: String.join(ush(xs, ",", Nil{}), ",")

def call_eq.go(a: List<&2, T.Call>, b: List<&2, T.Call>, bad: Bool) -> Bool:
  match a:
    case Nil{}: Bool.not(bad)
    case +x <> t:
      match b:
        case Nil{}: False{}
        case +y <> u: call_eq.go(t, u, Bool.or(bad, Bool.not(T.Tr.has.step.same2(T.Call.k(x), T.Call.k(y), T.Call.arg(x), T.Call.arg(y)))))

def call_list_eq(+a: List<&2, T.Call>, +b: List<&2, T.Call>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, T.Call, a)),
                     U32.from_nat(List.length(&2, T.Call, b))), call_eq.go(a, b, False{}))

# THE CONSTRUCTOR. ops_npy.py:4 as one def, and the five rows it answers.
def Npy.of(+dev: String) -> Npy:
  Npy{dev, ALLOC_HOST(), RUNTIME_NONE(), RENDERERS_EFFECTIVE(), False{}, False{},
      D.dev_id(dev), D.head(dev), D.host_name(D.head(dev), hcq()), Tr.of()}

def Npy.dev(x: Npy) -> String:
  match x:
    case Npy{dev, alloc, runtime, nrender, sup_disk, sup_xfer, did, peer, host, t}: dev

def Npy.alloc(x: Npy) -> U32:
  match x:
    case Npy{dev, alloc, runtime, nrender, sup_disk, sup_xfer, did, peer, host, t}: alloc

def Npy.runtime(x: Npy) -> U32:
  match x:
    case Npy{dev, alloc, runtime, nrender, sup_disk, sup_xfer, did, peer, host, t}: runtime

def Npy.nrender(x: Npy) -> U32:
  match x:
    case Npy{dev, alloc, runtime, nrender, sup_disk, sup_xfer, did, peer, host, t}: nrender

def Npy.sup_disk(x: Npy) -> Bool:
  match x:
    case Npy{dev, alloc, runtime, nrender, sup_disk, sup_xfer, did, peer, host, t}: sup_disk

def Npy.sup_xfer(x: Npy) -> Bool:
  match x:
    case Npy{dev, alloc, runtime, nrender, sup_disk, sup_xfer, did, peer, host, t}: sup_xfer

def Npy.did(x: Npy) -> U32:
  match x:
    case Npy{dev, alloc, runtime, nrender, sup_disk, sup_xfer, did, peer, host, t}: did

def Npy.peer(x: Npy) -> String:
  match x:
    case Npy{dev, alloc, runtime, nrender, sup_disk, sup_xfer, did, peer, host, t}: peer

def Npy.host(x: Npy) -> String:
  match x:
    case Npy{dev, alloc, runtime, nrender, sup_disk, sup_xfer, did, peer, host, t}: host

def Npy.tr(x: Npy) -> Tr:
  match x:
    case Npy{dev, alloc, runtime, nrender, sup_disk, sup_xfer, did, peer, host, t}: t

def Npy.at(x: Npy, t: Tr) -> Npy:
  match x:
    case Npy{dev, alloc, runtime, nrender, sup_disk, sup_xfer, did, peer, host, _}:
      Npy{dev, alloc, runtime, nrender, sup_disk, sup_xfer, did, peer, host, t}

# device.py:305 `super().__init__(dev, supports_copy_from_disk=False,
def npy.supports() -> List<&2, U32>: D.host_supports()

# device.py:316,:324,:329 `self._view(addr, n)`, i.e.
def npy.mview(size: U32, t: Tr) -> Tr: Tr.emit(CALL_MVIEW(), size, t)

# device.py:307 `mmap.mmap(-1, size, access=mmap.ACCESS_WRITE)`. THE RAW SIZE.
def npy.mmap(size: U32, t: Tr) -> Tr: Tr.emit(CALL_MMAP(), size, t)

# device.py:325 `self.dev.synchronize()` -- FIRST in BOTH directions, before
def npy.sync(t: Tr) -> Tr: Tr.emit(CALL_SYNC(), 0, t)

# device.py:315-316 `self.dev.synchronize()` then
def npy.copyin(+len: U32, t: Tr) -> Tr:
  Tr.emit(CALL_MVWRITE(), len, npy.mview(len, npy.sync(t)))

# device.py:324-318 `_copyout` is the same three calls in the same order with
def npy.copyout(+len: U32, t: Tr) -> Tr:
  Tr.emit(CALL_MVWRITE(), len, npy.mview(len, npy.sync(t)))

# device.py:270 `assert size > 0, f"alloc size must be positive, getting
type Sz is Data:
  Sz{size: U32, msg: String}

def npy.alloc_msg(size: U32) -> String: String.concat([MSG_ALLOC_HEAD(), U32.show(size)])

def Sz.size(s: Sz) -> U32:
  match s:
    case Sz{size, msg}: size

# device.py:311 `return BufferStorage(view.addr, meta, view)` -- THREE
def npy.alloc.go(+s: Sz, t: Tr) -> Tr: npy.mview(Sz.size(s), npy.mmap(Sz.size(s), t))

def npy.alloc.at(+size: U32, +t: Tr) -> Tr:
  Bool.pick(Tr, U32.is_gt(size, 0), npy.alloc.go(Sz{size, npy.alloc_msg(size)}, t),
            Tr.refuse(REFUSE_ALLOC(), t))

def npy.alloc(size: U32, t: Tr) -> Tr: npy.alloc.at(size, t)

# device.py:310-312 `_free` -- `if (remote:=getattr(self.dev,"remote",None)) is
def npy.free.at(+remote: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, remote, Tr.emit(CALL_MUNMAP(), 0, t), t)

def npy.free(remote: Bool, t: Tr) -> Tr: npy.free.at(remote, t)

# device.py:328-329 `_map` -- `if Device[buf.device].host != self.dev.host:
def MSG_MAP(dev: String) -> String: String.concat([MSG_MAP_HEAD(), dev])

def npy.map.at(+same: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, same, t, Tr.refuse(REFUSE_MAP(), t))

# `device.bend`'s `map_ok` IS the guard at device.py:328 (`host != host`), so
def npy.map(src_host: U32, dev_host: U32, t: Tr) -> Tr:
  npy.map.at(D.map_ok(src_host, dev_host), t)

def ALLOC_STORAGE_ARGS() -> U32: 3
def MAP_STORAGE_ARGS() -> U32: 1

# device.py:330 `def _offset(self, buf, size, offset): return buf + offset` --
def npy.offset(buf: U32, off: U32) -> U32: D.host_offset(buf, off)

# is the whole difference from `BNXTAllocator._alloc` (ops_rdma.py:27,40), whose
def npy.view_bytes(size: U32) -> U32: size

def page_bytes(size: U32) -> U32: H.round_up_u32(size, 4096)

