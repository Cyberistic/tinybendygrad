

# TODO(bloat) 360 DEFS AGAINST `system.py`'S 482 LINES AND 91, AND 176 OF THEM ARE
# ONE-LINE CONSTANT DEFS (`def MAP_FIXED() -> U32: 16`). MEASURED 2026-12-08 IN
# `wt/rtsup`: the zero-arg family is ioctl numbers, flags and errno, and the method
# that fits is the one `runtime/support/elf.bend` took in the same unit -- a flag is
# read by MATCHING the value that selects it, not by naming it in a def, and a
# family of numbers a gate states as its expectation belongs beside the gate
# (`gates/system-gate.bend` is 1,689 lines of rows that call ~60 of these by name,
# so the port and its instrument move TOGETHER or the rows stop compiling).
#    TODO(p3) runtime/support/system.py:103  symbol=system_paddrs  -- the u64 pagemap read.
import Base
import ../../helpers.bend as H

def MAP_FIXED() -> U32: 16                        # 0x10
def MAP_FIXED_NOREPLACE() -> U32: 1048576          # 0x100000
def MAP_NORESERVE() -> U32: 1024                   # 0x400  -- a LITERAL in Python too

def MAP_ANONYMOUS_OSX() -> U32: 4096                # 0x1000
def MAP_ANONYMOUS_LINUX() -> U32: 32               # 0x20
def MAP_SHARED() -> U32: 1                         # 0x1  -- the same on both
def MAP_PRIVATE() -> U32: 2                        # 0x2  -- the same on both
def PROT_READ() -> U32: 1                          # 0x1
def PROT_WRITE() -> U32: 2                         # 0x2
def PROT_RW() -> U32: 3                            # 0x3  -- PROT_READ|PROT_WRITE, :101/:263

def CAP_YES() -> U32: 1
def CAP_NO() -> U32: 0
def CAP_MMAP() -> U32: 1                           # `mmap.MAP_POPULATE` EXISTS
def CAP_GETATTR() -> U32: 2                        # the `getattr` default answered

def CAP_LOCKED_OSX() -> U32: 0
def CAP_LOCKED_LINUX() -> U32: 8192               # 0x2000
def CAP_POPULATE_OSX() -> U32: 0
def CAP_POPULATE_LINUX() -> U32: 32768             # 0x8000

def cap.locked_of(osx: U32) -> U32:
  Bool.pick(U32, U32.is_eq(osx, CAP_YES()), CAP_LOCKED_OSX(), CAP_LOCKED_LINUX())

def cap.populate_of(osx: U32) -> U32:
  Bool.pick(U32, U32.is_eq(osx, CAP_YES()), CAP_POPULATE_OSX(), CAP_POPULATE_LINUX())

def MAP_HUGETLB() -> U32: 262144                    # 0x40000
def MADV_DONTFORK() -> U32: 10                     # 0xa -- libc.MADV_DONTFORK

# --- the os open flags, :19/:211/:242/:256 ----------------------------------
def O_RDONLY() -> U32: 0
def O_WRONLY() -> U32: 1
def O_RDWR() -> U32: 2
def O_SYNC() -> U32: 128                           # 0x80
def O_CLOEXEC() -> U32: 16777216                   # 0x40000
def O_RDWR_SYNC_CLOEXEC() -> U32: 16777346         # 0x40002  -- os.O_RDWR|O_SYNC|O_CLOEXEC
def LOCK_EX() -> U32: 2
def LOCK_NB() -> U32: 4
def PCI_COMMAND() -> U32: 4
def PCI_STATUS() -> U32: 6
def PCI_BASE_ADDRESS_0() -> U32: 16                # 0x10
def PCI_PRIMARY_BUS() -> U32: 24                   # 0x18
def PCI_MEMORY_BASE() -> U32: 32                   # 0x20
def PCI_MEMORY_LIMIT() -> U32: 34                  # 0x22
def PCI_PREF_MEMORY_BASE() -> U32: 36              # 0x24
def PCI_PREF_MEMORY_LIMIT() -> U32: 38             # 0x26
def PCI_PREF_BASE_UPPER32() -> U32: 40             # 0x28
def PCI_PREF_LIMIT_UPPER32() -> U32: 44            # 0x2c
def PCI_COMMAND_IO() -> U32: 1
def PCI_COMMAND_MEMORY() -> U32: 2
def PCI_COMMAND_MASTER() -> U32: 4
def PCI_COMMAND_ALL() -> U32: 7                    # IO | MEMORY | MASTER, :151/:185
def PCI_EXT_CAP_ID_REBAR() -> U32: 21              # 0x15
def PCI_BASE_ADDRESS_SPACE() -> U32: 1
def PCI_BASE_ADDRESS_MEM_TYPE_64() -> U32: 4
def PCI_BASE_ADDRESS_MEM_PREFETCH() -> U32: 8

# --- the two iokit/vfio/atomic constants that are just numbers --------------
def VFIO_NOIOMMU_IOMMU() -> U32: 8
def VFIO_PCI_MSI_IRQ_INDEX() -> U32: 1
def ATOMIC_SEQ_CST() -> U32: 5                     # `__ATOMIC_SEQ_CST:=5`, :89
def PCI_CLASS_SHIFT() -> U32: 16                   # `>> 16`, :116/:122
def SMALL_BAR() -> U32: 268435456                  # (256 << 20), :300
def HUGE_LO() -> U32: 2097152                      # (2 << 20) -- the contiguous cap :99
def PAGESIZE_LINUX() -> U32: 4096                  # 0x1000 -- Linux mmap.PAGESIZE
def TWO_MB() -> U32: 2097152                       # 2 << 20  -- the 2MB align, :181/:315
def EIGHT_MB() -> U32: 8388608                     # 8 << 20  -- the ladder's threshold :315
def FOUR_KB() -> U32: 4096                         # 4 << 10  -- the ladder's floor :315
def PAGE_4K() -> U32: 4096                         # 0x1000 -- the page-align refusals :339
def IOMEM_SLOT() -> U32: 4096                      # 0x1000 -- the `(paddr, 0x1000)` pair

type Call is Data:
  Call{k: U32, arg: U32, s: String}

type Tr is Data:
  Tr{calls: List<&2, Call>, next: U32, reserved: List<&2, U32>,
     have_atomic: Bool, have_sys: Bool, refused: Bool}

type Ids is Data:
  Ids{n: U32, ids: List<&2, U32>}

# SIGNATURE, read out of `usb.py:137` by the oracle:
type Cfg is Data:
  Cfg{byte_addr: U32, bus: U32, dev: U32, fn: U32, value: U32, size: U32,
      is_write: Bool}

type Meta is Data:
  Meta{has_cpu_mapping: Bool, hMemory: U32}

# `PCIIfaceBase`, :295-355, only the four fields this file's own logic reads.
type Face is Data:
  Face{peer_group: String, vram_bar: U32, bar_size: U32, remote: Bool}

type CfgSp is Data:
  CfgSp{words: List<&2, U32>}

def CfgSp.maybe(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{g}: g
    case None{}: 0

def CfgSp.at(ws: List<&2, U32>, dword: U32) -> U32:
  CfgSp.maybe(List.get(&2, U32, ws, U32.to_nat(dword)))

def CfgSp.at32(s: CfgSp, dword: U32) -> U32:
  match s:
    case CfgSp{+words}: CfgSp.at(words, dword)

def CfgSp.of(ws: List<&2, U32>) -> CfgSp: CfgSp{ws}


def Tr.have_atomic(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, reserved, have_atomic, have_sys, refused}: have_atomic

def Tr.have_sys(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, reserved, have_atomic, have_sys, refused}: have_sys

def Tr.reserved(t: Tr) -> List<&2, U32>:
  match t:
    case Tr{calls, next, reserved, have_atomic, have_sys, refused}: reserved

def Tr.fail(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, reserved, have_atomic, have_sys, refused}:
      Tr{calls, next, reserved, have_atomic, have_sys, True{}}

def Tr.set_atomic(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, reserved, have_atomic, have_sys, refused}:
      Tr{calls, next, reserved, True{}, have_sys, refused}

def Tr.set_sys(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, reserved, have_atomic, have_sys, refused}:
      Tr{calls, next, reserved, have_atomic, True{}, refused}

def Tr.here(t: Tr) -> U32: match t: case Tr{_, next, _, _, _, _}: next

def Tr.emit.go(+refused: Bool, k: U32, arg: U32, s: String,
               +calls: List<&2, Call>, +next: U32, reserved: List<&2, U32>,
               have_atomic: Bool, have_sys: Bool) -> Tr:
  Tr{Bool.pick(List<&2, Call>, refused, calls,
               List.append(&2, Call, calls, [Call{k, arg, s}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)),
     reserved, have_atomic, have_sys, refused}

def Tr.emit(k: U32, arg: U32, s: String, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, reserved, have_atomic, have_sys, refused}:
      Tr.emit.go(refused, k, arg, s, calls, next, reserved, have_atomic, have_sys)

def Tr.emit.stop(k: U32, arg: U32, s: String, t: Tr) -> Tr:
  Tr.fail(Tr.emit(k, arg, s, t))


def CALL_OPEN() -> U32: 0
def CALL_CLOSE() -> U32: 1
def CALL_MMAP() -> U32: 2
def CALL_MUNMAP() -> U32: 3
def CALL_SYSTEM() -> U32: 4
def CALL_MLOCK() -> U32: 5
def CALL_FLOCK() -> U32: 6
def CALL_UMASK() -> U32: 7
def CALL_READLINK() -> U32: 8
def CALL_EXISTS() -> U32: 9
def CALL_LISTDIR() -> U32: 10
def CALL_SEEK() -> U32: 11
def CALL_READ() -> U32: 12
def CALL_WRITE() -> U32: 13
def CALL_EVENTFD() -> U32: 14
def CALL_SELECT_REGISTER() -> U32: 15
def CALL_MLOCK_OK() -> U32: 16
def CALL_MADVISE() -> U32: 17
def CALL_CDLL() -> U32: 18
def CALL_FENCE() -> U32: 19
def CALL_POLL() -> U32: 20
def CALL_IOCTL() -> U32: 21
def CALL_VFIO_CHECK_EXT() -> U32: 22
def CALL_VFIO_SET_CONTAINER() -> U32: 23
def CALL_VFIO_SET_IOMMU() -> U32: 24
def CALL_VFIO_GET_DEVICE_FD() -> U32: 25
def CALL_VFIO_SET_IRQS() -> U32: 26
def CALL_CONNECT() -> U32: 27
def CALL_SETSOCKOPT() -> U32: 28
def CALL_SEND() -> U32: 29
def CALL_RECV() -> U32: 30
def CALL_POLLER() -> U32: 31
def CALL_RESOLVE() -> U32: 32
def CALL_NCALLS() -> U32: 33

def sys.call_names() -> List<&2, String>:
  ["open", "close", "mmap", "munmap", "system", "mlock", "flock", "umask",
   "readlink", "exists", "listdir", "seek", "read", "write", "eventfd",
   "select.register", "mlock.ok", "madvise", "cdll", "fence", "poll",
   "ioctl", "vfio.check_extension", "vfio.set_container", "vfio.set_iommu",
   "vfio.get_device_fd", "vfio.set_irqs", "connect", "setsockopt", "send",
   "recv", "poller", "resolve", "ncalls"]

def sys.call_name.put(k: U32, +at: U32, got: U32) -> U32:
  Bool.pick(U32, U32.is_eq(at, k), at, got)

def sys.call_name.go(n: Nat, +k: U32, ns: List<&2, String>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match ns:
        case Nil{}: got
        case _h <> t:
          +nxt = U32.add(at, 1)
          sys.call_name.go(m, k, t, nxt, sys.call_name.put(k, nxt, got))

def sys.call_name.maybe(m: Maybe<&2, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "?"

def sys.call_name.at(ns: List<&2, String>, i: U32) -> String:
  sys.call_name.maybe(List.get(&2, String, ns, U32.to_nat(i)))

def Call.k(c: Call) -> U32:
  match c:
    case Call{k, arg, s}: k

def Call.arg(c: Call) -> U32:
  match c:
    case Call{k, arg, s}: arg

def Call.s(c: Call) -> String:
  match c:
    case Call{k, arg, s}: s

def Tr.put(+c: Call, k: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, U32.is_eq(Call.k(c), k),
    List.append(&2, U32, acc, [Call.arg(c)]), acc)

def Tr.args.go(n: Nat, +k: U32, cs: List<&2, Call>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case c <> t: Tr.args.go(m, k, t, Tr.put(c, k, acc))

def Tr.args(k: U32, +cs: List<&2, Call>) -> List<&2, U32>:
  Tr.args.go(List.length(&2, Call, cs), k, cs, Nil{})

def Tr.puts(+c: Call, k: U32, +acc: List<&2, String>) -> List<&2, String>:
  Bool.pick(List<&2, String>, U32.is_eq(Call.k(c), k),
    List.append(&2, String, acc, [Call.s(c)]), acc)

def Tr.strs.go(n: Nat, +k: U32, cs: List<&2, Call>, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case c <> t: Tr.strs.go(m, k, t, Tr.puts(c, k, acc))

def Tr.count.go(n: Nat, +k: U32, cs: List<&2, Call>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match cs:
        case Nil{}: got
        case c <> t: Tr.count.go(m, k, t, U32.add(got, Bool.to_u32(U32.is_eq(Call.k(c), k))))

def Tr.same(k1: U32, k2: U32, a1: U32, a2: U32, s1: String, s2: String) -> Bool:
  Bool.and(Bool.and(U32.is_eq(k1, k2), U32.is_eq(a1, a2)), String.eq(s1, s2))

def Tr.step.pick(+at: Nat, same: Bool) -> Nat:
  Bool.pick(Nat, same, Nat.add(at, 1n), at)

def Tr.step.at(+c: Call, +want: Call, +at: Nat) -> Nat:
  Tr.step.pick(at, Tr.same(Call.k(c), Call.k(want), Call.arg(c), Call.arg(want),
                           Call.s(c), Call.s(want)))

def Tr.step(m: Maybe<&2, Call>, +c: Call, at: Nat) -> Nat:
  match m:
    case None{}: at
    case Some{+want}: Tr.step.at(c, want, at)

def Tr.has.go(n: Nat, +patlen: Nat, cs: List<&2, Call>, +pat: List<&2, Call>, +at: Nat) -> Bool:
  match n:
    case 0n: Nat.is_eq(at, patlen)
    case 1n+m:
      match cs:
        case Nil{}: Nat.is_eq(at, patlen)
        case c <> t: Tr.has.go(m, patlen, t, pat, Tr.step(List.get(&2, Call, pat, at), c, at))

def u32_list_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool: H.u32_list_eq(a, b)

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


def ush.go(xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t: ush.go(t, List.append(&2, String, acc, [U32.show(x)]))

def ush(xs: List<&2, U32>) -> List<&2, String>: ush.go(xs, Nil{})

def head_u32(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{g}: g
    case None{}: 0

def hx.digit.pick(+v: U32, dec: Bool) -> String:
  Bool.pick(String, dec, String.from_list([Char.from_u32(U32.add(48, v))]),
    String.from_list([Char.from_u32(U32.add(87, v))]))

def hx.digit(+v: U32) -> String: hx.digit.pick(v, U32.is_lt(v, 10))

def hx.d2.pick(+hi: U32, +lo: U32) -> String:
  String.concat([hx.digit(hi), hx.digit(lo)])

def hx.d2(+v: U32) -> String: hx.d2.pick(U32.shrn(v, 4n), U32.and(v, 15))

def hx.d4.pick(+a: U32, +b: U32, +c: U32, +d: U32) -> String:
  String.concat([hx.digit(a), hx.digit(b), hx.digit(c), hx.digit(d)])

def hx.d4(+v: U32) -> String:
  hx.d4.pick(U32.shrn(v, 12n), U32.and(U32.shrn(v, 8n), 15),
             U32.and(U32.shrn(v, 4n), 15), U32.and(v, 15))

def hx.width.p1(+a: Bool, +b: Bool, +c: Bool) -> U32:
  Bool.pick(U32, a, 1, Bool.pick(U32, b, 2, Bool.pick(U32, c, 3, 4)))

def hx.width(+v: U32) -> U32: hx.width.p1(U32.is_lt(v, 16), U32.is_lt(v, 256), U32.is_lt(v, 4096))

def hx.q.pick(+s: String, n: U32) -> String: String.drop(s, U32.to_nat(n))

def hx.q(+v: U32) -> String: hx.q.pick(hx.d4(v), U32.sub(4, hx.width(v)))

# TODO(p3) runtime/support/system.py:52 -- `socket.inet_aton(ip)`.

def gid.PREFIX_HEX() -> String: "00000000000000000000ffff"
def gid.of.p2(+hi: U32, +lo: U32) -> String:
  String.concat([gid.PREFIX_HEX(), hx.d4(hi), hx.d4(lo)])

def mapflag_names() -> List<&2, String>:
  ["MAP_ANONYMOUS", "MAP_SHARED", "MAP_PRIVATE", "MAP_FIXED",
   "MAP_FIXED_NOREPLACE", "MAP_LOCKED", "MAP_POPULATE", "MAP_NORESERVE",
   "PROT_READ", "PROT_WRITE", "PROT_RW", "MAP_HUGETLB", "MADV_DONTFORK"]

def mapflag_values() -> List<&2, U32>:
  [MAP_ANONYMOUS_OSX(), 1, 2, 16, 1048576,
   cap.locked_of(CAP_YES()), cap.populate_of(CAP_YES()), 1024,
   1, 2, 3, 262144, 10]

def mapflag_values_linux() -> List<&2, U32>:
  [MAP_ANONYMOUS_LINUX(), 1, 2, 16, 1048576,
   cap.locked_of(CAP_NO()), cap.populate_of(CAP_NO()), 1024,
   1, 2, 3, 262144, 10]

def mapflag_missing() -> U32: 4294967295

def mapflag_of.go(+v: U32, vs: List<&2, U32>, +at: U32) -> U32:
  match vs:
    case Nil{}: mapflag_missing()
    case x <> t:
      +nxt = U32.add(at, 1)
      Bool.pick(U32, U32.is_eq(v, x), at, mapflag_of.go(v, t, nxt))

def mapflag_name.maybe(m: Maybe<&2, String>) -> String:
  match m:
    case Some{g}: g
    case None{}: "?"

def mapflag_name.at(ns: List<&2, String>, i: U32) -> String:
  mapflag_name.maybe(List.get(&2, String, ns, U32.to_nat(i)))

def mapflag_name.pick(+i: U32) -> String:
  Bool.pick(String, U32.is_ge(i, U32.from_nat(List.length(&2, String, mapflag_names()))),
    "?", mapflag_name.at(mapflag_names(), i))

def vis.count.pick(lo: U32, +hi: U32, empty: Bool) -> U32:
  Bool.pick(U32, empty, 0, U32.add(U32.sub(hi, lo), 1))

def vis.count(+lo: U32, +hi: U32) -> U32: vis.count.pick(lo, hi, U32.is_le(hi, lo))

def vis.count_at(n: Nat, +v: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: vis.count_at(m, U32.add(v, 1), List.append(&2, U32, acc, [v]))

def vis.range.go(n: Nat, +lo: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  vis.count_at(n, lo, acc)

def vis.range(+lo: U32, hi: U32) -> List<&2, U32>:
  vis.range.go(U32.to_nat(vis.count(lo, hi)), lo, Nil{})

type Ids2 is Data:
  Ids2{n: U32, ids: List<&2, U32>}

def Ids2.counted(+xs: List<&2, U32>, n: U32) -> Ids2: Ids2{n, xs}

def Ids2.of(+xs: List<&2, U32>) -> Ids2:
  Ids2.counted(xs, U32.from_nat(List.length(&2, U32, xs)))

def Ids2.ids(i: Ids2) -> List<&2, U32>:
  match i:
    case Ids2{n, ids}: ids

def Ids2.n(i: Ids2) -> U32:
  match i:
    case Ids2{n, ids}: n

def face.select(n: U32, +i: Ids2) -> U32:
  Bool.pick(U32, U32.is_eq(Ids2.n(i), 0), n, Ids2.n(i))

def face.one_in(x: U32, ndev: U32) -> Bool: U32.is_lt(x, ndev)

def face.all_in.go(+xs: List<&2, U32>, +ndev: U32, +bad: Bool) -> Bool:
  match xs:
    case Nil{}: Bool.not(bad)
    case x <> t: face.all_in.go(t, ndev, Bool.or(bad, Bool.not(face.one_in(x, ndev))))

def face.all_in(xs: List<&2, U32>, ndev: U32) -> Bool: face.all_in.go(xs, ndev, False{})

def vis.is_range(dash_at: U32) -> Bool: U32.is_ne(dash_at, 0)


def LIB_NONE() -> U32: 0
def LIB_ATOMIC() -> U32: 1
def LIB_SYS() -> U32: 2

def cap.barrier_lib.p2(+osx: U32, have_atomic: Bool, +have_sys: Bool) -> U32:
  Bool.pick(U32, U32.is_eq(osx, CAP_YES()),
    Bool.pick(U32, have_sys, LIB_SYS(), LIB_NONE()),
    Bool.pick(U32, have_atomic, LIB_ATOMIC(), LIB_NONE()))

def sysfs.echo(+value: String, +path: String) -> String:
  String.concat(["sudo sh -c 'echo ", value, " > ", path, "'"])

def sysfs.want(+expected: String, +value: String) -> String:
  Bool.pick(String, String.is_empty(expected), value, expected)

def sysfs.read(+path: String, t: Tr) -> Tr: Tr.emit(CALL_READ(), O_RDONLY(), path, t)

def sysfs.raise(needed: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, needed, Tr.fail(t), t)

def sysfs.wrote(+path: String, +value: String, expected: String, +needed: Bool, +t: Tr) -> Tr:
  sysfs.raise(needed, Bool.pick(Tr, needed, sysfs.read(path, t), t))

def sysfs.again(+path: String, +value: String, expected: String, +needed: Bool, +t: Tr) -> Tr:
  sysfs.wrote(path, value, expected, needed,
    Bool.pick(Tr, needed, Tr.emit(CALL_SYSTEM(), 0, sysfs.echo(value, path), t), t))

def sysfs.apply(+path: String, +value: String, expected: String, ok1: Bool, ok2: Bool,
                t: Tr) -> Tr:
  sysfs.again(path, value, expected, Bool.not(ok1), sysfs.read(path, t))

# system.py:75 -- "cached, runs only once per range. used to not collide with

def PAGEMAP_SYSFS() -> String: "/proc/sys/vm/compact_unevictable_allowed"
def PAGEMAP_VALUE() -> String: "0"
def PAGEMAP_PATH() -> String: "/proc/self/pagemap"

def VA_FLAGS_OSX() -> U32: 1053698
def VA_FLAGS_LINUX() -> U32: 1049634

def VA_FLAGS(osx: U32) -> U32: Bool.pick(U32, U32.is_eq(osx, CAP_YES()), VA_FLAGS_OSX(), VA_FLAGS_LINUX())

def sys.reserve_va.add(va_start: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, reserved, have_atomic, have_sys, refused}:
      Tr{calls, next, List.append(&2, U32, reserved, [va_start]), have_atomic, have_sys, refused}

def sys.reserve_va.take(va_start: U32, va_size: U32, osx: U32, t: Tr) -> Tr:
  sys.reserve_va.add(va_start, Tr.emit(CALL_MMAP(), VA_FLAGS(osx), "", t))

def sys.reserve_va.put(va_start: U32, va_size: U32, osx: U32, seen: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, seen, t, sys.reserve_va.take(va_start, va_size, osx, t))

def MMAP_BASE_LINUX() -> U32: 40993                 # 0xa021 = SHARED|ANON|POPULATE|LOCKED

def ALLOC_HUGE_VADDRNZ() -> U32: 303153
def ALLOC_PLAIN_VADDRNZ() -> U32: 41009

# `flags`, split so the gate can ask each term.
def alloc.huge(size: U32, +contiguous: Bool, pagesize: U32) -> U32:
  Bool.pick(U32, Bool.and(contiguous, U32.is_gt(size, pagesize)), MAP_HUGETLB(), 0)

def alloc.fixed(+vaddr: U32) -> U32: Bool.pick(U32, U32.is_zero(vaddr), 0, MAP_FIXED())

def alloc.flags(size: U32, contiguous: Bool, vaddr: U32, pagesize: U32) -> U32:
  U32.or(alloc.huge(size, contiguous, pagesize), alloc.fixed(vaddr))

# `size'` -- the walrus. It rounds ONLY when `contiguous`.
def alloc.size.pick(+rounded: U32, +contiguous: Bool, +size: U32) -> U32:
  Bool.pick(U32, contiguous, rounded, size)

def alloc.size(+size: U32, contiguous: Bool, pagesize: U32) -> U32:
  alloc.size.pick(H.round_up_u32(size, pagesize), contiguous, size)

# :99 the assert, which is a REFUSAL and so a truncation.
def alloc.ok(size: U32, contiguous: Bool) -> Bool:
  Bool.or(Bool.not(contiguous), U32.is_le(size, HUGE_LO()))

def sys.alloc_sysmem.put(+ok: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, ok, t, Tr.fail(t))

def sys.alloc_sysmem.go(size: U32, vaddr: U32, +contiguous: Bool, +pagesize: U32,
                        +ok: Bool, +t: Tr) -> Tr:
  sys.alloc_sysmem.put(ok, Bool.pick(Tr, ok, Tr.emit(CALL_MMAP(),
    U32.or(MMAP_BASE_LINUX(),
           alloc.flags(alloc.size(size, contiguous, pagesize), contiguous, vaddr, pagesize)),
    "", t), t))

def AMD_VENDOR() -> U32: 4098                       # 0x1002
def NV_VENDOR() -> U32: 4318                        # 0x10de
def AMD_MASK() -> U32: 65535                        # 0xffff
def NV_MASK() -> U32: 65280                         # 0xff00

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

def scan.any(device: U32, masks: List<&2, U32>, lists: List<&2, List<&2, U32>>) -> Bool:
  scan.any.go(masks, lists, device, False{})

def scan.keeps(vndr: U32, vendor: U32, device: U32, masks: List<&2, U32>,
               lists: List<&2, List<&2, U32>>) -> Bool:
  Bool.and(U32.is_eq(vndr, vendor), scan.any(device, masks, lists))

def scan.cap_id(hdr: U32) -> U32: U32.and(hdr, 255)
def scan.cap_next(hdr: U32) -> U32: U32.and(hdr, 255)

def pci.read_prop(lo: U32, hi: U32) -> U32: lo

# signature, MEASURED out of `usb.py:137`:

def BAR_LOOP_BOUND() -> U32: 24
def BAR_OFF_STEP32() -> U32: 4
def BAR_OFF_STEP64() -> U32: 8
def CAP_PTR_START() -> U32: 256                   # 0x100
def REBAR_CTRL_OFF() -> U32: 4                    # cap_ptr + 0x04
def REBAR_CTRL_MASK() -> U32: 4294959359          # ~0x1F00 as a u32 == 0xffffe0ff
def REBAR_SHIFT() -> U32: 8
def LO_MASK() -> U32: 4294967280                  # 0xfffffff0
def NOT_F() -> U32: 4294967295                     # ~0xf, the 32-bit form
def MEM_BASE_USB() -> U32: 268435456              # 0x10000000
def PREF_BASE_HI() -> U32: 8                      # (32 << 30) >> 32
def PREF_BASE_LO() -> U32: 0                      # (32 << 30) & 0xffffffff
def GPU_BUS() -> U32: 4
def U32MAX() -> U32: 4294967295
def U16MAX() -> U32: 65535

def Cfg.of(byte_addr: U32, bus: U32, dev: U32, fn: U32, value: U32, size: U32) -> Cfg:
  Cfg{byte_addr, bus, dev, fn, value, size, True{}}

def Cfg.rd(byte_addr: U32, bus: U32, dev: U32, fn: U32, size: U32) -> Cfg:
  Cfg{byte_addr, bus, dev, fn, 0, size, False{}}

def Cfg.byte_addr(c: Cfg) -> U32:
  match c:
    case Cfg{byte_addr, bus, dev, fn, value, size, is_write}: byte_addr

def Cfg.bus(c: Cfg) -> U32:
  match c:
    case Cfg{byte_addr, bus, dev, fn, value, size, is_write}: bus

def Cfg.dev(c: Cfg) -> U32:
  match c:
    case Cfg{byte_addr, bus, dev, fn, value, size, is_write}: dev

def Cfg.fn(c: Cfg) -> U32:
  match c:
    case Cfg{byte_addr, bus, dev, fn, value, size, is_write}: fn

def Cfg.value(c: Cfg) -> U32:
  match c:
    case Cfg{byte_addr, bus, dev, fn, value, size, is_write}: value

def Cfg.size(c: Cfg) -> U32:
  match c:
    case Cfg{byte_addr, bus, dev, fn, value, size, is_write}: size

def Cfg.is_write(c: Cfg) -> Bool:
  match c:
    case Cfg{byte_addr, bus, dev, fn, value, size, is_write}: is_write

# system.py:150 -- "All 3 values must be written at the same time". THREE FIELDS
def bars.buses.pick(+bus1: U32, +gpu: U32) -> U32: U32.or(U32.shln(bus1, 8n), U32.shln(gpu, 16n))

def bars.buses(bus: U32, gpu_bus: U32) -> U32: bars.buses.pick(U32.add(bus, 1), gpu_bus)

# `(mem_base >> 16) & 0xffff` -- the 32-bit BAR window's low half, in 64 KiB units.
def bars.mem_base16(mem_base: U32) -> U32: U32.and(U32.shrn(mem_base, 16n), U16MAX())

def bars.pref_base16(+hi: U32, +lo: U32) -> U32: U32.and(U32.shrn(lo, 16n), U16MAX())

def bars.pref_base_hi(+hi: U32, +lo: U32) -> U32: hi

def bars.put8(xs: List<&2, Cfg>, c: Cfg) -> List<&2, Cfg>:
  List.append(&2, Cfg, xs, [c])

def bars.writes.cmd(+bus: U32, +xs: List<&2, Cfg>) -> List<&2, Cfg>:
  bars.put8(xs, Cfg.of(PCI_COMMAND(), bus, 0, 0, PCI_COMMAND_ALL(), 1))

def bars.writes.of(+bus: U32, +gpu_bus: U32, +acc: List<&2, Cfg>) -> List<&2, Cfg>:
  bars.writes.cmd(bus,
    bars.put8(bars.put8(bars.put8(bars.put8(bars.put8(bars.put8(
      bars.put8(acc,
        Cfg.of(PCI_PRIMARY_BUS(), bus, 0, 0, bars.buses(bus, gpu_bus), 4)),
        Cfg.of(PCI_MEMORY_BASE(), bus, 0, 0, bars.mem_base16(MEM_BASE_USB()), 2)),
        Cfg.of(PCI_MEMORY_LIMIT(), bus, 0, 0, U16MAX(), 2)),
        Cfg.of(PCI_PREF_MEMORY_BASE(), bus, 0, 0,
               bars.pref_base16(PREF_BASE_HI(), PREF_BASE_LO()), 2)),
        Cfg.of(PCI_PREF_MEMORY_LIMIT(), bus, 0, 0, U16MAX(), 2)),
        Cfg.of(PCI_PREF_BASE_UPPER32(), bus, 0, 0,
               bars.pref_base_hi(PREF_BASE_HI(), PREF_BASE_LO()), 4)),
        Cfg.of(PCI_PREF_LIMIT_UPPER32(), bus, 0, 0, U32MAX(), 4)))

def hx.bitlen.go(n: Nat, +v: U32, +w: U32) -> U32:
  match n:
    case 0n: w
    case 1n+m: hx.bitlen.go(m, U32.shrn(v, 1n),
      Bool.pick(U32, U32.is_zero(v), w, U32.add(w, 1)))

def hx.bitlen(v: U32) -> U32: hx.bitlen.go(32n, v, 0)

def bars.rebar.pick(+cleared: U32, +sized: U32) -> U32: U32.or(cleared, sized)

def bars.rebar_size(cap: U32) -> U32:
  U32.shln(U32.sub(hx.bitlen(U32.shrn(cap, 4n)), 1), 8n)

def bars.bar_mem.pick(+hit: Bool) -> U32: Bool.pick(U32, hit, 1, 0)

def bars.bar_64(cfg: U32) -> U32: U32.and(cfg, PCI_BASE_ADDRESS_MEM_TYPE_64())

def bars.step.pick(+bar_off: U32, step: U32) -> U32: U32.add(bar_off, step)

def PCI_ROOT() -> String: "/sys/bus/pci/devices/"
def VFIO_MODULE() -> String: "/sys/module/vfio"
def VFIO_NOIOMMU_PARAM() -> String: "/sys/module/vfio/parameters/enable_unsafe_noiommu_mode"
def VFIO_DEV() -> String: "/dev/vfio/vfio"
def VFIO_NOIOMMU() -> String: "/dev/vfio/noiommu-"
def DRIVERS_PROBE() -> String: "/sys/bus/pci/drivers_probe"

def pci.path(+pcibus: String, +tail: String) -> String:
  String.concat([PCI_ROOT(), pcibus, "/", tail])

def pci.tails() -> List<&2, String>:
  ["enable", "driver", "driver/unbind", "driver_override", "config", "iommu_group",
   "resource", "resource", "resource", "reset"]

def pci.tail.at(m: Maybe<&2, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "?"

def pci.tail(i: U32) -> String: pci.tail.at(List.get(&2, String, pci.tails(), U32.to_nat(i)))

def pci.bus_len(+pcibus: String) -> U32:
  U32.from_nat(List.length(&2, Char, String.to_list(pcibus)))

def pci.bus_trim.pick(+pcibus: String, n: U32) -> String: String.take(pcibus, U32.to_nat(n))

def pci.bus_trim(+pcibus: String) -> String: pci.bus_trim.pick(pcibus, U32.sub(pci.bus_len(pcibus), 1))

def pci.sib_path(+pcibus: String, fn: U32) -> String:
  String.concat([PCI_ROOT(), pci.bus_trim(pcibus), U32.show(fn), "/remove"])

def SIB_LO() -> U32: 1
def SIB_HI() -> U32: 8
def sib.n() -> U32: U32.sub(SIB_HI(), SIB_LO())

def pci.flags_enable() -> U32: O_RDWR()
def pci.flags_unbind() -> U32: O_WRONLY()
def pci.flags_override() -> U32: O_WRONLY()
def pci.flags_probe() -> U32: O_WRONLY()
def pci.flags_config() -> U32: O_RDWR_SYNC_CLOEXEC()
def sib.walk(n: Nat, +fn: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: sib.walk(m, U32.add(fn, 1), List.append(&2, U32, acc, [fn]))

def sib.build_paths(fs: List<&2, U32>, +pcibus: String, +acc: List<&2, String>) -> List<&2, String>:
  match fs:
    case Nil{}: acc
    case f <> t:
      sib.build_paths(t, pcibus, List.append(&2, String, acc, [pci.sib_path(pcibus, f)]))

def sib.paths(+pcibus: String) -> List<&2, String>:
  sib.build_paths(sib.walk(U32.to_nat(sib.n()), SIB_LO(), Nil{}), pcibus, Nil{})

def pci.probe.sibs.go(ps: List<&2, String>, +t: Tr) -> Tr:
  match ps:
    case Nil{}: t
    case p <> u: pci.probe.sibs.go(u, Tr.emit(CALL_WRITE(), pci.flags_unbind(), p, t))

def pci.probe.sibs(+pcibus: String, +t: Tr) -> Tr: pci.probe.sibs.go(sib.paths(pcibus), t)

def pci.probe.enable_write(+pcibus: String, +t: Tr) -> Tr:
  Tr.emit(CALL_WRITE(), pci.flags_enable(), pci.path(pcibus, pci.tail(0)), t)

def pci.probe.vfio(+pcibus: String, +t: Tr) -> Tr:
  Tr.emit(CALL_WRITE(), pci.flags_override(), pci.path(pcibus, pci.tail(3)), t)

# system.py:226 -- "remove sibling functions of the gpu, if any". A PCI DEVICE
def pci.probe.config(+pcibus: String, +t: Tr) -> Tr:
  Tr.emit(CALL_OPEN(), pci.flags_config(), pci.path(pcibus, pci.tail(4)), t)

def pci.probe.arm(use_vfio: Bool, +plain: Tr, +vfi: Tr) -> Tr:
  Bool.pick(Tr, use_vfio, vfi, plain)

def pci.probe.unbound(+pcibus: String, use_vfio: Bool, +bound: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, bound, Tr.fail(t),
    pci.probe.config(pcibus, pci.probe.arm(use_vfio,
      pci.probe.enable_write(pcibus, t), pci.probe.vfio(pcibus, t))))

def pci.probe.drv2(+pcibus: String, +bound: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, bound, t,
    Tr.emit(CALL_WRITE(), pci.flags_unbind(), pci.path(pcibus, pci.tail(2)), t))

def pci.probe.drv1(+pcibus: String, +t: Tr) -> Tr:
  Tr.emit(CALL_EXISTS(), 0, pci.path(pcibus, pci.tail(1)), t)

def pci.probe.enable(+pcibus: String, +t: Tr) -> Tr:
  Tr.emit(CALL_OPEN(), pci.flags_enable(), pci.path(pcibus, pci.tail(0)), t)

def BAR_INFO_DELTA() -> U32: 1

def SMALL_BAR_SIZE() -> U32: 268435456

def MAP_BAR_FLAGS_OSX() -> U32: 1
def MAP_BAR_FLAGS_FIXED() -> U32: 17

def pci.map_flags.pick(+addr: U32) -> U32: Bool.pick(U32, U32.is_zero(addr), MAP_BAR_FLAGS_OSX(), MAP_BAR_FLAGS_FIXED())

def pci.map_size.pick(+want: U32, +size: U32) -> U32: Bool.pick(U32, U32.is_zero(size), want, size)

def Meta.of(+has_cpu_mapping: Bool, +hMemory: U32) -> Meta: Meta{has_cpu_mapping, hMemory}

def KIND_PCI() -> U32: 0
def KIND_USB() -> U32: 1
def KIND_REMOTE() -> U32: 2

def face.peer_group_fallback.p2(+kind: U32) -> String:
  Bool.pick(String, U32.is_eq(kind, KIND_USB()), "USBPCIDevice",
    Bool.pick(String, U32.is_eq(kind, KIND_REMOTE()), "RemotePCIDevice", "PCIDevice"))

def face.peer_group_fallback(kind: U32) -> String: face.peer_group_fallback.p2(kind)

def face.peer_group_usb(+pcibus: String) -> String:
  String.concat(["USBPCIDevice_", pcibus])

def face.peer_group_remote(+host: String, port: U32) -> String:
  String.concat(["remote:", host, ":", U32.show(port)])

# the whole of :297 over the three kinds.
def face.peer_group.p2(+kind: U32, +pcibus: String, +host: String, port: U32) -> String:
  Bool.pick(String, U32.is_eq(kind, KIND_USB()), face.peer_group_usb(pcibus),
    Bool.pick(String, U32.is_eq(kind, KIND_REMOTE()), face.peer_group_remote(host, port),
      face.peer_group_fallback(kind)))

def face.use_sysmem.pick(+host: Bool, +rest: Bool) -> Bool: Bool.or(host, rest)

def face.use_sysmem.p2(+cpu_access: Bool, +small: Bool, +force: Bool) -> Bool:
  Bool.and(cpu_access, Bool.and(small, Bool.not(force)))

def face.devmem_align.pick(+big: Bool, +amt: U32) -> U32: Bool.pick(U32, big, TWO_MB(), amt)

def face.devmem_align(+size: U32) -> U32:
  face.devmem_align.pick(U32.is_ge(size, EIGHT_MB()), FOUR_KB())

# system.py:320 -- "Align size to huge pages for large allocations, otherwise the
def face.align.pick(+sysmem_align: U32, +dev_align: U32, +sysmem: Bool) -> U32:
  Bool.pick(U32, sysmem, sysmem_align, dev_align)

def face.align(size: U32, sysmem: Bool, pagesize: U32) -> U32:
  face.align.pick(pagesize, face.devmem_align(size), sysmem)

def HOST_HEADS() -> List<&2, String>: ["CPU", "PYTHON", "NPY"]

def AMD_VA_BASE_HI() -> U32: 256
def AMD_VA_BASE_LO() -> U32: 0
def AMD_VA_SPAN_HI() -> U32: 65536
def AMD_VA_SPAN_LO() -> U32: 0

def u64.carried.pick(+sum: U32, +lo: U32) -> Bool: U32.is_lt(sum, lo)

def u64.carried(+lo: U32, size: U32) -> Bool: u64.carried.pick(U32.add(lo, size), lo)

def u64.end_hi(lo_hi: U32, lo: U32, size: U32) -> U32:
  U32.add(lo_hi, Bool.to_u32(u64.carried(lo, size)))

def u64.ge(+ah: U32, al: U32, +bh: U32, bl: U32) -> Bool:
  Bool.or(U32.is_gt(ah, bh), Bool.and(U32.is_eq(ah, bh), U32.is_ge(al, bl)))

def u64.lt(+ah: U32, al: U32, +bh: U32, bl: U32) -> Bool:
  Bool.or(U32.is_lt(ah, bh), Bool.and(U32.is_eq(ah, bh), U32.is_lt(al, bl)))

def u64.le.p2(ah: U32, al: U32, bh: U32, bl: U32) -> Bool:
  Bool.not(u64.lt(bh, bl, ah, al))

def u64.le(ah: U32, al: U32, bh: U32, bl: U32) -> Bool: u64.le.p2(ah, al, bh, bl)

# the THREE-comparison chain, in two words.
def face.in_va.p2(+lo_hi: U32, +lo: U32, +end_hi: U32, +end: U32) -> Bool:
  Bool.and(Bool.and(u64.ge(lo_hi, lo, AMD_VA_BASE_HI(), AMD_VA_BASE_LO()),
                    u64.lt(lo_hi, lo, end_hi, end)),
           u64.le(end_hi, end, AMD_VA_SPAN_HI(), AMD_VA_SPAN_LO()))

def Rcmd.base() -> U32: 13
def Rcmd.count() -> U32: 16

def Rcmd.names() -> List<&2, String>:
  ["PROBE", "MAP_BAR", "MAP_SYSMEM_FD", "CFG_READ", "CFG_WRITE", "RESET",
   "MMIO_READ", "MMIO_WRITE", "MAP_SYSMEM", "SYSMEM_READ", "SYSMEM_WRITE",
   "RESIZE_BAR", "PING", "LOAD_PROG", "EXEC_PROG", "UNMAP_SYSMEM"]

def Rcmd.maybe(m: Maybe<&2, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "?"

def Rcmd.name.at(ns: List<&2, String>, i: U32) -> String:
  Rcmd.maybe(List.get(&2, String, ns, U32.to_nat(i)))

def Rcmd.name.of(+i: U32) -> String:
  Bool.pick(String, U32.is_ge(i, Rcmd.count()), "?", Rcmd.name.at(Rcmd.names(), i))

def Rcmd.of.go(+s: String, ns: List<&2, String>, +at: U32) -> U32:
  match ns:
    case Nil{}: mapflag_missing()
    case h <> t:
      +nxt = U32.add(at, 1)
      Bool.pick(U32, String.eq(h, s), at, Rcmd.of.go(s, t, nxt))

def list.take.go(n: Nat, xs: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match n xs:
    case 0n _a: acc
    case 1n+m Nil{}: acc
    case 1n+m h <> t: list.take.go(m, t, List.append(&2, String, acc, [h]))

def list.take(n: U32, xs: List<&2, String>) -> List<&2, String>:
  list.take.go(U32.to_nat(n), xs, Nil{})

def list.drop.go(n: Nat, xs: List<&2, String>) -> List<&2, String>:
  match n xs:
    case 0n _a: xs
    case 1n+m Nil{}: Nil{}
    case 1n+m _h <> t: list.drop.go(m, t)

def list.drop(n: U32, xs: List<&2, String>) -> List<&2, String>:
  list.drop.go(U32.to_nat(n), xs)

def POST_NSLOTS() -> U32: 3

# slot `i` of the padded triple.
def post.slot.pick(+i: U32, +n: U32, +a: U32) -> U32: Bool.pick(U32, U32.is_lt(i, n), a, 0)

def post.slot(i: U32, n: U32, a: U32) -> U32: post.slot.pick(i, n, a)

def post.slots.pick(+n: U32, +a0: U32, +a1: U32, +a2: U32) -> List<&2, U32>:
  [post.slot(0, n, a0), post.slot(1, n, a1), post.slot(2, n, a2)]

def post.nclamp(+n: U32) -> U32: Bool.pick(U32, U32.is_ge(n, POST_NSLOTS()), POST_NSLOTS(), n)

def post.slots(n: U32, a0: U32, a1: U32, a2: U32) -> List<&2, U32>:
  post.slots.pick(post.nclamp(n), a0, a1, a2)

def FMT_CHARS() -> List<&2, String>: ["B", "H", "I", "L", "Q", "b", "h", "i", "q", "f", "d"]
def FMT_SIZES() -> List<&2, U32>: [1, 2, 4, 8, 8, 1, 2, 4, 8, 4, 8]

def elemsize.go(fmts: List<&2, String>, sizes: List<&2, U32>, +c: String, +at: U32) -> U32:
  match fmts:
    case Nil{}: mapflag_missing()
    case h <> t:
      match sizes:
        case Nil{}: mapflag_missing()
        case z <> u:
          +nxt = U32.add(at, 1)
          Bool.pick(U32, String.eq(h, c), at, elemsize.go(t, u, c, nxt))

def elemsize.at(c: String) -> U32: elemsize.go(FMT_CHARS(), FMT_SIZES(), c, 0)

def elemsize.maybe(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{g}: g
    case None{}: 0

def rmm.st.pick(+start: U32, +el: U32) -> U32: Bool.pick(U32, U32.is_zero(start), 0, U32.mul(start, el))

# system.py:382 -- "memory of the node at its address: reads are round trips,
def rmm.en.pick(+stop: U32, +nbytes: U32, +el: U32) -> U32:
  Bool.pick(U32, U32.is_zero(stop), U32.mul(nbytes, el), U32.mul(stop, el))

def CMD_MMIO_READ() -> U32: 6
def CMD_SYSMEM_READ() -> U32: 9
def CMD_MMIO_WRITE() -> U32: 7
def CMD_SYSMEM_WRITE() -> U32: 10

def REMOTE_DEFAULT_PORT() -> U32: 6667
def SOL_SOCKET() -> U32: 65535
def SO_SNDBUF() -> U32: 4097
def SO_RCVBUF() -> U32: 4098
def IPPROTO_TCP() -> U32: 6
def NODELAY_ON() -> U32: 1

def rpc.port.pick(+has_colon: Bool, +port: U32) -> U32:
  Bool.pick(U32, has_colon, port, REMOTE_DEFAULT_PORT())

def rpc.buf_opts() -> List<&2, U32>: [SO_SNDBUF(), SO_RCVBUF()]

def rpc.opts(os: List<&2, U32>, +t: Tr) -> Tr:
  match os:
    case Nil{}: t
    case o <> u: rpc.opts(u, Tr.emit(CALL_SETSOCKOPT(), SOL_SOCKET(), U32.show(o), t))

def MOCK_HEADS() -> List<&2, String>: ["MOCK"]

def LOCKPATH() -> String: "/tmp/unique/am_0000:03:00.0.lock"

def cfgs.pick(+c: Cfg, +acc: List<&2, String>) -> List<&2, String>:
  List.append(&2, String, acc, [String.concat([U32.show(Cfg.byte_addr(c)), "/",
    U32.show(Cfg.bus(c)), "/", U32.show(Cfg.dev(c)), "/", U32.show(Cfg.fn(c)), "/",
    U32.show(Cfg.value(c)), "/", U32.show(Cfg.size(c)), "/", Bool.show(Cfg.is_write(c))])])

def cfgs.go(xs: List<&2, Cfg>, +acc: List<&2, String>) -> String:
  match xs:
    case Nil{}: String.join(acc, " ")
    case c <> t: cfgs.go(t, cfgs.pick(c, acc))
