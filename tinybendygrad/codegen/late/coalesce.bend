


# THE NAME CORRESPONDENCE: `indexing_simplify` (coalesce.py:58) and

import Base
import ./../../helpers.bend as H
import ./../../LAWS/spec.bend as S
import ./../../uop/ops.bend as O
import ./../../uop/fold.bend as F
import ./../rewriter.bend as RW


def indexing_simplify() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsINDEX{}], [O.OpsWHERE{}]},       # coalesce.py:62 INDEX(buf, invalid_gate)
   O.PMEntry{1, [O.OpsINDEX{}], [O.OpsWHERE{}]}]        # coalesce.py:64 INDEX(buf, where, where)

def pm_simplify_add_image() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsSHRINK{}], [O.OpsPARAM{}]},       # coalesce.py:111 SHRINK(PARAM, x, C4)
   O.PMEntry{1, [O.OpsSTORE{}], Nil{}}]                 # coalesce.py:112 STORE.f(half)

