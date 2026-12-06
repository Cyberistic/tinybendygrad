#!/usr/bin/env python3
"""gates/i64-dec-gate.py -- `H.i64_dec`, the SIGNED 64-bit decimal printer, against CPython.

    .venv/bin/python gates/i64-dec-gate.py     # 336 rows, `bd` interpreted and `bn` native

WHY A GATE. `tinybendygrad/helpers.bend` carries 64-bit integers as a pair of `U32` words,
because Bend has no `I64`, so `str(int)` is written by hand: divide the magnitude, fold the
digits least-significant first, `trim` the surplus leading zeros, prepend the sign. The fold is
bounded by `i64_dec.digits`, and that def was WRONG in a way no small value shows: its
comparison chain never continued, so every magnitude of 10 or more was counted as TWO digits,
the fold emitted two digits and `trim` left the SUFFIX. MEASURED on the tree that carried it:
`1000000000000000000` printed `0`, `9223372036854775807` printed `7`, `999999999999999999`
printed `99`, and `-1000000000000000000` printed `-0`. Every one of those fits on one line;
the only instrument in the tree that saw it was a WGSL census, on two rows about `double`.

THE TABLE IS THE POPULATION, NOT A SAMPLE. `gates/i64-dec-oracle.py` asserts the table holds
every digit count from 1 to 19 on BOTH signs and the magnitude extremes of each, because the
defect is a DIGIT COUNT and a table of small values is blind to it by construction. The `u32`
word boundaries are in the table because they select `i64_dec`'s fast path, and every value is
printed by the FOLD as well (`sl_`), so the fold is compared to CPython on all 84 values and
not only on the wide ones the fast path passes to it.

NO EXTRA ASSERTIONS HERE, AND THAT IS DELIBERATE. A positional diff whose oracle lane is
CPython already implies every relation between the port's own rows, so a claim like "the two
routes agree" would be unreachable on a passing run and a second name for the diff. What the
diff CANNOT see -- that the table is the population rather than a sample -- lives in the oracle,
which is the only side that can hold it without reading the gate's expectations.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gatekit import Gate, gate  # noqa: E402  (the five verdicts, BY PATH)

# FOUR ROWS PER VALUE, derived from the prefix list rather than typed, so a fifth prefix in the
# driver is a row-count disagreement and not a silently absorbed row.
PREFIXES = ("in", "dec", "sl", "ud")
VALUES = 84
ROWS = len(PREFIXES) * VALUES

GATE = Gate(
    "i64-dec",
    bend="gates/i64-dec.bend",
    oracle="gates/i64-dec-oracle.py",
    rows=ROWS,
)

SUMMARY = ("i64-dec-gate: 336 rows agree with CPython, `i64_dec` is `str(int)` on every digit "
           "count of both signs and the fold is right on all 84 values")


if __name__ == "__main__":
    sys.exit(gate(GATE, SUMMARY))
