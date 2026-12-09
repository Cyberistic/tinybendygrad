# gates/fixtures/ops_rdma.bend -- the instrument moved out of `tinybendygrad/runtime/ops_rdma.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_rdma.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/device.bend as D
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/runtime/support/trace.bend as T

def CALL_MAP_BAR() -> U32: 2

def CALL_FINI() -> U32: 10

def ustr(xs: List<&2, U32>) -> String: String.join(P.ush(xs, ",", Nil{}), ",")

def PEnt.va(e: P.PEnt) -> U32:
  match e:
    case P.PEnt{va, key}: va

def PEnt.key(e: P.PEnt) -> U32:
  match e:
    case P.PEnt{va, key}: key

def key_of.put(+e: P.PEnt, +va: U32, +got: U32) -> U32:
  Bool.pick(U32, Bool.and(U32.is_zero(got), U32.is_eq(PEnt.va(e), va)), PEnt.key(e), got)

def key_of.go(n: Nat, es: List<&2, P.PEnt>, +va: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match es:
        case Nil{}: got
        case e <> r: key_of.go(m, r, va, key_of.put(e, va, got))

def va_of.put(+e: P.PEnt, +key: U32, +got: U32) -> U32:
  Bool.pick(U32, Bool.and(U32.is_zero(got), U32.is_eq(PEnt.key(e), key)), PEnt.va(e), got)

def va_of.go(n: Nat, es: List<&2, P.PEnt>, +key: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match es:
        case Nil{}: got
        case e <> r: va_of.go(m, r, key, va_of.put(e, key, got))

def key_of(+t: P.Pdt, +va: U32) -> U32:
  key_of.go(List.length(&2, P.PEnt, P.Pdt.es(t)), P.Pdt.es(t), va, 0)

def va_of(+t: P.Pdt, +key: U32) -> U32:
  va_of.go(List.length(&2, P.PEnt, P.Pdt.es(t)), P.Pdt.es(t), key, 0)

def align_or.go(n: Nat, ps: List<&2, U32>, ss: List<&2, U32>, acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match ps:
        case Nil{}: acc
        case p <> rp:
          match ss:
            case Nil{}: acc
            case s <> rs: align_or.go(m, rp, rs, U32.or(acc, U32.or(p, s)))

def align_or(+va: U32, +ps: List<&2, U32>, +ss: List<&2, U32>) -> U32:
  align_or.go(List.length(&2, U32, ps), ps, ss, va)

def lp_cands() -> List<&2, U32>:
  [12, 13, 16, 18, 20, 21, 22, 30]

def log_page.put(+l: U32, align: U32, got: U32) -> U32:
  Bool.pick(U32, U32.is_zero(U32.and((align), U32.sub(U32.shln(1, U32.to_nat(((l)))), 1))), l, got)

def log_page.go(n: Nat, ls: List<&2, U32>, +align: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match ls:
        case Nil{}: got
        case l <> r: log_page.go(m, r, align, log_page.put(l, align, got))

def log_page(+align: U32) -> U32:
  log_page.go(List.length(&2, U32, lp_cands()), lp_cands(), align, 0)

def has_page(align: U32) -> Bool: Bool.not(U32.is_zero(log_page(align)))

def seq_bytes() -> U32: U32.mul(1, S.Dt.itemsize(S.uint64()))

def qp_name(k: U32) -> String:
  match k:
    case 1: "sq"
    case 2: "rq"
    case 3: "scq"
    case 4: "rcq"
    case 5: "sq_seq"
    case 6: "rq_seq"
    case 7: "psn"
    case _: "db"

def qp_len() -> U32: U32.from_nat(List.length(&2, U32, [1, 2, 3, 4, 5, 6, 7, 8]))

def tname.put(+h: Char, +acc: List<&2, Char>) -> List<&2, Char>:
  List.append(&2, Char, acc, [Bool.pick(Char, Char.is_eq(h, P.COLON_C()), P.UNDER_C(), h)])

def tname.go(n: Nat, cs: List<&2, Char>, acc: List<&2, Char>) -> List<&2, Char>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case h <> t: tname.go(m, t, tname.put(h, acc))

def tname(+s: String) -> String:
  String.to_lower(String.from_list(tname.go(List.length(&2, Char, String.to_list(s)), String.to_list(s), Nil{})))

def RENDERERS_PASSED() -> U32: 0

def sum_u32(n: Nat, +xs: List<&2, U32>, acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match xs:
        case Nil{}: acc
        case h <> t: sum_u32(m, t, U32.add(acc, h))

def packets.go(n: Nat, +nbs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match nbs:
        case Nil{}: acc
        case b <> r: packets.go(m, r, List.append(&2, U32, acc, P.chunks_of(b)))

def packets_all(+nbs: List<&2, U32>) -> List<&2, U32>:
  packets.go(List.length(&2, U32, nbs), nbs, Nil{})

def wqes.go(n: Nat, +nbs: List<&2, U32>, acc: U32) -> U32:
  match n:
    case 0n: acc
    case 1n+m:
      match nbs:
        case Nil{}: acc
        case b <> r: wqes.go(m, r, U32.add(acc, P.nchunks(b)))

def psns.go(n: Nat, +chunks: List<&2, U32>, +acc: U32, out: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: List.append(&2, U32, out, [acc])
    case 1n+m:
      match chunks:
        case Nil{}: List.append(&2, U32, out, [acc])
        case c <> r: psns.go(m, r, U32.add(acc, c), List.append(&2, U32, out, [acc]))

def psns_at(+ps: List<&2, U32>, i: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, ps, U32.to_nat(i)), 0)

def db_slot(+n: U32) -> U32: U32.mod(U32.add(n, 1), P.RING_ENTRIES())

def db_epoch(+n: U32) -> U32: U32.and(U32.div(U32.add(n, 1), P.RING_ENTRIES()), 1)

def RING_EQ_CQ() -> Bool: U32.is_eq(P.RING_ENTRIES(), P.CQ_ENTRIES())

def cq_epoch_of(+n: U32) -> U32: U32.xor(U32.and(U32.div(n, P.CQ_ENTRIES()), 1), 1)

def RING_CAP() -> U32: U32.min(P.RING_ENTRIES(), P.CQ_ENTRIES())
