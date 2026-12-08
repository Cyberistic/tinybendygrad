



# carries a `TODO(p3) ... def index` marker -- TODO(p3) ops.py:549  symbol=index --

import Base
import ./../helpers.bend as H
import ./../base.bend as B
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F


type Ker is Data:
  Ker{ar: O.Arena, at: U32}

def Ker.ar(x: Ker) -> O.Arena:
  match x:
    case Ker{ar, at}: ar

def Ker.at(x: Ker) -> U32:
  match x:
    case Ker{ar, at}: at

def ker_hit(+f: O.Found) -> Ker:
  Ker{O.Found.ar(f), O.Found.i(f)}

# `ret is not uop` -- ops.py:1618, inverted exactly as `hop_self` inverts it.
def ker_self.of(drop: Bool, +r: Ker) -> Ker:
  match drop:
    case True{} : Ker{Ker.ar(r), 0}
    case False{}: r

def ker_self(+r: Ker, self: U32) -> Ker:
  ker_self.of(Bool.or(U32.is_eq(Ker.at(r), self), U32.is_zero(Ker.at(r))), r)

def b2u.of(empty: Bool, r: U32) -> U32:
  match empty:
    case True{} : r
    case False{}: 0

def k2u.of(b: Bool, lo: U32) -> U32:
  match b:
    case True{} : lo
    case False{}: 0

def k2u(b: Bool) -> U32:
  k2u.of(b, 1)

def b2u(have: U32, r: U32) -> U32:
  b2u.of(U32.is_zero(have), r)

def n_of(ts: List<&2, O.PMEntry>) -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, ts))

# THE READERS. `O.Arena`'s readers return BARE values, not `Maybe`.
def kn_op(+ar: O.Arena, i: U32) -> O.Op:
  O.Node.op(O.Arena.node(ar, i))

def kn_arg(+ar: O.Arena, i: U32) -> O.Arg:
  O.Node.arg(O.Arena.node(ar, i))

def kn_tag(+ar: O.Arena, i: U32) -> O.Tag:
  O.Node.tag(O.Arena.node(ar, i))

def kn_src(+ar: O.Arena, i: U32, n: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(n)), 0)

def kn_src0(+ar: O.Arena, i: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(0)), 0)

def kn_nsrc(+ar: O.Arena, i: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, i))))

def kn_srcs(+ar: O.Arena, i: U32) -> List<&2, U32>:
  O.Node.src(O.Arena.node(ar, i))

def kn_src_from(+ar: O.Arena, i: U32, k: U32) -> List<&2, U32>:
  O.Arena.src_from(ar, i, k)

def kn_is(+ar: O.Arena, i: U32, want: O.Op) -> Bool:
  O.eq_op(kn_op(ar, i), want)

def kn_nsrc_is(+ar: O.Arena, i: U32, n: U32) -> Bool:
  U32.is_eq(kn_nsrc(ar, i), n)

def kn_nsrc_ge(+ar: O.Arena, i: U32, n: U32) -> Bool:
  U32.is_ge(kn_nsrc(ar, i), n)

# `pm_cast_float_alu` -- __init__.py:244-247. the op set and the table are
def kn_alu_is(op: O.Op) -> Bool:
  match op:
    case O.OpsSIN{}       : True{}
    case O.OpsLOG2{}      : True{}
    case O.OpsEXP2{}      : True{}
    case O.OpsSQRT{}      : True{}
    case O.OpsRECIP{}: True{}
    case _: False{}

def cfa_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsSIN{}, O.OpsLOG2{}, O.OpsEXP2{}, O.OpsSQRT{}, O.OpsRECIP{}], Nil{}}]

# `UOp.replace` -- ops.py:252, with `arg` and `tag` as PARAMETERS. The arena
def kn_replace(op: O.Op, arg: O.Arg, +ar: O.Arena, +self: U32, src: List<&2, U32>) -> Ker:
  ker_hit(O.UOp.new(ar, op, src, arg, kn_tag(ar, self)))

# PASS 1 -- `do_number_param`, __init__.py:33-36. PORTED IN FULL.

def kn_slot.of(a: O.Arg, none: U32) -> U32:
  match a:
    case O.AParam{pa}: O.ParamArg.slot(pa)
    case _: none

def u32_none() -> U32:
  O.ParamArg.no_slot()
def kn_slot(+ar: O.Arena, i: U32) -> U32:
  kn_slot.of(kn_arg(ar, i), u32_none())

def pa(slot: U32) -> O.ParamArg:
  O.ParamArg{slot, S.int32(), None{}, None{}, S.AGlobal{}, None{}, False{}, None{},
             None{}, False{}, None{}, None{}}

def kn_slot_missing(+ar: O.Arena, i: U32) -> Bool:
  U32.is_eq(kn_slot(ar, i), u32_none())

type NP is Data:
  NP{k: Ker, n: U32}

def NP.k(x: NP) -> Ker:
  match x:
    case NP{k, n}: k

def NP.n(x: NP) -> U32:
  match x:
    case NP{k, n}: n

def kn_param_slot(+ar: O.Arena, +i: U32, slot: U32) -> Ker:
  ker_hit(O.UOp.new(ar, kn_op(ar, i), O.Node.src(O.Arena.node(ar, i)), O.AParam{pa(slot)}, kn_tag(ar, i)))

def kn_np.go(fresh: Bool, +ar: O.Arena, i: U32, slot: U32) -> Ker:
  match fresh:
    case True{} : kn_param_slot(ar, i, slot)
    case False{}: Ker{ar, 0}

def kn_np.next(fresh: Bool, n: U32) -> U32:
  match fresh:
    case True{} : U32.add(n, 1)
    case False{}: n

def kn_np.of(+fresh: Bool, +ar: O.Arena, i: U32, +n: U32) -> NP:
  NP{kn_np.go(fresh, ar, i, n), kn_np.next(fresh, n)}

def kn_np(+ar: O.Arena, +i: U32, n: U32) -> NP:
  kn_np.of(kn_slot_missing(ar, i), ar, i, n)

# The table: `pm_number_params`, __init__.py:36-40. ONE rule, `UPat(PARAM,
def np_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsPARAM{}], Nil{}}]   # __init__.py:39  UPat(Ops.PARAM, name="x")

def np_try.go(ok: Bool, +ar: O.Arena, +self: U32, +np: NP) -> Ker:
  match ok:
    case True{} : ker_self(NP.k(np), self)
    case False{}: Ker{ar, 0}

def pm_number_params.of(ok: Bool, +np: NP, +ar: O.Arena, +self: U32) -> NP:
  NP{np_try.go(ok, ar, self, np), NP.n(np)}

def pm_number_params(+n: U32, +ar: O.Arena, +self: U32) -> NP:
  pm_number_params.of(O.op_in([O.OpsPARAM{}], O.Node.op(O.Arena.node(ar, self))), kn_np(ar, self, n), ar, self)

# `build_range_map` -- __init__.py:40-45. ported, and the port is now wrong.


def kn_unroll.ax(t: O.AxisType) -> Bool:
  match t:
    case O.AXIS_UNROLL{}: True{}
    case O.AXIS_UPCAST{}: True{}
    case _: False{}

def kn_unroll.at(m: Maybe<&2, O.AxisType>) -> Bool:
  match m:
    case Some{t}: kn_unroll.ax(t)
    case None{}  : False{}

# `axis_type` is a `Maybe` whose `_` arm is the `None` of `ops.py:507`'s assert.
def kn_is_expand0(tb: F.Table, +ar: O.Arena, +i: U32) -> Bool:
  Bool.and(kn_is(ar, i, O.OpsRANGE{}), kn_unroll.at(F.UOp.axis_type(ar, i)))

def kn_rm_len.go(fuel: Nat, +tb: F.Table, +ar: O.Arena, +last: U32, acc: U32) -> U32:
  match fuel:
    case 0n   : acc
    case 1n+p : kn_rm_len.go(p, tb, ar, U32.sub(last, 1),
                             U32.add(acc, k2u(kn_is_expand0(tb, ar, last))))

def kn_range_map_n(+tb: F.Table, +ar: O.Arena) -> U32:
  kn_rm_len.go(U32.to_nat(O.Arena.n(ar)), tb, ar, U32.sub(O.Arena.n(ar), 1), 0)

# `is_shape_changing_bitcast` and `maybe_load` -- __init__.py:226-227. BOTH
def kn_is_bitcast(+ar: O.Arena, i: U32) -> Bool:
  kn_is(ar, i, O.OpsBITCAST{})

# __init__.py:227  u.addrspace` needs `Derived.addr` to answer for an Elementwise
def kn_alu_loadable.addr(ad: S.Addr, bad: Bool) -> Bool:
  match ad:
    case S.AGlobal{}: Bool.or(bad, True{})
    case S.ALocal{} : Bool.or(bad, True{})
    case S.AReg{}   : Bool.or(bad, True{})
    case _: bad

def kn_alu_loadable.ax(a: Maybe<&2, S.Addr>, bad: Bool) -> Bool:
  match a:
    case Some{ad}: kn_alu_loadable.addr(ad, bad)
    case None{}   : bad

def kn_alu_loadable.go(m: Maybe<&2, Maybe<&2, S.Addr>>, bad: Bool) -> Bool:
  match m:
    case Some{a}: kn_alu_loadable.ax(a, bad)
    case None{}  : bad

def kn_alu_loadable(+tb: F.Table, +ar: O.Arena, i: U32) -> Bool:
  kn_alu_loadable.go(F.fold.addr(ar, tb, i), False{})

# `UOp(Ops.LOAD, src=(u,))` (ops.py:594), which is `UOp.new` with the LOAD op.
type Sub is Data:
  Sub{was: U32, now: U32}

def Sub.was(s: Sub) -> U32:
  match s:
    case Sub{was, now}: was

def Sub.now(s: Sub) -> U32:
  match s:
    case Sub{was, now}: now

def lw_find.same(s: Sub, x: U32) -> Bool:
  U32.is_eq(Sub.was(s), x)

def lw_find.hit(same: Bool, s: Sub, hold: U32) -> U32:
  match same:
    case True{} : Sub.now(s)
    case False{}: hold

# `replaced.get(x, x)` -- the FIRST match, since a key is written at most once.
def lw_find.go(ss: List<&2, Sub>, +x: U32, hold: U32) -> U32:
  match ss:
    case Nil{}    : hold
    case +s <> t  : lw_find.go(t, x, lw_find.hit(lw_find.same(s, x), s, hold))

def lw_find(+ss: List<&2, Sub>, +x: U32) -> U32:
  lw_find.go(ss, x, x)

type ALS is Data:
  ALS{ar: O.Arena, ss: List<&2, U32>}

def ALS.ar(x: ALS) -> O.Arena:
  match x:
    case ALS{ar, ss}: ar

def ALS.ss(x: ALS) -> List<&2, U32>:
  match x:
    case ALS{ar, ss}: ss

# `maybe_load` (`codegen/__init__.py:205`) tests `u.addrspace` of the NEW node. The port asked

# `maybe_load` -- ONE SOURCE, LOADED IF LOADABLE, IN THE ARENA THE CALLER CARRIES.
def kn_map1.of(+loadable: Bool, s: U32, +r: ALS) -> ALS:
  match loadable:
    case True{}:
      +f = O.UOp.new(ALS.ar(r), O.OpsLOAD{}, [s], O.ANone{}, O.TNone{})
      ALS{O.Found.ar(f), List.append(&2, U32, ALS.ss(r), [O.Found.i(f)])}
    case False{}:
      ALS{ALS.ar(r), List.append(&2, U32, ALS.ss(r), [s])}

def kn_map1(+tb: F.Table, +s: U32, +r: ALS) -> ALS:
  kn_map1.of(kn_alu_loadable(tb, ALS.ar(r), s), s, r)

# `maybe_load(s)` -- `u.load() if u.addrspace in (GLOBAL, LOCAL, REG) else u` (codegen/__init__.py:205),
def mem_flag.code(+op: O.Op) -> U32:
  match op:
    case O.OpsBUFFER{}: 1
    case O.OpsPARAM{}: 1
    case O.OpsALLOC{}: 1
    case O.OpsREFPARAM{}: 1
    case O.OpsINDEX{}: 2
    case O.OpsCAST{}: 2
    case O.OpsAFTER{}: 2
    case O.OpsUNSHARD{}: 2
    case O.OpsMSTACK{}: 2
    case O.OpsMSELECT{}: 2
    case _: Bool.pick(U32, O.GroupOp.movement(op), 2, 0)

def mem_flag.pick(code: U32, src0_mem: Bool) -> Bool:
  match code:
    case 1: True{}
    case 2: src0_mem
    case _: False{}

def mem_flag(+op: O.Op, src0_mem: Bool) -> Bool:
  mem_flag.pick(mem_flag.code(op), src0_mem)

def Sub.fl(now: U32) -> Bool: U32.is_eq(now, 1)

def flag_get.go(+k: U32, +fm: List<&2, Sub>) -> Maybe<&2, Bool>:
  match fm:
    case Nil{}: None{}
    case Sub{was, now} <> t:
      Bool.pick(Maybe<&2, Bool>, U32.is_eq(was, k), Some{Sub.fl(now)}, flag_get.go(k, t))

def flag_get(+fm: List<&2, Sub>, +k: U32) -> Bool:
  Maybe.default(&2, Bool, flag_get.go(k, fm), False{})

# A MEMORY NODE IS LOADED; AN ALU NODE IS LEFT ALONE.
def kn_map1.sub2(mem: Bool, +s2: U32, +r: ALS) -> ALS:
  match mem:
    case True{} : kn_map1.of(True{}, s2, r)
    case False{}: ALS{ALS.ar(r), List.append(&2, U32, ALS.ss(r), [s2])}

def kn_map_load.go(ss: List<&2, U32>, +sub: List<&2, Sub>, +fm: List<&2, Sub>, r: ALS) -> ALS:
  match ss:
    case Nil{}   : r
    case +s <> t : kn_map_load.go(t, sub, fm, kn_map1.sub2(flag_get(fm, s), lw_find(sub, s), r))

def al_0.of(+shaped: Bool, +ar: O.Arena, +self: U32, +r: ALS) -> Ker:
  match shaped:
    case True{} : ker_hit(O.UOp.new(ALS.ar(r), O.Node.op(O.Arena.node(ar, self)), ALS.ss(r),
                                   O.Node.arg(O.Arena.node(ar, self)), O.Node.tag(O.Arena.node(ar, self))))
    case False{}: Ker{ar, 0}

def al_store_src(+sub: List<&2, Sub>, +fm: List<&2, Sub>, +ar: O.Arena, +self: U32) -> ALS:
  +v = kn_src(ar, self, 1)
  +m = kn_map1.sub2(flag_get(fm, v), lw_find(sub, v), ALS{ar, [kn_src0(ar, self)]})
  ALS{ALS.ar(m), List.concat(&2, U32, [ALS.ss(m), O.Arena.src_from(ALS.ar(m), self, 2)])}

def al_1(+sub: List<&2, Sub>, +fm: List<&2, Sub>, +ar: O.Arena, +self: U32) -> Ker:
  al_0.of(kn_is(ar, self, O.OpsSTORE{}), ar, self, al_store_src(sub, fm, ar, self))

# The table: `pm_add_loads`, __init__.py:223-227. TWO rules, and the first is a
def al_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsREDUCE{}, O.OpsWMMA{}, O.OpsSTACK{}], Nil{}},   # :224 Elementwise|{REDUCE,WMMA,STACK}
   O.PMEntry{1, [O.OpsSTORE{}], Nil{}}]                                # :226 STORE

def kn_map_load(ss: List<&2, U32>, +sub: List<&2, Sub>, +fm: List<&2, Sub>, +ar: O.Arena) -> ALS:
  kn_map_load.go(ss, sub, fm, ALS{ar, Nil{}})

def al_dispatch(+sub: List<&2, Sub>, +fm: List<&2, Sub>, tag: U32, +ar: O.Arena, +self: U32) -> Ker:
  match tag:
    case 0: al_0.of(Bool.or(Bool.or(kn_is(ar, self, O.OpsREDUCE{}), kn_is(ar, self, O.OpsWMMA{})),
                             Bool.or(kn_is(ar, self, O.OpsSTACK{}), Bool.not(kn_is_bitcast(ar, self)))),
                    ar, self, kn_map_load(kn_srcs(ar, self), sub, fm, ar))
    case 1: al_1(sub, fm, ar, self)
    case _: Ker{ar, 0}

def al_try.go(ok: Bool, tag: U32, +sub: List<&2, Sub>, +fm: List<&2, Sub>,
              +ar: O.Arena, +self: U32) -> Ker:
  match ok:
    case True{} : ker_self(al_dispatch(sub, fm, tag, ar, self), self)
    case False{}: Ker{ar, 0}

def al_next(h: Ker, r: Ker) -> Ker:
  match h r:
    case Ker{ha, +hn} Ker{ra, rn}:
      Bool.pick(Ker, U32.is_zero(hn), Ker{ra, rn}, Ker{ha, hn})

def al_elemwise(+ar: O.Arena, i: U32) -> Bool:
  +op = O.Node.op(O.Arena.node(ar, i))
  Bool.or(O.GroupOp.unary(op), Bool.or(O.GroupOp.binary(op), O.GroupOp.ternary(op)))

def al_ok(+ops: List<&2, O.Op>, +ar: O.Arena, +self: U32) -> Bool:
  Bool.or(O.op_in(ops, O.Node.op(O.Arena.node(ar, self))), al_elemwise(ar, self))

def al_scan(rs: List<&2, O.PMEntry>, +sub: List<&2, Sub>, +fm: List<&2, Sub>, +ar: O.Arena,
            +self: U32, +h: Ker) -> Ker:
  match rs:
    case Nil{}  : h
    case +e <> t: al_scan(t, sub, fm, ar, self, al_next(h,
      al_try.go(al_ok(O.PMEntry.ops(e), ar, self), O.PMEntry.tag(e), sub, fm, ar, self)))

def pm_add_loads(+fx: F.Folded, +ar: O.Arena, +sub: List<&2, Sub>, +fm: List<&2, Sub>,
                 self: U32) -> Ker:
  al_scan(al_table(), sub, fm, ar, self, Ker{ar, 0})

# `_is_local_store` -- __init__.py:247. PORTED. `x.op is Ops.STORE and
def ib_local.addr(m: Maybe<&2, Maybe<&2, S.Addr>>, bad: Bool) -> Bool:
  kn_alu_loadable.go(m, bad)

def ib_local(+tb: F.Table, +ar: O.Arena, +i: U32) -> Bool:
  Bool.and(kn_is(ar, i, O.OpsSTORE{}), ib_local.addr(F.fold.addr(ar, tb, i), False{}))

# `pm_implicit_barriers` -- __init__.py:266-269. TWO rules, and BOTH are WALLS, but
def ib_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsAFTER{}], Nil{}},      # :271  AFTER add_raw_barrier
   O.PMEntry{1, [O.OpsEND{}, O.OpsBACKEDGE{}], Nil{}}]   # :272  END|BACKEDGE add_war_barrier

# `pm_alloc_to_buf` -- __init__.py:406. ONE rule, and it is the WHOLE of the
def ab_new(+ar: O.Arena, +self: U32) -> Ker:
  ker_hit(O.UOp.new(ar, O.OpsBUFFER{}, O.Node.src(O.Arena.node(ar, self)), kn_arg(ar, self), kn_tag(ar, self)))

def ab_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsALLOC{}], Nil{}}]   # __init__.py:405  UPat(Ops.ALLOC, name="x")

def ab_try.go(ok: Bool, +ar: O.Arena, +self: U32) -> Ker:
  match ok:
    case True{} : ker_self(ab_new(ar, self), self)
    case False{}: Ker{ar, 0}

def pm_alloc_to_buf(+ar: O.Arena, +self: U32) -> Ker:
  ab_try.go(O.op_in([O.OpsALLOC{}], O.Node.op(O.Arena.node(ar, self))), ar, self)

# `line_rewrite` -- __init__.py:408-416. PORTED IN FULL, and it is the SECOND


def lw_install(ss: List<&2, Sub>, u: U32, now: U32) -> List<&2, Sub>:
  List.append(&2, Sub, [Sub{u, now}], ss)

def lw_map.go(ss: List<&2, U32>, +subs: List<&2, Sub>) -> List<&2, U32>:
  match ss:
    case Nil{}   : Nil{}
    case s <> t  : List.append(&2, U32, lw_map.go(t, subs), [lw_find(subs, s)])

def lw_map(+ss: List<&2, U32>, +subs: List<&2, Sub>) -> List<&2, U32>:
  lw_map.go(ss, subs)

def lw_nu(+subs: List<&2, Sub>, +ar: O.Arena, +u: U32) -> U32:
  O.Found.i(O.UOp.new(ar, kn_op(ar, u), lw_map(O.Node.src(O.Arena.node(ar, u)), subs), kn_arg(ar, u), kn_tag(ar, u)))

type Line is Data:
  Line{subs: List<&2, Sub>, out: List<&2, U32>}

def Line.subs(l: Line) -> List<&2, Sub>:
  match l:
    case Line{subs, out}: subs

def Line.out(l: Line) -> List<&2, U32>:
  match l:
    case Line{subs, out}: out

def lw_put(+who: U32, subs: List<&2, Sub>, u: U32, acc: List<&2, U32>) -> Line:
  Line{lw_install(subs, u, who), List.append(&2, U32, acc, [who])}

def lw_answer.of(fired: Maybe<&2, Ker>, nu: U32) -> U32:
  match fired:
    case Some{k}: Ker.at(k)
    case None{}  : nu

def lw_answer(+fired: Maybe<&2, Ker>, nu: U32) -> U32:
  lw_answer.of(fired, nu)

# `# TODO(p3) __init__.py:412  pm.rewrite(nu, ctx)` -- `ctx` is the RENDERER for
def lw_tail(rest: Line, +step: Line) -> Line:
  Line{Line.subs(step), Line.out(rest)}

def lw_step(+subs: List<&2, Sub>, +acc: List<&2, U32>, fired: Maybe<&2, Ker>, +ar: O.Arena, +u: U32) -> Line:
  lw_put(lw_answer(fired, lw_nu(subs, ar, u)), subs, u, acc)
def lw_go(lst: List<&2, U32>, +subs: List<&2, Sub>, +acc: List<&2, U32>, +ar: O.Arena, +fired: Maybe<&2, Ker>) -> Line:
  match lst:
    case Nil{}   : Line{subs, acc}
    case +u <> t : lw_go(t, Line.subs(lw_step(subs, acc, fired, ar, u)), Line.out(lw_step(subs, acc, fired, ar, u)), ar, fired)

# `# TODO(p3) __init__.py:394  replaced: dict[UOp, UOp]` -- a mutable dict becomes a
def line_rewrite(+lst: List<&2, U32>, +ar: O.Arena, fired: Maybe<&2, Ker>) -> Line:
  lw_go(lst, Nil{}, Nil{}, ar, fired)

# `to_program_config` -- __init__.py:509-510. ELEVEN ENV FLAGS, and this is the
def cfg_len() -> U32:
  12

def cfg_ctx_len() -> U32:
  14

# `pm_to_program` -- __init__.py:466-472. FIVE rules, ONE PER STAGE, and this is
def tp_ins(+first: U32, ar: O.Arena) -> Bool:
  Bool.or(U32.is_zero(first), kn_is(ar, first, O.OpsNATIVE{}))

def k_lins(+ar: O.Arena, self: U32) -> U32:
  kn_src(ar, self, 1)

def k_is_ins(+ar: O.Arena, self: U32) -> Bool:
  tp_ins(kn_src(ar, self, 1), ar)

def tp_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{1, [O.OpsPROGRAM{}], Nil{}},   # :467 PROGRAM(SINK)                    -> LINEAR
   O.PMEntry{2, [O.OpsPROGRAM{}], Nil{}},   # :468 PROGRAM(SINK, LINEAR)            -> estimates
   O.PMEntry{3, [O.OpsPROGRAM{}], Nil{}},   # :469 PROGRAM(_, LINEAR(NATIVE))       -> BINARY, UNREACHABLE
   O.PMEntry{4, [O.OpsPROGRAM{}], Nil{}},   # :470 PROGRAM(_, LINEAR)               -> SOURCE, also shadowed by 2
   O.PMEntry{5, [O.OpsPROGRAM{}], Nil{}}]   # :471 PROGRAM(_, LINEAR, SOURCE)       -> BINARY

def tp_stage.two() -> U32:
  2

def tp_stage.w3(three: Bool) -> U32:
  match three:
    case True{} : 5
    case False{}: 0

def tp_stage.w2(two: Bool, three: Bool) -> U32:
  match two:
    case True{} : tp_stage.two()
    case False{}: tp_stage.w3(three)

def tp_stage.w1(one: Bool, two: Bool, three: Bool) -> U32:
  match one:
    case True{} : 1
    case False{}: tp_stage.w2(two, three)

def tp_stage(+ar: O.Arena, +self: U32) -> U32:
  tp_stage.w1(Nat.is_eq(U32.to_nat(kn_nsrc(ar, self)), 1n),
              Nat.is_eq(U32.to_nat(kn_nsrc(ar, self)), 2n),
              Nat.is_eq(U32.to_nat(kn_nsrc(ar, self)), 3n))




type K is Data:
  K{fx: F.Folded, ix: List<&2, U32>}

def K.fx(k: K) -> F.Folded:
  match k:
    case K{fx, ix}: fx

def K.ix(k: K) -> List<&2, U32>:
  match k:
    case K{fx, ix}: ix

def K.at.go(ix: List<&2, U32>, n: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, ix, n), 0)

def K.at(k: K, n: Nat) -> U32:
  K.at.go(K.ix(k), n)

def pa1(slot: U32) -> O.ParamArg:
  O.ParamArg{slot, S.int32(), None{}, None{}, S.AGlobal{}, None{}, False{}, None{},
             None{}, False{}, None{}, None{}}

def kn_fixture() -> K:
  +c0 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
  +c1 = O.UOp.new(O.Found.ar(c0), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +c4 = O.UOp.new(O.Found.ar(c1), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +sp = O.UOp.new(O.Found.ar(c4), O.OpsSPECIAL{}, [O.Found.i(c4)], O.AStr{"0"}, O.TNone{})
  +b7 = O.UOp.new(O.Found.ar(sp), O.OpsBUFFER{}, [O.Found.i(sp)], O.AParam{pa1(7)}, O.TNone{})
  +b3 = O.UOp.new(O.Found.ar(b7), O.OpsBUFFER{}, [O.Found.i(sp)], O.AParam{pa1(3)}, O.TNone{})
  +prm = O.UOp.new(O.Found.ar(b3), O.OpsPARAM{}, [O.Found.i(sp)], O.AParam{pa1(u32_none())}, O.TNone{})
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
  K{F.folded(O.Found.ar(pr4)),
    [0,
     O.Found.i(c0), O.Found.i(c1), O.Found.i(c4), O.Found.i(sp), O.Found.i(b7), O.Found.i(b3),
     O.Found.i(prm), O.Found.i(ru), O.Found.i(rl), O.Found.i(sq1), O.Found.i(st1),
     O.Found.i(al1), O.Found.i(rd1), O.Found.i(sk1), O.Found.i(pr1), O.Found.i(pr2),
     O.Found.i(ins0), O.Found.i(pr3), O.Found.i(pr4)]}

def KN.param.arg(a: O.Arg) -> O.ParamArg:
  match a:
    case O.AParam{pa}: pa
    case _: O.ParamArg{u32_none(), S.int32(), None{}, None{}, S.AGlobal{}, None{},
                        False{}, None{}, None{}, False{}, None{}, None{}}

def KN.param(+np: NP) -> O.ParamArg:
  KN.param.arg(O.Node.arg(O.Arena.node(Ker.ar(NP.k(np)), Ker.at(NP.k(np)))))

def k_of(+kx: K, n: Nat) -> Ker:
  pm_alloc_to_buf(F.Folded.ar(K.fx(kx)), K.at(kx, n))

def k_al(+kx: K, n: Nat) -> Ker:
  pm_add_loads(K.fx(kx), F.Folded.ar(K.fx(kx)), Nil{}, Nil{}, K.at(kx, n))

def k_np_of(+kx: K, n: Nat, c: U32) -> NP:
  pm_number_params(c, F.Folded.ar(K.fx(kx)), K.at(kx, n))

def k_stage(+kx: K, n: Nat) -> U32:
  tp_stage(F.Folded.ar(K.fx(kx)), K.at(kx, n))

def k_op(nm: String, +kx: K, n: Nat) -> String:
  O.Ops.name.of(kn_op(F.Folded.ar(K.fx(kx)), K.at(kx, n)))


def k_np_len() -> U32:
  n_of(np_table())

def k_cfa_len() -> U32:
  n_of(cfa_table())

def k_al_len() -> U32:
  n_of(al_table())

def k_ib_len() -> U32:
  n_of(ib_table())

def k_ab_len() -> U32:
  n_of(ab_table())

def k_tp_len() -> U32:
  n_of(tp_table())

def k_np_fresh() -> U32:
  +kx = kn_fixture()
  k2u(kn_slot_missing(F.Folded.ar(K.fx(kx)), K.at(kx, 7n)))

def k_np_slot() -> U32:
  +kx = kn_fixture()
  O.ParamArg.slot(KN.param(k_np_of(kx, 7n, 3)))

def k_np_next() -> U32:
  +kx = kn_fixture()
  NP.n(k_np_of(kx, 7n, 3))

def k_np_set() -> U32:
  +kx = kn_fixture()
  k2u(U32.is_zero(Ker.at(NP.k(k_np_of(kx, 6n, 3)))))

def k_np_twice() -> U32:
  +kx = kn_fixture()
  k2u(U32.is_eq(O.ParamArg.slot(KN.param(k_np_of(kx, 7n, 3))),
                O.ParamArg.slot(KN.param(k_np_of(kx, 7n, 3)))))

def k_rm() -> U32:
  +kx = kn_fixture()
  kn_range_map_n(F.Folded.t(K.fx(kx)), F.Folded.ar(K.fx(kx)))

def k_rm_unroll() -> U32:
  +kx = kn_fixture()
  k2u(kn_is_expand0(F.Folded.t(K.fx(kx)), F.Folded.ar(K.fx(kx)), K.at(kx, 8n)))

def k_rm_loop() -> U32:
  +kx = kn_fixture()
  k2u(kn_is_expand0(F.Folded.t(K.fx(kx)), F.Folded.ar(K.fx(kx)), K.at(kx, 9n)))

def k_bitcast() -> U32:
  +kx = kn_fixture()
  k2u(kn_is_bitcast(F.Folded.ar(K.fx(kx)), K.at(kx, 10n)))

def k_alu_sqrt() -> U32:
  k2u(kn_alu_is(O.OpsSQRT{}))

def k_alu_sin() -> U32:
  k2u(kn_alu_is(O.OpsSIN{}))

def k_alu_add() -> U32:
  k2u(kn_alu_is(O.OpsADD{}))

def k_alu_recip() -> U32:
  k2u(kn_alu_is(O.OpsRECIP{}))

def k_al_store_nsrc() -> U32:
  +kx = kn_fixture()
  kn_nsrc(Ker.ar(k_al(kx, 11n)), Ker.at(k_al(kx, 11n)))

def k_al_sqrt() -> U32:
  k2u(U32.is_zero(Ker.at(k_al(kn_fixture(), 10n))))

def k_ab() -> String:
  +kx = kn_fixture()
  O.Ops.name.of(kn_op(Ker.ar(k_of(kx, 12n)), Ker.at(k_of(kx, 12n))))

def k_ab_nsrc() -> U32:
  +kx = kn_fixture()
  kn_nsrc(Ker.ar(k_of(kx, 12n)), Ker.at(k_of(kx, 12n)))

def k_ab_grow() -> U32:
  +kx = kn_fixture()
  U32.sub(O.Arena.n(Ker.ar(k_of(kx, 12n))), O.Arena.n(F.Folded.ar(K.fx(kx))))

def k_ab_miss() -> U32:
  +kx = kn_fixture()
  k2u(U32.is_zero(Ker.at(k_of(kx, 6n))))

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
  cfg_len()

def k_cfg_ctx() -> U32:
  cfg_ctx_len()

def k_lw_miss_nsrc() -> U32:
  +kx = kn_fixture()
  U32.from_nat(List.length(&2, U32, lw_map(O.Node.src(O.Arena.node(F.Folded.ar(K.fx(kx)), K.at(kx, 11n))), Nil{})))

def k_lw_find() -> U32:
  +kx = kn_fixture()
  k2u(U32.is_eq(lw_find(Nil{}, K.at(kx, 10n)), K.at(kx, 10n)))

def k_lw_hit() -> U32:
  +kx = kn_fixture()
  +s1 = lw_install(Nil{}, K.at(kx, 10n), K.at(kx, 11n))
  k2u(U32.is_eq(lw_find(s1, K.at(kx, 10n)), K.at(kx, 11n)))

def lw_at(xs: List<&2, U32>, n: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, xs, n), 0)

def k_lw_sub_1() -> U32:
  +kx = kn_fixture()
  lw_at(lw_map(O.Node.src(O.Arena.node(F.Folded.ar(K.fx(kx)), K.at(kx, 11n))),
               lw_install(Nil{}, K.at(kx, 10n), K.at(kx, 11n))), 1n)

def k_lw_sub_0() -> U32:
  +kx = kn_fixture()
  lw_at(lw_map(O.Node.src(O.Arena.node(F.Folded.ar(K.fx(kx)), K.at(kx, 11n))),
               lw_install(Nil{}, K.at(kx, 10n), K.at(kx, 11n))), 0n)


# ---- `pm_reduce_local`'s `lower_reduce` (codegen/__init__.py:183-195) -------------

type LRep is Data:
  LRep{old: U32, new: U32}

def lrp(eq: Bool, n: U32, alt: U32) -> U32:
  match eq:
    case True{} : n
    case False{}: alt

def lr_get(+rs: List<&2, LRep>, +k: U32) -> U32:
  match rs:
    case Nil{}: k
    case LRep{old, new} <> t: lrp(U32.is_eq(old, k), new, lr_get(t, k))

def lr_srcs.go(ss: List<&2, U32>, +rep: List<&2, LRep>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}: acc
    case s <> t: lr_srcs.go(t, rep, List.append(&2, U32, acc, [lr_get(rep, s)]))

# identity_element -- ops.py:57: `dt.const({ADD: 0, MUL: 1, MAX: dt.min}[op])`.
def lr_ident.max(isf: Bool, m: Maybe<&2, U32>, +ar: O.Arena) -> Maybe<&2, O.Found>:
  match isf:
    case True{}: Some{O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CFloat{B.F32.from_bits(4286578688)}}, O.TNone{})}
    case False{}:
      match m:
        case Some{bits}: Some{O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(bits)}}, O.TNone{})}
        case None{}: None{}

def lr_ident.mx(+dt: S.Dt, +ar: O.Arena) -> Maybe<&2, O.Found>:
  lr_ident.max(S.Cls.is_float(S.Dt.cls(dt)), S.Dt.min(dt), ar)

def lr_ident.of(op: O.Op, +ar: O.Arena, +dt: S.Dt) -> Maybe<&2, O.Found>:
  match op:
    case O.OpsADD{}: Some{O.UOp.cconst(ar, O.CInt{H.i64_of_i32(0)}, S.int32())}
    case O.OpsMUL{}: Some{O.UOp.cconst(ar, O.CInt{H.i64_of_i32(1)}, S.int32())}
    case O.OpsMAX{}: lr_ident.mx(dt, ar)
    case _: None{}

def lr_ident(op: O.Op, +ar: O.Arena, +dt: S.Dt) -> Maybe<&2, O.Found>: lr_ident.of(op, ar, dt)

def lr_dt.in(m: Maybe<&2, S.Dt>) -> S.Dt:
  match m:
    case Some{d}: d
    case None{} : S.void()

def lr_dt(+ar: O.Arena, +u: U32) -> S.Dt:
  lr_dt.in(F.fold.dt(ar, F.UOp.fold(ar), u))

# `x for x in inp.ranges`, and `[x for x in ys if x not in keep]`.
def lr_rngrs(+ar: O.Arena, +inp: U32) -> List<&2, U32>:
  +g = F.ranged(ar)
  F.Rng.rs(F.rng_of(F.Ranged.ar(g), F.Ranged.rt(g), inp))

def lr_find.go(+xs: List<&2, U32>, +y: U32, hit: Bool) -> Bool:
  match xs:
    case Nil{}: hit
    case x <> t: lr_find.go(t, y, Bool.or(hit, U32.is_eq(x, y)))

def lr_keep.m(hit: Bool, y: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match hit:
    case True{} : acc
    case False{}: List.append(&2, U32, acc, [y])

def lr_drop.go(+ys: List<&2, U32>, +keep: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ys:
    case Nil{}: acc
    case y <> t: lr_drop.go(t, keep, lr_keep.m(lr_find.go(keep, y, False{}), y, acc))

def lr_drop(+ys: List<&2, U32>, +keep: List<&2, U32>) -> List<&2, U32>:
  lr_drop.go(ys, keep, Nil{})

def lr_pa(slot: U32, dt: S.Dt) -> O.ParamArg:
  O.ParamArg{slot, dt, None{}, None{}, S.AReg{}, None{}, False{}, None{}, None{}, False{}, None{}, None{}}

# `alloc_like(r, slot, REG)` for a SCALAR output (see the subsets above).
def lr_alloc(ar: O.Arena, slot: U32, dt: S.Dt) -> O.Found:
  O.UOp.new.param(ar, O.OpsALLOC{}, Some{1}, O.AParam{lr_pa(slot, dt)}, O.TNone{})

def lr_acc(rop: O.Op, +inp: U32, +rs: List<&2, U32>, idc: O.Found, +ar: O.Arena, +self: U32) -> Maybe<&2, O.Found>:
  +a0 = lr_alloc(ar, O.Arena.n(ar), lr_dt(ar, self))
  +a = O.Found.ar(a0)
  +acc = O.Found.i(a0)
  +ir = lr_drop(lr_rngrs(a, inp), rs)
  +i1 = O.UOp.after(a, acc, ir)
  +s1 = O.UOp.store(O.Found.ar(i1), O.Found.i(i1), O.Found.i(idc), None{})
  +i2 = O.UOp.after(O.Found.ar(s1), acc, List.concat(&2, U32, [[O.Found.i(s1)], rs]))
  +n1 = O.UOp.new(O.Found.ar(i2), rop, [O.Found.i(i2), inp], O.ANone{}, O.TNone{})
  +s2 = O.UOp.store(O.Found.ar(n1), O.Found.i(i2), O.Found.i(n1), None{})
  +e2 = O.UOp.end(O.Found.ar(s2), O.Found.i(s2), rs)
  Some{O.UOp.after(O.Found.ar(e2), acc, [O.Found.i(e2)])}

def lr_go(idm: Maybe<&2, O.Found>, rop: O.Op, +inp: U32, +rs: List<&2, U32>, +ar: O.Arena, +self: U32) -> Maybe<&2, O.Found>:
  match idm:
    case None{}   : None{}
    case Some{+idc}: lr_acc(rop, inp, rs, idc, O.Found.ar(idc), self)

def LR_MAX() -> U32: 32

def lr_extent.alt(m: Maybe<&2, U32>, +ar: O.Arena, +n: U32) -> Maybe<&2, U32>:
  match m:
    case Some{v}: Some{v}
    case None{} : O.ParamArg.size.const(O.Node.arg(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, n)), U32.to_nat(0)), 0))))

def lr_extent(+ar: O.Arena, +r: U32) -> Maybe<&2, U32>:
  +n = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, r)), U32.to_nat(0)), 0)
  lr_extent.alt(O.ParamArg.size.const(O.Node.arg(O.Arena.node(ar, n))), ar, n)

def lr_pickb(b: Bool, a: U32, c: U32) -> U32:
  match b:
    case True{} : a
    case False{}: c

def lr_sub.go(+ns: List<&2, U32>, +ar: O.Arena, +rg: U32, +val: U32, +rep: List<&2, LRep>) -> (O.Arena & List<&2, LRep>):
  match ns:
    case Nil{}: (ar, rep)
    case n <> t:
      +srcs = lr_srcs.go(O.Node.src(O.Arena.node(ar, n)), rep, Nil{})
      +f = O.UOp.new(ar, O.Node.op(O.Arena.node(ar, n)), srcs, O.Node.arg(O.Arena.node(ar, n)), O.Node.tag(O.Arena.node(ar, n)))
      lr_sub.go(t, O.Found.ar(f), rg, val, LRep{n, lr_pickb(U32.is_eq(n, rg), val, O.Found.i(f))} <> rep)

def lr_one.fin(p: (O.Arena & List<&2, LRep>), +inp: U32) -> Maybe<&2, O.Found>:
  (ar, rep) = p
  Some{O.Found{ar, lr_get(rep, inp)}}

def lr_one(+ar: O.Arena, i0: U32, +inp: U32, +rg: U32) -> Maybe<&2, O.Found>:
  +c = O.UOp.cconst(ar, O.CInt{H.i64_of_i32(i0)}, S.int32())
  +a0 = O.Found.ar(c)
  lr_one.fin(lr_sub.go(O.UOp.toposort(O.Arena.budget(a0), a0, inp), a0, rg, O.Found.i(c), Nil{}), inp)

def lr_ur.put(acc: Maybe<&2, O.Found>, +a: O.Arena, rop: O.Op, u: U32) -> Maybe<&2, O.Found>:
  match acc:
    case None{} : Some{O.Found{a, u}}
    case Some{f}: Some{O.UOp.new(a, rop, [O.Found.i(f), u], O.ANone{}, O.TNone{})}

def lr_ur.fold(a: O.Arena, mi: Maybe<&2, U32>, rop: O.Op, acc: Maybe<&2, O.Found>) -> Maybe<&2, O.Found>:
  match mi:
    case None{} : acc
    case Some{u}: lr_ur.put(acc, a, rop, u)

def lr_ur.step(m: Maybe<&2, O.Found>, rop: O.Op, acc: Maybe<&2, O.Found>) -> Maybe<&2, O.Found>:
  match m:
    case None{} : acc
    case Some{+f}: lr_ur.put(acc, O.Found.ar(f), rop, O.Found.i(f))

# `go` is a PARAMETER: a helper that computed it would have to call back into this loop.
def lr_g_of(m: Maybe<&2, O.Found>, ar: O.Arena) -> O.Found:
  match m:
    case Some{f}: f
    case None{} : O.Found{ar, 0}

def lr_ur.copies(fuel: Nat, go: Bool, +i: U32, +n: U32, +ar: O.Arena, +rop: O.Op, +inp: U32, +rg: U32, acc: Maybe<&2, O.Found>) -> Maybe<&2, O.Found>:
  match fuel:
    case 0n: acc
    case 1n+p:
      match go:
        case False{}: acc
        case True{}:
          +next = lr_ur.step(lr_one(ar, i, inp, rg), rop, acc)
          +i1 = U32.add(i, 1)
          lr_ur.copies(p, U32.is_lt(i1, n), i1, n, O.Found.ar(lr_g_of(next, ar)), rop, inp, rg, next)

def lr_small.cap(too: Bool, n: U32) -> Maybe<&2, U32>:
  match too:
    case True{} : None{}
    case False{}: Some{n}

def lr_small.n(m: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match m:
    case Some{+n}: lr_small.cap(U32.is_gt(n, LR_MAX()), n)
    case None{} : None{}

def lr_small.rs(rs: List<&2, U32>, +ar: O.Arena) -> Maybe<&2, U32>:
  match rs:
    case e <> Nil{}: lr_small.n(lr_extent(ar, e))
    case _: None{}

def lr_small(+ar: O.Arena, +self: U32) -> Maybe<&2, U32>:
  lr_small.rs(O.Arena.src_from(ar, self, 1), ar)

def lr_pick.go(m: Maybe<&2, U32>, +rop: O.Op, +ar: O.Arena, +self: U32) -> Maybe<&2, O.Found>:
  match m:
    case Some{+k}: lr_ur.copies(Nat.add(U32.to_nat(k), 4n), U32.is_lt(0, k), 0, k, ar, rop, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0), None{})
    case None{} : lr_go(lr_ident(rop, ar, lr_dt(ar, self)), rop, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), O.Arena.src_from(ar, self, 1), ar, self)

def lr_pick(rop: O.Op, +ar: O.Arena, +self: U32) -> Maybe<&2, O.Found>:
  lr_pick.go(lr_small(ar, self), rop, ar, self)

def lower_reduce.of(arg: O.Arg, +ar: O.Arena, +self: U32) -> Maybe<&2, O.Found>:
  match arg:
    case O.AReduce{+rop, num_axes}:
      match num_axes:
        case 0: lr_pick(rop, ar, self)
        case _: None{}
    case _: None{}

def lower_reduce(+ar: O.Arena, +self: U32) -> Maybe<&2, O.Found>:
  lower_reduce.of(O.Node.arg(O.Arena.node(ar, self)), ar, self)

def lr_norm(same: Bool, f: O.Found) -> Maybe<&2, O.Found>:
  match same:
    case True{} : None{}
    case False{}: Some{f}

def lr_g(m: Maybe<&2, O.Found>, f: O.Found) -> O.Found:
  match m:
    case Some{x}: x
    case None{} : f

def lr_once.of(m: Maybe<&2, O.Found>, +u: U32) -> Maybe<&2, O.Found>:
  match m:
    case None{} : None{}
    case Some{+f}: lr_norm(U32.is_eq(O.Found.i(f), u), f)

def lr_once(+ar: O.Arena, +u: U32) -> Maybe<&2, O.Found>:
  lr_once.of(lower_reduce(ar, u), u)

def lr_sweep.go(+ns: List<&2, U32>, +ar: O.Arena, +root: U32, +rep: List<&2, LRep>) -> O.Found:
  match ns:
    case Nil{}: O.Found{ar, lr_get(rep, root)}
    case n <> t:
      +srcs = lr_srcs.go(O.Node.src(O.Arena.node(ar, n)), rep, Nil{})
      +f = O.UOp.new(ar, O.Node.op(O.Arena.node(ar, n)), srcs, O.Node.arg(O.Arena.node(ar, n)), O.Node.tag(O.Arena.node(ar, n)))
      +m = lr_once(O.Found.ar(f), O.Found.i(f))
      +g = lr_g(m, f)
      lr_sweep.go(t, O.Found.ar(g), root, LRep{n, O.Found.i(g)} <> rep)

def lower_reduce_all(+ar: O.Arena, +root: U32) -> O.Found:
  lr_sweep.go(O.toposort(O.Arena.budget(ar), ar, O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{root, False{}}]), False{}}), ar, root, Nil{})

# renderer (`__init__.py:405`) and `cstyle` has no ALLOC rule. Same sweep shape as
def ab_pick.zero(zero: Bool, ar: O.Arena, i: U32, f: O.Found) -> O.Found:
  match zero:
    case True{} : f
    case False{}: O.Found{ar, i}

def ab_pick(k: Ker, f: O.Found) -> O.Found:
  match k:
    case Ker{ar, +at}: ab_pick.zero(U32.is_eq(at, 0), ar, at, f)

def ab_sweep.go(+ns: List<&2, U32>, +ar: O.Arena, +root: U32, +rep: List<&2, LRep>) -> O.Found:
  match ns:
    case Nil{}: O.Found{ar, lr_get(rep, root)}
    case n <> t:
      +srcs = lr_srcs.go(O.Node.src(O.Arena.node(ar, n)), rep, Nil{})
      +f = O.UOp.new(ar, O.Node.op(O.Arena.node(ar, n)), srcs, O.Node.arg(O.Arena.node(ar, n)), O.Node.tag(O.Arena.node(ar, n)))
      +k = pm_alloc_to_buf(O.Found.ar(f), O.Found.i(f))
      +g = ab_pick(k, f)
      ab_sweep.go(t, O.Found.ar(g), root, LRep{n, O.Found.i(g)} <> rep)

def alloc_to_buf_all(+ar: O.Arena, +root: U32) -> O.Found:
  ab_sweep.go(O.toposort(O.Arena.budget(ar), ar, O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{root, False{}}]), False{}}), ar, root, Nil{})
