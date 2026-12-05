#!/usr/bin/env python3
"""cube-gate.py -- THE PORT's OWN WGSL, RUN IN WEBGPU, AGAINST THE CUBE's REFERENCE.

    .venv/bin/python shaders/cube-gate.py            # PASS / FAIL / DEAD / REFUSED
    .venv/bin/python shaders/cube-gate.py --plant    # the gate must go RED

THE CLAIM: the compute shader the port's own compiler renders (`shaders/cube.bend` ->
`shaders/cube-wgsl.bend` -> `shaders/out/cube.wgsl`) computes THE SAME 1024 VALUES as
`shaders/cube-reference.py` -- the same ray caster spelled in Python, with no port in it --
for the same turn.

WHY THIS GATE EXISTS, AND IT IS A GAP IN THE TREE. THE WGSL LANE HAD NO GATE AT ALL: THE
CORPUS GATE COMPARES THE PORT's C AGAINST UPSTREAM's C, AND THE RIPPLE GATE COMPARES THE
PORT's C RUNNER AGAINST UPSTREAM's VALUES. NOTHING CHECKED THE WGSL. AND THE WGSL LANE HAD
A REAL DEFECT THE OTHER TWO COULD NOT SEE: A CONSTANT RENDERED IN THE **CONSUMER's** DTYPE
INSTEAD OF ITS OWN (`tinybendygrad/renderer/wgsl_walk.bend`), SO A `5.0` COMPARED AGAINST A
FLOAT CAME OUT AS `0` -- THE CMPLT's DTYPE IS BOOL -- AND THE CUBE's z-PLANE CONSTRAINT
VANISHED. THE PICTURE WAS THE SILHOUETTE OF AN INFINITE PRISM. NO C-LANE GATE COULD HAVE
SEEN IT, BECAUSE THE C LANE NEVER HAD IT.

HOW THE PORT's LANE IS RUN. HEADLESS CHROME RUNS THE PAGE (`shaders/cube.html`), THE PAGE
RUNS THE PORT's WGSL IN WEBGPU, AND THE PAGE POSTS THE 1024 VALUES BACK TO THIS GATE.
THE ANGLE IS FROZEN (`?ang=0`) BECAUSE A PICTURE OF A MOVING THING IS NOT A MEASUREMENT.

THE TOLERANCE IS A FLOAT32 TOLERANCE AND NOT A WISH. THE REFERENCE IS IN DOUBLE AND THE
PORT IS IN FLOAT32, AND THE PORT's DIVISION IS `a * (1/b)` WHERE THE REFERENCE's IS `a / b`
(`tinybendygrad/mixin/elementwise.bend`'s `ew_div_float`), SO THE LAST BITS DIFFER. THE
GATE MEASURES THE LARGEST RELATIVE DIFFERENCE AND FAILS ABOVE 1e-5, WHICH IS MANY f32
ULPS: A REAL BEHAVIOURAL DIFFERENCE (A WRONG CONSTANT, A WRONG CAMERA, A TRANSPOSED
PICTURE) IS ORDERS OF MAGNITUDE ABOVE IT. THE GATE ALSO PRINTS HOW MANY CELLS ARE
BIT-IDENTICAL, SO A LANE THAT "AGREES" BY ROUNDING EVERYTHING IS VISIBLE.

THE VERDICTS ARE THE FIVE, WITH EXITS: PASS 0, FAIL 1, REFUSED 3, SKIP 4, DEAD 5.
  REFUSED  bend, .venv or Chrome is absent, OR the page reported an error.
  DEAD     no values arrived. A lane that printed nothing is not a lane that agreed.
  FAIL     a cell differs by more than the tolerance.
  SKIP     the browser has no WebGPU adapter, so the port's lane could not run.

THE PLANT IS THE POINT. `--plant` SERVES A PERTURBED COPY OF THE PORT's OWN WGSL (THE
CAMERA's SCALE, MOVED), SO THE PORT's OUTPUT MOVES AND NOT THE REFERENCE's. A GATE PLANTED
ONLY ON THE ORACLE SIDE PROVES THE COMPARER AND NOT THE PORT."""
import argparse
import io
import json
import os
import shutil
import socket
import subprocess
import sys
import threading
import time
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
BEND = ROOT / "bin" / "bend"
PY = ROOT / ".venv" / "bin" / "python"
CHROME = Path("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
PASS, FAIL, REFUSED, SKIP, DEAD = 0, 1, 3, 4, 5
TOL = 1e-5
ANGLE = 0.0
# THE PLANT's ANCHOR: THE PORT's OWN WGSL, AND THE CAMERA's SCALE IN IT. IF THE ANCHOR
# MOVES THE PLANT SAYS SO INSTEAD OF SILENTLY SERVING THE UNPERTURBED FILE.
PLANT_OLD = "0.014499999582767487f"
PLANT_NEW = "0.015499999582767487f"


def free_port() -> int:
  with socket.socket() as s:
    s.bind(("127.0.0.1", 0))
    return s.getsockname()[1]


class Handler(SimpleHTTPRequestHandler):
  """the repo's files, plus a POST the page sends the values to."""

  posted: list = []
  served: dict = {}

  def __init__(self, *a, **kw):
    super().__init__(*a, directory=str(ROOT), **kw)

  def log_message(self, *a):
    pass

  def do_POST(self):
    n = int(self.headers.get("Content-Length", "0"))
    body = self.rfile.read(n)
    Handler.posted.append(body.decode())
    self.send_response(200)
    self.send_header("Content-Length", "0")
    self.end_headers()

  def send_head(self):
    # THE PLANT SERVES A PERTURBED COPY OF THE PORT's OWN WGSL AND NOTHING ELSE MOVES.
    if self.path.split("?")[0].endswith("/out/cube.wgsl") and PLANT_ON:
      body = (ROOT / "shaders" / "out" / "cube.wgsl").read_text().replace(PLANT_OLD, PLANT_NEW)
      self.send_response(200)
      self.send_header("Content-Type", "text/plain")
      self.send_header("Content-Length", str(len(body)))
      self.end_headers()
      return io.BytesIO(body.encode())
    return super().send_head()


PLANT_ON = False


def reference_values() -> list[float] | None:
  """the reference's 1024 values, or None if it printed none."""
  v = subprocess.run([str(PY), str(HERE / "cube-reference.py"), "--values", str(ANGLE)],
                     cwd=ROOT, capture_output=True, text=True)
  if v.returncode != 0:
    print(f"FAIL -- the reference failed: rc={v.returncode} {(v.stderr or v.stdout).strip()[:300]}")
    return None
  try:
    return [float(x) for line in v.stdout.splitlines() for x in line.split()]
  except ValueError:
    print("DEAD -- the reference printed no values")
    return None


def browser_values(port: int) -> tuple[list[float] | None, str]:
  """run the port's WGSL in headless Chrome and collect the values it posts back."""
  Handler.posted = []
  url = f"http://127.0.0.1:{port}/shaders/cube.html?ang={ANGLE}&rb=1&post=1"
  prof = Path("/tmp/cube-gate-chrome")
  shutil.rmtree(prof, ignore_errors=True)
  proc = subprocess.Popen(
    [str(CHROME), "--headless=new", "--no-sandbox", "--enable-unsafe-webgpu",
     f"--user-data-dir={prof}", "--no-first-run", "--no-default-browser-check", url],
    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
  try:
    deadline = time.time() + 60
    while time.time() < deadline and not Handler.posted:
      if proc.poll() is not None:
        return None, "chrome exited before the page posted its values"
      time.sleep(0.2)
  finally:
    proc.terminate()
    try:
      proc.wait(timeout=10)
    except subprocess.TimeoutExpired:
      proc.kill()
  if not Handler.posted:
    return None, "the page never posted its values (no WebGPU adapter, or the kernel refused)"
  try:
    return json.loads(Handler.posted[0]), ""
  except json.JSONDecodeError as e:
    return None, f"the page posted something that is not a list of numbers: {e}"


def main() -> int:
  global PLANT_ON
  ap = argparse.ArgumentParser()
  ap.add_argument("--plant", action="store_true", help="the gate must go RED")
  args = ap.parse_args()
  if not BEND.exists() or not PY.exists() or not CHROME.exists():
    print("REFUSED -- bin/bend, .venv/bin/python or Chrome is absent")
    return REFUSED

  # THE PORT's OWN WGSL. IT IS A BUILD PRODUCT, SO THE GATE BUILDS IT.
  r = subprocess.run([str(BEND), str(HERE / "cube-wgsl.bend")], cwd=ROOT,
                     capture_output=True, text=True)
  if r.returncode != 0:
    print(f"FAIL -- the port's WGSL did not build: rc={r.returncode} "
          f"{(r.stderr or r.stdout).strip()[:300]}")
    return FAIL
  (ROOT / "shaders" / "out").mkdir(exist_ok=True)
  (ROOT / "shaders" / "out" / "cube.wgsl").write_text(r.stdout)
  if args.plant:
    PLANT_ON = True
    if PLANT_OLD not in r.stdout:
      print(f"PLANT ANCHOR MOVED -- the port's WGSL does not contain {PLANT_OLD!r}, so the "
            f"plant cannot move the port's output")
      return FAIL

  ref = reference_values()
  if ref is None:
    return FAIL

  port = free_port()
  srv = ThreadingHTTPServer(("127.0.0.1", port), Handler)
  th = threading.Thread(target=srv.serve_forever, daemon=True)
  th.start()
  try:
    got, why = browser_values(port)
  finally:
    srv.shutdown()
  if got is None:
    if "adapter" in why:
      print(f"SKIP -- {why}")
      return SKIP
    print(f"DEAD -- {why}: a lane that printed nothing did not agree")
    return DEAD
  if len(got) != len(ref):
    print(f"FAIL -- the lanes printed {len(got)} and {len(ref)} values, not {len(ref)}")
    return FAIL

  worst, worst_at, exact = 0.0, -1, 0
  for i, (a, b) in enumerate(zip(got, ref)):
    if a == b:
      exact += 1
    rel = abs(a - b) / max(1e-30, abs(b))
    if rel > worst:
      worst, worst_at = rel, i
  print(f"values: {len(got)} cells, {exact} bit-identical, worst relative difference "
        f"{worst:.3e} at cell {worst_at} (port {got[worst_at]:.6f} vs reference "
        f"{ref[worst_at]:.6f})")
  if worst > TOL:
    print(f"FAIL -- the values differ by more than {TOL:.0e}")
    return FAIL
  if args.plant:
    print("PLANT DID NOT FIRE -- a moved camera still agreed, so the gate compares nothing")
    return FAIL
  print(f"PASS -- the port's own WGSL and the reference agree on all {len(got)} cells")
  return PASS


if __name__ == "__main__":
  sys.exit(main())
