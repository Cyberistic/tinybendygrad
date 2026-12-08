import Base
import ./../tensor.bend as T
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../dtype.bend as DT

# `t.detach() - up.to(t.device)` (optim.py:60) and

# (ops.py:853), which is tensor.bend's WALL 2: it builds a BUFFER node plus an

def barg(slot: U32, dt: S.Dt) -> O.ParamArg:
  O.ParamArg{slot, dt, None{}, None{}, S.AGlobal{}, Some{S.D1{0}},
    False{}, None{}, None{}, False{}, None{}, None{}}

def pbuf(+ar: O.Arena, slot: U32, size: U32, dt: S.Dt) -> O.Found:
  O.UOp.new.param(ar, O.OpsBUFFER{}, Some{size}, O.AParam{barg(slot, dt)}, O.TNone{})

# `numel` -- mixin/movement.py:38, `prod(self.shape)`.

def i64_lo(x: H.I64) -> U32:
  match x:
    case H.I64{hi, lo}: lo

def sint_u.of(s: O.Sint) -> U32:
  match s:
    case O.SI{i}: i64_lo(i)
    case O.SU{u}: u

def sint_u(s: O.Sint) -> U32:
  sint_u.of(s)

def numel.go(ds: List<&2, O.Sint>) -> List<&2, U32>:
  match ds:
    case Nil{}: Nil{}
    case d <> t: List.append(&2, U32, [sint_u.of(d)], numel.go(t))

def numel.of(m: Maybe<&2, List<&2, O.Sint>>) -> U32:
  match m:
    case Some{ds}: H.prod_u32(numel.go(ds))
    case None{}: 0

def op_numel(+t: T.Tensor) -> U32:
  numel.of(T.tn_dims(t))

#   params, buffers, device, param_dtype, fused, lr, pos_params   (optim.py:13-22)

type Optim is Data:
  Optim{ar: O.Arena,
    params: List<&2, U32>,          # dedup([x for x in params if x.is_param])
    buffers: List<&2, U32>,         # dedup([x for x in params if not x.is_param])
    device: S.Dev,                  # device or self.params[0].device
    param_dtype: S.Dt,              # to_dtype(getenv("OPTIM_DTYPE", "float32"))
    fused: Bool,
    lr: U32,                        # a Tensor, so a uop index
    pos_params: List<&2, U32>,      # itertools.accumulate(..., initial=0)
    b: List<&2, U32>,               # LARS momentum buffer
    b1: F32, b2: F32, eps: F32, wd: F32,
    adam: Bool,
    b1_t: U32, b2_t: U32,           # shape (1,) float32 each
    m: List<&2, U32>,               # LAMB first moment
    v: List<&2, U32>,               # LAMB second moment
    momentum: F32, ns_steps: U32, ns_coeffs: List<&2, F32>,
    nesterov: Bool, classic: Bool, pre_wd: Bool, tcoef: F32
  }

# THE TWO COMPREHENSIONS. optim.py:13 is

def op_filter.t(x: T.Tensor, +acc: List<&2, U32>) -> List<&2, U32>:
  match x:
    case T.Tensor{ar, uop, True{}, grad}: List.append(&2, U32, acc, [uop])
    case _: acc

def op_filter.f(x: T.Tensor, +acc: List<&2, U32>) -> List<&2, U32>:
  match x:
    case T.Tensor{ar, uop, False{}, grad}: List.append(&2, U32, acc, [uop])
    case _: acc

def op_filter.tgo(xs: List<&2, T.Tensor>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t: op_filter.tgo(t, op_filter.t(x, acc))

def op_filter.fgo(xs: List<&2, T.Tensor>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t: op_filter.fgo(t, op_filter.f(x, acc))

def op_filter.go(want: Bool, +xs: List<&2, T.Tensor>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, want, op_filter.tgo(xs, Nil{}), op_filter.fgo(xs, Nil{}))

def op_filter.of(want: Bool, xs: List<&2, T.Tensor>) -> List<&2, U32>:
  H.dedup_u32(op_filter.go(want, xs))

# (optim.py:22) -- the exclusive prefix sum of the parameter SIZES with the

def op_last.idx(xs: List<&2, U32>) -> Nat:
  Nat.sub(List.length(&2, U32, xs), 1n)

def op_last(+xs: List<&2, U32>) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, xs, op_last.idx(xs)), 0)

def op_acc.push(+acc: List<&2, U32>, x: T.Tensor) -> List<&2, U32>:
  List.append(&2, U32, acc, [U32.add(op_last(acc), op_numel(x))])

def op_acc.go(xs: List<&2, T.Tensor>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t: op_acc.go(t, op_acc.push(acc, x))

def op_acc(params: List<&2, T.Tensor>) -> List<&2, U32>:
  op_acc.go(params, [0])

# `if self.fused: self.pos_params = ...` (optim.py:22) -- the attribute only EXISTS
def op_pos.of(fused: Bool, params: List<&2, T.Tensor>) -> List<&2, U32>:
  match fused:
    case True{}: op_acc(params)
    case False{}: Nil{}

# `if lr < 0: raise ValueError(f"Invalid learning rate: {lr}")` (optim.py:12).

def op_lr_ok(lr: F32) -> Bool:
  Bool.not(F32.is_lt(lr, 0.0))

# `self.param_dtype = to_dtype(getenv("OPTIM_DTYPE", "float32"))` (optim.py:17).

def op_param_dtype(nm: String) -> Maybe<&1, S.Dt>:
  DT.to_dtype(nm)

#    dtype=least_upper_dtype(dtypes.default_float, dtypes.f32))` (optim.py:20).

def op_lr_dtype(default_float: S.Dt) -> S.Dt:
  DT.least_upper_dtypes([default_float, S.single()])

# `_new_optim_param` -- optim.py:24-27. THREE arms, and the arm selector is a

type NewOpt is Data:
  Nz{n: U32}                                  # Tensor.zeros(self.pos_params[-1], ...)
  Nzl{sz: U32}                                # Tensor.zeros_like(t, dtype=...) -- t.shape
  Nzs{sz: U32}                                # Tensor.zeros(t.shape, ...)

def map_nzl(szs: List<&2, U32>) -> List<&2, NewOpt>:
  match szs:
    case Nil{}: Nil{}
    case x <> t: List.append(&2, NewOpt, map_nzl(t), [Nzl{x}])

def map_nzs(szs: List<&2, U32>) -> List<&2, NewOpt>:
  match szs:
    case Nil{}: Nil{}
    case x <> t: List.append(&2, NewOpt, map_nzs(t), [Nzs{x}])

def op_nop.arm(fused: Bool, dev: S.Dev, szs: List<&2, U32>, pp: List<&2, U32>) -> List<&2, NewOpt>:
  match fused dev:
    case True{} _: [Nz{op_last(pp)}]
    case False{} S.Dn{tags}: map_nzl(szs)
    case False{} S.D1{tag}: map_nzs(szs)

def op_numel_u(ar: O.Arena, u: U32) -> U32:
  op_numel(T.tn_wrap_uop(ar, u))

def op_nop.sizes(+ar: O.Arena, xs: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: Nil{}
    case x <> t: List.append(&2, U32, op_nop.sizes(ar, t), [op_numel_u(ar, x)])

def op_nop(o: Optim) -> List<&2, NewOpt>:
  match o:
    case Optim{ar, params, buffers, device, param_dtype, fused, lr, pos_params, b, b1, b2, eps, wd, adam, b1_t, b2_t, m, v, momentum, ns_steps, ns_coeffs, nesterov, classic, pre_wd, tcoef}:
      op_nop.arm(fused, device, op_nop.sizes(ar, params), pos_params)

# `zero_grad` -- optim.py:29-33. `for param in self.params: param.grad = None`.

def op_zg.put(xs: List<&2, T.Tensor>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t: op_zg.put(t, List.append(&2, U32, acc, [T.Tensor.u(T.Tensor.grad_set(x, 0))]))
def op_set_params(o: Optim, ps: List<&2, U32>) -> Optim:
  match o:
    case Optim{ar, params, buffers, device, param_dtype, fused, lr, pos_params, b, b1, b2, eps, wd, adam, b1_t, b2_t, m, v, momentum, ns_steps, ns_coeffs, nesterov, classic, pre_wd, tcoef}:
      Optim{ar, ps, buffers, device, param_dtype, fused, lr, pos_params,
        b, b1, b2, eps, wd, adam, b1_t, b2_t, m, v,
        momentum, ns_steps, ns_coeffs, nesterov, classic, pre_wd, tcoef}

def op_zero_grad.of(+o: Optim, xs: List<&2, T.Tensor>) -> Optim:
  op_set_params(o, op_zg.put(xs, Nil{}))

def op_zg_params(params: List<&2, T.Tensor>) -> List<&2, U32>:
  op_zg.put(params, Nil{})

# `_apply_update` -- optim.py:60, `return t.detach() - up.to(t.device)`.

def op_detach(ar: O.Arena, t: U32) -> T.Tensor:
  T.tn_alu.of(ar, t, O.OpsDETACH{}, Nil{})

def op_ar(+t: T.Tensor) -> O.Arena:
  match t:
    case T.Tensor{ar, uop, is_param, grad}: ar

# `SUB` here; CPython's `sub` (elementwise.py:103) is `a.alu(Ops.ADD, -b)` and `Ops.SUB` is

# `Optimizer.__init__` -- optim.py:11-22, the constructor.

def op_new.of(lrok: Bool, +o: Optim) -> Maybe<&2, Optim>:
  match lrok:
    case False{}: None{}
    case True{}: Some{o}

def op_new(+params: List<&2, T.Tensor>, dev: Maybe<&2, S.Dev>, pdt: Maybe<&1, S.Dt>,
  lr: U32, +fused: Bool, dflt: S.Dt, b: List<&2, U32>,
  mom: F32, nesterov: Bool, classic: Bool, pre_wd: Bool, wd: F32,
  tcoef: F32, ns_steps: U32, ns_coeffs: List<&2, F32>,
  lam: Bool, b1: F32, b2: F32, eps: F32, b1_t: U32, b2_t: U32,
  m: List<&2, U32>, v: List<&2, U32>) -> Maybe<&2, Optim>:
  op_new.of(True{}, Optim{O.Arena.empty(),
    op_filter.of(True{}, params), op_filter.of(False{}, params),
    Maybe.default(&2, S.Dev, dev, S.D1{0}),
    Maybe.default(&1, S.Dt, pdt, op_lr_dtype(dflt)),
    fused, lr, op_pos.of(fused, params),
    b, b1, b2, eps, wd, lam, b1_t, b2_t, m, v,
    mom, ns_steps, ns_coeffs, nesterov, classic, pre_wd, tcoef})

type Upd is Data:
  Upd{updates: List<&2, U32>, extra: List<&2, U32>}

# `OptimizerGroup` -- optim.py:62-71. It does NOT call `super().__init__` (the

def op_group.cat(xs: List<&2, U32>, ys: List<&2, U32>) -> List<&2, U32>:
  H.flatten_u32([xs, ys])

def op_group.of(o: Optim, params: List<&2, U32>, buffers: List<&2, U32>) -> List<&2, U32>:
  op_group.cat(params, buffers)

def op_group.params(o: Optim) -> List<&2, U32>:
  match o:
    case Optim{ar, params, buffers, device, param_dtype, fused, lr, pos_params, b, b1, b2, eps, wd, adam, b1_t, b2_t, m, v, momentum, ns_steps, ns_coeffs, nesterov, classic, pre_wd, tcoef}: params

def op_group.buffers(o: Optim) -> List<&2, U32>:
  match o:
    case Optim{ar, params, buffers, device, param_dtype, fused, lr, pos_params, b, b1, b2, eps, wd, adam, b1_t, b2_t, m, v, momentum, ns_steps, ns_coeffs, nesterov, classic, pre_wd, tcoef}: buffers

def op_group.gather(xs: List<&2, Optim>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t: op_group.gather(t, op_group.cat(op_group.params(x), acc))

def op_group(xs: List<&2, Optim>) -> List<&2, U32>:
  op_group.gather(xs, Nil{})

# `zero_grad` on the GROUP -- optim.py:70, `[o.zero_grad() for o in

def op_grad_zero(u: U32) -> U32:
  T.Tensor.u(T.Tensor.grad_set(T.tn_wrap_uop(O.Arena.empty(), u), 0))

def op_zg_u(xs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t: op_zg_u(t, List.append(&2, U32, acc, [op_grad_zero(x)]))

def op_group.zero_grad(xs: List<&2, Optim>) -> List<&2, U32>:
  op_zg_u(op_group(xs), Nil{})

# `schedule_step` -- optim.py:41-57, the fused arm's SLICE BOUNDS and the return.

# `extra + self.params + self.buffers` (optim.py:57) is a THREE-way concat, so it
def op_sched.ret(+o: Optim, ups: Upd) -> List<&2, U32>:
  match ups:
    case Upd{updates, extra}:
      op_group.cat(extra, op_group.of(o, op_group.params(o), op_group.buffers(o)))

def op_sched.of(training: Bool, +o: Optim, ups: Upd) -> Maybe<&2, List<&2, U32>>:
  match training:
    case False{}: None{}
    case True{}: Some{op_sched.ret(o, ups)}

# `out[0][self.pos_params[i]:self.pos_params[i+1]].reshape(tt.shape)` (optim.py:53)
def op_slice.lo(pp: List<&2, U32>, i: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, pp, i), 0)

def op_slice.hi(pp: List<&2, U32>, i: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, pp, Nat.add(i, 1n)), 0)

# `LARS._step` -- optim.py:109-129, the whole body. EIGHT `if`s in Python and

def op_f32(ar: O.Arena, v: F32) -> T.Tensor:
  T.tn_const(ar, O.CFloat{v})

# A PYTHON SCALAR ON THE LEFT. `tcoef * r1` (optim.py:115) and `self.wd * t.detach()`


# `lhs + rhs` -- elementwise.py:267 `__add__`. both operands are `Tensor`s and the build
def op_add(+a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  T.tn_binop(a, b, O.OpsADD{})

def op_mul.node(ar: O.Arena, a: U32, b: U32) -> T.Tensor:
  T.tn_alu.of(ar, a, O.OpsMUL{}, [b])

# `self * self` -- elementwise.py:575 `square`, and the SAME index twice.
def op_square(ar: O.Arena, +a: U32) -> T.Tensor:
  op_mul.node(ar, a, a)

# `lhs * rhs` -- elementwise.py:125 `__mul__`, the same merge rule as `op_add`. The ORDER
def op_mul_l(+a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  T.tn_binop(a, b, O.OpsMUL{})

# `where(q, x, y)` -- elementwise.py:426, the TERNARY alu: src = (q, x, y) in that order,
def op_where(+q: T.Tensor, +x: T.Tensor, y: F32) -> T.Tensor:
  T.tn_where(q, x, T.tn_const(op_ar(x), O.CFloat{y}))

# `sqrt` -- elementwise.py:480, `self.alu(Ops.SQRT)`. A ZERO-src node, and `op_trust`
def op_sqrt.node(ar: O.Arena, a: U32) -> T.Tensor:
  T.tn_alu.of(ar, a, O.OpsSQRT{}, Nil{})

def op_sqrt(+a: T.Tensor) -> T.Tensor:
  op_sqrt.node(op_ar(a), T.Tensor.u(a))

# `reciprocal` -- elementwise.py:460, `self.alu(Ops.RECIP)`.
def op_recip.node(ar: O.Arena, a: U32) -> T.Tensor:
  T.tn_alu.of(ar, a, O.OpsRECIP{}, Nil{})

def op_recip(+a: T.Tensor) -> T.Tensor:
  op_recip.node(op_ar(a), T.Tensor.u(a))

# `a / b` -- elementwise.py:250, `a.alu(Ops.MUL, b.reciprocal())`. THERE IS NO DIVISION ALU
def op_div_t(+a: T.Tensor, +b: T.Tensor) -> T.Tensor:
  op_mul_l(a, op_recip(b))

def op_div(a: U32, +b: T.Tensor) -> T.Tensor:
  op_div_t(T.tn_wrap_uop(op_ar(b), a), b)

# `x > 0` -- elementwise.py:324, `self._binop(Ops.CMPLT, x, True)`. `_broadcasted`'s
def op_cmplt1(ar: O.Arena, +x: T.Tensor) -> T.Tensor:
  T.tn_binop(T.tn_const(ar, O.CFloat{0.0}), x, O.OpsCMPLT{})

# `-x` -- elementwise.py:261 `__neg__`, `self * -1`. A `MUL` and NOT a `NEG`: `Ops.NEG` is
def op_neg(+a: T.Tensor) -> T.Tensor:
  op_mul_l(a, T.tn_const(op_ar(a), O.CFloat{F32.neg(1.0)}))

# `_apply_update` -- optim.py:60. `ADD(detach, MUL(up, -1))`: `op_neg` is the `-1`
def op_apply(+t: T.Tensor, up: U32) -> T.Tensor:
  op_add(t, op_neg(T.tn_wrap_uop(op_ar(t), up)))

def op_cast.id(m: Maybe<&2, T.Tensor>, d: T.Tensor) -> T.Tensor:
  Maybe.default(&2, T.Tensor, m, d)

def op_cast(+t: T.Tensor, dt: S.Dt) -> T.Tensor:
  op_cast.id(T.tn_cast.of(op_ar(t), Some{T.Tensor.u(t)}, Some{dt}), t)

# `LARS._step` -- optim.py:109-129, in SOURCE ORDER. Eight `if`s in Python and each

# THE SUM HAS NO AXIS (reduce.py:20), so the axis list is EVERY axis, derived from the
def op_ndim.of(m: Maybe<&2, List<&2, O.Sint>>) -> Nat:
  match m:
    case Some{ds}: List.length(&2, O.Sint, ds)
    case None{}: 0n

def op_ndim(t: T.Tensor) -> Nat:
  op_ndim.of(T.tn_dims(t))

def op_axes.push(acc: List<&2, U32>, n: Nat) -> List<&2, U32>:
  List.append(&2, U32, acc, [U32.from_nat(n)])

def op_axes.go(+n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: op_axes.go(p, op_axes.push(acc, n))

def op_axes(n: Nat) -> List<&2, U32>:
  op_axes.go(n, Nil{})

def op_sum.axes(ar: O.Arena, a: U32) -> Nat:
  op_ndim(T.tn_wrap_uop(ar, a))

def op_sum(+ar: O.Arena, +a: U32) -> T.Tensor:
  T.tn_alu.put(T.tn_rop(ar, a, O.OpsADD{}, op_axes(op_sum.axes(ar, a))))

# `r1 = t.detach().square().sum().sqrt()` -- optim.py:113. `square` is elementwise.py:575,
def op_normsq(+a: T.Tensor) -> T.Tensor:
  +s = op_square(op_ar(a), T.Tensor.u(a))
  op_sqrt(op_sum(T.Tensor.ar(s), T.Tensor.u(s)))

def op_normsq_u(+ar: O.Arena, +a: U32) -> T.Tensor:
  op_normsq(T.tn_wrap_uop(ar, a))

# THE FLOAT-ON-THE-LEFT MULTIPLY. `tcoef * r1` (optim.py:115) and
def op_mulf(ar: O.Arena, v: F32, +a: T.Tensor) -> T.Tensor:
  op_mul_l(T.tn_const(ar, O.CFloat{v}), a)

# THE TRUST RATIO, optim.py:115, and it is the only place in this file where the

def op_trust.den(+ar: O.Arena, +r1: T.Tensor, +r2: T.Tensor, wd: F32) -> T.Tensor:
  op_add(r2, op_mulf(ar, wd, r1))

def op_trust.ratio(+ar: O.Arena, +r1: T.Tensor, +r2: T.Tensor, wd: F32, tcoef: F32) -> T.Tensor:
  op_div_t(op_mulf(ar, tcoef, r1), op_trust.den(ar, r1, r2, wd))

def op_trust.inner(+ar: O.Arena, +q: T.Tensor, +r1: T.Tensor, +r2: T.Tensor, wd: F32, tcoef: F32) -> T.Tensor:
  op_where(q, op_trust.ratio(ar, r1, r2, wd, tcoef), 1.0)

def op_trust.else_(+ar: O.Arena, +r1: T.Tensor, +r2: T.Tensor, wd: F32, tcoef: F32) -> T.Tensor:
  op_trust.inner(ar, op_cmplt1(ar, r2), r1, r2, wd, tcoef)

def op_trust.outer(+ar: O.Arena, +q: T.Tensor, +r1: T.Tensor, +r2: T.Tensor, wd: F32, tcoef: F32) -> T.Tensor:
  op_where(q, op_trust.else_(op_ar(q), r1, r2, wd, tcoef), 1.0)

def op_trust.r1(+ar: O.Arena, t: U32) -> T.Tensor:
  op_normsq(op_detach(ar, t))

def op_trust.r2(+ar: O.Arena, g: U32) -> T.Tensor:
  op_normsq_u(ar, g)

def op_trust(+ar: O.Arena, +t: U32, g: U32, wd: F32, tcoef: F32) -> T.Tensor:
  op_trust.outer(ar, op_cmplt1(ar, op_trust.r1(ar, t)),
    op_trust.r1(ar, t), op_trust.r2(ar, g), wd, tcoef)

# `if self.pre_wd and self.wd > 0: g = g + self.wd * t.detach()` -- optim.py:117
def op_prewd(+ar: O.Arena, g: U32, t: U32, wd: F32) -> T.Tensor:
  op_add(T.tn_wrap_uop(ar, g), op_mulf(ar, wd, op_detach(ar, t)))

# `if self.classic: g = g * r * self.lr` -- optim.py:119, and :125 is the same two MULs
def op_lr_mul(+ar: O.Arena, g: U32, +r: T.Tensor, lr: U32) -> T.Tensor:
  op_mul_l(op_mul_l(T.tn_wrap_uop(ar, g), r), T.tn_wrap_uop(ar, lr))

# `self.b[i].assign(self.momentum * self.b[i] + g)` -- optim.py:121. The ASSIGN SPINE is
def op_mom.mix(+ar: O.Arena, +b: U32, g: U32, momentum: F32) -> T.Tensor:
  op_add(op_mulf(ar, momentum, T.tn_wrap_uop(ar, b)), T.tn_wrap_uop(ar, g))

# the assign spine is built on the mix's arena (`T.Tensor.ar(m)`): the ADD grew it, so the
def op_mom(+ar: O.Arena, +b: U32, g: U32, momentum: F32) -> T.Tensor:
  +m = op_mom.mix(ar, b, g, momentum)
  T.tn_alu.put(T.tn_assign_store(T.Tensor.ar(m), b, T.Tensor.u(m)))

# `g = (g + self.momentum * self.b[i]) if self.nesterov else self.b[i]` -- optim.py:122
def op_nesterov(+ar: O.Arena, g: U32, +b: U32, momentum: F32, nesterov: Bool) -> T.Tensor:
  Bool.pick(T.Tensor, nesterov,
    op_add(T.tn_wrap_uop(ar, g), op_mulf(ar, momentum, T.tn_wrap_uop(ar, b))),
    T.tn_wrap_uop(ar, b))

# -- optim.py:127. NOTE the comment at :126: "muon does post momentum weight decay".
def op_postwd(+ar: O.Arena, g: U32, t: U32, lr: U32, wd: F32) -> T.Tensor:
  op_add(T.tn_wrap_uop(ar, g),
    op_mul_l(op_mulf(ar, wd, T.tn_wrap_uop(ar, lr)), op_detach(ar, t)))

# `LAMB._step` -- optim.py:161-179. The structure is LARS's with a different numerator,

def op_1mb(b: F32) -> F32:
  F32.sub(1.0, b)

# `(self.lr * r * up).cast(t.dtype)` -- optim.py:178.
def op_lamb_up(+up: T.Tensor, r: T.Tensor, lr: T.Tensor) -> T.Tensor:
  op_cast(op_mul_l(op_mul_l(lr, r), up), S.single())

# `(self.b1 * self.m[i] + (1.0 - self.b1) * g).cast(self.m[i].dtype)` -- optim.py:167
def op_mstep(+ar: O.Arena, m: U32, g: U32, +b1: F32) -> T.Tensor:
  +a = op_mulf(ar, b1, T.tn_wrap_uop(ar, m))
  op_cast(op_add(a, op_mulf(op_ar(a), op_1mb(b1), T.tn_wrap_uop(op_ar(a), g))), S.single())

# `(self.b2 * self.v[i] + (1.0 - self.b2) * (g * g)).cast(...)` -- optim.py:168, and the
def op_vstep(+ar: O.Arena, v: U32, +g: U32, +b2: F32) -> T.Tensor:
  +a = op_mulf(ar, b2, T.tn_wrap_uop(ar, v))
  +sq = op_square(op_ar(a), g)
  op_cast(op_add(a, op_mulf(op_ar(sq), op_1mb(b2), sq)), S.single())

# `m_hat = self.m[i] / (1.0 - self.b1_t)` -- optim.py:169. `b1_t` is a TENSOR, so the
def op_hat.den(+ar: O.Arena, +t: T.Tensor) -> T.Tensor:
  op_add(T.tn_const(ar, O.CFloat{1.0}), op_neg(t))

def op_hat.num(+ar: O.Arena, bt: U32) -> T.Tensor:
  op_hat.den(ar, T.tn_wrap_uop(ar, bt))

def op_mhat(+ar: O.Arena, m: U32, b1_t: U32) -> T.Tensor:
  op_div_t(T.tn_wrap_uop(ar, m), op_hat.num(ar, b1_t))

def op_vhat(+ar: O.Arena, v: U32, b2_t: U32) -> T.Tensor:
  op_div_t(T.tn_wrap_uop(ar, v), op_hat.num(ar, b2_t))


# --- the printers, and they are ABOVE every row that uses them ----------------

