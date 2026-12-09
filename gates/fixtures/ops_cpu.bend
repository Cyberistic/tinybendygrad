# gates/fixtures/ops_cpu.bend -- the instrument moved out of `tinybendygrad/runtime/ops_cpu.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_cpu.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/device.bend as D
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/runtime/support/compiler_cpu.bend as CC
import ./../../tinybendygrad/runtime/support/trace.bend as T

def Cn.at(c: P.Cn) -> U32:
  match c:
    case P.Cn{at, next}: at

def Cn.next(c: P.Cn) -> U32:
  match c:
    case P.Cn{at, next}: next

def cn_slot.of(e: P.Cn) -> P.Cn:
  match e:
    case P.Cn{+at, +next}: P.Cn{at, U32.add(at, next)}

def cn_slot(off: U32, +k: U32) -> P.Cn: cn_slot.of(P.Cn{D.round_up(off, k), k})

def cn_step(off: U32, k: U32, acc: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, acc, [Cn.at(cn_slot(off, k))])

def cn_walk(n: Nat, ks: List<&2, U32>, +off: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p:
      match ks:
        case Nil{}: acc
        case +k <> t: cn_walk(p, t, Cn.next(cn_slot(off, k)), cn_step(off, k, acc))

def Prog.sig(p: P.Prog) -> List<&2, U32>:
  match p:
    case P.Prog{name, sig, lvp, elf, osx, rt, addr, liblen, t}: sig

def CALL_CONNECT() -> U32: 25

def call_name.go(k: U32) -> String:
  match k:
    case 25: "CONNECT"
    case 24: "ASSERT_EMULATE"
    case 23: "PING"
    case 22: "VIRTUAL_FREE"
    case 21: "FXN"
    case 20: "FXN_LVP"
    case 19: "PROFILE"
    case 18: "POST"
    case 17: "RPC"
    case 16: "CFUNCTYPE"
    case 15: "MEM_WRITE"
    case 14: "MV_ADDRESS"
    case 13: "MMAP"
    case 12: "WP_ON"
    case 11: "WP_OFF"
    case 10: "MSYNC"
    case 9 : "CLEAR_CACHE"
    case 8 : "WRITE_PROTECT"
    case 7 : "FLUSH_ICACHE"
    case 6 : "GET_PROCESS"
    case 5 : "MEMMOVE"
    case 4 : "VIRTUAL_ALLOC"
    case 3 : "LOAD_PROG"
    case 2 : "LOAD_JIT"
    case 1 : "LOAD_RAW"
    case _: "?"

def tnames.go(n: Nat, cs: List<&2, T.Call>, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+p:
      match cs:
        case Nil{}: acc
        case h <> t: tnames.go(p, t, List.append(&2, String, acc, [call_name.go(T.Call.k(h))]))

def tat.go(n: Nat, cs: List<&2, T.Call>, +i: U32) -> U32:
  match n:
    case 0n: 0
    case 1n+p:
      match cs:
        case Nil{}: 0
        case h <> t: Bool.pick(U32, U32.is_zero(i), T.Call.k(h), tat.go(p, t, U32.sub(i, 1)))

def tat(+t: T.Tr, i: U32) -> U32: tat.go(List.length(&2, T.Call, T.Tr.calls(t)), T.Tr.calls(t), i)

def rnames.go(n: Nat, cs: List<&2, P.Cr>, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+p:
      match cs:
        case Nil{}: acc
        case +h <> t:
          match h:
            case P.Cr{_ix, nm}:
              rnames.go(p, t, List.append(&2, String, acc, [nm]))

def rnames(+cs: List<&2, P.Cr>) -> String:
  String.join(rnames.go(List.length(&2, P.Cr, cs), cs, Nil{}), ",")

def nrow(nm: String, v: Nat) -> IO(Unit): IO.print(String.concat([nm, "=", Nat.show(v)]))

def rlist(nm: String, xs: List<&2, String>) -> IO(Unit):
  IO.print(String.concat([nm, "=", String.join(xs, ",")]))

def srow(nm: String, v: String) -> IO(Unit): IO.print(String.concat([nm, "=", v]))

def subnames.go(n: Nat, cs: List<&2, P.Sub>, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+p:
      match cs:
        case Nil{}: acc
        case +h <> t:
          match h:
            case P.Sub{_ix, nm}:
              subnames.go(p, t, List.append(&2, String, acc, [nm]))

def urow(nm: String, v: U32) -> IO(Unit): IO.print(String.concat([nm, "=", U32.show(v)]))
