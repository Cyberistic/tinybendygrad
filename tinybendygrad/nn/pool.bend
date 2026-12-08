import Base
import ./../tensor.bend as T
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../mixin/op.bend as MO
import ./../mixin/movement.bend as MX
import ./../mixin/creation.bend as CR
import ./../mixin/elementwise.bend as E
import ./../extra/datasets/__init__.bend as D

# ops: THERE IS NO POOL OP, UPSTREAM OR HERE. `tinygrad/uop/__init__.py:13-97`
def pool_sh(a: List<&2, U32>, b: List<&2, U32>) -> List<&2, U32>: List.concat(&2, U32, [a, b])

def pool_prod.go(ds: List<&2, U32>, acc: U32) -> U32:
  List.foldl(~&2, ~U32, ~U32, (a: U32) => (d: U32) => U32.mul(a, d), ds, acc)

# through every reshape as its `noop` (movement.py:618), and `i k s d` are the

type W4 is Data:
  W4{b0: U32, b1: U32, i0: U32, i1: U32, k0: U32, k1: U32, s0: U32, s1: U32, d0: U32, d1: U32}

def W4.b0(q: W4) -> U32:
  match q:
    case W4{b0, b1, i0, i1, k0, k1, s0, s1, d0, d1}: b0
def W4.b1(q: W4) -> U32:
  match q:
    case W4{b0, b1, i0, i1, k0, k1, s0, s1, d0, d1}: b1
def W4.i0(q: W4) -> U32:
  match q:
    case W4{b0, b1, i0, i1, k0, k1, s0, s1, d0, d1}: i0
def W4.i1(q: W4) -> U32:
  match q:
    case W4{b0, b1, i0, i1, k0, k1, s0, s1, d0, d1}: i1
def W4.k0(q: W4) -> U32:
  match q:
    case W4{b0, b1, i0, i1, k0, k1, s0, s1, d0, d1}: k0
def W4.k1(q: W4) -> U32:
  match q:
    case W4{b0, b1, i0, i1, k0, k1, s0, s1, d0, d1}: k1
def W4.s0(q: W4) -> U32:
  match q:
    case W4{b0, b1, i0, i1, k0, k1, s0, s1, d0, d1}: s0
def W4.s1(q: W4) -> U32:
  match q:
    case W4{b0, b1, i0, i1, k0, k1, s0, s1, d0, d1}: s1
def W4.d0(q: W4) -> U32:
  match q:
    case W4{b0, b1, i0, i1, k0, k1, s0, s1, d0, d1}: d0
def W4.d1(q: W4) -> U32:
  match q:
    case W4{b0, b1, i0, i1, k0, k1, s0, s1, d0, d1}: d1

# o_ = [ceildiv(i - d*(k-1), s)]                                     movement.py:620
def W4.o0(+q: W4) -> U32:
  H.ceildiv_u32(U32.sub(W4.i0(q), U32.mul(W4.d0(q), U32.sub(W4.k0(q), 1))), W4.s0(q))
def W4.o1(+q: W4) -> U32:
  H.ceildiv_u32(U32.sub(W4.i1(q), U32.mul(W4.d1(q), U32.sub(W4.k1(q), 1))), W4.s1(q))

# shrink for stride is possible"                                  movement.py:621-622
def W4.f0(+q: W4) -> U32:
  U32.max(1, H.ceildiv_u32(U32.sub(U32.mul(W4.o0(q), W4.s0(q)), W4.d0(q)), W4.i0(q)))
def W4.f1(+q: W4) -> U32:
  U32.max(1, H.ceildiv_u32(U32.sub(U32.mul(W4.o1(q), W4.s1(q)), W4.d1(q)), W4.i1(q)))

# sz = k*(i*f + d) -- the size the axis is shrunk to            movement.py:626
def W4.sz0(+q: W4) -> U32:
  U32.mul(W4.k0(q), U32.add(U32.mul(W4.i0(q), W4.f0(q)), W4.d0(q)))
def W4.sz1(+q: W4) -> U32:
  U32.mul(W4.k1(q), U32.add(U32.mul(W4.i1(q), W4.f1(q)), W4.d1(q)))

#                                                               movement.py:623-624
def W4.kk0(+q: W4) -> U32:
  H.ceildiv_u32(U32.mul(W4.k0(q), U32.add(U32.mul(W4.i0(q), W4.f0(q)), W4.d0(q))), W4.i0(q))
def W4.kk1(+q: W4) -> U32:
  H.ceildiv_u32(U32.mul(W4.k1(q), U32.add(U32.mul(W4.i1(q), W4.f1(q)), W4.d1(q))), W4.i1(q))

# `noop` -- movement.py:618 `noop = [None] * (self.ndim - len(k_))`
def W4.lead(+q: W4) -> List<&2, U32>: [W4.b0(q), W4.b1(q)]

def W4.lift(+q: W4) -> List<&2, U32>:
  [W4.b0(q), W4.b1(q), 1, W4.i0(q), 1, W4.i1(q)]
def W4.tiled(+q: W4) -> List<&2, U32>:
  [W4.b0(q), W4.b1(q), W4.kk0(q), W4.i0(q), W4.kk1(q), W4.i1(q)]
def W4.jn(+q: W4) -> List<&2, U32>:
  [W4.b0(q), W4.b1(q), U32.mul(W4.kk0(q), W4.i0(q)), U32.mul(W4.kk1(q), W4.i1(q))]

# `noop ++ [k*(i*f+d)]` -- the SHRINK sizes                     movement.py:626
def W4.szp(+q: W4) -> List<&2, U32>:
  pool_sh(W4.lead(q), [W4.sz0(q), W4.sz1(q)])

# `noop ++ flatten((k, i*f+d))`                                  movement.py:627
def W4.kz(+q: W4) -> List<&2, U32>: [W4.k0(q), W4.sz0(q), W4.k1(q), W4.sz1(q)]

# `noop ++ flatten((k, o*s))` and `noop ++ flatten((k, o, s))`   movement.py:629
def W4.os(+q: W4) -> List<&2, U32>:
  pool_sh(W4.lead(q), [W4.k0(q), U32.mul(W4.o0(q), W4.s0(q)), W4.k1(q), U32.mul(W4.o1(q), W4.s1(q))])
def W4.kos(+q: W4) -> List<&2, U32>:
  [W4.k0(q), W4.o0(q), W4.s0(q), W4.k1(q), W4.o1(q), W4.s1(q)]

# `noop ++ flatten((k, o, 1))` and `noop ++ flatten((k, o))`    movement.py:630
def W4.ko1(+q: W4) -> List<&2, U32>:
  pool_sh(W4.lead(q), [W4.k0(q), W4.o0(q), 1, W4.k1(q), W4.o1(q), 1])
def W4.ko(+q: W4) -> List<&2, U32>: [W4.k0(q), W4.o0(q), W4.k1(q), W4.o1(q)]

# movement.py:632 `x.permute(*range(len(noop)), *[len(noop) + i*2 + 1 for i in
def W4.perm(+q: W4) -> List<&2, U32>: [0, 1, 3, 5, 2, 4]

# `_pool` (movement.py:614-632), TWO SPATIAL AXES, in upstream's own order.
def pool_rep.rp(+t: T.Tensor, +q: W4) -> T.Tensor:
  CR.cr_expand(MX.mxw_reshape(t, W4.lift(q)), W4.tiled(q))
def pool_rep.put(+x: T.Tensor, +q: W4) -> T.Tensor: MX.mxw_reshape(x, W4.jn(q))
def pool_rep(+t: T.Tensor, +q: W4) -> T.Tensor: pool_rep.put(pool_rep.rp(t, q), q)

# movement.py:626  x = x.shrink_to(noop ++ [k*(i*f+d)])
def pool_shr(+t: T.Tensor, +q: W4) -> T.Tensor: MX.mxw_shrink(t, [0, 0, 0, 0], W4.szp(q))

# movement.py:627  x = x.reshape(noop ++ flatten((k, i*f+d)))
def pool_resh0(+t: T.Tensor, +q: W4) -> T.Tensor:
  MX.mxw_reshape(t, pool_sh(W4.lead(q), W4.kz(q)))

# movement.py:629  x = x.shrink_to(noop ++ flatten((k, o*s))).reshape(...)
def pool_str(+t: T.Tensor, +q: W4) -> T.Tensor: MX.mxw_shrink(t, [0, 0, 0, 0], W4.os(q))
def pool_resh1(+t: T.Tensor, +q: W4) -> T.Tensor:
  MX.mxw_reshape(t, pool_sh(W4.lead(q), W4.kos(q)))

# movement.py:630  x = x.shrink_to(noop ++ flatten((k, o, 1))).reshape(...)
def pool_kd(+t: T.Tensor, +q: W4) -> T.Tensor: MX.mxw_shrink(t, [0, 0, 0, 0, 0, 0], W4.ko1(q))
def pool_resh2(+t: T.Tensor, +q: W4) -> T.Tensor:
  MX.mxw_reshape(t, pool_sh(W4.lead(q), W4.ko(q)))

# movement.py:632  the PERMUTE that moves the reduce axes to the end
def pool_perm(+t: T.Tensor, +q: W4) -> T.Tensor: MX.mxw_permute(t, W4.perm(q))

# movement.py:629-630 folded into two defs so the chain is READABLE, and that is
def pool_nd.mid(+t: T.Tensor, +q: W4) -> T.Tensor:
  pool_resh1(pool_str(pool_resh0(pool_shr(pool_rep(t, q), q), q), q), q)
def pool_nd(+t: T.Tensor, +q: W4) -> T.Tensor:
  pool_perm(pool_resh2(pool_kd(pool_nd.mid(t, q), q), q), q)

# `max_pool2d` (mixin/op.py:1333-1376), THE UNPADDED ARM.

def pool_maxpool(+t: T.Tensor, +q: W4) -> T.Tensor: MO.mo_max(False{}, pool_nd(t, q), [4, 5])

# `avg_pool2d` (mixin/op.py:1285-1331), THE `not count_include_pad and not

def pool_avgpool(+t: T.Tensor, +q: W4) -> T.Tensor: MO.mo_mean(False{}, pool_nd(t, q), [4, 5])

# cannot express because its `kk`/`sz` arithmetic (movement.py:623-627) is

type AP is Data:
  AP{b0: U32, b1: U32, i0: U32, i1: U32, o0: U32, o1: U32}

def A.b0(q: AP) -> U32:
  match q:
    case AP{b0, b1, i0, i1, o0, o1}: b0
def A.b1(q: AP) -> U32:
  match q:
    case AP{b0, b1, i0, i1, o0, o1}: b1
def A.i0(q: AP) -> U32:
  match q:
    case AP{b0, b1, i0, i1, o0, o1}: i0
def A.i1(q: AP) -> U32:
  match q:
    case AP{b0, b1, i0, i1, o0, o1}: i1
def A.o0(q: AP) -> U32:
  match q:
    case AP{b0, b1, i0, i1, o0, o1}: o0
def A.o1(q: AP) -> U32:
  match q:
    case AP{b0, b1, i0, i1, o0, o1}: o1
def AP.win(+q: AP) -> List<&2, U32>:
  [A.b0(q), A.b1(q), A.o0(q), U32.div(A.i0(q), A.o0(q)), A.o1(q), U32.div(A.i1(q), A.o1(q))]

def pool_adaptive_avg(+t: T.Tensor, +q: AP) -> T.Tensor:
  MO.mo_mean(False{}, MX.mxw_reshape(t, AP.win(q)), [3, 5])

# ResNet classifier applies. NOT `tinygrad/helpers.py:53`'s list comprehension,

def pool_flatten(+t: T.Tensor, +b0: U32, +rest: U32) -> T.Tensor:
  MX.mxw_reshape(t, [b0, rest])

def pool_flatten_prod(+ds: List<&2, U32>) -> U32: pool_prod.go(List.drop(&2, U32, ds, 1n), 1)

def pool_head.of(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{s}: s
    case _: 0
def pool_head(+ds: List<&2, U32>) -> U32: pool_head.of(List.get(&2, U32, ds, 0n))

# `Tensor.batchnorm` (mixin/op.py:1678-1698) -- op.py:1693-1698 IS:

type BN is Data:
  BN{c: U32, h: U32, w: U32}

# op.py:1694 `shape = tuple(s if ax in axis_ else 1 for ax, s in
def BN.sh(+q: BN) -> List<&2, U32>:
  match q:
    case BN{c, h, w}: [1, c, 1, 1]

# op.py:1695  x = self - mean.reshape(shape)
def pool_bn.cen(+x: T.Tensor, +m: T.Tensor, +q: BN) -> T.Tensor:
  MO.mo_sub(x, MX.mxw_reshape(m, BN.sh(q)))
# op.py:1696  if weight is not None: x = x * weight.reshape(shape)
def pool_bn.wt(+x: T.Tensor, +w: T.Tensor, +q: BN) -> T.Tensor:
  MO.mo_mul(x, MX.mxw_reshape(w, BN.sh(q)))
# op.py:1697  ret = x.mul(invstd.reshape(shape) if len(invstd.shape) == len(axis_) else invstd)
def pool_bn.iv(+x: T.Tensor, +v: T.Tensor, +q: BN) -> T.Tensor:
  MO.mo_mul(x, MX.mxw_reshape(v, BN.sh(q)))
# op.py:1698  return (ret + bias.reshape(shape)) if bias is not None else ret
def pool_bn.bi(+x: T.Tensor, +b: T.Tensor, +q: BN) -> T.Tensor:
  MO.mo_add(x, MX.mxw_reshape(b, BN.sh(q)))

def pool_bn(+x: T.Tensor, +w: T.Tensor, +b: T.Tensor, +m: T.Tensor, +iv: T.Tensor, +q: BN) -> T.Tensor:
  pool_bn.bi(pool_bn.iv(pool_bn.wt(pool_bn.cen(x, m, q), w, q), iv, q), b, q)

# `batch_var.add(self.eps).rsqrt()` (nn/__init__.py:59). `mo_rsqrt` IS NOT A DEF
def pool_rsqrt(+t: T.Tensor) -> T.Tensor: MO.mo_recip(E.ew_sqrt(t))

# `calc_stats` (nn/__init__.py:41-50) -- the two means and the centred square
def pool_bn_stats.mean(+x: T.Tensor, +axis: List<&2, U32>) -> T.Tensor: MO.mo_mean(False{}, x, axis)
def pool_bn_stats.cen(+x: T.Tensor, +m: T.Tensor, +axis: List<&2, U32>) -> T.Tensor:
  MO.mo_mean(False{}, MO.mo_mul(MO.mo_sub(x, m), MO.mo_sub(x, m)), axis)


def pool_sh_str.go(ds: List<&2, U32>, acc: String) -> String:
  List.foldl(~&2, ~U32, ~String, (a: String) => (d: U32) => String.concat([a, "(", U32.show(d), ")"]), ds, acc)
def pool_shape(nm: String, +t: T.Tensor) -> IO(Unit):
  IO.print(String.concat([nm, "=", pool_sh_str.go(MX.mxw_dims_of(T.Tensor.ar(t), T.Tensor.u(t)), "")]))
def pool_shs(nm: String, ds: List<&2, U32>) -> IO(Unit):
  IO.print(String.concat([nm, "=", pool_sh_str.go(ds, "")]))

# trailing axes produces. It is `W4.ko(q)` (movement.py:630) with the window axes
def W4.out(+q: W4) -> List<&2, U32>:
  pool_sh(W4.lead(q), [W4.o0(q), W4.o1(q)])

# `[b0, b1, o0, o1]` for adaptive pooling, same reasoning.
def A.out(+q: AP) -> List<&2, U32>:
  [A.b0(q), A.b1(q), A.o0(q), A.o1(q)]

