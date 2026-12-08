# mixin_loss.bend -- the PORT lane of the loss-parity gate.
#
#   .venv/bin/python gates/mixin_loss-gate.py
#
# WHAT IT MEASURES. Six upstream names in `tinygrad/mixin/op.py`'s loss section: `_do_reduction`
# (:1725), `binary_crossentropy` (:1731), `binary_crossentropy_logits` (:1745),
# `sparse_categorical_crossentropy` (:1758), `cross_entropy` (:1785) and `nll_loss` (:1811).
# Eighty-seven rows -- twenty-nine subjects times three kinds -- and each row is printed from
# the port's own arena by `mixin/op.bend`'s printers, so this lane and
# `gates/mixin_loss-oracle.py` diff byte for byte.
#
# NOTHING IS EXECUTED. Every row is the SIGNATURE of the lazy graph, a CONST's PAYLOAD, or a
# FOLDED SHAPE, so no device is needed and no `DEV` is read.
#
# THE FIXTURES ARE BUILT IN ONE ARENA, AND THAT IS NOT A STYLE CHOICE. `mo_bin` merges its two
# operands' arenas and `O.Arena.merge` is the IDENTITY only on a CHAIN -- one arena descending
# from the other. `binary_crossentropy` multiplies a tensor built from `Y` by one built from
# `X`; if X and Y were two independent roots the merge would REMAP and every index this file
# threads would name the wrong node. So `x1()`/`y1()` are one def that interns BOTH buffers into
# a single arena and returns the pair, which is what makes every merge below the identity.
#
# THE TWO BUFFERS MUST BE DISTINCT NODES. `mo_buf.arg`'s `slot` is part of the `ParamArg`, and
# two BUFFERs of the same size and dtype with the same slot would hashcons to ONE node --
# CPython's graph has two. Hence `slot` 0 for X and 1 for Y.
#
# THE RANK-2 FIXTURE IS `(2,3)`, NOT `(2,2)`. On a square the reduced SIZE is accidentally right
# whichever way the index is counted, so `mean`'s divisor would be 4 either way and a wrong
# index would be invisible. `(2,3)` divides by 6 and its two dims differ.

import Base
import ./../tinybendygrad/helpers.bend as H
import ./../tinybendygrad/LAWS/spec.bend as S
import ./../tinybendygrad/uop/ops.bend as O
import ./../tinybendygrad/uop/fold.bend as F
import ./../tinybendygrad/tensor.bend as T
import ./../tinybendygrad/mixin/elementwise.bend as E
import ./../tinybendygrad/mixin/op.bend as M
import ./../tinybendygrad/mixin/loss.bend as L

# --- the printers, all three of them `mixin/op.bend`'s own, so a row is spelled once.

def sig(nm: String, +t: T.Tensor) -> IO(Unit):
  M.mo_sig(nm, T.Tensor.ar(t), T.Tensor.u(t))

def val(nm: String, +t: T.Tensor) -> IO(Unit):
  M.mo_valsig(nm, T.Tensor.ar(t), T.Tensor.u(t))

def shp(nm: String, +t: T.Tensor) -> IO(Unit):
  M.mo_shape(nm, F.folded(T.Tensor.ar(t)), T.Tensor.u(t))

# ALL THREE KINDS for one subject, in the order the oracle prints them.
def rows(+nm: String, +t: T.Tensor) -> IO(Unit):
  do IO<Unit>:
    a : Unit <- sig(String.concat([nm, "_sig"]), t)
    b : Unit <- val(String.concat([nm, "_val"]), t)
    shp(String.concat([nm, "_shp"]), t)

# --- the fixtures. A BUFFER of `n` elements with an explicit `slot`, so two buffers of the same
# size and dtype stay two nodes.
def buf(+ar: O.Arena, slot: U32, n: U32) -> O.Found:
  O.UOp.new.param(ar, O.OpsBUFFER{}, Some{n}, O.AParam{M.mo_buf.arg(slot, S.single())}, O.TNone{})

# `(x, y)` as a PAIR, both interned in ONE arena -- see the header.
type LsPair is Data:
  LsPair{x: T.Tensor, y: T.Tensor}

def LsPair.x(p: LsPair) -> T.Tensor:
  match p:
    case LsPair{x, y}: x

def LsPair.y(p: LsPair) -> T.Tensor:
  match p:
    case LsPair{x, y}: y

# RANK 1, THREE ELEMENTS. `Tensor([0.1,0.9,0.2])` and `Tensor([0.,1.,0.])` are each ONE BUFFER
# node plus a shape CONST, so `red1_none` is two nodes.
def fx1() -> LsPair:
  +b0 = buf(O.Arena.empty(), 0, 3)
  +b1 = buf(O.Found.ar(b0), 1, 3)
  LsPair{T.tn_wrap_uop(O.Found.ar(b1), O.Found.i(b0)), T.tn_wrap_uop(O.Found.ar(b1), O.Found.i(b1))}

# RANK 2, `(2,3)`: a six-element BUFFER RESHAPED, which is CPython's `CONST BUFFER CONST CONST
# STACK/2 RESHAPE/2` and `mixin/op.bend`'s `mo_fx23` shape.
#
# THE TWO HALVES ARE BUILT STRICTLY ONE AFTER THE OTHER, AND THAT IS THE POINT. An `Arena` is a
# PERSISTENT chunked list, so a Tensor carries the arena SNAPSHOT it was built with; building
# `r0` into `b0`'s snapshot AFTER `b1` exists appends `r0`'s shape CONSTs at indices `b1`'s
# snapshot already uses. MEASURED with the two halves interleaved (`b0`, `b1`, `r0`, `r1`): every
# `bce2_*` row was wrong -- X's `BUFFER/1 RESHAPE/2` came back as `CAST/1 SINK/1`, `ln(2)`'s
# CONST printed `i0` instead of `f0.693147`, and the shape folded to `void` -- while every
# rank-1 row was green, because `fx1` builds nothing into `b0`'s snapshot after `b1`. So the
# chain is `b0 -> r0 -> b1 -> r1` and every arena below descends from the one before it.
def fx2() -> LsPair:
  +b0 = buf(O.Arena.empty(), 0, 6)
  +x0 = T.tn_wrap_uop(O.Found.ar(b0), O.Found.i(b0))
  +r0 = T.tn_mop(T.Tensor.ar(x0), T.Tensor.u(x0), O.OpsRESHAPE{}, T.ADims{[M.mo_ki(2), M.mo_ki(3)]})
  +b1 = buf(O.Found.ar(r0), 1, 6)
  +x1 = T.tn_wrap_uop(O.Found.ar(b1), O.Found.i(b1))
  +r1 = T.tn_mop(T.Tensor.ar(x1), T.Tensor.u(x1), O.OpsRESHAPE{}, T.ADims{[M.mo_ki(2), M.mo_ki(3)]})
  LsPair{T.tn_new(O.Found.ar(r1), O.Found.i(r0)), T.tn_new(O.Found.ar(r1), O.Found.i(r1))}

# --- 1-6: `_do_reduction` on its own, both fixtures, all three arms. `red1` reads only `x`;
# the `y` half of the pair is built and unused, which is the point -- the pair is ONE arena and
# the oracle's `x1()` is built the same way.
def red(nm: String, r: L.LsRed, +p: LsPair) -> IO(Unit):
  rows(nm, L.ls_do_reduction(r, LsPair.x(p)))

def t_red1_none() -> IO(Unit): red("red1_none", L.LsNone{}, fx1())
def t_red1_sum() -> IO(Unit): red("red1_sum", L.LsSum{}, fx1())
def t_red1_mean() -> IO(Unit): red("red1_mean", L.LsMean{}, fx1())
def t_red2_none() -> IO(Unit): red("red2_none", L.LsNone{}, fx2())
def t_red2_sum() -> IO(Unit): red("red2_sum", L.LsSum{}, fx2())
def t_red2_mean() -> IO(Unit): red("red2_mean", L.LsMean{}, fx2())

# --- 7-12: `binary_crossentropy`, both fixtures, all three arms.
def bce(nm: String, r: L.LsRed, +p: LsPair) -> IO(Unit):
  rows(nm, L.ls_bce(r, LsPair.x(p), LsPair.y(p)))

def t_bce1_none() -> IO(Unit): bce("bce1_none", L.LsNone{}, fx1())
def t_bce1_sum() -> IO(Unit): bce("bce1_sum", L.LsSum{}, fx1())
def t_bce1_mean() -> IO(Unit): bce("bce1_mean", L.LsMean{}, fx1())
def t_bce2_none() -> IO(Unit): bce("bce2_none", L.LsNone{}, fx2())
def t_bce2_sum() -> IO(Unit): bce("bce2_sum", L.LsSum{}, fx2())
def t_bce2_mean() -> IO(Unit): bce("bce2_mean", L.LsMean{}, fx2())

# --- 13-18: `binary_crossentropy_logits`, both fixtures, all three arms, `pos_weight=None`.
def bcel(nm: String, r: L.LsRed, +p: LsPair) -> IO(Unit):
  rows(nm, L.ls_bce_logits(r, None{}, LsPair.x(p), LsPair.y(p)))

def t_bcel1_none() -> IO(Unit): bcel("bcel1_none", L.LsNone{}, fx1())
def t_bcel1_sum() -> IO(Unit): bcel("bcel1_sum", L.LsSum{}, fx1())
def t_bcel1_mean() -> IO(Unit): bcel("bcel1_mean", L.LsMean{}, fx1())
def t_bcel2_none() -> IO(Unit): bcel("bcel2_none", L.LsNone{}, fx2())
def t_bcel2_sum() -> IO(Unit): bcel("bcel2_sum", L.LsSum{}, fx2())
def t_bcel2_mean() -> IO(Unit): bcel("bcel2_mean", L.LsMean{}, fx2())

# --- 19-23: `cross_entropy` (op.py:1785) -- `(2,3)` logits, so `classes_dim = 1`. The HARD
# rows take a `(2,)` int32 label vector, which is the one-hot arm; `ces2_mean` takes a second
# `(2,3)` BUFFER, which is the soft-label arm and therefore no `arange` at all.
def fxce() -> LsPair:
  +b0 = buf(O.Arena.empty(), 0, 6)
  +x0 = T.tn_wrap_uop(O.Found.ar(b0), O.Found.i(b0))
  +r0 = T.tn_mop(T.Tensor.ar(x0), T.Tensor.u(x0), O.OpsRESHAPE{}, T.ADims{[M.mo_ki(2), M.mo_ki(3)]})
  +b1 = O.UOp.new.param(O.Found.ar(r0), O.OpsBUFFER{}, Some{2}, O.AParam{M.mo_buf.arg(1, S.int32())}, O.TNone{})
  LsPair{T.tn_new(O.Found.ar(b1), O.Found.i(r0)), T.tn_wrap_uop(O.Found.ar(b1), O.Found.i(b1))}

def ce(+nm: String, r: L.LsRed, +p: LsPair, +ls: F32) -> IO(Unit):
  rows(nm, L.ls_cross_entropy(r, T.Tensor.ar(LsPair.y(p)), LsPair.x(p), LsPair.y(p), ls, S.D1{0}))

def t_ce2_none() -> IO(Unit): ce("ce2_none", L.LsNone{}, fxce(), 0.0)
def t_ce2_sum() -> IO(Unit): ce("ce2_sum", L.LsSum{}, fxce(), 0.0)
def t_ce2_mean() -> IO(Unit): ce("ce2_mean", L.LsMean{}, fxce(), 0.0)
def t_cel2_mean() -> IO(Unit): ce("cel2_mean", L.LsMean{}, fxce(), 0.1)

def t_ces2_mean() -> IO(Unit):
  +p = fx2()
  rows("ces2_mean", L.ls_cross_entropy(L.LsMean{}, T.Tensor.ar(LsPair.y(p)), LsPair.x(p), LsPair.y(p), 0.0, S.D1{0}))

# --- 24-29: `sparse_categorical_crossentropy` (op.py:1758) and `nll_loss` (op.py:1811) on
# the SAME `(2,3)` logits and `(2,)` int32 labels as the `ce2_*` rows, all three arms.
# `nll_loss`'s `self` is LOG-PROBABILITIES, so its rows take `log_softmax()` first -- which
# is why its `nll2_*` counts are larger than the `sc2_*` ones and why the two losses cannot
# share a fixture builder.
def sc(nm: String, r: L.LsRed, +p: LsPair) -> IO(Unit):
  rows(nm, L.ls_sce(r, T.Tensor.ar(LsPair.y(p)), LsPair.x(p), LsPair.y(p), S.D1{0}))

def t_sc2_none() -> IO(Unit): sc("sc2_none", L.LsNone{}, fxce())
def t_sc2_sum() -> IO(Unit): sc("sc2_sum", L.LsSum{}, fxce())
def t_sc2_mean() -> IO(Unit): sc("sc2_mean", L.LsMean{}, fxce())

def nll(nm: String, r: L.LsRed, +p: LsPair) -> IO(Unit):
  +x = LsPair.x(p)
  +lp = M.mo_log_softmax(x, [1])
  rows(nm, L.ls_nll(r, T.Tensor.ar(lp), lp, LsPair.y(p), S.D1{0}))

def t_nll2_none() -> IO(Unit): nll("nll2_none", L.LsNone{}, fxce())
def t_nll2_sum() -> IO(Unit): nll("nll2_sum", L.LsSum{}, fxce())
def t_nll2_mean() -> IO(Unit): nll("nll2_mean", L.LsMean{}, fxce())

def main() -> IO(Unit):
  do IO<Unit>:
    a1 : Unit <- t_red1_none()
    a2 : Unit <- t_red1_sum()
    a3 : Unit <- t_red1_mean()
    a4 : Unit <- t_red2_none()
    a5 : Unit <- t_red2_sum()
    a6 : Unit <- t_red2_mean()
    b1 : Unit <- t_bce1_none()
    b2 : Unit <- t_bce1_sum()
    b3 : Unit <- t_bce1_mean()
    b4 : Unit <- t_bce2_none()
    b5 : Unit <- t_bce2_sum()
    b6 : Unit <- t_bce2_mean()
    c1 : Unit <- t_bcel1_none()
    c2 : Unit <- t_bcel1_sum()
    c3 : Unit <- t_bcel1_mean()
    c4 : Unit <- t_bcel2_none()
    c5 : Unit <- t_bcel2_sum()
    t_bcel2_mean()
    c1 : Unit <- t_ce2_none()
    c2 : Unit <- t_ce2_sum()
    c3 : Unit <- t_ce2_mean()
    c4 : Unit <- t_cel2_mean()
    c5 : Unit <- t_ces2_mean()
    c6 : Unit <- t_sc2_none()
    c7 : Unit <- t_sc2_sum()
    c8 : Unit <- t_sc2_mean()
    c9 : Unit <- t_nll2_none()
    c10 : Unit <- t_nll2_sum()
    t_nll2_mean()
