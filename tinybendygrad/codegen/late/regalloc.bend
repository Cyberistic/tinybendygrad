
# `Register`, and `tinygrad/renderer/isa/__init__.py:9-16` is a frozen
import Base
import ./../../helpers.bend as H
import ./../../uop/ops.bend as O
import ./../kernel.bend as KER
import ./linearizer.bend as LT

def ra_is_pseudo2(+op: O.Op) -> Bool:
  Bool.or(Bool.or(LT.lt_op_is(op, O.OpsCONST{}), LT.lt_op_is(op, O.OpsCAST{})),
          Bool.or(LT.lt_op_is(op, O.OpsBITCAST{}), LT.lt_op_is(op, O.OpsNOOP{})))

def ra_is_pseudo3(+op: O.Op) -> Bool:
  Bool.or(Bool.or(LT.lt_op_is(op, O.OpsAFTER{}), LT.lt_op_is(op, O.OpsBARRIER{})),
          LT.lt_op_is(op, O.OpsSTACK{}))

# `regalloc.py:101`'s `if x.op in PSEUDO_OPS: return None` is `ra_is_pseudo` and

def ra_is_pseudo(+op: O.Op) -> Bool:
  Bool.or(ra_is_pseudo2(op), ra_is_pseudo3(op))


# `regalloc.py:10-97` -- the context, the MAIN LOOP, the rewrite. ported.

type Ru is Data:
  Ru{nm: String, ix: U32, cs: List<&2, U32>}

def Ru.nm(r: Ru) -> String:
  match r:
    case Ru{nm, ix, cs}: nm

def Ru.ix(r: Ru) -> U32:
  match r:
    case Ru{nm, ix, cs}: ix

def Ra.cs(r: Ru) -> List<&2, U32>:
  match r:
    case Ru{nm, ix, cs}: cs

def ra_rnil() -> Ru:
  Ru{"", 0, Nil{}}

def ra_uni(+rs: List<&2, Ru>, k: U32) -> Ru:
  Maybe.default(&2, Ru, List.get(&2, Ru, rs, U32.to_nat(k)), ra_rnil())


type RaUop is Data:
  RaUop{op: O.Op, ss: List<&2, U32>, ds: List<&2, U32>}

def RaUop.op(u: RaUop) -> O.Op:
  match u:
    case RaUop{op, ss, ds}: op

def RaUop.ss(u: RaUop) -> List<&2, U32>:
  match u:
    case RaUop{op, ss, ds}: ss

def RaUop.ds(u: RaUop) -> List<&2, U32>:
  match u:
    case RaUop{op, ss, ds}: ds

def ra_unil() -> RaUop:
  RaUop{O.OpsCONST{}, Nil{}, Nil{}}

def ra_at(+xs: List<&2, RaUop>, i: U32) -> RaUop:
  Maybe.default(&2, RaUop, List.get(&2, RaUop, xs, U32.to_nat(i)), ra_unil())

def ra_rdef(ds: List<&2, U32>) -> U32:
  match ds:
    case Nil{}    : LT.u32_none()
    case d <> +t : d

def hd0(xs: List<&2, U32>) -> U32:
  match xs:
    case Nil{}    : LT.u32_none()
    case x <> +t  : x

def u32_in.go(+xs: List<&2, U32>, +k: U32) -> Bool:
  match xs:
    case Nil{}    : False{}
    case x <> +t  : Bool.pick(Bool, U32.is_eq(x, k), True{}, u32_in.go(t, k))

def u32_in(xs: List<&2, U32>, k: U32) -> Bool:
  u32_in.go(xs, k)


type RaSt is Data:
  RaSt{lr: LT.RaTb, lp: LT.RaTb, sp: LT.RaTb, re: LT.RaTb, ib: LT.RaTb, lv: LT.RaTb,
       ns: List<&2, LT.RaTb>, in: LT.RaTb, ops: List<&2, RaUop>, un: List<&2, Ru>, ta: Bool}

def RaSt.lr(s: RaSt) -> LT.RaTb:
  match s:
    case RaSt{lr, lp, sp, re, ib, lv, ns, in, ops, un, ta}: lr

def RaSt.lp(s: RaSt) -> LT.RaTb:
  match s:
    case RaSt{lr, lp, sp, re, ib, lv, ns, in, ops, un, ta}: lp

def RaSt.sp(s: RaSt) -> LT.RaTb:
  match s:
    case RaSt{lr, lp, sp, re, ib, lv, ns, in, ops, un, ta}: sp

def RaSt.re(s: RaSt) -> LT.RaTb:
  match s:
    case RaSt{lr, lp, sp, re, ib, lv, ns, in, ops, un, ta}: re

def RaSt.ib(s: RaSt) -> LT.RaTb:
  match s:
    case RaSt{lr, lp, sp, re, ib, lv, ns, in, ops, un, ta}: ib

def RaSt.lv(s: RaSt) -> LT.RaTb:
  match s:
    case RaSt{lr, lp, sp, re, ib, lv, ns, in, ops, un, ta}: lv

def RaSt.ns(s: RaSt) -> List<&2, LT.RaTb>:
  match s:
    case RaSt{lr, lp, sp, re, ib, lv, ns, in, ops, un, ta}: ns

def RaSt.in(s: RaSt) -> LT.RaTb:
  match s:
    case RaSt{lr, lp, sp, re, ib, lv, ns, in, ops, un, ta}: in

def RaSt.ops(s: RaSt) -> List<&2, RaUop>:
  match s:
    case RaSt{lr, lp, sp, re, ib, lv, ns, in, ops, un, ta}: ops

def RaSt.un(s: RaSt) -> List<&2, Ru>:
  match s:
    case RaSt{lr, lp, sp, re, ib, lv, ns, in, ops, un, ta}: un

def RaSt.ta(s: RaSt) -> Bool:
  match s:
    case RaSt{lr, lp, sp, re, ib, lv, ns, in, ops, un, ta}: ta

def ra_st.lr(+s: RaSt, t: LT.RaTb) -> RaSt:
  RaSt{t, RaSt.lp(s), RaSt.sp(s), RaSt.re(s), RaSt.ib(s), RaSt.lv(s), RaSt.ns(s),
       RaSt.in(s), RaSt.ops(s), RaSt.un(s), RaSt.ta(s)}

def ra_st.lp(+s: RaSt, t: LT.RaTb) -> RaSt:
  RaSt{RaSt.lr(s), t, RaSt.sp(s), RaSt.re(s), RaSt.ib(s), RaSt.lv(s), RaSt.ns(s),
       RaSt.in(s), RaSt.ops(s), RaSt.un(s), RaSt.ta(s)}

def ra_st.sp(+s: RaSt, t: LT.RaTb) -> RaSt:
  RaSt{RaSt.lr(s), RaSt.lp(s), t, RaSt.re(s), RaSt.ib(s), RaSt.lv(s), RaSt.ns(s),
       RaSt.in(s), RaSt.ops(s), RaSt.un(s), RaSt.ta(s)}

def ra_st.re(+s: RaSt, t: LT.RaTb) -> RaSt:
  RaSt{RaSt.lr(s), RaSt.lp(s), RaSt.sp(s), t, RaSt.ib(s), RaSt.lv(s), RaSt.ns(s),
       RaSt.in(s), RaSt.ops(s), RaSt.un(s), RaSt.ta(s)}

def ra_st.ib(+s: RaSt, t: LT.RaTb) -> RaSt:
  RaSt{RaSt.lr(s), RaSt.lp(s), RaSt.sp(s), RaSt.re(s), t, RaSt.lv(s), RaSt.ns(s),
       RaSt.in(s), RaSt.ops(s), RaSt.un(s), RaSt.ta(s)}

def ra_st.lv(+s: RaSt, t: LT.RaTb) -> RaSt:
  RaSt{RaSt.lr(s), RaSt.lp(s), RaSt.sp(s), RaSt.re(s), RaSt.ib(s), t, RaSt.ns(s),
       RaSt.in(s), RaSt.ops(s), RaSt.un(s), RaSt.ta(s)}

def ra_st.ns(+s: RaSt, t: List<&2, LT.RaTb>) -> RaSt:
  RaSt{RaSt.lr(s), RaSt.lp(s), RaSt.sp(s), RaSt.re(s), RaSt.ib(s), RaSt.lv(s), t,
       RaSt.in(s), RaSt.ops(s), RaSt.un(s), RaSt.ta(s)}

def ra_st.in(+s: RaSt, t: LT.RaTb) -> RaSt:
  RaSt{RaSt.lr(s), RaSt.lp(s), RaSt.sp(s), RaSt.re(s), RaSt.ib(s), RaSt.lv(s),
       RaSt.ns(s), t, RaSt.ops(s), RaSt.un(s), RaSt.ta(s)}

def ra_st0(ops: List<&2, RaUop>, un: List<&2, Ru>, ta: Bool) -> RaSt:
  RaSt{LT.tb_new(), LT.tb_new(), LT.tb_new(), LT.tb_new(), LT.tb_new(), LT.tb_new(), Nil{}, LT.tb_new(),
       ops, un, ta}

def ra_nm(+s: RaSt) -> U32:
  U32.from_nat(List.length(&2, RaUop, RaSt.ops(s)))

type Al is Data:
  Al{r: U32, st: RaSt}

def Al.r(+a: Al) -> U32:
  match a:
    case Al{r, st}: r

def Al.st(+a: Al) -> RaSt:
  match a:
    case Al{r, st}: st

# THE LIVE-RANGE PASS -- regalloc.py:22-29. BACKWARD, and the fuel is the
def ra_lr.d1.go(rest: List<&2, U32>, +i: U32, +t: LT.RaTb) -> LT.RaTb:
  match rest:
    case Nil{}   : t
    case +v <> +r : ra_lr.d1.go(r, i, Bool.pick(LT.RaTb, U32.is_ne(v, LT.u32_none()),
                                               LT.tb_ins(True{}, t, v, 0, [i]), t))

# STEP 2, regalloc.py:28 -- `lr[v].append(n)` where `n` is the max loop end over
def ra_hi.go(+es: List<&2, LT.RaEn>, +lo: U32, +best: U32) -> U32:
  match es:
    case Nil{}   : best
    case e <> +r : ra_hi.go(r, lo,
                     Bool.pick(U32, Bool.and(U32.is_le(LT.RaEn.k(e), lo), U32.is_lt(lo, LT.RaEn.v(e))),
                               U32.max(best, LT.RaEn.v(e)), best))

def ra_hi(+t: LT.RaTb, lo: U32) -> U32:
  ra_hi.go(LT.RaTb.es(t), lo, 0)

def tb_last(+t: LT.RaTb, k: U32) -> U32:
  Maybe.default(&2, U32, List.last(&2, U32, LT.tb_vs(t, k)), 0)

# `tb_put` APPENDS its `vs` -- it is the pair-list primitive (regalloc.py:34-35
def ra_lr.d2.put(+t: LT.RaTb, +v: U32, n: U32) -> LT.RaTb:
  LT.tb_put(t, v, 0, [n])

def ra_lr.d2.ok(+lp: LT.RaTb, +t: LT.RaTb, +v: U32) -> Bool:
  Bool.and(LT.tb_has(t, v), U32.is_ne(ra_hi(lp, tb_last(t, v)), 0))

def ra_lr.d2.go(+ds: List<&2, U32>, +i: U32, +t: LT.RaTb, +lp: LT.RaTb) -> LT.RaTb:
  match ds:
    case Nil{}    : t
    case v <> +r  : ra_lr.d2.go(r, i,
                     Bool.pick(LT.RaTb, ra_lr.d2.ok(lp, t, v),
                               ra_lr.d2.put(t, v, ra_hi(lp, tb_last(t, v))), t),
                     lp)

def ra_lr.d2(+s: RaSt, +i: U32, +u: RaUop) -> RaSt:
  ra_st.lr(s, ra_lr.d2.go(RaUop.ds(u), i, RaSt.lr(s), RaSt.lp(s)))

def ra_rdefs.go(rest: List<&2, U32>, +ops: List<&2, RaUop>, +acc: List<&2, U32>) -> List<&2, U32>:
  match rest:
    case Nil{}    : acc
    case +s <> +r  : Bool.pick(List<&2, U32>, u32_in(r, s), acc,
                              ra_rdefs.go(r, ops, List.append(&2, U32, acc, [ra_rdef(RaUop.ds(ra_at(ops, s)))])))

def ra_rdefs(+ops: List<&2, RaUop>, ss: List<&2, U32>) -> List<&2, U32>:
  ra_rdefs.go(ss, ops, Nil{})

# regalloc.py:29 -- `loops[idx] = max(j for j,x in enumerate(uops) if u in x.src)`.
def ra_lastuse.go(+ops: List<&2, RaUop>, +i: U32, +k: U32, +best: U32) -> U32:
  match ops:
    case Nil{}    : best
    case u <> +r  : ra_lastuse.go(r, U32.add(i, 1), k,
                        Bool.pick(U32, u32_in(RaUop.ss(u), k), i, best))

def ra_lastuse(ops: List<&2, RaUop>, k: U32) -> U32:
  ra_lastuse.go(ops, 0, k, 0)

def ra_lr.d1(+s: RaSt, +i: U32, +u: RaUop) -> RaSt:
  ra_st.lr(s, ra_lr.d1.go(List.append(&2, U32, RaUop.ds(u), ra_rdefs(RaSt.ops(s), RaUop.ss(u))),
                          i, RaSt.lr(s)))

# `regalloc.py:23`'s `continue`, and `ra_lr.lp` is :29.
def ra_lr.ps(ps: Bool, s: RaSt, +i: U32, +u: RaUop) -> RaSt:
  match ps:
    case True{} : s
    case False{}: ra_lr.d2(ra_lr.d1(s, i, u), i, u)

def ra_lr.lp(rng: Bool, +s: RaSt, +i: U32, +ops: List<&2, RaUop>) -> RaSt:
  match rng:
    case True{} : ra_st.lp(s, LT.tb_put(RaSt.lp(s), i, ra_lastuse(ops, i), Nil{}))
    case False{}: s

def ra_lr.st(+s: RaSt, +i: U32, +u: RaUop) -> RaSt:
  ra_lr.lp(LT.lt_is_range(RaUop.op(u)), ra_lr.ps(ra_is_pseudo(RaUop.op(u)), s, i, u), i,
           RaSt.ops(s))

def ra_lr.go(rest: List<&2, RaUop>, +i: U32, s: RaSt) -> RaSt:
  match rest:
    case Nil{}  : s
    case u <> +r : ra_lr.go(r, U32.sub(i, 1), ra_lr.st(s, i, u))

# `alloc` -- regalloc.py:39-45. pick the register with the furthest next use,
def ra_dist.min(+dj: U32, +d: U32) -> U32:
  Bool.pick(U32, U32.is_lt(dj, d), dj, d)

def ra_dist.keep(ge: Bool, +j: U32, +i: U32, +d: U32) -> U32:
  match ge:
    case True{} : ra_dist.min(U32.sub(j, i), d)
    case False{}: d

def ra_dist.go(+ls: List<&2, U32>, +i: U32, +d: U32) -> U32:
  match ls:
    case Nil{}   : d
    case j <> +r : ra_dist.go(r, i, ra_dist.keep(U32.is_le(i, j), j, i, d))

def ra_dist(ls: List<&2, U32>, i: U32, d: U32) -> U32:
  ra_dist.go(ls, i, d)

def ra_linv.go(+es: List<&2, LT.RaEn>, +r: U32) -> U32:
  match es:
    case Nil{}   : LT.u32_none()
    case e <> +t : Bool.pick(U32, U32.is_eq(LT.RaEn.v(e), r), LT.RaEn.k(e), ra_linv.go(t, r))

def ra_linv(+es: List<&2, LT.RaEn>, r: U32) -> U32:
  ra_linv.go(es, r)

type RaBd is Data:
  RaBd{d: U32, r: U32, v: U32, f: Bool}

def RaBd.d(b: RaBd) -> U32:
  match b:
    case RaBd{d, r, v, f}: d

def RaBd.r(b: RaBd) -> U32:
  match b:
    case RaBd{d, r, v, f}: r

def RaBd.v(b: RaBd) -> U32:
  match b:
    case RaBd{d, r, v, f}: v

def RaBd.f(b: RaBd) -> Bool:
  match b:
    case RaBd{d, r, v, f}: f

def ra_key(+lv: LT.RaTb, +lr: LT.RaTb, +r: U32, i: U32, +nmx: U32) -> RaBd:
  RaBd{ra_dist(LT.tb_vs(lr, ra_linv(LT.RaTb.es(lv), r)), i, nmx), r, ra_linv(LT.RaTb.es(lv), r), False{}}

def ra_alloc.keep(better: Bool, a: RaBd, b: RaBd) -> RaBd:
  Bool.pick(RaBd, better, b, a)

def ra_alloc.go(+cs: List<&2, U32>, +lv: LT.RaTb, +lr: LT.RaTb, +i: U32, +nmx: U32, +a: RaBd) -> RaBd:
  match cs:
    case Nil{}   : a
    case r <> +t : ra_alloc.go(t, lv, lr, i, nmx,
                    ra_alloc.keep(Bool.or(RaBd.f(a), U32.is_lt(RaBd.d(a), RaBd.d(ra_key(lv, lr, r, i, nmx)))),
                                  a, ra_key(lv, lr, r, i, nmx)))

def ra_alloc.go2(+cs: List<&2, U32>, +s: RaSt, +i: U32, a: RaBd) -> RaBd:
  ra_alloc.go(cs, RaSt.lv(s), RaSt.lr(s), i, ra_nm(s), a)

# `live.pop(vreg)` -- the ONLY deletion in the pass, and a FILTER.
def ra_del.go(+es: List<&2, LT.RaEn>, +k: U32) -> List<&2, LT.RaEn>:
  match es:
    case Nil{}   : Nil{}
    case e <> +r : Bool.pick(List<&2, LT.RaEn>, U32.is_eq(LT.RaEn.k(e), k), ra_del.go(r, k),
                             List.append(&2, LT.RaEn, [e], ra_del.go(r, k)))

def ra_del(+t: LT.RaTb, k: U32) -> LT.RaTb:
  LT.RaTb{ra_del.go(LT.RaTb.es(t), k)}

def ra_alloc.done(hit: Bool, +b: RaBd, +s: RaSt) -> Al:
  match hit:
    case True{} : Al{RaBd.r(b), ra_st.lv(s, ra_del(RaSt.lv(s), RaBd.v(b)))}
    case False{}: Al{RaBd.r(b), s}

def ra_alloc.of(+cs: List<&2, U32>, +s: RaSt, +i: U32, +b: RaBd) -> Al:
  ra_alloc.done(U32.is_ne(RaBd.v(b), LT.u32_none()), b, s)

def ra_alloc(+cs: List<&2, U32>, +s: RaSt, +i: U32) -> Al:
  ra_alloc.of(cs, s, i, ra_alloc.go2(cs, s, i, RaBd{0, 0, LT.u32_none(), True{}}))

# `fill` -- regalloc.py:48-53. assign a spill slot, allocate, record the fill.

def ra_fill.slot(hit: Bool, +s: RaSt, +v: U32) -> RaSt:
  Bool.pick(RaSt, hit, s, ra_st.sp(s, LT.tb_put(RaSt.sp(s), v, 1, Nil{})))

def ra_fill.put(+a: Al, +i: U32, +v: U32) -> Al:
  Al{Al.r(a), ra_st.ib(Al.st(a), LT.tb_put(RaSt.ib(Al.st(a)), i, 0,
                                        LT.tb_pput(LT.tb_vs(RaSt.ib(Al.st(a)), i), v, Al.r(a))))}

def ra_fill.of(+cs: List<&2, U32>, +s: RaSt, +i: U32, v: U32) -> Al:
  ra_fill.put(ra_alloc(cs, s, i), i, v)

def ra_fill(cs: List<&2, U32>, +s: RaSt, i: U32, +v: U32) -> Al:
  ra_fill.of(cs, ra_fill.slot(U32.is_ne(LT.tb_get(RaSt.sp(s), v), 0), s, v), i, v)

def ra_slot(+un: List<&2, Ru>, v: U32) -> String:
  String.concat(["slot:", Ru.nm(ra_uni(un, v))])

def ra_cons(+un: List<&2, Ru>, v: U32) -> List<&2, U32>:
  Ra.cs(ra_uni(un, v))

# THE MAIN LOOP -- regalloc.py:55-97.
def ra_set(+s: RaSt, i: U32, v: U32, r: U32) -> RaSt:
  ra_st.re(s, LT.tb_pset(RaSt.re(s), i, v, r))

# `live[v] = r` -- :62, :76, :88, :97, the ASSIGNMENT alone.
def ra_lv(+s: RaSt, +v: U32, +r: U32) -> RaSt:
  ra_st.lv(s, LT.tb_put(RaSt.lv(s), v, r, Nil{}))

def ra_put(+a: Al, i: U32, +v: U32) -> RaSt:
  ra_set(ra_lv(Al.st(a), v, Al.r(a)), i, v, Al.r(a))

def ra_lg(+lv: LT.RaTb, +v: U32) -> U32:
  Bool.pick(U32, Bool.not(LT.tb_has(lv, v)), LT.u32_none(), LT.tb_get(lv, v))

def ra_use.put(+a: Al, i: U32, v: U32) -> RaSt:
  ra_put(a, i, v)

def ra_use.hit(hit: Bool, +s: RaSt, +i: U32, +v: U32) -> RaSt:
  match hit:
    case True{} : ra_use.put(ra_fill(ra_cons(RaSt.un(s), v), s, i, v), i, v)
    case False{}: ra_set(s, i, v, LT.tb_get(RaSt.lv(s), v))

def ra_use.got(isreg: Bool, hit: Bool, +s: RaSt, +i: U32, +v: U32) -> RaSt:
  match isreg:
    case True{} : ra_use.hit(hit, s, i, v)
    case False{}: s

def ra_use(+s: RaSt, i: U32, +v: U32) -> RaSt:
  ra_use.got(U32.is_ne(v, LT.u32_none()), Bool.not(LT.tb_has(RaSt.lv(s), v)), s, i, v)

def ra_uses.go(rest: List<&2, U32>, +i: U32, +s: RaSt, +ops: List<&2, RaUop>) -> RaSt:
  match rest:
    case Nil{}    : s
    case j <> +r  : ra_uses.go(r, i, ra_use(s, i, ra_rdef(RaUop.ds(ra_at(ops, j)))), ops)

def ra_uses.ex(ex: Bool, +s: RaSt, +i: U32, ss: List<&2, U32>, +ops: List<&2, RaUop>) -> RaSt:
  match ex:
    case True{} : s
    case False{}: ra_uses.go(ss, i, s, ops)

def ra_k(op: O.Op, +i: U32) -> U32:
  Bool.pick(U32, LT.lt_is_range(op), i, U32.add(i, 1))

def ra_def.put(+a: Al, i: U32, v: U32) -> RaSt:
  ra_put(a, i, v)

def ra_def(cs: List<&2, U32>, +s: RaSt, +i: U32, +op: O.Op, v: U32) -> RaSt:
  ra_def.put(ra_alloc(cs, s, ra_k(op, i)), i, v)

def ra_tw.go(+us: List<&2, U32>, cs: List<&2, U32>, +pre: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}    : pre
    case +r <> +t  : ra_tw.go(us, t, Bool.pick(List<&2, U32>, u32_in(us, r), pre,
                                              List.append(&2, U32, pre, [r])))

def ra_tw.pre(+hd: U32, cs: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, Bool.and(U32.is_ne(hd, LT.u32_none()), u32_in(cs, hd)), [hd], Nil{})

def ra_tw(+us: List<&2, U32>, +cs: List<&2, U32>) -> List<&2, U32>:
  ra_tw.go(us, cs, ra_tw.pre(hd0(us), cs))

def ra_uses_tw.go(rest: List<&2, U32>, +lv: LT.RaTb, +ops: List<&2, RaUop>, +acc: List<&2, U32>) -> List<&2, U32>:
  match rest:
    case Nil{}    : acc
    case s <> +r  : ra_uses_tw.go(r, lv, ops, List.append(&2, U32, acc, [ra_lg(lv, ra_rdef(RaUop.ds(ra_at(ops, s))))]))

def ra_uses_tw(+lv: LT.RaTb, +ops: List<&2, RaUop>, ss: List<&2, U32>) -> List<&2, U32>:
  ra_uses_tw.go(ss, lv, ops, Nil{})

def ra_cons2(+s: RaSt, +ss: List<&2, U32>, +v: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, RaSt.ta(s),
            ra_tw(ra_uses_tw(RaSt.lv(s), RaSt.ops(s), ss), ra_cons(RaSt.un(s), v)),
            ra_cons(RaSt.un(s), v))

def ra_defs.go(rest: List<&2, U32>, +s: RaSt, +i: U32, +op: O.Op, +ss: List<&2, U32>, +un: List<&2, Ru>) -> RaSt:
  match rest:
    case Nil{}    : s
    case +v <> +r  : ra_defs.go(r, ra_def(ra_cons(un, v), s, i, op, v), i, op, ss, un)

def ra_defs.hd(rest: List<&2, U32>, +s: RaSt, +i: U32, +op: O.Op, +ss: List<&2, U32>, +un: List<&2, Ru>) -> RaSt:
  match rest:
    case Nil{}    : s
    case +v <> +r  : ra_defs.go(r, ra_def(ra_cons2(s, ss, v), s, i, op, v), i, op, ss, un)

def ra_defs(+s: RaSt, +i: U32, +op: O.Op, +ss: List<&2, U32>, ds: List<&2, U32>) -> RaSt:
  ra_defs.hd(ds, s, i, op, ss, RaSt.un(s))

def ra_inloop.go(+ls: List<&2, U32>, +i: U32, +e: U32, +acc: Bool) -> Bool:
  match ls:
    case Nil{}    : acc
    case l <> +r  : Bool.pick(Bool, acc, True{},
                              ra_inloop.go(r, i, e, Bool.and(U32.is_le(i, l), U32.is_lt(l, e))))

def ra_inloop(ls: List<&2, U32>, i: U32, e: U32) -> Bool:
  ra_inloop.go(ls, i, e, False{})

def ra_used.go(es: List<&2, LT.RaEn>, +i: U32, +e: U32, +lr: LT.RaTb, +acc: List<&2, U32>) -> List<&2, U32>:
  match es:
    case Nil{}    : acc
    case +en <> +r : ra_used.go(r, i, e, lr,
                     Bool.pick(List<&2, U32>, ra_inloop(LT.tb_vs(lr, LT.RaEn.k(en)), i, e),
                               List.append(&2, U32, acc, [LT.RaEn.k(en)]), acc))

def ra_used(+lv: LT.RaTb, +sp: LT.RaTb, +i: U32, +lr: LT.RaTb, +e: U32) -> List<&2, U32>:
  ra_used.go(List.append(&2, LT.RaEn, LT.RaTb.es(lv), LT.RaTb.es(sp)), i, e, lr, Nil{})

type Su is Data:
  Su{d: U32, f: U32, n: String, x: U32, v: U32}

def Su.d(s: Su) -> U32:
  match s:
    case Su{d, f, n, x, v}: d

def Su.f(s: Su) -> U32:
  match s:
    case Su{d, f, n, x, v}: f

def Su.n(s: Su) -> String:
  match s:
    case Su{d, f, n, x, v}: n

def Su.x(s: Su) -> U32:
  match s:
    case Su{d, f, n, x, v}: x

def Su.v(s: Su) -> U32:
  match s:
    case Su{d, f, n, x, v}: v

def su_le.n1(eq: Bool, rest: Bool) -> Bool:
  match eq:
    case True{} : rest
    case False{}: True{}

def su_le.n0(le: Bool, eq: Bool, rest: Bool) -> Bool:
  match le:
    case True{} : su_le.n1(eq, rest)
    case False{}: False{}

def su_le(a: Su, b: Su) -> Bool:
  match a b:
    case Su{+d, +f, +n, +x, v} Su{+e, +g, +m, +y, w}:
      su_le.n0(U32.is_le(d, e), U32.is_eq(d, e),
        su_le.n0(U32.is_le(f, g), U32.is_eq(f, g),
          su_le.n0(String.is_le(n, m), String.eq(n, m),
            U32.is_le(x, y))))

def ra_srt.go(vs: List<&2, U32>, +i: U32, +lr: LT.RaTb, +un: List<&2, Ru>, +acc: List<&2, Su>) -> List<&2, Su>:
  match vs:
    case Nil{}    : acc
    case +v <> +r  : ra_srt.go(r, i, lr, un,
                     List.append(&2, Su, acc, [Su{ra_dist(LT.tb_vs(lr, v), i, 0), LT.at(LT.tb_vs(lr, v), 0n),
                                               Ru.nm(ra_uni(un, v)), Ru.ix(ra_uni(un, v)), v}]))

def ra_srt(+vs: List<&2, U32>, +i: U32, +lr: LT.RaTb, +un: List<&2, Ru>) -> List<&2, Su>:
  List.sort(Su, su_le, ra_srt.go(vs, i, lr, un, Nil{}))

def ra_invals(+es: List<&2, LT.RaEn>, +r: U32) -> Bool:
  match es:
    case Nil{}   : False{}
    case e <> +t : Bool.pick(Bool, U32.is_eq(LT.RaEn.v(e), r), True{}, ra_invals(t, r))

def ra_blk.go(cs: List<&2, U32>, +es: List<&2, LT.RaEn>, acc: Bool) -> Bool:
  match cs:
    case Nil{}    : acc
    case r <> +t  : ra_blk.go(t, es, Bool.and(acc, ra_invals(es, r)))

def ra_blk(+li: LT.RaTb, cs: List<&2, U32>) -> Bool:
  ra_blk.go(cs, LT.RaTb.es(li), True{})

def ra_in(+s: RaSt, +v: U32, +r: U32) -> RaSt:
  ra_st.in(s, LT.tb_put(RaSt.in(s), v, r, Nil{}))

def ra_w.put(+s: RaSt, +v: U32, +r: U32) -> RaSt:
  ra_in(ra_lv(s, v, r), v, r)

def ra_w.put2(+a: Al, +v: U32) -> RaSt:
  ra_w.put(Al.st(a), v, Al.r(a))

def ra_w.get(hit: Bool, +s: RaSt, +i: U32, +v: U32) -> RaSt:
  match hit:
    case True{} : ra_w.put2(ra_fill(ra_cons(RaSt.un(s), v), s, i, v), v)
    case False{}: ra_w.put(s, v, LT.tb_get(RaSt.lv(s), v))

def ra_w.step(skip: Bool, +e: Su, +s: RaSt, +i: U32) -> RaSt:
  match skip:
    case True{} : s
    case False{}: ra_w.get(U32.is_ne(LT.tb_get(RaSt.lv(s), Su.v(e)), LT.u32_none()), s, i, Su.v(e))

def ra_w.do(+e: Su, +s: RaSt, +i: U32) -> RaSt:
  ra_w.get(Bool.not(LT.tb_has(RaSt.lv(s), Su.v(e))), s, i, Su.v(e))

def ra_w.block(dup: Bool, blk: Bool, +e: Su, +s: RaSt, +i: U32) -> RaSt:
  Bool.pick(RaSt, Bool.or(dup, blk), s, ra_w.do(e, s, i))

def ra_w.go(rest: List<&2, Su>, +s: RaSt, +i: U32, +pv: U32) -> RaSt:
  match rest:
    case Nil{}    : s
    case +e <> +r  : ra_w.go(r, ra_w.block(U32.is_eq(Su.v(e), pv),
                                          ra_blk(RaSt.in(s), ra_cons(RaSt.un(s), Su.v(e))),
                                          e, s, i),
                           i, Su.v(e))

def ra_pro.us(+s: RaSt, +i: U32) -> List<&2, U32>:
  ra_used(RaSt.lv(s), RaSt.sp(s), i, RaSt.lr(s), LT.tb_get(RaSt.lp(s), i))

def ra_pro.of(+s: RaSt, +i: U32) -> RaSt:
  ra_st.ns(s, List.append(&2, LT.RaTb, RaSt.ns(s),
    [RaSt.in(ra_w.go(ra_srt(ra_pro.us(s, i), i, RaSt.lr(s), RaSt.un(s)),
                     ra_st.in(s, LT.tb_new()), i, LT.u32_none()))]))

def ra_pro.rn(rng: Bool, +s: RaSt, +i: U32) -> RaSt:
  match rng:
    case True{} : ra_pro.of(s, i)
    case False{}: s

def ra_head(+ns: List<&2, LT.RaTb>) -> LT.RaTb:
  Maybe.default(&2, LT.RaTb, List.head(&2, LT.RaTb, ns), LT.tb_new())

def ra_pop(+ns: List<&2, LT.RaTb>) -> List<&2, LT.RaTb>:
  match ns:
    case Nil{}   : Nil{}
    case t <> +r : r

def ra_epi.ok(+s: RaSt, +v: U32, r: U32) -> Bool:
  Bool.and(LT.tb_has(RaSt.lv(s), v), U32.is_eq(LT.tb_get(RaSt.lv(s), v), r))

def ra_epi.put(+a: Al, +v: U32) -> RaSt:
  ra_lv(Al.st(a), v, Al.r(a))

def ra_epi.ent(hit: Bool, +s: RaSt, +i: U32, +v: U32, +r: U32) -> RaSt:
  match hit:
    case True{} : s
    case False{}: ra_epi.put(ra_fill([r], s, i, v), v)

def ra_epi.go(rest: List<&2, LT.RaEn>, +s: RaSt, +i: U32) -> RaSt:
  match rest:
    case Nil{}   : s
    case +e <> +r : ra_epi.go(r, ra_epi.ent(ra_epi.ok(s, LT.RaEn.k(e), LT.RaEn.v(e)), s, i, LT.RaEn.k(e), LT.RaEn.v(e)), i)

def ra_epi.of(+s: RaSt, +i: U32) -> RaSt:
  ra_epi.go(LT.RaTb.es(ra_head(RaSt.ns(s))), ra_st.ns(s, ra_pop(RaSt.ns(s))), i)

def ra_epi.ex(ex: Bool, +s: RaSt, +i: U32) -> RaSt:
  match ex:
    case True{} : ra_epi.of(s, i)
    case False{}: s

def ra_step(+s: RaSt, +i: U32, +u: RaUop) -> RaSt:
  ra_epi.ex(LT.lt_is_exit(RaUop.op(u)),
           ra_pro.rn(LT.lt_is_range(RaUop.op(u)),
                     ra_defs(ra_uses.ex(LT.lt_is_exit(RaUop.op(u)), s, i, RaUop.ss(u), RaSt.ops(s)),
                             i, RaUop.op(u), RaUop.ss(u), RaUop.ds(u)), i),
           i)

def ra_run.go(rest: List<&2, RaUop>, +s: RaSt, +i: U32) -> RaSt:
  match rest:
    case Nil{}  : s
    case u <> +r : ra_run.go(r, ra_step(s, i, u), U32.add(i, 1))

# regalloc.py:13-97 -- THE WHOLE CONSTRUCTOR. The live ranges are built first,
def ra_run.of(+s: RaSt, +ops: List<&2, RaUop>) -> RaSt:
  ra_run.go(ops, ra_lr.go(List.reverse(&2, RaUop, ops), U32.sub(ra_nm(s), 1), s), 0)

def ra_run(+ops: List<&2, RaUop>, un: List<&2, Ru>, ta: Bool) -> RaSt:
  ra_run.of(ra_st0(ops, un, ta), ops)


def ra_un0() -> List<&2, Ru>:
  [Ru{"rax", 0, [0]}, Ru{"rcx", 1, [1]}, Ru{"rdx", 2, [2]}, Ru{"rsi", 3, [3]},
   Ru{"rbx", 4, [4]}, Ru{"rbp", 5, [5]}, Ru{"v0", 6, [0, 4]}, Ru{"v1", 7, [1, 5]},
   Ru{"v2", 8, [2, 3]}, Ru{"v3", 9, [4, 0]}, Ru{"v4", 10, [1, 2]}]

def ra_ops0() -> List<&2, RaUop>:
  [RaUop{O.OpsCONST{}, Nil{}, Nil{}},
   RaUop{O.OpsCALL{}, [0], [6]}, RaUop{O.OpsCALL{}, [0], [7]}, RaUop{O.OpsCALL{}, [0], [8]},
   RaUop{O.OpsCALL{}, [0], [9]}, RaUop{O.OpsCALL{}, [1], Nil{}}, RaUop{O.OpsCALL{}, [2], Nil{}},
   RaUop{O.OpsCALL{}, [3, 4], [10]}, RaUop{O.OpsCONST{}, Nil{}, Nil{}},
   RaUop{O.OpsCALL{}, [1], Nil{}}, RaUop{O.OpsCALL{}, [2, 3], Nil{}}, RaUop{O.OpsCALL{}, [4], Nil{}}]

def ra_un2() -> List<&2, Ru>:
  [Ru{"rax", 0, [0]}, Ru{"rcx", 1, [1]}, Ru{"rbx", 3, [2]},
   Ru{"v0", 3, [0]}, Ru{"v5", 4, [1]}, Ru{"v2", 5, [0]}]

def ra_ops2() -> List<&2, RaUop>:
  [RaUop{O.OpsCONST{}, Nil{}, Nil{}},
   RaUop{O.OpsCALL{}, [0], [3]}, RaUop{O.OpsCALL{}, [0], [4]},
   RaUop{O.OpsRANGE{}, [0], Nil{}},
   RaUop{O.OpsCALL{}, [1, 2], [5]},
   RaUop{O.OpsEND{}, [4, 3], Nil{}}]

# `regalloc_rewrite` -- regalloc.py:99-114, and what the rows can see.

type Em is Data:
  Em{op: O.Op, ag: String}

def Em.op(+e: Em) -> O.Op:
  match e:
    case Em{op, ag}: op

def Em.ag(+e: Em) -> String:
  match e:
    case Em{op, ag}: ag

def rw_item(cus: Bool, +e: Em) -> String:
  Bool.pick(String, cus, String.concat([O.Ops.name.of(Em.op(e)), "/", Em.ag(e)]),
            O.Ops.name.of(Em.op(e)))

def rw_fillarg(slot: String, r: String) -> String:
  String.concat(["('fill', '", slot, "', '", r, "')"])

def rw_spillarg(slot: String) -> String:
  String.concat(["('spill', '", slot, "')"])

def ra_reg(+un: List<&2, Ru>, r: U32) -> String:
  Ru.nm(ra_uni(un, r))

def rw_vreg(+s: RaSt, i: U32, +u: RaUop, j: U32) -> U32:
  ra_rdef(RaUop.ds(ra_at(RaSt.ops(s), j)))

def rw_ispill(+s: RaSt, i: U32, +v: U32) -> Bool:
  Bool.and(LT.tb_has(RaSt.re(s), i), U32.is_ne(LT.tb_get(RaSt.sp(s), v), 0))

def rw_real(+s: RaSt, +i: U32, +v: U32) -> U32:
  LT.tb_pget(LT.tb_vs(RaSt.re(s), i), v)

def rw_src(+s: RaSt, +i: U32, +u: RaUop, +j: U32) -> Em:
  Bool.pick(Em, rw_ispill(s, i, rw_vreg(s, i, u, j)),
            Em{O.OpsCALL{}, rw_fillarg(ra_slot(RaSt.un(s), rw_vreg(s, i, u, j)),
                                        ra_reg(RaSt.un(s), rw_real(s, i, rw_vreg(s, i, u, j))))},
            Em{RaUop.op(ra_at(RaSt.ops(s), j)), ""})

def rw_nsrc(+s: RaSt, +i: U32, +u: RaUop, rest: List<&2, U32>) -> List<&2, Em>:
  match rest:
    case Nil{}   : Nil{}
    case j <> +r : List.append(&2, Em, rw_nsrc(s, i, u, r), [rw_src(s, i, u, j)])

def rw_bef.go(+s: RaSt, +i: U32, rest: List<&2, U32>, +acc: List<&2, Em>) -> List<&2, Em>:
  match rest:
    case Nil{}         : acc
    case +k <> r <> +q : rw_bef.go(s, i, q, List.append(&2, Em, acc,
                              [Em{O.OpsCALL{}, rw_fillarg(ra_slot(RaSt.un(s), k),
                                                           ra_reg(RaSt.un(s), r))}]))
    case _ <> _        : acc

def rw_before(+s: RaSt, +i: U32) -> List<&2, Em>:
  rw_bef.go(s, i, LT.tb_vs(RaSt.ib(s), i), Nil{})

# THE SPILLS TO APPEND AFTER -- :112, `for v in x.tag if v in spills`.
def rw_aft.go(+s: RaSt, rest: List<&2, U32>, +acc: List<&2, Em>) -> List<&2, Em>:
  match rest:
    case Nil{}    : acc
    case +v <> +r  : rw_aft.go(s, r,
                     Bool.pick(List<&2, Em>, U32.is_ne(LT.tb_get(RaSt.sp(s), v), 0),
                               List.append(&2, Em, acc,
                                           [Em{O.OpsCALL{}, rw_spillarg(ra_slot(RaSt.un(s), v))}]),
                               acc))

def rw_after(+s: RaSt, +u: RaUop) -> List<&2, Em>:
  rw_aft.go(s, RaUop.ds(u), Nil{})

def rw_strs(+es: List<&2, Em>, +acc: List<&2, String>) -> List<&2, String>:
  match es:
    case Nil{}   : acc
    case e <> +r : rw_strs(r, List.append(&2, String, acc,
                      [rw_item(LT.lt_op_is(Em.op(e), O.OpsCALL{}), e)]))

# `before + [nx] + after`, in THAT order: the oracle's `r[1]`.
def rw_items(+s: RaSt, +i: U32, +u: RaUop) -> List<&2, Em>:
  List.append(&2, Em, List.append(&2, Em, rw_before(s, i), [Em{RaUop.op(u), ""}]),
              rw_after(s, u))

def rw_one(ps: Bool, +s: RaSt, +i: U32, +u: RaUop) -> String:
  Bool.pick(String, ps, "-",
            String.concat([O.Ops.name.of(RaUop.op(u)), "->",
                           String.join(rw_strs(rw_items(s, i, u), Nil{}), ",")]))

def rw_none.go(rest: List<&2, RaUop>, +i: U32, +s: RaSt, +acc: List<&2, String>) -> List<&2, String>:
  match rest:
    case Nil{}    : acc
    case +u <> +r  : rw_none.go(r, U32.add(i, 1), s,
                     List.append(&2, String, acc, [rw_one(ra_is_pseudo(RaUop.op(u)), s, i, u)]))

def rw_none(+s: RaSt) -> String:
  String.join(rw_none.go(RaSt.ops(s), 0, s, Nil{}), " ")


def ra0() -> RaSt:
  ra_run(ra_ops0(), ra_un0(), False{})

def ra1() -> RaSt:
  ra_run(ra_ops0(), ra_un0(), True{})

def ra2() -> RaSt:
  ra_run(ra_ops2(), ra_un2(), False{})

