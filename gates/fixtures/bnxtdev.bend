# gates/fixtures/bnxtdev.bend -- the instrument moved out of `tinybendygrad/runtime/support/rdma/bnxtdev.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/rdma/bnxtdev.bend as P

def wqe.hdr0(+recv: Bool) -> U32:
  Bool.pick(U32, recv,
    U32.add(U32.shln(3, 16n), 128),
    U32.or(U32.shln(3, 16n), U32.shln(1, 8n)))

def wqe.hdr2(+recv: Bool, size: U32) -> U32: Bool.pick(U32, recv, 0, size)

def wqe.words(+recv: Bool, +size: U32, va_lo: U32, va_hi: U32, key: U32) -> List<&2, U32>:
  [wqe.hdr0(recv), 0, wqe.hdr2(recv, size), 0, 0, 0, 0, 0, va_lo, va_hi, key, size]

def cqe_toggle_field(nm: String) -> Bool: String.eq(nm, "cqe_type_toggle")

def cqe_status_field(nm: String) -> Bool: String.eq(nm, "status")
