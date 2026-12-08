

#   TODO(p3) compiler_qcom.py:6  -- `from tinygrad.runtime.autogen import llvm_qcom`.
import Base

type Tr is Data:
  Tr{items: List<&2, String>}

def Tr.of() -> Tr: Tr{[]}

def Tr.items(tr: Tr) -> List<&2, String>:
  match tr:
    case Tr{items}: items

def Tr.put(nm: String, arg: String, tr: Tr) -> Tr:
  Tr{List.append(&2, String, Tr.items(tr), [String.concat([nm, "(", arg, ")"])] )}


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


def q.slice_off(+n: U32, +bs: List<&2, U32>) -> U32: q.read_at(bs, q.off_pos())

def q.slice_end(+n: U32, +bs: List<&2, U32>) -> U32:
  U32.add(q.read_at(bs, q.off_pos()), q.read_at(bs, q.len_pos()))

def q.slice_len(+n: U32, +bs: List<&2, U32>) -> U32: q.read_at(bs, q.len_pos())

def q.slice_str(+n: U32, +bs: List<&2, U32>) -> String:
  String.concat([U32.show(q.read_at(bs, q.off_pos())), ":", U32.show(q.slice_end(n, bs))])






def q.handle_linked() -> U32: 2          # CL_HANDLE_LINKED

def q.picks_exe(+htype: U32) -> Bool: U32.is_eq(htype, q.handle_linked())

def q.fails(+handle: Bool, +error_code: U32) -> Bool:
  Bool.or(Bool.not(handle), U32.is_ne(error_code, 0))

def q.msg(+handle: Bool, +build_log: String) -> String:
  Bool.pick(String, Bool.not(handle), "QCOM Compilation Error",
    String.concat(["QCOM Compilation Error: ", build_log]))

def q.resets(+fails: Bool) -> U32: Bool.to_u32(fails)

def q.is_compile(handle: Bool, log: String) -> String: q.msg(handle, log)


# THE GATE.
def BS.go(k: Nat, +b: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match k:
    case 0n: acc
    case 1n+p: BS.go(p, U32.add(b, 1), List.append(&2, U32, acc, [b]))

def BS.of(v: U32, k: Nat) -> List<&2, U32>: BS.go(k, v, [])

def b4(+v: U32) -> List<&2, U32>:
  [U32.and(v, 255), U32.and(U32.shrn(v, 8n), 255),
   U32.and(U32.shrn(v, 16n), 255), U32.shrn(v, 24n)]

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

