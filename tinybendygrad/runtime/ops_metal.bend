
# DOES it compose with cstyle.bend? YES: `cstyle.py:398-403` gives a Metal kernel
import Base
import ../helpers.bend as H
import ../device.bend as D
import ../LAWS/spec.bend as S

# ops_metal.py:15. "there aren't any docs or symbols" -- the port says so too.
# ops_metal.py:200, `newCommandQueueWithMaxCommandBufferCount(1024)`.
# :143, `useResources:count:usage:`'s last argument. MTLResourceUsageRead|Write.
# `autogen/metal.py:46`, `MTLResourceStorageModeShared := 0`. It is a bit in
# :147 `UOp.range(len(pipes))` and :166-168's `run` arities.
# :112, `off = round_up(self.nbytes, 256)`. The argument block's alignment.
def sel_table() -> List<&2, D.AEnt>:
  [D.AEnt{0, "queue"}, D.AEnt{1, "event"}, D.AEnt{2, "fence"},
   D.AEnt{3, "resources"}, D.AEnt{4, "count"},
   # SELECTORS, :86. Thirteen, in the source's order and not sorted.
   D.AEnt{5, "commandBuffer"}, D.AEnt{6, "computeCommandEncoder"},
   D.AEnt{7, "waitForFence:"}, D.AEnt{8, "updateFence:"},
   D.AEnt{9, "encodeSignalEvent:value:"}, D.AEnt{10, "endEncoding"},
   D.AEnt{11, "commit"}, D.AEnt{12, "useResources:count:usage:"},
   D.AEnt{13, "executeCommandsInBuffer:withRange:"},
   D.AEnt{14, "concurrentDispatchThreadgroups:threadsPerThreadgroup:"},
   D.AEnt{15, "setComputePipelineState:"},
   D.AEnt{16, "dispatchThreadgroups:threadsPerThreadgroup:"},
   D.AEnt{17, "signaledValue"},
   D.AEnt{18, "newCommandQueueWithMaxCommandBufferCount"},
   D.AEnt{19, "newResidencySetWithDescriptor_error"},
   D.AEnt{20, "addResidencySet"},
   D.AEnt{21, "newSharedEvent"},
   D.AEnt{22, "newFence"},
   D.AEnt{23, "supportsFamily"},
   D.AEnt{24, "newBufferWithLength_options"},
   D.AEnt{25, "gpuAddress"},
   D.AEnt{26, "contents"},
   D.AEnt{27, "retain"},
   D.AEnt{28, "release"},
   D.AEnt{29, "addAllocation:"},
   D.AEnt{30, "removeAllocation:"},
   D.AEnt{31, "newLibraryWithData_error"},
   D.AEnt{32, "newFunctionWithName"},
   D.AEnt{33, "setComputeFunction"},
   D.AEnt{34, "setSupportIndirectCommandBuffers"},
   D.AEnt{35, "newComputePipelineStateWithDescriptor_options_reflection_error"},
   D.AEnt{36, "maxTotalThreadsPerThreadgroup"},
   D.AEnt{37, "setCommandTypes"},
   D.AEnt{38, "setMaxKernelBufferBindCount"},
   D.AEnt{39, "newIndirectCommandBufferWithDescriptor_maxCommandCount_options"},
   D.AEnt{40, "indirectComputeCommandAtIndex"},
   D.AEnt{41, "setComputePipelineState"},
   D.AEnt{42, "setKernelBuffer_offset_atIndex"},
   D.AEnt{43, "concurrentDispatchThreadgroups_threadsPerThreadgroup"},
   D.AEnt{44, "setBarrier"},
   D.AEnt{45, "waitUntilCompleted"},
   D.AEnt{46, "waitUntilSignaledValue:timeoutMS:"},
   D.AEnt{47, "GPUStartTime"},
   D.AEnt{48, "GPUEndTime"},
   D.AEnt{49, "new"},
   D.AEnt{50, "stringWithUTF8String:"},
   D.AEnt{51, "localizedDescription"}]

# ops_metal.py:86, `SELECTORS`. Thirteen. `:89 MSGSEND` binds `objc_msgSend` by

def sel_ix.go(n: Nat, +s: String, es: List<&2, D.AEnt>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match es:
        case Nil{}: got
        case D.AEnt{ix, nm} <> t:
          sel_ix.go(m, s, t, U32.add(at, 1), Bool.pick(U32, (String.eq(nm, s)), (at), (got)))

def sel_ix(+s: String) -> U32:
  sel_ix.go(List.length(&2, D.AEnt, sel_table()), s, sel_table(), 0, 0)

def PLACEHOLDER_IX() -> U32: 0

def CALL_RELEASE() -> U32: 12
def CALL_MSGSEND() -> U32: 35
def CALL_STORE() -> U32: 36

# THE TYPES.
type Call is Data:
  Call{k: U32, sel: U32, arg: U32}

def Call.k(c: Call) -> U32:
  match c:
    case Call{k, sel, arg}: k


def Call.arg(c: Call) -> U32:
  match c:
    case Call{k, sel, arg}: arg

type Tr is Data:
  Tr{calls: List<&2, Call>, next: U32, refused: Bool}

def Tr.of() -> Tr: Tr{Nil{}, 1, False{}}

def Tr.calls(+t: Tr) -> List<&2, Call>:
  match t:
    case Tr{calls, next, refused}: calls

def Tr.next(+t: Tr) -> U32:
  match t:
    case Tr{calls, next, refused}: next

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, refused}: refused

def Tr.here(t: Tr) -> U32:
  match t:
    case Tr{calls, next, refused}: next

def Tr.emit.go(+refused: Bool, k: U32, sel: U32, arg: U32,
               +calls: List<&2, Call>, +next: U32) -> Tr:
  Tr{Bool.pick(List<&2, Call>, refused, calls,
               List.append(&2, Call, calls, [Call{k, sel, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), refused}

def Tr.emit(k: U32, sel: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused}: Tr.emit.go(refused, k, sel, arg, calls, next)

def Tr.refuse(t: Tr, ok: Bool) -> Tr:
  match t:
    case Tr{calls, next, refused}: Tr{calls, next, Bool.or(refused, Bool.not(ok))}

# READING THE TRACE.






def Tr.sels.go(n: Nat, +k: U32, cs: List<&2, Call>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{kk, ss, aa} <> t:
          Tr.sels.go(m, k, t,
                     Bool.pick(List<&2, U32>, U32.is_eq(kk, k),
                               List.append(&2, U32, acc, [ss]), acc))

def Tr.count_s.go(n: Nat, +s: U32, cs: List<&2, Call>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match cs:
        case Nil{}: got
        case Call{kk, ss, aa} <> t:
          Tr.count_s.go(m, s, t, U32.add(got, Bool.to_u32(U32.is_eq(ss, s))))

def Tr.count_s(s: U32, +cs: List<&2, Call>) -> U32:
  Tr.count_s.go(List.length(&2, Call, cs), s, cs, 0)

def Tr.sels(k: U32, +cs: List<&2, Call>) -> List<&2, U32>:
  Tr.sels.go(List.length(&2, Call, cs), k, cs, Nil{})





def str_eq.go(a: List<&2, String>, b: List<&2, String>, bad: Bool) -> Bool:
  match a:
    case Nil{}: Bool.not(bad)
    case x <> t:
      match b:
        case Nil{}: False{}
        case y <> u: str_eq.go(t, u, Bool.or(bad, Bool.not(String.eq(x, y))))



# TODO(p3) runtime/ops_metal.py:26  -- `localizedDescription` -> RuntimeError.
def metal_version.at(g26: Bool, g14: Bool, g13: Bool) -> String:
  Bool.pick(String, g26, "metal4.0",
            Bool.pick(String, g14, "metal3.1",
                      Bool.pick(String, g13, "metal3.0", "macos-metal2.0")))




def MTLB_MAGIC() -> U32: 1112298573
def ENDT_MAGIC() -> U32: 1413762629


def CACHEKEY() -> String: "compile_metal_direct"


# TODO(p3) runtime/ops_metal.py:68  -- the block ABI, `byref(callback, -0x10)`.

def ccompile.ok(head: U32, tail: U32, t: Tr) -> Tr:
  Tr.refuse(t, Bool.and(U32.is_eq(head, MTLB_MAGIC()), U32.is_eq(tail, ENDT_MAGIC())))

def ccompile.slice.at(ok: Bool, lead: U32, tail: U32, t: Tr) -> Tr:
  match ok:
    case True{}: ccompile.ok(lead, tail, t)
    case False{}: Tr.refuse(t, False{})

def cnew(t: Tr) -> Tr: Tr.emit(CALL_MSGSEND, sel_ix("new"), 0, t)

# ops_metal.py:103-168 -- MetalQueue. Five accumulators at :107, the argument
type Row is Data:
  Row{off: U32, k: U32}

type Cmd is Data:
  Cmd{lib: U32, name: String, dims: List<&2, U32>, off: U32, sym: U32}

type Sz is Data:
  Sz{ci: U32, at: U32}

type Seen is Data:
  Seen{got: U32, hit: Bool}

def Seen.got(s: Seen) -> U32:
  match s:
    case Seen{got, hit}: got

def Seen.hit(s: Seen) -> Bool:
  match s:
    case Seen{got, hit}: hit

type Q is Data:
  Q{rows: List<&2, Row>, cmds: List<&2, Cmd>, sizes: List<&2, Sz>, stamps: U32,
     nbytes: U32, npipes: U32, t: Tr}

def Q.of() -> Q: Q{Nil{}, Nil{}, Nil{}, 0, 0, 0, Tr.of()}

def Q.rows(+q: Q) -> List<&2, Row>:
  match q:
    case Q{rows, cmds, sizes, stamps, nbytes, npipes, t}: rows

def Q.cmds(+q: Q) -> List<&2, Cmd>:
  match q:
    case Q{rows, cmds, sizes, stamps, nbytes, npipes, t}: cmds

def Q.sizes(+q: Q) -> List<&2, Sz>:
  match q:
    case Q{rows, cmds, sizes, stamps, nbytes, npipes, t}: sizes

def Q.stamps(q: Q) -> U32:
  match q:
    case Q{rows, cmds, sizes, stamps, nbytes, npipes, t}: stamps

def Q.nbytes(q: Q) -> U32:
  match q:
    case Q{rows, cmds, sizes, stamps, nbytes, npipes, t}: nbytes

def Q.npipes(q: Q) -> U32:
  match q:
    case Q{rows, cmds, sizes, stamps, nbytes, npipes, t}: npipes

def Q.t(q: Q) -> Tr:
  match q:
    case Q{rows, cmds, sizes, stamps, nbytes, npipes, t}: t

def Q.ncmds(q: Q) -> U32: U32.from_nat(List.length(&2, Cmd, Q.cmds(q)))


# device.py:364 could disagree with the first silently, and there would be no

def q.items.bufs(n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: q.items.bufs(m, List.append(&2, U32, acc, [8]))

def q.items(nbufs: Nat, +vars: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, q.items.bufs(nbufs, Nil{}), vars)

def q.layout.go(n: Nat, +at: U32, ss: List<&2, U32>, items: List<&2, U32>,
                acc: List<&2, Row>) -> List<&2, Row>:
  match n:
    case 0n: acc
    case 1n+m:
      match ss:
        case Nil{}: acc
        case s <> t:
          match items:
            case Nil{}: acc
            case k <> tk: q.layout.go(m, at, t, tk, List.append(&2, Row, acc, [Row{U32.add(at, s), k}]))

def q.layout(at: U32, +items: List<&2, U32>) -> List<&2, Row>:
  q.layout.go(List.length(&2, U32, items), at, D.iter_sig(items), items, Nil{})

def q.end.go(n: Nat, at: U32, rs: List<&2, Row>, +acc: U32) -> U32:
  match n:
    case 0n: Bool.pick(U32, U32.is_zero(acc), U32.add(at, 8), acc)
    case 1n+m:
      match rs:
        case Nil{}: Bool.pick(U32, U32.is_zero(acc), U32.add(at, 8), acc)
        case Row{+off, +k} <> t:
          q.end.go(m, at, t, Bool.pick(U32, U32.is_gt(U32.add(off, k), acc), U32.add(off, k), acc))

def q.end(at: U32, +rs: List<&2, Row>) -> U32:
  q.end.go(List.length(&2, Row, rs), at, rs, 0)


def q.exec.off(nbytes: U32) -> U32: D.round_up(nbytes, 256)

def q.exec.rows(q: Q, +at: U32, +items: List<&2, U32>) -> Q:
  match q:
    case Q{+rows, cmds, sizes, stamps, nbytes, npipes, t}:
      Q{List.append(&2, Row, rows, q.layout(at, items)), cmds, sizes, stamps,
         q.end(at, q.layout(at, items)), npipes, t}

def q.any_sym(m: U32) -> Bool: U32.is_ne(m, 0)

def q.sym_at(m: U32, i: U32) -> Bool: U32.is_eq(U32.and(U32.shrn(m, U32.to_nat(i)), 1), 1)

def q.dims.go(n: Nat, +m: U32, ds: List<&2, U32>, +i: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p:
      match ds:
        case Nil{}: acc
        case d <> t: q.dims.go(p, m, t, U32.add(i, 1), List.append(&2, U32, acc, [Bool.pick(U32, q.sym_at((m), (i)), 1, (d))]))

def q.dims(m: U32, +ds: List<&2, U32>) -> List<&2, U32>:
  q.dims.go(List.length(&2, U32, ds), m, ds, 0, Nil{})

def q.exec.at(nbytes: U32) -> U32: D.round_up(nbytes, 8)

def q.exec.sizes.on(ci: U32, q: Q, +at: U32) -> Q:
  match q:
    case Q{rows, cmds, sizes, stamps, nbytes, npipes, t}:
      Q{List.append(&2, Row, rows, q.layout(at, [8, 8, 8, 8, 8, 8])), cmds,
         List.append(&2, Sz, sizes, [Sz{ci, at}]), stamps,
         U32.add(at, 48), npipes, t}

def q.exec.sizes.at(sym: Bool, ci: U32, +q: Q) -> Q:
  match sym:
    case True{}: q.exec.sizes.on(ci, q, q.exec.at(Q.nbytes(q)))
    case False{}: q

def q.pipe_of.go(n: Nat, +lib: U32, +nm: String, cs: List<&2, Cmd>, +at: U32, +s: Seen) -> Seen:
  match n:
    case 0n: s
    case 1n+m:
      match cs:
        case Nil{}: s
        case Cmd{+l2, +n2, ds, of, sy} <> t:
          q.pipe_of.go(m, lib, nm, t, U32.add(at, 1),
                       Bool.pick(Seen, Seen.hit(s), s, Bool.pick(Seen, (Bool.and(U32.is_eq(l2, lib), String.eq(n2, nm))), Seen{at, True{}}, s)))

def q.pipe_of(lib: U32, nm: String, +cs: List<&2, Cmd>) -> Seen:
  q.pipe_of.go(List.length(&2, Cmd, cs), lib, nm, cs, 0, Seen{0, False{}})

def q.exec.cmd.on(q: Q, s: Seen, lib: U32, nm: String, ds: List<&2, U32>,
                  off: U32, mask: U32) -> Q:
  match q:
    case Q{rows, cmds, +sizes, stamps, nbytes, npipes, t}:
      Q{rows,
         List.append(&2, Cmd, cmds, [Cmd{lib, nm, ds, off,
           Bool.pick(U32, q.any_sym(mask), U32.add(U32.from_nat(List.length(&2, Sz, sizes)), 1), 0)}]),
         sizes, stamps, nbytes,
         U32.add(npipes, Bool.to_u32(Bool.not(Seen.hit(s)))), t}

def q.exec.cmd(+q: Q, +lib: U32, +nm: String, ds: List<&2, U32>, off: U32, mask: U32) -> Q:
  q.exec.cmd.on(q, q.pipe_of(lib, nm, Q.cmds(q)), lib, nm, ds, off, mask)

# ops_metal.py:112-120 -- everything that happens BEFORE the command is
def q.exec.pre(+q: Q, nbufs: Nat, vars: List<&2, U32>, +mask: U32) -> Q:
  q.exec.sizes.at(q.any_sym(mask), Q.ncmds(q),
                  q.exec.rows(q, q.exec.off(Q.nbytes(q)), q.items(nbufs, vars)))

# ops_metal.py:213-215 -- `check_family` and the arch string. THE TABLE IS THE

def families() -> List<&2, D.AEnt>:
  [D.AEnt{1001, "MTLGPUFamilyApple1"}, D.AEnt{1002, "MTLGPUFamilyApple2"},
   D.AEnt{1003, "MTLGPUFamilyApple3"}, D.AEnt{1004, "MTLGPUFamilyApple4"},
   D.AEnt{1005, "MTLGPUFamilyApple5"}, D.AEnt{1006, "MTLGPUFamilyApple6"},
   D.AEnt{1007, "MTLGPUFamilyApple7"}, D.AEnt{1008, "MTLGPUFamilyApple8"},
   D.AEnt{1009, "MTLGPUFamilyApple9"}, D.AEnt{1010, "MTLGPUFamilyApple10"},
   D.AEnt{2001, "MTLGPUFamilyMac1"}, D.AEnt{2002, "MTLGPUFamilyMac2"},
   D.AEnt{3001, "MTLGPUFamilyCommon1"}, D.AEnt{3002, "MTLGPUFamilyCommon2"},
   D.AEnt{3003, "MTLGPUFamilyCommon3"},
   D.AEnt{4001, "MTLGPUFamilyMacCatalyst1"}, D.AEnt{4002, "MTLGPUFamilyMacCatalyst2"},
   D.AEnt{5001, "MTLGPUFamilyMetal3"}, D.AEnt{5002, "MTLGPUFamilyMetal4"}]



#     what cstyle.py:363 parses with `target.arch[5:]` for the tensor cores.
def fam_nm.go(n: Nat, +id: U32, es: List<&2, D.AEnt>, got: String) -> String:
  match n:
    case 0n: got
    case 1n+m:
      match es:
        case Nil{}: got
        case D.AEnt{ix, nm} <> t:
          fam_nm.go(m, id, t, Bool.pick(String, U32.is_eq(ix, id), nm, got))

def fam_nm(id: U32) -> String:
  fam_nm.go(List.length(&2, D.AEnt, families()), id, families(), "")

def arch_of(fam: U32) -> String: String.drop(fam_nm(fam), 12n)

def dev.arch.apple(mac: U32, +apple: U32) -> U32:
  Bool.pick(U32, U32.is_eq(apple, 0), mac, apple)

# ops_metal.py:187-220 -- MetalDevice, the twelve statements of `__init__` in

type Dev is Data:
  Dev{sysdev: U32, queue: U32, resid: U32, event: U32, fence: U32,
      res: List<&2, U32>, nres: U32, arch: String, fam: U32, nics: U32,
      nslot: U32, sels_made: Bool, t: Tr}

def Dev.of() -> Dev:
  Dev{0, 0, 0, 0, 0, Nil{}, 0, "", 0, 0, 0, False{}, Tr.of()}

def Dev.at(d: Dev, t: Tr) -> Dev:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, _}:
      Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}

def Dev.tr(d: Dev) -> Tr:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: t

def Dev.queue(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: queue

def Dev.resid(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: resid


def Dev.res(d: Dev) -> List<&2, U32>:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: res



def Dev.fam(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: fam

def Dev.nics(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: nics

def Dev.sels_made(d: Dev) -> Bool:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: sels_made

def dev.has_res(resid: U32) -> Bool: U32.is_ne(resid, 0)

def Dev.resid_ok(d: Dev) -> Bool: dev.has_res(Dev.resid(d))

def dev.sysdevice(t: Tr) -> Tr: Tr.emit(2, PLACEHOLDER_IX(), 0, t)

def dev.queue(t: Tr) -> Tr:
  Tr.emit(3, sel_ix("newCommandQueueWithMaxCommandBufferCount"), 1024, t)

def dev.queue_ok(ok: Bool, +d: Dev) -> Dev: Dev.at(d, Tr.refuse(Dev.tr(d), ok))

def dev.residency(has: Bool, d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, +t}:
      +a2 = Tr.emit(4, sel_ix("newResidencySetWithDescriptor_error"), 0,
                   cnew(t))
      Dev{sysdev, queue, Bool.pick(U32, has, Tr.here(a2), 0), event, fence, res,
           nres, arch, fam, nics, nslot, sels_made, a2}

# :206, `if self.residency.value is not None: self.queue.addResidencySet(self.residency)`.
def dev.add_residency(d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}:
      Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made,
          Tr.emit(5, sel_ix("addResidencySet"), 0, t)}

def dev.add_residency.at(has: Bool, +d: Dev) -> Dev:
  match has:
    case True{}: dev.add_residency(d)
    case False{}: d

def dev.handles(d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, +t}:
      +a1 = Tr.emit(6, sel_ix("newSharedEvent"), 0, t)
      +a2 = Tr.emit(7, sel_ix("newFence"), 0, a1)
      Dev{sysdev, queue, resid, Tr.here(a1), Tr.here(a2), res, nres, arch, fam,
           nics, nslot, sels_made, a2}

def dev.family(+fam: U32, d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, +f0, nics, nslot, sels_made, +t}:
      Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made,
          Tr.emit(8, sel_ix("supportsFamily"), fam, t)}

# :215, `arch = enum_MTLGPUFamily[check_family("Apple") or check_family("Mac")][12:]`.
def dev.arch(a: U32, m: U32, +d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}:
      Dev{sysdev, queue, resid, event, fence, res, nres, arch_of(dev.arch.apple(m, a)), fam,
           nics, nslot, sels_made, t}

type Made is Data:
  Made{ar: D.Bar, ix: U32, t: Tr}

def Made.ar(+m: Made) -> D.Bar:
  match m:
    case Made{ar, ix, t}: ar

def Made.ix(+m: Made) -> U32:
  match m:
    case Made{ar, ix, t}: ix

def Made.t(+m: Made) -> Tr:
  match m:
    case Made{ar, ix, t}: t

def Made.nbytes(+m: Made) -> U32: D.nbytes(Made.ar(m), Made.ix(m))
# `Buffer(self.host, n, dt, ...)` in device.bend's own terms: the node is built
def made.of(ar: D.Bar, dev: U32, size: U32, dt: S.Dt, addr: U32, sp: D.Bspec, t: Tr) -> Made:
  +f = D.bnew(ar, D.Bn{0, dev, size, dt, 0, 0, False{}, addr, sp})
  Made{D.BFound.ar(f), D.BFound.i(f), t}

def made.at(m: Made, t: Tr) -> Made:
  match m:
    case Made{ar, ix, _}: Made{ar, ix, t}

# `*[objc.getsel(s.encode()).value for s in SELECTORS]` -- THIRTEEN


def dev.mark_resident.rs(mtl: U32, +add: Bool, t: Tr) -> Tr:
  a1 = Tr.emit(Bool.pick(U32, add, 14, 15),
               sel_ix(Bool.pick(String, add, "addAllocation:", "removeAllocation:")), mtl, t)
  Tr.emit(16, sel_ix("commit"), 0, a1)

def dev.mark_resident.rewrite(+nres: U32, t: Tr) -> Tr:
  Tr.emit(CALL_STORE, 4, nres, Tr.emit(CALL_STORE, 3, nres, t))

def dev.mark_resident.tab.at(made: Bool, nres: U32, t: Tr) -> Tr:
  match made:
    case True{}: dev.mark_resident.rewrite(nres, t)
    case False{}: t

def dev.mark_resident(+mtl: U32, +add: Bool, d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, +resid, event, fence, +res, +nres, arch, fam, nics, nslot, +sels_made, +t}:
      +n2 = Bool.pick(U32, (dev.has_res(resid)), nres, Bool.pick(U32, add, U32.add(nres, 1), U32.sub(nres, 1)))
      Dev{sysdev, queue, resid, event, fence,
          Bool.pick(List<&2, U32>, (dev.has_res(resid)), res, Bool.pick(List<&2, U32>, add, List.append(&2, U32, res, [mtl]), res)), n2, arch,
          fam, nics, nslot, sels_made,
          Bool.pick(Tr, dev.has_res(resid), dev.mark_resident.rs(mtl, add, t),
                    dev.mark_resident.tab.at(sels_made, n2, t))}


def dev.apple_num.go(m: Maybe<&2, Nat>) -> U32:
  match m:
    case None{}: 0
    case Some{n}: U32.from_nat(n)

def dev.apple_num(arch: String) -> U32:
  dev.apple_num.go(Nat.read(String.drop(arch, 5n)))

def dev.apple9(+arch: String) -> Bool:
  Bool.or(Bool.not(String.starts_with(arch, "Apple")),
          U32.is_lt(dev.apple_num(arch), 9))

type MtlSize is Data:
  MtlSize{w: U32, h: U32, d: U32}

def MtlSize.w(s: MtlSize) -> U32:
  match s:
    case MtlSize{w, h, d}: w

def MtlSize.h(s: MtlSize) -> U32:
  match s:
    case MtlSize{w, h, d}: h

def MtlSize.d(s: MtlSize) -> U32:
  match s:
    case MtlSize{w, h, d}: d

def mtl_size.at(+i: U32, +ds: List<&2, U32>) -> MtlSize:
  MtlSize{Maybe.default(&2, U32, List.get(&2, U32, ds, U32.to_nat(i)), 0),
          Maybe.default(&2, U32, List.get(&2, U32, ds, Nat.add(U32.to_nat(i), 1n)), 0),
          Maybe.default(&2, U32, List.get(&2, U32, ds, Nat.add(Nat.add(U32.to_nat(i), 1n), 1n)), 0)}

# ops_metal.py:127-168 -- `submit` and `run`. THE ORDER IS THE PORT and the


# ONE `run` invocation's own state (ops_metal.py:138). The nine fields are the
type Run is Data:
  Run{first: U32, count: U32, last: Bool, n: U32, np: U32, zero: U32, cbuf: U32,
      val: U32, t: Tr}



# :140, `h = enc.store(mtl_msg(h, cb, "computeCommandEncoder", ret=ctypes.c_void_p))`










# :152, `h = mtl_msg(h, enc, "updateFence:", mtl_sel(self.devs, "fence").load())`



# :160, `slots.after(h).index(5 + 4 * first).store(cbuf)`.





# ops_metal.py:138-163, in source order. THIRTEEN steps, four of them

def icb_size(header: U32, n: U32, np: U32) -> U32:
  U32.add(header, U32.mul(8, U32.add(1, U32.add(n, np))))


def q.submit.zero(nbytes: U32) -> U32: D.round_up(nbytes, 8)

def q.syms(q: Q) -> Bool: U32.is_ne(Q.stamps(q), 0)

def q.many(q: Q, n: U32) -> Bool: Bool.and(q.syms(q), U32.is_gt(n, 1))






# :246, `descriptor = metal.MTLComputePipelineDescriptor.new()`

def icb_spec() -> D.Bspec: D.Bspec{False{}, False{}, False{}, True{}, False{}}

def dev.new_icb(ar: D.Bar, dev: U32, +q: Q, header: U32) -> Made:
  made.of(ar, dev, icb_size(header, Q.ncmds(q), Q.npipes(q)), S.uint8(), 0,
          icb_spec(), Tr.of())

# :254, `desc = metal.MTLIndirectCommandBufferDescriptor.new()`










# ops_metal.py:251-268, the whole of `new_icb` as a TRACE, in source order. The







def alloc.free(t: Tr) -> Tr: Tr.emit(CALL_RELEASE, sel_ix("release"), 0, t)

def ceildiv(+n: U32, +a: U32) -> U32: U32.div(D.round_up(n, a), a)









# The old upstream had, at `ops_metal.py:216-220`,

