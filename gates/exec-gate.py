#!/usr/bin/env python3
"""exec-gate.py -- DOES THE PORT'S OWN GRAPH RUN, BACKPROPAGATE AND STEP?

    .venv/bin/python gates/exec-gate.py            # PASS / FAIL / REFUSED / DEAD
    .venv/bin/python gates/exec-gate.py --plant     # a wrong answer must go RED

THE SUBJECT is `gates/exec-gate.bend`, three kernels in one run, all from the port's own code:
1. `engine/realize.bend`'s `rz_matmul(2,3,2)` -- a 2x3 @ 3x2 built with the port's tensor
   API -- through `schedule()` -> `codegen` -> `renderer/cstyle.bend` -> `runtime/device.bend`'s
   `build_sink` -> `run_kernel` (`Cpu.compile` -> `jit_loader` -> `Cpu.exec`).
2. `compute_gradient` over the same graph, BOTH operands' grads realized through the same
   lane: `dA` from a run that reads B, then `dB` from a run that reads A. Buffer 0 of run 1 is
   `dA`'s input where it matters, and `dA` is run 3's.
3. `nn/optim.bend`'s own `op_mstep`/`op_vstep`/`op_mhat`/`op_vhat`/`op_lamb_up`/`op_apply`
   -- one Adam step -- applied to run 2's grad.

COMPARED vs KNOWN. All twenty-six rows are COMPARED against `gates/exec-gate-oracle.py`:
`sizes`, `out0..3`, `bwd_sizes`, `gra0..5`, `dbr_sizes`, `db0..5`, `adam_sizes` and
`pnew0..5`. The Adam rows used to be KNOWN and pinned to the port's own values, because one
Adam step read `0.99971527` where CPython reads `0.99910504`. THE ARITHMETIC WAS NEVER WRONG:
the driver's hex reader assembled each word's 8 characters in the order they appear and its
writer printed them back the same way, so every printed row was the identity while the bytes
handed to the NEXT kernel were byte-reversed -- the gradient `15` reached the Adam kernel
as `0x00007041`, a denormal, i.e. as zero. `bswap` in the driver fixes it and the rows
agree exactly.

`dB` WAS NAMED AND NOT COMPARED FOR THREE REASONS, and each is a defect the row now holds:
its operand's arena position, the shaped edge's leading-axis sum, and a trace-time dtype in
the emitted C. The driver re-reads the operands out of the arena the gradient lives in
(`T.tn_mul` remaps its second operand's ids, so `T.Tensor.u(rhs)` named the LEFT operand, and
the walk answered the LEFT operand's gradient -- MEASURED `db0=3 db1=7` against A's row sums);
`mixin/gradient.bend`'s `cg_edge` sums the leading axes `broadcast_axes` adds instead of
skipping the whole reduction, which is a parity fix this GRAPH CANNOT SEE (MEASURED: both
predicates answer the same `dB` rows, because the gradient's leading axis is 1); and
`renderer/cstyle.bend`'s `dt_name` answers the strong dtype for a weak one, because upstream's
`type_map` has no entry for a trace-time dtype and its kernel would be a `KeyError` rather
than a line of C -- MEASURED, without it the lane's C does not compile (`use of undeclared
identifier 'weakint'`).

TODO(p3) THE RENDERER PRINTS AN f32 WITH SIX DECIMALS: this kernel's `eps = 1e-8` renders
  as `0.000000f` and `1.0f - 0.9f` as `0.100000f` where the f32 value is
  `0.10000002384185791015625`. It does not move these rows (MEASURED: they are bit-equal)
  but it is upstream's constant carried lossily. `renderer/cstyle.bend`'s `f32_repr`.

THE PLANT. `--plant` runs the SAME binary with `mut`, which sets `A[0]` from 1.0 to 9.0 in
the driver before the forward kernel runs; `out0` must move from 58 to 66, so the
comparison is shown to be able to fail. It costs one process and no compile.

TWO LANES, AND WHY NOT THREE. The interpreted lane cannot run this driver at all: it imports
`runtime/ops_cpu.bend`, whose two effects are foreign, so `bend driver.bend` reports
`defs rely on unsafe or foreign code` and emits no rows. The gate is `py` (numpy) and `bn`
(the compiled driver), the same two-lane shape `gates/ops_python_exec-gate.py` took.

EXIT STATUS: 0 the compared rows agree · 1 a compared row disagreed, a row vanished, or the
plant stayed green · 3 REFUSED, the driver did not compile · 5 DEAD, the driver emitted no
rows.
"""
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from bendlock import bend_lock                                                # noqa: E402
from gatekit import BEND, PY, PASS, FAIL, REFUSED, DEAD                      # noqa: E402

# THE ROWS THE ORACLE ANSWERS. Every row the port prints is compared: a row that is
# KNOWN and pinned to the port's own value can never disagree with the port.
COMPUTED = ("sizes", "out0", "out1", "out2", "out3",
            "bwd_sizes", "gra0", "gra1", "gra2", "gra3", "gra4", "gra5",
            "dbr_sizes", "db0", "db1", "db2", "db3", "db4", "db5", "adam_sizes",
            "pnew0", "pnew1", "pnew2", "pnew3", "pnew4", "pnew5")
ROWS = COMPUTED
COMPILED = HERE / "artifacts" / "exec-gate"


def rows_of(text, names):
  out = {}
  for line in text.splitlines():
    if "=" in line and not line.startswith(" "):
      k, _, v = line.partition("=")
      if k in names:
        out[k] = v
  return out


def build():
  """One `bend -o`, 40 s and ~3.2 GB: under the lock, and never beside another compile."""
  COMPILED.mkdir(parents=True, exist_ok=True)
  exe = COMPILED / "gate.bin"
  with bend_lock():
    c = subprocess.run([str(BEND), str(HERE / "exec-gate.bend"), "-o", str(exe)],
                       capture_output=True, text=True)
  if c.returncode != 0:
    print(f"REFUSED: the driver did not compile: {(c.stderr or '').strip()[:400]}", file=sys.stderr)
    return None
  return exe


def main(argv):
  plant = "--plant" in argv

  oracle = subprocess.run([str(PY), str(HERE / "exec-gate-oracle.py")],
                          capture_output=True, text=True)
  py_rows = rows_of(oracle.stdout, COMPUTED)
  if oracle.returncode != 0 or len(py_rows) != len(COMPUTED):
    print(f"REFUSED: the oracle emitted {len(py_rows)}/{len(COMPUTED)} rows: "
          f"{(oracle.stderr or '').strip()[:300]}", file=sys.stderr)
    return REFUSED

  exe = build()
  if exe is None:
    return REFUSED

  c = subprocess.run([str(exe)] + (["mut"] if plant else []), capture_output=True, text=True)
  port = rows_of(c.stdout, ROWS)
  print(f"== py: {len(py_rows)}/{len(COMPUTED)} compared rows | bn: {len(port)}/{len(ROWS)} rows")
  if not port:
    print(f"DEAD: the compiled driver emitted no rows\n{(c.stderr or '').strip()[:300]}",
          file=sys.stderr)
    return DEAD

  missing = [r for r in ROWS if r not in port]
  if missing:
    print(f"FAIL: the port lane did not emit {missing}", file=sys.stderr)
    return FAIL

  differ = [r for r in COMPUTED if port[r] != py_rows[r]]
  for r in differ:
    print(f"  {r}: py={py_rows[r]} bn={port[r]}")

  if plant:
    if differ:
      print(f"PLANT RED: {len(differ)} compared row(s) moved -- the comparison can fail")
      return PASS
    print("PLANT GREEN: a mutated input changed no compared row -- this gate measures nothing",
          file=sys.stderr)
    return FAIL

  if differ:
    print(f"FAIL: {len(differ)}/{len(COMPUTED)} compared rows disagree", file=sys.stderr)
    return FAIL
  print(f"PASS: {len(COMPUTED)}/{len(COMPUTED)} rows agree -- (2,3)@(3,2) = 58 64 139 154, "
        f"dA = 15 19 23 twice, dB = 5 5 7 7 9 9, one Adam step = p - lr*up")
  return PASS


if __name__ == "__main__":
  sys.exit(main(sys.argv[1:]))
