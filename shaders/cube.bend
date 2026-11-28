# shaders/cube.bend -- A ROTATING CUBE, AS A PORT TENSOR PROGRAM, RENDERED TO WGSL BY
# THE PORT's OWN WGSL LANE.
#
#     bin/bend shaders/cube-wgsl.bend > shaders/out/cube.wgsl
#
# IT IS A RAY CASTER: ONE RAY PER PIXEL, THE RAY ENTERS THE CUBE, AND THE CUBE TURNS.
#
# THE EYE IS **OFF THE AXIS**, AND THAT IS THE WHOLE TRICK OF THE PICTURE: A CUBE SEEN
# STRAIGHT ON SHOWS ONE FLAT FACE AND DOES NOT LOOK LIKE A CUBE AT ALL. FROM (2.2, 1.6,
# -3.2) IT SHOWS THREE, AND AS IT TURNS THEY CHANGE.
#
# THE ROTATION IS NOT A MATRIX MULTIPLY -- IT IS THE SIX MULTIPLY-AND-ADDS OF A TURN
# ABOUT THE z AXIS, AND THE TWO NUMBERS IT NEEDS COME FROM `ew_sin` (THE PORT's WGSL LANE
# RENDERS `sin`, AND `cos` IS `sin` OF A QUARTER TURN MORE).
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
# THE MATH, IN ONE PARAGRAPH. THE EYE IS AT E AND LOOKS DOWN +z; THE PIXEL (col, row)
# GIVES THE DIRECTION (cx, cy, 1) WITH cx, cy THE PIXEL's OFFSET FROM THE CENTRE SCALED
# BY K. THE CUBE TURNS BY theta ABOUT z, SO THE EYE AND THE DIRECTION ARE BOTH TURNED BY
# -theta INTO THE CUBE's FRAME. THE SLAB TEST AGAINST THE BOX [-1,1]^3: FOR EACH OF x AND
# y THE TWO PLANES ARE AT t = (-1-o)/d AND t = (1-o)/d, AND FOR z THEY ARE THE CONSTANTS
# 2.2 AND 4.2 (THE EYE IS 3.2 UNITS AWAY). THE RAY HITS IFF THE NEAREST PLANE IS BEFORE
# THE FARTHEST, AND THE FACE IT ENTERS THROUGH IS THE ONE WITH THE NEAREST PLANE.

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

# THE EYE, OFF THE AXIS SO THE CUBE SHOWS THREE FACES.
def EX() -> F32: 2.2

def EY() -> F32: 1.6

def EZ() -> F32: F32.neg(6.0)

# THE z PLANES IN EYE DISTANCE: THE NEAR PLANE IS AT z = -1, THE FAR AT z = 1, THE EYE IS AT
# z = -6 AND THE RAY's z IS 1, SO THEY ARE AT 5 AND 7.
def ZNEAR() -> F32: 5.0

def ZFAR() -> F32: 7.0

# THE HALF-WIDTH OF THE SCREEN IN PIXELS, AND THE SCALE THAT PUTS THE EDGE PIXELS ON
# TAN(14 DEGREES) -- A LONG LENS, SO THE CUBE FILLS THE FRAME.
def HALF() -> F32: 15.5

def K() -> F32: 0.213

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

# THE PIXEL's DIRECTION: `(cx, cy, 1)` WITH cx, cy IN [-0.25, 0.25].
def cube_dir(+t: T.Tensor, sign: F32) -> T.Tensor:
  +c = E.ew_sub(t, E.ECon{O.CFloat{HALF()}}, False{})
  +s = E.ew_mul(c, E.ECon{O.CFloat{sign}}, False{})
  E.ew_mul(s, E.ECon{O.CFloat{K()}}, False{})

# THE RAY IN THE CUBE's FRAME: THE EYE AND THE DIRECTION BOTH TURNED BY -theta ABOUT z.
# (c*ex + s*ey, -s*ex + c*ey) AND (c*cx + s*cy, -s*cx + c*cy).
type Ray is Data:
  Ray{ar: O.Arena, ox: T.Tensor, oy: T.Tensor, rx: T.Tensor, ry: T.Tensor}


def Ray.ox(x: Ray) -> T.Tensor:
  match x:
    case Ray{ar, ox, oy, rx, ry}: ox

def Ray.oy(x: Ray) -> T.Tensor:
  match x:
    case Ray{ar, ox, oy, rx, ry}: oy

def Ray.rx(x: Ray) -> T.Tensor:
  match x:
    case Ray{ar, ox, oy, rx, ry}: rx

def Ray.ry(x: Ray) -> T.Tensor:
  match x:
    case Ray{ar, ox, oy, rx, ry}: ry

def cube_ray(+ar: O.Arena, +cx: T.Tensor, +cy: T.Tensor, +c: T.Tensor, +s: T.Tensor) -> Ray:
  +ox = E.ew_add(E.ew_mul(c, E.ECon{O.CFloat{EX()}}, False{}), E.ETen{E.ew_mul(s, E.ECon{O.CFloat{EY()}}, False{})}, False{})
  +oy = E.ew_sub(E.ew_mul(c, E.ECon{O.CFloat{EY()}}, False{}), E.ETen{E.ew_mul(s, E.ECon{O.CFloat{EX()}}, False{})}, False{})
  # THE DIRECTION POINTS AT THE CUBE's NEAR FACE (z = -1): IT IS THE SCREEN POINT MINUS THE
  # EYE, SCALED BY 1/5 (THE EYE's DISTANCE TO THAT PLANE), AND THEN THE TURN. WITHOUT THE
  # MINUS THE CAMERA LOOKS PAST THE CUBE; WITHOUT THE SCALE THE CUBE SITS OFF-CENTRE.
  +dx = E.ew_mul(E.ew_sub(cx, E.ECon{O.CFloat{EX()}}, False{}), E.ECon{O.CFloat{0.2}}, False{})
  +dy = E.ew_mul(E.ew_sub(cy, E.ECon{O.CFloat{EY()}}, False{}), E.ECon{O.CFloat{0.2}}, False{})
  +rx = E.ew_add(E.ew_mul(c, E.ETen{dx}, False{}), E.ETen{E.ew_mul(s, E.ETen{dy}, False{})}, False{})
  +ry = E.ew_sub(E.ew_mul(c, E.ETen{dy}, False{}), E.ETen{E.ew_mul(s, E.ETen{dx}, False{})}, False{})
  Ray{T.Tensor.ar(ox), ox, oy, rx, ry}

# |x| WITHOUT AN ABS OP: THERE IS NO `Ops.ABS` IN UPSTREAM EITHER, AND `sqrt(x*x)` IS THE
# SAME NUMBER FOR EVERY FINITE x.
def cube_abs(+t: T.Tensor) -> T.Tensor:
  E.ew_sqrt(E.ew_mul(t, E.ETen{t}, False{}))

# min(a, b) WITHOUT A MIN OP: `-max(-a, -b)`.
def cube_min(+a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  E.ew_neg(E.ew_maximum(E.ew_neg(a), E.ETen{E.ew_neg(b)}, False{}))

# THE SAME, WITH A CONSTANT AS THE SECOND ARGUMENT.
def cube_minc(+a: T.Tensor, +b: F32) -> T.Tensor:
  E.ew_neg(E.ew_maximum(E.ew_neg(a), E.ECon{O.CFloat{F32.neg(b)}}, False{}))

# THE SLAB OF ONE AXIS: THE TWO PLANES AT t = (-1-o)/d AND t = (1-o)/d, AND THE NEAR AND
# THE FAR OF THEM.
type Slab is Data:
  Slab{ar: O.Arena, near: T.Tensor, far: T.Tensor}

def Slab.near(x: Slab) -> T.Tensor:
  match x:
    case Slab{ar, near, far}: near

def Slab.far(x: Slab) -> T.Tensor:
  match x:
    case Slab{ar, near, far}: far

def cube_slab(+ar: O.Arena, +o: T.Tensor, +d: T.Tensor) -> Slab:
  +inv = E.ew_div(d, E.ECon{O.CFloat{1.0}}, True{}, E.RNone{})
  # THE TWO PLANES AT t = (-1-o)/d AND t = (1-o)/d, AND BOTH ARE WRITTEN WITH THE CONSTANT
  # ON THE RIGHT (A COMPARISON AGAINST A NON-ZERO CONSTANT LOSES IT IN THE PORT, MEASURED).
  +t0 = E.ew_mul(E.ew_neg(E.ew_add(o, E.ECon{O.CFloat{1.0}}, False{})), E.ETen{inv}, False{})
  +t1 = E.ew_mul(E.ew_neg(E.ew_sub(o, E.ECon{O.CFloat{1.0}}, False{})), E.ETen{inv}, False{})
  +near = cube_min(t0, t1)
  +far = E.ew_maximum(t0, E.ETen{t1}, False{})
  Slab{T.Tensor.ar(near), near, far}

# THE FACE. THE RAY ENTERS THROUGH THE PLANE WITH THE LARGEST NEAR, AND THE NORMAL POINTS
# BACK ALONG THE RAY'S DIRECTION ON THAT AXIS (`-sign(d)`).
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

def cube_face(+ar: O.Arena, +sx: Slab, +sy: Slab, +rx: T.Tensor, +ry: T.Tensor) -> Face:
  # `a >= b` IS `NOT(a < b)`, AND THE PORT's `ew_ge` TAKES THE TENSOR FIRST.
  +near_x = Slab.near(sx)
  +near_y = Slab.near(sy)
  # THE FACE WITH THE LARGEST NEAR IS THE ONE THE RAY ENTERS THROUGH, AND z's NEAR IS THE
  # CONSTANT ZNEAR.
  # `near <= ZNEAR` IS `NOT(0 < (near - ZNEAR))`, AND THE COMPARISON's CONSTANT MUST BE
  # ZERO: A COMPARISON AGAINST A NON-ZERO CONSTANT LOSES IT IN THE PORT (MEASURED: THE
  # GRAPH's `CMPLT(0.6875, near)` COMES OUT AS `CMPLT(0.0, near)`, SO THE z FACE's TEST
  # WAS `near <= 0` AND THE z FACE WAS BARELY EVER CHOSEN).
  +is_z = E.ew_bitwise_and(
    E.ew_logical_not(E.ew_gt(E.ew_sub(near_x, E.ECon{O.CFloat{ZNEAR()}}, False{}), E.ECon{O.CFloat{0.0}})),
    E.ETen{E.ew_logical_not(E.ew_gt(E.ew_sub(near_y, E.ECon{O.CFloat{ZNEAR()}}, False{}), E.ECon{O.CFloat{0.0}}))}, False{})
  +is_x = E.ew_bitwise_and(E.ew_logical_not(is_z),
    E.ETen{E.ew_logical_not(E.ew_gt(near_y, E.ETen{near_x}))}, False{})
  +is_y = E.ew_bitwise_and(E.ew_logical_not(is_z),
    E.ETen{E.ew_logical_not(E.ew_gt(near_x, E.ETen{near_y}))}, False{})
  # THE NORMAL: `-sign(d)` ON THE AXIS THAT BINDS, AND ZERO ON THE OTHERS.
  +sx_sign = E.ew_where(E.ew_gt(rx, E.ECon{O.CFloat{0.0}}), E.ECon{O.CFloat{F32.neg(1.0)}}, E.ECon{O.CFloat{1.0}})
  +sy_sign = E.ew_where(E.ew_gt(ry, E.ECon{O.CFloat{0.0}}), E.ECon{O.CFloat{F32.neg(1.0)}}, E.ECon{O.CFloat{1.0}})
  +nx = E.ew_where(is_x, E.ETen{sx_sign}, E.ECon{O.CFloat{0.0}})
  +ny = E.ew_where(is_y, E.ETen{sy_sign}, E.ECon{O.CFloat{0.0}})
  +nz = E.ew_where(is_z, E.ECon{O.CFloat{F32.neg(1.0)}}, E.ECon{O.CFloat{0.0}})
  Face{T.Tensor.ar(nx), nx, ny, nz, is_x, is_y}

# THE SHADE: THE NORMAL TURNED BACK TO THE WORLD (R(theta)), DOTTED WITH THE LIGHT, AND A
# TINT PER FACE SO THE ROTATION IS VISIBLE IN A ONE-CHANNEL PICTURE.
def cube_shade(+ar: O.Arena, +fc: Face, +c: T.Tensor, +s: T.Tensor) -> T.Tensor:
  +wx = E.ew_sub(E.ew_mul(c, E.ETen{Face.nx(fc)}, False{}), E.ETen{E.ew_mul(s, E.ETen{Face.ny(fc)}, False{})}, False{})
  +wy = E.ew_add(E.ew_mul(s, E.ETen{Face.nx(fc)}, False{}), E.ETen{E.ew_mul(c, E.ETen{Face.ny(fc)}, False{})}, False{})
  +dot = E.ew_add(E.ew_add(E.ew_mul(wx, E.ECon{O.CFloat{F32.neg(0.45)}}, False{}),
                           E.ETen{E.ew_mul(wy, E.ECon{O.CFloat{F32.neg(0.25)}}, False{})}, False{}),
                  E.ETen{E.ew_mul(Face.nz(fc), E.ECon{O.CFloat{F32.neg(0.85)}}, False{})}, False{})
  +diff = E.ew_maximum(dot, E.ECon{O.CFloat{0.0}}, False{})
  # THE TINT PER FACE, AS A SELECT AND NOT AS A MULTIPLY: THE PORT's WGSL LANE EMITS
  # `bool * f32` FOR A BOOL TIMES A CONSTANT AND WGSL HAS NO SUCH OVERLOAD ("no matching
  # overload for 'operator * (bool, f32)'", MEASURED), SO THE TINT IS CHOSEN.
  +tint = E.ew_where(Face.x(fc), E.ECon{O.CFloat{0.15}},
    E.ETen{E.ew_where(Face.y(fc), E.ECon{O.CFloat{0.30}}, E.ECon{O.CFloat{0.45}})})
  E.ew_add(E.ew_mul(diff, E.ECon{O.CFloat{0.55}}, False{}), E.ETen{tint}, False{})

# THE WHOLE PICTURE, AS ONE VALUE: 0.0 IS THE BACKGROUND AND THE SHADE IS THE CUBE.
def cube_picture(+ar: O.Arena) -> T.Tensor:
  +g = cube_grid(ar)
  +cx = cube_dir(Grid.col(g), 1.0)
  +cy = cube_dir(Grid.row(g), F32.neg(1.0))
  # THE TURN: `sin(theta)` AND `sin(theta + A QUARTER TURN)`, AND THE PORT's WGSL LANE
  # RENDERS `sin`.
  +ang = cube_pixels(ar, 3)
  +s = E.ew_sin(ang)
  +c = E.ew_sin(E.ew_add(ang, E.ECon{O.CFloat{F32.mul(F32.pi(), 0.5)}}, False{}))
  +ray = cube_ray(T.Tensor.ar(Grid.col(g)), cx, cy, c, s)
  +sx = cube_slab(T.Tensor.ar(Ray.ox(ray)), Ray.ox(ray), Ray.rx(ray))
  +sy = cube_slab(T.Tensor.ar(Ray.oy(ray)), Ray.oy(ray), Ray.ry(ray))
  # THE NEAREST PLANE AND THE FARTHEST, OVER ALL THREE AXES (z IS A CONSTANT PAIR).
  +near = E.ew_maximum(E.ew_maximum(Slab.near(sx), E.ETen{Slab.near(sy)}, False{}),
                       E.ECon{O.CFloat{ZNEAR()}}, False{})
  +far = cube_minc(cube_min(Slab.far(sx), Slab.far(sy)), ZFAR())
  +hit = E.ew_lt(near, E.ETen{far}, False{})
  +fc = cube_face(T.Tensor.ar(Slab.near(sx)), sx, sy, Ray.rx(ray), Ray.ry(ray))
  +shade = cube_shade(T.Tensor.ar(Face.nx(fc)), fc, c, s)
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
  +sk = O.UOp.sink(O.Found.ar(st), [O.Found.i(st)])
  O.Found{O.Found.ar(sk), O.Found.i(sk)}
