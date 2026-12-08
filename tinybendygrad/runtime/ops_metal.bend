
# DOES it compose with cstyle.bend? YES: `cstyle.py:398-403` gives a Metal kernel
import Base
import ../helpers.bend as H
import ../device.bend as D
import ../LAWS/spec.bend as S

# ops_metal.py:15. "there aren't any docs or symbols" -- the port says so too.
def REQUEST_TYPE_COMPILE() -> U32: 13

# ops_metal.py:200, `newCommandQueueWithMaxCommandBufferCount(1024)`.
def QUEUE_MAX_CMDS() -> U32: 1024

# :143, `useResources:count:usage:`'s last argument. MTLResourceUsageRead|Write.
def USAGE_READ_WRITE() -> U32: 3

# `autogen/metal.py:46`, `MTLResourceStorageModeShared := 0`. It is a bit in
def STORAGE_MODE_SHARED() -> U32: 0

def CMDTYPE_CONCURRENT() -> U32: 32

def KERNEL_BUF_BINDS() -> U32: 1

def ICB_OPTIONS() -> U32: 0
def MTL_PIPELINE_OPTION_NONE() -> U32: 0

# :147 `UOp.range(len(pipes))` and :166-168's `run` arities.
def RUN_COUNT_ALL() -> U32: 0

def SYNC_START() -> U32: 5
def SYNC_STEP() -> U32: 4
def SYNC_END_OFFSET() -> U32: 2

def ZERO_ALIGN() -> U32: 8
def ZERO_ROWS() -> U32: 3
def ICB_HEADER_PAD() -> U32: 24

# :112, `off = round_up(self.nbytes, 256)`. The argument block's alignment.
def ARG_ALIGN() -> U32: 256

def SYM_BYTES() -> U32: 48
def DIM_WORDS() -> U32: 6
def DIM_SIZES() -> List<&2, U32>: [8, 8, 8, 8, 8, 8]

def HDR_SKIP() -> U32: 3

def HDR_ICB() -> U32: 0
def HDR_CMD() -> U32: 1
def HDR_PIPE() -> U32: 1

def ADDR_SIZE() -> U32: 8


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
def selectors() -> List<&2, String>:
  ["commandBuffer", "computeCommandEncoder", "waitForFence:", "updateFence:",
   "encodeSignalEvent:value:", "endEncoding", "commit", "useResources:count:usage:",
   "executeCommandsInBuffer:withRange:",
   "concurrentDispatchThreadgroups:threadsPerThreadgroup:",
   "setComputePipelineState:", "dispatchThreadgroups:threadsPerThreadgroup:",
   "signaledValue"]

def sel_ix.put(hit: Bool, at: U32, ix: U32, got: U32) -> U32:
  Bool.pick(U32, hit, at, got)

def sel_ix.go(n: Nat, +s: String, es: List<&2, D.AEnt>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match es:
        case Nil{}: got
        case D.AEnt{ix, nm} <> t:
          sel_ix.go(m, s, t, U32.add(at, 1), sel_ix.put(String.eq(nm, s), at, ix, got))

def sel_ix(+s: String) -> U32:
  sel_ix.go(List.length(&2, D.AEnt, sel_table()), s, sel_table(), 0, 0)

def SEL_QUEUE() -> U32: 0
def SEL_EVENT() -> U32: 1
def SEL_FENCE() -> U32: 2
def SEL_RESOURCES() -> U32: 3
def SEL_COUNT() -> U32: 4
def SEL_COMMANDBUFFER() -> U32: 5
def SEL_COMPUTEENCODER() -> U32: 6
def SEL_WAITFENCE() -> U32: 7
def SEL_UPDATEFENCE() -> U32: 8
def SEL_SIGNALEVENT() -> U32: 9
def SEL_ENDENCODING() -> U32: 10
def SEL_COMMIT() -> U32: 11
def SEL_USERESOURCES() -> U32: 12
def SEL_EXECUTECMDS() -> U32: 13
def SEL_CONCDISPATCH() -> U32: 14
def SEL_SETPIPESTATE() -> U32: 15
def SEL_DISPATCH() -> U32: 16
def SEL_SIGNALEDVALUE() -> U32: 17

def MSGSEND_N() -> U32: 2
def RET_NONE() -> U32: 1
def RET_VOIDP() -> U32: 2

def PLACEHOLDER_IX() -> U32: 0


def CALL_CGS_CREATE() -> U32: 0
def CALL_CGS_BUILD() -> U32: 1
def CALL_SYSDEVICE() -> U32: 2
def CALL_NEWQUEUE() -> U32: 3
def CALL_NEWRESID() -> U32: 4
def CALL_ADDRESID() -> U32: 5
def CALL_NEWEVENT() -> U32: 6
def CALL_NEWFENCE() -> U32: 7
def CALL_FAMILY() -> U32: 8
def CALL_NEWBUFFER() -> U32: 9
def CALL_GPUADDR() -> U32: 10
def CALL_CONTENTS() -> U32: 11
def CALL_RELEASE() -> U32: 12
def CALL_RETAIN() -> U32: 13
def CALL_RS_ADD() -> U32: 14
def CALL_RS_DEL() -> U32: 15
def CALL_RS_COMMIT() -> U32: 16
def CALL_NEWLIB() -> U32: 17
def CALL_NEWFUNC() -> U32: 18
def CALL_SETCOMPFUNC() -> U32: 19
def CALL_SETICB() -> U32: 20
def CALL_NEWPIPE() -> U32: 21
def CALL_MAXTPG() -> U32: 22
def CALL_SETCMDTYPE() -> U32: 23
def CALL_SETBINDS() -> U32: 24
def CALL_NEWICB() -> U32: 25
def CALL_ICBCMD() -> U32: 26
def CALL_SETPIPELINE() -> U32: 27
def CALL_SETKBUF() -> U32: 28
def CALL_CONCDISP() -> U32: 29
def CALL_SETBAR() -> U32: 30
def CALL_WAITSIG() -> U32: 31
def CALL_WAITCOMP() -> U32: 32
def CALL_AUTORELPOP() -> U32: 33
def CALL_AUTORELPUSH() -> U32: 34
def CALL_MSGSEND() -> U32: 35
def CALL_STORE() -> U32: 36

# THE TYPES.
type Call is Data:
  Call{k: U32, sel: U32, arg: U32}

def Call.k(c: Call) -> U32:
  match c:
    case Call{k, sel, arg}: k

def Call.sel(c: Call) -> U32:
  match c:
    case Call{k, sel, arg}: sel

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

def Tr.refuse.at(refused: Bool, ok: Bool) -> Bool:
  Bool.or(refused, Bool.not(ok))

def Tr.refuse(t: Tr, ok: Bool) -> Tr:
  match t:
    case Tr{calls, next, refused}: Tr{calls, next, Tr.refuse.at(refused, ok)}

# READING THE TRACE.

def Tr.count.go(n: Nat, +k: U32, cs: List<&2, Call>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match cs:
        case Nil{}: got
        case Call{kk, ss, aa} <> t:
          Tr.count.go(m, k, t, U32.add(got, Bool.to_u32(U32.is_eq(kk, k))))

def Tr.count(k: U32, +cs: List<&2, Call>) -> U32:
  Tr.count.go(List.length(&2, Call, cs), k, cs, 0)

def Tr.args.put(+c: Call, +k: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, U32.is_eq(Call.k(c), k),
            List.append(&2, U32, acc, [Call.arg(c)]), acc)

def Tr.args.go(n: Nat, +k: U32, cs: List<&2, Call>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{kk, ss, aa} <> t: Tr.args.go(m, k, t, Tr.args.put(Call{kk, ss, aa}, k, acc))

def Tr.args(k: U32, +cs: List<&2, Call>) -> List<&2, U32>:
  Tr.args.go(List.length(&2, Call, cs), k, cs, Nil{})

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

def Tr.has.step.same3(k1: U32, s1: U32, a1: U32, k2: U32, s2: U32, a2: U32) -> Bool:
  Bool.and(U32.is_eq(k1, k2),
    Bool.and(U32.is_eq(s1, s2), U32.is_eq(a1, a2)))

def Tr.has.step.hit(same: Bool, at: Nat) -> Nat:
  match same:
    case True{}: Nat.add(at, 1n)
    case False{}: at

def Tr.has.step(m: Maybe<&2, Call>, +c: Call, at: Nat) -> Nat:
  match m:
    case None{}: at
    case Some{+want}:
      Tr.has.step.hit(Tr.has.step.same3(Call.k(c), Call.sel(c), Call.arg(c),
                                       Call.k(want), Call.sel(want), Call.arg(want)), at)

def Tr.has.go(n: Nat, +patlen: Nat, cs: List<&2, Call>, +pat: List<&2, Call>,
              +at: Nat) -> Bool:
  match n:
    case 0n: Nat.is_eq(at, patlen)
    case 1n+m:
      match cs:
        case Nil{}: Nat.is_eq(at, patlen)
        case Call{kk, ss, aa} <> t:
          Tr.has.go(m, patlen, t, pat,
                    Tr.has.step(List.get(&2, Call, pat, at), Call{kk, ss, aa}, at))

def Tr.has(+cs: List<&2, Call>, +pat: List<&2, Call>) -> Bool:
  Tr.has.go(List.length(&2, Call, cs), List.length(&2, Call, pat), cs, pat, 0n)

def str_eq.go(a: List<&2, String>, b: List<&2, String>, bad: Bool) -> Bool:
  match a:
    case Nil{}: Bool.not(bad)
    case x <> t:
      match b:
        case Nil{}: False{}
        case y <> u: str_eq.go(t, u, Bool.or(bad, Bool.not(String.eq(x, y))))

def msg_noqueue() -> String: "Cannot allocate a new command queue"

def msg_oom(size: U32) -> String:
  String.concat(["Metal OOM while allocating size=", U32.show(size)])

def msg_noicb() -> String:
  "create indirect command buffer failed, does your system support this?"

# TODO(p3) runtime/ops_metal.py:26  -- `localizedDescription` -> RuntimeError.
def metal_version.at(g26: Bool, g14: Bool, g13: Bool) -> String:
  Bool.pick(String, g26, "metal4.0",
            Bool.pick(String, g14, "metal3.1",
                      Bool.pick(String, g13, "metal3.0", "macos-metal2.0")))

def csrc_pad(+n: U32) -> U32: U32.sub(D.round_up(U32.add(n, 1), 4), n)

def csrc_padded(+n: U32) -> U32: U32.add(n, csrc_pad(n))

def cparams_padded(n: U32) -> U32: U32.add(n, 1)

def cstruct_qq() -> U32: 16

def MTLB_MAGIC() -> U32: 1112298573
def ENDT_MAGIC() -> U32: 1413762629

def REPLY_HDR() -> U32: 104
def REPLY_WARN() -> U32: 0

def REPLY_LEAD() -> U32: 3

def CB_ERR_OK() -> U32: 0
def CB_ERR_COMPILE() -> U32: 2

def cc_error_ok(err: U32) -> Bool: U32.is_zero(err)

def MACOS_MAJOR() -> U32: 26

def CACHEKEY() -> String: "compile_metal_direct"

def cgs_create(t: Tr) -> Tr:
  Tr.emit(CALL_CGS_CREATE, PLACEHOLDER_IX(), 0, t)

# TODO(p3) runtime/ops_metal.py:68  -- the block ABI, `byref(callback, -0x10)`.
def cgs_build(ibytes: U32, t: Tr) -> Tr:
  Tr.emit(CALL_CGS_BUILD, PLACEHOLDER_IX(), ibytes, t)

def ccompile.err(cerr: Bool, magic: Bool, t: Tr) -> Tr: Tr.refuse(t, cerr)
def ccompile.ok(head: U32, tail: U32, t: Tr) -> Tr:
  Tr.refuse(t, Bool.and(U32.is_eq(head, MTLB_MAGIC()), U32.is_eq(tail, ENDT_MAGIC())))

def ccompile.slice(lead: U32, tail: U32, t: Tr) -> Tr:
  ccompile.ok(lead, tail, t)

def ccompile.slice.at(ok: Bool, lead: U32, tail: U32, t: Tr) -> Tr:
  match ok:
    case True{}: ccompile.slice(lead, tail, t)
    case False{}: Tr.refuse(t, False{})

def cns_string(t: Tr) -> Tr:
  Tr.emit(CALL_MSGSEND, sel_ix("stringWithUTF8String:"), 0, t)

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

def q.signal(q: Q, v: U32) -> Q: q

# device.py:364 could disagree with the first silently, and there would be no

def q.items.bufs(n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: q.items.bufs(m, List.append(&2, U32, acc, [ADDR_SIZE()]))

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

def q.flat(rs: List<&2, Row>, acc: List<&2, U32>) -> List<&2, U32>:
  match rs:
    case Nil{}: acc
    case Row{off, k} <> t: q.flat(t, List.append(&2, U32, List.append(&2, U32, acc, [off]), [k]))

def q.exec.off(nbytes: U32) -> U32: D.round_up(nbytes, ARG_ALIGN())

def q.exec.rows(q: Q, +at: U32, +items: List<&2, U32>) -> Q:
  match q:
    case Q{+rows, cmds, sizes, stamps, nbytes, npipes, t}:
      Q{List.append(&2, Row, rows, q.layout(at, items)), cmds, sizes, stamps,
         q.end(at, q.layout(at, items)), npipes, t}

def q.any_sym(m: U32) -> Bool: U32.is_ne(m, 0)

def q.sym_at(m: U32, i: U32) -> Bool: U32.is_eq(U32.and(U32.shrn(m, U32.to_nat(i)), 1), 1)

def q.dim(m: U32, i: U32, d: U32) -> U32: Bool.pick(U32, q.sym_at(m, i), 1, d)

def q.dims.go(n: Nat, +m: U32, ds: List<&2, U32>, +i: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p:
      match ds:
        case Nil{}: acc
        case d <> t: q.dims.go(p, m, t, U32.add(i, 1), List.append(&2, U32, acc, [q.dim(m, i, d)]))

def q.dims(m: U32, +ds: List<&2, U32>) -> List<&2, U32>:
  q.dims.go(List.length(&2, U32, ds), m, ds, 0, Nil{})

def q.exec.at(nbytes: U32) -> U32: D.round_up(nbytes, ZERO_ALIGN())

def q.exec.sizes.on(ci: U32, q: Q, +at: U32) -> Q:
  match q:
    case Q{rows, cmds, sizes, stamps, nbytes, npipes, t}:
      Q{List.append(&2, Row, rows, q.layout(at, DIM_SIZES())), cmds,
         List.append(&2, Sz, sizes, [Sz{ci, at}]), stamps,
         U32.add(at, SYM_BYTES()), npipes, t}

def q.exec.sizes.at(sym: Bool, ci: U32, +q: Q) -> Q:
  match sym:
    case True{}: q.exec.sizes.on(ci, q, q.exec.at(Q.nbytes(q)))
    case False{}: q

def q.pipe_of.take(+s: Seen, same: Bool, at: U32) -> Seen:
  Bool.pick(Seen, Seen.hit(s), s, Bool.pick(Seen, same, Seen{at, True{}}, s))

def q.pipe_of.go(n: Nat, +lib: U32, +nm: String, cs: List<&2, Cmd>, +at: U32, +s: Seen) -> Seen:
  match n:
    case 0n: s
    case 1n+m:
      match cs:
        case Nil{}: s
        case Cmd{+l2, +n2, ds, of, sy} <> t:
          q.pipe_of.go(m, lib, nm, t, U32.add(at, 1),
                       q.pipe_of.take(s, Bool.and(U32.is_eq(l2, lib), String.eq(n2, nm)), at))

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
  fam_scan.go(List.length(&2, D.AEnt, families()), sup, f, families(), 0)

#     what cstyle.py:363 parses with `target.arch[5:]` for the tensor cores.
def FAM_PREFIX() -> Nat: 12n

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

def arch_of(fam: U32) -> String: String.drop(fam_nm(fam), FAM_PREFIX())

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

def Dev.sysdev(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: sysdev

def Dev.queue(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: queue

def Dev.resid(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: resid

def Dev.event(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: event

def Dev.fence(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: fence

def Dev.res(d: Dev) -> List<&2, U32>:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: res

def Dev.nres(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: nres

def Dev.arch(d: Dev) -> String:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: arch

def Dev.fam(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: fam

def Dev.nics(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: nics

def Dev.nslot(d: Dev) -> U32:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: nslot

def Dev.sels_made(d: Dev) -> Bool:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}: sels_made

def dev.has_res(resid: U32) -> Bool: U32.is_ne(resid, 0)

def Dev.resid_ok(d: Dev) -> Bool: dev.has_res(Dev.resid(d))

def dev.sysdevice(t: Tr) -> Tr: Tr.emit(CALL_SYSDEVICE, PLACEHOLDER_IX(), 0, t)

def dev.queue(t: Tr) -> Tr:
  Tr.emit(CALL_NEWQUEUE, sel_ix("newCommandQueueWithMaxCommandBufferCount"), QUEUE_MAX_CMDS(), t)

def dev.queue_ok(ok: Bool, +d: Dev) -> Dev: Dev.at(d, Tr.refuse(Dev.tr(d), ok))

def dev.residency(has: Bool, d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, +t}:
      +a2 = Tr.emit(CALL_NEWRESID, sel_ix("newResidencySetWithDescriptor_error"), 0,
                   cnew(t))
      Dev{sysdev, queue, Bool.pick(U32, has, Tr.here(a2), 0), event, fence, res,
           nres, arch, fam, nics, nslot, sels_made, a2}

# :206, `if self.residency.value is not None: self.queue.addResidencySet(self.residency)`.
def dev.add_residency(d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}:
      Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made,
          Tr.emit(CALL_ADDRESID, sel_ix("addResidencySet"), 0, t)}

def dev.add_residency.at(has: Bool, +d: Dev) -> Dev:
  match has:
    case True{}: dev.add_residency(d)
    case False{}: d

def dev.handles(d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, +t}:
      +a1 = Tr.emit(CALL_NEWEVENT, sel_ix("newSharedEvent"), 0, t)
      +a2 = Tr.emit(CALL_NEWFENCE, sel_ix("newFence"), 0, a1)
      Dev{sysdev, queue, resid, Tr.here(a1), Tr.here(a2), res, nres, arch, fam,
           nics, nslot, sels_made, a2}

def TABLE_MIN() -> U32: 1

def dev.family(+fam: U32, d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, +f0, nics, nslot, sels_made, +t}:
      Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made,
          Tr.emit(CALL_FAMILY, sel_ix("supportsFamily"), fam, t)}

# :215, `arch = enum_MTLGPUFamily[check_family("Apple") or check_family("Mac")][12:]`.
def dev.arch(a: U32, m: U32, +d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}:
      Dev{sysdev, queue, resid, event, fence, res, nres, arch_of(dev.arch.apple(m, a)), fam,
           nics, nslot, sels_made, t}

def CALL_SELREG() -> U32: 37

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
def Made.addr(+m: Made) -> U32: D.Bn.addr(D.bar_at(Made.ar(m), Made.ix(m)))
def Made.off(+m: Made) -> U32: D.Bn.off(D.bar_at(Made.ar(m), Made.ix(m)))

# `Buffer(self.host, n, dt, ...)` in device.bend's own terms: the node is built
def made.of(ar: D.Bar, dev: U32, size: U32, dt: S.Dt, addr: U32, sp: D.Bspec, t: Tr) -> Made:
  +f = D.bnew(ar, D.Bn{0, dev, size, dt, 0, 0, False{}, addr, sp})
  Made{D.BFound.ar(f), D.BFound.i(f), t}

def made.at(m: Made, t: Tr) -> Made:
  match m:
    case Made{ar, ix, _}: Made{ar, ix, t}

def sels_len() -> U32: 18
def SELS_RES() -> U32: 3
def SELS_CNT() -> U32: 4

# `*[objc.getsel(s.encode()).value for s in SELECTORS]` -- THIRTEEN
def selreg.go(n: Nat, ss: List<&2, String>, +i: U32, t: Tr) -> Tr:
  match n:
    case 0n: t
    case 1n+m:
      match ss:
        case Nil{}: t
        case s <> t2: selreg.go(m, t2, U32.add(i, 1),
                                Tr.emit(CALL_SELREG, sel_ix(s), i, t))

def selreg(t: Tr) -> Tr:
  selreg.go(List.length(&2, String, selectors()), selectors(),
           U32.add(SELS_CNT(), 1), t)

def dev.mark_resident.rs(mtl: U32, +add: Bool, t: Tr) -> Tr:
  a1 = Tr.emit(Bool.pick(U32, add, CALL_RS_ADD(), CALL_RS_DEL()),
               sel_ix(Bool.pick(String, add, "addAllocation:", "removeAllocation:")), mtl, t)
  Tr.emit(CALL_RS_COMMIT, sel_ix("commit"), 0, a1)

def dev.mark_resident.res.at(has: Bool, mtl: U32, +add: Bool, +res: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, has, res,
            Bool.pick(List<&2, U32>, add, List.append(&2, U32, res, [mtl]), res))

def dev.mark_resident.nres.at(has: Bool, +add: Bool, +nres: U32) -> U32:
  Bool.pick(U32, has, nres,
            Bool.pick(U32, add, U32.add(nres, 1), U32.sub(nres, 1)))

def dev.mark_resident.rewrite(+nres: U32, t: Tr) -> Tr:
  Tr.emit(CALL_STORE, SELS_CNT(), nres, Tr.emit(CALL_STORE, SELS_RES(), nres, t))

def dev.mark_resident.tab.at(made: Bool, nres: U32, t: Tr) -> Tr:
  match made:
    case True{}: dev.mark_resident.rewrite(nres, t)
    case False{}: t

def dev.mark_resident(+mtl: U32, +add: Bool, d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, +resid, event, fence, +res, +nres, arch, fam, nics, nslot, +sels_made, +t}:
      +n2 = dev.mark_resident.nres.at(dev.has_res(resid), add, nres)
      Dev{sysdev, queue, resid, event, fence,
          dev.mark_resident.res.at(dev.has_res(resid), mtl, add, res), n2, arch,
          fam, nics, nslot, sels_made,
          Bool.pick(Tr, dev.has_res(resid), dev.mark_resident.rs(mtl, add, t),
                    dev.mark_resident.tab.at(sels_made, n2, t))}

def SLOTS_STRIDE() -> U32: 8
def dev.new_slots(ar: D.Bar, dev: U32, n: U32) -> Made:
  made.at(made.of(ar, dev, n, S.uint64(), 0, D.spec(), Tr.of()), Tr.of())

def dev.add_slot(d: Dev) -> Dev:
  match d:
    case Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics, nslot, sels_made, t}:
      Dev{sysdev, queue, resid, event, fence, res, nres, arch, fam, nics,
           U32.add(nslot, 1), sels_made, t}

def SLOTS_MIN() -> U32: 4
def mtl_poll(d: Dev) -> Tr:
  Tr.emit(CALL_MSGSEND, SEL_SIGNALEDVALUE(), 0, Dev.tr(d))


def APPLE9() -> U32: 9
def APPLE_OFF() -> Nat: 5n

def dev.apple_num.go(m: Maybe<&2, Nat>) -> U32:
  match m:
    case None{}: 0
    case Some{n}: U32.from_nat(n)

def dev.apple_num(arch: String) -> U32:
  dev.apple_num.go(Nat.read(String.drop(arch, APPLE_OFF())))

def dev.apple9(+arch: String) -> Bool:
  Bool.or(Bool.not(String.starts_with(arch, "Apple")),
          U32.is_lt(dev.apple_num(arch), APPLE9()))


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

def SLOT_PENDING() -> U32: 7
def SLOT_CBUF() -> U32: 5
def SLOT_STRIDE4() -> U32: 4

def slot_at(base: U32, first: U32) -> U32:
  U32.add(base, U32.mul(SLOT_STRIDE4(), first))

# ONE `run` invocation's own state (ops_metal.py:138). The nine fields are the
type Run is Data:
  Run{first: U32, count: U32, last: Bool, n: U32, np: U32, zero: U32, cbuf: U32,
      val: U32, t: Tr}

def Run.of(n: U32, np: U32, zero: U32, val: U32, first: U32, count: U32, last: Bool) -> Run:
  Run{first, count, last, n, np, zero, 0, val, Tr.of()}

def Run.first(+r: Run) -> U32:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, t}: first

def Run.np(+r: Run) -> U32:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, t}: np

def Run.zero(+r: Run) -> U32:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, t}: zero

def Run.cbuf(+r: Run) -> U32:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, t}: cbuf

def Run.count(+r: Run) -> U32:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, t}: count

def Run.last(r: Run) -> Bool:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, t}: last

def Run.t(+r: Run) -> Tr:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, t}: t

def Run.at(r: Run, t: Tr) -> Run:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, _}: Run{first, count, last, n, np, zero, cbuf, val, t}

def run.cmdbuf(d: Dev, r: Run) -> Run:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, +t}:
      Run{first, count, last, n, np, zero, Tr.here(t), val,
           Tr.emit(CALL_MSGSEND, SEL_COMMANDBUFFER(), 0, t)}

# :140, `h = enc.store(mtl_msg(h, cb, "computeCommandEncoder", ret=ctypes.c_void_p))`
def run.encoder(d: Dev, r: Run) -> Run:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, +t}:
      Run{first, count, last, n, np, zero, cbuf, val,
           Tr.emit(CALL_MSGSEND, SEL_COMPUTEENCODER(), 0, t)}

def run.waitfence(d: Dev, r: Run) -> Run:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, +t}:
      Run{first, count, last, n, np, zero, cbuf, val,
           Tr.emit(CALL_MSGSEND, SEL_WAITFENCE(), Dev.fence(d), t)}

def run.use_resources(d: Dev, r: Run) -> Run:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, +t}:
      Run{first, count, last, n, np, zero, cbuf, val,
           Tr.emit(CALL_MSGSEND, SEL_USERESOURCES(), Dev.nres(d), t)}

def run.use_resources.at(nores: Bool, d: Dev, r: Run) -> Run:
  match nores:
    case True{}: run.use_resources(d, r)
    case False{}: r

def run.pipeline.go(nat: Nat, +i: U32, d: Dev, r: Run) -> Run:
  match nat:
    case 0n: r
    case 1n+p:
      match r:
        case Run{first, count, last, +n, np, zero, cbuf, val, +t}:
          run.pipeline.go(p, U32.add(i, 1), d,
                          Run{first, count, last, n, np, zero, cbuf, val,
                               Tr.emit(CALL_MSGSEND, SEL_SETPIPESTATE(),
                                       U32.add(U32.add(n, HDR_PIPE()), i), t)})

def run.pipeline(+r: Run, d: Dev) -> Run:
  run.pipeline.go(U32.to_nat(Run.np(r)), 0, d, r)

def run.pipeline.at(a9: Bool, d: Dev, r: Run) -> Run:
  match a9:
    case True{}: run.pipeline(r, d)
    case False{}: r

def run.dispatch(d: Dev, r: Run) -> Run:
  match r:
    case Run{first, count, last, n, np, +zero, cbuf, val, +t}:
      Run{first, count, last, n, np, zero, cbuf, val,
           Tr.emit(CALL_MSGSEND, SEL_DISPATCH(), zero, t)}

def run.dispatch.at(a9: Bool, d: Dev, r: Run) -> Run:
  match a9:
    case True{}: run.dispatch(d, r)
    case False{}: r

def run.execute(d: Dev, r: Run) -> Run:
  match r:
    case Run{first, +count, last, n, np, zero, cbuf, val, +t}:
      Run{first, count, last, n, np, zero, cbuf, val,
           Tr.emit(CALL_MSGSEND, SEL_EXECUTECMDS(), count, t)}

# :152, `h = mtl_msg(h, enc, "updateFence:", mtl_sel(self.devs, "fence").load())`
def run.updatefence(d: Dev, r: Run) -> Run:
  match r:
    case Run{first, count, last, n, np, zero, +cbuf, val, +t}:
      Run{first, count, last, n, np, zero, cbuf, val,
           Tr.emit(CALL_MSGSEND, SEL_UPDATEFENCE(), Dev.fence(d), t)}

def run.endencoding(d: Dev, r: Run) -> Run:
  match r:
    case Run{first, count, last, n, np, +zero, cbuf, val, +t}:
      Run{first, count, last, n, np, zero, cbuf, val,
           Tr.emit(CALL_MSGSEND, SEL_ENDENCODING(), 0, t)}

def run.slot0(d: Dev, r: Run) -> Run:
  match r:
    case Run{+first, count, last, n, np, zero, cbuf, val, +t}:
      Run{first, count, last, n, np, zero, cbuf, val,
           Tr.emit(CALL_STORE, slot_at(SLOT_PENDING(), first), 0, t)}

# :160, `slots.after(h).index(5 + 4 * first).store(cbuf)`.
def run.slot1(d: Dev, r: Run) -> Run:
  match r:
    case Run{+first, count, last, n, np, zero, +cbuf, val, +t}:
      Run{first, count, last, n, np, zero, cbuf, val,
           Tr.emit(CALL_STORE, slot_at(SLOT_CBUF(), first), cbuf, t)}

def run.stamps.at(stamps: Bool, +d: Dev, +r: Run) -> Run:
  match stamps:
    case True{}: run.slot1(d, run.slot0(d, r))
    case False{}: r

def run.signal(d: Dev, r: Run) -> Run:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, +val, +t}:
      Run{first, count, last, n, np, zero, cbuf, val,
           Tr.emit(CALL_MSGSEND, SEL_SIGNALEVENT(), val, t)}

def run.signal.at(last: Bool, d: Dev, +r: Run) -> Run:
  match last:
    case True{}: run.signal(d, r)
    case False{}: r

def run.commit(d: Dev, r: Run) -> Run:
  match r:
    case Run{first, count, last, n, np, zero, cbuf, val, +t}:
      Run{first, count, last, n, np, zero, cbuf, val,
           Tr.emit(CALL_MSGSEND, SEL_COMMIT(), 0, t)}

# ops_metal.py:138-163, in source order. THIRTEEN steps, four of them
def run.at(+d: Dev, +r: Run, nores: Bool, +a9: Bool, stamps: Bool) -> Tr:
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
  b2 = run.signal.at(Run.last(r), d, b1)
  Run.t(run.commit(d, b2))

def icb_size(header: U32, n: U32, np: U32) -> U32:
  U32.add(header, U32.mul(ADDR_SIZE(), U32.add(1, U32.add(n, np))))

def q.submit.sizes.go(nat: Nat, +i: U32, ss: List<&2, Sz>, t: Tr) -> Tr:
  match nat:
    case 0n: t
    case 1n+m:
      match ss:
        case Nil{}: t
        case Sz{ci, at} <> t2:
          q.submit.sizes.go(m, U32.add(i, 1), t2,
                            Tr.emit(CALL_MSGSEND, SEL_CONCDISPATCH(), at, t))

def q.submit.zero(nbytes: U32) -> U32: D.round_up(nbytes, ZERO_ALIGN())

def q.syms(q: Q) -> Bool: U32.is_ne(Q.stamps(q), 0)

def q.many(q: Q, n: U32) -> Bool: Bool.and(q.syms(q), U32.is_gt(n, 1))

def Run.of.t(n: U32, np: U32, zero: U32, val: U32, first: U32, count: U32,
             last: Bool, t: Tr) -> Run:
  Run{first, count, last, n, np, zero, 0, val, t}

def q.submit.nostamps(+d: Dev, +n: U32, np: U32, zero: U32, val: U32,
                       nores: Bool, a9: Bool, t: Tr) -> Tr:
  run.at(d, Run.of.t(n, np, zero, val, 0, n, True{}, t), nores, a9, False{})

def q.submit.runs2(+d: Dev, +n: U32, +np: U32, +zero: U32, +val: U32, +nores: Bool,
                   +a9: Bool, +t: Tr) -> Tr:
  a1 = run.at(d, Run.of.t(n, np, zero, val, 0, 1, False{}, t), nores, a9, True{})
  run.at(d, Run.of.t(n, np, zero, val, U32.sub(n, 1), 1, True{}, a1), nores, a9, True{})

def q.submit.runs1(+d: Dev, +n: U32, +np: U32, +zero: U32, +val: U32, nores: Bool,
                   a9: Bool, t: Tr) -> Tr:
  run.at(d, Run.of.t(n, np, zero, val, 0, 1, True{}, t), nores, a9, True{})

def q.submit.at(nostamps: Bool, many: Bool, +d: Dev, +n: U32, +np: U32, +zero: U32,
                +val: U32, +nores: Bool, +a9: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, nostamps, q.submit.nostamps(d, n, np, zero, val, nores, a9, t),
            Bool.pick(Tr, many, q.submit.runs2(d, n, np, zero, val, nores, a9, t),
                      q.submit.runs1(d, n, np, zero, val, nores, a9, t)))

def dev.pipeline.f(pipe_ok: Bool, t: Tr) -> Tr:
  Tr.refuse(Tr.emit(CALL_NEWPIPE,
                    sel_ix("newComputePipelineStateWithDescriptor_options_reflection_error"),
                    0, t), pipe_ok)

def dev.pipeline.lib(+lib_ok: Bool, t: Tr) -> Tr:
  Tr.refuse(Tr.emit(CALL_NEWLIB, sel_ix("newLibraryWithData_error"), 0, t), lib_ok)

# :246, `descriptor = metal.MTLComputePipelineDescriptor.new()`
def dev.pipeline.desc(t: Tr) -> Tr: cnew(t)

def dev.pipeline.fun(t: Tr) -> Tr:
  Tr.emit(CALL_SETCOMPFUNC, sel_ix("setComputeFunction"), 0,
          Tr.emit(CALL_NEWFUNC, sel_ix("newFunctionWithName"), 0,
                  cns_string(t)))

def dev.pipeline.icb(t: Tr) -> Tr:
  Tr.emit(CALL_SETICB, sel_ix("setSupportIndirectCommandBuffers"), 0, t)

def dev.pipeline(+lib_ok: Bool, pipe_ok: Bool, t: Tr) -> Tr:
  dev.pipeline.f(pipe_ok,
                 dev.pipeline.icb(dev.pipeline.fun(dev.pipeline.desc(dev.pipeline.lib(lib_ok, t)))))

def icb_binds() -> U32: KERNEL_BUF_BINDS()
def KERNEL_BUF_IX() -> U32: 0

def icb_spec() -> D.Bspec: D.Bspec{False{}, False{}, False{}, True{}, False{}}

def dev.new_icb(ar: D.Bar, dev: U32, +q: Q, header: U32) -> Made:
  made.of(ar, dev, icb_size(header, Q.ncmds(q), Q.npipes(q)), S.uint8(), 0,
          icb_spec(), Tr.of())

# :254, `desc = metal.MTLIndirectCommandBufferDescriptor.new()`
def icb_desc(t: Tr) -> Tr: cnew(t)

def icb_cmdtype(t: Tr) -> Tr:
  Tr.emit(CALL_SETCMDTYPE, sel_ix("setCommandTypes"), CMDTYPE_CONCURRENT(), t)

def icb_binds1(t: Tr) -> Tr:
  Tr.emit(CALL_SETBINDS, sel_ix("setMaxKernelBufferBindCount"), icb_binds(), t)

def icb_max(+n: U32) -> U32: Bool.pick(U32, U32.is_zero(n), 1, n)

def icb_new(+n: U32, t: Tr) -> Tr:
  Tr.emit(CALL_NEWICB, sel_ix("newIndirectCommandBufferWithDescriptor_maxCommandCount_options"),
          icb_max(n), t)

def icb_ok(ok: Bool, t: Tr) -> Tr: Tr.refuse(t, ok)

def icb_cmd.go(nat: Nat, +i: U32, +n: U32, t: Tr) -> Tr:
  match nat:
    case 0n: t
    case 1n+m:
      icb_cmd.go(m, U32.add(i, 1), n,
                 Tr.emit(CALL_RETAIN, sel_ix("retain"), i,
                         Tr.emit(CALL_ICBCMD, sel_ix("indirectComputeCommandAtIndex"), i, t)))

def icb_cmds(+n: U32, t: Tr) -> Tr:
  icb_cmd.go(U32.to_nat(n), 0, n, t)

def icb_bind(off: U32, t: Tr) -> Tr:
  Tr.emit(CALL_SETKBUF, sel_ix("setKernelBuffer_offset_atIndex"), off, t)

def icb_disp(t: Tr) -> Tr:
  Tr.emit(CALL_CONCDISP, sel_ix("concurrentDispatchThreadgroups_threadsPerThreadgroup"),
          0, t)

def icb_barrier(t: Tr) -> Tr: Tr.emit(CALL_SETBAR, sel_ix("setBarrier"), 0, t)

def icb_pipeline(t: Tr) -> Tr: dev.pipeline(True{}, True{}, t)

def icb_cmd.setup(off: U32, +lib_ok: Bool, +pipe_ok: Bool, lo: Bool, t: Tr) -> Tr:
  a1 = icb_pipeline(t)
  a2 = Tr.refuse(a1, lo)
  a3 = icb_bind(off, a2)
  a4 = icb_disp(a3)
  icb_barrier(a4)

def icb_hdr_word(header: U32) -> U32: U32.div(header, ADDR_SIZE())

def icb_store(header: U32, +n: U32, np: U32, t: Tr) -> Tr:
  Tr.emit(CALL_STORE, icb_hdr_word(header), U32.add(1, U32.add(n, np)), t)

# ops_metal.py:251-268, the whole of `new_icb` as a TRACE, in source order. The
def icb_setup.go(nat: Nat, cs: List<&2, Cmd>, +lib_ok: Bool, +pipe_ok: Bool,
                 +lo: Bool, t: Tr) -> Tr:
  match nat:
    case 0n: t
    case 1n+m:
      match cs:
        case Nil{}: t
        case Cmd{lib, name, dims, off, sym} <> t2:
          icb_setup.go(m, t2, lib_ok, pipe_ok, lo,
                       icb_cmd.setup(off, lib_ok, pipe_ok, lo, t))

def icb_setup(+q: Q, lib_ok: Bool, pipe_ok: Bool, lo: Bool, t: Tr) -> Tr:
  icb_setup.go(List.length(&2, Cmd, Q.cmds(q)), Q.cmds(q), lib_ok, pipe_ok, lo, t)

def MTL_DEV() -> U32: 7

def alloc_ext(t: Tr) -> Tr: Tr.emit(CALL_MSGSEND, sel_ix("newBufferWithLength_options"), 0, t)

def alloc_size(size: U32, t: Tr) -> Tr:
  Tr.emit(CALL_NEWBUFFER, sel_ix("newBufferWithLength_options"), size, t)

def alloc_addr(t: Tr) -> Tr: Tr.emit(CALL_GPUADDR, sel_ix("gpuAddress"), 0, t)
def alloc_contents(t: Tr) -> Tr: Tr.emit(CALL_CONTENTS, sel_ix("contents"), 0, t)

def alloc_ok(ok: Bool, t: Tr) -> Tr: Tr.refuse(t, ok)

def alloc.free(t: Tr) -> Tr: Tr.emit(CALL_RELEASE, sel_ix("release"), 0, t)

# :181's `self.dev.synchronize()`, the FIRST of the three.
def dev.sync(+t: Tr) -> Tr: t

def ceildiv(+n: U32, +a: U32) -> U32: U32.div(D.round_up(n, a), a)

def sync_count(+size: U32) -> U32:
  Bool.pick(U32, U32.is_lt(size, SYNC_START()), 0,
            ceildiv(U32.sub(size, SYNC_START()), SYNC_STEP()))

def sync_range.go(nat: Nat, +at: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match nat:
    case 0n: acc
    case 1n+m: sync_range.go(m, U32.add(at, SYNC_STEP()),
                             List.append(&2, U32, acc, [at]))

def sync_starts(size: U32) -> List<&2, U32>:
  sync_range.go(U32.to_nat(sync_count(size)), SYNC_START(), Nil{})

def sync_end_slot(+start: U32) -> U32: U32.add(start, SYNC_END_OFFSET())

def sync_wait(+t: Tr) -> Tr: Tr.emit(CALL_WAITCOMP, sel_ix("waitUntilCompleted"), 0, t)
def sync_times(+start: U32, +t: Tr) -> Tr:
  Tr.emit(CALL_MSGSEND, sel_ix("GPUEndTime"), sync_end_slot(start),
          Tr.emit(CALL_MSGSEND, sel_ix("GPUStartTime"), start, t))

def sync.one(start: U32, filled: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, filled, t, sync_times(start, sync_wait(t)))

def dev.sync.go(nat: Nat, xs: List<&2, U32>, +filled: Bool, +t: Tr) -> Tr:
  match nat:
    case 0n: t
    case 1n+m:
      match xs:
        case Nil{}: t
        case x <> t2: dev.sync.go(m, t2, filled, sync.one(x, filled, t))

def pool_pop(+t: Tr) -> Tr: Tr.emit(CALL_AUTORELPOP, PLACEHOLDER_IX(), 0, t)
def pool_push(+t: Tr) -> Tr: Tr.emit(CALL_AUTORELPUSH, PLACEHOLDER_IX(), 0, t)

# The old upstream had, at `ops_metal.py:216-220`,
