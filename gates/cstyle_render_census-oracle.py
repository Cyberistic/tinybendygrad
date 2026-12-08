#!/usr/bin/env python3
"""cstyle_render_census-oracle.py -- CPython's RENDERED STRINGS for the cstyle census.

    .venv/bin/python gates/cstyle_render_census-oracle.py

A THIRD KIND OF INSTRUMENT. `gates/*_graph_census-*.py` compare OP SEQUENCES (a graph) and
`gates/fold_graph_census-gate.py` compares VALUES (a dtype, a shape, a pair of bounds). A
RENDERER produces NEITHER: it produces a STRING. So this lane builds the SAME UOp the Bend
lane builds and asks the REAL CPython renderer -- `renderer._render_dtype`, `render_type`,
`render_ptr`, `render_access`, `render_cast`, `render_index`, `render_buffer`, `render_dtype`
(LEGACY), `_wmma_name` -- to render it. It never reimplements the renderer: an oracle that
reimplements the thing it checks agrees with itself.

THE POPULATION IS DISCOVERED, NOT LISTED. `gates/cstyle_render_census.bend`'s header states the
rule; the short form is: a name is a ROW iff `tinygrad/renderer/cstyle.py` defines a method or
function of that name (leading underscores stripped) AND the port's def emits a String (or a
value) from a UOp. The header used to say EIGHT names survive and that
`render_vector_prefix` has "no port def" -- AND **THAT WAS FALSE**:
`tinybendygrad/renderer/cstyle.bend:3089` DEFINES IT. So the `aligned(...)` NUMBER had NO ROW
ANYWHERE and the port's `ku_align` was wrong (a constant `4` off-CPU where upstream answers
`2**int(math.log2(dt.itemsize * count))`, and `4` for a `bool` vector where upstream answers
`1`). THIRTEEN names survive now, and the `rvp_*` ROWS ARE THE MISSING ONES. The ones this lane
DRIVES are:

    render_dtype    <- `_render_dtype` (the workhorse) AND the LEGACY `render_dtype`
    render_type render_ptr render_access render_cast render_index render_buffer
    wmma_name       <- `_wmma_name`
    render_vector_prefix

`render_kernel`, `render` and `uops_to_dtypes` ARE ported but their PORT-SIDE SHAPES NEED THE
FOLD (the `TODO(p3)` walls), so they are reached THROUGH the functions above rather than driven
directly, and `render_defines` (`_render_defines`) IS reached through `render_vector_prefix`.
The renderer's DISPATCH and OPTION TABLES (`code_for_op`, `code_for_workitem`,
`type_map`, `kernel_typedef`, ...) are CPython CLASS ATTRIBUTES, not methods, so they are not
names in the population -- the census reaches them THROUGH the functions above and, for the ones
no ported function reads, drives the port's own table def directly. Those rows are marked `opt_`
and `cfo_`/`cfw_` below.

WHAT THE FIXTURE VARIES, and why all four are load-bearing (the file's `_render_dtype` reads
all four): the DEVICE (six type_maps, six prefix sets), the DTYPE (eighteen names, four of them
UNMAPPED on some devices), the ADDRSPACE/SIZE (the `*`, the local/global prefix, the `sz>1`
suffix), and the OP/ARG (the ALU dispatch and the index arms).

THE VENDORED `tinygrad/` HAS DRIFTED PAST THE PIN THE PORT TARGETS (`ad117c928^`), AND ON THE SIX
`rdx_` ROWS THE PORT IS RIGHT AND HEAD IS WRONG. One measured consequence, and it is the reason
those six are declared rather than fixed:

  * HEAD `_render_dtype` uses `self.type_map[dtype]` (measured, `tinygrad/renderer/cstyle.py:190-191`)
    and RAISES KeyError for an unmapped dtype; the port prints the dtype's own name (`tm_get`'s
    default), which is the PIN's `.get(dtype, dtype.name)` (measured,
    `git show 'ad117c928^:tinygrad/renderer/cstyle.py'` lines 189-190). `AGENTS.md`:
    `ad117c928^` IS the pin and `ad117c928` is THIS PROJECT's own re-vendor, so a difference here
    is the port matching its target and the working tree moving off it. Every `rdx_` row is a
    declared divergence and `gates/cstyle_render_census-gate.py` pins each one. NOT A DEFECT.
  * `_wmma_name` no longer `.replace(" ", "_")` at HEAD either; the port still does. It is a NO-OP
    at HEAD because `DType.name` moved to the rust spellings (`i8`, not `signed char`), which the
    `wn_` rows confirm rather than assume.

THE NINE OTHER REFUSALS ARE THE PORT'S, NOT THE TREE'S: `code_for_op[op]` and
`code_for_workitem[k]` are dictionary misses on the classes BELOW, measured to be exactly that --
`cfo_0_fdiv` args `(Ops.FDIV,)`, `cfo_1_{exp2,sin,log2,reciprocal}` args `(Ops.EXP2,)` and
friends, `cfw_{0,1}_{g,l}` args `('g',)` / `('l',)` on a dict that is `{}` for both the base and
Clang. The port answers `UNHANDLED(...)` for all nine, because Bend is total.

AND THE TWO DEFECTS THE CENSUS FOUND, both in the PORT and both fixed. `render_index`'s non-ALU
branch at the pin was `f"({self[buf]}+{strip_parens(self[idx]) if idx.arg == Ops.ADD else self[idx]})"`,
and `tinygrad/renderer/cstyle.py:179` at HEAD is `f"({self[buf]}+{self[idx]})"` with the strip
gone: stripping `cfo_bin`'s `(a+b)` turns `(buf1+(a+b))` into `(buf1+a+b)`, i.e. `(buf1+a)+b`,
a different float sum. And `code_for_op[Ops.NEG]` at HEAD is `f"(-{x})"` where the pin had
`f"-{x}"`: without the parens a negation under a subtraction concatenates into `a--b`. The
oracle drives BOTH, unchanged -- `cfo_0_neg` and the six `ri_add_*`/`ri_lit_*` rows -- because
they are CPython's own answers and not reimplementations.

Run with the repo's venv so the import is the working tree's tinygrad:

    .venv/bin/python gates/cstyle_render_census-oracle.py
"""
from tinygrad.dtype import dtypes, AddrSpace
from tinygrad.renderer.cstyle import (CStyleLanguage, ClangRenderer, OpenCLRenderer,
                                      MetalRenderer, CUDARenderer, HIPRenderer, _wmma_name)
from tinygrad.helpers import Target
from tinygrad.uop.ops import UOp, Ops, ParamArg

OUT = []
def row(name, value):
    OUT.append(f"{name}={value}")

# ---- the fixture tables ----------------------------------------------------
# 18 dtypes, indexed so the two lanes agree on an integer key. 0..13 are the fourteen in
# CStyleLanguage.type_map (mapped on EVERY device); 14..17 are the fp8 group, which is mapped
# on some devices and NOT on others -- the `rdx_` rows.
DTS = [dtypes.void, dtypes.bool, dtypes.int8, dtypes.uint8, dtypes.int16, dtypes.uint16,
       dtypes.int32, dtypes.uint32, dtypes.int64, dtypes.uint64, dtypes.half, dtypes.bfloat16,
       dtypes.float, dtypes.double, dtypes.fp8e4m3, dtypes.fp8e5m2, dtypes.fp8e4m3fnuz,
       dtypes.fp8e5m2fnuz]
# THE `render_vector_prefix` FIXTURE, IN THE SAME ORDER AS THE DRIVER's
# `gates/cstyle_render_census.bend`'s `rvp_fixtures()`. THE TWO LISTS MUST
# AGREE ROW FOR ROW AND THE ORDER IS THE CLAIM: the gate's diff is
# POSITIONAL, so a row that MOVED is a disagreement, not a rename.
#
# THE `dti` VALUES ARE INDICES INTO `DTS` ABOVE: 1 = bool, 2 = int8,
# 3 = uint8, 6 = int32, 10 = half, 12 = float, 13 = double. THE COUNTS ARE
# 2, 3, 4, 5, 6, 8 AND 16, AND 3, 5 AND 6 ARE CHOSEN BECAUSE THEIR PRODUCTS
# WITH THE ITEMSIZE ARE NOT POWERS OF TWO.
RVP_FIXTURES = [(1, 2), (1, 4), (1, 16), (2, 3), (2, 5), (2, 6), (2, 8), (2, 16),
                (3, 3), (3, 5), (3, 6), (6, 2), (6, 3), (6, 4), (6, 5), (6, 6), (6, 8),
                (10, 2), (10, 3), (10, 8), (12, 2), (12, 3), (12, 4), (12, 5), (12, 6),
                (12, 8), (12, 16), (13, 2), (13, 3), (13, 4), (13, 6), (13, 8)]
DEVS = [CStyleLanguage, ClangRenderer, OpenCLRenderer, MetalRenderer, CUDARenderer, HIPRenderer]
R = [object.__new__(c) for c in DEVS]          # the methods under test read only class attrs + self.r
for x in R: x.r = {}


def safe(fn):
    """`fn()`, or `REFUSE:<ExceptionClassName>`. A REFUSAL IS AN ANSWER.

    `safe` was returning the bare class name (`KeyError`), which is a value column
    reading as a value: nothing in the column said that CPython produced no string at
    all. `wgsl_render_census-oracle.py:222` spells it `REFUSE:` and `amd_dsl_census-oracle.py`
    does the same, so this lane adopts the tree's marker rather than a fourth spelling of
    one fact.

    The class NAME is still the content and it is CPython's own: measured, the nine
    refusals are `code_for_op[x.op]` and `code_for_workitem[k]` dictionary misses and
    nothing else -- `cfo_0_fdiv` args `(Ops.FDIV,)`, `cfo_1_*` args `(Ops.EXP2,)` and
    friends, `cfw_{0,1}_{g,l}` args `('g',)` / `('l',)`.
    """
    try:
        return fn()
    except Exception as e:
        return f"REFUSE:{type(e).__name__}"


# `_render_dtype(dtype, sz, addrspace, mutable, override_ptr, shape)`. The port's seventh
# argument is `is_image_shape(shape)` already computed, so `img` maps to a real image shape.
def rd(dev, dti, sz, addr, mut, ovr, img):
    shape = (2, 3, 4) if img else None
    return safe(lambda: R[dev]._render_dtype(DTS[dti], sz, addr, mut, ovr, shape))


# ---- opt_ -- the OPTION TABLES (CPython class attributes) ------------------
# 15 keys, one row per device. `kernel_typedef` is `str.format(launch_bounds=..)`; `float4` is
# `str|None` and the base's None prints as "None" where the port prints "" (declared divergence).
OPT_KEYS = ("ktypedef", "bufpre", "bufsuf", "smempre", "smemalign", "varpre", "varsuf",
            "barrier", "float4", "f4open", "f4close", "gep", "inf", "nan", "smemcast")


def opt(dev, key):
    r = R[dev]
    if key == "ktypedef": return r.kernel_typedef.format(launch_bounds=4)
    if key == "bufpre": return r.buffer_prefix
    if key == "bufsuf": return r.buffer_suffix
    if key == "smempre": return r.smem_prefix
    if key == "smemalign": return r.smem_align
    if key == "varpre": return r.var_prefix
    if key == "varsuf": return r.var_suffix
    if key == "barrier": return r.barrier
    if key == "float4": return str(r.float4)
    if key == "f4open": return r.float4_style[0]
    if key == "f4close": return r.float4_style[1]
    if key == "gep": return str(r.gep_arr_threshold)
    if key == "inf": return r.infinity
    if key == "nan": return r.nan
    if key == "smemcast": return "1" if r.smem_prefix_for_cast else "0"
    raise KeyError(key)


# ---- code_for_op / code_for_workitem -- the DISPATCH TABLES ----------------
# (op, arity). Unary / binary / ternary, exactly the three shapes `code_for_op` stores.
#
# AND THREE OP NAMES HERE WERE THE PRE-RENAME SPELLINGS AND DID NOT EXIST AT THE PIN
# `f5ac54685074`, SO THE ORACLE RAISED `AttributeError` AT IMPORT TIME AND THE GATE WAS
# `REFUSED`, NOT RED (rc=3, "the oracle failed rc=1").  UPSTREAM RENAMED THEM IN `1427aac3b`
# ("FLOORDIV/FLOORMOD -> DIV/MOD (#19047)", 2026-10-27): `Ops.RECIPROCAL` -> `Ops.RECIP`,
# `Ops.CMOD` -> `Ops.TRUNCMOD`, `Ops.CDIV` -> `Ops.TRUNCDIV`.  AND THE PIN's OWN
# `tinygrad/uop/__init__.py:57` READS `SQRT = auto(); RECIP = auto(); NEG = auto(); TRUNC =
# auto()`, AND THE PORT's OWN `Op` ENUM USES THE SAME NEW NAMES (`OpsRECIP`,
# `OpsTRUNCMOD`, `OpsTRUNCDIV`), SO THE ROWS ARE UNCHANGED BY THE REPOINT.
OPS = [("sqrt", Ops.SQRT, 1), ("reciprocal", Ops.RECIP, 1), ("neg", Ops.NEG, 1),
       ("exp2", Ops.EXP2, 1), ("log2", Ops.LOG2, 1), ("sin", Ops.SIN, 1), ("trunc", Ops.TRUNC, 1),
       ("and", Ops.AND, 2), ("xor", Ops.XOR, 2), ("or", Ops.OR, 2), ("add", Ops.ADD, 2),
       ("sub", Ops.SUB, 2), ("mul", Ops.MUL, 2), ("cmod", Ops.TRUNCMOD, 2), ("cdiv", Ops.TRUNCDIV, 2),
       ("cmpne", Ops.CMPNE, 2), ("shr", Ops.SHR, 2), ("shl", Ops.SHL, 2), ("cmplt", Ops.CMPLT, 2),
       ("where", Ops.WHERE, 3), ("cmpeq", Ops.CMPEQ, 2), ("fdiv", Ops.FDIV, 2)]
ARITY = {n: a for n, _, a in OPS}
OPOBJ = {n: o for n, o, _ in OPS}
XS = ["a", "b", "c"]


def cfo(dev, opname, dtype):
    n = ARITY[opname]
    return safe(lambda: R[dev].code_for_op[OPOBJ[opname]](*XS[:n], dtype))


# ---- render_index / render_buffer / render_ptr / ... UOp fixtures ----------
# The port's `render_index` reads a real arena; this lane builds the equivalent real UOp and
# asks the real method. `r.r` is CPython's `self[key]` map, which the port takes as the
# `bname`/`iname` arguments.
def build():
    fx = {}
    # a scalar ALU alloc (render_type/render_ptr/render_access/render_cast)
    a = UOp.alloc((), dtypes.float, slot=0, addrspace=AddrSpace.ALU)
    R[0].r = {a: "alu0"}
    fx["scalar"] = (a, "alu0")
    # a vector ALU alloc: max_numel 4, so render_ptr's `>1` arm and render_type's `float4`
    v = UOp.alloc((4,), dtypes.float, slot=0, addrspace=AddrSpace.ALU)
    fx["vec"] = (v, "alu0")
    # a REG INDEX: render_type's `op is INDEX and addrspace is REG` -> override_ptr
    rb = UOp.alloc((4,), dtypes.float, slot=1, addrspace=AddrSpace.REG)
    ri = UOp(Ops.INDEX, src=(rb, UOp(Ops.CONST, arg=0)))
    fx["idx_reg"] = (ri, "bidx0")
    # a CAST whose src[0] dtype differs: render_ptr's `d != src[0].dtype` arm
    cast = UOp(Ops.CAST, src=(UOp(Ops.CONST, arg=3),), arg=dtypes.float)
    fx["cast"] = (cast, "cast0")
    # render_buffer: a LOCAL buffer. THE SIZE LIVES IN `src[0]`, not in the arg: upstream
    # 72f98ffe0 ("move size from ParamArg to src (#18624)") DELETED the `size` FIELD and
    # moved it to `src`, so `ParamArg(size=4)` is a `TypeError` and the 3rd POSITIONAL is
    # now `vmin_vmax`. `UOp._buffer(size, dtype, slot, addrspace=)` is the SIBLING SPELLING
    # (`oracles/fold-probe1.py:8`, `oracles/mm-survey.py:58`) and it is the UPSTREAM one:
    # `ops.py:828-830`. `render_buffer` reads `x.max_numel()`, which reads `src[0]`, so this
    # is not a cosmetic port -- `rb_local_*` moves if the size is lost or defaulted.
    buf = UOp._buffer(4, dtypes.float, 0, addrspace=AddrSpace.LOCAL)
    fx["buffer"] = (buf, "buf0")
    # render_index arms
    ab4 = UOp.alloc((4,), dtypes.float, slot=2, addrspace=AddrSpace.ALU)
    ab8 = UOp.alloc((8,), dtypes.float, slot=3, addrspace=AddrSpace.ALU)
    gb = UOp.alloc((4,), dtypes.float, slot=4, addrspace=AddrSpace.GLOBAL)
    laneidx = UOp(Ops.CONST, arg=7)
    castc = UOp(Ops.CAST, src=(UOp(Ops.CONST, arg=0),), arg=dtypes.int32)
    redadd = UOp(Ops.REDUCE, src=(UOp(Ops.CONST, arg=1),), arg=(Ops.ADD, 0))
    # The BARE-op arg: `UOp(Ops.PYLITERAL, arg=Ops.ADD)` at `upat.py:26` passes the enum, and
    # `(Ops.ADD, 0) == Ops.ADD` is False for the paired form above. MEASURED: this node's
    # `.arg == Ops.ADD` is True and the paired one's is False. BOTH render `(buf1+(a+b))` --
    # the fixed `render_index` does not read the arg, and the two fixtures would separate a
    # renderer that did.
    litadd = UOp(Ops.REDUCE, src=(UOp(Ops.CONST, arg=1),), arg=Ops.ADD)
    fx["lane"] = (UOp(Ops.INDEX, src=(ab4, laneidx)), ab4, laneidx, "bidx1")
    fx["array"] = (UOp(Ops.INDEX, src=(ab8, castc)), ab8, castc, "bidx2")
    fx["swizzle"] = (UOp(Ops.INDEX, src=(ab4, castc)), ab4, castc, "bidx3")
    fx["add"] = (UOp(Ops.INDEX, src=(gb, redadd)), gb, redadd, "bidx4")
    fx["plain"] = (UOp(Ops.INDEX, src=(gb, laneidx)), gb, laneidx, "bidx5")
    fx["lit"] = (UOp(Ops.INDEX, src=(gb, litadd)), gb, litadd, "bidx6")
    fx["_r"] = {ab4: "alu1", ab8: "alu2", gb: "buf1", laneidx: "alu3", castc: "cast1",
                redadd: "(a+b)", litadd: "(a+b)"}
    return fx


FX = build()
R[0].r = FX["_r"]
# device 1 has gep_arr_threshold 0 and device 4 has 8: the array/swizzle split moves.
R[1].r = FX["_r"]
R[4].r = FX["_r"]


def wmma(dims, dti_in, dti_out):
    a = UOp(Ops.CONST, arg=1)
    b = UOp(Ops.CONST, arg=1)
    out = UOp(Ops.CAST, src=(UOp(Ops.CONST, arg=2.0),), arg=DTS[dti_out])
    return _wmma_name(UOp(Ops.WMMA, src=(a, b, out), arg=(dims, DTS[dti_in])))


# ---- the row sequence, IN THE PORT'S OWN ORDER -----------------------------
def main():
    # opt_ -- 15 x 6
    for key in OPT_KEYS:
        for dev in range(6):
            row(f"opt_{key}_{dev}", opt(dev, key))
    # rd_ scalar -- 6 x 14
    for dev in range(6):
        for dti in range(14):
            row(f"rd_{dev}_{dti}", rd(dev, dti, 1, AddrSpace.ALU, True, False, False))
    # rdv_ vector -- 6 x 3 (the sz>1 suffix)
    for dev in range(6):
        for dti in (2, 12, 13):
            row(f"rdv_{dev}_{dti}", rd(dev, dti, 4, AddrSpace.ALU, True, False, False))
    # the address-space / pointer / image arms, dtype f32 (12)
    for dev in range(6):
        row(f"rdl_{dev}", rd(dev, 12, 1, AddrSpace.LOCAL, True, False, False))
    for dev in range(6):
        row(f"rdg_{dev}", rd(dev, 12, 1, AddrSpace.GLOBAL, True, False, False))
    for dev in range(6):
        row(f"rdo_{dev}", rd(dev, 12, 1, AddrSpace.REG, True, True, False))
    for dev in range(6):
        row(f"rdir_{dev}", rd(dev, 12, 1, AddrSpace.ALU, False, False, True))
    for dev in range(6):
        row(f"rdiw_{dev}", rd(dev, 12, 1, AddrSpace.ALU, True, False, True))
    # rdx_ -- the UNMAPPED dtypes, the declared KeyError divergences
    for dev in (0, 4, 5):
        for dti in (14, 15, 16, 17):
            row(f"rdx_{dev}_{dti}", rd(dev, dti, 1, AddrSpace.ALU, True, False, False))
    # legacy render_dtype -- 6 x 2
    for dev in range(6):
        for dti in (2, 12):
            row(f"rdl2_{dev}_{dti}", safe(lambda: R[dev].render_dtype(DTS[dti])))
    # render_buffer -- 6 x 3 address spaces
    for dev in range(6):
        for tag, addr in (("alu", AddrSpace.ALU), ("local", AddrSpace.LOCAL),
                          ("global", AddrSpace.GLOBAL)):
            b = UOp._buffer(4, dtypes.float, 0, addrspace=addr)
            R[dev].r = {b: "buf0"}
            row(f"rb_{dev}_{tag}", safe(lambda: R[dev].render_buffer(b)))
    R[0].r = FX["_r"]
    # the pointer / cast vocabulary
    a, an = FX["scalar"]
    R[0].r = {a: an}
    row("rt_scalar", safe(lambda: R[0].render_type(a)))
    row("rp_scalar", safe(lambda: R[0].render_ptr(a)))
    row("ra_scalar", safe(lambda: R[0].render_access(a)))
    row("rc_scalar", safe(lambda: R[0].render_cast(a, an)))
    v, vn = FX["vec"]
    R[0].r = {v: vn}
    row("rt_vec", safe(lambda: R[0].render_type(v)))
    row("rp_vec", safe(lambda: R[0].render_ptr(v)))
    row("ra_vec", safe(lambda: R[0].render_access(v)))
    i, inn = FX["idx_reg"]
    R[0].r = {i: inn, i.src[0]: "alu1"}
    row("rt_idx_reg", safe(lambda: R[0].render_type(i)))
    c, cn = FX["cast"]
    R[0].r = {c: cn}
    row("rp_cast", safe(lambda: R[0].render_ptr(c)))
    row("ra_cast", safe(lambda: R[0].render_access(c)))
    # render_index arms
    for dev in (0, 1, 4):
        R[dev].r = FX["_r"]
        for tag in ("lane", "array", "swizzle", "add", "plain", "lit"):
            x, buf, idx, xn = FX[tag]
            row(f"ri_{tag}_{dev}", safe(lambda: R[dev].render_index(x, buf, idx)))
    # wmma_name
    row("wn_a", wmma((16, 16, 16), 2, 12))
    row("wn_b", wmma((16, 8, 32), 10, 10))
    row("wn_c", wmma((16, 16, 128), 14, 12))
    # rvp_ -- render_vector_prefix, THE ALIGNMENT.
    #
    # `ClangRenderer.render_vector_prefix` (cstyle.py:310-313) is THE REAL
    # METHOD, NOT A REIMPLEMENTATION: it reads `dt.itemsize`, `dtypes.is_bool`,
    # `self.target.device` and `self._render_dtype`/`self.render_dtype`, so
    # asking it is asking upstream. CUDA (:455) and HIP (:554) OVERRIDE the
    # method with a DIFFERENT body (a `struct __align__(...)` and a typedef
    # with NO alignment attribute), and the PORT's `render_vector_prefix` emits
    # the CLANG form for every device tag -- so the oracle is the CLANG
    # renderer and the port's device tag is 1.
    #
    # THE FIXTURE VARIES ALL THREE ARMS OF UPSTREAM's ONE-LINE FORM:
    #     alignment = dt.itemsize if self.target.device == "CPU" else
    #                  (2**int(math.log2(dt.itemsize * count)) if not dtypes.is_bool(dt) else 1)
    # THE CPU FLAG (the `target.device` half), THE `is_bool` TEST (the `bool`
    # rows), AND THE PRODUCT `dt.itemsize * count` (the counts 3, 5 and 6,
    # whose products are 12, 20 and 24 -- NOT powers of two, so a `log2`
    # WITHOUT A FLOOR answers 16, 32 and 32 where upstream answers 8, 16
    # and 16).
    #
    # `R[1].target` IS SET PER ROW, NOT ONCE: `self.target.device` is read
    # INSIDE the method, so a single `target` would make every row one arm.
    # THE `Target` OBJECT IS UPSTREAM's OWN (`tinygrad/helpers.py`), and
    # `Target(device="CPU")` IS HOW UPSTREAM SPELLS THE CPU DEVICE.
    for cpu in (False, True):
        R[1].target = Target(device="CPU" if cpu else "X")
        for dti, count in RVP_FIXTURES:
            row(f"rvp_{'cpu' if cpu else 'gpu'}_{dti}_{count}",
                safe(lambda: R[1].render_vector_prefix(DTS[dti], count)))
    # cfo_ -- the ALU dispatch table
    for n, _, _ in OPS:
        row(f"cfo_0_{n}", cfo(0, n, dtypes.float))
    for n in ("sqrt", "trunc", "fdiv", "exp2", "sin", "log2", "reciprocal"):
        row(f"cfo_1_{n}", cfo(1, n, dtypes.float))
    row("cfo_3_sin", cfo(3, "sin", dtypes.float))
    for n in ("trunc", "sin", "log2", "exp2", "sqrt", "reciprocal"):
        row(f"cfo_4_{n}", cfo(4, n, dtypes.float))
    for n in ("trunc", "sin", "log2", "exp2", "sqrt"):
        row(f"cfo_5_{n}", cfo(5, n, dtypes.float))
    for dev in (1, 2, 3, 4, 5):
        row(f"cfo_{dev}_add", cfo(dev, "add", dtypes.float))
    for n in ("trunc", "sin", "log2", "exp2", "sqrt", "reciprocal"):
        row(f"cfoh_4_{n}", cfo(4, n, dtypes.half))
    for n in ("sqrt", "trunc"):
        row(f"cfof_1_{n}", cfo(1, n, dtypes.double))
    # cfw_ -- the workitem dispatch table
    for dev in range(6):
        for k in ("g", "l"):
            row(f"cfw_{dev}_{k}", safe(lambda: R[dev].code_for_workitem[k]("1")))
    print("\n".join(OUT))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
