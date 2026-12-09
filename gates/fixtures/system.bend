# gates/fixtures/system.bend -- the instrument moved out of `tinybendygrad/runtime/support/system.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/system.bend as P
import ./../../tinybendygrad/helpers.bend as H

def MAP_SHARED() -> U32: 1                         # 0x1  -- the same on both

def CAP_NO() -> U32: 0

def cap.locked_of(osx: U32) -> U32:
  Bool.pick(U32, U32.is_eq(osx, P.CAP_YES()), 0, 8192)

def cap.populate_of(osx: U32) -> U32:
  Bool.pick(U32, U32.is_eq(osx, P.CAP_YES()), 0, 32768)

def PAGE_4K() -> U32: 4096                         # 0x1000 -- the page-align refusals :339

def CALL_SYSTEM() -> U32: 4

def CALL_READ() -> U32: 12

def CALL_IOCTL() -> U32: 21

def CALL_CONNECT() -> U32: 27

def CALL_RESOLVE() -> U32: 32

def sys.call_name.go(n: Nat, +k: U32, ns: List<&2, String>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match ns:
        case Nil{}: got
        case _h <> t:
          +nxt = U32.add(at, 1)
          sys.call_name.go(m, k, t, nxt, Bool.pick(U32, U32.is_eq(nxt, k), nxt, got))

def Tr.args.go(n: Nat, +k: U32, cs: List<&2, P.Call>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case c <> t: Tr.args.go(m, k, t, P.Tr.put(c, k, acc))

def Tr.args(k: U32, +cs: List<&2, P.Call>) -> List<&2, U32>:
  Tr.args.go(List.length(&2, P.Call, cs), k, cs, Nil{})

def Tr.puts(+c: P.Call, k: U32, +acc: List<&2, String>) -> List<&2, String>:
  Bool.pick(List<&2, String>, U32.is_eq(P.Call.k(c), k),
    List.append(&2, String, acc, [P.Call.s(c)]), acc)

def Tr.strs.go(n: Nat, +k: U32, cs: List<&2, P.Call>, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case c <> t: Tr.strs.go(m, k, t, Tr.puts(c, k, acc))

def str_eq.go(a: List<&2, String>, b: List<&2, String>, bad: Bool) -> Bool:
  match a:
    case Nil{}: Bool.not(bad)
    case x <> t:
      match b:
        case Nil{}: False{}
        case y <> u: str_eq.go(t, u, Bool.or(bad, Bool.not(String.eq(x, y))))

def str_list_eq(+a: List<&2, String>, +b: List<&2, String>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, String, a)),
                     U32.from_nat(List.length(&2, String, b))), str_eq.go(a, b, False{}))

def head_u32(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{g}: g
    case None{}: 0

def mapflag_values() -> List<&2, U32>:
  [4096, 1, 2, 16, 1048576,
   cap.locked_of(P.CAP_YES()), cap.populate_of(P.CAP_YES()), 1024,
   1, 2, 3, 262144, 10]

def mapflag_values_linux() -> List<&2, U32>:
  [32, 1, 2, 16, 1048576,
   cap.locked_of(CAP_NO()), cap.populate_of(CAP_NO()), 1024,
   1, 2, 3, 262144, 10]

def mapflag_of.go(+v: U32, vs: List<&2, U32>, +at: U32) -> U32:
  match vs:
    case Nil{}: 4294967295
    case x <> t:
      +nxt = U32.add(at, 1)
      Bool.pick(U32, U32.is_eq(v, x), at, mapflag_of.go(v, t, nxt))

def vis.count_at(n: Nat, +v: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: vis.count_at(m, U32.add(v, 1), List.append(&2, U32, acc, [v]))

def sysfs.echo(+value: String, +path: String) -> String:
  String.concat(["sudo sh -c 'echo ", value, " > ", path, "'"])

def sysfs.read(+path: String, t: P.Tr) -> P.Tr: P.Tr.emit(CALL_READ(), 0, path, t)

def sysfs.again(+path: String, +value: String, expected: String, +needed: Bool, +t: P.Tr) -> P.Tr:
  Bool.pick(P.Tr, needed, P.Tr.fail((Bool.pick(P.Tr, needed, sysfs.read(path, (Bool.pick(P.Tr, needed, P.Tr.emit(CALL_SYSTEM(), 0, sysfs.echo(value, path), t), t))), (Bool.pick(P.Tr, needed, P.Tr.emit(CALL_SYSTEM(), 0, sysfs.echo(value, path), t), t))))), (Bool.pick(P.Tr, needed, sysfs.read(path, (Bool.pick(P.Tr, needed, P.Tr.emit(CALL_SYSTEM(), 0, sysfs.echo(value, path), t), t))), (Bool.pick(P.Tr, needed, P.Tr.emit(CALL_SYSTEM(), 0, sysfs.echo(value, path), t), t)))))

def sysfs.apply(+path: String, +value: String, expected: String, ok1: Bool, ok2: Bool,
                t: P.Tr) -> P.Tr:
  sysfs.again(path, value, expected, Bool.not(ok1), sysfs.read(path, t))

def alloc.huge(size: U32, +contiguous: Bool, pagesize: U32) -> U32:
  Bool.pick(U32, Bool.and(contiguous, U32.is_gt(size, pagesize)), 262144, 0)

def alloc.fixed(+vaddr: U32) -> U32: Bool.pick(U32, U32.is_zero(vaddr), 0, 16)

def alloc.flags(size: U32, contiguous: Bool, vaddr: U32, pagesize: U32) -> U32:
  U32.or(alloc.huge(size, contiguous, pagesize), alloc.fixed(vaddr))

def alloc.size(+size: U32, contiguous: Bool, pagesize: U32) -> U32:
  Bool.pick(U32, contiguous, H.round_up_u32(size, pagesize), size)

def sys.alloc_sysmem.put(+ok: Bool, +t: P.Tr) -> P.Tr:
  Bool.pick(P.Tr, ok, t, P.Tr.fail(t))

def sys.alloc_sysmem.go(size: U32, vaddr: U32, +contiguous: Bool, +pagesize: U32,
                        +ok: Bool, +t: P.Tr) -> P.Tr:
  sys.alloc_sysmem.put(ok, Bool.pick(P.Tr, ok, P.Tr.emit(P.CALL_MMAP(),
    U32.or(40993,
           alloc.flags(alloc.size(size, contiguous, pagesize), contiguous, vaddr, pagesize)),
    "", t), t))

def amd_ids() -> List<&2, U32>:
  [29857, 29877, 29772, 29824, 30032, 30033, 30096, 30112, 30120, 30128, 30131]

def nv_ids() -> List<&2, U32>:
  [8704, 9216, 9472, 9728, 9984, 10240, 11008, 11264, 11520, 12032]

def scan.term(device: U32, mask: U32, devlist: List<&2, U32>) -> Bool:
  List.contains(U32, U32.is_eq, devlist, U32.and(device, mask))

def scan.any.go(ms: List<&2, U32>, ls: List<&2, List<&2, U32>>, +device: U32, +hit: Bool) -> Bool:
  match ms:
    case Nil{}: hit
    case m <> t:
      match ls:
        case Nil{}: hit
        case l <> u: scan.any.go(t, u, device, Bool.or(hit, scan.term(device, m, l)))

def scan.keeps(vndr: U32, vendor: U32, device: U32, masks: List<&2, U32>,
               lists: List<&2, List<&2, U32>>) -> Bool:
  Bool.and(U32.is_eq(vndr, vendor), scan.any.go((masks), (lists), (device), False{}))

def HOST_HEADS() -> List<&2, String>: ["CPU", "PYTHON", "NPY"]

def Rcmd.of.go(+s: String, ns: List<&2, String>, +at: U32) -> U32:
  match ns:
    case Nil{}: 4294967295
    case h <> t:
      +nxt = U32.add(at, 1)
      Bool.pick(U32, String.eq(h, s), at, Rcmd.of.go(s, t, nxt))

def rpc.opts(os: List<&2, U32>, +t: P.Tr) -> P.Tr:
  match os:
    case Nil{}: t
    case o <> u: rpc.opts(u, P.Tr.emit(28, 65535, U32.show(o), t))

def MOCK_HEADS() -> List<&2, String>: ["MOCK"]

def cfgs.pick(+c: P.Cfg, +acc: List<&2, String>) -> List<&2, String>:
  match c:
    case P.Cfg{byte_addr, bus, dev, fn, value, size, is_write}:
      List.append(&2, String, acc, [String.concat([U32.show(byte_addr), "/",
        U32.show(bus), "/", U32.show(dev), "/", U32.show(fn), "/",
        U32.show(value), "/", U32.show(size), "/", Bool.show(is_write)])])

def cfgs.go(xs: List<&2, P.Cfg>, +acc: List<&2, String>) -> String:
  match xs:
    case Nil{}: String.join(acc, " ")
    case c <> t: cfgs.go(t, cfgs.pick(c, acc))
