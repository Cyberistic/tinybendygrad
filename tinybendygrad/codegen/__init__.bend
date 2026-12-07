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


