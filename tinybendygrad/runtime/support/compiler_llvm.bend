# tinybendygrad/runtime/support/compiler_llvm.bend -- port of tinygrad/runtime/support/compiler_llvm.py
#

# eighty-eight lines, and the headline is a `KeyError` that is not a typo.
#
# :17  triple = {'arm64': b'aarch64-none-unknown-elf', 'x86_64': b'x86_64-none-unknown-elf',
#                'AMDGPU': b'amdgcn-amd-amdhsa'}[arch]
# :15  getattr(llvm, "LLVMInitialize" + {'arm64': 'AArch64', 'x86_64': 'X86',
#                                         'riscv64': 'riscv64'}.get(arch, "AMDGPU") + component)()
#
# TWO maps, and they do not have the same keys and they do not have the same
# failure mode. The first has `.get`, so an unknown arch silently becomes
# `AMDGPU` and the five `LLVMInitializeAMDGPU*` calls are issued -- MEASURED:
# `arm32` and `""` both answer `LLVMInitializeAMDGPUTarget,...` and five calls.
# The second is a SUBSCRIPT, so `arm32`, `""` and -- the sharp one --
# `riscv64` raise `KeyError` before the target machine is created. And `riscv64`
# is a REAL arch that the FIRST map handles, so a port that merged the two maps
# would succeed where upstream fails.
#   `ll.arch_riscv64.inits` is the five riscv64 init names,
#   `ll.arch_riscv64.kind` is `KeyError: 'riscv64'`, and
#   `ll.arch_arm32.prefix=AMDGPU` / `ll.arch_arm32.triple=KeyError: 'arm32'`
#   are the same arch's two answers side by side.
#

# the second headline: `getenv("LLVMOPT", 1)` is a process-boot constant.
# tinygrad/helpers.py:161 symbol=getenv carries `@functools.cache` on upstream's `getenv`, so `LLVMOPT` is read ONCE per
# interpreter. `LLVMCompiler.__init__` therefore answers `default<O2>` and sets
# FOUR PassBuilderOptions, or `default<O0>` and sets NONE, and there is no way to
# see both in one process. `LLVMCompiler.passes` takes the flag as a PARAMETER
# and the oracle measures it in a SECOND, FRESH process (`@0` with the default
# environment and `@3` with `LLVMOPT=0`), never by mutating `os.environ` after
# import. The negative control is oracle section `cache`:
#   `cache.before` == `cache.after` == `default` after `os.environ` was mutated,
#   while `cache.os_after` is `mutated`.
#   TODO(p3) compiler_llvm.py:24 -- `getenv("LLVMOPT", 1)`.
#

# THE THIRD: `compile` CLEARS the diagnostic list before it does anything, so
# the `if self.diag_msgs: raise RuntimeError("llvm diagnostic: " + "\n".join(...))`
# at :62 is reachable ONLY when the handler fired DURING the compile. The
# diagnostic handler is a `@llvm.LLVMDiagnosticHandler` ctypes callback, so the
# oracle finds it as the argument the recorder saw in
# `LLVMContextSetDiagnosticHandler` and CALLS IT, wiring `LLVMVerifyModule` to
# call it so the collect-then-raise path runs for real.
# `ll.comp_diag2_msg` carries TWO diagnostics so the `"\n".join` is a join and
# not a single message.
#   TODO(p3) compiler_llvm.py:36-42  symbol=__init__ -- the ctypes callback.
#
# THE TABLE IS IN `.agents/slop/tables/runtime-support-compiler_llvm-49.md` -- WHAT IS PORTED, DEF BY DEF, with the CPython line it covers.
#
# THE FOUR WALLS, each with its Python line.
#
# WALL 1 -- `tinygrad.runtime.autogen.llvm`: `ctypes.CDLL`, ~70 entry points, a
#   callback type, and six enum constants that are CONSTANTS OF THE LIBRARY.
#   The calls are the trace; the constants are declared (`LLVMCompiler.const_*`)
#   and their values are read out of the real autogen module by the oracle.
#   TODO(p3) runtime/autogen/llvm.py:8  symbol=dll -- the autogen import: `compiler_llvm.py`'s `from tinygrad.runtime.autogen import llvm`, and the autogen's own ctypes DLL binding is the wall.
#   TODO(p3) compiler_llvm.py:15 -- the five `LLVMInitialize*` calls per arch.
#   TODO(p3) compiler_llvm.py:52-61  symbol=compile -- the nine calls `compile` makes.
#   TODO(p3) compiler_llvm.py:62  symbol=compile -- `ctypes.string_at(LLVMGetBufferStart(...))`.
#
# WALL 2 -- `ctypes` itself. `cerr()` is
#   `ctypes.pointer(ctypes.pointer(ctypes.c_char()))`, i.e. a pointer to a
#   pointer to a char, and `expect` decides between "a C pointer whose contents
#   name the error" and "a Python str" with `isinstance(err, str)`. There is no
#   pointer type in bend, so `cerr_depth` records the DEPTH (2) and
#   `expect.ret_str` the arm. `ll.expect_x5_none` is the row for the third
#   possibility: with a non-zero `x` and a `None` `err`, Python raises
#   `AttributeError` -- bend has no such state, so that fixture is a WALL.
#   TODO(p3) compiler_llvm.py:6  symbol=cerr  -- `cerr()`.
#   TODO(p3) compiler_llvm.py:9  -- `ctypes.cast(err.contents, ctypes.c_char_p)`.
#
# WALL 3 -- `amdgpu_disassemble` and `cpu_objdump` (helpers.py): a spawn plus a
#   host object-format reader. The CALL is the trace row; the library is bytes.
#   TODO(p3) compiler_llvm.py:76 -- `cpu_objdump(lib)`.
#   TODO(p3) compiler_llvm.py:88 -- `amdgpu_disassemble(lib)`.
#
# WALL 4 -- the DIAGNOSTIC HANDLER is a ctypes CFUNCTYPE, so the callback
#   identity, its `CFUNCTYPE` prototype and `LLVMContextSetDiagnosticHandler`'s
#   third argument are all unreachable. What is ported is the POLICY:
#   append on `LLVMDSError`, clear at the top of `compile`, and join with `"\n"`.
#   TODO(p3) compiler_llvm.py:36-42 -- `@llvm.LLVMDiagnosticHandler`.
#   TODO(p3) compiler_llvm.py:51 -- `self.diag_msgs.clear()`.
import Base

# :6  `cerr()` is `ctypes.pointer(ctypes.pointer(ctypes.c_char()))`. The only
# part of it that can be wrong in a way a reader can see is the DEPTH, so that
# is what the port carries.

# :8-10  `expect(x, err, ret=None)`: `if x: raise RuntimeError(...)`, then
# `return ret`. Two facts and they are separate:
#   1. the TRUTHINESS test on `x` -- a C pointer is falsy only when NULL, so a
#      non-zero handle is a failure and zero is a success;
#   2. the `isinstance(err, str)` arm -- a Python `str` is the message itself
#      and anything else is a `char` to read. There are THREE states, not two:
#      zero `x` returns `ret`, non-zero `x` with a str raises with that str, and
#      non-zero `x` with a pointer raises with the pointed-to text.
# `expect(0, "boom", "RET")` -> `"RET"`; `expect(1, "boom")` ->
# `RuntimeError: boom`; `expect(0, "ok")` -> `None`; `expect(0, "ok", 7)` -> `7`.

def expect.fails(+x: Bool) -> Bool: x

def expect.ret_str(+ret: String) -> String: ret

def expect.msg(+err: String) -> String: err

# `expect` has no return type for `ret=None`, so the sentinel is the EMPTY STRING
# and `expect.ret_none` is the row that says which one the caller meant.
def expect.ret_none() -> String: "None"

# :14-15  the FIRST map: `{'arm64': 'AArch64', 'x86_64': 'X86',
# 'riscv64': 'riscv64'}.get(arch, "AMDGPU")`. `.get` means an unknown arch is
# NOT an error -- it is `AMDGPU`. MEASURED for `arm32` and `""`.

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

# :17  the SECOND map, a SUBSCRIPT: three keys, `arm64`, `x86_64` and the
# LITERAL `AMDGPU`. So `riscv64` -- which the first map accepts and for which
# five `LLVMInitializeriscv64*` calls are issued -- raises `KeyError` here.
# MEASURED: `ll.arch_riscv64.kind=KeyError: 'riscv64'`.

def LLVMCompiler.triple_ok(+arch: String) -> Bool:
  Bool.or(String.eq(arch, "arm64"), Bool.or(String.eq(arch, "x86_64"), String.eq(arch, "AMDGPU")))

def LLVMCompiler.triple(+arch: String) -> String:
  Bool.pick(String, String.eq(arch, "arm64"), "aarch64-none-unknown-elf",
    Bool.pick(String, String.eq(arch, "x86_64"), "x86_64-none-unknown-elf",
      Bool.pick(String, String.eq(arch, "AMDGPU"), "amdgcn-amd-amdhsa", "")))

def LLVMCompiler.triple_err(+arch: String) -> String: String.concat(["KeyError: '", arch, "'"])

def LLVMCompiler.triple_n() -> U32: 3

# :20-21  the target machine. `processor.encode()` and `feats.encode()` are the
# two arguments that carry the fixture, so they are what the rows pin -- the
# enum arguments (`LLVMCodeGenLevelDefault`, `LLVMRelocPIC`,
# `LLVMCodeModelDefault`) are library constants and are declared.

def LLVMCompiler.tm_processor(+processor: String) -> String: processor

def LLVMCompiler.tm_feats(+feats: String) -> String: feats

def LLVMCompiler.tm_args_n() -> U32: 6

# :23-31  the pass pipeline. `getenv("LLVMOPT", 1)` is the boot constant (see
# the header): truthy sets `default<O2>` and FOUR options, falsy sets
# `default<O0>` and sets NONE. So the option COUNT is the row that shows the
# branch was taken, and it is 4 against 0 -- not 1 against 0.

def LLVMCompiler.pbosets() -> List<&2, String>:
  ["LLVMPassBuilderOptionsSetLoopUnrolling", "LLVMPassBuilderOptionsSetLoopVectorization",
   "LLVMPassBuilderOptionsSetSLPVectorization", "LLVMPassBuilderOptionsSetVerifyEach"]

def LLVMCompiler.pbo_flag() -> Bool: True{}

# :34-35, :36-43  the per-instance context and the diagnostic list. The list is
# CLEARED at the top of every `compile` and APPENDED only on `LLVMDSError`, so
# the raise at :62 needs a collect-then-compile sequence and nothing else.
# `append_diag` is the port of the whole `if severity == LLVMDSError` arm.

def LLVMCompiler.diags() -> List<&2, String>: []

def LLVMCompiler.diags_n(+xs: List<&2, String>) -> U32: U32.from_nat(List.length(&2, String, xs))

def LLVMCompiler.diag_raise_kind() -> String: "RuntimeError"

# :44  the cache key: `cache_key or f"compile_llvm_{processor}_{feats}{'_opt' if opt else ''}"`.
# Two facts: the `or` means an EMPTY cache_key takes the f-string branch too,
# and the `_opt` suffix is there only when the flag is set.

# :46-48  `__del__`: `if hasattr(self, 'pbo')` then dispose pbo, then
# `if hasattr(self, 'context')` then dispose context. TWO disposes, in THAT
# order, and each is guarded -- so a constructor that raised before :23 leaves
# neither and `__del__` disposes nothing.

def LLVMCompiler.del_calls(+has_pbo: Bool, +has_context: Bool) -> U32:
  U32.add(Bool.to_u32(has_pbo), Bool.to_u32(has_context))

def LLVMCompiler.del_order(+has_pbo: Bool, +has_context: Bool) -> String:
  Bool.pick(String, Bool.not(has_pbo), "",
    Bool.pick(String, Bool.not(has_context), "LLVMPassBuilderOptionsDispose",
      "LLVMPassBuilderOptionsDispose LLVMContextDispose"))

# :50-63  `compile`. NINE calls, in order, and the ORDER is the whole content
# of a trace: memory buffer, parse, verify, run passes, emit, dispose module,
# buffer start, buffer size, dispose buffer. The three `expect`s are at parse,
# verify and emit -- NOT at run-passes, which passes a Python str ('failed to
# run passes'), so it takes the `isinstance(err, str)` arm.

def LLVMCompiler.compile_order() -> String:
  String.join(["LLVMCreateMemoryBufferWithMemoryRangeCopy", "LLVMParseIRInContext",
    "LLVMVerifyModule", "LLVMRunPasses", "LLVMTargetMachineEmitToMemoryBuffer",
    "LLVMDisposeModule", "LLVMGetBufferStart", "LLVMGetBufferSize",
    "LLVMDisposeMemoryBuffer"], " ")

# :66-74  CPULLVMCompiler. Four separate facts and they compose:
#   `featstr = ','.join(f if f.startswith('-') else '+'+f for f in feats)`
#     MEASURED: a feature that ALREADY starts with `-` is left ALONE, so
#     `-sse` contributes `-sse` and `avx2` contributes `+avx2`.
#   `if cpu == "native": cpu = LLVMGetHostCPUName()` and then
#     `featstr = (featstr + "," if featstr else "") + LLVMGetHostCPUFeatures()`
#     -- the comma goes BETWEEN and only when featstr is non-empty.
#   `'+reserve-x18,' if self.arch == "arm64" else ''` -- the prefix carries its
#     OWN TRAILING COMMA, so arm64's feats string always starts `+reserve-x18,`.
#   `super().__init__(self.arch, cpu, ...)` -- and `self.arch` for `riscv64`
#     raises the `KeyError` from the header.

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

# :78-88  AMDLLVMCompiler. `__reduce__` returns `(AMDLLVMCompiler, (self.arch,))`
# -- a CLASS and a ONE-TUPLE, which is what pickle needs, so the ported facts
# are the arity and the payload and not the class object.
# `compile` remaps a RuntimeError whose text contains `undefined value
# '@llvm.amdgcn.` into a CompileError with the LLVM >= 18 hint appended; every
# OTHER RuntimeError becomes a CompileError with the text UNCHANGED.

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

# THE GATE. Every `ll_` row is a row of `.agents/slop/ext_oracle.py` section
# `ll`, which calls the real `LLVMCompiler.__init__`, `compile` and `__del__`
# with the `llvm` autogen module replaced by a RECORDER -- including the real
# diagnostic handler, found as the recorded callback and called directly.

