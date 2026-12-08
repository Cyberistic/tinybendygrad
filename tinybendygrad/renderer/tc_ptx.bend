# `tinygrad/renderer/tc.py:60-66` (upstream's `cuda_81616` and the five tables

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./tc.bend as T

# (ptx.py:147); that mutation is a WALL -- the rules it appends are rewrites --

type Px is Data:
  Px{suffix: String, prefix: String, barrier: String, gmax: List<&2, U32>, lmax: List<&2, U32>, smax: U32, ver: U32}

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

def hex8(+x: U32) -> String:
  String.concat([hex1(U32.shrn(x, 28n)), hex1(U32.shrn(x, 24n)), hex1(U32.shrn(x, 20n)), hex1(U32.shrn(x, 16n)),
    hex1(U32.shrn(x, 12n)), hex1(U32.shrn(x, 8n)), hex1(U32.shrn(x, 4n)), hex1(x)])

def f16_man(+b: U32) -> U32: U32.and(b, 8388607)

def f16_sgn(+b: U32) -> U32: U32.shrn(b, 31n)

def f16.normal(+b: U32, +e: U32) -> U32:
  U32.or(U32.or(U32.shln(f16_sgn(b), 15n), U32.shln(e, 10n)), U32.shrn(f16_man(b), 13n))
def f16.zero(+b: U32) -> U32: U32.shln(f16_sgn(b), 15n)

# NOTE the two numeric parameters: `x` is the FLOAT and `v` the INTEGER, and

def render_val_s(+v: U32) -> String:
  H.i64_dec(H.i64_of_i32(v))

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

def supports_half() -> List<&2, O.Op>:
  [O.OpsEXP2{}, O.OpsADD{}, O.OpsMUL{}, O.OpsMAX{}, O.OpsCMPLT{}, O.OpsWHERE{}, O.OpsTRUNC{}]

def in_sh(+o: O.Op) -> Bool: List.contains(~O.Op, O.eq_op, supports_half(), o)

# A DROP-FILTER over `asm_for_op`'s key order. The head goes in FRONT of the
def dsh.go(+ops: List<&2, O.Op>, +acc: List<&2, O.Op>) -> List<&2, O.Op>:
  match ops:
    case Nil{}   : acc
    case o <> +t :
      +rest = dsh.go(t, acc)
      Bool.pick(List<&2, O.Op>, in_sh(o), rest, List.append(&2, O.Op, [o], rest))

# THE TABLE IS IN `.agents/slop/tables/renderer-tc_ptx-506.md` -- `ptx_matcher` (ptx.py:40-57) is EIGHT rules and every one is a graph REWRITE:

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

# `py=` is `DType.name` (dtype.py:120-137), not the legacy alias (dtype.py:140-142:

# dtypes.f32)]` -- ptx.py:146. The filter is on `dtype_in`, NOT `dtype_out`, so
def dsh_half.keep(+t: T.Tc) -> Bool: Bool.or(O.eq_dt(T.Tc.di(t), S.half()), O.eq_dt(T.Tc.di(t), S.single()))

def dsh_half.go(+ts: List<&2, T.Tc>, +acc: List<&2, T.Tc>) -> List<&2, T.Tc>:
  match ts:
    case Nil{}   : acc
    case t <> +r :
      +rest = dsh_half.go(r, acc)
      Bool.pick(List<&2, T.Tc>, dsh_half.keep(t), List.append(&2, T.Tc, [t], rest), rest)

# is this string for sm_53, sm_75 and sm_80 (dtype.py:120-137, ptx.py:230-231).

# then `dtype_in.name->dtype_out.name` (ptx.py:146, dtype.py:134 and :136).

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

type Wmr is Data:
  Wmr{ra: List<&2, String>, rb: List<&2, String>, rc: List<&2, String>, wa: List<&2, String>, wb: List<&2, String>, wc: List<&2, String>, ro: List<&2, String>}

def at(+xs: List<&2, String>, +i: U32) -> String: Maybe.default(&2, String, List.get(&2, String, xs, U32.to_nat(i)), "")

# `', '.join(regs[i*e:(i+1)*e])` with `e == 2`, the only packed case. It is a

# `for i, reg in enumerate(regs)` over the PACK registers, appending in order.

def j(+xs: List<&2, String>) -> String: String.join(xs, ", ")

# `render_kernel` -- ptx.py:163-169. THE HEADER, one row per emitted line.
type Pr is Data:
  Pr{nm: String, is_glob: Bool, dt: S.Dt}

def Pr.text(p: Pr) -> String:
  match p:
    case Pr{nm, is_glob, dt}: String.concat([".param .", Bool.pick(String, is_glob, "u64", types_of(dt)), " ", nm])

# lines 0..3 -- the prefix's four lines, with `.visible .entry` taking the NAME

# `)`, `.maxntid lb`, `{`, the body, `}`

# `fmt` -- the FIVE line shapes: EVERY line gets a leading TAB, and its FIRST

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
