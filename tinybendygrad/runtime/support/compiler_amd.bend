
#   TODO(p3) compiler_amd.py:3  -- `from tinygrad.runtime.autogen import comgr`.
import Base

# THE TRACE. Which toolchain call the Python makes, in what order, with which
type Tr is Data:
  Tr{items: List<&2, String>}

def Tr.of() -> Tr: Tr{[]}

def A.log_kind() -> U32: 5
def A.exec_kind() -> U32: 8


def Ad.version(major: U32) -> U32: Bool.to_u32(Bool.and(U32.is_gt(major, 2), True{}))



# :35-38  the ISA NAME.  `b"amdgcn-amd-amdhsa--" + arch.encode()`.

# :39  the LOGGING FLAG, and :38's language: both autogen constants.









def gd.pick_kind(exec_kind: Bool) -> U32:
  Bool.pick(U32, exec_kind, A.exec_kind(), A.log_kind())

def gd.calls() -> U32: 4

def gd.calls_name() -> String:
  "amd_comgr_action_data_get_data amd_comgr_get_data amd_comgr_get_data amd_comgr_release_data"

# :81-84  HIPCompiler's CACHE KEY.  `f"compile_hip_{self.arch}"`.


def C.first_line.of(xs: List<&2, String>) -> String:
  match xs:
    case Nil{}: ""
    case h <> t: h

def C.first_line(src: String) -> String: C.first_line.of(String.split(src, '\n'))

def C.is_asm(src: String) -> Bool: String.eq(String.trim(C.first_line(src)), ".text")


def C.dis_row(arch: String) -> String: String.concat(["amdgpu_disassemble(", arch, ")"])


def C.join_extra(extra: List<&2, String>) -> String: String.join(extra, " ")


def C.suffixes() -> List<&2, String>: [".cpp", ".bc", ".hsaco"]

def C.suffix_of(+i: U32) -> String:
  Bool.pick(String, U32.is_eq(i, 0), ".cpp", Bool.pick(String, U32.is_eq(i, 1), ".bc", ".hsaco"))


def C.rocm_default() -> String: "/opt/rocm"

def C.prog() -> String: "hipcc"


