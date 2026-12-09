#   * `Cn`/`cn_slot`/`cn_walk` -- upstream's `struct.pack_into` slot walk (`tinygrad/runtime/ops_cpu.py:58-59 symbol=__call__`), with
import ../helpers.bend as H
import ../device.bend as D
import ../LAWS/spec.bend as S
import ./support/compiler_cpu.bend as CC
import ./support/trace.bend as T

# (device.py:365-368) as

type Cn is Data:
  Cn{at: U32, next: U32}







# `layout_args`' offsets and `ops_cpu.py:70`'s val slots are the SAME walk, and
# ops_cpu.py:16, `MAP_JIT = 0x0800`, with the NOTE that Python 3.13 adds it to
# ops_cpu.py:40, `mmap.MAP_ANON|mmap.MAP_PRIVATE|(MAP_JIT if OSX else 0)`.
# ops_cpu.py:54, `libc.MS_SYNC | libc.MS_INVALIDATE` == 4|2.
# ops_cpu.py:78, the MEM_RELEASE flag in the VirtualFree call: 0x8000.
# ops_cpu.py:19, `DLL('m', 'm')`. The second name is a constant and the first is
# THE BUG, MEASURED. ops_cpu.py:21 builds the loader's search set as

# ops_cpu.py:19, `'System' if OSX else 'kernel' if WIN else 'gcc_s'`. The two
def cpu.rt_lib_name.os(win: Bool) -> String: Bool.pick(String, win, "kernel", "gcc_s")

def cpu.rt_lib_name(osx: Bool, win: Bool) -> String:
  Bool.pick(String, osx, "System", cpu.rt_lib_name.os(win))

def cpu.link_libs(osx: Bool, win: Bool) -> List<&2, String>:
  ["m", cpu.rt_lib_name(osx, win), "/usr/lib/libobjc.dylib"]

# ops_cpu.py:91, `{'amd64':'x86_64', 'aarch64':'arm64'}.get(m, m) + ",native"`.
type Ca is Data:
  Ca{ix: U32, from: String, to: String}

def ca_table() -> List<&2, Ca>:
  [Ca{1, "amd64", "x86_64"}, Ca{2, "aarch64", "arm64"}]

type Cam is Data:
  Cam{hit: Bool, to: String}

def Cam.hit(x: Cam) -> Bool:
  match x:
    case Cam{hit, to}: hit

def Cam.to(x: Cam) -> String:
  match x:
    case Cam{hit, to}: to

def Ca.lookup.at(r: Ca, m: String) -> Cam:
  match r:
    case Ca{ix, from, to}: Cam{String.eq(from, m), to}

def Ca.lookup.go(n: Nat, +m: String, rs: List<&2, Ca>, got: Cam) -> Cam:
  match n:
    case 0n: got
    case 1n+p:
      match rs:
        case Nil{}: got
        case h <> t:
          +c: Cam = Ca.lookup.at(h, m)
          Ca.lookup.go(p, m, t, Bool.pick(Cam, Cam.hit(c), c, got))

# answers ITSELF. Two callers share this scan -- ops_cpu.py:91's arch map and
def Ca.lookup(+m: String, +rs: List<&2, Ca>) -> Cam:
  Ca.lookup.go(List.length(&2, Ca, rs), m, rs, Cam{False{}, m})

def cpu.arch_of(+m: String) -> String:
  String.concat([Cam.to(Ca.lookup(m, ca_table())), ",native"])

# ops_cpu.py:88, `len(parts:=device.split(':')) == 3`. `String.split` always
def cpu.nparts(dev: String) -> U32: U32.from_nat(List.length(&2, String, String.split(dev, ':')))

def cpu.is_remote(dev: String) -> Bool: U32.is_eq(cpu.nparts(dev), 3)

# ops_cpu.py:89, `f"remote:{device[4:]}:0"` -- the peer group handed to
def cpu.remote_peer(dev: String) -> String:
  String.concat(["remote:", String.drop(dev, 4n), ":0"])

# ops_cpu.py:90, the four renderers, IN ORDER. `Compiled._select_renderer`
type Cr is Data:
  Cr{ix: U32, nm: String}

def cpu.renderers() -> List<&2, Cr>:
  [Cr{1, "ClangRenderer"}, Cr{2, "CPULLVMRenderer"}, Cr{3, "LVPRenderer"}, Cr{4, "X86Renderer"}]

# ops_cpu.py:68, `props={"copy": 0}` -- the CPU has no copy queue, so a staging copy is a
def CALL_MEMMOVE() -> U32: 5
# :40 mmap, :41 mv_address, :44 the write, :56 CFUNCTYPE.
def CALL_MMAP() -> U32: 13
# :63 the remote RPC/POST pair, :65 the cpu_profile enter, :72 the call itself.
def CALL_FXN() -> U32: 21
# :78 VirtualFree, :95 the remote PING.
# ops_null.py:61 the EMULATE assert. It is the only call in either file whose
# `ops_null.py:61`'s `assert emu == ""` refusing to build a device -- and the

def Tr.of() -> T.Tr: T.Tr{Nil{}, 0, False{}, 0, 0}

def Tr.reset(+t: T.Tr) -> T.Tr:
  match t:
    case T.Tr{calls, next, refused, nth, at}: T.Tr{Nil{}, 0, refused, 0, 0}
def key(+t: T.Tr, k: U32) -> List<&2, U32>: T.Tr.args(k, T.Tr.calls(t))

# ops_null.py:35, `submit` returns
type Sub is Data:
  Sub{ix: U32, nm: String}

# THE CPU PROGRAM STATE. `ops_cpu.py:24` writes four attributes in one

type Prog is Data:
  Prog{name: String, sig: List<&2, U32>, lvp: Bool, elf: Bool, osx: Bool,
       rt: Bool, addr: U32, liblen: U32, t: T.Tr}

def Prog.of(name: String, sig: List<&2, U32>, lvp: Bool, elf: Bool, osx: Bool,
            rt: Bool, liblen: U32) -> Prog:
  Prog{name, sig, lvp, elf, osx, rt, 0, liblen, Tr.of()}

def Prog.t(p: Prog) -> T.Tr:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: t


def Prog.lvp(p: Prog) -> Bool:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: lvp

def Prog.addr(p: Prog) -> U32:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: addr

def Prog.liblen(p: Prog) -> U32:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: liblen

def prog.at(p: Prog, addr: U32, k: U32, arg: U32) -> Prog:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, ad, liblen, t}:
      Prog{name, sig, lvp, elf, osx, rt, addr, liblen, T.Tr.emit(k, arg, t)}

# ops_cpu.py:26 -- the remote branch, `dev.remote.rpc(RemoteCmd.LOAD_PROG,
def prog.remote.at(lvp: Bool, p: Prog) -> Prog:
  match p:
    case Prog{name, sig, lv, elf, osx, rt, addr, +liblen, +t}:
      Prog{name, sig, lvp, elf, osx, rt, T.Tr.len(t), liblen,
           T.Tr.emit(3, liblen, t)}

# ops_cpu.py:28, `PAGE_EXECUTE_READWRITE, MEM_COMMIT, MEM_RESERVE = 0x40,
def cpu.wr_flags() -> U32: U32.or(U32.or(64, 4096), 8192)

# ops_cpu.py:40 -- `mmap.mmap(-1, len(obj.lib), MAP_ANON|MAP_PRIVATE|(MAP_JIT
def cpu.map_flags(osx: Bool) -> U32:
  Bool.pick(U32, osx,
    U32.or(U32.or(4096, 2048), 2),
    U32.or(4096, 2))

# ops_cpu.py:41 -- `self.addr = mv_address(self.mem)`. `mv_address` is
def prog.mmap(p: Prog) -> Prog:
  match p:
    case Prog{name, sig, lvp, elf, +osx, rt, addr, liblen, +t}:
      Prog{name, sig, lvp, elf, osx, rt, T.Tr.len(t), liblen,
           T.Tr.emit(CALL_MMAP(), cpu.map_flags(osx), t)}

def prog.address(+p: Prog) -> Prog:
  prog.at(p, T.Tr.len(Prog.t(p)), 14, Prog.liblen(p))

# ops_cpu.py:43 `pthread_jit_write_protect_np(False)` and :45 the same with
def prog.wp.off(+p: Prog) -> Prog: prog.at(p, Prog.addr(p), 11, 0)
def prog.wp.on(+p: Prog) -> Prog: prog.at(p, Prog.addr(p), 12, 1)

def prog.wp.off_at(osx: Bool, +p: Prog) -> Prog:
  match osx:
    case True{}: prog.wp.off(p)
    case False{}: p

def prog.wp.on_at(osx: Bool, +p: Prog) -> Prog:
  match osx:
    case True{}: prog.wp.on(p)
    case False{}: p

def cpu.load_raw(elf: Bool) -> U32:
  Bool.pick(U32, elf, 2, 1)

def prog.load.at(elf: Bool, +p: Prog) -> Prog:
  prog.at(p, Prog.addr(p), cpu.load_raw(elf), Prog.liblen(p))

# ops_cpu.py:44, `self.mem.write(loaded:=self._load(obj.lib, mv_address(self.mem)))`.
def prog.write(+p: Prog) -> Prog: prog.at(p, Prog.addr(p), 15, Prog.liblen(p))

# ops_cpu.py:51-54 -- `if 'rt' in DLL._loaded_: rt_lib["__clear_cache"](addr,
def prog.cache.at(rt: Bool, +addr: U32, +p: Prog) -> Prog:
  match rt:
    case True{}: prog.at(p, addr, 9, addr)
    case False{}: prog.at(p, addr, 10, 6)

# ops_cpu.py:56 -- `ctypes.CFUNCTYPE(None, ctypes.c_void_p)(self.addr) if self.lvp
def prog.fxn.at(lvp: Bool, +p: Prog) -> Prog:
  prog.at(p, Prog.addr(p), 16, Bool.to_u32(lvp))

# ops_cpu.py:27-36, `elif sys.platform == "win32":`. Its five seam calls are
def prog.win.at(lvp: Bool, +p: Prog) -> Prog:
  +p1: Prog = prog.at(p, T.Tr.len(Prog.t(p)), 4, cpu.wr_flags())
  +p2: Prog = prog.at(p1, Prog.addr(p1), CALL_MEMMOVE(), Prog.liblen(p1))
  +p3: Prog = prog.at(p2, Prog.addr(p2), 6, 0)
  +p4: Prog = prog.at(p3, Prog.addr(p3), 7, Prog.liblen(p3))
  prog.fxn.at(lvp, p4)

# ops_cpu.py:23-56 -- `__init__` as the step list it is. The order IS the
def prog.posix(+p: Prog, +lvp: Bool, +elf: Bool, +osx: Bool, +rt: Bool) -> Prog:
  +p1: Prog = prog.mmap(p)
  +p2: Prog = prog.address(p1)
  +p3: Prog = prog.wp.off_at(osx, p2)
  +p4: Prog = prog.write(prog.load.at(elf, p3))
  +p5: Prog = prog.wp.on_at(osx, p4)
  +p6: Prog = prog.cache.at(rt, Prog.addr(p5), p5)
  prog.fxn.at(lvp, p6)

def prog.posix.at(local: Bool, +p: Prog, +lvp: Bool, +elf: Bool, +osx: Bool, +rt: Bool) -> Prog:
  Bool.pick(Prog, local, prog.posix(p, lvp, elf, osx, rt), p)

# ops_cpu.py:67-71 -- the LVP argument buffer, which is the one piece of
def prog.nargs(nbufs: U32, nvals: U32) -> U32: U32.add(nbufs, nvals)

# :67, the bytearray length. 12 bytes of header plus 8 bytes per argument.
def lvp.size(nbufs: U32, nvals: U32) -> U32: U32.add(12, U32.mul(prog.nargs(nbufs, nvals), 8))

# ops_cpu.py:58-73 -- `__call__` as the step list it is.
def prog.remote_tag(wait: Bool) -> U32:
  Bool.pick(U32, wait, 17, 18)

def prog.call.remote(+p: Prog, nbufs: U32, nvals: U32, wait: Bool) -> Prog:
  prog.at(p, Prog.addr(p), prog.remote_tag(wait), prog.nargs(nbufs, nvals))

def prog.profile(+p: Prog) -> Prog: prog.at(p, Prog.addr(p), 19, 0)

def prog.fxn.lvp(+p: Prog, nbufs: U32, nvals: U32) -> Prog:
  prog.at(p, Prog.addr(p), 20, lvp.size(nbufs, nvals))

def prog.fxn.plain(+p: Prog, nbufs: U32, nvals: U32) -> Prog:
  prog.at(p, Prog.addr(p), CALL_FXN(), prog.nargs(nbufs, nvals))

def prog.call.local(+p: Prog, +nbufs: U32, +nvals: U32) -> Prog:
  +p1: Prog = prog.profile(p)
  Bool.pick(Prog, Prog.lvp(p1), prog.fxn.lvp(p1, nbufs, nvals), prog.fxn.plain(p1, nbufs, nvals))

def prog.call.at(+p: Prog, nbufs: U32, nvals: U32, wait: Bool, remote: Bool) -> Prog:
  match remote:
    case True{}: prog.call.remote(p, nbufs, nvals, wait)
    case False{}: prog.call.local(p, nbufs, nvals)

# ops_cpu.py:75-78 -- `__del__`, the ONLY teardown either backend has, and it

def prog.del.at(remote: Bool, win: Bool, +p: Prog) -> Prog:
  match remote win:
    case False{} True{} : prog.at(p, 0, 22, 32768)
    case _ _            : p

# ops_cpu.py:80-96 -- `CPUDevice`, and it is the SMALLEST device in tinygrad:

type Cpu is Data:
  Cpu{dev: String, arch: String, remote: Bool, peer: String,
      renders: List<&2, Cr>, dev_id: U32, t: T.Tr}

def Cpu.dev(c: Cpu) -> String:
  match c:
    case Cpu{dev, arch, remote, peer, renders, dev_id, t}: dev

def Cpu.arch(c: Cpu) -> String:
  match c:
    case Cpu{dev, arch, remote, peer, renders, dev_id, t}: arch

def Cpu.remote(c: Cpu) -> Bool:
  match c:
    case Cpu{dev, arch, remote, peer, renders, dev_id, t}: remote

def Cpu.peer(c: Cpu) -> String:
  match c:
    case Cpu{dev, arch, remote, peer, renders, dev_id, t}: peer

def Cpu.renders(c: Cpu) -> List<&2, Cr>:
  match c:
    case Cpu{dev, arch, remote, peer, renders, dev_id, t}: renders

def Cpu.dev_id(c: Cpu) -> U32:
  match c:
    case Cpu{dev, arch, remote, peer, renders, dev_id, t}: dev_id

def Cpu.t(c: Cpu) -> T.Tr:
  match c:
    case Cpu{dev, arch, remote, peer, renders, dev_id, t}: t


# THE OTHER ARM IS INHERITED: `Compiled.__init__` (device.py:398) sets
def cpu.peer.at(remote: Bool, dev: String, got: String) -> String:
  match remote:
    case True{}: cpu.remote_peer(dev)
    case False{}: got

def cpu.peer_of(remote: Bool, +dev: String) -> String:
  cpu.peer.at(remote, dev, D.head(dev))

def cpu.synchronize.at(remote: Bool, +c: Cpu) -> Cpu:
  match remote:
    case True{}:
      Cpu{Cpu.dev(c), Cpu.arch(c), Cpu.remote(c), Cpu.peer(c), Cpu.renders(c),
          Cpu.dev_id(c), T.Tr.emit(23, 0, Cpu.t(c))}
    case False{}: c







# UPSTREAM's SEQUENCE, `tinygrad/runtime/ops_cpu.py:23-46`:
def cpu.cc_argv_str(cc: String, arch: String) -> String:
  String.join(CC.ClangCompiler.compile_argv(cc, String.split(arch, ',')), "\n")

def Cpu.compile(src: String, argv: String) -> IO(Result<&1, &1, U32 & String, String>):
  import "./ops_cpu.c"
  import "./ops_cpu.js"

def Cpu.exec(img: String, bufs: String, sizes: String) -> IO(Result<&1, &1, U32 & String, String>):
  import "./ops_cpu.c"
  import "./ops_cpu.js"

def ush(+xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: ush(t, U32.show(x) <> acc)

def lrow(nm: String, +xs: List<&2, U32>) -> IO(Unit):
  IO.print(String.concat([nm, "=", String.join(ush(xs, Nil{}), ",")]))


def nth(xs: List<&2, U32>, k: Nat) -> U32: Maybe.default(&2, U32, List.get(&2, U32, xs, k), 0)


def row(nm: String, b: Bool) -> IO(Unit): IO.print(String.concat([nm, "=", Bool.show(b)]))


