#!/usr/bin/env python3
"""upstream_census.py -- THE SPY AND THE CENSUS, ONCE, FOR EVERY ORACLE IN THIS FOLDER.

    .venv/bin/python shaders/upstream-ripple-oracle.py

EVERY ORACLE IN `shaders/` ASKS THE SAME TWO THINGS OF UPSTREAM'S PIPELINE:

  1. WHAT GRAPH DID UPSTREAM HAND THE SCHEDULER?  That is the graph `create_schedule` was
     handed, and it is the stage the port's `rr_kernel_graph` answers -- so the port's
     kernel-graph census and this one are THE SAME QUESTION.
  2. WHAT WERE THE SCHEDULED KERNEL BODIES?  The CALL bodies inside that graph: the
     census the port's kernel graph has to become.

THE SPY IS UPSTREAM's OWN SEAM, NOT A MONKEY-PATCH OF THE SCHEDULER: upstream turns a
graph into kernels in exactly one place -- `lower_sink_to_linear` (`tinygrad/schedule/
__init__.py:121`) calls `create_schedule(get_kernel_graph(prepare_rangeify(function)))` --
so patching the name it resolves from ITS OWN module globals sees the real thing.

THE CENSUS IS COUNTS, NOT A DUMP: A DUMP CHANGES SHAPE WITH EVERY UPSTREAM EDIT AND SAYS
NOTHING THAT A COUNT DOES NOT.

THE NAME IS UNDERSCORED, NOT DASHED, BECAUSE PYTHON IMPORTS A MODULE BY ITS FILE NAME
AND A DASH IS NOT AN IDENTIFIER CHARACTER. (BEND HAS THE SAME RULE, WHICH IS WHY THE
PORT's COPY OF THE WGSL BRIDGE IS `shaders/ripple-ku2r.bend`.)
"""

import tinygrad.schedule as sched


def capture(run):
  """run() and return every sink upstream's create_schedule was handed."""
  sinks = []
  real = sched.create_schedule

  def spy(sink):
    sinks.append(sink)
    return real(sink)

  sched.create_schedule = spy
  try:
    run()
  finally:
    sched.create_schedule = real
  return sinks


def kernel_bodies(sink):
  """the kernel bodies inside a scheduled sink: the CALL bodies."""
  for u in sink.toposort():
    if u.op.name == "CALL":
      yield u.body


def census(uop):
  """the op census of a uop and everything under it."""
  counts = {}
  for u in uop.toposort():
    counts[u.op.name] = counts.get(u.op.name, 0) + 1
  return counts


def fmt(counts):
  return " ".join(f"{k}={counts[k]}" for k in sorted(counts))


def gated(uop):
  """UPSTREAM's KERNEL AS THE SHIPPER SEES IT: the gater (`pm_move_gates_from_index`,
  `tinygrad/codegen/late/gater.py`) IS PART OF UPSTREAM's CODEGEN AND NOT PART OF ITS
  SCHEDULE, SO A CENSUS OF THE SCHEDULED KERNEL IS A CENSUS OF UPSTREAM's KERNEL BEFORE
  THE GATE -- AND THE GATE IS WHAT MOVES THE GATE OFF THE INDEX AND ONTO THE VALUE."""
  from tinygrad.codegen.late.gater import pm_move_gates_from_index
  from tinygrad.uop.ops import graph_rewrite
  return graph_rewrite(uop, pm_move_gates_from_index)


def dump(uop):
  """the structure: every op and the ops it is built from. THE SAME SHAPE AS THE PORT's
  `dump` MODE, SO THE TWO DUMPS LINE UP ROW FOR ROW. A RANGE's AXIS ID IS IN ITS ARG, AND
  THE ID SAYS WHICH AXIS THE RANGE IS."""
  rows = []
  for u in uop.toposort():
    axis = f"@{u.axis_id}" if u.op.name == "RANGE" else ""
    val = ""
    if u.op.name == "CONST":
      val = "=" + (repr(u.val) if not hasattr(u.val, "dtype") else str(u.val))
    rows.append(f"{u.op.name}{axis}{val}({','.join(s.op.name for s in u.src)})")
  return "\n".join(rows)


def report(sinks, prefix="kg"):
  """the rows: the kernel graph, then each scheduled kernel.

  A SINK WITH NO KERNEL BODY IS NOT A SCHEDULE: realizing an already-realized buffer
  asks the scheduler nothing, and upstream answers with an empty sink.  IT IS SKIPPED.
  """
  rows = []
  for tag, sink in enumerate(sinks):
    bodies = list(kernel_bodies(sink))
    if not bodies:
      continue
    rows.append(f"{prefix}graph{tag}_census=" + fmt(census(sink)))
    for bi, body in enumerate(bodies):
      rows.append(f"{prefix}{tag}_{bi}_census=" + fmt(census(body)))
      for e in [u for u in body.toposort() if u.op.name == "END"]:
        rows.append(f"{prefix}{tag}_{bi}_end_srcs=" + " ".join(s.op.name for s in e.src))
  return rows
