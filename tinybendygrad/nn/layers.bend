# MIXIN METHOD (`x.conv2d` mixin/op.py:1562, `x.linear` mixin/op.py:1254,

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../tensor.bend as T
import ./../dtype.bend as DT
import ./../mixin/op.bend as M
import ./../mixin/movement.bend as MX
import ./__init__.bend as NN
import ./../mixin/elementwise.bend as E
import ./../uop/weak.bend as W

# reversal is wanted, because `flat_to_grouped` (helpers.py:58) genuinely
def nn_u32.go(+ds: List<&2, O.Sint>, +acc: List<&2, U32>) -> Maybe<&2, List<&2, U32>>:
  match ds:
    case Nil{}: Some{acc}
    case O.SI{i} <> rest: nn_u32.go(rest, List.append(&2, U32, acc, [H.lo32(i)]))
    case _: None{}

def nn_u32(+ds: List<&2, O.Sint>) -> Maybe<&2, List<&2, U32>>: nn_u32.go(ds, Nil{})

def nn_len32(xs: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, xs))

def nn_shape(+t: T.Tensor) -> Maybe<&2, List<&2, U32>>:
  nn_u32(M.mo_dims(F.folded(T.Tensor.ar(t)), T.Tensor.u(t)))

def nn_ks.go(+xs: List<&2, U32>, +acc: List<&2, O.Const>) -> List<&2, O.Const>:
  match xs:
    case Nil{}: acc
    case h <> rest: nn_ks.go(rest, List.append(&2, O.Const, acc, [M.mo_ki(h)]))

def nn_ks(+xs: List<&2, U32>) -> List<&2, O.Const>: nn_ks.go(xs, Nil{})

def nn_range(n: U32) -> List<&2, U32>: M.mo_range(U32.to_nat(n))

# `_rop` -- tinygrad/uop/ops.py:630-639. this is the one place a layer cannot
def nn_reduce.mem(+axis: List<&2, U32>, +i: U32) -> Bool:
  match axis:
    case Nil{}: False{}
    case a <> t: Bool.pick(Bool, U32.is_eq(a, i), True{}, nn_reduce.mem(t, i))

def nn_reduce.at(+ds: List<&2, U32>, i: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, ds, U32.to_nat(i)), 0)

def nn_reduce.rest.go(+ns: List<&2, U32>, +axis: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ns:
    case Nil{}: acc
    case i <> tail:
      nn_reduce.rest.go(tail, axis,
        Bool.pick(List<&2, U32>, nn_reduce.mem(axis, i), acc, List.append(&2, U32, acc, [i])))

def nn_reduce.rest(ns: List<&2, U32>, axis: List<&2, U32>) -> List<&2, U32>:
  nn_reduce.rest.go(ns, axis, Nil{})

# ops.py:633. IT IS NOT OPTIONAL: an axis of size 1 is excluded from the permute
def nn_reduce.rn.go(+axis: List<&2, U32>, +ds: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match axis:
    case Nil{}: acc
    case a <> at:
      nn_reduce.rn.go(at, ds,
        Bool.pick(List<&2, U32>, U32.is_eq(nn_reduce.at(ds, a), 1), acc,
          List.append(&2, U32, acc, [a])))

def nn_reduce.rn(axis: List<&2, U32>, ds: List<&2, U32>) -> List<&2, U32>:
  nn_reduce.rn.go(axis, ds, Nil{})

def nn_reduce.empty(rn: List<&2, U32>) -> Bool: U32.is_eq(nn_len32(rn), 0)

# `self.permute(perm)` then `_rop`'s REDUCE -- ops.py:636-637. The axis handed to
def nn_reduce.two(+t: T.Tensor, +rn: List<&2, U32>, +n: U32, op: O.Op) -> T.Tensor:
  +p = M.mo_permute(t, List.concat(&2, U32, [rn, nn_reduce.rest(nn_range(n), rn)]))
  +r = T.tn_rop(T.Tensor.ar(p), T.Tensor.u(p), op, nn_range(nn_len32(rn)))
  T.tn_new(O.Found.ar(r), O.Found.i(r))

# `if not len(reduce_axis): return self.reshape(kept)` -- ops.py:634. There is
def nn_reduce.kept.go(+ns: List<&2, U32>, +axis: List<&2, U32>, +ds: List<&2, U32>,
  +acc: List<&2, U32>) -> List<&2, U32>:
  match ns:
    case Nil{}: acc
    case i <> tail:
      nn_reduce.kept.go(tail, axis, ds,
        Bool.pick(List<&2, U32>, nn_reduce.mem(axis, i), acc,
          List.append(&2, U32, acc, [nn_reduce.at(ds, i)])))

def nn_reduce.kept(+ds: List<&2, U32>, +axis: List<&2, U32>) -> List<&2, U32>:
  nn_reduce.kept.go(nn_range(nn_len32(ds)), axis, ds, Nil{})

# `if not len(reduce_axis): return self.reshape(kept)` -- ops.py:634. There is
def nn_reduce.none(+t: T.Tensor, +kept: List<&2, U32>) -> T.Tensor:
  M.mo_reshape(t, nn_ks(kept))

def nn_reduce.pick(+rn: List<&2, U32>, +t: T.Tensor, +kept: List<&2, U32>, +n: U32, op: O.Op) -> T.Tensor:
  Bool.pick(T.Tensor, nn_reduce.empty(rn), nn_reduce.none(t, kept), nn_reduce.two(t, rn, n, op))

# THE TABLE IS IN `.agents/slop/tables/nn-layers-225.md` -- `ret.reshape(kept) if axis != reduce_axis else ret` -- ops.py:638. APPLIED
def nn_reduce.keep(kd: Bool, +src: T.Tensor, +r: T.Tensor,
  +axis: List<&2, U32>) -> T.Tensor:
  M.mo_reduce.keep(kd, src, r, axis)

def nn_reduce(+t: T.Tensor, +axis: List<&2, U32>, op: O.Op, kd: Bool) -> T.Tensor:
  +ds = Maybe.default(&2, List<&2, U32>, nn_shape(t), Nil{})
  +n = nn_len32(ds)
  +rn = nn_reduce.rn(axis, ds)
  +red = M.mo_reshape(nn_reduce.pick(rn, t, nn_reduce.kept(ds, axis), n, op),
    nn_ks(nn_reduce.kept(ds, axis)))
  nn_reduce.keep(kd, t, red, axis)

# `sum` -- mixin/reduce.py:20, on top of `nn_reduce`. The HEAD is `mo_sum`'s own
def nn_sum(kd: Bool, +t: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  +uns = M.mo_downcast(W.wk_dt(F.folded(T.Tensor.ar(t)), T.Tensor.u(t)))
  +c = M.mo_cast_t(t, M.mo_sum_acc(M.mo_commit_dt(F.folded(T.Tensor.ar(t)), t)))
  M.mo_sum.castback(uns, nn_reduce(c, axis, O.OpsADD{}, kd))

# `relu` -- mixin/elementwise.py:672, `return (self > 0).where(self, 0)`.

def nn_relu(+x: T.Tensor) -> T.Tensor: T.tn_relu(x)

# `dot` -- mixin/op.py:367-392 (the vendored `002630241`), the body line by line.
def nn_dotk(+dx: U32, +dw: U32) -> U32:
  Bool.to_u32(Bool.and(U32.is_ge(dx, 2), U32.is_ge(dw, 2)))

# CPython's `x.shape[0:-1]` (op.py:390) is the other end: it keeps every dim
def nn_tail_drop(+xs: List<&2, U32>, n: Nat) -> List<&2, U32>:
  List.take(&2, U32, xs, Nat.sub(List.length(&2, U32, xs), n))

# `x.shape[0:-1]` ++ `[1]*k` ++ `[x.shape[-1]]` -- :387.
def nn_dot.xshape(+xs: List<&2, U32>, k: U32) -> List<&2, U32>:
  List.append(&2, U32, List.concat(&2, U32,
    [nn_tail_drop(xs, 1n), H.make_tuple_rep(1, k)]),
    [Maybe.default(&2, U32, List.last(&2, U32, xs), 0)])

def nn_dot.wshape(+ws: List<&2, U32>, k: U32) -> List<&2, U32>:
  +dw = List.length(&2, U32, ws)
  List.concat(&2, U32, [nn_tail_drop(ws, 2n), H.make_tuple_rep(1, k),
    List.drop(&2, U32, ws, Nat.sub(dw, Nat.min(dw, 2n)))])

def nn_umin(a: U32, b: U32) -> U32: U32.min(a, b)

def nn_dot.order(+len: U32, +dw: U32) -> List<&2, U32>:
  +ids = nn_range(len)
  +b = U32.sub(len, nn_umin(dw, 2))
  List.set(&2, U32, List.set(&2, U32, ids, U32.to_nat(b), U32.sub(len, 1)),
    U32.to_nat(U32.sub(len, 1)), b)

def nn_last_ax(n: U32) -> U32: U32.sub(n, 1)

def nn_umax(a: U32, b: U32) -> U32: U32.max(a, b)

# `_broadcasted`'s dtype half (elementwise.py:24) -- THE REFUSAL. `tn_mul`
def nn_dot.dts(xdt: Maybe<&2, S.Dt>, wdt: Maybe<&2, S.Dt>) -> Maybe<&2, S.Dt>:
  match xdt:
    case Some{a}: Maybe.map(&2, S.Dt, S.Dt, b => DT.least_upper_dtypes([a, b]), wdt)
    case None{}: None{}

# `mixin/reduce.py:20` hoisted (mixin/op.bend:797), downcast-and-cast-back
def nn_dot.tail(+xw: T.Tensor, ax: U32, dt: S.Dt) -> T.Tensor:
  M.mo_cast_t(nn_sum(False{}, xw, [ax]), dt)

# CPython's SECOND REFUSAL IS AT `(x*w)`: `_broadcast_shape` (ops.py:80) RAISES
def nn_dot.mul(+xr: T.Tensor, +wr: T.Tensor, ax: U32, dt: S.Dt) -> Maybe<&2, T.Tensor>:
  +xw = T.tn_mul(xr, wr)
  Maybe.bind(&2, List<&2, U32>, T.Tensor, nn_shape(xw),
    s => Bool.pick(Maybe<&2, T.Tensor>, List.is_empty(&2, U32, s), None{}, Some{nn_dot.tail(xw, ax, dt)}))

def nn_dot.pair(+x: T.Tensor, +w: T.Tensor, +ax: List<&2, U32>, +bw: List<&2, U32>, dt: S.Dt) -> Maybe<&2, T.Tensor>:
  +k = nn_dotk(nn_len32(ax), nn_len32(bw))
  +xs = nn_dot.xshape(ax, k)
  +ws = nn_dot.wshape(bw, k)
  +wr0 = M.mo_reshape(w, nn_ks(ws))
  nn_dot.mul(M.mo_reshape(x, nn_ks(xs)),
    M.mo_permute(wr0, nn_dot.order(nn_len32(ws), nn_len32(bw))), nn_last_ax(nn_umax(nn_len32(xs), nn_len32(ws))), dt)

def nn_dot.guard.ans(m: Maybe<&2, Bool>) -> Bool:
  match m:
    case Some{b}: b
    case None{}: False{}

def nn_dot.guard(+ax: List<&2, U32>, +bw: List<&2, U32>) -> Bool:
  +dw = List.length(&2, U32, bw)
  nn_dot.guard.ans(
    Maybe.bind(&2, U32, Bool, List.last(&2, U32, ax),
      xl => Maybe.map(&2, U32, Bool, wl => U32.is_eq(xl, wl),
        List.get(&2, U32, bw, Nat.sub(dw, Nat.min(dw, 2n))))))

def nn_dot.rd(+ax: List<&2, U32>, +bw: List<&2, U32>) -> Bool:
  Bool.and(U32.is_gt(nn_len32(ax), 0), Bool.and(U32.is_gt(nn_len32(bw), 0), nn_dot.guard(ax, bw)))

def nn_dot.body(dt: Maybe<&2, S.Dt>, +x: T.Tensor, +w: T.Tensor, ax: List<&2, U32>, bw: List<&2, U32>) -> Maybe<&2, T.Tensor>:
  match dt:
    case Some{d}: nn_dot.pair(x, w, ax, bw, d)
    case None{}: None{}

def nn_dot.go(+x: T.Tensor, +w: T.Tensor, +ax: List<&2, U32>, +bw: List<&2, U32>) -> Maybe<&2, T.Tensor>:
  Bool.pick(Maybe<&2, T.Tensor>, nn_dot.rd(ax, bw),
    nn_dot.body(nn_dot.dts(T.tn_dtype(x), T.tn_dtype(w)), x, w, ax, bw), None{})

def nn_dot(+x: T.Tensor, +w: T.Tensor) -> Maybe<&2, T.Tensor>:
  Maybe.bind(&2, List<&2, U32>, T.Tensor, nn_shape(x),
    ax => Maybe.bind(&2, List<&2, U32>, T.Tensor, nn_shape(w),
      bw => nn_dot.go(x, w, ax, bw)))

# `nn.Linear.__call__` -- tinygrad/nn/__init__.py:180,
def nn_transpose.put(+t: T.Tensor, ds: List<&2, U32>) -> T.Tensor:
  M.mo_permute(t, List.set(&2, U32, List.set(&2, U32, nn_range(nn_len32(ds)), 0n, 1), 1n, 0))

def nn_transpose(+t: T.Tensor) -> Maybe<&2, T.Tensor>:
  Maybe.map(&2, List<&2, U32>, T.Tensor, ds => nn_transpose.put(t, ds), nn_shape(t))

# `x.add(bias) if bias is not None else x` -- op.py:1269. The `tn_add` node's
def nn_linear.add(+y: T.Tensor, bias: Maybe<&2, T.Tensor>) -> Maybe<&2, T.Tensor>:
  match bias:
    case Some{b}: Some{T.tn_add(y, b)}
    case None{}: Some{y}

def nn_linear(+x: T.Tensor, +w: T.Tensor, bias: Maybe<&2, T.Tensor>) -> Maybe<&2, T.Tensor>:
  Maybe.bind(&2, T.Tensor, T.Tensor, nn_transpose(w),
    wt => Maybe.bind(&2, T.Tensor, T.Tensor, nn_dot(x, wt), d => nn_linear.add(d, bias)))

# `conv2d` -- mixin/op.py:1562-1603. the wall named at `THE PORT's `nn/__init__.bend` WALL BLOCK`
def nn_zipcat.go(+a: List<&2, U32>, +b: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match a b:
    case x <> at y <> bt: nn_zipcat.go(at, bt, List.append(&2, U32, List.append(&2, U32, acc, [x]), [y]))
    case _ _: acc

def nn_zipcat(a: List<&2, U32>, b: List<&2, U32>) -> List<&2, U32>: nn_zipcat.go(a, b, Nil{})

def nn_zeros(n: Nat) -> List<&2, U32>: MX.mxf_zeros(n)

# `[1] * n` -- THE ONES. `MX.mx_range` IS `range(n)` (movement.py:616's
def nn_ones(n: U32) -> List<&2, U32>: H.make_tuple_rep(1, n)

# `x.shrink_to(shape)` -- movement.py:291, `self.shrink(tuple((0, ns) for ns in
def nn_shrink_to(+t: T.Tensor, +sizes: List<&2, U32>) -> T.Tensor:
  MX.mxw_shrink(t, nn_zeros(U32.to_nat(nn_len32(sizes))), sizes)

# --- `repeat` -- movement.py:590-604 ---------------------------------------
def nn_rep.unsq.go(+ss: List<&2, U32>, +rr: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss rr:
    case s <> st r <> rt:
      nn_rep.unsq.go(st, rt, Bool.pick(List<&2, U32>, U32.is_eq(r, 1), List.append(&2, U32, acc, [s]),
        List.append(&2, U32, List.append(&2, U32, acc, [1]), [s])))
    case _ _: acc

def nn_rep.ex.go(+ss: List<&2, U32>, +rr: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss rr:
    case s <> st r <> rt:
      nn_rep.ex.go(st, rt, Bool.pick(List<&2, U32>, U32.is_eq(r, 1), List.append(&2, U32, acc, [s]),
        List.append(&2, U32, List.append(&2, U32, acc, [r]), [s])))
    case _ _: acc

def nn_rep.fin.go(+ss: List<&2, U32>, +rr: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss rr:
    case s <> st r <> rt: nn_rep.fin.go(st, rt, List.append(&2, U32, acc, [U32.mul(r, s)]))
    case _ _: acc

def nn_rep.unsq(ss: List<&2, U32>, rr: List<&2, U32>) -> List<&2, U32>: nn_rep.unsq.go(ss, rr, Nil{})

def nn_rep.ex(ss: List<&2, U32>, rr: List<&2, U32>) -> List<&2, U32>: nn_rep.ex.go(ss, rr, Nil{})

def nn_rep.fin(ss: List<&2, U32>, rr: List<&2, U32>) -> List<&2, U32>: nn_rep.fin.go(ss, rr, Nil{})

# IT IS `_broadcast_to` (movement.py:128-146) AND NOT A BARE EXPAND. CPython's
def nn_expand(+t: T.Tensor, +ds: List<&2, U32>) -> T.Tensor: MX.mxw_bcast(t, ds)

def nn_repeat(+t: T.Tensor, +shp: List<&2, U32>, +reps: List<&2, U32>) -> T.Tensor:
  MX.mxw_reshape(nn_expand(MX.mxw_reshape(t, nn_rep.unsq(shp, reps)), nn_rep.ex(shp, reps)), nn_rep.fin(shp, reps))

# THE TABLE IS IN `.agents/slop/tables/nn-layers-621.md` -- --- `_pool` -- movement.py:614-632, IN UPSTREAM'S ORDER --------------------
def nn_pool.dil.go(+i: List<&2, U32>, +f: List<&2, U32>, +d: List<&2, U32>,
  +acc: List<&2, U32>) -> List<&2, U32>:
  match i f d:
    case a <> t b <> u c <> v: nn_pool.dil.go(t, u, v,
      List.append(&2, U32, acc, [U32.add(U32.mul(a, b), c)]))
    case _ _ _: acc

def nn_pool.dil(i: List<&2, U32>, f: List<&2, U32>, d: List<&2, U32>) -> List<&2, U32>:
  nn_pool.dil.go(i, f, d, Nil{})

# `o * s` -- the STRIDED OUTPUT COUNT (movement.py:629), elementwise.
def nn_zipmul.go(+a: List<&2, U32>, +b: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match a b:
    case x <> at y <> bt: nn_zipmul.go(at, bt, List.append(&2, U32, acc, [U32.mul(x, y)]))
    case _ _: acc

def nn_zipmul(a: List<&2, U32>, b: List<&2, U32>) -> List<&2, U32>:
  nn_zipmul.go(a, b, Nil{})

# `flatten((k, o, s) for ...)` -- movement.py:629 -- the THREE entries of each
def nn_zipcat3.go(+a: List<&2, U32>, +b: List<&2, U32>, +c: List<&2, U32>,
  +acc: List<&2, U32>) -> List<&2, U32>:
  match a b c:
    case x <> at y <> bt z <> ct: nn_zipcat3.go(at, bt, ct,
      List.append(&2, U32, List.append(&2, U32, List.append(&2, U32, acc, [x]), [y]), [z]))
    case _ _ _: acc

def nn_zipcat3(a: List<&2, U32>, b: List<&2, U32>, c: List<&2, U32>) -> List<&2, U32>:
  nn_zipcat3.go(a, b, c, Nil{})

# the noop axes, as the source's own dims.
def nn_pool.noop(+padded: List<&2, U32>, nn: U32) -> List<&2, U32>:
  List.take(&2, U32, padded, U32.to_nat(nn))

def nn_pool.go(+t: T.Tensor, +padded: List<&2, U32>, +k: List<&2, U32>,
  +s: List<&2, U32>, +d: List<&2, U32>, +nd: U32, +ni: U32) -> T.Tensor:
  +nn = MX.mx_dropn(nd, ni)
  +iv = MX.mx_i_(U32.to_nat(nd), U32.to_nat(ni), padded)
  +os = MX.mx_pool_out(iv, d, k, s)
  +fs = MX.mx_pool_f(os, s, iv, d)
  +sz = MX.mx_pool_kid(k, iv, fs, d)
  +dl = nn_pool.dil(iv, fs, d)
  +np = nn_pool.noop(padded, nn)
  +a = nn_repeat(t, padded, MX.mx_cat(nn_ones(nn), MX.mx_pool_rep.go(k, sz, iv, Nil{})))
  +b = nn_shrink_to(a, MX.mx_cat(np, sz))
  +c = MX.mxw_reshape(b, MX.mx_cat(np, nn_zipcat(k, dl)))
  +e = nn_shrink_to(c, MX.mx_cat(np, nn_zipcat(k, nn_zipmul(os, s))))
  +f2 = MX.mxw_reshape(e, MX.mx_cat(np, nn_zipcat3(k, os, s)))
  +g = nn_shrink_to(f2, MX.mx_cat(np, nn_zipcat3(k, os, nn_ones(ni))))
  +h = MX.mxw_reshape(g, MX.mx_cat(np, nn_zipcat(k, os)))
  MX.mxw_permute(h, MX.mx_pool_perm(nn, ni))

# --- `resolve_pool_pads` -- tinygrad/helpers.py:59 --------------------------
def nn_pads.dup(+ps: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case p <> rest: nn_pads.dup(rest, List.append(&2, U32, List.append(&2, U32, acc, [p]), [p]))

def nn_pads.seq(+ps: List<&2, U32>, two: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, U32.is_eq(nn_len32(ps), two), ps,
    List.reverse(&2, U32, nn_pads.dup(ps, Nil{})))

def nn_pads(ps: Maybe<&2, List<&2, U32>>, v: U32, two: U32) -> List<&2, U32>:
  match ps:
    case None{}: H.make_tuple_rep(v, two)
    case Some{p}: nn_pads.seq(p, two)

# --- `flat_to_grouped` -- tinygrad/helpers.py:58 ---------------------------
def nn_pads.grp.go(+ps: List<&2, U32>, +acc: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match ps:
    case a <> b <> rest:
      nn_pads.grp.go(rest, List.append(&2, List<&2, U32>, acc, [[a, b]]))
    case _: acc

def nn_pads.grp(ps: List<&2, U32>) -> List<&2, List<&2, U32>>:
  List.reverse(&2, List<&2, U32>, nn_pads.grp.go(ps, Nil{}))

# --- `_pad_constant(..., 0.0)` -- op.py:282-290 ------------------------------
def nn_pad.his.go(+shp: List<&2, U32>, +pb: List<&2, U32>, +pa: List<&2, U32>,
  +acc: List<&2, U32>) -> List<&2, U32>:
  match shp pb pa:
    case s <> st b <> bt a <> at:
      nn_pad.his.go(st, bt, at, List.append(&2, U32, acc, [U32.add(U32.add(s, b), a)]))
    case _ _ _: acc

def nn_pad.at(g: List<&2, U32>, n: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, g, n), 0)

def nn_pad.pb.go(+gs: List<&2, List<&2, U32>>, +acc: List<&2, U32>) -> List<&2, U32>:
  match gs:
    case Nil{}: acc
    case g <> rest: nn_pad.pb.go(rest, List.append(&2, U32, acc, [nn_pad.at(g, 0n)]))

def nn_pad.pa.go(+gs: List<&2, List<&2, U32>>, +acc: List<&2, U32>) -> List<&2, U32>:
  match gs:
    case Nil{}: acc
    case g <> rest: nn_pad.pa.go(rest, List.append(&2, U32, acc, [nn_pad.at(g, 1n)]))

# --- the conv itself -- op.py:1591-1603 ------------------------------------
def nn_cnv.k(ws: List<&2, U32>) -> List<&2, U32>: List.drop(&2, U32, ws, 2n)

def nn_cnv.perm(+ni: U32) -> List<&2, U32>:
  +mid = List.drop(&2, U32, nn_range(U32.add(4, U32.mul(2, ni))), 4n)
  List.concat(&2, U32, [[0, 1, 3], List.take(&2, U32, mid, U32.to_nat(ni)), [2],
    List.drop(&2, U32, mid, U32.to_nat(ni))])

def nn_cnv.axes.go(+hs: List<&2, U32>, +t: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match hs:
    case Nil{}: acc
    case h <> rest: nn_cnv.axes.go(rest, t, List.append(&2, U32, acc, [U32.sub(t, U32.add(h, 1))]))

def nn_cnv.axes(t: U32, ni: U32) -> List<&2, U32>:
  nn_cnv.axes.go(nn_range(U32.add(ni, 1)), t, Nil{})

def nn_cnv.wt(groups: U32, rcout: U32, ni: U32, cin: U32, k: List<&2, U32>) -> List<&2, U32>:
  List.concat(&2, U32, [[1, groups, rcout], nn_ones(ni), [cin], k])

# `(x * w).sum([...], keepdim=True).reshape(bs, cout, *oyx)` -- :1585-1586.
def nn_cnv.dot(+a: T.Tensor, +b: T.Tensor, +ni: U32, +ds: List<&2, U32>, dt: S.Dt) -> T.Tensor:
  +r = nn_sum(True{}, T.tn_mul(a, b), nn_cnv.axes(U32.add(4, U32.mul(2, ni)), ni))
  MX.mxw_reshape(M.mo_cast_t(r, dt), ds)

# --- `nn_conv2d` -- THE ENTRY, op.py:1591-1603 -----------------------------
def nn_pad.his(+pb: List<&2, U32>, +pa: List<&2, U32>, +xs: List<&2, U32>, nn: U32) -> List<&2, U32>:
  +sp = List.drop(&2, U32, xs, U32.to_nat(U32.sub(nn_len32(xs), nn_len32(pb))))
  MX.mx_cat(List.take(&2, U32, xs, U32.to_nat(nn)), nn_pad.his.go(sp, pb, pa, Nil{}))

def nn_conv.pad(+x: T.Tensor, +his: List<&2, U32>, +pb: List<&2, U32>, nn: U32) -> T.Tensor:
  MX.mxw_pad(x, MX.mx_cat(nn_zeros(U32.to_nat(nn)), pb), his)

def nn_cnv.pre(v: U32, bs: U32, groups: U32, cin: U32, p: List<&2, U32>, k: List<&2, U32>) -> List<&2, U32>:
  List.concat(&2, U32, [[bs, groups, cin, v], p, k])

def nn_cnv.out(bs: U32, cout: U32, p: List<&2, U32>) -> List<&2, U32>:
  List.concat(&2, U32, [[bs, cout], p])

# `Conv2d.__init__` builds `Tensor.uniform(out_channels, ...)` (nn/__init__.py:107)
def nn_cnv.bias(cout: U32, ni: U32) -> List<&2, U32>:
  List.concat(&2, U32, [[1, cout], nn_ones(ni)])

def nn_cnv.add.put(+ret: T.Tensor, +b: T.Tensor, ds: List<&2, U32>) -> T.Tensor:
  T.tn_add(ret, MX.mxw_reshape(b, ds))

def nn_cnv.add(+ret: T.Tensor, bias: Maybe<&2, T.Tensor>, ni: U32, cout: U32) -> Maybe<&2, T.Tensor>:
  match bias:
    case Some{b}: Some{nn_cnv.add.put(ret, b, nn_cnv.bias(cout, ni))}
    case None{}: Some{ret}

def nn_cnv.build(dt: Maybe<&2, S.Dt>, +x: T.Tensor, +w: T.Tensor, +xs: List<&2, U32>,
  +ws: List<&2, U32>, +groups: U32, +stride: U32, +dilation: U32, +pb: List<&2, U32>,
  +his: List<&2, U32>) -> Maybe<&2, T.Tensor>:
  match dt:
    case Some{d}:
      +ni = nn_len32(nn_cnv.k(ws))
      +nd = nn_len32(xs)
      +k = nn_cnv.k(ws)
      +nn = MX.mx_dropn(nd, ni)
      +s_ = NN.nn_mt(stride, ni)
      +d_ = NN.nn_mt(dilation, ni)
      +os = MX.mx_pool_out(MX.mx_i_(U32.to_nat(nd), U32.to_nat(ni), his), d_, k, s_)
      +bs = nn_pad.at(xs, 0n)
      +cout = nn_pad.at(ws, 0n)
      +cin = nn_pad.at(ws, 1n)
      +rcout = NN.nn_groups(cout, groups)
      +p = nn_pool.go(nn_conv.pad(x, his, pb, nn), his, k, s_, d_, nd, ni)
      +e = nn_expand(MX.mxw_reshape(p, nn_cnv.pre(1, bs, groups, cin, os, k)),
        nn_cnv.pre(rcout, bs, groups, cin, os, k))
      Some{nn_cnv.dot(MX.mxw_permute(e, nn_cnv.perm(ni)),
        MX.mxw_reshape(w, nn_cnv.wt(groups, rcout, ni, cin, k)), ni,
        nn_cnv.out(bs, cout, os), d)}
    case None{}: None{}

def nn_conv2d.go(+x: T.Tensor, +w: T.Tensor, +xs: List<&2, U32>, +ws: List<&2, U32>,
  +groups: U32, +stride: U32, +dilation: U32, +pad_v: U32, +padding: Maybe<&2, List<&2, U32>>,
  bias: Maybe<&2, T.Tensor>) -> Maybe<&2, T.Tensor>:
  +ni = nn_len32(nn_cnv.k(ws))
  +nd = nn_len32(xs)
  +gs = nn_pads.grp(nn_pads(padding, pad_v, U32.mul(2, ni)))
  +pb = nn_pad.pb.go(gs, Nil{})
  +cout = nn_pad.at(ws, 0n)
  Maybe.bind(&2, T.Tensor, T.Tensor,
    nn_cnv.build(nn_dot.dts(T.tn_dtype(x), T.tn_dtype(w)), x, w, xs, ws, groups, stride, dilation,
      pb, nn_pad.his(pb, nn_pad.pa.go(gs, Nil{}), xs, MX.mx_dropn(nd, ni))),
    ret => nn_cnv.add(ret, bias, ni, cout))

def nn_conv2d(+x: T.Tensor, +w: T.Tensor, groups: U32, stride: U32, dilation: U32,
  pad_v: U32, padding: Maybe<&2, List<&2, U32>>, bias: Maybe<&2, T.Tensor>) -> Maybe<&2, T.Tensor>:
  Maybe.bind(&2, List<&2, U32>, T.Tensor, nn_shape(x),
    xs => Maybe.bind(&2, List<&2, U32>, T.Tensor, nn_shape(w),
      ws => nn_conv2d.go(x, w, xs, ws, groups, stride, dilation, pad_v, padding, bias)))

#          float32 is "f32" (tinygrad/dtype.py:136, `DType.new(14, 32, "f32",

def nn_row.buf(+ar: O.Arena, slot: U32, size: U32) -> T.Tensor: MX.mxw_buf(ar, slot, size)

def nn_row.t(ns: List<&2, U32>, slot: U32, size: U32) -> T.Tensor:
  MX.mxw_reshape(MX.mxw_buf(O.Arena.empty(), slot, size), ns)

def nn_row.shp.of(+t: T.Tensor) -> String:
  MX.mx_show(Maybe.default(&2, List<&2, U32>, nn_shape(t), Nil{}))

def nn_row.shp(m: Maybe<&2, T.Tensor>) -> String:
  match m:
    case Some{t}: nn_row.shp.of(t)
    case None{}: "NONE"

def nn_row.line(nm: String, got: String, want: String) -> IO(Unit):
  IO.print(String.concat([nm, " got=", got, " want=", want]))

# `Tensor.relu` -- elementwise.py:674. `(1, 4, 8, 8)` in, `(1, 4, 8, 8)` out.
def nn_row_relu() -> IO(Unit):
  nn_row.line("relu", nn_row.shp(Some{nn_relu(nn_row.t([1, 4, 8, 8], 0, 256))}), "1,4,8,8")

