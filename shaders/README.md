# shaders/ — a fragment shader as a tensor program

**The claim: Shadertoy's expression vocabulary is expressible in this port's UOps without
extending the IR.** Not "a shader renders" — that is the runtime half and it is not here.

It is the smallest anti-aliased shape that uses the four things a Shadertoy author reaches
for and a tensor model does not have on the shelf:

| Shadertoy | here | why it is not free |
|---|---|---|
| `length(p)` | `sqrt(x*x + y*y)` | a tensor has no `vec2`, so `p` is **two buffers** |
| `fwidth(d)` | `pad` + `shrink` + `sub` + `abs` | screen-space derivatives are an *invocation-neighbourhood* notion and UOp has none |
| `smoothstep` | `clamp` composed from arithmetic | GLSL vocabulary, **absent from tinygrad**: `grep -c smoothstep tinygrad/` is 0 |
| `clamp(x,0,1)` | `max(x,0)` and `x - max(x-1,0)` | there is **no `Ops.MIN`**, upstream or here |

## Run it

```sh
.venv/bin/python shaders/shader-gate.py            # PASS / FAIL / DEAD / REFUSED
.venv/bin/python shaders/shader-gate.py --plant     # the gate must go RED
bin/bend shaders/shader-rows.bend                       # the port's graph, as rows
bin/bend shaders/shader-run.bend                         # the port's KERNEL: the C, then its values
.venv/bin/python shaders/shader-oracle.py --values  # the formula, as numbers
```

`shader-gate.py` RUNS THE RUNNER (it writes the C, `cc` compiles it and the binary runs) and
COMPARES ITS 256 VALUES WITH CPython's -- so the gate covers the KERNEL and not only the
GRAPH.

`shader-gate.py` answers **two** questions and the exit status covers both:

* **graph parity** — 2 079 rows, the port's `bin/bend` against CPython's tinygrad, byte for
  byte after normalising one float spelling (the port prints the exact f32
  `9.999999747378752e-05`; CPython prints the shortest repr of the double `0.0001`).
* **is it a circle** — `centre=1.0000 corner=0.0000 partial=95`, then `VALUES OK`.
  `partial` is the count of pixels with an alpha strictly between 0 and 1: the
  anti-aliasing band. **It is the only number that sees `fwidth`**, because a shader that
  multiplies the derivative by zero still agrees with its own oracle. 95 of 256 at 16×16 is
  the *resolution*, not a defect: `fwidth = |dFdx| + |dFdy|` spans a band ≈ 4 px wide here
  and ≈ 1 px at 512².

`--plant` rewrites `SH_R()` in a **copy of `shader.bend`** so the *port's* graph moves, and
requires the diff to fire. Measured: `PLANT FIRED -- row 37`.

## Where the derivative comes from

A quad neighbour needs no new op:

```
right(d) = shrink(pad(d, +1 col), drop col 0)      # movement ops
dFdx(d)  = d - right(d)
fwidth   = abs(dFdx) + abs(dFdy)
```

**This is the result worth having.** In most systems autodiff is the hard half; here autodiff
is already done (32 rules, exercised by the corpus's `grad`/`gral` graphs) and the *screen-space*
derivative is the half that looks missing — and it is a movement op.

## The pipeline run: four links, and a measured negative THAT IS NOW PAST

`shader-run.bend` takes the shader through the port's own compiler. **It used to run and
produce a WRONG kernel** (`*(buf0+Lidx0) = 1`, one buffer instead of three), so it was a
measured negative and not a renderer. **IT IS NOW A RENDERER**: it writes the C, `cc` compiles
it, the binary runs, and its 256 values are CPython's (`centre=1.0000 corner=0.0000
partial=95`) -- and `shaders/shader-gate.py` CHECKS THAT.

What the hunt established on the way is worth more than the render:

| link | without it |
|---|---|
| `tn_assign_store` | a bare expression under a SINK schedules **nothing** — `kernels=0`, no error |
| `rr_kernel_graph` | `SCH.schedule` **is** `create_schedule`, which walks existing kernels and creates none |
| per-body `linearize` | it takes **one kernel**; given the `LINEAR` it renders `UNHANDLED(Ops.LINEAR)` |
| `vms` widths | `Nil{}` gives every node key 1, the sort collapses, and the body is **one op** |
| the LOWERING PASSES | `wk_commit`, `late_apply` and `add_loads` (`runtime/device.bend`'s `body_low`) -- without them a `MAX` reaches the renderer, a weak int stays weak, and there is no `LOAD` at all |

**The kernel graph is right, and the loss is now pinned past it — measured, not inferred.**
`sched-probe.bend` (a probe, gitignored) walked the 2-D gate lane node by node:

* the **tensor** graph is healthy — `detT2` counts 4 `PAD` + 4 `SHRINK`, and the movement
  wrapper is clean (`pad4`: `sh_right` returns `Ops.SHRINK` with dims `1616`, the identity
  test answers `F`, so the shrink is kept; the double call in `mxw_pairs_node2` is wasted
  work, not a defect);
* rangify **consumes the `SHRINK`s** — `rr_mvx`'s arm puts `r+off` in the range table
  (`codegen/rangeify.bend:3827`, upstream `indexing.py:166`) and the node answers its src per Rule 5 —
  but **keeps the `PAD`s**: `rr_ap_wall_hit` (`codegen/rangeify.bend:4795`) names pad a wall, so the
  node passes into the kernel graph unchanged. Upstream's kernel graph holds **no** movement
  ops (`get_kernel_graph`, `rangeify.py:341`: "convert movement ops to ranges");
* the surviving `PAD`'s 2-D marg meets the flattened kernel graph and **the fold refuses it**
  — the same refusal the standalone flat pad shows (`padflat=:GAP`) — so the `PAD` gets no
  fold row, the formula tail loses its rows, and the `END` has none;
* `F.fold.ended(END)` is `None` while the structural answer is 2 (`ended_direct=2`) — the
  structure is right, the fold route is broken. The END's own RANGE srcs are never popped,
  the 2 WEAK ranges read as open, `sk_open=False`, `split_store` refuses, no `CALL` is
  built, and the store's value is dropped: `*(buf0+Lidx0) = 1`.

**The cure is upstream's pad lane, and it is a milestone, not a patch.** `apply_movement_op`
(`indexing.py:169-173`) shifts and masks the ranges — `(r-off).valid(gate)`, which is
`gate.where(r-off, Invalid)` (`ops.py:636`) — and `convert_pad_to_where_to_keep_behavior_local`
(`indexing.py:98-103`) turns the pad into a value-level `WHERE(valid, indexed_value, 0)`.
The neighbour shift can only apply to a **buffered** read, and the port never realizes `dd`
(there is no store of it; the pad names the inline chain), so the fix is the other half of
W3 — `valid`/`Invalid` plus the realize-forcing of movement-op sources. A partial arm would
not do: the pad's zero-fill is load-bearing at the last column, so a wrong arm trades a loud
`= 1` for silently wrong border pixels.

`buf-schedules.bend` remains the control: the same chain over `a + b` on two `BUFFER`s
answers `kernels=1` **and renders the add**, so the scheduler is not broken — this graph's
pad is.

## The schedule now refuses instead of rendering a wrong kernel

Upstream's `create_schedule` **asserts** that an END's src0 is a CALL
(`schedule/__init__.py:46`) — the graph whose kernel graph was never split — and the port
had no such check: it unwrapped the END to its STORE, dropped the store's value, and
rendered `*(buf0+Lidx0) = 1`. The port now answers an **empty schedule** for that graph
(`sched_unbacked`), because a schedule missing a kernel is a schedule missing an output.
MEASURED, before and after, same tree: `kernels=1` + `*(buf0+Lidx0) = 1` → `kernels=0` +
`refused=END src[0] should be KERNEL, not Ops.STORE` -- upstream's own assertion
text (`schedule/__init__.py:46`) -- and no C is compiled at all.

**And the gate that should have caught it had two defects, one masking the other.** The
schedule gate's `bend=` field still pointed at the **library** after `d404c64d9` moved the
135 rows into the driver `gates/schedule-init-gate.bend` — so the port lane ran a file with
no `main` and read bend's proof check ("ALL PROOFS CHECK", 2 lines) instead of 135 rows.
The CPython lane **dies first** on master (`RuntimeError: cycle detected in assign graph`,
the re-vendor changed `create_schedule`), which is why the stale field went unnoticed. The
field is fixed (the driver emits 135 rows and compiles natively, rc=0); the oracle's
rebasing is a separate job, and the port change is **inert for every fixture** (no one of
the 135 rows moves) — which is also its gap: no fixture exercises it yet.

**And the runner's buffers were flat where upstream's are (16,16).** Upstream's
`Tensor.empty((16,16))` is `ALLOC(prod)` + `RESHAPE(shape)` and the formula is
two-dimensional, so a flat `(256,)` buffer is a graph upstream would never build — the
`PAD`'s marg has two pairs and a flat input has one dim, and the fold refuses that on the
length check (`len(ps) != len(self.marg)`, `ops.py:397-405`). MEASURED on the runner's
**own** tensor graph: the first `PAD` answers `18:GAP` with the flat buffers and `21:ok`
with the (16,16) ones. The runner reshapes all three buffers now (`shaders/` is not in
the substrate, so this does not stale the corpus). The kernel graph's PAD wall is a
separate matter — above.

## The realize the merge forgot, and what it exposes

Upstream's merge ends with `if len(_realize_axis): rctx.realize_map[x] = _realize_axis`
(`indexing.py:267`), and the port's `rr_merge` **minted the new RANGE and recorded
nothing** — so a node read at two different ranges (the shader's `dd`, read at `r` by the
formula and at `r+1` by the neighbour) was never realized, and a node that is never
realized has no buffer, so its second read has nothing to read from. Implemented in the
worktree, it produces upstream's shape — the kernel graph now carries
`STAGE:none:MAX,RANGE,RANGE` and `INDEX:none:STAGE,RANGE,RANGE` — **and it makes a cycle**:
the kernel graph's reachable set falls from 64 nodes to 39 (`topon=39`), the END falls
outside it, and the ranges change (`rngs=2` where the unrealized graph had 1). The 39 nodes
contain both `STAGE`s and **none** of the fw term's nodes (the MAX, the PADs and the RECIP
are absent), so the cycle runs through the realized value's own subtree. The port's
substitution is upstream-shaped (`rr_ap_stage_src` builds `STAGE(s, closed_ranges)` and
indexes it by the *consumer's* input ranges, `indexing.py:80-91`), so the failure is in the
**realize decision** or the **ranges it mints**: the kernel graph comes out carrying
**five `STAGE`s** (`STAGE:none:MAX`, `STAGE:none:ADD` ×3, and `INDEX:none:STAGE,INDEX,RANGE`
— an INDEX with three srcs) — and without the realize the graph carries **zero**
`STAGE`s — so the decision fires on five nodes where upstream would fire on one or two,
and each firing mints new ranges for every axis and stages the value: a nest of STAGEs, and
the fw term falls out of the graph. The comparison itself is **upstream-shaped**
(`IxRngs{inp, outp}` is the (input ranges, output ranges) pair — `indexing.bend:250-252` —
and upstream compares `range_map[c][0]`, the input ranges, `indexing.py:222`), so what is
missing is what upstream does with the *old* ranges: upstream **ends** the realized node's
old ranges (`ending_ranges[x] = []`, `indexing.py:226-228`) and keeps the consumers' ranges
where they agree, while the port's `rr_merge` mints a new range for *every* axis and ends
nothing. **That is the next thing to read** — the realize's *ending*, not its decision —
and the realize is not landed.

**And the pair underneath it.** Upstream's pair IS `(rngs, out_rngs)` (`indexing.py:307`) — so
the port's `(inp, outp)` (`indexing.bend:250-252`) is upstream's pair, and upstream's
`closed_ranges` (`indexing.py:82`) is the output ranges the port's `rr_ap_closed` reads; the
name is upstream's, the value is the same. *(An earlier revision of this file said the pair's
second element was not upstream's. It was wrong.)* The real gap is one line: upstream sets
`rngs = out_rngs` for **every** node (`indexing.py:283`) — a node's input ranges *are* its
output ranges — while the port's `inp` is `Nil{}` for every node, and `rr_one_rngs`, the
thing the realize decision compares, reads `IxRngs.inp`. **So the port's comparison is over
empty lists**, which is why the decision's granularity changed nothing when I measured it,
and why the five `STAGE`s are not the new rule firing: that rule needs a disagreement, and
with empty lists there is never one — they come from the port's *other* realize rules (the
WAR rule, `realize_store_after_src`), which the newly minted ranges perturb. The realize this
graph needs is upstream's **range-map-time** one (`indexing.py:267`) — a node read at two
different ranges — and the port cannot see that, because its per-node input ranges are
empty. **That is the next reading**, and it is a model change.

*(An earlier revision of this file called the port's gated toposort shallow — 7 of 138
nodes — and that was WRONG: it was the flat-(256,) graph. With the (16,16) buffers the same
traversal answers 64 — the whole reachable set — and the tensor graph's 56 of 56.)*

**And a genuinely missing port.** An `ALLOC` has no realize-time rebind: `UOp.new_buffer` is
`TODO(p3)` in `ops.bend`, and upstream's `linear_with_vars` swaps `ALLOC` → `BUFFER` there.
That is why the runner takes `mxw_buf` (BUFFERs) and why a graph built the `Tensor.empty`
way — which is what the graph gate correctly builds, because CPython builds it — cannot be
scheduled at all.

## What upstream's kernel looks like, and the PAD arm that answers it

Upstream's own pipeline answers what the port's kernel graph has to BECOME, and the
answer is a measurement, not an inference: `shaders/upstream-kernel-oracle.py` patches
`create_schedule` -- the one place upstream turns a graph into kernels
(`tinygrad/schedule/__init__.py:117`) -- realizes the shader's formula and dumps the
kernel sink it is handed.

    kg0_0_census=ADD=17 CMPLT=2 CONST=11 END=1 INDEX=7 MAX=4 MUL=15 PARAM=3 RANGE=2 RECIP=1 SINK=1 SQRT=3 STORE=1 WHERE=4
    kg0_0_end_srcs=STORE RANGE RANGE

**THREE FACTS, AND THE PORT HAS NONE OF THEM YET.** Upstream's SCHEDULED kernel carries
**no `PAD` and no `SHRINK`**: the `PAD` became a `WHERE` (upstream's
`convert_pad_to_where_to_keep_behavior_local`, `indexing.py:98-103` -- the value's own
zero fill, gated by the range's valid) and the `SHRINK` became an `INDEX` at a shifted
range. The distance field is **MATERIALIZED** (`STORE=1`): upstream realizes a node whose
consumers read it at different ranges (`indexing.py:267`), so the neighbour read is a
buffered read, not a register read. And the two `CMPLT`s and four `WHERE`s are the two
pads' gates -- one non-trivial axis each -- which is exactly what upstream's PAD arm
(`indexing.py:169-173`) mints.

**THE PAD ARM, LANDED.** Upstream's arm is

    rngs = tuple(r if (sz == sh and off == 0) else (r-off).valid(graph_rewrite((r >= off) & (r < (sh+off)),
      symbolic+pm_simplify_valid, name="pad")) for r,sh,(off,sz) in zip(rngs, in_shape, arg))

and every part of it is a trap:

* `sz` IS THE MARG's SECOND ELEMENT (`tinygrad/uop/ops.py:771`: `marg` IS
  `zip(src[1].as_shape, src[2].as_shape)`) and `sh` IS THE INPUT's DIM (`in_shape` IS
  `x.src[0].shape`), so the IDENTITY TEST IS `sz == sh and off == 0`;
* THE GATE's UPPER BOUND IS `sh+off` -- THE INPUT's EXTENT SHIFTED -- AND **NOT** `sz`,
  WHICH IS `sh+off+after` (`tinygrad/mixin/movement.py:188`: the marg's size is
  `s+x[0]+x[1]`). *(An earlier revision of this file said `sz` and `sh+off` were the same
  thing. They are not, and the difference is the whole gate.)*
* `r >= off` HAS NO `CMPGE` UPSTREAM EITHER, so it is `NOT (r < off)`
  (`tinygrad/mixin/elementwise.py:326`: `__ge__` IS `(self < x).logical_not()`);
* `.valid(gate)` IS `cond.where(self, self.const_like(Invalid))`
  (`tinygrad/uop/ops.py:664`), AND THE PORT HAS IT AS `UOp.valid_of`
  (`tinybendygrad/uop/ops.bend:1905`).

The port's arm (`rr_pad`, `tinybendygrad/schedule/rangify.bend`) mints `(r-off)` and
gates it with `(NOT (r < off)) AND (r < sh+off)`, and MEASURED on the shader's own graph
the range it mints is now CONSUMED: the probe's `det2` row reads
`#138:Ops.ADD[#135:Ops.RANGE:ok,#137:Ops.MUL:ok]` -- the `ADD` IS THE SHIFTED RANGE --
where before the arm the PAD's range was minted and never read.

**AND THE SHRINK ARM, WHICH WAS READING THE TABLE BY THE WRONG KEY.** Upstream's SHRINK
arm is `tuple(a if off == 0 else a+off for a,(off,_) in zip(rngs, arg))` -- `a` IS THE
RANGE NODE. In the port the range is a TABLE ENTRY (`IxRange{kind, idx, ext}`,
`indexing.bend:209`), and the arm read it by `ix_rg_n(pos)` -- a table POSITION read as
an ARENA INDEX. It reads `ix_tbl_at(tbl, pos)` now and materialises the range from it
(`ix_rg_node`), which is upstream's `a`. The `off == 0` case keeps the entry as it is:
MEASURED, minting a fresh entry moved the END and the index math onto different RANGE
nodes, so `_ranges` saw two open ranges and `split_store` refused.

**RULE 2, LANDED: THE `PAD` IS A `WHERE` NOW.** Upstream's rule 2
(`convert_pad_to_where_to_keep_behavior_local`, `indexing.py:98-103`) replaces the `PAD`
with `valid.where(source, 0)`, the valid being the AND of the input ranges' valids
(`ops.py:640`: a range's valid is the gate its `WHERE` carries) -- and the port has it
(`rr_ap_pad_where`). The `STACK` stays the only wall (rule 3 needs `_stack_select`).
MEASURED, the schedule builds a kernel where it built none (`kernels=1`), and the graph
is `SINK -> AFTER -> (INDEX, CALL)` with a `CALL` of three buffers -- upstream's shape
(`PARAM=3` in the oracle's census).

**AND THE RUNNER EMITS C FOR THE SHADER.** `create_schedule` hands back the kernel
BODIES as `CALL`s (`tinygrad/schedule/__init__.py:71`: `k.replace(src=(k.body,
*buf_uops))`), and the linearizer takes the BODY, and `toposort_nocalls` does not descend
into a `CALL` -- so a `CALL`'s walk was the `CALL` itself and the body was never
rendered: the C said `UNHANDLED(Ops.CALL)`. The runner unwraps it (`cus_body`) and the
kernel is now `circle(data0_256, data1_256, data2_256)`, 788 lines, with the distance
field's `__builtin_sqrtf` in it and the store `*(data0_256+((Lidx0+(16*Lidx1))%256))`.

**THE SHADER RENDERS A CORRECT CIRCLE THROUGH THE PORT's OWN COMPILER.** MEASURED
2026-11-27, and the GATE CHECKS IT (`shaders/shader-gate.py` RUNS THE RUNNER, COMPILES ITS
C AND COMPARES ITS 256 VALUES WITH CPython's):

    centre=1.0000
    corner=0.0000
    partial=95
    VALUES OK
    runner: centre=1.0000 corner=0.0000 partial=95
    PASS -- 2079 rows agree, including the fwidth subgraph, and the formula is a circle

`partial=95` IS THE ONLY NUMBER THAT SEES `fwidth` -- IT IS THE COUNT OF THE PIXELS WHOSE
ALPHA IS STRICTLY BETWEEN 0 AND 1, AND IT IS EMPTY WHEN THE DERIVATIVE IS MISSING AND THE
EDGE IS HARD.

**THE DEFECTS THAT WERE IN THE C, AND EACH ONE IS NAMED. ALL FIVE ARE FIXED.**

| what | why |
|---|---|
| `((1&1&1)?alu1:0.0f)` -- the `WHERE`'s CONDITION IS CONSTANT | **FIXED (2026-11-27).** The `WHERE` WAS **ITS OWN `src[2]`**: the `PAD` arm minted into a **STALE ARENA** (`rr_pad.arm` answered an ID and dropped the arena it grew), and the arena is append-only, so the `WHERE` landed at the `INVALID`'s index -- and a `WHERE` whose `src[2]` is not the `INVALID` has NO VALID (`ops.py:640`), so the valid folded to `True`. NOW: `((1&1&((alu1<0)==0)&(alu1<alu0))?alu4:0.0f)` -- upstream's gate (`indexing.py:171`). |
| four nested range loops | **FIXED (2026-11-27).** The `END` closed SIX ranges where upstream's closes TWO (`kg0_0_end_srcs=STORE RANGE RANGE`), because the merge (`indexing.py:238-261`) minted a new range for every node with two consumers, and the comparison that decides it was INVERTED and compared POSITIONS. NOW: TWO LOOPS, AND THE REALIZE MAP HOLDS THE `STORE` AND THE DISTANCE FIELD (UPSTREAM's ANSWER). |
| `UNHANDLED(Ops.MAX)` | **FIXED (2026-11-27).** Upstream lowers it in the **LATE** rewrite (`codegen/decomp/op.py:84`: `MAX(a, b) -> (a < b).where(b, a)`) and the port HAS that rule (`codegen/decomp/op.bend`'s rule 18) and the late stage (`runtime/device.bend`'s `late_apply`) -- **but the runner's own chain skipped the lowering passes**, so a `MAX` reached the renderer. THE RUNNER NOW USES THE PORT's OWN CHAIN (`runtime/device.bend`'s `body_kus`, WHICH IS `body_low` + THE TOPOSORT + `linearize` + `kuconv.convert`). NOW: `((alu13<alu14)?alu14:alu13)`. |
| `weakint Lidx0` | **FIXED (2026-11-27).** `wk_commit` (upstream's `pm_commit_weak`) IS ONE OF THE LOWERING PASSES THE RUNNER NOW RUNS. NOW: `int Lidx0`. |
| **`kernels=0` -- THE SPLIT REFUSED THE `STAGE`** | **FIXED (2026-11-27).** The distance field's realization is a `STAGE`, and upstream's `remove_bufferize` (`rangeify.py:48-102`) REMOVES IT: the `INDEX` THAT READS A `STAGE` IS REPLACED BY THE `STAGE`'s VALUE WITH THE `STAGE`'s RANGES REPLACED BY THE READER's (`replaced = {k:v for k,v in zip(buf.src[1:], idx.src[1:])}`), SO THE VALUE IS RE-COMPUTED AT THE READER's RANGES -- WHICH IS HOW UPSTREAM's SHADER KERNEL COMPUTES THE DISTANCE FIELD **THREE** TIMES (`SQRT=3` IN THE ORACLE's CENSUS) INSTEAD OF ONCE. THE PORT's `rb_0` WAS THE RULE WITH NO BODY ("the biggest wall in the file"); IT HAS ONE NOW. AND THE `PAD`'s `WHERE` READS THE **REBUILT** SRC0 (upstream's `bx.src[0]`, `indexing.py:100`), SO THE `INDEX` EXISTS FOR THE RULE TO FIRE ON. |
| the `Invalid` RENDERED AS THE EMPTY STRING | **FIXED (2026-11-27).** It IS THE ALT OF A `WHERE` THAT CARRIES A GATE, AND UPSTREAM'S OWN GATER MAKES THE GATED LOAD's ALT A ZERO (`gater.py:9`), SO THE RENDERER NOW SPELLS IT `0`. |
| the driver read the WRONG BUFFER | **FIXED (2026-11-27).** MEASURED against upstream's own kernel: the `CALL`'s srcs are `(SINK, PARAM slot=0, PARAM slot=1, PARAM slot=2)` AND THE `STORE`'s DST PARAM **IS CALL SRC 1** -- so the output is the FIRST buffer. AND THE TWO INPUT GRIDS ARE **DIFFERENT** (`x = g.reshape(N,1).expand(N,N)`, `y = g.reshape(1,N).expand(N,N)`, `shaders/shader-oracle.py:96-97`): x IS THE ROW AND y IS THE COLUMN. THE OLD DRIVER FILLED BOTH WITH THE SAME FUNCTION, WHICH PUT THE WHOLE CIRCLE ON THE DIAGONAL. |

| what | why |
|---|---|
| `((1&1&1)?alu1:0.0f)` -- the `WHERE`'s CONDITION IS CONSTANT | **FIXED (2026-11-27).** The `WHERE` WAS **ITS OWN `src[2]`**: the `PAD` arm minted into a **STALE ARENA** (`rr_pad.arm` answered an ID and dropped the arena it grew), and the arena is append-only, so the `WHERE` landed at the `INVALID`'s index -- and a `WHERE` whose `src[2]` is not the `INVALID` has NO VALID (`ops.py:640`), so the valid folded to `True`. MEASURED, the fold's operand for the W axis is now the `AND` of the two `CMPLT`s and the C says `((1&1&((alu1<0)==0)&(alu1<alu0))?alu4:0.0f)` -- upstream's gate (`indexing.py:171`: `(r >= off) & (r < sh+off)`, `off=0`, `sh+off=16`). |
| four nested range loops | **FIXED (2026-11-27).** The `END` closed SIX ranges where upstream's closes TWO (`kg0_0_end_srcs=STORE RANGE RANGE`), because the merge (`indexing.py:238-261`) minted a new range for every node with two consumers, and the comparison that decides it was INVERTED and compared POSITIONS. MEASURED against upstream's own range map: upstream's value chain is ONE pair of ranges and the DISTANCE FIELD gets the second pair, because its consumers read it at different ranges. The port now answers the same, and the `END` closes TWO ranges. |
| `UNHANDLED(Ops.MAX)` | the port's `code_for_base` is upstream's 21-key dict (`cstyle.py:153-161`) and that dict has no `MAX` arm -- **and neither does upstream's** (`cstyle.py` has no `MAX` at all). Upstream lowers it in the **LATE** rewrite (`codegen/decomp/op.py:84`: `MAX(a, b) -> (a < b).where(b, a)`), and the port HAS that rule (`codegen/decomp/op.bend`'s rule 18) and the late stage (`runtime/device.bend`'s `late_apply`) -- **but the runner's own chain skips the lowering passes**, so a `MAX` reaches the C. The `MAX` has to be lowered before the C, not taught to the emitter. |
| `weakint Lidx0` | the strong dtype: upstream's `UOp.dtype` is a property that never returns `weakint` (`tinygrad/mixin/dtype.py:17`), and the port has neither it nor `commit_int`. |
| **`kernels=0` -- THE SPLIT REFUSES THE `STAGE`** (2026-11-27) | **THE NEXT BLOCKER, AND A REGRESSION IN THE MILESTONE.** Upstream realizes the distance field (`indexing.py:261`), so the port's kernel graph now carries a `STAGE` -- and the port's `sk_walk` REFUSES a `STAGE` ("no `BufferizeOpts`"), so the schedule answers `kernels=0` and the C is empty. Upstream's `to_define_global` (`rangeify.py:283-296`) does not name a `STAGE` at all: a realized node's `STAGE` becomes a `STORE` first (`bufferize_to_store`, `rangeify.py:211`). The port's `STAGE` carries no `BufferizeOpts` (`rr_ap_stage_node` answers `ANone{}`), so the port refuses instead. The `TODO(shader-pad-lane)` comment in `sk_walk` names it. |

**THE MEASUREMENT THAT EXPLAINED THE REST: THE RANGE MAP IS EMPTY -- AND THAT IS
WITHDRAWN.** The probe's row `rmpad` (the range map's entry for the shader's `PAD`) read

    rmpad=rm=False False in= out= tbl=1 rmn=0

`rmn=0` is the range map's SIZE and `tbl=1` is the RANGE TABLE's size -- **the range map
holds NOTHING and the table holds only the CONST 0**. So the port's whole range-map
stage is INERT for this graph: the PAD arm, the SHRINK arm, the zero-fill and the gate
never run, and the kernel graph's four ranges and its `WHERE` come from the ENGINE's own
stage (`eng_after_rangeify`), which is why the schedule builds a kernel but the gate does
not ride.

**=> WITHDRAWN 2026-11-27: THE READING WAS THE PROBE's OWN STALE ARENA** (the same
withdrawal the section below makes for the realize map): the map is NOT empty -- it holds
FORTY-FOUR entries (`rmn=44`) and the table holds EIGHTY-ONE -- and the seed is the
`STORE` (`rmap=56:STORE`). **WHAT IS MEASURED NOW**: the map holds the `STORE` and the
DISTANCE FIELD -- upstream's answer -- and the `PAD`'s input positions answer
`61:0:RANGE 62:2:WHERE` (a kind-2 entry IS a node and its valid is its `WHERE`'s gate).

**=> AND EVERY PARAGRAPH BELOW THAT SAYS THE MAP IS EMPTY IS WITHDRAWN WITH IT** (they
are the record of the hunt, and the hunt was a stale arena) ✓ -- **WHAT IS LEFT OF THEM
IS THE UPSTREAM LINE THEY QUOTE** ✓.

**WHY, AND IT IS UPSTREAM's LINE.** Upstream's propagation starts at the REALIZED node:
`if x in rctx.realize_map: out_rngs = tuple(rctx.new_range(s) for s in x.shape)`
(`indexing.py:222-225`) -- and everything else inherits its ranges from its consumers
(`indexing.py:233-235`). The port has that shape (`rr_p1.real` mints, `rr_p1.one`
inherits, `rr_p1.none` is upstream's `continue`), but `rr_p1.real` mints NOTHING, because
the shape it reads is the FOLD's shape and **the fold has no row for the node** -- the
same fold refusal this file already named ("the fold refuses its 2-D marg -> END has no
fold row"). An empty shape mints no ranges, the propagation has no seed, and the range
map stays empty.

**THE SEED, AND WHERE IT IS READ.** The seed is the REALIZED node, and the realized node
is the `STORE` (upstream's `pm_generate_realize_map` realizes every `STORE`:
`tinygrad/schedule/indexing.py:36-37`), and upstream's `STORE` shape IS ITS DST's shape
(this file said so before: "upstream reads `x.shape`, and for a STORE that IS
`src[0].shape`"). The port reads the same thing (`rr_p1.shape`: a `STORE` reads its
dst's dims). So the seed is the dst's DIMS -- and the dst in the kernel graph is a
`BUFFER`, and the probe's `gaps` row already says the `BUFFER` HAS a fold row
(`#54:Ops.BUFFER`) while the `END` and the `STORE` do not
(`#170:Ops.END:GAP,#169:Ops.STORE:GAP`).

**AND A DIVERGENCE THAT IS NOT THE BLOCKER BUT IS REAL:** upstream's `END` shape is the
RANGES IT CLOSES (`tinygrad/uop/ops.py:446`: `if self.op is Ops.END: return tuple(r for
r in self.src[1:] if r.op is Ops.RANGE)`) and the port's fold says `thru0` -- the first
src's shape (`tinybendygrad/uop/fold.bend:1756`). It is not the blocker (the `END` is
not the seed; the `STORE` is) but it is a divergence and it is on the list.

**AND THE SEED'S ABSENCE IS MEASURED TOO: THE REALIZE MAP IS EMPTY.** The port has the
instrument (`rr_rmap_row`: "which nodes the apply's realize map holds") and the probe
now runs it on the runner's own graph:

    rmap=

**NOTHING.** Upstream's realize map holds every `STORE` (`indexing.py:36-37`:
`realize(tr)` for `UPat(Ops.STORE)`), and the realized node is where upstream seeds the
propagation (`indexing.py:222-225`). The port's `rr_realize_one` has the same three
rules (a `STORE`, an `MSTACK`, a custom `CALL`) -- and it answers NOTHING for every
node, so `rr_p1.real` never fires, so no range is ever minted, so the propagation has no
seed, so the range map is empty (`rmn=0`), so the table never grows (`tbl=1`), so the
PAD arm, the SHRINK arm, the zero-fill and the gate are all inert.

The seed's dims, measured too, are not the problem either: the three `BUFFER`s of the
kernel graph have fold dims `256` (`seedbuf= 54=256 2=256 7=256`) -- FLAT, not `(16,16)`
-- so even a working realize map would mint ONE range of 256, and upstream's kernel has
TWO. The `STORE` itself has no fold dims at all (`seedstore= 204=`).

**AND A CONTRADICTION THE NEXT INSTRUMENT RAISED.** The probe now calls the def itself
on the runner's graph and censuses that graph's toposort:

    sreal=
    tcensus=Ops.NOOP

**THE REALIZE DEF ANSWERS NOTHING FOR EVERY `STORE`** (`sreal=` is empty ✓ -- the
`STORE`s are listed with the LENGTH of `rr_realize_one`'s answer ✓, and every one of
them is 0 ✓) **AND THE RUNNER's GRAPH's TOPOSORT READS AS A SINGLE `NOOP`** ✗ -- while
the KERNEL graph, built from that same sink, has 64 nodes and a `STORE` in it ✓ (the
`kg=` dump ✓). So the toposort the realize map is built from and the graph the kernel
comes from DISAGREE ✗✗ -- and one of the two readings is the probe's own ✗ (the
`tcensus` row is new ✗ and unverified ✗). Either way it is the toposort or the def, and
both are in `rr_realize`/`rr_realize_one` ✓.

**THE ROOT CAUSE, MEASURED IN THE ARENA.** The probe reads the arena itself -- every
node's op, by id, not by toposort -- and the toposort's size:

    tsz=1
    arops=Ops.NOOP,Ops.CONST,Ops.BUFFER,Ops.CONST,Ops.STACK,Ops.RESHAPE,Ops.MUL,Ops.BUFFER,
           Ops.RESHAPE,Ops.MUL,Ops.ADD,Ops.SQRT,...,Ops.PAD,...,Ops.SHRINK,...,Ops.PAD,...,Ops.SHRINK,...

**THE PORT's TOPOSORT OF THE RUNNER's SINK IS ONE NODE** (`tsz=1`) **AND THE WHOLE
FORMULA IS IN THE ARENA** (the census ✓ -- the `PAD`s, the `SHRINK`s, the `SQRT`, the
`MAX` ✓, all of it ✓).

**AND A CORRECTION TO THE WORDING, BECAUSE THE DISTINCTION IS THE FIX.** The formula IS
the sink's subtree: `sink_of()` returns the `AFTER` (`tn_assign_store` returns
`O.UOp.after`, `tensor.bend:1550-1552`), and the `AFTER`'s srcs are the dst and the
`STORE`, and the `STORE`'s srcs are the dst and the value -- the formula. So the graph
is fine. **WHAT IS NOT FINE IS THE PORT's TOPOSORT**: `O.UOp.toposort` is upstream's
UNGATED walk (`ops.py:280`, the default gate is "everything" ✓) and it answers ONE node
for a sink whose subtree is the whole graph ✗ -- so the port's toposort GATES the
`AFTER` ✗✗. Upstream's range map runs on `tsink.toposort(gate_kernel_sink)`
(`indexing.py:194`), whose gate is about KERNEL boundaries ✓ -- and the port's
`rr_range_map` calls the ungated `O.UOp.toposort` ✓ and gets the gated answer ✗.

**=> THE NEXT READING IS IN THE PORT's TOPOSORT, NOT IN THE RUNNER's GRAPH: WHAT GATES
THE `AFTER`?** (`O.UOp.toposort` -> `Topo.push` -> the worker.)

**=> THE RANGE MAP AND THE REALIZE MAP ARE BOTH EMPTY, WITH A 56-NODE TOPOSORT.**
THAT IS THE PART THAT STANDS. The port's own rows say it: `rmn=0` (the range map's size,
read from the context ✗ -- not from a toposort ✗) and `rmap=` (the realize map's
contents ✗). The probe's own `ttop` row says the tensor graph's toposort is **56** ✓,
and the port's `Topo.srcs_of` walks **ALL** the srcs when `calls=True` ✓ (the default ✓
-- `Topo.empty()` is `calls=True` ✓) -- so the port's toposort is NOT gated ✗.

**=> WITHDRAWN: THE "ONE NODE" READING.** This file said the range-map stage walks a
one-node subtree ✗✗. That came from the probe's `tsz=1` row ✗, and the port's own
`ttop=56` row ✗ -- THE SAME GRAPH, THE SAME WALK -- SAYS 56 ✗✗. The two cannot both be
right ✗, and the port's `Topo.srcs_of` ✗ says the walk takes all the srcs ✗. So the
`tsz` row ✗ (and `tcensus` ✗ and `sreal` ✗, which use the same call ✗) are the probe's
own bug ✗ -- they were added in one edit ✗ and never agreed with `ttop` ✗ -- and the
claim that the range-map stage sees one node ✗ is **withdrawn** ✗✗. The two empty maps
stand ✓✓; the cause is still open ✗.

**=> SO THE CAUSE IS NOT THE TOPOSORT.** With 56 nodes in the fold's walk ✓ and every
node taking a branch that yields no ranges ✓, the seed is still missing ✗ -- and the
seed is a REALIZED node ✓ (`indexing.py:222-225`) ✓, so the REALIZE MAP is where the
cause is ✓✓. And the realize map's emptiness ✗ means `rr_realize_one` ✗ answered
nothing for every node ✗ -- **including the `STORE`** ✗.

**=> MEASURED, THE THREE THINGS THAT HAD BEEN OPEN, AND THEY CLOSE:**

    astore= 56:Ops.STORE          THE TENSOR GRAPH HAS A `STORE` ✓
    areal= 56:1                   `rr_realize_one` ON IT ANSWERS ONE ENTRY ✓
    abudget= budget=149 next=58   THE FUEL IS NOT LIMITING ✗

So the graph has the `STORE` ✓, the def fires on it ✓, and the walk has fuel to
spare ✗ -- and the realize map is STILL EMPTY ✗✗. **=> THE LOSS IS BETWEEN THE DEF AND
THE MAP.** The three suspects, all in `indexing.bend`: the map's entry layout (`IxReal`'s
FIELDS -- `IX.realize(tr)` is `IxReal{tr, False{}, Nil{}}` and `ix_rmap_has` compares
`IxReal.n(e)` against the node ✓), `ix_rmap_set` ✓, and `ix_rmap_has` ✓.

**=> AND ONE MORE THING THIS MEASUREMENT KILLED: THE TOPOSORT IS NOT GATED.**
`Arena.srcs` is `Node.src` -- ALL the srcs ✓ (`ops.bend:782-783`) ✓ -- and
`Arena.src_without_body` only drops a `CALL`'s body ✓ (`ops.bend:815-825`) ✓. So
`O.UOp.toposort` walks the whole graph ✓, the port's `ttop` row agrees ✓ (56 ✓), and
the probe's `tsz=1` ✗ was its own bug ✓ -- already withdrawn above ✓.

**=> AND NOW THE WHOLE BLOCK ABOVE IS WITHDRAWN, AND IT IS THE PROBE's OWN BUG: A
**STALE ARENA**.** `O.UOp.sink` GROWS THE ARENA (`UOp.new` APPENDS ✓, `ops.bend:1893`),
so `sk` IS THE **LAST** NODE OF THE **GROWN** arena and `O.Found.ar(st)` DOES **NOT**
CONTAIN IT ✓. **AND A READ PAST THE END OF AN ARENA IS THE ARENA's **BOTTOM NOOP NODE**
✓** (`ops.bend:745-751` -- `Arena.bottom()` IS `Node{OpsNOOP{}, Nil{}, ...}` ✓) -- so
`O.Arena.op(st's arena, sk)` IS `Ops.NOOP` ✓ AND `Arena.srcs` OF IT IS **EMPTY** ✓, AND
THE TOPOSORT OF IT IS **ONE NODE** ✓. **AND THAT IS EXACTLY THE SIGNATURE: `tcensus=Ops.NOOP`
✓ AND `tsz=1` ✓.**

**=> MEASURED, THE SAME ROWS WITH **THE SINK's OWN ARENA** (`O.Found.ar(sk)` ✓, AND
`firstpad` IN IT TOO ✓ -- A NODE INDEX BELONGS TO ITS ARENA ✓):**

    tsz=57                                  THE TOPOSORT OF THE SINK IS 57 NODES ✓
    tcensus=Ops.CONST,Ops.BUFFER,...,Ops.STORE,Ops.AFTER,Ops.SINK   THE WHOLE GRAPH ✓
    rmap=56:STORE:none:RESHAPE,ADD          THE REALIZE MAP HOLDS THE STORE ✓
    rmpad=rm=False True in=60 out=58,59 tbl=79 rmn=44 rmapn=1
                                             THE RANGE MAP HAS 44 ENTRIES ✓ AND THE
                                             TABLE 79 ROWS ✓ AND THE REALIZE MAP 1 ✓
    sreal=56:1                              THE STORE IS REALIZED ✓
    end_op=Ops.CALL                         **THE SPLIT FIRES** ✓
    kernels=1  k0_op=Ops.CALL               ONE KERNEL AND ITS ROOT IS A CALL ✓

**=> SO "THE MAP IS EMPTY" AND EVERYTHING DOWNSTREAM OF IT WERE THE PROBE's OWN ARENA
✓✓.** The `List.append` reading ✓ is void (the append happened ✓), the
`toposort_nocalls` experiment ✓ is void (the map was never empty ✓), and "the toposort
does not contain the `STORE`" ✓ is void (it does ✓ -- `tsz=57` ✓).

**=> AND THE SPLIT DOES FIRE, AND THE KERNEL GRAPH HAS UPSTREAM's SHAPE:**

    kg=SINK:none:AFTER;AFTER:none:INDEX,CALL;...;END:none:STORE,RANGE,RANGE,RANGE,RANGE;...

**=> THE END's FOUR `RANGE` SRCS AND ITS `STORE` ARE `split_store`'s OUTPUT SHAPE ✓
(`rangeify.py:321-341` ✓) AND THE `PAD`s AND THE `SHRINK`s ARE **GONE** FROM THE KERNEL
GRAPH ✓✓ -- THE CENSUS OF `kg=` IS `ADD:13 MUL:12 CONST:8 RANGE:6 INDEX:4 TRUNCMOD:3
PARAM:3 MAX:3 BUFFER:3 SINK:2 CAST:2 WHERE:1 STORE:1 SQRT:1 RECIP:1 END:1 CALL:1 AND:1
AFTER:1` ✓ **AND NOT ONE `PAD` AND NOT ONE `SHRINK`** ✓✓ -- SO "THE PAD ARM IS INERT" AND
"THE PADS SURVIVE" ARE ALSO THE STALE ARENA ✓✓.**

**=> AND THE PORT IS NOT AT FAULT ✓: EVERY PRODUCTION CALL SITE PASSES THE **MATCHED**
PAIR ✓** -- `shaders/shader-run.bend:226` and `:300` ✓, `shaders/buf-schedules.bend:23` ✓,
`shaders/sched-probe.bend:385` and `:406` ✓ -- ALL
`rr_kernel_graph(O.Found.ar(sk), O.Found.i(sk))` ✓✓. **ONLY THE PROBE's FIVE ROWS READ
`sk` IN `st`'s ARENA ✓, AND THEY ARE NOW FIXED ✓** (`sreal=` ✓ `tsz=` ✓ `tcensus=` ✓
`rmap=` ✓ `rmpad=` ✓).

**=> SO THE NEXT READING IS BACK WHERE THE CHECKLIST SAID IT WAS BEFORE THE PROBE BUG:
THE KERNEL **BODY** IS NOT UPSTREAM's ✓** -- `INDEX=7 WHERE=4 CMPLT=2 SQRT=3` AGAINST
THE PORT's `INDEX=4 WHERE=1 AND=1 SQRT=1` ✓, i.e. THE DISTANCE FIELD IS NOT MATERIALIZED
✓ (upstream realizes it, `indexing.py:267` ✓), SO THE NEIGHBOUR READ IS A REGISTER READ
AND NOT A BUFFERED ONE ✓✓.

**AND THE GRAPH IS STILL ONE KERNEL WHERE UPSTREAM'S IS ONE KERNEL BUT NOT THE SAME
ONE.** The oracle's body has `INDEX=7 WHERE=4 CMPLT=2 SQRT=3`; the port's has
`INDEX=4 WHERE=1 AND=1 SQRT=1` -- the port's distance field is NOT materialized (upstream
realizes it, `indexing.py:267`), so the neighbour read is a register read, not a buffered
one.

## What this folder does not do

* **It does not execute.** The port builds and renders graphs; it makes no device call
  (`runtime/ops_cpu.bend`: "none of them is made"). Every number above is CPython's, except
  the row *structure*, which is the port's. Closing that is separate work.
* **It is not a rasterizer.** No geometry, no coverage, no perspective divide. A fragment
  shader's inputs are buffers, which is why the two coordinate grids are the inputs here.
* **`pad-arg-form.bend` is a measurement, not a gate.** It exists because this folder nearly
  wrote up a port defect that was its own bug: `mxw_pad` takes upstream's `(offset, END)`
  pairs, **not** after-amounts, so `[0,1]` gives a `?` dtype and `[16,17]` gives `f32`. Both
  readings are one line apart and the fold is right in both.

## The ripple: the port's own WGSL, in WebGPU

`shaders/ripple.bend` is the 2-D wave equation as a **port tensor program** and
`shaders/ripple-wgsl.bend` renders it to WGSL with the **port's own WGSL lane**
(`tinybendygrad/renderer/wgsl.bend`), over the port's own scheduler
(`schedule/rangify.bend`) and the port's own lowering passes (`runtime/device.bend`'s
`body_kus`). `shaders/ripple.html` runs that WGSL in the browser's WebGPU and draws the
field on a canvas.

    bin/bend shaders/ripple-wgsl.bend > shaders/out/ripple.wgsl
    python3 -m http.server 8731        # then open http://127.0.0.1:8731/shaders/ripple.html

**THE POINT IS NOT THE WAVE, IT IS THE LANE.** The `@compute` shader the browser runs is
the port's own output: a 16x16 loop nest over four `var<storage,read_write>` bindings, with
the Verlet step, the damping and the drop all spelled by the port. NOTHING IN THE WGSL IS
A COPY OF UPSTREAM's OR OF ANYBODY ELSE's.

**AND EVERY PART OF IT IS A THING THE PORT ALREADY HAS.** The four neighbour reads are
`pad` then `shrink` -- the same trick the shader's `fwidth` uses -- so the port has no
"sample a neighbour" op and does not need one. The drop is `mask.where(1, self)` --
`ew_where` -- so the impulse follows the mouse without a uniform in the kernel.

**THE THREE THINGS THE PAGE HAD TO LEARN, AND THEY ARE ALL THE PORT's.**

| what | why |
|---|---|
| a bool const is `true`, not `1` | upstream's WGSL renders a bool const as `true`/`false` (`wgsl.py:71`) and `1`/`0` IS NOT A BOOL IN WGSL: `(a==0)` does not compile -- "no matching overload for 'operator == (bool, abstract-int)'". MEASURED, on the ripple's gate. |
| the kernel's BUFFERS COME OUT OF THE GRAPH IN AN ORDER NOBODY CHOSE | the store's buffer is first, then the value's -- and the value is a `WHERE` WHOSE CONDITION READS THE MASK, so the mask is named before the two state buffers. The page binds by role and says so. |
| a buffer cannot be a writable storage buffer and a copy source in the same usage scope | "Invalid CommandBuffer is invalid due to a previous error" -- so the compute goes in one command buffer and the ping-pong copies and the display in another. |

**ONE DIVERGENCE FROM THE QUESTION's WGSL, AND IT IS THE PORT's OWN SEMANTICS**: the
question CLAMPS the neighbour (`max(coord.x - 1, 0)`) and the port ZERO-FILLS it, because
a `pad` zero-fills (upstream's `pad` too). So the edge is a Dirichlet boundary and the
waves reflect off it.

### The kernel is uops, and here is the census of them

THE ANSWER TO "IS IT A SHADER REPRESENTED ENTIRELY BY UOPS?" IS **YES FOR THE COMPUTATION
AND NO FOR THE PAGE**, AND BOTH HALVES ARE MEASURED.

    bin/bend shaders/ripple-wgsl.bend census      # the KERNEL GRAPH: 115 ops
    bin/bend shaders/ripple-wgsl.bend scheduled   # the SCHEDULED KERNEL: 106 ops
    .venv/bin/python shaders/upstream-ripple-oracle.py   # UPSTREAM's: 65 ops

THE PORT's OPS ARE UPSTREAM's OPS: the port's `tinybendygrad/uop/ops.bend` is a port of
`tinygrad/uop/ops.py`, and the vocabulary matches -- `CMPLT`, `CMPEQ`, `TRUNCMOD`, `WHERE`,
`INDEX`, `RANGE`, `PARAM`, `BUFFER`, `STORE`, `END`, `CALL`, `AFTER`, `SINK` are the same
names upstream uses.

| op | port's scheduled kernel | upstream's kernel body |
|---|---|---|
| `INDEX` | 8 | 8 |
| `RANGE` | 2 | 2 |
| `WHERE` | 9 | 9 |
| `PARAM` | 4 | 4 |
| `BUFFER` | 4 | 0 |
| `CONST` | 14 | 15 |
| `END` / `STORE` / `SINK` | 1 / 1 / 1 | 1 / 1 / 1 |
| `ADD` | 15 | 11 |
| `MUL` | 9 | 6 |
| `CMPLT` | 9 | 5 |
| `CMPEQ` | 4 | 2 |
| `AND` | 11 | 0 |
| `TRUNCMOD` | 5 | 0 |
| `CAST` | 4 | 0 |
| `SUB` | 4 | 0 |
| **total** | **106** | **65** |

**THE DATA MOVEMENT MATCHES EXACTLY** -- 8 `INDEX`, 2 `RANGE`, 9 `WHERE`, 4 inputs, one
`STORE` -- AND THE PORT SPENDS **41 EXTRA OPS** ON ADDRESS ARITHMETIC AND GATING:
`AND=11`, `TRUNCMOD=5`, `CAST=4`, `SUB=4`, AND FOUR MORE `ADD`, FOUR MORE `CMPLT`, TWO MORE
`CMPEQ`, THREE MORE `MUL`. THE PORT's KERNEL IS **THE SAME COMPUTATION, LESS FOLDED** --
AND THAT IS THE SAME GAP AS THE MISSING GATER (`.agents/TODO.md`'s `wgsl-bridge`, ITEM 3).

THE PORT's `BUFFER=4` AGAINST UPSTREAM's `PARAM=4` IS NOT A DIFFERENCE: THE PORT's KERNEL
HOLDS ITS BUFFERS INSIDE, UPSTREAM's HOLDS ITS INPUTS AS PARAMS.

**AND THE RIPPLE HAS A VALUE GATE NOW, NOT ONLY A CENSUS.** `shaders/ripple-gate.py` RUNS
THE PORT's OWN KERNEL (THE SAME CHAIN THAT RENDERS THE CIRCLE: `shaders/shader-run.bend
ripple` -> C -> `cc` -> run) AGAINST UPSTREAM's OWN VALUES FOR THE SAME FORMULA AND THE
SAME INPUT, ALL 256 CELLS. THE INPUT IS EXACT IN FLOAT32 (MULTIPLES OF 1/32) AND THE TWO
RAMPS ARE DIFFERENT ON PURPOSE, SO A LAYOUT THAT TRANSPOSED THE BUFFER WOULD PUT ONE RAMP
WHERE THE OTHER IS. MEASURED: 256 CELLS, 19 BIT-IDENTICAL, THE WORST RELATIVE DIFFERENCE
IS 1.286e-06 (ABOUT ONE f32 ULP, THE TWO SIDES SUM THE NEIGHBOURS IN A DIFFERENT ORDER),
AND `--plant` (THE PORT's OWN DAMPING, MOVED) GOES RED AT 9.5e-02.

**AND THE PART THAT IS NOT UOPS AT ALL**: the canvas display pass (the vertex and fragment
shaders and the palette), the ping-pong copies, the drop-mask upload, the binding-role map
and the dispatch. THE PORT HAS NO "DRAW A TENSOR TO A CANVAS" LANE, SO THE PAGE WRITES
THAT ONE DISPLAY SHADER BY HAND; EVERYTHING ELSE IN THE `@compute` FUNCTION -- ALL 36 LINES
OF IT -- IS EMITTED BY `renderer/wgsl.bend`'s `render_kernel` FROM THE UOP GRAPH.

### WHY THE PORT's KERNEL IS BIGGER, AND HOW TO SHRINK IT

THE DUMPS ARE THE ANSWER. `bin/bend shaders/ripple-wgsl.bend dump` PRINTS THE PORT's
SCHEDULED KERNEL AS `OP(value)(src,src)`, AND `.venv/bin/python
shaders/upstream-ripple-oracle.py --reshape --dump` PRINTS UPSTREAM's THE SAME WAY, SO THE
TWO LINE UP ROW FOR ROW.

**THE COMPARISON IS LIKE FOR LIKE**: UPSTREAM's ORACLE IS GIVEN THE PORT's PROGRAM --
THE SAME FOUR FLAT (256,) BUFFERS RESHAPED TO (16,16) (`--reshape`) -- SO THE TWO
CENSUSES ANSWER THE SAME QUESTION:

| | port | upstream | delta |
|---|---|---|---|
| arithmetic | **75** | **39** | **+36** |
| structural (`BUFFER`/`CALL`/`RANGE`/…) | 31 | 25 | +6 |
| **total** | **106** | **64** | **+42** |

**AND THE 36 EXTRA ARITHMETIC OPS COME IN THREE NAMED GROUPS**, AND EACH GROUP HAS A
CAUSE AND A FIX:

| the extra | ops | why | the fix |
|---|---|---|---|
| the gate ON THE INDEX | `AND`×11, `CMPLT`×4, `CMPEQ`×2, `SUB`×4 — **21** | the port's `rr_pad.arm` gate is a THREE-WAY CONJUNCTION (`r >= off` & `r < sh` & `r < sh+off`), and it lives ON THE INDEX, so the index carries the whole proof | **UPSTREAM's GATER** (`pm_move_gates_from_index`, `tinygrad/codegen/late/gater.py`): the index becomes `WHERE(valid, idx, 0)` AND THE GATE MOVES ONTO THE VALUE. THE PORT HAS NO GATER YET (THE BOARD's `wgsl-bridge`, ITEM 3) |
| the `% size` WRAP | `TRUNCMOD`×5, `CAST`×4 — **9** | the port POISONS the out-of-range index with `Invalid` AND THEN WRAPS IT `% 256` TO KEEP THE READ IN BOUNDS -- AND THE TWO `CAST`s ARE THERE TO MAKE THE MODULO's OPERANDS THE RIGHT DTYPE | WITH THE GATER, THE INDEX IS **0** WHERE IT IS INVALID, SO IT IS ALWAYS IN BOUNDS AND THE WRAP GOES AWAY |
| the 2-D LOOP | `ADD`×5, `MUL`×4, one `RANGE` — **9** | the port LOOPS OVER TWO AXES AND RECOMPOSES THE FLAT INDEX (`axis1 + 16*axis0`); UPSTREAM KEEPS THE RESHAPE AS A **VIEW** -- ONE FLAT `RANGE`, THE 2-D STRUCTURE SYMBOLIC -- AND ITS INDEX IS THE RANGE ITSELF | THE RESHAPE-AS-A-VIEW CHANGE: THE BIGGEST ONE, AND THE ONE THAT ALSO FIXES THE PORT's `%`/`//` DECOMPOSITION (`schedule/indexing.bend`'s `rr_reshape`) |

**SO THE THREE STEPS, IN ORDER OF WHAT THEY BUY**: (1) THE GATER, 21 OPS; (2) THE WRAP
THAT FOLLOWS FROM IT, 9 OPS; (3) THE RESHAPE AS A VIEW, 9 OPS. THE PORT's KERNEL WOULD BE
ABOUT **67 OPS** AGAINST UPSTREAM's **64**.

**AND ONE OF THE THREE IS ALREADY THE BOARD's NEXT JOB** (`wgsl-bridge`, ITEM 3: "THE
GATER (`pm_move_gates_from_index`) IS ABSENT"). THE OTHER TWO ARE NEW ROWS.

**AND THE RANGE IDs ARE THE SAME CONVENTION WITH THE OPPOSITE ORDER, WHICH IS WORTH
SAYING BECAUSE IT LOOKS LIKE A BUG AND IS NOT**: the port's range with id 0 IS THE SECOND
AXIS AND THE range WITH id 1 IS THE FIRST -- MEASURED BY THE NEIGHBOUR READS, WHICH SHIFT
`cast0` FOR LEFT/RIGHT (`shaders/ripple.bend`'s `rp_left` PADS **AXIS 1**) -- SO THE PORT's
FLAT INDEX IS `axis1 + 16*axis0` AND UPSTREAM's IS `axis0*16 + axis1`, WHICH ARE THE SAME
NUMBER. THE DROP LANDS WHERE THE POINTER IS, IN THE BROWSER, MEASURED.

## The cube: a 3-D OBJECT IN 2-D SPACE, IN A COMPUTE SHADER

`shaders/cube.bend` IS A RAY CASTER AS A **PORT TENSOR PROGRAM** AND `shaders/cube-wgsl.bend`
RENDERS IT TO WGSL WITH THE **PORT's OWN WGSL LANE** -- THE SAME CHAIN AS THE RIPPLE's, IN
`shaders/wgsl-driver.bend`, WHICH BOTH DRIVERS SHARE. `shaders/cube.html` RUNS THAT WGSL IN
WEBGPU AND PAINTS THE IMAGE.

    bin/bend shaders/cube-wgsl.bend > shaders/out/cube.wgsl
    python3 -m http.server 8731        # then open http://127.0.0.1:8731/shaders/cube.html

### THE CAMERA IS ON THE BODY DIAGONAL, AND THE SCREEN IS PERPENDICULAR TO IT

**THE EYE IS AT (ED, ED, -ED) = (4, 4, -4), WHICH IS THE SAME LINE AS THE CUBE's NEAR
CORNER (1, 1, -1)**, SO THE NEAR CORNER IS EXACTLY ON THE OPTICAL AXIS AND THE PICTURE IS
THE CLASSIC CORNER-ON ONE: A HEXAGON WITH THREE FACES MEETING IN ITS MIDDLE. A CUBE SEEN
STRAIGHT ON SHOWS ONE FLAT FACE AND DOES NOT LOOK LIKE A CUBE AT ALL.

**THE SCREEN IS PERPENDICULAR TO THE AXIS, AND THAT IS NOT A DETAIL.** THE FIRST CAMERA's
SCREEN WAS THE PLANE z = -1, WHICH IS PERPENDICULAR TO z AND NOT TO THE AXIS, SO IT SHEARED
THE PICTURE: THE CUBE's NEAR FACE WAS A TRAPEZOID AND THE WHOLE SILHOUETTE SAT IN ONE
CORNER OF THE FRAME (MEASURED, IN A 32x32 MAP). A SHEARED CUBE DOES NOT LOOK LIKE A CUBE.
THE BASIS IS NOW THREE CONSTANT VECTORS -- THE AXIS `a`, THE HORIZONTAL `right` AND THE
WORLD's UP PROJECTED ONTO THE SCREEN, `up` -- AND A PIXEL's RAY DIRECTION IS
`a + u * right + v * up`.

**AND THE LIGHT IS ON THE CAMERA's SIDE.** IT IS AT (0.50, 0.35, -0.79) -- UP AND TO THE
RIGHT AND IN FRONT -- SO ALL THREE VISIBLE FACES (+x, +y, -z) ARE LIT. THE FIRST LIGHT WAS
AT (-0.45, -0.25, -0.85), BEHIND THE CUBE, AND LIT **ONLY THE HIDDEN FACES**: THE SIDE
FACES CAME OUT BLACK AND THE PICTURE WAS A FLAT SQUARE.

**AND THE THREE FACES ARE THREE BANDS OF ONE NUMBER.** THE TINT PER FACE IS 0.20 (x), 0.50
(y) AND 0.80 (z) AND THE DIFFUSE's CONTRIBUTION IS 0.15, SO THE THREE BANDS NEVER OVERLAP
AND THE PAGE's PALETTE CAN TELL THE FACES APART FROM ONE f32. THE FIRST TINTS (0.15, 0.30,
0.45) WITH A 0.55 DIFFUSE OVERLAPPED, AND THE PAGE's TWO-TONE PALETTE PAINTED ALL THREE THE
SAME COLOUR.

**EVERY PART OF IT IS THE PORT's OWN**: THE RAY IS ELEMENTWISE ARITHMETIC (`ew_mul`,
`ew_add`, `ew_sub`, `ew_div`), THE SLAB TEST IS `ew_maximum` AND `ew_neg` (THERE IS NO
`Ops.MIN` IN UPSTREAM EITHER, AND `min(a,b)` IS `-max(-a,-b)`), THE TURN IS SIX
MULTIPLY-AND-ADDS AND `ew_sin` (THE PORT's WGSL LANE RENDERS `sin`), AND THE FACE IS CHOSEN
WITH `ew_where`.

**THE GRID COMES OVER BUFFERS AND NOT FROM THE TENSOR PROGRAM, AND THE REASON IS
MEASURED**: A GRID BUILT IN THE TENSOR PROGRAM DOES NOT REACH THE GPU -- THE PORT's WGSL
LANE ANSWERS `UNHANDLED(Ops.STACK)` FOR A STACK OF CONSTANTS, AND A ONE-ELEMENT BROADCAST
READ COMES OUT WITH AN EMPTY INDEX (`data1_1[]`). THE CIRCLE's C RUNNER FILLS ITS GRID THE
SAME WAY.

### THE PORT DEFECTS THE CUBE FOUND, ALL MEASURED, AND THE ONE THAT WAS REAL

| what | the measurement |
|---|---|
| **A CONSTANT WAS RENDERED IN THE **CONSUMER's** DTYPE AND NOT IN ITS OWN** | **FIXED.** A `5.0` COMPARED AGAINST A FLOAT CAME OUT AS `0` IN THE WGSL, BECAUSE A COMPARISON's DTYPE IS BOOL: `select(alu49, 5.0f, (alu43<0))` WHERE IT MUST BE `(alu43 < 5.0f)`. THE z PLANE's NEAR CONSTRAINT VANISHED AND THE CUBE WAS DRAWN AS THE SILHOUETTE OF AN INFINITE PRISM -- WHICH IS WHY ONLY ITS CORNERS SHOWED. UPSTREAM NEVER READS A BARE CONST: `codegen/__init__.py:352` RUNS `pm_cast_const` ("commit every const still bare so no renderer reads one") AND `UOp.cconst` (`ops.py:612`) IS `UOp(Ops.CAST, src=(const,), arg=dtype)`, SO THE RENDERER SEES A CAST WHOSE DTYPE IS THE CONST's OWN COMMITTED DTYPE AND MATCHES IT WITH `UPat.cvar("c").cast(dtypes.float)` (`cstyle.py:28`). THE PORT's IR KEEPS THE BARE CONST, SO THE SAME INFORMATION IS THE CONST NODE's OWN DTYPE, AND `tinybendygrad/renderer/wgsl_walk.bend`'s `tx0` NOW READS IT. |
| **`bool * f32` IS EMITTED** | WGSL HAS NO SUCH OVERLOAD: "no matching overload for 'operator * (bool, f32)'" -- SO THE PER-FACE TINT IS A `ew_where` AND NOT A MULTIPLY. STILL TRUE, AND THE CUBE AVOIDS IT. |
| **A STACK OF CONSTANTS AND A ONE-ELEMENT BROADCAST READ DO NOT REACH THE GPU** | `UNHANDLED(Ops.STACK)` AND `data1_1[]` -- SO THE COORDINATES AND THE TURN COME OVER BUFFERS. STILL TRUE. |

### THE WGSL LANE HAS A GATE NOW, AND IT IS THE FIRST ONE

**THE WGSL LANE HAD NO GATE AT ALL.** THE CORPUS GATE COMPARES THE PORT's C AGAINST
UPSTREAM's C, AND THE RIPPLE GATE COMPARES THE PORT's **C RUNNER** AGAINST UPSTREAM's
VALUES. NOTHING CHECKED THE WGSL. AND THE WGSL LANE HAD A REAL DEFECT THE OTHER TWO COULD
NOT SEE -- THE CONSTANT ABOVE -- BECAUSE THE C LANE NEVER HAD IT.

`shaders/cube-gate.py` RUNS THE PORT's OWN WGSL **IN WEBGPU** (HEADLESS CHROME) AND
COMPARES ITS 1024 VALUES WITH `shaders/cube-reference.py`, WHICH IS THE SAME RAY CASTER IN
PYTHON WITH NO PORT IN IT. THE PAGE RUNS THE KERNEL, READS THE OUTPUT BUFFER BACK AND POSTS
THE VALUES TO THE GATE; THE ANGLE IS FROZEN (`?ang=0`) BECAUSE A PICTURE OF A MOVING THING
IS NOT A MEASUREMENT.

    .venv/bin/python shaders/cube-gate.py            # PASS / FAIL / DEAD / REFUSED / SKIP
    .venv/bin/python shaders/cube-gate.py --plant    # the gate must go RED

MEASURED: **1024 CELLS, 338 BIT-IDENTICAL, THE WORST RELATIVE DIFFERENCE IS 2.167e-08**
(AN f32 ULP OR TWO: THE REFERENCE IS IN DOUBLE AND THE PORT's DIVISION IS `a * (1/b)` WHERE
THE REFERENCE's IS `a / b`), AND THE PLANT (THE PORT's OWN WGSL, WITH THE CAMERA's SCALE
MOVED) GOES RED AT 1.0e+00.

**AND THE PAGE PUTS ITS OWN NUMBERS IN THE DOM** (`<pre id="rb">`), BECAUSE THE THING THAT
READS A BROWSER PAGE RUNS IN AN ISOLATED WORLD AND CANNOT SEE THE PAGE's GLOBALS.

### THE THREE PORT DEFECTS THE CUBE FOUND, ALL MEASURED

THE ARITHMETIC WAS RIGHT AND THE RENDERER WAS NOT. THE PORT's KERNEL IS CHECKED AGAINST A
REFERENCE, NOT EYEBALLED: THE SAME MATH IN PYTHON, CELL BY CELL, BY THE GATE ABOVE.

## Files

| file | what it is |
|---|---|
| `shader.bend` | the shader, built with the port's own Tensor API, printed as a preorder unfolding |
| `shader-oracle.py` | the same formula in CPython tinygrad — graph lane and value lane |
| `shader-gate.py` | the differ over both lanes, the five verdicts, and the plant |
| `pad-arg-form.bend` | the `pad` argument-form measurement quoted above |
| `upstream-kernel-oracle.py` | upstream's SCHEDULED kernel for this formula -- the census the port's kernel graph has to become |
| `upstream_census.py` | the spy on upstream's own scheduler seam and the census of a uop -- ONCE, for both oracles |
| `upstream-ripple-oracle.py` | upstream's pipeline on the RIPPLE's formula -- the 65-op kernel the port's 106-op kernel is measured against |
| `ripple-gate.py` | the port's OWN ripple kernel against upstream's OWN values, all 256 cells -- and the plant that makes it red |
| `ripple-run.bend` | (inside `shader-run.bend`) the ripple's mode: the port's kernel, its C, and its 256 values |
| `ripple.bend` | the 2-D wave equation as a port tensor program -- four neighbour reads that are `pad` then `shrink` |
| `ripple-wgsl.bend` | the driver that renders it to WGSL with the port's own WGSL lane |
| `ripple.html` | the page: the port's WGSL in WebGPU, the ping-pong, the mouse drop, and the canvas |
| `cube.bend` | the rotating cube as a port tensor program -- a ray caster, a slab test and a turn |
| `cube-wgsl.bend` | the driver that renders it, over the SHARED chain in `wgsl-driver.bend` |
| `cube.html` | the page: the port's WGSL in WebGPU, the coordinates and the turn uploaded, and the canvas |
| `wgsl-driver.bend` | THE CHAIN FROM A PORT TENSOR PROGRAM TO WGSL, ONCE -- the ripple and the cube share it |
| `ku2r.bend` | the bridge from the port's own kernel to the WGSL walk (`wgsl_walk.bend` walks a `List<R>`), with the bool const spelled `true`/`false` |
