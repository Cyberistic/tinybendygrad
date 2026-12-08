
# ops.py:1888-1890) picks between them on one Bool.

import Base
import ./../uop/ops.bend as O
import ./../uop/render.bend as R
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/fold.bend as F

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

def wr.rebuild.found(f: O.Found, u: U32, repl: Map<&2, U32>) -> (O.Arena & Map<&2, U32>):
  match f:
    case O.Found{ar, i}: (ar, Map.set(&2, U32, repl, U32.show(u), i))

def wr.rebuild(+ar: O.Arena, +u: U32, +repl: Map<&2, U32>) -> (O.Arena & Map<&2, U32>):
  wr.rebuild.found(O.UOp.new(ar, O.Node.op(O.Arena.node(ar, u)), wr.rebuild.go(O.Node.src(O.Arena.node(ar, u)), ar, u, repl, Nil{}), O.Node.arg(O.Arena.node(ar, u)), O.Node.tag(O.Arena.node(ar, u))), u, repl)

def wr.step.try_rule(+u: U32, r: Maybe<&2, U32>, repl: Map<&2, U32>, rebuilt: U32) -> Map<&2, U32>:
  match r:
    case Some{new_u}: Map.set(&2, U32, repl, U32.show(u), new_u)
    case None{}: Map.set(&2, U32, repl, U32.show(u), rebuilt)

def wr.step.rebuild(u: U32, p: (O.Arena & Map<&2, U32>)) -> (O.Arena & U32 & Map<&2, U32>):
  (ar, +repl) = p
  (ar, R.cu32(repl, u), repl)

def wr.step.scan(+ar: O.Arena, +pm: O.PMEntrys, +u: U32, +repl: Map<&2, U32>, +ctx: O.CTX, +rebuilt: U32) -> Map<&2, U32>:
  wr.step.try_rule(u, O.pm_rewrite_m(pm, ar, u, ctx), repl, rebuilt)

def wr.step.seen.go(ar: O.Arena, +pm: O.PMEntrys, +u: U32, +repl: Map<&2, U32>, +ctx: O.CTX, +rebuilt: U32) -> Map<&2, U32>:
  wr.step.scan(ar, pm, u, repl, ctx, rebuilt)

def wr.step.of(+pm: O.PMEntrys, +u: U32, +ctx: O.CTX, p: (O.Arena & U32 & Map<&2, U32>)) -> (O.Arena & Map<&2, U32>):
  (+ar, rebuilt, repl) = p
  (ar, wr.step.seen.go(ar, pm, u, repl, ctx, rebuilt))

def wr.step(+pm: O.PMEntrys, +u: U32, +ctx: O.CTX, acc: (O.Arena & Map<&2, U32>)) -> (O.Arena & Map<&2, U32>):
  (ar, repl) = acc
  wr.step.of(pm, u, ctx, wr.step.rebuild(u, wr.rebuild(ar, u, repl)))

def wr.go(lst: List<&2, U32>, +pm: O.PMEntrys, +ctx: O.CTX, acc: (O.Arena & Map<&2, U32>)) -> (O.Arena & Map<&2, U32>):
  match lst:
    case Nil{}: acc
    case +u <> t: wr.go(t, pm, ctx, wr.step(pm, u, ctx, acc))

# THE PUBLIC ENTRIES.

def walk_rewrite.of(sink: U32, u: U32) -> Maybe<&2, U32>:
  match u:
    case 0: None{}
    case _: Some{u}

def walk_rewrite.put(+sink: U32, p: (O.Arena & Map<&2, U32>)) -> (O.Arena & Maybe<&2, U32> & Map<&2, U32>):
  (ar, +repl) = p
  (ar, (walk_rewrite.of(sink, R.cu32(repl, sink)), repl))

# `walk_rewrite` is the MLIR-style single-pass driver (ops.py:1790).
def walk_rewrite(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX) -> (O.Arena & Maybe<&2, U32> & Map<&2, U32>):
  walk_rewrite.put(sink, wr.go(O.toposort(U32.to_nat(O.Arena.n(ar)), ar, O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{sink, False{}}]), False{}}), pm, ctx, (ar, Map.new(&2, U32))))

def walk_rewrite_ec(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX) -> (O.Arena & Maybe<&2, U32> & Map<&2, U32>):
  walk_rewrite.put(sink, wr.go(O.UOp.toposort(U32.to_nat(O.Arena.n(ar)), ar, sink), pm, ctx, (ar, Map.new(&2, U32))))

# THE PASS BOUND. `REWRITE_STACK_LIMIT = 250000` upstream (ops.py:1622) bounds a
def FIXPOINT_PASSES() -> Nat:
  8n

type Rewritten is Data: Rewritten{ar: O.Arena, sink: Maybe<&2, U32>, repl: Map<&2, U32>, passes: U32, capped: Bool}

def Rewritten.ar(w: Rewritten) -> O.Arena: match w: case Rewritten{ar, sink, repl, passes, capped}: ar
def Rewritten.sink(w: Rewritten) -> Maybe<&2, U32>: match w: case Rewritten{ar, sink, repl, passes, capped}: sink

def Rewritten.index(w: Rewritten, fallback: U32) -> U32: Maybe.default(&2, U32, Rewritten.sink(w), fallback)

def Rewritten.hit(w: Rewritten, n: U32) -> Rewritten: match w: case Rewritten{ar, sink, repl, passes, capped}: Rewritten{ar, sink, repl, n, False{}}
def Rewritten.cap(w: Rewritten, n: U32) -> Rewritten: match w: case Rewritten{ar, sink, repl, passes, capped}: Rewritten{ar, sink, repl, n, True{}}

def walk_rewrite.lift(p: (O.Arena & Maybe<&2, U32> & Map<&2, U32>)) -> Rewritten:
  (ar, r, repl) = p
  Rewritten{ar, r, repl, 1, False{}}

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

def unified_rewrite(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX) -> Rewritten:
  unified_rewrite.go(Nat.sub(FIXPOINT_PASSES(), 1n), 1, 0, walk_rewrite.lift(walk_rewrite(ar, sink, pm, ctx)), pm, ctx)

def unified_rewrite_ec(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX) -> Rewritten:
  unified_rewrite.go(Nat.sub(FIXPOINT_PASSES(), 1n), 1, 0, walk_rewrite.lift(walk_rewrite_ec(ar, sink, pm, ctx)), pm, ctx)

# `graph_rewrite` -- the dispatcher, ops.py:1888-1890. Upstream's body is two
def graph_rewrite(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX, walk: Bool) -> Rewritten:
  Bool.pick(Rewritten, walk, walk_rewrite.counted(ar, sink, pm, ctx), unified_rewrite(ar, sink, pm, ctx))

# `graph_rewrite(..., enter_calls=True)` -- the SAME dispatch over the `ec` walks.
def graph_rewrite_ec(+ar: O.Arena, +sink: U32, +pm: O.PMEntrys, +ctx: O.CTX, walk: Bool) -> Rewritten:
  Bool.pick(Rewritten, walk, walk_rewrite_ec.counted(ar, sink, pm, ctx), unified_rewrite_ec(ar, sink, pm, ctx))

# `UOp.substitute` -- ops.py:514. Upstream spells it
def sub_has.of2(r: Sigma<&1, &1, Map<&2, U32>, _ => Bool>) -> Bool:
  match r:
    case Tuple{m, v}: v

def sub_has(+m: Map<&2, U32>, +u: U32) -> Bool:
  sub_has.of2(Map.has(&2, U32, m, U32.show(u)))

def sub_fix.of(fuel: Nat, +ar: O.Arena, +u: U32, +dvars: Map<&2, U32>, has: Bool) -> U32:
  match fuel has:
    case 0n _: u
    case 1n+m False{}: u
    case 1n+m True{}:
      sub_fix.of(m, ar, R.cu32(dvars, u), dvars, sub_has(dvars, R.cu32(dvars, u)))

def sub_fix(+ar: O.Arena, +u: U32, +dvars: Map<&2, U32>, fuel: Nat) -> U32:
  sub_fix.of(fuel, ar, u, dvars, sub_has(dvars, u))

def sub_one.of(+f: U32, +ar: O.Arena, +repl: Map<&2, U32>) -> O.Found:
  O.UOp.new(ar, O.Node.op(O.Arena.node(ar, f)), wr.rebuild.go(O.Node.src(O.Arena.node(ar, f)), ar, f, repl, Nil{}), O.Node.arg(O.Arena.node(ar, f)), O.Node.tag(O.Arena.node(ar, f)))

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

def UOp.substitute(+ar: O.Arena, +sink: U32, +dvars: Map<&2, U32>) -> (O.Arena & Maybe<&2, U32> & Map<&2, U32>):
  walk_rewrite.put(sink, wr.go_sub(O.toposort(U32.to_nat(O.Arena.n(ar)), ar, O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{sink, False{}}]), False{}}), dvars, (ar, Map.new(&2, U32))))

# `tinygrad/schedule/__init__.py:96-101` is a `PatternMatcher` of exactly two
def pm_post_sched_cache() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{3, [O.OpsPARAM{}], Nil{}}, O.PMEntry{4, [O.OpsALLOC{}], Nil{}}]}

# A test ALLOC.
def test_alloc(ar: O.Arena) -> O.Found:
  O.UOp.new.param(ar, O.OpsALLOC{}, Some{1}, O.ABad{}, O.TNone{})


type Fx is Data: Fx{ar: O.Arena, sink: U32, ctx: O.CTX}




# THE PORTED PART IS __init__.py:14-80, and it is the WHOLE of the schedule linearizer: the


def sc_op(ar: O.Arena, i: U32) -> O.Op:
  O.Node.op(O.Arena.node(ar, i))

def sc_arg(ar: O.Arena, i: U32) -> O.Arg:
  O.Node.arg(O.Arena.node(ar, i))

def sc_tag(ar: O.Arena, i: U32) -> O.Tag:
  O.Node.tag(O.Arena.node(ar, i))

def sc_src(ar: O.Arena, i: U32, n: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(n)), 0)

def sc_src0(ar: O.Arena, i: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(0)), 0)

def sc_srcs(ar: O.Arena, i: U32) -> List<&2, U32>:
  O.Node.src(O.Arena.node(ar, i))

def sc_src_from(ar: O.Arena, i: U32, k: U32) -> List<&2, U32>:
  O.Arena.src_from(ar, i, k)

def sc_nsrc(ar: O.Arena, i: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, i))))

def sc_is(ar: O.Arena, i: U32, want: O.Op) -> Bool:
  O.eq_op(sc_op(ar, i), want)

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

def sc_fuel(+ar: O.Arena) -> Nat:
  Nat.mul(O.Arena.budget(ar), O.Arena.budget(ar))

# TWO LOCAL READERS, `ops.py:562 UOp.body` and `ops.py:622 UOp.store`, and the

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

type Split is Data:
  Split{ks: List<&2, U32>, ds: List<&2, U32>}

def Split.ks(x: Split) -> List<&2, U32>:
  match x:
    case Split{ks, ds}: ks

def Split.ds(x: Split) -> List<&2, U32>:
  match x:
    case Split{ks, ds}: ds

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

# (ops.py:1317) -- because `create_schedule` calls `toposort(gate_kernel_sink)`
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

def sc_topo_of(fuel: Nat, +ar: O.Arena, +self: U32) -> List<&2, U32>:
  sc_topo.go(fuel, ar, sc_topo(ar, O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{self, False{}}]), False{}}))

# `UOp.is_bound_var` -- ops.py:1023 -- which is `is_variable` (ops.py:1020) plus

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

def sc_lb_step(xs: List<&2, U32>, +k: U32, +r: LinBinds) -> LinBinds:
  match xs:
    case Nil{}: r
    case x <> t: sc_lb_step(t, U32.add(k, 1), sc_lb_one(x, k, r))

def sc_linear_binds_outer(+outer: Map<&2, U32>, +ar: O.Arena, +call: U32) -> LinBinds:
  sc_lb_step(sc_src_from(ar, call, 1), 0, LinBinds{ar, outer})

def sc_linear_binds(+ar: O.Arena, +call: U32) -> LinBinds:
  sc_linear_binds_outer(Map.new(&2, U32), ar, call)

# `subs` -- __init__.py:109, and it is `variables()`'s ONLY CALLER, so it is what
def sc_subs_var.hit(miss: Bool, +b: U32, +v: U32, +r: LinBinds) -> LinBinds:
  match miss:
    case True{}: r
    case False{}: LinBinds{LinBinds.ar(r), Map.set(&2, U32, LinBinds.m(r), U32.show(v), b)}

def sc_mapget.of(r: Sigma<&1, &1, Map<&2, U32>, _ => U32>) -> U32:
  match r:
    case Tuple{m, v}: v

def sc_mapget(+m: Map<&2, U32>, k: String) -> U32:
  sc_mapget.of(Map.get(U32, O.ParamArg.no_slot(), m, k))

def sc_subs_var.slot(+slot: U32, +v: U32, +binds: Map<&2, U32>, +r: LinBinds) -> LinBinds:
  +b = sc_mapget(binds, U32.show(slot))
  sc_subs_var.hit(U32.is_eq(b, O.ParamArg.no_slot()), b, v, r)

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
      +f = O.UOp.new(SSub.ar(r), O.Node.op(O.Arena.node(SSub.ar(r), si)), SSub.xs(r),
                     O.Node.arg(O.Arena.node(SSub.ar(r), si)), O.Node.tag(O.Arena.node(SSub.ar(r), si)))
      Some{SBind{O.Found.ar(f), O.Found.i(f)}}

def sc_apply_binds3(+ar: O.Arena, +si: U32, +binds: Map<&2, U32>) -> Maybe<&2, SBind>:
  sc_ab3.of(sc_apply_subs(ar, si, binds), si)

# `t not in k.backward_slice` -- ops.py:1378 is `toposort(enter_calls=False)` minus
def sc_in_bs(+ar: O.Arena, +k: U32, +t: U32) -> Bool:
  List.contains(U32, U32.is_eq, O.toposort(O.Arena.budget(ar), ar, O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{k, False{}}]), False{}}), t)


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

#   RAW  `children.setdefault(t, []).append(k)`   __init__.py:55 -> `ka(c, t, k)`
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

def rr_go(rs: List<&2, U32>, +u: U32, +k: U32, +ds: List<&2, Rd>) -> List<&2, Rd>:
  match rs:
    case Nil{}     : ds
    case s <> rest : rr_go(rest, u, k, List.append(&2, Rd, ds, [Rd{u, k, s}]))

def rd(+c: Ctx, rsts: List<&2, U32>, u: U32, k: U32) -> Ctx:
  Ctx.of(Ctx.kids(c), Ctx.degs(c), Ctx.wrns(c), rr_go(rsts, u, k, Ctx.rds(c)))

def so_go(+ar: O.Arena, ss: List<&2, U32>, acc: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match ss:
    case Nil{}     : acc
    case s <> rest : so_go(ar, rest, List.append(&2, List<&2, U32>, acc, [sc_states(sc_fuel(ar), ar, s)]))

def sc_states_of(+ar: O.Arena, ss: List<&2, U32>) -> List<&2, U32>:
  H.flatten_u32(so_go(ar, ss, Nil{}))

# PASS ONE, `__init__.py:39-56`. Five defs, one per Python scope, in Python's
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

def sw_wr(+ar: O.Arena, +u: U32, c: Ctx, ks: List<&2, U32>) -> Ctx:
  wa(c, sc_unwrap(ar, sc_src0(ar, u)), Wrt{u, sc_newks(sc_pks(ar, sc_unwrap(ar, sc_src0(ar, u))), ks)})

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

def Lin.dec(+l: Lin, x: U32, n: U32) -> Lin:
  match l:
    case Lin{ar, c, out}: Lin{ar, da(c, x, n), out}

def Q.q(x: Q) -> List<&2, U32>:
  match x:
    case Q{q, l}: q

def Q.l(x: Q) -> Lin:
  match x:
    case Q{q, l}: l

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

def lh.put(+f: O.Found, rest: List<&2, U32>, +l: Lin) -> Lin:
  match l:
    case Lin{ar, c, out}: Lin{O.Found.ar(f), c, List.append(&2, U32, out, [O.Found.i(f)])}

def lh(rk: U32, rest: List<&2, U32>, +l: Lin) -> Lin:
  lh.put(replace(Lin.ar(l), kernel(Lin.ar(l), rk)), rest, l)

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

def lin_kernels(+x: Lin) -> List<&2, U32>: Lin.out(x)

def lin_ar(+x: Lin) -> O.Arena: Lin.ar(x)

def linear(+x: Lin) -> O.Found:
  O.UOp.new(Lin.ar(x), O.OpsLINEAR{}, Lin.out(x), O.ANone{}, O.TNone{})

# `schedule/__init__.py:46`: `if k.op is Ops.END: assert k.src[0].op is Ops.CALL,
def sc_unbacked(+ar: O.Arena, +i: U32) -> Bool:
  Bool.and(sc_is(ar, i, O.OpsEND{}), Bool.not(sc_is(ar, sc_src0(ar, i), O.OpsCALL{})))

def sched_unbacked.go(+ar: O.Arena, +us: List<&2, U32>, acc: Bool) -> Bool:
  match us:
    case Nil{}: acc
    case u <> t: sched_unbacked.go(ar, t, Bool.or(acc, sc_unbacked(ar, u)))

def sched_unbacked(+ar: O.Arena, +sink: U32) -> Bool:
  sched_unbacked.go(ar, sc_topo_of(O.Arena.budget(ar), ar, sink), False{})

def sched_pick(+ar: O.Arena, +c: Ctx, unbacked: Bool) -> Lin:
  match unbacked:
    case True{}: Lin{ar, c, Nil{}}
    case _: lin(ar, c)

def schedule(+ar: O.Arena, +sink: U32) -> Lin:
  +c = pass2(ar, pass1(ar, sink))
  sched_pick(ar, c, sched_unbacked(ar, sink))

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

def cs_run.go(+us: List<&2, U32>, +ar: O.Arena, c: O.CallifyCtx) -> O.CallifyCtx:
  match us:
    case Nil{}     : c
    case u <> rest : cs_run.go(rest, ar, Cw.c(collect_stores(c, ar, u)))

def cs_run(c: O.CallifyCtx, +ar: O.Arena, us: List<&2, U32>) -> O.CallifyCtx:
  cs_run.go(us, ar, c)

# 4. `lower_sink_to_linear` -- __init__.py:124-126. NO ctx. THE GUARD is ported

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

def cks_dev(arg: O.Arg) -> Maybe<&2, S.Dev>:
  match arg:
    case O.AParam{pa}: O.ParamArg.device(pa)
    case _            : None{}

def cks_dev.of(+ar: O.Arena, +u: U32) -> Maybe<&2, S.Dev>:
  cks_dev(sc_arg(ar, u))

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

def cks_fire(disk: List<&2, U32>, +ar: O.Arena, +dst: U32, +src: U32) -> Bool:
  Bool.and(cks_dev.same(ar, dst, src), Bool.not(cks_disk(disk, cks_dev.of(ar, dst))))

def cks_rep(+ar: O.Arena, +call: U32, +head: U32) -> O.Found:
  O.UOp.new(ar, sc_op(ar, call),
    List.append(&2, U32, [head], sc_src_from(ar, call, 1)), sc_arg(ar, call), sc_tag(ar, call))

def cks_put(fire: Bool, +ar: O.Arena, +call: U32, +dst: U32, +src: U32) -> Maybe<&2, O.Found>:
  match fire:
    case True{}:
      +st = sc_store(ar, dst, src, None{})
      Some{cks_rep(O.Found.ar(st), call, O.Found.i(st))}
    case False{}: None{}

def copy_kernel_to_store(disk: List<&2, U32>, +ar: O.Arena, +call: U32, +dst: U32, +src: U32) -> Maybe<&2, O.Found>:
  cks_put(Bool.not(cks_fire(disk, ar, dst, src)), ar, call, dst, src)

#   TODO(p3) __init__.py:167  symbol=simplify_copy_kernel  -- the four-matcher rewrite -- THE WALL.
def simplify_copy_kernel.ok(disk: List<&2, U32>, +ar: O.Arena, +dst: U32, +src: U32) -> Bool:
  cks_fire(disk, ar, dst, src)

# 7. `assert_all_same_devices` -- __init__.py:157-159. NO ctx, NO table:

type Ads is Data:
  Ads{ds: List<&2, S.Dev>}

def Ads.ds(x: Ads) -> List<&2, S.Dev>:
  match x:
    case Ads{ds}: ds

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

def asd_step(cls: U32, +kept: List<&2, S.Dev>, +d: Maybe<&2, S.Dev>) -> List<&2, S.Dev>:
  match cls:
    case 1:
      match d:
        case Some{v}: List.append(&2, S.Dev, kept, [v])
        case None{}  : kept
    case _: kept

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

def assert_all_same_devices.raises(x: Ads) -> Bool:
  Bool.not(U32.is_lt(U32.from_nat(List.length(&2, S.Dev, Ads.ds(x))), 2))

# 8. `apply_binds` -- __init__.py:107-111. NO ctx. THE THREE-ARM DISPATCH is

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
  +f = O.UOp.new(ar, O.Node.op(O.Arena.node(ar, lin)), acc, O.Node.arg(O.Arena.node(ar, lin)), O.Node.tag(O.Arena.node(ar, lin)))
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

def ca_hit.of(m: Maybe<&2, U32>, +ar: O.Arena, +c: O.CallifyCtx) -> CaPut:
  match m:
    case Some{v}: CaPut{c, Some{O.Found{ar, v}}}
    case None{}  : CaPut{c, None{}}

def ca_hit(+ar: O.Arena, +c: O.CallifyCtx, +b: U32) -> CaPut:
  ca_hit.of(O.ag_go(O.CallifyCtx.allocs(c), b, None{}), ar, c)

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

def ca_ans_ar(m: Maybe<&2, O.Found>, +ar: O.Arena) -> O.Arena:
  match m:
    case Some{f}: O.Found.ar(f)
    case None{}: ar

def CRes.ar(x: CRes) -> O.Arena: match x: case CRes{ar, i, ctx, repl}: ar
def CRes.i(x: CRes) -> U32: match x: case CRes{ar, i, ctx, repl}: i
def CRes.ctx(x: CRes) -> O.CallifyCtx: match x: case CRes{ar, i, ctx, repl}: ctx
def CRes.repl(x: CRes) -> Map<&2, U32>: match x: case CRes{ar, i, ctx, repl}: repl

def sc_ccb_assemble(+ar: O.Arena, +u: U32, +ctx: O.CallifyCtx, +repl: Map<&2, U32>, srcs: List<&2, U32>) -> CRes:
  +f = O.UOp.new(ar, sc_op(ar, u), srcs, sc_arg(ar, u), O.Node.tag(O.Arena.node(ar, u)))
  CRes{O.Found.ar(f), O.Found.i(f), ctx, Map.set(&2, U32, repl, U32.show(u), O.Found.i(f))}

def sc_canon(fuel: Nat, w: CWk) -> CRes:
  match fuel w:
    case 0n CGo{ar, u, op, ctx, repl}: CRes{ar, u, ctx, repl}
    case 0n CFold{ar, u, xs, ctx, repl, acc}: CRes{ar, u, ctx, repl}
    case 0n CRec{ar, i, u, ctx, repl}: CRes{ar, i, ctx, repl}
    case 0n CAlloc{ar, u, i, ok, ctx, repl}: CRes{ar, i, ctx, repl}
    case 1n++k CGo{+ar, +u, O.OpsCALL{}, ctx, repl}:
      +bo = sc_src0(ar, u)
      +r = sc_canon(k, CGo{ar, bo, sc_op(ar, bo), O.CallifyCtx.of(Nil{}, Nil{}, Nil{}, Nil{}), Map.new(&2, U32)})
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
  +r = sc_canon(O.Arena.budget(ar), CGo{ar, bo, sc_op(ar, bo), O.CallifyCtx.of(Nil{}, Nil{}, Nil{}, Nil{}), Map.new(&2, U32)})
  +ar2 = CRes.ar(r)
  O.UOp.new(ar2, sc_op(ar2, c), List.append(&2, U32, [CRes.i(r)], sc_src_from(ar2, c, 1)),
            sc_arg(ar2, c), O.Node.tag(O.Arena.node(ar2, c)))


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
