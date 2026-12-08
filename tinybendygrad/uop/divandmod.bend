#      (ops.py:1037) AND A SIZED NODE's `const_like` IS AN `EXPAND`.  SO THE

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./ops.bend as O
import ./fold.bend as F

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

def dm_val.go(v: O.Const) -> Maybe<&2, U32>:
  match v:
    case O.CInt{i}: Some{H.lo32(i)}
    case _: None{}

def dm_val.arg(arg: O.Arg) -> Maybe<&2, U32>:
  match arg:
    case O.APy{v}: dm_val.go(v)
    case _: None{}

def dm_val(ar: O.Arena, u: U32) -> Maybe<&2, U32>:
  dm_val.arg(O.Node.arg(O.Arena.node(ar, u)))

def dm_has.go(v: U32) -> Bool:
  match v:
    case _: True{}

def dm_has(m: Maybe<&2, U32>) -> Bool:
  match m:
    case Some{v}: dm_has.go(v)
    case None{}: False{}

def dm_ival.go(m: Maybe<&2, U32>, k: U32) -> U32:
  match m:
    case Some{v}: v
    case None{}: k

def dm_ival(m: Maybe<&2, U32>) -> U32:
  dm_ival.go(m, 0)

def dm_floordiv.exact(exact: Bool, q: U32) -> U32:
  match exact:
    case True{}: q
    case False{}: U32.add(q, 1)

def dm_floordiv.trunc(neg: Bool, exact: Bool, q: U32) -> U32:
  match neg:
    case True{}: H.i32_neg(dm_floordiv.exact(exact, q))
    case False{}: q

def dm_floordiv.put(zero: Bool, neg: Bool, exact: Bool, ax: U32, ay: U32) -> U32:
  match zero:
    case True{}: 0
    case _: dm_floordiv.trunc(neg, exact, U32.div(ax, ay))

def dm_floordiv.exact2(ax: U32, ay: U32) -> Bool:
  U32.is_zero(U32.mod(ax, ay))
def dm_floordiv(+x: U32, +y: U32) -> U32:
  dm_floordiv.put(U32.is_zero(y), H.cdiv_sign(x, y),
                  dm_floordiv.exact2(H.i32_abs(H.i32_is_neg(x), x), H.i32_abs(H.i32_is_neg(y), y)),
                  H.i32_abs(H.i32_is_neg(x), x), H.i32_abs(H.i32_is_neg(y), y))

def dm_floormod(+x: U32, +y: U32) -> U32:
  U32.sub(x, U32.mul(dm_floordiv(x, y), y))

def dm_pos(+v: U32) -> Bool:
  Bool.and(Bool.not(H.i32_is_neg(v)), Bool.not(U32.is_zero(v)))

def dm_isn2(ar: O.Arena, u: U32) -> Bool:
  U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u)))), 2)

def dm_is_quot(+ar: O.Arena, +s: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, s)), O.OpsDIV{}), dm_has(dm_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(1)), 0))))

def dm_which.go(s0: Bool, s1: Bool) -> U32:
  match s0 s1:
    case True{} False{}: 0
    case False{} True{}: 1
    case _ _: 2

def dm_which(+ar: O.Arena, +add: U32) -> U32:
  dm_which.go(dm_is_quot(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, add)), U32.to_nat(0)), 0)), dm_is_quot(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, add)), U32.to_nat(1)), 0)))

# `dtypes.weakint` -- `UPat.var("x", dtypes.weakint)` at divandmod.py:103 and the
def dm_weak.cls(c: S.Cls) -> Bool:
  match c:
    case S.CWeakInt{}: True{}
    case _: False{}

def dm_weak.dt(m: Maybe<&2, S.Dt>) -> Bool:
  match m:
    case Some{d}: dm_weak.cls(S.Dt.cls(d))
    case None{}: False{}

def dm_weak(+fx: F.Folded, u: U32) -> Bool:
  dm_weak.dt(F.fold.dt(F.Folded.ar(fx), F.Folded.t(fx), u))

# `fold_divmod_general` -- divandmod.py:8, in Python's order. The other 60 lines

# `y.vmin==y.vmax==0` -- divandmod.py:11. A PARAM's range is a `PyRange{lo,hi}` of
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
  dm_zero.op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0))), O.Node.arg(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0))))

# `x//y is constant` -- divandmod.py:12, and the arm is EXACT rather than
def dm_point.sub(ar: O.Arena, x: U32, y: U32, q: U32) -> O.Found:
  +qc = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(q)}}, O.TNone{})
  +m = O.UOp.new(O.Found.ar(qc), O.OpsMUL{}, [O.Found.i(qc), y], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(m), O.OpsSUB{}, [x, O.Found.i(m)], O.ANone{}, O.TNone{})

def dm_point.body(ar: O.Arena, op: O.Op, x: U32, y: U32, q: U32) -> O.Found:
  match op:
    case O.OpsDIV{}: O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(q)}}, O.TNone{})
    case _: dm_point.sub(ar, x, y, q)

# divandmod.py:13, for CONST/CONST. `q` is the FLOOR quotient.
def dm_point.put(+ar: O.Arena, +d: U32, op: O.Op, q: U32) -> Maybe<&2, O.Found>:
  Some{dm_point.body(ar, op, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0), q)}

def dm_point.yes(ar: O.Arena, d: U32, op: O.Op, cx: Maybe<&2, U32>, cy: Maybe<&2, U32>, both: Bool) -> Maybe<&2, O.Found>:
  match both:
    case True{}: dm_point.put(ar, d, op, dm_floordiv(dm_ival(cx), dm_ival(cy)))
    case False{}: None{}

def dm_point.go(ar: O.Arena, d: U32, op: O.Op, +cx: Maybe<&2, U32>, +cy: Maybe<&2, U32>) -> Maybe<&2, O.Found>:
  dm_point.yes(ar, d, op, cx, cy, Bool.and(dm_has(cx), dm_has(cy)))

def dm_point(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  dm_point.go(ar, d, O.Node.op(O.Arena.node(ar, d)), dm_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0)), dm_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0)))

# `fold_divmod_general` (divandmod.py:8-91) has no such rule. With the field replaced by

def dm_first2.go(b: Maybe<&2, O.Found>, c: Maybe<&2, O.Found>) -> Maybe<&2, O.Found>:
  match b:
    case Some{f}: Some{f}
    case None{}: c

# `nested_div` -- divandmod.py:23-25.  `(x%(k*c))//c -> (x//c)%k`.

def dm_nd.divides.go(ok: Bool, +d: O.Dv) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{O.Dv.f(d)}
    case False{}: None{}

def dm_nd.divides(+ar: O.Arena, +x: U32, c: H.I64) -> Maybe<&2, O.Found>:
  +d = O.UOp.divides(O.Arena.budget(ar), ar, c, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(1)), 0))
  dm_nd.divides.go(O.Dv.ok(d), d)

def dm_nd.cval(+ar: O.Arena, y: U32) -> H.I64:
  O.UOp.const_factor(O.Arena.budget(ar), ar, y)

def dm_nd.pos.go(isconst: Bool, v: H.I64) -> Bool:
  match isconst:
    case True{}: Bool.not(H.i64_is_zero(v))
    case False{}: False{}

# AND THE QUOTIENT IS POSITIVE, AND IT IS `k.vmin > 0` (divandmod.py:23).
def dm_nd.pos(+k: O.Found) -> Bool:
  dm_nd.pos.go(O.eq_op(O.Node.op(O.Arena.node(O.Found.ar(k), O.Found.i(k))), O.OpsCONST{}),
               O.UOp.const_factor(O.Arena.budget(O.Found.ar(k)), O.Found.ar(k), O.Found.i(k)))

# AND THE ANSWER, AND IT IS `x.src[0] // y % k` (divandmod.py:23) -- A DIV
def dm_nd.answer(+ar: O.Arena, +x: U32, y: U32, +k: O.Found) -> O.Found:
  +q = O.UOp.new(O.Found.ar(k), O.OpsDIV{}, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0), y], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(q), O.OpsMOD{}, [O.Found.i(q), O.Found.i(k)], O.ANone{}, O.TNone{})

def dm_nd.arm.go4(pos: Bool, +k: O.Found, +ar: O.Arena, +d: U32, x: U32, y: U32) -> Maybe<&2, O.Found>:
  match pos:
    case True{}: Some{dm_nd.answer(O.Found.ar(k), x, y, k)}
    case False{}: None{}

def dm_nd.arm.go3(k: Maybe<&2, O.Found>, +ar: O.Arena, +d: U32, x: U32, y: U32) -> Maybe<&2, O.Found>:
  match k:
    case Some{+kk}: dm_nd.arm.go4(dm_nd.pos(kk), kk, ar, d, x, y)
    case None{}: None{}

def dm_nd.arm.go2(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  +x = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0)
  +y = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0)
  +k = dm_nd.divides(ar, x, dm_nd.cval(ar, y))
  dm_nd.arm.go3(k, ar, d, x, y)

def dm_nd.arm.go1(ismod: Bool, +ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  match ismod:
    case True{}: dm_nd.arm.go2(ar, d)
    case False{}: None{}

def dm_nd.arm.go(isdiv: Bool, ismod: Bool, +ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  match isdiv:
    case True{}: dm_nd.arm.go1(ismod, ar, d)
    case False{}: None{}

def dm_nd.arm(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  dm_nd.arm.go(O.eq_op(O.Node.op(O.Arena.node(ar, d)), O.OpsDIV{}),
               O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0))), O.OpsMOD{}),
               ar, d)

# `remove_nested_mod in sum` -- divandmod.py:27-35.  `(a%4 + b)%2 -> (a+b)%2`.

# (`divandmod.py:18`).
def dm_rnm.terms(+ar: O.Arena, x: U32) -> List<&2, U32>:
  +px = O.UOp.pop_const_node(ar, x, O.OpsADD{})
  O.UOp.split_uop(O.Arena.budget(ar), ar, px, O.OpsADD{})

# BECAUSE `divandmod.py:33` ADDS IT AND `divandmod.py:21` COMPARES IT WITH
def dm_rnm.const.go(m: Maybe<&1, O.Const>) -> Maybe<&2, U32>:
  match m:
    case Some{v}: dm_val.go(v)
    case None{}: None{}

def dm_rnm.const(+ar: O.Arena, x: U32) -> Maybe<&2, U32>:
  dm_rnm.const.go(O.UOp.pop_const_val(ar, x, O.OpsADD{}))

# AND `u.src[1].divides(c)` -- `divandmod.py:29` -- AND IT IS THE PORT's
def dm_rnm.divides(+ar: O.Arena, u: U32, c: H.I64) -> Bool:
  +d = O.UOp.divides(O.Arena.budget(ar), ar, c, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))
  O.Dv.ok(d)

# CHANGED (`divandmod.py:32`).
def dm_rnm.term.div.go(ok: Bool, +ar: O.Arena, u: U32) -> Maybe<&2, U32>:
  match ok:
    case True{}: Some{Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)}
    case False{}: None{}

def dm_rnm.term.div(+ar: O.Arena, +u: U32, c: H.I64) -> Maybe<&2, U32>:
  dm_rnm.term.div.go(dm_rnm.divides(ar, u, c), ar, u)

def dm_rnm.term(+ar: O.Arena, u: U32, c: H.I64, ismod: Bool) -> Maybe<&2, U32>:
  match ismod:
    case True{}: dm_rnm.term.div(ar, u, c)
    case False{}: None{}

type Rnm is Data:
  Rnm{xs: List<&2, U32>, changed: Bool}

def Rnm.xs(x: Rnm) -> List<&2, U32>:
  match x:
    case Rnm{xs, changed}: xs

def Rnm.changed(x: Rnm) -> Bool:
  match x:
    case Rnm{xs, changed}: changed

def dm_rnm.hit.go(m: Maybe<&2, U32>, u: U32) -> Rnm:
  match m:
    case Some{nu}: Rnm{[nu], True{}}
    case None{}: Rnm{[u], False{}}

def dm_rnm.hit(+ar: O.Arena, +u: U32, c: H.I64) -> Rnm:
  dm_rnm.hit.go(dm_rnm.term(ar, u, c, O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsMOD{})), u)

def dm_rnm.go(+ar: O.Arena, us: List<&2, U32>, +c: H.I64, +acc: Rnm) -> Rnm:
  match us:
    case Nil{}: acc
    case u <> t:
      +h = dm_rnm.hit(ar, u, c)
      dm_rnm.go(ar, t, c, Rnm{List.append(&2, U32, Rnm.xs(acc), Rnm.xs(h)),
                              Bool.or(Rnm.changed(h), Rnm.changed(acc))})

# AND THE ANSWER, `(usum(new_xs) + const) % y` -- `divandmod.py:33`.
def dm_rnm.const_of(+ar: O.Arena, const: Maybe<&2, U32>) -> O.Found:
  match const:
    case Some{v}: O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(v)}}, O.TNone{})
    case None{}: O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})

def dm_rnm.answer(+ar: O.Arena, xs: List<&2, U32>, const: Maybe<&2, U32>, y: U32) -> O.Found:
  +s = O.UOp.usum(ar, xs)
  +c = dm_rnm.const_of(O.Found.ar(s), const)
  +a = O.UOp.new(O.Found.ar(c), O.OpsADD{}, [O.Found.i(s), O.Found.i(c)], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(a), O.OpsMOD{}, [O.Found.i(a), y], O.ANone{}, O.TNone{})

def dm_rnm.put4(ch: Bool, +ar: O.Arena, r: Rnm, x: U32, y: U32) -> Maybe<&2, O.Found>:
  match ch:
    case True{}: Some{dm_rnm.answer(ar, Rnm.xs(r), dm_rnm.const(ar, x), y)}
    case False{}: None{}

def dm_rnm.put3(+ar: O.Arena, cv: U32, +x: U32, y: U32) -> Maybe<&2, O.Found>:
  +r = dm_rnm.go(ar, dm_rnm.terms(ar, x), H.i64_of_i32(cv), Rnm{Nil{}, False{}})
  dm_rnm.put4(Rnm.changed(r), ar, r, x, y)

def dm_rnm.put2.go(pos: Bool, +ar: O.Arena, cv: U32, x: U32, y: U32) -> Maybe<&2, O.Found>:
  match pos:
    case True{}: dm_rnm.put3(ar, cv, x, y)
    case False{}: None{}

def dm_rnm.put2(+ar: O.Arena, +d: U32, +cv: U32, +x: U32, y: U32) -> Maybe<&2, O.Found>:
  dm_rnm.put2.go(U32.is_gt(cv, 0), ar, cv, x, y)

def dm_rnm.put(+ar: O.Arena, +d: U32, op: O.Op, cy: Maybe<&2, U32>, x: U32, y: U32) -> Maybe<&2, O.Found>:
  match op:
    case O.OpsMOD{}:
      match cy:
        case Some{cv}: dm_rnm.put2(ar, d, cv, x, y)
        case None{}: None{}
    case _: None{}

def dm_rnm(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  dm_rnm.put(ar, d, O.Node.op(O.Arena.node(ar, d)), dm_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0)),
             Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0))

# `divide_by_gcd` -- divandmod.py:72-77.  `x//y -> (x//gcd)//(y//gcd)`.

def dm_dg_uops.go(+l: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match l:
    case Nil{}: acc
    case h <> t: dm_dg_uops.go(t, List.append(&2, U32, acc, [h]))

def dm_dg_uops(+ar: O.Arena, x: U32, y: U32) -> List<&2, U32>:
  dm_dg_uops.go(O.UOp.split_uop(O.Arena.budget(ar), ar, x, O.OpsADD{}),
               List.append(&2, U32, Nil{}, [y]))

def dm_dg_diag_uops(+ar: O.Arena, x: U32, y: U32) -> U32:
  U32.from_nat(List.length(&2, U32, dm_dg_uops(ar, x, y)))

def dm_dg_gcd(+ar: O.Arena, x: U32, y: U32) -> O.Found:
  O.UOp.gcd(ar, dm_dg_uops(ar, x, y))


# gcd.val==1)` (divandmod.py:74), AND THE PORT's OWN `dm_val` READS THE `CInt`
def dm_dg_is_one.go(isconst: Bool, v: Maybe<&2, U32>) -> Bool:
  match isconst:
    case True{}: U32.is_eq(dm_ival(v), 1)
    case False{}: False{}

def dm_dg_is_one(+ar: O.Arena, +g: U32) -> Bool:
  dm_dg_is_one.go(O.eq_op(O.Node.op(O.Arena.node(ar, g)), O.OpsCONST{}), dm_val(ar, g))

# DIVIDED EXACTLY" (ops.py:1038, "WE AREN'T SURE" ANSWER AND NOT AN ERROR).
def dm_dg_quo.go(d: O.Dq, ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{O.Dq.f(d)}
    case False{}: None{}

def dm_dg_quo(+ar: O.Arena, num: U32, g: U32) -> Maybe<&2, O.Found>:
  +d = O.UOp.divide_exact(ar, num, g)
  dm_dg_quo.go(d, O.Dq.ok(d))

def dm_dg_ret.put(+ar: O.Arena, ai: U32, b: Maybe<&2, O.Found>, op: O.Op) -> Maybe<&2, O.Found>:
  match b:
    case Some{fb}: Some{O.UOp.new(ar, op, [ai, O.Found.i(fb)], O.ANone{}, O.TNone{})}
    case None{}: None{}

def dm_dg_ret.go2(f: O.Found, b: Maybe<&2, O.Found>, op: O.Op) -> Maybe<&2, O.Found>:
  match f:
    case O.Found{ar, i}: dm_dg_ret.put(ar, i, b, op)

def dm_dg_ret.go(a: Maybe<&2, O.Found>, b: Maybe<&2, O.Found>, op: O.Op) -> Maybe<&2, O.Found>:
  match a:
    case Some{f}: dm_dg_ret.go2(f, b, op)
    case None{}: None{}

def dm_dg_ret(+ar: O.Arena, num: U32, den: U32, +g: U32, op: O.Op) -> Maybe<&2, O.Found>:
  dm_dg_ret.go(dm_dg_quo(ar, num, g), dm_dg_quo(ar, den, g), op)

# AND THE MOD's SECOND MULTIPLICATION, AND IT IS `ret*gcd` (divandmod.py:76).
def dm_dg_mul(+ar: O.Arena, +ret: O.Found, g: U32) -> O.Found:
  O.UOp.new(O.Found.ar(ret), O.OpsMUL{}, [O.Found.i(ret), g], O.ANone{}, O.TNone{})

def dm_dg_arm.mod(ismod: Bool, +ar: O.Arena, +ret: O.Found, g: U32) -> Maybe<&2, O.Found>:
  match ismod:
    case True{}: Some{dm_dg_mul(O.Found.ar(ret), ret, g)}
    case False{}: Some{ret}

def dm_dg_arm.hit2(+r: O.Found, ismod: Bool, +ar: O.Arena, g: U32) -> Maybe<&2, O.Found>:
  dm_dg_arm.mod(ismod, O.Found.ar(r), r, g)

def dm_dg_arm.hit(ret: Maybe<&2, O.Found>, ismod: Bool, +ar: O.Arena, g: U32) -> Maybe<&2, O.Found>:
  match ret:
    case Some{r}: dm_dg_arm.hit2(r, ismod, ar, g)
    case None{}: None{}

def dm_dg_arm.go(+ar: O.Arena, +d: U32, +g: O.Found, isone: Bool) -> Maybe<&2, O.Found>:
  match isone:
    case True{}: None{}
    case False{}:
      dm_dg_arm.hit(dm_dg_ret(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0), O.Found.i(g),
                             O.Node.op(O.Arena.node(ar, d))),
                    O.eq_op(O.Node.op(O.Arena.node(ar, d)), O.OpsMOD{}), ar, O.Found.i(g))

def dm_dg_arm(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  +g = dm_dg_gcd(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0))
  dm_dg_arm.go(O.Found.ar(g), d, g, dm_dg_is_one(O.Found.ar(g), O.Found.i(g)))

def dm_dg_arm.g(+ar: O.Arena, +d: U32, +g: O.Found) -> Maybe<&2, O.Found>:
  dm_dg_arm.go(O.Found.ar(g), d, g, dm_dg_is_one(O.Found.ar(g), O.Found.i(g)))

# `factor_remainder` -- divandmod.py:78-91.  `(d*x+y)//d -> x+y//d`.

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

# AND THE TERMS, AND IT IS `list(x.split_uop(Ops.ADD))` (divandmod.py:70) --
def dm_fr_terms.go(+l: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match l:
    case Nil{}: acc
    case h <> t: dm_fr_terms.go(t, List.append(&2, U32, acc, [h]))

def dm_fr_terms(+ar: O.Arena, x: U32) -> List<&2, U32>:
  dm_fr_terms.go(O.UOp.split_uop(O.Arena.budget(ar), ar, x, O.OpsADD{}), Nil{})

# `CONST 0` NODE THROUGH `ufix` (ops.py:579-580).
def dm_fr.sum.go(+l: List<&2, U32>, +acc: O.Found) -> O.Found:
  match l:
    case Nil{}: acc
    case h <> t: dm_fr.sum.go(t, O.UOp.new(O.Found.ar(acc), O.OpsADD{}, [O.Found.i(acc), h], O.ANone{}, O.TNone{}))

def dm_fr.sum.first(+l: List<&2, U32>, +z: O.Found) -> O.Found:
  match l:
    case Nil{}: z
    case h <> t: dm_fr.sum.go(t, O.UOp.new(O.Found.ar(z), O.OpsADD{}, [O.Found.i(z), h], O.ANone{}, O.TNone{}))

def dm_fr.sum(+ar: O.Arena, l: List<&2, U32>) -> O.Found:
  dm_fr.sum.first(l, O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{}))

# AND THE ZERO TERM, AND IT IS `x.const_like(0)` (divandmod.py:89) -- AND FOR A
def dm_fr.zero(+ar: O.Arena) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})

# (divandmod.py:85) -- A MULTIPLICATION -- AND THE FIRST DRAFT BUILT A
def dm_fr.quo_of.go(isdiv: Bool, +ar: O.Arena, +d: O.Dv, c: H.I64, +y: H.I64) -> O.Found:
  match isdiv:
    case True{}:
      +cc = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_div(c, y)}}, O.TNone{})
      O.UOp.new(O.Found.ar(cc), O.OpsMUL{}, [O.Found.i(O.Dv.f(d)), O.Found.i(cc)], O.ANone{}, O.TNone{})
    case False{}: dm_fr.zero(ar)

def dm_fr.quo_of(+ar: O.Arena, +d: O.Dv, c: H.I64, +y: H.I64, isdiv: Bool) -> O.Found:
  dm_fr.quo_of.go(isdiv, ar, d, c, y)

# (divandmod.py:84).
def dm_fr.rem_of(+ar: O.Arena, +d: O.Dv, c: H.I64, +y: H.I64) -> O.Found:
  +cc = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_mod(c, y)}}, O.TNone{})
  O.UOp.new(O.Found.ar(cc), O.OpsMUL{}, [O.Found.i(O.Dv.f(d)), O.Found.i(cc)], O.ANone{}, O.TNone{})

def dm_fr.term.go7(ok: Bool, +d: O.Dv, +ar: O.Arena, +u: U32, +y: U32, +yv: H.I64, +isdiv: Bool, +acc: Fr, +cf: H.I64) -> Fr:
  match ok:
    case True{}:
      +q = dm_fr.quo_of(ar, d, cf, yv, isdiv)
      +r = dm_fr.rem_of(O.Found.ar(q), d, cf, yv)
      Fr{O.Found.ar(r), List.append(&2, U32, Fr.quo(acc), [O.Found.i(q)]),
                       List.append(&2, U32, Fr.rem(acc), [O.Found.i(r)])}
    case False{}: Fr{ar, Fr.quo(acc), List.append(&2, U32, Fr.rem(acc), [u])}

def dm_fr.term.go6(+ar: O.Arena, +u: U32, +y: U32, +yv: H.I64, +isdiv: Bool, +acc: Fr, +cf: H.I64) -> Fr:
  +d = O.UOp.divides(O.Arena.budget(ar), ar, cf, u)
  dm_fr.term.go7(O.Dv.ok(d), d, O.Found.ar(O.Dv.f(d)), u, y, yv, isdiv, acc, cf)

def dm_fr.term.go5(equal: Bool, +ar: O.Arena, +u: U32, +y: U32, +yv: H.I64, +isdiv: Bool, +acc: Fr, +cf: H.I64) -> Fr:
  match equal:
    case True{}: Fr{ar, Fr.quo(acc), List.append(&2, U32, Fr.rem(acc), [u])}
    case False{}: dm_fr.term.go6(ar, u, y, yv, isdiv, acc, cf)

def dm_fr.term.go4(+ar: O.Arena, +u: U32, +y: U32, +yv: H.I64, +isdiv: Bool, +acc: Fr) -> Fr:
  +cf = O.UOp.const_factor(O.Arena.budget(ar), ar, u)
  dm_fr.term.go5(Cmp.is_eq(H.i64_cmp(H.i64_mod(cf, yv), cf)), ar, u, y, yv, isdiv, acc, cf)

def dm_fr.term.go3(+isconst: Bool, +ar: O.Arena, +u: U32, +y: U32, +yv: H.I64, +isdiv: Bool, +acc: Fr) -> Fr:
  match isconst:
    case True{}: dm_fr.term.go4(ar, u, y, yv, isdiv, acc)
    case False{}: Fr{ar, Fr.quo(acc), List.append(&2, U32, Fr.rem(acc), [u])}

def dm_fr.term.go2(ok: Bool, +dq: O.Dq, +ar: O.Arena, +u: U32, +y: U32, +yv: H.I64, +isconst: Bool, +isdiv: Bool, +acc: Fr) -> Fr:
  match ok:
    case True{}: Fr{ar, List.append(&2, U32, Fr.quo(acc), [O.Found.i(O.Dq.f(dq))]), Fr.rem(acc)}
    case False{}: dm_fr.term.go3(isconst, ar, u, y, yv, isdiv, acc)

def dm_fr.term.go(+ar: O.Arena, +u: U32, +y: U32, +yv: H.I64, +isconst: Bool, +isdiv: Bool, +acc: Fr) -> Fr:
  +dq = O.UOp.divide_exact(ar, u, y)
  dm_fr.term.go2(O.Dq.ok(dq), dq, O.Found.ar(O.Dq.f(dq)), u, y, yv, isconst, isdiv, acc)

def dm_fr.go(+us: List<&2, U32>, +y: U32, +yv: H.I64, +isconst: Bool, +isdiv: Bool, +acc: Fr) -> Fr:
  match us:
    case Nil{}: acc
    case u <> t:
      +n = dm_fr.term.go(Fr.ar(acc), u, y, yv, isconst, isdiv, acc)
      dm_fr.go(t, y, yv, isconst, isdiv, n)

# DIV (divandmod.py:91) -- AND THE `sum(quo)` IS NOT OPTIONAL, AND A FIRST
def dm_fr.answer.go(isdiv: Bool, +ar: O.Arena, +nx: O.Found, +quo: List<&2, U32>, y: U32) -> Maybe<&2, O.Found>:
  match isdiv:
    case True{}:
      +q = dm_fr.sum(O.Found.ar(nx), quo)
      +dv = O.UOp.new(O.Found.ar(q), O.OpsDIV{}, [O.Found.i(nx), y], O.ANone{}, O.TNone{})
      Some{O.UOp.new(O.Found.ar(dv), O.OpsADD{}, [O.Found.i(dv), O.Found.i(q)], O.ANone{}, O.TNone{})}
    case False{}:
      Some{O.UOp.new(O.Found.ar(nx), O.OpsMOD{}, [O.Found.i(nx), y], O.ANone{}, O.TNone{})}

def dm_fr.answer(+ar: O.Arena, +nx: O.Found, +quo: List<&2, U32>, y: U32, isdiv: Bool) -> Maybe<&2, O.Found>:
  dm_fr.answer.go(isdiv, ar, nx, quo, y)

def dm_fr.yval(+ar: O.Arena, y: U32) -> H.I64:
  O.UOp.const_factor(O.Arena.budget(ar), ar, y)

# AND THE `vmin` GUARD, AND IT IS `y.vmin<0 or x.vmin<0` (divandmod.py:79).
def dm_fr.neg3(b: F.Bnd) -> Bool:
  match b:
    case F.BndInt{neg, mag}: neg
    case _: False{}

def dm_fr.neg2(m: Maybe<&2, F.Bnd>) -> Bool:
  match m:
    case Some{b}: dm_fr.neg3(b)
    case None{}: False{}

def dm_fr.neg(+ar: O.Arena, u: U32) -> Bool:
  +fx = F.folded(ar)
  dm_fr.neg2(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(F.mm.sweep(F.Folded.ar(fx), F.Folded.t(fx)), u))))

# AND THE `new_x.vmin<0` GUARD (divandmod.py:90), AND IT IS OVER THE SUM,
def dm_fr.nxneg(+ar: O.Arena, +nx: O.Found) -> Bool:
  +fx = F.folded(O.Found.ar(nx))
  dm_fr.neg2(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(F.mm.sweep(F.Folded.ar(fx), F.Folded.t(fx)), O.Found.i(nx)))))

def dm_fr.arm4(neg: Bool, +ar: O.Arena, +d: U32, +acc: Fr, y: U32, +nx: O.Found) -> Maybe<&2, O.Found>:
  match neg:
    case True{}: None{}
    case False{}: dm_fr.answer(O.Found.ar(nx), nx, Fr.quo(acc), y, O.eq_op(O.Node.op(O.Arena.node(ar, d)), O.OpsDIV{}))

# AND THE `new_x` SUM, AND IT IS `sum(rem)+x.const_like(0)` (divandmod.py:89).
def dm_fr.arm3(+ar: O.Arena, +d: U32, +acc: Fr, y: U32, x: U32) -> Maybe<&2, O.Found>:
  +s = dm_fr.sum(Fr.ar(acc), Fr.rem(acc))
  +z = dm_fr.zero(O.Found.ar(s))
  +nx = O.UOp.new(O.Found.ar(z), O.OpsADD{}, [O.Found.i(s), O.Found.i(z)], O.ANone{}, O.TNone{})
  dm_fr.arm4(dm_fr.nxneg(O.Found.ar(nx), nx), ar, d, acc, y, nx)

def dm_fr.arm2(noquo: Bool, +ar: O.Arena, +d: U32, +acc: Fr, y: U32, x: U32) -> Maybe<&2, O.Found>:
  match noquo:
    case True{}: None{}
    case False{}: dm_fr.arm3(ar, d, acc, y, x)

def dm_fr.arm.go2(+ar: O.Arena, +d: U32, +x: U32, +y: U32) -> Maybe<&2, O.Found>:
  +yv = dm_fr.yval(ar, y)
  +isconst = O.eq_op(O.Node.op(O.Arena.node(ar, y)), O.OpsCONST{})
  +terms = dm_fr_terms(ar, x)
  +acc = dm_fr.go(terms, y, yv, isconst,
                  O.eq_op(O.Node.op(O.Arena.node(ar, d)), O.OpsDIV{}), Fr{ar, Nil{}, Nil{}})
  dm_fr.arm2(U32.is_zero(U32.from_nat(List.length(&2, U32, Fr.quo(acc)))), ar, d, acc, y, x)

def dm_fr.arm.go1(neg: Bool, +ar: O.Arena, +d: U32, x: U32, y: U32) -> Maybe<&2, O.Found>:
  match neg:
    case True{}: None{}
    case False{}: dm_fr.arm.go2(ar, d, x, y)

def dm_fr.arm.go(xneg: Bool, yneg: Bool, +ar: O.Arena, +d: U32, x: U32, y: U32) -> Maybe<&2, O.Found>:
  dm_fr.arm.go1(Bool.or(xneg, yneg), ar, d, x, y)

def dm_fr.arm(+ar: O.Arena, +d: U32, +x: U32, +y: U32) -> Maybe<&2, O.Found>:
  dm_fr.arm.go(dm_fr.neg(ar, x), dm_fr.neg(ar, y), ar, d, x, y)

# ---- THE CONSTANT DENOMINATOR -- divandmod.py:19-21.
def dm_cd.isconst(+ar: O.Arena, +y: U32) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(ar, y)), O.OpsCONST{})

def dm_cd.cval(+ar: O.Arena, +y: U32) -> U32:
  H.lo32(O.UOp.const_factor(O.Arena.budget(ar), ar, y))

def dm_cd.ok2(isconst: Bool, +c: U32) -> Bool:
  Bool.and(isconst, Bool.and(Bool.not(H.i32_is_neg(c)), Bool.not(U32.is_zero(c))))

def dm_cd.ok(+ar: O.Arena, +y: U32) -> Bool:
  dm_cd.ok2(dm_cd.isconst(ar, y), dm_cd.cval(ar, y))

# (divandmod.py:16) -- AND `UOp.pop_const_val` ANSWERS `None` WHEN NOTHING WAS
def dm_pc.cv.go(c: O.Const) -> U32:
  match c:
    case O.CInt{i}: H.lo32(i)
    case _: 0

def dm_pc.cv(m: Maybe<&1, O.Const>) -> U32:
  match m:
    case Some{c}: dm_pc.cv.go(c)
    case None{}: 0

# ---- `exact division keeps the structure of x` -- divandmod.py:35-36.
def dm_ex.quot.go(ok: Bool, +d: O.Dv) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{O.Dv.f(d)}
    case False{}: None{}

# AND THE QUOTIENT, AND IT IS `x_peeled.divides(c)` (divandmod.py:36) -- AND THE
def dm_ex.quot(+ar: O.Arena, +px: U32, +c: U32) -> Maybe<&2, O.Found>:
  +d = O.UOp.divides(O.Arena.budget(ar), ar, H.i64_of_i32(c), px)
  dm_ex.quot.go(O.Dv.ok(d), d)

def dm_ex.answer(+ar: O.Arena, +q: O.Found, +cv: U32, +c: U32) -> O.Found:
  +cc = O.UOp.new(O.Found.ar(q), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(dm_floordiv(cv, c))}}, O.TNone{})
  O.UOp.new(O.Found.ar(cc), O.OpsADD{}, [O.Found.i(q), O.Found.i(cc)], O.ANone{}, O.TNone{})

def dm_ex.arm.go2(q: Maybe<&2, O.Found>, +ar: O.Arena, +cv: U32, +c: U32) -> Maybe<&2, O.Found>:
  match q:
    case Some{+qq}: Some{dm_ex.answer(O.Found.ar(qq), qq, cv, c)}
    case None{}: None{}

def dm_ex.arm.go3(ok: Bool, q: Maybe<&2, O.Found>, +ar: O.Arena, +cv: U32, +c: U32) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: dm_ex.arm.go2(q, ar, cv, c)
    case False{}: None{}

def dm_ex.arm.go1(isdiv: Bool, ok: Bool, +ar: O.Arena, +px: U32, +cv: U32, +c: U32) -> Maybe<&2, O.Found>:
  match isdiv:
    case True{}: dm_ex.arm.go3(ok, dm_ex.quot(ar, px, c), ar, cv, c)
    case False{}: None{}

# `x.pop_const()` (divandmod.py:16) WHICH THE PORT HAS AS `UOp.pop_const_node`.
def dm_ex.arm(+ar: O.Arena, +d: U32, +x: U32, +y: U32) -> Maybe<&2, O.Found>:
  +c = dm_cd.cval(ar, y)
  +cv = dm_pc.cv(O.UOp.pop_const_val(ar, x, O.OpsADD{}))
  +px = O.UOp.pop_const_node(ar, x, O.OpsADD{})
  dm_ex.arm.go1(O.eq_op(O.Node.op(O.Arena.node(ar, d)), O.OpsDIV{}),
                dm_cd.ok2(dm_cd.isconst(ar, y), c), ar, px, cv, c)

# ---- `fold_divmod_congruence` -- divandmod.py:42-49, AND THE SHARED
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

def dm_cg.ctx(+c: U32, +cv: U32, +n: U32, ismod: Bool) -> Cgx:
  Cgx{c, cv, n, ismod}

# `zip(*decomp)` SPLITS IT INTO TWO LISTS (divandmod.py:39-40), AND THE PORT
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

# uops_no_const]` (divandmod.py:39) -- AND THE PORT's `UOp.divides` ANSWERS
def dm_cg.dec.step(ok: Bool, +d: O.Dv, +f: U32, +acc: Cg) -> Cg:
  match ok:
    case True{}: Cg{O.Found.ar(O.Dv.f(d)),
                   List.append(&2, U32, Cg.terms(acc), [O.Found.i(O.Dv.f(d))]),
                   List.append(&2, U32, Cg.fs(acc), [f]), Cg.ok(acc)}
    case False{}: Cg{O.Found.ar(O.Dv.f(d)), Cg.terms(acc), Cg.fs(acc), False{}}

def dm_cg.dec.go(+us: List<&2, U32>, +ar: O.Arena, +acc: Cg) -> Cg:
  match us:
    case Nil{}: acc
    case u <> t:
      +f = H.lo32(O.UOp.const_factor(O.Arena.budget(ar), ar, u))
      +d = O.UOp.divides(O.Arena.budget(ar), ar, H.i64_of_i32(f), u)
      +n = dm_cg.dec.step(O.Dv.ok(d), d, f, acc)
      dm_cg.dec.go(t, O.Found.ar(O.Dv.f(d)), n)

# AND THE REMAINDER, AND IT IS `r = f % c` (divandmod.py:45) -- AND IT IS
def dm_cg.rem_of(+c: U32, +f: U32) -> U32:
  dm_floormod(f, c)

# AND THE TIE, AND IT IS `r*2 == c` (divandmod.py:45).
def dm_cg.tie(+r: U32, +c: U32) -> Bool:
  U32.is_eq(U32.mul(r, 2), c)

# AND THE ONE TERM TEST, AND IT IS `len(terms)==1` (divandmod.py:45).
def dm_cg.one(+n: U32) -> Bool:
  U32.is_eq(n, 1)

# AND THE SINGLE CHOICE, AND IT IS `min(r, r-c, key=abs)` (divandmod.py:45) --
def dm_cg.pick.go(lt: Bool, +r: U32, +c: U32) -> U32:
  match lt:
    case True{}: r
    case False{}: U32.sub(r, c)

def dm_cg.pick(+r: U32, +c: U32) -> U32:
  dm_cg.pick.go(U32.is_lt(U32.mul(r, 2), c), r, c)

# ONE TERM (divandmod.py:45) -- AND THE PORT's ANSWER IS A BOOL AND NOT A
def dm_cg.two(+n: U32, +r: U32, +c: U32) -> Bool:
  Bool.or(dm_cg.one(n), dm_cg.tie(r, c))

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

# AND THE ZERO, AND IT IS PYTHON's `sum`'s INT `0` (divandmod.py:47) -- AND IT IS
def dm_cg.zero(+ar: O.Arena) -> Cgs:
  +z = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
  Cgs{O.Found.ar(z), O.Found.i(z), Nil{}, True{}}

# reverse=True)` -> `(y, self)` -> `lhs.alu(MUL, rhs)` (elementwise.py:299) --
def dm_cg.mulc(+ar: O.Arena, +k: U32, +v: U32) -> O.Found:
  +ck = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(k)}}, O.TNone{})
  O.UOp.new(O.Found.ar(ck), O.OpsMUL{}, [O.Found.i(ck), v], O.ANone{}, O.TNone{})

# (divandmod.py:49) -- AND IT IS A FLOOR DIVISION AND NOT A TRUNCATED ONE.
def dm_cg.quot_term(+ar: O.Arena, +f: U32, +r: U32, +c: U32, +v: U32) -> O.Found:
  dm_cg.mulc(ar, dm_floordiv(U32.sub(f, r), c), v)

# AND THE SUM SO FAR, AND IT IS PYTHON's `sum` (divandmod.py:47) WHICH STARTS
def dm_cg.add(+acc: U32, +m: O.Found) -> O.Found:
  O.UOp.new(O.Found.ar(m), O.OpsADD{}, [acc, O.Found.i(m)], O.ANone{}, O.TNone{})

# (divandmod.py:47) -- AND THE FOLD IS GIVEN THE `rem`'s OWN ARENA AND NOT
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

# AND THE TEST, AND IT IS `rem.vmin//c == rem.vmax//c` (divandmod.py:47) --
def dm_cg.same(+b: Cgb) -> Bool:
  U32.is_eq(Cgb.qmin(b), Cgb.qmax(b))

def dm_cg.bnd.go(b: F.Bnd) -> U32:
  match b:
    case F.BndInt{neg, mag}: H.lo32(H.i64_neg(neg, mag))
    case _: 0

type Cbv is Data:
  Cbv{has: Bool, v: U32}

def Cbv.has(x: Cbv) -> Bool:
  match x:
    case Cbv{has, v}: has

def Cbv.v(x: Cbv) -> U32:
  match x:
    case Cbv{has, v}: v

def dm_cg.bv(m: Maybe<&2, F.Bnd>) -> Cbv:
  match m:
    case Some{b}: Cbv{True{}, dm_cg.bnd.go(b)}
    case None{}: Cbv{False{}, 0}

def dm_cg.bounds(+ar: O.Arena, +rem: U32, +c: U32) -> Cgb:
  +fx = F.folded(ar)
  +bt = F.mm.sweep(F.Folded.ar(fx), F.Folded.t(fx))
  +lo = dm_cg.bv(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.lo, F.MBr.b(F.BTable.get(bt, rem))))
  +hi = dm_cg.bv(Maybe.map(&2, F.Bnd2, F.Bnd, F.Bnd2.hi, F.MBr.b(F.BTable.get(bt, rem))))
  Cgb{Bool.and(Cbv.has(lo), Cbv.has(hi)),
      dm_floordiv(Cbv.v(lo), c), dm_floordiv(Cbv.v(hi), c)}

# AND THE MOD ANSWER, AND IT IS `rem - rem.vmin//c*c` (divandmod.py:48) -- AND A
def dm_cg.answer.mod(+rem: O.Found, +qmin: U32, +c: U32) -> O.Found:
  +ck = O.UOp.new(O.Found.ar(rem), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(U32.mul(qmin, c))}}, O.TNone{})
  +cn = O.UOp.new(O.Found.ar(ck), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_neg(True{}, H.i64_of_i32(1))}}, O.TNone{})
  +m = O.UOp.new(O.Found.ar(cn), O.OpsMUL{}, [O.Found.i(ck), O.Found.i(cn)], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(m), O.OpsADD{}, [O.Found.i(rem), O.Found.i(m)], O.ANone{}, O.TNone{})

# terms)) + const//c + rem.vmin//c` (divandmod.py:49) -- AND THE SUM STARTS
def dm_cg.answer.div(+acc: Cgs, +qmin: U32, +ctx: Cgx) -> O.Found:
  +s = dm_fr.sum(Cgs.ar(acc), Cgs.ms(acc))
  +cc = O.UOp.new(O.Found.ar(s), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(dm_floordiv(Cgx.cv(ctx), Cgx.c(ctx)))}}, O.TNone{})
  +a = O.UOp.new(O.Found.ar(cc), O.OpsADD{}, [O.Found.i(s), O.Found.i(cc)], O.ANone{}, O.TNone{})
  +cq = O.UOp.new(O.Found.ar(a), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(qmin)}}, O.TNone{})
  O.UOp.new(O.Found.ar(cq), O.OpsADD{}, [O.Found.i(a), O.Found.i(cq)], O.ANone{}, O.TNone{})

# (divandmod.py:46-49) -- AND THE `rem` IS `sum(r*v for r,v in zip(rems,terms)) +
def dm_cg.leaf.go2(same: Bool, ismod: Bool, +b: Cgb, +acc: Cgs, +ctx: Cgx, +rem: O.Found) -> Maybe<&2, O.Found>:
  match same:
    case True{}:
      match ismod:
        case True{}: Some{dm_cg.answer.mod(rem, Cgb.qmin(b), Cgx.c(ctx))}
        case False{}: Some{dm_cg.answer.div(acc, Cgb.qmin(b), ctx)}
    case False{}: None{}

def dm_cg.leaf.go1(ok: Bool, same: Bool, ismod: Bool, +b: Cgb, +acc: Cgs, +ctx: Cgx, +rem: O.Found) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: dm_cg.leaf.go2(same, ismod, b, acc, ctx, rem)
    case False{}: None{}

def dm_cg.leaf(+acc: Cgs, +ctx: Cgx) -> Maybe<&2, O.Found>:
  +cv = O.UOp.new(Cgs.ar(acc), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(dm_floormod(Cgx.cv(ctx), Cgx.c(ctx)))}}, O.TNone{})
  +rem = O.UOp.new(O.Found.ar(cv), O.OpsADD{}, [Cgs.rem(acc), O.Found.i(cv)], O.ANone{}, O.TNone{})
  +b = dm_cg.bounds(O.Found.ar(rem), O.Found.i(rem), Cgx.c(ctx))
  dm_cg.leaf.go1(Cgb.ok(b), dm_cg.same(b), Cgx.ismod(ctx), b, acc, ctx, rem)

def dm_cg.choice(+set: Bool, +r: U32, +two: Bool, +c: U32) -> U32:
  match set:
    case True{}: U32.sub(r, c)
    case False{}:
      match two:
        case True{}: r
        case False{}: dm_cg.pick(r, c)

def dm_cg.maskok(set: Bool, two: Bool) -> Bool:
  Bool.or(Bool.not(set), two)

def dm_cg.step.go(+t: U32, +f: U32, +r: U32, set: Bool, two: Bool, +acc: Cgs, +ctx: Cgx) -> Cgs:
  +mv = dm_cg.mulc(Cgs.ar(acc), r, t)
  +s = dm_cg.add(Cgs.rem(acc), mv)
  +mq = dm_cg.quot_term(O.Found.ar(s), f, r, Cgx.c(ctx), t)
  Cgs{O.Found.ar(mq), O.Found.i(s), List.append(&2, U32, Cgs.ms(acc), [O.Found.i(mq)]),
      Bool.and(Cgs.ok(acc), dm_cg.maskok(set, two))}

def dm_cg.mask.go(+fs: List<&2, U32>, +ts: List<&2, U32>, +acc: Cgs, +mask: U32, +bit: U32, +ctx: Cgx) -> Maybe<&2, Cgs>:
  match fs:
    case Nil{}: Some{acc}
    case f <> ft:
      match ts:
        case Nil{}: None{}
        case t <> ts2:
          +r = dm_cg.rem_of(Cgx.c(ctx), f)
          +two = dm_cg.two(Cgx.n(ctx), r, Cgx.c(ctx))
          +set = U32.is_ne(U32.and(mask, bit), 0)
          +ch = dm_cg.choice(set, r, two, Cgx.c(ctx))
          +n = dm_cg.step.go(t, f, ch, set, two, acc, ctx)
          dm_cg.mask.go(ft, ts2, n, mask, U32.shr(bit), ctx)

def dm_cg.eval2(ok: Bool, +na: Cgs, +ctx: Cgx) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: dm_cg.leaf(na, ctx)
    case False{}: None{}

def dm_cg.eval(n: Maybe<&2, Cgs>, +ctx: Cgx) -> Maybe<&2, O.Found>:
  match n:
    case Some{+na}: dm_cg.eval2(Cgs.ok(na), na, ctx)
    case None{}: None{}

type Cgp is Data:
  Cgp{ar: O.Arena, hit: Maybe<&2, O.Found>}

def Cgp.hit(x: Cgp) -> Maybe<&2, O.Found>:
  match x:
    case Cgp{ar, hit}: hit

# (divandmod.py:46) -- AND A LATER HIT MUST NOT REPLACE IT.
def dm_cg.put2(+x: Cgp, +g: O.Found) -> Cgp:
  match x:
    case Cgp{ar, hit}:
      match hit:
        case Some{h}: x
        case None{}: Cgp{ar, Some{g}}

def dm_cg.put(a: Maybe<&2, O.Found>, +x: Cgp) -> Cgp:
  match a:
    case Some{g}: dm_cg.put2(x, g)
    case None{}: x

# (divandmod.py:46) -- AND THE FIRST FACTOR VARIES SLOWEST, AND THE ORDER
def dm_cg.masks.go(+fuel: Nat, +acc: List<&2, U32>, +m: U32) -> List<&2, U32>:
  match fuel:
    case 0n: acc
    case 1n++p: dm_cg.masks.go(p, List.append(&2, U32, acc, [m]), U32.add(m, 1))

def dm_cg.prod.go(+ms: List<&2, U32>, +bit0: U32, +fs: List<&2, U32>, +ts: List<&2, U32>, +acc: Cgs, +hit: Cgp, +ctx: Cgx) -> Cgp:
  match ms:
    case Nil{}: hit
    case m <> mt:
      +n = dm_cg.mask.go(fs, ts, acc, m, bit0, ctx)
      +a = dm_cg.eval(n, ctx)
      +hit2 = dm_cg.put(a, hit)
      dm_cg.prod.go(mt, bit0, fs, ts, acc, hit2, ctx)

def dm_cg.prod(+n: U32, +fs: List<&2, U32>, +ts: List<&2, U32>, +acc: Cgs, +ctx: Cgx) -> Maybe<&2, O.Found>:
  +limit = U32.shln(1, U32.to_nat(n))
  +bit0 = U32.shr(limit)
  +ms = dm_cg.masks.go(U32.to_nat(limit), Nil{}, 0)
  Cgp.hit(dm_cg.prod.go(ms, bit0, fs, ts, acc, Cgp{Cgs.ar(acc), None{}}, ctx))

def dm_cg.arm.go3(ok: Bool, +acc: Cg, +c: U32, +cv: U32, ismod: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}:
      +ctx = dm_cg.ctx(c, cv, U32.from_nat(List.length(&2, U32, Cg.terms(acc))), ismod)
      dm_cg.prod(U32.from_nat(List.length(&2, U32, Cg.terms(acc))), Cg.fs(acc), Cg.terms(acc),
                 dm_cg.zero(Cg.ar(acc)), ctx)
    case False{}: None{}

def dm_cg.arm.go2(+ar: O.Arena, +d: U32, +x: U32, +y: U32, +c: U32, +cv: U32) -> Maybe<&2, O.Found>:
  +us = dm_rnm.terms(ar, x)
  +acc = dm_cg.dec.go(us, ar, dm_cg.empty(ar))
  dm_cg.arm.go3(Cg.ok(acc), acc, c, cv, O.eq_op(O.Node.op(O.Arena.node(ar, d)), O.OpsMOD{}))

def dm_cg.arm.go1(ok: Bool, +ar: O.Arena, +d: U32, +x: U32, +y: U32, +c: U32) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: dm_cg.arm.go2(ar, d, x, y, c, dm_pc.cv(O.UOp.pop_const_val(ar, x, O.OpsADD{})))
    case False{}: None{}

def dm_cg.arm(+ar: O.Arena, +d: U32, +x: U32, +y: U32) -> Maybe<&2, O.Found>:
  +c = dm_cd.cval(ar, y)
  dm_cg.arm.go1(dm_cd.ok2(dm_cd.isconst(ar, y), c), ar, d, x, y, c)

# `fold_divmod_general` -- divandmod.py:8-96. The `raise` is line 11 and it comes
def fold_divmod_general.go(+ar: O.Arena, +d: U32, zero: Bool) -> Maybe<&2, O.Found>:
  match zero:
    case True{}: None{}
    case False{}:
      +g = dm_dg_gcd(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0))
      dm_first2.go(dm_point(ar, d),
                     dm_first2.go(dm_nd.arm(ar, d),
                       dm_first2.go(dm_rnm(ar, d),
                         dm_first2.go(dm_ex.arm(ar, d, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0)),
                           dm_first2.go(dm_cg.arm(ar, d, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0)),
                             dm_first2.go(dm_dg_arm.g(O.Found.ar(g), d, g),
                                         dm_fr.arm(O.Found.ar(g), d, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(g), d)), U32.to_nat(0)), 0),
                                                   Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(g), d)), U32.to_nat(1)), 0))))))))

def fold_divmod_general(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  fold_divmod_general.go(ar, d, dm_zero(ar, d))

#  1. Fast Inline Rules , rule 0 -- divandmod.py:101.
def dm_0.build(+ar: O.Arena, q: U32, a: U32, +c: U32, d: U32) -> O.Found:
  +ac = O.UOp.new(ar, O.OpsMUL{}, [a, c], O.ANone{}, O.TNone{})
  +s = O.UOp.new(O.Found.ar(ac), O.OpsADD{}, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, q)), U32.to_nat(0)), 0), O.Found.i(ac)], O.ANone{}, O.TNone{})
  +cd = O.UOp.new(O.Found.ar(s), O.OpsMUL{}, [c, d], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(cd), O.OpsDIV{}, [O.Found.i(s), O.Found.i(cd)], O.ANone{}, O.TNone{})

def dm_0.make.go(+ar: O.Arena, d: U32, +s0: U32, +s1: U32, which: U32) -> O.Found:
  match which:
    case 0: dm_0.build(ar, s0, s1, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s0)), U32.to_nat(1)), 0), d)
    case _: dm_0.build(ar, s1, s0, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s1)), U32.to_nat(1)), 0), d)

def dm_0.make(+ar: O.Arena, d: U32, +add: U32, which: U32) -> O.Found:
  dm_0.make.go(ar, d, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, add)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, add)), U32.to_nat(1)), 0), which)

def dm_0.pat.put(+ar: O.Arena, +d: U32, +add: U32, which: U32, op: Bool, self: U32) -> Bool:
  Bool.and(op, Bool.and(dm_isn2(ar, self), Bool.and(dm_has(dm_val(ar, d)),
    Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, add)), O.OpsADD{}), Bool.and(dm_isn2(ar, add), U32.is_lt(which, 2))))))

def dm_0.armed(ar: O.Arena, d: U32, add: U32, which: U32, ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dm_0.make(ar, d, add, which)}
    case False{}: None{}

def dm_0.go(+ar: O.Arena, +d: U32, +add: U32, +which: U32, op: Bool, self: U32) -> Maybe<&2, O.Found>:
  dm_0.armed(ar, d, add, which, Bool.and(dm_0.pat.put(ar, d, add, which, op, self), dm_pos(dm_ival(dm_val(ar, d)))))

def dm_0.put(+ar: O.Arena, +self: U32) -> Maybe<&2, O.Found>:
  dm_0.go(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0),
          dm_which(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)), O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsDIV{}), self)

def dm_0(fx: F.Folded, self: U32) -> Maybe<&2, O.Found>:
  dm_0.put(F.Folded.ar(fx), self)

#  1. Fast Inline Rules , rule 1 -- divandmod.py:98-100.
def dm_1.fd(ar: O.Arena, x: U32, d: U32, cm: U32, cq: U32) -> O.Found:
  +cmc = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(cm)}}, O.TNone{})
  +s = O.UOp.new(O.Found.ar(cmc), O.OpsADD{}, [x, O.Found.i(cmc)], O.ANone{}, O.TNone{})
  +q = O.UOp.new(O.Found.ar(s), O.OpsDIV{}, [O.Found.i(s), d], O.ANone{}, O.TNone{})
  +cqc = O.UOp.new(O.Found.ar(q), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(cq)}}, O.TNone{})
  O.UOp.new(O.Found.ar(cqc), O.OpsADD{}, [O.Found.i(q), O.Found.i(cqc)], O.ANone{}, O.TNone{})

def dm_1.fm(ar: O.Arena, x: U32, d: U32, cm: U32) -> O.Found:
  +cmc = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(cm)}}, O.TNone{})
  +s = O.UOp.new(O.Found.ar(cmc), O.OpsADD{}, [x, O.Found.i(cmc)], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(s), O.OpsMOD{}, [O.Found.i(s), d], O.ANone{}, O.TNone{})

def dm_1.finish(ar: O.Arena, op: O.Op, x: U32, d: U32, cm: U32, cq: U32) -> O.Found:
  match op:
    case O.OpsDIV{}: dm_1.fd(ar, x, d, cm, cq)
    case _: dm_1.fm(ar, x, d, cm)

def dm_1.pick(s0: U32, s1: U32, which: U32) -> U32:
  match which:
    case 1: s0
    case _: s1

def dm_cval(+ar: O.Arena, +add: U32, which: U32) -> U32:
  dm_ival(dm_val(ar, dm_1.pick(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, add)), U32.to_nat(1)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, add)), U32.to_nat(0)), 0), which)))

def dm_1.make(+ar: O.Arena, op: O.Op, d: U32, +add: U32, which: U32, cm: U32, cq: U32) -> O.Found:
  dm_1.finish(ar, op, dm_1.pick(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, add)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, add)), U32.to_nat(1)), 0), which), d, cm, cq)

def dm_cside.go(s0: Bool, s1: Bool) -> U32:
  match s0 s1:
    case True{} False{}: 0
    case False{} True{}: 1
    case _ _: 2

def dm_cside(+ar: O.Arena, +add: U32) -> U32:
  dm_cside.go(dm_has(dm_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, add)), U32.to_nat(0)), 0))), dm_has(dm_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, add)), U32.to_nat(1)), 0))))

def dm_1.pat.put(+ar: O.Arena, +d: U32, +add: U32, which: U32, weak: Bool, self: U32) -> Bool:
  Bool.and(dm_isn2(ar, self), Bool.and(dm_has(dm_val(ar, d)),
    Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, add)), O.OpsADD{}), Bool.and(dm_isn2(ar, add), Bool.and(U32.is_lt(which, 2), weak)))))

def dm_1.armed(ar: O.Arena, op: O.Op, d: U32, add: U32, which: U32, cm: U32, cq: U32, ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dm_1.make(ar, op, d, add, which, cm, cq)}
    case False{}: None{}

def dm_1.go2(+ar: O.Arena, op: O.Op, +d: U32, +add: U32, +which: U32, weak: Bool, self: U32, +dv: U32, +cv: U32) -> Maybe<&2, O.Found>:
  dm_1.armed(ar, op, d, add, which, dm_floormod(cv, dv), dm_floordiv(cv, dv),
             Bool.and(dm_1.pat.put(ar, d, add, which, weak, self),
                      Bool.not(Bool.or(U32.is_zero(dv), U32.is_eq(dm_floormod(cv, dv), cv)))))

def dm_1.go(+ar: O.Arena, op: O.Op, +d: U32, +add: U32, +which: U32, weak: Bool, self: U32) -> Maybe<&2, O.Found>:
  dm_1.go2(ar, op, d, add, which, weak, self, dm_ival(dm_val(ar, d)), dm_cval(ar, add, which))

def dm_weak_side(u: U32, ar: O.Arena, tb: F.Table) -> Bool:
  dm_weak.dt(F.fold.dt(ar, tb, u))

def dm_1.put2(+fx: F.Folded, +self: U32, +add: U32, +which: U32) -> Maybe<&2, O.Found>:
  dm_1.go(F.Folded.ar(fx), O.Node.op(O.Arena.node(F.Folded.ar(fx), self)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), self)), U32.to_nat(1)), 0),
          add, which, dm_weak_side(dm_1.pick(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), add)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), add)), U32.to_nat(1)), 0), which), F.Folded.ar(fx), F.Folded.t(fx)), self)

def dm_1.put(+fx: F.Folded, +self: U32) -> Maybe<&2, O.Found>:
  dm_1.put2(fx, self, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), self)), U32.to_nat(0)), 0), dm_cside(F.Folded.ar(fx), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), self)), U32.to_nat(0)), 0)))

def dm_1(fx: F.Folded, self: U32) -> Maybe<&2, O.Found>:
  dm_1.put(fx, self)

#  2. Slow Rules  -- divandmod.py:103, the one entry. The weakint conjunct is
def dm_2.armed(fx: F.Folded, self: U32, weak: Bool) -> Maybe<&2, O.Found>:
  match weak:
    case True{}: fold_divmod_general(F.Folded.ar(fx), self)
    case False{}: None{}

def dm_2.put(+fx: F.Folded, +self: U32) -> Maybe<&2, O.Found>:
  dm_2.armed(fx, self, dm_weak(fx, self))
def dm_2(fx: F.Folded, self: U32) -> Maybe<&2, O.Found>:
  dm_2.put(fx, self)

def dm_table() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{0, [O.OpsDIV{}], [O.OpsADD{}, O.OpsCONST{}]},                       # 101
             O.PMEntry{1, [O.OpsDIV{}, O.OpsMOD{}], [O.OpsADD{}, O.OpsCONST{}]},         # 103
             O.PMEntry{2, [O.OpsDIV{}, O.OpsMOD{}], Nil{}}]}                           # 108

def dm_fold.put(ar: O.Arena, +f: O.Found) -> Hit:
  Hit{O.Found.ar(f), O.Found.i(f), 1}

def dm_fold.new(ar: O.Arena, m: Maybe<&2, O.Found>) -> Hit:
  match m:
    case Some{f}: dm_fold.put(ar, f)
    case None{}: Hit{ar, 0, 0}

def dm_fold.go(on: U32, +acc: Hit, m: Maybe<&2, O.Found>) -> Hit:
  match on:
    case 1: acc
    case _: dm_fold.new(Hit.ar(acc), m)

def dm_fold(+acc: Hit, m: Maybe<&2, O.Found>) -> Hit:
  dm_fold.go(Hit.on(acc), acc, m)

def dm_apply.pick(tag: U32, +fx: F.Folded, +self: U32, +acc: Hit) -> Hit:
  match tag:
    case 0: dm_fold(acc, dm_0(fx, self))
    case 1: dm_fold(acc, dm_1(fx, self))
    case 2: dm_fold(acc, dm_2(fx, self))
    case _: acc

def dm_apply(tag: U32, +fx: F.Folded, +self: U32, +acc: Hit) -> Hit:
  dm_apply.pick(tag, fx, self, acc)

def dm_try.pick(ok: Bool, +fx: F.Folded, +self: U32, +acc: Hit, tag: U32) -> Hit:
  match ok:
    case True{}: dm_apply(tag, fx, self, acc)
    case False{}: acc

def dm_try(+e: O.PMEntry, +fx: F.Folded, +self: U32, +acc: Hit) -> Hit:
  dm_try.pick(Bool.and(O.op_in(O.PMEntry.ops(e), O.Node.op(O.Arena.node(F.Folded.ar(fx), self))),
                       O.pm_early(dm_table(), F.Folded.ar(fx), self, O.PMEntry.rej(e))),
              fx, self, acc, O.PMEntry.tag(e))

def dm_scan(+todo: List<&2, O.PMEntry>, +fx: F.Folded, +self: U32, acc: Hit) -> Hit:
  match todo:
    case Nil{}: acc
    case e <> t: dm_scan(t, fx, self, dm_try(e, fx, self, acc))

# `PatternMatcher.rewrite` -- ops.py:1605. `ret is not uop` at ops.py:1610 is the
def div_and_mod_symbolic(+fx: F.Folded, self: U32) -> Hit:
  dm_scan(O.PMEntrys.es(dm_table()), fx, self, miss(F.Folded.ar(fx)))

#   nrules=3       divandmod.py:93-104 is three entries. A COUNT.

def dm_show.go(neg: Bool, v: U32) -> String:
  match neg:
    case True{}: String.concat(["-", U32.show(H.i32_neg(v))])
    case False{}: U32.show(v)

def dm_show(+v: U32) -> String:
  dm_show.go(H.i32_is_neg(v), v)

def dm_lab.name(m: Maybe<&2, String>, k: String) -> String:
  match m:
    case Some{s}: String.concat(["P", s])
    case None{}: k

def dm_lab.put(arg: O.Arg, k: String) -> String:
  match arg:
    case O.AParam{pa}: dm_lab.name(O.ParamArg.name(pa), k)
    case _: k

def dm_lab.of(arg: O.Arg, k: String) -> String:
  dm_lab.put(arg, k)

def dm_lab.go(op: O.Op, arg: O.Arg, k: String) -> String:
  match op:
    case O.OpsCONST{}: String.concat([k, "(", dm_show(dm_ival(dm_val.arg(arg))), ")"])
    case _: dm_lab.of(arg, k)

def dm_lab(+ar: O.Arena, +u: U32) -> String:
  dm_lab.go(O.Node.op(O.Arena.node(ar, u)), O.Node.arg(O.Arena.node(ar, u)), O.Ops.name(O.Node.op(O.Arena.node(ar, u))))

def dm_sh1.go(+ar: O.Arena, u: U32, s0: U32, s1: U32, leaf: Bool) -> String:
  match leaf:
    case True{}: dm_lab(ar, u)
    case _: String.concat([dm_lab(ar, u), "(", dm_lab(ar, s0), ",", dm_lab(ar, s1), ")"])

def dm_sh1.put(+ar: O.Arena, +u: U32, s0: U32, s1: U32) -> String:
  dm_sh1.go(ar, u, s0, s1, U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))))

def dm_sh1(+ar: O.Arena, +u: U32) -> String:
  dm_sh1.put(ar, u, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))

def dm_sh2.go(+ar: O.Arena, u: U32, s0: U32, s1: U32, leaf: Bool) -> String:
  match leaf:
    case True{}: dm_lab(ar, u)
    case _: String.concat([dm_lab(ar, u), "(", dm_sh1(ar, s0), ",", dm_sh1(ar, s1), ")"])

def dm_sh2.put(+ar: O.Arena, +u: U32, s0: U32, s1: U32) -> String:
  dm_sh2.go(ar, u, s0, s1, U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))))

def dm_sh2(+ar: O.Arena, +u: U32) -> String:
  dm_sh2.put(ar, u, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))

def dm_rejlen.put(m: Maybe<&2, O.PMEntry>, k: U32) -> U32:
  match m:
    case Some{e}: U32.from_nat(List.length(&2, O.Op, O.PMEntry.rej(e)))
    case None{}: k

def dm_rejlen(n: U32) -> U32:
  dm_rejlen.put(List.get(&2, O.PMEntry, O.PMEntrys.es(dm_table()), U32.to_nat(n)), 0)

def dm_param.range(dt: S.Dt, nm: String, lo: U32, vmax: U32) -> O.ParamArg:
  O.ParamArg{0, dt, Some{O.PyRange{H.i64_of_i32(lo), H.i64_of_i32(vmax)}}, Some{nm}, S.AGlobal{}, None{}, False{}, None{}, None{}, False{}, None{}, None{}}
def dm_param(dt: S.Dt, nm: String) -> O.ParamArg:
  dm_param.range(dt, nm, 0, 100)


