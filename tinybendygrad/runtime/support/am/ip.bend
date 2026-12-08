# `setup_ring`, which `ops_amd.bend` lists as a wall from `ops_amd.py:772`'s
#
# THE SMU, PM4, KIQ AND IH ARITHMETIC AS FUNCTIONS. Every literal the port needs
# on more than one line is inlined at its use; the two tables that ARE data --
# the SMU message grid and the upstream register rows -- are `List`s, so a value
# is an entry and not a def.

import Base
import ../../../helpers.bend as H
import ../trace.bend as T


type Tr is Data:
  Tr{calls: List<&2, T.Call>, next: U32, refused: Bool, nth: U32, at: U32}

type Row is Data:
  Row{ln: U32, reg: String, fs: List<&2, String>}

def Tr.of() -> Tr: Tr{Nil{}, 0, False{}, 0, 0}

def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next, refused, nth, at}: next

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, refused, nth, at}: refused

def Tr.here(t: Tr) -> U32: Tr.next(t)

def Tr.emit.go(+refused: Bool, k: U32, arg: U32, +calls: List<&2, T.Call>,
               +next: U32, nth: U32, at: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{k, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), refused, nth, at}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}:
      Tr.emit.go(refused, k, arg, calls, next, nth, at)



def KIQ_FENCE_OFF() -> U32: 4112


# `clck << 16 | value` -- the shift every SMU parameter shares.
# THE PM4 PACKET BUILDER. Type-3 header: `3 << 30 | sel << 8 | count << 16`.
def pm4.packet3(sel: U32, count: U32) -> U32:
  U32.or(U32.shln(3, 30n),
    U32.or(U32.shln(U32.and(sel, 255), 8n),
      U32.shln(U32.and(count, 16383), 16n)))

def pm4.write_data(count: U32) -> U32: pm4.packet3(55, count)
def pm4.wait_reg_mem(count: U32) -> U32: pm4.packet3(60, count)
def pm4.wr_confirm() -> U32: U32.shln(1, 20n)
def pm4.dst_sel(n: U32) -> U32: U32.shln(n, 8n)
def pm4.write_confirm_sel(n: U32) -> U32: U32.or(pm4.wr_confirm(), pm4.dst_sel(n))
def pm4.wait_fn_eq() -> U32: 3


# :110's `data64_le(kiq_va+base+0x1010)`, and :111's ring wrap.
def kiq.pkt.addr(kiq_va: U32, base: U32) -> H.I64:
  H.i64_of_hi_lo(0, U32.add(U32.add(kiq_va, base), KIQ_FENCE_OFF()))
def kiq.pkt.wr(kiq_va: U32, base: U32) -> U32: H.data64_lo(H.data64(kiq.pkt.addr(kiq_va, base)))
def kiq.pkt.wr_hi(kiq_va: U32, base: U32) -> U32: H.data64_hi(H.data64(kiq.pkt.addr(kiq_va, base)))

def kiq.pkt.head(req_addr: U32, req: U32) -> List<&2, U32>:
  [pm4.write_data(3), U32.shln(1, 16n), req_addr, 0, req]

def kiq.pkt.tail(+wait_hdr: U32, +wait_fn: U32, +ack_addr: U32, +z: U32,
                 +vm: U32, +vm2: U32, +tmo: U32, +wd_hdr: U32, +wc_sel: U32,
                 +wr: U32, +wr_hi: U32, +wait: U32) -> List<&2, U32>:
  [wait_hdr, wait_fn, ack_addr, z, vm, vm2, tmo, wd_hdr, wc_sel, wr, wr_hi, wait]

def kiq.pkt(+req_addr: U32, +ack_addr: U32, +vmid: U32, +req: U32,
            +kiq_va: U32, +base: U32, +wptr: U32) -> List<&2, U32>:
  List.append(&2, U32, kiq.pkt.head(req_addr, req), kiq.pkt.tail(pm4.wait_reg_mem(5),
    pm4.wait_fn_eq(), ack_addr, 0, U32.shln(1, U32.to_nat(vmid)),
    U32.shln(1, U32.to_nat(vmid)), 32, pm4.write_data(3), pm4.write_confirm_sel(5),
    kiq.pkt.wr(kiq_va, base), kiq.pkt.wr_hi(kiq_va, base), U32.add(wptr, 1)))

# THE IH FIELD DECODER. `field_tab` is `start:stop:word` triples, flattened.
# :505's seven names and :507's four, in order.
# THE UPSTREAM REGISTER ROWS, one `List`: `ln`, `reg`, and the field names.