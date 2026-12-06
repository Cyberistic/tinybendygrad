#!/usr/bin/env python3
"""END TO END for tinygrad/runtime/ops_bend.py: build the Bend executor, run real
kernels on the BEND device, and compare against CPython's own answer.

THIS IS THE ARTEFACT. Every other oracle in this project drives CPython's pure
functions against a fake device; this one COMPILES AND RUNS.

    .venv/bin/python gates/ops_bend_exec-e2e.py

It prints, per case, the answer the BEND device produced, the answer CPython's
PYTHON device produced for the same expression, and the packet
`BendRenderer.render` emitted. The packets land in
`gates/artifacts/ops_bend_exec/packet-<case>.rows`, the same files the Bend gate
diffs its `bend_emit_<case>` row against, so the E2E and the gate read the SAME
artefact.

RESTORED 2026-10-16 from `.agents/slop/bend_e2e.py` (blob e853efc4b, 2851 B),
byte for byte, and TWO edits, both forced by a rule and neither touching the
comparison: `OUT` is `gates/artifacts/ops_bend_exec/` because that is where a gate
run writes (`gates/README.md`) and `gates/artifacts/` is `.gitignore`d, and the
packets are `.rows` because a `.txt` is a HARD row for `checks/no-txt.py`. It
lived at `__file__.parent` because `__file__` WAS `.agents/slop/`; moving it
without moving the output would have put untracked `.txt` inside `gates/`.
`main` still returns 0 only when every case MATCHES.
"""
import os, pathlib, subprocess, sys
from tinygrad import Tensor, Context, Device
from tinygrad.dtype import dtypes

OUT = pathlib.Path(__file__).resolve().parent / 'artifacts' / 'ops_bend_exec'
CAP = []

# `ops_bend` LIVES AT THE REPO ROOT, NOT IN `tinygrad/`: it is this project's CPython-side
# emulator and `tinygrad/` IS THE ORACLE. `git log upstream --find-object` finds NO upstream
# commit carrying it, while every OTHER file under `tinygrad/` has its blob in upstream
# history -- so it was the ONE local edit inside the reference implementation. ROOT goes on the
# path here because this file had none, and `sys.path[0]` when a gate is run is `gates/`.
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))

# THIS gate measures both lanes, AND it says which one it is running.
#
# `BEND_C` is read by `ops_bend` at IMPORT time, so a lane cannot be switched inside one process: the
# gate PINS its lane here and, when it is the interpreter, spawns ITSELF with `E2E_LANE=compiled` for
# the other one. Two lanes, one source of truth for the seven cases.
#
#  * interpreter (`BEND_C=0`) -- captures the packet a `DEV='BEND'` run produces and replays it through
#    `OB.executor()`. It CANNOT inherit the default: since 2026-11-02 that is the compiled lane, nothing
#    is captured, and every case reported a mismatch. MEASURED before the pin: `0 match, 7
#    mismatch-or-refused`.
#  * compiled (`BEND_C=1`, `BEND_PORT_C=1`) -- the DEFAULT lane, rendering C with the port's own
#    `cstyle.bend`. It produces no packet, so the packet-rendered REFUSAL check does not apply to it.
LANE = os.environ.get("E2E_LANE", "interpreter")
os.environ["BEND_C"] = "1" if LANE == "compiled" else "0"
os.environ["BEND_PORT_C"] = "1"
import ops_bend as OB
OB.executor  # the cached builder; reading it is what makes the import real

# THE device name `BEND` MUST resolve, AND it stopped resolving when a file moved.
# MEASURED 2026-10-25: THIS INSTRUMENT DIED WITH `ModuleNotFoundError: No module named
# 'tinygrad.runtime.ops_bend'`, BECAUSE TINYGRAD's LOADER (`tinygrad/device.py:39`) DOES
# `importlib.import_module(f'tinygrad.runtime.ops_{x}')` -- AND `ops_bend.py` USED TO LIVE
# AT `tinygrad/runtime/ops_bend.py`, UNTIL `c2a66ea41` MOVED it to the repo root so that
# `tinygrad/` WOULD hold no file of ours and stay pristine as the oracle. - THE MOVE WAS
# RIGHT and it broke the device name, AND nothing re-CHECKED it.
# `importlib.import_module` CHECKS `sys.modules` FIRST, SO registering the module under the
# NAME tinygrad looks for makes the device resolve without putting a file of ours back into
# `tinygrad/` -- WHICH is the whole point of the MOVE. `get_class` THEN finds `BendDevice`
# BY ITS NAME (`device.py:40`: `cname.lower() == x + "device"`), WHICH IS EXACTLY WHAT
# `ops_bend.py` NAMES ITS DEVICE.
sys.modules['tinygrad.runtime.ops_bend'] = OB
_orn = OB.BendRenderer.render
def _render(self, uops):
    CAP.append(uops)
    return _orn(self, uops)
OB.BendRenderer.render = _render
_oi = OB.BendProgram.__init__
def _init(self, dev, obj, links=None):
    # `links` IS UPSTREAM's OWN PARAMETER AND THIS PATCH PREDATES IT. MEASURED 2026-12-05:
    # `tinygrad/device.py:409` calls `unwrap(self.runtime_t)(self, obj, links=links)` and
    # `:366` declares `Program.__init__(self, dev, obj, links)`, so a two-argument patch raised
    # `TypeError: _init() got an unexpected keyword argument 'links'` on EVERY case -- reproduced
    # with no `bend` and no memory:
    #     .venv/bin/python -c "import ops_bend as OB; _oi=OB.BendProgram.__init__; \
    #       OB.BendProgram.__init__=lambda s,d,o: _oi(s,d,o); OB.BendProgram(None,None,links={})"
    # The base class's own body is `pass`, and the BEND device links nothing, so accepting it
    # and ignoring it is what `Program.__init__` itself does.
    _oi(self, dev, obj)
    CAP[-1] = (self, obj)
OB.BendProgram.__init__ = _init


def cases():
  """THE CASES, AND **EACH ONE IS A MAKER**: IT BUILDS ITS OWN INPUTS **ON THE CURRENT DEVICE**.

  **THE ORACLE MUST NOT BE THE SUBJECT.** MEASURED 2026-10-25: THE FIRST VERSION BUILT THE
  INPUTS ONCE, UNDER `Context(DEV='BEND')`, AND THE REFERENCE RE-USED THEM -- SO
  `ref(thunk)` RE-COMPUTED THE SAME THING **ON THE SAME BEND BUFFERS**, AND THE INSTRUMENT
  COMPARED THE WRONG ANSWER WITH ITSELF AND SAID `MATCH`. **THE THREE DEFECTS BELOW WERE ALL
  IN ONE INSTRUMENT, AND THEY COMPOUNDED:** THE DEVICE NAME DID NOT RESOLVE; THE `dot` CASE'S
  INPUTS WERE CONSTANT-FOLDED SO IT LAUNCHED NO KERNEL; AND THE REFERENCE RE-USED THE SUBJECT's
  BUFFERS. **SO EACH CASE IS A MAKER, AND THE ORACLE BUILDS ITS OWN INPUTS.**

  **AND THE MATMUL's INPUTS MUST NOT BE CONSTANT-FOLDABLE.** `T.arange(16, dtype=f32) + 1` IS
  A **CONSTANT** TENSOR -- upstream's `Tensor.arange` CALLS `r.const()` UNLESS IT NEEDS
  REALIZATION -- SO `xs @ ys` WAS CONSTANT-FOLDED **IN PYTHON** AND LAUNCHED NO KERNEL ON ANY
  DEVICE. A REALIZED BUFFER IS NOT CONSTANT-FOLDABLE, SO THE INPUTS ARE LISTS.
  """
  T = Tensor

  def add4():
    a = T([1.0, 2.0, 3.0, 4.0]).realize()
    b = T([10.0, 20.0, 30.0, 40.0]).realize()
    return lambda: a + b

  def sum4():
    a = T([1.0, 2.0, 3.0, 4.0]).realize()
    return lambda: a[:4].sum(axis=0)

  def addi32():
    i = T([1, 2, 3, 4], dtype=dtypes.int32).realize()
    return lambda: i + i

  def addu32():
    j = T([7, 8, 9, 10], dtype=dtypes.uint32).realize()
    return lambda: j + 1

  def cast():
    i = T([1, 2, 3, 4], dtype=dtypes.int32).realize()
    return lambda: (i + 1).cast(dtypes.float32)

  def cmp():
    a = T([1.0, 2.0, 3.0, 4.0]).realize()
    return lambda: a > 2.0

  def dot():
    xs = T([float(i + 1) for i in range(16)]).realize().reshape(4, 4)
    ys = T([float(2 * i + 2) for i in range(16)]).realize().reshape(4, 4)
    return lambda: xs @ ys

  return [('add4', add4), ('sum4', sum4), ('addi32', addi32), ('addu32', addu32),
          ('cast', cast), ('cmp', cmp), ('dot', dot)]


def ref(mk):
  """CPython's own answer, from the PYTHON device -- the emulator ops_bend.py
  was forked from, and the oracle for this file.

  **THE MAKER RUNS HERE, SO THE ORACLE BUILDS ITS OWN INPUTS ON THE PYTHON DEVICE.** THE
  SUBJECT's BUFFERS ARE NOT RE-USED: SEE `cases()`."""
  with Context(DEV='PYTHON'):
    return mk()().tolist()


def main():
  exe = OB.executor()
  print('# executor built once, keyed by executor.bend mtime+size:')
  print('#   ', exe)
  ok = bad = 0
  for name, mk in cases():
    CAP.clear()
    try:
      # THE case must run on the BEND DEVICE, AND not on whatever the default is.
      # MEASURED 2026-10-25: THE first version realized the inputs inside
      # `with Context(DEV='BEND')` BUT ran the `thunk` OUTSIDE it -- AND `Device.DEFAULT`
      # IS `METAL` ON this machine -- SO a case could run on the gpu and still be reported.
      with Context(DEV='BEND'):
        got = mk()().tolist()
    except Exception as e:
      print(f'== {name}: FAILED {type(e).__name__}: {e}'); bad += 1; continue
    try:
      want = ref(mk)
    except Exception as e:
      print(f'== {name}: REFUSED -- the oracle failed: {type(e).__name__}: {e}')
      bad += 1
      continue
    same = repr(got) == repr(want)
    # AND a case that rendered no packet did not run on the device at all. THAT is a
    # REFUSAL, NOT a match: THE comparison was against a number this device never produced.
    if not CAP and LANE == "interpreter":
      print(f'== {name}: REFUSED -- no packet was rendered, so this case did not run on BEND; '
            f'the answer {got} came from somewhere else')
      bad += 1
      continue
    ok, bad = (ok + 1, bad) if same else (ok, bad + 1)
    print(f'== {LANE}/{name}: bend={got} python={want} {"MATCH" if same else "MISMATCH"}')
    if CAP:
      OUT.mkdir(parents=True, exist_ok=True)
      (OUT / f'packet-{name}.rows').write_text(CAP[-1][1].lib.decode())
  print(f'# {LANE}: {ok} match, {bad} mismatch-or-refused')
  if LANE == "compiled":
    # A CHILD LANE PRINTS NO VERDICT WORD. It is a lane, not a gate run, and its verdict is
    # folded into the parent's exit -- so a word here would be a SECOND verdict word in the
    # parent's stream. `E2E_CHILD` is how the parent says which process is the child.
    if not os.environ.get("E2E_CHILD"):
      print(f'ops_bend_exec-e2e: {"PASS" if bad == 0 else "FAIL"} -- compiled lane only, '
            f'{ok} match, {bad} mismatch-or-refused')
    return 0 if bad == 0 else 1
  # THE other lane, IN its own process, because `BEND_C` is read at import time. Its rows are printed
  # by the child and its verdict is folded into THIS gate's exit status: a lane that fails must fail
  # the gate, or the gate is only measuring half of what it claims.
  child = subprocess.run([sys.executable, __file__], capture_output=True, text=True,
                         env={**os.environ, "E2E_LANE": "compiled", "E2E_CHILD": "1"})
  print(child.stdout.rstrip())
  if child.stderr.strip():
    print(child.stderr.rstrip()[-800:])
  # THE VERDICT IS THE LAST LINE, AND IT MATCHES THE EXIT. MEASURED 2026-12-05: the last line of a
  # red run was the CHILD's `# compiled: 7 match, 0 mismatch-or-refused` -- a `#` comment that reads
  # green under an exit of 1, because the interpreter lane's 0-of-7 was printed above it. A reader
  # who reads the last line reads the wrong answer. `gates/README.md:107` names the shape
  # TOKEN-MISMATCH: "a gate that SAYS one of `gatekit`'s five and EXITS another".
  good = bad == 0 and child.returncode == 0
  print(f'ops_bend_exec-e2e: {"PASS" if good else "FAIL"} -- interpreter {ok} match, '
        f'{bad} mismatch-or-refused; compiled lane rc={child.returncode}')
  return 0 if good else 1


if __name__ == '__main__':
  sys.exit(main())