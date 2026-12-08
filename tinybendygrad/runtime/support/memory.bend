#     arithmetic (tinygrad/runtime/support/memory.py:11-12 symbol=view) `view`, `BumpAllocator`

import Base
import ../../helpers.bend as H
import ./trace.bend as T
type Tr is Data:
  Tr{calls: List<&2, T.Call>, next: U32, refused: Bool, nth: U32, at: U32}
def Tr.of() -> Tr: Tr{Nil{}, 0, False{}, 0, 0}
def Tr.calls(t: Tr) -> List<&2, T.Call>:
  match t:
    case Tr{calls, next, refused, nth, at}: calls
def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next, refused, nth, at}: next
def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, refused, nth, at}: refused
def Tr.fail_at(t: Tr, n: U32) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}: Tr{calls, next, refused, nth, n}
def Tr.here(t: Tr) -> U32: Tr.next(t)
def Tr.emit.go(+refused: Bool, k: U32, arg: U32, +calls: List<&2, T.Call>,
               +next: U32, nth: U32, at: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{k, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), refused, nth, at}
def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}:
      Tr.emit.go(refused, k, arg, calls, next, nth, at)
def Tr.refuse.go(+refused: Bool, +nth: U32, +at: U32) -> Tr:
  Tr{Nil{}, 0, Bool.or(refused, U32.is_eq(U32.add(nth, 1), at)),
     Bool.pick(U32, refused, nth, U32.add(nth, 1)), at}
def Tr.refuse(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}: Tr.refuse.go(refused, nth, at)
# the TRUNCATION length a refusal shows up as: how many calls there are at all.
def Tr.seen(t: Tr) -> U32: U32.from_nat(List.length(&2, T.Call, Tr.calls(t)))
def Tr.seq(t: Tr, pat: List<&2, T.Call>) -> Bool: T.Tr.has(Tr.calls(t), pat)

def TO_MV() -> U32: 1
def TO_MV_CAST() -> U32: 2
# :9, :10 -- `self.mv[k]` and, for a non-'B' fmt, `.tolist()` on the result.
def MMIO_INDEX() -> U32: 3
# :136, :148, :171, :215 -- `pt.valid(i)`
def PT_VALID() -> U32: 4
def PT_IS_PAGE() -> U32: 5
def PT_ENTRY() -> U32: 6
# :141 -- `pt.address(i)`
def PT_ADDRESS() -> U32: 7
# :169 -- `pt.supports_huge_page(paddr+off)`
def PT_SUPPORTS_HUGE() -> U32: 8
def PT_SET_ENTRY() -> U32: 9
# :141, :193 -- `pt_t(dev, addr, lv=)`
def PT_T() -> U32: 10
def MM_PALLOC() -> U32: 11
# :149, :288 -- `self.dev.mm.pfree(paddr, ptable=True)`
def MM_PFREE() -> U32: 12
# :285 -- `self.dev.vram[paddr:paddr+size] = bytes(size)`. The zeroing write.
def VRAM_ZERO() -> U32: 13
def MM_DEBUG_PRINT() -> U32: 14
def ON_RANGE_MAPPED() -> U32: 15

# memory.py:253, :249, :284 -- `round_up(size, 0x1000)`, the physical page.
def PAGE_4K() -> U32: 4096
# memory.py:202 -- the `- 12` in `_frag_size`. The fragment table starts at
def FRAG_UNIT_SHIFT() -> U32: 12
# memory.py:7 -- `__init__(self, addr, nbytes, fmt='B')`, the DEFAULT cast.
def LOWBIT_ZERO_64() -> H.I64: H.i64_of_hi_lo(2147483648, 0)
def LOWBIT_ZERO() -> U32: 2147483648
# memory.py:33 -- `block_size:int=16` and `lv2_cnt:int=16`.
def TLSF_DEF_BLOCK() -> U32: 16
def TLSF_DEF_LV2_CNT() -> U32: 16
# memory.py:182 -- `va_allocator = TLSFAllocator((1 << 44), base=0x200000000000)`.
def VA_ALLOC_SIZE() -> H.I64: H.i64_of_hi_lo(4096, 0)
def VA_ALLOC_BASE() -> H.I64: H.i64_of_hi_lo(8192, 0)
# memory.py:193, :138 -- the page-table allocation size, `palloc(0x1000, ...)`.
def PT_ALLOC_SIZE() -> U32: 4096

# `MMIOInterface` -- memory.py:6-12. A REGISTER WINDOW over a device address,
type Mv is Data:
  Mv{h: U32, addr: U32, nbytes: U32, fmt: U32}
def Mv.h(m: Mv) -> U32:
  match m:
    case Mv{h, addr, nbytes, fmt}: h
def Mv.addr(m: Mv) -> U32:
  match m:
    case Mv{h, addr, nbytes, fmt}: addr
def Mv.nbytes(m: Mv) -> U32:
  match m:
    case Mv{h, addr, nbytes, fmt}: nbytes
def Mv.fmt(m: Mv) -> U32:
  match m:
    case Mv{h, addr, nbytes, fmt}: fmt
def mmio_of(h: U32, addr: U32, nbytes: U32, fmt: U32) -> Mv: Mv{h, addr, nbytes, fmt}
# :7 -- `to_mv(addr, nbytes).cast(fmt)` is TWO calls in that order, and the
type MvT is Data:
  MvT{m: Mv, t: Tr}
def MvT.m(x: MvT) -> Mv:
  match x:
    case MvT{m, t}: m

def MvT.t(x: MvT) -> Tr:
  match x:
    case MvT{m, t}: t

def mmio_cast2(h: U32, addr: U32, nbytes: U32, fmt: U32, +t: Tr) -> MvT:
  MvT{mmio_of(h, addr, nbytes, fmt), t}
# the second call: `.cast(fmt)`, recorded on the handle the first returned.
def mmio_cast.go(+m: Mv, +t: Tr) -> MvT:
  mmio_cast2(Mv.h(m), Mv.addr(m), Mv.nbytes(m), Mv.fmt(m), Tr.emit(TO_MV_CAST(), Mv.fmt(m), t))
# the first call: `to_mv(addr, nbytes)`, and `arg` is the LENGTH.
def mmio_cast(+m: Mv, +t: Tr) -> MvT:
  mmio_cast.go(m, Tr.emit(TO_MV(), Mv.nbytes(m), t))
def mmio_make.go(h: U32, addr: U32, nbytes: U32, fmt: U32, +t: Tr) -> MvT:
  mmio_cast(mmio_of(h, addr, nbytes, fmt), t)
def mmio_make_t(+t: Tr, addr: U32, nbytes: U32, fmt: U32) -> MvT:
  mmio_make.go(Tr.here(t), addr, nbytes, fmt, t)
def mmio_make(+t: Tr, addr: U32, nbytes: U32, fmt: U32) -> Mv:
  MvT.m(mmio_make_t(t, addr, nbytes, fmt))
# `struct.calcsize` as a table, BOTH directions. `size -> fmt` is a SEARCH and
type Csz is Data:
  Csz{sz: U32, fmt: String}
def csz_of(sz: U32, fmt: String) -> Csz: Csz{sz, fmt}
def Csz.sz(c: Csz) -> U32:
  match c:
    case Csz{sz, fmt}: sz
def Csz.fmt(c: Csz) -> String:
  match c:
    case Csz{sz, fmt}: fmt
def calcsizes() -> List<&2, Csz>:
  [csz_of(1, "B"), csz_of(1, "b"), csz_of(2, "H"), csz_of(2, "h"), csz_of(4, "I"),
   csz_of(4, "i"), csz_of(8, "Q"), csz_of(8, "q"), csz_of(4, "f"), csz_of(8, "d"),
   csz_of(1, "?"), csz_of(8, "2I"), csz_of(4, "4B"), csz_of(4, "2H"), csz_of(8, "8B"),
   csz_of(6, "I2B"), csz_of(12, "3I"), csz_of(16, "16B"), csz_of(24, "6I"),
   csz_of(32, "32B"), csz_of(48, "12I"), csz_of(16, "2d"), csz_of(16, "4f")]
def csz.go(+cs: List<&2, Csz>, +acc: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}: acc
    case c <> t: csz.go(t, List.append(&2, U32, acc, [Csz.sz(c)]))
def cfmt.go(+cs: List<&2, Csz>, +acc: List<&2, String>) -> List<&2, String>:
  match cs:
    case Nil{}: acc
    case c <> t: cfmt.go(t, List.append(&2, String, acc, [Csz.fmt(c)]))
def calcsizes_sizes() -> List<&2, U32>: csz.go(calcsizes(), Nil{})
# the 0 a lookup miss answers, named so it cannot be confused with a fmt of
def fmt_absent() -> U32: 0
def sz_ix(m: Maybe<&2, U32>) -> U32:
  match m:
    case None{}: fmt_absent()
    case Some{+i}: i
# `Nat` -> `U32`, and `0n` -> `fmt_absent`. One collapse for both searches.
def nat_ix(n: Nat) -> U32:
  match n:
    case 0n: fmt_absent()
    case 1n+p: U32.from_nat(p)
def is_zero_nat(n: Nat) -> Bool: Nat.is_eq(n, 0n)
def cfmt_sz.step.pick(+acc: Nat, +now_n: Nat, +missed: Nat) -> Nat:
  Bool.pick(Nat, is_zero_nat(acc), Bool.pick(Nat, is_zero_nat(missed), missed, now_n), acc)
def cfmt_sz.step(+found: Nat, here: U32, want: U32, c: Csz) -> Nat:
  cfmt_sz.step.pick(found, Nat.add(1n, U32.to_nat(here)),
    Bool.pick(Nat, U32.is_eq(Csz.sz(c), want), 1n, 0n))
def cfmt_sz.go(+cs: List<&2, Csz>, +want: U32, +at: U32, acc: Nat) -> Nat:
  match cs:
    case Nil{}: acc
    case c <> t: cfmt_sz.go(t, want, U32.add(at, 1), cfmt_sz.step(acc, at, want, c))
def cfmt_name.step.pick(+acc: Nat, +now_n: Nat, +missed: Nat) -> Nat:
  Bool.pick(Nat, is_zero_nat(acc), Bool.pick(Nat, is_zero_nat(missed), missed, now_n), acc)
def cfmt_name.step(+found: Nat, here: U32, want: String, c: Csz) -> Nat:
  cfmt_name.step.pick(found, Nat.add(1n, U32.to_nat(here)),
    Bool.pick(Nat, String.eq(Csz.fmt(c), want), 1n, 0n))
def cfmt_name.go(+cs: List<&2, Csz>, +want: String, +at: U32, acc: Nat) -> Nat:
  match cs:
    case Nil{}: acc
    case c <> t: cfmt_name.go(t, want, U32.add(at, 1), cfmt_name.step(acc, at, want, c))
def fmt_ix_name(want: String) -> U32: nat_ix(cfmt_name.go(calcsizes(), want, 0, 0n))
def mmio_def_fmt() -> U32: fmt_ix_name("B")
def calcsize_i(i: U32) -> U32: sz_ix(List.get(&2, U32, calcsizes_sizes(), U32.to_nat(i)))

# `BumpAllocator` -- memory.py:14-21. THE MONOTONE BUMP, and it is the whole
type Bump is Data:
  Bump{size: U32, ptr: U32, base: U32, wrap: Bool}
def Bump.size(b: Bump) -> U32:
  match b:
    case Bump{size, ptr, base, wrap}: size
def Bump.ptr(b: Bump) -> U32:
  match b:
    case Bump{size, ptr, base, wrap}: ptr
def Bump.base(b: Bump) -> U32:
  match b:
    case Bump{size, ptr, base, wrap}: base
def Bump.wrap(b: Bump) -> Bool:
  match b:
    case Bump{size, ptr, base, wrap}: wrap
def bump_at(b: Bump, ptr: U32) -> Bump:
  match b:
    case Bump{size, _, base, wrap}: Bump{size, ptr, base, wrap}
def bump_round(a: U32, +q: U32) -> U32: U32.mul(U32.div(U32.add(a, U32.sub(q, 1)), q), q)
def bump_overflow(+b: Bump, size: U32, align: U32) -> Bool:
  U32.is_gt(U32.add(bump_round(Bump.ptr(b), align), size), Bump.size(b))
def bump_wrap_ptr() -> U32: 0
# :20-21 -- the aligned offset is `res` and `self.ptr` is `res + size`.
def bump_res(b: Bump, align: U32) -> U32: bump_round(Bump.ptr(b), align)
def bump_end(res: U32, size: U32) -> U32: U32.add(res, size)
def bump_addr(base: U32, res: U32) -> U32: U32.add(base, res)
type BumpR is Data:
  BumpR{b: Bump, refused: Bool, res: U32}
def BumpR.b(r: BumpR) -> Bump:
  match r:
    case BumpR{b, refused, res}: b
def BumpR.refused(r: BumpR) -> Bool:
  match r:
    case BumpR{b, refused, res}: refused
def BumpR.res(r: BumpR) -> U32:
  match r:
    case BumpR{b, refused, res}: res
def bump_take(+b: Bump, size: U32, +align: U32) -> BumpR:
  BumpR{bump_at(b, bump_end(bump_res(b, align), size)), False{}, bump_res(b, align)}
# the WRAP arm reduced to its two calls: reset the pointer to 0 and take.
def bump_wrapped(+b: Bump, size: U32, +align: U32) -> BumpR:
  bump_take(bump_at(b, bump_wrap_ptr()), size, align)
def bump_over(wrap: Bool, b: Bump, size: U32, align: U32) -> BumpR:
  match wrap:
    case True{}: bump_wrapped(b, size, align)
    case False{}: BumpR{b, True{}, 0}
def bump_try.go(over: Bool, +b: Bump, size: U32, align: U32) -> BumpR:
  match over:
    case True{}: bump_over(Bump.wrap(b), b, size, align)
    case False{}: bump_take(b, size, align)
def bump_try(+b: Bump, +size: U32, +align: U32) -> BumpR:
  bump_try.go(bump_overflow(b, size, align), b, size, align)
# the returned address is not the END, and `mem_bump_ptr_end_*` is the row that
def bump_ptr_of(+r: BumpR) -> U32: Bump.ptr(BumpR.b(r))
def bump_ptr_end(got: U32, want: U32) -> Bool: U32.is_eq(got, want)

# `AddrSpace` -- memory.py:119. `PHYS = enum.auto(); SYS = enum.auto(); PEER =
type Space is Data:
  Space{ix: U32, val: U32, nm: String}
def space_of(ix: U32, val: U32, nm: String) -> Space: Space{ix, val, nm}
def Space.ix(s: Space) -> U32:
  match s:
    case Space{ix, val, nm}: ix
def Space.val(s: Space) -> U32:
  match s:
    case Space{ix, val, nm}: val
def Space.nm(s: Space) -> String:
  match s:
    case Space{ix, val, nm}: nm
def aspaces() -> List<&2, Space>:
  [space_of(0, 1, "PHYS"), space_of(1, 2, "SYS"), space_of(2, 3, "PEER")]
def ASPACE_PHYS_VAL() -> U32: 1
def ASPACE_SYS_VAL() -> U32: 2
def ASPACE_PEER_VAL() -> U32: 3
def ASPACE_PHYS_IX() -> U32: 0
def ASPACE_SYS_IX() -> U32: 1
def ASPACE_PEER_IX() -> U32: 2
def Space.go_v(s: Maybe<&2, Space>) -> Space:
  match s:
    case None{}: space_of(fmt_absent(), fmt_absent(), "")
    case Some{+x}: x
def aspace_at_ix(ix: U32) -> Maybe<&2, Space>: List.get(&2, Space, aspaces(), U32.to_nat(ix))
def aspace_val_is_ix_plus1.go(+phys: Space) -> Bool:
  Bool.and(U32.is_eq(Space.val(phys), ASPACE_PHYS_VAL()),
           U32.is_eq(Space.ix(phys), ASPACE_PHYS_IX()))

# `VirtMapping` -- memory.py:121-122. THE field list, BY name, IN order, AND
type Vmap is Data:
  Vmap{va_addr: U32, size: U32, paddrs: List<&2, Pa>, aspace: U32, uncached: Bool, snooped: Bool}
type Pa is Data:
  Pa{paddr: U32, psize: U32}
def Pa.paddr(p: Pa) -> U32:
  match p:
    case Pa{paddr, psize}: paddr
def Pa.psize(p: Pa) -> U32:
  match p:
    case Pa{paddr, psize}: psize
def Vmap.va_addr(v: Vmap) -> U32:
  match v:
    case Vmap{va_addr, size, paddrs, aspace, uncached, snooped}: va_addr
def Vmap.size(v: Vmap) -> U32:
  match v:
    case Vmap{va_addr, size, paddrs, aspace, uncached, snooped}: size
def Vmap.paddrs(v: Vmap) -> List<&2, Pa>:
  match v:
    case Vmap{va_addr, size, paddrs, aspace, uncached, snooped}: paddrs
def Vmap.aspace(v: Vmap) -> U32:
  match v:
    case Vmap{va_addr, size, paddrs, aspace, uncached, snooped}: aspace
def Vmap.uncached(v: Vmap) -> Bool:
  match v:
    case Vmap{va_addr, size, paddrs, aspace, uncached, snooped}: uncached
def Vmap.snooped(v: Vmap) -> Bool:
  match v:
    case Vmap{va_addr, size, paddrs, aspace, uncached, snooped}: snooped
def psum.go(+ps: List<&2, Pa>, acc: U32) -> U32:
  match ps:
    case Nil{}: acc
    case p <> t: psum.go(t, U32.add(acc, Pa.psize(p)))
def vm_psize_sum(paddrs: List<&2, Pa>) -> U32: psum.go(paddrs, 0)
def vmap_all(vaddr: U32, size: U32, paddrs: List<&2, Pa>, aspace: U32, uncached: Bool, snooped: Bool) -> Vmap:
  Vmap{vaddr, size, paddrs, aspace, uncached, snooped}
def pcol.go(+ps: List<&2, Pa>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case p <> t: pcol.go(t, List.append(&2, U32, acc, [Pa.paddr(p)]))

# THE page-TABLE layout -- memory.py:186-188. THE two reversals.
def level_cnt(shifts: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, shifts))
def lvl_msb_last(shifts: List<&2, U32>, va_bits: U32) -> U32: U32.add(va_bits, 1)
def lvl_msb(+shifts: List<&2, U32>, va_bits: U32) -> List<&2, U32>:
  List.append(&2, U32, shifts, [lvl_msb_last(shifts, va_bits)])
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
# THE INVARIANT: `pte_cnt[lv] * pte_covers[lv] == pte_covers[lv-1]`. It is the
def sz_of(m: Maybe<&2, U32>) -> U32:
  match m:
    case None{}: fmt_absent()
    case Some{+x}: x
# THE THREE NUMBERS AND NOTHING ELSE. A `Maybe` cannot be `+`, so "test it and
type Lad is Data:
  Lad{c: U32, n: U32, u: U32}
def has_sz(x: U32) -> Bool: Bool.not(U32.is_eq(x, fmt_absent()))
def lad_of(c: Maybe<&2, U32>, n: Maybe<&2, U32>, u: Maybe<&2, U32>) -> Lad:
  Lad{sz_of(c), sz_of(n), sz_of(u)}
def Lad.c(l: Lad) -> U32:
  match l:
    case Lad{c, n, u}: c
def Lad.n(l: Lad) -> U32:
  match l:
    case Lad{c, n, u}: n
def Lad.u(l: Lad) -> U32:
  match l:
    case Lad{c, n, u}: u
def ladder_hit.go(+c: U32, +n: U32, +u: U32) -> Bool:
  Bool.pick(Bool, Bool.and(Bool.and(has_sz(c), has_sz(n)), has_sz(u)),
    U32.is_eq(U32.mul(c, n), u), False{})
def ladder_hit(+l: Lad) -> Bool: ladder_hit.go(Lad.c(l), Lad.n(l), Lad.u(l))
def pte_ladder.go(+cov: List<&2, U32>, +cnt: List<&2, U32>, +lv: U32) -> Bool:
  ladder_hit(lad_of(List.get(&2, U32, cov, U32.to_nat(lv)),
                    List.get(&2, U32, cnt, U32.to_nat(lv)),
                    List.get(&2, U32, cov, U32.to_nat(U32.sub(lv, 1)))))

# `_frag_size` -- memory.py:195-202. THE TLB FRAGMENT SIZE, and it is the single
def frag_lowbit(+x: U32) -> U32: U32.and(x, U32.add(U32.not(x), 1))
def frag_va_div(+va: U32) -> U32: Bool.pick(U32, U32.is_gt(va, 0), frag_lowbit(va), LOWBIT_ZERO())
def frag_sz_div(sz: U32) -> U32: frag_lowbit(sz)
def bitlen1.lg(x: U32) -> U32: U32.from_nat(U32.log2(x))
def bitlen1.go(+x: U32, +lg: U32) -> U32: Bool.pick(U32, U32.is_zero(x), 0, U32.add(lg, 1))
def bitlen1(+x: U32) -> U32: bitlen1.go(x, bitlen1.lg(x))
def frag_sz_max(sz: U32) -> U32: shl1(U32.sub(bitlen1(sz), 1))
def u32_min(+a: U32, +b: U32) -> U32: Bool.pick(U32, U32.is_le(a, b), a, b)
def frag_min(+va: U32, +sz: U32, must_cover: Bool) -> U32:
  Bool.pick(U32, must_cover, u32_min(frag_va_div(va), frag_sz_div(sz)),
            u32_min(frag_va_div(va), frag_sz_max(sz)))
def vm_free_paddrs(+v: Vmap) -> List<&2, U32>: pcol.go(Vmap.paddrs(v), Nil{})
def usum.go(+xs: List<&2, U32>, acc: U32) -> U32:
  match xs:
    case Nil{}: acc
    case x <> t: usum.go(t, U32.add(acc, x))
def vm_loops_opposite.go(paddrs: List<&2, U32>, psize_sum: U32) -> Bool:
  Bool.not(U32.is_eq(usum.go(paddrs, 0), psize_sum))
