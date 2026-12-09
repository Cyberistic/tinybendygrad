# gates/fixtures/ops_cuda.bend -- the instrument moved out of `tinybendygrad/runtime/ops_cuda.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_cuda.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/runtime/ops_cl.bend as CL

def cu.launch_size.at(+end: U32, +best: U32) -> U32:
  Bool.pick(U32, U32.is_lt(best, end), end, best)

def cu.launch_size.go(ends: List<&2, U32>, best: U32) -> U32:
  match ends:
    case Nil{}: U32.sub(best, 8)
    case e <> t: cu.launch_size.go(t, cu.launch_size.at(e, best))
