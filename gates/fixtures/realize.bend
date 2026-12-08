# gates/fixtures/realize.bend -- the six `get_call_kernel_args` rows
# `tinybendygrad/engine/realize.bend` is measured on, moved out of the port. The
# port keeps `ka_of`, `Pl`, `RList` and `plants_arena`; these rows read them
# through `P.`.
#
# `gates/realize_kernel_args.bend` drives them over `P.plants_arena()`.

import Base
import ./../../tinybendygrad/engine/realize.bend as P
import ./../../tinybendygrad/uop/ops.bend as O

# realize.py:15 `get_call_arg_uops`
def t_ka_len(+l: P.Pl, n: U32) -> U32:
  P.RList.len(P.ka_of(l, n))

# `call.src[1+p.arg.slot].getaddr(devs)` IS a GETADDR.
def t_ka_addr(+l: P.Pl, n: U32, i: U32) -> U32:
  P.bl_of(P.RList.is_op(P.ka_of(l, n), i, O.OpsGETADDR{}))

# `p.replace(arg=replace(p.arg, slot=-1))` IS a PARAM, unbound.
def t_ka_param(+l: P.Pl, n: U32, i: U32) -> U32:
  P.bl_of(P.RList.is_op(P.ka_of(l, n), i, O.OpsPARAM{}))

# `.ccast(p.dtype)` makes the CONST a CAST, bound.
def t_ka_cast(+l: P.Pl, n: U32, i: U32) -> U32:
  P.bl_of(P.RList.is_op(P.ka_of(l, n), i, O.OpsCAST{}))

def t_ka_slotless(+l: P.Pl, n: U32, i: U32) -> U32:
  +r = P.ka_of(l, n)
  P.bl_of(U32.is_eq(P.kp_slot(P.RList.ar(r), P.RList.at(r, i)), O.ParamArg.no_slot()))

def t_ka_arglen(+l: P.Pl, n: U32) -> U32:
  +c = P.Pl.call(l, n)
  U32.from_nat(List.length(&2, U32, P.get_call_arg_uops(P.Pl.ar(l), c)))
