# exec-gate.bend -- THE PORT'S OWN GRAPH, RUN, AND THEN DIFFERENTIATED AND STEPPED.
# `gates/exec-gate.py` is the harness; `gates/exec-gate-oracle.py` is the CPython answer.
#
# THREE KERNELS, EACH FROM THE PORT'S OWN PIPELINE:
#
#   1. FORWARD. `engine/realize.bend`'s `rz_matmul(2,3,2)` -- a 2x3 @ 3x2 built with the
#      port's own tensor API (`mxw_buf` -> `mxw_reshape` -> `mxw_permute` -> `tn_mul` ->
#      REDUCE -> `assign`) -- through `schedule()` -> `codegen` -> `cstyle` ->
#      `Cpu.compile` -> `jit_loader` -> `Cpu.exec`. Buffer 0 is read back.
#   2. BACKWARD. `compute_gradient` over the same graph with a ones(2,2) upstream gradient,
#      the grad of EACH operand realized through the same lane: `dA = 1(2,2) @ B^T`, and
#      `dB = A^T @ 1(2,2)` -- a (1,3,2) gradient reshaped down to the (3,2) operand, with the
#      REDUCE over the MUL's axis 0 standing in front of it.
#   3. ONE ADAM STEP. `nn/optim.bend`'s own `op_mstep`/`op_vstep`/`op_mhat`/`op_vhat`/
#      `op_lamb_up`/`op_apply`, applied to the grad KERNEL 2 PRODUCED and to the parameter
#      kernel 1 read. Nothing is typed by hand: buffer 0 of each run is the next run's input.
#
# THE ROWS ARE BUFFER BYTES, eight hex digits an f32, in little-endian memory order -- exact,
# and neither side's float formatter can hide a disagreement.
import Base
import fixtures/device.bend as F
import ./../tinybendygrad/runtime/device.bend as D
import ./../tinybendygrad/runtime/ops_cpu.bend as CPU
import ./../tinybendygrad/runtime/support/compiler_cpu.bend as CC
import ./../tinybendygrad/engine/realize.bend as RZ
import ./../tinybendygrad/codegen/rangeify.bend as P
import ./../tinybendygrad/tensor.bend as T
import ./../tinybendygrad/mixin/gradient.bend as G
import ./../tinybendygrad/mixin/movement.bend as MX
import ./../tinybendygrad/nn/optim.bend as OP
import ./../tinybendygrad/uop/ops.bend as O

def row(nm: String, got: String) -> IO(Unit):
  IO.print(String.concat([nm, "=", got]))

# ---- THE INPUT VALUES. A = [[1,2,3],[4,5,6]], B = [[7,8],[9,10],[11,12]], seed = ones. ----
# `mut` IS THE GATE'S PLANT: it moves A[0] from 1 to 9, so `out0` goes 58 -> 63 and `out1`
# 64 -> 72. Nothing else changes, so a plant that stays green means the rows are not wired.
def A(is_mut: Bool) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, is_mut,
    [F32.bits(9.0), F32.bits(2.0), F32.bits(3.0),
     F32.bits(4.0), F32.bits(5.0), F32.bits(6.0)],
    [F32.bits(1.0), F32.bits(2.0), F32.bits(3.0),
     F32.bits(4.0), F32.bits(5.0), F32.bits(6.0)])
def B() -> List<&2, U32>: [F32.bits(7.0), F32.bits(8.0), F32.bits(9.0),
                          F32.bits(10.0), F32.bits(11.0), F32.bits(12.0)]
def ONES() -> List<&2, U32>: [F32.bits(1.0), F32.bits(1.0), F32.bits(1.0), F32.bits(1.0)]
def HALFM() -> List<&2, U32>: [F32.bits(0.5), F32.bits(0.5), F32.bits(0.5),
                               F32.bits(0.5), F32.bits(0.5), F32.bits(0.5)]
def QUARTERV() -> List<&2, U32>: [F32.bits(0.25), F32.bits(0.25), F32.bits(0.25),
                                  F32.bits(0.25), F32.bits(0.25), F32.bits(0.25)]
def B1T() -> List<&2, U32>: [F32.bits(0.9)]
def B2T() -> List<&2, U32>: [F32.bits(0.999)]
def zeros4() -> List<&2, U32>: [0, 0, 0, 0]
def zeros6() -> List<&2, U32>: [0, 0, 0, 0, 0, 0]

# ---- HEX, little-endian, two characters a byte. ----
def hexd(+v: U32) -> Char:
  Bool.pick(Char, U32.is_lt(v, 10), Char.from_u32(U32.add(48, v)), Char.from_u32(U32.add(87, v)))

def hex2(+v: U32) -> String:
  String.from_list([hexd(U32.and(U32.shrn(v, 4n), 15)), hexd(U32.and(v, 15))])

def le4(+v: U32) -> String:
  String.concat([hex2(U32.and(v, 255)), hex2(U32.and(U32.shrn(v, 8n), 255)),
                 hex2(U32.and(U32.shrn(v, 16n), 255)), hex2(U32.shrn(v, 24n))])

def le4s.put(+h: U32, +acc: String) -> String: String.concat([acc, le4(h)])

def le4s.go(+xs: List<&2, U32>, +acc: String) -> String:
  match xs:
    case Nil{}: acc
    case h <> t: le4s.go(t, le4s.put(h, acc))

def le4s(+xs: List<&2, U32>) -> String: le4s.go(xs, "")

def nib(+c: U32) -> U32:
  Bool.pick(U32, U32.is_le(c, 57), U32.sub(c, 48),
    Bool.pick(U32, U32.is_le(c, 102), U32.sub(c, 87), U32.sub(c, 55)))

def word_go(+cs: List<&2, Char>, +v: U32) -> U32:
  match cs:
    case Nil{}: v
    case h <> t: word_go(t, U32.or(U32.shln(v, 4n), nib(Char.to_u32(h))))

# A BUFFER WORD IS LITTLE-ENDIAN, so the FIRST hex pair is the LOW byte: `word_go` reads
# `h` left to right into the high nibble first, which is the byte order reversed, and
# `bswap` is what makes the pair order the BYTE order. WITHOUT THIS the round trip
# `text -> List<U32> -> text` is still the identity, so every printed row looks right
# while the bytes fed to the NEXT kernel are byte-reversed: MEASURED, the Adam lane's
# gradient `15` reached the kernel as `0x00007041` (a denormal), i.e. as zero.
def bswap(+v: U32) -> U32:
  U32.or(U32.or(U32.shln(U32.and(v, 255), 24n), U32.shln(U32.and(v, 65280), 8n)),
         U32.or(U32.shrn(U32.and(v, 16711680), 8n), U32.shrn(v, 24n)))

def word(+s: String) -> U32: bswap(word_go(String.to_list(s), 0))

def words.go(+n: Nat, +h: String, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: words.go(p, String.drop(h, 8n),
                        List.append(&2, U32, acc, [word(String.take(h, 8n))]))

def words(+h: String, n: Nat) -> List<&2, U32>: words.go(n, h, Nil{})

def nth(+xs: List<&2, U32>, k: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, xs, k), 0)

def rows.n.go(+nm: String, +off: U32, +n: Nat, +i: U32, +ws: List<&2, U32>) -> IO(Unit):
  match n:
    case 0n: IO.pure(Unit, Unit{})
    case 1n+p:
      IO.bind(Unit, Unit, row(String.concat([nm, U32.show(i)]),
                              le4(nth(ws, U32.to_nat(U32.add(off, i))))),
        _ => rows.n.go(nm, off, p, U32.add(i, 1), ws))

def rows.n(+nm: String, +ws: List<&2, U32>, n: Nat) -> IO(Unit): rows.n.go(nm, 0, n, 0, ws)

def cc() -> String: "clang"

def arch() -> String: "arm64"

# ---- 1. THE FORWARD. ----
def fwd.kernel() -> D.Kernel:
  +q = RZ.rz_rebuild(RZ.rz_matmul(2, 3, 2), False{}, False{})
  +k = P.rr_kernel_graph(RZ.RZProg.ar(q), RZ.RZProg.sink(q))
  F.build_sink(O.Found.ar(k), O.Found.i(k))

def fwd.bufs(is_mut: Bool) -> String:
  String.concat([le4s(zeros4()), String.concat([le4s(A(is_mut)), le4s(B())])])

# ---- 2. THE BACKWARD, BOTH OPERANDS. `rz_matmul`'s forward, stopped at the REDUCE, and
# `compute_gradient` over it with the ones(2,2) seed. The destination is a fresh BUFFER in the
# GRAD's arena; the sink is the store of the grad into it. `dA` and `dB` are two lanes over the
# same gradient: the LEFT operand's edge is the EXPAND-side sum over MUL axis 1, the RIGHT
# operand's is the sum over axis 0 and then a reshape.
type GQ is Data:
  GQ{sink: U32, ar: O.Arena}

def gq_ar(+q: GQ) -> O.Arena: match q: case GQ{sink, ar}: ar
def gq_sink(+q: GQ) -> U32: match q: case GQ{sink, ar}: sink

# THE SAME FORWARD `rz_matmul` BUILDS, stopped at the REDUCE, with the operands kept so the
# walk has targets. `rz_matmul` is the same five steps with the assign and the sink on the end.
type MT is Data:
  MT{ar: O.Arena, lhs: U32, rhs: U32, red: U32, seed: U32}

def mt_ar(m: MT) -> O.Arena: match m: case MT{ar, lhs, rhs, red, seed}: ar
def mt_lhs(m: MT) -> U32: match m: case MT{ar, lhs, rhs, red, seed}: lhs
def mt_rhs(m: MT) -> U32: match m: case MT{ar, lhs, rhs, red, seed}: rhs
def mt_red(m: MT) -> U32: match m: case MT{ar, lhs, rhs, red, seed}: red
def mt_seed(m: MT) -> U32: match m: case MT{ar, lhs, rhs, red, seed}: seed

def fwd.steps() -> MT:
  +dst = RZ.rz_input(O.Arena.empty(), 0, 4, [2, 2])
  +seed = RZ.rz_input(T.Tensor.ar(dst), 3, 4, [2, 2])
  +lhs = RZ.rz_input(T.Tensor.ar(seed), 1, 6, [2, 3])
  +rhs = RZ.rz_input(T.Tensor.ar(lhs), 2, 6, [3, 2])
  +val = T.tn_mul(MX.mxw_reshape.go(lhs, [2, 1, 3]),
                  MX.mxw_permute.go(MX.mxw_reshape.go(rhs, [1, 3, 2]), [0, 2, 1]))
  # THE REDUCE FIRST AND THE ARENA FROM IT: the record's arena must hold the REDUCE's node,
  # or `mt_red` names an index that arena never minted.
  +red = RZ.rz_reduce(val)
  # THE OPERANDS ARE RE-READ OUT OF THE ARENA THE GRADIENT WILL LIVE IN, and for `rhs` that is
  # not a formality: `T.tn_mul` merges its SECOND operand's arena into its first's and remaps the
  # second's ids (`uop/ops.bend`'s `Merge.go`), so `T.Tensor.u(rhs)` names a POSITION IN A MERGE
  # THAT NEVER RAN -- MEASURED in this graph, index 15 is `val`'s own `(2,1,3)` reshape of the
  # LEFT operand, and a walk told that the right operand lives at 15 hands back the LEFT one's
  # gradient. `mxw_reshape.go` interns (`UOp.make` -> `intern.find`), so re-reading a shape the
  # arena already holds MINTS NOTHING: the graph and every forward row are unchanged.
  +ar = T.Tensor.ar(red)
  +lhs2 = RZ.rz_input(ar, 1, 6, [2, 3])
  +rhs2 = RZ.rz_input(ar, 2, 6, [3, 2])
  MT{ar, T.Tensor.u(lhs2), T.Tensor.u(rhs2), T.Tensor.u(red), T.Tensor.u(seed)}

def gslot_v.of(s: Maybe<&2, G.GSlot>, dflt: U32) -> U32:
  match s:
    case Some{sl}: G.GSlot.v_of(sl)
    case None{}: dflt

def gslot_v(g: G.Grads, +t: U32, dflt: U32) -> U32: gslot_v.of(G.gslot(g, t), dflt)

def gq_of(+ar: O.Arena, red: U32, seed: U32, lhs: U32, rhs: U32, +src: U32, +ds: List<&2, U32>) -> GQ:
  +cs = G.compute_gradient(red, seed, [lhs, rhs], ar)
  +gr = G.CState.g_of(cs)
  +g = gslot_v(gr, src, src)
  +d = RZ.rz_input(G.CState.ar_of(cs), 8, 6, ds)
  +aft = RZ.rz_after(d, T.tn_new(T.Tensor.ar(d), g))
  +s = RZ.rz_sink(O.Found.ar(aft), O.Found.i(aft))
  GQ{O.Found.i(s), O.Found.ar(s)}

# `dA = 1(2,2) @ B^T`, into a 2x3 destination.
def gq() -> GQ:
  +m = fwd.steps()
  gq_of(mt_ar(m), mt_red(m), mt_seed(m), mt_lhs(m), mt_rhs(m), mt_lhs(m), [2, 3])

# `dB = A^T @ 1(2,2)`, into a 3x2 destination. The shaped edge from `val`'s (1,2,3) right
# source down to this (3,2) operand is a RESHAPE of the (1,3,2) gradient, and the REDUCE that
# makes it is the one over the MUL's axis 0 -- `broadcast_axes((1,2,3), (2,2,3))` is `(0,)`,
# which is the same axis CPython reduces. The row MEASURES the arithmetic, not which predicate
# `cg_edge` uses for a lower-rank source: both answer the same 5 5 7 7 9 9 here, because the
# leading axis of this gradient is 1 and a sum over it is the identity.
def gq_rhs() -> GQ:
  +m = fwd.steps()
  gq_of(mt_ar(m), mt_red(m), mt_seed(m), mt_lhs(m), mt_rhs(m), mt_rhs(m), [3, 2])

def bwd.kernel(+q: GQ) -> D.Kernel:
  +r = RZ.rz_rebuild(RZ.RZProg{gq_ar(q), gq_sink(q)}, False{}, False{})
  +k = P.rr_kernel_graph(RZ.RZProg.ar(r), RZ.RZProg.sink(r))
  F.build_sink(O.Found.ar(k), O.Found.i(k))

# THE GRAD KERNEL'S ARGUMENTS, in its signature's order: the grad output, then the operand the
# grad reads, then the seed. `gates/exec-gate.py`'s `bwd_sizes`/`dbr_sizes` rows pin the widths.
def bwd.bufs() -> String:
  String.concat([le4s(zeros6()), String.concat([le4s(B()), le4s(ONES())])])

def bwd_rhs.bufs() -> String:
  String.concat([le4s(zeros6()), String.concat([le4s(A(False{})), le4s(ONES())])])

# ---- 3. ONE ADAM STEP, `LAMB._step` (optim.py:161-179) from optim.bend's own defs:
# m' = op_mstep, v' = op_vstep, m_hat = op_mhat, v_hat = op_vhat,
# up = m_hat / (sqrt(v_hat) + eps), scaled = op_lamb_up(up, r=1, lr), new_p = op_apply(p, scaled).
# THE WEIGHT-DECAY TERM IS ABSENT ON PURPOSE: `+ self.wd * t.detach()` with wd = 0.0 is
# exactly 0 added to a finite tensor, so the number is identical, but the DETACH node itself
# cannot be built -- the port has no runnable "remove DETACH" rewrite (prepare.py:207) and
# `renderer/cstyle.bend` answers `UNHANDLED(Ops.DETACH)`. Named, not stubbed.
def adam(grads: List<&2, U32>) -> RZ.RZProg:
  +ar0 = O.Arena.empty()
  +p = RZ.rz_input(ar0, 0, 6, [2, 3])
  +g = RZ.rz_input(T.Tensor.ar(p), 1, 6, [2, 3])
  +m = RZ.rz_input(T.Tensor.ar(g), 2, 6, [2, 3])
  +v = RZ.rz_input(T.Tensor.ar(m), 3, 6, [2, 3])
  +b1t = RZ.rz_input(T.Tensor.ar(v), 4, 1, [1])
  +b2t = RZ.rz_input(T.Tensor.ar(b1t), 5, 1, [1])
  +m1 = OP.op_mstep(T.Tensor.ar(b2t), T.Tensor.u(m), T.Tensor.u(g), 0.9)
  +v1 = OP.op_vstep(T.Tensor.ar(m1), T.Tensor.u(v), T.Tensor.u(g), 0.999)
  +mh = OP.op_mhat(T.Tensor.ar(v1), T.Tensor.u(m1), T.Tensor.u(b1t))
  +vh = OP.op_vhat(T.Tensor.ar(mh), T.Tensor.u(v1), T.Tensor.u(b2t))
  +sq = OP.op_sqrt(T.tn_wrap_uop(T.Tensor.ar(vh), T.Tensor.u(vh)))
  +eps = OP.op_f32(T.Tensor.ar(sq), 0.00000001)
  +den = OP.op_add(sq, eps)
  +div = OP.op_div_t(T.tn_wrap_uop(T.Tensor.ar(mh), T.Tensor.u(mh)),
                     T.tn_wrap_uop(T.Tensor.ar(den), T.Tensor.u(den)))
  +lr = OP.op_f32(T.Tensor.ar(div), 0.001)
  +one = OP.op_f32(T.Tensor.ar(lr), 1.0)
  +sc = OP.op_lamb_up(T.tn_wrap_uop(T.Tensor.ar(div), T.Tensor.u(div)), one, lr)
  +np = OP.op_apply(T.tn_wrap_uop(T.Tensor.ar(sc), T.Tensor.u(p)), T.Tensor.u(sc))
  +dst = RZ.rz_input(T.Tensor.ar(np), 9, 6, [2, 3])
  +aft = RZ.rz_after(dst, T.tn_wrap_uop(T.Tensor.ar(dst), T.Tensor.u(np)))
  +s = RZ.rz_sink(O.Found.ar(aft), O.Found.i(aft))
  RZ.RZProg{O.Found.ar(s), O.Found.i(s)}

def adam.kernel(+q: RZ.RZProg) -> D.Kernel:
  +r = RZ.rz_rebuild(q, False{}, False{})
  +k = P.rr_kernel_graph(RZ.RZProg.ar(r), RZ.RZProg.sink(r))
  F.build_sink(O.Found.ar(k), O.Found.i(k))

# `pnew = p - lr*up`'s arguments, in the signature's order: the new parameter, then
# p, m, g, b1_t, v, b2_t -- read off the rendered signature (`data0_6, data1_6, ..., data4_1,
# data5_6, data6_1`), which is the row `sizes` pins.
def adam.bufs(+grads: List<&2, U32>) -> String:
  String.concat([le4s(zeros6()),
    String.concat([le4s(A(False{})),
      String.concat([le4s(HALFM()),
        String.concat([le4s(grads),
          String.concat([le4s(B1T()),
            String.concat([le4s(QUARTERV()), le4s(B2T())])])])])])])

# ---- THE RUN, CHAINED: forward -> backward -> adam, each buffer 0 feeding the next. ----
def stage3(m: Result<&1, &1, U32 & String, String>) -> IO(Unit):
  match m:
    case Done{value}: rows.n("pnew", words(value, 6n), 6n)
    case Fail{(code, msg)}: row("adam_fail", String.concat([U32.show(code), "|", msg]))

def stage2(+grads: List<&2, U32>) -> IO(Unit):
  +k : D.Kernel = adam.kernel(adam(grads))
  do IO<Unit>:
    Unit <- row("adam_sizes", F.Kernel.sizes(k))
    IO.bind(Result<&1, &1, U32 & String, String>, Unit,
      F.run_kernel(k, adam.bufs(grads), cc(), arch()), stage3)

def stage_r(m: Result<&1, &1, U32 & String, String>, +grads: List<&2, U32>) -> IO(Unit):
  match m:
    case Done{+value}:
      IO.bind(Unit, Unit, rows.n("db", words(value, 6n), 6n), _ => stage2(grads))
    case Fail{(code, msg)}: row("dbr_fail", String.concat([U32.show(code), "|", msg]))

def run_dbr(+grads: List<&2, U32>) -> IO(Unit):
  +q : GQ = gq_rhs()
  +k : D.Kernel = bwd.kernel(q)
  do IO<Unit>:
    Unit <- row("dbr_sizes", F.Kernel.sizes(k))
    IO.bind(Result<&1, &1, U32 & String, String>, Unit,
      F.run_kernel(k, bwd_rhs.bufs(), cc(), arch()), m => stage_r(m, grads))

def stage1(m: Result<&1, &1, U32 & String, String>) -> IO(Unit):
  match m:
    case Done{+value}:
      IO.bind(Unit, Unit, rows.n("gra", words(value, 6n), 6n),
        _ => run_dbr(words(value, 6n)))
    case Fail{(code, msg)}: row("bwd_fail", String.concat([U32.show(code), "|", msg]))

def run_bwd() -> IO(Unit):
  +q : GQ = gq()
  +k : D.Kernel = bwd.kernel(q)
  do IO<Unit>:
    Unit <- row("bwd_sizes", F.Kernel.sizes(k))
    IO.bind(Result<&1, &1, U32 & String, String>, Unit,
      F.run_kernel(k, bwd.bufs(), cc(), arch()), stage1)

def mut_of(m: Maybe<&1, String>) -> Bool:
  match m:
    case Some{s}: String.eq(s, "mut")
    case None{}: False{}

def stage0(m: Result<&1, &1, U32 & String, String>) -> IO(Unit):
  match m:
    case Done{+value}:
      IO.bind(Unit, Unit, rows.n("out", words(value, 4n), 4n), _ => run_bwd())
    case Fail{(code, msg)}: row("fwd_fail", String.concat([U32.show(code), "|", msg]))

def main() -> IO(Unit):
  do IO<Unit>:
    as : List<&1, String> <- IO.args()
    +is_mut : Bool = mut_of(List.get(&1, String, as, 1n))
    +k : D.Kernel = fwd.kernel()
    Unit <- row("sizes", F.Kernel.sizes(k))
    IO.bind(Result<&1, &1, U32 & String, String>, Unit,
      F.run_kernel(k, fwd.bufs(is_mut), cc(), arch()), stage0)
