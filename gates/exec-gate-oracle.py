#!/usr/bin/env python3
"""exec-gate-oracle.py -- CPython's answer for `gates/exec-gate.bend`'s three kernels.

    .venv/bin/python gates/exec-gate-oracle.py

THE ROWS ARE BYTES, not decimal text: an f32 and its four little-endian bytes are the same
object, so he comparison is exact and neither side's float formatter can hide a
disagreement. Four words of `out` are `A @ B`; six of `gra` are `d(ones)/dA`; six of `db`
are `d(ones)/dB`, which is the same graph's RIGHT operand; six of `pnew` are one Adam step
(`LAMB._step`, optim.py:161-179) applied to `gra`.

EVERY CONSTANT AND EVERY STEP IS THE PORT'S OWN ARITHMETIC, not a textbook Adam:
  * `1.0 - b1` is folded at trace time (`op_1mb`), so it is `np.float32(1) - np.float32(0.9)`
    and NOT `0.1`.
  * `m / (1 - b1_t)` is `op_div_t`, which is `a.alu(MUL, b.reciprocal())` (elementwise.py:250)
    -- but the port's renderer prints that pair as a DIVISION, so the oracle divides.
    MEASURED: the rendered C reads `(a)/(1.0f+(b*-1.0f))`, not `a*(1.0f/b)`.
  * `sqrt` is `sqrtf`, i.e. correctly rounded, which `np.sqrt` on a float32 is too.

THE SIZES ROWS ARE DERIVED FROM THE SHAPES, one byte count per argument in the order the
port's kernel takes them; a port that reorders its PARAMs moves these rows.
"""
import struct
import sys

import numpy as np

A = np.array([[1.0, 2.0, 3.0], [4.0, 5.0, 6.0]], dtype=np.float32)
B = np.array([[7.0, 8.0], [9.0, 10.0], [11.0, 12.0]], dtype=np.float32)
ONE = np.array([[1.0, 1.0], [1.0, 1.0]], dtype=np.float32)
F = np.float32


def rows(nm, xs):
  """`<nm><i>=<8 hex digits>`, one word a row -- the driver's own spelling."""
  return [f"{nm}{i}=" + struct.pack("<f", float(x)).hex()
          for i, x in enumerate(np.asarray(xs).reshape(-1))]


def sizes(*shapes):
  return ",".join(str(4 * int(np.prod(s))) for s in shapes)


def adam(p, g, m, v, b1t, b2t, lr=F(0.001), eps=F(1e-8)):
  """`LAMB._step` with r = 1 and wd = 0, in the port's own node order."""
  b1, b2 = F(0.9), F(0.999)
  om1, om2 = F(F(1.0) - b1), F(F(1.0) - b2)
  m1 = F(F(b1 * m) + F(om1 * g)).astype(np.float32)
  v1 = F(F(b2 * v) + F(om2 * F(g * g))).astype(np.float32)
  mh = F(m1 / F(F(1.0) - b1t)).astype(np.float32)
  vh = F(v1 / F(F(1.0) - b2t)).astype(np.float32)
  up = F(mh / F(np.sqrt(vh) + eps)).astype(np.float32)
  sc = F(F(lr * F(1.0)) * up).astype(np.float32)
  return F(p + F(sc * F(-1.0))).astype(np.float32)


def main():
  out = F(A @ B).astype(np.float32)
  gra = F(ONE @ B.T).astype(np.float32)
  dbr = F(A.T @ ONE).astype(np.float32)
  pnew = adam(A, gra, F(0.5) * np.ones((2, 3), np.float32),
              F(0.25) * np.ones((2, 3), np.float32), F(0.9), F(0.999))
  print("sizes=" + sizes((2, 2), (2, 3), (3, 2)))
  print("\n".join(rows("out", out)))
  print("bwd_sizes=" + sizes((2, 3), (3, 2), (2, 2)))
  print("\n".join(rows("gra", gra)))
  print("dbr_sizes=" + sizes((3, 2), (2, 3), (2, 2)))
  print("\n".join(rows("db", dbr)))
  print("adam_sizes=" + sizes((2, 3), (2, 3), (2, 3), (2, 3), (1,), (2, 3), (1,)))
  print("\n".join(rows("pnew", pnew)))
  return 0


if __name__ == "__main__":
  sys.exit(main())
