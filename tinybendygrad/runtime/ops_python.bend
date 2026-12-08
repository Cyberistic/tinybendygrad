#   MEASURED, with the plants as the control: upstream's `exec_alu` tuple branch (ops.py:1423)
import Base
import ../base.bend as F
import ../helpers.bend as H
import ../LAWS/spec.bend as S
import ../dtype.bend as D
import ../uop/ops.bend as O
import ../uop/symbolic.bend as SY

# picks `exec_alu`'s lane AND what makes CAST sign-aware: ops_python.py:154 reads

type Elem is Data:
  # A scalar. `b` is the storage bit pattern, `d` the dtype it is read at.
  Sc{b: U32, d: S.Dt}
  # A bare memoryview -- what PARAM and BUFFER bind (ops_python.py:105).
  Bf{b: U32}
  # `offset is None`, which ops_python.py:19 turns into a 0.0 load.
  Rf{b: U32, o: U32, n: Bool}

def Elem.bits(+e: Elem) -> U32:
  match e:
    case Sc{b, d}: b
    case _: 0

def Elem.dt(+e: Elem) -> S.Dt:
  match e:
    case Sc{b, d}: d
    case _: S.void()

def Elem.is_scalar(+e: Elem) -> Bool:
  match e:
    case Sc{b, d}: True{}
    case _: False{}

# zero. ops_python.py:16/28 branch on `i is None` and :121 on

def Elem.buf(+e: Elem) -> U32:
  match e:
    case Bf{b}: b
    case Rf{b, o, n}: b
    case _: 0

def Elem.off(+e: Elem) -> U32:
  match e:
    case Rf{b, o, n}: o
    case _: 0

def Elem.off_none(+e: Elem) -> Bool:
  match e:
    case Rf{b, o, n}: n
    case _: False{}


def is_hspace(+c: U32) -> Bool:
  Bool.or(U32.is_eq(c, 32), Bool.or(U32.is_eq(c, 9), U32.is_eq(c, 13)))

def sp() -> Char: Char.from_u32(32)

def keep_word(s: String) -> Bool:
  Bool.not(String.is_empty(s))

def words(s: String) -> List<&2, String>:
  List.filter(~String, ~keep_word, String.split(String.trim(s), sp()))

def word_at(+i: U32, ws: List<&2, String>) -> Maybe<&2, String>:
  List.get(&2, String, ws, U32.to_nat(i))

def str_of(m: Maybe<&2, String>) -> String:
  match m:
    case Some{v}: v
    case None{}: "-"

def num(s: String) -> Maybe<&2, U32>:
  U32.read(s)

def num_of(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{v}: v
    case None{}: 0

def w(+ws: List<&2, String>, +k: Nat) -> String:
  Maybe.default(&2, String, List.get(&2, String, ws, k), "-")

def hexdig_is_digit(+c: U32) -> Bool: Bool.and(U32.is_ge(c, 48), U32.is_le(c, 57))

def hexdig_is_lower(+c: U32) -> Bool: Bool.and(U32.is_ge(c, 97), U32.is_le(c, 102))

def hexdig_is_upper(+c: U32) -> Bool: Bool.and(U32.is_ge(c, 65), U32.is_le(c, 70))

def hexdig_ok(+c: U32) -> Bool:
  Bool.or(hexdig_is_digit(c), Bool.or(hexdig_is_lower(c), hexdig_is_upper(c)))

def hexdig_val(+c: U32) -> U32:
  Bool.pick(U32, hexdig_is_digit(c), U32.sub(c, 48),
    Bool.pick(U32, hexdig_is_lower(c), U32.sub(c, 87), U32.sub(c, 55)))

def hexdig(+c: U32) -> Maybe<U32>:
  Bool.pick(Maybe<U32>, hexdig_ok(c), Some{hexdig_val(c)}, None{})

def hexdig_str(+v: U32) -> String:
  Bool.pick(String, U32.is_lt(v, 16), String.from_list([Char.from_u32(48), Char.from_u32(v)]),
    String.from_list([Char.from_u32(48), Char.from_u32(55)]))

def hex_str2(+v: U32) -> String:
  String.concat([hexdig_str(U32.div(v, 16)), hexdig_str(U32.mod(v, 16))])

def bytes.fin(+ok: Bool, +live: Bool, acc: List<U32>) -> (Bool & List<U32>):
  match live:
    case True{}: (False{}, acc)
    case False{}: (ok, acc)

def bytes.acc(+ok: Bool, +c: U32, +pend: U32, acc: List<U32>) -> List<U32>:
  match ok:
    case True{}: U32.add(U32.mul(hexdig_val(pend), 16), hexdig_val(c)) <> acc
    case False{}: acc

def Prog.chars1(cs: List<&2, Char>, acc: List<&1, Char>) -> List<&1, Char>:
  match cs:
    case Nil{}: acc
    case h <> t: Prog.chars1(t, h <> acc)

def Prog.bytes1(cs: List<&1, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}: acc
    case h <> t: Prog.bytes1(t, h <> acc)

def bytes.go(cs: List<Char>, acc: List<U32>, +ok: Bool, +pend: U32, +live: Bool) ->
  (Bool & List<U32>):
  match cs live:
    case Nil{} _: bytes.fin(ok, live, acc)
    case h <> t True{}:
      +c = Char.to_u32(h)
      +k = hexdig_ok(c)
      bytes.go(t, bytes.acc(k, c, pend, acc), Bool.and(ok, k), 0, False{})
    case h <> t False{}:
      bytes.go(t, acc, ok, Char.to_u32(h), True{})

def bytes_of(cs: List<Char>) -> (Bool & List<U32>):
  bytes.go(cs, Nil{}, True{}, 0, False{})

def bytes_ok(r: (Bool & List<U32>)) -> Bool:
  (ok, bs) = r
  ok

def list_of(r: (Bool & List<U32>)) -> List<U32>:
  (ok, bs) = r
  bs


def op_of(nm: String) -> Maybe<&1, O.Op>:
  match nm:
    case "PARAM": Some{O.OpsPARAM{}}
    case "BUFFER": Some{O.OpsBUFFER{}}
    case "CONST": Some{O.OpsCONST{}}
    case "CAST": Some{O.OpsCAST{}}
    case "BITCAST": Some{O.OpsBITCAST{}}
    case "SPECIAL": Some{O.OpsSPECIAL{}}
    case "INDEX": Some{O.OpsINDEX{}}
    case "SHRINK": Some{O.OpsSHRINK{}}
    case "LOAD": Some{O.OpsLOAD{}}
    case "STORE": Some{O.OpsSTORE{}}
    case "STACK": Some{O.OpsSTACK{}}
    case "AFTER": Some{O.OpsAFTER{}}
    case "RANGE": Some{O.OpsRANGE{}}
    case "BACKEDGE": Some{O.OpsBACKEDGE{}}
    case "END": Some{O.OpsEND{}}
    case "IF": Some{O.OpsIF{}}
    case "ENDIF": Some{O.OpsENDIF{}}
    case "BARRIER": Some{O.OpsBARRIER{}}
    case "SINK": Some{O.OpsSINK{}}
    case "NOOP": Some{O.OpsNOOP{}}
    case "ADD": Some{O.OpsADD{}}
    case "SUB": Some{O.OpsSUB{}}
    case "MUL": Some{O.OpsMUL{}}
    case "MAX": Some{O.OpsMAX{}}
    case "MULACC": Some{O.OpsMULACC{}}
    case "NEG": Some{O.OpsNEG{}}
    case "AND": Some{O.OpsAND{}}
    case "OR": Some{O.OpsOR{}}
    case "XOR": Some{O.OpsXOR{}}
    case "SHL": Some{O.OpsSHL{}}
    case "SHR": Some{O.OpsSHR{}}
    case "CMPLT": Some{O.OpsCMPLT{}}
    case "CMPEQ": Some{O.OpsCMPEQ{}}
    case "CMPNE": Some{O.OpsCMPNE{}}
    case "TRUNCDIV": Some{O.OpsTRUNCDIV{}}
    case "TRUNCMOD": Some{O.OpsTRUNCMOD{}}
    case "DIV": Some{O.OpsDIV{}}
    case "MOD": Some{O.OpsMOD{}}
    case "LOG2": Some{O.OpsLOG2{}}
    case "EXP2": Some{O.OpsEXP2{}}
    case "SQRT": Some{O.OpsSQRT{}}
    case "RECIP": Some{O.OpsRECIP{}}
    case "SIN": Some{O.OpsSIN{}}
    case "POW": Some{O.OpsPOW{}}
    case "TRUNC": Some{O.OpsTRUNC{}}
    case "WHERE": Some{O.OpsWHERE{}}
    case _: None{}

# THE ALU LANE. `exec_alu` -- ops.py:1427 -- with the tuple branch (WALL 4) and
def ex_i64_of(+uns: Bool, +b: U32) -> H.I64:
  Bool.pick(H.I64, uns, H.i64_of_hi_lo(0, b), H.i64_of_i32(b))

def elem_c.dt(+d: S.Dt, +b: U32) -> O.Const:
  Bool.pick(O.Const, S.Dt.is_float(d), O.CFloat{F.F32.from_bits(b)},
    Bool.pick(O.Const, S.Dt.is_bool(d), O.CBool{U32.is_ne(b, 0)},
      O.CInt{ex_i64_of(S.Dt.is_unsigned(d), b)}))

def is_f(+e: Elem) -> Bool:
  match e:
    case Sc{b, d}: S.Dt.is_float(d)
    case _: False{}

def elem_c(+e: Elem) -> O.Const:
  match e:
    case Sc{b, d}: elem_c.dt(d, b)
    case _: O.CInvalid{}

def bits_of(+c: O.Const) -> U32:
  match c:
    case O.CInt{i}: H.lo32(i)
    case O.CFloat{f}: F32.bits(f)
    case O.CBool{b}: Bool.to_u32(b)
    case _: 0

def elem_of(+b: U32, d: S.Dt) -> Elem: Sc{b, d}

# ends with `truncate.get(dtype)(result)` (ops.py:1435) and `truncate` for the
def dt_mask(+d: S.Dt) -> U32:
  Bool.pick(U32, Bool.and(S.Dt.is_unsigned(d), U32.is_lt(S.Dt.bits(d), 32)),
    U32.sub(U32.shln(1, U32.to_nat(S.Dt.bits(d))), 1), 4294967295)

def dt_masked(+b: U32, +d: S.Dt) -> U32: U32.and(b, dt_mask(d))

def got(c: Maybe<&1, O.Const>, +d: S.Dt) -> Elem:
  match c:
    case Some{v}: elem_of(dt_masked(bits_of(v), d), d)
    case None{}: elem_of(0, d)

# `python_alu` (ops.py:1417-1424) is a PYTHON-NUMBER table, so the ops whose
def op_is_mathy(op: O.Op) -> Bool:
  O.op_in([O.OpsLOG2{}, O.OpsEXP2{}, O.OpsSQRT{}, O.OpsRECIP{}, O.OpsSIN{},
    O.OpsPOW{}], op)

# `ops_python.py:126-127` increments `values[u][j]`, and :129 compares against
def b_of(+e: Elem) -> U32:
  match e:
    case Sc{b, d}: b
    case _: 0

# the lane input is a value, not a bit pattern. ops.py:1425 picks the lane from
def f32_i32(+b: U32) -> F32:
  Bool.pick(F32, U32.is_ge(b, 2147483648), F32.neg(U32.to_f32(U32.sub(0, b))), U32.to_f32(b))

def f_of.dt(+d: S.Dt, +b: U32) -> F32:
  Bool.pick(F32, S.Dt.is_float(d), F.F32.from_bits(b),
    Bool.pick(F32, S.Dt.is_unsigned(d), U32.to_f32(b), f32_i32(b)))

def f_of(+e: Elem) -> F32:
  match e:
    case Sc{b, d}: f_of.dt(d, b)
    case _: 0.0

def ci_of(+e: Elem) -> U32: b_of(e)

def cf_of(+e: Elem) -> F32: f_of(e)

# they ARE ops.py:1432-1435's body, and reusing them is the point.
def alu_lane(+op: O.Op, f1: Bool, f2: Bool, f3: Bool) -> Bool:
  Bool.or(op_is_mathy(op), Bool.or(f1, Bool.or(f2, f3)))

def alu1i(+op: O.Op, +dt: S.Dt, +a: Elem) -> Elem:
  got(SY.exec_alu_i32(S.Dt.is_unsigned(dt), op, SY.I3{1, ci_of(a), 0, 0}), dt)

def alu1f(+op: O.Op, +dt: S.Dt, +a: Elem) -> Elem:
  got(SY.exec_alu_f32(op, 1, cf_of(a), 0.0, 0.0), dt)

def alu1.by(+op: O.Op, +dt: S.Dt, +a: Elem, f: Bool) -> Elem:
  match f:
    case True{}: alu1f(op, dt, a)
    case False{}: alu1i(op, dt, a)

def alu1(+op: O.Op, +dt: S.Dt, +a: Elem) -> Elem:
  alu1.by(op, dt, a, alu_lane(op, is_f(a), False{}, False{}))

def alu2i(+op: O.Op, +dt: S.Dt, +a: Elem, +b: Elem) -> Elem:
  got(SY.exec_alu_i32(S.Dt.is_unsigned(dt), op, SY.I3{2, ci_of(a), ci_of(b), 0}), dt)

def alu2f(+op: O.Op, +dt: S.Dt, +a: Elem, +b: Elem) -> Elem:
  got(SY.exec_alu_f32(op, 2, cf_of(a), cf_of(b), 0.0), dt)

def alu2.by(+op: O.Op, +dt: S.Dt, +a: Elem, +b: Elem, f: Bool) -> Elem:
  match f:
    case True{}: alu2f(op, dt, a, b)
    case False{}: alu2i(op, dt, a, b)

def alu2(+op: O.Op, +dt: S.Dt, +a: Elem, +b: Elem) -> Elem:
  alu2.by(op, dt, a, b, alu_lane(op, is_f(a), is_f(b), False{}))

def alu3i(+op: O.Op, +dt: S.Dt, +a: Elem, +b: Elem, +c: Elem) -> Elem:
  got(SY.exec_alu_i32(S.Dt.is_unsigned(dt), op, SY.I3{3, ci_of(a), ci_of(b), ci_of(c)}), dt)

def alu3f(+op: O.Op, +dt: S.Dt, +a: Elem, +b: Elem, +c: Elem) -> Elem:
  got(SY.exec_alu_f32(op, 3, cf_of(a), cf_of(b), cf_of(c)), dt)

def alu3.by(+op: O.Op, +dt: S.Dt, +a: Elem, +b: Elem, +c: Elem, f: Bool) -> Elem:
  match f:
    case True{}: alu3f(op, dt, a, b, c)
    case False{}: alu3i(op, dt, a, b, c)

def alu3(+op: O.Op, +dt: S.Dt, +a: Elem, +b: Elem, +c: Elem) -> Elem:
  alu3.by(op, dt, a, b, c, alu_lane(op, is_f(a), is_f(b), is_f(c)))

type Uop is Data:
  Uop{op: O.Op, dt: S.Dt, kind: U32, a: U32, b: U32, slot: U32, run: U32,
      srcs: List<&2, U32>, sslot: List<&2, U32>}

def Uop.op(+u: Uop) -> O.Op:
  match u:
    case Uop{op, dt, kind, a, b, slot, run, srcs, sslot}: op

def Uop.dt(+u: Uop) -> S.Dt:
  match u:
    case Uop{op, dt, kind, a, b, slot, run, srcs, sslot}: dt

def Uop.kind(+u: Uop) -> U32:
  match u:
    case Uop{op, dt, kind, a, b, slot, run, srcs, sslot}: kind

def Uop.a(+u: Uop) -> U32:
  match u:
    case Uop{op, dt, kind, a, b, slot, run, srcs, sslot}: a

def Uop.b(+u: Uop) -> U32:
  match u:
    case Uop{op, dt, kind, a, b, slot, run, srcs, sslot}: b

def Uop.slot(+u: Uop) -> U32:
  match u:
    case Uop{op, dt, kind, a, b, slot, run, srcs, sslot}: slot

def Uop.run(+u: Uop) -> U32:
  match u:
    case Uop{op, dt, kind, a, b, slot, run, srcs, sslot}: run

def Uop.srcs(+u: Uop) -> List<&2, U32>:
  match u:
    case Uop{op, dt, kind, a, b, slot, run, srcs, sslot}: srcs

def Uop.sslot(+u: Uop) -> List<&2, U32>:
  match u:
    case Uop{op, dt, kind, a, b, slot, run, srcs, sslot}: sslot

def Uop.slot.list(+us: List<&2, Uop>, acc: List<&2, U32>) -> List<&2, U32>:
  match us:
    case Nil{}: List.reverse(&2, U32, acc)
    case h <> t: Uop.slot.list(t, Uop.slot(h) <> acc)

def Uop.sslot.of(ss: List<&2, U32>, +slots: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}: acc
    case h <> t: Uop.sslot.of(t, slots, List.append(&2, U32, acc,
      [Maybe.default(&2, U32, List.get(&2, U32, slots, U32.to_nat(h)), 0)]))

def Uop.with.sslot(+u: Uop, ss: List<&2, U32>) -> Uop:
  match u:
    case Uop{op, dt, kind, a, b, slot, run, srcs, _sslot}:
      Uop{op, dt, kind, a, b, slot, run, srcs, ss}

def Uop.slots.go(+slots: List<&2, U32>, todo: List<&2, Uop>, acc: List<&2, Uop>) -> List<&2, Uop>:
  match todo:
    case Nil{}: List.reverse(&2, Uop, acc)
    case h <> t:
      +lh = h
      Uop.slots.go(slots, t, Uop.with.sslot(lh, Uop.sslot.of(Uop.srcs(lh), slots, Nil{})) <> acc)

def Uop.slots(+us: List<&2, Uop>) -> List<&2, Uop>:
  +ls = us
  Uop.slots.go(Uop.slot.list(ls, Nil{}), ls, Nil{})

def Uop.nth(ss: List<&2, U32>, +k: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, ss, k), 0)

def Uop.src0(+u: Uop) -> U32: Uop.nth(Uop.srcs(u), 0n)

def Uop.src1(+u: Uop) -> U32: Uop.nth(Uop.srcs(u), 1n)

def Uop.nsrc(+u: Uop) -> U32: U32.from_nat(List.length(&2, U32, Uop.srcs(u)))

def Uop.at.go(us: List<&2, Uop>, +i: Nat) -> Maybe<&2, Uop>:
  match us i:
    case Nil{} _ : None{}
    case h <> t 0n: Some{h}
    case _ <> t 1n+p: Uop.at.go(t, p)

def Uop.bottom() -> Uop: Uop{O.OpsSINK{}, S.void(), 0, 0, 0, 0, 1, Nil{}, Nil{}}

def Uop.at(us: List<&2, Uop>, +i: U32) -> Uop:
  Maybe.default(&2, Uop, Uop.at.go(us, U32.to_nat(i)), Uop.bottom())

def Uop.of(+u: Uop, op: O.Op) -> Uop:
  Uop{op, Uop.dt(u), Uop.kind(u), Uop.a(u), Uop.b(u), Uop.slot(u), Uop.run(u), Uop.srcs(u), Uop.sslot(u)}

def Uop.dt1(+u: Uop, dt: S.Dt) -> Uop:
  Uop{Uop.op(u), dt, Uop.kind(u), Uop.a(u), Uop.b(u), Uop.slot(u), Uop.run(u), Uop.srcs(u), Uop.sslot(u)}

def Uop.ak(+u: Uop, +k: U32, +a: U32, +b: U32) -> Uop:
  Uop{Uop.op(u), Uop.dt(u), k, a, b, Uop.slot(u), Uop.run(u), Uop.srcs(u), Uop.sslot(u)}

def Uop.slot1(+u: Uop, +slot: U32, +b: U32) -> Uop:
  Uop{Uop.op(u), Uop.dt(u), Uop.kind(u), Uop.a(u), b, slot, Uop.run(u), Uop.srcs(u), Uop.sslot(u)}

def Uop.add(+u: Uop, +s: U32) -> Uop:
  Uop{Uop.op(u), Uop.dt(u), Uop.kind(u), Uop.a(u), Uop.b(u), Uop.slot(u), Uop.run(u),
      List.append(&2, U32, Uop.srcs(u), [s]), Uop.sslot(u)}

def Uop.run2(+u: Uop, +run: U32) -> Uop:
  Uop{Uop.op(u), Uop.dt(u), Uop.kind(u), Uop.a(u), Uop.b(u), Uop.slot(u), run, Uop.srcs(u), Uop.sslot(u)}

# A RANGE OWNS TWO SLOTS, and the second is why. ops_python.py:124 reads
def Uop.vec(+u: Uop) -> U32: Bool.pick(U32, U32.is_eq(Uop.a(u), 0), 1, Uop.a(u))

def Uop.run_of.op(+op: O.Op, +u: Uop) -> U32:
  Bool.pick(U32, O.op_in([O.OpsLOAD{}, O.OpsSTORE{}], op), Uop.vec(u),
    Bool.pick(U32, O.eq_op(op, O.OpsSTACK{}), Uop.nsrc(u),
      Bool.pick(U32, O.eq_op(op, O.OpsRANGE{}), 2, 1)))

def Uop.run_of(+u: Uop) -> U32: Uop.run_of.op(Uop.op(u), u)

def Uop.run1(+u: Uop) -> Uop: Uop.run2(u, Uop.run_of(u))

# -- `storage_fmt_for_dtype` (ops_python.py:96), 1 for bool and 4 for the other
type Buf is Data:
  Buf{base: U32, w: U32, e: U32, dt: S.Dt}

def Buf.base(+f: Buf) -> U32:
  match f:
    case Buf{base, w, e, dt}: base

def Buf.w(+f: Buf) -> U32:
  match f:
    case Buf{base, w, e, dt}: w

def Buf.e(+f: Buf) -> U32:
  match f:
    case Buf{base, w, e, dt}: e

def Buf.dt(+f: Buf) -> S.Dt:
  match f:
    case Buf{base, w, e, dt}: dt

def Buf.at(fs: List<&2, Buf>, +b: U32) -> Buf:
  Maybe.default(&2, Buf, List.get(&2, Buf, fs, U32.to_nat(b)), Buf{0, 4, 0, S.int32()})

def Buf.make(+dt: S.Dt, +n: U32) -> Buf:
  Buf{0, S.Dt.itemsize(dt), U32.div(n, S.Dt.itemsize(dt)), dt}


def Elem.zero() -> Elem: Sc{0, S.int32()}

def Elem.is_true(+e: Elem) -> Bool: Bool.and(Elem.is_scalar(e), U32.is_ne(Elem.bits(e), 0))

def Arena.new() -> Array<Elem>: Array.new(Elem, 10n, Elem.zero())

def Val.at(a: Array<Elem>, +i: U32) -> Array<Elem> & Elem: Array.get(Elem, a, i)

def Val.put(a: Array<Elem>, +i: U32, +e: Elem) -> Array<Elem>: Array.set(Elem, a, i, e)

def Val.bits(av: Array<Elem> & Elem) -> Array<Elem> & U32:
  match av:
    case (a, v): (a, Elem.bits(v))

def Val.istrue(av: Array<Elem> & Elem) -> Array<Elem> & Bool:
  match av:
    case (a, v): (a, Elem.is_true(v))

def Val.bufof(+fs: List<&2, Buf>, av: Array<Elem> & Elem) -> Array<Elem> & Buf:
  match av:
    case (a, v): (a, Buf.at(fs, Elem.buf(v)))

def Val.offof(av: Array<Elem> & Elem) -> Array<Elem> & U32:
  match av:
    case (a, v): (a, Elem.off(v))

def Mem.ci(+at: U32) -> U32: U32.shrn(at, 6n)
def Mem.co(+at: U32) -> U32: U32.and(at, 63)

def Mem.ch.at(+ms: List<&2, List<&2, U32>>, +ci: U32) -> List<&2, U32>:
  Maybe.default(&2, List<&2, U32>, List.get(&2, List<&2, U32>, ms, U32.to_nat(ci)), Nil{})

def Mem.ch.byte(ch: List<&2, U32>, +co: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, ch, U32.to_nat(co)), 0)

def Mem.ch.put(ch: List<&2, U32>, +co: U32, +b: U32) -> List<&2, U32>:
  List.set(&2, U32, ch, U32.to_nat(co), b)

def Mem.room(+at: U32) -> Nat: Nat.sub(64n, U32.to_nat(Mem.co(at)))

def Mem.rd(+n: Nat, +room: Nat, +ms: List<&2, List<&2, U32>>, +ci: U32, +co: U32, +ch: List<&2, U32>,
  +sh: Nat, acc: U32) -> U32:
  match n room:
    case 0n _: acc
    case 1n+k 0n:
      +nx = U32.add(ci, 1)
      +nch = Mem.ch.at(ms, nx)
      Mem.rd(k, 63n, ms, nx, 1, nch, Nat.add(sh, 8n),
        U32.or(acc, U32.shln(Mem.ch.byte(nch, 0), sh)))
    case 1n+k 1n+r:
      Mem.rd(k, r, ms, ci, U32.add(co, 1), ch, Nat.add(sh, 8n),
        U32.or(acc, U32.shln(Mem.ch.byte(ch, co), sh)))

def Mem.ld(+ms: List<&2, List<&2, U32>>, +at: U32, +w: U32) -> U32:
  +ci = Mem.ci(at)
  Mem.rd(U32.to_nat(w), Mem.room(at), ms, ci, Mem.co(at), Mem.ch.at(ms, ci), 0n, 0)

def Mem.ld4(ms: List<&2, List<&2, U32>>, +at: U32) -> U32: Mem.ld(ms, at, 4)

def Mem.wr(+n: Nat, +room: Nat, +ms: List<&2, List<&2, U32>>, +ci: U32, +co: U32, ch: List<&2, U32>,
  +sh: Nat, +v: U32) -> List<&2, List<&2, U32>>:
  match n room:
    case 0n _: List.set(&2, List<&2, U32>, ms, U32.to_nat(ci), ch)
    case 1n+k 0n:
      +ms2 = List.set(&2, List<&2, U32>, ms, U32.to_nat(ci), ch)
      +nx = U32.add(ci, 1)
      +nch = Mem.ch.put(Mem.ch.at(ms2, nx), 0, U32.and(U32.shrn(v, sh), 255))
      Mem.wr(k, 63n, ms2, nx, 1, nch, Nat.add(sh, 8n), v)
    case 1n+k 1n+r:
      Mem.wr(k, r, ms, ci, U32.add(co, 1), Mem.ch.put(ch, co, U32.and(U32.shrn(v, sh), 255)),
        Nat.add(sh, 8n), v)

def Mem.byte(+ms: List<&2, List<&2, U32>>, +at: U32) -> U32: Mem.ld(ms, at, 1)

def Mem.st(+ms: List<&2, List<&2, U32>>, +at: U32, +w: U32, +v: U32) -> List<&2, List<&2, U32>>:
  +ci = Mem.ci(at)
  Mem.wr(U32.to_nat(w), Mem.room(at), ms, ci, Mem.co(at), Mem.ch.at(ms, ci), 0n, v)

def Mem.put(ms: List<&2, List<&2, U32>>, +at: U32, +v: U32) -> List<&2, List<&2, U32>>: Mem.st(ms, at, 1, v)

# THE STORE IS LITTLE-ENDIAN. `memoryview(bytearray).cast('I')` is NATIVE order
type Arg is Data:
  Arg{kind: U32, x: U32, y: U32}

def Arg.kind(+g: Arg) -> U32:
  match g:
    case Arg{kind, x, y}: kind

def Arg.x(+g: Arg) -> U32:
  match g:
    case Arg{kind, x, y}: x

def Arg.y(+g: Arg) -> U32:
  match g:
    case Arg{kind, x, y}: y


type Build is Data:
  Build{us: List<&2, Uop>, sp: List<&2, Buf>, ss: List<&2, Buf>, bp: List<&2, U32>,
        nu: U32, nb: U32, nbp: U32, sbn: U32, pn: U32, slot: U32, ok: Bool}

def Build.blank() -> Build: Build{Nil{}, Nil{}, Nil{}, Nil{}, 0, 0, 0, 0, 0, 0, True{}}

type Load is Data:
  Load{us: List<&2, Uop>, fs: List<&2, Buf>, ms: List<&2, List<&2, U32>>,
       n: U32, nb: U32}

def Load.us(+l: Load) -> List<&2, Uop>:
  match l:
    case Load{us, fs, ms, n, nb}: us

def Load.fs(+l: Load) -> List<&2, Buf>:
  match l:
    case Load{us, fs, ms, n, nb}: fs

def Load.ms(+l: Load) -> List<&2, List<&2, U32>>:
  match l:
    case Load{us, fs, ms, n, nb}: ms

def Load.n(+l: Load) -> U32:
  match l:
    case Load{us, fs, ms, n, nb}: n

def Load.nb(+l: Load) -> U32:
  match l:
    case Load{us, fs, ms, n, nb}: nb

def Prog.bases.next(+f: Buf, +at: U32) -> U32: U32.add(at, U32.mul(Buf.w(f), Buf.e(f)))

def Prog.bases.put(+fs: List<&2, Buf>, +at: U32) -> List<&2, Buf>:
  match fs:
    case Nil{}: Nil{}
    case f <> t: Buf{at, Buf.w(f), Buf.e(f), Buf.dt(f)} <> Prog.bases.put(t, Prog.bases.next(f, at))

def Build.us(+b: Build) -> List<&2, Uop>:
  match b:
    case Build{us, sp, ss, bp, nu, nb, nbp, sbn, pn, slot, ok}: us

def Build.ok(+b: Build) -> Bool:
  match b:
    case Build{us, sp, ss, bp, nu, nb, nbp, sbn, pn, slot, ok}: ok

def Build.slot(+b: Build) -> U32:
  match b:
    case Build{us, sp, ss, bp, nu, nb, nbp, sbn, pn, slot, ok}: slot

def Build.nu(+b: Build) -> U32:
  match b:
    case Build{us, sp, ss, bp, nu, nb, nbp, sbn, pn, slot, ok}: nu

def Build.nb(+b: Build) -> U32:
  match b:
    case Build{us, sp, ss, bp, nu, nb, nbp, sbn, pn, slot, ok}: nb

def Build.bp(+b: Build) -> List<&2, U32>:
  match b:
    case Build{us, sp, ss, bp, nu, nb, nbp, sbn, pn, slot, ok}: bp

def Build.sp(+b: Build) -> List<&2, Buf>:
  match b:
    case Build{us, sp, ss, bp, nu, nb, nbp, sbn, pn, slot, ok}: sp

def Build.ss(+b: Build) -> List<&2, Buf>:
  match b:
    case Build{us, sp, ss, bp, nu, nb, nbp, sbn, pn, slot, ok}: ss

def Build.nbp(+b: Build) -> U32:
  match b:
    case Build{us, sp, ss, bp, nu, nb, nbp, sbn, pn, slot, ok}: nbp

def Build.pn(+b: Build) -> U32:
  match b:
    case Build{us, sp, ss, bp, nu, nb, nbp, sbn, pn, slot, ok}: pn

def Build.sbn(+b: Build) -> U32:
  match b:
    case Build{us, sp, ss, bp, nu, nb, nbp, sbn, pn, slot, ok}: sbn

# ONE list, walked once: the packet buffers FIRST (by A1 they are buffer ids
def Prog.bases(+b: Build) -> List<&2, Buf>:
  Prog.bases.put(List.append(&2, Buf, Build.sp(b), Build.ss(b)), 0)

def Prog.pad(+n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: Prog.pad(p, 0 <> acc)

def Prog.zeros(+fs: List<&2, Buf>, acc: List<&2, U32>) -> List<&2, U32>:
  match fs:
    case Nil{}: acc
    case f <> t: Prog.zeros(t, Prog.pad(U32.to_nat(U32.mul(Buf.w(f), Buf.e(f))), acc))

# buffer (ops_python.py:101,104 allocate `bytearray(n)`, and two scratch buffers must not share
def Prog.chunks.fin(cur: List<&2, U32>, acc: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match cur:
    case Nil{}: List.reverse(&2, List<&2, U32>, acc)
    case _: List.reverse(&2, List<&2, U32>, List.reverse(&2, U32, cur) <> acc)

def Prog.chunks(+flat: List<&2, U32>, +n: Nat, cur: List<&2, U32>,
  acc: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match flat n:
    case Nil{} _: Prog.chunks.fin(cur, acc)
    case (h <> t) 0n: Prog.chunks(t, 63n, h <> Nil{}, List.reverse(&2, U32, cur) <> acc)
    case (h <> t) 1n+p: Prog.chunks(t, p, h <> cur, acc)

def Prog.bytes(+b: Build, fs: List<&2, Buf>) -> List<&2, List<&2, U32>>:
  Prog.chunks(List.reverse(&2, U32,
    Prog.zeros(List.drop(&2, Buf, fs, U32.to_nat(Build.nb(b))), Build.bp(b))), 64n, Nil{}, Nil{})

def Prog.flat.chunk(+c: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match c:
    case Nil{}: acc
    case h <> t: Prog.flat.chunk(t, h <> acc)

def Prog.flat(+ms: List<&2, List<&2, U32>>, acc: List<&2, U32>) -> List<&2, U32>:
  match ms:
    case Nil{}: List.reverse(&2, U32, acc)
    case c <> t: Prog.flat(t, Prog.flat.chunk(c, acc))

def Prog.load.put(+b: Build, us: List<&2, Uop>, +fs: List<&2, Buf>) -> Load:
  Load{us, fs, Prog.bytes(b, fs), Build.nu(b), Build.nb(b)}

def Prog.load.go(+ok: Bool, +b: Build, us: List<&2, Uop>, fs: List<&2, Buf>) -> Maybe<&2, Load>:
  match ok:
    case True{}: Some{Prog.load.put(b, us, fs)}
    case False{}: None{}

def Prog.load.at(+b: Build, us: List<&2, Uop>, fs: List<&2, Buf>, +ok: Bool) -> Maybe<&2, Load>:
  Prog.load.go(ok, b, us, fs)

def Prog.load(+b: Build) -> Maybe<&2, Load>:
  Prog.load.at(b, Uop.slots(List.reverse(&2, Uop, Build.us(b))), Prog.bases(b), Build.ok(b))

def Prog.hdr.put(+b: Build, +named: Bool, +some: Bool, +nu: U32, +nb: U32) -> Build:
  Build{Build.us(b), Build.sp(b), Build.ss(b), Build.bp(b), nu, nb, Build.nbp(b), Build.sbn(b), Build.pn(b), Build.slot(b),
        Bool.and(Build.ok(b), Bool.and(named, some))}


def Prog.hdr.of(+ws: List<&2, String>, +b: Build) -> Build:
  Prog.hdr.put(b, String.eq(w(ws, 0n), "bendexec1"), U32.is_gt(num_of(num(w(ws, 1n))), 0),
    num_of(num(w(ws, 1n))), num_of(num(w(ws, 2n))))

# `bendexec1 <nuops> <nbuffers>`, read as strictly as the rest
def Prog.hdr(l: String, +b: Build) -> Build: Prog.hdr.of(words(l), b)

def Uop.refused(+u: Uop) -> Bool: U32.is_ge(Uop.kind(u), 14)

def Prog.one.put(+b: Build, +slot: U32, +u: Uop, +ok: Bool) -> Build:
  Build{u <> Build.us(b), Build.sp(b), Build.ss(b), Build.bp(b), Build.nu(b), Build.nb(b), Build.nbp(b), Build.sbn(b), U32.add(Build.pn(b), 1),
        U32.add(slot, Uop.run(u)), Bool.and(Build.ok(b), ok)}

def Prog.alloc.ss(+b: Build, +f: Buf) -> Build:
  Build{Build.us(b), Build.sp(b), List.append(&2, Buf, Build.ss(b), [f]), Build.bp(b), Build.nu(b), Build.nb(b), Build.nbp(b),
        U32.add(Build.sbn(b), 1), Build.pn(b), Build.slot(b), Build.ok(b)}

# the storage WORD width of a PARAM, which is its dtype's itemsize. `Buf.make`
def Prog.w(+u: Uop) -> U32: S.Dt.itemsize(Uop.dt(u))

def Prog.alloc.sp(+b: Build, +f: Buf) -> Build:
  Build{Build.us(b), List.append(&2, Buf, Build.sp(b), [f]), Build.ss(b), Build.bp(b), Build.nu(b), Build.nb(b), U32.add(Build.nbp(b), 1),
        Build.sbn(b), Build.pn(b), Build.slot(b), Build.ok(b)}

def Prog.alloc.at(+u: Uop, +b: Build, +scratch: Bool) -> Build:
  Bool.pick(Build, scratch, Prog.alloc.ss(b, Buf.make(Uop.dt(u), Uop.a(u))),
    Prog.alloc.sp(b, Buf.make(Uop.dt(u), Uop.a(u))))

def Prog.scratch(+u: Uop) -> Bool: Bool.or(U32.is_eq(Uop.kind(u), 4), U32.is_eq(Uop.kind(u), 5))

# THE KINDS THAT BIND A BUFFER, and nothing else. ops_python.py:99-105 binds a
def Prog.binds(+u: Uop) -> Bool:
  Bool.or(Bool.or(U32.is_eq(Uop.kind(u), 2), U32.is_eq(Uop.kind(u), 3)),
    Bool.or(U32.is_eq(Uop.kind(u), 4), U32.is_eq(Uop.kind(u), 5)))

def Prog.alloc.at2(+u: Uop, +b: Build, +binds: Bool) -> Build:
  match binds:
    case True{}: Prog.alloc.at(u, b, Prog.scratch(u))
    case False{}: b

def Prog.alloc(+u: Uop, +b: Build) -> Build: Prog.alloc.at2(u, b, Prog.binds(u))

def Prog.pkt(+u: Uop) -> Bool: Bool.or(U32.is_eq(Uop.kind(u), 2), U32.is_eq(Uop.kind(u), 3))

def Prog.one.bid(+u: Uop, +b: Build) -> U32:
  Bool.pick(U32, Prog.pkt(u), Build.nbp(b), U32.add(Build.nb(b), Build.sbn(b)))

def Prog.one.two(+u: Uop, +b: Build) -> Build:
  Prog.one.put(Prog.alloc(u, b), Build.slot(b),
    Uop.slot1(u, Build.slot(b), Prog.one.bid(u, b)), Bool.not(Uop.refused(u)))

def Prog.one.no(+b: Build) -> Build:
  Build{Build.us(b), Build.sp(b), Build.ss(b), Build.bp(b), Build.nu(b), Build.nb(b), Build.nbp(b), Build.sbn(b), U32.add(Build.pn(b), 1), Build.slot(b), False{}}

def Prog.one.of(m: Maybe<&2, Uop>, +b: Build) -> Build:
  match m:
    case Some{+u}: Prog.one.two(u, b)
    case None{}: Prog.one.no(b)

def Prog.hex.go(+cs: List<&2, Char>, +hi: U32, +high: Bool, acc: List<&2, U32>) -> List<&2, U32>:
  match cs high:
    case Nil{} _: acc
    case h <> t True{}: Prog.hex.go(t, hexdig_val(Char.to_u32(h)), False{}, acc)
    case h <> t False{}: Prog.hex.go(t, 0, True{}, U32.add(U32.mul(hi, 16), hexdig_val(Char.to_u32(h))) <> acc)

def Prog.hex.app(bs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match bs:
    case Nil{}: acc
    case h <> t: h <> Prog.hex.app(t, acc)

# `(Bool & List<U32>)` is a PAIR and may be consumed once, so it is destructured
def Prog.hex.put(+b: Build, r: (Bool & List<&2, U32>)) -> Build:
  (ok, bs) = r
  Build{Build.us(b), Build.sp(b), Build.ss(b), Prog.hex.app(bs, Build.bp(b)), Build.nu(b), Build.nb(b), Build.nbp(b), Build.sbn(b),
        Build.pn(b), Build.slot(b), Bool.and(Build.ok(b), ok)}

def Prog.hex.of(+ws: List<&2, String>, +b: Build) -> Build:
  +cs = String.to_list(w(ws, 1n))
  +n = U32.from_nat(List.length(&2, Char, cs))
  Prog.hex.put(b, (U32.is_eq(n, U32.mul(2, Maybe.default(&2, U32, num(w(ws, 0n)), 0))),
    Prog.hex.go(cs, 0, True{}, Nil{})))

def Prog.hex(l: String, +b: Build) -> Build: Prog.hex.of(words(l), b)


def Arg.put(+k: U32, m: Maybe<&2, U32>) -> Maybe<&2, Arg>:
  match m:
    case Some{v}: Some{Arg{k, v, 0}}
    case None{}: None{}

def Arg.dec4(m: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match m:
    case Some{v}: Some{U32.sub(0, v)}
    case None{}: None{}

def Arg.dec3(+ps: List<&2, String>, +neg: Bool) -> Maybe<&2, U32>:
  Bool.pick(Maybe<&2, U32>, neg, Arg.dec4(num(w(ps, 1n))), num(w(ps, 0n)))

def Arg.dec2(+ps: List<&2, String>) -> Maybe<&2, U32>:
  Arg.dec3(ps, U32.is_eq(2, U32.from_nat(List.length(&2, String, ps))))

def Arg.dec(s: String) -> Maybe<&2, U32>: Arg.dec2(String.split(s, Char.from_u32(45)))

def Arg.hex(h1: String) -> Maybe<&2, U32>:
  +b = Prog.hex(String.concat(["4 ", h1]), Build.blank())
  Bool.pick(Maybe<&2, U32>, Build.ok(b),
    Some{Mem.ld4(Prog.chunks(List.reverse(&2, U32, Build.bp(b)), 64n, Nil{}, Nil{}), 0)}, None{})

def Arg.letter.of(+c: U32, +v: U32) -> Maybe<&2, Arg>:
  Bool.pick(Maybe<&2, Arg>, U32.is_lt(c, 3), Some{Arg{U32.add(2, c), v, 0}},
    Bool.pick(Maybe<&2, Arg>, U32.is_eq(c, 3), Some{Arg{6, v, 0}}, None{}))

def Arg.letter(l: String) -> U32:
  match l:
    case "g": 0
    case "l": 1
    case "r": 2
    case "a": 3
    case _: 4

def Arg.param2(l: String, m: Maybe<&2, U32>) -> Maybe<&2, Arg>:
  match m:
    case Some{v}: Arg.letter.of(Arg.letter(l), v)
    case None{}: None{}

def Arg.param(n: String, l: String) -> Maybe<&2, Arg>: Arg.param2(l, num(n))

def Arg.sp(nm: String) -> String:
  match nm:
    case "gidx0": "0"
    case "gidx1": "1"
    case "gidx2": "2"
    case "lidx0": "3"
    case "lidx1": "4"
    case "lidx2": "5"
    case _: "9"

def Arg.k(h1: String, h2: String, h3: String) -> Maybe<&2, Arg>:
  match h1:
    case "param": Arg.param(h2, h3)
    case "buffer": Arg.put(5, num(h2))
    case "vec": Arg.put(9, num(h2))
    case "idx": Arg.put(8, num(h2))
    case "sp": Arg.put(7, num(Arg.sp(h2)))
    case _: None{}

def Arg.of3(h0: String, h1: String, h2: String, h3: String) -> Maybe<&2, Arg>:
  match h0:
    case "c": Arg.put(1, Arg.dec(h1))
    case "f": Arg.put(1, Arg.hex(h1))
    case "k": Arg.k(h1, h2, h3)
    case _: Some{Arg{0, 0, 0}}

def Arg.of2(+ps: List<&2, String>) -> Maybe<&2, Arg>:
  Arg.of3(w(ps, 0n), w(ps, 1n), w(ps, 2n), w(ps, 3n))

def Arg.of(a: String) -> Maybe<&2, Arg>: Arg.of2(String.split(a, Char.from_u32(58)))

def Uop.of.op2(+u: Uop, m: Maybe<&1, O.Op>) -> Uop:
  match m:
    case Some{op}: Uop.of(u, op)
    case None{}: Uop.ak(u, 15, 0, 0)

def Uop.of.op(+u: Uop, h: String) -> Uop: Uop.of.op2(u, op_of(h))

def dt_executable(+d: S.Dt) -> Bool:
  match d:
    case S.Dt{pri, bits, cls, nm}:
      Bool.or(Bool.or(String.eq(nm, "void"), Bool.or(String.eq(nm, "weakint"),
        String.eq(nm, "weakfloat"))),
        Bool.or(Bool.or(S.Cls.is_bool(cls), U32.is_eq(bits, 32)),
          Bool.and(S.Cls.is_unsigned(cls), U32.is_eq(bits, 8))))

def Uop.of.dt2(+u: Uop, m: Maybe<&1, S.Dt>) -> Uop:
  match m:
    case Some{+dt}: Bool.pick(Uop, dt_executable(dt), Uop.dt1(u, dt), Uop.ak(u, 14, 0, 0))
    case None{}: Uop.ak(u, 14, 0, 0)

def Uop.of.dt(+u: Uop, h: String) -> Uop: Uop.of.dt2(u, D.to_dtype(h))

def opname(op: O.Op) -> String:
  match op:
    case O.OpsBACKEDGE{}: "BACKEDGE"
    case O.OpsEND{}: "END"
    case O.OpsRANGE{}: "RANGE"
    case O.OpsINDEX{}: "INDEX"
    case O.OpsSHRINK{}: "SHRINK"
    case O.OpsLOAD{}: "LOAD"
    case O.OpsSTORE{}: "STORE"
    case O.OpsSTACK{}: "STACK"
    case O.OpsPARAM{}: "PARAM"
    case O.OpsCAST{}: "CAST"
    case O.OpsCONST{}: "CONST"
    case O.OpsSHL{}: "SHL"
    case O.OpsADD{}: "ADD"
    case O.OpsSINK{}: "SINK"
    case _: "?"

def opname.of(+u: Uop) -> String: opname(Uop.op(u))

def show.k(+k: Nat) -> String: U32.show(U32.from_nat(k))

def bs(b: Bool) -> String:
  match b:
    case True{}: "T"
    case False{}: "F"

def elemname(+e: Elem) -> String:
  match e:
    case Bf{b}: String.concat(["Bf(", U32.show(b), ")"])
    case Sc{b, d}: String.concat(["Sc(", U32.show(b), ")"])
    case Rf{b, o, n}: String.concat(["Rf(buf=", U32.show(b), ",o=", U32.show(o), ",n=", bs(n), ")"])

def Uop.is_idx(+u: Uop) -> Bool: O.op_in([O.OpsINDEX{}, O.OpsSHRINK{}], Uop.op(u))

# with scale 1 (ops_python.py:121) and `k:idx:0` is the ALU arm (:114), and both
def Uop.of.arg3(+u: Uop, +g: Arg) -> Uop:
  Bool.pick(Uop, Bool.and(Uop.is_idx(u), U32.is_eq(Arg.kind(g), 0)),
    Uop.ak(u, 8, 1, 0), Uop.ak(u, Arg.kind(g), Arg.x(g), Arg.y(g)))

# `+g` because the arm reads all THREE fields: a plain pattern binding is affine.
def Uop.of.arg2(+u: Uop, m: Maybe<&2, Arg>) -> Uop:
  match m:
    case Some{+g}: Uop.of.arg3(u, g)
    case None{}: Uop.ak(u, 14, 0, 0)

def Uop.of.arg(+u: Uop, h: String) -> Uop: Uop.of.arg2(u, Arg.of(h))

# arm (:2025) may read `Uop.src1(u)` where ops_python.py:70 reads `i =
def Uop.of.sr(h: String) -> U32: U32.sub(num_of(num(h)), 1)

def Uop.of.go(ws: List<&2, String>, +k: Nat, +slot: U32, +u: Uop) -> Maybe<&2, Uop>:
  match ws k:
    case Nil{} 0n: None{}
    case Nil{} 1n: None{}
    case Nil{} 2n: None{}
    case Nil{} 3n: None{}
    case Nil{} _ : Some{Uop.run1(u)}
    case _ <> t 0n: Uop.of.go(t, 1n, slot, u)
    case h <> t 1n: Uop.of.go(t, 2n, slot, Uop.of.op(u, h))
    case h <> t 2n: Uop.of.go(t, 3n, slot, Uop.of.dt(u, h))
    case h <> t 3n: Uop.of.go(t, 4n, slot, Uop.of.arg(u, h))
    case h <> t 4n: Uop.of.go(t, 5n, slot, Uop.add(u, Uop.of.sr(h)))
    case h <> t 5n: Uop.of.go(t, 6n, slot, Uop.add(u, Uop.of.sr(h)))
    case h <> t 6n: Uop.of.go(t, 7n, slot, Uop.add(u, Uop.of.sr(h)))
    case h <> t 7n: Some{Uop.run1(Uop.add(u, Uop.of.sr(h)))}
    case _ <> t _ : None{}

def Uop.line(l: String, +slot: U32) -> Maybe<&2, Uop>:
  Uop.of.go(words(l), 0n, slot, Uop.bottom())

def Prog.one(l: String, +b: Build) -> Build: Prog.one.of(Uop.line(l, Build.slot(b)), b)

def Prog.parse.k(+h: String, +k: U32) -> U32:
  Bool.pick(U32, String.is_empty(h), k, U32.add(k, 1))

def Prog.parse.at(+h: String, +k: U32, +b: Build) -> Build:
  Bool.pick(Build, String.is_empty(h), b,
    Bool.pick(Build, U32.is_eq(k, 0), Prog.hdr(h, b),
      Bool.pick(Build, U32.is_le(k, Build.nu(b)), Prog.one(h, b), Prog.hex(h, b))))

def Prog.parse.go(ls: List<&2, String>, +k: U32, +b: Build) -> Build:
  match ls:
    case Nil{}: b
    case +h <> t: Prog.parse.go(t, Prog.parse.k(h, k), Prog.parse.at(h, k, b))

def Prog.parse(s: String) -> Maybe<&2, Load>:
  Prog.load(Prog.parse.go(String.lines(s), 0, Build.blank()))


type St is Data:
  St{us: List<&2, Uop>, fs: List<&2, Buf>, vals: List<&2, U32>,
     n: U32, cx: U32, cy: U32, cz: U32}

type Gd is Data:
  Gd{pv: U32, gx: U32, gy: U32, gz: U32}

def St.us(+t: St) -> List<&2, Uop>:
  match t:
    case St{us, fs, vals, n, cx, cy, cz}: us

def St.fs(+t: St) -> List<&2, Buf>:
  match t:
    case St{us, fs, vals, n, cx, cy, cz}: fs

def St.vals(+t: St) -> List<&2, U32>:
  match t:
    case St{us, fs, vals, n, cx, cy, cz}: vals

def St.n(+t: St) -> U32:
  match t:
    case St{us, fs, vals, n, cx, cy, cz}: n

def St.cx(+t: St) -> U32:
  match t:
    case St{us, fs, vals, n, cx, cy, cz}: cx

def St.cy(+t: St) -> U32:
  match t:
    case St{us, fs, vals, n, cx, cy, cz}: cy

def St.cz(+t: St) -> U32:
  match t:
    case St{us, fs, vals, n, cx, cy, cz}: cz

def Gd.pv(+g: Gd) -> U32:
  match g:
    case Gd{pv, gx, gy, gz}: pv

def Gd.gx(+g: Gd) -> U32:
  match g:
    case Gd{pv, gx, gy, gz}: gx

def Gd.gy(+g: Gd) -> U32:
  match g:
    case Gd{pv, gx, gy, gz}: gy

def Gd.gz(+g: Gd) -> U32:
  match g:
    case Gd{pv, gx, gy, gz}: gz

type Prog is Data:
  Prog{st: St, gd: Gd, ms: List<&2, List<&2, U32>>, mk: List<&2, Bool>,
       pc: U32, bad: Bool, dead: Bool, un: List<&2, Uop>}

type Args is Data:
  Args{path: String, gx: U32, gy: U32, gz: U32, vals: List<&2, U32>, ok: Bool}

def Args.path(+a: Args) -> String:
  match a:
    case Args{path, gx, gy, gz, vals, ok}: path

def Args.gx(+a: Args) -> U32:
  match a:
    case Args{path, gx, gy, gz, vals, ok}: gx

def Args.gy(+a: Args) -> U32:
  match a:
    case Args{path, gx, gy, gz, vals, ok}: gy

def Args.gz(+a: Args) -> U32:
  match a:
    case Args{path, gx, gy, gz, vals, ok}: gz

def Args.vals(+a: Args) -> List<&2, U32>:
  match a:
    case Args{path, gx, gy, gz, vals, ok}: vals

def Args.ok(+a: Args) -> Bool:
  match a:
    case Args{path, gx, gy, gz, vals, ok}: ok

def Args.blank() -> Args: Args{"", 1, 1, 1, Nil{}, True{}}

def Args.at(+h: String, +k: U32, +a: Args) -> Args:
  Bool.pick(Args, U32.is_eq(k, 1), Args{h, Args.gx(a), Args.gy(a), Args.gz(a), Args.vals(a), Args.ok(a)},
    Bool.pick(Args, U32.is_eq(k, 0), a,
      Bool.pick(Args, U32.is_eq(k, 2), Args{Args.path(a), num_of(num(h)), Args.gy(a), Args.gz(a), Args.vals(a), Args.ok(a)},
        Bool.pick(Args, U32.is_eq(k, 3), Args{Args.path(a), Args.gx(a), num_of(num(h)), Args.gz(a), Args.vals(a), Args.ok(a)},
          Bool.pick(Args, U32.is_eq(k, 4), Args{Args.path(a), Args.gx(a), Args.gy(a), num_of(num(h)), Args.vals(a), Args.ok(a)},
            Args{Args.path(a), Args.gx(a), Args.gy(a), Args.gz(a), List.append(&2, U32, Args.vals(a), [num_of(num(h))]), Args.ok(a)})))))

def Args.go(as: List<String>, +k: U32, +a: Args) -> Maybe<&2, Args>:
  match as:
    case Nil{}: Some{a}
    case h <> t: Args.go(t, U32.add(k, 1), Args.at(h, k, a))

def Args.of(as: List<String>) -> Maybe<&2, Args>:
  Args.go(as, 0, Args.blank())

def Prog.st(+p: Prog) -> St:
  match p:
    case Prog{st, gd, ms, mk, pc, bad, dead, un}: st

def Prog.gd(+p: Prog) -> Gd:
  match p:
    case Prog{st, gd, ms, mk, pc, bad, dead, un}: gd

def Prog.us(+p: Prog) -> List<&2, Uop>: St.us(Prog.st(p))
def Prog.ms(+p: Prog) -> List<&2, List<&2, U32>>:
  match p:
    case Prog{st, gd, ms, mk, pc, bad, dead, un}: ms
def Prog.fs(+p: Prog) -> List<&2, Buf>: St.fs(Prog.st(p))
def Prog.mk(+p: Prog) -> List<&2, Bool>:
  match p:
    case Prog{st, gd, ms, mk, pc, bad, dead, un}: mk
def Prog.vals(+p: Prog) -> List<&2, U32>: St.vals(Prog.st(p))
def Prog.pc(+p: Prog) -> U32:
  match p:
    case Prog{st, gd, ms, mk, pc, bad, dead, un}: pc
def Prog.n(+p: Prog) -> U32: St.n(Prog.st(p))
def Prog.pv(+p: Prog) -> U32: Gd.pv(Prog.gd(p))
def Prog.gx(+p: Prog) -> U32: Gd.gx(Prog.gd(p))
def Prog.gy(+p: Prog) -> U32: Gd.gy(Prog.gd(p))
def Prog.gz(+p: Prog) -> U32: Gd.gz(Prog.gd(p))
def Prog.cx(+p: Prog) -> U32: St.cx(Prog.st(p))
def Prog.cy(+p: Prog) -> U32: St.cy(Prog.st(p))
def Prog.cz(+p: Prog) -> U32: St.cz(Prog.st(p))
def Prog.bad(+p: Prog) -> Bool:
  match p:
    case Prog{st, gd, ms, mk, pc, bad, dead, un}: bad
def Prog.dead(+p: Prog) -> Bool:
  match p:
    case Prog{st, gd, ms, mk, pc, bad, dead, un}: dead
def Prog.un(+p: Prog) -> List<&2, Uop>:
  match p:
    case Prog{st, gd, ms, mk, pc, bad, dead, un}: un
def Prog.sent() -> U32: 4294967295

def Prog.of(+args: Args, +ld: Load) -> Prog & Array<Elem>:
  (Prog{St{Load.us(ld), Load.fs(ld), Args.vals(args), Load.n(ld),
          Args.gx(args), Args.gy(args), Args.gz(args)}, Gd{3, 0, 0, 0}, Load.ms(ld), Nil{}, 0,
     False{}, False{}, Load.us(ld)}, Arena.new())

def Prog.at(+p: Prog, +pc: U32) -> Prog:
  match p:
    case Prog{st, gd, ms, mk, _pc, bad, dead, _un}:
      +lus = St.us(st)
      Prog{st, gd, ms, mk, pc, bad, dead, List.drop(&2, Uop, lus, U32.to_nat(pc))}

def Prog.slot.f(+u: Uop, +k: Nat) -> U32: Uop.nth(Uop.sslot(u), k)

def Prog.vat(a: Array<Elem>, +i: U32) -> Array<Elem> & Elem: Val.at(a, i)

def Prog.vput(+p: Prog, a: Array<Elem>, +slot: U32, +e: Elem) -> Prog & Array<Elem>:
  match p:
    case Prog{st, gd, ms, mk, pc, bad, dead, un}:
      match un:
        case Nil{}: (Prog{st, gd, ms, mk, U32.add(pc, 1), bad, dead, Nil{}}, Val.put(a, slot, e))
        case _ <> t: (Prog{st, gd, ms, mk, U32.add(pc, 1), bad, dead, t}, Val.put(a, slot, e))

def Prog.step.ms(+p: Prog, +ms: List<&2, List<&2, U32>>, +oob: Bool) -> Prog:
  match p:
    case Prog{st, gd, _ms, mk, pc, bad, dead, un}:
      match un:
        case Nil{}: Prog{st, gd, ms, mk, U32.add(pc, 1), Bool.or(bad, oob), dead, Nil{}}
        case _ <> t: Prog{st, gd, ms, mk, U32.add(pc, 1), Bool.or(bad, oob), dead, t}

def Prog.step.vs(+p: Prog, +oob: Bool) -> Prog:
  match p:
    case Prog{st, gd, ms, mk, pc, bad, dead, un}:
      match un:
        case Nil{}: Prog{st, gd, ms, mk, U32.add(pc, 1), Bool.or(bad, oob), dead, Nil{}}
        case _ <> t: Prog{st, gd, ms, mk, U32.add(pc, 1), Bool.or(bad, oob), dead, t}

def Prog.next(p: Prog) -> Prog:
  match p:
    case Prog{st, gd, ms, mk, pc, bad, dead, un}:
      match un:
        case Nil{}: Prog{st, gd, ms, mk, U32.add(pc, 1), bad, dead, Nil{}}
        case _ <> t: Prog{st, gd, ms, mk, U32.add(pc, 1), bad, dead, t}

def Prog.ms1(p: Prog, ms: List<&2, List<&2, U32>>) -> Prog:
  match p:
    case Prog{st, gd, _ms, mk, pc, bad, dead, un}:
      Prog{st, gd, ms, mk, pc, bad, dead, un}

def Prog.mk1(p: Prog, mk: List<&2, Bool>) -> Prog:
  match p:
    case Prog{st, gd, ms, _mk, pc, bad, dead, un}:
      Prog{st, gd, ms, mk, pc, bad, dead, un}

def Prog.pv1.gd(+st: St, +gd: Gd, +ms: List<&2, List<&2, U32>>, +p: Prog) -> Prog:
  Prog{st, Gd{U32.add(Gd.pv(gd), 1), Gd.gx(gd), Gd.gy(gd), Gd.gz(gd)}, ms,
    Prog.mk(p), Prog.pc(p), Prog.bad(p), Prog.dead(p), Prog.un(p)}

def Prog.pv1(+p: Prog) -> Prog:
  Prog.pv1.gd(Prog.st(p), Prog.gd(p), Prog.ms(p), p)

def Prog.src(a: Array<Elem>, +u: Uop, +k: Nat) -> Array<Elem> & Elem:
  Val.at(a, Uop.nth(Uop.sslot(u), k))

def Prog.slot(+p: Prog, +u: Uop, +k: Nat) -> U32: Uop.nth(Uop.sslot(u), k)

def Prog.src.f(a: Array<Elem>, +u: Uop, +k: Nat) -> Array<Elem> & Elem:
  Val.at(a, Uop.nth(Uop.sslot(u), k))

# `src_dtypes[k]`, which ops_python reads for a LOAD and a STORE
def Prog.dt(+p: Prog, +u: Uop, +k: Nat) -> S.Dt:
  Uop.dt(Uop.at(Prog.us(p), Uop.nth(Uop.srcs(u), k)))

def Prog.backedge.at(+p: Prog, +u: Uop, +c: Bool) -> Prog:
  match c:
    case True{}: Prog.at(p, Uop.src1(u))
    case False{}: Prog.next(p)


def Prog.backedge.r(+p: Prog, +u: Uop, av: Array<Elem> & Bool) -> Prog & Array<Elem>:
  match av:
    case (a1, c): (Prog.backedge.at(p, u, c), a1)

def Prog.backedge(+p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  Prog.backedge.r(p, u, Val.istrue(Val.at(a, Uop.nth(Uop.sslot(u), 2n))))

def Prog.loop.hit(+at: U32, +hit: U32, +yes: Bool) -> U32:
  match yes:
    case True{}: at
    case False{}: hit


def Prog.loop.end(+u: Uop) -> Bool: O.op_in([O.OpsEND{}, O.OpsBACKEDGE{}], Uop.op(u))

def Prog.loop.at(+u: Uop, +r: U32, +hit: U32, +i: U32) -> U32:
  Prog.loop.hit(i, hit, Bool.and(Prog.loop.end(u), U32.is_eq(Uop.src1(u), r)))

def Prog.loop.go(us: List<&2, Uop>, +r: U32, +hit: U32, +i: U32) -> U32:
  match us:
    case Nil{}: hit
    case u <> t: Prog.loop.go(t, r, Prog.loop.at(u, r, hit, i), U32.add(i, 1))

def Prog.loop(+p: Prog, +r: U32) -> U32: Prog.loop.go(Prog.us(p), r, 0, 0)

def Prog.put(+p: Prog, a: Array<Elem>, +u: Uop, +e: Elem) -> Prog & Array<Elem>:
  Prog.vput(p, a, Uop.slot(u), e)


def Prog.cur(a: Array<Elem>, +u: Uop) -> Array<Elem> & U32: Val.bits(Val.at(a, Uop.slot(u)))

# THE VISITED FLAG of a RANGE, in the slot after its counter (see Uop.run_of.op)
def Prog.flag.put(+p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  (p, Val.put(a, U32.add(Uop.slot(u), 1), elem_of(1, Uop.dt(u))))

def Prog.rng.nxt.by(+c: U32, seen: Bool) -> U32:
  match seen:
    case True{}: U32.add(c, 1)
    case False{}: c

def Prog.seen(a: Array<Elem>, +u: Uop) -> Array<Elem> & Bool:
  Val.istrue(Val.at(a, U32.add(Uop.slot(u), 1)))

# the counter is deleted when the LOOP exits. ops_python.py:132 does
def Prog.rng.del(+p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  (p, Val.put(Val.put(a, Uop.slot(u), elem_of(0, Uop.dt(u))),
    U32.add(Uop.slot(u), 1), elem_of(0, Uop.dt(u))))


def Prog.trip(a: Array<Elem>, +u: Uop) -> Array<Elem> & U32: Val.bits(Val.at(a, Uop.nth(Uop.sslot(u), 0n)))


def Prog.rng.over.x(+at: U32, av: Prog & Array<Elem>) -> Prog & Array<Elem>:
  match av:
    case (p2, a2): (Prog.at(p2, at), a2)

def Prog.rng.put.n(+p: Prog, +u: Uop, av: Prog & Array<Elem>) -> Prog & Array<Elem>:
  match av:
    case (p2, a2): (Prog.next(p2), a2)

def Prog.rng.put.by(+p: Prog, a: Array<Elem>, +u: Uop, seen: Bool, +nxt: U32) -> Prog & Array<Elem>:
  match seen:
    case True{}: Prog.put(p, a, u, elem_of(nxt, Uop.dt(u)))
    case False{}: Prog.rng.put.n(p, u, Prog.flag.put(p, a, u))

def Prog.rng.over(+p: Prog, a: Array<Elem>, +u: Uop, +over: Bool, +seen: Bool, +nxt: U32) -> Prog & Array<Elem>:
  match over:
    case True{}: Prog.rng.over.x(U32.add(Prog.loop(p, Prog.pc(p)), 1), Prog.rng.del(p, a, u))
    case False{}: Prog.rng.put.by(p, a, u, seen, nxt)

def Prog.rng.t3(+p: Prog, +u: Uop, +seen: Bool, +nxt: U32, av: Array<Elem> & U32) -> Prog & Array<Elem>:
  match av:
    case (a3, trip): Prog.rng.over(p, a3, u, U32.is_eq(nxt, trip), seen, nxt)

def Prog.rng.t2(+p: Prog, +u: Uop, +seen: Bool, av: Array<Elem> & U32) -> Prog & Array<Elem>:
  match av:
    case (a2, c):
      Prog.rng.t3(p, u, seen, Prog.rng.nxt.by(c, seen),
        Val.bits(Val.at(a2, Uop.nth(Uop.sslot(u), 0n))))

def Prog.rng.t1(+p: Prog, +u: Uop, av: Array<Elem> & Bool) -> Prog & Array<Elem>:
  match av:
    case (a1, fl): Prog.rng.t2(p, u, fl, Val.bits(Val.at(a1, Uop.slot(u))))

def Prog.rng.go(void: Bool, +p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  match void:
    case True{}: (Prog.next(p), a)
    case False{}: Prog.rng.t1(p, u, Val.istrue(Val.at(a, U32.add(Uop.slot(u), 1))))

def Prog.rng(+p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  Prog.rng.go(U32.is_eq(S.Dt.itemsize(Uop.dt(u)), 0), p, a, u)

def Prog.open(+p: Prog) -> Bool:
  Maybe.default(&2, Bool, List.get(&2, Bool, Prog.mk(p), 0n), True{})


def Prog.ifs.r(+p: Prog, +u: Uop, av: Array<Elem> & Bool) -> Prog & Array<Elem>:
  match av:
    case (a1, t): (Prog.next(Prog.mk1(p, Bool.and(Prog.open(p), t) <> Prog.mk(p))), a1)

def Prog.ifs(+p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  Prog.ifs.r(p, u, Val.istrue(Val.at(a, Uop.nth(Uop.sslot(u), 0n))))

def Prog.val(+p: Prog) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, Prog.vals(p), U32.to_nat(Prog.pv(p))), 0)

def Prog.param.val(+vals: List<&2, U32>, +pv: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, vals, U32.to_nat(pv)), 0)

def Prog.param.put(+vals: List<&2, U32>, +pv: U32, +p: Prog, arr: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  Prog.put(Prog.pv1(p), arr, u, elem_of(Prog.param.val(vals, pv), Uop.dt(u)))

def Prog.param.at.by(is_vals: Bool, +p: Prog, arr: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  match is_vals:
    case True{}: Prog.param.put(Prog.vals(p), Prog.pv(p), p, arr, u)
    case False{}: Prog.put(p, arr, u, Bf{Uop.b(u)})

def Prog.param.at(+p: Prog, arr: Array<Elem>, +u: Uop, +is_vals: Bool) -> Prog & Array<Elem>:
  Prog.param.at.by(is_vals, p, arr, u)

def Prog.param(+p: Prog, arr: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  Prog.param.at(p, arr, u, U32.is_eq(Uop.kind(u), 6))

def Prog.idx(+gx: U32, +gy: U32, +gz: U32, +a: U32) -> U32:
  Bool.pick(U32, U32.is_eq(a, 0), gx, Bool.pick(U32, U32.is_eq(a, 1), gy,
    Bool.pick(U32, U32.is_eq(a, 2), gz, 0)))


def Prog.special(+p: Prog, arr: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  Prog.put(p, arr, u, elem_of(Prog.idx(Prog.gx(p), Prog.gy(p), Prog.gz(p), Uop.a(u)), Uop.dt(u)))

# `src_values[0][i][0]` (ops_python.py:114) -- the lane-0 element of a vector
def Prog.index.alu.r(+off: U32, av: Array<Elem> & Elem) -> Array<Elem> & Elem:
  match av:
    case (a1, v1): Val.at(a1, U32.add(off, Elem.bits(v1)))

def Prog.index.alu(a: Array<Elem>, +u: Uop) -> Array<Elem> & Elem:
  Prog.index.alu.r(Uop.nth(Uop.sslot(u), 0n), Val.at(a, Uop.nth(Uop.sslot(u), 1n)))

def Prog.index.rf(+b: U32, +o: U32, +n: Bool, +i: U32, +scale: U32) -> Elem:
  Rf{b, U32.add(o, U32.mul(i, scale)), n}

# `zip(src_values[0], src_values[1])` (ops_python.py:121) pairs the BUFFER
def Prog.index.mem.s0(+s0: Elem, +s1: Elem, +scale: U32) -> Elem:
  Prog.index.rf(Elem.buf(s0), Elem.off(s0), Elem.off_none(s0), Elem.bits(s1), scale)

def Prog.index.mem.t(+ad: U32, +v0: Elem, av: Array<Elem> & Elem) -> Array<Elem> & Elem:
  match av:
    case (a2, v1): (a2, Prog.index.mem.s0(v0, v1, ad))

def Prog.index.mem.r(+ad: U32, +s1: U32, av: Array<Elem> & Elem) -> Array<Elem> & Elem:
  match av:
    case (a1, v0): Prog.index.mem.t(ad, v0, Val.at(a1, s1))

def Prog.index.mem(a: Array<Elem>, +u: Uop) -> Array<Elem> & Elem:
  Prog.index.mem.r(Uop.a(u), Uop.nth(Uop.sslot(u), 1n), Val.at(a, Uop.nth(Uop.sslot(u), 0n)))

def Prog.ix.put(+p: Prog, a: Array<Elem>, +slot: U32, +e: Elem) -> Prog & Array<Elem>:
  Prog.vput(p, a, slot, e)

def Prog.ix.alu.t(+p: Prog, +slot: U32, av: Array<Elem> & Elem) -> Prog & Array<Elem>:
  match av:
    case (a2, v): Prog.ix.put(p, a2, slot, v)

def Prog.ix.alu.r(+p: Prog, +slot: U32, +s0: U32, av: Array<Elem> & Elem) -> Prog & Array<Elem>:
  match av:
    case (a1, v1): Prog.ix.alu.t(p, slot, Val.at(a1, U32.add(s0, Elem.bits(v1))))

def Prog.ix.alu(+p: Prog, a: Array<Elem>, +slot: U32, +sslot: List<&2, U32>) -> Prog & Array<Elem>:
  Prog.ix.alu.r(p, slot, Uop.nth(sslot, 0n), Val.at(a, Uop.nth(sslot, 1n)))

def Prog.ix.mem.t(+p: Prog, +slot: U32, +ad: U32, +v0: Elem, av: Array<Elem> & Elem) -> Prog & Array<Elem>:
  match av:
    case (a2, v1): Prog.ix.put(p, a2, slot, Prog.index.mem.s0(v0, v1, ad))

def Prog.ix.mem.r(+p: Prog, +slot: U32, +ad: U32, +s1: U32, av: Array<Elem> & Elem) -> Prog & Array<Elem>:
  match av:
    case (a1, v0): Prog.ix.mem.t(p, slot, ad, v0, Val.at(a1, s1))

def Prog.ix.mem(+p: Prog, a: Array<Elem>, +slot: U32, +sslot: List<&2, U32>, +ad: U32) -> Prog & Array<Elem>:
  Prog.ix.mem.r(p, slot, ad, Uop.nth(sslot, 1n), Val.at(a, Uop.nth(sslot, 0n)))

def Prog.index.at.by(alu: Bool, +p: Prog, a: Array<Elem>, +slot: U32, +sslot: List<&2, U32>,
  +ad: U32) -> Prog & Array<Elem>:
  match alu:
    case True{}: Prog.ix.alu(p, a, slot, sslot)
    case False{}: Prog.ix.mem(p, a, slot, sslot, ad)

def Prog.index.at(+p: Prog, a: Array<Elem>, +ad: U32, +slot: U32, +sslot: List<&2, U32>) -> Prog & Array<Elem>:
  Prog.index.at.by(U32.is_eq(ad, 0), p, a, slot, sslot, ad)

def Prog.index(+p: Prog, arr: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  match u:
    case Uop{op, dt, kind, a, b, slot, run, srcs, sslot}:
      Prog.index.at(p, arr, a, slot, sslot)

def Prog.stack.copy(es: List<&2, Elem>, a: Array<Elem>, +slot: U32, +k: Nat) -> Array<Elem>:
  match es:
    case Nil{}: a
    case e <> t: Prog.stack.copy(t, Val.put(a, U32.add(slot, U32.from_nat(k)), e),
      slot, Nat.add(k, 1n))

def Prog.stack.at(+ss: List<&2, U32>, av: Array<Elem> & Elem,
  acc: List<&2, Elem>) -> Array<Elem> & List<&2, Elem>:
  match ss:
    case Nil{}:
      match av:
        case (a1, _v): (a1, acc)
    case _ <> t:
      match t:
        case Nil{}:
          match av:
            case (a1, v): (a1, List.append(&2, Elem, acc, [v]))
        case s2 <> _:
          match av:
            case (a1, v): Prog.stack.at(t, Val.at(a1, s2),
              List.append(&2, Elem, acc, [v]))

# the starter: ss is non-empty here, so it reads the head and hands over
def Prog.stack.all(+ss: List<&2, U32>, a: Array<Elem>) -> Array<Elem> & List<&2, Elem>:
  match ss:
    case Nil{}: (a, Nil{})
    case s <> t: Prog.stack.at(ss, Val.at(a, s), Nil{})

def Prog.step.vs.f.go(un: List<&2, Uop>, +st: St, +gd: Gd, +ms: List<&2, List<&2, U32>>,
  +mk: List<&2, Bool>, +pc: U32, +bad: Bool, +dead: Bool, +oob: Bool) -> Prog:
  match un:
    case Nil{}: Prog{st, gd, ms, mk, U32.add(pc, 1), Bool.or(bad, oob), dead, Nil{}}
    case _ <> t: Prog{st, gd, ms, mk, U32.add(pc, 1), Bool.or(bad, oob), dead, t}

def Prog.step.vs.f(+st: St, +gd: Gd, +ms: List<&2, List<&2, U32>>,
  +mk: List<&2, Bool>, +pc: U32, +bad: Bool, +dead: Bool, un: List<&2, Uop>, +oob: Bool) -> Prog:
  Prog.step.vs.f.go(un, st, gd, ms, mk, pc, bad, dead, oob)

def Prog.stack.by.r(+p: Prog, +u: Uop, av: Array<Elem> & List<&2, Elem>) -> Prog & Array<Elem>:
  match av:
    case (a1, es):
      (Prog.step.vs.f(Prog.st(p), Prog.gd(p), Prog.ms(p), Prog.mk(p), Prog.pc(p), Prog.bad(p),
        Prog.dead(p), Prog.un(p), False{}), Prog.stack.copy(es, a1, Uop.slot(u), 0n))

def Prog.stack.by(+p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  Prog.stack.by.r(p, u, Prog.stack.all(Uop.sslot(u), a))

def Prog.stack(+p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  Prog.stack.by(p, a, u)

# for x in src_values[0]]` (ops_python.py:137-138). `DType.const` (dtype.py:84) IS the value
def f32_int_bits(+x: F32) -> U32:
  Bool.pick(U32, F32.is_lt(x, 0.0), U32.sub(0, F32.to_u32(F32.abs(x))), F32.to_u32(x))

def Prog.cast.dt(+dst: S.Dt, src: S.Dt, +e: Elem) -> Elem:
  Bool.pick(Elem, S.Dt.is_bool(dst), elem_of(Bool.to_u32(Elem.is_true(e)), dst),
    Bool.pick(Elem, S.Dt.is_float(dst), elem_of(F32.bits(f_of(e)), dst),
      Bool.pick(Elem, S.Dt.is_float(src), elem_of(dt_masked(f32_int_bits(f_of(e)), dst), dst),
        elem_of(dt_masked(Elem.bits(e), dst), dst))))

# pointer of src[0] at `+ j*_step`. A THREE-src LOAD is ops_python.py:24's gated

def Prog.cast.at.r(+p: Prog, +u: Uop, dst: S.Dt, src: S.Dt, av: Array<Elem> & Elem) -> Prog & Array<Elem>:
  match av:
    case (a1, v): Prog.put(p, a1, u, Prog.cast.dt(dst, src, v))

def Prog.cast.at(+p: Prog, a: Array<Elem>, +u: Uop, dst: S.Dt, src: S.Dt) -> Prog & Array<Elem>:
  Prog.cast.at.r(p, u, dst, src, Val.at(a, Uop.nth(Uop.sslot(u), 0n)))

def Prog.cast(+p: Prog, arr: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  Prog.cast.at(p, arr, u, Uop.dt(u), Prog.dt(p, u, 0n))

def Prog.bitcast(+p: Prog, arr: Array<Elem>, +u: Uop) -> Prog & Array<Elem>: Prog.cast(p, arr, u)

def Prog.lane.of(+f: Buf, +dt: S.Dt) -> U32:
  Bool.pick(U32, U32.is_lt(S.Dt.itemsize(dt), Buf.w(f)), 1,
    U32.div(S.Dt.itemsize(dt), Buf.w(f)))

def Prog.buf(a: Array<Elem>, +fs: List<&2, Buf>, +u: Uop) -> Array<Elem> & Buf:
  Val.bufof(fs, Val.at(a, Uop.nth(Uop.sslot(u), 0n)))

# EVERY ARM ADVANCES THE PC. ops_python.py:156 ends each iteration with `i += 1`,
def Prog.lane.q(+dt: S.Dt, av: Array<Elem> & Buf) -> Array<Elem> & U32:
  match av:
    case (a1, f): (a1, Prog.lane.of(f, dt))

def Prog.lane(a: Array<Elem>, +p: Prog, +u: Uop) -> Array<Elem> & U32:
  Prog.lane.q(Uop.dt(u), Prog.buf(a, Prog.fs(p), u))

# `src_dtypes[1]` (ops_python.py:90) -- the VALUE's dtype -- and not the STORE's
def Prog.ld.gate(+got: Elem, +three: Bool, +alt: Elem, +open: Bool) -> Elem:
  Bool.pick(Elem, Bool.and(three, Bool.not(open)), alt, got)

def Prog.word.dt(dt: S.Dt, +word: U32) -> U32:
  Bool.pick(U32, S.Dt.is_bool(dt), Bool.to_u32(U32.is_ne(word, 0)), word)

def Prog.word.ok(+word: U32, +inb: Bool, dt: S.Dt) -> U32:
  Bool.pick(U32, inb, Prog.word.dt(dt, word), 0)

# `_load(m, i, dtype)` -- ops_python.py:15-19, first arm. The index is in

type Lb is Data:
  Lb{f: Buf, off: U32, step: U32, dt: S.Dt, alt: Elem, three: Bool, open: Bool, slot: U32}

def Lb.f(+l: Lb) -> Buf:
  match l:
    case Lb{f, off, step, dt, alt, three, open, slot}: f

def Lb.off(+l: Lb) -> U32:
  match l:
    case Lb{f, off, step, dt, alt, three, open, slot}: off

def Lb.step(+l: Lb) -> U32:
  match l:
    case Lb{f, off, step, dt, alt, three, open, slot}: step

def Lb.dt(+l: Lb) -> S.Dt:
  match l:
    case Lb{f, off, step, dt, alt, three, open, slot}: dt

def Lb.alt(+l: Lb) -> Elem:
  match l:
    case Lb{f, off, step, dt, alt, three, open, slot}: alt

def Lb.three(+l: Lb) -> Bool:
  match l:
    case Lb{f, off, step, dt, alt, three, open, slot}: three

def Lb.open(+l: Lb) -> Bool:
  match l:
    case Lb{f, off, step, dt, alt, three, open, slot}: open

def Lb.slot(+l: Lb) -> U32:
  match l:
    case Lb{f, off, step, dt, alt, three, open, slot}: slot

def Prog.ld.three(+u: Uop) -> Bool: U32.is_eq(Uop.nsrc(u), 3)

# the buffer only when the gate is open (ops_python.py:26) and takes `alt` when
def Prog.ld.open(a: Array<Elem>, +u: Uop) -> Array<Elem> & Bool:
  Val.istrue(Val.at(a, Uop.nth(Uop.sslot(u), 2n)))

# `_load`/`_store` (ops_python.py:20,32). When the buffer's storage word is
def lane_bytes(dt: S.Dt, +w: U32) -> U32:
  U32.mul(w, U32.max(1, U32.div(S.Dt.itemsize(dt), w)))

def Prog.ld.msat(+ms: List<&2, List<&2, U32>>, +f: Buf, +i: U32, +dt: S.Dt, inb: Bool) -> U32:
  Prog.word.ok(Mem.ld(ms, U32.add(Buf.base(f), U32.mul(i, Buf.w(f))), lane_bytes(dt, Buf.w(f))), inb, dt)

def Prog.ld.ms(+ms: List<&2, List<&2, U32>>, +f: Buf, +i: U32, dt: S.Dt) -> U32:
  Prog.ld.msat(ms, f, i, dt, U32.is_lt(i, Buf.e(f)))

def Prog.ld.wf(+f: Buf, +off: U32, +dt: S.Dt, +step: U32, +ms: List<&2, List<&2, U32>>, +j: U32) -> Elem:
  +at = U32.add(off, U32.mul(j, step))
  elem_of(Prog.ld.msat(ms, f, at, dt, U32.is_lt(at, Buf.e(f))), dt)

def Prog.ld.lanef(+f: Buf, +off: U32, +dt: S.Dt, +step: U32, +three: Bool, +alt: Elem, +open: Bool,
  +ms: List<&2, List<&2, U32>>, +j: U32) -> Elem:
  Prog.ld.gate(Prog.ld.wf(f, off, dt, step, ms, j), three, alt, open)

def Prog.ld.at(+n: Nat, +f: Buf, +off: U32, +dt: S.Dt, +step: U32, +three: Bool, +alt: Elem,
  +open: Bool, +slot: U32, +ms: List<&2, List<&2, U32>>, +j: U32,
  a: Array<Elem>) -> Array<Elem>:
  match n:
    case 0n: a
    case 1n+q: Prog.ld.at(q, f, off, dt, step, three, alt, open, slot, ms, U32.add(j, 1),
      Val.put(a, U32.add(slot, j), Prog.ld.lanef(f, off, dt, step, three, alt, open, ms, j)))

# ONE destructure per LOAD, which is what the lane loop used to do per lane.
def Prog.ldator(+l: Lb, +ms: List<&2, List<&2, U32>>, +nrun: U32, a: Array<Elem>) -> Array<Elem>:
  Prog.ld.at(U32.to_nat(nrun), Lb.f(l), Lb.off(l), Lb.dt(l), Lb.step(l),
    Lb.three(l), Lb.alt(l), Lb.open(l), Lb.slot(l), ms, 0, a)


def Prog.dt.f(+us: List<&2, Uop>, +u: Uop, +k: Nat) -> S.Dt:
  Uop.dt(Uop.at(us, Uop.nth(Uop.srcs(u), k)))

def Prog.open.f(+mk: List<&2, Bool>) -> Bool:
  Maybe.default(&2, Bool, List.get(&2, Bool, mk, 0n), True{})

def Prog.oob.f.n(zero: Bool, +off: U32, +f: Buf) -> Bool:
  match zero:
    case True{}: False{}
    case False{}: U32.is_ge(off, Buf.e(f))

def Prog.oob.f.e(+s0: Elem, +fs: List<&2, Buf>, +z: Bool) -> Bool:
  Prog.oob.f.n(z, Elem.off(s0), Buf.at(fs, Elem.buf(s0)))

def Prog.oob.f.q(+fs: List<&2, Buf>, +z: Bool, av: Array<Elem> & Elem) -> Array<Elem> & Bool:
  match av:
    case (a1, +s0): (a1, Prog.oob.f.e(s0, fs, z))

def Prog.oob.f(a: Array<Elem>, +fs: List<&2, Buf>, +nrun: U32, +sslot: List<&2, U32>) -> Array<Elem> & Bool:
  Prog.oob.f.q(fs, U32.is_zero(nrun), Val.at(a, Uop.nth(sslot, 0n)))

def Prog.ld.happens.f.g(three: Bool, +alt: Elem) -> Bool:
  match three:
    case True{}: Elem.is_true(alt)
    case False{}: True{}

def Prog.ld.happens.f.q(+three: Bool, av: Array<Elem> & Elem) -> Array<Elem> & Bool:
  match av:
    case (a1, v): (a1, Prog.ld.happens.f.g(three, v))

def Prog.ld.happens.f(a: Array<Elem>, +three: Bool, +sslot: List<&2, U32>) -> Array<Elem> & Bool:
  Prog.ld.happens.f.q(three, Val.at(a, Uop.nth(sslot, 2n)))

def Prog.ld.sb.f.mk.t(+f: Buf, +off: U32, +dt: S.Dt, +slot: U32, +three: Bool, +v1: Elem,
  av: Array<Elem> & Elem) -> Array<Elem> & Lb:
  match av:
    case (a2, v2): (a2, Lb{f, off, Prog.lane.of(f, dt), dt, v1, three, Elem.is_true(v2), slot})

def Prog.ld.sb.f.mk.r(+f: Buf, +off: U32, +dt: S.Dt, +slot: U32, +three: Bool, +s2: U32,
  av: Array<Elem> & Elem) -> Array<Elem> & Lb:
  match av:
    case (a1, v1): Prog.ld.sb.f.mk.t(f, off, dt, slot, three, v1, Val.at(a1, s2))

def Prog.ld.sb.f.mk(a: Array<Elem>, +f: Buf, +off: U32, +dt: S.Dt, +slot: U32, +three: Bool,
  +sslot: List<&2, U32>) -> Array<Elem> & Lb:
  Prog.ld.sb.f.mk.r(f, off, dt, slot, three, Uop.nth(sslot, 2n), Val.at(a, Uop.nth(sslot, 1n)))

def Prog.ld.sb.f.s0(+fs: List<&2, Buf>, +dt: S.Dt, +slot: U32, +three: Bool,
  +sslot: List<&2, U32>, av: Array<Elem> & Elem) -> Array<Elem> & Lb:
  match av:
    case (a1, +s0): Prog.ld.sb.f.mk(a1, Buf.at(fs, Elem.buf(s0)), Elem.off(s0), dt, slot, three, sslot)

def Prog.ld.sb.f(a: Array<Elem>, +fs: List<&2, Buf>, +dt: S.Dt, +slot: U32, +three: Bool,
  +sslot: List<&2, U32>) -> Array<Elem> & Lb:
  Prog.ld.sb.f.s0(fs, dt, slot, three, sslot, Val.at(a, Uop.nth(sslot, 0n)))

def Prog.store.go(ms: List<&2, List<&2, U32>>, done: List<&2, List<&2, U32>>,
  +open: Bool) -> List<&2, List<&2, U32>>:
  Bool.pick(List<&2, List<&2, U32>>, open, done, ms)

def Prog.store.elem(a: Array<Elem>, +p: Prog, +u: Uop, +j: U32) -> Array<Elem> & Elem:
  Prog.vat(a, U32.add(Prog.slot(p, u, 1n), j))

# ops_python.py:29-33's `_store` writes

type Sb is Data:
  Sb{w: U32, dt: S.Dt, e: U32, base: U32, off: U32, step: U32, slot: U32, open: Bool}

def Sb.w(+s: Sb) -> U32:
  match s:
    case Sb{w, dt, e, base, off, step, slot, open}: w

def Sb.dt(+s: Sb) -> S.Dt:
  match s:
    case Sb{w, dt, e, base, off, step, slot, open}: dt

def Sb.e(+s: Sb) -> U32:
  match s:
    case Sb{w, dt, e, base, off, step, slot, open}: e

def Sb.base(+s: Sb) -> U32:
  match s:
    case Sb{w, dt, e, base, off, step, slot, open}: base

def Sb.off(+s: Sb) -> U32:
  match s:
    case Sb{w, dt, e, base, off, step, slot, open}: off

def Sb.step(+s: Sb) -> U32:
  match s:
    case Sb{w, dt, e, base, off, step, slot, open}: step

def Sb.slot(+s: Sb) -> U32:
  match s:
    case Sb{w, dt, e, base, off, step, slot, open}: slot

def Sb.open(+s: Sb) -> Bool:
  match s:
    case Sb{w, dt, e, base, off, step, slot, open}: open

def Sb.at(+s: Sb, +j: U32) -> U32:
  U32.add(Sb.base(s), U32.mul(U32.add(Sb.off(s), U32.mul(j, Sb.step(s))), Sb.w(s)))

def Sb.i(+s: Sb, +j: U32) -> U32: U32.add(Sb.off(s), U32.mul(j, Sb.step(s)))

def Prog.store.sb.f.mk(+f: Buf, +s0: Elem, +us: List<&2, Uop>, +mk: List<&2, Bool>, +u: Uop) -> Sb:
  Sb{Buf.w(f), Buf.dt(f), Buf.e(f), Buf.base(f), Elem.off(s0),
    Prog.lane.of(f, Prog.dt.f(us, u, 1n)), Prog.slot.f(u, 1n), Prog.open.f(mk)}

def Prog.store.sb.f.s0(+s0: Elem, +fs: List<&2, Buf>, +us: List<&2, Uop>, +mk: List<&2, Bool>,
  +u: Uop) -> Sb:
  Prog.store.sb.f.mk(Buf.at(fs, Elem.buf(s0)), s0, us, mk, u)

def Prog.store.sb.f.q(+fs: List<&2, Buf>, +us: List<&2, Uop>, +mk: List<&2, Bool>, +u: Uop,
  av: Array<Elem> & Elem) -> Array<Elem> & Sb:
  match av:
    case (a1, +s0): (a1, Prog.store.sb.f.mk(Buf.at(fs, Elem.buf(s0)), s0, us, mk, u))

def Prog.store.sb.f(fs: List<&2, Buf>, a: Array<Elem>, +us: List<&2, Uop>, +mk: List<&2, Bool>,
  +u: Uop) -> Array<Elem> & Sb:
  Prog.store.sb.f.q(fs, us, mk, u, Prog.src.f(a, u, 0n))

def Prog.step.ms.f.go(un: List<&2, Uop>, +st: St, +gd: Gd,
  +ms: List<&2, List<&2, U32>>, +mk: List<&2, Bool>, +pc: U32, +bad: Bool, +dead: Bool,
  +oob: Bool) -> Prog:
  match un:
    case Nil{}: Prog{st, gd, ms, mk, U32.add(pc, 1), Bool.or(bad, oob), dead, Nil{}}
    case _ <> t: Prog{st, gd, ms, mk, U32.add(pc, 1), Bool.or(bad, oob), dead, t}

def Prog.step.ms.f(+st: St, +gd: Gd, +ms: List<&2, List<&2, U32>>,
  +mk: List<&2, Bool>, +pc: U32, +bad: Bool, +dead: Bool, un: List<&2, Uop>,
  +oob: Bool) -> Prog:
  Prog.step.ms.f.go(un, st, gd, ms, mk, pc, bad, dead, oob)

# at least as wide (`w >= dtype.itemsize`, ops_python.py:30) and otherwise splits
def wide_bits.go(f: Nat, +dt: S.Dt, +v: U32, +sh: Nat, acc: U32) -> U32:
  match f:
    case 0n: acc
    case 1n+k:
      wide_bits.go(k, dt, v, Nat.add(sh, 8n),
        U32.or(acc, U32.shln(Prog.word.dt(dt, U32.and(U32.shrn(v, sh), 255)), sh)))

def wide_bits(+n: Nat, +dt: S.Dt, +v: U32) -> U32: wide_bits.go(n, dt, v, 0n, 0)

def Prog.store.bits(+s: Sb, +e: Elem) -> U32:
  Bool.pick(U32, U32.is_lt(Sb.w(s), S.Dt.itemsize(Elem.dt(e))),
    wide_bits(U32.to_nat(S.Dt.itemsize(Elem.dt(e))), Sb.dt(s), Elem.bits(e)),
    Elem.bits(Prog.cast.dt(Sb.dt(s), Elem.dt(e), e)))

def Prog.store.lane.at(+ms: List<&2, List<&2, U32>>, +s: Sb, +j: U32, +e: Elem) -> List<&2, List<&2, U32>>:
  Mem.st(ms, Sb.at(s, j), lane_bytes(Elem.dt(e), Sb.w(s)), Prog.store.bits(s, e))

def Prog.store.open(+s: Sb, +j: U32) -> Bool:
  Bool.and(Sb.open(s), U32.is_lt(Sb.i(s, j), Sb.e(s)))

def Prog.store.lane.s(+ms: List<&2, List<&2, U32>>, +s: Sb, +j: U32,
  av: Array<Elem> & Elem) -> Array<Elem> & List<&2, List<&2, U32>>:
  match av:
    case (a1, e): (a1, Prog.store.go(ms, Prog.store.lane.at(ms, s, j, e), Prog.store.open(s, j)))

def Prog.store.at(+n: Nat, +s: Sb, +j: U32, +ms: List<&2, List<&2, U32>>,
  av: Array<Elem> & Elem) -> Array<Elem> & List<&2, List<&2, U32>>:
  match n:
    case 0n:
      match av:
        case (a1, _e): (a1, ms)
    case 1n+q:
      match av:
        case (a1, e):
          Prog.store.at(q, s, U32.add(j, 1),
            Prog.store.go(ms, Prog.store.lane.at(ms, s, j, e), Prog.store.open(s, j)),
            Val.at(a1, U32.add(Sb.slot(s), U32.add(j, 1))))

def Prog.store.bind.o(+p: Prog, +ms2: List<&2, List<&2, U32>>, av: Array<Elem> & Bool) -> Prog & Array<Elem>:
  match av:
    case (a1, ob):
      (Prog.step.ms.f(Prog.st(p), Prog.gd(p), ms2, Prog.mk(p), Prog.pc(p), Prog.bad(p),
        Prog.dead(p), Prog.un(p), Bool.and(Prog.open.f(Prog.mk(p)), ob)), a1)

def Prog.store.bind.m(+p: Prog, +s: Sb, +u: Uop,
  av: Array<Elem> & List<&2, List<&2, U32>>) -> Prog & Array<Elem>:
  match av:
    case (a1, ms2):
      Prog.store.bind.o(p, ms2, Prog.oob.f(a1, St.fs(Prog.st(p)), Uop.run(u), Uop.sslot(u)))

def Prog.store.bind.s(+p: Prog, +u: Uop, av: Array<Elem> & Sb) -> Prog & Array<Elem>:
  match av:
    case (a1, +sb):
      Prog.store.bind.m(p, sb, u,
        Prog.store.at(U32.to_nat(Uop.run(u)), sb, 0, Prog.ms(p), Val.at(a1, Sb.slot(sb))))

def Prog.store.bind(+p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  Prog.store.bind.s(p, u, Prog.store.sb.f(St.fs(Prog.st(p)), a, St.us(Prog.st(p)), Prog.mk(p), u))

def Prog.store(+p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  Prog.store.bind(p, a, u)

def Prog.after.r(+p: Prog, +u: Uop, av: Array<Elem> & Elem) -> Prog & Array<Elem>:
  match av:
    case (a1, v): Prog.put(p, a1, u, v)

def Prog.after(+p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  Prog.after.r(p, u, Val.at(a, Uop.nth(Uop.sslot(u), 0n)))

def Prog.alu.kind2(two: Bool) -> U32:
  match two:
    case True{}: 2
    case False{}: 3

def Prog.alu.kind.l(one: Bool, +two: Bool) -> U32:
  match one:
    case True{}: 1
    case False{}: Prog.alu.kind2(two)

def Prog.alu.kind(one: Bool, two: Bool) -> U32:
  Prog.alu.kind.l(one, two)

def Prog.al.one.r(p: Prog, op: O.Op, dt: S.Dt, slot: U32, av: Array<Elem> & Elem) -> Prog & Array<Elem>:
  match av:
    case (a1, v0): Prog.vput(p, a1, slot, alu1(op, dt, v0))

def Prog.al.one(p: Prog, a: Array<Elem>, op: O.Op, dt: S.Dt, slot: U32, s0: U32) -> Prog & Array<Elem>:
  Prog.al.one.r(p, op, dt, slot, Val.at(a, s0))

def Prog.al.two.t(p: Prog, op: O.Op, dt: S.Dt, slot: U32, v0: Elem, av: Array<Elem> & Elem) -> Prog & Array<Elem>:
  match av:
    case (a2, v1): Prog.vput(p, a2, slot, alu2(op, dt, v0, v1))

def Prog.al.two.r(p: Prog, op: O.Op, dt: S.Dt, slot: U32, s1: U32, av: Array<Elem> & Elem) -> Prog & Array<Elem>:
  match av:
    case (a1, v0): Prog.al.two.t(p, op, dt, slot, v0, Val.at(a1, s1))

def Prog.al.two(p: Prog, a: Array<Elem>, op: O.Op, dt: S.Dt, slot: U32, s0: U32, s1: U32) -> Prog & Array<Elem>:
  Prog.al.two.r(p, op, dt, slot, s1, Val.at(a, s0))

def Prog.al.three.t(p: Prog, op: O.Op, dt: S.Dt, slot: U32, v0: Elem, v1: Elem,
  av: Array<Elem> & Elem) -> Prog & Array<Elem>:
  match av:
    case (a3, v2): Prog.vput(p, a3, slot, alu3(op, dt, v0, v1, v2))

def Prog.al.three.s(p: Prog, op: O.Op, dt: S.Dt, slot: U32, v0: Elem, s2: U32,
  av: Array<Elem> & Elem) -> Prog & Array<Elem>:
  match av:
    case (a2, v1): Prog.al.three.t(p, op, dt, slot, v0, v1, Val.at(a2, s2))

def Prog.al.three.r(p: Prog, op: O.Op, dt: S.Dt, slot: U32, s1: U32, s2: U32,
  av: Array<Elem> & Elem) -> Prog & Array<Elem>:
  match av:
    case (a1, v0): Prog.al.three.s(p, op, dt, slot, v0, s2, Val.at(a1, s1))

def Prog.al.three(p: Prog, a: Array<Elem>, op: O.Op, dt: S.Dt, slot: U32, s0: U32, s1: U32,
  s2: U32) -> Prog & Array<Elem>:
  Prog.al.three.r(p, op, dt, slot, s1, s2, Val.at(a, s0))

def Prog.alu.at.k(+k: U32, +op: O.Op, +dt: S.Dt, +sslot: List<&2, U32>, +slot: U32,
  +p: Prog, a: Array<Elem>) -> Prog & Array<Elem>:
  match k:
    case 1: Prog.al.one(p, a, op, dt, slot, Uop.nth(sslot, 0n))
    case 2: Prog.al.two(p, a, op, dt, slot, Uop.nth(sslot, 0n), Uop.nth(sslot, 1n))
    case _: Prog.al.three(p, a, op, dt, slot, Uop.nth(sslot, 0n), Uop.nth(sslot, 1n), Uop.nth(sslot, 2n))

def Prog.alu.at(+p: Prog, a: Array<Elem>, +op: O.Op, +dt: S.Dt, +sslot: List<&2, U32>, +slot: U32,
  +n: U32) -> Prog & Array<Elem>:
  Prog.alu.at.k(Prog.alu.kind(U32.is_eq(n, 1), U32.is_eq(n, 2)), op, dt, sslot, slot, p, a)

# `continue`, so `run` IS the `while i < len(self.uops)` of ops_python.py:131.
def Prog.alu(+p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  match u:
    case Uop{op, dt, kind, a0, b, slot, rn, srcs, sslot}:
      Prog.alu.at(p, a, op, dt, sslot, slot, U32.from_nat(List.length(&2, U32, srcs)))

def Prog.ld1.e(+p: Prog, +hap: Bool, av: Array<Elem> & Bool) -> Prog & Array<Elem>:
  match av:
    case (a1, ob):
      (Prog.step.vs.f(Prog.st(p), Prog.gd(p), Prog.ms(p), Prog.mk(p), Prog.pc(p), Prog.bad(p),
        Prog.dead(p), Prog.un(p), Bool.and(hap, ob)), a1)

def Prog.ld1.d(+p: Prog, +u: Uop, +hap: Bool, a: Array<Elem>) -> Prog & Array<Elem>:
  Prog.ld1.e(p, hap, Prog.oob.f(a, St.fs(Prog.st(p)), Uop.run(u), Uop.sslot(u)))

def Prog.ld1.c(+p: Prog, +u: Uop, +three: Bool, +sslot: List<&2, U32>,
  av: Array<Elem> & Bool) -> Prog & Array<Elem>:
  match av:
    case (a1, hap): Prog.ld1.d(p, u, hap, a1)

def Prog.ld1.b(+p: Prog, +u: Uop, +three: Bool, +sslot: List<&2, U32>,
  av: Array<Elem> & Lb) -> Prog & Array<Elem>:
  match av:
    case (a1, l):
      Prog.ld1.c(p, u, three, sslot,
        Prog.ld.happens.f(Prog.ldator(l, Prog.ms(p), Uop.run(u), a1), three, sslot))

def Prog.ld1.go(+p: Prog, a: Array<Elem>, +u: Uop, +three: Bool, +sslot: List<&2, U32>) -> Prog & Array<Elem>:
  Prog.ld1.b(p, u, three, sslot,
    Prog.ld.sb.f(a, St.fs(Prog.st(p)), Uop.dt(u), Uop.slot(u), three, sslot))

def Prog.ld1(+p: Prog, a: Array<Elem>, +u: Uop) -> Prog & Array<Elem>:
  match u:
    case Uop{op, dt, kind, _a, b, slot, rn, srcs, sslot}:
      Prog.ld1.go(p, a, u, U32.is_eq(U32.from_nat(List.length(&2, U32, srcs)), 3), sslot)

def Prog.dispatch(+p: Prog, a: Array<Elem>, +u: Uop, op: O.Op) -> Prog & Array<Elem>:
  match op:
    case O.OpsBARRIER{}: (Prog.next(p), a)
    case O.OpsSINK{}: (Prog.next(p), a)
    case O.OpsNOOP{}: (Prog.next(p), a)
    case O.OpsEND{}: (Prog.at(p, Uop.src1(u)), a)
    case O.OpsBACKEDGE{}: Prog.backedge(p, a, u)
    case O.OpsRANGE{}: Prog.rng(p, a, u)
    case O.OpsIF{}: Prog.ifs(p, a, u)
    case O.OpsENDIF{}: (Prog.next(Prog.mk1(p, List.tail(&2, Bool, Prog.mk(p)))), a)
    case O.OpsPARAM{}: Prog.param(p, a, u)
    case O.OpsBUFFER{}: Prog.put(p, a, u, Bf{Uop.b(u)})
    case O.OpsCONST{}: Prog.put(p, a, u, elem_of(Uop.a(u), Uop.dt(u)))
    case O.OpsSPECIAL{}: Prog.special(p, a, u)
    case O.OpsINDEX{}: Prog.index(p, a, u)
    case O.OpsSHRINK{}: Prog.index(p, a, u)
    case O.OpsSTACK{}: Prog.stack(p, a, u)
    case O.OpsBITCAST{}: Prog.cast(p, a, u)
    case O.OpsCAST{}: Prog.cast(p, a, u)
    case O.OpsLOAD{}: Prog.ld1(p, a, u)
    case O.OpsSTORE{}: Prog.store(p, a, u)
    case O.OpsAFTER{}: Prog.after(p, a, u)
    case _: Prog.alu(p, a, u)

def FUEL() -> Nat: 4000000n

def Prog.over(+pr: Prog) -> Bool: U32.is_ge(Prog.pc(pr), Prog.n(pr))

def Prog.die(+pr: Prog) -> Prog:
  Prog{Prog.st(pr), Prog.gd(pr), Prog.ms(pr), Prog.mk(pr), Prog.pc(pr), Prog.bad(pr), True{}, Prog.un(pr)}

def run(+f: Nat, av: Prog & Array<Elem>) -> Prog & Array<Elem>:
  match f:
    case 0n:
      match av:
        case (pr, a): (Prog.die(pr), a)
    case 1n+k:
      match av:
        case (pr, a):
          match pr:
            case Prog{st, gd, ms, mk, pc, bad, dead, un}:
              match un:
                case Nil{}: (pr, a)
                case +h <> _:
                  run(k, Prog.dispatch(pr, a, h, Uop.op(h)))

# `Prog.tick` re-seeds the arena per work item, so it takes and returns the pair
def Prog.carry.gd(+pv: U32, +gx: U32, +gy: U32, +gz: U32, +oz: Bool) -> Gd:
  Gd{pv, Bool.pick(U32, oz, U32.add(gx, 1), gx), Bool.pick(U32, oz, 0, U32.add(gy, 1)),
    Bool.pick(U32, oz, U32.add(gz, 1), 0)}

def Prog.carry(+pr: Prog, +oz: Bool) -> Prog:
  match pr:
    case Prog{st, gd, ms, mk, pc, bad, dead, un}:
      Prog{st, Prog.carry.gd(Gd.pv(gd), Gd.gx(gd), Gd.gy(gd), Gd.gz(gd), oz), ms, mk, pc, bad, dead, un}

def Prog.reset(+pr: Prog) -> Prog: Prog.at(Prog.mk1(pr, Nil{}), 0)

def Prog.tick(+pr: Prog) -> Prog:
  Prog.reset(Prog.carry(pr, U32.is_ge(U32.add(Prog.gz(pr), 1), Prog.cz(pr))))

def Prog.tick.av(av: Prog & Array<Elem>) -> Prog & Array<Elem>:
  match av:
    case (pr, _a): (Prog.tick(pr), Arena.new())

def Prog.count(+args: Args) -> Nat:
  Nat.mul(U32.to_nat(Args.gx(args)), Nat.mul(U32.to_nat(Args.gy(args)), U32.to_nat(Args.gz(args))))

def grid(+n: Nat, av: Prog & Array<Elem>) -> Prog & Array<Elem>:
  match n:
    case 0n: av
    case 1n+k:
      match av:
        case (+pr, a): grid(k, Prog.tick.av(run(FUEL(), (pr, a))))


def SLASH() -> Char: Char.from_u32(47)

def Prog.write.slash.hit(+h: Char, +at: U32, +best: U32) -> U32:
  Bool.pick(U32, Char.is_eq(h, SLASH()), U32.add(at, 1), best)

def Prog.write.slash(+cs: List<&2, Char>, +at: U32, +best: U32) -> U32:
  match cs:
    case Nil{}: best
    case h <> t: Prog.write.slash(t, U32.add(at, 1), Prog.write.slash.hit(h, at, best))

# the directory of the packet's path, which is where PACKET.out goes
def Prog.write.out(+path: String) -> String:
  String.concat([String.take(path,
    U32.to_nat(Prog.write.slash(String.to_list(path), 0, 0))), "PACKET.out"])

def Prog.line.hex(cs: List<&2, Char>) -> String: String.from_list(cs)

def Prog.line.dig(+v: U32) -> Char:
  Bool.pick(Char, U32.is_lt(v, 10), Char.from_u32(U32.add(48, v)), Char.from_u32(U32.add(87, v)))

def Prog.line.put2(acc: List<&2, Char>, +v: U32) -> List<&2, Char>:
  Prog.line.dig(v) <> acc

def Prog.line.put(acc: List<&2, Char>, +b: U32) -> List<&2, Char>:
  Prog.line.put2(Prog.line.dig(U32.div(b, 16)) <> acc, U32.mod(b, 16))

def Prog.line.go(+ms: List<&2, U32>, +n: Nat, acc: List<&2, Char>) -> List<&2, Char>:
  match ms n:
    case _ 0n: acc
    case Nil{} 1n+p: Prog.line.go(Nil{}, p, Prog.line.put(acc, 0))
    case h <> t 1n+p: Prog.line.go(t, p, Prog.line.put(acc, h))
def Prog.line(+f: Buf, +ms: List<&2, List<&2, U32>>) -> String:
  String.concat([U32.show(U32.mul(Buf.w(f), Buf.e(f))), " ",
    Prog.line.hex(List.reverse(&2, Char,
      Prog.line.go(List.drop(&2, U32, Prog.flat(ms, Nil{}), U32.to_nat(Buf.base(f))),
        U32.to_nat(U32.mul(Buf.w(f), Buf.e(f))), Nil{}))), "\n"])

def Prog.out.at(+fs: List<&2, Buf>, +ms: List<&2, List<&2, U32>>, +nb: Nat, +n: Nat,
  acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+q: Prog.out.at(fs, ms, nb, q,
      Prog.line(Buf.at(fs, U32.from_nat(Nat.sub(nb, Nat.add(q, 1n)))), ms) <> acc)

def Prog.out(+nb: U32, +pr: Prog) -> String:
  +n = U32.to_nat(nb)
  String.concat(List.reverse(&2, String,
    Prog.out.at(Prog.fs(pr), Prog.ms(pr), n, n, Nil{})))

def Prog.write.close(m: (File & Result<&1, &1, U32 & String, Unit>)) -> IO(Unit):
  (f, _) = m
  File.close(f)

def Prog.write.put(nb: U32, f: File, +pr: Prog) -> IO(Unit):
  IO.bind(File & Result<&1, &1, U32 & String, Unit>, Unit, File.write(f, Prog.out(nb, pr)),
    m => Prog.write.close(m))

def Prog.write.open(nb: U32, r: Result<&1, &1, U32 & String, File>, +pr: Prog) -> IO(Unit):
  IO.bind(File, Unit, IO.pass(File, r), f => Prog.write.put(nb, f, pr))

def Prog.write(nb: U32, +pr: Prog, +args: Args) -> IO(Unit):
  IO.bind(Result<&1, &1, U32 & String, File>, Unit, File.open(Prog.write.out(Args.path(args)), "w"),
    r => Prog.write.open(nb, r, pr))

def Prog.done.go2.bad(+bad: Bool, +args: Args, +pr: Prog, nb: U32) -> IO(Unit):
  match bad:
    case True{}: IO.die(Unit, 1, "executor: refused the packet -- a line it does not port, or a load or store past the end of its buffer, where ops_python raises IndexError")
    case False{}: Prog.write(nb, pr, args)

def Prog.done.go2(nb: U32, +dead: Bool, +bad: Bool, +args: Args, +pr: Prog) -> IO(Unit):
  match dead:
    case True{}: IO.die(Unit, 1, "executor: out of fuel -- the kernel wanted more steps than FUEL() allows")
    case False{}: Prog.done.go2.bad(bad, args, pr, nb)

def Prog.done.go(nb: U32, +pr: Prog, +args: Args, +ok: Bool) -> IO(Unit):
  Prog.done.go2(nb, Prog.dead(pr), Bool.or(Prog.bad(pr), Bool.not(ok)), args, pr)

def Prog.done(nb: U32, +pr: Prog, +args: Args) -> IO(Unit):
  Prog.done.go(nb, pr, args, True{})

def Prog.done.av(nb: U32, av: Prog & Array<Elem>, +args: Args) -> IO(Unit):
  match av:
    case (pr, _a): Prog.done(nb, pr, args)

def Prog.launch.grid(+ld: Load, +args: Args) -> IO(Unit):
  Prog.done.av(Load.nb(ld), grid(Prog.count(args), Prog.of(args, ld)), args)

def Prog.launch.run.at(ld: Maybe<&2, Load>, +args: Args) -> IO(Unit):
  match ld:
    case Some{+l}: Prog.launch.grid(l, args)
    case None{}: IO.die(Unit, 1, "executor: refused the packet -- a dtype, an op, an `<arg>` or a src index that this file does not port")

def Prog.launch.run(text: String, +args: Args) -> IO(Unit):
  Prog.launch.run.at(Prog.parse(text), args)

def Prog.launch.pkt.go(f: File, r: Result<&1, &1, U32 & String, String>, +args: Args) -> IO(Unit):
  match r:
    case Done{text}: IO.bind(Unit, Unit, File.close(f), _ => Prog.launch.run(text, args))
    case Fail{error}: IO.bind(Unit, Unit, File.close(f),
      _ => IO.die(Unit, 1, "executor: the packet could not be read"))

def Prog.launch.pkt(m: (File & Result<&1, &1, U32 & String, String>), args: Args) -> IO(Unit):
  (f, r) = m
  Prog.launch.pkt.go(f, r, args)

def Prog.launch.file(f: File, +args: Args) -> IO(Unit):
  IO.bind(File & Result<&1, &1, U32 & String, String>, Unit, File.read(f, 1073741824),
    m => Prog.launch.pkt(m, args))

def Prog.launch.open(+args: Args) -> IO(Unit):
  IO.bind(File, Unit, IO.try(File, File.open(Args.path(args), "r")),
    f => Prog.launch.file(f, args))

def Prog.launch.at(a: Maybe<&2, Args>) -> IO(Unit):
  match a:
    case Some{+args}: Prog.launch.open(args)
    case None{}: IO.die(Unit, 1, "executor: no PACKET on the command line")

def Prog.launch() -> IO(Unit):
  do IO<Unit>:
    as : List<String> <- IO.args()
    Prog.launch.at(Args.of(as))

# THE RENDERER / COMPILER / DEVICE HALF -- ops_python.py:33-44 and :159-186
def compile.transform() -> String: "base64.b64decode"
def b64.transform() -> String: "base64.b64decode"

def compile.is_b64decode(nm: String) -> Bool: String.eq(nm, b64.transform())

def DT_F16_PRI() -> U32: 12

def supported.keep(+dt: S.Dt, +ge312: Bool) -> Bool:
  Bool.or(Bool.not(U32.is_eq(S.Dt.pri(dt), DT_F16_PRI())), ge312)

# __init__.py:75), which is why :178's `else` arm leaves ncores at 0 rather than
def CORES_NONE() -> U32: 0
def CORES_METAL() -> U32: 1
def CORES_AMD_RDNA3() -> U32: 2
def CORES_AMD_CDNA3() -> U32: 3
def CORES_AMD_CDNA4() -> U32: 4
def CORES_AMD_RDNA4() -> U32: 5
def CORES_CUDA_SM75() -> U32: 6
def CORES_CUDA_SM80() -> U32: 7
def CORES_CUDA_SM89() -> U32: 8

# `amd_rdna4` -- fp8e4m3/float, fp8e5m2/float and int8/int32 (tc.py:80-81) -- and
def cores_of(+tid: U32) -> U32:
  Bool.pick(U32, U32.is_eq(tid, CORES_NONE()), 0,
    Bool.pick(U32, U32.is_eq(tid, CORES_METAL()), 5,
    Bool.pick(U32, U32.is_eq(tid, CORES_AMD_RDNA3()), 4,
      Bool.pick(U32, U32.is_eq(tid, CORES_AMD_CDNA3()), 4,
        Bool.pick(U32, U32.is_eq(tid, CORES_AMD_CDNA4()), 8,
          Bool.pick(U32, U32.is_eq(tid, CORES_AMD_RDNA4()), 7,
            Bool.pick(U32, U32.is_eq(tid, CORES_CUDA_SM75()), 2,
              Bool.pick(U32, U32.is_eq(tid, CORES_CUDA_SM80()), 6, 8))))))))

type Rend is Data:
  Rend{device: String, renderer: String, arch: String, tid: U32, ncores: U32, bad: Bool}

def Rend.device(+r: Rend) -> String:
  match r:
    case Rend{device, renderer, arch, tid, ncores, bad}: device

def Rend.renderer(+r: Rend) -> String:
  match r:
    case Rend{device, renderer, arch, tid, ncores, bad}: renderer

def Rend.arch(+r: Rend) -> String:
  match r:
    case Rend{device, renderer, arch, tid, ncores, bad}: arch

def Rend.tid(+r: Rend) -> U32:
  match r:
    case Rend{device, renderer, arch, tid, ncores, bad}: tid

def Rend.ncores(+r: Rend) -> U32:
  match r:
    case Rend{device, renderer, arch, tid, ncores, bad}: ncores

def Rend.bad(+r: Rend) -> Bool:
  match r:
    case Rend{device, renderer, arch, tid, ncores, bad}: bad

# `tc.get_amd(arch)` (tc.py:99) is a FOUR-KEY dict whose DEFAULT is amd_rdna3, so
def cores_of_amd(+arch: String) -> U32:
  Bool.pick(U32, String.eq(arch, "gfx942"), CORES_AMD_CDNA3(),
    Bool.pick(U32, String.eq(arch, "gfx950"), CORES_AMD_CDNA4(),
      Bool.pick(U32, Bool.or(String.eq(arch, "gfx1200"), String.eq(arch, "gfx1201")),
        CORES_AMD_RDNA4(), CORES_AMD_RDNA3())))

# `tc.get_cuda(arch)` (tc.py:68) is `int(arch[3:]) >= 89 / 80 / 75` with an EMPTY
def cores_of_cuda(+arch: String) -> U32:
  +v : U32 = num_of(num(String.drop(arch, 3n)))
  Bool.pick(U32, U32.is_ge(v, 89), CORES_CUDA_SM89(),
    Bool.pick(U32, U32.is_ge(v, 80), CORES_CUDA_SM80(),
      Bool.pick(U32, U32.is_ge(v, 75), CORES_CUDA_SM75(), CORES_NONE())))

def render.of(+t: H.Target, +emulate: String, +image: Bool) -> Rend:
  +dev : String = H.Target.device(t)
  +arch : String = H.Target.arch(t)
  +a1 : U32 = cores_of_amd(arch)
  +a2 : U32 = cores_of_cuda(arch)
  Bool.pick(Rend, Bool.not(String.eq(emulate, "")),
    Rend{dev, "PYTHON", arch, CORES_NONE(), 0, True{}},
    Bool.pick(Rend, String.eq(arch, "METAL"),
      Rend{"METAL", "PYTHON", arch, CORES_METAL(), cores_of(CORES_METAL()), False{}},
      Bool.pick(Rend, String.starts_with(arch, "gfx"),
        Rend{"AMD", "PYTHON", arch, a1, cores_of(a1), False{}},
        Bool.pick(Rend, String.starts_with(arch, "sm"),
          Rend{"CUDA", "PYTHON", arch, a2, cores_of(a2), False{}},
          Bool.pick(Rend, Bool.and(image, String.eq(arch, "")),
            Rend{dev, "PYTHON", "IMAGE_PITCH_ALIGNMENT=1", CORES_NONE(), 0, False{}},
            Rend{dev, "PYTHON", arch, CORES_NONE(), 0, False{}})))))

type Core is Data:
  Core{tid: U32, d0: U32, d1: U32, d2: U32, din: U32, threads: U32}

def Core.tid(+c: Core) -> U32:
  match c:
    case Core{tid, d0, d1, d2, din, threads}: tid

def Core.d0(+c: Core) -> U32:
  match c:
    case Core{tid, d0, d1, d2, din, threads}: d0

def Core.din(+c: Core) -> U32:
  match c:
    case Core{tid, d0, d1, d2, din, threads}: din

def Core.threads(+c: Core) -> U32:
  match c:
    case Core{tid, d0, d1, d2, din, threads}: threads

def Core.d2(+c: Core) -> U32:
  match c:
    case Core{tid, d0, d1, d2, din, threads}: d2

def METAL_CORE(din: U32) -> Core: Core{CORES_METAL(), 8, 8, 8, din, 32}

def core_find(+cs: List<&2, Core>, +tid: U32, +din: U32, +th: U32) -> Maybe<&2, Core>:
  match cs:
    case Nil{}: None{}
    case c <> t: Bool.pick(Maybe<&2, Core>,
      Bool.and(U32.is_eq(Core.tid(c), tid),
        Bool.and(U32.is_eq(Core.din(c), din), U32.is_eq(Core.threads(c), th))),
      Some{c}, core_find(t, tid, din, th))

def Core.zero() -> Core: Core{CORES_NONE(), 0, 0, 0, 0, 0}

def core_found(+m: Maybe<&2, Core>) -> Bool:
  match m:
    case Some{c}: True{}
    case None{}: False{}

def core_tid_of(+m: Maybe<&2, Core>) -> U32:
  match m:
    case Some{c}: Core.tid(c)
    case None{}: 0

def wma.per_msg(cc: String, want: U32, got: U32) -> String:
  String.concat([cc, String.concat([" must have ", String.concat([U32.show(want),
    String.concat([" elements per thread, it has ", U32.show(got)])])])])

def wma.warp_msg(threads: U32) -> String:
  String.concat(["must have multiples of ", String.concat([U32.show(threads),
    " warp threads"])])

# `uop_to_index` and `loop_ends` (ops_python.py:49-50) are BUILT IN THE ENCODER
def main.at(+a: Args) -> IO(Unit):
  Bool.pick(IO(Unit), String.eq(Args.path(a), ""),
            IO.die(Unit, 1, "executor: no PACKET on the command line"),
            Prog.launch.at(Some{a}))

