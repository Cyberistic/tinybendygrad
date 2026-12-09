
# `ops.py:465 _ranges` and `ops.py:497 ranges` P3, and says why: `_ranges` is a

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F


type Rew is Data:
  Rew{ar: O.Arena, at: U32}

# `ret is not uop` -- ops.py:1618, inverted exactly as `hop_self` inverts it.
# `have == 0 ? r : 0` -- one `Bool.pick`, both arms already values.
def b2u(have: U32, r: U32) -> U32:
  Bool.pick(U32, U32.is_zero(have), r, 0)

# THE READERS. `O.Arena`'s readers return BARE values, not `Maybe`.

def rw_op(ar: O.Arena, i: U32) -> O.Op:
  O.Node.op(O.Arena.node(ar, i))

def rw_arg(ar: O.Arena, i: U32) -> O.Arg:
  O.Node.arg(O.Arena.node(ar, i))

def rw_src(ar: O.Arena, i: U32, n: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(n)), 0)

def rw_nsrc(ar: O.Arena, i: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, i))))

def rw_is(+ar: O.Arena, i: U32, want: O.Op) -> Bool:
  O.eq_op(rw_op(ar, i), want)

# `x.ranges` -- ops.py:497, DEFERRED (the header's wall). `ranges` is
def rw_ranges(+ar: O.Arena, +i: U32) -> Maybe<&2, List<&2, U32>>:
  H.if_lazy(&2, Maybe<&2, List<&2, U32>>, rw_is(ar, i, O.OpsRANGE{}),
    u => Some{[i]}, u => None{})

#   pm_reduce_collapse        7   nested graph_rewrite        simplify.py:126

type G is Data:
  G{fx: F.Folded, ix: List<&2, U32>}

def G.fx(g: G) -> F.Folded:
  match g:
    case G{fx, ix}: fx

def G.ix(g: G) -> List<&2, U32>:
  match g:
    case G{fx, ix}: ix

def G.at(g: G, n: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, G.ix(g), n), 0)

def n_of(ts: List<&2, O.PMEntry>) -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, ts))
