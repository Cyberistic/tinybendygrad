import Base
import ../helpers.bend as H
import ./ops_cl.bend as CL
import ./ops_cuda.bend as CU

def hp_offset_sum(buf: U32, offset: U32) -> U32: U32.add(buf, offset)

def timing.scale_hp() -> F32: 0.001

def HP_PTR_SZ() -> U32: 8

# hp:42 `init_c_struct_t(fields[-1][2] + ctypes.sizeof(fields[-1][1]) if len(fields)
def hp.cargs_size(last_off: U32, last_sz: U32, n: U32) -> U32:
  Bool.pick(U32, U32.is_zero(n), 0, U32.add(last_off, last_sz))

# device.py:365 `TinyELF.iter_sig(signature, offset)`: `yield (offset :=
def iter_sig.at(off: U32, isz: U32) -> U32: H.round_up_u32(off, isz)

def iter_sig.go(+iszs: List<&2, U32>, +off: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match iszs:
    case Nil{}: acc
    case z <> t:
      +a = iter_sig.at(off, z)
      iter_sig.go(t, U32.add(a, z), List.append(&2, U32, acc, [a]))

def iter_sig(+iszs: List<&2, U32>, off: U32) -> List<&2, U32>: iter_sig.go(iszs, off, Nil{})

def hp_val_offsets(nargs: U32, +iszs: List<&2, U32>) -> List<&2, U32>:
  iter_sig(iszs, U32.mul(nargs, HP_PTR_SZ()))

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

def hp.fields.at(nf: U32, nv: U32, +voffs: List<&2, U32>, +visz: List<&2, U32>) -> U32:
  +n = nv
  Bool.pick(U32, U32.is_zero(n), U32.mul(nf, HP_PTR_SZ()),
    hp.cargs_size(hp.last_at(voffs), hp.last_sz(visz), n))

def hp.fields(nf: Nat, +iszs: List<&2, U32>) -> U32:
  +nf = U32.from_nat(nf)
  hp.fields.at(nf, U32.from_nat(List.length(&2, U32, iszs)), hp_val_offsets(nf, iszs), iszs)

# the HIP DEVICE, ops_hip.py:14-24. `didx` is hp:14's device id, `arch` hp:15's
type HpDev is Data:
  HpDev{didx: U32, arch: String, ev0: U32, ev1: U32, nevents: U32, t: CL.Tr}

def HpDev.t(d: HpDev) -> CL.Tr:
  match d:
    case HpDev{didx, arch, ev0, ev1, nevents, t}: t

def hp.count(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_GET_DEVICE_COUNT(), "0", t)

def hp.prog_init.dev(+t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_SET_DEVICE(), "0", t)

def hp.prog_init.prg(libn: U32, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_PRG_FROM_BIN(), U32.show(libn), t)

def hp.prog_init.fn(name: String, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_KERNEL(), name, t)

def hp.prog_del(have: Bool, +t: CL.Tr) -> CL.Tr:
  match have:
    case True{}: CL.Tr.emit(CL.OP_RELEASE_PRG(), "0", t)
    case False{}: t

def hp.event_record(which: U32, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_TIME_START(), U32.show(which), t)

def hp.launch(cargs_size: U32, +t: CL.Tr) -> CL.Tr: CL.Tr.emit(CL.OP_LAUNCH(), U32.show(cargs_size), t)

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

def HIP_H2D() -> U32: 1
def HIP_D2H() -> U32: 2

def hp.memcpy_kind(is_out: Bool) -> U32: Bool.pick(U32, is_out, HIP_D2H(), HIP_H2D())


def HPDEV2() -> String: "HIP:2"

