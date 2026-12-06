#!/usr/bin/env python3
"""ops_nv-gate.py -- THE WITNESS for `gates/ops_nv-gate.bend`, 2,409 lines nothing ran.

    .venv/bin/python gates/ops_nv-gate.py             # PASS / FAIL / DEAD / REFUSED
    .venv/bin/python gates/ops_nv-gate.py --plant     # prove the gate can go RED
    .venv/bin/python gates/ops_nv-gate.py --regen     # re-take the baseline, and SAY so

WHY THIS FILE EXISTS, MEASURED 2026-12-07. The driver prints 634 rows and no `.py` ran
it. `gates/ops-nv-gate.py` is named for the PORT, and it runs
`tinybendygrad/runtime/ops_nv.bend` -- a file whose lane is now two lines -- and it is
REFUSED because its oracle imports `tinygrad.runtime.support.hcq2`, a module this
upstream pin does not have. So the rows moved to the driver and the gate stayed behind.
The driver is not empty and it is not blind: one token in `def W32() -> U32: 4` (the
4-byte word the kernel-argument offsets are built from) moves 13 of 634 rows.

EVERY ROW IS CHECKED, AND THE TWO KINDS ARE NEVER ADDED TOGETHER:

  * COMPARED (543). `oracles/tinybendygrad_runtime_ops_nv.bend.nv-oracle.rows` is the
    CPython lane this port was measured against: 547 rows, 543 of them also printed by
    the driver, every one agreeing at HEAD. It is a STORED answer -- the script that
    produced it names a module the pin no longer has -- so the gate says STORED on
    every run instead of implying it re-derived anything.
  * DECLARED (4). `nv_qmd_wide_v3/_v5` and `nv_qmd_straddle_v3/_v5` are ORACLE-ONLY by
    the port's own header: they measure the two generated QMD field tables the port
    does not carry, and the oracle ASSERTS them at zero instead of emitting them. The
    reason is the port's, and the gate does not restate it as its own.
  * BASELINE (87). No CPython row exists for these (the port's own matcher vocabulary,
    the mock path, the modelled ioctl init sequence, `device.bend` projections). They
    are pinned in `gates/ops_nv-gate.rows`, which detects MOVEMENT, not correctness,
    and every one is labelled as such here rather than counted as coverage.
"""
import hashlib
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
from bendlock import bend_lock  # noqa: E402
from gatekit import DEAD, FAIL, PASS, REFUSED, verdict_of  # noqa: E402

DRIVER = HERE / "ops_nv-gate.bend"
BASELINE = HERE / "ops_nv-gate.rows"
ORACLE = ROOT / "oracles" / "tinybendygrad_runtime_ops_nv.bend.nv-oracle.rows"
BEND = ROOT / "bin" / "bend"
BOUNDED = ROOT / "checks" / "bounded.py"
PY = ROOT / ".venv" / "bin" / "python"
PORT = ROOT / "tinybendygrad" / "runtime" / "ops_nv.bend"
MEM_MB = 4096

# MEASURED 2026-12-07: 634 rows, 543 comparisons. FLOORS, not equalities: a unit may
# add rows; a SHRINK is the lost claim this catches.
MIN_ROWS = 634
MIN_COMPARED = 543

# THE PLANT THE DECISION WAS MADE ON. `W32` is the 4-byte word, and the offsets the
# driver prints are built from it, so a wrong width moves the value of every offset.
PLANT = ("def W32() -> U32: 4", "def W32() -> U32: 5", "nv_args_at256", "256,264,272,280,284")

# ORACLE-ONLY BY THE PORT'S OWN HEADER (`ops_nv.bend:59`): the oracle asserts these at
# zero; the port carries neither generated table, so there is no row to compare.
DECLARED = {"nv_qmd_wide_v3", "nv_qmd_wide_v5", "nv_qmd_straddle_v3", "nv_qmd_straddle_v5"}


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def run_driver():
    with bend_lock():
        p = subprocess.run([str(PY), str(BOUNDED), "--mb", str(MEM_MB), "--",
                            str(BEND), str(DRIVER)], capture_output=True, text=True)
    token = ""
    for line in p.stderr.splitlines():
        m = re.search(r"\[bounded\] (\S+)", line)
        if m:
            token = m.group(1)
    rows, dup = {}, []
    for line in p.stdout.splitlines():
        if "=" not in line:
            continue
        name, _, value = line.partition("=")
        name = name.strip()
        if name in rows:
            dup.append(name)
        rows[name] = value.strip()
    return rows, dup, token


def oracle():
    values = {}
    for line in ORACLE.read_text().splitlines():
        if "=" in line and not line.startswith("#"):
            name, _, value = line.partition("=")
            values[name.strip()] = value.strip()
    return values


def baseline():
    if not BASELINE.exists():
        return None
    return dict(line.split("\t", 1) for line in BASELINE.read_text().splitlines() if "\t" in line)


def judge(rows, dup, token, pinned):
    say = [f"ops_nv-gate: {len(rows)} rows from gates/ops_nv-gate.bend  "
           f"[bounded] {token or 'ABSENT'}"]
    if not rows:
        say.append("ops_nv-gate: DEAD -- the driver ran and printed no rows")
        return DEAD, say, {}
    if token != "WITHIN-LIMITS":
        say.append(f"ops_nv-gate: DEAD -- the driver did not finish under the bound ({token})")
        return DEAD, say, {}
    if dup:
        say.append(f"ops_nv-gate: FAIL -- duplicate row names: {', '.join(dup[:8])}")
        return FAIL, say, {}
    if len(rows) < MIN_ROWS:
        say.append(f"ops_nv-gate: FAIL -- surface SHRANK: {len(rows)} rows, floor {MIN_ROWS}")
        return FAIL, say, {}
    want = oracle()
    wrong, compared = [], []
    for name, value in sorted(want.items()):
        if name in DECLARED:
            continue
        if name not in rows:
            wrong.append(f"{name}: the oracle answers it and the driver does not print it")
            continue
        compared.append(name)
        if rows[name] != value:
            wrong.append(f"{name}: bend={rows[name]!r} cpython={value!r}")
    no_oracle = {n: v for n, v in sorted(rows.items())
                 if n not in want and n not in DECLARED}
    for name, value in no_oracle.items():
        if name not in pinned:
            wrong.append(f"{name}: NEW ROW, absent from {BASELINE.name}; re-take with --regen")
        elif pinned[name] != value:
            wrong.append(f"{name}: bend={value!r} baseline={pinned[name]!r} (MOVED, not adjudicated)")
    for name in sorted(set(pinned) - set(no_oracle)):
        wrong.append(f"{name}: baseline row the driver no longer prints")
    say.append(f"ops_nv-gate: COMPARED {len(compared)} vs CPython  BASELINE {len(no_oracle)}  "
               f"DECLARED {len(DECLARED)} (oracle-side)  total {len(rows)}")
    say.append(f"ops_nv-gate: oracle {ORACLE.relative_to(ROOT)} ({len(want)} rows); STORED "
               f"CPython answers, not re-derived here")
    if len(compared) < MIN_COMPARED:
        say.append(f"ops_nv-gate: FAIL -- only {len(compared)} comparisons, floor {MIN_COMPARED}")
    for w in wrong[:20]:
        say.append("ops_nv-gate: FAIL -- " + w)
    if len(wrong) > 20:
        say.append(f"ops_nv-gate: ... and {len(wrong) - 20} more")
    if wrong or len(compared) < MIN_COMPARED:
        return FAIL, say, no_oracle
    say.append(f"ops_nv-gate: PASS -- {len(compared)} comparisons, 0 disagreements; "
               f"{len(no_oracle)} baseline rows unchanged (movement only: see --plant)")
    return PASS, say, no_oracle


def plant():
    old, new, row, before_value = PLANT
    text = PORT.read_text()
    if text.count(old) != 1:
        print(f"ops_nv-gate: REFUSED -- the plant site occurs {text.count(old)} times")
        return REFUSED
    before = sha(PORT)
    try:
        PORT.write_text(text.replace(old, new))
        rows, dup, token = run_driver()
        code, say, _ = judge(rows, dup, token, baseline())
        for line in say:
            print(line)
        moved = rows.get(row)
        if code != FAIL or moved == before_value:
            print(f"ops_nv-gate: FAIL -- plant did not move {row}; verdict "
                  f"{verdict_of(code)}, value {moved!r}")
            return FAIL
        print(f"ops_nv-gate: PASS -- plant {old!r} -> {new!r} moved {row} "
              f"{before_value!r} -> {moved!r}, and the gate went {verdict_of(code)}")
        return PASS
    finally:
        PORT.write_text(text)
        after = sha(PORT)
        print(f"ops_nv-gate: restored {PORT.relative_to(ROOT)} sha256 {after[:12]} "
              f"{'== before' if before == after else '!= BEFORE -- TREE DIRTY'}")
        if before != after:
            raise SystemExit(REFUSED)


def main():
    if "--plant" in sys.argv:
        return plant()
    for p in (BEND, DRIVER, ORACLE, BOUNDED):
        if not p.exists():
            print(f"ops_nv-gate: REFUSED -- missing {p.relative_to(ROOT)}")
            return REFUSED
    pinned = baseline()
    if pinned is None and "--regen" not in sys.argv:
        print(f"ops_nv-gate: REFUSED -- missing {BASELINE.relative_to(ROOT)} (a gate input; "
              f"re-take with --regen)")
        return REFUSED
    rows, dup, token = run_driver()
    if "--regen" in sys.argv:
        if not rows or token != "WITHIN-LIMITS" or dup:
            print(f"ops_nv-gate: REFUSED -- cannot re-take from {len(rows)} rows, "
                  f"token {token or 'ABSENT'}, {len(dup)} duplicates")
            return REFUSED
        want = oracle()
        wrong = [n for n in set(want) - DECLARED if n in rows and rows[n] != want[n]]
        if wrong or len(want) - len(DECLARED) < MIN_COMPARED:
            print(f"ops_nv-gate: REFUSED -- the CPython half is red ({len(wrong)} wrong); "
                  f"a baseline cannot outrank it")
            return REFUSED
        no_oracle = {n: v for n, v in rows.items() if n not in want and n not in DECLARED}
        before = pinned or {}
        moved = sorted(n for n in no_oracle if before.get(n) != no_oracle[n])
        BASELINE.write_text("".join(f"{n}\t{no_oracle[n]}\n" for n in sorted(no_oracle)))
        print(f"ops_nv-gate: WROTE {BASELINE.relative_to(ROOT)}: {len(no_oracle)} rows, "
              f"{len(moved)} changed")
        for n in moved[:20]:
            print(f"ops_nv-gate: changed {n}: {before.get(n)!r} -> {no_oracle[n]!r}")
        return PASS
    code, say, _ = judge(rows, dup, token, pinned)
    for line in say:
        print(line)
    return code


if __name__ == "__main__":
    sys.exit(main())
