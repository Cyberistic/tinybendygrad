

#    (`runtime/autogen/io_uring.py:66`) and the `Literal[0]` form is exactly

import Base

# `ceildiv` -- helpers.py:66, and it is helpers' own, so the import below is the

# c.py:6-18  `_do_ioctl`, `_IO`, `_IOW`, `_IOR`, `_IOWR`

# `TODO(p3) c.py:11  symbol=_do_ioctl` -- a signed integer type.
# c.py:40-82  `Struct`, `record`, `Field`
type Field is Data:
  Field{typ: U32, off: U32, bit_width: U32, has_bit_width: Bool, bit_off: U32, name: String, idx: U32}

type Struct is Data:
  Struct{size: U32, mem_len: U32, real_fields: List<&2, Field>}

# `Field(typ, off, bit_width=None, bit_off=0, *, name=None, idx=0)`.
# THE BYTE PLUMBING. `Field._resolve`, c.py:66-72


# `_resolve`'s THROWAWAY ctypes CLASS. c.py:81-72

# `Struct`, `record`, `Struct.__init__`. c.py:40-54
# HEX. `memoryview(obj).cast("B").hex()` and Python's `bytes.hex()`

# `DLL._loaded_` is a process-wide MUTABLE SET. `TODO(p3) c.py:89  symbol=DLL`.
# `TODO(p3) c.py:127  symbol=bind`.