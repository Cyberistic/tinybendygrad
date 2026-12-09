# gates/fixtures/webgpu_call.bend -- the instrument moved out of `tinybendygrad/runtime/webgpu_call.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/webgpu_call.bend as P
import ./../../tinybendygrad/runtime/ops_webgpu.bend as W
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/runtime/support/trace.bend as T

def Cs.order.go(n: Nat, ss: List<&2, P.Step>, acc: List<&2, P.Step>) -> List<&2, P.Step>:
  match n:
    case 0n: acc
    case 1n+m:
      match ss:
        case Nil{}: acc
        case s <> t: Cs.order.go(m, t, s <> acc)

def F16() -> List<&2, U32>: [8]

def fx_nowait() -> P.Cs: P.fx(False{})

def fx_real_init() -> W.Dev: W.dev.init(P.METAL(), P.BOTH())

def fx_real(+want: Bool) -> W.Pass:
  W.prog.call(P.bufs3(), 1, 8, 1, 1, 4, want, W.prog.init("k", W.Dev.at(fx_real_init(), W.Tr.reset(W.Dev.tr(fx_real_init())))))
