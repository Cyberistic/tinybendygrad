# tinybendygrad/codegen/__init__.bend -- port of tinygrad/codegen/__init__.py
#

# STATUS. `walk_rewrite` (the MLIR-style single-pass driver) runs over an
# arena and returns the rebuilt sink ADDRESSED IN THAT ARENA. `unified_rewrite`
# is a REAL FIXPOINT: it re-runs the fold until the sink index stops moving and
# reports HOW MANY PASSES it took and whether it stopped because the graph
# settled or because the pass bound ran out. `graph_rewrite` (the dispatcher,
# ops.py:1888-1890) picks between them on one Bool.
#
# WHAT IS STILL A WALL is named at `unified_rewrite` and not here, because a
# wall listed in a header is a wall nobody re-reads: upstream's `bottom_up` /
# `bpm` TABLE SELECTION (ops.py:1886) has no second table in `uop/ops.bend`,
# and neither driver honours `enter_calls` (ops.py:1886/1841).
#
# This file is the rewrite engine's SHAPE. The `pm_rewrite_m`/
# `pm_dispatch_m` family in `uop/ops.bend` returns `Maybe<&2, U32>` (the
# new node, or `None{}`); the engine here drives that family over a toposorted
# graph and rebuilds the result. `pm_post_sched_cache` is the smallest test
# case (PARAM and ALLOC) and the spec's example.
#
# an INDEX is only meaningful in the arena that produced it. `O.UOp.new` is
# `+`: it grows the arena and hands back `O.Found{ar, i}` with the GROWN
# arena in `ar`. So the fold's accumulator is `(O.Arena & Map<&2, U32>)`,
# `walk_rewrite` returns that same 3-tuple, and the two DRIVERS' answers are
# `Rewritten` records carrying it -- one arena, one fold, so every index
# printed is read out of the arena that interned it. Returning the index ALONE
# was the bug this shape exists to prevent: `O.Arena.node` is TOTAL (`at(i)` or
# the arena bottom), so a stale index does not fail -- it reads back as `NOOP`,
# no srcs, which is a plausible value and a silently wrong answer.
# `.agents/slop/` has four measurements of that same wall in
# `codegen/decomp/dtype.bend`, and the fixpoint arm's repl row is a fifth: read
# over the WRONG toposort it answers `NOOP` for every key, which is why
# `grw_rows.fix` takes its toposort from the answer's own arena.
#
# the rebuild order is rebuild then rule, but the rule is tried on `u`, the
# ORIGINAL node. Upstream tries it on the REBUILT one (ops.py:1812). For
# `pm_post_sched_cache` the two arguments are the same object, so it is
# unobservable: both of upstream's patterns are bare `UPat(Ops.X)` with no
# `src=` clause (so neither can read a src), and ops.py:107 hands back `n`
# itself whenever `new_src == n.src`, which is every src-free node. MEASURED
# over a 10-fixture sweep, the two spellings are byte-identical on all 10
# (`.agents/slop/unobservable-gr-oracle.py` Q1). No fixture over this table
# can separate them, so the divergence is recorded here rather than fixed.
#
# A rule that fires (`Some{}`) overwrites `u` in `repl`; a rule that misses
# (`None{}`) leaves the rebuilt node there instead.
#
# UPSTREAM'S PIPELINE, AND WHY THE ORDER IS WHAT IT IS. This file is the
# ENGINE that upstream's `full_rewrite_to_sink` (codegen/__init__.py:254-378)
# drives, and the engine is only half the story -- the ORDER of the rewrites is
# the other half, and upstream's comments on it are the reason a reader needs
# them. The port drives one table, so the pipeline is recorded here as the
# shape the engine is being pointed at:
#
#   "resolve UNSHARDs (multi-device UNSHARDs are already resolved by the
#    scheduler; this handles in-kernel shards, e.g. fragments)" (258)
#       so the FIRST rewrite is the multi-device one, and upstream says WHY it
#       is still here: the scheduler's UNSHARDs are gone, but an IN-KERNEL
#       shard -- a fragment -- has not been resolved yet.
#   "symbolic (NOTE: this is a requirement for pm_simplify_ranges to be
#    correct)" (272)
#       a DEPENDENCY, not a preference: the range simplifier's correctness
#       assumes the graph is already symbolic.
#   "reduce_unparented: a REDUCE whose src folded to a CONST (e.g. x*0) has no
#    parented ranges, collapse it before the expander" (282)
#       the ORDER is load-bearing: a REDUCE whose source folded away has no
#       ranges left, and the expander would choke on it.
#   "group GPU dimensions early so their index arithmetic goes through normal
#    lowering" (296)
#       so the GPU dims are grouped BEFORE the devectorizer, so the index
#       arithmetic is lowered the same way as everything else.
#   "some coalescing misses without this" (306)
#       upstream's own admission that a pass exists to fix a miss.
#   "an image is read_only or write_only, so a PARAM that is both loaded and
#    stored stays a buffer" (311)
#       the reason the image rule is applied AFTER the coalescing: a PARAM that
#       is BOTH read and written cannot become an image, because an image is
#       read-only OR write-only.
#   "extra symbolic before decomp. crashes without this?" (315)
#   "NOTE: also run indexing_simplify here, while the index is still weakint and
#    (x+y)*c -> x*c+y*c applies" (316)
#   "commit widths minted in this fixpoint before lowering inspects INDEX
#    shapes" (317)
#       three comments on ONE pass, and they say the pass has to be EARLY:
#       the index is still WEAK here, and the distributivity rewrite only
#       applies while it is.
#   "the boundary: required compute dtypes settle here; derivable const edges
#    may stay bare" (320)
#   "NOTE: we need indexing_simplify to remove the cast to long using the
#    Invalid" (321)
#   "NOTE: symbolic must NOT be composed here -- pm_data_invalid pushes the
#    weak result CAST into a gated WHERE, remaking the weak node, and it cycles"
#    (322)
#       the LAST one is the sharpest: composing `symbolic` into the weak-lowering
#       pass makes the pass CYCLE, because the weak result's CAST is pushed
#       into a gated WHERE and the weak node is thereby REMADE. So this pass is
#       `pm_lower_weak + indexing_simplify` and NOT `symbolic + ...`.
#   "Transcendental decompositions can introduce unsupported dtypes, e.g.
#    uint64 in Payne-Hanek reduction." (342)
#       so the dtype decomps run AFTER the transcendental ones.
#   "commit every const still bare so no renderer reads one" (351)
#       the const commit is the LAST thing before the barriers, so no renderer
#       ever sees a bare const.
#   "hardware ranges are no longer loops; preserve their already lowered bounds"
#    (357)
#       so the ranges-to-special rewrite comes after the control flow.
#   "register definitions (INS without srcs) move to the top so regalloc sees
#    their live ranges span the whole program (callee saved regs)" (437)
#       and this is a SORT, not a rewrite, and the reason is that a register
#       DEFINITION has no use, so a live-range computation that saw it in the
#       middle would end its range early.
#
# AND TWO UPSTREAM COMMENTS THAT NAME A HARDWARE CONSTRAINT:
#
#   "float ALUs need a float operand" (221)
#   "make that cast explicit before the decomps, which expand SIN/LOG2/EXP2 into
#    float polynomials and assert a float operand" (222)
#       the cast has to come BEFORE the decomps, because the decomps ASSERT
#       their operand is a float and a half operand would fail the assert.
#   "loads from a LOCAL buffer that depend (via AFTER) on stores to LOCAL memory
#    need a workgroup barrier" (231)
#   "a LOCAL buffer stored and loaded in the same loop needs a barrier at the
#    end of the loop body" (239)
#       the two barrier rules, and the SECOND is the loop-carried one: the
#       barrier goes at the END of the loop body, not at the load.
#
# UPSTREAM'S RULE-TABLE COMMENTS, which are the DOCSTRINGS of the tables the
# engine drives. Each names a PRECONDITION or a refusal, and each is the reason
# a rule is in the table at all:
#
#   devectorizer2 (136-147):
#     "unpack broadcasting" (137)
#     "broadcasting needs to be already unpacked, Invalid matches any dtype and
#      shape" (118)
#       so the broadcast is unpacked into an EXPLICIT index per element, and
#       the Invalid value is the one that may have ANY dtype and ANY shape --
#       it is the "no value" and it must not stop the unpack.
#     "INDEX without src is nothing (TODO: this should be in mop_cleanup)" (139)
#     "unpack WMMA" (141)
#     "reshape of a single element shaped value to scalar is an index" (143)
#     "a scalar index into a one-lane STACK is its lane, 0 is the only in-bounds
#      index" (145)
#       and the LAST one is a REFUSAL with a reason: a one-lane STACK has one
#       element, so the only in-bounds index into it is 0, and a scalar index
#       IS that lane.
#   expander (77-83):
#     "permute so new_axes come to front, then reduce" (59)
#       so a REDUCE over axes that are not leading is rewritten into a
#       PERMUTE that brings them to the front -- and the permute is part of
#       the answer, not a separate pass.
#   pm_wmma_add (101-109):
#     "push permute/reshape to the other side of the add" (104)
#       so a permute or a reshape of a WMMA is pushed OUT of the add, which
#       is what lets the WMMA keep its own shape requirement.
#   pm_reduce_local (196-202):
#     "fix group for reduce" (197)
#     "remove reduces" (199)
#     "do only the non grouped reduces early" (154)
#     "do the final reduce (if/barrier are added in gpudims step)" (159)
#     "NOTE: we remove all horizontal reduces here, they remain in the first
#      reduce" (160)
#       so the GROUPED reduces -- the ones over WARP and LOCAL threads -- are
#       turned into a local buffer and a second reduce, and the HORIZONTAL
#       reduces are NOT removed by this pass: they stay in the FIRST reduce.
#   merge_reduce_ends (163-181):
#     "merge ENDs that share the same range and nesting context" (164)
#     "ENDs at different nesting depths get cloned RANGEs so each RANGE maps to
#      one END" (165)
#       so two ENDs over the same ranges at DIFFERENT nesting depths cannot be
#       merged -- the ranges are CLONED so that each RANGE maps to exactly one
#       END. That is the invariant the clone exists to preserve.
#   lower_reduce (183-194):
#     "horizontal: int, how many leading axes of inp are reduced in place, the
#      rest of the reduce is over the ranges in src[1:]" (184)
#       so a REDUCE's arg is a PAIR and the first member is the HORIZONTAL
#       count -- how many leading axes are reduced IN PLACE rather than over
#       ranges.
#   do_devectorize (116-123):
#     "broadcasting needs to be already unpacked, Invalid matches any dtype and
#      shape" (118)
#       the same Invalid rule as above.
#
# BEND NAMING RULE, observed (and appended to bend2-constraints.md as R-3):
# a sub-namespace def (`name.subname`) must be declared BEFORE the parent
# `def name` that calls it. The order below obeys this rule (leaves first,
# parents last).

import Base
import ./../uop/ops.bend as O
import ./../uop/render.bend as R
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/fold.bend as F

# THE HELPER NAMESPACE `wr.*`. Bottom-up (R-3): every sub-def before its
# caller.
#
# The fold's state is the PAIR `(ar, repl)` because `wr.rebuild` mints. Three
# wrappers exist only because a `match` may not destructure a computed value
# or a local binder -- a pair is destructurable only as a PARAMETER:
#
# visited first" -- IS FALSE UNDER `enter_calls=False`, AND IT WAS LOAD-BEARING.
# `R.cu32` answers DEFAULT `0` for an absent key, and `0` is a LEGAL arena index.
# the first run after the default became `toposort_nocalls`:
# a CALL's body is not visited, so `repl[body]` is absent and the CALL was rebuilt
# walk at all. `Map.has` is the presence test the assumption needed.
def wr.has.of(r: Sigma<&1, &1, Map<&2, U32>, _ => Bool>) -> Bool:
  match r:
    case Tuple{m, v}: v

def wr.has(+m: Map<&2, U32>, +k: U32) -> Bool:
  wr.has.of(Map.has(&2, U32, m, U32.show(k)))

def wr.rebuild.one.of(hit: Bool, +s: U32, +repl: Map<&2, U32>) -> U32:
  match hit:
    case True{}: R.cu32(repl, s)
    case False{}: s

def wr.rebuild.one(+s: U32, +repl: Map<&2, U32>) -> U32:
  wr.rebuild.one.of(wr.has(repl, s), s, repl)

def wr.rebuild.go(+srcs: List<&2, U32>, +ar: O.Arena, +u: U32, +repl: Map<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match srcs:
    case Nil{}: acc
    case +s <> t:
      wr.rebuild.go(t, ar, u, repl, List.append(&2, U32, acc, [wr.rebuild.one(s, repl)]))

# Mint a new node with the rewritten srcs, and record `u -> i` in the map.
# The grown arena is the `Found.ar` half of `O.UOp.new` and it is THREADED,
# not dropped (see the header).
def wr.rebuild.found(f: O.Found, u: U32, repl: Map<&2, U32>) -> (O.Arena & Map<&2, U32>):
  match f:
    case O.Found{ar, i}: (ar, Map.set(&2, U32, repl, U32.show(u), i))

def wr.rebuild(+ar: O.Arena, +u: U32, +repl: Map<&2, U32>) -> (O.Arena & Map<&2, U32>):
  wr.rebuild.found(O.UOp.new(ar, O.Arena.op(ar, u), wr.rebuild.go(O.Arena.srcs(ar, u), ar, u, repl, Nil{}), O.Arena.arg(ar, u), O.Arena.tag(ar, u)), u, repl)

# The rule-result match. A rule fired (`Some{new_u}`): overwrite the
# rebuilt node in `repl`. No rule fired (`None{}`): keep the rebuilt
# node (the map already has `u -> rebuilt` from the rebuild).
def wr.step.try_rule(+u: U32, r: Maybe<&2, U32>, repl: Map<&2, U32>, rebuilt: U32) -> Map<&2, U32>:
  match r:
    case Some{new_u}: Map.set(&2, U32, repl, U32.show(u), new_u)
    case None{}: Map.set(&2, U32, repl, U32.show(u), rebuilt)

# `rebuilt` is `repl[u]` read in the REBUILD'S OWN map -- which is why it is
# read here and not carried out of `wr.rebuild`: the map is the record of the
# interned node, so one lookup answers it and the pair stays a pair.
def wr.step.rebuild(u: U32, p: (O.Arena & Map<&2, U32>)) -> (O.Arena & U32 & Map<&2, U32>):
  (ar, +repl) = p
  (ar, R.cu32(repl, u), repl)

def wr.step.scan(+ar: O.Arena, +pm: O.PMEntrys, +u: U32, +repl: Map<&2, U32>, +ctx: O.CTX, +rebuilt: U32) -> Map<&2, U32>:
  wr.step.try_rule(u, O.pm_rewrite_m(pm, ar, u, ctx), repl, rebuilt)

def wr.step.seen.go(ar: O.Arena, +pm: O.PMEntrys, +u: U32, +repl: Map<&2, U32>, +ctx: O.CTX, +rebuilt: U32) -> Map<&2, U32>:
  wr.step.scan(ar, pm, u, repl, ctx, rebuilt)

# The triple in, the pair out, with the rule applied. `rebuilt` is NOT what the
# rule reads; it is only what `try_rule` falls back to when no rule fires. The
# rule is tried on `u`, the ORIGINAL node (see the header).
def wr.step.of(+pm: O.PMEntrys, +u: U32, +ctx: O.CTX, p: (O.Arena & U32 & Map<&2, U32>)) -> (O.Arena & Map<&2, U32>):
  (+ar, rebuilt, repl) = p
  (ar, wr.step.seen.go(ar, pm, u, repl, ctx, rebuilt))

def wr.step(+pm: O.PMEntrys, +u: U32, +ctx: O.CTX, acc: (O.Arena & Map<&2, U32>)) -> (O.Arena & Map<&2, U32>):
  (ar, repl) = acc
  wr.step.of(pm, u, ctx, wr.step.rebuild(u, wr.rebuild(ar, u, repl)))

# Fold over the toposort list. Returns the grown arena and the replace map.
def wr.go(lst: List<&2, U32>, +pm: O.PMEntrys, +ctx: O.CTX, acc: (O.Arena & Map<&2, U32>)) -> (O.Arena & Map<&2, U32>):
  match lst:
    case Nil{}: acc
    case +u <> t: wr.go(t, pm, ctx, wr.step(pm, u, ctx, acc))

# THE PUBLIC ENTRIES.

def walk_rewrite.of(sink: U32, u: U32) -> Maybe<&2, U32>:
  match u:
    case 0: None{}
    case _: Some{u}

# The rebuilt sink, in the fold's arena, plus the replace map. All three
# come from ONE `wr.go` call: two calls off the same starting arena would
# each grow their own copy, and the two copies number their new nodes
# differently.
def walk_rewrite.put(+sink: U32, p: (O.Arena & Map<&2, U32>)) -> (O.Arena & Maybe<&2, U32> & Map<&2, U32>):
  (ar, +repl) = p
  (ar, (walk_rewrite.of(sink, R.cu32(repl, sink)), repl))

# `walk_rewrite` is the MLIR-style single-pass driver (ops.py:1790).
#
# `ctx` is a `List<&2, U32>` here because the engine does not yet own a typed
# context record. The codegen pipeline passes the real `ctx` as a single
# arena-indexed U32 (the `ctx[0]` from Python's `RewriteContext`), and the
# rule bodies read it back as such. This untyped `List<&2, U32>` is the
# wall-passing shape until the typed `CTX` record lands.
# `enter_calls=True` -- ops.py:1841. THE DEFAULT IS `enter_calls=False` AND BOTH
# DRIVERS USED TO ENTER CALLS. Upstream's `pm_post_sched_cache` says so in its own
# comment ("Resolve positional arguments outside kernel bodies"), and MEASURED
# 2026-11-03 on a CALL whose body is a slot-0 PARAM, with `ctx=(px,)` and `pp`/`px`
# DIFFERENT nodes (same fixture interned them on the first attempt, which made the
# probe vacuous):
#
#   CPython graph_rewrite(..., walk=True)                   src0 is pp  (UNTOUCHED)
#   CPython graph_rewrite(..., walk=True, enter_calls=True)  src0 is px  (rewritten)
#   THE PORT, before this commit                             src0 is px  (WRONG)
#
# `toposort` and `toposort_nocalls` are upstream's two orders (`ops.py:3404/3415`),
# so the flag is a CHOICE OF WALK and not a filter applied afterwards.
def walk_rewrite(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX) -> (O.Arena & Maybe<&2, U32> & Map<&2, U32>):
  walk_rewrite.put(sink, wr.go(O.UOp.toposort_nocalls(U32.to_nat(O.Arena.next(ar)), ar, sink), pm, ctx, (ar, Map.new(&2, U32))))

def walk_rewrite_ec(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX) -> (O.Arena & Maybe<&2, U32> & Map<&2, U32>):
  walk_rewrite.put(sink, wr.go(O.UOp.toposort(U32.to_nat(O.Arena.next(ar)), ar, sink), pm, ctx, (ar, Map.new(&2, U32))))

# THE PASS BOUND. `REWRITE_STACK_LIMIT = 250000` upstream (ops.py:1622) bounds a
# WORKLIST's depth; this port's driver is the same fold re-run, so the
# equivalent is a number of PASSES. It must be >= 2: the loop enters with one
# already spent, because a fixpoint has to CONFIRM convergence and "the sink did
# not move" is a statement about a pass that ran.
def FIXPOINT_PASSES() -> Nat:
  8n

# THE ANSWER, as a record rather than the 3-tuple these defs used to return.
# `passes` and `capped` are NAMED because the three outcomes are a fuel bound, a
# cycle and a fixpoint, and a positional tuple says nothing about which is which.
type Rewritten is Data: Rewritten{ar: O.Arena, sink: Maybe<&2, U32>, repl: Map<&2, U32>, passes: U32, capped: Bool}

def Rewritten.ar(w: Rewritten) -> O.Arena: match w: case Rewritten{ar, sink, repl, passes, capped}: ar
def Rewritten.sink(w: Rewritten) -> Maybe<&2, U32>: match w: case Rewritten{ar, sink, repl, passes, capped}: sink

# The drivers' `Maybe` is `None{}` exactly when `repl[sink]` is the arena bottom
# (`walk_rewrite.of`), which a SINK can never intern to because the bottom holds
# `OpsNOOP` (`uop/ops.bend:179`). So this total read is not a fallback.
def Rewritten.index(w: Rewritten, fallback: U32) -> U32: Maybe.default(&2, U32, Rewritten.sink(w), fallback)

# THE TWO OUTCOMES. Both rebuild the record from the pass's own fields, so the
# repl map is never re-read and never copied.
#
# THE PARAMETER IS `n` AND NOT `passes`, and that is the whole content of this
# comment. A record binder SHADOWS a same-named PARAMETER and nothing says so --
# agent-core.md names the trap -- so `Rewritten.cap(w, passes)` with
# `case Rewritten{ar, sink, repl, passes, capped}` compiles, answers `passes=1`
# for EVERY value of `done` the loop reaches, and the loop's counter is a
# constant. MEASURED, not read: with the parameter named `passes`,
# `unified_rewrite.go(0n, 5, 0, ...)` answered `passes=1`, and with it named `n`
# the same call answers `passes=5`. The gate could not see it either -- `capped`
# swallowed still looked green.
def Rewritten.hit(w: Rewritten, n: U32) -> Rewritten: match w: case Rewritten{ar, sink, repl, passes, capped}: Rewritten{ar, sink, repl, n, False{}}
def Rewritten.cap(w: Rewritten, n: U32) -> Rewritten: match w: case Rewritten{ar, sink, repl, passes, capped}: Rewritten{ar, sink, repl, n, True{}}

# One pass, lifted from the driver's 3-tuple. The lift is its own def because a
# destructuring may not scrutinise a COMPUTED value -- `walk_rewrite.put` and
# `wr.rebuild.found` in this file are the same shape, and
# `.agents/slop/grw-loop-probe.bend` measures the refusal.
def walk_rewrite.lift(p: (O.Arena & Maybe<&2, U32> & Map<&2, U32>)) -> Rewritten:
  (ar, r, repl) = p
  Rewritten{ar, r, repl, 1, False{}}

# `walk_rewrite` as the dispatcher reports it: ONE pass, never capped. Upstream
# caps nothing on the walk path, because `walk_rewrite` is not a loop.
def walk_rewrite.counted(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX) -> Rewritten:
  walk_rewrite.lift(walk_rewrite(ar, sink, pm, ctx))

def walk_rewrite_ec.counted(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX) -> Rewritten:
  walk_rewrite.lift(walk_rewrite_ec(ar, sink, pm, ctx))

def walk_rewrite.pass(+sink: U32, +pm: O.PMEntrys, +ctx: O.CTX, +w: Rewritten) -> Rewritten:
  walk_rewrite.lift(walk_rewrite(Rewritten.ar(w), sink, pm, ctx))

# THE TABLE IS IN `.agents/slop/tables/codegen-__init__-380.md` -- THE FIXPOINT, ops.py:1777-1885.
def unified_rewrite.same(+prev: U32, w: Rewritten) -> Bool: U32.is_eq(prev, Rewritten.index(w, prev))

def unified_rewrite.go(fuel: Nat, +done: U32, +prev: U32, +w: Rewritten, +pm: O.PMEntrys, +ctx: O.CTX) -> Rewritten:
  match fuel:
    case 0n: Bool.pick(Rewritten, unified_rewrite.same(prev, w), Rewritten.hit(w, done), Rewritten.cap(w, done))
    case 1n+f: Bool.pick(Rewritten, unified_rewrite.same(prev, w), Rewritten.hit(w, done), unified_rewrite.go(f, U32.add(done, 1), Rewritten.index(w, prev), walk_rewrite.pass(Rewritten.index(w, prev), pm, ctx, w), pm, ctx))

# `prev = 0` is the arena BOTTOM, so the FIRST pass always counts as a MOVE: a
# fixpoint has to be CONFIRMED by a pass that changed nothing, and `prev` is the
# sink as it was BEFORE the pass in `w`.
#
# `done` counts the pass in `w`, which has already run, so both arms report `done`
# and the increment belongs to the self-call alone. An earlier version reported
# `done + 1` on the `1n+f` arm, and the fixture's fixpoint answered `passes=3`
# where the graph reached its fixed point on pass 2 -- a counter that grows by one
# on the arm that happened to stop the loop, which is a counter of WHICH ARM
# STOPPED rather than of PASSES RUN.
def unified_rewrite(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX) -> Rewritten:
  unified_rewrite.go(Nat.sub(FIXPOINT_PASSES(), 1n), 1, 0, walk_rewrite.lift(walk_rewrite(ar, sink, pm, ctx)), pm, ctx)

def unified_rewrite_ec(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX) -> Rewritten:
  unified_rewrite.go(Nat.sub(FIXPOINT_PASSES(), 1n), 1, 0, walk_rewrite.lift(walk_rewrite_ec(ar, sink, pm, ctx)), pm, ctx)

# `graph_rewrite` -- the dispatcher, ops.py:1888-1890. Upstream's body is two
# statements and only the SECOND is the dispatch:
#
#   rewrite_ctx = RewriteContext(pm if not bottom_up else None, pm if bottom_up else bpm, ctx, enter_calls)
#   return rewrite_ctx.walk_rewrite(sink) if walk else rewrite_ctx.unified_rewrite(sink)
#
# The first is TABLE SELECTION and it is the `bottom_up` wall named in
# `unified_rewrite`'s header: the port has ONE table and both drivers read it
# top-down, so `bottom_up=True` is not expressible and this signature does not
# carry it. The second is a ternary on one Bool, and THAT is what is ported.
def graph_rewrite(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX, walk: Bool) -> Rewritten:
  Bool.pick(Rewritten, walk, walk_rewrite.counted(ar, sink, pm, ctx), unified_rewrite(ar, sink, pm, ctx))

# `graph_rewrite(..., enter_calls=True)` -- the SAME dispatch over the `ec` walks.
def graph_rewrite_ec(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX, walk: Bool) -> Rewritten:
  Bool.pick(Rewritten, walk, walk_rewrite_ec.counted(ar, sink, pm, ctx), unified_rewrite_ec(ar, sink, pm, ctx))

# `UOp.substitute` -- ops.py:514. Upstream spells it
#
#   graph_rewrite(self, _substitute, dvars, bottom_up=True, ...)
#   _substitute = PatternMatcher([(UPat(tuple(Ops), name="x"), lambda ctx,x: ctx.get(x,None))])
#
# so the table is one rule that matches any node and answers a lookup, and the
# observable behaviour is "replace these nodes, rebuild the rest". It is written
# here as a MAP WALK and not as a `PMEntrys` rule because the port's `ctx` is a
# `List<&2, U32>` and `dvars` is keyed BY NODE -- the typed-`CTX` wall this file's
# header names. THE BEHAVIOUR IS WHAT `apply_binds` (schedule/__init__.py:107-111)
# calls, and that is what this def has to reproduce.
#
# two properties of `bottom_up=True` are easy to lose and both are here:
#   1. THE FIXPOINT. `cached_bpm_rewrite` is called IN A LOOP until it answers
#      None, so a chain `{a:b, b:c}` resolves `a -> c` AT ONE NODE and not across
#      passes. `sub_fix` is that loop; dropping it answers `b`.
def sub_has.of2(r: Sigma<&1, &1, Map<&2, U32>, _ => Bool>) -> Bool:
  match r:
    case Tuple{m, v}: v

def sub_has(+m: Map<&2, U32>, +u: U32) -> Bool:
  sub_has.of2(Map.has(&2, U32, m, U32.show(u)))

# `fuel` LEADS: the termination checker reads arguments left to right and needs to
# see one shrink before any other argument changes, and `has` is RECOMPUTED at
# every step of the chain.
def sub_fix.of(fuel: Nat, +ar: O.Arena, +u: U32, +dvars: Map<&2, U32>, has: Bool) -> U32:
  match fuel has:
    case 0n _: u
    case 1n+m False{}: u
    case 1n+m True{}:
      sub_fix.of(m, ar, R.cu32(dvars, u), dvars, sub_has(dvars, R.cu32(dvars, u)))

def sub_fix(+ar: O.Arena, +u: U32, +dvars: Map<&2, U32>, fuel: Nat) -> U32:
  sub_fix.of(fuel, ar, u, dvars, sub_has(dvars, u))

def sub_one.of(+f: U32, +ar: O.Arena, +repl: Map<&2, U32>) -> O.Found:
  O.UOp.new(ar, O.Arena.op(ar, f), wr.rebuild.go(O.Arena.srcs(ar, f), ar, f, repl, Nil{}), O.Arena.arg(ar, f), O.Arena.tag(ar, f))

def sub_one(+ar: O.Arena, +u: U32, +dvars: Map<&2, U32>, +repl: Map<&2, U32>) -> O.Found:
  sub_one.of(sub_fix(ar, u, dvars, O.Arena.budget(ar)), ar, repl)

# `repl[u]` is the rebuilt REPLACEMENT, so the consumer's src lookup uses it.
def wr.step_sub(+dvars: Map<&2, U32>, +u: U32, acc: (O.Arena & Map<&2, U32>)) -> (O.Arena & Map<&2, U32>):
  (ar, +repl) = acc
  wr.rebuild.found(sub_one(ar, u, dvars, repl), u, repl)

def wr.go_sub(lst: List<&2, U32>, +dvars: Map<&2, U32>, acc: (O.Arena & Map<&2, U32>)) -> (O.Arena & Map<&2, U32>):
  match lst:
    case Nil{}: acc
    case +u <> t: wr.go_sub(t, dvars, wr.step_sub(dvars, u, acc))

# `dvars = {k:v for k,v in dvars.items() if k is not v}` -- upstream's FAST PATH,
# and it is not a micro-optimisation: an entry `u -> u` would still rebuild the
# node, so the identity filter is what makes `substitute` with no real entries
# answer THE SAME NODE.
# `enter_calls=False` is the default here too, and measured: `call.substitute({pp: c})`
# in CPython answers `src0 is pp` (UNTOUCHED); only `enter_calls=True` reaches into a
# call body. `apply_binds` calls `s.substitute(subs, name=...)` with the default, so a
# `toposort` here rewrote bodies upstream leaves alone -- the same defect as
# `walk_rewrite`'s, found by auditing every `toposort` in this file after that fix.
def UOp.substitute(+ar: O.Arena, +sink: U32, +dvars: Map<&2, U32>) -> (O.Arena & Maybe<&2, U32> & Map<&2, U32>):
  walk_rewrite.put(sink, wr.go_sub(O.UOp.toposort_nocalls(U32.to_nat(O.Arena.next(ar)), ar, sink), dvars, (ar, Map.new(&2, U32))))

# THE GATE: build the smallest `pm_post_sched_cache` fixture, run
# `walk_rewrite` over it, and print the repl map (old_index ->
# new_index). The CPython oracle at `.agents/slop/codegen-init-oracle.py`
# prints the same shape for the same fixture; the diff is the gate.
#
# UPSTREAM'S COMMENT FOR THE ENGINE ITSELF IS THE ONE THAT NAMES WHAT THE
# ENGINE IS: "requires lst be toposorted. like graph rewrite, but for lines"
# (391). `line_rewrite` is `graph_rewrite` over a LIST OF LINES rather than
# over a graph -- so it inherits the same PRECONDITION, a toposorted input --
# and the same shape: rebuild each node's srcs from the replaced map, try the
# rule, and splice the rule's answer (which may be SEVERAL nodes) into the
# output. A rule that returns a LIST is the difference, and that is what makes
# a gated STORE able to become IF-STORE-ENDIF.
#
# AND THE IF/ENDIF COMMENT IS WHY THAT LIST EXISTS: "inject IF/ENDIF. only
# needed if device doesn't support gated stores" (380), with the two rules
# "if statements are not allowed in the graph" (382) and "gated STORE becomes
# IF-STORE-ENDIF. this is the only use of IF-ENDIF" (384). So the IF is not
# part of the graph -- it is INJECTED at linearization time by a device that
# cannot do a gated store, and the graph itself must not contain one.
# The rule table. TWO entries, and TWO upstream: `pm_post_sched_cache` at
# `tinygrad/schedule/__init__.py:96-101` is a `PatternMatcher` of exactly two
# patterns, read off the objects and not off the text
# (`codegen-init-oracle.py` Q1), and neither carries a `src=` clause. The
# reject sets here are empty, which is also upstream's: both of its `UPat`s
# are field-less.
#
#   tag 3 PARAM  upstream rule 0: `UPat(Ops.PARAM)`, `ctx[1][slot] if slot >= 0 else None`
#   tag 4 ALLOC  upstream rule 1: `UPat(Ops.ALLOC)`, `create_new_buffer`
def pm_post_sched_cache() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{3, [O.OpsPARAM{}], Nil{}}, O.PMEntry{4, [O.OpsALLOC{}], Nil{}}]}

# A test ALLOC.
def test_alloc(ar: O.Arena) -> O.Found:
  O.UOp.new.param(ar, O.OpsALLOC{}, Some{1}, O.ABad{}, O.TNone{})

# THE FIXPOINT GATE. Every row below calls `graph_rewrite` ITSELF, never a
# caller of it and never a driver directly -- a row that gates `walk_rewrite`
# cannot see the dispatcher's ternary, and a mutation there would move nothing.
#
# `grw_cap_*` reaches `capped=True` on purpose. A cap flag no row can reach is a
# claim, not a measurement, and this row is what makes "a fuel bound and a
# fixpoint are two outcomes" a checked statement instead of a comment.
#
# Each arm's repl map is printed as a STRING over that arm's OWN toposort,
# because the fixpoint's map is keyed by the FINAL graph's indices and not the
# original's: read over the original toposort it answers `NOOP` for every key,
# which is `O.Arena.node` being TOTAL on a stale index (this file's header names
# that hazard, and `.agents/slop/` has four measurements of it).

# The fixture, its sink and its ctx as ONE value. The arena is append-only, so a
# reader that recovered the sink as `next - 4` would encode the fixture's node
# COUNT rather than its sink; carrying all three makes the offsets the builder's
# business and leaves the gate reading names.
type Fx is Data: Fx{ar: O.Arena, sink: U32, ctx: O.CTX}



# =============================================================================
# THE SCHEDULER. Everything below this line was `codegen/__init__.bend`.
# Upstream keeps `schedule()` in `tinygrad/schedule/__init__.py`, which the port
# mirrored; the tree is aligned 1:1 with upstream's `codegen/` and `schedule/` is
# gone, so the scheduler lives here. It shares ZERO def names with the codegen
# namespace above (278 vs 45, intersection empty).
#
# Its `import ./../codegen/__init__.bend as CG` was a SELF-import and is dropped;
# the five `CG.` prefixes it carried are bare here, which is the same file.
# =============================================================================

# codegen/__init__.bend -- tinygrad/schedule/__init__.py.
#
# THE PORTED PART IS __init__.py:14-80, and it is the WHOLE of the schedule linearizer: the
# three pure helpers and `create_schedule`, the engine's first real consumer. `create_schedule`
# takes a sink UOp and answers the kernel list.
#
# DEFERRED IS __init__.py:82-301. MEASURED 2026-10-31, THE DEFERRAL IS THREE WALLS, EACH IN A
# DIFFERENT FILE, AND EACH BLOCKS A NAMED SET OF THE 13 PIECES OF :82-301 THE PORT DOES NOT HAVE.
# OF THE 23 NAMES IN THAT REGION, 10 ARE PORTED AND 13 ARE NOT:
#
#   missing: create_new_buffer resolve_linear_call pm_resolve_linear_call
#            pm_schedule pm_copy_from_store contiguous_mops_to_view
#            pm_callify_ctx_collect canonicalize_call_body pm_canonicalize_alloc
#            replace_input_buffer pm_replace_buf transform_to_call
#            create_linear_with_vars
#
#   A. STORAGE. There is no `type Buffer is Data` anywhere in the port
#      (`uop/ops.bend:5300` states the wall), so `new_buffer`, `max_numel`, `on_disk`,
#      `contiguous_view` and `param_like` DO NOT EXIST AS DEFS -- MEASURED: all five are
#      comment-only. That blocks `create_new_buffer`, `contiguous_mops_to_view` and
#      `replace_input_buffer`.
#   B. `bottom_up`. AND the wall is not a BOOL, IT is the shape of the driver. Upstream's
#      `unified_rewrite` (ops.py:1814-1818) is ONE MEMOISED STACK TRAVERSAL -- `while stack:`
#      over `(node, stage, new_n)` triples, memoised by `self.replace`. Its TWO STAGES are what
#      make `bottom_up` expressible:
#        stage 0  if `self.bpm is not None`, apply bpm to a FIXED POINT *before* descending
#                 (ops.py:1824-1838), and a `BottomUpGate` stops the descent;
#        stage 1  apply `self.pm` after the srcs are replaced.
#      `bottom_up=True` is just TABLE SELECTION -- `pm=None`, `bpm=pm`.
#      THE PORT'S DRIVER IS A DIFFERENT ALGORITHM. `unified_rewrite`
#      (codegen/__init__.bend:279-280) runs `walk_rewrite` to a FIXED POINT OUTSIDE the walk
#      (FIXPOINT_PASSES, :162) -- whole-graph passes, not a per-node stage. So there is no stage 0
#      for a `bpm` to fire in, and `bottom_up` cannot be added by threading a `Bool`: IT IS A
#      PROPERTY OF THE stack, AND the port has a LOOP.
#      AND there is a second `graph_rewrite` THAT *DOES* TAKE `bottom_up`, AND IT IS A STUB.
#      `codegen/decomp/dtype.bend:2044` is `graph_rewrite(x, pm, ctx, bottom_up) -> Maybe<&2,
#      U32>` whose body is `graph_rewrite.wall(x)`, and the wall answers `None{}`. A PARAMETER A
#      DEF ACCEPTS and discards is worse than one it omits: IT reads as though the CAPABILITY IS
#      THERE. MEASURED: no non-stub def in the port takes it. That blocks
#      `canonicalize_call_body` and the `pm_canonicalize_alloc` chain.
#   C. `variables()`. NO DEF: `UOp.variables`, `is_variable` are comment-only (`substitute` DOES
#      exist, `uop/upat.bend`). That blocks `resolve_linear_call`'s substitution and everything
#      above it -- `transform_to_call` and `create_linear_with_vars`, which are the ENTRY POINTS.
#      A wall a named entry point stands on is not a backlog item.
#
# A IS UPSTREAM OF C IS UPSTREAM OF THE ENTRY POINTS, AND B IS ORTHOGONAL. THE STORAGE LAYER IS
# THE NEXT THING, NOT THIS FILE.
#
# `create_schedule` is NOT a rewrite. It is a WORKLIST over the arena's own toposort, and it is
# the reason `graph_rewrite` has to be an arena-shaped engine rather than a fold: the whole thing
# is `for u in sink.toposort(gate)`, where `gate` is a Python callable (`gate_kernel_sink`) and
# the body builds four dictionaries keyed by UOp. In Bend:
#
#   * the four `dict`s become ASSOCIATION LISTS of `Data` records -- an append-only `List` with
#     an O(n) lookup, exactly what `fold.bend`'s `Table` is and for the same reason (`Array<T>`
#     masks its index, so it cannot grow). `Ctx.kids` is `List<Kid>`, `Ctx.degs` is `List<Dep>`,
#     `Ctx.wrns` is `List<Wrn>` and `Ctx.rds` is `List<Rd>` -- Python's four dicts, in Python's
#     order, and the ORDER MATTERS: `wrns` and `rds` are iterated in insertion order and that
#     order decides the linearization, and `degs`'s insertion order decides the zero-degree queue,
#     which decides the linearization too. So every mutation inserts at the TAIL and none
#     reorders.
#   * `sink.toposort(gate_kernel_sink)` cannot be `O.UOp.toposort`, because ops.bend's toposort has
#     no gate parameter and ops.bend cannot call a def in this file. So `sc_topo` below is a
#     second copy of `Topo.step` with the gate inlined. It reuses ops.bend's `Topo` RECORD, its
#     `Topo.cache_add` and its `Arena.push_srcs`, so the copy is the pop, the `n in cache` test
#     and the gate.
#   * `k.backward_slice` is `O.UOp.toposort_nocalls(fuel, ar, k)` minus self, and since the
#     `t is not k` test runs first, "t is in k.backward_slice" and "t is in that nocalls toposort"
#     are the SAME predicate. That is why `sc_in_bs` below reads a toposort rather than a slice.
#
# FOUR things that are easy to get wrong, all measured against the Python.
#
# 1. `_split_after` KEEPS a kernel list and a dep list, and the second partition DROPS Python's
#    `remaining`. Python raises `AssertionError` when a source is neither CALL/END/AFTER/STORE; a
#    raise is not a value, so `Split` here has exactly Python's two fields and the assertion is a
#    work item:
#    TODO(p3) tinygrad/schedule/__init__.py:28 -- upstream RAISES `AssertionError`
#    there (the builtin, so it has no declaration to cite).
#    Not carrying `remaining` is the price of a total function, and it is the same trade
#    `helpers.bend`'s `unwrap_or` documents. The gate's `split_bad_ks` pins the DROP where Python
#    raises.
# 2. `prev_kernels` is a `set`, but `k not in prev_kernels` is membership, and membership in a set
#    is membership in the list -- so `sc_newks` filters against `Split.ks` directly and builds no
#    set.
# 3. `in_degree.setdefault(k, 0)` is `da(c, k, 0)`: `da` INSERTS a missing key with the added
#    value, so "insert zero if absent" and "add one" are the same def and the insertion lands
#    where Python's `setdefault` lands. The gate's `fx1_zero`/`fx2_zero` rows are the ones that
#    would see a different order.
# 4. THE linearization is not the toposort order. `fx2` in the gate is the fixture for it: three
#    CALLs whose toposort order is Ka,Kb,Kc and whose LINEAR order is Kb,Kc,Ka, because a WAR edge
#    (__init__.py:59-65) makes Ka run after the kernel that reads the state Ka supersedes. A gate
#    that only checked "the right kernels are present" would not see it.
#
# THREE properties this file needs from ops.py AND does not get for free.
#
# * `gate_kernel_sink` (ops.py:1880 symbol=gate_kernel_sink) is three lines and its `arg is
#   KernelInfo` is a `match` on `O.Arg`, so `sc_gate` is three defs. It is a def and not a
#   parameter because a Python `Callable` is not a Bend value, and `sc_topo` inlines it -- the
#   same bill `Topo.step` pays for having no gate.
# * `UOp.is_bound_var` (ops.py:981 symbol=is_bound_var) reads `is_variable` (ops.py:1020), whose
#   last conjunct is `self._shape == ()`. For a PARAM that is ops.py:323 symbol=_shape, which is
#   `image`/`size` off the arg and nothing else -- so it is `fold.bend`'s `param_shape`, NOT the
#   fold table, and no `Folded` is threaded anywhere in this file.
#   TODO(p3) ops.py:323  `UOp._shape` -- STAYS IN ops.bend.
#   (ops.py:1756 DOES NOT EXIST at the pin: `tinygrad/uop/ops.py` is 1926 lines there. `_shape` is
#   ops.py:323 and `shape` is ops.py:439.)
# * `UOp.buf_uop` (ops.py:886 symbol=buf_uop) is a fuel fold here and NOT the recursive property it
#   is in Python, because of the two arms that CONSTRUCT:
#       if self.op is Ops.MSELECT: return self.src[0].buf_uop.mselect(self.arg)
#       if self.op is Ops.MSTACK: return UOp(Ops.MSTACK, src=tuple(x.buf_uop for x in self.src))
#   A rule that interns must hand back the ARENA (`Hop{ar, at}` in movement.bend), and threading
#   the arena through a walk that descends its own srcs makes every caller carry it. What IS
#   ported is exact for four of the five arms:
#     - `BUFFER | ALLOC | PARAM` -- the first arm, and the while loop's stop set.
#     - the movement chain -- the while loop, verbatim.
#     - `self.base.op is AFTER` -- the walk does NOT stop at AFTER (AFTER is neither in
#       `GroupOp.Movement` nor DETACH, so `base` is the identity on it), so the walk descends
#       `AFTER.src[0]`, which is what the arm says; and the arm's trailing `.base` is then the
#       identity too, because the walk only ever answers BUFFER/ALLOC/PARAM/STAGE/MSTACK and none
#       of those five is in `GroupOp.Movement` nor is DETACH.
#     - `MSTACK` -- the walk STOPS at MSTACK and Python REBUILDS it, so the two agree exactly when
#       every src's `buf_uop` is that src.
#   MSELECT is the one arm where the walk's answer is wrong rather than merely partial: it
#   descends into `src[0]` and drops the MSELECT wrapper. Both remaining arms are multi-device --
#   `tinygrad/schedule/multi.py` -- and `create_schedule`'s `buf_uops` line is their only reader.
#
# THE FUEL IS SQUARED IN TWO PLACES, and the reason is worth stating once. A walk that cannot
# revisit a node (every `unwrap`, `buf_uop` and `toposort` here) is bounded by `Arena.budget`,
# which is EXACT. A walk that CAN revisit one is not, and there are two: `_states`, whose MSTACK
# expansion is a MULTISET -- a shared subtree is visited once per PATH -- and the Kahn loop, whose
# children lists can hold the same edge twice. Both take `sc_fuel`, the budget squared: exact for
# the tree case, and in the non-tree case tinygrad is itself exponential, so the fuel measures
# Python's cost and not the port's.
#
# NOT PORTED, ONE LINE EACH, WITH THE WALL BEHIND IT: THE LIST IS IN
# `.agents/slop/tables/schedule-__init__-153.md`.
#
# FOUR NEW BEND RULES, all measured here and written up in
# `.agents/slop/notes/bend2-constraints.md`. Every one of them is a refusal.
#
# 1. A `match` NESTED INSIDE A `case h <> t:` LIST ARM IS REFUSED -- for a Bool, a U32 and a List
#    scrutinee alike ("a match on a parameter or field: this name is a def or a consumed
#    binder"). A List arm may hold a CALL but not a `match`. The escapes, both used below: put the
#    decision in a PARAMETER and match it in the def's OWN body (`unwrap.go`, `st.go`), or split
#    the def in two and let exactly one of the pair recurse (`ln_go` / `ln_go.pop`).
# 2. A `match` NESTED INSIDE A `Data`-RECORD ARM is refused for a Bool scrutinee and ACCEPTED for
#    a Nat or a List one. So a two-Bool decision becomes one two-scrutinee `match` (`sp_put`,
#    `st_cls`) -- which is shorter than the pair of nested matches it replaces.
# 3. A self-CALL may not pass a computed argument before the shrinking one. The check is left to
#    right, so `f(x, Bool.or(...), t)` is refused and `f(t, Bool.or(...), x)` is not -- which is
#    why `found` accumulates into the SECOND slot of `ka_go` / `da_go` / `wa_go`.
# 4. A `Bool`-MATCH IS LEGAL IN A NUMERIC ARM, so the `1n+p` fold and its decision can be ONE def
#    with no helper -- which is what every `*.go` here is, and the opposite of the `.step` helper
#    shape ops.bend's `Topo.step` uses. The helper shape is a MUTUAL RECURSION (`go` calls `step`,
#    `step` calls `go`) and declaration order makes one of them a forward reference; the parameter
#    shape has no such cycle.
#
# THE GATE. 109 rows, and EVERY expectation is CPython's printed output: the oracle is
# `.agents/slop/schedport/oracle.py`, which builds the SAME fixtures here and runs the PIN's
# `tinygrad.schedule.create_schedule` on them. It answers 80 of the 109 rows; the other 29 are the
# port's OWN bookkeeping (the arena counts and the four dicts' counts), which CPython has no name
# for. The floor is `oracles/schedule-bodies/BEFORE-rows.rows` (81 rows) and the gate is
# `checks/sb-gate.sh`. THE EXPECTED ROWS ARE IN `.agents/slop/tables/schedule-__init__-1.md`.
#
# `fx1_marks=12` and `fx2_marks=231` are THE rows for the linearization: fx2's toposort order is
# Ka,Kb,Kc and its LINEAR order is Kb,Kc,Ka, because a WAR edge (__init__.py:59-65) makes Ka run
# after the kernel that reads the state Ka supersedes. A gate that only counted kernels would not
# see it.
#
# THE MUTATION TABLE. Fifteen mutations, run one at a time against this file, and the rows each
# one moves. The driver is `.agents/slop/notes/`'s pattern list; the rows are all of them. THE
# TABLE IS IN `.agents/slop/tables/schedule-__init__-1.md`.
#
# FIVE real bugs were found by this gate, in this order, and each is named at the def it lives
# in: the three rebuild scans put the updated entry at the tail (M5), their insert arm added a
# SECOND entry for a key already present (M6), the Kahn loop pushed at the wrong end of the queue
# and tested `in_degree` before the decrement (M3, M4), and pass one's RAW loop never incremented
# `in_degree` at all -- which `COUNT_fx5_zero` caught and which fx1/fx2/fx3 CANNOT, because none
# of them has a RAW edge.
#
# TWO MUTATIONS MOVE NOTHING, and both are reported rather than hidden. M14 needs a PARAM whose
# addrspace is GLOBAL, which no fixture has: `is_bound_var` is only ever asked about ALU scalars.
# M15 needs an MSELECT or MSTACK among the states `_states` expands, and no fixture has one
# either -- `fx4` has an MSTACK but the schedule never reads it, because MSTACK only matters to
# `buf_uop`.

# THE READERS. `ops.bend`'s own, wrapped, because every def here reads the arena
# and a rule that forgets to thread it is the bug this file exists to prevent.

def sc_op(ar: O.Arena, i: U32) -> O.Op:
  O.Arena.op(ar, i)

def sc_arg(ar: O.Arena, i: U32) -> O.Arg:
  O.Arena.arg(ar, i)

def sc_tag(ar: O.Arena, i: U32) -> O.Tag:
  O.Arena.tag(ar, i)

def sc_src(ar: O.Arena, i: U32, n: U32) -> U32:
  O.Arena.src(ar, i, n)

def sc_src0(ar: O.Arena, i: U32) -> U32:
  O.Arena.src0(ar, i)

def sc_srcs(ar: O.Arena, i: U32) -> List<&2, U32>:
  O.Arena.srcs(ar, i)

def sc_src_from(ar: O.Arena, i: U32, k: U32) -> List<&2, U32>:
  O.Arena.src_from(ar, i, k)

def sc_nsrc(ar: O.Arena, i: U32) -> U32:
  O.Arena.nsrc(ar, i)

def sc_is(ar: O.Arena, i: U32, want: O.Op) -> Bool:
  O.eq_op(sc_op(ar, i), want)

# THE FOUR OP SETS the Python names, as PREDICATES over the node. Python spells
# them inline `s.op not in {...}`; ops.bend's `op_in` is a list membership test
# and a list is an allocation per call, so each set is a two-or-three way
# `Bool.or`, which is also how the Python reads. `_unwrap_src`'s set is the
# UNION of the first two, which is why the loop condition names both.
def sc_is_after(ar: O.Arena, i: U32) -> Bool:
  sc_is(ar, i, O.OpsAFTER{})

def sc_is_state(+ar: O.Arena, +i: U32) -> Bool:
  Bool.or(sc_is(ar, i, O.OpsBUFFER{}),
    Bool.or(sc_is(ar, i, O.OpsALLOC{}), sc_is(ar, i, O.OpsPARAM{})))

def sc_is_state5(+ar: O.Arena, +i: U32) -> Bool:
  Bool.or(sc_is_after(ar, i), sc_is_state(ar, i))

def sc_is_multi(+ar: O.Arena, +i: U32) -> Bool:
  Bool.or(sc_is(ar, i, O.OpsMSELECT{}), sc_is(ar, i, O.OpsMSTACK{}))

def sc_is_kernel(+ar: O.Arena, +i: U32) -> Bool:
  Bool.or(sc_is(ar, i, O.OpsCALL{}), sc_is(ar, i, O.OpsEND{}))

def sc_is_buf_uop(+ar: O.Arena, +i: U32) -> Bool:
  Bool.or(sc_is_state(ar, i), Bool.or(sc_is(ar, i, O.OpsSTAGE{}), sc_is(ar, i, O.OpsMSTACK{})))

# `Arena.budget` squared -- see the FUEL paragraph in the header. Only the walks
# that can revisit a node take this one.
def sc_fuel(+ar: O.Arena) -> Nat:
  Nat.mul(O.Arena.budget(ar), O.Arena.budget(ar))

# TWO LOCAL READERS, `ops.py:562 UOp.body` and `ops.py:622 UOp.store`, and the
# reason they are HERE is the same one `sc_topo` has: the reader this file needs
# file. MEASURED, not assumed: `uop/ops.bend` was 8313 lines with 1896-era
# `UOp.body` and `UOp.store` present when this block was written (17:47), and a
# concurrent unit took it to 6306 lines with BOTH defs GONE (`grep -cE '^def
# UOp\.(body|store)\(' uop/ops.bend` answers 0/0). Every other reader this block
# uses -- `UOp.unsharded_base`, `UOp.toposort`, `UOp.new`, `eq_op`, `eq_dev`,
# `ParamArg.slot`, `ParamArg.device`, `CallInfo.precompile`, `Arena.src0`,
# `Arena.src_from`, `Arena.budget`, `Found.ar`, and all four `Ops` constructors
# -- SURVIVED that edit, so these two are the whole of the damage.
#
# `sc_body` is `if self.op is not Ops.CALL: raise; return self.src[0]`, and the
# `None{}` is the raise -- the same spelling `UOp.body`'s own `None{}` was for.
# `sc_store` is `UOp.new(ar, OpsSTORE, (self, val) or (self, val, gate),
# ANone, TNone)` with the gate folded, and `g_body` in this file's own gate
# already builds a STORE by hand, so this is that literal made a def.
#   TODO(p3) ops.py:533  `UOp.body`  -- LOCAL COPY; ops.bend has no def.
#   TODO(p3) ops.py:585  `UOp.store` -- LOCAL COPY; ops.bend has no def.

def sc_body.of(op: O.Op, src0: U32) -> Maybe<&2, U32>:
  match op:
    case O.OpsCALL{}: Some{src0}
    case _          : None{}

def sc_body(+ar: O.Arena, +self: U32) -> Maybe<&2, U32>:
  sc_body.of(sc_op(ar, self), sc_src0(ar, self))

def sc_store.of(gate: Maybe<&2, U32>, +self: U32, +val: U32) -> List<&2, U32>:
  match gate:
    case Some{g}: [self, val, g]
    case None{} : [self, val]

def sc_store(ar: O.Arena, +self: U32, +val: U32, gate: Maybe<&2, U32>) -> O.Found:
  O.UOp.new(ar, O.OpsSTORE{}, sc_store.of(gate, self, val), O.ANone{}, O.TNone{})

# `_unwrap_src` -- __init__.py:14-16. The one loop in the first 30 lines:
#
#     while len(s.src) and s.op not in {AFTER, BUFFER, ALLOC, PARAM, MSELECT,
#                                       MSTACK}: s = s.src[0]
#
# A `while` is a fuel fold here, and the fuel is the FIRST parameter because the
# self-call must be decreasing left to right. `sc_unwrap` passes
# `Arena.budget`, which is EXACT for a walk that cannot revisit a node.

def sc_go(+ar: O.Arena, +s: U32) -> Bool:
  Bool.and(Bool.not(U32.is_zero(sc_nsrc(ar, s))),
    Bool.not(Bool.or(sc_is_state5(ar, s), sc_is_multi(ar, s))))

def unwrap.go(fuel: Nat, go: Bool, +ar: O.Arena, +s: U32) -> U32:
  match fuel:
    case 0n   : s
    case 1n+p :
      match go:
        case True{} : unwrap.go(p, sc_go(ar, sc_src0(ar, s)), ar, sc_src0(ar, s))
        case False{}: s

def sc_unwrap(+ar: O.Arena, +s: U32) -> U32:
  unwrap.go(O.Arena.budget(ar), sc_go(ar, s), ar, s)

# `buf_uop`'s while loop -- ops.py:931. `unwrap.go`'s shape with a WIDER stop
# set, and the header says why that is exact for four of the five arms.

def sc_buf_go(+ar: O.Arena, +i: U32) -> Bool:
  Bool.and(Bool.not(U32.is_zero(sc_nsrc(ar, i))), Bool.not(sc_is_buf_uop(ar, i)))

def buf.go(fuel: Nat, go: Bool, +ar: O.Arena, +s: U32) -> U32:
  match fuel:
    case 0n   : s
    case 1n+p :
      match go:
        case True{} : buf.go(p, sc_buf_go(ar, sc_src0(ar, s)), ar, sc_src0(ar, s))
        case False{}: s

def sc_buf_uop(+ar: O.Arena, +s: U32) -> U32:
  buf.go(O.Arena.budget(ar), sc_buf_go(ar, s), ar, s)

# `_states` -- __init__.py:19-23:
#
#     s = _unwrap_src(s)
#     if s.op in {MSELECT, MSTACK}: return [st for ss in s.src for st in _states(ss)]
#     assert s.op in {AFTER, BUFFER, ALLOC, PARAM}
#     return [s]
#
# ONE def with the worklist threaded, because Bend refuses the mutual recursion
# this shape needs (constraints 1.5): the pop, the multi test and the push are
# match ARMS of one fold and not three defs. `todo` is a STACK, so the push is
# `srcs ++ todo` and NOT reversed -- `ops.bend`'s `Arena.push_srcs` un-reverses
# its own input the same way, and `st_push` is that def's twin.
# THREE classes, TWO-SCRUTINEE, and NO NESTED MATCH. Both refusals measured in
# bend 2.0.34 forced this shape: a `match` inside a `case h <> t:` LIST arm is
# refused (for a Bool, a U32 and a List scrutinee alike), so the POP cannot live
# in the same arm as the decision. Hence the popped node and the rest are
# PARAMETERS and the terminator is a CLASS, not a `Nil{}` arm.
#
#   0  MSELECT/MSTACK with at least one src -- push its srcs
#   1  an anchor -- append it
#   2  the todo ran dry -- stop
#
# `case 2` is the bottom node, which `st_hd` answers for an empty list. `st_hd` is
# also why class 0 carries the `nsrc` guard: an MSTACK/MSELECT with no srcs would
# otherwise push nothing and loop on the bottom forever. Python cannot reach it
# -- `UOp.mstack` returns `self` when given no srcs, so a real MSTACK always has
# one -- so the guard is the honesty, not the fidelity.
def st_cls.n(n: U32) -> U32:
  match n:
    case 0: 1
    case _: 0

def st_cls(z: Bool, multi: Bool, n: U32) -> U32:
  match z multi:
    case True{}  _       : 2
    case False{} True{}  : st_cls.n(n)
    case False{} False{} : 1

def st_cl(+ar: O.Arena, +u: U32) -> U32:
  st_cls(U32.is_zero(u), sc_is_multi(ar, u), sc_nsrc(ar, u))

def st_hd(t: List<&2, U32>) -> U32:
  Maybe.default(&2, U32, List.head(&2, U32, t), 0)

def st.go(fuel: Nat, cls: U32, +ar: O.Arena, +u: U32, +t: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match fuel cls:
    case 0n   _     : acc
    case 1n+p 0     : st.go(p, st_cl(ar, sc_src(ar, u, 0)), ar, sc_src(ar, u, 0),
                           List.append(&2, U32, sc_srcs(ar, u), t), acc)
    case 1n+p 1     : st.go(p, st_cl(ar, st_hd(t)), ar, st_hd(t),
                           List.drop(&2, U32, t, 1n), List.append(&2, U32, acc, [u]))
    case _    _     : acc

def sc_states(fuel: Nat, +ar: O.Arena, +s: U32) -> List<&2, U32>:
  st.go(fuel, st_cl(ar, sc_unwrap(ar, s)), ar, sc_unwrap(ar, s), Nil{}, Nil{})

# `_split_after` -- __init__.py:25-30. TWO `partition` calls become ONE walk,
# which is exact because the second only sees what the first kept: a src is a
# kernel, an AFTER, or one of the DROPPED, and the dropped are precisely the
# STOREs and Python's `invalid`.

type Split is Data:
  Split{ks: List<&2, U32>, ds: List<&2, U32>}

def Split.ks(x: Split) -> List<&2, U32>:
  match x:
    case Split{ks, ds}: ks

def Split.ds(x: Split) -> List<&2, U32>:
  match x:
    case Split{ks, ds}: ds

# THREE-WAY, so `sp_add` matches ONCE. A `Bool`-parameter `match` nested in a
# `Data`-record `match` arm is REFUSED in bend 2.0.34 ("a match on a parameter
# or field: this name is a def or a consumed binder"), while the `Nat`- and
# `List`-arm nests are accepted -- measured, and it is why the fold below is a
# `U32` selector and not two nested matches.
def sp_put(ker: Bool, aft: Bool) -> U32:
  match ker aft:
    case True{}  _       : 0
    case False{} True{}  : 1
    case False{} False{} : 2

def sp_add(cls: U32, +s: U32, ks: List<&2, U32>, ds: List<&2, U32>) -> Split:
  match cls:
    case 0: Split{List.append(&2, U32, ks, [s]), ds}
    case 1: Split{ks, List.append(&2, U32, ds, [s])}
    case _: Split{ks, ds}

def sp_step(+ar: O.Arena, +s: U32, +sp: Split) -> Split:
  sp_add(sp_put(sc_is_kernel(ar, s), sc_is_after(ar, s)), s, Split.ks(sp), Split.ds(sp))

def sp_go(+ar: O.Arena, ss: List<&2, U32>, +sp: Split) -> Split:
  match ss:
    case Nil{}      : sp
    case +s <> rest : sp_go(ar, rest, sp_step(ar, s, sp))

def sc_split(+ar: O.Arena, +after: U32) -> Split:
  sp_go(ar, sc_src_from(ar, after, 1), Split{Nil{}, Nil{}})

# `gate_kernel_sink` -- ops.py:1909 -- and the second copy of `Topo.step`.
#
#     if node in cache: continue                      <- sc_topo.seen
#     if not visited: if gate(node): push(n, True); push srcs
#     else: cache[node] = None                        <- O.Topo.cache_add
#
# `sc_topo` reuses ops.bend's `Topo` RECORD and `Arena.push_srcs`, so the only
# thing it copies is the loop.
#
# TWO upstream rules this COPY DROPPED, BOTH measured against CPython's
# `tinygrad.schedule.create_schedule` -- the oracle is
# `.agents/slop/schedport/oracle.py`, built on the pin's `tinygrad/`.
#
# 1. THE `KernelInfo` ARM.  Upstream, ops.py:1915-1918:
#
#         def gate_kernel_sink(x:UOp) -> bool:
#           if x.op is Ops.LINEAR: return False
#           if x.op is Ops.SINK and isinstance(x.arg, KernelInfo): return False
#           return True
#
#     The port's `sc_gate.of` answered True for EVERY SINK, so a SINK carrying
#     a `KernelInfo` -- which is what a KERNEL BODY is -- was GATED IN, and the
#     whole subtree under it was visited.  The reader was already here
#     (`sc_gate.ker`, the very next def), so the rule was present and NOT
#     APPLIED.  CPython's answer on the `fx8` fixture is ZERO kernels and the
#     port's was ONE: A kernel that CPYTHON DOES not schedule.  The rows are
#     `gate_ki` and `gate_plain` and the fixture is `fx8`.
#
# 2. `src_without_body` AND THE PUSH ORDER.  Upstream's toposort
#     (ops.py:289-301) walks `node.src_without_body` -- `self.src[1:]` for a
#     CALL and `self.src` otherwise (ops.py:1317) -- so it NEVER descends into
#     a CALL's body, and it pushes the srcs REVERSED so that the FIRST src is
#     popped first.  The port's copy pushed ALL srcs, in order, so it
#     descended into every kernel body AND visited the srcs in the opposite
#     order.  Both are visible: `fx7` is a fixture whose AFTER lives only
#     inside a CALL's body (CPython schedules ONE kernel, the port scheduled
#     TWO), and `fx2_topo_marks` is the toposort's own ORDER -- the REORDER
#     ARM, as a row.

def sc_gate.ker(arg: O.Arg) -> Bool:
  match arg:
    case O.AKernel{ki}: True{}
    case _            : False{}

def sc_gate.of(op: O.Op, arg: O.Arg) -> Bool:
  match op arg:
    case O.OpsLINEAR{} _ : False{}
    case O.OpsSINK{} a   : Bool.not(sc_gate.ker(a))
    case _ _             : True{}

def sc_gate(+ar: O.Arena, +i: U32) -> Bool:
  sc_gate.of(sc_op(ar, i), sc_arg(ar, i))

def sc_topo.cx(rest: List<&2, O.Frame>, t: O.Topo) -> O.Topo:
  match t:
    case O.Topo{cache, stack, calls}: O.Topo{cache, rest, calls}

# UPSTREAM pushes the srcs reversed, so the FIRST src is the first popped.
# `O.Arena.push_srcs` PREPENDS each src in list order, so the LAST src would
# be popped first -- the opposite.  Passing the REVERSED src list restores
# upstream's order: `push_srcs([s_n..s_1])` leaves `s_1` on the head.
#
# THE SRCS ARE `src_without_body` -- upstream's `enter_calls=False` reader
# (ops.py:1317) -- because `create_schedule` calls `toposort(gate_kernel_sink)`
# with no `enter_calls`.  `Topo`'s `calls` field is that flag, and this copy
# always runs the `False{}` side of it, so the field and the reader agree.
def sc_topo.push(ar: O.Arena, +n: U32, rest: List<&2, O.Frame>) -> List<&2, O.Frame>:
  O.Arena.push_srcs(O.Arena.src_without_body(ar, n), O.Frame{n, True{}} <> rest)

def sc_topo.keep2(ar: O.Arena, +n: U32, cache: List<&2, U32>, calls: Bool, rest: List<&2, O.Frame>, ok: Bool) -> O.Topo:
  match ok:
    case True{} : O.Topo{cache, sc_topo.push(ar, n, rest), calls}
    case False{}: O.Topo{cache, rest, calls}

def sc_topo.keep(ok: Bool, ar: O.Arena, +n: U32, rest: List<&2, O.Frame>, t: O.Topo) -> O.Topo:
  match t:
    case O.Topo{cache, stack, calls}: sc_topo.keep2(ar, n, cache, calls, rest, ok)

def sc_topo.vis2(visited: Bool, +ar: O.Arena, +n: U32, rest: List<&2, O.Frame>, t: O.Topo) -> O.Topo:
  match visited:
    case True{} : O.Topo.cache_add(n, sc_topo.cx(rest, t))
    case False{}: sc_topo.keep(sc_gate(ar, n), ar, n, rest, t)

def sc_topo.seen(seen: Bool, visited: Bool, +ar: O.Arena, +n: U32, rest: List<&2, O.Frame>, t: O.Topo) -> O.Topo:
  match seen:
    case True{} : t
    case False{}: sc_topo.vis2(visited, ar, n, rest, t)

def sc_topo.vis(+ar: O.Arena, +n: U32, visited: Bool, +rest: List<&2, O.Frame>, t: O.Topo) -> O.Topo:
  match t:
    case O.Topo{+cache, stack, calls}:
      sc_topo.seen(List.contains(U32, U32.is_eq, cache, n), visited, ar, n, rest, O.Topo{cache, rest, calls})

def sc_topo.pop(+ar: O.Arena, stack: List<&2, O.Frame>, t: O.Topo) -> O.Topo:
  match stack:
    case Nil{}                     : t
    case O.Frame{n, visited} <> st : sc_topo.vis(ar, n, visited, st, t)

def sc_topo(+ar: O.Arena, t: O.Topo) -> O.Topo:
  match t:
    case O.Topo{cache, +stack, calls}: sc_topo.pop(ar, stack, O.Topo{cache, stack, calls})

def sc_topo.go(fuel: Nat, +ar: O.Arena, t: O.Topo) -> List<&2, U32>:
  match fuel:
    case 0n   : O.Topo.cache_of(t)
    case 1n+p : sc_topo.go(p, ar, sc_topo(ar, t))

# `calls` is upstream's `enter_calls`, and `create_schedule` calls
# `sched_sink.toposort(gate_kernel_sink)` -- NO `enter_calls`, so `False{}`.
# `True{}` here is what made the port descend into every kernel body.
def sc_topo_of(fuel: Nat, +ar: O.Arena, +self: U32) -> List<&2, U32>:
  sc_topo.go(fuel, ar, sc_topo(ar, O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{self, False{}}]), False{}}))

# `UOp.is_bound_var` -- ops.py:1023 -- which is `is_variable` (ops.py:1020) plus
# `self.arg.val is not None`. `is_variable`'s conjuncts are the op test, an
# `AParam` test, `vmin_vmax is not None`, `addrspace is ALU` and `_shape == ()`,
# and the last is ops.py:368, which for a PARAM is `image`/`size` off the arg and
# nothing else. So it is `fold.bend`'s `param_shape` and NOT the fold table.

def sc_val.some(arg: O.Arg) -> Bool:
  match arg:
    case O.AParam{pa}: Maybe.is_some(&2, O.Const, O.ParamArg.val(pa))
    case _           : False{}

def sc_var.pa(arg: O.Arg, shape: List<&2, O.Sint>) -> Bool:
  match arg:
    case O.AParam{+pa}:
      Bool.and(F.isvar_arg(O.ParamArg.vmin_vmax(pa), O.ParamArg.addrspace(pa)), F.is_empty(shape))
    case _: False{}

def sc_var.of(op: O.Op, arg: O.Arg, shape: List<&2, O.Sint>) -> Bool:
  match op:
    case O.OpsPARAM{}: sc_var.pa(arg, shape)
    case _           : False{}

def sc_is_bound_var(+ar: O.Arena, +i: U32) -> Bool:
  Bool.and(sc_var.of(sc_op(ar, i), sc_arg(ar, i), F.param_shape(ar, i, sc_arg(ar, i))), sc_val.some(sc_arg(ar, i)))

# `binds` -- __init__.py:104-106, THE HALF OF `resolve_linear_call` THAT WALL C
# UNBLOCKED:
#
#   binds = {(outer_binds or {}),
#            {i:x.unbound() if x.is_variable else x
#               for i,x in enumerate(linear_call.src[1:])
#               if x.op is Ops.PARAM and x.addrspace is AddrSpace.ALU}}
#
# THE filter and the value are two different questions, and a port that conflates
# them either DROPS a plain ALU PARAM or LEAKS a bound one:
#
# THE ARENA IS THREADED, `LinBinds{ar, m}`, because `unbound` MINTS through
# `UOp.new`, which APPENDS. A map of indices into an arena the caller never
# receives is the defect `gates/uopvars-gate.py` found on 2026-10-31: every count
# row was right and the node was unreachable.
type LinBinds is Data:
  LinBinds{ar: O.Arena, m: Map<&2, U32>}

def LinBinds.ar(x: LinBinds) -> O.Arena:
  match x:
    case LinBinds{ar, m}: ar

def LinBinds.m(x: LinBinds) -> Map<&2, U32>:
  match x:
    case LinBinds{ar, m}: m

def sc_lb_var(+ar: O.Arena, +x: U32) -> Bool:
  sc_var.of(sc_op(ar, x), sc_arg(ar, x), F.param_shape(ar, x, sc_arg(ar, x)))

def sc_lb_alu(op: O.Op, arg: O.Arg) -> Bool:
  match op arg:
    case O.OpsPARAM{} O.AParam{pa}: O.eq_addr(O.ParamArg.addrspace(pa), S.Aalu{})
    case _ _: False{}

def sc_lb_set(+x: U32, +k: U32, +r: LinBinds) -> LinBinds:
  +ar = LinBinds.ar(r)
  +f = F.UOp.unbound(ar, x)
  +u = Bool.pick(U32, sc_lb_var(ar, x), O.Found.i(f), x)
  LinBinds{O.Found.ar(f), Map.set(&2, U32, LinBinds.m(r), U32.show(k), u)}

def sc_lb_one.of(is_alu: Bool, +x: U32, +k: U32, +r: LinBinds) -> LinBinds:
  match is_alu:
    case True{}: sc_lb_set(x, k, r)
    case False{}: r

def sc_lb_one(+x: U32, +k: U32, +r: LinBinds) -> LinBinds:
  sc_lb_one.of(sc_lb_alu(sc_op(LinBinds.ar(r), x), sc_arg(LinBinds.ar(r), x)), x, k, r)

# `xs` LEADS: the termination checker needs to see one argument shrink before any
# other changes, and the accumulator holds the arena `unbound` grew.
def sc_lb_step(xs: List<&2, U32>, +k: U32, +r: LinBinds) -> LinBinds:
  match xs:
    case Nil{}: r
    case x <> t: sc_lb_step(t, U32.add(k, 1), sc_lb_one(x, k, r))

# `binds = {(outer_binds or {}), {...}}` -- THE outer map is the seed and not a
# SECOND PASS, because Python's dict literal applies the right-hand side LAST: an
# INNER bind OVERRIDES an outer one at the same slot, and an outer slot the call
# does not name SURVIVES.  Seeding the accumulator with `outer` gets both for free:
def sc_linear_binds_outer(+outer: Map<&2, U32>, +ar: O.Arena, +call: U32) -> LinBinds:
  sc_lb_step(sc_src_from(ar, call, 1), 0, LinBinds{ar, outer})

def sc_linear_binds(+ar: O.Arena, +call: U32) -> LinBinds:
  sc_linear_binds_outer(Map.new(&2, U32), ar, call)

# `subs` -- __init__.py:109, and it is `variables()`'s ONLY CALLER, so it is what
# stops `variables` being a gated def that nothing uses:
#
#   subs = {v: binds[v.arg.slot] for s in si.src for v in s.variables()
#           if v.arg.slot in binds}
#
# TWO things project out of it and both are rows: a variable whose SLOT is in
# `binds` becomes an entry, and one whose slot is NOT stays OUT. A port that
# keyed by NAME instead of slot, or that dropped the `in binds` test, ADDS entries
# the comprehension never had -- and an over-full subs map substitutes nodes the
# caller never asked about.
#
# `si.src` IS ALL OF `src`, not `src[1:]` -- `binds` walks `src[1:]` and `subs`
# walks `src`, and the difference is the CALL BODY, which is itself a src. That is
# one character in Python and a whole node here.
#
# THE ANSWER IS A `Maybe` BECAUSE `variables()` CAN REFUSE: it mints a
# `_device_num` for a DEVICE range, and a DEVICE range whose end is not readable
# cannot be minted. Returning a SHORTER subs map there would silently substitute
# less than upstream, so the refusal is propagated instead.  THE ARENA IS
# THREADED in `LinBinds`, the same record `binds` uses, because `variables` MINTS.
def sc_subs_var.hit(miss: Bool, +b: U32, +v: U32, +r: LinBinds) -> LinBinds:
  match miss:
    case True{}: r
    case False{}: LinBinds{LinBinds.ar(r), Map.set(&2, U32, LinBinds.m(r), U32.show(v), b)}

# `Map.get` answers a `Sigma`, not the value, so it needs a projection here -- the
# same two-line match `render.bend:1435 cu32.of` and `ctx_get.of` use. The default
# is the NO-SLOT sentinel rather than `0`, because `0` is a legal arena index and a
# missing bind and a bind to node 0 would be the same answer.
def sc_mapget.of(r: Sigma<&1, &1, Map<&2, U32>, _ => U32>) -> U32:
  match r:
    case Tuple{m, v}: v

def sc_mapget(+m: Map<&2, U32>, k: String) -> U32:
  sc_mapget.of(Map.get(U32, O.ParamArg.no_slot(), m, k))

def sc_subs_var.slot(+slot: U32, +v: U32, +binds: Map<&2, U32>, +r: LinBinds) -> LinBinds:
  +b = sc_mapget(binds, U32.show(slot))
  sc_subs_var.hit(U32.is_eq(b, O.ParamArg.no_slot()), b, v, r)

# `v.arg.name is None` IS a third conjunct and it is not decoration: a NAMED
# variable is NOT substituted. `_device_num` is exactly the named one `variables()`
# mints, so a port without this term substitutes a node the caller never bound.
def sc_subs_var.nm(nm: Maybe<&2, String>, +slot: U32, +v: U32, +binds: Map<&2, U32>, +r: LinBinds) -> LinBinds:
  match nm:
    case Some{_}: r
    case None{}: sc_subs_var.slot(slot, v, binds, r)

def sc_subs_var.of(arg: O.Arg, +v: U32, +binds: Map<&2, U32>, +r: LinBinds) -> LinBinds:
  match arg:
    case O.AParam{+pa}: sc_subs_var.nm(O.ParamArg.name(pa), O.ParamArg.slot(pa), v, binds, r)
    case _: r

def sc_subs_var(+v: U32, +binds: Map<&2, U32>, +r: LinBinds) -> LinBinds:
  sc_subs_var.of(sc_arg(LinBinds.ar(r), v), v, binds, r)

def sc_subs_vars(xs: List<&2, U32>, +binds: Map<&2, U32>, +r: LinBinds) -> LinBinds:
  match xs:
    case Nil{}: r
    case v <> t: sc_subs_vars(t, binds, sc_subs_var(v, binds, r))

def sc_subs_one.of(m: Maybe<&2, F.VarR>, +binds: Map<&2, U32>, +r: LinBinds) -> Maybe<&2, LinBinds>:
  match m:
    case None{}: None{}
    case Some{+vr}: Some{sc_subs_vars(F.VarR.xs(vr), binds, LinBinds{F.VarR.ar(vr), LinBinds.m(r)})}

def sc_subs_one(+x: U32, +tb: F.Table, +binds: Map<&2, U32>, +r: LinBinds) -> Maybe<&2, LinBinds>:
  sc_subs_one.of(F.UOp.variables(LinBinds.ar(r), tb, x, O.Arena.budget(LinBinds.ar(r))), binds, r)

def sc_subs_srcs(xs: List<&2, U32>, +tb: F.Table, +binds: Map<&2, U32>, +acc: Maybe<&2, LinBinds>) -> Maybe<&2, LinBinds>:
  match xs acc:
    case Nil{} _: acc
    case _ None{}: None{}
    case x <> t Some{r}: sc_subs_srcs(t, tb, binds, sc_subs_one(x, tb, binds, r))

def sc_apply_subs(+ar: O.Arena, +si: U32, +binds: Map<&2, U32>) -> Maybe<&2, LinBinds>:
  +fx = F.folded(ar)
  sc_subs_srcs(sc_srcs(ar, si), F.Folded.t(fx), binds, Some{LinBinds{ar, Map.new(&2, U32)}})

# `apply_binds` ARM 3'S BODY -- __init__.py:110-111, the last piece:
#
#   subs = {v: binds[v.arg.slot] for s in si.src for v in s.variables() if v.arg.slot in binds}
#   return si.replace(src=tuple(s.substitute(subs, ...) for s in si.src))
#
# TWO halves and both now exist: `subs` is `sc_apply_subs` (the `variables()`
# consumer) and `s.substitute(subs)` is `codegen/__init__.bend`'s `UOp.substitute`.
# BEFORE them this arm was an arm number and nothing ELSE.
#
# `si.src` IS ALL OF `src` in BOTH places, and that is the same one character
# `subs` turns on -- a port that threaded `src[1:]` here would substitute the call's
# params and leave its BODY alone.
#
# THE arena is threaded all the way through: `subs` mints (a DEVICE range's
# `_device_num`), each `substitute` mints (it rebuilds), and `UOp.new` mints the
# result. `SBind{ar, i}` is the answer because a node index without the arena that
# holds it is the defect `gates/uopvars-gate.py` found twice.
type SBind is Data:
  SBind{ar: O.Arena, i: U32}

def SBind.ar(x: SBind) -> O.Arena:
  match x:
    case SBind{ar, i}: ar

def SBind.i(x: SBind) -> U32:
  match x:
    case SBind{ar, i}: i

def sc_maybe_u32(m: Maybe<&2, U32>) -> U32:
  match m:
    case None{}: O.ParamArg.no_slot()
    case Some{i}: i

type SSub is Data:
  SSub{ar: O.Arena, xs: List<&2, U32>}

def SSub.ar(x: SSub) -> O.Arena:
  match x:
    case SSub{ar, xs}: ar

def SSub.xs(x: SSub) -> List<&2, U32>:
  match x:
    case SSub{ar, xs}: xs

def sc_src_one.of(p: (O.Arena & Maybe<&2, U32> & Map<&2, U32>), +r: SSub) -> SSub:
  (ar, ms, m) = p
  SSub{ar, List.append(&2, U32, SSub.xs(r), [sc_maybe_u32(ms)])}

def sc_src_one(+x: U32, +subs: Map<&2, U32>, +r: SSub) -> SSub:
  sc_src_one.of(UOp.substitute(SSub.ar(r), x, subs), r)

def sc_src_lst(xs: List<&2, U32>, +subs: Map<&2, U32>, +r: SSub) -> SSub:
  match xs:
    case Nil{}: r
    case x <> t: sc_src_lst(t, subs, sc_src_one(x, subs, r))

def sc_ab3.of(m: Maybe<&2, LinBinds>, +si: U32) -> Maybe<&2, SBind>:
  match m:
    case None{}: None{}
    case Some{+lb}:
      +r = sc_src_lst(sc_srcs(LinBinds.ar(lb), si), LinBinds.m(lb), SSub{LinBinds.ar(lb), Nil{}})
      +f = O.UOp.new(SSub.ar(r), O.Arena.op(SSub.ar(r), si), SSub.xs(r),
                     O.Arena.arg(SSub.ar(r), si), O.Arena.tag(SSub.ar(r), si))
      Some{SBind{O.Found.ar(f), O.Found.i(f)}}

def sc_apply_binds3(+ar: O.Arena, +si: U32, +binds: Map<&2, U32>) -> Maybe<&2, SBind>:
  sc_ab3.of(sc_apply_subs(ar, si, binds), si)

# `t not in k.backward_slice` -- ops.py:1378 is `toposort(enter_calls=False)` minus
# self, and the `t is not k` test runs FIRST, so self may stay in the list.
def sc_in_bs(+ar: O.Arena, +k: U32, +t: U32) -> Bool:
  List.contains(U32, U32.is_eq, O.UOp.toposort_nocalls(O.Arena.budget(ar), ar, k), t)

# THE FOUR DICTS. Python's `dict[UOp, X]` is a `List<&2, X>` of one-key records,
# the lookup is a linear scan and the write is a rebuild -- the same bill
# `Kahn.get` in fold.bend pays for its `List` table.
#
#   children: dict[UOp, list[UOp]]                         -> List<Kid>
#   in_degree: dict[UOp, int]                              -> List<Dep>
#   writes: dict[UOp, list[tuple[UOp, tuple[UOp, ...]]]]   -> List<Wrn>
#   reads: list[tuple[UOp, UOp, UOp]]                      -> List<Rd>

type Kid is Data:
  Kid{k: U32, vs: List<&2, U32>}

type Dep is Data:
  Dep{k: U32, d: U32}

type Wrt is Data:
  Wrt{a: U32, ks: List<&2, U32>}

type Wrn is Data:
  Wrn{s: U32, vs: List<&2, Wrt>}

type Rd is Data:
  Rd{u: U32, k: U32, s: U32}

type Ctx is Data:
  Ctx{kids: List<&2, Kid>, degs: List<&2, Dep>, wrns: List<&2, Wrn>, rds: List<&2, Rd>}

def Ctx.of(kids: List<&2, Kid>, degs: List<&2, Dep>, wrns: List<&2, Wrn>, rds: List<&2, Rd>) -> Ctx:
  Ctx{kids, degs, wrns, rds}

def Ctx.kids(x: Ctx) -> List<&2, Kid>:
  match x:
    case Ctx{kids, degs, wrns, rds}: kids

def Ctx.degs(x: Ctx) -> List<&2, Dep>:
  match x:
    case Ctx{kids, degs, wrns, rds}: degs

def Ctx.wrns(x: Ctx) -> List<&2, Wrn>:
  match x:
    case Ctx{kids, degs, wrns, rds}: wrns

def Ctx.rds(x: Ctx) -> List<&2, Rd>:
  match x:
    case Ctx{kids, degs, wrns, rds}: rds

# `children.get(k, [])`
def kg_pick(hit: Bool, acc: List<&2, U32>, vs: List<&2, U32>) -> List<&2, U32>:
  match hit:
    case True{} : vs
    case False{}: acc

def kg_go(+ks: List<&2, Kid>, +k: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match ks:
    case Nil{}          : acc
    case Kid{j, vs} <> t: kg_go(t, k, kg_pick(U32.is_eq(j, k), acc, vs))

def kg(c: Ctx, +k: U32) -> List<&2, U32>:
  kg_go(Ctx.kids(c), k, Nil{})

# `writes.get(s, [])`
def wg_pick(hit: Bool, acc: List<&2, Wrt>, vs: List<&2, Wrt>) -> List<&2, Wrt>:
  match hit:
    case True{} : vs
    case False{}: acc

def wg_go(+ws: List<&2, Wrn>, +s: U32, acc: List<&2, Wrt>) -> List<&2, Wrt>:
  match ws:
    case Nil{}           : acc
    case Wrn{j, vs} <> t : wg_go(t, s, wg_pick(U32.is_eq(j, s), acc, vs))

def wg(c: Ctx, +s: U32) -> List<&2, Wrt>:
  wg_go(Ctx.wrns(c), s, Nil{})

# `in_degree.get(k, 0)`
def dg_pick(hit: Bool, acc: U32, d: U32) -> U32:
  match hit:
    case True{} : d
    case False{}: acc

def dg_go(+ds: List<&2, Dep>, +k: U32, acc: U32) -> U32:
  match ds:
    case Nil{}          : acc
    case Dep{j, d} <> t : dg_go(t, k, dg_pick(U32.is_eq(j, k), acc, d))

def dg(c: Ctx, +k: U32) -> U32:
  dg_go(Ctx.degs(c), k, 0)

# `children.setdefault(t, []).append(k)`: insert the key if it is missing, append
# if it is not. `ka` is also the whole of `in_degree[t] += 1`'s partner in the
# WAR pass, where the key is `k` and the appended value is `t`.
# THE two rules every rebuild scan in this file follows, and both were bugs
# before they were rules:
#
#   1. the entry goes back IN FRONT of the rebuilt tail. `List.append(a, A, xs,
#      ys)` is `xs ++ ys`, so `[new] ++ r` and NOT `r ++ [new]`. The second put
#      every updated key at the END of the list.
#   2. the `Nil{}` arm INSERTS the key only if the walk did not already find it,
#      so `found` accumulates down the tail. Without that, `in_degree[k] += 1`
#      left a SECOND entry for `k` at the end and fx2 grew five `in_degree`
#      entries for three kernels.
#
# `COUNT_fx*_degs`, `COUNT_fx*_zero` and `fx2_marks` are the rows that see both.
# `children.setdefault(KEY, []).append(VAL)`, so `ka`'s two U32s are the KEY and
# the appended VALUE -- and THE two call sites disagree, which is the whole trap:
#   RAW  `children.setdefault(t, []).append(k)`   __init__.py:55 -> `ka(c, t, k)`
#   WAR  `children.setdefault(k, []).append(t)`   __init__.py:64 -> `ka(c, k, t)`
# Reading the WAR line as the RAW one made `children[Kb] = [Kb]` -- a SELF edge --
# and `in_degree[Kb] -= 1` then decremented a degree that was already zero, the
# Kahn loop stopped draining and `fx2_lin_n` ran to the fuel. `fx2_marks=231` and
# `COUNT_fx2_kidn=1` are the rows that see it.
def ka_tail(found: Bool, key: U32, val: U32) -> List<&2, Kid>:
  match found:
    case True{} : Nil{}
    case False{}: [Kid{key, [val]}]

def ka_pick(hit: Bool, r: List<&2, Kid>, j: U32, vs: List<&2, U32>, val: U32) -> List<&2, Kid>:
  match hit:
    case True{} : List.append(&2, Kid, [Kid{j, List.append(&2, U32, vs, [val])}], r)
    case False{}: List.append(&2, Kid, [Kid{j, vs}], r)

def ka_go(+ks: List<&2, Kid>, found: Bool, +key: U32, +val: U32) -> List<&2, Kid>:
  match ks:
    case Nil{}          : ka_tail(found, key, val)
    case Kid{j, vs} <> t:
      r = ka_go(t, Bool.or(found, U32.is_eq(j, key)), key, val)
      ka_pick(U32.is_eq(j, key), r, j, vs, val)

def ka(+c: Ctx, key: U32, val: U32) -> Ctx:
  Ctx.of(ka_go(Ctx.kids(c), False{}, key, val), Ctx.degs(c), Ctx.wrns(c), Ctx.rds(c))

# the same, for a LIST of keys, IN ORDER -- the order is what the Kahn loop pops.
def km_go(+ts: List<&2, U32>, +c: Ctx, +val: U32) -> Ctx:
  match ts:
    case Nil{}    : c
    case t <> rest: km_go(rest, ka(c, t, val), val)

def km(c: Ctx, ts: List<&2, U32>, val: U32) -> Ctx:
  km_go(ts, c, val)

# `in_degree[k] += n`, WITH Python's KeyError folded in: `n` is 0 for the
# `setdefault` and `t` is always a kernel of some `_split_after`, so the key is
# always there already. `in_degree.setdefault(k, 0)` is therefore `da(c, k, 0)`
# at its one call site, and the INSERTION lands where Python's does.
def da_tail(found: Bool, k: U32, n: U32) -> List<&2, Dep>:
  match found:
    case True{} : Nil{}
    case False{}: [Dep{k, n}]

def da_pick(hit: Bool, r: List<&2, Dep>, j: U32, d: U32, k: U32, n: U32) -> List<&2, Dep>:
  match hit:
    case True{} : List.append(&2, Dep, [Dep{j, U32.add(d, n)}], r)
    case False{}: List.append(&2, Dep, [Dep{j, d}], r)

def da_go(+ds: List<&2, Dep>, found: Bool, +k: U32, +n: U32) -> List<&2, Dep>:
  match ds:
    case Nil{}          : da_tail(found, k, n)
    case Dep{j, d} <> t :
      r = da_go(t, Bool.or(found, U32.is_eq(j, k)), k, n)
      da_pick(U32.is_eq(j, k), r, j, d, k, n)

def da(+c: Ctx, +k: U32, n: U32) -> Ctx:
  Ctx.of(Ctx.kids(c), da_go(Ctx.degs(c), False{}, k, n), Ctx.wrns(c), Ctx.rds(c))

# `writes.setdefault(s, []).append(w)`
def wa_tail(found: Bool, s: U32, +w: Wrt) -> List<&2, Wrn>:
  match found:
    case True{} : Nil{}
    case False{}: [Wrn{s, [w]}]

def wa_pick(hit: Bool, r: List<&2, Wrn>, j: U32, vs: List<&2, Wrt>, s: U32, w: Wrt) -> List<&2, Wrn>:
  match hit:
    case True{} : List.append(&2, Wrn, [Wrn{j, List.append(&2, Wrt, vs, [w])}], r)
    case False{}: List.append(&2, Wrn, [Wrn{j, vs}], r)

def wa_go(+ws: List<&2, Wrn>, found: Bool, +s: U32, +w: Wrt) -> List<&2, Wrn>:
  match ws:
    case Nil{}           : wa_tail(found, s, w)
    case Wrn{j, vs} <> t :
      r = wa_go(t, Bool.or(found, U32.is_eq(j, s)), s, w)
      wa_pick(U32.is_eq(j, s), r, j, vs, s, w)

def wa(+c: Ctx, +s: U32, +w: Wrt) -> Ctx:
  Ctx.of(Ctx.kids(c), Ctx.degs(c), wa_go(Ctx.wrns(c), False{}, s, w), Ctx.rds(c))

# `reads += [(u, k, st) for st in read_states]` -- the APPEND is the fold, so the
# accumulator is `Ctx.rds` itself and there is no bulk append to write.
def rr_go(rs: List<&2, U32>, +u: U32, +k: U32, +ds: List<&2, Rd>) -> List<&2, Rd>:
  match rs:
    case Nil{}     : ds
    case s <> rest : rr_go(rest, u, k, List.append(&2, Rd, ds, [Rd{u, k, s}]))

def rd(+c: Ctx, rsts: List<&2, U32>, u: U32, k: U32) -> Ctx:
  Ctx.of(Ctx.kids(c), Ctx.degs(c), Ctx.wrns(c), rr_go(rsts, u, k, Ctx.rds(c)))

# `[st for s in ss for st in _states(s)]` -- one flatten, and `H.flatten_u32` is
# the one already written for `ended_of.flat`.
def so_go(+ar: O.Arena, ss: List<&2, U32>, acc: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match ss:
    case Nil{}     : acc
    case s <> rest : so_go(ar, rest, List.append(&2, List<&2, U32>, acc, [sc_states(sc_fuel(ar), ar, s)]))

def sc_states_of(+ar: O.Arena, ss: List<&2, U32>) -> List<&2, U32>:
  H.flatten_u32(so_go(ar, ss, Nil{}))

# PASS ONE, `__init__.py:39-56`. Five defs, one per Python scope, in Python's
# order: the per-`t` RAW fold, the per-kernel body, the per-kernels fold, the
# per-AFTER body and the toposort walk.
# `for st in read_states + [st for s in after_deps for st in _states(s)]:
#    if st.op is AFTER: for t in _split_after(st)[0]: ...` -- the `t` list.
def ts_step.of(aft: Bool, +ar: O.Arena, +s: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match aft:
    case True{} : List.append(&2, U32, acc, Split.ks(sc_split(ar, s)))
    case False{}: acc

def ts_step(+ar: O.Arena, +s: U32, acc: List<&2, U32>) -> List<&2, U32>:
  ts_step.of(sc_is_after(ar, s), ar, s, acc)

def ts_go(+ar: O.Arena, sts: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match sts:
    case Nil{}     : acc
    case s <> rest : ts_go(ar, rest, ts_step(ar, s, acc))

def sc_ts(+ar: O.Arena, sts: List<&2, U32>) -> List<&2, U32>:
  ts_go(ar, sts, Nil{})

# `prev_kernels = set(_split_after(prev_state)[0]) if prev_state.op is AFTER else
# set()` and `tuple(k for k in kernels if k not in prev_kernels)`.
def nk_pick(have: Bool, acc: List<&2, U32>, k: U32) -> List<&2, U32>:
  match have:
    case True{} : acc
    case False{}: List.append(&2, U32, acc, [k])

def nk_go(+ks: List<&2, U32>, +pk: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ks:
    case Nil{}    : acc
    case k <> rest: nk_go(rest, pk, nk_pick(List.contains(U32, U32.is_eq, pk, k), acc, k))

def sc_pks.of(aft: Bool, +ar: O.Arena, prev: U32) -> List<&2, U32>:
  match aft:
    case True{} : Split.ks(sc_split(ar, prev))
    case False{}: Nil{}

def sc_pks(+ar: O.Arena, +prev: U32) -> List<&2, U32>:
  sc_pks.of(sc_is_after(ar, prev), ar, prev)

def sc_newks(+pk: List<&2, U32>, ks: List<&2, U32>) -> List<&2, U32>:
  nk_go(ks, pk, Nil{})

# `kernel_deps = k.src[0].src[1:] if k.op is END else k.src[1:]`
def sc_kdeps.of(op: O.Op, +ar: O.Arena, +k: U32) -> List<&2, U32>:
  match op:
    case O.OpsEND{}: sc_src_from(ar, sc_src0(ar, k), 1)
    case _          : sc_src_from(ar, k, 1)

def sc_kdeps(+ar: O.Arena, +k: U32) -> List<&2, U32>:
  sc_kdeps.of(sc_op(ar, k), ar, k)

# ONE KERNEL, `__init__.py:45-56`: the `setdefault`, the reads, the RAW `t`s.
# `in_degree[k] += 1` RUNS ONCE PER `t`, so the addend is the LENGTH of the `t`
# list and not a constant -- and it is the SAME def as the `setdefault(k, 0)`,
# because `da` inserts `Dep{k, n}` when the key is missing. fx5 is the only
# fixture with a RAW edge, so `COUNT_fx5_zero=1` and `COUNT_fx5_cyc=1` are the
# only rows that see a non-zero `in_degree` out of pass one; with a constant 0 fx5
# linearized as Ka,Kb and the edge ran the wrong way.
def sk_one.of(+rsts: List<&2, U32>, +c: Ctx, +u: U32, +k: U32, adsts: List<&2, U32>, +ar: O.Arena) -> Ctx:
  +ts = sc_ts(ar, List.append(&2, U32, rsts, adsts))
  km(da(rd(c, rsts, u, k), k, U32.from_nat(List.length(&2, U32, ts))), ts, k)

def sk_one(+ar: O.Arena, +u: U32, +k: U32, adsts: List<&2, U32>, c: Ctx) -> Ctx:
  sk_one.of(sc_states_of(ar, sc_kdeps(ar, k)), c, u, k, adsts, ar)

def sk(fuel: Nat, +ar: O.Arena, +u: U32, ks: List<&2, U32>, +adsts: List<&2, U32>, +c: Ctx) -> Ctx:
  match fuel:
    case 0n: c
    case 1n+p:
      match ks:
        case Nil{}    : c
        case k <> rest: sk(p, ar, u, rest, adsts, sk_one(ar, u, k, adsts, c))

# `writes.setdefault(prev_state, []).append((u, newks))` with
# `prev_state = _unwrap_src(u.src[0])`. `sc_pks` re-reads `prev_state` because
# Python evaluates the conditional before the append.
def sw_wr(+ar: O.Arena, +u: U32, c: Ctx, ks: List<&2, U32>) -> Ctx:
  wa(c, sc_unwrap(ar, sc_src0(ar, u)), Wrt{u, sc_newks(sc_pks(ar, sc_unwrap(ar, sc_src0(ar, u))), ks)})

# THE BODY FOR ONE AFTER. `sw` splits `u`, `sw_wr` writes `writes`, and `sk`
# walks the kernels -- Python's four statements in Python's order.
def sw_run(+c: Ctx, +ar: O.Arena, +u: U32, +sp: Split) -> Ctx:
  match sp:
    case Split{ks, ds}:
      sk(O.Arena.budget(ar), ar, u, ks, sc_states_of(ar, ds), sw_wr(ar, u, c, ks))

def sw.of(after: Bool, +c: Ctx, +ar: O.Arena, +u: U32) -> Ctx:
  match after:
    case False{}: c
    case True{} : sw_run(c, ar, u, sc_split(ar, u))

def sw.ar(after: Bool, +ar: O.Arena, +u: U32, +c: Ctx) -> Ctx:
  sw.of(after, c, ar, u)

def sa(fuel: Nat, +ar: O.Arena, us: List<&2, U32>, +c: Ctx) -> Ctx:
  match fuel:
    case 0n: c
    case 1n+p:
      match us:
        case Nil{}     : c
        case +u <> rest: sa(p, ar, rest, sw.ar(sc_is_after(ar, u), ar, u, c))

# THE TOPI: `for u in sched_sink.toposort(gate_kernel_sink)`. The fuel is the
# budget, which ops.bend calls EXACT: one pop per pushed frame and a frame is
# pushed once per edge plus once per gated node.
def pass1(+ar: O.Arena, +sink: U32) -> Ctx:
  sa(O.Arena.budget(ar), ar, sc_topo_of(O.Arena.budget(ar), ar, sink), Ctx.of(Nil{}, Nil{}, Nil{}, Nil{}))

# PASS TWO, the WAR loop, `__init__.py:59-65`. Three defs for three scopes.

def wt_keep(+ar: O.Arena, +k: U32, +t: U32) -> Bool:
  Bool.and(Bool.not(U32.is_eq(t, k)), Bool.not(sc_in_bs(ar, k, t)))

def wt.of(keep: Bool, +c: Ctx, +k: U32, +t: U32) -> Ctx:
  match keep:
    case True{} : ka(da(c, t, 1), k, t)
    case False{}: c

def wt(+ar: O.Arena, +k: U32, +t: U32, c: Ctx) -> Ctx:
  wt.of(wt_keep(ar, k, t), c, k, t)

def wt_go(fuel: Nat, ts: List<&2, U32>, +ar: O.Arena, +k: U32, +c: Ctx) -> Ctx:
  match fuel:
    case 0n: c
    case 1n+p:
      match ts:
        case Nil{}    : c
        case t <> rest: wt_go(p, rest, ar, k, wt(ar, k, t, c))

# `for a, write_kernels in writes.get(s, []): if a is u: continue`
def ww.of(same: Bool, wks: List<&2, U32>, +c: Ctx, +ar: O.Arena, +k: U32) -> Ctx:
  match same:
    case True{} : c
    case False{}: wt_go(sc_fuel(ar), wks, ar, k, c)

def ww(fuel: Nat, ws: List<&2, Wrt>, +ar: O.Arena, +u: U32, +k: U32, +c: Ctx) -> Ctx:
  match fuel:
    case 0n: c
    case 1n+p:
      match ws:
        case Nil{}             : c
        case Wrt{a, wks} <> st : ww(p, st, ar, u, k, ww.of(U32.is_eq(a, u), wks, c, ar, k))

# `for u, k, s in reads` -- reads in INSERTION order, which is the order the
# toposort met the AFTERs and that decides the WAR edges.
def war(fuel: Nat, +ar: O.Arena, rds: List<&2, Rd>, +c: Ctx) -> Ctx:
  match fuel:
    case 0n: c
    case 1n+p:
      match rds:
        case Nil{}          : c
        case Rd{u, k, s} <> st: war(p, ar, st, ww(sc_fuel(ar), wg(c, s), ar, u, k, c))

def pass2(+ar: O.Arena, +c: Ctx) -> Ctx:
  war(sc_fuel(ar), ar, Ctx.rds(c), c)

# PASS THREE, `__init__.py:67-80`. TWO records, because the queue is the one
# piece of loop state whose SHAPE changes every turn and a fold that must return
# both its accumulator and a queue needs a record -- `Sized` in fold.bend and
# `Kahn` here are the same bill. The queue is a `List` in Python's DEQUE ORDER
# (`popleft` is a head pop, `append` is a tail-append) and `Lin.out` is appended
# too, so both are already in the order Python has them and nothing reverses.

type Lin is Data:
  Lin{ar: O.Arena, c: Ctx, out: List<&2, U32>}

type Q is Data:
  Q{q: List<&2, U32>, l: Lin}

def Lin.ar(x: Lin) -> O.Arena:
  match x:
    case Lin{ar, c, out}: ar

def Lin.c(x: Lin) -> Ctx:
  match x:
    case Lin{ar, c, out}: c

def Lin.out(x: Lin) -> List<&2, U32>:
  match x:
    case Lin{ar, c, out}: out

# `linearized.append(...)` -- the arena moves on because `replace` interned.
# `in_degree[x] -= n`, the one write the Kahn loop makes to the four dicts.
def Lin.dec(+l: Lin, x: U32, n: U32) -> Lin:
  match l:
    case Lin{ar, c, out}: Lin{ar, da(c, x, n), out}

def Q.q(x: Q) -> List<&2, U32>:
  match x:
    case Q{q, l}: q

def Q.l(x: Q) -> Lin:
  match x:
    case Q{q, l}: l

# `queue = deque(k for k,v in in_degree.items() if v == 0)` -- `in_degree`'s
# INSERTION order, which `da` preserves and which decides the linearization.
def z_pick(z: Bool, acc: List<&2, U32>, k: U32) -> List<&2, U32>:
  match z:
    case True{} : List.append(&2, U32, acc, [k])
    case False{}: acc

def z_go(+ds: List<&2, Dep>, acc: List<&2, U32>) -> List<&2, U32>:
  match ds:
    case Nil{}          : acc
    case Dep{k, d} <> t : z_go(t, z_pick(U32.is_zero(d), acc, k))

def zero(c: Ctx) -> List<&2, U32>:
  z_go(Ctx.degs(c), Nil{})

# `buf_uops = tuple(_unwrap_src(s).buf_uop for s in k.src[1:] if not s.is_bound_var)`
def bu_step.of(bnd: Bool, +ar: O.Arena, +s: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match bnd:
    case True{} : acc
    case False{}: List.append(&2, U32, acc, [sc_buf_uop(ar, sc_unwrap(ar, s))])

def bu_step(+ar: O.Arena, +s: U32, acc: List<&2, U32>) -> List<&2, U32>:
  bu_step.of(sc_is_bound_var(ar, s), ar, s, acc)

def bu_go(+ar: O.Arena, ss: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}     : acc
    case s <> rest : bu_go(ar, rest, bu_step(ar, s, acc))

# `k.replace(src=(k.body, *buf_uops))`. `k` is a CALL here -- __init__.py:75
# asserts it -- so `k.body` is `src[0]`. This is the ONE place in the file that
# interns, so it is the ONE place the arena is handed back.
def replace(+ar: O.Arena, +k: U32) -> O.Found:
  O.UOp.new(ar, sc_op(ar, k),
    List.append(&2, U32, [sc_src0(ar, k)], bu_go(ar, sc_src_from(ar, k, 1), Nil{})),
    sc_arg(ar, k), sc_tag(ar, k))

# `k = rk.src[0] if rk.op is END else rk`
def kernel.of(op: O.Op, +ar: O.Arena, +rk: U32) -> U32:
  match op:
    case O.OpsEND{}: sc_src0(ar, rk)
    case _          : rk

def kernel(+ar: O.Arena, +rk: U32) -> U32:
  kernel.of(sc_op(ar, rk), ar, rk)

# `for x in children.get(rk, []): in_degree[x] -= 1; if in_degree[x] == 0:
# queue.append(x)` -- the push is a cons because the queue is a stack here.
def lk.put(z: Bool, q: List<&2, U32>, nl: Lin, x: U32) -> Q:
  match z:
    case True{} : Q{List.append(&2, U32, q, [x]), nl}
    case False{}: Q{q, nl}

def lk.of(+e: U32, q: List<&2, U32>, +l: Lin, +x: U32) -> Q:
  lk.put(U32.is_zero(e), q, Lin.dec(l, x, e), x)

def lk(q: List<&2, U32>, +l: Lin, +x: U32) -> Q:
  lk.of(U32.sub(dg(Lin.c(l), x), 1), q, l, x)

def lk_go(fuel: Nat, xs: List<&2, U32>, q: List<&2, U32>, +l: Lin) -> Q:
  match fuel:
    case 0n: Q{q, l}
    case 1n+p:
      match xs:
        case Nil{}    : Q{q, l}
        case x <> rest:
          +t = lk(q, l, x)
          lk_go(p, rest, Q.q(t), Q.l(t))

# `linearized.append(k.replace(...))`, and the queue's new head -- so the Lin's
# own `out` grows and `Lin.put` is not needed; the popped node leaves `l` behind.
def lh.put(+f: O.Found, rest: List<&2, U32>, +l: Lin) -> Lin:
  match l:
    case Lin{ar, c, out}: Lin{O.Found.ar(f), c, List.append(&2, U32, out, [O.Found.i(f)])}

def lh(rk: U32, rest: List<&2, U32>, +l: Lin) -> Lin:
  lh.put(replace(Lin.ar(l), kernel(Lin.ar(l), rk)), rest, l)

# THE WHILE, and the whole of it is ONE recursive def. The queue is `ln_go`'s OWN
# PARAMETER and not a field, because `Q.q(s)` is a CALL and a `match` may not
# scrutinise a call; so the kids loop answers a `Q`, a `+` local holds it, and the
# self-call unpacks it in tail position.
def ln_go(fuel: Nat, q: List<&2, U32>, +l: Lin) -> Lin:
  match fuel:
    case 0n   : l
    case 1n+p :
      match q:
        case Nil{}     : l
        case +rk <> +rest:
          +t = lk_go(sc_fuel(Lin.ar(l)), kg(Lin.c(l), rk), rest, lh(rk, rest, l))
          ln_go(p, Q.q(t), Q.l(t))

def lin(+ar: O.Arena, +c: Ctx) -> Lin:
  ln_go(sc_fuel(ar), zero(c), Lin{ar, c, Nil{}})

# `create_schedule` -- __init__.py:32-80, and `linear` is the `return UOp(Ops.
# LINEAR, src=tuple(linearized))`.

# THE KERNELS OF A `LINEAR`, as a DEF. `Lin.out` is a qualified accessor and
# `SCH.Lin` does not resolve through a module alias from another file (`expected :
# SCH.Lin`), so a caller that holds a `Lin` from `schedule()` reaches the list here.
def lin_kernels(+x: Lin) -> List<&2, U32>: Lin.out(x)

def lin_ar(+x: Lin) -> O.Arena: Lin.ar(x)

def linear(+x: Lin) -> O.Found:
  O.UOp.new(Lin.ar(x), O.OpsLINEAR{}, Lin.out(x), O.ANone{}, O.TNone{})

# UPSTREAM'S ASSERT, AS A QUESTION AND AS AN EMPTY ANSWER.
# `schedule/__init__.py:46`: `if k.op is Ops.END: assert k.src[0].op is Ops.CALL,
# f"END src[0] should be KERNEL, not {k.src[0].op}"`.
#
# THE PORT CANNOT ASSERT, AND WHAT IT DID INSTEAD WAS THE WORST ANSWER: the END is
# unwrapped to its STORE (`kernel.of`), `replace` keeps the destination and the
# buffers and DROPS the value, and the schedule renders a kernel that writes a
# constant -- `*(buf0+Lidx0) = 1`. SO AN END WHOSE src0 IS NOT A CALL IS NOT A
# KERNEL, AND A SCHEDULE HOLDING ONE IS EMPTY: a schedule missing a kernel is a
# schedule missing an output, and upstream's answer to that graph is a crash.
def sc_unbacked(+ar: O.Arena, +i: U32) -> Bool:
  Bool.and(sc_is(ar, i, O.OpsEND{}), Bool.not(sc_is(ar, sc_src0(ar, i), O.OpsCALL{})))

def sched_unbacked.go(+ar: O.Arena, +us: List<&2, U32>, acc: Bool) -> Bool:
  match us:
    case Nil{}: acc
    case u <> t: sched_unbacked.go(ar, t, Bool.or(acc, sc_unbacked(ar, u)))

# THE QUESTION, FOR THE CALLER: does this graph carry an END that no CALL backs?
# A graph whose kernel graph was never SPLIT -- `split_store` refused -- is the
# graph that answers True, and it is the graph upstream asserts on.
def sched_unbacked(+ar: O.Arena, +sink: U32) -> Bool:
  sched_unbacked.go(ar, sc_topo_of(O.Arena.budget(ar), ar, sink), False{})

def sched_pick(+ar: O.Arena, +c: Ctx, unbacked: Bool) -> Lin:
  match unbacked:
    case True{}: Lin{ar, c, Nil{}}
    case _: lin(ar, c)

def schedule(+ar: O.Arena, +sink: U32) -> Lin:
  +c = pass2(ar, pass1(ar, sink))
  sched_pick(ar, c, sched_unbacked(ar, sink))

# `if any(in_degree.values()): raise RuntimeError("cycle detected in assign
# graph")` -- a raise the TODO above cannot make, so what IS observable is the
# set of KEYS with a non-zero degree, and `fx2_cycle` asks whether it is empty.
def cy_pick(z: Bool, acc: List<&2, U32>, k: U32) -> List<&2, U32>:
  match z:
    case True{} : acc
    case False{}: k <> acc

def cy_go(+ds: List<&2, Dep>, acc: List<&2, U32>) -> List<&2, U32>:
  match ds:
    case Nil{}          : acc
    case Dep{k, d} <> t : cy_go(t, cy_pick(U32.is_zero(d), acc, k))

def cycles(c: Ctx) -> Nat:
  List.length(&2, U32, cy_go(Ctx.degs(c), Nil{}))

# `used_vars` AND `var_vals` -- __init__.py:279-291, THE TAIL OF
# `create_linear_with_vars` AND the one piece of it nothing above it blocks.
#
#   used_vars = set().union(*[{v.expr for v in si.src[0].variables()} for si in linear.src])
#   var_vals: dict[str,int] = {}
#   for b in big_sink.src[1:]:
#
# THE rest of its function is two passes and one transform. `transform_to_call` needs
# `pm_callify_ctx_collect` and `pm_replace_buf`; the passes are `pm_resolve_linear_call` and
# `pm_copy_from_store`. THIS half needs neither: it reads `linear`, which `create_schedule`
# produces and `schedsched-gate` now checks against CPython, and `big_sink.src[1:]`.
#
# `si.src[0]` IS the kernel'S body and not the kernel: `linearizer` builds each kernel as
# `k.replace(src=(k.body, *buf_uops))`, so `src[0]` is the body SINK. Reading `variables()`
# off the KERNEL instead would also walk the BUFFER args, which is the difference between
# this and `apply_binds`' arm 3 (`for s in si.src for v in s.variables()`).
#
# THREE answers and each has a row: a USED bind lands in `var_vals`, an UNUSED bind is
# SKIPPED, and a MISMATCH raises where Python raises. A raise cannot be a row, so `bad` is.
# `bad` is an `or`, so ONE mismatch does not hide a second.
#
# TWO choices here are unobservable and are made for shape, NOT for a row. Upstream
# OVERWRITES `var_vals[nm]`; this keeps the FIRST value, because a second write of one name
# is exactly the mismatch case and after `bad` the value is not read. And `sv_get` keeps the
# LAST match; all stored values for one name are equal unless `bad` is set. WRITING BOTH
# BRANCHES of either as IF THEY differed would be a row that cannot go red.
type VVal is Data:
  VVal{nm: String, v: O.Const}

type SVar is Data:
  SVar{ar: O.Arena, us: List<&2, String>, vs: List<&2, VVal>, bad: Bool}

def SVar.ar(x: SVar) -> O.Arena:
  match x:
    case SVar{ar, us, vs, bad}: ar

def SVar.us(x: SVar) -> List<&2, String>:
  match x:
    case SVar{ar, us, vs, bad}: us

def SVar.vs(x: SVar) -> List<&2, VVal>:
  match x:
    case SVar{ar, us, vs, bad}: vs

def SVar.bad(x: SVar) -> Bool:
  match x:
    case SVar{ar, us, vs, bad}: bad

# `set()`: one entry per NAME, FIRST-SEEN order. The same shape as `helpers.bend`'s
# `dedup_str.put`, which is why it is five lines and not a table.
def sv_us(has: Bool, acc: List<&2, String>, +nm: String) -> List<&2, String>:
  match has:
    case True{} : acc
    case False{}: List.append(&2, String, acc, [nm])

def sv_nm.nm(nm: Maybe<&2, String>, +r: SVar) -> SVar:
  match nm:
    case None{}  : r
    case Some{+n}: SVar{SVar.ar(r), sv_us(List.contains(String, String.eq, SVar.us(r), n), SVar.us(r), n),
                        SVar.vs(r), SVar.bad(r)}

def sv_names(xs: List<&2, U32>, +r: SVar) -> SVar:
  match xs:
    case Nil{}  : r
    case x <> t : sv_names(t, sv_nm.nm(O.UOp.expr(SVar.ar(r), x), r))

def sv_one(m: Maybe<&2, F.VarR>, +r: SVar) -> SVar:
  match m:
    case None{}   : r
    case Some{+vr}: sv_names(F.VarR.xs(vr), SVar{F.VarR.ar(vr), SVar.us(r), SVar.vs(r), SVar.bad(r)})

def sv_kernel(+si: U32, +r: SVar) -> SVar:
  +ar = SVar.ar(r)
  +bd = Maybe.default(&2, U32, sc_body(ar, si), 0)
  +fx = F.folded(ar)
  sv_one(F.UOp.variables(ar, F.Folded.t(fx), bd, O.Arena.budget(ar)), r)

def sv_kernels(xs: List<&2, U32>, +r: SVar) -> SVar:
  match xs:
    case Nil{}  : r
    case x <> t : sv_kernels(t, sv_kernel(x, r))

# `var_vals.get(nm, val)` -- the DEFAULT IS `val` because upstream's default is `val`, so
# an absent name and a name bound to the same value are the SAME outcome. `CInvalid{}` is
# never a bound value, so a sentinel was available; it is not used, because using it would
# mean writing a second rule for a case upstream does not have.
def sv_get.pick(hit: Bool, acc: O.Const, v: O.Const) -> O.Const:
  match hit:
    case True{} : v
    case False{}: acc

def sv_get.go(vs: List<&2, VVal>, +nm: String, acc: O.Const) -> O.Const:
  match vs:
    case Nil{}          : acc
    case VVal{j, v} <> t: sv_get.go(t, nm, sv_get.pick(String.eq(j, nm), acc, v))

def sv_get(vs: List<&2, VVal>, nm: String, d: O.Const) -> O.Const:
  sv_get.go(vs, nm, d)

# insert-if-absent, keeping the FIRST value and the insertion order.
def sv_set_tail(found: Bool, +nm: String, +v: O.Const) -> List<&2, VVal>:
  match found:
    case True{} : Nil{}
    case False{}: [VVal{nm, v}]

def sv_set_go(+vs: List<&2, VVal>, found: Bool, +nm: String, +val: O.Const) -> List<&2, VVal>:
  match vs:
    case Nil{}: sv_set_tail(found, nm, val)
    case VVal{+j, +v} <> t:
      List.append(&2, VVal, [VVal{j, v}], sv_set_go(t, Bool.or(found, String.eq(j, nm)), nm, val))

def sv_set(vs: List<&2, VVal>, +nm: String, +val: O.Const) -> List<&2, VVal>:
  sv_set_go(vs, False{}, nm, val)

# `b.arg.val` -- a bound var's value, which `is_bound_var` has already guaranteed is Some.
def sv_val.of(arg: O.Arg) -> O.Const:
  match arg:
    case O.AParam{pa}: Maybe.default(&2, O.Const, O.ParamArg.val(pa), O.CInvalid{})
    case _           : O.CInvalid{}

def sv_val(+ar: O.Arena, +i: U32) -> O.Const:
  sv_val.of(sc_arg(ar, i))

def sv_bind.put(+nm: String, +bs: U32, +r: SVar) -> SVar:
  +ar = SVar.ar(r)
  +v = sv_val(ar, bs)
  SVar{ar, SVar.us(r), sv_set(SVar.vs(r), nm, v),
       Bool.or(SVar.bad(r), Bool.not(O.eq_const(sv_get(SVar.vs(r), nm, v), v)))}

def sv_bind.used(used: Bool, +nm: String, +bs: U32, +r: SVar) -> SVar:
  match used:
    case False{}: r
    case True{} : sv_bind.put(nm, bs, r)

def sv_bind.nm(nm: Maybe<&2, String>, +bs: U32, +r: SVar) -> SVar:
  match nm:
    case None{}  : r
    case Some{+n}: sv_bind.used(List.contains(String, String.eq, SVar.us(r), n), n, bs, r)

def sv_bind.of(bv: Bool, nm: Maybe<&2, String>, +bs: U32, +r: SVar) -> SVar:
  match bv:
    case False{}: r
    case True{} : sv_bind.nm(nm, bs, r)

def sv_bind(+bs: U32, +r: SVar) -> SVar:
  sv_bind.of(sc_is_bound_var(SVar.ar(r), bs), O.UOp.expr(SVar.ar(r), bs), bs, r)

def sv_binds(xs: List<&2, U32>, +r: SVar) -> SVar:
  match xs:
    case Nil{}  : r
    case x <> t : sv_binds(t, sv_bind(x, r))

# THE TABLE IS IN `.agents/slop/tables/schedule-__init__-1565.md` -- THE TWELVE -- __init__.py:82-301. THE RULE BODIES, in the order they unblock.

def is_store_after(+ar: O.Arena, +u: U32) -> Bool:
  Bool.and(sc_is_after(ar, u),
    Bool.or(Bool.not(sc_is(ar, O.UOp.unsharded_base(O.Arena.budget(ar), ar, sc_src0(ar, u)), O.OpsALLOC{})),
      sc_is(ar, sc_src(ar, u, 1), O.OpsSTORE{})))

# 2. `CallifyCtx` -- __init__.py:192-197. THE C2 CLAUSE, and this is the whole
# of it: a dataclass of a list, a dict, a set and another list.
#
#     @dataclass
#     class CallifyCtx:
#
# All four are append-only `List`s IN PYTHON'S FIELD ORDER, because the order
# decides WHICH list a rule body writes: `collect_stores` writes `stores`,
# `canonicalize_alloc` writes `allocs`, `replace_input_buffer` writes
# `replacements` and `contiguous_mops_to_view` writes `views`. A record whose
# fields are re-ordered answers the RIGHT list while the gate says it wrote the
# wrong one, so `cs_reps`/`cs_allocs`/`cs_views` are rows and not decoration.
#
# `views` is a Python `set` and `set.add` DEDUPLICATES while `list.append` does
# NOT. `cs_dup2` is the identity row for `stores`; no row covers `views` because
# no body ported here writes it.

type Cw is Data:
  Cw{c: O.CallifyCtx, a: Maybe<&2, U32>}

def Cw.c(x: Cw) -> O.CallifyCtx:
  match x:
    case Cw{c, a}: c

def Cw.a(x: Cw) -> Maybe<&2, U32>:
  match x:
    case Cw{c, a}: a

def cs_put(hit: Bool, +c: O.CallifyCtx, +u: U32) -> O.CallifyCtx:
  match hit:
    case True{} : O.CallifyCtx.of(O.CallifyCtx.replacements(c), O.CallifyCtx.allocs(c),
                 O.CallifyCtx.views(c), List.append(&2, U32, O.CallifyCtx.stores(c), [u]))
    case False{}: c

def collect_stores(c: O.CallifyCtx, +ar: O.Arena, +u: U32) -> Cw:
  Cw{cs_put(is_store_after(ar, u), c, u), None{}}

# THE EIGHT CALLS in the gate's order, so `cs_ops2` is an APPEND-ORDER row and
# not a count. `cs_dup2` is the identity row: `stores[1]` and `stores[2]` are the
# same SA_B, so a `set` would answer 2 where the list answers 3.
def cs_run.go(+us: List<&2, U32>, +ar: O.Arena, c: O.CallifyCtx) -> O.CallifyCtx:
  match us:
    case Nil{}     : c
    case u <> rest : cs_run.go(rest, ar, Cw.c(collect_stores(c, ar, u)))

def cs_run(c: O.CallifyCtx, +ar: O.Arena, us: List<&2, U32>) -> O.CallifyCtx:
  cs_run.go(us, ar, c)

# 4. `lower_sink_to_linear` -- __init__.py:124-126. NO ctx. THE GUARD is ported
# and the guard is what decides whether the schedule cache is consulted at all:
#
#     function = call.body
#     if function.op is not Ops.SINK or isinstance(function.arg, KernelInfo)
#        or not call.arg.precompile: return None
#
# `UOp.body` (ops.py:562) answers `Maybe<&2,U32>` and its `None{}` is Python's
# `raise`, so a non-CALL answers `None{}` here too. `sc_gate.ker` IS
# `isinstance(arg, KernelInfo)` -- the same reader the toposort gate uses, which
# is why this is one call and not a second `match`.
#
# WHAT IS NOT PORTED, and it is the rest of the function:
#   TODO(p3) __init__.py:127-131  `time.perf_counter` and `function.key` --
#     `function.key` is a `bytes` CONTENT hash of the whole function and
#     nothing in this tree computes one. AGENTS.md says inject time rather than
#     read a clock, so the clock is not the wall; the KEY is.
#   TODO(p3) __init__.py:119-120  `schedule_cache` and `diskcache_get`. THIS is
#     the trap worth naming: `schedule_cache` is a MODULE-LEVEL `dict[bytes,UOp]`
#     read at :130 BEFORE `create_schedule` is called at :135, so a spec run twice
#     in one process answers from the cache and NEVER re-enters the function. A
#     Bend `Map` cache would inherit that memo, and a gate row that called
#     `lower_sink_to_linear` twice in one process would be measuring the cache
#     and not the guard. The guard below is therefore cache-free BY CONSTRUCTION
#     -- it takes no cache at all -- and the `lsl_*` rows of
#     `gates/schedstore-gate.py` are real CPython calls of the real function,
#     so they exercise the same early return. MEASURED 2026-10-31: each of the
#     guard's three conjuncts has its own row, and breaking any ONE of them
#     moves that row and no other.
#   wall(p3) tinygrad/schedule/__init__.py:133      `if SPEC: type_verify(function, spec_tensor)` -- blocked: needs the `if SPEC:` gate wired to `uop/spec.bend`'s `verify_tensor` over `tensor_table()`; upstream's `type_verify` is declared at tinygrad/uop/spec.py:34 and its `spec_tensor` at tinygrad/uop/spec.py:145, and both are ported in the port -- the port's own `verify_tensor` is at uop/spec.bend:2812 and its `tensor_table` at uop/spec.bend:2058 -- so these are not missing defs, and only the `SPEC > 1` and `DEBUG >= 3` arms are absent.
#   TODO(p3) __init__.py:132      `get_kernel_graph(prepare_rangeify(function))`
#     -- `schedule/rangeify.py` and `schedule/prepare.py`, out of scope.
#   TODO(p3) __init__.py:139-148  the `inspect.stack()` DEBUG block.

def lsl_pre(arg: O.Arg) -> Bool:
  match arg:
    case O.ACall{ci}: O.CallInfo.precompile(ci)
    case _           : False{}

def lsl_ok(pre: Bool, +ar: O.Arena, +fn: U32) -> Bool:
  Bool.and(Bool.and(sc_is(ar, fn, O.OpsSINK{}), Bool.not(sc_gate.ker(sc_arg(ar, fn)))), pre)

def lsl_of(ok: Bool, fn: U32) -> Maybe<&2, U32>:
  match ok:
    case True{} : Some{fn}
    case False{}: None{}

# THE FUNCTION ANSWERS THE `fn` INDEX and not `call`, because the answer in
# Python is a REWRITTEN `call` and `call.replace(src=(linear,)+call.src[1:])` is
# behind the same key. `lsl_p_*` are the three predicates as separate defs, since
# `lsl_p_*` are rows and a row that is only the conjunction cannot say WHICH
# conjunct moved.
def lower_sink_to_linear(+ar: O.Arena, +call: U32) -> Maybe<&2, U32>:
  lsl_of(lsl_ok(lsl_pre(sc_arg(ar, call)), ar, Maybe.default(&2, U32, sc_body(ar, call), 0)),
    sc_src0(ar, call))

def lower_sink_to_linear.p_sink(+ar: O.Arena, +call: U32) -> Bool:
  sc_is(ar, Maybe.default(&2, U32, sc_body(ar, call), 0), O.OpsSINK{})

def lower_sink_to_linear.p_ki(+ar: O.Arena, +call: U32) -> Bool:
  sc_gate.ker(sc_arg(ar, Maybe.default(&2, U32, sc_body(ar, call), 0)))

def lower_sink_to_linear.p_pre(+ar: O.Arena, +call: U32) -> Bool:
  lsl_pre(sc_arg(ar, call))

def lower_sink_to_linear.p_ok(+ar: O.Arena, +call: U32) -> Bool:
  Bool.and(Bool.and(lower_sink_to_linear.p_sink(ar, call),
    Bool.not(lower_sink_to_linear.p_ki(ar, call))),
    lower_sink_to_linear.p_pre(ar, call))

# 5. `copy_kernel_to_store` -- __init__.py:161-163, and
# 6. `simplify_copy_kernel` -- __init__.py:165-172. BOTH NO ctx, and BOTH open
# with THE SAME LINE, which is why they share `cks_fire` and why `sck_*` is two
# rows over ONE predicate rather than a merge:
#
#     if dst.device == src.device and not (isinstance(dst.device, str)
#        and dst.device.startswith("DISK")): return None
#
# THAT line is the "RETURN None" SIDE, SO the rewrite happens when it does
# NOT HOLD. `copy_kernel_to_store` used it with the
# OPPOSITE polarity -- `cks_fire` IS the guard and it drove the rewrite -- and
# so it rewrote SAME-device copies and refused CROSS-device ones. The `cks_*`
# rows of `gates/schedstore-gate.py` are what saw it.
#
# THE DEVICE IS A TAG, NOT A NAME. `S.Dev` is `D1{tag}` / `Dn{tags}` and the name
# is gone, so `startswith("DISK")` cannot be asked here. `codegen/memory.bend:207 symbol=mem_ok_tag`
# already hit this on `startswith(("DISK","CL","WEBGPU"))` and the treatment is a
# PARAMETER: `disk` is the DISK TAG SET and the caller is the device table. So
# `disk=[]` is a PERMITTED answer and the prefix test is PARAMETERISED, not
# ported. `Dn` is a TUPLE and Python's `isinstance(dst.device, str)` is False for
# it, so `Dn` answers False whatever `disk` says -- `cks_disk_n` is that row.
#
# `dst.device` for a PARAM is `self.arg.device` (ops.py:888), read straight off
# the `ParamArg`, so no fold is needed. The general `.device` -- ops.py:889-895's
# STAGE/AFTER/MSELECT/MSTACK arms and the "first src with a device" tail -- IS
# `fold.bend`'s and needs a `Table`:
#   TODO(p3) ops.py:889-895  `.device`'s non-PARAM arms -- `fold.device`.
#
# AND that wall is a real divergence, MEASURED 2026-10-31. `cks_dev` reads
# a non-PARAM's device as `None{}`, and upstream's `.device` reads the first
# src with a device. SO FOR `dst = RESHAPE(BUFFER-on-CPU)` AND
# `src = BUFFER-on-CPU`: UPSTREAM ANSWERS "NO REWRITE" (the devices are equal
# and neither is on disk) AND the port answers "REWRITE" (the RESHAPE's device
# reads as `None`, so the devices are not equal). MEASURED BOTH SIDES:
# upstream's `copy_kernel_to_store` returned None, the port's
# `copy_kernel_to_store` answered 1.
# THE wall is smaller for `copy_kernel_to_store` THAN for
# `simplify_copy_kernel`, AND the difference is upstream'S own patterns: the
# two patterns that reach `copy_kernel_to_store` (:175 and :178) BIND `dst` and
# `src` TO `UPat(Ops.PARAM)`, so for THAT RULE a PARAM-only device read is
# EXACT. `simplify_copy_kernel`'s pattern (:172) BINDS THEM TO `UPat.var`, so
# it can see a non-PARAM -- and that is the one caller the wall reaches.
# NOBODY in this tree calls either rule (MEASURED: `cks_*` and `sck_*` in
# `gates/schedstore.bend` are the ONLY callers), so the divergence is LATENT.
# THE FIX IS `F.UOp.device(ar, F.UOp.fold(ar), i)` -- `fold.bend` IS ALREADY
# IMPORTED HERE AS `F` -- but the fold CONSUMES the arena and answers a
# `Table`, so every caller would have to carry one.
#
# `dst.store(src)` is `UOp.store` and IS in ops.bend, and `call.replace(src=
# (stored,)+call.src[1:])` is `cks_rep` -- the local `replace` at :971 is
# hard-wired to the linearizer's own shape, so this is its own def.

def cks_dev(arg: O.Arg) -> Maybe<&2, S.Dev>:
  match arg:
    case O.AParam{pa}: O.ParamArg.device(pa)
    case _            : None{}

def cks_dev.of(+ar: O.Arena, +u: U32) -> Maybe<&2, S.Dev>:
  cks_dev(sc_arg(ar, u))

# the scrutinees are CALLS and a `match` may not scrutinise a call, so they go in
# as parameters -- the same bill `sc_gate.of` pays.
#
# `None == None` is TRUE in Python, and upstream's `dst.device == src.device`
# compares the two devices and NOTHING else. MEASURED 2026-10-31: this read
# `None` as "not the same" and the `cks_none` row of `gates/schedstore-gate.py`
# is what saw it.
def cks_dev.eq(x: Maybe<&2, S.Dev>, y: Maybe<&2, S.Dev>) -> Bool:
  O.eq_opt_dev(x, y)

def cks_dev.same(+ar: O.Arena, +d: U32, +s: U32) -> Bool:
  cks_dev.eq(cks_dev.of(ar, d), cks_dev.of(ar, s))

def cks_disk(disk: List<&2, U32>, m: Maybe<&2, S.Dev>) -> Bool:
  match m:
    case Some{dev}:
      match dev:
        case S.D1{t} : List.contains(U32, U32.is_eq, disk, t)
        case S.Dn{ts}: False{}
    case None{}    : False{}

# THE GUARD, and it is the "return None" SIDE of upstream's line:
# `if dst.device == src.device and not dst.on_disk(): return None`. So `cks_fire`
# is TRUE exactly where upstream RETURNS NONE, and the rewrite happens when it
# is FALSE. `copy_kernel_to_store` used this predicate
# with the OPPOSITE polarity and rewrote SAME-device copies while refusing
# CROSS-device ones -- the `cks_*` rows of `gates/schedstore-gate.py` are
# what saw it, and `cks_put` now takes `NOT cks_fire`.
def cks_fire(disk: List<&2, U32>, +ar: O.Arena, +dst: U32, +src: U32) -> Bool:
  Bool.and(cks_dev.same(ar, dst, src), Bool.not(cks_disk(disk, cks_dev.of(ar, dst))))

def cks_rep(+ar: O.Arena, +call: U32, +head: U32) -> O.Found:
  O.UOp.new(ar, sc_op(ar, call),
    List.append(&2, U32, [head], sc_src_from(ar, call, 1)), sc_arg(ar, call), sc_tag(ar, call))

# `fire` is THE rewrite condition and not the guard: upstream rewrites when the
# guard does NOT hold.
def cks_put(fire: Bool, +ar: O.Arena, +call: U32, +dst: U32, +src: U32) -> Maybe<&2, O.Found>:
  match fire:
    case True{}:
      +st = sc_store(ar, dst, src, None{})
      Some{cks_rep(O.Found.ar(st), call, O.Found.i(st))}
    case False{}: None{}

# `r:UOp|None=None` is the FOURTH parameter and NOBODY PASSES IT -- the two
# patterns at :181 and :184 bind only `call`, `dst`, `src`, `r` -- so it is not a
# parameter here.
def copy_kernel_to_store(disk: List<&2, U32>, +ar: O.Arena, +call: U32, +dst: U32, +src: U32) -> Maybe<&2, O.Found>:
  cks_put(Bool.not(cks_fire(disk, ar, dst, src)), ar, call, dst, src)

# THE guard of `simplify_copy_kernel` IS ported and the rule is not, so the def
# is `simplify_copy_kernel.ok` and NOT `simplify_copy_kernel`. The answer is a
# SINK and the only way to get one is
#
#     graph_rewrite(ast, sym+pm_mops+pm_flatten_range+pm_simplify_ranges,
#                   ctx={}, name="simplify ranges in copy")
#
# a bottom-up rewrite over FOUR matchers, two of them imported at :164-166.
# Naming a def `simplify_copy_kernel` that answers the guard's BOOLEAN would put
# a WRONG ANSWER under an UPSTREAM NAME and a caller would take it for the rule.
# THE guard is gated (2026-10-31) BY the `sck_*` ROWS, WHICH ask upstream
# THE SAME QUESTION: `simplify_copy_kernel` RETURNS None FOR "no rewrite", so
# THE ROW IS 1 WHERE UPSTREAM RETURNED None.
#   TODO(p3) __init__.py:167  symbol=simplify_copy_kernel  -- the four-matcher rewrite -- THE WALL.
#   TODO(p3) __init__.py:164-166  `sym` / `pm_flatten_range` /
#     `pm_simplify_ranges` -- no port. `pm_mops` is `codegen/prepare.bend`'s.
#   (__init__.py:171 is the COMMENT `# simplify copy kernels`; the rewrite itself is
#   `sink = graph_rewrite(ast, sym+pm_mops+pm_flatten_range+pm_simplify_ranges,
#   init_ctx=MapCtx, name="simplify ranges in copy")` at __init__.py:167 -- and
#   it is TOP-DOWN: upstream's `graph_rewrite` takes `bottom_up=False` by
#   default (ops.py:1886) and this call does not pass it.  Only the OTHER
#   rewrite in this file, `canonicalize_call_body` at __init__.py:236, is
#   bottom_up.)
def simplify_copy_kernel.ok(disk: List<&2, U32>, +ar: O.Arena, +dst: U32, +src: U32) -> Bool:
  cks_fire(disk, ar, dst, src)

# 7. `assert_all_same_devices` -- __init__.py:157-159. NO ctx, NO table:
#
#     devices = dedup([x.device for x in ast.toposort()
#                      if x.op is Ops.PARAM and x.device is not None])
#     if len(devices) >= 2: raise RuntimeError(...)
#
# `UOp.toposort` (uop/ops.bend:3402 symbol=UOp.toposort) is the ungated one, so no `sc_topo` copy is
# needed. `dedup` preserves FIRST-OCCURRENCE order and it DEDUPS THE DEVICE
# VALUES AND NOT THE NODES: upstream's `dedup` is `list(dict.fromkeys(x))` over
# `x.device`, so TWO params on one device are one device. MEASURED
# 2026-10-31: this kept the NODES, so two PARAMs on ONE device counted as TWO
# and the `>= 2` threshold raised on a single-device kernel -- the `ads_same_*`
# rows of `gates/schedstore-gate.py` are what saw it.
#
# THE answer is not a boolean. Python RETURNS None and the RAISE is the whole
# effect, and a rule body must return a node, so `Ads` carries the DEVICES --
# the same treatment `cycles` gets above. `asd_raises` is the `>= 2` THRESHOLD
# and `asd_two` (ONE device) is the row that pins it: a `>= 1` mutation leaves
# every other row green. THE `ads_*` ROWS OF `gates/schedstore-gate.py` PIN
# BOTH: BREAKING the device dedup moves 2 ROWS and
# BREAKING THE THRESHOLD MOVES 1.
#
# THE three-WAY selector is one `match` AND not a nested one, because a `match`
# nested inside a `case h <> t:` LIST arm is REFUSED in bend 2.0.34 (this file's
# rule 1). Class 1 is "a PARAM with a device we have not kept yet".
#   TODO(p3) __init__.py:155  symbol=assert_all_same_devices  -- the RuntimeError -- a raise.
#   (__init__.py:159 is `return call.replace(src=(dst.store(src),) +
#   call.src[1:])`, the LAST LINE of `copy_kernel_to_store`; the RuntimeError
#   is at __init__.py:155, inside `assert_all_same_devices` at :153-155.)

type Ads is Data:
  Ads{ds: List<&2, S.Dev>}

def Ads.ds(x: Ads) -> List<&2, S.Dev>:
  match x:
    case Ads{ds}: ds

# IS this device already kept? THE dedup is over the devices, so the walk
# compares DEVICE VALUES and not node indexes. `O.eq_dev` is the port's own
# device equality.
def asd_seen_of(hit: Bool, acc: Bool) -> Bool:
  match hit:
    case True{} : True{}
    case False{}: acc

def asd_seen_go(+ds: List<&2, S.Dev>, +d: Maybe<&2, S.Dev>, acc: Bool) -> Bool:
  match ds:
    case Nil{}     : acc
    case v <> rest :
      match d:
        case Some{w}: asd_seen_go(rest, d, asd_seen_of(O.eq_dev(v, w), acc))
        case None{}  : asd_seen_go(rest, d, acc)

def asd_seen(+ds: List<&2, S.Dev>, +d: Maybe<&2, S.Dev>) -> Bool:
  asd_seen_go(ds, d, False{})

def asd_cls(ispar: Bool, hasdev: Bool, seen: Bool) -> U32:
  match ispar hasdev seen:
    case True{} True{} True{}  : 0
    case True{} True{} False{} : 1
    case _      _      _       : 0

# TWO defs AND NOT ONE, for the file's rule 1: a `match` NESTED inside a
# `case x <> rest:` LIST arm is refused, so the SELECTOR cannot live in the arm.
# `asd_go`'s arm is calls only and `asd_step` matches on a `U32` PARAMETER.
#
# THE DEVICE IS A `Maybe` AND NOT A `Dev`, because a PARAM with no device is
# KEPT OUT of the list -- upstream's comprehension says `x.device is not None`.
def asd_step(cls: U32, +kept: List<&2, S.Dev>, +d: Maybe<&2, S.Dev>) -> List<&2, S.Dev>:
  match cls:
    case 1:
      match d:
        case Some{v}: List.append(&2, S.Dev, kept, [v])
        case None{}  : kept
    case _: kept

# THE list is the first parameter, NOT the second, and that is this file's rule 3:
# the check is left to right and each argument is passed unchanged until one
# shrinks, so the shrinking LIST must come FIRST and the computed accumulator
# second -- `ka_go(t, Bool.or(...), key, val)` above is the same shape.
def asd_go(+xs: List<&2, U32>, +kept: List<&2, S.Dev>, +ar: O.Arena) -> List<&2, S.Dev>:
  match xs:
    case Nil{}     : kept
    case x <> rest :
      k = asd_step(asd_cls(sc_is(ar, x, O.OpsPARAM{}),
                  Maybe.is_some(&2, S.Dev, cks_dev.of(ar, x)),
                  asd_seen(kept, cks_dev.of(ar, x))),
                  kept, cks_dev.of(ar, x))
      asd_go(rest, k, ar)

def assert_all_same_devices(+ar: O.Arena, +ast: U32) -> Ads:
  Ads{asd_go(O.UOp.toposort(O.Arena.budget(ar), ar, ast), Nil{}, ar)}

# `if len(devices) >= 2: raise`. 2147483648 is `>= 2`'s other side: the THRESHOLD
# is two, not one, and `asd_two` is the row that says so.
def assert_all_same_devices.raises(x: Ads) -> Bool:
  Bool.not(U32.is_lt(U32.from_nat(List.length(&2, S.Dev, Ads.ds(x))), 2))

# 8. `apply_binds` -- __init__.py:107-111. NO ctx. THE THREE-ARM DISPATCH is
# ported and ARM 3's BODY IS NOT, so the def is `apply_binds` and the answer is
# an ARM NUMBER (1, 2, 3) and not a node:
#
#     def apply_binds(si:UOp) -> UOp:
#       if si.op is Ops.CALL and si.body.op is Ops.LINEAR:  return resolve_linear_call(si, binds)
#       if si.op is Ops.CALL and si.body.op is Ops.PROGRAM: return si
#       subs = {v:binds[v.arg.slot] for s in si.src for v in s.variables() if v.arg.slot in binds}
#       return si.replace(src=tuple(s.substitute(subs, ...) for s in si.src))
#
# THE dispatch is the whole of what is ported and it is gated (2026-10-31).
# UPSTREAM'S `apply_binds` IS A CLOSURE INSIDE `resolve_linear_call` AND IS NOT
# IMPORTABLE, so the `ab_*` rows call `resolve_linear_call` and read the ARM off
# its output: arm 1 returns a linear, arm 2 returns `si` itself, and arm 3
# RETURNS A NEW NODE -- three outputs, three arms, and no restatement of
# upstream's condition. MEASURED: breaking the dispatch moves 1 or 2 rows.
#
# ARM 3's BODY needs `UOp.variables` and `UOp.substitute` and NEITHER IS IN THE
# TREE: `fold.bend`'s own header names `variables` as one of the three readers waiting
# on the RANGES FOLD, and `ops.py:514 UOp.substitute` waits behind it.
# `ab_C_LIN` is arm 1, whose recursion target `resolve_linear_call` is NOT in `uop/ops.bend` --
# an earlier revision of this sentence said it was "already ... as tag 42's table", AND THAT IS
# FALSE: tag 42 is `_pm_resolve_params` (`uop/ops.bend:4290 symbol=pm_r_rp_m.slot`) and no `def ...resolve_linear_call`
# exists anywhere. See the corrected note at `__init__.py:274` for the measurement. Arm 1 is
# therefore ALSO blocked on it, not on `binds` alone (:104-106), which is `dict[int,UOp]` keyed by a
# Python int -- the same String-keyed-`Map` bill `Aa` pays above.
#   TODO(p3) __init__.py:110  `s.variables()` -- no reader in the tree.
#   TODO(p3) __init__.py:111  symbol=resolve_linear_call  -- `s.substitute`   -- no reader in the tree.
#   TODO(p3) __init__.py:104-106  `binds`, a `dict[int,UOp]` -- arm 1.

def apply_binds.arm(iscall: Bool, linear: Bool, program: Bool) -> U32:
  match iscall linear program:
    case True{}  True{}  _       : 1
    case True{}  False{} True{}  : 2
    case _       _      _       : 3

def apply_binds.of(iscall: Bool, +bop: O.Op) -> U32:
  apply_binds.arm(iscall, O.eq_op(bop, O.OpsLINEAR{}), O.eq_op(bop, O.OpsPROGRAM{}))

def apply_binds(+ar: O.Arena, +si: U32) -> U32:
  apply_binds.of(sc_is(ar, si, O.OpsCALL{}),
    sc_op(ar, Maybe.default(&2, U32, sc_body(ar, si), 0)))

# THE TABLE IS IN `.agents/slop/tables/schedule-__init__-2037.md` -- `apply_binds`'s THREE ARMS, AND `resolve_linear_call` ITSELF -- __init__.py:95-111.
type RWk is Data:
  RCall{ar: O.Arena, call: U32, outer: Map<&2, U32>, body: Maybe<&2, U32>, ctx: O.CTX}
  RSrcs{ar: O.Arena, lin: Maybe<&2, U32>, binds: Map<&2, U32>, xs: List<&2, U32>, acc: List<&2, U32>}
  RStep{ar: O.Arena, lin: U32, binds: Map<&2, U32>, x: U32, t: List<&2, U32>,
        acc: List<&2, U32>, arm: U32}
  RDo{ar: O.Arena, lin: U32, binds: Map<&2, U32>, t: List<&2, U32>,
      acc: List<&2, U32>, a3: Maybe<&2, SBind>}
  RJoin{p: Maybe<&2, SBind>, lin: U32, binds: Map<&2, U32>, t: List<&2, U32>, acc: List<&2, U32>}

def rwk_lin(+ar: O.Arena, +lin: U32, +acc: List<&2, U32>) -> Maybe<&2, SBind>:
  +f = O.UOp.new(ar, O.Arena.op(ar, lin), acc, O.Arena.arg(ar, lin), O.Arena.tag(ar, lin))
  Some{SBind{O.Found.ar(f), O.Found.i(f)}}

def sc_resolve(fuel: Nat, w: RWk) -> Maybe<&2, SBind>:
  match fuel w:
    case 0n _: None{}
    case 1n++k RCall{ar, call, outer, None{}, ctx}: None{}
    case 1n++k RCall{ar, call, outer, Some{body}, ctx}:
      +rw = graph_rewrite(ar, body, pm_post_sched_cache(), ctx, True{})
      +ar2 = Rewritten.ar(rw)
      +ln = Rewritten.sink(rw)
      +lb = sc_linear_binds_outer(outer, ar2, call)
      sc_resolve(k, RSrcs{LinBinds.ar(lb), ln, LinBinds.m(lb),
                          sc_srcs(LinBinds.ar(lb), Maybe.default(&2, U32, ln, 0)), Nil{}})
    case 1n++k RSrcs{ar, None{}, binds, xs, acc}: None{}
    case 1n++k RSrcs{ar, Some{lin}, binds, Nil{}, acc}: rwk_lin(ar, lin, acc)
    case 1n++k RSrcs{+ar, Some{lin}, +binds, +x <> t, acc}:
      sc_resolve(k, RStep{ar, lin, binds, x, t, acc, apply_binds(ar, x)})
    case 1n++k RStep{+ar, lin, +binds, +x, t, acc, 2}:
      sc_resolve(k, RSrcs{ar, Some{lin}, binds, t, List.append(&2, U32, acc, [x])})
    case 1n++k RStep{+ar, lin, +binds, +x, t, acc, 3}:
      sc_resolve(k, RDo{ar, lin, binds, t, acc, sc_apply_binds3(ar, x, binds)})
    case 1n++k RStep{+ar, lin, +binds, +x, t, acc, 1}:
      +prev = sc_resolve(k, RCall{ar, x, binds, sc_body(ar, x), O.CArgs{sc_src_from(ar, x, 1)}})
      sc_resolve(k, RJoin{prev, lin, binds, t, acc})
    case 1n++k RDo{+ar, lin, +binds, t, acc, None{}}: None{}
    case 1n++k RDo{+ar, lin, +binds, t, acc, Some{+b}}:
      sc_resolve(k, RSrcs{SBind.ar(b), Some{lin}, binds, t, List.append(&2, U32, acc, [SBind.i(b)])})
    case 1n++k RJoin{None{}, lin, +binds, t, acc}: None{}
    case 1n++k RJoin{Some{+b}, lin, +binds, t, acc}:
      sc_resolve(k, RSrcs{SBind.ar(b), Some{lin}, binds, t, List.append(&2, U32, acc, [SBind.i(b)])})
    case 1n++k _: None{}

def sc_ab2.of(arm: U32, +ar: O.Arena, +si: U32, +binds: Map<&2, U32>) -> Maybe<&2, SBind>:
  match arm:
    case 1: sc_resolve(O.Arena.budget(ar), RCall{ar, si, binds, sc_body(ar, si), O.CArgs{sc_src_from(ar, si, 1)}})
    case 2: Some{SBind{ar, si}}
    case _: sc_apply_binds3(ar, si, binds)

def sc_apply_binds(+ar: O.Arena, +si: U32, +binds: Map<&2, U32>) -> Maybe<&2, SBind>:
  sc_ab2.of(apply_binds(ar, si), ar, si, binds)

def sc_resolve_linear_call(+ar: O.Arena, +call: U32, +outer: Map<&2, U32>) -> Maybe<&2, SBind>:
  sc_resolve(O.Arena.budget(ar), RCall{ar, call, outer, sc_body(ar, call), O.CArgs{sc_src_from(ar, call, 1)}})

# 9. `canonicalize_alloc` -- __init__.py:235-237. NEEDS ctx, and it is the
# SECOND and LAST of the two bodies that do:
#
#     def canonicalize_alloc(ctx:CallifyCtx, b:UOp):
#       if b.arg.slot >= 0 and b not in ctx.allocs:
#
# THREE things are the port and all three have a row:
#   * `-1 - len(ctx.allocs)`, so the slots are -1, -2, ... and NOT 0, -1, ...
#     (`ca_slot1`/`ca_slot2`, ONE ROW APART, from fixtures whose incoming slots
#     are 7 and 9 -- so a port that dropped the `-1-` would answer 0 and 1).
#   * the `b not in ctx.allocs` GUARD, so a second call on the same `b` writes
#     nothing and returns the SAME node (`ca_n3`, `ca_slot3`). THIS WAS THE
#     PORT'S one real defect in the region, AND it was found by the gate this
#     HEADER DID NOT HAVE: the guard's arm answered `None{}` instead of
#     `ctx.allocs.get(b)`, so upstream's `ca_slot3=-2` was the port's
#     `ca_slot3=none`. The fix is `ca_hit` below, and `ca_slot3` is the row
#     that sees it -- MEASURED, both directions, on 2026-10-30.
#   * `slot >= 0`, so a slot that is ALREADY canonical is left alone and the
#     answer is `None{}` (`ca_neg_none`, `ca_neg_n`). Python's `None` and the
#     rewriter's "no rewrite" are the same value here and NOT by accident.
#
# `ParamArg.slot` IS A `U32` AND PYTHON'S IS AN `int`. That is the whole
# difficulty of the third clause: `slot >= 0` is TRUE for every Python int, so the
# only thing it can be excluding is a NEGATIVE slot, and in a `U32` the negative
# range is the TOP half. `ca_neg_*` uses an incoming slot of `-3`, which this file
# writes as `4294967293`, and `ca_slot.of` writes `-1 - n` as `4294967295 - n`.
#
# `b.replace(arg=replace(b.arg, slot=n))` is `dataclasses.replace` on a
# 13-field `ParamArg`, so `ca_slot.of` rebuilds the record with one field moved.

def ca_slot.of(x: O.ParamArg, n: U32) -> O.ParamArg:
  match x:
    case O.ParamArg{slot, dtype, vmin_vmax, name, addrspace, device,
                    volatile, image, buffer, bind_on_realize, val, spec}:
      O.ParamArg{n, dtype, vmin_vmax, name, addrspace, device,
        volatile, image, buffer, bind_on_realize, val, spec}

def ca_arg.of(arg: O.Arg) -> Maybe<&2, O.ParamArg>:
  match arg:
    case O.AParam{pa}: Some{pa}
    case _           : None{}

def ca_arg.slot(arg: O.Arg) -> Maybe<&2, U32>:
  match arg:
    case O.AParam{pa}: Some{O.ParamArg.slot(pa)}
    case _           : None{}

# `slot >= 0` on a Python int is `slot < 2**31` on the port's U32.
def ca_fresh(s: Maybe<&2, U32>, +as: List<&2, O.Aa>, +b: U32) -> Bool:
  match s:
    case Some{v}: Bool.and(U32.is_lt(v, 2147483648), Bool.not(O.aa_has(as, b)))
    case None{}  : False{}

# `-1 - len(ctx.allocs)` as a U32: one wrap, and `ca_slot1`/`ca_slot2` are the
# rows that would catch a wrap in the WRONG DIRECTION (`1 - len` answers 1 and 0
# and is still "negative-looking" enough to pass a boolean row).
def ca_slotn(c: O.CallifyCtx) -> U32:
  U32.sub(4294967295, U32.from_nat(List.length(&2, O.Aa, O.CallifyCtx.allocs(c))))

type CaPut is Data:
  CaPut{c: O.CallifyCtx, a: Maybe<&2, O.Found>}

def CaPut.c(x: CaPut) -> O.CallifyCtx:
  match x:
    case CaPut{c, a}: c

def CaPut.a(x: CaPut) -> Maybe<&2, O.Found>:
  match x:
    case CaPut{c, a}: a

# `return ctx.allocs.get(b)` -- THE lookup upstream does and the port did not.
# MEASURED 2026-10-30 against CPython at the pin: upstream's `canonicalize_alloc`
# on an ALLOC that is ALREADY in `ctx.allocs` answers THE STORED NODE -- the
# canonicalized one, with its negative slot -- and the port answered `None{}`.
# The port's own header CLAIMED this row (`ca_repeat`: "a second call on the
# same `b` writes nothing and returns the SAME node") and the CODE did not do
# it: `ca_new`'s not-fresh arm answered `CaPut{c, None{}}` and never read
# `ctx.allocs` at all. THE claim was TRUE OF python and FALSE OF the port, AND
# NO ROW READ IT, BECAUSE NO ROW EXISTED.
#
# THE stored value is the canonicalized node'S INDEX, AND it lives in the
# ARENA that interned it -- WHICH is the arena the caller passes, BECAUSE
# `canonicalize_alloc` GROWS IT. SO THE ANSWER IS `O.Found{ar, stored}`.
def ca_hit.of(m: Maybe<&2, U32>, +ar: O.Arena, +c: O.CallifyCtx) -> CaPut:
  match m:
    case Some{v}: CaPut{c, Some{O.Found{ar, v}}}
    case None{}  : CaPut{c, None{}}

def ca_hit(+ar: O.Arena, +c: O.CallifyCtx, +b: U32) -> CaPut:
  ca_hit.of(O.aa_get(c, b), ar, c)

def ca_new(fresh: Bool, +pa: O.ParamArg, +ar: O.Arena, +c: O.CallifyCtx, +b: U32) -> CaPut:
  match fresh:
    case True{}:
      +f = O.UOp.new(ar, sc_op(ar, b), sc_srcs(ar, b), O.AParam{pa}, sc_tag(ar, b))
      CaPut{O.aa_put(c, b, O.Found.i(f)), Some{f}}
    case False{}: ca_hit(ar, c, b)

def canonicalize_alloc.pa(m: Maybe<&2, O.ParamArg>, n: U32, s: Maybe<&2, U32>, +as: List<&2, O.Aa>, +ar: O.Arena, +c: O.CallifyCtx, +b: U32) -> CaPut:
  match m:
    case Some{pa}: ca_new(ca_fresh(s, as, b), ca_slot.of(pa, n), ar, c, b)
    case None{}  : CaPut{c, None{}}

def canonicalize_alloc(+c: O.CallifyCtx, +ar: O.Arena, +b: U32) -> CaPut:
  canonicalize_alloc.pa(ca_arg.of(sc_arg(ar, b)), ca_slotn(c),
    ca_arg.slot(sc_arg(ar, b)), O.CallifyCtx.allocs(c), ar, c, b)

type CRes is Data:
  CRes{ar: O.Arena, i: U32, ctx: O.CallifyCtx, repl: Map<&2, U32>}

type CWk is Data:
  CGo{ar: O.Arena, u: U32, op: O.Op, ctx: O.CallifyCtx, repl: Map<&2, U32>}
  CFold{ar: O.Arena, u: U32, xs: List<&2, U32>, ctx: O.CallifyCtx, repl: Map<&2, U32>, acc: List<&2, U32>}
  CRec{ar: O.Arena, i: U32, u: U32, ctx: O.CallifyCtx, repl: Map<&2, U32>}
  CAlloc{ar: O.Arena, u: U32, i: U32, ok: Bool, ctx: O.CallifyCtx, repl: Map<&2, U32>}

def ca_ans_i(m: Maybe<&2, O.Found>) -> U32:
  match m:
    case Some{f}: O.Found.i(f)
    case None{}: 0

def ca_ans_ok(m: Maybe<&2, O.Found>) -> Bool:
  match m:
    case Some{_}: True{}
    case None{}: False{}

# `CaPut.a`'s `Found` CARRIES THE GROWN ARENA, because `ca_new` MINTS. Taking only
# `Found.i` is the defect `gates/uopvars-gate.py` found twice in Wall C and it is
# what this port had: MEASURED, `sc_canon` on one ALLOC answered `ri=2 op=NOOP`
# with `next=2` -- index 2 did not exist.
def ca_ans_ar(m: Maybe<&2, O.Found>, +ar: O.Arena) -> O.Arena:
  match m:
    case Some{f}: O.Found.ar(f)
    case None{}: ar

def CRes.ar(x: CRes) -> O.Arena: match x: case CRes{ar, i, ctx, repl}: ar
def CRes.i(x: CRes) -> U32: match x: case CRes{ar, i, ctx, repl}: i
def CRes.ctx(x: CRes) -> O.CallifyCtx: match x: case CRes{ar, i, ctx, repl}: ctx
def CRes.repl(x: CRes) -> Map<&2, U32>: match x: case CRes{ar, i, ctx, repl}: repl

def sc_ccb_assemble(+ar: O.Arena, +u: U32, +ctx: O.CallifyCtx, +repl: Map<&2, U32>, srcs: List<&2, U32>) -> CRes:
  +f = O.UOp.new(ar, sc_op(ar, u), srcs, sc_arg(ar, u), O.Arena.tag(ar, u))
  CRes{O.Found.ar(f), O.Found.i(f), ctx, Map.set(&2, U32, repl, U32.show(u), O.Found.i(f))}

def sc_canon(fuel: Nat, w: CWk) -> CRes:
  match fuel w:
    case 0n CGo{ar, u, op, ctx, repl}: CRes{ar, u, ctx, repl}
    case 0n CFold{ar, u, xs, ctx, repl, acc}: CRes{ar, u, ctx, repl}
    case 0n CRec{ar, i, u, ctx, repl}: CRes{ar, i, ctx, repl}
    case 0n CAlloc{ar, u, i, ok, ctx, repl}: CRes{ar, i, ctx, repl}
    case 1n++k CGo{+ar, +u, O.OpsCALL{}, ctx, repl}:
      +bo = sc_src0(ar, u)
      +r = sc_canon(k, CGo{ar, bo, sc_op(ar, bo), O.callify_ctx(), Map.new(&2, U32)})
      sc_canon(k, CRec{CRes.ar(r), CRes.i(r), u, ctx, repl})
    case 1n++k CGo{+ar, +u, O.OpsALLOC{}, ctx, repl}:
      +p = canonicalize_alloc(ctx, ar, u)
      +m = CaPut.a(p)
      sc_canon(k, CAlloc{ca_ans_ar(m, ar), u, ca_ans_i(m), ca_ans_ok(m), CaPut.c(p), repl})
    case 1n++k CGo{+ar, +u, op, ctx, repl}:
      sc_canon(k, CFold{ar, u, sc_srcs(ar, u), ctx, repl, Nil{}})
    case 1n++k CFold{+ar, +u, Nil{}, ctx, repl, acc}:
      sc_ccb_assemble(ar, u, ctx, repl, acc)
    case 1n++k CFold{+ar, +u, +x <> t, ctx, repl, acc}:
      +r = sc_canon(k, CGo{ar, x, sc_op(ar, x), ctx, repl})
      sc_canon(k, CFold{CRes.ar(r), u, t, CRes.ctx(r), CRes.repl(r), List.append(&2, U32, acc, [CRes.i(r)])})
    case 1n++k CRec{+ar, +i, +u, ctx, repl}:
      sc_ccb_assemble(ar, u, ctx, repl, List.append(&2, U32, [i], sc_src_from(ar, u, 1)))
    case 1n++k CAlloc{+ar, +u, +i, True{}, ctx, repl}:
      CRes{ar, i, ctx, Map.set(&2, U32, repl, U32.show(u), i)}
    case 1n++k CAlloc{+ar, +u, +i, False{}, ctx, repl}:
      CRes{ar, u, ctx, repl}

def canonicalize_call_body(+ar: O.Arena, +c: U32) -> O.Found:
  +bo = sc_src0(ar, c)
  +r = sc_canon(O.Arena.budget(ar), CGo{ar, bo, sc_op(ar, bo), O.callify_ctx(), Map.new(&2, U32)})
  +ar2 = CRes.ar(r)
  O.UOp.new(ar2, sc_op(ar2, c), List.append(&2, U32, [CRes.i(r)], sc_src_from(ar2, c, 1)),
            sc_arg(ar2, c), O.Arena.tag(ar2, c))

# THE two walls that remain, each with `file:line`, and each NOT a `graph_rewrite`: THE LIST
# IS IN `.agents/slop/tables/schedule-__init__-2096.md`.
#
# THE GATE.
# THE GATE'S READERS. `gate.code` is `sched-truth.py`'s `code()` verbatim, plus
# LINEAR=10 and MSTACK=11, which that script never needed. `gate.enc` is its
# `enc()`, so a row like `fx1_marks=12` is the same string Python printed.

def gate.code(op: O.Op) -> U32:
  match op:
    case O.OpsBUFFER{}: 1
    case O.OpsAFTER{} : 2
    case O.OpsPARAM{} : 3
    case O.OpsCALL{}  : 4
    case O.OpsEND{}   : 5
    case O.OpsSTORE{} : 6
    case O.OpsSINK{}  : 7
    case O.OpsSPECIAL{}: 8
    case O.OpsCONST{} : 9
    case O.OpsNOOP{}  : 99
    case O.OpsLINEAR{}: 10
    case O.OpsMSTACK{}: 11
    case O.OpsSTAGE{} : 12
    case _            : 0

def gate.nsrcs.go(ks: List<&2, U32>, +ar: O.Arena, acc: U32) -> U32:
  match ks:
    case Nil{}     : acc
    case k <> rest : gate.nsrcs.go(rest, ar, U32.add(U32.mul(acc, 10), sc_nsrc(ar, k)))

def gate.nsrcs(+ar: O.Arena, ks: List<&2, U32>) -> U32:
  gate.nsrcs.go(ks, ar, 0)

# every linearized kernel's srcs, in LINEAR ORDER: `Lin.out` is appended at the
# right, so it needs no reversal (the QUEUE is reversed; `Lin.out` is not).
def gate.ops.of(ss: List<&2, U32>, +ar: O.Arena, acc: U32) -> U32:
  match ss:
    case Nil{}     : acc
    case s <> rest : gate.ops.of(rest, ar, U32.add(U32.mul(acc, 10), gate.code(sc_op(ar, s))))

def gate.ops.go(ks: List<&2, U32>, +ar: O.Arena, acc: U32) -> U32:
  match ks:
    case Nil{}          : acc
    case k <> rest      : gate.ops.go(rest, ar, gate.ops.of(sc_srcs(ar, k), ar, acc))

def gate.ops(+ar: O.Arena, ks: List<&2, U32>) -> U32:
  gate.ops.go(ks, ar, 0)
