# mixin/movement.bend -- tinygrad/mixin/movement.py (640 lines). PORTED HALF: the shape
# arithmetic and the `marg` reader.
#
# THE SPLIT IN THIS FILE IS PYTHON'S. `mixin/movement.py` is a `MovementMixin` over `Tensor` AND
# over `UOp` (ops.py:228 symbol=UOp), and the two halves are not the same.
#
# WHAT IS PORTED HERE, gated against CPython, IS IN
# `.agents/slop/tables/mixin-movement-7.md`.
#
# NOT PORTED, each with the reason, IS IN `.agents/slop/tables/mixin-movement-1.md`. THE THREE
# FACTS THAT ARE NOT A LIST STAY HERE: `_broadcast_to` (:128) / `expand` (:149) are DONE FOR A
# CONCRETE SHAPE -- `mxw_bcast` at the END of this file is `_broadcast_to` with `broadcast_axes`'s
# `resolve` dropped, and the SYMBOLIC shape is still the WALL, because `broadcast_axes`
# (ops.py:89) needs `resolve` on a `Sint`. `stack` (movement.py:270 symbol=stack) is a WALL in
# `tensor.bend`: `_mop`'s `case Ops.STACK` (ops.py:809-812 symbol=_mop) needs `dtype_from_uop`
# and `ccast`, and `MopArg` has no STACK constructor.
#
# the wall this file exists to answer. `examples/beautiful_mnist.bend` names two walls, W1 (conv2d,
# `mixin/op.py:1562`) and W2 (max_pool2d, `mixin/op.py:1333`), and both bottom out in `_pool`
# (movement.py:614 symbol=_pool), both recorded there as "BUILDABLE, NOT CHECKABLE" because
# `fold.bend:1606-1612` answers `None{}` for PERMUTE, EXPAND, PAD, SHRINK and FLIP and gives the
# reason: `marg` -> `as_shape` -> `ssimplify`.
#
# `ssimplify` is the whole wall, and for a concrete shape it is the identity. Two CPython facts
# (`.agents/slop/notes/mxm-oracle.py`): (1) `ssimplify` (ops.py:94) is `uop.ssimplify() if
# isinstance(uop, UOp) else uop`, so an `int` comes back UNCHANGED; (2) `UOp.simplify`
# (ops.py:495 symbol=simplify) opens with `if self.op is Ops.CONST: return self`, and a shape arg
# is built by `shape_to_shape_arg` (ops.py:106) as `UOp.const(x)`. So for an INTEGER shape every
# element of `marg` is either a Python int or a CONST and the whole `as_shape` walk is an UNWRAP
# of `STACK -> CONST`. The oracle confirms it directly: for pad, shrink, reshape, permute, flip,
# `_pool`, the `_pool` inside `max_pool2d` and inside conv2d's own `_pad_constant`, `every
# concrete marg elem is a plain int: True`.
#
# so `mxm_marg` and `mxm_shape` are the port of the `ssimplify` arms `fold.bend` is missing, and
# they close W1 and W2 for every shape `examples/beautiful_mnist.bend` builds. `fold.bend` is
# READ-ONLY here, so the arms are SUPPLIED as a function the consumer calls rather than installed
# in the fold; that is the one structural cost of this answer. and the arm that does not close is
# named, not hidden: a symbolic shape puts a `UOp(PARAM)` in the marg and `ssimplify(PARAM)` is
# `graph_rewrite(PARAM, symbolic)` (`graph_rewrite`, ops.py:487 symbol=simplify), so `mxm_marg`
# answers `None{}` and the row is `mxm_sym_NONE`. That is a WALL in `uop/symbolic.py`, another
# unit.
#
# THE EXACT INTERFACE `examples/beautiful_mnist.bend` SHOULD CALL -- three defs, and nothing else
# in this file is on the path: THE TABLE IS IN `.agents/slop/tables/mixin-movement-54.md`.
#
# what is measured rather than assumed in the arithmetic. `H.ceildiv_u32` is overflow-free but
# TRUNCATES toward zero, and `o*s - d` on movement.py:606 CAN BE NEGATIVE. CPython, measured:
# `k=3, d=2, i=5, s=1` gives `o*s-d == -1`, where `H.ceildiv_u32` answers 858993459. So the sign
# is carried as a `Bool` and there are two arms, `mx_ceildiv_s`, and `H.ceildiv_i32` is NOT used
# anywhere in this file -- `H.floordiv_i32` is known-broken (it ignores the sign) and `ceildiv_i32`
# is built on it. `mx_pool_*` are the three places that decision is load-bearing.
import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../tensor.bend as T
import ./bcast.bend as BC
import ./op.bend as MO

# SECTION A -- the shape algebra. Everything here is a `List<&2, U32>` of
# CONCRETE dims, which is the whole domain `_pool`'s arithmetic lives in.
# `xs + ys`. One call, and every concatenation in this file is it.
def mx_cat(a: List<&2, U32>, b: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, a, b)

# `smax(1, x)` (ops.py:74) -- `max` of a literal 1 and a dim. `U32.max` exists.
def mx_smax1(x: U32) -> U32: U32.max(1, x)

# `ceildiv(n, a) = -(n // -a)` (helpers.py), and the sign of `n` decides which
# integer form that is: for `n >= 0` it is `n//a + (n%a != 0)`, which is
# `H.ceildiv_u32`, and for `n < 0` it is `-((-n)//a)`, a plain quotient of
# positives. TWO arms because the sign is a `Bool` PARAMETER and a `match` may
# not scrutinise a call (bend2-constraints rule 1).
def mx_ceildiv_s(neg: Bool, num: U32, amt: U32) -> U32:
  match neg:
    case True{}: U32.sub(0, U32.div(U32.sub(0, num), amt))
    case _: H.ceildiv_u32(num, amt)

# `zip(a, b)` as a list of PAIRS, because `flatten((k, o) for ...)` (movement.py:
# :611, :613) is a list of pairs and `H.flatten_u32` wants
# `List<&2, List<&2, U32>>`. A pair cannot BE a list element as a tuple (a pair
# is a `Type`); a 2-element LIST can, so the pair is a list.
#
# The mismatch arms are `Nil{}` and not an error: a `_pool` argument whose lists
# disagree is the case movement.py:601 asserts against, and this file returns the
# empty answer rather than inventing one. `case _ _:` is the cover and it is LAST.
def mx_zip2.go(a: List<&2, U32>, b: List<&2, U32>, acc: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match a b:
    case Nil{} Nil{}: acc
    case x <> t y <> u: mx_zip2.go(t, u, List.append(&2, List<&2, U32>, acc, [[x, y]]))
    case Nil{} _ <> _: Nil{}
    case _ <> _ Nil{}: Nil{}

def mx_zip2(a: List<&2, U32>, b: List<&2, U32>) -> List<&2, List<&2, U32>>:
  mx_zip2.go(a, b, Nil{})

# `zip(a, b, c)` as TRIPLES, for `flatten((k, o, s) for ...)` (movement.py:613).
def mx_zip3.go(a: List<&2, U32>, b: List<&2, U32>, c: List<&2, U32>, acc: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match a b c:
    case Nil{} Nil{} Nil{}: acc
    case x <> t y <> u z <> v: mx_zip3.go(t, u, v, List.append(&2, List<&2, U32>, acc, [[x, y, z]]))
    case Nil{} _ _ : Nil{}
    case _ Nil{} _ : Nil{}
    case _ _ Nil{} : Nil{}

def mx_zip3(a: List<&2, U32>, b: List<&2, U32>, c: List<&2, U32>) -> List<&2, List<&2, U32>>:
  mx_zip3.go(a, b, c, Nil{})

# `o * s - d` with the sign carried beside it. `o` is the output count,
# `s` the stride, `d` the dilation (movement.py:606), and the difference CAN be
# negative -- see the header.
def mx_ofd(o: U32, s: U32, d: U32) -> U32: U32.sub(U32.mul(o, s), d)

def mx_isneg_ofd(o: U32, s: U32, d: U32) -> Bool: U32.is_lt(U32.mul(o, s), d)

# `k * (i * f + d)` -- the dilation-extended window (movement.py:608 and :610,
# the same expression twice).
def mx_kid(k: U32, i: U32, f: U32, d: U32) -> U32:
  U32.mul(k, U32.add(U32.mul(i, f), d))

# The four-way walk, with the SIGN as a fifth element so the vector can be built
# without a second walk. `neg` is a parallel list of `Bool`s, which is why
# `mx_vec4` takes five lists and not four: `ceildiv` needs the sign of its own
# numerator, and only the FIRST of the two ceildivs in `_pool` can be negative.
def mx_vec4s.go(a: List<&2, U32>, b: List<&2, U32>, c: List<&2, U32>, d: List<&2, U32>, n: List<&2, Bool>, acc: List<&2, U32>) -> List<&2, U32>:
  match a b c d n:
    case Nil{} Nil{} Nil{} Nil{} Nil{}: acc
    case w <> t x <> u y <> v z <> r g <> h:
      mx_vec4s.go(t, u, v, r, h, List.append(&2, U32, acc, [mx_ceildiv_s(g, w, x)]))
    case Nil{} _ _ _ _ : Nil{}
    case _ Nil{} _ _ _ : Nil{}
    case _ _ Nil{} _ _ : Nil{}
    case _ _ _ Nil{} _ : Nil{}
    case _ _ _ _ Nil{} : Nil{}

def mx_vec4s(a: List<&2, U32>, b: List<&2, U32>, c: List<&2, U32>, d: List<&2, U32>, n: List<&2, Bool>) -> List<&2, U32>:
  mx_vec4s.go(a, b, c, d, n, Nil{})

# SECTION B -- `_pool` (movement.py:598). Its TWELVE lines are four list-valued
# comprehensions and seven shape calls, and all twelve are here.
# `ndim - min(ndim, len(k_))`, which is BOTH `mx_nnoop` (the count of noop dims,
# movement.py:602) and the offset of `mx_i_` (the same number, as a drop). One
# def, two callers, and the reason it is not written twice is that the two uses
# agreeing IS the invariant: if `_pool`'s `noop` and `i_` disagreed about how
# many dims the kernel covers, every step below would still typecheck and the
# final permute would be over the wrong width.
# `nd - nk` clamped at 0, and it is a CLIMBED SUBTRACTION rather than
# `Nat.sub(nd, Nat.min(nd, nk))` for a measured reason: `Nat` is a `Type` (it is
# unary `Zero`/`Succ`), so `+nd` is refused and the two reads of `nd` in that
# spelling are a compile error. The two-scrutinee match is the idiom, it is
# decreasing on BOTH arguments, and the two zero arms are the clamp.
def mx_drop(nd: Nat, nk: Nat) -> Nat:
  match nd nk:
    case 0n _: 0n
    case _ 0n: nd
    case 1n+p 1n+q: mx_drop(p, q)

# `i_ = self.shape[-len(k_):]` (movement.py:602) -- the LAST `nk` dims. `nil` is
# the CEILING, so `len(k_) > ndim` -- the case movement.py:599 asserts against --
# takes all of the shape rather than wrapping.
def mx_i_(nd: Nat, nk: Nat, shp: List<&2, U32>) -> List<&2, U32>:
  List.drop(&2, U32, shp, mx_drop(nd, nk))

# `noop = [None] * (self.ndim - len(k_))` -- the leading dims `_pool` leaves
# alone. It is a LENGTH here, because the two places it is used
# (tinygrad/mixin/movement.py:616-614, :616) are `[1] * len(noop)` and `range(len(noop))`, and
# both are counts.
def mx_nnoop(nd: Nat, nk: Nat) -> Nat: mx_drop(nd, nk)

# `o_ = [ceildiv(i - d*(k-1), s) for i,d,k,s in zip(i_,d_,k_,s_)]` (movement.py
# :604). The numerator is `i - d*(k-1)`, which movement.py:603 asserts is `>= 0`
# (`d*(k-1)+1 <= i`), so this walk needs no sign.
def mx_pool_out.go(i: List<&2, U32>, d: List<&2, U32>, k: List<&2, U32>, s: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match i d k s:
    case Nil{} Nil{} Nil{} Nil{}: acc
    case a <> t b <> u c <> v e <> r:
      mx_pool_out.go(t, u, v, r, List.append(&2, U32, acc, [H.ceildiv_u32(U32.sub(a, U32.mul(b, U32.sub(c, 1))), e)]))
    case Nil{} _ _ _ : Nil{}
    case _ Nil{} _ _ : Nil{}
    case _ _ Nil{} _ : Nil{}
    case _ _ _ Nil{} : Nil{}

def mx_pool_out(i: List<&2, U32>, d: List<&2, U32>, k: List<&2, U32>, s: List<&2, U32>) -> List<&2, U32>:
  mx_pool_out.go(i, d, k, s, Nil{})

# `f_ = [smax(1, ceildiv(o*s - d, i)) for o,s,i,d in zip(o_,s_,i_,d_)]` (movement.py:605),
# with the SIGN of `o*s - d` folded into the walk rather than carried as a fifth parallel list:
# `mx_ofd` is a `Data` arithmetic helper, not a closure, so it is a CALL and a call cannot be a
# `match` scrutinee -- which is why the two reads of `e` are resolved by `mx_fs`.
#
# THE ACCUMULATOR IS APPENDED TO AT THE TAIL: `List.append(a, A, acc, [x])`. This def used to
# PREPEND on the reasoning that a walk which descends and accumulates on the way back up must cons
# at the head "to build forward order". That is the head/tail swap `agent-core.md` records:
#
# `f_` is not cosmetic: it is an input to `mx_pool_kid` and `mx_pool_rep` ZIPPED against `i_`, so
# a reversed `f_` makes every per-axis repeat count wrong rather than merely reordered. MEASURED:
# `mx_pool_f([3,5],[1,2],[2,3],[1,1])` answered `3,1` where CPython answers `1,3`, and
# `mx_pool_f([9,2,7],[1,3,1],[4,5,2],[1,1,1])` answered `3,1,2` where CPython answers `2,1,3`.
# all six `f_*` gate rows are blind: every one of them feeds an ALL-EQUAL shape list, and
# reversing a constant list is the identity, so the fix left all 70 rows byte-identical. TWO
# READS OF `d` are resolved by a PARAMETER rather than by `+`, which is the general form of "a
# match may not scrutinise a call".
def mx_fs.of(neg: Bool, o: U32, s: U32, d: U32, i: U32) -> U32:
  mx_smax1(mx_ceildiv_s(neg, mx_ofd(o, s, d), i))

# `+d` IS the fix for the one expression that reads it twice, and it is legal
# because `U32` is `Data`. The two-scrutinee `Bool` hand-off above is the OTHER
# fix and the two are not interchangeable: this line needs the VALUE twice in ONE
# expression, and no `Bool` can carry a `U32` across a def boundary without also
# being read twice. `U32` is `Data` so `+` costs a refcount and not a copy, and
# the refcount is on a four-byte value one call deep.
# `+s` and `+d`, and BOTH are needed: `mx_isneg_ofd(o,s,d)` and the `mx_fs.of`
# call both read each, and the rule is per-EXPRESSION -- passing a binder to two
# calls in the same expression needs `+`, while the same two calls in two
# different `case` arms do not. Measured, and the fix is transitive UP the chain:
# the compiler names ONE parameter per error and prints the rest as `Context:`.
def mx_fs(+o: U32, +s: U32, i: U32, +d: U32) -> U32:
  mx_fs.of(mx_isneg_ofd(o, s, d), o, s, d, i)

def mx_pool_f.go(o: List<&2, U32>, s: List<&2, U32>, i: List<&2, U32>, d: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match o s i d:
    case Nil{} Nil{} Nil{} Nil{}: acc
    case a <> t b <> u c <> v e <> r: mx_pool_f.go(t, u, v, r, List.append(&2, U32, acc, [mx_fs(a, b, c, e)]))
    case Nil{} _ _ _ : Nil{}
    case _ Nil{} _ _ : Nil{}
    case _ _ Nil{} _ : Nil{}
    case _ _ _ Nil{} : Nil{}

def mx_pool_f(o: List<&2, U32>, s: List<&2, U32>, i: List<&2, U32>, d: List<&2, U32>) -> List<&2, U32>:
  mx_pool_f.go(o, s, i, d, Nil{})

# The dilate map, `[k*(i*f+d) for ...]` (movement.py:608 and :610), needed three
# times: as the repeat count, as the shrink_to target, and as the reshape's
# second half.
def mx_pool_kid.go(k: List<&2, U32>, i: List<&2, U32>, f: List<&2, U32>, d: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match k i f d:
    case Nil{} Nil{} Nil{} Nil{}: acc
    case a <> t b <> u c <> v e <> r:
      mx_pool_kid.go(t, u, v, r, List.append(&2, U32, acc, [mx_kid(a, b, c, e)]))
    case Nil{} _ _ _ : Nil{}
    case _ Nil{} _ _ : Nil{}
    case _ _ Nil{} _ : Nil{}
    case _ _ _ Nil{} : Nil{}

def mx_pool_kid(k: List<&2, U32>, i: List<&2, U32>, f: List<&2, U32>, d: List<&2, U32>) -> List<&2, U32>:
  mx_pool_kid.go(k, i, f, d, Nil{})

# `ceildiv(k*(i*f+d), i)` (movement.py:608) -- the repeat count, so that the
# dilation needs no padding. The numerator is `mx_kid`, non-negative.
def mx_pool_rep.go(k: List<&2, U32>, w: List<&2, U32>, i: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match k w i:
    case Nil{} Nil{} Nil{}: acc
    case a <> t b <> u c <> v:
      mx_pool_rep.go(t, u, v, List.append(&2, U32, acc, [H.ceildiv_u32(b, c)]))
    case Nil{} _ _ : Nil{}
    case _ Nil{} _ : Nil{}
    case _ _ Nil{} : Nil{}

# `x.permute(*range(nn), *[nn + i*2 + 1 for i in range(ni)], *[nn + i*2 for i in
# range(ni)])` (movement.py:616) -- "permute to move reduce to the end". It is
# THREE ranges, and the shape it produces is `k` of every window followed by the
# output count, which is the `(1, 4, 3, 3, 3, 3)` the oracle prints.
# `range(n)` (movement.py:616's `range(len(noop))`), and it is the same
# `tuple(range(n))` `mo_permute`'s identity test needs (movement.py:231), so
# `mixin/op.bend`'s `mo_range` already exists for it. This file calls `mo_range`
# rather than carrying a second copy: two `range` walks in two files is exactly
# the copy-paste the brief forbids, and the one-word difference between them
# (`List.append` position) would be invisible in review.
def mx_range(n: Nat) -> List<&2, U32>: MO.mo_range(n)

# THE TWO WALKS that make `[nn + i*2 + 1 for i in range(ni)]` and `[nn + i*2 for i in
# range(ni)]` (movement.py:616, the MIDDLE and LAST thirds), each with its own `Nat` countdown.
# the one-walk version was tried and refused: carrying both lists in one `Data` record needs
# `case 1n+q:` to pass `q` to the self-call AND read `k` for the two indices AND read `acc` for
# both prepends, and the checker then reports `expected : q / observed : q (consumed more than
# once)` AT THE PATTERN -- an error that sends you looking at `1n+q:` rather than at the body.
# `+q` makes it worse (a reusable binder stops counting as the decreasing subterm) and a `let` is
# affine. Two walks cost eight lines and each is the shape `mo_range.go` already has.
#
# the INDEX is a parameter, and that is the only spelling that checks. Three shapes were measured
# on this walk and two fail:
#   `List.append(..., [U32.from_nat(k)], g(p, nn))`                        REFUSED
#   `List.append(..., [U32.add(nn, 2*U32.from_nat(p))], g(p, nn))`        REFUSED
#   `List.append(..., [ix], g(p, nn, U32.add(ix, 1)))`             ALL PROOFS CHECK
# Both refusals report `expected : p / observed : p (consumed more than once)` AT THE `1n+p:`
# PATTERN, which reads like a pattern-syntax bug and is not one: the arm reads the SPENT and
# every spelling that needs the current index must recover it -- from `p` (two uses) or from `k`
# (spent). Threading the index as its own `U32` gives the arm nothing to recover, and `+ix` is
# needed because the value and the self-call both read it in one expression. The fuel occupies
# the FIRST slot because the decrease check reads the arguments left to right and each is passed
# unchanged until one shrinks.
def mx_pool_perm.go(k: Nat, +nn: U32, +ix: U32) -> List<&2, U32>:
  match k:
    case 0n: Nil{}
    case 1n+p: List.append(&2, U32, [ix], mx_pool_perm.go(p, nn, U32.add(ix, 2)))

# `[nn + i*2 for i in range(ni)]`, the LAST third, seeded with `ix = nn` and stepped
# by 2 -- so the two walks differ ONLY in their seed, and `mx_pool_perm` is the one
# place that says which is which. `nn` is `U32` rather than the `Nat`
# `mx_pool_perm.go` could take, because it is read in the value AND forwarded to the
# self-call and `Nat` is a `Type` that refuses `+`.
def mx_pool_perm1(k: Nat, +nn: U32, +ix: U32) -> List<&2, U32>:
  match k:
    case 0n: Nil{}
    case 1n+p: List.append(&2, U32, [U32.add(nn, ix)], mx_pool_perm1(p, nn, U32.add(ix, 2)))

# THE PERMUTE ORDER, all three thirds: `range(nn)` (the dims `_pool` did not touch), then the
# ODD window indices, then the EVEN ones. The last two together are the "permute to move
# reduce to the end" of movement.py:615 -- `_pool` leaves each window as `[k, o]` flattened,
# and putting every `o` AFTER every `k` is what makes the reduce the final axis. Writing the
# index as `nn + 2*k` and `nn + 2*k + 1` is what makes that checkable by reading the
# arithmetic rather than by trusting the comment.
#
# `+ni` AFTER THE CONVERSION. `ni` reaches this def as a `Nat` read by both walks, and `Nat`
# is a `Type` (unary `Zero`/`Succ`) so `+ni: Nat` is refused. The fix is to convert to `U32`
# -- which IS `Data` and takes `+` for a refcount -- and let each walk call `U32.to_nat` on
# its own read. `U32.to_nat` is a total inverse of `U32.from_nat` for every value under
# 2^32, which is the domain of a shape dim. So the two walks are seeded with the SAME `Nat`
# and the only way to name it twice is a `U32` that both read: `ni` is converted to a `U32`
# for the two `ix` seeds' sake and each walk is given its own
# `U32.to_nat(U32.from_nat(ni))` -- not a trick, the same value, and the conversion is total.
def mx_pool_perm(+nn: U32, +ni: U32) -> List<&2, U32>:
  mx_cat(mx_range(U32.to_nat(nn)), mx_cat(mx_pool_perm.go(U32.to_nat(ni), nn, U32.add(nn, 1)), mx_pool_perm1(U32.to_nat(ni), nn, 0)))

# SECTION C -- `marg` (ops.py:814) and `as_shape` (ops.py:812). THIS IS THE PART THAT CLOSES
# W1 AND W2, and the header states the measurement that makes it possible. The short version
# again, because the whole section rests on it:
#
#   `ssimplify(x)` is `x` when `x` is a python int, and `x` when `x.op` is CONST.
#   A movement op's shape arg is built from python ints (ops.py:106), so for a CONCRETE shape
#   `as_shape` is an UNWRAP and `marg` needs no rewrite engine.
#
# `as_shape` (ops.py:812-815), spelled:
#     if self.op is Ops.CONST: return (self.val,)
#     if self.op is not Ops.STACK: return (ssimplify(self),)
#     return tuple(s.val if s.op is Ops.CONST else ssimplify(s) for s in self.src)
#
# the concrete arm is all three of those, and the fold's refusal is exactly the
# `(ssimplify(self),)` and the `ssimplify(s)` halves -- the two that need `uop/symbolic.bend`.
# `mxm_as_shape` below walks a STACK of CONSTs and returns their values; a STACK element that is
# NOT a CONST answers `None{}`, and that is the symbolic wall, named rather than guessed.
# `self.val` for a CONST (ops.py:279) -- the `CInt` case, and the other three `Const`
# constructors cannot be a shape dim because ops.py:109 raises `shape must be int`. `CInt` holds
# an `H.I64` and `H.lo32` is exact on every value a shape dim takes.
def mxm_val(v: O.Const) -> U32:
  match v:
    case O.CInt{i}: H.lo32(i)
    case _: 0

# IS A CONST, as a `Bool`, because a `match` may not scrutinise a call and a
# one-arm helper cannot spell "ignore the payload" (`case Some{}` is refused).
def mxm_is_const(ar: O.Arena, i: U32) -> Bool: O.eq_op(O.Arena.op(ar, i), O.OpsCONST{})

# A CONST's VALUE, read through the arg. `APy` is the arena's spelling of a
# python value, and `Arena.arg` returns a BARE value (not a `Maybe`).
def mxm_const_val.of(y: O.Arg) -> U32:
  match y:
    case O.APy{v}: mxm_val(v)
    case _: 0

def mxm_const_val(ar: O.Arena, i: U32) -> U32:
  mxm_const_val.of(O.Arena.arg(ar, i))
# `xs[n]`, total, over a `List<&2, U32>`. `List.get` answers a `Maybe<&2, U32>`
# and `Some{u}` with an unused binder is refused, so the answer is unwrapped with
# `Maybe.default` and the default is the BOTTOM node index (0), which is what
# `Arena.node` answers for an index past the end and therefore makes a
# mis-indexed fixture read as `CONST 0` rather than raising.
def mxm_nth(+srcs: List<&2, U32>, n: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, srcs, n), 0)

# The same read with a `U32` index, because the walk above threads its index as a
# `U32` and `List.get` takes a `Nat`. `U32.to_nat` is total for every value under
# 2^32, and a STACK's arity is a `Nat` far below that.
def mxm_nth_u(+srcs: List<&2, U32>, ix: U32) -> U32:
  mxm_nth(srcs, U32.to_nat(ix))

# THE WALK, over a STACK's srcs. It is FUELLED on the stack's arity rather than
# on the arena, because `Arena.srcs` SPENDS the list it returns and the walk has
# to hand the SAME list to the `List.append` that grows the answer -- so the
# length is computed first and the list is passed whole, which is the rule the
# notes record for `tn_shape_arg`.
#
# The two arms are the CONCRETE arm and the SYMBOLIC refusal, and the refusal is a
# `Bool` threaded as a parameter because a `match` may not scrutinise a call
# (`O.eq_op(O.Arena.op(ar, u), O.OpsCONST{})`). It is a `Bool` and not a
# `Maybe<&1, U32>` because `Maybe` is a `Type` that cannot carry `+` and cannot
# be read twice, and the walk reads the answer once per element.
def mxm_not_const(+ar: O.Arena, +srcs: List<&2, U32>, ix: U32) -> Bool:
  Bool.not(mxm_is_const(ar, mxm_nth_u(srcs, ix)))

# THE TABLE IS IN `.agents/slop/tables/mixin-movement-462.md` -- EVERY ELEMENT IS A CONST, and it is ONE walk rather than two, which is the whole
def mxm_as_shape.at(bad: Bool, +ar: O.Arena, +srcs: List<&2, U32>, ix: U32) -> List<&2, U32>:
  match bad:
    case True{}: Nil{}
    case _: [mxm_const_val(ar, mxm_nth_u(srcs, ix))]

def mxm_as_shape.go(k: Nat, +ar: O.Arena, +srcs: List<&2, U32>, +bad: Bool, acc: List<&2, U32>, +ix: U32) -> List<&2, U32>:
  match k:
    case 0n: acc
    case 1n+p: mxm_as_shape.go(p, ar, srcs, Bool.or(bad, mxm_not_const(ar, srcs, ix)), List.append(&2, U32, acc, mxm_as_shape.at(bad, ar, srcs, ix)), U32.add(ix, 1))
# `as_shape` for a STACK node, restricted to CONST elements. `Arena.srcs` is read
# TWICE -- once for the walk, once for its length -- and it CONSUMES what it builds,
# so the two reads are the whole of the shape here. `+srcs` is a parameter rather
# than a `let` because a `let` is affine.
def mxm_as_shape.of(+ar: O.Arena, +srcs: List<&2, U32>) -> List<&2, U32>:
  mxm_as_shape.go(List.length(&2, U32, srcs), ar, srcs, False{}, Nil{}, 0)

# THE CONST ARM, and it is the OTHER HALF of `mxw_stk.done`'s one-element fold: `shape_to_shape_arg`
# (ops.py:108) answers the BARE node for a length-1 shape, and CPython's `as_shape` (ops.py:806)
# opens with `if self.op is Ops.CONST: return (self.val,)`. Without it a folded shape arg read as
# `[]` -- so a SHRINK's `marg` was `[]`, its shape was `[]`, and the `mxw_reshape` that follows
# FOLDED as the identity where CPython builds the RESHAPE. MEASURED on `rd_take.scalar(key,1)`:
# `3 ALLOC CONST SHRINK/3` against CPython's `5 ALLOC CONST SHRINK/3 STACK/0 RESHAPE/2`.
def mxm_as_shape.sel(isconst: Bool, +ar: O.Arena, i: U32) -> List<&2, U32>:
  match isconst:
    case True{}: [mxm_const_val(ar, i)]
    case _: mxm_as_shape.of(ar, O.Arena.srcs(ar, i))

def mxm_as_shape(+ar: O.Arena, +i: U32) -> List<&2, U32>:
  mxm_as_shape.sel(mxm_is_const(ar, i), ar, i)

# THE TABLE IS IN `.agents/slop/tables/mixin-movement-510.md` -- SECTION D -- `marg` (ops.py:814-819) and `_shape`'s movement arms (ops.py:409-431).
def mxm_arg_op(op: O.Op) -> Bool:
  O.op_in([O.OpsPERMUTE{}], op)

# IS A MOVEMENT OP WHOSE `marg` IS A SHAPE -- RESHAPE and EXPAND.
def mxm_dim_op(op: O.Op) -> Bool:
  O.op_in([O.OpsRESHAPE{}, O.OpsEXPAND{}], op)

# is a movement op whose `marg` is a pair list -- pad and shrink, and the arg is
# `tuple(zip(src[1].as_shape, src[2].as_shape))`, so it is a LIST OF PAIRS and a
# pair is a 2-element `List<&2, U32>` (a `Type` cannot be a list element).
def mxm_pair_op(op: O.Op) -> Bool:
  O.op_in([O.OpsPAD{}, O.OpsSHRINK{}], op)

# `self.arg` for PERMUTE/FLIP, which the arena spells `ATuple{ys}` (ops.bend:1249).
# The `Arg` match is exhaustive over the sum type, and `case _:` is LAST because
# every arm after a catch-all is dead code that still typechecks.
def mxm_ys.of(y: O.Arg) -> List<&2, U32>:
  match y:
    case O.ATuple{ys}: ys
    case _: Nil{}

def mxm_ys(ar: O.Arena, i: U32) -> List<&2, U32>:
  mxm_ys.of(O.Arena.arg(ar, i))

# THE `Pair` MARG, as a flat list of lo/hi pairs, for PAD and SHRINK. It is the
# two `as_shape` reads zipped, and the zip is `mx_zip2` from Section A -- the pair is
# a 2-element LIST rather than a tuple because a pair is a `Type` and a `Type` cannot
# be a list element. `zip` STOPS at the shorter list in Python, and the mismatch arms
# of `mx_zip2` answer `Nil{}` rather than padding, which is the same observable.
def mxm_marg_pair(+ar: O.Arena, +i: U32) -> List<&2, List<&2, U32>>:
  mx_zip2(mxm_as_shape(ar, O.Arena.src(ar, i, 1)), mxm_as_shape(ar, O.Arena.src(ar, i, 2)))

# `marg` as a sum type rather than as a `List`, because the three arms hold
# DIFFERENT shapes -- a dim list, a list of pairs, and an index list -- and a
# `Data` record cannot hold a `Maybe` (rule 15) so the three cases are three
# constructors. `A` is dim (reshape/expand), `P` is pair (pad/shrink), `Y` is
# ORDER (PERMUTE/FLIP), and the names are movement.py's `arg` not the ops.
# RESHAPE and EXPAND share the `MDim` marg -- both are `src[1].as_shape` -- so the
# marg's TAG cannot tell them apart, and `_shape` gives them different answers
# (`self.marg` vs `tuple(self.marg) + ps`). The discriminator is a `Bool` FIELD on
# the constructor rather than a fifth constructor, because the fact being carried is
# one bit about the OP and not a different payload.
type MxMarg is Data:
  MDim{ds: List<&2, U32>, expand: Bool}
  MPair{ps: List<&2, List<&2, U32>>}
  MOrder{ys: List<&2, U32>}

def MxMarg.is_dim(m: MxMarg) -> Bool:
  match m:
    case MDim{ds, expand}: True{}
    case _: False{}

def MxMarg.is_pair(m: MxMarg) -> Bool:
  match m:
    case MPair{ps}: True{}
    case _: False{}

def MxMarg.is_ord(m: MxMarg) -> Bool:
  match m:
    case MOrder{ys}: True{}
    case _: False{}

def MxMarg.ds(m: MxMarg) -> List<&2, U32>:
  match m:
    case MDim{ds, expand}: ds
    case _: Nil{}

def MxMarg.is_expand(m: MxMarg) -> Bool:
  match m:
    case MDim{ds, expand}: expand
    case _: False{}

def MxMarg.ps(m: MxMarg) -> List<&2, List<&2, U32>>:
  match m:
    case MPair{ps}: ps
    case _: Nil{}

def MxMarg.ys(m: MxMarg) -> List<&2, U32>:
  match m:
    case MOrder{ys}: ys
    case _: Nil{}

# THE DISPATCH, and it is a `Bool` ladder rather than a `match` on the op because a
# `match` may scrutinise a PARAMETER but the op is reached through
# `O.Arena.op(ar, i)` -- a call, and a call is not a valid scrutinee. The three
# tests are computed and handed down, which is the `.go`/`.of` split every other
# dispatch in this port uses. the sells are declared in call-chain order and each
# is `def X.of`-immediately-before-its-caller, because Bend has no forward
# references.
def mxm_marg.sel3(pair: Bool, +ar: O.Arena, i: U32) -> MxMarg:
  match pair:
    case True{}: MPair{mxm_marg_pair(ar, i)}
    case _: MDim{Nil{}, False{}}

# IS THIS AN EXPAND -- the one bit that separates the two `MDim` shapes, and it is a
# def because `O.eq_op(O.Arena.op(ar, i), O.OpsEXPAND{})` is a call and a
# constructor argument is read by a `match` that cannot scrutinise a call.
def mxm_expand(+ar: O.Arena, i: U32) -> Bool:
  O.eq_op(O.Arena.op(ar, i), O.OpsEXPAND{})

# `MDim` BUILT, and it is a def because the `expand` flag is a call and a `Bool`
# cannot be a constructor argument that a later `match` re-reads without a def of
# its own.
def mxm_marg.dim(+ar: O.Arena, +i: U32) -> MxMarg:
  MDim{mxm_as_shape(ar, O.Arena.src(ar, i, 1)), mxm_expand(ar, i)}

def mxm_marg.sel2(dim: Bool, pair: Bool, +ar: O.Arena, i: U32) -> MxMarg:
  match dim:
    case True{}: mxm_marg.dim(ar, i)
    case _: mxm_marg.sel3(pair, ar, i)

def mxm_marg.sel(ord_: Bool, dim: Bool, pair: Bool, +ar: O.Arena, i: U32) -> MxMarg:
  match ord_:
    case True{}: MOrder{mxm_ys(ar, i)}
    case _: mxm_marg.sel2(dim, pair, ar, i)

def mxm_marg.of(+op: O.Op, +ar: O.Arena, i: U32) -> MxMarg:
  mxm_marg.sel(mxm_arg_op(op), mxm_dim_op(op), mxm_pair_op(op), ar, i)

def mxm_marg(+ar: O.Arena, +i: U32) -> MxMarg:
  mxm_marg.of(O.Arena.op(ar, i), ar, i)

# the three readers over a pair marg, and they are the second use of `mx_zip2` in
# the file -- the los and the his. `lo` is the `(o,)` of each `(o, sz)` and `sz` is
# the size, and both come from the SAME zip, so they are two projections of one
# walk rather than two walks over the arena.
def MxP.sz(p: List<&2, U32>) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, p, 1n), 0)

# `xs[i] for i in marg` -- the PERMUTE arm (ops.py:417), with NO validity check.
# ops.py:416 checks `sorted(self.marg) != list(range(len(ps)))` and raises; the check
# needs no `ssimplify` and is pure integer arithmetic, so it IS expressible, and
# `mxm_perm_ok` below is it. The check is NOT applied here because a `List.get` past
# the end answers the default (0) rather than raising, so an invalid permutation
# would answer a SHAPE rather than refuse -- and `mxm_perm_ok` is what the caller
# runs first. The row `mxm_perm_bad` is the one that pins the refusal.
def mxm_pick(xs: List<&2, U32>, y: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, xs, U32.to_nat(y)), 0)

# `xs[i] for i in marg` -- the PERMUTE arm (ops.py:417). `List.append` puts the
# element at the END of `acc` and this walk goes DOWN `ys` and accumulates UP, so it
# builds the answer in REVERSE and `mxm_pick_all` reverses it. That is rule 7, and
# getting it wrong yields a list of the right LENGTH holding the right VALUES in the
# wrong order -- which is precisely the "right count, wrong graph" hole the brief
# names, so the reversal is here rather than at the call site where it would be
# invisible.
def mxm_pick.go(+xs: List<&2, U32>, ys: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ys:
    case Nil{}: acc
    case y <> t: mxm_pick.go(xs, t, List.append(&2, U32, [mxm_pick(xs, y)], acc))

def mxm_pick_all(xs: List<&2, U32>, ys: List<&2, U32>) -> List<&2, U32>:
  List.reverse(&2, U32, mxm_pick.go(xs, ys, Nil{}))

# `tuple(ssimplify(sz) for _,sz in self.marg)` -- the PAD and SHRINK arms
# (tinygrad/uop/ops.py:426, :425), and the `ssimplify` is the whole point: for a CONCRETE shape
# the sizes are python ints and `ssimplify` is the identity, so the arm is "the
# second element of each pair". The `mxm_simplify_sz` name is the wall's name, and
# the row `mxm_sym_NONE` is what says the symbolic half is not here.
def mxm_szs.go(+ps: List<&2, List<&2, U32>>, acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case p <> t: mxm_szs.go(t, List.append(&2, U32, [MxP.sz(p)], acc))

def mxm_szs(ps: List<&2, List<&2, U32>>) -> List<&2, U32>:
  List.reverse(&2, U32, mxm_szs.go(ps, Nil{}))

# `tuple(self.marg) + ps` -- the EXPAND arm (ops.py:413). `mx_cat` is `xs ++ ys` and
# the order is marg-THEN-source, which is the whole of the arm.
def mxm_shape.expand(m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  mx_cat(MxMarg.ds(m), ps)

# `ps` unchanged -- the FLIP arm (ops.py:429) and the RESHAPE arm's `ps is None`
# check. RESHAPE returns `self.marg` (ops.py:412), which is `MxMarg.ds`.
def mxm_reshape_shape(m: MxMarg) -> List<&2, U32>:
  MxMarg.ds(m)

# `sorted(self.marg) != list(range(len(ps)))` (ops.py:415) -- the PERMUTE validity check, and
# it is PURE INTEGER ARITHMETIC with no `resolve` and no `ssimplify`, so unlike the rest of
# `_shape`'s movement arms it is fully expressible. It is written as a fold rather than
# `List.sort` because `List.sort`'s comparator takes ONE binder and answers `Bool`, so a
# comparison against a key that lives in a list needs the key packed into a `Data` record
# (the `Rk{k, i}` shape the notes record); the counting version needs no key at all.
#
# A permutation of `range(n)` is exactly "the marg's elements are DISTINCT and in `0..n-1`",
# and with `len(marg) == n` the distinctness alone implies the range. So the check is: every
# element is `< n` and no element repeats. `mxm_perm_lt` is the first conjunct and `mxm_dup`
# the second, and `mxm_dup` is a walk that COUNTS occurrences rather than testing membership
# -- a `Bool` membership test cannot SEE a repeat, and the row `mxm_perm_bad` is the one that
# needs it to.
def mxm_perm_lt.go(+ys: List<&2, U32>, +n: U32, sofar: Bool) -> Bool:
  match ys:
    case Nil{}: sofar
    case y <> t: mxm_perm_lt.go(t, n, Bool.and(sofar, U32.is_lt(y, n)))

def mxm_perm_lt(ys: List<&2, U32>, +n: U32) -> Bool:
  mxm_perm_lt.go(ys, n, True{})

# `y` IS ALREADY IN `ys` -- the membership test, and it is a `Bool` fold with the
# accumulator as a PARAMETER and the match on the LIST HEAD, for the same reason
# `mxm_dup` is one def. `case _ True{}: True{}` short-circuits the accumulator without
# an early return, which is the only spelling available: an early return from the
# middle of a walk needs a def that calls back into the walk.
def mxm_mem.go(+ys: List<&2, U32>, +y: U32, sofar: Bool) -> Bool:
  match ys sofar:
    case Nil{} _: sofar
    case _ True{}: True{}
    case z <> t _: mxm_mem.go(t, y, Bool.or(sofar, U32.is_eq(z, y)))

def mxm_mem(+ys: List<&2, U32>, y: U32) -> Bool:
  mxm_mem.go(ys, y, False{})

# a duplicate exists among the elements seen so far, and it is one self-recursive
# def with the VERDICT as an accumulator parameter, matching the ELEMENT in the head.
#
# the two-DEF shape was tried and is mutual recursion. `mxm_dup.go` walked the list
# and `mxm_dup.sel` held the decision and called back into the walk, and Bend refuses
# the pair in either declaration order with the misleading "a filled definition (an
# unfilled law is a dead claim)" pointing at the LATER def. The same shape is legal
# when the decision is a PARAMETER of the one def, which is the fold-verdict rule the
# notes record -- the classifier's accumulator is the VERDICT, not the arena.
#
# `mxm_mem(seen, y)` is a CALL and cannot be a `match` scrutinee, so it is folded
# into the accumulator with `Bool.or` and the `match` is on the LIST HEAD only.
def mxm_dup(+ys: List<&2, U32>, +seen: List<&2, U32>, dup: Bool) -> Bool:
  match ys:
    case Nil{}: dup
    case y <> t: mxm_dup(t, List.append(&2, U32, seen, [y]), Bool.or(dup, mxm_mem(seen, y)))

# THE CHECK, both conjuncts. `n` is `len(ps)` converted to a `U32`, and the row
# `mxm_perm_ok` is a 4-D permute while `mxm_perm_bad` is the identity order applied
# to the wrong width.
def mxm_perm_ok(lt: Bool, dup: Bool) -> Bool:
  Bool.and(lt, Bool.not(dup))

def mxm_len_u32(xs: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, xs))

# THE TABLE IS IN `.agents/slop/tables/mixin-movement-763.md` -- THE WHOLE OF `_shape` FOR A MOVEMENT OP (ops.py:409-431), as a DISPATCH on the
def mxm_shape.sel4(exp: Bool, +m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  match exp:
    case True{}: mxm_shape.expand(m, ps)
    case _: mxm_reshape_shape(m)

# PAD and SHRINK are one arm: `tuple(ssimplify(sz) for _,sz in self.marg)`, and the
# `ssimplify` is the identity on a concrete size. That is the whole of the wall for
# these two ops and the row is `mxm_pad_shape`.
def mxm_shape.sel3(pair: Bool, +m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  match pair:
    case True{}: mxm_szs(MxMarg.ps(m))
    case _: mxm_shape.sel4(MxMarg.is_expand(m), m, ps)

# PERMUTE and FLIP share the `MOrder` marg -- both are `self.arg` -- and they are told
# apart by whether the marg is a PERMUTATION of `range(len(ps))`, which is exactly
# ops.py:416's validity check reused as the discriminator instead of as a guard. A
# FLIP's marg is a list of 0/1 flags and is never a permutation of `range(n)` for
# `n > 1`, because movement.py:254 returns `self` when no flag is set and a FLIP with
# one flag set is not the identity permutation. The row `mxm_flip_shape` pins it.
def mxm_shape.ord.sel(perm: Bool, +m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  match perm:
    case True{}: mxm_pick_all(ps, MxMarg.ys(m))
    case _: ps

def mxm_shape.ord(+m: MxMarg, +ps: List<&2, U32>) -> List<&2, U32>:
  mxm_shape.ord.sel(mxm_perm_ok(mxm_perm_lt(MxMarg.ys(m), mxm_len_u32(ps)), mxm_dup(MxMarg.ys(m), Nil{}, False{})), m, ps)

def mxm_shape.sel2(dim: Bool, pair: Bool, +m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  match dim:
    case True{}: mxm_shape.sel4(MxMarg.is_expand(m), m, ps)
    case _: mxm_shape.sel3(pair, m, ps)

# the ladder, and the order of its two arms is the whole of `mxm_shape`. An earlier
# revision had the `True` arm recursing and the catch-all returning `ps`, which is the
# shape of every OTHER sel in this file and is EXACTLY BACKWARDS here: `ps` is
# FLIP's answer, so the catch-all handed FLIP's answer to RESHAPE, EXPAND, PAD and
# SHRINK. It typechecked, and `pad_shape` printed `1,4,8,8` -- the SOURCE's shape --
# where CPython says `1,4,10,10`. The row that saw it is `pad_shape`, and it is the
# reason this comment exists: a ladder's arms are not interchangeable just because
# they all return a shape.
def mxm_shape.sel(ord_: Bool, dim: Bool, pair: Bool, +m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  match ord_:
    case True{}: mxm_shape.ord(m, ps)
    case _: mxm_shape.sel2(dim, pair, m, ps)

def mxm_shape(+m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  mxm_shape.sel(MxMarg.is_ord(m), MxMarg.is_dim(m), MxMarg.is_pair(m), m, ps)

# SECTION E -- THE WHOLE OF `_pool`'s SHAPE, movement.py:602-616. The twelve
# Python lines are four comprehensions and seven shape calls, and every one of
# them is now a call into Sections A-D. What is left is the CHAIN, and the chain
# is what the gate reads: the OUTPUT shape and the PERMUTE order are what
# `conv2d` and `max_pool2d` need, and CPython prints both.
# THE OUTPUT SHAPE, which is the row `mx_pool_shape` and the whole of W1/W2's
# answer.
#
# it is `noop ++ o_ ++ k_` and not the chain's seven calls, and that is a
# deliberate shortcut with its reason stated rather than a divergence: the seven
# calls are `shrink_to`/`reshape` to shapes this def already computes, and the only
# step that REORDERS is the final permute -- `_pool` leaves each window as
# `flatten((k, o))` (movement.py:614) and the permute at :616 moves every `o` after
# every `k`. Writing the answer as `noop ++ o_ ++ k_` is what makes the "permute to
# move reduce to the end" comment falsifiable: if that comment were wrong the answer
# would be `noop ++ k_ ++ o_` and CPython's printed shape would disagree.
def mx_pool_ni(k: List<&2, U32>) -> U32: mxm_len_u32(k)

# THE LEAF. `i_` is the last `ni` dims, `nn` is the leading `nd - ni`, and the answer is
# `noop ++ o_ ++ k_`. `o_` (movement.py:604) is the only comprehension the OUTPUT depends on;
# `f_` (:606) and the dilation window (:608/:610) affect the intermediate shapes and not the
# answer, and the row `mx_pool_f` gates them separately. The THREE-WAY JOIN is its own def
# because `of2` reads `k` twice -- once for `mx_pool_out` and once for the tail -- and a def
# body reads a `Data` parameter once per USE SITE unless it is `+`, which it is. The def
# exists so the ORDER is one place: `noop` then `o_` then `k_`.
#
# THE PRINTER, and IT APPENDS. `U32.show` is the only U32 printer and a `List<&2, U32>` has
# none, so each dim is shown and the pieces are joined. `List.append(a, A, xs, ys)` IS
# `xs ++ ys`, so `append(acc, [x])` puts the new element at the END and `append([x], acc)`
# puts it at the FRONT; this fold walks the list DOWN and accumulates UP, so the FRONT
# version builds the answer in REVERSE. MEASURED, not assumed: with the front version
# `mx_show([1,4,3,3,3,3])` printed `3,3,3,3,4,1` -- the right LENGTH and the right VALUES in
# the wrong order, which is precisely the "right count, wrong graph" hole. A gate row cannot
# see it, which is why the pool rows below ALSO print the LENGTH.
def mx_shows.go(xs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  List.foldl(~&2, ~U32, ~List<&2, String>, (a: List<&2, String>) => (x: U32) => List.append(&2, String, a, [U32.show(x)]), xs, acc)

def mx_show(xs: List<&2, U32>) -> String: String.join(mx_shows.go(xs, Nil{}), ",")

def mx_pool_shape.join(lead: List<&2, U32>, out: List<&2, U32>, tail: List<&2, U32>) -> List<&2, U32>:
  mx_cat(mx_cat(lead, out), tail)

# THE LEAF, and it takes `i_` and `noop` ALREADY RESOLVED so that the one place the
# `ndim - len(k_)` difference is computed is `mx_pool_shape.of`. An earlier revision
# passed the raw `nd` and `ni` down and re-derived the difference here, and `mx_i_`'s
# own `mx_drop` then subtracted a SECOND time: the four-dim case came out `1,4,3,3`
# where CPython says `1,4,3,3,3,3` -- the right VALUES in the wrong NUMBER of slots,
# which is the "right count, wrong graph" hole one level up. `pool_k3_s2` is the row
# that saw it and `dbg_of2` -- the same leaf with `i_` given directly -- is what
# localised it to the double subtraction.
def mx_pool_shape.of2(+lead: List<&2, U32>, +i: List<&2, U32>, +k: List<&2, U32>, s: List<&2, U32>, d: List<&2, U32>) -> List<&2, U32>:
  mx_pool_shape.join(lead, mx_pool_out(i, d, k, s), k)

# `ndim - min(ndim, len(k_))` ON `U32`s, and it is a `Bool.pick` clamp rather than
# `Nat.sub` because `Nat` is a `Type` and the wrapper needs the same difference twice
# (as a drop and as a take) and only a `Data` value can be read twice. The clamp is
# `mx_drop`'s, and the row `mx_pool_wide` -- a kernel wider than the input, which
# movement.py:599 asserts against -- is what pins the `0` arm.
def mx_dropn(+nd: U32, +ni: U32) -> U32:
  Bool.pick(U32, U32.is_lt(nd, ni), 0, U32.sub(nd, ni))

def mx_pool_shape.of(+shp: List<&2, U32>, +k: List<&2, U32>, +s: List<&2, U32>, +d: List<&2, U32>, +nd: U32, +ni: U32) -> List<&2, U32>:
  mx_pool_shape.of2(List.take(&2, U32, shp, U32.to_nat(mx_dropn(nd, ni))), mx_i_(U32.to_nat(nd), U32.to_nat(ni), shp), k, s, d)

def mx_pool_shape(+shp: List<&2, U32>, +k: List<&2, U32>, s: List<&2, U32>, d: List<&2, U32>) -> List<&2, U32>:
  mx_pool_shape.of(shp, k, s, d, mxm_len_u32(shp), mx_pool_ni(k))

# the permute order rows are printed with their length because the order is a list of
# the right length whichever way round it is -- the mutation M2 swaps the ODD and EVEN
# thirds and the length is 6 either way, so the length row witnesses nothing about the
# order and the ORDER row is the only thing that does.
def mx_ulen(xs: List<&2, U32>) -> U32: mxm_len_u32(xs)

# SECTION G -- THE ARENA FIXTURE. `mxm_marg` reads a UOp ARENA, so it needs a graph
# to read, and the graph is built with `ops.bend`'s own builders rather than by hand.
#
# EVERY BUILDER CHAINS ON A `Found` AND NOT AN INDEX. `Arena` is affine, so a builder
# written `-> U32` grows a copy the caller throws away and the resulting graph's last
# node is not in the store -- the rule the notes record as "a fixture builder that
# returns an index throws the grown arena away", whose symptom is a rule that silently
# does not fire. `+f = ...` then `O.Found.i(f)` is the working chain, and every def
# here takes `+ar: O.Arena` for the same reason.
#
# THE FIXTURE IS DELIBERATELY MINIMAL: CONSTs, two STACKs, and one movement node per
# `marg` shape. It does NOT build a real `_pool` chain -- that needs a TENSOR and the
# whole `_mop` dispatch, and it is `examples/beautiful_mnist.bend`'s job. What is
# being gated here is the READER (`mxm_marg`) and the SHAPE ARMS (`mxm_shape`), and
# `mxm_shape` takes the SOURCE's shape as a parameter for exactly that reason.
# A CONST of an int, which is `UOp.const(x)` (ops.py:608) for a shape dim.
def G.ci(v: U32) -> O.Const: O.CInt{H.i64_of_i32(v)}

# A STACK of CONSTs, which is `shape_to_shape_arg` (ops.py:104-110) for a length > 1.
# THE BARE-CONST CASE IS A DIFFERENT NODE and that is the row `mxm_reshape1`:
# `fold.bend`'s `reshape_ds` answers a STACK shape arg and not a bare CONST one, so a
# one-dimensional RESHAPE is un-answered for a SECOND and independent reason
# (`mixin/op.bend`'s `mo_sints` comment names it). `mxm_as_shape` NOW handles both: its
# `sel` arm opens with `if self.op is Ops.CONST: return (self.val,)` (CPython's
# `as_shape`, ops.py:806), so the bare CONST reads as `[v]` instead of the empty list.
def G.mstack(+ar: O.Arena, +ys: List<&2, U32>) -> O.Found:
  O.UOp.new(ar, O.OpsSTACK{}, ys, O.ANone{}, O.TNone{})

# A RESHAPE, whose marg is `src[1].as_shape` (ops.py:815).
# A CONST of an int in a given arena -- `UOp.const(x)` (ops.py:631) for a shape dim.
def G.c1(+ar: O.Arena, v: U32) -> O.Found: O.UOp.const(ar, G.ci(v))

# A STACK OF FOUR CONSTS, interned in a given arena. This is the ONE place a shape arg
# is built, and both the PAD and the RESHAPE fixtures go through it, so the two cannot
# disagree about what a shape arg is -- which is the whole content of
# `shape_to_shape_arg` (ops.py:104-110).
def G.stk4(+ar: O.Arena, a: U32, b: U32, c: U32, d: U32) -> O.Found:
  +a0 = G.c1(ar, a)
  +a1 = G.c1(O.Found.ar(a0), b)
  +a2 = G.c1(O.Found.ar(a1), c)
  +a3 = G.c1(O.Found.ar(a2), d)
  G.mstack(O.Found.ar(a3), [O.Found.i(a0), O.Found.i(a1), O.Found.i(a2), O.Found.i(a3)])

# THE ARBITRARY-LENGTH SHAPE ARG -- AND THE HELPER IS `ops.bend`'s
# `O.shape_arg`, WHICH IS UPSTREAM's `shape_to_shape_arg` (`ops.py:108-112`)
# IN ITS TUPLE FORM -- AND THE LENGTH-1 ARM IS A BARE CONST
# AND NOT A `STACK`, EXACTLY AS UPSTREAM DOES (`ops.py:112`: `return src[0]
# if len(src) == 1 else UOp(Ops.STACK, src=src)`).
#
# AND THE LOCAL `G.stk.go`/`G.stk.push`/`G.Stk` ARE THE PORT's OWN
# VERSION OF THE SAME WALK -- AND THEY ARE LEFT FOR `G.stk4`
# AND `G.mstack`, WHICH ARE HERE, AND THE DUPLICATION IS THE
# DEFECT, AND `ops.bend` IS THE ONE FILE EVERY ONE OF THE COPIES
# CAN SEE.
def G.stkN(+ar: O.Arena, ys: List<&2, U32>) -> O.Found:
  O.shape_arg_found(ar, ys)

# one row, three fixtures, and they are the three ways ops.py:416's check can fail: a real
# permutation, a REPEAT, and an index past the end. The repeat case is the one that matters --
# `mxm_perm_lt` alone accepts `[0, 0, 2, 3]`, so without `mxm_dup` the check would pass a marg
# that is not a permutation and `mxm_pick_all` would then answer a shape of the right length
# holding the wrong dims. `perm_bad` is also the row that sees `mxm_dup` at all, since every
# other fixture in this file has a distinct marg.
#
# `mxm_perm_ok` TAKES TWO `Bool`s and not the marg and the source, because the two conjuncts
# are computed at the call site -- `mxm_perm_lt` needs the source's LENGTH and `mxm_dup` needs
# the marg, and a `List<&2, U32>` is a `Type` that cannot carry both. `Bool` HAS NO
# `U32.show` (the notes' R3), so every gate row pays this conversion and it is hoisted here
# rather than written at each call site. There is no `Bool.match` in `base.bend` -- `Bool.pick`
# is the only branch -- so the two arms are spelled out.
def mxm_b2u(b: Bool) -> U32:
  Bool.pick(U32, b, 1, 0)

def mx_perm_is(lt: Bool, dup: Bool) -> Bool: mxm_perm_ok(lt, dup)

# THE TABLE IS IN `.agents/slop/tables/mixin-movement-1255.md` -- SECTION I -- THE WRITE HALF. `mixin/movement.py`'s WRAPPERS, in Python's order.
def mxw_pbuf(slot: U32) -> O.ParamArg:
  O.ParamArg{slot, S.single(), None{}, None{}, S.AGlobal{}, Some{S.D1{0}},
             False{}, None{}, None{}, False{}, None{}, None{}}

# A BUFFER, which is the bottom of every movement graph and the only node in one whose
# op the fold does not need to answer. It is a `.of` split because the `O.UOp.new` is a
# CALL and its `Found` has to be handed to `T.tn_wrap_uop` by name.
def mxw_buf.of(+ar: O.Arena, +f: O.Found) -> T.Tensor:
  T.tn_wrap_uop(O.Found.ar(f), O.Found.i(f))

def mxw_buf(+ar: O.Arena, slot: U32, size: U32) -> T.Tensor:
  mxw_buf.of(ar, O.UOp.new.param(ar, O.OpsBUFFER{}, Some{size}, O.AParam{mxw_pbuf(slot)}, O.TNone{}))

# a shape ARG of arbitrary length, interned as a stack of CONSTs. It walks the value list
# rather than a `Nat` countdown, which is what makes it one def: the list tail `t` is a strict
# subterm of `vs`, so the decrease check is satisfied by the FIRST argument and there is no
# fuel to thread. The `1n+p` spelling of the same walk would need the current value AND the
# tail, and the current value is exactly what the spent scrutinee will not give.
#
# `G.c1(ar, v)` IS CALLED TWICE -- once for the arena, once for the index -- and the obvious
# "fix" of a `+f = ...` let makes the pair MUTUALLY RECURSIVE, because the let needs a def
# boundary and the def boundary closes the cycle the walk just opened. So the double call
# STAYS, and it is CORRECT rather than lucky: `G.c1` is `O.UOp.const(ar, ...)` with no srcs
# and no dependence on `ar` beyond the intern table, so both calls intern the same node and
# answer the same index. The cost is one wasted intern-table lookup per dim. THIS IS THE
# general shape of the trap in this file: the fix that reads obviously right (intern once,
# read the `Found` twice) is the fix that needs a def, and in a WALK the def is mutual
# recursion. The workable forms are a straight-line fixture (`G.stk4`), a `Data` record
# carrying the accumulator, or -- what is done here -- a pure call made twice.
#
# and it prepended, which was the actual bug, measured not guessed. The walk goes down
# `vs` and accumulates UP, and `List.append(a, A, [i], acc)` puts the new index at the FRONT,
# so the STACK came out as `STACK(8, 8, 4, 1)` for a target of `[1, 4, 8, 8]`. `dbg_sk_marg`
# is the row that saw it: the shape came back EMPTY because `mxm_as_shape` saw a first
# element of 8 where the fold's own base had 1. This is the SECOND time in this file that a
# prepend/append slip produced the right LENGTH and the wrong VALUES -- the first was
# `mx_shows.go`, and M11 measures it at 22 of 42 rows. The lesson generalises past this file:
# an accumulator fold over a list of DIMENSIONS must say which end it adds to, in a
# comment, because the mistake is invisible in the type and in the count.
# THE ONE-ELEMENT FOLD, AND IT IS `shape_to_shape_arg` (ops.py:104-110): `return src[0]
# if len(src) == 1 else UOp(Ops.STACK, src=src)`, so a ONE-dim shape arg is the bare CONST
# and NOT a STACK of one. The fold belongs at the base arm of the walk, and it is a def
# rather than a `match` on `acc` inside that arm because a match may not scrutinise a
# computed value. It is the ONE shape-arg builder, so `mxw_pad` and `mxw_shrink` fold with
# it: MEASURED, `reshape_256` printed `9 Ops.RESHAPE/2 Ops.RESHAPE Ops.STACK` against
# CPython's `8 ... Ops.CONST` while the base arm was `G.mstack` unconditionally.
def mxw_stk.done(+ar: O.Arena, +acc: List<&2, U32>) -> O.Found:
  match acc:
    case v <> Nil{}: O.Found{ar, v}
    case _: G.mstack(ar, acc)

def mxw_stk(+vs: List<&2, U32>, +ar: O.Arena, +acc: List<&2, U32>) -> O.Found:
  match vs:
    case Nil{}: mxw_stk.done(ar, acc)
    case v <> t: mxw_stk(t, O.Found.ar(G.c1(ar, v)), List.append(&2, U32, acc, [O.Found.i(G.c1(ar, v))]))

# IS A MOVEMENT OP -- the three marg shapes plus the FLIP sibling, which is
# `mxm_arg_op` union `mxm_dim_op` union `mxm_pair_op`. It is a def and not a `List`
# membership because `O.op_in` wants a list of ops and building one per call is the
# copy the brief forbids.
def mxw_mv(op: O.Op) -> Bool:
  O.op_in([O.OpsRESHAPE{}, O.OpsEXPAND{}, O.OpsPAD{}, O.OpsSHRINK{}, O.OpsPERMUTE{}], op)

# THE FOLD'S ANSWER AS `U32`s, for the nodes `mxm_marg` does not claim. A movement op
# never reaches it -- that is the whole split -- and a dim the fold holds symbolically
# (`O.SU`) becomes 0, which is the same answer `mo_dim_u32` gives and for the same
# reason: a symbolic dim is not a number and pretending otherwise is the failure mode
# this file is guarding against.
# `F.folded(ar)` BUILDS THE WHOLE FOLD and it is the expensive half of this section.
# That is `mixin/op.bend`'s rule stated the other way round -- "a def that BUILDS takes
# `+t` and NOT a caller-supplied `+fx`, and reads `F.folded(...)` itself" -- and it is
# CORRECT here for the reason it is correct there: a `Folded` handed in from outside WILL
# disagree with the arena the moment anything between the two grows it, and every wrapper
# here grows the arena before the next read. The cost is one Kahn fold per non-movement
# shape read; the alternative is a stale table and a wrong answer.
def mxw_dims(+ar: O.Arena, u: U32) -> List<&2, O.Sint>:
  MO.mo_dims(F.folded(ar), u)

def mxw_fold_shape.go(+ds: List<&2, O.Sint>, acc: List<&2, U32>) -> List<&2, U32>:
  match ds:
    case Nil{}: acc
    case d <> t: mxw_fold_shape.go(t, List.append(&2, U32, acc, [MO.mo_dim_u32(d)]))

def mxw_fold_shape(ar: O.Arena, u: U32) -> List<&2, U32>:
  mxw_fold_shape.go(mxw_dims(ar, u), Nil{})

# THE MERGE POINT. The shape of ANY node: `mxm_shape` for the six movement ops that
# `uop/fold.bend:1670 symbol=sym_dim.end` defers, and the fold for everything else. Every wrapper's
# identity test goes through here, and it is ONE def rather than six call sites because the six
# would each have to re-derive the op test and each of them is a chance to disagree about which ops
# are movement ops.
#
# the movement half, and it is one self-recursive DEF with a two-scrutinee match. the THREE-DEF
# SHAPE (`go` -> `at` -> `of`, each calling the one below) IS A MUTUAL RECURSION and Bend refuses
# it in every declaration order, with the misleading "a filled definition (an unfilled law is a
# dead claim)" naming the LAST def in the cycle. The working shape is ONE def matching `fuel mv`
# together, which is legal precisely because the `False` arm is a CALL and not a recursion -- so
# `mxw_fold_shape` is NOT evaluated on a movement node, which matters because it runs a whole
# Kahn fold and doing it wastefully on every movement node would cost a fold per wrapper step.
# `mv` is a parameter and not a `match` inside the arm because `mxw_mv(O.Arena.op(...))` is a CALL
# and a call cannot be a scrutinee.
def mxw_shape_of(fuel: Nat, mv: Bool, +ar: O.Arena, +u: U32) -> List<&2, U32>:
  match fuel mv:
    case 0n _: Nil{}
    case _ False{}: mxw_fold_shape(ar, u)
    case 1n+p True{}: mxm_shape(mxm_marg(ar, u), mxw_shape_of(p, mxw_mv(O.Arena.op(ar, O.Arena.src0(ar, u))), ar, O.Arena.src0(ar, u)))

# THE MERGE POINT. The shape of ANY node: `mxm_shape` for the six movement ops that
# `uop/fold.bend:1670 symbol=sym_dim.end` defers, and the fold for everything else. Every wrapper's
# identity test goes through here, and it is ONE def rather than six call sites because
# the six would each have to re-derive the op test and each of them is a chance to
# disagree about which ops are movement ops.
def mxw_dims_of(+ar: O.Arena, +u: U32) -> List<&2, U32>:
  mxw_shape_of(O.Arena.budget(ar), mxw_mv(O.Arena.op(ar, u)), ar, u)

# THE IDENTITY TEST, `return self if ret.shape == self.shape else ret`
# (movement.py:185/:190/:194/:231/:254). It asks for ABSENCE of a difference rather than
# for a particular index, which is the notes' rule: `eq(m, 0)` is satisfied by any
# wrong-but-present answer. `O.eq_u32` is `ops.bend`'s list equality and is used rather
# than a second hand-written walk.
# THE LENGTH AS A `Nat`, for `MO.mo_range`, and it is a separate def because
# `mxm_len_u32` and `List.length` are two conversions and the permute wrapper wants the
# `Nat` one. Naming it once means the two cannot be confused -- a `U32` length passed
# to `MO.mo_range` is a type error rather than a silently different order.
def mxw_len_nat(xs: List<&2, U32>) -> Nat: List.length(&2, U32, xs)

def mxw_same(+ar: O.Arena, +ret: U32, +self: U32) -> Bool:
  O.eq_u32(mxw_dims_of(ar, ret), mxw_dims_of(ar, self))

# --- THE GRAPH INSPECTOR, part two: the numbers and the base ---------------
#
# NODE COUNT, and the fuel is `Arena.budget` (ops.bend:3400) = `next + edges`, which is
# the worklist bound the notes record. A cheaper fuel HANGS rather than answering short
# and `toposort` on a fuel that runs out returns a PARTIAL list -- so a wrong fuel is a
# wrong node count that looks like a plausible number, which is the failure mode a count
# row always has.
def mxw_count(+ar: O.Arena, +u: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.UOp.toposort(O.Arena.budget(ar), ar, u)))

# THE SRC OP SEQUENCE. It is a fold from `List<&2, U32>` to `List<&2, String>` and it
# PREPENDS -- down the list, up the accumulator -- the same direction as `mx_show` and for
# the same reason. Printing the SEQUENCE rather than a set of op names is the whole
# point: `mx_pool_perm`'s M3 swaps two thirds and a set would not see it.
def mxw_srcops.go(+ar: O.Arena, +ss: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}: acc
    case s <> t: mxw_srcops.go(ar, t, List.append(&2, String, acc, [O.Ops.name(O.Arena.op(ar, s))]))

def mxw_srcops(+ar: O.Arena, +ss: List<&2, U32>) -> List<&2, String>:
  mxw_srcops.go(ar, ss, Nil{})

# THE WHOLE SIGNATURE AS ONE STRING: `n=<count> op=<root> nsrc=<n> srcops=<seq>`.
#
# it is one string and not four rows on purpose. Four separate rows let a fixture drop
# one of them, and a PAD built with ONE STACK instead of two has the right root op and
# the right node count, so a gate carrying only those two is green on a wrong graph.
def mxw_sig(+ar: O.Arena, +u: U32) -> String:
  String.concat(["n=", U32.show(mxw_count(ar, u)),
                  " op=", O.Ops.name(O.Arena.op(ar, u)),
                  " nsrc=", U32.show(O.Arena.nsrc(ar, u)),
                  " srcops=", String.join(mxw_srcops(ar, O.Arena.srcs(ar, u)), "|")])

# THE TABLE IS IN `.agents/slop/tables/mixin-movement-1447.md` -- SECTION I1 -- THE SIX CORE WRAPPERS. Python's order is `_broadcast_to`, `expand`,
def mxw_pick(same: Bool, +t: T.Tensor, +made: T.Tensor) -> T.Tensor:
  match same:
    case True{}: t
    case _: made

# --- reshape (movement.py:164-184) -----------------------------------------
# The `-1` inference and BOTH `raise`s are NOT PORTED: `new_shape.count(-1)` is a
# Python-int sentinel over a `Sint` shape and `raise ValueError` has no Bend form, so
# a wrong-size `reshape` here builds a RESHAPE that Python would have refused. The row
# is `mxw_resh_wrong` and it says the port is PERMISSIVE, not that the check is gone.
def mxw_reshape.put(+t: T.Tensor, +n: O.Found) -> T.Tensor:
  T.tn_new(O.Found.ar(n), O.Found.i(n))

def mxw_reshape.of(+t: T.Tensor, +sk: O.Found) -> T.Tensor:
  mxw_reshape.put(t, O.UOp.new(O.Found.ar(sk), O.OpsRESHAPE{},
                              List.append(&2, U32, [T.Tensor.u(t)], [O.Found.i(sk)]), O.ANone{}, O.TNone{}))

def mxw_reshape.go(+t: T.Tensor, +ds: List<&2, U32>) -> T.Tensor:
  mxw_reshape.of(t, mxw_stk(ds, T.Tensor.ar(t), Nil{}))

# THE ARENA IS `made`'s. `mxw_same(T.Tensor.ar(t), ...)` is the same aliasing slip as
# `dbg_made_shape` one function away, and it is MEASURED here: `resh_noop` built a
# RESHAPE where CPython returns `self`, because the identity test read the base's arena
# with the made node's index, the index was past the end, and `mxw_same` compared the
# bottom's shape against the base's and answered False. the rule that actually bites
# IS: read the arena off the node whose INDEX you are about to read, and a node that
# grows another node's arena is the one case where the two differ.
def mxw_reshape(+t: T.Tensor, +ds: List<&2, U32>) -> T.Tensor:
  +made = mxw_reshape.go(t, ds)
  mxw_pick(mxw_same(T.Tensor.ar(made), T.Tensor.u(made), T.Tensor.u(t)), t, made)

# --- permute (movement.py:214-231) ------------------------------------------
# `order_arg = tuple(self._resolve_dim(x) for x in argfix(order, *args))` and the
# `sorted(order_arg) != list(range(self.ndim))` check is NOT PORTED -- the same
# Python-int `sorted` over a `Nat` -- so `mxw_perm_bad` is the row that says a bad
# order is built rather than refused. `return self._mop(Ops.PERMUTE, arg=order_arg) if
# order_arg != tuple(range(self.ndim)) else self`: the identity test here is the arg
# against `range(ndim)`, NOT a shape comparison, and that is why this wrapper needs no
# fold at all.
# AND THE ORDER IS IN `src[1]` -- UPSTREAM's `_mop` (`ops.py:784,790-791`)
# BUILDS THE NODE AS `UOp(op, src=(self,)+UOp.sink(*usrcs).simplify().src)`, AND
# `marg` (`ops.py:772`) READS IT BACK FROM `src[1].as_shape` -- AND THE
# HELPER IS `G.stkN`, WHICH IS THE PORT's `shape_to_shape_arg`
# (`ops.py:108-112`) FOR ANY LENGTH.
def mxw_perm_of(+t: T.Tensor, +n: O.Found) -> T.Tensor:
  T.tn_new(O.Found.ar(n), O.Found.i(n))

def mxw_permute.go(+t: T.Tensor, +ys: List<&2, U32>) -> T.Tensor:
  +sk = G.stkN(T.Tensor.ar(t), ys)
  mxw_perm_of(t, O.UOp.new(O.Found.ar(sk), O.OpsPERMUTE{}, [T.Tensor.u(t), O.Found.i(sk)], O.ANone{}, O.TNone{}))

def mxw_permute(+t: T.Tensor, +ys: List<&2, U32>) -> T.Tensor:
  mxw_pick(O.eq_u32(ys, MO.mo_range(mxw_len_nat(mxw_dims_of(T.Tensor.ar(t), T.Tensor.u(t))))),
           t, mxw_permute.go(t, ys))

# --- pad / shrink (movement.py:186-212) ------------------------------------
# both are the same node shape: `UOp(op, src=(self, STACK_a, STACK_b))`, because
# `_mop`'s `case Ops.PAD | Ops.SHRINK: src_args = list(zip(*arg))` (ops.py:829) is a
# TRANSPOSE into two lists and the node has THREE srcs. The rows that say so are `pad` and
# `shrink` and both print `nsrc=3 srcops=<op>|Ops.STACK|Ops.STACK`.
#
# the two stacks are built in sequence and the second in the first's arena. That is
# `tn_mop.pairs`' rule restated, and it is load-bearing twice over: an index means nothing
# outside its own arena, and the NODE must be interned in the arena that contains the shape
# args -- an arena one node short of them interns the node at an index that arena does not
# have.
def mxw_pairs_new(+ar: O.Arena, +op: O.Op, +t: T.Tensor, +a: O.Found, +b: O.Found) -> O.Found:
  O.UOp.new(ar, op, [T.Tensor.u(t), O.Found.i(a), O.Found.i(b)], O.ANone{}, O.TNone{})

def mxw_pairs_node2(+ar: O.Arena, +t: T.Tensor, +op: O.Op, +a: O.Found, +b: O.Found) -> T.Tensor:
  T.tn_new(O.Found.ar(mxw_pairs_new(ar, op, t, a, b)), O.Found.i(mxw_pairs_new(ar, op, t, a, b)))

def mxw_pairs_node(+t: T.Tensor, +op: O.Op, +a: O.Found, +b: O.Found) -> T.Tensor:
  mxw_pairs_node2(O.Found.ar(b), t, op, a, b)

# --- pad (movement.py:186-190) ----------------------------------------------
# `ret = self._mop(Ops.PAD, tuple((x[0], s+x[0]+x[1]) if x is not None else (0, s)
# for x, s in zip(arg, self.shape)))` and `return self if ret.shape == self.shape else
# ret`. The `(0, s)` DEFAULT for a `None` entry is what `mxw_pad0` tests: padding nothing
# on every axis gives back `self`, and that is a CPython row
# (`pad_0_0_noop nodes=6 op=Ops.RESHAPE`).
def mxw_pad.put(+t: T.Tensor, +op: O.Op, +a: O.Found, +his: List<&2, U32>) -> T.Tensor:
  mxw_pairs_node(t, op, a, mxw_stk(his, O.Found.ar(a), Nil{}))

def mxw_pad.go(+t: T.Tensor, +los: List<&2, U32>, +his: List<&2, U32>) -> T.Tensor:
  +made = mxw_pad.put(t, O.OpsPAD{}, mxw_stk(los, T.Tensor.ar(t), Nil{}), his)
  mxw_pick(Bool.and(mxw_same(T.Tensor.ar(made), T.Tensor.u(made), T.Tensor.u(t)),
                    List.all(&2, U32, U32.is_eq(0), los)), t, made)

def mxw_pad(+t: T.Tensor, +los: List<&2, U32>, +his: List<&2, U32>) -> T.Tensor:
  +made = mxw_pad.go(t, los, his)
  mxw_pick(mxw_same(T.Tensor.ar(made), T.Tensor.u(made), T.Tensor.u(t)), t, made)

# --- shrink (movement.py:192-212) -------------------------------------------
# `ret = self._mop(Ops.SHRINK, arg=[(x[0], x[1]-x[0]) if x is not None else (0, s) for
# x, s in zip(arg, self.shape)])` -- note the SUBTRACTION, so `shrink`'s arg is
# (offset, SIZE) where `pad`'s is (offset, END). That asymmetry is the whole difference
# between the two arms of `_shape` and getting it backwards makes a SHRINK's answer the
# offset instead of the size. `mxm_szs` reads the second element, so the row `shrink` is
# what proves the order.
def mxw_shrink.put(+t: T.Tensor, +op: O.Op, +a: O.Found, +sizes: List<&2, U32>) -> T.Tensor:
  mxw_pairs_node(t, op, a, mxw_stk(sizes, O.Found.ar(a), Nil{}))

def mxw_shrink.go(+t: T.Tensor, +offs: List<&2, U32>, +sizes: List<&2, U32>) -> T.Tensor:
  mxw_shrink.put(t, O.OpsSHRINK{}, mxw_stk(offs, T.Tensor.ar(t), Nil{}), sizes)

def mxw_shrink(+t: T.Tensor, +offs: List<&2, U32>, +sizes: List<&2, U32>) -> T.Tensor:
  +made = mxw_shrink.go(t, offs, sizes)
  mxw_pick(mxw_same(T.Tensor.ar(made), T.Tensor.u(made), T.Tensor.u(t)), t, made)

# --- flip (movement.py:233-267) ---------------------------------------------
# upstream has no `Ops.FLIP` and has not for a week. `900880433` ("remove Ops.flip",
# 2026-10-11) deleted the member and reimplemented `Tensor.flip` as a COMPOSITION --
# `movement.py:253-267` is now `_mop(Ops.PAD, ...)` / `Ops.SHRINK` / `.transpose` and nothing
# `mxw_reshape` and `mxw_permute`, one call per line of the Python, and the graph it builds is
# the graph upstream builds. `mxw_flip_new` and `mxw_flip.put`, which minted `OpsFLIP{}`, are
# gone with the op, and so is the `mxw_any` identity test: a flip of an axis list is not a
# no-op test any more, it is upstream's `if resolve((n:=ret.shape[axis]) <= 1, False): continue`
# PER AXIS.
#
# the argument is the axis list, not a flag vector, and that is the behavioural half of the
# change. The old port took `flip_arg` -- the 0/1 vector `tuple(i in axis_arg for i in
# range(len(self.shape)))` -- because the old upstream fed it to `_mop(Ops.FLIP, arg=flip_arg)`.
# Current upstream LOOPS over `axis_arg`, and the order of that loop is observable: each axis
# appends its own pad/pad/pad/shrink/shrink/shrink chain to the running tensor, so `flip(0, 1)`
# and `flip(1, 0)` are the same nodes in a different sequence. A flag vector is a SET, so it
# cannot say which order the caller asked for. `mxw_flip`'s callers that still pass a flag
# vector (`gates/mx_graph_census.bend`) are reading the OLD contract and are stale by
# construction; they are named rather than silently reinterpreted.
#
# NOT PORTED, each with its reason. `_resolve_dim` (movement.py:249) -- negative-axis
# resolution needs the Python-int/`Sint` comparison the whole file defers, so an axis here is
# the caller's own `U32`. The `dedup` refusal (movement.py:251) -- Bend has no `raise`, and the
# file's own `mxw_reshape`/`mxw_permute` headers already record "PORTABLE, NOT DONE" for the
# same reason, so a repeated axis here flips twice instead of raising. `resolve(...)` -- every
# shape in this file is `List<&2, U32>` and never a `Sint`, so `resolve` is the identity and
# the `else` arm of `m = n if resolve(n >= 2, False) else n+2` is unreachable: the guard above
# it already refused `n <= 1`.
#
# `tail = tuple(s if resolve(s > 0, False) else s+1 for s in x.shape[1:])` -- `x` is the
# TRANSPOSE of line 256, so this is the shape minus the AXIS dim, with an EMPTY dim bumped to 1
# because a 0-length dim has no anti-diagonal to read off.
#
# no `List.reverse` at the end, and that is the third time it had to be removed from this
# SECTION. `List.append(&2, T, acc, [x])` APPENDS AT THE END -- `mxw_fold_shape.go` and
# `mxw_srcops.go` build their lists down the walk with no reversal and print them in order, and
# `dbg_made_shape`'s own history is the record of what happens when a direction is wrong. So a
# walk that appends is already in order and a trailing `List.reverse` TURNS IT UPSIDE DOWN.
# MEASURED: with the reversal in, `mxf_order(4n, 0)` answered `[3,2,1,0]` and `mxf_order(4n, 1)`
# answered `[3,2,0,1]`; `mxf_tail` inverted a non-uniform shape the same way. The port builds
# wrong permutations that STILL LOOK like permutations, which is the "right length, wrong values"
# hole this file's own `mxw_stk` header records. `mxf_order`'s reversal was invisible in all six
# flip rows until the row carried the ORDER rather than only the op: `Ops.PERMUTEx1` cannot tell
# `[1,0,2,3]` from `[3,2,0,1]`, so `flip_1` read AGREE with a wrong permutation on both sides of
# that middle permute.
def mxf_tail.go(+xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case h <> t: mxf_tail.go(t, List.append(&2, U32, acc, [mx_smax1(h)]))

def mxf_tail(+xs: List<&2, U32>) -> List<&2, U32>: mxf_tail.go(xs, Nil{})

# `zeros(k)` -- the `lo` of every PAD and the offsets of every SHRINK except the one that
# moves (`m-1`, `m-n`). Named once because five of the eleven `_mop` calls need it and the
# alternative is five inline walks. IT RECURSES ON `MO.mo_range(n)` AND NOT ON A COUNTER,
# because MEASURED on this checker: Bend accepts a self-call that shrinks a LIST TAIL and
# refuses both `U32.sub(k, 1)` and `Nat.sub(rem, 1n)` on a scalar parameter ("expected a
# decreasing self-call"). A counter would be one allocation cheaper and it does not compile.
def mxf_zeros.go(+xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case h <> t: mxf_zeros.go(t, List.append(&2, U32, acc, [0]))

def mxf_zeros(n: Nat) -> List<&2, U32>: mxf_zeros.go(MO.mo_range(n), Nil{})

# `order = list(range(self.ndim)); order[dim0], order[dim1] = order[dim1], order[dim0]` --
# `transpose`'s own two lines (movement.py:356-358), with `dim0=0` and `dim1=axis`. It is a
# function of the RANK and the AXIS alone, so this walks a counter and never reads the list it
# is permuting -- which is what lets the SAME def serve `transpose(0, 1)` on the (n, n, *tail)
# of the middle step, where the list it would otherwise read is a shape and not a range.
# the three-way match is the python's two-line swap: `zero` writes the head, `at` writes the
# axis, and the arm that is neither keeps `h`. The two Bools are PARAMETERS because Bend
# refuses a computed scrutinee -- `match U32.is_eq(h, axis):` is an error, "give it its own
# def" -- and a parameter is this file's own answer to that, the same one `mxw_any.go` uses.
# The walk is over `MO.mo_range(n)` for the reason `mxf_zeros.go` gives.
def mxf_order.put(h: U32, +axis: U32, zero: Bool, at: Bool, acc: List<&2, U32>) -> List<&2, U32>:
  match zero at:
    case True{} _ : List.append(&2, U32, acc, [axis])
    case _ True{}: List.append(&2, U32, acc, [0])
    case _ False{}: List.append(&2, U32, acc, [h])

def mxf_order.go(+xs: List<&2, U32>, +axis: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case h <> t: mxf_order.go(t, axis, mxf_order.put(h, axis, U32.is_zero(h), U32.is_eq(h, axis), acc))

def mxf_order(n: Nat, +axis: U32) -> List<&2, U32>: mxf_order.go(MO.mo_range(n), axis, Nil{})

# ONE AXIS. `movement.py:253-267`, in Python's order and with Python's shapes:
#   x = ret.transpose(0, axis)                       -> p1..p2
#   x = x._mop(Ops.PAD, ((0, m),)+tail_pad).reshape(m, 1, *tail)
#   x = x._mop(Ops.PAD, ((0, m), (0, m-1))+tail_pad).reshape(m*(m-1), *tail)
#   x = x._mop(Ops.PAD, ((m-1, m*m),)+tail_pad).reshape(m, m, *tail).transpose(0, 1).reshape(m*m, *tail)
#   x = x._mop(Ops.SHRINK, ((m-1, m*(m-1)),)+tail_pad).reshape(m, m-1, *tail)
#   x = x.shrink((None, (0, 1))+bounds).reshape(m, *tail)
#   ret = x.shrink(((m-n, m),)+crop).transpose(0, axis)
# A `None` in a PAD/SHRINK arg is `(0, s)` in each (movement.py:189/:194), so `bounds` -- the
# all-`None` tail of the fifth line -- is an all-zero offset list against `mxf_tail`, and the
# `crop` of the last line is `(0, x.shape[j+1])` over the TRANSPOSED ORIGINAL's tail, which is
# the UNMODIFIED drop: `tail` bumps an empty dim to 1 and `crop` does not.
# `crop` is `sh` minus the `axis` element, not `sh[1:]`, and the difference is the whole bug.
# `x = ret.transpose(0, axis)` (movement.py:256) is `permute` by `ord0`, so `x.shape[1:]` is
# `ord0`'s tail read through `sh` -- `mxm_pick_all(sh, ord0)` then `List.drop(.., 1n)`. Reading
# `sh[1:]` instead drops dim 0 and KEEPS dim `axis`, so the two lists agree iff
# `shape[0] == shape[axis]`. MEASURED, `mxw_base()` = (1,4,8,8): `flip([0])` reads `1,4,8,8`
# (right) and `flip([1])`,`flip([2])`,`flip([3])` read `4,4,8,8`, `8,4,8,8`, `8,4,8,8` against
# CPython's `1,4,8,8` for all three. On `gates/groupflip.bend`'s (4,4,4,4) base every axis has
# `shape[0] == shape[axis]`, so the gate's eleven rows agreed on a substitution that is the
# identity there -- a green on a base that cannot distinguish the axis.
#
# `_mop` (ops.py:772-787) elides a PAD whose shape is unchanged when every BEGIN is zero,
# so `mxw_pad.go` carries that test too. `mxw_pad` (Tensor.pad) is the narrower wrapper
# that elides on shape alone.
#
# the first four calls are `_mop`, which elides on unchanged shape AND all-zero begins; the
# two `shrink` calls go through the wrapper, whose test is upstream's `Tensor.shrink`.
#
# and every `_mop` ARG list has the length of the node it is applied to, which is not always
# `nd`. `tail_pad` is `(0, s) for s in tail` -- `nd-1` entries -- so the three PAD/SHRINK args
# that carry a leading pair are `nd` long (`(0,m)`/`(m-1, m*m)`/`(m-n, m)` plus `tail_pad` or
# `crop`) and the two that carry TWO leading pairs, or one pair plus the `None` tail
# `bounds`, are `nd+1`. Three lists, named for what they pad: `z` is `nd`, `z1` is `nd+1`,
# `zp` is `nd-1`.
def mxf_compose(+ret: T.Tensor, +sh: List<&2, U32>, +axis: U32, +n: U32) -> T.Tensor:
  +rank = mxw_len_nat(sh)
  +z = mxf_zeros(rank)
  +z1 = mxf_zeros(Nat.add(rank, 1n))
  +zp = mxf_zeros(Nat.sub(rank, 1n))
  +ord0 = mxf_order(rank, axis)
  +crop = List.drop(&2, U32, mxm_pick_all(sh, ord0), 1n)
  +tail = mxf_tail(crop)
  +n1 = U32.sub(n, 1)
  +nn = U32.mul(n, n)
  +nn1 = U32.mul(n, n1)
  +p1 = mxw_pad.go(mxw_permute(ret, ord0), z, List.append(&2, U32, [n], tail))
  +p2 = mxw_reshape(p1, List.append(&2, U32, [n, 1], tail))
  +p3 = mxw_pad.go(p2, z1, List.append(&2, U32, [n, n1], tail))
  +p4 = mxw_reshape(p3, List.append(&2, U32, [nn1], tail))
  +p5 = mxw_pad.go(p4, List.append(&2, U32, [n1], zp), List.append(&2, U32, [nn], tail))
  +p6 = mxw_reshape(p5, List.append(&2, U32, [n, n], tail))
  +p7 = mxw_permute(p6, mxf_order(Nat.add(rank, 1n), 1))
  +p8 = mxw_reshape(p7, List.append(&2, U32, [nn], tail))
  +s1 = mxw_shrink.go(p8, List.append(&2, U32, [n1], zp), List.append(&2, U32, [nn1], tail))
  +s2 = mxw_reshape(s1, List.append(&2, U32, [n, n1], tail))
  +s3 = mxw_shrink(s2, z1, List.append(&2, U32, [n, 1], tail))
  +s4 = mxw_reshape(s3, List.append(&2, U32, [n], tail))
  +s5 = mxw_shrink(s4, List.append(&2, U32, [0], zp), List.append(&2, U32, [n], crop))
  mxw_permute(s5, ord0)

def mxf_axis.at(+ret: T.Tensor, small: Bool, +sh: List<&2, U32>, +axis: U32, +n: U32) -> T.Tensor:
  match small:
    case True{}: ret
    case False{}: mxf_compose(ret, sh, axis, n)

def mxf_axis(+ret: T.Tensor, +axis: U32) -> T.Tensor:
  +sh = mxw_dims_of(T.Tensor.ar(ret), T.Tensor.u(ret))
  +n = mxm_pick(sh, axis)
  mxf_axis.at(ret, U32.is_lt(n, 2), sh, axis, n)

def mxf_flip.go(+axes: List<&2, U32>, +ret: T.Tensor) -> T.Tensor:
  match axes:
    case Nil{}: ret
    case a <> rest: mxf_flip.go(rest, mxf_axis(ret, a))

def mxw_flip(+t: T.Tensor, +axes: List<&2, U32>) -> T.Tensor: mxf_flip.go(axes, t)

# THE BASE TENSOR: `Tensor.empty(1, 4, 8, 8)`, which CPython builds as
# `RESHAPE(BUFFER, STACK(4x CONST))` -- `mxm-oracle.py` prints
# `base op=Ops.RESHAPE nsrc=2 srcops=Ops.ALLOC,Ops.STACK` for the ALLOC case and this
# file's BUFFER is the same shape of graph. A BUFFER ALONE would be UNUSABLE here,
# because `fold.shape` does not answer a BUFFER and every wrapper's identity test needs
# the source's shape.
def mxw_base.of(+b: T.Tensor, a: U32, c: U32, d: U32, e: U32) -> T.Tensor:
  mxw_reshape.of(b, G.stk4(T.Tensor.ar(b), a, c, d, e))

def mxw_base() -> T.Tensor:
  mxw_base.of(mxw_buf(O.Arena.empty(), 0, 256), 1, 4, 8, 8)

# section I2 -- the gate rows for the write half. Every row is `mxw_sig` (Section i):
# node count, root op, src count, src OP SEQUENCE, in one string, so no row can drop
# one of the four. The expectations are CPython's, from `mxm-oracle.py`.
#
# THE `+t = mxw_base()` SHARED LET appears in every row and it is the arena rule made
# visible: `mxw_base()` builds a BUFFER AND A RESHAPE, so the base is a 2-node graph and
# every wrapper's node count is the BASE'S COUNT PLUS THE WRAPPER'S. An index means
# nothing outside its own arena, so a row that rebuilt the base per call would intern
# each node at index 0 and print a graph with no movement op in it.

# `_broadcast_to` -- `self._broadcast_to(new_shape)`, i.e. `Tensor.expand`
# (movement.py:149-162) for a CONCRETE target.
#
# the source's shape is read off the tensor (`mxw_dims_of`), which is the declared
# shape of a movement node and the fold's answer for anything else. The source is
# a RESHAPE at every caller, so the read is the marg and costs no fold.
#
# `base` IS `len(new_shape) - len(self.shape)` AND IT IS NOT NEGATIVE at any
# caller: `expand` onto a narrower shape is CPython's `ValueError`
# (movement.py:131) and nothing here asks for it. IT IS KEPT AS A LIST BECAUSE A
# `U32` is consumed once and it is needed four times.
# THE DANCE LIVES IN `mixin/bcast.bend` AND THIS IS ITS TENSOR-LEVEL CALLER. It used to be the
# only copy -- the walk, the three mints and the permute state, all here -- and `gradient.bend`
# needed the same dance and could not import this file (`movement -> tensor -> gradient`), so
# it grew a second, WRONG one (one EXPAND carrying the full target: rank `len(dst)+len(src)`,
# measured 6 and 12, nodes CPython never mints). THE SHAPE READ STAYS `mxw_dims_of`, because a
# movement node's declared shape is not the fold's answer for it; the walk itself is shared.
def mxw_bcast(+t: T.Tensor, +dst: List<&2, U32>) -> T.Tensor:
  +f = BC.bcast.of(T.Tensor.ar(t), T.Tensor.u(t), mxw_dims_of(T.Tensor.ar(t), T.Tensor.u(t)), dst)
  T.tn_new(O.Found.ar(f), O.Found.i(f))
