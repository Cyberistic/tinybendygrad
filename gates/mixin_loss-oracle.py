#!/usr/bin/env python3
"""mixin_loss-oracle.py -- CPython's answers to `gates/mixin_loss.bend`'s rows.

    .venv/bin/python gates/mixin_loss-oracle.py

WHAT IT IS THE ORACLE FOR. Two upstream names in `tinygrad/mixin/op.py`'s loss section that
the port does not have:

    `_do_reduction`         op.py:1725   the reduction dispatcher every loss calls
    `binary_crossentropy`   op.py:1731   the loss itself

NOTHING IS EXECUTED. Every row is the SIGNATURE of the LAZY graph -- a `toposort()` with each
node's op and src COUNT -- so no device is needed and this lane is pure Python. That is the
same contract `gates/mixin-op-oracle.py` holds, and it is why the two lanes can diff byte for
byte without a backend.

EVERY FIXTURE IS DERIVED FROM CPython rather than restated from the `.bend` file, which is the
only reason the comparison means anything: a row restated from the port would agree with a
wrong port.

THE THREE KINDS OF ROW, AND WHY ALL THREE. A signature cannot see everything, and each kind of
row sees what the others cannot:

  sig    `<count> OP/<nsrc> ...`  -- the COUNT sees a dropped or duplicated node; the op
                                     sequence sees a wrong op.
  val    the same, plus a CONST's PAYLOAD. A signature prints `CONST/0` and the payload lives
                                     in the node's ARG, so `log`'s `ln(2)` multiplier and
                                     `mean`'s DIVISOR are both invisible to a `sig` row. A
                                     wrong `ln(2)` is a wrong loss with every `sig` row green.
  shp    the FOLDED SHAPE and DTYPE. A RESHAPE's shape arg is a bare CONST, so
                                     `RESHAPE(REDUCE, CONST(3))` and `RESHAPE(REDUCE, CONST(1))`
                                     print the SAME signature and a wrong shape is invisible to
                                     every other row.

THE TWO FIXTURES ARE RANK 1 AND RANK 2, AND THE RANK-2 ONE IS NOT A SQUARE. `(2,3)` has six
elements and two distinct dims, so `mean`'s divisor is 6 rather than 3 and a wrong reduced
SIZE cannot be accidentally right. A square rank-2 fixture would divide by 4 with either index
and would not see the difference -- the trap `gates/mixin-op-oracle.py` documents for `mo_at`.

THE SPELLING, AND WHY IT IS NOT `repr`. The port's `f32_show` prints an integral float as "4"
and Python prints "4.0", so a FLOAT is printed in SIX DECIMAL PLACES on both sides -- an INT is
`i<decimal>`, a BOOL is `True`/`False` and the INVALID payload is `x`. A row the two sides spell
differently is not a row.
"""
import sys

sys.path.insert(0, '.')
from tinygrad import Tensor  # noqa: E402
from tinygrad.uop import Ops  # noqa: E402
from tinygrad.dtype import InvalidType, dtypes  # noqa: E402

# --- THE FIXTURES. Rank 1 of THREE elements and rank 2 of `(2,3)`, so the divisors are 3 and 6
# and the two dims of the rank-2 fixture differ. `device='PYTHON'` is a literal, so no row here
# reads an ambient `DEV`.
def x1() -> Tensor: return Tensor([0.1, 0.9, 0.2], device='PYTHON')
def y1() -> Tensor: return Tensor([0., 1., 0.], device='PYTHON')
def x2() -> Tensor: return Tensor([[0.1, 0.9, 0.2], [0.3, 0.4, 0.5]], device='PYTHON')
def y2() -> Tensor: return Tensor([[0., 1., 0.], [1., 0., 1.]], device='PYTHON')


def constval(v) -> str:
  if isinstance(v, InvalidType): return "x"
  if isinstance(v, bool): return str(v)   # BEFORE int: bool is an int subclass
  if isinstance(v, int): return f"i{v}"
  if isinstance(v, float): return f"f{v:.6f}"
  return "x"


def sig(t) -> str:
  us = t.uop.toposort()
  return f"{len(us)} " + " ".join(f"{u.op.name}/{len(u.src)}" for u in us) + " "


def valsig(t) -> str:
  us = t.uop.toposort()
  parts = []
  for u in us:
    s = f"{u.op.name}/{len(u.src)}"
    if u.op is Ops.CONST: s += "=" + constval(u.arg)
    parts.append(s)
  return f"{len(us)} " + " ".join(parts) + " "


def shape(t) -> str:
  # `S.Dt.nm` is `float`; Python prints `dtypes.f32`, so the `dtypes.` prefix is stripped HERE
  # rather than in the `.bend` file -- the port prints what the fold says and a row must not be
  # doctored to match.
  return "".join(f"({d})" for d in t.shape) + f" {str(t.dtype).removeprefix('dtypes.')}"


def rows(name: str, t) -> None:
  print(f"{name}_sig={sig(t)}")
  print(f"{name}_val={valsig(t)}")
  print(f"{name}_shp={shape(t)}")


# --- 1-6: `_do_reduction` (op.py:1725) on its own, both fixtures, all three arms. It is a row
# of its own and not only a step inside the loss, because it is the shared dispatcher that
# `cross_entropy` (op.py:1785) and `nll_loss` (op.py:1812) also call: a defect here is a defect
# in three losses, and a row that only saw it through one of them could not say which.
for _tag, _x in (("red1", x1()), ("red2", x2())):
  for _red in ("none", "sum", "mean"):
    rows(f"{_tag}_{_red}", _x._do_reduction(_red))

# --- 7-12: `binary_crossentropy` (op.py:1731), both fixtures, all three arms.
for _tag, _x, _y in (("bce1", x1(), y1()), ("bce2", x2(), y2())):
  for _red in ("none", "sum", "mean"):
    rows(f"{_tag}_{_red}", _x.binary_crossentropy(_y, reduction=_red))

# --- 13-18: `binary_crossentropy_logits` (op.py:1745), both fixtures, all three arms. The
# `pos_weight=None` arm builds `1 * Y * log_p`, so the CONST `1` is part of the graph these
# rows pin.
for _tag, _x, _y in (("bcel1", x1(), y1()), ("bcel2", x2(), y2())):
  for _red in ("none", "sum", "mean"):
    rows(f"{_tag}_{_red}", _x.binary_crossentropy_logits(_y, reduction=_red))

# --- 19-23: `cross_entropy` (op.py:1785) on `(2,3)` logits, so `classes_dim = 1`. `ce2_*` and
# `cel2_mean` take the `(2,)` int32 label vector -- the one-hot arm -- and `ces2_mean` takes a
# second `(2,3)` tensor, the soft-label arm that builds no `arange`.
_lab = Tensor([1, 2], dtype=dtypes.int32, device='PYTHON')
rows("ce2_none", x2().cross_entropy(_lab, reduction='none'))
rows("ce2_sum", x2().cross_entropy(_lab, reduction='sum'))
rows("ce2_mean", x2().cross_entropy(_lab))
rows("cel2_mean", x2().cross_entropy(_lab, label_smoothing=0.1))
rows("ces2_mean", x2().cross_entropy(y2()))

# --- 24-29: `sparse_categorical_crossentropy` (op.py:1758) and `nll_loss` (op.py:1811) on
# the same `(2,3)` logits and `(2,)` int32 labels, all three arms. `nll_loss` takes
# LOG-PROBABILITIES upstream, so the mean row is `log_softmax().nll_loss(labels)` and the
# other two arms reduce the same tensor.
for _red in ("none", "sum", "mean"):
  rows(f"sc2_{_red}", x2().sparse_categorical_crossentropy(_lab, reduction=_red))
for _red in ("none", "sum", "mean"):
  rows(f"nll2_{_red}", x2().log_softmax().nll_loss(_lab, reduction=_red))
