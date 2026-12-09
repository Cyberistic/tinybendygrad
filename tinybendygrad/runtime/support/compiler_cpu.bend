
#   TODO(p3) compiler_cpu.py:21 -- the `subprocess.check_output` CALL itself.

#   TODO(p3) compiler_cpu.py:22 -- `src.encode('utf-8')`.
import Base

def ClangCompiler.at(+xs: List<&2, String>, +i: U32) -> String:
  Maybe.default(&2, String, (List.get(&2, String, xs, U32.to_nat(i))), "")

def ClangCompiler.arch_of(+xs: List<&2, String>) -> String: ClangCompiler.at(xs, 0)

def ClangCompiler.cpu_of(+xs: List<&2, String>) -> String: ClangCompiler.at(xs, 1)

def ClangCompiler.feats_tail(+xs: List<&2, String>) -> List<&2, String>: List.drop(&2, String, xs, 2n)

def xf.go(+xs: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: xf.go(t, List.append(&2, String, acc, [Bool.pick(String, String.starts_with(h, "-"), String.concat(["-mno", h]), String.concat(["-m", h]))]))

def af.go(+xs: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: af.go(t, List.append(&2, String, acc, [Bool.pick(String, String.starts_with(h, "-"), String.concat(["no", String.drop(h, 1n)]), h)]))

def ClangCompiler.compile_argv(+cc: String, +arch: List<&2, String>) -> List<&2, String>:
  List.append(&2, String, List.append(&2, String,
    List.append(&2, String, [cc], ["-c", "-x", "c", "-O2", "-fPIC", "-ffreestanding", "-fno-math-errno", "-nostdlib", "-fno-ident"]),
    List.append(&2, String, [String.concat(["--target=", ClangCompiler.arch_of((arch)), "-none-unknown-elf"])], Bool.pick(List<&2, String>, String.eq((ClangCompiler.arch_of(arch)), "x86_64"), List.append(&2, String, [String.concat(["-march=", (ClangCompiler.cpu_of(arch))])], xf.go((ClangCompiler.feats_tail(arch)), [])), Bool.pick(List<&2, String>, String.eq((ClangCompiler.arch_of(arch)), "arm64"), ["-ffixed-x18", String.concat(["-mcpu=", String.join( List.append(&2, String, [(ClangCompiler.cpu_of(arch))], af.go((ClangCompiler.feats_tail(arch)), [])), "+")])], Bool.pick(List<&2, String>, String.eq((ClangCompiler.arch_of(arch)), "riscv64"), [String.concat(["-march=", String.join( List.append(&2, String, [Bool.pick(String, String.eq((ClangCompiler.cpu_of(arch)), "native"), "rv64g", (ClangCompiler.cpu_of(arch)))], (ClangCompiler.feats_tail(arch))), "_")])], []))))),
    ["-", "-o", "-"])

# `int(x, 16)` for one hex character; the digit value, and -1 for everything else




def R.kind(+ge2: Bool, +supported: Bool, +amsg: String, +umsg: String) -> String:
  Bool.pick(String, Bool.not(ge2), amsg, Bool.pick(String, Bool.not(supported), umsg, "ok"))

# the arch fixtures, in the oracle's order
# the hex fixtures, in the oracle's order