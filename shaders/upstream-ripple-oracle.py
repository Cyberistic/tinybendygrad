#!/usr/bin/env python3
"""upstream-ripple-oracle.py -- WHAT UPSTREAM'S PIPELINE MAKES OF THE RIPPLE.

    .venv/bin/python shaders/upstream-ripple-oracle.py

The port's ripple (`shaders/ripple.bend`) is a 2-D wave equation: four neighbour reads
that are `pad` then `shrink`, a Verlet step, and a drop.  This file builds THE SAME
FORMULA in CPython tinygrad -- same primitives, same order, same constants -- and asks
upstream what its own pipeline makes of it.

TWO ROWS, BECAUSE THERE ARE TWO STAGES:

  * THE KERNEL GRAPH: upstream's `get_kernel_graph(prepare_rangeify(function))`.  THIS IS
    THE STAGE THE PORT's `rr_kernel_graph` ANSWERS, SO THE PORT's 115-OPS CENSUS
    (`bin/bend shaders/ripple-wgsl.bend census`) AND THIS ONE ARE THE SAME QUESTION.
  * THE SCHEDULED KERNEL: upstream's `create_schedule` output, the CALL bodies.  THIS IS
    WHAT THE PORT's KERNEL GRAPH HAS TO BECOME.

THE FORMULA IS `shaders/ripple.bend`'s `rp_step`, SPELLED IN UPSTREAM's TENSOR API.
UPSTREAM's `pad` TAKES A PER-AXIS `(START, END)` AND `shrink` TAKES A PER-AXIS
`(START, END)` TOO (`tinygrad/mixin/movement.py:186-192`), AND THE PORT's `mxw_pad`
OFFSETS/ENDS AND `mxw_shrink` OFFSET/SIZE ARE THE SAME TWO NUMBERS.
"""

import sys

from tinygrad import Tensor

import upstream_census as UC

N = 16
SPEED = 0.25
DAMP = 0.995


def ripple(prev: Tensor, curr: Tensor, mask: Tensor) -> Tensor:
  """`rp_step`: THE FOUR NEIGHBOURS, THE LAPLACIAN, THE VERLET STEP, THE DROP."""
  left = curr.pad(((0, N), (1, N + 1))).shrink(((0, N), (0, N)))
  right = curr.pad(((0, N), (0, N + 1))).shrink(((0, N), (1, N + 1)))
  down = curr.pad(((0, N + 1), (0, N))).shrink(((1, N + 1), (0, N)))
  up = curr.pad(((1, N + 1), (0, N))).shrink(((0, N), (0, N)))
  lap = ((left + right) + (down + up)) - curr * 4
  vel = curr * 2 - prev
  acc = vel + lap * SPEED
  return (mask > 0).where(1.0, acc * DAMP)


def build() -> Tensor:
  """the program: THREE INPUT BUFFERS, ONE OUTPUT BUFFER, ONE STORE."""
  # `--reshape` BUILDS THE BUFFERS THE PORT's PROGRAM BUILDS THEM: A FLAT (256,) BUFFER
  # RESHAPED TO (16,16). THE PORT's RIPPLE DOES THAT (`rp_buf`), SO THE ORACLE HAS TO BE
  # ABLE TO ASK THE SAME QUESTION OF UPSTREAM.
  flat = "--reshape" in sys.argv
  shape = (N * N,) if flat else (N, N)
  prev = Tensor.empty(*shape).realize()
  curr = Tensor.empty(*shape).realize()
  mask = Tensor.empty(*shape).realize()
  nxt = Tensor.empty(*shape).realize()
  val = ripple(prev.reshape(N, N), curr.reshape(N, N), mask.reshape(N, N)) if flat else ripple(prev, curr, mask)
  nxt.assign(val.reshape(N * N) if flat else val)
  nxt.realize()
  return nxt


# THE TEST INPUT, AND IT IS THE SAME INPUT THE PORT's C RUNNER FILLS (`shaders/ripple-run`
# IS THE RUNNER'S HALF OF IT): THE VALUES ARE EXACT IN FLOAT32 (THEY ARE MULTIPLES OF
# 1/32), SO THE TWO LANES CANNOT DISAGREE ON THE INPUT AND ONLY ON THE ARITHMETIC.
#
#   prev[i][j] = (i*16+j) * 1/16  - 0.5      a ramp along the FLAT index
#   curr[i][j] = (j*16+i) * 1/32  - 0.25     a ramp along the TRANSPOSED flat index
#   mask[i][j] = 1.0 at (3, 11) and 0.0 elsewhere -- ONE DROP, OFF THE DIAGONAL
#
# THE TWO RAMPS ARE DIFFERENT ON PURPOSE: A LAYOUT THAT TRANSPOSED THE BUFFER WOULD PUT
# ONE RAMP WHERE THE OTHER IS, AND THE 256 VALUES WOULD SAY SO.
def test_tensors() -> tuple[Tensor, Tensor, Tensor]:
  prev = [[(i * N + j) * 0.0625 - 0.5 for j in range(N)] for i in range(N)]
  curr = [[(j * N + i) * 0.03125 - 0.25 for j in range(N)] for i in range(N)]
  mask = [[1.0 if (i, j) == (3, 11) else 0.0 for j in range(N)] for i in range(N)]
  return Tensor(prev), Tensor(curr), Tensor(mask)


def values() -> list[float]:
  """UPSTREAM's OWN VALUES FOR THE TEST INPUT: the Tensor path, upstream's semantics."""
  prev, curr, mask = test_tensors()
  return ripple(prev, curr, mask).flatten().tolist()


def main() -> int:
  if "--values" in sys.argv:
    print("out=" + " ".join(f"{v:.6f}" for v in values()))
    return 0
  sinks = UC.capture(build)
  if not sinks:
    print("kg_capture=NO")
    return 1
  for row in UC.report(sinks):
    print(row)
  if "--gated" in sys.argv:
    for tag, sink in enumerate(sinks):
      for body in UC.kernel_bodies(sink):
        print(f"kg{tag}_0_gated_census=" + UC.fmt(UC.census(UC.gated(body))))
  if "--dump" in sys.argv:
    for tag, sink in enumerate(sinks):
      for body in UC.kernel_bodies(sink):
        print(UC.dump(body))
  return 0


if __name__ == "__main__":
  sys.exit(main())
