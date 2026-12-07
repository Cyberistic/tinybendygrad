# mixin/reduce.bend -- tinygrad/mixin/reduce.py.
#
#   HERE     `rc_rop` (the abstract `_rop`, reduce.py:10), `rc_sum_dt`/`rc_prod_dt`
#            (the `dtype is not None` arm), `rc_any`/`rc_all`, `rc_axs` (reduce.py:15's
#            `Sequence[int]` arm), the gate.
#   op.bend  `_reduce` -> `M.mo_reduce`+helpers; `sum`/`prod`/`max` -> `M.mo_sum`/
#            `mo_prod`/`mo_max`, all of them `dtype=None` only.
#   tensor   `T.tn_rop`, the concrete `UOp._rop` (ops.py:655-665).
# `rc_any` is TWO defs because `self.bool()` MINTS a CAST and the `max` after it
# must build in the arena the CAST grew -- MEASURED `any0` is
# `3 BUFFER/0 CAST/1 REDUCE/1` against CPython's identical signature.
#
# THE GATE prints `<name>=<shape> <dtype> root=<OP>/<nsrc> red=<ROP>/<num_axes>|
# <n> <sig>`. `red=` reads the REDUCE's OWN `AReduce{rop, num_axes}` out of the
# arena, so `sum(axis=(0,1))` and `sum(axis=0)` separate on a number no node count
# separates, and `red=none` means the graph holds no REDUCE at all. Nothing is
# executed -- every row is the signature of the lazy graph, and the oracle is
# DERIVED FROM CPYTHON, never restated from this file.
#     ./bin/bend tinybendygrad/mixin/reduce.bend    > /tmp/bd.rows
#     ./bin/bend tinybendygrad/mixin/reduce.bend -o /tmp/bn && /tmp/bn > /tmp/bn.rows
#     diff /tmp/bd.rows /tmp/bn.rows
# the CPYTHON line that opened this block is deleted 2026-10-16 because it was never real.
# It ran a `mixin-reduce-gate.py` out of a `TMP` variable that has no assignment in this file.
# measured: that basename is absent at every path on every ref -- `git rev-list --all --objects`
# names 18110 distinct paths and this is zero of them. The two
# `bend` lanes above DO run and are left standing; the CPython half of this comparison has no
# instrument in the tree, which is a hole rather than a citation, and `oracles/rows-reduce-py.rows`
# and `oracles/rows-reduce-bend.rows` exist with no code reader of their own.
#
# two measured defects in other files, reported not fixed. Four of the 32 rows are
# red and every one is one of these. The rows STAY red: they are the measurement,
# and closing them with the port's own answer would encode the bug.
#
# DEFECT 1, `tensor.bend`'s `T.tn_rop`, 3 rows (`max_ax0_14`, `any_ax0_14`,
# `all_ax0_14`). `tn_rop.ne1` drops a size-one axis correctly, but `tn_rop` routes
# on `tn_rop.len(axis)` -- the length BEFORE the filter -- so the `case 0n:` arm
# is unreachable and it builds `REDUCE` with `num_axes=0` where CPython builds no
# REDUCE. On `Tensor([1.,2.,3.,4.]).reshape(1,4).max(axis=0)`:
#   CPython  (4)    root=RESHAPE/2 red=none   6 BUFFER CONST CONST STACK/2 RESHAPE/2 RESHAPE/2
#   the port (1)(4) root=REDUCE/1  red=MAX/0  6 BUFFER CONST CONST STACK/2 RESHAPE/2 REDUCE/1
# SAME NODE COUNT (6), same srcop sequence, wrong shape AND wrong root op: the
# sharpest instance in the port of "the gate is shape + op, not a count". Fix is in
# tensor.bend, not here -- route on the FILTERED list's length.
#
# DEFECT 2, `op.bend`'s `mo_resolve`, 1 row (`sum_axs_neg`). It computes
# `Bool.pick(U32, neg, U32.add(dim, total), dim)` = `|dim| + total`, where Python
# answers `total - |dim|`. MEASURED: on a rank-1 source `mo_resolve(True, 1, 1)`
# answered `2` where `sum(axis=-1)` resolves `0`; op.bend's entire gate passes
# `False{}`, so the negative arm was never exercised. FIXED as `U32.sub(total, dim)`
# in the commit that ported `mixin/op_arange.bend`, whose `-1` axes need the arm.
#
# MUTATIONS: 17 one-token edits, each run through both lanes and diffed against
# the unmutated output by `name=` prefix. 13 move something, 4 do not: M9 `rc_axs`
# PREPEND instead of APPEND (UNFALSIFIABLE -- `_rop` opens
# `axis = tuple(sorted(axis))`, so the reversed list is sorted straight back and
# the two programs are the same function); M14 `rc_rop` returns `self` (nothing in
# reduce.py calls the abstract `_rop` either, so there is no row to write); M16
# whitespace-only CONTROL; M17 `rc_axs` drops the negative arm (BLOCKED BY DEFECT
# 2 -- correct resolves to `0`, the mutation yields `2`, and `2` is what the buggy
# `mo_resolve` produces anyway, so the row cannot separate them until it is fixed).
# M6/M7/M11 each move exactly one row; M11 is why `chain_any` exists -- it is the
# only graph here holding TWO REDUCEs of DIFFERENT ops, which is what makes
# first-wins visible. Full table with row sets: `.agents/slop/notes/bend2-constraints.md`,
# search `MUT-REDUCE`.

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../uop/weak.bend as W
import ./../tensor.bend as T
import ./dtype.bend as D
import ./elementwise.bend as E
import ./op.bend as M

# `rc_axs` -- reduce.py:15, the `Sequence[int]` arm.
#
#   axis = tuple(self._resolve_dim(x) for x in (range(self.ndim) if axis is None
#                                                   else make_tuple(axis, 1)))
#
# `mo_ax` (op.bend:794 symbol=mo_ax) is the `make_tuple(axis, 1)` -> `[resolve(axis)]` arm for
# ONE axis; this is the fold over a LIST of them. `make_tuple` on a tuple is the
# tuple, so `axis=(0,)` and `axis=0` are the same list and the same graph, which
# is the `sum_axs0` row.
#
# A DIM IS SIGNED and a `U32` cannot be, so it travels as a pair. That is
# `movement.bend`'s `Marg` shape and `device.bend`'s rule 3, and it is the only
# reason this is a fold and not `List.map`.

type Ax is Data:
  Ax{neg: Bool, dim: U32}

def Ax.neg(a: Ax) -> Bool:
  match a:
    case Ax{neg, dim}: neg

def Ax.dim(a: Ax) -> U32:
  match a:
    case Ax{neg, dim}: dim

# `+td: U32` is the `U32`-is-`Data` half of the `+` rule (rand.bend rule 4 /
# rule 30): `td` is read twice in one arm -- once in `mo_resolve`, once in the
# self-call. It does NOT disturb the decrease check, because `td` is not the
# argument that shrinks; `t` is (bend2-constraints rule 29).
def rc_axs.go(+td: U32, xs: List<&2, Ax>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    # `+a` because `Ax.neg(a)` and `Ax.dim(a)` are two reads in ONE expression --
    # the render.bend `case +h <> t:` spelling, and `Ax` is `Data` so it is free.
    case +a <> t: rc_axs.go(td, t, List.append(&2, U32, acc,
      [M.mo_resolve(Ax.neg(a), Ax.dim(a), td)]))

# `total = self.ndim` is `_resolve_dim`'s `extra=0` total (movement.py:82), so it is
# the SOURCE's rank and not the caller's.
def rc_axs(+t: T.Tensor, xs: List<&2, Ax>) -> List<&2, U32>:
  rc_axs.go(U32.from_nat(M.mo_ndim(F.folded(T.Tensor.ar(t)), T.Tensor.u(t))), xs, Nil{})

# `rc_sum_dt` -- reduce.py:44-45 with `dtype` GIVEN.
#
#   ret = self.cast(sum_acc_dtype(self.commit_dtype()) if dtype is None else dtype)
#            ._reduce(Ops.ADD, axis, keepdim)
#   return ret.cast(self.dtype) if dtype is None and self.dtype in (half,bf16,*fp8s) else ret
#
# With `dtype` given the SECOND conjunct's `dtype is None` FAILS, so there is no
# cast back -- and that is the whole difference from `M.mo_sum`, which is why
# this is a def and not an alias. `sum_dt_i32` is the row: 3 nodes with a CAST,
# against CPython's 3.

def rc_sum_dt(+t: T.Tensor, dt: S.Dt, kd: Bool, +axis: List<&2, U32>) -> T.Tensor:
  M.mo_reduce(kd, M.mo_cast_t(t, dt), O.OpsADD{}, axis)

# `rc_prod_dt` -- reduce.py:71, `self.cast(dtype if dtype is not None else
# self.dtype)._reduce(Ops.MUL, axis, keepdim)`. No second line: `prod` has no
# cast back at any dtype.
def rc_prod_dt(+t: T.Tensor, dt: S.Dt, kd: Bool, +axis: List<&2, U32>) -> T.Tensor:
  M.mo_reduce(kd, M.mo_cast_t(t, dt), O.OpsMUL{}, axis)

# `rc_any` -- reduce.py:116. `return self.bool().max(axis, keepdim)`.
#
# `self.bool()` is `tinygrad/dtype.py:124`, `return self.cast(dtypes.bool)`, one line, and
# `M.mo_cast_t(t, S.boolean())` IS it. `M.mo_max` is `reduce.py:73-94`. So this
# is two substrate calls and nothing of its own -- which is the correct size for
# a Python line that is two calls.
#
# THE ORDER IS PYTHON'S: cast first, then the reduce. Reversed, `any_b` (a bool
# source, where the cast is the identity) would print `2 BUFFER/0 CAST/1
# REDUCE/1` against CPython's `2 BUFFER/0 REDUCE/1` and the elision would be
# gone -- and the row that sees it is `any_b`, not `any0`.

def rc_any(kd: Bool, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  M.mo_max(kd, M.mo_cast_t(t, S.boolean()), axis)

# `rc_all` -- reduce.py:138. `return self.bool().prod(axis, keepdim)`. `prod` is
# `Ops.MUL` and NOT `M.mo_sum`'s `sum_acc_dtype` cast -- that is the difference
# between `any`/`all` and it is a node count on a bool source: `prod_b` is 2
# nodes (bool stays bool) where `sum_b` is 3 (bool promotes to int32).
def rc_all(kd: Bool, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  M.mo_prod(kd, M.mo_cast_t(t, S.boolean()), axis)

# `_rop` -- reduce.py:10-11. `raise NotImplementedError`: a DECLARATION, not a
# body, and Bend has no `raise`. The concrete one is `UOp._rop` (ops.py:655),
# `T.tn_rop` (tensor.bend:1822 symbol=tn_rop), and this is the forwarding line so the reader of
# reduce.py finds the name where reduce.py has it.
def rc_rop(+ar: O.Arena, self: U32, op: O.Op, +axis: List<&2, U32>) -> O.Found:
  T.tn_rop(ar, self, op, axis)

# THE GATE. The printers first, because a def may only call defs above it.
# The REDUCE's own identity, out of the arena. `AReduce{rop, num_axes}` is a
# TWO-field record so the pattern names both, and every other `Arg` constructor
# is covered by the catch-all LAST (rules: "an arm after `case _:` is dead code",
# and "a record pattern must name every field").
#
# A `Maybe` CANNOT BE THE ACCUMULATOR (bend2-constraints, "A `Maybe` cannot be a
# fold's accumulator"), and a `Data` record cannot hold a `Maybe` field, so the
# answer travels as `Bool` + two `U32`s. `found=False` means "this graph holds
# no REDUCE", which is the CORRECT answer on the four collapse rows and not a
# default.
# `Op` is `Data` (uop/ops.bend:170 symbol=Op), so the op RIDES in the record rather than a
# `U32` tag -- one fewer reader and no round-trip through `Ops.value`, which
# would have been a second place to get the numbering wrong.
type RcRed is Data:
  RcRed{ok: Bool, op: O.Op, n: U32}

# --- the fixtures. `Tensor([1.,2.,3.,4.], device='PYTHON')` is ONE BUFFER, so
# op.bend's `mo_fx1d`/`mo_i1d`/`mo_buf4` ARE the fixtures and are reused rather
# than rebuilt. `lit1d`/`liti1d`/`litb1d`/`litf2d` are ROWS because a fixture
# that built the wrong dtype would silently change every row below it -- and the
# bool one is the fixture `any`/`all`'s elision is measured against.
def rc_b1d() -> T.Tensor:
  +b = M.mo_buf4(O.Arena.empty(), S.boolean())
  T.tn_wrap_uop(O.Found.ar(b), O.Found.i(b))

# THE 0-d SOURCE. `Tensor(7.0)` is `1 CONST/0` with dtype `weakfloat`, and it is
# the fixture for `reduce.py:16`'s `if self.ndim == 0: axis = ()` -- which
# `M.mo_axis0` (op.bend:787 symbol=mo_axis0) answers by emptying the list. Every 0-d row is
# `2 CONST/0 CAST/1` with NO REDUCE, and that is the identity: `_rop`'s
# `reduce_axis` is empty so it returns the cast source unchanged.
def rc_z0() -> T.Tensor:
  +x = M.mo_fx1d()
  # A CONST IS A TENSOR in this port: `mo_const_t` returns one and its `.u` IS
  # the node index. `T.tn_new(ar, i)` would be the same value spelled as a pair.
  +c = M.mo_const_t(x, O.CFloat{7.0})
  c

# A SIZE-ONE SOURCE. `Tensor([1.,2.,3.,4.]).reshape(1,4)`, which is the fixture
# for the reduce over a NON-REDUCE axis: `ops.py:657`'s `resolve(self.shape[x]
# != 1)` empties `reduce_axis`, so `_rop` returns `self.reshape(kept)` and NO
# REDUCE is built. `red=none` is the row's whole claim.
def rc_14() -> T.Tensor:
  +x = M.mo_fx1d()
  +r = T.tn_mop(T.Tensor.ar(x), T.Tensor.u(x), O.OpsRESHAPE{}, T.ADims{[M.mo_ki(1), M.mo_ki(4)]})
  T.tn_new(O.Found.ar(r), O.Found.i(r))


