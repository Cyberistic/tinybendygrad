# tinybendygrad/renderer/amd/dsl.bend -- port of tinygrad/renderer/amd/dsl.py
#
# `dsl.py` is an EXPRESSION ALGEBRA: `Reg` is a window on a 512-entry register
# space, five `BitField` classes encode and decode it, and `Inst` packs one
# little-endian word. So this file is a decision table and a few shifts, and
# NOTHING in it is a field accessor: a single-constructor record is opened with
# `K{..} = v`, which says what `def K.f` says with one fewer name.
#
# What keeps a NAME is the DATA the census spells: a register offset, a field
# kind, a modifier bit. Those are the module's vocabulary, not its plumbing.

import Base
import ../../helpers.bend as H

def u32_text(v: U32) -> String: U32.show(v)
def row(nm: String, b: Bool) -> IO(Unit): IO.print(String.concat([nm, "=", Bool.show(b)]))

type Rg is Data:
  Rg{off: U32, sz: U32, neg: Bool, ab: Bool, hi: Bool}

type Res is Data:
  Res{v: U32, s: String}
  Bad{msg: String}

def Res.v(r: Res) -> U32:
  match r:
    case Res{v, s}: v
    case Bad{msg}: 0
def Res.s(r: Res) -> String:
  match r:
    case Res{v, s}: s
    case Bad{msg}: ""
def Res.msg(r: Res) -> String:
  match r:
    case Res{v, s}: ""
    case Bad{msg}: msg

type Wrd is Data:
  Wrd{w: H.I64, s: String}
  WBad{msg: String}

def Wrd.w(r: Wrd) -> H.I64:
  match r:
    case Wrd{w, s}: w
    case WBad{msg}: H.i64_zero()
def Wrd.s(r: Wrd) -> String:
  match r:
    case Wrd{w, s}: s
    case WBad{msg}: msg

type Fld is Data:
  Fld{name: String, hi: U32, lo: U32, dflt: U32, kind: U32, rlo: U32, rhi: U32,
      align: U32}

def K_PLAIN() -> U32: 0     # BitField
def K_FIXED() -> U32: 1     # FixedBitField
def K_SRC() -> U32: 3       # SrcField
def K_VGPR() -> U32: 4      # VGPRField
def K_SSRC() -> U32: 6      # SSrcField
def K_ALIGN() -> U32: 7     # AlignedSGPRField
def K_SBASE() -> U32: 8     # SBaseField
def K_SRSC() -> U32: 9      # SRsrcField

type Ov is Data:
  Ov{k: U32, off: U32, sz: U32, neg: Bool, ab: Bool, hi: Bool}

def OV_NONE() -> U32: 0
def OV_REG() -> U32: 1
def OV_INT() -> U32: 2
def OV_FLOAT() -> U32: 3

# The register space, `dsl.py:18-20` and :9-10: `s = src[0:105]`, `v =
# src[256:511]`, and the eight float encodings at 240..247. A name survives
# here exactly when another FILE spells it.
def SRC_SZ() -> U32: 512
def SRC_LO() -> U32: 0
def S_HI() -> U32: 105
def V_LO() -> U32: 256
def V_HI() -> U32: 511
def VCC_LO() -> U32: 106
def VCC_HI() -> U32: 107
def EXEC_LO() -> U32: 126
def EXEC_HI() -> U32: 127
def F0_5_OFF() -> U32: 240
def FLOAT_ENC_DEFAULT() -> U32: 255
def VDSTY_LO() -> U32: 256
def VDSTY_SHIFT() -> Nat: 1n

type Nm is Data:
  Nm{name: String, off: U32}

def reg_names() -> List<&2, Nm>:
  [Nm{"FLAT_SCRATCH_LO", 102}, Nm{"FLAT_SCRATCH_HI", 103}, Nm{"XNACK_MASK_LO", 104},
   Nm{"XNACK_MASK_HI", 105}, Nm{"VCC_LO", 106}, Nm{"VCC_HI", 107}, Nm{"NULL", 124},
   Nm{"M0", 125}, Nm{"EXEC_LO", 126}, Nm{"EXEC_HI", 127}, Nm{"DPP8", 233},
   Nm{"DPP8FI", 234}, Nm{"SHARED_BASE", 235}, Nm{"SHARED_LIMIT", 236},
   Nm{"PRIVATE_BASE", 237}, Nm{"PRIVATE_LIMIT", 238}, Nm{"0.5", 240},
   Nm{"-0.5", 241}, Nm{"1.0", 242}, Nm{"-1.0", 243}, Nm{"2.0", 244},
   Nm{"-2.0", 245}, Nm{"4.0", 246}, Nm{"-4.0", 247}, Nm{"INV_2PI", 248},
   Nm{"SDWA", 249}, Nm{"DPP", 250}, Nm{"VCCZ", 251}, Nm{"EXECZ", 252},
   Nm{"SCC", 253}, Nm{"SRC_LDS_DIRECT", 254}, Nm{"LIT", 255}]

def reg_pairs() -> List<&2, Nm>: [Nm{"VCC", 106}, Nm{"EXEC", 126}]
def float_enc() -> List<&2, Nm>:
  [Nm{"0.5", 240}, Nm{"-0.5", 241}, Nm{"1.0", 242}, Nm{"-1.0", 243},
   Nm{"2.0", 244}, Nm{"-2.0", 245}, Nm{"4.0", 246}, Nm{"-4.0", 247}]
def canon_fwd() -> List<&2, Nm>:
  [Nm{"s0", 0}, Nm{"s1", 1}, Nm{"s2", 2}, Nm{"d", 3}, Nm{"data", 4}]
def canon_in() -> List<&2, Nm>:
  [Nm{"src0", 0}, Nm{"vsrc0", 0}, Nm{"ssrc0", 0}, Nm{"src1", 1}, Nm{"vsrc1", 1},
   Nm{"ssrc1", 1}, Nm{"src2", 2}, Nm{"vdst", 3}, Nm{"sdst", 3}, Nm{"sdata", 3},
   Nm{"data", 4}, Nm{"vdata", 4}, Nm{"data0", 4}, Nm{"vsrc", 4}]

def reg_names_n() -> Nat: 32n
def reg_pairs_n() -> Nat: 2n
def float_enc_n() -> Nat: 8n
def canon_fwd_n() -> Nat: 5n
def canon_in_n() -> Nat: 14n

# A dict lookup is "walk in lockstep and keep the FIRST hit", so the walk is
# structural and the found flag rides along.
def nm_name.go(n: Nat, +off: U32, xs: List<&2, Nm>, +found: Bool, got: String) -> String:
  match n:
    case 0n: got
    case 1n+m:
      match xs:
        case Nil{}: got
        case Nm{nm, +o} <> t:
          +h = U32.is_eq(off, o)
          nm_name.go(m, off, t, Bool.or(found, h), Bool.pick(String, Bool.and(Bool.not(found), h), nm, got))

def nm_off.go(n: Nat, +want: String, xs: List<&2, Nm>, +found: Bool, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match xs:
        case Nil{}: got
        case Nm{nm, +o} <> t:
          +h = String.eq(nm, want)
          nm_off.go(m, want, t, Bool.or(found, h), Bool.pick(U32, Bool.and(Bool.not(found), h), o, got))

def DFLT_OFF() -> U32: 4294967295

def reg_name_of(off: U32) -> String: nm_name.go(reg_names_n(), off, reg_names(), False{}, "")
def pair_name_of(off: U32) -> String: nm_name.go(reg_pairs_n(), off, reg_pairs(), False{}, "")
def float_enc_of(nm: String) -> U32: nm_off.go(float_enc_n(), nm, float_enc(), False{}, FLOAT_ENC_DEFAULT())
def canon_name(id: U32) -> String: nm_name.go(canon_fwd_n(), id, canon_fwd(), False{}, "")

# `f"index {key} out of bounds"` (:28) prints the SIGNED key, and Bend has no
# I32 in the register space, so a U32's two's complement is spelled back here.
def key_text(+key: U32, +neg: Bool) -> String:
  Bool.pick(String, neg, String.concat(["-", u32_text(U32.sub(0, key))]), u32_text(key))

def reg_at(+key: U32, +key_neg: Bool, +r: Rg) -> Res:
  Rg{_, +sz, _, _, _} = r
  Bool.pick(Res, Bool.or(key_neg, U32.is_ge(key, sz)),
    Bad{String.concat(["index ", key_text(key, key_neg), " out of bounds for size ", u32_text(sz)])},
    Res{0, ""})

# `src[a:b]` (:24-27). FOUR tests in source order, and only the first two can
# refuse.
def reg_slice(+start: U32, +start_neg: Bool, has_start: Bool, +stop: U32,
              +stop_neg: Bool, has_stop: Bool, +r: Rg) -> Res:
  Rg{_, +sz, _, _, _} = r
  Bool.pick(Res, Bool.or(Bool.or(start_neg, stop_neg), U32.is_ge(stop, sz)),
    Bad{String.concat(["slice [", key_text(start, start_neg), ":", key_text(stop, stop_neg),
                       "] out of bounds for size ", u32_text(sz)])},
    Res{0, ""})

def fmt_idx(+pfx: String, +idx: U32, +sz: U32, +brk: Bool) -> String:
  Bool.pick(String, U32.is_eq(sz, 1),
    String.concat([pfx, Bool.pick(String, brk, "[", ""), U32.show(idx),
                   Bool.pick(String, brk, "]", "")]),
    String.concat([pfx, "[", U32.show(idx), ":", U32.show(U32.add(idx, U32.sub(sz, 1))), "]"]))

# `Reg.fmt` -- :44-62. EIGHT arms in SOURCE ORDER, and a transposed pair of
# them is a silently wrong kernel, so the order is the specification. The
# ranges are dsl.py's own: 256..511 v, <106 s, a pair at sz==2, a named
# register, 108..123 ttmp, 128..192 an int, 193..208 a negated int.
def fmt_base(+o: U32, +sz: U32, +brk: Bool, +upper: Bool) -> Res:
  Bool.pick(Res, Bool.and(U32.is_ge(o, 256), U32.is_lt(o, 512)),
    Res{0, fmt_idx("v", U32.sub(o, V_LO()), sz, brk)},
  Bool.pick(Res, U32.is_lt(o, 106),
    Res{0, fmt_idx("s", o, sz, brk)},
  Bool.pick(Res, Bool.and(U32.is_eq(sz, 2), Bool.not(String.eq(pair_name_of(o), ""))),
    Res{0, Bool.pick(String, upper, pair_name_of(o), String.to_lower(pair_name_of(o)))},
  Bool.pick(Res, Bool.not(String.eq(reg_name_of(o), "")),
    Res{0, Bool.pick(String, upper, reg_name_of(o), String.to_lower(reg_name_of(o)))},
  Bool.pick(Res, Bool.and(U32.is_ge(o, 108), U32.is_lt(o, 124)),
    Res{0, fmt_idx("ttmp", U32.sub(o, 108), sz, brk)},
  Bool.pick(Res, Bool.and(U32.is_ge(o, 128), U32.is_le(o, 192)),
    Res{0, U32.show(U32.sub(o, 128))},
  Bool.pick(Res, Bool.and(U32.is_ge(o, 193), U32.is_le(o, 208)),
    Res{0, String.concat(["-", U32.show(U32.sub(o, 192))])},
    Bad{String.concat(["unknown register: offset=", U32.show(o), ", sz=", U32.show(sz)])})))))))

# `Reg.fmt`'s modifiers: `.h`, then abs, then neg -- in that order, because
# `-|x|.h` is the string dsl.py builds.
def reg_fmt.mods(res: Res, +r: Rg, +upper: Bool) -> Res:
  match res:
    case Bad{msg}: Bad{msg}
    case Res{+v, +s}:
      Rg{_, _, +neg, +ab, +hi} = r
      +h = Bool.pick(String, hi, String.concat([s, ".h"]), s)
      +a = Bool.pick(String, ab,
        Bool.pick(String, upper, String.concat(["abs(", h, ")"]), String.concat(["|", h, "|"])), h)
      Res{v, Bool.pick(String, neg, String.concat(["-", a]), a)}

def reg_fmt(+r: Rg, +sz_ov: U32, parens: Bool, +upper: Bool) -> Res:
  Rg{+off, +sz, _, _, _} = r
  +n = Bool.pick(U32, U32.is_zero(sz_ov), sz, sz_ov)
  reg_fmt.mods(fmt_base(off, n, Bool.or(parens, U32.is_gt(n, 1)), upper), r, upper)

# `BitField.mask` (:103). A 32-bit field cannot be built with a shift, and
# `dsl.py`'s literal IS 0xFFFFFFFF, so the width-32 arm is its own.
def bf_mask(+f: Fld) -> U32:
  Fld{_, +hi, +lo, _, _, _, _, _} = f
  +bits = U32.add(U32.sub(hi, lo), 1)
  Bool.pick(U32, U32.is_eq(bits, 32), 4294967295, U32.sub(U32.shln(1, U32.to_nat(bits)), 1))

def bf_bits(+f: Fld) -> U32:
  Fld{_, +hi, +lo, _, _, _, _, _} = f
  U32.add(U32.sub(hi, lo), 1)

def wplaced(enc: U32, lo: U32) -> H.I64: H.i64_shl(H.i64_of_i32(enc), U32.to_nat(lo))

# `BitField.set` (:110-129), BOTH refusals. dsl.py's `_raw` is a Python int and
# cannot overflow; `H.i64_shl` SATURATES past 63 and would write a clean zero
# where `blgp` belongs, so a field in word two is refused LOUDLY instead.
def bf_set(+f: Fld, raw: H.I64, +enc: U32, enc_neg: Bool) -> Wrd:
  Fld{+name, +hi, +lo, _, _, _, _, _} = f
  +bits = bf_bits(f)
  +mask = bf_mask(f)
  Bool.pick(Wrd, U32.is_le(hi, 63),
    Bool.pick(Wrd, Bool.or(enc_neg, U32.is_gt(enc, mask)),
      WBad{String.concat(["field '", name, "': value ", U32.show(enc), " doesn't fit in ",
                          U32.show(bits), " bits"])},
      Wrd{H.i64_or(H.i64_and(raw, H.i64_not(wplaced(mask, lo))), wplaced(enc, lo)), ""}),
    WBad{String.concat(["field '", name, "': bits ", U32.show(hi), "..", U32.show(lo),
                        " do not fit a 63-bit instruction word"])})

def src_ov_float(off: U32, known: Bool) -> Ov:
  Ov{OV_FLOAT(), Bool.pick(U32, known, off, FLOAT_ENC_DEFAULT()), 1, False{}, False{}, False{}}

# Inline ints live at 128..192 and inline negatives at 192-n; anything else
# beyond them is the literal marker, `dsl.py:164-168`.
def enc_int(+n: U32) -> Res:
  Bool.pick(Res, U32.is_le(n, 64), Res{U32.add(128, n), ""},
    Bool.pick(Res, U32.is_ge(n, 4294967280), Res{U32.sub(192, n), ""}, Res{255, ""}))

# `Ov.offset` -> the field's raw bits. K_PLAIN, K_SRC and the aligned classes
# pass the offset straight through; only the inline-int class needs a base.
def enc_off.k(k: Nat, +off: U32) -> Res:
  match k:
    case 2n: enc_int(off)
    case 1n: Res{off, ""}
    case 3n: Res{off, ""}
    case 0n: Res{0, ""}
    case _: Res{0, ""}

def enc_off(v: Ov) -> Res:
  Ov{k, off, _, _, _, _} = v
  enc_off.k(U32.to_nat(k), off)

def src_encode.fit(ok: Bool, res: Res, +f: Fld) -> Res:
  match res:
    case Bad{msg}: Bad{msg}
    case Res{+off, s}:
      Fld{+name, _, _, _, _, +rlo, +rhi, _} = f
      Bool.pick(Res, ok, Res{U32.sub(off, rlo), s},
        Bad{String.concat([name, ": offset ", U32.show(off), " out of range (",
                           U32.show(rlo), ", ", U32.show(rhi), ")"])})

def src_encode(+v: Ov, +f: Fld) -> Res:
  Fld{_, _, _, _, _, +rlo, +rhi, _} = f
  +e = enc_off(v)
  src_encode.fit(Bool.and(U32.is_ge(Res.v(e), rlo), U32.is_le(Res.v(e), rhi)), e, f)

# `VGPRField.encode` (:190-198): the 8-bit `.h` bit, and the REFUSAL when a
# `.h` register would not fit the eight bits it shares with the index.
def vgpr_encode.big(ok: Bool, +enc: U32, s: String) -> Res:
  Bool.pick(Res, ok, Res{U32.or(enc, 128), s},
    Bad{String.concat(["VGPRField: v[", U32.show(enc),
                       "].h not encodable in 8-bit field (v[0:127] only for .h)"])})

def vgpr_encode.hi(set: Bool, res: Res) -> Res:
  match res:
    case Bad{msg}: Bad{msg}
    case Res{+enc, +s}:
      Bool.pick(Res, set, vgpr_encode.big(U32.is_lt(enc, 128), enc, s), Res{enc, s})

def vgpr_encode(+v: Ov, +f: Fld) -> Res:
  match v f:
    case Ov{_, _, _, _, _, hb} Fld{_, +hi, +lo, _, _, _, _, _}:
      vgpr_encode.hi(Bool.and(hb, U32.is_eq(U32.add(U32.sub(hi, lo), 1), 8)), src_encode(v, f))

# `AlignedSGPRField` (:200-219). The shift is `align.bit_length() - 1`, so 2
# aligns to 1 and 4 to 2 -- NOT the alignment itself.
def al_shift_of(f: Fld) -> U32:
  Fld{_, _, _, _, _, _, _, align} = f
  Bool.pick(U32, U32.is_eq(align, 2), 1, 2)

def al_encode(+v: Ov, +f: Fld) -> Res:
  match v f:
    case Ov{k, +off, _, _, _, _} Fld{+name, _, _, _, _, _, _, +align}:
      +sgpr = Bool.and(U32.is_ge(off, 0), U32.is_lt(off, 128))
      Bool.pick(Res, U32.is_eq(k, OV_REG()),
        Bool.pick(Res, Bool.and(sgpr, U32.is_eq(U32.and(off, U32.sub(align, 1)), 0)),
          Res{U32.shrn(off, U32.to_nat(al_shift_of(f))), ""},
          Bool.pick(Res, Bool.not(sgpr),
            Bad{String.concat([name, " requires SGPR, got offset ", U32.show(off)])},
            Bad{String.concat([name, " requires ", U32.show(align), "-aligned SGPR, got s[",
                               U32.show(off), "]"])})),
        Bool.pick(Res, Bool.and(U32.is_eq(k, OV_INT()), U32.is_zero(off)), Res{0, ""},
          Bad{String.concat([name, " requires Reg, got ", U32.show(k)])}))

def vdsty_low(vdstx_off: U32) -> U32: U32.xor(U32.and(U32.sub(vdstx_off, VDSTY_LO()), 1), 1)

# `VDSTYField` (:221-232): a VGPR index in [256,512) packed into nine bits.
def vdsty_encode(v: Ov) -> Res:
  Ov{k, +off, _, _, _, _} = v
  Bool.pick(Res, U32.is_eq(k, OV_REG()),
    Bool.pick(Res, Bool.and(U32.is_ge(off, VDSTY_LO()), U32.is_lt(off, 512)),
      Res{U32.shrn(U32.sub(off, VDSTY_LO()), VDSTY_SHIFT()), ""},
      Bad{String.concat(["VDSTYField requires VGPR, got offset ", U32.show(off)])}),
    Bad{"VDSTYField requires Reg, got int"})

# THE INSTRUCTION. `Vf` is one (field, value, present) triple, and its list IS
# `dsl.py:334-335`'s `_fields` order: `set` is a masked overwrite, so the LAST
# write wins and a transposed field list is a silently different word.
type Vf is Data:
  Vf{f: Fld, v: Ov, has: Bool}

def Vf.of(f: Fld, v: Ov, has: Bool) -> Vf: Vf{f, v, has}

def MOD_SRC0_BIT() -> U32: 1
def MOD_SRC1_BIT() -> U32: 2
def MOD_SRC2_BIT() -> U32: 4
def MOD_VDST_BIT() -> U32: 8
def MOD_NEG() -> U32: 0     # neg_bits   (dsl.py:317)
def MOD_ABS() -> U32: 1     # abs_bits   (dsl.py:318)
def MOD_OPSEL() -> U32: 2   # opsel_bits (dsl.py:319)

def src_bit(+name: String) -> U32:
  Bool.pick(U32, String.eq(name, "src0"), MOD_SRC0_BIT(),
    Bool.pick(U32, String.eq(name, "src1"), MOD_SRC1_BIT(),
      Bool.pick(U32, String.eq(name, "src2"), MOD_SRC2_BIT(),
        Bool.pick(U32, String.eq(name, "vdst"), MOD_VDST_BIT(), 0))))

def mod_hit(+m: U32, v: Ov) -> Bool:
  Ov{_, _, _, +neg, +ab, +hi} = v
  Bool.pick(Bool, U32.is_eq(m, MOD_NEG()), neg,
    Bool.pick(Bool, U32.is_eq(m, MOD_ABS()), ab,
      Bool.pick(Bool, U32.is_eq(m, MOD_OPSEL()), hi, False{})))

# dsl.py:313-319, ONE accumulator per modifier: a clause is "this field's name
# owns this bit AND the value is a Reg AND that modifier is set".
def mod_mask(+m: U32, +bit: U32, vfs: List<&2, Vf>) -> U32:
  match vfs:
    case Nil{}: 0
    case Vf{f, +v, +has} <> t:
      match f v:
        case Fld{+name, _, _, _, _, _, _, _} Ov{k, _, _, _, _, _}:
          +one = Bool.and(U32.is_eq(src_bit(name), bit),
            Bool.and(has, Bool.and(U32.is_eq(k, OV_REG()), mod_hit(m, v))))
          +rest = mod_mask(m, bit, t)
          Bool.pick(U32, one, U32.or(bit, rest), rest)

def fld_encode.k(k: Nat, +dflt: U32, +off: U32, +f: Fld, +v: Ov, has: Bool) -> Res:
  match k:
    case 0n: Bool.pick(Res, has, Res{off, ""}, Res{dflt, ""})
    case 1n: Res{dflt, ""}
    case 2n: Bool.pick(Res, has, Res{off, ""}, Res{dflt, ""})
    case 3n: Bool.pick(Res, has, src_encode(v, f), Res{dflt, ""})
    case 4n: Bool.pick(Res, has, vgpr_encode(v, f), Res{dflt, ""})
    case 5n: Bool.pick(Res, has, src_encode(v, f), Res{dflt, ""})
    case 6n: Bool.pick(Res, has, src_encode(v, f), Res{dflt, ""})
    case 7n: Bool.pick(Res, has, al_encode(v, f), Res{dflt, ""})
    case 8n: Bool.pick(Res, has, al_encode(v, f), Res{dflt, ""})
    case 9n: Bool.pick(Res, has, al_encode(v, f), Res{dflt, ""})
    case 10n: Bool.pick(Res, has, vdsty_encode(v), Bad{"VDSTYField requires Reg, got int"})
    case _: Bool.pick(Res, has, Res{off, ""}, Res{dflt, ""})

def fld_encode(+f: Fld, +v: Ov, has: Bool) -> Res:
  match f v:
    case Fld{_, _, _, dflt, kind, _, _, _} Ov{_, off, _, _, _, _}:
      fld_encode.k(U32.to_nat(kind), dflt, off, f, v, has)

def raw_step.go(res: Res, +f: Fld, raw: H.I64) -> Wrd:
  match res:
    case Bad{msg}: WBad{msg}
    case Res{+val, s}: bf_set(f, raw, val, Bool.not(U32.is_le(val, bf_mask(f))))

def raw_step(+vf: Vf, raw: H.I64) -> Wrd:
  Vf{+f, v, has} = vf
  raw_step.go(fld_encode(f, v, has), f, raw)

def raw_walk.go(+vfs: List<&2, Vf>, prior: Wrd) -> Wrd:
  match vfs:
    case Nil{}: prior
    case +h <> t:
      match prior:
        case WBad{msg}: WBad{msg}
        case Wrd{praw, pacc}: raw_walk.go(t, raw_step(h, praw))

def raw_walk(vfs: List<&2, Vf>) -> Wrd: raw_walk.go(vfs, Wrd{H.i64_zero(), ""})

def needs_literal.k(k: Nat, +off: U32) -> Bool:
  match k:
    case 2n: Bool.not(Bool.or(U32.is_le(off, 64), U32.is_ge(off, 4294967280)))
    case _: False{}

def needs_literal(v: Ov) -> Bool:
  Ov{k, off, _, _, _, _} = v
  needs_literal.k(U32.to_nat(k), off)

def ADJ_SRC2_BITS() -> U32: 32     # cndmask / _co_ci_ / VOP3SD / cmp
def ADJ_VDST_BITS() -> U32: 32
def ADJ_ADDR_BITS() -> U32: 64
def ADJ_ADDR_BITS2() -> U32: 32
def ADJ_SADDR_NULL() -> U32: 124
def ADJ_SADDR_M0() -> U32: 125
def ADJ_VADDR_MULT() -> U32: 32    # max(1, offen + idxen) * 32
def ADJ_CBSZ_SHIFT() -> U32: 8
def ADJ_BLGP_SHIFT() -> U32: 61
def ADJ_MFMA_SEL_MASK() -> U32: 7
def MFMA_CBSZ_LO() -> U32: 0
def REG_STRIDE() -> U32: 32

def has_name_bit(name: String, sub: String) -> Bool: String.contains(name, sub)
def is_vop3sd(cls: String) -> Bool: String.contains(cls, "VOP3SD")

# GLOBAL/FLAT: a narrow address when `saddr` is NULL or M0, unless the op is
# exempt -- `dsl.py:364` reads the encoded `saddr` back out of the word.
def adj_addr_bits(+saddr_raw: U32, exempt: Bool) -> U32:
  +nul = Bool.or(U32.is_eq(saddr_raw, ADJ_SADDR_NULL()), U32.is_eq(saddr_raw, ADJ_SADDR_M0()))
  Bool.pick(U32, Bool.or(exempt, Bool.not(nul)), ADJ_ADDR_BITS2(), ADJ_ADDR_BITS())

def mfma_regs(+x: U32) -> U32:
  Bool.pick(U32, U32.is_eq(x, MFMA_CBSZ_LO()), 8,
    Bool.pick(U32, U32.is_eq(x, 1), 8,
      Bool.pick(U32, U32.is_eq(x, 2), 6,
        Bool.pick(U32, U32.is_eq(x, 3), 6, Bool.pick(U32, U32.is_eq(x, 4), 4, 8)))))

def mfma_bits(cbsz: U32, blgp: U32) -> U32: U32.mul(mfma_regs(cbsz), REG_STRIDE())

def num_srcs(has_src2: Bool, has_s1: Bool, has_s0: Bool) -> U32:
  Bool.pick(U32, has_src2, 3, Bool.pick(U32, has_s1, 2, Bool.pick(U32, has_s0, 1, 0)))

# `_variant_suffix` (:423-437). 255 -> _LIT, 249 -> _SDWA or _DPP8 by arch.
def vs_off.k(k: Nat, is_cdna: Bool) -> Maybe<&2, String>:
  match k:
    case 249n: Some{Bool.pick(String, is_cdna, "_SDWA", "_DPP8")}
    case 250n: Some{"_DPP16"}
    case 255n: Some{"_LIT"}
    case _: None{}

def vs_off(+off: U32, is_cdna: Bool) -> Maybe<&2, String>: vs_off.k(U32.to_nat(off), is_cdna)

def CANON_SEED() -> U32: 32
def BASE_SIZE_ROUND() -> U32: 8
def BASE_SIZE_DIV() -> U32: 8
def REG_MIN() -> U32: 1

def EXEMPT_LO1() -> U32: 106
def EXEMPT_HI1() -> U32: 127
def EXEMPT_LO2() -> U32: 249
def EXEMPT_HI2() -> U32: 255
def NORESIZE_A() -> U32: 124
def NORESIZE_B() -> U32: 125
def NORESIZE_C() -> U32: 240
def NORESIZE_D() -> U32: 256

# THE FIELD CLASSES. `Fld.of` is the only constructor that carries all eight
# numbers; the rest are dsl.py's five subclasses, and each one's constants are
# `dsl.py:133-232`'s.
def Fld.of(nm: String, hi: U32, lo: U32, dflt: U32, kind: U32, rlo: U32, rhi: U32, align: U32) -> Fld:
  Fld{nm, hi, lo, dflt, kind, rlo, rhi, align}

def Fld.valid_n(+f: Fld) -> U32:
  Fld{_, _, _, _, _, +rlo, +rhi, _} = f
  U32.add(U32.sub(rhi, rlo), 1)

def Fld.plain(nm: String, hi: U32, lo: U32) -> Fld:
  Fld.of(nm, hi, lo, 0, K_PLAIN(), 0, 0, 1)
def Fld.fixed(nm: String, hi: U32, lo: U32, dflt: U32) -> Fld:
  Fld.of(nm, hi, lo, dflt, K_FIXED(), 0, 0, 1)
def Fld.src(nm: String, hi: U32, lo: U32) -> Fld:
  Fld.of(nm, hi, lo, 0, K_SRC(), SRC_LO(), 511, 1)
def Fld.vgpr(nm: String, hi: U32, lo: U32) -> Fld:
  Fld.of(nm, hi, lo, 0, K_VGPR(), V_LO(), V_HI(), 1)
def Fld.ssrc(nm: String, hi: U32, lo: U32) -> Fld:
  Fld.of(nm, hi, lo, 0, K_SSRC(), 0, 255, 1)
def Fld.sbase(nm: String, hi: U32, lo: U32) -> Fld:
  Fld.of(nm, hi, lo, 0, K_SBASE(), 0, 0, 2)

def ALIGN_SRSC() -> U32: 4

def Ov.none() -> Ov: Ov{OV_NONE(), 0, 1, False{}, False{}, False{}}
def Ov.reg(off: U32, sz: U32, neg: Bool, ab: Bool, hi: Bool) -> Ov: Ov{OV_REG(), off, sz, neg, ab, hi}
def Ov.int(n: U32) -> Ov: Ov{OV_INT(), n, 1, False{}, False{}, False{}}

def fields_of(fs: List<&2, Fld>) -> String:
  match fs:
    case Nil{}: ""
    case Fld{nm, hi, lo, _, _, _, _, _} <> t:
      String.concat([nm, ":", U32.show(hi), ":", U32.show(lo), ",", fields_of(t)])

def hi_max(fs: List<&2, Fld>) -> U32:
  match fs:
    case Nil{}: 0
    case Fld{_, hi, _, _, _, _, _, _} <> t: U32.max(hi, hi_max(t))

# THE GATE'S HELPERS. Each exists because a generated row needs it.

def bs(b: Bool) -> String: Bool.pick(String, b, "True", "False")

def rg_eq(+a: Rg, +b: Rg) -> Bool:
  match a b:
    case Rg{oa, sa, na, aba, hia} Rg{ob, sb, nb, abb, hib}:
      Bool.and(Bool.and(U32.is_eq(oa, ob), U32.is_eq(sa, sb)),
        Bool.and(Bool.not(Bool.xor(na, nb)),
          Bool.and(Bool.not(Bool.xor(aba, abb)), Bool.not(Bool.xor(hia, hib)))))

def hex1(v: U32) -> String:
  +n = U32.and(v, 15)
  String.from_list([Char.from_u32(Bool.pick(U32, U32.is_lt(n, 10),
    U32.add(48, n), U32.add(97, U32.sub(n, 10))))])

def hex2(+v: U32) -> String: String.concat([hex1(U32.shrn(v, 4n)), hex1(v)])

def hex4(+v: U32) -> String:
  String.concat([hex1(U32.shrn(v, 12n)), hex1(U32.shrn(v, 8n)),
                 hex1(U32.shrn(v, 4n)), hex1(U32.and(v, 15))])

def hex8(+v: U32) -> String:
  String.concat([hex4(U32.shrn(v, 16n)), hex4(U32.and(v, 65535))])

# CPython's `f"{x:#010x}"` -- OF A WORD. `#010x` pads to a WIDTH, so the high
# WORD is omitted rather than zero-printed and the low half keeps its zeros.
def hexhi.go(k: Nat, zero: Bool, +hi: U32, acc: String) -> String:
  match k:
    case 0n: acc
    case 1n+j:
      match zero:
        case True{}: hexhi.go(j, U32.is_zero(U32.shrn(hi, 4n)), U32.shrn(hi, 4n), acc)
        case False{}: hexhi.go(j, U32.is_zero(U32.shrn(hi, 4n)), U32.shrn(hi, 4n),
                               String.concat([hex1(U32.and(hi, 15)), acc]))

def hexhi(+hi: U32) -> String: hexhi.go(8n, U32.is_zero(hi), hi, "")

def hexw(+w: H.I64) -> String:
  +hi = H.hi32(w)
  +lo = hex8(H.lo32(w))
  String.concat(["0x", Bool.pick(String, U32.is_zero(hi), lo, String.concat([hexhi(hi), lo]))])

def bf_in_word(+f: Fld) -> Bool:
  Fld{_, +hi, _, _, _, _, _, _} = f
  U32.is_le(hi, 63)

def bfs.go(r: Wrd) -> String:
  match r:
    case Wrd{w, s}: hexw(w)
    case WBad{msg}: String.concat(["REFUSE:", msg])

def bfs(f: Fld, raw: H.I64, +val: U32) -> String: bfs.go(bf_set(f, raw, val, False{}))

def is_some(m: Maybe<&2, String>) -> Bool:
  match m:
    case Some{s}: True{}
    case None{}: False{}

def wbyte(+w: H.I64, +b: Nat) -> U32:
  +i = Nat.mul(b, 8n)
  Bool.pick(U32, U32.is_lt(U32.from_nat(b), 4),
    U32.shrn(H.lo32(w), i), U32.shrn(H.hi32(w), Nat.sub(i, 32n)))

def bytes_of.go(n: Nat, +b: Nat, +w: H.I64, acc: String) -> String:
  match n:
    case 0n: acc
    case 1n+m: bytes_of.go(m, Nat.add(b, 1n), w, String.concat([acc, hex2(wbyte(w, b))]))

def bytes_of(w: H.I64, sz: U32) -> String: bytes_of.go(U32.to_nat(sz), 0n, w, "")

def canon_of_text(+id: U32) -> String:
  Bool.pick(String, U32.is_eq(id, DFLT_OFF()), "None", canon_name(id))

def ref(msg: String) -> String: String.concat(["REFUSE:", msg])

# the SAME eight strings `_NAMES` holds at dsl.py:14
def FLOAT_SPELL.go(off: Nat, dflt: String) -> String:
  match off:
    case 240n: "0.5"
    case 241n: "-0.5"
    case 242n: "1.0"
    case 243n: "-1.0"
    case 244n: "2.0"
    case 245n: "-2.0"
    case 246n: "4.0"
    case 247n: "-4.0"
    case _: dflt

def FLOAT_SPELL(off: U32) -> String: FLOAT_SPELL.go(U32.to_nat(off), "")

def float_enc_of_text(+nm: String) -> String:
  +off = float_enc_of(nm)
  Bool.pick(String, U32.is_eq(off, DFLT_OFF()), "255", FLOAT_SPELL(off))

def enc_text(+res: Res) -> String:
  match res:
    case Res{v, s}: u32_text(v)
    case Bad{msg}: ref(msg)

def vs_text(m: Maybe<&2, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "None"
