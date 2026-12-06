#!/usr/bin/env python3
"""seamsig-plant.py -- THE PLANT FOR `gates/seamsig-gate.py`: four arms, three of them red.

    .venv/bin/python gates/seamsig-plant.py            # every arm; exit 0 iff all four held
    .venv/bin/python gates/seamsig-plant.py --falsify  # ARM 1's expectation INVERTED; exit 1

**THE PLANT NEVER WRITES THE TREE.** Every arm copies `ops_bend.py` into a `tempfile.mkdtemp()`,
edits the COPY, and runs the gate with `--root` pointed at it. The oracle side needs no copy: the
gate resolves upstream declarations from the interpreter, so a copy of ONE file against the LIVE
oracle is exactly the seam this gate is about -- which is the same arrangement `gatekit` describes
for a gate that lives outside the tree.

THE ARMS, AND WHAT EACH ONE IS FOR. The first two are the two drifts this tree has already paid for;
the third is the same shape one directory over in a row kind the first two do not touch.

| arm | what is planted in the copy | expected | the row that must fire |
|---|---|---|---|
| 0 CONTROL | nothing | **PASS** | -- |
| 1 `links` | `BendProgram.__init__` back to `(self, dev, obj)` | **FAIL** | `override:...:BendProgram.__init__` |
| 2 `renderers` | `renderers` handed to `super().__init__` positionally again | **FAIL** | `supercall:...:Compiled.__init__` |
| 3 `attr` | `AddrSpace.GLOBAL` -> `AddrSpace.GLOBALZ` | **FAIL** | `attr:...:AddrSpace.GLOBAL` |
| 4 `oracle` | **none of ours**: a shim grows a required parameter on `Compiled.__init__` | **FAIL** | `supercall:...:Compiled.__init__` |

ARM 4 IS THE OTHER DIRECTION, AND IT IS THE ONE A PORT-SHAPED DETECTOR WOULD FAIL. Arms 1-3
edit the bridge and hold the oracle still; arm 4 holds the bridge still and moves the ORACLE, in a
`sitecustomize` shim on `PYTHONPATH` -- so `tinygrad/` is untouched and no upstream byte is edited.
If the gate only knew what `ops_bend.py` looks like, this arm would stay green.

ARM 0 IS THE CONTROL THAT MAKES THE OTHER FOUR MEAN SOMETHING: the same gate, the same copy
mechanism, the same `--root`, with nothing planted -- and it is green. Without it a reader could not
tell arms 1-3 from "this gate reds on any copy of `ops_bend.py`".

`--falsify` INVERTS ARM 1 AND MUST EXIT 1. A plant whose expectations cannot be violated proves
nothing; if arm 1 is asked to pass, the plant must fail, and that failure is the plant's own
self-test.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
GATE = HERE / "seamsig-gate.py"
BRIDGE = ROOT / "ops_bend.py"
PY = sys.executable

PASS, FAIL = 0, 1


def _links(text: str, _tmp: Path) -> str:
    """`d748ed082`: the constructor without upstream's `links`."""
    old = "def __init__(self, dev:'BendDevice', obj:TinyELF, links:dict[str,'BendProgram']):"
    return _swap(text, old, "def __init__(self, dev:'BendDevice', obj:TinyELF):")


def _renderers(text: str, _tmp: Path) -> str:
    """`71023d571`: `renderers` as a constructor argument after `Compiled` moved it to the class."""
    old = "super().__init__(device, HostAllocator(self), CPUProgram,"
    return _swap(text, old, "super().__init__(device, HostAllocator(self), [PortRenderer], CPUProgram,")


def _attr(text: str, _tmp: Path) -> str:
    """A renamed member of an upstream enum: the `AttributeError` that never gets a traceback."""
    return _swap(text, "u.addrspace is AddrSpace.ALU else", "u.addrspace is AddrSpace.ALUZ else")


SITECUSTOMIZE = """# AN ORACLE-SIDE MOVE, IN A SHIM: upstream grows a required parameter, which is the shape
# `renderers` had when `Compiled.__init__` carried it. `tinygrad/` is never edited.
import tinygrad.device as d
_orig = d.Compiled.__init__
def _init(self, device, allocator, runtime, newthing, arch=None, props=None):
    _orig(self, device, allocator, runtime, arch=arch, props=props)
d.Compiled.__init__ = _init
"""


def _oracle(text: str, tmp: Path) -> str:
    """Unchanged bridge, moved oracle: the shim travels beside the copy and `PYTHONPATH` performs it."""
    (tmp / "sitecustomize.py").write_text(SITECUSTOMIZE)
    return text


def _swap(text: str, old: str, new: str) -> str:
    """The plant, or a LOUD refusal. A replacement that silently does not apply plants nothing."""
    if text.count(old) != 1:
        raise SystemExit(f"seamsig-plant: {old!r} appears {text.count(old)} times in ops_bend.py -- "
                         f"the bridge moved and this arm no longer plants anything")
    return text.replace(old, new)


ARMS = (
    ("control", None, PASS, ""),
    ("links", _links, FAIL, "override:ops_bend.py:BendProgram.__init__"),
    ("renderers", _renderers, FAIL, "supercall:ops_bend.py:"),
    ("attr", _attr, FAIL, "attr:ops_bend.py:"),
    ("oracle", _oracle, FAIL, "supercall:ops_bend.py:"),
)


def run_arm(name: str, mutate, want: int, token: str) -> list[str]:
    """One arm, in its own scratch root. Returns the failures it found (empty when it held)."""
    tmp = Path(tempfile.mkdtemp(prefix=f"seamsig-{name}-"))
    try:
        text = BRIDGE.read_text()
        (tmp / "ops_bend.py").write_text(mutate(text, tmp) if mutate else text)
        env = dict(os.environ, PYTHONPATH=str(tmp)) if mutate is _oracle else None  # only arm 4 moves the oracle
        r = subprocess.run([PY, str(GATE), "--root", str(tmp)], capture_output=True, text=True, env=env)
        out = r.stdout + r.stderr
        verdict = next((l for l in r.stdout.splitlines() if l.startswith("seamsig-gate:")), "(no verdict line)")
        print(f"  {name:10s} rc={r.returncode}  {verdict}")
        bad = []
        if r.returncode != want:
            bad.append(f"{name}: rc={r.returncode}, expected {want}")
        if token and token not in out:
            bad.append(f"{name}: the verdict does not name {token!r}")
        if want == PASS and "0 disagreements" not in out:
            bad.append(f"{name}: PASS did not report 0 disagreements")
        return bad
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def main(argv: list[str]) -> int:
    falsify = "--falsify" in argv
    bad = []
    for name, mutate, want, token in ARMS:
        if falsify and name == "links":
            # THE SELF-TEST: arm 1's expectation is INVERTED. A gate that caught `links` now reds a
            # plant that demands it be green, and the plant must report that.
            bad += run_arm(name, mutate, PASS, "")
            continue
        bad += run_arm(name, mutate, want, token)
    ok = f"all {len(ARMS)} arms held"
    print(f"--plant: {ok if not bad else 'FAILED: ' + '; '.join(bad)}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
