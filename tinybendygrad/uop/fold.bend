#   1. `int(x).bit_length()` (ops.py:1111) -- SOLVED, NOT ROUTED AROUND. The previous unit

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./ops.bend as O

# THE PROMOTION LATTICE -- tinygrad/dtype.py:180-204, hoisted. See the header.

def promo_mask(d: S.Dt) -> U32:
  match d:
    case S.Dt{0, 1, S.CBool{}, _}: 524287
    case S.Dt{0, 800, S.CWeakInt{}, _}: 524286
    case S.Dt{1, 8, S.CSint{}, _}: 523604
    case S.Dt{2, 8, S.CUint{}, _}: 524280
    case S.Dt{3, 16, S.CSint{}, _}: 523600
    case S.Dt{4, 16, S.CUint{}, _}: 524256
    case S.Dt{5, 32, S.CSint{}, _}: 523584
    case S.Dt{6, 32, S.CUint{}, _}: 524160
    case S.Dt{7, 64, S.CSint{}, _}: 523520
    case S.Dt{8, 64, S.CUint{}, _}: 523776
    case S.Dt{9, 800, S.CWeakFloat{}, _}: 523264
    case S.Dt{10, 8, S.CFloat{}, "fp8e4m3"}: 493568
    case S.Dt{10, 8, S.CFloat{}, "fp8e4m3fnuz"}: 495616
    case S.Dt{11, 8, S.CFloat{}, "fp8e5m2"}: 499712
    case S.Dt{11, 8, S.CFloat{}, "fp8e5m2fnuz"}: 507904
    case S.Dt{12, 16, S.CFloat{}, _}: 425984
    case S.Dt{13, 16, S.CFloat{}, _}: 458752
    case S.Dt{14, 32, S.CFloat{}, _}: 393216
    case S.Dt{15, 64, S.CFloat{}, _}: 262144
    case _: 0

def dt_by_rank(r: Nat) -> S.Dt:
  match r:
    case 0n: S.boolean()
    case 1n: S.weakint()
    case 2n: S.int8()
    case 3n: S.uint8()
    case 4n: S.int16()
    case 5n: S.uint16()
    case 6n: S.int32()
    case 7n: S.uint32()
    case 8n: S.int64()
    case 9n: S.uint64()
    case 10n: S.weakfloat()
    case 11n: S.fp8e4m3()
    case 12n: S.fp8e4m3fnuz()
    case 13n: S.fp8e5m2()
    case 14n: S.fp8e5m2fnuz()
    case 15n: S.half()
    case 16n: S.bfloat16()
    case 17n: S.single()
    case _: S.double()

# bool is nobody's child -- `promo_lattice` (dtype.py:180-187) has `bool: [weakint]`
def lowest(+m: U32) -> Nat:
  U32.log2(U32.and(m, U32.sub(0, m)))

def least_upper.pick(ok: Bool, +m: U32) -> Maybe<&1, S.Dt>:
  match ok:
    case True{}: None{}
    case False{}: Some{dt_by_rank(lowest(m))}

# as `lowest(0) = U32.log2(0) = 0` and `dt_by_rank(0)` is `bool`. dtype.py:194 is
def least_upper(+ma: U32, +mb: U32) -> Maybe<&1, S.Dt>:
  least_upper.pick(Bool.or(U32.is_zero(ma), U32.is_zero(mb)), U32.and(ma, mb))

def least_upper.of(a: S.Dt, b: S.Dt) -> S.Dt:
  Maybe.default(&1, S.Dt, least_upper(promo_mask(a), promo_mask(b)), S.void())

def least_upper_dtypes.go(ds: List<&2, S.Dt>, a: S.Dt) -> S.Dt:
  match ds:
    case Nil{}: a
    case h <> t: least_upper_dtypes.go(t, least_upper.of(a, h))

def least_upper_dtypes(ds: List<&2, S.Dt>) -> S.Dt:
  match ds:
    case Nil{}: S.void()
    case h <> t: least_upper_dtypes.go(t, h)

# promo_dtype -- ops.py:120. `dts[0] if all_same(dts) else
def promo_dtype(ds: List<&2, S.Dt>) -> S.Dt:
  least_upper_dtypes(ds)

# least_upper_float -- dtype.py:195. `weakfloat if dt is weakint else dt if
def least_upper_float.cls(cls: S.Cls, dt: S.Dt) -> Maybe<&1, S.Dt>:
  match cls:
    case S.CWeakInt{}: Some{S.weakfloat()}
    case S.CFloat{}: Some{dt}
    case S.CWeakFloat{}: Some{dt}
    case _: least_upper(promo_mask(dt), promo_mask(S.single()))

def least_upper_float(+dt: S.Dt) -> S.Dt:
  Maybe.default(&1, S.Dt, least_upper_float.cls(S.Dt.cls(dt), dt), S.void())

def unary_dt.go(bad: Bool, dt: S.Dt) -> S.Dt:
  match bad:
    case True{}: S.boolean()
    case False{}: least_upper_float(dt)

# THE SHAPE ALGEBRA. `sint` is ops.py:1925's `int|UOp` and `ops.bend` already

def bcast_dim.is_uop_or_ne_1(s: O.Sint) -> Bool:
  match s:
    case O.SU{u}: True{}
    case O.SI{i}: Bool.not(Cmp.is_eq(H.i64_cmp(i, H.i64_of_i32(1))))

def sint_of(+n: U32) -> O.Sint:
  O.SI{H.i64_of_i32(n)}

type Sized is Data:
  Sized{n: Nat, s: List<&2, O.Sint>}

def Sized.n(x: Sized) -> Nat:
  match x:
    case Sized{n, s}: n

def Sized.s(x: Sized) -> List<&2, O.Sint>:
  match x:
    case Sized{n, s}: s

def sized.go(s: List<&2, O.Sint>, n: Nat, acc: List<&2, O.Sint>) -> Sized:
  match s:
    case Nil{}: Sized{n, acc}
    case h <> t: sized.go(t, 1n+n, List.append(&2, O.Sint, acc, [h]))

def sized(s: List<&2, O.Sint>) -> Sized:
  sized.go(s, 0n, Nil{})

def ones.go(+n: Nat, acc: List<&2, O.Sint>) -> List<&2, O.Sint>:
  match n:
    case 0n: acc
    case 1n+p: ones.go(p, List.append(&2, O.Sint, acc, [sint_of(1)]))

def pad_to(+x: Sized, +m: Nat) -> Sized:
  sized(List.append(&2, O.Sint, ones.go(Nat.sub(m, Sized.n(x)), Nil{}), Sized.s(x)))

type Shapes is Data:
  Shapes{ds: List<&2, Sized>, m: Nat}

def Shapes.ds(sh: Shapes) -> List<&2, Sized>:
  match sh:
    case Shapes{ds, m}: ds

def Shapes.m(sh: Shapes) -> Nat:
  match sh:
    case Shapes{ds, m}: m

def _align_left.go(ss: List<&2, Sized>, +m: Nat, acc: List<&2, Sized>) -> List<&2, Sized>:
  match ss:
    case Nil{}: acc
    case s <> t: _align_left.go(t, m, List.append(&2, Sized, acc, [pad_to(s, m)]))

def _align_left(+sh: Shapes) -> List<&2, Sized>:
  _align_left.go(Shapes.ds(sh), Shapes.m(sh), Nil{})

# `_shape` (ops.py:353-357). `image` wins, exactly as upstream's
def param_shape.img(img: O.Img) -> List<&2, O.Sint>:
  match img:
    case O.Img{h, w}: [sint_of(h), sint_of(w), sint_of(4)]

def param_shape.size(m: Maybe<&2, U32>) -> List<&2, O.Sint>:
  match m:
    case Some{n}: [sint_of(n)]
    case None{}: Nil{}

def param_shape.of.img(img: Maybe<&2, O.Img>, size: Maybe<&2, U32>) -> List<&2, O.Sint>:
  match img:
    case Some{i}: param_shape.img(i)
    case None{}: param_shape.size(size)

def param_shape.of(arg: O.Arg, size: Maybe<&2, U32>) -> List<&2, O.Sint>:
  match arg:
    case O.AParam{pa}: param_shape.of.img(O.ParamArg.image(pa), size)
    case _: Nil{}

def param_shape(+ar: O.Arena, self: U32, arg: O.Arg) -> List<&2, O.Sint>:
  param_shape.of(arg, O.ParamArg.size(ar, self))

# `SInt` equality. A `SU` is an arena index, so the comparison there is the identity
def eq_sint(+x: O.Sint, y: O.Sint) -> Bool:
  match x:
    case O.SI{i}:
      match y:
        case O.SI{j}: Cmp.is_eq(H.i64_cmp(i, j))
        case _: False{}
    case O.SU{u}:
      match y:
        case O.SU{v}: U32.is_eq(u, v)
        case _: False{}

# is_image_shape -- helpers.py:37, `shape is not None and len(shape) == 3 and
def is_image_shape.four(last: Maybe<&2, O.Sint>) -> Bool:
  match last:
    case Some{d}: eq_sint(d, sint_of(4))
    case None{}: False{}

def is_image_shape.ds(+n: Nat, last: Maybe<&2, O.Sint>) -> Bool:
  match n:
    case 3n: is_image_shape.four(last)
    case _: False{}

def is_image_shape.of(+x: Sized) -> Bool:
  is_image_shape.ds(Sized.n(x), List.last(&2, O.Sint, Sized.s(x)))

def is_image_shape(m: Maybe<&2, List<&2, O.Sint>>) -> Bool:
  match m:
    case None{}: False{}
    case Some{ds}: is_image_shape.of(sized(ds))

def eq_sints(xs: List<&2, O.Sint>, ys: List<&2, O.Sint>) -> Bool:
  match xs ys:
    case Nil{} Nil{}: True{}
    case x <> t y <> u: Bool.and(eq_sint(x, y), eq_sints(t, u))
    case Nil{} _ <> _: False{}
    case _ <> _ Nil{}: False{}

def drop_last(+x: Sized) -> Sized:
  sized(List.take(&2, O.Sint, Sized.s(x), Nat.sub(Sized.n(x), 1n)))

def drop_n(xs: List<&2, O.Sint>, +n: Nat) -> List<&2, O.Sint>:
  List.drop(&2, O.Sint, xs, n)

def is_empty(xs: List<&2, O.Sint>) -> Bool:
  match xs:
    case Nil{}: True{}
    case _ <> _: False{}

def some_if(a, -A: Kind(a), ok: Bool, x: A) -> Maybe<a, A>:
  match ok:
    case True{}: Some{x}
    case False{}: None{}

# THE QUOTIENT IS `O.SI{H.i64_div(...)}` AND NOT `sint_of(...)`, and that is the THIRD
def bitcast_dims.put.of(+n: H.I64, +out: U32, +x: Sized) -> Maybe<&2, List<&2, O.Sint>>:
  some_if(&2, List<&2, O.Sint>, H.i64_is_zero(H.i64_mod(n, H.i64_of_i32(out))),
    List.append(&2, O.Sint, Sized.s(drop_last(x)), [O.SI{H.i64_div(n, H.i64_of_i32(out))}]))

def bitcast_dims.put(i: H.I64, out: U32, inp: U32, ps: List<&2, O.Sint>) -> Maybe<&2, List<&2, O.Sint>>:
  bitcast_dims.put.of(H.i64_mul(i, H.i64_of_i32(inp)), out, sized(ps))

def bitcast_dims.scale(d: O.Sint, out: U32, inp: U32, ps: List<&2, O.Sint>) -> Maybe<&2, List<&2, O.Sint>>:
  match d:
    case O.SU{u}: None{}
    case O.SI{i}: bitcast_dims.put(i, out, inp, ps)

def bitcast_dims.last(m: Maybe<&2, O.Sint>, out: U32, inp: U32, ps: List<&2, O.Sint>) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case Some{d}: bitcast_dims.scale(d, out, inp, ps)
    case None{}: None{}

def bitcast_dims.res.n(+x: Sized, out: U32, inp: U32, n: Nat) -> Maybe<&2, List<&2, O.Sint>>:
  match n:
    case 0n: Some{Sized.s(x)}
    case 1n+p: bitcast_dims.last(List.last(&2, O.Sint, Sized.s(x)), out, inp, Sized.s(x))

def bitcast_dims.res(ps: List<&2, O.Sint>, out: U32, inp: U32, same: Bool, +n: U32) -> Maybe<&2, List<&2, O.Sint>>:
  match same:
    case True{}: Some{ps}
    case False{}: bitcast_dims.res.n(sized(ps), out, inp, U32.to_nat(n))

def bitcast_dims.res.of(+x: Sized, out: U32, inp: U32, same: Bool) -> Maybe<&2, List<&2, O.Sint>>:
  bitcast_dims.res(Sized.s(x), out, inp, same, U32.from_nat(Sized.n(x)))

def bitcast_dims.go(m: Maybe<&2, List<&2, O.Sint>>, out: U32, inp: U32, same: Bool) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case None{}: None{}
    case Some{ps}: bitcast_dims.res.of(sized(ps), out, inp, same)

def bitcast_dims(m: Maybe<&2, List<&2, O.Sint>>, +out: U32, +inp: U32) -> Maybe<&2, List<&2, O.Sint>>:
  bitcast_dims.go(m, out, inp, U32.is_eq(out, inp))

def bcast_dim.rest(+x: O.Sint, t: List<&2, O.Sint>) -> Maybe<&2, O.Sint>:
  match t:
    case Nil{}: Some{x}
    case y <> _: some_if(&2, O.Sint, eq_sint(x, y), x)

def bcast_dim.pair(ks: List<&2, O.Sint>) -> Maybe<&2, O.Sint>:
  match ks:
    case Nil{}: Some{sint_of(1)}
    case x <> t: bcast_dim.rest(x, t)

def add_if(a, -A: Kind(a), ok: Bool, x: A, acc: List<a, A>) -> List<a, A>:
  match ok:
    case True{}: List.append(a, A, acc, [x])
    case False{}: acc

def bcast_dim.kept(+s: O.Sint, acc: List<&2, O.Sint>) -> List<&2, O.Sint>:
  add_if(&2, O.Sint, bcast_dim.is_uop_or_ne_1(s), s, acc)

def bcast_dim(x: O.Sint, y: O.Sint) -> Maybe<&2, O.Sint>:
  bcast_dim.pair(bcast_dim.kept(y, bcast_dim.kept(x, Nil{})))

def bcast.pair.of(xs: List<&2, O.Sint>, ys: List<&2, O.Sint>, acc: List<&2, O.Sint>) -> Maybe<&2, List<&2, O.Sint>>:
  match xs ys:
    case Nil{} Nil{}: Some{acc}
    case Nil{} _ <> _: Some{acc}
    case _ <> _ Nil{}: Some{acc}
    case x <> xt y <> yt:
      Maybe.bind(&2, O.Sint, List<&2, O.Sint>, bcast_dim(x, y),
        dx => bcast.pair.of(xt, yt, List.append(&2, O.Sint, acc, [dx])))

def bcast.pair(xs: List<&2, O.Sint>, y: Sized, acc: List<&2, O.Sint>) -> Maybe<&2, List<&2, O.Sint>>:
  bcast.pair.of(xs, Sized.s(y), acc)

def bcast.go(als: List<&2, Sized>, acc: List<&2, O.Sint>) -> Maybe<&2, List<&2, O.Sint>>:
  match als:
    case Nil{}: Some{acc}
    case a <> t:
      Maybe.bind(&2, List<&2, O.Sint>, List<&2, O.Sint>, bcast.pair(acc, a, Nil{}),
        acc2 => bcast.go(t, acc2))

def bcast.first(als: List<&2, Sized>) -> Maybe<&2, List<&2, O.Sint>>:
  match als:
    case Nil{}: None{}
    case a <> t: bcast.go(t, Sized.s(a))
# _broadcast_shape -- ops.py:80, the `zip(*_align_left(*shapes))` fold.
def bcast_shape(m: Maybe<&2, Shapes>) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case None{}: None{}
    case Some{sh}: bcast.first(_align_left(sh))

# `AddrSpace|None`, `base` ops.py:785's node as an index, and `ended`

type Derived is Data:
  Derived{dt: S.Dt, shape: Maybe<&2, List<&2, O.Sint>>, dev: Maybe<&2, S.Dev>,
    addr: Maybe<&2, S.Addr>, base: U32, unbase: U32, sbase: U32, ended: List<&2, U32>}

type DtShape is Data:
  DtShape{dt: S.Dt, shape: Maybe<&2, List<&2, O.Sint>>}

# passthrough is `return self.src[0]._shape` (ops.py:377) and NOOP's is
def dt_of(dt: S.Dt, m: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, DtShape>:
  match m:
    case Some{ds}: Some{DtShape{dt, Some{ds}}}
    case None{}: Some{DtShape{dt, None{}}}

def param_ds.pick(m: Maybe<&1, S.Dt>, arg: O.Arg, size: Maybe<&2, U32>) -> Maybe<&2, DtShape>:
  match m:
    case Some{dt}: dt_of(dt, Some{param_shape.of(arg, size)})
    case None{}: None{}

def bitcast_ds.shape(dt: S.Dt, out: U32, inp: U32, m: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, DtShape>:
  Maybe.bind(&2, List<&2, O.Sint>, DtShape, bitcast_dims(m, out, inp), ds => dt_of(dt, Some{ds}))

def dt_of_if(ok: Bool, dt: S.Dt, m: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, DtShape>:
  match ok:
    case True{}: dt_of(dt, m)
    case False{}: None{}

def const_ds.pick(m: Maybe<&1, S.Dt>) -> Maybe<&2, DtShape>:
  match m:
    case Some{dt}: dt_of(dt, Some{Nil{}})
    case None{}: None{}

type Gathered is Data:
  Gathered{acc: List<&2, Derived>, ok: Bool}

def Gathered.acc(g: Gathered) -> List<&2, Derived>:
  match g:
    case Gathered{acc, ok}: acc

def Gathered.ok(g: Gathered) -> Bool:
  match g:
    case Gathered{acc, ok}: ok

def Kahn.gather.done(acc: List<&2, Derived>, ok: Bool) -> Maybe<&2, List<&2, Derived>>:
  match ok:
    case True{}: Some{acc}
    case False{}: None{}

def Derived.unknown() -> Derived:
  Derived{S.void(), None{}, None{}, None{}, 0, 0, 0, Nil{}}

def Derived.dt(d: Derived) -> S.Dt:
  match d:
    case Derived{dt, shape, dev, addr, base, unbase, sbase, ended}: dt

# `self.src[k]`, as the fold answered it. Six wrappers over the same `List.get`, because
def fold.dt.of(m: Maybe<&2, Derived>) -> Maybe<&2, S.Dt>:
  match m:
    case Some{d}: Some{Derived.dt(d)}
    case None{}: None{}

def Derived.shape(d: Derived) -> Maybe<&2, List<&2, O.Sint>>:
  match d:
    case Derived{dt, shape, dev, addr, base, unbase, sbase, ended}: shape

# THE SRC LIST AND ITS LENGTH, the second count-and-list of this file. `Srcs.tail` is
type Srcs is Data:
  Srcs{ss: List<&2, Derived>, n: Nat}

def Srcs.ss(x: Srcs) -> List<&2, Derived>:
  match x:
    case Srcs{ss, n}: ss

def bitcast_ds.shape.of(+dt: S.Dt, +x: Srcs) -> Maybe<&2, DtShape>:
  bitcast_ds.shape(dt, S.Dt.itemsize(dt), S.Dt.itemsize(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, Srcs.ss(x), U32.to_nat(0)), Derived.unknown()))), Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, Srcs.ss(x), U32.to_nat(0)), Derived.unknown())))

def Srcs.n(x: Srcs) -> Nat:
  match x:
    case Srcs{ss, n}: n

def srcs.go(ss: List<&2, Derived>, n: Nat, acc: List<&2, Derived>) -> Srcs:
  match ss:
    case Nil{}: Srcs{acc, n}
    case d <> t: srcs.go(t, 1n+n, List.append(&2, Derived, acc, [d]))

def srcs(ss: List<&2, Derived>) -> Srcs:
  srcs.go(ss, 0n, Nil{})

def bitcast_ds.pick(m: Maybe<&1, S.Dt>, ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  match m:
    case Some{dt}: bitcast_ds.shape.of(dt, srcs(ss))
    case None{}: None{}

def stack_ds.ds(dt: S.Dt, ss: List<&2, Derived>, n: U32) -> Maybe<&2, DtShape>:
  Maybe.bind(&2, List<&2, O.Sint>, DtShape, Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())),
    ds => dt_of(dt, Some{List.append(&2, O.Sint, [sint_of(n)], ds)}))

def stack_ds.go(dt: S.Dt, ss: List<&2, Derived>, +n: Nat) -> Maybe<&2, DtShape>:
  match n:
    case 0n: dt_of(dt, Some{Nil{}})
    case 1n+p: stack_ds.ds(dt, ss, U32.from_nat(Nat.add(p, 1n)))

def stack_ds.of(+x: Srcs) -> Maybe<&2, DtShape>:
  stack_ds.go(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), Srcs.ss(x), Nil{})), Srcs.ss(x), Srcs.n(x))

def stack_ds(ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  stack_ds.of(srcs(ss))

def reduce_dims.put(+x: Sized, +n: U32) -> Maybe<&2, List<&2, O.Sint>>:
  some_if(&2, List<&2, O.Sint>, Bool.not(U32.is_gt(n, U32.from_nat(Sized.n(x)))),
    drop_n(Sized.s(x), U32.to_nat(n)))

def reduce_dims(ss: List<&2, Derived>, +n: U32) -> Maybe<&2, List<&2, O.Sint>>:
  Maybe.bind(&2, List<&2, O.Sint>, List<&2, O.Sint>, Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())),
    ps => reduce_dims.put(sized(ps), n))

def thru0(+ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  dt_of(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())))

def cast_ds.pick(m: Maybe<&1, S.Dt>, ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  match m:
    case Some{dt}: dt_of(dt, Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())))
    case None{}: None{}

def all_shaped.go(ss: List<&2, Derived>, ok: Bool) -> Bool:
  match ss:
    case Nil{}: ok
    case d <> t: all_shaped.go(t, Bool.and(ok, Maybe.is_some(&2, List<&2, O.Sint>, Derived.shape(d))))

def all_shaped(ss: List<&2, Derived>) -> Bool:
  all_shaped.go(ss, True{})

def shape_of(d: Derived) -> List<&2, O.Sint>:
  Maybe.default(&2, List<&2, O.Sint>, Derived.shape(d), Nil{})

def shapes_of.put(+x: Sized, +sh: Shapes) -> Shapes:
  Shapes{List.append(&2, Sized, Shapes.ds(sh), [x]), Nat.max(Shapes.m(sh), Sized.n(x))}

def shapes_of.acc(m: Maybe<&2, List<&2, O.Sint>>, acc: Maybe<&2, Shapes>) -> Maybe<&2, Shapes>:
  match m acc:
    case None{} _: None{}
    case Some{ds} None{}: None{}
    case Some{ds} Some{sh}: Some{shapes_of.put(sized(ds), sh)}

def shapes_of.acc2(acc: Maybe<&2, Shapes>, d: Derived) -> Maybe<&2, Shapes>:
  shapes_of.acc(Derived.shape(d), acc)

# `input_shapes = [x._shape for x in self.src if x._shape is not None]` -- ops.py:372,
def some_shapes.put(+ds: List<&2, O.Sint>, +acc: Maybe<&2, Shapes>) -> Maybe<&2, Shapes>:
  match acc:
    case None{}: None{}
    case Some{sh}: Some{shapes_of.put(sized(ds), sh)}

def some_shapes.acc2(+acc: Maybe<&2, Shapes>, m: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, Shapes>:
  match m:
    case None{}: acc
    case Some{ds}: some_shapes.put(ds, acc)

def some_shapes.go(ss: List<&2, Derived>, +acc: Maybe<&2, Shapes>) -> Maybe<&2, Shapes>:
  match ss:
    case Nil{}: acc
    case d <> t: some_shapes.go(t, some_shapes.acc2(acc, Derived.shape(d)))

def where_ds.of(+x: Srcs) -> Maybe<&2, DtShape>:
  dt_of_if(S.Dt.is_bool(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, Srcs.ss(x), U32.to_nat(0)), Derived.unknown()))), promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), List.drop(&2, Derived, Srcs.ss(x), 1n), Nil{})),
    bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, Srcs.ss(x), Some{Shapes{Nil{}, 0n}})))

def where_ds(ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  where_ds.of(srcs(ss))

def dims_of.go(ss: List<&2, Derived>, acc: List<&2, O.Sint>) -> List<&2, O.Sint>:
  List.foldl(~&2, ~Derived, ~List<&2, O.Sint>, (a: List<&2, O.Sint>) => (d: Derived) => List.append(&2, O.Sint, a, shape_of(d)), ss, acc)

def dims_of(ss: List<&2, Derived>) -> List<&2, O.Sint>:
  dims_of.go(ss, Nil{})

def index_shape.put(ar: O.Arena, i: U32, base: List<&2, O.Sint>, +x: Srcs) -> Maybe<&2, List<&2, O.Sint>>:
  some_if(&2, List<&2, O.Sint>, all_shaped(List.drop(&2, Derived, Srcs.ss(x), 1n)),
    List.append(&2, O.Sint, dims_of(List.drop(&2, Derived, Srcs.ss(x), 1n)),
      drop_n(base, Nat.sub(Srcs.n(x), 1n))))

def index_shape.of(ar: O.Arena, i: U32, +x: Srcs) -> Maybe<&2, List<&2, O.Sint>>:
  Maybe.bind(&2, List<&2, O.Sint>, List<&2, O.Sint>, Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, Srcs.ss(x), U32.to_nat(0)), Derived.unknown())),
    base => index_shape.put(ar, i, base, x))

def fold.shape.of(m: Maybe<&2, Derived>) -> Maybe<&2, Maybe<&2, List<&2, O.Sint>>>:
  match m:
    case Some{d}: Some{Derived.shape(d)}
    case None{}: None{}

def Derived.dev(d: Derived) -> Maybe<&2, S.Dev>:
  match d:
    case Derived{dt, shape, dev, addr, base, unbase, sbase, ended}: dev

def first_dev.acc2(acc: Maybe<&2, S.Dev>, d: Derived) -> Maybe<&2, S.Dev>:
  Maybe.or(&2, S.Dev, acc, Derived.dev(d))

def first_dev(ss: List<&2, Derived>) -> Maybe<&2, S.Dev>:
  List.foldl(~&2, ~Derived, ~Maybe<&2, S.Dev>, first_dev.acc2, ss, None{})

def fold.device.of(m: Maybe<&2, Derived>) -> Maybe<&2, Maybe<&2, S.Dev>>:
  match m:
    case Some{d}: Some{Derived.dev(d)}
    case None{}: None{}

def Derived.addr(d: Derived) -> Maybe<&2, S.Addr>:
  match d:
    case Derived{dt, shape, dev, addr, base, unbase, sbase, ended}: addr

def fold.addr.of(m: Maybe<&2, Derived>) -> Maybe<&2, Maybe<&2, S.Addr>>:
  match m:
    case Some{d}: Some{Derived.addr(d)}
    case None{}: None{}

def Derived.base(d: Derived) -> U32:
  match d:
    case Derived{dt, shape, dev, addr, base, unbase, sbase, ended}: base

def base_of.go(ss: List<&2, Derived>, i: U32, steps: Bool) -> U32:
  match steps:
    case True{}: Derived.base(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case False{}: i

def fold.base.of(m: Maybe<&2, Derived>) -> Maybe<&1, U32>:
  match m:
    case Some{d}: Some{Derived.base(d)}
    case None{}: None{}

# `UOp.unsharded_base` -- ops.py:769 -- and `UOp.storage_base` -- ops.py:782. BOTH
def Derived.unbase(d: Derived) -> U32:
  match d:
    case Derived{dt, shape, dev, addr, base, unbase, sbase, ended}: unbase

def Derived.sbase(d: Derived) -> U32:
  match d:
    case Derived{dt, shape, dev, addr, base, unbase, sbase, ended}: sbase

def fold.unbase.of(m: Maybe<&2, Derived>) -> Maybe<&1, U32>:
  match m:
    case Some{d}: Some{Derived.unbase(d)}
    case None{}: None{}

def fold.sbase.of(m: Maybe<&2, Derived>) -> Maybe<&1, U32>:
  match m:
    case Some{d}: Some{Derived.sbase(d)}
    case None{}: None{}

def Derived.ended(d: Derived) -> List<&2, U32>:
  match d:
    case Derived{dt, shape, dev, addr, base, unbase, sbase, ended}: ended

def ended_of.list(ss: List<&2, Derived>, acc: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match ss:
    case Nil{}: acc
    case d <> t: ended_of.list(t, List.append(&2, List<&2, U32>, acc, [Derived.ended(d)]))

def fold.ended.of(m: Maybe<&2, Derived>) -> Maybe<&2, List<&2, U32>>:
  match m:
    case Some{d}: Some{Derived.ended(d)}
    case None{}: None{}

# `dtype_from_uop` (ops.py:124) and `UOp._shape` (ops.py:329), together.
def late() -> Maybe<&2, DtShape>:
  Some{DtShape{S.void(), None{}}}

# `Ops.INS` (ops.py:339-341), `Ops.CUSTOM_FUNCTION` (ops.py:374) and `Ops.CALL`
# NOOP is in `_shape`'s "late ops don't have shape" arm: no shape, dtype void.

# `len(self.arg)` (ops.py:365). `ABlob` now holds the BYTES -- ops.py:201's key holds
def binary_n.of(arg: O.Arg) -> U32:
  match arg:
    case O.ABlob{bs}: U32.from_nat(List.length(&2, U32, bs))
    case _: 0

def binary_n(arg: O.Arg) -> U32:
  binary_n.of(arg)

def param_dt(arg: O.Arg) -> Maybe<&1, S.Dt>:
  match arg:
    case O.AParam{pa}: Some{O.ParamArg.dtype(pa)}
    case _: None{}      # `assert isinstance(arg, ParamArg), f"{op} must have ParamArg"`

# img[1], 4)" and otherwise `self.src[0].as_shape` (ops.py:353-357). The quoted
def param_ds(+arg: O.Arg, size: Maybe<&2, U32>) -> Maybe<&2, DtShape>:
  param_ds.pick(param_dt(arg), arg, size)

# ops.py:130-132: a CALL's dtype is its `src[0]`'s (`case Ops.CALL: return src[0].dtype`),
# NATIVE -- ops.py:146-147 `return src[0].dtype if src else dtypes.void`, and ops.py:381
def native_ds(ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  match ss:
    case Nil{}: dt_of(S.void(), Some{Nil{}})
    case _ <> _: thru0(ss)

def adt_dt(arg: O.Arg) -> Maybe<&1, S.Dt>:
  match arg:
    case O.ADt{dt}: Some{dt}
    case _: None{}      # `assert isinstance(arg, DType), f"CAST/BITCAST arg must be DType"`

def bitcast_ds(arg: O.Arg, ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  bitcast_ds.pick(adt_dt(arg), ss)

def cast_ds(arg: O.Arg, ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  cast_ds.pick(adt_dt(arg), ss)

def index_dt.img(img: Bool, b: S.Dt) -> S.Dt:
  match img:
    case True{}: S.single()
    case False{}: b

def index_dt.go(param: Bool, img: Bool, b: S.Dt) -> S.Dt:
  match param:
    case True{}: index_dt.img(img, b)
    case False{}: b

def is_param.of(op: O.Op) -> Bool:
  match op:
    case O.OpsPARAM{}: True{}
    case _: False{}

def is_param(+ar: O.Arena, i: U32) -> Bool:
  is_param.of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(0)), 0))))

def index_dt(ar: O.Arena, i: U32, +ss: List<&2, Derived>) -> S.Dt:
  index_dt.go(is_param(ar, i), is_image_shape(Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))), Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())))

def index_ds.of(+ar: O.Arena, +i: U32, +x: Srcs) -> Maybe<&2, DtShape>:
  dt_of(index_dt(ar, i, Srcs.ss(x)), index_shape.of(ar, i, x))

# the storage dtype" (ops.py:144 asks whether there should be a CAST so
def index_ds(ar: O.Arena, i: U32, ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  index_ds.of(ar, i, srcs(ss))

def wmma_shapes.put.step(+a: Shapes, +d: Sized) -> Shapes:
  Shapes{List.append(&2, Sized, Shapes.ds(a), [d]), Nat.max(Shapes.m(a), Sized.n(d))}

def wmma_shapes.put(ds: List<&2, Sized>, acc: Shapes) -> Shapes:
  List.foldl(~&2, ~Sized, ~Shapes,
    (a: Shapes) => (d: Sized) => wmma_shapes.put.step(a, d),
    ds, acc)

def wmma_shapes.of(sh: Shapes) -> Shapes:
  wmma_shapes.put(List.foldl(~&2, ~Sized, ~List<&2, Sized>, (a: List<&2, Sized>) => (w: Sized) => List.append(&2, Sized, a, [drop_last(w)]), Shapes.ds(sh), Nil{}), Shapes{Nil{}, 0n})

def wmma_ds(+ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  Maybe.bind(&2, List<&2, O.Sint>, DtShape, bcast_shape(Maybe.map(&2, Shapes, Shapes, wmma_shapes.of, List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, List.take(&2, Derived, ss, 3n), Some{Shapes{Nil{}, 0n}}))), ws => Maybe.bind(&2, O.Sint, DtShape, Maybe.bind(&2, List<&2, O.Sint>, O.Sint, Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(2)), Derived.unknown())), ds => List.last(&2, O.Sint, ds)), d => dt_of(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(2)), Derived.unknown())), Maybe.map(&2, List<&2, O.Sint>, List<&2, O.Sint>, ws => List.append(&2, O.Sint, ws, [d]), Some{ws}))))

# `marg` -- ops.py:813, RESHAPE's arm of it, and the reason RESHAPE is the one
def const_i64.go(v: O.Const) -> Maybe<&2, H.I64>:
  match v:
    case O.CInt{i}       : Some{i}
    case O.CBool{True{}} : Some{H.i64_of_i32(1)}
    case O.CBool{False{}}: Some{H.i64_of_i32(0)}
    case _               : None{}

def const_i64(a: O.Arg) -> Maybe<&2, H.I64>:
  match a:
    case O.APy{v}: const_i64.go(v)
    case _       : None{}

# (ops.py:430 and ops.py:378). This is the block `dt_shape`'s two deferred arms were
def rng_width.end3(op: O.Op, +ar: O.Arena, +e: U32) -> Maybe<&2, H.I64>:
  match op:
    case O.OpsCONST{}: const_i64(O.Node.arg(O.Arena.node(ar, e)))
    case _: None{}

def rng_width.end2(op: O.Op, +ar: O.Arena, +e: U32) -> Maybe<&2, H.I64>:
  match op:
    case O.OpsCONST{}: const_i64(O.Node.arg(O.Arena.node(ar, e)))
    case O.OpsAFTER{}: rng_width.end3(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, e)), U32.to_nat(0)), 0))), ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, e)), U32.to_nat(0)), 0))
    case O.OpsCAST{}: rng_width.end3(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, e)), U32.to_nat(0)), 0))), ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, e)), U32.to_nat(0)), 0))
    case _: None{}

def rng_width.end(op: O.Op, +ar: O.Arena, +e: U32) -> Maybe<&2, H.I64>:
  match op:
    case O.OpsCONST{}: const_i64(O.Node.arg(O.Arena.node(ar, e)))
    case O.OpsAFTER{}: rng_width.end2(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, e)), U32.to_nat(0)), 0))), ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, e)), U32.to_nat(0)), 0))
    case O.OpsCAST{}: rng_width.end2(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, e)), U32.to_nat(0)), 0))), ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, e)), U32.to_nat(0)), 0))
    case _: None{}

def rng_width.at(op: O.Op, +ar: O.Arena, +r: U32) -> Maybe<&2, H.I64>:
  match op:
    case O.OpsRANGE{}: rng_width.end(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, r)), U32.to_nat(0)), 0))), ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, r)), U32.to_nat(0)), 0))
    case O.OpsSPECIAL{}: rng_width.end(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, r)), U32.to_nat(0)), 0))), ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, r)), U32.to_nat(0)), 0))
    case _: None{}

def rng_width.of(+ar: O.Arena, +r: U32) -> Maybe<&2, H.I64>:
  rng_width.at(O.Node.op(O.Arena.node(ar, r)), ar, r)

def rng_width(+ar: O.Arena, r: U32) -> Maybe<&2, H.I64>:
  rng_width.of(ar, r)

def idx_u32.hit(acc: Maybe<&2, U32>, x: U32, y: U32, k: U32) -> Maybe<&2, U32>:
  match acc:
    case Some{z}: Some{z}
    case None{}: Bool.pick(Maybe<&2, U32>, U32.is_eq(x, y), Some{k}, None{})

def idx_u32.go(xs: List<&2, U32>, +y: U32, +k: U32, +acc: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> tl: idx_u32.go(tl, y, U32.add(k, 1), idx_u32.hit(acc, x, y, k))

def idx_u32(xs: List<&2, U32>, +y: U32) -> Maybe<&2, U32>:
  idx_u32.go(xs, y, 0, None{})

# passes through `src[0]` (ops.py:147-152 puts STAGE in the pass-through group) and the
def stage_shape.one(c: H.I64, acc: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, List<&2, O.Sint>>:
  match acc:
    case Some{xs}: Some{List.append(&2, O.Sint, xs, [O.SI{c}])}
    case None{}: None{}

def stage_shape.put(w: Maybe<&2, H.I64>, acc: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, List<&2, O.Sint>>:
  match w:
    case Some{c}: stage_shape.one(c, acc)
    case None{}: None{}

def stage_widths.go(tail: List<&2, U32>, +ar: O.Arena, +i: U32, +k: U32,
    +acc: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, List<&2, O.Sint>>:
  match tail:
    case Nil{}: acc
    case _ <> tl: stage_widths.go(tl, ar, i, U32.add(k, 1),
      stage_shape.put(rng_width(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(k)), 0)), acc))

def stage_widths(+ar: O.Arena, +i: U32) -> Maybe<&2, List<&2, O.Sint>>:
  stage_widths.go(O.Arena.src_from(ar, i, 1), ar, i, 1, Some{Nil{}})

def pre_all.go(tail: List<&2, O.Sint>, +pre: List<&2, O.Sint>) -> List<&2, O.Sint>:
  match tail:
    case Nil{}: pre
    case x <> tl: pre_all.go(tl, List.append(&2, O.Sint, pre, [x]))

def pre_all(pre: List<&2, O.Sint>, m: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case Some{tail}: Some{pre_all.go(tail, pre)}
    case None{}: None{}

def stage_shape.of(pre: Maybe<&2, List<&2, O.Sint>>, +ss: List<&2, Derived>) -> Maybe<&2, List<&2, O.Sint>>:
  match pre:
    case Some{xs}: pre_all(xs, Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())))
    case None{}: None{}

def stage_shape(+ar: O.Arena, +i: U32, +ss: List<&2, Derived>) -> Maybe<&2, List<&2, O.Sint>>:
  stage_shape.of(stage_widths(ar, i), ss)

def stage_ds(+ar: O.Arena, +i: U32, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  dt_of(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), stage_shape(ar, i, ss))

# `sym_dim` -- THE `ssimplify` WALL, CLOSED. `as_shape`'s two arms (ops.py:807-808)
def sym_dim.signable(+lo: H.I64, +hi: H.I64) -> Bool:
  Bool.and(Bool.not(H.i64_is_neg(lo)), H.i64_le(lo, hi))

# ops.py:1146 `GroupOp.Defines and arg.vmin_vmax is not None`, and ops.py:1147's
def sym_dim.range(r: Maybe<&2, O.PyRange>, s: U32) -> Maybe<&1, O.Sint>:
  match r:
    case Some{O.PyRange{+lo, +hi}}:
      Bool.pick(Maybe<&1, O.Sint>, Cmp.is_eq(H.i64_cmp(lo, hi)),
        Some{O.SI{lo}}, Bool.pick(Maybe<&1, O.Sint>, sym_dim.signable(lo, hi),
        Some{O.SU{s}}, None{}))
    case None{}: None{}

def sym_dim.spec(e: Maybe<&2, H.I64>, s: U32) -> Maybe<&1, O.Sint>:
  match e:
    case Some{+v}: Bool.pick(Maybe<&1, O.Sint>, Cmp.is_eq(H.i64_cmp(v, H.i64_of_i32(1))),
                Some{sint_of(0)}, Some{O.SU{s}})
    case None{} : None{}

def sym_dim.end(+ss: List<&2, U32>, +ar: O.Arena, i: U32) -> Maybe<&1, O.Sint>:
  match ss:
    case e <> _: sym_dim.spec(const_i64(O.Node.arg(O.Arena.node(ar, e))), i)
    case Nil{}  : None{}

def sym_dim.val(i: Maybe<&2, H.I64>) -> Maybe<&1, O.Sint>:
  match i:
    case Some{v}: Some{O.SI{v}}
    case None{}  : None{}

def sym_dim.of(a: O.Arg, +i: U32, +ar: O.Arena) -> Maybe<&1, O.Sint>:
  match a:
    case O.APy{v}    : sym_dim.val(const_i64.go(v))
    case O.AParam{pa}: sym_dim.range(O.ParamArg.vmin_vmax(pa), i)
    case O.AStr{s}   : sym_dim.end(O.Node.src(O.Arena.node(ar, i)), ar, i)
    case _            : None{}

def sym_dim(+ar: O.Arena, +i: U32) -> Maybe<&1, O.Sint>:
  sym_dim.of(O.Node.arg(O.Arena.node(ar, i)), i, ar)

type Marg is Data:
  Marg{ds: List<&2, O.Sint>, ok: Bool}

def Marg.ds(x: Marg) -> List<&2, O.Sint>:
  match x:
    case Marg{ds, ok}: ds

def Marg.ok(x: Marg) -> Bool:
  match x:
    case Marg{ds, ok}: ok

def marg.done(+x: Marg) -> Maybe<&2, List<&2, O.Sint>>:
  some_if(&2, List<&2, O.Sint>, Marg.ok(x), Marg.ds(x))

def marg.step(d: Maybe<&1, O.Sint>, +x: Marg) -> Marg:
  match d:
    case Some{v}: Marg{List.append(&2, O.Sint, Marg.ds(x), [v]), Marg.ok(x)}
    case None{}  : Marg{Marg.ds(x), False{}}

def marg.stack.go(ss: List<&2, U32>, +ar: O.Arena, +x: Marg) -> Maybe<&2, List<&2, O.Sint>>:
  match ss:
    case Nil{}   : marg.done(x)
    case s <> t  : marg.stack.go(t, ar, marg.step(sym_dim(ar, s), x))

# (ops.py:806) and `if self.op is not Ops.STACK: return (ssimplify(self),)`
def marg.of(k: O.Op, +ar: O.Arena, i: U32) -> Maybe<&2, List<&2, O.Sint>>:
  match k:
    case O.OpsSTACK{}: marg.stack.go(O.Node.src(O.Arena.node(ar, i)), ar, Marg{Nil{}, True{}})
    case _           : marg.done(marg.step(sym_dim(ar, i), Marg{Nil{}, True{}}))

def marg(+ar: O.Arena, i: U32) -> Maybe<&2, List<&2, O.Sint>>:
  +s = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(1)), 0)
  marg.of(O.Node.op(O.Arena.node(ar, s)), ar, s)

def both(m: Maybe<&2, List<&2, O.Sint>>, n: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, List<&2, O.Sint>>:
  match m n:
    case Some{g} Some{h}: Some{List.append(&2, O.Sint, g, h)}
    case _ _            : None{}

# `src[2]` (`tuple(zip(self.src[1].as_shape, self.src[2].as_shape))`, ops.py:817)
def marg.at(k: U32, +ar: O.Arena, i: U32) -> Maybe<&2, List<&2, O.Sint>>:
  +s = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(k)), 0)
  marg.of(O.Node.op(O.Arena.node(ar, s)), ar, s)

# `case Ops.EXPAND: return tuple(self.marg) + ps` -- ops.py:414-415. THE ONLY
def expand_ds(+ar: O.Arena, i: U32, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  dt_of(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), both(marg(ar, i), Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))))

# pad and shrink -- ops.py:419-428. the two arms are one walk.
def some_u32(ok: Bool, +x: U32) -> Maybe<&1, U32>:
  match ok:
    case True{}: Some{x}
    case False{}: None{}

def count_of.of(+i: H.I64) -> Maybe<&1, U32>:
  some_u32(Bool.not(H.i64_is_neg(i)), H.lo32(i))

def count_of(d: O.Sint) -> Maybe<&1, U32>:
  match d:
    case O.SU{u}: None{}
    case O.SI{i}: count_of.of(i)

type Tri is Data:
  Tri{s: U32, o: U32, z: U32}

def Tri.of3(s: U32, o: U32, z: Maybe<&1, U32>) -> Maybe<&1, Tri>:
  match z:
    case Some{c}: Some{Tri{s, o, c}}
    case None{}  : None{}

def Tri.of2(s: U32, o: Maybe<&1, U32>, z: O.Sint) -> Maybe<&1, Tri>:
  match o:
    case Some{b}: Tri.of3(s, b, count_of(z))
    case None{}  : None{}

def Tri.of1(s: Maybe<&1, U32>, o: O.Sint, z: O.Sint) -> Maybe<&1, Tri>:
  match s:
    case Some{a}: Tri.of2(a, count_of(o), z)
    case None{}  : None{}

def Tri.le(t: Tri, +pad: Bool) -> Bool:
  match t:
    case Tri{+s, +o, +z}: Bool.pick(Bool, pad, U32.is_le(U32.add(o, s), z), U32.is_le(U32.add(o, z), s))

def tri_ok(t: Maybe<&1, Tri>, +pad: Bool, good: Bool) -> Bool:
  match t:
    case Some{v}: Bool.and(good, Tri.le(v, pad))
    case None{}  : False{}

type Pairs is Data:
  Pairs{szs: List<&2, O.Sint>, ok: Bool}

def Pairs.szs(x: Pairs) -> List<&2, O.Sint>:
  match x:
    case Pairs{szs, ok}: szs

def Pairs.ok(x: Pairs) -> Bool:
  match x:
    case Pairs{szs, ok}: ok

# arm: `len(ps) != len(self.marg)` (ops.py:421/426's first disjunct) and a `None`
def pad_shrink.go(ps: List<&2, O.Sint>, os: List<&2, O.Sint>, szs: List<&2, O.Sint>, +pad: Bool, +x: Pairs) -> Pairs:
  match ps os szs:
    case p <> pt, o <> ot, +z <> zt : pad_shrink.go(pt, ot, zt, pad,
      Pairs{List.append(&2, O.Sint, Pairs.szs(x), [z]), tri_ok(Tri.of1(count_of(p), o, z), pad, Pairs.ok(x))})
    case Nil{} Nil{} Nil{}          : x
    case _ _ _                      : Pairs{Pairs.szs(x), False{}}

def pair3.oz(+pad: Bool, ps: List<&2, O.Sint>, os: List<&2, O.Sint>, szs: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&1, Pairs>:
  match szs:
    case Some{z}: Some{pad_shrink.go(ps, os, z, pad, Pairs{Nil{}, True{}})}
    case None{}  : None{}

def pair3.os(+pad: Bool, ps: List<&2, O.Sint>, os: Maybe<&2, List<&2, O.Sint>>, szs: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&1, Pairs>:
  match os:
    case Some{o}: pair3.oz(pad, ps, o, szs)
    case None{}  : None{}

def pair3.of(+pad: Bool, ps: Maybe<&2, List<&2, O.Sint>>, os: Maybe<&2, List<&2, O.Sint>>, szs: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&1, Pairs>:
  match ps:
    case Some{p}: pair3.os(pad, p, os, szs)
    case None{}  : None{}

# PERMUTE -- ops.py:416-418. `if sorted(self.marg) != list(range(len(ps))): raise`
type Perm is Data:
  Perm{ds: List<&2, O.Sint>, seen: List<&2, U32>, ok: Bool}

def Perm.ds(x: Perm) -> List<&2, O.Sint>:
  match x:
    case Perm{ds, seen, ok}: ds

def Perm.seen(x: Perm) -> List<&2, U32>:
  match x:
    case Perm{ds, seen, ok}: seen

def Perm.ok(x: Perm) -> Bool:
  match x:
    case Perm{ds, seen, ok}: ok

def mem_u32.go(xs: List<&2, U32>, hit: Bool, +y: U32) -> Bool:
  match xs:
    case Nil{} : hit
    case x <> t:
      match hit:
        case True{} : True{}
        case False{}: mem_u32.go(t, U32.is_eq(x, y), y)

def mem_u32(xs: List<&2, U32>, +y: U32) -> Bool:
  match xs:
    case Nil{} : False{}
    case x <> t: mem_u32.go(t, U32.is_eq(x, y), y)

# ONE STEP: read the index, test the two halves, and append the picked dim. The picked
type Step is Data:
  Step{d: Maybe<&2, O.Sint>, y: U32, t: List<&2, U32>}

def perm_step(+y: U32, +t: List<&2, U32>, +ps: List<&2, O.Sint>) -> Step:
  Step{List.get(&2, O.Sint, ps, U32.to_nat(y)), y, t}

def perm_add.go(d: Maybe<&2, O.Sint>, +y: U32, +t: List<&2, U32>, +x: Perm) -> Perm:
  match d:
    case Some{v}: Perm{List.append(&2, O.Sint, Perm.ds(x), [v]),
      List.append(&2, U32, Perm.seen(x), [y]),
      Bool.and(Perm.ok(x), Bool.not(mem_u32(Perm.seen(x), y)))}
    case None{}  : Perm{Perm.ds(x), Perm.seen(x), False{}}

def perm_add(st: Step, +x: Perm) -> Perm:
  match st:
    case Step{+d, +y, +t}: perm_add.go(d, y, t, x)

def perm.go(ys: List<&2, U32>, +ps: List<&2, O.Sint>, +x: Perm) -> Perm:
  match ys:
    case Nil{}  : Perm{Perm.ds(x), Perm.seen(x), Perm.ok(x)}
    case y <> +t : perm.go(t, ps, perm_add(perm_step(y, t, ps), x))

# `GroupOp.PassthroughDType` (`tinygrad/uop/__init__.py:118`), so `dtype_from_uop`
# tuple(ps[i] for i in self.marg)` -- ops.py:402-404. Two checks, and they are the two
def perm_ds.check(+x: Perm, +ss: List<&2, Derived>, lenok: Bool) -> Maybe<&2, DtShape>:
  dt_of(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), Bool.pick(Maybe<&2, List<&2, O.Sint>>, Bool.and(Perm.ok(x), lenok), Some{Perm.ds(x)}, None{}))

def perm_ds.of(+ys: List<&2, U32>, ps: Maybe<&2, List<&2, O.Sint>>, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  match ps:
    case Some{+p}: perm_ds.check(perm.go(ys, p, Perm{Nil{}, Nil{}, True{}}), ss,
      Nat.is_eq(List.length(&2, U32, ys), List.length(&2, O.Sint, p)))
    case None{}  : dt_of(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), Bool.pick(Maybe<&2, List<&2, O.Sint>>, False{}, None{}, None{}))

# THE ORDER IS A SHAPE ARG IN `src[1]` -- upstream's `_mop` (`ops.py:784`) builds
def order_cnt.put(c: Maybe<&1, U32>, acc: Maybe<&2, List<&2, U32>>) -> Maybe<&2, List<&2, U32>>:
  match c acc:
    case Some{v} Some{a}: Some{List.append(&2, U32, a, [v])}
    case _ _            : None{}

def order_cnt.go(xs: List<&2, O.Sint>, c: Maybe<&1, U32>, +acc: Maybe<&2, List<&2, U32>>) -> Maybe<&2, List<&2, U32>>:
  match xs:
    case Nil{}  : order_cnt.put(c, acc)
    case s <> t : order_cnt.go(t, count_of(s), order_cnt.put(c, acc))

def order_cnt.first(xs: List<&2, O.Sint>) -> Maybe<&2, List<&2, U32>>:
  match xs:
    case Nil{}  : Some{Nil{}}
    case s <> t : order_cnt.go(t, count_of(s), Some{Nil{}})

def order_cnt(m: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, List<&2, U32>>:
  match m:
    case Some{xs}: order_cnt.first(xs)
    case None{}  : None{}

def order_srcs(+ar: O.Arena, i: U32) -> Maybe<&2, List<&2, U32>>:
  +s = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(1)), 0)
  order_cnt(marg.of(O.Node.op(O.Arena.node(ar, s)), ar, s))

# `case Ops.PERMUTE: return tuple(ps[i] for i in self.marg)` -- ops.py:430. The source's
def perm_ds(+ar: O.Arena, i: U32, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  perm_ds.of(Maybe.default(&2, List<&2, U32>, order_srcs(ar, i), Nil{}), Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), ss)

# `case Ops.PAD: return tuple(sz for _,sz in self.marg)` -- ops.py:419-422, and SHRINK is
def pair_ds.put(x: Maybe<&1, Pairs>, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  match x:
    case Some{+v}: dt_of(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), Bool.pick(Maybe<&2, List<&2, O.Sint>>, Pairs.ok(v), Some{Pairs.szs(v)}, None{}))
    case None{}  : dt_of(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), Bool.pick(Maybe<&2, List<&2, O.Sint>>, False{}, None{}, None{}))

def pad_ds(+ar: O.Arena, +i: U32, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  pair_ds.put(pair3.of(True{}, Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), marg.at(1, ar, i), marg.at(2, ar, i)), ss)

def shrink_ds(+ar: O.Arena, +i: U32, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  pair_ds.put(pair3.of(False{}, Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), marg.at(1, ar, i), marg.at(2, ar, i)), ss)

# THE TWO CHECKS, ops.py:408-410, and they are ONE walk.
type Prod is Data:
  Prod{n: U32, neg: Bool, sym: Bool}

def Prod.n(p: Prod) -> U32:
  match p:
    case Prod{n, neg, sym}: n

def Prod.neg(p: Prod) -> Bool:
  match p:
    case Prod{n, neg, sym}: neg

def Prod.sym(p: Prod) -> Bool:
  match p:
    case Prod{n, neg, sym}: sym

def marg_prod.mul(+i: H.I64, +p: Prod) -> Prod:
  Prod{U32.mul(Prod.n(p), H.lo32(i)), Bool.or(Prod.neg(p), H.i64_is_neg(i)), Prod.sym(p)}

def marg_prod.step(+d: O.Sint, +p: Prod) -> Prod:
  match d:
    case O.SI{i}: marg_prod.mul(i, p)
    case O.SU{u}: Prod{Prod.n(p), Prod.neg(p), True{}}

def marg_prod.go(ds: List<&2, O.Sint>, +p: Prod) -> Prod:
  match ds:
    case Nil{}  : p
    case d <> t : marg_prod.go(t, marg_prod.step(d, p))

def marg_prod1() -> Prod:
  Prod{1, False{}, False{}}

def marg_prod(+m: Maybe<&2, List<&2, O.Sint>>) -> Prod:
  marg_prod.go(Maybe.default(&2, List<&2, O.Sint>, m, Nil{}), marg_prod1())

def reshape_ok(+ps: Prod, +m: Prod) -> Bool:
  Bool.and(Bool.not(Prod.neg(m)),
    Bool.pick(Bool, Bool.or(Prod.sym(ps), Prod.sym(m)), True{},
      U32.is_eq(Prod.n(ps), Prod.n(m))))

# so this positional read is `src[0]` as `ops.py:406` spells it. The whole-list walks
# `if self.src[0].op is Ops.NOOP: return self.marg` (ops.py:346, "special
def reshape_ds.go(noop: Bool, m: Maybe<&2, List<&2, O.Sint>>, ok: Bool, dt: S.Dt) -> Maybe<&2, DtShape>:
  match noop:
    case True{} : dt_of(dt, m)
    case False{}: dt_of_if(ok, dt, m)

def reshape_ds.of(noop: Bool, +ar: O.Arena, +i: U32, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  reshape_ds.go(noop, marg(ar, i), reshape_ok(marg_prod(Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))), marg_prod(marg(ar, i))), Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())))

def is_noop.of(op: O.Op) -> Bool:
  match op:
    case O.OpsNOOP{}: True{}
    case _          : False{}

def reshape_ds(+ar: O.Arena, +i: U32, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  reshape_ds.of(is_noop.of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(0)), 0)))), ar, i, ss)

def num_axes(arg: O.Arg) -> U32:
  match arg:
    case O.AReduce{rop, num_axes}: num_axes
    case _: 0

def reduce_ds(arg: O.Arg, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  dt_of(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), reduce_dims(ss, num_axes(arg)))

def cconst_dt.val(v: O.Const) -> Maybe<&1, S.Dt>:
  match v:
    case O.CInvalid{}: Some{S.boolean()}
    case O.CBool{b}: Some{S.boolean()}
    case O.CInt{i}: Some{S.weakint()}
    case O.CFloat{f}: Some{S.weakfloat()}

def cconst_dt(arg: O.Arg) -> Maybe<&1, S.Dt>:
  match arg:
    case O.APy{v}: cconst_dt.val(v)
    case _: None{}

def const_ds(arg: O.Arg) -> Maybe<&2, DtShape>:
  const_ds.pick(cconst_dt(arg))

def device_of.param(arg: O.Arg) -> Maybe<&2, S.Dev>:
  match arg:
    case O.AParam{pa}: O.ParamArg.device(pa)
    case _: None{}

def device_of.copy(arg: O.Arg) -> Maybe<&2, S.Dev>:
  match arg:
    case O.ADev{dev}: Some{dev}
    case _: None{}

def device_of.allred(arg: O.Arg) -> Maybe<&2, S.Dev>:
  match arg:
    case O.AAllred{rop, dev}: Some{dev}
    case _: None{}

def msel_dev.hit(m: Maybe<&2, U32>) -> Maybe<&2, S.Dev>:
  match m:
    case Some{t}: Some{S.D1{t}}
    case None{}: None{}

def msel_dev.pick(d: Maybe<&2, S.Dev>, k: U32) -> Maybe<&2, S.Dev>:
  match d:
    case Some{S.Dn{tags}}: msel_dev.hit(List.get(&2, U32, tags, U32.to_nat(k)))
    case _: None{}

def device_of.msel(d: Maybe<&2, S.Dev>, arg: O.Arg) -> Maybe<&2, S.Dev>:
  match arg:
    case O.ATuple{ys}:
      match ys:
        case Nil{}: None{}
        case k <> _: msel_dev.pick(d, k)
    case _: None{}

def mstack_dev.tag.of(acc: Maybe<&2, List<&2, U32>>, tag: U32) -> Maybe<&2, List<&2, U32>>:
  match acc:
    case Some{ts}: Some{List.append(&2, U32, ts, [tag])}
    case None{}: None{}

def mstack_dev.acc.of(acc: Maybe<&2, List<&2, U32>>, dv: Maybe<&2, S.Dev>) -> Maybe<&2, List<&2, U32>>:
  match dv:
    case Some{S.D1{tag}}: mstack_dev.tag.of(acc, tag)
    case _: None{}

def mstack_dev.acc(d: Derived, acc: Maybe<&2, List<&2, U32>>) -> Maybe<&2, List<&2, U32>>:
  mstack_dev.acc.of(acc, Derived.dev(d))

def mstack_dev.go(ss: List<&2, Derived>, acc: Maybe<&2, List<&2, U32>>) -> Maybe<&2, List<&2, U32>>:
  match ss:
    case Nil{}: acc
    case d <> t: mstack_dev.go(t, mstack_dev.acc(d, acc))

def mstack_dev.put(m: Maybe<&2, List<&2, U32>>) -> Maybe<&2, S.Dev>:
  match m:
    case Some{ts}: Some{S.Dn{ts}}
    case None{}: None{}

def mstack_dev(ss: List<&2, Derived>) -> Maybe<&2, S.Dev>:
  mstack_dev.put(mstack_dev.go(ss, Some{Nil{}}))

# `UOp.device` -- ops.py:890. Its own `match op` because Python's is. ops.py's own

def device_of(ar: O.Arena, i: U32, op: O.Op, arg: O.Arg, ss: List<&2, Derived>) -> Maybe<&2, S.Dev>:
  match op:
    case O.OpsPARAM{}: device_of.param(arg)
    case O.OpsBUFFER{}: device_of.param(arg)
    case O.OpsALLOC{}: device_of.param(arg)
    case O.OpsSTAGE{}: Derived.dev(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case O.OpsAFTER{}: Derived.dev(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case O.OpsMSELECT{}: device_of.msel(Derived.dev(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), arg)
    case O.OpsMSTACK{}: mstack_dev(ss)
    case O.OpsCOPY{}: device_of.copy(arg)
    case O.OpsALLREDUCE{}: device_of.allred(arg)
    case _: first_dev(ss)

def addrspace_of.param(arg: O.Arg) -> Maybe<&2, S.Addr>:
  match arg:
    case O.AParam{pa}: Some{O.ParamArg.addrspace(pa)}
    case _: None{}

type Uniq is Data:
  Uniq{ad: Maybe<&2, S.Addr>, ok: Bool}

def uniq_cmb(ad: Maybe<&2, S.Addr>, +p: S.Addr, ok: Bool) -> Uniq:
  match ad:
    case None{}: Uniq{Some{p}, ok}
    case Some{q}: Uniq{Some{p}, Bool.and(ok, O.eq_addr(q, p))}

def uniq_add(a: Maybe<&2, S.Addr>, u: Uniq) -> Uniq:
  match a u:
    case Some{p} Uniq{ad, ok}: uniq_cmb(ad, p, ok)
    case None{} _: u

def one_addr.go(ss: List<&2, Derived>, u: Uniq) -> Uniq:
  match ss:
    case Nil{}: u
    case d <> t: one_addr.go(t, uniq_add(Derived.addr(d), u))

def uniq_pick2(ok: Bool, ad: Maybe<&2, S.Addr>) -> Maybe<&2, S.Addr>:
  match ok:
    case True{}: ad
    case False{}: None{}

def uniq_pick(u: Uniq) -> Maybe<&2, S.Addr>:
  match u:
    case Uniq{ad, ok}: uniq_pick2(ok, ad)

def one_addr(ss: List<&2, Derived>) -> Maybe<&2, S.Addr>:
  uniq_pick(one_addr.go(ss, Uniq{None{}, True{}}))

def addrspace_of.ew(ew: Bool, ss: List<&2, Derived>) -> Maybe<&2, S.Addr>:
  match ew:
    case True{}: one_addr(ss)
    case False{}: None{}

def addrspace_of.mv(mv: Bool, op: O.Op, ss: List<&2, Derived>) -> Maybe<&2, S.Addr>:
  match mv:
    case True{}: Derived.addr(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case False{}: addrspace_of.ew(O.GroupOp.elementwise(op), ss)

def addrspace_of.rest(+op: O.Op, ss: List<&2, Derived>) -> Maybe<&2, S.Addr>:
  addrspace_of.mv(O.GroupOp.movement(op), op, ss)

# `UOp.addrspace` -- ops.py:910. Its own `match op`, and the two group tests.

def addrspace_of(arg: O.Arg, op: O.Op, ss: List<&2, Derived>) -> Maybe<&2, S.Addr>:
  match op:
    case O.OpsPARAM{}: addrspace_of.param(arg)
    case O.OpsREFPARAM{}: addrspace_of.param(arg)
    case O.OpsBUFFER{}: addrspace_of.param(arg)
    case O.OpsALLOC{}: addrspace_of.param(arg)
    case O.OpsBINARY{}: Some{S.AGlobal{}}
    case O.OpsLOAD{}: Some{S.Aalu{}}
    case O.OpsSPECIAL{}: Some{S.Aalu{}}
    case O.OpsRANGE{}: Some{S.Aalu{}}
    case O.OpsCONST{}: Some{S.Aalu{}}
    case O.OpsINDEX{}: Derived.addr(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case O.OpsCAST{}: Derived.addr(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case O.OpsAFTER{}: Derived.addr(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case O.OpsREDUCE{}: Derived.addr(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case O.OpsSTORE{}: Derived.addr(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case O.OpsMSTACK{}: Derived.addr(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case O.OpsMSELECT{}: Derived.addr(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case O.OpsEND{}: Derived.addr(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case O.OpsUNSHARD{}: Derived.addr(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case O.OpsSTACK{}: one_addr(ss)
    case O.OpsWMMA{}: one_addr(ss)
    case _: addrspace_of.rest(op, ss)

def base_of.is_detach(op: O.Op) -> Bool:
  match op:
    case O.OpsDETACH{}: True{}
    case _: False{}

def base_of.steps(+op: O.Op) -> Bool:
  Bool.or(O.GroupOp.movement(op), base_of.is_detach(op))

# `UOp.base` and `UOp.is_invalid` -- ops.py:785 and ops.py:265. `base` is

def base_of(i: U32, op: O.Op, ss: List<&2, Derived>) -> U32:
  base_of.go(ss, i, base_of.steps(op))

# `UOp.unsharded_base` -- ops.py:769 -- and `UOp.storage_base` -- ops.py:782. The
def base_of.is_unshard(op: O.Op) -> Bool:
  match op:
    case O.OpsUNSHARD{}: True{}
    case _: False{}

def base_of.is_bitcast(op: O.Op) -> Bool:
  match op:
    case O.OpsBITCAST{}: True{}
    case _: False{}

def base_of.is_after(op: O.Op) -> Bool:
  match op:
    case O.OpsAFTER{}: True{}
    case _: False{}

def unbase_of.steps(+op: O.Op) -> Bool:
  Bool.or(base_of.steps(op), base_of.is_unshard(op))

def unbase_of(i: U32, op: O.Op, ss: List<&2, Derived>) -> U32:
  base_of.go(ss, i, unbase_of.steps(op))

def sbase_of.steps(+op: O.Op) -> Bool:
  Bool.or(Bool.or(unbase_of.steps(op), base_of.is_bitcast(op)), base_of.is_after(op))

def sbase_of.go(ss: List<&2, Derived>, i: U32, steps: Bool) -> U32:
  match steps:
    case True{}: Derived.sbase(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))
    case False{}: i

def sbase_of(i: U32, op: O.Op, ss: List<&2, Derived>) -> U32:
  sbase_of.go(ss, i, sbase_of.steps(op))

def is_cinvalid.val(v: O.Const) -> Bool:
  match v:
    case O.CInvalid{}: True{}
    case _: False{}

def is_cinvalid(arg: O.Arg) -> Bool:
  match arg:
    case O.APy{v}: is_cinvalid.val(v)
    case _: False{}

def is_invalid.go(op: O.Op, arg: O.Arg) -> Bool:
  match op:
    case O.OpsCONST{}: is_cinvalid(arg)
    case _: False{}

def is_invalid(+ar: O.Arena, +u: U32) -> Bool:
  is_invalid.go(O.Node.op(O.Arena.node(ar, u)), O.Node.arg(O.Arena.node(ar, u)))

def unary_dt(ar: O.Arena, +ss: List<&2, Derived>) -> S.Dt:
  unary_dt.go(is_invalid(ar, Derived.base(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown()))), Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())))

def unary_ds(ar: O.Arena, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  dt_of(unary_dt(ar, ss), Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())))

def int_or_invalid(ar: O.Arena, +d: Derived) -> Bool:
  Bool.or(S.Dt.is_int(Derived.dt(d)), is_invalid(ar, Derived.base(d)))

def all_int_or_invalid.go(+ar: O.Arena, ss: List<&2, Derived>, ok: Bool) -> Bool:
  match ss:
    case Nil{}: ok
    case d <> t: all_int_or_invalid.go(ar, t, Bool.and(ok, int_or_invalid(ar, d)))

def all_int_or_invalid(ar: O.Arena, ss: List<&2, Derived>) -> Bool:
  all_int_or_invalid.go(ar, ss, True{})

def shift_ds.of(ar: O.Arena, +x: Srcs) -> Maybe<&2, DtShape>:
  dt_of_if(all_int_or_invalid(ar, Srcs.ss(x)), Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, Srcs.ss(x), U32.to_nat(0)), Derived.unknown())), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, Srcs.ss(x), Some{Shapes{Nil{}, 0n}})))

def shift_ds(ar: O.Arena, ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  shift_ds.of(ar, srcs(ss))

# `_min_max` alone. ops.py:430 is
def unshard_axis.of(arg: O.Arg) -> List<&2, U32>:
  match arg:
    case O.ATuple{ys}: ys
    case _: Nil{}

def unshard_scaled(i: H.I64, w: Maybe<&2, H.I64>) -> Maybe<&2, O.Sint>:
  match w:
    case Some{x}: Some{O.SI{H.i64_mul(i, x)}}
    case None{}: None{}

def unshard_dim.mul(w: Maybe<&2, H.I64>, s: O.Sint) -> Maybe<&2, O.Sint>:
  match s:
    case O.SI{i}: unshard_scaled(i, w)
    case O.SU{u}: None{}

# A `match` ON `mem` AND NOT `Bool.pick`, because `Bool.pick` EVALUATES BOTH ARMS and
def unshard_dim.put(mem: Bool, w: Maybe<&2, H.I64>, s: O.Sint) -> Maybe<&2, O.Sint>:
  match mem:
    case True{}: unshard_dim.mul(w, s)
    case False{}: Some{s}

def unshard_w.at(m: Maybe<&2, U32>, +ar: O.Arena, +i: U32) -> Maybe<&2, H.I64>:
  match m:
    case Some{p}: rng_width(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(U32.add(1, p))), 0))
    case None{}: None{}

def unshard_one(s: O.Sint, acc: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, List<&2, O.Sint>>:
  match acc:
    case Some{xs}: Some{List.append(&2, O.Sint, xs, [s])}
    case None{}: None{}

def unshard_put(d: Maybe<&2, O.Sint>, acc: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, List<&2, O.Sint>>:
  match d:
    case Some{s}: unshard_one(s, acc)
    case None{}: None{}

def unshard_ds.go(ps: List<&2, O.Sint>, +ar: O.Arena, +i: U32, +axis: List<&2, U32>, +a: U32,
    +acc: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, List<&2, O.Sint>>:
  match ps:
    case Nil{}: acc
    case s <> tl: unshard_ds.go(tl, ar, i, axis, U32.add(a, 1),
      unshard_put(unshard_dim.put(mem_u32(axis, a), unshard_w.at(idx_u32(axis, a), ar, i), s), acc))

def unshard_ds.of(axis: List<&2, U32>, +ar: O.Arena, +i: U32, ps: Maybe<&2, List<&2, O.Sint>>,
    +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  match ps:
    case Some{ds}: dt_of(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), unshard_ds.go(ds, ar, i, axis, 0, Some{Nil{}}))
    case None{}: None{}

def unshard_ds(+ar: O.Arena, +i: U32, arg: O.Arg, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  unshard_ds.of(unshard_axis.of(arg), ar, i, Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), ss)

# THE LADDER. `dtype_from_uop` (ops.py:124) and `UOp._shape` (ops.py:329), together:

def dt_shape(ar: O.Arena, i: U32, op: O.Op, arg: O.Arg, +ss: List<&2, Derived>) -> Maybe<&2, DtShape>:
  match op:
    case O.OpsBUFFER{}: param_ds(arg, O.ParamArg.size(ar, i))
    case O.OpsALLOC{}: param_ds(arg, O.ParamArg.size(ar, i))
    case O.OpsPARAM{}: param_ds(arg, O.ParamArg.size(ar, i))
    case O.OpsREFPARAM{}: param_ds(arg, O.ParamArg.size(ar, i))
    case O.OpsEXTERN{}: param_ds(arg, O.ParamArg.size(ar, i))
    case O.OpsCALL{}: thru0(ss)
    case O.OpsNATIVE{}: native_ds(ss)
    case O.OpsCAST{}: cast_ds(arg, ss)
    case O.OpsBITCAST{}: bitcast_ds(arg, ss)
    case O.OpsCONST{}: const_ds(arg)
    case O.OpsBINARY{}: dt_of(S.uint8(), Some{[sint_of(binary_n(arg))]})
    case O.OpsNOOP{}: dt_of(S.void(), None{})
    case O.OpsINDEX{}: index_ds(ar, i, ss)
    case O.OpsSTACK{}: stack_ds(ss)
    case O.OpsWMMA{}: wmma_ds(ss)
    case O.OpsREDUCE{}: reduce_ds(arg, ss)
    case O.OpsGETADDR{}: dt_of(S.uint64(), Some{Nil{}})

    # `reshape_ds` above: ops.py:346 and ops.py:409.
    case O.OpsRESHAPE{}: reshape_ds(ar, i, ss)
    # `case Ops.EXPAND: return tuple(self.marg) + ps` -- ops.py:412. PORTED: the one
    case O.OpsEXPAND{}: expand_ds(ar, i, ss)
    # `case Ops.PAD` / `case Ops.SHRINK` -- ops.py:419-428. PORTED as ONE walk with a
    case O.OpsPAD{}: pad_ds(ar, i, ss)
    case O.OpsSHRINK{}: shrink_ds(ar, i, ss)
    # `case Ops.PERMUTE:` -- ops.py:402-404 symbol=_shape. AND NOW IT IS THE
    case O.OpsPERMUTE{}: perm_ds(ar, i, ss)

    case O.OpsRANGE{}: dt_of(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), Some{Nil{}})
    case O.OpsSPECIAL{}: dt_of(Derived.dt(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())), Some{Nil{}})

    case O.OpsREWRITE_ERROR{}: late()
    case O.OpsPROGRAM{}: late()
    case O.OpsLINEAR{}: late()
    case O.OpsSOURCE{}: late()
    case O.OpsSINK{}: late()
    case O.OpsBARRIER{}: late()
    case O.OpsIF{}: late()
    case O.OpsENDIF{}: late()
    case O.OpsBACKEDGE{}: late()
    case O.OpsPYLITERAL{}: late()

    case O.OpsLOAD{}: thru0(ss)
    case O.OpsAFTER{}: thru0(ss)
    case O.OpsEND{}: thru0(ss)
    case O.OpsDETACH{}: thru0(ss)
    case O.OpsCOPY{}: thru0(ss)
    case O.OpsMSTACK{}: thru0(ss)
    case O.OpsMSELECT{}: thru0(ss)
    case O.OpsCONTIGUOUS_BACKWARD{}: thru0(ss)
    case O.OpsALLREDUCE{}: thru0(ss)
    case O.OpsNEG{}: thru0(ss)
    case O.OpsTRUNC{}: thru0(ss)
    case O.OpsSTORE{}: dt_of(S.void(), Derived.shape(Maybe.default(&2, Derived, List.get(&2, Derived, ss, U32.to_nat(0)), Derived.unknown())))

    case O.OpsEXP2{}: unary_ds(ar, ss)
    case O.OpsLOG2{}: unary_ds(ar, ss)
    case O.OpsSIN{}: unary_ds(ar, ss)
    case O.OpsSQRT{}: unary_ds(ar, ss)
    case O.OpsRECIP{}: unary_ds(ar, ss)

    case O.OpsCMPLT{}: dt_of(S.boolean(), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsCMPNE{}: dt_of(S.boolean(), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsCMPEQ{}: dt_of(S.boolean(), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsFDIV{}: dt_of(least_upper_float(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{}))), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsTHREEFRY{}: dt_of(S.uint64(), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsSHL{}: shift_ds(ar, ss)
    case O.OpsSHR{}: shift_ds(ar, ss)
    case O.OpsWHERE{}: where_ds(ss)

    case O.OpsADD{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsMUL{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsTRUNCDIV{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsMAX{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsTRUNCMOD{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsXOR{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsOR{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsAND{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsSUB{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsPOW{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsDIV{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsMOD{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))
    case O.OpsMULACC{}: dt_of(promo_dtype(List.foldl(~&2, ~Derived, ~List<&2, S.Dt>, (a: List<&2, S.Dt>) => (d: Derived) => List.append(&2, S.Dt, a, [Derived.dt(d)]), ss, Nil{})), bcast_shape(List.foldl(~&2, ~Derived, ~Maybe<&2, Shapes>, shapes_of.acc2, ss, Some{Shapes{Nil{}, 0n}})))

    # `("all_shapes" + bcast_shape)`, and that was the half that was wrong.
    case O.OpsSTAGE{}: stage_ds(ar, i, ss)
    # for a,s in enumerate(ps))` (ops.py:430), and the `vmax` is `rng_width` above --
    case O.OpsUNSHARD{}: unshard_ds(ar, i, arg, ss)

def ended_of.call(+ar: O.Arena, +i: U32) -> List<&2, U32>:
  O.Arena.src_from(ar, i, O.range_start(O.Node.op(O.Arena.node(ar, i))))

def ended_of.one(ar: O.Arena, i: U32) -> List<&2, U32>:
  [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(1)), 0)]

def is_range.of(op: O.Op) -> Bool:
  match op:
    case O.OpsRANGE{}: True{}
    case _: False{}

def is_range(ar: O.Arena, +s: U32, acc: List<&2, U32>) -> List<&2, U32>:
  add_if(&2, U32, is_range.of(O.Node.op(O.Arena.node(ar, s))), s, acc)

def ranges_only(+ar: O.Arena, srcs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match srcs:
    case Nil{}: acc
    case s <> t: ranges_only(ar, t, is_range(ar, s, acc))

# `UOp.ended_ranges` -- ops.py:470. It walks DOWN the srcs, so it needs only the

def ended_of(+ar: O.Arena, i: U32, op: O.Op, ss: List<&2, Derived>) -> List<&2, U32>:
  match op:
    # where `body` is `self.src[0]` (ops.py:565). A CALL that is not that falls
    case O.OpsCALL{}: ended_of.call(ar, i)
    case O.OpsEND{}: ranges_only(ar, O.Arena.src_from(ar, i, 1), Nil{})
    case O.OpsBACKEDGE{}: ended_of.one(ar, i)
    case O.OpsSTAGE{}: O.Arena.src_from(ar, i, O.range_start(op))
    case O.OpsREDUCE{}: O.Arena.src_from(ar, i, O.range_start(op))
    case O.OpsLINEAR{}: O.Arena.src_from(ar, i, O.range_start(op))
    case O.OpsAFTER{}: H.flatten_u32(ended_of.list(List.drop(&2, Derived, ss, 1n), Nil{}))
    case O.OpsBARRIER{}: H.flatten_u32(ended_of.list(List.drop(&2, Derived, ss, 0n), Nil{}))
    case O.OpsUNSHARD{}: O.Arena.src_from(ar, i, 1)
    case _: Nil{}

def derived.put(ds: Maybe<&2, DtShape>, +ar: O.Arena, +i: U32, +op: O.Op, +arg: O.Arg, +x: Srcs) -> Maybe<&2, Derived>:
  match ds:
    case Some{DtShape{dt, shape}}:
      Some{Derived{dt, shape, device_of(ar, i, op, arg, Srcs.ss(x)),
        addrspace_of(arg, op, Srcs.ss(x)), base_of(i, op, Srcs.ss(x)),
        unbase_of(i, op, Srcs.ss(x)), sbase_of(i, op, Srcs.ss(x)),
        ended_of(ar, i, op, Srcs.ss(x))}}
    case None{}: None{}

def derived.of(+ar: O.Arena, +i: U32, nd: O.Node, +x: Srcs) -> Maybe<&2, Derived>:
  match nd:
    case O.Node{+op, src, +arg, tag, _, _}:
      derived.put(dt_shape(ar, i, op, arg, Srcs.ss(x)), ar, i, op, arg, x)


def derived(ar: O.Arena, i: U32, nd: O.Node, ss: List<&2, Derived>) -> Maybe<&2, Derived>:
  derived.of(ar, i, nd, srcs(ss))


type Resolved is Data:
  Resolved{i: U32, d: Derived}

type Table is Data:
  Table{cs: List<&2, List<&2, Resolved>>, cur: List<&2, Resolved>, ci: U32}

def Table.cs(tb: Table) -> List<&2, List<&2, Resolved>>:
  match tb:
    case Table{cs, cur, ci}: cs

def Table.cur(tb: Table) -> List<&2, Resolved>:
  match tb:
    case Table{cs, cur, ci}: cur

def Table.ci(tb: Table) -> U32:
  match tb:
    case Table{cs, cur, ci}: ci

def Table.put(i: U32, tb: Table, r: Resolved) -> Table:
  match tb:
    case Table{cs, cur, ci}: Table{cs, r <> cur, ci}

def chunk_end(i: U32) -> Bool:
  U32.is_zero(U32.and(U32.add(i, 1), 31))

def Kahn.roll.of(end: Bool, +tb: Table) -> Table:
  match end:
    case True{}: Table{List.append(&2, List<&2, Resolved>, Table.cs(tb), [Table.cur(tb)]), Nil{}, U32.add(Table.ci(tb), 1)}
    case False{}: tb

def Kahn.roll(tb: Table, i: U32) -> Table:
  Kahn.roll.of(U32.is_zero(U32.and(U32.add(i, 1), 31)), tb)

def Table.len(+tb: Table) -> Nat:
  Nat.add(List.length(&2, List<&2, Resolved>, Table.cs(tb)), List.length(&2, Resolved, Table.cur(tb)))

def Kahn.get.at(ok: Bool, rd: Derived) -> Maybe<&2, Derived>:
  match ok:
    case True{}: Some{rd}
    case False{}: None{}

def Kahn.get.chunk.go(+i: U32, es: List<&2, Resolved>, acc: Maybe<&2, Derived>) -> Maybe<&2, Derived>:
  match es:
    case Nil{}: acc
    case Resolved{ri, rd} <> rest:
      match acc:
        case Some{d}: acc
        case None{}: Kahn.get.chunk.go(i, rest, Kahn.get.at(U32.is_eq(i, ri), rd))

def Kahn.get.chunk(i: U32, es: List<&2, Resolved>) -> Maybe<&2, Derived>:
  Kahn.get.chunk.go(i, es, None{})

def Kahn.get.spine.go(cs: List<&2, List<&2, Resolved>>, +i: U32, k: Nat) -> List<&2, Resolved>:
  match cs k:
    case Nil{} _: Nil{}
    case c <> t 0n: c
    case _ <> t 1n+p: Kahn.get.spine.go(t, i, p)

def Kahn.get.spine(+i: U32, cs: List<&2, List<&2, Resolved>>) -> List<&2, Resolved>:
  Kahn.get.spine.go(cs, i, U32.to_nat(U32.shrn(i, 5n)))

def Kahn.get.of(hit: Bool, +i: U32, +tb: Table) -> Maybe<&2, Derived>:
  match hit:
    case True{}: Kahn.get.chunk(i, Table.cur(tb))
    case False{}: Kahn.get.chunk(i, Kahn.get.spine(i, Table.cs(tb)))

def Kahn.get(+i: U32, +tb: Table) -> Maybe<&2, Derived>:
  Kahn.get.of(U32.is_eq(U32.shrn(i, 5n), Table.ci(tb)), i, tb)




def UOp.axis_id.of(arg: O.Arg, op: O.Op) -> Maybe<&2, List<&2, U32>>:
  match arg op:
    case O.ARange{ids, at} O.OpsRANGE{}: Some{ids}
    case _ _: None{}

# `UOp.axis_id` and `UOp.axis_type` -- ops.py:502 and ops.py:507. NOT a fold
def UOp.axis_id(+ar: O.Arena, +i: U32) -> Maybe<&2, List<&2, U32>>:
  UOp.axis_id.of(O.Node.arg(O.Arena.node(ar, i)), O.Node.op(O.Arena.node(ar, i)))

def UOp.axis_type.of(arg: O.Arg, op: O.Op) -> Maybe<&2, O.AxisType>:
  match arg op:
    case O.ARange{ids, at} O.OpsRANGE{}: Some{at}
    case _ _: None{}

def UOp.axis_type(+ar: O.Arena, +i: U32) -> Maybe<&2, O.AxisType>:
  UOp.axis_type.of(O.Node.arg(O.Arena.node(ar, i)), O.Node.op(O.Arena.node(ar, i)))

# `UOp.is_variable` / `UOp.variables` -- ops.py:1009 and :1037, AND THE TWO NAMES

def mm.u64.of(ok: Bool, +hi: U32, +lo: U32) -> Maybe<&2, H.I64>:
  match ok:
    case True{}: Some{H.i64_of_hi_lo(hi, lo)}
    case False{}: None{}

def mm.u64.lt(+eh: U32, el: U32, +fh: U32, fl: U32) -> Bool:
  Bool.or(U32.is_lt(eh, fh), Bool.and(U32.is_eq(eh, fh), U32.is_lt(el, fl)))

def mm.u32c(+a: U32, b: U32) -> U32:
  Bool.pick(U32, U32.is_lt(U32.add(a, b), a), 1, 0)

def mm.u64.add(+ah: U32, +al: U32, bh: U32, +bl: U32) -> Maybe<&2, H.I64>:
  +lo = U32.add(al, bl)
  +hi = U32.add(U32.add(ah, bh), mm.u32c(al, bl))
  mm.u64.of(Bool.not(mm.u64.lt(hi, lo, ah, al)), hi, lo)

def mm.u64w.sub(+ah: U32, +al: U32, +bh: U32, +bl: U32) -> H.I64:
  H.i64_of_hi_lo(U32.sub(ah, U32.add(bh, mm.u32c(bl, U32.sub(al, bl)))), U32.sub(al, bl))

def mm.u32x16(+x: U32) -> U32: U32.shrn(x, 16n)

def mm.u32lo16(+x: U32) -> U32: U32.and(x, 65535)

def mm.u32m.wide(+p0: U32, +p1: U32, +p2: U32, +p3: U32) -> H.I64:
  +n1 = U32.add(U32.add(mm.u32lo16(p1), mm.u32lo16(p2)), mm.u32x16(p0))
  +n2 = U32.add(U32.add(U32.add(mm.u32x16(p1), mm.u32x16(p2)), mm.u32lo16(p3)), mm.u32x16(n1))
  +n3 = U32.add(mm.u32x16(p3), mm.u32x16(n2))
  H.i64_of_hi_lo(U32.or(mm.u32lo16(n2), U32.shln(mm.u32lo16(n3), 16n)),
    U32.or(mm.u32lo16(p0), U32.shln(mm.u32lo16(n1), 16n)))

def mm.u32m(+a: U32, +b: U32) -> H.I64:
  mm.u32m.wide(U32.mul(mm.u32lo16(a), mm.u32lo16(b)), U32.mul(mm.u32lo16(a), mm.u32x16(b)),
    U32.mul(mm.u32x16(a), mm.u32lo16(b)), U32.mul(mm.u32x16(a), mm.u32x16(b)))

def mm.u64.join(+t0: H.I64, +t1: H.I64, +t2: H.I64, +t3: H.I64) -> Maybe<&2, H.I64>:
  +s = U32.add(U32.add(H.hi32(t0), H.lo32(t1)), H.lo32(t2))
  +u = U32.add(U32.add(U32.add(H.hi32(t1), H.hi32(t2)), H.lo32(t3)), U32.shrn(s, 32n))
  mm.u64.of(Bool.and(Bool.and(U32.is_zero(0), U32.is_zero(H.hi32(t3))), Bool.and(U32.is_zero(0), U32.is_zero(u))),
    U32.or(U32.and(s, 4294967295), U32.shln(U32.and(u, 4294967295), 32n)),
    H.lo32(t0))

def mm.u64.mul(+ah: U32, +al: U32, +bh: U32, +bl: U32) -> Maybe<&2, H.I64>:
  mm.u64.join(mm.u32m(al, bl), mm.u32m(al, bh), mm.u32m(ah, bl), mm.u32m(ah, bh))

# `int(x).bit_length()` is the AND arm's mask width (ops.py:1110) and it is a COUNT,
def mm.u64.shl.lo(+ah: U32, +al: U32, +k: Nat) -> H.I64:
  H.i64_of_hi_lo(U32.or(U32.shln(ah, k), U32.shrn(al, Nat.sub(32n, k))), U32.shln(al, k))

def mm.u64.shl.put(lo: Bool, +ah: U32, +al: U32, +k: Nat) -> H.I64:
  Bool.pick(H.I64, lo, mm.u64.shl.lo(ah, al, k), H.i64_of_hi_lo(U32.shln(al, Nat.sub(k, 32n)), 0))

def mm.u64.shl.lost32(+k: Nat) -> Nat: Nat.sub(32n, k)

def mm.u64.shl.lost64(+k: Nat) -> Nat: Nat.sub(64n, k)

def mm.u64.shl.lost(+k: Nat) -> Nat:
  Bool.pick(Nat, U32.is_le(U32.from_nat(k), 32), mm.u64.shl.lost32(k), mm.u64.shl.lost64(k))

def mm.u64.shl.ok32(+ah: U32, al: U32, +k: Nat) -> Bool:
  Bool.pick(Bool, U32.is_zero(U32.from_nat(k)), True{},
    U32.is_zero(U32.shrn(ah, mm.u64.shl.lost(k))))

def mm.u64.shl.ok(+ah: U32, +al: U32, +k: Nat) -> Bool:
  Bool.pick(Bool, U32.is_le(U32.from_nat(k), 32), mm.u64.shl.ok32(ah, al, k), Bool.and(U32.is_zero(ah), U32.is_zero(U32.shrn(al, mm.u64.shl.lost(k)))))

def mm.u64.shl.of(ok: Bool, +ah: U32, +al: U32, +k: Nat) -> Maybe<&2, H.I64>:
  match ok:
    case True{}: Some{mm.u64.shl.put(U32.is_lt(U32.from_nat(k), 32), ah, al, k)}
    case False{}: None{}

def mm.u64.shl(+ah: U32, +al: U32, +k: Nat) -> Maybe<&2, H.I64>:
  mm.u64.shl.of(mm.u64.shl.ok(ah, al, k), ah, al, k)

def mm.u64.shr.go(+k: Nat, +ah: U32, +al: U32) -> H.I64:
  match k:
    case 0n: H.i64_of_hi_lo(ah, al)
    case 1n+p: mm.u64.shr.go(p, U32.shrn(ah, 1n), U32.or(U32.shrn(al, 1n), U32.shln(U32.and(ah, 1), 31n)))

def mm.u64.shr(+ah: U32, +al: U32, +k: Nat) -> H.I64:
  mm.u64.shr.go(k, ah, al)


type mm.MMSt is Data:
  mm.MMSt{qh: U32, ql: U32, rh: U32, rl: U32, up: Bool, qb: Bool}

def mm.MMSt.qh(x: mm.MMSt) -> U32:
  match x:
    case mm.MMSt{qh, ql, rh, rl, up, qb}: qh

def mm.MMSt.ql(x: mm.MMSt) -> U32:
  match x:
    case mm.MMSt{qh, ql, rh, rl, up, qb}: ql

def mm.MMSt.rh(x: mm.MMSt) -> U32:
  match x:
    case mm.MMSt{qh, ql, rh, rl, up, qb}: rh

def mm.MMSt.rl(x: mm.MMSt) -> U32:
  match x:
    case mm.MMSt{qh, ql, rh, rl, up, qb}: rl

def mm.MMSt.up(x: mm.MMSt) -> Bool:
  match x:
    case mm.MMSt{qh, ql, rh, rl, up, qb}: up

def mm.MMSt.qb(x: mm.MMSt) -> Bool:
  match x:
    case mm.MMSt{qh, ql, rh, rl, up, qb}: qb

def mm.dm.bit(+bh: U32, +bl: U32, +k: Nat, low: Bool) -> U32:
  Bool.pick(U32, low, U32.and(U32.shrn(bl, k), 1), U32.and(U32.shrn(bh, Nat.sub(k, 32n)), 1))

def mm.dm.get_bit(+bh: U32, +bl: U32, +k: Nat) -> U32:
  mm.dm.bit(bh, bl, k, U32.is_lt(U32.from_nat(k), 32))

def mm.dm.put(qh: U32, ql: U32, +r: H.I64) -> mm.MMSt:
  match r:
    case H.I64{nh, nl}: mm.MMSt{qh, ql, nh, nl, False{}, True{} }

def mm.dm.shift(+s: mm.MMSt, bit: U32) -> mm.MMSt:
  mm.MMSt{mm.MMSt.qh(s), mm.MMSt.ql(s), U32.or(U32.shln(mm.MMSt.rh(s), 1n), U32.shrn(mm.MMSt.rl(s), 31n)),
    U32.or(U32.shln(mm.MMSt.rl(s), 1n), bit), U32.is_eq(U32.shrn(mm.MMSt.rh(s), 31n), 1), False{}}

def mm.dm.drop(+s: mm.MMSt, +dh: U32, +dl: U32) -> mm.MMSt:
  mm.dm.put(mm.MMSt.qh(s), mm.MMSt.ql(s), mm.u64w.sub(mm.MMSt.rh(s), mm.MMSt.rl(s), dh, dl))

def mm.dm.same(+s: mm.MMSt) -> mm.MMSt:
  mm.MMSt{mm.MMSt.qh(s), mm.MMSt.ql(s), mm.MMSt.rh(s), mm.MMSt.rl(s), mm.MMSt.up(s), False{}}

def mm.dm.cmp(ge: Bool, s: mm.MMSt, +dh: U32, +dl: U32) -> mm.MMSt:
  match ge:
    case True{}: mm.dm.drop(s, dh, dl)
    case False{}: mm.dm.same(s)

def mm.dm.fit(+s: mm.MMSt, +dh: U32, +dl: U32) -> mm.MMSt:
  mm.dm.cmp(Bool.or(mm.MMSt.up(s), Bool.not(mm.u64.lt(mm.MMSt.rh(s), mm.MMSt.rl(s), dh, dl))), s, dh, dl)

def mm.dm.qbit.hi(+k: Nat, +s: mm.MMSt) -> mm.MMSt:
  mm.MMSt{U32.or(mm.MMSt.qh(s), U32.shln(1, Nat.sub(k, 32n))), mm.MMSt.ql(s), mm.MMSt.rh(s), mm.MMSt.rl(s), False{}, False{}}

def mm.dm.qbit.lo(+k: Nat, +s: mm.MMSt) -> mm.MMSt:
  mm.MMSt{mm.MMSt.qh(s), U32.or(mm.MMSt.ql(s), U32.shln(1, k)), mm.MMSt.rh(s), mm.MMSt.rl(s), False{}, False{}}

def mm.dm.qbit.at(low: Bool, +k: Nat, set: Bool, +s: mm.MMSt) -> mm.MMSt:
  Bool.pick(mm.MMSt, Bool.not(set), s, Bool.pick(mm.MMSt, low, mm.dm.qbit.lo(k, s), mm.dm.qbit.hi(k, s)))

def mm.dm.step(+k: Nat, +s: mm.MMSt, +bh: U32, +bl: U32, +dh: U32, +dl: U32) -> mm.MMSt:
  +f = mm.dm.fit(mm.dm.shift(s, mm.dm.get_bit(bh, bl, k)), dh, dl)
  mm.dm.qbit.at(U32.is_lt(U32.from_nat(k), 32), k, mm.MMSt.qb(f), f)

def mm.dm.loop(+k: Nat, +bh: U32, +bl: U32, +dh: U32, +dl: U32, +s: mm.MMSt) -> mm.MMSt:
  match k:
    case 0n: s
    case 1n+p: mm.dm.loop(p, bh, bl, dh, dl, mm.dm.step(p, s, bh, bl, dh, dl))

# `int(x).bit_length()` -- ops.py:1110's mask width. SOLVED, NOT ROUTED AROUND.
def mm.bl32.p16(+x: U32) -> U32: Bool.pick(U32, U32.is_ge(x, 65536), U32.shrn(x, 16n), x)
def mm.bl32.b16(+x: U32) -> U32: Bool.pick(U32, U32.is_ge(x, 65536), 16, 0)
def mm.bl32.p8(+x: U32) -> U32: Bool.pick(U32, U32.is_ge(x, 256), U32.shrn(x, 8n), x)
def mm.bl32.b8(+x: U32) -> U32: Bool.pick(U32, U32.is_ge(x, 256), 8, 0)
def mm.bl32.p4(+x: U32) -> U32: Bool.pick(U32, U32.is_ge(x, 16), U32.shrn(x, 4n), x)
def mm.bl32.b4(+x: U32) -> U32: Bool.pick(U32, U32.is_ge(x, 16), 4, 0)
def mm.bl32.p2(+x: U32) -> U32: Bool.pick(U32, U32.is_ge(x, 4), U32.shrn(x, 2n), x)
def mm.bl32.b2(+x: U32) -> U32: Bool.pick(U32, U32.is_ge(x, 4), 2, 0)
def mm.bl32.p1(+x: U32) -> U32: Bool.pick(U32, U32.is_ge(x, 2), U32.shrn(x, 1n), x)
def mm.bl32.b1(+x: U32) -> U32: Bool.pick(U32, U32.is_ge(x, 2), 1, 0)

def mm.bl32.tail(+e: U32) -> U32: Bool.pick(U32, U32.is_zero(e), 0, 1)

def mm.bl32(+x: U32) -> U32:
  +a = mm.bl32.p16(x)
  +b = mm.bl32.p8(a)
  +c = mm.bl32.p4(b)
  +d = mm.bl32.p2(c)
  +e = mm.bl32.p1(d)
  +s0 = U32.add(mm.bl32.b16(x), mm.bl32.b8(a))
  +s1 = U32.add(s0, mm.bl32.b4(b))
  +s2 = U32.add(s1, mm.bl32.b2(c))
  +s3 = U32.add(s2, mm.bl32.b1(d))
  U32.add(s3, mm.bl32.tail(e))

def mm.bl64(+hi: U32, +lo: U32) -> U32:
  Bool.pick(U32, U32.is_zero(hi), mm.bl32(lo), U32.add(32, mm.bl32(hi)))

def mm.mask64(+k: U32) -> H.I64:
  H.i64_of_hi_lo(U32.shrn(4294967295, Nat.sub(64n, U32.to_nat(k))), U32.shrn(4294967295, Nat.sub(32n, U32.to_nat(k))))

# THE `Maybe` IS WRAPPING AND NOT REAL: `&` of two in-window pairs is in-window, so this
# limit tinygrad has" is TRUE for the nine integer dtypes and FALSE for `weakint`, whose

type Bnd is Data:
  Bnd{inf: U32}
  BndInt{neg: Bool, mag: H.I64}
  BndFlt{v: F32}

def bnd_ninf() -> Bnd: Bnd{0}

def bnd_pinf() -> Bnd: Bnd{1}

def bnd_i(neg: Bool, mag: H.I64) -> Bnd: BndInt{neg, mag}

def bnd_zero() -> Bnd: BndInt{False{}, H.i64_of_hi_lo(0, 0)}

def bnd_f(v: F32) -> Bnd: BndFlt{v}

def bnd_show(b: Bnd) -> String:
  match b:
    case Bnd{i}: Bool.pick(String, U32.is_zero(i), "NInf", "PInf")
    case BndInt{neg, mag}: String.concat([Bool.pick(String, neg, "-", "+"), H.i64_text(mag)])
    case BndFlt{v}: String.concat(["F", F32.show(v)])

def bnd_flt(top: Bool) -> Bnd: Bool.pick(Bnd, top, bnd_pinf(), bnd_ninf())

def bnd.umax(+bits: U32) -> Bnd: BndInt{False{}, mm.mask64(bits)}

def bnd.pw2(+bits: U32) -> Maybe<&2, H.I64>: mm.u64.shl(0, 1, U32.to_nat(U32.sub(bits, 1)))

def bnd.pw2.got(m: Maybe<&2, H.I64>) -> Bnd:
  match m:
    case Some{mag}: BndInt{True{}, mag}
    case None{}: bnd_ninf()

def bnd.smag(+bits: U32) -> Bnd: bnd.pw2.got(bnd.pw2(bits))

def bnd.smax(+bits: U32) -> Bnd: BndInt{False{}, mm.mask64(U32.sub(bits, 1))}

def bnd_int(+top: Bool, +sgn: Bool, +bits: U32) -> Bnd:
  Bool.pick(Bnd, U32.is_gt(bits, 64), bnd_flt(top),
    Bool.pick(Bnd, top, Bool.pick(Bnd, sgn, bnd.smax(bits), bnd.umax(bits)),
      Bool.pick(Bnd, sgn, bnd.smag(bits), bnd_zero())))

def bnd_fmax(+top: Bool, +m: Nat) -> Bnd:
  Bool.pick(Bnd, top, bnd_f(F32.from_nat(m)), bnd_f(F32.neg(F32.from_nat(m))))

def bnd_lim(+d: S.Dt, top: Bool) -> Bnd:
  match d:
    case S.Dt{0, 1, S.CBool{}, _}: bnd_i(False{}, Bool.pick(H.I64, top, H.i64_of_hi_lo(0, 1), H.i64_of_hi_lo(0, 0)))
    case S.Dt{0, 0, S.CVoid{}, _}: bnd_i(False{}, Bool.pick(H.I64, top, H.i64_of_hi_lo(0, 1), H.i64_of_hi_lo(0, 0)))
    case S.Dt{0, 800, S.CWeakInt{}, _}: bnd_int(top, True{}, 800)
    case S.Dt{1, 8, S.CSint{}, _}: bnd_int(top, True{}, 8)
    case S.Dt{2, 8, S.CUint{}, _}: bnd_int(top, False{}, 8)
    case S.Dt{3, 16, S.CSint{}, _}: bnd_int(top, True{}, 16)
    case S.Dt{4, 16, S.CUint{}, _}: bnd_int(top, False{}, 16)
    case S.Dt{5, 32, S.CSint{}, _}: bnd_int(top, True{}, 32)
    case S.Dt{6, 32, S.CUint{}, _}: bnd_int(top, False{}, 32)
    case S.Dt{7, 64, S.CSint{}, _}: bnd_int(top, True{}, 64)
    case S.Dt{8, 64, S.CUint{}, _}: bnd_int(top, False{}, 64)
    case S.Dt{9, 800, S.CWeakFloat{}, _}: bnd_flt(top)
    case S.Dt{10, 8, S.CFloat{}, "fp8e4m3"}: bnd_fmax(top, 448n)
    case S.Dt{10, 8, S.CFloat{}, "fp8e4m3fnuz"}: bnd_fmax(top, 240n)
    case S.Dt{11, 8, S.CFloat{}, "fp8e5m2"}: bnd_flt(top)
    case S.Dt{11, 8, S.CFloat{}, "fp8e5m2fnuz"}: bnd_fmax(top, 57344n)
    case S.Dt{12, 16, S.CFloat{}, _}: bnd_flt(top)
    case S.Dt{13, 16, S.CFloat{}, _}: bnd_flt(top)
    case S.Dt{14, 32, S.CFloat{}, _}: bnd_flt(top)
    case S.Dt{15, 64, S.CFloat{}, _}: bnd_flt(top)
    case _: bnd_flt(top)

# THE OP TABLE -- ops.py:1105-1163. What follows is `_min_max` with the arena taken

type Bnd2 is Data:
  Bnd2{lo: Bnd, hi: Bnd}

def Bnd2.lo(b: Bnd2) -> Bnd:
  match b:
    case Bnd2{lo, hi}: lo

def Bnd2.hi(b: Bnd2) -> Bnd:
  match b:
    case Bnd2{lo, hi}: hi

def bnd2_show(+b: Bnd2) -> String:
  String.concat(["lo=", bnd_show(Bnd2.lo(b)), " hi=", bnd_show(Bnd2.hi(b))])

def mm.MM2.get(m: Maybe<&2, Bnd2>, fb: Bnd2) -> Bnd2:
  match m:
    case Some{x}: x
    case None{}: fb

type SInt2 is Data:
  SNok{neg: Bool, mag: H.I64}
  SNsat{neg: Bool}

def bnd.same(a: Bool, b: Bool) -> Bool: Bool.not(Bool.xor(a, b))

def bnd.sn.of(b: Bnd) -> SInt2:
  match b:
    case Bnd{i}: SNsat{Bool.pick(Bool, U32.is_zero(i), False{}, True{})}
    case BndInt{neg, +mag}: SNok{neg, mag}
    case BndFlt{v}: SNsat{F32.is_lt(v, 0.0)}

def bnd.sn.out(s: SInt2) -> Bnd:
  match s:
    case SNok{neg, +mag}: BndInt{neg, mag}
    case SNsat{neg}: Bool.pick(Bnd, neg, bnd_ninf(), bnd_pinf())

def bnd.sn.put.sign(neg: Bool, +g: H.I64) -> Bool:
  Bool.pick(Bool, Bool.and(U32.is_zero(H.lo32(g)), U32.is_zero(H.hi32(g))), False{}, neg)

# SAME Python int as `0` and a DIFFERENT `Bnd`, so the gate string differs. It is the same
def bnd.sn.put(neg: Bool, m: Maybe<&2, H.I64>) -> SInt2:
  match m:
    case Some{+g}: SNok{bnd.sn.put.sign(neg, g), g}
    case None{}: SNsat{neg}

def bnd.sn.diff(+xh: U32, +xl: U32, +yh: U32, +yl: U32) -> SInt2:
  Bool.pick(SInt2, mm.u64.lt(xh, xl, yh, yl),
    SNok{True{}, mm.u64w.sub(yh, yl, xh, xl)},
    SNok{False{}, mm.u64w.sub(xh, xl, yh, yl)})

def bnd.sn.add.go(+na: Bool, +ma: H.I64, nb: Bool, +mb: H.I64) -> SInt2:
  Bool.pick(SInt2, bnd.same(na, nb),
    bnd.sn.put(na, mm.u64.add(H.hi32(ma), H.lo32(ma), H.hi32(mb), H.lo32(mb))),
    Bool.pick(SInt2, na,
      bnd.sn.diff(H.hi32(mb), H.lo32(mb), H.hi32(ma), H.lo32(ma)),
      bnd.sn.diff(H.hi32(ma), H.lo32(ma), H.hi32(mb), H.lo32(mb))))

def bnd.sn.add(+a: SInt2, +b: SInt2) -> SInt2:
  match a b:
    case SNsat{na} _: SNsat{na}
    case _ SNsat{nb}: SNsat{nb}
    case SNok{na, ma} SNok{nb, mb}: bnd.sn.add.go(na, ma, nb, mb)

def bnd.sn.neg(s: SInt2) -> SInt2:
  match s:
    case SNsat{neg}: SNsat{Bool.not(neg)}
    case SNok{neg, +mag}: SNok{Bool.not(neg), mag}

def bnd.sn.mul(+a: SInt2, +b: SInt2) -> SInt2:
  match a b:
    case SNsat{na} _: SNsat{na}
    case _ SNsat{nb}: SNsat{nb}
    case SNok{na, ma} SNok{nb, mb}:
      bnd.sn.put(Bool.xor(na, nb), mm.u64.mul(H.hi32(ma), H.lo32(ma), H.hi32(mb), H.lo32(mb)))

def bnd.add(a: Bnd, b: Bnd) -> Bnd: bnd.sn.out(bnd.sn.add(bnd.sn.of(a), bnd.sn.of(b)))

def bnd.sub(a: Bnd, b: Bnd) -> Bnd: bnd.sn.out(bnd.sn.add(bnd.sn.of(a), bnd.sn.neg(bnd.sn.of(b))))

def bnd.mul(a: Bnd, b: Bnd) -> Bnd: bnd.sn.out(bnd.sn.mul(bnd.sn.of(a), bnd.sn.of(b)))

def mm.narrow(+mag: H.I64) -> U32: mm.bl64(H.hi32(mag), H.lo32(mag))

def mm.shamt.lo32(+mag: H.I64) -> U32: H.lo32(mag)

def bnd.shamt.put(bad: Bool, +mag: H.I64) -> Maybe<&2, Nat>:
  match bad:
    case True{}: None{}
    case False{}: Some{U32.to_nat(mm.shamt.lo32(mag))}

def mm.shamt.big(+mag: H.I64) -> Bool: U32.is_gt(mm.bl64(H.hi32(mag), H.lo32(mag)), 64)

def bnd.shamt(b: Bnd) -> Maybe<&2, Nat>:
  match b:
    case BndInt{neg, +mag}: bnd.shamt.put(Bool.or(neg, mm.shamt.big(mag)), mag)
    case _: None{}

def bnd.sn.shl(s: SInt2, +k: Nat) -> SInt2:
  match s:
    case SNsat{neg}: SNsat{neg}
    case SNok{neg, +mag}: bnd.sn.put(neg, mm.u64.shl(H.hi32(mag), H.lo32(mag), k))

def mm.shremask(+k: U32) -> H.I64: H.i64_of_hi_lo(U32.shrn(4294967295, Nat.sub(64n, U32.to_nat(k))), U32.shrn(4294967295, Nat.sub(32n, U32.to_nat(k))))

def bnd.sn.shr.rem(+k: Nat) -> H.I64:
  Bool.pick(H.I64, U32.is_ge(U32.from_nat(k), 32), mm.shremask(U32.from_nat(k)),
    H.i64_of_hi_lo(0, U32.shrn(4294967295, Nat.sub(32n, U32.to_nat(U32.from_nat(k))))))

def bnd.sn.shr.neg(+mag: H.I64, +k: Nat) -> SInt2:
  +q = mm.u64.shr(H.hi32(mag), H.lo32(mag), k)
  +mk = bnd.sn.shr.rem(k)
  +r = H.i64_of_hi_lo(U32.and(H.hi32(mag), H.hi32(mk)), U32.and(H.lo32(mag), H.lo32(mk)))
  bnd.sn.put(True{}, mm.u64.add(H.hi32(q), H.lo32(q), 0, Bool.pick(U32, Bool.and(U32.is_zero(H.lo32(r)), U32.is_zero(H.hi32(r))), 0, 1)))

def bnd.sn.shr.go(neg: Bool, +mag: H.I64, +k: Nat) -> SInt2:
  Bool.pick(SInt2, neg, bnd.sn.shr.neg(mag, k), SNok{False{}, mm.u64.shr(H.hi32(mag), H.lo32(mag), k)})

def bnd.sn.shr(s: SInt2, +k: Nat) -> SInt2:
  match s:
    case SNsat{neg}: SNsat{neg}
    case SNok{neg, +mag}: bnd.sn.shr.go(neg, mag, k)

def bnd.shl(a: Bnd, +k: Nat) -> Bnd: bnd.sn.out(bnd.sn.shl(bnd.sn.of(a), k))

def bnd.shr(a: Bnd, +k: Nat) -> Bnd: bnd.sn.out(bnd.sn.shr(bnd.sn.of(a), k))

def bnd.lt.i(+na: Bool, +ma: H.I64, +nb: Bool, +mb: H.I64) -> Bool:
  Bool.pick(Bool, na,
    Bool.pick(Bool, nb, mm.u64.lt(H.hi32(mb), H.lo32(mb), H.hi32(ma), H.lo32(ma)), True{}),
    Bool.pick(Bool, nb, False{}, mm.u64.lt(H.hi32(ma), H.lo32(ma), H.hi32(mb), H.lo32(mb))))

def bnd.lt(+a: Bnd, +b: Bnd) -> Bool:
  match a b:
    case BndInt{na, ma} BndInt{nb, mb}: bnd.lt.i(na, ma, nb, mb)
    case BndFlt{fa} BndFlt{fb}: F32.is_lt(fa, fb)
    case Bnd{i} BndInt{_, _}: U32.is_zero(i)
    case BndInt{_, _} Bnd{i}: U32.is_zero(i)
    case Bnd{i} BndFlt{_}: U32.is_zero(i)
    case BndFlt{_} Bnd{i}: U32.is_zero(i)
    case Bnd{i} Bnd{j}: Bool.pick(Bool, U32.is_zero(i), True{}, False{})
    case _ _: False{}

def bnd.eq(+a: Bnd, +b: Bnd) -> Bool:
  match a b:
    case Bnd{i} Bnd{j}: U32.is_eq(i, j)
    case BndInt{na, ma} BndInt{nb, mb}:
      Bool.and(bnd.same(na, nb), Bool.and(U32.is_eq(H.hi32(ma), H.hi32(mb)), U32.is_eq(H.lo32(ma), H.lo32(mb))))
    case BndFlt{fa} BndFlt{fb}: F32.is_eq(fa, fb)
    case _ _: False{}

def bnd.min(+a: Bnd, +b: Bnd) -> Bnd: Bool.pick(Bnd, bnd.lt(a, b), a, b)

def bnd.max(+a: Bnd, +b: Bnd) -> Bnd: Bool.pick(Bnd, bnd.lt(a, b), b, a)

def bnd_tf(c: Bool) -> Bnd: Bool.pick(Bnd, c, bnd_i(False{}, H.i64_of_hi_lo(0, 1)), bnd_i(False{}, H.i64_of_hi_lo(0, 0)))

def mm.i64.is_neg(+i: H.I64) -> Bool: U32.is_eq(U32.shrn(H.hi32(i), 31n), 1)

def mm.i64.mag(+i: H.I64) -> H.I64:
  +c = H.i64_of_hi_lo(U32.not(H.hi32(i)), U32.not(H.lo32(i)))
  H.i64_of_hi_lo(U32.add(H.hi32(c), mm.u32c(H.lo32(c), 1)), U32.add(H.lo32(c), 1))

def mm.i64.to_bnd(+i: H.I64) -> Bnd:
  Bool.pick(Bnd, mm.i64.is_neg(i), bnd_i(True{}, mm.i64.mag(i)), bnd_i(False{}, i))

def mm.unbound() -> Bnd2: Bnd2{bnd_ninf(), bnd_pinf()}

def mm.s0(+xs: List<&2, Bnd2>) -> Bnd2: Maybe.default(&2, Bnd2, List.get(&2, Bnd2, xs, U32.to_nat(0)), mm.unbound())

def mm.s1(+xs: List<&2, Bnd2>) -> Bnd2: Maybe.default(&2, Bnd2, List.get(&2, Bnd2, xs, U32.to_nat(1)), mm.unbound())

def mm.s2(+xs: List<&2, Bnd2>) -> Bnd2: Maybe.default(&2, Bnd2, List.get(&2, Bnd2, xs, U32.to_nat(2)), mm.unbound())

def mm.default(+d: S.Dt) -> Bnd2: Bnd2{bnd_lim(d, False{}), bnd_lim(d, True{})}

def dt_is.not_float(+d: S.Dt) -> Bool:
  match d:
    case S.Dt{_, _, S.CFloat{}, _}: False{}
    case _: True{}

def dt_is.is_int(+d: S.Dt) -> Bool:
  match d:
    case S.Dt{_, _, S.CSint{}, _}: True{}
    case S.Dt{_, _, S.CUint{}, _}: True{}
    case _: False{}

def dt_is.is_bool(+d: S.Dt) -> Bool:
  match d:
    case S.Dt{_, _, S.CBool{}, _}: True{}
    case _: False{}

# `dtypes.weaks` -- dtype.py:160 -- is `(weakint, weakfloat)`, and `S.Cls` names the
def dt_is.is_void(+d: S.Dt) -> Bool:
  match d:
    case S.Dt{_, _, S.CVoid{}, _}: True{}
    case _: False{}

def bnd_bin.nonneg(b: Bnd) -> Bool:
  match b:
    case BndInt{neg, mag}: Bool.not(neg)
    case _: False{}

def bnd_bin.and_gate(+s1: Bnd2, d: S.Dt) -> Bool:
  Bool.and(dt_is.is_int(d), Bool.and(bnd.eq(Bnd2.lo(s1), Bnd2.hi(s1)), bnd_bin.nonneg(Bnd2.lo(s1))))

def mm.and64(+ah: U32, +al: U32, +bh: U32, +bl: U32) -> H.I64: H.i64_of_hi_lo(U32.and(ah, bh), U32.and(al, bl))

def mm.bin.and_int.mask.go(+ma: H.I64, nc: Bool, +mc: H.I64) -> Bnd:
  +mk = mm.mask64(mm.narrow(ma))
  bnd_i(nc, mm.and64(H.hi32(mk), H.lo32(mk), H.hi32(mc), H.lo32(mc)))

def mm.bin.and_int.mask(a: Bnd, c: Bnd) -> Bnd:
  match a c:
    case BndInt{_, +ma} BndInt{nc, +mc}: mm.bin.and_int.mask.go(ma, nc, mc)
    case _ _: bnd_pinf()

# otherwise. The mask is `mm_mask64`, which is the AND arm of `ops.py:1110` verbatim and
def mm.bin.and_int.go(+s0: Bnd2, +s1: Bnd2) -> Bnd2:
  Bool.pick(Bnd2, bnd.lt(Bnd2.lo(s0), bnd_zero()), Bnd2{bnd_zero(), Bnd2.hi(s1)},
    Bnd2{bnd_zero(), bnd.min(Bnd2.hi(s0), mm.bin.and_int.mask(Bnd2.hi(s0), Bnd2.hi(s1)))})

def bnd.nz(b: Bnd) -> Bool:
  match b:
    case BndInt{neg, +mag}: Bool.or(neg, Bool.not(Bool.and(U32.is_zero(H.lo32(mag)), U32.is_zero(H.hi32(mag)))))
    case _: True{}

def bnd.and(+a: Bnd, b: Bnd) -> Bnd: Bool.pick(Bnd, bnd.nz(a), b, a)
def mm.bin.and_bool.go(+s0: Bnd2, +s1: Bnd2) -> Bnd2:
  Bnd2{bnd.and(Bnd2.lo(s0), Bnd2.lo(s1)), bnd.and(Bnd2.hi(s0), Bnd2.hi(s1))}

def mm.bin.and_int(gate: Bool, +s0: Bnd2, +s1: Bnd2) -> Maybe<&2, Bnd2>:
  match gate:
    case True{}: Some{mm.bin.and_int.go(s0, s1)}
    case False{}: None{}

def mm.bin.and(bl: Bool, d: S.Dt, +s0: Bnd2, +s1: Bnd2) -> Maybe<&2, Bnd2>:
  match bl:
    case True{}: Some{mm.bin.and_bool.go(s0, s1)}
    case False{}: mm.bin.and_int(bnd_bin.and_gate(s1, d), s0, s1)

def bnd.or(+a: Bnd, b: Bnd) -> Bnd: Bool.pick(Bnd, bnd.nz(a), a, b)

def mm.bin.or_bool(bl: Bool, +s0: Bnd2, +s1: Bnd2) -> Maybe<&2, Bnd2>:
  match bl:
    case True{}: Some{Bnd2{bnd.or(Bnd2.lo(s0), Bnd2.lo(s1)), bnd.or(Bnd2.hi(s0), Bnd2.hi(s1))}}
    case False{}: None{}

def mm.bin.mul(+s0: Bnd2, +s1: Bnd2) -> Bnd2:
  +p0 = bnd.mul(Bnd2.lo(s0), Bnd2.lo(s1))
  +p1 = bnd.mul(Bnd2.lo(s0), Bnd2.hi(s1))
  +p2 = bnd.mul(Bnd2.hi(s0), Bnd2.lo(s1))
  +p3 = bnd.mul(Bnd2.hi(s0), Bnd2.hi(s1))
  +a = bnd.min(p0, p1)
  +b = bnd.min(p2, p3)
  +c = bnd.max(p0, p1)
  +d = bnd.max(p2, p3)
  Bnd2{bnd.min(a, b), bnd.max(c, d)}

def bnd.is_int(b: Bnd) -> Bool:
  match b:
    case BndInt{neg, mag}: True{}
    case _: False{}

def mm.bin.sh.go(+s0: Bnd2, lft: Bool, +k: Nat) -> Bnd2:
  Bool.pick(Bnd2, lft, Bnd2{bnd.shl(Bnd2.lo(s0), k), bnd.shl(Bnd2.hi(s0), k)},
    Bnd2{bnd.shr(Bnd2.lo(s0), k), bnd.shr(Bnd2.hi(s0), k)})

def mm.bin.sh(k: Maybe<&2, Nat>, +s0: Bnd2, lft: Bool) -> Maybe<&2, Bnd2>:
  match k:
    case Some{n}: Some{mm.bin.sh.go(s0, lft, n)}
    case None{}: None{}

def mm.bin.sh.k(ok: Bool, +s0: Bnd2, +s1: Bnd2) -> Maybe<&2, Nat>:
  match ok:
    case True{}: bnd.shamt(Bnd2.lo(s1))
    case False{}: None{}

def mm.bin.sh.ok(+s0: Bnd2, +s1: Bnd2) -> Bool:
  Bool.and(Bool.and(bnd.eq(Bnd2.lo(s1), Bnd2.hi(s1)), bnd.is_int(Bnd2.lo(s0))),
    Bool.and(bnd.is_int(Bnd2.hi(s0)), bnd.is_int(Bnd2.lo(s1))))

def mm.bin.xor(gate: Bool, +s0: Bnd2, +s1: Bnd2) -> Maybe<&2, Bnd2>:
  match gate:
    case True{}: Some{Bnd2{bnd.add(bnd.sn.out(bnd.sn.neg(bnd.sn.of(Bnd2.hi(s0)))), bnd_i(True{}, H.i64_of_hi_lo(0, 1))), bnd.add(bnd.sn.out(bnd.sn.neg(bnd.sn.of(Bnd2.lo(s0)))), bnd_i(True{}, H.i64_of_hi_lo(0, 1)))}}
    case False{}: None{}

def bnd_minus_one() -> Bnd: bnd_i(True{}, H.i64_of_hi_lo(0, 1))

def mm.bin.xor.gate(+s1: Bnd2) -> Bool:
  Bool.and(bnd.eq(Bnd2.lo(s1), bnd_minus_one()), bnd.eq(Bnd2.hi(s1), bnd_minus_one()))

def mm.bin.max(+s0: Bnd2, +s1: Bnd2) -> Bnd2:
  Bnd2{bnd.max(Bnd2.lo(s0), Bnd2.lo(s1)), bnd.max(Bnd2.hi(s0), Bnd2.hi(s1))}

def mm.bin.cmplt(+s0: Bnd2, +s1: Bnd2) -> Bnd2:
  Bnd2{bnd_tf(bnd.lt(Bnd2.hi(s0), Bnd2.lo(s1))), bnd_tf(bnd.lt(Bnd2.lo(s0), Bnd2.hi(s1)))}

def mm.bin.cmpne(+s0: Bnd2, +s1: Bnd2) -> Bnd2:
  Bnd2{bnd_tf(Bool.or(bnd.lt(Bnd2.hi(s0), Bnd2.lo(s1)), bnd.lt(Bnd2.hi(s1), Bnd2.lo(s0)))),
    bnd_tf(Bool.not(Bool.and(bnd.eq(Bnd2.lo(s0), Bnd2.hi(s0)),
      Bool.and(bnd.eq(Bnd2.lo(s1), Bnd2.hi(s1)), bnd.eq(Bnd2.lo(s0), Bnd2.lo(s1))))))}

def mm.bin.add(+s0: Bnd2, +s1: Bnd2) -> Bnd2:
  Bnd2{bnd.add(Bnd2.lo(s0), Bnd2.lo(s1)), bnd.add(Bnd2.hi(s0), Bnd2.hi(s1))}

def mm.bin.sub(+s0: Bnd2, +s1: Bnd2) -> Bnd2:
  Bnd2{bnd.sub(Bnd2.lo(s0), Bnd2.hi(s1)), bnd.sub(Bnd2.hi(s0), Bnd2.lo(s1))}

def mm.bin.arm(+op: O.Op, +srcs: List<&2, Bnd2>, +d: S.Dt) -> Maybe<&2, Bnd2>:
  match op:
    case O.OpsADD{}: Some{mm.bin.add(mm.s0(srcs), mm.s1(srcs))}
    case O.OpsSUB{}: Some{mm.bin.sub(mm.s0(srcs), mm.s1(srcs))}
    case O.OpsAND{}: mm.bin.and(dt_is.is_bool(d), d, mm.s0(srcs), mm.s1(srcs))
    case O.OpsMUL{}: Some{mm.bin.mul(mm.s0(srcs), mm.s1(srcs))}
    case O.OpsSHL{}: mm.bin.sh(mm.bin.sh.k(mm.bin.sh.ok(mm.s0(srcs), mm.s1(srcs)), mm.s0(srcs), mm.s1(srcs)), mm.s0(srcs), True{})
    case O.OpsSHR{}: mm.bin.sh(mm.bin.sh.k(mm.bin.sh.ok(mm.s0(srcs), mm.s1(srcs)), mm.s0(srcs), mm.s1(srcs)), mm.s0(srcs), False{})
    case O.OpsXOR{}: mm.bin.xor(mm.bin.xor.gate(mm.s1(srcs)), mm.s0(srcs), mm.s1(srcs))
    case O.OpsMAX{}: Some{mm.bin.max(mm.s0(srcs), mm.s1(srcs))}
    case O.OpsCMPLT{}: Some{mm.bin.cmplt(mm.s0(srcs), mm.s1(srcs))}
    case O.OpsCMPNE{}: Some{mm.bin.cmpne(mm.s0(srcs), mm.s1(srcs))}
    case O.OpsOR{}: mm.bin.or_bool(dt_is.is_bool(d), mm.s0(srcs), mm.s1(srcs))
    case _: None{}

def mm.lift.bin(enter: Bool, +op: O.Op, +srcs: List<&2, Bnd2>, d: S.Dt) -> Maybe<&2, Bnd2>:
  match enter:
    case True{}: mm.bin.arm(op, srcs, d)
    case False{}: None{}

def mm.where(+srcs: List<&2, Bnd2>) -> Bnd2:
  +a = mm.s1(srcs)
  +b = mm.s2(srcs)
  Bnd2{bnd.min(Bnd2.lo(a), Bnd2.lo(b)), bnd.max(Bnd2.hi(a), Bnd2.hi(b))}

def mm.end.flt(+i: H.I64) -> Bnd:
  bnd_f(Bool.pick(F32, mm.i64.is_neg(i),
    F32.neg(U32.to_f32(H.lo32(mm.i64.mag(i)))),
    U32.to_f32(H.lo32(i))))

def mm.end(isflt: Bool, +i: H.I64) -> Bnd:
  match isflt:
    case True{} : mm.end.flt(i)
    case False{}: mm.i64.to_bnd(i)

def mm.defines.got(pr: O.PyRange, +d: S.Dt) -> Bnd2:
  match pr:
    case O.PyRange{lo, hi}:
      +flt = Bool.not(dt_is.not_float(d))
      Bnd2{mm.end(flt, lo), mm.end(flt, hi)}

def mm.defines.range(r: Maybe<&2, O.PyRange>, +d: S.Dt) -> Bnd2:
  match r:
    case Some{pr}: mm.defines.got(pr, d)
    case None{}: mm.default(d)

def mm.defines.pa(pa: O.ParamArg, +d: S.Dt) -> Bnd2:
  match pa:
    case O.ParamArg{_, _, vmin_vmax, _, _, _, _, _, _, _, _, _}: mm.defines.range(vmin_vmax, d)

def mm.defines(arg: O.Arg, +d: S.Dt) -> Bnd2:
  match arg:
    case O.AParam{pa}: mm.defines.pa(pa, d)
    case _: mm.default(d)

def bnd_one() -> Bnd: bnd_i(False{}, H.i64_of_hi_lo(0, 1))

def mm.range(vd: Bool, +srcs: List<&2, Bnd2>, +d: S.Dt) -> Bnd2:
  match vd:
    case True{}: mm.default(d)
    case False{}: Bnd2{bnd_zero(), bnd.sub(Bnd2.hi(mm.s0(srcs)), bnd_one())}

def mm.stack.step.go(+acc: Bnd2, +x: Bnd2) -> Bnd2:
  Bnd2{bnd.min(Bnd2.lo(acc), Bnd2.lo(x)), bnd.max(Bnd2.hi(acc), Bnd2.hi(x))}

def mm.stack.step(acc: Bnd2, x: Bnd2) -> Bnd2: mm.stack.step.go(acc, x)

def mm.stack(+srcs: List<&2, Bnd2>) -> Bnd2:
  List.foldl(~&2, ~Bnd2, ~Bnd2, mm.stack.step, srcs, Bnd2{bnd_pinf(), bnd_ninf()})

def mm.const.f(nan: Bool, +f: F32) -> Maybe<&2, Bnd2>:
  match nan:
    case True{}: Some{Bnd2{bnd_f(f), bnd_f(f)}}
    case False{}: None{}

def mm.const.f.of(+f: F32) -> Maybe<&2, Bnd2>:
  mm.const.f(F32.is_eq(f, f), f)

def mm.i64.same(+i: H.I64) -> Bnd2:
  +b = mm.i64.to_bnd(i)
  Bnd2{b, b}

def mm.const.v(v: O.Const) -> Maybe<&2, Bnd2>:
  match v:
    case O.CBool{b}: Bool.pick(Maybe<&2, Bnd2>, b, Some{Bnd2{bnd_tf(True{}), bnd_tf(True{})}}, Some{Bnd2{bnd_tf(False{}), bnd_tf(False{})}})
    case O.CInt{i}: Some{mm.i64.same(i)}
    case O.CFloat{f}: mm.const.f.of(f)
    case O.CInvalid{}: None{}

def mm.const(arg: O.Arg, +d: S.Dt) -> Bnd2:
  match arg:
    case O.APy{v}: mm.MM2.get(mm.const.v(v), mm.default(d))
    case _: mm.default(d)

def bnd.is_flt(b: Bnd) -> Bool:
  match b:
    case BndFlt{v}: True{}
    case _: False{}

def mm.pad.flt.hi(+f: F32) -> Bnd:
  Bool.pick(Bnd, F32.is_lt(0.0, f), bnd_f(f), bnd_zero())

def mm.pad.flt.pick(+f: F32, +hi: Bnd) -> Bnd2:
  Bool.pick(Bnd2, F32.is_lt(f, 0.0), Bnd2{bnd_f(f), bnd_zero()},
    Bnd2{bnd_zero(), mm.pad.flt.hi(f)})

def mm.pad.flt(lo: Bnd, hi: Bnd) -> Bnd2:
  match lo:
    case BndFlt{f}: mm.pad.flt.pick(f, hi)
    case _: Bnd2{bnd.min(lo, bnd_zero()), bnd.max(hi, bnd_zero())}

def mm.pad(+srcs: List<&2, Bnd2>) -> Bnd2:
  +s = mm.s0(srcs)
  Bool.pick(Bnd2, bnd.is_flt(Bnd2.lo(s)), mm.pad.flt(Bnd2.lo(s), Bnd2.hi(s)),
    Bnd2{bnd.min(Bnd2.lo(s), bnd_zero()), bnd.max(Bnd2.hi(s), bnd_zero())})

def mm.lift.mv(+srcs: List<&2, Bnd2>) -> Bnd2: mm.s0(srcs)

def mm.lift.rest(+op: O.Op, +srcs: List<&2, Bnd2>, arg: O.Arg, +d: S.Dt) -> Bnd2:
  match op:
    case O.OpsWHERE{}: mm.where(srcs)
    case O.OpsPARAM{}: mm.defines(arg, d)
    case O.OpsBUFFER{}: mm.defines(arg, d)
    case O.OpsALLOC{}: mm.defines(arg, d)
    case O.OpsRANGE{}: mm.range(dt_is.is_void(d), srcs, d)
    case O.OpsSPECIAL{}: mm.range(dt_is.is_void(d), srcs, d)
    case O.OpsSTACK{}: mm.stack(srcs)
    case O.OpsCONST{}: mm.const(arg, d)
    case O.OpsPAD{}: mm.pad(srcs)
    case O.OpsRESHAPE{}: mm.lift.mv(srcs)
    case O.OpsEXPAND{}: mm.lift.mv(srcs)
    case O.OpsPERMUTE{}: mm.lift.mv(srcs)
    case O.OpsSHRINK{}: mm.lift.mv(srcs)
    case O.OpsINDEX{}: mm.lift.mv(srcs)
    case O.OpsSTAGE{}: mm.lift.mv(srcs)
    case O.OpsAFTER{}: mm.lift.mv(srcs)
    case O.OpsDETACH{}: mm.lift.mv(srcs)
    case O.OpsCOPY{}: mm.lift.mv(srcs)
    case O.OpsCONTIGUOUS_BACKWARD{}: mm.lift.mv(srcs)
    case O.OpsCAST{}: mm.lift.mv(srcs)
    case _: mm.default(d)

def mm.lift(+op: O.Op, +srcs: List<&2, Bnd2>, arg: O.Arg, +d: S.Dt) -> Bnd2:
  mm.MM2.get(mm.lift.bin(Bool.and(O.GroupOp.binary(op), dt_is.not_float(d)), op, srcs, d), mm.lift.rest(op, srcs, arg, d))

type Folded is Data:
  Folded{ar: O.Arena, tb: Table}

def Folded.ar(x: Folded) -> O.Arena:
  match x:
    case Folded{ar, t}: ar

def Folded.t(x: Folded) -> Table:
  match x:
    case Folded{ar, t}: t

def g_buf() -> O.ParamArg:
  O.ParamArg{0, S.int32(), None{}, None{}, S.AGlobal{}, Some{S.D1{0}},
    False{}, None{}, None{}, False{}, None{}, None{}}

# `UOp(op, src=(self,)+UOp.sink(*usrcs).simplify().src)` (ops.py:835).
def dt_is.pick(m: Maybe<&2, S.Dt>, want: S.Dt) -> Bool:
  match m:
    case Some{d}: O.eq_dt(d, want)
    case None{}: False{}

def lf_row(nm: String, b: Bnd2) -> IO(Unit):
  IO.print(String.concat(["lf_", nm, " ", bnd2_show(b)]))

def lf_c0() -> List<&2, Bnd2>: Nil{}

def lf_c1(+a: Bnd) -> List<&2, Bnd2>: [Bnd2{a, a}]

def lf_c2(+a: Bnd, +b: Bnd) -> List<&2, Bnd2>: [Bnd2{a, a}, Bnd2{b, b}]

def lf_c3(+a: Bnd, +b: Bnd, +c: Bnd) -> List<&2, Bnd2>: [Bnd2{a, a}, Bnd2{b, b}, Bnd2{c, c}]

def lf_pa(lo: H.I64, hi: H.I64) -> O.Arg:
  O.AParam{O.ParamArg{0, S.int32(), Some{O.PyRange{lo, hi}}, None{}, S.AGlobal{}, None{},
    False{}, None{}, None{}, False{}, None{}, None{}}}

def fold.ended(ar: O.Arena, tb: Table, i: U32) -> Maybe<&2, List<&2, U32>>:
  fold.ended.of(Kahn.get(i, tb))

def fold.base(ar: O.Arena, tb: Table, i: U32) -> Maybe<&1, U32>:
  fold.base.of(Kahn.get(i, tb))

# `UOp.base` -- ops.py:785. The fold carries the index, so this is a table read.
def UOp.base(ar: O.Arena, tb: Table, i: U32) -> Maybe<&1, U32>:
  fold.base(ar, tb, i)

# `UOp.unsharded_base` -- ops.py:769 -- and `UOp.storage_base` -- ops.py:782. The
def fold.unbase(ar: O.Arena, tb: Table, i: U32) -> Maybe<&1, U32>:
  fold.unbase.of(Kahn.get(i, tb))

def UOp.unsharded_base(ar: O.Arena, tb: Table, i: U32) -> Maybe<&1, U32>:
  fold.unbase(ar, tb, i)

def fold.sbase(ar: O.Arena, tb: Table, i: U32) -> Maybe<&1, U32>:
  fold.sbase.of(Kahn.get(i, tb))

def UOp.storage_base(ar: O.Arena, tb: Table, i: U32) -> Maybe<&1, U32>:
  fold.sbase(ar, tb, i)

# `UOp.is_virtual` -- ops.py:891. `self.device is None or self.dtype in dtypes.weaks`
def fold.addr(ar: O.Arena, tb: Table, i: U32) -> Maybe<&2, Maybe<&2, S.Addr>>:
  fold.addr.of(Kahn.get(i, tb))

def fold.device(ar: O.Arena, tb: Table, i: U32) -> Maybe<&2, Maybe<&2, S.Dev>>:
  fold.device.of(Kahn.get(i, tb))

def fold.shape(ar: O.Arena, tb: Table, i: U32) -> Maybe<&2, Maybe<&2, List<&2, O.Sint>>>:
  fold.shape.of(Kahn.get(i, tb))

def is_unit_shape(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>, unit: Bool) -> Bool:
  match m:
    case Some{Some{Nil{}}}: unit
    case _: Bool.not(unit)

# callers reach the shape by DIFFERENT ROADS -- this file through the FOLD TABLE,
def isvar_arg(+vv: Maybe<&2, O.PyRange>, +ad: S.Addr) -> Bool:
  match vv ad:
    case Some{_} S.Aalu{}: True{}
    case _ _: False{}

def isvar_pa(+pa: O.ParamArg, +sh: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Bool:
  Bool.and(isvar_arg(O.ParamArg.vmin_vmax(pa), O.ParamArg.addrspace(pa)), is_unit_shape(sh, True{}))

def UOp.is_variable.of(+arg: O.Arg, +op: O.Op, +sh: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Bool:
  match arg op:
    case O.AParam{pa} O.OpsPARAM{}: isvar_pa(pa, sh)
    case _ _: False{}

def UOp.is_variable(+ar: O.Arena, +tb: Table, +i: U32) -> Bool:
  UOp.is_variable.of(O.Node.arg(O.Arena.node(ar, i)), O.Node.op(O.Arena.node(ar, i)), fold.shape(ar, tb, i))

# `UOp.unbound` -- ops.py:1027. `self.replace(arg=replace(self.arg, val=None),
def UOp.unbound.arg(+x: O.ParamArg) -> O.ParamArg:
  match x:
    case O.ParamArg{slot, dtype, vmin_vmax, name, addrspace, device, volatile, image, buffer, bind_on_realize, _val, spec}:
      O.ParamArg{slot, dtype, vmin_vmax, name, addrspace, device, volatile, image, buffer,
                 bind_on_realize, None{}, spec}

def UOp.unbound.of(+arg: O.Arg, +ar: O.Arena, +i: U32) -> O.Found:
  match arg:
    case O.AParam{pa}: O.UOp.new(ar, O.Node.op(O.Arena.node(ar, i)), O.Node.src(O.Arena.node(ar, i)), O.AParam{UOp.unbound.arg(pa)}, O.TNone{})
    case _: O.Found{ar, i}

def UOp.unbound(+ar: O.Arena, +i: U32) -> O.Found:
  UOp.unbound.of(O.Node.arg(O.Arena.node(ar, i)), ar, i)

def fold.dt(ar: O.Arena, tb: Table, i: U32) -> Maybe<&2, S.Dt>:
  fold.dt.of(Kahn.get(i, tb))

def dt_is(+x: Folded, i: U32, want: S.Dt) -> Bool:
  dt_is.pick(fold.dt(Folded.ar(x), Folded.t(x), i), want)

# answer well-founded. ops.py spells that `recursive_property` (ops.py:218).

# `UOp.variables` -- ops.py:1037, THE NAME `codegen/__init__.bend`'s
type VarR is Data:
  VarR{ar: O.Arena, xs: List<&2, U32>}

def VarR.ar(x: VarR) -> O.Arena:
  match x:
    case VarR{ar, xs}: ar

def VarR.xs(x: VarR) -> List<&2, U32>:
  match x:
    case VarR{ar, xs}: xs

def UOp.vpush.add(+u: U32, +r: VarR) -> VarR:
  VarR{VarR.ar(r), Bool.pick(List<&2, U32>, List.contains(U32, U32.is_eq, VarR.xs(r), u), VarR.xs(r), List.append(&2, U32, VarR.xs(r), [u]))}

def UOp.vpush.one(+tb: Table, +x: U32, +r: VarR) -> VarR:
  +f = UOp.unbound(VarR.ar(r), x)
  UOp.vpush.add(Bool.pick(U32, UOp.is_variable(VarR.ar(r), tb, x), O.Found.i(f), x), VarR{O.Found.ar(f), VarR.xs(r)})

def UOp.vpush.mint(+hi: H.I64, +d: S.Dt, +r: VarR) -> VarR:
  +f = O.UOp.variable(VarR.ar(r), "_device_num", H.i64_zero(), hi, d)
  UOp.vpush.add(O.Found.i(f), VarR{O.Found.ar(f), VarR.xs(r)})

def UOp.variables.pa(+tb: Table, +x: U32, +ad: S.Addr, +r: VarR) -> Maybe<&2, VarR>:
  match ad:
    case S.Aalu{}: Some{UOp.vpush.one(tb, x, r)}
    case _: Some{r}

def UOp.variables.mint.of(+e: Maybe<&2, H.I64>, +d: Maybe<&2, S.Dt>, +r: VarR) -> Maybe<&2, VarR>:
  match e d:
    case Some{end} Some{dt}: Some{UOp.vpush.mint(H.i64_sub(end, H.i64_one()), dt, r)}
    case _ _: None{}

def UOp.variables.at(+tb: Table, +x: U32, +at: O.AxisType, +r: VarR) -> Maybe<&2, VarR>:
  match at:
    case O.AXIS_DEVICE{}: UOp.variables.mint.of(rng_width.of(VarR.ar(r), x), fold.dt(VarR.ar(r), tb, x), r)
    case _: Some{r}

def UOp.variables.step.of(+acc: Maybe<&2, VarR>, +op: O.Op, +arg: O.Arg, +tb: Table, +x: U32) -> Maybe<&2, VarR>:
  match acc op arg:
    case None{} _ _: None{}
    case Some{r} O.OpsPARAM{} O.AParam{pa}: UOp.variables.pa(tb, x, O.ParamArg.addrspace(pa), r)
    case Some{r} O.OpsRANGE{} O.ARange{ids, at}: UOp.variables.at(tb, x, at, r)
    case Some{_} _ _: acc

def UOp.variables.go(+xs: List<&2, U32>, fuel: Nat, +tb: Table, +acc: Maybe<&2, VarR>) -> Maybe<&2, VarR>:
  match xs acc:
    case Nil{} _: acc
    case _ None{}: None{}
    case x <> t Some{r}: UOp.variables.go(t, fuel, tb, UOp.variables.step.of(acc, O.Node.op(O.Arena.node(VarR.ar(r), x)), O.Node.arg(O.Arena.node(VarR.ar(r), x)), tb, x))

def UOp.variables(+ar: O.Arena, +tb: Table, +i: U32, +fuel: Nat) -> Maybe<&2, VarR>:
  UOp.variables.go(O.UOp.backward_slice_with_self(fuel, ar, i), fuel, tb, Some{VarR{ar, Nil{}}})

def Kahn.gather.step(hit: Maybe<&2, Derived>, +g: Gathered) -> Gathered:
  match hit:
    case Some{d}: Gathered{List.append(&2, Derived, Gathered.acc(g), [d]), Gathered.ok(g)}
    case None{}: Gathered{Gathered.acc(g), False{}}

def Kahn.gather.go(srcs: List<&2, U32>, +tb: Table, +g: Gathered) -> Maybe<&2, List<&2, Derived>>:
  match srcs:
    case Nil{}: Kahn.gather.done(Gathered.acc(g), Gathered.ok(g))
    case s <> t: Kahn.gather.go(t, tb, Kahn.gather.step(Kahn.get(s, tb), g))

def Kahn.ans.of(d: Maybe<&2, Derived>, +i: U32, +tb: Table) -> Table:
  match d:
    case Some{x}: Table.put(i, tb, Resolved{i, x})
    case None{}: tb

def Kahn.ans(+ar: O.Arena, nd: O.Node, +i: U32, +tb: Table, ss: List<&2, Derived>) -> Table:
  Kahn.ans.of(derived(ar, i, nd, ss), i, tb)

def Kahn.step.of(gs: Maybe<&2, List<&2, Derived>>, +ar: O.Arena, nd: O.Node, i: U32, +tb: Table) -> Table:
  match gs:
    case Some{ss}: Kahn.ans(ar, nd, i, tb, ss)
    case None{}: tb

def Kahn.step(+ar: O.Arena, +nd: O.Node, i: U32, +tb: Table) -> Table:
  Kahn.step.of(Kahn.gather.go(O.Node.src(nd), tb, Gathered{Nil{}, True{}}), ar, nd, i, tb)

def Kahn.walk(+ar: O.Arena, ns: List<&2, O.Node>, +i: U32, +tb: Table) -> Table:
  match ns:
    case Nil{}: tb
    case nd <> t: Kahn.walk(ar, t, U32.add(i, 1), Kahn.roll(Kahn.step(ar, nd, i, tb), i))

def Kahn.walk.chunks(+ar: O.Arena, cs: List<&2, List<&2, O.Node>>, +i: U32, +tb: Table) -> Table:
  match cs:
    case Nil{}: tb
    case c <> t: Kahn.walk.chunks(ar, t, U32.add(i, 32), Kahn.walk(ar, c, i, tb))

def UOp.fold(+ar: O.Arena) -> Table:
  Kahn.walk.chunks(ar, O.Arena.cs(ar), 0, Table{Nil{}, Nil{}, 0})

def fold_tail.go(c: List<&2, O.Node>, n: Nat) -> List<&2, O.Node>:
  match c n:
    case Nil{} _: Nil{}
    case h <> t 0n: h <> t
    case _ <> t 1n+p: fold_tail.go(t, p)

def UOp.fold.from(+ar: O.Arena, +tb: Table, +m: U32) -> Table:
  +cs = O.Arena.cs(ar)
  +k = U32.to_nat(U32.shrn(m, 5n))
  +tail = fold_tail.go(O.Arena.at.spine.go(cs, k), U32.to_nat(U32.and(m, 31)))
  +rest = O.Arena.rest.go(cs, k)
  +tb2 = Kahn.walk(ar, tail, m, tb)
  Kahn.walk.chunks(ar, rest, U32.add(m, U32.sub(32, U32.and(m, 31))), tb2)
# THE RANGES FOLD -- ops.py:483 `UOp._ranges` and ops.py:497 `UOp.ranges`. This is

def folded(+ar: O.Arena) -> Folded:
  Folded{ar, UOp.fold(ar)}

def folded.from(+ar: O.Arena, +tb: Table, +m: U32) -> Folded:
  Folded{ar, UOp.fold.from(ar, tb, m)}

# THE RANGES FOLD -- ops.py:483 `UOp._ranges` and ops.py:497 `UOp.ranges`. This is the
type Rng is Data:
  Rng{i: U32, rs: List<&2, U32>, ok: Bool}

def Rng.i(r: Rng) -> U32:
  match r:
    case Rng{i, rs, ok}: i

def Rng.rs(r: Rng) -> List<&2, U32>:
  match r:
    case Rng{i, rs, ok}: rs

def Rng.ok(r: Rng) -> Bool:
  match r:
    case Rng{i, rs, ok}: ok

def set_union.pick(hit: Bool, +acc: List<&2, U32>, y: U32) -> List<&2, U32>:
  match hit:
    case True{} : acc
    case False{}: List.append(&2, U32, acc, [y])

def set_union.go(ys: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ys:
    case Nil{}: acc
    case +y <> t: set_union.go(t, set_union.pick(mem_u32(acc, y), acc, y))

def set_union(+xs: List<&2, U32>, ys: List<&2, U32>) -> List<&2, U32>:
  set_union.go(ys, xs)

def set_del(xs: List<&2, U32>, +ds: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case +x <> t: set_del(t, ds, Bool.pick(List<&2, U32>, mem_u32(ds, x), acc, List.append(&2, U32, acc, [x])))

type RTable is Data:
  RTable{cs: List<&2, List<&2, Rng>>, cur: List<&2, Rng>, ci: U32}

def RTable.cs(t: RTable) -> List<&2, List<&2, Rng>>:
  match t:
    case RTable{cs, cur, ci}: cs

def RTable.cur(t: RTable) -> List<&2, Rng>:
  match t:
    case RTable{cs, cur, ci}: cur

def RTable.ci(t: RTable) -> U32:
  match t:
    case RTable{cs, cur, ci}: ci

def RTable.put(t: RTable, r: Rng) -> RTable:
  match t:
    case RTable{cs, cur, ci}: RTable{cs, r <> cur, ci}

def RTable.roll.of(end: Bool, +tb: RTable) -> RTable:
  match end:
    case True{}:
      RTable{List.append(&2, List<&2, Rng>, RTable.cs(tb), [RTable.cur(tb)]), Nil{}, U32.add(RTable.ci(tb), 1)}
    case False{}: tb

def RTable.roll(tb: RTable, i: U32) -> RTable:
  RTable.roll.of(U32.is_zero(U32.and(U32.add(i, 1), 31)), tb)

def RTable.get.at(hit: Bool, r: Rng) -> Maybe<&2, Rng>:
  match hit:
    case True{}: Some{r}
    case False{}: None{}

def RTable.get.chunk.go(+i: U32, rs: List<&2, Rng>, acc: Maybe<&2, Rng>) -> Maybe<&2, Rng>:
  match rs:
    case Nil{}: acc
    case +r <> t:
      match acc:
        case Some{f}: acc
        case None{}: RTable.get.chunk.go(i, t, RTable.get.at(U32.is_eq(i, Rng.i(r)), r))

def RTable.get.chunk(i: U32, rs: List<&2, Rng>) -> Maybe<&2, Rng>:
  RTable.get.chunk.go(i, rs, None{})

def RTable.get.spine.go(cs: List<&2, List<&2, Rng>>, +i: U32, k: Nat) -> List<&2, Rng>:
  match cs k:
    case Nil{} _: Nil{}
    case c <> t 0n: c
    case _ <> t 1n+p: RTable.get.spine.go(t, i, p)

def RTable.get.spine(+i: U32, cs: List<&2, List<&2, Rng>>) -> List<&2, Rng>:
  RTable.get.spine.go(cs, i, U32.to_nat(U32.shrn(i, 5n)))

def RTable.get.of(hit: Bool, +i: U32, +tb: RTable) -> Maybe<&2, Rng>:
  match hit:
    case True{}: RTable.get.chunk(i, RTable.cur(tb))
    case False{}: RTable.get.chunk(i, RTable.get.spine(i, RTable.cs(tb)))

def RTable.get(+t: RTable, +i: U32) -> Rng:
  Maybe.default(&2, Rng,
    RTable.get.of(U32.is_eq(U32.shrn(i, 5n), RTable.ci(t)), i, t),
    Rng{i, Nil{}, False{}})

# `UOp.ranges` -- ops.py:497. The ONLY difference from `_ranges` is this prepend, and a
def rng_of.put(i: U32, pre: Bool, +r: Rng) -> Rng:
  Rng{i, Bool.pick(List<&2, U32>, pre, Rng.i(r) <> Rng.rs(r), Rng.rs(r)), Rng.ok(r)}

def rng_of(+ar: O.Arena, t: RTable, +i: U32) -> Rng:
  rng_of.put(i, is_range.of(O.Node.op(O.Arena.node(ar, i))), RTable.get(t, i))

def rng_union.put(+acc: Rng, +s: Rng) -> Rng:
  Rng{Rng.i(acc), Bool.pick(List<&2, U32>, Rng.ok(s), set_union(Rng.rs(acc), Rng.rs(s)), Rng.rs(acc)),
      Bool.and(Rng.ok(acc), Rng.ok(s))}

def rng_union.go(+ar: O.Arena, +t: RTable, ss: List<&2, U32>, +acc: Rng) -> Rng:
  match ss:
    case Nil{}: acc
    case s <> tl: rng_union.go(ar, t, tl, rng_union.put(acc, rng_of(ar, t, s)))

def rng_union(+ar: O.Arena, +t: RTable, ss: List<&2, U32>, i: U32) -> Rng:
  rng_union.go(ar, t, ss, Rng{i, Nil{}, True{}})

type Del is Data:
  Del{ds: List<&2, U32>, ok: Bool}

def Del.ds(d: Del) -> List<&2, U32>:
  match d:
    case Del{ds, ok}: ds

def Del.ok(d: Del) -> Bool:
  match d:
    case Del{ds, ok}: ok

def del_un(+a: Del, +b: Del) -> Del:
  Del{set_union(Del.ds(a), Del.ds(b)), Bool.and(Del.ok(a), Del.ok(b))}

def del_of.row(+r: Rng) -> Del:
  Del{Rng.rs(r), Rng.ok(r)}

def del_of.er(+ar: O.Arena, +t: RTable, +er: U32) -> Del:
  Bool.pick(Del, is_range.of(O.Node.op(O.Arena.node(ar, er))), Del{[er], True{}}, del_of.row(RTable.get(t, er)))

def rng_dels.go(+ar: O.Arena, +t: RTable, ers: List<&2, U32>, +acc: Del) -> Del:
  match ers:
    case Nil{}: acc
    case +er <> tl: rng_dels.go(ar, t, tl, del_un(acc, del_of.er(ar, t, er)))

def rng_dels.m(ar: O.Arena, t: RTable, m: Maybe<&2, List<&2, U32>>) -> Del:
  match m:
    case Some{ers}: rng_dels.go(ar, t, ers, Del{Nil{}, True{}})
    case None{}: Del{Nil{}, False{}}

def rng_dels(+ar: O.Arena, +t: RTable, m: Maybe<&2, List<&2, U32>>) -> Del:
  rng_dels.m(ar, t, m)

def rng_del.put(+acc: Rng, +d: Del) -> Rng:
  Rng{Rng.i(acc), set_del(Rng.rs(acc), Del.ds(d), Nil{}), Bool.and(Rng.ok(acc), Del.ok(d))}

def rng_of.got(+ar: O.Arena, +t: RTable, +i: U32, d: Del) -> Rng:
  rng_del.put(rng_union(ar, t, O.Node.src(O.Arena.node(ar, i)), i), d)

def rng_of.node(+ar: O.Arena, +main: Table, +t: RTable, +i: U32) -> Rng:
  rng_of.got(ar, t, i, rng_dels(ar, t, fold.ended(ar, main, i)))

def rng_sweep.go(+ar: O.Arena, +main: Table, ns: List<&2, O.Node>, +k: U32, +t: RTable) -> RTable:
  match ns:
    case Nil{}: t
    case _ <> tl: rng_sweep.go(ar, main, tl, U32.add(k, 1), RTable.roll(RTable.put(t, rng_of.node(ar, main, t, k)), k))

def rng_sweep(+ar: O.Arena, +main: Table) -> RTable:
  rng_sweep.go(ar, main, O.Arena.rev(ar), 0, RTable{Nil{}, Nil{}, 0})

type Ranged is Data:
  Ranged{ar: O.Arena, rt: RTable}

def Ranged.ar(x: Ranged) -> O.Arena:
  match x:
    case Ranged{ar, rt}: ar

def Ranged.rt(x: Ranged) -> RTable:
  match x:
    case Ranged{ar, rt}: rt

def Ranged.of(+ar: O.Arena, +tb: Table) -> Ranged:
  Ranged{ar, rng_sweep(ar, tb)}

def ranged(+ar: O.Arena) -> Ranged:
  Ranged.of(ar, UOp.fold(ar))

# THE `_min_max` WALK -- ops.py:1104's fold, and the last of the three pieces the foot of

type MBr is Data:
  MBr{i: U32, b: Maybe<&2, Bnd2>}

type BTable is Data:
  BTable{es: List<&2, MBr>}

def BTable.es(t: BTable) -> List<&2, MBr>:
  match t:
    case BTable{es}: es

def BTable.put(t: BTable, r: MBr) -> BTable:
  match t:
    case BTable{es}: BTable{List.append(&2, MBr, es, [r])}

def MBr.i(r: MBr) -> U32:
  match r:
    case MBr{i, b}: i

def MBr.b(r: MBr) -> Maybe<&2, Bnd2>:
  match r:
    case MBr{i, b}: b

def BTable.get.step(i: U32, +r: MBr, acc: MBr) -> MBr:
  Bool.pick(MBr, U32.is_eq(i, MBr.i(r)), r, acc)

def BTable.get.go(+i: U32, es: List<&2, MBr>, acc: MBr) -> MBr:
  match es:
    case Nil{}: acc
    case r <> t: BTable.get.go(i, t, BTable.get.step(i, r, acc))

def BTable.get(t: BTable, +i: U32) -> MBr:
  BTable.get.go(i, BTable.es(t), MBr{i, None{}})

def mm.gather.step(hit: Maybe<&2, Bnd2>, acc: Maybe<&2, List<&2, Bnd2>>) -> Maybe<&2, List<&2, Bnd2>>:
  Maybe.bind(&2, Bnd2, List<&2, Bnd2>, hit,
    b => Maybe.bind(&2, List<&2, Bnd2>, List<&2, Bnd2>, acc, xs => Some{List.append(&2, Bnd2, xs, [b])}))

def mm.gather.go(+t: BTable, ss: List<&2, U32>, acc: Maybe<&2, List<&2, Bnd2>>) -> Maybe<&2, List<&2, Bnd2>>:
  match ss:
    case Nil{}: acc
    case s <> tl: mm.gather.go(t, tl, mm.gather.step(MBr.b(BTable.get(t, s)), acc))

def mm.gather(+t: BTable, ss: List<&2, U32>) -> Maybe<&2, List<&2, Bnd2>>:
  mm.gather.go(t, ss, Some{Nil{}})

def mm.node.of(d: Maybe<&2, S.Dt>, +ar: O.Arena, +i: U32, ss: Maybe<&2, List<&2, Bnd2>>) -> MBr:
  match d ss:
    case Some{dt} Some{xs}: MBr{i, Some{mm.lift(O.Node.op(O.Arena.node(ar, i)), xs, O.Node.arg(O.Arena.node(ar, i)), dt)}}
    case _ _: MBr{i, None{}}

def mm.node(+ar: O.Arena, +main: Table, +t: BTable, +i: U32) -> MBr:
  mm.node.of(fold.dt(ar, main, i), ar, i, mm.gather(t, O.Node.src(O.Arena.node(ar, i))))

def mm.sweep.go(+ar: O.Arena, +main: Table, ns: List<&2, O.Node>, +k: U32, +t: BTable) -> BTable:
  match ns:
    case Nil{}: t
    case _ <> tl: mm.sweep.go(ar, main, tl, U32.add(k, 1), BTable.put(t, mm.node(ar, main, t, k)))

def mm.sweep(+ar: O.Arena, +main: Table) -> BTable:
  mm.sweep.go(ar, main, O.Arena.rev(ar), 0, BTable{Nil{}})

# `vmin` and `vmax` -- ops.py:1100 and ops.py:1102, the two halves by name. They are
# `overflows` -- ops.py:661: `self.vmin < dtype.min or dtype.max < self.vmax`.
def ovf.mag(k: U32) -> H.I64: H.i64_shl(H.i64_of_i32(1), U32.to_nat(k))

def ovf.min_b(signed: Bool, bits: U32) -> Bnd:
  match signed:
    case True{} : BndInt{True{}, ovf.mag(U32.sub(bits, 1))}
    case False{}: BndInt{False{}, H.i64_of_i32(0)}

def ovf.max_b(signed: Bool, bits: U32) -> Bnd:
  match signed:
    case True{} : BndInt{False{}, H.i64_sub(ovf.mag(U32.sub(bits, 1)), H.i64_of_i32(1))}
    case False{}: BndInt{False{}, H.i64_sub(ovf.mag(bits), H.i64_of_i32(1))}

def ovf.lt_min(signed: Bool, bits: U32, +v: Bnd) -> Bool:
  match signed:
    case True{} : bnd.lt(v, ovf.min_b(True{}, bits))
    case False{}: bnd.lt(v, ovf.min_b(False{}, bits))

def ovf.gt_max(signed: Bool, bits: U32, +v: Bnd) -> Bool:
  match signed:
    case True{} : bnd.lt(ovf.max_b(True{}, bits), v)
    case False{}: bnd.lt(ovf.max_b(False{}, bits), v)

def ovf.wide(n: Bool, +signed: Bool, +bits: U32, +vmin: Bnd, +vmax: Bnd) -> Bool:
  match n:
    case True{} : False{}
    case False{}: Bool.or(ovf.lt_min(signed, bits, vmin), ovf.gt_max(signed, bits, vmax))

def ovf.hi(+a: Bnd, hi: Maybe<&2, Bnd>, signed: Bool, +bits: U32, wide: Bool) -> Bool:
  match hi:
    case Some{+b}: ovf.wide(wide, signed, bits, a, b)
    case None{}  : True{}

def ovf.lo(lo: Maybe<&2, Bnd>, hi: Maybe<&2, Bnd>, signed: Bool, +bits: U32, wide: Bool) -> Bool:
  match lo:
    case Some{+a}: ovf.hi(a, hi, signed, bits, wide)
    case None{}  : True{}

def ovf.f(+ar: O.Arena, +bt: BTable, +i: U32, w: Bool, sgn: Maybe<&1, Bool>, +bits: U32) -> Bool:
  match w:
    case True{} : False{}
    case False{}: ovf.lo(Maybe.map(&2, Bnd2, Bnd, Bnd2.lo, MBr.b(BTable.get(bt, i))), Maybe.map(&2, Bnd2, Bnd, Bnd2.hi, MBr.b(BTable.get(bt, i))), Maybe.default(&1, Bool, sgn, False{}), bits, U32.is_gt(bits, 63))

def ovf.cls(ar: O.Arena, bt: BTable, i: U32, +cls: S.Cls, +bits: U32) -> Bool:
  match cls:
    case S.CFloat{}    : False{}
    case S.CWeakFloat{}: False{}
    case _             : ovf.f(ar, bt, i, False{}, S.Cls.sgn(cls), bits)

def UOp.overflows(ar: O.Arena, bt: BTable, i: U32, +dt: S.Dt) -> Bool:
  ovf.cls(ar, bt, i, S.Dt.cls(dt), S.Dt.bits(dt))

# `UOp.bool_slice` -- ops.py:284-287:
def UOp.bs_reach(fuel: Nat, +ar: O.Arena, todo: List<&2, U32>, +want: U32) -> Bool:
  match fuel todo:
    case 0n Nil{}: False{}
    case 1n+p Nil{}: False{}
    case 0n +h <> rest: False{}
    case 1n+p +h <> rest:
      Bool.or(U32.is_eq(h, want), UOp.bs_reach(p, ar, List.concat(&2, U32, [O.Node.src(O.Arena.node(ar, h)), rest]), want))

def UOp.bool_slice_has(fuel: Nat, +ar: O.Arena, +bt: BTable, root: U32, +want: U32) -> Bool:
  Bool.and(dt_is(folded(ar), want, S.boolean()), UOp.bs_reach(fuel, ar, [root], want))

type MMed is Data:
  MMed{ar: O.Arena, bt: BTable}

def MMed.ar(x: MMed) -> O.Arena:
  match x:
    case MMed{ar, bt}: ar

def MMed.bt(x: MMed) -> BTable:
  match x:
    case MMed{ar, bt}: bt

def MMed.of(+ar: O.Arena, +tb: Table) -> MMed:
  MMed{ar, mm.sweep(ar, tb)}

def min_maxed(+ar: O.Arena) -> MMed:
  MMed.of(ar, UOp.fold(ar))

# dtype off `src[0].dtype` (ops.py:130) and NEVER off the arg -- `arg=dtypes.i32` and
def ids_str.go(xs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t: ids_str.go(t, List.append(&2, String, acc, [U32.show(x)]))

def ids_str(xs: List<&2, U32>) -> String:
  String.concat(["(", String.join(ids_str.go(xs, Nil{}), ","), ")"])

def rng_lab.go(+ar: O.Arena, rs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match rs:
    case Nil{}: acc
    case x <> t: rng_lab.go(ar, t, List.append(&2, String, acc, [String.concat(["R", ids_str(Maybe.default(&2, List<&2, U32>, UOp.axis_id(ar, x), Nil{}))])]))

# THE MOVEMENT FIXTURES AND ROWS: `dt_shape`'s arms for ops.py:414-431's five
# (`shape_to_shape_arg` returns `src[0]` for a 1-tuple, ops.py:110), which is what
# shape arm reads `ps` (through the NOOP, ops.py:441's `return self.src[0]._shape`)
# ops.py:408's `all(x >= 0)` is DECIDABLE while `sym_dim` is not, so it refuses.
# `UOp.variable(name, lo, hi)` -- ops.py:1015-1018 -- is `ParamArg(slot, weakint,
def g_mv_var(ar: O.Arena, lo: H.I64, hi: H.I64, nm: String) -> O.Found:
  O.UOp.new(ar, O.OpsPARAM{}, Nil{},
    O.AParam{O.ParamArg{0, S.weakint(), Some{O.PyRange{lo, hi}}, Some{nm},
      S.Aalu{}, None{}, False{}, None{}, None{}, False{}, None{}, None{}}}, O.TNone{})

# off CPython's own default, not typed.
# ops.py:410's `resolve(..., False)` DEFAULT and so no raise.
# symbolic.py:269 fires and `ssimplify` hands back the INT 3: the shape is `(3,1)`
# `src[0]` ITSELF (ops.py:108), so `as_shape` takes its THIRD arm,
# `bool(sx.vmin) if sx.vmin == sx.vmax else False` (ops.py:66), so it is DECIDABLE --
# `shape_to_shape_arg` of a ONE-element tuple, which returns `src[0]` (ops.py:110) --
# PAD whose marg is LONGER than ps -- `len(ps) != len(self.marg)`, ops.py:421's first
# HAS TWO SRCS -- UPSTREAM's `_mop` (`ops.py:784,790-791`) BUILDS IT AS
# PERMUTE with a REPEATED index -- `sorted((0, 0)) != list(range(2))`, ops.py:417.
def sig_srcops.go(+ar: O.Arena, +ss: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}: acc
    case s <> t: sig_srcops.go(ar, t, List.append(&2, String, acc, [O.Ops.name(O.Node.op(O.Arena.node(ar, s)))]))

def sig_srcops(+ar: O.Arena, +ss: List<&2, U32>) -> List<&2, String>:
  sig_srcops.go(ar, ss, Nil{})

def sig_count(+ar: O.Arena, +u: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.UOp.toposort(O.Arena.budget(ar), ar, u)))

def sig4(+ar: O.Arena, +u: U32) -> String:
  String.concat(["n=", U32.show(sig_count(ar, u)),
                  " op=", O.Ops.name(O.Node.op(O.Arena.node(ar, u))),
                  " nsrc=", U32.show(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))),
                  " srcops=", String.join(sig_srcops(ar, O.Node.src(O.Arena.node(ar, u))), "|")])

def mw_pa(dt: S.Dt, vmm: Maybe<&2, O.PyRange>) -> O.ParamArg:
  O.ParamArg{0, dt, vmm, None{}, S.AGlobal{}, None{},
    False{}, None{}, None{}, False{}, None{}, None{}}

# A STACK OF THREE DIFFERENT VALUES, so `min`/`max` over the srcs cannot be answered by
# FALSE now: `sym_dim` answers symbolic dims, so the index is the node the dim IS,
def dim_str.name.go(n: Maybe<&2, String>) -> String:
  match n:
    case Some{s}: s
    case None{}  : "?"

def dim_str.name(a: O.Arg) -> String:
  match a:
    case O.AParam{pa}: dim_str.name.go(O.ParamArg.name(pa))
    case O.AStr{s}   : s
    case _            : "?"

def dim_str(+ar: O.Arena, d: O.Sint) -> String:
  match d:
    case O.SU{+u}: String.concat(["U(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ":", dim_str.name(O.Node.arg(O.Arena.node(ar, u))), ")"])
    case O.SI{i}: U32.show(H.lo32(i))

def dims_str.go(+ar: O.Arena, ds: List<&2, O.Sint>, acc: List<&2, String>) -> List<&2, String>:
  match ds:
    case Nil{}: acc
    case d <> t: dims_str.go(ar, t, List.append(&2, String, acc, [dim_str(ar, d)]))

def dims_str(+ar: O.Arena, ds: List<&2, O.Sint>) -> String:
  String.concat(["(", String.join(dims_str.go(ar, ds, Nil{}), ","), ")"])

# interval `[0,-1]` is EMPTY, which `sym_dim` refuses because ops.py:408's
def shape_str.go(+ar: O.Arena, m: Maybe<&2, List<&2, O.Sint>>) -> String:
  match m:
    case Some{ds}: dims_str(ar, ds)
    case None{}  : "RAISE"

def shape_str(+ar: O.Arena, m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> String:
  match m:
    case Some{g}: shape_str.go(ar, g)
    case None{}  : "ABSENT"

def dt_nm(d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}: nm

def dt_str(m: Maybe<&2, S.Dt>) -> String:
  match m:
    case Some{d}: dt_nm(d)
    case None{}  : "ABSENT"

# answers are DIFFERENT somewhere. A port that answered `base` three times
# the one line that covers many: `simplify` (ops.py:495) is `graph_rewrite(self, symbolic)`,

def Kahn.settled(ar: O.Arena, tb: Table) -> Bool:
  Nat.is_eq(Table.len(tb), U32.to_nat(O.Arena.next(ar)))

def UOp.dtype(ar: O.Arena, tb: Table, i: U32) -> Maybe<&2, S.Dt>:
  fold.dt(ar, tb, i)

# `UOp.variables` -- ops.py:1037, THE NAME `codegen/__init__.bend`'s
