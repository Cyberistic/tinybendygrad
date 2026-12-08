# `mixin/gradient.py:101` binds the name `dest` TWICE.

import Base
import ./../LAWS/spec.bend as S
import ./../helpers.bend as H
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../codegen/indexing.bend as IX
import ./bcast.bend as BC



type GRes is Data:
  GSkip{}
  GFired{gs: List<&2, U32>, ar: O.Arena}

def gs_keep.go(acc: GRes, v: GRes) -> GRes:
  match acc:
    case GSkip{}: v
    case GFired{gs, ar}: acc

def gs_keep(acc: GRes, v: GRes) -> GRes: gs_keep.go(acc, v)

def fired(gs: List<&2, U32>, ar: O.Arena) -> GRes: GFired{gs, ar}

# `len(gs)` as a U32, which is how a rule's ARITY is checked against `len(t0.src)`.
def gs_len(r: GRes) -> U32:
  match r:
    case GSkip{}: 0
    case GFired{gs, ar}: U32.from_nat(List.length(&2, U32, gs))

def gs_is_skip(r: GRes) -> Bool:
  match r:
    case GSkip{}: True{}
    case GFired{gs, ar}: False{}

# `gs[i]`, with the index a `Nat` because `List.get` wants one.
def gs_get(r: GRes, n: Nat) -> U32:
  match r:
    case GSkip{}: 0
    case GFired{gs, ar}: Maybe.default(&2, U32, List.get(&2, U32, gs, n), 0)

def gs_ar(r: GRes) -> O.Arena:
  match r:
    case GSkip{}: O.Arena.empty()
    case GFired{gs, ar}: ar

def gs_hole(r: GRes, n: Nat) -> Bool: U32.is_zero(gs_get(r, n))

# `sum(1 for g in gs if g is not None)` -- `gradient.py:129`'s `if v is None: continue`
def gs_solid.one(b: Bool) -> U32:
  match b:
    case True{}: 0
    case False{}: 1

def gs_solid.go(gs: List<&2, U32>, acc: U32) -> U32:
  List.foldl(~&2, ~U32, ~U32, (a: U32) => (g: U32) => U32.add(a, gs_solid.one(U32.is_zero(g))), gs, acc)

def gs_solid(r: GRes) -> U32:
  match r:
    case GSkip{}: 0
    case GFired{gs, ar}: gs_solid.go(gs, 0)

# `math.pi/2` -- gradient.py:69 `(math.pi/2 - ret.src[0]).sin() * ctx`.
def k_pi_2() -> O.Const: O.CFloat{1.5707963267948966}
# `math.log(2)` -- gradient.py:70, :71, :77.
def k_ln2() -> O.Const: O.CFloat{0.6931471805599453}
# NO dtype is `CFloat{v}` -> weakfloat and the `.cast(dtype)` at ops.py:632 is against `None`,
def k_inf() -> F32: F32.mul(1.0e30, 1.0e30)
def k_neginf() -> O.Const: O.CFloat{F32.neg(k_inf())}

# pedantic. A CONST's dtype FOLLOWS its value (ops.py:632 `dtype or dtypes.from_py(b)`), so
def k_fzero() -> O.Const: O.CFloat{0.0}
def k_fone() -> O.Const: O.CFloat{1.0}
def k_fhalf() -> O.Const: O.CFloat{0.5}
def k_ftwo() -> O.Const: O.CFloat{2.0}
def k_fmone() -> O.Const: O.CFloat{F32.neg(1.0)}
def k_izero() -> O.Const: O.CInt{H.i64_of_i32(0)}
def k_ione() -> O.Const: O.CInt{H.i64_of_i32(1)}

# `gnew` threads the grown arena explicitly; `UOp.alu` in ops.bend has the same effect.

def gnew(+ar: O.Arena, +op: O.Op, +srcs: List<&2, U32>, +arg: O.Arg) -> O.Found:
  O.UOp.new(ar, op, srcs, arg, O.TNone{})

# `ctx.cast(dt)` -- `dtype.py:36`,
def gcast.same(m: Maybe<&2, S.Dt>, dt: S.Dt) -> Bool:
  match m:
    case Some{s}: O.eq_dt(s, dt)
    case None{}: False{}

def gcast.of(same: Bool, +ar: O.Arena, +x: U32, +dt: S.Dt) -> O.Found:
  match same:
    case True{}: O.Found{ar, x}
    case False{}: gnew(ar, O.OpsCAST{}, [x], O.ADt{dt})

def gcast.dt(+fx: F.Folded, x: U32) -> Maybe<&2, S.Dt>:
  F.fold.dt(F.Folded.ar(fx), F.Folded.t(fx), x)

def gcast(+ar: O.Arena, +x: U32, +dt: S.Dt) -> O.Found:
  +fx = F.folded(ar)
  gcast.of(gcast.same(gcast.dt(fx, x), dt), ar, x, dt)

# `mask.cast(dtypes.bool)` from `partial_store_gradient` (gradient.py:63) is NOT reached by
def gconst_raw(+ar: O.Arena, +v: O.Const) -> O.Found: O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{v}, O.TNone{})

# THE ORDER AS A `src[1]` -- UPSTREAM's `_mop` (ops.py:784,790-791) BUILDS A PERMUTE AS
type GStk is Data:
  GStk{ar: O.Arena, acc: List<&2, U32>}

def GStk.ar(+s: GStk) -> O.Arena:
  match s:
    case GStk{ar, acc}: ar

def GStk.acc(+s: GStk) -> List<&2, U32>:
  match s:
    case GStk{ar, acc}: acc

def gstk.push(+ar: O.Arena, acc: List<&2, U32>, v: U32) -> GStk:
  +c = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(v)}}, O.TNone{})
  GStk{O.Found.ar(c), List.append(&2, U32, acc, [O.Found.i(c)])}

def gstk.go(ys: List<&2, U32>, +s: GStk) -> O.Found:
  match ys:
    case Nil{}:
      O.UOp.new(GStk.ar(s), O.OpsSTACK{}, GStk.acc(s), O.ANone{}, O.TNone{})
    case v <> t:
      gstk.go(t, gstk.push(GStk.ar(s), GStk.acc(s), v))

# `shape_to_shape_arg` DOES (`ops.py:112`: `return src[0] if len(src) == 1 else
def gstkN(+ar: O.Arena, ys: List<&2, U32>) -> O.Found:
  O.shape_arg_found(ar, ys)

def gconst.go(+ar: O.Arena, +v: O.Const) -> O.Found:
  +c = gconst_raw(ar, v)
  gcast(O.Found.ar(c), O.Found.i(c), S.single())

def gconst(+ar: O.Arena, +v: O.Const) -> O.Found: gconst.go(ar, v)

# `x + y` -- `elementwise.py:267`, `alu(Ops.ADD)`.
def gadd(+ar: O.Arena, x: U32, y: U32) -> O.Found: gnew(ar, O.OpsADD{}, [x, y], O.ANone{})

# `x * y` -- `elementwise.py:273`, `alu(Ops.MUL)`. `MUL` IS commutative
def gmul(+ar: O.Arena, x: U32, y: U32) -> O.Found: gnew(ar, O.OpsMUL{}, [x, y], O.ANone{})

# `elementwise.py:74-76` defines `neg` as `alu(Ops.NEG)`, but by the time a gradient rule sees
def gneg.go(+ar: O.Arena, x: U32) -> O.Found:
  +m = gconst_raw(ar, k_fmone())
  gmul(O.Found.ar(m), x, O.Found.i(m))

def gneg(+ar: O.Arena, x: U32) -> O.Found: gneg.go(ar, x)

# and `sub()` (elementwise.py:270) spells it, but the tree a gradient rule sees is the
def gsub.go(+ar: O.Arena, x: U32, y: U32) -> O.Found:
  +n = gneg(ar, y)
  gadd(O.Found.ar(n), x, O.Found.i(n))

def gsub(+ar: O.Arena, x: U32, y: U32) -> O.Found: gsub.go(ar, x, y)

# `where(mask, a, b)` -- `elementwise.py:455`, `mask.where(value, self)`, so `Ops.WHERE`
def gwhere(+ar: O.Arena, m: U32, a: U32, b: U32) -> O.Found: gnew(ar, O.OpsWHERE{}, [m, a, b], O.ANone{})

# rule (gradient.py:79) spells both `(x>y)` and `(x<y)`, which are the SAME op with the
def gcmplt(+ar: O.Arena, x: U32, y: U32) -> O.Found: gnew(ar, O.OpsCMPLT{}, [x, y], O.ANone{})

#   `tinygrad/mixin/elementwise.py:335-336`  `eq` IS `return self._binop(Ops.CMPEQ, x, False)`
def geq(+ar: O.Arena, x: U32, y: U32) -> O.Found: gnew(ar, O.OpsCMPEQ{}, [x, y], O.ANone{})

# `logical_not(x)` is `cast(bool).eq(False)` (`elementwise.py:57`), and `eq` is
def gnot(+ar: O.Arena, x: U32) -> O.Found:
  +t = gconst_raw(ar, O.CBool{False{}})
  gnew(O.Found.ar(t), O.OpsCMPEQ{}, [x, O.Found.i(t)], O.ANone{})

# `x.pow(e)` -- `elementwise.py:567`, `alu(Ops.POW, exponent)`.
def gpow(+ar: O.Arena, b: U32, e: U32) -> O.Found: gnew(ar, O.OpsPOW{}, [b, e], O.ANone{})

# THE UNARY ALU. Each is a unary `alu` in Python (`elementwise.py:480-536`), and each is
def glog2(+ar: O.Arena, x: U32) -> O.Found: gnew(ar, O.OpsLOG2{}, [x], O.ANone{})
def gexp2(+ar: O.Arena, x: U32) -> O.Found: gnew(ar, O.OpsEXP2{}, [x], O.ANone{})
def gsin(+ar: O.Arena, x: U32) -> O.Found: gnew(ar, O.OpsSIN{}, [x], O.ANone{})
def gsqrt(+ar: O.Arena, x: U32) -> O.Found: gnew(ar, O.OpsSQRT{}, [x], O.ANone{})
def grecip(+ar: O.Arena, x: U32) -> O.Found: gnew(ar, O.OpsRECIP{}, [x], O.ANone{})
def gtrunc(+ar: O.Arena, x: U32) -> O.Found: gnew(ar, O.OpsTRUNC{}, [x], O.ANone{})

# this file. `div` (elementwise.py:229-259) is
def gdiv(+ar: O.Arena, x: U32, y: U32) -> O.Found:
  +r = grecip(ar, y)
  gmul(O.Found.ar(r), x, O.Found.i(r))


# gradient -- `gradient.py:65` "ctx is grad_output") and `self` (the node being


# --- 0. CAST -- gradient.py:67. `(ctx.cast(ret.src[0].dtype),)`
def dt_of(m: Maybe<&2, S.Dt>) -> Maybe<&2, S.Dt>: m

def gr_0.src(ar: O.Arena, self: U32) -> U32: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)

def gr_0.dt(ar: O.Arena, tb: F.Table, self: U32) -> Maybe<&2, S.Dt>:
  dt_of(F.fold.dt(ar, tb, self))

def gr_0.fire(dt: S.Dt, +ar: O.Arena, ctx: U32) -> GRes:
  +f = gcast(ar, ctx, dt)
  fired([O.Found.i(f)], O.Found.ar(f))

def gr_0.pick(m: Maybe<&2, S.Dt>, +ar: O.Arena, +ctx: U32) -> GRes:
  match m:
    case Some{dt}: gr_0.fire(dt, ar, ctx)
    case None{}: GSkip{}

def gr_0.go(+ar: O.Arena, ctx: U32, +self: U32, +fx: F.Folded) -> GRes:
  gr_0.pick(gr_0.dt(F.Folded.ar(fx), F.Folded.t(fx), gr_0.src(ar, self)), ar, ctx)

def gr_0(+ar: O.Arena, +ctx: U32, self: U32) -> GRes: gr_0.go(ar, ctx, self, F.folded(ar))

# --- 1. RECIP -- gradient.py:68. `(-ctx * ret * ret,)`
def gr_1.go(+ar: O.Arena, ctx: U32, +ret: U32) -> GRes:
  +f1 = gneg(ar, ctx)
  +f2 = gmul(O.Found.ar(f1), O.Found.i(f1), ret)
  +f3 = gmul(O.Found.ar(f2), O.Found.i(f2), ret)
  fired([O.Found.i(f3)], O.Found.ar(f3))

def gr_1(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_1.go(ar, ctx, self)

# --- 2. SIN -- gradient.py:69. `((math.pi/2 - ret.src[0]).sin() * ctx,)`
def gr_2.go(+ar: O.Arena, ctx: U32, +ret: U32) -> GRes:
  +c = gconst_raw(ar, k_pi_2())
  +f1 = gsub(O.Found.ar(c), O.Found.i(c), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(c), ret)), U32.to_nat(0)), 0))
  +f2 = gsin(O.Found.ar(f1), O.Found.i(f1))
  +f3 = gmul(O.Found.ar(f2), O.Found.i(f2), ctx)
  fired([O.Found.i(f3)], O.Found.ar(f3))

def gr_2(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_2.go(ar, ctx, self)

# --- 3. LOG2 -- gradient.py:70. `(ctx / (ret.src[0] * math.log(2)),)`
def gr_3.go(+ar: O.Arena, ctx: U32, +ret: U32) -> GRes:
  +c = gconst_raw(ar, k_ln2())
  +f1 = gmul(O.Found.ar(c), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(c), ret)), U32.to_nat(0)), 0), O.Found.i(c))
  +f2 = gdiv(O.Found.ar(f1), ctx, O.Found.i(f1))
  fired([O.Found.i(f2)], O.Found.ar(f2))

def gr_3(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_3.go(ar, ctx, self)

# --- 4. EXP2 -- gradient.py:71. `(ret * ctx * math.log(2),)`
def gr_4.go(+ar: O.Arena, ctx: U32, +ret: U32) -> GRes:
  +f1 = gmul(ar, ret, ctx)
  +c = gconst_raw(O.Found.ar(f1), k_ln2())
  +f2 = gmul(O.Found.ar(c), O.Found.i(f1), O.Found.i(c))
  fired([O.Found.i(f2)], O.Found.ar(f2))

def gr_4(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_4.go(ar, ctx, self)

# --- 5. SQRT -- gradient.py:72. `(ctx / (ret*2),)`
def gr_5.go(+ar: O.Arena, ctx: U32, +ret: U32) -> GRes:
  +c = gconst_raw(ar, k_ftwo())
  +f1 = gmul(O.Found.ar(c), ret, O.Found.i(c))
  +f2 = gdiv(O.Found.ar(f1), ctx, O.Found.i(f1))
  fired([O.Found.i(f2)], O.Found.ar(f2))

def gr_5(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_5.go(ar, ctx, self)

# --- 6. TRUNC -- gradient.py:73. `(ctx.const_like(0),)`
def gr_6.go(+ar: O.Arena, ctx: U32, +ret: U32) -> GRes:
  +c = gconst(ar, k_fzero())
  fired([O.Found.i(c)], O.Found.ar(c))

def gr_6(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_6.go(ar, ctx, self)


# --- 9. ADD -- gradient.py:75. `(ctx, ctx)`
def gr_9(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: fired([ctx, ctx], ar)

# --- 10. POW -- gradient.py:76-77.
def gr_10.zero(+ar: O.Arena) -> O.Found: gconst_raw(ar, k_fzero())
def gr_10.one(+ar: O.Arena) -> O.Found: gconst_raw(ar, k_fone())
def gr_10.neginf(+ar: O.Arena) -> O.Found: gconst(ar, k_neginf())

# `e.eq(0).where(e, e*b.pow(e-1))` -- gradient.py:77, read left to right. The `e *` is
def gr_10.dx(+ar: O.Arena, +ctx: U32, +b: U32, +e: U32) -> O.Found:
  +z = gr_10.zero(ar)
  +n = geq(O.Found.ar(z), e, O.Found.i(z))
  +q = gr_10.one(O.Found.ar(n))
  +d = gsub(O.Found.ar(q), e, O.Found.i(q))
  +p = gpow(O.Found.ar(d), b, O.Found.i(d))
  +m = gmul(O.Found.ar(p), e, O.Found.i(p))
  +w = gwhere(O.Found.ar(m), O.Found.i(n), e, O.Found.i(m))
  gmul(O.Found.ar(w), ctx, O.Found.i(w))

def gr_10.de(+ar: O.Arena, +ctx: U32, +b: U32, +e: U32, +ret: U32) -> O.Found:
  +z = gr_10.zero(ar)
  +q = geq(O.Found.ar(z), b, O.Found.i(z))
  +lt = gcmplt(O.Found.ar(q), e, O.Found.i(z))
  +ni = gr_10.neginf(O.Found.ar(lt))
  +n = gwhere(O.Found.ar(ni), O.Found.i(lt), O.Found.i(ni), O.Found.i(z))
  +lg = glog2(O.Found.ar(n), b)
  +rb = gmul(O.Found.ar(lg), ret, O.Found.i(lg))
  +t = gconst_raw(O.Found.ar(rb), k_ln2())
  +m = gmul(O.Found.ar(t), O.Found.i(rb), O.Found.i(t))
  +r = gwhere(O.Found.ar(m), O.Found.i(q), O.Found.i(n), O.Found.i(m))
  gmul(O.Found.ar(r), ctx, O.Found.i(r))

def gr_10.go(+ar: O.Arena, +ctx: U32, +b: U32, +e: U32, +ret: U32) -> GRes:
  +f0 = gr_10.dx(ar, ctx, b, e)
  +f1 = gr_10.de(O.Found.ar(f0), ctx, b, e, ret)
  fired([O.Found.i(f0), O.Found.i(f1)], O.Found.ar(f1))

def gr_10(+ar: O.Arena, +ctx: U32, +self: U32) -> GRes:
  gr_10.go(ar, ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0), self)

# --- 11. MAX -- gradient.py:78-79.
def gr_11.inner(+ar: O.Arena, +ctx: U32, +x: U32, +y: U32) -> O.Found:
  +c = gcmplt(ar, x, y)
  +e = geq(O.Found.ar(c), x, y)
  +hf = gconst_raw(O.Found.ar(e), k_fhalf())
  +hm = gmul(O.Found.ar(hf), ctx, O.Found.i(hf))
  +zt = gconst_raw(O.Found.ar(hm), k_fzero())
  gwhere(O.Found.ar(zt), O.Found.i(e), O.Found.i(hm), O.Found.i(zt))

def gr_11.outer(+ar: O.Arena, +ctx: U32, +inner: U32, +lt: U32) -> O.Found:
  gwhere(ar, lt, ctx, inner)

def gr_11.go(+ar: O.Arena, +ctx: U32, +x: U32, +y: U32) -> GRes:
  +iw = gr_11.inner(ar, ctx, x, y)
  # `(x>y)` -- `CMPLT(y, x)`.  The `lt` is the OUTER mask's src 0.
  +gt = gcmplt(O.Found.ar(iw), y, x)
  # `(x<y)` -- `CMPLT(x, y)`.
  +lt = gcmplt(O.Found.ar(gt), x, y)
  +f0 = gr_11.outer(O.Found.ar(lt), ctx, O.Found.i(iw), O.Found.i(gt))
  +f1 = gr_11.outer(O.Found.ar(f0), ctx, O.Found.i(iw), O.Found.i(lt))
  fired([O.Found.i(f0), O.Found.i(f1)], O.Found.ar(f1))

def gr_11(+ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_11.go(ar, ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))

# --- 12. MUL -- gradient.py:80. `(ret.src[1]*ctx, ret.src[0]*ctx)`
def gdim_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  match a:
    case Nil{}:
      match b:
        case Nil{}: True{}
        case _: False{}
    case x <> t:
      match b:
        case Nil{}: False{}
        case y <> u: Bool.and(U32.is_eq(x, y), gdim_eq(t, u))

def greshape(+ar: O.Arena, +x: U32, +ds: List<&2, U32>) -> O.Found:
  +sk = O.shape_arg_found(ar, ds)
  O.UOp.new(O.Found.ar(sk), O.OpsRESHAPE{},
            List.append(&2, U32, [x], [O.Found.i(sk)]), O.ANone{}, O.TNone{})

def gdims(+ar: O.Arena, +u: U32) -> List<&2, U32>:
  IX.rr_dims(ar, F.Folded.t(F.folded(ar)), u)

# --- THE SHAPED-EDGE GRADIENT REDUCTION -- gradient.py:131-133 -------------------------------
def gshape.of(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Maybe<&2, List<&2, U32>>:
  match m:
    case Some{Some{ds}}: Some{IX.rr_dims.go(ds, Nil{})}
    case _: None{}

def gshape(+ar: O.Arena, +u: U32) -> Maybe<&2, List<&2, U32>>:
  gshape.of(F.fold.shape(ar, F.Folded.t(F.folded(ar)), u))

def gedge.range.go(fuel: Nat, +n: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match fuel:
    case 0n: acc
    case 1n++p:
      +v = U32.sub(U32.sub(n, U32.from_nat(p)), 1)
      gedge.range.go(p, n, List.append(&2, U32, acc, [v]))

def gedge.range(+n: U32) -> List<&2, U32>:
  gedge.range.go(U32.to_nat(n), n, Nil{})

def gedge.has(+xs: List<&2, U32>, +k: U32) -> Bool:
  match xs:
    case Nil{}: False{}
    case +x <> t: Bool.or(U32.is_eq(x, k), gedge.has(t, k))

def gedge.dimat.go(vs: List<&2, U32>, +i: U32, +x: U32) -> U32:
  match vs:
    case Nil{}: 1
    case +v <> t:
      Bool.pick(U32, U32.is_eq(i, x), v, gedge.dimat.go(t, U32.add(i, 1), x))

def gedge.dimat(vs: List<&2, U32>, +x: U32) -> U32:
  gedge.dimat.go(vs, 0, x)

# `reduce_axis = tuple(x for x in axis if self.shape[x] != 1)` (ops.py:626-627).
def gedge.rd.go(+axis: List<&2, U32>, +vs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match axis:
    case Nil{}: acc
    case +ax <> t:
      gedge.rd.go(t, vs, Bool.pick(List<&2, U32>,
        Bool.not(U32.is_eq(gedge.dimat(vs, ax), 1)),
        List.append(&2, U32, acc, [ax]), acc))

# `self.permute(perm)`, `perm = reduce_axis + the axes not in reduce_axis` (ops.py:630), with
def gedge.lead.go(+rn: List<&2, U32>, +i: U32, ok: Bool) -> Bool:
  match rn:
    case Nil{}: ok
    case +x <> t: gedge.lead.go(t, U32.add(i, 1), Bool.and(ok, U32.is_eq(x, i)))

def gedge.perm.of(lead: Bool, +ar: O.Arena, +v: U32, +pn: List<&2, U32>) -> O.Found:
  match lead:
    case True{}: O.Found{ar, v}
    case _:
      +sk = O.shape_arg_found(ar, pn)
      O.UOp.new(O.Found.ar(sk), O.OpsPERMUTE{}, [v, O.Found.i(sk)], O.ANone{}, O.TNone{})

def gedge.others.go(+ks: List<&2, U32>, +rn: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ks:
    case Nil{}: acc
    case +k <> t:
      gedge.others.go(t, rn,
        Bool.pick(List<&2, U32>, gedge.has(rn, k), acc, List.append(&2, U32, acc, [k])))

# `tuple(s for i, s in enumerate(self.shape) if i not in axis)` (ops.py:629, :633).
def gedge.drop.go(+vs: List<&2, U32>, +i: U32, +axis: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match vs:
    case Nil{}: acc
    case +v <> t:
      gedge.drop.go(t, U32.add(i, 1), axis, Bool.pick(List<&2, U32>, gedge.has(axis, i), acc,
        List.append(&2, U32, acc, [v])))

# `._rop(Ops.ADD, axis)` -- ops.py:624-633 for the ONE call the edge reduction makes: the
def gedge.tail(same: Bool, +ar: O.Arena, +rn: O.Found, +vs: List<&2, U32>, +axis: List<&2, U32>) -> O.Found:
  match same:
    case True{}: rn
    case _: greshape(ar, O.Found.i(rn), gedge.drop.go(vs, 0, axis, Nil{}))

def gedge.rop.hasrd(+rd: List<&2, U32>, +ar: O.Arena, +v: U32, +axis: List<&2, U32>, +vs: List<&2, U32>) -> O.Found:
  match rd:
    case Nil{}: greshape(ar, v, gedge.drop.go(vs, 0, axis, Nil{}))
    case _:
      +nd = U32.from_nat(List.length(&2, U32, vs))
      +pn = List.concat(&2, U32, [rd, gedge.others.go(gedge.range(nd), rd, Nil{})])
      +pm = gedge.perm.of(gedge.lead.go(rd, 0, True{}), ar, v, pn)
      +rn = gnew(O.Found.ar(pm), O.OpsREDUCE{}, [O.Found.i(pm)],
                 O.AReduce{O.OpsADD{}, U32.from_nat(List.length(&2, U32, rd))})
      gedge.tail(O.eq_u32(axis, rd), O.Found.ar(rn), rn, vs, axis)

# `broadcast_axes` (uop/ops.py:93-96), CONCRETE: `resolve(s == 1, default=False)` is plain
def gbaxes.drop(+vs: List<&2, U32>, +n: U32) -> Maybe<&2, List<&2, U32>>:
  match vs:
    case Nil{}: Bool.pick(Maybe<&2, List<&2, U32>>, U32.is_zero(n), Some{vs}, None{})
    case _ <> t:
      Bool.pick(Maybe<&2, List<&2, U32>>, U32.is_zero(n), Some{vs}, gbaxes.drop(t, U32.sub(n, 1)))

def gbaxes.go(+ks: List<&2, U32>, +nleft: U32, +vs: List<&2, U32>, +i: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match ks:
    case Nil{}: acc
    case +k <> t:
      +v = gedge.dimat(vs, i)
      gbaxes.go(t, nleft, vs, U32.add(i, 1), Bool.pick(List<&2, U32>,
        Bool.and(U32.is_eq(k, 1), Bool.not(U32.is_eq(v, 1))),
        List.append(&2, U32, acc, [U32.add(nleft, i)]), acc))

def gbaxes.of(neg: Bool, +ks: List<&2, U32>, +vs: List<&2, U32>) -> Maybe<&2, List<&2, U32>>:
  match neg:
    case True{}: None{}
    case _:
      +nleft = U32.sub(U32.from_nat(List.length(&2, U32, vs)), U32.from_nat(List.length(&2, U32, ks)))
      +vs2 = Maybe.default(&2, List<&2, U32>, gbaxes.drop(vs, nleft), Nil{})
      Some{List.concat(&2, U32, [gedge.range(nleft), gbaxes.go(ks, nleft, vs2, 0, Nil{})])}

# --- 14. REDUCE -- gradient.py:82. `reduce_gradient(ctx, ret, ret.arg[0])`
def gr_13.go(+ar: O.Arena, +ctx: U32, +ret: U32) -> GRes:
  +z = gconst(ar, k_fzero())
  +f1 = gwhere(O.Found.ar(z), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(z), ret)), U32.to_nat(0)), 0), ctx, O.Found.i(z))
  +f2 = gwhere(O.Found.ar(f1), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(f1), ret)), U32.to_nat(0)), 0), O.Found.i(z), ctx)
  fired([0, O.Found.i(f1), O.Found.i(f2)], O.Found.ar(f2))

def gr_13(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_13.go(ar, ctx, self)

def gbcast(+ar: O.Arena, +ctx: U32, +ds: List<&2, U32>) -> GRes:
  +f = BC.bcast(ar, ctx, ds)
  fired([O.Found.i(f)], O.Found.ar(f))

def bcast_node(+ar: O.Arena, +x: U32, +ds: List<&2, U32>) -> O.Found:
  +g = gbcast(ar, x, ds)
  O.Found{gs_ar(g), gs_get(g, 0n)}

def gr_14.naxes.of(a: O.Arg) -> U32:
  match a:
    case O.AReduce{rop, num_axes}: num_axes
    case _: 0

def gr_14.naxes(+ar: O.Arena, +self: U32) -> U32: gr_14.naxes.of(O.Node.arg(O.Arena.node(ar, self)))

# THE ACC DTYPE IS NOT AN ARBITRARY CHOICE (gradient.py:11): the TIE COUNT can overflow the
def gr_14.max(+ar: O.Arena, +ctx: U32, +self: U32, +src: U32) -> GRes:
  +m0 = geq(ar, src, self)
  +m1 = gcast(O.Found.ar(m0), O.Found.i(m0), S.single())
  +cnt = gnew(O.Found.ar(m1), O.OpsREDUCE{}, [O.Found.i(m1)],
              O.AReduce{O.OpsADD{}, gr_14.naxes(O.Found.ar(m1), self)})
  +q = gnew(O.Found.ar(cnt), O.OpsDIV{}, [O.Found.i(m1), O.Found.i(cnt)], O.ANone{})
  +g = gmul(O.Found.ar(q), O.Found.i(q), ctx)
  fired([O.Found.i(g)], O.Found.ar(g))

def gr_14.rop.of(a: O.Arg) -> O.Op:
  match a:
    case O.AReduce{rop, num_axes}: rop
    case _: O.OpsADD{}

def gr_14.rop(+ar: O.Arena, +self: U32) -> O.Op: gr_14.rop.of(O.Node.arg(O.Arena.node(ar, self)))

def gr_14.go(rop: O.Op, +ar: O.Arena, +ctx: U32, +self: U32) -> GRes:
  match rop:
    case O.OpsADD{}: gbcast(ar, ctx, gdims(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))
    case O.OpsMAX{}: gr_14.max(ar, ctx, self, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))
    case _: GSkip{}

def gr_14(+ar: O.Arena, +ctx: U32, +self: U32) -> GRes:
  gr_14.go(gr_14.rop(ar, self), ar, ctx, self)

# --- 15. CONTIGUOUS_BACKWARD -- gradient.py:82. `(ctx.contiguous(),)`
def gscalar.of(m: Maybe<&2, List<&2, U32>>) -> Bool:
  match m:
    case Some{ds}: U32.is_zero(U32.from_nat(List.length(&2, U32, ds)))
    case _: False{}

def gscalar(+ar: O.Arena, +u: U32) -> Bool:
  gscalar.of(gshape(ar, u))

def gmul_bc.xs(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  +f = bcast_node(ar, x, gdims(ar, y))
  gmul(O.Found.ar(f), O.Found.i(f), y)

def gmul_bc.ys(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  +f = bcast_node(ar, y, gdims(ar, x))
  gmul(O.Found.ar(f), x, O.Found.i(f))

def gmul_bc.pick(xs: Bool, ys: Bool, +ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  match xs:
    case True{} : gmul_bc.xs(ar, x, y)
    case False{}:
      match ys:
        case True{} : gmul_bc.ys(ar, x, y)
        case False{}: gmul(ar, x, y)

def gmul_bc(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  gmul_bc.pick(gscalar(ar, x), gscalar(ar, y), ar, x, y)

def gr_12.go(+ar: O.Arena, +ctx: U32, +ret: U32) -> GRes:
  +f1 = gmul_bc(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, ret)), U32.to_nat(1)), 0), ctx)
  +f2 = gmul_bc(O.Found.ar(f1), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(f1), ret)), U32.to_nat(0)), 0), ctx)
  fired([O.Found.i(f1), O.Found.i(f2)], O.Found.ar(f2))

def gr_12(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_12.go(ar, ctx, self)

# --- 13. WHERE -- gradient.py:81.
def gr_15(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 16. STAGE -- gradient.py:84. `(ctx,)`
def gr_16(ar: O.Arena, ctx: U32, +self: U32) -> GRes: fired([ctx], ar)

# --- 17. RESHAPE -- gradient.py:85. `(ctx.reshape(ret.src[0].shape), None)`
def gr_17.mk(+ar: O.Arena, +ctx: U32, +ds: List<&2, U32>) -> GRes:
  +f = greshape(ar, ctx, ds)
  fired([O.Found.i(f), 0], O.Found.ar(f))

def gr_17.pick(same: Bool, +ar: O.Arena, +ctx: U32, +ds: List<&2, U32>) -> GRes:
  match same:
    case True{} : fired([ctx, 0], ar)
    case False{}: gr_17.mk(ar, ctx, ds)

def gr_17(+ar: O.Arena, +ctx: U32, +self: U32) -> GRes:
  +ds = gdims(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))
  gr_17.pick(gdim_eq(gdims(ar, ctx), ds), ar, ctx, ds)

# --- 18. EXPAND -- gradient.py:86. `(ctx, None)`
def gr_18(ar: O.Arena, ctx: U32, +self: U32) -> GRes: fired([ctx, 0], ar)

# --- 19. PAD -- gradient.py:87.
def gr_19(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 20. SHRINK -- gradient.py:88.
def gr_20(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# THE TABLE IS IN `.agents/slop/tables/mixin-gradient-780.md` -- --- 21. PERMUTE -- gradient.py:89. `(ctx.permute(argsort(ret.marg)),)`
def gr_21_marg.const(+ar: O.Arena, s: U32) -> U32:
  H.lo32(Maybe.default(&2, H.I64, F.const_i64(O.Node.arg(O.Arena.node(ar, s))), H.i64_of_i32(0)))

def gr_21_marg.go(+ar: O.Arena, ss: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}   : acc
    case s <> t  : gr_21_marg.go(ar, t, List.append(&2, U32, acc, [gr_21_marg.const(ar, s)]))

def gr_21_marg.of(+ar: O.Arena, self: U32) -> List<&2, U32>:
  gr_21_marg.go(ar, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))), Nil{})

def gr_21_marg(+ar: O.Arena, self: U32) -> List<&2, U32>:
  gr_21_marg.of(ar, self)

def gr_21_id.go(xs: List<&2, U32>, +i: U32, acc: Bool) -> Bool:
  match xs:
    case Nil{}: acc
    case h <> t: gr_21_id.go(t, U32.add(i, 1), Bool.and(acc, U32.is_eq(h, i)))

def gr_21_is_id(xs: List<&2, U32>) -> Bool: gr_21_id.go(xs, 0, True{})

# THE PERMUTE NODE: `ctx._mop(Ops.PERMUTE, arg=order_arg)` -- ops.py:799-815.  For a
def gr_21.build(+ar: O.Arena, +ctx: U32, inv: List<&2, U32>) -> GRes:
  +sk = gstkN(ar, inv)
  +n = gnew(O.Found.ar(sk), O.OpsPERMUTE{}, [ctx, O.Found.i(sk)], O.ANone{})
  fired([O.Found.i(n)], O.Found.ar(n))

def gr_21.pick(is_id: Bool, +ar: O.Arena, +ctx: U32, inv: List<&2, U32>) -> GRes:
  match is_id:
    case True{}: fired([ctx], ar)
    case _: gr_21.build(ar, ctx, inv)

def gr_21.go(+ar: O.Arena, +ctx: U32, +self: U32) -> GRes:
  +inv = H.argsort_u32(gr_21_marg(ar, self))
  gr_21.pick(gr_21_is_id(inv), ar, ctx, inv)

def gr_21(ar: O.Arena, ctx: U32, self: U32) -> GRes: gr_21.go(ar, ctx, self)

# --- 23. STACK -- gradient.py:91. `tuple(ctx[i] for i in range(len(ret.src)))`
def gr_22(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 24. COPY -- gradient.py:90.
def gr_23(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 25. UNSHARD -- gradient.py:91. `ctx.shard(ret.device, ret.axis).src`
def gr_24(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 26. SINK -- gradient.py:94. `ctx.src`
def gr_25(+ar: O.Arena, +ctx: U32, +self: U32) -> GRes: fired(O.Node.src(O.Arena.node(ar, ctx)), ar)

# --- 27. AFTER with a CALL -- gradient.py:95-96.
def gr_26(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 28. AFTER, ordering-only -- gradient.py:96-97.
def gr_27(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 29. AFTER, clone/assign -- gradient.py:101. `(None, ctx)`
def gr_29_dest(ar: O.Arena, self: U32) -> U32: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)
def gr_29_call(ar: O.Arena, self: U32) -> U32: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0)
def gr_29_stored(ar: O.Arena, k: U32) -> U32: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, k)), U32.to_nat(0)), 0)

def gr_29_same.pick(a: U32, b: U32) -> Bool: U32.is_eq(a, b)

def gr_29_same.go(+ar: O.Arena, +self: U32) -> Bool:
  gr_29_same.pick(gr_29_dest(ar, self), gr_29_stored(ar, gr_29_call(ar, self)))

def gr_29_same(+ar: O.Arena, +self: U32) -> Bool: gr_29_same.go(ar, self)

def gr_28.pick(ok: Bool, ar: O.Arena, +ctx: U32) -> GRes:
  match ok:
    case True{}: fired([0, ctx], ar)
    case False{}: GSkip{}

def gr_28.go(+ar: O.Arena, +ctx: U32, self: U32) -> GRes: gr_28.pick(gr_29_same(ar, self), ar, ctx)

def gr_28(+ar: O.Arena, +ctx: U32, self: U32) -> GRes: gr_28.go(ar, ctx, self)

# --- 30. AFTER, partial store -- gradient.py:100-101. `partial_store_gradient(ctx, dest, view)`
def gr_29(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 31. STORE -- gradient.py:104. `(None, ctx)`
def gr_30(ar: O.Arena, ctx: U32, +self: U32) -> GRes: fired([0, ctx], ar)

# --- 32. BITCAST -- gradient.py:106. `(None,)`
def gr_31(ar: O.Arena, ctx: U32, +self: U32) -> GRes: fired([0], ar)

# THE TABLE IS IN `.agents/slop/tables/mixin-gradient-1056.md` -- THE DRIVER -- `reduce_gradient` (gradient.py:8-18) and `call_gradient` (:20-50) are

def gr_table() -> O.PMEntrys:
  O.PMEntrys{[
    O.PMEntry{0,  [O.OpsCAST{}],                Nil{}},                        # 67
    O.PMEntry{1,  [O.OpsRECIP{}],           Nil{}},                        # 68
    O.PMEntry{2,  [O.OpsSIN{}],                  Nil{}},                        # 69
    O.PMEntry{3,  [O.OpsLOG2{}],                 Nil{}},                        # 70
    O.PMEntry{4,  [O.OpsEXP2{}],                 Nil{}},                        # 71
    O.PMEntry{5,  [O.OpsSQRT{}],                 Nil{}},                        # 72
    O.PMEntry{6,  [O.OpsTRUNC{}],                Nil{}},                        # 73
    O.PMEntry{9,  [O.OpsADD{}],                  Nil{}},                        # 75
    O.PMEntry{10, [O.OpsPOW{}],                  Nil{}},                        # 76
    O.PMEntry{11, [O.OpsMAX{}],                  Nil{}},                        # 78
    O.PMEntry{12, [O.OpsMUL{}],                  Nil{}},                        # 80
    O.PMEntry{13, [O.OpsWHERE{}],                Nil{}},                        # 81
    O.PMEntry{14, [O.OpsREDUCE{}],               Nil{}},                        # 82
    O.PMEntry{15, [O.OpsCONTIGUOUS_BACKWARD{}],   Nil{}},                        # 83
    O.PMEntry{16, [O.OpsSTAGE{}],                Nil{}},                        # 84
    O.PMEntry{17, [O.OpsRESHAPE{}],              Nil{}},                        # 85
    O.PMEntry{18, [O.OpsEXPAND{}],               Nil{}},                        # 86
    O.PMEntry{19, [O.OpsPAD{}],                  Nil{}},                        # 87
    O.PMEntry{20, [O.OpsSHRINK{}],               Nil{}},                        # 88
    O.PMEntry{21, [O.OpsPERMUTE{}],              Nil{}},                        # 89
    O.PMEntry{22, [O.OpsSTACK{}],                Nil{}},                        # 91
    O.PMEntry{23, [O.OpsCOPY{}],                 Nil{}},                        # 92
    O.PMEntry{24, [O.OpsUNSHARD{}],              Nil{}},                        # 93
    O.PMEntry{25, [O.OpsSINK{}],                 Nil{}},                        # 94
    O.PMEntry{26, [O.OpsAFTER{}],                [O.OpsCALL{}]},                # 95
    O.PMEntry{27, [O.OpsAFTER{}],                [O.OpsSTORE{}]},               # 98
    O.PMEntry{28, [O.OpsAFTER{}],                [O.OpsSTORE{}]},               # 101
    O.PMEntry{29, [O.OpsAFTER{}],                [O.OpsSTORE{}]},               # 102
    O.PMEntry{30, [O.OpsSTORE{}],                Nil{}},                        # 104
    O.PMEntry{31, [O.OpsBITCAST{}],              Nil{}}]}                       # 106



def gr_dispatch.go(tag: U32, +ar: O.Arena, +ctx: U32, self: U32) -> GRes:
  match tag:
    case 0: gr_0(ar, ctx, self)
    case 1: gr_1(ar, ctx, self)
    case 2: gr_2(ar, ctx, self)
    case 3: gr_3(ar, ctx, self)
    case 4: gr_4(ar, ctx, self)
    case 5: gr_5(ar, ctx, self)
    case 6: gr_6(ar, ctx, self)
    case 9: gr_9(ar, ctx, self)
    case 10: gr_10(ar, ctx, self)
    case 11: gr_11(ar, ctx, self)
    case 12: gr_12(ar, ctx, self)
    case 13: gr_13(ar, ctx, self)
    case 14: gr_14(ar, ctx, self)
    case 15: gr_15(ar, ctx, self)
    case 16: gr_16(ar, ctx, self)
    case 17: gr_17(ar, ctx, self)
    case 18: gr_18(ar, ctx, self)
    case 19: gr_19(ar, ctx, self)
    case 20: gr_20(ar, ctx, self)
    case 21: gr_21(ar, ctx, self)
    case 22: gr_22(ar, ctx, self)
    case 23: gr_23(ar, ctx, self)
    case 24: gr_24(ar, ctx, self)
    case 25: gr_25(ar, ctx, self)
    case 26: gr_26(ar, ctx, self)
    case 27: gr_27(ar, ctx, self)
    case 28: gr_28(ar, ctx, self)
    case 29: gr_29(ar, ctx, self)
    case 30: gr_30(ar, ctx, self)
    case 31: gr_31(ar, ctx, self)
    case _: GSkip{}

def gr_dispatch(tag: U32, +ar: O.Arena, +ctx: U32, self: U32) -> GRes:
  gr_dispatch.go(tag, ar, ctx, self)

# ONE RULE'S ENTRY CONDITIONS, which is Python's `_get_clause` (upat.py:163) with the
def gr_claimed(ops: List<&2, O.Op>, ar: O.Arena, self: U32) -> Bool:
  O.op_in(ops, O.Node.op(O.Arena.node(ar, self)))

def gr_rej.go(+have: List<&2, O.Op>, rej: List<&2, O.Op>) -> Bool:
  match rej:
    case Nil{}: True{}
    case o <> t: Bool.and(O.op_in(have, o), gr_rej.go(have, t))

# `ler` is `{u.op for u in uop.src}` -- tinygrad/uop/ops.py:1615 -- over EVERY src. ops.bend's own
def gr_ler.put(o: O.Op, acc: List<&2, O.Op>) -> List<&2, O.Op>:
  List.append(&2, O.Op, acc, [o])

def gr_ler.go(srcs: List<&2, U32>, +ar: O.Arena, acc: List<&2, O.Op>) -> List<&2, O.Op>:
  match srcs:
    case Nil{}: acc
    case s <> t: gr_ler.go(t, ar, gr_ler.put(O.Node.op(O.Arena.node(ar, s)), acc))

def gr_ler(+ar: O.Arena, self: U32) -> List<&2, O.Op>:
  gr_ler.go(O.Node.src(O.Arena.node(ar, self)), ar, Nil{})

def gr_try.pick(ok: Bool, tag: U32, +ar: O.Arena, +ctx: U32, +self: U32) -> GRes:
  match ok:
    case True{}: gr_dispatch(tag, ar, ctx, self)
    case False{}: GSkip{}

def gr_try(+ar: O.Arena, +ctx: U32, +self: U32, +e: O.PMEntry) -> GRes:
  gr_try.pick(Bool.and(gr_claimed(O.PMEntry.ops(e), ar, self),
                       gr_rej.go(gr_ler(ar, self), O.PMEntry.rej(e))),
              O.PMEntry.tag(e), ar, ctx, self)

def gr_scan(+ts: O.PMEntrys, +ar: O.Arena, +ctx: U32, +self: U32,
            todo: List<&2, O.PMEntry>, acc: GRes) -> GRes:
  match todo:
    case Nil{}: acc
    case e <> t: gr_scan(ts, ar, ctx, self, t, gs_keep(acc, gr_try(ar, ctx, self, e)))

# `pm_gradient.rewrite(t0, ctx=grads[t0])` -- gradient.py:126. FIRST non-`None`, which
def gr_rewrite(+ts: O.PMEntrys, +ar: O.Arena, +ctx: U32, +self: U32) -> GRes:
  gr_scan(ts, ar, ctx, self, O.PMEntrys.es(ts), GSkip{})


# THE WALK -- `compute_gradient` (gradient.py:116-145) and `_deepwalk` (:109-114).


# `in_target_path: dict[UOp, bool]` (gradient.py:111), as a `Data` pair of PARALLEL
type Itp is Data:
  Itp{nodes: List<&2, U32>, flags: List<&2, Bool>}

def Itp.nodes_of(x: Itp) -> List<&2, U32>:
  match x:
    case Itp{nodes, flags}: nodes

def Itp.flags_of(x: Itp) -> List<&2, Bool>:
  match x:
    case Itp{nodes, flags}: flags

def dw_read.of(hit: Bool, f: Bool, rest: Maybe<&2, Bool>) -> Maybe<&2, Bool>:
  match hit:
    case True{}: Some{f}
    case _: rest

def dw_read.go(ns: List<&2, U32>, fs: List<&2, Bool>, +x: U32) -> Maybe<&2, Bool>:
  match ns fs:
    case h <> t f <> u: dw_read.of(U32.is_eq(h, x), f, dw_read.go(t, u, x))
    case _ _: None{}

def dw_read_of(+p: Itp, x: U32) -> Bool:
  Maybe.default(&2, Bool, dw_read.go(Itp.nodes_of(p), Itp.flags_of(p), x), False{})

def dw_hit(targets: List<&2, U32>, x: U32) -> Bool:
  List.contains(U32, U32.is_eq, targets, x)

# `in_target_path[x] or x in targets` -- gradient.py:112's one conjunct, for one src.
def dw_src(+p: Itp, targets: List<&2, U32>, +x: U32) -> Bool:
  Bool.or(dw_read_of(p, x), dw_hit(targets, x))

# `any(... for x in u.src)` -- gradient.py:112. A `match` on the `Bool`, NOT a
def dw_any.of(pick: Bool, rest: Bool) -> Bool:
  match pick:
    case True{}: True{}
    case _: rest

def dw_any.go(+p: Itp, +targets: List<&2, U32>, srcs: List<&2, U32>) -> Bool:
  match srcs:
    case Nil{}: False{}
    case s <> t: dw_any.of(dw_src(p, targets, s), dw_any.go(p, targets, t))

# `cache[node] = visitor(node)` -- `topovisit`'s one line (ops.py:320), as a push.
def dw_push(+p: Itp, +x: U32, +f: Bool) -> Itp:
  Itp{List.append(&2, U32, Itp.nodes_of(p), [x]), List.append(&2, Bool, Itp.flags_of(p), [f])}

def dw_flags(+ar: O.Arena, +targets: List<&2, U32>, todo: List<&2, U32>, +p: Itp) -> Itp:
  match todo:
    case Nil{}: p
    case +x <> t: dw_flags(ar, targets, t, dw_push(p, x, dw_any.go(p, targets, O.Node.src(O.Arena.node(ar, x)))))

# `node.op is not Ops.DETACH and in_target_path[node]` -- gradient.py:114's predicate.
def dw_keep_test(ar: O.Arena, x: U32, f: Bool) -> Bool:
  Bool.and(f, Bool.not(O.eq_op(O.Node.op(O.Arena.node(ar, x)), O.OpsDETACH{})))

def dw_walk.put(test: Bool, acc: List<&2, U32>, +x: U32) -> List<&2, U32>:
  match test:
    case True{}: List.append(&2, U32, acc, [x])
    case _: acc

#   gradient.py:108 -- "compute the target path (top down)". The path is computed TOP DOWN,
def dw_walk.go(+ar: O.Arena, ns: List<&2, U32>, fs: List<&2, Bool>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ns fs:
    case +x <> t f <> u: dw_walk.go(ar, t, u, dw_walk.put(dw_keep_test(ar, x, f), acc, x))
    case _ _: acc

def dw_walk(ar: O.Arena, +p: Itp, ns: List<&2, U32>, fs: List<&2, Bool>) -> List<&2, U32>:
  dw_walk.go(ar, ns, fs, Nil{})

type Deep is Data:
  Deep{itp: Itp, walk: List<&2, U32>}

def Deep.itp_of(d: Deep) -> Itp:
  match d:
    case Deep{itp, walk}: itp

def Deep.walk_of(d: Deep) -> List<&2, U32>:
  match d:
    case Deep{itp, walk}: walk

def Deep.fill(ar: O.Arena, +p: Itp) -> Deep:
  Deep{p, dw_walk(ar, p, Itp.nodes_of(p), Itp.flags_of(p))}

def _deepwalk.vis(+ar: O.Arena, targets: List<&2, U32>, root: U32) -> Itp:
  dw_flags(ar, targets, O.UOp.toposort(O.Arena.budget(ar), ar, root), Itp{Nil{}, Nil{}})

# `_deepwalk(root, targets)` -- gradient.py:109-114. `O.UOp.toposort` is `topovisit`
def _deepwalk(root: U32, targets: List<&2, U32>, +ar: O.Arena) -> Deep:
  Deep.fill(ar, _deepwalk.vis(ar, targets, root))


# `grads: dict[UOp, UOp]` (gradient.py:118) -- TWO PARALLEL LISTS and an IN-PLACE

type Grads is Data:
  Grads{ks: List<&2, U32>, vs: List<&2, U32>}

def Grads.ks_of(g: Grads) -> List<&2, U32>:
  match g:
    case Grads{ks, vs}: ks

def Grads.vs_of(g: Grads) -> List<&2, U32>:
  match g:
    case Grads{ks, vs}: vs

def Grads.n(g: Grads) -> Nat: List.length(&2, U32, Grads.ks_of(g))

type GSlot is Data:
  GSlot{at: Nat, v: U32}

def GSlot.at_of(s: GSlot) -> Nat:
  match s:
    case GSlot{at, v}: at

def GSlot.v_of(s: GSlot) -> U32:
  match s:
    case GSlot{at, v}: v

def gslot.of(hit: Bool, i: U32, v: U32, rest: Maybe<&2, GSlot>) -> Maybe<&2, GSlot>:
  match hit:
    case True{}: Some{GSlot{U32.to_nat(i), v}}
    case _: rest

def gslot.go(+vs: List<&2, U32>, ks: List<&2, U32>, +k: U32, +i: U32) -> Maybe<&2, GSlot>:
  match ks:
    case Nil{}: None{}
    case h <> t: gslot.of(U32.is_eq(h, k), i, Maybe.default(&2, U32, List.get(&2, U32, vs, U32.to_nat(i)), 0), gslot.go(vs, t, k, U32.add(i, 1)))

def gslot(+g: Grads, k: U32) -> Maybe<&2, GSlot>:
  gslot.go(Grads.vs_of(g), Grads.ks_of(g), k, 0)

def gput.at.go(vs: List<&2, U32>, at: Nat, +v: U32) -> List<&2, U32>:
  match vs at:
    case _ <> t 0n: v <> t
    case h <> t 1n+p: h <> gput.at.go(t, p, v)
    case _ _: Nil{}

def gput.at(+g: Grads, at: Nat, +v: U32) -> Grads: Grads{Grads.ks_of(g), gput.at.go(Grads.vs_of(g), at, v)}

def gput.new(+g: Grads, +k: U32, +v: U32) -> Grads:
  Grads{List.append(&2, U32, Grads.ks_of(g), [k]), List.append(&2, U32, Grads.vs_of(g), [v])}



type CState is Data:
  CState{ar: O.Arena, g: Grads, skip: U32, hole: U32}

def CState.ar_of(s: CState) -> O.Arena:
  match s:
    case CState{ar, g, skip, hole}: ar

def CState.g_of(s: CState) -> Grads:
  match s:
    case CState{ar, g, skip, hole}: g

def CState.skip_of(s: CState) -> U32:
  match s:
    case CState{ar, g, skip, hole}: skip

def CState.hole_of(s: CState) -> U32:
  match s:
    case CState{ar, g, skip, hole}: hole

def CState.with_g(s: CState, g: Grads) -> CState:
  match s:
    case CState{ar, gg, skip, hole}: CState{ar, g, skip, hole}

def CState.with_ar(s: CState, ar: O.Arena) -> CState:
  match s:
    case CState{aa, g, skip, hole}: CState{ar, g, skip, hole}

# gradient.py:120's `continue` -- the counter `oracle_*_skip_n` reads.
def CState.one_skip(s: CState) -> CState:
  match s:
    case CState{ar, g, skip, hole}: CState{ar, g, U32.add(skip, 1), hole}

# gradient.py:130's `continue` -- the counter `oracle_*_hole_n` reads.
def CState.one_hole(s: CState) -> CState:
  match s:
    case CState{ar, g, skip, hole}: CState{ar, g, skip, U32.add(hole, 1)}

# `sink_of(r)` is `GSkip{} -> Nil{}` and `GFired{gs, ...} -> gs`, i.e. `lgrads` itself.
def sink_of(r: GRes) -> List<&2, U32>:
  match r:
    case GSkip{}: Nil{}
    case GFired{gs, ar}: gs

def cg_sum.done(+d: O.Found, at: Nat, +s: CState) -> CState:
  CState.with_ar(CState.with_g(s, gput.at(CState.g_of(s), at, O.Found.i(d))), O.Found.ar(d))

def cg_sum.grow(+sl: GSlot, +s: CState, +v: U32) -> CState:
  cg_sum.done(gadd(CState.ar_of(s), GSlot.v_of(sl), v), GSlot.at_of(sl), s)

def cg_sum.noop(is_noop: Bool, +sl: GSlot, +s: CState, +v: U32) -> CState:
  match is_noop:
    case True{}: CState.with_g(s, gput.at(CState.g_of(s), GSlot.at_of(sl), v))
    case _: cg_sum.grow(sl, s, v)

def cg_sum.add(+sl: GSlot, +s: CState, +v: U32) -> CState:
  cg_sum.noop(O.eq_op(O.Node.op(O.Arena.node(CState.ar_of(s), GSlot.v_of(sl))), O.OpsNOOP{}), sl, s, v)

#  else: grads[k] = v` -- gradient.py:134-139. THE ACCUMULATE IS THE `Some{}` ARM and it is the
def cg_sum.put(hit: Maybe<&2, GSlot>, +s: CState, +k: U32, +v: U32) -> CState:
  match hit:
    case Some{sl}: cg_sum.add(sl, s, v)
    case None{}: CState.with_g(s, gput.new(CState.g_of(s), k, v))

# `if v is None: continue` -- gradient.py:130. `gs` HOLES are index 0, which is the
def cg_hole.of(is_hole: Bool, hit: Maybe<&2, GSlot>, +s: CState, +k: U32, +v: U32) -> CState:
  match is_hole:
    case True{}: CState.one_hole(s)
    case _: cg_sum.put(hit, s, k, v)

# THE INNER LOOP, gradient.py:129-139: `for k, v in zip(t0.src, lgrads)`. ONE
def cg_puts.put(+s: CState, +k: U32, +v: U32) -> CState:
  cg_hole.of(U32.is_zero(v), gslot(CState.g_of(s), k), s, k, v)

def cg_edge.rshp(same: Bool, +ar: O.Arena, +x: U32, +ks: List<&2, U32>) -> O.Found:
  match same:
    case True{}: O.Found{ar, x}
    case _: greshape(ar, x, ks)

def cg_edge.axes(neg: Bool, +a: List<&2, U32>, +b: List<&2, U32>, +s: CState, +k: U32, +v: U32) -> CState:
  match neg:
    case True{}: cg_puts.put(s, k, v)
    case _:
      +ar = CState.ar_of(s)
      +axs = Maybe.default(&2, List<&2, U32>, gbaxes.of(False{}, a, b), Nil{})
      +rd = gedge.rd.go(axs, b, Nil{})
      +f = gedge.rop.hasrd(rd, ar, v, axs, b)
      +r = cg_edge.rshp(O.eq_u32(a, gedge.drop.go(b, 0, axs, Nil{})), O.Found.ar(f), O.Found.i(f), a)
      cg_puts.put(CState.with_ar(s, O.Found.ar(r)), k, O.Found.i(r))

def cg_edge.diff(d: Bool, +a: List<&2, U32>, +b: List<&2, U32>, +s: CState, +k: U32, +v: U32) -> CState:
  match d:
    case True{}:
      cg_edge.axes(U32.is_lt(U32.from_nat(List.length(&2, U32, a)),
                             U32.from_nat(List.length(&2, U32, b))), a, b, s, k, v)
    case False{}: cg_puts.put(s, k, v)

def cg_edge.eq(+a: List<&2, U32>, +b: List<&2, U32>, +s: CState, +k: U32, +v: U32) -> CState:
  cg_edge.diff(Bool.not(O.eq_u32(a, b)), a, b, s, k, v)

def cg_edge.guard.v(+a: List<&2, U32>, vs: Maybe<&2, List<&2, U32>>, +s: CState, +k: U32, +v: U32) -> CState:
  match vs:
    case Some{b}: cg_edge.eq(a, b, s, k, v)
    case _: cg_puts.put(s, k, v)

def cg_edge.guard(ks: Maybe<&2, List<&2, U32>>, vs: Maybe<&2, List<&2, U32>>, +s: CState, +k: U32, +v: U32) -> CState:
  match ks:
    case Some{a}: cg_edge.guard.v(a, vs, s, k, v)
    case _: cg_puts.put(s, k, v)

# `if v is None: continue` (gradient.py:130) comes BEFORE the shape fix-up (:132) -- a hole is
def cg_edge.hole(is_hole: Bool, +s: CState, +k: U32, +v: U32) -> CState:
  match is_hole:
    case True{}: cg_puts.put(s, k, v)
    case _: cg_edge.guard(gshape(CState.ar_of(s), k), gshape(CState.ar_of(s), v), s, k, v)

def cg_puts.step(+s: CState, +k: U32, +v: U32) -> CState:
  cg_edge.hole(U32.is_zero(v), s, k, v)

def cg_puts(srcs: List<&2, U32>, gs: List<&2, U32>, +s: CState) -> CState:
  match srcs gs:
    case +k <> t +v <> u: cg_puts(t, u, cg_puts.step(s, k, v))
    case _ _: s

# `grads[t0]`, with 0 ANSWERING BOTH WAYS `continue` FIRES (gradient.py:120): absent,
def cg_ctx.noop(is_noop: Bool, v: U32) -> U32:
  match is_noop:
    case True{}: 0
    case _: v

def cg_ctx.live(+s: GSlot, ar: O.Arena) -> U32:
  cg_ctx.noop(O.eq_op(O.Node.op(O.Arena.node(ar, GSlot.v_of(s))), O.OpsNOOP{}), GSlot.v_of(s))

def cg_ctx.of(hit: Maybe<&2, GSlot>, ar: O.Arena) -> U32:
  match hit:
    case Some{s}: cg_ctx.live(s, ar)
    case None{}: 0

# `pm_gradient.rewrite(t0, ctx=grads[t0])` -- gradient.py:126. THE ARENA IS HANDED ON
def cg_fire.pick(skipped: Bool, +r: GRes, +s: CState, +t0: U32) -> CState:
  match skipped:
    case True{}: s
    case _: cg_puts(O.Node.src(O.Arena.node(gs_ar(r), t0)), sink_of(r), CState.with_ar(s, gs_ar(r)))

def cg_fire.of(+r: GRes, +s: CState, +t0: U32) -> CState:
  cg_fire.pick(gs_is_skip(r), r, s, t0)

def cg_fire.go(+t0: U32, +s: CState, ctx: U32) -> CState:
  cg_fire.of(gr_rewrite(gr_table(), CState.ar_of(s), ctx, t0), s, t0)

def cg_fire(+t0: U32, +s: CState) -> CState:
  cg_fire.go(t0, s, cg_ctx.of(gslot(CState.g_of(s), t0), CState.ar_of(s)))

def cg_outer.of(gone: Bool, +t0: U32, +s: CState) -> CState:
  match gone:
    case True{}: CState.one_skip(s)
    case _: cg_fire(t0, s)

# ONE TURN OF THE OUTER LOOP, gradient.py:119-120.
def cg_turn(+t0: U32, +s: CState) -> CState:
  cg_outer.of(U32.is_zero(cg_ctx.of(gslot(CState.g_of(s), t0), CState.ar_of(s))), t0, s)

# `for t0 in reversed(walk)` -- gradient.py:119. The REVERSAL IS NOT AN OPTIMISATION: it is
def cg_step(srcs: List<&2, U32>, +s: CState) -> CState:
  match srcs:
    case Nil{}: s
    case +t0 <> tail: cg_step(tail, cg_turn(t0, s))

# `compute_gradient(root, root_grad, targets)` -- gradient.py:116-145. The NAME and the
def compute_gradient(+root: U32, +root_grad: U32, targets: List<&2, U32>, +ar: O.Arena) -> CState:
  cg_step(List.reverse(&2, U32, Deep.walk_of(_deepwalk(root, targets, ar))),
          CState{ar, gput.new(Grads{Nil{}, Nil{}}, root, root_grad), 0, 0})


def fx_pa(slot: U32) -> O.ParamArg: O.ParamArg.of(slot, S.single())

# upstream's `_shape` for a BUFFER reads `self.src[0].as_shape` (ops.py:359), so a
def fx_buf(+ar: O.Arena, slot: U32) -> O.Found:
  +sh = gnew(ar, O.OpsSTACK{}, Nil{}, O.ANone{})
  gnew(O.Found.ar(sh), O.OpsBUFFER{}, [O.Found.i(sh)], O.AParam{fx_pa(slot)})

type Dag is Data:
  Dag{ar: O.Arena, a: U32, b: U32, c: U32, p: U32, q: U32, r: U32, seed: U32}

def Dag.ar_of(d: Dag) -> O.Arena:
  match d:
    case Dag{ar, a, b, c, p, q, r, seed}: ar

def Dag.a_of(d: Dag) -> U32:
  match d:
    case Dag{ar, a, b, c, p, q, r, seed}: a

def Dag.b_of(d: Dag) -> U32:
  match d:
    case Dag{ar, a, b, c, p, q, r, seed}: b

def Dag.c_of(d: Dag) -> U32:
  match d:
    case Dag{ar, a, b, c, p, q, r, seed}: c

def Dag.p_of(d: Dag) -> U32:
  match d:
    case Dag{ar, a, b, c, p, q, r, seed}: p

def Dag.q_of(d: Dag) -> U32:
  match d:
    case Dag{ar, a, b, c, p, q, r, seed}: q

def Dag.r_of(d: Dag) -> U32:
  match d:
    case Dag{ar, a, b, c, p, q, r, seed}: r

def Dag.seed_of(d: Dag) -> U32:
  match d:
    case Dag{ar, a, b, c, p, q, r, seed}: seed

# upstream's `_shape` needs (ops.py:359) and what the oracle's `leaf()` builds; so the
def dag() -> Dag:
  +n0 = fx_buf(O.Arena.empty(), 0)
  +n1 = fx_buf(O.Found.ar(n0), 1)
  +n2 = fx_buf(O.Found.ar(n1), 2)
  +m = gnew(O.Found.ar(n2), O.OpsMUL{}, [O.Found.i(n0), O.Found.i(n1)], O.ANone{})
  +s = gnew(O.Found.ar(m), O.OpsADD{}, [O.Found.i(n0), O.Found.i(n2)], O.ANone{})
  +t = gnew(O.Found.ar(s), O.OpsADD{}, [O.Found.i(m), O.Found.i(s)], O.ANone{})
  +sd = gconst(O.Found.ar(t), k_fone())
  Dag{O.Found.ar(sd), O.Found.i(n0), O.Found.i(n1), O.Found.i(n2), O.Found.i(m),
      O.Found.i(s), O.Found.i(t), O.Found.i(sd)}

def dag_targets(+d: Dag) -> List<&2, U32>: [Dag.a_of(d), Dag.b_of(d), Dag.c_of(d)]

def dag_grads(+d: Dag) -> CState:
  compute_gradient(Dag.r_of(d), Dag.seed_of(d), dag_targets(d), Dag.ar_of(d))

def dag_one(+ar: O.Arena, +k: U32) -> String:
  String.concat([O.Ops.name.of(O.Node.op(O.Arena.node(ar, k))), "/", U32.show(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, k)))))])

def dag_join(+tok: String, +acc: String) -> String:
  Bool.pick(String, U32.is_zero(U32.from_nat(String.length(acc))),
            String.concat([acc, tok]), String.concat([acc, " ", tok]))

def dag_walk_sig.go(xs: List<&2, U32>, +ar: O.Arena, +acc: String) -> String:
  match xs:
    case Nil{}: acc
    case +u <> t: dag_walk_sig.go(t, ar, dag_join(dag_one(ar, u), acc))

# THE WALK'S SIGNATURE -- `oracle_dag_walk`, byte for byte.
def dag_walk_sig.of(+d: Dag) -> String:
  dag_walk_sig.go(Deep.walk_of(_deepwalk(Dag.r_of(d), dag_targets(d), Dag.ar_of(d))), Dag.ar_of(d), "")

def dag_walk_sig() -> String: dag_walk_sig.of(dag())

# `len(root.toposort())` -- `oracle_dag_n_toposort`.
def dag_n_topo() -> U32:
  +d = dag()
  U32.from_nat(List.length(&2, U32, O.UOp.toposort(O.Arena.budget(Dag.ar_of(d)), Dag.ar_of(d), Dag.r_of(d))))

# `len(walk)` -- `oracle_dag_walk_n`.
def dag_walk_n.of(+d: Dag) -> U32:
  U32.from_nat(List.length(&2, U32, Deep.walk_of(_deepwalk(Dag.r_of(d), dag_targets(d), Dag.ar_of(d)))))

def dag_walk_n() -> U32: dag_walk_n.of(dag())

def dag_grads_n.of(+d: Dag) -> U32:
  U32.from_nat(Grads.n(CState.g_of(dag_grads(d))))

def dag_grads_n() -> U32: dag_grads_n.of(dag())

def dag_row.of(+d: Dag) -> String:
  String.concat([dag_walk_sig.of(d), " | grads_n=", U32.show(dag_grads_n.of(d))])

def dag_row() -> String: dag_row.of(dag())

def dag_inpath.go(ns: List<&2, U32>, fs: List<&2, Bool>, +acc: String) -> String:
  match ns fs:
    case _ <> t f <> u: dag_inpath.go(t, u, dag_join(U32.show(Bool.to_u32(f)), acc))
    case _ _: acc

def dag_inpath.put(+p: Itp) -> String: dag_inpath.go(Itp.nodes_of(p), Itp.flags_of(p), "")

def dag_inpath.of(+d: Dag) -> String:
  dag_inpath.put(_deepwalk.vis(Dag.ar_of(d), dag_targets(d), Dag.r_of(d)))

def dag_inpath() -> String: dag_inpath.of(dag())

# `sum(1 for x in ts if in_target_path[x])` -- `oracle_dag_n_inpath`.
def dag_count.add(f: Bool, +n: U32) -> U32: Bool.pick(U32, f, U32.add(n, 1), n)

def dag_count.go(ns: List<&2, U32>, fs: List<&2, Bool>, acc: U32) -> U32:
  match ns fs:
    case _ <> t f <> u: dag_count.go(t, u, dag_count.add(f, acc))
    case _ _: acc

def dag_count.of(+p: Itp) -> U32: dag_count.go(Itp.nodes_of(p), Itp.flags_of(p), 0)

def dag_n_inpath.of(+d: Dag) -> U32:
  dag_count.of(_deepwalk.vis(Dag.ar_of(d), dag_targets(d), Dag.r_of(d)))

def dag_n_inpath() -> U32: dag_n_inpath.of(dag())

def dag_skip_n() -> U32: CState.skip_of(dag_grads(dag()))

def dag_hole_n() -> U32: CState.hole_of(dag_grads(dag()))

def dag_keys.go(+ks: List<&2, U32>, +ar: O.Arena, +acc: String) -> String:
  match ks:
    case Nil{}: acc
    case +k <> t: dag_keys.go(t, ar, dag_join(dag_one(ar, k), acc))

def dag_keys() -> String:
  +d = dag()
  dag_keys.go(Grads.ks_of(CState.g_of(dag_grads(d))), Dag.ar_of(d), "")

def dag_nnodes(+ar: O.Arena, k: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.UOp.toposort(O.Arena.budget(ar), ar, k)))

def dag_grad_root.put2(+ar: O.Arena, +sl: GSlot) -> String:
  String.concat([U32.show(dag_nnodes(ar, GSlot.v_of(sl))), " root=", dag_one(ar, GSlot.v_of(sl))])

def dag_grad_root.of(hit: Maybe<&2, GSlot>, +ar: O.Arena) -> String:
  match hit:
    case Some{+sl}: dag_grad_root.put2(ar, sl)
    case None{}: "NONE"

def dag_grad_root.at(+s: CState, k: U32) -> String:
  dag_grad_root.of(gslot(CState.g_of(s), k), CState.ar_of(s))

def dag_grad_root.put(+d: Dag, k: U32) -> String:
  dag_grad_root.at(dag_grads(d), k)

def dag_grad_a(+d: Dag) -> String: dag_grad_root.put(d, Dag.a_of(d))
def dag_grad_b(+d: Dag) -> String: dag_grad_root.put(d, Dag.b_of(d))
def dag_grad_c(+d: Dag) -> String: dag_grad_root.put(d, Dag.c_of(d))
def dag_grad_p(+d: Dag) -> String: dag_grad_root.put(d, Dag.p_of(d))
def dag_grad_q(+d: Dag) -> String: dag_grad_root.put(d, Dag.q_of(d))
def dag_grad_r(+d: Dag) -> String: dag_grad_root.put(d, Dag.r_of(d))

def walk_dag() -> Dag: dag()
