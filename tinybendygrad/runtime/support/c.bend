

#    (`runtime/autogen/io_uring.py:66`) and the `Literal[0]` form is exactly

import Base

# `ceildiv` -- helpers.py:66, and it is helpers' own, so the import below is the

# c.py:6-18  `_do_ioctl`, `_IO`, `_IOW`, `_IOR`, `_IOWR`

def _do_ioctl(idir: U32, base: U32, nr: U32, size: U32, has_struct: Bool) -> U32:
  match has_struct:
    case True{}:
      U32.or(U32.or(U32.shln(idir, 30n), U32.shln(size, 16n)), U32.or(U32.shln(base, 8n), nr))
    case False{}:
      U32.or(U32.shln(base, 8n), nr)

def _IO(base: U32, nr: U32) -> U32: _do_ioctl(0, base, nr, 0, False{})
def _IOW(base: U32, nr: U32, size: U32) -> U32: _do_ioctl(1, base, nr, size, True{})
def _IOR(base: U32, nr: U32, size: U32) -> U32: _do_ioctl(2, base, nr, size, True{})
def _IOWR(base: U32, nr: U32, size: U32) -> U32: _do_ioctl(3, base, nr, size, True{})

# `TODO(p3) c.py:11  symbol=_do_ioctl` -- a signed integer type.
def _do_ioctl.rc_msg(neg: Bool, mag: U32) -> String:
  String.concat(["ioctl returned ", Bool.pick(String, neg, "-", ""), U32.show(mag)])


# c.py:40-82  `Struct`, `record`, `Field`
type Field is Data:
  Field{typ: U32, off: U32, bit_width: U32, has_bit_width: Bool, bit_off: U32, name: String, idx: U32}

type Struct is Data:
  Struct{size: U32, mem_len: U32, real_fields: List<&2, Field>}

def Struct.size(+s: Struct) -> U32:
  match s:
    case Struct{size, mem_len, real_fields}: size

# `Field(typ, off, bit_width=None, bit_off=0, *, name=None, idx=0)`.
def Field.of(typ: U32, off: U32, bit_width: U32, has_bit_width: Bool, bit_off: U32, name: String, idx: U32) -> Field:
  Field{typ, off, bit_width, has_bit_width, bit_off, name, idx}



# THE BYTE PLUMBING. `Field._resolve`, c.py:66-72


# `_resolve`'s THROWAWAY ctypes CLASS. c.py:81-72

def Field.dummy_name() -> String: "_"
def Field.dummy_v() -> String: "v"
def Field.dummy_len0() -> U32: 0

# `Struct`, `record`, `Struct.__init__`. c.py:40-54
def Struct.of(+size: U32, fields: List<&2, Field>) -> Struct:
  Struct{size, size, fields}


def Struct.mem_name() -> String: "_mem_"
def Struct.mem_len(s: Struct) -> U32:
  match s:
    case Struct{size, mem_len, real_fields}: mem_len
def Struct.sizeof(+s: Struct) -> U32: Struct.mem_len(s)

# HEX. `memoryview(obj).cast("B").hex()` and Python's `bytes.hex()`

def HEX() -> List<&2, String>: ["0","1","2","3","4","5","6","7","8","9","a","b","c","d","e","f"]

# c.py:84-87  `init_c_struct_t`, `init_c_var`
def init_c_struct_t(+mem_len: U32, fields: List<&2, Field>) -> Struct:
  Struct{0, mem_len, fields}

def findlib.abs(is_abs: Bool, is_file: Bool) -> U32:
  match is_abs:
    case True{}:
      match is_file:
        case True{}: 1
        case False{}: 0
    case False{}: 2

def findlib.base.win(p: String) -> List<&2, String>:
  [String.concat([p, ".dll"])]

# `DLL._loaded_` is a process-wide MUTABLE SET. `TODO(p3) c.py:89  symbol=DLL`.
def DLL.is_loaded(loaded: Bool) -> Bool: loaded
# `TODO(p3) c.py:127  symbol=bind`.
def DLL.bind.restype(restype: U32) -> U32: restype
def DLL.bind.argtypes(argtypes: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, argtypes))


def host_byteorder(le: Bool) -> String: Bool.pick(String, le, "little", "big")

def f_a() -> Field: Field.of(4, 0, 4, True{}, 0, "a", 0)
def f_b() -> Field: Field.of(4, 0, 12, True{}, 4, "b", 0)
def f_x() -> Field: Field.of(4, 4, 0, False{}, 0, "x", 2)
def bf_fields() -> List<&2, Field>: [f_a(), f_b(), f_x()]

def r_fields() -> List<&2, Field>: [Field.of(4, 0, 0, False{}, 0, "a", 0), Field.of(4, 4, 0, False{}, 0, "b", 1), Field.of(4, 2, 0, False{}, 0, "c", 2)]


def record_size_fields() -> String:
  String.concat([U32.show(Struct.size(Struct.of(8, r_fields()))), ",", U32.show(Struct.mem_len(Struct.of(8, r_fields()))), ",", Struct.mem_name(),
                 ",", U32.show(Struct.mem_len(Struct.of(8, r_fields())))])

def ics_sizes() -> String:
  String.concat([U32.show(Struct.size(init_c_struct_t(8, bf_fields()))),
                 ",", U32.show(Struct.mem_len(init_c_struct_t(8, bf_fields())))])


def r_rel() -> List<&2, U32>: [findlib.abs(False{}, False{})]

