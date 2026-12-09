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

def dm_ival(m: Maybe<&2, U32>) -> U32:
  Maybe.default(&2, U32, (m), (0))

def dm_floordiv(+x: U32, +y: U32) -> U32:
  H.if_lazy(&2, U32, (U32.is_zero(y)), w0 => 0, w0 => H.if_lazy(&2, U32, (H.cdiv_sign(x, y)), w1 => H.i32_neg(H.if_lazy(&2, U32, (U32.is_zero(U32.mod((H.i32_abs(H.i32_is_neg(x), x)), (H.i32_abs(H.i32_is_neg(y), y))))), w0 => (U32.div((H.i32_abs(H.i32_is_neg(x), x)), (H.i32_abs(H.i32_is_neg(y), y)))), w0 => U32.add((U32.div((H.i32_abs(H.i32_is_neg(x), x)), (H.i32_abs(H.i32_is_neg(y), y)))), 1))), w1 => (U32.div((H.i32_abs(H.i32_is_neg(x), x)), (H.i32_abs(H.i32_is_neg(y), y))))))

def dm_floormod(+x: U32, +y: U32) -> U32:
  U32.sub(x, U32.mul(dm_floordiv(x, y), y))

def dm_which.go(s0: Bool, s1: Bool) -> U32:
  match s0 s1:
    case True{} False{}: 0
    case False{} True{}: 1
    case _ _: 2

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

def dm_zero.op(op: O.Op, arg: O.Arg) -> Bool:
  match op:
    case O.OpsCONST{}: U32.is_zero(dm_ival(dm_val.arg(arg)))
    case O.OpsPARAM{}:
                       match arg:
                         case O.AParam{pa}: dm_zero.range(O.ParamArg.vmin_vmax(pa))
                         case _: False{}
    case _: False{}

def dm_zero(+ar: O.Arena, +d: U32) -> Bool:
  dm_zero.op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0))), O.Node.arg(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0))))

# `x//y is constant` -- divandmod.py:12, and the arm is EXACT rather than
def dm_point.body(ar: O.Arena, op: O.Op, x: U32, y: U32, q: U32) -> O.Found:
  match op:
    case O.OpsDIV{}: O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(q)}}, O.TNone{})
    case _:
            +qc = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(q)}}, O.TNone{})
            +m = O.UOp.new(O.Found.ar(qc), O.OpsMUL{}, [O.Found.i(qc), y], O.ANone{}, O.TNone{})
            O.UOp.new(O.Found.ar(m), O.OpsSUB{}, [x, O.Found.i(m)], O.ANone{}, O.TNone{})

# divandmod.py:13, for CONST/CONST. `q` is the FLOOR quotient.
# `fold_divmod_general` (divandmod.py:8-91) has no such rule. With the field replaced by

def dm_first2.go(b: Maybe<&2, O.Found>, c: Maybe<&2, O.Found>) -> Maybe<&2, O.Found>:
  match b:
    case Some{f}: Some{f}
    case None{}: c

# `nested_div` -- divandmod.py:23-25.  `(x%(k*c))//c -> (x//c)%k`.

def dm_nd.divides(+ar: O.Arena, +x: U32, c: H.I64) -> Maybe<&2, O.Found>:
  +d = O.UOp.divides(O.Arena.budget(ar), ar, c, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(1)), 0))
  H.if_lazy(&2, Maybe<&2, O.Found>, (O.Dv.ok(d)), w0 => Some{O.Dv.f((d))}, w0 => None{})

# AND THE QUOTIENT IS POSITIVE, AND IT IS `k.vmin > 0` (divandmod.py:23).
# AND THE ANSWER, AND IT IS `x.src[0] // y % k` (divandmod.py:23) -- A DIV
def dm_nd.answer(+ar: O.Arena, +x: U32, y: U32, +k: O.Found) -> O.Found:
  +q = O.UOp.new(O.Found.ar(k), O.OpsDIV{}, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0), y], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(q), O.OpsMOD{}, [O.Found.i(q), O.Found.i(k)], O.ANone{}, O.TNone{})

def dm_nd.arm.go2(+ar: O.Arena, +d: U32) -> Maybe<&2, O.Found>:
  +x = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0)
  +y = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0)
  +k = dm_nd.divides(ar, x, O.UOp.const_factor(O.Arena.budget((ar)), (ar), (y)))
  H.when_some(&2, &2, O.Found, Maybe<&2, O.Found>, k, w1 =>
      +kk = w1
      H.if_lazy(&2, Maybe<&2, O.Found>, (H.if_lazy(&2, Bool, (O.eq_op(O.Node.op(O.Arena.node(O.Found.ar(kk), O.Found.i(kk))), O.OpsCONST{})), w0 => Bool.not(H.i64_is_zero(O.UOp.const_factor(O.Arena.budget(O.Found.ar(kk)), O.Found.ar(kk), O.Found.i(kk)))), w0 => False{})), w0 => Some{dm_nd.answer(O.Found.ar(kk), (x), (y), (kk))}, w0 => None{}), None{})

# `remove_nested_mod in sum` -- divandmod.py:27-35.  `(a%4 + b)%2 -> (a+b)%2`.

# (`divandmod.py:18`).
def dm_rnm.terms(+ar: O.Arena, x: U32) -> List<&2, U32>:
  +px = O.UOp.pop_const_node(ar, x, O.OpsADD{})
  O.UOp.split_uop(O.Arena.budget(ar), ar, px, O.OpsADD{})

# BECAUSE `divandmod.py:33` ADDS IT AND `divandmod.py:21` COMPARES IT WITH
# AND `u.src[1].divides(c)` -- `divandmod.py:29` -- AND IT IS THE PORT's
def dm_rnm.divides(+ar: O.Arena, u: U32, c: H.I64) -> Bool:
  +d = O.UOp.divides(O.Arena.budget(ar), ar, c, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))
  O.Dv.ok(d)

# CHANGED (`divandmod.py:32`).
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

def dm_rnm.go(+ar: O.Arena, us: List<&2, U32>, +c: H.I64, +acc: Rnm) -> Rnm:
  match us:
    case Nil{}: acc
    case +u <> t:
      +h = dm_rnm.hit.go(H.if_lazy(&2, Maybe<&2, U32>, (O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsMOD{})), w0 => H.if_lazy(&2, Maybe<&2, U32>, (dm_rnm.divides(ar, u, c)), w0 => Some{Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((ar), (u))), U32.to_nat(0)), 0)}, w0 => None{}), w0 => None{}), u)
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

def dm_rnm.put3(+ar: O.Arena, cv: U32, +x: U32, y: U32) -> Maybe<&2, O.Found>:
  +r = dm_rnm.go(ar, dm_rnm.terms(ar, x), H.i64_of_i32(cv), Rnm{Nil{}, False{}})
  H.if_lazy(&2, Maybe<&2, O.Found>, (Rnm.changed(r)), w0 => Some{dm_rnm.answer((ar), Rnm.xs((r)), H.when_some(&1, &2, O.Const, Maybe<&2, U32>, (O.UOp.pop_const_val(ar, x, O.OpsADD{})), v => dm_val.go(v), None{}), (y))}, w0 => None{})

def dm_rnm.put2(+ar: O.Arena, +d: U32, +cv: U32, +x: U32, y: U32) -> Maybe<&2, O.Found>:
  H.if_lazy(&2, Maybe<&2, O.Found>, (U32.is_gt(cv, 0)), w0 => dm_rnm.put3((ar), (cv), (x), (y)), w0 => None{})

def dm_rnm.put(+ar: O.Arena, +d: U32, op: O.Op, cy: Maybe<&2, U32>, x: U32, y: U32) -> Maybe<&2, O.Found>:
  match op:
    case O.OpsMOD{}:
      match cy:
        case Some{cv}: dm_rnm.put2(ar, d, cv, x, y)
        case None{}: None{}
    case _: None{}

# `divide_by_gcd` -- divandmod.py:72-77.  `x//y -> (x//gcd)//(y//gcd)`.

def dm_dg_uops.go(+l: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match l:
    case Nil{}: acc
    case h <> t: dm_dg_uops.go(t, List.append(&2, U32, acc, [h]))

# gcd.val==1)` (divandmod.py:74), AND THE PORT's OWN `dm_val` READS THE `CInt`
# DIVIDED EXACTLY" (ops.py:1038, "WE AREN'T SURE" ANSWER AND NOT AN ERROR).
def dm_dg_quo(+ar: O.Arena, num: U32, g: U32) -> Maybe<&2, O.Found>:
  +d = O.UOp.divide_exact(ar, num, g)
  H.if_lazy(&2, Maybe<&2, O.Found>, (O.Dq.ok(d)), w0 => Some{O.Dq.f((d))}, w0 => None{})

def dm_dg_ret.go2(f: O.Found, b: Maybe<&2, O.Found>, op: O.Op) -> Maybe<&2, O.Found>:
  match f:
    case O.Found{ar, i}: H.when_some(&2, &2, O.Found, Maybe<&2, O.Found>, (b), fb => Some{O.UOp.new((ar), (op), [(i), O.Found.i(fb)], O.ANone{}, O.TNone{})}, None{})

# AND THE MOD's SECOND MULTIPLICATION, AND IT IS `ret*gcd` (divandmod.py:76).
def dm_dg_arm.hit2(+r: O.Found, ismod: Bool, +ar: O.Arena, g: U32) -> Maybe<&2, O.Found>:
  H.if_lazy(&2, Maybe<&2, O.Found>, (ismod), w0 => Some{O.UOp.new(O.Found.ar(((r))), O.OpsMUL{}, [O.Found.i(((r))), ((g))], O.ANone{}, O.TNone{})}, w0 => Some{(r)})

def dm_dg_arm.go(+ar: O.Arena, +d: U32, +g: O.Found, isone: Bool) -> Maybe<&2, O.Found>:
  match isone:
    case True{}: None{}
    case False{}:
      H.when_some(&2, &2, O.Found, Maybe<&2, O.Found>, (H.when_some(&2, &2, O.Found, Maybe<&2, O.Found>, (dm_dg_quo(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(0)), 0)), (O.Found.i(g)))), f => dm_dg_ret.go2(f, (dm_dg_quo(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, d)), U32.to_nat(1)), 0)), (O.Found.i(g)))), (O.Node.op(O.Arena.node(ar, d)))), None{})), r => dm_dg_arm.hit2(r, (O.eq_op(O.Node.op(O.Arena.node(ar, d)), O.OpsMOD{})), ar, (O.Found.i(g))), None{})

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

# (divandmod.py:84).
def dm_fr.rem_of(+ar: O.Arena, +d: O.Dv, c: H.I64, +y: H.I64) -> O.Found:
  +cc = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_mod(c, y)}}, O.TNone{})
  O.UOp.new(O.Found.ar(cc), O.OpsMUL{}, [O.Found.i(O.Dv.f(d)), O.Found.i(cc)], O.ANone{}, O.TNone{})

def dm_fr.term.go7(ok: Bool, +d: O.Dv, +ar: O.Arena, +u: U32, +y: U32, +yv: H.I64, +isdiv: Bool, +acc: Fr, +cf: H.I64) -> Fr:
  match ok:
    case True{}:
      +q = dm_fr.quo_of.go((isdiv), (ar), (d), (cf), (yv))
      +r = dm_fr.rem_of(O.Found.ar(q), d, cf, yv)
      Fr{O.Found.ar(r), List.append(&2, U32, Fr.quo(acc), [O.Found.i(q)]),
                       List.append(&2, U32, Fr.rem(acc), [O.Found.i(r)])}
    case False{}: Fr{ar, Fr.quo(acc), List.append(&2, U32, Fr.rem(acc), [u])}

def dm_fr.term.go5(equal: Bool, +ar: O.Arena, +u: U32, +y: U32, +yv: H.I64, +isdiv: Bool, +acc: Fr, +cf: H.I64) -> Fr:
  match equal:
    case True{}: Fr{ar, Fr.quo(acc), List.append(&2, U32, Fr.rem(acc), [u])}
    case False{}:
                  +d = O.UOp.divides(O.Arena.budget(ar), ar, cf, u)
                  dm_fr.term.go7(O.Dv.ok(d), d, O.Found.ar(O.Dv.f(d)), u, y, yv, isdiv, acc, cf)

def dm_fr.term.go2(ok: Bool, +dq: O.Dq, +ar: O.Arena, +u: U32, +y: U32, +yv: H.I64, +isconst: Bool, +isdiv: Bool, +acc: Fr) -> Fr:
  match ok:
    case True{}: Fr{ar, List.append(&2, U32, Fr.quo(acc), [O.Found.i(O.Dq.f(dq))]), Fr.rem(acc)}
    case False{}:
                  match isconst:
                    case True{}:
                                 +cf = O.UOp.const_factor(O.Arena.budget(ar), ar, u)
                                 dm_fr.term.go5(Cmp.is_eq(H.i64_cmp(H.i64_mod(cf, yv), cf)), ar, u, y, yv, isdiv, acc, cf)
                    case False{}: Fr{ar, Fr.quo(acc), List.append(&2, U32, Fr.rem(acc), [u])}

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

# AND THE `new_x` SUM, AND IT IS `sum(rem)+x.const_like(0)` (divandmod.py:89).
def dm_fr.arm3(+ar: O.Arena, +d: U32, +acc: Fr, +y: U32, x: U32) -> Maybe<&2, O.Found>:
  +s = dm_fr.sum(Fr.ar(acc), Fr.rem(acc))
  +z = dm_fr.zero(O.Found.ar(s))
  +nx = O.UOp.new(O.Found.ar(z), O.OpsADD{}, [O.Found.i(s), O.Found.i(z)], O.ANone{}, O.TNone{})
  H.if_lazy(&2, Maybe<&2, O.Found>, (dm_fr.nxneg(O.Found.ar(nx), nx)), w0 => None{}, w0 => H.if_lazy(&2, Maybe<&2, O.Found>, (O.eq_op(O.Node.op(O.Arena.node((ar), (d))), O.OpsDIV{})), w0 =>
                                                                                               +q = dm_fr.sum(O.Found.ar(nx), (Fr.quo(acc)))
                                                                                               +dv = O.UOp.new(O.Found.ar(q), O.OpsDIV{}, [O.Found.i(nx), y], O.ANone{}, O.TNone{})
                                                                                               Some{O.UOp.new(O.Found.ar(dv), O.OpsADD{}, [O.Found.i(dv), O.Found.i(q)], O.ANone{}, O.TNone{})}, w0 => Some{O.UOp.new(O.Found.ar(nx), O.OpsMOD{}, [O.Found.i(nx), y], O.ANone{}, O.TNone{})}))

def dm_fr.arm.go2(+ar: O.Arena, +d: U32, +x: U32, +y: U32) -> Maybe<&2, O.Found>:
  +yv = O.UOp.const_factor(O.Arena.budget((ar)), (ar), (y))
  +isconst = O.eq_op(O.Node.op(O.Arena.node(ar, y)), O.OpsCONST{})
  +terms = dm_fr_terms.go(O.UOp.split_uop(O.Arena.budget((ar)), (ar), (x), O.OpsADD{}), Nil{})
  +acc = dm_fr.go(terms, y, yv, isconst,
                  O.eq_op(O.Node.op(O.Arena.node(ar, d)), O.OpsDIV{}), Fr{ar, Nil{}, Nil{}})
  H.if_lazy(&2, Maybe<&2, O.Found>, (U32.is_zero(U32.from_nat(List.length(&2, U32, Fr.quo(acc))))), w0 => None{}, w0 => dm_fr.arm3((ar), (d), (acc), (y), (x)))

# ---- THE CONSTANT DENOMINATOR -- divandmod.py:19-21.
def dm_cd.isconst(+ar: O.Arena, +y: U32) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(ar, y)), O.OpsCONST{})

def dm_cd.cval(+ar: O.Arena, +y: U32) -> U32:
  H.lo32(O.UOp.const_factor(O.Arena.budget(ar), ar, y))

def dm_cd.ok2(isconst: Bool, +c: U32) -> Bool:
  Bool.and(isconst, Bool.and(Bool.not(H.i32_is_neg(c)), Bool.not(U32.is_zero(c))))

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
# AND THE QUOTIENT, AND IT IS `x_peeled.divides(c)` (divandmod.py:36) -- AND THE
def dm_ex.quot(+ar: O.Arena, +px: U32, +c: U32) -> Maybe<&2, O.Found>:
  +d = O.UOp.divides(O.Arena.budget(ar), ar, H.i64_of_i32(c), px)
  H.if_lazy(&2, Maybe<&2, O.Found>, (O.Dv.ok(d)), w0 => Some{O.Dv.f((d))}, w0 => None{})

def dm_ex.answer(+ar: O.Arena, +q: O.Found, +cv: U32, +c: U32) -> O.Found:
  +cc = O.UOp.new(O.Found.ar(q), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(dm_floordiv(cv, c))}}, O.TNone{})
  O.UOp.new(O.Found.ar(cc), O.OpsADD{}, [O.Found.i(q), O.Found.i(cc)], O.ANone{}, O.TNone{})

# `x.pop_const()` (divandmod.py:16) WHICH THE PORT HAS AS `UOp.pop_const_node`.
def dm_ex.arm(+ar: O.Arena, +d: U32, +x: U32, +y: U32) -> Maybe<&2, O.Found>:
  +c = dm_cd.cval(ar, y)
  +cv = dm_pc.cv(O.UOp.pop_const_val(ar, x, O.OpsADD{}))
  +px = O.UOp.pop_const_node(ar, x, O.OpsADD{})
  H.if_lazy(&2, Maybe<&2, O.Found>, (O.eq_op(O.Node.op(O.Arena.node(ar, d)), O.OpsDIV{})), w1 =>
      H.if_lazy(&2, Maybe<&2, O.Found>, (dm_cd.ok2(dm_cd.isconst(ar, y), c)), w0 => H.when_some(&2, &2, O.Found, Maybe<&2, O.Found>, (dm_ex.quot(ar, px, c)), w0 =>
      +qq = w0
      Some{dm_ex.answer(O.Found.ar(qq), qq, cv, c)}, None{}), w0 => None{}), w1 => None{})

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
# AND THE TIE, AND IT IS `r*2 == c` (divandmod.py:45).
# AND THE ONE TERM TEST, AND IT IS `len(terms)==1` (divandmod.py:45).
# AND THE SINGLE CHOICE, AND IT IS `min(r, r-c, key=abs)` (divandmod.py:45) --
# ONE TERM (divandmod.py:45) -- AND THE PORT's ANSWER IS A BOOL AND NOT A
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
# AND THE SUM SO FAR, AND IT IS PYTHON's `sum` (divandmod.py:47) WHICH STARTS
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

def dm_cg.leaf(+acc: Cgs, +ctx: Cgx) -> Maybe<&2, O.Found>:
  +cv = O.UOp.new(Cgs.ar(acc), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(dm_floormod(Cgx.cv(ctx), Cgx.c(ctx)))}}, O.TNone{})
  +rem = O.UOp.new(O.Found.ar(cv), O.OpsADD{}, [Cgs.rem(acc), O.Found.i(cv)], O.ANone{}, O.TNone{})
  +b = dm_cg.bounds(O.Found.ar(rem), O.Found.i(rem), Cgx.c(ctx))
  H.if_lazy(&2, Maybe<&2, O.Found>, (Cgb.ok(b)), w0 => dm_cg.leaf.go2((U32.is_eq(Cgb.qmin((b)), Cgb.qmax((b)))), (Cgx.ismod(ctx)), (b), (acc), (ctx), (rem)), w0 => None{})

def dm_cg.choice(+set: Bool, +r: U32, +two: Bool, +c: U32) -> U32:
  match set:
    case True{}: U32.sub(r, c)
    case False{}:
      match two:
        case True{}: r
        case False{}:
                      H.if_lazy(&2, U32, (U32.is_lt(U32.mul(r, 2), c)), w0 => (r), w0 => U32.sub((r), (c)))

def dm_cg.step.go(+t: U32, +f: U32, +r: U32, set: Bool, two: Bool, +acc: Cgs, +ctx: Cgx) -> Cgs:
  +mv = dm_cg.mulc(Cgs.ar(acc), r, t)
  +s = O.UOp.new(O.Found.ar((mv)), O.OpsADD{}, [(Cgs.rem(acc)), O.Found.i((mv))], O.ANone{}, O.TNone{})
  +mq = dm_cg.mulc((O.Found.ar(s)), dm_floordiv(U32.sub((f), (r)), (Cgx.c(ctx))), (t))
  Cgs{O.Found.ar(mq), O.Found.i(s), List.append(&2, U32, Cgs.ms(acc), [O.Found.i(mq)]),
      Bool.and(Cgs.ok(acc), Bool.or(Bool.not((set)), (two)))}

def dm_cg.mask.go(+fs: List<&2, U32>, +ts: List<&2, U32>, +acc: Cgs, +mask: U32, +bit: U32, +ctx: Cgx) -> Maybe<&2, Cgs>:
  match fs:
    case Nil{}: Some{acc}
    case f <> ft:
      match ts:
        case Nil{}: None{}
        case t <> ts2:
          +r = dm_floormod((f), (Cgx.c(ctx)))
          +two = Bool.or(U32.is_eq(((Cgx.n(ctx))), 1), U32.is_eq(U32.mul(((r)), 2), ((Cgx.c(ctx)))))
          +set = U32.is_ne(U32.and(mask, bit), 0)
          +ch = dm_cg.choice(set, r, two, Cgx.c(ctx))
          +n = dm_cg.step.go(t, f, ch, set, two, acc, ctx)
          dm_cg.mask.go(ft, ts2, n, mask, U32.shr(bit), ctx)

type Cgp is Data:
  Cgp{ar: O.Arena, hit: Maybe<&2, O.Found>}

def Cgp.hit(x: Cgp) -> Maybe<&2, O.Found>:
  match x:
    case Cgp{ar, hit}: hit

# (divandmod.py:46) -- AND A LATER HIT MUST NOT REPLACE IT.
def dm_cg.put(a: Maybe<&2, O.Found>, +x: Cgp) -> Cgp:
  match a:
    case Some{g}:
                  match x:
                    case Cgp{ar, hit}:
                      match hit:
                        case Some{h}: x
                        case None{}: Cgp{ar, Some{g}}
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
      +a = H.when_some(&2, &2, Cgs, Maybe<&2, O.Found>, n, w1 =>
               +na = w1
               H.if_lazy(&2, Maybe<&2, O.Found>, (Cgs.ok(na)), w0 => dm_cg.leaf((na), (ctx)), w0 => None{}), None{})
      +hit2 = dm_cg.put(a, hit)
      dm_cg.prod.go(mt, bit0, fs, ts, acc, hit2, ctx)

def dm_cg.prod(+n: U32, +fs: List<&2, U32>, +ts: List<&2, U32>, +acc: Cgs, +ctx: Cgx) -> Maybe<&2, O.Found>:
  +limit = U32.shln(1, U32.to_nat(n))
  +bit0 = U32.shr(limit)
  +ms = dm_cg.masks.go(U32.to_nat(limit), Nil{}, 0)
  Cgp.hit(dm_cg.prod.go(ms, bit0, fs, ts, acc, Cgp{Cgs.ar(acc), None{}}, ctx))

def dm_cg.arm.go2(+ar: O.Arena, +d: U32, +x: U32, +y: U32, +c: U32, +cv: U32) -> Maybe<&2, O.Found>:
  +us = dm_rnm.terms(ar, x)
  +acc = dm_cg.dec.go(us, ar, Cg{(ar), Nil{}, Nil{}, True{}})
  H.if_lazy(&2, Maybe<&2, O.Found>, (Cg.ok(acc)), w0 =>
      +ctx = dm_cg.ctx(c, cv, U32.from_nat(List.length(&2, U32, Cg.terms(acc))), (O.eq_op(O.Node.op(O.Arena.node(ar, d)), O.OpsMOD{})))
      dm_cg.prod(U32.from_nat(List.length(&2, U32, Cg.terms(acc))), Cg.fs(acc), Cg.terms(acc),
      dm_cg.zero(Cg.ar(acc)), ctx), w0 => None{})

def dm_cg.arm(+ar: O.Arena, +d: U32, +x: U32, +y: U32) -> Maybe<&2, O.Found>:
  +c = dm_cd.cval(ar, y)
  H.if_lazy(&2, Maybe<&2, O.Found>, (dm_cd.ok2(dm_cd.isconst(ar, y), c)), w0 => dm_cg.arm.go2((ar), (d), (x), (y), (c), dm_pc.cv(O.UOp.pop_const_val((ar), (x), O.OpsADD{}))), w0 => None{})

# `fold_divmod_general` -- divandmod.py:8-96. The `raise` is line 11 and it comes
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

#  1. Fast Inline Rules , rule 1 -- divandmod.py:98-100.
def dm_1.fm(ar: O.Arena, x: U32, d: U32, cm: U32) -> O.Found:
  +cmc = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(cm)}}, O.TNone{})
  +s = O.UOp.new(O.Found.ar(cmc), O.OpsADD{}, [x, O.Found.i(cmc)], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(s), O.OpsMOD{}, [O.Found.i(s), d], O.ANone{}, O.TNone{})

def dm_1.finish(ar: O.Arena, op: O.Op, x: U32, d: U32, cm: U32, cq: U32) -> O.Found:
  match op:
    case O.OpsDIV{}:
                     +cmc = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(cm)}}, O.TNone{})
                     +s = O.UOp.new(O.Found.ar(cmc), O.OpsADD{}, [x, O.Found.i(cmc)], O.ANone{}, O.TNone{})
                     +q = O.UOp.new(O.Found.ar(s), O.OpsDIV{}, [O.Found.i(s), d], O.ANone{}, O.TNone{})
                     +cqc = O.UOp.new(O.Found.ar(q), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(cq)}}, O.TNone{})
                     O.UOp.new(O.Found.ar(cqc), O.OpsADD{}, [O.Found.i(q), O.Found.i(cqc)], O.ANone{}, O.TNone{})
    case _: dm_1.fm(ar, x, d, cm)

def dm_1.pick(s0: U32, s1: U32, which: U32) -> U32:
  match which:
    case 1: s0
    case _: s1

def dm_cside.go(s0: Bool, s1: Bool) -> U32:
  match s0 s1:
    case True{} False{}: 0
    case False{} True{}: 1
    case _ _: 2

#  2. Slow Rules  -- divandmod.py:103, the one entry. The weakint conjunct is
def dm_2.put(+fx: F.Folded, +self: U32) -> Maybe<&2, O.Found>:
  H.if_lazy(&2, Maybe<&2, O.Found>, (dm_weak(fx, self)), w0 => H.if_lazy(&2, Maybe<&2, O.Found>, (dm_zero((F.Folded.ar(fx)), (self))), w2 => None{}, w2 =>
                                                                   +g = O.UOp.gcd((F.Folded.ar(fx)), dm_dg_uops.go(O.UOp.split_uop(O.Arena.budget(F.Folded.ar(fx)), (F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), self)), U32.to_nat(0)), 0)), O.OpsADD{}), List.append(&2, U32, Nil{}, [(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), self)), U32.to_nat(1)), 0))])))
                                                                   dm_first2.go(H.if_lazy(&2, Maybe<&2, O.Found>, (Bool.and(dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0))), dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(1)), 0))))), w0 => Some{dm_point.body((F.Folded.ar(fx)), (O.Node.op(O.Arena.node((F.Folded.ar(fx)), (self)))), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(1)), 0), (dm_floordiv(dm_ival(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0))), dm_ival(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(1)), 0))))))}, w0 => None{}),
                                                                   dm_first2.go(H.if_lazy(&2, Maybe<&2, O.Found>, (O.eq_op(O.Node.op(O.Arena.node((F.Folded.ar(fx)), self)), O.OpsDIV{})), w1 => H.if_lazy(&2, Maybe<&2, O.Found>, (O.eq_op(O.Node.op(O.Arena.node((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), self)), U32.to_nat(0)), 0))), O.OpsMOD{})), w0 => dm_nd.arm.go2((F.Folded.ar(fx)), (self)), w0 => None{}), w1 => None{}),
                                                                   dm_first2.go(dm_rnm.put((F.Folded.ar(fx)), self, O.Node.op(O.Arena.node((F.Folded.ar(fx)), self)), dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), self)), U32.to_nat(1)), 0)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), self)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), self)), U32.to_nat(1)), 0)),
                                                                   dm_first2.go(dm_ex.arm((F.Folded.ar(fx)), self, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), self)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), self)), U32.to_nat(1)), 0)),
                                                                   dm_first2.go(dm_cg.arm((F.Folded.ar(fx)), self, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), self)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), self)), U32.to_nat(1)), 0)),
                                                                   dm_first2.go(dm_dg_arm.go(O.Found.ar(g), (self), (g), H.if_lazy(&2, Bool, (O.eq_op(O.Node.op(O.Arena.node((O.Found.ar(g)), (O.Found.i(g)))), O.OpsCONST{})), w0 => U32.is_eq(dm_ival(dm_val((O.Found.ar(g)), (O.Found.i(g)))), 1), w0 => False{})),
                                                                   H.if_lazy(&2, Maybe<&2, O.Found>, (Bool.or((dm_fr.neg((O.Found.ar(g)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(g), self)), U32.to_nat(0)), 0)))), (dm_fr.neg((O.Found.ar(g)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(g), self)), U32.to_nat(1)), 0)))))), w0 => None{}, w0 => dm_fr.arm.go2((O.Found.ar(g)), (self), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(g), self)), U32.to_nat(0)), 0)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(g), self)), U32.to_nat(1)), 0))))))))))), w0 => None{})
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

def dm_apply.pick(tag: U32, +fx: F.Folded, +self: U32, +acc: Hit) -> Hit:
  match tag:
    case 0: dm_fold.go(Hit.on(acc), acc, (H.if_lazy(&2, Maybe<&2, O.Found>, (Bool.and(Bool.and((O.eq_op(O.Node.op(O.Arena.node((F.Folded.ar(fx)), (self))), O.OpsDIV{})), Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), self)))), 2), Bool.and(dm_has(dm_val((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(1)), 0)))), Bool.and(O.eq_op(O.Node.op(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0)))), O.OpsADD{}), Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0)))))), 2), U32.is_lt((dm_which.go(Bool.and(O.eq_op(O.Node.op(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0)))), O.OpsDIV{}), dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0)))), Bool.and(O.eq_op(O.Node.op(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0)))), O.OpsDIV{}), dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0)))), U32.to_nat(1)), 0)))))), 2)))))), Bool.and(Bool.not(H.i32_is_neg(dm_ival(dm_val((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(1)), 0)))))), Bool.not(U32.is_zero(dm_ival(dm_val((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(1)), 0))))))))), w0 => Some{dm_0.make.go((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(1)), 0)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0), (dm_which.go(Bool.and(O.eq_op(O.Node.op(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0)))), O.OpsDIV{}), dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0)))), Bool.and(O.eq_op(O.Node.op(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0)))), O.OpsDIV{}), dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0)))), U32.to_nat(1)), 0)))))))}, w0 => None{})))
    case 1: dm_fold.go(Hit.on(acc), acc, (H.if_lazy(&2, Maybe<&2, O.Found>, (Bool.and(Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), self)))), 2), Bool.and(dm_has(dm_val((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(1)), 0)))), Bool.and(O.eq_op(O.Node.op(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), O.OpsADD{}), Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))))), 2), Bool.and(U32.is_lt((dm_cside.go(dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0))), dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0))))), 2), (dm_weak.dt(F.fold.dt((F.Folded.ar(fx)), (F.Folded.t(fx)), (dm_1.pick(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0), (dm_cside.go(dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0))), dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0))))))))))))))), Bool.not(Bool.or(U32.is_zero(dm_ival(dm_val((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(1)), 0))))), U32.is_eq(dm_floormod((dm_ival(dm_val((F.Folded.ar(fx)), dm_1.pick(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0), (dm_cside.go(dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0))), dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0))))))))), (dm_ival(dm_val((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(1)), 0)))))), (dm_ival(dm_val((F.Folded.ar(fx)), dm_1.pick(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0), (dm_cside.go(dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0))), dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0)))))))))))))), w0 => Some{dm_1.finish((F.Folded.ar(fx)), (O.Node.op(O.Arena.node(F.Folded.ar(fx), (self)))), dm_1.pick(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0), (dm_cside.go(dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0))), dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0)))))), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(1)), 0)), (dm_floormod((dm_ival(dm_val((F.Folded.ar(fx)), dm_1.pick(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0), (dm_cside.go(dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0))), dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0))))))))), (dm_ival(dm_val((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(1)), 0))))))), (dm_floordiv((dm_ival(dm_val((F.Folded.ar(fx)), dm_1.pick(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0), (dm_cside.go(dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0))), dm_has(dm_val((F.Folded.ar(fx)), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0))))))))), (dm_ival(dm_val((F.Folded.ar(fx)), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(F.Folded.ar(fx), (self))), U32.to_nat(1)), 0))))))))}, w0 => None{})))
    case 2: dm_fold.go(Hit.on(acc), acc, (dm_2.put((fx), (self))))
    case _: acc

def dm_try.pick(ok: Bool, +fx: F.Folded, +self: U32, +acc: Hit, tag: U32) -> Hit:
  match ok:
    case True{}: dm_apply.pick((tag), (fx), (self), (acc))
    case False{}: acc

def dm_scan(+todo: List<&2, O.PMEntry>, +fx: F.Folded, +self: U32, acc: Hit) -> Hit:
  match todo:
    case Nil{}: acc
    case e <> t: dm_scan(t, fx, self, dm_try.pick(Bool.and(O.op_in(O.PMEntry.ops(e), O.Node.op(O.Arena.node(F.Folded.ar(fx), self))), O.pm_early(dm_table(), F.Folded.ar(fx), self, O.PMEntry.rej(e))), fx, self, acc, O.PMEntry.tag(e)))

# `PatternMatcher.rewrite` -- ops.py:1605. `ret is not uop` at ops.py:1610 is the
def div_and_mod_symbolic(+fx: F.Folded, self: U32) -> Hit:
  dm_scan(O.PMEntrys.es(dm_table()), fx, self, miss(F.Folded.ar(fx)))

#   nrules=3       divandmod.py:93-104 is three entries. A COUNT.

def dm_show(+v: U32) -> String:
  H.if_lazy(&2, String, (H.i32_is_neg(v)), w0 => String.concat(["-", U32.show(H.i32_neg(v))]), w0 => U32.show(v))

def dm_lab.put(arg: O.Arg, k: String) -> String:
  match arg:
    case O.AParam{pa}: H.when_some(&2, &2, String, String, (O.ParamArg.name(pa)), s => String.concat(["P", s]), (k))
    case _: k

def dm_lab.go(op: O.Op, arg: O.Arg, k: String) -> String:
  match op:
    case O.OpsCONST{}: String.concat([k, "(", dm_show(dm_ival(dm_val.arg(arg))), ")"])
    case _: dm_lab.put((arg), (k))

def dm_lab(+ar: O.Arena, +u: U32) -> String:
  dm_lab.go(O.Node.op(O.Arena.node(ar, u)), O.Node.arg(O.Arena.node(ar, u)), O.Ops.name(O.Node.op(O.Arena.node(ar, u))))

def dm_sh2(+ar: O.Arena, +u: U32) -> String:
  H.if_lazy(&2, String, (U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((ar), (u))))))), w1 => dm_lab(ar, u), w1 => String.concat([dm_lab(ar, u), "(", H.if_lazy(&2, String, (U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((ar), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))))))), w0 => dm_lab(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), w0 => String.concat([dm_lab(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), "(", dm_lab(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), U32.to_nat(0)), 0))), ",", dm_lab(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), U32.to_nat(1)), 0))), ")"])), ",", H.if_lazy(&2, String, (U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node((ar), (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))))))), w0 => dm_lab(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), w0 => String.concat([dm_lab(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), "(", dm_lab(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), U32.to_nat(0)), 0))), ",", dm_lab(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), U32.to_nat(1)), 0))), ")"])), ")"]))

def dm_rejlen(n: U32) -> U32:
  H.when_some(&2, &2, O.PMEntry, U32, (List.get(&2, O.PMEntry, O.PMEntrys.es(dm_table()), U32.to_nat(n))), e => U32.from_nat(List.length(&2, O.Op, O.PMEntry.rej(e))), (0))

def dm_param.range(dt: S.Dt, nm: String, lo: U32, vmax: U32) -> O.ParamArg:
  O.ParamArg{0, dt, Some{O.PyRange{H.i64_of_i32(lo), H.i64_of_i32(vmax)}}, Some{nm}, S.AGlobal{}, None{}, False{}, None{}, None{}, False{}, None{}, None{}}
def dm_param(dt: S.Dt, nm: String) -> O.ParamArg:
  dm_param.range(dt, nm, 0, 100)


