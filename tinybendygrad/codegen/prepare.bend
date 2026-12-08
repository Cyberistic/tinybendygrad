# `walk_mop` -- prepare.py:40-43 -- the shape `mixin/movement.bend` uses for the same rule:
# one def per step, the STATE is a record, and each arm destructures that record once.

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F

# ---------------------------------------------------------------------------
# THE PRINTING THE ROWS READ. `PMEntry` is `tag`/`ops`/`rej` (uop/ops.bend:3973).
# ---------------------------------------------------------------------------

def ops_str(+xs: List<&2, O.Op>) -> String:
  match xs:
    case Nil{}: ""
    case x <> t:
      String.concat([O.Ops.name.of(x), Bool.pick(String, List.is_empty(&2, O.Op, t), "", ","), ops_str(t)])

def len_ops(xs: List<&2, O.Op>) -> U32: U32.from_nat(List.length(&2, O.Op, xs))

def braced(+rej: List<&2, O.Op>) -> String: String.concat(["{", ops_str(rej), "}"])

def pr_sint_str(neg: Bool, +lo: U32) -> String:
  Bool.pick(String, neg, String.concat(["-", U32.show(lo)]), U32.show(lo))

def sint_str(s: O.Sint) -> String:
  match s:
    case O.SI{+i}: pr_sint_str(H.i64_is_neg(i), H.lo32(i))
    case O.SU{u}: U32.show(u)

def show_sints(+xs: List<&2, O.Sint>) -> String:
  match xs:
    case Nil{}: ""
    case x <> t: String.concat([sint_str(x), Bool.pick(String, List.is_empty(&2, O.Sint, t), "", "x"), show_sints(t)])

def shape_str.go(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> String:
  match m:
    case Some{Some{xs}}: show_sints(xs)
    case _: "ERR"

def shape_str(+ar: O.Arena, +tb: F.Table, +self: U32) -> String:
  shape_str.go(F.fold.shape(ar, tb, self))

def dt_name(m: Maybe<&2, S.Dt>) -> String:
  match m:
    case Some{S.Dt{pri, bits, cls, nm}}: nm
    case None{}: "ERR"

# `pdict`'s key list for one op: the rule INDICES, in table order (ops.py:1606).
def pr_pd_go(+es: List<&2, O.PMEntry>, +k: Nat, +op: O.Op) -> List<&2, String>:
  match es:
    case Nil{}: Nil{}
    case e <> t:
      +rest = pr_pd_go(t, Nat.add(k, 1n), op)
      Bool.pick(List<&2, String>, O.op_in(O.PMEntry.ops(e), op), U32.show(U32.from_nat(k)) <> rest, rest)

def src_ops(+ar: O.Arena, +self: U32, +ns: List<&2, Nat>) -> List<&2, O.Op>:
  match ns:
    case Nil{}: Nil{}
    case n <> t:
      O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), n), 0))) <> src_ops(ar, self, t)

def topo_ops(+ar: O.Arena, +tb: F.Table, +ns: List<&2, U32>) -> List<&2, O.Op>:
  match ns:
    case Nil{}: Nil{}
    case n <> t: O.Node.op(O.Arena.node(ar, n)) <> topo_ops(ar, tb, t)

# ---------------------------------------------------------------------------
# THE Fixture BUILDERS. `ParamArg(slot, dtype, size, name, addrspace, device)`.
# ---------------------------------------------------------------------------

def pr_pa(slot: U32, name: String, dev: U32) -> O.ParamArg:
  O.ParamArg{slot, S.int32(), None{}, Some{name}, S.AGlobal{},
    Some{S.D1{dev}}, False{}, None{}, None{}, False{}, None{}, None{}}

def pr_buf(+ar: O.Arena, slot: U32, size: U32, name: String, dev: U32) -> O.Found:
  O.UOp.new.param(ar, O.OpsBUFFER{}, Some{size}, O.AParam{pr_pa(slot, name, dev)}, O.TNone{})

def pr_c1(+ar: O.Arena, v: U32) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(v)}}, O.TNone{})

def pr_range(+ar: O.Arena, n: U32, ax: U32) -> O.Found:
  +z = pr_c1(ar, n)
  O.UOp.new.shp(O.Found.ar(z), O.OpsRANGE{}, [O.Found.i(z)], O.ARange{[ax], O.AXIS_WEAK{}}, O.TNone{}, 0)

# `as_shape`'s tuple form (ops.py:811): a STACK of CONSTs, one arena step per dim.
def pr_shp1(+ar: O.Arena, a: U32) -> O.Found:
  +z = pr_c1(ar, a)
  O.UOp.new(O.Found.ar(z), O.OpsSTACK{}, [O.Found.i(z)], O.ANone{}, O.TNone{})

def pr_shp2(+ar: O.Arena, a: U32, b: U32) -> O.Found:
  +z = pr_c1(ar, a)
  +y = pr_c1(O.Found.ar(z), b)
  O.UOp.new(O.Found.ar(y), O.OpsSTACK{}, [O.Found.i(z), O.Found.i(y)], O.ANone{}, O.TNone{})

def pr_mov3(ar: O.Arena, op: O.Op, +x: O.Found, +o: O.Found, +s: O.Found) -> O.Found:
  O.UOp.new(ar, op, [O.Found.i(x), O.Found.i(o), O.Found.i(s)], O.ANone{}, O.TNone{})

def pr_pad(ar: O.Arena, +x: O.Found, +o: O.Found, +s: O.Found) -> O.Found:
  pr_mov3(ar, O.OpsPAD{}, x, o, s)

def pr_reshape(ar: O.Arena, +x: O.Found, +s: O.Found) -> O.Found:
  O.UOp.new(ar, O.OpsRESHAPE{}, [O.Found.i(x), O.Found.i(s)], O.ANone{}, O.TNone{})

def pr_expand(ar: O.Arena, +x: O.Found, +s: O.Found) -> O.Found:
  O.UOp.new(ar, O.OpsEXPAND{}, [O.Found.i(x), O.Found.i(s)], O.ANone{}, O.TNone{})

# AND THE ORDER IS IN `src[1]` -- UPSTREAM's `_mop` (`ops.py:784,790-791`)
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

# ---------------------------------------------------------------------------
# `walk_mop` -- prepare.py:40-43.
#
#   if u.op in GroupOp.Movement or u.op in {INDEX, UNSHARD, BITCAST}: return walk_mop(u.src[0])
#   if u.op is AFTER and (b:=walk_mop(u.src[0])) is not u.src[0]: return b.after(*u.src[1:])
#   return u
#
# THE DESCENT AND THE REBUILD ARE TWO RECURSIONS, NOT A MUTUAL PAIR: the spine is a walk over
# `budget` steps that COLLECTS the nodes it passed (inner-first), and the rebuild is the right
# fold over that list. The `is not u.src[0]` identity is `pr_wm_arm`'s AFTER arm.
# ---------------------------------------------------------------------------

type WmSp is Data:
  WmSp{ar: O.Arena, me: U32, acc: List<&2, U32>, done: Bool}

type WmA is Data:
  WmA{ar: O.Arena, ans: U32}

def pr_wm_extra(+op: O.Op) -> Bool:
  O.op_in([O.OpsINDEX{}, O.OpsUNSHARD{}, O.OpsBITCAST{}], op)

def pr_wm_hop(+op: O.Op) -> Bool: Bool.or(O.GroupOp.movement(op), pr_wm_extra(op))

# the two ops the walk DESCENDS through: the hop set, plus AFTER itself.
def pr_wm_more(+ar: O.Arena, +me: U32) -> Bool:
  Bool.or(pr_wm_hop(O.Node.op(O.Arena.node(ar, me))), O.eq_op(O.Node.op(O.Arena.node(ar, me)), O.OpsAFTER{}))

def pr_wm_src0(+ar: O.Arena, +me: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, me)), U32.to_nat(0)), 0)

def pr_wm_step(more: Bool, +ar: O.Arena, +me: U32, +acc: List<&2, U32>) -> WmSp:
  match more:
    case True{} : WmSp{ar, pr_wm_src0(ar, me), me <> acc, False{}}
    case False{}: WmSp{ar, me, me <> acc, True{}}

def pr_wm_spine(fuel: Nat, +st: WmSp) -> List<&2, U32>:
  match fuel:
    case 0n:
      match st:
        case WmSp{ar, me, acc, done}:
          match done:
            case True{}: acc
            case False{}: me <> acc
    case 1n+p:
      match st:
        case WmSp{ar, me, acc, done}:
          match done:
            case True{}: acc
            case False{}: pr_wm_spine(p, pr_wm_step(pr_wm_more(ar, me), ar, me, acc))

# `*u.src[1:]` reads the tail from index 1 (`pr_wm_mk`), and the AFTER arm fires only when the
# rebuilt src[0] MOVED -- which is why the rebuild is a thunk and not a `Bool.pick`.
def pr_wm_mk(+ar: O.Arena, +b: U32, +n: U32) -> WmA:
  +f = O.UOp.new(ar, O.OpsAFTER{}, b <> O.Arena.src_from(ar, n, 1), O.ANone{}, O.TNone{})
  WmA{O.Found.ar(f), O.Found.i(f)}

def pr_wm_arm(+n: U32, +a: WmA) -> WmA:
  match a:
    case WmA{ar, ans}:
      H.if_lazy(&2, WmA, O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsAFTER{}),
        u => H.if_lazy(&2, WmA, U32.is_eq(ans, pr_wm_src0(ar, n)),
                        u => WmA{ar, n}, u => pr_wm_mk(ar, ans, n)),
        u => Bool.pick(WmA, pr_wm_hop(O.Node.op(O.Arena.node(ar, n))), WmA{ar, ans}, WmA{ar, n}))

def pr_wm_fold(+ns: List<&2, U32>, +a: WmA) -> O.Found:
  match ns a:
    case Nil{} WmA{ar, ans}: O.Found{ar, ans}
    case n <> t _: pr_wm_fold(t, pr_wm_arm(n, a))

def pr_wm_all(fuel: Nat, +st: WmSp) -> O.Found:
  match st:
    case WmSp{ar, me, acc, done}:
      pr_wm_fold(pr_wm_spine(fuel, WmSp{ar, me, acc, done}), WmA{ar, me})

# Was the answer `u.src[0]`? Only an AFTER input HAS one, so the arm is the whole row.
def pr_wm_wmx(+ar: O.Arena, +self: U32, b: U32) -> String:
  H.if_lazy(&2, String, O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsAFTER{}),
    u => Bool.pick(String, U32.is_eq(b, pr_wm_src0(ar, self)), "1", "0"), u => "-1")
