#!/usr/bin/env python3
"""mixin_loss-mutate.py -- THE MUTATION TABLE for `gates/mixin_loss-gate.py`.

    .venv/bin/python gates/mixin_loss-mutate.py

WHY THIS EXISTS. `AGENTS.md`: "The harness that can fail comes first. A test written after the
code is a description of the code, not a check on it." A gate that has only ever been green is
indistinguishable from a gate that cannot go red, and the tree's own rule is that a table with
no row that CANNOT move is a table of coincidences. So every row here is ONE edit, applied to a
byte snapshot, run through the REAL gate, and reverted; the row records whether the gate moved.

THE SEVEN ROWS, and what each is for.

  M1  `ls_one_minus` drops its explicit arena and reads `t`'s own. `mo_const_t` interns into the
      arena of the tensor it is GIVEN and `mo_sub` folds the RIGHT-hand operand's arena, so this
      is the one place in the port where the arena is threaded by hand.
  M2  `ls_one_minus`'s CONST 1.0 -> 2.0. A wrong constant with every NODE COUNT and every OP
      NAME unchanged, so only a `val` row can see it. This is the row that says the `val` rows
      are load-bearing rather than a second copy of the `sig` rows.
  M3  `_do_reduction`'s `mean` arm -> `sum`. A wrong REDUCTION, which changes the node count and
      the shape together.
  M4  `ls_bce` ignores the reduction it is handed and always means. A dispatch defect, which is
      invisible to any row whose reduction arm happens to be the one hard-coded.
  M5  A CONTROL: a comment-only edit. Nothing may move, and that is the point -- a table whose
      every row moves is as uninformative as one whose none do.
  M6  `nll_loss`'s `mean` arm re-wraps `masked_weight` into the arena of `nll`'s own sum instead
      of that sum's RESULT, so the two REDUCEs share one index node and `mo_div` promotes
      nothing: 77 nodes against CPython's 78. This is the defect this file landed at, kept as a
      row so the shape of it is checkable and not only described.
  M7  `sparse_categorical_crossentropy`'s `where(loss_mask, loss, 0)` -> `1`. One CONST payload,
      which no count and no shape can see.

A ROW THAT WAS REMOVED, AND WHY. M1's first draft dropped the `mo_arena` re-wrap around `x` in
`ls_bce_unreduced` and EXPECTED to move, because an earlier draft of the port added that re-wrap
to defend against the stale-arena hazard `op.bend`'s W9 describes. IT DID NOT MOVE, and the gate
stayed green on all 36 rows: `mo_log`'s result is consumed by `mo_mul`, and `mo_bin` MERGES its
two operands' arenas, so both are named in one arena whatever their order. The re-wrap was dead
code, it is gone from the port, and its comment with it. That row is why this table is RUN
rather than written: a defensive line with a confident comment had survived a green gate.

EACH ROW IS REVERTED FROM A BYTE SNAPSHOT AND THE RESTORATION IS ASSERTED BY sha256, so a run
that dies halfway cannot leave a mutation in the tree. The gate is run through
`gates/bendlock.py`'s lock: the memory precondition is a SUM over concurrently running files'
peak RSS, not a count, and other agents share this machine.
"""
import hashlib
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
from bendlock import bend_lock  # noqa: E402

PORT = ROOT / "tinybendygrad" / "mixin" / "loss.bend"
GATE = [str(ROOT / ".venv" / "bin" / "python"), str(HERE / "mixin_loss-gate.py")]

# (name, what it should do, old, new)
MUTATIONS = (
  ("M1_one_minus_drops_arena",
   "MOVES -- the arena threaded by hand",
   "def ls_one_minus(+ar: O.Arena, +t: T.Tensor) -> T.Tensor:\n  +t2 = M.mo_arena(ar, t)",
   "def ls_one_minus(+ar: O.Arena, +t: T.Tensor) -> T.Tensor:\n  +t2 = t"),
  ("M2_const_one_to_two",
   "MOVES -- only a val row can see it",
   "  +c1 = M.mo_const_t(t2, O.CFloat{1.0})",
   "  +c1 = M.mo_const_t(t2, O.CFloat{2.0})"),
  ("M3_mean_arm_is_sum",
   "MOVES -- count and shape together",
   "    case LsMean{}: M.mo_mean(False{}, t, M.mo_ax_all(t))",
   "    case LsMean{}: M.mo_sum(False{}, t, M.mo_ax_all(t))"),
  ("M4_bce_ignores_reduction",
   "MOVES -- a dispatch defect",
   "  ls_do_reduction(r, ls_bce_unreduced(x, y))",
   "  ls_do_reduction(LsMean{}, ls_bce_unreduced(x, y))"),
  ("M5_control_comment_only",
   "MUST NOT MOVE -- the control",
   "def ls_bce(r: LsRed, +x: T.Tensor, +y: T.Tensor) -> T.Tensor:",
   "def ls_bce(r: LsRed, +x: T.Tensor, +y: T.Tensor) -> T.Tensor:  # control"),
  # M6 IS THE ROW FOR THE DEFECT THAT LANDED `nll_loss` AT 77 AGAINST CPYTHON'S 78, and it is
  # the arena rule again with a different shape: `nll`'s arena already holds `num`'s REDUCE, so
  # re-wrapping the weight into it hands the second REDUCE the FIRST one's index, the two sums
  # become one node, and `mo_div` promotes nothing.
  ("M6_nll_share_the_numerator_arena",
   "MOVES -- 78 nodes become 77",
   "  +den = M.mo_sum(False{}, M.mo_arena(T.Tensor.ar(num), w), M.mo_ax_all(w))",
   "  +den = M.mo_sum(False{}, M.mo_arena(T.Tensor.ar(nll), w), M.mo_ax_all(w))"),
  # M7 is `where(loss_mask, loss, 1)` instead of `0`: one CONST payload, no count and no shape.
  # Only a `val` row can see it, and this is the row that says the `sc2_*` values are pinned.
  ("M7_where_const_zero_to_one",
   "MOVES -- only a val row can see it",
   "  +un = M.mo_where(M.mo_arena(T.Tensor.ar(loss), mask), loss, M.mo_ki(0))",
   "  +un = M.mo_where(M.mo_arena(T.Tensor.ar(loss), mask), loss, M.mo_ki(1))"),
)


def sha(p: Path) -> str:
  return hashlib.sha256(p.read_bytes()).hexdigest()


def run_gate() -> tuple[int, str]:
  r = subprocess.run(GATE, capture_output=True, text=True)
  return r.returncode, (r.stdout + r.stderr).strip()


def main() -> int:
  before = sha(PORT)
  baseline_rc, baseline_say = run_gate()
  print(f"baseline rc={baseline_rc}  {baseline_say.splitlines()[-1][:110]}")
  if baseline_rc != 0:
    print("the BASELINE gate is not green, so no mutation row means anything; fix that first")
    return 2

  rows, bad = [], []
  for name, want, old, new in MUTATIONS:
    src = PORT.read_text()
    if src.count(old) != 1:
      print(f"{name}: the anchor is not unique ({src.count(old)} hits) -- the table is stale")
      bad.append(name)
      continue
    PORT.write_text(src.replace(old, new))
    try:
      rc, say = run_gate()
    finally:
      PORT.write_text(src)
    moved = rc != 0
    restored = sha(PORT) == before
    if not restored:
      bad.append(f"{name}: THE PORT WAS NOT RESTORED")
    expect_move = not want.startswith("MUST NOT")
    ok = moved == expect_move
    if not ok:
      bad.append(f"{name}: moved={moved}, expected {want}")
    tail = say.splitlines()[-1][:150] if say else ""
    print(f"  {name:<28} rc={rc} moved={str(moved):<5} restored={restored} "
          f"{'OK ' if ok else 'BAD'} -- {want}")
    if moved:
      print(f"      {tail}")
    rows.append((name, moved, expect_move))

  print(f"\n{len(rows)} rows, {sum(1 for _, m, _ in rows if m)} moved, "
        f"{sum(1 for _, _, e in rows if not e)} control(s)")
  if bad:
    print("FAILED:\n  " + "\n  ".join(bad))
    return 1
  print("every row behaved as declared, and the port is byte-identical to the baseline")
  return 0


if __name__ == "__main__":
  with bend_lock() as waited:
    if waited:
      print(f"(waited {waited}s for the bend lock)")
    sys.exit(main())
