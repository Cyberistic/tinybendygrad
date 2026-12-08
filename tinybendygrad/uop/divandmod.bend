# THE DIV/MOD RULES -- `tinygrad/uop/divandmod.py`, all of it: `fold_divmod_general`
# (:8-96) and the three pattern-matcher entries (:93-104).
#
# THE SHAPE. A rule here used to be a `.go` ladder -- one def per arm so that a
# computed `match` was legal, since Bend cannot match a value it did not receive
# as a parameter. A ladder of `Bool` arms is `H.if_lazy` and a ladder of `Maybe`
# arms is `H.when_some`/`Maybe.or`, both of which take the decision as an
# argument and so need no def; a `match` survives only where its scrutinee IS a
# parameter. NODE-BUILDING ARMS STAY LAZY: `Bool.pick` would evaluate the arm it
# discards, and a discarded `UOp.new` grows the arena the answer is read from.
#
# `fold_divmod_general` tries SEVEN arms in Python's order and the first `Some`
# wins; the arms are eager there too, so `Maybe.or` is the same evaluation.

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./ops.bend as O
import ./fold.bend as F
import ./../mixin/dtype.bend as D

type Hit is Data:
  Hit{ar: O.Arena, i: U32, on: U32}

def Hit.ar(x: Hit) -> O.Arena:
  match x:
    case Hit{ar, i, on}: ar

def Hit.i(x: Hit) -> U32:
  match x:
    case Hit{ar, i, on}: i

def Hit.on(x: Hit) -> U32:
  match x:
    case Hit{ar, i, on}: on

def miss(ar: O.Arena) -> Hit:
  Hit{ar, 0, 0}

# ---- the fold's node, read once --------------------------------------------------------
def dm_op(+ar: O.Arena, +u: U32) -> O.Op: O.Node.op(O.Arena.node(ar, u))

def dm_arg(+ar: O.Arena, +u: U32) -> O.Arg: O.Node.arg(O.Arena.node(ar, u))

def dm_nsrc(+ar: O.Arena, +u: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))

# `u.src[k]`, and `0` where the node has no such source -- the port's answer to a
# list index that Python would let raise.
def dm_src(+ar: O.Arena, +u: U32, k: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(k)), 0)

def dm_val.of(v: O.Const) -> Maybe<&2, U32>:
  match v:
    case O.CInt{i}: Some{H.lo32(i)}
    case _: None{}

def dm_val.arg(arg: O.Arg) -> Maybe<&2, U32>:
  match arg:
    case O.APy{v}: dm_val.of(v)
    case _: None{}

def dm_val(ar: O.Arena, u: U32) -> Maybe<&2, U32>:
  dm_val.arg(dm_arg(ar, u))

def dm_ival(m: Maybe<&2, U32>) -> U32:
  Maybe.default(&2, U32, m, 0)

# `u.src[k]`'s value, and 0 where the node is not a CONST.
def dm_has(+ar: O.Arena, +u: U32, k: U32) -> Bool:
  Maybe.is_some(&2, U32, dm_val(ar, dm_src(ar, u, k)))

# ---- floor division, and the two sign helpers it needs --------------------------------
# Python's `//` on the two's-complement values the port carries: the zero divisor
# answers 0 rather than raising, which is what `divandmod.py:11` guards.
def dm_floordiv.q(+ax: U32, +ay: U32) -> U32:
  +q = U32.div(ax, ay)
  H.if_lazy(&2, U32, U32.is_zero(U32.mod(ax, ay)), z => q, z => U32.add(q, 1))

def dm_floordiv(+x: U32, +y: U32) -> U32:
  +ax = H.i32_abs(H.i32_is_neg(x), x)
  +ay = H.i32_abs(H.i32_is_neg(y), y)
  H.if_lazy(&2, U32, U32.is_zero(y), z => 0,
    z => H.if_lazy(&2, U32, H.cdiv_sign(x, y),
      z => H.i32_neg(dm_floordiv.q(ax, ay)), z => U32.div(ax, ay)))

def dm_floormod(+x: U32, +y: U32) -> U32:
  U32.sub(x, U32.mul(dm_floordiv(x, y), y))

def dm_pos(+v: U32) -> Bool:
  Bool.and(Bool.not(H.i32_is_neg(v)), Bool.not(U32.is_zero(v)))

def dm_isn2(ar: O.Arena, u: U32) -> Bool:
  U32.is_eq(dm_nsrc(ar, u), 2)

# ---- arm 0, CONST/CONST -- divandmod.py:12-13 -----------------------------------------
# `x//y` where both are constants is the FLOOR quotient, and the MOD answer is
# `x - q*y` and not a constant: the arm keeps the SUB the rewrite rule reads.
def dm_point.const(+ar: O.Arena, q: U32) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(q)}}, O.TNone{})

def dm_point.sub(ar: O.Arena, x: U32, y: U32, q: U32) -> O.Found:
  +qc = dm_point.const(ar, q)
  +m = O.UOp.new(O.Found.ar(qc), O.OpsMUL{}, [O.Found.i(qc), y], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(m), O.OpsSUB{}, [x, O.Found.i(m)], O.ANone{}, O.TNone{})

def dm_point.make(+ar: O.Arena, x: U32, y: U32, q: U32, op: O.Op) -> O.Found:
  match op:
    case O.OpsDIV{}: dm_point.const(ar, q)
    case _: dm_point.sub(ar, x, y, q)

def dm_point(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  +cx = dm_val(ar, dm_src(ar, d, 0))
  +cy = dm_val(ar, dm_src(ar, d, 1))
  +op = dm_op(ar, d)
  +q = dm_floordiv(dm_ival(cx), dm_ival(cy))
  H.if_lazy(&2, Maybe<&2, O.Found>, Bool.and(Maybe.is_some(&2, U32, cx), Maybe.is_some(&2, U32, cy)),
    z => Some{dm_point.make(ar, dm_src(ar, d, 0), dm_src(ar, d, 1), q, op)},
    z => None{})

# ---- the first `Some` of Python's seven arms ------------------------------------------
# `nested_div` -- divandmod.py:23-25.  `(x%(k*c))//c -> (x//c)%k`, in that order:
# the denominator must be a CONST, its factor must divide `x%…`'s first source, and
# THAT quotient must be a CONST and positive (`k.vmin > 0`, divandmod.py:23).
def dm_nd.divides(+ar: O.Arena, +x: U32, +c: H.I64) -> Maybe<&2, O.Found>:
  +d = O.UOp.divides(O.Arena.budget(ar), ar, c, dm_src(ar, x, 1))
  Bool.pick(Maybe<&2, O.Found>, O.Dv.ok(d), Some{O.Dv.f(d)}, None{})

def dm_nd.pos(+k: O.Found) -> Bool:
  Bool.and(O.eq_op(dm_op(O.Found.ar(k), O.Found.i(k)), O.OpsCONST{}),
    Bool.not(H.i64_is_zero(O.UOp.const_factor(O.Arena.budget(O.Found.ar(k)), O.Found.ar(k), O.Found.i(k)))))

def dm_nd.answer(+ar: O.Arena, +x: U32, +y: U32, +k: O.Found) -> O.Found:
  +q = O.UOp.new(O.Found.ar(k), O.OpsDIV{}, [dm_src(ar, x, 0), y], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(q), O.OpsMOD{}, [O.Found.i(q), O.Found.i(k)], O.ANone{}, O.TNone{})

def dm_nd.hit(+ar: O.Arena, +x: U32, +y: U32, +k: O.Found) -> Maybe<&2, O.Found>:
  H.if_lazy(&2, Maybe<&2, O.Found>, dm_nd.pos(k),
    z => Some{dm_nd.answer(ar, x, y, k)},
    z => None{})

def dm_nd.arm.go(+ar: O.Arena, +x: U32, +y: U32) -> Maybe<&2, O.Found>:
  +k = dm_nd.divides(ar, x, O.UOp.const_factor(O.Arena.budget(ar), ar, y))
  H.when_some(&2, &2, O.Found, Maybe<&2, O.Found>, k, kk => dm_nd.hit(ar, x, y, kk), None{})

def dm_nd.arm(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  +x = dm_src(ar, d, 0)
  H.if_lazy(&2, Maybe<&2, O.Found>,
    Bool.and(O.eq_op(dm_op(ar, d), O.OpsDIV{}), O.eq_op(dm_op(ar, x), O.OpsMOD{})),
    z => dm_nd.arm.go(ar, x, dm_src(ar, d, 1)),
    z => None{})

# ---- `remove_nested_mod in sum` -- divandmod.py:27-35.  `(a%4 + b)%2 -> (a+b)%2` ----
def dm_rnm.terms(+ar: O.Arena, x: U32) -> List<&2, U32>:
  O.UOp.split_uop(O.Arena.budget(ar), ar, O.UOp.pop_const_node(ar, x, O.OpsADD{}), O.OpsADD{})

# THE CONSTANT SUM IS CARRIED ASIDE AND ADDED BACK, because `divandmod.py:33` adds
# it and `divandmod.py:21` compares it with the divisor.
def dm_rnm.const(+ar: O.Arena, x: U32) -> Maybe<&2, U32>:
  H.when_some(&1, &2, O.Const, Maybe<&2, U32>, O.UOp.pop_const_val(ar, x, O.OpsADD{}), dm_val.of, None{})

def dm_rnm.divides(+ar: O.Arena, +u: U32, c: H.I64) -> Bool:
  O.Dv.ok(O.UOp.divides(O.Arena.budget(ar), ar, c, dm_src(ar, u, 1)))

def dm_rnm.term(+ar: O.Arena, +u: U32, c: H.I64) -> Maybe<&2, U32>:
  H.if_lazy(&2, Maybe<&2, U32>,
    Bool.and(O.eq_op(dm_op(ar, u), O.OpsMOD{}), dm_rnm.divides(ar, u, c)),
    z => Some{dm_src(ar, u, 0)},
    z => None{})

type Rnm is Data:
  Rnm{xs: List<&2, U32>, changed: Bool}

def Rnm.xs(x: Rnm) -> List<&2, U32>:
  match x:
    case Rnm{xs, changed}: xs

def Rnm.changed(x: Rnm) -> Bool:
  match x:
    case Rnm{xs, changed}: changed

def dm_rnm.hit.go(m: Maybe<&2, U32>, u: U32) -> Rnm:
  H.when_some(&2, &2, U32, Rnm, m, nu => Rnm{[nu], True{}}, Rnm{[u], False{}})

def dm_rnm.hit(+ar: O.Arena, +u: U32, c: H.I64) -> Rnm:
  dm_rnm.hit.go(dm_rnm.term(ar, u, c), u)

def dm_rnm.go(+ar: O.Arena, us: List<&2, U32>, +c: H.I64, +acc: Rnm) -> Rnm:
  match us:
    case Nil{}: acc
    case u <> t:
      +h = dm_rnm.hit(ar, u, c)
      dm_rnm.go(ar, t, c, Rnm{List.append(&2, U32, Rnm.xs(acc), Rnm.xs(h)),
                              Bool.or(Rnm.changed(h), Rnm.changed(acc))})

# `(usum(new_xs) + const) % y` -- divandmod.py:33
def dm_rnm.answer(+ar: O.Arena, xs: List<&2, U32>, c: Maybe<&2, U32>, y: U32) -> O.Found:
  +s = O.UOp.usum(ar, xs)
  +cc = dm_point.const(O.Found.ar(s), dm_ival(c))
  +a = O.UOp.new(O.Found.ar(cc), O.OpsADD{}, [O.Found.i(s), O.Found.i(cc)], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(a), O.OpsMOD{}, [O.Found.i(a), y], O.ANone{}, O.TNone{})

def dm_rnm.put(+ar: O.Arena, +x: U32, y: U32, cv: U32) -> Maybe<&2, O.Found>:
  +r = dm_rnm.go(ar, dm_rnm.terms(ar, x), H.i64_of_i32(cv), Rnm{Nil{}, False{}})
  H.if_lazy(&2, Maybe<&2, O.Found>, Rnm.changed(r),
    z => Some{dm_rnm.answer(ar, Rnm.xs(r), dm_rnm.const(ar, x), y)},
    z => None{})

def dm_rnm(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  +x = dm_src(ar, d, 0)
  +y = dm_src(ar, d, 1)
  +cy = dm_val(ar, y)
  H.if_lazy(&2, Maybe<&2, O.Found>,
    Bool.and(O.eq_op(dm_op(ar, d), O.OpsMOD{}), Bool.and(Maybe.is_some(&2, U32, cy), U32.is_gt(dm_ival(cy), 0))),
    z => dm_rnm.put(ar, x, y, dm_ival(cy)),
    z => None{})

# ---- `exact division keeps the structure of x` -- divandmod.py:35-36 -----------------
def dm_pc.cv(m: Maybe<&1, O.Const>) -> U32:
  H.when_some(&1, &2, O.Const, U32, m, v => dm_ival(dm_val.of(v)), 0)

def dm_cd.isconst(+ar: O.Arena, +y: U32) -> Bool:
  O.eq_op(dm_op(ar, y), O.OpsCONST{})

def dm_cd.cval(+ar: O.Arena, +y: U32) -> U32:
  H.lo32(O.UOp.const_factor(O.Arena.budget(ar), ar, y))

def dm_cd.ok2(isconst: Bool, +c: U32) -> Bool:
  Bool.and(isconst, Bool.and(Bool.not(H.i32_is_neg(c)), Bool.not(U32.is_zero(c))))

# `x_peeled.divides(c)` and the floor quotient of the peeled constant, added back.
def dm_ex.quot(+ar: O.Arena, +px: U32, +c: U32) -> Maybe<&2, O.Found>:
  +d = O.UOp.divides(O.Arena.budget(ar), ar, H.i64_of_i32(c), px)
  Bool.pick(Maybe<&2, O.Found>, O.Dv.ok(d), Some{O.Dv.f(d)}, None{})

def dm_ex.answer(+q: O.Found, +cv: U32, +c: U32) -> O.Found:
  +cc = O.UOp.new(O.Found.ar(q), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(dm_floordiv(cv, c))}}, O.TNone{})
  O.UOp.new(O.Found.ar(cc), O.OpsADD{}, [O.Found.i(q), O.Found.i(cc)], O.ANone{}, O.TNone{})

def dm_ex.arm(+ar: O.Arena, +d: U32, +x: U32, +y: U32) -> Maybe<&2, O.Found>:
  +c = dm_cd.cval(ar, y)
  +cv = dm_pc.cv(O.UOp.pop_const_val(ar, x, O.OpsADD{}))
  +q = dm_ex.quot(ar, O.UOp.pop_const_node(ar, x, O.OpsADD{}), c)
  H.if_lazy(&2, Maybe<&2, O.Found>,
    Bool.and(O.eq_op(dm_op(ar, d), O.OpsDIV{}), dm_cd.ok2(dm_cd.isconst(ar, y), c)),
    z => H.when_some(&2, &2, O.Found, Maybe<&2, O.Found>, q,
      qq => Some{dm_ex.answer(qq, cv, c)}, None{}),
    z => None{})

# the zero every accumulated remainder starts from, and its sum -- divandmod.py:47-49
def dm_fr.zero(+ar: O.Arena) -> O.Found:
  dm_point.const(ar, 0)

def dm_fr.sum.go(+l: List<&2, U32>, +acc: O.Found) -> O.Found:
  match l:
    case Nil{}: acc
    case h <> t: dm_fr.sum.go(t, O.UOp.new(O.Found.ar(acc), O.OpsADD{}, [O.Found.i(acc), h], O.ANone{}, O.TNone{}))

def dm_fr.sum(+ar: O.Arena, l: List<&2, U32>) -> O.Found:
  dm_fr.sum.go(l, dm_fr.zero(ar))

# ---- `fold_divmod_congruence` -- divandmod.py:42-49 ----------------------------------
type Cgx is Data:
  Cgx{c: U32, cv: U32, n: U32, ismod: Bool}

def Cgx.c(x: Cgx) -> U32:
  match x:
    case Cgx{c, cv, n, ismod}: c

def Cgx.cv(x: Cgx) -> U32:
  match x:
    case Cgx{c, cv, n, ismod}: cv

def Cgx.n(x: Cgx) -> U32:
  match x:
    case Cgx{c, cv, n, ismod}: n

def Cgx.ismod(x: Cgx) -> Bool:
  match x:
    case Cgx{c, cv, n, ismod}: ismod

# `zip(*decomp)` SPLITS INTO TWO LISTS: the divided terms and their factors.
type Cg is Data:
  Cg{ar: O.Arena, terms: List<&2, U32>, fs: List<&2, U32>, ok: Bool}

def Cg.ar(x: Cg) -> O.Arena:
  match x:
    case Cg{ar, terms, fs, ok}: ar

def Cg.terms(x: Cg) -> List<&2, U32>:
  match x:
    case Cg{ar, terms, fs, ok}: terms

def Cg.fs(x: Cg) -> List<&2, U32>:
  match x:
    case Cg{ar, terms, fs, ok}: fs

def Cg.ok(x: Cg) -> Bool:
  match x:
    case Cg{ar, terms, fs, ok}: ok

def dm_cg.empty(+ar: O.Arena) -> Cg:
  Cg{ar, Nil{}, Nil{}, True{}}

# divandmod.py:39. A term that does not divide turns `ok` off and the locus then
# answers None; the arena it reports is the divided term's in both arms.
def dm_cg.dec.go(+us: List<&2, U32>, +ar: O.Arena, +acc: Cg) -> Cg:
  match us:
    case Nil{}: acc
    case u <> t:
      +f = H.lo32(O.UOp.const_factor(O.Arena.budget(ar), ar, u))
      +d = O.UOp.divides(O.Arena.budget(ar), ar, H.i64_of_i32(f), u)
      +n = Bool.pick(Cg, O.Dv.ok(d),
        Cg{O.Found.ar(O.Dv.f(d)), List.append(&2, U32, Cg.terms(acc), [O.Found.i(O.Dv.f(d))]),
            List.append(&2, U32, Cg.fs(acc), [f]), Cg.ok(acc)},
        Cg{O.Found.ar(O.Dv.f(d)), Cg.terms(acc), Cg.fs(acc), False{}})
      dm_cg.dec.go(t, O.Found.ar(O.Dv.f(d)), n)

# `r = f % c`, and the tie that makes a two-term sum land on one multiple.
def dm_cg.rem_of(+c: U32, +f: U32) -> U32:
  dm_floormod(f, c)

def dm_cg.choice(set: Bool, two: Bool, +r: U32, +c: U32) -> U32:
  H.if_lazy(&2, U32, set, z => U32.sub(r, c),
    z => H.if_lazy(&2, U32, two, z => r,
      z => H.if_lazy(&2, U32, U32.is_lt(U32.mul(r, 2), c), z => r, z => U32.sub(r, c))))

def dm_cg.mulc(+ar: O.Arena, +k: U32, +v: U32) -> O.Found:
  +ck = dm_point.const(ar, k)
  O.UOp.new(O.Found.ar(ck), O.OpsMUL{}, [O.Found.i(ck), v], O.ANone{}, O.TNone{})

def dm_cg.quot_term(+ar: O.Arena, +f: U32, +r: U32, +c: U32, +v: U32) -> O.Found:
  dm_cg.mulc(ar, dm_floordiv(U32.sub(f, r), c), v)

def dm_cg.add(+acc: U32, +m: O.Found) -> O.Found:
  O.UOp.new(O.Found.ar(m), O.OpsADD{}, [acc, O.Found.i(m)], O.ANone{}, O.TNone{})

type Cgs is Data:
  Cgs{ar: O.Arena, rem: U32, ms: List<&2, U32>, ok: Bool}

def Cgs.ar(x: Cgs) -> O.Arena:
  match x:
    case Cgs{ar, rem, ms, ok}: ar

def Cgs.rem(x: Cgs) -> U32:
  match x:
    case Cgs{ar, rem, ms, ok}: rem

def Cgs.ms(x: Cgs) -> List<&2, U32>:
  match x:
    case Cgs{ar, rem, ms, ok}: ms

def Cgs.ok(x: Cgs) -> Bool:
  match x:
    case Cgs{ar, rem, ms, ok}: ok

# divandmod.py:47 -- the zero the fold starts from is the CONST, and the arena it
# grew is the one the accumulated remainder carries.
def dm_cg.zero(+ar: O.Arena) -> Cgs:
  +z = dm_point.const(ar, 0)
  Cgs{O.Found.ar(z), O.Found.i(z), Nil{}, True{}}

# A mask's bits choose one of the three candidates per term; `set` and `two` reach
# the `ok` test as well, so a discarded candidate still poisons the leaf count.
def dm_cg.step.go(+t: U32, +f: U32, +r: U32, set: Bool, two: Bool, +acc: Cgs, +ctx: Cgx) -> Cgs:
  +mv = dm_cg.mulc(Cgs.ar(acc), r, t)
  +s = dm_cg.add(Cgs.rem(acc), mv)
  +mq = dm_cg.quot_term(O.Found.ar(s), f, r, Cgx.c(ctx), t)
  Cgs{O.Found.ar(mq), O.Found.i(s), List.append(&2, U32, Cgs.ms(acc), [O.Found.i(mq)]),
      Bool.and(Cgs.ok(acc), Bool.or(Bool.not(set), two))}

def dm_cg.mask.go(+fs: List<&2, U32>, +ts: List<&2, U32>, +acc: Cgs, +mask: U32, +bit: U32, +ctx: Cgx) -> Maybe<&2, Cgs>:
  match fs:
    case Nil{}: Some{acc}
    case f <> ft:
      match ts:
        case Nil{}: None{}
        case t <> ts2:
          +r = dm_cg.rem_of(Cgx.c(ctx), f)
          +two = Bool.or(U32.is_eq(Cgx.n(ctx), 1), U32.is_eq(U32.mul(r, 2), Cgx.c(ctx)))
          +set = U32.is_ne(U32.and(mask, bit), 0)
          +ch = dm_cg.choice(set, two, r, Cgx.c(ctx))
          dm_cg.mask.go(ft, ts2, dm_cg.step.go(t, f, ch, set, two, acc, ctx), mask, U32.shr(bit), ctx)

type Cgb is Data:
  Cgb{ok: Bool, qmin: U32, qmax: U32}

def Cgb.ok(x: Cgb) -> Bool:
  match x:
    case Cgb{ok, qmin, qmax}: ok

def Cgb.qmin(x: Cgb) -> U32:
  match x:
    case Cgb{ok, qmin, qmax}: qmin

def Cgb.qmax(x: Cgb) -> U32:
  match x:
    case Cgb{ok, qmin, qmax}: qmax

def dm_cg.ctx(+c: U32, +cv: U32, +n: U32, ismod: Bool) -> Cgx:
  Cgx{c, cv, n, ismod}

def dm_cg.bnd_of(b: F.Bnd) -> Maybe<&2, U32>:
  match b:
    case F.BndInt{neg, mag}: Some{H.lo32(H.i64_neg(neg, mag))}
    case _: None{}

def dm_cg.bnd(m: Maybe<&2, F.Bnd>) -> Maybe<&2, U32>:
  Maybe.bind(&2, F.Bnd, U32, m, dm_cg.bnd_of)

# `rem.vmin//c == rem.vmax//c` -- divandmod.py:47. BOTH bounds must be known for
# the answer to be a multiple at all; a missing one is `0` and fails `ok`.
def dm_cg.bounds(+ar: O.Arena, +rem: U32, +c: U32) -> Cgb:
  +fx = F.folded(ar)
  +bt = F.mm.sweep(F.Folded.ar(fx), F.Folded.t(fx))
  +lo = dm_cg.bnd(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, rem))))
  +hi = dm_cg.bnd(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, rem))))
  Cgb{Bool.and(Maybe.is_some(&2, U32, lo), Maybe.is_some(&2, U32, hi)),
      dm_floordiv(dm_ival(lo), c), dm_floordiv(dm_ival(hi), c)}

def dm_cg.same(+b: Cgb) -> Bool:
  U32.is_eq(Cgb.qmin(b), Cgb.qmax(b))

# `rem - rem.vmin//c*c` (divandmod.py:48), built as `rem + (qmin*c) * -1`
def dm_cg.answer.mod(+rem: O.Found, +qmin: U32, +c: U32) -> O.Found:
  +ck = dm_point.const(O.Found.ar(rem), U32.mul(qmin, c))
  +cn = dm_point.const(O.Found.ar(ck), H.lo32(H.i64_neg(True{}, H.i64_of_i32(1))))
  +m = O.UOp.new(O.Found.ar(cn), O.OpsMUL{}, [O.Found.i(ck), O.Found.i(cn)], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(m), O.OpsADD{}, [O.Found.i(rem), O.Found.i(m)], O.ANone{}, O.TNone{})

# divandmod.py:49 -- `sum(sum(ms) for masked) // c + const//c + rem.vmin//c`
def dm_cg.answer.div(+acc: Cgs, +qmin: U32, +ctx: Cgx) -> O.Found:
  +s = dm_fr.sum(Cgs.ar(acc), Cgs.ms(acc))
  +cc = dm_point.const(O.Found.ar(s), dm_floordiv(Cgx.cv(ctx), Cgx.c(ctx)))
  +a = O.UOp.new(O.Found.ar(cc), O.OpsADD{}, [O.Found.i(s), O.Found.i(cc)], O.ANone{}, O.TNone{})
  +cq = dm_point.const(O.Found.ar(a), qmin)
  O.UOp.new(O.Found.ar(cq), O.OpsADD{}, [O.Found.i(a), O.Found.i(cq)], O.ANone{}, O.TNone{})

def dm_cg.leaf(+acc: Cgs, +ctx: Cgx) -> Maybe<&2, O.Found>:
  +cv = dm_point.const(Cgs.ar(acc), dm_floormod(Cgx.cv(ctx), Cgx.c(ctx)))
  +rem = dm_cg.add(Cgs.rem(acc), cv)
  +b = dm_cg.bounds(O.Found.ar(rem), O.Found.i(rem), Cgx.c(ctx))
  H.if_lazy(&2, Maybe<&2, O.Found>, Bool.and(Cgb.ok(b), dm_cg.same(b)),
    z => Some{H.if_lazy(&2, O.Found, Cgx.ismod(ctx),
      z => dm_cg.answer.mod(rem, Cgb.qmin(b), Cgx.c(ctx)),
      z => dm_cg.answer.div(acc, Cgb.qmin(b), ctx))},
    z => None{})

def dm_cg.eval.some(+na: Cgs, +ctx: Cgx) -> Maybe<&2, O.Found>:
  H.if_lazy(&2, Maybe<&2, O.Found>, Cgs.ok(na), z => dm_cg.leaf(na, ctx), z => None{})

def dm_cg.eval(n: Maybe<&2, Cgs>, +ctx: Cgx) -> Maybe<&2, O.Found>:
  H.when_some(&2, &2, Cgs, Maybe<&2, O.Found>, n, na => dm_cg.eval.some(na, ctx), None{})

def dm_cg.masks.go(+fuel: Nat, +acc: List<&2, U32>, +m: U32) -> List<&2, U32>:
  match fuel:
    case 0n: acc
    case 1n++p: dm_cg.masks.go(p, List.append(&2, U32, acc, [m]), U32.add(m, 1))

# (divandmod.py:46) AND A LATER HIT MUST NOT REPLACE IT: `Maybe.or` keeps the first.
def dm_cg.prod.go(+ms: List<&2, U32>, +bit0: U32, +fs: List<&2, U32>, +ts: List<&2, U32>, +acc: Cgs,
  +hit: Maybe<&2, O.Found>, +ctx: Cgx) -> Maybe<&2, O.Found>:
  match ms:
    case Nil{}: hit
    case m <> mt:
      dm_cg.prod.go(mt, bit0, fs, ts, acc,
        Maybe.or(&2, O.Found, hit, dm_cg.eval(dm_cg.mask.go(fs, ts, acc, m, bit0, ctx), ctx)), ctx)

def dm_cg.prod(+n: U32, +fs: List<&2, U32>, +ts: List<&2, U32>, +acc: Cgs, +ctx: Cgx) -> Maybe<&2, O.Found>:
  +limit = U32.shln(1, U32.to_nat(n))
  dm_cg.prod.go(dm_cg.masks.go(U32.to_nat(limit), Nil{}, 0), U32.shr(limit), fs, ts, acc, None{}, ctx)

def dm_cg.arm.go(+ar: O.Arena, +d: U32, +x: U32, +y: U32, +c: U32) -> Maybe<&2, O.Found>:
  +us = dm_rnm.terms(ar, x)
  +acc = dm_cg.dec.go(us, ar, dm_cg.empty(ar))
  +n = U32.from_nat(List.length(&2, U32, Cg.terms(acc)))
  +ctx = dm_cg.ctx(c, dm_pc.cv(O.UOp.pop_const_val(ar, x, O.OpsADD{})), n,
                   O.eq_op(dm_op(ar, d), O.OpsMOD{}))
  H.if_lazy(&2, Maybe<&2, O.Found>, Cg.ok(acc),
    z => dm_cg.prod(n, Cg.fs(acc), Cg.terms(acc), dm_cg.zero(Cg.ar(acc)), ctx),
    z => None{})

def dm_cg.arm(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  +y = dm_src(ar, d, 1)
  +c = dm_cd.cval(ar, y)
  H.if_lazy(&2, Maybe<&2, O.Found>, dm_cd.ok2(dm_cd.isconst(ar, y), c),
    z => dm_cg.arm.go(ar, d, dm_src(ar, d, 0), y, c),
    z => None{})

# ---- `divide_by_gcd` -- divandmod.py:72-77.  `x//y -> (x//gcd)//(y//gcd)` ------------
def dm_dg.gcd(+ar: O.Arena, +num: U32, +den: U32) -> O.Found:
  O.UOp.gcd(ar, List.append(&2, U32, O.UOp.split_uop(O.Arena.budget(ar), ar, num, O.OpsADD{}), [den]))

def dm_dg.quo(+ar: O.Arena, +n: U32, +g: U32) -> Maybe<&2, O.Found>:
  +d = O.UOp.divide_exact(ar, n, g)
  Bool.pick(Maybe<&2, O.Found>, O.Dq.ok(d), Some{O.Dq.f(d)}, None{})

# `ret*gcd` -- divandmod.py:76 -- is the MOD's second multiplication, and it is
# skipped when the op is a DIV.
def dm_dg.mul(+ret: O.Found, +g: U32, ismod: Bool) -> O.Found:
  H.if_lazy(&2, O.Found, ismod,
    z => O.UOp.new(O.Found.ar(ret), O.OpsMUL{}, [O.Found.i(ret), g], O.ANone{}, O.TNone{}),
    z => ret)

def dm_dg.pair(+a: O.Found, +b: O.Found, op: O.Op) -> O.Found:
  O.UOp.new(O.Found.ar(a), op, [O.Found.i(a), O.Found.i(b)], O.ANone{}, O.TNone{})

def dm_dg.ret(+ar: O.Arena, +num: U32, +den: U32, +g: O.Found, +ismod: Bool) -> Maybe<&2, O.Found>:
  +gi = O.Found.i(g)
  +op = Bool.pick(O.Op, ismod, O.OpsMOD{}, O.OpsDIV{})
  H.when_some(&2, &2, O.Found, Maybe<&2, O.Found>, dm_dg.quo(ar, num, gi),
    a => H.when_some(&2, &2, O.Found, Maybe<&2, O.Found>, dm_dg.quo(ar, den, gi),
      b => Some{dm_dg.mul(dm_dg.pair(a, b, op), gi, ismod)},
      None{}),
    None{})

def dm_dg.arm(+ar: O.Arena, +d: U32, +g: O.Found, ismod: Bool) -> Maybe<&2, O.Found>:
  +one = Bool.and(O.eq_op(dm_op(ar, O.Found.i(g)), O.OpsCONST{}), U32.is_eq(dm_ival(dm_val(ar, O.Found.i(g))), 1))
  H.if_lazy(&2, Maybe<&2, O.Found>, one, z => None{},
    z => dm_dg.ret(ar, dm_src(ar, d, 0), dm_src(ar, d, 1), g, ismod))

# ---- `factor_remainder` -- divandmod.py:78-91.  `(d*x+y)//d -> x+y//d` --------------
type Fr is Data:
  Fr{ar: O.Arena, quo: List<&2, U32>, rem: List<&2, U32>}

def Fr.ar(x: Fr) -> O.Arena:
  match x:
    case Fr{ar, quo, rem}: ar

def Fr.quo(x: Fr) -> List<&2, U32>:
  match x:
    case Fr{ar, quo, rem}: quo

def Fr.rem(x: Fr) -> List<&2, U32>:
  match x:
    case Fr{ar, quo, rem}: rem

# divandmod.py:84-85 -- `d * (c//y)` for a DIV, `d * (c%y)` for a MOD.
def dm_fr.scale(+ar: O.Arena, +d: O.Found, cc: H.I64) -> O.Found:
  +ck = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{cc}}, O.TNone{})
  O.UOp.new(O.Found.ar(ck), O.OpsMUL{}, [O.Found.i(d), O.Found.i(ck)], O.ANone{}, O.TNone{})

def dm_fr.quo_of(+ar: O.Arena, +d: O.Found, +c: H.I64, +y: H.I64, isdiv: Bool) -> O.Found:
  H.if_lazy(&2, O.Found, isdiv,
    z => dm_fr.scale(ar, d, H.i64_div(c, y)),
    z => dm_fr.zero(ar))

def dm_fr.rem_of(+ar: O.Arena, +d: O.Found, +c: H.I64, +y: H.I64) -> O.Found:
  dm_fr.scale(ar, d, H.i64_mod(c, y))

def dm_fr.rem(+ar: O.Arena, +acc: Fr, u: U32) -> Fr:
  Fr{ar, Fr.quo(acc), List.append(&2, U32, Fr.rem(acc), [u])}

def dm_fr.term.quo(+q: O.Found, +acc: Fr) -> Fr:
  Fr{O.Found.ar(q), List.append(&2, U32, Fr.quo(acc), [O.Found.i(q)]), Fr.rem(acc)}

# divandmod.py:81-87, in Python's order: the exact quotient, then the constant test,
# then `c % y == c`, then `divides`.
def dm_fr.term.split(+ar: O.Arena, +d: O.Found, +yv: H.I64, +isdiv: Bool, +acc: Fr, +cf: H.I64) -> Fr:
  +q = dm_fr.quo_of(ar, d, cf, yv, isdiv)
  +r = dm_fr.rem_of(O.Found.ar(q), d, cf, yv)
  Fr{O.Found.ar(r), List.append(&2, U32, Fr.quo(acc), [O.Found.i(q)]),
     List.append(&2, U32, Fr.rem(acc), [O.Found.i(r)])}

def dm_fr.term.hit(+ar: O.Arena, +u: U32, +yv: H.I64, +isdiv: Bool, +acc: Fr, +cf: H.I64) -> Fr:
  +d = O.UOp.divides(O.Arena.budget(ar), ar, cf, u)
  H.if_lazy(&2, Fr, O.Dv.ok(d),
    z => dm_fr.term.split(O.Found.ar(O.Dv.f(d)), O.Dv.f(d), yv, isdiv, acc, cf),
    z => dm_fr.rem(ar, acc, u))

def dm_fr.term.const(+ar: O.Arena, +u: U32, +yv: H.I64, +isdiv: Bool, +acc: Fr) -> Fr:
  +cf = O.UOp.const_factor(O.Arena.budget(ar), ar, u)
  H.if_lazy(&2, Fr, Cmp.is_eq(H.i64_cmp(H.i64_mod(cf, yv), cf)),
    z => dm_fr.rem(ar, acc, u),
    z => dm_fr.term.hit(ar, u, yv, isdiv, acc, cf))

def dm_fr.term.go(+ar: O.Arena, +u: U32, +y: U32, +yv: H.I64, +isconst: Bool, +isdiv: Bool, +acc: Fr) -> Fr:
  +dq = O.UOp.divide_exact(ar, u, y)
  H.if_lazy(&2, Fr, O.Dq.ok(dq),
    z => dm_fr.term.quo(O.Dq.f(dq), acc),
    z => H.if_lazy(&2, Fr, isconst,
      z => dm_fr.term.const(ar, u, yv, isdiv, acc),
      z => dm_fr.rem(ar, acc, u)))

def dm_fr.go(+us: List<&2, U32>, +y: U32, +yv: H.I64, +isconst: Bool, +isdiv: Bool, +acc: Fr) -> Fr:
  match us:
    case Nil{}: acc
    case u <> t:
      dm_fr.go(t, y, yv, isconst, isdiv, dm_fr.term.go(Fr.ar(acc), u, y, yv, isconst, isdiv, acc))

# A NEGATIVE BOUND ON EITHER SIDE IS A REFUSAL: `y.vmin<0 or x.vmin<0` -- divandmod.py:79.
def dm_fr.neg_at(b: F.Bnd) -> Bool:
  match b:
    case F.BndInt{neg, mag}: neg
    case _: False{}

def dm_fr.bnd(+ar: O.Arena, +u: U32, f: F.Bnd2 -> F.Bnd) -> Bool:
  +fx = F.folded(ar)
  +bt = F.mm.sweep(F.Folded.ar(fx), F.Folded.t(fx))
  H.when_some(&2, &2, F.Bnd, Bool, Maybe.map(&2, F.Bnd2, F.Bnd, f, F.MBr.b(F.BTable.get(bt, u))), dm_fr.neg_at, False{})

def dm_fr.answer.div(+nx: O.Found, +quo: List<&2, U32>, y: U32) -> O.Found:
  +q = dm_fr.sum(O.Found.ar(nx), quo)
  +dv = O.UOp.new(O.Found.ar(q), O.OpsDIV{}, [O.Found.i(nx), y], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(dv), O.OpsADD{}, [O.Found.i(dv), O.Found.i(q)], O.ANone{}, O.TNone{})

def dm_fr.answer(+ar: O.Arena, +nx: O.Found, +quo: List<&2, U32>, +y: U32, isdiv: Bool) -> Maybe<&2, O.Found>:
  H.if_lazy(&2, Maybe<&2, O.Found>, isdiv,
    z => Some{dm_fr.answer.div(nx, quo, y)},
    z => Some{O.UOp.new(ar, O.OpsMOD{}, [O.Found.i(nx), y], O.ANone{}, O.TNone{})})

# `sum(rem)+x.const_like(0)` (divandmod.py:89) -- and a negative bound on the SUM
# refuses the arm, so the sum is built before the test.
def dm_fr.arm.sum(+ar: O.Arena, +quo: List<&2, U32>, +y: U32, +isdiv: Bool, +acc: Fr) -> Maybe<&2, O.Found>:
  +s = dm_fr.sum(Fr.ar(acc), Fr.rem(acc))
  +z = dm_fr.zero(O.Found.ar(s))
  +nx = O.UOp.new(O.Found.ar(z), O.OpsADD{}, [O.Found.i(s), O.Found.i(z)], O.ANone{}, O.TNone{})
  H.if_lazy(&2, Maybe<&2, O.Found>, dm_fr.bnd(O.Found.ar(nx), O.Found.i(nx), F.Bnd2.lo),
    z => None{},
    z => dm_fr.answer(O.Found.ar(nx), nx, quo, y, isdiv))

def dm_fr.arm.go(+ar: O.Arena, +d: U32, +x: U32, +y: U32) -> Maybe<&2, O.Found>:
  +isdiv = O.eq_op(dm_op(ar, d), O.OpsDIV{})
  +acc = dm_fr.go(O.UOp.split_uop(O.Arena.budget(ar), ar, x, O.OpsADD{}), y,
                  O.UOp.const_factor(O.Arena.budget(ar), ar, y),
                  O.eq_op(dm_op(ar, y), O.OpsCONST{}), isdiv, Fr{ar, Nil{}, Nil{}})
  H.if_lazy(&2, Maybe<&2, O.Found>, Bool.not(List.is_empty(&2, U32, Fr.quo(acc))),
    z => dm_fr.arm.sum(ar, Fr.quo(acc), y, isdiv, acc),
    z => None{})

def dm_fr.arm(+ar: O.Arena, +d: U32, +x: U32, +y: U32) -> Maybe<&2, O.Found>:
  H.if_lazy(&2, Maybe<&2, O.Found>,
    Bool.or(dm_fr.bnd(ar, x, F.Bnd2.lo), dm_fr.bnd(ar, y, F.Bnd2.lo)),
    z => None{},
    z => dm_fr.arm.go(ar, d, x, y))

# ---- `y.vmin==y.vmax==0` -- divandmod.py:11 ------------------------------------------
def dm_zero.range(r: Maybe<&2, O.PyRange>) -> Bool:
  match r:
    case Some{O.PyRange{lo, hi}}: Bool.and(U32.is_zero(H.lo32(lo)), U32.is_zero(H.lo32(hi)))
    case None{}: False{}

def dm_zero.param(arg: O.Arg) -> Bool:
  match arg:
    case O.AParam{pa}: dm_zero.range(O.ParamArg.vmin_vmax(pa))
    case _: False{}

def dm_zero.op(op: O.Op, arg: O.Arg) -> Bool:
  match op:
    case O.OpsCONST{}: U32.is_zero(dm_ival(dm_val.arg(arg)))
    case O.OpsPARAM{}: dm_zero.param(arg)
    case _: False{}

def dm_zero(+ar: O.Arena, +d: U32) -> Bool:
  +s = dm_src(ar, d, 1)
  dm_zero.op(dm_op(ar, s), dm_arg(ar, s))

# ---- the seven arms, first `Some` wins -----------------------------------------------
def fold_divmod_general.go(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  +x = dm_src(ar, d, 0)
  +y = dm_src(ar, d, 1)
  +g = dm_dg.gcd(ar, x, y)
  +ga = O.Found.ar(g)
  +gi = O.Found.i(g)
  Maybe.or(&2, O.Found, dm_point(ar, d),
    Maybe.or(&2, O.Found, dm_nd.arm(ar, d),
      Maybe.or(&2, O.Found, dm_rnm(ar, d),
        Maybe.or(&2, O.Found, dm_ex.arm(ar, d, x, y),
          Maybe.or(&2, O.Found, dm_cg.arm(ar, d),
            Maybe.or(&2, O.Found, dm_dg.arm(ga, d, g, O.eq_op(dm_op(ar, d), O.OpsMOD{})),
              dm_fr.arm(ga, d, x, y)))))))

def fold_divmod_general(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  H.if_lazy(&2, Maybe<&2, O.Found>, dm_zero(ar, d), z => None{}, z => fold_divmod_general.go(ar, d))

# ---- the weak-dtype arm and the two matcher entries it needs -------------------------
# `dtypes.weakint` is `UPat.var("x", dtypes.weakint)` at divandmod.py:103.
def dm_weak(+fx: F.Folded, u: U32) -> Bool:
  D.md_weakint(D.md_dt(fx, u))

def dm_weak_side(u: U32, ar: O.Arena, tb: F.Table) -> Bool:
  D.md_weakint(Maybe.default(&2, S.Dt, F.fold.dt(ar, tb, u), S.void()))

# ---- the two fast-inline rules -- divandmod.py:98-103 --------------------------------
def dm_which(+ar: O.Arena, +add: U32) -> U32:
  +s0 = Bool.and(O.eq_op(dm_op(ar, dm_src(ar, add, 0)), O.OpsDIV{}), dm_has(ar, dm_src(ar, add, 0), 1))
  +s1 = Bool.and(O.eq_op(dm_op(ar, dm_src(ar, add, 1)), O.OpsDIV{}), dm_has(ar, dm_src(ar, add, 1), 1))
  H.if_lazy(&2, U32, s0, z => H.if_lazy(&2, U32, s1, z => 2, z => 0),
    z => H.if_lazy(&2, U32, s1, z => 1, z => 2))

# divandmod.py:98-100 -- `(x-cm)//d + cq` and `(x-cm)%d`, with the addend chosen by
# `which`: `ADD(A, B)` where A is the DIV takes B's own source.
def dm_1.pick(s0: U32, s1: U32, which: U32) -> U32:
  match which:
    case 1: s0
    case _: s1

def dm_cval(+ar: O.Arena, +add: U32, which: U32) -> U32:
  dm_ival(dm_val(ar, dm_1.pick(dm_src(ar, add, 1), dm_src(ar, add, 0), which)))

def dm_cside(+ar: O.Arena, +add: U32) -> U32:
  +s0 = dm_has(ar, dm_src(ar, add, 0), 0)
  +s1 = dm_has(ar, dm_src(ar, add, 1), 0)
  H.if_lazy(&2, U32, s0, z => H.if_lazy(&2, U32, s1, z => 2, z => 0),
    z => H.if_lazy(&2, U32, s1, z => 1, z => 2))

def dm_1.div(+ar: O.Arena, +s: O.Found, d: U32, cq: U32) -> O.Found:
  +q = O.UOp.new(ar, O.OpsDIV{}, [O.Found.i(s), d], O.ANone{}, O.TNone{})
  +cqc = dm_point.const(O.Found.ar(q), cq)
  O.UOp.new(O.Found.ar(cqc), O.OpsADD{}, [O.Found.i(q), O.Found.i(cqc)], O.ANone{}, O.TNone{})

def dm_1.finish(+ar: O.Arena, +op: O.Op, x: U32, +d: U32, +cm: U32, +cq: U32) -> O.Found:
  +cmc = dm_point.const(ar, cm)
  +s = O.UOp.new(O.Found.ar(cmc), O.OpsADD{}, [x, O.Found.i(cmc)], O.ANone{}, O.TNone{})
  H.if_lazy(&2, O.Found, O.eq_op(op, O.OpsDIV{}),
    z => dm_1.div(ar, s, d, cq),
    z => O.UOp.new(O.Found.ar(s), O.OpsMOD{}, [O.Found.i(s), d], O.ANone{}, O.TNone{}))

def dm_1.make(+ar: O.Arena, op: O.Op, d: U32, +add: U32, which: U32, cm: U32, cq: U32) -> O.Found:
  dm_1.finish(ar, op, dm_1.pick(dm_src(ar, add, 0), dm_src(ar, add, 1), which), d, cm, cq)

def dm_1.pat(+ar: O.Arena, +d: U32, +add: U32, which: U32, weak: Bool, self: U32) -> Bool:
  Bool.and(dm_isn2(ar, self), Bool.and(Maybe.is_some(&2, U32, dm_val(ar, d)),
    Bool.and(O.eq_op(dm_op(ar, add), O.OpsADD{}),
      Bool.and(dm_isn2(ar, add), Bool.and(U32.is_lt(which, 2), weak)))))

def dm_1.put(+fx: F.Folded, +self: U32, +add: U32, +which: U32) -> Maybe<&2, O.Found>:
  +ar = F.Folded.ar(fx)
  +d = dm_src(ar, self, 1)
  +dv = dm_ival(dm_val(ar, d))
  +cv = dm_cval(ar, add, which)
  +cm = dm_floormod(cv, dv)
  +ok = Bool.and(dm_1.pat(ar, d, add, which, dm_weak_side(dm_1.pick(dm_src(ar, add, 0), dm_src(ar, add, 1), which), ar, F.Folded.t(fx)), self),
                 Bool.not(Bool.or(U32.is_zero(dv), U32.is_eq(cm, cv))))
  H.if_lazy(&2, Maybe<&2, O.Found>, ok,
    z => Some{dm_1.make(ar, dm_op(ar, self), d, add, which, cm, dm_floordiv(cv, dv))},
    z => None{})

def dm_1(+fx: F.Folded, +self: U32) -> Maybe<&2, O.Found>:
  +add = dm_src(F.Folded.ar(fx), self, 0)
  dm_1.put(fx, self, add, dm_cside(F.Folded.ar(fx), add))

# divandmod.py:101 -- `(x + a*c) // (c*d)` for `x // (c*d)` whose quotient is a DIV of
# a two-source ADD; `which` names which ADD source is the quotient.
def dm_0.build(+ar: O.Arena, q: U32, a: U32, +c: U32, d: U32) -> O.Found:
  +ac = O.UOp.new(ar, O.OpsMUL{}, [a, c], O.ANone{}, O.TNone{})
  +s = O.UOp.new(O.Found.ar(ac), O.OpsADD{}, [dm_src(ar, q, 0), O.Found.i(ac)], O.ANone{}, O.TNone{})
  +cd = O.UOp.new(O.Found.ar(s), O.OpsMUL{}, [c, d], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(cd), O.OpsDIV{}, [O.Found.i(s), O.Found.i(cd)], O.ANone{}, O.TNone{})

def dm_0.make(+ar: O.Arena, +d: U32, +add: U32, which: U32) -> O.Found:
  +s0 = dm_src(ar, add, 0)
  +s1 = dm_src(ar, add, 1)
  H.if_lazy(&2, O.Found, U32.is_zero(which),
    z => dm_0.build(ar, s0, s1, dm_src(ar, s0, 1), d),
    z => dm_0.build(ar, s1, s0, dm_src(ar, s1, 1), d))

def dm_0.pat(+ar: O.Arena, +d: U32, +add: U32, which: U32, op: Bool, self: U32) -> Bool:
  Bool.and(op, Bool.and(dm_isn2(ar, self), Bool.and(Maybe.is_some(&2, U32, dm_val(ar, d)),
    Bool.and(O.eq_op(dm_op(ar, add), O.OpsADD{}), Bool.and(dm_isn2(ar, add), U32.is_lt(which, 2))))))

def dm_0(+fx: F.Folded, +self: U32) -> Maybe<&2, O.Found>:
  +ar = F.Folded.ar(fx)
  +add = dm_src(ar, self, 0)
  +d = dm_src(ar, self, 1)
  +which = dm_which(ar, add)
  +ok = Bool.and(dm_0.pat(ar, d, add, which, O.eq_op(dm_op(ar, self), O.OpsDIV{}), self),
                 dm_pos(dm_ival(dm_val(ar, d))))
  H.if_lazy(&2, Maybe<&2, O.Found>, ok, z => Some{dm_0.make(ar, d, add, which)}, z => None{})

def dm_2(+fx: F.Folded, +self: U32) -> Maybe<&2, O.Found>:
  H.if_lazy(&2, Maybe<&2, O.Found>, dm_weak(fx, self),
    z => fold_divmod_general(F.Folded.ar(fx), self),
    z => None{})

# ---- the matcher ----------------------------------------------------------------------
def dm_table() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{0, [O.OpsDIV{}], [O.OpsADD{}, O.OpsCONST{}]},                       # 101
             O.PMEntry{1, [O.OpsDIV{}, O.OpsMOD{}], [O.OpsADD{}, O.OpsCONST{}]},         # 103
             O.PMEntry{2, [O.OpsDIV{}, O.OpsMOD{}], Nil{}}]}                           # 108

def dm_fold.put(ar: O.Arena, +f: O.Found) -> Hit:
  Hit{O.Found.ar(f), O.Found.i(f), 1}

# `ret is not uop` -- divandmod.py:1610: the FIRST arm that fires ends the scan, and
# a hit at `on=1` keeps the node it already recorded.
def dm_fold(+acc: Hit, m: Maybe<&2, O.Found>) -> Hit:
  H.if_lazy(&2, Hit, U32.is_eq(Hit.on(acc), 1),
    z => acc,
    z => H.when_some(&2, &2, O.Found, Hit, m, f => dm_fold.put(Hit.ar(acc), f), Hit{Hit.ar(acc), 0, 0}))

def dm_apply(tag: U32, +fx: F.Folded, +self: U32, +acc: Hit) -> Hit:
  match tag:
    case 0: dm_fold(acc, dm_0(fx, self))
    case 1: dm_fold(acc, dm_1(fx, self))
    case 2: dm_fold(acc, dm_2(fx, self))
    case _: acc

def dm_try(+e: O.PMEntry, +fx: F.Folded, +self: U32, +acc: Hit) -> Hit:
  +ok = Bool.and(O.op_in(O.PMEntry.ops(e), dm_op(F.Folded.ar(fx), self)),
    O.pm_early(dm_table(), F.Folded.ar(fx), self, O.PMEntry.rej(e)))
  H.if_lazy(&2, Hit, ok, z => dm_apply(O.PMEntry.tag(e), fx, self, acc), z => acc)

def dm_scan(+todo: List<&2, O.PMEntry>, +fx: F.Folded, +self: U32, acc: Hit) -> Hit:
  match todo:
    case Nil{}: acc
    case e <> t: dm_scan(t, fx, self, dm_try(e, fx, self, acc))

# `PatternMatcher.rewrite` -- ops.py:1605. `ret is not uop` at ops.py:1610 is the
# `Hit.on` flag: a hit sets it, and `dm_fold` never replaces a hit.
def div_and_mod_symbolic(+fx: F.Folded, self: U32) -> Hit:
  dm_scan(O.PMEntrys.es(dm_table()), fx, self, miss(F.Folded.ar(fx)))

# ---- the renderers the gates read ----------------------------------------------------
def dm_show(+v: U32) -> String:
  H.if_lazy(&2, String, H.i32_is_neg(v), z => String.concat(["-", U32.show(H.i32_neg(v))]), z => U32.show(v))

def dm_lab.arg(arg: O.Arg, k: String) -> String:
  match arg:
    case O.AParam{pa}: H.when_some(&2, &1, String, String, O.ParamArg.name(pa), s => String.concat(["P", s]), k)
    case _: k

def dm_lab.op(op: O.Op, arg: O.Arg, k: String) -> String:
  match op:
    case O.OpsCONST{}: String.concat([k, "(", dm_show(dm_ival(dm_val.arg(arg))), ")"])
    case _: dm_lab.arg(arg, k)

def dm_lab(+ar: O.Arena, +u: U32) -> String:
  +op = dm_op(ar, u)
  dm_lab.op(op, dm_arg(ar, u), O.Ops.name(op))

def dm_sh1(+ar: O.Arena, +u: U32) -> String:
  H.if_lazy(&2, String, U32.is_zero(dm_nsrc(ar, u)), z => dm_lab(ar, u),
    z => String.concat([dm_lab(ar, u), "(", dm_lab(ar, dm_src(ar, u, 0)), ",", dm_lab(ar, dm_src(ar, u, 1)), ")"]))

def dm_sh2(+ar: O.Arena, +u: U32) -> String:
  H.if_lazy(&2, String, U32.is_zero(dm_nsrc(ar, u)), z => dm_lab(ar, u),
    z => String.concat([dm_lab(ar, u), "(", dm_sh1(ar, dm_src(ar, u, 0)), ",", dm_sh1(ar, dm_src(ar, u, 1)), ")"]))

def dm_rejlen(n: U32) -> U32:
  H.when_some(&2, &2, O.PMEntry, U32, List.get(&2, O.PMEntry, O.PMEntrys.es(dm_table()), U32.to_nat(n)),
    e => U32.from_nat(List.length(&2, O.Op, O.PMEntry.rej(e))), 0)

def dm_param(dt: S.Dt, nm: String) -> O.ParamArg:
  O.ParamArg{0, dt, Some{O.PyRange{H.i64_of_i32(0), H.i64_of_i32(100)}}, Some{nm}, S.AGlobal{},
             None{}, False{}, None{}, None{}, False{}, None{}, None{}}
