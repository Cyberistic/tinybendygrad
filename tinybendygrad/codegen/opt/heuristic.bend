
#               upstream's `resolve` (tinygrad/codegen/opt/heuristic.py:81

import Base
import ./postrange.bend as PR
import ./../../uop/ops.bend as O

# heuristic.py:82, the GROUPING guard. `up_go` folds over UPCAST/UNROLL, and the
def group_up(x: PR.Sched) -> U32:
  PR.up_go(PR.Sched.rngs(x), 1)

def plus_k() -> PR.Sched:
  PR.Sched.of(PR.REN.python(), [PR.RNG{0, O.AXIS_GLOBAL{}, 4}])

def reduce_k() -> PR.Sched:
  PR.Sched.of(PR.REN.python(), [PR.RNG{0, O.AXIS_GLOBAL{}, 16}, PR.RNG{0, O.AXIS_REDUCE{}, 32}])

def matmul_k() -> PR.Sched:
  PR.Sched.of(PR.REN.python(), [PR.RNG{0, O.AXIS_GLOBAL{}, 64}, PR.RNG{0, O.AXIS_GLOBAL{}, 64}, PR.RNG{0, O.AXIS_REDUCE{}, 64}])

def group_max.of(qcom: Bool) -> U32:
  match qcom:
    case True{}: 240
    case False{}: 2048

def group_max(x: PR.Sched) -> U32:
  group_max.of(PR.dev_is(PR.REN.dev(PR.Sched.ren(x)), PR.DEV_QCOM{}))

# `if k.group_for_reduces: return k` -- heuristic.py:89, block #5. The ONLY
def group_for(x: PR.Sched) -> U32:
  PR.Sched.group_for_reduces(x)

def b2u(b: Bool) -> U32:
  Bool.pick(U32, b, 1, 0)

