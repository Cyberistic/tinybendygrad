# `ALWAYS_CONTIGUOUS` (indexing.py:24) is named at the TOP of the file because

# W1. `resolve` -- ops.py:64.

import Base

import ./../helpers.bend as H

import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../LAWS/spec.bend as S

# `IxReal` is `realize_map[UOp] = None | list[int]` (indexing.py:12). A `Data`

type IxReal is Data:
  IxReal{n: U32, islist: Bool, axes: List<&2, U32>}

type IxMap is Data:
  IxMap{es: List<&2, IxReal>}

type IxRange is Data:
  IxRange{kind: U32, idx: U32, ext: U32}

def IxRange.kind(x: IxRange) -> U32:
  match x:
    case IxRange{kind, idx, ext}: kind

def IxRange.idx(x: IxRange) -> U32:
  match x:
    case IxRange{kind, idx, ext}: idx

def IxRange.ext(x: IxRange) -> U32:
  match x:
    case IxRange{kind, idx, ext}: ext

def ix_rg_c0() -> IxRange: IxRange{1, 0, 0}

def ix_rg_r(idx: U32, ext: U32) -> IxRange: IxRange{0, idx, ext}

def ix_rg_is_c0(x: IxRange) -> Bool: U32.is_eq(IxRange.kind(x), 1)

# THE NODES (`indexing.py:243`: `r.get_idx()`), SO TWO CONSUMERS THAT NAME THE SAME RANGE
def ix_rg_eq(+a: IxRange, +b: IxRange) -> Bool:
  Bool.and(U32.is_eq(IxRange.kind(a), IxRange.kind(b)),
    Bool.and(U32.is_eq(IxRange.idx(a), IxRange.idx(b)),
              U32.is_eq(IxRange.ext(a), IxRange.ext(b))))

def ix_rg_n(n: U32) -> IxRange: IxRange{2, n, 0}

def ix_tbl_at.of(m: Maybe<&2, IxRange>) -> IxRange:
  match m:
    case Some{v}: v
    case _: IxRange{1, 0, 0}

def ix_tbl_at(+tbl: List<&2, IxRange>, i: U32) -> IxRange:
  ix_tbl_at.of(List.get(&2, IxRange, tbl, U32.to_nat(i)))

# `range_map: dict[UOp, tuple[tuple[UOp,...], tuple[UOp,...]]]` (indexing.py:14)
type IxRngs is Data:
  IxRngs{n: U32, inp: List<&2, U32>, outp: List<&2, U32>}

type IxRMap is Data:
  IxRMap{es: List<&2, IxRngs>}

# `non_removable: dict[UOp, None]` (indexing.py:13) -- a SET, and `ix_set` is

type IxSet is Data:
  IxSet{es: List<&2, U32>}

# THE WHOLE CONTEXT, in Python's declaration order (indexing.py:11-17):

type IxCtx is Data:
  IxCtx{rmap: IxMap, nrem: IxSet, rngm: IxRMap, ridx: U32}

def ix_ctx_realize(rm: IxMap) -> IxCtx:
  IxCtx{rm, IxSet{Nil{}}, IxRMap{Nil{}}, 0}

def IxRngs.inp(x: IxRngs) -> List<&2, U32>:
  match x:
    case IxRngs{n, inp, outp}: inp

def IxRngs.outp(x: IxRngs) -> List<&2, U32>:
  match x:
    case IxRngs{n, inp, outp}: outp

def IxRngs.n(x: IxRngs) -> U32:
  match x:
    case IxRngs{n, inp, outp}: n

def IxMap.es(x: IxMap) -> List<&2, IxReal>:
  match x:
    case IxMap{es}: es

def IxRMap.es(x: IxRMap) -> List<&2, IxRngs>:
  match x:
    case IxRMap{es}: es

def IxSet.es(x: IxSet) -> List<&2, U32>:
  match x:
    case IxSet{es}: es

def IxReal.n(x: IxReal) -> U32:
  match x:
    case IxReal{n, islist, axes}: n

def IxReal.islist(x: IxReal) -> Bool:
  match x:
    case IxReal{n, islist, axes}: islist

def IxReal.axes(x: IxReal) -> List<&2, U32>:
  match x:
    case IxReal{n, islist, axes}: axes

def IxCtx.rmap(x: IxCtx) -> IxMap:
  match x:
    case IxCtx{rmap, nrem, rngm, ridx}: rmap

def IxCtx.ridx(x: IxCtx) -> U32:
  match x:
    case IxCtx{rmap, nrem, rngm, ridx}: ridx

def IxCtx.nrem(x: IxCtx) -> IxSet:
  match x:
    case IxCtx{rmap, nrem, rngm, ridx}: nrem

def IxCtx.rngm(x: IxCtx) -> IxRMap:
  match x:
    case IxCtx{rmap, nrem, rngm, ridx}: rngm


def ixr_hit.of(hit: Bool, k: U32, +e: IxReal) -> IxReal:
  match hit:
    case True{}: e
    case False{}: e

def ixr_step(+e: IxReal, acc: Maybe<&2, IxReal>, k: Nat) -> Maybe<&2, IxReal>:
  Bool.pick(Maybe<&2, IxReal>, U32.is_eq(IxReal.n(e), U32.from_nat(k)), Some{e}, acc)

def ixr_find.go(+es: List<&2, IxReal>, +k: Nat, +acc: Maybe<&2, IxReal>) -> Maybe<&2, IxReal>:
  match es:
    case Nil{}: acc
    case e <> t: ixr_find.go(t, k, ixr_step(e, acc, k))

# `ALWAYS_CONTIGUOUS` -- indexing.py:24-26. NINE ops:

def ix_hd.of(m: Maybe<&2, O.Op>) -> O.Op:
  match m:
    case Some{o}: o
    case _: O.OpsNOOP{}

def ix_hd(+xs: List<&2, O.Op>) -> O.Op: ix_hd.of(List.head(&2, O.Op, xs))


def ix_mem(+xs: List<&2, O.Op>, +hit: Bool, +w: O.Op) -> Bool:
  match xs:
    case Nil{}: hit
    case _ <> t: Bool.pick(Bool, hit, True{}, ix_mem(t, O.eq_op(ix_hd(xs), w), w))


def ix_mem1(+w: O.Op, +xs: List<&2, O.Op>) -> Bool:
  ix_mem(xs, O.eq_op(ix_hd(xs), w), w)

def ix_ac_ops() -> List<&2, O.Op>:
  [O.OpsAFTER{}, O.OpsALLOC{}, O.OpsBUFFER{}, O.OpsCALL{}, O.OpsCONST{},
   O.OpsLOAD{}, O.OpsMSELECT{}, O.OpsMSTACK{}, O.OpsPARAM{}]

def ix_ac(w: O.Op) -> Bool: ix_mem1(w, ix_ac_ops())

#   ix_resolve_ne1(s)          ==  resolve(s != 1)                       (indexing.py:21)

def ix_resolve_concrete(s: U32, d: U32) -> Bool: Bool.not(U32.is_eq(s, d))

def ix_resolve_is1(s: U32) -> Bool: U32.is_eq(s, 1)

def ix_resolve_ne1(s: U32) -> Bool: ix_resolve_concrete(s, 1)

def ix_resolve_miss() -> Bool: True{}


def ix_len(+xs: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, xs))


def ix_bag.of(+ns: U32, +no: U32) -> U32: Bool.pick(U32, U32.is_lt(no, ns), 0, U32.sub(no, ns))

def ix_nleft.of(ns: U32, no: U32) -> U32: ix_bag.of(ns, no)

def ix_bax_nleft(+srcs: List<&2, U32>, +outs: List<&2, U32>) -> U32:
  ix_nleft.of(ix_len(srcs), ix_len(outs))

def ix_ndim_neg(ns: U32, no: U32) -> Bool: U32.is_lt(no, ns)

def ix_bax_neg(+srcs: List<&2, U32>, +outs: List<&2, U32>) -> Bool:
  ix_ndim_neg(ix_len(srcs), ix_len(outs))

# `broadcast_axes` -- ops.py:89-92, which indexing.py:64 CALLS. Full text:

def ix_bax_out.of(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{v}: v
    case _: 1

def ix_bax_out(+nleft: U32, +outs: List<&2, U32>, i: U32) -> U32:
  ix_bax_out.of(List.get(&2, U32, outs, U32.to_nat(U32.add(nleft, i))))


def ix_bax_pick(s: U32, +nleft: U32, +outs: List<&2, U32>, i: U32) -> Bool:
  Bool.and(ix_resolve_is1(s), Bool.not(ix_resolve_is1(ix_bax_out(nleft, outs, i))))

def ix_bax_one(pick: Bool, +acc: List<&2, U32>, +i: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, pick, List.append(&2, U32, acc, [i]), acc)


def ix_bax_go(+srcs: List<&2, U32>, +i: Nat, +nleft: U32, +outs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match srcs:
    case Nil{}: acc
    case s <> t:
      ix_bax_go(t, Nat.add(i, 1n), nleft, outs, ix_bax_one(ix_bax_pick(s, nleft, outs, U32.from_nat(i)), acc, U32.add(nleft, U32.from_nat(i))))

# `tuple(range(nleft))` -- the leading `range`, APPENDED in order.

def ix_range.go(+n: Nat, +i: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: ix_range.go(p, U32.add(i, 1), List.append(&2, U32, acc, [i]))

def ix_range(n: U32) -> List<&2, U32>:
  ix_range.go(U32.to_nat(n), 0, Nil{})

def ix_bax.go(+srcs: List<&2, U32>, +outs: List<&2, U32>) -> List<&2, U32>:
  ix_bax_go(srcs, 0n, ix_bax_nleft(srcs, outs), outs, ix_range(ix_bax_nleft(srcs, outs)))


def ix_bax_pick.of(bad: Bool, +srcs: List<&2, U32>, +outs: List<&2, U32>) -> List<&2, U32>:
  match bad:
    case True{}: Nil{}
    case False{}: ix_bax.go(srcs, outs)

def ix_bax(+srcs: List<&2, U32>, +outs: List<&2, U32>) -> List<&2, U32>:
  ix_bax_pick.of(ix_bax_neg(srcs, outs), srcs, outs)

# `data_srcs` -- indexing.py:68-71. FULLY PORTED, and it is the smallest

def ix_ds_take.of(one: Bool, +ss: List<&2, U32>) -> List<&2, U32>:
  match one:
    case True{}: List.take(&2, U32, ss, 1n)
    case False{}: ss

# `op in {PARAM, BUFFER, ALLOC, RANGE, SPECIAL}` -- indexing.py:69.

def ix_ds_take(one: Bool, +ss: List<&2, U32>) -> List<&2, U32>:
  ix_ds_take.of(one, ss)

# `op in {PARAM, BUFFER, ALLOC, RANGE, SPECIAL}` -- indexing.py:69. The FIVE

def ix_ds_zero(op: O.Op) -> Bool:
  ix_mem1(op, [O.OpsPARAM{}, O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsRANGE{}, O.OpsSPECIAL{}])

# indexing.py:70. The SIX movements come from `ops.bend` as `O.GroupOp.movement`

def ix_ds_one(+op: O.Op) -> Bool:
  Bool.or(ix_mem1(op, [O.OpsINDEX{}, O.OpsSTAGE{}, O.OpsREDUCE{}, O.OpsAFTER{}, O.OpsEND{}, O.OpsBACKEDGE{}, O.OpsCOPY{}]), O.GroupOp.movement(op))


def ix_ds_n.of(zero: Bool, one: Bool, +ss: List<&2, U32>) -> U32:
  Bool.pick(U32, zero, 0, ix_len(ix_ds_take(one, ss)))

# THE ANSWER, as a LIST -- upstream's `data_srcs` (`indexing.py:68-71`) IS
def ix_ds_list.of(zero: Bool, one: Bool, +ss: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, zero, Nil{}, ix_ds_take(one, ss))

def ix_ds_list(+op: O.Op, +ss: List<&2, U32>) -> List<&2, U32>:
  ix_ds_list.of(ix_ds_zero(op), ix_ds_one(op), ss)

# `argsort` -- helpers.py, read at indexing.py:174 (`Ops.PERMUTE`). FULLY

def ix_ds_n(+ar: O.Arena, +op: O.Op, i: U32) -> U32:
  ix_ds_n.of(ix_ds_zero(op), ix_ds_one(op), O.Node.src(O.Arena.node(ar, i)))

def ix_asc_marked(+k: Nat, +placed: List<&2, U32>) -> Bool:
  Bool.not(U32.is_zero(Maybe.default(&2, U32, List.get(&2, U32, placed, k), 0)))


def ix_asc.less(a: U32, b: U32) -> Bool: U32.is_lt(a, b)

def ix_aslot_better(+k: Nat, y: U32, bestv: U32, +placed: List<&2, U32>) -> Bool:
  Bool.and(Bool.not(ix_asc_marked(k, placed)), ix_asc.less(y, bestv))


def ix_aslot.go(+ys: List<&2, U32>, +placed: List<&2, U32>, +k: Nat, +best: U32, +bestv: U32) -> U32:
  match ys:
    case Nil{}: best
    case y <> t:
      ix_aslot.go(t, placed, Nat.add(k, 1n),
        Bool.pick(U32, ix_aslot_better(k, y, bestv, placed), U32.from_nat(k), best),
        Bool.pick(U32, ix_aslot_better(k, y, bestv, placed), y, bestv))

def ix_aslot(+ys: List<&2, U32>, +placed: List<&2, U32>) -> U32:
  ix_aslot.go(ys, placed, 0n, 0, 4294967295)


def ix_cons(h: U32, +t: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, List.append(&2, U32, Nil{}, [h]), t)

def ix_asc_mark.go(+j: U32, +ps: List<&2, U32>, +k: Nat) -> List<&2, U32>:
  match ps:
    case Nil{}: Nil{}
    case p <> t:
      ix_cons(Bool.pick(U32, U32.is_eq(U32.from_nat(k), j), 1, p), ix_asc_mark.go(j, t, Nat.add(k, 1n)))

def ix_asc_mark(+j: U32, +ps: List<&2, U32>) -> List<&2, U32>: ix_asc_mark.go(j, ps, 0n)


def ix_asc_pad.go(n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: ix_asc_pad.go(p, List.append(&2, U32, acc, [0]))

def ix_asc_pad(n: U32) -> List<&2, U32>: ix_asc_pad.go(U32.to_nat(n), Nil{})

def ix_asort.go(k: Nat, +ys: List<&2, U32>, +placed: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match k:
    case 0n: acc
    case 1n+p:
      ix_asort.go(p, ys, ix_asc_mark(ix_aslot(ys, placed), placed), List.append(&2, U32, acc, [ix_aslot(ys, placed)]))

def ix_asort(+ys: List<&2, U32>) -> List<&2, U32>:
  ix_asort.go(U32.to_nat(ix_len(ys)), ys, ix_asc_pad(ix_len(ys)), Nil{})

# `apply_movement_op` -- indexing.py:170-187. THE ARITHMETIC, AND THE GATE.

def ix_nth(xs: List<&2, U32>, k: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, xs, k), 0)

def ix_axis_ids.of(arg: O.Arg, op: O.Op) -> Maybe<&2, List<&2, U32>>:
  match arg op:
    case O.ARange{ids, at} O.OpsRANGE{}: Some{ids}
    case _ _: None{}

def ix_axis_at.of(arg: O.Arg, op: O.Op) -> Maybe<&2, O.AxisType>:
  match arg op:
    case O.ARange{ids, at} O.OpsRANGE{}: Some{at}
    case _ _: None{}


def ix_rng_id.of(m: Maybe<&2, List<&2, U32>>) -> List<&2, U32>:
  match m:
    case Some{v}: v
    case _: Nil{}

def ix_rng_id(+ar: O.Arena, +i: U32) -> List<&2, U32>:
  ix_rng_id.of(ix_axis_ids.of(O.Node.arg(O.Arena.node(ar, i)), O.Node.op(O.Arena.node(ar, i))))

def ix_rng_at.of(m: Maybe<&2, O.AxisType>) -> O.AxisType:
  match m:
    case Some{a}: a
    case _: O.AXIS_LOOP{}

def ix_rng_at(+ar: O.Arena, +i: U32) -> O.AxisType:
  ix_rng_at.of(ix_axis_at.of(O.Node.arg(O.Arena.node(ar, i)), O.Node.op(O.Arena.node(ar, i))))


def ix_len_str(xs: List<&2, String>) -> U32: U32.from_nat(List.length(&2, String, xs))

def ix_ops_n(ops: List<&2, O.Op>) -> U32: U32.from_nat(List.length(&2, O.Op, ops))

def ix_const_arg.of(a: O.Arg) -> U32:
  match a:
    case O.APy{O.CInt{i}}: H.lo32(i)
    case _: 0

def ix_mv_is_movement(op: O.Op) -> Bool: O.GroupOp.movement(op)


def ix_mv_ats.of(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{v}: v
    case _: 0

def ix_mv_ats(+rs: List<&2, U32>, j: Nat) -> U32:
  ix_mv_ats.of(List.get(&2, U32, rs, j))


def ix_mv_permute.go(+ps: List<&2, U32>, +rs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case p <> t: ix_mv_permute.go(t, rs, List.append(&2, U32, acc, [ix_mv_ats(rs, U32.to_nat(p))]))

def ix_mv_permute(+arg: List<&2, U32>, +rngs: List<&2, U32>) -> List<&2, U32>:
  ix_mv_permute.go(ix_asort(arg), rngs, Nil{})

def ix_shr_nooff(off: U32) -> Bool: U32.is_zero(off)


def ix_mv_shrink_is_add(off: U32) -> Bool: Bool.not(ix_shr_nooff(off))

# `f` is the FLIP flag and `(s-1)-a` is the build; the decision is `f`.

def ix_mv_flip_is_add(f: U32) -> Bool: Bool.not(U32.is_zero(f))

# --- EXPAND: `rngs[len(arg):]`. FULLY PORTED. ------------------------------

def ix_mv_expand(+arg: List<&2, U32>, +rngs: List<&2, U32>) -> List<&2, U32>:
  List.drop(&2, U32, rngs, U32.to_nat(ix_len(arg)))


def ix_mv_reshape_same.go(+as: List<&2, U32>, +bs: List<&2, U32>, +aa: List<&2, U32>, +bb: List<&2, U32>) -> Bool:
  match as bs:
    case Nil{} Nil{}: True{}
    case _ Nil{}: False{}
    case Nil{} _: False{}
    case a <> at b <> bt:
      ix_mv_reshape_same.go(at, bt, List.append(&2, U32, aa, [a]), List.append(&2, U32, bb, [b]))

# `_apply_reshape` -- indexing.py:155-167. THE WALL, in full:

def ix_mv_reshape_same(+arg: List<&2, U32>, +src: List<&2, U32>) -> Bool:
  ix_mv_reshape_same.go(arg, src, Nil{}, Nil{})

def ix_ar_rev.go(+xs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t: ix_ar_rev.go(t, List.append(&2, U32, acc, [x]))

def ix_ar_rev(+xs: List<&2, U32>) -> List<&2, U32>:
  ix_ar_rev.go(xs, Nil{})

def ix_ar_acc(acc: U32, s: U32) -> U32: U32.mul(acc, s)

def ix_ar_acc0() -> U32: 1

# `IndexingContext.new_range` -- indexing.py:18-21. FULLY PORTED on the

def ix_nr_through(ar: O.Arena, +i: U32, ridx: U32) -> U32:
  Bool.pick(U32, O.eq_op(O.Node.op(O.Arena.node(ar, i)), O.OpsRANGE{}), i, ridx)

def ix_nr_is_one(s: U32) -> Bool: ix_resolve_is1(s)

def ix_nr_pick(one: Bool, at: O.AxisType, +ar: O.Arena, s: U32, ridx: U32) -> O.Found:
  match one:
    case True{}: O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
    case False{}:
      +c = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(s)}}, O.TNone{})
      O.UOp.new.shp(O.Found.ar(c), O.OpsRANGE{}, [O.Found.i(c)], O.ARange{[ridx], at}, O.TNone{}, 0)

def ix_new_range.of(one: Bool, at: O.AxisType, +ar: O.Arena, s: U32, ridx: U32) -> O.Found:
  ix_nr_pick(one, at, ar, s, ridx)

# the counter advance, which is the WHOLE of the mutability `new_range` has.

def ix_new_range(+ctx: IxCtx, +ar: O.Arena, +s: U32, at: O.AxisType) -> O.Found:
  ix_new_range.of(ix_nr_is_one(s), at, ar, s, IxCtx.ridx(ctx))

def ix_nr_next(+ridx: U32, one: Bool) -> U32: Bool.pick(U32, one, ridx, U32.add(ridx, 1))

# the abstract `new_range` -- `indexing.py:18-21`, the same decision without
def ix_rg_new(one: Bool, ridx: U32, ext: U32) -> IxRange:
  Bool.pick(IxRange, one, ix_rg_c0(), ix_rg_r(ridx, ext))

def ix_rg_c0_idx() -> U32: 0

def ix_rg_node.disp(k: U32, at: O.AxisType, +ar: O.Arena, +r: IxRange) -> O.Found:
  match k:
    case 2: O.Found{ar, IxRange.idx(r)}
    case _: ix_nr_pick(U32.is_eq(k, 1), at, ar, IxRange.ext(r), IxRange.idx(r))

def ix_rg_node(at: O.AxisType, +ar: O.Arena, +r: IxRange) -> O.Found:
  ix_rg_node.disp(IxRange.kind(r), at, ar, r)

# the realize-map rule bodies -- indexing.py:28-43. All four mutate the Python

def realize(tr: U32) -> IxReal: IxReal{tr, False{}, Nil{}}

# `UOp.base` (ops.py:785) is a KAHN WALK over the fold table and `fold.bend` is

def ix_base_miss(ar: O.Arena, s: U32) -> U32: s

def ix_base_idx(+ar: O.Arena, s: U32) -> U32: ix_base_miss(ar, s)

def ix_base_op(+ar: O.Arena, s: U32) -> O.Op: O.Node.op(O.Arena.node(ar, ix_base_idx(ar, s)))


def realize_srcs.one(+s: U32, +ar: O.Arena, +acc: List<&2, IxReal>) -> List<&2, IxReal>:
  Bool.pick(List<&2, IxReal>, ix_ac(ix_base_op(ar, s)), acc, List.append(&2, IxReal, acc, [realize(s)]))

def realize_srcs.go(+ss: List<&2, U32>, +ar: O.Arena, +acc: List<&2, IxReal>) -> List<&2, IxReal>:
  match ss:
    case Nil{}: acc
    case s <> t: realize_srcs.go(t, ar, realize_srcs.one(s, ar, acc))

def realize_srcs(+ar: O.Arena, rb: U32) -> List<&2, IxReal>:
  realize_srcs.go(O.Node.src(O.Arena.node(ar, rb)), ar, Nil{})

def ix_war_hit.go(+ss: List<&2, U32>, +b: U32, +sofar: Bool) -> Bool:
  match ss:
    case Nil{}: sofar
    case s <> t: ix_war_hit.go(t, b, Bool.or(sofar, U32.is_eq(s, b)))


def ix_war_hit(+ar: O.Arena, dest: U32, src: U32) -> Bool:
  ix_war_hit.go(O.toposort(O.Arena.budget(ar), ar, O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{src, False{}}]), False{}}), ix_base_idx(ar, dest), False{})


def ix_rcs_is_reshape(op: O.Op) -> Bool:
  match op:
    case O.OpsRESHAPE{}: True{}
    case _: False{}

def ix_rcs_at(fuel: Nat, +ar: O.Arena, +s: U32) -> U32:
  match fuel:
    case 0n: s
    case 1n+f: Bool.pick(U32, ix_rcs_is_reshape(O.Node.op(O.Arena.node(ar, s))), ix_rcs_at(f, ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(0)), 0)), s)

def ix_rcs_base(+ar: O.Arena, s: U32) -> U32: ix_rcs_at(O.Arena.budget(ar), ar, s)

def ix_rcs_one(+s: U32, +ar: O.Arena, +acc: List<&2, IxReal>) -> List<&2, IxReal>:
  Bool.pick(List<&2, IxReal>, ix_ac(O.Node.op(O.Arena.node(ar, s))), acc, List.append(&2, IxReal, acc, [realize(s)]))

# `BufferizeOpts` -- indexing.py:56-61, a FROZEN dataclass read at :91-92.

def ix_realize_custom.go(+ss: List<&2, U32>, +ar: O.Arena, +acc: List<&2, IxReal>) -> List<&2, IxReal>:
  match ss:
    case Nil{}: acc
    case s <> t: ix_realize_custom.go(t, ar, ix_rcs_one(ix_rcs_base(ar, s), ar, acc))

def ix_realize_custom(+ar: O.Arena, c: U32) -> List<&2, IxReal>:
  ix_realize_custom.go(O.Arena.src_from(ar, c, 1), ar, Nil{})

type BzOpts is Data:
  BzOpts{dev: U32, aspc: U32, removable: Bool}

def BzOpts.dev(x: BzOpts) -> U32:
  match x:
    case BzOpts{dev, aspc, removable}: dev

def BzOpts.aspc(x: BzOpts) -> U32:
  match x:
    case BzOpts{dev, aspc, removable}: aspc

def BzOpts.removable(x: BzOpts) -> Bool:
  match x:
    case BzOpts{dev, aspc, removable}: removable

# indexing.py:90 -- `removable = s.op not in ALWAYS_CONTIGUOUS and s not in

def bz_removable(ac: Bool, in_nrem: Bool) -> Bool: Bool.and(Bool.not(ac), Bool.not(in_nrem))

def ix_nrem_has.go(+xs: List<&2, U32>, +k: U32, +sofar: Bool) -> Bool:
  match xs:
    case Nil{}: sofar
    case x <> t: ix_nrem_has.go(t, k, Bool.or(sofar, U32.is_eq(x, k)))

# `broadcast_rngs` -- indexing.py:62-65. FULLY PORTED, and it is the one place

def ix_nrem_has(+xs: List<&2, U32>, k: U32) -> Bool:
  ix_nrem_has.go(xs, k, False{})

def ix_br_not_bcast(op: O.Op) -> Bool: Bool.not(O.GroupOp.broadcastable(op))

def ix_br_in_baxes.go(+xs: List<&2, U32>, +k: U32, +sofar: Bool) -> Bool:
  match xs:
    case Nil{}: sofar
    case x <> t: ix_br_in_baxes.go(t, k, Bool.or(sofar, U32.is_eq(x, k)))

def ix_br_in_baxes(+baxes: List<&2, U32>, j: U32) -> Bool:
  ix_br_in_baxes.go(baxes, j, False{})

def ix_br_one(bcast: Bool, +nleft: U32, r: U32, +acc: List<&2, U32>, j: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, Bool.not(U32.is_lt(j, nleft)),
            Bool.pick(List<&2, U32>, bcast,
                      List.append(&2, U32, acc, [ix_rg_c0_idx()]),
                      List.append(&2, U32, acc, [r])),
            acc)


def ix_br_go(+rngs: List<&2, U32>, +j: Nat, +nleft: U32, +baxes: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match rngs:
    case Nil{}: acc
    case r <> t:
      ix_br_go(t, Nat.add(j, 1n), nleft, baxes, ix_br_one(ix_br_in_baxes(baxes, U32.from_nat(j)), nleft, r, acc, U32.from_nat(j)))

def broadcast_rngs.of(nb: Bool, +src: List<&2, U32>, +x: List<&2, U32>, +rngs: List<&2, U32>) -> List<&2, U32>:
  match nb:
    case True{}: rngs
    case False{}: ix_br_go(rngs, 0n, ix_bax_nleft(src, x), ix_bax(src, x), Nil{})

# `_stack_select` -- indexing.py:115-122. THE RECURSION, and the `<= 8`

def broadcast_rngs(op: O.Op, +src: List<&2, U32>, +x: List<&2, U32>, +rngs: List<&2, U32>) -> List<&2, U32>:
  broadcast_rngs.of(ix_br_not_bcast(op), src, x, rngs)

def ix_cbis_one.lst(+hit: Bool, +xs: List<&2, O.Op>, op: O.Op) -> Bool:
  match xs:
    case Nil{}: False{}
    case x <> t: Bool.pick(Bool, hit, True{}, ix_cbis_one.lst(hit, t, op))

def ix_cbis_one(+op: O.Op) -> Bool:
  ix_cbis_one.lst(O.eq_op(ix_hd([op]), op), [O.OpsPARAM{}, O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsMSTACK{}, O.OpsMSELECT{}, O.OpsAFTER{}], op)

def ix_cbis_idx(has: Bool, +i: U32, +dsc: U32) -> Bool:
  Bool.pick(Bool, has, U32.is_lt(i, dsc), False{})

def ix_cbis_store(op: O.Op) -> Bool: O.eq_op(op, O.OpsSTORE{})

def ix_rmap_has.go(+es: List<&2, IxReal>, +k: U32, +sofar: Bool) -> Bool:
  match es:
    case Nil{}: sofar
    case e <> t: ix_rmap_has.go(t, k, Bool.or(sofar, U32.is_eq(IxReal.n(e), k)))

def ix_rmap_has(+rm: IxMap, k: U32) -> Bool:
  ix_rmap_has.go(IxMap.es(rm), k, False{})

def ix_rmap_del.one(+e: IxReal, k: U32, +acc: List<&2, IxReal>) -> List<&2, IxReal>:
  Bool.pick(List<&2, IxReal>, U32.is_eq(IxReal.n(e), k), acc, List.append(&2, IxReal, acc, [e]))


def ix_rmap_del.go(+es: List<&2, IxReal>, +k: U32, +acc: List<&2, IxReal>) -> List<&2, IxReal>:
  match es:
    case Nil{}: acc
    case e <> t: ix_rmap_del.go(t, k, ix_rmap_del.one(e, k, acc))

def ix_rmap_del.of(+es: List<&2, IxReal>, k: U32) -> IxMap:
  IxMap{ix_rmap_del.go(es, k, Nil{})}

def ix_rmap_del(+rm: IxMap, k: U32) -> IxMap:
  ix_rmap_del.of(IxMap.es(rm), k)

# (indexing.py:231) AND `ctx.realize_map[x] = _realize_axis` (indexing.py:261
def ix_rmap_set(+rm: IxMap, k: U32, e: IxReal) -> IxMap:
  IxMap{List.append(&2, IxReal, IxMap.es(ix_rmap_del(rm, k)), [e])}

# the realize map's read: the entry, so the axes are readable.
def ix_rmap_get.go(+es: List<&2, IxReal>, +k: U32, acc: Maybe<&2, IxReal>) -> Maybe<&2, IxReal>:
  match es:
    case Nil{}: acc
    case e <> t: ix_rmap_get.go(t, k, Bool.pick(Maybe<&2, IxReal>, U32.is_eq(IxReal.n(e), k), Some{e}, acc))

def ix_rmap_get(+rm: IxMap, k: U32) -> Maybe<&2, IxReal>:
  ix_rmap_get.go(IxMap.es(rm), k, None{})

def ix_rngm_k(e: IxRngs) -> U32: IxRngs.n(e)


def ix_rngm_put(hit: Bool, e: IxRngs, acc: Maybe<&2, IxRngs>) -> Maybe<&2, IxRngs>:
  Bool.pick(Maybe<&2, IxRngs>, hit, Some{e}, acc)

def ix_rngm_get.one(+e: IxRngs, k: U32, acc: Maybe<&2, IxRngs>) -> Maybe<&2, IxRngs>:
  ix_rngm_put(U32.is_eq(ix_rngm_k(e), k), e, acc)

def ix_rngm_get.go(+es: List<&2, IxRngs>, +k: U32, +acc: Maybe<&2, IxRngs>) -> Maybe<&2, IxRngs>:
  match es:
    case Nil{}: acc
    case e <> t: ix_rngm_get.go(t, k, ix_rngm_get.one(e, k, acc))

def ix_rngm_get(+rm: IxRMap, k: U32) -> Maybe<&2, IxRngs>:
  ix_rngm_get.go(IxRMap.es(rm), k, None{})

# THE RANGE MAP's MEMBERSHIP. `x in rctx.range_map` (`indexing.py:79`, `:212`,
def ix_rngm_has.of(m: Maybe<&2, IxRngs>) -> Bool:
  match m:
    case Some{e}: True{}
    case _: False{}

def ix_rngm_has(+rm: IxRMap, k: U32) -> Bool:
  ix_rngm_has.of(ix_rngm_get(rm, k))

def ix_early_rest.go(+rej: List<&2, O.Op>, +have: List<&2, O.Op>, +sofar: Bool) -> Bool:
  match rej:
    case Nil{}: sofar
    case r <> t: ix_early_rest.go(t, have, Bool.and(sofar, O.op_in(have, r)))

# --- pm_generate_realize_map -- indexing.py:45-54, FOUR rules -------------

def ix_early_rest(rej: List<&2, O.Op>, have: List<&2, O.Op>) -> Bool:
  ix_early_rest.go(rej, have, True{})

def ix_early_step(hit: Bool, +rej: List<&2, O.Op>, have: List<&2, O.Op>) -> Bool:
  Bool.pick(Bool, hit, ix_early_rest(rej, have), True{})

# --- pm_generate_realize_map -- indexing.py:45-54, FOUR rules --------------
def grm_table() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{0, [O.OpsCALL{}], Nil{}},
             O.PMEntry{1, [O.OpsSTORE{}], Nil{}},
             O.PMEntry{2, [O.OpsMSELECT{}, O.OpsMSTACK{}], Nil{}},
             O.PMEntry{3, [O.OpsSTORE{}], Nil{}}]}

# --- pm_apply_rangeify -- indexing.py:136-147, FIVE rules ------------------

def par_3_all(_: O.Op) -> Bool: True{}

def par_all_n() -> U32: 79

# `GroupOp.Movement` (tinygrad/uop/__init__.py:118) is SIX ops and

def ix_mv_ops() -> List<&2, O.Op>:
  [O.OpsEXPAND{}, O.OpsPAD{}, O.OpsPERMUTE{}, O.OpsRESHAPE{}, O.OpsSHRINK{}]

def par_table() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{0, [O.OpsREDUCE{}], Nil{}},
             O.PMEntry{1, [O.OpsPAD{}], Nil{}},
             O.PMEntry{2, [O.OpsSTACK{}], Nil{}},
             O.PMEntry{3, Nil{}, Nil{}},
             O.PMEntry{4, ix_mv_ops(), Nil{}}]}


def pfd_table() -> O.PMEntrys: O.PMEntrys{[O.PMEntry{0, [O.OpsSTAGE{}], Nil{}}]}


def ix_b2u(b: Bool) -> U32: Bool.pick(U32, b, 1, 0)

def ix_show_u.go(+xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t: ix_show_u.go(t, List.append(&2, String, acc, [U32.show(x)]))


def ix_str(+xs: List<&2, String>) -> String: String.join(xs, ",")

def ix_show_u(+xs: List<&2, U32>) -> String: ix_str(ix_show_u.go(xs, Nil{}))

def ix_id_str.of(isr: Bool, +ar: O.Arena, +s: U32) -> String:
  Bool.pick(String, isr, String.concat(["R", ix_show_u(ix_rng_id(ar, s))]), O.Ops.name.of(O.Node.op(O.Arena.node(ar, s))))

def ix_id_str(+ar: O.Arena, +s: U32) -> String:
  ix_id_str.of(O.eq_op(O.Node.op(O.Arena.node(ar, s)), O.OpsRANGE{}), ar, s)

def ix_show_ids.go(+ar: O.Arena, +ss: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}: acc
    case s <> t: ix_show_ids.go(ar, t, List.append(&2, String, acc, [ix_id_str(ar, s)]))

def ix_show_ids(+ar: O.Arena, +ss: List<&2, U32>) -> String:
  ix_str(ix_show_ids.go(ar, ss, Nil{}))

def ix_at_one.of(isr: Bool, ar: O.Arena, s: U32) -> String:
  Bool.pick(String, isr, O.AxisType.name(ix_rng_at(ar, s)), "?")

def ix_at_one(+ar: O.Arena, +s: U32) -> String:
  ix_at_one.of(O.eq_op(O.Node.op(O.Arena.node(ar, s)), O.OpsRANGE{}), ar, s)

def ix_at_str.go(+ar: O.Arena, +ss: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}: acc
    case s <> t: ix_at_str.go(ar, t, List.append(&2, String, acc, [ix_at_one(ar, s)]))


def ix_at_str(+ar: O.Arena, +ss: List<&2, U32>) -> String:
  String.join(ix_at_str.go(ar, ss, Nil{}), "|")

def ix_c(v: U32) -> O.Found: O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(v)}}, O.TNone{})


def ix_g3.at2(op: O.Op, +a0: O.Found, +a1: O.Found) -> O.Found:
  +a2 = O.UOp.new(O.Found.ar(a1), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(2)}}, O.TNone{})
  O.UOp.new(O.Found.ar(a2), op, [O.Found.i(a0), O.Found.i(a1), O.Found.i(a2)], O.ANone{}, O.TNone{})


def ix_g3.at(op: O.Op, +a0: O.Found) -> O.Found:
  +a1 = O.UOp.new(O.Found.ar(a0), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  ix_g3.at2(op, a0, a1)

def ix_g3(op: O.Op) -> O.Found:
  ix_g3.at(op, ix_c(0))


type IxFixture is Data:
  IxFixture{ar: O.Arena, rs: List<&2, U32>}

def IxFixture.ar(r: IxFixture) -> O.Arena:
  match r:
    case IxFixture{ar, rs}: ar

def IxFixture.rs(r: IxFixture) -> List<&2, U32>:
  match r:
    case IxFixture{ar, rs}: rs


def ix_rngs.go(n: Nat, +ar: O.Arena, +base: U32, +k: Nat, acc: List<&2, U32>) -> IxFixture:
  match n:
    case 0n: IxFixture{ar, acc}
    case 1n+p:
      +c = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(U32.add(base, 4))}}, O.TNone{})
      +r = O.UOp.new.shp(O.Found.ar(c), O.OpsRANGE{}, [O.Found.i(c)], O.ARange{[U32.add(base, U32.from_nat(k))], O.AXIS_LOOP{}}, O.TNone{}, 0)
      ix_rngs.go(p, O.Found.ar(r), base, Nat.add(k, 1n), List.append(&2, U32, acc, [O.Found.i(r)]))

def ix_rngs(n: U32, base: U32) -> IxFixture:
  ix_rngs.go(U32.to_nat(n), O.Arena.empty(), base, 0n, Nil{})

# 1. `ALWAYS_CONTIGUOUS` -- indexing.py:24-26.  THREE POSITIVES would be a weak

def ix_ops_str.go(+ops: List<&2, O.Op>, +acc: List<&2, String>) -> List<&2, String>:
  match ops:
    case Nil{}: acc
    case o <> t: ix_ops_str.go(t, List.append(&2, String, acc, [O.Ops.name.of(o)]))

def ix_ops_str(+ops: List<&2, O.Op>) -> String:
  ix_str(ix_ops_str.go(ops, Nil{}))

def ix_rng_list(+f: O.Found) -> List<&2, U32>: ix_rng_id(O.Found.ar(f), O.Found.i(f))

def ix_ids.go(+ar: O.Arena, +ss: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}: acc
    case s <> t: ix_ids.go(ar, t, List.append(&2, U32, acc, [s]))

# the axis ids of an `ix_rngs` fixture, which are the node indices it holds

def ix_ids(+ar: O.Arena, i: U32) -> List<&2, U32>:
  ix_ids.go(ar, O.Node.src(O.Arena.node(ar, i)), Nil{})

# PAD's `arg` is `x.marg` == `tuple(zip(lo, hi))` (ops.py:818), i.e. PAIRS, so

type IxMv is Data:
  IxMv{ids: List<&2, String>, ats: List<&2, String>}

def IxMv.ids(m: IxMv) -> List<&2, String>:
  match m:
    case IxMv{ids, ats}: ids

def IxMv.ats(m: IxMv) -> List<&2, String>:
  match m:
    case IxMv{ids, ats}: ats

def ix_mv_put(isnew: Bool, k: U32, new: String, +m: IxMv) -> IxMv:
  match isnew:
    case True{}:
      IxMv{List.append(&2, String, IxMv.ids(m), [new]), List.append(&2, String, IxMv.ats(m), ["?"])}
    case False{}:
      IxMv{List.append(&2, String, IxMv.ids(m), [String.concat(["R", U32.show(k)])]), List.append(&2, String, IxMv.ats(m), ["LOOP"])}

def ix_mv_walk.go(+fs: List<&2, U32>, +new: String, +k: Nat, +m: IxMv) -> IxMv:
  match fs:
    case Nil{}: m
    case f <> t: ix_mv_walk.go(t, new, Nat.add(k, 1n), ix_mv_put(Bool.not(U32.is_zero(f)), U32.from_nat(k), new, m))

def ix_mv_walk(+fs: List<&2, U32>, +new: String) -> IxMv:
  ix_mv_walk.go(fs, new, 0n, IxMv{Nil{}, Nil{}})

def ix_mv_adds.go(+fs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match fs:
    case Nil{}: acc
    case f <> t: ix_mv_adds.go(t, List.append(&2, String, acc, [U32.show(f)]))

def ix_mv_adds(+fs: List<&2, U32>) -> String: ix_str(ix_mv_adds.go(fs, Nil{}))


def ix_mv_shrink_flags.go(+offs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match offs:
    case Nil{}: acc
    case o <> t: ix_mv_shrink_flags.go(t, List.append(&2, U32, acc, [ix_b2u(ix_mv_shrink_is_add(o))]))

def ix_mv_shrink_flags(+offs: List<&2, U32>) -> List<&2, U32>: ix_mv_shrink_flags.go(offs, Nil{})

def ix_mv_flip_flags.go(+fs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match fs:
    case Nil{}: acc
    case f <> t: ix_mv_flip_flags.go(t, List.append(&2, U32, acc, [ix_b2u(ix_mv_flip_is_add(f))]))

def ix_mv_flip_flags(+fs: List<&2, U32>) -> List<&2, U32>: ix_mv_flip_flags.go(fs, Nil{})

def ix_pad_noop_k(off: U32, sz: U32, sh: U32) -> Bool:
  Bool.and(U32.is_eq(sz, sh), U32.is_zero(off))

def ix_pad_k(offs: List<&2, U32>, szs: List<&2, U32>, shs: List<&2, U32>, +k: Nat) -> Bool:
  ix_pad_noop_k(ix_nth(offs, k), ix_nth(szs, k), ix_nth(shs, k))


def ix_pad_flags.go(n: Nat, +k: Nat, +offs: List<&2, U32>, +szs: List<&2, U32>, +shs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: ix_pad_flags.go(p, Nat.add(k, 1n), offs, szs, shs, List.append(&2, U32, acc, [ix_b2u(Bool.not(ix_pad_k(offs, szs, shs, k)))]))

def ix_pad_flags(+offs: List<&2, U32>, +szs: List<&2, U32>, +shs: List<&2, U32>) -> List<&2, U32>:
  ix_pad_flags.go(U32.to_nat(ix_len(szs)), 0n, offs, szs, shs, Nil{})

def ix_pad_noops.go(n: Nat, +k: Nat, +offs: List<&2, U32>, +szs: List<&2, U32>, +shs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+p: ix_pad_noops.go(p, Nat.add(k, 1n), offs, szs, shs, List.append(&2, String, acc, [U32.show(ix_b2u(ix_pad_k(offs, szs, shs, k)))]))

def ix_pad_noops(+offs: List<&2, U32>, +szs: List<&2, U32>, +shs: List<&2, U32>) -> String:
  ix_str(ix_pad_noops.go(U32.to_nat(ix_len(szs)), 0n, offs, szs, shs, Nil{}))

def ix_mk_u.go(n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: ix_mk_u.go(p, List.append(&2, U32, acc, [0]))

def ix_mk_u(n: U32) -> List<&2, U32>: ix_mk_u.go(U32.to_nat(n), Nil{})

def ix_mv_reshape_1d(+f: IxFixture) -> Bool: U32.is_eq(ix_len(IxFixture.rs(f)), 1)

def ix_ss_chain.go(n: Nat, +i: U32, +hi: U32, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+p:
      ix_ss_chain.go(p, U32.add(i, 1), hi, List.append(&2, String, acc, [String.concat(["E", U32.show(U32.sub(hi, U32.add(i, 1)))])]))

def ix_ss_term(hi: U32) -> String: String.concat(["|r", U32.show(U32.sub(hi, 1))])

def ix_ss_leaf(lo: U32, +hi: U32) -> String:
  String.concat([String.join(ix_ss_chain.go(U32.to_nat(U32.sub(hi, lo)), 0, hi, Nil{}), "|"), ix_ss_term(hi)])

# `flatten_bufferize` (rangeify.py:233-245, `rangeify.bend`'s `fb_0`) needs

def rr_dim.of(m: Maybe<&2, O.Sint>) -> Maybe<&2, U32>:
  match m:
    case Some{s}:
      match s:
        case O.SI{i}: Some{H.lo32(i)}
        case _: None{}
    case _: None{}

def rr_num(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{v}: v
    case _: 0

def rr_dims.go(+ds: List<&2, O.Sint>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ds:
    case Nil{}: acc
    case d <> t: rr_dims.go(t, List.append(&2, U32, acc, [rr_num(rr_dim.of(Some{d}))]))

def rr_dims.of(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> List<&2, U32>:
  match m:
    case Some{Some{ds}}: rr_dims.go(ds, Nil{})
    case _: Nil{}

def rr_dims(+ar: O.Arena, +tb: F.Table, n: U32) -> List<&2, U32>:
  rr_dims.of(F.fold.shape(ar, tb, n))

# `_apply_reshape` -- indexing.py:148-160, and the ONLY piece of `apply_movement_op`
def rr_mulc.go(one: Bool, +ar: O.Arena, k: U32, +src: U32) -> O.Found:
  match one:
    case True{}: O.Found{ar, src}
    case False{}:
      +c = O.UOp.cconst(ar, O.CInt{H.i64_of_i32(k)}, S.int32())
      O.UOp.new(O.Found.ar(c), O.OpsMUL{}, [O.Found.i(c), src], O.ANone{}, O.TNone{})

def rr_mulc(+ar: O.Arena, +k: U32, +src: U32) -> O.Found:
  rr_mulc.go(U32.is_eq(k, 1), ar, k, src)

# `sum(axes_in)`; one element is itself and an empty list is the ADD identity.
def rr_usum.pair(x: U32, +f: O.Found, +ar: O.Arena) -> O.Found:
  O.UOp.new(O.Found.ar(f), O.OpsADD{}, [x, O.Found.i(f)], O.ANone{}, O.TNone{})

def rr_usum(+ar: O.Arena, +xs: List<&2, U32>) -> O.Found:
  match xs:
    case Nil{}: O.UOp.cconst(ar, O.CInt{H.i64_of_i32(0)}, S.int32())
    case x <> Nil{}: O.Found{ar, x}
    case x <> t: rr_usum.pair(x, rr_usum(ar, t), ar)

type RAx is Data:
  RAx{ar: O.Arena, xs: List<&2, U32>, k: U32}

def RAx.ar(x: RAx) -> O.Arena: match x: case RAx{a, xs, k}: a
def RAx.xs(x: RAx) -> List<&2, U32>: match x: case RAx{a, xs, k}: xs
def RAx.k(x: RAx) -> U32: match x: case RAx{a, xs, k}: k

def rr_axes_in.go(+os: List<&2, U32>, +ar: O.Arena, k: U32, +rs: List<&2, U32>, +acc: RAx) -> RAx:
  match os:
    case Nil{}: acc
    case o <> ot:
      match rs:
        case Nil{}: acc
        case r <> rt:
          +a0 = RAx.ar(acc)
          +k0 = RAx.k(acc)
          +m = rr_mulc(a0, k0, r)
          rr_axes_in.go(ot, O.Found.ar(m), U32.mul(k0, o), rt,
                        RAx{O.Found.ar(m), List.append(&2, U32, RAx.xs(acc), [O.Found.i(m)]), U32.mul(k0, o)})

# the output axes: `combined % s` then `combined // s`, per IN dim in reverse.
def rr_axes_out.go(+ss: List<&2, U32>, +ar: O.Arena, +acc: RAx) -> RAx:
  match ss:
    case Nil{}: acc
    case s <> t:
      +a0 = RAx.ar(acc)
      +comb = RAx.k(acc)
      +c = O.UOp.cconst(a0, O.CInt{H.i64_of_i32(s)}, S.int32())
      +mo = O.UOp.new(O.Found.ar(c), O.OpsTRUNCMOD{}, [comb, O.Found.i(c)], O.ANone{}, O.TNone{})
      +dv = O.UOp.new(O.Found.ar(mo), O.OpsTRUNCDIV{}, [comb, O.Found.i(c)], O.ANone{}, O.TNone{})
      rr_axes_out.go(t, O.Found.ar(dv),
                     RAx{O.Found.ar(dv), List.append(&2, U32, RAx.xs(acc), [O.Found.i(mo)]), O.Found.i(dv)})

def rr_reshape.comb(+p: RAx, +ins: List<&2, U32>) -> RAx:
  +ar = RAx.ar(p)
  +c = rr_usum(ar, RAx.xs(p))
  rr_axes_out.go(List.reverse(&2, U32, ins), O.Found.ar(c), RAx{O.Found.ar(c), Nil{}, O.Found.i(c)})

def rr_reshape.fin(+p: RAx) -> (O.Arena & List<&2, U32>):
  +ar = RAx.ar(p)
  (ar, List.reverse(&2, U32, RAx.xs(p)))

def rr_reshape.go(+ar: O.Arena, +ins: List<&2, U32>, +outs: List<&2, U32>, +rngs: List<&2, U32>) -> (O.Arena & List<&2, U32>):
  +p1 = rr_axes_in.go(List.reverse(&2, U32, outs), ar, 1, List.reverse(&2, U32, rngs), RAx{ar, Nil{}, 1})
  rr_reshape.fin(rr_reshape.comb(p1, ins))

def rr_reshape.ok(+ins: List<&2, U32>, +outs: List<&2, U32>, +rngs: List<&2, U32>) -> Bool:
  Bool.and(Bool.not(U32.is_zero(U32.from_nat(List.length(&2, U32, ins)))),
    Bool.and(Bool.not(U32.is_zero(U32.from_nat(List.length(&2, U32, outs)))),
      U32.is_eq(U32.from_nat(List.length(&2, U32, rngs)), U32.from_nat(List.length(&2, U32, outs)))))

def rr_ents.go(+pos: List<&2, U32>, +tbl: List<&2, IxRange>, +acc: List<&2, IxRange>) -> List<&2, IxRange>:
  match pos:
    case Nil{}: acc
    case r <> t: rr_ents.go(t, tbl, List.append(&2, IxRange, acc, [ix_tbl_at(tbl, r)]))

def rr_nodes.go(+ents: List<&2, IxRange>, +ar: O.Arena, +acc: List<&2, U32>) -> (O.Arena & List<&2, U32>):
  match ents:
    case Nil{}: (ar, acc)
    case e <> t:
      +f = ix_rg_node(O.AXIS_WEAK{}, ar, e)
      rr_nodes.go(t, O.Found.ar(f), List.append(&2, U32, acc, [O.Found.i(f)]))

def rr_wrap.go(+ns: List<&2, U32>, +acc: List<&2, IxRange>) -> List<&2, IxRange>:
  match ns:
    case Nil{}: acc
    case n <> t: rr_wrap.go(t, List.append(&2, IxRange, acc, [ix_rg_n(n)]))

def rr_reshape.fin3(p: (O.Arena & List<&2, U32>)) -> (O.Arena & List<&2, IxRange>):
  (ar, ns) = p
  (ar, rr_wrap.go(ns, Nil{}))

def rr_reshape.fin2(p: (O.Arena & List<&2, U32>), +ins: List<&2, U32>, +outs: List<&2, U32>) -> (O.Arena & List<&2, IxRange>):
  (ar, rngs) = p
  rr_reshape.fin3(rr_reshape.go(ar, ins, outs, rngs))

def rr_reshape.mk(+ar: O.Arena, +ins: List<&2, U32>, +outs: List<&2, U32>, +pos: List<&2, U32>, +tbl: List<&2, IxRange>) -> (O.Arena & List<&2, IxRange>):
  rr_reshape.fin2(rr_nodes.go(rr_ents.go(pos, tbl, Nil{}), ar, Nil{}), ins, outs)

def rr_reshape.same(ok: Bool, +ar: O.Arena, +ins: List<&2, U32>, +outs: List<&2, U32>, +pos: List<&2, U32>, +tbl: List<&2, IxRange>) -> (O.Arena & List<&2, IxRange>):
  match ok:
    case True{} : rr_reshape.mk(ar, ins, outs, pos, tbl)
    case False{}: (ar, rr_ents.go(pos, tbl, Nil{}))

def rr_reshape(+ar: O.Arena, +ins: List<&2, U32>, +outs: List<&2, U32>, +pos: List<&2, U32>, +tbl: List<&2, IxRange>) -> (O.Arena & List<&2, IxRange>):
  rr_reshape.same(rr_reshape.ok(ins, outs, pos), ar, ins, outs, pos, tbl)
