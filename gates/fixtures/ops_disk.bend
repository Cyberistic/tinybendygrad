# gates/fixtures/ops_disk.bend -- the instrument moved out of `tinybendygrad/runtime/ops_disk.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_disk.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/device.bend as DV
import ./../../tinybendygrad/runtime/support/trace.bend as T

def open_flags(osx: Bool, direct: U32) -> U32:
  U32.or(P.O_RDWR(), U32.or(Bool.pick(U32, (osx), 512, 64), direct))

def MAP_SHARED() -> U32: 1

def mem_flags(osx: Bool) -> U32:
  Bool.pick(U32, osx, MAP_SHARED(),
            U32.or(MAP_SHARED(), U32.or(32768, 8192)))

def madv_hp(osx: Bool) -> U32: Bool.pick(U32, osx, 0, 14)

def pagesize(osx: Bool) -> U32:
  Bool.pick(U32, osx, 16384, 4096)

def K_OPEN() -> U32: 6              # :34

def Sh.sz(s: P.Sh) -> U32:
  match s:
    case P.Sh{sz, seg, total, fd_off, devsize}: sz

def Sh.seg(s: P.Sh) -> U32:
  match s:
    case P.Sh{sz, seg, total, fd_off, devsize}: seg

def Sh.total(s: P.Sh) -> U32:
  match s:
    case P.Sh{sz, seg, total, fd_off, devsize}: total

def Sh.fd_off(s: P.Sh) -> U32:
  match s:
    case P.Sh{sz, seg, total, fd_off, devsize}: fd_off

def seq_eq(t: T.Tr, pat: List<&2, T.Call>) -> Bool:
  P.u32_list_eq(T.Tr.pairs(T.Tr.calls(t)), T.Tr.pairs(pat))

def Dev.size(d: P.Dev) -> U32:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: size

def Dev.has_size(d: P.Dev) -> Bool:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: hs

def Dev.has_fd(d: P.Dev) -> Bool:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: hf

def Dev.refcount(d: P.Dev) -> U32:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: rc

def Dev.osx(d: P.Dev) -> Bool:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: osx

def Dev.direct(d: P.Dev) -> U32:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: dr

def Dev.blockdev(d: P.Dev) -> Bool:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: bd

def Dev.madv(d: P.Dev) -> Bool:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: mv

def Dev.stsize(d: P.Dev) -> U32:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}: ss

def dsk_filename(name: String) -> String:
  String.drop(name, String.length("disk:"))

def Lst.acc(s: P.Lst) -> List<&2, Char>:
  match s:
    case P.Lst{seen, acc}: acc

def Lst.step(+cut: Bool, c: Char, s: P.Lst) -> P.Lst:
  match s:
    case P.Lst{seen, +acc}:
      +keep: Bool = Bool.or(seen, Bool.not(cut))
      P.Lst{keep, Bool.pick(List<&2, Char>, keep,
                          List.append(&2, Char, acc, [c]), acc)}

def Lst.drop(cs: List<&2, Char>, +s: P.Lst) -> List<&2, Char>:
  match cs:
    case Nil{}: Lst.acc(s)
    case +c <> t: Lst.drop(t, Lst.step(Char.is_eq(c, P.SLASH()), c, s))

def dsk_lstrip(s: String) -> String:
  String.from_list(Lst.drop(String.to_list(s), P.Lst{False{}, Nil{}}))

def dev_is_shm(name: String, win: Bool) -> Bool:
  Bool.and(Bool.not(win), String.starts_with(dsk_filename(name), "shm:"))

def dev_is_open(+d: P.Dev) -> Bool: Bool.and(Dev.has_size(d), P.Dev.has_mem(d))

def dev_warm(d: P.Dev) -> P.Dev:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      P.Dev{name, size, hs, fd, hf, U32.add(rc, 1), hm, tr, io, osx, win, dr, bd,
          mv, ss, t}

def dev_have_mem(d: P.Dev) -> P.Dev:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      P.Dev{name, size, hs, fd, hf, rc, True{}, tr, io, osx, win, dr, bd, mv, ss, t}

def dev_shm.on(+size: U32, +d: P.Dev) -> P.Dev:
  +fd: U32 = T.Tr.here(P.Dev.tr(d))
  dev_have_mem(P.dev_put(d, T.Tr.emit(4, fd,
    T.Tr.emit(3, mem_flags(Dev.osx(d)),
      T.Tr.emit(2, 384, P.Dev.tr(d))))))

def dev_fd(f: U32, d: P.Dev) -> P.Dev:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      P.Dev{name, size, hs, f, True{}, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}

def dev_file.open.at(+dr: U32, +osx: Bool, +d: P.Dev) -> P.Dev:
  +f: U32 = T.Tr.here(P.Dev.tr(d))
  +e: P.Dev = P.dev_put(d, T.Tr.emit(5, open_flags(osx, dr), P.Dev.tr(d)))
  dev_fd(f, P.dev_put(e, T.Tr.emit(K_OPEN(), open_flags(osx, 0), P.Dev.tr(e))))

def dev_file.trunc.go(trunc: Bool, +size: U32, +d: P.Dev) -> P.Dev:
  match trunc:
    case True{}:
      P.dev_put(d, T.Tr.emit(8, size,
        T.Tr.emit(7, Dev.stsize(d), P.Dev.tr(d))))
    case False{}:
      P.dev_put(d, T.Tr.emit(7, Dev.stsize(d), P.Dev.tr(d)))

def dev_file.trunc.at(block: Bool, trunc: Bool, +size: U32, +d: P.Dev) -> P.Dev:
  match block:
    case True{}:  d
    case False{}: dev_file.trunc.go(trunc, size, d)

def dev_file.at(block: Bool, +size: U32, +d: P.Dev) -> P.Dev:
  +osx: Bool = Dev.osx(d)
  +e: P.Dev = dev_file.trunc.at(block, U32.is_lt(Dev.stsize((d)), (size)), size,
                             dev_file.open.at(Dev.direct(d), osx, d))
  dev_have_mem(P.dev_put(e, T.Tr.emit(P.K_MMAP(), size, P.Dev.tr(e))))

def dev_sized(+size: U32, d: P.Dev) -> P.Dev:
  match d:
    case P.Dev{name, _, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      P.Dev{name, size, True{}, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}

def dev_bumped(d: P.Dev) -> P.Dev:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      P.Dev{name, size, hs, fd, hf, U32.add(rc, 1), hm, tr, io, osx, win, dr, bd,
          mv, ss, t}

def dev_finish.on(+size: U32, d: P.Dev) -> P.Dev:
  +e: P.Dev = dev_sized(size, d)
  dev_bumped(P.dev_put(e, T.Tr.emit(9, madv_hp(Dev.osx(e)), P.Dev.tr(e))))

def dev_finish.at(madv: Bool, +size: U32, +d: P.Dev) -> P.Dev:
  Bool.pick(P.Dev, madv, dev_finish.on(size, d), dev_bumped(dev_sized((size), (d))))

def dev_might_open.cold.at(shm: Bool, +size: U32, +d: P.Dev) -> P.Dev:
  match shm:
    case True{}:
      dev_finish.at(Dev.madv(d), size, dev_shm.on(size, d))
    case False{}:
      dev_finish.at(Dev.madv(d), size,
                    dev_file.at(Dev.blockdev(d), size, d))

def dev_might_open.body.at(open: Bool, shm: Bool, +size: U32, +d: P.Dev) -> P.Dev:
  match open:
    case True{}:  dev_warm(d)
    case False{}: dev_might_open.cold.at(shm, size, d)

def dev_might_open.at(shm: Bool, fits: Bool, +size: U32, +d: P.Dev) -> P.Dev:
  match fits:
    case True{}:  dev_might_open.body.at(dev_is_open(d), shm, size, d)
    case False{}: P.dev_put(d, P.Tr.refuse(P.Dev.tr(d)))

def dev_might_open(+size: U32, +d: P.Dev) -> P.Dev:
  match d:
    case P.Dev{_name, _size, _has_size, _fd, _has_fd, _refcount, _has_mem, _tried, _ioring, _osx, win, _direct, _blockdev, _madv, _stsize, _t}:
      dev_might_open.at(dev_is_shm(P.Dev.name(d), win), Bool.or(Bool.not(Dev.has_size(d)), U32.is_le(size, Dev.size(d))), size, d)

def dev_dropped(d: P.Dev) -> P.Dev:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      P.Dev{name, size, hs, fd, hf, U32.sub(rc, 1), hm, tr, io, osx, win, dr, bd,
          mv, ss, t}

def dev_closed(d: P.Dev) -> P.Dev:
  match d:
    case P.Dev{name, size, hs, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}:
      P.Dev{name, 0, False{}, fd, hf, rc, hm, tr, io, osx, win, dr, bd, mv, ss, t}

def dev_might_close.at(zero: Bool, +d: P.Dev) -> P.Dev:
  match zero:
    case True{}:  dev_closed(Bool.pick(P.Dev, (P.Dev.has_mem(d)), P.dev_put((Bool.pick(P.Dev, (Dev.has_fd(d)), P.dev_put(d, T.Tr.emit(4, P.Dev.fd(d), P.Dev.tr(d))), d)), T.Tr.emit(10, Dev.size((Bool.pick(P.Dev, (Dev.has_fd(d)), P.dev_put(d, T.Tr.emit(4, P.Dev.fd(d), P.Dev.tr(d))), d))), P.Dev.tr((Bool.pick(P.Dev, (Dev.has_fd(d)), P.dev_put(d, T.Tr.emit(4, P.Dev.fd(d), P.Dev.tr(d))), d))))), (Bool.pick(P.Dev, (Dev.has_fd(d)), P.dev_put(d, T.Tr.emit(4, P.Dev.fd(d), P.Dev.tr(d))), d))))
    case False{}: d

def dev_might_close(+d: P.Dev) -> P.Dev:
  +e: P.Dev = dev_dropped(d)
  dev_might_close.at(U32.is_zero(Dev.refcount(e)), e)

def shard_minor(off: U32, osx: Bool) -> U32: U32.mod(off, pagesize(osx))

def shard_fd_off(+off: U32, osx: Bool) -> U32: U32.sub(off, shard_minor(off, osx))

def shard_total(size: U32, +off: U32, +osx: Bool) -> U32:
  H.round_up_u32(U32.add(size, shard_minor(off, osx)), pagesize(osx))

def shard_n(total: U32, +seg: U32) -> U32:
  Bool.pick(U32, U32.is_zero(seg), 0,
            U32.div(U32.add(total, U32.sub(seg, 1)), seg))

def shard_raw_third(off: U32, +sh: P.Sh) -> U32:
  match sh:
    case P.Sh{_sz, _seg, _total, _fd_off, devsize}:
      U32.sub(U32.sub(devsize, Sh.fd_off(sh)), off)

def shard_read(+off: U32, +sh: P.Sh) -> U32:
  U32.min(U32.min(Sh.seg(sh), U32.sub(Sh.total(sh), off)), shard_raw_third(off, sh))

def shard.go(rem: Nat, +off: U32, +cin: U32, +moff: U32, +sh: P.Sh, +d: P.Dev,
             acc: List<&2, P.Seg>) -> P.ShOut:
  match rem:
    case 0n: P.ShOut{acc, d}
    case 1n+m:
      +rd: U32 = shard_read(off, sh)
      +rl: U32 = U32.min(U32.sub(rd, moff), U32.sub(Sh.sz(sh), cin))
      sg: P.Seg = P.Seg{off, rd, cin, moff, rl}
      shard.go(m, U32.add(off, Sh.seg(sh)), U32.add(cin, rl), 0, sh,
               P.dev_put(d, T.Tr.emit(P.K_COPYOUT(), rd, P.Dev.tr(d))),
               List.append(&2, P.Seg, acc, [sg]))

def shard_at(+seg_len: U32, +size: U32, +off: U32, devsize: U32, +osx: Bool,
             d: P.Dev) -> P.ShOut:
  +tot: U32 = shard_total(size, off, osx)
  shard.go(U32.to_nat(shard_n(tot, seg_len)), 0, 0, shard_minor(off, osx),
           P.Sh{size, seg_len, tot, shard_fd_off(off, osx), devsize}, d, Nil{})

def shard_ioring(seg_len: U32, size: U32, off: U32, devsize: U32, +osx: Bool,
                 +d: P.Dev) -> P.ShOut:
  shard_at(seg_len, size, off, devsize, osx,
           P.dev_put(d, T.Tr.emit(18, 1,
             T.Tr.emit(17, 0, P.Dev.tr(d)))))

def shard.at(go: Bool, +seg_len: U32, +size: U32, +off: U32, +devsize: U32,
             +osx: Bool, +d: P.Dev) -> P.ShOut:
  match go:
    case True{}:  shard_ioring(seg_len, size, off, devsize, osx, d)
    case False{}: shard_at(seg_len, size, off, devsize, osx, d)
