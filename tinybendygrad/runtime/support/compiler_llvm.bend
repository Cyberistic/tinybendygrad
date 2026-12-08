

# tinygrad/helpers.py:161 symbol=getenv carries `@functools.cache` on upstream's `getenv`, so `LLVMOPT` is read ONCE per

#   TODO(p3) compiler_llvm.py:36-42  symbol=__init__ -- the ctypes callback.
import Base



def expect.fails(+x: Bool) -> Bool: x

def expect.ret_str(+ret: String) -> String: ret

def expect.msg(+err: String) -> String: err

def expect.ret_none() -> String: "None"


def LLVMCompiler.prefix(+arch: String) -> String:
  Bool.pick(String, String.eq(arch, "arm64"), "AArch64",
    Bool.pick(String, String.eq(arch, "x86_64"), "X86",
      Bool.pick(String, String.eq(arch, "riscv64"), "riscv64", "AMDGPU")))

def LLVMCompiler.init_name(+arch: String, +component: String) -> String:
  String.concat(["LLVMInitialize", LLVMCompiler.prefix(arch), component])

# :14 the FIVE components, in order. The order is the call order.
def LLVMCompiler.components() -> List<&2, String>:
  ["Target", "TargetInfo", "TargetMC", "AsmParser", "AsmPrinter"]

def LLVMCompiler.components_n() -> U32: 5

def inames.go(+arch: String, +cs: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match cs:
    case Nil{}: acc
    case h <> t: inames.go(arch, t, List.append(&2, String, acc, [LLVMCompiler.init_name(arch, h)]))

def LLVMCompiler.init_names(+arch: String) -> List<&2, String>: inames.go(arch, LLVMCompiler.components(), [])

def LLVMCompiler.inits_n() -> U32: 5


def LLVMCompiler.triple_ok(+arch: String) -> Bool:
  Bool.or(String.eq(arch, "arm64"), Bool.or(String.eq(arch, "x86_64"), String.eq(arch, "AMDGPU")))

def LLVMCompiler.triple(+arch: String) -> String:
  Bool.pick(String, String.eq(arch, "arm64"), "aarch64-none-unknown-elf",
    Bool.pick(String, String.eq(arch, "x86_64"), "x86_64-none-unknown-elf",
      Bool.pick(String, String.eq(arch, "AMDGPU"), "amdgcn-amd-amdhsa", "")))

def LLVMCompiler.triple_err(+arch: String) -> String: String.concat(["KeyError: '", arch, "'"])

def LLVMCompiler.triple_n() -> U32: 3


def LLVMCompiler.tm_processor(+processor: String) -> String: processor

def LLVMCompiler.tm_feats(+feats: String) -> String: feats

def LLVMCompiler.tm_args_n() -> U32: 6


def LLVMCompiler.pbosets() -> List<&2, String>:
  ["LLVMPassBuilderOptionsSetLoopUnrolling", "LLVMPassBuilderOptionsSetLoopVectorization",
   "LLVMPassBuilderOptionsSetSLPVectorization", "LLVMPassBuilderOptionsSetVerifyEach"]

def LLVMCompiler.pbo_flag() -> Bool: True{}


def LLVMCompiler.diags() -> List<&2, String>: []

def LLVMCompiler.diags_n(+xs: List<&2, String>) -> U32: U32.from_nat(List.length(&2, String, xs))

def LLVMCompiler.diag_raise_kind() -> String: "RuntimeError"



def LLVMCompiler.del_calls(+has_pbo: Bool, +has_context: Bool) -> U32:
  U32.add(Bool.to_u32(has_pbo), Bool.to_u32(has_context))

def LLVMCompiler.del_order(+has_pbo: Bool, +has_context: Bool) -> String:
  Bool.pick(String, Bool.not(has_pbo), "",
    Bool.pick(String, Bool.not(has_context), "LLVMPassBuilderOptionsDispose",
      "LLVMPassBuilderOptionsDispose LLVMContextDispose"))


def LLVMCompiler.compile_order() -> String:
  String.join(["LLVMCreateMemoryBufferWithMemoryRangeCopy", "LLVMParseIRInContext",
    "LLVMVerifyModule", "LLVMRunPasses", "LLVMTargetMachineEmitToMemoryBuffer",
    "LLVMDisposeModule", "LLVMGetBufferStart", "LLVMGetBufferSize",
    "LLVMDisposeMemoryBuffer"], " ")


def CPULLVMCompiler.ge2(+n: U32) -> Bool: U32.is_ge(n, 2)

def CPULLVMCompiler.featstr.go(+xs: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: CPULLVMCompiler.featstr.go(t, List.append(&2, String, acc,
      [Bool.pick(String, String.starts_with(h, String.from_list(['-'])), h, String.concat(["+", h]))]))

def CPULLVMCompiler.featstr(+feats: List<&2, String>) -> String:
  String.join(CPULLVMCompiler.featstr.go(feats, []), ",")

def CPULLVMCompiler.is_native(+cpu: String) -> Bool: String.eq(cpu, "native")

def CPULLVMCompiler.host_cpu() -> String: "znver4-test"

def CPULLVMCompiler.host_feats() -> String: "+avx2,+sse4"

# the comma BETWEEN, and only when `featstr` is non-empty
def CPULLVMCompiler.feat_native(+featstr: String) -> String:
  String.append(Bool.pick(String, String.is_empty(featstr), "",
    String.concat([featstr, ","])), CPULLVMCompiler.host_feats())

# the prefix carries its own trailing comma
def CPULLVMCompiler.reserve_x18(+arch: String) -> String:
  Bool.pick(String, String.eq(arch, "arm64"), "+reserve-x18,", "")

def CPULLVMCompiler.feat_final(+arch: String, +cpu: String, +feats: List<&2, String>) -> String:
  Bool.pick(String, CPULLVMCompiler.is_native(cpu),
    String.append(CPULLVMCompiler.reserve_x18(arch), CPULLVMCompiler.feat_native(CPULLVMCompiler.featstr(feats))),
    String.append(CPULLVMCompiler.reserve_x18(arch), CPULLVMCompiler.featstr(feats)))

def CPULLVMCompiler.cpu_final(+cpu: String) -> String:
  Bool.pick(String, CPULLVMCompiler.is_native(cpu), CPULLVMCompiler.host_cpu(), cpu)

def CPULLVMCompiler.dis_row() -> String: "cpu_objdump(lib)"


def AMDLLVMCompiler.arch() -> String: "gfx1100"

def AMDLLVMCompiler.feats() -> String: "+cumode"

def AMDLLVMCompiler.triple_ok() -> Bool: True{}

def AMDLLVMCompiler.reduce_kind() -> String: "AMDLLVMCompiler"

def AMDLLVMCompiler.reduce_n() -> U32: 1

def AMDLLVMCompiler.reduce_arg() -> String: "gfx1100"

def AMDLLVMCompiler.remap_needle() -> String: "undefined value '@llvm.amdgcn."

def AMDLLVMCompiler.remap_hint() -> String: "AMD with LLVM backend requires LLVM >= 18"

def AMDLLVMCompiler.remap(+msg: String) -> Bool: String.contains(msg, AMDLLVMCompiler.remap_needle())

def AMDLLVMCompiler.remap_msg(+msg: String) -> String:
  Bool.pick(String, AMDLLVMCompiler.remap(msg),
    String.concat([msg, AMDLLVMCompiler.remap_hint()]), msg)

def AMDLLVMCompiler.remap_kind(+msg: String) -> String:
  Bool.pick(String, AMDLLVMCompiler.remap(msg), "hint", "plain")

def AMDLLVMCompiler.dis_row() -> String: "amdgpu_disassemble(lib)"

def ct.go(+k: Nat, +xs: List<&2, String>, +acc: String) -> String:
  match k:
    case 0n: acc
    case 1n+p: match xs:
      case Nil{}: acc
      case h <> t: ct.go(p, t, String.append(acc, String.concat([h, " "])))

def ct.at(+s: String, +sep: String) -> String: String.drop(ct.go(String.length(s), String.split(s, ' '), ""), 1n)

# the `feats` tails, in the oracle's fixture order
def TAIL3() -> List<&2, String>: []
def TAIL4() -> List<&2, String>: ["-sve", "+crypto"]
def TAIL5() -> List<&2, String>: ["-sse", "+avx2", "fma", "-f16c"]


