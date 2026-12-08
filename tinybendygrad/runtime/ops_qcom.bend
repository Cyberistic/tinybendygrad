
#

#   2. `flag` (tinygrad/runtime/ops_qcom.py:296 symbol=flag) over the four kgsl `_SHIFT`/`_MASK` pairs.


#   tinygrad/runtime/ops_qcom.py:40  ctz               PORTED  `ctz` (see THE Ctz PRECONDITION) symbol=ctz

import Base
import ../helpers.bend as H

# --- the CP_* opcodes ops_qcom.py passes to `self.cmd` --------------------
def CP_WAIT_FOR_IDLE() -> U32: 38
def CP_EVENT_WRITE() -> U32: 70
def CP_LOAD_STATE6_FRAG() -> U32: 52
def CP_SET_MARKER() -> U32: 101
def CP_EXEC_CS() -> U32: 51
def CP_RUN_OPENCL() -> U32: 49
def REG_A6XX_SP_UPDATE_CNTL() -> U32: 47880
def REG_A6XX_SP_CS_TSIZE() -> U32: 43450
def REG_A6XX_SP_CS_USIZE() -> U32: 43520
def REG_A6XX_SP_MODE_CNTL() -> U32: 43776
def REG_A6XX_SP_PERFCTR_SHADER_MASK() -> U32: 44559
def REG_A6XX_TPL1_MODE_CNTL() -> U32: 45833
def REG_A6XX_SP_CS_NDRANGE_0() -> U32: 47504
def REG_A6XX_SP_CS_CNTL_0() -> U32: 43440
def REG_A6XX_SP_CS_PVT_MEM_STACK_OFFSET() -> U32: 43453
def REG_A6XX_SP_CS_INSTR_SIZE() -> U32: 43452
def REG_A6XX_SP_CS_SAMPLER_BASE() -> U32: 43490
def REG_A6XX_TPL1_CS_BORDER_COLOR_BASE() -> U32: 45440
def REG_A6XX_SP_CS_TEXMEMOBJ_BASE() -> U32: 43494
def REG_A6XX_SP_CS_UAV_BASE() -> U32: 43506
def REG_A6XX_SP_CS_CONFIG() -> U32: 43451
def REG_A6XX_SP_CS_CONST_CONFIG_0() -> U32: 47511
def BUFTYPE_BUF() -> U32: 0
def BUFTYPE_TEX() -> U32: 1
def BUFTYPE_IBO() -> U32: 2

def buftype_names() -> List<&2, String>: ["BUFTYPE_BUF", "BUFTYPE_TEX", "BUFTYPE_IBO"]

def buftype_ix.put(hit: Bool, at: U32, got: U32) -> U32:
  Bool.pick(U32, hit, at, got)

def buftype_ix.go(n: Nat, +s: String, ns: List<&2, String>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match ns:
        case Nil{}: got
        case h <> t: buftype_ix.go(m, s, t, U32.add(at, 1), buftype_ix.put(String.eq(h, s), at, got))

def buftype_name.at(v: Nat) -> String:
  match v:
    case 0n: "BUFTYPE_BUF"
    case 1n: "BUFTYPE_TEX"
    case _: "BUFTYPE_IBO"

def qregs() -> List<&2, String>:
  ["a6xx_cp_set_marker_0", "a6xx_sp_cs_cntl_0", "a6xx_sp_cs_cntl_1", "a6xx_sp_cs_config",
   "a6xx_sp_cs_const_config", "a6xx_sp_cs_const_config_0", "a6xx_sp_cs_instr_size",
   "a6xx_sp_cs_ndrange_0", "a6xx_sp_cs_pvt_mem_param", "a6xx_sp_cs_pvt_mem_size",
   "a6xx_sp_cs_pvt_mem_stack_offset", "a6xx_sp_cs_tsize", "a6xx_sp_cs_usize",
   "a6xx_sp_cs_wge_cntl", "a6xx_sp_mode_cntl", "a6xx_sp_perfctr_shader_mask",
   "a6xx_sp_update_cntl", "a6xx_tex_const_0", "a6xx_tex_const_1", "a6xx_tex_const_2",
   "a6xx_tex_const_6", "a6xx_tex_const_7", "a6xx_tex_samp_0", "a6xx_tex_samp_1",
   "a6xx_tpl1_mode_cntl", "cp_event_write_0", "cp_exec_cs_1", "cp_exec_cs_2",
   "cp_exec_cs_3", "cp_load_state6_0", "cp_reg_to_mem_0", "cp_wait_reg_mem_0",
   "cp_wait_reg_mem_4", "cp_wait_reg_mem_5"]

# FORWARD. `qreg.a6xx_tex_const_0` -> `REG_A6XX_TEX_CONST_0`.
def mesa_of(+nm: String) -> String: String.concat(["REG_", String.to_upper(nm)])

def qreg_of(+nm: String) -> String: String.to_lower(String.drop(nm, 4n))

# is this mesa name one the :41 comprehension kept? `name[:4] == 'REG_'`.
def is_reg_name(+nm: String) -> Bool: String.eq(String.take(nm, 4n), "REG_")

def NO_SUCH_REG() -> U32: 4294967295
def qreg_ix.put(hit: Bool, at: U32, got: U32) -> U32:
  Bool.pick(U32, hit, at, got)

def qreg_ix.go(n: Nat, +nm: String, vs: List<&2, String>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match vs:
        case Nil{}: got
        case h <> t: qreg_ix.go(m, nm, t, U32.add(at, 1), qreg_ix.put(String.eq(h, nm), at, got))

def qreg_ix(+nm: String) -> U32: qreg_ix.go(List.length(&2, String, qregs()), nm, qregs(), 0, NO_SUCH_REG())

# the REVERSE lookup, by index: which `qreg` attribute is mesa name `nm`?
def qreg_ix_of_mesa(+nm: String) -> U32:
  Bool.pick(U32, is_reg_name(nm), qreg_ix(qreg_of(nm)), NO_SUCH_REG())

def qreg_name_of(m: Maybe<&2, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "?"

def qreg_name_at(ix: U32) -> String: qreg_name_of(List.get(&2, String, qregs(), U32.to_nat(ix)))

def qreg_mesa_at(ix: U32) -> String: mesa_of(qreg_name_at(ix))


type Qf is Data:
  Qf{r: String, f: String, nm: String, v: U32, isb: Bool}

def qfields() -> List<&2, Qf>:
  [Qf{"a6xx_cp_set_marker_0", "MODE", "A6XX_CP_SET_MARKER_0_MODE__SHIFT", 0, False{}},
   Qf{"a6xx_sp_cs_cntl_0", "THREADSIZE", "A6XX_SP_CS_CNTL_0_THREADSIZE__SHIFT", 20, False{}},
   Qf{"a6xx_sp_cs_cntl_0", "HALFREGFOOTPRINT", "A6XX_SP_CS_CNTL_0_HALFREGFOOTPRINT__SHIFT", 1, False{}},
   Qf{"a6xx_sp_cs_cntl_0", "FULLREGFOOTPRINT", "A6XX_SP_CS_CNTL_0_FULLREGFOOTPRINT__SHIFT", 7, False{}},
   Qf{"a6xx_sp_cs_cntl_0", "BRANCHSTACK", "A6XX_SP_CS_CNTL_0_BRANCHSTACK__SHIFT", 14, False{}},
   Qf{"a6xx_sp_cs_cntl_1", "CONSTANTRAMMODE", "A6XX_SP_CS_CNTL_1_CONSTANTRAMMODE__SHIFT", 5, False{}},
   Qf{"a6xx_sp_cs_cntl_1", "SHARED_SIZE", "A6XX_SP_CS_CNTL_1_SHARED_SIZE__SHIFT", 0, False{}},
   Qf{"a6xx_sp_cs_config", "ENABLED", "A6XX_SP_CS_CONFIG_ENABLED", 256, True{}},
   Qf{"a6xx_sp_cs_config", "NSAMP", "A6XX_SP_CS_CONFIG_NSAMP__SHIFT", 17, False{}},
   Qf{"a6xx_sp_cs_config", "NTEX", "A6XX_SP_CS_CONFIG_NTEX__SHIFT", 9, False{}},
   Qf{"a6xx_sp_cs_config", "NUAV", "A6XX_SP_CS_CONFIG_NUAV__SHIFT", 22, False{}},
   Qf{"a6xx_sp_cs_const_config", "CONSTLEN", "A6XX_SP_CS_CONST_CONFIG_CONSTLEN__SHIFT", 0, False{}},
   Qf{"a6xx_sp_cs_const_config", "ENABLED", "A6XX_SP_CS_CONST_CONFIG_ENABLED", 256, True{}},
   Qf{"a6xx_sp_cs_const_config_0", "WGIDCONSTID", "A6XX_SP_CS_CONST_CONFIG_0_WGIDCONSTID__SHIFT", 0, False{}},
   Qf{"a6xx_sp_cs_const_config_0", "WGSIZECONSTID", "A6XX_SP_CS_CONST_CONFIG_0_WGSIZECONSTID__SHIFT", 8, False{}},
   Qf{"a6xx_sp_cs_const_config_0", "WGOFFSETCONSTID", "A6XX_SP_CS_CONST_CONFIG_0_WGOFFSETCONSTID__SHIFT", 16, False{}},
   Qf{"a6xx_sp_cs_const_config_0", "LOCALIDREGID", "A6XX_SP_CS_CONST_CONFIG_0_LOCALIDREGID__SHIFT", 24, False{}},
   Qf{"a6xx_sp_cs_ndrange_0", "KERNELDIM", "A6XX_SP_CS_NDRANGE_0_KERNELDIM__SHIFT", 0, False{}},
   Qf{"a6xx_sp_cs_ndrange_0", "LOCALSIZEX", "A6XX_SP_CS_NDRANGE_0_LOCALSIZEX__SHIFT", 2, False{}},
   Qf{"a6xx_sp_cs_ndrange_0", "LOCALSIZEY", "A6XX_SP_CS_NDRANGE_0_LOCALSIZEY__SHIFT", 12, False{}},
   Qf{"a6xx_sp_cs_ndrange_0", "LOCALSIZEZ", "A6XX_SP_CS_NDRANGE_0_LOCALSIZEZ__SHIFT", 22, False{}},
   Qf{"a6xx_sp_cs_pvt_mem_param", "MEMSIZEPERITEM", "A6XX_SP_CS_PVT_MEM_PARAM_MEMSIZEPERITEM__SHIFT", 0, False{}},
   Qf{"a6xx_sp_cs_pvt_mem_size", "TOTALPVTMEMSIZE", "A6XX_SP_CS_PVT_MEM_SIZE_TOTALPVTMEMSIZE__SHIFT", 0, False{}},
   Qf{"a6xx_sp_cs_wge_cntl", "THREADSIZE", "A6XX_SP_CS_WGE_CNTL_THREADSIZE__SHIFT", 9, False{}},
   Qf{"a6xx_sp_cs_wge_cntl", "LINEARLOCALIDREGID", "A6XX_SP_CS_WGE_CNTL_LINEARLOCALIDREGID__SHIFT", 0, False{}},
   Qf{"a6xx_sp_mode_cntl", "ISAMMODE", "A6XX_SP_MODE_CNTL_ISAMMODE__SHIFT", 1, False{}},
   Qf{"a6xx_sp_mode_cntl", "CONSTANT_DEMOTION_ENABLE", "A6XX_SP_MODE_CNTL_CONSTANT_DEMOTION_ENABLE", 1, True{}},
   Qf{"a6xx_sp_perfctr_shader_mask", "CS", "A6XX_SP_PERFCTR_SHADER_MASK_CS", 32, True{}},
   Qf{"a6xx_sp_update_cntl", "CS_STATE", "A6XX_SP_UPDATE_CNTL_CS_STATE", 32, True{}},
   Qf{"a6xx_sp_update_cntl", "CS_UAV", "A6XX_SP_UPDATE_CNTL_CS_UAV", 64, True{}},
   Qf{"a6xx_tex_const_0", "FMT", "A6XX_TEX_CONST_0_FMT__SHIFT", 22, False{}},
   Qf{"a6xx_tex_const_0", "SWIZ_X", "A6XX_TEX_CONST_0_SWIZ_X__SHIFT", 4, False{}},
   Qf{"a6xx_tex_const_0", "SWIZ_Y", "A6XX_TEX_CONST_0_SWIZ_Y__SHIFT", 7, False{}},
   Qf{"a6xx_tex_const_0", "SWIZ_Z", "A6XX_TEX_CONST_0_SWIZ_Z__SHIFT", 10, False{}},
   Qf{"a6xx_tex_const_0", "SWIZ_W", "A6XX_TEX_CONST_0_SWIZ_W__SHIFT", 13, False{}},
   Qf{"a6xx_tex_const_1", "WIDTH", "A6XX_TEX_CONST_1_WIDTH__SHIFT", 0, False{}},
   Qf{"a6xx_tex_const_1", "HEIGHT", "A6XX_TEX_CONST_1_HEIGHT__SHIFT", 15, False{}},
   Qf{"a6xx_tex_const_2", "TYPE", "A6XX_TEX_CONST_2_TYPE__SHIFT", 29, False{}},
   Qf{"a6xx_tex_const_2", "PITCH", "A6XX_TEX_CONST_2_PITCH__SHIFT", 7, False{}},
   Qf{"a6xx_tex_const_2", "PITCHALIGN", "A6XX_TEX_CONST_2_PITCHALIGN__SHIFT", 0, False{}},
   Qf{"a6xx_tex_const_6", "PLANE_PITCH", "A6XX_TEX_CONST_6_PLANE_PITCH__SHIFT", 8, False{}},
   Qf{"a6xx_tex_samp_0", "WRAP_S", "A6XX_TEX_SAMP_0_WRAP_S__SHIFT", 5, False{}},
   Qf{"a6xx_tex_samp_0", "WRAP_T", "A6XX_TEX_SAMP_0_WRAP_T__SHIFT", 8, False{}},
   Qf{"a6xx_tex_samp_0", "WRAP_R", "A6XX_TEX_SAMP_0_WRAP_R__SHIFT", 11, False{}},
   Qf{"a6xx_tex_samp_1", "UNNORM_COORDS", "A6XX_TEX_SAMP_1_UNNORM_COORDS", 32, True{}},
   Qf{"a6xx_tex_samp_1", "CUBEMAPSEAMLESSFILTOFF", "A6XX_TEX_SAMP_1_CUBEMAPSEAMLESSFILTOFF", 16, True{}},
   Qf{"a6xx_tpl1_mode_cntl", "ISAMMODE", "A6XX_TPL1_MODE_CNTL_ISAMMODE__SHIFT", 0, False{}},
   Qf{"cp_event_write_0", "EVENT", "CP_EVENT_WRITE_0_EVENT__SHIFT", 0, False{}},
   Qf{"cp_exec_cs_1", "NGROUPS_X", "CP_EXEC_CS_1_NGROUPS_X__SHIFT", 0, False{}},
   Qf{"cp_exec_cs_2", "NGROUPS_Y", "CP_EXEC_CS_2_NGROUPS_Y__SHIFT", 0, False{}},
   Qf{"cp_exec_cs_3", "NGROUPS_Z", "CP_EXEC_CS_3_NGROUPS_Z__SHIFT", 0, False{}},
   Qf{"cp_load_state6_0", "STATE_TYPE", "CP_LOAD_STATE6_0_STATE_TYPE__SHIFT", 14, False{}},
   Qf{"cp_load_state6_0", "STATE_SRC", "CP_LOAD_STATE6_0_STATE_SRC__SHIFT", 16, False{}},
   Qf{"cp_load_state6_0", "STATE_BLOCK", "CP_LOAD_STATE6_0_STATE_BLOCK__SHIFT", 18, False{}},
   Qf{"cp_load_state6_0", "NUM_UNIT", "CP_LOAD_STATE6_0_NUM_UNIT__SHIFT", 22, False{}},
   Qf{"cp_reg_to_mem_0", "REG", "CP_REG_TO_MEM_0_REG__SHIFT", 0, False{}},
   Qf{"cp_reg_to_mem_0", "CNT", "CP_REG_TO_MEM_0_CNT__SHIFT", 18, False{}},
   Qf{"cp_reg_to_mem_0", "64B", "CP_REG_TO_MEM_0_64B", 1073741824, True{}},
   Qf{"cp_wait_reg_mem_0", "FUNCTION", "CP_WAIT_REG_MEM_0_FUNCTION__SHIFT", 0, False{}},
   Qf{"cp_wait_reg_mem_0", "POLL", "CP_WAIT_REG_MEM_0_POLL__SHIFT", 4, False{}},
   Qf{"cp_wait_reg_mem_4", "MASK", "CP_WAIT_REG_MEM_4_MASK__SHIFT", 0, False{}},
   Qf{"cp_wait_reg_mem_5", "DELAY_LOOP_CYCLES", "CP_WAIT_REG_MEM_5_DELAY_LOOP_CYCLES__SHIFT", 0, False{}}]

def Qf.nm(x: Qf) -> String:
  match x:
    case Qf{r, f, nm, v, isb}: nm

def Qf.v(x: Qf) -> U32:
  match x:
    case Qf{r, f, nm, v, isb}: v

def Qf.isb(x: Qf) -> Bool:
  match x:
    case Qf{r, f, nm, v, isb}: isb

def qfield_ix.put(hit: Bool, at: U32, got: U32) -> U32:
  Bool.pick(U32, hit, at, got)

def qfield_ix.go(n: Nat, +r: String, +f: String, vs: List<&2, Qf>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match vs:
        case Nil{}: got
        case Qf{rr, ff, nm, v, isb} <> t:
          qfield_ix.go(m, r, f, t, U32.add(at, 1),
            qfield_ix.put(Bool.and(String.eq(rr, r), String.eq(ff, f)), at, got))

def qfield_ix(+r: String, +f: String) -> U32:
  qfield_ix.go(List.length(&2, Qf, qfields()), r, f, qfields(), 0, 4294967295)

def qfield_of(m: Maybe<&2, Qf>) -> Qf:
  match m:
    case Some{s}: s
    case None{}: Qf{"", "", "", 0, False{}}

def qfield_at(r: String, f: String) -> Qf:
  qfield_of(List.get(&2, Qf, qfields(), U32.to_nat(qfield_ix(r, f))))

def qreg.bit_of(+on: U32, +row: Qf) -> U32:
  Bool.pick(U32, U32.is_eq(on, 0), 0, Qf.v(row))

def qreg.one(+row: Qf, +v: U32) -> U32:
  Bool.pick(U32, Qf.isb(row), qreg.bit_of(v, row), U32.shln(v, U32.to_nat(Qf.v(row))))

# the ordered keyword list. A Python `kwargs` is a DICT and its iteration
type Fv is Data:
  Fv{f: String, v: U32}

def qreg.of.go2(n: Nat, +val: U32, +r: String, vs: List<&2, Fv>) -> U32:
  match n:
    case 0n: val
    case 1n+m:
      match vs:
        case Nil{}: val
        case Fv{f, v} <> t: qreg.of.go2(m, U32.or(val, qreg.one(qfield_at(r, f), v)), r, t)

def CTZ_BITS() -> Nat: 32n

type Cz is Data:
  Cz{got: U32, done: Bool}

def ctz.step.at(bit: Bool, +got: U32, done: Bool) -> Cz:
  Bool.pick(Cz, done, Cz{got, True{}},
    Bool.pick(Cz, bit, Cz{got, True{}}, Cz{U32.add(got, 1), False{}}))

def ctz.step(v: U32, +st: Cz) -> Cz:
  match st:
    case Cz{+got, done}: ctz.step.at(U32.is_eq(U32.and(v, 1), 1), got, done)

def ctz.go(n: Nat, +v: U32, +st: Cz) -> Cz:
  match n:
    case 0n: st
    case 1n+m: ctz.go(m, U32.shrn(v, 1n), ctz.step(v, st))

def ctz.of(st: Cz) -> U32:
  match st:
    case Cz{got, done}: got

def parity.round16(+v: U32) -> U32: U32.xor(v, U32.shrn(v, 16n))
def parity.round8(+v: U32) -> U32: U32.xor(v, U32.shrn(v, 8n))
def parity.round4(+v: U32) -> U32: U32.xor(v, U32.shrn(v, 4n))
def parity.folded(+v: U32) -> U32: parity.round4(parity.round8(parity.round16(v)))

def parity.bit(+v: U32) -> U32: U32.and(U32.shrn(38505, U32.to_nat(U32.and(v, 15))), 1)

def parity(+v: U32) -> U32: parity.bit(parity.folded(v))

# ops_qcom.py:49 and :51 -- THE PACKET HEADERS.

def pkt7_hdr(+opcode: U32, +cnt: U32) -> U32:
  U32.or(U32.or(U32.or(U32.or(1879048192, U32.and(cnt, 16383)),
                   U32.shln(parity(cnt), 15n)),
         U32.shln(U32.and(opcode, 127), 16n)),
         U32.shln(parity(opcode), 23n))

def pkt4_hdr(+reg: U32, +cnt: U32) -> U32:
  U32.or(U32.or(U32.or(U32.or(1073741824, U32.and(cnt, 127)),
                   U32.shln(parity(cnt), 7n)),
         U32.shln(U32.and(reg, 262143), 8n)),
         U32.shln(parity(reg), 27n))

# ops_qcom.py:57 and :59 -- THE COUNT OF A `cmd`/`reg`.

type Qw is Data:
  Qw{u: Bool, sz: U32}

def qwords.is(uop: Bool, itemsize: U32) -> U32:
  Bool.pick(U32, uop, U32.div(itemsize, 4), 1)

def qwords.go(n: Nat, +acc: U32, us: List<&2, Qw>) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match us:
        case Nil{}: acc
        case Qw{u, sz} <> t: qwords.go(m, U32.add(acc, qwords.is(u, sz)), t)

def byte_of(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{b}: b
    case None{}: 0

def read_byte(bs: List<&2, U32>, off: U32) -> U32:
  byte_of(List.get(&2, U32, bs, U32.to_nat(off)))

def read_lib(+bs: List<&2, U32>, +off: U32) -> U32:
  U32.or(U32.or(read_byte(bs, off),
                U32.shln(read_byte(bs, U32.add(off, 1)), 8n)),
         U32.or(U32.shln(read_byte(bs, U32.add(off, 2)), 16n),
                U32.shln(read_byte(bs, U32.add(off, 3)), 24n)))

def read_words.go(n: Nat, +bs: List<&2, U32>, +off: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: read_words.go(m, bs, U32.add(off, 4),
      List.append(&2, U32, acc, [read_lib(bs, off)]))

type Kf is Data:
  Kf{nm: String, sh: U32, mk: U32}

def kgsl_flags() -> List<&2, Kf>:
  [Kf{"KGSL_CONTEXT_PRIORITY", 12, 61440},
   Kf{"KGSL_CONTEXT_PREEMPT_STYLE", 25, 234881024},
   Kf{"KGSL_MEMALIGN", 16, 16711680},
   Kf{"KGSL_CACHEMODE", 26, 201326592}]

def Kf.nm(x: Kf) -> String:
  match x:
    case Kf{nm, sh, mk}: nm

def Kf.sh(x: Kf) -> U32:
  match x:
    case Kf{nm, sh, mk}: sh

def Kf.mk(x: Kf) -> U32:
  match x:
    case Kf{nm, sh, mk}: mk

def kgsl_ix.put(hit: Bool, at: U32, got: U32) -> U32:
  Bool.pick(U32, hit, at, got)

def kgsl_ix.go(n: Nat, +nm: String, vs: List<&2, Kf>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match vs:
        case Nil{}: got
        case Kf{nn, sh, mk} <> t: kgsl_ix.go(m, nm, t, U32.add(at, 1),
          kgsl_ix.put(String.eq(nn, nm), at, got))

def kgsl_ix(+nm: String) -> U32: kgsl_ix.go(List.length(&2, Kf, kgsl_flags()), nm, kgsl_flags(), 0, 4294967295)

def kgsl_of(m: Maybe<&2, Kf>) -> Kf:
  match m:
    case Some{s}: s
    case None{}: Kf{"", 0, 0}

def kgsl_at(nm: String) -> Kf: kgsl_of(List.get(&2, Kf, kgsl_flags(), U32.to_nat(kgsl_ix(nm))))

def kgsl_shift(+nm: String) -> U32: Kf.sh(kgsl_at(nm))
def kgsl_mask(+nm: String) -> U32: Kf.mk(kgsl_at(nm))

def kgsl_name_of(m: Maybe<&2, Kf>) -> String:
  match m:
    case Some{s}: Kf.nm(s)
    case None{}: "?"

def OFF_IMAGE_DESC() -> U32: 272    # 0x110, :245
def DESC_OFF_SAMPCNT() -> U32: 220  # image_desc_off + 0xdc, :253
def DESC_BYTES() -> U32: 32         # struct.unpack("8I"), :264
def ALIGN_ZERO() -> U32: 2048       # the shared `2048` in both offset rules
def TEX_BLOCK() -> U32: 64          # `0x40`, :228 and :272

def pd.shared_unit(+shmem: U32) -> U32:
  Bool.pick(U32, U32.is_eq(shmem, 0), 1, H.floordiv_u32(U32.sub(shmem, 1), 1024))

def pd.regs_terms(+fregs: U32, +hregs: U32) -> U32:
  Bool.pick(U32, U32.is_eq(U32.add(fregs, H.floordiv_u32(H.round_up_u32(hregs, 2), 2)), 0), 1,
    U32.add(fregs, H.floordiv_u32(H.round_up_u32(hregs, 2), 2)))

def pd.thread_cap(+fregs: U32, +hregs: U32) -> U32:
  U32.mul(H.floordiv_u32(12288, U32.mul(pd.regs_terms(fregs, hregs), 128)), 128)

type Bi is Data:
  Bi{off: U32, typ: U32}

type Ci is Data:
  Ci{val: U32, off: U32, sz: U32}

type Pd is Data:
  Pd{image_size: U32, image_offset: U32, image_desc_off: U32, prg_offset: U32,
     brnchstck: U32, pvtmem: U32, shmem: U32, samp_cnt: U32, samp_in_file: U32,
     tex_cnt: U32, ibo_cnt: U32, fregs: U32, hregs: U32, bdoff: U32,
     bins: List<&2, Bi>, consts: List<&2, Ci>}

def Pd.image_size(p: Pd) -> U32:
  match p:
    case Pd{image_size, image_offset, image_desc_off, prg_offset, brnchstck, pvtmem, shmem, samp_cnt,
            samp_in_file, tex_cnt, ibo_cnt, fregs, hregs, bdoff, bins, consts}: image_size

def Pd.image_offset(p: Pd) -> U32:
  match p:
    case Pd{image_size, image_offset, image_desc_off, prg_offset, brnchstck, pvtmem, shmem, samp_cnt,
            samp_in_file, tex_cnt, ibo_cnt, fregs, hregs, bdoff, bins, consts}: image_offset

def Pd.of() -> Pd:
  Pd{0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, Nil{}, Nil{}}

type Wb is Data:
  Wb{off: U32, seen: U32, alive: Bool, bins: List<&2, Bi>}

def Wb.off(w: Wb) -> U32:
  match w:
    case Wb{off, seen, alive, bins}: off

def Wb.seen(w: Wb) -> U32:
  match w:
    case Wb{off, seen, alive, bins}: seen

def Wb.bins(w: Wb) -> List<&2, Bi>:
  match w:
    case Wb{off, seen, alive, bins}: bins

def desc.alive(+off: U32, +bs: List<&2, U32>, +st: Wb) -> Bool:
  Bool.and(U32.is_le(U32.add(off, DESC_BYTES()), U32.from_nat(List.length(&2, U32, bs))),
           Bool.not(U32.is_eq(read_lib(bs, off), 0)))

def desc.next.at(alive: Bool, +st: Wb, +bs: List<&2, U32>) -> Wb:
  Bool.pick(Wb, alive,
    Wb{U32.add(Wb.off(st), read_lib(bs, Wb.off(st))), U32.add(Wb.seen(st), 1), True{},
       List.append(&2, Bi, Wb.bins(st),
                   [Bi{U32.mul(read_lib(bs, U32.add(Wb.off(st), 12)), 4),
                       read_lib(bs, U32.add(Wb.off(st), 28))}])},
    Wb{Wb.off(st), Wb.seen(st), False{}, Wb.bins(st)})

def desc.walk(n: Nat, +bs: List<&2, U32>, +st: Wb) -> Wb:
  match n:
    case 0n: st
    case 1n+m: desc.walk(m, bs, desc.next.at(desc.alive(Wb.off(st), bs, st), st, bs))

def desc.bdoff(+image_desc_off: U32, +name_len: U32, +samp_in_file: U32) -> U32:
  U32.add(H.round_up_u32(U32.add(U32.add(image_desc_off, 344), name_len), 4),
          U32.mul(samp_in_file, 8))

def Bi.off(b: Bi) -> U32:
  match b:
    case Bi{off, typ}: off

def Bi.typ(b: Bi) -> U32:
  match b:
    case Bi{off, typ}: typ

def desc.is_keep(+typ: U32) -> Bool:
  Bool.not(Bool.or(U32.is_eq(typ, BUFTYPE_TEX()), U32.is_eq(typ, BUFTYPE_IBO())))

def desc.keep.put(+b: Bi, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, desc.is_keep(Bi.typ(b)), List.append(&2, U32, acc, [Bi.off(b)]), acc)

def desc.buf_offs.go(n: Nat, bs: List<&2, Bi>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match bs:
        case Nil{}: acc
        case b <> t: desc.buf_offs.go(m, t, desc.keep.put(b, acc))

def desc.count.put(+want: U32, +b: Bi, +n: U32) -> U32:
  Bool.pick(U32, U32.is_eq(Bi.typ(b), want), U32.add(n, 1), n)

def desc.count(n: Nat, +want: U32, bs: List<&2, Bi>, +acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match bs:
        case Nil{}: acc
        case b <> t: desc.count(m, want, t, desc.count.put(want, b, acc))

def desc.count.of(want: U32, +bs: List<&2, Bi>) -> U32:
  desc.count(List.length(&2, Bi, bs), want, bs, 0)

type Cw is Data:
  Cw{off: U32, seen: U32, on: Bool, bound: U32, cs: List<&2, Ci>}

def Cw.off(w: Cw) -> U32:
  match w:
    case Cw{off, seen, on, bound, cs}: off

def Cw.seen(w: Cw) -> U32:
  match w:
    case Cw{off, seen, on, bound, cs}: seen

def Cw.bound(w: Cw) -> U32:
  match w:
    case Cw{off, seen, on, bound, cs}: bound

def Cw.cs(w: Cw) -> List<&2, Ci>:
  match w:
    case Cw{off, seen, on, bound, cs}: cs

def const.is32(+bs: List<&2, U32>, +off: U32) -> U32: read_lib(bs, U32.add(off, 24))

def const.size(+bs: List<&2, U32>, +off: U32) -> U32: U32.shln(2, U32.to_nat(const.is32(bs, off)))

def const.alive(+off: U32, +bound: U32) -> Bool: U32.is_le(U32.add(off, 40), bound)

def const.next.at(on: Bool, +st: Cw, +bs: List<&2, U32>) -> Cw:
  Bool.pick(Cw, on,
    Cw{U32.add(Cw.off(st), 40), U32.add(Cw.seen(st), 1), True{}, Cw.bound(st),
       List.append(&2, Ci, Cw.cs(st),
                   [Ci{read_lib(bs, Cw.off(st)),
                       U32.mul(read_lib(bs, U32.add(Cw.off(st), 16)), const.size(bs, Cw.off(st))),
                       const.size(bs, Cw.off(st))}])},
    Cw{Cw.off(st), Cw.seen(st), False{}, Cw.bound(st), Cw.cs(st)})

def const.walk(n: Nat, +bs: List<&2, U32>, +st: Cw) -> Cw:
  match n:
    case 0n: st
    case 1n+m: const.walk(m, bs, const.next.at(const.alive(Cw.off(st), Cw.bound(st)), st, bs))

def Ci.val(c: Ci) -> U32:
  match c:
    case Ci{val, off, sz}: val

def Ci.off(c: Ci) -> U32:
  match c:
    case Ci{val, off, sz}: off

def Ci.sz(c: Ci) -> U32:
  match c:
    case Ci{val, off, sz}: sz

def const.flat.at(+c: Ci, +acc: List<&2, String>) -> List<&2, String>:
  String.concat([U32.show(Ci.val(c)), "@", U32.show(Ci.off(c)), ":", U32.show(Ci.sz(c))]) <> acc

def const.flat.done(+acc: List<&2, String>) -> String:
  String.join(List.reverse(&2, String, acc), ";")

def const.flat.go(n: Nat, cs: List<&2, Ci>, +acc: List<&2, String>) -> String:
  match n:
    case 0n: const.flat.done(acc)
    case 1n+m:
      match cs:
        case Nil{}: const.flat.done(acc)
        case c <> t: const.flat.go(m, t, const.flat.at(c, acc))

def pd.parse.at(+bs: List<&2, U32>, +name_len: U32, image_offset: U32, image_size: U32,
                +ido: U32) -> Pd:
  Pd{image_size, image_offset, ido,
     read_lib(bs, U32.add(ido, 196)),
     H.floordiv_u32(read_lib(bs, U32.add(ido, 264)), 2),
     read_lib(bs, U32.add(ido, 200)),
     read_lib(bs, U32.add(ido, 216)),
     Bool.pick(U32, U32.is_eq(read_lib(bs, U32.add(ido, DESC_OFF_SAMPCNT())), 0), 0,
               U32.add(read_lib(bs, U32.add(ido, DESC_OFF_SAMPCNT())), 1)),
     read_lib(bs, U32.add(ido, DESC_OFF_SAMPCNT())),
     0, 0,
     read_lib(bs, U32.add(read_lib(bs, 52), 20)),
     read_lib(bs, U32.add(read_lib(bs, 52), 24)),
     desc.bdoff(ido, name_len, read_lib(bs, U32.add(ido, DESC_OFF_SAMPCNT()))),
     Nil{}, Nil{}}

def pd.parse(+bs: List<&2, U32>, +name_len: U32) -> Pd:
  pd.parse.at(bs, name_len, read_lib(bs, 192), read_lib(bs, 256),
              read_lib(bs, OFF_IMAGE_DESC()))

def pd.with_bins(p: Pd, +w: Wb) -> Pd:
  match p:
    case Pd{image_size, image_offset, image_desc_off, prg_offset, brnchstck, pvtmem, shmem, samp_cnt,
            samp_in_file, tex_cnt, ibo_cnt, fregs, hregs, bdoff, bins, consts}:
      Pd{image_size, image_offset, image_desc_off, prg_offset, brnchstck, pvtmem, shmem, samp_cnt,
         samp_in_file, desc.count.of(BUFTYPE_TEX(), Wb.bins(w)), desc.count.of(BUFTYPE_IBO(), Wb.bins(w)),
         fregs, hregs, bdoff, Wb.bins(w), consts}

def pd.with_consts(p: Pd, +w: Cw) -> Pd:
  match p:
    case Pd{image_size, image_offset, image_desc_off, prg_offset, brnchstck, pvtmem, shmem, samp_cnt,
            samp_in_file, tex_cnt, ibo_cnt, fregs, hregs, bdoff, bins, consts}:
      Pd{image_size, image_offset, image_desc_off, prg_offset, brnchstck, pvtmem, shmem, samp_cnt,
         samp_in_file, tex_cnt, ibo_cnt, fregs, hregs, bdoff, bins, Cw.cs(w)}

def pd.has_consts(+bs: List<&2, U32>) -> Bool: Bool.not(U32.is_eq(read_lib(bs, 176), 0))

def fuel.of(+len: U32) -> Nat: U32.to_nat(U32.add(H.ceildiv_u32(len, DESC_BYTES()), 1))

def pd.const_walk(+bs: List<&2, U32>, +p: Pd) -> Cw:
  Bool.pick(Cw, pd.has_consts(bs),
    const.walk(fuel.of(Pd.image_offset(p)), bs,
      Cw{read_lib(bs, 172), 0, True{}, Pd.image_offset(p), Nil{}}),
    Cw{0, 0, False{}, Pd.image_offset(p), Nil{}})

def pd.parse_full(+bs: List<&2, U32>, +name_len: U32) -> Pd:
  pd.with_consts(pd.with_bins(pd.parse(bs, name_len),
    desc.walk(fuel.of(U32.from_nat(List.length(&2, U32, bs))), bs,
              Wb{desc.bdoff(read_lib(bs, OFF_IMAGE_DESC()), name_len,
                            read_lib(bs, U32.add(read_lib(bs, OFF_IMAGE_DESC()), DESC_OFF_SAMPCNT()))),
                 0, True{}, Nil{}})), pd.const_walk(bs, pd.parse(bs, name_len)))


def CALL_PARSE() -> U32: 0     # QCOMProgramData(dev, prg.to_elf())   :288
def CALL_HIT() -> U32: 2        # the walrus found the key              :287
type Call is Data:
  Call{k: U32, arg: U32}

def Call.k(c: Call) -> U32:
  match c:
    case Call{k, arg}: k

def Call.arg(c: Call) -> U32:
  match c:
    case Call{k, arg}: arg

type Tr is Data:
  Tr{calls: List<&2, Call>, refused: Bool}

def Tr.of() -> Tr: Tr{Nil{}, False{}}

def Tr.calls(t: Tr) -> List<&2, Call>:
  match t:
    case Tr{calls, refused}: calls

def Tr.emit(+k: U32, +arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{+calls, +refused}: Tr{List.append(&2, Call, calls, [Call{k, arg}]), refused}

def Tr.count.go(n: Nat, +k: U32, cs: List<&2, Call>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match cs:
        case Nil{}: got
        case Call{kk, aa} <> t: Tr.count.go(m, k, t,
          U32.add(got, Bool.to_u32(U32.is_eq(kk, k))))

def Tr.args.put(+c: Call, +k: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, U32.is_eq(Call.k(c), k),
    List.append(&2, U32, acc, [Call.arg(c)]), acc)

def Tr.args.go(n: Nat, +k: U32, cs: List<&2, Call>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{kk, aa} <> t: Tr.args.go(m, k, t, Tr.args.put(Call{kk, aa}, k, acc))


type Ck is Data:
  Ck{hash: U32, ndevs: U32, devs: List<&2, U32>}

def Ck.hash(c: Ck) -> U32:
  match c:
    case Ck{hash, ndevs, devs}: hash

def Ck.devs(c: Ck) -> List<&2, U32>:
  match c:
    case Ck{hash, ndevs, devs}: devs

def Ck.of(hash: U32, +devs: List<&2, U32>) -> Ck:
  Ck{hash, U32.from_nat(List.length(&2, U32, devs)), devs}

def u32_list_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, a)),
                     U32.from_nat(List.length(&2, U32, b))), H.u32_list_eq(a, b))

def Ck.same_devs(+a: Ck, +b: Ck) -> Bool: u32_list_eq(Ck.devs(a), Ck.devs(b))

def Ck.eq(+a: Ck, +b: Ck) -> Bool:
  Bool.and(U32.is_eq(Ck.hash(a), Ck.hash(b)), Ck.same_devs(a, b))

type Ce is Data:
  Ce{key: Ck, pd: Pd, buf: U32, t: Tr}

def Ce.key(c: Ce) -> Ck:
  match c:
    case Ce{key, pd, buf, t}: key

def Ce.pd(c: Ce) -> Pd:
  match c:
    case Ce{key, pd, buf, t}: pd

def Ce.buf(c: Ce) -> U32:
  match c:
    case Ce{key, pd, buf, t}: buf

def NO_ENTRY() -> U32: 4294967295

def ce.find.put(at: Nat, +want: Ck, e: Ce, +acc: U32) -> U32:
  Bool.pick(U32, Ck.eq(Ce.key(e), want), U32.from_nat(at), acc)

def ce.find.go(n: Nat, +at: Nat, +want: Ck, es: List<&2, Ce>, +acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match es:
        case Nil{}: acc
        case e <> t: ce.find.go(m, 1n+at, want, t,
          ce.find.put(at, want, e, acc))

def ce.find(want: Ck, +es: List<&2, Ce>) -> U32:
  ce.find.go(List.length(&2, Ce, es), 0n, want, es, NO_ENTRY())

def qcom.pad_len(+nbytes: U32) -> U32: H.round_up_u32(nbytes, 4)

def qcom.build.go(+hash: U32, +devs: List<&2, U32>, +name_len: U32, +bs: List<&2, U32>,
                  +next_num: U32, +es: List<&2, Ce>, +p: Pd) -> Ce:
  Ce{Ck.of(hash, devs), p, next_num,
     Tr.emit(1, qcom.pad_len(Pd.image_size(p)),
       Tr.emit(3, next_num,
         Tr.emit(CALL_PARSE(), Pd.image_size(p), Tr.of())))}

def ce.get(m: Maybe<&2, Ce>) -> Ce:
  match m:
    case Some{+s}: Ce{Ce.key(s), Ce.pd(s), Ce.buf(s), Tr.emit(CALL_HIT(), Ce.buf(s), Tr.of())}
    case None{}: Ce{Ck{0, 0, Nil{}}, Pd.of(), 0, Tr.of()}

def qcom.hit.at(ix: Nat, +es: List<&2, Ce>) -> Ce: ce.get(List.get(&2, Ce, es, ix))

def qcom.build(+hash: U32, +devs: List<&2, U32>, +name_len: U32, +bs: List<&2, U32>,
               +next_num: U32, +es: List<&2, Ce>) -> Ce:
  qcom.build.go(hash, devs, name_len, bs, next_num, es, pd.parse_full(bs, name_len))

def ce.find.nat(want: Ck, +es: List<&2, Ce>) -> Nat: U32.to_nat(ce.find(want, es))

def qcom.hit(want: Ck, +es: List<&2, Ce>) -> Ce:
  qcom.hit.at(ce.find.nat(want, es), es)

def ce.push(+e: Ce, +es: List<&2, Ce>) -> List<&2, Ce>:
  List.append(&2, Ce, es, [e])

def ce.put.at(fresh: Bool, e: Ce, +es: List<&2, Ce>) -> List<&2, Ce>:
  Bool.pick(List<&2, Ce>, fresh, ce.push(e, es), es)

def Tr.kinds.go(n: Nat, cs: List<&2, Call>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{kk, aa} <> t: Tr.kinds.go(m, t, List.append(&2, U32, acc, [kk]))

def tr.cat(+a: List<&2, Call>, b: List<&2, Call>) -> List<&2, Call>:
  List.append(&2, Call, a, b)

def tr.seq.go(n: Nat, steps: List<&2, Tr>, +acc: List<&2, Call>) -> List<&2, Call>:
  match n:
    case 0n: acc
    case 1n+m:
      match steps:
        case Nil{}: acc
        case s <> t: tr.seq.go(m, t, tr.cat(acc, Tr.calls(s)))

def CALL_CMD7() -> U32: 4        # self.cmd(opcode, *vals)          :57
def CALL_CMD4() -> U32: 5        # self.reg(reg, *vals)             :59
def CALL_IOCTL() -> U32: 6       # an IOCTL_KGSL_* or an mmap        :319-368
def CALL_OPEN() -> U32: 0        # FileIOInterface('/dev/kgsl-3d0')  :315
def CALL_MMAP() -> U32: 5        # self.fd.mmap(...)                 :359
def CALL_MUNMAP() -> U32: 10     # FileIOInterface.munmap            :379
def flush.op.at(which: Nat) -> U32:
  match which:
    case 0n: CP_EVENT_WRITE()
    case 1n: CP_EVENT_WRITE()
    case 2n: 18
    case _: CP_WAIT_FOR_IDLE()

def flush.op(+which: U32) -> U32: flush.op.at(U32.to_nat(which))

def flush.cnt.at(which: Nat) -> U32:
  match which:
    case 0n: 4
    case _: 1

def at_of.at(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{s}: s
    case None{}: 0

def at_of(at: List<&2, U32>, n: Nat) -> U32: at_of.at(List.get(&2, U32, at, n))

def flush.step(which: U32, on: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, on, Tr.emit(CALL_CMD7(), flush.op(which), t), t)

# THE INDEX LIST IS WALKED IN PARALLEL with the flag list, and that is the only
def flush.go(n: Nat, flags: List<&2, Bool>, +at: List<&2, U32>, +t: Tr) -> Tr:
  match n:
    case 0n: t
    case 1n+m:
      match flags:
        case Nil{}: t
        case f <> r:
          match at:
            case Nil{}: t
            case a <> rest: flush.go(m, r, rest, flush.step(a, f, t))

def ISSUE_AT() -> List<&2, U32>: [0, 1, 2, 3]

def flush.of(+flags: List<&2, Bool>, +t: Tr) -> Tr:
  flush.go(List.length(&2, Bool, flags), flags, ISSUE_AT(), t)

def q.cmd(opcode: U32, t: Tr) -> Tr: Tr.emit(CALL_CMD7(), opcode, t)
def q.reg(regno: U32, t: Tr) -> Tr: Tr.emit(CALL_CMD4(), regno, t)

def rf.resources(+max_threads: U32, +lx: U32, +ly: U32, +lz: U32) -> Bool:
  U32.is_lt(max_threads, U32.mul(U32.mul(lx, ly), lz))

def rf.any_over.go(n: Nat, +gs: List<&2, U32>, +ls: List<&2, U32>, +mx: U32, +hit: Bool) -> Bool:
  match n:
    case 0n: hit
    case 1n+m:
      match gs:
        case Nil{}: hit
        case g <> tg:
          match ls:
            case Nil{}: hit
            case l <> tl: rf.any_over.go(m, tg, tl, mx,
              Bool.or(hit, Bool.not(U32.is_le(U32.mul(g, l), mx))))

def rf.any_over(+gs: List<&2, U32>, +ls: List<&2, U32>, +mx: U32) -> Bool:
  rf.any_over.go(List.length(&2, U32, gs), gs, ls, mx, False{})

def rf.dims(+gs: List<&2, U32>, +ls: List<&2, U32>) -> Bool:
  Bool.and(rf.any_over(gs, ls, 65536), rf.any_over(ls, ls, 1024))

def rf.gpu_ge73(+g0: U32, +g1: U32) -> Bool:
  Bool.or(U32.is_gt(g0, 7), Bool.and(U32.is_eq(g0, 7), U32.is_ge(g1, 3)))

def Tr.refuse(kind: U32, t: Tr) -> Tr:
  match t:
    case Tr{+calls, +refused}: Tr{calls, Bool.or(refused, True{})}


def exec.pre1.at(which: Nat, t: Tr) -> Tr:
  match which:
    case 0n: q.cmd(CP_SET_MARKER(), t)
    case 1n: q.reg(REG_A6XX_SP_UPDATE_CNTL(), t)
    case 2n: q.reg(REG_A6XX_SP_UPDATE_CNTL(), t)
    case 3n: q.reg(REG_A6XX_SP_CS_TSIZE(), t)
    case 4n: q.reg(REG_A6XX_SP_CS_USIZE(), t)
    case 5n: q.reg(REG_A6XX_SP_MODE_CNTL(), t)
    case 6n: q.reg(REG_A6XX_SP_PERFCTR_SHADER_MASK(), t)
    case 7n: q.reg(REG_A6XX_TPL1_MODE_CNTL(), t)
    case _: q.reg(46592, t)

def exec.pre1(which: U32, t: Tr) -> Tr: exec.pre1.at(U32.to_nat(which), t)

def exec.pre2(n: Nat, +at: List<&2, U32>, +t: Tr) -> Tr:
  match n:
    case 0n: t
    case 1n+m:
      match at:
        case Nil{}: t
        case a <> rest: exec.pre2(m, rest, exec.pre1(a, t))

def exec.pre() -> Tr:
  Tr.emit(CALL_CMD7(), CP_WAIT_FOR_IDLE(), exec.pre2(9n, [0, 1, 2, 3, 4, 5, 6, 7, 8], Tr.of()))

def exec.mid1.at(which: Nat, +t: Tr) -> Tr:
  match which:
    case 0n: q.reg(REG_A6XX_SP_CS_NDRANGE_0(), t)
    case 1n: q.reg(REG_A6XX_SP_CS_CNTL_0(), t)
    case 2n: q.cmd(CP_LOAD_STATE6_FRAG(), t)
    case 3n: q.cmd(CP_LOAD_STATE6_FRAG(), t)
    case 4n: q.reg(47491, t)
    case 5n: q.reg(REG_A6XX_SP_CS_PVT_MEM_STACK_OFFSET(), t)
    case _: q.reg(REG_A6XX_SP_CS_INSTR_SIZE(), t)

def exec.mid1(which: U32, +t: Tr) -> Tr: exec.mid1.at(U32.to_nat(which), t)

def exec.mid.go(n: Nat, +at: List<&2, U32>, +t: Tr) -> Tr:
  match n:
    case 0n: t
    case 1n+m:
      match at:
        case Nil{}: t
        case a <> rest: exec.mid.go(m, rest, exec.mid1(a, t))
def exec.mid() -> Tr: exec.mid.go(7n, [0, 1, 2, 3, 4, 5, 6], exec.pre())

# THE THREE CONDITIONAL BLOCKS. Each is a LOAD_STATE6_FRAG followed by a BASE
def exec.base.at(which: Nat) -> U32:
  match which:
    case 0n: REG_A6XX_SP_CS_SAMPLER_BASE()
    case 1n: REG_A6XX_SP_CS_TEXMEMOBJ_BASE()
    case _: REG_A6XX_SP_CS_UAV_BASE()

def exec.base(+which: U32) -> U32: exec.base.at(U32.to_nat(which))

def exec.block(which: U32, +t: Tr) -> Tr:
  q.reg(exec.base(which), q.cmd(CP_LOAD_STATE6_FRAG(), t))
def exec.samp(+samp_cnt: U32, +t: Tr) -> Tr:
  Bool.pick(Tr, U32.is_gt(samp_cnt, 0),
    q.reg(REG_A6XX_TPL1_CS_BORDER_COLOR_BASE(),
      exec.block(0, t)), t)
def exec.tex(+tex_cnt: U32, +t: Tr) -> Tr:
  Bool.pick(Tr, U32.is_gt(tex_cnt, 0), exec.block(1, t), t)
def exec.ibo(+ibo_cnt: U32, +t: Tr) -> Tr:
  Bool.pick(Tr, U32.is_gt(ibo_cnt, 0), exec.block(2, t), t)

def exec.nir_tail(+t: Tr) -> Tr:
  q.cmd(CP_EXEC_CS(), q.reg(REG_A6XX_SP_CS_CONST_CONFIG_0(), t))

def exec.tail(nir: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, nir, exec.nir_tail(t), q.cmd(CP_RUN_OPENCL(), t))

def FLUSH_EXEC() -> List<&2, Bool>: [True{}, False{}, False{}, False{}]

def exec.config(t: Tr) -> Tr: q.reg(REG_A6XX_SP_CS_CONFIG(), t)

def exec.of3(+samp_cnt: U32, +tex_cnt: U32, +ibo_cnt: U32, nir: Bool, t: Tr) -> Tr:
  flush.of(FLUSH_EXEC(), exec.tail(nir, exec.config(exec.ibo(ibo_cnt,
    exec.tex(tex_cnt, exec.samp(samp_cnt, exec.mid()))))))

def exec.of2(dim: Bool, refused: Bool, samp_cnt: U32, tex_cnt: U32, ibo_cnt: U32,
             nir: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, dim, Tr.refuse(1, t), exec.of3(samp_cnt, tex_cnt, ibo_cnt, nir, t))

def exec.of.at(res: Bool, dim: Bool, refused: Bool, samp_cnt: U32, tex_cnt: U32,
               ibo_cnt: U32, nir: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, res, Tr.refuse(0, t),
    exec.of2(dim, refused, samp_cnt, tex_cnt, ibo_cnt, nir, t))
def at3.at(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{s}: s
    case None{}: 1

def at3(+xs: List<&2, U32>, n: Nat) -> U32: at3.at(List.get(&2, U32, xs, n))

def ls0(+xs: List<&2, U32>) -> U32: at3(xs, 0n)
def ls1(+xs: List<&2, U32>) -> U32: at3(xs, 1n)
def ls2(+xs: List<&2, U32>) -> U32: at3(xs, 2n)

# READING AN EXEC TRACE. `seen` is the LENGTH -- a count row, because a gate

def seq.has.put(+c: Call, +want: Call, +at: Nat) -> Nat:
  Bool.pick(Nat, Bool.and(U32.is_eq(Call.k(c), Call.k(want)),
                          U32.is_eq(Call.arg(c), Call.arg(want))), 1n+at, at)
def seq.step(m: Maybe<&2, Call>, +c: Call, at: Nat) -> Nat:
  match m:
    case None{}: at
    case Some{+w}: seq.has.put(c, w, at)

def seq.has(n: Nat, cs: List<&2, Call>, +pat: List<&2, Call>, +at: Nat) -> Bool:
  match n:
    case 0n: Nat.is_eq(at, List.length(&2, Call, pat))
    case 1n+m:
      match cs:
        case Nil{}: Nat.is_eq(at, List.length(&2, Call, pat))
        case Call{kk, aa} <> t:
          seq.has(m, t, pat, seq.step(List.get(&2, Call, pat, at), Call{kk, aa}, at))

def exec.last_cmd.go(n: Nat, +cs: List<&2, Call>, +acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{kk, aa} <> t: exec.last_cmd.go(m, t,
          Bool.pick(U32, U32.is_eq(kk, CALL_CMD7()), aa, acc))

type Two is Data:
  Two{a: U32, b: U32}

def Two.a(t: Two) -> U32:
  match t:
    case Two{a, b}: a

def Two.b(t: Two) -> U32:
  match t:
    case Two{a, b}: b

def exec.dispatch.go(n: Nat, +cs: List<&2, Call>, +st: Two) -> Two:
  match n:
    case 0n: st
    case 1n+m:
      match cs:
        case Nil{}: st
        case Call{kk, aa} <> t: exec.dispatch.go(m, t,
          Bool.pick(Two, U32.is_eq(kk, CALL_CMD7()), Two{aa, Two.a(st)}, st))

def round4(+n: U32) -> U32: H.round_up_u32(n, 4)

def layout_args.at(n: Nat, +sizes: List<&2, U32>, +at: U32, +base: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match sizes:
        case Nil{}: acc
        case s <> t: layout_args.at(m, t, U32.add(at, round4(s)), base,
          List.append(&2, U32, acc, [U32.add(base, at)]))

def pack_end(+o: U32, +end: U32) -> U32: Bool.pick(U32, U32.is_lt(end, o), o, end)
def pack_pad(+o: U32, +end: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, U32.is_eq(o, end), acc, List.append(&2, U32, acc, [U32.sub(o, end)]))

def pack_args.at(n: Nat, +offs: List<&2, U32>, +size: U32, +end: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: List.append(&2, U32, acc, [U32.sub(size, end)])
    case 1n+m:
      match offs:
        case Nil{}: List.append(&2, U32, acc, [U32.sub(size, end)])
        case o <> t: pack_args.at(m, t, size, pack_end(U32.add(o, 4), end),
          pack_pad(o, end, acc))
def pack_args.ins(n: Nat, +o: U32, +acc: List<&2, U32>, +carried: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: List.append(&2, U32, carried, [o])
    case 1n+m:
      match acc:
        case Nil{}: List.append(&2, U32, carried, [o])
        case h <> t: Bool.pick(List<&2, U32>, U32.is_le(o, h),
          List.append(&2, U32, carried, [o]),
          pack_args.ins(m, o, t, List.append(&2, U32, carried, [h])))


def pack_args.sort.put(+o: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  pack_args.ins(List.length(&2, U32, acc), o, acc, Nil{})

def pack_args.sort(n: Nat, +offs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match offs:
        case Nil{}: acc
        case o <> t: pack_args.sort(m, t, pack_args.sort.put(o, acc))
def pack_args.sorted.at(+sorted: List<&2, U32>, size: U32) -> List<&2, U32>:
  pack_args.at(List.length(&2, U32, sorted), sorted, size, 0, Nil{})

def pack_args.sorted(+offs: List<&2, U32>, size: U32) -> List<&2, U32>:
  pack_args.sorted.at(pack_args.sort(List.length(&2, U32, offs), offs, Nil{}), size)

def ush(xs: List<&2, U32>, +sep: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ush(t, sep, U32.show(x) <> acc)

def fld_line.at(+row: Qf) -> String:
  match row:
    case Qf{r, f, nm, v, isb}:
      String.concat([f, "@", nm, "=", U32.show(v), "/", U32.show(Bool.to_u32(isb)),
                     "<-", U32.show(qfield_ix(r, f))])

def fld_at(+ix: U32) -> Qf: qfield_of(List.get(&2, Qf, qfields(), U32.to_nat(ix)))
