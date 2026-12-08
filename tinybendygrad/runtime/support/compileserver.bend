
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

def q.head_of(xs: List<&2, U32>) -> U32: q.at(xs, 0n)
def q.second_of(xs: List<&2, U32>) -> U32: q.at(xs, 1n)
def q.third_of(xs: List<&2, U32>) -> U32: q.at(xs, 2n)
def q.fourth_of(xs: List<&2, U32>) -> U32: q.at(xs, 3n)

def hx2.digit(+d: U32) -> Char:
  Char.from_u32(U32.add(U32.add(48, Bool.pick(U32, U32.is_gt(d, 9), 39, 0)), d))

def hx2.pair(+b: U32) -> String: String.from_list([hx2.digit(U32.shrn(b, 4n)), hx2.digit(U32.and(b, 15))])

def hx2.go(bs: List<&2, U32>, +acc: String) -> String:
  match bs:
    case Nil{}: acc
    case +h <> t: hx2.go(t, String.append(acc, hx2.pair(h)))

def hx2.str(+bs: List<&2, U32>) -> String: hx2.go(bs, "")

def U32.get(+i: U32, +bs: List<&2, U32>) -> U32:
  Bool.pick(U32, U32.is_eq(i, 0), q.head_of(bs),
    Bool.pick(U32, U32.is_eq(i, 1), q.second_of(bs),
      Bool.pick(U32, U32.is_eq(i, 2), q.third_of(bs), q.fourth_of(bs))))

def cs.pack(+v: U32) -> List<&2, U32>:
  [U32.and(v, 255), U32.and(U32.shrn(v, 8n), 255),
   U32.and(U32.shrn(v, 16n), 255), U32.shrn(v, 24n)]

def cs.unpack(+b0: U32, +b1: U32, +b2: U32, +b3: U32) -> U32:
  U32.or(U32.or(b0, U32.shln(b1, 8n)), U32.or(U32.shln(b2, 16n), U32.shln(b3, 24n)))

def cs.unpack_be(+b0: U32, +b1: U32, +b2: U32, +b3: U32) -> U32:
  U32.or(U32.or(U32.shln(b0, 24n), U32.shln(b1, 16n)), U32.or(U32.shln(b2, 8n), b3))

def cs.pack_str(+v: U32) -> String: hx2.str(cs.pack(v))

def cs.unpack_of(+bs: List<&2, U32>) -> U32:
  cs.unpack(q.head_of(bs), q.second_of(bs), q.third_of(bs), q.fourth_of(bs))

def cs.unpack_str(+bs: List<&2, U32>) -> String: hx2.str(bs)

def cs.unpack_be_str(+bs: List<&2, U32>) -> String: hx2.str(cs.pack(cs.unpack_be(
  U32.get(0, bs), U32.get(1, bs), U32.get(2, bs), U32.get(3, bs))))


def cs.ok(+lib: U32) -> U32: lib

def cs.on_error(+lib: U32) -> U32: 0

def cs.respond_n(+n: U32, +ok: Bool) -> U32: n

def cs.respond_lens(+libs: List<&2, U32>) -> String: hx2.str(libs)

def add2(acc: U32, h: U32) -> U32: U32.add(acc, h)

def cs.frame_total(+lens: List<&2, U32>) -> U32: List.foldl(&2, U32, U32, add2, lens, 0)


def cs.more(+available: U32) -> Bool: U32.is_gt(available, 0)

def cs.n_needed() -> U32: 4

# argv. The assert is `len(sys.argv) >= 3` -- script, spec, arch -- and the


def srv(+n: U32) -> Tr:
  s0 = Tr.put("stdin.read", U32.show(cs.n_needed()), Tr.of())
  s1 = Tr.put("stdin.read", U32.show(n), s0)
  s2 = Tr.put("compile", "src.decode()", s1)
  Tr.put("stdout.write", "pack(I,len(lib))+lib", s2)

