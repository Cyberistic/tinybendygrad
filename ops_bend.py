# a bend port of the python uops emulator (the fork of ops_python.py, which is the oracle for this)
#
# tinygrad schedules onto Device['BEND'] exactly as it does PYTHON -- same Compiled device, same
# HostAllocator, same Renderer base, so the same kernels come out of the scheduler. The difference is
# where they RUN: ops_python base64-pickles the uops and walks them in this process, while BendRenderer
# writes the v1 wire packet and BendProgram hands it to tinybendygrad/runtime/ops_python.bend, one
# subprocess per launch.
#
# THE WIRE, v1.1 (ASCII text, one launch per packet). This is the executor's own format, taken from the
# header of tinybendygrad/runtime/ops_python.bend, which is authoritative for the spellings:
#
#   line 1      bendexec1 <nuops> <nbuffers>
#   uop lines   <idx>: <OP> <dtype|-> <arg|-> <src1> <src2> ...     1-based, in post-order
#   buffer ln   <nbytes> <hex-bytes>
#
# <idx> walks the renderer's own uop list in the order it arrives. That list is ALREADY in post-order:
# every uop's srcs sit at a lower index, except Ops.END and Ops.BACKEDGE, which point BACK at their
# Ops.RANGE by construction. encode() asserts the ordering rather than sorting, because a silent sort
# would hide a scheduler change that broke it, and the executor's decoder is written against post-order.
#
# <dtype> is the BARE dtype name -- "int", "uint", "float", "bool", "weakint", "void" -- which is what
# the executor's to_dtype already parses. Only the four it ports (i32 u32 f32 bool) have one; a dtype
# outside them is that executor's wall 1, and wire_dtype raises NotImplementedError naming it rather
# than emitting a name it would refuse or misread.
#
# <arg> is `-` for every op that does not need a payload, which is most of them: a RANGE's trip count is
# its src[0], a CAST's target is the line's own <dtype>, and STACK/AFTER/BITCAST carry their whole
# meaning in their srcs. Four ops carry one:
#
#   CONST   c:<decimal-int> for an int, f:<8 hex digits, the f32 bit pattern> for a float. The c:/f:
#           prefix is what tells the executor the two weak carriers apart.
#   PARAM   k:param:<nbytes>:<g|l|r|a>. There are no DEFINE_* ops in this tinygrad: ops_python.py:99,105
#           spells a PARAM plus an AddrSpace, so the addrspace rides here. g binds the next packet
#           buffer, r allocates zeros, a reads a `vals` entry. nbytes is max_numel()*dtype.itemsize, the
#           same extent ops_python gives its memoryview, so a bitcast wider than the buffer round-trips.
#   BUFFER  k:buffer:<nbytes>. Kernel-local scratch; allocates zeros and consumes NO packet buffer
#           (ops_python.py:104 allocates; only PARAM pops pbufs).
#   SPECIAL k:sp:<gidx0|gidx1|gidx2|lidx0|lidx1|lidx2>. u.arg is already that name.
#
# <nbuffers> counts the PARAMs of addrspace g or l -- one buffer line each, in uop order, because
# ops_python.py:104 pops pbufs in exactly that order. BendProgram hands them over in that same order.
#
# Two further <arg> payloads, both forced by a line of ops_python that this port has to answer:
#
#   k:vec:<max_numel>        on LOAD and STORE. ops_python.py:88,137 branch on u.max_numel()
#                             (`load_sz`, and `u.max_numel() > 1` on the store), and a real reduce DOES
#                             vectorize -- measured 4 on LOAD and STORE across a 42-kernel sweep -- so
#                             this cannot be left implicit. `-` means 1.
#   k:idx:<scale>            on INDEX and SHRINK. 0 is the ALU arm (ops_python.py:114 reindexes an ALU
#                             value); otherwise src[0].dtype.itemsize // src[0].src[0].dtype.itemsize, the
#                             BITCAST scale, and `-` is the plain 1. The image arm needs src[0]'s shape
#                             and is the executor's wall, so wire_arg raises on it.
#
# Two of its consequences reach this file:
#   - local_size is NOT a launch argument: the command line is `PACKET gx gy gz vals...`, because the
#     executor is warp 1 and reads every `lidxK` as 0. A local_size above 1 raises rather than
#     silently launching as if it were 1, and BendRenderer.has_local keeps the scheduler from making one.
#   - packet buffers are keyed by POSITION, not by an index the encoder writes, which is why WRITEBACK
#     below counts buffer PARAMs rather than reading an index out of the arg.
#
# PACKET.out is the same buffer block the input carried, one line per buffer in the same order, holding
# whatever the kernel left behind. BendProgram copies back the STORE-reachable ones and drops the rest
# (see WRITEBACK), so a read-only input is never written.
#
# The executor is compiled once into tinygrad's cache dir, keyed by ops_python.bend's mtime and size:
#   ./bin/bend tinybendygrad/runtime/ops_python.bend -o <cache>/bend-executor-<key>
# Missing ./bin/bend or ops_python.bend raises with the path it wanted. A launch is a subprocess, so the
# -o out.js lane is NOT used: bun's startup would be paid per kernel on top of the executor's own work.
#
# COST, stated rather than hidden: one subprocess per launch plus a hex round trip of every buffer. See
# the timing table in the agent report. tinygrad's runtime_cache means a program is only re-launched when
# its AST changes, so a steady-state loop pays this once per unique kernel, not once per iteration.

import os, time, struct, hashlib, functools, subprocess, tempfile, pathlib, platform
from dataclasses import dataclass
from tinygrad.dtype import DType, AddrSpace, dtypes
from tinygrad.helpers import cache_dir, is_image_shape, to_mv, getenv
from tinygrad.device import HostAllocator, Compiled, Compiler, Program, TinyELF
from tinygrad.uop.ops import Ops, UOp
from tinygrad.runtime.ops_python import PythonRenderer
from tinygrad.renderer.cstyle import ClangRenderer   # the target/Compiler/matcher PortRenderer inherits

def _repo_root() -> pathlib.Path:
  """the ancestor that holds the port this module drives. DERIVED, NOT COUNTED.

  `parents[2]` was right while this file lived at `tinygrad/runtime/ops_bend.py` and wrong the
  moment it moved to the repo root (c2a66ea41, R100 -- byte-identical, so the bug came in with
  the MOVE, not with an edit). MEASURED: with `parents[2]` the BEND device raised "BEND needs
  /Users/cyberistic/src/bin/bend, which is not there" and `gates/ops_python_exec-gate.py` died
  on a traceback instead of REFUSING. A COUNT of parents is a hand list of a layout."""
  for p in pathlib.Path(__file__).resolve().parents:
    if (p/"tinybendygrad"/"runtime"/"ops_python.bend").exists(): return p
  raise RuntimeError(f"no ancestor of {__file__} holds tinybendygrad/runtime/ops_python.bend")

BEND = _repo_root()                                              # the repo root: ./bin and tinybendygrad resolve from here
BEND_SRC = BEND/"tinybendygrad"/"runtime"/"ops_python.bend"   # ONE .bend per upstream .py: the port of ops_python.py IS the executor
BEND_BIN = BEND/"bin"/"bend"

# encoding

# THE DTYPES THE WIRE NAMES -- a VOCABULARY, not a promise to execute. The executor parses every
# one of these and REFUSES the ones it cannot execute at its own parse (`dt_executable`), naming
# the packet as refused. That split is the honest one: a RENDER is a string and is correct for
# `i64` (a schedule-only test never launches), while an EXECUTION of `i64` would need a 64-bit
# carrier this device does not have -- `Elem` is one U32, so widening this set without the
# executor's refusal buys `[0,0,0,0]` for `(int64 ones) << 40` where CPython answers 2**40.
# MEASURED with `.agents/slop/dtypelane/i64plant.py`.
#
# AND ONE OF THEM IS A BYTE WORD. `Buf.make` takes the storage word from the dtype's own itemsize
# (`ops_python.bend:Buf.make`), so a u8 buffer is indexed and stored by the byte, and a byte value
# is EXACT in a 32-bit Elem. What is NOT exact without an explicit rule is an ALU result:
# `truncate[dtypes.uint8]` is `ctypes.c_uint8`, so CPython wraps at 8 bits where a 32-bit lane
# wraps at 32. The executor carries that rule as `dt_mask`, in the VALUE rather than in the store,
# because a u8 store keeps the low byte either way.
#
# WHAT IS NOT HERE IS THE ENCODING, NOT THE NAMING. `half`, `bfloat16`, the fp8s and `f64` would
# need a different `<arg>` for CONST (`f:<8 hex>` IS an f32 bit pattern, so an f16 constant would
# be emitted as a FLOAT32 and misread rather than refused), and the narrow signed ints would need a
# sign-extending load. `i64`'s constant has no such ambiguity: `c:<decimal>` is parsed by `U32.read`,
# so a wide constant makes the executor REFUSE the packet at parse -- loud, and not a misreading.
LANES: frozenset[DType] = frozenset({dtypes.int, dtypes.uint, dtypes.uint8, dtypes.long, dtypes.ulong,
                                     dtypes.float, dtypes.bool})

def wire_dtype(u:UOp) -> str:
  # `to_dtype` is dtype.py's `getattr(dtypes, name.lower())`, so it wants the ATTRIBUTE name.
  # This used to be `INVERSE_DTYPES_DICT[u.dtype.name]`, and that map is DELETED upstream as of
  # 793abbb1 ("modernize tinygrad's dtype to match rust"), so `import tinygrad.dtype` raised
  # ImportError and the whole BEND device was dead. `u.dtype.name` is now correct on its own:
  # the rename made `DType.name` EQUAL the attribute -- uint32's name went from "unsigned int"
  # (which needed the inverse map to become "uint") to "u32", which `getattr(dtypes, "u32")`
  # resolves directly. The old comment below is what the rename invalidated.
  if u.dtype in LANES or u.dtype in (dtypes.void, dtypes.weakint, dtypes.weakfloat): return u.dtype.name
  raise NotImplementedError(f"BEND v1 has no lane for {u.dtype} (on {u.op.name}); it has {sorted(LANES, key=str)}")

def wire_width(u:UOp) -> int:
  """u.max_numel(), the element count of a vector-valued uop. ops_python's LOAD and STORE both branch
  on it (`load_sz := u.max_numel()`, `u.max_numel() > 1`), and a real reduce DOES vectorize: measured
  max_numel 4 on LOAD/STORE across 42 kernels, so this is not a shape the wire may leave implicit."""
  try: return u.max_numel()
  except RuntimeError: return 1                                   # BARRIER and friends have no shape

def wire_arg(u:UOp) -> str:
  # A1: PARAM and BUFFER plus an addrspace letter. g binds the next packet buffer, r allocates zeros,
  # a reads a vals entry. There is no `l` PARAM in practice -- ops_python gives LOCAL to BUFFER --
  # but the executor parses it, so it is spelled rather than refused.
  if u.op is Ops.BUFFER: return f"k:buffer:{u.max_numel()*u.dtype.itemsize}"
  if u.op is Ops.PARAM:
    letter = "a" if u.addrspace is AddrSpace.ALU else {"GLOBAL": "g", "REG": "r"}[u.addrspace.name]
    return f"k:param:{u.max_numel()*u.dtype.itemsize}:{letter}"
  if u.op is Ops.CONST: return f"c:{u.arg:d}" if isinstance(u.arg, int) else f"f:{struct.pack('<f', u.arg).hex()}"
  if u.op is Ops.SPECIAL: return f"k:sp:{u.arg}"
  # A3: INDEX/SHRINK carry the PRECOMPUTED scale. 0 is the ALU arm (ops_python.py:114 reindexes an
  # ALU value), otherwise src[0].dtype.itemsize // src[0].src[0].dtype.itemsize; `-` is the plain 1.
  # The image arm is unreachable without a shape, which is the executor's wall.
  if u.op in (Ops.INDEX, Ops.SHRINK):
    s = u.src[0]
    if s.addrspace is AddrSpace.ALU: return "k:idx:0"
    if is_image_shape(s._shape): raise NotImplementedError(f"BEND v1 has no image addressing for INDEX over {s._shape}")
    if s.op is Ops.BITCAST: return f"k:idx:{s.dtype.itemsize // s.src[0].dtype.itemsize}"
    return "-"
  # A2: LOAD/STORE vector width, `-` when it is 1.
  if u.op in (Ops.LOAD, Ops.STORE): return "-" if (n:=wire_width(u)) == 1 else f"k:vec:{n}"
  return "-"

def encode(uops:list[UOp]) -> str:
  """the uop half of the packet: header plus one line per uop. No buffers -- those are per-launch."""
  idx: dict[UOp, int] = {u:i for i,u in enumerate(uops)}
  # A1: <nbuffers> counts the PARAMs that bind a packet buffer, which is ops_python's pbufs order:
  # the PARAMs of addrspace g or l, in uop order. A PARAM of addrspace a reads `vals` instead.
  for u in uops:
    for s in u.src: assert s in idx, f"{u.op.name} reads {s.op.name}, which is not in the uop list"
  nbufs = sum(u.op is Ops.PARAM and u.addrspace is not AddrSpace.ALU for u in uops)
  lines = [f"bendexec1 {len(uops)} {nbufs}"]
  for i, u in enumerate(uops):
    for s in u.src: assert idx[s] < i, f"{u.op.name} at {i} reads {s.op.name} at {idx[s]}: not post-order"
    lines.append(f"{i+1}: {u.op.name} {wire_dtype(u)} {wire_arg(u)} {' '.join(str(idx[s]+1) for s in u.src)}".rstrip())
  return "\n".join(lines) + "\n"

# the executor

@functools.cache
def executor() -> pathlib.Path:
  """the compiled executor, built once per ops_python.bend (mtime+size keyed) and cached beside tinygrad's"""
  for p in (BEND_BIN, BEND_SRC):
    if not p.exists(): raise RuntimeError(f"BEND needs {p}, which is not there")
  st = BEND_SRC.stat()
  out = pathlib.Path(cache_dir)/f"bend-executor-{hashlib.sha256(f'{st.st_mtime_ns}:{st.st_size}'.encode()).hexdigest()[:16]}"
  if not out.exists():
    with tempfile.TemporaryDirectory() as td:
      tmp = pathlib.Path(td)/out.name
      r = subprocess.run([str(BEND_BIN), str(BEND_SRC), "-o", str(tmp)], capture_output=True, text=True)
      if r.returncode != 0:
        raise RuntimeError(f"{BEND_BIN} could not build {BEND_SRC} (exit {r.returncode}):\n{(r.stdout + r.stderr).strip()}")
      out.parent.mkdir(parents=True, exist_ok=True)
      os.replace(tmp, out)                                         # atomic: a killed build is never a stale binary
  return out

# the packet, read back

@dataclass(frozen=True)
class UOpLine:
  op: str
  dtype: str
  arg: str
  srcs: tuple[int, ...]

def is_buf(arg:str) -> bool:
  """A1: a PARAM that binds a packet buffer is addrspace g (or l); a is a vals entry, r is scratch."""
  return arg.startswith("k:param:") and arg.rsplit(":", 1)[1] in ("g", "l")
def buf_extent(arg:str) -> int: return int(arg.split(":")[2])      # k:param:<nbytes>:<letter>

def parse(packet:str) -> tuple[list[UOpLine], int]:
  """the uop lines back out of a packet. The executor decodes the SEMANTICS; this only recovers the
  shape BendProgram needs to marshal buffers, which is why it stops at op names and index lists."""
  head, *body = packet.splitlines()
  if not head.startswith("bendexec1 "): raise ValueError(f"BEND packet must start with bendexec1, got {head!r}")
  _, nuops, nbufs = head.split()
  lines = []
  for raw in body[:int(nuops)]:
    _, op, dtype, arg, *srcs = raw.split()
    lines.append(UOpLine(op, dtype, arg, tuple(int(s) for s in srcs)))
  return lines, int(nbufs)

# runtime

class BendProgram(Program['BendDevice']):
  # THE SIGNATURE IS UPSTREAM's, AND IT WAS NOT. `tinygrad/device.py:409` calls
  # `unwrap(self.runtime_t)(self, obj, links=links)` and the base `Program.__init__`
  # (`device.py:366`) declares `links:dict[str,Program[DeviceType]]`; `ops_cpu.py:21` and
  # `ops_python.py:48` both spell it `links:dict[str,<ThisProgram>]` and store it as `self.links`.
  # This file took TWO parameters, so EVERY interpreter-lane launch raised
  # `TypeError: BendProgram.__init__() got an unexpected keyword argument 'links'` -- MEASURED
  # 2026-12-05, on a one-element add. The port's own file had not moved with the oracle it drives.
  # A NON-EMPTY `links` IS REFUSED rather than ignored: the wire has no link section, so honouring
  # one is impossible and dropping one would be a silent wrong answer.
  def __init__(self, dev:'BendDevice', obj:TinyELF, links:dict[str,'BendProgram']):
    if links: raise NotImplementedError(f"BEND v1 links nothing, and this program was given {len(links)}: {sorted(links)}")
    self.links = links
    self.src = obj.lib.decode()
    self.uops, self.nbufs = parse(self.src)
    # A1: the packet's buffers, in the order ops_python pops them: the PARAMs of addrspace g or l, by
    # uop order. Each entry is how many bytes that buffer spans.
    self.in_bufs: list[int] = [buf_extent(u.arg) for u in self.uops if is_buf(u.arg)]
    # WRITEBACK: ops_python mutates buffers in place, and only ever through a STORE, so the set it can
    # change is exactly the PARAMs a STORE reaches through INDEX/SHRINK/BITCAST/AFTER/STACK. Only those
    # come back out of PACKET.out; a read-only input is never written.
    self.out_bufs: set[int] = set()
    for u in self.uops:
      if u.op != "STORE": continue
      b = u.srcs[0]-1
      while self.uops[b].op in {"INDEX", "SHRINK", "BITCAST", "AFTER", "STACK"}: b = self.uops[b].srcs[0]-1
      if is_buf(self.uops[b].arg): self.out_bufs.add(sum(is_buf(x.arg) for x in self.uops[:b]))

  # A BUFFER COSTS TWO BYTES OF WIRE PER BYTE OF MEMORY, because the packet is ASCII hex and the
  # executor parses it with a fold. MEASURED on the u8 copy packet `test_mnist_dataset` renders, at
  # growing buffer sizes: 16 MiB parses in 13.5 s, 32 MiB is `SIGBUS` (`bend: memory fault (machine
  # stack overflow?)`), and 47 MiB is the size that test needs. A packet the executor cannot parse
  # is REFUSED here with its size named; the alternative is that crash, inside a `RuntimeError` that
  # echoes 94 MB of hex.
  # TODO(p3): lift this by not hex-encoding the buffers -- the executor's `Mem` is a byte list, and
  # the wire is the only reason a 47 MB buffer is 94 MB of text.
  PACKET_MAX = 8 << 20

  def __call__(self, *bufs, global_size:tuple[int,int,int]=(1,1,1), local_size:tuple[int,int,int]=(1,1,1),
               vals:tuple[int, ...]=(), wait=False, **kw) -> float:
    exe, st = executor(), time.perf_counter()
    if (total:=sum(self.in_bufs)) > self.PACKET_MAX:
      raise NotImplementedError(f"BEND v1 carries every buffer as hex text and this executor cannot parse "
                                f"{total} bytes of them (measured: 16 MiB parses, 32 MiB is a SIGBUS)")
    views = [to_mv(b, nb) for b, nb in zip(bufs, self.in_bufs)]
    with tempfile.TemporaryDirectory() as td:
      pkt = pathlib.Path(td)/"PACKET.in"
      pkt.write_text(self.src + "".join(f"{len(v)} {bytes(v).hex()}\n" for v in views))
      # v1.1's command line is `PACKET gx gy gz vals...`: local_size is NOT an argument, because the
      # executor is warp 1 and reads every `lidxK` as 0. See its header, "LOCAL SIZE IS NOT A v1
      # ARGUMENT". A local_size above 1 would silently change nothing, so say so instead.
      if local_size != (1, 1, 1): raise NotImplementedError(f"BEND v1 is warp 1, so it cannot launch with local_size={local_size}")
      r = subprocess.run([str(exe), str(pkt), *map(str, (*global_size, *vals))], capture_output=True, text=True)
      if r.returncode != 0:
        raise RuntimeError(f"the Bend executor exited {r.returncode} on:\n{pkt.read_text()}\n{r.stdout}{r.stderr}")
      out = (pathlib.Path(td)/"PACKET.out").read_text().splitlines()
    if len(out) != self.nbufs: raise RuntimeError(f"BEND executor wrote {len(out)} buffers, the packet had {self.nbufs}")
    for i, ln in enumerate(out):
      if i in self.out_bufs: views[i][:] = bytes.fromhex(ln.split()[1])
    return time.perf_counter() - st

class BendCompiler(Compiler):
  def compile(self, src:str) -> bytes: return src.encode()      # pass-through: the source IS the packet

class BendRenderer(PythonRenderer):
  """same schedules, same supported_dtypes, same tensor cores as ops_python; only the render differs"""
  compiler = BendCompiler()
  # v1.1 is warp 1: local_size is not a launch argument and every lidxK reads as 0, so no axis may be
  # split to LOCAL. `has_local` is the lever the scheduler actually consults (opt/heuristic.py:163) --
  # local_max only groups dims that are already local, and does not stop the split.
  has_local = False
  def render(self, uops:list[UOp]) -> str: return encode(uops)

# => AND `BEND_C=1` MAKES THE LANE COMPILE C INSTEAD OF INTERPRETING. MEASURED:
# the interpreter is 56x slower than the PYTHON device on `(A @ B) @ C` (29 973 ms
# vs 533 ms for a 16x16, `.agents/slop/perf/REPORT.md`), and `sample` puts 95% of
# its time in Bend's own `term_drop`/`span_fade` -- so the cost is in the runtime,
# not in this file.
#
# => AND THE C IS THE SAME C THE PORT RENDERS: `tinybendygrad/renderer/cstyle.bend`
# and CPython's `ClangRenderer` are BYTE-IDENTICAL on all 30 kernel-text rows in
# `gates/cstyle-live.rows` (measured; `.agents/slop/perf/REPORT.md` §2), so this lane
# executes the port's own emitted code through the CC compiler, the loader and the
# call that `.agents/slop/cpuseam/verify.sh` proves byte-identical to CPython's CPU
# device on five real MNIST kernels.
#
# => AND IT IS A FLAG AND NOT A REPLACEMENT, because the interpreter IS this
# lane's definition (`BendRenderer`/`BendProgram` above, and the header's "the
# difference is where they RUN"). Both stay; `BEND_C` picks which one runs.
# THE DEFAULT IS THE COMPILED LANE, AND IT IS `1` BECAUSE THE INTERPRETER IS 168x SLOWER.
# MEASURED 2026-11-02 at 32x32 `(A@B)@C`: compiled 1.36 ms, interpreter 228.46 ms, tinygrad's own
# CPU device 1.209 ms. Both lanes agree with CPython exactly (max|PYTHON-BEND| = 0.000e+00), so the
# flag is a SPEED choice and not a correctness one; `BEND_C=0` still selects the interpreter.
BEND_C = getenv("BEND_C", 1)
# AND THE COMPILED LANE RENDERS WITH THE PORT'S OWN `cstyle.bend`, NOT TINYGRAD's.
# MEASURED 2026-11-03: byte-identical C for the 32x32 kernel (5251 B each way), so this is a
# self-containment choice and not a correctness one. `BEND_PORT_C=0` selects tinygrad's renderer.
BEND_PORT_C = getenv("BEND_PORT_C", 1)

class PortRenderer(ClangRenderer):
  """THE PORT's OWN `cstyle.bend` RENDERS THE C; `ClangRenderer` KEEPS EVERYTHING ELSE.

  MEASURED 2026-11-03: for the 32x32 `(A@B)@C` kernel's live uop list (634 uops), this renderer emits
  **5251 B and `ClangRenderer` emits 5251 B -- BYTE-IDENTICAL**. So the compiled lane can render with
  the port's own code and nothing else about the device changes: `ClangRenderer` still supplies the
  target, the Compiler and the pattern matcher, because those are not what the port ports.

  **A RENDER COSTS ONE `bun` RUN, NOT ONE BUILD.** `portc.render_live` compiles `renderer/live.bend` ONCE
  into a JS artifact (keyed on every source that can change the C) and then feeds it the kernel as text.
  MEASURED 2026-11-03, cold, on live kernels: the literal path's per-kernel `bin/bend` build is ~1 s
  (941 ms for a driver holding ONE kernel, 967 ms for one holding SIX -- the cost is the typecheck of the
  closure), while the live path is ~40 ms of `bun` start-up plus the parse. `render` is still content-cached
  by `portc`, so an unchanged uop list costs nothing after the first launch.
  It does NOT fall back to tinygrad's renderer on failure: a silent fallback is exactly the bug that
  hid a 168x-slower lane behind a dead branch.
  """
  def render(self, uops:list[UOp]) -> str:
    import sys as _sys
    _sys.path.insert(0, str(BEND/".agents"/"slop"/"cpuseam"))
    import portc
    return portc.render_live(uops)

class BendDevice(Compiled):
  # `renderers` IS A CLASS ATTRIBUTE AT THIS PIN, NOT A CONSTRUCTOR ARGUMENT. The re-vendor
  # changed `Compiled.__init__` from `(device, allocator, renderers, runtime, arch=, props=)` to
  # `(device, allocator, runtime, arch=, props=)` and moved the renderer list onto the class
  # (`tinygrad/device.py:347` reads `Device.get_class(t.device).renderers`, so an INSTANCE
  # attribute would not be seen). MEASURED 2026-12-06: the old call raised
  # `TypeError: Compiled.__init__() got multiple values for argument 'arch'`, which `Device`
  # reports as `RuntimeError: no target for BEND` -- so the whole device was unopenable and the
  # MNIST harness died before its first launch. Same class as the `links=` drift in d748ed082.
  renderers = [PortRenderer] if (BEND_C and BEND_PORT_C) else ([ClangRenderer] if BEND_C else [BendRenderer])
  def __init__(self, device:str):
    # `CPUProgram.__init__` reads `dev.remote` DIRECTLY (tinygrad/runtime/ops_cpu.py:26) and
    # `CPUDevice.__init__` is what sets it (ops_cpu.py:71), so a `Compiled` device that hands
    # `CPUProgram` to `super().__init__` MUST set it first. Without this the compiled lane raised
    # AttributeError and the device fell back to the interpreter: 228.46 ms vs 1.36 ms at 32x32.
    self.remote = None
    # THE GONE PROPERTY, IN THE FORM UPSTREAM STILL READS. `has_copy_queue` was deleted and
    # `props["copy"]` replaced it (tinygrad/codegen/hcq2.py:230), so a `@property` here would be code
    # NOTHING reads and the default 1 would claim a copy queue this device does not have.
    props = {"copy": 0}
    if BEND_C:
      from tinygrad.runtime.ops_cpu import CPUProgram
      super().__init__(device, HostAllocator(self), CPUProgram, props=props,
        arch={'amd64': 'x86_64', 'aarch64': 'arm64'}.get(m := platform.machine().lower(), m) + ",native")
      return
    super().__init__(device, HostAllocator(self), BendProgram, props=props)