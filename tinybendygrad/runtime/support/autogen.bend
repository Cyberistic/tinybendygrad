
# WALL 1 -- the libclang FFI. autogen.py:5-80 is 76 lines of ctypes and every

import Base


def ty_void() -> U32: 2
def ty_bool() -> U32: 3
def ty_char_u() -> U32: 4
def ty_uchar() -> U32: 5
def ty_ushort() -> U32: 8
def ty_uint() -> U32: 9
def ty_ulong() -> U32: 10
def ty_ulonglong() -> U32: 11
def ty_char_s() -> U32: 13
def ty_schar() -> U32: 14
def ty_wchar() -> U32: 15
def ty_short() -> U32: 16
def ty_int() -> U32: 17
def ty_long() -> U32: 18
def ty_longlong() -> U32: 19
def ty_float() -> U32: 21
def ty_double() -> U32: 22
def ty_longdouble() -> U32: 23
def ty_functionnoproto() -> U32: 110
def ty_functionproto() -> U32: 111

def cur_objcsuperclassref() -> U32: 40


# autogen.py:91 tmap -- a CXType kind and the ctypes spelling `tname` emits.
type TE is Data: TE{kind: U32, cty: String}

# autogen.py:108 typehint -- a CXType kind and the PYTHON annotation it emits.
type TH is Data: TH{kind: U32, hint: String}

# autogen.py:82 base_rules -- one regex rewrite rule.
type BR is Data: BR{pat: String, rep: String}

type KD is Data: KD{kind: U32, nm: String}

# SECTION 2 -- table plumbing.

def str_in(+k: String, xs: List<&2, String>) -> Bool:
  match xs:
    case Nil{}: False{}
    case +s <> rest: Bool.pick(Bool, String.eq(s, k), True{}, str_in(k, rest))

# SECTION 3 -- `tmap`, autogen.py:91. PORTED, BOTH DIRECTIONS.
def tmap() -> List<&2, TE>:
  [TE{ty_void(), "None"},
   TE{ty_bool(), "ctypes.c_bool"},
   TE{ty_char_u(), "ctypes.c_ubyte"},
   TE{ty_uchar(), "ctypes.c_ubyte"},
   TE{ty_ushort(), "ctypes.c_uint16"},
   TE{ty_uint(), "ctypes.c_uint32"},
   TE{ty_ulong(), "ctypes.c_uint64"},
   TE{ty_ulonglong(), "ctypes.c_uint64"},
   TE{ty_char_s(), "ctypes.c_char"},
   TE{ty_schar(), "ctypes.c_byte"},
   TE{ty_wchar(), "ctypes.c_wchar"},
   TE{ty_short(), "ctypes.c_int16"},
   TE{ty_int(), "ctypes.c_int32"},
   TE{ty_long(), "ctypes.c_int64"},
   TE{ty_longlong(), "ctypes.c_int64"},
   TE{ty_float(), "ctypes.c_float"},
   TE{ty_double(), "ctypes.c_double"},
   TE{ty_longdouble(), "ctypes.c_longdouble"}]

# SECTION 4 -- `uints` / `ints` / `fps` / `specs`, autogen.py:87-89.

def uints() -> List<&2, U32>:
  [ty_char_u(), ty_uchar(), ty_ushort(), ty_uint(), ty_ulong(), ty_ulonglong()]

def ints_tail() -> List<&2, U32>:
  [ty_char_s(), ty_schar(), ty_short(), ty_int(), ty_long(), ty_longlong()]

def ints() -> List<&2, U32>: List.append(&2, U32, uints(), ints_tail())

def fps() -> List<&2, U32>: [ty_functionproto(), ty_functionnoproto()]

def specs() -> List<&2, U32>: [cur_objcsuperclassref()]

def u32_in(+k: U32, xs: List<&2, U32>) -> Bool:
  match xs:
    case Nil{}: False{}
    case +x <> rest: Bool.pick(Bool, U32.is_eq(x, k), True{}, u32_in(k, rest))

# SECTION 5 -- `arc_families`, autogen.py:98.
def arc_families() -> List<&2, String>:
  ["alloc", "copy", "mutableCopy", "new"]

# SECTION 6 -- `base_rules`, autogen.py:82. PORTED AS DATA. WALL 2 is the

def base_rules() -> List<&2, BR>:
  [BR{"\\s*\\\\\\n\\s*", " "},
   BR{"\\s*\\n\\s*", " "},
   BR{"//.*", ""},
   BR{"/\\*.*?\\*/", ""},
   BR{"\\b(0[xX][0-9a-fA-F]+|\\d+)[uUlL]+\\b", "\\1"},
   BR{"\\b0+(?=\\d)", ""},
   BR{"\\s*&&\\s*", " and "},
   BR{"\\s*\\|\\|\\s*", " or "},
   BR{"\\s*!\\s*", " not "},
   BR{"(struct|union|enum)\\s*([a-zA-Z_][a-zA-Z0-9_]*\\b)", "\\1_\\2"},
   BR{"\\((unsigned )?(char|uint64_t)\\)", ""},
   BR{"^.*\\d+:\\d+.*$", ""},
   BR{"^.*\\w##\\w.*$", ""}]

# SECTION 7 -- `normalize`, autogen.py:100. PORTED.

def py_keywords() -> List<&2, String>:
  ["False", "None", "True", "and", "as", "assert", "async", "await", "break", "class", "continue",
   "def", "del", "elif", "else", "except", "finally", "for", "from", "global", "if", "import",
   "in", "is", "lambda", "nonlocal", "not", "or", "pass", "raise", "return", "try", "while",
   "with", "yield"]

def normalize(+n: String) -> String:
  Bool.pick(String, str_in(n, py_keywords()), String.concat(["_", n]), n)

# SECTION 8 -- `attrs`, autogen.py:77.

def attrs_mem(+k: U32, xs: List<&2, U32>) -> Bool:
  match xs:
    case Nil{}: False{}
    case +x <> rest: Bool.pick(Bool, U32.is_eq(x, k), True{}, attrs_mem(k, rest))

# SECTION 9 -- `typehint`, autogen.py:107-110. PORTED, BOTH DIRECTIONS.

type Fld is Data: Fld{nm: String, ty: Ty, off: U32, bw: U32, isbf: Bool}

type Ty is Data:
  Ty{kind: U32, nm: String, size: U32, sub: List<&2, Ty>, arrn: U32, canon: List<&2, Ty>,
     decl: List<&2, Cur>, ret: List<&2, Ty>, args: List<&2, Ty>, flds: List<&2, Fld>}

type Cur is Data:
  Cur{kind: U32, nm: String, link: U32, anon: Bool, ty: Ty, kids: List<&2, Cur>,
      attrs: List<&2, U32>, vs: String, vu: String}

# (autogen.py:104, :114). bend has no closures and no mutable bindings, so they

type Gt is Data: Gt{nm: String, tnm: String, defd: Bool, ln: Nat}
type G is Data: G{lines: List<&2, String>, typs: List<&2, Gt>, anon: Nat, objc: Bool}

def g0() -> G: G{Nil{}, Nil{}, 0n, False{}}

# autogen.py:113 the suggested name for an ELABORATED type, and :128/:142 the
def colon() -> Char: ':'

def underscore() -> Char: '_'

def space() -> Char: ' '

def rep_emit2(+pend: Bool, +c: Char) -> List<&2, Char>:
  Bool.pick(List<&2, Char>, pend,
    Bool.pick(List<&2, Char>, Char.is_eq(c, colon()), [underscore()], [colon(), c]),
    Bool.pick(List<&2, Char>, Char.is_eq(c, colon()), Nil{}, [c]))

def rep_next(+pend: Bool, +c: Char) -> Bool:
  Bool.pick(Bool, pend, False{}, Char.is_eq(c, colon()))

def rep_go2(cs: List<&2, Char>, acc: List<&2, Char>, +pend: Bool) -> List<&2, Char>:
  match cs:
    case Nil{}: List.append(&2, Char, acc, Bool.pick(List<&2, Char>, pend, [colon()], Nil{}))
    case +c1 <> rest: rep_go2(rest, List.append(&2, Char, acc, rep_emit2(pend, c1)), rep_next(pend, c1))

# SECTION 16 -- the MAIN PROLOGUE, autogen.py:273-276. PORTED.


# autogen.py:273-276 hardcodes. Not one of the 36 table rows mentions a symbol

type BI is Data: BI{i: Nat, rows: List<&2, String>}

    