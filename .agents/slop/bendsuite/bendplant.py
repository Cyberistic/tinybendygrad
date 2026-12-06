"""pytest plugin: the PLANT that proves this sweep can go red. Load it WITH bendinject, never alone.

    PYTHONPATH=.agents/slop/bendsuite DEV=BEND .venv/bin/python -m pytest test/null/<f> -p bendinject -p bendplant

WHY A PLANT. A sweep that reports green because it never reached the port's lanes is indistinguishable
from a sweep that reports green because the port is right. This plants ONE defect in the port's own
renderer -- `ops_bend.PortRenderer.render`, which is the compiled lane's `cstyle.bend` output -- and the
same test file must then go red. If it stays green, the tests do not depend on the port's emitted C and
the figure the sweep prints is not a measurement of the port.

THE DEFECT. The port emits C like

    *((float4*)((((float*)(val0))+0))) = (float4){(val3[0]+val4[0]),(val3[1]+val4[1]),...};

so rewriting `+val` to `-val` turns the port's add into a subtract while leaving the C well-formed:
pointer arithmetic is written `))+0` and `*(((unsigned long*)(args_24))+0)`, so it does not match. The
result is a WRONG NUMBER, not an exception, which is the failure mode this project most needs its
instruments to be able to see.

WHAT THIS PLANT MEASURED, 2026-12-05. Over the 35 files the sweep called COMPLETED under DEV=BEND:
**410 passed unplanted, 410 passed planted, and the plant's own log read `calls=0 changed=0
matches=0`** -- `PortRenderer.render` was never called, because those tests never reach the port.
So on THAT population this plant cannot go red, and that is the finding rather than a defect of the
plant: a green row from a file that never enters the port says nothing about the port. Run it against
a file whose `renders` count is non-zero (`bendcount.py`), or it measures nothing.
"""
import os
import pathlib
import re

N = {"calls": 0, "changed": 0, "matches": 0}


def pytest_configure(config):
    import ops_bend as ob
    _render = ob.PortRenderer.render

    def render(self, uops):
        src = _render(self, uops)
        out = re.sub(r"\+val", "-val", src)
        N["calls"] += 1
        N["matches"] += len(re.findall(r"\+val", src))
        if out != src:
            N["changed"] += 1
        return out

    ob.PortRenderer.render = render


def pytest_unconfigure(config):
    rec = os.environ.get("BENDPLANT_LOG")
    if rec:
        pathlib.Path(rec).write_text("".join(f"{k}={v}\n" for k, v in N.items()))
