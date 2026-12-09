# gates/fixtures/compiler_llvm.bend -- the instrument moved out of `tinybendygrad/runtime/support/compiler_llvm.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/compiler_llvm.bend as P

def ct.go(+k: Nat, +xs: List<&2, String>, +acc: String) -> String:
  match k:
    case 0n: acc
    case 1n+p: match xs:
      case Nil{}: acc
      case h <> t: ct.go(p, t, String.append(acc, String.concat([h, " "])))
