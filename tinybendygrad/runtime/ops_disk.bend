
# (`tinygrad/runtime/ops_disk.py:69-77 symbol=_copyout` `_copyout`). Every segment the GONE

#    TODO(p3) helpers.py:569  symbol=mv_address  -- mv_address -> the mapping's base address.

import Base
import ./../helpers.bend as H
import ./../device.bend as DV


def O_RDWR() -> U32: 2
def O_CREAT_LINUX() -> U32: 64
def O_CREAT_MACOS() -> U32: 512
def O_DIRECT_LINUX() -> U32: 16384
def O_DIRECT_MACOS() -> U32: 0

def o_creat(osx: Bool) -> U32: Bool.pick(U32, osx, O_CREAT_MACOS(), O_CREAT_LINUX())
def o_direct(osx: Bool) -> U32: Bool.pick(U32, osx, O_DIRECT_MACOS(), O_DIRECT_LINUX())

def open_direct(osx: Bool, has: Bool) -> U32: Bool.pick(U32, has, o_direct(osx), 0)

def open_flags(osx: Bool, direct: U32) -> U32:
  U32.or(O_RDWR(), U32.or(o_creat(osx), direct))

def MAP_SHARED() -> U32: 1
def MAP_LOCKED_LINUX() -> U32: 8192
def MAP_POPULATE_LINUX() -> U32: 32768

def mem_flags(osx: Bool) -> U32:
  Bool.pick(U32, osx, MAP_SHARED(),
            U32.or(MAP_SHARED(), U32.or(MAP_POPULATE_LINUX(), MAP_LOCKED_LINUX())))

def SHM_MODE() -> U32: 384

def MADV_HUGEPAGE_LINUX() -> U32: 14
def madv_hp(osx: Bool) -> U32: Bool.pick(U32, osx, 0, MADV_HUGEPAGE_LINUX())

def PAGESIZE_LINUX() -> U32: 4096
def PAGESIZE_MACOS() -> U32: 16384
def pagesize(osx: Bool) -> U32:
  Bool.pick(U32, osx, PAGESIZE_MACOS(), PAGESIZE_LINUX())

def IORING_ENTRIES() -> U32: 4096
def IORING_OFF_CQ_RING() -> U32: 134217728
def IORING_OFF_SQES() -> U32: 268435456
def IORING_OP_READ() -> U32: 22
def IORING_ENTER_GETEVENTS() -> U32: 1
def NR_IO_URING_SETUP() -> U32: 425
def NR_IO_URING_ENTER() -> U32: 426

# read off the `register_fields` lists at autogen/io_uring.py:101 and :76 (the
def SIZEOF_CQE() -> U32: 16
def SIZEOF_SQE() -> U32: 64


def K_IOURING_SETUP() -> U32: 0     # :54
def K_MMAP() -> U32: 1              # :36, :57, :58, :60
def K_SHM_OPEN() -> U32: 2          # :29
def K_MMAP_SHM() -> U32: 3          # :30
def K_CLOSE() -> U32: 4             # :31, :45
def K_OPEN_DIRECT() -> U32: 5       # :33
def K_OPEN() -> U32: 6              # :34
def K_FSTAT() -> U32: 7             # :35
def K_FTRUNCATE() -> U32: 8         # :35
def K_MADVISE() -> U32: 9           # :39
def K_MUNMAP() -> U32: 10           # :47
def K_COPYIN() -> U32: 11           # :90
def K_COPYOUT() -> U32: 12          # :99, :111
def K_FILEIO() -> U32: 13           # :94
def K_SEEK() -> U32: 14             # :95
def K_READINTO() -> U32: 15         # :97
def K_FILEIO_CLOSE() -> U32: 16     # the `with` exit at :94
def K_SQE_STORE() -> U32: 17        # :128
def K_IORING_ENTER() -> U32: 18     # :130

# THE TYPES.

type Call is Data:
  Call{k: U32, arg: U32}

type Tr is Data:
  Tr{calls: List<&2, Call>, next: U32, refused: Bool}

# ops_disk.py:9 DiskDevice, only the fields ops_disk.py reads or writes.
type Dev is Data:
  Dev{name: String, size: U32, has_size: Bool, fd: U32, has_fd: Bool,
      refcount: U32, has_mem: Bool, tried: Bool, ioring: Bool,
      osx: Bool, win: Bool, direct: U32, blockdev: Bool, madv: Bool,
      stsize: U32, t: Tr}

# ops_disk.py:73 DiskBuffer. `d` is Python's `self.device` -- the OBJECT -- so
type Db is Data:
  Db{d: Dev, size: U32, offset: U32}

type Win is Data:
  Win{lo: U32, size: U32}

type DbB is Data:
  DbB{w: Win, d: Dev}

type Rc is Data:
  Rc{b: Db, addr: U32, d: Dev}

type Roff is Data:
  Roff{offs: List<&2, U32>, d: Dev}

type Seg is Data:
  Seg{off: U32, rd: U32, cin: U32, moff: U32, real: U32}

type ShOut is Data:
  ShOut{segs: List<&2, Seg>, d: Dev}

# :101-104 -- everything that does not change between segments.
type Sh is Data:
  Sh{sz: U32, seg: U32, total: U32, fd_off: U32, devsize: U32}

def Sh.sz(s: Sh) -> U32:
  match s:
    case Sh{sz, seg, total, fd_off, devsize}: sz

def Sh.seg(s: Sh) -> U32:
  match s:
    case Sh{sz, seg, total, fd_off, devsize}: seg

def Sh.total(s: Sh) -> U32:
  match s:
    case Sh{sz, seg, total, fd_off, devsize}: total

def Sh.fd_off(s: Sh) -> U32:
  match s:
    case Sh{sz, seg, total, fd_off, devsize}: fd_off

def Sh.devsize(s: Sh) -> U32:
  match s:
    case Sh{sz, seg, total, fd_off, devsize}: devsize


def Tr.of() -> Tr: Tr{Nil{}, 0, False{}}

def Tr.calls(t: Tr) -> List<&2, Call>:
  match t:
    case Tr{calls, next, refused}: calls

def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next, refused}: next

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, refused}: refused

def Tr.here(t: Tr) -> U32: Tr.next(t)

def Tr.refuse(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused}: Tr{calls, next, True{}}

def Tr.emit.go(+refused: Bool, k: U32, arg: U32, +calls: List<&2, Call>,
               +next: U32) -> Tr:
  Tr{Bool.pick(List<&2, Call>, refused, calls,
               List.append(&2, Call, calls, [Call{k, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)),
     refused}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{+calls, next, +refused}: Tr.emit.go(refused, k, arg, calls, next)

def Call.k(c: Call) -> U32:
  match c:
    case Call{k, arg}: k

def Call.arg(c: Call) -> U32:
  match c:
    case Call{k, arg}: arg


def Tr.count.go(n: Nat, +k: U32, cs: List<&2, Call>, +got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match cs:
        case Nil{}: got
        case Call{kk, aa} <> t: Tr.count.go(m, k, t,
          U32.add(got, Bool.to_u32(U32.is_eq(kk, k))))

def Tr.count(k: U32, +cs: List<&2, Call>) -> U32:
  Tr.count.go(List.length(&2, Call, cs), k, cs, 0)

def Tr.args.put(+c: Call, +k: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, U32.is_eq(Call.k(c), k),
    List.append(&2, U32, acc, [Call.arg(c)]), acc)

def Tr.args.go(n: Nat, +k: U32, cs: List<&2, Call>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{kk, aa} <> t: Tr.args.go(m, k, t, Tr.args.put(Call{kk, aa}, k, acc))

def Tr.args(k: U32, +cs: List<&2, Call>) -> List<&2, U32>:
  Tr.args.go(List.length(&2, Call, cs), k, cs, Nil{})

def Tr.pairs.go(n: Nat, cs: List<&2, Call>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{kk, aa} <> t:
          Tr.pairs.go(m, t,
            List.append(&2, U32, List.append(&2, U32, acc, [kk]), [aa]))

def Tr.pairs(+cs: List<&2, Call>) -> List<&2, U32>:
  Tr.pairs.go(List.length(&2, Call, cs), cs, Nil{})

def u32_list_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, a)),
                     U32.from_nat(List.length(&2, U32, b))), H.u32_list_eq(a, b))

def seq_eq(t: Tr, pat: List<&2, Call>) -> Bool:
  u32_list_eq(Tr.pairs(Tr.calls(t)), Tr.pairs(pat))

def Tr.has.step.same2(k1: U32, k2: U32, a1: U32, a2: U32) -> Bool:
  Bool.and(U32.is_eq(k1, k2), U32.is_eq(a1, a2))

def Tr.has.step.hit(same: Bool, +at: Nat) -> Nat:
  match same:
    case True{}: Nat.add(at, 1n)
    case False{}: at

def Tr.has.step(m: Maybe<&2, Call>, +c: Call, +at: Nat) -> Nat:
  match m:
    case None{}: at
    case Some{+want}:
      Tr.has.step.hit(Tr.has.step.same2(Call.k(c), Call.k(want), Call.arg(c), Call.arg(want)), at)

def Tr.has.go(n: Nat, +patlen: Nat, cs: List<&2, Call>, +pat: List<&2, Call>,
              +at: Nat) -> Bool:
  match n:
    case 0n: Nat.is_eq(at, patlen)
    case 1n+m:
      match cs:
        case Nil{}: Nat.is_eq(at, patlen)
        case Call{kk, aa} <> t:
          Tr.has.go(m, patlen, t, pat, Tr.has.step(List.get(&2, Call, pat, at), Call{kk, aa}, at))

def Tr.has(+cs: List<&2, Call>, +pat: List<&2, Call>) -> Bool:
  Tr.has.go(List.length(&2, Call, cs), List.length(&2, Call, pat), cs, pat, 0n)

# Python's `min` is `U32.min` -- `min(min(a, b), c)` for the three-term form.

def Dev.of(name: String) -> Dev:
  Dev{name, 0, False{}, 0, False{}, 0, False{}, False{}, False{},
      False{}, False{}, 0, False{}, True{}, 0, Tr.of()}

def Dev.name(d: Dev) -> String:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: name

def Dev.size(d: Dev) -> U32:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: size

def Dev.has_size(d: Dev) -> Bool:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: hs

def Dev.fd(d: Dev) -> U32:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: fd

def Dev.has_fd(d: Dev) -> Bool:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: hf

def Dev.refcount(d: Dev) -> U32:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: rc

def Dev.has_mem(d: Dev) -> Bool:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: hm

def Dev.tried(d: Dev) -> Bool:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: tr

def Dev.ioring(d: Dev) -> Bool:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: io

def Dev.osx(d: Dev) -> Bool:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: osx

def Dev.win(d: Dev) -> Bool:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: win

def Dev.direct(d: Dev) -> U32:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: dr

def Dev.blockdev(d: Dev) -> Bool:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: bd

def Dev.madv(d: Dev) -> Bool:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: mv

def Dev.stsize(d: Dev) -> U32:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: ss

def Dev.tr(d: Dev) -> Tr:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: t

def dev_put(d: Dev, t: Tr) -> Dev:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, _}:
      Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}

def dev_cfg(osx: Bool, win: Bool, direct: U32, blockdev: Bool, madv: Bool,
            stsize: U32, d: Dev) -> Dev:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, _, _, _, _, _, _, t}:
      Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, direct, blockdev,
          madv, stsize, t}

# `Compiled.__init__` (device.py:376) stores the device string VERBATIM, so the

def DISK_PREFIX() -> String: "disk:"
def SHM_PREFIX() -> String: "shm:"
def SLASH() -> Char: Char.from_u32(47)

def dsk_filename(name: String) -> String:
  String.drop(name, String.length(DISK_PREFIX()))

type Lst is Data:
  Lst{seen: Bool, acc: List<&2, Char>}

def Lst.acc(s: Lst) -> List<&2, Char>:
  match s:
    case Lst{seen, acc}: acc

# `seen` IS THE CONDITION, not a status: a slash is dropped only while nothing has
def Lst.step(+cut: Bool, c: Char, s: Lst) -> Lst:
  match s:
    case Lst{seen, +acc}:
      +keep: Bool = Bool.or(seen, Bool.not(cut))
      Lst{keep, Bool.pick(List<&2, Char>, keep,
                          List.append(&2, Char, acc, [c]), acc)}

def Lst.drop(cs: List<&2, Char>, +s: Lst) -> List<&2, Char>:
  match cs:
    case Nil{}: Lst.acc(s)
    case +c <> t: Lst.drop(t, Lst.step(Char.is_eq(c, SLASH()), c, s))

def dsk_lstrip(s: String) -> String:
  String.from_list(Lst.drop(String.to_list(s), Lst{False{}, Nil{}}))

def dev_is_shm(name: String, win: Bool) -> Bool:
  Bool.and(Bool.not(win), String.starts_with(dsk_filename(name), SHM_PREFIX()))

def dev_tried(d: Dev) -> Dev:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      Dev{name, size, hs, fd, hf, rc, hm, True{}, io, osx, win, dr, bd, mv, ss, t}

def dev_ioring.store(d: Dev) -> Dev:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      Dev{name, size, hs, fd, hf, rc, hm, tr, True{}, osx, win, dr, bd, mv, ss, t}

def dev_ioring.mmaps(+d: Dev) -> Dev:
  +a: Dev = dev_put(d, Tr.emit(K_MMAP(), 0, Dev.tr(d)))
  +b: Dev = dev_put(a, Tr.emit(K_MMAP(), IORING_OFF_CQ_RING(), Dev.tr(a)))
  dev_put(b, Tr.emit(K_MMAP(), IORING_OFF_SQES(), Dev.tr(b)))

def dev_ioring.setup(+d: Dev) -> Dev:
  dev_put(d, Tr.emit(K_IOURING_SETUP(), IORING_ENTRIES(), Dev.tr(d)))

def dev_ioring.enter(ok: Bool, +d: Dev) -> Dev:
  match ok:
    case True{}:  dev_ioring.store(dev_ioring.mmaps(dev_ioring.setup(d)))
    case False{}: dev_ioring.setup(d)

def dev_ioring_setup(linux: Bool, ok: Bool, +d: Dev) -> Dev:
  dev_tried(Bool.pick(Dev, linux, dev_ioring.enter(ok, d), d))

def dev_init.at(linux: Bool, ok: Bool, name: String) -> Dev:
  dev_cfg(False{}, False{}, open_direct(False{}, True{}), False{}, True{}, 0,
          dev_ioring_setup(linux, ok, Dev.of(name)))

def dev_fits(+size: U32, +d: Dev) -> Bool:
  Bool.or(Bool.not(Dev.has_size(d)), U32.is_le(size, Dev.size(d)))

def dev_is_open(+d: Dev) -> Bool: Bool.and(Dev.has_size(d), Dev.has_mem(d))

def dev_warm(d: Dev) -> Dev:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      Dev{name, size, hs, fd, hf, U32.add(rc, 1), hm, tr, io, osx, win, dr, bd,
          mv, ss, t}

def dev_have_mem(d: Dev) -> Dev:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      Dev{name, size, hs, fd, hf, rc, True{}, tr, io, osx, win, dr, bd, mv, ss, t}

def dev_shm.on(+size: U32, +d: Dev) -> Dev:
  +fd: U32 = Tr.here(Dev.tr(d))
  dev_have_mem(dev_put(d, Tr.emit(K_CLOSE(), fd,
    Tr.emit(K_MMAP_SHM(), mem_flags(Dev.osx(d)),
      Tr.emit(K_SHM_OPEN(), SHM_MODE(), Dev.tr(d))))))

def dev_fd(f: U32, d: Dev) -> Dev:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      Dev{name, size, hs, f, True{}, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}

def dev_file.open.at(+dr: U32, +osx: Bool, +d: Dev) -> Dev:
  +f: U32 = Tr.here(Dev.tr(d))
  +e: Dev = dev_put(d, Tr.emit(K_OPEN_DIRECT(), open_flags(osx, dr), Dev.tr(d)))
  dev_fd(f, dev_put(e, Tr.emit(K_OPEN(), open_flags(osx, 0), Dev.tr(e))))

def dev_file.trunc.go(trunc: Bool, +size: U32, +d: Dev) -> Dev:
  match trunc:
    case True{}:
      dev_put(d, Tr.emit(K_FTRUNCATE(), size,
        Tr.emit(K_FSTAT(), Dev.stsize(d), Dev.tr(d))))
    case False{}:
      dev_put(d, Tr.emit(K_FSTAT(), Dev.stsize(d), Dev.tr(d)))

def dev_file.trunc.at(block: Bool, trunc: Bool, +size: U32, +d: Dev) -> Dev:
  match block:
    case True{}:  d
    case False{}: dev_file.trunc.go(trunc, size, d)

def dev_trunc(+size: U32, +d: Dev) -> Bool: U32.is_lt(Dev.stsize(d), size)

def dev_file.mmap.at(+size: U32, +t: Tr, d: Dev) -> Dev:
  dev_put(d, Tr.emit(K_MMAP(), size, t))

def dev_file.at(block: Bool, +size: U32, +d: Dev) -> Dev:
  +osx: Bool = Dev.osx(d)
  +e: Dev = dev_file.trunc.at(block, dev_trunc(size, d), size,
                             dev_file.open.at(Dev.direct(d), osx, d))
  dev_have_mem(dev_file.mmap.at(size, Dev.tr(e), e))

def dev_sized(+size: U32, d: Dev) -> Dev:
  match d:
    case Dev{name, _, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      Dev{name, size, True{}, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}

# :40 -- `self.refcount += 1`. And no call.
def dev_bumped(d: Dev) -> Dev:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      Dev{name, size, hs, fd, hf, U32.add(rc, 1), hm, tr, io, osx, win, dr, bd,
          mv, ss, t}

def dev_finish.on(+size: U32, d: Dev) -> Dev:
  +e: Dev = dev_sized(size, d)
  dev_bumped(dev_put(e, Tr.emit(K_MADVISE(), madv_hp(Dev.osx(e)), Dev.tr(e))))

def dev_finish.off(+size: U32, d: Dev) -> Dev: dev_bumped(dev_sized(size, d))

def dev_finish.at(madv: Bool, +size: U32, +d: Dev) -> Dev:
  Bool.pick(Dev, madv, dev_finish.on(size, d), dev_finish.off(size, d))

def dev_might_open.cold.at(shm: Bool, +size: U32, +d: Dev) -> Dev:
  match shm:
    case True{}:
      dev_finish.at(Dev.madv(d), size, dev_shm.on(size, d))
    case False{}:
      dev_finish.at(Dev.madv(d), size,
                    dev_file.at(Dev.blockdev(d), size, d))

def dev_might_open.body.at(open: Bool, shm: Bool, +size: U32, +d: Dev) -> Dev:
  match open:
    case True{}:  dev_warm(d)
    case False{}: dev_might_open.cold.at(shm, size, d)

def dev_might_open.at(shm: Bool, fits: Bool, +size: U32, +d: Dev) -> Dev:
  match fits:
    case True{}:  dev_might_open.body.at(dev_is_open(d), shm, size, d)
    case False{}: dev_put(d, Tr.refuse(Dev.tr(d)))

def dev_might_open(+size: U32, +d: Dev) -> Dev:
  dev_might_open.at(dev_is_shm(Dev.name(d), Dev.win(d)), dev_fits(size, d), size, d)


def dev_dropped(d: Dev) -> Dev:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      Dev{name, size, hs, fd, hf, U32.sub(rc, 1), hm, tr, io, osx, win, dr, bd,
          mv, ss, t}

def dev_close_fds.at(has_fd: Bool, +d: Dev) -> Dev:
  Bool.pick(Dev, has_fd, dev_put(d, Tr.emit(K_CLOSE(), Dev.fd(d), Dev.tr(d))), d)

def dev_close_mems.at(has_mem: Bool, +d: Dev) -> Dev:
  Bool.pick(Dev, has_mem, dev_put(d, Tr.emit(K_MUNMAP(), Dev.size(d), Dev.tr(d))), d)

def dev_closed(d: Dev) -> Dev:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      Dev{name, 0, False{}, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}

def dev_close_all(+d: Dev) -> Dev:
  dev_closed(dev_close_mems.at(Dev.has_mem(d),
                              dev_close_fds.at(Dev.has_fd(d), d)))

def dev_might_close.at(zero: Bool, +d: Dev) -> Dev:
  match zero:
    case True{}:  dev_close_all(d)
    case False{}: d

def dev_might_close(+d: Dev) -> Dev:
  +e: Dev = dev_dropped(d)
  dev_might_close.at(U32.is_zero(Dev.refcount(e)), e)


def Db.of(d: Dev, size: U32, off: U32) -> Db: Db{d, size, off}

def Db.size(b: Db) -> U32:
  match b:
    case Db{d, size, offset}: size

def Db.offset(b: Db) -> U32:
  match b:
    case Db{d, size, offset}: offset

def Db.d(b: Db) -> Dev:
  match b:
    case Db{d, size, offset}: d

def Db.has_mem(b: Db) -> Bool: Dev.has_mem(Db.d(b))

def Db.name(b: Db) -> String: Dev.name(Db.d(b))

def Win.lo(w: Win) -> U32:
  match w:
    case Win{lo, size}: lo

def Win.size(w: Win) -> U32:
  match w:
    case Win{lo, size}: size

def Win.hi(+w: Win) -> U32: U32.add(Win.lo(w), Win.size(w))

def db_window(+b: Db) -> Win: Win{Db.offset(b), Db.size(b)}

def DbB.win(x: DbB) -> Win:
  match x:
    case DbB{w, d}: w

def DbB.dev(x: DbB) -> Dev:
  match x:
    case DbB{w, d}: d

def db_buf.at(open: Bool, +w: Win, +d: Dev) -> DbB:
  match open:
    case True{}:  DbB{w, d}
    case False{}: DbB{w, dev_put(d, Tr.refuse(Dev.tr(d)))}

def db_buf(+b: Db, d: Dev) -> DbB: db_buf.at(Db.has_mem(b), db_window(b), d)


def ALLOC_LRU() -> Bool: False{}

def alloc_copyin.put(x: DbB) -> Dev:
  match x:
    case DbB{w, +d}: dev_put(d, Tr.emit(K_COPYIN(), Win.size(w), Dev.tr(d)))

def alloc_copyout.put(x: DbB) -> Roff:
  match x:
    case DbB{w, +d}: Roff{Nil{}, dev_put(d, Tr.emit(K_COPYOUT(), Win.size(w), Dev.tr(d)))}

def alloc_copyout.posix(b: Db, d: Dev) -> Roff: alloc_copyout.put(db_buf(b, d))

def dsk_reads.done(offs: List<&2, U32>, +d: Dev) -> Roff:
  Roff{offs, dev_put(d, Tr.emit(K_FILEIO_CLOSE(), 0, Dev.tr(d)))}

def dsk_reads.go(+chunks: List<&2, U32>, offs: List<&2, U32>, +got: U32,
                 +d: Dev) -> Roff:
  match chunks:
    case Nil{}: dsk_reads.done(offs, d)
    case c <> t:
      dsk_reads.go(t, List.append(&2, U32, offs, [got]), U32.add(got, c),
                   dev_put(d, Tr.emit(K_READINTO(), got, Dev.tr(d))))

def alloc_copyout.osx(+chunks: List<&2, U32>, off: U32, fd: U32, +d: Dev) -> Roff:
  +e: Dev = dev_put(d, Tr.emit(K_FILEIO(), fd, Dev.tr(d)))
  dsk_reads.go(chunks, Nil{}, 0, dev_put(e, Tr.emit(K_SEEK(), off, Dev.tr(e))))

def alloc_copyout.at(arm: Bool, +chunks: List<&2, U32>, +b: Db, +d: Dev) -> Roff:
  match arm:
    case True{}:  alloc_copyout.osx(chunks, Db.offset(b), Dev.fd(d), d)
    case False{}: alloc_copyout.posix(b, d)

def Roff.offs(r: Roff) -> List<&2, U32>:
  match r:
    case Roff{offs, d}: offs

def Roff.dev(r: Roff) -> Dev:
  match r:
    case Roff{offs, d}: d

def Rc.b(r: Rc) -> Db:
  match r:
    case Rc{b, addr, d}: b

def Rc.addr(r: Rc) -> U32:
  match r:
    case Rc{b, addr, d}: addr

def Rc.d(r: Rc) -> Dev:
  match r:
    case Rc{b, addr, d}: d

def shard_minor(off: U32, osx: Bool) -> U32: U32.mod(off, pagesize(osx))

def shard_fd_off(+off: U32, osx: Bool) -> U32: U32.sub(off, shard_minor(off, osx))

def shard_total(size: U32, +off: U32, +osx: Bool) -> U32:
  H.round_up_u32(U32.add(size, shard_minor(off, osx)), pagesize(osx))

# `range(0, total_copy_size, seg_len)` -- the segment COUNT, which is
def shard_n(total: U32, +seg: U32) -> U32:
  Bool.pick(U32, U32.is_zero(seg), 0,
            U32.div(U32.add(total, U32.sub(seg, 1)), seg))

def shard_raw_third(off: U32, +sh: Sh) -> U32:
  U32.sub(U32.sub(Sh.devsize(sh), Sh.fd_off(sh)), off)

def shard_read(+off: U32, +sh: Sh) -> U32:
  U32.min(U32.min(Sh.seg(sh), U32.sub(Sh.total(sh), off)), shard_raw_third(off, sh))

def shard_real(+rd: U32, +moff: U32, +sh: Sh, +cin: U32) -> U32:
  U32.min(U32.sub(rd, moff), U32.sub(Sh.sz(sh), cin))

def Seg.off(s: Seg) -> U32:
  match s:
    case Seg{off, rd, cin, moff, real}: off

def Seg.rd(s: Seg) -> U32:
  match s:
    case Seg{off, rd, cin, moff, real}: rd

def Seg.cin(s: Seg) -> U32:
  match s:
    case Seg{off, rd, cin, moff, real}: cin

def Seg.moff(s: Seg) -> U32:
  match s:
    case Seg{off, rd, cin, moff, real}: moff

def Seg.real(s: Seg) -> U32:
  match s:
    case Seg{off, rd, cin, moff, real}: real

def ShOut.segs(s: ShOut) -> List<&2, Seg>:
  match s:
    case ShOut{segs, d}: segs

def ShOut.d(s: ShOut) -> Dev:
  match s:
    case ShOut{segs, d}: d

def shard.go(rem: Nat, +off: U32, +cin: U32, +moff: U32, +sh: Sh, +d: Dev,
             acc: List<&2, Seg>) -> ShOut:
  match rem:
    case 0n: ShOut{acc, d}
    case 1n+m:
      +rd: U32 = shard_read(off, sh)
      +rl: U32 = shard_real(rd, moff, sh, cin)
      sg: Seg = Seg{off, rd, cin, moff, rl}
      shard.go(m, U32.add(off, Sh.seg(sh)), U32.add(cin, rl), 0, sh,
               dev_put(d, Tr.emit(K_COPYOUT(), rd, Dev.tr(d))),
               List.append(&2, Seg, acc, [sg]))

def shard_at(+seg_len: U32, +size: U32, +off: U32, devsize: U32, +osx: Bool,
             d: Dev) -> ShOut:
  +tot: U32 = shard_total(size, off, osx)
  shard.go(U32.to_nat(shard_n(tot, seg_len)), 0, 0, shard_minor(off, osx),
           Sh{size, seg_len, tot, shard_fd_off(off, osx), devsize}, d, Nil{})

# TODO(p3) ops_disk.py:105  symbol=disk_read  -- the two while-loops of the io_uring arm.
def shard_ioring(seg_len: U32, size: U32, off: U32, devsize: U32, +osx: Bool,
                 +d: Dev) -> ShOut:
  shard_at(seg_len, size, off, devsize, osx,
           dev_put(d, Tr.emit(K_IORING_ENTER(), IORING_ENTER_GETEVENTS(),
             Tr.emit(K_SQE_STORE(), 0, Dev.tr(d)))))

def shard.at(go: Bool, +seg_len: U32, +size: U32, +off: U32, +devsize: U32,
             +osx: Bool, +d: Dev) -> ShOut:
  match go:
    case True{}:  shard_ioring(seg_len, size, off, devsize, osx, d)
    case False{}: shard_at(seg_len, size, off, devsize, osx, d)
