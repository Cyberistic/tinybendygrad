# tinybendygrad/runtime/support/compiler_amd.bend -- port of tinygrad/runtime/support/compiler_amd.py
#

# what a BEND file can reach, measured, because it decides what this file is.
#
# The scope note for this unit asserted "bend 2.0.34 has no exec and no
# process spawn". THE FIRST HALF IS WRONG. It was measured rather than believed,
# because the whole value of this file depends on the answer:
#
#   references/bend/bend2/base.bend:182
#     def Process.run(program: String, args: List<String>, input: String,
#       max_output: U32, timeout_ms: U32) ->
#       IO(Result<&1, &1, U32 & String, U32 & (String & String)>)
#       import "./effs/process_run.c"   /  import "./effs/process_run.js"
#
# and `effs/process_run.c` is `posix_spawnp` with stdin/stdout/stderr pipes, a
# poll loop and a `waitpid`. `.agents/slop/cs-probe.bend` runs it on BOTH lanes
# and prints, MEASURED, not inferred:
#
#   /bin/echo hi                    -> Done{(0, ("hi\n", ""))}
#
# So `HIPCCCompiler.compile`'s two `subprocess.run(..., check=True)` calls port
#
# The remaining half of the note -- "an FFI seam, or nothing" -- is resolved by
# the project rule this file follows: a binding DECLARATION for a device with
# no runtime is a comment. So comgr's 28 calls are declared in the trace as
# tagged entries and NOT executed, and EVERYTHING THAT IS PURE is ported and
# gated. See WALL 1.
#
# `Process.run` takes an ARGV LIST, and so does `tinygrad.helpers.system` --
#
# THE SPLIT, stated once and obeyed. A def here EITHER builds the argument of
#
# the measurement that deleted a family of bugs, and it belongs at the top
# because it changed what got written rather than only how.
#
# `set_options` (:32) is `options.split(b' ')` and `IR3Compiler`/`QCOMCompiler`
# are `arch.split(',')`, so the WHOLE port depends on what a literal-separator
# split does with empty fields. `String.split`
# (references/bend/bend2/base.bend:2210 symbol=String.split) was MEASURED
# against CPython's `str.split(sep)` on all nine fixtures the oracle uses, and
# they agree on every one, INCLUDING the empty-field case that a hand-rolled
# splitter gets wrong:
#
#   ""           -> [""]           n=1     (NOT zero -- and :72 sends b"" here)
#   "a  b"       -> ["a","","b"]   n=3     (the middle EMPTY field is kept)
#   "  "         -> ["","",""]     n=3
#   " lead"      -> ["","lead"]    n=2
#   "trail "     -> ["trail",""]   n=2
#   "a\tb"       -> ["a\tb"]       n=1     (a tab is NOT a separator)
#
# So there is NO hand-written splitter in this file. Had one been written, the
#
# THE TABLE IS IN `.agents/slop/tables/runtime-support-compiler_amd-54.md` -- WHAT IS PORTED, DEF BY DEF, with the CPython line it covers.
#
# THE FOUR WALLS, each with its Python line.
#
# WALL 1 -- comgr. Twenty-eight calls into a shared library bend cannot dlopen.
#   The enum values are constants OF that library, and they are not all equal
#   between the two modules: MEASURED on this host, `AMD_COMGR_LANGUAGE_HIP` is
#   4 in `autogen/comgr.py` and 3 in `autogen/comgr_3.py`, which is precisely
#   what :9's assert pins. So the switch and the assert are ported, and the
#   numbers inside them are DECLARED autogen values rather than invented ones.
#   TODO(p3) compiler_amd.py:3  -- `from tinygrad.runtime.autogen import comgr`.
#   TODO(p3) compiler_amd.py:36-77  symbol=compile_hip -- the 28 comgr calls of `compile_hip`.
#   TODO(p3) compiler_amd.py:21-23  symbol=_get_comgr_data -- the two `amd_comgr_get_data` calls.
#
# WALL 2 -- sha256. `hashlib.sha256(' '.join(extra)).hexdigest()[:8]` is eight
#   hex characters of a 64-bit digest. `base.bend` exports `Word`, not
#   `Word(64n)` (bend2-constraints.md POSITION 2320), so there is no digest to
#   compute. The TEMPLATE is ported and gated with the eight characters as a
#   PARAMETER, so the row pins the key and not the hash.
#   TODO(p3) compiler_amd.py:93  symbol=__init__ -- the first EIGHT characters of the sha256 hexdigest.
#
# WALL 3 -- the temp file NAMES. `tempfile.NamedTemporaryFile(suffix=...)`
#   names three files and the two argv lists carry those names. bend has a
#   working `File` (base.bend:303-346) -- `.agents/slop/cs-probe3.bend` writes
#   and reads one on BOTH lanes -- but there is no mkstemp, and the name is
#   random in Python anyway. So the SUFFIX is ported and gated, and the name is
#   a PARAMETER of each argv builder, which is the honest shape:
#   `C.argv1(arch, rocm, bc, src, extra)` is a function of five strings and a
#   list, and the element COUNT is pinned because that is what a wrong flag
#   order or a dropped extra would change.
#   TODO(p3) compiler_amd.py:97-98  symbol=compile -- the three NamedTemporaryFile names.
#
# WALL 4 -- the artifact read-back. `pathlib.Path(libf.name).read_bytes()`
#   returns bytes, and bend has no name to read and no `.hsaco` to name.
#   TODO(p3) compiler_amd.py:94 -- `read_bytes()`.
import Base

# THE TRACE. Which toolchain call the Python makes, in what order, with which
type Tr is Data:
  Tr{items: List<&2, String>}

def Tr.of() -> Tr: Tr{[]}

def A.log_kind() -> U32: 5
def A.exec_kind() -> U32: 8

# :4-10  the comgr version switch and its assert.
#
#     if major.value >= 3:
#       import tinygrad.runtime.autogen.comgr_3 as comgr
#       assert comgr.AMD_COMGR_LANGUAGE_HIP == 3
#
# Two facts, not one: the VERSION selects which module the enums come from, and

def Ad.version(major: U32) -> U32: Bool.to_u32(Bool.and(U32.is_gt(major, 2), True{}))

# :15-18  check().  `c.msg` answers the message for a NON-zero status and the
# empty string for zero, so the one caller tests emptiness instead of branching
# twice, and the trace is truncated at that point.

# :28-32  set_options(). `sp.n` is the number of arguments comgr is handed.
# See the measurement that deleted a family of bugs: `String.split` already
# keeps the empty fields, so this is the length and nothing else.

# :35-38  the ISA NAME.  `b"amdgcn-amd-amdhsa--" + arch.encode()`.

# :39  the LOGGING FLAG, and :38's language: both autogen constants.

# :49-55 / :56-57  THE `asm` BRANCH. The data NAME is the only difference
# besides the action, and it is a suffix on a fixed prefix:
#     asm:  amd_comgr_set_data_name(data_src, b"<null>.s")
#     else: amd_comgr_set_data_name(data_src, b"<null>")

# :60-63  THE THIRTEEN OPTIONS, and :64's `' '.join`.
#
# Written as an explicit LITERAL LIST rather than a fold, because a fold over a
#
#   "-O3", "-mcumode", "--hip-version=6.0.32830", "-DHIP_VERSION_MAJOR=6",
#
# which is THIRTEEN list elements and, once `' '.join` then `.split(b' ')` have
# been through `set_options`, NINETEEN comgr arguments. Measured: `optn0=19`.
# The six elements that contain a space (`-I/opt/rocm/include` has none; the
# `-Xclang` triples have two each) are the difference, and `h.opt_n` is the row.

# :52 / :65 / :70 / :72  THE FOUR ACTIONS, in order, and the two constant
# option strings. The order is the thing a trace exists for: the same three
# `do_action` calls run in both branches and only the FIRST differs.





# :20-25  _get_comgr_data. Four calls, and the SIZE is read TWICE -- once to
# ask how big the buffer is and once inside the buffer that was allocated at
# that size. The order is what `gd.*` records.

def gd.pick_kind(exec_kind: Bool) -> U32:
  Bool.pick(U32, exec_kind, A.exec_kind(), A.log_kind())

def gd.calls() -> U32: 4

# the FOUR calls, in order: the one that names the data, the two that read the
# size, and the one that releases it
def gd.calls_name() -> String:
  "amd_comgr_action_data_get_data amd_comgr_get_data amd_comgr_get_data amd_comgr_release_data"

# :81-84  HIPCompiler's CACHE KEY.  `f"compile_hip_{self.arch}"`.

# :85-87  HIPCompiler.compile's ASM PREDICATE, and it is subtler than it
# looks:
#
#     compile_hip(src, self.arch, src.split('\n', 1)[0].strip() == '.text')
#
# `split('\n', 1)[0]` is the FIRST LINE ONLY, `.strip()` removes whitespace from
# BOTH ends of that line, and the comparison is against the exact five bytes
# `.text`. MEASURED, and every one of these cases is a row:
#     ".text"            True     "  .text  \nfoo"   True    (strip both ends)
#     "\t.text\t\n"      True     " .text\n\tmore\n" True   (tab is whitespace)
#     "\n.text"          False    (the FIRST line is empty, and empty != ".text")
#     "x\n.text\n"       False    (same trap, with a name on line one)
#     ".text extra"      False    (no `startswith`: the WHOLE line must equal it)
#     ".text;x"          False    (no `in`, no comment stripping)
#     ".TEXT"            False    (case sensitive)
#     ""                 False
#
# `C.is_asm` is three defs because a `match` may not follow a `<-` bind and a
# `Maybe` is read once; the caller builds the first line, then trims it.

def C.first_line.of(xs: List<&2, String>) -> String:
  match xs:
    case Nil{}: ""
    case h <> t: h

def C.first_line(src: String) -> String: C.first_line.of(String.split(src, '\n'))

def C.is_asm(src: String) -> Bool: String.eq(String.trim(C.first_line(src)), ".text")

# :88  `amdgpu_disassemble(lib)`. The trace entry is the call; its argument is
# the artifact, which is a WALL.

def C.dis_row(arch: String) -> String: String.concat(["amdgpu_disassemble(", arch, ")"])

# :91-94  HIPCCCompiler's CACHE KEY.
#
#     f"compile_hipcc_{arch}_{sha256(' '.join(extra)).hexdigest()[:8]}" +
#       ("_nohipcc" if self.no_hipcc else "")
#
# The digest is WALL 2 and arrives as `hex8`. The `' '.join` is `C.join_extra`
# and is gated on its own because it is the thing the digest is computed OVER --
# a join that dropped a trailing empty option would still hash to 8 characters
# and would be invisible in the key.
#
# `helpers.getenv` is `@functools.cache`, so `NO_HIPCC` is read ONCE
# per process. That is why the oracle needs a FRESH interpreter to observe
# `no_hipcc` true, and why `amd.cc_nohip.ncalls=0` holds even with the variable
# set after startup. `C.short_circuit` is the observable consequence.

def C.join_extra(extra: List<&2, String>) -> String: String.join(extra, " ")

# :97-98  THE THREE TEMP SUFFIXES. The names are random (WALL 3); the suffixes
# are the part the port constructs, and `amd.cc_*.argvn*` counts depend on them
# being the right three files in the right order.

def C.suffixes() -> List<&2, String>: [".cpp", ".bc", ".hsaco"]

def C.suffix_of(+i: U32) -> String:
  # Two equality tests, not a `U32` literal ladder: a literal arm is a PREFIX
  # match (bend2-constraints.md POSITION 1885), so `case 2: ... case 1: ...`
  # routes 3 to the 2 arm and there is no error.
  Bool.pick(String, U32.is_eq(i, 0), ".cpp", Bool.pick(String, U32.is_eq(i, 1), ".bc", ".hsaco"))

# :102-106  the two argv lists. the headline of this file.
#
#   subprocess.run(["hipcc", "-c", "-emit-llvm", "--cuda-device-only", "-O3", "-mcumode",
#
# `extra_options` is APPENDED, after the source file -- not before `-o`. So the
# element count is 11 with no extras and 13 with two, and a port that spliced
# them elsewhere keeps the COUNT and loses the ORDER, which is why `C.argv_n`
# is pinned next to the joined string.
#
# `rocm_path` is `getenv("ROCM_PATH", "/opt/rocm")`; `getenv` is
# `type(default)(os.getenv(key, default))`, so the default is a STRING and the
# value is used verbatim.

def C.rocm_default() -> String: "/opt/rocm"

def C.prog() -> String: "hipcc"

# THE GATE. Every `py=` expectation below is a row of `.agents/slop/cs_oracle.py`
# reproduced BY CALLING the real Python. Nothing here is transcribed.

