# gates/tc_ptx_render_census.bend -- THE GATE DRIVER for
# `tinybendygrad/renderer/tc_ptx.bend`.
#
# THE ROWS ARE `tc_ptx.bend`'s OWN `r_*` GROUP BUILDERS, and this file is the
# `main` that file never had: `bend tinybendygrad/renderer/tc_ptx.bend` answered
# "no main to run", so `tc_ptx_render_census-gate.py`'s stage2 lane measured a
# compile banner against the oracle's 344 rows. THE ROWS ARE PURE CONSUMERS: they
# call the port's defs and define nothing the port needs.

import Base
import ./../tinybendygrad/renderer/tc_ptx.bend as P
import ./../tinybendygrad/uop/ops.bend as O
import ./../tinybendygrad/LAWS/spec.bend as S
import ./../tinybendygrad/renderer/tc.bend as T

# ONE print for the whole table, so `IO.print`'s own newline is the only frame.
def hex4(+x: U32) -> String: String.concat([P.hex1(U32.shrn(x, 12n)), P.hex1(U32.shrn(x, 8n)), P.hex1(U32.shrn(x, 4n)), P.hex1(x)])
def f16_exp(+b: U32) -> U32: U32.and(U32.shrn(b, 23n), 255)
def f16bits(x: F32) -> U32:
  +b = F32.bits(x)
  +e = U32.sub(f16_exp(b), 112)
  Bool.pick(U32, Bool.and(U32.is_ge(e, 1), U32.is_le(e, 30)), P.f16.normal(b, e), P.f16.zero(b))
def render_val_f(+x: F32, is_half: Bool) -> String:
  Bool.pick(String, is_half, String.concat(["0x", hex4(f16bits(x))]), String.concat(["0f", P.hex8(F32.bits(x))]))
def render_val_u(+v: U32, is_unsigned: Bool) -> String:
  Bool.pick(String, is_unsigned, String.concat([U32.show(v), "U"]), U32.show(v))
def render_val(is_float: Bool, is_half: Bool, is_unsigned: Bool, +x: F32, +v: U32) -> String:
  Bool.pick(String, is_float, render_val_f(x, is_half), render_val_u(v, is_unsigned))
def op_asm(op: O.Op, +d: String, +a: String, +b: String, +c: String, +name: String, +f: P.Dtf) -> List<&2, String>:
  match op:
    case O.OpsRECIP{}: [String.concat(["rcp.approx.", name, " ", d, ", ", a, ";"])]
    case O.OpsEXP2{}      : [String.concat(["ex2.approx.", name, " ", d, ", ", a, ";"])]
    case O.OpsLOG2{}      : [String.concat(["lg2.approx.", name, " ", d, ", ", a, ";"])]
    case O.OpsSIN{}       : [String.concat(["sin.approx.", name, " ", d, ", ", a, ";"])]
    case O.OpsSQRT{}      : [String.concat(["sqrt.approx.", name, " ", d, ", ", a, ";"])]
    case O.OpsTRUNC{}     : [String.concat(["cvt.rzi.", name, ".", name, " ", d, ", ", a, ";"])]
    case O.OpsSHR{}       : [String.concat(["shr.", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsSHL{}       : [String.concat(["shl.b", String.drop(name, 1n), " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsADD{}       : [String.concat([Bool.pick(String, P.Dtf.is_bool(f), "or.", "add."), name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsMUL{}       : [String.concat([Bool.pick(String, P.Dtf.is_bool(f), "and", "mul"), Bool.pick(String, P.Dtf.is_int(f), ".lo", ""), ".", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsXOR{}       : Bool.pick(List<&2, String>, P.Dtf.is_bool(f), [String.concat(["xor.pred ", d, ", ", a, ", ", b, ";"])], [String.concat(["xor.b", String.drop(name, 1n), " ", d, ", ", a, ", ", b, ";"])])
    case O.OpsAND{}       : Bool.pick(List<&2, String>, P.Dtf.is_bool(f), [String.concat(["and.pred ", d, ", ", a, ", ", b, ";"])], [String.concat(["and.b", String.drop(name, 1n), " ", d, ", ", a, ", ", b, ";"])])
    case O.OpsOR{}        : Bool.pick(List<&2, String>, P.Dtf.is_bool(f), [String.concat(["or.pred ", d, ", ", a, ", ", b, ";"])], [String.concat(["or.b", String.drop(name, 1n), " ", d, ", ", a, ", ", b, ";"])])
    case O.OpsTRUNCDIV{}      : [String.concat(["div.", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsTRUNCMOD{}      : [String.concat(["rem.", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsMAX{}       : [String.concat(["max.", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsCMPEQ{}     : [String.concat(["setp.eq.", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsCMPLT{}     : [String.concat(["setp.lt.", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsCMPNE{}     : [String.concat(["setp.", Bool.pick(String, P.Dtf.is_float(f), "neu", "ne"), ".", name, " ", d, ", ", a, ", ", b, ";"])]
    case O.OpsMULACC{}    : [String.concat([Bool.pick(String, P.Dtf.is_float(f), "fma.rn.", "mad.lo."), name, " ", d, ", ", a, ", ", b, ", ", c, ";"])]
    case O.OpsWHERE{}     : Bool.pick(List<&2, String>, P.Dtf.is_bool(f),
      [String.concat(["@", a, " mov.", name, " ", d, ", ", b, ";"]), String.concat(["@!", a, " mov.", name, " ", d, ", ", c, ";"])],
      [String.concat(["selp.", Bool.pick(String, String.eq(name, "f16"), "b16", name), " ", d, ", ", b, ", ", c, ", ", a, ";"])])
    case _: []
def asm_keys() -> List<&2, O.Op>:
  [O.OpsRECIP{}, O.OpsEXP2{}, O.OpsLOG2{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsTRUNC{}, O.OpsSHR{}, O.OpsSHL{},
   O.OpsADD{}, O.OpsMUL{}, O.OpsXOR{}, O.OpsAND{}, O.OpsOR{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsMAX{}, O.OpsCMPEQ{},
   O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsMULACC{}, O.OpsWHERE{}]
def doesnt_support_half() -> List<&2, O.Op>: P.dsh.go(asm_keys(), Nil{})
def modifier(+fa: P.Dtf, +fb: P.Dtf, +a: S.Dt, +b: S.Dt) -> String:
  Bool.pick(String, Bool.and(P.Dtf.is_int(fa), P.Dtf.is_float(fb)), ".rzi",
    Bool.pick(String, Bool.and(P.Dtf.is_float(fa), Bool.or(U32.is_lt(S.Dt.itemsize(a), S.Dt.itemsize(b)),
      Bool.or(P.Dtf.is_int(fb), O.eq_dt(b, S.boolean())))), ".rn", ""))
def pm_n_rules() -> U32: 8
def r_pmx_n() -> String: T.rd("ptx_matcher rules", U32.show(pm_n_rules()))
def r_rv1(+dt: S.Dt, +vt: String, flt: Bool, half_: Bool, uns: Bool, +x: F32, +v: U32) -> String:
  T.rd("render_val " ++ T.dt_name(dt) ++ " " ++ vt, render_val(flt, half_, uns, x, v))
def r_rvs() -> String:
  String.concat([r_rv1(S.half(), "0.0", True{}, True{}, False{}, 0.0, 0), r_rv1(S.half(), "1.0", True{}, True{}, False{}, 1.0, 0), r_rv1(S.half(), "-2.5", True{}, True{}, False{}, F32.neg(2.5), 0), r_rv1(S.half(), "0.3330078125", True{}, True{}, False{}, 0.3330078125, 0), r_rv1(S.single(), "0.0", True{}, False{}, False{}, 0.0, 0), r_rv1(S.single(), "1.0", True{}, False{}, False{}, 1.0, 0), r_rv1(S.single(), "-2.5", True{}, False{}, False{}, F32.neg(2.5), 0), r_rv1(S.single(), "3.5", True{}, False{}, False{}, 3.5, 0), r_rv1(S.uint32(), "0", False{}, False{}, True{}, 0.0, 0), r_rv1(S.uint32(), "7", False{}, False{}, True{}, 0.0, 7), r_rv1(S.uint32(), "4294967295", False{}, False{}, True{}, 0.0, 4294967295), r_rv1(S.uint8(), "255", False{}, False{}, True{}, 0.0, 255)])
def r_asm1(+opn: String, +op: O.Op, +dt: S.Dt, +name: String) -> String:
  T.rd("asm " ++ opn ++ " " ++ T.dt_name(dt), String.join(op_asm(op, "%d", "%a", "%b", "%c", name, P.Dtf.of(dt)), " ;; "))
def r_asms() -> String:
  String.concat([r_asm1("RECIP", O.OpsRECIP{}, S.single(), "s32"), r_asm1("EXP2", O.OpsEXP2{}, S.single(), "s32"), r_asm1("LOG2", O.OpsLOG2{}, S.single(), "s32"), r_asm1("SIN", O.OpsSIN{}, S.single(), "s32"), r_asm1("SQRT", O.OpsSQRT{}, S.single(), "s32"), r_asm1("TRUNC", O.OpsTRUNC{}, S.single(), "s32"), r_asm1("SHR", O.OpsSHR{}, S.single(), "s32"), r_asm1("SHL", O.OpsSHL{}, S.single(), "s32"), r_asm1("ADD", O.OpsADD{}, S.single(), "s32"), r_asm1("MUL", O.OpsMUL{}, S.single(), "s32"), r_asm1("XOR", O.OpsXOR{}, S.single(), "s32"), r_asm1("AND", O.OpsAND{}, S.single(), "s32"), r_asm1("OR", O.OpsOR{}, S.single(), "s32"), r_asm1("TRUNCDIV", O.OpsTRUNCDIV{}, S.single(), "s32"), r_asm1("TRUNCMOD", O.OpsTRUNCMOD{}, S.single(), "s32"), r_asm1("MAX", O.OpsMAX{}, S.single(), "s32"), r_asm1("CMPEQ", O.OpsCMPEQ{}, S.single(), "s32"), r_asm1("CMPLT", O.OpsCMPLT{}, S.single(), "s32"), r_asm1("CMPNE", O.OpsCMPNE{}, S.single(), "s32"), r_asm1("MULACC", O.OpsMULACC{}, S.single(), "s32"), r_asm1("RECIP", O.OpsRECIP{}, S.half(), "s32"), r_asm1("EXP2", O.OpsEXP2{}, S.half(), "s32"), r_asm1("LOG2", O.OpsLOG2{}, S.half(), "s32"), r_asm1("SIN", O.OpsSIN{}, S.half(), "s32"), r_asm1("SQRT", O.OpsSQRT{}, S.half(), "s32"), r_asm1("TRUNC", O.OpsTRUNC{}, S.half(), "s32"), r_asm1("SHR", O.OpsSHR{}, S.half(), "s32"), r_asm1("SHL", O.OpsSHL{}, S.half(), "s32"), r_asm1("ADD", O.OpsADD{}, S.half(), "s32"), r_asm1("MUL", O.OpsMUL{}, S.half(), "s32"), r_asm1("XOR", O.OpsXOR{}, S.half(), "s32"), r_asm1("AND", O.OpsAND{}, S.half(), "s32"), r_asm1("OR", O.OpsOR{}, S.half(), "s32"), r_asm1("TRUNCDIV", O.OpsTRUNCDIV{}, S.half(), "s32"), r_asm1("TRUNCMOD", O.OpsTRUNCMOD{}, S.half(), "s32"), r_asm1("MAX", O.OpsMAX{}, S.half(), "s32"), r_asm1("CMPEQ", O.OpsCMPEQ{}, S.half(), "s32"), r_asm1("CMPLT", O.OpsCMPLT{}, S.half(), "s32"), r_asm1("CMPNE", O.OpsCMPNE{}, S.half(), "s32"), r_asm1("MULACC", O.OpsMULACC{}, S.half(), "s32"), r_asm1("RECIP", O.OpsRECIP{}, S.boolean(), "s32"), r_asm1("EXP2", O.OpsEXP2{}, S.boolean(), "s32"), r_asm1("LOG2", O.OpsLOG2{}, S.boolean(), "s32"), r_asm1("SIN", O.OpsSIN{}, S.boolean(), "s32"), r_asm1("SQRT", O.OpsSQRT{}, S.boolean(), "s32"), r_asm1("TRUNC", O.OpsTRUNC{}, S.boolean(), "s32"), r_asm1("SHR", O.OpsSHR{}, S.boolean(), "s32"), r_asm1("SHL", O.OpsSHL{}, S.boolean(), "s32"), r_asm1("ADD", O.OpsADD{}, S.boolean(), "s32"), r_asm1("MUL", O.OpsMUL{}, S.boolean(), "s32"), r_asm1("XOR", O.OpsXOR{}, S.boolean(), "s32"), r_asm1("AND", O.OpsAND{}, S.boolean(), "s32"), r_asm1("OR", O.OpsOR{}, S.boolean(), "s32"), r_asm1("TRUNCDIV", O.OpsTRUNCDIV{}, S.boolean(), "s32"), r_asm1("TRUNCMOD", O.OpsTRUNCMOD{}, S.boolean(), "s32"), r_asm1("MAX", O.OpsMAX{}, S.boolean(), "s32"), r_asm1("CMPEQ", O.OpsCMPEQ{}, S.boolean(), "s32"), r_asm1("CMPLT", O.OpsCMPLT{}, S.boolean(), "s32"), r_asm1("CMPNE", O.OpsCMPNE{}, S.boolean(), "s32"), r_asm1("MULACC", O.OpsMULACC{}, S.boolean(), "s32"), r_asm1("RECIP", O.OpsRECIP{}, S.uint32(), "s32"), r_asm1("EXP2", O.OpsEXP2{}, S.uint32(), "s32"), r_asm1("LOG2", O.OpsLOG2{}, S.uint32(), "s32"), r_asm1("SIN", O.OpsSIN{}, S.uint32(), "s32"), r_asm1("SQRT", O.OpsSQRT{}, S.uint32(), "s32"), r_asm1("TRUNC", O.OpsTRUNC{}, S.uint32(), "s32"), r_asm1("SHR", O.OpsSHR{}, S.uint32(), "s32"), r_asm1("SHL", O.OpsSHL{}, S.uint32(), "s32"), r_asm1("ADD", O.OpsADD{}, S.uint32(), "s32"), r_asm1("MUL", O.OpsMUL{}, S.uint32(), "s32"), r_asm1("XOR", O.OpsXOR{}, S.uint32(), "s32"), r_asm1("AND", O.OpsAND{}, S.uint32(), "s32"), r_asm1("OR", O.OpsOR{}, S.uint32(), "s32"), r_asm1("TRUNCDIV", O.OpsTRUNCDIV{}, S.uint32(), "s32"), r_asm1("TRUNCMOD", O.OpsTRUNCMOD{}, S.uint32(), "s32"), r_asm1("MAX", O.OpsMAX{}, S.uint32(), "s32"), r_asm1("CMPEQ", O.OpsCMPEQ{}, S.uint32(), "s32"), r_asm1("CMPLT", O.OpsCMPLT{}, S.uint32(), "s32"), r_asm1("CMPNE", O.OpsCMPNE{}, S.uint32(), "s32"), r_asm1("MULACC", O.OpsMULACC{}, S.uint32(), "s32"), r_asm1("RECIP", O.OpsRECIP{}, S.int32(), "s32"), r_asm1("EXP2", O.OpsEXP2{}, S.int32(), "s32"), r_asm1("LOG2", O.OpsLOG2{}, S.int32(), "s32"), r_asm1("SIN", O.OpsSIN{}, S.int32(), "s32"), r_asm1("SQRT", O.OpsSQRT{}, S.int32(), "s32"), r_asm1("TRUNC", O.OpsTRUNC{}, S.int32(), "s32"), r_asm1("SHR", O.OpsSHR{}, S.int32(), "s32"), r_asm1("SHL", O.OpsSHL{}, S.int32(), "s32"), r_asm1("ADD", O.OpsADD{}, S.int32(), "s32"), r_asm1("MUL", O.OpsMUL{}, S.int32(), "s32"), r_asm1("XOR", O.OpsXOR{}, S.int32(), "s32"), r_asm1("AND", O.OpsAND{}, S.int32(), "s32"), r_asm1("OR", O.OpsOR{}, S.int32(), "s32"), r_asm1("TRUNCDIV", O.OpsTRUNCDIV{}, S.int32(), "s32"), r_asm1("TRUNCMOD", O.OpsTRUNCMOD{}, S.int32(), "s32"), r_asm1("MAX", O.OpsMAX{}, S.int32(), "s32"), r_asm1("CMPEQ", O.OpsCMPEQ{}, S.int32(), "s32"), r_asm1("CMPLT", O.OpsCMPLT{}, S.int32(), "s32"), r_asm1("CMPNE", O.OpsCMPNE{}, S.int32(), "s32"), r_asm1("MULACC", O.OpsMULACC{}, S.int32(), "s32")])
def r_asm2_1(+opn: String, +op: O.Op, +dt: S.Dt) -> String:
  T.rd("asm2 " ++ opn ++ " " ++ T.dt_name(dt), String.join(op_asm(op, "%d", "%a", "%b", "%c", P.types_of(dt), P.Dtf.of(dt)), " ;; "))
def r_asm2s() -> String:
  String.concat([r_asm2_1("ADD", O.OpsADD{}, S.int8()), r_asm2_1("SHL", O.OpsSHL{}, S.int8()), r_asm2_1("XOR", O.OpsXOR{}, S.int8()), r_asm2_1("MULACC", O.OpsMULACC{}, S.int8()), r_asm2_1("WHERE", O.OpsWHERE{}, S.int8()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.int8()), r_asm2_1("ADD", O.OpsADD{}, S.int16()), r_asm2_1("SHL", O.OpsSHL{}, S.int16()), r_asm2_1("XOR", O.OpsXOR{}, S.int16()), r_asm2_1("MULACC", O.OpsMULACC{}, S.int16()), r_asm2_1("WHERE", O.OpsWHERE{}, S.int16()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.int16()), r_asm2_1("ADD", O.OpsADD{}, S.int32()), r_asm2_1("SHL", O.OpsSHL{}, S.int32()), r_asm2_1("XOR", O.OpsXOR{}, S.int32()), r_asm2_1("MULACC", O.OpsMULACC{}, S.int32()), r_asm2_1("WHERE", O.OpsWHERE{}, S.int32()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.int32()), r_asm2_1("ADD", O.OpsADD{}, S.int64()), r_asm2_1("SHL", O.OpsSHL{}, S.int64()), r_asm2_1("XOR", O.OpsXOR{}, S.int64()), r_asm2_1("MULACC", O.OpsMULACC{}, S.int64()), r_asm2_1("WHERE", O.OpsWHERE{}, S.int64()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.int64()), r_asm2_1("ADD", O.OpsADD{}, S.uint8()), r_asm2_1("SHL", O.OpsSHL{}, S.uint8()), r_asm2_1("XOR", O.OpsXOR{}, S.uint8()), r_asm2_1("MULACC", O.OpsMULACC{}, S.uint8()), r_asm2_1("WHERE", O.OpsWHERE{}, S.uint8()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.uint8()), r_asm2_1("ADD", O.OpsADD{}, S.uint16()), r_asm2_1("SHL", O.OpsSHL{}, S.uint16()), r_asm2_1("XOR", O.OpsXOR{}, S.uint16()), r_asm2_1("MULACC", O.OpsMULACC{}, S.uint16()), r_asm2_1("WHERE", O.OpsWHERE{}, S.uint16()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.uint16()), r_asm2_1("ADD", O.OpsADD{}, S.uint32()), r_asm2_1("SHL", O.OpsSHL{}, S.uint32()), r_asm2_1("XOR", O.OpsXOR{}, S.uint32()), r_asm2_1("MULACC", O.OpsMULACC{}, S.uint32()), r_asm2_1("WHERE", O.OpsWHERE{}, S.uint32()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.uint32()), r_asm2_1("ADD", O.OpsADD{}, S.uint64()), r_asm2_1("SHL", O.OpsSHL{}, S.uint64()), r_asm2_1("XOR", O.OpsXOR{}, S.uint64()), r_asm2_1("MULACC", O.OpsMULACC{}, S.uint64()), r_asm2_1("WHERE", O.OpsWHERE{}, S.uint64()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.uint64()), r_asm2_1("ADD", O.OpsADD{}, S.half()), r_asm2_1("SHL", O.OpsSHL{}, S.half()), r_asm2_1("XOR", O.OpsXOR{}, S.half()), r_asm2_1("MULACC", O.OpsMULACC{}, S.half()), r_asm2_1("WHERE", O.OpsWHERE{}, S.half()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.half()), r_asm2_1("ADD", O.OpsADD{}, S.single()), r_asm2_1("SHL", O.OpsSHL{}, S.single()), r_asm2_1("XOR", O.OpsXOR{}, S.single()), r_asm2_1("MULACC", O.OpsMULACC{}, S.single()), r_asm2_1("WHERE", O.OpsWHERE{}, S.single()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.single()), r_asm2_1("ADD", O.OpsADD{}, S.double()), r_asm2_1("SHL", O.OpsSHL{}, S.double()), r_asm2_1("XOR", O.OpsXOR{}, S.double()), r_asm2_1("MULACC", O.OpsMULACC{}, S.double()), r_asm2_1("WHERE", O.OpsWHERE{}, S.double()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.double()), r_asm2_1("ADD", O.OpsADD{}, S.boolean()), r_asm2_1("SHL", O.OpsSHL{}, S.boolean()), r_asm2_1("XOR", O.OpsXOR{}, S.boolean()), r_asm2_1("MULACC", O.OpsMULACC{}, S.boolean()), r_asm2_1("WHERE", O.OpsWHERE{}, S.boolean()), r_asm2_1("TRUNC", O.OpsTRUNC{}, S.boolean())])
def r_where() -> String:
  String.concat([T.rd("asm WHERE " ++ T.dt_name(S.single()), String.join(op_asm(O.OpsWHERE{}, "%d", "%a", "%b", "%c", "f16", P.Dtf.of(S.single())), " ;; ")),
    T.rd("asm WHERE " ++ T.dt_name(S.boolean()), String.join(op_asm(O.OpsWHERE{}, "%d", "%a", "%b", "%c", "f16", P.Dtf.of(S.boolean())), " ;; ")),
    T.rd("asm WHERE b16f32", String.join(op_asm(O.OpsWHERE{}, "%d", "%a", "%b", "%c", "f32", P.Dtf.of(S.single())), " ;; "))])
def op_names(+ops: List<&2, O.Op>) -> String:
  match ops:
    case Nil{}   : ""
    case o <> +t : String.concat([O.Ops.name.of(o), Bool.pick(String, List.is_empty(&2, O.Op, t), "", ","), op_names(t)])
def r_sh() -> String:
  String.concat([T.rd("supports_half", op_names(P.supports_half())), T.rd("doesnt_support_half", op_names(doesnt_support_half()))])
def r_mod1(+a: S.Dt, +b: S.Dt) -> String:
  T.rd("modifier " ++ T.dt_name(a) ++ "," ++ T.dt_name(b), modifier(P.Dtf.of(a), P.Dtf.of(b), a, b))
def r_mods() -> String:
  String.concat([r_mod1(S.int8(), S.int8()), r_mod1(S.int8(), S.int32()), r_mod1(S.int8(), S.single()), r_mod1(S.int8(), S.half()), r_mod1(S.int8(), S.boolean()), r_mod1(S.int8(), S.double()), r_mod1(S.int16(), S.int8()), r_mod1(S.int16(), S.int32()), r_mod1(S.int16(), S.single()), r_mod1(S.int16(), S.half()), r_mod1(S.int16(), S.boolean()), r_mod1(S.int16(), S.double()), r_mod1(S.int32(), S.int8()), r_mod1(S.int32(), S.int32()), r_mod1(S.int32(), S.single()), r_mod1(S.int32(), S.half()), r_mod1(S.int32(), S.boolean()), r_mod1(S.int32(), S.double()), r_mod1(S.uint8(), S.int8()), r_mod1(S.uint8(), S.int32()), r_mod1(S.uint8(), S.single()), r_mod1(S.uint8(), S.half()), r_mod1(S.uint8(), S.boolean()), r_mod1(S.uint8(), S.double()), r_mod1(S.uint32(), S.int8()), r_mod1(S.uint32(), S.int32()), r_mod1(S.uint32(), S.single()), r_mod1(S.uint32(), S.half()), r_mod1(S.uint32(), S.boolean()), r_mod1(S.uint32(), S.double()), r_mod1(S.single(), S.int8()), r_mod1(S.single(), S.int32()), r_mod1(S.single(), S.single()), r_mod1(S.single(), S.half()), r_mod1(S.single(), S.boolean()), r_mod1(S.single(), S.double()), r_mod1(S.half(), S.int8()), r_mod1(S.half(), S.int32()), r_mod1(S.half(), S.single()), r_mod1(S.half(), S.half()), r_mod1(S.half(), S.boolean()), r_mod1(S.half(), S.double()), r_mod1(S.boolean(), S.int8()), r_mod1(S.boolean(), S.int32()), r_mod1(S.boolean(), S.single()), r_mod1(S.boolean(), S.half()), r_mod1(S.boolean(), S.boolean()), r_mod1(S.boolean(), S.double()), r_mod1(S.double(), S.int8()), r_mod1(S.double(), S.int32()), r_mod1(S.double(), S.single()), r_mod1(S.double(), S.half()), r_mod1(S.double(), S.boolean()), r_mod1(S.double(), S.double())])
def px_prefix_lines() -> U32: 4
def r_consts() -> String:
  String.concat([T.rd("barrier", P.esc(P.px_barrier())), T.rd("suffix", P.px_suffix()), T.rd("global_max", T.ushow(P.px_gmax())), T.rd("local_max", T.ushow(P.px_lmax())), T.rd("shared_max", U32.show(P.px_smax())), T.rd("kernel_prefix.lines", U32.show(px_prefix_lines())), T.rd("kernel_prefix[0]", P.px_pline(0)), T.rd("kernel_prefix[1]", P.px_pline(1)), T.rd("kernel_prefix[2]", P.px_pline(2)), T.rd("kernel_prefix[3]", P.px_pline(3))])
def dt_name_list(+ds: List<&2, S.Dt>) -> List<&2, String>:
  match ds:
    case Nil{}   : Nil{}
    case d <> +t : T.dt_name(d) <> dt_name_list(t)
def sorted_dt_names(+ds: List<&2, S.Dt>) -> String:
  String.join(List.sort(String, P.str_le, dt_name_list(ds)), ",")
def r_sd(+ver: U32) -> String:
  T.rd("supported_dtypes sm_" ++ U32.show(ver), sorted_dt_names(P.supported_dtypes(ver)))
def ptx_tensor_cores(+ver: U32) -> List<&2, T.Tc>: P.dsh_half.go(T.get_cuda(ver), Nil{})
def r_tc_arch(+ver: U32) -> String:
  T.rd("PTX tensor_cores sm_" ++ U32.show(ver), T.tc_pairs(ptx_tensor_cores(ver)))
def r_ptx_sds() -> String:
  String.concat([r_sd(75), r_sd(53), r_sd(80)])
def r_ptx_tcs() -> String:
  String.concat([r_tc_arch(75), r_tc_arch(80), r_tc_arch(89)])
def dtmap_in(dt: S.Dt) -> String: Bool.pick(String, O.eq_dt(dt, S.single()), "tf32", "f16")
def dtmap_out(dt: S.Dt) -> String: Bool.pick(String, O.eq_dt(dt, S.single()), "f32", "f16")
def epr(+dt: S.Dt) -> U32: U32.div(4, S.Dt.itemsize(dt))
def slice2(+xs: List<&2, String>, +i: U32) -> String:
  String.join(List.take(&2, String, List.drop(&2, String, xs, U32.to_nat(U32.mul(i, 2))), 2n), ", ")
def pack_line(+one: Bool, +reg: String, +regs: List<&2, String>, +i: U32) -> String:
  Bool.pick(String, one, String.concat(["mov.b32 ", reg, ", ", P.at(regs, i), ";"]),
    String.concat(["mov.b32 ", reg, ", {", slice2(regs, i), "};"]))
def unpack_line(+one: Bool, +reg: String, +regs: List<&2, String>, +i: U32) -> String:
  Bool.pick(String, one, String.concat(["mov.b32 ", P.at(regs, i), ", ", reg, ";"]),
    String.concat(["mov.b32 {", slice2(regs, i), "}, ", reg, ";"]))
def pack_all(+regs: List<&2, String>, +ws: List<&2, String>, +one: Bool, +acc: List<&2, String>) -> List<&2, String>:
  match ws:
    case Nil{}   : acc
    case w <> +t : pack_all(regs, t, one, List.append(&2, String, acc, [pack_line(one, w, regs, U32.from_nat(List.length(&2, String, acc)))]))
def unpack_all(+regs: List<&2, String>, +ws: List<&2, String>, +one: Bool, +acc: List<&2, String>) -> List<&2, String>:
  match ws:
    case Nil{}   : acc
    case w <> +t : unpack_all(regs, t, one, List.append(&2, String, acc, [unpack_line(one, w, regs, U32.from_nat(List.length(&2, String, acc)))]))
def sp12() -> String: String.repeat(" ", 12n)
def mma_line(n: U32, m: U32, k: U32, +di: S.Dt, +dou: S.Dt, +w: P.Wmr) -> String:
  P.Wmr{_, _, _, wa, wb, wc, _} = w
  String.concat(["mma.sync.aligned.m", U32.show(m), "n", U32.show(n), "k", U32.show(k), ".row.col.",
    dtmap_out(dou), ".", dtmap_in(di), ".", dtmap_in(di), ".", dtmap_out(dou), sp12(),
    "{", P.j(wc), "}, {", P.j(wa), "}, {", P.j(wb), "}, {", P.j(wc), "};"])
def render_wmma(n: U32, m: U32, k: U32, +di: S.Dt, +dou: S.Dt, +w: P.Wmr) -> List<&2, String>:
  P.Wmr{ra, rb, rc, wa, wb, wc, ro} = w
  +o1 = U32.is_eq(epr(di), 1)
  +o2 = U32.is_eq(epr(dou), 1)
  List.concat(&2, String, [pack_all(ra, wa, o1, Nil{}), pack_all(rb, wb, o1, Nil{}),
    pack_all(rc, wc, o2, Nil{}), [mma_line(n, m, k, di, dou, w)], unpack_all(ro, wc, o2, Nil{})])
def rk_head(nm: String) -> List<&2, String>:
  [P.px_p0(), P.px_p1(), P.px_p2(), String.concat([P.px_p3(), " ", nm, " ("])]
def rk_param_lines(+ps: List<&2, P.Pr>, acc: List<&2, String>) -> List<&2, String>:
  match ps:
    case Nil{}   : acc
    case p <> +t : rk_param_lines(t, List.append(&2, String, acc, [String.concat([P.tab(), P.Pr.text(p),
      Bool.pick(String, List.is_empty(&2, P.Pr, t), "", ",")])]))
def rk_close(lb: U32, +body: List<&2, String>) -> List<&2, String>:
  List.concat(&2, String, [[")"], [String.concat([".maxntid ", U32.show(lb)])], ["{"], body, ["}"]])
def rk_lines(nm: String, lb: U32, +ps: List<&2, P.Pr>, +body: List<&2, String>) -> List<&2, String>:
  List.concat(&2, String, [rk_head(nm), rk_param_lines(ps, Nil{}), rk_close(lb, body)])
def w_a4() -> P.Wmr: P.Wmr{["%va0", "%va1", "%va2", "%va3"], ["%vb0", "%vb1", "%vb2", "%vb3"], ["%wc0", "%wc1"], ["%wi0_0", "%wi0_2"], ["%wi1_0", "%wi1_2"], ["%wi2_0", "%wi2_1"], ["%vo0", "%vo1"]}
def w_a1() -> P.Wmr: P.Wmr{["%va0"], ["%vb0"], ["%wc0", "%wc1"], ["%wi0_0"], ["%wi1_0"], ["%wi2_0", "%wi2_1"], ["%vo0", "%vo1"]}
def w_a2() -> P.Wmr: P.Wmr{["%va0", "%va1"], ["%vb0", "%vb1"], ["%wc0"], ["%wi0_0"], ["%wi1_0"], ["%wi2_0"], ["%vo0", "%vo1"]}
def w_a3() -> P.Wmr: P.Wmr{["%va0", "%va1"], ["%vb0", "%vb1"], ["%wc0", "%wc1"], ["%wi0_0", "%wi0_1"], ["%wi1_0", "%wi1_1"], ["%wi2_0", "%wi2_1"], ["%vo0", "%vo1"]}
def r_wm1(+nm: String, n: U32, m: U32, k: U32, +di: S.Dt, +dou: S.Dt, +w: P.Wmr) -> String:
  T.rd("render_wmma " ++ nm, String.join(render_wmma(n, m, k, di, dou, w), " ;; "))
def r_wms() -> String:
  String.concat([r_wm1("a4", 16, 8, 16, S.half(), S.single(), w_a4()), r_wm1("a1", 16, 8, 16, S.half(), S.single(), w_a1()), r_wm1("a2", 8, 8, 8, S.half(), S.half(), w_a2()), r_wm1("a3", 8, 8, 8, S.single(), S.single(), w_a3())])
def dtmap_name(+di: S.Dt, +dou: S.Dt) -> String:
  String.concat([dtmap_out(dou), ".", dtmap_in(di), ".", dtmap_in(di), ".", dtmap_out(dou)])
def r_dtm1(+di: S.Dt, +dou: S.Dt) -> String:
  T.rd("wmma dtmap " ++ T.dt_name(di) ++ "," ++ T.dt_name(dou), dtmap_name(di, dou))
def r_dtms() -> String:
  String.concat([r_dtm1(S.half(), S.half()), r_dtm1(S.half(), S.single()), r_dtm1(S.single(), S.half()), r_dtm1(S.single(), S.single())])
def r_fmt1(+line: String) -> String:
  T.rd(String.concat(["fmt ", P.q(line)]), P.q(P.fmt(line)))
def r_fmts() -> String:
  String.concat([r_fmt1("mov.b32 %r0, %r1;"), r_fmt1("ret;"), r_fmt1("$LDG.E R1, [R2];"), r_fmt1("shl.b32"), r_fmt1("ret;")])
def k1_ps() -> List<&2, P.Pr>: [P.Pr{"data0", True{}, S.single()}, P.Pr{"data1", False{}, S.single()}]
def k2_ps() -> List<&2, P.Pr>: [P.Pr{"data0", True{}, S.uint32()}]
def r_rks() -> String:
  String.concat([P.rk1("k1", rk_lines("k1", 128, k1_ps(), ["BODY"])), P.rk1("k2", rk_lines("k2", 256, k2_ps(), ["BODY"]))])
def r_stage2() -> String:
  String.concat([r_pmx_n(), r_asms(), r_where(), r_asm2s(), r_sh(), r_mods(), r_rvs(), P.r_tabs(),
    P.r_tabs_miss(), P.r_tabs_weak(), P.r_mc_tabs(), r_consts(), r_ptx_sds(), r_ptx_tcs(), r_wms(), r_dtms(), r_rks(), r_fmts()])

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print(r_stage2())
