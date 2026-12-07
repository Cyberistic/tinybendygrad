# tinybendygrad/runtime/support/compiler_qcom.bend -- port of tinygrad/runtime/support/compiler_qcom.py
#

# the pure logic of this file is one line, and it is the sharpest one in the
# unit:
#
#   def disassemble(self, lib):
#     disas_adreno(lib[(ofs := _read_lib(lib, 0xc0)):ofs + _read_lib(lib, 0x100)], self.chip_id)
#
# The offset is not a constant and not a field: it is read OUT OF THE BUFFER
#
# `_read_lib` is `struct.unpack("I", lib[off:off+4])[0]` (:8) and the LITTLE
#

# THE TABLE IS IN `.agents/slop/tables/runtime-support-compiler_qcom-15.md` -- WHAT IS PORTED, DEF BY DEF, with the CPython line it covers.
#
# THE THREE WALLS, each with its Python line.
#
# WALL 1 -- `tinygrad.runtime.autogen.llvm_qcom` and the fetched rootfs.
#   `cl_compiler_*` is a shared library, and `fetch(...)` is a download plus a
#   tarball extract. `IO.get_env` exists (base.bend:184 symbol=IO.get_env) so the ENVIRONMENT is
#   reachable; the library and the tarball are not.
#   TODO(p3) compiler_qcom.py:6  -- `from tinygrad.runtime.autogen import llvm_qcom`.
#   TODO(p3) compiler_qcom.py:17 -- `fetch('https://git.tinygrad.win/...')`.
#   TODO(p3) compiler_qcom.py:18 -- `shutil.which("qemu-aarch64-static")` when the
#                                    PATH is the system's, not a parameter.
#   TODO(p3) compiler_qcom.py:36-41  symbol=compile -- `cl_compiler_compile_source`
#                                    IS the first of the five `cl_compiler_*` calls
#                                    (:36); `cl_compiler_link_program` (:39),
#                                    `cl_compiler_handle_create_binary` (:40),
#                                    `cl_compiler_free_handle` (:41) and
#                                    `cl_compiler_free_assembly` (:43).
#                                    `cl_compiler_free_assembly` (:43).
#
# WALL 2 -- the two persistent-pipe paths. `self.server(...)` is
#   `subprocess.Popen(argv.split() + [...], stdout=PIPE, stdin=PIPE, bufsize=0)`
#   (tinygrad/device.py:333-339 symbol=server) and `compile_server` writes a length-prefixed frame and
#   reads one back on the SAME long-lived pipe. `Process.run` spawns and
#   collects; it cannot hold a duplex pipe open. This is the one seam in the
#   whole unit that `Process.run` does NOT close, and it is why
#   `compileserver.py` gets its own file.
#   TODO(p3) device.py:340  symbol=server -- `subprocess.Popen(..., stdout=PIPE, stdin=PIPE)`.
#   TODO(p3) device.py:343  symbol=compile_server -- `compile_server`'s write/read/read.
#   TODO(p3) compiler_qcom.py:35 -- `self.compile_server(src, self.compiler_process)`.
#
# WALL 3 -- bytes. `lib[off:off+4]` is a four-byte slice; bend has no byte
#   buffer, so `q.read` takes the bytes as parameters. That is the only reason
#   this file's one pure function is not a one-liner, and it is the honest
#   shape: the LITTLE-ENDIAN combination is this file's logic and the buffer is
#   the parameter.
#   TODO(p3) compiler_qcom.py:8  -- `lib[off:off+4]`.
#   TODO(p3) compiler_qcom.py:46 -- `lib[ofs:ofs + n2]`.
import Base

type Tr is Data:
  Tr{items: List<&2, String>}

def Tr.of() -> Tr: Tr{[]}

def Tr.items(tr: Tr) -> List<&2, String>:
  match tr:
    case Tr{items}: items

def Tr.put(nm: String, arg: String, tr: Tr) -> Tr:
  Tr{List.append(&2, String, Tr.items(tr), [String.concat([nm, "(", arg, ")"])] )}

# :8  _read_lib. `struct.unpack("I", lib[off:off+4])[0]` is LITTLE ENDIAN:
# byte 0 is the LOW byte. `q.read` takes the four bytes in ADDRESS order, which
# is what makes the endianness a decision rather than a convention.
#
# The boundary matters and is a real error case: `struct.unpack` raises when the

def q.read(+b0: U32, +b1: U32, +b2: U32, +b3: U32) -> U32:
  U32.or(U32.or(b0, U32.shln(b1, 8n)), U32.or(U32.shln(b2, 16n), U32.shln(b3, 24n)))

def q.byte_at(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{v}: v
    case None{}: 0

def q.byte(+bs: List<&2, U32>, +i: U32) -> U32: q.byte_at(List.get(&2, U32, bs, U32.to_nat(i)))

def q.read_at(+bs: List<&2, U32>, +off: U32) -> U32:
  q.read(q.byte(bs, off), q.byte(bs, U32.add(off, 1)),
    q.byte(bs, U32.add(off, 2)), q.byte(bs, U32.add(off, 3)))

# the two positions `disassemble` reads
def q.off_pos() -> U32: 192         # 0xc0
def q.len_pos() -> U32: 256         # 0x100

# :46  THE SLICE. `lib[ofs : ofs + _read_lib(lib, 0x100)]`, where `ofs` is read
# at 0xc0. Both ends are data, and the two reads are at DIFFERENT positions, so
# a port that used 0xc0 for both would produce a slice of the right length in
# the wrong place whenever the library disagrees with itself.

def q.slice_off(+n: U32, +bs: List<&2, U32>) -> U32: q.read_at(bs, q.off_pos())

def q.slice_end(+n: U32, +bs: List<&2, U32>) -> U32:
  U32.add(q.read_at(bs, q.off_pos()), q.read_at(bs, q.len_pos()))

def q.slice_len(+n: U32, +bs: List<&2, U32>) -> U32: q.read_at(bs, q.len_pos())

def q.slice_str(+n: U32, +bs: List<&2, U32>) -> String:
  String.concat([U32.show(q.read_at(bs, q.off_pos())), ":", U32.show(q.slice_end(n, bs))])

# :12  the arch assert and :13/:16 the chip id and the cache key.

# :17  the rootfs and the repo root. `rootlib.Path(__file__).parents[3]` is the
# repository root, which is where `compileserver.py` and `tinygrad` live, and it
# is passed to docker twice: once as a `-v` mount and once as `PYTHONPATH`.

# :18  THE QEMU COMMAND, and it is one string that a shell will word-split, so
# the SPACES are load bearing:
#
#   f"{qemu} -cpu max,pauth=off -L {fs} {fs}/usr/bin/python3"
#
# `qemu` is `shutil.which("qemu-aarch64-static")` or None, and the whole branch
# is chosen by its presence -- not by the platform. So there are THREE states,
# not two: aarch64 (no process at all), qemu (a local emulator) and docker.

# :19-20  THE DOCKER COMMAND. Four pieces of information, and all four are
# observable: the `--platform`, BOTH `-v` mounts, `PYTHONPATH` and `QEMU_CPU`.
# Dropping the second mount mounts nothing and `-e PYTHONPATH` then names a
# directory that is not in the image.

# :27-32  checked(). Two facts, and the second is not a reformat of the first:
#
#   if not handle or (data := (hc.executable if hc.type == CL_HANDLE_LINKED
#
# So a NULL handle gets the bare message and a handle with a non-zero error code
# gets the message AND the build log, and in BOTH cases the instance is

def q.handle_linked() -> U32: 2          # CL_HANDLE_LINKED

def q.picks_exe(+htype: U32) -> Bool: U32.is_eq(htype, q.handle_linked())

def q.fails(+handle: Bool, +error_code: U32) -> Bool:
  Bool.or(Bool.not(handle), U32.is_ne(error_code, 0))

def q.msg(+handle: Bool, +build_log: String) -> String:
  Bool.pick(String, Bool.not(handle), "QCOM Compilation Error",
    String.concat(["QCOM Compilation Error: ", build_log]))

def q.resets(+fails: Bool) -> U32: Bool.to_u32(fails)

def q.is_compile(handle: Bool, log: String) -> String: q.msg(handle, log)

# :36  `cl_compiler_compile_source(inst, chip_id, CL_MODE_64BIT, b"", 0, 0, 0,
#      src.encode(), 0, CL_SRC_STR, None)` -- ELEVEN arguments, and the two
# consecutive ZEROS at positions 5 and 6 are separate arguments, not one.

# THE GATE.
def BS.go(k: Nat, +b: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match k:
    case 0n: acc
    case 1n+p: BS.go(p, U32.add(b, 1), List.append(&2, U32, acc, [b]))

def BS.of(v: U32, k: Nat) -> List<&2, U32>: BS.go(k, v, [])

def b4(+v: U32) -> List<&2, U32>:
  [U32.and(v, 255), U32.and(U32.shrn(v, 8n), 255),
   U32.and(U32.shrn(v, 16n), 255), U32.shrn(v, 24n)]

# the four libraries: (offset at 0xc0, length at 0x100)
# a library big enough to be read at 0xc0 and at 0x100: 192 bytes, the offset
# word, 60 bytes, the length word. The two words are 192 and 256 apart and the
# padding is what makes them so -- which is the whole point of the fixture,
# because a port that read BOTH at 0xc0 would still get four bytes.
def lib(+ofs: U32, +n2: U32) -> List<&2, U32>:
  List.append(&2, U32, BS.of(0, U32.to_nat(q.off_pos())), List.append(&2, U32, List.append(&2, U32, b4(ofs), BS.of(0, 60n)), b4(n2)))

def SL0() -> List<&2, U32>: lib(0, 0)
def SL1() -> List<&2, U32>: lib(4, 7)
def SL2() -> List<&2, U32>: lib(4, 0)
def SL3() -> List<&2, U32>: lib(8, 32)

def ia(t: Tr) -> Tr:
  s0 = Tr.put("cl_compiler_create_llvm_instance", "", t)
  s1 = Tr.put("cl_compiler_compile_source", "chip,CL_MODE_64BIT,src,CL_SRC_STR", s0)
  s2 = Tr.put("cl_compiler_link_program", "chip,CL_MODE_64BIT,1,ch", s1)
  s3 = Tr.put("cl_compiler_handle_create_binary", "lh,ptr,sz", s2)
  s4 = Tr.put("cl_compiler_free_handle", "ch", s3)
  s5 = Tr.put("cl_compiler_free_handle", "lh", s4)
  s6 = Tr.put("cl_compiler_free_assembly", "ptr", s5)
  Tr.put("cl_compiler_destroy_llvm_instance", "inst", s6)

def sr(t: Tr) -> Tr:
  s0 = Tr.put("stdin.write", "pack(I,len(src))+src", t)
  s1 = Tr.put("stdout.read", "4", s0)
  s2 = Tr.put("stdout.read", "unpack(I,n)", s1)
  Tr.put("compile", "src", s2)

