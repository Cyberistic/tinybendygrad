
#   TODO(p3) compiler_cuda.py:28-35 -- the six `re.sub` SCANS.
import Base


def colored.colors() -> List<&2, String>:
  ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"]

def ci.go(+xs: List<&2, String>, +color: String, +i: U32) -> U32:
  match xs:
    case Nil{}: 0
    case h <> t: Bool.pick(U32, String.eq(h, color), i, ci.go(t, color, U32.add(i, 1)))

def colored.index(+color: String) -> U32: ci.go(colored.colors(), color, 0)

def colored.esc(+color: String) -> U32:
  U32.add(U32.add(30, colored.index(color)),
    Bool.pick(U32, String.eq(String.to_upper(color), color), 60, 0))

def colored.bg_esc(+color: String) -> U32: U32.add(colored.esc(color), 10)

def colored.on() -> String: String.from_list([Char.from_u32(27)])

def colored.reset() -> String: String.concat([String.from_list([Char.from_u32(27)]), "[0m"])

def colored.open(+n: U32) -> String: String.concat([String.from_list([Char.from_u32(27)]), "[", U32.show(n), "m"])

# `colored(st, color)` with `color=None` is the identity, and `NO_COLOR` is too
def colored(+st: String, +color: String, +bg: Bool, +nocolor: Bool) -> String:
  Bool.pick(String, Bool.or(nocolor, String.is_empty(color)), st,
    String.concat([Bool.pick(String, bg, colored.open(colored.bg_esc(color)), colored.open(colored.esc(color))),
      st, colored.reset()]))

def colored.none() -> String: ""


def pretty_ptx.pat0() -> String:
  "([!@<\\[\\s,\\+\\-;\\n])((?:[_%$][\\w%\\$_]+(?:\\.[xyz])?\\:?)|(?:buf\\d+))([<>\\]\\s,\\+\\-;\\n\\)])"
def pretty_ptx.pat1() -> String: "(.)((?:b|s|u|f)(?:8|16|32|64)|pred)([\\.\\s])"
def pretty_ptx.pat2() -> String: "^(\\s*)([\\w]+)(.*?;$)"
def pretty_ptx.pat3() -> String:
  "([<>\\[\\]\\s,\\+\\-;])((?:0[fF][0-9a-fA-F]{8})|(?:[0-9]+)|(?:0[xX][0-9a-fA-F]+))([<>\\[\\]\\s,\\+\\-;])"
def pretty_ptx.pat4() -> String: "(\\.)(param|reg|global)"
def pretty_ptx.pat5() -> String: "(\\.)(version|target|address_size|visible|entry)"

def pretty_ptx.pat_n() -> U32: 6


def root() -> String: "/ROOT"

def osx_docker_cmd() -> String:
  String.join(["docker", "run", "--rm", "-i", "-v",
    String.concat([root(), ":", root()]), "-e", String.concat(["PYTHONPATH=", root()]),
    "ghcr.io/tinygrad/cuda-arm64:v2.3"], " ")


def _get_bytes.calls() -> U32: 2

def _get_bytes.calls_name(+ptx: Bool) -> String:
  Bool.pick(String, ptx, "nvrtcGetPTXSize,nvrtcGetPTX", "nvrtcGetCUBINSize,nvrtcGetCUBIN")

def _get_bytes.pick(+ptx: Bool) -> U32: Bool.to_u32(ptx)

def _get_bytes.zero() -> U32: 0



def cuda_disassemble.fname_prefix() -> String: "tinycuda_"

def cuda_disassemble.fname_prefix_n() -> U32: 8

def cuda_disassemble.fname(+digest: String) -> String:
  String.concat([cuda_disassemble.fname_prefix(), digest])

def cuda_disassemble.fname_n(+digest: String) -> U32: U32.add(8, U32.from_nat(String.length(digest)))

def cuda_disassemble.ptxas(+arch: String, +fn: String, +ptx: Bool) -> String:
  Bool.pick(String, Bool.not(ptx), "",
    String.join(["ptxas", String.concat(["-arch=", arch]), "-o", fn, fn], " "))

def cuda_disassemble.nvdisasm(+fn: String) -> String: String.join(["nvdisasm", fn], " ")

def cuda_disassemble.fail() -> String: "Failed to generate SASS"

def cuda_disassemble.fail2() -> String:
  "Make sure your PATH contains ptxas/nvdisasm binary of compatible version."

# `lib.rstrip(b'\x00')` drops TRAILING zeros and KEEPS leading ones, so
def rst.allzeros(+bs: List<&2, U32>) -> Bool:
  match bs:
    case Nil{}: True{}
    case h <> t: Bool.and(U32.is_zero(h), rst.allzeros(t))

def rst.go(+bs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match bs:
    case Nil{}: acc
    case h <> t: Bool.pick(List<&2, U32>, U32.is_zero(h),
      Bool.pick(List<&2, U32>, rst.allzeros(t), acc,
        rst.go(t, List.append(&2, U32, acc, [h]))),
      rst.go(t, List.append(&2, U32, acc, [h])))

def rst.bs(+bs: List<&2, U32>) -> List<&2, U32>: rst.go(bs, [])

def zr.n(+bs: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, rst.bs(bs)))


# the `@2` process's `CUDA_PATH`, as the port's parameter
def P_CUDA() -> String: "/my/cuda"

def nvrtc_ge_12_4(+major: U32, +minor: U32) -> Bool:
  Bool.or(U32.is_gt(major, 12), Bool.and(U32.is_eq(major, 12), U32.is_ge(minor, 4)))

def NVRTCCompiler.opts_last(+cudapath: String, +opt: Bool) -> String:
  Bool.pick(String, opt, "--minimal", "-I/opt/cuda/include")

def NVRTCCompiler.key(+cache_key: String, +arch: String) -> String:
  String.concat(["compile_", cache_key, "_", arch])

def NVRTCCompiler.cachekey_default() -> String: "cuda"

def NVRTCCompiler.key2(+cache_key: String, +arch: String) -> String:
  String.concat(["compile_", cache_key, "_", arch])

def NVRTCCompiler.dis_row(+arch: String, +ptx: Bool) -> String:
  Bool.pick(String, ptx,
    String.concat(["cuda_disassemble(", arch, ", ptx=True)"]),
    String.concat(["cuda_disassemble(", arch, ", ptx=False)"]))

# :57-61  `compile`'s FIVE calls, in order: create, compile, size, get, destroy.
def NVRTCCompiler.calls() -> U32: 5

def NVRTCCompiler.calls_name(+ptx: Bool) -> String:
  Bool.pick(String, ptx,
    "nvrtcCreateProgram nvrtcCompileProgram nvrtcGetPTXSize nvrtcGetPTX nvrtcDestroyProgram",
    "nvrtcCreateProgram nvrtcCompileProgram nvrtcGetCUBINSize nvrtcGetCUBIN nvrtcDestroyProgram")

def NVRTCCompiler.first() -> String: "nvrtcCreateProgram"

def NVRTCCompiler.last() -> String: "nvrtcDestroyProgram"

def to_char_p_p_n(+n: U32) -> U32: n

def NVRTCCompiler.name() -> String: "<null>"


def NVCCCompiler.mode(+ptx: Bool) -> String: Bool.pick(String, ptx, "-ptx", "-cubin")

def NVCCCompiler.suffix(+ptx: Bool) -> String: Bool.pick(String, ptx, ".ptx", ".cubin")

def NVCCCompiler.src_suffix() -> String: ".cu"

def NVCCCompiler.suffixes() -> List<&2, String>: [".cu", ".ptx", ".cubin"]

def NVCCCompiler.join(+extra: List<&2, String>) -> String: String.join(extra, " ")

def NVCCCompiler.cmd(+arch: String, +mode: String, +lib: String, +src: String, +extra: List<&2, String>) -> String:
  String.append(String.concat(["nvcc -arch=", arch, " ", mode, " -o ", lib, " ", src, " "]),
    NVCCCompiler.join(extra))

def NVCCCompiler.keystr(+cache_key: String, +ptx: Bool, +arch: String) -> String:
  String.concat(["compile_nvcc_", cache_key, Bool.pick(String, ptx, "ptx", ""), "_", arch])

def NVCCCompiler.cachekey_default() -> String: "cuda"

def NVCCCompiler.key(+cache_key: String, +ptx: Bool, +arch: String, +hex8: String) -> String:
  String.concat([NVCCCompiler.keystr(cache_key, ptx, arch), "_", hex8])

def NVCCCompiler.dis_row(+arch: String, +ptx: Bool) -> String:
  Bool.pick(String, ptx,
    String.concat(["cuda_disassemble(", arch, ", ptx=True)"]),
    String.concat(["cuda_disassemble(", arch, ", ptx=False)"]))


def PTXCompiler.key(+cache_key: String, +arch: String) -> String:
  String.concat(["compile_", cache_key, "_", arch])

def PTXCompiler.cachekey_default() -> String: "ptx"

def pt.num.rd(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{v}: v
    case None{}: 0

def PTXCompiler.num(+arch: String) -> U32: pt.num.rd(U32.read(String.drop(arch, 3n)))

def PTXCompiler.ver(+arch: String) -> String:
  Bool.pick(String, U32.is_ge(PTXCompiler.num(arch), 120), "8.7",
    Bool.pick(String, U32.is_ge(PTXCompiler.num(arch), 89), "7.8", "7.5"))

def PTXCompiler.ge120(+arch: String) -> Bool: U32.is_ge(PTXCompiler.num(arch), 120)

def PTXCompiler.ge89(+arch: String) -> Bool: U32.is_ge(PTXCompiler.num(arch), 89)

def PTXCompiler.ver_ok(+arch: String) -> Bool: Bool.not(List.is_empty(&2, String, String.split(String.drop(arch, 3n), ' ')))

# `str.replace(find, repl)`, EVERY occurrence, in order
def rp.drop(+cs: List<&2, Char>, +n: Nat) -> List<&2, Char>: List.drop(&2, Char, cs, n)

def hc(+cs: List<&2, Char>) -> Char: Maybe.default(&2, Char, List.head(&2, Char, cs), ' ')

def rp.at(+cs: List<&2, Char>, +find: List<&2, Char>) -> Bool:
  Bool.and(Bool.not(List.is_empty(&2, Char, cs)), Bool.and(Bool.not(List.is_empty(&2, Char, find)),
    Char.is_eq(hc(cs), hc(find))))

def rp.go(+k: Nat, +cs: List<&2, Char>, +find: List<&2, Char>, +repl: List<&2, Char>,
          +acc: List<&2, Char>) -> List<&2, Char>:
  match k:
    case 0n: acc
    case 1n+p: match cs:
      case Nil{}: acc
      case h <> t: Bool.pick(List<&2, Char>, rp.at(cs, find),
        rp.go(p, rp.drop(t, Nat.sub(String.length(String.from_list(find)), 1n)), find, repl,
          List.append(&2, Char, acc, repl)),
        rp.go(p, t, find, repl, List.append(&2, Char, acc, [h])))

def rp.str(+k: Nat, +cs: List<&2, Char>, +find: List<&2, Char>, +repl: List<&2, Char>,
           +acc: List<&2, Char>) -> String: String.from_list(rp.go(k, cs, find, repl, acc))

def PTXCompiler.replace(+src: String, +find: String, +repl: String) -> String:
  rp.str(String.length(src), String.to_list(src), String.to_list(find), String.to_list(repl), [])

def PTXCompiler.compile(+src: String, +arch: String) -> String:
  PTXCompiler.replace(PTXCompiler.replace(src, "TARGET", arch), "VERSION", PTXCompiler.ver(arch))

def PTXCompiler.dis_row(+arch: String) -> String:
  String.concat(["cuda_disassemble(", arch, ", ptx=True)"])


def NVPTXCompiler.cachekey() -> String: "nv_ptx"

def NVPTXCompiler.key(+arch: String) -> String: PTXCompiler.key(NVPTXCompiler.cachekey(), arch)

def NVPTXCompiler.calls() -> U32: 6

def NVPTXCompiler.calls_name() -> String:
  "nvJitLinkCreate,nvJitLinkAddData,nvJitLinkComplete,nvJitLinkGetLinkedCubinSize,nvJitLinkGetLinkedCubin,nvJitLinkDestroy"

def NVPTXCompiler.first() -> String: "nvJitLinkCreate"

def NVPTXCompiler.last() -> String: "nvJitLinkDestroy"

def NVPTXCompiler.arch_opt(+arch: String) -> String: String.concat(["-arch=", arch])

def NVPTXCompiler.arch_opt_n() -> U32: 1

def NVPTXCompiler.input_kind() -> U32: 2

def NVPTXCompiler.input_name() -> String: "<null>"

def NVPTXCompiler.dis_row(+arch: String) -> String: String.concat(["cuda_disassemble(", arch, ")"])

# the nth space-separated field of a joined list, as a two-arm ladder over a
def ct.dropn(+k: Nat, +xs: List<&2, String>) -> List<&2, String>:
  match k:
    case 0n: xs
    case 1n+p: ct.dropn(p, List.tail(&2, String, xs))

def ct.nth(+xs: List<&2, String>) -> String: Maybe.default(&2, String, List.head(&2, String, xs), "")

def ct.at(+xs: List<&2, String>, +i: U32) -> String: ct.nth(ct.dropn(U32.to_nat(i), xs))

def ct.first(+xs: List<&2, String>) -> String: ct.at(xs, 0)

def ct.second(+xs: List<&2, String>) -> String: ct.at(xs, 1)

def ct.third(+xs: List<&2, String>) -> String: ct.at(xs, 2)

def P_BYTES1() -> List<&2, U32>: [0, 112, 116, 120, 0, 0]
def P_BYTES2() -> List<&2, U32>: [0, 99, 117, 98, 0]
def P_BYTES3() -> List<&2, U32>: [0, 0, 0]
def P_BYTES4() -> List<&2, U32>: []

def P_SRC() -> String: String.join([".version TARGET", ".version VERSION", ".target TARGET"], ";")


