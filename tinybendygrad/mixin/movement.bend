# over `UOp` (ops.py:228 symbol=UOp), and the two halves are not the same.
import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../tensor.bend as T
import ./bcast.bend as BC
import ./op.bend as MO

def mx_cat(a: List<&2, U32>, b: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, a, b)

# `smax(1, x)` (ops.py:74) -- `max` of a literal 1 and a dim. `U32.max` exists.
def mx_smax1(x: U32) -> U32: U32.max(1, x)

def mx_ceildiv_s(neg: Bool, num: U32, amt: U32) -> U32:
  match neg:
    case True{}: U32.sub(0, U32.div(U32.sub(0, num), amt))
    case _: H.ceildiv_u32(num, amt)

# disagree is the case movement.py:601 asserts against, and this file returns the
def mx_zip2.go(a: List<&2, U32>, b: List<&2, U32>, acc: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match a b:
    case Nil{} Nil{}: acc
    case x <> t y <> u: mx_zip2.go(t, u, List.append(&2, List<&2, U32>, acc, [[x, y]]))
    case Nil{} _ <> _: Nil{}
    case _ <> _ Nil{}: Nil{}

def mx_zip2(a: List<&2, U32>, b: List<&2, U32>) -> List<&2, List<&2, U32>>:
  mx_zip2.go(a, b, Nil{})

# `zip(a, b, c)` as TRIPLES, for `flatten((k, o, s) for ...)` (movement.py:613).
def mx_zip3.go(a: List<&2, U32>, b: List<&2, U32>, c: List<&2, U32>, acc: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match a b c:
    case Nil{} Nil{} Nil{}: acc
    case x <> t y <> u z <> v: mx_zip3.go(t, u, v, List.append(&2, List<&2, U32>, acc, [[x, y, z]]))
    case Nil{} _ _ : Nil{}
    case _ Nil{} _ : Nil{}
    case _ _ Nil{} : Nil{}

def mx_zip3(a: List<&2, U32>, b: List<&2, U32>, c: List<&2, U32>) -> List<&2, List<&2, U32>>:
  mx_zip3.go(a, b, c, Nil{})

# `s` the stride, `d` the dilation (movement.py:606), and the difference CAN be
def mx_ofd(o: U32, s: U32, d: U32) -> U32: U32.sub(U32.mul(o, s), d)

def mx_isneg_ofd(o: U32, s: U32, d: U32) -> Bool: U32.is_lt(U32.mul(o, s), d)

# `k * (i * f + d)` -- the dilation-extended window (movement.py:608 and :610,
def mx_kid(k: U32, i: U32, f: U32, d: U32) -> U32:
  U32.mul(k, U32.add(U32.mul(i, f), d))

def mx_vec4s.go(a: List<&2, U32>, b: List<&2, U32>, c: List<&2, U32>, d: List<&2, U32>, n: List<&2, Bool>, acc: List<&2, U32>) -> List<&2, U32>:
  match a b c d n:
    case Nil{} Nil{} Nil{} Nil{} Nil{}: acc
    case w <> t x <> u y <> v z <> r g <> h:
      mx_vec4s.go(t, u, v, r, h, List.append(&2, U32, acc, [mx_ceildiv_s(g, w, x)]))
    case Nil{} _ _ _ _ : Nil{}
    case _ Nil{} _ _ _ : Nil{}
    case _ _ Nil{} _ _ : Nil{}
    case _ _ _ Nil{} _ : Nil{}
    case _ _ _ _ Nil{} : Nil{}

def mx_vec4s(a: List<&2, U32>, b: List<&2, U32>, c: List<&2, U32>, d: List<&2, U32>, n: List<&2, Bool>) -> List<&2, U32>:
  mx_vec4s.go(a, b, c, d, n, Nil{})

# SECTION B -- `_pool` (movement.py:598). Its TWELVE lines are four list-valued
def mx_drop(nd: Nat, nk: Nat) -> Nat:
  match nd nk:
    case 0n _: 0n
    case _ 0n: nd
    case 1n+p 1n+q: mx_drop(p, q)

# `i_ = self.shape[-len(k_):]` (movement.py:602) -- the LAST `nk` dims. `nil` is
def mx_i_(nd: Nat, nk: Nat, shp: List<&2, U32>) -> List<&2, U32>:
  List.drop(&2, U32, shp, mx_drop(nd, nk))

# (tinygrad/mixin/movement.py:616-614, :616) are `[1] * len(noop)` and `range(len(noop))`, and
def mx_nnoop(nd: Nat, nk: Nat) -> Nat: mx_drop(nd, nk)

# :604). The numerator is `i - d*(k-1)`, which movement.py:603 asserts is `>= 0`
def mx_pool_out.go(i: List<&2, U32>, d: List<&2, U32>, k: List<&2, U32>, s: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match i d k s:
    case Nil{} Nil{} Nil{} Nil{}: acc
    case a <> t b <> u c <> v e <> r:
      mx_pool_out.go(t, u, v, r, List.append(&2, U32, acc, [H.ceildiv_u32(U32.sub(a, U32.mul(b, U32.sub(c, 1))), e)]))
    case Nil{} _ _ _ : Nil{}
    case _ Nil{} _ _ : Nil{}
    case _ _ Nil{} _ : Nil{}
    case _ _ _ Nil{} : Nil{}

def mx_pool_out(i: List<&2, U32>, d: List<&2, U32>, k: List<&2, U32>, s: List<&2, U32>) -> List<&2, U32>:
  mx_pool_out.go(i, d, k, s, Nil{})

# `f_ = [smax(1, ceildiv(o*s - d, i)) for o,s,i,d in zip(o_,s_,i_,d_)]` (movement.py:605),
def mx_fs.of(neg: Bool, o: U32, s: U32, d: U32, i: U32) -> U32:
  mx_smax1(mx_ceildiv_s(neg, mx_ofd(o, s, d), i))

def mx_fs(+o: U32, +s: U32, i: U32, +d: U32) -> U32:
  mx_fs.of(mx_isneg_ofd(o, s, d), o, s, d, i)

def mx_pool_f.go(o: List<&2, U32>, s: List<&2, U32>, i: List<&2, U32>, d: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match o s i d:
    case Nil{} Nil{} Nil{} Nil{}: acc
    case a <> t b <> u c <> v e <> r: mx_pool_f.go(t, u, v, r, List.append(&2, U32, acc, [mx_fs(a, b, c, e)]))
    case Nil{} _ _ _ : Nil{}
    case _ Nil{} _ _ : Nil{}
    case _ _ Nil{} _ : Nil{}
    case _ _ _ Nil{} : Nil{}

def mx_pool_f(o: List<&2, U32>, s: List<&2, U32>, i: List<&2, U32>, d: List<&2, U32>) -> List<&2, U32>:
  mx_pool_f.go(o, s, i, d, Nil{})

# The dilate map, `[k*(i*f+d) for ...]` (movement.py:608 and :610), needed three
def mx_pool_kid.go(k: List<&2, U32>, i: List<&2, U32>, f: List<&2, U32>, d: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match k i f d:
    case Nil{} Nil{} Nil{} Nil{}: acc
    case a <> t b <> u c <> v e <> r:
      mx_pool_kid.go(t, u, v, r, List.append(&2, U32, acc, [mx_kid(a, b, c, e)]))
    case Nil{} _ _ _ : Nil{}
    case _ Nil{} _ _ : Nil{}
    case _ _ Nil{} _ : Nil{}
    case _ _ _ Nil{} : Nil{}

def mx_pool_kid(k: List<&2, U32>, i: List<&2, U32>, f: List<&2, U32>, d: List<&2, U32>) -> List<&2, U32>:
  mx_pool_kid.go(k, i, f, d, Nil{})

# `ceildiv(k*(i*f+d), i)` (movement.py:608) -- the repeat count, so that the
def mx_pool_rep.go(k: List<&2, U32>, w: List<&2, U32>, i: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match k w i:
    case Nil{} Nil{} Nil{}: acc
    case a <> t b <> u c <> v:
      mx_pool_rep.go(t, u, v, List.append(&2, U32, acc, [H.ceildiv_u32(b, c)]))
    case Nil{} _ _ : Nil{}
    case _ Nil{} _ : Nil{}
    case _ _ Nil{} : Nil{}

# range(ni)])` (movement.py:616) -- "permute to move reduce to the end". It is
def mx_range(n: Nat) -> List<&2, U32>: MO.mo_range(n)

# range(ni)]` (movement.py:616, the MIDDLE and LAST thirds), each with its own `Nat` countdown.
def mx_pool_perm.go(k: Nat, +nn: U32, +ix: U32) -> List<&2, U32>:
  match k:
    case 0n: Nil{}
    case 1n+p: List.append(&2, U32, [ix], mx_pool_perm.go(p, nn, U32.add(ix, 2)))

def mx_pool_perm1(k: Nat, +nn: U32, +ix: U32) -> List<&2, U32>:
  match k:
    case 0n: Nil{}
    case 1n+p: List.append(&2, U32, [U32.add(nn, ix)], mx_pool_perm1(p, nn, U32.add(ix, 2)))

# reduce to the end" of movement.py:615 -- `_pool` leaves each window as `[k, o]` flattened,
def mx_pool_perm(+nn: U32, +ni: U32) -> List<&2, U32>:
  mx_cat(mx_range(U32.to_nat(nn)), mx_cat(mx_pool_perm.go(U32.to_nat(ni), nn, U32.add(nn, 1)), mx_pool_perm1(U32.to_nat(ni), nn, 0)))

# SECTION C -- `marg` (ops.py:814) and `as_shape` (ops.py:812). THIS IS THE PART THAT CLOSES
def mxm_val(v: O.Const) -> U32:
  match v:
    case O.CInt{i}: H.lo32(i)
    case _: 0

def mxm_is_const(ar: O.Arena, i: U32) -> Bool: O.eq_op(O.Node.op(O.Arena.node(ar, i)), O.OpsCONST{})

def mxm_const_val.of(y: O.Arg) -> U32:
  match y:
    case O.APy{v}: mxm_val(v)
    case _: 0

def mxm_const_val(ar: O.Arena, i: U32) -> U32:
  mxm_const_val.of(O.Node.arg(O.Arena.node(ar, i)))
def mxm_nth(+srcs: List<&2, U32>, n: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, srcs, n), 0)

def mxm_nth_u(+srcs: List<&2, U32>, ix: U32) -> U32:
  mxm_nth(srcs, U32.to_nat(ix))

def mxm_not_const(+ar: O.Arena, +srcs: List<&2, U32>, ix: U32) -> Bool:
  Bool.not(mxm_is_const(ar, mxm_nth_u(srcs, ix)))

def mxm_as_shape.at(bad: Bool, +ar: O.Arena, +srcs: List<&2, U32>, ix: U32) -> List<&2, U32>:
  match bad:
    case True{}: Nil{}
    case _: [mxm_const_val(ar, mxm_nth_u(srcs, ix))]

def mxm_as_shape.go(k: Nat, +ar: O.Arena, +srcs: List<&2, U32>, +bad: Bool, acc: List<&2, U32>, +ix: U32) -> List<&2, U32>:
  match k:
    case 0n: acc
    case 1n+p: mxm_as_shape.go(p, ar, srcs, Bool.or(bad, mxm_not_const(ar, srcs, ix)), List.append(&2, U32, acc, mxm_as_shape.at(bad, ar, srcs, ix)), U32.add(ix, 1))
def mxm_as_shape.of(+ar: O.Arena, +srcs: List<&2, U32>) -> List<&2, U32>:
  mxm_as_shape.go(List.length(&2, U32, srcs), ar, srcs, False{}, Nil{}, 0)

# (ops.py:108) answers the BARE node for a length-1 shape, and CPython's `as_shape` (ops.py:806)
def mxm_as_shape.sel(isconst: Bool, +ar: O.Arena, i: U32) -> List<&2, U32>:
  match isconst:
    case True{}: [mxm_const_val(ar, i)]
    case _: mxm_as_shape.of(ar, O.Node.src(O.Arena.node(ar, i)))

def mxm_as_shape(+ar: O.Arena, +i: U32) -> List<&2, U32>:
  mxm_as_shape.sel(mxm_is_const(ar, i), ar, i)

# THE TABLE IS IN `.agents/slop/tables/mixin-movement-510.md` -- SECTION D -- `marg` (ops.py:814-819) and `_shape`'s movement arms (ops.py:409-431).
def mxm_arg_op(op: O.Op) -> Bool:
  O.op_in([O.OpsPERMUTE{}], op)

# IS A MOVEMENT OP WHOSE `marg` IS A SHAPE -- RESHAPE and EXPAND.
def mxm_dim_op(op: O.Op) -> Bool:
  O.op_in([O.OpsRESHAPE{}, O.OpsEXPAND{}], op)

def mxm_pair_op(op: O.Op) -> Bool:
  O.op_in([O.OpsPAD{}, O.OpsSHRINK{}], op)

# `marg` (`ops.py:772`) reads PERMUTE's order from `src[1].as_shape`; the `arg` tuple is
def mxm_ys(+ar: O.Arena, i: U32) -> List<&2, U32>:
  mxm_as_shape(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(1)), 0))

def mxm_marg_pair(+ar: O.Arena, +i: U32) -> List<&2, List<&2, U32>>:
  mx_zip2(mxm_as_shape(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(1)), 0)), mxm_as_shape(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(2)), 0)))

type MxMarg is Data:
  MDim{ds: List<&2, U32>, expand: Bool}
  MPair{ps: List<&2, List<&2, U32>>}
  MOrder{ys: List<&2, U32>}

def MxMarg.is_dim(m: MxMarg) -> Bool:
  match m:
    case MDim{ds, expand}: True{}
    case _: False{}

def MxMarg.is_pair(m: MxMarg) -> Bool:
  match m:
    case MPair{ps}: True{}
    case _: False{}

def MxMarg.is_ord(m: MxMarg) -> Bool:
  match m:
    case MOrder{ys}: True{}
    case _: False{}

def MxMarg.ds(m: MxMarg) -> List<&2, U32>:
  match m:
    case MDim{ds, expand}: ds
    case _: Nil{}

def MxMarg.is_expand(m: MxMarg) -> Bool:
  match m:
    case MDim{ds, expand}: expand
    case _: False{}

def MxMarg.ps(m: MxMarg) -> List<&2, List<&2, U32>>:
  match m:
    case MPair{ps}: ps
    case _: Nil{}

def MxMarg.ys(m: MxMarg) -> List<&2, U32>:
  match m:
    case MOrder{ys}: ys
    case _: Nil{}

def mxm_marg.sel3(pair: Bool, +ar: O.Arena, i: U32) -> MxMarg:
  match pair:
    case True{}: MPair{mxm_marg_pair(ar, i)}
    case _: MDim{Nil{}, False{}}

def mxm_expand(+ar: O.Arena, i: U32) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(ar, i)), O.OpsEXPAND{})

def mxm_marg.dim(+ar: O.Arena, +i: U32) -> MxMarg:
  MDim{mxm_as_shape(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(1)), 0)), mxm_expand(ar, i)}

def mxm_marg.sel2(dim: Bool, pair: Bool, +ar: O.Arena, i: U32) -> MxMarg:
  match dim:
    case True{}: mxm_marg.dim(ar, i)
    case _: mxm_marg.sel3(pair, ar, i)

def mxm_marg.sel(ord_: Bool, dim: Bool, pair: Bool, +ar: O.Arena, i: U32) -> MxMarg:
  match ord_:
    case True{}: MOrder{mxm_ys(ar, i)}
    case _: mxm_marg.sel2(dim, pair, ar, i)

def mxm_marg.of(+op: O.Op, +ar: O.Arena, i: U32) -> MxMarg:
  mxm_marg.sel(mxm_arg_op(op), mxm_dim_op(op), mxm_pair_op(op), ar, i)

def mxm_marg(+ar: O.Arena, +i: U32) -> MxMarg:
  mxm_marg.of(O.Node.op(O.Arena.node(ar, i)), ar, i)

def MxP.sz(p: List<&2, U32>) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, p, 1n), 0)

# `xs[i] for i in marg` -- the PERMUTE arm (ops.py:417), with NO validity check.
def mxm_pick(xs: List<&2, U32>, y: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, xs, U32.to_nat(y)), 0)

# `xs[i] for i in marg` -- the PERMUTE arm (ops.py:417). `List.append` puts the
def mxm_pick.go(+xs: List<&2, U32>, ys: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ys:
    case Nil{}: acc
    case y <> t: mxm_pick.go(xs, t, List.append(&2, U32, [mxm_pick(xs, y)], acc))

def mxm_pick_all(xs: List<&2, U32>, ys: List<&2, U32>) -> List<&2, U32>:
  List.reverse(&2, U32, mxm_pick.go(xs, ys, Nil{}))

# (tinygrad/uop/ops.py:426, :425), and the `ssimplify` is the whole point: for a CONCRETE shape
def mxm_szs.go(+ps: List<&2, List<&2, U32>>, acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case p <> t: mxm_szs.go(t, List.append(&2, U32, [MxP.sz(p)], acc))

def mxm_szs(ps: List<&2, List<&2, U32>>) -> List<&2, U32>:
  List.reverse(&2, U32, mxm_szs.go(ps, Nil{}))

# `tuple(self.marg) + ps` -- the EXPAND arm (ops.py:413). `mx_cat` is `xs ++ ys` and
def mxm_shape.expand(m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  mx_cat(MxMarg.ds(m), ps)

# `ps` unchanged -- the FLIP arm (ops.py:429) and the RESHAPE arm's `ps is None`
def mxm_reshape_shape(m: MxMarg) -> List<&2, U32>:
  MxMarg.ds(m)

# `sorted(self.marg) != list(range(len(ps)))` (ops.py:415) -- the PERMUTE validity check, and
def mxm_perm_lt.go(+ys: List<&2, U32>, +n: U32, sofar: Bool) -> Bool:
  match ys:
    case Nil{}: sofar
    case y <> t: mxm_perm_lt.go(t, n, Bool.and(sofar, U32.is_lt(y, n)))

def mxm_perm_lt(ys: List<&2, U32>, +n: U32) -> Bool:
  mxm_perm_lt.go(ys, n, True{})

def mxm_mem.go(+ys: List<&2, U32>, +y: U32, sofar: Bool) -> Bool:
  match ys sofar:
    case Nil{} _: sofar
    case _ True{}: True{}
    case z <> t _: mxm_mem.go(t, y, Bool.or(sofar, U32.is_eq(z, y)))

def mxm_mem(+ys: List<&2, U32>, y: U32) -> Bool:
  mxm_mem.go(ys, y, False{})

def mxm_dup(+ys: List<&2, U32>, +seen: List<&2, U32>, dup: Bool) -> Bool:
  match ys:
    case Nil{}: dup
    case y <> t: mxm_dup(t, List.append(&2, U32, seen, [y]), Bool.or(dup, mxm_mem(seen, y)))

def mxm_perm_ok(lt: Bool, dup: Bool) -> Bool:
  Bool.and(lt, Bool.not(dup))

def mxm_len_u32(xs: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, xs))

# THE TABLE IS IN `.agents/slop/tables/mixin-movement-763.md` -- THE WHOLE OF `_shape` FOR A MOVEMENT OP (ops.py:409-431), as a DISPATCH on the
def mxm_shape.sel4(exp: Bool, +m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  match exp:
    case True{}: mxm_shape.expand(m, ps)
    case _: mxm_reshape_shape(m)

def mxm_shape.sel3(pair: Bool, +m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  match pair:
    case True{}: mxm_szs(MxMarg.ps(m))
    case _: mxm_shape.sel4(MxMarg.is_expand(m), m, ps)

# ops.py:416's validity check reused as the discriminator instead of as a guard. A
def mxm_shape.ord.sel(perm: Bool, +m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  match perm:
    case True{}: mxm_pick_all(ps, MxMarg.ys(m))
    case _: ps

def mxm_shape.ord(+m: MxMarg, +ps: List<&2, U32>) -> List<&2, U32>:
  mxm_shape.ord.sel(mxm_perm_ok(mxm_perm_lt(MxMarg.ys(m), mxm_len_u32(ps)), mxm_dup(MxMarg.ys(m), Nil{}, False{})), m, ps)

def mxm_shape.sel2(dim: Bool, pair: Bool, +m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  match dim:
    case True{}: mxm_shape.sel4(MxMarg.is_expand(m), m, ps)
    case _: mxm_shape.sel3(pair, m, ps)

def mxm_shape.sel(ord_: Bool, dim: Bool, pair: Bool, +m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  match ord_:
    case True{}: mxm_shape.ord(m, ps)
    case _: mxm_shape.sel2(dim, pair, m, ps)

def mxm_shape(+m: MxMarg, ps: List<&2, U32>) -> List<&2, U32>:
  mxm_shape.sel(MxMarg.is_ord(m), MxMarg.is_dim(m), MxMarg.is_pair(m), m, ps)

# SECTION E -- THE WHOLE OF `_pool`'s SHAPE, movement.py:602-616. The twelve
def mx_pool_ni(k: List<&2, U32>) -> U32: mxm_len_u32(k)

# `noop ++ o_ ++ k_`. `o_` (movement.py:604) is the only comprehension the OUTPUT depends on;
def mx_shows.go(xs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  List.foldl(~&2, ~U32, ~List<&2, String>, (a: List<&2, String>) => (x: U32) => List.append(&2, String, a, [U32.show(x)]), xs, acc)

def mx_show(xs: List<&2, U32>) -> String: String.join(mx_shows.go(xs, Nil{}), ",")

def mx_pool_shape.join(lead: List<&2, U32>, out: List<&2, U32>, tail: List<&2, U32>) -> List<&2, U32>:
  mx_cat(mx_cat(lead, out), tail)

def mx_pool_shape.of2(+lead: List<&2, U32>, +i: List<&2, U32>, +k: List<&2, U32>, s: List<&2, U32>, d: List<&2, U32>) -> List<&2, U32>:
  mx_pool_shape.join(lead, mx_pool_out(i, d, k, s), k)

# movement.py:599 asserts against -- is what pins the `0` arm.
def mx_dropn(+nd: U32, +ni: U32) -> U32:
  Bool.pick(U32, U32.is_lt(nd, ni), 0, U32.sub(nd, ni))

def mx_pool_shape.of(+shp: List<&2, U32>, +k: List<&2, U32>, +s: List<&2, U32>, +d: List<&2, U32>, +nd: U32, +ni: U32) -> List<&2, U32>:
  mx_pool_shape.of2(List.take(&2, U32, shp, U32.to_nat(mx_dropn(nd, ni))), mx_i_(U32.to_nat(nd), U32.to_nat(ni), shp), k, s, d)

def mx_pool_shape(+shp: List<&2, U32>, +k: List<&2, U32>, s: List<&2, U32>, d: List<&2, U32>) -> List<&2, U32>:
  mx_pool_shape.of(shp, k, s, d, mxm_len_u32(shp), mx_pool_ni(k))

def mx_ulen(xs: List<&2, U32>) -> U32: mxm_len_u32(xs)

# A CONST of an int, which is `UOp.const(x)` (ops.py:608) for a shape dim.
def G.ci(v: U32) -> O.Const: O.CInt{H.i64_of_i32(v)}

# A STACK of CONSTs, which is `shape_to_shape_arg` (ops.py:104-110) for a length > 1.
def G.mstack(+ar: O.Arena, +ys: List<&2, U32>) -> O.Found:
  O.UOp.new(ar, O.OpsSTACK{}, ys, O.ANone{}, O.TNone{})

# A RESHAPE, whose marg is `src[1].as_shape` (ops.py:815).
def G.c1(+ar: O.Arena, v: U32) -> O.Found: O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{G.ci(v)}, O.TNone{})

# `shape_to_shape_arg` (ops.py:104-110).
def G.stk4(+ar: O.Arena, a: U32, b: U32, c: U32, d: U32) -> O.Found:
  +a0 = G.c1(ar, a)
  +a1 = G.c1(O.Found.ar(a0), b)
  +a2 = G.c1(O.Found.ar(a1), c)
  +a3 = G.c1(O.Found.ar(a2), d)
  G.mstack(O.Found.ar(a3), [O.Found.i(a0), O.Found.i(a1), O.Found.i(a2), O.Found.i(a3)])

# `O.shape_arg`, WHICH IS UPSTREAM's `shape_to_shape_arg` (`ops.py:108-112`)
def G.stkN(+ar: O.Arena, ys: List<&2, U32>) -> O.Found:
  O.shape_arg_found(ar, ys)

# one row, three fixtures, and they are the three ways ops.py:416's check can fail: a real
def mxm_b2u(b: Bool) -> U32:
  Bool.pick(U32, b, 1, 0)

def mx_perm_is(lt: Bool, dup: Bool) -> Bool: mxm_perm_ok(lt, dup)

def mxw_pbuf(slot: U32) -> O.ParamArg:
  O.ParamArg{slot, S.single(), None{}, None{}, S.AGlobal{}, Some{S.D1{0}},
             False{}, None{}, None{}, False{}, None{}, None{}}

def mxw_buf.of(+ar: O.Arena, +f: O.Found) -> T.Tensor:
  T.tn_wrap_uop(O.Found.ar(f), O.Found.i(f))

def mxw_buf(+ar: O.Arena, slot: U32, size: U32) -> T.Tensor:
  mxw_buf.of(ar, O.UOp.new.param(ar, O.OpsBUFFER{}, Some{size}, O.AParam{mxw_pbuf(slot)}, O.TNone{}))

# THE ONE-ELEMENT FOLD, AND IT IS `shape_to_shape_arg` (ops.py:104-110): `return src[0]
def mxw_stk.done(+ar: O.Arena, +acc: List<&2, U32>) -> O.Found:
  match acc:
    case v <> Nil{}: O.Found{ar, v}
    case _: G.mstack(ar, acc)

def mxw_stk(+vs: List<&2, U32>, +ar: O.Arena, +acc: List<&2, U32>) -> O.Found:
  match vs:
    case Nil{}: mxw_stk.done(ar, acc)
    case v <> t: mxw_stk(t, O.Found.ar(G.c1(ar, v)), List.append(&2, U32, acc, [O.Found.i(G.c1(ar, v))]))

def mxw_mv(op: O.Op) -> Bool:
  O.op_in([O.OpsRESHAPE{}, O.OpsEXPAND{}, O.OpsPAD{}, O.OpsSHRINK{}, O.OpsPERMUTE{}], op)

def mxw_dims(+ar: O.Arena, u: U32) -> List<&2, O.Sint>:
  MO.mo_dims(F.folded(ar), u)

def mxw_fold_shape.go(+ds: List<&2, O.Sint>, acc: List<&2, U32>) -> List<&2, U32>:
  match ds:
    case Nil{}: acc
    case d <> t: mxw_fold_shape.go(t, List.append(&2, U32, acc, [MO.mo_dim_u32(d)]))

def mxw_fold_shape(ar: O.Arena, u: U32) -> List<&2, U32>:
  mxw_fold_shape.go(mxw_dims(ar, u), Nil{})

def mxw_shape_of(fuel: Nat, mv: Bool, +ar: O.Arena, +u: U32) -> List<&2, U32>:
  match fuel mv:
    case 0n _: Nil{}
    case _ False{}: mxw_fold_shape(ar, u)
    case 1n+p True{}: mxm_shape(mxm_marg(ar, u), mxw_shape_of(p, mxw_mv(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))

def mxw_dims_of(+ar: O.Arena, +u: U32) -> List<&2, U32>:
  mxw_shape_of(O.Arena.budget(ar), mxw_mv(O.Node.op(O.Arena.node(ar, u))), ar, u)

# (movement.py:185/:190/:194/:231/:254). It asks for ABSENCE of a difference rather than
def mxw_len_nat(xs: List<&2, U32>) -> Nat: List.length(&2, U32, xs)

def mxw_same(+ar: O.Arena, +ret: U32, +self: U32) -> Bool:
  O.eq_u32(mxw_dims_of(ar, ret), mxw_dims_of(ar, self))

def mxw_count(+ar: O.Arena, +u: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.UOp.toposort(O.Arena.budget(ar), ar, u)))

def mxw_srcops.go(+ar: O.Arena, +ss: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}: acc
    case s <> t: mxw_srcops.go(ar, t, List.append(&2, String, acc, [O.Ops.name(O.Node.op(O.Arena.node(ar, s)))]))

def mxw_srcops(+ar: O.Arena, +ss: List<&2, U32>) -> List<&2, String>:
  mxw_srcops.go(ar, ss, Nil{})

def mxw_sig(+ar: O.Arena, +u: U32) -> String:
  String.concat(["n=", U32.show(mxw_count(ar, u)),
                  " op=", O.Ops.name(O.Node.op(O.Arena.node(ar, u))),
                  " nsrc=", U32.show(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))),
                  " srcops=", String.join(mxw_srcops(ar, O.Node.src(O.Arena.node(ar, u))), "|")])

def mxw_pick(same: Bool, +t: T.Tensor, +made: T.Tensor) -> T.Tensor:
  match same:
    case True{}: t
    case _: made

# --- reshape (movement.py:164-184) -----------------------------------------
def mxw_reshape.put(+t: T.Tensor, +n: O.Found) -> T.Tensor:
  T.tn_new(O.Found.ar(n), O.Found.i(n))

def mxw_reshape.of(+t: T.Tensor, +sk: O.Found) -> T.Tensor:
  mxw_reshape.put(t, O.UOp.new(O.Found.ar(sk), O.OpsRESHAPE{},
                              List.append(&2, U32, [T.Tensor.u(t)], [O.Found.i(sk)]), O.ANone{}, O.TNone{}))

def mxw_reshape.go(+t: T.Tensor, +ds: List<&2, U32>) -> T.Tensor:
  mxw_reshape.of(t, mxw_stk(ds, T.Tensor.ar(t), Nil{}))

def mxw_reshape(+t: T.Tensor, +ds: List<&2, U32>) -> T.Tensor:
  +made = mxw_reshape.go(t, ds)
  mxw_pick(mxw_same(T.Tensor.ar(made), T.Tensor.u(made), T.Tensor.u(t)), t, made)

# --- permute (movement.py:214-231) ------------------------------------------
def mxw_perm_of(+t: T.Tensor, +n: O.Found) -> T.Tensor:
  T.tn_new(O.Found.ar(n), O.Found.i(n))

def mxw_permute.go(+t: T.Tensor, +ys: List<&2, U32>) -> T.Tensor:
  +sk = G.stkN(T.Tensor.ar(t), ys)
  mxw_perm_of(t, O.UOp.new(O.Found.ar(sk), O.OpsPERMUTE{}, [T.Tensor.u(t), O.Found.i(sk)], O.ANone{}, O.TNone{}))

def mxw_permute(+t: T.Tensor, +ys: List<&2, U32>) -> T.Tensor:
  mxw_pick(O.eq_u32(ys, MO.mo_range(mxw_len_nat(mxw_dims_of(T.Tensor.ar(t), T.Tensor.u(t))))),
           t, mxw_permute.go(t, ys))

# --- pad / shrink (movement.py:186-212) ------------------------------------
def mxw_pairs_new(+ar: O.Arena, +op: O.Op, +t: T.Tensor, +a: O.Found, +b: O.Found) -> O.Found:
  O.UOp.new(ar, op, [T.Tensor.u(t), O.Found.i(a), O.Found.i(b)], O.ANone{}, O.TNone{})

def mxw_pairs_node2(+ar: O.Arena, +t: T.Tensor, +op: O.Op, +a: O.Found, +b: O.Found) -> T.Tensor:
  T.tn_new(O.Found.ar(mxw_pairs_new(ar, op, t, a, b)), O.Found.i(mxw_pairs_new(ar, op, t, a, b)))

def mxw_pairs_node(+t: T.Tensor, +op: O.Op, +a: O.Found, +b: O.Found) -> T.Tensor:
  mxw_pairs_node2(O.Found.ar(b), t, op, a, b)

# --- pad (movement.py:186-190) ----------------------------------------------
def mxw_pad.put(+t: T.Tensor, +op: O.Op, +a: O.Found, +his: List<&2, U32>) -> T.Tensor:
  mxw_pairs_node(t, op, a, mxw_stk(his, O.Found.ar(a), Nil{}))

def mxw_pad.go(+t: T.Tensor, +los: List<&2, U32>, +his: List<&2, U32>) -> T.Tensor:
  +made = mxw_pad.put(t, O.OpsPAD{}, mxw_stk(los, T.Tensor.ar(t), Nil{}), his)
  mxw_pick(Bool.and(mxw_same(T.Tensor.ar(made), T.Tensor.u(made), T.Tensor.u(t)),
                    List.all(&2, U32, U32.is_eq(0), los)), t, made)

def mxw_pad(+t: T.Tensor, +los: List<&2, U32>, +his: List<&2, U32>) -> T.Tensor:
  +made = mxw_pad.go(t, los, his)
  mxw_pick(mxw_same(T.Tensor.ar(made), T.Tensor.u(made), T.Tensor.u(t)), t, made)

# --- shrink (movement.py:192-212) -------------------------------------------
def mxw_shrink.put(+t: T.Tensor, +op: O.Op, +a: O.Found, +sizes: List<&2, U32>) -> T.Tensor:
  mxw_pairs_node(t, op, a, mxw_stk(sizes, O.Found.ar(a), Nil{}))

def mxw_shrink.go(+t: T.Tensor, +offs: List<&2, U32>, +sizes: List<&2, U32>) -> T.Tensor:
  mxw_shrink.put(t, O.OpsSHRINK{}, mxw_stk(offs, T.Tensor.ar(t), Nil{}), sizes)

def mxw_shrink(+t: T.Tensor, +offs: List<&2, U32>, +sizes: List<&2, U32>) -> T.Tensor:
  +made = mxw_shrink.go(t, offs, sizes)
  mxw_pick(mxw_same(T.Tensor.ar(made), T.Tensor.u(made), T.Tensor.u(t)), t, made)

# --- flip (movement.py:233-267) ---------------------------------------------
def mxf_tail.go(+xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case h <> t: mxf_tail.go(t, List.append(&2, U32, acc, [mx_smax1(h)]))

def mxf_tail(+xs: List<&2, U32>) -> List<&2, U32>: mxf_tail.go(xs, Nil{})

def mxf_zeros.go(+xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case h <> t: mxf_zeros.go(t, List.append(&2, U32, acc, [0]))

def mxf_zeros(n: Nat) -> List<&2, U32>: mxf_zeros.go(MO.mo_range(n), Nil{})

# `transpose`'s own two lines (movement.py:356-358), with `dim0=0` and `dim1=axis`. It is a
def mxf_order.put(h: U32, +axis: U32, zero: Bool, at: Bool, acc: List<&2, U32>) -> List<&2, U32>:
  match zero at:
    case True{} _ : List.append(&2, U32, acc, [axis])
    case _ True{}: List.append(&2, U32, acc, [0])
    case _ False{}: List.append(&2, U32, acc, [h])

def mxf_order.go(+xs: List<&2, U32>, +axis: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case h <> t: mxf_order.go(t, axis, mxf_order.put(h, axis, U32.is_zero(h), U32.is_eq(h, axis), acc))

def mxf_order(n: Nat, +axis: U32) -> List<&2, U32>: mxf_order.go(MO.mo_range(n), axis, Nil{})

# ONE AXIS. `movement.py:253-267`, in Python's order and with Python's shapes:
def mxf_compose(+ret: T.Tensor, +sh: List<&2, U32>, +axis: U32, +n: U32) -> T.Tensor:
  +rank = mxw_len_nat(sh)
  +z = mxf_zeros(rank)
  +z1 = mxf_zeros(Nat.add(rank, 1n))
  +zp = mxf_zeros(Nat.sub(rank, 1n))
  +ord0 = mxf_order(rank, axis)
  +crop = List.drop(&2, U32, mxm_pick_all(sh, ord0), 1n)
  +tail = mxf_tail(crop)
  +n1 = U32.sub(n, 1)
  +nn = U32.mul(n, n)
  +nn1 = U32.mul(n, n1)
  +p1 = mxw_pad.go(mxw_permute(ret, ord0), z, List.append(&2, U32, [n], tail))
  +p2 = mxw_reshape(p1, List.append(&2, U32, [n, 1], tail))
  +p3 = mxw_pad.go(p2, z1, List.append(&2, U32, [n, n1], tail))
  +p4 = mxw_reshape(p3, List.append(&2, U32, [nn1], tail))
  +p5 = mxw_pad.go(p4, List.append(&2, U32, [n1], zp), List.append(&2, U32, [nn], tail))
  +p6 = mxw_reshape(p5, List.append(&2, U32, [n, n], tail))
  +p7 = mxw_permute(p6, mxf_order(Nat.add(rank, 1n), 1))
  +p8 = mxw_reshape(p7, List.append(&2, U32, [nn], tail))
  +s1 = mxw_shrink.go(p8, List.append(&2, U32, [n1], zp), List.append(&2, U32, [nn1], tail))
  +s2 = mxw_reshape(s1, List.append(&2, U32, [n, n1], tail))
  +s3 = mxw_shrink(s2, z1, List.append(&2, U32, [n, 1], tail))
  +s4 = mxw_reshape(s3, List.append(&2, U32, [n], tail))
  +s5 = mxw_shrink(s4, List.append(&2, U32, [0], zp), List.append(&2, U32, [n], crop))
  mxw_permute(s5, ord0)

def mxf_axis.at(+ret: T.Tensor, small: Bool, +sh: List<&2, U32>, +axis: U32, +n: U32) -> T.Tensor:
  match small:
    case True{}: ret
    case False{}: mxf_compose(ret, sh, axis, n)

def mxf_axis(+ret: T.Tensor, +axis: U32) -> T.Tensor:
  +sh = mxw_dims_of(T.Tensor.ar(ret), T.Tensor.u(ret))
  +n = mxm_pick(sh, axis)
  mxf_axis.at(ret, U32.is_lt(n, 2), sh, axis, n)

def mxf_flip.go(+axes: List<&2, U32>, +ret: T.Tensor) -> T.Tensor:
  match axes:
    case Nil{}: ret
    case a <> rest: mxf_flip.go(rest, mxf_axis(ret, a))

def mxw_flip(+t: T.Tensor, +axes: List<&2, U32>) -> T.Tensor: mxf_flip.go(axes, t)

def mxw_base.of(+b: T.Tensor, a: U32, c: U32, d: U32, e: U32) -> T.Tensor:
  mxw_reshape.of(b, G.stk4(T.Tensor.ar(b), a, c, d, e))

def mxw_base() -> T.Tensor:
  mxw_base.of(mxw_buf(O.Arena.empty(), 0, 256), 1, 4, 8, 8)


# (movement.py:149-162) for a CONCRETE target.
def mxw_bcast(+t: T.Tensor, +dst: List<&2, U32>) -> T.Tensor:
  +f = BC.bcast.of(T.Tensor.ar(t), T.Tensor.u(t), mxw_dims_of(T.Tensor.ar(t), T.Tensor.u(t)), dst)
  T.tn_new(O.Found.ar(f), O.Found.i(f))
