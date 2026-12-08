

# tinygrad/helpers.py:161 symbol=getenv carries `@functools.cache` on upstream's `getenv`, so `LLVMOPT` is read ONCE per

#   TODO(p3) compiler_llvm.py:36-42  symbol=__init__ -- the ctypes callback.
import Base



def LLVMCompiler.prefix(+arch: String) -> String:
  Bool.pick(String, String.eq(arch, "arm64"), "AArch64",
    Bool.pick(String, String.eq(arch, "x86_64"), "X86",
      Bool.pick(String, String.eq(arch, "riscv64"), "riscv64", "AMDGPU")))

def LLVMCompiler.init_name(+arch: String, +component: String) -> String:
  String.concat(["LLVMInitialize", LLVMCompiler.prefix(arch), component])

# :14 the FIVE components, in order. The order is the call order.
def inames.go(+arch: String, +cs: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match cs:
    case Nil{}: acc
    case h <> t: inames.go(arch, t, List.append(&2, String, acc, [LLVMCompiler.init_name(arch, h)]))

def CPULLVMCompiler.featstr.go(+xs: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: CPULLVMCompiler.featstr.go(t, List.append(&2, String, acc,
      [Bool.pick(String, String.starts_with(h, String.from_list(['-'])), h, String.concat(["+", h]))]))

# the comma BETWEEN, and only when `featstr` is non-empty
# the prefix carries its own trailing comma
def ct.go(+k: Nat, +xs: List<&2, String>, +acc: String) -> String:
  match k:
    case 0n: acc
    case 1n+p: match xs:
      case Nil{}: acc
      case h <> t: ct.go(p, t, String.append(acc, String.concat([h, " "])))

# the `feats` tails, in the oracle's fixture order