# `AGENTS.md` AND `.agents/TOOLS.md` CONTRADICT EACH OTHER, AND THE MEASUREMENT SETTLES IT

**Recorded 2026-12-05. `AGENTS.md` IS NOT EDITED HERE: it is another unit's file and the pre-commit
hook guards it. This file is the artifact.**

## The two statements, verbatim

`AGENTS.md`, section TESTING:

> **`test/` is upstream tinygrad's suite and is the oracle**, not our tests. It runs
>   unchanged against the Bend build. A test that passes without exercising the Bend lanes is
>   a change-detector.

`.agents/TOOLS.md:95`:

> `import tinygrad` RESOLVES TO THE **VENDORED UPSTREAM PYTHON** AT `tinygrad/`, AND THE PORT IS
> `.bend` AND IS **NOT** IMPORTABLE AS `tinygrad` — SO UPSTREAM's `.py` TESTS CANNOT RUN AGAINST
> THE PORT, AND **A "PORTED TEST" THAT IS A `.py` FILE WOULD BE TESTING UPSTREAM.**

Both cannot be true. `AGENTS.md`'s own next clause names the test that decides between them: a test
that passes without exercising the Bend lanes is a change-detector.

## The measurement that settles it

`DEV=BEND` resolves, and kernels genuinely execute on the port. The device is made to resolve by the
line the tree already uses — `gates/ops_bend_exec-e2e.py:70`,
`sys.modules['tinygrad.runtime.ops_bend'] = ops_bend`, because `tinygrad/device.py:39` imports
`tinygrad.runtime.ops_{x}` and `ops_bend.py` has lived at the repo root since `c2a66ea41`. With that
in place:

```
DEV=BEND .venv/bin/python -c "... (Tensor([1.,2.,3.,4.]) + Tensor([10.,20.,30.,40.])).tolist()"
-> [11.0, 22.0, 33.0, 44.0]
```

So the question is not whether `DEV=BEND` works. It is **how much of upstream's suite asks the port
anything at all**. `bendcount.py` counts the two places the port's code is entered —
`ops_bend.PortRenderer.render` and `ops_bend.BendProgram.__call__` — and the sweep reports them per
file:

```
CCACHE=0 .venv/bin/python .agents/slop/bendsuite/sweep.py BEND 90 count
```

| reading | value |
|---|---|
| files in `test/null` (discovered, not listed) | **83** |
| files that entered the port **at all** | **14** |
| files that **never** entered the port | **69** |
| renders through `PortRenderer.render` | 42 |
| launches through `BendProgram.__call__` | 0 |
| tests in the 14 files that reach the port | 128 collected, 90 passed |

**69 of 83 files never touch the port.** Their green rows are CPython's front end answering under a
device NAME — which is `AGENTS.md`'s own definition of a change-detector.

### And the plant, which is the same fact from the other side

A defect planted in the port's own renderer (`bendplant.py`: `+val` → `-val` in
`ops_bend.PortRenderer.render`, which turns the port's add into a subtract while leaving the C
well-formed), over the 35 files the sweep called COMPLETED:

```
=== A: the port UNPLANTED ===        410 passed, 4 skipped in 9.17s
=== B: the SAME files, PLANTED ===   410 passed, 4 skipped in 9.06s
plant log: calls=0 changed=0 matches=0
```

**A planted defect in the port moved 0 of 410 tests, because the renderer was never called.**

## What follows

`AGENTS.md`'s sentence is false as written: upstream's `test/` does not "run unchanged against the
Bend build" in any sense that measures the port. `.agents/TOOLS.md:95` is the accurate one, and the
tree's own ported-test pattern (`gates/<name>.bend` + `gates/<name>-oracle.py` +
`gates/<name>-gate.py`, three lanes) is the only shape that does measure it.

A `DEV=BEND` sweep is still worth running — it is the only instrument that asks "does this test reach
the port?" — but its pass count is not the port's score, and the `renders`/`launches` columns must be
read beside it.
