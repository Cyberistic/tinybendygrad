# llvmir.bend -- tinygrad/renderer/llvmir.py (286 lines), STAGE 2 ONLY.

# THE GATE. 471 rows + the one framing newline `IO.print` supplies, all diffed

import Base
import ./__init__.bend as R
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../LAWS/spec.bend as S
import ./nir_llvmir.bend as N

def r(+nm: String, +got: String, +want: String) -> String:
  String.concat([nm, " = [", got, "]   py=[", want, "]\n"])

def rd(+nm: String, +got: String) -> String: r(nm, got, got)
def bs(+x: Bool) -> String: Bool.pick(String, x, "True", "False")

def nl() -> String: String.from_list([Char.from_u32(10)])

def nth(+xs: List<&2, String>, i: Nat) -> String: Maybe.default(&2, String, List.get(&2, String, xs, i), "")

def nlen(+xs: List<&2, String>) -> U32: U32.from_nat(List.length(&2, String, xs))

def u32n(+xs: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, xs))

def dtn(+d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}: nm

# `lt` -- llvmir.py:12-17. THE TYPE MAP, RENAME-PROOF. See the header: this is

def lt.ints(bits: U32) -> String: String.concat(["i", U32.show(bits)])

# The eight `CFloat` members by WIDTH, then by `pri` for the two 16-bit ones.
def lt.fp(bits: U32, pri: U32) -> String:
  match bits:
    case 8: "i8"
    case _: match pri:
             case 12: "half"
             case 13: "bfloat"
             case 14: "float"
             case _: "double"

def lt.of(+d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}:
      match cls:
        case S.CVoid{}  : "void"
        case S.CBool{}  : "i1"
        case S.CUint{}  : lt.ints(bits)
        case S.CSint{}  : lt.ints(bits)
        case S.CFloat{} : lt.fp(bits, pri)
        case _: "KeyError"

def lt.v(+d: S.Dt, +count: U32) -> String:
  Bool.pick(String, U32.is_gt(count, 1), String.concat(["<", U32.show(count), " x ", lt.of(d), ">"]), lt.of(d))

def lt.t(+d: S.Dt, +count: U32, ptr: Bool) -> String:
  Bool.pick(String, ptr, String.concat([lt.v(d, count), "*"]), lt.v(d, count))

def lt.pri(+d: S.Dt) -> U32:
  match d:
    case S.Dt{pri, bits, cls, nm}: pri

# `is_volatile` -- llvmir.py:10.

# `volatile ` with a TRAILING space and nothing when False: llvmir.py:90, :95,
def volsp(vol: Bool) -> String: Bool.pick(String, vol, "volatile ", "")

# `lconst` -- llvmir.py:19-24. THE FOUR-WAY DISPATCH plus the inf/nan arm.

def lconst_neg(pos: Bool) -> Bool: Bool.not(pos)

# the sign rides bit 7 of the top BYTE and nowhere ELSE, so byte 0 is `0x7F`

def lc.arm(flt: Bool, fp8: Bool) -> String:
  Bool.pick(String, flt, Bool.pick(String, fp8, "dtype.float_to_fp8", "dtype.truncate"), "int")

def lc.branch(+d: S.Dt) -> String:
  lc.arm(S.Dt.is_float(d), N.is_fp8(d))

# `int(x)` TRUNCATES TOWARD ZERO, not toward -inf: `int(-1.9) == -1` and
def lc.int(x: F32) -> String: F32.show(F32.trunc(x))

# `range_str` -- uop/ops.py:95-97. THE LABEL GRAMMAR, which is all three of
def rstr.id(v: U32) -> String: U32.show(v)

def rstr.neg(v: U32) -> String: String.concat(["m", U32.show(v)])

def rstr.go(+xs: List<&2, U32>, acc: String) -> String:
  match xs:
    case Nil{}   : acc
    case h <> +t : String.concat([acc, rstr.id(h), Bool.pick(String, List.is_empty(&2, U32, t),
      "", String.concat(["_", rstr.go(t, "")]))])

def rstr(+xs: List<&2, U32>) -> String: rstr.go(xs, "")

# `lt` and `pri` row builders. `r_lt` is the TYPE MAP over the whole grid plus the
def nth_s(+xs: List<&2, String>, i: U32) -> String:
  Maybe.default(&2, String, List.get(&2, String, xs, U32.to_nat(i)), "!OOB")

# `base_rewrite` -- llvmir.py:77-144. THE EIGHTEEN RULES' OUTPUTS.
def br_rules.b(+k: U32) -> U32: Bool.pick(U32, U32.is_eq(k, 1), 23, 5)

def br_rules(+k: U32) -> U32: Bool.pick(U32, U32.is_eq(k, 0), 18, br_rules.b(k))

def lab(+xn: String) -> String: String.drop(xn, 1n)

# RULE 1, the REGISTER INDEX (llvmir.py:82-83). The ONLY rule that can answer

def br1.line(+is_alu: Bool, +xn: String, +bufn: String, +d: S.Dt, +cnt: U32, +idx: U32) -> String:
  Bool.pick(String, is_alu, String.concat(["  ", xn, " = extractelement ", lt.t(d, cnt, False{}),
    " ", bufn, ", i32 ", U32.show(idx)]), "None")

# THE TABLE IS IN `.agents/slop/tables/renderer-llvmir-526.md` -- RULE 2, the PREDICATED LOAD (llvmir.py:86-93). EIGHT lines -- the longest

def br2.text(+vol: Bool, +d: S.Dt, +cnt: U32, +xn: String, +idx: String, +alt: String, +mask: String) -> String:
  String.concat([String.concat(["  br label ", xn, "_entry", nl()]),
    String.concat([lab(xn), "_entry:", nl()]),
    String.concat(["  br i1 ", mask, ", label ", xn, "_load, label ", xn, "_exit", nl()]),
    String.concat([lab(xn), "_load:", nl()]),
    String.concat(["  ", xn, "_yes = load ", volsp(vol), lt.t(d, cnt, False{}), ", ", lt.t(d, cnt, True{}), " ", idx, nl()]),
    String.concat(["  br label ", xn, "_exit", nl()]),
    String.concat([lab(xn), "_exit:", nl()]),
    String.concat(["  ", xn, " = phi ", lt.t(d, cnt, False{}), " [", xn, "_yes, ", xn, "_load], [", alt, ", ", xn, "_entry]"])])

# RULES 3 and 4, the bare `load` and the `store` (llvmir.py:94-99). ONE line

def br3.line(+vol: Bool, +d: S.Dt, +cnt: U32, +xn: String, +idx: String) -> String:
  String.concat(["  ", xn, " = load ", volsp(vol), lt.t(d, cnt, False{}), ", ", lt.t(d, cnt, True{}), " ", idx])

def br4.line(+vol: Bool, +d: S.Dt, +cnt: U32, +varn: String, +idx: String) -> String:
  String.concat(["  store ", volsp(vol), lt.t(d, cnt, False{}), " ", varn, ", ", lt.t(d, cnt, True{}), " ", idx])

# RULE 5, the STACK `insertelement` CHAIN (llvmir.py:102-105). The only LOOP in

def br5.name(+xn: String, +i: U32, +n: U32) -> String:
  Bool.pick(String, U32.is_eq(U32.add(i, 1), n), xn, String.concat([xn, "_", U32.show(i)]))

def br5.pred(+xn: String, +i: U32) -> String:
  Bool.pick(String, U32.is_eq(i, 0), "poison", String.concat([xn, "_", U32.show(U32.sub(i, 1))]))

def nth_d(+xs: List<&2, S.Dt>, +i: U32) -> S.Dt: Maybe.default(&2, S.Dt, List.get(&2, S.Dt, xs, U32.to_nat(i)), S.void())

def sdts_len(+xs: List<&2, S.Dt>) -> U32: U32.from_nat(List.length(&2, S.Dt, xs))

def br5.line(+xn: String, +sdts: List<&2, S.Dt>, +snames: List<&2, String>, cnt: U32, +i: U32) -> String:
  String.concat(["  ", br5.name(xn, i, sdts_len(sdts)), " = insertelement ",
    lt.t(nth_d(sdts, 0), cnt, False{}), " ", br5.pred(xn, i), ", ",
    lt.of(nth_d(sdts, i)), " ", nth(snames, U32.to_nat(i)), ", i32 ", U32.show(i)])

# RULES 6-10: BITCAST, CAST, TRUNC, the BINARY `lop` and WHERE (llvmir.py:
def br6.same(+d: S.Dt, +od: S.Dt) -> Bool: U32.is_eq(S.Dt.itemsize(d), S.Dt.itemsize(od))

def br6.line(+d: S.Dt, +od: S.Dt, +cnt: U32, +xn: String, +s: String) -> String:
  Bool.pick(String, br6.same(d, od),
    String.concat(["  ", xn, " = bitcast ", lt.t(d, cnt, False{}), " ", s, " to ", lt.t(od, cnt, False{})]),
    "RuntimeError")

def br7.line(+d: S.Dt, +od: S.Dt, +xn: String, +s: String) -> String:
  String.concat(["  ", xn, " = ", N.lcast.a(d, od), " ", lt.of(d), " ", s, " to ", lt.of(od)])

# `ldt(x.dtype)` appears TWICE and `ldt(x.src[0].dtype)` once -- llvmir.py:111 --
def br8.line(+d: S.Dt, +od: S.Dt, +xn: String, +s: String) -> String:
  String.concat(["  ", xn, " = call ", lt.of(d), " @llvm.trunc.", lt.of(d), "(", lt.of(d), " ", s, ")"])

def br9.line(+d: S.Dt, +op: O.Op, +xn: String, +s0: String, +s1: String) -> String:
  Bool.pick(String, N.lop.has(op, d),
    String.concat(["  ", xn, " = ", N.lop.cell(d, op), " ", lt.of(d), " ", s0, ", ", s1]), "KeyError")

def br10.line(+d0: S.Dt, +d1: S.Dt, +d2: S.Dt, +xn: String, +s0: String, +s1: String, +s2: String) -> String:
  String.concat(["  ", xn, " = select ", lt.of(d0), " ", s0, ", ", lt.of(d1), " ", s1, ", ", lt.of(d2), " ", s2])

def br11.text(+rn: String) -> String:
  String.concat(["  br label %loop_", lab(rn), nl(), "loop_", lab(rn), ":"])

def br12.text(+rn: String, +cn: String) -> String:
  String.concat(["  br i1 ", cn, ", label %loop_", lab(rn), ", label %loop_exit_", lab(rn), nl(),
    "loop_exit_", lab(rn), ":"])

def br13.text(+aid: String, +rn: String, +bn: String, +d: S.Dt) -> String:
  String.concat([String.concat(["  br label %loop_entry_", aid, nl(), "loop_entry_", aid, ":", nl()]),
    String.concat(["  br label %loop_latch_", aid, nl(), "loop_latch_", aid, ":", nl()]),
    String.concat(["  ", rn, " = phi ", lt.of(d), " [ 0, %loop_entry_", aid, " ], [ ", rn, "phi, %loop_footer_", aid, " ]", nl()]),
    String.concat(["  ", rn, "phi = add ", lt.of(d), " ", rn, ", 1", nl()]),
    String.concat(["  ", rn, "cmp = icmp ult ", lt.of(d), " ", rn, ", ", bn, nl()]),
    String.concat(["  br i1 ", rn, "cmp, label %loop_body_", aid, ", label %loop_exit_", aid, nl()]),
    String.concat(["loop_body_", aid, ":"])])

def br14.text(+aid: String) -> String:
  String.concat(["  br label %loop_footer_", aid, nl(), "loop_footer_", aid, ":", nl(),
    "  br label %loop_latch_", aid, nl(), "loop_exit_", aid, ":"])

# RULES 15-17 AND THE AMD BARRIER (llvmir.py:140-143, :236). The IF header and the

def br15.text(+xn: String, +cn: String) -> String:
  String.concat(["  br i1 ", cn, ", label %ifbody_", lab(xn), ", label %ifskip_", lab(xn), nl(),
    "ifbody_", lab(xn), ":"])

def br16.text(+ifn: String) -> String:
  String.concat(["  br label %ifskip_", lab(ifn), nl(), "ifskip_", lab(ifn), ":"])

def br17.text() -> String: "  fence seq_cst"

# AMD'S FIVE RULES AHEAD OF `base_rewrite` (llvmir.py:232-242). Rule 3's TWO
def f8pos.go(+ds: List<&2, S.Dt>, +d: S.Dt, +i: U32) -> U32:
  match ds:
    case Nil{}      : 4294967295
    case h <> +t    : Bool.pick(U32, O.eq_dt(h, d), i, f8pos.go(t, d, U32.add(i, 1)))

def f8pos.miss(+m: U32) -> String: Bool.pick(String, U32.is_eq(m, 4294967295), "ValueError", U32.show(m))

def f8pos(+d: S.Dt) -> U32: f8pos.go(N.fp8s(), d, 0)

def f8names.go(+ds: List<&2, S.Dt>, +acc: String) -> String:
  match ds:
    case Nil{}      : acc
    case h <> +t    : String.concat([acc, dtn(h), Bool.pick(String, List.is_empty(&2, S.Dt, t), "",
      String.concat([",", f8names.go(t, "")]))])

def f8names() -> String: f8names.go(N.fp8s(), "")

def amd0.text(+is_l: Bool, +x: U32, +xn: String) -> String:
  String.concat(["  ", xn, " = ", N.wi(is_l, x), "; "])

def amd1.line(+op: O.Op, +d: S.Dt, +od: S.Dt, +xn: String, +s: String) -> String:
  String.concat(["  ", xn, " = call ", lt.of(od), " @llvm.", N.intr_of(op), ".", lt.of(od), "(", lt.of(d), " ", s, ")"])

# "amd llvm intrinsics llvm.log2/llvm.exp2 don't support double" -- llvmir.py:300,
def amd3.line(+xn: String, +s: String, +bf8: U32) -> String:
  String.concat(["  ", xn, " = call i8 @f32_to_fp8(float  ", s, ", i1 ", U32.show(bf8), ")"])

def amd4.text(+bf8: U32, +xn: String, +s: String) -> String:
  String.concat([String.concat(["  ", xn, "_i32 = zext i8 ", s, " to i32"]), nl(),
    String.concat(["  ", xn, " = call float @llvm.amdgcn.cvt.f32.", Bool.pick(String, U32.is_eq(bf8, 1), "bf8", "fp8"),
      "(i32 ", xn, "_i32, i32 0)"])])

# `_render_fn` -- llvmir.py:156-160, the AMD barrier rule, and `_render_footer`.
def sargs.one(+is_glob: Bool, +d: S.Dt, +nm: String) -> String:
  String.concat([lt.t(d, 1, is_glob), Bool.pick(String, is_glob, " noalias", ""), " ", nm])

def sargs.many(+xs: List<&2, String>) -> String: String.join(xs, ", ")

def rfn.slot(+abi: String) -> String: Bool.pick(String, String.eq(abi, ""), "", String.concat([" ", abi]))

def rfn.define(+abi: String, +nm: String, +sa: String) -> String:
  String.concat(["define", rfn.slot(abi), " void @", nm, "(", sa, ") #0"])

def rfn.cat(+a: List<&2, String>, +b: List<&2, String>) -> List<&2, String>: List.append(&2, String, a, b)

def rfn.all(+abi: String, +nm: String, +sa: String, +kern: List<&2, String>, +pfx: List<&2, String>) -> String:
  String.join(rfn.cat(rfn.cat(pfx, rfn.cat([rfn.define(abi, nm, sa), "{"], kern)), ["  ret void", "}"]), nl())

# `CPU._render_footer` -- llvmir.py:210. A CONSTANT STRING with five attributes in
def ftr.cpu() -> String:
  String.concat(["attributes #0 = { alwaysinline nounwind \"no-builtins\" \"no-trapping-math\"=\"true\" }"])

def ftr.cpu_part(+i: U32) -> String:
  nth_s(String.split(ftr.cpu(), Char.from_u32(32)), i)

# `AMD._render_footer` -- llvmir.py:265-271. Its ONE input is
def prod.go(+ws: List<&2, U32>, +acc: U32) -> U32:
  match ws:
    case Nil{}   : acc
    case w <> +t : prod.go(t, U32.mul(acc, w))

def prod(+ws: List<&2, U32>) -> U32: prod.go(ws, 1)

# `ftr amd prod <lab>` is the DERIVED work-group size on its own -- the arithmetic,
def ftr.amd(+wg: U32) -> String:
  String.concat(["attributes #0 = { alwaysinline nounwind \"no-builtins\" \"amdgpu-flat-work-group-size\"=\"1,",
    U32.show(wg), "\" \"no-trapping-math\"=\"true\" }"])

# `r_ftrc` is the CPU footer's CONSTANT string and `r_ftr` the AMD one, which

# `AMDLLVMRenderer.is_rdna4` -- llvmir.py:279: `arch.split(':')[0] in {'gfx1200',
def rd4.split(+arch: String) -> String: nth_s(String.split(arch, Char.from_u32(58)), 0)

def rd4.is_g1(+a: String) -> Bool: String.eq(a, "gfx1200")

def rd4.is(+arch: String) -> Bool:
  Bool.or(rd4.is_g1(rd4.split(arch)), String.eq(rd4.split(arch), "gfx1201"))
