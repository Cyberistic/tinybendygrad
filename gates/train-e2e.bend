# train-e2e.bend -- A MODEL THAT LEARNS, THROUGH THE PORT'S OWN LANE.
# `gates/train-e2e-gate.py` is the harness; `gates/train-e2e-oracle.py` is CPython's answer.
#
# WHAT IT IS. A two-layer MLP in float32 -- x(4,4) -> Linear(4,8) -> relu -> Linear(8,3) ->
# logits(4,3) -- with `cross_entropy` against a soft one-hot target and `mean` reduction, i.e.
# the loss `mixin/loss.bend` ports (op.py:1785). THREE training steps, and each step is
# FORWARD, BACKWARD and ADAM over `codegen -> renderer/cstyle -> runtime/ops_cpu`, the same
# lane `gates/exec-gate.bend` uses: `schedule()` -> `rr_kernel_graph` -> `Cpu.compile` ->
# `jit_loader` -> `Cpu.exec`, and buffer 0 of each run is the next run's input. Nothing is
# typed by hand: the weights the loss kernel reads are the bytes the Adam kernel wrote.
#
# THE GRAPH IS THE PORT'S OWN. `mm` is `engine/realize.bend`'s `rz_matmul` arithmetic --
# reshape/permute/MUL/REDUCE -- the loss is `mixin/loss.bend`'s `ls_cross_entropy`, the
# gradient is `mixin/gradient.bend`'s `compute_gradient`, and the step is `nn/optim.bend`'s
# `op_mstep`/`op_vstep`/`op_mhat`/`op_vhat`/`op_sqrt`/`op_lamb_up`/`op_apply` -- the same
# defs `exec-gate.bend` drives, no re-derivation.
#
# NINE KERNELS, ONE OUTPUT EACH. `Cpu.exec` answers every argument's bytes, so a kernel CAN
# be read at more than one buffer -- but `D.build_sink` compiles the FIRST kernel of the
# scheduled graph and `split_kernels` gives each STORE its own kernel, so a graph with two
# stores silently compiles ONE of them. Hence one store per kernel: loss, dW1, dW2, and for
# each of the two parameters p/m/v. The same nine kernels are re-run every step.
#
# TWO TRAPS THIS DRIVER HAS TO WALK AROUND, BOTH MEASURED IN THIS TREE:
#   1. THE TARGET MUST BE RE-READ FROM THE ARENA THE GRADIENT LIVES IN. `mixin/op.bend`'s
#      `mo_bin` merges its operands' arenas and REMAPS the second's ids, so a uop index held
#      from BEFORE the loss was built names a different node after the merge. MEASURED: with
#      the pre-merge index the walk answers `NONE` for both weights while it emits 9 gradient
#      nodes -- a plausible-looking gradient of the wrong node. `rz_input` interns, so
#      re-reading a buffer the arena already holds mints nothing.
#   2. THE SEED CANNOT BE A `gconst`. MEASURED: `G.gconst(ar, CFloat{1.0})` as the root
#      gradient leaves `grads` at 1 key -- the root's own -- while a one-word BUFFER of the
#      same value propagates 8. So the seed is slot 5, one f32, exactly 1.0.
#
# THE PLANT. `mut` moves W1[0] from 0.25 to 0.75 before step 0, so every row after it moves
# and the comparison is shown to be able to fail.
import Base
import ./exec-gate.bend as E
import ./../tinybendygrad/runtime/device.bend as D
import ./../tinybendygrad/engine/realize.bend as RZ
import ./../tinybendygrad/codegen/rangeify.bend as P
import ./../tinybendygrad/tensor.bend as T
import ./../tinybendygrad/mixin/movement.bend as MX
import ./../tinybendygrad/mixin/op.bend as M
import ./../tinybendygrad/mixin/loss.bend as L
import ./../tinybendygrad/mixin/gradient.bend as G
import ./../tinybendygrad/nn/optim.bend as OP
import ./../tinybendygrad/uop/ops.bend as O
import ./../tinybendygrad/LAWS/spec.bend as S

# ---- THE FIXTURE. Every value is a multiple of 0.125, so its f32 bits are EXACT and the
# oracle's `np.float32(v)` is the same word: a disagreement cannot be the initial data.
# x is (4,4); W1[i][j] = ((i*3+j*5) mod 7 - 3)/8 over 4x8; W2[i][j] = ((i*5+j*2) mod 7 -
# 3)/8 over 8x3; y the soft one-hot target (4,3) -- row i is class i mod 3.
def x0() -> List<&2, U32>:
  [F32.bits(0.25), F32.bits(F32.neg(0.125)), F32.bits(0.125), F32.bits(0.0),
   F32.bits(F32.neg(0.25)), F32.bits(0.25), F32.bits(0.0), F32.bits(0.125),
   F32.bits(0.125), F32.bits(0.0), F32.bits(F32.neg(0.25)), F32.bits(0.25),
   F32.bits(0.0), F32.bits(F32.neg(0.25)), F32.bits(0.25), F32.bits(0.125)]

def w1() -> List<&2, U32>:
  [F32.bits(0.25), F32.bits(F32.neg(0.25)), F32.bits(0.125), F32.bits(F32.neg(0.375)),
   F32.bits(0.0), F32.bits(0.375), F32.bits(F32.neg(0.125)), F32.bits(0.25),
   F32.bits(F32.neg(0.25)), F32.bits(0.125), F32.bits(F32.neg(0.375)), F32.bits(0.0),
   F32.bits(0.375), F32.bits(F32.neg(0.125)), F32.bits(0.25), F32.bits(F32.neg(0.25)),
   F32.bits(0.125), F32.bits(F32.neg(0.375)), F32.bits(0.0), F32.bits(0.375),
   F32.bits(F32.neg(0.125)), F32.bits(0.25), F32.bits(F32.neg(0.25)), F32.bits(0.125),
   F32.bits(F32.neg(0.375)), F32.bits(0.0), F32.bits(0.375), F32.bits(F32.neg(0.125)),
   F32.bits(0.25), F32.bits(F32.neg(0.25)), F32.bits(0.125), F32.bits(F32.neg(0.375))]

# THE PLANT: W1[0] is 0.25 and becomes 0.75.
def w1.mut(is_mut: Bool) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, is_mut,
    List.concat(&2, U32, [[F32.bits(0.75)], List.drop(&2, U32, w1(), 1n)]), w1())

def w2() -> List<&2, U32>:
  [F32.bits(F32.neg(0.125)), F32.bits(F32.neg(0.375)), F32.bits(0.25),
   F32.bits(0.0), F32.bits(F32.neg(0.25)), F32.bits(0.375),
   F32.bits(0.125), F32.bits(F32.neg(0.125)), F32.bits(F32.neg(0.375)),
   F32.bits(0.25), F32.bits(0.0), F32.bits(F32.neg(0.25)),
   F32.bits(0.375), F32.bits(0.125), F32.bits(F32.neg(0.125)),
   F32.bits(F32.neg(0.375)), F32.bits(0.25), F32.bits(0.0),
   F32.bits(F32.neg(0.25)), F32.bits(0.375), F32.bits(0.125),
   F32.bits(F32.neg(0.125)), F32.bits(F32.neg(0.375)), F32.bits(0.25)]

def y() -> List<&2, U32>:
  [F32.bits(1.0), F32.bits(0.0), F32.bits(0.0),
   F32.bits(0.0), F32.bits(1.0), F32.bits(0.0),
   F32.bits(0.0), F32.bits(0.0), F32.bits(1.0),
   F32.bits(1.0), F32.bits(0.0), F32.bits(0.0)]

def seed1() -> List<&2, U32>: [F32.bits(1.0)]

def zeros.go(+n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: zeros.go(p, List.append(&2, U32, acc, [0]))

def zeros(n: Nat) -> List<&2, U32>: zeros.go(n, Nil{})

# ---- THE MODEL, ONE DEF PER GRAPH SHAPE. `dstn` is the size of the destination buffer,
# which is slot 0 in every one of these graphs and is therefore the words `Cpu.exec` answers.
def mm(+rows: U32, +dim: U32, +cols: U32, +lhs: T.Tensor, +rhs: T.Tensor) -> T.Tensor:
  RZ.rz_reduce(T.tn_mul(MX.mxw_reshape.go(lhs, [rows, 1, dim]),
    MX.mxw_permute.go(MX.mxw_reshape.go(rhs, [1, dim, cols]), [0, 2, 1])))

type Net is Data:
  Net{ar: O.Arena, loss: T.Tensor}

def Net.ar(n: Net) -> O.Arena: match n: case Net{ar, loss}: ar
def Net.loss(n: Net) -> T.Tensor: match n: case Net{ar, loss}: loss

def dabs(+lo: T.Tensor, +y: T.Tensor) -> T.Tensor:
  +d = T.tn_sub(lo, y)
  T.tn_maximum(d, T.tn_neg(d))

# THE LOSS CANDIDATES, and the KIND is measured rather than assumed: `--sizes` prints the
# kernel every candidate schedules, and `gates/artifacts/train-e2e/<kind>.sizes` records it.
# 0 `mean((logits-y)^2)`  1 `sum((logits-y)^2)`  2 `binary_crossentropy_logits` mean
# 3 `mean(|logits-y|)`    4 `cross_entropy` (soft one-hot), the task's first choice
def loss.k(kind: U32, +sq: T.Tensor, +y: T.Tensor, +lo: T.Tensor) -> T.Tensor:
  match kind:
    case 0: M.mo_mean(False{}, sq, M.mo_ax_all(sq))
    case 1: M.mo_sum(False{}, sq, M.mo_ax_all(sq))
    case 2: L.ls_bce_logits(L.LsMean{}, None{}, lo, y)
    case 3: M.mo_mean(False{}, dabs(lo, y), M.mo_ax_all(lo))
    case _: L.ls_cross_entropy(L.LsMean{}, T.Tensor.ar(lo), lo, y, 0.0, S.D1{0})

def net(+dstn: U32, kind: U32) -> Net:
  +dst = RZ.rz_input(O.Arena.empty(), 0, dstn, [dstn])
  +x = RZ.rz_input(T.Tensor.ar(dst), 1, 16, [4, 4])
  +w1 = RZ.rz_input(T.Tensor.ar(x), 2, 32, [4, 8])
  +w2 = RZ.rz_input(T.Tensor.ar(w1), 3, 24, [8, 3])
  +y = RZ.rz_input(T.Tensor.ar(w2), 4, 12, [4, 3])
  +h = T.tn_relu(mm(4, 4, 8, x, w1))
  +lo = mm(4, 8, 3, h, w2)
  +d = T.tn_sub(lo, y)
  +sq = T.tn_mul(d, d)
  +ls = loss.k(kind, sq, y, lo)
  Net{T.Tensor.ar(ls), ls}

def prog.of(+ar: O.Arena, +s: U32) -> RZ.RZProg: RZ.RZProg{ar, s}

def sink.of(+ar: O.Arena, +aft: O.Found) -> RZ.RZProg:
  +s = RZ.rz_sink(ar, O.Found.i(aft))
  prog.of(O.Found.ar(s), O.Found.i(s))

# 1. THE LOSS. Buffer 0 is one word: the mean cross-entropy.
def loss.prog(kind: U32) -> RZ.RZProg:
  +n = net(1, kind)
  +ar = Net.ar(n)
  +dst = RZ.rz_input(ar, 0, 1, [1])
  +v = MX.mxw_reshape.go(Net.loss(n), [1])
  +aft = RZ.rz_after(dst, v)
  sink.of(O.Found.ar(aft), aft)

def gslot_v.of(s: Maybe<&2, G.GSlot>, dflt: U32) -> U32:
  match s:
    case Some{sl}: G.GSlot.v_of(sl)
    case None{}: dflt

def gslot_v(g: G.Grads, +t: U32, dflt: U32) -> U32: gslot_v.of(G.gslot(g, t), dflt)

# 2. ONE PARAMETER'S GRADIENT. Buffer 0 is the gradient of the buffer at `slot`, shaped
# `ds` -- the parameter's own shape, so the STORE and the gradient agree and Adam reads the
# same bytes as a flat `(n,)` vector.
def grad.prog(+dstn: U32, +slot: U32, +ds: List<&2, U32>, kind: U32) -> RZ.RZProg:
  +n = net(dstn, kind)
  +ar = Net.ar(n)
  +seed = RZ.rz_input(ar, 5, 1, [1])
  +w = RZ.rz_input(ar, slot, dstn, ds)
  +cs = G.compute_gradient(T.Tensor.u(Net.loss(n)), T.Tensor.u(seed), [T.Tensor.u(w)], ar)
  +ar2 = G.CState.ar_of(cs)
  +g = gslot_v(G.CState.g_of(cs), T.Tensor.u(w), 0)
  +dst = RZ.rz_input(ar2, 0, dstn, ds)
  +aft = RZ.rz_after(dst, T.tn_new(ar2, g))
  sink.of(O.Found.ar(aft), aft)

# 3. THE ADAM PIECES, `nn/optim.bend`'s own defs, one output each.
# `p' = p + (-1) * (lr * up)`, where `up = mhat / (sqrt(vhat) + eps)`.
def adam_p.prog(+n: U32) -> RZ.RZProg:
  +ar0 = O.Arena.empty()
  +dst = RZ.rz_input(ar0, 0, n, [n])
  +p = RZ.rz_input(T.Tensor.ar(dst), 1, n, [n])
  +m = RZ.rz_input(T.Tensor.ar(p), 2, n, [n])
  +v = RZ.rz_input(T.Tensor.ar(m), 3, n, [n])
  +b1t = RZ.rz_input(T.Tensor.ar(v), 4, 1, [1])
  +b2t = RZ.rz_input(T.Tensor.ar(b1t), 5, 1, [1])
  +mh = OP.op_mhat(T.Tensor.ar(b2t), T.Tensor.u(m), T.Tensor.u(b1t))
  +vh = OP.op_vhat(T.Tensor.ar(mh), T.Tensor.u(v), T.Tensor.u(b2t))
  +sq = OP.op_sqrt(T.tn_wrap_uop(T.Tensor.ar(vh), T.Tensor.u(vh)))
  +eps = OP.op_f32(T.Tensor.ar(sq), 0.00000001)
  +den = OP.op_add(sq, eps)
  +div = OP.op_div_t(T.tn_wrap_uop(T.Tensor.ar(mh), T.Tensor.u(mh)),
                     T.tn_wrap_uop(T.Tensor.ar(den), T.Tensor.u(den)))
  +lr = OP.op_f32(T.Tensor.ar(div), 0.001)
  +one = OP.op_f32(T.Tensor.ar(lr), 1.0)
  +sc = OP.op_lamb_up(T.tn_wrap_uop(T.Tensor.ar(div), T.Tensor.u(div)), one, lr)
  +pn = OP.op_apply(T.tn_wrap_uop(T.Tensor.ar(sc), T.Tensor.u(p)), T.Tensor.u(sc))
  +aft = RZ.rz_after(dst, pn)
  sink.of(O.Found.ar(aft), aft)

# `m' = b1*m + (1-b1)*g`, `optim.py:167`.
def adam_m.prog(+n: U32) -> RZ.RZProg:
  +ar0 = O.Arena.empty()
  +dst = RZ.rz_input(ar0, 0, n, [n])
  +m = RZ.rz_input(T.Tensor.ar(dst), 1, n, [n])
  +g = RZ.rz_input(T.Tensor.ar(m), 2, n, [n])
  +m1 = OP.op_mstep(T.Tensor.ar(g), T.Tensor.u(m), T.Tensor.u(g), 0.9)
  +aft = RZ.rz_after(dst, m1)
  sink.of(O.Found.ar(aft), aft)

# `v' = b2*v + (1-b2)*(g*g)`, `optim.py:168`.
def adam_v.prog(+n: U32) -> RZ.RZProg:
  +ar0 = O.Arena.empty()
  +dst = RZ.rz_input(ar0, 0, n, [n])
  +v = RZ.rz_input(T.Tensor.ar(dst), 1, n, [n])
  +g = RZ.rz_input(T.Tensor.ar(v), 2, n, [n])
  +v1 = OP.op_vstep(T.Tensor.ar(g), T.Tensor.u(v), T.Tensor.u(g), 0.999)
  +aft = RZ.rz_after(dst, v1)
  sink.of(O.Found.ar(aft), aft)

# ---- EVERY KERNEL, BUILT ONCE: the same four steps `exec-gate.bend` takes.
def kof(+q: RZ.RZProg) -> D.Kernel:
  +r = RZ.rz_rebuild(q, False{}, False{})
  +k = P.rr_kernel_graph(RZ.RZProg.ar(r), RZ.RZProg.sink(r))
  D.build_sink(O.Found.ar(k), O.Found.i(k))

# ONE KERNEL RUN. `runrow` prints the row set and answers Unit; `runp` prints the row set
# and answers the words, so a caller that has to hand them on uses them exactly once. A
# failure prints its own row and answers nothing, so a refused kernel is a WRONG ROW and
# never a silence.
def said(+n: Nat, m: Result<&1, &1, U32 & String, String>) -> IO(List<&2, U32>):
  match m:
    case Done{value}:
      +ws = E.words(value, n)
      IO.pure(List<&2, U32>, ws)
    case Fail{(code, msg)}:
      IO.bind(Unit, List<&2, U32>, E.row("exec_fail", String.concat([U32.show(code), "|", msg])),
              _ => IO.pure(List<&2, U32>, Nil{}))

def runrow(+n: Nat, nm: String, +k: D.Kernel, +bufs: String) -> IO(Unit):
  IO.bind(Result<&1, &1, U32 & String, String>, Unit, D.run_kernel(k, bufs, "clang", "arm64"),
          m => IO.bind(List<&2, U32>, Unit, said(n, m), ws => E.rows.n(nm, ws, n)))

def run(+n: Nat, +k: D.Kernel, +bufs: String) -> IO(List<&2, U32>):
  IO.bind(Result<&1, &1, U32 & String, String>, List<&2, U32>,
          D.run_kernel(k, bufs, "clang", "arm64"), m => said(n, m))

def show.rows(+nm: String, +ws: List<&2, U32>, +n: Nat) -> IO(List<&2, U32>):
  IO.bind(Unit, List<&2, U32>, E.rows.n(nm, ws, n), _ => IO.pure(List<&2, U32>, ws))

def runp(+n: Nat, nm: String, +k: D.Kernel, +bufs: String) -> IO(List<&2, U32>):
  IO.bind(Result<&1, &1, U32 & String, String>, List<&2, U32>,
          D.run_kernel(k, bufs, "clang", "arm64"),
          m => IO.bind(List<&2, U32>, List<&2, U32>, said(n, m), ws => show.rows(nm, ws, n)))

# ---- THE STATE. `p` are the two weight matrices FLAT; `m`/`v` are Adam's moments; `b1t`/
# `b2t` are the bias-correction scalars, multiplied by `b1`/`b2` once per step -- the same
# progression CPython's `LAMB._step` gets from `(self.b1_t * self.b1)`.
type St is Data:
  St{p1: List<&2, U32>, p2: List<&2, U32>, m1: List<&2, U32>, m2: List<&2, U32>,
     v1: List<&2, U32>, v2: List<&2, U32>, b1t: F32, b2t: F32}

def St.p1(s: St) -> List<&2, U32>: match s: case St{p1, p2, m1, m2, v1, v2, b1t, b2t}: p1
def St.p2(s: St) -> List<&2, U32>: match s: case St{p1, p2, m1, m2, v1, v2, b1t, b2t}: p2
def St.m1(s: St) -> List<&2, U32>: match s: case St{p1, p2, m1, m2, v1, v2, b1t, b2t}: m1
def St.m2(s: St) -> List<&2, U32>: match s: case St{p1, p2, m1, m2, v1, v2, b1t, b2t}: m2
def St.v1(s: St) -> List<&2, U32>: match s: case St{p1, p2, m1, m2, v1, v2, b1t, b2t}: v1
def St.v2(s: St) -> List<&2, U32>: match s: case St{p1, p2, m1, m2, v1, v2, b1t, b2t}: v2
def St.b1t(s: St) -> F32: match s: case St{p1, p2, m1, m2, v1, v2, b1t, b2t}: b1t
def St.b2t(s: St) -> F32: match s: case St{p1, p2, m1, m2, v1, v2, b1t, b2t}: b2t

# ---- THE BUFFER STRINGS. The order is the SLOT order of each graph above, and the `sizes`
# rows the driver prints pin the widths.
def b_loss(+st: St) -> String:
  String.concat([E.le4s(zeros(1n)), String.concat([E.le4s(x0()),
    String.concat([E.le4s(St.p1(st)), String.concat([E.le4s(St.p2(st)), E.le4s(y())])])])])

def b_grad(+st: St, n: Nat) -> String:
  String.concat([E.le4s(zeros(n)), String.concat([E.le4s(x0()),
    String.concat([E.le4s(St.p1(st)), String.concat([E.le4s(St.p2(st)),
      String.concat([E.le4s(y()), E.le4s(seed1())])])])])])

def b_adam_p(+st: St, +p: List<&2, U32>, +m: List<&2, U32>, +v: List<&2, U32>, n: Nat) -> String:
  String.concat([E.le4s(zeros(n)), String.concat([E.le4s(p),
    String.concat([E.le4s(m), String.concat([E.le4s(v),
      String.concat([E.le4s([F32.bits(St.b1t(st))]), E.le4s([F32.bits(St.b2t(st))])])])])])])

def b_adam_mv(+st: St, +x: List<&2, U32>, +g: List<&2, U32>, n: Nat, is_b1: Bool) -> String:
  String.concat([E.le4s(zeros(n)), String.concat([E.le4s(x), E.le4s(g)])])

def st0(is_mut: Bool) -> St:
  St{w1.mut(is_mut), w2(), zeros(32n), zeros(24n), zeros(32n), zeros(24n), 1.0, 1.0}

# THE NEXT STEP'S SCALARS, and the multiply happens BEFORE the correction is used, so step
# 0 sees `b1` and not 1.0 -- the same order CPython's `_step` runs in.
def st.next(+st: St, +p1: List<&2, U32>, +p2: List<&2, U32>, +m1: List<&2, U32>,
            +m2: List<&2, U32>, +v1: List<&2, U32>, +v2: List<&2, U32>) -> St:
  St{p1, p2, m1, m2, v1, v2, F32.mul(St.b1t(st), 0.9), F32.mul(St.b2t(st), 0.999)}

def pstate(+k: U32, +s2: St, +kp32: D.Kernel, +kp24: D.Kernel) -> IO(St):
  do IO<St>:
    p1 : List<&2, U32> <- runp(32n, String.concat(["w1_", U32.show(U32.add(k, 1)), "_"]),
                               kp32, b_adam_p(s2, St.p1(s2), St.m1(s2), St.v1(s2), 32n))
    p2 : List<&2, U32> <- runp(24n, String.concat(["w2_", U32.show(U32.add(k, 1)), "_"]),
                               kp24, b_adam_p(s2, St.p2(s2), St.m2(s2), St.v2(s2), 24n))
    IO.pure(St, St{p1, p2, St.m1(s2), St.m2(s2), St.v1(s2), St.v2(s2), St.b1t(s2), St.b2t(s2)})

def st.first(+st: St) -> St:
  St{St.p1(st), St.p2(st), St.m1(st), St.m2(st), St.v1(st), St.v2(st),
     F32.mul(St.b1t(st), 0.9), F32.mul(St.b2t(st), 0.999)}

# 0 = train, 1 = `mut` (the plant), 2 = `sizes` (the loss-candidate census).
def sel.of(m: Maybe<&1, String>) -> U32:
  match m:
    case Some{+s}:
      Bool.pick(U32, String.eq(s, "sizes"), 2, Bool.pick(U32, String.eq(s, "mut"), 1, 0))
    case None{}: 0

def mut_of(m: Maybe<&1, String>) -> Bool:
  match m:
    case Some{s}: String.eq(s, "mut")
    case None{}: False{}

# ---- THE LOOP. THREE training steps, each of them the nine kernels in the order
# `loss dW1 dW2 m1 v1 m2 v2 p1 p2`. `p` is applied LAST because `mhat`/`vhat` are the
# moments THIS step produced, which is `optim.py:167-178`'s order inside `_step`. The steps
# are UNROLLED rather than recursed: Bend permits only self-recursion, and a step returning
# the next state has no tail call to make.
type MV is Data:
  MV{m1: List<&2, U32>, m2: List<&2, U32>, v1: List<&2, U32>, v2: List<&2, U32>}

def MV.m1(x: MV) -> List<&2, U32>: match x: case MV{m1, m2, v1, v2}: m1
def MV.m2(x: MV) -> List<&2, U32>: match x: case MV{m1, m2, v1, v2}: m2
def MV.v1(x: MV) -> List<&2, U32>: match x: case MV{m1, m2, v1, v2}: v1
def MV.v2(x: MV) -> List<&2, U32>: match x: case MV{m1, m2, v1, v2}: v2

def mvs(+st: St, +g1: List<&2, U32>, +g2: List<&2, U32>,
        +km32: D.Kernel, +kv32: D.Kernel, +km24: D.Kernel, +kv24: D.Kernel) -> IO(MV):
  do IO<MV>:
    m1 : List<&2, U32> <- run(32n, km32, b_adam_mv(st, St.m1(st), g1, 32n, True{}))
    v1 : List<&2, U32> <- run(32n, kv32, b_adam_mv(st, St.v1(st), g1, 32n, False{}))
    m2 : List<&2, U32> <- run(24n, km24, b_adam_mv(st, St.m2(st), g2, 24n, True{}))
    v2 : List<&2, U32> <- run(24n, kv24, b_adam_mv(st, St.v2(st), g2, 24n, False{}))
    IO.pure(MV, MV{m1, m2, v1, v2})

def finish(+k: U32, +st: St, +mv: MV, +kp32: D.Kernel, +kp24: D.Kernel) -> IO(St):
  pstate(k, St{St.p1(st), St.p2(st), MV.m1(mv), MV.m2(mv), MV.v1(mv), MV.v2(mv),
               F32.mul(St.b1t(st), 0.9), F32.mul(St.b2t(st), 0.999)}, kp32, kp24)

def step(+k: U32, +st: St, +kfl: D.Kernel, +kg1: D.Kernel, +kg2: D.Kernel,
         +kp32: D.Kernel, +km32: D.Kernel, +kv32: D.Kernel,
         +kp24: D.Kernel, +km24: D.Kernel, +kv24: D.Kernel) -> IO(St):
  +s1 = st.first(st)
  do IO<St>:
    Unit <- runrow(1n, String.concat(["loss", U32.show(k)]), kfl, b_loss(s1))
    g1 : List<&2, U32> <- runp(32n, String.concat(["g1_", U32.show(k), "_"]), kg1, b_grad(s1, 32n))
    g2 : List<&2, U32> <- runp(24n, String.concat(["g2_", U32.show(k), "_"]), kg2, b_grad(s1, 24n))
    mv : MV <- mvs(s1, g1, g2, km32, kv32, km24, kv24)
    finish(k, st, mv, kp32, kp24)

def train(+kfl: D.Kernel, +kg1: D.Kernel, +kg2: D.Kernel,
          +kp32: D.Kernel, +km32: D.Kernel, +kv32: D.Kernel,
          +kp24: D.Kernel, +km24: D.Kernel, +kv24: D.Kernel, is_mut: Bool) -> IO(Unit):
  do IO<Unit>:
    s1 : St <- step(0, st0(is_mut), kfl, kg1, kg2, kp32, km32, kv32, kp24, km24, kv24)
    s2 : St <- step(1, s1, kfl, kg1, kg2, kp32, km32, kv32, kp24, km24, kv24)
    s3 : St <- step(2, s2, kfl, kg1, kg2, kp32, km32, kv32, kp24, km24, kv24)
    IO.pure(Unit, Unit{})

# THE LOSS THIS GATE TRAINS WITH. Measured, not assumed: `--sizes` prints every candidate's
# scheduled argument widths, and the CE arm's answer is EMPTY -- `mixin/loss.bend`'s
# `log_softmax` broadcasts a REDUCE result, and this build's `create_schedule` answers NO
# KERNEL for it (see the header).
def kind() -> U32: 1

def sizes.mode() -> IO(Unit):
  do IO<Unit>:
    Unit <- E.row("cand0_sizes", D.Kernel.sizes(kof(loss.prog(0))))
    Unit <- E.row("cand1_sizes", D.Kernel.sizes(kof(loss.prog(1))))
    Unit <- E.row("cand2_sizes", D.Kernel.sizes(kof(loss.prog(2))))
    Unit <- E.row("cand3_sizes", D.Kernel.sizes(kof(loss.prog(3))))
    E.row("cand4_sizes", D.Kernel.sizes(kof(loss.prog(4))))

def go(+mode: U32, +kfl: D.Kernel, +kg1: D.Kernel, +kg2: D.Kernel,
       +kp32: D.Kernel, +km32: D.Kernel, +kv32: D.Kernel,
       +kp24: D.Kernel, +km24: D.Kernel, +kv24: D.Kernel) -> IO(Unit):
  Bool.pick(IO(Unit), U32.is_eq(mode, 2), sizes.mode(),
    train(kfl, kg1, kg2, kp32, km32, kv32, kp24, km24, kv24, U32.is_eq(mode, 1)))

def main() -> IO(Unit):
  +kfl = kof(loss.prog(kind()))
  +kg1 = kof(grad.prog(32, 2, [4, 8], kind()))
  +kg2 = kof(grad.prog(24, 3, [8, 3], kind()))
  +kp32 = kof(adam_p.prog(32))
  +km32 = kof(adam_m.prog(32))
  +kv32 = kof(adam_v.prog(32))
  +kp24 = kof(adam_p.prog(24))
  +km24 = kof(adam_m.prog(24))
  +kv24 = kof(adam_v.prog(24))
  do IO<Unit>:
    as : List<&1, String> <- IO.args()
    mode : U32 = sel.of(List.get(&1, String, as, 1n))
    go(mode, kfl, kg1, kg2, kp32, km32, kv32, kp24, km24, kv24)
    Unit <- E.row("loss_sizes", D.Kernel.sizes(kfl))
    Unit <- E.row("grad32_sizes", D.Kernel.sizes(kg1))
    Unit <- E.row("grad24_sizes", D.Kernel.sizes(kg2))
    Unit <- E.row("adamp32_sizes", D.Kernel.sizes(kp32))
    E.row("adamp24_sizes", D.Kernel.sizes(kp24))
