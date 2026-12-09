# gates/fixtures/ops_nv.bend -- the instrument moved out of `tinybendygrad/runtime/ops_nv.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_nv.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/device.bend as D
import ./../../tinybendygrad/runtime/support/trace.bend as T

def QMD_VER3() -> U32: 3

def Tr.seen(t: P.Tr) -> U32:
  match t:
    case P.Tr{calls, next, bad_at, seen, refused}: seen

def sass_of(+sm: U32) -> U32:
  U32.or(U32.shrn(U32.and(sm, 3840), 4n), U32.and(sm, 15))

def win_shared() -> H.I64: H.i64_of_hi_lo(29332, 0)

def win_local() -> H.I64: H.i64_of_hi_lo(29331, 0)

def NVALS_TWO_INT() -> List<&2, U32>: [1, 1]

def NVALS_THREE_INT() -> List<&2, U32>: [1, 1, 1]

def W64() -> U32: 8

def W32() -> U32: 4

def W8() -> U32: 1

def qmd.ver.of(compute: U32) -> U32:
  Bool.pick(U32, U32.is_ge(compute, 52672), P.QMD_VER5(), QMD_VER3())

def pd.of(compute: U32, regs: U32, shmem: U32, cbuf0: U32, nsig: U32, nbufs: U32,
          nvars: U32, img: U32, mock: Bool) -> P.PData:
  P.PData{qmd.ver.of(compute), regs, shmem, cbuf0, nsig, nbufs, nvars, img, mock}

def RELOC_64() -> U32: 2

def reloc.claims(+typ: U32, arm: U32) -> Bool: U32.is_eq(typ, arm)

def pd.reloc_kind(+typ: U32) -> U32:
  Bool.pick(U32, reloc.claims(typ, RELOC_64()), RELOC_64(),
    Bool.pick(U32, reloc.claims(typ, 56), 56,
      Bool.pick(U32, reloc.claims(typ, 57), 57, 0)))

def pd.reloc.off(+a: U32, kind: U32) -> U32:
  Bool.pick(U32, U32.is_eq(kind, RELOC_64()), a, U32.add(a, 4))

def pd.reloc.isize(kind: U32) -> U32:
  Bool.pick(U32, U32.is_eq(kind, RELOC_64()), W64(), W32())

def pd.reloc.shift(kind: U32) -> U32:
  Bool.pick(U32, U32.is_eq(kind, 57), 32, 0)

def Rf.put.at(+kind: U32, a: U32, sym: U32, rf: P.Rf) -> P.Rf:
  match rf:
    case P.Rf{+rs, +refused}:
      Bool.pick(P.Rf, Bool.or(refused, U32.is_zero(kind)), P.Rf{Nil{}, True{}},
                P.Rf{List.append(&2, P.Rl, rs,
                      [P.Rl{pd.reloc.off(a, kind), sym, pd.reloc.isize(kind),
                          pd.reloc.shift(kind)}]), refused})

def Rf.go(ts: List<&2, P.Rb>, +rf: P.Rf) -> P.Rf:
  match ts:
    case Nil{}: rf
    case P.Rb{a, sym, typ} <> t: Rf.go(t, Rf.put.at(pd.reloc_kind(typ), a, sym, rf))

def PKey.src3(+k: P.PKey) -> U32:
  match k:
    case P.PKey{src3, dev0, dev1}: src3

def PKey.dev0(k: P.PKey) -> U32:
  match k:
    case P.PKey{src3, dev0, dev1}: dev0

def pc.find.go(+k: P.PKey, ks: List<&2, P.PKey>, +at: U32, got: U32) -> U32:
  match ks:
    case Nil{}: got
    case +x <> t: pc.find.go(k, t, U32.add(at, 1), Bool.pick(U32, Bool.and(U32.is_eq(PKey.src3(k), PKey.src3(x)), U32.is_eq(PKey.dev0(k), PKey.dev0(x))), at, got))

def pc.find.at(+k: P.PKey, +ks: List<&2, P.PKey>) -> U32:
  pc.find.go(k, ks, 0, U32.from_nat(List.length(&2, P.PKey, ks)))

def pc.find(k: P.PKey, ks: List<&2, P.PKey>) -> U32: pc.find.at(k, ks)

def PC.of() -> P.PC: P.PC{0, 0, 0, 0, Nil{}, Nil{}}

def PC.n(p: P.PC) -> U32:
  match p:
    case P.PC{cnt, uid, misses, hits, keys, ords}: cnt

def PC.next(p: P.PC) -> U32:
  match p:
    case P.PC{cnt, uid, misses, hits, keys, ords}: uid

def PC.miss(p: P.PC) -> U32:
  match p:
    case P.PC{cnt, uid, misses, hits, keys, ords}: misses

def PC.hit(p: P.PC) -> U32:
  match p:
    case P.PC{cnt, uid, misses, hits, keys, ords}: hits

def PC.ks(p: P.PC) -> List<&2, P.PKey>:
  match p:
    case P.PC{cnt, uid, misses, hits, keys, ords}: keys

def PC.ord(p: P.PC) -> List<&2, U32>:
  match p:
    case P.PC{cnt, uid, misses, hits, keys, ords}: ords

def PC.at(+p: P.PC, cnt: U32, ks: List<&2, P.PKey>, misses: U32, hits: U32,
          ords: List<&2, U32>, uid: U32) -> P.PC:
  P.PC{cnt, uid, misses, hits, ks, ords}

def pc.new_id(p: P.PC) -> U32: PC.next(p)

def pc.put(+k: P.PKey, +p: P.PC) -> P.PC: Bool.pick(P.PC, U32.is_lt((pc.find(k, PC.ks(p))), U32.from_nat(List.length(&2, P.PKey, PC.ks(p)))), PC.at(p, PC.n(p), PC.ks(p), PC.miss(p), U32.add(PC.hit(p), 1), PC.ord(p), PC.next(p)), PC.at(p, U32.add(PC.n(p), 1), List.append(&2, P.PKey, PC.ks(p), [k]), U32.add(PC.miss(p), 1), PC.hit(p), List.append(&2, U32, PC.ord(p), [pc.new_id(p)]), U32.add(PC.next(p), 1)))

def vid64(n: U32) -> U32: H.round_up_u32(n, 64)

def query_litter.at(+ix: U32) -> Bool:
  Bool.or(U32.is_eq(ix, 0), Bool.or(U32.is_eq(ix, 1), U32.is_eq(ix, 2)))

def query_litter(ix: U32) -> Bool: query_litter.at(ix)

def query_name(ix: U32) -> String: Bool.pick(String, (query_litter(ix)), "NV2080_CTRL_GR_INFO_INDEX_LITTER_", "NV2080_CTRL_GR_INFO_INDEX_")

def query_ix.at(+ix: U32) -> U32:
  Bool.pick(U32, U32.is_eq(ix, 0), 20, Bool.pick(U32, U32.is_eq(ix, 1), 23,
    Bool.pick(U32, U32.is_eq(ix, 2), 32, Bool.pick(U32, U32.is_eq(ix, 3), 13, 12))))

def query_ix(ix: U32) -> U32: query_ix.at(ix)

def rl_at.at(m: Maybe<&2, P.Rl>) -> P.Rl:
  match m:
    case None{}: P.Rl{0, 0, 0, 0}
    case Some{+x}: x

def rl_at(rs: List<&2, P.Rl>, n: Nat) -> P.Rl:
  rl_at.at(List.get(&2, P.Rl, rs, n))

def K1() -> P.PKey: P.PKey{100, 0, 0}

def K1_OTHER_DEV() -> P.PKey: P.PKey{100, 1, 0}

def pc_one(p: P.PC, k: P.PKey) -> P.PC: pc.put(k, p)

def pc_two() -> P.PC: pc_one(pc_one(PC.of(), K1()), P.K2())
