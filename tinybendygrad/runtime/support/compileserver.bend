
#      what `tinygrad/device.py:328 symbol=CompileError` relies on when it raises `CompileError` on an empty
import Base

type Tr is Data:
  Tr{items: List<&2, String>}

def Tr.of() -> Tr: Tr{[]}

def Tr.items(tr: Tr) -> List<&2, String>:
  match tr:
    case Tr{items}: items

def Tr.put(nm: String, arg: String, tr: Tr) -> Tr:
  Tr{List.append(&2, String, Tr.items(tr), [String.concat([nm, "(", arg, ")"])] )}

# the four bytes, as a lowercase hex string. bend has no `U32.get`, so the
def q.at(+xs: List<&2, U32>, +n: Nat) -> U32:
  match xs:
    case Nil{}: 0
    case +h <> t: Bool.pick(U32, Nat.is_eq(n, 0n), h, q.at(t, Nat.sub(n, 1n)))

def hx2.digit(+d: U32) -> Char:
  Char.from_u32(U32.add(U32.add(48, Bool.pick(U32, U32.is_gt(d, 9), 39, 0)), d))

def hx2.pair(+b: U32) -> String: String.from_list([hx2.digit(U32.shrn(b, 4n)), hx2.digit(U32.and(b, 15))])

def hx2.go(bs: List<&2, U32>, +acc: String) -> String:
  match bs:
    case Nil{}: acc
    case +h <> t: hx2.go(t, String.append(acc, hx2.pair(h)))

def add2(acc: U32, h: U32) -> U32: U32.add(acc, h)

# argv. The assert is `len(sys.argv) >= 3` -- script, spec, arch -- and the

