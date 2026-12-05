#!/usr/bin/env python3
"""cube-reference.py -- THE CUBE's MATH, IN PYTHON, AND THE GATE's OTHER SIDE.

    .venv/bin/python shaders/cube-reference.py --map 0.0
    .venv/bin/python shaders/cube-reference.py --values 0.0

WHAT IT IS. `shaders/cube.bend` IS A RAY CASTER AS A PORT TENSOR PROGRAM. THIS IS THE SAME
MATH IN PYTHON, AND THE TWO ARE COMPARED CELL FOR CELL BY `shaders/cube-gate.py`: THE PORT's
OWN WGSL, RUN IN WEBGPU, AGAINST THIS.

WHY A REFERENCE AND NOT A SECOND COPY OF THE PORT. A GATE THAT COMPARES THE PORT WITH THE
PORT IS A CHANGE-DETECTOR. THE REFERENCE IS THE FORMULA, SPELLED ONCE, IN A LANGUAGE WITH
NO PORT IN IT.

THE CAMERA. THE EYE IS AT E = (ED, ED, -ED) -- ON THE CUBE's BODY DIAGONAL, SO THE CUBE's
NEAR CORNER (1, 1, -1) IS EXACTLY ON THE OPTICAL AXIS AND THE PICTURE IS THE CLASSIC
CORNER-ON ONE. THE OPTICAL AXIS POINTS AT THE CUBE's CENTRE, AND THE SCREEN IS PERPENDICULAR
TO IT (A SCREEN THAT IS NOT PERPENDICULAR SHEARS THE PICTURE, AND A SHEARED CUBE DOES NOT
LOOK LIKE A CUBE).

THE MATH, IN ONE PARAGRAPH. A PIXEL AT (col, row) IS THE OFFSET (u, v) = ((col - HALF) * K,
-(row - HALF) * K) FROM THE AXIS, AND THE RAY's DIRECTION IS `a + u * right + v * up` --
THE AXIS DIRECTION `a` PLUS THE PIXEL's OFFSET IN THE SCREEN's BASIS. THE RAY STARTS AT THE
EYE. THE SLAB TEST AGAINST THE BOX [-1, 1]^3: FOR EACH AXIS THE RAY CROSSES THE TWO PLANES,
AND THE NEAR AND THE FAR OF THE TWO CROSSINGS ARE THE SLAB's ENDS; THE RAY HITS THE CUBE IFF
THE THREE SLABS OVERLAP.

THE FACE. THE RAY ENTERS THROUGH THE PLANE WITH THE LARGEST NEAR, AND THE NORMAL POINTS BACK
ALONG THE RAY ON THAT AXIS. THE SHADE IS THE NORMAL TURNED BACK TO THE WORLD, DOTTED WITH THE
LIGHT, AND A TINT PER FACE SO THE ROTATION IS VISIBLE IN A ONE-CHANNEL PICTURE.

THE LIGHT IS AT (0.50, 0.35, -0.79) -- ON THE CAMERA's SIDE, UP AND TO THE RIGHT -- SO ALL
THREE VISIBLE FACES (+x, +y, -z) ARE LIT. THE PREVIOUS LIGHT WAS BEHIND THE CUBE AND LIT
ONLY THE HIDDEN FACES, WHICH IS WHY THE SIDE FACES WERE BLACK.
"""

import argparse
import math

# THE SCREEN.
N = 32
HALF = 15.5
K = 0.0145

# THE EYE, ON THE BODY DIAGONAL.
ED = 4.0

# THE LIGHT, AND THE TINT PER FACE. THE TINTS ARE FAR APART AND THE DIFFUSE's CONTRIBUTION
# IS SMALL, SO THE THREE FACES NEVER OVERLAP IN THE VALUE AND A PALETTE CAN TELL THEM APART.
LX, LY, LZ = 0.50, 0.35, -0.79
TINT_X, TINT_Y, TINT_Z = 0.20, 0.50, 0.80
DIFFUSE = 0.15

# THE CAMERA's BASIS. THE AXIS POINTS AT THE ORIGIN, `right` IS HORIZONTAL AND PERPENDICULAR
# TO IT, AND `up` IS WHAT IS LEFT OVER.
def _basis():
  eye = (ED, ED, -ED)
  n = math.sqrt(ED * ED * 3.0)                       # the eye's distance from the origin
  a = tuple(-v / n for v in eye)                     # the axis, from the eye toward the origin
  r = (1 / math.sqrt(2), -1 / math.sqrt(2), 0.0)     # right
  up = (a[1] * r[2] - a[2] * r[1], a[2] * r[0] - a[0] * r[2], a[0] * r[1] - a[1] * r[0])
  return eye, a, r, up

EYE, AXIS, RIGHT, UP = _basis()


def picture(th):
  """the 32x32 image at the turn `th` (radians), as N rows of N values."""
  s = math.sin(th)
  c = math.sin(th + math.pi / 2)
  ex, ey, ez = EYE
  ax, ay, az = AXIS
  rx, ry, rz = RIGHT
  ux, uy, uz = UP
  out = []
  for row in range(N):
    line = []
    for col in range(N):
      u = (col - HALF) * K
      v = -(row - HALF) * K
      dx = ax + u * rx + v * ux
      dy = ay + u * ry + v * uy
      dz = az + u * rz + v * uz
      # THE EYE AND THE DIRECTION ARE BOTH TURNED BY -theta ABOUT z, SO THE CUBE's FRAME IS
      # THE WORLD's FRAME TURNED THE OTHER WAY.
      ox = c * ex + s * ey
      oy = c * ey - s * ex
      oz = ez
      rx2 = c * dx + s * dy
      ry2 = c * dy - s * dx
      # THE SLAB OF ONE AXIS: THE TWO CROSSINGS, AND THEIR NEAR AND FAR.
      tx0 = (-1.0 - ox) / rx2
      tx1 = (1.0 - ox) / rx2
      near_x, far_x = min(tx0, tx1), max(tx0, tx1)
      ty0 = (-1.0 - oy) / ry2
      ty1 = (1.0 - oy) / ry2
      near_y, far_y = min(ty0, ty1), max(ty0, ty1)
      tz0 = (-1.0 - oz) / dz
      tz1 = (1.0 - oz) / dz
      near_z, far_z = min(tz0, tz1), max(tz0, tz1)
      near = max(near_x, near_y, near_z)
      far = min(far_x, far_y, far_z)
      # THE HIT IS `near < far` AND NOTHING ELSE, AND HERE IS WHY THE SLAB INTERVALS ALONE
      # SAY THE HIT IS IN FRONT OF THE EYE: `near` IS AT LEAST `near_z` = (ED - 1) / dz AND
      # dz IS AT LEAST 0.394 (THE FRAME's CORNERS POINT UP AND FORWARD), SO `near` IS
      # POSITIVE AND `near < far` SAYS `far > 0` TOO. THE PORT's PROGRAM SPELLS IT THE SAME
      # WAY, AND THE PROOF IS IN `shaders/cube.bend`'s `cube_picture`.
      hit = near < far
      # THE FACE WITH THE LARGEST NEAR IS THE ONE THE RAY ENTERS THROUGH.
      is_z = (near_x <= near_z) and (near_y <= near_z)
      is_x = (not is_z) and (near_y <= near_x)
      is_y = (not is_z) and (near_x <= near_y)
      nx = (-1.0 if rx2 > 0 else 1.0) if is_x else 0.0
      ny = (-1.0 if ry2 > 0 else 1.0) if is_y else 0.0
      nz = (-1.0 if dz > 0 else 1.0) if is_z else 0.0
      # THE NORMAL TURNED BACK TO THE WORLD (THE TURN IS ABOUT z, SO z DOES NOT TURN).
      wx = c * nx - s * ny
      wy = s * nx + c * ny
      dot = wx * LX + wy * LY + nz * LZ
      diff = max(dot, 0.0)
      tint = TINT_X if is_x else (TINT_Y if is_y else TINT_Z)
      line.append(diff * DIFFUSE + tint if hit else 0.0)
    out.append(line)
  return out


def show(pic):
  """the image as a map, one character per cell."""
  glyph = " .:-=+*#%@"
  for line in pic:
    print("".join(glyph[min(9, int(v * 9.999))] if v > 0 else " " for v in line))


def main():
  ap = argparse.ArgumentParser()
  ap.add_argument("--map", action="store_true", help="the image as a map")
  ap.add_argument("--values", action="store_true", help="the values, one row per line")
  ap.add_argument("angle", nargs="?", type=float, default=0.0)
  a = ap.parse_args()
  pic = picture(a.angle)
  if a.map:
    show(pic)
  if a.values:
    for line in pic:
      print(" ".join("%.6f" % v for v in line))
  if not a.map and not a.values:
    hits = sum(1 for line in pic for v in line if v > 0)
    print("angle=%g cells=%d hit=%d" % (a.angle, N * N, hits))
    show(pic)


if __name__ == "__main__":
  main()
