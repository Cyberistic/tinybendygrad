
#   TODO(p3) compiler_cuda.py:28-35 -- the six `re.sub` SCANS.
import Base


def colored.colors() -> List<&2, String>:
  ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"]

def ci.go(+xs: List<&2, String>, +color: String, +i: U32) -> U32:
  match xs:
    case Nil{}: 0
    case h <> t: Bool.pick(U32, String.eq(h, color), i, ci.go(t, color, U32.add(i, 1)))

def colored.index(+color: String) -> U32: ci.go(colored.colors(), color, 0)

def colored.esc(+color: String) -> U32:
  U32.add(U32.add(30, colored.index(color)),
    Bool.pick(U32, String.eq(String.to_upper(color), color), 60, 0))

def colored.bg_esc(+color: String) -> U32: U32.add(colored.esc(color), 10)

def colored.reset() -> String: String.concat([String.from_list([Char.from_u32(27)]), "[0m"])

def colored.open(+n: U32) -> String: String.concat([String.from_list([Char.from_u32(27)]), "[", U32.show(n), "m"])

# `colored(st, color)` with `color=None` is the identity, and `NO_COLOR` is too
def colored(+st: String, +color: String, +bg: Bool, +nocolor: Bool) -> String:
  Bool.pick(String, Bool.or(nocolor, String.is_empty(color)), st,
    String.concat([Bool.pick(String, bg, colored.open(colored.bg_esc(color)), colored.open(colored.esc(color))),
      st, colored.reset()]))

def root() -> String: "/ROOT"

# `lib.rstrip(b'\x00')` drops TRAILING zeros and KEEPS leading ones, so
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

# the `@2` process's `CUDA_PATH`, as the port's parameter
# :57-61  `compile`'s FIVE calls, in order: create, compile, size, get, destroy.
# `str.replace(find, repl)`, EVERY occurrence, in order
def rp.drop(+cs: List<&2, Char>, +n: Nat) -> List<&2, Char>: List.drop(&2, Char, cs, n)

def hc(+cs: List<&2, Char>) -> Char: Maybe.default(&2, Char, List.head(&2, Char, cs), ' ')

def rp.at(+cs: List<&2, Char>, +find: List<&2, Char>) -> Bool:
  Bool.and(Bool.not(List.is_empty(&2, Char, cs)), Bool.and(Bool.not(List.is_empty(&2, Char, find)),
    Char.is_eq(hc(cs), hc(find))))

def rp.go(+k: Nat, +cs: List<&2, Char>, +find: List<&2, Char>, +repl: List<&2, Char>,
          +acc: List<&2, Char>) -> List<&2, Char>:
  match k:
    case 0n: acc
    case 1n+p: match cs:
      case Nil{}: acc
      case h <> t: Bool.pick(List<&2, Char>, rp.at(cs, find),
        rp.go(p, rp.drop(t, Nat.sub(String.length(String.from_list(find)), 1n)), find, repl,
          List.append(&2, Char, acc, repl)),
        rp.go(p, t, find, repl, List.append(&2, Char, acc, [h])))

def rp.str(+k: Nat, +cs: List<&2, Char>, +find: List<&2, Char>, +repl: List<&2, Char>,
           +acc: List<&2, Char>) -> String: String.from_list(rp.go(k, cs, find, repl, acc))

# the nth space-separated field of a joined list, as a two-arm ladder over a
def ct.dropn(+k: Nat, +xs: List<&2, String>) -> List<&2, String>:
  match k:
    case 0n: xs
    case 1n+p: ct.dropn(p, List.tail(&2, String, xs))
