# tinybendygrad/renderer/x86.bend -- `tinygrad/renderer/x86.py` (779 lines).


#   matcher (`tinygrad/uop/ops.py:1789`); a `List<&2, Pattern>` needs a pattern

import Base
import ./../LAWS/spec.bend as S

# `Hex` -- `binary.hex()` (x86.py:777). Base has decimal `Nat.show`/`U32.show` and

def Hex.alpha(+b: U32) -> String:
  match b:
    case 0: "0"
    case 1: "1"
    case 2: "2"
    case 3: "3"
    case 4: "4"
    case 5: "5"
    case 6: "6"
    case 7: "7"
    case 8: "8"
    case 9: "9"
    case 10: "a"
    case 11: "b"
    case 12: "c"
    case 13: "d"
    case 14: "e"
    case 15: "f"
    case _: "?"

def Hex.digit(+b: U32) -> String: Hex.alpha(b)

def Hex.nibble(+b: U32) -> U32: U32.and(b, 15)

def Hex.byte(+b: U32) -> String:
  String.concat([Hex.digit(Hex.nibble(U32.shrn(b, 4n))), Hex.digit(Hex.nibble(b))])


def Hex.bytes.go(bs: List<&2, U32>, +acc: String) -> String:
  match bs:
    case Nil{}: acc
    case h <> t: Hex.bytes.go(t, String.concat([acc, Hex.byte(h)]))

# STAGE 1 -- THE REGISTER TABLE. x86.py:173-192.

type Reg is Data:
  Reg{name: String, index: U32, size: U32, s4: String, s2: String, s1: String}

def Reg.of(+nm: String, +ix: U32, +sz: U32, +a: String, +b: String, +c: String) -> Reg:
  Reg{nm, ix, sz, a, b, c}

def Reg.name(r: Reg) -> String:
  match r:
    case Reg{name, index, size, s4, s2, s1}: name

def Reg.index(r: Reg) -> U32:
  match r:
    case Reg{name, index, size, s4, s2, s1}: index

def Reg.size(r: Reg) -> U32:
  match r:
    case Reg{name, index, size, s4, s2, s1}: size

def Reg.s4(r: Reg) -> String:
  match r:
    case Reg{name, index, size, s4, s2, s1}: s4

def Reg.s2(r: Reg) -> String:
  match r:
    case Reg{name, index, size, s4, s2, s1}: s2

def Reg.s1(r: Reg) -> String:
  match r:
    case Reg{name, index, size, s4, s2, s1}: s1


def Reg.tail(+i: U32) -> String:
  match i:
    case 0: "ax"
    case 1: "cx"
    case 2: "dx"
    case 3: "bx"
    case 4: "sp"
    case 5: "bp"
    case 6: "si"
    case 7: "di"
    case _: "?"

def Reg.tail_is_x(+i: U32) -> Bool:
  match i:
    case 0: True{}
    case 1: True{}
    case 2: True{}
    case 3: True{}
    case _: False{}

def Reg.tail_lo(+i: U32) -> String:
  String.take(Reg.tail(i), 1n)

def Reg.rname(+i: U32) -> String:
  Bool.pick(String, U32.is_lt(i, 8), String.concat(["r", Reg.tail(i)]), String.concat(["r", U32.show(i)]))

def Reg.s4n(+i: U32) -> String:
  Bool.pick(String, U32.is_lt(i, 8), String.concat(["e", Reg.tail(i)]), String.concat(["r", U32.show(i), "d"]))

def Reg.s2n(+i: U32) -> String:
  Bool.pick(String, U32.is_lt(i, 8), Reg.tail(i), String.concat(["r", U32.show(i), "w"]))

def Reg.s1n.of(+x: Bool, +i: U32) -> String:
  match x:
    case True{}: String.concat([Reg.tail_lo(i), "l"])
    case False{}: Bool.pick(String, U32.is_lt(i, 8), String.concat([Reg.tail(i), "l"]),
      String.concat(["r", U32.show(i), "b"]))

def Reg.s1n(+i: U32) -> String:
  # the one place a SUB-NAME is arithmetic rather than a prefix: the 1-byte form of
  Reg.s1n.of(Reg.tail_is_x(i), i)

def Reg.gpr(+i: U32) -> Reg: Reg.of(Reg.rname(i), i, 8, Reg.s4n(i), Reg.s2n(i), Reg.s1n(i))


def Reg.gpr_list.go(+ixs: List<&2, Nat>, +acc: List<&2, Reg>) -> List<&2, Reg>:
  match ixs:
    case Nil{}: acc
    case h <> t: Reg.gpr_list.go(t, List.append(&2, Reg, acc, [Reg.gpr(U32.from_nat(h))]))

def Reg.gpr_list() -> List<&2, Reg>: Reg.gpr_list.go(List.range(16n), Nil{})

def Reg.rname_xmm(+i: U32) -> String: String.concat(["xmm", U32.show(i)])

def Reg.xmm(+i: U32) -> Reg:
  Reg.of(Reg.rname_xmm(i), i, 16, Reg.rname_xmm(i), Reg.rname_xmm(i), Reg.rname_xmm(i))

def Reg.xmm_list.go(+ixs: List<&2, Nat>, +acc: List<&2, Reg>) -> List<&2, Reg>:
  match ixs:
    case Nil{}: acc
    case h <> t: Reg.xmm_list.go(t, List.append(&2, Reg, acc, [Reg.xmm(U32.from_nat(h))]))

def Reg.wgpr_drop(idx: U32) -> U32: Bool.pick(U32, U32.is_eq(idx, 4), 1, 0)

def Reg.wgpr_push.of(h: Nat, +acc: List<&2, Reg>, arm: U32) -> List<&2, Reg>:
  match arm:
    case 1: acc
    case _: List.append(&2, Reg, acc, [Reg.gpr(U32.from_nat(h))])

def Reg.wgpr_push.go(ixs: List<&2, Nat>, +n: U32, +acc: List<&2, Reg>) -> List<&2, Reg>:
  match ixs:
    case Nil{}: acc
    case h <> t: Reg.wgpr_push.go(t, U32.inc(n), Reg.wgpr_push.of(h, acc, Reg.wgpr_drop(n)))

def Reg.gpr_hit.of(+ok: Bool, r: Reg, rest: Maybe<&2, Reg>) -> Maybe<&2, Reg>:
  match ok:
    case True{}: Some{r}
    case False{}: rest

def Reg.gpr_find_by_name.go(+rs: List<&2, Reg>, +nm: String) -> Maybe<&2, Reg>:
  match rs:
    case Nil{}: None{}
    case +h <> t: Reg.gpr_hit.of(String.eq(Reg.name(h), nm), Reg.of(Reg.name(h), Reg.index(h),
      Reg.size(h), Reg.s4(h), Reg.s2(h), Reg.s1(h)), Reg.gpr_find_by_name.go(t, nm))

def Reg.gpr_find_by_name(+nm: String) -> Maybe<&2, Reg>: Reg.gpr_find_by_name.go(Reg.gpr_list(), nm)

def Reg.gpr_at.go(+rs: List<&2, Reg>, +i: U32, +n: U32) -> Reg:
  match rs:
    case Nil{}: Reg.of("?", 99, 0, "?", "?", "?")
    case h <> t: Bool.pick(Reg, U32.is_eq(n, i), h, Reg.gpr_at.go(t, i, U32.inc(n)))

def Reg.xmm_at.go(+rs: List<&2, Reg>, +i: U32, +n: U32) -> Reg:
  match rs:
    case Nil{}: Reg.of("?", 99, 0, "?", "?", "?")
    case h <> t: Bool.pick(Reg, U32.is_eq(n, i), h, Reg.xmm_at.go(t, i, U32.inc(n)))

def Reg.str_of(r: Reg, +sz: U32) -> String:
  Reg{name, _, _, s4, s2, s1} = r
  # `reg_strs[o].get(size, o)` -- the FALLBACK IS THE BASE NAME.
  match sz:
    case 4: s4
    case 2: s2
    case 1: s1
    case _: name

def Reg.strs_lookup.of(+m: Maybe<&2, Reg>, +nm: String, +sz: U32) -> String:
  match m:
    case Some{r}: Reg.str_of(r, sz)
    case None{}: nm


def Reg.strs_lookup(+nm: String, +sz: U32) -> String:
  Reg.strs_lookup.of(Reg.gpr_find_by_name(nm), nm, sz)


def op_names() -> List<&2, String>: [
    "FRAME_INDEX", "LABEL", "LOOP_CMP", "LEA", "MOV", "MOVm", "MOVi", "MOVABS", "VMOVSS",
    "VMOVSD", "VMOVUPS", "VMOVSSm", "VMOVSDm", "VMOVUPSm", "MOVZX", "MOVSX", "MOVSXD",
    "VCVTPH2PS", "VCVTPS2PH", "VCVTSS2SD", "VCVTSD2SS", "VCVTSI2SS", "VCVTSI2SD", "VCVTTSS2SI",
    "VCVTTSD2SI", "VMOVD", "VMOVQ", "VMOVDm", "VMOVQm", "VCMPSS", "VCMPSD", "SETNE", "SETE",
    "SETL", "SETB", "CMOVNE", "CMOVE", "CMOVL", "CMOVB", "VBLENDVPS", "VBLENDVPD", "JNE", "JE",
    "JL", "JB", "JGE", "JMP", "VINSERTPS", "VPSRLDQ", "VPEXTRW", "VPEXTRD", "VPINSRW",
    "VPINSRD", "IDIV", "DIV", "ADD", "ADDi", "SUB", "SUBi", "IMUL", "IMULi", "AND", "ANDi",
    "XOR", "XORi", "OR", "ORi", "SHL", "SHLi", "SHR", "SHRi", "SAR", "SARi", "CMP", "CMPi",
    "VROUNDSS", "VROUNDSD", "VSQRTSS", "VSQRTSD", "VADDSS", "VADDSD", "VSUBSS", "VSUBSD",
    "VMULSS", "VMULSD", "VDIVSS", "VDIVSD", "RET",
 ]

def op_len() -> U32: U32.from_nat(List.length(&2, String, op_names()))

# `X86Ops[op.name]` is the forward lookup and `X86Ops(n).name` the reverse; both are

def Op.base() -> U32: 76

def Op.fwd(+ns: List<&2, String>, +nm: String, +i: U32) -> String:
  match ns:
    case Nil{}: "KeyError"
    case h <> t: Bool.pick(String, String.eq(h, nm), U32.show(U32.add(Op.base(), i)), Op.fwd(t, nm, U32.inc(i)))

def Op.rev(+ns: List<&2, String>, +want: U32, +i: U32) -> String:
  match ns:
    case Nil{}: "ValueError"
    case h <> t: Bool.pick(String, U32.is_eq(U32.add(Op.base(), i), want), h, Op.rev(t, want, U32.inc(i)))

# STAGE 2b -- THE OPERAND CLASSES. x86.py:55-86 and :279-280.

type Enc is Data:
  Enc{name: String, opc: U32, reg: U32, has_reg: Bool, pp: U32, sel: U32, we: U32}

def Enc.of(+nm: String, +o: U32, +r: U32, +hr: Bool, +p: U32, +s: U32, +w: U32) -> Enc: Enc{nm, o, r, hr, p, s, w}

def Enc.name(e: Enc) -> String:
  match e:
    case Enc{name, opc, reg, has_reg, pp, sel, we}: name

def Enc.opc(e: Enc) -> U32:
  match e:
    case Enc{name, opc, reg, has_reg, pp, sel, we}: opc

def Enc.pp(e: Enc) -> U32:
  match e:
    case Enc{name, opc, reg, has_reg, pp, sel, we}: pp

def Enc.sel(e: Enc) -> U32:
  match e:
    case Enc{name, opc, reg, has_reg, pp, sel, we}: sel

def Enc.we_sel(e: Enc) -> U32:
  match e:
    case Enc{name, opc, reg, has_reg, pp, sel, we}: we


def Enc.none() -> Enc: Enc.of("-", 0, 0, False{}, 0, 0, 0)


def Op.has(+nm: String, +ns: List<&2, String>) -> Bool:
  match ns:
    case Nil{}: False{}
    case h <> t: Bool.pick(Bool, String.eq(h, nm), True{}, Op.has(nm, t))

def Op.in_.go(+nm: String, +which: U32, +i: U32) -> Bool:
  match which:
    case 0: Op.has(nm, ["MOV", "CMOVB", "CMOVE", "CMOVNE", "CMOVL"])
    case 1: Op.has(nm, ["ADD", "ADDi", "AND", "ANDi", "XOR", "XORi", "OR", "ORi", "IMUL", "SUB", "SUBi",
                        "SHL", "SHLi", "SHR", "SHRi", "SAR", "SARi", "IDIV", "DIV", "CMOVNE", "CMOVE",
                        "CMOVL", "CMOVB"])
    case 2: Op.has(nm, ["ADD", "SUB", "AND", "OR", "XOR", "IMUL", "CMP", "VADDSS", "VADDSD", "VSUBSS",
                        "VSUBSD", "VMULSS", "VMULSD", "VDIVSS", "VDIVSD", "VBLENDVPS", "VBLENDVPD",
                        "VCMPSS", "VCMPSD", "VROUNDSS", "VROUNDSD", "VSQRTSS", "VSQRTSD", "VINSERTPS",
                        "VPINSRW", "VPINSRD", "CMOVNE", "CMOVE", "CMOVL", "CMOVB", "VCVTSI2SS",
                        "VCVTSI2SD", "VCVTSS2SD", "VCVTSD2SS", "IDIV", "DIV"])
    case 3: Op.has(nm, ["MOVm", "MOVi", "VMOVSSm", "VMOVSDm", "VMOVUPSm", "VMOVDm", "VMOVQm", "ADDi",
                        "SUBi", "ANDi", "ORi", "XORi", "SHL", "SHLi", "SHR", "SHRi", "SAR", "SARi",
                        "SETNE", "SETE", "SETL", "SETB", "VCVTPS2PH", "VPEXTRW", "VPEXTRD"])
    case 4: Op.has(nm, ["CMOVB", "CMOVL", "CMOVE", "CMOVNE", "SETB", "SETL", "SETE", "SETNE", "JB", "JL",
                        "JE", "JNE", "JGE"])
    case 5: Op.has(nm, ["CMP", "CMPi", "ADD", "ADDi", "SUB", "SUBi", "IMUL", "IMULi", "IDIV", "DIV",
                        "SHL", "SHLi", "SHR", "SHRi", "SAR", "SARi", "AND", "ANDi", "XOR", "XORi",
                        "OR", "ORi"])
    case 6: Op.has(nm, ["VPEXTRW", "VPEXTRD", "VCVTTSS2SI", "VCVTTSD2SI", "VMOVDm", "VMOVQm"])
    case _: False{}


def Op.in_(+nm: String, +which: U32) -> Bool: Op.in_.go(nm, which, 0)

# which: 0 Copy, 1 TwoAddress, 2 Rm2nd, 3 WriteMem, 4 ReadFlags, 5 WriteFlags,

def Op.is_x.of(m: Maybe<&2, Char>) -> Bool:
  match m:
    case Some{c}: String.eq(String.from_list([c]), "V")
    case None{}: False{}

def Op.is_x(+nm: String) -> Bool:
  Op.is_x.of(String.get(nm, 0n))

def Op.rm1st_lit(+nm: String) -> Bool:
  Op.has(nm, ["MOV", "VMOVSS", "VMOVSD", "VMOVUPS", "MOVZX", "MOVSX", "MOVSXD", "VMOVD", "VMOVQ",
              "VCVTTSS2SI", "VCVTTSD2SI", "VCVTPH2PS", "CMPi", "IMULi", "LEA", "VPSRLDQ"])

# THE FORMULA, `x86.py:86`: `Rm1st = {...} | (Rm2nd & TwoAddress)`.

def Op.xmm_ops(+nm: String) -> Bool:
  # `{op for op in X86Ops if op.name.startswith('V')} - GPR_DEST_OPS`
  Bool.and(Op.is_x(nm), Bool.not(Op.in_(nm, 6)))

def Op.rm1st(+nm: String) -> Bool:
  Bool.or(Op.rm1st_lit(nm), Bool.and(Op.in_(nm, 2), Op.in_(nm, 1)))


def Op.member(+nm: String, +which: U32) -> Bool:
  match which:
    case 7: Op.rm1st(nm)
    case 8: Op.xmm_ops(nm)
    case _: Op.in_(nm, which)


def Op.set_names.go(+ns: List<&2, String>, +which: U32, +i: U32, +acc: List<&2, String>) -> List<&2, String>:
  match ns:
    case Nil{}: acc
    case +h <> t:
      Op.set_names.go(t, which, U32.inc(i),
        Bool.pick(List<&2, String>, Op.member(h, which), List.append(&2, String, acc, [h]), acc))

# STAGE 3 -- THE MOV SPELLING. x86.py:281-289.

# `to_int` (x86.py:199) -- `{dtypes.float16: dtypes.int16, dtypes.float32: dtypes.int32,
# STAGE 4 -- THE ENCODING TABLE. x86.py:624-687.

def enc_table() -> List<&2, Enc>: [
  Enc.of("ADD", 3, 0, False{}, 0, 0, 0),
  Enc.of("ADDi", 129, 0, True{}, 0, 0, 0),
  Enc.of("AND", 35, 0, False{}, 0, 0, 0),
  Enc.of("ANDi", 129, 4, True{}, 0, 0, 0),
  Enc.of("CMOVB", 3906, 0, False{}, 0, 0, 0),
  Enc.of("CMOVE", 3908, 0, False{}, 0, 0, 0),
  Enc.of("CMOVL", 3916, 0, False{}, 0, 0, 0),
  Enc.of("CMOVNE", 3909, 0, False{}, 0, 0, 0),
  Enc.of("CMP", 59, 0, False{}, 0, 0, 0),
  Enc.of("CMPi", 129, 7, True{}, 0, 0, 0),
  Enc.of("DIV", 247, 6, True{}, 0, 0, 0),
  Enc.of("IDIV", 247, 7, True{}, 0, 0, 0),
  Enc.of("IMUL", 4015, 0, False{}, 0, 0, 0),
  Enc.of("IMULi", 105, 0, False{}, 0, 0, 0),
  Enc.of("LEA", 141, 0, False{}, 0, 0, 0),
  Enc.of("MOV", 139, 0, False{}, 0, 0, 0),
  Enc.of("MOVSX", 4031, 0, False{}, 0, 0, 0),
  Enc.of("MOVSXD", 99, 0, False{}, 0, 0, 0),
  Enc.of("MOVZX", 4023, 0, False{}, 0, 0, 0),
  Enc.of("MOVi", 199, 0, True{}, 0, 0, 0),
  Enc.of("MOVm", 137, 0, False{}, 0, 0, 0),
  Enc.of("OR", 11, 0, False{}, 0, 0, 0),
  Enc.of("ORi", 129, 1, True{}, 0, 0, 0),
  Enc.of("SAR", 211, 7, True{}, 0, 0, 0),
  Enc.of("SARi", 193, 7, True{}, 0, 0, 0),
  Enc.of("SETB", 3986, 0, True{}, 0, 0, 0),
  Enc.of("SETE", 3988, 0, True{}, 0, 0, 0),
  Enc.of("SETL", 3996, 0, True{}, 0, 0, 0),
  Enc.of("SETNE", 3989, 0, True{}, 0, 0, 0),
  Enc.of("SHL", 211, 4, True{}, 0, 0, 0),
  Enc.of("SHLi", 193, 4, True{}, 0, 0, 0),
  Enc.of("SHR", 211, 5, True{}, 0, 0, 0),
  Enc.of("SHRi", 193, 5, True{}, 0, 0, 0),
  Enc.of("SUB", 43, 0, False{}, 0, 0, 0),
  Enc.of("SUBi", 129, 5, True{}, 0, 0, 0),
  Enc.of("VADDSD", 88, 0, False{}, 3, 1, 0),
  Enc.of("VADDSS", 88, 0, False{}, 2, 1, 0),
  Enc.of("VBLENDVPD", 75, 0, False{}, 1, 3, 0),
  Enc.of("VBLENDVPS", 74, 0, False{}, 1, 3, 0),
  Enc.of("VCMPSD", 194, 0, False{}, 3, 1, 0),
  Enc.of("VCMPSS", 194, 0, False{}, 2, 1, 0),
  Enc.of("VCVTPH2PS", 19, 0, False{}, 1, 2, 0),
  Enc.of("VCVTPS2PH", 29, 0, False{}, 1, 3, 0),
  Enc.of("VCVTSD2SS", 90, 0, False{}, 3, 1, 0),
  Enc.of("VCVTSI2SD", 42, 0, False{}, 3, 1, 2),
  Enc.of("VCVTSI2SS", 42, 0, False{}, 2, 1, 2),
  Enc.of("VCVTSS2SD", 90, 0, False{}, 2, 1, 0),
  Enc.of("VCVTTSD2SI", 44, 0, False{}, 3, 1, 3),
  Enc.of("VCVTTSS2SI", 44, 0, False{}, 2, 1, 3),
  Enc.of("VDIVSD", 94, 0, False{}, 3, 1, 0),
  Enc.of("VDIVSS", 94, 0, False{}, 2, 1, 0),
  Enc.of("VINSERTPS", 33, 0, False{}, 1, 3, 0),
  Enc.of("VMOVD", 110, 0, False{}, 1, 1, 0),
  Enc.of("VMOVDm", 126, 0, False{}, 1, 1, 0),
  Enc.of("VMOVQ", 110, 0, False{}, 1, 1, 1),
  Enc.of("VMOVQm", 126, 0, False{}, 1, 1, 1),
  Enc.of("VMOVSD", 16, 0, False{}, 3, 1, 0),
  Enc.of("VMOVSDm", 17, 0, False{}, 3, 1, 0),
  Enc.of("VMOVSS", 16, 0, False{}, 2, 1, 0),
  Enc.of("VMOVSSm", 17, 0, False{}, 2, 1, 0),
  Enc.of("VMOVUPS", 16, 0, False{}, 0, 1, 0),
  Enc.of("VMOVUPSm", 17, 0, False{}, 0, 1, 0),
  Enc.of("VMULSD", 89, 0, False{}, 3, 1, 0),
  Enc.of("VMULSS", 89, 0, False{}, 2, 1, 0),
  Enc.of("VPEXTRD", 22, 0, False{}, 1, 3, 0),
  Enc.of("VPEXTRW", 21, 0, False{}, 1, 3, 0),
  Enc.of("VPINSRD", 34, 0, False{}, 1, 3, 0),
  Enc.of("VPINSRW", 196, 0, False{}, 1, 1, 0),
  Enc.of("VPSRLDQ", 115, 3, True{}, 1, 1, 0),
  Enc.of("VROUNDSD", 11, 0, False{}, 1, 3, 0),
  Enc.of("VROUNDSS", 10, 0, False{}, 1, 3, 0),
  Enc.of("VSQRTSD", 81, 0, False{}, 3, 1, 0),
  Enc.of("VSQRTSS", 81, 0, False{}, 2, 1, 0),
  Enc.of("VSUBSD", 92, 0, False{}, 3, 1, 0),
  Enc.of("VSUBSS", 92, 0, False{}, 2, 1, 0),
  Enc.of("XOR", 51, 0, False{}, 0, 0, 0),
  Enc.of("XORi", 129, 6, True{}, 0, 0, 0),
 ]

def enc_find.go(+es: List<&2, Enc>, +nm: String) -> Enc:
  match es:
    case Nil{}: Enc.none()
    case +h <> t: Bool.pick(Enc, String.eq(Enc.name(h), nm), h, enc_find.go(t, nm))


def enc_find(+nm: String) -> Enc: enc_find.go(enc_table(), nm)

def Enc.is_direct(+nm: String) -> Bool:
  Op.has(nm, ["MOVABS", "JMP", "RET", "JE", "JNE", "JL", "JB", "JGE"])

def Enc.disp_arm(+disp_sz: U32) -> U32: Bool.pick(U32, U32.is_eq(disp_sz, 1), 1, 0)

def Enc.disp_bytes.of(+disp_val: U32, +arm: U32) -> List<&2, U32>:
  match arm:
    case 1: [U32.and(disp_val, 255)]
    case _: [U32.and(disp_val, 255), U32.and(U32.shrn(disp_val, 8n), 255),
            U32.and(U32.shrn(disp_val, 16n), 255), U32.and(U32.shrn(disp_val, 24n), 255)]

def Enc.disp_bytes(+disp_val: U32, +disp_sz: U32) -> List<&2, U32>: Enc.disp_bytes.of(disp_val, Enc.disp_arm(disp_sz))

# THE BYTE EXTRACT, and `U32.shln`'s second argument is a `Nat` -- a `U32` there is a

def Enc.imm_byte(+imm: U32, +i: Nat) -> U32: U32.and(U32.shrn(imm, Nat.mul(8n, i)), 255)

# `n` little-endian bytes of `imm`. THE COUNTDOWN IS A `Nat` AND `k` IS THE FIRST

def Enc.imm_int(+k: Nat, +n: Nat, +imm: U32) -> List<&2, U32>:
  # LITTLE-ENDIAN: `struct.pack('<i', v)` puts byte 0 FIRST, so the byte for index
  match k:
    case 0n: Nil{}
    case 1n+p: List.append(&2, U32, [Enc.imm_byte(imm, Nat.sub(n, k))], Enc.imm_int(p, n, imm))

def Enc.or2(+a: U32, +b: U32) -> U32: U32.or(a, b)


def Enc.cat(+a: List<&2, U32>, +b: List<&2, U32>) -> List<&2, U32>:
  List.concat(&2, U32, [a, b])

def Enc.cat3(+a: List<&2, U32>, +b: List<&2, U32>, +c: List<&2, U32>) -> List<&2, U32>:
  List.concat(&2, U32, [a, b, c])


def Enc.or4(+a: U32, +b: U32, +c: U32, +d: U32) -> U32: U32.or(U32.or(a, b), U32.or(c, d))

def Enc.pick3(+bit: Bool, +w: U32) -> U32: Bool.pick(U32, bit, w, 0)


def Enc.shl(+v: U32, +n: Nat) -> U32: U32.shln(v, n)

def Enc.b1(+v: U32) -> U32: Bool.pick(U32, U32.is_lt(v, 1), 1, 0)

def Enc.b4(+v: U32) -> U32: U32.sub(15, v)

def Enc.vex_bytes(+small: Bool, +r: U32, +x: U32, +b: U32, +vvvv: U32, +we: U32, +sel: U32, +pp: U32) -> List<&2, U32>:
  match small:
    case True{}: [197, Enc.or4(Enc.shl(Enc.b1(r), 7n), Enc.shl(Enc.b4(vvvv), 3n), pp, 0)]
    case False{}: [196, Enc.or4(Enc.shl(Enc.b1(r), 7n), Enc.shl(Enc.b1(x), 6n),
                        Enc.shl(Enc.b1(b), 5n), sel),
                   Enc.or4(Enc.shl(we, 7n), Enc.shl(Enc.b4(vvvv), 3n), pp, 0)]


def Enc.arm16(+sz: U32) -> U32: Bool.pick(U32, U32.is_eq(sz, 2), 1, 0)

def Enc.prefix_byte.of(+sz: U32, +arm: U32) -> List<&2, U32>:
  match arm:
    case 1: [102]
    case _: Nil{}

# the arm-INDEX pattern, used by every threshold in this file. a `match` may only

def Enc.prefix_byte(+sz: U32) -> List<&2, U32>: Enc.prefix_byte.of(sz, Enc.arm16(sz))


def Enc.demote_of(+rm_sz: U32, +reg_sz: U32, +no_demote: Bool) -> Bool:
  Bool.and(Bool.or(U32.is_eq(rm_sz, 1), U32.is_eq(reg_sz, 1)), Bool.not(no_demote))

def Enc.ge4(+v: U32) -> Bool: U32.is_ge(v, 4)

def Enc.gt0(+v: U32) -> Bool: U32.is_gt(v, 0)

def Enc.rex_bit2(+sz: U32, +r: U32) -> Bool:
  U32.is_eq(sz, U32.and(U32.shrn(r, 2n), 1))

def Enc.needs_rex(+w: Bool, +r: U32, +x: U32, +b: U32, +reg_sz: U32, +reg: U32, +rm_sz: U32, +rm: U32, +demote: Bool, +has_disp: Bool) -> Bool:
  # `w | r | x | b | (reg_sz == 1 & reg >> 2) | (rm_sz == 1 & rm >> 2) | (demote and
  Bool.or(Bool.or(Bool.or(w, Enc.gt0(r)), Bool.or(Enc.gt0(x), Enc.gt0(b))),
    Bool.or(Bool.or(Enc.rex_bit2(reg_sz, reg), Enc.rex_bit2(rm_sz, rm)),
      Bool.and(Bool.and(demote, Bool.not(has_disp)), Enc.ge4(rm))))

def Enc.opc_arm(+opc: U32) -> U32: Bool.pick(U32, U32.is_gt(opc, 255), 1, 0)

def Enc.opcode_bytes.of(+opc: U32, +arm: U32) -> List<&2, U32>:
  match arm:
    case 1: [U32.shrn(opc, 8n), U32.and(opc, 255)]
    case _: [opc]

def Enc.opcode_bytes(+opc: U32) -> List<&2, U32>: Enc.opcode_bytes.of(opc, Enc.opc_arm(opc))

def Enc.modrm_of(+disp_val: U32, +disp_sz: U32, +has_disp: Bool, +rm: U32) -> U32:
  match has_disp:
    case True{}: Bool.pick(U32, Bool.or(U32.is_ne(disp_val, 0), U32.is_eq(rm, 5)),
      Bool.pick(U32, U32.is_eq(disp_sz, 1), 1, 2), 0)
    case False{}: 3

def Enc.no_index(+idx3: U32, +x: U32) -> Bool:
  Bool.and(U32.is_eq(idx3, 4), U32.is_zero(x))

def Enc.rm3.of(+rm3: U32, +noidx: Bool) -> U32:
  match noidx:
    case True{}: rm3
    case False{}: 4

def Enc.rm3(+idx3: U32, +x: U32, +rm3: U32) -> U32: Enc.rm3.of(rm3, Enc.no_index(idx3, x))

def Enc.modrm_byte(+mod: U32, +reg3: U32, +rm_field: U32) -> U32:
  Enc.or4(Enc.shl(mod, 6n), Enc.shl(reg3, 3n), rm_field, 0)


def Enc.log2b(+v: U32) -> U32:
  match v:
    case 1: 0
    case 2: 1
    case 4: 2
    case 8: 3
    case _: 0

def Enc.sib_scale.of(+rm_sz: U32, +has_index: Bool) -> U32:
  match has_index:
    case True{}: Enc.log2b(rm_sz)
    case False{}: 0

def Enc.sib_scale(+rm_sz: U32, +has_index: Bool) -> U32:
  Enc.sib_scale.of(rm_sz, has_index)

def Enc.sib_byte(+scale: U32, +idx3: U32, +rm3: U32) -> U32:
  Enc.or4(Enc.shl(scale, 6n), Enc.shl(idx3, 3n), rm3, 0)

def Enc.want_sib(+noidx: Bool, +mod: U32) -> Bool: Bool.and(Bool.not(noidx), Bool.not(U32.is_eq(mod, 3)))

def Enc.legacy_head.of(+pfx: List<&2, U32>, +need: Bool, +rex: U32) -> List<&2, U32>:
  # `inst += bytes([0x66])` then optionally the rex. this is everything before the
  match need:
    case True{}: Enc.cat(pfx, [rex])
    case False{}: pfx

def Enc.rex_byte(+w: Bool, +r: U32, +x: U32, +b: U32) -> U32:
  # `0b0100 << 4 | w << 3 | r << 2 | x << 1 | b`. The leading `64` is that shift.
  Enc.or4(64, Enc.pick3(w, 8), Enc.pick3(Enc.gt0(r), 4), Enc.or2(Enc.pick3(Enc.gt0(x), 2), b))


def Enc.legacy_head(+nm: String, +r: U32, +x: U32, +b: U32, +sz: U32, +rm: U32, +reg: U32, +rm_sz: U32, +reg_sz: U32, +has_disp: Bool, +no_demote: Bool) -> List<&2, U32>:
  Enc.legacy_head.of(Enc.prefix_byte(sz),
    Enc.needs_rex(U32.is_eq(sz, 8), r, x, b, reg_sz, reg, rm_sz, rm,
      Enc.demote_of(rm_sz, reg_sz, no_demote), has_disp),
    Enc.rex_byte(U32.is_eq(sz, 8), r, x, b))

def Enc.pp_of(+nm: String) -> U32: Enc.pp(enc_find(nm))

# the whole encoder, in the order x86.py emits it: vex or prefix+rex, the opcode,

def mod_of(+nm: String, +rm: U32, +has_disp: Bool, +disp_val: U32, +disp_sz: U32) -> U32:
  Enc.modrm_of(disp_val, disp_sz, has_disp, U32.and(rm, 7))


def Enc.emit.head.of(+sel: U32, +nm: String, +reg: U32, +rm: U32, +idx: U32, +rm_sz: U32, +reg_sz: U32, +vvvv: U32, +has_disp: Bool, +no_demote: Bool, +r: U32, +x: U32, +b: U32, +sz: U32, +we: U32) -> List<&2, U32>:
  # `r, _x, b = reg >> 3, idx >> 3, rm >> 3` and `sz = reg_sz or rm_sz` -- both are
  match sel:
    case 0: Enc.legacy_head(nm, r, x, b, sz, rm, reg, rm_sz, reg_sz, has_disp, no_demote)
    case _: Enc.vex_bytes(Bool.pick(Bool, Bool.and(U32.is_eq(sel, 1), Bool.and(U32.is_zero(x),
      Bool.and(U32.is_zero(b), U32.is_zero(we)))), True{}, False{}), r, x, b, vvvv, we, sel, Enc.pp_of(nm))

def Enc.demoted_opc.of(+opc: U32, +arm: U32) -> U32:
  match arm:
    case 1: U32.sub(opc, 1)
    case _: opc

# `if demote: opc -= 1` -- the ONLY arithmetic in the opcode byte.

def Enc.demoted_opc(+nm: String, +rm: U32, +rm_sz: U32, +reg_sz: U32, +has_disp: Bool, +no_demote: Bool) -> U32:
  Enc.demoted_opc.of(Enc.opc(enc_find(nm)),
    Bool.pick(U32, Enc.demote_of(rm_sz, reg_sz, no_demote), 1, 0))


def Enc.we_of.of(+selw: U32, +xsz: U32, +src1sz: U32) -> U32:
  match selw:
    case 1: 1
    case 2: Bool.pick(U32, U32.is_eq(src1sz, 8), 1, 0)
    case 3: Bool.pick(U32, U32.is_eq(xsz, 8), 1, 0)
    case _: 0

def Enc.we_of(+nm: String, +xsz: U32, +src1sz: U32) -> U32:
  Enc.we_of.of(Enc.we_sel(enc_find(nm)), xsz, src1sz)

def Enc.emit.head(+nm: String, +reg: U32, +rm: U32, +idx: U32, +rm_sz: U32, +reg_sz: U32, +vvvv: U32, +has_disp: Bool, +no_demote: Bool, +we: U32) -> List<&2, U32>:
  Enc.emit.head.of(Enc.sel(enc_find(nm)), nm, reg, rm, idx, rm_sz, reg_sz, vvvv, has_disp,
    no_demote, U32.shrn(reg, 3n), U32.shrn(idx, 3n), U32.shrn(rm, 3n),
    Bool.pick(U32, U32.is_zero(reg_sz), rm_sz, reg_sz), we)

def Enc.sib_field.of(+noidx: Bool, +idx3: U32, +rm3: U32, +rm_sz: U32, +want: Bool) -> List<&2, U32>:
  match want:
    case True{}: [Enc.sib_byte(Enc.sib_scale(rm_sz, Bool.not(noidx)), idx3, rm3)]
    case _: Nil{}

def Enc.sib_field(+has_disp: Bool, +mod: U32, +noidx: Bool, +idx3: U32, +rm3: U32, +rm_sz: U32) -> List<&2, U32>:
  Enc.sib_field.of(noidx, idx3, rm3, rm_sz, Enc.want_sib(noidx, mod))

def Enc.imm_bytes(+kind: U32, +n: Nat, +imm: U32) -> List<&2, U32>:
  # kind 0: no immediate. kind 1: `imm_uop.op is Ops.CAST`, packed per its dtype's
  match kind:
    case 1: Enc.imm_int(n, n, imm)
    case 2: [Enc.shl(U32.and(imm, 15), 4n)]
    case _: Nil{}


def Enc.tail_bytes.of(+want: Bool, +dsp: List<&2, U32>) -> List<&2, U32>:
  match want:
    case True{}: dsp
    case False{}: Nil{}

def Enc.tail_bytes(+mod: U32, +has_disp: Bool, +disp_val: U32, +disp_sz: U32) -> List<&2, U32>:
  Enc.tail_bytes.of(U32.is_lt(mod, 3), Enc.disp_bytes(disp_val, disp_sz))

#     JE: bytes([0x0F, 0x84]) + int(0).to_bytes(4)      JMP: bytes([0xE9]) + ...

def Enc.emit.tail.of(+head: List<&2, U32>, +opcs: List<&2, U32>, +reg: U32, +rm: U32, +idx: U32,
    +rm_sz: U32, +has_disp: Bool, +disp_val: U32, +disp_sz: U32, +imm_kind: U32, +imm_n: Nat,
    +imm: U32, +mod: U32) -> List<&2, U32>:
  Enc.cat3(Enc.cat(head, opcs),
    [Enc.modrm_byte(mod, U32.and(reg, 7), Enc.rm3(U32.and(idx, 7), U32.shrn(idx, 3n), U32.and(rm, 7)))],
    Enc.cat(Enc.sib_field(has_disp, mod, Enc.no_index(U32.and(idx, 7), U32.shrn(idx, 3n)),
      U32.and(idx, 7), U32.and(rm, 7), rm_sz),
      Enc.cat(Enc.tail_bytes(mod, has_disp, disp_val, disp_sz), Enc.imm_bytes(imm_kind, imm_n, imm))))

def Enc.emit.tail(+nm: String, +head: List<&2, U32>, +opcs: List<&2, U32>, +reg: U32, +rm: U32, +idx: U32,
    +rm_sz: U32, +has_disp: Bool, +disp_val: U32, +disp_sz: U32, +imm_kind: U32, +imm_n: Nat,
    +imm: U32) -> List<&2, U32>:
  Enc.emit.tail.of(head, opcs, reg, rm, idx, rm_sz, has_disp, disp_val, disp_sz, imm_kind, imm_n,
    imm, mod_of(nm, rm, has_disp, disp_val, disp_sz))

def Enc.emit(+nm: String, +reg: U32, +rm: U32, +idx: U32, +rm_sz: U32, +reg_sz: U32,
    +vvvv: U32, +has_disp: Bool, +disp_val: U32, +disp_sz: U32, +imm_kind: U32,
    +imm_n: Nat, +imm: U32, +no_demote: Bool, +xsz: U32, +src1sz: U32) -> List<&2, U32>:
  Enc.emit.tail(nm, Enc.emit.head(nm, reg, rm, idx, rm_sz, reg_sz, vvvv, has_disp, no_demote,
      Enc.we_of(nm, xsz, src1sz)),
    Enc.opcode_bytes(Enc.demoted_opc(nm, rm, rm_sz, reg_sz, has_disp, no_demote)),
    reg, rm, idx, rm_sz, has_disp, disp_val, disp_sz, imm_kind, imm_n, imm)

# `MOVABS` (x86.py:627) --

# STAGE 7 -- `asm_str`. x86.py:737-758. THE ASSEMBLY TEXT.

type AsmArg is Data: AsmArg{nm: String, sz: U32, val: U32, imm: Bool}
type AsmMem is Data: AsmMem{base: String, idx: String, scale: U32, disp: U32}
type AsmOp is Data: AsmOp{kind: U32, mn: String, tag: String, dsts: List<&2, AsmArg>, has_mem: Bool, mem: AsmMem, srcs: List<&2, AsmArg>}

def AsmOp.kind(o: AsmOp) -> U32:
  match o:
    case AsmOp{kind, mn, tag, dsts, has_mem, mem, srcs}: kind


def AsmOp.tag(o: AsmOp) -> String:
  match o:
    case AsmOp{kind, mn, tag, dsts, has_mem, mem, srcs}: tag













def AsmArg.text(+a: AsmArg) -> String:
  AsmArg{nm, sz, val, imm} = a
  Bool.pick(String, imm, U32.show(val), Reg.strs_lookup(nm, sz))

def AsmArgs_text(+as: List<&2, AsmArg>) -> List<&2, String>:
  match as:
    case Nil{}: Nil{}
    case h <> t: List.append(&2, String, [AsmArg.text(h)], AsmArgs_text(t))

def AsmMem.idx_part(+m: AsmMem) -> String:
  AsmMem{_, idx, scale, _} = m
  Bool.pick(String, String.is_empty(idx), "",
    String.concat([" + ", idx, "*", U32.show(scale)]))

def AsmMem.disp_part(+m: AsmMem) -> String:
  AsmMem{_, _, _, disp} = m
  Bool.pick(String, U32.is_zero(disp), "", String.concat([" + ", U32.show(disp)]))

def AsmMem.text(+m: AsmMem) -> String:
  AsmMem{base, _, _, _} = m
  String.concat(["[", base, AsmMem.idx_part(m), AsmMem.disp_part(m), "]"])

def AsmOp.mid(+o: AsmOp) -> List<&2, String>:
  AsmOp{_, _, _, dsts, has_mem, mem, srcs} = o
  # THE FOUR ARMS OF `_format_operands`, all of which end in `+ _format(x.src[n:])`:
  List.concat(&2, String, Bool.pick(List<&2, List<&2, String>>, has_mem,
    [List.append(&2, String, AsmArgs_text(dsts), [AsmMem.text(mem)]),
      AsmArgs_text(srcs)],
    [List.concat(&2, String, [AsmArgs_text(dsts), AsmArgs_text(srcs)])]))

def Asm.droplast(+s: String) -> String:
  # `s[:-1]`. REVERSE, DROP THE HEAD, REVERSE BACK: `String.drop` drops from the front and
  String.reverse(String.drop(String.reverse(s), 1n))

def Asm.mnem.of(+trim: Bool, +n: String) -> String:
  String.to_lower(Bool.pick(String, trim, Asm.droplast(String.drop(n, 7n)), String.drop(n, 7n)))

def Asm.mnem(+n: String) -> String:
  Asm.mnem.of(Bool.or(String.ends_with(n, "i"), String.ends_with(n, "m")), n)

def Asm.pad.of(+w: U32, +s: String) -> String:
  # `f"{mnem:7s}"` pads on the RIGHT with `7 - len` spaces, and a mnemonic of seven or
  String.concat([s, String.repeat(" ", U32.to_nat(Bool.pick(U32, U32.is_ge(w, 7), 0, U32.sub(7, w))))])

def Asm.pad(+s: String) -> String: Asm.pad.of(U32.from_nat(String.length(s)), s)

def AsmOp.head(+o: AsmOp) -> String:
  AsmOp{_, mn, _, _, _, _, _} = o
  String.concat(["    ", Asm.pad(Asm.mnem(mn))])

def AsmOp.line.of(+k: U32, +o: AsmOp) -> String:
  match k:
    case 0: String.concat([AsmOp.head(o), " ", String.join(AsmOp.mid(o), ", ")])
    case 1: AsmOp.head(o)
    case 2: String.concat([AsmOp.tag(o), ":"])
    case _: ""

def AsmOp.line(+o: AsmOp) -> String: AsmOp.line.of(AsmOp.kind(o), o)

def Asm.go(+os: List<&2, AsmOp>, +acc: List<&2, String>) -> List<&2, String>:
  match os:
    case Nil{}: acc
    case h <> t:
      Asm.go(t, Bool.pick(List<&2, String>, U32.is_eq(AsmOp.kind(h), 3), acc,
        List.append(&2, String, acc, [AsmOp.line(h)])))

# STAGE 8 -- `render`'s JUMP PATCH. x86.py:775-776.

def RegNames.go(rs: List<&2, Reg>, +acc: List<&2, String>) -> List<&2, String>:
  match rs:
    case Nil{}: acc
    case h <> t: RegNames.go(t, List.append(&2, String, acc, [Reg.name(h)]))

# `len(encodings)` and `len(PARAMS)`: EIGHTY-FIVE entries of which SEVENTY-SEVEN call

def enc_count_walk.go(es: List<&2, Enc>, +i: U32) -> U32:
  match es:
    case Nil{}: i
    case h <> t: enc_count_walk.go(t, U32.inc(i))

def EncCount.encode_calls.go(es: List<&2, Enc>, +i: U32) -> U32:
  match es:
    case Nil{}: i
    case h <> t: EncCount.encode_calls.go(t, Bool.pick(U32, U32.is_zero(Enc.opc(h)), i, U32.inc(i)))


# the three that miss, and not the twelve that look like it. An op has no `encode`

def Enc.is_miss(+nm: String) -> U32:
  Bool.pick(U32, Bool.and(String.eq(Enc.name(enc_find(nm)), "-"), Bool.not(Enc.is_direct(nm))), 1, 0)

def Enc.missing.of(+nm: String, +acc: List<&2, String>, arm: U32) -> List<&2, String>:
  match arm:
    case 1: List.append(&2, String, acc, [nm])
    case _: acc

def Enc.missing.go(ns: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match ns:
    case Nil{}: acc
    case +h <> t: Enc.missing.go(t, Enc.missing.of(h, acc, Enc.is_miss(h)))

def Cls.drop_dtypes_list() -> List<&2, String>:
  ["bf16", "fp8e4m3", "fp8e4m3fnuz", "fp8e5m2", "fp8e5m2fnuz"]

def Cls.dropped.go(+ds: List<&2, String>, +nm: String) -> Bool:
  match ds:
    case Nil{}: False{}
    case h <> t: Bool.or(String.eq(nm, h), Cls.dropped.go(t, nm))

def Cls.dropped(+nm: String) -> Bool:
  Cls.dropped.go(Cls.drop_dtypes_list(), nm)

def Cls.keep.go(+ns: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match ns:
    case Nil{}: acc
    case h <> t:
      Cls.keep.go(t, Bool.pick(List<&2, String>, Cls.dropped(h), acc, List.append(&2, String, acc, [h])))

def r(+nm: String, +got: String, +want: String) -> String:
  String.concat([nm, " = [", got, "]   py=[", want, "]\n"])

def rd(+nm: String, +got: String) -> String: r(nm, got, got)
