#   * `Cn`/`cn_slot`/`cn_walk` -- upstream's `struct.pack_into` slot walk (`tinygrad/runtime/ops_cpu.py:58-59 symbol=__call__`), with
import ../helpers.bend as H
import ../device.bend as D
import ../LAWS/spec.bend as S
import ./support/compiler_cpu.bend as CC
import ./support/trace.bend as T

# (device.py:365-368) as

type Cn is Data:
  Cn{at: U32, next: U32}

def Cn.at(c: Cn) -> U32:
  match c:
    case Cn{at, next}: at

def Cn.next(c: Cn) -> U32:
  match c:
    case Cn{at, next}: next

def cn_slot.of(e: Cn) -> Cn:
  match e:
    case Cn{+at, +next}: Cn{at, U32.add(at, next)}

def cn_slot(off: U32, +k: U32) -> Cn: cn_slot.of(Cn{D.round_up(off, k), k})

def cn_step(off: U32, k: U32, acc: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, acc, [Cn.at(cn_slot(off, k))])

def cn_walk(n: Nat, ks: List<&2, U32>, +off: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p:
      match ks:
        case Nil{}: acc
        case +k <> t: cn_walk(p, t, Cn.next(cn_slot(off, k)), cn_step(off, k, acc))

# `layout_args`' offsets and `ops_cpu.py:70`'s val slots are the SAME walk, and
def pk.offsets(+ks: List<&2, U32>) -> List<&2, U32>:
  cn_walk(List.length(&2, U32, ks), ks, 0, Nil{})

# ops_cpu.py:16, `MAP_JIT = 0x0800`, with the NOTE that Python 3.13 adds it to
def cpu.map_jit() -> U32: 2048

# ops_cpu.py:40, `mmap.MAP_ANON|mmap.MAP_PRIVATE|(MAP_JIT if OSX else 0)`.
def cpu.map_anon() -> U32: 4096
def cpu.map_private() -> U32: 2

# ops_cpu.py:54, `libc.MS_SYNC | libc.MS_INVALIDATE` == 4|2.
def cpu.ms_flags() -> U32: 6

# ops_cpu.py:78, the MEM_RELEASE flag in the VirtualFree call: 0x8000.
def cpu.mem_release() -> U32: 32768

# ops_cpu.py:19, `DLL('m', 'm')`. The second name is a constant and the first is
def cpu.lib_m() -> String: "m"

# THE BUG, MEASURED. ops_cpu.py:21 builds the loader's search set as

def cpu.lib_objc() -> String: "/usr/lib/libobjc.dylib"

# ops_cpu.py:19, `'System' if OSX else 'kernel' if WIN else 'gcc_s'`. The two
def cpu.rt_lib_name.os(win: Bool) -> String: Bool.pick(String, win, "kernel", "gcc_s")

def cpu.rt_lib_name(osx: Bool, win: Bool) -> String:
  Bool.pick(String, osx, "System", cpu.rt_lib_name.os(win))

def cpu.link_libs(osx: Bool, win: Bool) -> List<&2, String>:
  [cpu.lib_m(), cpu.rt_lib_name(osx, win), cpu.lib_objc()]

# ops_cpu.py:91, `{'amd64':'x86_64', 'aarch64':'arm64'}.get(m, m) + ",native"`.
type Ca is Data:
  Ca{ix: U32, from: String, to: String}

def Ca.to(r: Ca) -> String:
  match r:
    case Ca{ix, from, to}: to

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

def Cr.nm(r: Cr) -> String:
  match r:
    case Cr{ix, nm}: nm

def cpu.renderers() -> List<&2, Cr>:
  [Cr{1, "ClangRenderer"}, Cr{2, "CPULLVMRenderer"}, Cr{3, "LVPRenderer"}, Cr{4, "X86Renderer"}]

# ops_cpu.py:68, `props={"copy": 0}` -- the CPU has no copy queue, so a staging copy is a
def cpu.copy_prop() -> U32: 0

def CALL_LOAD_RAW() -> U32: 1
def CALL_LOAD_JIT() -> U32: 2
def CALL_LOAD_PROG() -> U32: 3
def CALL_VIRTUAL_ALLOC() -> U32: 4
def CALL_MEMMOVE() -> U32: 5
def CALL_GET_PROCESS() -> U32: 6
def CALL_FLUSH_ICACHE() -> U32: 7
# :40 mmap, :41 mv_address, :44 the write, :56 CFUNCTYPE.
def CALL_MMAP() -> U32: 13
def CALL_MV_ADDRESS() -> U32: 14
def CALL_MEM_WRITE() -> U32: 15
def CALL_CFUNCTYPE() -> U32: 16
# :63 the remote RPC/POST pair, :65 the cpu_profile enter, :72 the call itself.
def CALL_RPC() -> U32: 17
def CALL_POST() -> U32: 18
def CALL_PROFILE() -> U32: 19
def CALL_FXN_LVP() -> U32: 20
def CALL_FXN() -> U32: 21
# :78 VirtualFree, :95 the remote PING.
def CALL_VIRTUAL_FREE() -> U32: 22
def CALL_PING() -> U32: 23
# ops_null.py:61 the EMULATE assert. It is the only call in either file whose
def CALL_ASSERT_EMULATE() -> U32: 24

# `ops_null.py:61`'s `assert emu == ""` refusing to build a device -- and the



type Tr is Data:
  Tr{calls: List<&2, T.Call>, refused: Bool}

def Tr.of() -> Tr: Tr{Nil{}, False{}}

def Tr.calls(t: Tr) -> List<&2, T.Call>:
  match t:
    case Tr{calls, refused}: calls

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, refused}: refused

def Tr.here(t: Tr) -> U32: U32.from_nat(List.length(&2, T.Call, Tr.calls(t)))

def Tr.emit.go(+refused: Bool, k: U32, arg: U32, +calls: List<&2, T.Call>) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls, List.append(&2, T.Call, calls, [T.Call{k, arg}])),
     refused}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, refused}: Tr.emit.go(refused, k, arg, calls)

def Tr.reset(t: Tr) -> Tr:
  match t:
    case Tr{calls, refused}: Tr{Nil{}, refused}



def seen(+t: Tr) -> U32: U32.from_nat(List.length(&2, T.Call, Tr.calls(t)))
def key(+t: Tr, k: U32) -> List<&2, U32>: T.Tr.args(k, Tr.calls(t))

# ops_null.py:35, `submit` returns
type Sub is Data:
  Sub{ix: U32, nm: String}

def Sub.nm(r: Sub) -> String:
  match r:
    case Sub{ix, nm}: nm

def nr.submit_graph() -> List<&2, Sub>:
  [Sub{1, "PARAM"}, Sub{2, "CONST"}, Sub{3, "INDEX"}, Sub{4, "PARAM"},
   Sub{5, "INDEX"}, Sub{6, "LOAD"}, Sub{7, "STORE"}]

# THE CPU PROGRAM STATE. `ops_cpu.py:24` writes four attributes in one

type Prog is Data:
  Prog{name: String, sig: List<&2, U32>, lvp: Bool, elf: Bool, osx: Bool,
       rt: Bool, addr: U32, liblen: U32, t: Tr}

def Prog.of(name: String, sig: List<&2, U32>, lvp: Bool, elf: Bool, osx: Bool,
            rt: Bool, liblen: U32) -> Prog:
  Prog{name, sig, lvp, elf, osx, rt, 0, liblen, Tr.of()}

def Prog.t(p: Prog) -> Tr:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: t

def Prog.name(p: Prog) -> String:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: name

def Prog.sig(p: Prog) -> List<&2, U32>:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: sig

def Prog.lvp(p: Prog) -> Bool:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: lvp

def Prog.elf(p: Prog) -> Bool:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: elf

def Prog.osx(p: Prog) -> Bool:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: osx

def Prog.rt(p: Prog) -> Bool:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: rt

def Prog.addr(p: Prog) -> U32:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: addr

def Prog.liblen(p: Prog) -> U32:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: liblen

def prog.at(p: Prog, addr: U32, k: U32, arg: U32) -> Prog:
  match p:
    case Prog{name, sig, lvp, elf, osx, rt, ad, liblen, t}:
      Prog{name, sig, lvp, elf, osx, rt, addr, liblen, Tr.emit(k, arg, t)}

# ops_cpu.py:26 -- the remote branch, `dev.remote.rpc(RemoteCmd.LOAD_PROG,
def prog.remote.at(lvp: Bool, p: Prog) -> Prog:
  match p:
    case Prog{name, sig, lv, elf, osx, rt, addr, +liblen, +t}:
      Prog{name, sig, lvp, elf, osx, rt, Tr.here(t), liblen,
           Tr.emit(CALL_LOAD_PROG(), liblen, t)}

# ops_cpu.py:28, `PAGE_EXECUTE_READWRITE, MEM_COMMIT, MEM_RESERVE = 0x40,
def cpu.page_xrw() -> U32: 64
def cpu.mem_commit() -> U32: 4096
def cpu.mem_reserve() -> U32: 8192
def cpu.wr_flags() -> U32: U32.or(U32.or(cpu.page_xrw(), cpu.mem_commit()), cpu.mem_reserve())

# ops_cpu.py:40 -- `mmap.mmap(-1, len(obj.lib), MAP_ANON|MAP_PRIVATE|(MAP_JIT
def cpu.map_flags(osx: Bool) -> U32:
  Bool.pick(U32, osx,
    U32.or(U32.or(cpu.map_anon(), cpu.map_jit()), cpu.map_private()),
    U32.or(cpu.map_anon(), cpu.map_private()))

# ops_cpu.py:41 -- `self.addr = mv_address(self.mem)`. `mv_address` is
def prog.mmap(p: Prog) -> Prog:
  match p:
    case Prog{name, sig, lvp, elf, +osx, rt, addr, liblen, +t}:
      Prog{name, sig, lvp, elf, osx, rt, Tr.here(t), liblen,
           Tr.emit(CALL_MMAP(), cpu.map_flags(osx), t)}

def prog.address(+p: Prog) -> Prog:
  prog.at(p, Tr.here(Prog.t(p)), CALL_MV_ADDRESS(), Prog.liblen(p))

# ops_cpu.py:43 `pthread_jit_write_protect_np(False)` and :45 the same with
def CALL_WRITE_PROTECT_OFF() -> U32: 11
def CALL_WRITE_PROTECT_ON() -> U32: 12
def CALL_CLEAR_CACHE() -> U32: 9
def CALL_MSYNC() -> U32: 10

def prog.wp.off(+p: Prog) -> Prog: prog.at(p, Prog.addr(p), CALL_WRITE_PROTECT_OFF(), 0)
def prog.wp.on(+p: Prog) -> Prog: prog.at(p, Prog.addr(p), CALL_WRITE_PROTECT_ON(), 1)

def prog.wp.off_at(osx: Bool, +p: Prog) -> Prog:
  match osx:
    case True{}: prog.wp.off(p)
    case False{}: p

def prog.wp.on_at(osx: Bool, +p: Prog) -> Prog:
  match osx:
    case True{}: prog.wp.on(p)
    case False{}: p

def cpu.load_raw(elf: Bool) -> U32:
  Bool.pick(U32, elf, CALL_LOAD_JIT(), CALL_LOAD_RAW())

def prog.load.at(elf: Bool, +p: Prog) -> Prog:
  prog.at(p, Prog.addr(p), cpu.load_raw(elf), Prog.liblen(p))

# ops_cpu.py:44, `self.mem.write(loaded:=self._load(obj.lib, mv_address(self.mem)))`.
def prog.write(+p: Prog) -> Prog: prog.at(p, Prog.addr(p), CALL_MEM_WRITE(), Prog.liblen(p))

# ops_cpu.py:51-54 -- `if 'rt' in DLL._loaded_: rt_lib["__clear_cache"](addr,
def prog.cache.at(rt: Bool, +addr: U32, +p: Prog) -> Prog:
  match rt:
    case True{}: prog.at(p, addr, CALL_CLEAR_CACHE(), addr)
    case False{}: prog.at(p, addr, CALL_MSYNC(), cpu.ms_flags())

# ops_cpu.py:56 -- `ctypes.CFUNCTYPE(None, ctypes.c_void_p)(self.addr) if self.lvp
def prog.fxn.at(lvp: Bool, +p: Prog) -> Prog:
  prog.at(p, Prog.addr(p), CALL_CFUNCTYPE(), Bool.to_u32(lvp))

# ops_cpu.py:27-36, `elif sys.platform == "win32":`. Its five seam calls are
def prog.win.at(lvp: Bool, +p: Prog) -> Prog:
  +p1: Prog = prog.at(p, Tr.here(Prog.t(p)), CALL_VIRTUAL_ALLOC(), cpu.wr_flags())
  +p2: Prog = prog.at(p1, Prog.addr(p1), CALL_MEMMOVE(), Prog.liblen(p1))
  +p3: Prog = prog.at(p2, Prog.addr(p2), CALL_GET_PROCESS(), 0)
  +p4: Prog = prog.at(p3, Prog.addr(p3), CALL_FLUSH_ICACHE(), Prog.liblen(p3))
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
  Bool.pick(U32, wait, CALL_RPC(), CALL_POST())

def prog.call.remote(+p: Prog, nbufs: U32, nvals: U32, wait: Bool) -> Prog:
  prog.at(p, Prog.addr(p), prog.remote_tag(wait), prog.nargs(nbufs, nvals))

def prog.profile(+p: Prog) -> Prog: prog.at(p, Prog.addr(p), CALL_PROFILE(), 0)

def prog.fxn.lvp(+p: Prog, nbufs: U32, nvals: U32) -> Prog:
  prog.at(p, Prog.addr(p), CALL_FXN_LVP(), lvp.size(nbufs, nvals))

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
    case False{} True{} : prog.at(p, 0, CALL_VIRTUAL_FREE(), cpu.mem_release())
    case _ _            : p

# ops_cpu.py:80-96 -- `CPUDevice`, and it is the SMALLEST device in tinygrad:

type Cpu is Data:
  Cpu{dev: String, arch: String, remote: Bool, peer: String,
      renders: List<&2, Cr>, dev_id: U32, t: Tr}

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

def Cpu.t(c: Cpu) -> Tr:
  match c:
    case Cpu{dev, arch, remote, peer, renders, dev_id, t}: t

def CALL_CONNECT() -> U32: 25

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
          Cpu.dev_id(c), Tr.emit(CALL_PING(), 0, Cpu.t(c))}
    case False{}: c


def CALL_NAME_UNKNOWN() -> String: "?"

def call_name.go(k: U32) -> String:
  match k:
    case 25: "CONNECT"
    case 24: "ASSERT_EMULATE"
    case 23: "PING"
    case 22: "VIRTUAL_FREE"
    case 21: "FXN"
    case 20: "FXN_LVP"
    case 19: "PROFILE"
    case 18: "POST"
    case 17: "RPC"
    case 16: "CFUNCTYPE"
    case 15: "MEM_WRITE"
    case 14: "MV_ADDRESS"
    case 13: "MMAP"
    case 12: "WP_ON"
    case 11: "WP_OFF"
    case 10: "MSYNC"
    case 9 : "CLEAR_CACHE"
    case 8 : "WRITE_PROTECT"
    case 7 : "FLUSH_ICACHE"
    case 6 : "GET_PROCESS"
    case 5 : "MEMMOVE"
    case 4 : "VIRTUAL_ALLOC"
    case 3 : "LOAD_PROG"
    case 2 : "LOAD_JIT"
    case 1 : "LOAD_RAW"
    case _: CALL_NAME_UNKNOWN()

def tnames.go(n: Nat, cs: List<&2, T.Call>, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+p:
      match cs:
        case Nil{}: acc
        case h <> t: tnames.go(p, t, List.append(&2, String, acc, [call_name.go(T.Call.k(h))]))

def tat.go(n: Nat, cs: List<&2, T.Call>, +i: U32) -> U32:
  match n:
    case 0n: 0
    case 1n+p:
      match cs:
        case Nil{}: 0
        case h <> t: Bool.pick(U32, U32.is_zero(i), T.Call.k(h), tat.go(p, t, U32.sub(i, 1)))

def tat(+t: Tr, i: U32) -> U32: tat.go(List.length(&2, T.Call, Tr.calls(t)), Tr.calls(t), i)

def rnames.go(n: Nat, cs: List<&2, Cr>, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+p:
      match cs:
        case Nil{}: acc
        case h <> t: rnames.go(p, t, List.append(&2, String, acc, [Cr.nm(h)]))

def rnames(+cs: List<&2, Cr>) -> String:
  String.join(rnames.go(List.length(&2, Cr, cs), cs, Nil{}), ",")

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

def nrow(nm: String, v: Nat) -> IO(Unit): IO.print(String.concat([nm, "=", Nat.show(v)]))

def nth(xs: List<&2, U32>, k: Nat) -> U32: Maybe.default(&2, U32, List.get(&2, U32, xs, k), 0)

def rlist(nm: String, xs: List<&2, String>) -> IO(Unit):
  IO.print(String.concat([nm, "=", String.join(xs, ",")]))

def row(nm: String, b: Bool) -> IO(Unit): IO.print(String.concat([nm, "=", Bool.show(b)]))
def srow(nm: String, v: String) -> IO(Unit): IO.print(String.concat([nm, "=", v]))
def subnames.go(n: Nat, cs: List<&2, Sub>, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+p:
      match cs:
        case Nil{}: acc
        case h <> t: subnames.go(p, t, List.append(&2, String, acc, [Sub.nm(h)]))

def subnames(+xs: List<&2, Sub>) -> List<&2, String>:
  subnames.go(List.length(&2, Sub, xs), xs, Nil{})

def urow(nm: String, v: U32) -> IO(Unit): IO.print(String.concat([nm, "=", U32.show(v)]))


