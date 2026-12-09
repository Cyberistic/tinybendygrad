# gates/fixtures/ops_qcom.bend -- the instrument moved out of `tinybendygrad/runtime/ops_qcom.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_qcom.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/runtime/support/trace.bend as T

def CP_EXEC_CS() -> U32: 51

def CP_RUN_OPENCL() -> U32: 49

def REG_A6XX_SP_CS_SAMPLER_BASE() -> U32: 43490

def buftype_names() -> List<&2, String>: ["BUFTYPE_BUF", "BUFTYPE_TEX", "BUFTYPE_IBO"]

def buftype_ix.go(n: Nat, +s: String, ns: List<&2, String>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match ns:
        case Nil{}: got
        case h <> t: buftype_ix.go(m, s, t, U32.add(at, 1), Bool.pick(U32, String.eq(h, s), at, got))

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

def qreg_of(+nm: String) -> String: String.to_lower(String.drop(nm, 4n))

def is_reg_name(+nm: String) -> Bool: String.eq(String.take(nm, 4n), "REG_")

def qreg_ix.go(n: Nat, +nm: String, vs: List<&2, String>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match vs:
        case Nil{}: got
        case h <> t: qreg_ix.go(m, nm, t, U32.add(at, 1), Bool.pick(U32, String.eq(h, nm), at, got))

def qreg_ix(+nm: String) -> U32: qreg_ix.go(List.length(&2, String, qregs()), nm, qregs(), 0, 4294967295)

def qreg_ix_of_mesa(+nm: String) -> U32:
  Bool.pick(U32, is_reg_name(nm), qreg_ix(qreg_of(nm)), 4294967295)

def qreg_name_at(ix: U32) -> String: Maybe.default(&2, String, (List.get(&2, String, qregs(), U32.to_nat(ix))), "?")

def qreg_mesa_at(ix: U32) -> String: String.concat(["REG_", String.to_upper((qreg_name_at(ix)))])

def Qf.v(x: P.Qf) -> U32:
  match x:
    case P.Qf{r, f, nm, v, isb}: v

def Qf.isb(x: P.Qf) -> Bool:
  match x:
    case P.Qf{r, f, nm, v, isb}: isb

def qfield_of(m: Maybe<&2, P.Qf>) -> P.Qf:
  match m:
    case Some{s}: s
    case None{}: P.Qf{"", "", "", 0, False{}}

def qfield_at(r: String, f: String) -> P.Qf:
  qfield_of(List.get(&2, P.Qf, P.qfields(), U32.to_nat(P.qfield_ix(r, f))))

def qreg.one(+row: P.Qf, +v: U32) -> U32:
  Bool.pick(U32, Qf.isb(row), Bool.pick(U32, U32.is_eq(v, 0), 0, Qf.v(row)), U32.shln(v, U32.to_nat(Qf.v(row))))

def qreg.of.go2(n: Nat, +val: U32, +r: String, vs: List<&2, P.Fv>) -> U32:
  match n:
    case 0n: val
    case 1n+m:
      match vs:
        case Nil{}: val
        case P.Fv{f, v} <> t: qreg.of.go2(m, U32.or(val, qreg.one(qfield_at(r, f), v)), r, t)

def CTZ_BITS() -> Nat: 32n

def ctz.step(v: U32, +st: P.Cz) -> P.Cz:
  match st:
    case P.Cz{+got, done}: Bool.pick(P.Cz, done, P.Cz{got, True{}}, Bool.pick(P.Cz, (U32.is_eq(U32.and(v, 1), 1)), P.Cz{got, True{}}, P.Cz{U32.add(got, 1), False{}}))

def ctz.go(n: Nat, +v: U32, +st: P.Cz) -> P.Cz:
  match n:
    case 0n: st
    case 1n+m: ctz.go(m, U32.shrn(v, 1n), ctz.step(v, st))

def parity.folded(+v: U32) -> U32: U32.xor((U32.xor((U32.xor(v, U32.shrn(v, 16n))), U32.shrn((U32.xor(v, U32.shrn(v, 16n))), 8n))), U32.shrn((U32.xor((U32.xor(v, U32.shrn(v, 16n))), U32.shrn((U32.xor(v, U32.shrn(v, 16n))), 8n))), 4n))

def parity(+v: U32) -> U32: U32.and(U32.shrn(38505, U32.to_nat(U32.and((parity.folded(v)), 15))), 1)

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

def qwords.is(uop: Bool, itemsize: U32) -> U32:
  Bool.pick(U32, uop, U32.div(itemsize, 4), 1)

def qwords.go(n: Nat, +acc: U32, us: List<&2, P.Qw>) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match us:
        case Nil{}: acc
        case P.Qw{u, sz} <> t: qwords.go(m, U32.add(acc, qwords.is(u, sz)), t)

def read_byte(bs: List<&2, U32>, off: U32) -> U32:
  Maybe.default(&2, U32, (List.get(&2, U32, bs, U32.to_nat(off))), 0)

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

def kgsl_flags() -> List<&2, P.Kf>:
  [P.Kf{"KGSL_CONTEXT_PRIORITY", 12, 61440},
   P.Kf{"KGSL_CONTEXT_PREEMPT_STYLE", 25, 234881024},
   P.Kf{"KGSL_MEMALIGN", 16, 16711680},
   P.Kf{"KGSL_CACHEMODE", 26, 201326592}]

def Kf.nm(x: P.Kf) -> String:
  match x:
    case P.Kf{nm, sh, mk}: nm

def Kf.sh(x: P.Kf) -> U32:
  match x:
    case P.Kf{nm, sh, mk}: sh

def Kf.mk(x: P.Kf) -> U32:
  match x:
    case P.Kf{nm, sh, mk}: mk

def kgsl_ix.go(n: Nat, +nm: String, vs: List<&2, P.Kf>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match vs:
        case Nil{}: got
        case P.Kf{nn, sh, mk} <> t: kgsl_ix.go(m, nm, t, U32.add(at, 1),
          Bool.pick(U32, String.eq(nn, nm), at, got))

def kgsl_ix(+nm: String) -> U32: kgsl_ix.go(List.length(&2, P.Kf, kgsl_flags()), nm, kgsl_flags(), 0, 4294967295)

def kgsl_at(nm: String) -> P.Kf: Maybe.default(&2, P.Kf, (List.get(&2, P.Kf, kgsl_flags(), U32.to_nat(kgsl_ix(nm)))), P.Kf{"", 0, 0})

def kgsl_shift(+nm: String) -> U32: Kf.sh(kgsl_at(nm))

def kgsl_mask(+nm: String) -> U32: Kf.mk(kgsl_at(nm))

def kgsl_name_of(m: Maybe<&2, P.Kf>) -> String:
  match m:
    case Some{s}: Kf.nm(s)
    case None{}: "?"

def DESC_BYTES() -> U32: 32         # struct.unpack("8I"), :264

def ALIGN_ZERO() -> U32: 2048       # the shared `2048` in both offset rules

def Pd.image_size(p: P.Pd) -> U32:
  match p:
    case P.Pd{image_size, image_offset, image_desc_off, prg_offset, brnchstck, pvtmem, shmem, samp_cnt,
            samp_in_file, tex_cnt, ibo_cnt, fregs, hregs, bdoff, bins, consts}: image_size

def Pd.image_offset(p: P.Pd) -> U32:
  match p:
    case P.Pd{image_size, image_offset, image_desc_off, prg_offset, brnchstck, pvtmem, shmem, samp_cnt,
            samp_in_file, tex_cnt, ibo_cnt, fregs, hregs, bdoff, bins, consts}: image_offset

def Wb.off(w: P.Wb) -> U32:
  match w:
    case P.Wb{off, seen, alive, bins}: off

def Wb.seen(w: P.Wb) -> U32:
  match w:
    case P.Wb{off, seen, alive, bins}: seen

def Wb.bins(w: P.Wb) -> List<&2, P.Bi>:
  match w:
    case P.Wb{off, seen, alive, bins}: bins

def desc.walk(n: Nat, +bs: List<&2, U32>, +st: P.Wb) -> P.Wb:
  match n:
    case 0n: st
    case 1n+m: desc.walk(m, bs, Bool.pick(P.Wb, (Bool.and(U32.is_le(U32.add((Wb.off(st)), DESC_BYTES()), U32.from_nat(List.length(&2, U32, bs))), Bool.not(U32.is_eq(read_lib(bs, (Wb.off(st))), 0)))), P.Wb{U32.add(Wb.off(st), read_lib(bs, Wb.off(st))), U32.add(Wb.seen(st), 1), True{}, List.append(&2, P.Bi, Wb.bins(st), [P.Bi{U32.mul(read_lib(bs, U32.add(Wb.off(st), 12)), 4), read_lib(bs, U32.add(Wb.off(st), 28))}])}, P.Wb{Wb.off(st), Wb.seen(st), False{}, Wb.bins(st)}))

def desc.bdoff(+image_desc_off: U32, +name_len: U32, +samp_in_file: U32) -> U32:
  U32.add(H.round_up_u32(U32.add(U32.add(image_desc_off, 344), name_len), 4),
          U32.mul(samp_in_file, 8))

def desc.keep.put(+b: P.Bi, +acc: List<&2, U32>) -> List<&2, U32>:
  match b:
    case P.Bi{off, typ}:
      Bool.pick(List<&2, U32>, Bool.not(Bool.or(U32.is_eq(typ, 1), U32.is_eq(typ, 2))), List.append(&2, U32, acc, [off]), acc)

def desc.buf_offs.go(n: Nat, bs: List<&2, P.Bi>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match bs:
        case Nil{}: acc
        case b <> t: desc.buf_offs.go(m, t, desc.keep.put(b, acc))

def desc.count.put(+want: U32, +b: P.Bi, +n: U32) -> U32:
  match b:
    case P.Bi{_off, typ}:
      Bool.pick(U32, U32.is_eq(typ, want), U32.add(n, 1), n)

def desc.count(n: Nat, +want: U32, bs: List<&2, P.Bi>, +acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match bs:
        case Nil{}: acc
        case b <> t: desc.count(m, want, t, desc.count.put(want, b, acc))

def desc.count.of(want: U32, +bs: List<&2, P.Bi>) -> U32:
  desc.count(List.length(&2, P.Bi, bs), want, bs, 0)

def Cw.off(w: P.Cw) -> U32:
  match w:
    case P.Cw{off, seen, on, bound, cs}: off

def Cw.seen(w: P.Cw) -> U32:
  match w:
    case P.Cw{off, seen, on, bound, cs}: seen

def Cw.bound(w: P.Cw) -> U32:
  match w:
    case P.Cw{off, seen, on, bound, cs}: bound

def Cw.cs(w: P.Cw) -> List<&2, P.Ci>:
  match w:
    case P.Cw{off, seen, on, bound, cs}: cs

def const.is32(+bs: List<&2, U32>, +off: U32) -> U32: read_lib(bs, U32.add(off, 24))

def const.size(+bs: List<&2, U32>, +off: U32) -> U32: U32.shln(2, U32.to_nat(const.is32(bs, off)))

def const.alive(+off: U32, +bound: U32) -> Bool: U32.is_le(U32.add(off, 40), bound)

def const.walk(n: Nat, +bs: List<&2, U32>, +st: P.Cw) -> P.Cw:
  match n:
    case 0n: st
    case 1n+m: const.walk(m, bs, Bool.pick(P.Cw, (const.alive(Cw.off(st), Cw.bound(st))), P.Cw{U32.add(Cw.off(st), 40), U32.add(Cw.seen(st), 1), True{}, Cw.bound(st), List.append(&2, P.Ci, Cw.cs(st), [P.Ci{read_lib(bs, Cw.off(st)), U32.mul(read_lib(bs, U32.add(Cw.off(st), 16)), const.size(bs, Cw.off(st))), const.size(bs, Cw.off(st))}])}, P.Cw{Cw.off(st), Cw.seen(st), False{}, Cw.bound(st), Cw.cs(st)}))

def const.flat.at(+c: P.Ci, +acc: List<&2, String>) -> List<&2, String>:
  match c:
    case P.Ci{val, off, sz}:
      String.concat([U32.show(val), "@", U32.show(off), ":", U32.show(sz)]) <> acc

def const.flat.done(+acc: List<&2, String>) -> String:
  String.join(List.reverse(&2, String, acc), ";")

def const.flat.go(n: Nat, cs: List<&2, P.Ci>, +acc: List<&2, String>) -> String:
  match n:
    case 0n: const.flat.done(acc)
    case 1n+m:
      match cs:
        case Nil{}: const.flat.done(acc)
        case c <> t: const.flat.go(m, t, const.flat.at(c, acc))

def pd.parse.at(+bs: List<&2, U32>, +name_len: U32, image_offset: U32, image_size: U32,
                +ido: U32) -> P.Pd:
  P.Pd{image_size, image_offset, ido,
     read_lib(bs, U32.add(ido, 196)),
     H.floordiv_u32(read_lib(bs, U32.add(ido, 264)), 2),
     read_lib(bs, U32.add(ido, 200)),
     read_lib(bs, U32.add(ido, 216)),
     Bool.pick(U32, U32.is_eq(read_lib(bs, U32.add(ido, 220)), 0), 0,
               U32.add(read_lib(bs, U32.add(ido, 220)), 1)),
     read_lib(bs, U32.add(ido, 220)),
     0, 0,
     read_lib(bs, U32.add(read_lib(bs, 52), 20)),
     read_lib(bs, U32.add(read_lib(bs, 52), 24)),
     desc.bdoff(ido, name_len, read_lib(bs, U32.add(ido, 220))),
     Nil{}, Nil{}}

def pd.parse(+bs: List<&2, U32>, +name_len: U32) -> P.Pd:
  pd.parse.at(bs, name_len, read_lib(bs, 192), read_lib(bs, 256),
              read_lib(bs, 272))

def pd.with_bins(p: P.Pd, +w: P.Wb) -> P.Pd:
  match p:
    case P.Pd{image_size, image_offset, image_desc_off, prg_offset, brnchstck, pvtmem, shmem, samp_cnt,
            samp_in_file, tex_cnt, ibo_cnt, fregs, hregs, bdoff, bins, consts}:
      P.Pd{image_size, image_offset, image_desc_off, prg_offset, brnchstck, pvtmem, shmem, samp_cnt,
         samp_in_file, desc.count.of(1, Wb.bins(w)), desc.count.of(2, Wb.bins(w)),
         fregs, hregs, bdoff, Wb.bins(w), consts}

def pd.with_consts(p: P.Pd, +w: P.Cw) -> P.Pd:
  match p:
    case P.Pd{image_size, image_offset, image_desc_off, prg_offset, brnchstck, pvtmem, shmem, samp_cnt,
            samp_in_file, tex_cnt, ibo_cnt, fregs, hregs, bdoff, bins, consts}:
      P.Pd{image_size, image_offset, image_desc_off, prg_offset, brnchstck, pvtmem, shmem, samp_cnt,
         samp_in_file, tex_cnt, ibo_cnt, fregs, hregs, bdoff, bins, Cw.cs(w)}

def fuel.of(+len: U32) -> Nat: U32.to_nat(U32.add(H.ceildiv_u32(len, DESC_BYTES()), 1))

def pd.const_walk(+bs: List<&2, U32>, +p: P.Pd) -> P.Cw:
  Bool.pick(P.Cw, Bool.not(U32.is_eq(read_lib((bs), 176), 0)),
    const.walk(fuel.of(Pd.image_offset(p)), bs,
      P.Cw{read_lib(bs, 172), 0, True{}, Pd.image_offset(p), Nil{}}),
    P.Cw{0, 0, False{}, Pd.image_offset(p), Nil{}})

def pd.parse_full(+bs: List<&2, U32>, +name_len: U32) -> P.Pd:
  pd.with_consts(pd.with_bins(pd.parse(bs, name_len),
    desc.walk(fuel.of(U32.from_nat(List.length(&2, U32, bs))), bs,
              P.Wb{desc.bdoff(read_lib(bs, 272), name_len,
                            read_lib(bs, U32.add(read_lib(bs, 272), 220))),
                 0, True{}, Nil{}})), pd.const_walk(bs, pd.parse(bs, name_len)))

def Ck.of(hash: U32, +devs: List<&2, U32>) -> P.Ck:
  P.Ck{hash, U32.from_nat(List.length(&2, U32, devs)), devs}

def qcom.pad_len(+nbytes: U32) -> U32: H.round_up_u32(nbytes, 4)

def qcom.build.go(+hash: U32, +devs: List<&2, U32>, +name_len: U32, +bs: List<&2, U32>,
                  +next_num: U32, +es: List<&2, P.Ce>, +p: P.Pd) -> P.Ce:
  P.Ce{Ck.of(hash, devs), p, next_num,
     T.Tr.emit(1, qcom.pad_len(Pd.image_size(p)),
       T.Tr.emit(3, next_num,
         T.Tr.emit(0, Pd.image_size(p), P.Tr.of())))}

def qcom.build(+hash: U32, +devs: List<&2, U32>, +name_len: U32, +bs: List<&2, U32>,
               +next_num: U32, +es: List<&2, P.Ce>) -> P.Ce:
  qcom.build.go(hash, devs, name_len, bs, next_num, es, pd.parse_full(bs, name_len))

def Tr.kinds.go(n: Nat, cs: List<&2, T.Call>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case T.Call{kk, aa} <> t: Tr.kinds.go(m, t, List.append(&2, U32, acc, [kk]))

def tr.seq.go(n: Nat, steps: List<&2, T.Tr>, +acc: List<&2, T.Call>) -> List<&2, T.Call>:
  match n:
    case 0n: acc
    case 1n+m:
      match steps:
        case Nil{}: acc
        case s <> t: tr.seq.go(m, t, List.append(&2, T.Call, (acc), (T.Tr.calls(s))))

def CALL_CMD7() -> U32: 4        # self.cmd(opcode, *vals)          :57

def CALL_CMD4() -> U32: 5        # self.reg(reg, *vals)             :59

def CALL_IOCTL() -> U32: 6       # an IOCTL_KGSL_* or an mmap        :319-368

def flush.op.at(which: Nat) -> U32:
  match which:
    case 0n: 70
    case 1n: 70
    case 2n: 18
    case _: 38

def flush.go(n: Nat, flags: List<&2, Bool>, +at: List<&2, U32>, +t: T.Tr) -> T.Tr:
  match n:
    case 0n: t
    case 1n+m:
      match flags:
        case Nil{}: t
        case f <> r:
          match at:
            case Nil{}: t
            case a <> rest: flush.go(m, r, rest, Bool.pick(T.Tr, f, T.Tr.emit(CALL_CMD7(), flush.op.at(U32.to_nat((a))), t), t))

def ISSUE_AT() -> List<&2, U32>: [0, 1, 2, 3]

def flush.of(+flags: List<&2, Bool>, +t: T.Tr) -> T.Tr:
  flush.go(List.length(&2, Bool, flags), flags, ISSUE_AT(), t)

def q.cmd(opcode: U32, t: T.Tr) -> T.Tr: T.Tr.emit(CALL_CMD7(), opcode, t)

def q.reg(regno: U32, t: T.Tr) -> T.Tr: T.Tr.emit(CALL_CMD4(), regno, t)

def exec.pre1.at(which: Nat, t: T.Tr) -> T.Tr:
  match which:
    case 0n: q.cmd(101, t)
    case 1n: q.reg(47880, t)
    case 2n: q.reg(47880, t)
    case 3n: q.reg(43450, t)
    case 4n: q.reg(43520, t)
    case 5n: q.reg(43776, t)
    case 6n: q.reg(44559, t)
    case 7n: q.reg(45833, t)
    case _: q.reg(46592, t)

def exec.pre2(n: Nat, +at: List<&2, U32>, +t: T.Tr) -> T.Tr:
  match n:
    case 0n: t
    case 1n+m:
      match at:
        case Nil{}: t
        case a <> rest: exec.pre2(m, rest, exec.pre1.at(U32.to_nat((a)), (t)))

def exec.pre() -> T.Tr:
  T.Tr.emit(CALL_CMD7(), 38, exec.pre2(9n, [0, 1, 2, 3, 4, 5, 6, 7, 8], P.Tr.of()))

def exec.mid1.at(which: Nat, +t: T.Tr) -> T.Tr:
  match which:
    case 0n: q.reg(47504, t)
    case 1n: q.reg(43440, t)
    case 2n: q.cmd(52, t)
    case 3n: q.cmd(52, t)
    case 4n: q.reg(47491, t)
    case 5n: q.reg(43453, t)
    case _: q.reg(43452, t)

def exec.mid.go(n: Nat, +at: List<&2, U32>, +t: T.Tr) -> T.Tr:
  match n:
    case 0n: t
    case 1n+m:
      match at:
        case Nil{}: t
        case a <> rest: exec.mid.go(m, rest, exec.mid1.at(U32.to_nat((a)), (t)))

def exec.mid() -> T.Tr: exec.mid.go(7n, [0, 1, 2, 3, 4, 5, 6], exec.pre())

def exec.base.at(which: Nat) -> U32:
  match which:
    case 0n: REG_A6XX_SP_CS_SAMPLER_BASE()
    case 1n: 43494
    case _: 43506

def exec.block(which: U32, +t: T.Tr) -> T.Tr:
  q.reg(exec.base.at(U32.to_nat((which))), q.cmd(52, t))

def FLUSH_EXEC() -> List<&2, Bool>: [True{}, False{}, False{}, False{}]

def exec.config(t: T.Tr) -> T.Tr: q.reg(43451, t)

def exec.of3(+samp_cnt: U32, +tex_cnt: U32, +ibo_cnt: U32, nir: Bool, t: T.Tr) -> T.Tr:
  flush.of(FLUSH_EXEC(), Bool.pick(T.Tr, nir, q.cmd(CP_EXEC_CS(), q.reg(47511, (exec.config(Bool.pick(T.Tr, U32.is_gt(ibo_cnt, 0), exec.block(2, (Bool.pick(T.Tr, U32.is_gt(tex_cnt, 0), exec.block(1, (Bool.pick(T.Tr, U32.is_gt(samp_cnt, 0), q.reg(45440, exec.block(0, (exec.mid()))), (exec.mid())))), (Bool.pick(T.Tr, U32.is_gt(samp_cnt, 0), q.reg(45440, exec.block(0, (exec.mid()))), (exec.mid())))))), (Bool.pick(T.Tr, U32.is_gt(tex_cnt, 0), exec.block(1, (Bool.pick(T.Tr, U32.is_gt(samp_cnt, 0), q.reg(45440, exec.block(0, (exec.mid()))), (exec.mid())))), (Bool.pick(T.Tr, U32.is_gt(samp_cnt, 0), q.reg(45440, exec.block(0, (exec.mid()))), (exec.mid())))))))))), q.cmd(CP_RUN_OPENCL(), (exec.config(Bool.pick(T.Tr, U32.is_gt(ibo_cnt, 0), exec.block(2, (Bool.pick(T.Tr, U32.is_gt(tex_cnt, 0), exec.block(1, (Bool.pick(T.Tr, U32.is_gt(samp_cnt, 0), q.reg(45440, exec.block(0, (exec.mid()))), (exec.mid())))), (Bool.pick(T.Tr, U32.is_gt(samp_cnt, 0), q.reg(45440, exec.block(0, (exec.mid()))), (exec.mid())))))), (Bool.pick(T.Tr, U32.is_gt(tex_cnt, 0), exec.block(1, (Bool.pick(T.Tr, U32.is_gt(samp_cnt, 0), q.reg(45440, exec.block(0, (exec.mid()))), (exec.mid())))), (Bool.pick(T.Tr, U32.is_gt(samp_cnt, 0), q.reg(45440, exec.block(0, (exec.mid()))), (exec.mid())))))))))))

def exec.of2(dim: Bool, refused: Bool, samp_cnt: U32, tex_cnt: U32, ibo_cnt: U32,
             nir: Bool, +t: T.Tr) -> T.Tr:
  Bool.pick(T.Tr, dim, P.Tr.refuse(1, t), exec.of3(samp_cnt, tex_cnt, ibo_cnt, nir, t))

def exec.of.at(res: Bool, dim: Bool, refused: Bool, samp_cnt: U32, tex_cnt: U32,
               ibo_cnt: U32, nir: Bool, +t: T.Tr) -> T.Tr:
  Bool.pick(T.Tr, res, P.Tr.refuse(0, t),
    exec.of2(dim, refused, samp_cnt, tex_cnt, ibo_cnt, nir, t))

def at3(+xs: List<&2, U32>, n: Nat) -> U32: Maybe.default(&2, U32, (List.get(&2, U32, xs, n)), 1)

def ls0(+xs: List<&2, U32>) -> U32: at3(xs, 0n)

def ls1(+xs: List<&2, U32>) -> U32: at3(xs, 1n)

def ls2(+xs: List<&2, U32>) -> U32: at3(xs, 2n)

def seq.has.put(+c: T.Call, +want: T.Call, +at: Nat) -> Nat:
  Bool.pick(Nat, Bool.and(U32.is_eq(T.Call.k(c), T.Call.k(want)),
                          U32.is_eq(T.Call.arg(c), T.Call.arg(want))), 1n+at, at)

def seq.step(m: Maybe<&2, T.Call>, +c: T.Call, at: Nat) -> Nat:
  match m:
    case None{}: at
    case Some{+w}: seq.has.put(c, w, at)

def seq.has(n: Nat, cs: List<&2, T.Call>, +pat: List<&2, T.Call>, +at: Nat) -> Bool:
  match n:
    case 0n: Nat.is_eq(at, List.length(&2, T.Call, pat))
    case 1n+m:
      match cs:
        case Nil{}: Nat.is_eq(at, List.length(&2, T.Call, pat))
        case T.Call{kk, aa} <> t:
          seq.has(m, t, pat, seq.step(List.get(&2, T.Call, pat, at), T.Call{kk, aa}, at))

def exec.last_cmd.go(n: Nat, +cs: List<&2, T.Call>, +acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case T.Call{kk, aa} <> t: exec.last_cmd.go(m, t,
          Bool.pick(U32, U32.is_eq(kk, CALL_CMD7()), aa, acc))

def Two.a(t: P.Two) -> U32:
  match t:
    case P.Two{a, b}: a

def exec.dispatch.go(n: Nat, +cs: List<&2, T.Call>, +st: P.Two) -> P.Two:
  match n:
    case 0n: st
    case 1n+m:
      match cs:
        case Nil{}: st
        case T.Call{kk, aa} <> t: exec.dispatch.go(m, t,
          Bool.pick(P.Two, U32.is_eq(kk, CALL_CMD7()), P.Two{aa, Two.a(st)}, st))

def layout_args.at(n: Nat, +sizes: List<&2, U32>, +at: U32, +base: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match sizes:
        case Nil{}: acc
        case s <> t: layout_args.at(m, t, U32.add(at, H.round_up_u32(s, 4)), base,
          List.append(&2, U32, acc, [U32.add(base, at)]))

def fld_at(+ix: U32) -> P.Qf: qfield_of(List.get(&2, P.Qf, P.qfields(), U32.to_nat(ix)))
