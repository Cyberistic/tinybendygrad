#!/usr/bin/env python3
"""mixin_loss-gate.py -- THE GATE for `tinybendygrad/mixin/loss.bend`.

    .venv/bin/python gates/mixin_loss-gate.py

WHAT IT GATES, AND THE DENOMINATOR THE VERDICT TRAVELS WITH, because a gate whose scope lives in
a comment is a gate nobody can check.

    87 rows, THREE LANES, and the DENOMINATOR IS 87.
      py    CPython, `gates/mixin_loss-oracle.py`              -- 87 rows
      bd    the port, interpreted, `./bin/bend gates/mixin_loss.bend`  -- 87 rows
      bn    the port, NATIVE, `bend -o` then run                 -- 87 rows
    87 rows are COMPARED byte for byte across all three lanes and NO row is excluded: there is
    no port-only row here, so `compared == rows` and an exclusion list that went stale would be
    a gate failure rather than a silently absorbed extra row.

THE SUBJECTS ARE SIX UPSTREAM NAMES:

    `_do_reduction`                  tinygrad/mixin/op.py:1725
    `binary_crossentropy`            tinygrad/mixin/op.py:1731
    `binary_crossentropy_logits`     tinygrad/mixin/op.py:1745
    `sparse_categorical_crossentropy` tinygrad/mixin/op.py:1758
    `cross_entropy`                  tinygrad/mixin/op.py:1785
    `nll_loss`                       tinygrad/mixin/op.py:1811

TWENTY-NINE SUBJECTS -- two fixtures x three reduction arms for each of the THREE elementwise
losses, plus FIVE for `cross_entropy` (three arms on `(2,3)` logits with a `(2,)` int32 label
vector, `label_smoothing = 0.1`, and one soft-label subject with a second `(2,3)` tensor, which
builds no `arange`), plus THREE each for `sparse_categorical_crossentropy` and `nll_loss` on the
same `(2,3)` logits and `(2,)` int32 labels -- and THREE rows per subject, so 87. The three kinds
of row are not redundant and each sees what the others cannot; `gates/mixin_loss-oracle.py`'s
header says which is which.

WHY `_do_reduction` IS A SUBJECT OF ITS OWN and not only a step inside the loss. It is the
shared dispatcher `cross_entropy` (op.py:1785) and `nll_loss` (op.py:1812) also call, so a
defect in it is a defect in three losses. A row that only saw it through `binary_crossentropy`
could not say whether the dispatcher or the loss was wrong.

WHY THE RANK-2 FIXTURE IS `(2,3)` AND NOT `(2,2)`. On a square the reduced SIZE is accidentally
right whichever way the index is counted, so `mean`'s divisor would be 4 either way and a wrong
index would be invisible. `(2,3)` divides by 6 and the two dims differ. `gates/mixin-op-oracle.py`
documents the same trap for `mo_at`.

EXIT STATUS: 0 all three lanes identical · 1 a lane disagreed or took the wrong row count ·
3 REFUSED, a precondition was absent · 5 DEAD, a lane ran and emitted nothing.

ONE BEND AT A TIME. This gate runs its three lanes in sequence and never in parallel, and it
holds `gates/bendlock.py`'s lock around the whole run: the memory precondition in `AGENTS.md` is
a SUM over concurrently running files' peak RSS, not a count, and four other agents share this
machine.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gatekit import Gate, main  # noqa: E402

# THE ROW NAMES, GENERATED RATHER THAN LISTED. A hand list of 36 names is a second copy of the
# population the oracle's own loops produce, and the two would drift the moment a reduction arm
# or a fixture was added. This is the same shape `gates/mop_idxneg-gate.py` uses.
SUBJECTS = tuple(
  f"{name}{rank}_{red}"
  for name in ("red", "bce", "bcel")
  for rank in (1, 2)
  for red in ("none", "sum", "mean")
) + ("ce2_none", "ce2_sum", "ce2_mean", "cel2_mean", "ces2_mean") + tuple(
  f"{name}2_{red}" for name in ("sc", "nll") for red in ("none", "sum", "mean")
)
KINDS = ("sig", "val", "shp")
ROWS = tuple(f"{s}_{k}" for s in SUBJECTS for k in KINDS)

GATE = Gate(
  "mixin_loss-gate",
  bend="gates/mixin_loss.bend",
  oracle="gates/mixin_loss-oracle.py",
  rows=len(ROWS),
  compared=len(ROWS),
  # EVERY ROW IS PINNED IN BOTH THE ORACLE AND THE PORT LANE. A row that vanished from either
  # side is a gate failure rather than a shorter diff, because a diff of 35 rows against 36 rows
  # is a FAIL whose cause is a missing row and whose message would not say so.
  pins=[(lane, row) for lane in ("py", "bd", "bn") for row in ROWS],
)

if __name__ == "__main__":
  sys.exit(main(GATE, f"mixin_loss-gate: {len(ROWS)} rows, 3 lanes -- `_do_reduction` "
                      f"(op.py:1725), `binary_crossentropy` (op.py:1731), "
                      f"`binary_crossentropy_logits` (op.py:1745), "
                      f"`sparse_categorical_crossentropy` (op.py:1758), `cross_entropy` "
                      f"(op.py:1785) and `nll_loss` (op.py:1811), over a rank-1 (3) and a "
                      f"rank-2 `(2,3)` fixture and all three "
                      f"reduction arms. Every "
                      f"row is a graph SIGNATURE, a CONST's PAYLOAD, or a FOLDED SHAPE"))
