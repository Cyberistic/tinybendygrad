#!/usr/bin/env python3
"""train-e2e-oracle.py -- CPython's answer for `gates/train-e2e.bend`'s rows.

    .venv/bin/python gates/train-e2e-oracle.py

THREE TRAINING STEPS of a float32 two-layer MLP -- `x(4,4) -> Linear(4,8) -> relu ->
Linear(8,3) -> logits(4,3)` -- under `sum((logits - y)^2)` and Adam, printing the SAME
row names the Bend driver prints, so the gate's diff is a diff of NUMBERS.

WHY `sum((logits-y)^2)` AND NOT `cross_entropy`, WHICH IS WHAT WAS ASKED FOR. `mixin/loss.bend`
ports `cross_entropy` and `sparse_categorical_crossentropy`, and this build cannot run either:
MEASURED, `gates/train-e2e.bend sizes` answers `cand4_sizes=` -- EMPTY -- for `cross_entropy`,
and `cand0_sizes=`/`cand3_sizes=` (the two `mean` arms) are empty too, while `cand1_sizes=`
(a `sum`) and `cand2_sizes=` (`binary_crossentropy_logits`) are not. `log_softmax` subtracts a
keepdim MAX, and `PatternMatcher`-free `create_schedule` in this build answers NO KERNEL for a
binary op whose operand is an EXPAND of a REDUCE result. The isolated probes are in the driver's
header. So the loss this lane trains with is the SUM of squared errors -- an objective, not a
placeholder -- and the mean form is refused BY MEASUREMENT, not by preference.

THE ARITHMETIC IS THE PORT'S NODE ORDER, exactly as `gates/exec-gate-oracle.py` does for one
Adam step:
  * `1 - b1` is folded at trace time (`op_1mb`), so `np.float32(1) - np.float32(0.9)`;
  * `sqrt` is `sqrtf`;
  * the bias corrections are the f32 products `0.9^k` and `0.999^k`, multiplied BEFORE they
    are read, because the driver multiplies at the top of each step.
The forward sums are f32 and their ORDER is numpy's, so the two lanes can differ in the last
few bits; the gate states the tolerance and prints the measured maximum.

THE ROWS: `loss<k>` (one per step, the value BEFORE the step's update), `g1_<k>_<i>`/`g2_<k>_<i>`
(the two gradients the step used), and `w1_<k+1>_<i>`/`w2_<k+1>_<i>` (the weights AFTER it).
The `*_sizes` rows are the kernel ABI and are the PORT's (`gates/train-e2e-gate.py` declares
them port-only: the argument ORDER is the port's, so CPython cannot derive it).
"""
import struct

import numpy as np

F = np.float32
W1_0 = np.array([0.25, -0.25, 0.125, -0.375, 0.0, 0.375, -0.125, 0.25,
                 -0.25, 0.125, -0.375, 0.0, 0.375, -0.125, 0.25, -0.25,
                 0.125, -0.375, 0.0, 0.375, -0.125, 0.25, -0.25, 0.125,
                 -0.375, 0.0, 0.375, -0.125, 0.25, -0.25, 0.125, -0.375], dtype=F)
W2_0 = np.array([-0.125, -0.375, 0.25, 0.0, -0.25, 0.375, 0.125, -0.125,
                 -0.375, 0.25, 0.0, -0.25, 0.375, 0.125, -0.125, -0.375,
                 0.25, 0.0, -0.25, 0.375, 0.125, -0.125, -0.375, 0.25], dtype=F)
X = np.array([0.25, -0.125, 0.125, 0.0,
              -0.25, 0.25, 0.0, 0.125,
              0.125, 0.0, -0.25, 0.25,
              0.0, -0.25, 0.25, 0.125], dtype=F).reshape(4, 4)
Y = np.zeros((4, 3), dtype=F)
for i in range(4):
    Y[i, i % 3] = F(1.0)

LR, B1, B2, EPS = F(0.001), F(0.9), F(0.999), F(1e-8)


def hexrow(nm, i, v):
    return f"{nm}{i}=" + struct.pack("<f", float(v)).hex()


def rows(nm, xs):
    return [hexrow(nm, i, v) for i, v in enumerate(np.asarray(xs, dtype=F).reshape(-1))]


def forward(w1, w2):
    h = np.maximum(X @ w1, F(0.0)).astype(F)
    lo = (h @ w2).astype(F)
    d = (lo - Y).astype(F)
    return h, lo, d, F(np.sum(d * d))


def adam(p, g, m, v, b1t, b2t):
    """`LAMB._step`'s arithmetic, r = 1 and wd = 0, in the port's node order."""
    m[...] = (B1 * m + (F(1.0) - B1) * g).astype(F)
    v[...] = (B2 * v + (F(1.0) - B2) * (g * g)).astype(F)
    mh = (m / (F(1.0) - b1t)).astype(F)
    vh = (v / (F(1.0) - b2t)).astype(F)
    up = (mh / (np.sqrt(vh) + EPS)).astype(F)
    p[...] = (p - LR * up).astype(F)


def main():
    w1 = W1_0.reshape(4, 8).copy()
    w2 = W2_0.reshape(8, 3).copy()
    m1, v1 = np.zeros_like(w1), np.zeros_like(w1)
    m2, v2 = np.zeros_like(w2), np.zeros_like(w2)
    b1t, b2t = F(1.0), F(1.0)
    out = []
    for k in range(3):
        h, lo, d, loss = forward(w1, w2)
        out.append(f"loss{k}=" + struct.pack("<f", float(loss)).hex())
        dlo = (F(2.0) * d).astype(F)
        g2 = (h.T @ dlo).astype(F)
        dh = (dlo @ w2.T).astype(F)
        dh = (dh * (h > F(0.0))).astype(F)
        g1 = (X.T @ dh).astype(F)
        out += rows(f"g1_{k}_", g1)
        out += rows(f"g2_{k}_", g2)
        b1t, b2t = F(b1t * B1), F(b2t * B2)
        adam(w1, g1, m1, v1, b1t, b2t)
        adam(w2, g2, m2, v2, b1t, b2t)
        out += rows(f"w1_{k + 1}_", w1)
        out += rows(f"w2_{k + 1}_", w2)
    print("\n".join(out))


if __name__ == "__main__":
    main()
