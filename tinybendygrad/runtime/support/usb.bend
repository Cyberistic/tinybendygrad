

# what `usb_chunks` (tinygrad/runtime/support/usb.py:369 symbol=usb_chunks) addresses three times by name, so a transposed pair

# `USB3.list_devices` (tinygrad/runtime/ops_amd.py:786) IS the enumeration it names,

import Base
import ../../helpers.bend as H


def u1(nm: String, v: U32) -> String: String.concat([nm, "=", U32.show(v)])
def b1(nm: String, v: Bool) -> String: String.concat([nm, "=", Bool.show(v)])
def s1(nm: String, v: String) -> String: String.concat([nm, "=", v])

def show_i32(+x: U32) -> String:
  Bool.pick(String, H.i32_is_neg(x),
            String.concat(["-", U32.show(H.i32_abs(H.i32_is_neg(x), x))]), U32.show(x))

def i1(nm: String, v: U32) -> String: String.concat([nm, "=", show_i32(v)])

def lines_of(xs: List<&2, String>) -> String: String.join(xs, "\n")

type Ent is Data:
  Ent{val: U32, name: String}


type Fld is Data:
  Fld{ix: U32, name: String}

def Fld.name(x: Fld) -> String:
  match x:
    case Fld{ix, name}: name

def fields.go(rest: List<&2, String>, +ix: Nat) -> List<&2, Fld>:
  match rest:
    case Nil{}: Nil{}
    case head <> t: List.append(&2, Fld, [Fld{U32.from_nat(ix), head}], fields.go(t, Nat.add(ix, 1n)))

def fields(s: String) -> List<&2, Fld>: fields.go(String.split(s, Char.from_u32(32)), 0n)

def flds.go(fs: List<&2, Fld>) -> List<&2, String>:
  match fs:
    case Nil{}: Nil{}
    case f <> t: Fld.name(f) <> flds.go(t)

def flds(fs: List<&2, Fld>) -> String: String.join(flds.go(fs), " ")



# THE CONSTANTS AND THE WINDOW. `usb.py:208-229` is the whole memory map: two

def HALF() -> U32: 262144          # 0x40000
def SENTINEL_BLOCK() -> U32: 512   # the reserved block at the top of a half
def SLOT() -> U32: 16384           # 0x4000, the slot a staged payload is aligned to

# :208 `HALF, CHUNK, SLOT = 0x40000, 0x40000 - 512, 0x4000`
def CHUNK() -> U32: U32.sub(HALF(), SENTINEL_BLOCK())










def usb_wire(+size: U32) -> U32:
  U32.mul(U32.div(U32.add(U32.add(size, SENTINEL_BLOCK()), U32.sub(SLOT(), 1)), SLOT()), SLOT())

def SENTINEL_MAGIC() -> U32: 1358954496  # 0x51000000
def SENTINEL_MASK() -> U32: 16777215      # 0xFFFFFF

def usb_sentinel(+g: U32) -> U32:
  U32.or(U32.and(g, SENTINEL_MASK()), SENTINEL_MAGIC())

type Split is Data:
  Split{full: U32, tail: U32, ranged: U32, nranges: U32}

def usb_window(+is_copyin: Bool) -> U32:
  Bool.pick(U32, is_copyin, CHUNK(), U32.mul(2, CHUNK()))

#     TODO(p3) tinygrad/runtime/support/usb.py:107  `address >> 32`.


















type Call is Data:
  Call{k: U32, a: U32, b: U32, c: U32}

def Call.a(x: Call) -> U32:
  match x:
    case Call{k, a, b, c}: a

def Call.b(x: Call) -> U32:
  match x:
    case Call{k, a, b, c}: b

def Call.c(x: Call) -> U32:
  match x:
    case Call{k, a, b, c}: c

# The tail's head. It is here so `M31`'s off-by-one edit COMPILES -- answering
def head_name(xs: List<&2, String>, dflt: String) -> String:
  match xs:
    case Nil{}: dflt
    case h <> t: h

def K_OPEN() -> U32: 8
def K_EVENTS() -> U32: 20

type Tr is Data:
  Tr{calls: List<&2, Call>, next: U32, bad_at: U32, seen: U32, refused: Bool}

def Tr.of() -> Tr: Tr{Nil{}, 0, 0, 0, False{}}

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, bad_at, seen, refused}: refused

def Tr.emit.go(+refuse: Bool, +refused: Bool, +k: U32, a: U32, b: U32, c: U32,
               +calls: List<&2, Call>, +next: U32, +bad_at: U32,
               +seen: U32) -> Tr:
  Tr{Bool.pick(List<&2, Call>, refused, calls,
               List.append(&2, Call, calls, [Call{k, a, b, c}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), bad_at,
     Bool.pick(U32, refused, seen, U32.add(seen, 1)),
     Bool.or(refused, refuse)}

def Tr.emit(+k: U32, a: U32, b: U32, c: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, bad_at, seen, refused}:
      Tr.emit.go(False{}, refused, k, a, b, c, calls, next, bad_at, seen)

# ops_amd.bend records as `TODO(p3) runtime/ops_amd.py:789  symbol=__init__  USB3.list_devices`.

# :326 `usb_handle_events_timeout(handle, usb_stack(uint64, 0, 0))`
def usb_reap(pending: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, pending, Tr.emit(K_EVENTS(), 0, 0, 0, t), t)




# THE TWO WALRUS GLOBALS at 6, and they are constants that are NOT table entries.
def LIBUSB_CLASS_IMAGE() -> U32: 6
def LIBUSB_CLASS_PTP() -> U32: 6

# THE STRUCT ROWS. The field lists are printed as the ROUND TRIP of the literal



