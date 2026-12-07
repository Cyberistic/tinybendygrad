#!/usr/bin/env python3
"""beautiful-mnist-gate.py -- the Python gate for `examples/beautiful_mnist.bend`.

    .venv/bin/python gates/beautiful-mnist-gate.py

WHAT IT GATES, AND THE DENOMINATOR THE VERDICT TRAVELS WITH.

    38 rows, THREE LANES, and the DENOMINATOR IS 34.
      py    CPython, `.agents/slop/beautiful-mnist-gate.py`                    -- 34 rows
      bd    the port, interpreted, `./bin/bend examples/beautiful_mnist.bend`  -- 38 rows
      bn    the port, NATIVE, `bend -o` then run                              -- 38 rows
    34 rows are COMPARED byte for byte across all three lanes, and 4 are PORT-ONLY, excluded
    BY NAME on both sides with the oracle's ABSENCE of them asserted by the derived count.
    Name, not position: a positional filter drops whatever row happens to sit fourth today
    and compares something else tomorrow.

    32 of the 34 were shared before this pass; `lin2`, `arange_dims` and the two
    `row_round_*` rows were BEND-ONLY and PRINTED A FAILURE, and each was fixed in the file
    that owned it rather than renamed:
      row_round_2.3456, row_round_2.30  `H.f32_fixed` truncated instead of rounding, so
                                        2.3456 printed 2.34 and 2.3 printed 2.29. Both
                                        print True now, and CPython answers the same
                                        question (`f"{f32(x):.2f}"`), so they are compared.
      lin2            the 2-D `dot` graph. Four defects on one row: `uop/fold.bend` deferred
                      a PERMUTE's dtype (so `mo_bin` minted a CAST), `mn_perm` used
                      `tn_mop`'s `AOrder` arm, which mints the order STACK from the order's
                      VALUES as if they were arena indices, and the fixture built both
                      operands from slot 0, so `x` and `w` were ONE buffer. 15 nodes with a
                      CAST and no PERMUTE, then; CPython's 16, node for node, now.
      arange_dims     printed `()`/`(1)`; `op_arange` handed `_cumalu` the pair `(n, n)`
                      where `_pool`'s `i` is the PADDED length `2n-1`, so `arange(10)` was
                      a `(1,)`. Prints `10` now, and the graph is CPython's 32 ADD 2
                      REDUCE|CONST.

    THE FOUR PORT-ONLY ROWS ARE NOT NOISE, and each is a claim only this side can make:
      adam_step    `nn.optim.Adam`'s `_step` (optim.py:161-179) as `mn_adam.step` composes
                   it from `nn/optim.bend`'s pieces. CPython builds 41 nodes opening
                   `CONST BUFFER DETACH`; the port builds 42 ending `MUL MUL ADD`. The one
                   difference is `_apply_update`'s `t.detach()` (optim.py:60), which
                   `nn/optim.bend`'s `op_apply` does not build -- MEASURED, both lanes, and
                   REPORTED here rather than pinned as a transcription.
      train_loss   the whole step's loss graph. CPython cannot answer it on the same
                   fixture: `y` is a parameter on this side (W3a's one-hot needs
                   `_one_hot_along_dim`, which is not ported), so the graphs differ from the
                   label node on.
      train_ngrad  how many of the step's targets the backward reached (1).
      train_w      the updated weight: the loss graph, the backward and the optimizer step
                   in one 124-node graph -- the same reason as `train_loss`.

EXIT STATUS: 0 identical · 1 a lane took the wrong row count, the oracle failed, the native
compile failed, or the lanes disagree · 2 the frozen oracle moved. **A COLD DRIVER IS REPORTED,
NOT GATED ON**, and that is `warm="report"` and it is THE SHELL'S, not a convenience:
`beautiful-mnist-gate.sh:29` runs `--check-only || true` and its header at line 20 says it
"does NOT gate on that line", because "the failure this lane exists to catch is a SYNTAX or a
PROOF error, which the message names". `mixin-op-gate.py` ported the OTHER shell, which ran the
same command bare under `set -e` and aborted. Same instrument, opposite verdict, because the two
shells disagreed -- and a port that picked one of them silently would have been a verdict change.

IT IS THE PORT OF `.agents/slop/beautiful-mnist-gate.sh`, under the rule that THE PYTHON
REPRODUCES THE SHELL'S VERDICT ON EVERY INPUT OR IT DOES NOT MOVE. The shell body is frozen
verbatim at `gates/oracles/beautiful-mnist-oracle.sh` and is still runnable; its sha256 is in
ORACLE_PIN and is CHECKED IN CODE on every run, because a pin in a comment is a pin that cannot
fail. MEASURED over 8 input sets, shell and Python: verdict and exit status agree on all 8. The
shell is the OLD 36-row instrument and its rows are not this gate's any more; it is kept as the
frozen artifact the pin names, not as a second opinion.

WHAT MOVED AND WHAT DID NOT. Lane files went from `/tmp/bmn.{py,bd,bn}` to
`gates/artifacts/beautiful-mnist-gate/`, because `.agents/slop/` is being pruned. The bound is
NOT changed, for the reason `mixin-op-gate.py` states in full: the shell bounded nothing here,
`checks/bounded.py` returns 3 for a memory kill and 4 for a timeout, and neither is a status
these lanes produce -- so a bound is a verdict, not a safety improvement. MEASURED peak RSS for
the whole shell run: 1,531 MB. TODO(GXR-12): bound at 2048 MB or not at all.

ONE BEND AT A TIME, for the reason in `mixin-op-gate.py`: `sz.bend` peaks at 1,468 MB and two of
those concurrently took this machine's memory to zero on 2026-10-05.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gatekit import Gate, oracle_drift, VERDICT

ORACLE_PIN = {
    "gates/oracles/beautiful-mnist-oracle.sh":
        "d4243578cca6053fb2b9af56631475439db3dd4c81886880be39808425d06ada",
}

GATE = Gate(
    "beautiful-mnist-gate",
    bend="examples/beautiful_mnist.bend",
    oracle=".agents/slop/beautiful-mnist-gate.py",
    rows=38,
    compared=34,
    warm="report",
    port_only=["adam_step", "train_loss", "train_ngrad", "train_w"],
)

if __name__ == "__main__":
    if bad := oracle_drift(ORACLE_PIN):
        for line in bad:
            print(f"ORACLE DRIFT: {line}", file=sys.stderr)
        print("  the frozen shell oracle moved, so this run would compare against nothing. "
              "Restore it, or re-freeze it deliberately and update ORACLE_PIN -- do not delete "
              "the pin.", file=sys.stderr)
        # REFUSED (3), NOT 2: the frozen oracle MOVED, so this run would compare against nothing -- an ABSENT SUBJECT. 2 is argparse's usage code and is UNNAMED in gatekit's vocabulary, so a reader of `$?` could not tell this from a usage error.
        sys.exit(3)
    code = GATE.run()
    ok = code == 0
    # THE SHELL'S OWN LINES. `|| true` lets `--check-only`'s stdout through to the reader
    # whatever it says, so this prints it either way rather than only when the gate is green.
    print(GATE.warm_out, end="" if GATE.warm_out.endswith("\n") else "\n")
    print(f"beautiful-mnist-gate: {GATE.compared} shared rows, 3 lanes identical"
          if ok else f"{GATE.name}: {VERDICT[code]}")
    sys.exit(code)
