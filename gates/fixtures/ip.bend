# gates/fixtures/ip.bend -- the instrument moved out of `tinybendygrad/runtime/support/am/ip.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/am/ip.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/runtime/support/trace.bend as T

def pm4.packet3(sel: U32, count: U32) -> U32:
  U32.or(U32.shln(3, 30n),
    U32.or(U32.shln(U32.and(sel, 255), 8n),
      U32.shln(U32.and(count, 16383), 16n)))

def pm4.write_data(count: U32) -> U32: pm4.packet3(55, count)

def kiq.pkt.addr(kiq_va: U32, base: U32) -> H.I64:
  H.i64_of_hi_lo(0, U32.add(U32.add(kiq_va, base), 4112))

def kiq.pkt.tail(+wait_hdr: U32, +wait_fn: U32, +ack_addr: U32, +z: U32,
                 +vm: U32, +vm2: U32, +tmo: U32, +wd_hdr: U32, +wc_sel: U32,
                 +wr: U32, +wr_hi: U32, +wait: U32) -> List<&2, U32>:
  [wait_hdr, wait_fn, ack_addr, z, vm, vm2, tmo, wd_hdr, wc_sel, wr, wr_hi, wait]

def kiq.pkt(+req_addr: U32, +ack_addr: U32, +vmid: U32, +req: U32,
            +kiq_va: U32, +base: U32, +wptr: U32) -> List<&2, U32>:
  List.append(&2, U32, [pm4.write_data(3), U32.shln(1, 16n), (req_addr), 0, (req)], kiq.pkt.tail(pm4.packet3(60, (5)),
    3, ack_addr, 0, U32.shln(1, U32.to_nat(vmid)),
    U32.shln(1, U32.to_nat(vmid)), 32, pm4.write_data(3), U32.or(U32.shln(1, 20n), U32.shln(((5)), 8n)),
    H.data64_lo(H.data64(kiq.pkt.addr((kiq_va), (base)))), H.data64_hi(H.data64(kiq.pkt.addr((kiq_va), (base)))), U32.add(wptr, 1)))
