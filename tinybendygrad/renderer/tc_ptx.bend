# `tinygrad/renderer/tc.py:60-66` (upstream's `cuda_81616` and the five tables


import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./tc.bend as T

# (ptx.py:147); that mutation is a WALL -- the rules it appends are rewrites --

type Px is Data:
  Px{suffix: String, prefix: String, barrier: String, gmax: List<&2, U32>, lmax: List<&2, U32>, smax: U32, ver: U32}

def Px.suffix(p: Px) -> String:
  match p:
    case Px{suffix, prefix, barrier, gmax, lmax, smax, ver}: suffix

def Px.prefix(p: Px) -> String:
  match p:
    case Px{suffix, prefix, barrier, gmax, lmax, smax, ver}: prefix

def Px.barrier(p: Px) -> String:
  match p:
    case Px{suffix, prefix, barrier, gmax, lmax, smax, ver}: barrier

def Px.gmax(p: Px) -> List<&2, U32>:
  match p:
    case Px{suffix, prefix, barrier, gmax, lmax, smax, ver}: gmax

def Px.lmax(p: Px) -> List<&2, U32>:
  match p:
    case Px{suffix, prefix, barrier, gmax, lmax, smax, ver}: lmax

def Px.smax(p: Px) -> U32:
  match p:
    case Px{suffix, prefix, barrier, gmax, lmax, smax, ver}: smax

def Px.ver(p: Px) -> U32:
  match p:
    case Px{suffix, prefix, barrier, gmax, lmax, smax, ver}: ver

# `CUDARenderer.global_max/local_max/shared_max` -- ptx.py:139 inherits them and
def px_gmax() -> List<&2, U32>: [2147483647, 65535, 65535]
def px_lmax() -> List<&2, U32>: [1024, 1024, 64]
def px_smax() -> U32: 49152

# `kernel_prefix` (ptx.py:151-154) and `barrier` (ptx.py:155). The TAB in the
def px_p0() -> String: ".version VERSION"
def nl() -> String: String.from_list([Char.from_u32(10)])
def px_p1() -> String: ".target TARGET"
def px_p2() -> String: ".address_size 64"
def px_p3() -> String: ".visible .entry"

def px_prefix() -> String:
  String.concat([px_p0(), nl(), px_p1(), nl(), px_p2(), nl(), px_p3()])

def tab() -> String: String.from_list([Char.from_u32(9)])

def px_barrier() -> String: String.concat(["bar.sync", tab(), "0;"])

# `suffix = "PTX"` -- ptx.py:138.
def px_suffix() -> String: "PTX"

def ptx_of(+ver: U32) -> Px: Px{px_suffix(), px_prefix(), px_barrier(), px_gmax(), px_lmax(), px_smax(), ver}

# `types` / `mem_types` / `cast_types` -- ptx.py:156-161.
def types_pri(pri: U32) -> String:
  match pri:
    case 0:  "pred"
    case 1:  "s16"
    case 2:  "u16"
    case 3:  "s16"
    case 4:  "u16"
    case 5:  "s32"
    case 6:  "u32"
    case 7:  "s64"
    case 8:  "u64"
    case 12: "f16"
    case 14: "f32"
    case 15: "f64"
    case _:   ""

def w_int() -> String: types_pri(S.Dt.pri(S.int32()))
def w_float() -> String: types_pri(S.Dt.pri(S.single()))

# guard: `ptx.py:220` clears a `void` RANGE's prefix, so today no path asks, and
def types_of(+dt: S.Dt) -> String:
  match dt:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CWeakInt{}:   w_int()
        case S.CWeakFloat{}: w_float()
        case S.CVoid{}:      ""
        case _:              types_pri(pri)

def mem_types_pri(pri: U32) -> String:
  match pri:
    case 1:  "s8"
    case 2:  "u8"
    case 0:  "u8"
    case 12: "b16"
    case _:   types_pri(pri)

def mem_types_of(+dt: S.Dt) -> String:
  match dt:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CWeakInt{}:   w_int()
        case S.CWeakFloat{}: w_float()
        case S.CVoid{}:      ""
        case _:              mem_types_pri(pri)

def cast_types_pri(pri: U32) -> String:
  match pri:
    case 1: "s8"
    case 2: "u8"
    case _:  types_pri(pri)

def cast_types_of(+dt: S.Dt) -> String:
  match dt:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CWeakInt{}:   w_int()
        case S.CWeakFloat{}: w_float()
        case S.CVoid{}:      ""
        case _:              cast_types_pri(pri)

# `mem_type(x)` -- ptx.py:59: `'shared' if x.addrspace == AddrSpace.LOCAL else

def mem_type(addr: S.Addr) -> String:
  match addr:
    case S.ALocal{}: "shared"
    case _:          "global"

#   TODO(p3) ptx.py:13  render_val's DOUBLE arm -- `struct.pack("d", ...)` is 64

def hexdig() -> String: "0123456789ABCDEF"

def hex1(+x: U32) -> String:
  String.from_list([Maybe.default(&2, Char, String.get(hexdig(), U32.to_nat(U32.and(x, 15))), Char.from_u32(63))])

def hex4(+x: U32) -> String: String.concat([hex1(U32.shrn(x, 12n)), hex1(U32.shrn(x, 8n)), hex1(U32.shrn(x, 4n)), hex1(x)])

def hex8(+x: U32) -> String:
  String.concat([hex1(U32.shrn(x, 28n)), hex1(U32.shrn(x, 24n)), hex1(U32.shrn(x, 20n)), hex1(U32.shrn(x, 16n)),
    hex1(U32.shrn(x, 12n)), hex1(U32.shrn(x, 8n)), hex1(U32.shrn(x, 4n)), hex1(x)])

def f16_exp(+b: U32) -> U32: U32.and(U32.shrn(b, 23n), 255)

def f16_man(+b: U32) -> U32: U32.and(b, 8388607)

def f16_sgn(+b: U32) -> U32: U32.shrn(b, 31n)

def f16.normal(+b: U32, +e: U32) -> U32:
  U32.or(U32.or(U32.shln(f16_sgn(b), 15n), U32.shln(e, 10n)), U32.shrn(f16_man(b), 13n))
def f16.zero(+b: U32) -> U32: U32.shln(f16_sgn(b), 15n)

def f16bits(x: F32) -> U32:
  +b = F32.bits(x)
  +e = U32.sub(f16_exp(b), 112)
  Bool.pick(U32, Bool.and(U32.is_ge(e, 1), U32.is_le(e, 30)), f16.normal(b, e), f16.zero(b))

# NOTE the two numeric parameters: `x` is the FLOAT and `v` the INTEGER, and
def render_val_f(+x: F32, is_half: Bool) -> String:
  Bool.pick(String, is_half, String.concat(["0x", hex4(f16bits(x))]), String.concat(["0f", hex8(F32.bits(x))]))

def render_val_u(+v: U32, is_unsigned: Bool) -> String:
  Bool.pick(String, is_unsigned, String.concat([U32.show(v), "U"]), U32.show(v))

def render_val_s(+v: U32) -> String:
  H.i64_dec(H.i64_of_i32(v))

def render_val(is_float: Bool, is_half: Bool, is_unsigned: Bool, +x: F32, +v: U32) -> String:
  Bool.pick(String, is_float, render_val_f(x, is_half), render_val_u(v, is_unsigned))

type Dtf is Data:
  Dtf{is_bool: Bool, is_int: Bool, is_float: Bool}

def Dtf.is_bool(d: Dtf) -> Bool:
  match d:
    case Dtf{is_bool, is_int, is_float}: is_bool

def Dtf.is_int(d: Dtf) -> Bool:
  match d:
    case Dtf{is_bool, is_int, is_float}: is_int

def Dtf.is_float(d: Dtf) -> Bool:
  match d:
    case Dtf{is_bool, is_int, is_float}: is_float

def Dtf.of(+dt: S.Dt) -> Dtf: Dtf{S.Dt.is_bool(dt), S.Dt.is_int(dt), S.Dt.is_float(dt)}

# `asm_for_op` -- ptx.py:18-36. TWENTY-ONE lambdas keyed by op, so ONE def with a

def op_asm(op: O.Op, +d: String, +a: String, +b: String, +c: String, +name: String, +f: Dtf) -> List<&2, String>:
  match op:
    case O.OpsRECIP{}: [String.concat(["rcp.approx.", name, " ", d, ", ", a, ";"])]
    case O.OpsEXP2{}      : [String.concat(["ex2.approx.", name, " ", d, ", ", a, ";"])]
    case O.OpsLOG2{}      : [String.concat(["lg2.approx.", name, " ", d, ", ", a, ";"])]
    case O.OpsSIN{}       : [String.concat(["sin.approx.", name, " ", d, ", ", a, ";"])]
    case O.OpsSQRT{}      : [String.concat(["sqrt.approx.", name, " ", d, ", ", a, ";"])]
    case O.OpsTRUNC{}     : [String.concat(["cvt.rzi.", name, ".", name, " ", d, ", ", a, ";"])]
    case O.OpsSHR{}       : [String.concat(["shr.", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsSHL{}       : [String.concat(["shl.b", String.drop(name, 1n), " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsADD{}       : [String.concat([Bool.pick(String, Dtf.is_bool(f), "or.", "add."), name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsMUL{}       : [String.concat([Bool.pick(String, Dtf.is_bool(f), "and", "mul"), Bool.pick(String, Dtf.is_int(f), ".lo", ""), ".", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsXOR{}       : Bool.pick(List<&2, String>, Dtf.is_bool(f), [String.concat(["xor.pred ", d, ", ", a, ", ", b, ";"])], [String.concat(["xor.b", String.drop(name, 1n), " ", d, ", ", a, ", ", b, ";"])])
    case O.OpsAND{}       : Bool.pick(List<&2, String>, Dtf.is_bool(f), [String.concat(["and.pred ", d, ", ", a, ", ", b, ";"])], [String.concat(["and.b", String.drop(name, 1n), " ", d, ", ", a, ", ", b, ";"])])
    case O.OpsOR{}        : Bool.pick(List<&2, String>, Dtf.is_bool(f), [String.concat(["or.pred ", d, ", ", a, ", ", b, ";"])], [String.concat(["or.b", String.drop(name, 1n), " ", d, ", ", a, ", ", b, ";"])])
    case O.OpsTRUNCDIV{}      : [String.concat(["div.", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsTRUNCMOD{}      : [String.concat(["rem.", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsMAX{}       : [String.concat(["max.", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsCMPEQ{}     : [String.concat(["setp.eq.", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsCMPLT{}     : [String.concat(["setp.lt.", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsCMPNE{}     : [String.concat(["setp.", Bool.pick(String, Dtf.is_float(f), "neu", "ne"), ".", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsMULACC{}    : [String.concat([Bool.pick(String, Dtf.is_float(f), "fma.rn.", "mad.lo."), name, " ", d, ", ", a, ", ", b, ", ", c, ";"])]
    case O.OpsWHERE{}     : Bool.pick(List<&2, String>, Dtf.is_bool(f),
      [String.concat(["@", a, " mov.", name, " ", d, ", ", b, ";"]), String.concat(["@!", a, " mov.", name, " ", d, ", ", c, ";"])],
      [String.concat(["selp.", Bool.pick(String, String.eq(name, "f16"), "b16", name), " ", d, ", ", b, ", ", c, ", ", a, ";"])])
    case _: []


def supports_half() -> List<&2, O.Op>:
  [O.OpsEXP2{}, O.OpsADD{}, O.OpsMUL{}, O.OpsMAX{}, O.OpsCMPLT{}, O.OpsWHERE{}, O.OpsTRUNC{}]

def in_sh(+o: O.Op) -> Bool: List.contains(~O.Op, O.eq_op, supports_half(), o)

def asm_keys() -> List<&2, O.Op>:
  [O.OpsRECIP{}, O.OpsEXP2{}, O.OpsLOG2{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsTRUNC{}, O.OpsSHR{}, O.OpsSHL{},
   O.OpsADD{}, O.OpsMUL{}, O.OpsXOR{}, O.OpsAND{}, O.OpsOR{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsMAX{}, O.OpsCMPEQ{},
   O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsMULACC{}, O.OpsWHERE{}]

# A DROP-FILTER over `asm_for_op`'s key order. The head goes in FRONT of the
def dsh.go(+ops: List<&2, O.Op>, +acc: List<&2, O.Op>) -> List<&2, O.Op>:
  match ops:
    case Nil{}   : acc
    case o <> +t :
      +rest = dsh.go(t, acc)
      Bool.pick(List<&2, O.Op>, in_sh(o), rest, List.append(&2, O.Op, [o], rest))

def doesnt_support_half() -> List<&2, O.Op>: dsh.go(asm_keys(), Nil{})


def modifier(+fa: Dtf, +fb: Dtf, +a: S.Dt, +b: S.Dt) -> String:
  Bool.pick(String, Bool.and(Dtf.is_int(fa), Dtf.is_float(fb)), ".rzi",
    Bool.pick(String, Bool.and(Dtf.is_float(fa), Bool.or(U32.is_lt(S.Dt.itemsize(a), S.Dt.itemsize(b)),
      Bool.or(Dtf.is_int(fb), O.eq_dt(b, S.boolean())))), ".rn", ""))


def pm_n_rules() -> U32: 8

def r_pmx_n() -> String: T.rd("ptx_matcher rules", U32.show(pm_n_rules()))

# THE TABLE IS IN `.agents/slop/tables/renderer-tc_ptx-506.md` -- `ptx_matcher` (ptx.py:40-57) is EIGHT rules and every one is a graph REWRITE:
def r_rv1(+dt: S.Dt, +vt: String, flt: Bool, half_: Bool, uns: Bool, +x: F32, +v: U32) -> String:
  T.rd("render_val " ++ T.dt_name(dt) ++ " " ++ vt, render_val(flt, half_, uns, x, v))

def r_rvs() -> String:
  String.concat([r_rv1(S.half(), "0.0", True{}, True{}, False{}, 0.0, 0), r_rv1(S.half(), "1.0", True{}, True{}, False{}, 1.0, 0), r_rv1(S.half(), "-2.5", True{}, True{}, False{}, F32.neg(2.5), 0), r_rv1(S.half(), "0.3330078125", True{}, True{}, False{}, 0.3330078125, 0), r_rv1(S.single(), "0.0", True{}, False{}, False{}, 0.0, 0), r_rv1(S.single(), "1.0", True{}, False{}, False{}, 1.0, 0), r_rv1(S.single(), "-2.5", True{}, False{}, False{}, F32.neg(2.5), 0), r_rv1(S.single(), "3.5", True{}, False{}, False{}, 3.5, 0), r_rv1(S.uint32(), "0", False{}, False{}, True{}, 0.0, 0), r_rv1(S.uint32(), "7", False{}, False{}, True{}, 0.0, 7), r_rv1(S.uint32(), "4294967295", False{}, False{}, True{}, 0.0, 4294967295), r_rv1(S.uint8(), "255", False{}, False{}, True{}, 0.0, 255)])

def r_asm1(+opn: String, +op: O.Op, +dt: S.Dt, +name: String) -> String:
  T.rd("asm " ++ opn ++ " " ++ T.dt_name(dt), String.join(op_asm(op, "%d", "%a", "%b", "%c", name, Dtf.of(dt)), " ;; "))

def r_asms() -> String:
  String.concat([r_asm1("RECIP", O.OpsRECIP{}, S.single(), "s32"), r_asm1("EXP2", O.OpsEXP2{}, S.single(), "s32"), r_asm1("LOG2", O.OpsLOG2{}, S.single(), "s32"), r_asm1("SIN", O.OpsSIN{}, S.single(), "s32"), r_asm1("SQRT", O.OpsSQRT{}, S.single(), "s32"), r_asm1("TRUNC", O.OpsTRUNC{}, S.single(), "s32"), r_asm1("SHR", O.OpsSHR{}, S.single(), "s32"), r_asm1("SHL", O.OpsSHL{}, S.single(), "s32"), r_asm1("ADD", O.OpsADD{}, S.single(), "s32"), r_asm1("MUL", O.OpsMUL{}, S.single(), "s32"), r_asm1("XOR", O.OpsXOR{}, S.single(), "s32"), r_asm1("AND", O.OpsAND{}, S.single(), "s32"), r_asm1("OR", O.OpsOR{}, S.single(), "s32"), r_asm1("TRUNCDIV", O.OpsTRUNCDIV{}, S.single(), "s32"), r_asm1("TRUNCMOD", O.OpsTRUNCMOD{}, S.single(), "s32"), r_asm1("MAX", O.OpsMAX{}, S.single(), "s32"), r_asm1("CMPEQ", O.OpsCMPEQ{}, S.single(), "s32"), r_asm1("CMPLT", O.OpsCMPLT{}, S.single(), "s32"), r_asm1("CMPNE", O.OpsCMPNE{}, S.single(), "s32"), r_asm1("MULACC", O.OpsMULACC{}, S.single(), "s32"), r_asm1("RECIP", O.OpsRECIP{}, S.half(), "s32"), r_asm1("EXP2", O.OpsEXP2{}, S.half(), "s32"), r_asm1("LOG2", O.OpsLOG2{}, S.half(), "s32"), r_asm1("SIN", O.OpsSIN{}, S.half(), "s32"), r_asm1("SQRT", O.OpsSQRT{}, S.half(), "s32"), r_asm1("TRUNC", O.OpsTRUNC{}, S.half(), "s32"), r_asm1("SHR", O.OpsSHR{}, S.half(), "s32"), r_asm1("SHL", O.OpsSHL{}, S.half(), "s32"), r_asm1("ADD", O.OpsADD{}, S.half(), "s32"), r_asm1("MUL", O.OpsMUL{}, S.half(), "s32"), r_asm1("XOR", O.OpsXOR{}, S.half(), "s32"), r_asm1("AND", O.OpsAND{}, S.half(), "s32"), r_asm1("OR", O.OpsOR{}, S.half(), "s32"), r_asm1("TRUNCDIV", O.OpsTRUNCDIV{}, S.half(), "s32"), r_asm1("TRUNCMOD", O.OpsTRUNCMOD{}, S.half(), "s32"), r_asm1("MAX", O.OpsMAX{}, S.half(), "s32"), r_asm1("CMPEQ", O.OpsCMPEQ{}, S.half(), "s32"), r_asm1("CMPLT", O.OpsCMPLT{}, S.half(), "s32"), r_asm1("CMPNE", O.OpsCMPNE{}, S.half(), "s32"), r_asm1("MULACC", O.OpsMULACC{}, S.half(), "s32"), r_asm1("RECIP", O.OpsRECIP{}, S.boolean(), "s32"), r_asm1("EXP2", O.OpsEXP2{}, S.boolean(), "s32"), r_asm1("LOG2", O.OpsLOG2{}, S.boolean(), "s32"), r_asm1("SIN", O.OpsSIN{}, S.boolean(), "s32"), r_asm1("SQRT", O.OpsSQRT{}, S.boolean(), "s32"), r_asm1("TRUNC", O.OpsTRUNC{}, S.boolean(), "s32"), r_asm1("SHR", O.OpsSHR{}, S.boolean(), "s32"), r_asm1("SHL", O.OpsSHL{}, S.boolean(), "s32"), r_asm1("ADD", O.OpsADD{}, S.boolean(), "s32"), r_asm1("MUL", O.OpsMUL{}, S.boolean(), "s32"), r_asm1("XOR", O.OpsXOR{}, S.boolean(), "s32"), r_asm1("AND", O.OpsAND{}, S.boolean(), "s32"), r_asm1("OR", O.OpsOR{}, S.boolean(), "s32"), r_asm1("TRUNCDIV", O.OpsTRUNCDIV{}, S.boolean(), "s32"), r_asm1("TRUNCMOD", O.OpsTRUNCMOD{}, S.boolean(), "s32"), r_asm1("MAX", O.OpsMAX{}, S.boolean(), "s32"), r_asm1("CMPEQ", O.OpsCMPEQ{}, S.boolean(), "s32"), r_asm1("CMPLT", O.OpsCMPLT{}, S.boolean(), "s32"), r_asm1("CMPNE", O.OpsCMPNE{}, S.boolean(), "s32"), r_asm1("MULACC", O.OpsMULACC{}, S.boolean(), "s32"), r_asm1("RECIP", O.OpsRECIP{}, S.uint32(), "s32"), r_asm1("EXP2", O.OpsEXP2{}, S.uint32(), "s32"), r_asm1("LOG2", O.OpsLOG2{}, S.uint32(), "s32"), r_asm1("SIN", O.OpsSIN{}, S.uint32(), "s32"), r_asm1("SQRT", O.OpsSQRT{}, S.uint32(), "s32"), r_asm1("TRUNC", O.OpsTRUNC{}, S.uint32(), "s32"), r_asm1("SHR", O.OpsSHR{}, S.uint32(), "s32"), r_asm1("SHL", O.OpsSHL{}, S.uint32(), "s32"), r_asm1("ADD", O.OpsADD{}, S.uint32(), "s32"), r_asm1("MUL", O.OpsMUL{}, S.uint32(), "s32"), r_asm1("XOR", O.OpsXOR{}, S.uint32(), "s32"), r_asm1("AND", O.OpsAND{}, S.uint32(), "s32"), r_asm1("OR", O.OpsOR{}, S.uint32(), "s32"), r_asm1("TRUNCDIV", O.OpsTRUNCDIV{}, S.uint32(), "s32"), r_asm1("TRUNCMOD", O.OpsTRUNCMOD{}, S.uint32(), "s32"), r_asm1("MAX", O.OpsMAX{}, S.uint32(), "s32"), r_asm1("CMPEQ", O.OpsCMPEQ{}, S.uint32(), "s32"), r_asm1("CMPLT", O.OpsCMPLT{}, S.uint32(), "s32"), r_asm1("CMPNE", O.OpsCMPNE{}, S.uint32(), "s32"), r_asm1("MULACC", O.OpsMULACC{}, S.uint32(), "s32"), r_asm1("RECIP", O.OpsRECIP{}, S.int32(), "s32"), r_asm1("EXP2", O.OpsEXP2{}, S.int32(), "s32"), r_asm1("LOG2", O.OpsLOG2{}, S.int32(), "s32"), r_asm1("SIN", O.OpsSIN{}, S.int32(), "s32"), r_asm1("SQRT", O.OpsSQRT{}, S.int32(), "s32"), r_asm1("TRUNC", O.OpsTRUNC{}, S.int32(), "s32"), r_asm1("SHR", O.OpsSHR{}, S.int32(), "s32"), r_asm1("SHL", O.OpsSHL{}, S.int32(), "s32"), r_asm1("ADD", O.OpsADD{}, S.int32(), "s32"), r_asm1("MUL", O.OpsMUL{}, S.int32(), "s32"), r_asm1("XOR", O.OpsXOR{}, S.int32(), "s32"), r_asm1("AND", O.OpsAND{}, S.int32(), "s32"), r_asm1("OR", O.OpsOR{}, S.int32(), "s32"), r_asm1("TRUNCDIV", O.OpsTRUNCDIV{}, S.int32(), "s32"), r_asm1("TRUNCMOD", O.OpsTRUNCMOD{}, S.int32(), "s32"), r_asm1("MAX", O.OpsMAX{}, S.int32(), "s32"), r_asm1("CMPEQ", O.OpsCMPEQ{}, S.int32(), "s32"), r_asm1("CMPLT", O.OpsCMPLT{}, S.int32(), "s32"), r_asm1("CMPNE", O.OpsCMPNE{}, S.int32(), "s32"), r_asm1("MULACC", O.OpsMULACC{}, S.int32(), "s32")])

def r_asm2_1(+opn: String, +op: O.Op, +dt: S.Dt) -> String:
  T.rd("asm2 " ++ opn ++ " " ++ T.dt_name(dt), String.join(op_asm(op, "%d", "%a", "%b", "%c", types_of(dt), Dtf.of(dt)), " ;; "))

def r_asm2s() -> String:
  String.concat([r_asm2_1("ADD", O.OpsADD{}, S.int8()), r_asm2_1("SHL", O.OpsSHL{}, S.int8()), r_asm2_1("XOR", O.OpsXOR{}, S.int8()), r_asm2_1("MULACC", O.OpsMULACC{}, S.int8()), r_asm2_1("WHERE", O.OpsWHERE{}, S.int8()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.int8()), r_asm2_1("ADD", O.OpsADD{}, S.int16()), r_asm2_1("SHL", O.OpsSHL{}, S.int16()), r_asm2_1("XOR", O.OpsXOR{}, S.int16()), r_asm2_1("MULACC", O.OpsMULACC{}, S.int16()), r_asm2_1("WHERE", O.OpsWHERE{}, S.int16()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.int16()), r_asm2_1("ADD", O.OpsADD{}, S.int32()), r_asm2_1("SHL", O.OpsSHL{}, S.int32()), r_asm2_1("XOR", O.OpsXOR{}, S.int32()), r_asm2_1("MULACC", O.OpsMULACC{}, S.int32()), r_asm2_1("WHERE", O.OpsWHERE{}, S.int32()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.int32()), r_asm2_1("ADD", O.OpsADD{}, S.int64()), r_asm2_1("SHL", O.OpsSHL{}, S.int64()), r_asm2_1("XOR", O.OpsXOR{}, S.int64()), r_asm2_1("MULACC", O.OpsMULACC{}, S.int64()), r_asm2_1("WHERE", O.OpsWHERE{}, S.int64()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.int64()), r_asm2_1("ADD", O.OpsADD{}, S.uint8()), r_asm2_1("SHL", O.OpsSHL{}, S.uint8()), r_asm2_1("XOR", O.OpsXOR{}, S.uint8()), r_asm2_1("MULACC", O.OpsMULACC{}, S.uint8()), r_asm2_1("WHERE", O.OpsWHERE{}, S.uint8()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.uint8()), r_asm2_1("ADD", O.OpsADD{}, S.uint16()), r_asm2_1("SHL", O.OpsSHL{}, S.uint16()), r_asm2_1("XOR", O.OpsXOR{}, S.uint16()), r_asm2_1("MULACC", O.OpsMULACC{}, S.uint16()), r_asm2_1("WHERE", O.OpsWHERE{}, S.uint16()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.uint16()), r_asm2_1("ADD", O.OpsADD{}, S.uint32()), r_asm2_1("SHL", O.OpsSHL{}, S.uint32()), r_asm2_1("XOR", O.OpsXOR{}, S.uint32()), r_asm2_1("MULACC", O.OpsMULACC{}, S.uint32()), r_asm2_1("WHERE", O.OpsWHERE{}, S.uint32()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.uint32()), r_asm2_1("ADD", O.OpsADD{}, S.uint64()), r_asm2_1("SHL", O.OpsSHL{}, S.uint64()), r_asm2_1("XOR", O.OpsXOR{}, S.uint64()), r_asm2_1("MULACC", O.OpsMULACC{}, S.uint64()), r_asm2_1("WHERE", O.OpsWHERE{}, S.uint64()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.uint64()), r_asm2_1("ADD", O.OpsADD{}, S.half()), r_asm2_1("SHL", O.OpsSHL{}, S.half()), r_asm2_1("XOR", O.OpsXOR{}, S.half()), r_asm2_1("MULACC", O.OpsMULACC{}, S.half()), r_asm2_1("WHERE", O.OpsWHERE{}, S.half()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.half()), r_asm2_1("ADD", O.OpsADD{}, S.single()), r_asm2_1("SHL", O.OpsSHL{}, S.single()), r_asm2_1("XOR", O.OpsXOR{}, S.single()), r_asm2_1("MULACC", O.OpsMULACC{}, S.single()), r_asm2_1("WHERE", O.OpsWHERE{}, S.single()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.single()), r_asm2_1("ADD", O.OpsADD{}, S.double()), r_asm2_1("SHL", O.OpsSHL{}, S.double()), r_asm2_1("XOR", O.OpsXOR{}, S.double()), r_asm2_1("MULACC", O.OpsMULACC{}, S.double()), r_asm2_1("WHERE", O.OpsWHERE{}, S.double()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.double()), r_asm2_1("ADD", O.OpsADD{}, S.boolean()), r_asm2_1("SHL", O.OpsSHL{}, S.boolean()), r_asm2_1("XOR", O.OpsXOR{}, S.boolean()), r_asm2_1("MULACC", O.OpsMULACC{}, S.boolean()), r_asm2_1("WHERE", O.OpsWHERE{}, S.boolean()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.boolean())])

def r_where() -> String:
  String.concat([T.rd("asm WHERE " ++ T.dt_name(S.single()), String.join(op_asm(O.OpsWHERE{}, "%d", "%a", "%b", "%c", "f16", Dtf.of(S.single())), " ;; ")),
    T.rd("asm WHERE " ++ T.dt_name(S.boolean()), String.join(op_asm(O.OpsWHERE{}, "%d", "%a", "%b", "%c", "f16", Dtf.of(S.boolean())), " ;; ")),
    T.rd("asm WHERE b16f32", String.join(op_asm(O.OpsWHERE{}, "%d", "%a", "%b", "%c", "f32", Dtf.of(S.single())), " ;; "))])

def op_names(+ops: List<&2, O.Op>) -> String:
  match ops:
    case Nil{}   : ""
    case o <> +t : String.concat([O.Ops.name.of(o), Bool.pick(String, List.is_empty(&2, O.Op, t), "", ","), op_names(t)])

def r_sh() -> String:
  String.concat([T.rd("supports_half", op_names(supports_half())), T.rd("doesnt_support_half", op_names(doesnt_support_half()))])

def r_mod1(+a: S.Dt, +b: S.Dt) -> String:
  T.rd("modifier " ++ T.dt_name(a) ++ "," ++ T.dt_name(b), modifier(Dtf.of(a), Dtf.of(b), a, b))

def r_mods() -> String:
  String.concat([r_mod1(S.int8(), S.int8()), r_mod1(S.int8(), S.int32()), r_mod1(S.int8(), S.single()), r_mod1(S.int8(), S.half()), r_mod1(S.int8(), S.boolean()), r_mod1(S.int8(), S.double()), r_mod1(S.int16(), S.int8()), r_mod1(S.int16(), S.int32()), r_mod1(S.int16(), S.single()), r_mod1(S.int16(), S.half()), r_mod1(S.int16(), S.boolean()), r_mod1(S.int16(), S.double()), r_mod1(S.int32(), S.int8()), r_mod1(S.int32(), S.int32()), r_mod1(S.int32(), S.single()), r_mod1(S.int32(), S.half()), r_mod1(S.int32(), S.boolean()), r_mod1(S.int32(), S.double()), r_mod1(S.uint8(), S.int8()), r_mod1(S.uint8(), S.int32()), r_mod1(S.uint8(), S.single()), r_mod1(S.uint8(), S.half()), r_mod1(S.uint8(), S.boolean()), r_mod1(S.uint8(), S.double()), r_mod1(S.uint32(), S.int8()), r_mod1(S.uint32(), S.int32()), r_mod1(S.uint32(), S.single()), r_mod1(S.uint32(), S.half()), r_mod1(S.uint32(), S.boolean()), r_mod1(S.uint32(), S.double()), r_mod1(S.single(), S.int8()), r_mod1(S.single(), S.int32()), r_mod1(S.single(), S.single()), r_mod1(S.single(), S.half()), r_mod1(S.single(), S.boolean()), r_mod1(S.single(), S.double()), r_mod1(S.half(), S.int8()), r_mod1(S.half(), S.int32()), r_mod1(S.half(), S.single()), r_mod1(S.half(), S.half()), r_mod1(S.half(), S.boolean()), r_mod1(S.half(), S.double()), r_mod1(S.boolean(), S.int8()), r_mod1(S.boolean(), S.int32()), r_mod1(S.boolean(), S.single()), r_mod1(S.boolean(), S.half()), r_mod1(S.boolean(), S.boolean()), r_mod1(S.boolean(), S.double()), r_mod1(S.double(), S.int8()), r_mod1(S.double(), S.int32()), r_mod1(S.double(), S.single()), r_mod1(S.double(), S.half()), r_mod1(S.double(), S.boolean()), r_mod1(S.double(), S.double())])

def r_types1(+dt: S.Dt) -> String:
  T.rd("types " ++ T.dt_name(dt), types_of(dt))

def r_mem_types1(+dt: S.Dt) -> String:
  T.rd("mem_types " ++ T.dt_name(dt), mem_types_of(dt))

def r_cast_types1(+dt: S.Dt) -> String:
  T.rd("cast_types " ++ T.dt_name(dt), cast_types_of(dt))

def r_tabs() -> String:
  String.concat([r_types1(S.int8()), r_types1(S.int16()), r_types1(S.int32()), r_types1(S.int64()), r_types1(S.uint8()), r_types1(S.uint16()), r_types1(S.uint32()), r_types1(S.uint64()), r_types1(S.half()), r_types1(S.single()), r_types1(S.double()), r_types1(S.boolean())])

def r_mc_tabs() -> String:
  String.concat([r_mem_types1(S.int8()), r_mem_types1(S.int16()), r_mem_types1(S.int32()), r_mem_types1(S.int64()), r_mem_types1(S.uint8()), r_mem_types1(S.uint16()), r_mem_types1(S.uint32()), r_mem_types1(S.uint64()), r_mem_types1(S.half()), r_mem_types1(S.single()), r_mem_types1(S.double()), r_mem_types1(S.boolean()), r_cast_types1(S.int8()), r_cast_types1(S.int16()), r_cast_types1(S.int32()), r_cast_types1(S.int64()), r_cast_types1(S.uint8()), r_cast_types1(S.uint16()), r_cast_types1(S.uint32()), r_cast_types1(S.uint64()), r_cast_types1(S.half()), r_cast_types1(S.single()), r_cast_types1(S.double()), r_cast_types1(S.boolean())])

def ifmiss(+s: String) -> String: Bool.pick(String, String.is_empty(s), "KeyError", s)

def r_tabs_miss() -> String:
  String.concat([T.rd("types " ++ T.dt_name(S.fp8e4m3()), ifmiss(types_of(S.fp8e4m3()))), T.rd("types " ++ T.dt_name(S.bfloat16()), ifmiss(types_of(S.bfloat16())))])

def r_tabs_weak() -> String:
  String.concat([T.rd("types " ++ T.dt_name(S.void()), ifmiss(types_of(S.void()))), T.rd("types " ++ T.dt_name(S.weakint()), ifmiss(types_of(S.weakint()))),
    T.rd("types " ++ T.dt_name(S.weakfloat()), ifmiss(types_of(S.weakfloat()))), T.rd("mem_types " ++ T.dt_name(S.void()), ifmiss(mem_types_of(S.void()))),
    T.rd("mem_types " ++ T.dt_name(S.weakint()), ifmiss(mem_types_of(S.weakint()))), T.rd("mem_types " ++ T.dt_name(S.weakfloat()), ifmiss(mem_types_of(S.weakfloat()))),
    T.rd("cast_types " ++ T.dt_name(S.void()), ifmiss(cast_types_of(S.void()))), T.rd("cast_types " ++ T.dt_name(S.weakint()), ifmiss(cast_types_of(S.weakint()))),
    T.rd("cast_types " ++ T.dt_name(S.weakfloat()), ifmiss(cast_types_of(S.weakfloat())))])

def px_prefix_lines() -> U32: 4
def px_pline(+i: U32) -> String:
  match i:
    case 0: px_p0()
    case 1: px_p1()
    case 2: px_p2()
    case _:  px_p3()
def bslash() -> String: String.from_list([Char.from_u32(92)])

def btab() -> String: String.concat([bslash(), "t"])

def bnl() -> String: String.concat([bslash(), "n"])

def esc1(+c: Char) -> String:
  Bool.pick(String, U32.is_eq(Char.to_u32(c), 9), btab(),
    Bool.pick(String, U32.is_eq(Char.to_u32(c), 10), bnl(), String.from_list([c])))

def esc.go(+s: String, +acc: String) -> String:
  match s:
    case SNil{}     : acc
    case SCon{c, t} : esc.go(t, String.concat([acc, esc1(c)]))

def esc(+s: String) -> String: esc.go(s, "")

def q(+s: String) -> String: String.concat(["'", esc(s), "'"])

def r_consts() -> String:
  String.concat([T.rd("barrier", esc(px_barrier())), T.rd("suffix", px_suffix()), T.rd("global_max", T.ushow(px_gmax())), T.rd("local_max", T.ushow(px_lmax())), T.rd("shared_max", U32.show(px_smax())), T.rd("kernel_prefix.lines", U32.show(px_prefix_lines())), T.rd("kernel_prefix[0]", px_pline(0)), T.rd("kernel_prefix[1]", px_pline(1)), T.rd("kernel_prefix[2]", px_pline(2)), T.rd("kernel_prefix[3]", px_pline(3))])

# `Renderer.supported_dtypes` (__init__.py:85) is
def px_base_dtypes() -> List<&2, S.Dt>:
  [S.boolean(), S.int8(), S.int16(), S.int32(), S.int64(), S.uint8(), S.uint16(), S.uint32(),
   S.uint64(), S.half(), S.bfloat16(), S.single(), S.double()]

def sd_keep(+ver: U32, +dt: S.Dt) -> Bool:
  Bool.and(Bool.or(Bool.not(O.eq_dt(dt, S.half())), U32.is_ge(ver, 53)), Bool.not(O.eq_dt(dt, S.bfloat16())))

# A KEEP-FILTER. The recursion is called ONCE, through the `+rest` binder, and
def sd12.go(+ver: U32, +acc: List<&2, S.Dt>, +ds: List<&2, S.Dt>) -> List<&2, S.Dt>:
  match ds:
    case Nil{}   : acc
    case d <> +t :
      +rest = sd12.go(ver, acc, t)
      Bool.pick(List<&2, S.Dt>, sd_keep(ver, d), List.append(&2, S.Dt, [d], rest), rest)

def supported_dtypes(+ver: U32) -> List<&2, S.Dt>: sd12.go(ver, Nil{}, px_base_dtypes())

def str_le(a: String, b: String) -> Bool: String.is_le(a, b)

def sorted_names(+ns: List<&2, String>) -> String: String.join(List.sort(String, str_le, ns), ",")

def dt_name_list(+ds: List<&2, S.Dt>) -> List<&2, String>:
  match ds:
    case Nil{}   : Nil{}
    case d <> +t : T.dt_name(d) <> dt_name_list(t)

def sorted_dt_names(+ds: List<&2, S.Dt>) -> String:
  String.join(List.sort(String, str_le, dt_name_list(ds)), ",")

# `py=` is `DType.name` (dtype.py:120-137), not the legacy alias (dtype.py:140-142:
def r_sd(+ver: U32) -> String:
  T.rd("supported_dtypes sm_" ++ U32.show(ver), sorted_dt_names(supported_dtypes(ver)))

# dtypes.f32)]` -- ptx.py:146. The filter is on `dtype_in`, NOT `dtype_out`, so
def dsh_half.keep(+t: T.Tc) -> Bool: Bool.or(O.eq_dt(T.Tc.di(t), S.half()), O.eq_dt(T.Tc.di(t), S.single()))

def dsh_half.go(+ts: List<&2, T.Tc>, +acc: List<&2, T.Tc>) -> List<&2, T.Tc>:
  match ts:
    case Nil{}   : acc
    case t <> +r :
      +rest = dsh_half.go(r, acc)
      Bool.pick(List<&2, T.Tc>, dsh_half.keep(t), List.append(&2, T.Tc, [t], rest), rest)

def ptx_tensor_cores(+ver: U32) -> List<&2, T.Tc>: dsh_half.go(T.get_cuda(ver), Nil{})

def r_tc_arch(+ver: U32) -> String:
  T.rd("PTX tensor_cores sm_" ++ U32.show(ver), T.tc_pairs(ptx_tensor_cores(ver)))

# is this string for sm_53, sm_75 and sm_80 (dtype.py:120-137, ptx.py:230-231).
def r_ptx_sds() -> String:
  String.concat([r_sd(75), r_sd(53), r_sd(80)])

# then `dtype_in.name->dtype_out.name` (ptx.py:146, dtype.py:134 and :136).
def r_ptx_tcs() -> String:
  String.concat([r_tc_arch(75), r_tc_arch(80), r_tc_arch(89)])

def fmt_head(+cs: List<&2, Char>, +acc: List<&2, Char>) -> List<&2, Char>:
  match cs:
    case Nil{}   : acc
    case +c <> +t : Bool.pick(List<&2, Char>, U32.is_eq(Char.to_u32(c), 32), acc,
      List.concat(&2, Char, [acc, [c], fmt_head(t, acc)]))

def fmt_head_str(+line: String) -> String: String.from_list(fmt_head(String.to_list(line), Nil{}))

def fmt_wide(+line: String) -> Bool: U32.is_gt(U32.from_nat(String.length(fmt_head_str(line))), 7)

# `line.replace(" ", rep, 1)`
def fmt_rep(+cs: List<&2, Char>, +rep: String, +acc: List<&2, Char>) -> List<&2, Char>:
  match cs:
    case Nil{}   : acc
    case +c <> +t : Bool.pick(List<&2, Char>, U32.is_eq(Char.to_u32(c), 32),
      List.concat(&2, Char, [acc, String.to_list(rep), t]),
      List.concat(&2, Char, [acc, [c], fmt_rep(t, rep, acc)]))

def tab2() -> String: String.concat([tab(), tab()])

def fmt_rep_of(+line: String) -> String: Bool.pick(String, fmt_wide(line), tab(), tab2())

def fmt(+line: String) -> String:
  String.concat([tab(), String.from_list(fmt_rep(String.to_list(line), fmt_rep_of(line), Nil{}))])

# `render_wmma(ctx, wmma)` -- ptx.py:61-76. THE `mma.sync` SPELLING, and the

def dtmap_in(dt: S.Dt) -> String: Bool.pick(String, O.eq_dt(dt, S.single()), "tf32", "f16")

def dtmap_out(dt: S.Dt) -> String: Bool.pick(String, O.eq_dt(dt, S.single()), "f32", "f16")

type Wmr is Data:
  Wmr{ra: List<&2, String>, rb: List<&2, String>, rc: List<&2, String>, wa: List<&2, String>, wb: List<&2, String>, wc: List<&2, String>, ro: List<&2, String>}

def Wmr.ra(w: Wmr) -> List<&2, String>:
  match w:
    case Wmr{ra, rb, rc, wa, wb, wc, ro}: ra

def Wmr.rb(w: Wmr) -> List<&2, String>:
  match w:
    case Wmr{ra, rb, rc, wa, wb, wc, ro}: rb

def Wmr.rc(w: Wmr) -> List<&2, String>:
  match w:
    case Wmr{ra, rb, rc, wa, wb, wc, ro}: rc

def Wmr.wa(w: Wmr) -> List<&2, String>:
  match w:
    case Wmr{ra, rb, rc, wa, wb, wc, ro}: wa

def Wmr.wb(w: Wmr) -> List<&2, String>:
  match w:
    case Wmr{ra, rb, rc, wa, wb, wc, ro}: wb

def Wmr.wc(w: Wmr) -> List<&2, String>:
  match w:
    case Wmr{ra, rb, rc, wa, wb, wc, ro}: wc

def Wmr.ro(w: Wmr) -> List<&2, String>:
  match w:
    case Wmr{ra, rb, rc, wa, wb, wc, ro}: ro

def epr(+dt: S.Dt) -> U32: U32.div(4, S.Dt.itemsize(dt))

def at(+xs: List<&2, String>, +i: U32) -> String: Maybe.default(&2, String, List.get(&2, String, xs, U32.to_nat(i)), "")

# `', '.join(regs[i*e:(i+1)*e])` with `e == 2`, the only packed case. It is a
def slice2(+xs: List<&2, String>, +i: U32) -> String:
  String.join(List.take(&2, String, List.drop(&2, String, xs, U32.to_nat(U32.mul(i, 2))), 2n), ", ")

def pack_line(+one: Bool, +reg: String, +regs: List<&2, String>, +i: U32) -> String:
  Bool.pick(String, one, String.concat(["mov.b32 ", reg, ", ", at(regs, i), ";"]),
    String.concat(["mov.b32 ", reg, ", {", slice2(regs, i), "};"]))

def unpack_line(+one: Bool, +reg: String, +regs: List<&2, String>, +i: U32) -> String:
  Bool.pick(String, one, String.concat(["mov.b32 ", at(regs, i), ", ", reg, ";"]),
    String.concat(["mov.b32 {", slice2(regs, i), "}, ", reg, ";"]))

# `for i, reg in enumerate(regs)` over the PACK registers, appending in order.
def pack_all(+regs: List<&2, String>, +ws: List<&2, String>, +one: Bool, +acc: List<&2, String>) -> List<&2, String>:
  match ws:
    case Nil{}   : acc
    case w <> +t : pack_all(regs, t, one, List.append(&2, String, acc, [pack_line(one, w, regs, U32.from_nat(List.length(&2, String, acc)))]))

def unpack_all(+regs: List<&2, String>, +ws: List<&2, String>, +one: Bool, +acc: List<&2, String>) -> List<&2, String>:
  match ws:
    case Nil{}   : acc
    case w <> +t : unpack_all(regs, t, one, List.append(&2, String, acc, [unpack_line(one, w, regs, U32.from_nat(List.length(&2, String, acc)))]))

def j(+xs: List<&2, String>) -> String: String.join(xs, ", ")

def sp12() -> String: String.repeat(" ", 12n)

def mma_line(n: U32, m: U32, k: U32, +di: S.Dt, +dou: S.Dt, +w: Wmr) -> String:
  String.concat(["mma.sync.aligned.m", U32.show(m), "n", U32.show(n), "k", U32.show(k), ".row.col.",
    dtmap_out(dou), ".", dtmap_in(di), ".", dtmap_in(di), ".", dtmap_out(dou), sp12(),
    "{", j(Wmr.wc(w)), "}, {", j(Wmr.wa(w)), "}, {", j(Wmr.wb(w)), "}, {", j(Wmr.wc(w)), "};"])

def render_wmma(n: U32, m: U32, k: U32, +di: S.Dt, +dou: S.Dt, +w: Wmr) -> List<&2, String>:
  +o1 = U32.is_eq(epr(di), 1)
  +o2 = U32.is_eq(epr(dou), 1)
  List.concat(&2, String, [pack_all(Wmr.ra(w), Wmr.wa(w), o1, Nil{}), pack_all(Wmr.rb(w), Wmr.wb(w), o1, Nil{}),
    pack_all(Wmr.rc(w), Wmr.wc(w), o2, Nil{}), [mma_line(n, m, k, di, dou, w)], unpack_all(Wmr.ro(w), Wmr.wc(w), o2, Nil{})])

# `render_kernel` -- ptx.py:163-169. THE HEADER, one row per emitted line.
type Pr is Data:
  Pr{nm: String, is_glob: Bool, dt: S.Dt}

def Pr.text(p: Pr) -> String:
  match p:
    case Pr{nm, is_glob, dt}: String.concat([".param .", Bool.pick(String, is_glob, "u64", types_of(dt)), " ", nm])

# lines 0..3 -- the prefix's four lines, with `.visible .entry` taking the NAME
def rk_head(nm: String) -> List<&2, String>:
  [px_p0(), px_p1(), px_p2(), String.concat([px_p3(), " ", nm, " ("])]

def rk_param_lines(+ps: List<&2, Pr>, acc: List<&2, String>) -> List<&2, String>:
  match ps:
    case Nil{}   : acc
    case p <> +t : rk_param_lines(t, List.append(&2, String, acc, [String.concat([tab(), Pr.text(p),
      Bool.pick(String, List.is_empty(&2, Pr, t), "", ",")])]))

# `)`, `.maxntid lb`, `{`, the body, `}`
def rk_close(lb: U32, +body: List<&2, String>) -> List<&2, String>:
  List.concat(&2, String, [[")"], [String.concat([".maxntid ", U32.show(lb)])], ["{"], body, ["}"]])

def rk_lines(nm: String, lb: U32, +ps: List<&2, Pr>, +body: List<&2, String>) -> List<&2, String>:
  List.concat(&2, String, [rk_head(nm), rk_param_lines(ps, Nil{}), rk_close(lb, body)])

def w_a4() -> Wmr: Wmr{["%va0", "%va1", "%va2", "%va3"], ["%vb0", "%vb1", "%vb2", "%vb3"], ["%wc0", "%wc1"], ["%wi0_0", "%wi0_2"], ["%wi1_0", "%wi1_2"], ["%wi2_0", "%wi2_1"], ["%vo0", "%vo1"]}
def w_a1() -> Wmr: Wmr{["%va0"], ["%vb0"], ["%wc0", "%wc1"], ["%wi0_0"], ["%wi1_0"], ["%wi2_0", "%wi2_1"], ["%vo0", "%vo1"]}
def w_a2() -> Wmr: Wmr{["%va0", "%va1"], ["%vb0", "%vb1"], ["%wc0"], ["%wi0_0"], ["%wi1_0"], ["%wi2_0"], ["%vo0", "%vo1"]}
def w_a3() -> Wmr: Wmr{["%va0", "%va1"], ["%vb0", "%vb1"], ["%wc0", "%wc1"], ["%wi0_0", "%wi0_1"], ["%wi1_0", "%wi1_1"], ["%wi2_0", "%wi2_1"], ["%vo0", "%vo1"]}

def r_wm1(+nm: String, n: U32, m: U32, k: U32, +di: S.Dt, +dou: S.Dt, +w: Wmr) -> String:
  T.rd("render_wmma " ++ nm, String.join(render_wmma(n, m, k, di, dou, w), " ;; "))

def r_wms() -> String:
  String.concat([r_wm1("a4", 16, 8, 16, S.half(), S.single(), w_a4()), r_wm1("a1", 16, 8, 16, S.half(), S.single(), w_a1()), r_wm1("a2", 8, 8, 8, S.half(), S.half(), w_a2()), r_wm1("a3", 8, 8, 8, S.single(), S.single(), w_a3())])

def dtmap_name(+di: S.Dt, +dou: S.Dt) -> String:
  String.concat([dtmap_out(dou), ".", dtmap_in(di), ".", dtmap_in(di), ".", dtmap_out(dou)])

def r_dtm1(+di: S.Dt, +dou: S.Dt) -> String:
  T.rd("wmma dtmap " ++ T.dt_name(di) ++ "," ++ T.dt_name(dou), dtmap_name(di, dou))

def r_dtms() -> String:
  String.concat([r_dtm1(S.half(), S.half()), r_dtm1(S.half(), S.single()), r_dtm1(S.single(), S.half()), r_dtm1(S.single(), S.single())])

# `fmt` -- the FIVE line shapes: EVERY line gets a leading TAB, and its FIRST
def r_fmt1(+line: String) -> String:
  T.rd(String.concat(["fmt ", q(line)]), q(fmt(line)))

def r_fmts() -> String:
  String.concat([r_fmt1("mov.b32 %r0, %r1;"), r_fmt1("ret;"), r_fmt1("$LDG.E R1, [R2];"), r_fmt1("shl.b32"), r_fmt1("ret;")])

# `render_kernel` -- the header, ONE ROW PER EMITTED LINE plus a count, with the
def rk1.go(+nm: String, +ls: List<&2, String>, +i: U32, acc: String) -> String:
  match ls:
    case Nil{}   : acc
    case l <> +t : rk1.go(nm, t, U32.add(i, 1), String.concat([acc,
      T.rd(String.concat(["render_kernel ", nm, "[", U32.show(i), "]"]), esc(l))]))

def rk1(+nm: String, +ls: List<&2, String>) -> String:
  String.concat([T.rd(String.concat(["render_kernel ", nm, ".lines"]), U32.show(U32.from_nat(List.length(&2, String, ls)))),
    rk1.go(nm, ls, 0, "")])

# The TWO fixtures the oracle runs: one GLOBAL float plus one LOCAL int32 at
def k1_ps() -> List<&2, Pr>: [Pr{"data0", True{}, S.single()}, Pr{"data1", False{}, S.single()}]
def k2_ps() -> List<&2, Pr>: [Pr{"data0", True{}, S.uint32()}]

def r_rks() -> String:
  String.concat([rk1("k1", rk_lines("k1", 128, k1_ps(), ["BODY"])), rk1("k2", rk_lines("k2", 256, k2_ps(), ["BODY"]))])

def r_stage2() -> String:
  String.concat([r_pmx_n(), r_asms(), r_where(), r_asm2s(), r_sh(), r_mods(), r_rvs(), r_tabs(),
    r_tabs_miss(), r_tabs_weak(), r_mc_tabs(), r_consts(), r_ptx_sds(), r_ptx_tcs(), r_wms(), r_dtms(), r_rks(), r_fmts()])

