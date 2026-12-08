# gates/fixtures/linearizer.bend -- the instrument moved out of `tinybendygrad/codegen/late/linearizer.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/codegen/late/linearizer.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/uop/ops.bend as O
import ./../../tinybendygrad/uop/fold.bend as F
import ./../../tinybendygrad/codegen/kernel.bend as KER

def u32s(t: Nat) -> List<&2, U32>:
  P.range_tuple.go(t, 0, Nil{})

def lt_po_op(+op: O.Op) -> U32:
  P.lt_po.w1(False{}, P.lt_is_bufalloc(op), P.lt_is_store(op), P.lt_is_load(op),
           P.lt_is_param(op), P.lt_is_range(op), P.lt_is_exit(op))

def LtKey.ex(x: P.LtKey) -> U32:
  match x:
    case P.LtKey{k, i, rc, ex}: ex

def LtKey.rc(x: P.LtKey) -> U32:
  match x:
    case P.LtKey{k, i, rc, ex}: rc

def lt_lst_call() -> List<&2, U32>:
  [9, 1, 2, 11, 20, 21]

def lt_vm_lst() -> List<&2, U32>:
  [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 3, 0, 1, 15, 0, 0, 0]

def lt_vm_call() -> List<&2, U32>:
  [0, 0, 0, 0, 0, 0]

def lt_u32s.go(xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}   : acc
    case v <> +r : lt_u32s.go(r, List.append(&2, String, acc, [U32.show(v)]))

def lt_u32s(xs: List<&2, U32>) -> String:
  String.join(lt_u32s.go(xs, Nil{}), " ")

def lt_srcs(+ar: O.Arena, ix: List<&2, U32>) -> String:
  String.join(P.lt_srcs.go(ar, ix, Nil{}), " ")

def lt_pos.of(ix: List<&2, U32>, +u: U32, +n: U32, missing: U32) -> U32:
  match ix:
    case Nil{}   : missing
    case v <> +r : Bool.pick(U32, U32.is_eq(v, u), n, lt_pos.of(r, u, U32.add(n, 1), missing))

def lt_epos.go(+ix: List<&2, U32>, +ar: O.Arena, xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}   : acc
    case s <> +r : lt_epos.go(ix, ar, r, List.append(&2, String, acc, [U32.show(lt_pos.of((ix), (s), 0, 4294967295))]))

def lt_edg.go(+ix: List<&2, U32>, rest: List<&2, U32>, +ar: O.Arena, +n: U32,
              +acc: List<&2, String>) -> List<&2, String>:
  match rest:
    case Nil{}   : acc
    case u <> +r : lt_edg.go(ix, r, ar, U32.add(n, 1),
                 List.append(&2, String, acc, [String.concat([U32.show(n), ":", String.join(lt_epos.go((ix), (ar), (O.Arena.src_without_body(ar, u)), Nil{}), " ")])]))

def lt_edg(+ar: O.Arena, +ix: List<&2, U32>) -> String:
  String.join(lt_edg.go(ix, ix, ar, 0, Nil{}), " ")

def lt_srt() -> List<&2, P.LtKey>:
  +k: KER.K = P.lt_fix()
  P.lt_sorted(P.lt_keys(F.Folded.ar(KER.K.fx(k)), P.lt_lst(), lt_vm_lst()))

def lt_srt_call() -> List<&2, P.LtKey>:
  +k: KER.K = P.lt_fix()
  P.lt_sorted(P.lt_keys(F.Folded.ar(KER.K.fx(k)), lt_lst_call(), lt_vm_call()))

def lt_ix_len() -> U32:
  +k: KER.K = P.lt_fix()
  U32.from_nat(P.nlen(KER.K.ix(k)))

def lt_ix() -> String:
  +k: KER.K = P.lt_fix()
  lt_u32s(KER.K.ix(k))

def lt_rc_nil() -> U32:
  P.lt_rc(Nil{})

def lt_rc_1() -> U32:
  P.lt_rc([3])

def lt_rc_2() -> U32:
  P.lt_rc([3, 15])

def lt_rc_3() -> U32:
  P.lt_rc([1, 1, 4])

def lt_rc_max() -> U32:
  P.lt_rc([15, 15, 15, 15])

def lt_rc_big() -> U32:
  P.lt_rc([63, 63, 63])

def lt_po_buf(local: Bool) -> U32:

  P.lt_po.w5(local, True{})

def lt_po_param() -> U32:
  lt_po_op(O.OpsPARAM{})

def lt_po_bufl() -> U32:
  lt_po_buf(True{})

def lt_po_bufg() -> U32:
  lt_po_buf(False{})

def lt_po_load() -> U32:
  lt_po_op(O.OpsLOAD{})

def lt_po_store() -> U32:
  lt_po_op(O.OpsSTORE{})

def lt_po_range() -> U32:
  lt_po_op(O.OpsRANGE{})

def lt_po_end() -> U32:
  lt_po_op(O.OpsEND{})

def lt_po_backedge() -> U32:
  lt_po_op(O.OpsBACKEDGE{})

def lt_po_add() -> U32:
  lt_po_op(O.OpsADD{})

def lt_lin_srcs() -> String:
  lt_srcs(F.Folded.ar(KER.K.fx(P.lt_fix())), P.lt_lst())

def lt_lin_n() -> U32:
  U32.from_nat(P.nlen(P.lt_lst()))

def lt_vm_print(flat: List<&2, U32>) -> String:
  lt_u32s(flat)

def lt_lin_vm() -> String:
  lt_vm_print(lt_vm_lst())

def lt_lin_nkey.go(ix: List<&2, U32>, +i: U32, +srt: List<&2, P.LtKey>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ix:
    case Nil{}   : acc
    case v <> +r : lt_lin_nkey.go(r, U32.add(i, 1), srt,
                                 List.append(&2, U32, acc, [P.lt_nkey(srt, v)]))

def lt_lin_nkey() -> String:
  lt_u32s(lt_lin_nkey.go(P.lt_lst(), 0, lt_srt(), Nil{}))

def lt_ties.pair(+done: List<&2, P.LtKey>, +e: P.LtKey, n: U32) -> U32:
  match done:
    case Nil{}    : n
    case +d <> +r : lt_ties.pair(r, e, U32.add(n, P.b2u(U32.is_eq(P.LtKey.k(d), P.LtKey.k(e)))))

def lt_ties.go(srt: List<&2, P.LtKey>, +done: List<&2, P.LtKey>, n: U32) -> U32:
  match srt:
    case Nil{}   : n
    case +e <> r : lt_ties.go(r, List.append(&2, P.LtKey, done, [e]), lt_ties.pair(done, e, n))

def lt_lin_ties() -> U32:
  lt_ties.go(lt_srt(), Nil{}, 0)

def lt_srt_rc(srt: List<&2, P.LtKey>, +pos: U32) -> U32:
  match srt:
    case Nil{}     : 0
    case +e <> +r  : Bool.pick(U32, U32.is_zero(pos), LtKey.rc(e), lt_srt_rc(r, U32.sub(pos, 1)))

def lt_lin_u.p(+pre: String, pos: U32, +srt: List<&2, P.LtKey>, +k: KER.K, +v: U32) -> String:
  String.concat([String.concat([(pre), "_u", U32.show((pos))]), "=", O.Ops.name.of(O.Node.op(O.Arena.node(F.Folded.ar(KER.K.fx((k))), (v)))), " rc=", U32.show(lt_srt_rc(srt, P.lt_nkey(srt, v))),
                 " po=", U32.show(P.lt_po(F.Folded.ar(KER.K.fx(k)), v)),
                 " nk=", U32.show(P.lt_nkey(srt, v))])

def lt_lin_u.go(+pre: String, ix: List<&2, U32>, +pos: U32, +srt: List<&2, P.LtKey>, +k: KER.K,
                +acc: List<&2, String>) -> List<&2, String>:
  match ix:
    case Nil{}   : acc
    case v <> +r : lt_lin_u.go(pre, r, U32.add(pos, 1), srt, k,
                              List.append(&2, String, acc, [lt_lin_u.p(pre, pos, srt, k, v)]))

def lt_rows(+pre: String, +ix: List<&2, U32>, +srt: List<&2, P.LtKey>, +k: KER.K) -> IO(Unit):
  IO.print(String.join((lt_lin_u.go(pre, ix, 0, srt, k, Nil{})), "\n"))

def lt_linc_srcs() -> String:
  lt_srcs(F.Folded.ar(KER.K.fx(P.lt_fix())), lt_lst_call())

def lt_linc_n() -> U32:
  U32.from_nat(P.nlen(lt_lst_call()))

def lt_linc_vm() -> String:
  lt_vm_print(lt_vm_call())

def lt_lin_edg() -> String:
  lt_edg(F.Folded.ar(KER.K.fx(P.lt_fix())), P.lt_lst())

def lt_linc_edg() -> String:
  lt_edg(F.Folded.ar(KER.K.fx(P.lt_fix())), lt_lst_call())

def lt_linc_nkey() -> String:
  lt_u32s(lt_lin_nkey.go(lt_lst_call(), 0, lt_srt_call(), Nil{}))

def lt_linc_ties() -> U32:
  lt_ties.go(lt_srt_call(), Nil{}, 0)

def lt_linc_rows() -> IO(Unit):
  lt_rows("linc", P.linearize(F.Folded.ar(KER.K.fx(P.lt_fix())), lt_lst_call(), lt_vm_call(), 21),
          lt_srt_call(), P.lt_fix())

def lt_exmix.pair(+done: List<&2, P.LtKey>, +e: P.LtKey, n: U32) -> U32:
  match done:
    case Nil{}    : n
    case +d <> +r : lt_exmix.pair(r, e, U32.add(n, P.b2u(Bool.and(U32.is_eq(P.LtKey.k(d), P.LtKey.k(e)), Bool.xor(U32.is_eq(LtKey.ex(d), 4294967295), U32.is_eq(LtKey.ex(e), 4294967295))))))

def lt_exmix.go(walk: List<&2, P.LtKey>, +done: List<&2, P.LtKey>, n: U32) -> U32:
  match walk:
    case Nil{}   : n
    case +e <> +r : lt_exmix.go(r, List.append(&2, P.LtKey, done, [e]), lt_exmix.pair(done, e, n))

def lt_lin_exmix() -> U32:
  lt_exmix.go(lt_srt(), Nil{}, 0)

def lt_linc_exmix() -> U32:
  lt_exmix.go(lt_srt_call(), Nil{}, 0)

def lt_srt_idx.go(srt: List<&2, P.LtKey>, +acc: List<&2, U32>) -> List<&2, U32>:
  match srt:
    case Nil{}   : acc
    case e <> +r : lt_srt_idx.go(r, List.append(&2, U32, acc, [P.LtKey.i(e)]))

def lt_srt_idx() -> List<&2, U32>:
  lt_srt_idx.go(lt_srt(), Nil{})

def lt_srt_call_idx() -> List<&2, U32>:
  lt_srt_idx.go(lt_srt_call(), Nil{})

def se_dedup(ss: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}   : acc
    case +s <> +r : se_dedup(r, Bool.pick(List<&2, U32>, List.contains(U32, U32.is_eq, acc, s), acc, List.append(&2, U32, acc, [s])))

def se_rngs(ss: List<&2, U32>, +ar: O.Arena, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}   : acc
    case +s <> +r : se_rngs(r, ar, se_dedup(List.append(&2, U32, Bool.pick(List<&2, U32>, P.lt_is_range(O.Node.op(O.Arena.node(ar, s))), [s], Nil{}), acc), acc))

def se_key(+rngs: List<&2, U32>, +ar: O.Arena, rest: List<&2, U32>) -> List<&2, P.Sb>:
  match rest:
    case Nil{}   : Nil{}
    case +x <> +r : List.append(&2, P.Sb, [P.Sb{P.lt_slash.axis(O.Node.arg(O.Arena.node(ar, x))), x}], se_key(rngs, ar, r))

def se_unkey(srt: List<&2, P.Sb>, +acc: List<&2, U32>) -> List<&2, U32>:
  match srt:
    case Nil{}   : acc
    case +e <> +r : se_unkey(r, List.append(&2, U32, acc, [P.Sb.i(e)]))

def se_rngs_of(+ar: O.Arena, e: U32) -> List<&2, U32>:
  +rngs: List<&2, U32> = se_rngs(O.Arena.src_from(ar, e, 1), ar, Nil{})
  se_unkey(List.sort(P.Sb, P.sb_ge, se_key(rngs, ar, rngs)), Nil{})

def se_tbl() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsEND{}], Nil{}}]

def se_fired(+ar: O.Arena, v: U32) -> U32:
  P.b2u(P.lt_is_end(O.Node.op(O.Arena.node(ar, v))))

def se_cnt(rest: List<&2, O.Node>, +n: U32) -> U32:
  match rest:
    case Nil{}    : n
    case +d <> +r : se_cnt(r, Bool.pick(U32, P.lt_is_end(O.Node.op(d)), U32.add(n, 1), n))

def se_len(+se: P.Se, skip: U32) -> U32:
  U32.sub(se_cnt(O.Arena.rev(P.Se.ar(se)), 0), skip)

def se_nsrc(+se: P.Se) -> U32:
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(P.Se.ar(se), P.Se.i(se)))))

def lt_lab2.go(ix: List<&2, U32>, +ar: O.Arena, +acc: List<&2, String>) -> List<&2, String>:
  match ix:
    case Nil{}   : acc
    case +v <> +r : lt_lab2.go(r, ar, List.append(&2, String, acc, [String.concat([O.Ops.name.of((O.Node.op(O.Arena.node(ar, v)))), "/", Bool.pick(String, P.lt_is_range((O.Node.op(O.Arena.node(ar, v)))), U32.show(P.lt_slash.axis((O.Node.arg(O.Arena.node(ar, v))))), "-")])]))

def se_tbl_len() -> U32:
  KER.n_of(se_tbl())

def se_tbl_ops() -> String:
  P.lt_ops_name(O.PMEntry.ops(P.cfg_entry(se_tbl(), 0n)))

def se_fix() -> KER.K:
  +c4a = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +c4 = P.lt_i32(4, O.Found.ar(c4a))
  +c8a = O.UOp.new(O.Found.ar(c4), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(8)}}, O.TNone{})
  +c8 = P.lt_i32(8, O.Found.ar(c8a))
  +c2f = O.UOp.new(O.Found.ar(c8), O.OpsCONST{}, Nil{}, O.APy{O.CFloat{2.0}}, O.TNone{})
  +f2 = O.UOp.new(O.Found.ar(c2f), O.OpsCAST{}, [O.Found.i(c2f)], O.ADt{S.single()}, O.TNone{})
  +r0 = O.UOp.new(O.Found.ar(f2), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[0], O.AXIS_LOOP{}}, O.TNone{})
  +r1 = O.UOp.new(O.Found.ar(r0), O.OpsRANGE{}, [O.Found.i(c8)], O.ARange{[1], O.AXIS_LOOP{}}, O.TNone{})
  +r2 = O.UOp.new(O.Found.ar(r1), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[2], O.AXIS_LOOP{}}, O.TNone{})
  +e = O.UOp.new(O.Found.ar(r2), O.OpsEND{},
                 [O.Found.i(f2), O.Found.i(r0), O.Found.i(r1), O.Found.i(r2)], O.ANone{}, O.TNone{})
  KER.K{F.folded(O.Found.ar(e)),
    [0, O.Found.i(c4a), O.Found.i(c4), O.Found.i(c8a), O.Found.i(c8), O.Found.i(c2f),
     O.Found.i(f2), O.Found.i(r0), O.Found.i(r1), O.Found.i(r2), O.Found.i(e)]}

def se_e(+k: KER.K) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, KER.K.ix(k), 10n), 0)

def se_se(+k: KER.K) -> P.Se:
  +ar: O.Arena = F.Folded.ar(KER.K.fx(k))
  +e: U32 = se_e(k)
  P.do_split_ends(se_rngs_of(ar, e), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, e)), U32.to_nat(0)), 0), ar)

def se_rngs_str(rngs: List<&2, U32>, +ar: O.Arena, +acc: List<&2, String>) -> List<&2, String>:
  match rngs:
    case Nil{}   : acc
    case +r <> +t : se_rngs_str(t, ar, List.append(&2, String, acc, [U32.show(P.lt_slash.axis(O.Node.arg(O.Arena.node(ar, r))))]))

def se_rngs_row(+k: KER.K) -> String:
  String.join(se_rngs_str(se_rngs_of(F.Folded.ar(KER.K.fx(k)), se_e(k)),
                          F.Folded.ar(KER.K.fx(k)), Nil{}), " ")

def se_ops_row(+k: KER.K) -> String:
  +ar: O.Arena = P.Se.ar(se_se(k))
  +ix: List<&2, U32> = [5, 6, 1, 2, 9, 11, 3, 4, 8, 12, 7, 13]
  String.join(lt_lab2.go(ix, ar, Nil{}), " ")

def se_ar() -> O.Arena:
  F.Folded.ar(KER.K.fx(se_fix()))
