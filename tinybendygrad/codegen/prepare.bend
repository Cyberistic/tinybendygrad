

# W1. `graph_rewrite` -- ops.py:1851 symbol=graph_rewrite, called FOUR TIMES at prepare.py:280-283.
import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F


def len_u32(xs: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, xs))

def show_u32.go(+xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t: show_u32.go(t, List.append(&2, String, acc, [U32.show(x)]))

def show_u32(+xs: List<&2, U32>) -> String: String.join(show_u32.go(xs, Nil{}), ",")

def ops_str.go(+xs: List<&2, O.Op>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t: ops_str.go(t, List.append(&2, String, acc, [O.Ops.name.of(x)]))

def ops_str(+xs: List<&2, O.Op>) -> String: String.join(ops_str.go(xs, Nil{}), ",")

def len_ops(xs: List<&2, O.Op>) -> U32: U32.from_nat(List.length(&2, O.Op, xs))

def pr_sint_str(neg: Bool, +lo: U32) -> String:
  Bool.pick(String, neg, String.concat(["-", U32.show(lo)]), U32.show(lo))

def sint_str.go(s: O.Sint) -> String:
  match s:
    case O.SI{+i}: pr_sint_str(H.i64_is_neg(i), H.lo32(i))
    case O.SU{u}: U32.show(u)

def show_sints.go(+xs: List<&2, O.Sint>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t: show_sints.go(t, List.append(&2, String, acc, [sint_str.go(x)]))

def shape_str.go(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> String:
  match m:
    case Some{Some{xs}}: String.join(show_sints.go(xs, Nil{}), "x")
    case Some{None{}}: "ERR"
    case None{}: "ERR"

def shape_str(+ar: O.Arena, +tb: F.Table, +self: U32) -> String:
  shape_str.go(F.fold.shape(ar, tb, self))

def src_ops.go(+ar: O.Arena, +self: U32, ns: List<&2, Nat>, acc: List<&2, O.Op>) -> List<&2, O.Op>:
  match ns:
    case Nil{}: acc
    case n <> t:
      src_ops.go(ar, self, t, List.append(&2, O.Op, acc, [O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(U32.from_nat(n))), 0)))]))

def topo_ops.go(+ar: O.Arena, +tb: F.Table, +ns: List<&2, U32>, acc: List<&2, O.Op>) -> List<&2, O.Op>:
  match ns:
    case Nil{}: acc
    case n <> t: topo_ops.go(ar, tb, t, List.append(&2, O.Op, acc, [O.Node.op(O.Arena.node(ar, n))]))

def topo_ops(+ar: O.Arena, +tb: F.Table, +ns: List<&2, U32>) -> List<&2, O.Op>:
  topo_ops.go(ar, tb, ns, Nil{})

def dt_name(d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}: nm

def dt_name.of(m: Maybe<&2, S.Dt>) -> String:
  match m:
    case Some{d}: dt_name(d)
    case None{}: "ERR"

def pr_c(v: U32) -> O.Found: O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(v)}}, O.TNone{})

# `ParamArg(slot, dtype, size, name, addrspace, device)` -- ops.py:696 read

def pr_pa(slot: U32, name: String, dev: U32) -> O.ParamArg:
  O.ParamArg{slot, S.int32(), None{}, Some{name}, S.AGlobal{},
    Some{S.D1{dev}}, False{}, None{}, None{}, False{}, None{}, None{}}

def pr_buf(+ar: O.Arena, slot: U32, size: U32, name: String, dev: U32) -> O.Found:
  O.UOp.new.param(ar, O.OpsBUFFER{}, Some{size}, O.AParam{pr_pa(slot, name, dev)}, O.TNone{})

def pr_range(+ar: O.Arena, n: U32, ax: U32) -> O.Found:
  +z = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(n)}}, O.TNone{})
  O.UOp.new.shp(O.Found.ar(z), O.OpsRANGE{}, [O.Found.i(z)], O.ARange{[ax], O.AXIS_WEAK{}}, O.TNone{}, 0)

def pr_c1(+ar: O.Arena, v: U32) -> O.Found: O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(v)}}, O.TNone{})

# `UOp(Ops.STACK, src=(CONST(a), CONST(b)))` is `as_shape`'s tuple form (ops.py:811)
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

def pr_shrink(ar: O.Arena, +x: O.Found, +o: O.Found, +s: O.Found) -> O.Found:
  pr_mov3(ar, O.OpsSHRINK{}, x, o, s)

def pr_reshape(ar: O.Arena, +x: O.Found, +s: O.Found) -> O.Found:
  O.UOp.new(ar, O.OpsRESHAPE{}, [O.Found.i(x), O.Found.i(s)], O.ANone{}, O.TNone{})

def pr_expand(ar: O.Arena, +x: O.Found, +s: O.Found) -> O.Found:
  O.UOp.new(ar, O.OpsEXPAND{}, [O.Found.i(x), O.Found.i(s)], O.ANone{}, O.TNone{})

# AND THE ORDER IS IN `src[1]` -- UPSTREAM's `_mop` (`ops.py:784,790-791`)
def pr_perm(ar: O.Arena, +x: O.Found, +a: U32, b: U32) -> O.Found:
  +sk = O.shape_arg_found(ar, [a, b])
  O.UOp.new(O.Found.ar(sk), O.OpsPERMUTE{}, [O.Found.i(x), O.Found.i(sk)], O.ANone{}, O.TNone{})

# `ops.py:621` is `src=(self,)+src` and `ops.py:619` is `src=(self,)+src`, so the
def pr_end(ar: O.Arena, +x: O.Found) -> O.Found:
  O.UOp.new(ar, O.OpsEND{}, [O.Found.i(x)], O.ANone{}, O.TNone{})

def pr_after(ar: O.Arena, +self: O.Found, +e: O.Found) -> O.Found:
  O.UOp.new(ar, O.OpsAFTER{}, [O.Found.i(self), O.Found.i(e)], O.ANone{}, O.TNone{})

def pr_alu2(ar: O.Arena, op: O.Op, +a: O.Found, +b: O.Found) -> O.Found:
  O.UOp.new(ar, op, [O.Found.i(a), O.Found.i(b)], O.ANone{}, O.TNone{})

def pr_store(ar: O.Arena, +d: O.Found, +v: O.Found) -> O.Found:
  O.UOp.new(ar, O.OpsSTORE{}, [O.Found.i(d), O.Found.i(v)], O.ANone{}, O.TNone{})

def pr_sink(+a: O.Found) -> O.Found: O.UOp.new(O.Found.ar(a), O.OpsSINK{}, [O.Found.i(a)], O.ANone{}, O.TNone{})

# OWN `PatternMatcher` objects: `pat.op` IS `pdict`'s key (ops.py:1598) and

def braced(+rej: List<&2, O.Op>) -> String: String.concat(["{", ops_str(rej), "}"])

def pr_pd_str(b: Bool, k: Nat) -> List<&2, String>:
  match b:
    case True{}: [U32.show(U32.from_nat(k))]
    case False{}: Nil{}

def pr_pd_go(+es: List<&2, O.PMEntry>, +k: Nat, +op: O.Op, acc: List<&2, String>) -> List<&2, String>:
  match es:
    case Nil{}: acc
    case e <> t:
      pr_pd_go(t, Nat.add(k, 1n), op,
        List.append(&2, String, acc, pr_pd_str(O.op_in(O.PMEntry.ops(e), op), k)))

def pr_wm_is(op: O.Op, want: O.Op) -> Bool: O.eq_op(op, want)

def pr_wm_extra(+op: O.Op) -> Bool:
  Bool.or(Bool.or(pr_wm_is(op, O.OpsINDEX{}), pr_wm_is(op, O.OpsUNSHARD{})),
          pr_wm_is(op, O.OpsBITCAST{}))

def pr_wm_hop(+op: O.Op) -> Bool: Bool.or(O.GroupOp.movement(op), pr_wm_extra(op))

type WmSp is Data:
  WmSp{ar: O.Arena, me: U32, acc: List<&2, U32>, done: Bool}

def WmSp.ar(st: WmSp) -> O.Arena:
  match st:
    case WmSp{ar, me, acc, done}: ar

def WmSp.me(st: WmSp) -> U32:
  match st:
    case WmSp{ar, me, acc, done}: me

def WmSp.acc(st: WmSp) -> List<&2, U32>:
  match st:
    case WmSp{ar, me, acc, done}: acc

def WmSp.done(st: WmSp) -> Bool:
  match st:
    case WmSp{ar, me, acc, done}: done

def pr_wm_pre(+me: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, [me], acc)

def pr_wm_push.of(+ar: O.Arena, +me: U32, +acc: List<&2, U32>, +done: Bool) -> WmSp:
  WmSp{ar, me, pr_wm_pre(me, acc), done}

def pr_wm_push(+st: WmSp) -> WmSp:
  pr_wm_push.of(WmSp.ar(st), WmSp.me(st), WmSp.acc(st), WmSp.done(st))

def pr_wm_step.go.of(+ar: O.Arena, +me: U32, +acc: List<&2, U32>) -> WmSp:
  WmSp{ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, me)), U32.to_nat(0)), 0), pr_wm_pre(me, acc), False{}}

def pr_wm_step.go(+st: WmSp) -> WmSp:
  pr_wm_step.go.of(WmSp.ar(st), WmSp.me(st), WmSp.acc(st))

def pr_wm_step.end.of(+ar: O.Arena, +me: U32, +acc: List<&2, U32>, +done: Bool) -> WmSp:
  WmSp{ar, me, pr_wm_pre(me, acc), True{}}

def pr_wm_step.end(+st: WmSp) -> WmSp:
  pr_wm_step.end.of(WmSp.ar(st), WmSp.me(st), WmSp.acc(st), WmSp.done(st))

def pr_wm_more(+ar: O.Arena, +me: U32) -> Bool:
  Bool.or(pr_wm_hop(O.Node.op(O.Arena.node(ar, me))), O.eq_op(O.Node.op(O.Arena.node(ar, me)), O.OpsAFTER{}))

def pr_wm_step(more: Bool, +st: WmSp) -> WmSp:
  match more:
    case True{}: pr_wm_step.go(st)
    case False{}: pr_wm_step.end(st)

def pr_wm_turn.of(done: Bool, +st: WmSp) -> WmSp:
  match done:
    case True{}: st
    case False{}: pr_wm_step(pr_wm_more(WmSp.ar(st), WmSp.me(st)), st)

def pr_wm_turn(+st: WmSp) -> WmSp: pr_wm_turn.of(WmSp.done(st), st)

def pr_wm_last.of(done: Bool, +st: WmSp) -> List<&2, U32>:
  match done:
    case True{}: WmSp.acc(st)
    case False{}: WmSp.acc(pr_wm_push(st))

def pr_wm_last(+st: WmSp) -> List<&2, U32>: pr_wm_last.of(WmSp.done(st), st)

def pr_wm_spine(+ns: List<&2, Nat>, st: WmSp) -> List<&2, U32>:
  match ns:
    case Nil{}: pr_wm_last(st)
    case _ <> t: pr_wm_spine(t, pr_wm_turn(st))

type WmA is Data:
  WmA{ar: O.Arena, ans: U32}

def WmA.ar(a: WmA) -> O.Arena:
  match a:
    case WmA{ar, ans}: ar

def WmA.ans(a: WmA) -> U32:
  match a:
    case WmA{ar, ans}: ans

def WmA.of(+ar: O.Arena, +ans: U32) -> WmA: WmA{ar, ans}

def pr_wm_keep(hop: Bool, +n: U32, a: WmA) -> WmA:
  match hop:
    case True{}: a
    case False{}: WmA.of(WmA.ar(a), n)

def pr_wm_mk.of(+f: O.Found) -> WmA: WmA.of(O.Found.ar(f), O.Found.i(f))

def pr_wm_mk(+ar: O.Arena, +b: U32, +n: U32) -> WmA:
  pr_wm_mk.of(O.UOp.new(ar, O.OpsAFTER{},
    List.append(&2, U32, [b], O.Arena.src_from(ar, n, 1)), O.ANone{}, O.TNone{}))

def pr_wm_keep_a(changed: Bool, +ar: O.Arena, +n: U32, +b: U32) -> WmA:
  match changed:
    case True{}: WmA.of(ar, n)
    case False{}: pr_wm_mk(ar, b, n)

def pr_wm_after.of(+ar: O.Arena, +b: U32, s0: U32, +n: U32) -> WmA:
  pr_wm_keep_a(U32.is_eq(b, s0), ar, n, b)

def pr_wm_after(+n: U32, +a: WmA) -> WmA:
  pr_wm_after.of(WmA.ar(a), WmA.ans(a), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(WmA.ar(a), n)), U32.to_nat(0)), 0), n)

def pr_wm_keep.of(hop: Bool, isafter: Bool, +n: U32, +a: WmA) -> WmA:
  match isafter:
    case True{}: pr_wm_after(n, a)
    case False{}: pr_wm_keep(hop, n, a)

def pr_wm_arm(+n: U32, +a: WmA) -> WmA:
  pr_wm_keep.of(pr_wm_hop(O.Node.op(O.Arena.node(WmA.ar(a), n))), O.eq_op(O.Node.op(O.Arena.node(WmA.ar(a), n)), O.OpsAFTER{}), n, a)

def pr_wm_fold(+ns: List<&2, U32>, a: WmA) -> WmA:
  match ns:
    case Nil{}: a
    case n <> t: pr_wm_fold(t, pr_wm_arm(n, a))

def pr_wm_all.of(+a: WmA) -> O.Found: O.Found{WmA.ar(a), WmA.ans(a)}

def pr_wm_all(fuel: Nat, +st: WmSp) -> O.Found:
  pr_wm_all.of(pr_wm_fold(pr_wm_spine(List.range(fuel), st), WmA.of(WmSp.ar(st), WmSp.me(st))))

type WMI is Data:
  WMI{nm: String, i: U32}

type WMF is Data:
  WMF{fx: F.Folded, items: List<&2, WMI>}

def pr_wm_wmx.yes(b: U32, s0: U32) -> String: Bool.pick(String, U32.is_eq(b, s0), "1", "0")

def pr_wm_wmx.of(isafter: Bool, +ar: O.Arena, +self: U32, b: U32) -> String:
  match isafter:
    case True{}: pr_wm_wmx.yes(b, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))
    case False{}: "-1"

def pr_wm_wmx(+ar: O.Arena, +self: U32, b: U32) -> String:
  pr_wm_wmx.of(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsAFTER{}), ar, self, b)
