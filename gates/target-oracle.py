#!/usr/bin/env python3
"""gates/target-oracle.py -- THE CPYTHON LANE for `gates/target-gate.py`.

    .venv/bin/python gates/target-oracle.py

THE ORACLE IS CPython's OWN `Target.parse` and CPython's OWN `ProgramInfo`, from
the VENDORED `tinygrad/` at the declared pin -- called, never re-implemented. The
port's `Target` is upstream's record (`tinygrad/helpers.py:203`, `interface`
spelled `iface` here) and the port's `ProgramInfo` is upstream's
(`tinygrad/uop/ops.py:1343`), so the row this file prints is upstream's row and
the Bend lane's row is the port's, and the diff between them is the claim.

THE ROW IS A ROUND TRIP, NOT A PARSE. `<dev> => <before> -> <after>`, where
`before` is `Target.parse(s)` and `after` is `ProgramInfo(target=before).target`.
The two halves are the SAME six values when the round trip is lossless, and
they DIFFER when it is not -- a dropped field or a swapped pair. The names are
the same in both halves either way, so the ORDER of the values is the whole
claim, and a row that printed only the parsed target could not see it.

THE REFUSALS ARE UPSTREAM'S REFUSALS. Upstream raises `RuntimeError` for a third
`+` and for a FIFTH `:` in the device half (the fourth is `props`); this file catches it and prints
`REFUSED`, because the port's `Maybe` is upstream's `RuntimeError` and the two
agree on the BOUNDARY (which strings are refused) and not on the message.

NO ROW IS TYPED FROM MEMORY. Every expectation is a CALL into the vendored
`tinygrad`, and the DEV string list is the same twenty-three the Bend lane walks, in
the same order.
"""
from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from tinygrad.helpers import Target  # noqa: E402
from tinygrad.uop.ops import ProgramInfo  # noqa: E402

# THE ROWS ARE `name=value`, which is the tree's convention and the one
# `gates/gatekit.py`'s PIN CHECK reads: it asserts that a lane holds a line
# starting with `<name>=`. The name is POSITIONAL (`t01`..`t20`) so that it is
# never empty -- the FIRST DEV STRING IS THE EMPTY STRING -- and the DEV string
# is in the VALUE, so the row reads as the thing it is.
#
# THE SAME TWENTY-THREE, IN THE SAME ORDER, AS `gates/target-roundtrip.bend`.
DEVS = (
  ("t01", ""), ("t02", "CPU"), ("t03", "CPU:CLANG"), ("t04", "AMD:LLVM:gfx1100"),
  ("t05", "AMD:LLVM:GFX1100"), ("t06", "cpu:clang"), ("t07", "USB+AMD"),
  ("t08", "USB:1+AMD"), ("t09", "AMD+CPU:CLANG"), ("t10", "A:B:C+AMD"),
  ("t11", "usb:1+amd:llvm:gfx1100"), ("t12", "A:B:C:D"), ("t13", "A+B+C"),
  ("t14", "A:B:C+D"), ("t15", "A+B:C:D"), ("t16", "A+B:C:D:E"), ("t17", ":"),
  ("t18", "A:"), ("t19", "::"), ("t20", "A::B"),
  # THE FOURTH DEVICE-HALF FIELD IS `props` AND THE FIFTH IS THE REFUSAL. `t12` and `t16` are
  # the two the port used to refuse; `t21` is the arm that refusal moved TO, `t22` puts props
  # under a '+' half and `t23` is the form the AMD renderer reads (`key=value`, model.py's and
  # ops_amd.bend's `lds_size_in_kb`).
  ("t21", "A:B:C:D:E"), ("t22", "A:B:C:D+USB"), ("t23", "AMD:LLVM:gfx1100:lds_size_in_kb=64"),
)


def show(t: Target) -> str:
  return "|".join((t.device, t.renderer, t.arch, t.interface, t.indices, t.props))


def main() -> int:
  for nm, s in DEVS:
    try:
      parsed = Target.parse(s)
    except RuntimeError:
      print(f"{nm}={s} => REFUSED")
      continue
    after = ProgramInfo(target=parsed).target
    print(f"{nm}={s} => {show(parsed)} -> {show(after)}")
  return 0


if __name__ == "__main__":
  sys.exit(main())
