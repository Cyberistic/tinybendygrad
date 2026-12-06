"""pytest plugin: make `DEV=BEND` resolve to the port, so upstream's `test/` can run on it.

    PYTHONPATH=.agents/slop/bendsuite DEV=BEND .venv/bin/python -m pytest test/null/test_dtype.py -p bendinject

WHY A PLUGIN, AND WHY THIS ONE LINE. tinygrad resolves a device NAME by importing it:
`tinygrad/device.py:39` does `importlib.import_module(f'{base}.runtime.ops_{x}')` and then
`device.py:40` picks the member whose lowercased name is `x + "device"`. `ops_bend.py` has lived at
the repo ROOT, not in `tinygrad/`, since c2a66ea41 moved it out so `tinygrad/` would hold no file
of ours. So `Device['BEND']` raises `ModuleNotFoundError: No module named
'tinygrad.runtime.ops_bend'` -- MEASURED 2026-12-05 on this tree. `import_module` consults
`sys.modules` FIRST, so registering the root module under the name tinygrad looks for makes the
device resolve without putting a file of ours back into `tinygrad/`, which is the whole point of
the move. `gates/ops_bend_exec-e2e.py:70` is the same line; this plugin is what carries it into a
pytest session, which is where upstream's suite runs.

WHY A PLUGIN AND NOT `sitecustomize.py`. A `sitecustomize` failure is NOT fatal -- `site` catches
it, prints the traceback and CONTINUES -- so a broken injection would silently measure the default
device and report a green suite. `pytest_configure` raising ABORTS the session.

IT REFUSES UNLESS `DEV` NAMES BEND. A sweep that ran upstream's suite on METAL or CPU and reported
the result as the port's is the one way this instrument can be worse than no instrument, so the
precondition is checked here rather than trusted.

IT OPENS THE DEVICE AT CONFIGURE TIME, so a device that cannot open fails once, at the start,
instead of 200 times inside 200 tests.

`BENDINJECT_RECORD=<path>` makes the session write the canonicalised names of every device the
process opened, one per line, at unconfigure. That is tinygrad's own `Device._opened_devices`, so
"did this file touch BEND at all?" is a measurement and not a claim.

WHAT A GREEN READING DOES **NOT** MEAN. This plugin makes `DEV=BEND` RESOLVE; it does not make a
test EXERCISE the port. MEASURED 2026-12-05 over all 83 files of `test/null`: **69 of 83 files never
enter the port's code at all** (`bendcount.py` counts the entries), so their green rows are
change-detectors -- CPython's front end answering under a device NAME. A sweep run with this plugin
and without `bendcount.py` reports those rows as passes and cannot tell them from the 14 files that
do reach the port. Read the `renders`/`launches` columns, never the pass count alone.
"""
import os
import pathlib
import sys

ROOT = next((p for p in pathlib.Path(__file__).resolve().parents if (p / "ops_bend.py").exists()), None)
if ROOT is None:
  raise RuntimeError(f"no ancestor of {__file__} holds ops_bend.py, so DEV=BEND cannot be made to resolve")


def pytest_configure(config):
  from tinygrad import Device
  if Device.canonicalize(None) != "BEND":
    raise RuntimeError(f"bendinject needs DEV=BEND; DEV resolves to {Device.canonicalize(None)!r}, so this "
                       f"session would measure another device and call it the port")
  sys.path.insert(0, str(ROOT))            # `ops_bend` is at the root; sys.path[0] under pytest is not
  import ops_bend
  sys.modules["tinygrad.runtime.ops_bend"] = ops_bend
  Device["BEND"]                            # open it HERE: one loud failure instead of one per test


def pytest_unconfigure(config):
  rec = os.environ.get("BENDINJECT_RECORD")
  if not rec:
    return
  from tinygrad import Device
  pathlib.Path(rec).write_text("".join(f"{d}\n" for d in sorted(Device._opened_devices)))
