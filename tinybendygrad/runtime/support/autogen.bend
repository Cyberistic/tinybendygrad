
# WALL 1 -- the libclang FFI. autogen.py:5-80 is 76 lines of ctypes and every

import Base


def ty_char_u() -> U32: 4
def ty_uchar() -> U32: 5
def ty_ushort() -> U32: 8
def ty_uint() -> U32: 9
def ty_ulong() -> U32: 10
def ty_ulonglong() -> U32: 11
def ty_char_s() -> U32: 13
def ty_schar() -> U32: 14
def ty_short() -> U32: 16
def ty_int() -> U32: 17
def ty_long() -> U32: 18
def ty_longlong() -> U32: 19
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

# SECTION 4 -- `uints` / `ints` / `fps` / `specs`, autogen.py:87-89.

def uints() -> List<&2, U32>:
  [ty_char_u(), ty_uchar(), ty_ushort(), ty_uint(), ty_ulong(), ty_ulonglong()]

def ints_tail() -> List<&2, U32>:
  [ty_char_s(), ty_schar(), ty_short(), ty_int(), ty_long(), ty_longlong()]

def ints() -> List<&2, U32>: List.append(&2, U32, uints(), ints_tail())

def u32_in(+k: U32, xs: List<&2, U32>) -> Bool:
  match xs:
    case Nil{}: False{}
    case +x <> rest: Bool.pick(Bool, U32.is_eq(x, k), True{}, u32_in(k, rest))

# SECTION 6 -- `base_rules`, autogen.py:82. PORTED AS DATA. WALL 2 is the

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

    