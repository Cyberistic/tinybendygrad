# whose IDENTITY `_base_storage is base._storage` depends on (device.py:111), so a

import Base
import ./LAWS/spec.bend as S


type AEnt is Data:
  AEnt{ix: U32, nm: String}

def AEnt.ix(x: AEnt) -> U32:
  match x:
    case AEnt{ix, nm}: ix

def AEnt.nm(x: AEnt) -> String:
  match x:
    case AEnt{ix, nm}: nm

type Mk is Data:
  Mk{m: U32}

def Mk.m(+x: Mk) -> U32:
  match x:
    case Mk{m}: m

# `contextlib.suppress(Exception)` is the seam and a bit is the whole of it.
def bit(+m: Mk, ix: U32) -> Bool:
  U32.is_eq(U32.and(U32.shrn(Mk.m(m), U32.to_nat(U32.sub(ix, 1))), 1), 1)


def part.at(m: Maybe<&2, String>) -> String:
  Maybe.default(&2, String, m, "")

def part(ix: String, k: Nat) -> String:
  part.at(List.get(&2, String, String.split(ix, ':'), k))

# `ix.split(":", 1)[0]` -- `get_class`'s `x` (device.py:36), `is_disk_device`'s
def head(ix: String) -> String:
  part(ix, 0n)

# `device[len(d):]` -- the WHOLE rest of the string from the first colon on.
def rest_of(t: List<&2, String>) -> String:
  match t:
    case Nil{}: ""
    case h <> Nil{}: String.concat([":", h])
    case h <> u: String.concat([":", h, ":", String.join(u, ":")])

def canon.go(+s: String, xs: List<&2, String>) -> String:
  match xs:
    case Nil{}: String.to_upper(s)
    case h <> t: String.concat([String.to_upper(h), rest_of(t)])

def strip0.go(+r: String, k: Nat, cut: Bool) -> String:
  match cut:
    case True{}: String.take(r, k)
    case False{}: r

def strip0(+r: String) -> String:
  strip0.go(r, Nat.sub(String.length(r), 2n), String.ends_with(r, ":0"))

# -- device.py:26.
def canon(+s: String) -> String:
  strip0(canon.go(s, String.split(s, ':')))

def canon_device.multi(ixs: List<&2, String>) -> List<&2, String>:
  match ixs:
    case Nil{}: Nil{}
    case h <> t: List.append(&2, String, [canon(h)], canon_device.multi(t))

# device.py:70-72, `is_disk_device`: `any(d.split(":", 1)[0].upper() in
def is_disk_head(+h: String) -> Bool:
  Bool.or(String.eq(h, "DISK"), String.eq(h, "NVME"))

def is_disk(ixs: List<&2, String>) -> Bool:
  match ixs:
    case Nil{}: False{}
    case +k <> t: Bool.pick(Bool, is_disk_head(String.to_upper(head(k))), True{}, is_disk(t))

# `ALL_DEVICES` -- device.py:20. Nine names, and THE ORDER IS THE POLICY.

def all_devices() -> List<&2, AEnt>:
  [AEnt{1, "METAL"}, AEnt{2, "AMD"}, AEnt{3, "NV"}, AEnt{4, "CUDA"},
   AEnt{5, "QCOM"}, AEnt{6, "CL"}, AEnt{7, "CPU"}, AEnt{8, "DSP"},
   AEnt{9, "WEBGPU"}]

# device.py:46-48 + :58, the scan and the `next`. FIRST-WINS over the table,
def avail(+m: Mk, es: List<&2, AEnt>) -> String:
  match es:
    case Nil{}: ""
    case +k <> t: Bool.pick(String, bit(m, AEnt.ix(k)), AEnt.nm(k), avail(m, t))

# (device.py:34-37) is

type DEnt is Data:
  DEnt{ix: U32, head: String, cls: String}

def registry() -> List<&2, DEnt>:
  [DEnt{1, "amd", "AMDDevice"}, DEnt{2, "bend", "BendDevice"},
   DEnt{3, "cl", "CLDevice"}, DEnt{4, "cpu", "CPUDevice"},
   DEnt{5, "cuda", "CUDADevice"}, DEnt{6, "disk", "DiskDevice"},
   DEnt{7, "dsp", "DSPDevice"}, DEnt{8, "hip", "HIPDevice"},
   DEnt{9, "metal", "MetalDevice"}, DEnt{10, "npy", "NpyDevice"},
   DEnt{11, "null", "NullDevice"}, DEnt{12, "nv", "NVDevice"},
   DEnt{13, "python", "PythonDevice"}, DEnt{14, "qcom", "QCOMDevice"},
   DEnt{15, "rdma", "RDMADevice"}, DEnt{16, "webgpu", "WebGPUDevice"},
   DEnt{17, "nvme", "NVMEDevice"}]

def DEnt.ix(x: DEnt) -> U32:
  match x:
    case DEnt{ix, hd, cls}: ix

def DEnt.head(x: DEnt) -> String:
  match x:
    case DEnt{ix, hd, cls}: hd

# The first-wins scan, and 0 is Python's `ImportError` from an empty list.
def claim_row(es: List<&2, DEnt>, +h: String) -> U32:
  match es:
    case Nil{}: 0
    case +k <> t: Bool.pick(U32, String.eq(DEnt.head(k), h), DEnt.ix(k), claim_row(t, h))

def dcls(ix: String) -> U32:
  claim_row(registry(), String.to_lower(head(ix)))

# THE OPENED SET. `_opened_devices` (device.py:24) is a `set[str]` that grows by

type Reg is Data:
  Reg{open: List<&2, String>}

# `reg_open` takes the name already canonicalized, because device.py:30
def reg_has(es: List<&2, String>, +t: String) -> Bool:
  match es:
    case Nil{}: False{}
    case k <> r: Bool.pick(Bool, String.eq(k, t), True{}, reg_has(r, t))

def reg_open.go(+es: List<&2, String>, +t: String) -> List<&2, String>:
  Bool.pick(List<&2, String>, reg_has(es, t), es, List.append(&2, String, es, [t]))

def Reg.open(+r: Reg) -> List<&2, String>:
  match r:
    case Reg{open}: open

# device.py:31, `assert ALLOW_DEVICE_USAGE or ix.split(":")[0] in
def tag_of(+h: String) -> U32:
  Bool.pick(U32, String.eq(h, "DISK"), 6,
    Bool.pick(U32, String.eq(h, "NPY"), 10, Bool.pick(U32, String.eq(h, "PYTHON"), 13, 0)))

def allowed(allow: Bool, ix: String) -> Bool:
  Bool.or(allow, U32.is_ne(tag_of(head(ix)), 0))

# device.py:418, `f"CPU:{self.peer_group[7:]}" if self.peer_group.startswith(
def host_name.go(+peer: String, hcq: String, remote: Bool) -> String:
  match remote:
    case True{}: String.concat(["CPU:", String.drop(peer, 7n)])
    case False{}: hcq

def host_name(+peer: String, hcq: String) -> String:
  host_name.go(peer, hcq, String.starts_with(peer, "remote:"))

# The environment variable that selects a renderer, device.py:482-483:
def rm(+r: String, +d: String) -> String:
  Bool.pick(String, String.is_empty(r), d, r)

def rm_prefix.go(r: String, d: String, has: Bool) -> String:
  match has:
    case True{}: String.drop(r, String.length(d))
    case False{}: r

def rm_prefix(+r: String, +d: String) -> String:
  rm_prefix.go(r, d, String.starts_with(r, d))

def rm_suffix.go(+r: String, s: String, has: Bool) -> String:
  match has:
    case True{}: String.take(r, Nat.sub(String.length(r), String.length(s)))
    case False{}: r

def rm_suffix(+r: String, +s: String) -> String:
  rm_suffix.go(r, s, String.ends_with(r, s))

def go_keep(w: Bool, k: Bool) -> U32:
  Bool.pick(U32, Bool.or(w, Bool.not(k)), 1, 0)

def iface_filter(+m: Mk, es: List<&2, AEnt>, +want_mock: Bool, acc: U32) -> U32:
  match es:
    case Nil{}: acc
    case k <> t: iface_filter(m, t, want_mock,
                              U32.add(acc, go_keep(want_mock, bit(m, AEnt.ix(k)))))

# device.py:55, `assert (dev:=next((d for d in self._devices if d not in
def stems() -> List<&2, AEnt>:
  [AEnt{1, "AMD"}, AEnt{2, "BEND"}, AEnt{3, "CL"}, AEnt{4, "CPU"},
   AEnt{5, "CUDA"}, AEnt{6, "DISK"}, AEnt{7, "DSP"}, AEnt{8, "HIP"},
   AEnt{9, "METAL"}, AEnt{10, "NPY"}, AEnt{11, "NULL"}, AEnt{12, "NV"},
   AEnt{13, "NVME"}, AEnt{14, "PYTHON"}, AEnt{15, "QCOM"}, AEnt{16, "RDMA"},
   AEnt{17, "WEBGPU"}]

def legacy_off(+h: String) -> Bool:
  Bool.or(String.eq(h, "DISK"), String.eq(h, "NPY"))

def go_dep(+m: Mk, h: String, ix: U32) -> U32:
  Bool.pick(U32, Bool.and(bit(m, ix), Bool.not(legacy_off(h))), 1, 0)

def deprecated(+m: Mk, es: List<&2, AEnt>, acc: U32) -> U32:
  match es:
    case Nil{}: acc
    case +k <> t: deprecated(m, t, U32.add(acc, go_dep(m, AEnt.nm(k), AEnt.ix(k))))

# THE PROFILE RECORDS, device.py:74-84. Four frozen dataclasses, and the only

type PEnt is Data:
  PEnt{st_id: U32, en_id: U32}

# device.py:508, `replace(e, st_id=2*i, en_id=2*i+1) for i,(_, e) in
def renum(en: U32) -> U32:
  U32.mul(U32.sub(en, 1), 2)

# BUFFERS. `BufferSpec` (device.py:88) is five flags; `external_ptr: int|None`

type Bspec is Data:
  Bspec{uncached: Bool, cpu_access: Bool, host: Bool, nolru: Bool, ext_ptr: Bool}

def spec() -> Bspec:
  Bspec{False{}, False{}, False{}, False{}, False{}}

# The allocator's two support flags (device.py:262). `HostAllocator.__init__`
def supports(disk: Bool, xfer: Bool) -> List<&2, U32>:
  [Bool.to_u32(disk), Bool.to_u32(xfer)]

def host_supports() -> List<&2, U32>:
  supports(False{}, False{})

# `MultiBuffer` (device.py:97-107): `size` and `dtype` are `bufs[0]`'s, and
type Multi is Data:
  Multi{devs: List<&2, U32>, nbytes: U32, dt: S.Dt}

def Multi.nbytes(+x: Multi) -> U32:
  match x:
    case Multi{devs, nbytes, dt}: nbytes

# `BufferStorage` (device.py:110): `buf`, `meta`, `host` and the `maps` dict of
type Bar is Data:
  Bar{ns: List<&2, Bn>}

def bar_empty() -> Bar:
  Bar{Nil{}}

# `self._base if self._base is not None else self` (device.py:143) is exactly
type Bn is Data:
  Bn{self_ix: U32, dev: U32, size: U32, dt: S.Dt, off: U32, base: U32,
     has_base: Bool, addr: U32, spec: Bspec}

type BFound is Data:
  BFound{ar: Bar, i: U32}

def BFound.ar(+f: BFound) -> Bar:
  match f:
    case BFound{ar, i}: ar

def BFound.i(+f: BFound) -> U32:
  match f:
    case BFound{ar, i}: i

def Bar.nodes(+ar: Bar) -> List<&2, Bn>:
  match ar:
    case Bar{ns}: ns

def bar_at.go(ns: List<&2, Bn>, n: Nat) -> Maybe<&1, Bn>:
  match ns n:
    case Nil{} _:
      None{}
    case k <> t 0n:
      Some{k}
    case k <> t 1n+p:
      bar_at.go(t, p)

def bar_bot() -> Bn:
  Bn{0, 0, 0, S.uint8(), 0, 0, False{}, 0, spec()}

def bar_at(+ar: Bar, i: U32) -> Bn:
  Maybe.default(&1, Bn, bar_at.go(Bar.nodes(ar), U32.to_nat(i)), bar_bot())

def bar_next(+ar: Bar) -> U32:
  U32.from_nat(List.length(&2, Bn, Bar.nodes(ar)))

def Bn.self_ix(+x: Bn) -> U32:
  match x:
    case Bn{self_ix, dev, size, dt, off, base, has_base, addr, sp}: self_ix

def Bn.dev(+x: Bn) -> U32:
  match x:
    case Bn{self_ix, dev, size, dt, off, base, has_base, addr, sp}: dev

def Bn.size(+x: Bn) -> U32:
  match x:
    case Bn{self_ix, dev, size, dt, off, base, has_base, addr, sp}: size

def Bn.dt(+x: Bn) -> S.Dt:
  match x:
    case Bn{self_ix, dev, size, dt, off, base, has_base, addr, sp}: dt

def Bn.off(+x: Bn) -> U32:
  match x:
    case Bn{self_ix, dev, size, dt, off, base, has_base, addr, sp}: off

def Bn.base(+x: Bn) -> U32:
  match x:
    case Bn{self_ix, dev, size, dt, off, base, has_base, addr, sp}: base

def Bn.has_base(+x: Bn) -> Bool:
  match x:
    case Bn{self_ix, dev, size, dt, off, base, has_base, addr, sp}: has_base

def Bn.addr(+x: Bn) -> U32:
  match x:
    case Bn{self_ix, dev, size, dt, off, base, has_base, addr, sp}: addr

# device.py:153, `self.size * self.dtype.itemsize`. The one line of Buffer
def nbytes.go(+b: Bn) -> U32:
  U32.mul(Bn.size(b), S.Dt.itemsize(Bn.dt(b)))

def nbytes(+ar: Bar, i: U32) -> U32:
  nbytes.go(bar_at(ar, i))

# device.py:143, `self._base if self._base is not None else self`. Idempotent,
def base_of.go(+b: Bn) -> U32:
  match b:
    case Bn{self_ix, dev, size, dt, off, base, has_base, addr, sp}:
      match has_base:
        case True{}: base
        case False{}: self_ix

# device.py:167, `self._storage is not None and (self._base is None or
def is_allocated.go(+b: Bn, same: Bool) -> U32:
  Bool.to_u32(Bool.and(U32.is_ne(Bn.addr(b), 0),
    Bool.or(Bool.not(Bn.has_base(b)), same)))

def is_allocated.bar(+ar: Bar, +b: Bn) -> U32:
  is_allocated.go(b, U32.is_eq(Bn.addr(b), Bn.addr(bar_at(ar, base_of.go(b)))))

# device.py:131-132, the base-case asserts. The device equality is the one a
def bvalid_base.s(+sb: Bn, +sn: Bn) -> Bool:
  Bool.and(Bool.not(Bn.has_base(sb)), U32.is_eq(Bn.dev(sn), Bn.dev(sb)))

def bnew.stamp(b: Bn, ix: U32) -> Bn:
  match b:
    case Bn{self_ix, dev, size, dt, off, base, has_base, addr, sp}:
      Bn{ix, dev, size, dt, off, base, has_base, addr, sp}

def bnew.grow(ns: List<&2, Bn>, b: Bn, ix: U32) -> Bar:
  Bar{List.append(&2, Bn, ns, [bnew.stamp(b, ix)])}

def bnew.of(+ar: Bar) -> BFound:
  BFound{ar, U32.sub(bar_next(ar), 1)}

def bnew(+ar: Bar, b: Bn) -> BFound:
  bnew.of(bnew.grow(Bar.nodes(ar), b, bar_next(ar)))

def root(dev: U32, size: U32, dt: S.Dt, sp: Bspec) -> Bn:
  Bn{0, dev, size, dt, 0, 0, False{}, 0, sp}

# device.py:252-254,
def bview.go(+ar: Bar, dev: U32, boff: U32, base: U32, size: U32, dt: S.Dt,
             off: U32) -> BFound:
  bnew(ar, Bn{0, dev, size, dt, U32.add(boff, off), base, True{}, 0, spec()})

def bview.s(+ar: Bar, +b: Bn, size: U32, dt: S.Dt, off: U32) -> BFound:
  bview.go(ar, Bn.dev(b), Bn.off(b), base_of.go(b), size, dt, off)

def bview(+ar: Bar, i: U32, size: U32, dt: S.Dt, off: U32) -> BFound:
  bview.s(ar, bar_at(ar, i), size, dt, off)

def dev_name(d: U32) -> String:
  match d:
    case 1: "METAL"
    case 2: "AMD"
    case 3: "NV"
    case 4: "CUDA"
    case 5: "QCOM"
    case 6: "CL"
    case 7: "CPU"
    case 8: "DSP"
    case 9: "WEBGPU"
    case 11: "NULL"
    case _: ""

# device.py:172, `if not self.device.startswith("NULL") and self.size >
type Cap is Data:
  Cap{cap: U32, size: U32, ext: Bool}

# device.py:189, `GlobalCounters.mem_used += self.nbytes` and the per-device
def go_add_same(+b: Bn, dev: U32) -> Bool:
  U32.is_eq(Bn.dev(b), dev)

def go_add2(+b: Bn, dev: U32) -> U32:
  Bool.pick(U32, go_add_same(b, dev), nbytes.go(b), 0)

def mem_used(+ar: Bar, ixs: List<&2, U32>, +dev: U32, acc: U32) -> U32:
  match ixs:
    case Nil{}: acc
    case k <> t: mem_used(ar, t, dev, U32.add(acc, go_add2(bar_at(ar, k), dev)))

# ALLOCATORS. `Allocator` (device.py:259) is the cache, and the cache has ONE

type Flags is Data:
  Flags{nolru: Bool, ext: Bool}

def Bspec.go(+x: Bspec) -> Flags:
  match x:
    case Bspec{uncached, cpu_access, host, nolru, ext_ptr}: Flags{nolru, ext_ptr}

def recycled.go(+f: Flags) -> Bool:
  match f:
    case Flags{nolru, ext}: match nolru ext:
      case False{} False{}: True{}
      case _ _: False{}

# device.py:280, `if LRU and self.lru and not spec.nolru and
def recycled(glru: Bool, lru: Bool, sp: Bspec) -> Bool:
  Bool.and(Bool.and(glru, lru), recycled.go(Bspec.go(sp)))

# device.py:270, `if len(c:=self.cache[(size, options)]): return c.pop()`.
def last.go(t: List<&2, U32>) -> U32:
  match t:
    case Nil{}: 0
    case h <> Nil{}: h
    case _ <> u: last.go(u)

def alloc_take(free: List<&2, U32>) -> U32:
  last.go(free)

# device.py:283-286, `free_cache`: drain every bucket. The count is the number
def freed(xs: List<&2, U32>, acc: U32) -> U32:
  match xs:
    case Nil{}: acc
    case k <> t: freed(t, U32.add(acc, 1))

# device.py:328, `if Device[buf.device].host != self.dev.host: raise`. A host
def map_ok(src_host: U32, dev_host: U32) -> Bool:
  U32.is_eq(src_host, dev_host)

# device.py:330, `def _offset(self, buf, size, offset): return buf + offset`.
def host_offset(buf: U32, off: U32) -> U32:
  U32.add(buf, off)

# device.py:271-276, the OOM retry. `_alloc` is a WALL; the CONTROL FLOW is
def alloc_try(n: U32) -> U32:
  Bool.pick(U32, U32.is_eq(n, 2), 0, 1)

# COMPILERS. `Compiler` (device.py:336) with an empty `compile` -- the NOTE says
def compile(src: String) -> String:
  src

# device.py:340, `if self.cachekey is None or (lib := diskcache_get(...)) is
def needs_compile(ck: Bool, hit: Bool) -> Bool:
  Bool.or(Bool.not(ck), Bool.not(hit))

# device.py:356-362, `TinyELF`. `lib` is bytes, `name` a string, `target` a
type Amt is Data:
  Amt{n: U32, a: U32}

def round_up2(a: U32, q: U32) -> U32:
  U32.div(q, a)

def round_up.go(x: Amt) -> U32:
  match x:
    case Amt{n, +a}: U32.mul(round_up2(a, U32.add(n, U32.sub(a, 1))), a)

def round_up(n: U32, a: U32) -> U32:
  round_up.go(Amt{n, a})

# device.py:364-368,
type Sig is Data:
  Sig{at: U32, next: U32}

def Sig.at(x: Sig) -> U32:
  match x:
    case Sig{at, next}: at

def Sig.next(x: Sig) -> U32:
  match x:
    case Sig{at, next}: next

type Ent is Data:
  Ent{off: U32, k: U32}

def go_slot.go(e: Ent) -> Sig:
  match e:
    case Ent{+off, +k}: Sig{round_up(off, k), U32.add(round_up(off, k), k)}

def go_slot(off: U32, k: U32) -> Sig:
  go_slot.go(Ent{off, k})

def isig.step(s: Sig, acc: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, acc, [Sig.at(s)])

def isig.go(sig: List<&2, U32>, +off: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match sig:
    case Nil{}: acc
    case +k <> t: isig.go(t, Sig.next(go_slot(off, k)),
                         isig.step(go_slot(off, k), acc))

def iter_sig(sig: List<&2, U32>) -> List<&2, U32>:
  isig.go(sig, 0, Nil{})

# device.py:439, `Buffer(self.device, 2, dtypes.uint64, options=BufferSpec(
def timeline_size() -> U32:
  2

def timeline_bytes() -> U32:
  U32.mul(timeline_size(), S.Dt.itemsize(S.uint64()))

# `Compiled` (device.py:375). The composition, and the numbers every backend
def dev_id.go(m: Maybe<&2, Nat>) -> U32:
  match m:
    case None{}: 0
    case Some{n}: U32.from_nat(n)

def dev_id(ix: String) -> U32:
  dev_id.go(Nat.read(part(ix, 1n)))

# `Compiled.link_bufs` (device.py:377) and `Compiled.link_buffer` (device.py:411).
def COLON_C() -> Char: Char.from_u32(58)
def UNDER_C() -> Char: Char.from_u32(95)

def tn.put(+h: Char, +acc: List<&2, Char>) -> List<&2, Char>:
  List.append(&2, Char, acc, [Bool.pick(Char, Char.is_eq(h, COLON_C()), UNDER_C(), h)])

def tn.go(n: Nat, cs: List<&2, Char>, acc: List<&2, Char>) -> List<&2, Char>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case h <> t: tn.go(m, t, tn.put(h, acc))

def tn(+s: String) -> String:
  String.to_lower(String.from_list(tn.go(List.length(&2, Char, String.to_list(s)), String.to_list(s), Nil{})))

def to_name(parts: List<&2, String>) -> String:
  tn(String.join(parts, "_"))

type Lk is Data:
  Lk{name: String, kind: U32, buf: U32}

type LkHit is Data:
  LkHit{found: Bool, kind: U32, buf: U32}

type LkTwo is Data:
  LkTwo{h1: LkHit, h2: LkHit}

def link_add(+regs: List<&2, Lk>, +name: String, kind: U32, buf: U32) -> List<&2, Lk>:
  List.append(&2, Lk, regs, [Lk{name, kind, buf}])

# `def link_buffer(self, b:UOp) -> Buffer|None: return None` (device.py:411) --
type Hook is Data:
  Hook{has: Bool, buf: U32}

def link_buffer_base() -> Hook:
  Hook{False{}, 0}

type LkRes is Data:
  LkRes{level: U32, kind: U32, buf: U32}

def LkRes.level(x: LkRes) -> U32:
  match x:
    case LkRes{level, kind, buf}: level

def LkRes.kind(x: LkRes) -> U32:
  match x:
    case LkRes{level, kind, buf}: kind

def LkRes.buf(x: LkRes) -> U32:
  match x:
    case LkRes{level, kind, buf}: buf


def link_hook(hook: Hook) -> LkRes:
  match hook:
    case Hook{has, buf}:
      match has:
        case True{}: LkRes{3, 2, buf}
        case False{}: LkRes{4, 2, 0}

# The DEVICE-SCOPED hit, which is the registry's second key.
def link_dev(level: U32, h: LkHit, hook: Hook) -> LkRes:
  match h:
    case LkHit{found, kind, buf}:
      match found:
        case True{}: LkRes{U32.add(level, 1), kind, buf}
        case False{}: link_hook(hook)

# The PLAIN hit, which is the registry's FIRST key.
def link_plain(level: U32, h1: LkHit, h2: LkHit, hook: Hook) -> LkRes:
  match h1:
    case LkHit{found, kind, buf}:
      match found:
        case True{}: LkRes{level, kind, buf}
        case False{}: link_dev(level, h2, hook)

def link_two(level: U32, two: LkTwo, hook: Hook) -> LkRes:
  match two:
    case LkTwo{h1, h2}: link_plain(level, h1, h2, hook)

def link_scan.go(es: List<&2, Lk>, +k1: String, +k2: String, a1: LkHit, a2: LkHit) -> LkTwo:
  match es:
    case Nil{}: LkTwo{a1, a2}
    case e <> t:
      match e:
        case Lk{+name, +kind, +buf}:
          link_scan.go(t, k1, k2,
                       Bool.pick(LkHit, String.eq(name, k1), LkHit{True{}, kind, buf}, a1),
                       Bool.pick(LkHit, String.eq(name, k2), LkHit{True{}, kind, buf}, a2))

def link_scan(es: List<&2, Lk>, +k1: String, +k2: String) -> LkTwo:
  link_scan.go(es, k1, k2, LkHit{False{}, 2, 0}, LkHit{False{}, 2, 0})

def link_resolve(regs: List<&2, Lk>, name: Maybe<&2, String>, dev: String, hook: Hook) -> LkRes:
  match name:
    case None{}: LkRes{0, 2, 0}
    case Some{+n}: link_two(1, link_scan(regs, n, to_name([dev, n])), hook)

def lk_ar16(+ar: Bar) -> Bar:
  BFound.ar(bnew(ar, root(7, 16, S.uint8(), spec())))

def lk_ar64.go(n: Nat, +ar: Bar) -> Bar:
  match n:
    case 0n: ar
    case 1n+m: lk_ar64.go(m, BFound.ar(bnew(ar, root(7, 64, S.uint8(), spec()))))

def lk_arena() -> Bar:
  lk_ar16(lk_ar64.go(6n, BFound.ar(bnew(bar_empty(), bar_bot()))))
