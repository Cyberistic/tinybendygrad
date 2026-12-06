"""Per-file BEND sweep: run each upstream test file under DEV=BEND in its own pytest process.

WHY PER-FILE AND NOT ONE PROCESS. conftest.py installs a per-test watchdog
(faulthandler.dump_traceback_later(TEST_TIMEOUT, exit=True)) that kills the WHOLE pytest process. So one
slow test in a 200-test file takes the other 199 down with it, and a single whole-suite run reports
nothing about them. A process per file bounds that blast radius to one file.

THE FIVE NUMBERS ASKED OF EVERY RUN: collected, passed, failed, errored, skipped (+xfailed). A file that
prints no pytest summary measured NOTHING -- it is ABORTED or KILLED-BY-SWEEP, never a pass.

Population by DISCOVERY (doctrine 1): os.walk over test/null for test_*.py, never a hand list.

THE INJECTION (2026-12-05). DEV=BEND alone has NOT resolved since c2a66ea41 moved ops_bend.py out of
tinygrad/ -- tinygrad/device.py:39 imports `tinygrad.runtime.ops_bend`, which no longer exists, so
every BEND run died with ModuleNotFoundError and this sweep could not run at all. `bendinject.py`
beside this file registers the root module under the name tinygrad looks for; it is loaded with `-p`
for DEV=BEND only, so a CPU control still runs upstream's suite untouched.

    .venv/bin/python sweep.py [DEV] [PER_FILE_TIMEOUT] [TAG]
    BEND_C=0 .venv/bin/python sweep.py BEND 90 interp     # the interpreter lane, into bend-interp/

TAG names the artifact directory and the TSV, so a new run does not overwrite the 2026-10-06 evidence
(`bend/`, `sweep-bend.tsv`) that REPORT.md cites.

`SWEEP_ONLY=stem,stem` NARROWS a run to those files. The population is still discovered; this is an
operator filter for a documented subset, and a row produced under it says so in the TSV header.

WHAT THE PASS COUNT DOES **NOT** MEAN. This sweep reports upstream's suite under a device NAME, and
MEASURED 2026-12-05 over all 83 files: **69 of 83 never enter the port's code** -- their `renders`
and `launches` columns are 0/0 and their green rows are change-detectors, CPython's front end
answering. Read `renders`/`launches` beside every pass count; a figure quoted without them is not a
measurement of the port. The 10 files that exceeded the per-file memory ceiling measured NOTHING and
their collected counts are reported separately, never folded into a denominator they did not answer.
"""
import os
import pathlib
import re
import subprocess
import sys
import time

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
DEV = sys.argv[1] if len(sys.argv) > 1 else "BEND"
PER_FILE_TIMEOUT = float(sys.argv[2]) if len(sys.argv) > 2 else 120.0
TAG = sys.argv[3] if len(sys.argv) > 3 else ""
TEST_TIMEOUT = str(int(PER_FILE_TIMEOUT * 0.8))
# EACH FILE IS BOUNDED, NOT THE SWEEP. MEASURED 2026-12-05: one 2048 MB ceiling around the whole sweep
# was reached by the FIRST file (test_allreduce, peak 2259 MB in 23 s) and `bounded.py` killed the sweep,
# so 82 files were never measured. `SWEEP_MB` is the per-file ceiling and the verdict token is per row.
MB = os.environ.get("SWEEP_MB", "2048")
OUT = HERE / (f"bend-{TAG}" if TAG else "bend")
OUT.mkdir(parents=True, exist_ok=True)

SUMMARY = re.compile(r"(\d+) (passed|failed|error|errors|skipped|xfailed|xpassed)")


def discover() -> list[pathlib.Path]:
    return sorted(p for p in (ROOT / "test" / "null").glob("test_*.py"))


def parse_counts(text: str) -> dict[str, int]:
    counts: dict[str, int] = {}
    for n, kind in SUMMARY.findall(text):
        key = {"error": "errored", "errors": "errored"}.get(kind, kind)
        counts[key] = counts.get(key, 0) + int(n)
    return counts


def verdict_for(text: str, rc: int, killed: bool) -> str:
    if killed:
        return "KILLED-BY-SWEEP"
    if "[bounded] KILLED-ON-MEMORY" in text:
        return "KILLED-ON-MEMORY"
    if "[bounded] TIMED-OUT" in text:
        return "BOUNDED-TIMEOUT"
    if "Timeout (" in text:
        return "FAULTHANDLER-TIMEOUT"
    if SUMMARY.search(text):
        return "COMPLETED" if rc == 0 else "COMPLETED-RED"
    return "ABORTED"


def pytest_cmd(f: pathlib.Path, *extra: str) -> list[str]:
    # EVERY pytest process gets its own bounded.py, so the memory verdict is PER FILE and a file that
    # exceeds the ceiling costs one row instead of the sweep.
    return [str(ROOT / ".venv/bin/python"), str(ROOT / "checks/bounded.py"), "--mb", MB,
            "--seconds", str(int(PER_FILE_TIMEOUT)), "--",
            str(ROOT / ".venv/bin/python"), "-m", "pytest", str(f.relative_to(ROOT)), "-q",
            "-p", "no:cacheprovider"] + (["-p", "bendinject", "-p", "bendcount"] if DEV == "BEND" else []) + list(extra)


def main() -> None:
    only = {s for s in os.environ.get("SWEEP_ONLY", "").split(",") if s}
    files = [f for f in discover() if not only or f.stem in only]
    print(f"# device={DEV} files={len(files)}{' of ' + str(len(discover())) if only else ''} "
          f"per_file_timeout={PER_FILE_TIMEOUT}s test_timeout={TEST_TIMEOUT}s per_file_mb={MB} "
          f"bend_c={os.environ.get('BEND_C', '1')} tag={TAG or '-'}")
    header = "file\tverdict\twall_s\tcollected\tpassed\tfailed\terrored\tskipped\txfailed\tdevices\trenders\tlaunches"
    print(header)
    rows = [header]
    for f in files:
        rec, cnt = OUT / f"{f.stem}.devices", OUT / f"{f.stem}.counts"
        env = {**os.environ, "DEV": DEV, "TEST_TIMEOUT": TEST_TIMEOUT, "BENDINJECT_RECORD": str(rec),
               "BENDCOUNT_RECORD": str(cnt)}
        if DEV == "BEND":
            env["PYTHONPATH"] = os.pathsep.join(p for p in (str(HERE), os.environ.get("PYTHONPATH", "")) if p)
        rec.unlink(missing_ok=True)
        cnt.unlink(missing_ok=True)
        # the denominator: collected test ids, from a collect-only pass (imports the module, runs nothing)
        try:
            cr = subprocess.run(pytest_cmd(f, "--collect-only"), cwd=ROOT, env=env, capture_output=True, text=True,
                                timeout=PER_FILE_TIMEOUT + 30)
            collected = sum(1 for ln in (cr.stdout or "").splitlines() if "::" in ln)
        except subprocess.TimeoutExpired:
            collected = 0
        t = time.perf_counter()
        killed = False
        try:
            r = subprocess.run(pytest_cmd(f, "--continue-on-collection-errors", "-rE"), cwd=ROOT, env=env,
                               capture_output=True, text=True, timeout=PER_FILE_TIMEOUT + 30)
            rc, out = r.returncode, r.stdout + r.stderr
        except subprocess.TimeoutExpired as e:
            killed = True
            rc = -1
            # BOTH streams: conftest's faulthandler writes its "Timeout (" traceback to a dup of fd 2, and
            # this used to read stdout only, so a faulthandler kill was mislabelled KILLED-BY-SWEEP.
            dec = lambda b: b.decode(errors="replace") if isinstance(b, bytes) else (b or "")
            out = dec(e.stdout) + dec(e.stderr)
        wall = time.perf_counter() - t
        (OUT / f"{f.stem}.out").write_text(out)
        c = parse_counts(out)
        v = verdict_for(out, rc, killed)
        devices = "+".join(rec.read_text().split()) if rec.exists() else "-"
        counts = dict(ln.split("=") for ln in cnt.read_text().split()) if cnt.exists() else {}
        row = "\t".join([str(f.relative_to(ROOT)), v, f"{wall:.1f}",
                         str(collected), str(c.get("passed", 0)), str(c.get("failed", 0)),
                         str(c.get("errored", 0)), str(c.get("skipped", 0)), str(c.get("xfailed", 0)), devices,
                         counts.get("renders", "-"), counts.get("launches", "-")])
        rows.append(row)
        print(row, flush=True)
    (HERE / f"sweep-{DEV.lower()}{'-' + TAG if TAG else ''}.tsv").write_text("\n".join(rows) + "\n")


if __name__ == "__main__":
    main()
