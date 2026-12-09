# gates/fixtures/ops_npy.bend -- the instrument moved out of `tinybendygrad/runtime/ops_npy.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_npy.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/device.bend as D
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/runtime/support/trace.bend as T

def RENDERERS_PASSED() -> U32: 0

def ustr(xs: List<&2, U32>) -> String: String.join(P.ush(xs, ",", Nil{}), ",")

def call_eq.go(a: List<&2, T.Call>, b: List<&2, T.Call>, bad: Bool) -> Bool:
  match a:
    case Nil{}: Bool.not(bad)
    case +x <> t:
      match b:
        case Nil{}: False{}
        case +y <> u: call_eq.go(t, u, Bool.or(bad, Bool.not(T.Tr.has.step.same2(T.Call.k(x), T.Call.k(y), T.Call.arg(x), T.Call.arg(y)))))

def call_list_eq(+a: List<&2, T.Call>, +b: List<&2, T.Call>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, T.Call, a)),
                     U32.from_nat(List.length(&2, T.Call, b))), call_eq.go(a, b, False{}))

def MSG_MAP(dev: String) -> String: String.concat(["host memory is not on the node of ", dev])

def page_bytes(size: U32) -> U32: H.round_up_u32(size, 4096)
