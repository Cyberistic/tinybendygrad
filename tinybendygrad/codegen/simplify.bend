

# (simplify.py:81-85 symbol=reduce_unparented) and `reduce_unparented` (simplify.py:87-101). `ru_range` is

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./rewriter.bend as RW

# gpudims.py:91-100, inventoried as one def). Of the 35: 9 are wholly PORTED, 18

def fr_off.of(e: Bool, s: Bool, l: Bool, call: Bool) -> U32:
  RW.b2u_nat(Bool.or(Bool.or(e, s), Bool.or(l, call)))

def fr_off(+ar: O.Arena, +i: U32) -> U32:
  fr_off.of(RW.rw_is(ar, i, O.OpsEND{}), RW.rw_is(ar, i, O.OpsSTAGE{}),
            RW.rw_is(ar, i, O.OpsREDUCE{}), RW.rw_is(ar, i, O.OpsCALL{}))

# `dedup(x)` -- tinygrad/helpers.py:23, `list(dict.fromkeys(x))`, so it RETAINS

def dd.mem.go(ys: List<&2, U32>, +x: U32) -> Bool:
  match ys:
    case Nil{}  : False{}
    case y <> t : Bool.or(U32.is_eq(y, x), dd.mem.go(t, x))

def dd_put.of(dup: Bool, x: U32, ys: List<&2, U32>) -> List<&2, U32>:
  match dup:
    case True{} : ys
    case False{}: List.append(&2, U32, ys, [x])

def dd_put(+ys: List<&2, U32>, +x: U32) -> List<&2, U32>:
  dd_put.of(dd.mem.go(ys, x), x, ys)

def maybe2.of(m: Maybe<&2, List<&2, U32>>, +acc: List<&2, U32>) -> List<&2, U32>:
  match m:
    case Some{xs}: xs
    case None{}   : Nil{}

def maybe2(m: Maybe<&2, List<&2, U32>>, acc: List<&2, U32>) -> List<&2, U32>:
  maybe2.of(m, acc)

def fr_one.of(m: Maybe<&2, List<&2, U32>>, +s: U32) -> Maybe<&2, List<&2, U32>>:
  match m:
    case Some{xs}: Some{dd_put(xs, s)}
    case None{}   : None{}

def fr_one(+m: Maybe<&2, List<&2, U32>>, +s: U32) -> Maybe<&2, List<&2, U32>>:
  fr_one.of(m, s)

def fr_range.go(ss: List<&2, U32>, acc: List<&2, U32>, +ar: O.Arena) -> Maybe<&2, List<&2, U32>>:
  match ss:
    case Nil{}   : Some{acc}
    case +s <> t : fr_range.go(t, maybe2(fr_one(RW.rw_ranges(ar, s), s), acc), ar)

def fr_ranges.go(xs: List<&2, U32>) -> Maybe<&2, List<&2, U32>>:
  match xs:
    case Nil{}   : None{}
    case _ <> _  : Some{xs}

def fr_ranges(rngs: List<&2, U32>, +ar: O.Arena) -> Maybe<&2, List<&2, U32>>:
  fr_ranges.go(maybe2(fr_range.go(rngs, Nil{}, ar), Nil{}))

# `r.replace(src=r.src[:off]+tuple(...))` -- ops.py:252. `arg` and `tag` are

def fr_new(+ar: O.Arena, +self: U32, src: List<&2, U32>) -> RW.Rew:
  RW.rew_hit(O.UOp.new(ar, RW.rw_op(ar, self), src, RW.rw_arg(ar, self), RW.rw_tag(ar, self)))

def fr_head.of(zero: Bool, ar: O.Arena, self: U32) -> List<&2, U32>:
  match zero:
    case True{} : Nil{}
    case False{}: [RW.rw_src0(ar, self)]

def fr_head(+ar: O.Arena, +self: U32) -> List<&2, U32>:
  fr_head.of(U32.is_zero(fr_off(ar, self)), ar, self)

def fr_src(+ar: O.Arena, +self: U32, xs: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, fr_head(ar, self), xs)

# `flatten_range` -- simplify.py:8-12. Ported in full. `if not len(rngs): return

def fr_rule.of(ok: Bool, +ar: O.Arena, +self: U32, xs: List<&2, U32>) -> RW.Rew:
  match ok:
    case True{} : fr_new(ar, self, fr_src(ar, self, xs))
    case False{}: RW.Rew{ar, 0}

def fr_nonempty.of(xs: Maybe<&2, List<&2, U32>>, zero: Bool) -> Bool:
  match xs zero:
    case Some{ys} False{}: True{}
    case _ _              : False{}

def fr_rule(+xs: Maybe<&2, List<&2, U32>>, +ar: O.Arena, +self: U32) -> RW.Rew:
  fr_rule.of(Bool.and(RW.rw_nsrc_ge(ar, self, 1), fr_nonempty.of(xs, RW.rw_nat_zero(maybe2(xs, Nil{})))),
             ar, self, maybe2(xs, Nil{}))

# --- flatten_range, simplify.py:14-16: ONE rule, `{REDUCE, END}` -------------

def fr_0(+ar: O.Arena, +self: U32) -> RW.Rew:
  fr_rule(fr_ranges(RW.rw_src_from(ar, self, fr_off(ar, self)), ar), ar, self)

def fr_early.go(+have: List<&2, O.Op>, rej: List<&2, O.Op>) -> Bool:
  match rej:
    case Nil{}  : True{}
    case o <> t : Bool.and(O.op_in(have, o), fr_early.go(have, t))

def fr_early(ar: O.Arena, self: U32, rej: List<&2, O.Op>) -> Bool:
  fr_early.go(O.pm_ler(ar, self), rej)

def fr_dispatch(tag: U32, +ar: O.Arena, +self: U32) -> RW.Rew:
  match tag:
    case 0: fr_0(ar, self)
    case _: RW.Rew{ar, 0}

def fr_try.go(ok: Bool, +ar: O.Arena, +self: U32, +e: O.PMEntry) -> RW.Rew:
  match ok:
    case True{} : RW.rew_self(fr_dispatch(O.PMEntry.tag(e), ar, self), self)
    case False{}: RW.Rew{ar, 0}

def fr_try(+ar: O.Arena, +self: U32, +e: O.PMEntry) -> RW.Rew:
  fr_try.go(Bool.and(O.op_in(O.PMEntry.ops(e), O.Node.op(O.Arena.node(ar, self))),
                     fr_early(ar, self, O.PMEntry.rej(e))), ar, self, e)

def fr_scan(rs: List<&2, O.PMEntry>, +ar: O.Arena, +self: U32, +h: RW.Rew) -> RW.Rew:
  match rs:
    case Nil{}: h
    case e <> t: fr_scan(t, ar, self, RW.rew_next(h, fr_try(ar, self, e)))

# THE BIG PORT: `reduce_unparented` -- simplify.py:87-101.

def ru_add(rop: O.Op) -> Bool:
  O.eq_op(rop, O.OpsADD{})

def ru_mul(rop: O.Op) -> Bool:
  O.eq_op(rop, O.OpsMUL{})

def ru_all_ranges.go(ss: List<&2, U32>, +ar: O.Arena) -> Bool:
  match ss:
    case Nil{}  : True{}
    case s <> t : Bool.and(RW.rw_is(ar, s, O.OpsRANGE{}), ru_all_ranges.go(t, ar))

def ru_parented.of(hit: Bool) -> Bool:
  match hit:
    case True{} : True{}
    case False{}: False{}

def ru_parented.go(ys: List<&2, U32>, +x: U32) -> Bool:
  ru_parented.of(dd.mem.go(ys, x))

def ru_parented(+x: U32, m: Maybe<&2, List<&2, U32>>) -> Bool:
  match m:
    case Some{ys}: ru_parented.go(ys, x)
    case None{}   : False{}

def ru_part.yes(b: Bool, s: U32, ys: List<&2, U32>) -> List<&2, U32>:
  match b:
    case True{} : List.append(&2, U32, ys, [s])
    case False{}: ys

def ru_part.no(b: Bool, s: U32, ns: List<&2, U32>) -> List<&2, U32>:
  match b:
    case True{} : ns
    case False{}: List.append(&2, U32, ns, [s])

def ru_parts.go(ss: List<&2, U32>, +m: Maybe<&2, List<&2, U32>>, ys: List<&2, U32>, ns: List<&2, U32>) -> Parts:
  match ss:
    case Nil{}  : Parts{ys, ns}
    case +s <> t: ru_parts.go(t, m, ru_part.yes(ru_parented(s, m), s, ys), ru_part.no(ru_parented(s, m), s, ns))

# `partition(red.src[1:], f)` -- tinygrad/helpers.py:90, into two lists. `Maybe` cannot be
type Parts is Data:
  Parts{yes: List<&2, U32>, no: List<&2, U32>}

# else red.src[0]` -- simplify.py:86. `parented` here is "the parented list is

def ru_scale.of(add: Bool, mul: Bool, +r: RW.Rew, bnd: U32, +ar: O.Arena) -> RW.Rew:
  match add mul:
    case True{} False{}: RW.rew_hit(O.UOp.new(ar, O.OpsMUL{}, [RW.Rew.at(r), bnd], O.ANone{}, O.TNone{}))
    case False{} True{} : RW.rew_hit(O.UOp.new(ar, O.OpsPOW{}, [RW.Rew.at(r), bnd], O.ANone{}, O.TNone{}))
    case _ _            : r

def ru_scale.go(+rop: O.Op, ss: List<&2, U32>, +r: RW.Rew, +ar: O.Arena) -> RW.Rew:
  match ss:
    case Nil{}  : r
    case s <> t : ru_scale.go(rop, t, ru_scale.of(ru_add(rop), ru_mul(rop), r, RW.rw_src0(ar, s), ar), ar)

# `pm_reduce_collapse`'s OWN seven, in Python's order (simplify.py:109-125). The

def psize(n: Maybe<&2, U32>) -> O.ParamArg:
  O.ParamArg{0, S.int32(), None{}, None{}, S.AGlobal{}, None{}, False{}, None{},
             None{}, False{}, None{}, None{}}

# `UOp(Ops.REDUCE, src=(x,)+rngs, arg=(rop, len(rngs)))` -- ops.py:657.

def red(ar: O.Arena, x: U32, rngs: List<&2, U32>, rop: O.Op, na: U32) -> O.Found:
  O.UOp.new(ar, O.OpsREDUCE{}, List.append(&2, U32, [x], rngs), O.AReduce{rop, na}, O.TNone{})

def g() -> RW.G:
  +c0 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
  +c1 = O.UOp.new(O.Found.ar(c0), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +c2 = O.UOp.new(O.Found.ar(c1), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(2)}}, O.TNone{})
  +c4 = O.UOp.new(O.Found.ar(c2), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +sp = O.UOp.new(O.Found.ar(c4), O.OpsSPECIAL{}, [O.Found.i(c4)], O.AStr{"0"}, O.TNone{})
  +buf = O.UOp.new.param(O.Found.ar(sp), O.OpsBUFFER{}, Some{4}, O.AParam{psize(Some{4})}, O.TNone{})
  +r0 = O.UOp.new.shp(O.Found.ar(buf), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[0], O.AXIS_LOOP{}}, O.TNone{}, 0)
  +r1 = O.UOp.new.shp(O.Found.ar(r0), O.OpsRANGE{}, [O.Found.i(c2)], O.ARange{[1], O.AXIS_LOOP{}}, O.TNone{}, 0)
  +r2 = O.UOp.new.shp(O.Found.ar(r1), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[2], O.AXIS_LOOP{}}, O.TNone{}, 0)
  +rd1 = red(O.Found.ar(r2), O.Found.i(c0), [O.Found.i(r0)], O.OpsADD{}, 1)
  +rd2 = red(O.Found.ar(rd1), O.Found.i(c1), [O.Found.i(r0), O.Found.i(r1)], O.OpsADD{}, 2)
  +en1 = O.UOp.new(O.Found.ar(rd2), O.OpsEND{}, [O.Found.i(rd1), O.Found.i(r0)], O.ANone{}, O.TNone{})
  +p1 = O.UOp.new.shp(O.Found.ar(en1), O.OpsRANGE{}, [O.Found.i(c0)], O.ARange{[3], O.AXIS_LOOP{}}, O.TNone{}, 0)
  +r3 = O.UOp.new.shp(O.Found.ar(p1), O.OpsRANGE{}, [O.Found.i(c1)], O.ARange{[4], O.AXIS_LOOP{}}, O.TNone{}, 0)
  +mx1 = O.UOp.new(O.Found.ar(r3), O.OpsMAX{}, [O.Found.i(c1), O.Found.i(c2)], O.ANone{}, O.TNone{})
  +rd3 = red(O.Found.ar(mx1), O.Found.i(mx1), [O.Found.i(r0), O.Found.i(r1), O.Found.i(r2)], O.OpsMAX{}, 3)
  +rd4 = red(O.Found.ar(rd3), O.Found.i(c1), [O.Found.i(r0)], O.OpsADD{}, 1)
  +cal = O.UOp.new(O.Found.ar(rd4), O.OpsCALL{}, [O.Found.i(sp)], O.ANone{}, O.TNone{})
  +lin = O.UOp.new(O.Found.ar(cal), O.OpsLINEAR{}, [O.Found.i(rd4)], O.ANone{}, O.TNone{})
  +en2 = O.UOp.new(O.Found.ar(lin), O.OpsEND{}, [O.Found.i(sp), O.Found.i(r0), O.Found.i(r0)], O.ANone{}, O.TNone{})
  RW.G{F.folded(O.Found.ar(en2)),
    [0,
     O.Found.i(c0), O.Found.i(c1), O.Found.i(c2), O.Found.i(c4), O.Found.i(sp), O.Found.i(buf),
     O.Found.i(r0), O.Found.i(r1), O.Found.i(r2),
     O.Found.i(rd1), O.Found.i(rd2), O.Found.i(en1),
     O.Found.i(p1), O.Found.i(r3), O.Found.i(mx1), O.Found.i(rd3), O.Found.i(rd4),
     O.Found.i(cal), O.Found.i(lin), O.Found.i(en2)]}

# `t_fr_len` -- `len(flatten_range.patterns)`, simplify.py:15.
