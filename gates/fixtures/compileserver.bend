# gates/fixtures/compileserver.bend -- the instrument moved out of `tinybendygrad/runtime/support/compileserver.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/compileserver.bend as P

def q.at(+xs: List<&2, U32>, +n: Nat) -> U32:
  match xs:
    case Nil{}: 0
    case +h <> t: Bool.pick(U32, Nat.is_eq(n, 0n), h, q.at(t, Nat.sub(n, 1n)))

def hx2.digit(+d: U32) -> Char:
  Char.from_u32(U32.add(U32.add(48, Bool.pick(U32, U32.is_gt(d, 9), 39, 0)), d))

def hx2.go(bs: List<&2, U32>, +acc: String) -> String:
  match bs:
    case Nil{}: acc
    case +h <> t: hx2.go(t, String.append(acc, String.from_list([hx2.digit(U32.shrn(h, 4n)), hx2.digit(U32.and(h, 15))])))
