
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

def CAP_YES() -> U32: 1


# --- the os open flags, :19/:211/:242/:256 ----------------------------------
def O_RDWR() -> U32: 2
# --- the two iokit/vfio/atomic constants that are just numbers --------------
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

def Tr.reserved(t: Tr) -> List<&2, U32>:
  match t:
    case Tr{calls, next, reserved, have_atomic, have_sys, refused}: reserved

def Tr.fail(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, reserved, have_atomic, have_sys, refused}:
      Tr{calls, next, reserved, have_atomic, have_sys, True{}}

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
def CALL_MMAP() -> U32: 2
def CALL_MUNMAP() -> U32: 3
def CALL_WRITE() -> U32: 13
def sys.call_names() -> List<&2, String>:
  ["open", "close", "mmap", "munmap", "system", "mlock", "flock", "umask",
   "readlink", "exists", "listdir", "seek", "read", "write", "eventfd",
   "select.register", "mlock.ok", "madvise", "cdll", "fence", "poll",
   "ioctl", "vfio.check_extension", "vfio.set_container", "vfio.set_iommu",
   "vfio.get_device_fd", "vfio.set_irqs", "connect", "setsockopt", "send",
   "recv", "poller", "resolve", "ncalls"]


def sys.call_name.at(ns: List<&2, String>, i: U32) -> String:
  Maybe.default(&2, String, (List.get(&2, String, ns, U32.to_nat(i))), "?")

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





def Tr.count.go(n: Nat, +k: U32, cs: List<&2, Call>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match cs:
        case Nil{}: got
        case c <> t: Tr.count.go(m, k, t, U32.add(got, Bool.to_u32(U32.is_eq(Call.k(c), k))))

def Tr.step.at(+c: Call, +want: Call, +at: Nat) -> Nat:
  Bool.pick(Nat, (Bool.and(Bool.and(U32.is_eq((Call.k(c)), (Call.k(want))), U32.is_eq((Call.arg(c)), (Call.arg(want)))), String.eq((Call.s(c)), (Call.s(want))))), Nat.add(at, 1n), at)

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



def ush.go(xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t: ush.go(t, List.append(&2, String, acc, [U32.show(x)]))

def ush(xs: List<&2, U32>) -> List<&2, String>: ush.go(xs, Nil{})


def hx.digit(+v: U32) -> String: Bool.pick(String, (U32.is_lt(v, 10)), String.from_list([Char.from_u32(U32.add(48, v))]), String.from_list([Char.from_u32(U32.add(87, v))]))

def hx.d4(+v: U32) -> String:
  String.concat([hx.digit((U32.shrn(v, 12n))), hx.digit((U32.and(U32.shrn(v, 8n), 15))), hx.digit((U32.and(U32.shrn(v, 4n), 15))), hx.digit((U32.and(v, 15)))])

def hx.width(+v: U32) -> U32: Bool.pick(U32, (U32.is_lt(v, 16)), 1, Bool.pick(U32, (U32.is_lt(v, 256)), 2, Bool.pick(U32, (U32.is_lt(v, 4096)), 3, 4)))

def hx.q(+v: U32) -> String: String.drop((hx.d4(v)), U32.to_nat((U32.sub(4, hx.width(v)))))

# TODO(p3) runtime/support/system.py:52 -- `socket.inet_aton(ip)`.

def gid.of.p2(+hi: U32, +lo: U32) -> String:
  String.concat(["00000000000000000000ffff", hx.d4(hi), hx.d4(lo)])

def mapflag_names() -> List<&2, String>:
  ["MAP_ANONYMOUS", "MAP_SHARED", "MAP_PRIVATE", "MAP_FIXED",
   "MAP_FIXED_NOREPLACE", "MAP_LOCKED", "MAP_POPULATE", "MAP_NORESERVE",
   "PROT_READ", "PROT_WRITE", "PROT_RW", "MAP_HUGETLB", "MADV_DONTFORK"]




def mapflag_name.pick(+i: U32) -> String:
  Bool.pick(String, U32.is_ge(i, U32.from_nat(List.length(&2, String, mapflag_names()))),
    "?", Maybe.default(&2, String, (List.get(&2, String, (mapflag_names()), U32.to_nat((i)))), "?"))


type Ids2 is Data:
  Ids2{n: U32, ids: List<&2, U32>}

def cap.barrier_lib.p2(+osx: U32, have_atomic: Bool, +have_sys: Bool) -> U32:
  Bool.pick(U32, U32.is_eq(osx, CAP_YES()),
    Bool.pick(U32, have_sys, 2, 0),
    Bool.pick(U32, have_atomic, 1, 0))


def sysfs.want(+expected: String, +value: String) -> String:
  Bool.pick(String, String.is_empty(expected), value, expected)




# system.py:75 -- "cached, runs only once per range. used to not collide with

def sys.reserve_va.add(va_start: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, reserved, have_atomic, have_sys, refused}:
      Tr{calls, next, List.append(&2, U32, reserved, [va_start]), have_atomic, have_sys, refused}

def sys.reserve_va.put(va_start: U32, va_size: U32, osx: U32, seen: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, seen, t, sys.reserve_va.add((va_start), Tr.emit(CALL_MMAP(), Bool.pick(U32, U32.is_eq(((osx)), CAP_YES()), 1053698, 1049634), "", (t))))

# `flags`, split so the gate can ask each term.



# `size'` -- the walrus. It rounds ONLY when `contiguous`.

# :99 the assert, which is a REFUSAL and so a truncation.
def alloc.ok(size: U32, contiguous: Bool) -> Bool:
  Bool.or(Bool.not(contiguous), U32.is_le(size, 2097152))








def scan.cap_id(hdr: U32) -> U32: U32.and(hdr, 255)
# signature, MEASURED out of `usb.py:137`:

def Cfg.of(byte_addr: U32, bus: U32, dev: U32, fn: U32, value: U32, size: U32) -> Cfg:
  Cfg{byte_addr, bus, dev, fn, value, size, True{}}

# system.py:150 -- "All 3 values must be written at the same time". THREE FIELDS
def bars.buses(bus: U32, gpu_bus: U32) -> U32: U32.or(U32.shln((U32.add(bus, 1)), 8n), U32.shln(gpu_bus, 16n))

# `(mem_base >> 16) & 0xffff` -- the 32-bit BAR window's low half, in 64 KiB units.
def bars.mem_base16(mem_base: U32) -> U32: U32.and(U32.shrn(mem_base, 16n), 65535)

def bars.pref_base16(+hi: U32, +lo: U32) -> U32: U32.and(U32.shrn(lo, 16n), 65535)

def bars.pref_base_hi(+hi: U32, +lo: U32) -> U32: hi

def bars.put8(xs: List<&2, Cfg>, c: Cfg) -> List<&2, Cfg>:
  List.append(&2, Cfg, xs, [c])

def bars.writes.of(+bus: U32, +gpu_bus: U32, +acc: List<&2, Cfg>) -> List<&2, Cfg>:
  bars.put8((bars.put8(bars.put8(bars.put8(bars.put8(bars.put8(bars.put8(
      bars.put8(acc,
        Cfg.of(24, bus, 0, 0, bars.buses(bus, gpu_bus), 4)),
        Cfg.of(32, bus, 0, 0, bars.mem_base16(268435456), 2)),
        Cfg.of(34, bus, 0, 0, 65535, 2)),
        Cfg.of(36, bus, 0, 0,
               bars.pref_base16(8, 0), 2)),
        Cfg.of(38, bus, 0, 0, 65535, 2)),
        Cfg.of(40, bus, 0, 0,
               bars.pref_base_hi(8, 0), 4)),
        Cfg.of(44, bus, 0, 0, 4294967295, 4))), Cfg.of(4, bus, 0, 0, 7, 1))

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

def bars.step.pick(+bar_off: U32, step: U32) -> U32: U32.add(bar_off, step)

def PCI_ROOT() -> String: "/sys/bus/pci/devices/"
def pci.path(+pcibus: String, +tail: String) -> String:
  String.concat([PCI_ROOT(), pcibus, "/", tail])

def pci.tail(i: U32) -> String: Maybe.default(&2, String, (List.get(&2, String, ["enable", "driver", "driver/unbind", "driver_override", "config", "iommu_group", "resource", "resource", "resource", "reset"], U32.to_nat(i))), "?")

def pci.bus_len(+pcibus: String) -> U32:
  U32.from_nat(List.length(&2, Char, String.to_list(pcibus)))

def pci.bus_trim(+pcibus: String) -> String: String.take(pcibus, U32.to_nat((U32.sub(pci.bus_len(pcibus), 1))))

def pci.sib_path(+pcibus: String, fn: U32) -> String:
  String.concat([PCI_ROOT(), pci.bus_trim(pcibus), U32.show(fn), "/remove"])

def sib.n() -> U32: U32.sub(8, 1)

def pci.flags_enable() -> U32: O_RDWR()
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
  sib.build_paths(sib.walk(U32.to_nat(sib.n()), 1, Nil{}), pcibus, Nil{})

def pci.probe.sibs.go(ps: List<&2, String>, +t: Tr) -> Tr:
  match ps:
    case Nil{}: t
    case p <> u: pci.probe.sibs.go(u, Tr.emit(CALL_WRITE(), 1, p, t))

def pci.probe.sibs(+pcibus: String, +t: Tr) -> Tr: pci.probe.sibs.go(sib.paths(pcibus), t)

# system.py:226 -- "remove sibling functions of the gpu, if any". A PCI DEVICE
def pci.probe.unbound(+pcibus: String, use_vfio: Bool, +bound: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, bound, Tr.fail(t),
    Tr.emit(CALL_OPEN(), 16777346, pci.path(pcibus, pci.tail(4)), (Bool.pick(Tr, use_vfio, (Tr.emit(CALL_WRITE(), 1, pci.path(pcibus, pci.tail(3)), t)), (Tr.emit(CALL_WRITE(), pci.flags_enable(), pci.path(pcibus, pci.tail(0)), t))))))

def pci.probe.drv2(+pcibus: String, +bound: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, bound, t,
    Tr.emit(CALL_WRITE(), 1, pci.path(pcibus, pci.tail(2)), t))

def pci.probe.drv1(+pcibus: String, +t: Tr) -> Tr:
  Tr.emit(9, 0, pci.path(pcibus, pci.tail(1)), t)

def pci.probe.enable(+pcibus: String, +t: Tr) -> Tr:
  Tr.emit(CALL_OPEN(), pci.flags_enable(), pci.path(pcibus, pci.tail(0)), t)

def pci.map_flags.pick(+addr: U32) -> U32: Bool.pick(U32, U32.is_zero(addr), 1, 17)

def pci.map_size.pick(+want: U32, +size: U32) -> U32: Bool.pick(U32, U32.is_zero(size), want, size)

def Meta.of(+has_cpu_mapping: Bool, +hMemory: U32) -> Meta: Meta{has_cpu_mapping, hMemory}

def face.peer_group_fallback.p2(+kind: U32) -> String:
  Bool.pick(String, U32.is_eq(kind, 1), "USBPCIDevice",
    Bool.pick(String, U32.is_eq(kind, 2), "RemotePCIDevice", "PCIDevice"))

def face.peer_group_fallback(kind: U32) -> String: face.peer_group_fallback.p2(kind)

def face.peer_group_usb(+pcibus: String) -> String:
  String.concat(["USBPCIDevice_", pcibus])

def face.peer_group_remote(+host: String, port: U32) -> String:
  String.concat(["remote:", host, ":", U32.show(port)])

# the whole of :297 over the three kinds.
def face.peer_group.p2(+kind: U32, +pcibus: String, +host: String, port: U32) -> String:
  Bool.pick(String, U32.is_eq(kind, 1), face.peer_group_usb(pcibus),
    Bool.pick(String, U32.is_eq(kind, 2), face.peer_group_remote(host, port),
      face.peer_group_fallback(kind)))

def face.use_sysmem.pick(+host: Bool, +rest: Bool) -> Bool: Bool.or(host, rest)

def face.use_sysmem.p2(+cpu_access: Bool, +small: Bool, +force: Bool) -> Bool:
  Bool.and(cpu_access, Bool.and(small, Bool.not(force)))

def face.devmem_align(+size: U32) -> U32:
  Bool.pick(U32, (U32.is_ge(size, 8388608)), 2097152, (4096))

# system.py:320 -- "Align size to huge pages for large allocations, otherwise the
def face.align(size: U32, sysmem: Bool, pagesize: U32) -> U32:
  Bool.pick(U32, sysmem, pagesize, face.devmem_align(size))


def u64.carried(+lo: U32, size: U32) -> Bool: U32.is_lt((U32.add(lo, size)), lo)

def u64.end_hi(lo_hi: U32, lo: U32, size: U32) -> U32:
  U32.add(lo_hi, Bool.to_u32(u64.carried(lo, size)))

def u64.lt(+ah: U32, al: U32, +bh: U32, bl: U32) -> Bool:
  Bool.or(U32.is_lt(ah, bh), Bool.and(U32.is_eq(ah, bh), U32.is_lt(al, bl)))

# the THREE-comparison chain, in two words.
def face.in_va.p2(+lo_hi: U32, +lo: U32, +end_hi: U32, +end: U32) -> Bool:
  Bool.and(Bool.and(Bool.or(U32.is_gt(lo_hi, 256), Bool.and(U32.is_eq(lo_hi, 256), U32.is_ge(lo, 0))),
                    u64.lt(lo_hi, lo, end_hi, end)),
           Bool.not(u64.lt(((65536)), ((0)), ((end_hi)), ((end)))))

def Rcmd.names() -> List<&2, String>:
  ["PROBE", "MAP_BAR", "MAP_SYSMEM_FD", "CFG_READ", "CFG_WRITE", "RESET",
   "MMIO_READ", "MMIO_WRITE", "MAP_SYSMEM", "SYSMEM_READ", "SYSMEM_WRITE",
   "RESIZE_BAR", "PING", "LOAD_PROG", "EXEC_PROG", "UNMAP_SYSMEM"]

def Rcmd.name.of(+i: U32) -> String:
  Bool.pick(String, U32.is_ge(i, 16), "?", Maybe.default(&2, String, (List.get(&2, String, (Rcmd.names()), U32.to_nat((i)))), "?"))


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

# slot `i` of the padded triple.
def post.slot(i: U32, n: U32, a: U32) -> U32: Bool.pick(U32, U32.is_lt(i, n), a, 0)

def post.slots.pick(+n: U32, +a0: U32, +a1: U32, +a2: U32) -> List<&2, U32>:
  [post.slot(0, n, a0), post.slot(1, n, a1), post.slot(2, n, a2)]

def post.nclamp(+n: U32) -> U32: Bool.pick(U32, U32.is_ge(n, 3), 3, n)

def post.slots(n: U32, a0: U32, a1: U32, a2: U32) -> List<&2, U32>:
  post.slots.pick(post.nclamp(n), a0, a1, a2)

def FMT_CHARS() -> List<&2, String>: ["B", "H", "I", "L", "Q", "b", "h", "i", "q", "f", "d"]
def FMT_SIZES() -> List<&2, U32>: [1, 2, 4, 8, 8, 1, 2, 4, 8, 4, 8]

def elemsize.go(fmts: List<&2, String>, sizes: List<&2, U32>, +c: String, +at: U32) -> U32:
  match fmts:
    case Nil{}: 4294967295
    case h <> t:
      match sizes:
        case Nil{}: 4294967295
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

def rpc.port.pick(+has_colon: Bool, +port: U32) -> U32:
  Bool.pick(U32, has_colon, port, 6667)

def rpc.buf_opts() -> List<&2, U32>: [4097, 4098]





