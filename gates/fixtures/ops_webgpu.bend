# gates/fixtures/ops_webgpu.bend -- the instrument moved out of `tinybendygrad/runtime/ops_webgpu.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_webgpu.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/runtime/support/trace.bend as T

def Tr.fail_at(t: P.Tr, n: U32) -> P.Tr:
  match t:
    case P.Tr{calls, next, depth, bad_at, popn, refused}:
      P.Tr{calls, next, depth, n, popn, refused}

def sync_us.go(n: Nat, +pos: U32, +at: U32, cs: List<&2, Char>) -> U32:
  match n:
    case 0n: at
    case 1n+m:
      match cs:
        case Nil{}: at
        case h <> t: sync_us.go(m, U32.add(pos, 1),
          Bool.pick(U32, Char.is_eq(h, Char.from_u32(95)), U32.add(pos, 1), at), t)

def sync_tail(+s: String) -> String: String.drop(s, U32.to_nat(sync_us.go((List.length(&2, Char, (String.to_list(s)))), 0, 0, (String.to_list(s)))))

def Dev.arch(d: P.Dev) -> String:
  match d:
    case P.Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, t}: arch
