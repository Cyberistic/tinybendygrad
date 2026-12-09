# gates/fixtures/ops_metal.bend -- the instrument moved out of `tinybendygrad/runtime/ops_metal.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_metal.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/device.bend as D
import ./../../tinybendygrad/LAWS/spec.bend as S

def selectors() -> List<&2, String>:
  ["commandBuffer", "computeCommandEncoder", "waitForFence:", "updateFence:",
   "encodeSignalEvent:value:", "endEncoding", "commit", "useResources:count:usage:",
   "executeCommandsInBuffer:withRange:",
   "concurrentDispatchThreadgroups:threadsPerThreadgroup:",
   "setComputePipelineState:", "dispatchThreadgroups:threadsPerThreadgroup:",
   "signaledValue"]

def CALL_SETKBUF() -> U32: 28

def Call.sel(c: P.Call) -> U32:
  match c:
    case P.Call{k, sel, arg}: sel

def Tr.count.go(n: Nat, +k: U32, cs: List<&2, P.Call>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match cs:
        case Nil{}: got
        case P.Call{kk, ss, aa} <> t:
          Tr.count.go(m, k, t, U32.add(got, Bool.to_u32(U32.is_eq(kk, k))))

def Tr.count(k: U32, +cs: List<&2, P.Call>) -> U32:
  Tr.count.go(List.length(&2, P.Call, cs), k, cs, 0)

def Tr.args.put(+c: P.Call, +k: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, U32.is_eq(P.Call.k(c), k),
            List.append(&2, U32, acc, [P.Call.arg(c)]), acc)

def Tr.args.go(n: Nat, +k: U32, cs: List<&2, P.Call>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case P.Call{kk, ss, aa} <> t: Tr.args.go(m, k, t, Tr.args.put(P.Call{kk, ss, aa}, k, acc))

def Tr.args(k: U32, +cs: List<&2, P.Call>) -> List<&2, U32>:
  Tr.args.go(List.length(&2, P.Call, cs), k, cs, Nil{})

def Tr.has.step.hit(same: Bool, at: Nat) -> Nat:
  match same:
    case True{}: Nat.add(at, 1n)
    case False{}: at

def Tr.has.step(m: Maybe<&2, P.Call>, +c: P.Call, at: Nat) -> Nat:
  match m:
    case None{}: at
    case Some{+want}:
      Tr.has.step.hit(Bool.and(U32.is_eq((P.Call.k(c)), (P.Call.k(want))), Bool.and(U32.is_eq((Call.sel(c)), (Call.sel(want))), U32.is_eq((P.Call.arg(c)), (P.Call.arg(want))))), at)

def Tr.has.go(n: Nat, +patlen: Nat, cs: List<&2, P.Call>, +pat: List<&2, P.Call>,
              +at: Nat) -> Bool:
  match n:
    case 0n: Nat.is_eq(at, patlen)
    case 1n+m:
      match cs:
        case Nil{}: Nat.is_eq(at, patlen)
        case P.Call{kk, ss, aa} <> t:
          Tr.has.go(m, patlen, t, pat,
                    Tr.has.step(List.get(&2, P.Call, pat, at), P.Call{kk, ss, aa}, at))

def Tr.has(+cs: List<&2, P.Call>, +pat: List<&2, P.Call>) -> Bool:
  Tr.has.go(List.length(&2, P.Call, cs), List.length(&2, P.Call, pat), cs, pat, 0n)

def msg_oom(size: U32) -> String:
  String.concat(["Metal OOM while allocating size=", U32.show(size)])

def msg_noicb() -> String:
  "create indirect command buffer failed, does your system support this?"

def csrc_pad(+n: U32) -> U32: U32.sub(D.round_up(U32.add(n, 1), 4), n)

def csrc_padded(+n: U32) -> U32: U32.add(n, csrc_pad(n))

def cparams_padded(n: U32) -> U32: U32.add(n, 1)

def cc_error_ok(err: U32) -> Bool: U32.is_zero(err)

def cgs_create(t: P.Tr) -> P.Tr:
  P.Tr.emit(0, P.PLACEHOLDER_IX(), 0, t)

def cgs_build(ibytes: U32, t: P.Tr) -> P.Tr:
  P.Tr.emit(1, P.PLACEHOLDER_IX(), ibytes, t)

def q.signal(q: P.Q, v: U32) -> P.Q: q

def q.flat(rs: List<&2, P.Row>, acc: List<&2, U32>) -> List<&2, U32>:
  match rs:
    case Nil{}: acc
    case P.Row{off, k} <> t: q.flat(t, List.append(&2, U32, List.append(&2, U32, acc, [off]), [k]))

def fam_scan.go(n: Nat, +sup: List<&2, U32>, +f: String, es: List<&2, D.AEnt>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match es:
        case Nil{}: got
        case D.AEnt{+ix, nm} <> t:
          fam_scan.go(m, sup, f, t,
                      Bool.pick(U32, Bool.and(String.contains(nm, f),
                                              List.contains(U32, U32.is_eq, sup, ix)),
                                ix, got))

def check_family(sup: List<&2, U32>, f: String) -> U32:
  fam_scan.go(List.length(&2, D.AEnt, P.families()), sup, f, P.families(), 0)

def Dev.fence(d: P.Dev) -> U32:
  match d:
    case P.Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: fence

def Dev.nres(d: P.Dev) -> U32:
  match d:
    case P.Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: nres

def Dev.arch(d: P.Dev) -> String:
  match d:
    case P.Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: arch

def selreg.go(n: Nat, ss: List<&2, String>, +i: U32, t: P.Tr) -> P.Tr:
  match n:
    case 0n: t
    case 1n+m:
      match ss:
        case Nil{}: t
        case s <> t2: selreg.go(m, t2, U32.add(i, 1),
                                P.Tr.emit(37, P.sel_ix(s), i, t))

def selreg(t: P.Tr) -> P.Tr:
  selreg.go(List.length(&2, String, selectors()), selectors(),
           U32.add(4, 1), t)

def mtl_poll(d: P.Dev) -> P.Tr:
  P.Tr.emit(P.CALL_MSGSEND, 17, 0, P.Dev.tr(d))

def slot_at(base: U32, first: U32) -> U32:
  U32.add(base, U32.mul(4, first))

def Run.t(+r: P.Run) -> P.Tr:
  match r:
    case P.Run{first, count, last, n, np, zero, cbuf, val, t}: t

def run.cmdbuf(d: P.Dev, r: P.Run) -> P.Run:
  match r:
    case P.Run{first, count, last, n, np, zero, cbuf, val, +t}:
      P.Run{first, count, last, n, np, zero, P.Tr.here(t), val,
           P.Tr.emit(P.CALL_MSGSEND, 5, 0, t)}

def run.encoder(d: P.Dev, r: P.Run) -> P.Run:
  match r:
    case P.Run{first, count, last, n, np, zero, cbuf, val, +t}:
      P.Run{first, count, last, n, np, zero, cbuf, val,
           P.Tr.emit(P.CALL_MSGSEND, 6, 0, t)}

def run.waitfence(d: P.Dev, r: P.Run) -> P.Run:
  match r:
    case P.Run{first, count, last, n, np, zero, cbuf, val, +t}:
      P.Run{first, count, last, n, np, zero, cbuf, val,
           P.Tr.emit(P.CALL_MSGSEND, 7, Dev.fence(d), t)}

def run.use_resources(d: P.Dev, r: P.Run) -> P.Run:
  match r:
    case P.Run{first, count, last, n, np, zero, cbuf, val, +t}:
      P.Run{first, count, last, n, np, zero, cbuf, val,
           P.Tr.emit(P.CALL_MSGSEND, 12, Dev.nres(d), t)}

def run.use_resources.at(nores: Bool, d: P.Dev, r: P.Run) -> P.Run:
  match nores:
    case True{}: run.use_resources(d, r)
    case False{}: r

def run.pipeline.go(nat: Nat, +i: U32, d: P.Dev, r: P.Run) -> P.Run:
  match nat:
    case 0n: r
    case 1n+p:
      match r:
        case P.Run{first, count, last, +n, np, zero, cbuf, val, +t}:
          run.pipeline.go(p, U32.add(i, 1), d,
                          P.Run{first, count, last, n, np, zero, cbuf, val,
                               P.Tr.emit(P.CALL_MSGSEND, 15,
                                       U32.add(U32.add(n, 1), i), t)})

def run.pipeline(+r: P.Run, d: P.Dev) -> P.Run:
  match r:
    case P.Run{_first, _count, _last, _n, np, _zero, _cbuf, _val, _t}:
      run.pipeline.go(U32.to_nat(np), 0, d, r)

def run.pipeline.at(a9: Bool, d: P.Dev, r: P.Run) -> P.Run:
  match a9:
    case True{}: run.pipeline(r, d)
    case False{}: r

def run.dispatch(d: P.Dev, r: P.Run) -> P.Run:
  match r:
    case P.Run{first, count, last, n, np, +zero, cbuf, val, +t}:
      P.Run{first, count, last, n, np, zero, cbuf, val,
           P.Tr.emit(P.CALL_MSGSEND, 16, zero, t)}

def run.dispatch.at(a9: Bool, d: P.Dev, r: P.Run) -> P.Run:
  match a9:
    case True{}: run.dispatch(d, r)
    case False{}: r

def run.execute(d: P.Dev, r: P.Run) -> P.Run:
  match r:
    case P.Run{first, +count, last, n, np, zero, cbuf, val, +t}:
      P.Run{first, count, last, n, np, zero, cbuf, val,
           P.Tr.emit(P.CALL_MSGSEND, 13, count, t)}

def run.updatefence(d: P.Dev, r: P.Run) -> P.Run:
  match r:
    case P.Run{first, count, last, n, np, zero, +cbuf, val, +t}:
      P.Run{first, count, last, n, np, zero, cbuf, val,
           P.Tr.emit(P.CALL_MSGSEND, 8, Dev.fence(d), t)}

def run.endencoding(d: P.Dev, r: P.Run) -> P.Run:
  match r:
    case P.Run{first, count, last, n, np, +zero, cbuf, val, +t}:
      P.Run{first, count, last, n, np, zero, cbuf, val,
           P.Tr.emit(P.CALL_MSGSEND, 10, 0, t)}

def run.slot0(d: P.Dev, r: P.Run) -> P.Run:
  match r:
    case P.Run{+first, count, last, n, np, zero, cbuf, val, +t}:
      P.Run{first, count, last, n, np, zero, cbuf, val,
           P.Tr.emit(P.CALL_STORE, slot_at(7, first), 0, t)}

def run.slot1(d: P.Dev, r: P.Run) -> P.Run:
  match r:
    case P.Run{+first, count, last, n, np, zero, +cbuf, val, +t}:
      P.Run{first, count, last, n, np, zero, cbuf, val,
           P.Tr.emit(P.CALL_STORE, slot_at(5, first), cbuf, t)}

def run.stamps.at(stamps: Bool, +d: P.Dev, +r: P.Run) -> P.Run:
  match stamps:
    case True{}: run.slot1(d, run.slot0(d, r))
    case False{}: r

def run.signal(d: P.Dev, r: P.Run) -> P.Run:
  match r:
    case P.Run{first, count, last, n, np, zero, cbuf, +val, +t}:
      P.Run{first, count, last, n, np, zero, cbuf, val,
           P.Tr.emit(P.CALL_MSGSEND, 9, val, t)}

def run.signal.at(last: Bool, d: P.Dev, +r: P.Run) -> P.Run:
  match last:
    case True{}: run.signal(d, r)
    case False{}: r

def run.commit(d: P.Dev, r: P.Run) -> P.Run:
  match r:
    case P.Run{first, count, last, n, np, zero, cbuf, val, +t}:
      P.Run{first, count, last, n, np, zero, cbuf, val,
           P.Tr.emit(P.CALL_MSGSEND, 11, 0, t)}

def run.at(+d: P.Dev, +r: P.Run, nores: Bool, +a9: Bool, stamps: Bool) -> P.Tr:
  match r:
    case P.Run{_first, _count, last, _n, _np, _zero, _cbuf, _val, _t}:
      a1 = run.cmdbuf(d, r)
      a2 = run.encoder(d, a1)
      a3 = run.waitfence(d, a2)
      a4 = run.use_resources.at(nores, d, a3)
      a5 = run.pipeline.at(a9, d, a4)
      a6 = run.dispatch.at(a9, d, a5)
      a7 = run.execute(d, a6)
      a8 = run.updatefence(d, a7)
      a9b = run.endencoding(d, a8)
      b1 = run.stamps.at(stamps, d, a9b)
      b2 = run.signal.at(last, d, b1)
      Run.t(run.commit(d, b2))

def q.submit.sizes.go(nat: Nat, +i: U32, ss: List<&2, P.Sz>, t: P.Tr) -> P.Tr:
  match nat:
    case 0n: t
    case 1n+m:
      match ss:
        case Nil{}: t
        case P.Sz{ci, at} <> t2:
          q.submit.sizes.go(m, U32.add(i, 1), t2,
                            P.Tr.emit(P.CALL_MSGSEND, 14, at, t))

def Run.of.t(n: U32, np: U32, zero: U32, val: U32, first: U32, count: U32,
             last: Bool, t: P.Tr) -> P.Run:
  P.Run{first, count, last, n, np, zero, 0, val, t}

def q.submit.nostamps(+d: P.Dev, +n: U32, np: U32, zero: U32, val: U32,
                       nores: Bool, a9: Bool, t: P.Tr) -> P.Tr:
  run.at(d, Run.of.t(n, np, zero, val, 0, n, True{}, t), nores, a9, False{})

def q.submit.runs2(+d: P.Dev, +n: U32, +np: U32, +zero: U32, +val: U32, +nores: Bool,
                   +a9: Bool, +t: P.Tr) -> P.Tr:
  a1 = run.at(d, Run.of.t(n, np, zero, val, 0, 1, False{}, t), nores, a9, True{})
  run.at(d, Run.of.t(n, np, zero, val, U32.sub(n, 1), 1, True{}, a1), nores, a9, True{})

def q.submit.runs1(+d: P.Dev, +n: U32, +np: U32, +zero: U32, +val: U32, nores: Bool,
                   a9: Bool, t: P.Tr) -> P.Tr:
  run.at(d, Run.of.t(n, np, zero, val, 0, 1, True{}, t), nores, a9, True{})

def q.submit.at(nostamps: Bool, many: Bool, +d: P.Dev, +n: U32, +np: U32, +zero: U32,
                +val: U32, +nores: Bool, +a9: Bool, +t: P.Tr) -> P.Tr:
  Bool.pick(P.Tr, nostamps, q.submit.nostamps(d, n, np, zero, val, nores, a9, t),
            Bool.pick(P.Tr, many, q.submit.runs2(d, n, np, zero, val, nores, a9, t),
                      q.submit.runs1(d, n, np, zero, val, nores, a9, t)))

def dev.pipeline(+lib_ok: Bool, pipe_ok: Bool, t: P.Tr) -> P.Tr:
  P.Tr.refuse(P.Tr.emit(21, P.sel_ix("newComputePipelineStateWithDescriptor_options_reflection_error"), 0, (P.Tr.emit(20, P.sel_ix("setSupportIndirectCommandBuffers"), 0, P.Tr.emit(19, P.sel_ix("setComputeFunction"), 0, P.Tr.emit(18, P.sel_ix("newFunctionWithName"), 0, P.Tr.emit(P.CALL_MSGSEND, P.sel_ix("stringWithUTF8String:"), 0, (P.cnew((P.Tr.refuse(P.Tr.emit(17, P.sel_ix("newLibraryWithData_error"), 0, t), lib_ok)))))))))), pipe_ok)

def icb_desc(t: P.Tr) -> P.Tr: P.cnew(t)

def icb_cmdtype(t: P.Tr) -> P.Tr:
  P.Tr.emit(23, P.sel_ix("setCommandTypes"), 32, t)

def icb_binds1(t: P.Tr) -> P.Tr:
  P.Tr.emit(24, P.sel_ix("setMaxKernelBufferBindCount"), 1, t)

def icb_max(+n: U32) -> U32: Bool.pick(U32, U32.is_zero(n), 1, n)

def icb_new(+n: U32, t: P.Tr) -> P.Tr:
  P.Tr.emit(25, P.sel_ix("newIndirectCommandBufferWithDescriptor_maxCommandCount_options"),
          icb_max(n), t)

def icb_ok(ok: Bool, t: P.Tr) -> P.Tr: P.Tr.refuse(t, ok)

def icb_cmd.go(nat: Nat, +i: U32, +n: U32, t: P.Tr) -> P.Tr:
  match nat:
    case 0n: t
    case 1n+m:
      icb_cmd.go(m, U32.add(i, 1), n,
                 P.Tr.emit(13, P.sel_ix("retain"), i,
                         P.Tr.emit(26, P.sel_ix("indirectComputeCommandAtIndex"), i, t)))

def icb_cmds(+n: U32, t: P.Tr) -> P.Tr:
  icb_cmd.go(U32.to_nat(n), 0, n, t)

def icb_cmd.setup(off: U32, +lib_ok: Bool, +pipe_ok: Bool, lo: Bool, t: P.Tr) -> P.Tr:
  a1 = dev.pipeline(True{}, True{}, (t))
  a2 = P.Tr.refuse(a1, lo)
  a3 = P.Tr.emit(CALL_SETKBUF, P.sel_ix("setKernelBuffer_offset_atIndex"), off, a2)
  a4 = P.Tr.emit(29, P.sel_ix("concurrentDispatchThreadgroups_threadsPerThreadgroup"), 0, a3)
  P.Tr.emit(30, P.sel_ix("setBarrier"), 0, (a4))

def icb_store(header: U32, +n: U32, np: U32, t: P.Tr) -> P.Tr:
  P.Tr.emit(P.CALL_STORE, U32.div((header), 8), U32.add(1, U32.add(n, np)), t)

def icb_setup.go(nat: Nat, cs: List<&2, P.Cmd>, +lib_ok: Bool, +pipe_ok: Bool,
                 +lo: Bool, t: P.Tr) -> P.Tr:
  match nat:
    case 0n: t
    case 1n+m:
      match cs:
        case Nil{}: t
        case P.Cmd{lib, name, dims, off, sym} <> t2:
          icb_setup.go(m, t2, lib_ok, pipe_ok, lo,
                       icb_cmd.setup(off, lib_ok, pipe_ok, lo, t))

def icb_setup(+q: P.Q, lib_ok: Bool, pipe_ok: Bool, lo: Bool, t: P.Tr) -> P.Tr:
  icb_setup.go(List.length(&2, P.Cmd, P.Q.cmds(q)), P.Q.cmds(q), lib_ok, pipe_ok, lo, t)

def MTL_DEV() -> U32: 7

def alloc_ext(t: P.Tr) -> P.Tr: P.Tr.emit(P.CALL_MSGSEND, P.sel_ix("newBufferWithLength_options"), 0, t)

def alloc_size(size: U32, t: P.Tr) -> P.Tr:
  P.Tr.emit(9, P.sel_ix("newBufferWithLength_options"), size, t)

def alloc_addr(t: P.Tr) -> P.Tr: P.Tr.emit(10, P.sel_ix("gpuAddress"), 0, t)

def alloc_contents(t: P.Tr) -> P.Tr: P.Tr.emit(11, P.sel_ix("contents"), 0, t)

def alloc_ok(ok: Bool, t: P.Tr) -> P.Tr: P.Tr.refuse(t, ok)

def sync_count(+size: U32) -> U32:
  Bool.pick(U32, U32.is_lt(size, 5), 0,
            P.ceildiv(U32.sub(size, 5), 4))

def sync_range.go(nat: Nat, +at: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match nat:
    case 0n: acc
    case 1n+m: sync_range.go(m, U32.add(at, 4),
                             List.append(&2, U32, acc, [at]))

def sync_starts(size: U32) -> List<&2, U32>:
  sync_range.go(U32.to_nat(sync_count(size)), 5, Nil{})

def sync_end_slot(+start: U32) -> U32: U32.add(start, 2)

def sync_times(+start: U32, +t: P.Tr) -> P.Tr:
  P.Tr.emit(P.CALL_MSGSEND, P.sel_ix("GPUEndTime"), sync_end_slot(start),
          P.Tr.emit(P.CALL_MSGSEND, P.sel_ix("GPUStartTime"), start, t))

def sync.one(start: U32, filled: Bool, +t: P.Tr) -> P.Tr:
  Bool.pick(P.Tr, filled, t, sync_times(start, P.Tr.emit(32, P.sel_ix("waitUntilCompleted"), 0, (t))))

def dev.sync.go(nat: Nat, xs: List<&2, U32>, +filled: Bool, +t: P.Tr) -> P.Tr:
  match nat:
    case 0n: t
    case 1n+m:
      match xs:
        case Nil{}: t
        case x <> t2: dev.sync.go(m, t2, filled, sync.one(x, filled, t))

def pool_pop(+t: P.Tr) -> P.Tr: P.Tr.emit(33, P.PLACEHOLDER_IX(), 0, t)

def pool_push(+t: P.Tr) -> P.Tr: P.Tr.emit(34, P.PLACEHOLDER_IX(), 0, t)
