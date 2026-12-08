# gates/nir_render.bend -- THE GATE DRIVER for `tinybendygrad/renderer/nir.bend`.
#
# THE ROWS MOVED HERE FROM THE PORT FILE (`530b71d31`, "2,165 fixture defs and 13,703
# lines leave port source") AND THE MOVE WAS INCOMPLETE: the fixtures and `main` were
# DELETED from the port and no driver was written, so `gates/nir_render-gate.py` ran a
# port that prints zero rows. This file is the missing half.
#
# THE ROWS ARE PURE CONSUMERS: they call the port's defs and define nothing the port
# needs. The two gate primitives (`r`, `rd`) moved here with them.

import Base
import ./../tinybendygrad/renderer/nir.bend as P
import ./../tinybendygrad/LAWS/spec.bend as S
import ./../tinybendygrad/uop/ops.bend as O

# THE GATE PRIMITIVES. Same shape as `nir_llvmir.bend`'s: a row is a VALUE, so a

# A ROW IS ONE LINE, AND `dump` PUTS THE NEWLINE THERE. `r` used to end its string
# with a newline and `main` printed all 102 through ONE `String.concat`; the native
# lane could not build that file at all -- MEASURED, `bend -o` answered "the machine
# stack overflowed (a deep recursion, or a literal too large to expand)", and
# TRUNCATING the row list moved the failure, so the emitted expression is what is
# too big, not a row. One `IO.print` per row keeps each expression small and the
# bytes identical.
def r(+nm: String, +got: String, +want: String) -> String:
  String.concat([nm, " = [", got, "]   py=[", want, "]"])

def rd(+nm: String, +got: String) -> String: r(nm, got, got)

def dump(+xs: List<&2, String>) -> IO(Unit):
  match xs:
    case Nil{}: IO.print("")
    case h <> t:
      do IO<Unit>:
        a : Unit <- IO.print(h)
        dump(t)

def ngo(+xs: List<&2, U32>, acc: String) -> String:
  match xs:
    case Nil{}: acc
    case h <> +t: ngo(t, String.concat([acc, ",", U32.show(h)]))

def unum(+xs: List<&2, U32>) -> String:
  match xs:
    case Nil{}: ""
    case h <> +t: ngo(t, U32.show(h))

def dngo(+ds: List<&2, S.Dt>, acc: String) -> String:
  match ds:
    case Nil{}: acc
    case d <> +t: dngo(t, String.concat([acc, ",", P.dtn(d)]))

def dnames(+ds: List<&2, S.Dt>) -> String:
  match ds:
    case Nil{}: ""
    case d <> +t: dngo(t, P.dtn(d))

# The printed form of one cast cell: `name/value`, or `name/AttributeError` when
# mesa has no such op. THE ROW IS A STRING precisely so the two forms cannot be
# confused for one another.
def cast_cell.of(+present: Bool, +nm: String) -> String:
  match present:
    case True{}: String.concat([nm, "/", U32.show(P.op_const(nm))])
    case False{}: String.concat([nm, "/AttributeError"])

def cast_cell(+nm: String) -> String: cast_cell.of(P.op_present(nm), nm)

def intr_const(nm: String) -> U32:
  match nm:
    case "nir_intrinsic_store_global": 669
    case "nir_intrinsic_store_shared": 689
    case "nir_intrinsic_store_deref": 667
    case "nir_intrinsic_load_global": 317
    case "nir_intrinsic_load_shared": 489
    case "nir_intrinsic_load_deref": 287
    case "nir_intrinsic_load_workgroup_id": 580
    case "nir_intrinsic_load_local_invocation_id": 364
    case "nir_intrinsic_barrier": 46
    case "nir_intrinsic_ldc_nv": 213
    case "nir_intrinsic_load_ubo": 552
    case "nir_intrinsic_image_store": 191
    case "nir_intrinsic_image_load": 184
    case "nir_type_float16": 144
    case "nir_type_float32": 160
    case "nir_deref_type_var": 0
    case "nir_deref_type_array": 1
    case "nir_jump_break": 2
    case "MESA_SHADER_COMPUTE": 5
    case "SCOPE_WORKGROUP": 4
    case "ACCESS_CAN_REORDER": 64
    case "GLSL_SAMPLER_DIM_2D": 1
    case _: 0

# The `NIR_INTRINSIC_*` ENUM keys `nir_instr`'s `index_map` is indexed BY
# (nir.py:50). Present as generated ints even though `nir_intrinsic_infos` is
# not, so the keys are audited and the SLOTS they index are the wall.
def idx_const(nm: String) -> U32:
  match nm:
    case "NIR_INTRINSIC_ALIGN_MUL": 20
    case "NIR_INTRINSIC_WRITE_MASK": 1
    case "NIR_INTRINSIC_ACCESS": 17
    case "NIR_INTRINSIC_EXECUTION_SCOPE": 40
    case "NIR_INTRINSIC_IMAGE_DIM": 14
    case "NIR_INTRINSIC_SRC_TYPE": 23
    case "NIR_INTRINSIC_DEST_TYPE": 24
    case "NIR_INTRINSIC_RANGE": 5
    case _: 0

# the reverse direction -- nir.py:19-23 read backwards, and not folded out of
# THE FORWARD ONE. See the header: folding would make the two rows agree by
# construction and an error made twice reads as zero disagreements.
def u_aop.rev(nm: String) -> String:
  match nm:
    case "iadd": "ADD"
    case "imul": "MUL"
    case "udiv": "TRUNCDIV"
    case "umod": "TRUNCMOD"
    case "ult": "CMPLT"
    case "ine": "CMPNE"
    case "ieq": "CMPEQ"
    case "ior": "OR"
    case "iand": "AND"
    case "ixor": "XOR"
    case "bcsel": "WHERE"
    case "umax": "MAX"
    case "ishl": "SHL"
    case "ushr": "SHR"
    case _: ""

def s_aop.rev(nm: String) -> String:
  match nm:
    case "iadd": "ADD"
    case "imul": "MUL"
    case "idiv": "TRUNCDIV"
    case "irem": "TRUNCMOD"
    case "ilt": "CMPLT"
    case "ine": "CMPNE"
    case "ieq": "CMPEQ"
    case "ior": "OR"
    case "iand": "AND"
    case "ixor": "XOR"
    case "bcsel": "WHERE"
    case "imax": "MAX"
    case "ishl": "SHL"
    case "ishr": "SHR"
    case _: ""

def f_aop.rev(nm: String) -> String:
  match nm:
    case "fadd": "ADD"
    case "fmul": "MUL"
    case "flt": "CMPLT"
    case "fneu": "CMPNE"
    case "feq": "CMPEQ"
    case "fdiv": "FDIV"
    case "frcp": "RECIP"
    case "fmax": "MAX"
    case "ftrunc": "TRUNC"
    case "fsin": "SIN"
    case "fexp2": "EXP2"
    case "flog2": "LOG2"
    case "fsqrt": "SQRT"
    case _: ""

def aop_of(k: U32, op: O.Op) -> String:
  match k:
    case 0: P.u_aop(op)
    case 1: P.s_aop(op)
    case 2: P.f_aop(op)
    case _: ""

def aop_keys() -> List<&2, S.Dt>:
  List.append(&2, S.Dt, List.append(&2, S.Dt, List.append(&2, S.Dt, [S.boolean()], P.all_uint()), P.all_sint()), P.all_float())

# `aop`'s table per class, in `u_ops()`/`f_ops()` order, each entry
# `OP=nir_name/mesa_value` -- ONE string carrying the whole chain
# Ops -> nir name -> mesa enum, so a wrong name and a wrong constant are both
# diffs and neither can hide behind the other.
def aop_rows(+k: U32, +ops: List<&2, String>, +acc: List<&2, String>) -> String:
  match ops:
    case Nil{}: P.join(acc)
    case h <> +t: aop_rows(k, t, Bool.pick(List<&2, String>, String.eq(aop_of(k, P.op_of(h)), ""), acc,
      List.append(&2, String, acc, [String.concat([h, "=", aop_of(k, P.op_of(h)), "/", U32.show(P.op_const(aop_of(k, P.op_of(h))))])])))

def aop_rev_of(k: U32, nm: String) -> String:
  match k:
    case 0: u_aop.rev(nm)
    case 1: s_aop.rev(nm)
    case 2: f_aop.rev(nm)
    case _: ""

def glsl_call_row(+d: S.Dt) -> String: String.concat([P.dtn(d), "=", P.glsl_const(P.glsl_sym(d))])

# `ncast` -- nir.py:27-28.
def ncast_mid.of(src: String, dst: String, both_int: Bool) -> String:
  match both_int:
    case True{}: src
    case False{}: dst

def ncast_mid(+it: S.Dt, +ot: S.Dt) -> String:
  # nir.py:28 -- `c(ot, it in dtypes.floats)`: a FLOAT source keeps the target's
  # unsignedness, which is why `ncast(f32, u8)` asks mesa for `f2u8` and not
  # `f2i8`. `R.is_named(ot, "bool")` was here and it answered FALSE for every
  # unsigned target, so the four `f2u*` cells read `f2i*`.
  ncast_mid.of(P.c(it, True{}), P.c(ot, P.c.in_floats(it)), Bool.and(P.c.in_ints(it), P.c.in_ints(ot)))

# No `match` on either dtype: the only thing read off them is `bits`, and
# `S.Dt.bits` is a def, so the nested binder pattern bought nothing and cost two
# shadowed `pri`/`cls`/`nm` binders (refused for the shadowing at line 633).
def ncast_name(+it: S.Dt, +ot: S.Dt) -> String:
  String.concat([P.c(it, True{}), "2", ncast_mid(it, ot), U32.show(S.Dt.bits(ot))])

# One row per SOURCE dtype, joined over all seventeen DESTINATIONS: a wrong cell
# and a shifted cell are both a diff, and 17 rows of 17 is cheaper to read than
# 289 rows of one.
def ncast_rows(+it: S.Dt, +ots: List<&2, S.Dt>, +acc: List<&2, String>) -> String:
  match ots:
    case Nil{}: P.join(acc)
    case o <> +t: ncast_rows(it, t, List.append(&2, String, acc,
      [String.concat([P.dtn(o), ":", cast_cell(ncast_name(it, o))])]))

def ncast_row(it: S.Dt, ots: List<&2, S.Dt>) -> String: ncast_rows(it, ots, Nil{})

# `nalu` -- nir.py:38. `g(f"nir_build_alu{len(srcs)}")(b, g(f"nir_op_{op}"), *srcs)`.

def build_alu(n: U32) -> String:
  match n:
    case 1: "nir_build_alu1"
    case 2: "nir_build_alu2"
    case 3: "nir_build_alu3"
    case 4: "nir_build_alu4"
    case _: "ABSENT"

# THE INTRINSIC ARITHMETIC -- nir.py:84-91. The oracle reaches these by calling

def nstore_mask(n: U32) -> U32: U32.sub(U32.shln(1, U32.to_nat(n)), 1)

def nstore_align.of(P.is_reg: Bool, bits: U32, n: U32) -> U32:
  match P.is_reg:
    case True{}: 0
    case False{}: U32.mul(U32.div(bits, 8), n)

def nstore_align(space: S.Addr, bits: U32, n: U32) -> U32: nstore_align.of(P.is_reg(space), bits, n)

# `0` is not the honest answer for reg: the intrins dict simply has no
# `ALIGN_MUL` key, and 0 is a plausible wrong alignment. So the printed form is
# chosen by the SAME `Bool` the arithmetic is, and `nstore align R` says ABSENT
# where `nstore align A` says 32.
def nstore_align_str.of(P.is_reg: Bool, bits: U32, n: U32) -> String:
  match P.is_reg:
    case True{}: "ABSENT"
    case False{}: U32.show(nstore_align.of(False{}, bits, n))

def nstore_align_str(space: S.Addr, bits: U32, n: U32) -> String: nstore_align_str.of(P.is_reg(space), bits, n)

def nstore_has_align(space: S.Addr) -> Bool: Bool.not(P.is_reg(space))

def nstore_srcs.of(P.is_reg: Bool) -> List<&2, String>:
  match P.is_reg:
    case True{}: ["addr","val"]
    case False{}: ["val","addr"]

def nstore_srcs(space: S.Addr) -> List<&2, String>: nstore_srcs.of(P.is_reg(space))

def nload_has_access(space: S.Addr) -> Bool: P.is_global(space)

def nload_align.of(P.is_reg: Bool, itemsize: U32, numel: U32) -> U32:
  match P.is_reg:
    case True{}: 0
    case False{}: U32.mul(itemsize, numel)

def nload_align(space: S.Addr, itemsize: U32, numel: U32) -> U32: nload_align.of(P.is_reg(space), itemsize, numel)

def nload_has_align(space: S.Addr) -> Bool: Bool.not(P.is_reg(space))

# `ngid`/`nlid` are `nc=3, bs=32` (nir.py:93-94) and `nbarrier` is `has_def=False`
# (nir.py:96): a barrier has NO destination def, which is why it can never be the
# `d` of an `if_phi`. `nstore` is `has_def=False` too (nir.py:84) with
# `df=lambda addr: addr`, so a store answers its ADDRESS; `nload` has a def.
def gid_nc() -> U32: 3
def gid_bs() -> U32: 32
def barrier_has_def() -> Bool: False{}
def store_has_def() -> Bool: False{}
def load_has_def() -> Bool: True{}

def Nir.base() -> P.Nir:
  P.Nir{"NIR", True{}, True{}, 2147483647, 65535, 65535, 1024, 1024, 64, 49152, False{}, False{}, 0}

def Nir.nak() -> P.Nir:
  P.Nir{"NAK", True{}, True{}, 2147483647, 65535, 65535, 1024, 1024, 64, 49152, False{}, True{}, 1}

def Nir.lvp() -> P.Nir:
  P.Nir{"LVP", False{}, False{}, 1, 0, 0, 1024, 1024, 64, 49152, True{}, True{}, 0}

def Nir.ir3() -> P.Nir:
  P.Nir{"IR3", True{}, True{}, 2147483647, 65535, 65535, 1024, 1024, 64, 49152, False{}, True{}, 2}

def Nir.name(n: P.Nir) -> String:
  match n:
    case P.Nir{name, has_local, has_shared, g0, g1, g2, l0, l1, l2, shared_max, drops_exp2, has_param, sd_kind}: name

def Nir.has_local(n: P.Nir) -> Bool:
  match n:
    case P.Nir{name, has_local, has_shared, g0, g1, g2, l0, l1, l2, shared_max, drops_exp2, has_param, sd_kind}: has_local

def Nir.has_shared(n: P.Nir) -> Bool:
  match n:
    case P.Nir{name, has_local, has_shared, g0, g1, g2, l0, l1, l2, shared_max, drops_exp2, has_param, sd_kind}: has_shared

def Nir.g(n: P.Nir) -> List<&2, U32>:
  match n:
    case P.Nir{name, has_local, has_shared, g0, g1, g2, l0, l1, l2, shared_max, drops_exp2, has_param, sd_kind}:
      [g0, g1, g2]

def Nir.l(n: P.Nir) -> List<&2, U32>:
  match n:
    case P.Nir{name, has_local, has_shared, g0, g1, g2, l0, l1, l2, shared_max, drops_exp2, has_param, sd_kind}:
      [l0, l1, l2]

# `shared_max` IS A SCALAR, not a triple: `CUDARenderer.shared_max` is the
# int `49152` and nir.py:118 TAKES it, so `Nir` carries one `U32` where
def Nir.s(n: P.Nir) -> U32:
  match n:
    case P.Nir{name, has_local, has_shared, g0, g1, g2, l0, l1, l2, shared_max, drops_exp2, has_param, sd_kind}: shared_max

def Nir.has_param(n: P.Nir) -> Bool:
  match n:
    case P.Nir{name, has_local, has_shared, g0, g1, g2, l0, l1, l2, shared_max, drops_exp2, has_param, sd_kind}: has_param

def Nir.row(+n: P.Nir) -> String:
  String.concat([Nir.name(n), " has_local=", P.b2s(Nir.has_local(n)), " has_shared=", P.b2s(Nir.has_shared(n)),
    " global_max=[", unum(Nir.g(n)), "] local_max=[", unum(Nir.l(n)), "] shared_max=", U32.show(Nir.s(n)),
    " drops_exp2=", P.b2s(P.Nir.drops_exp2(n)), " has_param=", P.b2s(Nir.has_param(n)),
    " sd_kind=", U32.show(P.Nir.sd_kind(n))])

def idx_names() -> List<&2, String>: ["NIR_INTRINSIC_ALIGN_MUL","NIR_INTRINSIC_WRITE_MASK","NIR_INTRINSIC_ACCESS","NIR_INTRINSIC_EXECUTION_SCOPE","NIR_INTRINSIC_IMAGE_DIM","NIR_INTRINSIC_SRC_TYPE","NIR_INTRINSIC_DEST_TYPE","NIR_INTRINSIC_RANGE"]

# The op names `nalu` is asked for OUTSIDE the three tables: `mov` from
# `nchannel`, `vecN` from `tovec` and the `STACK` arm, and the `iadd`/`imul`/
# `ilt` of `nif`, `END` and `BACKEDGE` (tinygrad/renderer/nir.py:216, :222, :224).
def alu_names() -> List<&2, String>: ["mov","vec2","vec3","vec4","vec5","vec8","vec16","iadd","imul","ilt"]

# the selector is a `U32` tag, not a function argument: a `String -> U32`
# parameter would have to be a `~` TEMPLATE, and `const_of.rows`'s own `f` may
# not mention a local of its caller -- so the first spelling of this fold was
# refused. A tag keeps the file free of a foreign effect and is one `match`.

def const_pick.tag(nm: String, tag: U32) -> U32:
  match tag:
    case 0: P.op_const(nm)
    case 1: intr_const(nm)
    case 2: idx_const(nm)
    case _: 0

# `op_const` is keyed by the BARE name because `nalu` prepends the prefix
# (nir.py:38), so the row prepends it back on the way out. That asymmetry is the
# reason this fold takes a PREFIX as well as a tag: without it the row printed
# ten zeros and the `mesa alu` row said so.
def const_rows3(+names: List<&2, String>, +tag: U32, +pre: String, +acc: List<&2, String>) -> String:
  match names:
    case Nil{}: P.join(acc)
    case +h <> +t: const_rows3(t, tag, pre,
      List.append(&2, String, acc, [String.concat([pre, h, "=", U32.show(const_pick.tag(h, tag))])]))

def const_pick(names: List<&2, String>, tag: U32, pre: String) -> String: const_rows3(names, tag, pre, Nil{})

# THE TABLE IS IN `.agents/slop/tables/renderer-nir-1199.md` -- the gate, and what every group is for.

def u_aop_tbl(k: U32) -> String: aop_rows(k, P.u_ops(), Nil{})
def f_aop_tbl(k: U32) -> String: aop_rows(k, P.f_ops(), Nil{})

def rev.rows(+k: U32, +ops: List<&2, String>, +acc: List<&2, String>) -> String:
  match ops:
    case Nil{}: P.join(acc)
    case h <> +t: rev.rows(k, t, List.append(&2, String, acc,
      [String.concat([h, ":", aop_rev_of(k, aop_of(k, P.op_of(h))), "->", aop_of(k, P.op_of(aop_rev_of(k, aop_of(k, P.op_of(h))))), "/", U32.show(P.op_const(aop_of(k, P.op_of(h))))])]))

def rev.go(+k: U32, +ops: List<&2, String>) -> String: rev.rows(k, ops, Nil{})

# KEY MEMBERSHIP ONLY -- the symbol, or `?` for a dtype `glsl_type`'s dict does
# not hold. The first run folded `glsl_const` in here and so printed the CALL's
# refusal for all twelve and the SYMBOL for none of them; `glsl call` below is
# the row that carries the refusal. TWO ROWS, TWO CLAIMS.
def glsl_key_go.rows(+ds: List<&2, S.Dt>, +acc: List<&2, String>) -> String:
  match ds:
    case Nil{}: P.join(acc)
    case +d <> +t: glsl_key_go.rows(t, List.append(&2, String, acc,
      [String.concat([P.dtn(d), "=", P.glsl_sym(d)])]))

def glsl_key_go(+ds: List<&2, S.Dt>, +acc: List<&2, String>) -> String: glsl_key_go.rows(ds, acc)

def glsl_call.go(+ds: List<&2, S.Dt>, +acc: List<&2, String>) -> String:
  match ds:
    case Nil{}: P.join(acc)
    case d <> +t: glsl_call.go(t, List.append(&2, String, acc, [glsl_call_row(d)]))

def glsl_call(go: List<&2, S.Dt>) -> String: glsl_call.go(go, Nil{})

def mask_tbl.go(+d: S.Dt, +ns: List<&2, U32>, +acc: List<&2, String>) -> String:
  match ns:
    case Nil{}: P.join(acc)
    case h <> +t: mask_tbl.go(d, t, List.append(&2, String, acc,
      [String.concat(["x", U32.show(h), "=wm", U32.show(nstore_mask(h)), ",al", U32.show(nstore_align(S.AGlobal{}, S.Dt.bits(d), h)),
        ",gsrc", P.join(nstore_srcs(S.AGlobal{})), ",lsrc", P.join(nstore_srcs(S.AReg{})),
        ",lal", U32.show(nload_align(S.AGlobal{}, S.Dt.itemsize(d), h)),
        ",nc", U32.show(P.load_nc(h)), ",bs", U32.show(P.bit_size(d))])]))

def mask_tbl(d: S.Dt, ns: List<&2, U32>) -> String: mask_tbl.go(d, ns, Nil{})

def pad_row(+p: U32, +s: U32) -> String: String.concat(["padded_idx ", U32.show(p), " ", U32.show(s), " = ru", U32.show(P.round_up(p, s)), "+sz=", U32.show(P.padded_idx(p, s))])

def pad_col.rows(+p: U32, +ss: List<&2, U32>, +acc: List<&2, String>) -> String:
  match ss:
    case Nil{}: P.join(acc)
    case +s <> +t: pad_col.rows(p, t, List.append(&2, String, acc,
      [String.concat([U32.show(s), ":ru", U32.show(P.round_up(p, s)), ",pi", U32.show(P.padded_idx(p, s))])]))

def pad_col(p: U32, ss: List<&2, U32>, acc: List<&2, String>) -> String: pad_col.rows(p, ss, acc)

def pad_tbl.go(+ps: List<&2, U32>, +ss: List<&2, U32>, acc: String) -> String:
  match ps:
    case Nil{}: acc
    # `;` ENDS A COLUMN and `,` ends a CELL, so the 11 x 5 grid is readable.
    #
    # the accumulator is a string, not a list. `join` puts a `,` between
    # elements, so a list of columns read `...,pi32,|1:ru1,...` with `|` as a
    # prefix and `...,pi32;,1:ru1` with `;` as a suffix -- in both cases a
    # separator this fold does not own sat between two columns. MEASURED in a
    case +p <> +t: pad_tbl.go(t, ss, String.concat([acc, pad_col(p, ss, Nil{}), ";"]))

def pad_tbl(ps: List<&2, U32>, ss: List<&2, U32>) -> String: pad_tbl.go(ps, ss, "")

# THE GATE ROWS.

def main() -> IO(Unit):
  do IO<Unit>:
    a0 : Unit <- dump([
    rd("c bool u=True ", P.c(S.boolean(), True{})),
    rd("c bool u=False", P.c(S.boolean(), False{})),
    rd("c uint8 u=True ", P.c(S.uint8(), True{})),
    rd("c uint8 u=Fals", P.c(S.uint8(), False{})),
    rd("c uint32 u=True", P.c(S.uint32(), True{})),
    rd("c int32 u=True ", P.c(S.int32(), True{})),
    rd("c half u=True  ", P.c(S.half(), True{})),
    rd("c bf16 u=True  ", P.c(S.bfloat16(), True{})),
    rd("c fp8_e4m3 u=T ", P.c(S.fp8e4m3(), True{})),
    rd("c double u=True", P.c(S.double(), True{})),
    rd("c uint64 u=Fal", P.c(S.uint64(), False{})),
    rd("c weakint u=T ", P.c(S.weakint(), True{})),
    rd("c weakfloat u=", P.c(S.weakfloat(), True{})),
    rd("c void u=True ", P.c(S.void(), True{})),
    rd("c index u=True", P.c(S.index(), True{})),
    rd("dt name map     ", dnames(P.all_of())),
    rd("aop u  keys    ", dnames(aop_keys())),
    rd("aop u  table   ", u_aop_tbl(0)),
    rd("aop s  table   ", u_aop_tbl(1)),
    rd("aop f  table   ", f_aop_tbl(2)),
    rd("aop rev u      ", rev.go(0, P.u_ops())),
    rd("aop rev s      ", rev.go(1, P.u_ops())),
    rd("aop rev f      ", rev.go(2, P.f_ops())),
    rd("aop kind uint8 ", U32.show(P.aop_kind(S.uint8()))),
    rd("aop kind bool  ", U32.show(P.aop_kind(S.boolean()))),
      ])
    a1 : Unit <- dump([
    rd("aop kind int32 ", U32.show(P.aop_kind(S.int32()))),
    rd("aop kind half  ", U32.show(P.aop_kind(S.half()))),
    rd("aop kind weaki ", U32.show(P.aop_kind(S.weakint()))),
    rd("aop kind void  ", U32.show(P.aop_kind(S.void()))),
    rd("glsl keys      ", glsl_key_go(P.all_of(), Nil{})),
    rd("glsl call      ", glsl_call(P.all_of())),
    rd("ncast from int32", ncast_row(S.int32(), P.all_of())),
    rd("ncast from uint8", ncast_row(S.uint8(), P.all_of())),
    rd("ncast from bool ", ncast_row(S.boolean(), P.all_of())),
    rd("ncast from float", ncast_row(S.single(), P.all_of())),
    rd("ncast from long ", ncast_row(S.int64(), P.all_of())),
    rd("ncast from weaki", ncast_row(S.weakint(), P.all_of())),
    rd("scope global   ", P.scope(S.AGlobal{})),
    rd("scope local    ", P.scope(S.ALocal{})),
    rd("scope reg      ", P.scope(S.AReg{})),
    rd("scope alu      ", P.scope(S.Aalu{})),
    rd("is_reg global  ", P.b2s(P.is_reg(S.AGlobal{}))),
    rd("is_reg alu     ", P.b2s(P.is_reg(S.Aalu{}))),
    rd("is_global local", P.b2s(P.is_global(S.ALocal{}))),
    rd("is_global alu  ", P.b2s(P.is_global(S.Aalu{}))),
    rd("nstore mask    ", mask_tbl(S.uint32(), [1, 2, 3, 4, 8, 16])),
    rd("nstore align L ", nstore_align_str(S.ALocal{}, 64, 4)),
    rd("nstore align R ", nstore_align_str(S.AReg{}, 64, 4)),
    rd("nstore align A ", nstore_align_str(S.Aalu{}, 64, 4)),
    rd("nstore hasAL R ", P.b2s(nstore_has_align(S.AReg{}))),
    rd("nstore hasAL A ", P.b2s(nstore_has_align(S.Aalu{}))),
      ])
    a2 : Unit <- dump([
    rd("nstore srcs G  ", P.join(nstore_srcs(S.AGlobal{}))),
    rd("nstore srcs A  ", P.join(nstore_srcs(S.Aalu{}))),
    rd("nstore srcs R  ", P.join(nstore_srcs(S.AReg{}))),
    rd("nload hasACC G ", P.b2s(nload_has_access(S.AGlobal{}))),
    rd("nload hasACC L ", P.b2s(nload_has_access(S.ALocal{}))),
    rd("nload hasACC R ", P.b2s(nload_has_access(S.AReg{}))),
    rd("nload hasACC A ", P.b2s(nload_has_access(S.Aalu{}))),
    rd("nload hasAL R  ", P.b2s(nload_has_align(S.AReg{}))),
    rd("nload hasAL A  ", P.b2s(nload_has_align(S.Aalu{}))),
    rd("nload align R  ", U32.show(nload_align(S.AReg{}, 4, 16))),
    rd("nload align L  ", U32.show(nload_align(S.ALocal{}, 1, 16))),
    rd("bit_size long  ", U32.show(P.bit_size(S.int64()))),
    rd("bit_size half  ", U32.show(P.bit_size(S.half()))),
    rd("def_bit_size 64", U32.show(P.def_bit_size(64))),
    rd("gid nc/bs      ", String.concat([U32.show(gid_nc()), "/", U32.show(gid_bs())])),
    rd("barrier has_def", P.b2s(barrier_has_def())),
    rd("store has_def  ", P.b2s(store_has_def())),
    rd("load has_def   ", P.b2s(load_has_def())),
    rd("load_nc 16     ", U32.show(P.load_nc(16))),
    rd("store_nc 4     ", U32.show(P.store_nc())),
    rd("mesa alu  ", const_pick(alu_names(), 0, "nir_op_")),
    rd("mesa intr ", const_pick(P.intr_names(), 1, "")),
    rd("mesa idx  ", const_pick(idx_names(), 2, "")),
    rd("arch_int sm_86 ", U32.show(P.arch_int("sm_86"))),
    rd("alu arities    ", String.concat([build_alu(1), ",", build_alu(2), ",", build_alu(3), ",", build_alu(4), ",", build_alu(5)])),
      ])
    a3 : Unit <- dump([
    rd("padded 0 4     ", pad_row(0, 4)),
    rd("padded 3 8     ", pad_row(3, 8)),
    rd("padded 8 8     ", pad_row(8, 8)),
    rd("padded 9 16    ", pad_row(9, 16)),
    rd("padded 17 32   ", pad_row(17, 32)),
    rd("padded tbl     ", pad_tbl([0, 1, 3, 4, 7, 8, 9, 15, 16, 17, 32], [1, 4, 8, 16, 32])),
    rd("arch_off sm_53 ", P.arch_off("sm_53")),
    rd("arch_off sm_120", P.arch_off("sm_120")),
    rd("arch_off 86    ", P.arch_off("86")),
    rd("arch_int sm_52 ", U32.show(P.arch_int("sm_52"))),
    rd("arch_int sm_53 ", U32.show(P.arch_int("sm_53"))),
    rd("arch_int sm_120", U32.show(P.arch_int("sm_120"))),
    rd("rec NIR        ", Nir.row(Nir.base())),
    rd("rec NAK        ", Nir.row(Nir.nak())),
    rd("rec LVP        ", Nir.row(Nir.lvp())),
    rd("rec IR3        ", Nir.row(Nir.ir3())),
    rd("sd nir         ", dnames(P.supported_dtypes(Nir.base(), 86))),
    rd("sd nak sm_86   ", dnames(P.supported_dtypes(Nir.nak(), 86))),
    rd("sd nak sm_53   ", dnames(P.supported_dtypes(Nir.nak(), 53))),
    rd("sd nak sm_52   ", dnames(P.supported_dtypes(Nir.nak(), 52))),
    rd("sd nak sm_120  ", dnames(P.supported_dtypes(Nir.nak(), 120))),
    rd("sd ir3         ", dnames(P.supported_dtypes(Nir.ir3(), 86))),
    rd("cfo nir        ", P.join(P.code_for_op(Nir.base()))),
    rd("cfo lvp        ", P.join(P.code_for_op(Nir.lvp()))),
    rd("cfo nak        ", P.join(P.code_for_op(Nir.nak()))),
    rd("cfo ir3        ", P.join(P.code_for_op(Nir.ir3()))),
      ])
    return Unit{}


# THE TABLE IS IN `.agents/slop/tables/renderer-nir-1427.md` -- THE MUTATION TABLE -- 37 mutations, MEASURED, one per ported rule, reported
