# gates/fixtures/indexing.bend -- the instrument moved out of `tinybendygrad/codegen/indexing.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/codegen/indexing.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/uop/ops.bend as O
import ./../../tinybendygrad/uop/fold.bend as F
import ./../../tinybendygrad/LAWS/spec.bend as S

def IxCtx.ridx(x: P.IxCtx) -> U32:
  match x:
    case P.IxCtx{rmap, nrem, rngm, ridx}: ridx

def ix_ds_n(+ar: O.Arena, +op: O.Op, i: U32) -> U32:
  Bool.pick(U32, (P.ix_ds_zero(op)), 0, U32.from_nat(List.length(&2, U32, P.ix_ds_take((P.ix_ds_one(op)), (O.Node.src(O.Arena.node(ar, i)))))))

def ix_axis_ids.of(arg: O.Arg, op: O.Op) -> Maybe<&2, List<&2, U32>>:
  match arg op:
    case O.ARange{ids, at} O.OpsRANGE{}: Some{ids}
    case _ _: None{}

def ix_axis_at.of(arg: O.Arg, op: O.Op) -> Maybe<&2, O.AxisType>:
  match arg op:
    case O.ARange{ids, at} O.OpsRANGE{}: Some{at}
    case _ _: None{}

def ix_rng_id(+ar: O.Arena, +i: U32) -> List<&2, U32>:
  Maybe.default(&2, List<&2, U32>, (ix_axis_ids.of(O.Node.arg(O.Arena.node(ar, i)), O.Node.op(O.Arena.node(ar, i)))), Nil{})

def ix_rng_at(+ar: O.Arena, +i: U32) -> O.AxisType:
  Maybe.default(&2, O.AxisType, (ix_axis_at.of(O.Node.arg(O.Arena.node(ar, i)), O.Node.op(O.Arena.node(ar, i)))), O.AXIS_LOOP{})

def ix_mv_is_movement(op: O.Op) -> Bool: O.GroupOp.movement(op)

def ix_nr_through(ar: O.Arena, +i: U32, ridx: U32) -> U32:
  Bool.pick(U32, O.eq_op(O.Node.op(O.Arena.node(ar, i)), O.OpsRANGE{}), i, ridx)

def ix_new_range(+ctx: P.IxCtx, +ar: O.Arena, +s: U32, at: O.AxisType) -> O.Found:
  P.ix_nr_pick(U32.is_eq(s, 1), at, ar, s, IxCtx.ridx(ctx))

def ix_nr_next(+ridx: U32, one: Bool) -> U32: Bool.pick(U32, one, ridx, U32.add(ridx, 1))

def ix_cbis_one.lst(+hit: Bool, +xs: List<&2, O.Op>, op: O.Op) -> Bool:
  match xs:
    case Nil{}: False{}
    case x <> t: Bool.pick(Bool, hit, True{}, ix_cbis_one.lst(hit, t, op))

def ix_rmap_get.go(+es: List<&2, P.IxReal>, +k: U32, acc: Maybe<&2, P.IxReal>) -> Maybe<&2, P.IxReal>:
  match es:
    case Nil{}: acc
    case e <> t: ix_rmap_get.go(t, k, Bool.pick(Maybe<&2, P.IxReal>, U32.is_eq(P.IxReal.n(e), k), Some{e}, acc))

def grm_table() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{0, [O.OpsCALL{}], Nil{}},
             O.PMEntry{1, [O.OpsSTORE{}], Nil{}},
             O.PMEntry{2, [O.OpsMSELECT{}, O.OpsMSTACK{}], Nil{}},
             O.PMEntry{3, [O.OpsSTORE{}], Nil{}}]}

def par_table() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{0, [O.OpsREDUCE{}], Nil{}},
             O.PMEntry{1, [O.OpsPAD{}], Nil{}},
             O.PMEntry{2, [O.OpsSTACK{}], Nil{}},
             O.PMEntry{3, Nil{}, Nil{}},
             O.PMEntry{4, [O.OpsEXPAND{}, O.OpsPAD{}, O.OpsPERMUTE{}, O.OpsRESHAPE{}, O.OpsSHRINK{}], Nil{}}]}

def pfd_table() -> O.PMEntrys: O.PMEntrys{[O.PMEntry{0, [O.OpsSTAGE{}], Nil{}}]}

def ix_show_u.go(+xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t: ix_show_u.go(t, List.append(&2, String, acc, [U32.show(x)]))

def ix_str(+xs: List<&2, String>) -> String: String.join(xs, ",")

def ix_show_u(+xs: List<&2, U32>) -> String: ix_str(ix_show_u.go(xs, Nil{}))

def ix_show_ids.go(+ar: O.Arena, +ss: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}: acc
    case s <> t: ix_show_ids.go(ar, t, List.append(&2, String, acc, [Bool.pick(String, (O.eq_op(O.Node.op(O.Arena.node(ar, s)), O.OpsRANGE{})), String.concat(["R", ix_show_u(ix_rng_id(ar, s))]), O.Ops.name.of(O.Node.op(O.Arena.node(ar, s))))]))

def ix_show_ids(+ar: O.Arena, +ss: List<&2, U32>) -> String:
  ix_str(ix_show_ids.go(ar, ss, Nil{}))

def ix_at_str.go(+ar: O.Arena, +ss: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}: acc
    case s <> t: ix_at_str.go(ar, t, List.append(&2, String, acc, [Bool.pick(String, (O.eq_op(O.Node.op(O.Arena.node(ar, s)), O.OpsRANGE{})), O.AxisType.name(ix_rng_at((ar), (s))), "?")]))

def ix_at_str(+ar: O.Arena, +ss: List<&2, U32>) -> String:
  String.join(ix_at_str.go(ar, ss, Nil{}), "|")

def ix_g3.at2(op: O.Op, +a0: O.Found, +a1: O.Found) -> O.Found:
  +a2 = O.UOp.new(O.Found.ar(a1), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(2)}}, O.TNone{})
  O.UOp.new(O.Found.ar(a2), op, [O.Found.i(a0), O.Found.i(a1), O.Found.i(a2)], O.ANone{}, O.TNone{})

def ix_g3.at(op: O.Op, +a0: O.Found) -> O.Found:
  +a1 = O.UOp.new(O.Found.ar(a0), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  ix_g3.at2(op, a0, a1)

def ix_g3(op: O.Op) -> O.Found:
  ix_g3.at(op, O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32((0))}}, O.TNone{}))

def IxFixture.rs(r: P.IxFixture) -> List<&2, U32>:
  match r:
    case P.IxFixture{ar, rs}: rs

def ix_rngs.go(n: Nat, +ar: O.Arena, +base: U32, +k: Nat, acc: List<&2, U32>) -> P.IxFixture:
  match n:
    case 0n: P.IxFixture{ar, acc}
    case 1n+p:
      +c = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(U32.add(base, 4))}}, O.TNone{})
      +r = O.UOp.new.shp(O.Found.ar(c), O.OpsRANGE{}, [O.Found.i(c)], O.ARange{[U32.add(base, U32.from_nat(k))], O.AXIS_LOOP{}}, O.TNone{}, 0)
      ix_rngs.go(p, O.Found.ar(r), base, Nat.add(k, 1n), List.append(&2, U32, acc, [O.Found.i(r)]))

def ix_rngs(n: U32, base: U32) -> P.IxFixture:
  ix_rngs.go(U32.to_nat(n), O.Arena.empty(), base, 0n, Nil{})

def ix_ops_str.go(+ops: List<&2, O.Op>, +acc: List<&2, String>) -> List<&2, String>:
  match ops:
    case Nil{}: acc
    case o <> t: ix_ops_str.go(t, List.append(&2, String, acc, [O.Ops.name.of(o)]))

def ix_ops_str(+ops: List<&2, O.Op>) -> String:
  ix_str(ix_ops_str.go(ops, Nil{}))

def IxMv.ids(m: P.IxMv) -> List<&2, String>:
  match m:
    case P.IxMv{ids, ats}: ids

def IxMv.ats(m: P.IxMv) -> List<&2, String>:
  match m:
    case P.IxMv{ids, ats}: ats

def ix_mv_put(isnew: Bool, k: U32, new: String, +m: P.IxMv) -> P.IxMv:
  match isnew:
    case True{}:
      P.IxMv{List.append(&2, String, IxMv.ids(m), [new]), List.append(&2, String, IxMv.ats(m), ["?"])}
    case False{}:
      P.IxMv{List.append(&2, String, IxMv.ids(m), [String.concat(["R", U32.show(k)])]), List.append(&2, String, IxMv.ats(m), ["LOOP"])}

def ix_mv_walk.go(+fs: List<&2, U32>, +new: String, +k: Nat, +m: P.IxMv) -> P.IxMv:
  match fs:
    case Nil{}: m
    case f <> t: ix_mv_walk.go(t, new, Nat.add(k, 1n), ix_mv_put(Bool.not(U32.is_zero(f)), U32.from_nat(k), new, m))

def ix_mv_walk(+fs: List<&2, U32>, +new: String) -> P.IxMv:
  ix_mv_walk.go(fs, new, 0n, P.IxMv{Nil{}, Nil{}})

def ix_mv_adds.go(+fs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match fs:
    case Nil{}: acc
    case f <> t: ix_mv_adds.go(t, List.append(&2, String, acc, [U32.show(f)]))

def ix_mv_adds(+fs: List<&2, U32>) -> String: ix_str(ix_mv_adds.go(fs, Nil{}))

def ix_mv_shrink_flags.go(+offs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match offs:
    case Nil{}: acc
    case o <> t: ix_mv_shrink_flags.go(t, List.append(&2, U32, acc, [Bool.to_u32(Bool.not(U32.is_zero((o))))]))

def ix_mv_shrink_flags(+offs: List<&2, U32>) -> List<&2, U32>: ix_mv_shrink_flags.go(offs, Nil{})

def ix_mv_flip_flags.go(+fs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match fs:
    case Nil{}: acc
    case f <> t: ix_mv_flip_flags.go(t, List.append(&2, U32, acc, [Bool.to_u32(Bool.not(U32.is_zero((f))))]))

def ix_mv_flip_flags(+fs: List<&2, U32>) -> List<&2, U32>: ix_mv_flip_flags.go(fs, Nil{})

def ix_pad_k(offs: List<&2, U32>, szs: List<&2, U32>, shs: List<&2, U32>, +k: Nat) -> Bool:
  Bool.and(U32.is_eq((Maybe.default(&2, U32, List.get(&2, U32, szs, k), 0)), (Maybe.default(&2, U32, List.get(&2, U32, shs, k), 0))), U32.is_zero((Maybe.default(&2, U32, List.get(&2, U32, offs, k), 0))))

def ix_pad_flags.go(n: Nat, +k: Nat, +offs: List<&2, U32>, +szs: List<&2, U32>, +shs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: ix_pad_flags.go(p, Nat.add(k, 1n), offs, szs, shs, List.append(&2, U32, acc, [Bool.to_u32(Bool.not(ix_pad_k(offs, szs, shs, k)))]))

def ix_pad_flags(+offs: List<&2, U32>, +szs: List<&2, U32>, +shs: List<&2, U32>) -> List<&2, U32>:
  ix_pad_flags.go(U32.to_nat(U32.from_nat(List.length(&2, U32, szs))), 0n, offs, szs, shs, Nil{})

def ix_pad_noops.go(n: Nat, +k: Nat, +offs: List<&2, U32>, +szs: List<&2, U32>, +shs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+p: ix_pad_noops.go(p, Nat.add(k, 1n), offs, szs, shs, List.append(&2, String, acc, [U32.show(Bool.to_u32(ix_pad_k(offs, szs, shs, k)))]))

def ix_pad_noops(+offs: List<&2, U32>, +szs: List<&2, U32>, +shs: List<&2, U32>) -> String:
  ix_str(ix_pad_noops.go(U32.to_nat(U32.from_nat(List.length(&2, U32, szs))), 0n, offs, szs, shs, Nil{}))

def ix_mk_u.go(n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: ix_mk_u.go(p, List.append(&2, U32, acc, [0]))

def ix_mk_u(n: U32) -> List<&2, U32>: ix_mk_u.go(U32.to_nat(n), Nil{})

def ix_mv_reshape_1d(+f: P.IxFixture) -> Bool: U32.is_eq(U32.from_nat(List.length(&2, U32, IxFixture.rs(f))), 1)

def ix_ss_chain.go(n: Nat, +i: U32, +hi: U32, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+p:
      ix_ss_chain.go(p, U32.add(i, 1), hi, List.append(&2, String, acc, [String.concat(["E", U32.show(U32.sub(hi, U32.add(i, 1)))])]))

def ix_ss_leaf(lo: U32, +hi: U32) -> String:
  String.concat([String.join(ix_ss_chain.go(U32.to_nat(U32.sub(hi, lo)), 0, hi, Nil{}), "|"), String.concat(["|r", U32.show(U32.sub((hi), 1))])])
