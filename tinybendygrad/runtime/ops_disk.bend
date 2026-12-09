
# (`tinygrad/runtime/ops_disk.py:69-77 symbol=_copyout` `_copyout`). Every segment the GONE

#    TODO(p3) helpers.py:569  symbol=mv_address  -- mv_address -> the mapping's base address.

import Base
import ./../helpers.bend as H
import ./../device.bend as DV
import ./support/trace.bend as T

def O_RDWR() -> U32: 2
def open_direct(osx: Bool, has: Bool) -> U32: Bool.pick(U32, has, Bool.pick(U32, osx, 0, 16384), 0)





# read off the `register_fields` lists at autogen/io_uring.py:101 and :76 (the
def K_MMAP() -> U32: 1              # :36, :57, :58, :60
def K_COPYOUT() -> U32: 12          # :99, :111
# THE TYPES.

# ops_disk.py:9 DiskDevice, only the fields ops_disk.py reads or writes.
type Dev is Data:
  Dev{name: String, size: U32, has_size: Bool, fd: U32, has_fd: Bool,
      refcount: U32, has_mem: Bool, tried: Bool, ioring: Bool,
      osx: Bool, win: Bool, direct: U32, blockdev: Bool, madv: Bool,
      stsize: U32, t: T.Tr}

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





def Tr.of() -> T.Tr: T.Tr{Nil{}, 0, False{}, 0, 0}

def Tr.refuse(t: T.Tr) -> T.Tr:
  match t:
    case T.Tr{calls, next, refused, nth, at}: T.Tr{calls, next, True{}, nth, at}

def u32_list_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, a)),
                     U32.from_nat(List.length(&2, U32, b))), H.u32_list_eq(a, b))


# Python's `min` is `U32.min` -- `min(min(a, b), c)` for the three-term form.

def Dev.of(name: String) -> Dev:
  Dev{name, 0, False{}, 0, False{}, 0, False{}, False{}, False{},
      False{}, False{}, 0, False{}, True{}, 0, Tr.of()}

def Dev.name(d: Dev) -> String:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: name



def Dev.fd(d: Dev) -> U32:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: fd



def Dev.has_mem(d: Dev) -> Bool:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: hm

def Dev.tried(d: Dev) -> Bool:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: tr

def Dev.ioring(d: Dev) -> Bool:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: io






def Dev.tr(d: Dev) -> T.Tr:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: t

def dev_put(d: Dev, t: T.Tr) -> Dev:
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

def SLASH() -> Char: Char.from_u32(47)


type Lst is Data:
  Lst{seen: Bool, acc: List<&2, Char>}


# `seen` IS THE CONDITION, not a status: a slash is dropped only while nothing has




def dev_tried(d: Dev) -> Dev:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      Dev{name, size, hs, fd, hf, rc, hm, True{}, io, osx, win, dr, bd, mv, ss, t}

def dev_ioring.store(d: Dev) -> Dev:
  match d:
    case Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      Dev{name, size, hs, fd, hf, rc, hm, tr, True{}, osx, win, dr, bd, mv, ss, t}

def dev_ioring.mmaps(+d: Dev) -> Dev:
  +a: Dev = dev_put(d, T.Tr.emit(K_MMAP(), 0, Dev.tr(d)))
  +b: Dev = dev_put(a, T.Tr.emit(K_MMAP(), 134217728, Dev.tr(a)))
  dev_put(b, T.Tr.emit(K_MMAP(), 268435456, Dev.tr(b)))

def dev_ioring.setup(+d: Dev) -> Dev:
  dev_put(d, T.Tr.emit(0, 4096, Dev.tr(d)))

def dev_ioring.enter(ok: Bool, +d: Dev) -> Dev:
  match ok:
    case True{}:  dev_ioring.store(dev_ioring.mmaps(dev_ioring.setup(d)))
    case False{}: dev_ioring.setup(d)

def dev_ioring_setup(linux: Bool, ok: Bool, +d: Dev) -> Dev:
  dev_tried(Bool.pick(Dev, linux, dev_ioring.enter(ok, d), d))

def dev_init.at(linux: Bool, ok: Bool, name: String) -> Dev:
  dev_cfg(False{}, False{}, open_direct(False{}, True{}), False{}, True{}, 0,
          dev_ioring_setup(linux, ok, Dev.of(name)))











# :40 -- `self.refcount += 1`. And no call.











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

def db_buf(+b: Db, d: Dev) -> DbB: db_buf.at(Dev.has_mem(Db.d(b)), db_window(b), d)

def alloc_copyin.put(x: DbB) -> Dev:
  match x:
    case DbB{w, +d}: dev_put(d, T.Tr.emit(11, Win.size(w), Dev.tr(d)))

def alloc_copyout.put(x: DbB) -> Roff:
  match x:
    case DbB{w, +d}: Roff{Nil{}, dev_put(d, T.Tr.emit(K_COPYOUT(), Win.size(w), Dev.tr(d)))}

def dsk_reads.done(offs: List<&2, U32>, +d: Dev) -> Roff:
  Roff{offs, dev_put(d, T.Tr.emit(16, 0, Dev.tr(d)))}

def dsk_reads.go(+chunks: List<&2, U32>, offs: List<&2, U32>, +got: U32,
                 +d: Dev) -> Roff:
  match chunks:
    case Nil{}: dsk_reads.done(offs, d)
    case c <> t:
      dsk_reads.go(t, List.append(&2, U32, offs, [got]), U32.add(got, c),
                   dev_put(d, T.Tr.emit(15, got, Dev.tr(d))))

def alloc_copyout.osx(+chunks: List<&2, U32>, off: U32, fd: U32, +d: Dev) -> Roff:
  +e: Dev = dev_put(d, T.Tr.emit(13, fd, Dev.tr(d)))
  dsk_reads.go(chunks, Nil{}, 0, dev_put(e, T.Tr.emit(14, off, Dev.tr(e))))

def alloc_copyout.at(arm: Bool, +chunks: List<&2, U32>, +b: Db, +d: Dev) -> Roff:
  match arm:
    case True{}:  alloc_copyout.osx(chunks, Db.offset(b), Dev.fd(d), d)
    case False{}: alloc_copyout.put(db_buf((b), (d)))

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




# `range(0, total_copy_size, seg_len)` -- the segment COUNT, which is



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



# TODO(p3) ops_disk.py:105  symbol=disk_read  -- the two while-loops of the io_uring arm.


