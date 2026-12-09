# `regalloc.py:69`'s `assert` -- bend has no assert form and no row can see an assert

#  W1 `u.ranges` and `r.vmax`  -- linearizer.py:20, :89

import Base
import ./../../helpers.bend as H
import ./../../LAWS/spec.bend as S
import ./../../uop/ops.bend as O
import ./../../uop/fold.bend as F
import ./../kernel.bend as KER

# Register]]` tables (regalloc.py:34-35) where `[v,r,v,r,...]` is the inner dict.

type RaTb is Data:
  RaTb{es: List<&2, RaEn>}

type RaEn is Data:
  RaEn{k: U32, v: U32, vs: List<&2, U32>}

def RaTb.es(t: RaTb) -> List<&2, RaEn>:
  match t:
    case RaTb{es}: es

def RaEn.k(e: RaEn) -> U32:
  match e:
    case RaEn{k, v, vs}: k

def RaEn.v(e: RaEn) -> U32:
  match e:
    case RaEn{k, v, vs}: v

def RaEn.vs(e: RaEn) -> List<&2, U32>:
  match e:
    case RaEn{k, v, vs}: vs

def tb_get.go(+k: U32, rest: List<&2, RaEn>) -> U32:
  match rest:
    case Nil{}   : 0
    case +e <> r : Bool.pick(U32, (U32.is_eq(RaEn.k(e), k)), (RaEn.v(e)), (tb_get.go(k, r)))

def tb_get(+t: RaTb, k: U32) -> U32:
  tb_get.go(k, RaTb.es(t))

def tb_has.go(+k: U32, rest: List<&2, RaEn>) -> Bool:
  match rest:
    case Nil{}   : False{}
    case +e <> r : Bool.pick(Bool, (U32.is_eq(RaEn.k(e), k)), True{}, (tb_has.go(k, r)))

def tb_has(+t: RaTb, k: U32) -> Bool:
  tb_has.go(k, RaTb.es(t))

def tb_vs.go(+k: U32, rest: List<&2, RaEn>) -> List<&2, U32>:
  match rest:
    case Nil{}   : Nil{}
    case +e <> r : Bool.pick(List<&2, U32>, (U32.is_eq(RaEn.k(e), k)), (RaEn.vs(e)), (tb_vs.go(k, r)))

def tb_vs(+t: RaTb, k: U32) -> List<&2, U32>:
  tb_vs.go(k, RaTb.es(t))

# index order and one in reverse (regalloc.py:26 and :28) and spelling them apart

def tb_ins.go(+pre: Bool, +k: U32, +v: U32, +vs: List<&2, U32>, rest: List<&2, RaEn>) -> List<&2, RaEn>:
  match rest:
    case Nil{}  : List.append(&2, RaEn, [RaEn{k, v, vs}], rest)
    case +e <> +r : Bool.pick(List<&2, RaEn>, U32.is_eq(RaEn.k(e), k),
                   List.append(&2, RaEn, [RaEn{k, v, Bool.pick(List<&2, U32>, pre, List.append(&2, U32, vs, (RaEn.vs(e))), List.append(&2, U32, (RaEn.vs(e)), vs))}], r),
                   List.append(&2, RaEn, [e], tb_ins.go(pre, k, v, vs, r)))

def tb_ins(pre: Bool, t: RaTb, k: U32, v: U32, vs: List<&2, U32>) -> RaTb:
  RaTb{tb_ins.go(pre, k, v, vs, RaTb.es(t))}

def tb_put(t: RaTb, k: U32, v: U32, vs: List<&2, U32>) -> RaTb:
  tb_ins(False{}, t, k, v, vs)

def tb_pget.go(vs: List<&2, U32>, +k: U32) -> U32:
  match vs:
    case Nil{}       : 0
    case +x <> y <> r : Bool.pick(U32, U32.is_eq(x, k), y, tb_pget.go(r, k))
    case _ <> _      : 0

def tb_pget(vs: List<&2, U32>, k: U32) -> U32:
  tb_pget.go(vs, k)

def tb_pput.go(+k: U32, +r: U32, vs: List<&2, U32>) -> List<&2, U32>:
  match vs:
    case Nil{}         : List.append(&2, U32, [k, r], vs)
    case +x <> y <> +q  : Bool.pick(List<&2, U32>, U32.is_eq(x, k),
                       List.append(&2, U32, [x, r], q),
                       List.append(&2, U32, [x, y], tb_pput.go(k, r, q)))
    case _ <> _       : List.append(&2, U32, [k, r], vs)

def tb_pput(vs: List<&2, U32>, k: U32, r: U32) -> List<&2, U32>:
  tb_pput.go(k, r, vs)

def tb_vput.go(+t: RaTb, +b: U32, +vs: List<&2, U32>, rest: List<&2, RaEn>) -> List<&2, RaEn>:
  match rest:
    case Nil{}   : List.append(&2, RaEn, [RaEn{b, 0, vs}], rest)
    case +e <> +r : Bool.pick(List<&2, RaEn>, U32.is_eq(RaEn.k(e), b),
                   List.append(&2, RaEn, [RaEn{b, 0, vs}], r),
                   List.append(&2, RaEn, [e], tb_vput.go(t, b, vs, r)))

def tb_pset(+t: RaTb, +b: U32, k: U32, r: U32) -> RaTb:
  +vs: List<&2, U32> = tb_vs(t, b)
  RaTb{tb_vput.go(t, b, (tb_pput(vs, k, r)), RaTb.es(t))}

def tb_keys.go(rest: List<&2, RaEn>, +acc: List<&2, U32>) -> List<&2, U32>:
  match rest:
    case Nil{}   : acc
    case e <> r  : tb_keys.go(r, List.append(&2, U32, acc, [RaEn.k(e)]))

def tb_keys(+t: RaTb) -> List<&2, U32>:
  tb_keys.go(RaTb.es(t), Nil{})

def tb_new() -> RaTb:
  RaTb{Nil{}}

def u32_none() -> U32:
  O.ParamArg.no_slot()

def b2u(+b: Bool) -> U32:
  Bool.pick(U32, b, 1, 0)

def at(xs: List<&2, U32>, n: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, xs, n), 0)

def nlen(xs: List<&2, U32>) -> Nat:
  List.length(&2, U32, xs)

def range_tuple.go(fuel: Nat, +k: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match fuel:
    case 0n   : acc
    case 1n+p : range_tuple.go(p, U32.add(k, 1), List.append(&2, U32, acc, [k]))


# `lt_rc` -- `run_count = prod([int(r.vmax)+1 for r in u.ranges])`, linearizer.py:20.

def lt_rc.go(vmaxs: List<&2, U32>, +acc: U32) -> U32:
  match vmaxs:
    case Nil{}    : acc
    case v <> +t : lt_rc.go(t, U32.mul(acc, U32.add(v, 1)))

def lt_rc(vmaxs: List<&2, U32>) -> U32:
  lt_rc.go(vmaxs, 1)

# THE TABLE IS IN `.agents/slop/tables/codegen-late-linearizer-373.md` -- THE PRIORITY LADDER, linearizer.py:24-32. PORTED IN FULL, all eight arms.

def lt_op_is(op: O.Op, want: O.Op) -> Bool:
  O.eq_op(op, want)

def lt_is_param(op: O.Op) -> Bool:
  lt_op_is(op, O.OpsPARAM{})

def lt_is_store(op: O.Op) -> Bool:
  lt_op_is(op, O.OpsSTORE{})

def lt_is_load(op: O.Op) -> Bool:
  lt_op_is(op, O.OpsLOAD{})

def lt_is_range(op: O.Op) -> Bool:
  lt_op_is(op, O.OpsRANGE{})

def lt_is_bufalloc(op: O.Op) -> Bool:
  match op:
    case O.OpsBUFFER{}: True{}
    case O.OpsALLOC{} : True{}
    case _: False{}

def lt_is_exit(op: O.Op) -> Bool:
  match op:
    case O.OpsEND{}     : True{}
    case O.OpsBACKEDGE{}: True{}
    case _: False{}

def lt_addr_same(ad: S.Addr) -> Bool:
  match ad:
    case S.ALocal{}: True{}
    case _: False{}

def lt_addr_of(a: O.Arg, not_found: Bool) -> Bool:
  match a:
    case O.AParam{pa}: lt_addr_same(O.ParamArg.addrspace((pa)))
    case _: not_found

def lt_po.w5(local: Bool, buf: Bool) -> U32:
  Bool.pick(U32, buf, Bool.pick(U32, local, 3, 2), 20)

def lt_po.w1(local: Bool, buf: Bool, store: Bool, load: Bool, param: Bool, range: Bool, exit: Bool) -> U32:
  Bool.pick(U32, range, 25, Bool.pick(U32, exit, 15, Bool.pick(U32, (param), 0, Bool.pick(U32, ((load)), 19, Bool.pick(U32, (((store))), 21, lt_po.w5((((local))), (((buf)))))))))

def lt_po(+a: O.Arena, +i: U32) -> U32:
  +op: O.Op = O.Node.op(O.Arena.node(a, i))
  +local: Bool = lt_addr_of(O.Node.arg(O.Arena.node(a, i)), False{})
  lt_po.w1(local, lt_is_bufalloc(op), lt_is_store(op), lt_is_load(op), lt_is_param(op), lt_is_range(op), lt_is_exit(op))


# (linearizer.py:26). `u32_none()` is this port's `None`, the same convention as

def lt_extra.slot.of(arg: O.Arg) -> U32:
  match arg:
    case O.AParam{pa}: O.ParamArg.slot(pa)
    case _: u32_none()

def lt_extra(+a: O.Arena, +i: U32) -> U32:
  +isp: Bool = lt_is_param(O.Node.op(O.Arena.node(a, i)))
  Bool.pick(U32, (isp), lt_extra.slot.of(((O.Node.arg(O.Arena.node(a, i))))), u32_none())

# `out_degree` -- linearizer.py:11, :16-17. A COUNT OF OCCURRENCES, not a set

def lt_deg.bump(+acc: RaTb, +s: U32) -> RaTb:
  +n: U32 = tb_get(acc, s)
  tb_put(acc, s, U32.add(n, 1), Nil{})

def lt_deg.srcs(ss: List<&2, U32>, +acc: RaTb, ar: O.Arena) -> RaTb:
  match ss:
    case Nil{}   : acc
    case s <> +r : lt_deg.srcs(r, lt_deg.bump(acc, s), ar)

# incidental: a live range (`regalloc.py:26-28`) IS a per-key list whose order is

def lt_deg.go(+ar: O.Arena, rest: List<&2, U32>, +acc: RaTb) -> RaTb:
  match rest:
    case Nil{}  : acc
    case u <> +t : lt_deg.go(ar, t, lt_deg.srcs(O.Arena.src_without_body(ar, u), acc, ar))

type LtKey is Data:
  LtKey{k: U32, i: U32, rc: U32, ex: U32}

def LtKey.k(x: LtKey) -> U32:
  match x:
    case LtKey{k, i, rc, ex}: k

def LtKey.i(x: LtKey) -> U32:
  match x:
    case LtKey{k, i, rc, ex}: i



# linearizer.py:36. So `nkey` IS the POSITION in the sorted list and the whole

def lt_kle(x: LtKey, y: LtKey) -> Bool:
  U32.is_le(LtKey.k(x), LtKey.k(y))

def lt_sorted(ks: List<&2, LtKey>) -> List<&2, LtKey>:
  List.sort(LtKey, lt_kle, ks)

def lt_nkey.go(srt: List<&2, LtKey>, +i: U32, +u: U32) -> U32:
  match srt:
    case Nil{}       : 0
    case +e <> r     : Bool.pick(U32, (U32.is_eq(LtKey.i(e), u)), (i), (lt_nkey.go(r, U32.add(i, 1), u)))

def lt_nkey(srt: List<&2, LtKey>, u: U32) -> U32:
  lt_nkey.go(srt, 0, u)

type VM is Data:
  VM{vs: List<&2, U32>, rest: List<&2, U32>}

def VM.vs(x: VM) -> List<&2, U32>:
  match x:
    case VM{vs, rest}: vs

def VM.rest(x: VM) -> List<&2, U32>:
  match x:
    case VM{vs, rest}: rest

def lt_vm.go(vms: List<&2, U32>) -> VM:
  match vms:
    case Nil{}    : VM{Nil{}, Nil{}}
    case +n <> +r  : +vs: List<&2, U32> = List.take(&2, U32, r, (U32.to_nat(n))) +rest: List<&2, U32> = List.drop(&2, U32, r, (U32.to_nat(n))) VM{vs, rest}

def lt_end_of.go(+ar: O.Arena, +ns: List<&2, U32>, +r: U32, +acc: U32) -> U32:
  match ns:
    case Nil{}: acc
    case n <> t:
      lt_end_of.go(ar, t, r, Bool.pick(U32,
        Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsEND{}), F.mem_u32(O.Arena.src_from(ar, n, 1), r)),
        n, acc))

def lt_nend.go(+ar: O.Arena, +ns: List<&2, U32>, +acc: U32) -> U32:
  match ns:
    case Nil{}: acc
    case n <> t: lt_nend.go(ar, t, Bool.pick(U32, O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsEND{}),
                                           U32.add(acc, 1), acc))

def lt_tb.rg(+ar: O.Arena, +u: U32, +lst: List<&2, U32>) -> U32:
  +e = lt_end_of.go(ar, lst, u, 0)
  +n = lt_nend.go(ar, O.UOp.toposort(O.Arena.budget(ar), ar, e), 0)
  U32.sub(15, Bool.pick(U32, (U32.is_zero(n)), 1, (n)))

def lt_tb(+ar: O.Arena, +u: U32, +lst: List<&2, U32>) -> U32:
  H.if_lazy(&2, U32, (O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsRANGE{})), w0 => lt_tb.rg(ar, u, lst), w0 => 0)

def lt_keys.put(+acc: List<&2, LtKey>, +u: U32, +ar: O.Arena, +vm: VM,
                +lst: List<&2, U32>) -> List<&2, LtKey>:
  List.append(&2, LtKey, acc,
    [LtKey{U32.add(U32.add(U32.add(U32.mul((lt_rc(VM.vs(vm))), 65536), U32.mul((U32.from_nat(List.length(&2, U32, VM.vs(vm)))), 4096)), U32.mul((lt_po(ar, u)), 64)), (lt_tb(ar, u, lst))), u, lt_rc(VM.vs(vm)), lt_extra(ar, u)}])

def lt_keys.go(+ar: O.Arena, +lst: List<&2, U32>, +vms: List<&2, U32>, +acc: List<&2, LtKey>) -> List<&2, LtKey>:
  match lst:
    case Nil{}    : acc
    case u <> +t  : lt_keys.go(ar, t, VM.rest(lt_vm.go(vms)),
                              lt_keys.put(acc, u, ar, lt_vm.go(vms), lst))

def lt_keys(+ar: O.Arena, lst: List<&2, U32>, vms: List<&2, U32>) -> List<&2, LtKey>:
  lt_keys.go(ar, lst, vms, Nil{})

# THE HEAP LOOP, linearizer.py:39-46. PORTED, and `heapq` is a SORTED LIST.
type HP is Data:
  HP{heap: List<&2, LtKey>, tb: RaTb}

def HP.heap(h: HP) -> List<&2, LtKey>:
  match h:
    case HP{heap, tb}: heap

def HP.tb(h: HP) -> RaTb:
  match h:
    case HP{heap, tb}: tb

def lt_hp.kle(x: LtKey, y: LtKey) -> Bool:
  U32.is_ge(LtKey.k(x), LtKey.k(y))

def lt_hp.push(q: List<&2, LtKey>, e: LtKey) -> List<&2, LtKey>:
  List.sort(LtKey, lt_hp.kle, List.append(&2, LtKey, q, [e]))

def lt_srt_node(srt: List<&2, LtKey>, +pos: U32) -> U32:
  match srt:
    case Nil{}     : 0
    case +e <> +r  : Bool.pick(U32, U32.is_zero(pos), LtKey.i(e), lt_srt_node(r, U32.sub(pos, 1)))

def lt_hp.hit(zero: Bool, +s: U32, +h: HP, +srt: List<&2, LtKey>) -> HP:
  Bool.pick(HP, zero, HP{lt_hp.push(HP.heap(h), LtKey{lt_nkey(srt, s), s, 0, 0}), HP.tb(h)}, h)

def lt_hp.ss(ss: List<&2, U32>, +h: HP, +srt: List<&2, LtKey>) -> HP:
  match ss:
    case Nil{}   : h
    case +s <> +r : lt_hp.ss(r, lt_hp.hit(U32.is_zero(tb_get((+n: U32 = tb_get((HP.tb(h)), s) tb_put((HP.tb(h)), s, U32.sub(n, 1), Nil{})), s)), s, HP{(HP.heap(h)), (+n: U32 = tb_get((HP.tb(h)), s) tb_put((HP.tb(h)), s, U32.sub(n, 1), Nil{}))}, srt), srt)

# ONE POP: take the head off the queue, then release its srcs.

type PS is Data:
  PS{hp: HP, v: U32}

def PS.hp(p: PS) -> HP:
  match p:
    case PS{hp, v}: hp

def PS.v(p: PS) -> U32:
  match p:
    case PS{hp, v}: v

def lt_hq.go(rem: Nat, +h: HP, +srt: List<&2, LtKey>, +ar: O.Arena, +acc: List<&2, U32>) -> List<&2, U32>:
  match rem:
    case 0n   : acc
    case 1n+p : lt_hq.go(p, PS.hp(PS{lt_hp.ss(O.Arena.src_without_body(ar, (lt_srt_node((HP.heap(h)), 0))), HP{List.tail(&2, LtKey, HP.heap(h)), HP.tb(h)}, srt), lt_srt_node((HP.heap(h)), 0)}), srt, ar,
                         List.append(&2, U32, acc, [PS.v(PS{lt_hp.ss(O.Arena.src_without_body(ar, (lt_srt_node((HP.heap(h)), 0))), HP{List.tail(&2, LtKey, HP.heap(h)), HP.tb(h)}, srt), lt_srt_node((HP.heap(h)), 0)})]))

# because `sink.toposort(enter_calls=False)` is ops.py:1378 -- a graph walk with a

# `linearize` -- linearizer.py:8-51, with the DEBUG print (:48-50) dropped: it is

def linearize(+ar: O.Arena, +lst: List<&2, U32>, +vms: List<&2, U32>, +sink: U32) -> List<&2, U32>:
  List.reverse(&2, U32, lt_hq.go(List.length(&2, LtKey, (lt_sorted(lt_keys(ar, lst, vms)))), HP{lt_hp.push(Nil{}, LtKey{lt_nkey((lt_sorted(lt_keys(ar, lst, vms))), sink), sink, 0, 0}), lt_deg.go((ar), List.reverse(&2, U32, (lst)), tb_new())}, (lt_sorted(lt_keys(ar, lst, vms))), ar, Nil{}))

# ops.py:631) and `ops.bend`'s `UOp.const` interns the BARE CONST only, so the

def lt_i32(c: U32, +ar: O.Arena) -> O.Found:
  +made: O.Found = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(c)}}, O.TNone{})
  O.UOp.new(ar, O.OpsCAST{}, [O.Found.i(made)], O.ADt{S.int32()}, O.TNone{})

def lt_fix() -> KER.K:
  +c1a = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +c1 = lt_i32(1, O.Found.ar(c1a))
  +c4a = O.UOp.new(O.Found.ar(c1), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +c4 = lt_i32(4, O.Found.ar(c4a))
  +c16a = O.UOp.new(O.Found.ar(c4), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(16)}}, O.TNone{})
  +c16 = lt_i32(16, O.Found.ar(c16a))
  +sp = O.UOp.new(O.Found.ar(c16), O.OpsSPECIAL{}, [O.Found.i(c1)], O.AStr{"0"}, O.TNone{})
  +bufl = O.UOp.new(O.Found.ar(sp), O.OpsBUFFER{}, [O.Found.i(sp)],
                    O.AParam{O.ParamArg{7, (S.single()), None{}, None{}, (S.ALocal{}), None{}, False{}, None{}, None{}, False{}, None{}, None{}}}, O.TNone{})
  +prm = O.UOp.new(O.Found.ar(bufl), O.OpsPARAM{}, Nil{},
                   O.AParam{O.ParamArg{0, (S.single()), None{}, None{}, (S.AGlobal{}), None{}, False{}, None{}, None{}, False{}, None{}, None{}}}, O.TNone{})
  +r_u = O.UOp.new.shp(O.Found.ar(prm), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[0], O.AXIS_UNROLL{}}, O.TNone{}, 0)
  +ad = O.UOp.new(O.Found.ar(r_u), O.OpsADD{}, [O.Found.i(prm), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +st = O.UOp.new(O.Found.ar(ad), O.OpsSTORE{}, [O.Found.i(bufl), O.Found.i(ad), O.Found.i(sp)],
                  O.ANone{}, O.TNone{})
  +al = O.UOp.new(O.Found.ar(st), O.OpsALLOC{}, [O.Found.i(c1)],
                  O.AParam{O.ParamArg{0, (S.single()), None{}, None{}, (S.AGlobal{}), None{}, False{}, None{}, None{}, False{}, None{}, None{}}}, O.TNone{})
  +en = O.UOp.new(O.Found.ar(al), O.OpsEND{}, [O.Found.i(st), O.Found.i(r_u)], O.ANone{}, O.TNone{})
  +r_b = O.UOp.new(O.Found.ar(en), O.OpsRANGE{}, [O.Found.i(c16), O.Found.i(en)],
                   O.ARange{[1], O.AXIS_LOOP{}}, O.TNone{})
  +ad2 = O.UOp.new(O.Found.ar(r_b), O.OpsADD{}, [O.Found.i(prm), O.Found.i(c16)], O.ANone{}, O.TNone{})
  +st2 = O.UOp.new(O.Found.ar(ad2), O.OpsSTORE{}, [O.Found.i(bufl), O.Found.i(ad2), O.Found.i(sp)],
                   O.ANone{}, O.TNone{})
  +en2 = O.UOp.new(O.Found.ar(st2), O.OpsEND{}, [O.Found.i(st2), O.Found.i(r_b)], O.ANone{}, O.TNone{})
  +sk = O.UOp.new(O.Found.ar(en2), O.OpsSINK{},
                  [O.Found.i(st), O.Found.i(st2), O.Found.i(en2), O.Found.i(al)],
                  O.AKernel{O.KernelInfo.of()}, O.TNone{})
  +cll = O.UOp.new(O.Found.ar(sk), O.OpsCALL{}, [O.Found.i(st), O.Found.i(ad)],
                   O.ACall{O.CallInfo.of()}, O.TNone{})
  +sk2 = O.UOp.new(O.Found.ar(cll), O.OpsSINK{}, [O.Found.i(cll)],
                   O.AKernel{O.KernelInfo.of()}, O.TNone{})
  KER.K{F.folded(O.Found.ar(sk2)),
    [0, O.Found.i(c1a), O.Found.i(c1), O.Found.i(c4a), O.Found.i(c4),
     O.Found.i(c16a), O.Found.i(c16), O.Found.i(sp), O.Found.i(bufl), O.Found.i(prm),
     O.Found.i(r_u), O.Found.i(ad), O.Found.i(st), O.Found.i(al), O.Found.i(en),
     O.Found.i(r_b), O.Found.i(ad2), O.Found.i(st2), O.Found.i(en2), O.Found.i(sk),
     O.Found.i(cll), O.Found.i(sk2)]}

# THE TOPOSORT, as `ops.py:1378`'s `toposort(enter_calls=False)` returns it. It is

def lt_lst() -> List<&2, U32>:
  [1, 2, 7, 8, 9, 11, 12, 5, 6, 16, 17, 3, 4, 10, 14, 15, 18, 13, 19]


# W1'S INPUT, length-prefixed (`lt_vm`), read off `lin_vm`.





# (ops.py:842 keeps only the counter), so the toposort is pinned by a label; and

def lt_lab.ids(ids: List<&2, U32>) -> U32:
  at(ids, 0n)

def lt_lab.range.pick(a: O.Arg) -> String:
  match a:
    case O.ARange{ids, at}: String.concat(["RANGE:", U32.show(lt_lab.ids(ids))])
    case _: ""

def lt_srcs.go(+ar: O.Arena, ix: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ix:
    case Nil{}   : acc
    case +v <> +r : lt_srcs.go(ar, r, List.append(&2, String, acc, [Bool.pick(String, (lt_is_range(O.Node.op(O.Arena.node(ar, v)))), (+a: O.Arg = O.Node.arg(O.Arena.node(ar, v)) lt_lab.range.pick(a)), (O.Ops.name.of(O.Node.op(O.Arena.node(ar, v)))))]))


# but `out_degree` is a COUNT OF OCCURRENCES (linearizer.py:11,16-17), so a





def lt_is_sink(op: O.Op) -> Bool:
  lt_op_is(op, O.OpsSINK{})

def lt_is_end(op: O.Op) -> Bool:
  lt_op_is(op, O.OpsEND{})











# `po_bufl` and `po_bufg` are the two halves of `linearizer.py:27`'s conditional.







































# `CFGContext` -- linearizer.py:53-81, and `pm_add_control_flow` :83-85.

type Cfg is Data:
  Cfg{dp: RaTb, ns: RaTb}

def Cfg.dp(c: Cfg) -> RaTb:
  match c:
    case Cfg{dp, ns}: dp

def Cfg.ns(c: Cfg) -> RaTb:
  match c:
    case Cfg{dp, ns}: ns

# THE WALK LIST IS FIRST so the decrease check sees the tail (notes' rule 5).

def cfg_cat(ys: List<&2, U32>, +xs: List<&2, U32>) -> List<&2, U32>:
  match ys:
    case Nil{}   : xs
    case +y <> +r : cfg_cat(r, Bool.pick(List<&2, U32>, List.contains(U32, U32.is_eq, xs, y), xs, List.append(&2, U32, xs, [y])))

def cfg_deps(ss: List<&2, U32>, +deps: RaTb, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}   : acc
    case +s <> +r : cfg_deps(r, deps, cfg_cat(tb_vs(deps, s), acc))

def cfg_self(ar: O.Arena, +u: U32, +d: List<&2, U32>) -> List<&2, U32>:
  +op: O.Op = O.Node.op(O.Arena.node(ar, u))
  Bool.pick(List<&2, U32>, Bool.or(lt_is_range(op), lt_is_exit(op)), List.append(&2, U32, d, [u]), d)

def cfg_nest(d: List<&2, U32>, +ar: O.Arena, +c: Cfg, +u: U32) -> Cfg:
  match d:
    case Nil{}   : c
    case +x <> +r : cfg_nest(r, ar, Bool.pick(Cfg, (Bool.and(lt_is_exit(O.Node.op(O.Arena.node(ar, x))), Bool.and(Bool.pick(Bool, lt_is_sink(O.Node.op(O.Arena.node(ar, u))), True{}, List.contains(U32, U32.is_eq, tb_vs(Cfg.dp(c), x), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), Bool.not(tb_has(Cfg.ns(c), x))))), Cfg{Cfg.dp(c), tb_put(Cfg.ns(c), x, u, Nil{})}, c), u)

def cfg_go(rest: List<&2, U32>, +ar: O.Arena, +c: Cfg) -> Cfg:
  match rest:
    case Nil{}   : c
    case +u <> +r : cfg_go(r, ar, Bool.pick(Cfg, Bool.or(lt_is_sink(O.Node.op(O.Arena.node(ar, u))), lt_is_exit(O.Node.op(O.Arena.node(ar, u)))), cfg_nest((cfg_deps(O.Node.src(O.Arena.node(ar, u)), Cfg.dp(c), Nil{})), ar, Cfg{tb_put(Cfg.dp(c), u, 0, cfg_self(ar, u, (cfg_deps(O.Node.src(O.Arena.node(ar, u)), Cfg.dp(c), Nil{})))), Cfg.ns(c)}, u), Cfg{tb_put(Cfg.dp(c), u, 0, cfg_self(ar, u, (cfg_deps(O.Node.src(O.Arena.node(ar, u)), Cfg.dp(c), Nil{})))), Cfg.ns(c)}))

def cfg_ctx(ar: O.Arena) -> Cfg:
  cfg_go(lt_lst(), ar, Cfg{tb_new(), tb_new()})

def cfg_sib.go(+ns: RaTb, ks: List<&2, U32>, +acc: RaTb) -> RaTb:
  match ks:
    case Nil{}   : acc
    case +k <> +r : cfg_sib.go(ns, r, tb_put(acc, (tb_get(ns, k)), k, [k]))

type Sb is Data:
  Sb{ks: U32, i: U32}

def Sb.ks(x: Sb) -> U32:
  match x:
    case Sb{ks, i}: ks

def Sb.i(x: Sb) -> U32:
  match x:
    case Sb{ks, i}: i

def sb_le(a: Sb, b: Sb) -> Bool:
  U32.is_le(Sb.ks(a), Sb.ks(b))

def sb_ge(a: Sb, b: Sb) -> Bool:
  U32.is_ge(Sb.ks(a), Sb.ks(b))

def cfg_cnt(+vs: List<&2, U32>, +deps: RaTb, +x: U32, +n: U32) -> U32:
  match vs:
    case Nil{}   : n
    case u <> +r : cfg_cnt(r, deps, x, Bool.pick(U32, (List.contains(U32, U32.is_eq, tb_vs(deps, x), u)), U32.add(n, 1), n))

def cfg_key(+vs: List<&2, U32>, +deps: RaTb, rest: List<&2, U32>) -> List<&2, Sb>:
  match rest:
    case Nil{}   : Nil{}
    case +x <> +r : List.append(&2, Sb, [Sb{cfg_cnt(vs, deps, x, 0), x}], cfg_key(vs, deps, r))

def cfg_unkey(srt: List<&2, Sb>, +acc: List<&2, U32>) -> List<&2, U32>:
  match srt:
    case Nil{}   : acc
    case +e <> +r : cfg_unkey(r, List.append(&2, U32, acc, [Sb.i(e)]))

def cfg_edge(rest: List<&2, U32>, +ed: RaTb, +ar: O.Arena) -> RaTb:
  match rest:
    case Nil{}        : ed
    case +x <> +r     : Bool.pick(RaTb, List.is_empty(&2, U32, r), ed,
                          cfg_edge(r, tb_put((ed), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((ar), (at(r, 0n)))), U32.to_nat(1)), 0), (x), Nil{}), ar))

def cfg_edges(rest: List<&2, RaEn>, +ar: O.Arena, +deps: RaTb, +ed: RaTb) -> RaTb:
  match rest:
    case Nil{}   : ed
    case +e <> +r : cfg_edges(r, ar, deps, Bool.pick(RaTb, lt_is_sink(O.Node.op(O.Arena.node(ar, (RaEn.k(e))))), cfg_edge((cfg_unkey(List.sort(Sb, sb_le, cfg_key((RaEn.vs(e)), deps, (RaEn.vs(e)))), Nil{})), ed, ar), cfg_edge(List.append(&2, U32, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, (RaEn.k(e)))), U32.to_nat(1)), 0)], (cfg_unkey(List.sort(Sb, sb_le, cfg_key((RaEn.vs(e)), deps, (RaEn.vs(e)))), Nil{}))), ed, ar)))

# `pm_add_control_flow` -- linearizer.py:83-85. ONE rule, ONE op, and the whole

def cfg_tbl() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsRANGE{}], Nil{}}]

type Cg is Data:
  Cg{ar: O.Arena, hit: Bool, ix: U32}

def Cg.ar(+c: Cg) -> O.Arena:
  match c:
    case Cg{ar, hit, ix}: ar

def Cg.hit(+c: Cg) -> Bool:
  match c:
    case Cg{ar, hit, ix}: hit

def Cg.ix(+c: Cg) -> U32:
  match c:
    case Cg{ar, hit, ix}: ix

def lt_slash.axis(a: O.Arg) -> U32:
  match a:
    case O.ARange{ids, at}: lt_lab.ids(ids)
    case _: 0

def cfg_entry(ts: List<&2, O.PMEntry>, n: Nat) -> O.PMEntry:
  Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, ts, n), O.PMEntry{0, Nil{}, Nil{}})

def lt_ops_name.go(ops: List<&2, O.Op>, +acc: List<&2, String>) -> List<&2, String>:
  match ops:
    case Nil{}   : acc
    case +o <> +r : lt_ops_name.go(r, List.append(&2, String, acc, [O.Ops.name.of(o)]))

def lt_ops_name(ops: List<&2, O.Op>) -> String:
  String.join(lt_ops_name.go(ops, Nil{}), " ")

def cfg_edges_str(rest: List<&2, RaEn>, +ar: O.Arena, +acc: List<&2, String>) -> List<&2, String>:
  match rest:
    case Nil{}    : acc
    case +e <> +r : cfg_edges_str(r, ar, List.append(&2, String, acc,
                          [String.concat([Bool.pick(String, lt_is_range((O.Node.op(O.Arena.node(ar, (RaEn.k(e)))))), String.concat(["RANGE/", U32.show(lt_slash.axis((O.Node.arg(O.Arena.node(ar, (RaEn.k(e)))))))]), O.Ops.name.of((O.Node.op(O.Arena.node(ar, (RaEn.k(e))))))), "->",
                                          O.Ops.name.of(O.Node.op(O.Arena.node(ar, RaEn.v(e))))])]))

def cfg_edges_row(+ar: O.Arena, +ed: RaTb) -> String:
  String.join(cfg_edges_str(RaTb.es(ed), ar, Nil{}), " ")

def cfg_edges_n(+ed: RaTb) -> U32:
  U32.from_nat(nlen(tb_keys(ed)))

def cfg_hits.go(rs: List<&2, U32>, +ar: O.Arena, +ed: RaTb, +acc: List<&2, String>) -> List<&2, String>:
  match rs:
    case Nil{}    : acc
    case +r <> +t : cfg_hits.go(t, ar, ed, List.append(&2, String, acc, [Bool.pick(String, Cg.hit((+hit: Bool = tb_has(ed, r) Bool.pick(Cg, hit, Cg{O.Found.ar(O.UOp.new(ar, O.OpsRANGE{}, List.append(&2, U32, O.Node.src(O.Arena.node(ar, r)), [tb_get(ed, r)]), O.Node.arg(O.Arena.node(ar, r)), O.Node.tag(O.Arena.node(ar, r)))), True{}, O.Found.i(O.UOp.new(ar, O.OpsRANGE{}, List.append(&2, U32, O.Node.src(O.Arena.node(ar, r)), [tb_get(ed, r)]), O.Node.arg(O.Arena.node(ar, r)), O.Node.tag(O.Arena.node(ar, r))))}, Cg{ar, False{}, r}))), String.concat([U32.show(lt_slash.axis(O.Node.arg(O.Arena.node(ar, r)))), "->[", String.join(lt_srcs.go(Cg.ar((+hit: Bool = tb_has(ed, r) Bool.pick(Cg, hit, Cg{O.Found.ar(O.UOp.new(ar, O.OpsRANGE{}, List.append(&2, U32, O.Node.src(O.Arena.node(ar, r)), [tb_get(ed, r)]), O.Node.arg(O.Arena.node(ar, r)), O.Node.tag(O.Arena.node(ar, r)))), True{}, O.Found.i(O.UOp.new(ar, O.OpsRANGE{}, List.append(&2, U32, O.Node.src(O.Arena.node(ar, r)), [tb_get(ed, r)]), O.Node.arg(O.Arena.node(ar, r)), O.Node.tag(O.Arena.node(ar, r))))}, Cg{ar, False{}, r}))), O.Node.src(O.Arena.node(Cg.ar((+hit: Bool = tb_has(ed, r) Bool.pick(Cg, hit, Cg{O.Found.ar(O.UOp.new(ar, O.OpsRANGE{}, List.append(&2, U32, O.Node.src(O.Arena.node(ar, r)), [tb_get(ed, r)]), O.Node.arg(O.Arena.node(ar, r)), O.Node.tag(O.Arena.node(ar, r)))), True{}, O.Found.i(O.UOp.new(ar, O.OpsRANGE{}, List.append(&2, U32, O.Node.src(O.Arena.node(ar, r)), [tb_get(ed, r)]), O.Node.arg(O.Arena.node(ar, r)), O.Node.tag(O.Arena.node(ar, r))))}, Cg{ar, False{}, r}))), Cg.ix((+hit: Bool = tb_has(ed, r) Bool.pick(Cg, hit, Cg{O.Found.ar(O.UOp.new(ar, O.OpsRANGE{}, List.append(&2, U32, O.Node.src(O.Arena.node(ar, r)), [tb_get(ed, r)]), O.Node.arg(O.Arena.node(ar, r)), O.Node.tag(O.Arena.node(ar, r)))), True{}, O.Found.i(O.UOp.new(ar, O.OpsRANGE{}, List.append(&2, U32, O.Node.src(O.Arena.node(ar, r)), [tb_get(ed, r)]), O.Node.arg(O.Arena.node(ar, r)), O.Node.tag(O.Arena.node(ar, r))))}, Cg{ar, False{}, r}))))), Nil{}), ","), "]"]), "-")]))

def cfg_hits(+ar: O.Arena, +ed: RaTb) -> String:
  String.join(cfg_hits.go([10, 15], ar, ed, Nil{}), " ")

def cfg_tbl_len() -> U32:
  KER.n_of(cfg_tbl())

def cfg_tbl_ops() -> String:
  lt_ops_name(O.PMEntry.ops(cfg_entry(cfg_tbl(), 0n)))

# `do_split_ends` and `pm_split_ends` -- linearizer.py:87-96.





type Se is Data:
  Se{ar: O.Arena, i: U32}

def Se.ar(x: Se) -> O.Arena:
  match x:
    case Se{ar, i}: ar

def Se.i(x: Se) -> U32:
  match x:
    case Se{ar, i}: i

def se_end(+ret: U32, +r: U32, +ar: O.Arena) -> Se:
  Se{O.Found.ar(O.UOp.new(ar, O.OpsEND{}, [ret, r], O.ANone{}, O.TNone{})), O.Found.i(O.UOp.new(ar, O.OpsEND{}, [ret, r], O.ANone{}, O.TNone{}))}

def do_split_ends(rngs: List<&2, U32>, +ret: U32, +ar: O.Arena) -> Se:
  match rngs:
    case Nil{}   : Se{ar, ret}
    case +x <> +t : do_split_ends(t, Se.i(se_end(ret, x, ar)), Se.ar(se_end(ret, x, ar)))
















def lt_ar() -> O.Arena:
  F.Folded.ar(KER.K.fx(lt_fix()))

def lt_cfged() -> RaTb:
  +ar: O.Arena = lt_ar()
  +c: Cfg = cfg_ctx(lt_ar())
  cfg_edges(RaTb.es(cfg_sib.go((Cfg.ns(c)), tb_keys((Cfg.ns(c))), tb_new())), ar, Cfg.dp(c), tb_new())

