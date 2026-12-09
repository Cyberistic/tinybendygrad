# gates/fixtures/ops_cl.bend -- the instrument moved out of `tinybendygrad/runtime/ops_cl.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_cl.bend as P
import ./../../tinybendygrad/helpers.bend as H

def OP_SET_ARG() -> U32: 29

def one_u(+m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{s}: s
    case None{}: 0

def cl_unchecked() -> List<&2, U32>: Nil{}

def vend.checked(+op: U32) -> Bool: Bool.not(List.contains(~U32, ~U32.is_eq, (cl_unchecked()), op))

def chk_count.at(n: Nat, +op: U32) -> U32:
  match n:
    case 0n: 0
    case 1n+m: U32.add(Bool.to_u32(vend.checked(op)), chk_count.at(m, U32.add(op, 1)))

def chk_count() -> U32: chk_count.at(U32.to_nat(39), 0)

def u32s.at(is_neg: Bool, v: U32) -> String:
  match is_neg:
    case True{}: String.concat(["-", P.u32_dec(U32.sub(0, v))])
    case False{}: P.u32_dec(v)

def u32s(+v: U32) -> String: u32s.at(Bool.not(U32.is_zero(U32.and(v, 2147483648))), v)

def cl_err_step(n: Nat, +status: U32, codes: List<&2, U32>, names: List<&2, String>,
                +found: Bool, got: String) -> String:
  match n:
    case 0n: got
    case 1n+m:
      match codes:
        case Nil{}: got
        case c <> ct:
          match names:
            case Nil{}: got
            case nm <> nt:
              +h = U32.is_eq(status, c)
              cl_err_step(m, status, ct, nt, Bool.or(found, h),
                          Bool.pick(String, Bool.and(Bool.not(found), h), nm, got))

def cl_err_of(+status: U32) -> String:
  cl_err_step(U32.to_nat(63), status, [0, 4294967295, 4294967294, 4294967293, 4294967292, 4294967291, 4294967290, 4294967289, 4294967288, 4294967287, 4294967286, 4294967285, 4294967284, 4294967283, 4294967282, 4294967281, 4294967280, 4294967279, 4294967278, 4294967277, 4294967266, 4294967265, 4294967264, 4294967263, 4294967262, 4294967261, 4294967260, 4294967259, 4294967258, 4294967257, 4294967256, 4294967255, 4294967254, 4294967253, 4294967252, 4294967251, 4294967250, 4294967249, 4294967248, 4294967247, 4294967246, 4294967245, 4294967244, 4294967243, 4294967242, 4294967241, 4294967240, 4294967239, 4294967238, 4294967237, 4294967236, 4294967235, 4294967234, 4294967233, 4294967232, 4294967231, 4294967230, 4294967229, 4294967228, 4294967227, 4294967226, 4294967225, 4294967224], ["CL_SUCCESS", "CL_DEVICE_NOT_FOUND", "CL_DEVICE_NOT_AVAILABLE", "CL_COMPILER_NOT_AVAILABLE", "CL_MEM_OBJECT_ALLOCATION_FAILURE", "CL_OUT_OF_RESOURCES", "CL_OUT_OF_HOST_MEMORY", "CL_PROFILING_INFO_NOT_AVAILABLE", "CL_MEM_COPY_OVERLAP", "CL_IMAGE_FORMAT_MISMATCH", "CL_IMAGE_FORMAT_NOT_SUPPORTED", "CL_BUILD_PROGRAM_FAILURE", "CL_MAP_FAILURE", "CL_MISALIGNED_SUB_BUFFER_OFFSET", "CL_EXEC_STATUS_ERROR_FOR_EVENTS_IN_WAIT_LIST", "CL_COMPILE_PROGRAM_FAILURE", "CL_LINKER_NOT_AVAILABLE", "CL_LINK_PROGRAM_FAILURE", "CL_DEVICE_PARTITION_FAILED", "CL_KERNEL_ARG_INFO_NOT_AVAILABLE", "CL_INVALID_VALUE", "CL_INVALID_DEVICE_TYPE", "CL_INVALID_PLATFORM", "CL_INVALID_DEVICE", "CL_INVALID_CONTEXT", "CL_INVALID_QUEUE_PROPERTIES", "CL_INVALID_COMMAND_QUEUE", "CL_INVALID_HOST_PTR", "CL_INVALID_MEM_OBJECT", "CL_INVALID_IMAGE_FORMAT_DESCRIPTOR", "CL_INVALID_IMAGE_SIZE", "CL_INVALID_SAMPLER", "CL_INVALID_BINARY", "CL_INVALID_BUILD_OPTIONS", "CL_INVALID_PROGRAM", "CL_INVALID_PROGRAM_EXECUTABLE", "CL_INVALID_KERNEL_NAME", "CL_INVALID_KERNEL_DEFINITION", "CL_INVALID_KERNEL", "CL_INVALID_ARG_INDEX", "CL_INVALID_ARG_VALUE", "CL_INVALID_ARG_SIZE", "CL_INVALID_KERNEL_ARGS", "CL_INVALID_WORK_DIMENSION", "CL_INVALID_WORK_GROUP_SIZE", "CL_INVALID_WORK_ITEM_SIZE", "CL_INVALID_GLOBAL_OFFSET", "CL_INVALID_EVENT_WAIT_LIST", "CL_INVALID_EVENT", "CL_INVALID_OPERATION", "CL_INVALID_GL_OBJECT", "CL_INVALID_BUFFER_SIZE", "CL_INVALID_MIP_LEVEL", "CL_INVALID_GLOBAL_WORK_SIZE", "CL_INVALID_PROPERTY", "CL_INVALID_IMAGE_DESCRIPTOR", "CL_INVALID_COMPILER_OPTIONS", "CL_INVALID_LINKER_OPTIONS", "CL_INVALID_DEVICE_PARTITION_COUNT", "CL_INVALID_PIPE_SIZE", "CL_INVALID_DEVICE_QUEUE", "CL_INVALID_SPEC_ID", "CL_MAX_SIZE_RESTRICTION_EXCEEDED"], False{}, "Unknown error")

def Sig.slot(+s: P.Sig) -> U32:
  match s:
    case P.Sig{slot, bits, isz, isimg, w, h}: slot

def Sig.isz(+s: P.Sig) -> U32:
  match s:
    case P.Sig{slot, bits, isz, isimg, w, h}: isz

def Sig.isimg(+s: P.Sig) -> Bool:
  match s:
    case P.Sig{slot, bits, isz, isimg, w, h}: isimg

def Tr.count.go(n: Nat, +op: U32, cs: List<&2, P.Call>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match cs:
        case Nil{}: got
        case P.Call{oo, aa} <> t: Tr.count.go(m, op, t, U32.add(got, Bool.to_u32(U32.is_eq(oo, op))))

def Tr.count(op: U32, +cs: List<&2, P.Call>) -> U32:
  Tr.count.go(List.length(&2, P.Call, cs), op, cs, 0)

def Tr.ops.go(cs: List<&2, P.Call>, +acc: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}: acc
    case P.Call{oo, aa} <> t: Tr.ops.go(t, List.append(&2, U32, acc, [oo]))

def Tr.args.put(+c: P.Call, +op: U32, +acc: List<&2, String>) -> List<&2, String>:
  Bool.pick(List<&2, String>, U32.is_eq(P.Call.op(c), op),
    List.append(&2, String, acc, [P.Call.arg(c)]), acc)

def Tr.args.go(n: Nat, +op: U32, cs: List<&2, P.Call>, +acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case P.Call{oo, aa} <> t: Tr.args.go(m, op, t, Tr.args.put(P.Call{oo, aa}, op, acc))

def Tr.args(op: U32, +cs: List<&2, P.Call>) -> List<&2, String>:
  Tr.args.go(List.length(&2, P.Call, cs), op, cs, Nil{})

def Tr.has.hit(same: Bool, at: Nat) -> Nat:
  match same:
    case True{}: Nat.add(at, 1n)
    case False{}: at

def Tr.has.step(+m: Maybe<&2, P.Call>, +c: P.Call, at: Nat) -> Nat:
  match m:
    case None{}: at
    case Some{+want}:
      Tr.has.hit(U32.is_eq(P.Call.op(c), P.Call.op(want)) && String.eq(P.Call.arg(c), P.Call.arg(want)), at)

def Tr.has.go(n: Nat, +patlen: Nat, cs: List<&2, P.Call>, +pat: List<&2, P.Call>, +at: Nat) -> Bool:
  match n:
    case 0n: Nat.is_eq(at, patlen)
    case 1n+m:
      match cs:
        case Nil{}: Nat.is_eq(at, patlen)
        case P.Call{oo, aa} <> t:
          Tr.has.go(m, patlen, t, pat, Tr.has.step(List.get(&2, P.Call, pat, at), P.Call{oo, aa}, at))

def Tr.has(+cs: List<&2, P.Call>, +pat: List<&2, P.Call>) -> Bool:
  Tr.has.go(List.length(&2, P.Call, cs), List.length(&2, P.Call, pat), cs, pat, 0n)

def cl_types() -> List<&2, U32>: [4, 1]

def Prb.seed(nd: List<&2, U32>) -> P.Prb: P.Prb{4294967295, 0, nd, P.Tr.of()}

def Prb.idx(+p: P.Prb) -> U32:
  match p:
    case P.Prb{idx, n, nd, t}: idx

def Prb.n(+p: P.Prb) -> U32:
  match p:
    case P.Prb{idx, n, nd, t}: n

def Prb.t(+p: P.Prb) -> P.Tr:
  match p:
    case P.Prb{idx, n, nd, t}: t

def Prb.hit(+p: P.Prb) -> Bool: Bool.not(U32.is_eq(Prb.idx(p), 4294967295))

def cl.probe.at(+i: U32, +ndev: U32, +p: P.Prb) -> P.Prb:
  match p:
    case P.Prb{_idx, _n, nd, _t}:
      P.Prb{Bool.pick(U32, Prb.hit(p), Prb.idx(p), Bool.pick(U32, Bool.not(U32.is_zero(ndev)), i, 4294967295)),
          Bool.pick(U32, Prb.hit(p), Prb.n(p), ndev), nd,
          P.Tr.emit(2, U32.show(ndev), Prb.t(p))}

def cl.probe.go(xs: List<&2, U32>, +nd: List<&2, U32>, +i: U32, +p: P.Prb) -> P.Prb:
  match xs:
    case Nil{}: p
    case _ <> t:
      match nd:
        case Nil{}: p
        case v <> vd: cl.probe.go(t, vd, U32.add(i, 1), cl.probe.at(i, v, p))

def cl.probe_init(+p: P.Prb, +t: P.Tr) -> P.Prb:
  match p:
    case P.Prb{_idx, _n, nd, _t}:
      +t2 = P.Tr.emit(18, U32.show((2)), (P.Tr.emit(18, U32.show((2)), (t))))
      +p2 = cl.probe.go(cl_types(), nd, 0, P.Prb{4294967295, 0, nd, t2})
      P.Prb{Prb.idx(p2), Prb.n(p2), nd, P.Tr.emit(2, U32.show(Prb.n((p2))), (Prb.t(p2)))}

def cl.ext_join(+exts: List<&2, String>) -> String: String.join(exts, ",")

def cl.arch_suffix(has_ipa: Bool, ipa: U32) -> String:
  match has_ipa:
    case True{}: String.concat([",IMAGE_PITCH_ALIGNMENT=", U32.show(ipa)])
    case False{}: ""

def cl.has_img_ext(+exts: List<&2, String>) -> Bool: List.contains(~String, ~String.eq, exts, "cl_khr_image2d_from_buffer")

def cl.ipa_get.at(has_ipa: Bool, +t: P.Tr) -> P.Tr:
  match has_ipa:
    case True{}: P.Tr.emit(4, U32.show(4170), (t))
    case False{}: t

def cl_digits.at(+hit: Bool, c: Char, +acc: U32) -> U32:
  match hit:
    case True{}: U32.add(U32.mul(acc, 10), U32.sub(Char.to_u32(c), 48))
    case False{}: acc

def cl_digits(+cs: List<&2, Char>, +hit: Bool, acc: U32) -> U32:
  match cs:
    case Nil{}: acc
    case c <> t:
      +h2 = Bool.or(hit, Char.is_eq(c, Char.from_u32(58)))
      cl_digits(t, h2, cl_digits.at(hit, c, acc))

def cl_dev_index(+device: String) -> U32: cl_digits(String.to_list(device), False{}, 0)

def cl_colon_at(+cs: List<&2, Char>, +hit: Bool) -> Bool:
  match cs:
    case Nil{}: hit
    case c <> t: cl_colon_at(t, Bool.or(hit, Char.is_eq(c, Char.from_u32(58))))

def Dev.arch(d: P.Dev) -> String:
  match d:
    case P.Dev{didx, ctx, q0, qflags, name, drv, exts, ipa, has_ipa, ckey, arch, pending, t}: arch

def cl.init(+p: P.Prb, +device: String, +name: String, +drv: String,
            +exts: List<&2, String>, +ipa: U32, t: P.Tr) -> P.Dev:
  +p2 = cl.probe_init(p, t)
  +has = cl.has_img_ext(exts)
  +t2 = P.Tr.emit(4, U32.show(4141), (P.Tr.emit(4, U32.show(4139), (Prb.t(p2)))))
  +t3 = P.Tr.checked(7, "0", (t2))
  +t4 = P.Tr.checked(9, U32.show(2), (t3))
  +t5 = P.Tr.emit(4, U32.show(4144), (t4))
  +t6 = P.Tr.emit(4, U32.show(4144), (t5))
  P.Dev{cl_dev_index(device), P.Tr.here(t2), P.Tr.here(t3), 2,
      name, drv, exts, ipa, has, String.concat(["compile_cl_", name, "|", drv]),
      String.concat([cl.ext_join((exts)), cl.arch_suffix((has), (ipa))]), 0, cl.ipa_get.at(has, t6)}

def Prog.sig(+p: P.Prog) -> List<&2, P.Sig>:
  match p:
    case P.Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: sig

def Prog.args(+p: P.Prog) -> List<&2, P.Arg>:
  match p:
    case P.Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: args

def Prog.gsx(+p: P.Prog) -> U32:
  match p:
    case P.Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: gsx

def Prog.gsy(+p: P.Prog) -> U32:
  match p:
    case P.Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: gsy

def Prog.gsz(+p: P.Prog) -> U32:
  match p:
    case P.Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: gsz

def Prog.lsx(+p: P.Prog) -> U32:
  match p:
    case P.Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: lsx

def Prog.lsy(+p: P.Prog) -> U32:
  match p:
    case P.Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: lsy

def Prog.lsz(+p: P.Prog) -> U32:
  match p:
    case P.Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: lsz

def Prog.want(+p: P.Prog) -> Bool:
  match p:
    case P.Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}: want

def prog.with(+p: P.Prog, sig: List<&2, P.Sig>, args: List<&2, P.Arg>, gsx: U32, gsy: U32,
              gsz: U32, lsx: U32, lsy: U32, lsz: U32, want: Bool, t: P.Tr) -> P.Prog:
  match p:
    case P.Prog{vendor, unit, ctx, prg, kernel, entry, s0, a0, x0, y0, z0, l0, m0, n0, w0, t0}:
      P.Prog{vendor, unit, ctx, prg, kernel, entry, sig, args, gsx, gsy, gsz, lsx, lsy, lsz, want, t}

def arg.size(kind: U32, isz: U32) -> U32:
  match kind:
    case 0: 8
    case 1: 8
    case _: isz

def arg.is_buf(slot: U32, +nbufs: U32) -> Bool: U32.is_lt(slot, nbufs)

def arg.kind(+s: P.Sig, +nbufs: U32) -> U32: H.if_lazy(&2, U32, (Sig.isimg(s)), w0 => 1, w0 => Bool.pick(U32, arg.is_buf(Sig.slot(s), nbufs), 0, 2))

def arg.of(+i: U32, +s: P.Sig, +nbufs: U32) -> P.Arg:
  +k = arg.kind(s, nbufs)
  P.Arg{i, Sig.slot(s), k, arg.size(k, Sig.isz(s)), 0}

def img.fmt_of(isz: U32) -> U32:
  match isz:
    case 2: 4317
    case 4: 4318
    case _: 0

def prog.image.at(isimg: Bool, fmt: U32, +p: P.Prog) -> P.Prog:
  match isimg:
    case True{}: P.prog.with_t(p, P.Tr.checked(28, U32.show((fmt)), (P.Prog.t(p))))
    case False{}: p

def prog.arg_at(+i: U32, +s: P.Sig, +nbufs: U32, +p: P.Prog) -> P.Prog:
  +p2 = prog.image.at(Sig.isimg(s), img.fmt_of(Sig.isz(s)), p)
  prog.with(p2, Prog.sig(p2), List.append(&2, P.Arg, Prog.args(p2), [arg.of(i, s, nbufs)]),
            Prog.gsx(p2), Prog.gsy(p2), Prog.gsz(p2), Prog.lsx(p2), Prog.lsy(p2),
            Prog.lsz(p2), Prog.want(p2), P.Tr.emit(OP_SET_ARG(), U32.show(i), P.Prog.t(p2)))

def prog.args.go(xs: List<&2, P.Sig>, +i: U32, +nbufs: U32, +p: P.Prog) -> P.Prog:
  match xs:
    case Nil{}: p
    case s <> t: prog.args.go(t, U32.add(i, 1), nbufs, prog.arg_at(i, s, nbufs, p))

def cl.geom(g: U32, l: U32) -> U32: U32.mul(g, l)

def prog.geometry(+p: P.Prog, +sigs: List<&2, P.Sig>, gx: U32, gy: U32, gz: U32,
                  +lx: U32, +ly: U32, +lz: U32, +want: Bool) -> P.Prog:
  match p:
    case P.Prog{vendor, unit, ctx, prg, kernel, entry, s0, a0, x0, y0, z0, l0, m0, n0, w0, t0}:
      P.Prog{vendor, unit, ctx, prg, kernel, entry, sigs, a0,
           cl.geom(gx, lx), cl.geom(gy, ly), cl.geom(gz, lz), lx, ly, lz, want, t0}

def alloc.of(+size: U32, +t: P.Tr) -> P.Made:
  P.Made{P.Buf{P.Tr.here(t), size}, P.Tr.checked(19, U32.show(size), t)}

def copy.copyin(nbytes: U32, +t: P.Tr) -> P.Tr: P.Tr.emit(25, U32.show(nbytes), t)

def arg.str(+a: P.Arg) -> String:
  match a:
    case P.Arg{i, slot, _kind, size, off}:
      String.concat([U32.show(i), ":", U32.show(slot), ":",
                     U32.show(P.Arg.kind(a)), ":", U32.show(size), ":",
                     U32.show(off)])

def arg.strs.go(xs: List<&2, P.Arg>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case a <> t: arg.strs.go(t, List.append(&2, String, (acc), [arg.str((a))]))

def brow(nm: String, b: Bool) -> IO(Unit): IO.print(String.concat([nm, "=", Bool.show(b)]))

def EXTS_B() -> List<&2, String>: ["cl_khr_image2d_from_buffer", "cl_khr_fp16"]

def fx_img() -> P.Dev: cl.init(Prb.seed([2, 1]), "", "Apple M2", "4.0", EXTS_B(), 128, P.Tr.of())

def ssh(xs: List<&2, String>, +sep: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ssh(t, sep, x <> acc)

def srowlist(nm: String, xs: List<&2, String>) -> IO(Unit):
  IO.print(String.concat([nm, "=", String.join(ssh(xs, ",", Nil{}), ",")]))
