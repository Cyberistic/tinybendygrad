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

# :9, :10 -- `self.mv[k]` and, for a non-'B' fmt, `.tolist()` on the result.
# :136, :148, :171, :215 -- `pt.valid(i)`
# :141 -- `pt.address(i)`
# :169 -- `pt.supports_huge_page(paddr+off)`
# :141, :193 -- `pt_t(dev, addr, lv=)`
# :149, :288 -- `self.dev.mm.pfree(paddr, ptable=True)`
# :285 -- `self.dev.vram[paddr:paddr+size] = bytes(size)`. The zeroing write.
# memory.py:253, :249, :284 -- `round_up(size, 0x1000)`, the physical page.
# memory.py:202 -- the `- 12` in `_frag_size`. The fragment table starts at
# memory.py:7 -- `__init__(self, addr, nbytes, fmt='B')`, the DEFAULT cast.
# memory.py:33 -- `block_size:int=16` and `lv2_cnt:int=16`.
# memory.py:182 -- `va_allocator = TLSFAllocator((1 << 44), base=0x200000000000)`.
# memory.py:193, :138 -- the page-table allocation size, `palloc(0x1000, ...)`.
# `MMIOInterface` -- memory.py:6-12. A REGISTER WINDOW over a device address,
type Mv is Data:
  Mv{h: U32, addr: U32, nbytes: U32, fmt: U32}
# :7 -- `to_mv(addr, nbytes).cast(fmt)` is TWO calls in that order, and the
type MvT is Data:
  MvT{m: Mv, t: Tr}
def MvT.m(x: MvT) -> Mv:
  match x:
    case MvT{m, t}: m

def MvT.t(x: MvT) -> Tr:
  match x:
    case MvT{m, t}: t

# the second call: `.cast(fmt)`, recorded on the handle the first returned.
# the first call: `to_mv(addr, nbytes)`, and `arg` is the LENGTH.
# `struct.calcsize` as a table, BOTH directions. `size -> fmt` is a SEARCH and
type Csz is Data:
  Csz{sz: U32, fmt: String}
# the 0 a lookup miss answers, named so it cannot be confused with a fmt of
# `Nat` -> `U32`, and `0n` -> `fmt_absent`. One collapse for both searches.

# `BumpAllocator` -- memory.py:14-21. THE MONOTONE BUMP, and it is the whole
type Bump is Data:
  Bump{size: U32, ptr: U32, base: U32, wrap: Bool}
def Bump.base(b: Bump) -> U32:
  match b:
    case Bump{size, ptr, base, wrap}: base
# :20-21 -- the aligned offset is `res` and `self.ptr` is `res + size`.
type BumpR is Data:
  BumpR{b: Bump, refused: Bool, res: U32}
def BumpR.refused(r: BumpR) -> Bool:
  match r:
    case BumpR{b, refused, res}: refused
def BumpR.res(r: BumpR) -> U32:
  match r:
    case BumpR{b, refused, res}: res
# the WRAP arm reduced to its two calls: reset the pointer to 0 and take.
# the returned address is not the END, and `mem_bump_ptr_end_*` is the row that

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
def Space.go_v(s: Maybe<&2, Space>) -> Space:
  match s:
    case None{}: space_of(0, 0, "")
    case Some{+x}: x
def aspace_val_is_ix_plus1.go(+phys: Space) -> Bool:
  Bool.and(U32.is_eq(Space.val(phys), 1),
           U32.is_eq(Space.ix(phys), 0))

# `VirtMapping` -- memory.py:121-122. THE field list, BY name, IN order, AND
type Vmap is Data:
  Vmap{va_addr: U32, size: U32, paddrs: List<&2, Pa>, aspace: U32, uncached: Bool, snooped: Bool}
type Pa is Data:
  Pa{paddr: U32, psize: U32}
def Vmap.va_addr(v: Vmap) -> U32:
  match v:
    case Vmap{va_addr, size, paddrs, aspace, uncached, snooped}: va_addr
def Vmap.size(v: Vmap) -> U32:
  match v:
    case Vmap{va_addr, size, paddrs, aspace, uncached, snooped}: size
def Vmap.aspace(v: Vmap) -> U32:
  match v:
    case Vmap{va_addr, size, paddrs, aspace, uncached, snooped}: aspace
def Vmap.uncached(v: Vmap) -> Bool:
  match v:
    case Vmap{va_addr, size, paddrs, aspace, uncached, snooped}: uncached
def Vmap.snooped(v: Vmap) -> Bool:
  match v:
    case Vmap{va_addr, size, paddrs, aspace, uncached, snooped}: snooped

# THE page-TABLE layout -- memory.py:186-188. THE two reversals.
# THE INVARIANT: `pte_cnt[lv] * pte_covers[lv] == pte_covers[lv-1]`. It is the
def sz_of(m: Maybe<&2, U32>) -> U32:
  match m:
    case None{}: 0
    case Some{+x}: x
# THE THREE NUMBERS AND NOTHING ELSE. A `Maybe` cannot be `+`, so "test it and
type Lad is Data:
  Lad{c: U32, n: U32, u: U32}
def has_sz(x: U32) -> Bool: Bool.not(U32.is_eq(x, 0))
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
def pte_ladder.go(+cov: List<&2, U32>, +cnt: List<&2, U32>, +lv: U32) -> Bool:
  Bool.pick(Bool, Bool.and(Bool.and(has_sz((Lad.c((lad_of(List.get(&2, U32, cov, U32.to_nat(lv)),
                    List.get(&2, U32, cnt, U32.to_nat(lv)),
                    List.get(&2, U32, cov, U32.to_nat(U32.sub(lv, 1)))))))), has_sz((Lad.n((lad_of(List.get(&2, U32, cov, U32.to_nat(lv)),
                    List.get(&2, U32, cnt, U32.to_nat(lv)),
                    List.get(&2, U32, cov, U32.to_nat(U32.sub(lv, 1))))))))), has_sz((Lad.u((lad_of(List.get(&2, U32, cov, U32.to_nat(lv)),
                    List.get(&2, U32, cnt, U32.to_nat(lv)),
                    List.get(&2, U32, cov, U32.to_nat(U32.sub(lv, 1))))))))), U32.is_eq(U32.mul((Lad.c((lad_of(List.get(&2, U32, cov, U32.to_nat(lv)),
                    List.get(&2, U32, cnt, U32.to_nat(lv)),
                    List.get(&2, U32, cov, U32.to_nat(U32.sub(lv, 1))))))), (Lad.n((lad_of(List.get(&2, U32, cov, U32.to_nat(lv)),
                    List.get(&2, U32, cnt, U32.to_nat(lv)),
                    List.get(&2, U32, cov, U32.to_nat(U32.sub(lv, 1)))))))), (Lad.u((lad_of(List.get(&2, U32, cov, U32.to_nat(lv)),
                    List.get(&2, U32, cnt, U32.to_nat(lv)),
                    List.get(&2, U32, cov, U32.to_nat(U32.sub(lv, 1)))))))), False{})

# `_frag_size` -- memory.py:195-202. THE TLB FRAGMENT SIZE, and it is the single
def usum.go(+xs: List<&2, U32>, acc: U32) -> U32:
  match xs:
    case Nil{}: acc
    case x <> t: usum.go(t, U32.add(acc, x))
def vm_loops_opposite.go(paddrs: List<&2, U32>, psize_sum: U32) -> Bool:
  Bool.not(U32.is_eq(usum.go(paddrs, 0), psize_sum))

