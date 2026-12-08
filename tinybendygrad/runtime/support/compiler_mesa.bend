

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

def Tr.text(tr: Tr) -> String: String.join(Tr.items(tr), " ")

def NAKD() -> String: "1ac1ef01e96caf1be0d329331a4fc2a8"


def hx.digit(+d: U32) -> Char:
  # '0' is 48 and 'a' is 97, so the offset for d >= 10 is 97 - 48 - 10 = 39
  Char.from_u32(U32.add(U32.add(48, Bool.pick(U32, U32.is_gt(d, 9), 39, 0)), d))

def hx.pair(+b: U32) -> String:
  String.from_list([hx.digit(U32.shrn(b, 4n)), hx.digit(U32.and(b, 15))])

def hx.u32_8(+v: U32) -> String:
  String.append(String.append(hx.pair(U32.shrn(v, 24n)),
    hx.pair(U32.and(U32.shrn(v, 16n), 255))),
    String.append(hx.pair(U32.and(U32.shrn(v, 8n), 255)), hx.pair(U32.and(v, 255))))

def dc.zeros(k: Nat) -> String:
  match k:
    case 0n: ""
    case 1n+p: String.append(dc.zeros(p), "0")

def dc.unpadded(n: U32) -> String: U32.show(n)

def dc.d1(n: U32) -> String: U32.show(n)

def dc.fixed.of(+len: Nat, +w: U32, +s: String) -> String:
  Bool.pick(String, Nat.is_lt(len, U32.to_nat(w)),
    String.concat([dc.zeros(Nat.sub(U32.to_nat(w), len)), s]), s)

def dc.fixed(w: U32, +n: U32) -> String: dc.fixed.of(String.length(U32.show(n)), w, U32.show(n))

# :80  helpers.data64 -- `(data >> 32, data & 0xFFFFFFFF)`, helpers.py:81.

def da.data64(hi: U32, lo: U32) -> List<&2, U32>: [hi, lo]

def da.first(xs: List<&2, U32>) -> U32:
  match xs:
    case Nil{}: 0
    case h <> t: h

# `data64` returns a TWO-TUPLE (helpers.py:80), so first and last ARE the two
def da.last.of(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{v}: v
    case None{}: 0

def da.last(xs: List<&2, U32>) -> U32: da.last.of(List.last(&2, U32, xs))

def da.data64_str(+hi: U32, +lo: U32) -> String:
  String.concat([hx.u32_8(da.first(da.data64(hi, lo))), "_", hx.u32_8(da.last(da.data64(hi, lo)))])

def da.line(+n: U32, instr_hi: U32, instr_lo: U32) -> String:
  String.concat([dc.fixed(4, n), " [", hx.u32_8(instr_hi), "_", hx.u32_8(instr_lo), "] "])


def da.opts(gpu_id: U32) -> List<&2, U32>: [gpu_id, 1, 0, 1]

def da.opt_count() -> U32: 4

def da.opts_str2(rest: List<&2, U32>, +hd: String) -> List<&2, String>:
  match rest:
    case Nil{}: [hd]
    case h <> t: List.append(&2, String, [hd], da.opts_str2(t, dc.unpadded(h)))

def da.opts_sp(+gpu_id: U32) -> List<&2, String>: da.opts_str2(da.opts(gpu_id), dc.unpadded(gpu_id))

def da.opts_str(gpu_id: U32) -> String: String.join(da.opts_sp(gpu_id), ",")


def w.is48(+arch: String) -> Bool:
  Bool.or(Bool.or(String.eq(arch, "sm_86"), String.eq(arch, "sm_87")),
    Bool.or(String.eq(arch, "sm_89"), String.eq(arch, "sm_120")))

def w.warps(+arch: String) -> U32: Bool.to_u32(w.is48(arch))

def w.n48() -> U32: 4

def w.warps_raw(+arch: String) -> U32: Bool.pick(U32, w.is48(arch), 48, 64)

def w.set() -> List<&2, String>: ["sm_86", "sm_87", "sm_89", "sm_120"]


def a3.drop3(+arch: String) -> String:
  String.drop(arch, 3n)

def de.b64_chars(+encoded: String) -> U32: U32.from_nat(String.length(encoded))

def de.at(+encoded: String, +from_end: U32) -> String:
  String.take(String.drop(encoded, U32.to_nat(U32.sub(de.b64_chars(encoded), from_end))), 1n)

def de.b64_pad1(encoded: String) -> Bool: String.eq(de.at(encoded, 1), "=")

def de.b64_pad2(encoded: String) -> Bool: String.eq(de.at(encoded, 2), "=")

def de.b64_pad(+encoded: String) -> U32:
  Bool.pick(U32, de.b64_pad2(encoded), 2, Bool.pick(U32, de.b64_pad1(encoded), 1, 0))

def de.b64_bytes.of(+n: U32, +pad: U32) -> U32: U32.sub(U32.mul(U32.div(n, 4), 3), pad)

def de.b64_bytes(+encoded: String) -> U32: de.b64_bytes.of(de.b64_chars(encoded), de.b64_pad(encoded))

def de.n(+o: U32) -> U32: o

def ra.size(+o: U32) -> U32: de.n(o)
def a3.read.go(cs: List<&2, Char>, acc: Nat) -> Nat:
  match cs:
    case Nil{}: acc
    case h <> t: a3.read.go(t, Nat.add(Nat.mul(acc, 10n), U32.to_nat(U32.sub(Char.to_u32(h), 48))))

def a3.read.of(cs: List<&2, Char>) -> Nat: a3.read.go(cs, 0n)

def a3.read(s: String) -> Nat: a3.read.of(String.to_list(s))

def a3.n(+arch: String) -> U32: U32.from_nat(a3.read(a3.drop3(arch)))

def nak.sm(+arch: String) -> U32: a3.n(arch)
def nak.warps(+arch: String) -> U32: Bool.pick(U32, w.is48(arch), 48, 64)

def nak.key(+arch: String) -> String: String.concat(["compile_nak_", arch])

def nak.dev_str(+arch: String) -> String:
  String.concat([dc.unpadded(nak.sm(arch)), ",", dc.unpadded(nak.warps(arch))])


def nv.dir(tmp: String) -> String: tmp

def nv.path(tmp: String, +digest: String) -> String:
  String.concat([tmp, "/tinynak_", digest])

def nv.cmd(tmp: String, digest: String, +arch: String) -> List<&2, String>:
  ["nvdisasm", "-b", String.concat(["SM", a3.drop3(arch)]), nv.path(tmp, digest)]

def nv.cmd_str(tmp: String, digest: String, +arch: String) -> String:
  String.join(nv.cmd(tmp, digest, arch), " ")

# :80 the failure message, verbatim
def nv.fail(+e: String) -> String:
  String.concat(["Failed to generate SASS ", e, " Make sure your PATH contains nvdisasm binary of compatible version."])

# :51  cpu_objdump's command. helpers.py:533 writes `kernel.o` into a

def dso.tool() -> String: "objdump"

def dso.file() -> String: "kernel.o"

def dso.cmd(+tmp: String) -> List<&2, String>: [dso.tool(), "-d", String.concat([tmp, "/", dso.file()])]

def dso.cmd_str(+tmp: String) -> String: String.join(dso.cmd(tmp), " ")


def ir3.head.of(xs: List<&2, String>) -> String:
  match xs:
    case Nil{}: ""
    case h <> t: h

def ir3.arch_ok(+arch: String) -> Bool: String.eq(ir3.head.of(String.split(arch, ',')), "a630")

def ir3.gpu_id() -> U32: 630
def ir3.chip_id() -> U32: 100859905     # 0x6030001

def ir3.disable_cache(on: Bool) -> U32: Bool.to_u32(on)

def ir3.key(+arch: String) -> String: String.concat(["compile_ir3_", arch])

def ir3.variant_count() -> U32: 1

def ir3.variant_field_count() -> U32: 3

def ir3.num_uavs(ssbos: U32, images: U32) -> U32: U32.add(ssbos, images)

def ir3.ret_parts(+variant: U32, +const_state: U32, +count: U32, +info_size: U32) -> List<&2, U32>:
  [variant, const_state, U32.mul(count, 4), info_size]

def ir3.ret_len(variant: U32, const_state: U32, count: U32, info_size: U32) -> U32:
  U32.from_nat(List.length(&2, U32, ir3.ret_parts(variant, const_state, count, info_size)))

def ir3.ret_total(+variant: U32, +const_state: U32, +count: U32, +info_size: U32) -> U32:
  U32.add(U32.add(U32.add(variant, const_state), U32.mul(count, 4)), info_size)

# `ir3.ret_parts_str` DERIVES from `ir3.ret_parts`. The first version spelled the
def ir3.ret_parts_str.of(xs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: ir3.ret_parts_str.of(t, List.append(&2, String, acc, [dc.unpadded(h)]))

def ir3.ret_parts_str(+variant: U32, +const_state: U32, +count: U32, +info_size: U32) -> String:
  String.join(ir3.ret_parts_str.of(ir3.ret_parts(variant, const_state, count, info_size), []), ",")


def ul.head(variant: U32, const_state: U32) -> U32: U32.add(variant, const_state)

def ul.imm(variant: U32, const_state: U32, +count: U32) -> U32: U32.mul(count, 4)

def ul.total(+variant: U32, +const_state: U32, +count: U32, +info_size: U32) -> U32:
  U32.add(ul.head(variant, const_state), U32.add(U32.mul(count, 4), info_size))

def ul.asm_len(+variant: U32, +const_state: U32, +count: U32, +info_size: U32) -> U32:
  U32.sub(ul.total(variant, const_state, count, info_size), ul.head(variant, const_state))

def ul.split_point(+variant: U32, +const_state: U32, +count: U32) -> U32:
  U32.add(ul.head(variant, const_state), U32.mul(count, 4))


def lvp.archs(+arch: String) -> List<&2, String>: String.split(arch, ',')

def lvp.arch_n(+arch: String) -> U32: U32.from_nat(List.length(&2, String, lvp.archs(arch)))

def lvp.cache_key() -> String: "compile_lvp"

# :27-28 `struct_lp_type(floating=True, sign=True, width=32, length=4)`
def lpt.floating(on: Bool) -> U32: Bool.to_u32(on)
def lpt.sign(on: Bool) -> U32: Bool.to_u32(on)
def lpt.width() -> U32: 32
def lpt.length() -> U32: 4
def lpt.res() -> U32: 0               # LP_JIT_RES_CONSTANTS
def lpt.str() -> String: "1,1,32,4"


def PAD2() -> String: "QUFBQQ=="
def PAD1() -> String: "QUFBQQE="
def PAD0() -> String: "QUFBQUFB"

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

