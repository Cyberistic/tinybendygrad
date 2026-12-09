# gates/fixtures/memory.bend -- the instrument moved out of `tinybendygrad/runtime/support/memory.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/memory.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/runtime/support/trace.bend as T

def Tr.fail_at(t: P.Tr, n: U32) -> P.Tr:
  match t:
    case P.Tr{calls, next, refused, nth, at}: P.Tr{calls, next, refused, nth, n}

def Tr.seen(t: P.Tr) -> U32: U32.from_nat(List.length(&2, T.Call, P.Tr.calls(t)))

def Tr.seq(t: P.Tr, pat: List<&2, T.Call>) -> Bool: T.Tr.has(P.Tr.calls(t), pat)

def PT_VALID() -> U32: 4

def PAGE_4K() -> U32: 4096

def LOWBIT_ZERO_64() -> H.I64: H.i64_of_hi_lo(2147483648, 0)

def VA_ALLOC_SIZE() -> H.I64: H.i64_of_hi_lo(4096, 0)

def VA_ALLOC_BASE() -> H.I64: H.i64_of_hi_lo(8192, 0)

def Mv.h(m: P.Mv) -> U32:
  match m:
    case P.Mv{h, addr, nbytes, fmt}: h

def Mv.addr(m: P.Mv) -> U32:
  match m:
    case P.Mv{h, addr, nbytes, fmt}: addr

def Mv.nbytes(m: P.Mv) -> U32:
  match m:
    case P.Mv{h, addr, nbytes, fmt}: nbytes

def Mv.fmt(m: P.Mv) -> U32:
  match m:
    case P.Mv{h, addr, nbytes, fmt}: fmt

def mmio_of(h: U32, addr: U32, nbytes: U32, fmt: U32) -> P.Mv: P.Mv{h, addr, nbytes, fmt}

def mmio_cast.go(+m: P.Mv, +t: P.Tr) -> P.MvT:
  P.MvT{mmio_of((Mv.h(m)), (Mv.addr(m)), (Mv.nbytes(m)), (Mv.fmt(m))), (P.Tr.emit(2, Mv.fmt(m), t))}

def mmio_cast(+m: P.Mv, +t: P.Tr) -> P.MvT:
  mmio_cast.go(m, P.Tr.emit(1, Mv.nbytes(m), t))

def mmio_make_t(+t: P.Tr, addr: U32, nbytes: U32, fmt: U32) -> P.MvT:
  mmio_cast(mmio_of(P.Tr.here(t), addr, nbytes, fmt), t)

def csz_of(sz: U32, fmt: String) -> P.Csz: P.Csz{sz, fmt}

def calcsizes() -> List<&2, P.Csz>:
  [csz_of(1, "B"), csz_of(1, "b"), csz_of(2, "H"), csz_of(2, "h"), csz_of(4, "I"),
   csz_of(4, "i"), csz_of(8, "Q"), csz_of(8, "q"), csz_of(4, "f"), csz_of(8, "d"),
   csz_of(1, "?"), csz_of(8, "2I"), csz_of(4, "4B"), csz_of(4, "2H"), csz_of(8, "8B"),
   csz_of(6, "I2B"), csz_of(12, "3I"), csz_of(16, "16B"), csz_of(24, "6I"),
   csz_of(32, "32B"), csz_of(48, "12I"), csz_of(16, "2d"), csz_of(16, "4f")]

def csz.go(+cs: List<&2, P.Csz>, +acc: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}: acc
    case +c <> t:
      match c:
        case P.Csz{sz, _fmt}:
          csz.go(t, List.append(&2, U32, acc, [sz]))

def cfmt.go(+cs: List<&2, P.Csz>, +acc: List<&2, String>) -> List<&2, String>:
  match cs:
    case Nil{}: acc
    case +c <> t:
      match c:
        case P.Csz{_sz, fmt}:
          cfmt.go(t, List.append(&2, String, acc, [fmt]))

def calcsizes_sizes() -> List<&2, U32>: csz.go(calcsizes(), Nil{})

def sz_ix(m: Maybe<&2, U32>) -> U32:
  match m:
    case None{}: 0
    case Some{+i}: i

def nat_ix(n: Nat) -> U32:
  match n:
    case 0n: 0
    case 1n+p: U32.from_nat(p)

def is_zero_nat(n: Nat) -> Bool: Nat.is_eq(n, 0n)

def cfmt_sz.step.pick(+acc: Nat, +now_n: Nat, +missed: Nat) -> Nat:
  Bool.pick(Nat, is_zero_nat(acc), Bool.pick(Nat, is_zero_nat(missed), missed, now_n), acc)

def cfmt_sz.step(+found: Nat, here: U32, want: U32, c: P.Csz) -> Nat:
  match c:
    case P.Csz{sz, _fmt}:
      cfmt_sz.step.pick(found, Nat.add(1n, U32.to_nat(here)),
        Bool.pick(Nat, U32.is_eq(sz, want), 1n, 0n))

def cfmt_sz.go(+cs: List<&2, P.Csz>, +want: U32, +at: U32, acc: Nat) -> Nat:
  match cs:
    case Nil{}: acc
    case c <> t: cfmt_sz.go(t, want, U32.add(at, 1), cfmt_sz.step(acc, at, want, c))

def cfmt_name.step.pick(+acc: Nat, +now_n: Nat, +missed: Nat) -> Nat:
  Bool.pick(Nat, is_zero_nat(acc), Bool.pick(Nat, is_zero_nat(missed), missed, now_n), acc)

def cfmt_name.step(+found: Nat, here: U32, want: String, c: P.Csz) -> Nat:
  match c:
    case P.Csz{_sz, fmt}:
      cfmt_name.step.pick(found, Nat.add(1n, U32.to_nat(here)),
        Bool.pick(Nat, String.eq(fmt, want), 1n, 0n))

def cfmt_name.go(+cs: List<&2, P.Csz>, +want: String, +at: U32, acc: Nat) -> Nat:
  match cs:
    case Nil{}: acc
    case c <> t: cfmt_name.go(t, want, U32.add(at, 1), cfmt_name.step(acc, at, want, c))

def fmt_ix_name(want: String) -> U32: nat_ix(cfmt_name.go(calcsizes(), want, 0, 0n))

def mmio_def_fmt() -> U32: fmt_ix_name("B")

def calcsize_i(i: U32) -> U32: sz_ix(List.get(&2, U32, calcsizes_sizes(), U32.to_nat(i)))

def Bump.size(b: P.Bump) -> U32:
  match b:
    case P.Bump{size, ptr, base, wrap}: size

def Bump.ptr(b: P.Bump) -> U32:
  match b:
    case P.Bump{size, ptr, base, wrap}: ptr

def Bump.wrap(b: P.Bump) -> Bool:
  match b:
    case P.Bump{size, ptr, base, wrap}: wrap

def bump_at(b: P.Bump, ptr: U32) -> P.Bump:
  match b:
    case P.Bump{size, _, base, wrap}: P.Bump{size, ptr, base, wrap}

def bump_round(a: U32, +q: U32) -> U32: U32.mul(U32.div(U32.add(a, U32.sub(q, 1)), q), q)

def bump_overflow(+b: P.Bump, size: U32, align: U32) -> Bool:
  U32.is_gt(U32.add(bump_round(Bump.ptr(b), align), size), Bump.size(b))

def bump_res(b: P.Bump, align: U32) -> U32: bump_round(Bump.ptr(b), align)

def bump_end(res: U32, size: U32) -> U32: U32.add(res, size)

def bump_addr(base: U32, res: U32) -> U32: U32.add(base, res)

def BumpR.b(r: P.BumpR) -> P.Bump:
  match r:
    case P.BumpR{b, refused, res}: b

def bump_take(+b: P.Bump, size: U32, +align: U32) -> P.BumpR:
  P.BumpR{bump_at(b, bump_end(bump_res(b, align), size)), False{}, bump_res(b, align)}

def bump_over(wrap: Bool, b: P.Bump, size: U32, align: U32) -> P.BumpR:
  match wrap:
    case True{}: bump_take(bump_at(b, 0), size, align)
    case False{}: P.BumpR{b, True{}, 0}

def bump_try.go(over: Bool, +b: P.Bump, size: U32, align: U32) -> P.BumpR:
  match over:
    case True{}: bump_over(Bump.wrap(b), b, size, align)
    case False{}: bump_take(b, size, align)

def bump_try(+b: P.Bump, +size: U32, +align: U32) -> P.BumpR:
  bump_try.go(bump_overflow(b, size, align), b, size, align)

def bump_ptr_of(+r: P.BumpR) -> U32: Bump.ptr(BumpR.b(r))

def bump_ptr_end(got: U32, want: U32) -> Bool: U32.is_eq(got, want)

def aspaces() -> List<&2, P.Space>:
  [P.space_of(0, 1, "PHYS"), P.space_of(1, 2, "SYS"), P.space_of(2, 3, "PEER")]

def ASPACE_SYS_IX() -> U32: 1

def aspace_at_ix(ix: U32) -> Maybe<&2, P.Space>: List.get(&2, P.Space, aspaces(), U32.to_nat(ix))

def Vmap.paddrs(v: P.Vmap) -> List<&2, P.Pa>:
  match v:
    case P.Vmap{va_addr, size, paddrs, aspace, uncached, snooped}: paddrs

def psum.go(+ps: List<&2, P.Pa>, acc: U32) -> U32:
  match ps:
    case Nil{}: acc
    case +p <> t:
      match p:
        case P.Pa{_paddr, psize}:
          psum.go(t, U32.add(acc, psize))

def vm_psize_sum(paddrs: List<&2, P.Pa>) -> U32: psum.go(paddrs, 0)

def vmap_all(vaddr: U32, size: U32, paddrs: List<&2, P.Pa>, aspace: U32, uncached: Bool, snooped: Bool) -> P.Vmap:
  P.Vmap{vaddr, size, paddrs, aspace, uncached, snooped}

def pcol.go(+ps: List<&2, P.Pa>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case +p <> t:
      match p:
        case P.Pa{paddr, _psize}:
          pcol.go(t, List.append(&2, U32, acc, [paddr]))

def level_cnt(shifts: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, shifts))

def lvl_msb(+shifts: List<&2, U32>, va_bits: U32) -> List<&2, U32>:
  List.append(&2, U32, shifts, [U32.add((va_bits), 1)])

def shl1(x: U32) -> U32: U32.shln(1, U32.to_nat(x))

def covers_raw.go(+xs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t: covers_raw.go(t, List.append(&2, U32, acc, [shl1(x)]))

def covers_raw(shifts: List<&2, U32>) -> List<&2, U32>: covers_raw.go(shifts, Nil{})

def rev.u32(xs: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: Nil{}
    case h <> t: List.append(&2, U32, rev.u32(t), [h])

def covers_of(shifts: List<&2, U32>) -> List<&2, U32>: rev.u32(covers_raw(shifts))

def cnts_raw.go(+msb: List<&2, U32>, +acc: List<&2, U32>, +last: U32) -> List<&2, U32>:
  match msb:
    case Nil{}: acc
    case x <> t: cnts_raw.go(t, List.append(&2, U32, acc, [shl1(U32.sub(x, last))]), x)

def cnts_raw(msb: List<&2, U32>) -> List<&2, U32>:
  match msb:
    case Nil{}: Nil{}
    case x <> t: cnts_raw.go(t, Nil{}, x)

def cnts_of(shifts: List<&2, U32>, va_bits: U32) -> List<&2, U32>:
  rev.u32(cnts_raw(lvl_msb(shifts, va_bits)))

def frag_lowbit(+x: U32) -> U32: U32.and(x, U32.add(U32.not(x), 1))

def frag_va_div(+va: U32) -> U32: Bool.pick(U32, U32.is_gt(va, 0), frag_lowbit(va), 2147483648)

def frag_sz_div(sz: U32) -> U32: frag_lowbit(sz)

def bitlen1(+x: U32) -> U32: Bool.pick(U32, U32.is_zero(x), 0, U32.add((U32.from_nat(U32.log2(x))), 1))

def frag_sz_max(sz: U32) -> U32: shl1(U32.sub(bitlen1(sz), 1))

def u32_min(+a: U32, +b: U32) -> U32: Bool.pick(U32, U32.is_le(a, b), a, b)

def frag_min(+va: U32, +sz: U32, must_cover: Bool) -> U32:
  Bool.pick(U32, must_cover, u32_min(frag_va_div(va), frag_sz_div(sz)),
            u32_min(frag_va_div(va), frag_sz_max(sz)))

def vm_free_paddrs(+v: P.Vmap) -> List<&2, U32>: pcol.go(Vmap.paddrs(v), Nil{})
