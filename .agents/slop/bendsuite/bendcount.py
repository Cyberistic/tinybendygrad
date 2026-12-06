"""pytest plugin: COUNT what the port actually did, so "the suite ran under DEV=BEND" stops being a
claim. Load it WITH bendinject.

    PYTHONPATH=.agents/slop/bendsuite DEV=BEND .venv/bin/python -m pytest <f> -p bendinject -p bendcount

WHY. A green upstream test under `DEV=BEND` can be green for two opposite reasons: the port's own code
produced the answer, or the test never reached the port at all (a schedule/repr/dtype test that launches
no kernel). Only the first is a measurement of the port. This counts the two places the port's code is
entered:

  renders   `ops_bend.PortRenderer.render` -- the compiled lane's `cstyle.bend` output (BEND_C=1)
            `ops_bend.BendRenderer.render`  -- the interpreter lane's wire packet (BEND_C=0)
  launches  `ops_bend.BendProgram.__call__`  -- the interpreter lane's `ops_python.bend` executor (BEND_C=0)

BOTH RENDERERS ARE COUNTED INTO `renders`, BECAUSE A LANE THAT REPORTED 0 THERE WHILE IT WAS
RENDERING PACKETS WOULD READ AS "NEVER ENTERED THE PORT". MEASURED 2026-12-05: the first version
wrapped `PortRenderer` only, and every interpreter-lane row read `renders=0` with `launches` up to 7.

`BENDCOUNT_RECORD=<path>` receives `renders=<n>` and `launches=<n>` at unconfigure. A file whose
counts are 0/0 ran under DEV=BEND and never entered the port.

THE READING, MEASURED 2026-12-05 over all 83 files of `test/null` (`CCACHE=0`, so tinygrad's program
cache cannot hide a render): **14 of 83 files entered the port at all; 69 never did.** 42 renders
through `PortRenderer.render`, 0 launches through `BendProgram.__call__` (the compiled lane is the
default and it does not use `BendProgram`). The 14 files hold 128 collected tests, of which 90
passed; the other 69 files hold the rest of the suite's 959.

WHAT A GREEN READING DOES **NOT** MEAN. `renders=0` is not "the port got it wrong" and not "the port
is not needed": it is "this test never asked the port a question", and its green row is a
change-detector. Do not fold those rows into a pass rate and call it the port's score.
"""
import os
import pathlib

N = {"renders": 0, "launches": 0}


def pytest_configure(config):
    import ops_bend as ob

    for cls in (ob.PortRenderer, ob.BendRenderer):
        _render = cls.render
        def render(self, uops, _r=_render):
            N["renders"] += 1
            return _r(self, uops)
        cls.render = render

    _call = ob.BendProgram.__call__
    def call(self, *a, **kw):
        N["launches"] += 1
        return _call(self, *a, **kw)
    ob.BendProgram.__call__ = call


def pytest_unconfigure(config):
    rec = os.environ.get("BENDCOUNT_RECORD")
    if rec:
        pathlib.Path(rec).write_text("".join(f"{k}={v}\n" for k, v in N.items()))
