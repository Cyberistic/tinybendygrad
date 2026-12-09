
#   TODO(p3) compiler_cuda.py:28-35 -- the six `re.sub` SCANS.
import Base

def ci.go(+xs: List<&2, String>, +color: String, +i: U32) -> U32:
  match xs:
    case Nil{}: 0
    case h <> t: Bool.pick(U32, String.eq(h, color), i, ci.go(t, color, U32.add(i, 1)))

def colored.esc(+color: String) -> U32:
  U32.add(U32.add(30, ci.go(["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"], (color), 0)),
    Bool.pick(U32, String.eq(String.to_upper(color), color), 60, 0))

def colored.open(+n: U32) -> String: String.concat([String.from_list([Char.from_u32(27)]), "[", U32.show(n), "m"])

# `colored(st, color)` with `color=None` is the identity, and `NO_COLOR` is too
def colored(+st: String, +color: String, +bg: Bool, +nocolor: Bool) -> String:
  Bool.pick(String, Bool.or(nocolor, String.is_empty(color)), st,
    String.concat([Bool.pick(String, bg, colored.open(U32.add(colored.esc((color)), 10)), colored.open(colored.esc(color))),
      st, String.concat([String.from_list([Char.from_u32(27)]), "[0m"])]))

def root() -> String: "/ROOT"

# `lib.rstrip(b'\x00')` drops TRAILING zeros and KEEPS leading ones, so


# the `@2` process's `CUDA_PATH`, as the port's parameter
# :57-61  `compile`'s FIVE calls, in order: create, compile, size, get, destroy.
# `str.replace(find, repl)`, EVERY occurrence, in order



# the nth space-separated field of a joined list, as a two-arm ladder over a

