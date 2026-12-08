# gates/fixtures/prepare.bend -- the instrument moved out of `tinybendygrad/codegen/prepare.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/codegen/prepare.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/uop/ops.bend as O
import ./../../tinybendygrad/uop/fold.bend as F

def ops_str(+xs: List<&2, O.Op>) -> String:
  match xs:
    case Nil{}: ""
    case x <> t:
      String.concat([O.Ops.name.of(x), Bool.pick(String, List.is_empty(&2, O.Op, t), "", ","), ops_str(t)])

def len_ops(xs: List<&2, O.Op>) -> U32: U32.from_nat(List.length(&2, O.Op, xs))

def braced(+rej: List<&2, O.Op>) -> String: String.concat(["{", ops_str(rej), "}"])

def src_ops(+ar: O.Arena, +self: U32, +ns: List<&2, Nat>) -> List<&2, O.Op>:
  match ns:
    case Nil{}: Nil{}
    case n <> t:
      O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), n), 0))) <> src_ops(ar, self, t)

def topo_ops(+ar: O.Arena, +tb: F.Table, +ns: List<&2, U32>) -> List<&2, O.Op>:
  match ns:
    case Nil{}: Nil{}
    case n <> t: O.Node.op(O.Arena.node(ar, n)) <> topo_ops(ar, tb, t)

def pr_buf(+ar: O.Arena, slot: U32, size: U32, name: String, dev: U32) -> O.Found:
  O.UOp.new.param(ar, O.OpsBUFFER{}, Some{size}, O.AParam{O.ParamArg{slot, S.int32(), None{}, Some{name}, S.AGlobal{}, Some{S.D1{dev}}, False{}, None{}, None{}, False{}, None{}, None{}}}, O.TNone{})

def pr_c1(+ar: O.Arena, v: U32) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(v)}}, O.TNone{})

def pr_range(+ar: O.Arena, n: U32, ax: U32) -> O.Found:
  +z = pr_c1(ar, n)
  O.UOp.new.shp(O.Found.ar(z), O.OpsRANGE{}, [O.Found.i(z)], O.ARange{[ax], O.AXIS_WEAK{}}, O.TNone{}, 0)

def pr_shp1(+ar: O.Arena, a: U32) -> O.Found:
  +z = pr_c1(ar, a)
  O.UOp.new(O.Found.ar(z), O.OpsSTACK{}, [O.Found.i(z)], O.ANone{}, O.TNone{})

def pr_shp2(+ar: O.Arena, a: U32, b: U32) -> O.Found:
  +z = pr_c1(ar, a)
  +y = pr_c1(O.Found.ar(z), b)
  O.UOp.new(O.Found.ar(y), O.OpsSTACK{}, [O.Found.i(z), O.Found.i(y)], O.ANone{}, O.TNone{})

def pr_pad(ar: O.Arena, +x: O.Found, +o: O.Found, +s: O.Found) -> O.Found:
  O.UOp.new((ar), (O.OpsPAD{}), [O.Found.i((x)), O.Found.i((o)), O.Found.i((s))], O.ANone{}, O.TNone{})

def pr_reshape(ar: O.Arena, +x: O.Found, +s: O.Found) -> O.Found:
  O.UOp.new(ar, O.OpsRESHAPE{}, [O.Found.i(x), O.Found.i(s)], O.ANone{}, O.TNone{})

def pr_expand(ar: O.Arena, +x: O.Found, +s: O.Found) -> O.Found:
  O.UOp.new(ar, O.OpsEXPAND{}, [O.Found.i(x), O.Found.i(s)], O.ANone{}, O.TNone{})

def pr_perm(ar: O.Arena, +x: O.Found, +a: U32, b: U32) -> O.Found:
  +sk = O.shape_arg_found(ar, [a, b])
  O.UOp.new(O.Found.ar(sk), O.OpsPERMUTE{}, [O.Found.i(x), O.Found.i(sk)], O.ANone{}, O.TNone{})

def pr_end(ar: O.Arena, +x: O.Found) -> O.Found:
  O.UOp.new(ar, O.OpsEND{}, [O.Found.i(x)], O.ANone{}, O.TNone{})

def pr_after(ar: O.Arena, +self: O.Found, +e: O.Found) -> O.Found:
  O.UOp.new(ar, O.OpsAFTER{}, [O.Found.i(self), O.Found.i(e)], O.ANone{}, O.TNone{})

def pr_alu2(ar: O.Arena, op: O.Op, +a: O.Found, +b: O.Found) -> O.Found:
  O.UOp.new(ar, op, [O.Found.i(a), O.Found.i(b)], O.ANone{}, O.TNone{})

def pr_store(ar: O.Arena, +d: O.Found, +v: O.Found) -> O.Found:
  O.UOp.new(ar, O.OpsSTORE{}, [O.Found.i(d), O.Found.i(v)], O.ANone{}, O.TNone{})
