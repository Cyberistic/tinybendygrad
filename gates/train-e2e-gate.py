#!/usr/bin/env python3
"""train-e2e-gate.py -- DOES THE MODEL LEARN? Three forward/backward/Adam steps through the
port's own lane, compared to CPython.

    .venv/bin/python gates/train-e2e-gate.py            # PASS / FAIL / SKIP / REFUSED / DEAD
    .venv/bin/python gates/train-e2e-gate.py --plant     # one weight moved: every row must move

THE SUBJECT is `gates/train-e2e.bend`: a float32 two-layer MLP -- `x(4,4) -> Linear(4,8) ->
relu -> Linear(8,3) -> logits(4,3)` -- trained for THREE steps under `sum((logits-y)^2)` and
Adam, every kernel built by `schedule()` -> `rr_kernel_graph` -> `renderer/cstyle` ->
`Cpu.compile` -> `jit_loader` -> `Cpu.exec`, the lane `gates/exec-gate.bend` uses. Buffer 0 of
each run is the next run's input: the weights the loss kernel reads ARE the bytes Adam wrote.

COMPARED, per `gates/train-e2e-oracle.py`: `loss0..2`, `g1_<k>_<i>` (the 32-word dW1 the step
used), `g2_<k>_<i>` (the 24-word dW2), `w1_<k+1>_<i>` and `w2_<k+1>_<i>` (the weights after the
step). 339 rows. The five `*_sizes` rows are PORT-ONLY: they are the kernel ABI, and their ORDER
is the port's, so CPython cannot derive them -- the driver prints them and this gate checks they
are present and that every compared row is.

TWO ASSERTIONS, and the second is why a tolerance is needed at all:
  (a) THE LOSS STRICTLY DECREASES, step over step. A model that does not learn is not a model.
  (b) EVERY ROW AGREES within `TOL`. THE TOLERANCE IS 1e-5 ABSOLUTE, and the reason is float32
      ACCUMULATION ORDER, not slop: the port's C kernel sums a reduction in the order the
      linearizer emits and numpy sums with pairwise/BLAS order, so a dot product of 4 or 8
      terms whose largest product is ~1 has an f32 rounding spread of a few ulp -- 2^-24 of the
      running sum, i.e. ~6e-8 per term, ~5e-7 for the sums here, and Adam's division by
      `sqrt(v)+eps` amplifies that by at most ~100 when v is tiny (the first step, v ~ g^2/1000).
      1e-5 is ~20x the measured maximum on this fixture and still 700x smaller than the
      SMALLEST per-step loss decrement, MEASURED by `gates/train-e2e-oracle.py`: 4.126129150
      -> 4.119037628 -> 4.111967087, i.e. 7.092e-3 then 7.071e-3 -- so the DECREASE test
      cannot be satisfied by noise. The gate PRINTS the measured max per step, so the margin is
      a reading and not a claim.

WHY THE LOSS IS `sum((logits-y)^2)` AND NOT `cross_entropy`. `mixin/loss.bend` ports
`cross_entropy` and `sparse_categorical_crossentropy`, and THIS BUILD CANNOT RUN EITHER.
MEASURED, `gates/train-e2e.bend sizes`:
    cand0_sizes=                 mean((logits-y)^2)          NO KERNEL
    cand1_sizes=4,64,128,96,48,0 sum((logits-y)^2)           schedules
    cand2_sizes=4,48,64,128,96,0 binary_crossentropy_logits   schedules, then C does not compile
    cand3_sizes=                 mean(|logits-y|)            NO KERNEL
    cand4_sizes=                 cross_entropy               NO KERNEL
and the isolated probes behind that fifth line are in `gates/train-e2e.bend`'s header: a binary
op whose operand is the EXPAND of a REDUCE result schedules no kernel, while the same reduce
alone and an EXPAND of a BUFFER both do. `log_softmax` IS that subtract, so every loss in
`mixin/loss.bend` that is a proper scoring rule is refused, and the mean-reduced arms of the
squared error with it. The two arms that schedule are a `sum` of squares and
`binary_crossentropy_logits`, and the latter reaches `renderer/cstyle.bend`'s
`code_for_clang` LOG2 arm, which the port answers `UNHANDLED` because the transcendental
DECOMPOSITION this build needs is not run before rendering (MEASURED: the emitted C is
`(*buf0 = ... (UNHANDLED(Ops.LOG2)*0.693147f) ...)`). The lane therefore trains on `sum` of
squares, and the CE refusal is a MEASUREMENT, not a choice.

EXIT STATUS: 0 the loss decreased and all 339 rows agree · 1 a row disagreed, the loss did not
decrease, or the plant stayed green · 3 REFUSED, the driver did not compile or the oracle did
not answer 339 rows · 4 SKIP, the port scheduled NO kernel for the lane (the blocker above), so
this gate measured nothing and says so · 5 DEAD, the driver emitted no rows at all.
`SKIP` IS NOT `PASS`: `AGENTS.md`'s five verdicts, and 4 is the exit for one.
"""
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from bendlock import bend_lock                                            # noqa: E402
from gatekit import BEND, PY, PASS, FAIL, REFUSED, SKIP, DEAD             # noqa: E402

TOL = 1e-5
SIZES = ("loss_sizes", "grad32_sizes", "grad24_sizes", "adamp32_sizes", "adamp24_sizes")
COMPARED = (tuple(f"loss{k}" for k in range(3))
            + tuple(f"g1_{k}_{i}" for k in range(3) for i in range(32))
            + tuple(f"g2_{k}_{i}" for k in range(3) for i in range(24))
            + tuple(f"w1_{k}_{i}" for k in (1, 2, 3) for i in range(32))
            + tuple(f"w2_{k}_{i}" for k in (1, 2, 3) for i in range(24)))
ART = HERE / "artifacts" / "train-e2e"


def rows_of(text, names):
    out = {}
    for line in text.splitlines():
        if "=" in line and not line.startswith(" "):
            k, _, v = line.partition("=")
            if k in names:
                out[k] = v
    return out


def f32(word):
    """A little-endian eight-hex-digit word as the float it is."""
    return __import__("struct").unpack("<f", bytes.fromhex(word))[0]


def build():
    ART.mkdir(parents=True, exist_ok=True)
    exe = ART / "gate.bin"
    if exe.exists():
        exe.unlink()
    with bend_lock():
        c = subprocess.run([str(BEND), str(HERE / "train-e2e.bend"), "-o", str(exe)],
                           capture_output=True, text=True)
    if c.returncode != 0 or not exe.exists():
        print(f"REFUSED: the driver did not compile: {(c.stderr or '').strip()[:400]}",
              file=sys.stderr)
        return None
    return exe


def main(argv):
    plant = "--plant" in argv

    oracle = subprocess.run([str(PY), str(HERE / "train-e2e-oracle.py")],
                            capture_output=True, text=True)
    py_rows = rows_of(oracle.stdout, COMPARED)
    if oracle.returncode != 0 or len(py_rows) != len(COMPARED):
        print(f"REFUSED: the oracle emitted {len(py_rows)}/{len(COMPARED)} rows: "
              f"{(oracle.stderr or '').strip()[:300]}", file=sys.stderr)
        return REFUSED

    exe = build()
    if exe is None:
        return REFUSED

    c = subprocess.run([str(exe)] + (["mut"] if plant else []), capture_output=True, text=True)
    port = rows_of(c.stdout, SIZES + COMPARED)
    got_sizes = rows_of(c.stdout, SIZES)
    print(f"== py: {len(py_rows)}/{len(COMPARED)} compared rows | bn: "
          f"{sum(1 for r in COMPARED if r in port)}/{len(COMPARED)} rows")
    if not port and not got_sizes:
        print(f"DEAD: the compiled driver emitted no rows\n{(c.stderr or '').strip()[:300]}",
              file=sys.stderr)
        return DEAD

    # THE PORT'S OWN ABI ROWS, printed before any verdict: they are what says WHY a lane that
    # produced no value produced no value, and an empty one is the schedule answering NO KERNEL.
    empty = [r for r in SIZES if not got_sizes.get(r)]
    for r in SIZES:
        print(f"  {r}={got_sizes.get(r, '<missing>')}")
    if empty:
        print(f"SKIP: the port scheduled NO kernel for {empty} -- measured, so this lane "
              f"measured nothing. See this file's header for the isolated cause "
              f"(`cand0/cand3/cand4_sizes` are empty, `cand1_sizes` is not).", file=sys.stderr)
        return SKIP

    missing = [r for r in COMPARED if r not in port]
    if missing:
        fail = [l for l in c.stdout.splitlines() if l.startswith("exec_fail")]
        print(f"FAIL: the port lane did not emit {len(missing)} compared rows "
              f"({missing[:4]}...); exec: {fail[:1]}", file=sys.stderr)
        return FAIL

    loss = [f32(port[f"loss{k}"]) for k in range(3)]
    dec = loss[1] < loss[0] and loss[2] < loss[1]
    print("  loss: " + " -> ".join(f"{v:.9f}" for v in loss) + ("  DECREASING" if dec else "  NOT"))

    worst = 0.0
    differ = []
    for r in COMPARED:
        p, q = f32(port[r]), f32(py_rows[r])
        d = abs(p - q)
        worst = max(worst, d)
        if d > TOL:
            differ.append((r, q, p, d))
    print(f"  max |bn-py| = {worst:.3e} over {len(COMPARED)} rows (tol {TOL:.0e})")

    if plant:
        moved = sum(1 for r in COMPARED if f32(port[r]) != f32(py_rows[r]))
        if moved == len(COMPARED):
            print(f"PLANT RED: all {len(COMPARED)} compared rows moved -- the comparison can fail")
            return PASS
        print(f"PLANT GREEN: only {moved}/{len(COMPARED)} rows moved -- this gate measures nothing",
              file=sys.stderr)
        return FAIL

    if differ:
        for r, q, p, d in differ[:8]:
            print(f"  {r}: py={q:.9g} bn={p:.9g} |d|={d:.3e}")
        print(f"FAIL: {len(differ)}/{len(COMPARED)} compared rows outside {TOL:.0e}", file=sys.stderr)
        return FAIL
    if not dec:
        print("FAIL: the loss did not strictly decrease over three steps", file=sys.stderr)
        return FAIL
    print(f"PASS: {len(COMPARED)}/{len(COMPARED)} rows within {TOL:.0e} and the loss fell "
          f"{loss[0]:.6f} -> {loss[2]:.6f} over three Adam steps")
    return PASS


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
