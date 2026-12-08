

# Rows 34 and 35 are the two RULES of `pm_device_to_var`, gpudims.py:91-100,

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./rewriter.bend as RW

# `pm_range_to_special` -- HEAD's NEW table, gpudims.py:103-106. Two entries

# `pm_range_to_special`'s ONE RULE, PORTED. gpudims.py:104-106:

def rs_at.of(a: O.Arg) -> O.AxisType:
  match a:
    case O.ARange{ids, at}: at
    case _: O.AXIS_LOOP{}

def rs_at(ar: O.Arena, +i: U32) -> O.AxisType: rs_at.of(RW.rw_arg(ar, i))

def rs_ids.of(a: O.Arg) -> List<&2, U32>:
  match a:
    case O.ARange{ids, at}: ids
    case _: Nil{}

def rs_ids(ar: O.Arena, +i: U32) -> List<&2, U32>: rs_ids.of(RW.rw_arg(ar, i))

def rsg_at(+c: O.Found, id: U32, at: O.AxisType) -> O.Found:
  O.UOp.new.shp(O.Found.ar(c), O.OpsRANGE{}, [O.Found.i(c)], O.ARange{[id], at}, O.TNone{}, 0)

def g_rs() -> RW.G:
  +c4 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +rg = O.UOp.new.shp(O.Found.ar(c4), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[0], O.AXIS_GLOBAL{}}, O.TNone{}, 0)
  +rl = rsg_at(rg, 1, O.AXIS_LOCAL{})
  +rw = rsg_at(rl, 2, O.AXIS_WARP{})
  +rk = rsg_at(rw, 3, O.AXIS_LOOP{})
  +rt = O.UOp.new(O.Found.ar(rk), O.OpsRANGE{}, [O.Found.i(c4), O.Found.i(c4)],
                  O.ARange{[0], O.AXIS_GLOBAL{}}, O.TStr{"rstag"})
  +r2 = O.UOp.new(O.Found.ar(rt), O.OpsRANGE{}, [O.Found.i(c4), O.Found.i(c4)],
                  O.ARange{[0, 1], O.AXIS_GLOBAL{}}, O.TNone{})
  RW.G{F.folded(O.Found.ar(r2)),
    [0,
     O.Found.i(c4), O.Found.i(rg), O.Found.i(rl), O.Found.i(rw), O.Found.i(rk),
     O.Found.i(rt), O.Found.i(r2)]}
