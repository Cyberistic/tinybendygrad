
# `ops.py:465 _ranges` and `ops.py:497 ranges` P3, and says why: `_ranges` is a

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F


type Rew is Data:
  Rew{ar: O.Arena, at: U32}

def Rew.ar(x: Rew) -> O.Arena:
  match x:
    case Rew{ar, at}: ar

def Rew.at(x: Rew) -> U32:
  match x:
    case Rew{ar, at}: at

def rew_hit(+f: O.Found) -> Rew:
  Rew{O.Found.ar(f), O.Found.i(f)}

# `ret is not uop` -- ops.py:1618, inverted exactly as `hop_self` inverts it.
def rew_self(+r: Rew, self: U32) -> Rew:
  Bool.pick(Rew, Bool.or(U32.is_eq(Rew.at(r), self), U32.is_zero(Rew.at(r))), Rew{Rew.ar(r), 0}, r)

# `have == 0 ? r : 0` -- one `Bool.pick`, both arms already values.
def b2u(have: U32, r: U32) -> U32:
  Bool.pick(U32, U32.is_zero(have), r, 0)

def rew_next(h: Rew, r: Rew) -> Rew:
  match h r:
    case Rew{ha, hn} Rew{ra, rn}: Rew{ra, b2u(hn, rn)}

# THE READERS. `O.Arena`'s readers return BARE values, not `Maybe`.

def rw_op(ar: O.Arena, i: U32) -> O.Op:
  O.Node.op(O.Arena.node(ar, i))

def rw_arg(ar: O.Arena, i: U32) -> O.Arg:
  O.Node.arg(O.Arena.node(ar, i))

def rw_tag(ar: O.Arena, i: U32) -> O.Tag:
  O.Node.tag(O.Arena.node(ar, i))

def rw_src(ar: O.Arena, i: U32, n: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(n)), 0)

def rw_src0(ar: O.Arena, i: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(0)), 0)

def rw_nsrc(ar: O.Arena, i: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, i))))

def rw_srcs(ar: O.Arena, i: U32) -> List<&2, U32>:
  O.Node.src(O.Arena.node(ar, i))

def rw_src_from(ar: O.Arena, i: U32, k: U32) -> List<&2, U32>:
  O.Arena.src_from(ar, i, k)

def rw_is(+ar: O.Arena, i: U32, want: O.Op) -> Bool:
  O.eq_op(rw_op(ar, i), want)

def rw_nsrc_is(ar: O.Arena, i: U32, n: U32) -> Bool:
  U32.is_eq(rw_nsrc(ar, i), n)

def rw_nsrc_ge(ar: O.Arena, i: U32, n: U32) -> Bool:
  U32.is_ge(rw_nsrc(ar, i), n)

def rw_nat(ss: List<&2, U32>) -> Nat:
  List.length(&2, U32, ss)

def rw_nat_zero(ss: List<&2, U32>) -> Bool:
  Nat.is_eq(rw_nat(ss), 0n)

def b2u_nat(b: Bool) -> U32: Bool.pick(U32, b, 1, 0)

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

def Rew.src0(+x: Rew) -> U32:
  rw_src0(Rew.ar(x), Rew.at(x))

