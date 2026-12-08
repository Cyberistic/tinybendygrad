
#   TODO(p3) compiler_cpu.py:21 -- the `subprocess.check_output` CALL itself.

#   TODO(p3) compiler_cpu.py:22 -- `src.encode('utf-8')`.
import Base


def ClangCompiler.ge2(+n: U32) -> Bool: U32.is_ge(n, 2)

def ClangCompiler.min_n() -> U32: 2

def ClangCompiler.msg(+arch: List<&2, String>) -> String:
  String.concat(["invalid arch string: '", String.join(arch, ","), "', expected '<arch>,<cpu>,[<feats>]' (eg. 'x86_64,znver2')"])


def ClangCompiler.n(+xs: List<&2, String>) -> U32: U32.from_nat(List.length(&2, String, xs))

def str.at.of(m: Maybe<&2, String>) -> String:
  match m:
    case Some{v}: v
    case None{}: ""

def ClangCompiler.at(+xs: List<&2, String>, +i: U32) -> String:
  str.at.of(List.get(&2, String, xs, U32.to_nat(i)))

def ClangCompiler.arch_of(+xs: List<&2, String>) -> String: ClangCompiler.at(xs, 0)

def ClangCompiler.cpu_of(+xs: List<&2, String>) -> String: ClangCompiler.at(xs, 1)

def ClangCompiler.feats_tail(+xs: List<&2, String>) -> List<&2, String>: List.drop(&2, String, xs, 2n)

def ClangCompiler.feats(+xs: List<&2, String>) -> String: String.join(ClangCompiler.feats_tail(xs), ",")

def ClangCompiler.feats_n(+xs: List<&2, String>) -> U32: U32.from_nat(List.length(&2, String, ClangCompiler.feats_tail(xs)))


def ClangCompiler.x86_feat(+f: String) -> String:
  Bool.pick(String, String.starts_with(f, "-"),
    String.concat(["-mno", f]), String.concat(["-m", f]))

def xf.go(+xs: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: xf.go(t, List.append(&2, String, acc, [ClangCompiler.x86_feat(h)]))

def ClangCompiler.x86_args(+cpu: String, +feats: List<&2, String>) -> List<&2, String>:
  List.append(&2, String, [String.concat(["-march=", cpu])], xf.go(feats, []))


def ClangCompiler.arm64_feat(+f: String) -> String:
  Bool.pick(String, String.starts_with(f, "-"),
    String.concat(["no", String.drop(f, 1n)]), f)

def af.go(+xs: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: af.go(t, List.append(&2, String, acc, [ClangCompiler.arm64_feat(h)]))

def ClangCompiler.arm64_args(+cpu: String, +feats: List<&2, String>) -> List<&2, String>:
  ["-ffixed-x18", String.concat(["-mcpu=", String.join(
    List.append(&2, String, [cpu], af.go(feats, [])), "+")])]

def ClangCompiler.arm64_fixed() -> String: "-ffixed-x18"


def ClangCompiler.riscv64_cpu(+cpu: String) -> String:
  Bool.pick(String, String.eq(cpu, "native"), "rv64g", cpu)

def ClangCompiler.riscv64_args(+cpu: String, +feats: List<&2, String>) -> List<&2, String>:
  [String.concat(["-march=", String.join(
    List.append(&2, String, [ClangCompiler.riscv64_cpu(cpu)], feats), "_")])]


def ClangCompiler.is_x86(+a: String) -> Bool: String.eq(a, "x86_64")

def ClangCompiler.is_arm(+a: String) -> Bool: String.eq(a, "arm64")

def ClangCompiler.is_riscv(+a: String) -> Bool: String.eq(a, "riscv64")

def ClangCompiler.supported(+arch: List<&2, String>) -> Bool:
  Bool.or(ClangCompiler.is_x86(ClangCompiler.arch_of(arch)),
    Bool.or(ClangCompiler.is_arm(ClangCompiler.arch_of(arch)),
      ClangCompiler.is_riscv(ClangCompiler.arch_of(arch))))

def ClangCompiler.unsupported(+arch: List<&2, String>) -> String:
  String.concat(["RuntimeError: unsupported arch: '", ClangCompiler.arch_of(arch), "'"])

def ClangCompiler.args(+arch: List<&2, String>) -> List<&2, String>:
  Bool.pick(List<&2, String>, ClangCompiler.is_x86(ClangCompiler.arch_of(arch)),
    ClangCompiler.x86_args(ClangCompiler.cpu_of(arch), ClangCompiler.feats_tail(arch)),
    Bool.pick(List<&2, String>, ClangCompiler.is_arm(ClangCompiler.arch_of(arch)),
      ClangCompiler.arm64_args(ClangCompiler.cpu_of(arch), ClangCompiler.feats_tail(arch)),
      Bool.pick(List<&2, String>, ClangCompiler.is_riscv(ClangCompiler.arch_of(arch)),
        ClangCompiler.riscv64_args(ClangCompiler.cpu_of(arch), ClangCompiler.feats_tail(arch)), [])))

def ClangCompiler.args_n(+arch: List<&2, String>) -> U32:
  U32.from_nat(List.length(&2, String, ClangCompiler.args(arch)))

def ClangCompiler.arm_n(+arch: List<&2, String>) -> U32:
  Bool.pick(U32, ClangCompiler.is_riscv(ClangCompiler.arch_of(arch)), 1,
    Bool.pick(U32, ClangCompiler.is_arm(ClangCompiler.arch_of(arch)), 2, 1))


def ClangCompiler.cachekey_default() -> String: "compile_clang_obj"

def ClangCompiler.key(+cachekey: String, +arch: List<&2, String>) -> String:
  String.concat([cachekey, "_", String.join(arch, "_")])


def ClangCompiler.target(+arch: List<&2, String>) -> String:
  String.concat(["--target=", ClangCompiler.arch_of(arch), "-none-unknown-elf"])

def ClangCompiler.compile_fixed() -> List<&2, String>:
  ["-c", "-x", "c", "-O2", "-fPIC", "-ffreestanding", "-fno-math-errno", "-nostdlib", "-fno-ident"]

def ClangCompiler.compile_fixed_n() -> U32: 9

def ClangCompiler.compile_tail() -> List<&2, String>: ["-", "-o", "-"]

def ClangCompiler.compile_tail_n() -> U32: 3

def ClangCompiler.prog_default() -> String: "clang"

def ClangCompiler.compile_argv(+cc: String, +arch: List<&2, String>) -> List<&2, String>:
  List.append(&2, String, List.append(&2, String,
    List.append(&2, String, [cc], ClangCompiler.compile_fixed()),
    List.append(&2, String, [ClangCompiler.target(arch)], ClangCompiler.args(arch))),
    ClangCompiler.compile_tail())

def ClangCompiler.argv_n(+arch: List<&2, String>) -> U32: U32.add(14, ClangCompiler.args_n(arch))


def ClangCompiler.dis_row(+arch: List<&2, String>) -> String:
  String.concat(["cpu_objdump(", ClangCompiler.arch_of(arch), ")"])


def X86Compiler.key() -> String: "None"

def X86Compiler.dis_row() -> String: "capstone_flatdump(x86_64)"

def X86Compiler.arch() -> String: "x86_64"

# `int(x, 16)` for one hex character; the digit value, and -1 for everything else
def X86Compiler.nibble(+c: Char) -> U32: Bool.pick(U32, Char.is_eq(c, '0'), 0, Bool.pick(U32, Char.is_eq(c, '1'), 1, Bool.pick(U32, Char.is_eq(c, '2'), 2, Bool.pick(U32, Char.is_eq(c, '3'), 3, Bool.pick(U32, Char.is_eq(c, '4'), 4, Bool.pick(U32, Char.is_eq(c, '5'), 5, Bool.pick(U32, Char.is_eq(c, '6'), 6, Bool.pick(U32, Char.is_eq(c, '7'), 7, Bool.pick(U32, Char.is_eq(c, '8'), 8, Bool.pick(U32, Char.is_eq(c, '9'), 9, Bool.pick(U32, Char.is_eq(c, 'a'), 10, Bool.pick(U32, Char.is_eq(c, 'A'), 10, Bool.pick(U32, Char.is_eq(c, 'b'), 11, Bool.pick(U32, Char.is_eq(c, 'B'), 11, Bool.pick(U32, Char.is_eq(c, 'c'), 12, Bool.pick(U32, Char.is_eq(c, 'C'), 12, Bool.pick(U32, Char.is_eq(c, 'd'), 13, Bool.pick(U32, Char.is_eq(c, 'D'), 13, Bool.pick(U32, Char.is_eq(c, 'e'), 14, Bool.pick(U32, Char.is_eq(c, 'E'), 14, Bool.pick(U32, Char.is_eq(c, 'f'), 15, Bool.pick(U32, Char.is_eq(c, 'F'), 15, 4294967295))))))))))))))))))))))

def X86Compiler.is_hex(+c: Char) -> Bool: U32.is_ne(X86Compiler.nibble(c), 4294967295)

def hx.count(+k: Nat, +cs: List<&2, Char>, +n: U32) -> U32:
  match k:
    case 0n: n
    case 1n+p: match cs:
      case Nil{}: n
      case h <> t: Bool.pick(U32, Bool.or(Char.is_eq(h, ' '), Bool.not(X86Compiler.is_hex(h))),
        hx.count(p, t, n), hx.count(p, t, U32.add(n, 1)))

def hx.bad(+k: Nat, +cs: List<&2, Char>, +pos: Nat, +found: U32) -> U32:
  match k:
    case 0n: found
    case 1n+p: match cs:
      case Nil{}: found
      case h <> t: Bool.pick(U32, U32.is_eq(found, 4294967295),
        Bool.pick(U32, Bool.or(Char.is_eq(h, ' '), X86Compiler.is_hex(h)),
          hx.bad(p, t, Nat.add(pos, 1n), found), hx.bad(p, t, pos, U32.from_nat(pos))),
        hx.bad(p, t, Nat.add(pos, 1n), found))

def X86Compiler.hex_digs(+s: String) -> U32: hx.count(String.length(s), String.to_list(s), 0)

def X86Compiler.hex_bad(+s: String) -> U32: hx.bad(String.length(s), String.to_list(s), 0n, 4294967295)

def X86Compiler.hex_n(+s: String) -> U32: U32.div(X86Compiler.hex_digs(s), 2)

def X86Compiler.hex_ok(+s: String) -> Bool:
  Bool.and(U32.is_eq(X86Compiler.hex_bad(s), 4294967295), U32.is_even(X86Compiler.hex_digs(s)))

def X86Compiler.bad_pos(+s: String) -> U32:
  Bool.pick(U32, U32.is_eq(X86Compiler.hex_bad(s), 4294967295),
    X86Compiler.hex_digs(s), X86Compiler.hex_bad(s))

def X86Compiler.hex_err(+s: String) -> String:
  String.concat(["ValueError: non-hexadecimal number found in fromhex() arg at position ", U32.show(X86Compiler.bad_pos(s))])

def hs.go(+k: Nat, +cs: List<&2, Char>, +acc: List<&2, Char>) -> List<&2, Char>:
  match k:
    case 0n: acc
    case 1n+p: match cs:
      case Nil{}: acc
      case h <> t: Bool.pick(List<&2, Char>, Char.is_eq(h, ' '), hs.go(p, t, acc),
        hs.go(p, t, List.append(&2, Char, acc, [Char.to_lower(h)])))

def X86Compiler.hex_str(+s: String) -> String: String.from_list(hs.go(String.length(s), String.to_list(s), []))

def HEX_OF(+s: String) -> String:
  Bool.pick(String, X86Compiler.hex_ok(s), X86Compiler.hex_str(s), X86Compiler.hex_err(s))

def R.kind(+ge2: Bool, +supported: Bool, +amsg: String, +umsg: String) -> String:
  Bool.pick(String, Bool.not(ge2), amsg, Bool.pick(String, Bool.not(supported), umsg, "ok"))

def PROG_SET() -> String: "mycc"

# the arch fixtures, in the oracle's order
def A1() -> List<&2, String>: ["x86_64", "znver2"]
def A2() -> List<&2, String>: ["x86_64", "znver2", "-sse", "-avx2", "+fma", "nosse"]
def A3() -> List<&2, String>: ["x86_64"]
def A4() -> List<&2, String>: []
def A5() -> List<&2, String>: ["arm64", "apple-m1"]
def A6() -> List<&2, String>: ["arm64", "apple-m1", "-sve", "+crypto", "-lse"]
def A7() -> List<&2, String>: ["arm64", "-sve"]
def A8() -> List<&2, String>: ["riscv64", "native"]
def A9() -> List<&2, String>: ["riscv64", "native", "+zba", "+zve64d"]
def A10() -> List<&2, String>: ["riscv64", "rv64gc", "+zve64d", "-v"]
def A11() -> List<&2, String>: ["sparc64", "x"]
def A12() -> List<&2, String>: ["X86_64", "znver2"]
def A13() -> List<&2, String>: ["x86_64", "znver2", ""]

# the hex fixtures, in the oracle's order
def H1() -> String: "7f454c46"
def H2() -> String: ""
def H3() -> String: "7f 45 4c"
def H4() -> String: "DEADBEEF"
def H5() -> String: "7f454c4"
def H6() -> String: "zz"
def H7() -> String: "7f-45"
def H8() -> String: "7f.45"


