# gates/fixtures/kernel.bend -- the THIRTY-EIGHT instrument defs
# `tinybendygrad/codegen/kernel.bend` was measured through, moved out of the port.
#
# The port keeps the rules: the pattern tables, `pm_alloc_to_buf`,
# `pm_number_params`, `tp_stage`, `lower_reduce`, the load-width map. This file
# keeps `kn_fixture` (one interred Program arena), `pa1`, the three one-line
# bridges the rows go through (`k_of`, `k_np_of`, `k_stage`) and the `k_*` rows
# themselves -- which return a `U32` and are reached by nothing but
# `gates/kernel-gate.bend`.
#
# `gates/kernel-gate.bend` imports this as `T` and calls `T.k_*`.

import Base
import ./../../tinybendygrad/codegen/kernel.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/uop/ops.bend as O
import ./../../tinybendygrad/uop/fold.bend as F


def pa1(slot: U32) -> O.ParamArg:
  O.ParamArg{slot, S.int32(), None{}, None{}, S.AGlobal{}, None{}, False{}, None{},
             None{}, False{}, None{}, None{}}

def kn_fixture() -> P.K:
  +c0 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
  +c1 = O.UOp.new(O.Found.ar(c0), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +c4 = O.UOp.new(O.Found.ar(c1), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +sp = O.UOp.new(O.Found.ar(c4), O.OpsSPECIAL{}, [O.Found.i(c4)], O.AStr{"0"}, O.TNone{})
  +b7 = O.UOp.new(O.Found.ar(sp), O.OpsBUFFER{}, [O.Found.i(sp)], O.AParam{pa1(7)}, O.TNone{})
  +b3 = O.UOp.new(O.Found.ar(b7), O.OpsBUFFER{}, [O.Found.i(sp)], O.AParam{pa1(3)}, O.TNone{})
  +prm = O.UOp.new(O.Found.ar(b3), O.OpsPARAM{}, [O.Found.i(sp)], O.AParam{pa1(P.u32_none())}, O.TNone{})
  +ru = O.UOp.new.shp(O.Found.ar(prm), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[0], O.AXIS_UNROLL{}}, O.TNone{}, 0)
  +rl = O.UOp.new.shp(O.Found.ar(ru), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[1], O.AXIS_LOOP{}}, O.TNone{}, 0)
  +sq1 = O.UOp.new(O.Found.ar(rl), O.OpsSQRT{}, [O.Found.i(c0)], O.ANone{}, O.TNone{})
  +st1 = O.UOp.new(O.Found.ar(sq1), O.OpsSTORE{}, [O.Found.i(c0), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +al1 = O.UOp.new(O.Found.ar(st1), O.OpsALLOC{}, [O.Found.i(c1)], O.ANone{}, O.TNone{})
  +rd1 = O.UOp.new(O.Found.ar(al1), O.OpsREDUCE{}, [O.Found.i(sq1), O.Found.i(ru)], O.AReduce{O.OpsADD{}, 1}, O.TNone{})
  +sk1 = O.UOp.new(O.Found.ar(rd1), O.OpsSINK{}, [O.Found.i(sq1)], O.ANone{}, O.TNone{})
  +pr1 = O.UOp.new(O.Found.ar(sk1), O.OpsPROGRAM{}, [O.Found.i(sk1)], O.ANone{}, O.TNone{})
  +pr2 = O.UOp.new(O.Found.ar(pr1), O.OpsPROGRAM{}, [O.Found.i(sk1), O.Found.i(st1)], O.ANone{}, O.TNone{})
  +ins0 = O.UOp.new(O.Found.ar(pr2), O.OpsNATIVE{}, Nil{}, O.ANative{O.NativeInfo{"NOP", False{}}}, O.TNone{})
  +pr3 = O.UOp.new(O.Found.ar(ins0), O.OpsPROGRAM{}, [O.Found.i(sk1), O.Found.i(ins0)], O.ANone{}, O.TNone{})
  +pr4 = O.UOp.new(O.Found.ar(pr3), O.OpsPROGRAM{}, [O.Found.i(sk1), O.Found.i(st1), O.Found.i(c1)], O.ANone{}, O.TNone{})
  P.K{F.folded(O.Found.ar(pr4)),
    [0,
     O.Found.i(c0), O.Found.i(c1), O.Found.i(c4), O.Found.i(sp), O.Found.i(b7), O.Found.i(b3),
     O.Found.i(prm), O.Found.i(ru), O.Found.i(rl), O.Found.i(sq1), O.Found.i(st1),
     O.Found.i(al1), O.Found.i(rd1), O.Found.i(sk1), O.Found.i(pr1), O.Found.i(pr2),
     O.Found.i(ins0), O.Found.i(pr3), O.Found.i(pr4)]}

def k_of(+kx: P.K, n: Nat) -> P.Ker:
  P.pm_alloc_to_buf(F.Folded.ar(P.K.fx(kx)), P.K.at(kx, n))

def k_np_of(+kx: P.K, n: Nat, c: U32) -> P.NP:
  P.pm_number_params(c, F.Folded.ar(P.K.fx(kx)), P.K.at(kx, n))

def k_stage(+kx: P.K, n: Nat) -> U32:
  P.tp_stage(F.Folded.ar(P.K.fx(kx)), P.K.at(kx, n))

def k_np_len() -> U32:
  P.n_of(P.np_table())

def k_cfa_len() -> U32:
  P.n_of([O.PMEntry{0, [O.OpsSIN{}, O.OpsLOG2{}, O.OpsEXP2{}, O.OpsSQRT{}, O.OpsRECIP{}], Nil{}}])

def k_al_len() -> U32:
  P.n_of(P.al_table())

def k_ib_len() -> U32:
  P.n_of(P.ib_table())

def k_ab_len() -> U32:
  P.n_of(P.ab_table())

def k_tp_len() -> U32:
  P.n_of(P.tp_table())

def k_np_fresh() -> U32:
  +kx = kn_fixture()
  P.k2u(P.kn_slot_missing(F.Folded.ar(P.K.fx(kx)), P.K.at(kx, 7n)))

def k_np_slot() -> U32:
  +kx = kn_fixture()
  O.ParamArg.slot(P.KN.param(k_np_of(kx, 7n, 3)))

def k_np_next() -> U32:
  +kx = kn_fixture()
  P.NP.n(k_np_of(kx, 7n, 3))

def k_np_set() -> U32:
  +kx = kn_fixture()
  P.k2u(U32.is_zero(P.Ker.at(P.NP.k(k_np_of(kx, 6n, 3)))))

def k_np_twice() -> U32:
  +kx = kn_fixture()
  P.k2u(U32.is_eq(O.ParamArg.slot(P.KN.param(k_np_of(kx, 7n, 3))),
                O.ParamArg.slot(P.KN.param(k_np_of(kx, 7n, 3)))))

def k_rm() -> U32:
  +kx = kn_fixture()
  P.kn_rm_len.go(U32.to_nat(O.Arena.n((F.Folded.ar(P.K.fx(kx))))), (F.Folded.t(P.K.fx(kx))), (F.Folded.ar(P.K.fx(kx))), U32.sub(O.Arena.n((F.Folded.ar(P.K.fx(kx)))), 1), 0)

def k_rm_unroll() -> U32:
  +kx = kn_fixture()
  P.k2u(P.kn_is_expand0(F.Folded.t(P.K.fx(kx)), F.Folded.ar(P.K.fx(kx)), P.K.at(kx, 8n)))

def k_rm_loop() -> U32:
  +kx = kn_fixture()
  P.k2u(P.kn_is_expand0(F.Folded.t(P.K.fx(kx)), F.Folded.ar(P.K.fx(kx)), P.K.at(kx, 9n)))

def k_bitcast() -> U32:
  +kx = kn_fixture()
  P.k2u(P.kn_is_bitcast(F.Folded.ar(P.K.fx(kx)), P.K.at(kx, 10n)))

def k_alu_sqrt() -> U32:
  P.k2u(P.kn_alu_is(O.OpsSQRT{}))

def k_alu_sin() -> U32:
  P.k2u(P.kn_alu_is(O.OpsSIN{}))

def k_alu_add() -> U32:
  P.k2u(P.kn_alu_is(O.OpsADD{}))

def k_alu_recip() -> U32:
  P.k2u(P.kn_alu_is(O.OpsRECIP{}))

def k_ab() -> String:
  +kx = kn_fixture()
  O.Ops.name.of(P.kn_op(P.Ker.ar(k_of(kx, 12n)), P.Ker.at(k_of(kx, 12n))))

def k_ab_nsrc() -> U32:
  +kx = kn_fixture()
  P.kn_nsrc(P.Ker.ar(k_of(kx, 12n)), P.Ker.at(k_of(kx, 12n)))

def k_ab_grow() -> U32:
  +kx = kn_fixture()
  U32.sub(O.Arena.n(P.Ker.ar(k_of(kx, 12n))), O.Arena.n(F.Folded.ar(P.K.fx(kx))))

def k_ab_miss() -> U32:
  +kx = kn_fixture()
  P.k2u(U32.is_zero(P.Ker.at(k_of(kx, 6n))))

def k_stage_pr1() -> U32:
  +kx = kn_fixture()
  k_stage(kx, 15n)

def k_stage_pr2() -> U32:
  +kx = kn_fixture()
  k_stage(kx, 16n)

def k_stage_pr3() -> U32:
  +kx = kn_fixture()
  k_stage(kx, 18n)

def k_stage_pr4() -> U32:
  +kx = kn_fixture()
  k_stage(kx, 19n)

def k_cfg() -> U32:

  12

def k_cfg_ctx() -> U32:

  14

def k_lw_miss_nsrc() -> U32:
  +kx = kn_fixture()
  U32.from_nat(List.length(&2, U32, P.lw_map(O.Node.src(O.Arena.node(F.Folded.ar(P.K.fx(kx)), P.K.at(kx, 11n))), Nil{})))

def k_lw_find() -> U32:
  +kx = kn_fixture()
  P.k2u(U32.is_eq(P.lw_find(Nil{}, P.K.at(kx, 10n)), P.K.at(kx, 10n)))

def k_lw_hit() -> U32:
  +kx = kn_fixture()
  +s1 = P.lw_install(Nil{}, P.K.at(kx, 10n), P.K.at(kx, 11n))
  P.k2u(U32.is_eq(P.lw_find(s1, P.K.at(kx, 10n)), P.K.at(kx, 11n)))

def k_lw_sub_1() -> U32:
  +kx = kn_fixture()
  Maybe.default(&2, U32, List.get(&2, U32, (P.lw_map(O.Node.src(O.Arena.node(F.Folded.ar(P.K.fx(kx)), P.K.at(kx, 11n))),
               P.lw_install(Nil{}, P.K.at(kx, 10n), P.K.at(kx, 11n)))), 1n), 0)
