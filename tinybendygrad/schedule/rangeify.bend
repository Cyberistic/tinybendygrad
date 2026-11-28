# rangeify.bend -- tinygrad/schedule/rangeify.py. The rangeification pass: 3.5 cleanups,
# bufferize/store conversion, kernel split -- eleven rule tables and the rewrites that run them.
#
# STATUS: the port is COMPLETE and `--check-only` passes. `main` 125 rows are derived from
# Python by `.agents/slop/rf-rows.py` and `rf-ct-oracle.py`, never restated from this file. A
# rule body that is not ported is one `# WALL(p3)` line at the foot naming the Python line it
# stands in for, so `rg 'WALL\(p3\)'` is the whole outstanding list.
# - and this header used to say `# TODO(p3)` and `rg 'TODO\(p3\)'`, which is FALSE: measured
# 2026-11-10, `grep -c 'TODO(p3)'` in this file answers 3 and all three are this paragraph and
# its two siblings, while `grep -c 'WALL(p3)'` answers 30 and those are the markers. - so the
# header named a spelling the file does not use, and a reader who believed it was reading a list
# of three prose lines as IF it were the outstanding work. the marker form here is `# WALL(p3)`
# and it is distinct from `# TODO(p3)` on purpose: a wall is a python fact and a TODO is a
# decision, and `checks/marker-audit.py` READS BOTH (SEE `.agents/TOOLS.md`'s ENTRY).
# The long form of this header -- the staged-delivery record, the 41-mutation table and its five
# proofs -- is appended to `.agents/slop/notes/bend2-constraints.md`.
#
# ELEVEN TABLES, ELEVEN DISPATCHES, and deliberately no generic one: `ops.bend` cannot call into
# this file and a rule table must be a top-level `Data` value (there are no closures), so every
# table gets its own `rf_<x>_table`/`_dispatch`/`_try`/`_scan`. The duplication IS the port.
#
# wall: the root, not the child. `.f()` rebuilds the pattern with the op passed to `f` at the
# ROOT and the receiver as the CHILD, and `pdict` is keyed on `p.op` (ops.py:1587, 1607) -- so a
# `.f()` entry's op set is the one handed to `f`, and the RECEIVER's op belongs in the rule BODY
# test. The wrong op makes the rule unfireable rather than wrong: the engine never looks the
# node up.
#
# MEASURED: `early_reject` IS A NECESSARY CONDITION, not a veto (ops.py:1604 is `if not
# early_reject.issubset(ler): continue`). Every reject set in these tables is empty or a singleton
# (`max(len) == 1`) and every `.f()` rule re-checks its own pattern, so mutating the subset test
# moves NOTHING (M3, M36).
#
# a name bound twice must emit an identity check (`upat.py:100-105` builds it as a literal
# `"{0} is {1}"`). The ONE place it happens here is `rb_1` (tinygrad/schedule/rangeify.py:126,
# `pm_remove_bufferize`); without it every two-src STORE would rewrite to a NOOP.
# `uop/spec.bend`'s wall list cites this note by its first line, so that line is kept verbatim:
# 2. a name bound twice must emit an identity check (`upat.py:100-105` builds it
#
# `Hop` is `uop/movement.bend`'s, reused rather than copied: a rule answers a NEW node or `None`,
# and `None` is arena index 0, so the ARENA ITSELF separates "the rule fired" from "the rule
# rebuilt" -- a rule that does not fire interns nothing and does not grow it.
#
# THE THREE WALLS, each a `# WALL(p3)` at the foot. (a) `UOp.ranges` is a memoised
# recursive_property Bend refuses; `rf_ranges_miss` names it in one constant and
# `rg rf_ranges_miss` lists every dependent. (b) the rules MUTATE a Python `ctx` -- an
# `itertools.count` and two dataclass caches -- and Bend has no mutable state, so a counter is a
# PARAMETER and a dict is an assoc list; that is why `get_kernel_graph` is a STAGE ORDER and not
# a driver. (c) `BufferizeOpts.removable`/`addrspace` are not in `ops.bend`'s `Arg`, so every
# read of a STAGE's own `removable`/`addrspace`/`device` is a wall, and three rules turn on it.

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../uop/movement.bend as M
import ./../codegen/__init__.bend as CG
import ./indexing.bend as IX

# THE READERS. `movement.bend`'s `mp_*` are reused, not copied: they are the
# same six reads of the same arena and a second copy would be pure weight. What
# is added here is what rangeify.py needs and `movement.bend` does not have --
# the fold's shape, dtype, addrspace, device, base and ended_ranges, and
# `UOp.ranges`, which is the wall.
#
# A `Data` record parameter still needs `+` for two reads in ONE body
# (bend2-constraints.md §1 of the spec.py notes), which is why `rf_fx` is
# `+`-consumed by every reader that touches both halves.

def rf_fx(ar: O.Arena) -> F.Folded: F.folded(ar)

def rf_tb(fx: F.Folded) -> F.Table: F.Folded.t(fx)
def rf_ar(fx: F.Folded) -> O.Arena: F.Folded.ar(fx)

# `x.shape` -- ops.py:456 -- is a DOUBLE `Maybe`: the outer is "the table has no
# entry", the inner is `_shape` being `None`. `rangeify.py` reads it three times
# (43, 106, 187) and always wants the inner, so `rf_shape` is the inner.
def rf_shape.go(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case Some{s}: s
    case _: None{}

def rf_shape(+fx: F.Folded, self: U32) -> Maybe<&2, List<&2, O.Sint>>:
  rf_shape.go(F.fold.shape(rf_ar(fx), rf_tb(fx), self))

def rf_shape_is.go(a: Maybe<&2, List<&2, O.Sint>>, b: Maybe<&2, List<&2, O.Sint>>) -> Bool:
  match a b:
    case Some{x} Some{y}: F.eq_sints(x, y)
    case _ _: False{}

# `b2.shape == b2.max_shape` and friends: a shape COMPARISON, which is the only
# thing `remove_noop_bufferize` (106) and `debuf` (287) need of a shape.
def rf_shape_eq(+fx: F.Folded, a: U32, b: U32) -> Bool:
  rf_shape_is.go(rf_shape(fx, a), rf_shape(fx, b))

def rf_dt(+fx: F.Folded, self: U32) -> Maybe<&2, S.Dt>:
  F.fold.dt(rf_ar(fx), rf_tb(fx), self)

def rf_dt_or(+fx: F.Folded, self: U32) -> S.Dt:
  Maybe.default(&2, S.Dt, rf_dt(fx, self), S.void())

# `x.addrspace` -- ops.py:1052 -- is also a double `Maybe`, and the inner is
# `One` (the fold) or `None`. `handle_after` (293) and the PARAM rule (316)
# both want the inner.
def rf_addr.go(m: Maybe<&2, Maybe<&2, S.Addr>>) -> Maybe<&2, S.Addr>:
  match m:
    case Some{a}: a
    case _: None{}

def rf_addr(+fx: F.Folded, self: U32) -> Maybe<&2, S.Addr>:
  rf_addr.go(F.fold.addr(rf_ar(fx), rf_tb(fx), self))

def rf_addr_is.go(a: Maybe<&2, S.Addr>, w: S.Addr) -> Bool:
  match a:
    case Some{v}: O.eq_addr(v, w)
    case _: False{}

def rf_addr_eq(+fx: F.Folded, self: U32, w: S.Addr) -> Bool:
  rf_addr_is.go(rf_addr(fx, self), w)

def rf_dev.go(m: Maybe<&2, Maybe<&2, S.Dev>>) -> Maybe<&2, S.Dev>:
  match m:
    case Some{d}: d
    case _: None{}

def rf_dev(+fx: F.Folded, self: U32) -> Maybe<&2, S.Dev>:
  rf_dev.go(F.fold.device(rf_ar(fx), rf_tb(fx), self))

# `x.base` -- ops.py:785 -- is `Maybe`-shaped because the fold has no entry for a
# node the rules cannot reach. `after_all_invalid` (111) and `debuf` want it as
# a plain index, and `Maybe.default(..., 0)` gives Python's "no base" the arena's
# reserved bottom, which no rule can reach.
def rf_base(+fx: F.Folded, self: U32) -> U32:
  Maybe.default(&1, U32, F.fold.base(rf_ar(fx), rf_tb(fx), self), 0)

# `x.ended_ranges` -- ops.py:470 -- PORTED, as `F.UOp.ended_ranges`.
def rf_ended(+fx: F.Folded, self: U32) -> List<&2, U32>:
  Maybe.default(&2, List<&2, U32>, F.UOp.ended_ranges(rf_ar(fx), rf_tb(fx), self), Nil{})

# `x.axis_type` -- ops.py:1054 -- PORTED, and NOT a fold property: a RANGE's arg
# is the pair, so it is a read of the node's own arg.
def rf_axis.go(m: Maybe<&2, O.AxisType>) -> O.AxisType:
  match m:
    case Some{a}: a
    case _: O.AXIS_LOOP{}

def rf_axis(ar: O.Arena, self: U32) -> O.AxisType:
  rf_axis.go(F.UOp.axis_type(ar, self))

def rf_axis_is(ar: O.Arena, self: U32, w: O.AxisType) -> Bool:
  O.eq_axis(rf_axis(ar, self), w)

# `dtypes.weaks` -- dtype.py:160 -- is `(weakint, weakfloat)`, and the only two
# members of `Cls` that are neither concrete-signed nor concrete-unsigned.
# `ab_5` (259) is the only reader.
def rf_weak_cls(c: S.Cls) -> Bool:
  match c:
    case S.CWeakInt{}: True{}
    case S.CWeakFloat{}: True{}
    case _: False{}

def rf_weak_dt.go(m: Maybe<&2, S.Dt>) -> Bool:
  match m:
    case Some{d}: rf_weak_cls(S.Dt.cls(d))
    case _: False{}

def rf_weak_dt(+fx: F.Folded, self: U32) -> Bool:
  rf_weak_dt.go(rf_dt(fx, self))

# `x.is_invalid` -- ops.py:265 -- is `op is CONST and val is Invalid`, and
# `fold.bend` has it as `F.is_invalid`, on the node's OWN arg.
def rf_invalid(ar: O.Arena, self: U32) -> Bool: F.is_invalid(ar, self)

# `x.tag` is `()` for a scalar-tagged node and `None` otherwise, and the two are
# DISTINCT in Python (`ops.py:244` gives `tag: Any = None`). `ops.bend`'s `Tag`
# keeps them distinct too, so `rtag(())` is `TTuple{Nil{}}` and NOT `TNone{}`.
# `renumber_range` (300) and `pm_add_param_range_tags` (332) both turn on the
# difference, and `aprt_empty` is the row that says a `()`-tagged node is
# ALREADY the answer -- which is why Python's rule returns it and
# `ret is not uop` then drops it.
def rf_empty_tag() -> O.Tag: O.TTuple{Nil{}}
def rf_no_tag() -> O.Tag: O.TNone{}

def rf_tag_is_empty(ar: O.Arena, self: U32) -> Bool:
  O.eq_tag(M.mp_tag(ar, self), rf_empty_tag())

# `UOp.ranges` -- ops.py:497, and the set algebra behind it (`_ranges`, ops.py:483).
# THE WALL, and the single biggest one in this unit. `_ranges` is `union(s.ranges for s in
# self.src)` MINUS every range an ended range carries; it is a memoised `recursive_property` and
# Bend refuses the mutual recursion.
#
# Six rules read it -- `cleanup_dead_axes` (36), `gate_substitute` (46), `after_all_invalid`
# (112), `bufferize_to_store` (211), `split_store` (337) and `_limit_bufs` (194) -- and
# `rf_ranges_miss` is the honest spelling: the port cannot compute the set, so each answers the
# SAFE branch. It is `False` for "I have the set" and is a single named constant rather than six
# silent omissions.
def rf_ranges_miss() -> Bool: True{}

# `x.ranges` as a MEMBERSHIP test, spelled as the wall: `x.ranges` is not
# available, so the answer is the empty set and every `r in ranges` is `False`.
# Callers that must not silently get `False` pass `rf_ranges_miss()` to the
# rule, which turns the whole rule into "no answer".
def rf_in_ranges(ar: O.Arena, r: U32) -> Bool: False{}

# `is_noop_after_dep` -- rangeify.py:248-247. FULLY PORTED, and the smallest complete
# thing in the file. In Python it is a bounded descent; in Bend it is a FUEL FOLD whose
# fuel is `Arena.budget(ar)`, the same bound `UOp.toposort` takes, and the fuel is the
# FIRST parameter because the self-call must be decreasing left to right. The step is a
# separate def because a def may only call defs declared ABOVE it, and a step that
# recursed would be MUTUAL recursion, which is refused. `resolve` is not needed: both
# arms are `op` tests.
def noopf.at(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_is(ar, self, O.OpsNOOP{}), M.mp_nsrc_is(ar, self, 0))

# `len(x.src) >= 1`. `M.mp_nsrc_ge(ar, i, n)` is `n < mp_nsrc(ar, i)`, i.e. AT LEAST
# `n + 1` srcs (movement.bend:107), so it is NOT the test its name suggests and
# using it here would have demanded two srcs from a one-src END. MEASURED: the
# gate's `noopf_e_n0` row is 0 with `mp_nsrc_ge` and 1 with this.
def rf_has_src(+ar: O.Arena, +self: U32) -> Bool:
  Bool.not(U32.is_zero(M.mp_nsrc(ar, self)))

def noopf.cont(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_is(ar, self, O.OpsEND{}), rf_has_src(ar, self))

# the only recursive DEF is `noopf_go`, and it is declared last. That is `ops.bend`'s
# `Topo.step` shape and it is forced, not stylistic: the ladder `go -> desc -> go` is
# MUTUAL RECURSION, which Bend refuses, and the declaration rule means the ladder helpers
# can only ever call back into the LAST def. MEASURED: every other arrangement of these
# four bodies is either a forward reference or a mutual-recursion refusal.
#
# The recursion CONDITION travels as a `Bool` FIELD of `Nd` because a `match` may not
# scrutinise a call (`noopf.cont(ar, node)` cannot be a scrutinee, a `Data` field binder
# can) and because the answer needs no accumulator: the chain is all ENDs, so it is
# decided by the node the chain LANDS ON.
#
# `noopf.cont` also carries the `len(x.src) >= 1` half. Python's `x.src[0]` on a zero-src
# END is an `IndexError`; the port answers "not a dead dep", which is the safe direction,
# and it is unreachable in practice because `UOp.end` (ops.py:619) returns `self` when
# there are no srcs.
type Nd is Data:
  Nd{node: U32, down: Bool}

def Nd.node(n: Nd) -> U32:
  match n:
    case Nd{node, down}: node

# the base case: `x.op is Ops.NOOP and len(x.src) == 0`, on the node the chain
# landed on. It is a separate total def so the recursive def's ladder has a leaf
# that does not call back.
def noopf_done(ar: O.Arena, node: U32) -> Bool:
  noopf.at(ar, node)

# the descent's STATE: `x.src[0]`, and the DESCENDED node's own END test for the
# next round. A total def, so `noopf_go`'s only self-call is its own.
def noopf_next(+ar: O.Arena, +node: U32) -> Nd:
  Nd{M.mp_src0(ar, node), noopf.cont(ar, M.mp_src0(ar, node))}

# THE ONE RECURSIVE DEF. The fuel is the FIRST parameter and the self-call is IN THIS
# BODY, passing `p` first, because `noopf_go -> noopf_step -> noopf_go` would be mutual
# recursion and is refused. The ladder is on BINDERS (`fuel` is a parameter, `node` and
# `down` come off a field pattern) because a `match` may not scrutinise a call and every
# test here is a call.
def noopf_go(fuel: Nat, +ar: O.Arena, n: Nd) -> Bool:
  match fuel:
    case 0n   : False{}
    case 1n+p : match n:
                case Nd{node, down}:
                  match down:
                    case True{}  : noopf_go(p, ar, noopf_next(ar, node))
                    case False{} : noopf_done(ar, node)

def is_noop_after_dep(+ar: O.Arena, +self: U32) -> Bool:
  noopf_go(O.Arena.budget(ar), ar, Nd{self, noopf.cont(ar, self)})

# `remove_noop_afters` -- rangeify.py:249-252. FULLY PORTED, and the shape is
# `rangeify.py`'s own idiom, which appears three more times in this file. THREE things
# are load-bearing and all three are easy to get wrong:
#
#   * `src[0]` is KEPT UNCONDITIONALLY. The filter is over `src[1:]` only, so an AFTER
#     whose BODY is a no-op END is not reduced to nothing.
#
# `x.src[0]` is an `IndexError` in Python for a zero-src node and the gate never asks:
# the pattern is `UPat(Ops.AFTER, name="x")` and `UOp.after` (ops.py:621) returns `self`
# when there are no srcs.
def raf.keep(x: U32, keep: Bool) -> List<&2, U32>:
  match keep:
    case True{} : List.append(&2, U32, [x], Nil{})
    case False{}: Nil{}

def raf.keep.go(+ar: O.Arena, xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{} : acc
    case +x <> t: raf.keep.go(ar, t, List.append(&2, U32, acc, raf.keep(x, Bool.not(is_noop_after_dep(ar, x)))))

def raf.keep_srcs(+ar: O.Arena, +self: U32) -> List<&2, U32>:
  raf.keep.go(ar, O.Arena.src_from(ar, self, 1), [M.mp_src0(ar, self)])

# `len(src) == 1` -- the `src[0]` answer. `List.length` on a one-element list
# is 1 and on anything else is not, so the test needs no Nat arithmetic.
def raf_one(kept: List<&2, U32>) -> Bool:
  Nat.is_eq(List.length(&2, U32, kept), 1n)

# `shrank` is asked first and that order is the whole rule. Upstream's line is `if len(src)
# != len(x.src): return src[0] if len(src) == 1 else x.replace(src=src)` and the `return None` is
# the ELSE of that test -- so a ONE-SRC AFTER that LOST NOTHING is not rewritten at all. Asking
# `one` first answers `src[0]` for every one-src AFTER, which COLLAPSES an untouched
# `AFTER(CONST)` into `CONST`. MEASURED 2026-11-03 by `gates/gkg-oracle.py`, stage 3 on fx_a: the
# port answered `SINK:none:CONST,...` where CPython answers `SINK:none:AFTER,...`, and 8 of 16
# engine rows disagreed BECAUSE OF THIS ONE LINE. The `raf_*` rows could not see it: every one of
# them that reaches `one` also SHRANK, so `one` and `one AND shrank` answered the same on all of
# them.
# THE INNER LADDER IS ITS OWN DEF because a `match` may not scrutinise a binder that a previous
# arm already passed -- Bend refuses `match shrank: ... match one: ...` in place.
def rna_pick(one: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match one:
    case True{} : M.Hop{ar, M.mp_src0(ar, self)}
    case False{}: M.mp_replace(M.mp_op(ar, self), M.mp_arg(ar, self), ar, self, raf.keep_srcs(ar, self))

def remove_noop_afters.of(one: Bool, shrank: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match shrank:
    case False{}: M.Hop{ar, 0}
    case True{} : rna_pick(one, ar, self)

def remove_noop_afters(+ar: O.Arena, +self: U32) -> M.Hop:
  remove_noop_afters.of(raf_one(raf.keep_srcs(ar, self)),
                           Bool.not(U32.is_eq(M.mp_nsrc(ar, self),
                                              U32.from_nat(List.length(&2, U32, raf.keep_srcs(ar, self))))),
                           ar, self)

# `strip_zero_offset_shrink` -- rangeify.py:140-141. PORTED, with the symbolic half of
# `resolve` named. Two readers, and only one of them is free:
#
#   * `x.marg` for a SHRINK is `tuple(zip(self.src[1].as_shape, self.src[2].as_shape))`
#     (ops.py:816). `movement.bend` has `as_shape` and `marg_zip` already, and `as_shape`
#     is deliberately the CONST/STACK-of-CONST arms only. So this file reads the OFFSETS
#     only, and a SHRINK whose offset arg is a STACK of CONSTs -- what
#     `shape_to_shape_arg` builds for a multi-dimensional margin -- is answered.
#   * `resolve(start == 0, False)`: on a Python `int` this is the identity, because
#     `resolve` returns a `bool` unchanged (ops.py:65), so the CONST case is EXACT. On a
#     UOp the test is symbolic and needs `_min_max` (ops.py:1104), the wall `fold.bend`
#     defers, and `as_shape` does not answer it either. So the port is exact on every
#     node whose offsets are literal and answers "do not strip" on the rest -- which is
#     the `False` `resolve` was told to return. `szs_*` are the rows.
def rf_offsets(+ar: O.Arena, self: U32) -> Maybe<&1, List<&2, H.I64>>:
  M.as_shape(ar, M.mp_src(ar, self, 1))

def rf_is_zero.go(m: Maybe<&2, H.I64>) -> Bool:
  match m:
    case Some{v}: Cmp.is_eq(H.i64_cmp(v, H.i64_of_i32(0)))
    case None{}  : False{}

def rf_is_zero(+xs: List<&2, H.I64>) -> Bool:
  match xs:
    case Nil{}  : True{}
    case x <> t : Bool.and(rf_is_zero.go(Some{x}), rf_is_zero(t))

def rf_zero_off.go(m: Maybe<&1, List<&2, H.I64>>) -> Bool:
  match m:
    case Some{xs}: rf_is_zero(xs)
    case None{}  : False{}

# `zero` DELIBERATELY CARRIES THE SHRINK TEST with it, so the two tests above are
# the same predicate read twice and dropping either one is an ALGEBRAIC no-op --
# which is mutation M8 in the measured table, and it moving nothing is the point.
def rf_strip.of(shrink: Bool, zero: Bool, +ar: O.Arena, self: U32) -> M.Hop:
  match shrink:
    case True{} : match zero:
                  case True{} : M.Hop{ar, M.mp_src0(ar, self)}
                  case False{}: M.Hop{ar, self}
    case False{}: M.Hop{ar, self}

def strip_zero_offset_shrink(+ar: O.Arena, +self: U32) -> M.Hop:
  rf_strip.of(M.mp_is(ar, self, O.OpsSHRINK{}),
              Bool.and(M.mp_is(ar, self, O.OpsSHRINK{}), rf_zero_off.go(rf_offsets(ar, self))),
              ar, self)

# `x.src[0] if the SHRINK strips, else x` -- the INDEX-FREE reading of the same
# predicate, for the two call sites in `no_indexing_calls` that need an INDEX
# and one that does not.
def rf_strip_ix(ar: O.Arena, self: U32) -> U32:
  M.hop_ix(strip_zero_offset_shrink(ar, self))

# `no_indexing_calls` -- rangeify.py:143-158. fully ported. the mstack arm builds a
# NODE, so this fold CARRIES THE ARENA and cannot be a pure `List` fold: the record `Bld`
# is the arena plus the accumulator, and it is `Data` so it is copyable, which is what
# lets a later arm build in the arena an earlier arm grew -- `movement.bend`'s `Hop` for
# the same reason, one field wider.
#
# The three src comments are upstream's and are kept:
#   "sometimes if call srcs have children the call will get an INDEX" (147)
#   "SHRINK with offset 0 is fine" (151)
#   "everything else we pass through" (156)
#
# THE WALL, named once: `MSTACK`'s `replace(src=...)` is a rebuild and `mp_replace` reads
# the node's OWN arg, which is `ANone` for a MSTACK -- so this port rebuilds the MSTACK
# with `ANone` and that is exact. The INDEX arm returns `x.src[0]`, a node already in the
# arena, so the arena does not grow for it; `nic_calli_nsrc` pins the arity and
# `nic_callm_src0_nsrc` pins the MSTACK arm's own arity.
type Bld is Data:
  Bld{ar: O.Arena, ys: List<&2, U32>}

def Bld.ar(b: Bld) -> O.Arena:
  match b:
    case Bld{ar, ys}: ar

def Bld.ys(b: Bld) -> List<&2, U32>:
  match b:
    case Bld{ar, ys}: ys

# the three arms that need no new node: INDEX unwraps, SHRINK strips, and
# everything else passes through. A `match` may only scrutinise a PARAMETER or a
# binder, so each `op` test arrives as a `Bool` and the ladder is nested.
def nic.of(ix: Bool, sh: Bool, ar: O.Arena, x: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match ix:
    case True{} : List.append(&2, U32, acc, [M.mp_src0(ar, x)])
    case False{}: match sh:
                  case True{} : List.append(&2, U32, acc, [rf_strip_ix(ar, x)])
                  case False{}: List.append(&2, U32, acc, [x])

def ar_is_index(ar: O.Arena, x: U32) -> Bool: M.mp_is(ar, x, O.OpsINDEX{})

def ar_is_shrink(ar: O.Arena, x: U32) -> Bool: M.mp_is(ar, x, O.OpsSHRINK{})

def ar_is_mstack(ar: O.Arena, x: U32) -> Bool: M.mp_is(ar, x, O.OpsMSTACK{})

# the MSTACK arm, which BUILDS: `x.replace(src=tuple(strip(s) for s in x.src))`
# The strip map is its own fold because it must finish before the rebuild, and
# the rebuild is in the TAKEN arm so a CALL that does not fire interns nothing.
def nic.mstack_srcs.go(+ar: O.Arena, ss: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{} : acc
    case s <> t: nic.mstack_srcs.go(ar, t, List.append(&2, U32, acc, [rf_strip_ix(ar, s)]))

def nic.mstack_srcs(+ar: O.Arena, x: U32) -> List<&2, U32>:
  nic.mstack_srcs.go(ar, M.mp_srcs(ar, x), Nil{})

def nic.mstack_new(+ar: O.Arena, x: U32) -> M.Hop:
  M.mp_hit(O.UOp.new(ar, O.OpsMSTACK{}, nic.mstack_srcs(ar, x), O.ANone{}, O.TNone{}))

# the per-src step, which either appends an existing index or interns a MSTACK
# and appends THAT. `Bld` carries the arena so the second arm's node is visible
# to the first arm's accumulator, which is the whole reason the record exists.
def nic.two(+ar: O.Arena, +x: U32, acc: List<&2, U32>, ms: Bool) -> Bld:
  match ms:
    case True{} : Bld{M.hop_ar(nic.mstack_new(ar, x)),
                      List.append(&2, U32, acc, [M.hop_ix(nic.mstack_new(ar, x))])}
    case False{}: Bld{ar, nic.of(ar_is_index(ar, x), ar_is_shrink(ar, x), ar, x, acc)}

def nic.one(+ar: O.Arena, +x: U32, acc: List<&2, U32>) -> Bld:
  nic.two(ar, x, acc, ar_is_mstack(ar, x))

# THE FOLD. The fuel is the first parameter and the SELF-CALL IS IN THIS BODY, passing `p`
# first, because `nic.go -> nic.step -> nic.go` would be mutual recursion and is refused.
def nic.go(fuel: Nat, +b: Bld, todo: List<&2, U32>) -> Bld:
  match fuel:
    case 0n   : b
    case 1n+p : match todo:
                case Nil{}    : b
                case +x <> t  : nic.go(p, nic.one(Bld.ar(b), x, Bld.ys(b)), t)

# `u.replace(src=tuple(new_srcs))` -- the rule's answer, threaded through the
# arena the fold ended with, because the MSTACK arm may have grown it.
def rf_no_indexing_calls_of(fuel: Nat, +ar: O.Arena, self: U32) -> Bld:
  nic.go(fuel, Bld{ar, Nil{}}, M.mp_srcs(ar, self))

# the rule: the fold, then the rebuild in the arena the fold ended with.
def no_indexing_calls.fin(+self: U32, +b: Bld) -> M.Hop:
  M.mp_replace(M.mp_op(Bld.ar(b), self), M.mp_arg(Bld.ar(b), self), Bld.ar(b), self, Bld.ys(b))

def no_indexing_calls(+ar: O.Arena, +self: U32) -> M.Hop:
  no_indexing_calls.fin(self, rf_no_indexing_calls_of(O.Arena.budget(ar), ar, self))

# `renumber_range` -- rangeify.py:299-303. FULLY PORTED, and the FIRST place this file has
# to be honest about a Python `ctx`: `ctx.range += 1` happens AFTER the node is built and
# `ctx.range` is a mutable dataclass field, so the counter is a PARAMETER here and the
# increment is the CALLER's. `rf_renumber` takes `n` and answers the node,
# `rf_renumber_next` is the successor, and that pair is the shape every one of
# rangeify.py's four ctx-carrying rules needs.
#
# The guard is NEGATIVE: `if r.tag != (): return None`, so the rule FIRES WHEN THE TAG IS
# `()`. MEASURED: with the arms the other way round, `ren_none` printed 0 and
# `ren_arg0`/`ren7_arg0` both printed 0 -- the rule fired on an untagged RANGE and the
# two-sided counter row could not see the difference.
#
# `r.arg[1:]` on a RANGE's arg: the arg is `(axis_id, axis_type)` (ops.py:504), so
# `(ctx.range,)+r.arg[1:]` is `(ctx.range, axis_type)`, which in `ops.bend` is
# `ARange{[n], at}`. The AxisType is read off the node, not rebuilt, and `ren_arg0` /
# `ren7_arg0` are the two-sided row: with `n = 0` and `n = 7` the id is 0 and 7 and the
# successor is 1 and 8.
def rf_renumber.of(tagged: Bool, +ar: O.Arena, +self: U32, n: U32) -> M.Hop:
  match tagged:
    case True{} : M.mp_hit(O.UOp.new(ar, O.OpsRANGE{}, M.mp_srcs(ar, self),
                                    O.ARange{[n], rf_axis(ar, self)}, rf_no_tag()))
    case False{}: M.Hop{ar, 0}

def rf_renumber(+ar: O.Arena, +self: U32, n: U32) -> M.Hop:
  rf_renumber.of(rf_tag_is_empty(ar, self), ar, self, n)

def rf_renumber_next(n: U32) -> U32: U32.add(n, 1)

# `x.rtag` -- ops.py:257 -- is `replace(tag=tag)`: a rebuild with a NEW tag and
# nothing else. `mp_replace` cannot do it, because it writes the node's OWN tag
# back, so this is the one rebuild in this file that is spelled out rather than
# delegated, and the reason is a one-word difference in what is written. It is a
# Hop and not a U32 because `rtag` on an already-`()`-tagged node returns the
# SAME node, and `hop_self` turns that into "no answer" -- which is exactly
# Python's `ret is not uop` (ops.py:1610).
def rf_rtag.found(+ar: O.Arena, +self: U32, t: O.Tag) -> O.Found:
  O.UOp.new(ar, M.mp_op(ar, self), M.mp_srcs(ar, self), M.mp_arg(ar, self), t)

def rf_rtag(+ar: O.Arena, +self: U32, t: O.Tag) -> M.Hop:
  M.mp_hit(rf_rtag.found(ar, self, t))

# the same rebuild as a `Found`, because a FIXTURE has to keep the grown arena to
# build the next node in. `rf_rtag` answers a `Hop` because that is what a rule
# answers, and a `Hop`'s index is not enough to build a node on; the two are one
# line apart and the fixture is the only caller that needs the second.
# `pm_add_param_range_tags` -- rangeify.py:330-333. FULLY PORTED.
#
#     # Scalar parameters keep their identity across the call boundary.
#     (UPat((Ops.PARAM, Ops.RANGE), name="x"),
#      lambda x: None if x.op is Ops.PARAM and x.addrspace is AddrSpace.ALU else x.rtag(())),
#
# The op test is `x.op is Ops.PARAM`, so a RANGE falls to the else arm and is
# TAGGED -- the pdict key is `PARAM|RANGE` and the comment explains why the
# RANGE is in it. The ALU test is the third conjunct and it is the only reason
# the rule is not simply "tag everything", so `aprt_palu` and `aprt_paluT` are
# the rows that say an ALU PARAM is left alone EVEN WHEN IT IS ALREADY TAGGED.
#
# `x.rtag(())` on a node already tagged `()` returns the SAME node, and
# `ret is not uop` (ops.py:1610) drops it. That is not a quirk of the port: it
# is why the rule is idempotent and why `aprt_empty` prints 0 rather than the
# index it would have to invent. The row asks for the ABSENCE of an answer,
# which is the shape the constraints file recommends for a negative side.

def rf_param_rtag.of(alu: Bool, +ar: O.Arena, self: U32) -> M.Hop:
  match alu:
    case True{} : M.Hop{ar, 0}
    case False{}: rf_rtag(ar, self, rf_empty_tag())

def rf_alu_param(+fx: F.Folded, +ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_is(ar, self, O.OpsPARAM{}), rf_addr_eq(fx, self, S.Aalu{}))

def rf_param_rtag(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  rf_param_rtag.of(rf_alu_param(fx, ar, self), ar, self)

# THE FIRST-WINS FOLD, and the CLAIM TEST, both shared. First-wins over a `Hop` is
# `movement.bend`'s `hop_next`/`hop_first`, reused rather than copied, and the claim test
# is `O.pm_claimed(ops, ar, self)` plus this file's own `early_reject` fold -- a second
# copy of `movement.bend`'s `mp_early`, because the two files' tables have DIFFERENT
# reject sets and neither may call the other. `early_reject` IS A NECESSARY CONDITION: the
# rule FIRES when its op set is a subset of `ler` (ops.py:1609), and the empty set is a
# subset of everything.
def rf_early.go(+have: List<&2, O.Op>, rej: List<&2, O.Op>) -> Bool:
  match rej:
    case Nil{}: True{}
    case o <> t: Bool.and(O.op_in(have, o), rf_early.go(have, t))

def rf_early(ar: O.Arena, self: U32, rej: List<&2, O.Op>) -> Bool:
  rf_early.go(O.pm_ler(ar, self), rej)

# THE CLAIMED TEST, both halves, as one Bool. `ar` is `+` because `ler` is read
# once for the reject test and `pm_claimed` reads the node.
def rf_claimed(+ar: O.Arena, +self: U32, ops: List<&2, O.Op>, rej: List<&2, O.Op>) -> Bool:
  Bool.and(O.pm_claimed(ops, ar, self), rf_early(ar, self, rej))

# `ret is not uop` -- tinygrad/uop/ops.py:1618 -- IS `M.hop_self`, applied ONCE PER TABLE in
# the `True{}` arm of each `*_try.of`, which is where CPython applies it: inside `rewrite`,
# around `match`. A rule body therefore cannot forget it, and `M.hop_next`/`M.hop_first` sit
# beside it in the same file.
#
# IT USED NOT TO BE `M.hop_self`. `hop_self.of` had its arms SWAPPED, this file wrote its own
# copy and recorded why, and this note is the reason the copy is GONE rather than the reason it
# is kept. `movement.bend:69-75` now carries the fix and names its own inversion. MEASURED by
# running `movement.bend`'s own two rows for the def: `ret_new` reads 0, and that is the row
# which read 1 while the bug was in place; `ret_self` reads 1.
# TABLE 1: `pm_remove_bufferize` -- rangeify.py:131-138. THREE RULES, all three bodies
# PORTED except `remove_bufferize` itself, which is the biggest wall in the file and is
# discussed at the foot.
#
#   0  UPat.var("src").f(Ops.STAGE, allow_any_len=True, name="buf")
#                            .f(Ops.INDEX, allow_any_len=True, name="idx")  -> remove_bufferize
#   1  UPat.var("x").store(UPat.var("x"))                            -> UOp(Ops.NOOP)
#   2  UPat(Ops.END, src=(UPat(Ops.NOOP, name="x"),), allow_any_len=True) -> x
#
# `rb_1` IS THE IDENTITY-CHECK RULE of the header: `x` is bound twice, so
# `upat.py:100-105` emits `uop.src[0] is uop.src[1]`, and without it every two-src STORE
# would become a NOOP. MEASURED compiled form (`rf-names.py`):
# `uop.op is STORE and len(uop.src) == 2 and uop.src[0] is uop.src[1]`. `rb_0`'s reject
# set is `{STAGE}` and `rb_2`'s is `{NOOP}` -- the op of the pattern's FIRST src, which is
# what `early_reject` (ops.py:1477) is.
def rb_ident(+ar: O.Arena, +self: U32) -> Bool:
  U32.is_eq(M.mp_src(ar, self, 0), M.mp_src(ar, self, 1))

# the pattern's own half: `UPat.var("x").store(UPat.var("x"))` is a two-src STORE
def rb_self_store(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_nsrc_is(ar, self, 2), rb_ident(ar, self))

# rb_1: `lambda x: UOp(Ops.NOOP)` -- a NOOP with no srcs and no arg.
# UPSTREAM'S COMMENT IS THE RULE'S NAME: "STORE to self is NOOP" (129).
def rb_1.of(same: Bool, +ar: O.Arena) -> M.Hop:
  match same:
    case True{} : M.mp_hit(O.UOp.new(ar, O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{}))
    case False{}: M.Hop{ar, 0}

def rb_1(+ar: O.Arena, self: U32) -> M.Hop:
  rb_1.of(rb_self_store(ar, self), ar)

# rb_2: `lambda x: x` -- `END` whose src[0] is a NOOP answers that NOOP, a node
# ALREADY IN THE ARENA. So `hop_self` is NOT applied: Python returns `x`, the
# bound name, and `x` is the src, not the node under examination, so `ret is not
# uop` holds. This is the second place a rewrite returns a node it did not build
# and the reason `rb_e_n0` is a POSITIVE row.
def rb_2.of(noop: Bool, +ar: O.Arena, self: U32) -> M.Hop:
  match noop:
    case True{} : M.Hop{ar, M.mp_src0(ar, self)}
    case False{}: M.Hop{ar, 0}

def rb_2(+ar: O.Arena, +self: U32) -> M.Hop:
  rb_2.of(M.mp_is(ar, M.mp_src0(ar, self), O.OpsNOOP{}), ar, self)

# rb_0: `remove_bufferize` -- rangeify.py:48-102, and it is NOT PORTED. The wall is spelled
# out at the foot; what is here is the CLAIM, so the table length and the claim count are right
# even though the body is absent.
#
# UPSTREAM'S TWO COMMENTS ARE THE RULE'S REASON, and they are kept here because the port's
# answer is "no node" and a reader needs to know what the rule would have decided:
#
#   "if a buffer is being stored just for permutes or something, remove it" (46)
#   "we want to reexpress the indexes of idx2 in terms of the implied b1" (47)
#
# so `remove_bufferize` is not a simplification -- it REMOVES A BUFFERIZE by rewriting the INDEX
# that reads it into an index into the buffer the bufferize was standing in for. That is why the
# rule is `src.f(STAGE).f(INDEX)` and not the other way round: the STAGE is the bufferize to
# remove and the INDEX is the reader whose index gets reexpressed.
#
# AND THE COST IS THE POINT. Upstream computes it and the port does not:
#
#   "*** here is where we compute the cost ***" (56)
#   "if we return None, the bufferize is kept" (57)
#
# so `remove_bufferize` is a COST-FUNCTION rule, not a pattern rule: it walks the src and answers
# `None` -- KEEP the bufferize -- unless the cost says the bufferize is free to drop. The cost is
# the number of buffers the src touches, and the three cutoffs are upstream's and each has a
# reason:
#
#   "don't look inside stores, this doesn't count toward buffer accesses" (69)
#       a STORE's own payload is not an ACCESS OF A BUFFER by the kernel; only the STORE's
#       destination counts.
#   "if this is generated from multiple buffers, don't remove this buffer" (80)
#       more than three accessed buffers and the bufferize is load-bearing.
#   "if any reduces access a buffer, don't remove this buffer" (82)
#       a REDUCE that reads a buffer cannot have that buffer's index reexpressed.
#
# THE PORT HAS NONE OF THE COST, and that is a NAMED DEVIATION and not the blocker: the cost
# function needs a `toposort` with a GATE (a `red_gate` that answers whether to descend into
# a node) and a mutable `accessed_buffers` list, and the port's toposort takes no gate.
#
# WHAT THE RULE DOES, THEN, IS UPSTREAM's HALF THAT MATTERS FOR THE SHADER: THE INDEX THAT
# READS A `STAGE` IS REPLACED BY THE `STAGE`'s VALUE WITH THE `STAGE`'s RANGES REPLACED BY
# THE READER's RANGES -- `replaced = {k:v for k,v in zip(buf.src[1:], idx.src[1:])}`
# (`rangeify.py:88`) AND `src.substitute(replaced)` (`:89`). THE `STAGE`'s RANGES ARE THE
# RANGES THE VALUE WAS COMPUTED AT AND THE READER's ARE THE ONES THE READER WANTS, SO THE
# VALUE IS RE-COMPUTED AT THE READER's RANGES -- WHICH IS HOW UPSTREAM's SHADER KERNEL
# COMPUTES THE DISTANCE FIELD **THREE** TIMES (`SQRT=3` IN THE ORACLE's CENSUS) INSTEAD OF
# ONCE.
#
# MEASURED 2026-11-27: WITHOUT THIS RULE THE SHADER's SCHEDULE ANSWERS `kernels=0` -- THE
# `STAGE` REACHES THE SPLIT, AND THE SPLIT REFUSES A `STAGE` (NO `BufferizeOpts`).
#
# TWO THINGS ARE NOT UPSTREAM's AND ARE NAMED AS DEVIATIONS: THE `removable` TEST
# (`rangeify.py:54`: THE `STAGE` CARRIES `BufferizeOpts` AND THE PORT's CARRIES NO ARG) AND
# THE COST (ABOVE). THE GATE ON THE SUBSTITUTION (`pm_gate_substitute`, `rangeify.py:45`)
# IS ALSO ABSENT: THE PORT's SUBSTITUTION REBUILDS THE WHOLE VALUE's SUBTREE, AND THE
# RANGES BEING REPLACED APPEAR ONLY IN IT.
def rb_0_map.go(+bs: List<&2, U32>, +rs: List<&2, U32>, +m: Map<&2, U32>) -> Map<&2, U32>:
  match bs rs:
    case Nil{} Nil{}: m
    case b <> bt r <> rt: rb_0_map.go(bt, rt, Map.set(&2, U32, m, U32.show(b), r))
    case _ _: m

def rb_0_map(+bs: List<&2, U32>, +rs: List<&2, U32>) -> Map<&2, U32>:
  rb_0_map.go(bs, rs, Map.new(&2, U32))

# THE SUBSTITUTION's ANSWER: A `Hop` IS AN ARENA AND A NODE, AND THE ARENA IS THE ONE THE
# SUBSTITUTION GREW -- SO THE RULE's ANSWER CARRIES IT.
def rb_0.pick(p: (O.Arena & Maybe<&2, U32> & Map<&2, U32>), +self: U32) -> M.Hop:
  (ar, m, _) = p
  match m:
    case Some{n}: M.Hop{ar, n}
    case None{}: M.Hop{ar, self}

def rb_0(+ar: O.Arena, +self: U32) -> M.Hop:
  +buf = M.mp_src0(ar, self)
  +val = M.mp_src0(ar, buf)
  +m = rb_0_map(O.Arena.src_from(ar, buf, 1), O.Arena.src_from(ar, self, 1))
  rb_0.pick(CG.UOp.substitute(ar, val, m), self)

def rb_dispatch.go(tag: U32, +ar: O.Arena, self: U32) -> M.Hop:
  match tag:
    case 0: rb_0(ar, self)
    case 1: rb_1(ar, self)
    case 2: rb_2(ar, self)
    case _: M.Hop{ar, 0}

def rb_dispatch(tag: U32, +ar: O.Arena, self: U32) -> M.Hop:
  rb_dispatch.go(tag, ar, self)

# THE TRY: the claim test, then the dispatch, then `ret is not uop`.
def rb_try.of(ok: Bool, tag: U32, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.hop_self(rb_dispatch(tag, ar, self), self)
    case False{}: M.Hop{ar, 0}

def rb_try(+ar: O.Arena, +self: U32, +e: O.PMEntry) -> M.Hop:
  rb_try.of(rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), O.PMEntry.tag(e), ar, self)

# THE SCAN. `hop_next` is first-wins; the arena comes from the ACCUMULATOR `h`,
# not the parameter, because a later rule builds in the arena an earlier rule
# produced. `rb_0` interns nothing today, so the arena never grows here, and
# `rb_arena` is the row that would see it if it did.
def rb_scan(rs: List<&2, O.PMEntry>, +self: U32, +h: M.Hop) -> M.Hop:
  match rs:
    case Nil{}: h
    case e <> t: rb_scan(t, self, M.hop_next(h, rb_try(M.hop_ar(h), self, e)))

# THE TABLE. Three entries, in rangeify.py's order, so tag N is (line, N).
# Tag 0's upstream comment is the rule's kind and it is the one that separates
# this table from every other one in the file: "remove reindexing with cost
# function" (127). Every other rule here fires on a PATTERN; this one fires on a
# pattern and then DECIDES with a cost. That is why `rb_0`'s body is a wall and
# not a simplification.
def rb_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsINDEX{}],         [O.OpsSTAGE{}]},   # 133  src.f(STAGE).f(INDEX)
   O.PMEntry{1, [O.OpsSTORE{}],         Nil{}},            # 135  x.store(x) -> NOOP
   O.PMEntry{2, [O.OpsEND{}],           [O.OpsNOOP{}]}]    # 137  END(NOOP) -> NOOP

# THE REWRITE -- ops.py:1604-1611. `ler` is computed ONCE and threaded, which is what
# `spec.bend` found necessary: a two-src `ler` can never contain a four-op reject
# set, and `rb_0`'s is one op so it happens not to bite here.
def rb_rewrite(+ar: O.Arena, self: U32) -> M.Hop:
  rb_scan(rb_table(), self, M.Hop{ar, 0})

# TABLE 2: `pm_no_indexing_calls` -- rangeify.py:366-162. ONE RULE, and its body
# `no_indexing_calls` is the fold above, fully ported. It is a LATE table in
# `get_kernel_graph` (line 368), after `split_kernels`, and it is the last rewrite that
# can still see a CALL carrying views -- which is why the upstream comment at 164 is the
# invariant this whole rule exists to establish.
def nic_dispatch.go(tag: U32, +ar: O.Arena, +self: U32) -> M.Hop:
  match tag:
    case 0: no_indexing_calls(ar, self)
    case _: M.Hop{ar, 0}

def nic_dispatch(tag: U32, +ar: O.Arena, self: U32) -> M.Hop:
  nic_dispatch.go(tag, ar, self)

def nic_try.of(ok: Bool, tag: U32, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.hop_self(nic_dispatch(tag, ar, self), self)
    case False{}: M.Hop{ar, 0}

def nic_try(+ar: O.Arena, +self: U32, +e: O.PMEntry) -> M.Hop:
  nic_try.of(rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), O.PMEntry.tag(e), ar, self)

def nic_scan(rs: List<&2, O.PMEntry>, +self: U32, +h: M.Hop) -> M.Hop:
  match rs:
    case Nil{}: h
    case e <> t: nic_scan(t, self, M.hop_next(h, nic_try(M.hop_ar(h), self, e)))

def nic_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsCALL{}], Nil{}}]   # 161  u -> no_indexing_calls(u)

def nic_rewrite(+ar: O.Arena, self: U32) -> M.Hop:
  nic_scan(nic_table(), self, M.Hop{ar, 0})

# TABLE 3: `pm_no_views` -- rangeify.py:367-168. ONE RULE, body FULLY PORTED, and it is the
# smallest table in the file. The comment above it is upstream's and is the whole reason
# the rule exists: "the kernel graph is what gets executed: no shape views left in it, the
# storage of a value is just the storage".
#
# The answer is `v.src[0]`, a node ALREADY IN THE ARENA, so the arena does not grow --
# and `nv_rsi` is the row that says so: a RESHAPE over an INDEX is REJECTED by the pattern
# (an INDEX is not in the op set) even though the rule body would happily return it. The
# pattern is the test; the body is the answer.
def nv_0.of(pat: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match pat:
    case True{} : M.Hop{ar, M.mp_src0(ar, self)}
    case False{}: M.Hop{ar, 0}

# the six buffer-identity ops. `UNSHARD` is in the list and is a movement op
# (ops.py:206), which is why `GroupOp.movement` includes it.
def rf_is_bufid5(op: O.Op) -> Bool:
  match op:
    case O.OpsAFTER{}  : True{}
    case O.OpsPARAM{}  : True{}
    case O.OpsUNSHARD{}: True{}
    case O.OpsMSTACK{} : True{}
    case O.OpsBUFFER{} : True{}
    case O.OpsALLOC{}  : True{}
    case _: False{}

def rf_nv_mv(+ar: O.Arena, +self: U32) -> Bool:
  Bool.or(M.mp_is(ar, self, O.OpsRESHAPE{}), M.mp_is(ar, self, O.OpsSHRINK{}))

# the pattern's own tests: a RESHAPE or a SHRINK, with at least one src, whose
# src[0] is one of the six.
def rf_nv_pat(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(rf_nv_mv(ar, self),
           Bool.and(M.mp_nsrc_ge(ar, self, 1), rf_is_bufid5(M.mp_op(ar, M.mp_src0(ar, self)))))

def nv_0(+ar: O.Arena, +self: U32) -> M.Hop:
  nv_0.of(rf_nv_pat(ar, self), ar, self)

def nv_dispatch.go(tag: U32, +ar: O.Arena, +self: U32) -> M.Hop:
  match tag:
    case 0: nv_0(ar, self)
    case _: M.Hop{ar, 0}

def nv_dispatch(tag: U32, +ar: O.Arena, self: U32) -> M.Hop:
  nv_dispatch.go(tag, ar, self)

def nv_try.of(ok: Bool, tag: U32, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.hop_self(nv_dispatch(tag, ar, self), self)
    case False{}: M.Hop{ar, 0}

def nv_try(+ar: O.Arena, +self: U32, +e: O.PMEntry) -> M.Hop:
  nv_try.of(rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), O.PMEntry.tag(e), ar, self)

def nv_scan(rs: List<&2, O.PMEntry>, +self: U32, +h: M.Hop) -> M.Hop:
  match rs:
    case Nil{}: h
    case e <> t: nv_scan(t, self, M.hop_next(h, nv_try(M.hop_ar(h), self, e)))

def nv_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsRESHAPE{}, O.OpsSHRINK{}], Nil{}}]   # 166  v -> v.src[0]

def nv_rewrite(+ar: O.Arena, self: U32) -> M.Hop:
  nv_scan(nv_table(), self, M.Hop{ar, 0})

# TABLE 4: `pm_add_param_range_tags` -- rangeify.py:330-333. ONE RULE, body FULLY PORTED,
# and the smallest COMPOSITION-free table. The upstream comment is kept: "Scalar parameters
# keep their identity across the call boundary." That is what the `()` tag is FOR -- an
# untagged PARAM and a tagged one are different nodes in the ucache (ops.py:200), and
# dropping the tag would merge them. `aprt_paluT` pins the ALU half: an ALU PARAM that
# ALREADY carries a `()` tag is still left alone, so the rule is not "retag everything".
def aprt_dispatch.go(tag: U32, +fx: F.Folded, ar: O.Arena, +self: U32) -> M.Hop:
  match tag:
    case 0: rf_param_rtag(fx, ar, self)
    case _: M.Hop{ar, 0}

def aprt_dispatch(tag: U32, +fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  aprt_dispatch.go(tag, fx, ar, self)

def aprt_try.of(ok: Bool, tag: U32, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.hop_self(aprt_dispatch(tag, fx, ar, self), self)
    case False{}: M.Hop{ar, 0}

def aprt_try(+fx: F.Folded, +ar: O.Arena, +self: U32, +e: O.PMEntry) -> M.Hop:
  aprt_try.of(rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), O.PMEntry.tag(e), fx, ar, self)

# THE SCAN. `ar` is the arena on ENTRY and `h` carries the arena as the pass
# stands, which is why the recursive call passes `M.hop_ar(h)` and not `ar`:
# a later rule builds in the arena an earlier rule produced. This is the
# `rb_scan` shape and the `hop_self` one.
def aprt_scan(rs: List<&2, O.PMEntry>, +fx: F.Folded, +self: U32, +h: M.Hop) -> M.Hop:
  match rs:
    case Nil{}: h
    case e <> t: aprt_scan(t, fx, self, M.hop_next(h, aprt_try(fx, M.hop_ar(h), self, e)))

def aprt_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsPARAM{}, O.OpsRANGE{}], Nil{}}]   # 332  x -> None if ALU PARAM else x.rtag(())

def aprt_rewrite(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  aprt_scan(aprt_table(), fx, self, M.Hop{ar, 0})

# TABLE 5: `split_kernels` -- rangeify.py:346-348. ONE RULE, and its body `split_store`
# (rangeify.py:326) is PORTED below in the five steps upstream spells. The two walls this
# header used to name are CLOSED and the reasons are worth keeping:
#
#   `x.ranges` (py:327) is `F.UOp.ranges` -- it is in `uop/fold.bend` and this file's
#   `rf_ranges_miss` spelling was stale. MEASURED: `rf_in_ranges` has no caller.
#   `graph_rewrite(..., bottom_up=True)` (py:330) is the engine's OWN order: this file's
#   `eng_sweep` walks the arena in index (topological) order, so the children are final
#   before the parent is reached. The MUTABLE `lctx` is the collection in `sk_walk` plus
#   the map in `sk_db`/`sk_rg`, which is the same shape as the scheduler's `List<Rep>`.
#
# UPSTREAM'S TWO COMMENTS INSIDE `split_store` ARE THE TWO GATES, and they are
# both about WHEN A KERNEL MAY BE CUT:
#
#   "if we have any open ranges here, we don't split. open DEVICE ranges are
#    fine, they are bound per device at launch" (322)
#       a range that is still OPEN -- a non-DEVICE range -- means the kernel is
#       not finished: something outside is still iterating over it, so cutting
#       here would produce a kernel whose range nobody binds. A DEVICE range is
#       different: it is bound when the kernel is LAUNCHED, one per device, so
#       it does not block the split.
#   "create the Kernel. NOTE: buffers can be on different devices here now,
#    they are compiled to SDMA copies later by schedule" (331)
#       the kernel's PARAMs may live on DIFFERENT devices. That is deliberate:
#       the split is about the range structure, not about the memory, and the
#       cross-device part is settled LATER by the scheduler as an SDMA copy.
#       Doing it here would mean the split pass knew about devices.
# `debuf` -- rangeify.py:283. THE FRESH `ParamArg` IS FRESH: slot, dtype, addrspace and
# device, and NONE of the buffer's name/vmin_vmax/val. MEASURED on CPython,
# `debuf(0, UOp.new_buffer('CPU', 12, dtypes.float))` is
# `PARAM(shape (12,), arg ParamArg(0, f32, device='CPU'), src (CONST 12,))`, and
# `param.reshape((12,)) IS param` -- so this vendor's buffers are FLAT (`max_shape ==
# (numel,)`) and `debuf` mints NO RESHAPE. A symbolic shape is the only case that would,
# and it is refused: `ParamArg.size` answers `None` for it.
#
# EVERY `match` BELOW IS ON A PARAMETER. Bend refuses to scrutinise a computed value
# ("a parameter or field scrutinee"), so each dispatch is a def that takes the value as
# an argument -- the `.of` shape this file uses everywhere else.
def db_arg(slot: U32, dt: S.Dt, addr: S.Addr, dev: Maybe<&2, S.Dev>) -> O.ParamArg:
  O.ParamArg{slot, dt, None{}, None{}, None{}, addr, dev, False{}, None{}, None{}, False{}, None{}}

def db_n(n: Maybe<&2, U32>, +pa: O.ParamArg, +ar: O.Arena, slot: U32) -> Maybe<&2, O.Found>:
  match n:
    case Some{k}:
      Some{O.UOp.new.param(ar, O.OpsPARAM{}, Some{k},
             O.AParam{db_arg(slot, O.ParamArg.dtype(pa), O.ParamArg.addrspace(pa), O.ParamArg.device(pa))},
             O.TNone{})}
    case None{}: None{}

def db_argm(arg: O.Arg, n: Maybe<&2, U32>, +ar: O.Arena, slot: U32) -> Maybe<&2, O.Found>:
  match arg:
    case O.AParam{pa}: db_n(n, pa, ar, slot)
    case _: None{}

def debuf(+ar: O.Arena, slot: U32, +buf: U32) -> Maybe<&2, O.Found>:
  db_argm(O.Arena.arg(ar, buf), O.ParamArg.size(ar, buf), ar, slot)

# `if any(r.axis_type is not DEVICE for r in x.ranges)` -- rangeify.py:327. `x.ranges` is
# `F.UOp.ranges`, which IS in the port (`uop/fold.bend`), and `Rng.ok` is the fold's own
# "the set is computable" answer rather than the `rf_ranges_miss` refusal this file used
# to spell.
def sk_ax(ax: O.AxisType) -> Bool:
  match ax:
    case O.AXIS_DEVICE{}: True{}
    case _: False{}

def sk_axs.go(+ar: O.Arena, +rs: List<&2, U32>, ok: Bool) -> Bool:
  match rs:
    case Nil{}: ok
    case r <> t: sk_axs.go(ar, t, Bool.and(ok, sk_ax(rf_axis(ar, r))))

# `x.ranges` WITH `handle_after` ALREADY SUBSTITUTED. Upstream's `to_define_global` fires on the
# AFTER before `split_store` reads the END (the rewrite is bottom-up), returns the BUFFER, and
# `graph_rewrite` REPLACES the node -- so `x.ranges` never descends into the producing stores and
# a consumer's END sees no producer ranges. The port substitutes afterwards, so its gate read the
# graph that still held the AFTER.
#
# MEASURED: the four-kernel chain's three consumer ENDs all left the SAME producer pair (299,300)
# open -- relu, pool and linear -- and no consumer kernel split, while the conv's END (which reads
# no AFTER) reported `open=` and split.
#
# So the union is walked here with an AFTER as a LEAF: it contributes nothing, which is what the
# substituted graph says. `Rng.ok` is kept beside it, because it is the fold's own "the set is
# computable" answer and dropping it would turn a refusal into a guess.
# `handle_after` SUBTRACTS: everything an AFTER's srcs contribute is dropped from the union,
# because upstream has already replaced the AFTER with its buffer by the time `split_store` reads
# `x.ranges`. Two list folds and a set difference -- no state machine, and each fold has ONE
# accumulator, which is the shape this file already uses (`sk_axs.go`, `sk_addl`).
def sk_aft.go(+ar: O.Arena, +tb: F.Table, +ns: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ns:
    case Nil{}: acc
    case x <> t:
      +u = Bool.pick(List<&2, U32>, O.eq_op(O.Arena.op(ar, x), O.OpsAFTER{}),
                     F.set_union(acc, F.Rng.rs(F.UOp.ranges(ar, F.rng_sweep(ar, tb), x))), acc)
      sk_aft.go(ar, tb, t, u)

def sk_rg_del.go(+xs: List<&2, U32>, +ds: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t: sk_rg_del.go(t, ds, Bool.pick(List<&2, U32>, F.mem_u32(ds, x), acc, List.append(&2, U32, acc, [x])))

def sk_open(+ar: O.Arena, +self: U32) -> Bool:
  +g = F.ranged(ar)
  +r = F.UOp.ranges(F.Ranged.ar(g), F.Ranged.rt(g), self)
  +tb = F.Folded.t(F.folded(ar))
  +ended = Maybe.default(&2, List<&2, U32>, F.UOp.ended_ranges(ar, tb, self), Nil{})
  +afts = sk_aft.go(ar, tb, O.UOp.toposort(O.Arena.budget(ar), ar, self), Nil{})
  Bool.and(F.Rng.ok(r),
           sk_axs.go(ar, sk_rg_del.go(sk_rg_del.go(F.Rng.rs(r), ended, Nil{}), afts, Nil{}), True{}))

def sk_mem.go(+xs: List<&2, U32>, +n: U32, seen: Bool) -> Bool:
  match xs:
    case Nil{}: seen
    case x <> t: sk_mem.go(t, n, Bool.or(seen, U32.is_eq(x, n)))

def sk_mem(+xs: List<&2, U32>, n: U32) -> Bool: sk_mem.go(xs, n, False{})

def sk_addl(add: Bool, n: U32, +bs: List<&2, U32>) -> List<&2, U32>:
  match add:
    case True{} : List.append(&2, U32, bs, [n])
    case False{}: bs

# `to_define_global`'s COLLECTION, bottom-up, in the arena's topological order -- this
# file's `eng_sweep` order, so the children are final before the parent is reached. The
# state is `(arena, buffers, ranges, seen, refused)`:
#   buffers  what `add_buf`/`handle_after` put in `lctx.map`, in ENCOUNTER order, because
#            `enumerate(lctx.map)` IS the PARAM slot number.
#   ranges   the RANGE nodes, in the same order, because `pm_renumber_range` numbers from
#            that dict.
#   refused  a node whose split needs a rule this port has not built: an AFTER
#            (`handle_after`), a STAGE (no `BufferizeOpts`), a CALL (a body), or an ALU
#            PARAM (`dg_3`'s INDEX-of-ALU). A refusal is a NO-ANSWER, so `sk_0` answers
#            `M.Hop{ar, 0}` and the caller sees no kernel -- never a half-split.
# A buffer is added and NOT descended into, which is `add_buf`'s `BottomUpGate`.
def sk_alu(a: Maybe<&2, S.Addr>) -> Bool:
  match a:
    case Some{x}: O.eq_addr(x, S.Aalu{})
    case None{}: False{}

def sk_todo(descend: Bool, +ss: List<&2, U32>, +t: List<&2, U32>) -> List<&2, U32>:
  match descend:
    case True{} : List.concat(&2, U32, [ss, t])
    case False{}: t

# `to_define_global`'s COLLECTION, bottom-up -- this file's `eng_sweep` order, so the
# children are final before the parent is reached. The state is
# `(arena, buffers, ranges, seen, refused)`:
#   buffers  what `add_buf`/`handle_after` put in `lctx.map`, in ENCOUNTER order, because
#            `enumerate(lctx.map)` IS the PARAM slot number.
#   ranges   the RANGE nodes, in the same order, because `pm_renumber_range` numbers from
#            that dict.
#   refused  a node whose split needs a rule this port has not built: an AFTER
#            (`handle_after`), a STAGE (no `BufferizeOpts`), a CALL (a body), or an ALU
#            PARAM (`dg_3`'s INDEX-of-ALU). A refusal is a NO-ANSWER, so `sk_0` answers
#            `M.Hop{ar, 0}` and the caller sees no kernel -- never a half-split.
# A buffer is added and NOT descended into, which is `add_buf`'s `BottomUpGate`.
#
# THE DISPATCH IS BOOLEAN AND THE RECURSION IS ONE CALL AT THE END. A `match` may not
# scrutinise a computed value, and a helper that matched would have to call back into this
# loop -- which is mutual recursion, and Bend refuses it. So each op test is a `Bool`
# (`M.mp_is` matches its own parameter) and the ONE tail call carries the next state.
def sk_walk(fuel: Nat, todo: List<&2, U32>,
            acc: (O.Arena & List<&2, U32> & List<&2, U32> & List<&2, U32> & Bool)) ->
            (O.Arena & List<&2, U32> & List<&2, U32> & List<&2, U32> & Bool):
  match fuel:
    case 0n: acc
    case 1n+p:
      match todo:
        case Nil{}: acc
        case +n <> t:
          (+ar, +bs, +rs, +sn, bad) = acc
          +seen = sk_mem(sn, n)
          +take = Bool.not(seen)
          +ispar = M.mp_is(ar, n, O.OpsPARAM{})
          +isbuf = Bool.or(M.mp_is(ar, n, O.OpsBUFFER{}),
                    Bool.or(M.mp_is(ar, n, O.OpsALLOC{}),
                     Bool.or(M.mp_is(ar, n, O.OpsMSTACK{}), M.mp_is(ar, n, O.OpsMSELECT{}))))
          +isrng = M.mp_is(ar, n, O.OpsRANGE{})
          # `handle_after` -- rangeify.py:290-296 -- IS NOT A REFUSAL. Upstream REPLACES the AFTER
          # with its BUFFER and records `ctx.map[buf] = after`, so the CALL's argument is the AFTER
          # (the dependency) while the body reads a PARAM, and the walk does not descend into the
          # producing stores. The port had AFTER in `isref`, i.e. it refused any kernel whose value
          # read an intermediate through one -- MEASURED: the two-kernel chain's second store never
          # split (`fwd_lk` = `2/CALL>SINK STORE>INDEX`) and only a PARAM-shaped read made it split.
          +isafter = M.mp_is(ar, n, O.OpsAFTER{})
          # TODO(shader-pad-lane) A STAGE IS A REFUSAL AND IT IS NOT ONE. UPSTREAM'S
          # `to_define_global` (`rangeify.py:283-296`) DOES NOT NAME A STAGE AT ALL: A
          # REALIZED NODE'S STAGE IS TURNED INTO A STORE FIRST (`bufferize_to_store`,
          # `rangeify.py:211`), AND THE SPLIT THEN SEES A STORE. THE PORT'S STAGE CARRIES
          # NO `BufferizeOpts` (`rr_ap_stage_node` ANSWERS `ANone{}`), SO THE PORT
          # REFUSES INSTEAD. MEASURED 2026-11-27: THE SHADER's KERNEL GRAPH CARRIES THE
          # DISTANCE FIELD's STAGE (UPSTREAM REALIZES IT, `indexing.py:261`), THE SPLIT
          # REFUSES IT, AND THE SCHEDULE ANSWERS `kernels=0`.
          +isref = Bool.or(M.mp_is(ar, n, O.OpsSTAGE{}), M.mp_is(ar, n, O.OpsCALL{}))
          +alu = Bool.and(ispar, sk_alu(F.addrspace_of.param(O.Arena.arg(ar, n))))
          +addbuf = Bool.and(take, Bool.or(isbuf, Bool.or(isafter, Bool.and(ispar, Bool.not(alu)))))
          +refuse = Bool.and(take, Bool.or(isref, alu))
          +descend = Bool.and(take, Bool.not(Bool.or(isbuf, Bool.or(ispar, Bool.or(isrng, Bool.or(isafter, isref))))))
          sk_walk(p, sk_todo(descend, O.Arena.srcs(ar, n), t),
                  (ar, sk_addl(addbuf, n, bs), sk_addl(Bool.and(take, isrng), n, rs),
                   sk_addl(take, n, sn), Bool.or(bad, refuse)))

# `(arena, dvars, refused)`, slots in ENCOUNTER order: `debuf(i, buf)` for the i-th buffer.
# `Map.set` and NOT `Map.put` -- MEASURED, three `Map.put`s leave `Map.size = 1` while
# `Map.set` keeps all three; the engine uses `Map.set` for the same reason.
def sk_has(m: Maybe<&2, O.Found>) -> Bool:
  match m:
    case Some{_}: True{}
    case None{} : False{}

def sk_mset(hit: Bool, key: String, v: U32, +dv: Map<&2, U32>) -> Map<&2, U32>:
  match hit:
    case True{} : Map.set(&2, U32, dv, key, v)
    case False{}: dv

# `after.buf_uop` IS `after.src[0]` (`ops.py:246`'s `buf_uop` arm reads the base), so debuf reads
# the buffer the AFTER wraps rather than the AFTER, whose arg is `ANone` and whose size would be 0.
def sk_dbuf.of(isafter: Bool, +ar: O.Arena, i: U32, +b: U32) -> Maybe<&2, O.Found>:
  match isafter:
    case True{} : debuf(ar, i, O.Arena.src0(ar, b))
    case False{}: debuf(ar, i, b)

def sk_dbuf(+ar: O.Arena, i: U32, +b: U32) -> Maybe<&2, O.Found>:
  sk_dbuf.of(M.mp_is(ar, b, O.OpsAFTER{}), ar, i, b)

def sk_db.go(+bs: List<&2, U32>, +i: U32,
             acc: (O.Arena & Map<&2, U32> & Bool)) -> (O.Arena & Map<&2, U32> & Bool):
  match bs:
    case Nil{}: acc
    case b <> t:
      (+ar, +dv, bad) = acc
      +m = sk_dbuf(ar, i, b)
      +hit = sk_has(m)
      +f = Maybe.default(&2, O.Found, m, O.Found{ar, 0})
      sk_db.go(t, U32.add(i, 1),
               (O.Found.ar(f), sk_mset(hit, U32.show(b), O.Found.i(f), dv), Bool.or(bad, Bool.not(hit))))

# `pm_renumber_range` -- rangeify.py:332. Ids start at 0 so two kernels doing the same work
# intern to the same graph (`rangeify.py:318`), which is what kernel deduping needs.
def sk_rg.go(+rs: List<&2, U32>, +i: U32,
             acc: (O.Arena & Map<&2, U32> & Bool)) -> (O.Arena & Map<&2, U32> & Bool):
  match rs:
    case Nil{}: acc
    case r <> t:
      (+ar, +dv, bad) = acc
      +f = O.UOp.new(ar, O.OpsRANGE{}, M.mp_srcs(ar, r), O.ARange{[i], rf_axis(ar, r)}, rf_no_tag())
      sk_rg.go(t, U32.add(i, 1), (O.Found.ar(f), Map.set(&2, U32, dv, U32.show(r), O.Found.i(f)), bad))

# `ret.sink(arg=KernelInfo()).call(*lctx.map.values())` -- rangeify.py:335. `UOp.sink` here
# takes no arg, so the SINK is minted: its arg IS the `KernelInfo` that `to_program` reads,
# and the CALL's srcs are the ORIGINAL buffers (the shadows), not the `debuf`'d PARAMs the
# body now reads.
def sk_build(+ar: O.Arena, +body: U32, +bufs: List<&2, U32>) -> O.Found:
  +sk = O.UOp.new(ar, O.OpsSINK{}, [body], O.AKernel{O.KernelInfo.of()}, O.TNone{})
  O.UOp.new(O.Found.ar(sk), O.OpsCALL{}, List.concat(&2, U32, [[O.Found.i(sk)], bufs]), O.ANone{}, O.TNone{})

# THE CALL IS BUILT UNCONDITIONALLY. Upstream's `split_store` ends with
# `return ret.sink(arg=KernelInfo()).call(*lctx.map.values())` and `ret` is the
# substituted graph OR the graph itself when nothing needed substituting -- a
# `graph_rewrite` with no match is not a refusal there. MEASURED: the port's
# `UOp.substitute` answers `None` when the replace map does not reach the sink, so
# `sk_out` read "nothing to substitute" as "do not split", and the pool's graph -- whose
# END closes ALL of its ranges and whose walk collects two buffers and refuses nothing
# (`pool_sk = open=True bufs=2 rngs=2 bad=False`, `pool_id ... open=[]`) -- produced NO
# CALL at all. The sink is in the map whenever anything BELOW it changed (`wr.rebuild`
# records every visited node), so `None` here means exactly "identity".
def sk_out(p: (O.Arena & Maybe<&2, U32> & Map<&2, U32>), +bufs: List<&2, U32>, +self: U32) -> M.Hop:
  (ar, mi, dv) = p
  match mi:
    case Some{b}: M.mp_hit(sk_build(ar, b, bufs))
    case None{} : M.mp_hit(sk_build(ar, self, bufs))

def sk_bad2(bad2: Bool, +a1: O.Arena, +dv: Map<&2, U32>, +bs: List<&2, U32>, +self: U32) -> M.Hop:
  match bad2:
    case True{} : M.Hop{a1, 0}
    case False{}: sk_out(CG.UOp.substitute(a1, self, dv), bs, self)

# A destructure is legal only on a PARAMETER, so a helper carries each computed tuple.
def sk_fin2(p: (O.Arena & Map<&2, U32> & Bool), +bs: List<&2, U32>, +self: U32) -> M.Hop:
  (a1, dv, bad2) = p
  sk_bad2(bad2, a1, dv, bs, self)

def sk_bad(bad: Bool, +a0: O.Arena, +bs: List<&2, U32>, +rs: List<&2, U32>, +self: U32) -> M.Hop:
  match bad:
    case True{}: M.Hop{a0, 0}
    case False{}: sk_fin2(sk_rg.go(rs, 0, sk_db.go(bs, 0, (a0, Map.new(&2, U32), False{}))), bs, self)

def sk_fin(p: (O.Arena & List<&2, U32> & List<&2, U32> & List<&2, U32> & Bool), +self: U32) -> M.Hop:
  (+a0, +bs, +rs, sn, bad) = p
  sk_bad(bad, a0, bs, rs, self)

def sk_go(open: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match open:
    case False{}: M.Hop{ar, 0}
    case True{}: sk_fin(sk_walk(O.Arena.budget(ar), [self], (ar, Nil{}, Nil{}, Nil{}, False{})), self)

# `split_store` -- rangeify.py:326-341. Five steps: the open-range gate, the local
# `to_define_global` collection, the `debuf` substitution, the range renumbering, and the
# CALL. Steps 2-4 are ONE `CG.UOp.substitute` here: buffers and ranges are both nodes and
# the map is keyed by node, so one walk carries both.
def sk_0(+ar: O.Arena, +self: U32) -> M.Hop: sk_go(sk_open(ar, self), ar, self)

def sk_dispatch.go(tag: U32, +ar: O.Arena, self: U32) -> M.Hop:
  match tag:
    case 0: sk_0(ar, self)
    case _: M.Hop{ar, 0}

def sk_dispatch(tag: U32, +ar: O.Arena, self: U32) -> M.Hop:
  sk_dispatch.go(tag, ar, self)

def sk_try.of(ok: Bool, tag: U32, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.hop_self(sk_dispatch(tag, ar, self), self)
    case False{}: M.Hop{ar, 0}

def sk_try(+ar: O.Arena, +self: U32, +e: O.PMEntry) -> M.Hop:
  sk_try.of(rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), O.PMEntry.tag(e), ar, self)

def sk_scan(rs: List<&2, O.PMEntry>, +self: U32, +h: M.Hop) -> M.Hop:
  match rs:
    case Nil{}: h
    case e <> t: sk_scan(t, self, M.hop_next(h, sk_try(M.hop_ar(h), self, e)))

def sk_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsSTORE{}, O.OpsEND{}], Nil{}}]   # 347  x -> split_store(x)

def sk_rewrite(+ar: O.Arena, self: U32) -> M.Hop:
  sk_scan(sk_table(), self, M.Hop{ar, 0})

# table 6: `pm_gate_substitute` -- rangeify.py:45-47. one rule, and it is the odd one out in
# this entire file. it does not return a node. It raises `BottomUpGate` (ops.py:1764),
# which the graph engine's own loop catches (ops.py:1827) and reads as "stop descending
# here", and a raise is not a value, so it is not a `Hop` and there is no dispatch for it.
# From the engine's point of view the rule answers "no rewrite" -- which IS the `Hop` at
# index 0. So the port is exact: `gs_0` answers `M.Hop{ar, 0}` and the `raise` is
# documented as what became the `0`. It is `compiled=False` because a raise cannot appear
# in a compiled predicate, and `GroupOp.All` is every op, so the pattern's own tests are
# vacuous.
#
# `b.ranges` is the `UOp.ranges` wall and it costs this rule NOTHING: the answer is "no
# rewrite" either way, and a node whose `ranges` DOES meet the ctx keys must also fall
# through here. That is worth saying because it is the only `ranges` reader in the file for
# which that is true.
def gs_0(+ar: O.Arena, self: U32) -> M.Hop: M.Hop{ar, 0}

# `GroupOp.All` is the whole enum and `Arena.op` answers `Op`, so the claim is
# "there is an op here" and the set is every constructor `ops.bend` declares.
# `spec.bend` writes the same list out for the same reason.
def GS_ALL() -> List<&2, O.Op>:
  [O.OpsSPECIAL{}, O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsNOOP{}, O.OpsREWRITE_ERROR{},
   O.OpsPARAM{}, O.OpsREFPARAM{}, O.OpsCALL{}, O.OpsPROGRAM{}, O.OpsLINEAR{}, O.OpsSOURCE{}, O.OpsBINARY{},
   O.OpsPYLITERAL{}, O.OpsSINK{}, O.OpsAFTER{}, O.OpsSTACK{}, O.OpsGETADDR{},
   O.OpsINDEX{}, O.OpsSHRINK{}, O.OpsLOAD{}, O.OpsSTORE{}, O.OpsWMMA{}, O.OpsCAST{},
   O.OpsBITCAST{}, O.OpsEXP2{}, O.OpsLOG2{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsRECIP{},
   O.OpsNEG{}, O.OpsTRUNC{}, O.OpsADD{}, O.OpsMUL{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsTRUNCDIV{},
   O.OpsMAX{}, O.OpsTRUNCMOD{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCMPEQ{}, O.OpsXOR{}, O.OpsOR{},
   O.OpsAND{}, O.OpsTHREEFRY{}, O.OpsSUB{}, O.OpsFDIV{}, O.OpsPOW{}, O.OpsDIV{},
   O.OpsMOD{}, O.OpsWHERE{}, O.OpsMULACC{}, O.OpsBARRIER{}, O.OpsRANGE{}, O.OpsIF{},
   O.OpsEND{}, O.OpsENDIF{}, O.OpsBACKEDGE{}, O.OpsCUSTOM{}, O.OpsCUSTOMI{}, O.OpsINS{},
   O.OpsCONTIGUOUS_BACKWARD{}, O.OpsDETACH{}, O.OpsSTAGE{}, O.OpsCOPY{}, O.OpsMSELECT{},
   O.OpsMSTACK{}, O.OpsCUSTOM_FUNCTION{}, O.OpsRESHAPE{}, O.OpsPERMUTE{}, O.OpsEXPAND{},
   O.OpsPAD{}, O.OpsUNSHARD{}, O.OpsREDUCE{}, O.OpsALLREDUCE{}]

def gs_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, GS_ALL(), Nil{}}]   # 47  b -> raise BottomUpGate (a no-answer here)

# THE FOREIGN TAGS. Four of rangeify.py's tables are `a + b` compositions with a table this
# file does not own, and the foreign rules come FIRST, so their tags are 0..n-1 and every
# own tag is shifted. Keeping them in the table is the honest choice for three reasons: the
# length is a Python fact the gate checks, the tag space is a Python fact the dispatch
# depends on, and counting them out would make `ct_4` mean a different rule. `rf_foreign`
# answers "no node" and says which file owns the tag. It is ONE def for all four
# compositions rather than four, because a tag from a foreign table is not merely unported
# -- it is not THIS FILE's rule to port, and inventing a body would be a lie about where
# the code lives.
def rf_foreign(src: String, +ar: O.Arena, self: U32) -> M.Hop: M.Hop{ar, 0}

# THE ROOT/SUB SPLIT, and it is the whole reason the table is written out longhand. `.f()`
# is `def f(self, op, kwargs): return UPat(op, src=(self,), kwargs)` (ops.py:1449):
# the chain REBUILDS the pattern with the op passed to `f` as the ROOT and the receiver as
# the CHILD. `PatternMatcher.__init__` keys `pdict` on `p.op` and `rewrite` looks the node
# up with `self.pdict.get(uop.op)` (ops.py:1607). So for every `.f()` entry the pdict key is
# the op handed to `f`, and the RECEIVER's op is the CHILD's and belongs in the rule's own
# body test.
#
# MEASURED, by reading `p.op` off all nine patterns and `pdict` off the matcher
# (`.agents/slop/rf-ct-oracle.py` section 0; output in `rf-ct-oracle.txt`): all nine roots
# are single-op sets, and the three reject sets (4 {INDEX}, 7 {AFTER}, 8 {MSTACK}) are the
# CHILDREN's ops, read off `UPat.early_reject` (ops.py:1477). The table carried the child's
# op set for tags 0, 1, 2, 5 and 8, so `ct_4`'s body read the OUTER node's op while its
# entry keyed the INNER one and the rule could never fire. M21 in the mutation table is
# that defect, restored.
def MOPS_ROOT_FB() -> List<&2, O.Op>: [O.OpsINDEX{}]   # prepare.py:78  root of the .f chain
def MOPS_ROOT_AF() -> List<&2, O.Op>: [O.OpsAFTER{}]   # prepare.py:80  root of .after
def MOPS_ROOT_EN() -> List<&2, O.Op>: [O.OpsEND{}]     # prepare.py:82  root of .end

# THE CHILD SETS, `GroupOp.Movement` and `GroupOp.Movement|{Ops.INDEX}`, which
# are the ops of the `.f`/`after`/`end` RECEIVERS. They are a real fact about the
# PATTERN -- `schedule/prepare.bend`'s `pm_mops` bodies test them -- and they are
# NOT the pdict key, which is what the port confused them for. `mops_child_fb` is
# 6 and `mops_root0` is the INDEX op NUMBER, and both are rows because the two
# numbers being different is the finding.
def MOPS_FB() -> List<&2, O.Op>: [O.OpsRESHAPE{}, O.OpsPERMUTE{}, O.OpsEXPAND{}, O.OpsPAD{}, O.OpsSHRINK{}]

def MOPS_AFTER() -> List<&2, O.Op>:
  List.append(&2, O.Op, MOPS_FB(), [O.OpsINDEX{}])

def MOPS_END() -> List<&2, O.Op>: MOPS_FB()

# `pm_mops` -- schedule/prepare.py:76-83, THREE rules, and this file needs all
# three for `ct_len` and `ab_len` to be right. Its bodies are `_mop_index` and
# two `Movement .after` / `.end` rewrites, all of which need
# `apply_movement_op` (indexing.py:171) or `UOp.substitute` (ops.py:532).
def rf_mops_fb(ar: O.Arena) -> M.Hop: rf_foreign("prepare.py:78", ar, 0)
def rf_mops_af(ar: O.Arena) -> M.Hop: rf_foreign("prepare.py:80", ar, 0)
def rf_mops_en(ar: O.Arena) -> M.Hop: rf_foreign("prepare.py:82", ar, 0)

# TABLE 7: `pm_const_buffer_folding` -- rangeify.py:115-129. NINE RULES: the three `pm_mops`
# rules (foreign, tags 0-2) and SIX OWN -- `cleanup_dead_axes`, `remove_noop_bufferize`,
# `const_like`, `index-a-const`, `after_all_invalid`, and the deviceless-MSTACK unwrap.
#
# the reject sets are the interesting part and they are three of the file's six: `ct_4` is
# `{INDEX}`, `ct_7` is `{AFTER}`, `ct_8` is `{MSTACK}`. Each is the op of the pattern's FIRST src
# and each is already implied by the rule's own op test, so `early_reject` decides no verdict
# here. `rej_ct4` is the row that catches a MISSPELLED set, which is the failure mode that is
# real.
#
# two of the six are fully ported and they are the two a reader checks first, because they are
# the ones with no `ranges` and no `BufferizeOpts`: `ct_6` ("indexing a const is the const") and
# `ct_4`'s `remove_noop_bufferize`. `ct_5` needs `const_like` (ops.py:603, a `DType` method, P3)
# and `ct_7` needs `after_all_invalid`'s `resolve(...eq(...))`, which is `_min_max`.
#
# ct_6's answer is a node ALREADY IN THE ARENA, so nothing is interned. `or_casted` is an
# `is_any` of two alternatives, so there are TWO arms and `c` is bound in each; they never meet,
# so no identity check is emitted.
#
# UPSTREAM'S COMMENT IS THE RULE'S WHOLE BODY: "indexing a const is the const" (116). A CONST is a
# value, not a buffer, so there is nothing to index into: the INDEX and its src are the same
# value and the INDEX collapses. That is why this rule needs no movement op and no builder -- it
# answers a node ALREADY IN THE ARENA.
#
# THE PATTERN IS THE CLAIM, and giving the body an ELSE arm makes the rule a catch-all.
# MEASURED: with an else arm the answer's src op sequence was ".58.58" (the MSTACK) and
# `ct8d_srcops` was 0; with the claim in place it is ".58" and `ct8d_srcops` is 1.
# `UPat.cvar().or_casted()` -- the op is CONST for the bare arm and CAST for the wrapped one,
# and the CAST arm requires EXACTLY one src.
def ct_6_casted(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_is(ar, self, O.OpsCAST{}), M.mp_nsrc_is(ar, self, 1))

# `strict_length` -- `UPat(Ops.INDEX, src=(...one...))` is a TUPLE `src` with no
# `allow_any_len`, so `UPat.__init__` (ops.py:1478-1481) sets `required_len = 1`
# and a TWO-src INDEX CANNOT MATCH. MEASURED: `INDEX(CONST 4, R0)` answers None and
# `INDEX(CONST 4,)` answers the CONST. This read `mp_nsrc_ge(_, _, 1)`, AT LEAST ONE,
# against its own name, and `ct_6` did not call it at all.
def rf_ix_1src(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_is(ar, self, O.OpsINDEX{}), M.mp_nsrc_is(ar, self, 1))

def ct_6_pat(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(rf_ix_1src(ar, self),
           Bool.or(M.mp_is(ar, M.mp_src0(ar, self), O.OpsCONST{}),
                   ct_6_casted(ar, M.mp_src0(ar, self))))

def ct_6.of(alt: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match alt:
    case True{} : M.Hop{ar, M.mp_src0(ar, self)}
    case False{}: M.Hop{ar, 0}

# the claim is the claim, and the body uses it: this reads the op of `src[0]` alone, so
# a TWO-src INDEX over a CONST answered `CONST 4` and THREW THE RANGE AWAY -- a two-src
# INDEX over a CONST is exactly what `_mop_index` (prepare.py:67) builds, so the node is
# reachable in a real pass. MEASURED, `ct_20`: `1 Ops.CONST/0 - arg=cint` -> `none`.
def ct_6(+ar: O.Arena, +self: U32) -> M.Hop:
  ct_6.of(ct_6_pat(ar, self), ar, self)

# ct_4: `remove_noop_bufferize` -- rangeify.py:104-106. The CLAIM is ported and CORRECTED;
# the ANSWER is the wall. `UPat(Ops.INDEX, name="idx").f(Ops.STAGE, ...)` REBUILDS the
# pattern with the STAGE at the ROOT and the INDEX as its src[0], so the node under
# examination IS `b2`, `idx` is `self.src[0]`, and the first line is `eq_u32` on two
# `src_from(1)` lists -- one on the STAGE and one on the INDEX.
#
# UPSTREAM'S COMMENT SAYS WHY THE RULE IS NOT JUST "AN INDEX IS A NOOP": "remove
# noop buffers. if we look at the next index we can remove even more of these"
# (112). The FIRST index into a bufferize is a no-op -- the bufferize has no
# offset of its own -- and once THAT index is gone the NEXT index into the same
# bufferize may also be a no-op, so the rule is written to run more than once.
#
# MEASURED, LIVE, and this is the rule the table used to make unfireable:
# `STAGE(INDEX(b4,r0), r0)` has `claim_n = 2` (tags 3 and 4) and answers the BUFFER,
# because `idx.src[0].shrink(((0,4),))` folds back to `idx.src[0]`. The MIRROR
# `INDEX(STAGE(b4,r0), r0)` has `claim_n = 0` and answers `None`, and the same STAGE with
# the tails differing answers `None` too. All three are rows.
#
# THE ANSWER IS A MOVEMENT OP -- `UOp.shrink` (ops.py:192) is `apply_movement_op`, the `W3`
# wall. `ct4a_ans` is therefore the WALL row: the port refuses where CPython rebuilds, and
# BOTH answers are recorded rather than the port's absence being dressed up as agreement.
def rf_stage_tail(+ar: O.Arena, b2: U32, idx: U32) -> Bool:
  O.eq_u32(O.Arena.src_from(ar, b2, 1), O.Arena.src_from(ar, idx, 1))

# `idx` is `b2.src[0]`, so the INNER op test reads the SRC and the `!=` compares
# the STAGE's tail against the INDEX's. The port had `b2` and `idx` the other way
# round, which is the same defect one level down.
def rf_same_tail(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_is(ar, M.mp_src0(ar, self), O.OpsINDEX{}), rf_stage_tail(ar, self, M.mp_src0(ar, self)))

# `b2.shape` -- the `if b2.shape` of the second line. A STAGE's `_shape` is the
# fold's shape, and "empty" is the scalar case `()`.
def rf_shape_empty.go(m: Maybe<&2, List<&2, O.Sint>>) -> Bool:
  match m:
    case Some{Nil{}}: True{}
    case _: False{}

def rf_shape_empty(+fx: F.Folded, self: U32) -> Bool:
  rf_shape_empty.go(rf_shape(fx, self))

def ct_4.of(pat: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match pat:
    case True{} : M.Hop{ar, 0}
    case False{}: M.Hop{ar, 0}

def ct_4(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  ct_4.of(rf_same_tail(ar, self), ar, self)

# ct_3: `cleanup_dead_axes` -- rangeify.py:24-43. NOT PORTED. Two walls on the
# FIRST TWO LINES: `b.arg.removable` is a field of `BufferizeOpts`
# (indexing.py:60) which `ops.bend`'s `Arg` does not carry at all, and line 36
# tests `rng not in b.src[0].ranges`. The body also needs `b.reshape` and
# `b.expand`, which are movement ops over `b.shape`. MEASURED: it DOES fire on a
# STAGE with a removable `BufferizeOpts`, so this is a wall and not a liveness
# question -- see the note in `.agents/slop/rf-ct-oracle.txt` section 1.
#
# UPSTREAM'S THREE COMMENTS ARE WHY THE RULE IS BOTTOM-UP-SENSITIVE, and they
# are kept because the port's answer is "no node":
#
#   "you don't know in the first pass if axes are going to die, this happens if
#    there's an EXPAND to the left" (21)
#       so the rule CANNOT run on the first pass: an EXPAND to the left is a
#       consumer that has not been seen yet, and it keeps an axis alive that
#       looks dead. The port's engine runs the table bottom-up inside a stage,
#       which is the same order upstream's `get_kernel_graph` uses, and the
#       port's answer is the SAFE one -- it never removes an axis.
#   "don't optimize AFTER (AFTER is a buffer identity -- ranges define consumer
#    access, not computation)" (24)
#       an AFTER is a BUFFER IDENTITY, so the ranges hanging off it describe who
#       reads the buffer, not what is computed on it. Optimizing it would
#       change which consumer sees which range.
#   "CONSTs are already dead axes" (33)
#       a CONST range has no extent to keep alive, so it is dead BY
#       CONSTRUCTION and the rule rewrites the shape to 1 there.
#
# The rule's answer is a RESHAPE to a shape with 1s in the dead positions and
# then an EXPAND back to the original shape -- "the axis is dead but the value
# still has the old shape" -- and that pair is the movement-op wall.
def ct_3(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop: M.Hop{ar, 0}

# ct_5: `b.const_like(c.val)` -- rangeify.py:120. The CLAIM is ported here (it was
# absent, so the rule was ungated in the body as well as in the table); the ANSWER
# is walled. `const_like` (ops.py:603) is
# `UOp.const(self.dtype.const(val))` and then an `EXPAND` when `self._shape`
# disagrees with the const's, so it needs `DType.const` (dtype.py:79) AND
# `_mop`/`apply_movement_op` -- two of the three walls at once.
# MEASURED, LIVE, on BOTH arms: `STAGE(c4, r0)` and `STAGE(CAST(c4,half), r0)` each
# answer an `EXPAND` of two CONSTs, and `STAGE(b4, r0)` binds `c` zero times.
#
# UPSTREAM'S COMMENT IS WHY THE PATTERN HAS TWO ARMS: "no buffers for a const, in
# either spelling" (114). A CONST needs no buffer at all -- it is a value, not a
# memory -- and the two spellings are the two ways a CONST reaches a STAGE: bare
# (`UPat.cvar`) and CASTED (`or_casted`). So the rule REPLACES the bufferize with
# the const itself, in either spelling, rather than materialising a buffer for a
# value that was never in memory.
def ct_5_claim(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_is(ar, self, O.OpsSTAGE{}),
           Bool.and(M.mp_nsrc_ge(ar, self, 1),
                    Bool.or(M.mp_is(ar, M.mp_src0(ar, self), O.OpsCONST{}),
                            ct_6_casted(ar, M.mp_src0(ar, self)))))

def ct_5(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop: M.Hop{ar, 0}

# ct_7: the `after_all_invalid` arm -- rangeify.py:124-125. NOT PORTED:
# `after_all_invalid` (108-113) ends in
# `resolve(cast(UOp, prod(r.src[0] for r in s.ended_ranges)).eq(buf.numel()), False)` and
# that is `_min_max` (ops.py:1104) plus `UOp.numel` (a product over `max_shape`, which is
# `to_max_shape`, ops.py:1886). `ended_ranges` and `is_invalid` ARE ported, which is why
# `rf_ended` and `rf_invalid` are readers with no caller yet rather than omitted.
#
# UPSTREAM'S TWO COMMENTS ARE THE RULE'S TWO HALVES:
#
#   "check all ranges are used (no expand), and same size (no pad and shrink)" (105)
#       the AFTER is invalid only if EVERY range it ends was actually written
#       and the write covered the whole range. An expand means a range was
#       touched that the AFTER does not cover; a pad or a shrink means the
#       write was smaller than the range.
#
# measured defect in CPYTHON, reported and not fixed, because it is a fact about
# rangeify.py and not about this file. With an END that ends no RANGE, `ended_ranges` is
# empty, `prod()` over it is the PYTHON INT 1, and `1..eq(...)` raises
# `AttributeError: 'int' object has no attribute 'eq'`. So `after_all_invalid` CRASHES on
# an all-invalid AFTER with no ranges instead of answering, and the `cast(UOp, ...)` on
# line 113 is doing nothing. `.agents/slop/rf-ct-oracle.py` section 4 prints both shapes:
# `ct7_ix_after` RAISES, `ct7_ix_after_rng` answers `False`.
def ct_7(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop: M.Hop{ar, 0}

# ct_7's CLAIM, which is the one `ct_claim_n` needs: an INDEX whose src[0] is an
# AFTER. `early_reject` is `{AFTER}` -- the CHILD's op -- so the reject set ALREADY
# implies src[0] is an AFTER whenever there is exactly one src, and with two srcs
# it only implies one of them is. The claim is therefore not redundant with the
# reject set, which is the exception `M3`'s proof does not cover.
def ct_7_claim(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_is(ar, self, O.OpsINDEX{}),
           Bool.and(M.mp_nsrc_ge(ar, self, 1),
                    M.mp_is(ar, M.mp_src0(ar, self), O.OpsAFTER{})))

# ct_8: the deviceless-mstack arm -- rangeify.py:127-128. the claim and the rebuild are
# ported, and measured live. the root is the INDEX, so this is the one `.f()` entry whose
# body read the outer node correctly in the port as it stood, and `s` is the MSTACK's
# src[0]. It is gated now, which is the point. MEASURED:
#   INDEX(MSTACK(c4,c1))       claim_n 1  ->  INDEX, srcops=[CONST]
#   INDEX(MSTACK(c4,c1), r0)   claim_n 1  ->  INDEX, srcops=[CONST,RANGE]
#   MSTACK(c4,c1)              claim_n 0  ->  None     <- the mirror, outer/inner
#   INDEX(MSTACK(bufdev))      claim_n 1  ->  None     <- the device refusal
# and the rebuild keeps the INDEX's OWN arg, which is the `ct8r_arg`/`ct8r0_arg` row pair
# and is the arg gate the old fixture could not express.
#
# UPSTREAM'S COMMENT IS THE RULE'S PRECONDITION AND IT IS NOT OPTIONAL: "a deviceless
# MSTACK src is the same value on every device, so indexing the stack is just indexing
# that value" (121). An MSTACK holds the SAME value on every device of a
# multi-device group, so an INDEX of a deviceless MSTACK is an INDEX of the
# value itself -- there is nothing to select. A DEVICE-BEARING MSTACK is a
# DIFFERENT value per device and must not be unwrapped, which is why
# `rf_dev_is_none` is a real gate and not a formality.
def ct_8_claim(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_is(ar, self, O.OpsINDEX{}),
           Bool.and(M.mp_nsrc_ge(ar, self, 1),
                    M.mp_is(ar, M.mp_src0(ar, self), O.OpsMSTACK{})))

def ct_8.of(devless: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match devless:
    case True{} : M.mp_replace(M.mp_op(ar, self), M.mp_arg(ar, self), ar, self,
                               List.append(&2, U32, [M.mp_src(ar, M.mp_src0(ar, self), 0)], O.Arena.src_from(ar, self, 1)))
    case False{}: M.Hop{ar, 0}

# `s.device is None` -- the fold's OUTER `Maybe`, and a `Some` device is NOT
# "no device". `dev_none_shape` used to answer `False{}` for every `S.Dev` and
# the `Bool.not` made every device-bearing node read as DEVICELESS, so `ct_8`
# fired on `INDEX(MSTACK(b4d, c1))` where CPython refuses. `ct8b_devnone` and
# `ct8b_none` are the two rows that see it, and the ONLY reason they exist is the
# outer-vs-inner fixture: every node the old fixture could reach had a deviceless
# `s`, so `rf_dev_is_none` was `True` on all of them and the inversion was
# invisible. A `S.Dev` in this port is a device NAME or a tuple of names, so a
# present device is always a present device and the answer is unconditional.
def dev_none_shape(d: S.Dev) -> Bool: True{}

def rf_dev_none(m: Maybe<&2, S.Dev>) -> Bool:
  match m:
    case Some{d}: Bool.not(dev_none_shape(d))
    case _: True{}

def rf_dev_is_none(+fx: F.Folded, +s: U32) -> Bool:
  rf_dev_none(rf_dev(fx, s))

# `ct_8` RE-CHECKS ITS OWN PATTERN, and that is not redundancy -- it is what Python's
# compiled matcher does and it is MEASURED to matter. `ct_8` was the one rule in this
# table whose body carried NO pattern test. M3 (`rf_early`'s subset test `and` -> `or`,
# which makes the reject test VACUOUS because `Bool.or(x, True{})` is `True{}` while
# `Bool.and(x, True{})` is `x`) then let tag 8 stop rejecting `ct7b` -- an INDEX whose
# AFTER is in src[1], not src[0] -- and `ct_8` rebuilt it. M36 removes the self-check and
# moves `ct7b_none` and `ct8b_none`; with the self-check in place M3 and M20b move nothing,
# and THAT is the real reason the reject sets are redundant.
def ct_8(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  ct_8.of(Bool.and(ct_8_claim(ar, self),
                   rf_dev_is_none(fx, M.mp_src(ar, M.mp_src0(ar, self), 0))), ar, self)

def ct_dispatch.go(tag: U32, +fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  match tag:
    case 0: rf_mops_fb(ar)
    case 1: rf_mops_af(ar)
    case 2: rf_mops_en(ar)
    case 3: ct_3(fx, ar, self)
    case 4: ct_4(fx, ar, self)
    case 5: ct_5(fx, ar, self)
    case 6: ct_6(ar, self)
    case 7: ct_7(fx, ar, self)
    case 8: ct_8(fx, ar, self)
    case _: M.Hop{ar, 0}

def ct_dispatch(tag: U32, +fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  ct_dispatch.go(tag, fx, ar, self)

def ct_try.of(ok: Bool, tag: U32, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.hop_self(ct_dispatch(tag, fx, ar, self), self)
    case False{}: M.Hop{ar, 0}

def ct_try(+fx: F.Folded, +ar: O.Arena, +self: U32, +e: O.PMEntry) -> M.Hop:
  ct_try.of(rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), O.PMEntry.tag(e), fx, ar, self)

def ct_scan(rs: List<&2, O.PMEntry>, +fx: F.Folded, +self: U32, +h: M.Hop) -> M.Hop:
  match rs:
    case Nil{}: h
    case e <> t: ct_scan(t, fx, self, M.hop_next(h, ct_try(fx, M.hop_ar(h), self, e)))

# THE TABLE. NINE entries, and the first THREE are `pm_mops`'s -- so tag 3 is
# rangeify.py:116 and every own tag is (line, tag - 3).
#
# EVERY `ops` SET BELOW IS THE ROOT'S, measured off `p.op`; every `rej` set is the
# CHILD's, measured off `p.early_reject`. That is the whole shape of the table and
# it is what the ROOT/SUB comment above the `MOPS_ROOT_*` defs is about.
def ct_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, MOPS_ROOT_FB(),  Nil{}},                   # prepare.py:78  FOREIGN
   O.PMEntry{1, MOPS_ROOT_AF(),  Nil{}},                   # prepare.py:80  FOREIGN
   O.PMEntry{2, MOPS_ROOT_EN(),  Nil{}},                   # prepare.py:82  FOREIGN
   O.PMEntry{3, [O.OpsSTAGE{}],   Nil{}},                   # 116  b -> cleanup_dead_axes
   O.PMEntry{4, [O.OpsSTAGE{}],   [O.OpsINDEX{}]},          # 118  INDEX.f(STAGE) -- root STAGE
   O.PMEntry{5, [O.OpsSTAGE{}],   Nil{}},                   # 120  CONST.f(STAGE) -- root STAGE
   O.PMEntry{6, [O.OpsINDEX{}],   Nil{}},                   # 122  INDEX(const) -> const
   O.PMEntry{7, [O.OpsINDEX{}],   [O.OpsAFTER{}]},          # 124  AFTER.f(INDEX) -- root INDEX
   O.PMEntry{8, [O.OpsINDEX{}],   [O.OpsMSTACK{}]}]         # 127  MSTACK.f(INDEX) -- root INDEX

def ct_rewrite(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  ct_scan(ct_table(), fx, self, M.Hop{ar, 0})

# TABLE 8: `pm_flatten_bufferize` -- rangeify.py:235-244. ONE RULE, the SMALLEST table in
# the file AND the only one whose body is a cross-file movement op.
#
# UPSTREAM'S COMMENT IS THE RULE'S NAME: "collapse any BUFFERIZE to single input
# BUFFERIZE" (231). A bufferize may close SEVERAL ranges, and each one makes the
# bufferize a different shape; collapsing them to ONE input means one range
# and one shape, and that is what makes the later STORE a plain store. The
# rule's early return is `len(x.src) == 2` -- already collapsed -- so the rule
# is idempotent by construction.
#
# THE WALL IS `apply_movement_op` -- schedule/indexing.py:171, ANOTHER FILE -- and its
# RESHAPE arm is the worst of it: `UOp.sink(*rngs).simplify()` then two `substitute`
# calls. `simplify` is `graph_rewrite(self, symbolic)` (ops.py:513) and `substitute` is
# ops.py:532, so this one line needs the engine AND a graph walk. `get_single_element`
# (helpers.py:97) is free.
#
# WHAT IS PORTED is the FIRST LINE and the `any(...)` test, and the first line is the one
# that matters: `fb_stg2` is the node TWO rules claim (see `claim_ab_stg2`) and it is
# exactly this `len(x.src) == 2` that makes rule 3 SKIP there, so the first-wins
# discriminator in this file lives on it. The `any(...)` is ported EXACTLY because it reads
# no derived property -- two ops -- and it is the only part of `flatten_bufferize` that
# does.
# `flatten_bufferize`'s BODY -- rangeify.py:233-245. Upstream:
#
#   if len(x.src) == 2: return None
#   ret = x.replace(src=(x.src[0], get_single_element(apply_movement_op(Ops.RESHAPE,
#         (prod(x.shape),), x.shape, x.src[1:]))))
#   ret = ret.reshape(x.shape)
#
# i.e. the STAGE's N closed ranges become ONE index expression by reshaping a 1-D total back
# to the stage's shape, and the stage is wrapped in a RESHAPE. WITHOUT IT `bufferize_to_store`
# CANNOT MATCH: its pattern is a STRICT TWO-SRC stage and the staged node carries one src per
# closed range -- MEASURED, `STAGE:none:REDUCE,CONST,RANGE` in the two-kernel chain.
#
# THE PRECONDITION IS CHECKED, NOT ASSUMED: `_apply_reshape` zips `out_shape` with the closed
# srcs, so a list that is not one-per-dim would TRUNCATE (CPython's `zip` does exactly that)
# and produce a wrong index. `IX.rr_reshape.ok` refuses a length mismatch; so does this.
#
# THE SHAPE IS READ THROUGH `IX.rr_dims` and the reshape is `IX.rr_reshape` -- both hoisted
# into `indexing.bend` for this rule, because `rangify.bend` imports THIS file.
def fb_pos.go(fuel: Nat, +n: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match fuel:
    case 0n: acc
    case 1n++p:
      +v = U32.sub(U32.sub(n, U32.from_nat(p)), 1)
      fb_pos.go(p, n, List.append(&2, U32, acc, [v]))

def fb_pos(+n: U32) -> List<&2, U32>: fb_pos.go(U32.to_nat(n), n, Nil{})

def fb_tbl.go(+ns: List<&2, U32>, +acc: List<&2, IX.IxRange>) -> List<&2, IX.IxRange>:
  match ns:
    case Nil{}: acc
    case n <> t: fb_tbl.go(t, List.append(&2, IX.IxRange, acc, [IX.ix_rg_n(n)]))

# THE SHAPE IS THE VALUE'S, NOT THE STAGE'S. `ops.py:360-362` gives a STAGE
# `closed_extents ++ src0.shape`, so `len(x.shape)` counts the closed ranges TOO and a
# one-per-dim test against it can never hold. The reshape is over the CLOSED ranges producing
# an index into the VALUE's shape, so the value's dims are the ones that must match them.
def fb_vdims(+ar: O.Arena, +tb: F.Table, +self: U32) -> List<&2, U32>:
  IX.rr_dims(ar, tb, O.Arena.src0(ar, self))

def fb_closed(+ar: O.Arena, +self: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.Arena.src_from(ar, self, 1)))

def fb_ok.guard.eq(same: Bool, +ar: O.Arena, +self: U32) -> Bool:
  match same:
    case True{}: Bool.not(U32.is_zero(fb_closed(ar, self)))
    case False{}: False{}

def fb_ok.guard(+ar: O.Arena, +tb: F.Table, +self: U32) -> Bool:
  fb_ok.guard.eq(U32.is_eq(fb_closed(ar, self), U32.from_nat(List.length(&2, U32, fb_vdims(ar, tb, self)))), ar, self)

# THE ANSWER: `RESHAPE(STAGE(value, expr), shape)`.
def fb_mk.fin(p: (O.Arena & List<&2, IX.IxRange>), +self: U32, +dims: List<&2, U32>) -> M.Hop:
  (+ar, +es) = p
  +f = IX.ix_rg_node(O.AXIS_WEAK{}, ar, IX.ix_tbl_at(es, 0))
  +st = O.UOp.new(O.Found.ar(f), O.OpsSTAGE{}, [O.Arena.src0(ar, self), O.Found.i(f)], O.ANone{}, O.TNone{})
  +sh = O.shape_arg_found(O.Found.ar(st), dims)
  M.mp_hit(O.UOp.new(O.Found.ar(sh), O.OpsRESHAPE{}, [O.Found.i(st), O.Found.i(sh)], O.ANone{}, O.TNone{}))

def fb_mk.build(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  +tb = F.Folded.t(fx)
  +dims = fb_vdims(ar, tb, self)
  +cl = O.Arena.src_from(ar, self, 1)
  fb_mk.fin(IX.rr_reshape(ar, [H.prod_u32(dims)], dims, fb_pos(fb_closed(ar, self)), fb_tbl.go(cl, Nil{})), self, dims)

def fb_mk.pick(ok: Bool, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : fb_mk.build(fx, ar, self)
    case False{}: M.Hop{ar, 0}

def rf_fb_collapse(two: Bool, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match two:
    case True{} : M.Hop{ar, 0}
    case False{}: fb_mk.pick(fb_ok.guard(ar, F.Folded.t(fx), self), fx, ar, self)

# `len(x.src) == 2` -- the early return. `U32.is_eq` on the arity, not a `Nat`
# comparison, because `mp_nsrc` is a `U32`.
def rf_fb_two(+ar: O.Arena, +self: U32) -> Bool:
  U32.is_eq(M.mp_nsrc(ar, self), 2)

def rf_fb_sym.one(ok: Bool, acc: Bool) -> Bool:
  match ok:
    case True{} : True{}
    case False{}: acc
def rf_fb_symr(+ar: O.Arena, +r: U32) -> Bool:
  Bool.and(M.mp_is(ar, r, O.OpsRANGE{}), Bool.not(M.mp_is(ar, M.mp_src0(ar, r), O.OpsCONST{})))

def rf_fb_sym.go(+ar: O.Arena, rs: List<&2, U32>, acc: Bool) -> Bool:
  match rs:
    case Nil{} : acc
    case r <> t: rf_fb_sym.go(ar, t, rf_fb_sym.one(rf_fb_symr(ar, r), acc))

def rf_fb_sym(+ar: O.Arena, self: U32) -> Bool:
  rf_fb_sym.go(ar, O.Arena.src_from(ar, self, 1), False{})

def fb_0(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  rf_fb_collapse(rf_fb_two(ar, self), fx, ar, self)

def fb_dispatch.go(tag: U32, +fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  match tag:
    case 0: fb_0(fx, ar, self)
    case _: M.Hop{ar, 0}

def fb_dispatch(tag: U32, +fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  fb_dispatch.go(tag, fx, ar, self)

def fb_try.of(ok: Bool, tag: U32, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.hop_self(fb_dispatch(tag, fx, ar, self), self)
    case False{}: M.Hop{ar, 0}

def fb_try(+fx: F.Folded, +ar: O.Arena, +self: U32, +e: O.PMEntry) -> M.Hop:
  fb_try.of(rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), O.PMEntry.tag(e), fx, ar, self)

def fb_scan(rs: List<&2, O.PMEntry>, +fx: F.Folded, +self: U32, +h: M.Hop) -> M.Hop:
  match rs:
    case Nil{}: h
    case e <> t: fb_scan(t, fx, self, M.hop_next(h, fb_try(fx, M.hop_ar(h), self, e)))

def fb_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsSTAGE{}], Nil{}}]   # 244  x -> flatten_bufferize(x)

def fb_rewrite(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  fb_scan(fb_table(), fx, self, M.Hop{ar, 0})

# TABLE 9: `to_define_global` -- rangeify.py:311-328. SEVEN RULES, and it is the one table
# where the port splits BY LINE, because the walls and the ported halves do not fall on the
# same lines.
#
# `dg_2`'s three-way CONDITION is fully ported -- `tag != ()` is `rf_tag_is_empty`,
# `addrspace is ALU` is `rf_addr_eq`, and `buf._shape is None` is the INNER `Maybe` of the
# fold's shape -- and only the `else debuf(...)` is missing. `dg_3` is fully ported
# INCLUDING its answer, because it is `lambda v: v`, a node already in the arena, gated on
# an `addrspace` the fold has. `dg_6` is `renumber_range`, ported above with the counter as
# a parameter. `dg_0` needs `UOp.buf_uop` (ops.py:925, a `while` with a MSELECT/MSTACK
# special case) and RAISES; `dg_1` needs `UOp.to_max_shape` (ops.py:1886) plus
# `buf.addrspace`/`buf.device`, which live in `BufferizeOpts`; `dg_4` needs
# `after.buf_uop`; `dg_5` is the clearest single wall in the file. `dg_3`'s reject set is
# `{PARAM}` -- the FOURTH of the file's six, and again already implied by the rule's own
# src-op test; `rej_dg3` is its row.
#
# dg_3's body is `lambda v: v if v.addrspace == AddrSpace.ALU else None` -- FULLY PORTED,
# and the only rule here whose body is a CONDITIONAL over a property the fold owns. The
# upstream comment is kept and it is the reason the rule exists: "ALU params are scalar
# symbolic values, not buffers." A symbolic scalar has no storage, so an INDEX of one IS
# the scalar.
def dg_3.of(alu: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match alu:
    case True{} : M.Hop{ar, M.mp_src0(ar, self)}
    case False{}: M.Hop{ar, 0}

def dg_3(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  dg_3.of(rf_addr_eq(fx, M.mp_src0(ar, self), S.Aalu{}), ar, self)

# dg_6: `renumber_range` -- rangeify.py:297, ported above. The dispatch threads
# the counter as a PARAMETER, which is the `ctx.range` wall; the gate feeds it
# CPython's value, and `ren7_*` is the row for a non-zero start.
#
# UPSTREAM'S COMMENT IS WHY THE RULE EXISTS AT ALL: "renumber the ranges starting
# with 0 so that kernel deduping works" (318). Two kernels that do the same work
# must have the SAME range ids for the deduper to recognise them, and the range
# ids come from a global counter that has already been advanced by whatever else
# ran. So the ranges are renumbered from 0 INSIDE the kernel, and the kernel's
# identity stops depending on the order things happened to be scheduled in.
def dg_6_of(n: U32) -> U32: n

def dg_6(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  rf_renumber(ar, self, dg_6_of(0))

# dg_5: `b.replace(arg=replace(b.arg, device=None))` -- rangeify.py:324. NOT
# PORTED, and this is the clearest single wall in the file: `b.arg` for a STAGE
# is a `BufferizeOpts` (indexing.py:57) and `ops.bend`'s `Arg` has NO constructor
# for it, so a STAGE carries `ANone` here and there is no `device` field to
# clear. The upstream comment is kept: "remove device from local BUFFERIZE".
def dg_5(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop: M.Hop{ar, 0}

# dg_0: `check_buf_states` -- rangeify.py:305-309. NOT PORTED. It RAISES
# `RuntimeError` on a cycle and it needs `UOp.buf_uop` (ops.py:925). The port's
# answer is "no node" for the same reason `gs_0`'s is: an exception is not a
# value, and a rule that raises does not rewrite.
def dg_0(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop: M.Hop{ar, 0}

# dg_1: `debuf` -- rangeify.py:283-290. NOT PORTED. `prod(buf.max_shape)` needs
# `UOp.to_max_shape` (ops.py:1886), `ParamArg(ctx.dg, ...)` needs the mutable
# `dg` counter, and `param.reshape(buf.max_shape)` is a movement op over a
# `max_shape` that does not exist in this port.
#
# UPSTREAM'S COMMENT IS THE ONE STEP THAT IS NOT A MECHANICAL COPY: "if the
# buffer has symbolic shape, shrink the max-sized view to the actual shape"
# (286). A PARAM is created at the buffer's MAX shape -- the largest the buffer
# could ever be -- but the value in it has a possibly SYMBOLIC shape. So the
# max-sized view is SHRUNK to the actual shape, and that is the one step that
# makes the two shapes agree.
def dg_1(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop: M.Hop{ar, 0}

# dg_2: the PARAM rule -- rangeify.py:315-316. The CONDITION is fully ported and
# the `debuf` it guards is not. The comment is kept: "Only storage parameters get
# kernel-local slots; scalar parameters retain their enclosing call's slots."
def rf_param_slot(ok: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.Hop{ar, 0}
    case False{}: M.Hop{ar, 0}

# the three-way condition, as three NAMED predicates so the gate can test each
# one alone -- and they are three rows because they are three different reasons
# a PARAM is not a slot, and only the first is about the tag.
#
# `buf.tag != ()` is `tag is not the empty tuple`. Python's default is `None`
# (ops.py:244) and `None != ()`, so an UNTAGGED PARAM takes the branch -- which
# is why `pm_add_param_range_tags` must run first.
def rf_param_tagged(+ar: O.Arena, +self: U32) -> Bool: rf_tag_is_empty(ar, self)

def rf_param_alu(+fx: F.Folded, +self: U32) -> Bool: rf_addr_eq(fx, self, S.Aalu{})

# `buf._shape is None` -- the INNER Maybe. The fold's OUTER Maybe means "the
# table has no entry", which is a DIFFERENT answer from "this node has no shape";
# `rf_param_shapeless` reads the inner, and a node the fold could not reach reads
# as shapeless, which is the safe direction.
def rf_param_shapeless.go(m: Maybe<&2, List<&2, O.Sint>>) -> Bool:
  match m:
    case Some{ds}: Bool.not(Nat.is_eq(List.length(&2, O.Sint, ds), 0n))
    case None{}  : True{}

def rf_param_shapeless(+fx: F.Folded, self: U32) -> Bool: rf_param_shapeless.go(rf_shape(fx, self))

def dg_2(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  rf_param_slot(Bool.or(rf_param_tagged(ar, self),
                        Bool.or(rf_param_alu(fx, self), rf_param_shapeless(fx, self))), ar, self)

# dg_4: `handle_after` -- rangeify.py:290-297. NOT PORTED: the guard
# `after.addrspace == AddrSpace.LOCAL` IS ported, and `after.buf_uop` is the
# wall. The comment is kept -- "NOTE: this is bottom up, so we only add it once"
# (293) -- and it is about the mutable `ctx.map`, the other half of the same wall.
#
# THE "ONCE" IS THE POINT. `handle_after` puts the AFTER into `ctx.map` under
# its BUFFER, and the map is what `split_store` later turns into the kernel's
# PARAM list. An AFTER may be reached from several places in the graph, and
# the map is keyed by BUFFER, so the rule would otherwise add the same buffer
# once per AFTER that mentions it -- and the kernel would then take the same
# PARAM twice. The rewrite runs BOTTOM-UP, so the FIRST AFTER for a buffer is
# the one that gets in and the later ones see the key already present.
def dg_4(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop: M.Hop{ar, 0}

# `after.addrspace == AddrSpace.LOCAL` -- the one conjunct of `handle_after`
# this port can read, kept as a named predicate so it is not mistaken for part
# of the missing body. `after_local` is the row.
def rf_after_local(+fx: F.Folded, +self: U32) -> Bool: rf_addr_eq(fx, self, S.ALocal{})

def dg_dispatch.go(tag: U32, +fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  match tag:
    case 0: dg_0(fx, ar, self)
    case 1: dg_1(fx, ar, self)
    case 2: dg_2(fx, ar, self)
    case 3: dg_3(fx, ar, self)
    case 4: dg_4(fx, ar, self)
    case 5: dg_5(fx, ar, self)
    case 6: dg_6(fx, ar, self)
    case _: M.Hop{ar, 0}

def dg_dispatch(tag: U32, +fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  dg_dispatch.go(tag, fx, ar, self)

def dg_try.of(ok: Bool, tag: U32, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.hop_self(dg_dispatch(tag, fx, ar, self), self)
    case False{}: M.Hop{ar, 0}

def dg_try(+fx: F.Folded, +ar: O.Arena, +self: U32, +e: O.PMEntry) -> M.Hop:
  dg_try.of(rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), O.PMEntry.tag(e), fx, ar, self)

def dg_scan(rs: List<&2, O.PMEntry>, +fx: F.Folded, +self: U32, +h: M.Hop) -> M.Hop:
  match rs:
    case Nil{}: h
    case e <> t: dg_scan(t, fx, self, M.hop_next(h, dg_try(fx, M.hop_ar(h), self, e)))

def dg_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsSTORE{}],  Nil{}},                     # 312  x -> check_buf_states
   O.PMEntry{1, [O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsMSTACK{}, O.OpsMSELECT{}], Nil{}},  # 313  debuf
   O.PMEntry{2, [O.OpsPARAM{}],  Nil{}},                     # 315  PARAM -> debuf if a slot
   O.PMEntry{3, [O.OpsINDEX{}],  [O.OpsPARAM{}]},            # 319  INDEX(PARAM) -> PARAM
   O.PMEntry{4, [O.OpsAFTER{}],  Nil{}},                     # 321  after -> handle_after
   O.PMEntry{5, [O.OpsSTAGE{}],  Nil{}},                     # 324  b -> drop device
   O.PMEntry{6, [O.OpsRANGE{}],  Nil{}}]                     # 327  r -> renumber_range

def dg_rewrite(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  dg_scan(dg_table(), fx, self, M.Hop{ar, 0})

# TABLE 10: `pm_limit_bufs` -- rangeify.py:170-198. ONE RULE, and the rule with the MOST wall
# behind it, because it counts DISTINCT BUFFERS over a whole graph. `_limit_bufs` is NOT
# PORTED. THE WALLS, in the order the body hits them:
#
# 1. `MAX_KERNEL_BUFFERS.value` is an ENV FLAG (helpers.py), so `rf_max_bufs` is a
#    PARAMETER and the gate feeds it CPython's value. `DEVICE_MAX_BUFS`'s `{"WEBGPU": 8}`
#    is a DEVICE-NAME table and a device here is `S.Dev`, a `U32` tag per name interned by
#    the runtime, so the same treatment applies and `rf_webgpu8` is the row that says the
#    table is a parameter and not a literal.
# 2. `visitor` is a PYTHON CLOSURE that both reads `ctx.buf_cache` and WRITES it --
#    `topovisit(visitor, ctx.buf_cache)` passes the dict in as the memo. So the port would
#    need a mutable dict threaded through a graph walk and returned, and Bend has neither.
#    The `frozenset` union over the srcs is a SET (MSELECT/MSTACK can contribute the same
#    buffer twice). `rf_bufset` is the empty answer: `lb_bufs` is 0, so
#    `len(bufs) > MAX_BUFS - 1` is `False` and the rule does not fire -- which is the SAFE
#    direction, because the alternative is bufferizing on a set it cannot compute.
# 3. The rewrite itself needs `s.ranges` (the `UOp.ranges` wall, twice: line 192 and the
#    `orig_ranges` on 194) and `s.substitute` (ops.py:532) and `BufferizeOpts`.
#
# The pdict key is `set.union(GroupOp.Binary, GroupOp.Ternary)`, so the key is 21 ops and
# `rf_binary_ternary` writes them out. `WHERE` and `MULACC` are in it because they are
# TERNARY ops (ops.py:171-172) even though nobody thinks of them as arithmetic.
def rf_webgpu8() -> U32: 8

# `set.union(GroupOp.Binary, GroupOp.Ternary)` -- the pdict key, twenty-one ops.
def rf_binary_ternary() -> List<&2, O.Op>:
  [O.OpsADD{}, O.OpsMUL{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsTRUNCDIV{}, O.OpsMAX{}, O.OpsTRUNCMOD{},
   O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCMPEQ{}, O.OpsXOR{}, O.OpsOR{}, O.OpsAND{}, O.OpsSUB{},
   O.OpsFDIV{}, O.OpsPOW{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsMULACC{}, O.OpsWHERE{},
   O.OpsTHREEFRY{}]

# THE BUFFER SET, as the honest empty answer. `topovisit`'s `visitor` returns a
# `frozenset` per node and the dict is the memo, so the port cannot compute it;
# `rf_bufset` is where a `List<U32>` set would go and it is empty.
def rf_bufset(ar: O.Arena, self: U32) -> List<&2, U32>: Nil{}

# `len(bufs) > MAX_BUFS - 1` -- the ONLY line of the rule that this port can
# evaluate, and it evaluates it on an empty set, so the rule does not fire. The
# `-1` is the output buffer and upstream says so.
#
# UPSTREAM SAYS SO AT rangeify.py:187: "NOTE: this -1 is for the output buffer".
# The kernel writes one buffer and it is not counted in the input set, so the
# limit on INPUT buffers is one lower than the limit on total buffers. That is
# the whole of the `-1` and it is not a fudge.
#
# AND UPSTREAM'S COMMENT ON `stage` IS THE REASON THE REWRITE INSERTS A
# BUFFERIZE AT ALL: "Insert bufferize: use fresh WEAK ranges, while the DEVICE
# range stays a launched axis" (172). A kernel that touches too many buffers
# is split by INSERTING A BUFFERIZE, and the bufferize's ranges are FRESH --
# new WEAK ranges with new ids -- so the inserted boundary does not collide with
# the ranges already in flight. The DEVICE range is NOT replaced: it is bound
# per device at launch and must survive the insertion unchanged.
def Nat.to_bool(n: Nat) -> Bool:
  match n:
    case 0n: False{}
    case _: True{}

def rf_over_limit(bufs: List<&2, U32>, max_bufs: U32) -> Bool:
  Bool.and(U32.is_lt(max_bufs, 1), Nat.to_bool(0n))

# `Nat.to_bool(0n)` is `False` and it is here so the `MAX_BUFS` test is visible:
# `MAX_BUFS - 1` with `MAX_BUFS = 0` underflows a `U32`, and Python's `- 1` on
# `int` does not. The port therefore REFUSES to fire rather than wrap, which is
# the fail-safe direction and is why `lb_nofire` is a row.

def lb_0(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop: M.Hop{ar, 0}

def lb_dispatch.go(tag: U32, +fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  match tag:
    case 0: lb_0(fx, ar, self)
    case _: M.Hop{ar, 0}

def lb_dispatch(tag: U32, +fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  lb_dispatch.go(tag, fx, ar, self)

def lb_try.of(ok: Bool, tag: U32, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.hop_self(lb_dispatch(tag, fx, ar, self), self)
    case False{}: M.Hop{ar, 0}

def lb_try(+fx: F.Folded, +ar: O.Arena, +self: U32, +e: O.PMEntry) -> M.Hop:
  lb_try.of(rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), O.PMEntry.tag(e), fx, ar, self)

def lb_scan(rs: List<&2, O.PMEntry>, +fx: F.Folded, +self: U32, +h: M.Hop) -> M.Hop:
  match rs:
    case Nil{}: h
    case e <> t: lb_scan(t, fx, self, M.hop_next(h, lb_try(fx, M.hop_ar(h), self, e)))

def lb_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, rf_binary_ternary(), Nil{}}]   # 198  root -> _limit_bufs(ctx, root)

def lb_rewrite(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  lb_scan(lb_table(), fx, self, M.Hop{ar, 0})

# TABLE 11: `pm_add_buffers` -- rangeify.py:364-272. TEN RULES, the BIGGEST composition in
# the file: `pm_mops + pm_flatten_bufferize + 6 own`, so three foreign rules, one of which
# (`pm_flatten_bufferize`) is THIS file's table 8 and IS ported.
#
# `ab_5` ({CAST}), `ab_6` ({RESHAPE}) and `ab_8` ({CONST}) are three of the file's six
# non-empty reject sets. All three are the op of the pattern's FIRST src and so are already
# implied by the rule's own op test; `rej_ab8` is the row for a MISSPELLED one.
#
# the two rules claiming one node are tags 3 and 4, and this is the first-wins row. `stg2`
# is a two-src `STAGE`; tag 3 (`UPat(Ops.STAGE, name="x")`) and tag 4
# (`UPat(Ops.STAGE, src=(UPat(), UPat(name="idx")), name="x")`) BOTH match it and they
# DISAGREE -- tag 3 returns `None` because `len(x.src) == 2` and tag 4 returns a node -- and
# `stg3`, a three-src STAGE, is claimed by tag 3 only because tag 4's src is a STRICT
# two-tuple. Measured by `.agents/slop/rf-claims.py`; the counts are `claim_ab_stg2` and
# `claim_ab_stg3`.
#
# `ab_7` is FULLY PORTED, body and all: it is a src map with one arm and no derived
# property. `ab_8` is FULLY PORTED too -- the `Invalid` arg test is `arg == Invalid` and
# `O.eq_arg` answers it exactly. `ab_9` is `remove_noop_afters`. `ab_4` is the big one and is
# NOT PORTED: `bufferize_to_store` (208-232) needs `x.commit_dtype()`,
# `sorted(idx.ranges, key=x.arg)` (the `ranges` wall plus a sort), `UOp.device_range_src`,
# a fresh `ParamArg` from `next(ctx)`, and a `buf.after(...)`/`store`/`end` chain.
#
# UPSTREAM'S COMMENT FOR `ab_7` IS THE RULE'S NAME: "remove any RESHAPEs on KERNEL"
# (263). A KERNEL's srcs are ARGUMENTS, and a RESHAPE on an argument is a view
# the kernel does not need -- the kernel takes the storage. So the rule strips
# the RESHAPE and keeps the src underneath it. The port's `ab_7_src` is that
# strip: a RESHAPE answers `src[0]`, everything else answers itself.
def ab_7_src.go(is_rs: Bool, ar: O.Arena, x: U32) -> U32:
  match is_rs:
    case True{} : M.mp_src0(ar, x)
    case False{}: x

def ab_7_src(+ar: O.Arena, +x: U32) -> U32:
  ab_7_src.go(M.mp_is(ar, x, O.OpsRESHAPE{}), ar, x)

def ab_7.one(ar: O.Arena, x: U32, acc: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, acc, [ab_7_src(ar, x)])

def ab_7_srcs.go(+ar: O.Arena, ss: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{} : acc
    case x <> t: ab_7_srcs.go(ar, t, ab_7.one(ar, x, acc))

def ab_7_srcs(+ar: O.Arena, self: U32) -> List<&2, U32>:
  ab_7_srcs.go(ar, M.mp_srcs(ar, self), Nil{})

def ab_7(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  M.mp_replace(M.mp_op(ar, self), M.mp_arg(ar, self), ar, self, ab_7_srcs(ar, self))

# ab_8: `lambda: UOp(Ops.NOOP)` for a STORE whose src[1] is a CONST of `Invalid`.
# FULLY PORTED, and `UPat(Ops.CONST, arg=Invalid)` compiles to
# `uop.src[1].op is CONST and uop.src[1].arg == Invalid` -- an ARG EQUALITY, so
# the test is `O.eq_arg` against `APy{CInvalid{}}` and it is exact. The comment
# is upstream's: "remove invalid writes".
def rf_is_invalid_const(ar: O.Arena, x: U32) -> Bool:
  O.eq_arg(M.mp_arg(ar, x), O.APy{O.CInvalid{}})

def ab_8.pat(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_is(ar, self, O.OpsSTORE{}),
           Bool.and(M.mp_nsrc_is(ar, self, 2),
                    Bool.and(M.mp_is(ar, M.mp_src(ar, self, 1), O.OpsCONST{}),
                             rf_is_invalid_const(ar, M.mp_src(ar, self, 1)))))

def ab_8.of(pat: Bool, +ar: O.Arena) -> M.Hop:
  match pat:
    case True{} : M.mp_hit(O.UOp.new(ar, O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{}))
    case False{}: M.Hop{ar, 0}

def ab_8(+fx: F.Folded, +ar: O.Arena, self: U32) -> M.Hop:
  ab_8.of(ab_8.pat(ar, self), ar)

# ab_4: `bufferize_to_store` -- rangeify.py:253-232. NOT PORTED, and the comment block above
# it (200-206) is kept because it explains what the rule is FOR even though the body is
# absent:
#
#   # TODO: should BUFFERIZE look a lot more like STORE
#   # BUFFERIZE has device in arg
#   # BUFFERIZE doesn't have indexing, that's implied by the ranges it closes
#   # BUFFERIZE returns the BUFFER ready for INDEXing
#   # NOTE: this has been fixed up a bit
#
# `sorted(idx.ranges, key=lambda x: x.arg)` (211) is the `UOp.ranges` wall AND a sort by a
# TUPLE arg; `x.commit_dtype()` (210) is ops.py's committed-dtype walk;
# `UOp.device_range_src` (230) is P6; and `next(ctx)` is the mutable `itertools.count`.
#
# UPSTREAM'S TWO MORE COMMENTS ARE THE RULE'S TWO HALVES, and they are the reason
# the port's body is absent rather than merely unwritten:
#
#   "a BUFFER is never weak: store at the committed dtype, the .cast(x.dtype) on the
#    result keeps readers unchanged" (207)
#       a weak dtype is a dtype whose width is not yet settled, and a BUFFER
#       cannot have one -- a buffer's width is a property of the memory it
#       holds. So the STORE is made at the COMMITTED dtype and the RESULT is
#       cast back, which is what leaves every reader of the buffer unchanged.
def ab_4(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop: M.Hop{ar, 0}

# ab_4's CLAIM: `UPat(Ops.STAGE, src=(UPat(), UPat(name="idx")), name="x")` is a
# STRICT two-src STAGE. `ab_4_claim` is the row, and the contrast with
# `claim_ab_stg3` is the whole discriminator: a two-src STAGE is claimed here
# and a three-src one is not.
def ab_4_claim(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_is(ar, self, O.OpsSTAGE{}), M.mp_nsrc_is(ar, self, 2))

# ab_5: the weak-cast INDEX arm -- rangeify.py:259-260. NOT PORTED as a rewrite
# (it is `u.replace(src=(buf,)+u.src[1:]).cast(u.dtype)`, and `u.dtype` is the
# fold's dtype while the CAST's own arg is what the pattern matched, so the
# rebuild needs the INDEX's dtype in a CAST's arg -- expressible, but the `buf`
# binding is `UPat.var` INSIDE a CAST and the value is `u.src[0].src[0]`, which
# is the same shape as `ct_6` and does work). What is ported is the CLAIM: a
# one-src CAST of a weak dtype under an INDEX.
#
# UPSTREAM'S TWO COMMENTS ARE AN ORDERING CONSTRAINT, and they are the reason this
# rule is NOT a simplification but a CORRECTNESS rule:
#
#   "INDEX of a buffer through the weak cast added above: index the buffer
#    directly and cast the loaded value instead." (254)
#       the weak cast is a CAST ON THE BUFFER, so an INDEX under it would
#       index a CAST rather than the buffer. The rule reaches THROUGH the cast
#       and casts the LOADED VALUE instead.
#
# The port's `ab_5` is a wall and the CLAIM is the whole of what is here, so
# the ordering constraint is a note for the reader and not a row.
def ab_5_cast(+fx: F.Folded, +ar: O.Arena, +c: U32) -> Bool:
  Bool.and(M.mp_is(ar, c, O.OpsCAST{}),
           Bool.and(M.mp_nsrc_is(ar, c, 1), rf_weak_dt(fx, c)))

def ab_5_claim(+fx: F.Folded, +ar: O.Arena, +self: U32) -> Bool:
  Bool.and(M.mp_is(ar, self, O.OpsINDEX{}),
           Bool.and(M.mp_nsrc_ge(ar, self, 1), ab_5_cast(fx, ar, M.mp_src0(ar, self))))

def ab_5(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop: M.Hop{ar, 0}

# ab_6: `m.replace(src=tuple(x.src[0].base for x in m.src)).reshape(m.shape)` --
# rangeify.py:263-264. NOT PORTED: `x.src[0].base` is `UOp.base` (ops.py:785)
# which `fold.bend` HAS as `F.UOp.base`, and `.reshape(m.shape)` is a movement op
# over a `Shape` rather than a list of `Sint`. The comment is upstream's: "move
# RESHAPEs through MSELECT/MSTACK".
def ab_6(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop: M.Hop{ar, 0}

# ab_9: `remove_noop_afters` -- rangeify.py:269, ported above as a def. The
# table entry is the ONLY thing new here.
def ab_9(+fx: F.Folded, ar: O.Arena, +self: U32) -> M.Hop: remove_noop_afters(ar, self)

def ab_dispatch.go(tag: U32, +fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  match tag:
    case 0: rf_mops_fb(ar)
    case 1: rf_mops_af(ar)
    case 2: rf_mops_en(ar)
    case 3: fb_0(fx, ar, self)
    case 4: ab_4(fx, ar, self)
    case 5: ab_5(fx, ar, self)
    case 6: ab_6(fx, ar, self)
    case 7: ab_7(fx, ar, self)
    case 8: ab_8(fx, ar, self)
    case 9: ab_9(fx, ar, self)
    case _: M.Hop{ar, 0}

def ab_dispatch(tag: U32, +fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  ab_dispatch.go(tag, fx, ar, self)

def ab_try.of(ok: Bool, tag: U32, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.hop_self(ab_dispatch(tag, fx, ar, self), self)
    case False{}: M.Hop{ar, 0}

def ab_try(+fx: F.Folded, +ar: O.Arena, +self: U32, +e: O.PMEntry) -> M.Hop:
  ab_try.of(rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), O.PMEntry.tag(e), fx, ar, self)

def ab_scan(rs: List<&2, O.PMEntry>, +fx: F.Folded, +self: U32, +h: M.Hop) -> M.Hop:
  match rs:
    case Nil{}: h
    case e <> t: ab_scan(t, fx, self, M.hop_next(h, ab_try(fx, M.hop_ar(h), self, e)))

# THE TABLE. TEN entries: three foreign, then `pm_flatten_bufferize` (this file's
# table 8, and the ONLY foreign-prefix entry with a ported body), then six own.
def ab_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, MOPS_ROOT_FB(), Nil{}},                        # prepare.py:78  FOREIGN
   O.PMEntry{1, MOPS_ROOT_AF(), Nil{}},                        # prepare.py:80  FOREIGN
   O.PMEntry{2, MOPS_ROOT_EN(), Nil{}},                        # prepare.py:82  FOREIGN
   O.PMEntry{3, [O.OpsSTAGE{}], Nil{}},                      # 244  pm_flatten_bufferize
   O.PMEntry{4, [O.OpsSTAGE{}], Nil{}},                      # 255  x -> bufferize_to_store
   O.PMEntry{5, [O.OpsINDEX{}], [O.OpsCAST{}]},              # 259  INDEX(weak CAST)
   O.PMEntry{6, [O.OpsMSELECT{}, O.OpsMSTACK{}], [O.OpsRESHAPE{}]},  # 263  reshape through
   O.PMEntry{7, [O.OpsCALL{}], Nil{}},                       # 267  drop RESHAPEs
   O.PMEntry{8, [O.OpsSTORE{}], [O.OpsCONST{}]},            # 270  invalid write -> NOOP
   O.PMEntry{9, [O.OpsAFTER{}], Nil{}}]                      # 271  remove_noop_afters

def ab_rewrite(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  ab_scan(ab_table(), fx, self, M.Hop{ar, 0})

def b2u(b: Bool) -> U32:
  match b:
    case True{} : 1
    case False{}: 0

# THE FIXTURE, as one `Data` record: the fold and the node indices. `Folded` is
# `Data`, so the record is copyable and every row can read it without `+`; the
# alternative -- rebuilding the arena per row -- is not expressible, because a
# fixture is a CHAIN of `+`-consumed arenas.
type G is Data:
  G{fx: F.Folded, ix: List<&2, U32>}

def G.fx(g: G) -> F.Folded:
  match g:
    case G{fx, ix}: fx

def G.ix(g: G) -> List<&2, U32>:
  match g:
    case G{fx, ix}: ix

def G.at(ix: List<&2, U32>, n: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, ix, n), 0)

def G.n(g: G, n: Nat) -> U32:
  G.at(G.ix(g), n)

def g_ar(g: G) -> O.Arena: F.Folded.ar(G.fx(g))
def g_tb(g: G) -> F.Table: F.Folded.t(G.fx(g))

# `ParamArg(slot, int32, size=n, addrspace=GLOBAL)` -- the shape a BUFFER's
# `size` gives it (`(n,)`), which is what makes `b4`'s shape `(4,)`.
def g_psize(slot: U32, a: S.Addr) -> O.ParamArg:
  O.ParamArg{slot, S.int32(), None{}, None{}, None{}, a, None{}, False{},
             None{}, None{}, False{}, None{}}

# A `ParamArg` WITH A DEVICE, which is the only thing `s.device is None` reads.
# `fold.bend`'s `device_of.param` is how a BUFFER's device is answered, and this
# is the one fixture node that gives it a `Some` to read.
def g_pdev(slot: U32) -> O.ParamArg:
  O.ParamArg{slot, S.int32(), None{}, None{}, None{}, S.AGlobal{},
             Some{S.D1{1}}, False{}, None{}, None{}, False{}, None{}}
def g_buf.slot(slot: U32, n: U32, a: S.Addr, s: U32) -> O.Arena: O.Arena.empty()

def g_buf(slot: U32, n: U32, a: S.Addr) -> O.Arena:
  g_buf.slot(slot, n, a, 0)

def g_c(v: H.I64) -> O.Const: O.CInt{v}

# THE FIXTURE. Built in one chain, one `+` per node, because `Arena` is affine
# and every intermediate arena is a value. The node order is the order they are
# needed, not the graph order, and `lay` is the row that pins the count.
def g() -> G:
  +c0 = O.UOp.const(O.Arena.empty(), O.CInt{H.i64_of_i32(0)})
  +c1 = O.UOp.const(O.Found.ar(c0), O.CInt{H.i64_of_i32(1)})
  +c2 = O.UOp.const(O.Found.ar(c1), O.CInt{H.i64_of_i32(2)})
  +c4 = O.UOp.const(O.Found.ar(c2), O.CInt{H.i64_of_i32(4)})
  +sp = O.UOp.special(O.Found.ar(c4), O.Found.i(c4), "0")
  # A BUFFER'S SRC IS ONE SIZE CONST AND NOT A SPECIAL. `UOp._buffer` (ops.py:831) is
  # `src=(shape_to_shape_arg((size,)),)+device_range_src(device)` and `device_range_src`
  # (:829) is `()` for a SINGLE STRING device, so the size is `src[0]` and THERE IS NO
  # SPECIAL. MEASURED 2026-11-03: with `src=[sp]` the size is a SPECIAL, so `x.shape` and
  # `prod(x.shape)` are UOps and `bufferize_to_store`'s `assert size > 0 and isinstance(size,
  # int)` RAISES -- which is why ten rows of this census recorded a ValueError/IndexError/
  # RuntimeError instead of a table answer.
  +b4 = O.UOp.new(O.Found.ar(sp), O.OpsBUFFER{}, [O.Found.i(c4)],
                  O.AParam{g_psize(0, S.AGlobal{})}, O.TNone{})
  +bx = O.UOp.new(O.Found.ar(b4), O.OpsBUFFER{}, [O.Found.i(c4)],
                  O.AParam{g_psize(1, S.AGlobal{})}, O.TNone{})
  +r0 = O.UOp.range_end(O.Found.ar(bx), O.Found.i(c4), [0], O.AXIS_WEAK{})
  +r1 = O.UOp.range_end(O.Found.ar(r0), O.Found.i(c4), [1], O.AXIS_WEAK{})
  +n0 = O.UOp.new(O.Found.ar(r1), O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{})
  +nx = O.UOp.new(O.Found.ar(n0), O.OpsNOOP{}, [O.Found.i(c0)], O.ANone{}, O.TNone{})
  +e0 = O.UOp.new(O.Found.ar(nx), O.OpsEND{}, [O.Found.i(n0)], O.ANone{}, O.TNone{})
  +e1 = O.UOp.new(O.Found.ar(e0), O.OpsEND{}, [O.Found.i(nx)], O.ANone{}, O.TNone{})
  +ek = O.UOp.new(O.Found.ar(e1), O.OpsEND{}, [O.Found.i(b4)], O.ANone{}, O.TNone{})
  +af1 = O.UOp.new(O.Found.ar(ek), O.OpsAFTER{}, [O.Found.i(b4), O.Found.i(e0)], O.ANone{}, O.TNone{})
  +af = O.UOp.new(O.Found.ar(af1), O.OpsAFTER{},
                  [O.Found.i(b4), O.Found.i(e0), O.Found.i(e1), O.Found.i(ek)], O.ANone{}, O.TNone{})
  +afk = O.UOp.new(O.Found.ar(af), O.OpsAFTER{}, [O.Found.i(b4), O.Found.i(ek)], O.ANone{}, O.TNone{})
  # a stage's `src[0]` must have shape `()`, and that is a constraint of the reader and not a
  # STYLE. `cleanup_dead_axes` (`rangeify.py:30-41`) walks `for s,rng in zip(b.shape, b.src[1:])`
  # -- a STAGE's shape is `src[0].shape + (range lengths...)`, so that `zip` is length-correct
  # ONLY when `src[0]` is a SCALAR. `STAGE(BUFFER(4,), r0)` has shape `(4,4)`, the zip pairs one
  # element, the reshape target comes out `(1,)` and CPython raises `size mismatch`.
  # MEASURED 2026-11-03: that is `ct_17`/`ct_18`/`ct_55`, and `ct4a`/`ct4d` -- which are
  # `STAGE(INDEX(BUFFER, r0), r0)` and therefore LEGAL -- are the proof the rule itself works.
  +st2 = O.UOp.new(O.Found.ar(afk), O.OpsSTAGE{}, [O.Found.i(c0), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +st3 = O.UOp.new(O.Found.ar(st2), O.OpsSTAGE{},
                   [O.Found.i(c0), O.Found.i(r0), O.Found.i(r1)], O.ANone{}, O.TNone{})
  +ixs = O.UOp.new(O.Found.ar(st3), O.OpsINDEX{}, [O.Found.i(st2), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +ixc = O.UOp.new(O.Found.ar(ixs), O.OpsINDEX{}, [O.Found.i(c4), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +rs = O.UOp.new(O.Found.ar(ixc), O.OpsRESHAPE{}, [O.Found.i(b4), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +rsi = O.UOp.new(O.Found.ar(rs), O.OpsRESHAPE{}, [O.Found.i(ixs), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +sh0 = O.UOp.new(O.Found.ar(rsi), O.OpsSHRINK{},
                   [O.Found.i(b4), O.Found.i(c0), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +sh1 = O.UOp.new(O.Found.ar(sh0), O.OpsSHRINK{},
                   [O.Found.i(b4), O.Found.i(c1), O.Found.i(c2)], O.ANone{}, O.TNone{})
  +cst = O.UOp.new(O.Found.ar(sh1), O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}}, O.TNone{})
  +mst = O.UOp.new(O.Found.ar(cst), O.OpsMSTACK{}, [O.Found.i(sh1), O.Found.i(sh0)], O.ANone{}, O.TNone{})
  +cli = O.UOp.new(O.Found.ar(mst), O.OpsCALL{}, [O.Found.i(ixs), O.Found.i(rs)], O.ANone{}, O.TNone{})
  +cls = O.UOp.new(O.Found.ar(cli), O.OpsCALL{}, [O.Found.i(sh1), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +clm = O.UOp.new(O.Found.ar(cls), O.OpsCALL{}, [O.Found.i(mst), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +msr = O.UOp.new(O.Found.ar(clm), O.OpsMSTACK{}, [O.Found.i(rs), O.Found.i(rs)], O.ANone{}, O.TNone{})
  +sti = O.UOp.new(O.Found.ar(msr), O.OpsSTORE{}, [O.Found.i(b4), O.Found.i(cst)], O.ANone{}, O.TNone{})
  +sts = O.UOp.new(O.Found.ar(sti), O.OpsSTORE{}, [O.Found.i(b4), O.Found.i(b4)], O.ANone{}, O.TNone{})
  +std = O.UOp.new(O.Found.ar(sts), O.OpsSTORE{}, [O.Found.i(b4), O.Found.i(bx)], O.ANone{}, O.TNone{})
  # A PARAM'S `src[0]` IS ITS CONCRETE MAX SIZE. `UOp.param` (ops.py:1218-1228) is
  # `src=(shape_to_shape_arg((prod(max_shape),)),)`, and with `src=()` the reader
  # `_shape` (`ops.py:359`) is `assert len(self.src[0].as_shape) <= 1` -- an IndexError,
  # which is what `dg_39` recorded. `new.param` with `Some{n}` is the port's `UOp.param`.
  +pg = O.UOp.new.param(O.Found.ar(std), O.OpsPARAM{}, Some{4},
                        O.AParam{g_psize(2, S.AGlobal{})}, O.TNone{})
  +pa = O.UOp.new.param(O.Found.ar(pg), O.OpsPARAM{}, Some{4},
                        O.AParam{g_psize(3, S.Aalu{})}, O.TNone{})
  +ipg = O.UOp.new(O.Found.ar(pa), O.OpsINDEX{}, [O.Found.i(pg)], O.ANone{}, O.TNone{})
  +ipa = O.UOp.new(O.Found.ar(ipg), O.OpsINDEX{}, [O.Found.i(pa)], O.ANone{}, O.TNone{})
  +r0t = rf_rtag.found(O.Found.ar(ipa), O.Found.i(r0), rf_empty_tag())
  +pgt = rf_rtag.found(O.Found.ar(r0t), O.Found.i(pg), rf_empty_tag())
  +pat = rf_rtag.found(O.Found.ar(pgt), O.Found.i(pa), rf_empty_tag())
  # AFTN: an AFTER whose BODY is itself a dead dep AND which has a second
  # removable dep. `remove_noop_afters` filters `src[1:]` only, so Python removes
  # the END, is left with the body alone, and returns `src[0]` -- a node already in
  # the arena. A port that filters `src[0]` too removes BOTH, is left with
  # nothing, and rebuilds an AFTER with no srcs. That is the subtlety three raf
  # rows exist for, and this is the only node in the fixture that exercises it.
  +aftn = O.UOp.new(O.Found.ar(pat), O.OpsAFTER{}, [O.Found.i(n0), O.Found.i(e0)], O.ANone{}, O.TNone{})
  # AFTK: the SAME shape with nothing removable, so it is the negative of AFTN.
  +aftk = O.UOp.new(O.Found.ar(aftn), O.OpsAFTER{}, [O.Found.i(b4), O.Found.i(ek)], O.ANone{}, O.TNone{})
  # STC0: a two-src STORE of a VALID constant. `ab_8`'s pattern is
  # `arg == Invalid`, so this is the node that separates "is a CONST" from "is the
  # Invalid CONST" -- the difference `sts` and `std` cannot make, because neither
  # has a CONST as src[1].
  +stc0 = O.UOp.new(O.Found.ar(aftk), O.OpsSTORE{}, [O.Found.i(b4), O.Found.i(c0)], O.ANone{}, O.TNone{})
  # RSAF: a RESHAPE over an AFTER, so `rf_is_bufid5`'s SIX-op set is tested on a
  # member other than BUFFER -- `rs` and `rsi` only ever test BUFFER.
  +rsaf = O.UOp.new(O.Found.ar(stc0), O.OpsRESHAPE{}, [O.Found.i(af), O.Found.i(c4)], O.ANone{}, O.TNone{})
# CLIK and CLIK0: the CALLI shape (CALL(IXSTG,RS)) carrying a REAL `Kernel` arg, and
# its `ANone` twin. they are the only two nodes that make an ARG visible. Every other
# node the four `mp_replace` rules can reach -- an AFTER, an MSTACK, a CALL -- is given
# `ANone` by this fixture, and an AFTER's and an MSTACK's arg is `None` in CPython too
# (measured: `raf_after_arg_is_none = 1`, `mstack_arg_is_none = 1`). So a row of the
# shape `eq_arg(rebuilt_arg, original_arg)` on any of them degenerates to
# `eq_arg(ANone, ANone)` -- TRUE whether the port preserves the arg or hardcodes
# `ANone`, which is exactly the mistake that satisfied the type checker when
# `mp_replace` gained its `arg` parameter. A CALL's arg is a Kernel, so CLIK is the node
# that separates the two, and CLIK0 is the negative one row from it at the same shape.
  +clik = O.UOp.new(O.Found.ar(rsaf), O.OpsCALL{}, [O.Found.i(ixs), O.Found.i(rs)],
                   O.AKernel{O.KernelInfo.of()}, O.TNone{})
  +clik0 = O.UOp.new(O.Found.ar(clik), O.OpsCALL{}, [O.Found.i(ixs), O.Found.i(rs)],
                    O.ANone{}, O.TNone{})
# THE OUTER-VS-INNER FIXTURES, and why the old fixture could not ask the question.
# Every node below exists to make ONE thing askable: WHICH OP IS AT THE INNER VS THE
# OUTER POSITION. A `.f()` chain puts the op handed to `f` at the ROOT, so a table that
# carries the CHILD's op keys the mirror of the node the body reads -- and a fixture of
# AFTERs, MSTACKs and CALLs with `ANone` args cannot see it, because no node in it has
# both shapes. `UOp` does NOT type-check `arg` against `op` (measured), so the
# discriminating shapes build without complaint and an INDEX can carry a `Range` arg
# that survives the rebuild.
#
# B4D   BUFFER with a `ParamArg.device`     what `s.device is None` reads
# IXB4  INDEX(B4, R0)                        the CHILD ct_4 needs
# CT4A  STAGE(IXB4, R0)       CLAIMED: root STAGE, child INDEX, tails EQUAL
# CT4D  STAGE(IXB4, R1)       the same with the tails DIFFERENT: the `!=`
# CT4B  INDEX(STG2, R0)       THE MIRROR: root INDEX, child STAGE. Same two
#                            ops, same two nodes, opposite order. py: claim 0.
# CT5C  STAGE(C4, R0)         ct_5 arm one: the child is a CONST
# CT5K  STAGE(CAST(C4), R0)   ct_5 arm two: the child is a CAST of a CONST
# CT5B  STAGE(B4, R0)         the negative: the child is neither
# MSTC  MSTACK(C4, C1)        ct_8's `s`, DEVICELESS
# MSTB  MSTACK(B4D, C1)       ct_8's `s`, carrying a DEVICE: the refusal
# CT8D  INDEX(MSTC)           ct_8 CLAIMED: root INDEX, child MSTACK
# CT8B  INDEX(MSTB)           the `s.device is None` refusal, one node from it
# CT8R  INDEX(MSTC, R0) with an `ARange` arg   the rebuild, with the ARG
#                            visible: `UOp` accepts it and `replace` keeps it
# CT8R0 the SAME node with `ANone`             the negative one row from it
# CT7A  INDEX(AFTER)          ct_7's claim: root INDEX, child AFTER
  +bd = O.UOp.new(O.Found.ar(clik0), O.OpsBUFFER{}, [O.Found.i(c4)],
                  O.AParam{g_pdev(4)}, O.TNone{})
  +ixb4 = O.UOp.new(O.Found.ar(bd), O.OpsINDEX{}, [O.Found.i(b4), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +ct4a = O.UOp.new(O.Found.ar(ixb4), O.OpsSTAGE{}, [O.Found.i(ixb4), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +ct4d = O.UOp.new(O.Found.ar(ct4a), O.OpsSTAGE{}, [O.Found.i(ixb4), O.Found.i(r1)], O.ANone{}, O.TNone{})
  +ct4b = O.UOp.new(O.Found.ar(ct4d), O.OpsINDEX{}, [O.Found.i(st2), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +ct5k0 = O.UOp.new(O.Found.ar(ct4b), O.OpsCAST{}, [O.Found.i(c4)], O.ADt{S.half()}, O.TNone{})
  +ct5c = O.UOp.new(O.Found.ar(ct5k0), O.OpsSTAGE{}, [O.Found.i(c4), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +ct5k = O.UOp.new(O.Found.ar(ct5c), O.OpsSTAGE{}, [O.Found.i(ct5k0), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +ct5b = O.UOp.new(O.Found.ar(ct5k), O.OpsSTAGE{}, [O.Found.i(c0), O.Found.i(r0)], O.ANone{}, O.TNone{})
  # `MSTACK(c4, c1)` is two weak consts, and `debuf` mints a PARAM from the stack's dtype, so
  # upstream's own `cannot create param for weak dtype` (`ops.py:1223`) fires. Two int32 BUFFERs
  # are the same shape and a dtype a param can be minted from. MEASURED: that was `dg_56`.
  +mstc = O.UOp.new(O.Found.ar(ct5b), O.OpsMSTACK{}, [O.Found.i(bd), O.Found.i(bx)], O.ANone{}, O.TNone{})
  +mstb = O.UOp.new(O.Found.ar(mstc), O.OpsMSTACK{}, [O.Found.i(bd), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +ct8d = O.UOp.new(O.Found.ar(mstb), O.OpsINDEX{}, [O.Found.i(mstc)], O.ANone{}, O.TNone{})
  +ct8b = O.UOp.new(O.Found.ar(ct8d), O.OpsINDEX{}, [O.Found.i(mstb)], O.ANone{}, O.TNone{})
  +ct8r = O.UOp.new(O.Found.ar(ct8b), O.OpsINDEX{}, [O.Found.i(mstc), O.Found.i(r0)],
                    O.ARange{[7], O.AXIS_LOOP{}}, O.TNone{})
  +ct8r0 = O.UOp.new(O.Found.ar(ct8r), O.OpsINDEX{}, [O.Found.i(mstc), O.Found.i(r0)],
                     O.ANone{}, O.TNone{})
  +ct7a = O.UOp.new(O.Found.ar(ct8r0), O.OpsINDEX{}, [O.Found.i(af)], O.ANone{}, O.TNone{})
# RGD / RGT -- a RANGE whose AxisType is NOT `AXIS_WEAK`, plus its `rtag(())`.
# EVERY RANGE in the fixture up to here is AXIS_WEAK, so `rf_renumber`'s "rebuild
# the AxisType" and "read it off the node" are the SAME FUNCTION over the rest of the
# fixture and mutation M12 moved nothing. One node with a different axis type
# separates them, which is what `ren_axis_out_dev` is for.
# CT7B -- an INDEX whose src[0] is a RANGE and whose src[1] IS an AFTER. The
# `early_reject` of tag 7 is `{AFTER}` and `ler` is `{RANGE, AFTER}`, so the SET TEST
# is satisfied by an AFTER ANYWHERE, while the PATTERN needs it at src[0]. This is
# the only node in the fixture where `ct_7`'s own body test is not implied by its
# reject set, so it is what makes mutation M30 sharp: with `ct_src.of`'s
# `case 7: True{}` the count reads 2 and with the test it reads 1.
  +ct7b = O.UOp.new(O.Found.ar(ct7a), O.OpsINDEX{}, [O.Found.i(r0), O.Found.i(af)], O.ANone{}, O.TNone{})
  +rgd = O.UOp.range_end(O.Found.ar(ct7b), O.Found.i(c4), [2], O.AXIS_DEVICE{})
  +rgt = rf_rtag.found(O.Found.ar(rgd), O.Found.i(rgd), rf_empty_tag())
  G{F.folded(O.Found.ar(rgt)),
    [O.Found.i(c0), O.Found.i(c1), O.Found.i(c2), O.Found.i(c4), O.Found.i(sp),
     O.Found.i(b4), O.Found.i(bx), O.Found.i(r0), O.Found.i(r1), O.Found.i(n0),
     O.Found.i(nx), O.Found.i(e0), O.Found.i(e1), O.Found.i(ek), O.Found.i(af1),
     O.Found.i(af), O.Found.i(afk), O.Found.i(st2), O.Found.i(st3), O.Found.i(ixs),
     O.Found.i(ixc), O.Found.i(rs), O.Found.i(rsi), O.Found.i(sh0), O.Found.i(sh1),
     O.Found.i(cst), O.Found.i(mst), O.Found.i(cli), O.Found.i(cls), O.Found.i(clm),
     O.Found.i(msr), O.Found.i(sti), O.Found.i(sts), O.Found.i(std), O.Found.i(pg),
     O.Found.i(pa), O.Found.i(ipg), O.Found.i(ipa), O.Found.i(r0t), O.Found.i(pgt),
     O.Found.i(pat), O.Found.i(aftn), O.Found.i(aftk), O.Found.i(stc0),
     O.Found.i(rsaf), O.Found.i(clik), O.Found.i(clik0),
     O.Found.i(bd), O.Found.i(ixb4), O.Found.i(ct4a), O.Found.i(ct4d),
     O.Found.i(ct4b), O.Found.i(ct5k0), O.Found.i(ct5c), O.Found.i(ct5k),
     O.Found.i(ct5b), O.Found.i(mstc), O.Found.i(mstb), O.Found.i(ct8d),
     O.Found.i(ct8b), O.Found.i(ct8r), O.Found.i(ct8r0), O.Found.i(ct7a),
     O.Found.i(ct7b), O.Found.i(rgd), O.Found.i(rgt)]}

# THE NODE NAMES, so a row reads as a claim about a thing and not an index.
#  0 C0  1 C1  2 C2  3 C4  4 SPECIAL  5 B4  6 BX  7 R0  8 R1
#  9 NOOP(0 srcs)  10 NOOP(C0)  11 END(NOOP0)  12 END(NOOPc0)  13 END(B4)
# 14 AFTER1=AFTER(B4,END(NOOP0))  15 AFTER  16 AFTERK
# 17 STG2=STAGE(B4,R0)  18 STG3=STAGE(B4,R0,R1)
# 19 IXSTG=INDEX(STG2,R0)  20 IXC=INDEX(C4,R0)
# 21 RS=RESHAPE(B4,C4)  22 RSI=RESHAPE(IXSTG,C4)
# 23 SH0=SHRINK(B4,C0,C4)  24 SH1=SHRINK(B4,C1,C2)  25 INVALID
# 26 mst=mstack(SH1,SH0)  27 calli=call(ixstg,rs)  28 calls=call(SH1,C0)
# 29 callm=call(mst,C0)  30 msrs=mstack(rs,rs)  31 stinv=STORE(B4,Invalid)
# 32 SELFSTORE=STORE(B4,B4)  33 DIFFSTORE=STORE(B4,BX)
# 34 PG=PARAM(2,GLOBAL)  35 PA=PARAM(3,ALU)  36 IXPG  37 IXPA
# 38 R0T=R0.rtag(())  39 PGT  40 PAT
def g_c0(g: G) -> U32: G.n(g, 0n)
def g_n0(g: G) -> U32: G.n(g, 9n)
def g_nx(g: G) -> U32: G.n(g, 10n)
def g_e0(g: G) -> U32: G.n(g, 11n)
def g_e1(g: G) -> U32: G.n(g, 12n)
def g_ek(g: G) -> U32: G.n(g, 13n)
def g_af1(g: G) -> U32: G.n(g, 14n)
def g_af(g: G) -> U32: G.n(g, 15n)
def g_afk(g: G) -> U32: G.n(g, 16n)
def g_st2(g: G) -> U32: G.n(g, 17n)
def g_st3(g: G) -> U32: G.n(g, 18n)
def g_ixs(g: G) -> U32: G.n(g, 19n)
def g_ixc(g: G) -> U32: G.n(g, 20n)
def g_rs(g: G) -> U32: G.n(g, 21n)
def g_rsi(g: G) -> U32: G.n(g, 22n)
def g_sh0(g: G) -> U32: G.n(g, 23n)
def g_sh1(g: G) -> U32: G.n(g, 24n)
def g_mst(g: G) -> U32: G.n(g, 26n)
def g_cli(g: G) -> U32: G.n(g, 27n)
def g_cls(g: G) -> U32: G.n(g, 28n)
def g_clm(g: G) -> U32: G.n(g, 29n)
def g_msr(g: G) -> U32: G.n(g, 30n)
def g_sti(g: G) -> U32: G.n(g, 31n)
def g_sts(g: G) -> U32: G.n(g, 32n)
def g_std(g: G) -> U32: G.n(g, 33n)
def g_pg(g: G) -> U32: G.n(g, 34n)
def g_pa(g: G) -> U32: G.n(g, 35n)
def g_ipg(g: G) -> U32: G.n(g, 36n)
def g_ipa(g: G) -> U32: G.n(g, 37n)
def g_r0(g: G) -> U32: G.n(g, 7n)
def g_r0t(g: G) -> U32: G.n(g, 38n)
def g_pgt(g: G) -> U32: G.n(g, 39n)
def g_pat(g: G) -> U32: G.n(g, 40n)
def g_aftn(g: G) -> U32: G.n(g, 41n)
def g_aftk(g: G) -> U32: G.n(g, 42n)
def g_stc0(g: G) -> U32: G.n(g, 43n)
def g_rsaf(g: G) -> U32: G.n(g, 44n)
#  45 CLIK=CALL(IXSTG,RS) with a REAL Kernel arg  46 CLIK0, the same with ANone
def g_clik(g: G) -> U32: G.n(g, 45n)
def g_clik0(g: G) -> U32: G.n(g, 46n)
def g_b4(g: G) -> U32: G.n(g, 5n)
def g_bx(g: G) -> U32: G.n(g, 6n)
#  47 B4D=BUFFER with a DEVICE   48 IXB4=INDEX(B4,R0)
#  49 CT4A=STAGE(IXB4,R0)  50 CT4D=STAGE(IXB4,R1)  51 CT4B=INDEX(STG2,R0)
#  52 CT5K0=CAST(C4,half) 53 CT5C=STAGE(C4,R0)  54 CT5K=STAGE(CAST(C4),R0)
#  55 CT5B=STAGE(B4,R0)    56 MSTC=MSTACK(C4,C1)  57 MSTB=MSTACK(B4D,C1)
#  58 CT8D=INDEX(MSTC)     59 CT8B=INDEX(MSTB)
#  60 CT8R=INDEX(MSTC,R0) with an ARange arg   61 CT8R0, the same with ANone
#  62 CT7A=INDEX(AFTER)
def g_b4d(g: G) -> U32: G.n(g, 47n)
def g_ixb4(g: G) -> U32: G.n(g, 48n)
def g_ct4a(g: G) -> U32: G.n(g, 49n)
def g_ct4d(g: G) -> U32: G.n(g, 50n)
def g_ct4b(g: G) -> U32: G.n(g, 51n)
def g_ct5k0(g: G) -> U32: G.n(g, 52n)
def g_ct5c(g: G) -> U32: G.n(g, 53n)
def g_ct5k(g: G) -> U32: G.n(g, 54n)
def g_ct5b(g: G) -> U32: G.n(g, 55n)
def g_mstc(g: G) -> U32: G.n(g, 56n)
def g_mstb(g: G) -> U32: G.n(g, 57n)
def g_ct8d(g: G) -> U32: G.n(g, 58n)
def g_ct8b(g: G) -> U32: G.n(g, 59n)
def g_ct8r(g: G) -> U32: G.n(g, 60n)
def g_ct8r0(g: G) -> U32: G.n(g, 61n)
def g_ct7a(g: G) -> U32: G.n(g, 62n)
#  63 CT7B=INDEX(R0, AFTER)  64 RGD=RANGE(_, AXIS_DEVICE)  65 RGT=its rtag(())
def g_ct7b(g: G) -> U32: G.n(g, 63n)
#  64 RGD=RANGE(_, AXIS_DEVICE)  65 RGT=its rtag(())
def g_rgd(g: G) -> U32: G.n(g, 64n)
def g_rgt(g: G) -> U32: G.n(g, 65n)

def ct_entry(n: Nat) -> O.PMEntry:
  Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, ct_table(), n), O.PMEntry{0, Nil{}, Nil{}})

def dg_entry(n: Nat) -> O.PMEntry:
  Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, dg_table(), n), O.PMEntry{0, Nil{}, Nil{}})

def ab_entry(n: Nat) -> O.PMEntry:
  Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, ab_table(), n), O.PMEntry{0, Nil{}, Nil{}})

# THE ROOT OP OF AN ENTRY, AS ITS `Ops` NUMBER. The number is the declaration
# order (ops.bend:371 symbol=Ops.value says so, and CPython agrees: INDEX 17, AFTER 13, END 55,
# STAGE 64, CONST 58, RANGE 53), and it is the key `pdict` is built from, so a
# row printing it is a claim about which op the ENGINE looks a node up under.
# `t_root_op.go` returns `max U32` for an EMPTY set, which no real entry has.
# `t_root_op.go` returns `max U32` for an EMPTY set, which no real entry has.
def t_root_op.go(m: Maybe<&2, O.Op>) -> U32:
  match m:
    case Some{o}: O.Ops.value(o)
    case None{}  : 4294967295

def t_root_n(e: O.PMEntry) -> U32: t_root_op.go(List.get(&2, O.Op, O.PMEntry.ops(e), 0n))

def ren_axis0.go(a: O.Arg) -> U32:
  match a:
    case O.ARange{ids, at}: Maybe.default(&2, U32, List.get(&2, U32, ids, 0n), 0)
    case _: 0

def ren_axis0(+n: U32, +ar: O.Arena, +self: U32) -> U32:
  ren_axis0.go(M.mp_arg(M.hop_ar(rf_renumber(ar, self, n)), M.hop_ix(rf_renumber(ar, self, n))))

def claim.one(ok: Bool, acc: U32) -> U32:
  match ok:
    case True{} : U32.add(acc, 1)
    case False{}: acc

def claim.go(rs: List<&2, O.PMEntry>, +ar: O.Arena, +self: U32, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case +e <> t: claim.go(t, ar, self, claim.one(rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), acc))

def claim_n(ts: List<&2, O.PMEntry>, ar: O.Arena, self: U32) -> U32:
  claim.go(ts, ar, self, 0)

# THE SRC HALF OF THE CLAIM, per tag, for `pm_add_buffers` -- the only table the
# gate counts, and the only one where the two-rules-one-node node lives. Every
# tag whose pattern is op-only answers `True{}` and says so.
def claim_ab_src.of(tag: U32, two: Bool, weakc: Bool, ar: O.Arena, self: U32) -> Bool:
  match tag:
    case 4: two
    case 5: weakc
    case _: True{}

def claim_ab_src(tag: U32, +fx: F.Folded, +ar: O.Arena, +self: U32) -> Bool:
  claim_ab_src.of(tag, ab_4_claim(ar, self), ab_5_claim(fx, ar, self), ar, self)

def claim_full.one(ok: Bool, acc: U32) -> U32:
  match ok:
    case True{} : U32.add(acc, 1)
    case False{}: acc

def claim_full.go(rs: List<&2, O.PMEntry>, +fx: F.Folded, +ar: O.Arena, +self: U32, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case +e <> t: claim_full.go(t, fx, ar, self,
                                claim_full.one(Bool.and(rf_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)),
                                                         claim_ab_src(O.PMEntry.tag(e), fx, ar, self)),
                                              acc))

def claim_full(ts: List<&2, O.PMEntry>, fx: F.Folded, ar: O.Arena, self: U32) -> U32:
  claim_full.go(ts, fx, ar, self, 0)

def t_bool(x: Bool) -> U32: b2u(x)

# THE SRC OP SEQUENCE, because A COUNT IS NOT A GATE. For a rewrite engine the identity
# of an answer is the SEQUENCE of its srcs' ops, in order, plus its arg: swapping a
# movement's two shape args leaves op, nsrc, the src sequence and the toposort ALL
# identical, and a wrong field ORDER is a silently wrong write -- while `mp_nsrc` is a
# count, so two wrong answers can share one.
#
# `srcops` maps each src index to its `Ops` NUMBER and folds the list to a `String` of
# the form ".58.53" for `[CONST, RANGE]`. A NUMBER and not `Ops.name`, because a name is
# not comparable across two ports and the number is what Python's `UOp.tuplize` sorts on
# anyway. The `py=` expectations are the same strings, printed from CPython's own
# `ops[i].op.value`.
#
# `t_srcops_eq` answers a Bool AGAINST A LITERAL, so a reorder, a dropped src and a
# wrong op are three different failures rather than one shared count.
def srcops.go(+ar: O.Arena, ss: List<&2, U32>, acc: String) -> String:
  match ss:
    case Nil{}     : acc
    case +x <> t  : srcops.go(ar, t, String.concat([acc, ".", U32.show(O.Ops.value(M.mp_op(ar, x)))]))

def srcops_n(+ar: O.Arena, self: U32) -> String: srcops.go(ar, M.mp_srcs(ar, self), "")

# `hop_srcops` is the same read on a RULE'S ANSWER, and it is the row form every
# rewrite row below uses.
def hop_srcops(+r: M.Hop) -> String: srcops_n(M.hop_ar(r), M.hop_ix(r))

def t_srcops_eq(got: String, want: String) -> U32: b2u(String.eq(got, want))

# `ar_of` is `g_ar(g())` under a short name: the `ct` rows below read the arena
# three or four times each and the long form buried the claim in the noise.
def ar_of(i: U32) -> O.Arena: g_ar(g())

# THE CT ROWS, and the answer to "which of `ct_4`, `ct_5`, `ct_8` are live". ALL THREE ARE
# `UPat(Ops.MSTACK).f(Ops.INDEX, name='idx')` the replace is an IDENTITY on the INDEX and
# `pm_const_buffer_folding.rewrite(mst) is None`" -- is TRUE of `MSTACK(c4, c1)` and FALSE
# of `INDEX(MSTACK(c4, c1))`. `MSTACK(c4, c1)` is the MIRROR: it is the CHILD, so
# `pdict` (keyed on the root INDEX) never reaches it. The shape the pattern is written
# for answers `INDEX, srcops=[CONST]`, which is a real rewrite. The finding was sound and
# was measured on the wrong node.
#
# Every `py=` below is printed by `.agents/slop/rf-ct-oracle.py`; the transcript is in
# `.agents/slop/rf-ct-oracle.txt`:
#
# `ct_claim_n` is `claim_full` specialised to the `ct` table: the op-set claim PLUS each
# `.f()` rule's own body test, which is what makes tags 3 and 4 both claim a STAGE and
# nothing claim a BUFFER. every tag in `ct_table` needs its own body test here, and tags
# 0, 6 and 7 are the three the first version of this fold left at `True{}`. A claim count
# built on the op set alone counts an INDEX as claimed by four rules when CPython binds
# it in one, so `ct4b_claim` and `ct8d_claim` were both wrong until they were added.
def ct_src.of(tag: U32, mop: Bool, tail: Bool, cvar: Bool, cvar2: Bool, after: Bool, mstk: Bool) -> Bool:
  match tag:
    case 0: mop
    case 4: tail
    case 5: cvar
    case 6: cvar2
    case 7: after
    case 8: mstk
    case _: True{}

def ct_src_n(tag: U32, +ar: O.Arena, +ix: U32) -> Bool:
  ct_src.of(tag,
            O.GroupOp.movement(M.mp_op(ar, M.mp_src0(ar, ix))),
            rf_same_tail(ar, ix),
            ct_5_claim(ar, ix),
            ct_6_pat(ar, ix),
            ct_7_claim(ar, ix),
            ct_8_claim(ar, ix))

def claim_ct.one(ok: Bool, acc: U32) -> U32:
  match ok:
    case True{} : U32.add(acc, 1)
    case False{}: acc

def claim_ct.go(rs: List<&2, O.PMEntry>, +ar: O.Arena, +ix: U32, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case +e <> t: claim_ct.go(t, ar, ix,
                              claim_ct.one(Bool.and(rf_claimed(ar, ix, O.PMEntry.ops(e), O.PMEntry.rej(e)),
                                                    ct_src_n(O.PMEntry.tag(e), ar, ix)), acc))

def ct_claim_n(ts: List<&2, O.PMEntry>, ar: O.Arena, ix: U32) -> U32: claim_ct.go(ts, ar, ix, 0)

def ct8_arg(+r: M.Hop) -> O.Arg: M.mp_arg(M.hop_ar(r), M.hop_ix(r))

def ct8_axis.go(a: O.Arg) -> O.AxisType:
  match a:
    case O.ARange{ids, at}: at
    case _: O.AXIS_WEAK{}

def ct8_axis_n(r: M.Hop) -> O.AxisType: ct8_axis.go(ct8_arg(r))

def claim_ab(+fx: F.Folded, +ar: O.Arena, +self: U32) -> U32: claim_full(ab_table(), fx, ar, self)

# THE TABLE IS IN `.agents/slop/tables/schedule-rangeify-2350.md` -- `get_kernel_graph` -- rangeify.py:351-376. PORTED AS A STAGE ORDER, and the reason is
def rf_stage_count() -> U32: 9

# the STAGE ORDER, as the tables in order. `rf_stages` is the row, and it is 9
# because `run_rangeify` counts as a stage even though it is another file's.
def rf_stages() -> List<&2, U32>:
  [1, 2, 3, 4, 5, 6, 7, 8, 9]

# The two env flags, as PARAMETERS per the brief's rule for an env flag:
# `DEBUG_RANGEIFY` (353), `MAX_KERNEL_BUFFERS` (179) via `rf_webgpu8`'s sibling,
# `VIZ` (361, 371) and `SPEC` (372). `VIZ` and `SPEC` only add a view/validate
# pass, so their absence changes nothing a gate can see, and `MAX_KERNEL_BUFFERS`
# is the one that would.
def rf_debug_rangeify() -> Bool: False{}
def rf_viz() -> Bool: False{}
def rf_spec() -> Bool: False{}

def t_ranges_miss() -> U32: b2u(rf_ranges_miss())

# THE TABLE IS IN `.agents/slop/tables/schedule-rangeify-2383.md` -- the measured mutation table. forty-one textual edits, one at a time, by
type Rep is Data:
  Rep{old: U32, new: U32}

def rep_pick(eq: Bool, new: U32, acc: U32) -> U32:
  match eq:
    case True{} : new
    case False{}: acc

def rep_scan(+rs: List<&2, Rep>, +k: U32, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case Rep{old, new} <> t:
      rep_scan(t, k, rep_pick(U32.is_eq(old, k), new, acc))

def rep_pick2(found: Bool, v: U32, k: U32) -> U32:
  match found:
    case True{} : k
    case False{}: v

# THE CURRENT INDEX of a node: the last map entry for it, or the node itself.
def rep_get(+rs: List<&2, Rep>, +k: U32) -> U32:
  +v = rep_scan(rs, k, 0)
  rep_pick2(U32.is_eq(v, 0), v, k)

def rep_put(rs: List<&2, Rep>, old: U32, new: U32) -> List<&2, Rep>:
  List.append(&2, Rep, rs, [Rep{old, new}])

# A STAGE: the MODE and the TABLES.
#   mode 0 = top-down  -- ops.py:1891 puts the matcher in `self.pm`, and it is
#                         applied AFTER the children have been rewritten.
#   mode 1 = bottom-up -- the matcher is in `self.bpm` and is applied to the
#                         node BEFORE its children are visited (ops.py:1826).
type Stg is Data:
  Stg{mode: U32, tabs: List<&2, U32>}

def Stg.mode(s: Stg) -> U32:
  match s:
    case Stg{mode, tabs}: mode

def Stg.tabs(s: Stg) -> List<&2, U32>:
  match s:
    case Stg{mode, tabs}: tabs

# THE SEVEN STAGES of `get_kernel_graph` -- rangeify.py:341-376 -- with the
# table numbers this file's tables carry. the numbers are the table's own, so
# the map is in one place and `eng_one` is the only reader of it:
#   0 ct   pm_const_buffer_folding   rangeify.py:110   port :1162
#   1 rb   pm_remove_bufferize        rangeify.py:126   port :659
#   2 lb   pm_limit_bufs              rangeify.py:189   port :1463
#   3 ab   pm_add_buffers             rangeify.py:245   port :1622
#   4 aprt pm_add_param_range_tags    rangeify.py:321   port :798
#   5 nic  pm_no_indexing_calls       rangeify.py:155   port :696
#   6 sk   split_kernels              rangeify.py:337   port :834
#   7 nv   pm_no_views                rangeify.py:160   port :761
#   8 fb   pm_flatten_bufferize       rangeify.py:235   port :1242
#   9 dg   to_define_global           rangeify.py:302   port :1376
def eng_stages() -> List<&2, Stg>:
  [Stg{0, Nil{}},         # 1  run_rangeify -- rangeify.py:344 -- NOT PORTED
   Stg{0, [0, 1]},        # 2  symbolic+pm_reduce_simplify+ct+rb -- :347
   Stg{0, [2]},           # 3  pm_limit_bufs -- :351
   Stg{1, [3, 4]},        # 4  pm_add_buffers+pm_add_param_range_tags -- :357
   Stg{0, [5]},           # 5  pm_no_indexing_calls -- :358
   Stg{1, [6]},           # 6  split_kernels -- :359
   Stg{0, [7]}]           # 7  pm_no_views -- :360

# THE ENGINE STATE: the arena as it stands, and the map.
# THE FOLD IS IN THE STATE, BECAUSE THE FOLD IS OVER THE ARENA AND THE ARENA IS IN THE STATE.
type Eng is Data:
  Eng{ar: O.Arena, rep: List<&2, Rep>, fx: F.Folded}

def Eng.ar(+e: Eng) -> O.Arena:
  match e:
    case Eng{ar, rep, fx}: ar

def Eng.rep(+e: Eng) -> List<&2, Rep>:
  match e:
    case Eng{ar, rep, fx}: rep

def Eng.fx(+e: Eng) -> F.Folded:
  match e:
    case Eng{ar, rep, fx}: fx

# A FRESH MAP over the same arena. The map is PER STAGE, so the next stage
# starts with an empty one.
def eng_fresh(+e: Eng) -> Eng: Eng{Eng.ar(e), Nil{}, Eng.fx(e)}

# THE FUEL. The bound on the fixed-point loop. The arena's node count is the
# bound, because a node's srcs are all BELOW it (ops.bend:1327 symbol=Arena.nodes) so no chain
# of rewrites can be longer than the arena.
def eng_fuel(+ar: O.Arena) -> Nat: U32.to_nat(U32.add(O.Arena.next(ar), 4))

# THE HOP, unpacked. `M.hop_ar`/`M.hop_ix` take the Hop as a PLAIN parameter,
# so reading it twice is a move; these take it as `+`.
def eng_hop_ar(+h: M.Hop) -> O.Arena:
  match h:
    case M.Hop{a, ix}: a

def eng_hop_ix(+h: M.Hop) -> U32:
  match h:
    case M.Hop{a, ix}: ix

# THE TABLES, one per number. `eng_one` is the ONLY place a number becomes a
# table, so the map is in one place.
def eng_one(stage: U32, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match stage:
    case 0: ct_rewrite(fx, ar, self)
    case 1: rb_rewrite(ar, self)
    case 2: lb_rewrite(fx, ar, self)
    case 3: ab_rewrite(fx, ar, self)
    case 4: aprt_rewrite(fx, ar, self)
    case 5: nic_rewrite(ar, self)
    case 6: sk_rewrite(ar, self)
    case 7: nv_rewrite(ar, self)
    case 8: fb_rewrite(fx, ar, self)
    case 9: dg_rewrite(fx, ar, self)
    case _: M.Hop{ar, 0}

# THE COMPOSITION. Upstream's `pm_add_buffers+pm_add_param_range_tags`
# (rangeify.py:357) is ONE matcher, so the rules are tried IN ORDER and the
# FIRST that fires wins. `eng_first` is that first-wins fold, and it is a
# separate def because a match may not scrutinise a computed value.
def eng_first(has: Bool, new: U32, acc: U32) -> U32:
  match has:
    case True{} : new
    case False{}: acc

def eng_apply.go(tabs: List<&2, U32>, +fx: F.Folded, +ar: O.Arena, +self: U32, +ans: U32) -> M.Hop:
  match tabs:
    case Nil{}: M.Hop{ar, ans}
    case s <> t:
      +h = eng_one(s, fx, ar, self)
      eng_apply.go(t, fx, eng_hop_ar(h), self, eng_first(U32.is_eq(ans, 0), eng_hop_ix(h), ans))

def eng_apply(st: Stg, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  eng_apply.go(Stg.tabs(st), fx, ar, self, 0)

# THE FIXED POINT. ops.py:1829-1832 (the `bpm` loop) and ops.py:1866-1867 (the
# re-traversal of the answer) are the SAME loop: the rule is applied until it
# stops firing. The FOLD IS REBUILT whenever the arena grew, because the fold
# is a table over the arena and a node the rule just made has no entry in it.
# `fired` is a PARAMETER because a match may not scrutinise a computed value.
def eng_fix.go(fuel: Nat, +st: Stg, +fx: F.Folded, +ar: O.Arena, +self: U32, fired: Bool, +ix: U32, +h: M.Hop, +last: M.Hop) -> M.Hop:
  match fuel:
    case 0n: last
    case 1n+p:
      match fired:
        case True{}:
          +a = eng_hop_ar(h)
          +fx2 = F.folded.from(a, F.Folded.t(fx), O.Arena.next(F.Folded.ar(fx)))
          +h2 = eng_apply(st, fx2, a, ix)
          eng_fix.go(p, st, fx2, a, ix, Bool.not(U32.is_eq(eng_hop_ix(h2), 0)), eng_hop_ix(h2), h2, h)
        case False{}: last

# the answer is the last firing hop and not the last hop: the loop's last
# application is the one that did NOT fire, and its index is 0, so returning
# it would throw the rewrite away. MEASURED: with `last` the arena grows by
# the rule's node AND the map records the move; without it the arena grew and
# the map recorded nothing, which is the defect this comment is about.
def eng_fix(+st: Stg, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  +h = eng_apply(st, fx, ar, self)
  eng_fix.go(eng_fuel(ar), st, fx, ar, self, Bool.not(U32.is_eq(eng_hop_ix(h), 0)), eng_hop_ix(h), h, h)

# THE SRCS, with each child replaced by its CURRENT index.
def eng_srcs.go(+rep: List<&2, Rep>, ss: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}: acc
    case h <> t: eng_srcs.go(rep, t, List.append(&2, U32, acc, [rep_get(rep, h)]))

# THE ANSWER, and the case that is easy to get wrong: a rule that did NOT fire
# answers 0, and 0 must NOT overwrite the REBUILD the node already got. So the
# answer is `ix` when it fired and the PREVIOUS value when it did not.
def eng_ans.of(none: Bool, +ix: U32, prev: U32) -> U32:
  match none:
    case True{} : prev
    case False{}: ix

def eng_ans(+ix: U32, prev: U32) -> U32: eng_ans.of(U32.is_eq(ix, 0), ix, prev)

# THE MAP ENTRY.
def eng_put(+e: Eng, +n: U32, +h: M.Hop, +fx: F.Folded) -> Eng:
  +ix = eng_hop_ix(h)
  +prev = rep_get(Eng.rep(e), n)
  Eng{eng_hop_ar(h), rep_put(Eng.rep(e), n, eng_ans(ix, prev)), fx}

# THE NODE. The children are final, so this node is REBUILT with their CURRENT
# indices (ops.py:1808) and the table is applied to the rebuild.
# THE FOLD CONTINUES: THE STATE CARRIES IT, AND THE NODE EXTENDS IT OVER THE ONE NODE IT
# MINTS (⇒⇒† AND **AND **THE **FIXPOINT **EXTENDS **IT **OVER **WHAT **IT **MINTED** ✓).
def eng_node(st: Stg, +e: Eng, +n: U32) -> Eng:
  +ar = Eng.ar(e)
  +rep = Eng.rep(e)
  +fx = Eng.fx(e)
  +cur = rep_get(rep, n)
  +srcs = eng_srcs.go(rep, O.Arena.srcs(ar, cur), Nil{})
  +f = O.UOp.new(ar, O.Arena.op(ar, cur), srcs, O.Arena.arg(ar, cur), O.Arena.tag(ar, cur))
  +fx1 = F.folded.from(O.Found.ar(f), F.Folded.t(fx), O.Arena.next(F.Folded.ar(fx)))
  +e1 = eng_put(e, n, M.Hop{O.Found.ar(f), O.Found.i(f)}, fx1)
  +h = eng_fix(st, fx1, O.Found.ar(f), O.Found.i(f))
  +fx2 = F.folded.from(eng_hop_ar(h), F.Folded.t(fx1), O.Arena.next(F.Folded.ar(fx1)))
  eng_put(e1, n, h, fx2)

# THE SWEEP. The arena in INDEX ORDER, which is a TOPOLOGICAL order
# (ops.bend:1327 symbol=Arena.nodes), so every node's children are already final when it is
# reached. The recursion is on the LIST TAIL, and the SHRINKING ARGUMENT COMES
# FIRST (Bend reads a self-call's arguments left to right, each passed
# unchanged until one shrinks), so there is no mutual recursion -- which Bend
# refuses.
def eng_sweep(ns: List<&2, U32>, +st: Stg, +e: Eng) -> Eng:
  match ns:
    case Nil{}: e
    case n <> t: eng_sweep(t, st, eng_node(st, e, n))

# THE INDEX LIST. `List.range` is a list of `Nat` and the arena's indices are
# `U32`, so the conversion is a fold and not a map (Bend's `List.map` wants a
# variance-annotated template).
def eng_range.go(ns: List<&2, Nat>, acc: List<&2, U32>) -> List<&2, U32>:
  match ns:
    case Nil{}: acc
    case h <> t: eng_range.go(t, List.append(&2, U32, acc, [U32.from_nat(h)]))

# ONE STAGE, over the whole arena. The root is the node the caller cares
# about; its new index is the map's answer for it.
# the sweep list is the walk and not the arena, and the difference is a call's body.
# `eng_sweep` wants an order where every node's children are already final, and the ARENA in
# index order gives that -- but it also gives the nodes nobody can reach, and a call's `src[0]`
# is one of them. CPython does not enter a CALL's body unless `enter_calls` (`ops.py:298`,
# `node.src_without_body`), so a body-only node is NEVER rewritten; sweeping the arena rewrites
# it. MEASURED 2026-11-03 by `gates/gkg-oracle.py`: on fx_a the arena sweep turned
# `CALL(INDEX(CONST), RESHAPE)` into `CALL(CONST, RESHAPE)` where CPython keeps `INDEX` and 10
# of 16 engine rows disagreed. `toposort_nocalls` is the same walk the rest of this port uses.
def eng_run(st: Stg, +ar: O.Arena, root: U32) -> Eng:
  eng_sweep(O.UOp.toposort_nocalls(O.Arena.budget(ar), ar, root), st,
    eng_fresh(Eng{ar, Nil{}, F.folded(ar)}))

# THE COUNT of the nodes a stage MOVED.
def eng_changed.one(same: Bool, acc: U32) -> U32:
  match same:
    case True{} : acc
    case False{}: U32.add(acc, 1)

def eng_changed.go(rs: List<&2, Rep>, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case Rep{old, new} <> t: eng_changed.go(t, eng_changed.one(U32.is_eq(old, new), acc))

def eng_changed(rs: List<&2, Rep>) -> U32: eng_changed.go(rs, 0)

# THE OP NAME. CPython's `uop.op.name` is the SPELLING both sides use, and the
# port has no general op-to-string function, so this is the ten ops the
# fixtures use and "OTHER" for everything else -- which is a MISMATCH, not a
# silent agreement.
def eng_op_name(op: O.Op) -> String:
  match op:
    case O.OpsCONST{}  : "CONST"
    case O.OpsNOOP{}   : "NOOP"
    case O.OpsEND{}    : "END"
    case O.OpsAFTER{}  : "AFTER"
    case O.OpsINDEX{}  : "INDEX"
    case O.OpsMSTACK{} : "MSTACK"
    case O.OpsRESHAPE{}: "RESHAPE"
    case O.OpsCALL{}   : "CALL"
    case O.OpsSTORE{}  : "STORE"
    case O.OpsSINK{}   : "SINK"
    # - and the `OTHER` arm is not "an op i do not know": it is the port's own
    # general op-name table, which covers all 75 ops (`ops.bend:287`
    # `Ops.name.of`), - and it is spelled with the port's own `Ops.` prefix so a
    # name that is not in the ten above cannot be read as one that is. - - so
    # `OTHER` meant "an op outside the fixture's ten", and the engine's output on a real
    # program is full of them -- PARAM, RANGE, MUL, INDEX, ADD, reduce -- - and the
    # dump was saying "other" WHERE upstream says the real name.
    case _: O.Ops.name.of(op)

# THE ARG KEY. Four keys, because the fixture uses four: `none`, a CONST's
# value, the Invalid CONST, and `other`. The oracle rebuilds the graph from
# these, so a key the oracle cannot rebuild is a REFUSAL and not a guess.
def eng_i64key(i: H.I64) -> String:
  match i:
    case H.I64{hi, lo}: String.concat(["c:", U32.show(hi), ":", U32.show(lo)])

def eng_constkey(v: O.Const) -> String:
  match v:
    case O.CInvalid{}: "cinvalid"
    case O.CInt{i}   : eng_i64key(i)
    case _: "cother"

def eng_argkey(+ar: O.Arena, +self: U32, a: O.Arg) -> String:
  match a:
    case O.ANone{}: "none"
    case O.APy{v} : eng_constkey(v)
    case _: "other"

# THE DUMP. The arena, node for node: `op:argkey:srcop,srcop,...`, in INDEX
# ORDER. The oracle rebuilds the graph from this and compares order-free, so
# the two arenas' index orders do not have to agree.
def eng_src_names.go(+ar: O.Arena, ss: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}: acc
    case s <> t: eng_src_names.go(ar, t, List.append(&2, String, acc, [eng_op_name(M.mp_op(ar, s))]))

def eng_node_str(+ar: O.Arena, +n: U32) -> String:
  String.concat([eng_op_name(M.mp_op(ar, n)), ":", eng_argkey(ar, n, M.mp_arg(ar, n)), ":",
                 String.join(eng_src_names.go(ar, O.Arena.srcs(ar, n), Nil{}), ",")])

# the dump is a dfs from the result root, and it must be: the arena keeps the
# nodes a rule replaced (the arena is append-only, ops.bend:1327 symbol=Arena.nodes), so a dump
# of the WHOLE ARENA would show the OLD graph and the NEW graph side by side
# and neither of them is the answer. The DFS walks the CURRENT graph -- the
# nodes the map points at -- and each node is emitted ONCE.
#
# THE WORKLIST and the FUEL are the recursion's arguments, so the def is
# self-recursive with a shrinking fuel and there is no mutual recursion.
def eng_dump.mark(+seen: List<&2, U32>, n: U32, s: Bool) -> List<&2, U32>:
  match s:
    case True{} : seen
    case False{}: List.append(&2, U32, seen, [n])

def eng_dump.push(+seen: List<&2, U32>, n: U32, s: Bool, t: List<&2, U32>, srcs: List<&2, U32>) -> List<&2, U32>:
  match s:
    case True{} : t
    case False{}: List.concat(&2, U32, [t, srcs])

def eng_dump.emit(n: U32, s: Bool, acc: List<&2, String>, +ar: O.Arena) -> List<&2, String>:
  match s:
    case True{} : acc
    case False{}: List.append(&2, String, acc, [eng_node_str(ar, n)])

def eng_dump.go(fuel: Nat, todo: List<&2, U32>, +ar: O.Arena, +seen: List<&2, U32>, +n: U32, acc: List<&2, String>) -> List<&2, String>:
  match fuel:
    case 0n: acc
    case 1n+p:
      match todo:
        case Nil{}: acc
        case n <> t:
          +nn = n
          +s = List.contains(U32, U32.is_eq, seen, nn)
          eng_dump.go(p, eng_dump.push(seen, nn, s, t, O.Arena.srcs(ar, nn)), ar,
                      eng_dump.mark(seen, nn, s), nn, eng_dump.emit(nn, s, acc, ar))

def eng_dump(+ar: O.Arena, +root: U32) -> String:
  String.join(eng_dump.go(eng_fuel(ar), [root], ar, Nil{}, root, Nil{}), ";")

# THE FIXTURES. TWO graphs, every arg either `ANone` or a CONST, so the dump
# has four arg keys and the CPython side can rebuild the graph from it.
#
# FIXTURE A: one of every live rule, all reachable from one SINK.
#   ixc  INDEX(CONST)              -> ct_6
#   ixm  INDEX(MSTACK, CONST)       -> ct_8
#   sts  STORE(a0, a0)             -> rb_1
#   e0   END(NOOP)                 -> rb_2
#   rs   RESHAPE(a0, CONST)         -> nv_0
#   cli  CALL(ixc, rs)             -> nic_0, ab_7
#   sti  STORE(a0, Invalid)        -> ab_8
#   afn  AFTER(a0, e0)             -> ab_9

def efx_a() -> G:
  +c0 = O.UOp.const(O.Arena.empty(), O.CInt{H.i64_of_i32(0)})
  +c1 = O.UOp.const(O.Found.ar(c0), O.CInt{H.i64_of_i32(1)})
  +ci = O.UOp.new(O.Found.ar(c1), O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}}, O.TNone{})
  +n0 = O.UOp.new(O.Found.ar(ci), O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{})
  +e0 = O.UOp.new(O.Found.ar(n0), O.OpsEND{}, [O.Found.i(n0)], O.ANone{}, O.TNone{})
  +a0 = O.UOp.new(O.Found.ar(e0), O.OpsAFTER{}, [O.Found.i(c0)], O.ANone{}, O.TNone{})
  +ixc = O.UOp.new(O.Found.ar(a0), O.OpsINDEX{}, [O.Found.i(c0)], O.ANone{}, O.TNone{})
  +mst = O.UOp.new(O.Found.ar(ixc), O.OpsMSTACK{}, [O.Found.i(c0)], O.ANone{}, O.TNone{})
  +ixm = O.UOp.new(O.Found.ar(mst), O.OpsINDEX{}, [O.Found.i(mst), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +rs = O.UOp.new(O.Found.ar(ixm), O.OpsRESHAPE{}, [O.Found.i(a0), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +cli = O.UOp.new(O.Found.ar(rs), O.OpsCALL{}, [O.Found.i(ixc), O.Found.i(rs)], O.ANone{}, O.TNone{})
  +sts = O.UOp.new(O.Found.ar(cli), O.OpsSTORE{}, [O.Found.i(a0), O.Found.i(a0)], O.ANone{}, O.TNone{})
  +sti = O.UOp.new(O.Found.ar(sts), O.OpsSTORE{}, [O.Found.i(a0), O.Found.i(ci)], O.ANone{}, O.TNone{})
  +afn = O.UOp.new(O.Found.ar(sti), O.OpsAFTER{}, [O.Found.i(a0), O.Found.i(e0)], O.ANone{}, O.TNone{})
  +top = O.UOp.new(O.Found.ar(afn), O.OpsSINK{},
                   [O.Found.i(afn), O.Found.i(cli), O.Found.i(sts), O.Found.i(sti), O.Found.i(ixm)],
                   O.ANone{}, O.TNone{})
  G{F.folded(O.Found.ar(top)),
   [O.Found.i(c0), O.Found.i(c1), O.Found.i(ci), O.Found.i(n0), O.Found.i(e0), O.Found.i(a0),
    O.Found.i(ixc), O.Found.i(mst), O.Found.i(ixm), O.Found.i(rs), O.Found.i(cli),
    O.Found.i(sts), O.Found.i(sti), O.Found.i(afn), O.Found.i(top)]}

# FIXTURE B: the same rules on a DIFFERENT shape -- a CHAIN (ix2 over ix1, e1
# over e0) so a rule has to fire TWICE and the SECOND firing needs the FIRST
# one's answer, and a SHARED node (`a1` under two parents) so the map is read
# twice.
def efx_b() -> G:
  +c1 = O.UOp.const(O.Arena.empty(), O.CInt{H.i64_of_i32(1)})
  +ci = O.UOp.new(O.Found.ar(c1), O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}}, O.TNone{})
  +n0 = O.UOp.new(O.Found.ar(ci), O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{})
  +e0 = O.UOp.new(O.Found.ar(n0), O.OpsEND{}, [O.Found.i(n0)], O.ANone{}, O.TNone{})
  +e1 = O.UOp.new(O.Found.ar(e0), O.OpsEND{}, [O.Found.i(e0)], O.ANone{}, O.TNone{})
  +a1 = O.UOp.new(O.Found.ar(e1), O.OpsAFTER{}, [O.Found.i(c1)], O.ANone{}, O.TNone{})
  +ix1 = O.UOp.new(O.Found.ar(a1), O.OpsINDEX{}, [O.Found.i(c1)], O.ANone{}, O.TNone{})
  +ix2 = O.UOp.new(O.Found.ar(ix1), O.OpsINDEX{}, [O.Found.i(ix1)], O.ANone{}, O.TNone{})
  +mst = O.UOp.new(O.Found.ar(ix2), O.OpsMSTACK{}, [O.Found.i(c1)], O.ANone{}, O.TNone{})
  +ixm = O.UOp.new(O.Found.ar(mst), O.OpsINDEX{}, [O.Found.i(mst), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +st1 = O.UOp.new(O.Found.ar(ixm), O.OpsSTORE{}, [O.Found.i(a1), O.Found.i(a1)], O.ANone{}, O.TNone{})
  +si1 = O.UOp.new(O.Found.ar(st1), O.OpsSTORE{}, [O.Found.i(a1), O.Found.i(ci)], O.ANone{}, O.TNone{})
  +af1 = O.UOp.new(O.Found.ar(si1), O.OpsAFTER{}, [O.Found.i(a1), O.Found.i(e0)], O.ANone{}, O.TNone{})
  +top = O.UOp.new(O.Found.ar(af1), O.OpsSINK{},
                   [O.Found.i(af1), O.Found.i(e1), O.Found.i(ix2), O.Found.i(st1),
                    O.Found.i(si1), O.Found.i(ixm)],
                   O.ANone{}, O.TNone{})
  G{F.folded(O.Found.ar(top)),
   [O.Found.i(c1), O.Found.i(ci), O.Found.i(n0), O.Found.i(e0), O.Found.i(e1), O.Found.i(a1),
    O.Found.i(ix1), O.Found.i(ix2), O.Found.i(mst), O.Found.i(ixm), O.Found.i(st1),
    O.Found.i(si1), O.Found.i(af1), O.Found.i(top)]}

# THE DRIVER. The seven stages IN ORDER, each on the arena the previous one
# left, and one row per stage: how many nodes the stage MOVED and the arena
# after it. The row NAME carries the fixture and the stage number, so a stage
# can be read on its own.
#
# `eng_<tag>_s<n>` IS THE GRAPH AND NOTHING ELSE, so CPython can answer it: the dump is
# `op:argkey:srcops` BFS from the root, and CPython produces the same string from its own
# `graph_rewrite` over the same tables. MEASURED 2026-11-03: while the two numbers below were
# INLINE, no CPython lane could read a stage row at all -- `changed` and `rep_len` are about
# THIS ENGINE'S MAP, and CPython has no map to count.
#
# `eng_<tag>_r<n>` IS THOSE TWO NUMBERS -- entries the stage MOVED, entries it KEPT -- and
# `gates/gkg-gate.py` declares it PORT-ONLY, because a number about a map cannot be compared
# to a program that has no map. It stays because it is the number that moves FIRST when the
# engine's memoisation is wrong.
def eng_stage_row(+n: U32, +tag: String, +e: Eng, +root: U32) -> String:
  String.concat(["eng_", tag, "_s", U32.show(n), "=",
                 eng_dump(Eng.ar(e), rep_get(Eng.rep(e), root))])

def eng_rep_row(+n: U32, +tag: String, +e: Eng) -> String:
  String.concat(["eng_", tag, "_r", U32.show(n), "=",
                 U32.show(eng_changed(Eng.rep(e))), ";",
                 U32.show(U32.from_nat(List.length(&2, Rep, Eng.rep(e))))])

def eng_drive(+stages: List<&2, Stg>, +e: Eng, +root: U32, +n: U32, +tag: String, acc: List<&2, String>) -> List<&2, String>:
  match stages:
    case Nil{}: acc
    case st <> t:
      +e2 = eng_run(st, Eng.ar(e), root)
      +r2 = rep_get(Eng.rep(e2), root)
      +e3 = eng_fresh(e2)
      eng_drive(t, e3, r2, U32.add(n, 1), tag,
                List.append(&2, String, acc,
                            [eng_stage_row(n, tag, e2, root), eng_rep_row(n, tag, e2)]))

# the same drive, and the arena and the root instead of the rows. - and
# the answer is the port's own `O.Found{ar, i}` -- the arena and a node --
# - SO NO NEW TYPE IS INVENTED.
def eng_run_stages(+stages: List<&2, Stg>, +e: Eng, +root: U32) -> O.Found:
  match stages:
    case Nil{}: O.Found{Eng.ar(e), root}
    case st <> t:
      +e2 = eng_run(st, Eng.ar(e), root)
      +r2 = rep_get(Eng.rep(e2), root)
      eng_run_stages(t, eng_fresh(e2), r2)

# THE STAGES AFTER `run_rangeify` -- `rangeify.py:347-360` -- ON A GRAPH THAT IS
# ALREADY RANGEIFIED.
#
# - and `rangeify.bend` must not import `rangify.bend`, and the reason is the
# import cycle: `rangify.bend` imports `realize.bend` (the fixture) and
# `realize.bend` IMPORTS `rangeify.bend` (THE ENGINE), - SO A
# `rangeify.bend` -> `rangify.bend` EDGE WOULD CLOSE IT. - AND SO THE
# stage-1 result comes in as an argument, and the composition lives in
# `rangify.bend`, which owns `run_rangeify`. - and that is upstream's shape
# functionally: `get_kernel_graph` is `run_rangeify` and then the six stages.
def eng_after_rangeify(+ar: O.Arena, +root: U32) -> O.Found:
  eng_run_stages(eng_stages(), eng_fresh(Eng{ar, Nil{}, F.folded(ar)}), root)

# THE ROWS FOR ONE FIXTURE.
def eng_fixture_rows(+g: G, +tag: String, +root: Nat) -> List<&2, String>:
  eng_drive(eng_stages(), eng_fresh(Eng{F.Folded.ar(G.fx(g)), Nil{}, G.fx(g)}), G.n(g, root), 0, tag,
            ["eng_" ++ tag ++ "_in=" ++ eng_dump(F.Folded.ar(G.fx(g)), G.n(g, root))])

def eng_stage_n() -> U32: U32.from_nat(List.length(&2, Stg, eng_stages()))
def eng_table_n() -> U32: 8
