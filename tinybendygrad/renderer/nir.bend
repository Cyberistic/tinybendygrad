# tinybendygrad/renderer/nir.bend -- tinygrad/renderer/nir.py

# `tinygrad/runtime/autogen/mesa.py:5375` -- and `dll` is the LAZY `c.DLL` of

import Base
import ./__init__.bend as R
import ./../uop/ops.bend as O
import ./../LAWS/spec.bend as S

# THE GATE PRIMITIVES. Same shape as `nir_llvmir.bend`'s: a row is a VALUE, so a

def r(+nm: String, +got: String, +want: String) -> String:
  String.concat([nm, " = [", got, "]   py=[", want, "]\n"])

def rd(+nm: String, +got: String) -> String: r(nm, got, got)

def b2s(+x: Bool) -> String: Bool.pick(String, x, "True", "False")

def dtn(+d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}: nm

def all_fp8() -> List<&2, S.Dt>: [S.fp8e4m3(), S.fp8e5m2(), S.fp8e4m3fnuz(), S.fp8e5m2fnuz()]

def all_float() -> List<&2, S.Dt>:
  List.append(&2, S.Dt, all_fp8(), [S.half(), S.bfloat16(), S.single(), S.double()])

def all_uint() -> List<&2, S.Dt>: [S.uint8(), S.uint16(), S.uint32(), S.uint64()]

def all_sint() -> List<&2, S.Dt>: [S.int8(), S.int16(), S.int32(), S.int64()]

def all_int() -> List<&2, S.Dt>: List.append(&2, S.Dt, all_uint(), all_sint())

def all_of() -> List<&2, S.Dt>:
  List.append(&2, S.Dt, List.append(&2, S.Dt, all_float(), all_int()), [S.boolean()])

def all_out() -> List<&2, S.Dt>: [S.void(), S.weakint(), S.weakfloat(), S.index()]

def jgo(+xs: List<&2, String>, acc: String) -> String:
  match xs:
    case Nil{}: acc
    case h <> +t: jgo(t, String.concat([acc, ",", h]))

def join(+xs: List<&2, String>) -> String:
  match xs:
    case Nil{}: ""
    case h <> +t: jgo(t, h)

# the three set-membership tests, and they are not `S.Dt`'s.

def c.cls_uint(cls: S.Cls) -> Bool:
  match cls:
    case S.CUint{}: True{}
    case _: False{}

def c.cls_int(cls: S.Cls) -> Bool:
  match cls:
    case S.CSint{}: True{}
    case S.CUint{}: True{}
    case _: False{}

def c.cls_float(cls: S.Cls) -> Bool:
  match cls:
    case S.CFloat{}: True{}
    case _: False{}

def c.in_uints(d: S.Dt) -> Bool:
  match d:
    case S.Dt{pri, bits, cls, nm}: c.cls_uint(cls)

def c.in_ints(d: S.Dt) -> Bool:
  match d:
    case S.Dt{pri, bits, cls, nm}: c.cls_int(cls)

def c.in_floats(d: S.Dt) -> Bool:
  match d:
    case S.Dt{pri, bits, cls, nm}: c.cls_float(cls)

# `c(t, u)` -- nir.py:26. FOUR arms, and the fourth is the reach for `bool`,
def c.arm3(d: S.Dt, is_float: Bool) -> String:
  match is_float:
    case True{}: "f"
    case False{}: "b"

def c.arm2(+d: S.Dt, is_int: Bool) -> String:
  match is_int:
    case True{}: "i"
    case False{}: c.arm3(d, c.in_floats(d))

def c.arm1(+d: S.Dt, is_uint: Bool) -> String:
  match is_uint:
    case True{}: "u"
    case False{}: c.arm2(d, c.in_ints(d))

def c(+d: S.Dt, unsigned: Bool) -> String: c.arm1(d, Bool.and(c.in_uints(d), unsigned))

# THE THREE ALU OP TABLES -- nir.py:19-23.

def op_const(nm: String) -> U32:
  match nm:
    case "iadd": 306
    case "imul": 338
    case "udiv": 427
    case "umod": 451
    case "ult": 441
    case "ilt": 326
    case "ine": 344
    case "ieq": 314
    case "ior": 353
    case "iand": 309
    case "ixor": 361
    case "bcsel": 115
    case "umax": 447
    case "imax": 334
    case "ishl": 356
    case "ushr": 479
    case "ishr": 357
    case "idiv": 313
    case "irem": 354
    case "fadd": 177
    case "fmul": 253
    case "flt": 240
    case "fneu": 260
    case "feq": 213
    case "fdiv": 198
    case "frcp": 270
    case "fmax": 248
    case "ftrunc": 288
    case "fsin": 279
    case "fexp2": 221
    case "flog2": 238
    case "fsqrt": 283
    case "mov": 365
    case "vec2": 484
    case "vec3": 485
    case "vec4": 486
    case "vec5": 487
    case "vec8": 488
    case "vec16": 483
    case "b2b1": 28
    case "b2f16": 32
    case "b2f32": 33
    case "b2f64": 34
    case "b2i8": 39
    case "b2i16": 36
    case "b2i32": 37
    case "b2i64": 38
    case "f2f16": 156
    case "f2f32": 159
    case "f2f64": 160
    case "f2i8": 166
    case "f2i16": 163
    case "f2i32": 164
    case "f2i64": 165
    case "f2u8": 173
    case "f2u16": 170
    case "f2u32": 171
    case "f2u64": 172
    case "i2f16": 293
    case "i2f32": 294
    case "i2f64": 295
    case "i2i8": 301
    case "i2i16": 298
    case "i2i32": 299
    case "i2i64": 300
    case "u2f16": 411
    case "u2f32": 412
    case "u2f64": 413
    case "u2u8": 419
    case "u2u16": 416
    case "u2u32": 417
    case "u2u64": 418
    case _: 0

def op_present(nm: String) -> Bool:
  match nm:
    case "b2b1": True{}
    case "b2f16": True{}
    case "b2f32": True{}
    case "b2f64": True{}
    case "b2i8": True{}
    case "b2i16": True{}
    case "b2i32": True{}
    case "b2i64": True{}
    case "f2f16": True{}
    case "f2f32": True{}
    case "f2f64": True{}
    case "f2i8": True{}
    case "f2i16": True{}
    case "f2i32": True{}
    case "f2i64": True{}
    case "f2u8": True{}
    case "f2u16": True{}
    case "f2u32": True{}
    case "f2u64": True{}
    case "i2f16": True{}
    case "i2f32": True{}
    case "i2f64": True{}
    case "i2i8": True{}
    case "i2i16": True{}
    case "i2i32": True{}
    case "i2i64": True{}
    case "u2f16": True{}
    case "u2f32": True{}
    case "u2f64": True{}
    case "u2u8": True{}
    case "u2u16": True{}
    case "u2u32": True{}
    case "u2u64": True{}
    case "iadd": True{}
    case "imul": True{}
    case "udiv": True{}
    case "umod": True{}
    case "ult": True{}
    case "ilt": True{}
    case "ine": True{}
    case "ieq": True{}
    case "ior": True{}
    case "iand": True{}
    case "ixor": True{}
    case "bcsel": True{}
    case "umax": True{}
    case "imax": True{}
    case "ishl": True{}
    case "ushr": True{}
    case "ishr": True{}
    case "idiv": True{}
    case "irem": True{}
    case "fadd": True{}
    case "fmul": True{}
    case "flt": True{}
    case "fneu": True{}
    case "feq": True{}
    case "fdiv": True{}
    case "frcp": True{}
    case "fmax": True{}
    case "ftrunc": True{}
    case "fsin": True{}
    case "fexp2": True{}
    case "flog2": True{}
    case "mov": True{}
    case "vec2": True{}
    case "vec3": True{}
    case "vec4": True{}
    case "vec5": True{}
    case "vec8": True{}
    case "vec16": True{}
    case _: False{}

def u_aop(op: O.Op) -> String:
  match op:
    case O.OpsADD{}: "iadd"
    case O.OpsMUL{}: "imul"
    case O.OpsTRUNCDIV{}: "udiv"
    case O.OpsTRUNCMOD{}: "umod"
    case O.OpsCMPLT{}: "ult"
    case O.OpsCMPNE{}: "ine"
    case O.OpsCMPEQ{}: "ieq"
    case O.OpsOR{}: "ior"
    case O.OpsAND{}: "iand"
    case O.OpsXOR{}: "ixor"
    case O.OpsWHERE{}: "bcsel"
    case O.OpsMAX{}: "umax"
    case O.OpsSHL{}: "ishl"
    case O.OpsSHR{}: "ushr"
    case _: ""

def s_aop(op: O.Op) -> String:
  match op:
    case O.OpsADD{}: "iadd"
    case O.OpsMUL{}: "imul"
    case O.OpsTRUNCDIV{}: "idiv"
    case O.OpsTRUNCMOD{}: "irem"
    case O.OpsCMPLT{}: "ilt"
    case O.OpsCMPNE{}: "ine"
    case O.OpsCMPEQ{}: "ieq"
    case O.OpsOR{}: "ior"
    case O.OpsAND{}: "iand"
    case O.OpsXOR{}: "ixor"
    case O.OpsWHERE{}: "bcsel"
    case O.OpsMAX{}: "imax"
    case O.OpsSHL{}: "ishl"
    case O.OpsSHR{}: "ishr"
    case _: ""

def f_aop(op: O.Op) -> String:
  match op:
    case O.OpsADD{}: "fadd"
    case O.OpsMUL{}: "fmul"
    case O.OpsCMPLT{}: "flt"
    case O.OpsCMPNE{}: "fneu"
    case O.OpsCMPEQ{}: "feq"
    case O.OpsFDIV{}: "fdiv"
    case O.OpsRECIP{}: "frcp"
    case O.OpsMAX{}: "fmax"
    case O.OpsTRUNC{}: "ftrunc"
    case O.OpsSIN{}: "fsin"
    case O.OpsEXP2{}: "fexp2"
    case O.OpsLOG2{}: "flog2"
    case O.OpsSQRT{}: "fsqrt"
    case _: ""

# `aop` -- nir.py:24. `{{x:u_aop for x in (dtypes.bool,)+dtypes.uints},
def aop_kind.u(is_unsigned: Bool) -> U32:
  match is_unsigned:
    case True{}: 0
    case False{}: 1

def aop_kind.f(+d: S.Dt, is_float: Bool) -> U32:
  match is_float:
    case True{}: 2
    case False{}: aop_kind.u(Bool.or(c.in_uints(d), S.Dt.is_bool(d)))

def aop_kind(+d: S.Dt) -> U32: aop_kind.f(d, c.in_floats(d))

# THE FOURTEEN OP NAMES, IN `u_aop`'s OWN ORDER (nir.py:19-20). The oracle emits
def u_ops() -> List<&2, String>: ["ADD","MUL","TRUNCDIV","TRUNCMOD","CMPLT","CMPNE","CMPEQ","OR","AND","XOR","WHERE","MAX","SHL","SHR"]

def f_ops() -> List<&2, String>: ["ADD","MUL","CMPLT","CMPNE","CMPEQ","FDIV","RECIP","MAX","TRUNC","SIN","EXP2","LOG2","SQRT"]

def op_of(nm: String) -> O.Op:
  match nm:
    case "ADD": O.OpsADD{}
    case "MUL": O.OpsMUL{}
    case "TRUNCDIV": O.OpsTRUNCDIV{}
    case "TRUNCMOD": O.OpsTRUNCMOD{}
    case "CMPLT": O.OpsCMPLT{}
    case "CMPNE": O.OpsCMPNE{}
    case "CMPEQ": O.OpsCMPEQ{}
    case "OR": O.OpsOR{}
    case "AND": O.OpsAND{}
    case "XOR": O.OpsXOR{}
    case "WHERE": O.OpsWHERE{}
    case "MAX": O.OpsMAX{}
    case "SHL": O.OpsSHL{}
    case "SHR": O.OpsSHR{}
    case "FDIV": O.OpsFDIV{}
    case "RECIP": O.OpsRECIP{}
    case "TRUNC": O.OpsTRUNC{}
    case "SIN": O.OpsSIN{}
    case "EXP2": O.OpsEXP2{}
    case "LOG2": O.OpsLOG2{}
    case "SQRT": O.OpsSQRT{}
    # and answer "". `OpsCONST` is also the op `render` skips at nir.py:193.
    case _: O.OpsCONST{}

# `glsl_type` -- nir.py:14-16. THE SYMBOL NAME is computed, not looked up:

def glsl_sym4.of3(d: S.Dt, is_half: Bool) -> String:
  match is_half:
    case True{}: "glsl_type_builtin_float16_t"
    case False{}: Bool.pick(String, R.is_named(d, "bool"), "glsl_type_builtin_uint8_t", "?")

def glsl_sym4.of2(+d: S.Dt, is_float: Bool) -> String:
  match is_float:
    case True{}: "glsl_type_builtin_float"
    case False{}: glsl_sym4.of3(d, R.is_named(d, "f16"))

def glsl_sym4.of(+d: S.Dt, is_double: Bool) -> String:
  match is_double:
    case True{}: "glsl_type_builtin_double"
    case False{}: glsl_sym4.of2(d, R.is_named(d, "f32"))

def glsl_sym4(+d: S.Dt) -> String: glsl_sym4.of(d, R.is_named(d, "f64"))

def glsl_sym_int(+d: S.Dt) -> String:
  String.concat(["glsl_type_builtin_", Bool.pick(String, c.in_uints(d), "u", ""), "int",
    Bool.pick(String, U32.is_eq(S.Dt.bits(d), 32), "", String.concat([U32.show(S.Dt.bits(d)), "_t"]))])

def glsl_keyed.of(+d: S.Dt, is_int: Bool) -> Bool:
  match is_int:
    case True{}: True{}
    case False{}: R.is_named(d, "f64") || R.is_named(d, "f32") || R.is_named(d, "f16") || R.is_named(d, "bool")

def glsl_keyed(+d: S.Dt) -> Bool: glsl_keyed.of(d, c.in_ints(d))

def glsl_sym.of(d: S.Dt, is_int: Bool) -> String:
  match is_int:
    case True{}: glsl_sym_int(d)
    case False{}: glsl_sym4(d)

def glsl_sym.keyed(+d: S.Dt, keyed: Bool) -> String:
  match keyed:
    case True{}: glsl_sym.of(d, c.in_ints(d))
    case False{}: "?"

def glsl_sym(+d: S.Dt) -> String: glsl_sym.keyed(d, glsl_keyed(d))

# `g(s)` is `getattr(mesa, s)` (nir.py:11) and all twelve symbols are `in_dll`
def glsl_const(nm: String) -> String: "AttributeError:glsl_type_builtin_double"

def glsl_row(+d: S.Dt) -> String: String.concat([dtn(d), " -> ", glsl_sym(d), " ", glsl_const(glsl_sym(d))])

# `nalu` -- nir.py:38. `g(f"nir_build_alu{len(srcs)}")(b, g(f"nir_op_{op}"), *srcs)`.

# `scope(space)` -- nir.py:83.

def scope(space: S.Addr) -> String:
  match space:
    case S.AGlobal{}: "global"
    case S.ALocal{}: "shared"
    case S.AReg{}: "deref"
    case S.Aalu{}: "deref"

def is_reg(space: S.Addr) -> Bool:
  match space:
    case S.AReg{}: True{}
    case _: False{}

def is_global(space: S.Addr) -> Bool:
  match space:
    case S.AGlobal{}: True{}
    case _: False{}

# THE INTRINSIC ARITHMETIC -- nir.py:84-91. The oracle reaches these by calling

# `dtype.bitsize` (nir.py:73, :77); `nchannel` reads `src.bit_size` (nir.py:61),
def bit_size(d: S.Dt) -> U32: S.Dt.bits(d)

def def_bit_size(bits: U32) -> U32: bits

def load_nc(numel: U32) -> U32: numel
# `nstore`'s `nc` is the CONSTANT `1` (nir.py:84) -- not a thunk over the value
def store_nc() -> U32: 1

# -- nir.py:246.
def round_up(+x: U32, +y: U32) -> U32: U32.mul(U32.div(U32.add(x, U32.sub(y, 1)), y), y)

def padded_idx(+p: U32, +s: U32) -> U32: U32.add(round_up(p, s), s)

# THE RENDERER RECORD -- convention 1. `NIRRenderer` and its three subclasses

type Nir is Data:
  Nir{name: String, has_local: Bool, has_shared: Bool, g0: U32, g1: U32, g2: U32, l0: U32, l1: U32, l2: U32,
      shared_max: U32, drops_exp2: Bool, has_param: Bool, sd_kind: U32}

def Nir.drops_exp2(n: Nir) -> Bool:
  match n:
    case Nir{name, has_local, has_shared, g0, g1, g2, l0, l1, l2, shared_max, drops_exp2, has_param, sd_kind}: drops_exp2

def Nir.sd_kind(n: Nir) -> U32:
  match n:
    case Nir{name, has_local, has_shared, g0, g1, g2, l0, l1, l2, shared_max, drops_exp2, has_param, sd_kind}: sd_kind

# `supported_dtypes` -- nir.py:244, :253, :321. THREE OVERRIDES, and the
def sd.drop_base(+d: S.Dt) -> Bool:
  Bool.or(R.is_named(d, "fp8e4m3") || R.is_named(d, "fp8e5m2") ||
  R.is_named(d, "fp8e4m3fnuz") || R.is_named(d, "fp8e5m2fnuz"), R.is_named(d, "bf16"))

def sd.drop_nak.of(under: Bool, d: S.Dt) -> Bool:
  match under:
    case True{}: R.is_named(d, "f16")
    case False{}: False{}

def sd.drop_ir3(d: S.Dt) -> Bool: R.is_named(d, "f64")

def sd.by_kind(kind: U32, under53: Bool, d: S.Dt) -> Bool:
  match kind:
    case 1: sd.drop_nak.of(under53, d)
    case 2: sd.drop_ir3(d)
    case _: False{}

def sd.is_drop.of(kind: U32, base: Bool, under53: Bool, d: S.Dt) -> Bool:
  match base:
    case True{}: True{}
    case False{}: sd.by_kind(kind, under53, d)

def sd.is_drop(+n: Nir, arch: U32, +d: S.Dt) -> Bool:
  sd.is_drop.of(Nir.sd_kind(n), sd.drop_base(d), U32.is_lt(arch, 53), d)

def sd.go(+n: Nir, +arch: U32, ds: List<&2, S.Dt>, +acc: List<&2, S.Dt>) -> List<&2, S.Dt>:
  match ds:
    case Nil{}: acc
    case +d <> +t: sd.go(n, arch, t, Bool.pick(List<&2, S.Dt>, sd.is_drop(n, arch, d), acc, List.append(&2, S.Dt, acc, [d])))

def supported_dtypes(n: Nir, arch: U32) -> List<&2, S.Dt>: sd.go(n, arch, all_of(), Nil{})

def arch_off(nm: String) -> String:
  match nm:
    case "sm_52": "52"
    case "sm_53": "53"
    case "sm_120": "120"
    case "sm_86": "86"
    case "86": "86"
    case _: ""

# `int(arch[3:])` with NO string-to-Nat conversion available -- Base has no
def arch_int(nm: String) -> U32:
  match nm:
    case "sm_52": 52
    case "sm_53": 53
    case "sm_86": 86
    case "sm_120": 120
    case _: 0

# `code_for_op` -- nir.py:119 and :262.

def cfo.is(nm: String) -> Bool:
  match nm:
    case "ADD": True{}
    case "AND": True{}
    case "TRUNCDIV": True{}
    case "TRUNCMOD": True{}
    case "CMPEQ": True{}
    case "CMPLT": True{}
    case "CMPNE": True{}
    case "EXP2": True{}
    case "FDIV": True{}
    case "LOG2": True{}
    case "MAX": True{}
    case "MUL": True{}
    case "OR": True{}
    case "RECIP": True{}
    case "SHL": True{}
    case "SHR": True{}
    case "SIN": True{}
    case "SQRT": True{}
    case "TRUNC": True{}
    case "WHERE": True{}
    case "XOR": True{}
    case _: False{}

# `k != Ops.EXP2` is the ONLY filter `LVPRenderer` applies (nir.py:262), and
def cfo.has(+n: Nir, +nm: String) -> Bool:
  Bool.and(cfo.is(nm), Bool.or(Bool.not(Nir.drops_exp2(n)), Bool.not(String.eq(nm, "EXP2"))))

def cfo_names() -> List<&2, String>: ["ADD","AND","CMPEQ","CMPLT","CMPNE","EXP2","FDIV","LOG2","MAX","MUL","OR","RECIP","SHL","SHR","SIN","SQRT","TRUNC","TRUNCDIV","TRUNCMOD","WHERE","XOR"]

def cfo.go(+n: Nir, +ns: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match ns:
    case Nil{}: acc
    # `Bool.pick(t, cond, X, Y)` is X WHEN cond IS TRUE, so the KEPT arm goes in
    case +h <> +t: cfo.go(n, t, Bool.pick(List<&2, String>, cfo.has(n, h), List.append(&2, String, acc, [h]), acc))

def code_for_op(n: Nir) -> List<&2, String>: cfo.go(n, cfo_names(), Nil{})

# `mov` is `nchannel`'s op (nir.py:65, taken straight off `mesa` and never

def intr_names() -> List<&2, String>: ["nir_intrinsic_store_global","nir_intrinsic_store_shared","nir_intrinsic_store_deref","nir_intrinsic_load_global","nir_intrinsic_load_shared","nir_intrinsic_load_deref","nir_intrinsic_load_workgroup_id","nir_intrinsic_load_local_invocation_id","nir_intrinsic_barrier","nir_intrinsic_ldc_nv","nir_intrinsic_load_ubo","nir_intrinsic_image_store","nir_intrinsic_image_load","nir_type_float16","nir_type_float32","nir_deref_type_var","nir_deref_type_array","nir_jump_break","MESA_SHADER_COMPUTE","SCOPE_WORKGROUP","ACCESS_CAN_REORDER","GLSL_SAMPLER_DIM_2D"]




def c_row(+d: S.Dt, +unsigned: Bool) -> String: String.concat(["c ", dtn(d), " u=", b2s(unsigned), " -> ", c(d, unsigned)])

# THE GATE ROWS.

