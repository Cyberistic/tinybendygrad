"""gates/i64-dec-oracle.py -- CPython's `str(int)` for the table `gates/i64-dec.bend` prints.

    .venv/bin/python gates/i64-dec-oracle.py

THE ORACLE IS THE ANSWER, so it holds no transcription of the port's arithmetic: each value
is a PYTHON `int` literal, `dec_` is `str(v)`, `ud_` is the same `str` of the bit pattern
`v & 2**64-1`, and `in_` is the two `U32` words `v` splits into. The driver declares the same
values as `hi`/`lo` literals -- an encoding of a signed 64-bit int that Python does not have
-- so `in_` is the row that ties the two encodings together: a driver table whose pair and
decimal disagree is a diff on `in_`, not a wrong `dec_` with no explanation.

THE COVERAGE IS A CLAIM AND NOT A COMMENT. `coverage_hold()` asserts the table holds every
digit count from 1 to 19 on BOTH signs, because the defect this harness exists for was a
digit count that answered 2 for every magnitude of 10 or more: a table that sampled only
small values could not see it, and a table that quietly lost its wide rows must not pass.
"""
import sys

INT64_MIN, INT64_MAX = -(2**63), 2**63 - 1
U64 = 2**64 - 1

# EVERY DIGIT COUNT OF BOTH SIGNS: for d = 1..19 the smallest and largest magnitude of d
# digits and its negation, plus the two `u32` word boundaries and the int64 extremes.
VALUES = [
    -9223372036854775808, -9223372036854775807,
    -1000000000000000000, -999999999999999999,
    -100000000000000000, -99999999999999999,
    -10000000000000000, -9999999999999999,
    -1000000000000000, -999999999999999,
    -100000000000000, -99999999999999,
    -10000000000000, -9999999999999,
    -1000000000000, -999999999999,
    -100000000000, -99999999999,
    -10000000000, -9999999999,
    -4294967296, -2147483648,
    -1000000000, -999999999,
    -100000000, -99999999,
    -10000000, -9999999,
    -1000000, -999999,
    -100000, -99999,
    -10000, -9999,
    -1000, -999,
    -100, -99,
    -10, -9, -1,
    0, 1, 9, 10, 99, 100, 999, 1000, 9999, 10000, 99999, 100000, 999999, 1000000,
    9999999, 10000000, 99999999, 100000000, 999999999, 1000000000,
    2147483647, 2147483648, 4294967295, 4294967296,
    9999999999, 10000000000,
    99999999999, 100000000000,
    999999999999, 1000000000000,
    9999999999999, 10000000000000,
    99999999999999, 100000000000000,
    999999999999999, 1000000000000000,
    9999999999999999, 10000000000000000,
    99999999999999999, 100000000000000000,
    999999999999999999, 1000000000000000000,
    9223372036854775807,
]


def coverage_hold():
    """Every digit count 1..19, on both signs, and the two int64 extremes."""
    counts = {len(str(abs(v))) for v in VALUES}
    if counts != set(range(1, 20)):
        return f"digit counts {sorted(counts)} are not 1..19"
    for sign in (1, -1):
        for d in range(1, 20):
            if not any(v * sign > 0 and len(str(abs(v))) == d for v in VALUES):
                return f"no {d}-digit {'positive' if sign > 0 else 'negative'} value"
    if INT64_MIN not in VALUES or INT64_MAX not in VALUES:
        return "the int64 extremes are not in the table"
    return ""


def main():
    said = coverage_hold()
    if said:
        print(f"i64-dec-oracle: {said}, so the table is not the population", file=sys.stderr)
        return 1
    for v in VALUES:
        print(f"in_{v}={(v >> 32) & 0xFFFFFFFF}:{v & 0xFFFFFFFF}")
        print(f"dec_{v}={str(v)}")
        print(f"sl_{v}={str(v)}")
        print(f"ud_{v}={str(v & U64)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
