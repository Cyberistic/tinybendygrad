# TODO

`172` categories: **62 open**, 110 closed.
`measure:` `awk '/^## Open/,/^## Closed/' .agents/TODO.md | grep -c '^| `'` (open) and `awk '/^## Closed/,/^---$/' .agents/TODO.md | grep -c '^| `'` (closed).
The full history is `.agents/slop/todo-archive-20261125.md` — this file is the board, that file is the evidence.

**No row here is a verdict.** A green claim below is a record of a run on a tree that has
since moved; the only verdict is `.venv/bin/python gates/corpuswitness-gate.py`.

Closed categories keep one row and no prose. Open ones keep the head of their block.

## Open

| category | bar | done | status |
|---|---|---|---|
| `ops-records` | `[###.......]` | 3/10 | **THE RE-VENDOR RESHAPED THE `Op` ENUM AND THREE RECORDS, AND THE PORT IS MIGRATED.** `Op` is 74 and upstream's 74 (`gates/opseven-gate.py`'s two parsers: 0 missing, 0 extra): `EXTERN` (a `ParamArg`) and `NATIVE` (a `NativeInfo`) IN, `CUSTOM`/`CUSTOMI`/`CUSTOM_FUNCTION`/`INS` OUT. `CallInfo` is upstream's five fields and `HCQInfo` is modelled (five, including `skip_wait`); `CallInfo`'s baseline row is GONE from `gates/port-arity.rows`. REMAINING: `CallInfo.grad_fxn` is a `Bool` (a Bend `Data` cannot hold a callable); `NativeInfo.code` is a `String` (no renderer instruction enum); `HCQInfo`'s CONSUMERS are walls; `spec_tensor`'s new `EXTERN` rule is not ported; `gates/opseven.bend`'s row set moved and `gates/opseven-oracle.py` is REFUSED at `Ops.CUSTOM` (its `.py` is another unit's); `port-arity` is PASS over 15 compared records with an EMPTY baseline -- the four records this unit left (`HCConfig` 3v6, `IndexerConfig` 5v10, `Target` 5v6, `YaRNConfig` 4v5) are closed, and `SSMConfig`'s declared row went with them. |
| `mixin-loss` | `[##...]` | 2/5 | **THE LOSS SECTION OF `mixin/op.py` HAD NO PORT AT ALL, AND TWO OF ITS FIVE NAMES ARE NOW GATED 36/36 AGAINST CPython.** `tinybendygrad/mixin/loss.bend` IS A NEW SIBLING FILE and not a section of `op.bend`: `op.bend` is side A and its own header says side B must not touch anything above its `main`, so the file is owned by two units at once. LANDED: `_do_reduction` (op.py:1725) and `binary_crossentropy` (op.py:1731), gated by `gates/mixin_loss-gate.py` -- 36 rows, three lanes (CPython / interpreted / native), NO excluded row, `gates/mixin_loss-mutate.py` five one-token edits of which four move and one control does not. **THE MUTATION TABLE CAUGHT DEAD CODE:** an `mo_arena` re-wrap with a confident comment had survived a green gate, and M1's first draft removed it and the gate stayed green -- `mo_bin` MERGES its operands' arenas, so both are named in one arena whatever their order. THE THREE NOT PORTED, each with a TODO in `loss.bend` naming its blocker: `cross_entropy` (op.py:1785) and `sparse_categorical_crossentropy` (:1760) both reach `_one_hot_along_dim` (:1028) -> `arange` -> **WALL W4** (`_pool` buildable but not checkable, `fold.bend`'s `dt_shape` leaves PERMUTE/EXPAND/PAD/SHRINK/FLIP unanswered); `nll_loss` (:1812) reaches `gather` (:1046), NOT PORTED AT ALL; `allclose` (:1021) reaches `isclose` (elementwise.py:631) -> `abs` (:909) and `isinf` (:611), and NEITHER is a reusable def anywhere in the port (`mo_isfinite` reimplements `isinf` inline for `logsumexp`). `binary_crossentropy_logits` (:1745) needs `logsigmoid`, absent from `elementwise.bend`. |
| `gate-honesty` | `[######....]` | 6/10 | **A GATE THAT EXITS 0 HAVING MEASURED NOTHING.** DONE: `falseclaim-census-gate` (1 AGREE of 241 claims made it green -> SKIP unless AGREE is the largest class), `docnum-census` (the default never ran its own identity -> it does now), `opsref-census` (the PROSE class was UNREACHABLE and it emitted no verdict word), `vendordep-census-gate` (crashed on an absolute path in `gates/specreach-map.rows`; emitted no verdict word), `corpusfresh-gate` (rows spelled `FAIL`/`REFUSED` in a run exiting 0; `--report` exited 0 over a finding). DONE: the two traceback gates exit DEAD (5) via `gatekit.dead_on_raise`, and `dtypeeven-gate` prints ONE word and exits REFUSED (3) for its own precondition. LEFT: (6) `checks/exitcode-census.rows` is stale for every gate whose exit set moved; (7) **109 `Ops.<NAME>` sites over 41 files name an op upstream deleted** (`CDIV`/`CMOD`/`RECIPROCAL`/`FLOORDIV`/`FLOORMOD`/`LOGICAL_AND`/`LOGICAL_OR`); (8) the 3 REFUSED pin gates measure 0 rows; (9) DONE: `gates/realize_graph_census.bend:256,466` matched `KernelInfo` at arity 4 against the port's 6 and the driver was REFUSED, so the gate measured 0 rows; it now reads `ALL PROOFS CHECK` and the gate answers PASS over 1019 rows / 935 matches / 84 declared divergences. THE ROOT CAUSE IS CLOSED BY `gates/port-arity-gate.py`: the port's `KernelInfo` was ALSO a field behind upstream's (`kernel`, ops.py:1304), which nothing in the tree compared, and a Bend record's arity against the Python record of the same name is now a gate over every name the two trees share. (10) **A DRIVER WHOSE RECORD SHAPE WENT STALE IS NOT IN THAT GATE**, and two drivers at this commit carry it: MEASURED with a resolver that scopes `Alias.Name{` through each file's direct imports -- `gates/fold_graph_census.bend` 2 `O.ParamArg` sites at 13 against 12 (its `--check-only` still fails, at `:142`), `gates/rangify-gate.bend` 1 `RG.Eng` at 2 against 3 (still fails, at `:31`). LEFT because a baseline there would bless sites that cannot compile; the instrument it wants is `--check-only` over every gate driver, or a site resolver with per-file scoping and no baseline. **`gates/ops-gate.bend` WAS THE THIRD AND IT IS NOT STALE: MEASURED 2026-12-07, 123 `P.Node{` sites ALL at the port's six fields, 0 `P.Arena{` sites, and `bin/bend gates/ops-gate.bend --check-only` reads `ALL PROOFS CHECK` (bounded, 220 MB). The earlier "260 sites at 4/2, fails at `:102`" was stale in both halves, and it is also why the driver went unwitnessed: `gates/ops-gate.py` now RUNS it -- 342 rows, 64 compared against `oracles/ops-py-upstream.rows` (0 disagreements), 254 pinned in `gates/ops-gate.rows`, 24 declared, and `--plant` moves 7 and 5 rows in the two plants.** |
| `driver-unwitnessed` | `[#.........]` | 1/62 | **61 `gates/*.bend` DRIVERS ARE RUN BY NO `.py` AND NO `.sh`, 35,991 LINES OF ROWS THAT EXIT 0 WHATEVER THEY PRINT.** The population and the order are `.venv/bin/python .agents/slop/opsgate/drivers.py`, which discovers the drivers by `os.listdir` and asks every `.py`/`.sh` under `gates/` and `checks/` whether the basename appears OUTSIDE a comment and OUTSIDE a docstring (docstrings are removed by `ast`+`tokenize`; a `#` test reads `gates/port-arity-gate.py:54` as a caller). 54 are never mentioned at all; 7 are mentioned only in prose. CLOSED: `gates/ops-gate.bend` (3,330 lines, 342 rows) -- the plant moved 7 and 5 rows, so it was WITNESSED by `gates/ops-gate.py` (64 CPython comparisons, 254 pinned, 24 declared) instead of chopped. LEFT: the head of the list is `ops_dsp-gate` 3,858, `symrules-driver` 2,413, `ops_nv-gate` 2,409, `ops_qcom-gate` 1,983, `memory-gate` 1,766, `system-gate` 1,689. EVERY ONE OWES THE SAME TWO MEASUREMENTS BEFORE A CHOP OR A WITNESS: does `bin/bend <driver> --check-only` read `ALL PROOFS CHECK`, and does a one-token plant move a row. A driver the plant cannot move is the `gradient-gate` class and goes; one it moves gets a `.py`. |
| `copy-mass` | `[#........]` | 1/10 | **THE TRACKED TREE CARRIES COPIES, AND THEY ARE BIGGER THAN THE CODE. MEASURED 2026-12-06 IN `wt/chop`, AFTER the one chop below** (`jj file list | grep '^\.agents/slop' | tr '\n' '\0' | xargs -0 cat | wc -l`): `.agents/slop` is **8,242 tracked files / 10,565,614 lines**, and 7,463,540 of those are TEN byte-identical `e2epy/fixtures/*/sandbox/node` copies, with another 1,094,062 in 933 old full-port files under `dotfix|expandfix|ropfix` (`jj file list | grep -E '\.agents/slop/(dotfix|expandfix|ropfix)/' | ...`). OUTSIDE slop, `oracles/fp8fix/oracle.rows` is byte-identical to `oracles/oracle.rows` (**82,978** lines) and `oracles/rebase/baseline.json` to `oracles/baseline.json` (**22,112**). CHOPPED: `.agents/slop/denominator/dup-census.json.BACKUP`, **62,266** lines, sha256 `88cf4751...` = `checks/dup-census.json`, unreferenced (the pre-chop slop figure was 8,243 / 10,627,879). LEFT: the oracle duplicates and the scratch copies -- a copy an instrument WALKS is a population, not a `.bak`, so removing it needs the gate's own re-decision, and the `e2epy` sandbox copies are a test design rather than a duplicate file. |
| `wgsl-cmp` | `[########..]` | 4/5 | **CLOSED: `CMPLT(c, x)` KEPT ITS NON-ZERO CONSTANT.** The rule was right -- `sym_274` folds when `vmin == vmax` -- and the BOUND was wrong: `mm.defines.got` gave a float PARAM an `BndInt` bound, `bnd.lt` has no float/int arm, so `vmin=0 vmax=0` and the comparison folded to `CONST 0`. A float-typed range now bounds as `BndFlt` (`uop/fold.bend`). MEASURED with a probe: `vmin=0 vmax=1`, `sym_274.pat=0`, `sym` answers `norewrite` with `CONST 0.6875` intact. The `NOT(0 < (x - c))` workaround is retired. LEFT: (4) `bool * f32` and (5) STACK/broadcast to the GPU, both `wgsl-bridge`'s. |
| `wgsl-bridge` | `[#...]` | 1/4 | **THE PORT's OWN WGSL LANE HAS NO PATH FROM THE PORT's OWN KERNEL.** THE BRIDGE (`C.KU` -> `W.R`) LIVES IN `.agents/slop/browser/ku2r.bend` -- A SCRATCH FILE -- AND THE DEMO CARRIES A COPY (`shaders/ripple-ku2r.bend`) BECAUSE A DOT-DIRECTORY CANNOT BE IMPORTED (BEND's IMPORT PATHS ARE PLAIN NAMES). FOUR ITEMS: (1) THE BRIDGE IN THE PORT (`tinybendygrad/renderer/`); (2) A BOOL CONST IS `true`/`false` AND NOT `1`/`0` (UPSTREAM's `wgsl.py:71`) -- MEASURED, `(a==0)` DOES NOT COMPILE IN WGSL; (3) THE GATER (`pm_move_gates_from_index`) IS ABSENT, SO A GATED READ IS NOT A GATED LOAD; **AND THE PORT's OWN RENDERER LOSES A NON-ZERO CONSTANT IN A COMPARISON** -- THE CUBE's `max(x, 5.0)` REACHES THE WGSL AS `select(x, 5.0f, (x<0))` (MEASURED, IN THE PORT's OWN `shaders/out/cube.wgsl`), SO THE COMPARISON's CONSTANT IS 0 INSTEAD OF 5.0, THE z PLANE's NEAR CONSTRAINT VANISHES, AND THE CUBE IS DRAWN AS THE SILHOUETTE OF AN INFINITE PRISM (WHICH IS WHY ONLY ITS CORNERS SHOW). UPSTREAM's RULE IS `(m.src[0] < m.src[1]).where(m.src[1], m.src[0])` (`tinygrad/codegen/decomp/op.py:84`) AND THE PORT's `dc_l18.body` LOOKS THE SAME, SO THE LOSS IS UPSTREAM OF IT -- IN THE SYMBOLIC PHASE; AND THE RIPPLE's KERNEL IS **106 OPS WHERE UPSTREAM's IS 65** FOR THE SAME FORMULA (`shaders/upstream-ripple-oracle.py` vs `bin/bend shaders/ripple-wgsl.bend scheduled`): THE DATA MOVEMENT MATCHES (INDEX=8, RANGE=2, WHERE=9, PARAM=4 IN BOTH) AND THE PORT SPENDS **36 EXTRA ARITHMETIC OPS** ON ADDRESS ARITHMETIC AND GATING (AND=11, TRUNCMOD=5, CAST=4, SUB=4, AND+5, MUL+4, CMPLT+4, CMPEQ+2) AGAINST UPSTREAM's 64-OPS KERNEL FOR THE SAME PROGRAM (`shaders/upstream-ripple-oracle.py --reshape`); THE THREE GROUPS AND THEIR FIXES ARE IN `shaders/README.md`'s "WHY THE PORT's KERNEL IS BIGGER"; (4) THE BUFFER ORDER IS THE GRAPH's AND NOBODY CHOSE IT. |
| `recovery` | `[########.......]` | 11/15 | the plan is `.agents/slop/checklist.md`; Phases 0-2 and 4.1 done 2026-11-25 |
| `render-perf` | `[########]` | 6/9 | THE RENDER IS ~25% FASTER OVER THE THREE LANDED CHANGES, AND |
| `decomp-census` | `[#####]` | 3/5 | 39 rows, 23 exact, 16 declared (11 PROMOTION · 2 WALL · |
| `upstream-comments` | `[######....]` | 6/10 | **UPSTREAM'S **COMMENTS **PORTED**, **⇒⇒† AND **THE **AUDIT **SAYS |
| `backward-walk` | `[#########]` | 1/3 | `compute_gradient` + `_deepwalk` LANDED in |
| `turn-cost` | `[######..]` | 6/7 | **THE SHIPPED DAEMON TURN**, AGAINST `ClangRenderer`'s |
| `walkthroughs` | `[######...]` | 6/7 | E2E-PROVES-COMPUTE 1/1  <- runs/e2e/ |
| `clangshim` | `[#######...]` | 7/10 | ONE generated .c, ONE import, ONE cc: |
| `gate-disagree` | `[#########]` | 9/10 | dtype rows 209, 7 disagreements (was 19). +28 `f2f` rows: |
| `dtype-js-abi-gate` | `[#########.]` | 6/10 | **`checks/abi_gate.py` HAD TWO STALE CONSTANTS AND NO |
| `lane-liveness` | `[###########]` | 13/15 | census: the 39 wired lanes tabulated |
| `dup-rows` | `[#########.]` | 8/10 | 10 = census, usb, ops_nv-oracle, ops_nv-port, hcq2, |
| `false-fails` | `[#########]` | 9/10 | The apostrophe guard LANDED (`checks/cites-census.py:394`, |
| `repro-anchor` | `[##........]` | 1/3 | THE FIX I LANDED 2026-10-15 WAS READING **ONE FIFTH** OF ITS OWN **THE HEADLINE IS FIXED AND COMMITTED: `checks/rn-gate.py:143` NAMES `checks/render-gate-oracle.py`, WHICH IS ON DISK, AND `checks/repro-paths.py:64` CARRIES THE ANCHOR `(?<![\w/.])` WITH `classify()` AT `:116`. THE BAR READS 1/3, SO THE ROW IS NOT CLOSED.** |
| `ledgerdrift` | `[#####.....]` | 1/3 | DISPATCHED UNIT 2026-10-15. `.agents/TOOLS.md` names **367** paths |
| `shapecensus` | `[####......]` | 1/3 | DISPATCHED UNIT 2026-10-15. **226 instruments / 244 rows**, |
| `UNPUSHED-DELETES` | `[#####.....]` | 1/3 | **LOUDER THAN THE PUSH BLOCKER, AND FOUND BY THE `unpushed` UNIT.** |
| `stale-ref` | `[####......]` | 1/3 | MEASURED over the tracked tree: **103 sites read a remote-tracking ref; |
| `corpus-MIXTURE` | `[#####.....]` | 1/2 | **THE 31/2/34 READING IS NOT A MEASUREMENT OF ONE TREE, AND EVERY NUMBER I **THE MIXTURE IS NOW REFUSED BY THE GATE ITSELF (`checks/differ.py:2057` `substrate_bad()`, `:2071`). THE ROW'S SECOND ITEM IS NOT NAMED IN ITS OWN BLOCK, SO IT IS NOT CLOSED.** |
| `digest-residue` | `[##########]` | 2/3 | **AFTER MY `f62666ad6`, THE DIGEST PINS 387 INPUTS AND COVERS |
| `comment-cut` | `[#######.]` | 7/8 | **THE **PORT's **COMMENT **MASS **IS **CUT **BY **THE |
| `nn-laws` | `[##........]` | 1/3 | **LAWS ARE THE RIGHT MECHANISM FOR PART OF THIS, BUT THE SPEC IR CANNOT |
| `nn-layers` | `[#######...]` | 3/7 | THE LAYERS LAND, AND ONE OF THEM FOUND A REAL DEFECT IN A FILE IT DOES |
| `five-units` | `[#####.....]` | 2/5 | FIVE UNITS, AND THE HEADLINE IS NOT A NEW DEFECT BUT A CORRECTION TO ONE. |
| `nn-path` | `[####......]` | 2/4 | **TWO REAL DEFECTS ON THE CONV2D PATH, LANDED, AND BOTH UNITS REFUTED A PRIOR |
| `freshness-reach` | `[###.....]` | 1/3 | **A GOVERNING DOCUMENT'S CLAIM WAS HALF FALSE WHILE IT LIVED, AND THE |
| `commit-recipe-race` | `[##]` | 2/3 | **THE PRESCRIBED COMMIT RECIPE SWEEPS 40 OF 40 TRIALS UNDER A RACE, AND THE HAZARD |
| `substrate-break` | `[###]` | 2/4 | **THE COMMITTED TREE DID NOT COMPILE, AND THE TREE'S OWN GATES SAID SO BY REFUSING **BOTH NAMED BREAKS ARE FIXED AND COMMITTED: `uop/weak.bend:262-263` CARRIES THE `unbase`/`sbase` LINES, `tinybendygrad/extra/datasets/` IS 11 TRACKED FILES, AND `bin/bend tinybendygrad/mixin/op.bend --check-only` AND THE SAME FOR `nn/pool.bend` BOTH READ `ALL PROOFS CHECK` (2026-12-05, WITHIN-LIMITS). THE BAR READS 2/4, SO THE ROW IS NOT CLOSED.** |
| `ops-rule1-family` | `[##]` | 2/3 | **FOUR `match`-ON-A-CALL SITES IN ANOTHER UNIT'S IN-FLIGHT `uop/ops.bend` POISONED THE **THE FOUR SITES ARE REPAIRED AND COMMITTED (`uop/ops.bend:4981`, `:5073`, `:5081` ARE `.of` DEFS AND NO `match Char.is_digit` REMAINS) AND `launch_dims` READS `DONE(p3)` AT `uop/ops.bend:3574`; `mixin/op.bend --check-only` READS `ALL PROOFS CHECK`. THE BAR READS 2/3, SO THE ROW IS NOT CLOSED.** |
| `argmax-ported` | `[####]` | 3/4 | **THE RECIPE IS PORTED AND VERIFIED; THE GRAPH IS REFUSED WITH THE MEASUREMENT.** |
| `item-ported` | `[###]` | 3/4 | **`Tensor.item` IS PORTED TO THE EDGE THE PORT CAN REACH, AND THE WALL IS NAMED.** |
| `brief-citation-error` | `[##]` | 2/3 | **I ASSERTED A MEASUREMENT I HAD NOT MADE, IN A WORKER'S BRIEF, AND IT PROPAGATED. THIS |
| `mo-at-forward` | `[####]` | 3/4 | **`mo_at` COUNTED THE INDEX FROM THE END, SO EVERY RANK>=2 KEEPDIM REDUCE AND EVERY **`mo_at` IS FIXED IN THE COMMITTED TREE (`tinybendygrad/mixin/op.bend:228` ANSWERS `n - len(ds)`); `mo_squeeze` HAS A ROW ON BOTH SIDES (`op.bend:1493`, `gates/mixin-op-oracle.py:191`) AND `mo_reduced` IS REACHED BY THE `val_mean0*` ROWS (`op.bend:1546-1559`). THE PLANT WAS NOT RE-RUN, SO THE ROW IS NOT CLOSED.** |
| `verdict-hunt` | `[##]` | 2/3 | **NO BOUNTY WIN, AND A REAL UPSTREAM BUG IN THE #1182 FAMILY -- IN THE OPPOSITE |
| `safe-ts-trust-gap` | `[##]` | 2/3 | **THE LEAN SIDE IS CLOSED, SO THE TRUST GAP IS THE 1,573 LINES IN FRONT OF IT.** |
| `mnist-e2e` | `[###]` | 3/4 | **AN END-TO-END MNIST RUNS ON THE BEND DEVICE AND AGREES WITH CPython -- AND IT COSTS |
| `exec-apply` | `[###.]` | 3/4 | **THE APPLY REWRITE: **THE **GRAPH'S SHAPE** NOW MATCHES CPYTHON's.** |
| `exec-wa` | `[##]` | 2/5 | **W-A -- THE AFFINE EXPRESSION: **ONE MISSING RULE**, NOT A MISSING MODULE.** |
| `cite-class` | `[#########]` | 4/5 | **FOURTEEN UPSTREAM CITATIONS IN `uop/ops.bend` WERE WRONG BY TWO |
| `cite-slice` | `[######...]` | 3/5 | **THE 603 ARE THE CLASS, AND THE SLICE THAT IS NOT `runtime/**` |
| `upstream-suite` | `[###.........]` | 3/3 | **THE UPSTREAM SUITE IS BEING PORTED ONE FILE AT A TIME, **BAR 3/3 AND THE ROW STAYS OPEN: ITS OWN BLOCK NAMES `nest_by_factor` (`divandmod.py:51-65`) AS NOT DONE AND A REAL GAP AGAINST UPSTREAM'S OWN TEST.** |
| `load-census` | `[####.....]` | 4/7 | the ledger, the guard, the retrospective and the starvation sweep are DONE; 3 are OPEN and are NOT this unit's files (`loadwatch.py`, `baseline.json`) |
| `claimaudit` | `[####......]` | 1/3 | AN ADVERSARIAL RE-AUDIT OF THE ORCHESTRATOR'S OWN COMMITS, and it found |
| `onespelling` | `[##........]` | 1/3 | THE CLASS AS AN INSTRUMENT, WITH A CONTROL THAT EARNED ITS KEEP. |
| `onespelling-precision` | `[##........]` | 2/3 | **A CENSUS OF 254 FINDINGS NOBODY HAD READ IS NOT A MEASUREMENT, |
| `target-census` | `[###......]` | 3/6 | `gates/target-census-gate.py` ANSWERS `VERDICT PASS -- 0 of 4 claims failed` (2026-12-05): `type Target` IS DECLARED ONCE, AT `tinybendygrad/helpers.bend:2720`, AND `uop/ops.bend:613` READS `H.Target`. THE BAR'S 6 IS NOT RECONSTRUCTIBLE FROM THE BLOCK, SO THE ROW IS NOT CLOSED. |
| `target-roundtrip` | `[##.......]` | 2/7 | THE ROUND TRIP NOW TYPES: `bin/bend gates/target-roundtrip.bend --check-only` READS `ALL PROOFS CHECK` (2026-12-05, WITHIN-LIMITS). THE BAR'S OTHER FIVE ITEMS ARE NOT NAMED IN THE BLOCK. |
| `paramarg-spec` | `[##]` | 2/3 | **THE PORT's `ParamArg` IS MISSING **UPSTREAM's **13th **FIELD** (`spec`). **CORRECTED 2026-12-06: IT WAS A SUBSTITUTION, NOT AN OMISSION, AND IT IS LANDED -- see the section.** |
| `fold-graph-arity` | `[##]` | 2/3 | **`gates/fold_graph_census.bend` **IS **BROKEN **AND **THE **FIX **CHANGES |
| `wk-eval-oracle` | `[##]` | 2/3 | **`gates/wk-eval-oracle.py` **IS **THE **CPYTHON **HALF **OF **THE **SAME |
| `untracked-oracle-fragments` | `[##]` | 2/3 | **`oracles/probe-su.bend` **AND **`oracles/probe-targetparse.bend` |
| `e2e-fixture-render-kernel` | `[##]` | 2/3 | **`checks/.e2e-fixture/{f64/emit-f64,portexec/emit-mm}.bend` **THE TWO FIXTURES IT NAMES NOW COMPILE: `bin/bend checks/.e2e-fixture/f64/emit-f64.bend --check-only` AND THE SAME FOR `portexec/emit-mm.bend` BOTH READ `ALL PROOFS CHECK` (2026-12-05, WITHIN-LIMITS). `checks/e2e.py` STAGE 3 NOT RE-RUN.** |
| `spec-pattern-vs-body` | `[##]` | 2/3 | **A **RULE **WHOSE **MATCH **TEST **IS **IN **THE **BODY **INSTEAD **OF |
| `ledger-pop` | `[#######.]` | 7/8 | **THE **FIVE **UNOWNED **ROWS **THE **GATE **REPORTED **WERE |

| `shader-pad-lane` | `[###############.]` | 14/16 | the plan is `.agents/slop/shader-pad-lane/PLAN.md`; **THE SHADER RENDERS A CORRECT CIRCLE THROUGH THE PORT's OWN COMPILER** (`centre=1.0000 corner=0.0000 partial=95`, AND THE GATE CHECKS IT) |
| `exec-run` | `[####..]` | 2/3 | **A GRAPH BUILT WITH THE PORT's TENSOR API NOW RUNS: `gates/exec-gate.py` is PASS 13/13 over (2,3)@(3,2) = 58 64 139 154 and its backprop `dA = 15 19 23` twice, both through `schedule()` -> `cstyle` -> `Cpu.compile` -> `jit_loader` -> `Cpu.exec`; the plant (A[0] 1 -> 9) moves `out0`/`out1`.** THE TWO ENDS ARE `runtime/device.bend`'s `build_sink` (C + one byte size per argument) and `run_kernel` (upstream's `CPUProgram` in upstream's order). NOT CLOSED: (1) `dB` is WRONG -- `3 7 3 7 3 7` against `5 5 7 7 9 9`, because the port's `tn_mul` broadcasts IMPLICITLY where upstream's `_broadcasted`/`_broadcast_to` (movement.py:128) materialises an EXPAND the gradient can sum, measured by the same graph WITHOUT the REDUCE answering `RESHAPE 3x2`; (2) ONE ADAM STEP runs from `nn/optim.bend`'s own defs but its `up` reads `0x3f65296d` against CPython's `0.894955`, a 1.1e-4 gap with the F32 literals and `op_1mb` ruled out; (3) `Ops.DETACH` reaches the renderer as `UNHANDLED` -- upstream's "remove DETACH/CONTIGUOUS_BACKWARD" (prepare.py:207) has no runnable body, which is why the wd = 0 term is absent rather than built. |

## Closed

| category | done | status |
|---|---|---|
| `no-txt` | 3/3 | generators, NOT files: `helpers-tc-gate.sh` `$GT.py` -> |
| `amd-dsl-census` | 9/9 | 9 census CLASSES retired, 3 left: `MSG_TEXT` 26 · |
| `cstyle-census` | 9/9 | 425 rows, 3 lanes, rc=0 (WAS 361, AND 358 BEFORE THAT). |
| `runtime-lane` | 10/10 | **THE **`runtime/` **LANE's **COMMENT **MASS **CUT **AND |
| `table-files` | 10/10 | **THE **TABLES **LEAVE **THE **COMMENT **BLOCKS.** **⇒⇒† AND |
| `spec-as-laws` | 9/9 | python-to-bend  [###.......] 5/96  (0 defs outstanding) |
| `proofs` | 34/34 | oracle-green     [#####.....] 5/5 |
| `dtype-js-abi` | 3/3 | `runtime/dtype.js` read `p.fst`/`p.snd` against a record |
| `dtype-js-abi4` | 3/3 | ABI-4 **REPAIRED IN THE TREE**, 3 lines, no net line |
| `mut-REQUEST` | 0/0 | 31 MOVED / 5 THEOREM / 0 REQUEST |
| `false-zeros` | 0/0 | 0 unmarked (was 14) across 21 records |
| `row-reader` | 3/3 | formats F1/F2/F3, 39 pairs, 0 keys lost |
| `arena-aliasing` | 8/8 | 1100 read sites audited, 1 DEFECT fixed (+2 rows), |
| `ops-python-exec` | 9/9 | the EXECUTOR census, 153 fixtures x 2 lanes, rc=0. |
| `stack-sslot` | 1/1 | `Prog.stack.at` read each STACK src's arena |
| `arena-array` | 10/10 | THE VALUE ARENA IS ONE `Array<Elem>` (`cfb5b90e5`, |
| `gates-sweep` | 10/10 | `/tmp/sweep.sh` is FOREIGN and NON-COMPLIANT (shell, |
| `exitcodes` | 3/3 | **MEASURED, THE EXIT CONTRACT DECIDED, AND THE INSTRUMENT PROMOTED AND GREEN.** |
| `rn-phantom-exact` | 3/3 | THE CLASS IS EXACTLY 3, AND A UNIT FOUND A LARGER FINGERPRINT BESIDE IT. |
| `malformed-trees` | 3/3 | **THREE MALFORMED TREES, NOT ONE -- VERIFIED.** MEASURED 2026-10-17: |
| `dictkeyed` | 3/3 | **A DICT KEYED BY PATH CANNOT REPRESENT A DUPLICATE PATH ENTRY, SO THE |
| `index-arm-duplicate` | 4/4 | **A PASS WHOSE COUNT IS MEASURED WITH A DATATYPE THAT CANNOT HOLD |
| `no-txt-green` | 3/3 | **rc=0, AND IT WAS TWO SEPARATE CAUSES, NOT ONE.** (1) The 3 hard |
| `gate-DIVERGENCE` | 3/3 | **`gate` DIVERGES BY ONE CHILD, AND MY OWN PREMISE WAS WRONG ON THE UNIT.** |
| `lin-DIVERGENCE` | 3/3 | **`lin` DIVERGES BY EXACTLY ONE NODE, NOT ~42** -- the `9,50c9,49` hunk |
| `loop-REFUSAL` | 3/3 | **`loop` IS NEITHER A PORT GAP NOR A CORRECT REFUSAL -- IT IS A STALE HARNESS |
| `unaccounted-states` | 3/3 | **THE SUMMARY HAS NO ROW FOR FOUR STATES THIS RUN ACTUALLY PRODUCED.** |
| `substrate-coverage` | 3/3 | **A DIGEST THAT OMITS THE SUBJECT OF THE COMPARISON IS A PIN ON THE |
| `corpus-GREEN` | 2/2 | **VERIFIED BY ME AT 2026-10-18T21:22:18Z: `graphs-agree=33`, |
| `oracle-selfcheck` | 3/3 | **A RED LIGHT ON A GREEN ROAD: THE PIN IS RED FOR A REASON THAT NO LONGER |
| `census-rc` | 3/3 | **THE SAME FAILURE AS `oracle-selfcheck`, NOT AN INDEPENDENT ONE** -- |
| `immovable-denoms` | 3/3 | **SEVEN SUMMARY ROWS CARRY A DENOMINATOR TYPED IN CODE, SO THEY CANNOT |
| `driver-coverage` | 3/3 | **TWO DRIVERS THE RUN EXECUTES WERE NOT IN THE DIGEST, AND A GREP CENSUS |
| `comment-cut-runtime-nn-mixin` | 9/9 | **THE **COMMENT **CUT** **ON **THE **runtime/ **nn/ **mixin/** |
| `comment-decay-restored` | 3/3 | **A SWEEP THAT DELETES A FILE MAKES A LATER RESTORE INVISIBLE TO |
| `substrate-head` | 3/3 | **A DIGEST WITH NO COMMIT IN IT CANNOT BE COMPARED TO A TREE.** |
| `repro-ran` | 3/3 | **THE REPRO RUNS, AND THE DIFFERENCE IS SOLVED BY RE-TAKING IT, WHICH |
| `dw3-guard` | 4/4 | **THE `dw >= 3` MATMUL ARM, AND THE MOST IMPORTANT FINDING OF THE PAIR IS THAT |
| `all-three-green` | 3/3 | **2026-10-20T20:40Z: THE CORPUS IS GREEN, REPRODUCIBLE, **AND CURRENT** -- |
| `refused-is-3` | 4/4 | **ELEVEN SITES PRINTED `REFUSED` AND EXITED 2, AND THE CLASS IS NOW CLOSED.** |
| `exitcode-census` | 3/3 | **A NEW TRACKED GATE THAT FOUND 23 REAL DEFECTS, AND IT IS GREEN BECAUSE |
| `index-disarmed` | 2/2 | **THE ARMED-INDEX HAZARD WAS LIVE AND IS NOW CLOSED, AND THE SHAPE IS |
| `nn-rows-vacuous` | 4/4 | **THE NN LAYERS NOW HAVE A COMPARER, AND **EVERY ONE OF THE 31 ROWS CAN GO RED** -- |
| `corpus-witness-stale` | 3/3 | **THE CORPUS WITNESS IS STALE, AND THE TREE'S OWN INSTRUMENTS SAY SO IN TWO INDEPENDENT |
| `imagenet-distance` | 3/3 | **THE MEASURED DISTANCE TO *"RUN IMAGENET USING BEND"*, RE-TAKEN 2026-10-26. THE CHAIN |
| `nn-rows-gate` | 4/4 | **THE NN LAYERS HAVE A COMPARER, AND **THE HOLE IN IT IS CLOSED**: A DELETED ROW |
| `mixin-op-red` | 3/3 | **A TRACKED GATE WAS RED AT HEAD ON 11 ROWS, AND THE ELEVEN ARE NOW CLOSED.** MEASURED |
| `oracle-two-copies` | 3/3 | **THE GATE'S CPython ORACLE WAS A COPY UNDER `.agents/slop/` AND A SECOND COPY SAT |
| `mo-squeeze-row` | 4/4 | **THE THIRD CALL SITE OF `mo_at` NOW HAS A ROW THAT GOES RED, SO TWO OF THE THREE ARE |
| `corpus-stale-fix` | 3/3 | **THE `mo_at` FIX MOVED THE SUBSTRATE, THE WITNESS WENT STALE, AND THE TREE'S OWN |
| `mixin-op-corrected` | 3/3 | **A CLAIM OF MINE DID NOT SURVIVE RE-MEASUREMENT, AND IT WAS WRITTEN DOWN IN THE LEDGER |
| `verdict-outside-repo` | 3/3 | **THE VERDICT IS DECIDED BY A BINARY OUTSIDE THE REPOSITORY, AND A `--verdict` LANE |
| `mixin-op-closed` | 3/3 | **THE WALL THAT `mo-squeeze-row` NAMED HAS FALLEN, AND THE ELEVEN HAVE BEEN CLOSED -- |
| `corpus-green-again` | 3/3 | **THE CORPUS IS GREEN, REPRODUCIBLE **AND** CURRENT AGAIN, WITH THE `mo_at` FIX IN THE |
| `bend-upgrade-38` | 3/3 | **THE PROJECT WAS ON BEND `v2.0.38` (SUPERSEDED BY `bend-upgrade-39` BELOW), AND EVERY PI… |
| `bend-upgrade-39` | 3/3 | **THE PROJECT IS ON BEND `v2.0.39`, AND EVERY PIN THAT NAMES THE COMPILER MOVED WITH |
| `argmax-graph` | 4/4 | **THE GRAPH-LEVEL `argmax` IS BUILT AND GREEN, AND THE BLOCKER WAS **TWO BUGS**, NOT |
| `imagenet-loader` | 4/4 | **THE IMAGENET LOADER IS NO LONGER A STUB: ALL THREE DEFS ARE REAL.** |
| `verdict-lane` | 4/4 | **THE FIRST INSTRUMENT THAT CHECKS THIS PORT'S PROOFS AGAINST THE LEAN-VERIFIED |
| `rand-census-expired` | 3/3 | **A GATE'S CLAIM EXPIRED BECAUSE A FIX WORKED, THE GATE WAS UPDATED, AND THE UPDATE |
| `keepdim-dedup` | 3/3 | **THE PORT HAD *TWO* IMPLEMENTATIONS OF THE KEEPDIM TARGET -- ONE RIGHT AND ONE WRONG |
| `nn-rows-complete` | 4/4 | **THE NN LAYERS' VERIFICATION IS COMPLETE: **31 OF 31 ROWS CAN NOW GO RED** -- AND |
| `backward-pass` | 4/4 | **THE BACKWARD PASS HAS FIVE OF ITS PIECES, AND THE FIVETH -- `gr_21` -- IS GATED |
| `backward-holes` | 3/3 | **BOTH NAMED HOLES BELOW THE BACKWARD PASS ARE NOW ADDRESSED, AND THE FIRST WAS A |
| `repro-diff-poison` | 3/3 | **A NAME `cmd_repro` WRITES WAS NOT DECLARED, AND IT POISONED THE CORPUS'S CENTRAL |
| `repro-subject-verdict` | 3/3 | **TWO RUNS THAT MEASURED DIFFERENT SUBJECTS WERE REPORTED AS *FAIL*, WHICH READS AS |
| `exec-broadcast-max` | 3/3 | **THE BROADCAST LANE AND THE `max` LANE ARE FIXED, AND NEITHER WAS WHAT IT LOOKED |
| `exec-e2e-instrument` | 3/3 | **THE INSTRUMENT THAT MEASURES THE EXECUTOR WAS DEAD, AND WRONG IN THREE WAYS AT ONCE, |
| `pins-exempt-rows` | 3/3 | **A PIN THAT EXEMPTS A ROW FROM THE COMPARISON IS NOT A PIN, IT IS AN EXEMPTION -- AND |
| `exec-conv-lane` | 4/4 | **THE BEND EXECUTOR IS NOW 1:1 WITH UPSTREAM's OWN INTERPRETER ON THE WHOLE EXECUTOR |
| `comment-is-a-hypothesis` | 3/3 | **A CAUSE NAMED IN A COMMENT IS A HYPOTHESIS, AND THIS TREE HAS NOW MEASURED THAT |
| `exec-seams-trace-only` | 3/3 | **THE PORT's FAST DEVICES EXIST AS PORTS AND THEIR SEAMS ARE *TRACE-ONLY* -- **THAT |
| `exec-fast-lane` | 3/3 | **A MNIST FORWARD PASS IN THE PORT's OWN LANGUAGE RUNS IN 0.17 s (THE JS LANE) OR 0.46 |
| `exec-cpu-seam` | 3/3 | **THE PORT's OWN `CPU` DEVICE NOW COMPILES AND RUNS A KERNEL, AND ITS C IS BYTE- |
| `exec-devlane` | 3/3 | **THE PORT's `Device` LANE HAS EVERY STAGE AND NOTHING DRIVES THEM -- AND THE GAP IS |
| `exec-linrender` | 3/3 | **THE PORT's OWN ARENA REACHES THE PORT's OWN RENDERER: UPSTREAM's KERNEL, BYTE FOR |
| `exec-devmap` | 4/4 | **THE PORT's OWN `Device` LANE: STAGES **4-9** ARE MEASURED AND GREEN, AND STAGES |
| `exec-rmap` | 4/4 | **THE RANGE MAP: **5 OF 11** ENTRIES AGREE, **0 MISSING**, AND **ALL SIX |
| `PUSH-BLOCKED` | 3/3 | **RESOLVED 2026-10-18T00:17Z: THE PUSH SUCCEEDED.** The corrupt commit |
| `vz-absent-oracle` | 4/4 | FOUND BY THE `actionable` UNIT AS A BYSTANDER, and it is a |
| `rn-recoverable` | 4/4 | MEASURED 2026-10-17 by a dispatched unit, and IT CORRECTED MY OWN |
| `const-identity` | 7/7 | **THE PORT's CONSTANT IDENTITY DIVERGES FROM UPSTREAM's IN BOTH |
| `render-derive` | 10/10 | **744 `py=` CELLS WERE TRANSCRIPTIONS, AND THE FIX IS NOT TO |
| `cite-slice2` | 5/5 | **THE 78 WERE A CLASS, AND THE CLASS IS 1 -- AND THE 1 IS |
| `cite-runtime` | 5/5 | **THE OTHER HALF OF THE 603 IS `runtime/**`, AND IT IS 0.** |
| `cite-slice4` | 5/5 | **THE `.bend`-TO-`.bend` LINE POINTERS ARE 17 FILES AND |
| `no-arrow` | 1/1 | **THE U+21D2 CHARACTER IS GONE FROM THE WHOLE TREE, AND IT IS |
| `ops-python-render` | 1/1 | ``` |
| `wire-pair-control` | 1/1 | ``` |
| `pin-tree-oracle` | 1/1 | ``` |
| `arange-ucache` | 1/1 | ``` |
| `elf` | 20/20 | ``` |
| `unfalsifiable` | 4/4 | the four headline numbers, each with plant+disarm |
| `Progress:` | 5/5 | - [x] **SUB-1** `substrate-check.sh` keeps half 1 (size first, verdict second). VERIFIED |
| `difftxt-contract` | 3/3 | ``` |
| ``checks/*.sh`` | 9/9 | · `.agents/slop/shells/` |
| `two-spellings` | 4/4 | A NEGATIVE RESULT, WHICH IS THE POINT. Three defects found 2026-10-16 were |
| `gatespop-root-spell` | 3/3 | **THE ONE-SPELLING FIX, MEASURED, BUILT, AND THEN REFUSED ON THE |
| `sweep-population` | 3/3 | **THE SWEEP'S POPULATION IS A NAMING SUFFIX -- AND THE CLAIM I BUILT ON IT |
| ``session-instruments` | 20/20 | ` · `corpus-current  [###.........] 3/3` · `ledger-debt  [##........] 2/4` |
| ``link-buf` | 10/10 | ` · `link-plant  [##########] 8/8` · `link-oracle  [#########.] 26/26` · `link-consumer [… |
| ``ops-python-count` | 9/9 | ` · `ops-python-plant  [#########] 9/9` |
| ``port-edits` | 22/22 | ` · `instruments  [##########........] 10/14` · `corpus-current  [####........] 4/4` |
| `x86-derive` | 9/9 | 774 LITERAL `py=` cells -> 0 in `renderer/isa/x86.bend`. |
| `specfold-lane` | 3/3 | **A **LANE **THAT **EXHIBITS `d4160980e`'s **DIVERGENCE **EXISTS, **AND **IT **GOES **RED… |
| `pin-cite-false-positives` | 5/5 | **THE **GATE **REPORTED **516 **CITATIONS **THAT **HOLD |
| `absence-class` | 5/5 | **THE **CENSUS **HAD **NO **CLASS **FOR **A **CITATION **WHOSE |
| `decode-numbers-js` | 3/3 | **THE DECODE'S 2,814 NUMBERS ARE PARSED IN JS NOW, AND THE WALL CLOCK |
| `wgsl-perf` | 10/10 | THE WGSL TURN IS ~25x FASTER (24,862 ms -> ~1,000 ms): THE FOLD WAS 84% OF IT AND WAS A KAHN… |
| `target-plant` | 9/9 | `gates/target-census-gate.py --plant` -- SIX ARMS, EACH CAUGHT. A SECOND RECORD; A DIFFERENT FIELD ORDER (THE SILENT ONE); A DROPPED FIELD; A RENAMED FIELD; A BARE `Target` IN `ProgramInfo.target`; AND THE RECORD DECLARED ONCE IN THE WRONG FILE. |

---

## Open categories, in full

### render-perf  `[########]` 6/9

render-perf     [########] 6/9          THE RENDER IS ~25% FASTER OVER THE THREE LANDED CHANGES, AND
                                         **THE **DECIMAL **COUNT **IS **THE **BIGGEST **OF **THEM**
                                         (44dce3f52, **⇒⇒† AND **THE **PAIRED **MEDIAN **0.8587**
                                         **AGAINST **A **NOISE **FLOOR **OF **0.9427**).
                                         THE THREE: **THE **INDENT **IS **A **TABLE **OF **LITERALS**
                                         (d93deb9b6), **80 **`String.concat`** **CALLS **BECOME
                                         **`++`** (4ec516fc7), **AND **THE **DIGIT **COUNT **IS **A
                                         **CHAIN **OF **COMPARISONS **AGAINST **THE **POWERS **OF **TEN**
                                         (44dce3f52) -- **⇒⇒† AND **THE **STRING **WORK **IS **DOWN
                                         **FROM **0.81 ms **TO **0.15 ms **A **TURN**.
                                         **⇒⇒† AND **THE **CORPUS **CERTIFICATE **IS **GREEN **ON **THE
                                         **NEW **SUBSTRATE** (38/38, 340/340 repro, witness PASS,
                                         **ON **`61d46bff7`**).
                                         **⇒⇒† AND **AND **THE **TARGETS **THAT **ARE **OUT**, **ALL

*…27 more lines in the archive.*

### decomp-census  `[#####]` 3/5

decomp-census   [#####] 3/5          39 rows, 23 exact, 16 declared (11 PROMOTION · 2 WALL ·
                                         1 UNBUILT · 2 FINDING), rc=0. THE 11's STATED CAUSE WAS
                                         FALSE (`UOp.__init__`/`_broadcasted` are not the
                                         inserter; `ElementwiseMixin._broadcasted`,
                                         mixin/elementwise.py:24-32 is) -- corrected in 3 files.
                                         282 entries, ONE measured TARGET multiset
                                         (`u32 263, i64 17, i32 2`), asserted every run; the
                                         hand-written SIX-pair table it replaced read
                                         `u32 263, i64 14, i32 5` and COULD NOT BE CHECKED.
                                         `deleted()` is no longer a COUNT on `lg1`:
                                         `witnesses()` MEASURES ZERO alternative witnesses.
                                         **A CAST'S `ADt` IS IN THE TOKEN (`OP/NSRC[TARGET]`)
                                         AND 12 OF 13 MUTATIONS THAT BREAK ONLY IT MOVE A ROW.**
                                         Mutation moved 27/38; 6 of the 11 and all 5 other

*…1 more lines in the archive.*

### upstream-comments  `[######....]` 6/10

upstream-comments [######....] 6/10      **UPSTREAM'S **COMMENTS **PORTED**, **⇒⇒† AND **THE **AUDIT **SAYS
                                         **HOW **MUCH **OF **UPSTREAM'S **REASONING **THE **PORT **CARRIES**:**
                                         **2,406 **UPSTREAM **COMMENT **BLOCKS**, **⇒⇒† AND **495 **PORTED**
                                         **(21.2% **OF **THE **2,339 **SCORED**)**, **⇒⇒† AND **1,618
                                         **`GAP-NO-CITATION`**, **97 **`GAP-CITED-NO-REASONING`** (A **STAMP**),
                                         **129 **`GAP-DIFFERENT-REASONING`**, **⇒⇒† AND **AND **THE **PORT
                                         **CARRIES **1,557 **COMMENT **BLOCKS **OF **ITS **OWN** (⇒⇒† AND **IT **IS
                                         **NOT **A **TRANSCRIPT**)**. **⇒⇒† AND **THE **RATE **IS **WILDLY
                                         **UNEVEN**: `schedule/multi.py` 30/36, `schedule/rangeify.py` 30/49,
                                         **⇒⇒† AND **`mixin/op.py` 2/99, `renderer/x86.py` 1/126 (⇒⇒† AND **THE
                                         **PORT **CITES **`x86.py` **62 **TIMES **BY **`symbol=`** **AND **CARRIES
                                         **1 **OF **ITS **126 **COMMENT **BLOCKS**)**.
                                         **⇒⇒† AND **THE **BIGGER **FINDING **IS **THE **PORT'S **OWN
                                         **CITATIONS**: **THE **AUDIT **FOUND **103 **BAD** (72 **OUT-OF-RANGE**),

*…15 more lines in the archive.*

### backward-walk  `[#########]` 1/3

backward-walk   [#########] 2/3      THE SHAPED-EDGE REDUCE LANDED (`670e480fa`): `g1` went
                                        `RESHAPE[MUL/6,STACK/1]` -> `RESHAPE[RESHAPE/6,STACK/1]`,
                                        `sh_g1`/`sh_w1n` `:0:` -> `:4:1x1x2x2`; CPython measured
                                        (`gw=(1,1,1,2,1,2)`) and the oracle is FD-checked
                                        (`tstep-oracle.py`, rel 1.2e-5). Remaining: the metadata
                                        pass. `compute_gradient` + `_deepwalk` LANDED in
                                        `mixin/gradient.bend`. **15/15 rows AGREE with
                                        CPython**, headline `walk_row=MUL/2 ADD/2 ADD/2 |
                                        grads_n=6` == `oracle_dag_walk` +
                                        `oracle_dag_grads_n`. 72 pre-existing rows
                                        BYTE-IDENTICAL. `plant_reverse` moves 7 rows,
                                        `plant_noguard` moves 3, TWO DISARMS move 0 --
                                        and `plant_noguard` LEAVES `walk_grads_n` AT 6,
                                        which is the measured reason the row is a
                                        signature and not a count.
                                        `.agents/slop/BACKWARD-WALK.md`,
                                        `.agents/slop/backward/walk-{row.txt,plant.md}`,
                                        `walk-mutate.sh`. G-1..G-8 appended at
                                        bend2-constraints.md 24665+.

*…2 more lines in the archive.*

### turn-cost  `[######..]` 6/7

turn-cost       [######..] 6/7      **THE SHIPPED DAEMON TURN**, AGAINST `ClangRenderer`'s
                                         0.12-2.54 ms. **MEASURED ON THE 782-UOP WIRE, WITH
                                         CLOCKS **INSIDE** THE DAEMON** (`PARITY.md` §136):
                                         wall **3.97 ms** = read 0.73 (MOSTLY THE CALLER's WAIT)
                                         + **decode 0.99** + **render 2.26** + ~0.99 (THE CALLER's
                                         ROUND TRIP), **THE PORT's OWN SHARE IS 82%**.
                                         **§137 CUT THE **RENDER** BY 13%** (THE OP EQUALITY:
                                         A 75-ARM CHAIN BECAME ONE COMPARISON PER LITERAL), AND
                                         THE **WHOLE TURN** IS **0.9432**. `same C: True`.
                                         **§138 CUT THE **DECODE** TWICE**: **(a)** THE WIRE WAS
                                         SPLIT **TWICE** -> ONE EFFECT, ONE SPLIT, TWO LISTS IN A
                                         `Data` TYPE (VERDICT **0.8526**); **AND (b)** EVERY
                                         PAYLOAD FIELD RE-SPLIT THE PAYLOAD -- 258 PRELUDE
                                         `String.split` CALLS A TURN -> **113** (VERDICT

*…67 more lines in the archive.*

### walkthroughs  `[######...]` 6/7

walkthroughs    [######...] 6/7      E2E-PROVES-COMPUTE 1/1  <- runs/e2e/

### clangshim  `[#######...]` 7/10

clangshim       [#######...] 7/10    ONE generated .c, ONE import, ONE cc:
                                        **324 bindings -> 308 laws -> 305 LINKED ->
                                        290 CALLED**, each step measured twice.
                                        Stage 3 falsifiable row 8/8, with the plant
                                        (set 0/5/7 -> get 0/5/7) AND its paired
                                        disarm (5 twice -> 5). Stage 1 one
                                        function. Stage 4 all 19 drops attributed.
                                        **Not a device runtime: E2E-PROVES-COMPUTE
                                        is still 1/1 and these are signatures that
                                        link and return values.**
                                        See `.agents/slop/clangshim/CLANGSHIM.md`.
                                        S-1..S-14 appended at bend2-constraints.md
                                        24580+.

### gate-disagree  `[#########]` 9/10

gate-disagree   [#########] 9/10    dtype rows 209, 7 disagreements (was 19). +28 `f2f` rows:
                                        the whole float-decomp region, previously UNREACHABLE
                                        from `main` and therefore ungated for a whole session.

### dtype-js-abi-gate  `[#########.]` 6/10

dtype-js-abi-gate [#########.] 6/10  **`checks/abi_gate.py` HAD TWO STALE CONSTANTS AND NO
                                        DECLARATION; it now runs, and its red is 2 clusters.**
                                        **`parents[2]` -> `parents[0]`** (right only at
                                        `.agents/slop/abi/`, 3 levels down; `57d0fc387`
                                        moved the file up two and repointed every CITATION
                                        while carrying both CONSTANTS). **`checks/abi.json`
                                        WAS DELETED, not misplaced**: `371cc64c9` ("sweep:
                                        3,603 FILES DELETED") removed
                                        `.agents/slop/abi/abi.json` (441 lines) two commits
                                        BEFORE the move -- so the slop->checks move carried
                                        nothing, it found nothing to carry. Restored
                                        BYTE-EXACT (`46db02f2`, one blob for its whole
                                        life) and verified against the CALLER, not just for
                                        existence: 0 shape errors, all 9 generated-body

*…42 more lines in the archive.*

### lane-liveness  `[###########]` 13/15

lane-liveness   [###########] 13/15  census: the 39 wired lanes tabulated
                                       LIVE/RECORDED/TAUTOLOGICAL; repair pass:
                                       **38 of 39 now run both sides; 31 of those 38
                                       compare values that CAN differ; 7 print
                                       BYTE-IDENTICAL stdout (1,408 of 7,917 shared
                                       rows) and `rebase-gate.py` now SAYS SO on every
                                       run; 1 lane still compares ZERO rows
                                       (`dtype.bend`, a PORT defect).**
                                       6-lane census matrix: 5 ARMED, 1 DISARMED
                                       (`dtype-gate.py`). 5-lane repair matrix: 5 ARMED.
                                       See `.agents/slop/LANE-LIVENESS.md` (census) and
                                       `.agents/slop/revive/REVIVE.md` (repair).
                                       L-1..L-11 at bend2-constraints.md 23557+,
                                       V-1..V-13 appended at 24347+.

### dup-rows  `[#########.]` 8/10

dup-rows        [#########.] 8/10   10 = census, usb, ops_nv-oracle, ops_nv-port, hcq2,
                                       llvmir, tc_ptx, fold-dup, fold-93, guard. 8 CLOSED
                                       or CLASSIFIED, 2 need a `.bend` edit this unit must
                                       not make. 78 live lane texts / 39 ports: 11 of 78
                                       texts carried a duplicate, 48 measurements lost,
                                       RECONCILES 130 = 82 cont + 0 `=` + 48 dup. usb FIXED
                                       (75 -> 0, oracle-only, 0 names renamed, port bytes
                                       unmoved). **ops_nv ORACLE FIXED 27 -> 0** (see
                                       NVDUP below), so the tree now reads 21 and RECONCILES
                                       103 = 82 cont + 0 `=` + 21 dup.
 nv-backends     [##########] 10/10  `runtime/ops_nv.bend` + `runtime/ops_nvme.bend`, and
                                       THEIR GATES. **THE BRIEF SAID `ops_nv.bend` WAS "0 LINES" AND IT
                                       WAS A 94-LINE TOMBSTONE** -- a comment header describing a body
                                       that commit `564733bed` deleted BY ACCIDENT (a 1378-file

*…36 more lines in the archive.*

### false-fails  `[#########]` 9/10

false-fails     [#########] 9/10     The apostrophe guard LANDED (`checks/cites-census.py:394`,
                                       `(?<![\w`])'([^']{4,})'`) and PASSED the bar: on one frozen
                                       snapshot it retired 16 FAIL rows and silenced 0 PASS rows
                                       (M=0 < N=16), so it is not REFUTED. Every REFUSED guard
                                       keeps its measured N/M in
                                       `.agents/slop/residual/REPORT.md`. Of the 51 NEW FAILs,
                                       30 are FALSE (23 FALSE-SHAPE, 7 FALSE-SUBJECT), 19 are
                                       TRUE-STALE and 2 are TRUE -- both of those corrected
                                       (51 -> 49). The immovable pair: `WITHIN-LIMITS` (absent
                                       from the file -> false FAIL) and `ARTIFACTS-FRESH` (present
                                       -> true PASS) have IDENTICAL SHAPE and OPPOSITE verdicts.

### repro-anchor  `[##........]` 1/3

repro-anchor [##........] 1/3      THE FIX I LANDED 2026-10-15 WAS READING **ONE FIFTH** OF ITS OWN
                                       POPULATION, and a dispatched unit found the proof. Removing the
                                       SUFFIX SET was right and stands; the **ANCHOR** was never
                                       right. `REF`'s `(?:^|\s)` requires the path to start a line or
                                       follow whitespace, and **MARKDOWN WRITES A PATH IN BACKTICKS** --
                                       so the character before it is a backtick, not a space. Same
                                       for `"..."` in Python: `checks/rn-gate.py:74` spells
                                       `ORACLE = [".agents/slop/xd1/render-gate-oracle.py", "--gate"]`
                                       and that oracle is **ABSENT from disk, ABSENT from HEAD, and
                                       its whole `.agents/slop/xd1/` DIRECTORY IS GONE**. **A LIVE
                                       GATE NAMES AN ORACLE THAT DOES NOT EXIST**, invisible to the
                                       instrument whose whole subject is that paths must exist.
                                       MEASURED over the same 543 reports: named **716 -> 3473**
                                       (**4.9x**), dangling **108 -> 434**, **LOST: NONE** (a strict

*…38 more lines in the archive.*

### ledgerdrift  `[#####.....]` 1/3

ledgerdrift [#####.....] 1/3      DISPATCHED UNIT 2026-10-15. `.agents/TOOLS.md` names **367** paths
                                       (denominator: 1,637 backtick spans in the committed file, byte-equal
                                       to the worktree); **235 present, 132 absent**, **1 of the 132 is an
                                       INSTRUMENT**: `.agents/slop/xd1/render-gate-oracle.py`, invoked by
                                       literal at `checks/rn-gate.py:74`, absent from disk and HEAD --
                                       **the same defect `repro-anchor` found independently.** The other
                                       131 are prose. **THREE CONTRADICTIONS FOR ONE DENOMINATOR, all
                                       stated plainly:** `TOOLS.md`'s header says 164/169/85; its own
                                       generator's `toolsledger/paths.tsv` says 160/173/96; `AGENTS.md`
                                       says 153/180. **AND THE GENERATOR ITSELF IS A WRONG INSTRUMENT**:
                                       `.agents/slop/toolsledger/extract.py:29-32` resolves every token against ONE base (the repo
                                       root), but the ledger does not write paths from the root
                                       (`uop/ops.bend` means `tinybendygrad/uop/ops.bend`), so re-running
                                       it as written keeps reporting drift that IS NOT DRIFT. The unit

*…8 more lines in the archive.*

### shapecensus  `[####......]` 1/3

shapecensus [####......] 1/3      DISPATCHED UNIT 2026-10-15. **226 instruments / 244 rows**,
                                       enumerated by `rglob("*.py")` over `checks/` (72) + `gates/`
                                       (154) -- no document's list contributes a row. Classified:
                                       **acceptable 41, neutral 110, NOT ACCEPTABLE 93 of 244.**
                                       Confirmed FIXED: `LIVE_UNITS` (`:768` is the tombstone),
                                       `gates-pop.py HOMES` (an AST measurement at `:1504`),
                                       `verdicts.py PROSE` (my 2026-10-15 fix, confirmed present).
                                       **STILL PRESENT: `artefacts_ok()`'s `present` arm is
                                       `D.glob("*.txt")` at `checks/differ.py:1131`** even though
                                       `MISSING`/`UNEXPECTED` now run off `declared()` -- **the same
                                       population, two mechanisms, in one function.** The unit also
                                       caught `gates/rng_graph_census-gate.py:104-106` **commenting
                                       "THE TWO DISCOVERY RULES ... Eleven is `grep -c` (MEASURED) ...
                                       Neither is typed from a table of rows" while typing

*…8 more lines in the archive.*

### UNPUSHED-DELETES  `[#####.....]` 1/3

UNPUSHED-DELETES [#####.....] 1/3  **LOUDER THAN THE PUSH BLOCKER, AND FOUND BY THE `unpushed` UNIT.**
                                       MEASURED 2026-10-17 over the **49-commit** range
                                       `52d77134b..c0795853a`: **THREE pins files are ON
                                       `origin/master` AND ABSENT FROM LOCAL `HEAD`** -- confirmed
                                       directly:
                                       `gates/oracleblind.rows`, `gates/assertlit.rows`,
                                       `gates/falseclaim.rows`. **THEY EXIST ON DISK, BUT GIT'S INDEX
                                       HOLDS `e69de29b` (the EMPTY blob) FOR ALL THREE, so they are
                                       UNTRACKED and a commit right now would DELETE THEM FROM THE
                                       TREE.** And one is a **REQUIRED INPUT of a live gate**:
                                       `gates/oracleblind-census.py:118` sets
                                       `REPORT = HERE / "oracleblind.rows"`. **AND I MIS-STATED WHY, VERIFIED AND CORRECTED 2026-10-17:**
                                       `02329daf`'s OWN MESSAGE NAMES ALL THREE --
                                       *"LIVE WORK AND ARE **NOT** IN THIS COMMIT*: gates/assertlit.rows,

*…21 more lines in the archive.*

### stale-ref  `[####......]` 1/3

stale-ref [####......] 1/3      MEASURED over the tracked tree: **103 sites read a remote-tracking ref;
                                       EXACTLY ONE obtains the remote's state from git rather than from
                                       the ref cache -- and it is a GitHub ACTION, not an instrument.**
                                       Split: **SELF-REFRESHING 1 · STALE-CITATION 35 (34%) · SOUND 29 ·
                                       MENTION 38.** **`gates/git-massdelete-gate.py` `mode_push` IS THE
                                       TEMPLATE**: it takes the sha from git's pre-push stdin, so it is
                                       STRUCTURALLY IMMUNE without fetching. **A STALE CITATION THAT
                                       REACHED A TRUE VERDICT**: `UPSTREAM-PIN.md:22` says `59 commits
                                       ahead`; true when taken, now **212 commits behind** the pinned
                                       sha and **271** behind `upstream/master` -- the LABEL rotted
                                       while the number looked current. **`duptree/REPORT.md:36` cites
                                       `origin/master is 52d77134b` -- AND `TODO.md` PROVES THAT WAS THE
                                       CACHED VALUE** while `ls-remote` said `473d7ce98`; cache and
                                       remote agree TODAY, which is exactly why it is invisible. The

*…5 more lines in the archive.*

### corpus-MIXTURE  `[#####.....]` 1/2

corpus-MIXTURE [#####.....] 1/2  **THE 31/2/34 READING IS NOT A MEASUREMENT OF ONE TREE, AND EVERY NUMBER I
                                       QUOTED THIS SESSION IS AFFECTED.** MEASURED 2026-10-18T20:32Z by
                                       calling `checks/differ.py`'s OWN `substrate_bad()` in-process (no
                                       compile): **`substrate-start=a842e832` but
                                       `substrate-end=7f84fd3d` -- "THE SUBSTRATE MOVED WHILE THE RUN WAS
                                       IN FLIGHT, so `D/` holds a MIXTURE of two substrates and no
                                       artifact set here describes one thing."** `checks/differ.py`
                                       itself was modified at **20:29:01Z** and the summary rewritten at
                                       **20:32** -- **THE GATE MOVED WHILE THE RUN WAS IN FLIGHT.** A
                                       dispatched unit's replay identifies the moved member exactly:
                                       **1 of the 156 declared inputs**, `checks/differ.py`, and
                                       restoring that one member's sha folds the digest back to
                                       `a842e832` exactly. **SO: `graphs-agree=31` IS A COUNT OVER
                                       ARTIFACTS FROM TWO TREES, AND 10 OF 17 PINS ARE INDEPENDENTLY

*…6 more lines in the archive.*

### digest-residue  `[##########]` 2/3

digest-residue [##########] 2/3  **AFTER MY `f62666ad6`, THE DIGEST PINS 387 INPUTS AND COVERS
                                       `tinygrad/*.py` 213/213 -- CONFIRMED. THE RESIDUAL GAP IS
                                       NAMED AND SMALL.** Correctness inputs **387 of 389 = 99.5%**;
                                       whole-run coverage by file count is **387 of ~1351 ~ 29%**.
                                       Two UNCOVERED drivers, both named: **`.agents/slop/
                                       graphcmp-dbg.bend`** (run by `graphcmp.py:3021`) and
                                       **`.agents/slop/graphcmp-empty.bend`** (`differ.py:903`'s
                                       `else` branch, which IS TAKEN -- the comment claiming it was
                                       deleted is now FALSE). **A GREP CENSUS MISSED THE FIRST
                                       ENTIRELY AND INVENTED FOUR PHANTOM DRIVERS FROM
                                       DOCSTRINGS.** **`bin/bend` RESOLVES TO
                                       `references/bend/bend2/main.ts`: PHYSICALLY IN THE REPO,
                                       VERSIONED NOWHERE (`git ls-files references` = 0), so the
                                       digest pins a 5-LINE POINTER and not the 93-FILE POINTEe --

*…5 more lines in the archive.*

### comment-cut  `[#######.]` 7/8

comment-cut        [#######.] 7/8      **THE **PORT's **COMMENT **MASS **IS **CUT **BY **THE
                                         **RULE **AND **THE **RULE **HAS **FOUR **DEFECTS **THAT
                                         **THE **CUT **FOUND**, **AND **EVERY **ONE **OF **THEM
                                         **IS **A **CLASS **ANOTHER **UNIT **ALSO **FOUND** **AND
                                         **REPAIRED**.
                                         **THE **RULE** (`AGENTS.md:16`, **`.agents/slop/comments/RULE.md`**):
                                         **A **COMMENT **EARNS **ITS **PLACE **IN **ONE **OF
                                         **THREE **WAYS** -- **DIFFERENCE** (**WHAT **THE **PORT
                                         **DOES **THAT **UPSTREAM **DOES **NOT**, **NAMING **THE
                                         **UPSTREAM **LINE**), **WEIRD** (**WHY **SOMETHING **LOOKS
                                         **WRONG **BUT **IS **NOT**), **MEASURED** (**THE **NUMBER
                                         **THAT **JUSTIFIES **THE **CODE**). **EVERYTHING **ELSE
                                         **IS **NARRATION** **AND **NARRATION **IS **WHAT **GETS
                                         **CUT**.

*…260 more lines in the archive.*

### nn-laws  `[##........]` 1/3

nn-laws [##........] 1/3   **LAWS ARE THE RIGHT MECHANISM FOR PART OF THIS, BUT THE SPEC IR CANNOT
                                       YET STATE THE LAWS -- AND THE PROOF GATE IS ALREADY RED.**
                                       MEASURED 2026-10-19. `LAWS.bend` holds **35 laws, BY NAME**:
                                       `reshape_preserves_numel`, `permute_preserves_numel`,
                                       `flip_preserves_numel`, `pad_numel_is_the_new_shape`,
                                       `shrink_numel_is_the_new_shape`,
                                       `stack_numel_is_the_leading_axis_times_the_operands`,
                                       `reduce_numel_divides_by_the_reduced_axes`,
                                       `broadcast_is_elementwise_max`, the ALU decompositions
                                       (`neg_is_mul_by_minus_one` ... `mulacc_is_add_of_mul`),
                                       `store_matches_its_buffer`, `max_dim_idempotent`,
                                       `zip_max_idempotent`. **A LAW IS AN EQUATION PROVED BY
                                       REFLEXIVITY BETWEEN A CLAIM IN `spec/tinyspec.tex` AND THE CODE
                                       THAT EMITS IT** -- `LAWS/alu.bend`'s own header: *"the spec's

*…26 more lines in the archive.*

### nn-layers  `[#######...]` 3/7

nn-layers [#######...] 3/7     THE LAYERS LAND, AND ONE OF THEM FOUND A REAL DEFECT IN A FILE IT DOES
                                       NOT OWN. `tinybendygrad/nn/layers.bend` (64 defs, 613 lines,
                                       `ALL PROOFS CHECK` -- WARM, not COLD) and
                                       `tinybendygrad/nn/pool.bend` (573 lines, same). **BOTH
                                       PREMISES OF THE BRIEF WERE WRONG AND FINDING THAT OUT IS THE
                                       RESULT.** (1) `relu` WAS ALREADY BUILT at `tensor.bend:774`;
                                       `nn_relu` is a NAME ONTO IT, not a second copy. (2) **`mixin/op.bend`
                                       SIDE B IS EMPTY** -- `:1523` is that file's LAST line, so
                                       `conv2d` had nothing to wait on and was built in `layers.bend`.
                                       (3) **THERE IS NO POOL OP, UPSTREAM OR HERE**: the whole `Ops`
                                       enum (`tinygrad/uop/__init__.py:13-97`) has **0** lines
                                       mentioning pool, and `grep -rn "MAXPOW2|AVGPOW2" tinygrad/` = **0
                                       hits** -- **pooling in this tinygrad is a DECOMPOSITION**, so a
                                       pool could not be "a UOp call missing an op".

*…32 more lines in the archive.*

### five-units  `[#####.....]` 2/5

five-units [#####.....] 2/5   FIVE UNITS, AND THE HEADLINE IS NOT A NEW DEFECT BUT A CORRECTION TO ONE.
                                       **1. `ropfix` -- THE `tn_rop.perm` CANDIDATE IS CORRECT AND PROVEN,
                                       AND ITS BLAST RADIUS IS MEASURED AS ZERO.** Candidate diff
                                       (114 lines, `patch --dry-run` clean, `ALL PROOFS CHECK`) on
                                       `sum(-1)` over `(2,4,3)`: CPython `(2,4)` · BEFORE `(4,3)` ·
                                       AFTER **`(2,4)`**, control axis `[0]` unmoved, and
                                       `[0,2]` `(3)` -> `(4)`. Its graph becomes CPython's
                                       `REDUCE(PERMUTE(RESHAPE(...)),(ADD,1))`.
                                       **BLAST RADIUS: `ZERO OF 34 CORPUS GRAPHS CAN CHANGE** --
                                       `graphcmp.bend` makes **1** `T.tn_*` call (`tn_wrap_uop`)
                                       and **0** `T.tn_rop` calls, every graph being built
                                       node-for-node. **SO THE CORPUS IS 34/34 GREEN *WHILE THIS
                                       DEFECT IS LIVE*, AND ITS GREENNESS IS NOT EVIDENCE EITHER
                                       WAY.** NOT LANDED: `mixin/op.bend`'s `norm0` row moves

*…56 more lines in the archive.*

### nn-path  `[####......]` 2/4

nn-path [####......] 2/4  **TWO REAL DEFECTS ON THE CONV2D PATH, LANDED, AND BOTH UNITS REFUTED A PRIOR
                                       CLAIM WHILE CONFIRMING THE DEFECT.** (1) **`nn_dot.xshape`
                                       USED A HEAD DROP WHERE CPYTHON USES A TAIL SLICE.**
                                       `List.drop` (`references/bend/bend2/base.bend:993`) IS A HEAD
                                       DROP -- MEASURED `drop([2,4,3],1) = [4,3]`, `drop([2,4,3],2) = [3]` --
                                       and `List.take` (`:984`) is its complement, so **`take(xs, k)` IS
                                       `xs[:k]`** and the tree's own `uop/fold.bend:485 drop_last` is
                                       the same idiom. **NO ARGUMENT VALUE TURNS A HEAD DROP INTO A
                                       TAIL DROP**, so the prior unit's "one argument" fix was REFUTED
                                       -- and its OWN report says its control replaced the whole TERM
                                       with a literal, so that control never proved the rule either.
                                       FIXED with a new `nn_tail_drop` (2 lines) and the port's OWN
                                       rows now move from **`<EMPTY>`** to CPython's answers:
                                       `dot_2d` -> `2,4`, `dot_1d` -> `2`, `linear` -> `2,10`, and

*…31 more lines in the archive.*

### freshness-reach  `[###.....]` 1/3

freshness-reach [###.....] 1/3  **A GOVERNING DOCUMENT'S CLAIM WAS HALF FALSE WHILE IT LIVED, AND THE
                                       UNIT CAUGHT IT.** `AGENTS.md` claimed *"13 FRESHNESS INSTRUMENTS,
                                       0 REACHABLE FROM ANY SURFACE ... `.github/workflows/` HAS 9 FILES
                                       AND 0 NAME A GATE"*. **MEASURED: 10 workflows, and `edge-gates.yml`
                                       DOES NAME THE CHAIN** -- `edge-gates.yml:96` -> `gates/edge-runner.py`
                                       -> `checks/gatesweep.py` -> the 13 -- and it landed 16h36m AFTER
                                       the census was taken (`ac186c3d9`), so the census was never
                                       re-run. **THE CLAIM IS GONE FROM `AGENTS.md` NOW (the concurrent
                                       session rewrote it), so there was nothing left to correct; the
                                       finding is kept here as the record.**
                                       **BUT THE CHAIN IS SEVERED AT ONE NODE**: `gates/edge-trace.rows:6`
                                       READS `checks/gatesweep.py OVER-BUDGET SKIP MEASURED-30.31s`, so
                                       **THE REACHABILITY IS REAL AND THE EXECUTION IS NOT.** And the
                                       census's own predicate is BYTE CONTAINMENT -- **a COMMENT IS

*…16 more lines in the archive.*

### commit-recipe-race  `[##]` 2/3

commit-recipe-race   [##] 2/3  **THE PRESCRIBED COMMIT RECIPE SWEEPS 40 OF 40 TRIALS UNDER A RACE, AND THE HAZARD
                                       FIRED ON ME.** MEASURED 2026-10-22 at HEAD `a50ec806e`, instrument
                                       `.agents/slop/idxrace/idxrace.py` (Python, throwaway repo, no `bend`, no
                                       corpus, no network). **THE INCIDENT: MY OWN COMMIT `64169355a` CARRIED 866
                                       DELETIONS ACROSS 5 PATHS -- INCLUDING `tinybendygrad/device.bend` (441 LINES, A
                                       SUBSTRATE FILE) AND THREE `.agents/slop/linkbuf/` TOOLS (422 LINES) -- BECAUSE
                                       THE RECIPE WAS `PARENT=$(git rev-parse HEAD); git read-tree "$PARENT"; git add;
                                       git commit`, AND ANOTHER UNIT COMMITTED BETWEEN THE `rev-parse` AND THE
                                       `commit`.** THE COMMIT'S TREE WAS THE OLD TREE, SO IT REVERTED 5 PATHS AND
                                       DELETED 4 OF THEM. **`git show --stat` CAUGHT IT** (which is why `AGENTS.md`
                                       mandates it), AND THE CONCURRENT SESSION **RE-LANDED IT ON TOP** (`4f189e21c`:
                                       *"RE-LAND of fa8d62f01 -- a concurrent commit REVERTED IT, and the remedy is to
                                       re-land, never to reset"*) WITHOUT BEING ASKED. **THE BYTES ON DISK WERE NEVER
                                       TOUCHED** (`git read-tree` without `-u` does not touch the working tree), so

*…13 more lines in the archive.*

### substrate-break  `[###]` 2/4

substrate-break      [###] 2/4  **THE COMMITTED TREE DID NOT COMPILE, AND THE TREE'S OWN GATES SAID SO BY REFUSING
                                       RATHER THAN ANSWERING.** MEASURED 2026-10-22T07:4xZ: `gates/nn-rows-gate.py`
                                       ANSWERED **REFUSED (3)** ON THE LIVE TREE, NAMING `uop/ops.bend:8951` -- AND A
                                       SECOND AGENT INDEPENDENTLY MEASURED THE SAME THING AT 04:16Z WITH A
                                       **DIFFERENT** ERROR, BECAUSE **THE BREAKAGE MOVED UNDER IT.** ISOLATING IT:
                                       `git archive HEAD tinybendygrad` INTO A SCRATCH AND RUNNING `--check-only`
                                       SHOWED **HEAD'S PORT DID NOT COMPILE.** TWO BREAKS, BOTH COMMITTED: **(1)
                                       `uop/weak.bend:395` `wk_derived` BUILT A 6-FIELD `F.Derived` WHILE
                                       `uop/fold.bend:688` `Derived` HAS 8 FIELDS (`dt, shape, dev, addr, base,
                                       unbase, sbase, ended`) -- INTRODUCED BY `0e9a93435` (THE COMMIT THAT ADDED THE
                                       `unsharded_base`/`storage_base` FAMILY), WHICH ADDED THE TWO FIELDS AND NEVER
                                       UPDATED `weak.bend`. **THE ERROR ONLY SURFACED WHEN THE FILE WAS *IMPORTED*,
                                       NOT WHEN IT WAS CHECKED ALONE** -- SO `fold.bend --check-only` SAID `ALL PROOFS
                                       CHECK` WHILE `mixin/op.bend --check-only` SAID THAT IT EXPECTED A `Derived`

*…11 more lines in the archive.*

### ops-rule1-family  `[##]` 2/3

ops-rule1-family     [##] 2/3  **FOUR `match`-ON-A-CALL SITES IN ANOTHER UNIT'S IN-FLIGHT `uop/ops.bend` POISONED THE
                                       WHOLE SUBSTRATE, AND I REPAIRED THEM IN THE WORKING TREE WITHOUT COMMITTING THE
                                       FILE.** MEASURED 2026-10-22T07:35Z: `ops.bend:8951` `match Char.is_digit(c):`
                                       -- BEND RULE 1, A MATCH CANNOT SCRUTINISE A COMPUTED VALUE -- AND THE ERROR
                                       POISONED **EVERY** FILE THAT IMPORTS `uop/ops.bend` (`ops.bend`, `fold.bend`,
                                       `mixin/op.bend`, `mixin/movement.bend`, `mixin/rand.bend`, `tensor.bend`,
                                       `nn/layers.bend`, `nn/pool.bend`, `nn/item.bend` -- 9 OF 9 FAILED `--check-
                                       only`), **AND BEND REFUSES TO EXECUTE A PROGRAM WHOSE IMPORTED PROOFS FAIL**,
                                       SO THE SUBSTRATE WAS DEAD FOR EXECUTION. **IT WAS A FAMILY, NOT ONE SITE:
                                       FIXING ONE MOVED THE ERROR TO THE NEXT.** THE FOUR SITES WERE `fs.sp.dim.digit`
                                       (:8951), `fs.step` (:9045), `fs.step.io` (:9050) AND `fs.sz.go` (:9068). **THE
                                       REPAIR IS THE PORT'S OWN IDIOM: A `.of` DEF THAT TAKES THE `Bool` AS A
                                       *PARAMETER* AND A CALLER THAT COMPUTES IT** -- `pm_r_tag_m.of` (ops.bend:4429)
                                       AND `pm_sub_m.of` (ops.bend:4454) ARE THE SAME SHAPE -- WHICH ALSO KEEPS THE

*…9 more lines in the archive.*

### argmax-ported  `[####]` 3/4

argmax-ported        [####] 3/4  **THE RECIPE IS PORTED AND VERIFIED; THE GRAPH IS REFUSED WITH THE MEASUREMENT.**
                                       `tinybendygrad/nn/argmax.bend` IMPLEMENTS UPSTREAM'S `Tensor.argmax` RECIPE
                                       (`tinygrad/mixin/op.py:863-887`) ON A LIST, AND **THE TIE-BREAKING RULE IS A
                                       CONSEQUENCE OF THE FORMULA** (`arange(n,0,-1)` IS `[n..1]`, SO `idx[j]` IS `n -
                                       j` AT A MAXIMUM, SO `idx.max` PICKS THE SMALLEST `j` AMONG THE MAXIMA -- THE
                                       FIRST OCCURRENCE) RATHER THAN AN ASSERTION ABOUT IT, WHICH IS WHY THE TIE ROWS
                                       CAN BE CHECKED. **6 OF 6 ROWS GREEN ON THE COMMITTED TREE PLUS THE `weak.bend`
                                       FIX, AND `ALL PROOFS CHECK`; AND THE `want` VALUES ARE UPSTREAM'S, NOT THIS
                                       FILE'S OUTPUT -- THE ORCHESTRATOR RE-CHECKED ALL SIX AGAINST CPython IN `.venv`
                                       INDEPENDENTLY: 0 DISAGREEMENTS OF 6.** **AND THE GRAPH-LEVEL `argmax` IS
                                       REFUSED, WITH THE MEASUREMENT: `probe.bend` ASKS FOUR QUESTIONS AND Q4 -- CAN
                                       THE PORT PRODUCE AN INDEX VECTOR ALONG THE AXIS -- **FAILS**: THE `arange`'s
                                       SHAPE READS EMPTY **THROUGH BOTH THE FOLD AND THE MOVEMENT WALK** (ASKED TWICE
                                       BECAUSE `examples/beautiful_mnist.bend` RECORDS THAT THE TWO DISAGREE ON AN

*…7 more lines in the archive.*

### item-ported  `[###]` 3/4

item-ported          [###] 3/4  **`Tensor.item` IS PORTED TO THE EDGE THE PORT CAN REACH, AND THE WALL IS NAMED.**
                                       UPSTREAM (`tinygrad/mixin/op.py:22-32`) IS AN `assert self.numel() == 1` AND
                                       THEN A **READ**: A REALIZED DEVICE BUFFER COPIED TO THE HOST AND REINTERPRETED
                                       THROUGH THE DTYPE'S `fmt` (`tensor.py:285-301`, `:274-283`), WITH THE DTYPE'S
                                       BYTE WIDTH (`dtype.py:63`) AND A WEAK DTYPE COMMITTED FIRST (`tensor.py:294`,
                                       `mixin/dtype.py:16-17`). **THE PORT HAS THE PRECONDITION AND THE DTYPE HALF,
                                       AND HAS NO WAY AT ALL TO DO THE BUFFER HALF**: `uop/ops.bend:5296` SAYS *"NO
                                       LIVE `Buffer`"*, `engine/realize.bend:60` LISTS `realize.py:145 exec_copy` AS A
                                       FOREIGN EFFECT, AND `nn/onnx.bend:49` SAYS *"Nothing in this port can read a
                                       byte out of a tensor"*. **SO `tinybendygrad/nn/item.bend` PUTS UPSTREAM'S
                                       PRECONDITION FIRST -- A MULTI-ELEMENT TENSOR IS UPSTREAM'S `AssertionError`,
                                       VERBATIM, AND THE PORT DOES **NOT** RETURN THE FIRST ELEMENT -- THEN READS FROM
                                       THE ONE PLACE A VALUE EXISTS (A CONST NODE'S `APy{v}`) WITH `commit_dtype` FOR
                                       THE WEAK-DTYPE COMMIT, AND NAMES A REFUSAL EVERYWHERE ELSE.** THE RESULT IS A

*…11 more lines in the archive.*

### brief-citation-error  `[##]` 2/3

brief-citation-error [##] 2/3  **I ASSERTED A MEASUREMENT I HAD NOT MADE, IN A WORKER'S BRIEF, AND IT PROPAGATED. THIS
                                       IS THE SESSION'S OWN CLASS AND I WAS THE OFFENDER.** MEASURED 2026-10-22: I
                                       BRIEFED AN AGENT WITH *"**MEASURED**: `Buf.at` EXISTS -- A BUFFER ELEMENT READ
                                       -- THIS IS THE MOST LIKELY PRIMITIVE `item` IS BUILT ON"* AND *"`mo_at` --
                                       INDEXES A TENSOR"*. **BOTH ARE FALSE.** `Buf.at`
                                       (`runtime/ops_python.bend:836`) ANSWERS *THE B-TH BUFFER IN A LIST OF BUFFERS*
                                       -- THE PYTHON BACKEND'S ARGUMENT BINDING -- AND RETURNS A `Buf`, **NOT A
                                       SCALAR**; AND `mo_at` (`mixin/op.bend:316`) IS `enumerate(self.shape)`'S INDEX,
                                       **A SHAPE HELPER, NOT A TENSOR INDEX**.** **WHAT I HAD ACTUALLY MEASURED WAS
                                       THAT THE *NAMES* EXIST. I CONFLATED EXISTENCE WITH SEMANTICS, WHICH IS EXACTLY
                                       THE RECURRING CLASS THIS TREE KEEPS FIXING -- AN INSTRUMENT (OR A BRIEF)
                                       READING ONE SPELLING OF A THING -- **AND I LABELLED IT `MEASURED`, WHICH IS THE
                                       ONE THING A CITATION MUST NEVER BE.** THE WORKER CAUGHT IT AND SAID SO IN ITS
                                       REPORT, WHICH IS THE SYSTEM WORKING; **BUT THE ERROR WAS MINE AND IT WAS

*…7 more lines in the archive.*

### mo-at-forward  `[####]` 3/4

mo-at-forward        [####] 3/4  **`mo_at` COUNTED THE INDEX FROM THE END, SO EVERY RANK>=2 KEEPDIM REDUCE AND EVERY
                                       RANK>=2 REDUCED COUNT WAS WRONG -- AND NOTHING IN THE TREE COULD SEE IT.**
                                       MEASURED 2026-10-22. `mixin/op.bend`'s `mo_at` ANSWERED `len(t)` -- THE TAIL'S
                                       LENGTH -- WHILE ITS THREE NEIGHBOURS ARE ALL **FORWARD**: `mo_dim_at` READS
                                       `mo_dims` AT A FORWARD INDEX, `mo_resolve` ADDS `total` TO A NEGATIVE AXIS
                                       (UPSTREAM'S `_resolve_dim`, reduce.py:15), AND `mo_range` BUILDS `0..n-1`. SO
                                       THE PORT'S AXIS LIST IS FORWARD AND THE WALK'S INDEX WAS NOT. **THE
                                       CONSEQUENCES, AGAINST CPython IN `.venv`: THE KEEPDIM TARGET FOR `(2,2)` ON
                                       AXIS `[0]` IS `(1)(2)` (reduce.py:18) AND THE PORT ANSWERED `(2)(1)` -- THE
                                       ORDER IS WRONG EVEN ON A SQUARE; THE REDUCED COUNT FOR `(2,3)` ON AXIS `[0]` IS
                                       2 AND THE PORT ANSWERED 3; AND `nn/layers.bend:230` HAD ALREADY MEASURED IT ON
                                       `(2,4,3)` WITH AXIS `[2]`, WHERE `mo_keep_ds` ANSWERED `(1,4,3)` AND CPython
                                       ANSWERS `(2,4,1)`.** **AND NOTHING COULD SEE IT: THE PORT'S ONLY RANK-2 FIXTURE
                                       IS `(2,2)` -- WHERE THE COUNT IS ACCIDENTALLY RIGHT BECAUSE THE TWO DIMENSIONS

*…20 more lines in the archive.*

### verdict-hunt  `[##]` 2/3

verdict-hunt         [##] 2/3  **NO BOUNTY WIN, AND A REAL UPSTREAM BUG IN THE #1182 FAMILY -- IN THE OPPOSITE
                                       DIRECTION.** MEASURED 2026-10-22 AT `v2.0.37` / `4ff8545`. REPORT:
                                       `.agents/slop/verdict-hunt/REPORT.md` (21 KB), CANDIDATES AND 89 RECEIPTS
                                       BESIDE IT. **THE CLOSEST RESULT IS `c10_ctxdead.bend`: `--verdict` PASSES
                                       (rc=0, `ALL PROOFS CHECK`) AND THE BendTT THE KERNEL ACTUALLY READS CONTAINS A
                                       **LIVE** KERNEL TERM OF TYPE `Empty` -- `(λ{(,): λ{}} x0)`, WHICH IS `Prj(Efq)
                                       x0`, AND `Prj(Efq) : ∀x0 : Empty -> P` FOR ANY `P`.** **IT IS NOT THE BOUNTY:
                                       THE REGION IS UNREACHABLE IN BEND'S OWN CHECKER (`ctx_dead`), SO THE `Empty` IS
                                       NEVER A VALUE OF A RUNNING PROGRAM, AND THE DEF'S TYPE IS A **FUNCTION** `Empty
                                       -> ... -> Empty`, NOT `Empty`.** **THE ROOT CAUSE, NAMED: bend2's CHECKER
                                       (`bend.ts:3626-3631`) ALLOWS AN EMPTY MATCH `match x:` WITH NO CASES WHEN
                                       `ctx_dead(book, ctx)`, AND `ctx_dead` (`bend.ts:842-853`) MEANS *SOME LIVE
                                       BINDER IN THE CONTEXT HAS AN EMPTIED-ADT TYPE* -- WHILE `safe.ts:746-758`
                                       ANSWERS THAT MATCH WITH THE `s.empty` BRANCH, I.E. WITH A **LIVE VALUE OF AN

*…13 more lines in the archive.*

### safe-ts-trust-gap  `[##]` 2/3

safe-ts-trust-gap    [##] 2/3  **THE LEAN SIDE IS CLOSED, SO THE TRUST GAP IS THE 1,573 LINES IN FRONT OF IT.**
                                       MEASURED 2026-10-22 AT `v2.0.37`: `references/bend/bend2/bendtt.lean` IS
                                       **3,895 LINES / 172,753 B** AND IS THE WHOLE KERNEL *AND* ITS CLAIMS *AND*
                                       THEIR PROOFS (its own header, lines 8-13: *"1. THEORY ... 2. CLAIMS ... 3.
                                       PROOF"*). **A SEARCH FOR `sorry` / `admit` / `axiom` / `native_decide` /
                                       `unsafe` / `@[implemented_by]` FINDS **NONE**; THE 16 HITS ARE ALL `partial
                                       def` IN THE `.bendtt` TEXT PARSER.** SO THE KERNEL'S TRUST BASE IS THE LEAN
                                       COMPILER PLUS THE C COMPILER BEHIND `leanc -O3`, AND **THE KERNEL IS CLOSED**.
                                       **AND THAT IS WHY THE BOUNTY IS HARD, AND IT IS THE MOST IMPORTANT THING THE
                                       HUNT FOUND: `--verdict` **DOES NOT CHECK THAT THE TRANSLATION IS FAITHFUL**.**
                                       `bend2/main.ts:808` `cli_verdict` DOES `book_promises(book)` AND THEN
                                       `Safe.safe_check(book)`, AND `safe_check` (`safe.ts:1570`) IS `safe_book(book)`
                                       -- **THE 1,573-LINE TYPESCRIPT ELABORATOR** -- FOLLOWED BY
                                       `kernel_check(got.text)`, WHICH RUNS THE LEAN KERNEL. **THERE IS NO SECOND

*…15 more lines in the archive.*

### mnist-e2e  `[###]` 3/4

mnist-e2e            [###] 3/4  **AN END-TO-END MNIST RUNS ON THE BEND DEVICE AND AGREES WITH CPython -- AND IT COSTS
                                       7 MINUTES 17 SECONDS PER IMAGE, WHICH IS 303.9 DAYS PER EPOCH.** MEASURED
                                       2026-10-27, IN `.agents/slop/mnist/REPORT.md`. **THE MODEL:
                                       `tinybendygrad/nn/mnist_cnn.bend` (278 LINES) IS **GENERATED** BY
                                       `.agents/slop/mnist/gen_mnist_cnn.py` FROM THE CPython MODEL's CONSTANTS -- SO
                                       NO `want=` IN IT IS TYPED BY HAND, **AND THE PORT's COPY OF THE MODEL AND THE
                                       RUNNING MODEL CANNOT DRIFT APART SILENTLY.** **THE GATE:
                                       `.agents/slop/mnist/oracle_shapes.py` READS **15 ROWS, 15 MATCH, 0 MISMATCH**
                                       -- NINE SHAPE ROWS COMPARED AGAINST CPython's OWN `nn.Conv2d(...)(x).shape`,
                                       `Tensor.max_pool2d(...)`, `Tensor.flatten(1)` AND `nn.Linear(...)(x).shape`,
                                       THREE GRAPH ROWS COMPARED AGAINST A FIXTURE-MATCHED CPython CONSTRUCTION, AND
                                       TWO POOL ROWS COMPARED AGAINST THE GENERATED `want=`. **THE DATA PATH: MNIST
                                       PREPARED AS `.npy` AND READ WITH **THE PORT's OWN `ops_npy` DEVICE** -- **NO
                                       HTTP, NO GZIP, NO TAR, NO JPEG, NO PIL.** **THE TRAINING: ON CPython's `CPU`

*…22 more lines in the archive.*

### exec-apply  `[###.]` 3/4

exec-apply           [###.] 3/4  **THE APPLY REWRITE: **THE **GRAPH'S SHAPE** NOW MATCHES CPYTHON's.**
                                       MEASURED 2026-10-29, IN `.agents/slop/rangify/APPLY.md`. **THE PORT's OWN
                                       `tinybendygrad/schedule/rangify.bend` NOW APPLIES UPSTREAM's
                                       `pm_apply_rangeify` **AS A **FIXED POINT** (UPSTREAM's
                                       `unified_rewrite` LOOP, `ops.py`), **AND THE **FIVE RULES** IN
                                       UPSTREAM's ORDER (`.agents/slop/rangify/rr-rules.py` **ASKS UPSTREAM's OWN
                                       MATCHER ABOUT EVERY NODE**), **AND THE MAP IS **THE (OLD, FINAL) PAIRS**
                                       WITH **THE FRESH NODES** (`INDEX`, `END`, `STAGE`) FINALISED TOO.
                                       **THE PORT's `rr_out` IS **22** NODES AND CPython's IS **27**,
                                       **8** AGREE, **AND THE **OP CENSUS MATCHES** EXCEPT FOR `ADD` — **AND
                                       `ADD` IS **THE AFFINE EXPRESSION** (`_apply_reshape`), **AND THAT IS
                                       **THE `symbolic` REWRITER** WALL (W-A). **AND THE COMPARISON IS
                                       `.agents/slop/rangify/cmp-out.py`, **NODE FOR NODE**.**
                                       ****WHAT IS STILL OPEN:** **THE `symbolic` REWRITER** (W-A) **AND THE

*…4 more lines in the archive.*

### exec-wa  `[##]` 2/5

exec-wa             [##] 2/5  **W-A -- THE AFFINE EXPRESSION: **ONE MISSING RULE**, NOT A MISSING MODULE.**
                                       MEASURED 2026-10-30, IN `.agents/slop/rangify/WA.md`. **AND THE TREE's PROSE
                                       SAID THE PORT HAS *"NO `symbolic` REWRITER"*, AND **THE PORT HAS **FOUR OF THE
                                       FIVE RULES** W-A NEEDS, ALREADY PORTED** -- **AND THE PROSE WAS WRONG IN THE
                                       DIRECTION THAT MAKES THE WORK LOOK BIGGER THAN IT IS.**
                                       **AND THE WORK LIST WAS MEASURED BY ASKING UPSTREAM's OWN CODE, NOT BY
                                       REASONING ABOUT IT**: `.agents/slop/rangify/rr-reshape.py` BUILDS THE
                                       **UNSIMPLIFIED** EXPRESSION WITH UPSTREAM's OWN `UOp` API AND PRINTS BOTH
                                       SIDES, AND `.agents/slop/rangify/rr-reshape-rules.py` WRAPS THE MATCHER AND
                                       READS `UPat.location`, **WHICH IS `get_location()`**. **27 REWRITE STEPS,
                                       FIVE DISTINCT RULES, EACH WITH UPSTREAM's OWN FILE AND LINE:** `symbolic.py:120`
                                       (`x+0 -> x`, **HAVE**), `symbolic.py:122` (`x*1 -> x`, **HAVE**), `symbolic.py:161`
                                       (`fold_const_alu`, **HAVE**), `symbolic.py:230` (**THE COMMUTATIVE FLIP**,
                                       **MISSING** -- `symbolic.bend`'s OWN INVENTORY NAMES ITS WALL: **`UOp.tuplize`**),

*…14 more lines in the archive.*

### cite-class  `[#########]` 4/5

cite-class        [#########] 4/5  **FOURTEEN UPSTREAM CITATIONS IN `uop/ops.bend` WERE WRONG BY TWO
                                       TO TWENTY-SIX LINES, AND NO INSTRUMENT COULD SEE THEM.** The
                                       `TODO(pN)` population is a SUBSET: `gates/pin-cite-gate.py` reads a
                                       file's HEADER BLOCK and `gates/todo-cite-gate.py` reads the lines a
                                       marker touches, and these sat in the BODY -- in the comment that
                                       explains a rule and points at the upstream line it came from.
                                       **THE CENSUS** (`.agents/slop/citeclass/census.py`, the instrument,
                                       and the rows): 2624 citations tree-wide, **302** carry a marker on
                                       their own line, **2322** are outside the tagged population, and
                                       **603** of those are false at the pin. `remove_all_tags` IS NOT IN
                                       upstream's `ops.py` AT ALL, so the port's rule is named as the port's
                                       own and the SURVIVING construct is cited (`tinygrad/uop/spec.py:207`,
                                       `UPat(GroupOp.All-{Ops.CONST}, dtypes.weaks)`). **THE POPULATION
                                       CHANGED** -- a citation carrying an explicit `symbol=` is now in

*…11 more lines in the archive.*

### cite-slice  `[######...]` 3/5

cite-slice        [######...] 3/5    **THE 603 ARE THE CLASS, AND THE SLICE THAT IS NOT `runtime/**`
                                        WENT FROM 331 FALSE TO 78.** Measured on TWO FROZEN trees
                                        (`git archive` of the base and of the fix) with the SAME
                                        instruments: BEFORE `65b333037` 331 false of 1211 citations
                                        in my slice, AFTER `52c9f5ce5` **78** of 1212. `runtime/**`
                                        is 269 before AND 269 after -- another unit's, untouched.
                                        **61 FILES, 237 LINES, ALL COMMENT-ONLY** (every file strips
                                        to the same code as HEAD through `strip_comments()`, and every
                                        LINE COUNT is unchanged because 61 of them are cited by other
                                        files). **61 of 61 COMPILE `WITHIN-LIMITS`** under
                                        `checks/bounded.py --mb 2048`, one `bend` at a time. **THE
                                        DURABLE FORM IS `symbol=`, AND IT IS ONLY ADDED WHERE THE
                                        GATE CAN RESOLVE THE SUBJECT** -- that gate's corpus is
                                        `tinygrad/` only, so `examples/llama.py` and an ambiguous

*…13 more lines in the archive.*

### upstream-suite  `[###.........]` 3/3

upstream-suite   [###.........] 3/3   **THE UPSTREAM SUITE IS BEING PORTED ONE FILE AT A TIME,
                                        AND THREE FILES ARE DONE.**
                                        **THE ARCHITECTURE, AND IT IS THE TREE's OWN:**
                                        UPSTREAM's `.py` TESTS CANNOT RUN AGAINST THE PORT
                                        (`import tinygrad` RESOLVES TO THE VENDORED UPSTREAM
                                        PYTHON, AND THE PORT IS `.bend`), SO EACH PORTED FILE
                                        IS **A `.bend` DRIVER THAT CALLS THE PORT's DEFS AND
                                        PRINTS `name=value` ROWS + A `.py` ORACLE THAT BUILDS
                                        THE SAME GRAPH IN CPython's OWN `tinygrad` AND PRINTS
                                        THE SAME ROWS + A GATE THAT DIFFS THEM
                                        POSITIONALLY** (`gates/gatekit.py`).
                                        **AND NO EXPECTED VALUE IS EVER TRANSCRIBED FROM
                                        UPSTREAM's TEST INTO A `.bend` LITERAL.** THE UPSTREAM
                                        EXPECTED VALUES ARE THE ORACLE's JOB; A ROW THAT
- [x] **THE THIRD FILE: `tinybendygrad/uop/divandmod.bend` -- FOUR ARMS AND A
      `UOp.divide_exact` FIX.** AND TWO OF THE WALLS THE HEAD NAMED WERE NOT
      WALLS AT ALL, AND ONE MEASUREMENT WAS **GENERALISED INTO A WALL** AND
      WAS **WRONG**.
      **`factor_remainder` (`divandmod.py:78-91`):** THE NAMED WALLS WERE
      `const_like` (A TODO IN `ops.bend`) AND `new_x.vmin` OVER A SUM, AND
      NEITHER IS ONE -- THE PORT HAS `F.UOp.vmin` OVER A `BTable`, AND
      `const_like` IS NOT NEEDED BECAUSE A **VARIABLE**'s `_shape` IS `()` AND
      SO `x.const_like(0)` IS A BARE `CONST 0` AND NOT AN `EXPAND`.
      **AND TWO SUMS, NOT ONE:** UPSTREAM's `factor_remainder` USES PYTHON's
      BUILTIN `sum` (`:89` AND `:91`), WHICH STARTS WITH THE INT `0`, WHILE
      `remove_nested_mod` USES `UOp.usum` (`:33`), WHICH STARTS WITH THE FIRST
      ELEMENT. THE PORT HAS BOTH.
      **AND THE ARM'S CONSTANT BRANCH (`:83-85`) IS REACHABLE, AND A CONST
      DIVISOR IS NOT AN UNREACHABLE ONE.** THE FIRST DRAFT MEASURED "EVERY
      CONST-DIVISOR SHAPE CRASHES UPSTREAM" AND GENERALISED IT INTO A WALL;
      **THE MEASUREMENT WAS OF THE WRONG SHAPES.** `divide_by_gcd`'s GUARD IS
      `gcd.op is Ops.CONST and gcd.val==1` AND THE GCD IS
      `uops[0].const_like(gcd)` (`ops.py:1037`), SO IT IS A **BARE `CONST`**
      WHEN `uops[0]`'s `_shape` IS `()` -- **A VARIABLE DERIVATION** -- AND THEN
      THE ARM **IS** REACHED. MEASURED 2026-11-25: `(6a+b)//4` ANSWERS
      `ADD(DIV(ADD(ADD(ADD(c0,MUL(MUL(a,c1),c2)),b),c0),c4),ADD(c0,MUL(MUL(a,c1),c1)))`.
      **AND THE PORT's ANSWER WAS A DEEP `ADD(c0, ADD(c0, ...))` NEST INSTEAD, AND
      THE CAUSE WAS NOT THE ARITHMETIC:** THE `quo`/`rem` LISTS HOLD **INDICES**,
      AN INDEX IS ONLY MEANINGFUL IN **ITS OWN ARENA**, AND `UOp.divides` AND
      `UOp.alu` **GROW** THE ARENA -- SO THE TWO TERMS WERE BUILT IN **TWO
      BRANCHES** OF ONE ARENA AND READ EACH OTHER's INDICES, AND A STALE ARENA
      READS THE ARENA's **BOTTOM NOOP NODE**. THE FIX IS **ONE CHAIN**: EVERY
      NODE IS BUILT FROM THE PREVIOUS NODE's ARENA.
      **`nested_div` (`divandmod.py:23-25`):** PORTED, AND IT NEEDS `divides`
      **ALONE** -- `k` IS `x.src[1].divides(c)` AND IT IS A **CONST** QUOTIENT,
      SO `k.vmin > 0` IS A CONST's VALUE AND NOT A `vmin` FOLD. AND `k = 1`
      STILL FIRES, BECAUSE `1 > 0` IS TRUE.
      **AND `UOp.divide_exact` HAD A REAL DEFECT:** UPSTREAM's `new_count` IS
      `Counter(num) - Counter(den)` (`ops.py:1044-1045`) AND ITS TEST IS
      `all(v>=0 ...)` (`:1046`), SO A FACTOR IN THE DIVISOR AND NOT IN THE
      NUMERATOR HAS A **NEGATIVE** COUNT. THE PORT CHECKED ONLY THE OTHER HALF
      AND ANSWERED `divide_exact(6x, y)` WITH A QUOTIENT WHERE UPSTREAM ANSWERS
      `None`.
      **AND THE WORK QUEUE NAMED AN ARM THAT DOES NOT EXIST.** THE TODO BLOCK SAID
      `divandmod.py:50-55 gcd_with_remainder` AND **UPSTREAM'S FILE AT THE PIN
      HAS NO SUCH ARM** -- IT WAS REMOVED IN `7711bbac7` ("merge to
      fold_divmod_general", PR #13359) -- AND THE todo-cite GATE **CANNOT SEE
      IT**, BECAUSE THE MARKER NAMED A REAL SYMBOL AT A PLAUSIBLE LINE, SO
      EVERY CHECK IT MAKES PASSES. THE MARKER IS GONE, THE SPEC's "Not done"
      LIST LOSES THE SAME ITEM, AND **THREE MORE CITATIONS IN THE SAME FILE
      WERE PAST THE END OF A 104-LINE UPSTREAM FILE** (`cite-line-gate.py`'s
      OUT-OF-RANGE CLASS) AND ARE FIXED.
      **AND A SECOND ARM WAS MISSING AND WAS NOT NAMED EITHER: `divandmod.py:35-36`
      (`exact division keeps the structure of x`, `(q*c+k)//c -> q+k//c`).** THE
      TODO BLOCK NAMED `:38-49` AND `:51-65` AND **NOTHING FOR `:36`**, AND SO
      THE ARM WAS MISSING **AND NOT COUNTED**. IT IS PORTED NOW (2026-11-27) AS
      `dm_ex.*`, AND ITS ROW IS `ex_8a_2` -- AND THE PLANT's CASES 13 AND 14
      PROVE IT IS LOAD-BEARING (THE `divides` GUARD AND THE `const//c`).
      **AND THE ORACLE MEASURED A DIFFERENT FUNCTION THAN THE PORT**: THE PORT's
      DRIVER CALLS `div_and_mod_symbolic` (THE WHOLE THREE-ENTRY MATCHER) AND
      THE ORACLE CALLED `fold_divmod_general` (RULE 2 ALONE), SO **THE
      SIXTEEN EXISTING ROWS AGREED ONLY BECAUSE EVERY ONE OF THEM AVOIDS RULES 0
      AND 1** -- AND THE ORACLE NOW CALLS THE MATCHER.
      **AND `nest_by_factor` (`:51-65`) IS **NOT** DONE, AND ITS WALL IS
      **MEASURED** (2026-11-27) IN **FOUR** PARTS, AND **THE ARM IS A REAL GAP
      AND NOT A COSMETIC ONE**:
      **(1) BEND DOES TAKE A FUNCTION AS A PARAMETER** AND it may be used many
      times -- SO THE RECURSION *COULD* BE A **VALUE**.
      **(2) A SELF REFERENCE PASSED AS A VALUE IS REFUSED** -- "expected : a
      call smaller than rec(x) ... observed : rec" -- **AND IT IS REFUSED WITH
      THE RECURSION AS THE LAST ARGUMENT AND A SHRINKING ARGUMENT BEFORE IT**.
      **(3) A `Data` RECORD CANNOT HOLD A FUNCTION** ("expected : Data,
      observed : Type"), **SO THE RECURSION CANNOT TRAVEL IN THE RECORD** THE
      OTHERWISE NEEDS.
      **(4) AND A RECORD WHOSE FIELD SHRINKS *DOES* SATISFY THE "SMALLER CALL"
      CHECK** (MEASURED) -- SO A FUEL IN A RECORD WORKS AND IS NOT THE WALL.
      **AND THE IMPASSE IS A TYPE, NOT A SYNTAX: THE DEF THAT CALLS THE
      RECURSION AND THE RECURSION ITSELF MUST HAVE THE **SAME TYPE**, AND THE
      CALLER NEEDS AN **EXTRA** PARAMETER (THE RECURSION) -- SO THE RECURSION
      CANNOT BE THE CALLER.**  THE ONLY WAY OUT IS A **STATE MACHINE** (ONE
      SELF-RECURSIVE DEF WITH A PHASE FIELD), AND THAT IS A SHAPE DECISION AND
      NOT AN ARITHMETIC ONE.
      **AND THE ARM IS A REAL GAP: MEASURED 2026-11-27, THE PORT ANSWERS
      `nofold` FOR `(a*4 + b)//12` (a IN [-10, 10], b IN [0, 3]) WHERE UPSTREAM
      ANSWERS `DIV(...,c3)` -- AND THAT SHAPE IS **UPSTREAM's OWN TEST**
      (`test/null/test_uop_symbolic.py:608`,
      `test_floordiv_factor_nest_negative_numerator`), AND UPSTREAM's ANSWER
      COMES FROM THE **MISSING ARM** (THE CANDIDATE `div = 4` AND THE NESTED
      `x//4`).  **AND THE ROW IS **NOT** IN `gates/divandmod-cases.rows` AND
      THAT IS THE FILE's OWN RULE** ("A CASE THAT REACHES AN ARM THE PORT DOES
      NOT HAVE IS NOT IN THIS FILE") -- SO THE GAP IS RECORDED HERE AND NOT AS A
      RED ROW.  THE ARM's OTHER TWO PIECES ARE MEASURED AVAILABLE (`H.gcd`,
      `O.UOp.backward_slice`, `O.UOp.usum`) AND WHAT IS NOT IS CPYTHON's SET
      AND `x.ufix`.
      **AND `fold_divmod_congruence` (`:42-49`) IS PORTED (2026-11-27) AS
      `dm_cg.*`, AND ITS WALL WAS **THE PORT's OWN ARENA CONVENTION** AND NOT
      A CARTESIAN PRODUCT.** THE PRODUCT IS THE EASY HALF: BEND REFUSES
      MUTUAL RECURSION, SO A BACKTRACKING SEARCH CANNOT BE WRITTEN AND THE
      PRODUCT IS **THE MASKS** OVER THE FACTORS -- AND THE MASKS' ORDER **IS**
      `itertools.product`'s ORDER, BECAUSE **THE FIRST FACTOR IS THE MOST
      SIGNIFICANT BIT** -- AND THE TWO CHOICES PER FACTOR ARE `(r, r-c)` ON A
      TIE AND `min(r, r-c, key=abs)` OTHERWISE. **AND THE REAL WALL: `O.UOp.alu`
      AND `O.UOp.const` TAKE A **PLAIN** ARENA (ops.bend:2020, :2139) AND **THE
      GROWTH IS NOT THREADED BACK**, SO A NODE BUILT IN A CALLER's ARENA LIVES
      IN A **BRANCH** OF IT, AND THE FOLD -- WHICH IS GIVEN THE CALLER's ARENA
      -- NEVER SEES THE NODE.  MEASURED 2026-11-27: `F.UOp.vmin` ANSWERS `None`
      FOR A NODE IN A BRANCH, AND **A `None` BOUND READS AS "NOT NEGATIVE"**, SO
      THE ARM **SILENTLY NEVER FIRES** AND IT NEVER SAYS WHY.  **AND THE FIRST
      MEASUREMENT WAS WRONG AND SAID THE FOLD WAS BROKEN** -- IT WAS MEASURED
      WITH A STALE ARENA, AND A SECOND PROBE (THE SAME NESTED ADD, BUILT IN **ONE
      CHAIN**) ANSWERS **A BOUND**.  **SO THE LESSON IS NOT "THE FOLD IS
      UNTRUSTWORTHY" BUT "A WRONG ARENA SILENTLY DISABLES A GUARD, AND A
      `None` BOUND IS NOT AN ERROR"** -- AND EVERY NODE IN THE NEW ARM IS BUILT
      IN **THE PREVIOUS NODE's OWN ARENA** (`O.Found.ar(x)`), THE FOLD IS GIVEN
      **THE NODE's OWN ARENA**, AND THE PLANT's CASE 16 IS THE ARENA THREADING
      (A STALE ARENA MAKES THE ARM NEVER FIRE).  **AND `UOp.divides` PUTS ITS
      QUOTIENT IN A BRANCH (ops.bend:4257) AND THE ARM FOLWS IT** -- THE
      DECOMPOSITION's ARENA IS **THE `divides`' OWN BRANCH**.
      **AND THE `factor_remainder` ARM's `vmin` GUARD (divandmod.py:79) WAS
      **NOT EXERCISED BY ANY ROW**, AND THAT IS A LAW NO ROW CAN SEE.** EVERY
      `fr_*` ROW's NUMERATOR IS NON-NEGATIVE, SO A GUARD THAT ALWAYS SAID
      "FALSE" ANSWERED THE SAME -- **AND A GUARD NO ROW CAN DISTINGUISH FROM
      AN ABSENT ONE IS NOT A GUARD, IT IS A COMMENT.** THE `fr_neg` AND
      `fr_negm` ROWS (THE SAME SHAPE WITH `a` IN **[-10, 10]**) ARE IT, AND THE
      PLANT's CASE 18 IS THE GUARD.
      **THE ROWS:** `gates/divandmod-cases.rows`'s SIX `fr_*` ROWS, FIVE `nd_*`
      ROWS, TWO `frc_*` ROWS, THE `ex_8a_2` ROW AND THE NINE `cg_*` ROWS, READ
      BY BOTH THE DRIVER AND THE ORACLE, AND `gates/ops-core.bend`'s `de_den`
      ROW. **THE GATE:** TWENTY-EIGHT ROWS, TWENTY-EIGHT AGREE;
      `gates/ops-core-gate.py`: FORTY-FIVE ROWS, THREE LANES;
      `gates/divandmod-plant.py`: EIGHTEEN CASES, ALL RED.
      **THE PLANT:** EIGHTEEN CASES, ALL RED -- THE `+sum(quo)`, THE SUM's
      LEADING `+0`, THE `x.const_like(0)`, THE CONSTANT BRANCH's TEST, THE
      POSITIVE-QUOTIENT GUARD, THE CONSTANT BRANCH's MULTIPLICATION, **THE
      `factor_remainder` ARM's ARENA THREADING AND ITS `vmin` GUARD**, THE `:36`
      ARM's `divides` GUARD, THE `:36` ARM's `const//c`, **THE CONGRUENCE
      ARM's TWO-CHOICE TEST, ITS SINGLE CHOICE AND ITS ARENA THREADING** -- SO
      EVERY PART IS LOAD-BEARING.
      **AND THE GATE's ROW COUNT IS READ FROM THE CASE FILE** AND IS NOT A
      HAND-KEPT NUMBER, BECAUSE A SECOND COPY OF A LIST A GENERATOR OWNS IS
      WHAT THE AGENT RULES CALL OUT BY NAME.


*…4701 more lines in the archive.*

### load-census  `[####.....]` 4/7

`load-census [####.....] 4/7` — the ledger, the guard, the retrospective, and the starvation
sweep are DONE; **3 are OPEN and are NOT this unit's files** (`loadwatch.py`, `baseline.json`).

- [x] **THE LEDGER — `.agents/slop/baseline-ledger.{md,txt,json}`.** Every recorded baseline with
      its path, revision, row count, load-or-`UNKNOWN` and verdict. **DENOMINATOR 234, in 13
      files.** `OK 0`, `RE-MEASURED-ALONGSIDE 215`, `SUSPECT 19`. A txt dump is identified against
      `baseline.json` by **ROW-NAME-SET EQUALITY**, never by a typed port name. **NOTHING WAS
      RE-RUN** — no lane was executed to produce a number in the ledger.
- [x] **RECOVERABLE / UNRECOVERABLE: 0 and 234.** A capture records a load in **0 of 234**, an
      elapsed time in **0 of 234**, a **revision in 0 of 234**. So the "source file unchanged"
      half of the test is **UNDECIDABLE, not merely unmet** — there is nothing for the working copy
      to be compared against, so no baseline can be shown to describe the tree it judges. Across
      the whole record layer: **92 of 1,816** sensitive counts load-qualified (**5.1%**).
- [x] **THE MECHANICAL TEST — `load-census.py --guard`**, in the style of `parser_cache_guard()`.

*…805 more lines in the archive.*

### claimaudit  `[####......]` 1/3

claimaudit [####......] 1/3      AN ADVERSARIAL RE-AUDIT OF THE ORCHESTRATOR'S OWN COMMITS, and it found
                                       **10 FALSE claims, FOUR OF THEM MINE.** Selection stated and
                                       reproducible: commits dated 2026-10-16 whose message mentions one
                                       of ten named literals -- **24 commits** -- and the unit says the
                                       cut is ambiguous (a 200-commit window gives 86, a last-20 window
                                       16) and that it chose the boundary it did not invent.
                                       **165 CLAIMS EXTRACTED AND CHECKED: 103 CONFIRMED, 44
                                       UNVERIFIABLE, 8 STALE, 10 FALSE.** **MINE, AND ALL FOUR ARE
                                       CITATIONS OR COUNTS:** (a) `9fad284ea` claimed
                                       `verdict_of`'s unassigned branch is `:98` -- `:98` is blank, the
                                       returns are `:104` and `:107`, **so the original `:97` AND the
                                       correction were both wrong**, in the commit whose subject is a
                                       number that reproduced under no definition (`:107` is now fixed
                                       and verified); (b) `059c22cab` cited lines `267`/`268`/`270`

*…19 more lines in the archive.*

### onespelling  `[##........]` 1/3

onespelling [##........] 1/3      THE CLASS AS AN INSTRUMENT, WITH A CONTROL THAT EARNED ITS KEEP.
                                       `.agents/slop/onespelling/census.py` (543 lines) walks the
                                       COMMITTED tree (`git ls-tree -r HEAD`, never the index),
                                       `ast.parse`s every `.py`, and enumerates **100,951** module-level
                                       literals to find **307 candidate sites** in five kinds.
                                       Verdicts **254 POSITIVE / 27 NEGATIVE / 26 UNKNOWN**, and it finds
                                       all three known positives -- `REF`'s anchor reads **728** names
                                       where a widened one reads **3510**, so **2,782 spellings are
                                       invisible**, with the delimiter histogram measured (backtick
                                       x8,983 dominates). **THE CONTROL REFUSED THREE TIMES DURING
                                       DEVELOPMENT AND EVERY REFUSAL FOUND A REAL BUG**, the first being
                                       that `os.path.dirname` is an attribute OF AN ATTRIBUTE so
                                       `func.value.id == "os"` is false -- **THE INSTRUMENT HAD THE
                                       SECOND SPELLING OF A MODULE AND COULD NOT SEE IT**, which is the

*…11 more lines in the archive.*

### onespelling-precision  `[##........]` 2/3

onespelling-precision [##........] 2/3  **A CENSUS OF 254 FINDINGS NOBODY HAD READ IS NOT A MEASUREMENT,
                                       AND WHAT IT TAUGHT IS ABOUT INSTRUMENT DESIGN, NOT ABOUT THE TREE.**
                                       `.agents/slop/onespelling-precision/` re-ran the census and drew a
                                       hand-labelled sample. **PER-KIND PRECISION, NO POOLED NUMBER**
                                       (a pooled number across kinds with different base rates is the thing
                                       this project keeps refusing): `prose-basename-citation` **11 of 40 =
                                       0.275** [0.161, 0.428], `regex-anchor-set` **1 of 3**, `single-base-
                                       resolver` **2 of 3**; `extension-set` and `module-attr-table` have
                                       **0 positives and therefore no denominator at all**. **THE
                                       STRUCTURAL FINDING BEATS THE NUMBERS.** Every other kind routes
                                       through `probe[kind](site)` and returns POSITIVE / NEGATIVE /
                                       UNKNOWN from evidence (`census.py:196-201`, `:248-259`), but
                                       `prose-basename-citation` is built INLINE at `:453` with
                                       **`verdict="POSITIVE"` WRITTEN INTO THE LITERAL**: there is no

*…29 more lines in the archive.*

### target-census  `[###......]` 3/6 · target-roundtrip  `[##.......]` 2/7

`target-census  [###......] 3/6` · `target-plant  [#########] 9/9` · `target-roundtrip  [##.......] 2/7`

### 1. **THE DEFECT, AND THE IMPORT GRAPH THAT DECIDES WHERE THE ONE RECORD GOES**

Upstream has ONE `Target` (`tinygrad/helpers.py:198`) and upstream's `uop/ops.py:13` and
`runtime/ops_python.py:9` both IMPORT it from there. The port had TWO, with the same five fields
and DIFFERENT identities -- `runtime/ops_python.bend:2420` (the record, its accessors and the DEV
parser) and `uop/ops.bend:1025` (the record and `Target.of()`) -- so a parsed `Target` could not
go into a `ProgramInfo`, and the two could drift apart with nothing noticing.

`uop/ops.bend` CANNOT import `runtime/ops_python.bend`: the latter imports `../uop/ops.bend`, so the
edge would close a cycle (MEASURED, not remembered -- `.agents/slop/programinfo/a.bend` imports
`b.bend` and `b.bend` imports `a.bend`, and the compiler answers "an import cycle through ...").
`helpers.bend` is a LEAF -- it imports `Base` and nothing else -- and BOTH consumers already import

*…60 more lines in the archive.*

### paramarg-spec  `[##]` 2/3

**CORRECTED 2026-12-06, AND THE PORT SIDE IS LANDED.** The row's premise -- "upstream declares
13 fields and the port declares 12, so the port is SHORT" -- is **WRONG AT THIS PIN**.
MEASURED: `dataclasses.fields(ParamArg)` answers **12** and the order is
`slot, dtype, vmin_vmax, name, addrspace, device, volatile, image, buffer, bind_on_realize, val, spec`;
`ParamArg(0, dtypes.int32, multiple_of=1)` raises `TypeError`; `rg -n multiple_of tinygrad/`
answers **NOTHING**. So upstream is 12 wide with `spec` and **NO `multiple_of`**, and the port's
`ops.bend:530-541` was 12 wide with `multiple_of` and **NO `spec`** -- **A SUBSTITUTION**, which is
why the arity matched and every positional site and 12-field `match` arm lined up by accident.

**AND `multiple_of` WAS LOAD-BEARING IN THE PORT, WHICH THE ROW DID NOT KNOW.** Three port-only
behaviours read it: `cf.defs` (`const_factor` on a PARAM, ops.bend:4072), `dv.mo` (`divides` on a
PARAM, ops.bend:4337) and `dm_multiple_of` (a whole divandmod arm, divandmod.bend:248-279). Upstream
answers 1 / `None` / has no such rule, so deleting the field moves those three toward upstream and
MOVES the divandmod gate's r17/r18/r19 rows -- the port's own comment already said so.

**LANDED:** `spec: Maybe<&2, D.Bspec>` (device.bend's `Bspec` IS upstream's `BufferSpec`, and the
new `ops.bend -> device.bend` edge is acyclic), 126 twelve-element sites re-spelled across the port
and 13 gate drivers, the `ParamArg.spec` accessor, `eq_bspec`/`eq_opt_bspec`, and a `pa_spec` repr
term. **NOT DONE, and it is the row's own remaining unit:** the ONE upstream reader of `arg.spec` is
`hcq2.py:496`'s `bufferize_buf`, and the port's `bufferize_buf` cannot read it yet.

paramarg-spec [##] 2/3  **THE PORT's `ParamArg` IS MISSING **UPSTREAM's **13th **FIELD** (`spec`).
                       **MY **FIRST **FRAMING **OF **THIS **WAS **WRONG **AND **THIS **IS **THE
                       **CORRECTED **ONE.** MEASURED
                       2026-10-22: upstream's `tinygrad/uop/ops.py:25-42` declares **13** fields --
                       `slot, dtype, vmin_vmax, multiple_of, name, addrspace, device, volatile, image,
                       buffer, bind_on_realize, val, spec` -- and the port's `tinybendygrad/uop/ops.bend:869-883`
                       declares **12**. **THE MISSING ONE IS `spec: BufferSpec|None = None`** -- *"the
                       memory the linker gives an ALLOC"* -- **AND upstream's `ParamArg.__repr__` INCLUDES
                       `spec` IN ITS `fields` TUPLE**, so the port's rendering cannot show the ALLOC's
                       memory spec at all. **THE **PORT **IS **THE **ONE **THAT **IS **SHORT.**  **AND
                       `rg -c 'ParamArg\{' tinybendygrad/` COUNTS **106 **CONSTRUCTION **SITES** ACROSS
                       **31 **FILES**, **SO **THIS **IS **A **WORK **QUEUE, **NOT **A **DISPATCH.**
                       **AND **THE **CORRECTED **MEASUREMENT, **WHICH **MAKES **IT **A **SMALL **ITEM
                       **AND **NOT **A **BEHAVIOUR **GAP:** **UPSTREAM's `arg.spec` **HAS

*…42 more lines in the archive.*

### fold-graph-arity  `[##]` 2/3

**AND `paramarg-spec`'s LANDING DOES NOT UNBLOCK IT (2026-12-06).** The two are about DIFFERENT
fields: this row is `ParamArg.size` (moved to `src[0]` by upstream `72f98ffe0`, already dropped by
the port), and `paramarg-spec` was `multiple_of` -> `spec`. MEASURED after the landing:
`gates/fold_graph_census.bend:142` and `:271` are **13 elements** wide against a **12**-field
record, and the driver is UNTOUCHED by that change, so its error is the same one it had before:
`expected ../tinybendygrad/uop/ops.ParamArg with 12 fields`. **THE ROW'S REMAINING WORK IS NOW
BIGGER, NOT SMALLER**: dropping `size` alone would still leave `multiple_of` in the literal, which
is no longer a field at all.

fold-graph-arity [##] 2/3  **`gates/fold_graph_census.bend` **IS **BROKEN **AND **THE **FIX **CHANGES
                       **THE **FIXTURE, **THE **ROWS **AND **THE **GATE's **ORACLE.** MEASURED
                       2026-10-22 by the compile-census unit: the driver passes a **REAL** size, so
                       **dropping **upstream's **`ParamArg.size` **FIELD **LOSES **IT** -- **THE **FIX
                       **IS **THE **PORT's **OWN **`O.UOp.new.param`** (**size **-> **ALLOC **`src[0]`**),
                       **WHICH **IS **THE **SAME **CHANGE **THE **PORT's **`ParamArg` **MADE **AND **THE
                       **SAME **ONE **`paramarg-spec` **IS **NAMING.**  ****THE **ROW **IS **VISIBLE**:
                       **`gates/compile-census-verdict.rows` **CARRIES **A **`FAIL` **ROW **WITH **THE
                       **EXACT **ERROR **FOR **EACH **OF **THE **7 **BREAKAGES.**


### wk-eval-oracle  `[##]` 2/3

wk-eval-oracle [##] 2/3  **`gates/wk-eval-oracle.py` **IS **THE **CPYTHON **HALF **OF **THE **SAME
                       **UPSTREAM **CHANGE, **AND **THE **GATE's **VERDICT **IS **UNCHANGED** -- **REFUSED
                       **BEFORE, **REFUSED **AFTER** -- **THE **REASON **MOVED **FROM **THE **DRIVER
                       **TO **THE **ORACLE.** MEASURED: a PARAM with `src=()` MEANS **`src[0]`** RAISES
                       **`IndexError`**. ****AND **FIXING **IT **WRONGLY **WOULD **TURN **A
                       **`REFUSED` **INTO **A **`FAIL`**, **WHICH **IS **THE **DANGEROUS **DIRECTION.**


### untracked-oracle-fragments  `[##]` 2/3

untracked-oracle-fragments [##] 2/3  **`oracles/probe-su.bend` **AND **`oracles/probe-targetparse.bend`
                       **ARE **UNTRACKED** -- **NEVER **IN **GIT** -- **AND **THE **DIALECT **GATE
                       **REPORTS **34 **"LOST" **CLAIMS **IN **THE **CONTEXT **FILES**, **AND **THE
                       **GATE's **OWN **TEXT **SAYS **SO**: *"judged by their own gate; their 'lost' is
                       **this **gate's **tag **rule **reading **probe **labels, **not **a **missing
                       **row**"*. ****A **FIX **COULD **NOT **BE **COMMITTED **FOR **A **FILE **THE
                       **REPOSITORY **DOES **NOT **OWN.**


### e2e-fixture-render-kernel  `[##]` 2/3

e2e-fixture-render-kernel [##] 2/3  **`checks/.e2e-fixture/{f64/emit-f64,portexec/emit-mm}.bend`
                       **NAME **`C.render_kernel`, **AND **THE **PORT **NO **LONGER **HAS **IT.** MEASURED
                       2026-10-22 by the compile-census unit. ****AND **`checks/e2e.py`'s **STAGE **3
                       **CANNOT **START **BECAUSE **OF **IT**, **WHICH **IS **WHY **THE **EDGE **TRACE's
                       **ONLY **REMAINING **`DEAD` **ROW **IS **`checks/e2e.py`** -- **AND **A **GATE
                       **THAT **CANNOT **START **IS **NOT **"DEAD"**, **IT **IS **`REFUSED`**, **AND **THE
                       **EDGE **NOW **SAYS **SO.**


### spec-pattern-vs-body  `[##]` 2/3

spec-pattern-vs-body [##] 2/3  **A **RULE **WHOSE **MATCH **TEST **IS **IN **THE **BODY **INSTEAD **OF
                       **THE **PATTERN **ANSWERS `False` **WHERE **UPSTREAM **ANSWERS `None`, **AND **THAT
                       **MAKES **EVERY **LATER **RULE **IN **THE **SAME **BLOCK **UNREACHABLE.** MEASURED
                       2026-10-22 by the unit that added upstream's two missing shared rules: upstream's
                       rule 19 is a **PATTERN** (a node whose `src[0]` is not in the set does not *match*,
                       so the rule is **SKIPPED**), and the port had that src-op test in the **BODY** -- and
                       **a `False` STOPS THE FOLD, SO THE PORT ANSWERED `False` WHERE UPSTREAM ANSWERS
                       `None`, WHICH MADE UPSTREAM's RULE 20 UNREACHABLE, AND THE PORT STILL REJECTED
                       `AFTER(ADD(1,2))`. **A **SILENT **WRONG **ANSWER.** **AND **THE **TREE's **OWN
                       **DELTA **INSTRUMENT **COMPARES **THE **RULES' **OP **SETS**, **NOT **THEIR **SRC
                       **SETS**, **SO **THE **INSTANCE **WAS **INVISIBLE **TO **IT** -- **AND **THE **AUDIT
                       **OF **"UPSTREAM **PATTERN **CLAUSES **vs **THE **PORT's **BODY**" **IS **OPEN.**
                       **AND **THE **DISTINCTION **IS **THE **AUDIT**: **A **TEST **ON **THE **MATCHED
                       **NODE **IS **LEGITIMATELY **A **BODY **TEST**; **A **TEST **OF **WHETHER **IT

*…2 more lines in the archive.*

### ledger-pop  `[#######.]` 7/8

ledger-pop       [#######.] 7/8  **THE **FIVE **UNOWNED **ROWS **THE **GATE **REPORTED **WERE
                                         **FIVE **MUTATION-HARNESS **STAGING **COPIES**, **AND
                                         **A **COPY **THE **LEDGER **ADMITTED **IS **A **ROW
                                         **NO **COMMIT **CAN **OWE.** **THE **POPULATION
                                         **NOW **EXCLUDES **THEM **BY **NAME**, **AND **THE
                                         **LEDGER **RETIRES **THE **FIVE **ROWS.**
```

### shader-pad-lane  `[###############.]` 14/16

shader-pad-lane  [###############.] 14/16  **THE SHADER RENDERS A CORRECT CIRCLE THROUGH THE
                                         PORT's OWN COMPILER.** `bin/bend
                                         shaders/shader-run.bend` WRITES THE C, `cc`
                                         COMPILES IT, THE BINARY RUNS, AND ITS 256 VALUES
                                         ARE CPython's: `centre=1.0000 corner=0.0000
                                         partial=95` -- AND `shaders/shader-gate.py` RUNS
                                         THE RUNNER AND CHECKS THAT, SO THE GATE COVERS
                                         THE KERNEL AND NOT ONLY THE GRAPH. FOUR PORT
                                         DEFECTS LANDED 2026-11-27, EACH MEASURED AGAINST
                                         UPSTREAM's OWN RANGE MAP AND KERNEL: THE `PAD`
                                         ARM MINTED INTO A **STALE ARENA** (SO THE
                                         `WHERE` WAS ITS OWN `src[2]` AND HAD NO VALID,
                                         AND THE GATE FOLDED TO `True`); THE MERGE
                                         (`indexing.py:238-261`) MINTED A NEW RANGE FOR
                                         EVERY NODE WITH TWO CONSUMERS (WITH AN INVERTED
                                         COMPARISON AND A POSITION-WISE ONE), SO THE
                                         KERNEL's END CLOSED SIX RANGES WHERE UPSTREAM's
                                         CLOSES TWO; UPSTREAM's `remove_bufferize`
                                         (`rangeify.py:48-102`) HAD NO BODY IN THE PORT
                                         (`rb_0` ✗), SO THE `STAGE` REACHED THE SPLIT AND
                                         IT REFUSED; AND THE RUNNER'S OWN CHAIN SKIPPED
                                         THE LOWERING PASSES, SO A `MAX` REACHED THE
                                         RENDERER AND A WEAK INT STAYED WEAK. THE PLAN IS
                                         `.agents/slop/shader-pad-lane/PLAN.md` AND THE FULL
                                         HISTORY IS THE ARCHIVE's `THE MILESTONE` ITEM.

- [x] **THE FIVE UNOWNED ROWS WERE STAGING COPIES.** `gates/.wgsl-mut-oracle.py`,
      `gates/amd-mut-gate.py`, `gates/amd-mut-oracle.py`, `gates/cstyle-mut-oracle.py`,
      `gates/realize-mut-oracle.py`. MEASURED: **no A or D event anywhere in this tree's
      history** (never committed), and each one's own first docstring line names the file it
      COPIES (`amd-mut-gate.py` opens `"""amd_dsl_census-gate.py -- ...`) -- the tree's
      `.gitignore` convention in words: "a mutation harness stages a REVISION of a file".

*…3449 more lines in the archive.*
