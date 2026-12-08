import Base
import ./ops_cl.bend as CL

# HIPIFY re-binds `ops_cl.py`: the device record, the `c_args` size rule and the two
# copy kinds. The `c_args` LAYOUT is `device.bend`'s `iter_sig` and every emit is
# `CL.Tr.emit`'s, so this file holds only what HIP adds to CL.

type HpDev is Data:
  HpDev{didx: U32, arch: String, ev0: U32, ev1: U32, nevents: U32, t: CL.Tr}

# hp:42 `fields[-1][2] + ctypes.sizeof(fields[-1][1]) if len(fields) else 0`, with
# `nf` the pointer count standing in for the missing field list.
# The two `hipMemcpyKind` ids, and the one place an `is_out` flag picks between them.