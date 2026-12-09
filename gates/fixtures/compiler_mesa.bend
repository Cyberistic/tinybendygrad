# gates/fixtures/compiler_mesa.bend -- the instrument moved out of `tinybendygrad/runtime/support/compiler_mesa.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/compiler_mesa.bend as P

def dc.zeros(k: Nat) -> String:
  match k:
    case 0n: ""
    case 1n+p: String.append(dc.zeros(p), "0")

def dc.unpadded(n: U32) -> String: U32.show(n)

def da.opts_str2(rest: List<&2, U32>, +hd: String) -> List<&2, String>:
  match rest:
    case Nil{}: [hd]
    case h <> t: List.append(&2, String, [hd], da.opts_str2(t, dc.unpadded(h)))

def a3.read.go(cs: List<&2, Char>, acc: Nat) -> Nat:
  match cs:
    case Nil{}: acc
    case h <> t: a3.read.go(t, Nat.add(Nat.mul(acc, 10n), U32.to_nat(U32.sub(Char.to_u32(h), 48))))

def ir3.ret_parts_str.of(xs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: ir3.ret_parts_str.of(t, List.append(&2, String, acc, [dc.unpadded(h)]))
