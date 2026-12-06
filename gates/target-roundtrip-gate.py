#!/usr/bin/env python3
"""target-roundtrip-gate.py -- THE ROUND TRIP: a parsed `Target` goes into a
`ProgramInfo` and comes back unchanged.

    .venv/bin/python gates/target-roundtrip-gate.py

TWENTY-THREE ROWS, THREE LANES -- CPython, bend interpreted, bend compiled -- and the
row is a ROUND TRIP, not a parse. `<dev> => <before> -> <after>`, where `before`
is `Target.parse(s)` and `after` is the record read back out of a `ProgramInfo`.

WHY THE ROW CARRIES BOTH HALVES. Upstream has ONE `Target`
(`tinygrad/helpers.py:203`) and upstream's `uop/ops.py:13` and
`runtime/ops_python.py:9` both IMPORT it from there. The port had TWO records
with the same five fields and DIFFERENT identities, so a parsed `Target` could
not go into a `ProgramInfo` at all -- and that was the test that was impossible.
A conversion that DROPS a field shows as `a|b|c|d| -> a|b|c||` and a conversion
that SWAPS `arch` and `iface` shows as `AMD|LLVM|gfx1100|usb|1 ->
AMD|LLVM|usb|gfx1100|1`. BOTH ARE SILENT in a row that prints only the parsed
target, because the field NAMES are the same either way and only the ORDER
of the values differs. So the row carries both halves, and the ORACLE is
CPython's own `Target.parse` and CPython's own `ProgramInfo` -- called, never
re-implemented.

THE SIXTH FIELD IS PRINTED, AND IT IS WHY `t12`, `t16` AND `t21`-`t23` EXIST.
`props` is upstream's fourth device-half field (`helpers.py:218-219`), so a
device half of four fields is `dev:ren:arch:props` and five is the refusal.
Before the port carried `props` this gate was RED on `t12` and `t16`: upstream
accepted them and the port said `REFUSED`. `show` prints the field, so a `props`
that is parsed and then lost in the round trip cannot read as agreement.

THE TWO LANES' DRIVERS. `gates/target-roundtrip.bend` is the Bend lane and it
reaches everything through `H.` and `O.`, so a mutation of `helpers.bend` or of
`uop/ops.bend` moves these rows. `gates/target-oracle.py` is the CPython lane.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gatekit import Gate, main

# THE ROWS, NAMED ONCE. The same twenty the oracle walks, in the same order.
# The names are POSITIONAL (`t01`..`t20`) so that no row name is empty -- the
# first DEV string IS the empty string -- and `gates/gatekit.py`'s pin check
# reads a lane row as a line starting with `<name>=`.
ROWS = tuple(f"t{i:02d}" for i in range(1, 24))

GATE = Gate(
    "target-roundtrip-gate",
    bend="target-roundtrip.bend",
    oracle="target-oracle.py",
    rows=len(ROWS),
    pins=[(lane, row) for lane in ("py", "bd") for row in ROWS],
)

if __name__ == "__main__":
    sys.exit(main(GATE, "target-roundtrip-gate: 23 rows, 3 lanes -- a parsed `Target` goes "
                        "into a `ProgramInfo` and comes back with the same six values, in "
                        "the same order, and the two halves of every row are the claim"))
