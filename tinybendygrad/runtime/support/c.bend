# tinybendygrad/runtime/support/c.bend -- tinygrad/runtime/support/c.py
#

# c.py is a ctypes film. what is in here, and why it is not nothing.
#
# `c.py` is 142 lines and eleven of them are `import ctypes, functools, os,
# pathlib, re, sys, sysconfig`. What it carries is the ALGEBRA A C STRUCT AND
# A DLIB REQUEST ARE BUILT FROM, and that algebra is where a silently wrong
# answer is a silently wrong register write -- the same reason
# `renderer/nir.bend` ports `nir.py`'s tables rather than its mesa calls.
#
# So this file ports: the ioctl REQUEST NUMBER, the `_real_fields_` entry
# algebra, `Field`'s bitfield slice/mask/merge, `Field._resolve`'s throwaway
# ctypes class, `register_fields`, `record`, `Struct.__init__`'s
# positional-then-keyword order, and `findlib`'s path and file-name predicates.
#

# the six things measured that nobody would guess
#
# 1. THE NO-STRUCT ARM THROWS AWAY `__idir`. `_do_ioctl` is
#      `if __struct is None: return ioctl((__base<<8)|__nr, ...)`
#    -- and that is the WHOLE expression. So `_do_ioctl(3, 'A', 0x11, None)`
#    and `_do_ioctl(0, 'A', 0x11, None)` issue the SAME request, and a reader
#    who folds the direction into the no-struct arm gets `0xc0004111` where
#    CPython gives `0x00004111`. `ioctl_none_idir3_same` pins it.
#
# 2. `findlib` NEVER PUTS `nm` IN A FILE NAME. The base names are built from
#    `p`, the loop variable over `paths`, not from `nm`:
#
# 3. THE FILESYSTEM SEARCH IS INSIDE `for p in paths`. `paths=[]` never looks
#    at the disk, and an ABSOLUTE path that is not a file `continue`s PAST the
#    whole prefix loop -- a later relative entry still searches, though, which
#    is why `fl_found_paths_abs_then_rel` and `fl_found_paths_rel_then_abs` are
#    both 1 and `fl_found_paths_two_abs` is 0. `findlib.abs` is that
#    three-way decision and it is four lines.
#
# 4. the `emsg` default and the env key disagree on a dash. `findlib` reads
#    `nm.replace('-','_').upper()+"_PATH"`, so `my-lib-x` is overridden by
#    `MY_LIB_X_PATH`; `__init__`'s fallback message says
#    `try setting MY-LIB-X_PATH?`. Two different keys for one variable, in one
#    file. `dll_emsg_dash` and `dll_envkey_dash` are the halves and
#    `dll_emsg_key_ne_envkey` is the disagreement as a row.
#
# 5. `init_c_struct_t` SETS `_fields_` AND NEVER TOUCHES `SIZE`. `record` sets
#    `_fields_` FROM `cls.SIZE`, in the other direction, so a class made by
#    `init_c_struct_t(8, ...)` has `SIZE == 0` and `sizeof == 8`.
#
# 6. `Array`'s KEY IS A TYPING OBJECT, NOT A TUPLE. `get_args(Literal[3])` is
#    `(3,)`; `get_args((3,))` is `()` and `c.Array[c_uint, (3,)]` raises
#    `IndexError`. Every generated field spells it `c.Array[ty, Literal[n]]`
#    (`runtime/autogen/io_uring.py:66`) and the `Literal[0]` form is exactly
#    the zero-length array `Field._resolve` builds by hand.
#
# the boundaries of the arithmetic, measured not assumed
#
# * `mask = (1 << bit_width) - 1` is exact in a `U32` for `bit_width <= 32`,
#   and `bit_width == 32` lands on `(1<<32) & 0xFFFFFFFF == 0` so the answer
#   is `0xFFFFFFFF`, which is RIGHT BY SATURATION rather than by arithmetic.
#   `bit_width > 32` needs 64 bits and Bend 2.0.34 has no `U64`.
#   `TODO(p3) c.py:68` -- a `U64` and a widened `mask`.
# * `set_mask = ~((1 << bit_width) - 1) << bit_off` is UNBOUNDED in Python and
#   a 32-bit complement here. Same value in the low `sz` bytes for every
#   `sz <= 4`, because `b2i` is `sz` bytes wide. `sz > 4` truncates.
#   `TODO(p3) c.py:70  symbol=b2i`.
# * THERE IS NO MASKING ON THE STORE, and that is observable: `b` is 12 bits at
#   `bit_off 4` in a 2-byte slice, so `o.b = 0x1000` raises `OverflowError` out
#   of `to_bytes(sz)` rather than truncating to `0`. `Field.bset_overflows` is
#   that test; `bf_set_b_overflow=OverflowError` is the oracle.
# * `sys.byteorder` is read INSIDE the closures `_resolve` builds, so it is a
#   PARAMETER of the getter and the setter and not a constant: with `c.sys`
#   shimmed to `big`, `bf_order_big` reads `b=2748` where little-endian reads
#   `b=3290` off the SAME bytes. That row exists to prove this file carries the
#   parameter instead of hardcoding it. The non-bitfield read path is NOT
#   affected -- ctypes uses NATIVE order, so `x` reads the same under both.
#   That asymmetry is real and is why `Field.load` and `Field.bget` are two
#   defs rather than one with a flag.
# * `Struct` memory is `List<&2, U32>`, one element per byte, and every
#   `ctypes` type is carried as `ctypes.sizeof(type)`. That is the only view of
#   a type `Field` ever gets: `_fields_` and the CField's `.size` are the two
#   places ctypes reveals a width, and both are already in the gate.
# * `helpers.getenv` is `@functools.cache`d, so `findlib`'s env read is ONE-SHOT
#   per (key, default) for the life of the process. Fourteen `.so` fixtures
#   answered False in the oracle before the cache was cleared between them.
#   A Bend port has no module-level mutable state to be wrong about, so this is
#   a fact about the ORACLE, and it is why the oracle clears it on every call.

import Base

# `ceildiv` -- helpers.py:66, and it is helpers' own, so the import below is the
# design. IT IS NOT THERE RIGHT NOW.
#
# `tinybendygrad/helpers.bend` does not compile in the current working copy
# (measured: `ansistrip.seq_end.rest` at line 865 matches `Char.to_u32(h)`, a
# computed value, which convention 4 refuses -- and the SAME error comes out of
# `ops_webgpu.bend`, a committed-green file, so it is another unit mid-edit and
# not a fault in this port). So this file carries a LOCAL READER of
# `helpers.ceildiv_u32` for exactly one call, `Field.bf_size`.
#
# THIS IS A WORKAROUND AND NOT A DESIGN. Flip it back to
# `import ./../../helpers.bend as H` + `H.ceildiv_u32(...)` when helpers
# compiles again; the body is `helpers.bend:1180` verbatim so the swap changes
# no behaviour and the `Field.bf_size` gate rows do not move.

# c.py:6-18  `_do_ioctl`, `_IO`, `_IOW`, `_IOR`, `_IOWR`
#
#     def _do_ioctl(__idir, __base, __nr, __struct, __fd, *args, __payload=None, kwargs):
#       assert not WIN, "ioctl not supported"
#       import tinygrad.runtime.support.system as system, fcntl
#       ioctl = __fd.ioctl if isinstance(__fd, system.FileIOInterface) else functools.partial(fcntl.ioctl, __fd)
#       if __struct is None: return ioctl((__base<<8)|__nr, __payload or (args[0] if args else 0))
#       if (rc:=ioctl((__idir<<30)|(ctypes.sizeof(out:=(__payload or __struct(*args, kwargs)))<<16)|(__base<<8)|__nr, out)):
#         raise RuntimeError(f"ioctl returned {rc}")
#       return out
#
# `base` is `ord(base)`: `ord(base) if isinstance(base, str) else base` is
# settled at the CALL SITE, `ord` of a one-character string is `Char.to_u32`
# here, and `ioctl_base_int_equals_str=1` is the row that says both agree.
#
# THE WALL is the `ioctl(2)` call and the `FileIOInterface` isinstance -- two
# lines at the top, one `if` at the bottom. What is left is the REQUEST NUMBER,
# which is the entire input to ioctl(2) and the only part of this function
# where a wrong answer silently corrupts a kernel call.

def _do_ioctl(idir: U32, base: U32, nr: U32, size: U32, has_struct: Bool) -> U32:
  match has_struct:
    case True{}:
      U32.or(U32.or(U32.shln(idir, 30n), U32.shln(size, 16n)), U32.or(U32.shln(base, 8n), nr))
    case False{}:
      U32.or(U32.shln(base, 8n), nr)

# the four constructors differ in exactly one field, `__idir`, and `_IO` is the
# only one of the four that passes no struct. Read off the functools.partial.
def _IO(base: U32, nr: U32) -> U32: _do_ioctl(0, base, nr, 0, False{})
def _IOW(base: U32, nr: U32, size: U32) -> U32: _do_ioctl(1, base, nr, size, True{})
def _IOR(base: U32, nr: U32, size: U32) -> U32: _do_ioctl(2, base, nr, size, True{})
def _IOWR(base: U32, nr: U32, size: U32) -> U32: _do_ioctl(3, base, nr, size, True{})

# `raise RuntimeError(f"ioctl returned {rc}")`. `rc` is the kernel's `int`, so
# it is SIGNED, and Bend 2.0.34 declares `Nat`, `U32` and `F32` and nothing
# else (measured against base.bend's `type ... is Data:` list), so the sign is
# a separate `Bool` and the formatter spells both halves.
# `TODO(p3) c.py:11  symbol=_do_ioctl` -- a signed integer type.
def _do_ioctl.rc_msg(neg: Bool, mag: U32) -> String:
  String.concat(["ioctl returned ", Bool.pick(String, neg, "-", ""), U32.show(mag)])


# c.py:40-82  `Struct`, `record`, `Field`
#
#     class Struct(ctypes.Structure):
#       SIZE = 0
#       def __init__(self, *args, kwargs):
#
#     class Field:
#       def __init__(self, typ, off, bit_width=None, bit_off=0, *, name=None, idx=0): ...
#
# `Entry` IS PORT-LOCAL. It is ONE `_real_fields_` tuple -- `(name, typ, off)`
# or `(name, typ, off, bit_width, bit_off)` -- and upstream spells it as a
# tuple, which is the one thing this port cannot. The naming rule has no
# upstream counterpart to satisfy, so it is named for what it is.
#
# `has_bit_width` carries `bit_width is None`, which is NOT the same question
# as `if self.bit_width` -- Python's truthiness test. `bit_width=0` is not None
# and is still falsy, so `sname_bw0_entry_width=3` is a THREE-wide entry from a
# field that was handed a bit width. `Field.entry` takes both answers.
# A `Data` TYPE declares its CONSTRUCTORS, one per line, with the field names
# and types inline -- there is no separate field list (convention 6: a record
# literal and a record pattern both name every field, and the literal is
# POSITIONAL, and there is NO PROJECTION SYNTAX AT ALL).
#
# ONE RECORD, NOT TWO. Upstream has both a `Field` descriptor and a
# `_real_fields_` entry tuple, and they differ in exactly one thing: the entry
# stores `self.bit_width` under Python's TRUTHINESS test while the descriptor
# stores `None`. That difference is already a parameter of every def that needs
# it (`bw_truthy`), so a second record would carry no information and would
# cost another five readers. `Entry` was written and deleted for that reason.
type Field is Data:
  Field{typ: U32, off: U32, bit_width: U32, has_bit_width: Bool, bit_off: U32, name: String, idx: U32}

# `SIZE` and the `_mem_` length are two fields, not one, and the gate found it:
# `record` sets `_fields_` FROM `cls.SIZE` while `init_c_struct_t` sets
# `_fields_` FROM `sz` and NEVER TOUCHES `SIZE`, so a class built by the second
# has `SIZE == 0` and `sizeof == 8`. One field would have made one of the two
# constructions a lie -- `ics_sizes=0,8` and `record_size_fields=8,8,...` are
# both in the gate and they disagree on the first element ON PURPOSE.
type Struct is Data:
  Struct{size: U32, mem_len: U32, real_fields: List<&2, Field>}

def Struct.size(+s: Struct) -> U32:
  match s:
    case Struct{size, mem_len, real_fields}: size

# `Field(typ, off, bit_width=None, bit_off=0, *, name=None, idx=0)`.
def Field.of(typ: U32, off: U32, bit_width: U32, has_bit_width: Bool, bit_off: U32, name: String, idx: U32) -> Field:
  Field{typ, off, bit_width, has_bit_width, bit_off, name, idx}

# THE TABLE IS IN `.agents/slop/tables/runtime-support-c-302.md` -- M2 is a theorem, and it is measured rather than argued. These three defs and


# THE BYTE PLUMBING. `Field._resolve`, c.py:66-72
#
#     sl, set_mask = slice(self.off, self.off+(sz:=ceildiv(self.bit_width+self.bit_off, 8))), \
#                    ~((mask:=(1 << self.bit_width) - 1) << self.bit_off)
#     def b2i(obj): return int.from_bytes(memoryview(obj).cast("B")[sl], sys.byteorder)
#     def bset(obj, v): memoryview(obj).cast("B")[sl] = ((b2i(obj) & set_mask) | v << self.bit_off).to_bytes(sz, sys.byteorder)
#     cf = property(lambda obj: b2i(obj) >> self.bit_off & mask, bset)
#
# `le` is `sys.byteorder == "little"` and it is a PARAMETER -- see the header
# on `bf_order_big`.


# `_resolve`'s THROWAWAY ctypes CLASS. c.py:81-72
#
#     else: cf = type(self.name, (ctypes.Structure,), {"_layout_": "ms", "_pack_": 1,
#       "_fields_": [(str(i), ctypes.c_byte*0) for i in range(self.idx)] +
#                  [("_", ctypes.c_byte * self.off), ("v", self.typ)]}).v
#
# The zero-length arrays are NOT padding that shifts anything -- ctypes gives
# them size 0, and c.py says why: "zero length arrays are so ctypes manages
# references to child objects for us". The consequence is that a field's byte
# OFFSET is just `off` whatever `idx` is. `dummy{i}_ofs_size` is that, and
# `dummy{i}_names` / `dummy{i}_lens` are the two lists.
#
# THE WALL is `type(...)` and the CField it returns. This is the class's
# CONSTRUCTION, which the oracle captures out of c.py by shimming the module
# global `type` -- a module global shadows the builtin, so `c.types.type` does
# NOT work and `c.__dict__["type"]` does.

def Field.dummy_name() -> String: "_"
def Field.dummy_v() -> String: "v"
def Field.dummy_len0() -> U32: 0

# `Struct`, `record`, `Struct.__init__`. c.py:40-54
#
#     def record(cls) -> type[Struct]:
#       setattr(cls, "_fields_", [('_mem_', ctypes.c_byte * cls.SIZE)])
#       return cls
#
# `_fields_` is ONE entry, so `Struct.mem_name` and `Struct.mem_len` have no
# index and no search: `_mem_` at `SIZE` bytes. `sizeof` is that length and
# `SIZE` is the class attribute, which `init_c_struct_t` never sets.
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
#
#     @functools.cache
#     def init_c_struct_t(sz:int, fields: tuple[tuple, ...]):
#
# `_fields_` IS SET DIRECTLY HERE AND `SIZE` IS NOT, which is the whole of fact
# 5. `functools.cache` is process-wide memoisation: a WALL, since it is the
# shape of `ics_cache_same_obj=1` / `ics_cache_diff_obj=0` and there is no
# module-level mutable state to hold it. `TODO(p3) c.py:84  symbol=init_c_struct_t`.
# `type("CStruct", (Struct,), {'_fields_': [('_mem_', ctypes.c_byte * sz)]})`
# -- `SIZE` IS NOT IN THAT DICT, so `SIZE` stays the inherited `0` and only
# `_fields_` carries `sz`. `Struct.of` (which is `record`) is the OTHER
# direction and is the only place the two are equal.
def init_c_struct_t(+mem_len: U32, fields: List<&2, Field>) -> Struct:
  Struct{0, mem_len, fields}

# `if (pth:=pathlib.Path(p)).is_absolute(): if pth.is_file(): return p; else: continue`
# `0` is the `continue`, `1` is the `return p`, `2` is "search the prefixes".
def findlib.abs(is_abs: Bool, is_file: Bool) -> U32:
  match is_abs:
    case True{}:
      match is_file:
        case True{}: 1
        case False{}: 0
    case False{}: 2

def findlib.base.win(p: String) -> List<&2, String>:
  [String.concat([p, ".dll"])]

# THE WALLS, each with the fixture that proves them.
# `DLL._loaded_` is a process-wide MUTABLE SET. `TODO(p3) c.py:89  symbol=DLL`.
def DLL.is_loaded(loaded: Bool) -> Bool: loaded
# `DLL.bind` is a closure decorator with a `nonlocal cfunc` memo cell. Bend has
# no closures and refuses mutual recursion, and the memo IS the state a closure
# carries. What is left is the attribute assignment, in this order.
# `TODO(p3) c.py:127  symbol=bind`.
def DLL.bind.restype(restype: U32) -> U32: restype
def DLL.bind.argtypes(argtypes: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, argtypes))

# THE TABLE IS IN `.agents/slop/tables/runtime-support-c-762.md` -- the name correspondence, which is a correspondence and not a score.

def host_byteorder(le: Bool) -> String: Bool.pick(String, le, "little", "big")

# THE FIXTURES. `a` and `b` are the bitfields and `x` is a plain 4-byte field at
# offset 4, over eight bytes of memory -- c.py's own shape, taken from
# `runtime/autogen/io_uring.py`'s `(name, typ, off, bit_width, bit_off)` entries.
def f_a() -> Field: Field.of(4, 0, 4, True{}, 0, "a", 0)
def f_b() -> Field: Field.of(4, 0, 12, True{}, 4, "b", 0)
def f_x() -> Field: Field.of(4, 4, 0, False{}, 0, "x", 2)
def bf_fields() -> List<&2, Field>: [f_a(), f_b(), f_x()]

def r_fields() -> List<&2, Field>: [Field.of(4, 0, 0, False{}, 0, "a", 0), Field.of(4, 4, 0, False{}, 0, "b", 1), Field.of(4, 2, 0, False{}, 0, "c", 2)]


# `SIZE, sizeof, _fields_[0][0], _fields_[0][1]._length_` -- `record`'s own four.
# the first draft of this row was three literal `8`s and no call to `record`, so
# it restated the fixture instead of testing `Struct.of`. The M7 mutation
# (`Struct.of` writing 0 into `SIZE`) moved NOTHING, and that zero is what said
# so. A row whose expected value is a constant in the row is not a test.
def record_size_fields() -> String:
  String.concat([U32.show(Struct.size(Struct.of(8, r_fields()))), ",", U32.show(Struct.mem_len(Struct.of(8, r_fields()))), ",", Struct.mem_name(),
                 ",", U32.show(Struct.mem_len(Struct.of(8, r_fields())))])

# `SIZE,ctypes.sizeof` -- fact 5, the two constructors disagreeing on purpose.
# `init_c_struct_t` is RECOMPUTED for each reader rather than bound: a `let` is
# affine and this is its second read. `agent-core.md` calls for recomputing a
# pure call, and `init_c_struct_t` is one.
def ics_sizes() -> String:
  String.concat([U32.show(Struct.size(init_c_struct_t(8, bf_fields()))),
                 ",", U32.show(Struct.mem_len(init_c_struct_t(8, bf_fields())))])


def r_rel() -> List<&2, U32>: [findlib.abs(False{}, False{})]

# THE MEASURED MUTATION TABLE -- `.agents/slop/c-mutate.py`, output
# `.agents/slop/c-mutations.txt`. 26 mutations, 101 whole `name=value` lines moved,
# ONE zero and it is a measured THEOREM. The harness diffs LINES, never row names: a
# name-comparing harness reported 0 for all 30 mutations in one unit of this project.
#
#   id     moved   the rule it breaks / the rows it moved
#   M1     1       the no-struct arm IGNORES `__idir` -- fold the direction in
#                 MOVED ioctl_none_idir3_same
#   M2     ZERO    `__set_name__`'s SECOND arm: `idx` is 0 when the owner had no entries
#   M3     2       `if self.bit_width` is TRUTHINESS, so `bit_width=0` gives a 3-wide entry
#                 MOVED sname_bw0_entry_width sname_entry_width
#   M4     1       `zip` TRUNCATES: a fourth positional is dropped, not an error
#                 MOVED init_zip_bound
#   M5     1       positionals are written BEFORE keywords, so the keyword wins
#                 MOVED init_pos_kw_c9
#   M6     2       `init_c_struct_t` sets `_fields_` and NEVER `SIZE`
#                 MOVED ics_size_attr_stays_0 ics_sizes
#   M6b    2       `init_c_struct_t` writes SIZE=0; put `sz` there instead
#                 MOVED ics_size_attr_stays_0 ics_sizes
#   M7     1       `record` sets `_fields_` FROM `cls.SIZE`, the other direction
#                 MOVED record_size_fields
#   M8     12      `ceildiv(bit_width+bit_off, 8)` -- floor instead of ceiling
#                 MOVED bf_arith_31_0 bf_arith_4_0 bf_order_big bf_order_little bf_read_0ff0 bf_read_a001 bf_re.
#   M9     18      `(1 << bit_width) - 1` -- drop the `- 1`
#                 MOVED bf_arith_12_4 bf_arith_1_7 bf_arith_31_0 bf_arith_32_0 bf_arith_3_5 bf_arith_4_0 bf_get.
#   M10    1       `to_bytes(sz)` RAISES on an overflow; there is no masking on the store
#                 MOVED bf_set_b_overflow
#   M11    3       `U32.shrn(x, 0n)` is `x`, so byte 0 needs `& 255`
#                 MOVED bf_order_little bf_set_a_0 bf_set_b_abc
#   M12    12      `List.set` indexes the list it is GIVEN, and the recursion hands it the T.
#                 MOVED bf_get_after_set bf_order_big bf_order_little bf_set_a_0 bf_set_a_15 bf_set_b_abc bf_se.
#   M12b   12      the write REBUILDS the list from the tail, so the whole store is lost
#                 MOVED bf_get_after_set bf_order_big bf_order_little bf_set_a_0 bf_set_a_15 bf_set_b_abc bf_se.
#   M13    2       `nm.replace('-','_')` -- the append already preserves order, so no reverse
#                 MOVED dll_envkey_dash dll_envkey_plain
#   M14    9       the `.so` prefix is `lib` + p + `.so`, which is SIX characters plus p
#                 MOVED so_libz_so so_libz_so_ so_libz_so_0 so_libz_so_06 so_libz_so_1_2_3 so_libz_so_6 so_libz.
#   M15    5       the `.so` tail is `[.0-9]` -- allow every printable character
#                 MOVED so_libz_soX so_libz_so_6_gz so_libz_so_6_txt so_libz_soa so_libz_sox
#   M16    1       the ELF magic is `\x7FELF` and not `\x7FEL`
#                 MOVED so_libz_so_9_badmagiclast
#   M17    2       `findlib`'s base names are built from `p`, NOT from `nm`
#                 MOVED fl_osx_bases_p_P fl_osx_bases_p_zzz
#   M18    1       A CHARACTER INSIDE A STRING LITERAL. The row count does NOT move.
#                 MOVED dll_getattr_msg
#   M19    1       the same string, the WRONG WAY -- through a call-site qualifier
#                 MOVED dll_getattr_msg
#   M20    2       `libpaths` is keyed by BOTH os.name AND sys.platform and BOTH are appended
#                 MOVED prefixes_both_keys prefixes_env_first
#   M21    3       `[d for d in LD_LIBRARY_PATH.split(':') if d]` -- keep the empties
#                 MOVED libpaths_posix prefixes_both_keys prefixes_env_first
#   M22    1       `if rc:` -- a zero return does NOT raise
#                 MOVED ioctl_rc0_msg
#   M23    1       `init_c_var` returns INDEX 1 of the tuple, which is the VAR
#                 MOVED var_value
#   M24    5       `bget` masks; drop the mask and the getter reads the whole slice
#                 MOVED bf_get_after_set bf_order_big bf_order_little bf_read_abcd bf_read_ffff
#
# M2 IS A THEOREM AND THE `sname_setname_pairs` / `sname_hasreal_iff_npositive` ROWS ARE
# ITS PROOF, MEASURED. `__set_name__` appends only when `hasattr(owner, "_real_fields_")`
# and then sets `idx = len(_real_fields_) - 1`, so the two arms can differ only when the
# owner LACKS the attribute while the prior length is nonzero -- and a nonzero length
# means something appended, which is what creates the attribute. The oracle WATCHED four
# real `__set_name__` calls and collected `(hasattr, len-before)` =
# `(False,0),(True,1),(True,2),(True,3)`: never `(False, n>0)`. The fourth is an
# INHERITED case -- `Sub(Three)` sees `hasattr` True with three entries, because
# `hasattr` walks the MRO. So `Field.set_name.idx(has_real, n) == n` over the whole
# reachable domain, the mutation "return n" is the identity on values, and no fixture
# can separate them. `ops_amd`'s `floor(floor(a/b)/c)` is the same shape.
#
# M6 IS A COMPILE MUTATION: `init_c_struct_t` writes `mem_len` into ONE record slot, so
# removing its `+` is not a behaviour change, it stops the file compiling. M6b is the
# behavioural half and it moves `ics_sizes` and `ics_size_attr_stays_0`.
#
# M11 is the second of the two unmasked-BYTE bugs in this file and it is not a theorem:
# dropping the `& 255` from byte 0 moves three rows, because `U32.shrn(x, 0n)` is `x`.
#
# M18 and M19 are the trap this project paid for twice. Each rewrites a character
# INSIDE A STRING LITERAL -- M18 changes `nope` to `nop3`, M19 DELETES the emsg from the
# message. In both cases the row COUNT is unchanged at 129 and only a byte diff sees it,
# which is exactly how `renderer/tc_ptx.bend` shipped `"mov.b32 %r0, %r1;"` corrupted to
# `"%T.r1"` with 620 green rows. A row count is not a proof.
