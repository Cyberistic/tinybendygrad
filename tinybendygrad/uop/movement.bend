
import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./ops.bend as O
import ./fold.bend as F

type Hop is Data:
  Hop{ar: O.Arena, at: U32}

def hop_ar(h: Hop) -> O.Arena:
  match h:
    case Hop{ar, at}: ar

def hop_ix(h: Hop) -> U32:
  match h:
    case Hop{ar, at}: at

def mp_hit(+f: O.Found) -> Hop:
  Hop{O.Found.ar(f), O.Found.i(f)}

def hop_first.of(b: Bool, +hold: U32, r: U32) -> U32:
  match b:
    case True{}: r
    case False{}: hold

def hop_first(+hold: U32, r: U32) -> U32:
  hop_first.of(U32.is_zero(hold), hold, r)

def hop_next(h: Hop, r: Hop) -> Hop:
  match h r:
    case Hop{ha, hn} Hop{ra, rn}: Hop{ra, hop_first(hn, rn)}

# `ret is not uop` -- ops.py:1611. The arena KEEPS whatever the rule built and only the
def hop_self.of(drop: Bool, +r: Hop) -> Hop:
  match drop:
    case True{}: Hop{hop_ar(r), 0}
    case False{}: r

def hop_self(+r: Hop, self: U32) -> Hop:
  hop_self.of(Bool.or(U32.is_eq(hop_ix(r), self), U32.is_zero(hop_ix(r))), r)

# `x.shape` -- ops.py:456, which is `_shape` unless `_shape` is None, in which case it
def shp_of(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case Some{s}: s
    case None{}: None{}

# `x.shape == y.shape` -- `movement.py:12`'s second conjunct and `movement.py:19`'s
def shp_same.go(a: Maybe<&2, List<&2, O.Sint>>, b: Maybe<&2, List<&2, O.Sint>>) -> Bool:
  match a b:
    case Some{x} Some{y}: F.eq_sints(x, y)
    case _ _: False{}

def shp_same(+tb: F.Table, +ar: O.Arena, j: U32, k: U32) -> Bool:
  shp_same.go(shp_of(F.fold.shape(ar, tb, j)), shp_of(F.fold.shape(ar, tb, k)))

# `all(x.shape == () for x in xs)` -- `movement.py:25`. `()` is the empty shape
def shp_one.go(m: Maybe<&2, List<&2, O.Sint>>) -> Bool:
  match m:
    case Some{Nil{}}: True{}
    case _: False{}

def shp_one(+tb: F.Table, ar: O.Arena, i: U32) -> Bool:
  shp_one.go(shp_of(F.fold.shape(ar, tb, i)))

def shp_each.go(xs: List<&2, U32>, rest: List<&2, U32>, +tb: F.Table, +ar: O.Arena) -> Bool:
  match xs rest:
    case Nil{} _       : True{}
    case x <> _ Nil{}  : False{}
    case x <> t y <> u : Bool.and(shp_each.go(t, u, tb, ar), shp_one(tb, ar, x))

def shp_each(+tb: F.Table, ar: O.Arena, +xs: List<&2, U32>) -> Bool:
  shp_each.go(xs, xs, tb, ar)

# `len(idx1_arg.shape) == len(idx2.src[1:])` -- `movement.py:28`. Python's `len` of
def shp_n(m: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&1, Nat>:
  match m:
    case Some{ds}: Some{List.length(&2, O.Sint, ds)}
    case None{}: None{}

def shp_n_is.go(m: Maybe<&1, Nat>, n: Nat) -> Bool:
  match m:
    case Some{k}: Nat.is_eq(k, n)
    case None{}: False{}

def shp_n_is(+tb: F.Table, ar: O.Arena, i: U32, n: Nat) -> Bool:
  shp_n_is.go(shp_n(shp_of(F.fold.shape(ar, tb, i))), n)

def arg_tuple(a: O.Arg) -> Maybe<&2, List<&2, U32>>:
  match a:
    case O.ATuple{ys}: Some{ys}
    case _: None{}

# The value of a CONST as an `I64` -- `.val` reads `self.arg` (tinygrad/uop/ops.py:261). `CBool` is
def const_i64(a: O.Arg) -> Maybe<&2, H.I64>:
  match a:
    case O.APy{O.CInt{i}}   : Some{i}
    case O.APy{O.CBool{True{}}}: Some{H.i64_of_i32(1)}
    case O.APy{O.CBool{False{}}}: Some{H.i64_of_i32(0)}
    case _: None{}

def i64_u32.of(b: Bool, lo: U32) -> U32:
  match b:
    case True{}: lo
    case False{}: 0

def i64_u32(+x: H.I64) -> U32:
  i64_u32.of(U32.is_zero(H.hi32(x)), H.lo32(x))

# `UOp.index` -- `return self.src[new_srcs[0].val]` -- tinygrad/uop/ops.py:561 -- whose
def mp_py_index.tail(sumneg: Bool, +v: H.I64, +n: H.I64) -> Maybe<&1, U32>:
  match sumneg:
    case True{}: None{}
    case False{}: Some{H.lo32(H.i64_add(n, v))}

def mp_py_index.head(cmp: Cmp, +v: H.I64, +n: H.I64) -> Maybe<&1, U32>:
  match cmp:
    case LT{}: Some{H.lo32(v)}
    case _: None{}

def mp_py_index.of(neg: Bool, +v: H.I64, +n: H.I64) -> Maybe<&1, U32>:
  match neg:
    case True{}:
      mp_py_index.tail(H.i64_is_neg(H.i64_add(n, v)), v, n)
    case False{}:
      mp_py_index.head(H.i64_cmp(v, n), v, n)

def mp_py_index(v: H.I64, n: Nat) -> Maybe<&1, U32>:
  +i = v
  mp_py_index.of(H.i64_is_neg(i), i, H.i64_of_i32(U32.from_nat(n)))

# `x.arg[n]` -- the permutation composition of `movement.py:14`.
def const_is(m: Maybe<&2, H.I64>, n: Nat) -> Bool:
  match m:
    case Some{v}: Cmp.is_eq(H.i64_cmp(v, H.i64_of_i32(U32.from_nat(n))))
    case None{}: False{}

# `UOp.index` -- ops.py:559. Three of these nine rules call it and it belongs in ops.bend
def mp_index.pick(sel: Maybe<&1, U32>, ar: O.Arena, self: U32) -> U32:
  match sel:
    case Some{v}: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(v)), 0)
    case None{}  : 0

def mp_index.of(sel: Maybe<&1, U32>, one: Bool, stack: Bool, +ar: O.Arena, self: U32, extra: List<&2, U32>) -> Hop:
  match one stack:
    case True{} True{}: Hop{ar, mp_index.pick(sel, ar, self)}
    case _ _: mp_hit(O.UOp.new(ar, O.OpsINDEX{}, List.append(&2, U32, [self], extra), O.ANone{}, O.TNone{}))

def mp_const_val.of(m: Maybe<&2, H.I64>) -> H.I64:
  match m:
    case Some{v}: v
    case None{}: H.i64_of_i32(0)

def mp_const_val(ar: O.Arena, i: U32) -> H.I64:
  mp_const_val.of(const_i64(O.Node.arg(O.Arena.node(ar, i))))

# which is the `None` here. `self` is the STACK, because `tinygrad/uop/ops.py:561` indexes
def mp_stack_val.pos(k: Maybe<&1, U32>) -> Maybe<&1, U32>:
  match k:
    case Some{v}: Some{v}
    case None{}  : None{}

def mp_stack_val.of(e: Maybe<&1, H.I64>, +ar: O.Arena, self: U32) -> Maybe<&1, U32>:
  match e:
    case Some{v}: mp_stack_val.pos(mp_py_index(v, List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))))
    case None{}  : None{}

def mp_stack_val.head(extra: List<&2, U32>, +ar: O.Arena, self: U32) -> Maybe<&1, U32>:
  match extra:
    case e <> Nil{}: mp_stack_val.of(Some{mp_const_val(ar, e)}, ar, self)
    case _: None{}

def mp_stack_val(+ar: O.Arena, self: U32, extra: List<&2, U32>) -> Maybe<&1, U32>:
  mp_stack_val.head(extra, ar, self)

def mp_index(+ar: O.Arena, +self: U32, +extra: List<&2, U32>) -> Hop:
  mp_index.of(mp_stack_val(ar, self, extra), Nat.is_eq(List.length(&2, U32, extra), 1n), O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsSTACK{}), ar, self, extra)

# CAST of one (ops.py:259-262).
# `UOp.replace` -- ops.py:252. `new_args = (kwargs.pop("op", self.op), kwargs.pop("src",
def mp_replace(op: O.Op, arg: O.Arg, +ar: O.Arena, +self: U32, src: List<&2, U32>) -> Hop:
  mp_hit(O.UOp.new(ar, op, src, arg, O.Node.tag(O.Arena.node(ar, self))))

# `as_shape` -- ops.py:807 -- and `marg` -- ops.py:813, SHRINK's arm.
def as_shape.one.of(v: Maybe<&2, H.I64>) -> Maybe<&1, List<&2, H.I64>>:
  match v:
    case Some{c}: Some{[c]}
    case None{}  : None{}

def as_shape.one(+ar: O.Arena, +i: U32) -> Maybe<&1, List<&2, H.I64>>:
  as_shape.one.of(const_i64(O.Node.arg(O.Arena.node(ar, i))))

# `shape_to_shape_arg` (ops.py:104) raises unless every element is an int.
def as_shape.allc.go(ss: List<&2, U32>, +ar: O.Arena) -> Bool:
  match ss:
    case Nil{}  : True{}
    case x <> t : Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, x)), O.OpsCONST{}), as_shape.allc.go(t, ar))

def as_shape.vals.go(ss: List<&2, U32>, +ar: O.Arena, acc: List<&2, H.I64>) -> List<&2, H.I64>:
  match ss:
    case Nil{}  : acc
    case x <> t : as_shape.vals.go(t, ar, List.append(&2, H.I64, acc, [mp_const_val(ar, x)]))

def as_shape.stack.of(ok: Bool, ss: List<&2, H.I64>) -> Maybe<&1, List<&2, H.I64>>:
  match ok:
    case True{} : Some{ss}
    case False{}: None{}

def as_shape.stack(+ar: O.Arena, +i: U32) -> Maybe<&1, List<&2, H.I64>>:
  as_shape.stack.of(as_shape.allc.go(O.Node.src(O.Arena.node(ar, i)), ar), as_shape.vals.go(O.Node.src(O.Arena.node(ar, i)), ar, Nil{}))

def as_shape.of_op(c: Bool, s: Bool, +ar: O.Arena, +i: U32) -> Maybe<&1, List<&2, H.I64>>:
  match c s:
    case True{} False{} : as_shape.one(ar, i)
    case False{} True{} : as_shape.stack(ar, i)
    case _ _             : None{}

def as_shape(+ar: O.Arena, +i: U32) -> Maybe<&1, List<&2, H.I64>>:
  as_shape.of_op(O.eq_op(O.Node.op(O.Arena.node(ar, i)), O.OpsCONST{}), O.eq_op(O.Node.op(O.Arena.node(ar, i)), O.OpsSTACK{}), ar, i)

type Marg is Data:
  Marg{o: H.I64, n: H.I64}

def Marg.o(x: Marg) -> H.I64:
  match x:
    case Marg{o, n}: o

def Marg.n(x: Marg) -> H.I64:
  match x:
    case Marg{o, n}: n

# `(o + p, n)` -- the whole of `movement.py:8`'s generator. `n` is `s.marg`'s, so the SIZE
def marg.step(x: Marg, y: Marg, acc: List<&2, Marg>) -> List<&2, Marg>:
  match x y:
    case Marg{xo, xn} Marg{yo, yn}: List.append(&2, Marg, acc, [Marg{H.i64_add(xo, yo), yn}])

def marg.go(ys: List<&2, Marg>, xs: List<&2, Marg>, acc: List<&2, Marg>) -> List<&2, Marg>:
  match ys xs:
    case Nil{} _        : acc
    case _ <> _ Nil{}   : acc
    case y <> yt x <> xt: marg.go(yt, xt, marg.step(x, y, acc))

def marg(ys: List<&2, Marg>, xs: List<&2, Marg>) -> List<&2, Marg>:
  marg.go(ys, xs, Nil{})

def marg_zip.go(ys: List<&2, H.I64>, xs: List<&2, H.I64>, acc: List<&2, Marg>) -> List<&2, Marg>:
  match ys xs:
    case Nil{} _        : acc
    case _ <> _ Nil{}   : acc
    case y <> yt x <> xt: marg_zip.go(yt, xt, List.append(&2, Marg, acc, [Marg{x, y}]))

def marg_zip(ys: List<&2, H.I64>, xs: List<&2, H.I64>) -> List<&2, Marg>:
  marg_zip.go(ys, xs, Nil{})

# `UPat.f` (ops.py:1504) is `UPat(op, src=(self,))`, so in
def marg_add.of(ox: Maybe<&1, List<&2, H.I64>>, nx: Maybe<&1, List<&2, H.I64>>,
                os: Maybe<&1, List<&2, H.I64>>, ns: Maybe<&1, List<&2, H.I64>>) -> Maybe<&1, List<&2, Marg>>:
  match ox nx os ns:
    case Some{a} Some{b} Some{c} Some{d}: Some{marg(marg_zip(b, a), marg_zip(d, c))}
    case _ _ _ _                         : None{}

def marg_add(+ar: O.Arena, +x: U32, +s: U32) -> Maybe<&1, List<&2, Marg>>:
  marg_add.of(as_shape(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(1)), 0)), as_shape(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(2)), 0)),
              as_shape(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(1)), 0)), as_shape(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(2)), 0)))

# merge adjacent SHRINKs (movement.py:7-8)
def mp_0.shrink(+ar: O.Arena, +self: U32, +m: Marg) -> Hop:
  +o = O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{Marg.o(m)}}, O.TNone{})
  +s = O.UOp.new(O.Found.ar(o), O.OpsCONST{}, Nil{}, O.APy{O.CInt{Marg.n(m)}}, O.TNone{})
  mp_hit(O.UOp.new(O.Found.ar(s), O.OpsSHRINK{}, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), O.Found.i(o), O.Found.i(s)], O.ANone{}, O.TNone{}))

# buildable exactly when `UOp.sink(*usrcs).simplify()` is ops.py:515's EARLY
def mp_0.of(pat: Bool, m: Maybe<&1, List<&2, Marg>>, +ar: O.Arena, +self: U32) -> Hop:
  match pat m:
    case True{} Some{m <> Nil{}}   : mp_0.shrink(ar, self, m)
    case _ _                        : Hop{ar, 0}

def mp_0(+tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  mp_0.of(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsSHRINK{}), marg_add(ar, self, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)), ar, self)

# merge adjacent RESHAPEs (movement.py:10)
def mp_1.of(pat: Bool, +ar: O.Arena, +self: U32) -> Hop:
  match pat:
    case True{}: mp_replace(O.OpsRESHAPE{}, O.Node.arg(O.Arena.node(ar, self)), ar, self, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0)])
    case False{}: Hop{ar, 0}

def mp_1(+tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  mp_1.of(Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 2), O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsRESHAPE{})), ar, self)

# remove noop RESHAPEs (movement.py:12)
def mp_2.of(pat: Bool, ok: Bool, +tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  match pat ok:
    case True{} True{}: Hop{ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)}
    case _ _           : Hop{ar, 0}

def mp_2(+tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  mp_2.of(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 2), shp_same(tb, ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), self), tb, ar, self)

# merge PERMUTEs (movement.py:14)
def mp_perm.go(todo: List<&2, U32>, +p2: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match todo:
    case Nil{}  : acc
    case i <> t : mp_perm.go(t, p2, List.append(&2, U32, acc, [Maybe.default(&2, U32, List.get(&2, U32, p2, U32.to_nat(i)), 0)]))

def mp_perm(p2: List<&2, U32>, xa: List<&2, U32>) -> List<&2, U32>:
  mp_perm.go(xa, p2, Nil{})

def mp_perm_srcs(ar: O.Arena, perm2: List<&2, U32>, x2: U32) -> List<&2, U32>:
  [x2, O.shape_arg(ar, perm2)]

def mp_3.of(pat: Bool, xa: Maybe<&2, List<&2, U32>>, x2a: Maybe<&2, List<&2, U32>>,
            +ar: O.Arena, +self: U32) -> Hop:
  match pat xa x2a:
    case True{} Some{perm} Some{p2}:
      +x2 = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)
      +perm2 = mp_perm(p2, perm)
      mp_replace(O.OpsPERMUTE{}, O.ANone{}, ar, x2, mp_perm_srcs(ar, perm2, x2))
    case _ _ _ : Hop{ar, 0}

def mp_3(+tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  mp_3.of(Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 1), O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsPERMUTE{})),
          arg_tuple(O.Node.arg(O.Arena.node(ar, self))), arg_tuple(O.Node.arg(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))), ar, self)

# remove noop PERMUTEs -- WAS movement.py:16-17, REMOVED UPSTREAM in 9fa22cc4f
def mp_4.of(ok: Bool, +ar: O.Arena, +self: U32) -> Hop:
  match ok:
    case True{} : Hop{ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)}
    case False{}: Hop{ar, 0}

def mp_ident.at(todo: Maybe<&2, List<&2, U32>>, k: Nat, ok: Bool) -> Bool:
  match todo ok:
    case _ False{}        : False{}
    case None{} True{}    : False{}
    case Some{Nil{}} True{}: True{}
    case Some{i <> t} True{}:
      +kk = k
      mp_ident.at(Some{t}, 1n+kk, U32.is_eq(i, U32.from_nat(kk)))

def mp_4(+tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  mp_4.of(mp_ident.at(arg_tuple(O.Node.arg(O.Arena.node(ar, self))), 0n, True{}), ar, self)

# STACK on INDEX CONST (movement.py:18-19)
def mp_5.of(pat: Bool, ok: Bool, elems: Bool, +tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  match pat ok elems:
    case True{} True{} True{}: Hop{ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(0)), 0)}
    case _ _ _                : Hop{ar, 0}

def mp_5.one(+ar: O.Arena, +x: U32, k: Nat) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, x)), O.OpsINDEX{}),
           Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, x)))), 2), const_is(const_i64(O.Node.arg(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(1)), 0)))), k)))

def mp_5.each.at(ss: List<&2, U32>, +ar: O.Arena, +k: Nat, ok: Bool) -> Bool:
  match ss ok:
    case _ False{}        : False{}
    case Nil{} True{}     : True{}
    case x <> t True{}    : mp_5.each.at(t, ar, 1n+k, mp_5.one(ar, x, k))

def mp_5.each(ss: List<&2, U32>, ar: O.Arena, k: Nat) -> Bool:
  mp_5.each.at(ss, ar, k, True{})

def mp_5(+tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  mp_5.of(U32.is_ge(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 1), shp_same(tb, ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(0)), 0), self),
          mp_5.each(O.Node.src(O.Arena.node(ar, self)), ar, 0n), tb, ar, self)

# const INDEX into STACK is src (movement.py:21-22)
def mp_stack_src.of(k: Maybe<&1, U32>, ar: O.Arena, stk: U32) -> Maybe<&1, U32>:
  match k:
    case Some{v}: Some{Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, stk)), U32.to_nat(v)), 0)}
    case None{}  : None{}

def mp_stack_src(+ar: O.Arena, self: U32) -> Maybe<&1, U32>:
  +s = self
  +stk = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(0)), 0)
  mp_stack_src.of(mp_py_index(mp_const_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(1)), 0)), List.length(&2, U32, O.Node.src(O.Arena.node(ar, stk)))),
                  ar, stk)

def mp_6.of(pat: Bool, two: Bool, src: Maybe<&1, U32>, +ar: O.Arena, +self: U32) -> Hop:
  match pat two src:
    case True{} True{} Some{k} : Hop{ar, k}
    case True{} False{} Some{k}: mp_index(ar, k, O.Arena.src_from(ar, self, 2))
    case _ _ _                 : Hop{ar, 0}

def mp_6(+tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  mp_6.of(Bool.and(U32.is_ge(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 2),
                   Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsSTACK{}),
                            O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))), O.OpsCONST{}))),
          U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 2), mp_stack_src(ar, self), ar, self)

# INDEX on INDEX is INDEX (movement.py:24-25)
def mp_7.of(pat: Bool, outer: Bool, inner: Bool, +tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  match pat outer inner:
    case True{} True{} True{}: mp_index(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(0)), 0),
                                         List.append(&2, U32, O.Arena.src_from(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), 1), O.Arena.src_from(ar, self, 1)))
    case _ _ _                : Hop{ar, 0}

def mp_7(+tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  mp_7.of(Bool.and(U32.is_ge(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 1), O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsINDEX{})),
          shp_each(tb, ar, O.Arena.src_from(ar, self, 1)),
          shp_each(tb, ar, O.Arena.src_from(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), 1)), tb, ar, self)

# INDEX ON SHAPED INDEX IS STILL SPECIALIZED. movement.py:25 -- upstream marks
def mp_8.node(+ar: O.Arena, +self: U32) -> Hop:
  +inner = mp_index(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(1)), 0), O.Arena.src_from(ar, self, 1))
  mp_hit(O.UOp.new(hop_ar(inner), O.OpsINDEX{}, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(0)), 0), hop_ix(inner)], O.ANone{}, O.TNone{}))

def mp_8.of(pat: Bool, ok: Bool, +tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  match pat ok:
    case True{} True{}: mp_8.node(ar, self)
    case _ _           : Hop{ar, 0}

def mp_8(+tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  mp_8.of(Bool.and(U32.is_ge(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 1),
                   Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsINDEX{}),
                            U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))))), 2))),
          shp_n_is(tb, ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(1)), 0), List.length(&2, U32, O.Arena.src_from(ar, self, 1))),
          tb, ar, self)

# `early_reject` -- ops.py:1609 with the set from ops.py:1477, a NECESSARY CONDITION:
def mp_early.go(+have: List<&2, O.Op>, rej: List<&2, O.Op>) -> Bool:
  match rej:
    case Nil{}: True{}
    case o <> t: Bool.and(O.op_in(have, o), mp_early.go(have, t))

def mp_early(ar: O.Arena, self: U32, rej: List<&2, O.Op>) -> Bool:
  mp_early.go(O.pm_ler(ar, self), rej)

def mp_dispatch(tag: U32, +tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  match tag:
    case 0: mp_0(tb, ar, self)
    case 1: mp_1(tb, ar, self)
    case 2: mp_2(tb, ar, self)
    case 3: mp_3(tb, ar, self)
    case 4: mp_4(tb, ar, self)
    case 5: mp_5(tb, ar, self)
    case 6: mp_6(tb, ar, self)
    case 7: mp_7(tb, ar, self)
    case 8: mp_8(tb, ar, self)
    case _: Hop{ar, 0}

def mp_try.go(ok: Bool, tag: U32, +tb: F.Table, +ar: O.Arena, +self: U32) -> Hop:
  match ok:
    case True{} : hop_self(mp_dispatch(tag, tb, ar, self), self)
    case False{}: Hop{ar, 0}

def mp_try(+tb: F.Table, +ar: O.Arena, +self: U32, +ler: List<&2, O.Op>, +e: O.PMEntry) -> Hop:
  mp_try.go(Bool.and(O.op_in(O.PMEntry.ops(e), O.Node.op(O.Arena.node(ar, self))), mp_early(ar, self, O.PMEntry.rej(e))),
           O.PMEntry.tag(e), tb, ar, self)

def mp_scan(rs: List<&2, O.PMEntry>, +tb: F.Table, +ler: List<&2, O.Op>, +self: U32, +h: Hop) -> Hop:
  match rs:
    case Nil{}: h
    case e <> t: mp_scan(t, tb, ler, self, hop_next(h, mp_try(tb, hop_ar(h), self, ler, e)))

# THE TABLE: `movement.py:5-29`, nine entries in Python's order. `tag` names the def, `ops`
def mop_table() -> List<&2, O.PMEntry>:
  [O.PMEntry{0, [O.OpsSHRINK{}],  [O.OpsSHRINK{}]},   # movement.py:7   x.f(SHRINK, s)
   O.PMEntry{1, [O.OpsRESHAPE{}], [O.OpsRESHAPE{}]},  # movement.py:10  x(RESHAPE(x2), _)
   O.PMEntry{2, [O.OpsRESHAPE{}], Nil{}},              # movement.py:12  x(x2, _)   first src a bare UPat()
   O.PMEntry{3, [O.OpsPERMUTE{}], [O.OpsPERMUTE{}]},  # movement.py:14  x(PERMUTE(x2))
   O.PMEntry{4, [O.OpsPERMUTE{}], Nil{}},              # was movement.py:16-17, REMOVED UPSTREAM in 9fa22cc4f  x  no srcs
   O.PMEntry{5, [O.OpsSTACK{}],   [O.OpsINDEX{}]},    # movement.py:18  x(INDEX(src, CONST))
   O.PMEntry{6, [O.OpsINDEX{}],   [O.OpsSTACK{}, O.OpsCONST{}]},  # movement.py:21 cvar carries CONST
   O.PMEntry{7, [O.OpsINDEX{}],   [O.OpsINDEX{}]},    # movement.py:24  x(INDEX(idx1))
   O.PMEntry{8, [O.OpsINDEX{}],   [O.OpsINDEX{}]}]    # movement.py:27  x(INDEX(buf, idx1_arg))

# `mop_cleanup.rewrite` -- ops.py:1611. The `tb` is the fold of the arena as it stands on
def mop_cleanup(+fx: F.Folded, +self: U32) -> Hop:
  mp_scan(mop_table(), F.Folded.t(fx), O.pm_ler(F.Folded.ar(fx), self), self, Hop{F.Folded.ar(fx), 0})
# WRONG rather than merely restate this file. `mop-truth.py` is the earlier, partial
