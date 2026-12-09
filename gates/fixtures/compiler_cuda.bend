# gates/fixtures/compiler_cuda.bend -- the instrument moved out of `tinybendygrad/runtime/support/compiler_cuda.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/compiler_cuda.bend as P

def rst.allzeros(+bs: List<&2, U32>) -> Bool:
  match bs:
    case Nil{}: True{}
    case h <> t: Bool.and(U32.is_zero(h), rst.allzeros(t))

def rst.go(+bs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match bs:
    case Nil{}: acc
    case h <> t: Bool.pick(List<&2, U32>, U32.is_zero(h),
      Bool.pick(List<&2, U32>, rst.allzeros(t), acc,
        rst.go(t, List.append(&2, U32, acc, [h]))),
      rst.go(t, List.append(&2, U32, acc, [h])))

def hc(+cs: List<&2, Char>) -> Char: Maybe.default(&2, Char, List.head(&2, Char, cs), ' ')

def rp.go(+k: Nat, +cs: List<&2, Char>, +find: List<&2, Char>, +repl: List<&2, Char>,
          +acc: List<&2, Char>) -> List<&2, Char>:
  match k:
    case 0n: acc
    case 1n+p: match cs:
      case Nil{}: acc
      case h <> t: Bool.pick(List<&2, Char>, Bool.and(Bool.not(List.is_empty(&2, Char, cs)), Bool.and(Bool.not(List.is_empty(&2, Char, find)), Char.is_eq(hc(cs), hc(find)))),
        rp.go(p, List.drop(&2, Char, (t), (Nat.sub(String.length(String.from_list(find)), 1n))), find, repl,
          List.append(&2, Char, acc, repl)),
        rp.go(p, t, find, repl, List.append(&2, Char, acc, [h])))

def rp.str(+k: Nat, +cs: List<&2, Char>, +find: List<&2, Char>, +repl: List<&2, Char>,
           +acc: List<&2, Char>) -> String: String.from_list(rp.go(k, cs, find, repl, acc))

def ct.dropn(+k: Nat, +xs: List<&2, String>) -> List<&2, String>:
  match k:
    case 0n: xs
    case 1n+p: ct.dropn(p, List.tail(&2, String, xs))
