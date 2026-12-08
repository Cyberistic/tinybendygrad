#   HERE     `rc_rop` (the abstract `_rop`, reduce.py:10), `rc_sum_dt`/`rc_prod_dt`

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

type Ax is Data:
  Ax{neg: Bool, dim: U32}

def Ax.neg(a: Ax) -> Bool:
  match a:
    case Ax{neg, dim}: neg

def Ax.dim(a: Ax) -> U32:
  match a:
    case Ax{neg, dim}: dim

def rc_axs.go(+td: U32, xs: List<&2, Ax>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case +a <> t: rc_axs.go(td, t, List.append(&2, U32, acc,
      [M.mo_resolve(Ax.neg(a), Ax.dim(a), td)]))

# `total = self.ndim` is `_resolve_dim`'s `extra=0` total (movement.py:82), so it is
# `rc_sum_dt` -- reduce.py:44-45 with `dtype` GIVEN.

# `rc_any` -- reduce.py:116. `return self.bool().max(axis, keepdim)`.

# `_rop` -- reduce.py:10-11. `raise NotImplementedError`: a DECLARATION, not a
type RcRed is Data:
  RcRed{ok: Bool, op: O.Op, n: U32}

# the fixture for `reduce.py:16`'s `if self.ndim == 0: axis = ()` -- which
# for the reduce over a NON-REDUCE axis: `ops.py:657`'s `resolve(self.shape[x]