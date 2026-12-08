# shaders/ripple.bend -- THE WAVE EQUATION, AS A PORT TENSOR PROGRAM, AND RENDERED TO
# WGSL BY THE PORT's OWN WGSL LANE.
#
# THE COMPUTATION IS THE ONE IN THE QUESTION: the 2-D wave equation on a grid, integrated
# with Verlet:
#
#   u_next = (2*u_curr - u_prev) + waveSpeed * laplacian,  laplacian = L+R+U+D - 4*u
#   u_next *= damping
#   and a drop: where the mask says so, u_next = 1
#
# AND EVERY PART OF IT IS A THING THE PORT ALREADY HAS:
#
#   * THE FOUR NEIGHBOUR READS ARE **MOVEMENT OPS** -- `pad` THEN `shrink` -- WHICH IS THE
#     SAME TRICK THE SHADER's `fwidth` USES (`shaders/shader.bend`'s `sh_right`/`sh_down`).
#     There is no "sample a neighbour" op and there does not have to be one: a neighbour is
#     a slice of a padded tensor.
#   * `where` IS `ew_where` (`mixin/elementwise.bend`) AND `ew_masked_fill` IS
#     `mask.where(value, self)` -- THE DROP, EXACTLY.
#   * `maximum` IS `ew_maximum` AND THERE IS NO `Ops.MIN` IN UPSTREAM EITHER.
#
# THE BOUNDARY DIFFERS FROM THE QUESTION'S AND THE DIFFERENCE IS NAMED: THE QUESTION CLAMPS
# THE NEIGHBOUR (`max(coord.x - 1, 0)`) AND `pad` ZERO-FILLS, SO THE EDGE IS A ZERO BORDER
# AND NOT A CLAMPED ONE. IT IS THE SAME CHOICE THE SHADER's `fwidth` MAKES.
#
# THE RENDER IS THE PORT's: `codegen/rangeify.bend`'s rangeify (so the `PAD`s AND THE
# `SHRINK`s BECOME RANGE ARITHMETIC AND NO `PAD` SURVIVES), then
# `renderer/wgsl.bend`'s `render_kernel` (so the WGSL IS THE PORT's WGSL AND NOT A COPY OF
# IT). THE RESULT IS A `@compute` SHADER WITH `var<storage,read_write>` BINDINGS -- WHICH
# IS WHAT A BROWSER'S WebGPU RUNS.

import Base
import ../tinybendygrad/uop/ops.bend as O
import ../tinybendygrad/uop/fold.bend as F
import ../tinybendygrad/uop/render.bend as R
import ../tinybendygrad/helpers.bend as H
import ../tinybendygrad/LAWS/spec.bend as S
import ../tinybendygrad/tensor.bend as T
import ../tinybendygrad/mixin/creation.bend as CR
import ../tinybendygrad/mixin/elementwise.bend as E
import ../tinybendygrad/mixin/movement.bend as MX

# THE GRID. 16x16 IS THE SAME SIZE AS THE SHADER's CANVAS, AND A POWER OF TWO.
def RP_N() -> U32: 16

def RP_SZ() -> U32: 256

# `waveSpeed` MUST BE <= 0.5 FOR THE EXPLICIT INTEGRATION TO STABLE.
def RP_SPEED() -> F32: 0.25

def RP_DAMP() -> F32: 0.995

# A BUFFER AND NOT AN ALLOC: THE WGSL LANE BINDS A GLOBAL BUFFER AS
# `var<storage,read_write>` AND THE PORT's Tensor PATH HAS NO ALLOC AT REALIZE TIME
# (`engine/realize.bend`'s OWN POINT 2 SAYS SO). THE SLOT IS THE BUFFER's NUMBER AND
# THE BINDING ORDER IS THE KERNEL's CALL's SRCS.
def rp_buf(+ar: O.Arena, slot: U32) -> T.Tensor:
  +b = O.UOp.new_buffer(ar, S.D1{0}, RP_SZ(), S.single(), Some{slot})
  MX.mxw_reshape.go(MX.mxw_buf.of(O.Found.ar(b), b), [RP_N(), RP_N()])

# THE NEIGHBOURS. `mxw_pad` TAKES UPSTREAM's PAIR FORM: THE FIRST LIST IS THE OFFSETS AND
# THE SECOND IS THE ENDs, WITH `END = s + before + after` (`mixin/movement.bend`'s OWN
# HEADER). `mxw_shrink` TAKES (OFFSET, SIZE) -- THE ASYMMETRY IS UPSTREAM's
# (`movement.py:192-212`) AND GETTING IT BACKWARDS MAKES A SHRINK's ANSWER THE OFFSET.
#
# THE AXIS ORDER IS (H, W): `sh_right` PADS THE **SECOND** LIST's SECOND ENTRY.
#
# AND THE TWO HALVES ARE NOT SYMMETRIC, WHICH IS THE WHOLE POINT: A `pad` PUTS THE ZEROS
# ON ONE SIDE AND A `shrink` PICKS THE WINDOW. THE RIGHT NEIGHBOUR PADS AT THE END AND
# PICKS THE WINDOW ONE STEP IN (`offset=1`), THE LEFT NEIGHBOUR PADS AT THE START AND
# PICKS THE WINDOW WHERE IT IS (`offset=0`) -- AND WITH `offset=1` ON BOTH, THE LEFT
# NEIGHBOUR READS **THE CURRENT CELL** (MEASURED: THE RIPPLE SPREAD ONLY RIGHT AND DOWN).
def rp_right(+t: T.Tensor) -> T.Tensor:
  MX.mxw_shrink(MX.mxw_pad(t, [0, 0], [16, 17]), [0, 1], [16, 16])
def rp_left(+t: T.Tensor) -> T.Tensor:
  MX.mxw_shrink(MX.mxw_pad(t, [0, 1], [16, 17]), [0, 0], [16, 16])

def rp_down(+t: T.Tensor) -> T.Tensor:
  MX.mxw_shrink(MX.mxw_pad(t, [0, 0], [17, 16]), [1, 0], [16, 16])

def rp_up(+t: T.Tensor) -> T.Tensor:
  MX.mxw_shrink(MX.mxw_pad(t, [1, 0], [17, 16]), [0, 0], [16, 16])

# THE STEP. `curr` IS READ FIVE TIMES (THE FOUR NEIGHBOURS AND THE CENTRE) AND `prev` ONCE.
#
# THE ELEMENTWISE MIXIN's SHAPE: `ew_add` AND `ew_sub` TAKE A TENSOR AND AN `Ew` (A TENSOR
# WRAPPED IN `ETen` OR A CONST IN `ECon`), AND `ew_mul2` IS THE TWO-TENSOR FORM. `ew_where`
# TAKES THE CONDITION AS ITS FIRST ARGUMENT -- "the CONDITION is `self`, NOT the promoted
# `ufix(x)`" (`mixin/elementwise.bend`'s OWN COMMENT) -- so THE DROP IS
# `ew_where(hit, 1.0, next)`.
def rp_step(+prev: T.Tensor, +curr: T.Tensor, +mask: T.Tensor) -> T.Tensor:
  +l = rp_left(curr)
  +r = rp_right(curr)
  +dn = rp_down(curr)
  +up = rp_up(curr)
  +s1 = E.ew_add(l, E.ETen{r}, False{})
  +s2 = E.ew_add(dn, E.ETen{up}, False{})
  +sum = E.ew_add(s1, E.ETen{s2}, False{})
  +c4 = E.ew_mul(curr, E.ECon{O.CFloat{4.0}}, False{})
  +lap = E.ew_sub(sum, E.ETen{c4}, False{})
  +two = E.ew_mul(curr, E.ECon{O.CFloat{2.0}}, False{})
  +vel = E.ew_sub(two, E.ETen{prev}, False{})
  +sp = E.ew_mul(lap, E.ECon{O.CFloat{RP_SPEED()}}, False{})
  +acc = E.ew_add(vel, E.ETen{sp}, False{})
  +damped = E.ew_mul(acc, E.ECon{O.CFloat{RP_DAMP()}}, False{})
  # THE DROP: `mask.where(1, self)` -- THE MASK IS A FIELD OF 0.0 AND 1.0 THAT THE BROWSER
  # UPLOADS, SO THE DROP FOLLOWS THE MOUSE WITHOUT A UNIFORM IN THE KERNEL.
  +hit = E.ew_gt(mask, E.ECon{O.CFloat{0.0}})
  E.ew_where(hit, E.ECon{O.CFloat{1.0}}, E.ETen{damped})

# THE PROGRAM: THREE INPUTS (prev, curr, mask) AND ONE OUTPUT (next), AND THE ARENA RULE
# HOLDS AT EVERY STEP (EACH BUFFER IS CREATED FIRST AND THE NEXT ONE LIVES IN ITS ARENA).
# THE ORDER MATTERS AND IT IS THE ARENA RULE: THE VALUE IS BUILT **BEFORE** THE OUTPUT
# BUFFER, BECAUSE THE STORE LIVES IN THE OUTPUT BUFFER's ARENA AND THAT ARENA MUST
# CONTAIN THE VALUE's NODES. THE VALUE MINTED AFTER THE OUTPUT BUFFER IS NOT IN THE
# SNAPSHOT THE STORE IS BUILT WITH, AND THE STORE THEN READS A NODE THAT IS NOT THERE --
# MEASURED: THE VALUE CAME OUT AS A `NOOP`.
def rp_prog() -> O.Found:
  +ar = O.Arena.empty()
  +prev = rp_buf(ar, 0)
  +curr = rp_buf(T.Tensor.ar(prev), 1)
  +mask = rp_buf(T.Tensor.ar(curr), 2)
  +val = rp_step(prev, curr, mask)
  +next = rp_buf(T.Tensor.ar(val), 3)
  +st = T.tn_assign_store(T.Tensor.ar(next), T.Tensor.u(next), T.Tensor.u(val))
  +sk = O.UOp.new(O.Found.ar(st), O.OpsSINK{}, [O.Found.i(st)], O.ANone{}, O.TNone{})
  O.Found{O.Found.ar(sk), O.Found.i(sk)}
