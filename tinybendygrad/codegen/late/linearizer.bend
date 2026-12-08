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

def tb_get.hit(hit: Bool, v: U32, rest: U32) -> U32:
  Bool.pick(U32, hit, v, rest)

def tb_get.go(+k: U32, rest: List<&2, RaEn>) -> U32:
  match rest:
    case Nil{}   : 0
    case +e <> r : tb_get.hit(U32.is_eq(RaEn.k(e), k), RaEn.v(e), tb_get.go(k, r))

def tb_get(+t: RaTb, k: U32) -> U32:
  tb_get.go(k, RaTb.es(t))

def tb_has.hit(hit: Bool, rest: Bool) -> Bool:
  Bool.pick(Bool, hit, True{}, rest)

def tb_has.go(+k: U32, rest: List<&2, RaEn>) -> Bool:
  match rest:
    case Nil{}   : False{}
    case +e <> r : tb_has.hit(U32.is_eq(RaEn.k(e), k), tb_has.go(k, r))

def tb_has(+t: RaTb, k: U32) -> Bool:
  tb_has.go(k, RaTb.es(t))

def tb_vs.hit(hit: Bool, vs: List<&2, U32>, rest: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, hit, vs, rest)

def tb_vs.go(+k: U32, rest: List<&2, RaEn>) -> List<&2, U32>:
  match rest:
    case Nil{}   : Nil{}
    case +e <> r : tb_vs.hit(U32.is_eq(RaEn.k(e), k), RaEn.vs(e), tb_vs.go(k, r))

def tb_vs(+t: RaTb, k: U32) -> List<&2, U32>:
  tb_vs.go(k, RaTb.es(t))

# index order and one in reverse (regalloc.py:26 and :28) and spelling them apart
def tb_ins.cat(pre: Bool, +old: List<&2, U32>, +vs: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, pre, List.append(&2, U32, vs, old), List.append(&2, U32, old, vs))

def tb_ins.go(+pre: Bool, +k: U32, +v: U32, +vs: List<&2, U32>, rest: List<&2, RaEn>) -> List<&2, RaEn>:
  match rest:
    case Nil{}  : List.append(&2, RaEn, [RaEn{k, v, vs}], rest)
    case +e <> +r : Bool.pick(List<&2, RaEn>, U32.is_eq(RaEn.k(e), k),
                   List.append(&2, RaEn, [RaEn{k, v, tb_ins.cat(pre, RaEn.vs(e), vs)}], r),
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

def tb_vput(+t: RaTb, b: U32, vs: List<&2, U32>) -> RaTb:
  RaTb{tb_vput.go(t, b, vs, RaTb.es(t))}

def tb_pset.put(t: RaTb, +b: U32, vs: List<&2, U32>, k: U32, r: U32) -> RaTb:
  tb_vput(t, b, tb_pput(vs, k, r))

def tb_pset(+t: RaTb, +b: U32, k: U32, r: U32) -> RaTb:
  tb_pset.put(t, b, tb_vs(t, b), k, r)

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

def u32s(t: Nat) -> List<&2, U32>:
  range_tuple.go(t, 0, Nil{})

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

def lt_addr_pa(pa: O.ParamArg) -> Bool:
  lt_addr_same(O.ParamArg.addrspace(pa))

def lt_addr_of(a: O.Arg, not_found: Bool) -> Bool:
  match a:
    case O.AParam{pa}: lt_addr_pa(pa)
    case _: not_found

def lt_po.w5(local: Bool, buf: Bool) -> U32:
  Bool.pick(U32, buf, Bool.pick(U32, local, 3, 2), 20)

def lt_po.w4(local: Bool, buf: Bool, store: Bool) -> U32:
  Bool.pick(U32, store, 21, lt_po.w5(local, buf))

def lt_po.w3(local: Bool, buf: Bool, store: Bool, load: Bool) -> U32:
  Bool.pick(U32, load, 19, lt_po.w4(local, buf, store))

def lt_po.w2(local: Bool, buf: Bool, store: Bool, load: Bool, param: Bool) -> U32:
  Bool.pick(U32, param, 0, lt_po.w3(local, buf, store, load))

def lt_po.w1(local: Bool, buf: Bool, store: Bool, load: Bool, param: Bool, range: Bool, exit: Bool) -> U32:
  Bool.pick(U32, range, 25, Bool.pick(U32, exit, 15, lt_po.w2(local, buf, store, load, param)))

def lt_po.of(+a: O.Arena, +i: U32, +op: O.Op, local: Bool) -> U32:
  lt_po.w1(local, lt_is_bufalloc(op), lt_is_store(op), lt_is_load(op), lt_is_param(op), lt_is_range(op), lt_is_exit(op))

def lt_po(+a: O.Arena, +i: U32) -> U32:
  lt_po.of(a, i, O.Node.op(O.Arena.node(a, i)), lt_addr_of(O.Node.arg(O.Arena.node(a, i)), False{}))

def lt_po_op(+op: O.Op) -> U32:
  lt_po.w1(False{}, lt_is_bufalloc(op), lt_is_store(op), lt_is_load(op),
           lt_is_param(op), lt_is_range(op), lt_is_exit(op))

# (linearizer.py:26). `u32_none()` is this port's `None`, the same convention as
def lt_extra.slot.of(arg: O.Arg) -> U32:
  match arg:
    case O.AParam{pa}: O.ParamArg.slot(pa)
    case _: u32_none()

def lt_extra.slot(arg: O.Arg) -> U32:
  lt_extra.slot.of(arg)

def lt_extra.of2(isp: Bool, arg: O.Arg) -> U32:
  Bool.pick(U32, isp, lt_extra.slot(arg), u32_none())

def lt_extra.of(isp: Bool, +a: O.Arena, +i: U32) -> U32:
  lt_extra.of2(isp, O.Node.arg(O.Arena.node(a, i)))

def lt_extra(+a: O.Arena, +i: U32) -> U32:
  lt_extra.of(lt_is_param(O.Node.op(O.Arena.node(a, i))), a, i)

# `priorities[u] = (run_count, len(u.ranges), priority, extra)` -- linearizer.py:33 -- IS A FOUR-TUPLE,
def lt_key(rc: U32, len: U32, po: U32, tb: U32) -> U32:
  U32.add(U32.add(U32.add(U32.mul(rc, 65536), U32.mul(len, 4096)), U32.mul(po, 64)), tb)

# `out_degree` -- linearizer.py:11, :16-17. A COUNT OF OCCURRENCES, not a set

def lt_deg.bump.put(+acc: RaTb, n: U32, +s: U32) -> RaTb:
  tb_put(acc, s, U32.add(n, 1), Nil{})

def lt_deg.bump(+acc: RaTb, +s: U32) -> RaTb:
  lt_deg.bump.put(acc, tb_get(acc, s), s)

def lt_deg.dec.put(+tb: RaTb, n: U32, v: U32) -> RaTb:
  tb_put(tb, v, U32.sub(n, 1), Nil{})

def lt_deg.dec(+tb: RaTb, +v: U32) -> RaTb:
  lt_deg.dec.put(tb, tb_get(tb, v), v)

def lt_deg.srcs(ss: List<&2, U32>, +acc: RaTb, ar: O.Arena) -> RaTb:
  match ss:
    case Nil{}   : acc
    case s <> +r : lt_deg.srcs(r, lt_deg.bump(acc, s), ar)

# incidental: a live range (`regalloc.py:26-28`) IS a per-key list whose order is
def lt_deg.go(+ar: O.Arena, rest: List<&2, U32>, +acc: RaTb) -> RaTb:
  match rest:
    case Nil{}  : acc
    case u <> +t : lt_deg.go(ar, t, lt_deg.srcs(O.Arena.src_without_body(ar, u), acc, ar))

def lt_deg(ar: O.Arena, lst: List<&2, U32>) -> RaTb:
  lt_deg.go(ar, List.reverse(&2, U32, lst), tb_new())

type LtKey is Data:
  LtKey{k: U32, i: U32, rc: U32, ex: U32}

def LtKey.k(x: LtKey) -> U32:
  match x:
    case LtKey{k, i, rc, ex}: k

def LtKey.i(x: LtKey) -> U32:
  match x:
    case LtKey{k, i, rc, ex}: i

def LtKey.ex(x: LtKey) -> U32:
  match x:
    case LtKey{k, i, rc, ex}: ex

def LtKey.rc(x: LtKey) -> U32:
  match x:
    case LtKey{k, i, rc, ex}: rc

# linearizer.py:36. So `nkey` IS the POSITION in the sorted list and the whole

def lt_kle(x: LtKey, y: LtKey) -> Bool:
  U32.is_le(LtKey.k(x), LtKey.k(y))

def lt_sorted(ks: List<&2, LtKey>) -> List<&2, LtKey>:
  List.sort(LtKey, lt_kle, ks)

def lt_nkey.hit(hit: Bool, +i: U32, rest: U32) -> U32:
  Bool.pick(U32, hit, i, rest)

def lt_nkey.go(srt: List<&2, LtKey>, +i: U32, +u: U32) -> U32:
  match srt:
    case Nil{}       : 0
    case +e <> r     : lt_nkey.hit(U32.is_eq(LtKey.i(e), u), i, lt_nkey.go(r, U32.add(i, 1), u))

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

def lt_vm.take2(vs: List<&2, U32>, rest: List<&2, U32>) -> VM:
  VM{vs, rest}

def lt_vm.take(+r: List<&2, U32>, +n: Nat) -> VM:
  lt_vm.take2(List.take(&2, U32, r, n), List.drop(&2, U32, r, n))

def lt_vm.go(vms: List<&2, U32>) -> VM:
  match vms:
    case Nil{}    : VM{Nil{}, Nil{}}
    case n <> +r  : lt_vm.take(r, U32.to_nat(n))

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

def lt_tb.pick(z: Bool, n: U32) -> U32: Bool.pick(U32, z, 1, n)

def lt_tb.rg(+ar: O.Arena, +u: U32, +lst: List<&2, U32>) -> U32:
  +e = lt_end_of.go(ar, lst, u, 0)
  +n = lt_nend.go(ar, O.UOp.toposort(O.Arena.budget(ar), ar, e), 0)
  U32.sub(15, lt_tb.pick(U32.is_zero(n), n))

def lt_tb.by(isrg: Bool, +ar: O.Arena, +u: U32, +lst: List<&2, U32>) -> U32:
  match isrg:
    case True{} : lt_tb.rg(ar, u, lst)
    case False{}: 0

def lt_tb(+ar: O.Arena, +u: U32, +lst: List<&2, U32>) -> U32:
  lt_tb.by(O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsRANGE{}), ar, u, lst)


def lt_keys.put(+acc: List<&2, LtKey>, +u: U32, +ar: O.Arena, +vm: VM,
                +lst: List<&2, U32>) -> List<&2, LtKey>:
  List.append(&2, LtKey, acc,
    [LtKey{lt_key(lt_rc(VM.vs(vm)), U32.from_nat(List.length(&2, U32, VM.vs(vm))), lt_po(ar, u),
                  lt_tb(ar, u, lst)), u, lt_rc(VM.vs(vm)), lt_extra(ar, u)}])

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

def lt_hq.head2(+q: List<&2, LtKey>) -> U32:
  lt_srt_node(q, 0)

def lt_hq.head(+h: HP) -> U32:
  lt_hq.head2(HP.heap(h))

def lt_hp.hit(zero: Bool, +s: U32, +h: HP, +srt: List<&2, LtKey>) -> HP:
  Bool.pick(HP, zero, HP{lt_hp.push(HP.heap(h), LtKey{lt_nkey(srt, s), s, 0, 0}), HP.tb(h)}, h)

def lt_hp.dec2(+tb: RaTb, +s: U32, heap: List<&2, LtKey>, +srt: List<&2, LtKey>) -> HP:
  lt_hp.hit(U32.is_zero(tb_get(tb, s)), s, HP{heap, tb}, srt)

def lt_hp.dec(+s: U32, +tb: RaTb, heap: List<&2, LtKey>, +srt: List<&2, LtKey>) -> HP:
  lt_hp.dec2(lt_deg.dec(tb, s), s, heap, srt)

def lt_hp.ss(ss: List<&2, U32>, +h: HP, +srt: List<&2, LtKey>) -> HP:
  match ss:
    case Nil{}   : h
    case s <> +r : lt_hp.ss(r, lt_hp.dec(s, HP.tb(h), HP.heap(h), srt), srt)

# ONE POP: take the head off the queue, then release its srcs.
def lt_hp.pop(v: U32, +h: HP, +srt: List<&2, LtKey>, ar: O.Arena) -> HP:
  lt_hp.ss(O.Arena.src_without_body(ar, v), HP{List.tail(&2, LtKey, HP.heap(h)), HP.tb(h)}, srt)

type PS is Data:
  PS{hp: HP, v: U32}

def PS.hp(p: PS) -> HP:
  match p:
    case PS{hp, v}: hp

def PS.v(p: PS) -> U32:
  match p:
    case PS{hp, v}: v

def lt_hq.step(+h: HP, +srt: List<&2, LtKey>, ar: O.Arena) -> PS:
  PS{lt_hp.pop(lt_hq.head(h), h, srt, ar), lt_hq.head(h)}
def lt_hq.go(rem: Nat, +h: HP, +srt: List<&2, LtKey>, +ar: O.Arena, +acc: List<&2, U32>) -> List<&2, U32>:
  match rem:
    case 0n   : acc
    case 1n+p : lt_hq.go(p, PS.hp(lt_hq.step(h, srt, ar)), srt, ar,
                         List.append(&2, U32, acc, [PS.v(lt_hq.step(h, srt, ar))]))

# because `sink.toposort(enter_calls=False)` is ops.py:1378 -- a graph walk with a
def lt_emit(+ar: O.Arena, lst: List<&2, U32>, +srt: List<&2, LtKey>, +sink: U32) -> List<&2, U32>:
  List.reverse(&2, U32, lt_hq.go(List.length(&2, LtKey, srt),
                                HP{lt_hp.push(Nil{}, LtKey{lt_nkey(srt, sink), sink, 0, 0}),
                                   lt_deg(ar, lst)}, srt, ar, Nil{}))

# `linearize` -- linearizer.py:8-51, with the DEBUG print (:48-50) dropped: it is
def linearize(+ar: O.Arena, +lst: List<&2, U32>, vms: List<&2, U32>, +sink: U32) -> List<&2, U32>:
  lt_emit(ar, lst, lt_sorted(lt_keys(ar, lst, vms)), sink)

# ops.py:631) and `ops.bend`'s `UOp.const` interns the BARE CONST only, so the

def lt_pa(slot: U32, dt: S.Dt, ad: S.Addr) -> O.ParamArg:
  O.ParamArg{slot, dt, None{}, None{}, ad, None{}, False{}, None{},
             None{}, False{}, None{}, None{}}

def lt_i32.go(+made: O.Found, ar: O.Arena) -> O.Found:
  O.UOp.new(ar, O.OpsCAST{}, [O.Found.i(made)], O.ADt{S.int32()}, O.TNone{})

def lt_i32(c: U32, +ar: O.Arena) -> O.Found:
  lt_i32.go(O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(c)}}, O.TNone{}), ar)

def lt_fix() -> KER.K:
  +c1a = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +c1 = lt_i32(1, O.Found.ar(c1a))
  +c4a = O.UOp.new(O.Found.ar(c1), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +c4 = lt_i32(4, O.Found.ar(c4a))
  +c16a = O.UOp.new(O.Found.ar(c4), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(16)}}, O.TNone{})
  +c16 = lt_i32(16, O.Found.ar(c16a))
  +sp = O.UOp.new(O.Found.ar(c16), O.OpsSPECIAL{}, [O.Found.i(c1)], O.AStr{"0"}, O.TNone{})
  +bufl = O.UOp.new(O.Found.ar(sp), O.OpsBUFFER{}, [O.Found.i(sp)],
                    O.AParam{lt_pa(7, S.single(), S.ALocal{})}, O.TNone{})
  +prm = O.UOp.new(O.Found.ar(bufl), O.OpsPARAM{}, Nil{},
                   O.AParam{lt_pa(0, S.single(), S.AGlobal{})}, O.TNone{})
  +r_u = O.UOp.new.shp(O.Found.ar(prm), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[0], O.AXIS_UNROLL{}}, O.TNone{}, 0)
  +ad = O.UOp.new(O.Found.ar(r_u), O.OpsADD{}, [O.Found.i(prm), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +st = O.UOp.new(O.Found.ar(ad), O.OpsSTORE{}, [O.Found.i(bufl), O.Found.i(ad), O.Found.i(sp)],
                  O.ANone{}, O.TNone{})
  +al = O.UOp.new(O.Found.ar(st), O.OpsALLOC{}, [O.Found.i(c1)],
                  O.AParam{lt_pa(0, S.single(), S.AGlobal{})}, O.TNone{})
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

def lt_lst_call() -> List<&2, U32>:
  [9, 1, 2, 11, 20, 21]

# W1'S INPUT, length-prefixed (`lt_vm`), read off `lin_vm`.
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

def lt_lines(xs: List<&2, String>) -> String:
  String.join(xs, "\n")

# (ops.py:842 keeps only the counter), so the toposort is pinned by a label; and
def lt_lab.ids(ids: List<&2, U32>) -> U32:
  at(ids, 0n)

def lt_lab.range.pick(a: O.Arg) -> String:
  match a:
    case O.ARange{ids, at}: String.concat(["RANGE:", U32.show(lt_lab.ids(ids))])
    case _: ""

def lt_lab.range.of(a: O.Arg) -> String:
  lt_lab.range.pick(a)

def lt_lab.range(+ar: O.Arena, +v: U32) -> String:
  lt_lab.range.of(O.Node.arg(O.Arena.node(ar, v)))

def lt_lab.pick(c: Bool, a: String, +b: String) -> String:
  Bool.pick(String, c, a, b)

def lt_lab.of(+ar: O.Arena, +v: U32) -> String:
  lt_lab.pick(lt_is_range(O.Node.op(O.Arena.node(ar, v))), lt_lab.range(ar, v), O.Ops.name.of(O.Node.op(O.Arena.node(ar, v))))

def lt_srcs.go(+ar: O.Arena, ix: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ix:
    case Nil{}   : acc
    case v <> +r : lt_srcs.go(ar, r, List.append(&2, String, acc, [lt_lab.of(ar, v)]))

def lt_srcs(+ar: O.Arena, ix: List<&2, U32>) -> String:
  String.join(lt_srcs.go(ar, ix, Nil{}), " ")

# but `out_degree` is a COUNT OF OCCURRENCES (linearizer.py:11,16-17), so a

def lt_pos.of(ix: List<&2, U32>, +u: U32, +n: U32, missing: U32) -> U32:
  match ix:
    case Nil{}   : missing
    case v <> +r : Bool.pick(U32, U32.is_eq(v, u), n, lt_pos.of(r, u, U32.add(n, 1), missing))

def lt_pos(ix: List<&2, U32>, u: U32) -> U32:
  lt_pos.of(ix, u, 0, 4294967295)

def lt_epos.go(+ix: List<&2, U32>, +ar: O.Arena, xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}   : acc
    case s <> +r : lt_epos.go(ix, ar, r, List.append(&2, String, acc, [U32.show(lt_pos(ix, s))]))

def lt_epos(ix: List<&2, U32>, +ar: O.Arena, xs: List<&2, U32>) -> String:
  String.join(lt_epos.go(ix, ar, xs, Nil{}), " ")

def lt_edg.piece(ix: List<&2, U32>, +ar: O.Arena, +n: U32, u: U32) -> String:
  String.concat([U32.show(n), ":", lt_epos(ix, ar, O.Arena.src_without_body(ar, u))])

def lt_edg.go(+ix: List<&2, U32>, rest: List<&2, U32>, +ar: O.Arena, +n: U32,
              +acc: List<&2, String>) -> List<&2, String>:
  match rest:
    case Nil{}   : acc
    case u <> +r : lt_edg.go(ix, r, ar, U32.add(n, 1),
                 List.append(&2, String, acc, [lt_edg.piece(ix, ar, n, u)]))

def lt_edg(+ar: O.Arena, +ix: List<&2, U32>) -> String:
  String.join(lt_edg.go(ix, ix, ar, 0, Nil{}), " ")

def lt_is_sink(op: O.Op) -> Bool:
  lt_op_is(op, O.OpsSINK{})

def lt_is_end(op: O.Op) -> Bool:
  lt_op_is(op, O.OpsEND{})

def lt_is_const(op: O.Op) -> Bool:
  lt_op_is(op, O.OpsCONST{})

def lt_is_cast(op: O.Op) -> Bool:
  lt_op_is(op, O.OpsCAST{})

def lt_srt.of(k: KER.K) -> List<&2, LtKey>:
  lt_sorted(lt_keys(F.Folded.ar(KER.K.fx(k)), lt_lst(), lt_vm_lst()))

def lt_srt() -> List<&2, LtKey>:
  lt_srt.of(lt_fix())

def lt_srt_call.of(k: KER.K) -> List<&2, LtKey>:
  lt_sorted(lt_keys(F.Folded.ar(KER.K.fx(k)), lt_lst_call(), lt_vm_call()))

def lt_srt_call() -> List<&2, LtKey>:
  lt_srt_call.of(lt_fix())

# THE ROWS. Grouped by the def they test, in that order.

def lt_ix_len.of(k: KER.K) -> U32:
  U32.from_nat(nlen(KER.K.ix(k)))

def lt_ix_len() -> U32:
  lt_ix_len.of(lt_fix())

def lt_ix.of(k: KER.K) -> String:
  lt_u32s(KER.K.ix(k))

def lt_ix() -> String:
  lt_ix.of(lt_fix())

def lt_rc_nil() -> U32:
  lt_rc(Nil{})

def lt_rc_1() -> U32:
  lt_rc([3])

def lt_rc_2() -> U32:
  lt_rc([3, 15])

def lt_rc_3() -> U32:
  lt_rc([1, 1, 4])

def lt_rc_max() -> U32:
  lt_rc([15, 15, 15, 15])

def lt_rc_big() -> U32:
  lt_rc([63, 63, 63])

# `po_bufl` and `po_bufg` are the two halves of `linearizer.py:27`'s conditional.
def lt_po_op2(local: Bool) -> U32:
  lt_po.w5(local, True{})

def lt_po_buf(local: Bool) -> U32:
  lt_po_op2(local)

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
  lt_srcs(F.Folded.ar(KER.K.fx(lt_fix())), lt_lst())

def lt_lin_n() -> U32:
  U32.from_nat(nlen(lt_lst()))

def lt_vm_print(flat: List<&2, U32>) -> String:
  lt_u32s(flat)

def lt_lin_vm() -> String:
  lt_vm_print(lt_vm_lst())

def lt_lin_nkey.go(ix: List<&2, U32>, +i: U32, +srt: List<&2, LtKey>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ix:
    case Nil{}   : acc
    case v <> +r : lt_lin_nkey.go(r, U32.add(i, 1), srt,
                                 List.append(&2, U32, acc, [lt_nkey(srt, v)]))

def lt_lin_nkey() -> String:
  lt_u32s(lt_lin_nkey.go(lt_lst(), 0, lt_srt(), Nil{}))

def lt_ties.pair(+done: List<&2, LtKey>, +e: LtKey, n: U32) -> U32:
  match done:
    case Nil{}    : n
    case +d <> +r : lt_ties.pair(r, e, U32.add(n, b2u(U32.is_eq(LtKey.k(d), LtKey.k(e)))))

def lt_ties.go(srt: List<&2, LtKey>, +done: List<&2, LtKey>, n: U32) -> U32:
  match srt:
    case Nil{}   : n
    case +e <> r : lt_ties.go(r, List.append(&2, LtKey, done, [e]), lt_ties.pair(done, e, n))

def lt_lin_ties() -> U32:
  lt_ties.go(lt_srt(), Nil{}, 0)

def lt_lin_u.nm(+pre: String, pos: U32) -> String:
  String.concat([pre, "_u", U32.show(pos)])

def lt_lin_u.tag(+k: KER.K, +v: U32) -> String:
  O.Ops.name.of(O.Node.op(O.Arena.node(F.Folded.ar(KER.K.fx(k)), v)))

def lt_srt_rc(srt: List<&2, LtKey>, +pos: U32) -> U32:
  match srt:
    case Nil{}     : 0
    case +e <> +r  : Bool.pick(U32, U32.is_zero(pos), LtKey.rc(e), lt_srt_rc(r, U32.sub(pos, 1)))

def lt_lin_u.rc(+srt: List<&2, LtKey>, +v: U32) -> U32:
  lt_srt_rc(srt, lt_nkey(srt, v))

def lt_lin_u.p(+pre: String, pos: U32, +srt: List<&2, LtKey>, +k: KER.K, +v: U32) -> String:
  String.concat([lt_lin_u.nm(pre, pos), "=", lt_lin_u.tag(k, v), " rc=", U32.show(lt_lin_u.rc(srt, v)),
                 " po=", U32.show(lt_po(F.Folded.ar(KER.K.fx(k)), v)),
                 " nk=", U32.show(lt_nkey(srt, v))])

def lt_lin_u.go(+pre: String, ix: List<&2, U32>, +pos: U32, +srt: List<&2, LtKey>, +k: KER.K,
                +acc: List<&2, String>) -> List<&2, String>:
  match ix:
    case Nil{}   : acc
    case v <> +r : lt_lin_u.go(pre, r, U32.add(pos, 1), srt, k,
                              List.append(&2, String, acc, [lt_lin_u.p(pre, pos, srt, k, v)]))

def lt_rows(+pre: String, +ix: List<&2, U32>, +srt: List<&2, LtKey>, +k: KER.K) -> IO(Unit):
  IO.print(lt_lines(lt_lin_u.go(pre, ix, 0, srt, k, Nil{})))

def lt_linc_srcs() -> String:
  lt_srcs(F.Folded.ar(KER.K.fx(lt_fix())), lt_lst_call())

def lt_linc_n() -> U32:
  U32.from_nat(nlen(lt_lst_call()))

def lt_linc_vm() -> String:
  lt_vm_print(lt_vm_call())

def lt_lin_edg() -> String:
  lt_edg(F.Folded.ar(KER.K.fx(lt_fix())), lt_lst())

def lt_linc_edg() -> String:
  lt_edg(F.Folded.ar(KER.K.fx(lt_fix())), lt_lst_call())

def lt_linc_nkey() -> String:
  lt_u32s(lt_lin_nkey.go(lt_lst_call(), 0, lt_srt_call(), Nil{}))

def lt_linc_ties() -> U32:
  lt_ties.go(lt_srt_call(), Nil{}, 0)

def lt_linc_rows() -> IO(Unit):
  lt_rows("linc", linearize(F.Folded.ar(KER.K.fx(lt_fix())), lt_lst_call(), lt_vm_call(), 21),
          lt_srt_call(), lt_fix())

def lt_exmix.hit(+d: LtKey, +e: LtKey) -> Bool:
  Bool.and(U32.is_eq(LtKey.k(d), LtKey.k(e)),
           Bool.xor(U32.is_eq(LtKey.ex(d), 4294967295), U32.is_eq(LtKey.ex(e), 4294967295)))

def lt_exmix.pair(+done: List<&2, LtKey>, +e: LtKey, n: U32) -> U32:
  match done:
    case Nil{}    : n
    case +d <> +r : lt_exmix.pair(r, e, U32.add(n, b2u(lt_exmix.hit(d, e))))

def lt_exmix.go(walk: List<&2, LtKey>, +done: List<&2, LtKey>, n: U32) -> U32:
  match walk:
    case Nil{}   : n
    case +e <> +r : lt_exmix.go(r, List.append(&2, LtKey, done, [e]), lt_exmix.pair(done, e, n))

def lt_lin_exmix() -> U32:
  lt_exmix.go(lt_srt(), Nil{}, 0)

def lt_linc_exmix() -> U32:
  lt_exmix.go(lt_srt_call(), Nil{}, 0)

def lt_srt_idx.go(srt: List<&2, LtKey>, +acc: List<&2, U32>) -> List<&2, U32>:
  match srt:
    case Nil{}   : acc
    case e <> +r : lt_srt_idx.go(r, List.append(&2, U32, acc, [LtKey.i(e)]))

def lt_srt_idx() -> List<&2, U32>:
  lt_srt_idx.go(lt_srt(), Nil{})

def lt_srt_call_idx() -> List<&2, U32>:
  lt_srt_idx.go(lt_srt_call(), Nil{})

# `CFGContext` -- linearizer.py:53-81, and `pm_add_control_flow` :83-85.

type Cfg is Data:
  Cfg{dp: RaTb, ns: RaTb}

def Cfg.dp(c: Cfg) -> RaTb:
  match c:
    case Cfg{dp, ns}: dp

def Cfg.ns(c: Cfg) -> RaTb:
  match c:
    case Cfg{dp, ns}: ns

def cfg_cat.a(+xs: List<&2, U32>, +x: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, List.contains(U32, U32.is_eq, xs, x),
            xs, List.append(&2, U32, xs, [x]))

# THE WALK LIST IS FIRST so the decrease check sees the tail (notes' rule 5).
def cfg_cat(ys: List<&2, U32>, +xs: List<&2, U32>) -> List<&2, U32>:
  match ys:
    case Nil{}   : xs
    case +y <> +r : cfg_cat(r, cfg_cat.a(xs, y))

def cfg_deps(ss: List<&2, U32>, +deps: RaTb, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}   : acc
    case +s <> +r : cfg_deps(r, deps, cfg_cat(tb_vs(deps, s), acc))

def lt_is_loopend(+op: O.Op) -> Bool:
  Bool.or(lt_is_range(op), lt_is_exit(op))

def lt_is_loopnest(+op: O.Op) -> Bool:
  Bool.or(lt_is_sink(op), lt_is_exit(op))

def cfg_self.of(+op: O.Op, u: U32, +d: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, lt_is_loopend(op), List.append(&2, U32, d, [u]), d)

def cfg_self(ar: O.Arena, +u: U32, +d: List<&2, U32>) -> List<&2, U32>:
  cfg_self.of(O.Node.op(O.Arena.node(ar, u)), u, d)

def cfg_nest.dep(+ar: O.Arena, +c: Cfg, +u: U32, +x: U32) -> Bool:
  Bool.pick(Bool, lt_is_sink(O.Node.op(O.Arena.node(ar, u))),
            True{}, List.contains(U32, U32.is_eq, tb_vs(Cfg.dp(c), x), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))

def cfg_nest.ok(+ar: O.Arena, +c: Cfg, +u: U32, +x: U32) -> Bool:
  Bool.and(lt_is_exit(O.Node.op(O.Arena.node(ar, x))),
           Bool.and(cfg_nest.dep(ar, c, u, x), Bool.not(tb_has(Cfg.ns(c), x))))

def cfg_nest.hit(ok: Bool, +c: Cfg, +x: U32, +u: U32) -> Cfg:
  Bool.pick(Cfg, ok, Cfg{Cfg.dp(c), tb_put(Cfg.ns(c), x, u, Nil{})}, c)

def cfg_nest(d: List<&2, U32>, +ar: O.Arena, +c: Cfg, +u: U32) -> Cfg:
  match d:
    case Nil{}   : c
    case +x <> +r : cfg_nest(r, ar, cfg_nest.hit(cfg_nest.ok(ar, c, u, x), c, x, u), u)

def cfg_step.of(+c: Cfg, +ar: O.Arena, +u: U32, +d: List<&2, U32>) -> Cfg:
  Cfg{tb_put(Cfg.dp(c), u, 0, cfg_self(ar, u, d)), Cfg.ns(c)}

def cfg_step.go(+c: Cfg, +ar: O.Arena, +u: U32, +d: List<&2, U32>) -> Cfg:
  Bool.pick(Cfg, lt_is_loopnest(O.Node.op(O.Arena.node(ar, u))),
            cfg_nest(d, ar, cfg_step.of(c, ar, u, d), u), cfg_step.of(c, ar, u, d))

def cfg_step(+c: Cfg, +ar: O.Arena, +u: U32) -> Cfg:
  cfg_step.go(c, ar, u, cfg_deps(O.Node.src(O.Arena.node(ar, u)), Cfg.dp(c), Nil{}))

def cfg_go(rest: List<&2, U32>, +ar: O.Arena, +c: Cfg) -> Cfg:
  match rest:
    case Nil{}   : c
    case u <> +r : cfg_go(r, ar, cfg_step(c, ar, u))

def cfg_ctx(ar: O.Arena) -> Cfg:
  cfg_go(lt_lst(), ar, Cfg{tb_new(), tb_new()})

def cfg_sib.put(+acc: RaTb, +ns: RaTb, +u: U32, +k: U32) -> RaTb:
  tb_put(acc, u, k, [k])

def cfg_sib.go(+ns: RaTb, ks: List<&2, U32>, +acc: RaTb) -> RaTb:
  match ks:
    case Nil{}   : acc
    case +k <> +r : cfg_sib.go(ns, r, cfg_sib.put(acc, ns, tb_get(ns, k), k))

def cfg_sib(+ns: RaTb) -> RaTb:
  cfg_sib.go(ns, tb_keys(ns), tb_new())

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

def cfg_cnt.hit(ok: Bool, +n: U32) -> U32:
  Bool.pick(U32, ok, U32.add(n, 1), n)

def cfg_cnt(+vs: List<&2, U32>, +deps: RaTb, +x: U32, +n: U32) -> U32:
  match vs:
    case Nil{}   : n
    case u <> +r : cfg_cnt(r, deps, x, cfg_cnt.hit(List.contains(U32, U32.is_eq, tb_vs(deps, x), u), n))

def cfg_key(+vs: List<&2, U32>, +deps: RaTb, rest: List<&2, U32>) -> List<&2, Sb>:
  match rest:
    case Nil{}   : Nil{}
    case +x <> +r : List.append(&2, Sb, [Sb{cfg_cnt(vs, deps, x, 0), x}], cfg_key(vs, deps, r))

def cfg_unkey(srt: List<&2, Sb>, +acc: List<&2, U32>) -> List<&2, U32>:
  match srt:
    case Nil{}   : acc
    case +e <> +r : cfg_unkey(r, List.append(&2, U32, acc, [Sb.i(e)]))

def cfg_order(+vs: List<&2, U32>, +deps: RaTb) -> List<&2, U32>:
  cfg_unkey(List.sort(Sb, sb_le, cfg_key(vs, deps, vs)), Nil{})

def cfg_edge.put(+ed: RaTb, +ar: O.Arena, x: U32, y: U32) -> RaTb:
  tb_put(ed, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, y)), U32.to_nat(1)), 0), x, Nil{})

def cfg_edge(rest: List<&2, U32>, +ed: RaTb, +ar: O.Arena) -> RaTb:
  match rest:
    case Nil{}        : ed
    case +x <> +r     : Bool.pick(RaTb, List.is_empty(&2, U32, r), ed,
                          cfg_edge(r, cfg_edge.put(ed, ar, x, at(r, 0n)), ar))

def cfg_bucket(+ed: RaTb, +ar: O.Arena, +k: U32, +vs: List<&2, U32>) -> RaTb:
  Bool.pick(RaTb, lt_is_sink(O.Node.op(O.Arena.node(ar, k))),
            cfg_edge(vs, ed, ar),
            cfg_edge(List.append(&2, U32, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, k)), U32.to_nat(1)), 0)], vs), ed, ar))

def cfg_edges(rest: List<&2, RaEn>, +ar: O.Arena, +deps: RaTb, +ed: RaTb) -> RaTb:
  match rest:
    case Nil{}   : ed
    case +e <> +r : cfg_edges(r, ar, deps, cfg_bucket(ed, ar, RaEn.k(e), cfg_order(RaEn.vs(e), deps)))

def cfg_ed(ar: O.Arena, +c: Cfg) -> RaTb:
  cfg_edges(RaTb.es(cfg_sib(Cfg.ns(c))), ar, Cfg.dp(c), tb_new())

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

def cfg_rewrite.put(+f: O.Found) -> Cg:
  Cg{O.Found.ar(f), True{}, O.Found.i(f)}

def cfg_rewrite.new(+ar: O.Arena, ed: RaTb, +x: U32) -> Cg:
  cfg_rewrite.put(O.UOp.new(ar, O.OpsRANGE{},
                            List.append(&2, U32, O.Node.src(O.Arena.node(ar, x)), [tb_get(ed, x)]),
                            O.Node.arg(O.Arena.node(ar, x)), O.Node.tag(O.Arena.node(ar, x))))

def cfg_rewrite.pick(hit: Bool, +ar: O.Arena, +ed: RaTb, +x: U32) -> Cg:
  Bool.pick(Cg, hit, cfg_rewrite.new(ar, ed, x), Cg{ar, False{}, x})

def cfg_rewrite(+ar: O.Arena, +ed: RaTb, +x: U32) -> Cg:
  cfg_rewrite.pick(tb_has(ed, x), ar, ed, x)


def lt_slash.axis(a: O.Arg) -> U32:
  match a:
    case O.ARange{ids, at}: lt_lab.ids(ids)
    case _: 0

def lt_slash.of(+op: O.Op, +a: O.Arg) -> String:
  Bool.pick(String, lt_is_range(op),
            String.concat(["RANGE/", U32.show(lt_slash.axis(a))]),
            O.Ops.name.of(op))

def lt_slash(+ar: O.Arena, +v: U32) -> String:
  lt_slash.of(O.Node.op(O.Arena.node(ar, v)), O.Node.arg(O.Arena.node(ar, v)))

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
                          [String.concat([lt_slash(ar, RaEn.k(e)), "->",
                                          O.Ops.name.of(O.Node.op(O.Arena.node(ar, RaEn.v(e))))])]))

def cfg_edges_row(+ar: O.Arena, +ed: RaTb) -> String:
  String.join(cfg_edges_str(RaTb.es(ed), ar, Nil{}), " ")

def cfg_edges_n(+ed: RaTb) -> U32:
  U32.from_nat(nlen(tb_keys(ed)))

def cfg_rngs() -> List<&2, U32>:
  [10, 15]

def cfg_hit.of(+c: Cg, +ar: O.Arena, +r: U32) -> String:
  Bool.pick(String, Cg.hit(c),
            String.concat([U32.show(lt_slash.axis(O.Node.arg(O.Arena.node(ar, r)))), "->[",
                           String.join(lt_srcs.go(Cg.ar(c), O.Node.src(O.Arena.node(Cg.ar(c), Cg.ix(c))), Nil{}), ","),
                           "]"]),
            "-")

def cfg_hit(+ar: O.Arena, +ed: RaTb, +r: U32) -> String:
  cfg_hit.of(cfg_rewrite(ar, ed, r), ar, r)

def cfg_hits.go(rs: List<&2, U32>, +ar: O.Arena, +ed: RaTb, +acc: List<&2, String>) -> List<&2, String>:
  match rs:
    case Nil{}    : acc
    case +r <> +t : cfg_hits.go(t, ar, ed, List.append(&2, String, acc, [cfg_hit(ar, ed, r)]))

def cfg_hits(+ar: O.Arena, +ed: RaTb) -> String:
  String.join(cfg_hits.go(cfg_rngs(), ar, ed, Nil{}), " ")

def cfg_tbl_len() -> U32:
  KER.n_of(cfg_tbl())

def cfg_tbl_ops() -> String:
  lt_ops_name(O.PMEntry.ops(cfg_entry(cfg_tbl(), 0n)))

# `do_split_ends` and `pm_split_ends` -- linearizer.py:87-96.

def se_dup1(+acc: List<&2, U32>, +s: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, List.contains(U32, U32.is_eq, acc, s),
            acc, List.append(&2, U32, acc, [s]))

def se_dedup(ss: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}   : acc
    case +s <> +r : se_dedup(r, se_dup1(acc, s))

def se_ranges.of(+ar: O.Arena, +s: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, lt_is_range(O.Node.op(O.Arena.node(ar, s))), [s], Nil{})

def se_rngs(ss: List<&2, U32>, +ar: O.Arena, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}   : acc
    case +s <> +r : se_rngs(r, ar, se_dedup(List.append(&2, U32, se_ranges.of(ar, s), acc), acc))

def se_key(+rngs: List<&2, U32>, +ar: O.Arena, rest: List<&2, U32>) -> List<&2, Sb>:
  match rest:
    case Nil{}   : Nil{}
    case +x <> +r : List.append(&2, Sb, [Sb{lt_slash.axis(O.Node.arg(O.Arena.node(ar, x))), x}], se_key(rngs, ar, r))

def se_unkey(srt: List<&2, Sb>, +acc: List<&2, U32>) -> List<&2, U32>:
  match srt:
    case Nil{}   : acc
    case +e <> +r : se_unkey(r, List.append(&2, U32, acc, [Sb.i(e)]))

def se_sort(+ar: O.Arena, +rngs: List<&2, U32>) -> List<&2, U32>:
  se_unkey(List.sort(Sb, sb_ge, se_key(rngs, ar, rngs)), Nil{})

type Se is Data:
  Se{ar: O.Arena, i: U32}

def Se.ar(x: Se) -> O.Arena:
  match x:
    case Se{ar, i}: ar

def Se.i(x: Se) -> U32:
  match x:
    case Se{ar, i}: i

def Se.of(+f: O.Found) -> Se:
  Se{O.Found.ar(f), O.Found.i(f)}

def se_end(+ret: U32, r: U32, +ar: O.Arena) -> Se:
  Se.of(O.UOp.new(ar, O.OpsEND{}, [ret, r], O.ANone{}, O.TNone{}))

def do_split_ends(rngs: List<&2, U32>, +ret: U32, +ar: O.Arena) -> Se:
  match rngs:
    case Nil{}   : Se{ar, ret}
    case +x <> +t : do_split_ends(t, Se.i(se_end(ret, x, ar)), Se.ar(se_end(ret, x, ar)))

def se_rngs_of(+ar: O.Arena, e: U32) -> List<&2, U32>:
  se_sort(ar, se_rngs(O.Arena.src_from(ar, e, 1), ar, Nil{}))

def se_of(+ar: O.Arena, +e: U32) -> Se:
  do_split_ends(se_rngs_of(ar, e), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, e)), U32.to_nat(0)), 0), ar)

def se_tbl() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsEND{}], Nil{}}]

def se_fired(+ar: O.Arena, v: U32) -> U32:
  b2u(lt_is_end(O.Node.op(O.Arena.node(ar, v))))

def se_cnt(rest: List<&2, O.Node>, +n: U32) -> U32:
  match rest:
    case Nil{}    : n
    case +d <> +r : se_cnt(r, Bool.pick(U32, lt_is_end(O.Node.op(d)), U32.add(n, 1), n))

def se_len(+se: Se, skip: U32) -> U32:
  U32.sub(se_cnt(O.Arena.rev(Se.ar(se)), 0), skip)

def se_nsrc(+se: Se) -> U32:
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(Se.ar(se), Se.i(se)))))

def se_lst() -> List<&2, U32>:
  [5, 6, 1, 2, 9, 11, 3, 4, 8, 12, 7, 13]

def se_lab.of(+op: O.Op, +a: O.Arg) -> String:
  String.concat([O.Ops.name.of(op), "/",
                 Bool.pick(String, lt_is_range(op), U32.show(lt_slash.axis(a)), "-")])

def lt_lab2.go(ix: List<&2, U32>, +ar: O.Arena, +acc: List<&2, String>) -> List<&2, String>:
  match ix:
    case Nil{}   : acc
    case +v <> +r : lt_lab2.go(r, ar, List.append(&2, String, acc, [se_lab.of(O.Node.op(O.Arena.node(ar, v)), O.Node.arg(O.Arena.node(ar, v)))]))

def se_lab_str(+ar: O.Arena, ix: List<&2, U32>) -> String:
  String.join(lt_lab2.go(ix, ar, Nil{}), " ")

def se_tbl_len() -> U32:
  KER.n_of(se_tbl())

def se_tbl_ops() -> String:
  lt_ops_name(O.PMEntry.ops(cfg_entry(se_tbl(), 0n)))

def se_fix() -> KER.K:
  +c4a = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +c4 = lt_i32(4, O.Found.ar(c4a))
  +c8a = O.UOp.new(O.Found.ar(c4), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(8)}}, O.TNone{})
  +c8 = lt_i32(8, O.Found.ar(c8a))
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

def se_se(+k: KER.K) -> Se:
  se_of(F.Folded.ar(KER.K.fx(k)), se_e(k))

def se_rngs_str(rngs: List<&2, U32>, +ar: O.Arena, +acc: List<&2, String>) -> List<&2, String>:
  match rngs:
    case Nil{}   : acc
    case +r <> +t : se_rngs_str(t, ar, List.append(&2, String, acc, [U32.show(lt_slash.axis(O.Node.arg(O.Arena.node(ar, r))))]))

def se_rngs_row(+k: KER.K) -> String:
  String.join(se_rngs_str(se_rngs_of(F.Folded.ar(KER.K.fx(k)), se_e(k)),
                          F.Folded.ar(KER.K.fx(k)), Nil{}), " ")

def se_ops_row(+k: KER.K) -> String:
  se_lab_str(Se.ar(se_se(k)), se_lst())

def lt_ar() -> O.Arena:
  F.Folded.ar(KER.K.fx(lt_fix()))

def lt_cfged() -> RaTb:
  cfg_ed(lt_ar(), cfg_ctx(lt_ar()))

def se_ar() -> O.Arena:
  F.Folded.ar(KER.K.fx(se_fix()))
