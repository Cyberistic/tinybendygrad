#!/usr/bin/env python3
"""seamsig-gate.py -- THE SEAM BETWEEN THIS PORT'S CPYTHON SIDE AND THE ORACLE IT DRIVES.

    .venv/bin/python gates/seamsig-gate.py            # the verdict
    .venv/bin/python gates/seamsig-gate.py --rows      # every row
    .venv/bin/python gates/seamsig-gate.py --root DIR  # a COPY of the tree (this is how the plant runs)

THE DEFECT, THREE TIMES. `ops_bend.py` subclasses `Compiled`/`Program`/`Renderer`/`Compiler` and is
not re-vendored with `tinygrad/`, so when the oracle moves the subclass keeps the old shape and
NOTHING notices -- three times, each found by a human reading a traceback:

    d748ed082  `BendProgram.__init__(dev, obj)` against upstream's `(dev, obj, links=)` -- every
               interpreter-lane launch raised `TypeError ... 'links'`, dead since 2026-10-27
    03f5e1a    the same drift in `gates/ops_python_exec-gen.py`'s `PythonProgram.__init__` call
    71023d571  `BendDevice` handed `renderers` positionally after `Compiled.__init__` dropped it for
               a CLASS attribute -- `RuntimeError: no target for BEND`: the device would not open

WHAT THIS GATE ASKS. `seamsig.py` discovers the population and emits one row per seam site: every
imported upstream name, every subclassed base, every method the port DEFINES on one (Liskov against
the base's declaration), every `super().__init__` call, every call of an imported upstream callable,
every member call on a local built from one, and every member read. This file decides the verdict.

WHAT IT DOES NOT ASK, AND THE COUNTS ARE PRINTED RATHER THAN DESCRIBED. A row compares SHAPE. It
cannot see a `CallInfo` whose fields moved while its arity did not, a method whose BODY must keep
reading something the port no longer stores, an ORDER (that `self.remote` is set before
`super().__init__`), or a member assigned at runtime. The `RESIDUAL` block below counts each of
those over the same population, so the gate states its own blind spot in numbers.

THE FIVE EXITS ARE `gates/gatekit.py`'s, unmodified: 0 PASS, 1 FAIL, 3 REFUSED, 5 DEAD. A raise is
DEAD, not 1 -- an uncaught `AttributeError` is not a disagreement -- and an EMPTY population is DEAD
too, because "0 disagreements" over "0 bridges" is indistinguishable from agreement.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gatekit import ART, DEAD, FAIL, PASS, REFUSED, SKIP, dead_on_raise
import seamsig

NAME = "seamsig-gate"
HERE = Path(__file__).resolve().parent
SHOWN = 20          # how many disagreements a FAIL prints; the COUNT above them is the true one

# KNOWN DISPOSITIONS: a row key -> why this disagreement is not a seam break. NOTHING IS PINNED AT
# THIS PIN and that is a measured statement, not a placeholder: the census over the shipped bridge
# and the three instruments that drive it is 0 DISAGREE. A pin added here is an exception somebody
# wrote down, and an UNUSED one is a FAIL -- a pin that outlives its defect is a blindfold.


def census(root: Path):
    """`(rows, shipped, drivers)`; the population is discovered by `seamsig`, never listed here."""
    return seamsig.census(root)


def verdict(root: Path, rows, shipped, drivers) -> int:
    n = seamsig.counts(rows)
    where = f"{len(rows)} rows over {len(shipped)} shipped + {len(drivers)} driver file(s)"
    if not shipped:
        print(f"{NAME}: DEAD -- the walk found NO shipped bridge, so this run measured nothing")
        return DEAD
    bad = [r for r in rows if r.state == seamsig.DISAGREE]
    if bad:
        print(f"{NAME}: FAIL -- {len(bad)} disagreement(s) of {where}, {min(SHOWN, len(bad))} shown")
        for r in bad[:SHOWN]:
            print(f"  {r}")
        return FAIL
    print(f"{NAME}: PASS -- 0 disagreements, {where} "
          + " ".join(f"{k}={v}" for k, v in n.items() if k != "AGREE"))
    residual(rows, n)
    return PASS


def residual(rows, n) -> None:
    """What a shape comparison cannot see, counted over the rows it just passed."""
    kinds = {}
    for r in rows:
        kinds[r.key.split(":", 1)[0]] = kinds.get(r.key.split(":", 1)[0], 0) + 1
    print("  RESIDUAL, counted over this run and NOT covered:")
    print(f"    {kinds.get('call', 0) + kinds.get('instance', 0) + kinds.get('supercall', 0)} call rows "
          f"check the argument LIST; the SHAPE of each value passed (a `CallInfo`, a tuple of five) is not read")
    print(f"    {kinds.get('override', 0)} override rows check a DECLARATION; the method BODY -- what it "
          f"stores, what it reads back, in what order -- is opaque")
    print(f"    {kinds.get('patched', 0)} runtime monkeypatch site(s) are named and NOT compared "
          f"(see seamsig.py's TODO(p3): the port's class index it would need)")
    print(f"    {n['NEW']} NEW row(s): a name the base does not declare -- an addition and a rename have "
          f"the same shape from outside, so neither is charged")
    print(f"    {n['UNCHECKABLE']} UNCHECKABLE row(s): the arity is a runtime fact (a `*`/`**` spread)")


USAGE = """seamsig-gate.py -- the seam between this port's CPython side and the oracle it drives

    .venv/bin/python gates/seamsig-gate.py             the verdict
    .venv/bin/python gates/seamsig-gate.py --rows      every row
    .venv/bin/python gates/seamsig-gate.py --files     the discovered population
    .venv/bin/python gates/seamsig-gate.py --root DIR  a COPY of the tree (the plant runs this)
"""


def main(argv: list[str]) -> int:
    if "--help" in argv or "-h" in argv:
        print(USAGE, end="")
        return SKIP                      # a usage question measured nothing
    unknown = [a for a in argv if a.startswith("-") and a not in ("--rows", "--files", "--root", "--help", "-h")]
    if unknown:
        print(f"{NAME}: unknown argument(s) {unknown}\n{USAGE}", end="", file=sys.stderr)
        return SKIP
    root = Path(__file__).resolve().parent.parent
    if "--root" in argv:
        root = Path(argv[argv.index("--root") + 1]).resolve()
    try:
        rows, shipped, drivers = census(root)
    except RuntimeError as e:
        # `seamsig.family()` raises when one of the FIVE extension points is not in the live oracle,
        # so the population cannot be enumerated at all. That is a precondition, not an answer.
        print(f"{NAME}: REFUSED -- {e}", file=sys.stderr)
        return REFUSED
    if root == HERE.parent:
        # THE ARTIFACT IS THIS TREE's RUN. A `--root` run is a COPY's (the plant's), and writing it
        # here would leave a red plant's rows where a reader looks for the tree's own verdict.
        (ART / NAME).mkdir(parents=True, exist_ok=True)
        (ART / NAME / "seam.rows").write_text("\n".join(map(str, rows)) + "\n")
    if "--rows" in argv:
        for r in rows:
            print(r)
    if "--files" in argv:
        print("SHIPPED " + " ".join(p.relative_to(root).as_posix() for p in shipped))
        print("DRIVERS " + " ".join(p.relative_to(root).as_posix() for p in drivers))
    return verdict(root, rows, shipped, drivers)


if __name__ == "__main__":
    sys.exit(dead_on_raise(lambda: main(sys.argv[1:]), NAME))
