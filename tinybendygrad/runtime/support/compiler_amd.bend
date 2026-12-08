
#   TODO(p3) compiler_amd.py:3  -- `from tinygrad.runtime.autogen import comgr`.
import Base

# THE TRACE. Which toolchain call the Python makes, in what order, with which
type Tr is Data:
  Tr{items: List<&2, String>}

def Tr.of() -> Tr: Tr{[]}

# :35-38  the ISA NAME.  `b"amdgcn-amd-amdhsa--" + arch.encode()`.

# :39  the LOGGING FLAG, and :38's language: both autogen constants.









# :81-84  HIPCompiler's CACHE KEY.  `f"compile_hip_{self.arch}"`.

