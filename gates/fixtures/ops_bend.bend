# gates/fixtures/ops_bend.bend -- the instrument moved out of `tinybendygrad/runtime/ops_bend.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_bend.bend as P
import ./../../tinybendygrad/helpers.bend as H

def norm2.go(xs: List<&1, String>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}:
      List.reverse(&2, String, acc)
    case h <> t:
      norm2.go(t, List.append(&2, String, acc, [h]))

def Tr.walk(+sts: List<&2, P.Step>, +t: P.Tr) -> P.Tr:
  match sts:
    case Nil{}:
      t
    case s <> tl:
      Tr.walk(tl, P.Tr.step(s, t))

def Store.of(ms: List<&2, U32>, top: U32) -> P.Store: P.Store{ms, top}

def Store.top(+s: P.Store) -> U32:
  match s:
    case P.Store{ms, top}: top

def Mem.of(base: U32, nbytes: U32) -> P.Mem: P.Mem{base, nbytes}

def raw_alloc(nbytes: U32, +s: P.Store) -> (P.Mem & P.Store):
  +nb : U32 = nbytes
  (Mem.of(Store.top(s), nb),
   Store.of(List.append(&2, U32, P.Store.ms(s), P.zeros(U32.to_nat(nb))),
            U32.add(Store.top(s), nb)))

def hexdig_upper(+c: U32) -> Bool: Bool.and(U32.is_ge(c, 65), U32.is_le(c, 70))

def hexdec.go(+cs: List<&2, Char>, +pend: U32, +live: Bool,
              +acc: List<&2, U32>) -> List<&2, U32>:
  match cs live:
    case Nil{} _: (acc)
    case h <> t True{}:
      hexdec.go(t, 0, False{}, List.append(&2, U32, (acc), [U32.add(U32.mul(P.hexdig_val((pend)), 16), P.hexdig_val((Char.to_u32(h))))]))
    case h <> t False{}:
      hexdec.go(t, Char.to_u32(h), True{}, acc)

def hexbytes(hex: String) -> List<&2, U32>:
  hexdec.go(String.to_list(hex), 0, False{}, Nil{})

def paint.go(+bs: List<&2, U32>, +at: U32, ms: List<&2, U32>, +n: Nat) -> List<&2, U32>:
  match bs n:
    case h <> t 1n+p:
      paint.go(t, U32.add(at, 1), List.set(&2, U32, ms, U32.to_nat(at), h), p)
    case h <> t 0n:
      ms
    case Nil{} 0n:
      ms
    case Nil{} 1n+p:
      ms

def paint(at: U32, ms: List<&2, U32>, bs: List<&2, U32>, n: Nat) -> List<&2, U32>:
  paint.go(bs, at, ms, n)
