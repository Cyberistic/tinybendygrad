#!/usr/bin/env python3
"""ops-gate.py -- THE WITNESS for `gates/ops-gate.bend`, the largest unwitnessed driver in the tree.

    .venv/bin/python gates/ops-gate.py             # PASS / FAIL / DEAD / REFUSED
    .venv/bin/python gates/ops-gate.py --plant     # prove the gate can go RED (both plants)
    .venv/bin/python gates/ops-gate.py --regen     # re-take `gates/ops-gate.rows`, and SAY so

WHY THIS FILE EXISTS, MEASURED 2026-12-07. `gates/ops-gate.bend` was 3,330 lines printing 342
rows and no `.py` RAN it: `rg -l 'ops-gate' gates/*.py checks/*.py` answers only
`gates/port-arity-gate.py` and `checks/repro-paths.py`, both in PROSE. The driver exits 0
whatever its rows say, so every claim it carried was invisible. The question was not "is it
unwitnessed" but "can it see a defect", and the plant answered YES: one token in
`tinybendygrad/uop/ops.bend` moved 7 of 342 rows (`AxisType.value`'s `AXIS_LOOP` 6 -> 5) and a
second moved 5 of 342 (`eq_arg.ABlob` comparing its own key instead of the arg's, the recorded
`ops.bend:3932` defect). A driver that can see a defect is a WITNESS WITHOUT A WITNESS, so it
is wired here, not deleted.

EVERY ROW IS CHECKED, AND THE TWO KINDS OF CHECK ARE NEVER ADDED TOGETHER:

  * COMPARED (64). `oracles/ops-py-upstream.rows` is a CPython lane for this row set, left in
    the tree when its `.sh` was deleted by 3f0e70ff1e22 ("Python only"). 64 rows are comparable
    today and every one agrees. This is the only half that can say WHICH SIDE IS WRONG.
  * DECLARED (24). A row whose name is in one of the oracle's 26 `#bend_only_<family>=<reason>`
    lines is a divergence the port cannot avoid (`ARange`'s field order, `AxisType.REDUCE`/
    `UNROLL`, `UPat` behind P3). The reason is the oracle's, not this file's.
  * BASELINE (254). No CPython row exists for these. They are pinned in `gates/ops-gate.rows`,
    which detects MOVEMENT and not correctness, and the reasons are stated where a reader
    meets them: a moved value is a change, and `--plant` is the table that pairs a known defect
    with the rows it moves.

WHAT THIS GATE DOES NOT HAVE. The oracle's `#shared_tree` names `.agents/slop/opstree`, a
`git archive upstream/master` snapshot the 3,603-file sweep deleted; those answers are STORED,
not re-derivable here. A stored oracle is a third party's number, so the comparison is labelled
as such rather than passed off as a re-run.

A ROW THAT CAN CHANGE WITHOUT THIS GATE SEEING IT IS NOT WITNESSED. So the gate fails on a
SHRUNK surface too: fewer than 342 rows, fewer than 64 comparisons, a duplicate name, a row
absent from the baseline, or a driver that exits 0 having printed nothing (`DEAD`, never
`PASS`).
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

DRIVER = HERE / "ops-gate.bend"
BASELINE = HERE / "ops-gate.rows"
ORACLE = ROOT / "oracles" / "ops-py-upstream.rows"
BEND = ROOT / "bin" / "bend"
BOUNDED = ROOT / "checks" / "bounded.py"
PY = ROOT / ".venv" / "bin" / "python"
PORT = ROOT / "tinybendygrad" / "uop" / "ops.bend"
MEM_MB = 4096

# MEASURED 2026-12-07: `wc -l gates/ops-gate.bend` = 3,330 and the driver prints 342 rows.
# FLOORS, not equalities: a unit may add rows, and a gate that forbade that would be edited
# into uselessness. A SHRINK is what this catches, because a shrink is a lost claim.
MIN_ROWS = 342
MIN_COMPARED = 64

# THE PLANTS THE DECISION WAS MADE ON, kept as the gate's own falsifier. `axis_loop` moves
# rows the ORACLE covers; `blob_key` moves rows only the BASELINE covers, so a green
# `--plant` says both halves are live.
PLANTS = {
    "axis_loop": ("    case AXIS_LOOP{}: 6\n", "    case AXIS_LOOP{}: 5\n", "axv_LOOP", "6", "5"),
    "blob_key": ("    case ABlob{y1}: eq_u32(bs, y1)", "    case ABlob{y1}: eq_u32(bs, bs)",
                 "blob_sweep", "True", "False"),
}

# The oracle's own meta lines. `#shared_axis_*` is NOT meta: it is four gated rows.
META = ("#shared_tree", "#existing_rows")


def oracle():
    values, declared = {}, []
    for line in ORACLE.read_text().splitlines():
        if line.startswith("#bend_only_"):
            fam, _, why = line[len("#bend_only_"):].partition("=")
            declared.append((fam, why))
        elif line.startswith(META) or not line.strip():
            continue
        elif "=" in line:
            name, _, value = line.partition("=")
            values[name] = value
    return values, declared


def declared(name, families) -> bool:
    """A PREFIX match, which is the deleted shell gate's own rule: two families are prefixes
    (`rngarg_*`, `rngspec_*`) and one family is a prefix of another (`cycle`/`cycle_terminates`)."""
    return any(name.startswith(fam) for fam, _ in families)


def baseline():
    if not BASELINE.exists():
        return None
    return dict(line.split("\t", 1) for line in BASELINE.read_text().splitlines() if "\t" in line)


def run_driver() -> tuple[dict[str, str], list[str], str]:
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
        if name in rows:
            dup.append(name)
        rows[name] = value
    return rows, dup, token


def oracle_check(rows):
    """The half that can say WHICH SIDE IS WRONG: (compared, wrong, missing)."""
    values, families = oracle()
    compared, wrong, missing = [], [], []
    for name, want in sorted(values.items()):
        if declared(name, families):
            continue
        if name not in rows:
            missing.append(name)
            continue
        compared.append(name)
        if rows[name] != want:
            wrong.append(f"{name}: bend={rows[name]!r} cpython={want!r}")
    return compared, wrong, missing, values, families


def judge(rows, dup, token, pinned):
    """(exit, lines, baseline rows). The only place that decides anything."""
    say = [f"ops-gate: {len(rows)} rows from gates/ops-gate.bend  [bounded] {token or 'ABSENT'}"]
    if not rows:
        say.append("ops-gate: DEAD -- the driver ran and printed no rows")
        return DEAD, say, {}
    if token != "WITHIN-LIMITS":
        say.append(f"ops-gate: DEAD -- the driver did not finish under the bound ({token})")
        return DEAD, say, {}
    if dup:
        say.append(f"ops-gate: FAIL -- duplicate row names: {', '.join(dup[:8])}")
        return FAIL, say, {}
    if len(rows) < MIN_ROWS:
        say.append(f"ops-gate: FAIL -- surface SHRANK: {len(rows)} rows, floor {MIN_ROWS}")
        return FAIL, say, {}
    compared, wrong, missing, values, families = oracle_check(rows)
    no_oracle = {}
    for name, value in sorted(rows.items()):
        if name in values or declared(name, families):
            continue
        no_oracle[name] = value
        if name not in pinned:
            wrong.append(f"{name}: NEW ROW, absent from {BASELINE.name}; re-take with --regen")
        elif pinned[name] != value:
            wrong.append(f"{name}: bend={value!r} baseline={pinned[name]!r} (MOVED, not adjudicated)")
    for name in sorted(set(pinned) - set(no_oracle)):
        wrong.append(f"{name}: baseline row the driver no longer prints")
    say.append(f"ops-gate: COMPARED {len(compared)} vs CPython  BASELINE {len(no_oracle)}  "
               f"DECLARED {len(rows) - len(compared) - len(no_oracle)}  total {len(rows)}")
    say.append(f"ops-gate: oracle {ORACLE.relative_to(ROOT)} ({len(values)} rows / "
               f"{len(families)} declared families); its tree is GONE, so these are STORED "
               f"CPython answers and nothing here re-derives them")
    if len(compared) < MIN_COMPARED:
        say.append(f"ops-gate: FAIL -- only {len(compared)} comparisons, floor {MIN_COMPARED}")
    if missing:
        say.append(f"ops-gate: FAIL -- {len(missing)} oracle rows have no row here: "
                   f"{', '.join(missing[:8])}")
    for w in wrong[:20]:
        say.append("ops-gate: FAIL -- " + w)
    if len(wrong) > 20:
        say.append(f"ops-gate: ... and {len(wrong) - 20} more")
    if missing or wrong or len(compared) < MIN_COMPARED:
        return FAIL, say, no_oracle
    say.append(f"ops-gate: PASS -- {len(compared)} comparisons, 0 disagreements; "
               f"{len(no_oracle)} baseline rows unchanged (movement only: see --plant)")
    return PASS, say, no_oracle


def plant(name: str) -> int:
    """Apply one token, require the gate to go RED naming the row, restore in `finally`."""
    old, new, row, was, now = PLANTS[name]
    text = PORT.read_text()
    if text.count(old) != 1:
        print(f"ops-gate: REFUSED -- plant {name}: the site occurs {text.count(old)} times")
        return REFUSED
    try:
        PORT.write_text(text.replace(old, new))
        rows, dup, token = run_driver()
        code, say, _ = judge(rows, dup, token, baseline())
        for line in say:
            print(line)
        if code != FAIL or rows.get(row) != now:
            print(f"ops-gate: FAIL -- plant {name} did not move {row} ({was} -> {now}); "
                  f"verdict {verdict_of(code)}, value {rows.get(row)!r}")
            return FAIL
        print(f"ops-gate: PASS -- plant {name} moved {row} {was} -> {now} and the gate went "
              f"{verdict_of(code)}")
        return PASS
    finally:
        PORT.write_text(text)
        print(f"ops-gate: restored {PORT.relative_to(ROOT)} "
              f"(sha256 {hashlib.sha256(PORT.read_bytes()).hexdigest()[:12]})")


def main() -> int:
    if "--plant" in sys.argv:
        i = sys.argv.index("--plant")
        names = sys.argv[i + 1:] or ["axis_loop", "blob_key"]
        return max(plant(n) for n in names)
    for p in (BEND, DRIVER, ORACLE, BOUNDED):
        if not p.exists():
            print(f"ops-gate: REFUSED -- missing {p.relative_to(ROOT)}")
            return REFUSED
    pinned = baseline()
    if pinned is None and "--regen" not in sys.argv:
        print(f"ops-gate: REFUSED -- missing {BASELINE.relative_to(ROOT)} (a gate input; "
              f"re-take with --regen)")
        return REFUSED
    rows, dup, token = run_driver()
    if "--regen" in sys.argv:
        # REGEN IS NOT A PASS: it is a WRITE, it refuses when the ORACLE half is red, and it
        # reports how many baseline lines moved so the diff is not silent.
        if not rows or token != "WITHIN-LIMITS" or dup:
            print(f"ops-gate: REFUSED -- cannot re-take the baseline from a run of "
                  f"{len(rows)} rows, token {token or 'ABSENT'}, {len(dup)} duplicates")
            return REFUSED
        compared, wrong, missing, values, families = oracle_check(rows)
        if wrong or missing or len(compared) < MIN_COMPARED:
            print(f"ops-gate: REFUSED -- the CPython half is red ({len(compared)} compared, "
                  f"{len(wrong)} wrong, {len(missing)} missing); a baseline cannot outrank it")
            for w in (wrong + [f"{m}: missing" for m in missing])[:10]:
                print("ops-gate: " + w)
            return REFUSED
        no_oracle = {n: v for n, v in rows.items()
                     if n not in values and not declared(n, families)}
        before = pinned or {}
        moved = sorted(n for n in no_oracle if before.get(n) != no_oracle[n])
        same = len(set(no_oracle) & set(before)) - len(moved)
        BASELINE.write_text("".join(f"{n}\t{no_oracle[n]}\n" for n in sorted(no_oracle)))
        print(f"ops-gate: WROTE {BASELINE.relative_to(ROOT)}: {len(no_oracle)} rows, "
              f"{len(moved)} changed, {same} same")
        if before:
            for n in moved:
                print(f"ops-gate: changed {n}: {before.get(n)!r} -> {no_oracle[n]!r}")
        return PASS
    code, say, _ = judge(rows, dup, token, pinned)
    for line in say:
        print(line)
    return code


if __name__ == "__main__":
    sys.exit(main())
