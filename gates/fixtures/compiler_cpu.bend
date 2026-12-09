# gates/fixtures/compiler_cpu.bend -- the instrument moved out of `tinybendygrad/runtime/support/compiler_cpu.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/compiler_cpu.bend as P

def X86Compiler.is_hex(+c: Char) -> Bool: U32.is_ne(Bool.pick(U32, Char.is_eq(c, '0'), 0, Bool.pick(U32, Char.is_eq(c, '1'), 1, Bool.pick(U32, Char.is_eq(c, '2'), 2, Bool.pick(U32, Char.is_eq(c, '3'), 3, Bool.pick(U32, Char.is_eq(c, '4'), 4, Bool.pick(U32, Char.is_eq(c, '5'), 5, Bool.pick(U32, Char.is_eq(c, '6'), 6, Bool.pick(U32, Char.is_eq(c, '7'), 7, Bool.pick(U32, Char.is_eq(c, '8'), 8, Bool.pick(U32, Char.is_eq(c, '9'), 9, Bool.pick(U32, Char.is_eq(c, 'a'), 10, Bool.pick(U32, Char.is_eq(c, 'A'), 10, Bool.pick(U32, Char.is_eq(c, 'b'), 11, Bool.pick(U32, Char.is_eq(c, 'B'), 11, Bool.pick(U32, Char.is_eq(c, 'c'), 12, Bool.pick(U32, Char.is_eq(c, 'C'), 12, Bool.pick(U32, Char.is_eq(c, 'd'), 13, Bool.pick(U32, Char.is_eq(c, 'D'), 13, Bool.pick(U32, Char.is_eq(c, 'e'), 14, Bool.pick(U32, Char.is_eq(c, 'E'), 14, Bool.pick(U32, Char.is_eq(c, 'f'), 15, Bool.pick(U32, Char.is_eq(c, 'F'), 15, 4294967295)))))))))))))))))))))), 4294967295)

def hx.count(+k: Nat, +cs: List<&2, Char>, +n: U32) -> U32:
  match k:
    case 0n: n
    case 1n+p: match cs:
      case Nil{}: n
      case h <> t: Bool.pick(U32, Bool.or(Char.is_eq(h, ' '), Bool.not(X86Compiler.is_hex(h))),
        hx.count(p, t, n), hx.count(p, t, U32.add(n, 1)))

def hx.bad(+k: Nat, +cs: List<&2, Char>, +pos: Nat, +found: U32) -> U32:
  match k:
    case 0n: found
    case 1n+p: match cs:
      case Nil{}: found
      case h <> t: Bool.pick(U32, U32.is_eq(found, 4294967295),
        Bool.pick(U32, Bool.or(Char.is_eq(h, ' '), X86Compiler.is_hex(h)),
          hx.bad(p, t, Nat.add(pos, 1n), found), hx.bad(p, t, pos, U32.from_nat(pos))),
        hx.bad(p, t, Nat.add(pos, 1n), found))

def hs.go(+k: Nat, +cs: List<&2, Char>, +acc: List<&2, Char>) -> List<&2, Char>:
  match k:
    case 0n: acc
    case 1n+p: match cs:
      case Nil{}: acc
      case h <> t: Bool.pick(List<&2, Char>, Char.is_eq(h, ' '), hs.go(p, t, acc),
        hs.go(p, t, List.append(&2, Char, acc, [Char.to_lower(h)])))
