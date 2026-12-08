


# Rows 34 and 35 are the two RULES of `pm_device_to_var`, gpudims.py:91-100,

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./rewriter.bend as RW


def pm_device_to_var() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsRANGE{}], Nil{}},                 # gpudims.py:93 RANGE axis DEVICE -> variable
   O.PMEntry{1, [O.OpsEND{}], [O.OpsPARAM{}]}]          # gpudims.py:96 END closes _device_num

def pm_group_gpudims() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsSINK{}], Nil{}},                  # gpudims.py:101 SINK group_gpudims, run ONCE
   O.PMEntry{1, [O.OpsRANGE{}], Nil{}},                 # gpudims.py:93 (pm_device_to_var)
   O.PMEntry{2, [O.OpsEND{}], [O.OpsPARAM{}]}]          # gpudims.py:96 (pm_device_to_var)

# `pm_range_to_special` -- HEAD's NEW table, gpudims.py:103-106. Two entries
def pm_range_to_special() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsRANGE{}], Nil{}},                 # gpudims.py:105 RANGE GLOBAL/LOCAL -> SPECIAL
   O.PMEntry{1, [O.OpsEND{}], Nil{}}]                    # linearizer.py:95 do_split_ends (pm_split_ends)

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

def rs_claimed(+at: O.AxisType) -> Bool:
  Bool.or(O.eq_axis(at, O.AXIS_GLOBAL{}), O.eq_axis(at, O.AXIS_LOCAL{}))

def rs_name(+at: O.AxisType, id: U32) -> String:
  String.concat([Bool.pick(String, O.eq_axis(at, O.AXIS_GLOBAL{}), "g", "l"),
                 "idx", U32.show(id)])

def rs_idlast.of(ids: List<&2, U32>) -> U32:
  Maybe.default(&2, U32, List.last(&2, U32, ids), 0)

def rs_idlast(ar: O.Arena, +i: U32) -> U32: rs_idlast.of(rs_ids(ar, i))

def rs_new.of1(+at: O.AxisType, id: U32, +ar: O.Arena, +i: U32) -> RW.Rew:
  RW.rew_hit(O.UOp.new(ar, O.OpsSPECIAL{}, O.Node.src(O.Arena.node(ar, i)), O.AStr{rs_name(at, id)}, O.Node.tag(O.Arena.node(ar, i))))

def rs_new(+ar: O.Arena, +i: U32) -> RW.Rew: rs_new.of1(rs_at(ar, i), rs_idlast(ar, i), ar, i)

def rs_rule.of(claimed: Bool, isrange: Bool, +ar: O.Arena, +i: U32) -> RW.Rew:
  Bool.pick(RW.Rew, Bool.and(isrange, claimed), rs_new(ar, i), RW.Rew{ar, 0})

def rs_rule(+ar: O.Arena, +i: U32) -> RW.Rew:
  rs_rule.of(rs_claimed(rs_at(ar, i)), RW.rw_is(ar, i, O.OpsRANGE{}), ar, i)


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

def rs_of(+gx: RW.G, n: Nat) -> RW.Rew: rs_rule(F.Folded.ar(RW.G.fx(gx)), RW.G.at(gx, n))

def rs_opname.of(gone: Bool, nm: String) -> String:
  Bool.pick(String, gone, "NONE", nm)

def rs_opname(+r: RW.Rew) -> String:
  rs_opname.of(U32.is_zero(RW.Rew.at(r)), O.Ops.name(RW.rw_op(RW.Rew.ar(r), RW.Rew.at(r))))

def rs_nm.of(a: O.Arg) -> String:
  match a:
    case O.AStr{s}: s
    case _: "?"

def rs_nm(ar: O.Arena, i: U32) -> String: rs_nm.of(RW.rw_arg(ar, i))

def rs_argname.of(gone: Bool, nm: String) -> String:
  Bool.pick(String, gone, "NONE", nm)

def rs_argname(+r: RW.Rew) -> String: rs_argname.of(U32.is_zero(RW.Rew.at(r)), rs_nm(RW.Rew.ar(r), RW.Rew.at(r)))

def rw_tag_str.of(t: O.Tag) -> String:
  match t:
    case O.TStr{s}: s
    case _: "None"

def rw_tag_str(ar: O.Arena, i: U32) -> String: rw_tag_str.of(RW.rw_tag(ar, i))

