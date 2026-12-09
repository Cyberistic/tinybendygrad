# gates/fixtures/autogen.bend -- the instrument moved out of `tinybendygrad/runtime/support/autogen.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/autogen.bend as P

def attrs_mem(+k: U32, xs: List<&2, U32>) -> Bool:
  match xs:
    case Nil{}: False{}
    case +x <> rest: Bool.pick(Bool, U32.is_eq(x, k), True{}, attrs_mem(k, rest))

def rep_go2(cs: List<&2, Char>, acc: List<&2, Char>, +pend: Bool) -> List<&2, Char>:
  match cs:
    case Nil{}: List.append(&2, Char, acc, Bool.pick(List<&2, Char>, pend, [P.colon()], Nil{}))
    case +c1 <> rest: rep_go2(rest, List.append(&2, Char, acc, Bool.pick(List<&2, Char>, pend, Bool.pick(List<&2, Char>, Char.is_eq(c1, P.colon()), ['_'], [P.colon(), c1]), Bool.pick(List<&2, Char>, Char.is_eq(c1, P.colon()), Nil{}, [c1]))), Bool.pick(Bool, pend, False{}, Char.is_eq(c1, P.colon())))
