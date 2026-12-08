# nir_llvmir.bend -- tinygrad/renderer/nir.py (321 lines) AND


import Base
import ./__init__.bend as R
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../LAWS/spec.bend as S

# THE GATE PRIMITIVES. `r` is `tc_ptx.bend`'s row builder: a row is a VALUE, so

def r(+nm: String, +got: String, +want: String) -> String:
  String.concat([nm, " = [", got, "]   py=[", want, "]\n"])

def bs(+x: Bool) -> String: Bool.pick(String, x, "True", "False")

def dtn(+d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}: nm

def ushow(+xs: List<&2, U32>) -> String:
  match xs:
    case Nil{}   : ""
    case h <> +t : String.concat([U32.show(h), Bool.pick(String, List.is_empty(&2, U32, t), "", ","), ushow(t)])

def unames.go(+ds: List<&2, S.Dt>, acc: List<&2, String>) -> List<&2, String>:
  match ds:
    case Nil{}   : acc
    case d <> +t : unames.go(t, List.append(&2, String, acc, [dtn(d)]))

def unames(+ds: List<&2, S.Dt>) -> String: String.join(unames.go(ds, Nil{}), ",")

# `d in {dtypes.bool, dtypes.uints}` and `d in dtypes.fp8s` -- the two membership
def named(+nm: String, +ds: List<&2, S.Dt>) -> Bool:
  match ds:
    case d <> +t: Bool.or(String.eq(dtn(d), nm), named(nm, t))
    case Nil{}   : False{}

# STAGE 1a. `ldt` -- llvmir.py:12-17. THE TYPE MAP.
def ldt.ints(bits: U32) -> String: String.concat(["i", U32.show(bits)])

# undetected because upstream `dtype.py:140-142` keeps the OLD names as ATTRIBUTE
def ldt.fp(bits: U32, pri: U32) -> String:
  match bits:
    case 8: "i8"
    case _: match pri:
             case 12: "half"
             case 13: "bfloat"
             case 14: "float"
             case _: "double"

def ldt.of(+d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CVoid{}  : "void"
        case S.CBool{}  : "i1"
        case S.CUint{}  : ldt.ints(bits)
        case S.CSint{}  : ldt.ints(bits)
        case S.CFloat{} : ldt.fp(bits, pri)
        case _: "KeyError"

def ldt.v(+d: S.Dt, +count: U32) -> String:
  Bool.pick(String, U32.is_gt(count, 1), String.concat(["<", U32.show(count), " x ", ldt.of(d), ">"]), ldt.of(d))

# `ldt(dt, count, ptr)` -- llvmir.py:12. See the note above: NOT a self-call.
def ldt.t(+d: S.Dt, +count: U32, ptr: Bool) -> String:
  Bool.pick(String, ptr, String.concat([ldt.v(d, count), "*"]), ldt.v(d, count))

# STAGE 1b. `lcast` -- llvmir.py:26-36. THE CAST TABLE, 14x14.

def NI() -> String: "NotImplementedError"

# the SECOND and THIRD top-level `if`s, llvmir.py:30-35.
def lcast.b(+it: S.Dt, +ot: S.Dt) -> String:
  Bool.pick(String, Bool.or(S.Dt.is_unsigned(it), S.Dt.is_bool(it)),
    Bool.pick(String, S.Dt.is_float(ot), "uitofp",
      Bool.pick(String, S.Dt.is_int(ot),
        Bool.pick(String, U32.is_lt(S.Dt.itemsize(ot), S.Dt.itemsize(it)), "trunc", "zext"), NI())),
    Bool.pick(String, S.Dt.is_int(it),
      Bool.pick(String, S.Dt.is_float(ot), "sitofp",
        Bool.pick(String, S.Dt.is_int(ot),
          Bool.pick(String, U32.is_lt(S.Dt.itemsize(ot), S.Dt.itemsize(it)), "trunc", "sext"), NI())),
      NI()))

# `lcast` -- llvmir.py:26. `.b` is the continuation, declared FIRST because a def
def lcast.a(+it: S.Dt, +ot: S.Dt) -> String:
  Bool.pick(String, S.Dt.is_float(it),
    Bool.pick(String, S.Dt.is_float(ot),
      Bool.pick(String, U32.is_gt(S.Dt.itemsize(ot), S.Dt.itemsize(it)), "fpext", "fptrunc"),
      Bool.pick(String, S.Dt.is_int(ot), Bool.pick(String, S.Dt.is_unsigned(ot), "fptoui", "fptosi"), NI())),
    lcast.b(it, ot))

# STAGE 1c. `lop` -- llvmir.py:67-75. THE ALU OP TABLE, 17 dtypes x 13 ops.

def ldt.flags() -> String: " nsz contract afn"

def ulop(op: O.Op) -> String:
  match op:
    case O.OpsADD{}  : "add"
    case O.OpsMUL{}  : "mul"
    case O.OpsTRUNCDIV{} : "udiv"
    case O.OpsTRUNCMOD{} : "urem"
    case O.OpsCMPLT{}: "icmp ult"
    case O.OpsCMPNE{}: "icmp ne"
    case O.OpsCMPEQ{}: "icmp eq"
    case O.OpsOR{}   : "or"
    case O.OpsAND{}  : "and"
    case O.OpsXOR{}  : "xor"
    case O.OpsSHL{}  : "shl"
    case O.OpsSHR{}  : "lshr"
    case _: "?"

# `signed_lop` overrides FIVE of `unsigned_lop`'s twelve and inherits seven.
def slop(op: O.Op) -> String:
  match op:
    case O.OpsADD{}  : "add nsw"
    case O.OpsMUL{}  : "mul"
    case O.OpsTRUNCDIV{} : "sdiv"
    case O.OpsTRUNCMOD{} : "srem"
    case O.OpsCMPLT{}: "icmp slt"
    case O.OpsCMPNE{}: "icmp ne"
    case O.OpsCMPEQ{}: "icmp eq"
    case O.OpsOR{}   : "or"
    case O.OpsAND{}  : "and"
    case O.OpsXOR{}  : "xor"
    case O.OpsSHL{}  : "shl"
    case O.OpsSHR{}  : "ashr"
    case _: "?"

def flop.f(op: O.Op) -> String:
  match op:
    case O.OpsADD{}  : String.concat(["fadd", ldt.flags()])
    case O.OpsMUL{}  : String.concat(["fmul", ldt.flags()])
    case O.OpsCMPLT{}: String.concat(["fcmp", ldt.flags(), " olt"])
    case O.OpsCMPNE{}: String.concat(["fcmp", ldt.flags(), " une"])
    case O.OpsCMPEQ{}: String.concat(["fcmp", ldt.flags(), " oeq"])
    case O.OpsFDIV{} : String.concat(["fdiv", ldt.flags()])
    case _: "?"

def lop.of(uf: Bool, sf: Bool, +op: O.Op) -> String:
  Bool.pick(String, uf, ulop(op), Bool.pick(String, sf, flop.f(op), slop(op)))

def lop.uf(+d: S.Dt) -> Bool: Bool.or(S.Dt.is_bool(d), S.Dt.is_unsigned(d))

def lop.cell(+d: S.Dt, +op: O.Op) -> String: lop.of(lop.uf(d), S.Dt.is_float(d), op)

# --- the three OP LISTS, each in its dict's own insertion order
def lops.uf() -> List<&2, O.Op>:
  [O.OpsADD{}, O.OpsMUL{}, O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCMPEQ{},
   O.OpsOR{}, O.OpsAND{}, O.OpsXOR{}, O.OpsSHL{}, O.OpsSHR{}]

def lops.sf() -> List<&2, O.Op>:
  [O.OpsADD{}, O.OpsMUL{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCMPEQ{}, O.OpsFDIV{}]

def lops.uf6() -> List<&2, O.Op>: lops.uf()

# --- the three DTYPE LISTS, `lop`'s keys in insertion order
def dts.uf() -> List<&2, S.Dt>: [S.boolean(), S.uint8(), S.uint16(), S.uint32(), S.uint64()]

def dts.sf() -> List<&2, S.Dt>: [S.int8(), S.int16(), S.int32(), S.int64()]

def dts.ff() -> List<&2, S.Dt>:
  [S.fp8e4m3(), S.fp8e5m2(), S.fp8e4m3fnuz(), S.fp8e5m2fnuz(), S.half(), S.bfloat16(), S.single(), S.double()]

# the ops a DTYPE's table has. `uf` and `sf` name the table the way `lop_of` does.
def lop.ops(uf: Bool, sf: Bool) -> List<&2, O.Op>: Bool.pick(List<&2, O.Op>, sf, lops.sf(), lops.uf6())

def lop.ops_of(+d: S.Dt) -> List<&2, O.Op>: lop.ops(lop.uf(d), S.Dt.is_float(d))

# --- one "OP=name" cell
def lop.pair(+d: S.Dt, +op: O.Op) -> String: String.concat([O.Ops.name.of(op), "=", lop.cell(d, op)])

def lop.pairs.go(+os: List<&2, O.Op>, +d: S.Dt, acc: List<&2, String>) -> List<&2, String>:
  match os:
    case Nil{}   : acc
    case o <> +t : lop.pairs.go(t, d, List.append(&2, String, acc, [lop.pair(d, o)]))

def lop.row(+d: S.Dt) -> String: String.join(lop.pairs.go(lop.ops_of(d), d, Nil{}), ",")

# `lop.keys` in INSERTION order: (bool + uints) ++ sints ++ floats.
def lop.keys() -> List<&2, S.Dt>:
  List.concat(&2, S.Dt, [dts.uf(), dts.sf(), dts.ff()])

def lop.has_f(+op: O.Op) -> Bool: List.contains(~O.Op, O.eq_op, lops.sf(), op)

# `lop[dt][op]` EXISTS IFF `op in float_lop` FOR A FLOAT and `op in
def lop.has_u(+op: O.Op) -> Bool: List.contains(~O.Op, O.eq_op, lops.uf(), op)

def lop.has(+op: O.Op, +d: S.Dt) -> Bool:
  Bool.pick(Bool, S.Dt.is_float(d), lop.has_f(op), lop.has_u(op))

# THE ORDER IS `dtypes.all`'s, NOT `lop`'s. `lop`'s keys are (bool + uints) ++
def lop.dts.go(+ds: List<&2, S.Dt>, +op: O.Op, acc: List<&2, S.Dt>) -> List<&2, S.Dt>:
  match ds:
    case Nil{}   : acc
    case d <> +t :
      +rest = lop.dts.go(t, op, acc)
      Bool.pick(List<&2, S.Dt>, lop.has(op, d), List.append(&2, S.Dt, [d], rest), rest)

def lop.dts_of(+op: O.Op) -> List<&2, S.Dt>: lop.dts.go(R.dtypes_all(), op, Nil{})

def lop.ocell(+d: S.Dt, +op: O.Op) -> String: String.concat([dtn(d), "=", lop.cell(d, op)])

def lop.ors.go(+ds: List<&2, S.Dt>, +op: O.Op, acc: List<&2, String>) -> List<&2, String>:
  match ds:
    case Nil{}   : acc
    case d <> +t : lop.ors.go(t, op, List.append(&2, String, acc, [lop.ocell(d, op)]))

def lop.orow(+op: O.Op) -> String: String.join(lop.ors.go(lop.dts_of(op), op, Nil{}), ",")

# stage 1d. the renderer as a record of its options -- llvmir.py:146-155,

type Llvm is Data:
  Llvm{has_abi: Bool, abi: U32, has_local: Bool, has_shared: Bool, suffix: String,
       gmax: List<&2, U32>, lmax: List<&2, U32>, gpmax_has: Bool, gpmax: List<&2, U32>, smax: U32}

def Llvm.has_abi(x: Llvm) -> Bool:
  match x:
    case Llvm{has_abi, abi, has_local, has_shared, suffix, gmax, lmax, gpmax_has, gpmax, smax}: has_abi

def Llvm.abi(x: Llvm) -> U32:
  match x:
    case Llvm{has_abi, abi, has_local, has_shared, suffix, gmax, lmax, gpmax_has, gpmax, smax}: abi

def Llvm.has_local(x: Llvm) -> Bool:
  match x:
    case Llvm{has_abi, abi, has_local, has_shared, suffix, gmax, lmax, gpmax_has, gpmax, smax}: has_local

def Llvm.has_shared(x: Llvm) -> Bool:
  match x:
    case Llvm{has_abi, abi, has_local, has_shared, suffix, gmax, lmax, gpmax_has, gpmax, smax}: has_shared

def Llvm.suffix(x: Llvm) -> String:
  match x:
    case Llvm{has_abi, abi, has_local, has_shared, suffix, gmax, lmax, gpmax_has, gpmax, smax}: suffix

def Llvm.gmax(x: Llvm) -> List<&2, U32>:
  match x:
    case Llvm{has_abi, abi, has_local, has_shared, suffix, gmax, lmax, gpmax_has, gpmax, smax}: gmax

def Llvm.lmax(x: Llvm) -> List<&2, U32>:
  match x:
    case Llvm{has_abi, abi, has_local, has_shared, suffix, gmax, lmax, gpmax_has, gpmax, smax}: lmax

def Llvm.gpmax_has(x: Llvm) -> Bool:
  match x:
    case Llvm{has_abi, abi, has_local, has_shared, suffix, gmax, lmax, gpmax_has, gpmax, smax}: gpmax_has

def Llvm.gpmax(x: Llvm) -> List<&2, U32>:
  match x:
    case Llvm{has_abi, abi, has_local, has_shared, suffix, gmax, lmax, gpmax_has, gpmax, smax}: gpmax

def Llvm.smax(x: Llvm) -> U32:
  match x:
    case Llvm{has_abi, abi, has_local, has_shared, suffix, gmax, lmax, gpmax_has, gpmax, smax}: smax

# `abi` as Python SPELLS it: `None`, or `amdgpu_kernel`, or the AttributeError
def abi_str(has: Bool, tag: U32) -> String:
  Bool.pick(String, has, Bool.pick(String, U32.is_eq(tag, 1), "amdgpu_kernel", "None"), "AttributeError")

# `Renderer`'s OWN record -- llvmir.py:279-87 read through __init__.bend.
def Renderer_of() -> Llvm:
  Llvm{False{}, 0, True{}, True{}, "", [2415919103, 2415919103, 2415919103], [2415919103, 2415919103, 2415919103],
       False{}, Nil{}, 32768}

# `LLVMRenderer` -- llvmir.py:146-155. It overrides NOTHING it inherits, which is
def llvm_of() -> Llvm: Renderer_of()

# `CPULLVMRenderer` -- llvmir.py:204-219. `has_local = False`,
def cpullvm_of() -> Llvm:
  Llvm{True{}, 0, False{}, True{}, "", [1, 0, 0], [2415919103, 2415919103, 2415919103], False{}, Nil{}, 32768}

# `AMDLLVMRenderer` -- llvmir.py:226-231. `global_max`, `global_prod_max` and
def amd_of() -> Llvm:
  Llvm{True{}, 1, True{}, True{}, "", [2147483647, 65535, 65535], [2415919103, 2415919103, 2415919103],
       True{}, [4294967295, 4294967295, 4294967295], 65536}

# `llvm_intrinsics` -- llvmir.py:79. Three ops to three llvm names, in dict
def intr_of(+op: O.Op) -> String:
  match op:
    case O.OpsSQRT{}: "sqrt"
    case O.OpsLOG2{}: "log2"
    case O.OpsEXP2{}: "exp2"
    case _: "?"

def intrs() -> List<&2, O.Op>: [O.OpsSQRT{}, O.OpsLOG2{}, O.OpsEXP2{}]

# {op: lambda: None for op in llvm_intrinsics}}` -- llvmir.py:167. The union of
def cfo() -> List<&2, O.Op>: List.append(&2, O.Op, List.append(&2, O.Op, lops.uf(), [O.OpsFDIV{}]), intrs())

# `code_for_workitem` -- llvmir.py:222-223. `chr(120 + int(x))` is the lane
def lane_chr(+x: U32) -> String:
  Bool.pick(String, U32.is_eq(x, 0), "x", Bool.pick(String, U32.is_eq(x, 1), "y", "z"))

def wi(is_l: Bool, x: U32) -> String:
  String.concat(["tail call i32 @llvm.amdgcn.", Bool.pick(String, is_l, "workitem", "workgroup"), ".id.",
    lane_chr(x), "()"])

# `barrier` -- llvmir.py:221. THREE newlines, so it is a LIST of three strings
def barrier() -> List<&2, String>:
  [String.concat(["fence syncscope(\"workgroup\") release"]),
   "tail call void @llvm.amdgcn.s.barrier()",
   "fence syncscope(\"workgroup\") acquire", ""]

# STAGE 1e. `supported_dtypes` -- llvmir.py:243-245 and :286.

def fp8s() -> List<&2, S.Dt>: [S.fp8e4m3(), S.fp8e5m2(), S.fp8e4m3fnuz(), S.fp8e5m2fnuz()]

# `amd_fp8s(arch)` -- cstyle.py:492-493 -- is a DICT, and the port MIRRORS it
def fnuzs() -> List<&2, S.Dt>: [S.fp8e4m3fnuz(), S.fp8e5m2fnuz()]

def ocps() -> List<&2, S.Dt>: [S.fp8e4m3(), S.fp8e5m2()]

def amd_fp8s(arch: String) -> List<&2, S.Dt>:
  match arch:
    case "gfx942"  : fnuzs()
    case "gfx1200" : ocps()
    case "gfx1201" : ocps()
    case _         : Nil{}

def is_fp8(+d: S.Dt) -> Bool: List.contains(~S.Dt, O.eq_dt, fp8s(), d)

def sd_base() -> List<&2, S.Dt>: R.supported_dtypes(Nil{})

# `(d != bfloat16 or x86) and d not in fp8s` -- llvmir.py:243-245. TWO
def sd.drop_cpu(+d: S.Dt, x86: Bool) -> Bool:
  Bool.or(Bool.and(O.eq_dt(d, S.bfloat16()), Bool.not(x86)), is_fp8(d))

# `d not in fp8s or d in amd_fp8s(arch)` -- llvmir.py:286. ONE conjunct where
def sd.drop_amd(+d: S.Dt, +keep: List<&2, S.Dt>) -> Bool:
  Bool.and(is_fp8(d), Bool.not(List.contains(~S.Dt, O.eq_dt, keep, d)))

# `Bool.pick` answers its second argument when the condition is TRUE, so a
def sd.cpu.go(+ts: List<&2, S.Dt>, +x86: Bool) -> List<&2, S.Dt>:
  match ts:
    case Nil{}   : Nil{}
    case h <> +t :
      +rest = sd.cpu.go(t, x86)
      Bool.pick(List<&2, S.Dt>, Bool.not(sd.drop_cpu(h, x86)), List.append(&2, S.Dt, [h], rest), rest)

def sd.amd.go(+ts: List<&2, S.Dt>, +keep: List<&2, S.Dt>) -> List<&2, S.Dt>:
  match ts:
    case Nil{}   : Nil{}
    case h <> +t :
      +rest = sd.amd.go(t, keep)
      Bool.pick(List<&2, S.Dt>, Bool.not(sd.drop_amd(h, keep)), List.append(&2, S.Dt, [h], rest), rest)

# stage 1f. the naming walk's two names -- llvmir.py:178 and :181.

def nm_param(slot: U32) -> String: String.concat(["%data", U32.show(slot)])

def nm_buf(is_local: Bool, slot: U32) -> String:
  String.concat(["%", Bool.pick(String, is_local, "local", "reg"), "_", U32.show(slot)])

# STAGE 1g. `base_rewrite[0]` -- llvmir.py:79-80, THE GETELEMENTPTR LINE.

def gep_line(+xn: String, +d: S.Dt, +cnt: U32, +s0: String, +d1: S.Dt, +s1: String) -> String:
  String.concat(["  ", xn, " = getelementptr inbounds ", ldt.t(d, cnt, False{}), ", ", ldt.t(d, cnt, True{}), " ",
    s0, ", ", ldt.t(d1, 1, False{}), " ", s1])

# STAGE 1h. THE `f32_to_fp8` PREFIX -- llvmir.py:252-263. THIS IS WHAT `fmt`

def nl() -> String: String.from_list([Char.from_u32(10)])

def sp4() -> String: String.repeat(" ", 4n)

def fp8_raw(+mx: String) -> String:
  String.concat(["define i8 @f32_to_fp8(float %val, i1 %is_bf8) {",
    nl(), "entry: %ival = bitcast float %val to i32", nl(), "  %exp = and i32 %ival, 2139095040", nl(),
    "  %is_special = icmp eq i32 %exp, 2139095040", nl(),
    "br i1 %is_special, label %select_clip, label %clip", nl(), "clip: br i1 %is_bf8, label %bf8_clip, label %fp8_clip",
    nl(), "bf8_clip: %clamped_bf8 = call float @llvm.amdgcn.fmed3.f32(float %val, float 57344.0, float -57344.0)",
    nl(), "  br label %select_clip", nl(),
    "fp8_clip: %clamped_fp8 = call float @llvm.amdgcn.fmed3.f32(float %val, float ", mx, ", float -", mx, ")",
    sp4(), nl(), "  br label %select_clip", nl(),
    "select_clip: %phi_val = phi float [%val, %entry], [%clamped_bf8, %bf8_clip], [%clamped_fp8, %fp8_clip]",
    nl(), "  br i1 %is_bf8, label %do_bf8, label %do_fp8", nl(),
    "do_bf8: %packed_bf8 = call i32 @llvm.amdgcn.cvt.pk.bf8.f32(float %phi_val, float %phi_val, i32 0, i1 false)",
    nl(), "  br label %exit", nl(),
    "do_fp8: %packed_fp8 = call i32 @llvm.amdgcn.cvt.pk.fp8.f32(float %phi_val, float %phi_val, i32 0, i1 false)",
    nl(), "  br label %exit", nl(), "exit: %packed = phi i32 [%packed_bf8, %do_bf8], [%packed_fp8, %do_fp8]",
    nl(), "  %trunc = trunc i32 %packed to i8", nl(), "  ret i8 %trunc", nl(), "}"])

# `str.replace(": ", ":\n  ")` as a char walk. `String.split` takes ONE `Char` and
def colon() -> Char: Char.from_u32(58)

def spc() -> Char: Char.from_u32(32)

def fp8_is_colon(+h: Char) -> Bool: Char.is_eq(h, colon())

def fp8_is_sp(+h: Char) -> Bool: Char.is_eq(h, spc())

# the accumulator is the whole of the second bug. a version that returned the
def fp8_split2(+cs: List<&2, Char>, drop: Bool, +acc: String) -> String:
  match cs:
    case Nil{}   : acc
    case +h <> +t :
      +rest = fp8_split2(t, fp8_is_colon(h), "")
      Bool.pick(String, Bool.and(drop, fp8_is_sp(h)), String.concat([acc, rest]),
        String.concat([acc, Bool.pick(String, fp8_is_colon(h), String.concat([":", nl(), "  "]),
          String.from_list([h])), rest]))

def fp8_lines(raw: String) -> List<&2, String>:
  String.lines(fp8_split2(String.to_list(raw), False{}, ""))

def fp8_prefix(has_fp8: Bool, +mx: String) -> List<&2, String>:
  Bool.pick(List<&2, String>, has_fp8, fp8_lines(fp8_raw(mx)), Nil{})

def q1(+s: String) -> String: String.concat(["'", s, "'"])

def pmax(+x: Llvm) -> String:
  Bool.pick(String, Llvm.gpmax_has(x), ushow(Llvm.gpmax(x)), "None")

def opnames.go(+os: List<&2, O.Op>, acc: List<&2, String>) -> List<&2, String>:
  match os:
    case Nil{}   : acc
    case o <> +t : opnames.go(t, List.append(&2, String, acc, [O.Ops.name.of(o)]))

def osort.lt(+a: String, +b: String) -> Bool: String.is_lt(a, b)

def osort.ins(+x: String, xs: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}   : [x]
    case +h <> +t :
      Bool.pick(List<&2, String>, osort.lt(x, h), List.append(&2, String, [x, h], t),
        List.append(&2, String, [h], osort.ins(x, t)))

def osort.names(+os: List<&2, O.Op>) -> List<&2, String>:
  match os:
    case Nil{}   : Nil{}
    case o <> +t : List.append(&2, String, osort.names(t), [O.Ops.name.of(o)])

def osort.ss(+xs: List<&2, String>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}   : acc
    case x <> +t : osort.ss(t, osort.ins(x, acc))

def opnames_sorted(+os: List<&2, O.Op>) -> List<&2, String>: osort.ss(osort.names(os), Nil{})

def unames_s(+ds: List<&2, S.Dt>) -> String: String.join(osort.ss(unames.go(ds, Nil{}), Nil{}), ",")

def opnames(+os: List<&2, O.Op>) -> String: String.join(opnames_sorted(os), ",")

def intr_names.go(+os: List<&2, O.Op>, acc: List<&2, String>) -> List<&2, String>:
  match os:
    case Nil{}   : acc
    case o <> +t : intr_names.go(t, List.append(&2, String, acc, [String.concat([O.Ops.name.of(o), "=", intr_of(o)])]))

def intr_names() -> String: String.join(intr_names.go(intrs(), Nil{}), ",")

# THE ROW BUILDERS. Eleven small wrappers, one per group, and every `py=` half is

def nth(+xs: List<&2, String>, i: U32) -> String: Maybe.default(&2, String, List.get(&2, String, xs, U32.to_nat(i)), "")

def nlen(+xs: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, xs))

def oplen(+xs: List<&2, O.Op>) -> U32: U32.from_nat(List.length(&2, O.Op, xs))

def slen(+xs: List<&2, String>) -> U32: U32.from_nat(List.length(&2, String, xs))

def dtlen(+xs: List<&2, S.Dt>) -> U32: U32.from_nat(List.length(&2, S.Dt, xs))

def r_ldt(nm: String, +d: S.Dt, py: String) -> String: r(String.concat(["ldt ", nm]), ldt.t(d, 1, False{}), py)

def r_ldtp(nm: String, +d: S.Dt, py: String) -> String: r(String.concat(["ldt ptr ", nm]), ldt.t(d, 1, True{}), py)

def r_ldtn(nm: String, +d: S.Dt, +cnt: U32, ptr: Bool, py: String) -> String:
  r(String.concat(["ldt ", nm]), ldt.t(d, cnt, ptr), py)

# the 14x14 grid, one row per input and one per output. `CA` is spelled out
def CA() -> List<&2, S.Dt>:
  [S.void(), S.half(), S.bfloat16(), S.single(), S.double(), S.boolean(),
   S.int8(), S.int16(), S.int32(), S.int64(), S.uint8(), S.uint16(), S.uint32(), S.uint64()]

def lca_join(+d: S.Dt, +ts: List<&2, S.Dt>, acc: List<&2, String>) -> List<&2, String>:
  match ts:
    case Nil{}   : acc
    case b <> +t : lca_join(d, t, List.append(&2, String, acc, [String.concat([dtn(b), "=", lcast.a(d, b)])]))

def lcb_join(+b: S.Dt, +ts: List<&2, S.Dt>, acc: List<&2, String>) -> List<&2, String>:
  match ts:
    case Nil{}   : acc
    case a <> +t : lcb_join(b, t, List.append(&2, String, acc, [String.concat([dtn(a), "=", lcast.a(a, b)])]))

def r_lca(nm: String, +d: S.Dt, py: String) -> String:
  r(String.concat(["lcast.a ", nm]), String.join(lca_join(d, CA(), Nil{}), ","), py)

def r_lcb(nm: String, +b: S.Dt, py: String) -> String:
  r(String.concat(["lcast.b ", nm]), String.join(lcb_join(b, CA(), Nil{}), ","), py)

def r_lop(nm: String, +d: S.Dt, py: String) -> String: r(String.concat(["lop ", nm]), lop.row(d), py)

def r_lopo(nm: String, +op: O.Op, py: String) -> String: r(String.concat(["lop.op ", nm]), lop.orow(op), py)

def r_nm(nm: String, slot: U32, py: String) -> String: r(String.concat(["name ", nm]), nm_param(slot), py)

def r_nmbuf(nm: String, is_local: Bool, slot: U32, py: String) -> String:
  r(String.concat(["name buffer ", nm]), nm_buf(is_local, slot), py)

def r_sdb(py: String) -> String: r("sd base", unames_s(sd_base()), py)

def r_sdcpu(nm: String, x86: Bool, py: String) -> String:
  r(String.concat(["sd cpullvm ", nm]), unames_s(sd.cpu.go(sd_base(), x86)), py)

def r_sdamd(+arch: String, py: String) -> String:
  r(String.concat(["sd amd ", arch]), unames_s(sd.amd.go(sd_base(), amd_fp8s(arch))), py)

def r_gep(nm: String, +xn: String, +d: S.Dt, +cnt: U32, +s0: String, +d1: S.Dt, +s1: String, py: String) -> String:
  r(String.concat(["gep ", nm]), gep_line(xn, d, cnt, s0, d1, s1), py)

# `fp8 max cpython` is `str(amd_fp8s('gfx942')[0].max)` -- the SPELLING the port
def r_f32show(py: String) -> String: r("f32show 240.0", F32.show(240.0), py)

def r_fpmax(spelt: String, py: String) -> String: r("fp8 max cpython", spelt, py)

# THE GENERATED ROWS. `nl-oracle.py`'s `bend` mode, verbatim.

def r_ldts() -> String:
  String.concat([r_ldt("void", S.void(), "void"), r_ldt("fp8e4m3", S.fp8e4m3(), "i8"), r_ldt("fp8e5m2", S.fp8e5m2(), "i8"), r_ldt("fp8e4m3fnuz", S.fp8e4m3fnuz(), "i8"), r_ldt("fp8e5m2fnuz", S.fp8e5m2fnuz(), "i8"), r_ldt("f16", S.half(), "half"), r_ldt("bf16", S.bfloat16(), "bfloat"), r_ldt("f32", S.single(), "float"), r_ldt("f64", S.double(), "double"), r_ldt("u8", S.uint8(), "i8"), r_ldt("u16", S.uint16(), "i16"), r_ldt("u32", S.uint32(), "i32"), r_ldt("u64", S.uint64(), "i64"), r_ldt("i8", S.int8(), "i8"), r_ldt("i16", S.int16(), "i16"), r_ldt("i32", S.int32(), "i32"), r_ldt("i64", S.int64(), "i64"), r_ldt("bool", S.boolean(), "i1"), r_ldt("weakfloat", S.weakfloat(), "KeyError"), r_ldt("weakint", S.weakint(), "KeyError"), r_ldtp("f32", S.single(), "float*"), r_ldtp("i32", S.int32(), "i32*"), r_ldtp("void", S.void(), "void*"), r_ldtp("bool", S.boolean(), "i1*"), r_ldtp("f16", S.half(), "half*"), r_ldtp("bf16", S.bfloat16(), "bfloat*"), r_ldtn("0     f32", S.single(), 0, False{}, "float"), r_ldtn("1     f32", S.single(), 1, False{}, "float"), r_ldtn("2     f32", S.single(), 2, False{}, "<2 x float>"), r_ldtn("4     f32", S.single(), 4, False{}, "<4 x float>"), r_ldtn("8     f64", S.double(), 8, False{}, "<8 x double>"), r_ldtn("16     f16", S.half(), 16, False{}, "<16 x half>"), r_ldtn("4 ptr f32", S.single(), 4, True{}, "<4 x float>*"), r_ldtn("2 ptr i32", S.int32(), 2, True{}, "<2 x i32>*"), r_ldtn("1 ptr f32", S.single(), 1, True{}, "float*"), r_ldtn("4 ptr bf16", S.bfloat16(), 4, True{}, "<4 x bfloat>*")])

def r_lcas() -> String:
  String.concat([r_lca("void", S.void(), "void=NotImplementedError,f16=NotImplementedError,bf16=NotImplementedError,f32=NotImplementedError,f64=NotImplementedError,bool=NotImplementedError,i8=NotImplementedError,i16=NotImplementedError,i32=NotImplementedError,i64=NotImplementedError,u8=NotImplementedError,u16=NotImplementedError,u32=NotImplementedError,u64=NotImplementedError"), r_lca("f16", S.half(), "void=NotImplementedError,f16=fptrunc,bf16=fptrunc,f32=fpext,f64=fpext,bool=NotImplementedError,i8=fptosi,i16=fptosi,i32=fptosi,i64=fptosi,u8=fptoui,u16=fptoui,u32=fptoui,u64=fptoui"), r_lca("bf16", S.bfloat16(), "void=NotImplementedError,f16=fptrunc,bf16=fptrunc,f32=fpext,f64=fpext,bool=NotImplementedError,i8=fptosi,i16=fptosi,i32=fptosi,i64=fptosi,u8=fptoui,u16=fptoui,u32=fptoui,u64=fptoui"), r_lca("f32", S.single(), "void=NotImplementedError,f16=fptrunc,bf16=fptrunc,f32=fptrunc,f64=fpext,bool=NotImplementedError,i8=fptosi,i16=fptosi,i32=fptosi,i64=fptosi,u8=fptoui,u16=fptoui,u32=fptoui,u64=fptoui"), r_lca("f64", S.double(), "void=NotImplementedError,f16=fptrunc,bf16=fptrunc,f32=fptrunc,f64=fptrunc,bool=NotImplementedError,i8=fptosi,i16=fptosi,i32=fptosi,i64=fptosi,u8=fptoui,u16=fptoui,u32=fptoui,u64=fptoui"), r_lca("bool", S.boolean(), "void=NotImplementedError,f16=uitofp,bf16=uitofp,f32=uitofp,f64=uitofp,bool=NotImplementedError,i8=zext,i16=zext,i32=zext,i64=zext,u8=zext,u16=zext,u32=zext,u64=zext"), r_lca("i8", S.int8(), "void=NotImplementedError,f16=sitofp,bf16=sitofp,f32=sitofp,f64=sitofp,bool=NotImplementedError,i8=sext,i16=sext,i32=sext,i64=sext,u8=sext,u16=sext,u32=sext,u64=sext"), r_lca("i16", S.int16(), "void=NotImplementedError,f16=sitofp,bf16=sitofp,f32=sitofp,f64=sitofp,bool=NotImplementedError,i8=trunc,i16=sext,i32=sext,i64=sext,u8=trunc,u16=sext,u32=sext,u64=sext"), r_lca("i32", S.int32(), "void=NotImplementedError,f16=sitofp,bf16=sitofp,f32=sitofp,f64=sitofp,bool=NotImplementedError,i8=trunc,i16=trunc,i32=sext,i64=sext,u8=trunc,u16=trunc,u32=sext,u64=sext"), r_lca("i64", S.int64(), "void=NotImplementedError,f16=sitofp,bf16=sitofp,f32=sitofp,f64=sitofp,bool=NotImplementedError,i8=trunc,i16=trunc,i32=trunc,i64=sext,u8=trunc,u16=trunc,u32=trunc,u64=sext"), r_lca("u8", S.uint8(), "void=NotImplementedError,f16=uitofp,bf16=uitofp,f32=uitofp,f64=uitofp,bool=NotImplementedError,i8=zext,i16=zext,i32=zext,i64=zext,u8=zext,u16=zext,u32=zext,u64=zext"), r_lca("u16", S.uint16(), "void=NotImplementedError,f16=uitofp,bf16=uitofp,f32=uitofp,f64=uitofp,bool=NotImplementedError,i8=trunc,i16=zext,i32=zext,i64=zext,u8=trunc,u16=zext,u32=zext,u64=zext"), r_lca("u32", S.uint32(), "void=NotImplementedError,f16=uitofp,bf16=uitofp,f32=uitofp,f64=uitofp,bool=NotImplementedError,i8=trunc,i16=trunc,i32=zext,i64=zext,u8=trunc,u16=trunc,u32=zext,u64=zext"), r_lca("u64", S.uint64(), "void=NotImplementedError,f16=uitofp,bf16=uitofp,f32=uitofp,f64=uitofp,bool=NotImplementedError,i8=trunc,i16=trunc,i32=trunc,i64=zext,u8=trunc,u16=trunc,u32=trunc,u64=zext")])

def r_lcbs() -> String:
  String.concat([r_lcb("void", S.void(), "void=NotImplementedError,f16=NotImplementedError,bf16=NotImplementedError,f32=NotImplementedError,f64=NotImplementedError,bool=NotImplementedError,i8=NotImplementedError,i16=NotImplementedError,i32=NotImplementedError,i64=NotImplementedError,u8=NotImplementedError,u16=NotImplementedError,u32=NotImplementedError,u64=NotImplementedError"), r_lcb("f16", S.half(), "void=NotImplementedError,f16=fptrunc,bf16=fptrunc,f32=fptrunc,f64=fptrunc,bool=uitofp,i8=sitofp,i16=sitofp,i32=sitofp,i64=sitofp,u8=uitofp,u16=uitofp,u32=uitofp,u64=uitofp"), r_lcb("bf16", S.bfloat16(), "void=NotImplementedError,f16=fptrunc,bf16=fptrunc,f32=fptrunc,f64=fptrunc,bool=uitofp,i8=sitofp,i16=sitofp,i32=sitofp,i64=sitofp,u8=uitofp,u16=uitofp,u32=uitofp,u64=uitofp"), r_lcb("f32", S.single(), "void=NotImplementedError,f16=fpext,bf16=fpext,f32=fptrunc,f64=fptrunc,bool=uitofp,i8=sitofp,i16=sitofp,i32=sitofp,i64=sitofp,u8=uitofp,u16=uitofp,u32=uitofp,u64=uitofp"), r_lcb("f64", S.double(), "void=NotImplementedError,f16=fpext,bf16=fpext,f32=fpext,f64=fptrunc,bool=uitofp,i8=sitofp,i16=sitofp,i32=sitofp,i64=sitofp,u8=uitofp,u16=uitofp,u32=uitofp,u64=uitofp"), r_lcb("bool", S.boolean(), "void=NotImplementedError,f16=NotImplementedError,bf16=NotImplementedError,f32=NotImplementedError,f64=NotImplementedError,bool=NotImplementedError,i8=NotImplementedError,i16=NotImplementedError,i32=NotImplementedError,i64=NotImplementedError,u8=NotImplementedError,u16=NotImplementedError,u32=NotImplementedError,u64=NotImplementedError"), r_lcb("i8", S.int8(), "void=NotImplementedError,f16=fptosi,bf16=fptosi,f32=fptosi,f64=fptosi,bool=zext,i8=sext,i16=trunc,i32=trunc,i64=trunc,u8=zext,u16=trunc,u32=trunc,u64=trunc"), r_lcb("i16", S.int16(), "void=NotImplementedError,f16=fptosi,bf16=fptosi,f32=fptosi,f64=fptosi,bool=zext,i8=sext,i16=sext,i32=trunc,i64=trunc,u8=zext,u16=zext,u32=trunc,u64=trunc"), r_lcb("i32", S.int32(), "void=NotImplementedError,f16=fptosi,bf16=fptosi,f32=fptosi,f64=fptosi,bool=zext,i8=sext,i16=sext,i32=sext,i64=trunc,u8=zext,u16=zext,u32=zext,u64=trunc"), r_lcb("i64", S.int64(), "void=NotImplementedError,f16=fptosi,bf16=fptosi,f32=fptosi,f64=fptosi,bool=zext,i8=sext,i16=sext,i32=sext,i64=sext,u8=zext,u16=zext,u32=zext,u64=zext"), r_lcb("u8", S.uint8(), "void=NotImplementedError,f16=fptoui,bf16=fptoui,f32=fptoui,f64=fptoui,bool=zext,i8=sext,i16=trunc,i32=trunc,i64=trunc,u8=zext,u16=trunc,u32=trunc,u64=trunc"), r_lcb("u16", S.uint16(), "void=NotImplementedError,f16=fptoui,bf16=fptoui,f32=fptoui,f64=fptoui,bool=zext,i8=sext,i16=sext,i32=trunc,i64=trunc,u8=zext,u16=zext,u32=trunc,u64=trunc"), r_lcb("u32", S.uint32(), "void=NotImplementedError,f16=fptoui,bf16=fptoui,f32=fptoui,f64=fptoui,bool=zext,i8=sext,i16=sext,i32=sext,i64=trunc,u8=zext,u16=zext,u32=zext,u64=trunc"), r_lcb("u64", S.uint64(), "void=NotImplementedError,f16=fptoui,bf16=fptoui,f32=fptoui,f64=fptoui,bool=zext,i8=sext,i16=sext,i32=sext,i64=sext,u8=zext,u16=zext,u32=zext,u64=zext")])

def r_lopf() -> String:
  String.concat([r("lop.flags", q1(ldt.flags()), "' nsz contract afn'"), r("lop.unsigned", lop.row(S.boolean()), "ADD=add,MUL=mul,TRUNCDIV=udiv,TRUNCMOD=urem,CMPLT=icmp ult,CMPNE=icmp ne,CMPEQ=icmp eq,OR=or,AND=and,XOR=xor,SHL=shl,SHR=lshr"), r("lop.unsigned.len", U32.show(oplen(lops.uf())), "12"), r("lop.signed", lop.row(S.int8()), "ADD=add nsw,MUL=mul,TRUNCDIV=sdiv,TRUNCMOD=srem,CMPLT=icmp slt,CMPNE=icmp ne,CMPEQ=icmp eq,OR=or,AND=and,XOR=xor,SHL=shl,SHR=ashr"), r("lop.signed.len", U32.show(oplen(lops.uf())), "12"), r("lop.float", lop.row(S.single()), "ADD=fadd nsz contract afn,MUL=fmul nsz contract afn,CMPLT=fcmp nsz contract afn olt,CMPNE=fcmp nsz contract afn une,CMPEQ=fcmp nsz contract afn oeq,FDIV=fdiv nsz contract afn"), r("lop.float.len", U32.show(oplen(lops.sf())), "6")])

def r_lopz() -> String:
  String.concat([r("lop.keys", unames(lop.keys()), "bool,u8,u16,u32,u64,i8,i16,i32,i64,fp8e4m3,fp8e5m2,fp8e4m3fnuz,fp8e5m2fnuz,f16,bf16,f32,f64"), r("lop.keys.len", U32.show(dtlen(lop.keys())), "17")])

def r_lops() -> String:
  String.concat([r_lop("fp8e4m3", S.fp8e4m3(), "ADD=fadd nsz contract afn,MUL=fmul nsz contract afn,CMPLT=fcmp nsz contract afn olt,CMPNE=fcmp nsz contract afn une,CMPEQ=fcmp nsz contract afn oeq,FDIV=fdiv nsz contract afn"), r_lop("fp8e5m2", S.fp8e5m2(), "ADD=fadd nsz contract afn,MUL=fmul nsz contract afn,CMPLT=fcmp nsz contract afn olt,CMPNE=fcmp nsz contract afn une,CMPEQ=fcmp nsz contract afn oeq,FDIV=fdiv nsz contract afn"), r_lop("fp8e4m3fnuz", S.fp8e4m3fnuz(), "ADD=fadd nsz contract afn,MUL=fmul nsz contract afn,CMPLT=fcmp nsz contract afn olt,CMPNE=fcmp nsz contract afn une,CMPEQ=fcmp nsz contract afn oeq,FDIV=fdiv nsz contract afn"), r_lop("fp8e5m2fnuz", S.fp8e5m2fnuz(), "ADD=fadd nsz contract afn,MUL=fmul nsz contract afn,CMPLT=fcmp nsz contract afn olt,CMPNE=fcmp nsz contract afn une,CMPEQ=fcmp nsz contract afn oeq,FDIV=fdiv nsz contract afn"), r_lop("f16", S.half(), "ADD=fadd nsz contract afn,MUL=fmul nsz contract afn,CMPLT=fcmp nsz contract afn olt,CMPNE=fcmp nsz contract afn une,CMPEQ=fcmp nsz contract afn oeq,FDIV=fdiv nsz contract afn"), r_lop("bf16", S.bfloat16(), "ADD=fadd nsz contract afn,MUL=fmul nsz contract afn,CMPLT=fcmp nsz contract afn olt,CMPNE=fcmp nsz contract afn une,CMPEQ=fcmp nsz contract afn oeq,FDIV=fdiv nsz contract afn"), r_lop("f32", S.single(), "ADD=fadd nsz contract afn,MUL=fmul nsz contract afn,CMPLT=fcmp nsz contract afn olt,CMPNE=fcmp nsz contract afn une,CMPEQ=fcmp nsz contract afn oeq,FDIV=fdiv nsz contract afn"), r_lop("f64", S.double(), "ADD=fadd nsz contract afn,MUL=fmul nsz contract afn,CMPLT=fcmp nsz contract afn olt,CMPNE=fcmp nsz contract afn une,CMPEQ=fcmp nsz contract afn oeq,FDIV=fdiv nsz contract afn"), r_lop("u8", S.uint8(), "ADD=add,MUL=mul,TRUNCDIV=udiv,TRUNCMOD=urem,CMPLT=icmp ult,CMPNE=icmp ne,CMPEQ=icmp eq,OR=or,AND=and,XOR=xor,SHL=shl,SHR=lshr"), r_lop("u16", S.uint16(), "ADD=add,MUL=mul,TRUNCDIV=udiv,TRUNCMOD=urem,CMPLT=icmp ult,CMPNE=icmp ne,CMPEQ=icmp eq,OR=or,AND=and,XOR=xor,SHL=shl,SHR=lshr"), r_lop("u32", S.uint32(), "ADD=add,MUL=mul,TRUNCDIV=udiv,TRUNCMOD=urem,CMPLT=icmp ult,CMPNE=icmp ne,CMPEQ=icmp eq,OR=or,AND=and,XOR=xor,SHL=shl,SHR=lshr"), r_lop("u64", S.uint64(), "ADD=add,MUL=mul,TRUNCDIV=udiv,TRUNCMOD=urem,CMPLT=icmp ult,CMPNE=icmp ne,CMPEQ=icmp eq,OR=or,AND=and,XOR=xor,SHL=shl,SHR=lshr"), r_lop("i8", S.int8(), "ADD=add nsw,MUL=mul,TRUNCDIV=sdiv,TRUNCMOD=srem,CMPLT=icmp slt,CMPNE=icmp ne,CMPEQ=icmp eq,OR=or,AND=and,XOR=xor,SHL=shl,SHR=ashr"), r_lop("i16", S.int16(), "ADD=add nsw,MUL=mul,TRUNCDIV=sdiv,TRUNCMOD=srem,CMPLT=icmp slt,CMPNE=icmp ne,CMPEQ=icmp eq,OR=or,AND=and,XOR=xor,SHL=shl,SHR=ashr"), r_lop("i32", S.int32(), "ADD=add nsw,MUL=mul,TRUNCDIV=sdiv,TRUNCMOD=srem,CMPLT=icmp slt,CMPNE=icmp ne,CMPEQ=icmp eq,OR=or,AND=and,XOR=xor,SHL=shl,SHR=ashr"), r_lop("i64", S.int64(), "ADD=add nsw,MUL=mul,TRUNCDIV=sdiv,TRUNCMOD=srem,CMPLT=icmp slt,CMPNE=icmp ne,CMPEQ=icmp eq,OR=or,AND=and,XOR=xor,SHL=shl,SHR=ashr"), r_lop("bool", S.boolean(), "ADD=add,MUL=mul,TRUNCDIV=udiv,TRUNCMOD=urem,CMPLT=icmp ult,CMPNE=icmp ne,CMPEQ=icmp eq,OR=or,AND=and,XOR=xor,SHL=shl,SHR=lshr")])

def r_lopos() -> String:
  String.concat([r_lopo("ADD", O.OpsADD{}, "fp8e4m3=fadd nsz contract afn,fp8e5m2=fadd nsz contract afn,fp8e4m3fnuz=fadd nsz contract afn,fp8e5m2fnuz=fadd nsz contract afn,f16=fadd nsz contract afn,bf16=fadd nsz contract afn,f32=fadd nsz contract afn,f64=fadd nsz contract afn,u8=add,u16=add,u32=add,u64=add,i8=add nsw,i16=add nsw,i32=add nsw,i64=add nsw,bool=add"), r_lopo("MUL", O.OpsMUL{}, "fp8e4m3=fmul nsz contract afn,fp8e5m2=fmul nsz contract afn,fp8e4m3fnuz=fmul nsz contract afn,fp8e5m2fnuz=fmul nsz contract afn,f16=fmul nsz contract afn,bf16=fmul nsz contract afn,f32=fmul nsz contract afn,f64=fmul nsz contract afn,u8=mul,u16=mul,u32=mul,u64=mul,i8=mul,i16=mul,i32=mul,i64=mul,bool=mul"), r_lopo("TRUNCDIV", O.OpsTRUNCDIV{}, "u8=udiv,u16=udiv,u32=udiv,u64=udiv,i8=sdiv,i16=sdiv,i32=sdiv,i64=sdiv,bool=udiv"), r_lopo("TRUNCMOD", O.OpsTRUNCMOD{}, "u8=urem,u16=urem,u32=urem,u64=urem,i8=srem,i16=srem,i32=srem,i64=srem,bool=urem"), r_lopo("CMPLT", O.OpsCMPLT{}, "fp8e4m3=fcmp nsz contract afn olt,fp8e5m2=fcmp nsz contract afn olt,fp8e4m3fnuz=fcmp nsz contract afn olt,fp8e5m2fnuz=fcmp nsz contract afn olt,f16=fcmp nsz contract afn olt,bf16=fcmp nsz contract afn olt,f32=fcmp nsz contract afn olt,f64=fcmp nsz contract afn olt,u8=icmp ult,u16=icmp ult,u32=icmp ult,u64=icmp ult,i8=icmp slt,i16=icmp slt,i32=icmp slt,i64=icmp slt,bool=icmp ult"), r_lopo("CMPNE", O.OpsCMPNE{}, "fp8e4m3=fcmp nsz contract afn une,fp8e5m2=fcmp nsz contract afn une,fp8e4m3fnuz=fcmp nsz contract afn une,fp8e5m2fnuz=fcmp nsz contract afn une,f16=fcmp nsz contract afn une,bf16=fcmp nsz contract afn une,f32=fcmp nsz contract afn une,f64=fcmp nsz contract afn une,u8=icmp ne,u16=icmp ne,u32=icmp ne,u64=icmp ne,i8=icmp ne,i16=icmp ne,i32=icmp ne,i64=icmp ne,bool=icmp ne"), r_lopo("CMPEQ", O.OpsCMPEQ{}, "fp8e4m3=fcmp nsz contract afn oeq,fp8e5m2=fcmp nsz contract afn oeq,fp8e4m3fnuz=fcmp nsz contract afn oeq,fp8e5m2fnuz=fcmp nsz contract afn oeq,f16=fcmp nsz contract afn oeq,bf16=fcmp nsz contract afn oeq,f32=fcmp nsz contract afn oeq,f64=fcmp nsz contract afn oeq,u8=icmp eq,u16=icmp eq,u32=icmp eq,u64=icmp eq,i8=icmp eq,i16=icmp eq,i32=icmp eq,i64=icmp eq,bool=icmp eq"), r_lopo("OR", O.OpsOR{}, "u8=or,u16=or,u32=or,u64=or,i8=or,i16=or,i32=or,i64=or,bool=or"), r_lopo("AND", O.OpsAND{}, "u8=and,u16=and,u32=and,u64=and,i8=and,i16=and,i32=and,i64=and,bool=and"), r_lopo("XOR", O.OpsXOR{}, "u8=xor,u16=xor,u32=xor,u64=xor,i8=xor,i16=xor,i32=xor,i64=xor,bool=xor"), r_lopo("SHL", O.OpsSHL{}, "u8=shl,u16=shl,u32=shl,u64=shl,i8=shl,i16=shl,i32=shl,i64=shl,bool=shl"), r_lopo("SHR", O.OpsSHR{}, "u8=lshr,u16=lshr,u32=lshr,u64=lshr,i8=ashr,i16=ashr,i32=ashr,i64=ashr,bool=lshr"), r_lopo("FDIV", O.OpsFDIV{}, "fp8e4m3=fdiv nsz contract afn,fp8e5m2=fdiv nsz contract afn,fp8e4m3fnuz=fdiv nsz contract afn,fp8e5m2fnuz=fdiv nsz contract afn,f16=fdiv nsz contract afn,bf16=fdiv nsz contract afn,f32=fdiv nsz contract afn,f64=fdiv nsz contract afn")])

def r_consts() -> String:
  String.concat([r("llvm.string_rewrite", "ABSENT", "ABSENT"), r("Renderer.suffix", q1(Llvm.suffix(Renderer_of())), "''"), r("Renderer.has_local", bs(Llvm.has_local(Renderer_of())), "True"), r("Renderer.has_shared", bs(Llvm.has_shared(Renderer_of())), "True"), r("Renderer.global_max", ushow(Llvm.gmax(Renderer_of())), "2415919103,2415919103,2415919103"), r("Renderer.local_max", ushow(Llvm.lmax(Renderer_of())), "2415919103,2415919103,2415919103"), r("Renderer.global_prod_max", pmax(Renderer_of()), "None"), r("Renderer.shared_max", U32.show(Llvm.smax(Renderer_of())), "32768"), r("llvm.has_local", bs(Llvm.has_local(llvm_of())), "True"), r("llvm.abi", abi_str(Llvm.has_abi(llvm_of()), Llvm.abi(llvm_of())), "AttributeError"), r("llvm.suffix", q1(Llvm.suffix(llvm_of())), "''"), r("llvm.global_max", ushow(Llvm.gmax(llvm_of())), "2415919103,2415919103,2415919103"), r("llvm.local_max", ushow(Llvm.lmax(llvm_of())), "2415919103,2415919103,2415919103"), r("llvm.global_prod_max", pmax(llvm_of()), "None"), r("llvm.shared_max", U32.show(Llvm.smax(llvm_of())), "32768"), r("llvm.code_for_op", opnames(cfo()), "ADD,AND,TRUNCDIV,TRUNCMOD,CMPEQ,CMPLT,CMPNE,EXP2,FDIV,LOG2,MUL,OR,SHL,SHR,SQRT,XOR"), r("llvm.code_for_op.len", U32.show(oplen(cfo())), "16"), r("cpullvm.has_local", bs(Llvm.has_local(cpullvm_of())), "False"), r("cpullvm.abi", abi_str(Llvm.has_abi(cpullvm_of()), Llvm.abi(cpullvm_of())), "None"), r("cpullvm.suffix", q1(Llvm.suffix(cpullvm_of())), "''"), r("cpullvm.global_max", ushow(Llvm.gmax(cpullvm_of())), "1,0,0"), r("cpullvm.local_max", ushow(Llvm.lmax(cpullvm_of())), "2415919103,2415919103,2415919103"), r("cpullvm.global_prod_max", pmax(cpullvm_of()), "None"), r("cpullvm.shared_max", U32.show(Llvm.smax(cpullvm_of())), "32768"), r("cpullvm.code_for_op", opnames(cfo()), "ADD,AND,TRUNCDIV,TRUNCMOD,CMPEQ,CMPLT,CMPNE,EXP2,FDIV,LOG2,MUL,OR,SHL,SHR,SQRT,XOR"), r("cpullvm.code_for_op.len", U32.show(oplen(cfo())), "16"), r("amd.has_local", bs(Llvm.has_local(amd_of())), "True"), r("amd.abi", abi_str(Llvm.has_abi(amd_of()), Llvm.abi(amd_of())), "amdgpu_kernel"), r("amd.suffix", q1(Llvm.suffix(amd_of())), "''"), r("amd.global_max", ushow(Llvm.gmax(amd_of())), "2147483647,65535,65535"), r("amd.local_max", ushow(Llvm.lmax(amd_of())), "2415919103,2415919103,2415919103"), r("amd.global_prod_max", pmax(amd_of()), "4294967295,4294967295,4294967295"), r("amd.shared_max", U32.show(Llvm.smax(amd_of())), "65536"), r("amd.code_for_op", opnames(cfo()), "ADD,AND,TRUNCDIV,TRUNCMOD,CMPEQ,CMPLT,CMPNE,EXP2,FDIV,LOG2,MUL,OR,SHL,SHR,SQRT,XOR"), r("amd.code_for_op.len", U32.show(oplen(cfo())), "16"), r("llvm_intrinsics", intr_names(), "SQRT=sqrt,LOG2=log2,EXP2=exp2"), r("code_for_workitem g 0", wi(False{}, 0), "tail call i32 @llvm.amdgcn.workgroup.id.x()"), r("code_for_workitem g 1", wi(False{}, 1), "tail call i32 @llvm.amdgcn.workgroup.id.y()"), r("code_for_workitem g 2", wi(False{}, 2), "tail call i32 @llvm.amdgcn.workgroup.id.z()"), r("code_for_workitem l 0", wi(True{}, 0), "tail call i32 @llvm.amdgcn.workitem.id.x()"), r("code_for_workitem l 1", wi(True{}, 1), "tail call i32 @llvm.amdgcn.workitem.id.y()"), r("code_for_workitem l 2", wi(True{}, 2), "tail call i32 @llvm.amdgcn.workitem.id.z()"), r("barrier.lines", U32.show(slen(barrier())), "4"), r("barrier[0]", nth(barrier(), 0), "fence syncscope(\"workgroup\") release"), r("barrier[1]", nth(barrier(), 1), "tail call void @llvm.amdgcn.s.barrier()"), r("barrier[2]", nth(barrier(), 2), "fence syncscope(\"workgroup\") acquire"), r("barrier[3]", nth(barrier(), 3), "")])

def r_sds() -> String:
  String.concat([r_sdb("bf16,bool,f16,f32,f64,fp8e4m3,fp8e4m3fnuz,fp8e5m2,fp8e5m2fnuz,i16,i32,i64,i8,u16,u32,u64,u8"), r_sdcpu("LLVM osx True", False{}, "bool,f16,f32,f64,i16,i32,i64,i8,u16,u32,u64,u8"), r_sdcpu("LLVM osx False", False{}, "bool,f16,f32,f64,i16,i32,i64,i8,u16,u32,u64,u8"), r_sdcpu("x86_64 osx True", True{}, "bf16,bool,f16,f32,f64,i16,i32,i64,i8,u16,u32,u64,u8"), r_sdcpu("x86_64 osx False", True{}, "bf16,bool,f16,f32,f64,i16,i32,i64,i8,u16,u32,u64,u8"), r_sdcpu("arm osx True", True{}, "bf16,bool,f16,f32,f64,i16,i32,i64,i8,u16,u32,u64,u8"), r_sdcpu("arm osx False", True{}, "bf16,bool,f16,f32,f64,i16,i32,i64,i8,u16,u32,u64,u8"), r_sdcpu("riscv64 osx True", False{}, "bool,f16,f32,f64,i16,i32,i64,i8,u16,u32,u64,u8"), r_sdcpu("riscv64 osx False", False{}, "bool,f16,f32,f64,i16,i32,i64,i8,u16,u32,u64,u8"), r_sdamd("gfx1100", "bf16,bool,f16,f32,f64,i16,i32,i64,i8,u16,u32,u64,u8"), r_sdamd("gfx942", "bf16,bool,f16,f32,f64,fp8e4m3fnuz,fp8e5m2fnuz,i16,i32,i64,i8,u16,u32,u64,u8"), r_sdamd("gfx1200", "bf16,bool,f16,f32,f64,fp8e4m3,fp8e5m2,i16,i32,i64,i8,u16,u32,u64,u8"), r_sdamd("gfx1201", "bf16,bool,f16,f32,f64,fp8e4m3,fp8e5m2,i16,i32,i64,i8,u16,u32,u64,u8")])

def r_nms() -> String:
  String.concat([r_nm("param 0", 0, "%data0"), r_nm("param 3", 3, "%data3"), r_nm("param 7", 7, "%data7"), r_nmbuf("global", False{}, 5, "%reg_5"), r_nmbuf("local", True{}, 5, "%local_5"), r_nmbuf("reg", False{}, 5, "%reg_5"), r_nmbuf("alu", False{}, 5, "%reg_5")])

def r_geps() -> String:
  String.concat([r_gep("%v3 f32x1 i32", "%v3", S.single(), 1, "%data0", S.int32(), "%v2", "  %v3 = getelementptr inbounds float, float* %data0, i32 %v2"), r_gep("%v0 f32x4 i64", "%v0", S.single(), 4, "%reg_1", S.int64(), "%v1", "  %v0 = getelementptr inbounds <4 x float>, <4 x float>* %reg_1, i64 %v1"), r_gep("%v7 f16x1 u32", "%v7", S.half(), 1, "%local_2", S.uint32(), "%v6", "  %v7 = getelementptr inbounds half, half* %local_2, i32 %v6"), r_gep("%v9 bf16x8 u64", "%v9", S.bfloat16(), 8, "%data1", S.uint64(), "%v8", "  %v9 = getelementptr inbounds <8 x bfloat>, <8 x bfloat>* %data1, i64 %v8")])

def r_fps() -> String:
  String.concat([r("fp8 prefix none", U32.show(slen(fp8_prefix(False{}, "240.0"))), "0"), r("fp8 prefix lines", U32.show(slen(fp8_prefix(True{}, "240.0"))), "28"), r("fp8 prefix[0]", nth(fp8_prefix(True{}, "240.0"), 0), "define i8 @f32_to_fp8(float %val, i1 %is_bf8) {"), r("fp8 prefix[1]", nth(fp8_prefix(True{}, "240.0"), 1), "entry:"), r("fp8 prefix[2]", nth(fp8_prefix(True{}, "240.0"), 2), "  %ival = bitcast float %val to i32"), r("fp8 prefix[3]", nth(fp8_prefix(True{}, "240.0"), 3), "  %exp = and i32 %ival, 2139095040"), r("fp8 prefix[4]", nth(fp8_prefix(True{}, "240.0"), 4), "  %is_special = icmp eq i32 %exp, 2139095040"), r("fp8 prefix[5]", nth(fp8_prefix(True{}, "240.0"), 5), "br i1 %is_special, label %select_clip, label %clip"), r("fp8 prefix[6]", nth(fp8_prefix(True{}, "240.0"), 6), "clip:"), r("fp8 prefix[7]", nth(fp8_prefix(True{}, "240.0"), 7), "  br i1 %is_bf8, label %bf8_clip, label %fp8_clip"), r("fp8 prefix[8]", nth(fp8_prefix(True{}, "240.0"), 8), "bf8_clip:"), r("fp8 prefix[9]", nth(fp8_prefix(True{}, "240.0"), 9), "  %clamped_bf8 = call float @llvm.amdgcn.fmed3.f32(float %val, float 57344.0, float -57344.0)"), r("fp8 prefix[10]", nth(fp8_prefix(True{}, "240.0"), 10), "  br label %select_clip"), r("fp8 prefix[11]", nth(fp8_prefix(True{}, "240.0"), 11), "fp8_clip:"), r("fp8 prefix[12]", nth(fp8_prefix(True{}, "240.0"), 12), "  %clamped_fp8 = call float @llvm.amdgcn.fmed3.f32(float %val, float 240.0, float -240.0)    "), r("fp8 prefix[13]", nth(fp8_prefix(True{}, "240.0"), 13), "  br label %select_clip"), r("fp8 prefix[14]", nth(fp8_prefix(True{}, "240.0"), 14), "select_clip:"), r("fp8 prefix[15]", nth(fp8_prefix(True{}, "240.0"), 15), "  %phi_val = phi float [%val, %entry], [%clamped_bf8, %bf8_clip], [%clamped_fp8, %fp8_clip]"), r("fp8 prefix[16]", nth(fp8_prefix(True{}, "240.0"), 16), "  br i1 %is_bf8, label %do_bf8, label %do_fp8"), r("fp8 prefix[17]", nth(fp8_prefix(True{}, "240.0"), 17), "do_bf8:"), r("fp8 prefix[18]", nth(fp8_prefix(True{}, "240.0"), 18), "  %packed_bf8 = call i32 @llvm.amdgcn.cvt.pk.bf8.f32(float %phi_val, float %phi_val, i32 0, i1 false)"), r("fp8 prefix[19]", nth(fp8_prefix(True{}, "240.0"), 19), "  br label %exit"), r("fp8 prefix[20]", nth(fp8_prefix(True{}, "240.0"), 20), "do_fp8:"), r("fp8 prefix[21]", nth(fp8_prefix(True{}, "240.0"), 21), "  %packed_fp8 = call i32 @llvm.amdgcn.cvt.pk.fp8.f32(float %phi_val, float %phi_val, i32 0, i1 false)"), r("fp8 prefix[22]", nth(fp8_prefix(True{}, "240.0"), 22), "  br label %exit"), r("fp8 prefix[23]", nth(fp8_prefix(True{}, "240.0"), 23), "exit:"), r("fp8 prefix[24]", nth(fp8_prefix(True{}, "240.0"), 24), "  %packed = phi i32 [%packed_bf8, %do_bf8], [%packed_fp8, %do_fp8]"), r("fp8 prefix[25]", nth(fp8_prefix(True{}, "240.0"), 25), "  %trunc = trunc i32 %packed to i8"), r("fp8 prefix[26]", nth(fp8_prefix(True{}, "240.0"), 26), "  ret i8 %trunc"), r("fp8 prefix[27]", nth(fp8_prefix(True{}, "240.0"), 27), "}"), r("f32show 240.0", F32.show(240.0), "BEND-ONLY")])

def r_stage1() -> String:
  String.concat([r_ldts(), r_lcas(), r_lcbs(), r_lopf(), r_lops(), r_lopos(), r_lopz(), r_consts(),
    r_sds(), r_nms(), r_geps(), r_fps()])

# `any(u.dtype in dtypes.fp8s for u in uops)` (llvmir.py:252) and a reader that
