# shaders/cube.bend -- A ROTATING CUBE, AS A PORT TENSOR PROGRAM, RENDERED TO WGSL BY
# THE PORT's OWN WGSL LANE.
#
#     bin/bend shaders/cube-wgsl.bend > shaders/out/cube.wgsl
#
# IT IS A RAY CASTER: ONE RAY PER PIXEL, THE RAY ENTERS THE CUBE, AND THE CUBE TURNS.
#
# THE CAMERA IS ON THE CUBE's BODY DIAGONAL, AND THAT IS THE WHOLE TRICK OF THE PICTURE: A
# CUBE SEEN STRAIGHT ON SHOWS ONE FLAT FACE AND DOES NOT LOOK LIKE A CUBE AT ALL. THE EYE IS
# AT (ED, ED, -ED) -- THE SAME LINE AS THE CUBE's NEAR CORNER (1, 1, -1) -- SO THE NEAR
# CORNER IS EXACTLY ON THE OPTICAL AXIS AND THE PICTURE IS THE CLASSIC CORNER-ON ONE: A
# HEXAGON WITH THREE FACES MEETING IN ITS MIDDLE.
#
# THE SCREEN IS PERPENDICULAR TO THE OPTICAL AXIS. A SCREEN THAT IS NOT (THE OLD CAMERA's
# SCREEN WAS THE PLANE z = -1, WHICH IS PERPENDICULAR TO z AND NOT TO THE AXIS) SHEARS THE
# PICTURE, AND A SHEARED CUBE DOES NOT LOOK LIKE A CUBE.
#
# EVERY PART OF IT IS THE PORT's OWN:
#   * THE RAY IS ELEMENTWISE ARITHMETIC (`ew_mul`, `ew_add`, `ew_sub`, `ew_div`).
#   * THE SLAB TEST IS `ew_maximum` AND `ew_neg`: THERE IS NO `Ops.MIN` IN UPSTREAM EITHER,
#     AND `min(a,b)` IS `-max(-a,-b)`.
#   * THE FACE IS CHOSEN WITH `ew_where`, AND THE SHADE IS A DOT PRODUCT.
#   * THE PIXEL COORDINATES AND THE TURN COME IN OVER BUFFERS, AND THE REASON IS MEASURED:
#     A GRID BUILT IN THE TENSOR PROGRAM DOES NOT REACH THE GPU -- THE PORT's WGSL LANE
#     ANSWERS `UNHANDLED(Ops.STACK)` FOR A STACK OF CONSTANTS, AND A ONE-ELEMENT
#     BROADCAST READ COMES OUT WITH AN EMPTY INDEX (`data1_1[]`). THE CIRCLE's C RUNNER
#     FILLS ITS GRID THE SAME WAY.
#
# THE MATH, IN ONE PARAGRAPH. THE EYE IS AT E = (ED, ED, -ED) AND LOOKS AT THE CUBE's
# CENTRE, WHICH IS THE ORIGIN. THE SCREEN IS PERPENDICULAR TO THE AXIS, AND A PIXEL AT
# (col, row) IS THE OFFSET (u, v) = ((col - HALF) * K, -(row - HALF) * K) FROM THE AXIS (THE
# SCREEN's y GOES DOWN AND THE WORLD's y GOES UP), AND THE RAY's DIRECTION IS
# `a + u * right + v * up` -- THE AXIS DIRECTION `a` PLUS THE PIXEL's OFFSET IN THE
# SCREEN's BASIS. THE RAY STARTS AT THE EYE. THE SLAB TEST AGAINST THE BOX [-1, 1]^3: FOR
# EACH AXIS THE RAY CROSSES THE TWO PLANES, AND THE NEAR AND THE FAR OF THE TWO CROSSINGS
# ARE THE SLAB's ENDS, AND THE RAY HITS THE CUBE IFF THE THREE SLABS OVERLAP.
#
# `shaders/cube-reference.py` IS THE SAME MATH IN PYTHON, AND `shaders/cube-gate.py`
# COMPARES THE TWO CELL FOR CELL.

import Base
import ../tinybendygrad/uop/ops.bend as O
import ../tinybendygrad/helpers.bend as H
import ../tinybendygrad/LAWS/spec.bend as S
import ../tinybendygrad/tensor.bend as T
import ../tinybendygrad/mixin/creation.bend as CR
import ../tinybendygrad/mixin/elementwise.bend as E
import ../tinybendygrad/mixin/movement.bend as MX

# THE IMAGE IS 32x32 AND THE KERNEL IS **SERIAL** (THE PORT's LOOP NEST IS ONE NEST OVER
# THE WHOLE IMAGE), SO THE ENTIRE PICTURE IS ONE INVOCATION.
def N() -> U32: 32

def SZ() -> U32: 1024

# THE SCREEN: THE HALF-WIDTH IN PIXELS, AND THE SCALE. K IS THE TANGENT OF THE FRAME's
# HALF-ANGLE PER PIXEL, SO A PIXEL's OFFSET IN THE SCREEN IS K TIMES ITS DISTANCE FROM THE
# CENTRE. THE CUBE's HEXAGON SPANS 30 OF THE 32 PIXELS AT THIS K (MEASURED).
def HALF() -> F32: 15.5

def K() -> F32: 0.0145

# THE EYE, ON THE BODY DIAGONAL.
def ED() -> F32: 4.0

# THE BASIS. THE AXIS POINTS AT THE CUBE's CENTRE, `right` IS HORIZONTAL AND PERPENDICULAR
# TO IT, AND `up` IS THE WORLD's UP PROJECTED ONTO THE SCREEN.
# AX = -1/sqrt(3), AY = -1/sqrt(3), AZ = 1/sqrt(3); RX = 1/sqrt(2), RY = -1/sqrt(2), RZ = 0;
# UX = 1/sqrt(6), UY = 1/sqrt(6), UZ = 2/sqrt(6).
def AX() -> F32: F32.neg(0.5773502691896258)

def AY() -> F32: F32.neg(0.5773502691896258)

def AZ() -> F32: 0.5773502691896258

def RX() -> F32: 0.7071067811865476

def RY() -> F32: F32.neg(0.7071067811865476)

def UX() -> F32: 0.4082482904638631

def UY() -> F32: 0.4082482904638631

def UZ() -> F32: 0.8164965809277261

# THE LIGHT, ON THE CAMERA's SIDE AND UP AND TO THE RIGHT, SO ALL THREE VISIBLE FACES (+x,
# +y, -z) ARE LIT. THE OLD LIGHT WAS BEHIND THE CUBE AND LIT ONLY THE HIDDEN FACES, WHICH
# IS WHY THE SIDE FACES WERE BLACK.
def LX() -> F32: 0.5

def LY() -> F32: 0.35

def LZ() -> F32: F32.neg(0.79)

# THE TINT PER FACE. THE TINTS ARE FAR APART AND THE DIFFUSE's CONTRIBUTION IS SMALL, SO
# THE THREE FACES NEVER OVERLAP IN THE VALUE AND THE PAGE's PALETTE CAN TELL THEM APART.
def TINT_X() -> F32: 0.2

def TINT_Y() -> F32: 0.5

def TINT_Z() -> F32: 0.8

def DIFFUSE() -> F32: 0.15

# A BUFFER, AND NOT AN ALLOC: THE WGSL LANE BINDS A GLOBAL BUFFER AS
# `var<storage,read_write>` AND THE PORT's Tensor PATH HAS NO ALLOC AT REALIZE TIME.
def cube_buf(+ar: O.Arena, slot: U32, size: U32) -> T.Tensor:
  +b = O.UOp.new_buffer(ar, S.D1{0}, size, S.single(), Some{slot})
  MX.mxw_buf.of(O.Found.ar(b), b)

# A BUFFER AS AN IMAGE: THE COORDINATES AND THE TURN ARE PER CELL, SO THEY ARE READ THE
# WAY THE RIPPLE READS ITS MASK (THE READ's INDEX COMES FROM THE RANGEIFY, NOT FROM THE
# TENSOR PROGRAM).
def cube_pixels(+ar: O.Arena, slot: U32) -> T.Tensor:
  MX.mxw_reshape.go(cube_buf(ar, slot, SZ()), [N(), N()])

# THE COORDINATES: `col` ALONG THE SECOND AXIS AND `row` ALONG THE FIRST. THE SCREEN's y
# GOES DOWN AND THE WORLD's y GOES UP, SO `row` IS NEGATED.
type Grid is Data:
  Grid{ar: O.Arena, col: T.Tensor, row: T.Tensor}


def Grid.col(x: Grid) -> T.Tensor:
  match x:
    case Grid{ar, col, row}: col

def Grid.row(x: Grid) -> T.Tensor:
  match x:
    case Grid{ar, col, row}: row

def cube_grid(+ar: O.Arena) -> Grid:
  +col = cube_pixels(ar, 1)
  +row = cube_pixels(ar, 2)
  Grid{T.Tensor.ar(col), col, row}

# THE PIXEL's OFFSET IN THE SCREEN: `u` TO THE RIGHT AND `v` UP, AND BOTH ARE THE PIXEL's
# DISTANCE FROM THE CENTRE TIMES K.
def cube_off(+t: T.Tensor, sign: F32) -> T.Tensor:
  E.ew_mul(E.ew_sub(t, E.ECon{O.CFloat{HALF()}}, False{}), E.ECon{O.CFloat{F32.mul(sign, K())}}, False{})

# THE CAMERA: THE EYE AND THE RAY, BOTH TURNED BY -theta ABOUT z SO THAT THE CUBE's FRAME
# IS THE WORLD's FRAME TURNED THE OTHER WAY. THE z OF BOTH IS CONSTANT (THE TURN IS ABOUT
# z), SO THE Cam CARRIES NO oz.
type Cam is Data:
  Cam{ar: O.Arena, ox: T.Tensor, oy: T.Tensor, rx: T.Tensor, ry: T.Tensor, rz: T.Tensor}


def Cam.ox(x: Cam) -> T.Tensor:
  match x:
    case Cam{ar, ox, oy, rx, ry, rz}: ox

def Cam.oy(x: Cam) -> T.Tensor:
  match x:
    case Cam{ar, ox, oy, rx, ry, rz}: oy

def Cam.rx(x: Cam) -> T.Tensor:
  match x:
    case Cam{ar, ox, oy, rx, ry, rz}: rx

def Cam.ry(x: Cam) -> T.Tensor:
  match x:
    case Cam{ar, ox, oy, rx, ry, rz}: ry

def Cam.rz(x: Cam) -> T.Tensor:
  match x:
    case Cam{ar, ox, oy, rx, ry, rz}: rz

def cube_cam(+ar: O.Arena, +col: T.Tensor, +row: T.Tensor, +c: T.Tensor, +s: T.Tensor) -> Cam:
  +u = cube_off(col, 1.0)
  +v = cube_off(row, F32.neg(1.0))
  # THE RAY's DIRECTION: THE AXIS, PLUS THE PIXEL's OFFSET IN THE SCREEN's BASIS. THE
  # `right` VECTOR HAS NO z COMPONENT, SO THE z COMPONENT IS THE AXIS PLUS `v * up`.
  +u_rx = E.ew_mul(u, E.ECon{O.CFloat{RX()}}, False{})
  +v_ux = E.ew_mul(v, E.ECon{O.CFloat{UX()}}, False{})
  +u_ry = E.ew_mul(u, E.ECon{O.CFloat{RY()}}, False{})
  +v_uy = E.ew_mul(v, E.ECon{O.CFloat{UY()}}, False{})
  +v_uz = E.ew_mul(v, E.ECon{O.CFloat{UZ()}}, False{})
  +dx = E.ew_add(E.ew_add(u_rx, E.ECon{O.CFloat{AX()}}, True{}), E.ETen{v_ux}, False{})
  +dy = E.ew_add(E.ew_add(u_ry, E.ECon{O.CFloat{AY()}}, True{}), E.ETen{v_uy}, False{})
  +dz = E.ew_add(v_uz, E.ECon{O.CFloat{AZ()}}, True{})
  # THE EYE AND THE DIRECTION ARE BOTH TURNED BY -theta ABOUT z.
  +ox = E.ew_add(E.ew_mul(c, E.ECon{O.CFloat{ED()}}, False{}),
    E.ETen{E.ew_mul(s, E.ECon{O.CFloat{ED()}}, False{})}, False{})
  +oy = E.ew_sub(E.ew_mul(c, E.ECon{O.CFloat{ED()}}, False{}),
    E.ETen{E.ew_mul(s, E.ECon{O.CFloat{ED()}}, False{})}, False{})
  +rx = E.ew_add(E.ew_mul(c, E.ETen{dx}, False{}), E.ETen{E.ew_mul(s, E.ETen{dy}, False{})}, False{})
  +ry = E.ew_sub(E.ew_mul(c, E.ETen{dy}, False{}), E.ETen{E.ew_mul(s, E.ETen{dx}, False{})}, False{})
  Cam{T.Tensor.ar(ox), ox, oy, rx, ry, dz}

# min(a, b) WITHOUT A MIN OP: `-max(-a, -b)`.
def cube_min(+a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  E.ew_neg(E.ew_maximum(E.ew_neg(a), E.ETen{E.ew_neg(b)}, False{}))

# THE SLAB OF ONE AXIS: THE RAY CROSSES THE TWO PLANES OF THE BOX, AT t = (-1-o)/d AND
# t = (1-o)/d, AND THE NEAR AND THE FAR OF THE TWO CROSSINGS ARE THE SLAB's ENDS.
type Slab is Data:
  Slab{ar: O.Arena, near: T.Tensor, far: T.Tensor}


def Slab.near(x: Slab) -> T.Tensor:
  match x:
    case Slab{ar, near, far}: near

def Slab.far(x: Slab) -> T.Tensor:
  match x:
    case Slab{ar, near, far}: far

def cube_slab(+o: T.Tensor, +d: T.Tensor) -> Slab:
  +t0 = E.ew_div(E.ew_neg(E.ew_add(o, E.ECon{O.CFloat{1.0}}, False{})), E.ETen{d}, False{}, E.RNone{})
  +t1 = E.ew_div(E.ew_neg(E.ew_sub(o, E.ECon{O.CFloat{1.0}}, False{})), E.ETen{d}, False{}, E.RNone{})
  +near = cube_min(t0, t1)
  +far = E.ew_maximum(t0, E.ETen{t1}, False{})
  Slab{T.Tensor.ar(t0), near, far}

# THE z SLAB. THE EYE IS AT z = -ED AND THE RAY CROSSES THE TWO z PLANES AT t = (ED - 1) / dz
# AND t = (ED + 1) / dz. AND dz IS POSITIVE -- AT LEAST 0.394, BECAUSE THE FRAME's CORNERS
# POINT UP AND FORWARD -- SO THE FIRST CROSSING IS THE NEAR AND THE SECOND IS THE FAR, AND
# NO MIN AND NO MAX ARE NEEDED.
def cube_slab_z(+d: T.Tensor) -> Slab:
  +t0 = E.ew_div(d, E.ECon{O.CFloat{F32.sub(ED(), 1.0)}}, True{}, E.RNone{})
  +t1 = E.ew_div(d, E.ECon{O.CFloat{F32.add(ED(), 1.0)}}, True{}, E.RNone{})
  Slab{T.Tensor.ar(t0), t0, t1}

# THE FACE. THE RAY ENTERS THROUGH THE PLANE WITH THE LARGEST NEAR, AND THE NORMAL POINTS
# BACK ALONG THE RAY's DIRECTION ON THAT AXIS (`-sign(d)`).
type Face is Data:
  Face{ar: O.Arena, nx: T.Tensor, ny: T.Tensor, nz: T.Tensor, x: T.Tensor, y: T.Tensor}


def Face.nx(x: Face) -> T.Tensor:
  match x:
    case Face{ar, nx, ny, nz, x, y}: nx

def Face.ny(x: Face) -> T.Tensor:
  match x:
    case Face{ar, nx, ny, nz, x, y}: ny

def Face.nz(x: Face) -> T.Tensor:
  match x:
    case Face{ar, nx, ny, nz, x, y}: nz

def Face.x(x: Face) -> T.Tensor:
  match x:
    case Face{ar, nx, ny, nz, x, y}: x

def Face.y(x: Face) -> T.Tensor:
  match x:
    case Face{ar, nx, ny, nz, x, y}: y

def cube_face(+sx: Slab, +sy: Slab, +sz: Slab, +rx: T.Tensor, +ry: T.Tensor,
              +rz: T.Tensor) -> Face:
  +near_x = Slab.near(sx)
  +near_y = Slab.near(sy)
  +near_z = Slab.near(sz)
  # THE FACE WITH THE LARGEST NEAR IS THE ONE THE RAY ENTERS THROUGH. `a >= b` IS
  # `NOT(a < b)`, AND THE PORT's `ew_gt` TAKES THE TENSOR FIRST.
  +is_z = E.ew_bitwise_and(
    E.ew_logical_not(E.ew_gt(near_x, E.ETen{near_z})),
    E.ETen{E.ew_logical_not(E.ew_gt(near_y, E.ETen{near_z}))}, False{})
  +is_x = E.ew_bitwise_and(E.ew_logical_not(is_z),
    E.ETen{E.ew_logical_not(E.ew_gt(near_y, E.ETen{near_x}))}, False{})
  +is_y = E.ew_bitwise_and(E.ew_logical_not(is_z),
    E.ETen{E.ew_logical_not(E.ew_gt(near_x, E.ETen{near_y}))}, False{})
  # THE NORMAL: `-sign(d)` ON THE AXIS THAT BINDS, AND ZERO ON THE OTHERS.
  +sx_sign = E.ew_where(E.ew_gt(rx, E.ECon{O.CFloat{0.0}}), E.ECon{O.CFloat{F32.neg(1.0)}}, E.ECon{O.CFloat{1.0}})
  +sy_sign = E.ew_where(E.ew_gt(ry, E.ECon{O.CFloat{0.0}}), E.ECon{O.CFloat{F32.neg(1.0)}}, E.ECon{O.CFloat{1.0}})
  +sz_sign = E.ew_where(E.ew_gt(rz, E.ECon{O.CFloat{0.0}}), E.ECon{O.CFloat{F32.neg(1.0)}}, E.ECon{O.CFloat{1.0}})
  +nx = E.ew_where(is_x, E.ETen{sx_sign}, E.ECon{O.CFloat{0.0}})
  +ny = E.ew_where(is_y, E.ETen{sy_sign}, E.ECon{O.CFloat{0.0}})
  +nz = E.ew_where(is_z, E.ETen{sz_sign}, E.ECon{O.CFloat{0.0}})
  Face{T.Tensor.ar(nx), nx, ny, nz, is_x, is_y}

# THE SHADE: THE NORMAL TURNED BACK TO THE WORLD (R(theta)), DOTTED WITH THE LIGHT, AND A
# TINT PER FACE SO THE ROTATION IS VISIBLE IN A ONE-CHANNEL PICTURE.
def cube_shade(+fc: Face, +c: T.Tensor, +s: T.Tensor) -> T.Tensor:
  +wx = E.ew_sub(E.ew_mul(c, E.ETen{Face.nx(fc)}, False{}), E.ETen{E.ew_mul(s, E.ETen{Face.ny(fc)}, False{})}, False{})
  +wy = E.ew_add(E.ew_mul(s, E.ETen{Face.nx(fc)}, False{}), E.ETen{E.ew_mul(c, E.ETen{Face.ny(fc)}, False{})}, False{})
  +dot = E.ew_add(E.ew_add(E.ew_mul(wx, E.ECon{O.CFloat{LX()}}, False{}),
                           E.ETen{E.ew_mul(wy, E.ECon{O.CFloat{LY()}}, False{})}, False{}),
                  E.ETen{E.ew_mul(Face.nz(fc), E.ECon{O.CFloat{LZ()}}, False{})}, False{})
  +diff = E.ew_maximum(dot, E.ECon{O.CFloat{0.0}}, False{})
  # THE TINT PER FACE, AS A SELECT AND NOT AS A MULTIPLY: THE PORT's WGSL LANE EMITS
  # `bool * f32` FOR A BOOL TIMES A CONSTANT AND WGSL HAS NO SUCH OVERLOAD ("no matching
  # overload for 'operator * (bool, f32)'", MEASURED), SO THE TINT IS CHOSEN.
  +tint = E.ew_where(Face.x(fc), E.ECon{O.CFloat{TINT_X()}},
    E.ETen{E.ew_where(Face.y(fc), E.ECon{O.CFloat{TINT_Y()}}, E.ECon{O.CFloat{TINT_Z()}})})
  E.ew_add(E.ew_mul(diff, E.ECon{O.CFloat{DIFFUSE()}}, False{}), E.ETen{tint}, False{})

# THE WHOLE PICTURE, AS ONE VALUE: 0.0 IS THE BACKGROUND AND THE SHADE IS THE CUBE.
def cube_picture(+ar: O.Arena) -> T.Tensor:
  +g = cube_grid(ar)
  # THE TURN: `sin(theta)` AND `sin(theta + A QUARTER TURN)`, AND THE PORT's WGSL LANE
  # RENDERS `sin`.
  +ang = cube_pixels(ar, 3)
  +s = E.ew_sin(ang)
  +c = E.ew_sin(E.ew_add(ang, E.ECon{O.CFloat{F32.mul(F32.pi(), 0.5)}}, False{}))
  +cam = cube_cam(T.Tensor.ar(Grid.col(g)), Grid.col(g), Grid.row(g), c, s)
  +sx = cube_slab(Cam.ox(cam), Cam.rx(cam))
  +sy = cube_slab(Cam.oy(cam), Cam.ry(cam))
  +sz = cube_slab_z(Cam.rz(cam))
  # THE NEAREST PLANE AND THE FARTHEST, OVER ALL THREE AXES.
  +near = E.ew_maximum(E.ew_maximum(Slab.near(sx), E.ETen{Slab.near(sy)}, False{}),
                       E.ETen{Slab.near(sz)}, False{})
  +far = cube_min(cube_min(Slab.far(sx), Slab.far(sy)), Slab.far(sz))
  # THE HIT. THE SLAB INTERVALS ALONE DO NOT SAY THE HIT IS **IN FRONT** OF THE EYE, BUT
  # `near` IS AT LEAST `near_z` = (ED - 1) / dz AND dz IS AT LEAST 0.394 (THE FRAME's
  # CORNERS POINT UP AND FORWARD), SO `near` IS POSITIVE AND `near < far` ALREADY SAYS IT.
  +hit = E.ew_lt(near, E.ETen{far}, False{})
  +fc = cube_face(sx, sy, sz, Cam.rx(cam), Cam.ry(cam), Cam.rz(cam))
  +shade = cube_shade(fc, c, s)
  E.ew_where(hit, E.ETen{shade}, E.ECon{O.CFloat{0.0}})

# THE PROGRAM: THE IMAGE BUFFER AND THE STORE.
#
# THE ARENA RULE, AND IT IS THE ORDER OF THE TWO LINES: THE VALUE IS BUILT **BEFORE** THE
# OUTPUT BUFFER, BECAUSE THE STORE LIVES IN THE OUTPUT BUFFER's ARENA AND THAT ARENA MUST
# CONTAIN THE VALUE's NODES. THE VALUE MINTED AFTER THE OUTPUT BUFFER IS NOT IN THE
# SNAPSHOT THE STORE IS BUILT WITH, AND THE STORE THEN READS A NODE THAT IS NOT THERE --
# MEASURED: THE KERNEL CAME OUT AS `data0_1024[Lidx0] = ;`, A STORE WITH NO VALUE.
def cube_prog() -> O.Found:
  +ar = O.Arena.empty()
  +val = cube_picture(ar)
  +out = MX.mxw_reshape.go(cube_buf(T.Tensor.ar(val), 0, SZ()), [N(), N()])
  +st = T.tn_assign_store(T.Tensor.ar(out), T.Tensor.u(out), T.Tensor.u(val))
  +sk = O.UOp.new(O.Found.ar(st), O.OpsSINK{}, [O.Found.i(st)], O.ANone{}, O.TNone{})
  O.Found{O.Found.ar(sk), O.Found.i(sk)}
