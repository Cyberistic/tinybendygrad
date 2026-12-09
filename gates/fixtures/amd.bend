# gates/fixtures/amd.bend -- the instrument moved out of `tinybendygrad/runtime/support/amd.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/amd.bend as P

def enc.go(+vals: List<&2, U32>, +starts: List<&2, U32>, +acc: U32) -> U32:
  match vals:
    case Nil{}: acc
    case +v <> vs:
      match starts:
        case Nil{}: acc
        case +s <> ss: enc.go(vs, ss, U32.or(acc, U32.shln(v, U32.to_nat(s))))

def fld.go(+names: List<&2, String>, +starts: List<&2, U32>, +ends: List<&2, U32>,
           +acc: List<&2, String>) -> List<&2, String>:
  match names:
    case Nil{}: acc
    case +h <> nms:
      match starts:
        case Nil{}: acc
        case +s <> ss:
          match ends:
            case Nil{}: acc
            case +e <> es: fld.go(nms, ss, es, List.append(&2, String, acc,
              [String.concat([h, ":", U32.show(s), "-", U32.show(e)])]))

def jget(+xs: List<&2, U32>, +j: U32) -> U32:
  match xs:
    case Nil{}: 0
    case +h <> t: Bool.pick(U32, U32.is_eq(j, 0), h, jget(t, U32.sub(j, 1)))

def aok.go(+tups: List<&2, List<&2, U32>>, +segment: U32, +acc: Bool) -> Bool:
  match tups:
    case Nil{}: acc
    case +h <> t: aok.go(t, segment, Bool.and(acc, Bool.not(List.is_empty(&2, U32, List.drop(&2, U32, (h), U32.to_nat((segment)))))))

def ar.go(+tups: List<&2, List<&2, U32>>, +segment: U32, +offset: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match tups:
    case Nil{}: acc
    case +h <> t: ar.go(t, segment, offset, List.append(&2, U32, acc, [U32.add(jget((h), (segment)), (offset))]))

def rep.scan(+k: Nat, +m: Nat, +cs: List<&2, Char>, +needle: List<&2, Char>,
             +repl: List<&2, Char>, +acc: List<&2, Char>) -> List<&2, Char>:
  match k:
    case 0n: acc
    case 1n+p: match cs:
      case Nil{}: acc
      case h <> t: Bool.pick(List<&2, Char>, Bool.and(Bool.not(List.is_empty(&2, Char, cs)), Bool.and(Bool.not(List.is_empty(&2, Char, needle)), Char.is_eq(P.hc(cs), P.hc(needle)))),
        rep.scan(p, m, List.drop(&2, Char, (t), (m)), needle, repl, List.append(&2, Char, acc, repl)),
        rep.scan(p, m, t, needle, repl, List.append(&2, Char, acc, [h])))

def vle.go(+k: Nat, +a: List<&2, U32>, +b: List<&2, U32>, +la: Nat, +lb: Nat) -> Bool:
  match k:
    case 0n: Nat.is_le(la, lb)
    case 1n+p: Bool.and(U32.is_le(P.hd(a), P.hd(b)),
      Bool.or(U32.is_ne(P.hd(a), P.hd(b)), vle.go(p, P.tl(a), P.tl(b), Nat.sub(la, 1n), Nat.sub(lb, 1n))))

def import_module.pick_last(+xs: List<&2, String>) -> String:
  match xs:
    case Nil{}: ""
    case h <> t: Bool.pick(String, List.is_empty(&2, String, t), h, import_module.pick_last(t))
