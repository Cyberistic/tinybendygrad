#!/usr/bin/env python3
"""rows-gate.py -- THE WITNESS for three drivers no `.py` ran.

    .venv/bin/python gates/rows-gate.py            # the three lanes
    .venv/bin/python gates/rows-gate.py --plant NAME
    .venv/bin/python gates/rows-gate.py --regen

WHY THIS FILE EXISTS. `gates/spec-gate.bend`, `gates/movement-gate.bend` and
`gates/divandmod-gate.bend` are the ONLY instruments that print their rows, and no
`.py` ran any of them: their rows could move and nothing would say so. A one-token
plant moves them (measured 2026-12-07: `spec` 1 of 25, `movement` 2 of 26,
`divandmod` 3 of 55), so they are live claims, not change-detectors -- a live claim
with no witness is the state this file ends.

WHAT IT CHECKS. Every row name the driver prints is in the baseline BESIDE this gate,
with the same value. It detects MOVEMENT, not correctness: the baseline is the port's
own answer today, and each driver's own comments name the CPython line it restates.
That is weaker than an oracle and stronger than nothing, and it says so on every run.

THE PLANTS are the three the decision was made on, kept as the gate's own falsifier:
each rewrites one token in the port, runs the lane, requires the named rows to move,
and restores the file with its sha256 asserted.
"""
import hashlib
import os
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
from bendlock import bend_lock  # noqa: E402

BEND = ROOT / "bin" / "bend"
BOUNDED = ROOT / "checks" / "bounded.py"
PY = ROOT / ".venv" / "bin" / "python"
MEM_MB = 4096

LANES = {
    "spec": ("spec-gate.bend", "spec-gate.rows"),
    "movement": ("movement-gate.bend", "movement-gate.rows"),
    "divandmod": ("divandmod-gate.bend", "divandmod-gate.rows"),
}

PLANTS = {
    "spec": ("tinybendygrad/uop/spec.bend",
             "def sh_0(+fx: F.Folded, +self: U32) -> O.Verdict:\n"
             "  O.pm_when(Bool.and(sp_op(fx, self, O.OpsSINK{}), sp_dt_is(fx, self, S.void())), O.VTrue{})",
             "def sh_0(+fx: F.Folded, +self: U32) -> O.Verdict:\n"
             "  O.pm_when(Bool.and(sp_op(fx, self, O.OpsSINK{}), sp_dt_is(fx, self, S.boolean())), O.VTrue{})",
             {"sink_ok"}),
    "movement": ("tinybendygrad/uop/movement.bend",
                 "U32.mul(i64_u32(o), 10)", "U32.mul(i64_u32(o), 11)",
                 {"shrink1_marg", "shrink2_marg"}),
    "divandmod": ("tinybendygrad/uop/divandmod.bend",
                  "    case False{}: 0", "    case False{}: 2",
                  {"zero_r05", "zero_r15", "zero_r25"}),
}


def sha(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def run(driver):
    with bend_lock():
        p = subprocess.run([str(PY), str(BOUNDED), "--mb", str(MEM_MB), "--",
                            str(BEND), str(HERE / driver)],
                           cwd=ROOT, capture_output=True, text=True)
    token = next((t for t in ("WITHIN-LIMITS", "KILLED-ON-MEMORY", "TIMED-OUT",
                              "NOT-STARTED", "NO-VERDICT") if t in p.stderr), "NO-TOKEN")
    rows = {}
    for line in p.stdout.splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            rows[k] = v
    return rows, token, p.returncode


def read(path):
    out = {}
    for line in Path(path).read_text().splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            out[k] = v
    return out


def check(name):
    driver, baseline = LANES[name]
    base = read(HERE / baseline)
    rows, token, rc = run(driver)
    if not rows:
        return "DEAD", ["  DEAD  %s printed no rows  [%s]" % (driver, token)]
    moved = sorted(k for k in set(base) | set(rows) if base.get(k) != rows.get(k))
    lines = ["  %-10s %-14s %d rows (baseline %d)  rc=%d" % (name, token, len(rows), len(base), rc)]
    for k in moved:
        lines.append("  %-10s %-18s baseline=%r driver=%r" % (name, k, base.get(k), rows.get(k)))
    return ("FAIL" if moved else "PASS"), lines


def plant(name):
    port, old, new, want = PLANTS[name]
    path = ROOT / port
    before = sha(path)
    body = path.read_text()
    if body.count(old) != 1:
        return "REFUSED", ["  REFUSED  plant target occurs %d times in %s" % (body.count(old), port)]
    driver = LANES[name][0]
    base, _, _ = run(driver)
    path.write_text(body.replace(old, new))
    try:
        rows, token, _ = run(driver)
    finally:
        path.write_text(body)
        if sha(path) != before:
            return "REFUSED", ["  REFUSED  restore failed for %s" % port]
    moved = {k for k in set(base) | set(rows) if base.get(k) != rows.get(k)}
    lines = ["  %-10s plant moves %d of %d rows  [%s]" % (name, len(moved), len(base), token)]
    for k in sorted(moved):
        lines.append("  %-10s %-18s %r -> %r" % (name, k, base.get(k), rows.get(k)))
    return ("PASS" if want <= moved else "FAIL"), lines


def main():
    names = list(LANES)
    if "--plant" in sys.argv:
        i = sys.argv.index("--plant")
        names = sys.argv[i + 1:] or names
        results = [plant(n) for n in names]
    elif "--regen" in sys.argv:
        for n, (driver, baseline) in LANES.items():
            rows, token, rc = run(driver)
            if not rows:
                print("rows-gate: REFUSED -- %s printed no rows [%s]" % (driver, token))
                return 3
            (HERE / baseline).write_text("".join("%s=%s\n" % kv for kv in rows.items()))
            print("rows-gate: regenerated %s (%d rows)" % (baseline, len(rows)))
        return 0
    else:
        results = [check(n) for n in names]

    verdicts = [v for v, _ in results]
    for _, lines in results:
        print("\n".join(lines))
    if "DEAD" in verdicts:
        print("rows-gate: DEAD")
        return 5
    if "REFUSED" in verdicts:
        print("rows-gate: REFUSED")
        return 3
    if "FAIL" in verdicts:
        print("rows-gate: FAIL")
        return 1
    print("rows-gate: PASS -- 3 drivers, every row equal to the baseline beside this gate "
          "(movement only; each driver's comments name the CPython line)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
