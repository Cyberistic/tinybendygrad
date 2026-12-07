import Base
import ../helpers.bend as H
import ./ops_cl.bend as CL
import ./ops_cuda.bend as CU

# tinybendygrad/runtime/ops_hip.bend -- port of tinygrad/runtime/ops_hip.py.
#
# (the shared trace) and `ops_cuda.bend` as `CU.`, and imports neither of them
# back: bend has NO IMPORT CYCLE (MEASURED).
#
# why this file holds the cross-vendor gate, and that is a measurement and not a
# preference. `t_cross` is 22 rows that read all three vendors. A reader of
# three files must live in a file that can import all three, and the only such
# file in an acyclic three-file graph is the LAST one -- so `t_cross` and the
# three-vendor columns of `t_vend`/`t_check`/`t_err` live here. A reader asking
# "what does HIP call that CUDA spells differently" finds the whole answer in
# one file instead of three.
#
# PART 3 -- HIP. `ops_hip.py`, all 71 lines.
#
# THE MOST DIFFERENT OF THE THREE and the smallest. Where CL sets one kernel
# argument at a time by pointer and CUDA packs a blob, HIP packs a C STRUCT: hp:39
# builds `c_args` ONCE from `init_c_struct_t` and then assigns `c_args.f{i}` and
# `c_args.v{i}` on every call. The struct's field NAMES and OFFSETS are therefore
# the portable content, and they are what `Arg.off` carries -- `0` for CL,
# `i*8` for HIP, and the `round_up` walk for CUDA.
def hp_offset_sum(buf: U32, offset: U32) -> U32: U32.add(buf, offset)

# hp:57 `ret.value * 1e-3` -- the ms->s divisor, and it is a THIRD scale: the three
# vendors do not agree on a unit, and `timing_ns_scale_bits` beside
# `timing_hp_scale_bits` is the row that says so. `timing.scale` beside it is
# cl:75's nanosecond divisor and lives in `ops_cl.bend`.
def timing.scale_hp() -> F32: 0.001

# hp:41 `[(f'f{i}', hip.hipDeviceptr_t, i*8) for i in range(len(args))] +
# [(f'v{i}', getattr(ctypes, f"c_int{dt.bitsize}"), o) for i,(o,dt) in
# enumerate(TinyELF.iter_sig(self.signature[len(args):], len(args)*8))]`
#
# -- so the BUFFER fields are `f0` at 0, `f1` at 8, `f2` at 16 ... and the VALUE
# fields start at `len(args)*8` and are aligned by `round_up(offset,
# dt.itemsize)`. The 8 is `sizeof(hipDeviceptr_t)`.
def HP_PTR_SZ() -> U32: 8

# hp:42 `init_c_struct_t(fields[-1][2] + ctypes.sizeof(fields[-1][1]) if len(fields)
def hp.cargs_size(last_off: U32, last_sz: U32, n: U32) -> U32:
  Bool.pick(U32, U32.is_zero(n), 0, U32.add(last_off, last_sz))

# device.py:365 `TinyELF.iter_sig(signature, offset)`: `yield (offset :=
# round_up(offset, dt.itemsize)), dt; offset += dt.itemsize`. This is the walk
# hp:41 calls and it is the SAME walk `hcq2.layout_args` calls for CUDA -- so the
# two vendors agree on the alignment rule and differ only in what they do with it.
# It is not in any of the three files, so the local copy names device.py as owner.
def iter_sig.at(off: U32, isz: U32) -> U32: H.round_up_u32(off, isz)

def iter_sig.go(+iszs: List<&2, U32>, +off: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match iszs:
    case Nil{}: acc
    case z <> t:
      +a = iter_sig.at(off, z)
      iter_sig.go(t, U32.add(a, z), List.append(&2, U32, acc, [a]))

def iter_sig(+iszs: List<&2, U32>, off: U32) -> List<&2, U32>: iter_sig.go(iszs, off, Nil{})

# the ALIGNED offsets of the value fields, given the buffer count and the value
# itemsizes. `hp_offsets` is the row and it is the first place the three vendors
# visibly disagree on one signature.
def hp_val_offsets(nargs: U32, +iszs: List<&2, U32>) -> List<&2, U32>:
  iter_sig(iszs, U32.mul(nargs, HP_PTR_SZ()))

# hp:41's `f{i}` OFFSET is `i*8` with no alignment at all, so `hp_buf_offsets` is
# the other half and the two halves together are the struct.
def hp_buf_offsets.go(n: Nat, +i: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: hp_buf_offsets.go(m, U32.add(i, 1), List.append(&2, U32, acc, [U32.mul(i, HP_PTR_SZ())]))

def hp_buf_offsets(nargs: Nat) -> List<&2, U32>: hp_buf_offsets.go(nargs, 0, Nil{})

# hp:43-44 `self.vargs = (ctypes.c_void_p * 5)(1,
def HP_VARGS_WORDS() -> U32: 5
def HP_VARGS_FLAG() -> U32: 1
def HP_VARGS_KIND() -> U32: 2
def HP_VARGS_LAST() -> U32: 3

def hp.vargs_words(size: U32) -> List<&2, U32>:
  [HP_VARGS_FLAG(), 0, HP_VARGS_KIND(), size, HP_VARGS_LAST()]

# hp:42 the struct size, and the field table it comes from is `[f{i}] + [v{i}]`
# with the last field's offset and size.
def hp.last_at.go(+voffs: List<&2, U32>, at: U32) -> U32:
  match voffs:
    case Nil{}: at
    case o <> t: hp.last_at.go(t, o)

def hp.last_at(+voffs: List<&2, U32>) -> U32: hp.last_at.go(voffs, 0)

def hp.last_sz.go(+visz: List<&2, U32>, at: U32) -> U32:
  match visz:
    case Nil{}: at
    case z <> t: hp.last_sz.go(t, z)

def hp.last_sz(+visz: List<&2, U32>) -> U32: hp.last_sz.go(visz, 0)

# hp:42 -- the size is the LAST field's offset plus its size over `f{i}` fields THEN
# `v{i}` fields, so the last field is the last VALUE whenever there is one and is
# the last BUFFER otherwise, and a buffer field is 8 wide, so that arm is `nf*8`.
# `len(fields)` in the conditional is therefore `nv > 0`, not `nf`.
def hp.fields.at(nf: U32, nv: U32, +voffs: List<&2, U32>, +visz: List<&2, U32>) -> U32:
  +n = nv
  Bool.pick(U32, U32.is_zero(n), U32.mul(nf, HP_PTR_SZ()),
    hp.cargs_size(hp.last_at(voffs), hp.last_sz(visz), n))

def hp.fields(nf: Nat, +iszs: List<&2, U32>) -> U32:
  +nf = U32.from_nat(nf)
  hp.fields.at(nf, U32.from_nat(List.length(&2, U32, iszs)), hp_val_offsets(nf, iszs), iszs)

# `HIPDevice`, hp:12-24. THREE calls in `__init__` and one of them is the only
# unchecked call in the whole file.
# the HIP DEVICE, ops_hip.py:14-24. `didx` is hp:14's device id, `arch` hp:15's
# `gcnArchName` -- a STRING straight out of the driver, with NO derivation at all,
# unlike CL's `",".join(exts)` and CUDA's `f"sm_{a}{b}"` -- and `ev0`/`ev1` the two
# events hp:16 creates, `t` the trace.
type HpDev is Data:
  HpDev{didx: U32, arch: String, ev0: U32, ev1: U32, nevents: U32, t: CL.Tr}

def HpDev.t(d: HpDev) -> CL.Tr:
  match d:
    case HpDev{didx, arch, ev0, ev1, nevents, t}: t

# hp:20 `def count(self) -> int: return init_c_var(ctypes.c_int, lambda x:
# check(hip.hipGetDeviceCount(x))).value`
def hp.count(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_GET_DEVICE_COUNT(), "0", t)

# `HIPProgram`, hp:26-57. `__init__` is THREE calls and the FIRST is
# `hipSetDevice`, which CUDA also does per-entry-point and CL does NOT do at all.
# hp:29 `check(hip.hipSetDevice(self.dev.device_id))` -- in `__init__`.
def hp.prog_init.dev(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_SET_DEVICE(), "0", t)

# hp:30-31 `self.module = init_c_var(hip.hipModule_t, lambda x:
# check(hip.hipModuleLoadData(ctypes.byref(x), obj.lib)))` then
# `self.prg = init_c_var(hip.hipFunction_t, lambda x:
# check(hip.hipModuleGetFunction(ctypes.byref(x), self.module, obj.name.encode())))
def hp.prog_init.prg(libn: U32, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_PRG_FROM_BIN(), U32.show(libn), t)

def hp.prog_init.fn(name: String, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_KERNEL(), name, t)

# hp:33-35 `__del__` is `if hasattr(self, 'module'):
# check(hip.hipModuleUnload(self.module))` -- ONE call and ONE attribute, where
# CL's `__del__` is two calls and two attributes. `hp_prog_del_bare` is the row for
# the `hasattr` being False.
def hp.prog_del(have: Bool, +t: CL.Tr) -> CL.Tr:
  match have:
    case True{}: CL.Tr.emit(CL.OP_RELEASE_PRG(), "0", t)
    case False{}: t

# hp:49 `if wait: check(hip.hipEventRecord(self.dev.time_event_st, None))` and
# hp:54 the same for `time_event_en`. The `arg` is WHICH event, and it is the only
# way to tell the two apart -- the CL equivalent has two different profiling PARAMS
# for the same reason.
def hp.event_record(which: U32, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_TIME_START(), U32.show(which), t)

# hp:51 `check(hip.hipModuleLaunchKernel(self.prg, *global_size, *local_size, 0,
# None, None, self.vargs))` -- the `arg` is the VARGS STRUCT SIZE, which is the one
# traced number here that is a real byte count.
def hp.launch(cargs_size: U32, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_LAUNCH(), U32.show(cargs_size), t)

# hp:55-56 `check(hip.hipEventSynchronize(self.dev.time_event_en))` then
# `check(hip.hipEventElapsedTime(ctypes.byref(ret), self.dev.time_event_st,
# self.dev.time_event_en))`. TWO calls where CL has THREE, and the elapsed call's
# argument is the pair of EVENTS, not a profiling param.
def hp.event_sync(which: U32, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_WAIT_EVENT(), U32.show(which), t)

def hp.event_elapsed(st: U32, en: U32, +t: CL.Tr) -> CL.Tr:
  CL.Tr.emit(CL.OP_TIME_END(), String.concat([U32.show(st), ":", U32.show(en)]), t)

# hp:39-44 -- the ONCE-ONLY construction of `c_args` and `vargs`. It is guarded by
def hp.build.at(built: Bool, +t: CL.Tr) -> CL.Tr:
  match built:
    case True{}: t
    case False{}: t

def hp.record.at(+want: Bool, built: Bool, +t: CL.Tr) -> CL.Tr:
  match want:
    case False{}: hp.build.at(built, t)
    case True{}: hp.event_record(0, hp.build.at(built, t))

def hp.elapsed.at(+want: Bool, +t: CL.Tr) -> CL.Tr:
  match want:
    case False{}: t
    case True{}: hp.event_elapsed(0, 1, hp.event_sync(1, t))

# hipMemcpyKind. MEASURED out of `autogen/hip.py`'s enum: HostToDevice is 1 and
# DeviceToHost is 2, and the two are the ONLY argument HIP's `_copyin` and
# `_copyout` differ on -- the same struct, the same size, two calls.
def HIP_H2D() -> U32: 1
def HIP_D2H() -> U32: 2

# hp:67 / hp:70 -- the memcpy KIND, which is the only thing that differs between the
# two copies, and it is a two-entry table.
def hp.memcpy_kind(is_out: Bool) -> U32: Bool.pick(U32, is_out, HIP_D2H(), HIP_H2D())

# hp:57's `ret.value * 1e-3`. It is the HIP file's own timing factor and its
# sibling `timing.scale` is cl:75's nanosecond divisor in `ops_cl.bend`, so the
# row follows the factor: the row was in `ops_cl.bend`'s `t_print` before the
# PART 5 -- HIP. hp:9-71.

def HPDEV2() -> String: "HIP:2"

    # NO trailing print: see the note in `ops_cuda.bend`'s main.
# THE SPLIT, MEASURED. 96 of the pre-split file's 445 rows are here, all of them
# byte-identical to the pre-split snapshot: the HIP column of
# `t_vend`/`t_check`/`t_err`, `t_hpinit`, `t_hpargs`, `timing_hp_scale_bits`,
# and the 22 `x_*` cross-vendor rows.
#
# MUTATIONS, over what moved into THIS file. Reproduce with
# `.agents/slop/cl_split_mutate.py`.
#
#   M5   4 lines   `vend.hp`: typo a symbol (`hipMalloc` -> `hipMallocX`).
#                Moves `vend_names_hp`, `vend_alloc_hp`, `hp_alloc_trace`,
#                `x_alloc`.
#   M6   3 lines   `hp_err_of`: change the message prefix. Moves `hp_err_0`,
#                `hp_err_1`, `hp_err_999`.
#   M7   2 lines   `vend.checked`: forget `hp_unchecked` (say `hipEventCreate`
#                IS checked). Moves `vend_nchecked_hp`, `chk_hp_queue`. NOT
#                `chk_hp_launch`: `hipModuleLaunchKernel` is checked under both
#                readings, so that row is a CONSTANT against this mutation and
#                not a witness for it.
#   M8   1 line    `timing.scale_hp`: hp:57's `1e-3` -> `1e-2`. Moves
#                `timing_hp_scale_bits` -- the one row that followed the factor
#                out of `ops_cl.bend`'s `t_print`.
#   M9   1 line    `t_cross`: swap the second and third cells of `x_launch`.
#                Moves `x_launch` and nothing else, which is what a row that
#                JOINS three spellings is supposed to do.
#   M14  5 lines   THE TRAP, the tc_ptx unit's exact bug class: rewrite a string
#                LITERAL (`hipModuleLaunchKernel` -> `T.r1_ModuleLaunchKernel`).
#                THE ROW COUNT STAYS 445 and the byte diff catches it:
#                `vend_names_hp`, `hp_call_first_trace`, `hp_call_wait_trace`,
#                `hp_call_second_trace`, `x_launch`. A harness that diffed row
#                NAMES would have reported 0.
