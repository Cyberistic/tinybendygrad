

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


# the two positions `disassemble` reads
def q.off_pos() -> U32: 192         # 0xc0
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

