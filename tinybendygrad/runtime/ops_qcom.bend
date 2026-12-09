
#

#   2. `flag` (tinygrad/runtime/ops_qcom.py:296 symbol=flag) over the four kgsl `_SHIFT`/`_MASK` pairs.

#   tinygrad/runtime/ops_qcom.py:40  ctz               PORTED  `ctz` (see THE Ctz PRECONDITION) symbol=ctz

import Base
import ../helpers.bend as H
import ./support/trace.bend as T

# --- the CP_* opcodes ops_qcom.py passes to `self.cmd` --------------------


def buftype_name.at(v: Nat) -> String:
  match v:
    case 0n: "BUFTYPE_BUF"
    case 1n: "BUFTYPE_TEX"
    case _: "BUFTYPE_IBO"


# FORWARD. `qreg.a6xx_tex_const_0` -> `REG_A6XX_TEX_CONST_0`.

# is this mesa name one the :41 comprehension kept? `name[:4] == 'REG_'`.



# the REVERSE lookup, by index: which `qreg` attribute is mesa name `nm`?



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



def qfield_ix.go(n: Nat, +r: String, +f: String, vs: List<&2, Qf>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match vs:
        case Nil{}: got
        case Qf{rr, ff, nm, v, isb} <> t:
          qfield_ix.go(m, r, f, t, U32.add(at, 1),
            Bool.pick(U32, Bool.and(String.eq(rr, r), String.eq(ff, f)), at, got))

def qfield_ix(+r: String, +f: String) -> U32:
  qfield_ix.go(List.length(&2, Qf, qfields()), r, f, qfields(), 0, 4294967295)




# the ordered keyword list. A Python `kwargs` is a DICT and its iteration
type Fv is Data:
  Fv{f: String, v: U32}



type Cz is Data:
  Cz{got: U32, done: Bool}



def ctz.of(st: Cz) -> U32:
  match st:
    case Cz{got, done}: got



# ops_qcom.py:49 and :51 -- THE PACKET HEADERS.



# ops_qcom.py:57 and :59 -- THE COUNT OF A `cmd`/`reg`.

type Qw is Data:
  Qw{u: Bool, sz: U32}






type Kf is Data:
  Kf{nm: String, sh: U32, mk: U32}










def pd.shared_unit(+shmem: U32) -> U32:
  Bool.pick(U32, U32.is_eq(shmem, 0), 1, H.floordiv_u32(U32.sub(shmem, 1), 1024))

def pd.thread_cap(+fregs: U32, +hregs: U32) -> U32:
  U32.mul(H.floordiv_u32(12288, U32.mul(Bool.pick(U32, U32.is_eq(U32.add(fregs, H.floordiv_u32(H.round_up_u32(hregs, 2), 2)), 0), 1, U32.add(fregs, H.floordiv_u32(H.round_up_u32(hregs, 2), 2))), 128)), 128)

type Bi is Data:
  Bi{off: U32, typ: U32}

type Ci is Data:
  Ci{val: U32, off: U32, sz: U32}

type Pd is Data:
  Pd{image_size: U32, image_offset: U32, image_desc_off: U32, prg_offset: U32,
     brnchstck: U32, pvtmem: U32, shmem: U32, samp_cnt: U32, samp_in_file: U32,
     tex_cnt: U32, ibo_cnt: U32, fregs: U32, hregs: U32, bdoff: U32,
     bins: List<&2, Bi>, consts: List<&2, Ci>}



type Wb is Data:
  Wb{off: U32, seen: U32, alive: Bool, bins: List<&2, Bi>}











type Cw is Data:
  Cw{off: U32, seen: U32, on: Bool, bound: U32, cs: List<&2, Ci>}



















def Tr.of() -> T.Tr: T.Tr{Nil{}, 0, False{}, 0, 0}

def Tr.emit(+k: U32, +arg: U32, t: T.Tr) -> T.Tr:
  match t:
    case T.Tr{+calls, next, +refused, nth, at}:
      T.Tr{List.append(&2, T.Call, calls, [T.Call{k, arg}]), next, refused, nth, at}

type Ck is Data:
  Ck{hash: U32, ndevs: U32, devs: List<&2, U32>}

def Ck.hash(c: Ck) -> U32:
  match c:
    case Ck{hash, ndevs, devs}: hash

def Ck.devs(c: Ck) -> List<&2, U32>:
  match c:
    case Ck{hash, ndevs, devs}: devs


def u32_list_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, a)),
                     U32.from_nat(List.length(&2, U32, b))), H.u32_list_eq(a, b))

def Ck.eq(+a: Ck, +b: Ck) -> Bool:
  Bool.and(U32.is_eq(Ck.hash(a), Ck.hash(b)), u32_list_eq(Ck.devs((a)), Ck.devs((b))))

type Ce is Data:
  Ce{key: Ck, pd: Pd, buf: U32, t: T.Tr}

def Ce.key(c: Ce) -> Ck:
  match c:
    case Ce{key, pd, buf, t}: key

def Ce.pd(c: Ce) -> Pd:
  match c:
    case Ce{key, pd, buf, t}: pd

def Ce.buf(c: Ce) -> U32:
  match c:
    case Ce{key, pd, buf, t}: buf

def ce.find.go(n: Nat, +at: Nat, +want: Ck, es: List<&2, Ce>, +acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match es:
        case Nil{}: acc
        case e <> t: ce.find.go(m, 1n+at, want, t,
          Bool.pick(U32, Ck.eq(Ce.key(e), want), U32.from_nat(at), acc))

def ce.find(want: Ck, +es: List<&2, Ce>) -> U32:
  ce.find.go(List.length(&2, Ce, es), 0n, want, es, 4294967295)



def ce.get(m: Maybe<&2, Ce>) -> Ce:
  match m:
    case Some{+s}: Ce{Ce.key(s), Ce.pd(s), Ce.buf(s), T.Tr.emit(2, Ce.buf(s), Tr.of())}
    case None{}: Ce{Ck{0, 0, Nil{}}, Pd{0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, Nil{}, Nil{}}, 0, Tr.of()}


def qcom.hit(want: Ck, +es: List<&2, Ce>) -> Ce:
  ce.get(List.get(&2, Ce, (es), (U32.to_nat(ce.find((want), (es))))))

def ce.put.at(fresh: Bool, e: Ce, +es: List<&2, Ce>) -> List<&2, Ce>:
  Bool.pick(List<&2, Ce>, fresh, List.append(&2, Ce, (es), [(e)]), es)



def CALL_OPEN() -> U32: 0        # FileIOInterface('/dev/kgsl-3d0')  :315
def CALL_MMAP() -> U32: 5        # self.fd.mmap(...)                 :359
def CALL_MUNMAP() -> U32: 10     # FileIOInterface.munmap            :379

def flush.cnt.at(which: Nat) -> U32:
  match which:
    case 0n: 4
    case _: 1

def at_of(at: List<&2, U32>, n: Nat) -> U32: Maybe.default(&2, U32, (List.get(&2, U32, at, n)), 0)

# THE INDEX LIST IS WALKED IN PARALLEL with the flag list, and that is the only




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

def Tr.refuse(kind: U32, t: T.Tr) -> T.Tr:
  match t:
    case T.Tr{+calls, next, +refused, nth, at}: T.Tr{calls, next, Bool.or(refused, True{}), nth, at}






# THE THREE CONDITIONAL BLOCKS. Each is a LOAD_STATE6_FRAG followed by a BASE







# READING AN EXEC TRACE. `seen` is the LENGTH -- a count row, because a gate




type Two is Data:
  Two{a: U32, b: U32}


def Two.b(t: Two) -> U32:
  match t:
    case Two{a, b}: b



def pack_end(+o: U32, +end: U32) -> U32: Bool.pick(U32, U32.is_lt(end, o), o, end)
def pack_args.at(n: Nat, +offs: List<&2, U32>, +size: U32, +end: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: List.append(&2, U32, acc, [U32.sub(size, end)])
    case 1n+m:
      match offs:
        case Nil{}: List.append(&2, U32, acc, [U32.sub(size, end)])
        case o <> t: pack_args.at(m, t, size, pack_end(U32.add(o, 4), end),
          Bool.pick(List<&2, U32>, U32.is_eq(o, end), acc, List.append(&2, U32, acc, [U32.sub(o, end)])))
def pack_args.ins(n: Nat, +o: U32, +acc: List<&2, U32>, +carried: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: List.append(&2, U32, carried, [o])
    case 1n+m:
      match acc:
        case Nil{}: List.append(&2, U32, carried, [o])
        case h <> t: Bool.pick(List<&2, U32>, U32.is_le(o, h),
          List.append(&2, U32, carried, [o]),
          pack_args.ins(m, o, t, List.append(&2, U32, carried, [h])))

def pack_args.sort(n: Nat, +offs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match offs:
        case Nil{}: acc
        case o <> t: pack_args.sort(m, t, pack_args.ins(List.length(&2, U32, acc), o, acc, Nil{}))
def pack_args.sorted(+offs: List<&2, U32>, size: U32) -> List<&2, U32>:
  pack_args.at(List.length(&2, U32, (pack_args.sort(List.length(&2, U32, offs), offs, Nil{}))), (pack_args.sort(List.length(&2, U32, offs), offs, Nil{})), size, 0, Nil{})

def ush(xs: List<&2, U32>, +sep: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ush(t, sep, U32.show(x) <> acc)

def fld_line.at(+row: Qf) -> String:
  match row:
    case Qf{r, f, nm, v, isb}:
      String.concat([f, "@", nm, "=", U32.show(v), "/", U32.show(Bool.to_u32(isb)),
                     "<-", U32.show(qfield_ix(r, f))])


