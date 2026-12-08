#    TODO(p3) nn/torch.py:3  `pathlib.Path` -- normalisation of '.', '..', '//'

import Base
import ../helpers.bend as H
import ../runtime/support/trace.bend as T


def PARENT_DEPTH() -> U32: 2
def MSG_NEWLINE_AT() -> U32: 29
def MSG_LINES() -> U32: 2
def MODULE_NAME() -> String: "extra.torch_backend.backend"
def MSG_HEAD() -> String: "torch frontend not in release"
def MSG_TAIL() -> String: "To fix, install tinygrad from a git checkout with pip install -e ."

# the three calls, in the order Python makes them.
def CALL_PATH_APPEND() -> U32: 0
def CALL_IMPORT() -> U32: 1
def CALL_RAISE() -> U32: 2

# `raise ... from e` -- the cause is KEPT, so the trace entry's argument is 1.
def FROM_E() -> U32: 1

def SLASH() -> String: "/"
def ROOT_SLASH() -> String: "/"
def DOT() -> String: "."
def SLASH_C() -> Char: Char.from_u32(47)
def BSLASH_C() -> Char: Char.from_u32(92)
def LFU() -> Char: Char.from_u32(10)

def NL() -> String: String.from_list([LFU()])

def MSG() -> String: String.concat([MSG_HEAD(), NL(), MSG_TAIL()])

def MSG_LINES_GOT() -> U32: U32.from_nat(List.length(&2, String, String.split(MSG(), LFU())))

# THE TYPES.


type Tr is Data:
  Tr{calls: List<&2, T.Call>, refused: Bool}

type Imp is Data:
  Imp{path: List<&2, String>, t: Tr}

# THE TRACE.

def Tr.of() -> Tr: Tr{Nil{}, False{}}

def Tr.calls(t: Tr) -> List<&2, T.Call>:
  match t:
    case Tr{calls, refused}: calls

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, refused}: refused

def Tr.emit.go(+refused: Bool, k: U32, arg: U32, +calls: List<&2, T.Call>) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{k, arg}])), refused}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, refused}: Tr.emit.go(refused, k, arg, calls)

# nn/torch.py:4-5 as ONE def. `ok` is the import's answer -- the seam's, and
def Tr.raise.at(+ok: Bool, t: Tr) -> Tr:
  match t:
    case Tr{+calls, +refused}:
      Tr{Bool.pick(List<&2, T.Call>, ok, calls,
                   Bool.pick(List<&2, T.Call>, refused, calls,
                             List.append(&2, T.Call, calls, [T.Call{CALL_RAISE(), FROM_E()}]))),
         Bool.pick(Bool, ok, refused, True{})}




def u32_list_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, a)),
                     U32.from_nat(List.length(&2, U32, b))), H.u32_list_eq(a, b))

# nn/torch.py:3 -- `.parent.parent`, and it is TWO components, not one. The port
type Ac is Data:
  Ac{acc: U32, prev: U32}

def Ac.acc(a: Ac) -> U32:
  match a:
    case Ac{acc, prev}: acc

def ac.step(+x: String, a: Ac) -> Ac:
  match a:
    case Ac{acc, prev}:
      Ac{U32.add(prev, U32.add(1, U32.from_nat(String.length(x)))), U32.add(1, U32.from_nat(String.length(x)))}

def ac.go(n: Nat, xs: List<&2, String>, a: Ac) -> Ac:
  match n:
    case 0n: a
    case 1n+m:
      match xs:
        case Nil{}: a
        case h <> t: ac.go(m, t, ac.step(h, a))

def tail2.at(n: Nat, xs: List<&2, String>) -> U32: Ac.acc(ac.go(n, xs, Ac{0, 0}))

def tail2.at2(+s: String) -> U32:
  tail2.at(List.length(&2, String, String.split(s, SLASH_C())), String.split(s, SLASH_C()))

def drop2.at(n: Nat, rooted: Bool, tail: U32, +s: String) -> String:
  match n:
    case 0n: ""
    case 1n+m:
      Bool.pick(String, U32.is_le(U32.from_nat(m), 1),
        Bool.pick(String, rooted, ROOT_SLASH(), DOT()),
        String.take(s, Nat.sub(String.length(s), U32.to_nat(tail))))

def drop2(+s: String) -> String:
  drop2.at(List.length(&2, String, String.split(s, SLASH_C())), String.starts_with(s, SLASH()),
           tail2.at2(s), s)

# nn/torch.py:3 `-- `PurePath.as_posix()`. A char fold and not a `String.replace`,
def posix.put(+h: Char, +acc: List<&2, Char>) -> List<&2, Char>:
  List.append(&2, Char, acc, [Bool.pick(Char, Char.is_eq(h, BSLASH_C()), SLASH_C(), h)])

def posix.go(n: Nat, cs: List<&2, Char>, acc: List<&2, Char>) -> List<&2, Char>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case h <> t: posix.go(m, t, posix.put(h, acc))

def as_posix(+s: String) -> String:
  String.from_list(posix.go(List.length(&2, Char, String.to_list(s)), String.to_list(s), Nil{}))

# nn/torch.py:2-5, the whole of it, as three steps.

def Imp.of() -> Imp: Imp{Nil{}, Tr.of()}

def Imp.path(x: Imp) -> List<&2, String>:
  match x:
    case Imp{path, t}: path

def Imp.tr(x: Imp) -> Tr:
  match x:
    case Imp{path, t}: t

def root_of(f: String) -> String: as_posix(drop2(f))

def shim.append(f: String, imp: Imp) -> Imp:
  match imp:
    case Imp{path, t}: Imp{List.append(&2, String, path, [root_of(f)]), Tr.emit(CALL_PATH_APPEND(), 0, t)}

def shim.import(ok: Bool, imp: Imp) -> Imp:
  match imp:
    case Imp{path, t}: Imp{path, Tr.raise.at(ok, Tr.emit(CALL_IMPORT(), 0, t))}

def shim.run(f: String, ok: Bool) -> Imp: shim.import(ok, shim.append(f, Imp.of()))

