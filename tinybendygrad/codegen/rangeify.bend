# ROOT and the receiver as the CHILD, and `pdict` is keyed on `p.op` (ops.py:1587, 1607) -- so a

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../uop/movement.bend as M
import ./../mixin/movement.bend as MX
import ./__init__.bend as CG
import ./indexing.bend as IX
import ./../engine/realize.bend as RZ



def rf_tb(fx: F.Folded) -> F.Table: F.Folded.t(fx)
def rf_ar(fx: F.Folded) -> O.Arena: F.Folded.ar(fx)

# `x.shape` -- ops.py:456 -- is a DOUBLE `Maybe`: the outer is "the table has no
# `x.addrspace` -- ops.py:1052 -- is also a double `Maybe`, and the inner is
def rf_addr_eq(+fx: F.Folded, self: U32, w: S.Addr) -> Bool:
  H.when_some(&2, &2, S.Addr, Bool, (Maybe.default(&2, Maybe<&2, S.Addr>, (F.fold.addr(rf_ar(fx), rf_tb(fx), self)), None{})), v => O.eq_addr(v, w), False{})

# `x.base` -- ops.py:785 -- is `Maybe`-shaped because the fold has no entry for a

# `x.ended_ranges` -- ops.py:470 -- PORTED, as `F.UOp.ended_ranges`.

# `x.axis_type` -- ops.py:1054 -- PORTED, and NOT a fold property: a RANGE's arg
def rf_axis(ar: O.Arena, self: U32) -> O.AxisType:
  Maybe.default(&2, O.AxisType, (F.UOp.axis_type(ar, self)), O.AXIS_LOOP{})


# `dtypes.weaks` -- dtype.py:160 -- is `(weakint, weakfloat)`, and the only two
def rf_weak_cls(c: S.Cls) -> Bool:
  match c:
    case S.CWeakInt{}: True{}
    case S.CWeakFloat{}: True{}
    case _: False{}

# `x.is_invalid` -- ops.py:265 -- is `op is CONST and val is Invalid`, and

# DISTINCT in Python (`ops.py:244` gives `tag: Any = None`). `ops.bend`'s `Tag`

def rf_tag_is_empty(ar: O.Arena, self: U32) -> Bool:
  O.eq_tag(O.Node.tag(O.Arena.node(ar, self)), O.TTuple{Nil{}})

# `UOp.ranges` -- ops.py:497, and the set algebra behind it (`_ranges`, ops.py:483).


# `is_noop_after_dep` -- rangeify.py:248-247. FULLY PORTED, and the smallest complete
def noopf.at(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsNOOP{}), U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 0))

def noopf.cont(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsEND{}), Bool.not(U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((ar), (self))))))))

# and it is unreachable in practice because `UOp.end` (ops.py:619) returns `self` when
type Nd is Data:
  Nd{node: U32, down: Bool}



def noopf_next(+ar: O.Arena, +node: U32) -> Nd:
  Nd{Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, node)), U32.to_nat(0)), 0), noopf.cont(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, node)), U32.to_nat(0)), 0))}

def noopf_go(fuel: Nat, +ar: O.Arena, n: Nd) -> Bool:
  match fuel:
    case 0n   : False{}
    case 1n+p : match n:
                case Nd{node, down}:
                  match down:
                    case True{}  : noopf_go(p, ar, noopf_next(ar, node))
                    case False{} : noopf.at(ar, node)

def is_noop_after_dep(+ar: O.Arena, +self: U32) -> Bool:
  noopf_go(O.Arena.budget(ar), ar, Nd{self, noopf.cont(ar, self)})

# `remove_noop_afters` -- rangeify.py:249-252. FULLY PORTED, and the shape is
def raf.keep.go(+ar: O.Arena, xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{} : acc
    case +x <> t: raf.keep.go(ar, t, List.append(&2, U32, acc, H.if_lazy(&2, List<&2, U32>, (Bool.not(is_noop_after_dep(ar, x))), w0 => List.append(&2, U32, [x], Nil{}), w0 => Nil{})))

def raf.keep_srcs(+ar: O.Arena, +self: U32) -> List<&2, U32>:
  raf.keep.go(ar, O.Arena.src_from(ar, self, 1), [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)])

def rna_pick(one: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match one:
    case True{} : M.Hop{ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)}
    case False{}: M.mp_replace(O.Node.op(O.Arena.node(ar, self)), O.Node.arg(O.Arena.node(ar, self)), ar, self, raf.keep_srcs(ar, self))

def remove_noop_afters.of(one: Bool, shrank: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match shrank:
    case False{}: M.Hop{ar, 0}
    case True{} : rna_pick(one, ar, self)

def remove_noop_afters(+ar: O.Arena, +self: U32) -> M.Hop:
  remove_noop_afters.of(Nat.is_eq(List.length(&2, U32, (raf.keep_srcs(ar, self))), 1n),
                           Bool.not(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))),
                                              U32.from_nat(List.length(&2, U32, raf.keep_srcs(ar, self))))),
                           ar, self)

# `strip_zero_offset_shrink` -- rangeify.py:140-141. PORTED, with the symbolic half of
def rf_is_zero(+xs: List<&2, H.I64>) -> Bool:
  match xs:
    case Nil{}  : True{}
    case x <> t : Bool.and(H.when_some(&2, &2, H.I64, Bool, (Some{x}), v => Cmp.is_eq(H.i64_cmp(v, H.i64_of_i32(0))), False{}), rf_is_zero(t))

def rf_strip.of(shrink: Bool, zero: Bool, +ar: O.Arena, self: U32) -> M.Hop:
  match shrink:
    case True{} : match zero:
                  case True{} : M.Hop{ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)}
                  case False{}: M.Hop{ar, self}
    case False{}: M.Hop{ar, self}

def strip_zero_offset_shrink(+ar: O.Arena, +self: U32) -> M.Hop:
  rf_strip.of(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsSHRINK{}),
              Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsSHRINK{}), H.when_some(&1, &2, List<&2, H.I64>, Bool, (M.as_shape(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))), xs => rf_is_zero(xs), False{})),
              ar, self)

def rf_strip_ix(ar: O.Arena, self: U32) -> U32:
  M.hop_ix(strip_zero_offset_shrink(ar, self))

# `no_indexing_calls` -- rangeify.py:143-158. fully ported. the mstack arm builds a
type Bld is Data:
  Bld{ar: O.Arena, ys: List<&2, U32>}

def Bld.ar(b: Bld) -> O.Arena:
  match b:
    case Bld{ar, ys}: ar

def Bld.ys(b: Bld) -> List<&2, U32>:
  match b:
    case Bld{ar, ys}: ys

def nic.of(ix: Bool, sh: Bool, ar: O.Arena, x: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match ix:
    case True{} : List.append(&2, U32, acc, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0)])
    case False{}: match sh:
                  case True{} : List.append(&2, U32, acc, [rf_strip_ix(ar, x)])
                  case False{}: List.append(&2, U32, acc, [x])

def nic.mstack_srcs.go(+ar: O.Arena, ss: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{} : acc
    case s <> t: nic.mstack_srcs.go(ar, t, List.append(&2, U32, acc, [rf_strip_ix(ar, s)]))

def nic.two(+ar: O.Arena, +x: U32, acc: List<&2, U32>, ms: Bool) -> Bld:
  match ms:
    case True{} : Bld{M.hop_ar(M.mp_hit(O.UOp.new(ar, O.OpsMSTACK{}, nic.mstack_srcs.go(ar, O.Node.src(O.Arena.node(ar, x)), Nil{}), O.ANone{}, O.TNone{}))),
                      List.append(&2, U32, acc, [M.hop_ix(M.mp_hit(O.UOp.new(ar, O.OpsMSTACK{}, nic.mstack_srcs.go(ar, O.Node.src(O.Arena.node(ar, x)), Nil{}), O.ANone{}, O.TNone{})))])}
    case False{}: Bld{ar, nic.of(O.eq_op(O.Node.op(O.Arena.node((ar), (x))), O.OpsINDEX{}), O.eq_op(O.Node.op(O.Arena.node((ar), (x))), O.OpsSHRINK{}), ar, x, acc)}

def nic.go(fuel: Nat, +b: Bld, todo: List<&2, U32>) -> Bld:
  match fuel:
    case 0n   : b
    case 1n+p : match todo:
                case Nil{}    : b
                case +x <> t  : nic.go(p, nic.two((Bld.ar(b)), x, (Bld.ys(b)), O.eq_op(O.Node.op(O.Arena.node(((Bld.ar(b))), (x))), O.OpsMSTACK{})), t)

# the rule: the fold, then the rebuild in the arena the fold ended with.
def no_indexing_calls(+ar: O.Arena, +self: U32) -> M.Hop:
  M.mp_replace(O.Node.op(O.Arena.node(Bld.ar((nic.go((O.Arena.budget(ar)), Bld{ar, Nil{}}, O.Node.src(O.Arena.node(ar, self))))), self)), O.Node.arg(O.Arena.node(Bld.ar((nic.go((O.Arena.budget(ar)), Bld{ar, Nil{}}, O.Node.src(O.Arena.node(ar, self))))), self)), Bld.ar((nic.go((O.Arena.budget(ar)), Bld{ar, Nil{}}, O.Node.src(O.Arena.node(ar, self))))), self, Bld.ys((nic.go((O.Arena.budget(ar)), Bld{ar, Nil{}}, O.Node.src(O.Arena.node(ar, self))))))

# `renumber_range` -- rangeify.py:299-303. FULLY PORTED, and the FIRST place this file has
def rf_renumber.of(tagged: Bool, +ar: O.Arena, +self: U32, n: U32) -> M.Hop:
  match tagged:
    case True{} : M.mp_hit(O.UOp.new(ar, O.OpsRANGE{}, O.Node.src(O.Arena.node(ar, self)),
                                    O.ARange{[n], rf_axis(ar, self)}, O.TNone{}))
    case False{}: M.Hop{ar, 0}

def rf_renumber(+ar: O.Arena, +self: U32, n: U32) -> M.Hop:
  rf_renumber.of(rf_tag_is_empty(ar, self), ar, self, n)

# `x.rtag` -- ops.py:257 -- is `replace(tag=tag)`: a rebuild with a NEW tag and
def rf_rtag.found(+ar: O.Arena, +self: U32, t: O.Tag) -> O.Found:
  O.UOp.new(ar, O.Node.op(O.Arena.node(ar, self)), O.Node.src(O.Arena.node(ar, self)), O.Node.arg(O.Arena.node(ar, self)), t)

# `pm_add_param_range_tags` -- rangeify.py:330-333. FULLY PORTED.

# rule FIRES when its op set is a subset of `ler` (ops.py:1609), and the empty set is a
def rf_early.go(+have: List<&2, O.Op>, rej: List<&2, O.Op>) -> Bool:
  match rej:
    case Nil{}: True{}
    case o <> t: Bool.and(O.op_in(have, o), rf_early.go(have, t))

def rf_claimed(+ar: O.Arena, +self: U32, ops: List<&2, O.Op>, rej: List<&2, O.Op>) -> Bool:
  Bool.and(O.op_in(ops, O.Node.op(O.Arena.node(ar, self))), rf_early.go(O.pm_ler((ar), (self)), (rej)))

# the pattern's own half: `UPat.var("x").store(UPat.var("x"))` is a two-src STORE
def rb_1(+ar: O.Arena, +self: U32) -> M.Hop:
  H.if_lazy(&2, M.Hop, Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 2), U32.is_eq(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))), z => M.mp_hit(O.UOp.new(ar, O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{})), z => M.Hop{ar, 0})

# rb_0: `remove_bufferize` -- rangeify.py:48-102, and it is NOT PORTED. The wall is spelled
def rb_0_map.go(+bs: List<&2, U32>, +rs: List<&2, U32>, +m: Map<&2, U32>) -> Map<&2, U32>:
  match bs rs:
    case Nil{} Nil{}: m
    case b <> bt r <> rt: rb_0_map.go(bt, rt, Map.set(&2, U32, m, U32.show(b), r))
    case _ _: m

def rb_0.pick(p: (O.Arena & Maybe<&2, U32> & Map<&2, U32>), +self: U32) -> M.Hop:
  (ar, m, _) = p
  match m:
    case Some{n}: M.Hop{ar, n}
    case None{}: M.Hop{ar, self}

def rb_0(+ar: O.Arena, +self: U32) -> M.Hop:
  +buf = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)
  +val = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, buf)), U32.to_nat(0)), 0)
  +m = rb_0_map.go((O.Arena.src_from(ar, buf, 1)), (O.Arena.src_from(ar, self, 1)), Map.new(&2, U32))
  rb_0.pick(CG.UOp.substitute(ar, val, m), self)

def rb_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsINDEX{}],         [O.OpsSTAGE{}]},   # 133  src.f(STAGE).f(INDEX)
   O.PMEntry{1, [O.OpsSTORE{}],         Nil{}},            # 135  x.store(x) -> NOOP
   O.PMEntry{2, [O.OpsEND{}],           [O.OpsNOOP{}]}]    # 137  END(NOOP) -> NOOP

def nic_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsCALL{}], Nil{}}]   # 161  u -> no_indexing_calls(u)

# TABLE 3: `pm_no_views` -- rangeify.py:367-168. ONE RULE, body FULLY PORTED, and it is the
# (ops.py:206), which is why `GroupOp.movement` includes it.
def rf_is_bufid5(op: O.Op) -> Bool:
  match op:
    case O.OpsAFTER{}  : True{}
    case O.OpsPARAM{}  : True{}
    case O.OpsUNSHARD{}: True{}
    case O.OpsMSTACK{} : True{}
    case O.OpsBUFFER{} : True{}
    case O.OpsALLOC{}  : True{}
    case _: False{}

def nv_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsRESHAPE{}, O.OpsSHRINK{}], Nil{}}]   # 166  v -> v.src[0]

def aprt_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsPARAM{}, O.OpsRANGE{}], Nil{}}]   # 332  x -> None if ALU PARAM else x.rtag(())

# TABLE 5: `split_kernels` -- rangeify.py:346-348. ONE RULE, and its body `split_store`
def db_n(n: Maybe<&2, U32>, +pa: O.ParamArg, +ar: O.Arena, slot: U32) -> Maybe<&2, O.Found>:
  match n:
    case Some{k}:
      Some{O.UOp.new.param(ar, O.OpsPARAM{}, Some{k},
             O.AParam{O.ParamArg{(slot), (O.ParamArg.dtype(pa)), None{}, None{}, (O.ParamArg.addrspace(pa)), (O.ParamArg.device(pa)), False{}, None{}, None{}, False{}, None{}, None{}}},
             O.TNone{})}
    case None{}: None{}

def db_argm(arg: O.Arg, n: Maybe<&2, U32>, +ar: O.Arena, slot: U32) -> Maybe<&2, O.Found>:
  match arg:
    case O.AParam{pa}: db_n(n, pa, ar, slot)
    case _: None{}

# `if any(r.axis_type is not DEVICE for r in x.ranges)` -- rangeify.py:327. `x.ranges` is
def sk_ax(ax: O.AxisType) -> Bool:
  match ax:
    case O.AXIS_DEVICE{}: True{}
    case _: False{}

def sk_axs.go(+ar: O.Arena, +rs: List<&2, U32>, ok: Bool) -> Bool:
  match rs:
    case Nil{}: ok
    case r <> t: sk_axs.go(ar, t, Bool.and(ok, sk_ax(rf_axis(ar, r))))

def sk_aft.go(+ar: O.Arena, +tb: F.Table, +ns: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ns:
    case Nil{}: acc
    case x <> t:
      +u = Bool.pick(List<&2, U32>, O.eq_op(O.Node.op(O.Arena.node(ar, x)), O.OpsAFTER{}),
                     F.set_union(acc, F.Rng.rs(F.rng_of(ar, F.rng_sweep(ar, tb), x))), acc)
      sk_aft.go(ar, tb, t, u)

def sk_rg_del.go(+xs: List<&2, U32>, +ds: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t: sk_rg_del.go(t, ds, Bool.pick(List<&2, U32>, F.mem_u32(ds, x), acc, List.append(&2, U32, acc, [x])))

def sk_open(+ar: O.Arena, +self: U32) -> Bool:
  +g = F.ranged(ar)
  +r = F.rng_of(F.Ranged.ar(g), F.Ranged.rt(g), self)
  +tb = F.Folded.t(F.folded(ar))
  +ended = Maybe.default(&2, List<&2, U32>, F.fold.ended(ar, tb, self), Nil{})
  +afts = sk_aft.go(ar, tb, O.UOp.toposort(O.Arena.budget(ar), ar, self), Nil{})
  Bool.and(F.Rng.ok(r),
           sk_axs.go(ar, sk_rg_del.go(sk_rg_del.go(F.Rng.rs(r), ended, Nil{}), afts, Nil{}), True{}))

def sk_mem.go(+xs: List<&2, U32>, +n: U32, seen: Bool) -> Bool:
  match xs:
    case Nil{}: seen
    case x <> t: sk_mem.go(t, n, Bool.or(seen, U32.is_eq(x, n)))

def sk_mem(+xs: List<&2, U32>, n: U32) -> Bool: sk_mem.go(xs, n, False{})

def sk_addl(add: Bool, n: U32, +bs: List<&2, U32>) -> List<&2, U32>:
  match add:
    case True{} : List.append(&2, U32, bs, [n])
    case False{}: bs

def sk_todo(descend: Bool, +ss: List<&2, U32>, +t: List<&2, U32>) -> List<&2, U32>:
  match descend:
    case True{} : List.concat(&2, U32, [ss, t])
    case False{}: t

def sk_walk(fuel: Nat, todo: List<&2, U32>,
            acc: (O.Arena & List<&2, U32> & List<&2, U32> & List<&2, U32> & Bool)) ->
            (O.Arena & List<&2, U32> & List<&2, U32> & List<&2, U32> & Bool):
  match fuel:
    case 0n: acc
    case 1n+p:
      match todo:
        case Nil{}: acc
        case +n <> t:
          (+ar, +bs, +rs, +sn, bad) = acc
          +seen = sk_mem(sn, n)
          +take = Bool.not(seen)
          +ispar = O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsPARAM{})
          +isbuf = Bool.or(O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsBUFFER{}),
                    Bool.or(O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsALLOC{}),
                     Bool.or(O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsMSTACK{}), O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsMSELECT{}))))
          +isrng = O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsRANGE{})
          # `handle_after` -- rangeify.py:290-296 -- IS NOT A REFUSAL. Upstream REPLACES the AFTER
          +isafter = O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsAFTER{})
          # `to_define_global` (`rangeify.py:283-296`) DOES NOT NAME A STAGE AT ALL: A
          +isref = Bool.or(O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsSTAGE{}), O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsCALL{}))
          +alu = Bool.and(ispar, H.when_some(&2, &2, S.Addr, Bool, (F.addrspace_of.param(O.Node.arg(O.Arena.node(ar, n)))), x => O.eq_addr(x, S.Aalu{}), False{}))
          +addbuf = Bool.and(take, Bool.or(isbuf, Bool.or(isafter, Bool.and(ispar, Bool.not(alu)))))
          +refuse = Bool.and(take, Bool.or(isref, alu))
          +descend = Bool.and(take, Bool.not(Bool.or(isbuf, Bool.or(ispar, Bool.or(isrng, Bool.or(isafter, isref))))))
          sk_walk(p, sk_todo(descend, O.Node.src(O.Arena.node(ar, n)), t),
                  (ar, sk_addl(addbuf, n, bs), sk_addl(Bool.and(take, isrng), n, rs),
                   sk_addl(take, n, sn), Bool.or(bad, refuse)))

def sk_mset(hit: Bool, key: String, v: U32, +dv: Map<&2, U32>) -> Map<&2, U32>:
  match hit:
    case True{} : Map.set(&2, U32, dv, key, v)
    case False{}: dv

# `after.buf_uop` IS `after.src[0]` (`ops.py:246`'s `buf_uop` arm reads the base), so debuf reads
def sk_dbuf(+ar: O.Arena, +i: U32, +b: U32) -> Maybe<&2, O.Found>:
  H.if_lazy(&2, Maybe<&2, O.Found>, O.eq_op(O.Node.op(O.Arena.node(ar, b)), O.OpsAFTER{}), z => db_argm(O.Node.arg(O.Arena.node(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, b)), U32.to_nat(0)), 0)))), O.ParamArg.size(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, b)), U32.to_nat(0)), 0))), ar, i), z => db_argm(O.Node.arg(O.Arena.node(ar, b)), O.ParamArg.size(ar, b), ar, i))

def sk_db.go(+bs: List<&2, U32>, +i: U32,
             acc: (O.Arena & Map<&2, U32> & Bool)) -> (O.Arena & Map<&2, U32> & Bool):
  match bs:
    case Nil{}: acc
    case b <> t:
      (+ar, +dv, bad) = acc
      +m = sk_dbuf(ar, i, b)
      +hit = H.when_some(&2, &2, O.Found, Bool, m, _ => True{}, False{})
      +f = Maybe.default(&2, O.Found, m, O.Found{ar, 0})
      sk_db.go(t, U32.add(i, 1),
               (O.Found.ar(f), sk_mset(hit, U32.show(b), O.Found.i(f), dv), Bool.or(bad, Bool.not(hit))))

# `pm_renumber_range` -- rangeify.py:332. Ids start at 0 so two kernels doing the same work
def sk_rg.go(+rs: List<&2, U32>, +i: U32,
             acc: (O.Arena & Map<&2, U32> & Bool)) -> (O.Arena & Map<&2, U32> & Bool):
  match rs:
    case Nil{}: acc
    case r <> t:
      (+ar, +dv, bad) = acc
      +f = O.UOp.new(ar, O.OpsRANGE{}, O.Node.src(O.Arena.node(ar, r)), O.ARange{[i], rf_axis(ar, r)}, O.TNone{})
      sk_rg.go(t, U32.add(i, 1), (O.Found.ar(f), Map.set(&2, U32, dv, U32.show(r), O.Found.i(f)), bad))

# `ret.sink(arg=KernelInfo()).call(*lctx.map.values())` -- rangeify.py:335. `UOp.sink` here
def sk_build(+ar: O.Arena, +body: U32, +bufs: List<&2, U32>) -> O.Found:
  +sk = O.UOp.new(ar, O.OpsSINK{}, [body], O.AKernel{O.KernelInfo.of()}, O.TNone{})
  O.UOp.new(O.Found.ar(sk), O.OpsCALL{}, List.concat(&2, U32, [[O.Found.i(sk)], bufs]), O.ANone{}, O.TNone{})

def sk_out(p: (O.Arena & Maybe<&2, U32> & Map<&2, U32>), +bufs: List<&2, U32>, +self: U32) -> M.Hop:
  (ar, mi, dv) = p
  match mi:
    case Some{b}: M.mp_hit(sk_build(ar, b, bufs))
    case None{} : M.mp_hit(sk_build(ar, self, bufs))

def sk_bad2(bad2: Bool, +a1: O.Arena, +dv: Map<&2, U32>, +bs: List<&2, U32>, +self: U32) -> M.Hop:
  match bad2:
    case True{} : M.Hop{a1, 0}
    case False{}: sk_out(CG.UOp.substitute(a1, self, dv), bs, self)

# A destructure is legal only on a PARAMETER, so a helper carries each computed tuple.
def sk_fin2(p: (O.Arena & Map<&2, U32> & Bool), +bs: List<&2, U32>, +self: U32) -> M.Hop:
  (a1, dv, bad2) = p
  sk_bad2(bad2, a1, dv, bs, self)

def sk_bad(bad: Bool, +a0: O.Arena, +bs: List<&2, U32>, +rs: List<&2, U32>, +self: U32) -> M.Hop:
  match bad:
    case True{}: M.Hop{a0, 0}
    case False{}: sk_fin2(sk_rg.go(rs, 0, sk_db.go(bs, 0, (a0, Map.new(&2, U32), False{}))), bs, self)

def sk_fin(p: (O.Arena & List<&2, U32> & List<&2, U32> & List<&2, U32> & Bool), +self: U32) -> M.Hop:
  (+a0, +bs, +rs, sn, bad) = p
  sk_bad(bad, a0, bs, rs, self)

def sk_go(open: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match open:
    case False{}: M.Hop{ar, 0}
    case True{}: sk_fin(sk_walk(O.Arena.budget(ar), [self], (ar, Nil{}, Nil{}, Nil{}, False{})), self)

# `split_store` -- rangeify.py:326-341. Five steps: the open-range gate, the local
def sk_0(+ar: O.Arena, +self: U32) -> M.Hop: sk_go(sk_open(ar, self), ar, self)

def sk_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsSTORE{}, O.OpsEND{}], Nil{}}]   # 347  x -> split_store(x)

# table 6: `pm_gate_substitute` -- rangeify.py:45-47. one rule, and it is the odd one out in
def gs_0(+ar: O.Arena, self: U32) -> M.Hop: M.Hop{ar, 0}

def gs_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsSPECIAL{}, O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsEXTERN{}, O.OpsNOOP{}, O.OpsREWRITE_ERROR{}, O.OpsPARAM{}, O.OpsREFPARAM{}, O.OpsCALL{}, O.OpsPROGRAM{}, O.OpsLINEAR{}, O.OpsSOURCE{}, O.OpsBINARY{}, O.OpsPYLITERAL{}, O.OpsSINK{}, O.OpsAFTER{}, O.OpsSTACK{}, O.OpsGETADDR{}, O.OpsINDEX{}, O.OpsSHRINK{}, O.OpsLOAD{}, O.OpsSTORE{}, O.OpsWMMA{}, O.OpsCAST{}, O.OpsBITCAST{}, O.OpsEXP2{}, O.OpsLOG2{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsRECIP{}, O.OpsNEG{}, O.OpsTRUNC{}, O.OpsADD{}, O.OpsMUL{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsTRUNCDIV{}, O.OpsMAX{}, O.OpsTRUNCMOD{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCMPEQ{}, O.OpsXOR{}, O.OpsOR{}, O.OpsAND{}, O.OpsTHREEFRY{}, O.OpsSUB{}, O.OpsFDIV{}, O.OpsPOW{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsWHERE{}, O.OpsMULACC{}, O.OpsBARRIER{}, O.OpsRANGE{}, O.OpsIF{}, O.OpsEND{}, O.OpsENDIF{}, O.OpsBACKEDGE{}, O.OpsCONTIGUOUS_BACKWARD{}, O.OpsDETACH{}, O.OpsSTAGE{}, O.OpsCOPY{}, O.OpsMSELECT{}, O.OpsMSTACK{}, O.OpsNATIVE{}, O.OpsRESHAPE{}, O.OpsPERMUTE{}, O.OpsEXPAND{}, O.OpsPAD{}, O.OpsUNSHARD{}, O.OpsREDUCE{}, O.OpsALLREDUCE{}], Nil{}}]   # 47  b -> raise BottomUpGate (a no-answer here)

def rf_foreign(src: String, +ar: O.Arena, self: U32) -> M.Hop: M.Hop{ar, 0}

# is `def f(self, op, kwargs): return UPat(op, src=(self,), kwargs)` (ops.py:1449):




# `pm_mops` -- schedule/prepare.py:76-83, THREE rules, and this file needs all
def rf_mops_fb(ar: O.Arena) -> M.Hop: rf_foreign("prepare.py:78", ar, 0)
def rf_mops_af(ar: O.Arena) -> M.Hop: rf_foreign("prepare.py:80", ar, 0)
def rf_mops_en(ar: O.Arena) -> M.Hop: rf_foreign("prepare.py:82", ar, 0)

# TABLE 7: `pm_const_buffer_folding` -- rangeify.py:115-129. NINE RULES: the three `pm_mops`
def ct_6_casted(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsCAST{}), U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 1))

# `allow_any_len`, so `UPat.__init__` (ops.py:1478-1481) sets `required_len = 1`
def ct_6_pat(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsINDEX{}), U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 1)),
           Bool.or(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsCONST{}),
                   ct_6_casted(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))))

# INDEX over a CONST is exactly what `_mop_index` (prepare.py:67) builds, so the node is
# ct_4: `remove_noop_bufferize` -- rangeify.py:104-106. The CLAIM is ported and CORRECTED;
def rf_stage_tail(+ar: O.Arena, b2: U32, idx: U32) -> Bool:
  O.eq_u32(O.Arena.src_from(ar, b2, 1), O.Arena.src_from(ar, idx, 1))

def rf_same_tail(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsINDEX{}), rf_stage_tail(ar, self, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))

def ct_4(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  H.if_lazy(&2, M.Hop, rf_same_tail(ar, self), z => M.Hop{ar, 0}, z => M.Hop{ar, 0})

# ct_5: `b.const_like(c.val)` -- rangeify.py:120. The CLAIM is ported here (it was
def ct_5_claim(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsSTAGE{}),
           Bool.and(U32.is_ge(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 1),
                    Bool.or(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsCONST{}),
                            ct_6_casted(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))))

def ct_7_claim(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsINDEX{}),
           Bool.and(U32.is_ge(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 1),
                    O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsAFTER{})))

# ct_8: the deviceless-mstack arm -- rangeify.py:127-128. the claim and the rebuild are
def ct_8_claim(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsINDEX{}),
           Bool.and(U32.is_ge(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 1),
                    O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsMSTACK{})))

def ct_8.of(devless: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match devless:
    case True{} : M.mp_replace(O.Node.op(O.Arena.node(ar, self)), O.Node.arg(O.Arena.node(ar, self)), ar, self,
                               List.append(&2, U32, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(0)), 0)], O.Arena.src_from(ar, self, 1)))
    case False{}: M.Hop{ar, 0}

def rf_dev_is_none(+fx: F.Folded, +s: U32) -> Bool:
  H.when_some(&2, &2, S.Dev, Bool, (Maybe.default(&2, Maybe<&2, S.Dev>, (F.fold.device(rf_ar(fx), rf_tb(fx), s)), None{})), d => Bool.not(True{}), True{})

def ct_8(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  ct_8.of(Bool.and(ct_8_claim(ar, self),
                   rf_dev_is_none(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(0)), 0))), ar, self)

# rangeify.py:116 and every own tag is (line, tag - 3).
def ct_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsINDEX{}],  Nil{}},                   # prepare.py:78  FOREIGN
   O.PMEntry{1, [O.OpsAFTER{}],  Nil{}},                   # prepare.py:80  FOREIGN
   O.PMEntry{2, [O.OpsEND{}],  Nil{}},                   # prepare.py:82  FOREIGN
   O.PMEntry{3, [O.OpsSTAGE{}],   Nil{}},                   # 116  b -> cleanup_dead_axes
   O.PMEntry{4, [O.OpsSTAGE{}],   [O.OpsINDEX{}]},          # 118  INDEX.f(STAGE) -- root STAGE
   O.PMEntry{5, [O.OpsSTAGE{}],   Nil{}},                   # 120  CONST.f(STAGE) -- root STAGE
   O.PMEntry{6, [O.OpsINDEX{}],   Nil{}},                   # 122  INDEX(const) -> const
   O.PMEntry{7, [O.OpsINDEX{}],   [O.OpsAFTER{}]},          # 124  AFTER.f(INDEX) -- root INDEX
   O.PMEntry{8, [O.OpsINDEX{}],   [O.OpsMSTACK{}]}]         # 127  MSTACK.f(INDEX) -- root INDEX

# TABLE 8: `pm_flatten_bufferize` -- rangeify.py:235-244. ONE RULE, the SMALLEST table in
def fb_pos.go(fuel: Nat, +n: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match fuel:
    case 0n: acc
    case 1n++p:
      +v = U32.sub(U32.sub(n, U32.from_nat(p)), 1)
      fb_pos.go(p, n, List.append(&2, U32, acc, [v]))

def fb_tbl.go(+ns: List<&2, U32>, +acc: List<&2, IX.IxRange>) -> List<&2, IX.IxRange>:
  match ns:
    case Nil{}: acc
    case n <> t: fb_tbl.go(t, List.append(&2, IX.IxRange, acc, [IX.ix_rg_n(n)]))

# THE SHAPE IS THE VALUE'S, NOT THE STAGE'S. `ops.py:360-362` gives a STAGE
def fb_vdims(+ar: O.Arena, +tb: F.Table, +self: U32) -> List<&2, U32>:
  IX.rr_dims(ar, tb, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))

def fb_closed(+ar: O.Arena, +self: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.Arena.src_from(ar, self, 1)))

# THE ANSWER: `RESHAPE(STAGE(value, expr), shape)`.
def fb_mk.fin(p: (O.Arena & List<&2, IX.IxRange>), +self: U32, +dims: List<&2, U32>) -> M.Hop:
  (+ar, +es) = p
  +f = IX.ix_rg_node(O.AXIS_WEAK{}, ar, IX.ix_tbl_at(es, 0))
  +st = O.UOp.new(O.Found.ar(f), O.OpsSTAGE{}, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), O.Found.i(f)], O.ANone{}, O.TNone{})
  +sh = O.shape_arg_found(O.Found.ar(st), dims)
  M.mp_hit(O.UOp.new(O.Found.ar(sh), O.OpsRESHAPE{}, [O.Found.i(st), O.Found.i(sh)], O.ANone{}, O.TNone{}))

def fb_mk.build(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  +tb = F.Folded.t(fx)
  +dims = fb_vdims(ar, tb, self)
  +cl = O.Arena.src_from(ar, self, 1)
  fb_mk.fin(IX.rr_reshape(ar, [H.prod_u32(dims)], dims, fb_pos.go(U32.to_nat((fb_closed(ar, self))), (fb_closed(ar, self)), Nil{}), fb_tbl.go(cl, Nil{})), self, dims)

def fb_mk.pick(ok: Bool, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : fb_mk.build(fx, ar, self)
    case False{}: M.Hop{ar, 0}

def rf_fb_collapse(two: Bool, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match two:
    case True{} : M.Hop{ar, 0}
    case False{}: fb_mk.pick(H.if_lazy(&2, Bool, U32.is_eq(fb_closed(ar, self), U32.from_nat(List.length(&2, U32, fb_vdims(ar, (F.Folded.t(fx)), self)))), z => Bool.not(U32.is_zero(fb_closed(ar, self))), z => False{}), fx, ar, self)

def rf_fb_two(+ar: O.Arena, +self: U32) -> Bool:
  U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 2)

def rf_fb_sym.go(+ar: O.Arena, rs: List<&2, U32>, acc: Bool) -> Bool:
  match rs:
    case Nil{} : acc
    case +r <> t: rf_fb_sym.go(ar, t, H.if_lazy(&2, Bool, (Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, r)), O.OpsRANGE{}), Bool.not(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, r)), U32.to_nat(0)), 0))), O.OpsCONST{})))), w0 => True{}, w0 => acc))

def rf_fb_sym(+ar: O.Arena, self: U32) -> Bool:
  rf_fb_sym.go(ar, O.Arena.src_from(ar, self, 1), False{})

def fb_0(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  rf_fb_collapse(rf_fb_two(ar, self), fx, ar, self)

def fb_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsSTAGE{}], Nil{}}]   # 244  x -> flatten_bufferize(x)

# TABLE 9: `to_define_global` -- rangeify.py:311-328. SEVEN RULES, and it is the one table
def dg_3(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  H.if_lazy(&2, M.Hop, rf_addr_eq(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), S.Aalu{}), z => M.Hop{ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)}, z => M.Hop{ar, 0})

# dg_2: the PARAM rule -- rangeify.py:315-316. The CONDITION is fully ported and
def rf_param_slot(ok: Bool, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.Hop{ar, 0}
    case False{}: M.Hop{ar, 0}

# (ops.py:244) and `None != ()`, so an UNTAGGED PARAM takes the branch -- which
def rf_param_tagged(+ar: O.Arena, +self: U32) -> Bool: rf_tag_is_empty(ar, self)

def rf_param_alu(+fx: F.Folded, +self: U32) -> Bool: rf_addr_eq(fx, self, S.Aalu{})

def dg_2(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  rf_param_slot(Bool.or(rf_param_tagged(ar, self),
                        Bool.or(rf_param_alu(fx, self), H.when_some(&2, &2, List<&2, O.Sint>, Bool, (Maybe.default(&2, Maybe<&2, List<&2, O.Sint>>, (F.fold.shape(rf_ar(((fx))), rf_tb(((fx))), ((self)))), None{})), ds => Bool.not(Nat.is_eq(List.length(&2, O.Sint, ds), 0n)), True{}))), ar, self)

def dg_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsSTORE{}],  Nil{}},                     # 312  x -> check_buf_states
   O.PMEntry{1, [O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsMSTACK{}, O.OpsMSELECT{}], Nil{}},  # 313  debuf
   O.PMEntry{2, [O.OpsPARAM{}],  Nil{}},                     # 315  PARAM -> debuf if a slot
   O.PMEntry{3, [O.OpsINDEX{}],  [O.OpsPARAM{}]},            # 319  INDEX(PARAM) -> PARAM
   O.PMEntry{4, [O.OpsAFTER{}],  Nil{}},                     # 321  after -> handle_after
   O.PMEntry{5, [O.OpsSTAGE{}],  Nil{}},                     # 324  b -> drop device
   O.PMEntry{6, [O.OpsRANGE{}],  Nil{}}]                     # 327  r -> renumber_range

# TABLE 10: `pm_limit_bufs` -- rangeify.py:170-198. ONE RULE, and the rule with the MOST wall

# `set.union(GroupOp.Binary, GroupOp.Ternary)` -- the pdict key, twenty-one ops.
def lb_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsADD{}, O.OpsMUL{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsTRUNCDIV{}, O.OpsMAX{}, O.OpsTRUNCMOD{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCMPEQ{}, O.OpsXOR{}, O.OpsOR{}, O.OpsAND{}, O.OpsSUB{}, O.OpsFDIV{}, O.OpsPOW{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsMULACC{}, O.OpsWHERE{}, O.OpsTHREEFRY{}], Nil{}}]   # 198  root -> _limit_bufs(ctx, root)

# TABLE 11: `pm_add_buffers` -- rangeify.py:364-272. TEN RULES, the BIGGEST composition in
def ab_7_srcs.go(+ar: O.Arena, ss: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{} : acc
    case +x <> t: ab_7_srcs.go(ar, t, List.append(&2, U32, (acc), [H.if_lazy(&2, U32, O.eq_op(O.Node.op(O.Arena.node(ar, x)), O.OpsRESHAPE{}), z => Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0), z => x)]))

def ab_7(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  M.mp_replace(O.Node.op(O.Arena.node(ar, self)), O.Node.arg(O.Arena.node(ar, self)), ar, self, ab_7_srcs.go(ar, O.Node.src(O.Arena.node(ar, self)), Nil{}))

def ab_8(+fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  H.if_lazy(&2, M.Hop, Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsSTORE{}), Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 2), Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))), O.OpsCONST{}), O.eq_arg(O.Node.arg(O.Arena.node((ar), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0)))), O.APy{O.CInvalid{}})))), z => M.mp_hit(O.UOp.new(ar, O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{})), z => M.Hop{ar, 0})

def ab_4_claim(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsSTAGE{}), U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 2))

# ab_5: the weak-cast INDEX arm -- rangeify.py:259-260. NOT PORTED as a rewrite
def ab_5_claim(+fx: F.Folded, +ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsINDEX{}),
           Bool.and(U32.is_ge(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 1), Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))), O.OpsCAST{}), Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))))), 1), H.when_some(&2, &2, S.Dt, Bool, (F.fold.dt(rf_ar(fx), rf_tb(fx), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))), d => rf_weak_cls(S.Dt.cls(d)), False{})))))

def ab_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsINDEX{}], Nil{}},                        # prepare.py:78  FOREIGN
   O.PMEntry{1, [O.OpsAFTER{}], Nil{}},                        # prepare.py:80  FOREIGN
   O.PMEntry{2, [O.OpsEND{}], Nil{}},                        # prepare.py:82  FOREIGN
   O.PMEntry{3, [O.OpsSTAGE{}], Nil{}},                      # 244  pm_flatten_bufferize
   O.PMEntry{4, [O.OpsSTAGE{}], Nil{}},                      # 255  x -> bufferize_to_store
   O.PMEntry{5, [O.OpsINDEX{}], [O.OpsCAST{}]},              # 259  INDEX(weak CAST)
   O.PMEntry{6, [O.OpsMSELECT{}, O.OpsMSTACK{}], [O.OpsRESHAPE{}]},  # 263  reshape through
   O.PMEntry{7, [O.OpsCALL{}], Nil{}},                       # 267  drop RESHAPEs
   O.PMEntry{8, [O.OpsSTORE{}], [O.OpsCONST{}]},            # 270  invalid write -> NOOP
   O.PMEntry{9, [O.OpsAFTER{}], Nil{}}]                      # 271  remove_noop_afters

# `ret is not uop` -- tinygrad/uop/ops.py:1618 -- IS `M.hop_self`, applied ONCE PER TABLE in
# THE ENGINE, ONCE. `ops.py:1604-1611` is `pdict`, the claim test, the tag's body,
# then `ret is not uop` -- the same four steps for every table, and the families
# below differed only in WHICH table and WHICH bodies. A family is now a NUMBER:
# four answer from `(ar, self)`, six also read the fold. The loop exists once.
def pm0_dispatch.go(fam: U32, tag: U32, +ar: O.Arena, +self: U32) -> M.Hop:
  match fam:
    case 0:
      match tag:
        case 0: rb_0(ar, self)
        case 1: rb_1(ar, self)
        case 2: H.if_lazy(&2, M.Hop, O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsNOOP{}), z => M.Hop{ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)}, z => M.Hop{ar, 0})
        case _: M.Hop{ar, 0}
    case 1:
      match tag:
        case 0: no_indexing_calls(ar, self)
        case _: M.Hop{ar, 0}
    case 2:
      match tag:
        case 0: H.if_lazy(&2, M.Hop, Bool.and(Bool.or(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsRESHAPE{}), O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsSHRINK{})), Bool.and(U32.is_ge(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 1), rf_is_bufid5(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))))), z => M.Hop{ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)}, z => M.Hop{ar, 0})
        case _: M.Hop{ar, 0}
    case _:
      match tag:
        case 0: sk_0(ar, self)
        case _: M.Hop{ar, 0}

def pm1_dispatch.go(fam: U32, tag: U32, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match fam:
    case 0:
      match tag:
        case 0: H.if_lazy(&2, M.Hop, Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsPARAM{}), rf_addr_eq(fx, self, S.Aalu{})), z => M.Hop{ar, 0}, z => M.mp_hit(rf_rtag.found((ar), (self), (O.TTuple{Nil{}}))))
        case _: M.Hop{ar, 0}
    case 1:
      match tag:
        case 0: rf_mops_fb(ar)
        case 1: rf_mops_af(ar)
        case 2: rf_mops_en(ar)
        case 4: ct_4(fx, ar, self)
        case 6: H.if_lazy(&2, M.Hop, ct_6_pat(ar, self), z => M.Hop{ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)}, z => M.Hop{ar, 0})
        case 8: ct_8(fx, ar, self)
        case _: M.Hop{ar, 0}
    case 2:
      match tag:
        case 0: fb_0(fx, ar, self)
        case _: M.Hop{ar, 0}
    case 3:
      match tag:
        case 2: dg_2(fx, ar, self)
        case 3: dg_3(fx, ar, self)
        case 6: rf_renumber(ar, self, 0)
        case _: M.Hop{ar, 0}
    case 5:
      match tag:
        case 0: rf_mops_fb(ar)
        case 1: rf_mops_af(ar)
        case 2: rf_mops_en(ar)
        case 3: fb_0(fx, ar, self)
        case 7: ab_7(fx, ar, self)
        case 8: ab_8(fx, ar, self)
        case 9: remove_noop_afters(ar, self)
        case _: M.Hop{ar, 0}
    case _:
      M.Hop{ar, 0}

def pm0_try.of(fam: U32, ok: Bool, tag: U32, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.hop_self(pm0_dispatch.go(fam, tag, ar, self), self)
    case False{}: M.Hop{ar, 0}

def pm1_try.of(fam: U32, ok: Bool, tag: U32, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match ok:
    case True{} : M.hop_self(pm1_dispatch.go(fam, tag, fx, ar, self), self)
    case False{}: M.Hop{ar, 0}

def pm0_scan(+fam: U32, rs: List<&2, O.PMEntry>, +self: U32, +h: M.Hop) -> M.Hop:
  match rs:
    case Nil{}: h
    case +e <> t: pm0_scan(fam, t, self, M.hop_next(h, pm0_try.of(fam, rf_claimed((M.hop_ar(h)), self, O.PMEntry.ops(e), O.PMEntry.rej(e)), O.PMEntry.tag(e), (M.hop_ar(h)), self)))

def pm1_scan(+fam: U32, rs: List<&2, O.PMEntry>, +fx: F.Folded, +self: U32, +h: M.Hop) -> M.Hop:
  match rs:
    case Nil{}: h
    case +e <> t: pm1_scan(fam, t, fx, self, M.hop_next(h, pm1_try.of(fam, rf_claimed((M.hop_ar(h)), self, O.PMEntry.ops(e), O.PMEntry.rej(e)), O.PMEntry.tag(e), fx, (M.hop_ar(h)), self)))

# THE REWRITE -- ops.py:1604-1611. `ler` is computed ONCE and threaded, which is what
def rb_rewrite(+ar: O.Arena, self: U32) -> M.Hop:
  pm0_scan(0, rb_table(), self, M.Hop{ar, 0})

def nic_rewrite(+ar: O.Arena, self: U32) -> M.Hop:
  pm0_scan(1, nic_table(), self, M.Hop{ar, 0})

def nv_rewrite(+ar: O.Arena, self: U32) -> M.Hop:
  pm0_scan(2, nv_table(), self, M.Hop{ar, 0})

def aprt_rewrite(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  pm1_scan(0, aprt_table(), fx, self, M.Hop{ar, 0})

def sk_rewrite(+ar: O.Arena, self: U32) -> M.Hop:
  pm0_scan(3, sk_table(), self, M.Hop{ar, 0})

def ct_rewrite(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  pm1_scan(1, ct_table(), fx, self, M.Hop{ar, 0})

def fb_rewrite(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  pm1_scan(2, fb_table(), fx, self, M.Hop{ar, 0})

def dg_rewrite(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  pm1_scan(3, dg_table(), fx, self, M.Hop{ar, 0})

def lb_rewrite(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  pm1_scan(4, lb_table(), fx, self, M.Hop{ar, 0})

def ab_rewrite(+fx: F.Folded, ar: O.Arena, self: U32) -> M.Hop:
  pm1_scan(5, ab_table(), fx, self, M.Hop{ar, 0})

def b2u(b: Bool) -> U32:
  match b:
    case True{} : 1
    case False{}: 0

# THE TABLE IS IN `.agents/slop/tables/schedule-rangeify-2350.md` -- `get_kernel_graph` -- rangeify.py:351-376. PORTED AS A STAGE ORDER, and the reason is



type Rep is Data:
  Rep{old: U32, new: U32}

def rep_scan(+rs: List<&2, Rep>, +k: U32, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case Rep{old, new} <> t:
      rep_scan(t, k, H.if_lazy(&2, U32, (U32.is_eq(old, k)), w0 => new, w0 => acc))

# THE CURRENT INDEX of a node: the last map entry for it, or the node itself.
def rep_get(+rs: List<&2, Rep>, +k: U32) -> U32:
  +v = rep_scan(rs, k, 0)
  H.if_lazy(&2, U32, (U32.is_eq(v, 0)), w0 => k, w0 => v)

#   mode 0 = top-down  -- ops.py:1891 puts the matcher in `self.pm`, and it is
type Stg is Data:
  Stg{mode: U32, tabs: List<&2, U32>}


def Stg.tabs(s: Stg) -> List<&2, U32>:
  match s:
    case Stg{mode, tabs}: tabs

# THE SEVEN STAGES of `get_kernel_graph` -- rangeify.py:341-376 -- with the
def eng_stages() -> List<&2, Stg>:
  [Stg{0, Nil{}},         # 1  run_rangeify -- rangeify.py:344 -- NOT PORTED
   Stg{0, [0, 1]},        # 2  symbolic+pm_reduce_simplify+ct+rb -- :347
   Stg{0, [2]},           # 3  pm_limit_bufs -- :351
   Stg{1, [3, 4]},        # 4  pm_add_buffers+pm_add_param_range_tags -- :357
   Stg{0, [5]},           # 5  pm_no_indexing_calls -- :358
   Stg{1, [6]},           # 6  split_kernels -- :359
   Stg{0, [7]}]           # 7  pm_no_views -- :360

type Eng is Data:
  Eng{ar: O.Arena, rep: List<&2, Rep>, fx: F.Folded}

def Eng.ar(+e: Eng) -> O.Arena:
  match e:
    case Eng{ar, rep, fx}: ar

def Eng.rep(+e: Eng) -> List<&2, Rep>:
  match e:
    case Eng{ar, rep, fx}: rep

def Eng.fx(+e: Eng) -> F.Folded:
  match e:
    case Eng{ar, rep, fx}: fx

def eng_fresh(+e: Eng) -> Eng: Eng{Eng.ar(e), Nil{}, Eng.fx(e)}

def eng_fuel(+ar: O.Arena) -> Nat: U32.to_nat(U32.add(O.Arena.n(ar), 4))

def eng_hop_ar(+h: M.Hop) -> O.Arena:
  match h:
    case M.Hop{a, ix}: a

def eng_hop_ix(+h: M.Hop) -> U32:
  match h:
    case M.Hop{a, ix}: ix

def eng_one(stage: U32, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  match stage:
    case 0: ct_rewrite(fx, ar, self)
    case 1: rb_rewrite(ar, self)
    case 2: lb_rewrite(fx, ar, self)
    case 3: ab_rewrite(fx, ar, self)
    case 4: aprt_rewrite(fx, ar, self)
    case 5: nic_rewrite(ar, self)
    case 6: sk_rewrite(ar, self)
    case 7: nv_rewrite(ar, self)
    case 8: fb_rewrite(fx, ar, self)
    case 9: dg_rewrite(fx, ar, self)
    case _: M.Hop{ar, 0}

# (rangeify.py:357) is ONE matcher, so the rules are tried IN ORDER and the
def eng_apply.go(tabs: List<&2, U32>, +fx: F.Folded, +ar: O.Arena, +self: U32, +ans: U32) -> M.Hop:
  match tabs:
    case Nil{}: M.Hop{ar, ans}
    case s <> t:
      +h = eng_one(s, fx, ar, self)
      eng_apply.go(t, fx, eng_hop_ar(h), self, H.if_lazy(&2, U32, (U32.is_eq(ans, 0)), w0 => (eng_hop_ix(h)), w0 => ans))

def eng_apply(st: Stg, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  eng_apply.go(Stg.tabs(st), fx, ar, self, 0)

# THE FIXED POINT. ops.py:1829-1832 (the `bpm` loop) and ops.py:1866-1867 (the
def eng_fix.go(fuel: Nat, +st: Stg, +fx: F.Folded, +ar: O.Arena, +self: U32, fired: Bool, +ix: U32, +h: M.Hop, +last: M.Hop) -> M.Hop:
  match fuel:
    case 0n: last
    case 1n+p:
      match fired:
        case True{}:
          +a = eng_hop_ar(h)
          +fx2 = F.folded.from(a, F.Folded.t(fx), O.Arena.n(F.Folded.ar(fx)))
          +h2 = eng_apply(st, fx2, a, ix)
          eng_fix.go(p, st, fx2, a, ix, Bool.not(U32.is_eq(eng_hop_ix(h2), 0)), eng_hop_ix(h2), h2, h)
        case False{}: last

def eng_fix(+st: Stg, +fx: F.Folded, +ar: O.Arena, +self: U32) -> M.Hop:
  +h = eng_apply(st, fx, ar, self)
  eng_fix.go(eng_fuel(ar), st, fx, ar, self, Bool.not(U32.is_eq(eng_hop_ix(h), 0)), eng_hop_ix(h), h, h)

# THE SRCS, with each child replaced by its CURRENT index.
def eng_srcs.go(+rep: List<&2, Rep>, ss: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}: acc
    case h <> t: eng_srcs.go(rep, t, List.append(&2, U32, acc, [rep_get(rep, h)]))

def eng_ans(+ix: U32, prev: U32) -> U32: H.if_lazy(&2, U32, (U32.is_eq(ix, 0)), w0 => prev, w0 => ix)

# THE MAP ENTRY.
def eng_put(+e: Eng, +n: U32, +h: M.Hop, +fx: F.Folded) -> Eng:
  +ix = eng_hop_ix(h)
  +prev = rep_get(Eng.rep(e), n)
  Eng{eng_hop_ar(h), List.append(&2, Rep, (Eng.rep(e)), [Rep{(n), (eng_ans(ix, prev))}]), fx}

# indices (ops.py:1808) and the table is applied to the rebuild.
def eng_node(st: Stg, +e: Eng, +n: U32) -> Eng:
  +ar = Eng.ar(e)
  +rep = Eng.rep(e)
  +fx = Eng.fx(e)
  +cur = rep_get(rep, n)
  +srcs = eng_srcs.go(rep, O.Node.src(O.Arena.node(ar, cur)), Nil{})
  +f = O.UOp.new(ar, O.Node.op(O.Arena.node(ar, cur)), srcs, O.Node.arg(O.Arena.node(ar, cur)), O.Node.tag(O.Arena.node(ar, cur)))
  +fx1 = F.folded.from(O.Found.ar(f), F.Folded.t(fx), O.Arena.n(F.Folded.ar(fx)))
  +e1 = eng_put(e, n, M.Hop{O.Found.ar(f), O.Found.i(f)}, fx1)
  +h = eng_fix(st, fx1, O.Found.ar(f), O.Found.i(f))
  +fx2 = F.folded.from(eng_hop_ar(h), F.Folded.t(fx1), O.Arena.n(F.Folded.ar(fx1)))
  eng_put(e1, n, h, fx2)

def eng_sweep(ns: List<&2, U32>, +st: Stg, +e: Eng) -> Eng:
  match ns:
    case Nil{}: e
    case n <> t: eng_sweep(t, st, eng_node(st, e, n))

def eng_range.go(ns: List<&2, Nat>, acc: List<&2, U32>) -> List<&2, U32>:
  match ns:
    case Nil{}: acc
    case h <> t: eng_range.go(t, List.append(&2, U32, acc, [U32.from_nat(h)]))

# is one of them. CPython does not enter a CALL's body unless `enter_calls` (`ops.py:298`,
def eng_run(st: Stg, +ar: O.Arena, root: U32) -> Eng:
  eng_sweep(O.toposort(O.Arena.budget(ar), ar, O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{root, False{}}]), False{}}), st,
    eng_fresh(Eng{ar, Nil{}, F.folded(ar)}))

def eng_op_name(op: O.Op) -> String:
  match op:
    case O.OpsCONST{}  : "CONST"
    case O.OpsNOOP{}   : "NOOP"
    case O.OpsEND{}    : "END"
    case O.OpsAFTER{}  : "AFTER"
    case O.OpsINDEX{}  : "INDEX"
    case O.OpsMSTACK{} : "MSTACK"
    case O.OpsRESHAPE{}: "RESHAPE"
    case O.OpsCALL{}   : "CALL"
    case O.OpsSTORE{}  : "STORE"
    case O.OpsSINK{}   : "SINK"
    case _: O.Ops.name.of(op)

def eng_i64key(i: H.I64) -> String:
  match i:
    case H.I64{hi, lo}: String.concat(["c:", U32.show(hi), ":", U32.show(lo)])

def eng_constkey(v: O.Const) -> String:
  match v:
    case O.CInvalid{}: "cinvalid"
    case O.CInt{i}   : eng_i64key(i)
    case _: "cother"

def eng_argkey(+ar: O.Arena, +self: U32, a: O.Arg) -> String:
  match a:
    case O.ANone{}: "none"
    case O.APy{v} : eng_constkey(v)
    case _: "other"

def eng_src_names.go(+ar: O.Arena, ss: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}: acc
    case s <> t: eng_src_names.go(ar, t, List.append(&2, String, acc, [eng_op_name(O.Node.op(O.Arena.node(ar, s)))]))

def eng_dump.push(+seen: List<&2, U32>, n: U32, s: Bool, t: List<&2, U32>, srcs: List<&2, U32>) -> List<&2, U32>:
  match s:
    case True{} : t
    case False{}: List.concat(&2, U32, [t, srcs])

def eng_dump.go(fuel: Nat, todo: List<&2, U32>, +ar: O.Arena, +seen: List<&2, U32>, +n: U32, +acc: List<&2, String>) -> List<&2, String>:
  match fuel:
    case 0n: acc
    case 1n+p:
      match todo:
        case Nil{}: acc
        case n <> t:
          +nn = n
          +s = List.contains(U32, U32.is_eq, seen, nn)
          eng_dump.go(p, eng_dump.push(seen, nn, s, t, O.Node.src(O.Arena.node(ar, nn))), ar,
                      H.if_lazy(&2, List<&2, U32>, s, w0 => seen, w0 => List.append(&2, U32, seen, [nn])), nn, H.if_lazy(&2, List<&2, String>, s, w0 => acc, w0 => List.append(&2, String, acc, [String.concat([eng_op_name(O.Node.op(O.Arena.node(ar, nn))), ":", eng_argkey(ar, nn, O.Node.arg(O.Arena.node(ar, nn))), ":", String.join(eng_src_names.go(ar, O.Node.src(O.Arena.node(ar, nn)), Nil{}), ",")])])))

def eng_dump(+ar: O.Arena, +root: U32) -> String:
  String.join(eng_dump.go(eng_fuel(ar), [root], ar, Nil{}, root, Nil{}), ";")


def eng_run_stages(+stages: List<&2, Stg>, +e: Eng, +root: U32) -> O.Found:
  match stages:
    case Nil{}: O.Found{Eng.ar(e), root}
    case st <> t:
      +e2 = eng_run(st, Eng.ar(e), root)
      +r2 = rep_get(Eng.rep(e2), root)
      eng_run_stages(t, eng_fresh(e2), r2)

# THE STAGES AFTER `run_rangeify` -- `rangeify.py:347-360` -- ON A GRAPH THAT IS
# `tinygrad/schedule/rangeify.py` (its `run_rangeify` at indexing.py:183-210 and the

# WHAT THIS FILE IS. `tinygrad/schedule/indexing.py:183-210` is upstream's


def rr_op_name(op: O.Op) -> String:
  match op:
    case O.OpsCONST{}  : "CONST"
    case O.OpsPARAM{}  : "PARAM"
    case O.OpsBUFFER{} : "BUFFER"
    case O.OpsALLOC{}  : "ALLOC"
    case O.OpsRESHAPE{}: "RESHAPE"
    case O.OpsPERMUTE{}: "PERMUTE"
    case O.OpsEXPAND{} : "EXPAND"
    case O.OpsPAD{}    : "PAD"
    case O.OpsSHRINK{} : "SHRINK"
    case O.OpsSTACK{}  : "STACK"
    case O.OpsMUL{}    : "MUL"
    case O.OpsADD{}    : "ADD"
    case O.OpsSUB{}    : "SUB"
    case O.OpsREDUCE{} : "REDUCE"
    case O.OpsSTORE{}  : "STORE"
    case O.OpsAFTER{}  : "AFTER"
    case O.OpsSINK{}   : "SINK"
    case O.OpsINDEX{}  : "INDEX"
    case O.OpsRANGE{}  : "RANGE"
    case O.OpsEND{}    : "END"
    case O.OpsCALL{}   : "CALL"
    case O.OpsSTAGE{}  : "STAGE"
    case O.OpsWHERE{}  : "WHERE"
    case _: "OTHER"

def rr_src_names.go(+ar: O.Arena, ss: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}: acc
    case s <> t: rr_src_names.go(ar, t, List.append(&2, String, acc, [rr_op_name(O.Node.op(O.Arena.node(ar, s)))]))

def rr_node_str(+ar: O.Arena, +n: U32) -> String:
  String.concat([rr_op_name(O.Node.op(O.Arena.node(ar, n))), ":", RZ.rz_argkey(ar, n), ":",
                 String.join(rr_src_names.go(ar, O.Node.src(O.Arena.node(ar, n)), Nil{}), ",")])

# 2. THE REALIZE MAP -- `pm_generate_realize_map` (`indexing.py:45-54`), FOUR
# RULE 3's BODY: `ctx.realize_map[src] = None` (`indexing.py:35`). IT IS GATED
# RULE 0's BODY: `ix_realize_custom` (`indexing.bend:1010` symbol=ix_realize_custom).

# RULE 2's BODY: `realize_srcs` (`indexing.bend:956` symbol=realize_srcs).

# RULE 1's BODY: `realize` (`indexing.bend:924` symbol=realize).
def rr_is_call(+ar: O.Arena, u: U32) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsCALL{})

def rr_is_mstack(+ar: O.Arena, +u: U32) -> Bool:
  Bool.or(O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsMSELECT{}),
          O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsMSTACK{}))

# (`indexing.py:36-37`) AND THE REALIZED NODE IS WHERE UPSTREAM SEEDS THE PROPAGATION
def rr_realize_one(+ar: O.Arena, +u: U32) -> List<&2, IX.IxReal>:
  Bool.pick(List<&2, IX.IxReal>, O.eq_op(O.Node.op(O.Arena.node((ar), (u))), O.OpsSTORE{}), Bool.pick(List<&2, IX.IxReal>, IX.ix_war_hit(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), List.append(&2, IX.IxReal, [IX.realize(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((ar), (u))), U32.to_nat(1)), 0))], [IX.realize(u)]), [IX.realize(u)]),
    Bool.pick(List<&2, IX.IxReal>, rr_is_mstack(ar, u), IX.realize_srcs(ar, u),
      Bool.pick(List<&2, IX.IxReal>,
        Bool.and(rr_is_call(ar, u), Bool.or(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), O.OpsSINK{}), O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), O.OpsPROGRAM{}))), IX.ix_realize_custom(ar, u),
        Nil{})))

def rr_realize.go(fuel: Nat, ns: List<&2, U32>, +ar: O.Arena, +m: IX.IxMap) -> IX.IxMap:
  match fuel:
    case 0n: m
    case 1n+p:
      match ns:
        case Nil{}: m
        case u <> t:
          rr_realize.go(p, t, ar,
            IX.IxMap{List.append(&2, IX.IxReal, IX.IxMap.es(m), rr_realize_one(ar, u))})

def rr_realize(+ar: O.Arena, sink: U32) -> IX.IxMap:
  rr_realize.go(O.Arena.budget(ar), O.UOp.toposort(O.Arena.budget(ar), ar, sink),
                ar, IX.IxMap{Nil{}})

def rr_realize_plant.go(fuel: Nat, ns: List<&2, U32>, +ar: O.Arena, +m: IX.IxMap,
                        +dropped: Bool) -> IX.IxMap:
  match fuel:
    case 0n: m
    case 1n+p:
      match ns:
        case Nil{}: m
        case u <> t:
          +e = rr_realize_one(ar, u)
          +n = U32.from_nat(List.length(&2, IX.IxReal, e))
          +drop = Bool.and(Bool.not(dropped), Bool.not(U32.is_eq(n, 0)))
          rr_realize_plant.go(p, t, ar,
            IX.IxMap{Bool.pick(List<&2, IX.IxReal>, drop, IX.IxMap.es(m),
                               List.append(&2, IX.IxReal, IX.IxMap.es(m), e))},
            Bool.or(dropped, drop))

def rr_realize_plant(+ar: O.Arena, sink: U32) -> IX.IxMap:
  rr_realize_plant.go(O.Arena.budget(ar), O.UOp.toposort(O.Arena.budget(ar), ar, sink),
                       ar, IX.IxMap{Nil{}}, False{})

# 4. the RANGE map -- `indexing.py:190-306`. the consumer map, the LOOP, and
type RrMap is Data:
  RrMap{ctx: IX.IxCtx, ends: List<&2, Bool>, tbl: List<&2, IX.IxRange>,
        out: List<&2, U32>, inp: List<&2, U32>, e: Bool, b: Bool, sk: Bool}

def RrMap.ctx(x: RrMap) -> IX.IxCtx:
  match x:
    case RrMap{ctx, ends, tbl, out, inp, e, b, ne}: ctx

def RrMap.ends(x: RrMap) -> List<&2, Bool>:
  match x:
    case RrMap{ctx, ends, tbl, out, inp, e, b, ne}: ends

def RrMap.tbl(x: RrMap) -> List<&2, IX.IxRange>:
  match x:
    case RrMap{ctx, ends, tbl, out, inp, e, b, ne}: tbl

def RrMap.out(x: RrMap) -> List<&2, U32>:
  match x:
    case RrMap{ctx, ends, tbl, out, inp, e, b, ne}: out

def RrMap.inp(x: RrMap) -> List<&2, U32>:
  match x:
    case RrMap{ctx, ends, tbl, out, inp, e, b, ne}: inp

def RrMap.e(x: RrMap) -> Bool:
  match x:
    case RrMap{ctx, ends, tbl, out, inp, e, b, ne}: e

def RrMap.b(x: RrMap) -> Bool:
  match x:
    case RrMap{ctx, ends, tbl, out, inp, e, b, ne}: b

def RrMap.ne(x: RrMap) -> Bool:
  match x:
    case RrMap{ctx, ends, tbl, out, inp, e, b, ne}: ne

def RrMap.put(+x: RrMap, out: List<&2, U32>, inp: List<&2, U32>, e: Bool, b: Bool, ne: Bool) -> RrMap:
  RrMap{RrMap.ctx(x), RrMap.ends(x), RrMap.tbl(x), out, inp, e, b, ne}

# the same state with a new context.
# the same state with a new `ends` list.
# (`indexing.py:193-196`), AND `data_srcs` IS `indexing.bend`'s OWN

def rr_dsrcs(+ar: O.Arena, +op: O.Op, +ss: List<&2, U32>) -> List<&2, U32>:
  # upstream's `data_srcs` (`indexing.py:68-71`) IS THREE CASES -- ZERO srcs
  IX.ix_ds_list(op, ss)

def rr_cons.go(+topo: List<&2, U32>, +ar: O.Arena, +x: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match topo:
    case Nil{}: acc
    case c <> t:
      +ds = rr_dsrcs(ar, O.Node.op(O.Arena.node(ar, c)), O.Node.src(O.Arena.node(ar, c)))
      rr_cons.go(t, ar, x,
        Bool.pick(List<&2, U32>, List.contains(U32, U32.is_eq, ds, x),
                  List.append(&2, U32, acc, [c]), acc))

def rr_cons(+ar: O.Arena, +topo: List<&2, U32>, x: U32) -> List<&2, U32>:
  rr_cons.go(topo, ar, x, Nil{})

# `reversed(tsink_toposort)` (`indexing.py:200`) AND `ending_ranges` IS READ


def rr_rev.go(+ns: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ns:
    case Nil{}: acc
    case x <> t: rr_rev.go(t, List.append(&2, U32, [x], acc))

def rr_rev(+ns: List<&2, U32>) -> List<&2, U32>:
  rr_rev.go(ns, Nil{})

def rr_rpos.go(+rs: List<&2, U32>, +c: U32, +k: Nat, acc: Nat) -> Nat:
  match rs:
    case Nil{}: acc
    case x <> t: rr_rpos.go(t, c, Nat.add(k, 1n),
                           Bool.pick(Nat, U32.is_eq(x, c), k, acc))

def rr_ends_of.go(+cs: List<&2, U32>, +rs: List<&2, U32>, +ends: List<&2, Bool>, acc: Bool) -> Bool:
  match cs:
    case Nil{}: acc
    case c <> t: rr_ends_of.go(t, rs, ends, Bool.or(acc, Maybe.default(&2, Bool, (List.get(&2, Bool, (ends), (rr_rpos.go((rs), (c), 0n, 0n)))), False{})))

type RrRs is Data:
  RrRs{i: U32, rs: List<&2, U32>, tbl: List<&2, IX.IxRange>}


def RrRs.rs(x: RrRs) -> List<&2, U32>:
  match x:
    case RrRs{i, rs, tbl}: rs

def RrRs.tbl(x: RrRs) -> List<&2, IX.IxRange>:
  match x:
    case RrRs{i, rs, tbl}: tbl

# `new_range(s)` -- `indexing.py:18-21`. A CONST 0 FOR AN EXTENT OF 1, AND A
def rr_new.one(one: Bool, ext: U32, +tbl: List<&2, IX.IxRange>) -> RrRs:
  match one:
    case True{}: RrRs{0, [0], tbl}
    case False{}:
      +i = U32.from_nat(List.length(&2, IX.IxRange, tbl))
      RrRs{i, [i], List.append(&2, IX.IxRange, tbl, [IX.ix_rg_r(U32.sub(i, 1), ext)])}

# `tuple(rctx.new_range(s) for s in shape)`.
def rr_new.all(+ds: List<&2, U32>, +tbl: List<&2, IX.IxRange>, +acc: List<&2, U32>) -> RrRs:
  match ds:
    case Nil{}: RrRs{0, acc, tbl}
    case d <> t:
      +e = d
      +n = rr_new.one(U32.is_eq(e, 1), e, tbl)
      rr_new.all(t, RrRs.tbl(n), List.append(&2, U32, acc, RrRs.rs(n)))

def rr_is_reduce(+ar: O.Arena, +x: U32) -> Bool: O.eq_op(O.Node.op(O.Arena.node(ar, x)), O.OpsREDUCE{})
# `indexing.py:202-208`: no ranges on calls, afters, mstacks and mselects.
# `GroupOp.Elementwise.union({Ops.REDUCE})` -- `indexing.py:264`.
# 4f. THE AXES. `realize_map[x] = list(range(len(x.shape)))` (`indexing.py:231`)

def rr_axes.go(+k: Nat, +i: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match k:
    case 0n: acc
    case 1n+p: rr_axes.go(p, U32.add(i, 1), List.append(&2, U32, acc, [i]))

def rr_axes(n: U32) -> List<&2, U32>:
  rr_axes.go(U32.to_nat(n), 0, Nil{})

# the realize map, with the node's axes set.
def rr_real(+ctx: IX.IxCtx, +x: U32, axes: List<&2, U32>) -> IX.IxCtx:
  IX.IxCtx{IX.ix_rmap_set(IX.IxCtx.rmap(ctx), x, IX.IxReal{x, True{}, axes}),
            IX.IxCtx.nrem(ctx), IX.IxCtx.rngm(ctx), IX.IxCtx.ridx(ctx)}

# OVER (`indexing.py:212-213`).
def rr_ended_pick.go(+axes: List<&2, U32>, +rngs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match axes:
    case Nil{}: acc
    case i <> t: rr_ended_pick.go(t, rngs, List.append(&2, U32, acc, [Maybe.default(&2, U32, List.get(&2, U32, rngs, U32.to_nat(i)), 0)]))

# ONE CONSUMER'S CONTRIBUTION.
def rr_ended_one.bcast(bc: Bool, +ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +c: U32, +x: U32,
                       +e: IX.IxRngs) -> List<&2, U32>:
  match bc:
    case True{}: rr_ended_pick.go((IX.ix_bax(IX.rr_dims(ar, tb, x), IX.rr_dims(ar, tb, c))), (IX.IxRngs.inp(e)), Nil{})
    case False{}: Nil{}

def rr_ended_one(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +c: U32, +x: U32,
                 has: Maybe<&2, IX.IxRngs>) -> List<&2, U32>:
  match has:
    case Some{e}: rr_ended_one.bcast(O.GroupOp.broadcastable(O.Node.op(O.Arena.node(ar, c))), ar, tb, ctx, c, x, e)
    case _: Nil{}

def rr_ended.go(+cs: List<&2, U32>, +ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +x: U32,
                +acc: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}: acc
    case c <> t:
      +has = IX.ix_rngm_get(IX.IxCtx.rngm(ctx), c)
      rr_ended.go(t, ar, tb, ctx, x,
        List.append(&2, U32, acc, rr_ended_one(ar, tb, ctx, c, x, has)))

def rr_any_range.go(+rs: List<&2, U32>, +tbl: List<&2, IX.IxRange>, acc: Bool) -> Bool:
  match rs:
    case Nil{}: acc
    case r <> t:
      rr_any_range.go(t, tbl, Bool.or(acc, Bool.not(IX.ix_rg_is_c0(IX.ix_tbl_at(tbl, r)))))

def rr_any_range(+tbl: List<&2, IX.IxRange>, +rs: List<&2, U32>) -> Bool:
  rr_any_range.go(rs, tbl, False{})

# 4h. THE LOOP -- `indexing.py:200-306`, PHASE BY PHASE.
def rr_cons_rngs.go(+cs: List<&2, U32>, +ctx: IX.IxCtx, +acc: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}: acc
    case c <> t:
      rr_cons_rngs.go(t, ctx, Bool.pick(List<&2, U32>, IX.ix_rngm_has(IX.IxCtx.rngm(ctx), c),
                                         List.append(&2, U32, acc, [c]), acc))

# ONE CONSUMER's RANGES: `broadcast_rngs(c, x, rctx.range_map[c][0])`.
def rr_one_rngs(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +c: U32, +x: U32) -> List<&2, U32>:
  H.when_some(&2, &2, IX.IxRngs, List<&2, U32>, (IX.ix_rngm_get(IX.IxCtx.rngm(ctx), c)), e => IX.broadcast_rngs(O.Node.op(O.Arena.node(ar, c)), IX.rr_dims(ar, tb, x), IX.rr_dims(ar, tb, c), IX.IxRngs.inp(e)), Nil{})

# THE MERGE -- upstream's `indexing.py:238-261`. `all_all_same` IS ONE DECISION FOR
def rr_merge.keep(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +x: U32,
                  +cs: List<&2, U32>, +tbl: List<&2, IX.IxRange>) -> RrRs:
  +ref = rr_one_rngs(ar, tb, ctx, Maybe.default(&2, U32, List.head(&2, U32, cs), 0), x)
  RrRs{0, ref, tbl}

def rr_merge.go(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +x: U32, +cs: List<&2, U32>,
                +tbl: List<&2, IX.IxRange>, same: Bool) -> RrRs:
  match same:
    case True{}: rr_merge.keep(ar, tb, ctx, x, cs, tbl)
    case False{}: rr_new.all(IX.rr_dims(ar, tb, x), tbl, Nil{})

def rr_merge(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +x: U32, +cs: List<&2, U32>,
              +tbl: List<&2, IX.IxRange>, +dis: List<&2, U32>) -> RrRs:
  rr_merge.go(ar, tb, ctx, x, cs, tbl, U32.is_eq(U32.from_nat(List.length(&2, U32, dis)), 0))

# (`indexing.py:245-267`). UPSTREAM'S DECISION IS ONE FOR THE WHOLE NODE:
def rr_axis_same.go(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +cs: List<&2, U32>,
                    +x: U32, +tbl: List<&2, IX.IxRange>, +ref: List<&2, U32>,
                    +i: U32, acc: Bool) -> Bool:
  match cs:
    case Nil{}: acc
    case c <> t:
      +a = Bool.and(acc, IX.ix_rg_eq(IX.ix_tbl_at(tbl, Maybe.default(&2, U32, List.get(&2, U32, rr_one_rngs(ar, tb, ctx, c, x), U32.to_nat(i)), 0)),
                                    IX.ix_tbl_at(tbl, Maybe.default(&2, U32, List.get(&2, U32, ref, U32.to_nat(i)), 0))))
      rr_axis_same.go(ar, tb, ctx, t, x, tbl, ref, i, a)

def rr_axis_ids.go(+ds: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ds:
    case Nil{}: acc
    case d <> t: rr_axis_ids.go(t, List.append(&2, U32, acc, [U32.from_nat(List.length(&2, U32, acc))]))

def rr_disagree_axis.go(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +cs: List<&2, U32>,
                        +x: U32, +tbl: List<&2, IX.IxRange>, +ref: List<&2, U32>,
                        +axes: List<&2, U32>,
                        acc: List<&2, U32>) -> List<&2, U32>:
  match axes:
    case Nil{}: acc
    case i <> rest:
      +l = acc
      +a = Bool.pick(List<&2, U32>, rr_axis_same.go(ar, tb, ctx, cs, x, tbl, ref, i, True{}),
                l, List.append(&2, U32, l, [i]))
      rr_disagree_axis.go(ar, tb, ctx, cs, x, tbl, ref, rest, a)

def rr_disagree_axes(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +cs: List<&2, U32>,
                      +x: U32, +tbl: List<&2, IX.IxRange>) -> List<&2, U32>:
  match cs:
    case Nil{}: Nil{}
    case c <> t:
      +ref = rr_one_rngs(ar, tb, ctx, c, x)
      List.reverse(&2, U32, rr_disagree_axis.go(ar, tb, ctx, t, x, tbl, ref,
        rr_axis_ids.go(IX.rr_dims(ar, tb, x), Nil{}), Nil{}))

def rr_realize_axes(axes: List<&2, U32>, +ctx: IX.IxCtx, +x: U32) -> IX.IxCtx:
  match axes:
    case Nil{}: ctx
    case _ <> t: rr_real(ctx, x, axes)

def rr_marg.of(a: O.Arg) -> Maybe<&2, List<&2, U32>>:
  match a:
    case O.ATuple{ys}: Some{ys}
    case _: None{}


# `UOp(op, src=(self,)+UOp.sink(*usrcs).simplify().src)` (ops.py:790-791), so the target
def rr_marg.op(op: O.Op, +ar: O.Arena, +n: U32) -> List<&2, U32>:
  match op:
    case O.OpsSTACK{}: MX.mxm_as_shape(ar, n)
    case _: [Maybe.default(&2, U32, O.ParamArg.size.const(O.Node.arg(O.Arena.node(ar, n))), 0)]

def rr_marg.src(+ar: O.Arena, +x: U32) -> List<&2, U32>:
  +n = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(1)), 0)
  rr_marg.op(O.Node.op(O.Arena.node(ar, n)), ar, n)

def rr_marg(+ar: O.Arena, +x: U32) -> List<&2, U32>:
  Maybe.default(&2, List<&2, U32>, (rr_marg.of(O.Node.arg(O.Arena.node(ar, x)))), rr_marg.src(ar, x))

# a,(off,_) in zip(rngs, arg))` (indexing.py:166). ONE ADD, and it needs no `valid` --
def rr_shr.zs.go(+offs: List<&2, U32>, +acc: List<&2, Bool>) -> List<&2, Bool>:
  match offs:
    case Nil{}: acc
    case o <> ot: rr_shr.zs.go(ot, List.append(&2, Bool, acc, [U32.is_zero(o)]))

# THE SHRINK ARM (`indexing.py:166`): `tuple(a if off == 0 else a+off for a,(off,_) in
def rr_shr.go(+ps: List<&2, U32>, +offs: List<&2, U32>, +zs: List<&2, Bool>, +ar: O.Arena,
              +tbl: List<&2, IX.IxRange>, +acc: List<&2, IX.IxRange>) -> (O.Arena & List<&2, IX.IxRange>):
  match ps:
    case Nil{}: (ar, acc)
    case pos <> pt:
      match offs:
        case Nil{}: (ar, acc)
        case o <> ot:
          match zs:
            case Nil{}: (ar, acc)
            case z <> zt:
              match z:
                case True{} : rr_shr.go(pt, ot, zt, ar, tbl,
                                        List.append(&2, IX.IxRange, acc, [IX.ix_tbl_at(tbl, pos)]))
                case False{}:
                  +f = IX.ix_rg_node(O.AXIS_WEAK{}, ar, IX.ix_tbl_at(tbl, pos))
                  +c = O.UOp.cconst(O.Found.ar(f), O.CInt{H.i64_of_i32(o)}, S.int32())
                  +d = O.UOp.new(O.Found.ar(c), O.OpsADD{}, [O.Found.i(f), O.Found.i(c)], O.ANone{}, O.TNone{})
                  rr_shr.go(pt, ot, zt, O.Found.ar(d), tbl,
                            List.append(&2, IX.IxRange, acc, [IX.ix_rg_n(O.Found.i(d))]))

def rr_shrink(+ar: O.Arena, +x: U32, +out: List<&2, U32>, +tbl: List<&2, IX.IxRange>) -> (O.Arena & List<&2, IX.IxRange>):
  +offs = rr_marg(ar, x)
  rr_shr.go(out, offs, rr_shr.zs.go((offs), Nil{}), ar, tbl, Nil{})

# UPSTREAM'S PAD ARM (`indexing.py:169-173`):
def rr_pad.cst(+ar: O.Arena, v: U32) -> O.Found:
  O.UOp.cconst(ar, O.CInt{H.i64_of_i32(v)}, S.int32())

# THE `r >= off` HALF: `NOT (r < off)`, AS UPSTREAM WRITES IT.
def rr_pad.ge(+ar: O.Arena, +r: U32, +off: U32) -> O.Found:
  +nlt = O.UOp.new(ar, O.OpsCMPLT{}, [r, off], O.ANone{}, O.TNone{})
  +fb = O.UOp.new(O.Found.ar(nlt), O.OpsCONST{}, Nil{}, O.APy{O.CBool{False{}}}, O.TNone{})
  O.UOp.new(O.Found.ar(fb), O.OpsCMPEQ{}, [O.Found.i(nlt), O.Found.i(fb)], O.ANone{}, O.TNone{})

# ONE AXIS OF THE PAD ARM. `keep` IS UPSTREAM's `(sz == sh and off == 0)`.
def rr_pad.arm(keep: Bool, +ar: O.Arena, +pos: U32, +o: U32, +e: U32, +sh: U32,
               +tbl: List<&2, IX.IxRange>, +acc: List<&2, IX.IxRange>) -> (O.Arena & List<&2, IX.IxRange>):
  match keep:
    case True{}: (ar, List.append(&2, IX.IxRange, acc, [IX.ix_tbl_at(tbl, pos)]))
    case False{}:
      +f = IX.ix_rg_node(O.AXIS_WEAK{}, ar, IX.ix_tbl_at(tbl, pos))
      +n = O.Found.i(f)
      +c0 = rr_pad.cst(O.Found.ar(f), o)
      +ch = rr_pad.cst(O.Found.ar(c0), sh)
      +hi = O.UOp.new(O.Found.ar(ch), O.OpsADD{}, [O.Found.i(ch), O.Found.i(c0)], O.ANone{}, O.TNone{})
      +lo = O.UOp.new(O.Found.ar(hi), O.OpsSUB{}, [n, O.Found.i(c0)], O.ANone{}, O.TNone{})
      +lt = O.UOp.new(O.Found.ar(lo), O.OpsCMPLT{}, [n, O.Found.i(hi)], O.ANone{}, O.TNone{})
      +ge = rr_pad.ge(O.Found.ar(lt), n, O.Found.i(c0))
      +cnd = O.UOp.new(O.Found.ar(ge), O.OpsAND{}, [O.Found.i(ge), O.Found.i(lt)], O.ANone{}, O.TNone{})
      +inv = O.UOp.new((O.Found.ar(cnd)), O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}}, O.TNone{})
      +v = O.UOp.new(O.Found.ar(inv), O.OpsWHERE{}, [O.Found.i(cnd), O.Found.i(lo), O.Found.i(inv)], O.ANone{}, O.TNone{})
      (O.Found.ar(v), List.append(&2, IX.IxRange, acc, [IX.ix_rg_n(O.Found.i(v))]))

# THE IDENTITY TEST, AS UPSTREAM WRITES IT: `sz == sh and off == 0`.
def rr_pad.go(+ps: List<&2, U32>, +offs: List<&2, U32>, +ends: List<&2, U32>,
              +dims: List<&2, U32>, p: (O.Arena & List<&2, IX.IxRange>),
              +tbl: List<&2, IX.IxRange>) -> (O.Arena & List<&2, IX.IxRange>):
  match ps:
    case Nil{}: p
    case pos <> pt:
      match offs:
        case Nil{}: p
        case o <> ot:
          match ends:
            case Nil{}: p
            case e <> et:
              match dims:
                case Nil{}: p
                case sh <> sht:
                  (ar, acc) = p
                  +k = Bool.and((U32.is_zero(o)), U32.is_eq((e), (sh)))
                  rr_pad.go(pt, ot, et, sht, rr_pad.arm(k, ar, pos, o, e, sh, tbl, acc), tbl)

def rr_pad(+ar: O.Arena, +tb: F.Table, +x: U32, +out: List<&2, U32>,
           +tbl: List<&2, IX.IxRange>) -> (O.Arena & List<&2, IX.IxRange>):
  +offs = rr_marg(ar, x)
  +ends = MX.mxm_as_shape(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(2)), 0))
  +dims = IX.rr_dims(ar, tb, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0))
  rr_pad.go(out, offs, ends, dims, (ar, Nil{}), tbl)

def rr_mvx(op: O.Op, +ar: O.Arena, +tb: F.Table, +x: U32, +arg: List<&2, U32>, +out: List<&2, U32>, +tbl: List<&2, IX.IxRange>) -> (O.Arena & List<&2, IX.IxRange>):
  match op:
    case O.OpsPERMUTE{}: (ar, IX.rr_ents.go(IX.ix_mv_permute(arg, out), tbl, Nil{}))
    case O.OpsEXPAND{} : (ar, IX.rr_ents.go(IX.ix_mv_expand(arg, out), tbl, Nil{}))
    case O.OpsRESHAPE{}: IX.rr_reshape(ar, IX.rr_dims(ar, tb, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0)), arg, out, tbl)
    case O.OpsSHRINK{} : rr_shrink(ar, x, out, tbl)
    case O.OpsPAD{}    : rr_pad(ar, tb, x, out, tbl)
    case _: (ar, IX.rr_ents.go(out, tbl, Nil{}))

def rr_put_entries.go(+es: List<&2, IX.IxRange>, +tbl: List<&2, IX.IxRange>, +acc: List<&2, U32>) -> (List<&2, IX.IxRange> & List<&2, U32>):
  match es:
    case Nil{}: (tbl, acc)
    case e <> t:
      +i = U32.from_nat(List.length(&2, IX.IxRange, tbl))
      rr_put_entries.go(t, List.append(&2, IX.IxRange, tbl, [e]), List.append(&2, U32, acc, [i]))

# `apply_movement_op` -- `indexing.py:165-180`. PERMUTE AND EXPAND ARE FULLY


# `apply_movement_op` -- `indexing.py:165-180`. PERMUTE AND EXPAND ARE FULLY
def rr_reduce_n.of(a: O.Arg) -> U32:
  match a:
    case O.AReduce{rop, num_axes}: num_axes
    case _: 0

def rr_p0(+ar: O.Arena, +tb: F.Table, +rev: List<&2, U32>, +m: RrMap, +x: U32) -> RrMap:
  +ctx = RrMap.ctx(m)
  +ends = RrMap.ends(m)
  +tbl = RrMap.tbl(m)
  +cons = rr_cons(ar, rev, x)
  +ends_x = rr_ends_of.go((cons), (rev), (ends), False{})
  +ended = rr_ended.go((cons), (ar), (tb), (ctx), (x), Nil{})
  +b = rr_any_range(tbl, ended)
  +ends_x = Bool.pick(Bool, rr_is_reduce(ar, x), Bool.or(ends_x, b), ends_x)
  +sk = Bool.or(rr_is_call(ar, x), Bool.or(O.eq_op(O.Node.op(O.Arena.node((ar), (x))), O.OpsAFTER{}), rr_is_mstack(ar, x)))
  RrMap{ctx, ends, tbl, Nil{}, Nil{}, Bool.pick(Bool, sk, False{}, ends_x), b, sk}

# (`ops.py:118-121` is the DTYPE group; the shape arm is the dst's) -- so reading the dst's own
def rr_p1.real(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +m: RrMap, +x: U32) -> RrMap:
  +shape = H.if_lazy(&2, List<&2, U32>, O.eq_op(O.Node.op(O.Arena.node(ar, x)), O.OpsSTORE{}), z => IX.rr_dims(ar, tb, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0)), z => IX.rr_dims(ar, tb, x))
  +n = rr_new.all(shape, RrMap.tbl(m), Nil{})
  RrMap{rr_real(ctx, x, rr_axes(U32.from_nat(List.length(&2, U32, shape)))),
        RrMap.ends(m), RrRs.tbl(n), RrRs.rs(n), RrRs.rs(n), False{}, RrMap.b(m), RrMap.ne(m)}

def rr_p1.none(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +m: RrMap, +x: U32) -> RrMap:
  RrMap{ctx, RrMap.ends(m), RrMap.tbl(m), Nil{}, Nil{}, RrMap.e(m), RrMap.b(m), True{}}

# UPSTREAM'S `rngs = out_rngs` (`indexing.py:283`): A NODE'S INPUT RANGES ARE ITS OUTPUT
def rr_p1.one(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +m: RrMap, x: U32, +c: U32) -> RrMap:
  +o = rr_one_rngs(ar, tb, ctx, c, x)
  RrMap{ctx, RrMap.ends(m), RrMap.tbl(m), o, o,
        RrMap.e(m), RrMap.b(m), RrMap.ne(m)}

def rr_p1.many(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +m: RrMap, +x: U32,
               +cs: List<&2, U32>) -> RrMap:
  +dis = rr_disagree_axes(ar, tb, ctx, cs, x, RrMap.tbl(m))
  +n = rr_merge(ar, tb, ctx, x, cs, RrMap.tbl(m), dis)
  +ctx2 = rr_realize_axes(dis, ctx, x)
  RrMap{ctx2, RrMap.ends(m), RrRs.tbl(n), RrRs.rs(n), RrRs.rs(n), RrMap.e(m), RrMap.b(m), RrMap.ne(m)}

def rr_p1.pick(zero: Bool, one: Bool, +ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +m: RrMap,
               +x: U32, +c: U32, +cs: List<&2, U32>) -> RrMap:
  match zero:
    case True{}: rr_p1.none(ar, tb, ctx, m, x)
    case False{}:
      match one:
        case True{}: rr_p1.one(ar, tb, ctx, m, x, c)
        case False{}: rr_p1.many(ar, tb, ctx, m, x, cs)

def rr_p1.pick2(real: Bool, zero: Bool, one: Bool, +ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx,
                +m: RrMap, +x: U32, +c: U32, +cs: List<&2, U32>) -> RrMap:
  match real:
    case True{}: rr_p1.real(ar, tb, ctx, m, x)
    case False{}: rr_p1.pick(zero, one, ar, tb, ctx, m, x, c, cs)

def rr_p1(+ar: O.Arena, +tb: F.Table, +rev: List<&2, U32>, +m: RrMap, +x: U32) -> RrMap:
  +ctx = RrMap.ctx(m)
  +cons = rr_cons(ar, rev, x)
  +cs = rr_cons_rngs.go((cons), (ctx), Nil{})
  +cnt = U32.from_nat(List.length(&2, U32, cs))
  +hd = Maybe.default(&2, U32, List.head(&2, U32, cs), 0)
  rr_p1.pick2(IX.ix_rmap_has(IX.IxCtx.rmap(ctx), x), U32.is_eq(cnt, 0), U32.is_eq(cnt, 1),
             ar, tb, ctx, m, x, hd, cs)

# realize every axis and give the node new ranges (`indexing.py:264-270`).
def rr_p2.fire(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +m: RrMap, +x: U32) -> RrMap:
  +out = RrMap.out(m)
  +shape = IX.rr_dims(ar, tb, x)
  +n = rr_new.all(List.take(&2, U32, shape, U32.to_nat(U32.from_nat(List.length(&2, U32, out)))), RrMap.tbl(m), Nil{})
  RrMap{rr_real(ctx, x, rr_axes(U32.from_nat(List.length(&2, U32, out)))),
        RrMap.ends(m), RrRs.tbl(n), RrRs.rs(n), Nil{}, False{}, RrMap.b(m), RrMap.ne(m)}

def rr_p2.pick(fire: Bool, +ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +m: RrMap, +x: U32) -> RrMap:
  match fire:
    case True{}: rr_p2.fire(ar, tb, ctx, m, x)
    case False{}: m

# THE P3 PHASE: `ending_ranges[x] += broadcast_ending_ranges` (`indexing.py:270`).
# THE P4 PHASE: THE INPUT RANGES (`indexing.py:281-294`).

def rr_p4.stack2(isstack: Bool, +m: RrMap, +rngs: List<&2, U32>) -> RrMap:
  match isstack:
    case True{}: RrMap.put(m, RrMap.out(m), List.drop(&2, U32, RrMap.out(m), 1n), RrMap.e(m), RrMap.b(m), RrMap.ne(m))
    case False{}: RrMap.put(m, RrMap.out(m), rngs, RrMap.e(m), RrMap.b(m), RrMap.ne(m))

def rr_p4.move.put(q: (List<&2, IX.IxRange> & List<&2, U32>), isstack: Bool, +m: RrMap, +out: List<&2, U32>, +ar: O.Arena) -> (O.Arena & RrMap):
  (tbl, +rs) = q
  (ar, rr_p4.stack2(isstack, RrMap{RrMap.ctx(m), RrMap.ends(m), tbl, out, rs, RrMap.e(m), RrMap.b(m), RrMap.ne(m)}, rs))

def rr_p4.move.of(p: (O.Arena & List<&2, IX.IxRange>), isstack: Bool, +m: RrMap, +out: List<&2, U32>) -> (O.Arena & RrMap):
  (ar, es) = p
  rr_p4.move.put(rr_put_entries.go(es, RrMap.tbl(m), Nil{}), isstack, m, out, ar)

def rr_p4.move(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +m: RrMap, +x: U32) -> (O.Arena & RrMap):
  +out = RrMap.out(m)
  +op = O.Node.op(O.Arena.node(ar, x))
  +arg = rr_marg(ar, x)
  rr_p4.move.of(rr_mvx(op, ar, tb, x, arg, out, RrMap.tbl(m)), O.eq_op(O.Node.op(O.Arena.node((ar), (x))), O.OpsSTACK{}), m, out)

def rr_p4.reduce(+ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +m: RrMap, +x: U32) -> RrMap:
  +n = rr_new.all(List.take(&2, U32, IX.rr_dims(ar, tb, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0)),
                            U32.to_nat(rr_reduce_n.of(O.Node.arg(O.Arena.node(ar, x))))),
                  RrMap.tbl(m), Nil{})
  RrMap{RrMap.ctx(m), RrMap.ends(m), RrRs.tbl(n), RrMap.out(m),
        List.append(&2, U32, RrRs.rs(n), RrMap.out(m)), RrMap.e(m), RrMap.b(m), RrMap.ne(m)}

def rr_p4.pick(isred: Bool, +ar: O.Arena, +tb: F.Table, +ctx: IX.IxCtx, +m: RrMap, +x: U32) -> (O.Arena & RrMap):
  match isred:
    case True{}: (ar, rr_p4.reduce(ar, tb, ctx, m, x))
    case False{}: rr_p4.move(ar, tb, ctx, m, x)

# THE P5 PHASE: THE RANGE MAP's ENTRY (`indexing.py:306`).
def rr_p5.put(+ctx: IX.IxCtx, +e: IX.IxRngs) -> IX.IxCtx:
  IX.IxCtx{IX.IxCtx.rmap(ctx), IX.IxCtx.nrem(ctx),
            IX.IxRMap{List.append(&2, IX.IxRngs, IX.IxRMap.es(IX.IxCtx.rngm(ctx)), [e])},
            IX.IxCtx.ridx(ctx)}

def rr_p5.pick(ne: Bool, +ctx: IX.IxCtx, +m: RrMap, +x: U32) -> RrMap:
  match ne:
    case True{}: m
    case False{}: RrMap{(rr_p5.put(ctx, IX.IxRngs{x, RrMap.inp(m), RrMap.out(m)})), RrMap.ends(m), RrMap.tbl(m), RrMap.out(m), RrMap.inp(m), RrMap.e(m), RrMap.b(m), RrMap.ne(m)}

def rr_p5(+ar: O.Arena, +tb: F.Table, +rev: List<&2, U32>, +m: RrMap, +x: U32) -> RrMap:
  rr_p5.pick(RrMap.ne(m), RrMap.ctx(m), m, x)

# the P6 phase: the `ends` entry for this node.
def rr_p6(+m: RrMap) -> RrMap:
  RrMap{RrMap.ctx(m), (List.append(&2, Bool, RrMap.ends(m), [RrMap.e(m)])), RrMap.tbl(m), RrMap.out(m), RrMap.inp(m), RrMap.e(m), RrMap.b(m), RrMap.ne(m)}

# THE STEP, IN UPSTREAM's ORDER.
def rr_step.fin(p: (O.Arena & RrMap), +tb: F.Table, +rev: List<&2, U32>, +x: U32) -> (O.Arena & RrMap):
  (+ar, m) = p
  (ar, rr_p6(rr_p5(ar, tb, rev, m, x)))

def rr_step(+ar: O.Arena, +tb: F.Table, +rev: List<&2, U32>, +m: RrMap, +x: U32) -> (O.Arena & RrMap):
  rr_step.fin(rr_p4.pick(rr_is_reduce(ar, x), ar, tb, RrMap.ctx((RrMap.put((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x)), RrMap.out((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x))), RrMap.inp((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x))), Bool.or(Bool.or(RrMap.e((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x))), RrMap.b((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x)))), H.if_lazy(&2, Bool, (O.eq_op(O.Node.op(O.Arena.node(ar, x)), O.OpsEXPAND{})), w0 =>
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 +n = U32.from_nat(List.length(&2, U32, rr_marg(ar, x)))
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 rr_any_range((RrMap.tbl(m)), List.take(&2, U32, (RrMap.out(rr_p2.pick(Bool.and(RrMap.e(rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx(rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x))), U32.to_nat(n))), w0 => False{})), RrMap.b((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x))), RrMap.ne((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x)))))), (RrMap.put((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x)), RrMap.out((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x))), RrMap.inp((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x))), Bool.or(Bool.or(RrMap.e((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x))), RrMap.b((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x)))), H.if_lazy(&2, Bool, (O.eq_op(O.Node.op(O.Arena.node(ar, x)), O.OpsEXPAND{})), w0 =>
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            +n = U32.from_nat(List.length(&2, U32, rr_marg(ar, x)))
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            rr_any_range((RrMap.tbl(m)), List.take(&2, U32, (RrMap.out(rr_p2.pick(Bool.and(RrMap.e(rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx(rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x))), U32.to_nat(n))), w0 => False{})), RrMap.b((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x))), RrMap.ne((rr_p2.pick(Bool.and(RrMap.e((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), Bool.or(O.GroupOp.elementwise(O.Node.op(O.Arena.node(ar, x))), rr_is_reduce(ar, x))), ar, tb, RrMap.ctx((rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x))), (rr_p1(ar, tb, rev, rr_p0(ar, tb, rev, m, x), x)), x))))), x), tb, rev, x)

# THE FOLD, OVER THE REVERSED TOPOSORT (`indexing.py:200`).
def rr_step2(acc: (O.Arena & RrMap), +tb: F.Table, +rev: List<&2, U32>, +x: U32) -> (O.Arena & RrMap):
  (+ar, m) = acc
  rr_step(ar, tb, rev, m, x)

def rr_range_map.go(+xs: List<&2, U32>, acc: (O.Arena & RrMap), +tb: F.Table,
                    +rev: List<&2, U32>) -> (O.Arena & RrMap):
  match xs:
    case Nil{}: acc
    case x <> t: rr_range_map.go(t, rr_step2(acc, tb, rev, x), tb, rev)

# the realize map is filled before the LOOP (`indexing.py:188`:
def rr_range_map(+ar: O.Arena, +tb: F.Table, sink: U32) -> (O.Arena & RrMap):
  # upstream's order too (`indexing.py:188` is the realize rewrite and `:192` is the
  +sk = sink
  +rm = rr_realize(ar, sk)
  +topo = O.UOp.toposort(O.Arena.budget(ar), ar, sk)
  +rev = rr_rev(topo)
  # (`indexing.py:188`), SO THE LOOP's CONTEXT STARTS WITH IT."*
  +ctx = IX.ix_ctx_realize(rm)
  rr_range_map.go(rev, (ar, RrMap{ctx, Nil{}, [IX.ix_rg_c0()], Nil{}, Nil{}, False{}, False{}, False{}}), tb, rev)

# 3. THE ROWS.

def rr_real_axes.go(+xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t: rr_real_axes.go(t, List.append(&2, String, acc, [U32.show(x)]))

def rr_real_row.go(+es: List<&2, IX.IxReal>, +ar: O.Arena, +acc: List<&2, String>) -> List<&2, String>:
  match es:
    case Nil{}: acc
    case e <> t:
      rr_real_row.go(t, ar,
        List.append(&2, String, acc,
          [String.concat([rr_node_str(ar, IX.IxReal.n(e)), ":", Bool.pick(String, IX.IxReal.islist(e), String.join(rr_real_axes.go(IX.IxReal.axes(e), Nil{}), ","), "none")])]))

def rr_rng_str(+tbl: List<&2, IX.IxRange>, r: U32) -> String:
  +e = IX.ix_tbl_at(tbl, r)
  H.if_lazy(&2, String, (IX.ix_rg_is_c0(e)), w0 => "<CONST:cother:>", w0 => String.concat(["R", U32.show(((IX.IxRange.idx(e))))]))

def rr_rngs_str.go(+tbl: List<&2, IX.IxRange>, +rs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match rs:
    case Nil{}: acc
    case r <> t: rr_rngs_str.go(tbl, t, List.append(&2, String, acc, [rr_rng_str(tbl, r)]))

def rr_rngs_str(+tbl: List<&2, IX.IxRange>, +rs: List<&2, U32>) -> String:
  String.concat(["[", String.join(rr_rngs_str.go(tbl, rs, Nil{}), ","), "]"])

def rr_range_one.of(m: Maybe<&2, IX.IxRngs>, k: Nat, +ctx: IX.IxCtx, +tbl: List<&2, IX.IxRange>,
                    +ar: O.Arena, +n: U32) -> List<&2, String>:
  match m:
    case Some{e}:
      +r = e
      [String.concat(["#", U32.show(U32.from_nat(k)), " ", rr_node_str(ar, n), ":",
                      rr_rngs_str(tbl, IX.IxRngs.inp(r)), "->", rr_rngs_str(tbl, IX.IxRngs.outp(r))])]
    case _: Nil{}

def rr_range_row.go(+ns: List<&2, U32>, +k: Nat, +ctx: IX.IxCtx, +tbl: List<&2, IX.IxRange>,
                    +ar: O.Arena, +acc: List<&2, String>) -> List<&2, String>:
  match ns:
    case Nil{}: acc
    case n <> t:
      +e = IX.ix_rngm_get(IX.IxCtx.rngm(ctx), n)
      rr_range_row.go(t, Nat.add(k, 1n), ctx, tbl, ar,
        List.append(&2, String, acc, rr_range_one.of(e, k, ctx, tbl, ar, n)))

def rr_ap_index(+ar: O.Arena, x: U32) -> Bool: O.eq_op(O.Node.op(O.Arena.node(ar, x)), O.OpsINDEX{})
# the srcs that get indexed by the ranges (`indexing.py:80`):
def rr_ap_indexable.of(op: O.Op) -> Bool:
  match op:
    case O.OpsPARAM{}: True{}
    case O.OpsBUFFER{}: True{}
    case O.OpsALLOC{}: True{}
    case O.OpsMSTACK{}: True{}
    case O.OpsMSELECT{}: True{}
    case O.OpsAFTER{}: True{}
    case _: False{}

# the data srcs (`indexing.py:68-71`) -- the port's own `rr_dsrcs` is this already
def rr_ap_dsrc_n(+ar: O.Arena, +x: U32) -> U32:
  U32.from_nat(List.length(&2, U32, rr_dsrcs(ar, O.Node.op(O.Arena.node(ar, x)), O.Node.src(O.Arena.node(ar, x)))))

# THE REALIZED SRCS (`indexing.py:82`): `s in ctx.realize_map`.
# THE CLOSED RANGES OF A REALIZED SRC (`indexing.py:84`): `ctx.range_map[s][1]`.
# THE INPUT RANGES OF A NODE (`indexing.py:79`): `ctx.range_map[x][0]`.
def rr_ap_inp.of(m: Maybe<&2, IX.IxRngs>) -> List<&2, U32>:
  match m:
    case Some{e}: IX.IxRngs.inp(e)
    case _: Nil{}

# THE INDEXED CASE (`indexing.py:80-81`): `new_src = new_src.index(*src_rngs)`, AND
# one SRC, rebuilt (`indexing.py:78-94`). => and the two cases are disjoint: a SRC is
def rr_ap_is_range.of(k: U32) -> Bool:
  match k:
    case 0: True{}
    case 2: True{}
    case _: False{}

def rr_ap_ranges_only.go(+tbl: List<&2, IX.IxRange>, +closed: List<&2, U32>,
                          +acc: List<&2, U32>) -> List<&2, U32>:
  match closed:
    case Nil{}: acc
    case h <> t: rr_ap_ranges_only.go(tbl, t,
      Bool.pick(List<&2, U32>, rr_ap_is_range.of(IX.IxRange.kind(IX.ix_tbl_at((tbl), (h)))),
                List.append(&2, U32, acc, [h]), acc))

# EVERYTHING ELSE BECOMES A `STAGE` (`indexing.py:90-92`): `new_src =

type ApRep is Data:
  ApRep{old: U32, new: U32}

def ApRep.old(x: ApRep) -> U32:
  match x:
    case ApRep{old, new}: old

def ApRep.new(x: ApRep) -> U32:
  match x:
    case ApRep{old, new}: new
def ApRep.of(old: U32, new: U32) -> ApRep: ApRep{old, new}

def ap_rep_get.go(+es: List<&2, ApRep>, +k: U32, acc: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match es:
    case Nil{}: acc
    case e <> t:
      ap_rep_get.go(t, k, Bool.pick(Maybe<&2, U32>, (U32.is_eq(ApRep.old(e), k)), Some{(ApRep.new(e))}, (acc)))

# the map's put: the (old, new) pair.
def ap_rep_get(+es: List<&2, ApRep>, k: U32) -> Maybe<&2, U32>:
  ap_rep_get.go(es, k, None{})

# THE APPLY. `pm_apply_rangeify` (`indexing.py:130-141`) IS FIVE RULES IN A
type ApSrcs is Data:
  ApSrcs{ar: O.Arena, ss: List<&2, U32>}

def ApSrcs.of(+ar: O.Arena, +ss: List<&2, U32>) -> ApSrcs: ApSrcs{ar, ss}

def ApSrcs.ar(+x: ApSrcs) -> O.Arena:
  match x:
    case ApSrcs{ar, ss}: ar

def ApSrcs.ss(+x: ApSrcs) -> List<&2, U32>:
  match x:
    case ApSrcs{ar, ss}: ss

type ApFin is Data:
  ApFin{ar: O.Arena, fin: List<&2, ApRep>}

def ApFin.of(+ar: O.Arena, +fin: List<&2, ApRep>) -> ApFin: ApFin{ar, fin}

def ApFin.ar(+x: ApFin) -> O.Arena:
  match x:
    case ApFin{ar, fin}: ar

def ApFin.fin(+x: ApFin) -> List<&2, ApRep>:
  match x:
    case ApFin{ar, fin}: fin

def rr_ap_keep(+ar: O.Arena, +s: U32) -> O.Found:
  O.Found{ar, s}

def rr_ap_rng_nodes.go(+rs: List<&2, U32>, +ar: O.Arena, +tbl: List<&2, IX.IxRange>,
                       +acc: List<&2, U32>) -> ApSrcs:
  match rs:
    case Nil{}: ApSrcs.of(ar, acc)
    case r <> t:
      +f = IX.ix_rg_node(O.AXIS_WEAK{}, ar, IX.ix_tbl_at(tbl, r))
      rr_ap_rng_nodes.go(t, O.Found.ar(f), tbl, List.append(&2, U32, acc, [O.Found.i(f)]))

def rr_ap_rng_nodes(+ar: O.Arena, +tbl: List<&2, IX.IxRange>, +rs: List<&2, U32>) -> ApSrcs:
  rr_ap_rng_nodes.go(rs, ar, tbl, Nil{})

# THE INDEXED CASE (`indexing.py:80-81`): `new_src = new_src.index(*src_rngs)`,
def rr_ap_index_node(+ar: O.Arena, +s: U32, +rngs: List<&2, U32>) -> O.Found:
  O.UOp.index(ar, s, rngs)

# THE FOLD, and it is `_apply_reshape`'s own call (`indexing.py:148-160`): ONE flat in-axis, EVERY
def rr_ap_ext.go(+tbl: List<&2, IX.IxRange>, +rs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match rs:
    case Nil{}: acc
    case r <> t: rr_ap_ext.go(tbl, t, List.append(&2, U32, acc, [Bool.pick(U32, U32.is_zero((IX.IxRange.ext(IX.ix_tbl_at(tbl, r)))), 1, (IX.IxRange.ext(IX.ix_tbl_at(tbl, r))))]))

def rr_ap_fold.of(p: (O.Arena & List<&2, U32>)) -> ApSrcs:
  (+fa, +ns) = p
  ApSrcs.of(fa, ns)

def rr_ap_fold.pick(ok: Bool, p: (O.Arena & List<&2, U32>), +fa: O.Arena, +ns: List<&2, U32>) -> ApSrcs:
  match ok:
    case True{} : rr_ap_fold.of(p)
    case False{}: ApSrcs.of(fa, ns)

def rr_ap_fold.go(+ar: O.Arena, +tbl: List<&2, IX.IxRange>, +rs: List<&2, U32>) -> ApSrcs:
  +dims = rr_ap_ext.go((tbl), (rs), Nil{})
  +ks = rr_ap_rng_nodes(ar, tbl, rs)
  +ins: List<&2, U32> = [H.prod_u32(dims)]
  rr_ap_fold.pick(IX.rr_reshape.ok(ins, dims, ApSrcs.ss(ks)),
                  IX.rr_reshape.go(ApSrcs.ar(ks), ins, dims, ApSrcs.ss(ks)),
                  ApSrcs.ar(ks), ApSrcs.ss(ks))

def rr_ap_fd.of(fold: Bool, +ar: O.Arena, +tbl: List<&2, IX.IxRange>, +rs: List<&2, U32>) -> ApSrcs:
  match fold:
    case True{} : rr_ap_fold.go(ar, tbl, rs)
    case False{}: rr_ap_rng_nodes(ar, tbl, rs)

def rr_ap_index_src(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
                    +x: U32, +s: U32, +i: U32, +dsrc_n: U32) -> O.Found:
  +has = IX.ix_rngm_has(IX.IxCtx.rngm(ctx), x)
  +rs = IX.broadcast_rngs(O.Node.op(O.Arena.node(ar, x)), IX.rr_dims(ar, tb, x), IX.rr_dims(ar, tb, s), rr_ap_inp.of(IX.ix_rngm_get(IX.IxCtx.rngm(ctx), x)))
  +fd = rr_ap_fd.of(U32.is_gt(U32.from_nat(List.length(&2, U32, (rs))), 1), ar, tbl, rs)
  +ix = rr_ap_index_node(ApSrcs.ar(fd), s, ApSrcs.ss(fd))
  Bool.pick(O.Found, Bool.and(has, U32.is_lt(i, dsrc_n)), ix, rr_ap_keep(ApSrcs.ar(fd), s))

# EVERYTHING ELSE BECOMES A `STAGE` (`indexing.py:90-92`): `new_src =
def rr_ap_stage_src(+ar: O.Arena, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx, +x: U32, +s: U32,
                    +closed: List<&2, U32>) -> O.Found:
  +cl = rr_ap_rng_nodes(ar, tbl, closed)
  +st = O.UOp.new((ApSrcs.ar(cl)), O.OpsSTAGE{}, List.append(&2, U32, [(s)], (ApSrcs.ss(cl))), O.ANone{}, O.TNone{})
  +has = IX.ix_rngm_has(IX.IxCtx.rngm(ctx), x)
  +inp = rr_ap_rng_nodes(O.Found.ar(st), tbl, rr_ap_inp.of(IX.ix_rngm_get(IX.IxCtx.rngm(ctx), x)))
  Bool.pick(O.Found, has, rr_ap_index_node(O.Found.ar(st), O.Found.i(st), ApSrcs.ss(inp)), st)

# A STORE BECOMES AN `END` (`indexing.py:87`): `new_src = s.end(*[r for r in closed_ranges
def rr_ap_end_src(+ar: O.Arena, +tbl: List<&2, IX.IxRange>, +s: U32,
                  +closed: List<&2, U32>) -> O.Found:
  +rs = rr_ap_rng_nodes(ar, tbl, closed)
  O.UOp.end(ApSrcs.ar(rs), s, ApSrcs.ss(rs))

# the realized case (`indexing.py:85-93`): a STORE becomes an `END` with its closed
def rr_ap_realized_src(+ar: O.Arena, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx, +x: U32,
                       +s: U32) -> O.Found:
  +closed = H.when_some(&2, &2, IX.IxRngs, List<&2, U32>, (IX.ix_rngm_get(IX.IxCtx.rngm(ctx), s)), e => IX.IxRngs.outp(e), Nil{})
  +rs = rr_ap_ranges_only.go((tbl), (closed), Nil{})
  Bool.pick(O.Found, O.eq_op(O.Node.op(O.Arena.node((ar), (s))), O.OpsSTORE{}), rr_ap_end_src(ar, tbl, s, rs),
            rr_ap_stage_src(ar, tbl, ctx, x, s, closed))

# one SRC, rebuilt (`indexing.py:78-94`). => and the two cases are disjoint: a SRC is
def rr_ap_src.of(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx, +x: U32,
                 +s: U32, +i: U32, +dsrc_n: U32) -> O.Found:
  +inx = rr_ap_indexable.of(O.Node.op(O.Arena.node((ar), (s))))
  +real = IX.ix_rmap_has(IX.IxCtx.rmap((ctx)), (s))
  Bool.pick(O.Found, Bool.and(inx, Bool.not(real)),
            rr_ap_index_src(ar, tb, tbl, ctx, x, s, i, dsrc_n),
    Bool.pick(O.Found, real, rr_ap_realized_src(ar, tbl, ctx, x, s), rr_ap_keep(ar, s)))

# ALL OF A NODE's SRCS, REBUILT (`indexing.py:73-95`).
def rr_ap_srcs.go(+ss: List<&2, U32>, +ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>,
                  +ctx: IX.IxCtx, +x: U32, +dsrc_n: U32, +i: U32,
                  +acc: List<&2, U32>) -> ApSrcs:
  match ss:
    case Nil{}: ApSrcs.of(ar, acc)
    case s <> t:
      +f = rr_ap_src.of(ar, tb, tbl, ctx, x, s, i, dsrc_n)
      rr_ap_srcs.go(t, O.Found.ar(f), tb, tbl, ctx, x, dsrc_n, U32.add(i, 1),
        List.append(&2, U32, acc, [O.Found.i(f)]))

def rr_ap_srcs(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx, +x: U32,
               +ss: List<&2, U32>) -> ApSrcs:
  rr_ap_srcs.go(ss, ar, tb, tbl, ctx, x, rr_ap_dsrc_n(ar, x), 0, Nil{})

# RULE 4 -- `GroupOp.All-{Ops.STAGE, Ops.INDEX}` (`indexing.py:138`):
def rr_ap_r4_node(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
                  +x: U32) -> O.Found:
  +ss = O.Node.src(O.Arena.node(ar, x))
  +ns = rr_ap_srcs(ar, tb, tbl, ctx, x, ss)
  O.UOp.replace(ApSrcs.ar(ns), x, None{}, Some{ApSrcs.ss(ns)}, None{}, None{})

def rr_ap_r4(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
             +x: U32) -> Maybe<&2, O.Found>:
  +f = rr_ap_r4_node(ar, tb, tbl, ctx, x)
  Bool.pick(Maybe<&2, O.Found>, U32.is_eq(O.Found.i(f), x), None{}, Some{f})

# RULE 1 -- `REDUCE` (`indexing.py:106-112`).
def rr_ap_red_num.of(+a: O.Arg) -> U32:
  match a:
    case O.AReduce{rop, num_axes}: num_axes
    case _: 0

def rr_ap_red_num(+ar: O.Arena, +x: U32) -> U32:
  rr_ap_red_num.of(O.Node.arg(O.Arena.node(ar, x)))

def rr_ap_red_op.of(+a: O.Arg) -> O.Op:
  match a:
    case O.AReduce{rop, num_axes}: rop
    case _: O.OpsADD{}

def rr_ap_red_new(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
                  +x: U32) -> O.Found:
  +bx = rr_ap_r4_node(ar, tb, tbl, ctx, x)
  +ar2 = O.Found.ar(bx)
  +n = rr_ap_red_num(ar2, x)
  +rs = List.take(&2, U32, rr_ap_inp.of(IX.ix_rngm_get(IX.IxCtx.rngm(ctx), x)), U32.to_nat(n))
  +rn = rr_ap_rng_nodes(ar2, tbl, rs)
  +ar3 = ApSrcs.ar(rn)
  +srcs = List.append(&2, U32, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar2, O.Found.i(bx))), U32.to_nat(0)), 0)], ApSrcs.ss(rn))
  rop = rr_ap_red_op.of(O.Node.arg(O.Arena.node((ar2), (x))))
  +ropm = {Some{rop} : Maybe<&2, O.Op>}
  +arg = O.UOp.reduce.arg(ropm)
  O.UOp.new(ar3, O.OpsREDUCE{}, srcs, arg, O.TNone{})

def rr_ap_red_some(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
                   +x: U32) -> Maybe<&2, O.Found>:
  +f = rr_ap_red_new(ar, tb, tbl, ctx, x)
  Some{f}

# RULE 3 -- `STACK` -> `WHERE` (`indexing.py:112-125`, `convert_stack_to_where`) -- IS
def rr_ap_wall_hit(+ar: O.Arena, +ctx: IX.IxCtx, +x: U32) -> Bool:
  Bool.and(IX.ix_rngm_has(IX.IxCtx.rngm(ctx), x), O.eq_op(O.Node.op(O.Arena.node((ar), (x))), O.OpsSTACK{}))

# RULE 2 -- `PAD` -> `WHERE` (`indexing.py:98-103`, `convert_pad_to_where_to_keep_behavior_local`):
# `get_valid` -- ops.py:640 -- AND THE `WHERE` ARM IS GUARDED, BECAUSE A NODE WITH FEWER
def rr_ap_valid.of(+ar: O.Arena, +n: U32, +t: U32) -> U32:
  H.if_lazy(&2, U32, (O.eq_op(O.Node.op(O.Arena.node((ar), (n))), O.OpsWHERE{})), w1 => H.if_lazy(&2, U32, (O.UOp.is_invalid(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, n)), U32.to_nat(2)), 0))), w0 => Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, n)), U32.to_nat(0)), 0), w0 => t), w1 => t)

# `uprod` OVER THE VALID LIST (`indexing.py:101`): THE AND, WITH `const(True)` AS THE
def rr_ap_valid.go(+ps: List<&2, U32>, +tbl: List<&2, IX.IxRange>, +acc: U32, +t: U32,
                   +ar: O.Arena) -> (O.Arena & U32):
  match ps:
    case Nil{}: (ar, acc)
    case p <> pt:
      +f = IX.ix_rg_node(O.AXIS_WEAK{}, ar, IX.ix_tbl_at(tbl, p))
      +v = rr_ap_valid.of(O.Found.ar(f), O.Found.i(f), t)
      +c = O.UOp.new(O.Found.ar(f), O.OpsAND{}, [acc, v], O.ANone{}, O.TNone{})
      rr_ap_valid.go(pt, tbl, O.Found.i(c), t, O.Found.ar(c))

# (`indexing.py:99`), AND THE `INDEX` HALF OF IT (`indexing.py:100`) IS ABOUT `INDEX`
# UPSTREAM'S `bx.src[0]` (`indexing.py:100`): THE REBUILT SRC0, NOT THE NODE THE PAD
def rr_ap_pad_where.go(+ps: List<&2, U32>, +tbl: List<&2, IX.IxRange>,
                       p: (O.Arena & U32), +ar: O.Arena, +x: U32, +tb: F.Table,
                       +ctx: IX.IxCtx) -> O.Found:
  (ar1, v) = p
  +z = O.UOp.new(ar1, O.OpsCONST{}, Nil{}, O.APy{O.CFloat{0.0}}, O.TNone{})
  +s0 = rr_ap_src.of(O.Found.ar(z), tb, tbl, ctx, x, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0), 0,
                      rr_ap_dsrc_n(ar, x))
  O.UOp.new(O.Found.ar(s0), O.OpsWHERE{}, [v, O.Found.i(s0), O.Found.i(z)], O.ANone{}, O.TNone{})

def rr_ap_pad_where(+ar: O.Arena, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx, +x: U32,
                    +tb: F.Table) -> O.Found:
  +ps = rr_ap_inp.of(IX.ix_rngm_get(IX.IxCtx.rngm(ctx), x))
  +t = O.UOp.new((ar), O.OpsCONST{}, Nil{}, O.APy{O.CBool{True{}}}, O.TNone{})
  rr_ap_pad_where.go(ps, tbl, rr_ap_valid.go(ps, tbl, O.Found.i(t), O.Found.i(t), O.Found.ar(t)),
                     ar, x, tb, ctx)

def rr_ap_pad_some(+ar: O.Arena, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx, +x: U32,
                  +tb: F.Table) -> Maybe<&2, O.Found>:
  +f = rr_ap_pad_where(ar, tbl, ctx, x, tb)
  Some{f}

# RULE 5 -- `GroupOp.Movement` (`indexing.py:127-128`):
# name="x")`, `indexing.py:140`), => - - AND LEAVING THAT OUT MAKES IT
def rr_ap_r5.some(+ar: O.Arena, +s: U32) -> Maybe<&2, O.Found>:
  +f = rr_ap_keep(ar, s)
  Some{f}

# RULES 4 THEN 5, IN UPSTREAM's ORDER.
def rr_ap_r45.go(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
                 +x: U32, +r4: Maybe<&2, O.Found>) -> Maybe<&2, O.Found>:
  Bool.pick(Maybe<&2, O.Found>, Maybe.is_some(&2, O.Found, r4), r4, Bool.pick(Maybe<&2, O.Found>, Bool.and(O.GroupOp.movement((O.Node.op(O.Arena.node((ar), (x))))), Bool.or(IX.ix_rngm_has(IX.IxCtx.rngm(ctx), x), rr_ap_index(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0)))), rr_ap_r5.some(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0)), None{}))

def rr_ap_r45.of(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
                  +x: U32) -> Maybe<&2, O.Found>:
  Bool.pick(Maybe<&2, O.Found>, Bool.or(rr_ap_index(ar, x), O.eq_op(O.Node.op(O.Arena.node(ar, x)), O.OpsSTAGE{})), None{},
    rr_ap_r45.go(ar, tb, tbl, ctx, x, rr_ap_r4(ar, tb, tbl, ctx, x)))

def rr_ap_once.wall(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
                    +x: U32) -> Maybe<&2, O.Found>:
  Bool.pick(Maybe<&2, O.Found>, rr_ap_wall_hit(ar, ctx, x), None{},
    rr_ap_r45.of(ar, tb, tbl, ctx, x))

def rr_ap_once.pad2(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
                    +x: U32, hit: Bool) -> Maybe<&2, O.Found>:
  match hit:
    case True{}: rr_ap_pad_some(ar, tbl, ctx, x, tb)
    case False{}: rr_ap_once.wall(ar, tb, tbl, ctx, x)

def rr_ap_once.pad(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
                   +x: U32) -> Maybe<&2, O.Found>:
  rr_ap_once.pad2(ar, tb, tbl, ctx, x, Bool.and(O.eq_op(O.Node.op(O.Arena.node((ar), (x))), O.OpsPAD{}), IX.ix_rngm_has(IX.IxCtx.rngm(ctx), x)))

# wall (the `STACK`), then 4 then 5 -- UPSTREAM's ORDER (`indexing.py:132-140`).
def rr_ap_once.of(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
                  +x: U32) -> Maybe<&2, O.Found>:
  Bool.pick(Maybe<&2, O.Found>, Bool.and(O.eq_op(O.Node.op(O.Arena.node((ar), (x))), O.OpsREDUCE{}), Bool.and(U32.is_ne(rr_ap_red_num(ar, x), 0), IX.ix_rngm_has(IX.IxCtx.rngm(ctx), x))), rr_ap_red_some(ar, tb, tbl, ctx, x),
    rr_ap_once.pad(ar, tb, tbl, ctx, x))


def rr_ap_once(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
               +x: U32) -> Maybe<&2, O.Found>:
  rr_ap_once.of(ar, tb, tbl, ctx, x)

def rr_ap_ar(+r: Maybe<&2, O.Found>, +ar: O.Arena) -> O.Arena:
  match r:
    case Some{f}: O.Found.ar(f)
    case None{}: ar

def rr_ap_fix.go(+fuel: Nat, +ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>,
                 +ctx: IX.IxCtx, +n: U32, +acc: Maybe<&2, O.Found>) -> Maybe<&2, O.Found>:
  match fuel:
    case 0n: acc
    case 1n+f:
      +r = rr_ap_once(ar, tb, tbl, ctx, n)
      +ar2 = rr_ap_ar(r, ar)
      Bool.pick(Maybe<&2, O.Found>, Maybe.is_none(&2, O.Found, r), acc,
        rr_ap_fix.go(f, ar2, tb, tbl, ctx, H.when_some(&2, &2, O.Found, U32, r, f => O.Found.i(f), n), r))

def rr_ap_fix(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
              +x: U32) -> Maybe<&2, O.Found>:
  rr_ap_fix.go(16n, ar, tb, tbl, ctx, x, None{})

# the fixed point's answer, or the node itself IF no rule fired.
def rr_ap_fix_val.go(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
                     +x: U32, +r: Maybe<&2, O.Found>) -> O.Found:
  match r:
    case Some{f}: f
    case None{}: rr_ap_keep(ar, x)

def rr_ap_fix_val(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
                  +x: U32) -> O.Found:
  rr_ap_fix_val.go(ar, tb, tbl, ctx, x, rr_ap_fix(ar, tb, tbl, ctx, x))

# THE SRCS, REMAPPED.
def rr_ap_final_srcs.go(+fin: List<&2, ApRep>, +ss: List<&2, U32>,
                        +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}: acc
    case s <> t:
      rr_ap_final_srcs.go(fin, t,
        List.append(&2, U32, acc, [Maybe.default(&2, U32, ap_rep_get(fin, s), s)]))

def rr_ap_final_srcs(+fin: List<&2, ApRep>, +ss: List<&2, U32>) -> List<&2, U32>:
  rr_ap_final_srcs.go(fin, ss, Nil{})

# excludes `INDEX` and `STAGE` (`indexing.py:138`), => and the `END`'s rule-4
def rr_ap_fresh_one(+ar: O.Arena, +i: U32, +fin: List<&2, ApRep>) -> ApFin:
  +ss = O.Node.src(O.Arena.node(ar, i))
  +ms = rr_ap_final_srcs(fin, ss)
  +f = O.UOp.replace(ar, i, None{}, Some{ms}, None{}, None{})
  ApFin.of(O.Found.ar(f), List.append(&2, ApRep, (fin), [ApRep.of((i), (O.Found.i(f)))]))

def rr_ap_fresh.go(fuel: Nat, +i: U32, +ar: O.Arena, +fin: List<&2, ApRep>) -> ApFin:
  match fuel:
    case 0n: ApFin.of(ar, fin)
    case 1n+f:
      +one = rr_ap_fresh_one(ar, i, fin)
      rr_ap_fresh.go(f, U32.add(i, 1), ApFin.ar(one), ApFin.fin(one))

# upstream's `toposort` is a post-order (`ops.py:289-301`: the node is added
def rr_ap_walk.go(+fuel: Nat, +ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>,
                  +ctx: IX.IxCtx, +ns: List<&2, U32>,
                  +fin: List<&2, ApRep>) -> ApFin:
  match fuel:
    case 0n: ApFin.of(ar, fin)
    case 1n+f:
      match ns:
        case Nil{}: ApFin.of(ar, fin)
        case x <> t:
          +before = O.Arena.n(ar)
          +fx = rr_ap_fix_val(ar, tb, tbl, ctx, x)
          +ar2 = O.Found.ar(fx)
          +after = O.Arena.n(ar2)
          +fr = rr_ap_fresh.go(U32.to_nat(U32.sub(after, before)), before, ar2, fin)
          +ar3 = ApFin.ar(fr)
          +fin2 = ApFin.fin(fr)
          +ms = rr_ap_final_srcs(fin2, O.Node.src(O.Arena.node(ar3, O.Found.i(fx))))
          +g = O.UOp.replace(ar3, O.Found.i(fx), None{}, Some{ms}, None{}, None{})
          +ar4 = O.Found.ar(g)
          +i = O.Found.i(g)
          rr_ap_walk.go(f, ar4, tb, tbl, ctx, t,
            List.append(&2, ApRep, fin2, [ApRep.of(x, i)]))

def rr_ap_walk(+ar: O.Arena, +tb: F.Table, +tbl: List<&2, IX.IxRange>, +ctx: IX.IxCtx,
               +ns: List<&2, U32>) -> ApFin:
  rr_ap_walk.go(List.length(&2, U32, ns), ar, tb, tbl, ctx, ns, Nil{})

# the rebuilt root: the map's answer for the sink.
def rr_ap_root(+fin: List<&2, ApRep>, +s: U32) -> U32:
  Maybe.default(&2, U32, ap_rep_get(fin, s), s)

def rr_wall_count.go(+ns: List<&2, U32>, +ar: O.Arena, +ctx: IX.IxCtx, acc: U32) -> U32:
  match ns:
    case Nil{}: acc
    case x <> t:
      rr_wall_count.go(t, ar, ctx, U32.add(acc, Bool.to_u32(rr_ap_wall_hit(ar, ctx, x))))

# THE POST-APPLY END WIDENING -- `bufferize_to_store`'s AFTER ARM (`rangeify.py:222`,
type WRep is Data:
  WRep{old: U32, new: U32}

def rw_get.go(+k: U32, +rs: List<&2, WRep>) -> U32:
  match rs:
    case Nil{}: k
    case WRep{old, new} <> t: Bool.pick(U32, U32.is_eq(old, k), new, rw_get.go(k, t))

def rw_get(+rs: List<&2, WRep>, +k: U32) -> U32: rw_get.go(k, rs)

def rw_srcs.go(+ss: List<&2, U32>, +rs: List<&2, WRep>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}: acc
    case x <> t: rw_srcs.go(t, rs, List.append(&2, U32, acc, [rw_get(rs, x)]))

def rg_rngs.go(+ar: O.Arena, +ns: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ns:
    case Nil{}: acc
    case n <> t:
      +u = Bool.pick(List<&2, U32>,
             Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsRANGE{}), Bool.not(F.mem_u32(acc, n))),
             List.append(&2, U32, acc, [n]), acc)
      rg_rngs.go(ar, t, u)

def rg_afts.go(+ar: O.Arena, +ns: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ns:
    case Nil{}: acc
    case n <> t:
      +u = Bool.pick(List<&2, U32>, O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsAFTER{}),
                     F.set_union(acc, rg_rngs.go(ar, O.UOp.toposort(O.Arena.budget(ar), ar, n), Nil{})), acc)
      rg_afts.go(ar, t, u)

def rg_minus.go(+xs: List<&2, U32>, +ds: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t:
      rg_minus.go(t, ds, Bool.pick(List<&2, U32>, F.mem_u32(ds, x), acc, List.append(&2, U32, acc, [x])))

def rw_ranges(+ar: O.Arena, +e: U32) -> List<&2, U32>:
  rg_rngs.go(ar, O.UOp.toposort(O.Arena.budget(ar), ar, e), Nil{})

def rr_widen.end(+ar: O.Arena, +e: U32, +tb: F.Table) -> O.Found:
  +ns = O.UOp.toposort(O.Arena.budget(ar), ar, e)
  +closed = rg_rngs.go(ar, O.Arena.src_from(ar, e, 1), Nil{})
  +extra = rg_minus.go(rg_minus.go(rw_ranges(ar, e), rg_afts.go(ar, ns, Nil{}), Nil{}), closed, Nil{})
  O.UOp.end(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, e)), U32.to_nat(0)), 0), List.concat(&2, U32, [closed, extra]))

def rr_widen.op3(p: (Bool & O.Found), +tb: F.Table) -> O.Found:
  (cl, +b) = p
  match cl:
    case True{} : rr_widen.end(O.Found.ar(b), O.Found.i(b), tb)
    case False{}: b

def rr_widen.op2(+b: O.Found, isend: Bool, +tb: F.Table) -> O.Found:
  match isend:
    case True{} : rr_widen.op3((Bool.not(sk_open(O.Found.ar(b), O.Found.i(b))), b), tb)
    case False{}: b

def rr_widen.one(+n: U32, p: (O.Arena & List<&2, WRep>), +tb: F.Table) -> (O.Arena & List<&2, WRep>):
  (+ar, +rs) = p
  +f = rr_widen.op2(O.UOp.new(ar, O.Node.op(O.Arena.node(ar, n)), rw_srcs.go(O.Node.src(O.Arena.node(ar, n)), rs, Nil{}), O.Node.arg(O.Arena.node(ar, n)), O.Node.tag(O.Arena.node(ar, n))), O.eq_op(O.Node.op(O.Arena.node(ar, n)), O.OpsEND{}), tb)
  (O.Found.ar(f), List.append(&2, WRep, rs, [WRep{n, O.Found.i(f)}]))

def rr_widen.go(+ns: List<&2, U32>, p: (O.Arena & List<&2, WRep>), +tb: F.Table) -> (O.Arena & List<&2, WRep>):
  match ns:
    case Nil{}: p
    case n <> t: rr_widen.go(t, rr_widen.one(n, p, tb), tb)

def rr_widen.all.fin(p: (O.Arena & List<&2, WRep>), +root: U32) -> O.Found:
  (+a, +rs) = p
  O.Found{a, rw_get(rs, root)}

def rr_run_rangeify.go(p: (O.Arena & RrMap), sink: U32, +tb: F.Table) -> O.Found:
  (+ar, +m) = p
  +sk = sink
  +ctx = RrMap.ctx(m)
  +tbl = RrMap.tbl(m)
  +ns = O.UOp.toposort(O.Arena.budget(ar), ar, sk)
  +rep = rr_ap_walk(ar, tb, tbl, ctx, ns)
  +root = rr_ap_root(ApFin.fin(rep), sk)
  rr_widen.all.fin(rr_widen.go(O.UOp.toposort(O.Arena.budget((ApFin.ar(rep))), (ApFin.ar(rep)), root), ((ApFin.ar(rep)), Nil{}), tb), root)

def rr_run_rangeify(+ar: O.Arena, sink: U32) -> O.Found:
  +sk = sink
  +tb = F.Folded.t(F.folded(ar))
  rr_run_rangeify.go(rr_range_map(ar, tb, sk), sk, tb)

# THE PORT's `get_kernel_graph` -- `rangeify.py:341-376`: THE PORT's OWN
def rr_kernel_graph(+ar: O.Arena, sink: U32) -> O.Found:
  +r = rr_run_rangeify(ar, sink)
  eng_run_stages(eng_stages(), eng_fresh(Eng{(O.Found.ar(r)), Nil{}, F.folded((O.Found.ar(r)))}), (O.Found.i(r)))
def rr_ap_rebuilt.go(+ar: O.Arena, +ss: List<&2, U32>, +es: List<&2, ApRep>,
                     +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}: acc
    case s <> t:
      +m = ap_rep_get(es, s)
      rr_ap_rebuilt.go(ar, t, es,
        List.append(&2, U32, acc,
          [Maybe.default(&2, U32, m, s)]))


def rr_rep_str.go(+es: List<&2, ApRep>, +ar: O.Arena, +acc: List<&2, String>) -> List<&2, String>:
  match es:
    case Nil{}: acc
    case e <> t:
      rr_rep_str.go(t, ar, List.append(&2, String, acc,
        [String.concat([U32.show(ApRep.old(e)), "->", U32.show(ApRep.new(e)), ":",
                        rr_node_str(ar, ApRep.old(e)), "/", rr_node_str(ar, ApRep.new(e))])]))

def rr_dims_str.go(+ds: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ds:
    case Nil{}: acc
    case d <> t: rr_dims_str.go(t, List.append(&2, String, acc, [U32.show(d)]))

def rr_dims_str(+ds: List<&2, U32>) -> String:
  String.join(rr_dims_str.go(ds, Nil{}), ",")

# OF `x.src[0]` (`indexing.py:294`), => AND A `CONST 0` IN THE PORT's ANSWER
def rr_reduce_reading(+ar: O.Arena, +tb: F.Table, +x: U32) -> String:
  +red = rr_is_reduce(ar, x)
  Bool.pick(String, red,
    String.concat(["n=", U32.show(rr_reduce_n.of(O.Node.arg(O.Arena.node(ar, x)))),
                   " src0=", rr_dims_str(IX.rr_dims(ar, tb, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0)))]),
    "")

def rr_dims_row.go(+ns: List<&2, U32>, +ar: O.Arena, +tb: F.Table,
                   +acc: List<&2, String>) -> List<&2, String>:
  match ns:
    case Nil{}: acc
    case x <> t:
      rr_dims_row.go(t, ar, tb, List.append(&2, String, acc,
        [String.concat([rr_node_str(ar, x), "=", rr_dims_str(IX.rr_dims(ar, tb, x)),
                        rr_reduce_reading(ar, tb, x)])]))

def rr_tbl_str.go(+tbl: List<&2, IX.IxRange>, +acc: List<&2, String>) -> List<&2, String>:
  match tbl:
    case Nil{}: acc
    case e <> t: rr_tbl_str.go(t, List.append(&2, String, acc,
      [String.concat([U32.show(IX.IxRange.idx(e)), ":", U32.show(IX.IxRange.kind(e)),
                      ":", U32.show(IX.IxRange.ext(e))])]))

# THE RANGE MAP'S ENTRY FOR ONE NODE (`indexing.py:306`, the port's `rr_p5`) -- the row that
def rr_rngm_ins.go(+ar: O.Arena, +tbl: List<&2, IX.IxRange>, +ps: List<&2, U32>,
                   +acc: List<&2, String>) -> List<&2, String>:
  match ps:
    case Nil{}: acc
    case p <> t:
      +e = IX.ix_tbl_at(tbl, p)
      +f = IX.ix_rg_node(O.AXIS_WEAK{}, ar, e)
      +k = IX.IxRange.kind(e)
      +op = rr_op_name(O.Node.op(O.Arena.node(O.Found.ar(f), O.Found.i(f))))
      rr_rngm_ins.go(ar, tbl, t, List.append(&2, String, acc,
        [String.concat([U32.show(p), ":", U32.show(k), ":", op])]))
