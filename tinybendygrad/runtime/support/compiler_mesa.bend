

#   TODO(p3) runtime/autogen/mesa.py:9  symbol=dll -- the autogen imports: `compiler_mesa.py`'s `from tinygrad.runtime.autogen import mesa, llvm, libc`, and the autogen's own ctypes DLL binding is the wall.
import Base


type Tr is Data:
  Tr{items: List<&2, String>}

def Tr.of() -> Tr: Tr{[]}

def Tr.items(tr: Tr) -> List<&2, String>:
  match tr:
    case Tr{items}: items

def Tr.put(nm: String, arg: String, tr: Tr) -> Tr:
  Tr{List.append(&2, String, Tr.items(tr), [String.concat([nm, "(", arg, ")"])] )}

def hx.digit(+d: U32) -> Char:
  # '0' is 48 and 'a' is 97, so the offset for d >= 10 is 97 - 48 - 10 = 39
  Char.from_u32(U32.add(U32.add(48, Bool.pick(U32, U32.is_gt(d, 9), 39, 0)), d))

def dc.zeros(k: Nat) -> String:
  match k:
    case 0n: ""
    case 1n+p: String.append(dc.zeros(p), "0")

def dc.unpadded(n: U32) -> String: U32.show(n)

# :80  helpers.data64 -- `(data >> 32, data & 0xFFFFFFFF)`, helpers.py:81.

# `data64` returns a TWO-TUPLE (helpers.py:80), so first and last ARE the two
def da.opts_str2(rest: List<&2, U32>, +hd: String) -> List<&2, String>:
  match rest:
    case Nil{}: [hd]
    case h <> t: List.append(&2, String, [hd], da.opts_str2(t, dc.unpadded(h)))

def a3.read.go(cs: List<&2, Char>, acc: Nat) -> Nat:
  match cs:
    case Nil{}: acc
    case h <> t: a3.read.go(t, Nat.add(Nat.mul(acc, 10n), U32.to_nat(U32.sub(Char.to_u32(h), 48))))

# :80 the failure message, verbatim
# :51  cpu_objdump's command. helpers.py:533 writes `kernel.o` into a

# `ir3.ret_parts_str` DERIVES from `ir3.ret_parts`. The first version spelled the
def ir3.ret_parts_str.of(xs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: ir3.ret_parts_str.of(t, List.append(&2, String, acc, [dc.unpadded(h)]))

# :27-28 `struct_lp_type(floating=True, sign=True, width=32, length=4)`
# the trace: the ORDER of the compile_hip-equivalent calls for each class
def lc(t: Tr) -> Tr:
  s0 = Tr.put("nir_deserialize", "opts", t)
  s1 = Tr.put("gallivm_create", "lp_context_ref", s0)
  s2 = Tr.put("lp_build_tgsi_params", "float,sign,32,4", s1)
  s3 = Tr.put("LLVMAddFunction", "entry", s2)
  s4 = Tr.put("lp_build_mask_begin", "one", s3)
  s5 = Tr.put("lp_build_mask_end", "", s4)
  s6 = Tr.put("lp_build_nir_soa", "shader", s5)
  s7 = Tr.put("LLVMBuildRetVoid", "", s6)
  s8 = Tr.put("gallivm_verify_function", "fn", s7)
  s9 = Tr.put("lp_passmgr_run", "module", s8)
  Tr.put("LLVMTargetMachineEmitToMemoryBuffer", "obj", s9)

def nc(t: Tr) -> Tr:
  s0 = Tr.put("nir_deserialize", "nir_options", t)
  s1 = Tr.put("nak_preprocess_nir", "cc", s0)
  s2 = Tr.put("nak_compile_shader", "False,cc,0,None", s1)
  s3 = Tr.put("nak_shader_bin_destroy", "out", s2)
  Tr.put("ralloc_free", "shader", s3)

def rc(t: Tr) -> Tr:
  s0 = Tr.put("nir_deserialize", "nir_options", t)
  s1 = Tr.put("ir3_nir_lower_io_vars_to_temporaries", "shader", s0)
  s2 = Tr.put("ir3_finalize_nir", "cc,opts", s1)
  s3 = Tr.put("ir3_nir_post_finalize", "shader", s2)
  s4 = Tr.put("ir3_compile_shader_nir", "cc,shader,v", s3)
  s5 = Tr.put("ir3_shader_assemble", "v", s4)
  Tr.put("ralloc_free", "pointer(v)", s5)

