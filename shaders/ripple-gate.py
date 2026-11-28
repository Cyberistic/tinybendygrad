#!/usr/bin/env python3
"""ripple-gate.py -- THE PORT's RIPPLE KERNEL AGAINST UPSTREAM's, CELL BY CELL.

    .venv/bin/python shaders/ripple-gate.py            # PASS / FAIL / DEAD / REFUSED

THE CLAIM: the wave equation the port's own compiler renders (`shaders/ripple.bend` ->
`shaders/shader-run.bend ripple` -> C -> `cc` -> run) produces THE SAME 256 VALUES as
upstream's own pipeline produces for the same formula and the same input
(`shaders/upstream-ripple-oracle.py --values`, which is upstream's Tensor path, so it is
upstream's semantics and not a transcription of the port's).

WHY THIS GATE EXISTS. THE RIPPLE HAD A CENSUS AND NO VALUES. A CENSUS COUNTS OPS AND A
COUNT CANNOT SEE A WRONG ANSWER: A KERNEL THAT COMPUTES THE RIGHT SHAPE OF ARITHMETIC ON
THE WRONG CELLS HAS THE SAME OP COUNT AS ONE THAT COMPUTES THE RIGHT ANSWER. THE CIRCLE
HAS BOTH (2079 GRAPH ROWS AND 256 RUNNER VALUES); THE RIPPLE HAD ONLY THE FIRST.

THE INPUT IS THE SAME ON BOTH SIDES AND IT IS EXACT IN FLOAT32 (MULTIPLES OF 1/32), SO THE
TWO LANES CANNOT DISAGREE ON THE INPUT AND ONLY ON THE ARITHMETIC:
  prev[i][j] = (i*16+j) * 1/16 - 0.5      a ramp along the flat index
  curr[i][j] = (j*16+i) * 1/32 - 0.25     a ramp along the TRANSPOSED flat index
  mask[i][j] = 1.0 at (3, 11) and 0.0 elsewhere -- ONE DROP, OFF THE DIAGONAL
THE TWO RAMPS ARE DIFFERENT ON PURPOSE: A LAYOUT THAT TRANSPOSED THE BUFFER WOULD PUT ONE
RAMP WHERE THE OTHER IS, AND THE 256 VALUES WOULD SAY SO.

THE TOLERANCE IS A FLOAT32 TOLERANCE AND NOT A WISH. THE TWO SIDES SUM THE FOUR NEIGHBOURS
IN A DIFFERENT ORDER (THE PORT's KERNEL IS 106 OPS AND UPSTREAM's IS 64), SO THE LAST BITS
DIFFER. THE GATE MEASURES THE LARGEST RELATIVE DIFFERENCE AND FAILS ABOVE 1e-5, WHICH IS
ABOUT EIGHT f32 ULPS AT THE MAGNITUDE OF THE VALUES: A REAL BEHAVIOURAL DIFFERENCE (A GATE
THAT DOES NOT ZERO-FILL, A LAYOUT THAT IS TRANSPOSED, A NEIGHBOUR READ THAT IS OFF BY ONE)
IS ORDERS OF MAGNITUDE ABOVE IT. THE GATE ALSO PRINTS HOW MANY CELLS ARE BIT-IDENTICAL, SO
A LANE THAT "AGREES" BY ROUNDING EVERYTHING IS VISIBLE.

THE VERDICTS ARE THE FIVE, WITH EXITS: PASS 0, FAIL 1, REFUSED 3, DEAD 5.
  REFUSED  bin/bend or .venv is absent.
  DEAD     a lane printed NO VALUES. A lane that prints nothing is not a lane that agreed.
  FAIL     the values differ by more than the tolerance.

THE PLANT IS THE POINT. `--plant` CHANGES THE PORT's OWN DAMPING (`ripple.bend`'s `RP_DAMP`)
IN A COPY AND RUNS THAT COPY, SO THE PORT's KERNEL MOVES AND NOT UPSTREAM's. A GATE
PLANTED ONLY ON THE ORACLE SIDE PROVES THE COMPARER AND NOT THE PORT. THE PLANTED FILES
ARE NAMED WITHOUT DOTS (BEND's IMPORT PATHS ARE PLAIN NAMES) AND ARE REMOVED AFTER."""
import argparse
import os
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
BEND = ROOT / "bin" / "bend"
PY = ROOT / ".venv" / "bin" / "python"
PASS, FAIL, REFUSED, DEAD = 0, 1, 3, 5
TOL = 1e-5
PLANT_RIPPLE = HERE / "plantripple.bend"
PLANT_RUN = HERE / "plantrun.bend"


def plant() -> tuple[Path, Path]:
  """the port's OWN damping, moved, in a copy the runner imports instead."""
  src = (HERE / "ripple.bend").read_text()
  assert "def RP_DAMP() -> F32: 0.995" in src, "the plant's anchor moved; it rewrites RP_DAMP"
  PLANT_RIPPLE.write_text(src.replace("def RP_DAMP() -> F32: 0.995", "def RP_DAMP() -> F32: 0.9"))
  run = (HERE / "shader-run.bend").read_text()
  assert "import ./ripple.bend as RP" in run, "the plant's import anchor moved; it imports RP"
  PLANT_RUN.write_text(run.replace("import ./ripple.bend as RP", "import ./plantripple.bend as RP"))
  return PLANT_RUN, PLANT_RIPPLE


def values_from(text: str, label: str) -> list[float] | None:
  """the `out=` row of a lane, or None if it printed none."""
  for line in text.splitlines():
    if line.startswith("out="):
      return [float(x) for x in line[len("out="):].split()]
  return None


def main() -> int:
  ap = argparse.ArgumentParser()
  ap.add_argument("--plant", action="store_true", help="the gate must go RED")
  args = ap.parse_args()
  if not BEND.exists() or not PY.exists():
    print("REFUSED -- bin/bend or .venv/bin/python is absent")
    return REFUSED
  env = dict(os.environ)

  runner = HERE / "shader-run.bend"
  if args.plant:
    runner, ripple = plant()
  r = subprocess.run([str(BEND), str(runner), "ripple"],
                     cwd=ROOT, capture_output=True, text=True, env=env)
  if args.plant:
    runner.unlink()
    ripple.unlink()
  if r.returncode != 0:
    print(f"FAIL -- the runner did not build the ripple's kernel: rc={r.returncode} "
          f"{(r.stderr or r.stdout).strip()[:300]}")
    return FAIL
  port = values_from(r.stdout, "port")
  if not port:
    print("DEAD -- the runner printed no values: a lane that printed nothing did not agree")
    return DEAD

  v = subprocess.run([str(PY), str(HERE / "upstream-ripple-oracle.py"), "--values"],
                     cwd=ROOT, capture_output=True, text=True, env=env)
  if v.returncode != 0:
    print(f"FAIL -- upstream's lane failed: rc={v.returncode} {(v.stderr or v.stdout).strip()[:300]}")
    return FAIL
  up = values_from(v.stdout, "upstream")
  if not up:
    print("DEAD -- upstream's lane printed no values: a lane that printed nothing did not agree")
    return DEAD

  if len(port) != 256 or len(up) != 256:
    print(f"FAIL -- the lanes printed {len(port)} and {len(up)} values, not 256")
    return FAIL

  worst, worst_at, exact = 0.0, -1, 0
  for i, (a, b) in enumerate(zip(port, up)):
    if a == b:
      exact += 1
    rel = abs(a - b) / max(1e-30, abs(b))
    if rel > worst:
      worst, worst_at = rel, i
  print(f"values: {len(port)} cells, {exact} bit-identical, worst relative difference "
        f"{worst:.3e} at cell {worst_at} (port {port[worst_at]:.6f} vs upstream {up[worst_at]:.6f})")
  if worst > TOL:
    print(f"FAIL -- the values differ by more than {TOL:.0e}")
    return FAIL
  if args.plant:
    print("PLANT DID NOT FIRE -- a changed damping still agreed, so the gate compares nothing")
    return FAIL
  print(f"PASS -- the port's ripple kernel and upstream's agree on all 256 cells")
  return PASS


if __name__ == "__main__":
  sys.exit(main())
