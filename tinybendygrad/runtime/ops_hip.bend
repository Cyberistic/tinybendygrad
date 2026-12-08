import Base
import ./ops_cl.bend as CL

# HIPIFY re-binds `ops_cl.py`: the device record, the `c_args` size rule and the two
# copy kinds. The `c_args` LAYOUT is `device.bend`'s `iter_sig` and every emit is
# `CL.Tr.emit`'s, so this file holds only what HIP adds to CL.

type HpDev is Data:
  HpDev{didx: U32, arch: String, ev0: U32, ev1: U32, nevents: U32, t: CL.Tr}

# hp:42 `fields[-1][2] + ctypes.sizeof(fields[-1][1]) if len(fields) else 0`, with
# `nf` the pointer count standing in for the missing field list.
def hp.cargs_size(last_off: U32, last_sz: U32, n: U32) -> U32:
  Bool.pick(U32, U32.is_zero(n), 0, U32.add(last_off, last_sz))

def hp.field(nf: U32, last_off: U32, last_sz: U32, +nv: U32) -> U32:
  +n = nv
  Bool.pick(U32, U32.is_zero(n), U32.mul(nf, 8), hp.cargs_size(last_off, last_sz, n))

# The two `hipMemcpyKind` ids, and the one place an `is_out` flag picks between them.
def HIP_H2D() -> U32: 1
def HIP_D2H() -> U32: 2

def hp.memcpy_kind(is_out: Bool) -> U32: Bool.pick(U32, is_out, HIP_D2H(), HIP_H2D())

def HPDEV2() -> String: "HIP:2"
