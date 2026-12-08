# which is ALSO `UOp.empty` / `UOp.empty_like` / `UOp.const_like` (ops.py:572 symbol=const_like, :603,

# `arange` tinygrad/mixin/op.py:166, `eye` tinygrad/mixin/op.py:215,

#   W1 mixin/creation.py:23 symbol=empty `empty` -- `canonicalize_device` is `tinygrad/device.py`,

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../dtype.bend as DT
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../tensor.bend as T
import ./dtype.bend as D
import ./op.bend as MO
import ./movement.bend as MX

# THE CONST HELPERS -- `dtypes.from_py` (dtype.py:100) and `UOp.const` (ops.py:632).
def cr_from_py(v: O.Const) -> S.Dt:
  match v:
    case O.CInvalid{}: S.boolean()
    case O.CBool{b}:   S.boolean()
    case O.CFloat{f}:  S.weakfloat()
    case _:            S.weakint()

# and one EXPAND: ops.py's CONST arm is `(self.val, self.val)` (ops.py:1160) and the
def cr_bounds(v: O.Const) -> Maybe<&1, H.I64>:
  match v:
    case O.CInt{i}: Some{i}
    case _:         None{}

# `DTypeMixin.cast` -- dtype.py:36, `self if self.dtype == (dt := to_dtype(dtype)) else
def cr_cast(same: Bool, +t: T.Tensor, +dt: S.Dt) -> T.Tensor:
  match same:
    case True{}: t
    case _: +f = O.UOp.new(T.Tensor.ar(t), O.OpsCAST{}, [T.Tensor.u(t)], O.ADt{dt}, O.TNone{})
             T.tn_new(O.Found.ar(f), O.Found.i(f))

# ops.py:630 `if dtype is None or b is Invalid: dtype = dtypes.from_py(b)`. `dt` here is an
def cr_cast_dt.of(isinv: Bool, dt: S.Dt) -> S.Dt:
  match isinv:
    case True{}: cr_from_py(O.CInvalid{})
    case _:       dt

def cr_cast_dt(isinv: Bool, dt: S.Dt) -> S.Dt: cr_cast_dt.of(isinv, dt)

# `DType.const` -- dtype.py:79-84 -- for the FLOAT arm. `truncate.get(self, float)`

def cr_const_of.trunc(dt: S.Dt, v: O.Const) -> O.Const:
  match v:
    case O.CFloat{f}: O.CFloat{DT.truncate_float(dt, f)}
    case _: v

# `UOp.const` -- ops.py:632-638, `UOp(Ops.CONST, arg=dtype.const(b), src=()).cast(dtype)`.
def cr_const_of(+ar: O.Arena, +v: O.Const, +dt: S.Dt) -> T.Tensor:
  +v2 = cr_const_of.trunc(dt, v)
  +c0 = cr_from_py(v2)
  +de = cr_cast_dt(F.is_cinvalid.val(v), dt)
  cr_cast(D.md_dt_eq(c0, de), T.tn_const(ar, v2), de)

# `shape_to_shape_arg`'s `UOp.const(x)` per dim (tinygrad/uop/ops.py:105). `T.tn_mop`'s `ADims{ds}`
def cr_cdims.go(ds: List<&2, U32>, acc: List<&2, O.Const>) -> List<&2, O.Const>:
  List.foldl(~&2, ~U32, ~List<&2, O.Const>, (a: List<&2, O.Const>) => (d: U32) => List.append(&2, O.Const, a, [MO.mo_ki(d)]), ds, acc)

def cr_cdims(ds: List<&2, U32>) -> List<&2, O.Const>: cr_cdims.go(ds, Nil{})

# `UOp._mop(Ops.RESHAPE|Ops.EXPAND, arg)` -- ops.py:826-827 + :835 -- for the ONE arg
def cr_mop(+t: T.Tensor, +op: O.Op, ds: List<&2, U32>) -> T.Tensor:
  T.tn_alu.put(T.tn_mop(T.Tensor.ar(t), T.Tensor.u(t), op, T.ADims{cr_cdims(ds)}))

# THE TABLE IS IN `.agents/slop/tables/mixin-creation-320.md` -- `expand` -- movement.py:149 -- for `full`'s 0-dim source; see the header's W4 for the
def cr_expand(+t: T.Tensor, ds: List<&2, U32>) -> T.Tensor: MX.mxw_bcast(t, ds)

# `ret._uop.after(ret._uop.store(val._uop))` -- creation.py:87. `store` is
def cr_after(+r: T.Tensor, +v: T.Tensor) -> T.Tensor:
  +s = O.UOp.new(T.Tensor.ar(r), O.OpsSTORE{}, [T.Tensor.u(r), T.Tensor.u(v)], O.ANone{}, O.TNone{})
  T.tn_alu.put(O.UOp.new(O.Found.ar(s), O.OpsAFTER{}, [T.Tensor.u(r), O.Found.i(s)], O.ANone{}, O.TNone{}))

# creation.py:12 `const` is a `raise NotImplementedError` and is NOT a def here; see
def cr_alloc.arg(slot: U32, +dt: S.Dt, dev: S.Dev) -> O.ParamArg:
  O.ParamArg{slot, dt, None{}, None{}, S.AGlobal{}, Some{dev},
    False{}, None{}, None{}, True{}, None{}, None{}}

# `next(UOp.unique_num)` -- ops.py:1191 -- is a MONOTONE counter of ALLOCATIONS, and
def cr_slot.is_alloc(op: O.Op) -> Bool:
  match op:
    case O.OpsALLOC{}: True{}
    case O.OpsBUFFER{}: True{}
    case _: False{}

def cr_slot.count(+ns: List<&2, O.Node>, acc: U32) -> U32:
  match ns:
    case Nil{}: acc
    case n <> t:
      cr_slot.count(t, U32.add(acc, Bool.pick(U32, cr_slot.is_alloc(O.Node.op(n)), 1, 0)))

def cr_slot(+ar: O.Arena) -> U32: cr_slot.count(O.Arena.rev(ar), 0)

# `next(UOp.unique_num)` -- ops.py:1191 -- is a MONOTONE slot counter that "must never be
def cr_alloc(+ar: O.Arena, +dt: S.Dt, size: U32, dev: S.Dev) -> T.Tensor:
  T.tn_alu.put(O.UOp.new.param(ar, O.OpsALLOC{}, Some{size}, O.AParam{cr_alloc.arg(cr_slot(ar), dt, dev)}, O.TNone{}))

# `ret.shape == self.shape` for the `reshape(max_shape)` of creation.py:42, where
def cr_resh.same.of(ds: List<&2, U32>, size: U32) -> Bool:
  match ds:
    case Nil{}: False{}
    case d <> t: Bool.and(U32.is_eq(d, size), List.is_empty(&2, U32, t))

def cr_resh.same(+ds: List<&2, U32>, size: U32) -> Bool: cr_resh.same.of(ds, size)

# `u.reshape(max_shape).shrink_to(new_shape)` -- creation.py:42 -- and the SECOND HALF
def cr_resh(keep: Bool, +t: T.Tensor, ds: List<&2, U32>) -> T.Tensor:
  match keep:
    case True{}: t
    case _: cr_mop(t, O.OpsRESHAPE{}, ds)

# `empty` -- creation.py:23-43. `dt` is ALREADY `to_dtype(dtype) if dtype is not None
def cr_empty(+ar: O.Arena, dt: Maybe<&1, S.Dt>, +ds: List<&2, U32>, dev: S.Dev) -> T.Tensor:
  +a = cr_alloc(ar, Maybe.default(&1, S.Dt, dt, S.void()), H.prod_u32(ds), dev)
  cr_resh(cr_resh.same(ds, H.prod_u32(ds)), a, ds)

# creation.py:14 `const_like`.
def cr_const_like.of(nz: Bool, +c: T.Tensor, ds: List<&2, U32>) -> T.Tensor:
  match nz:
    case True{}: cr_expand(c, ds)
    case _: c

def cr_const_like(nz: Bool, +ar: O.Arena, +v: O.Const, +dt: S.Dt, +ds: List<&2, U32>) -> T.Tensor:
  cr_const_like.of(nz, cr_const_of(ar, v, dt), ds)

# creation.py:45 `empty_like`.
def cr_committed.of(given: Bool, +dt: S.Dt, +self_dt: S.Dt, m: Maybe<&1, H.I64>, m2: Maybe<&1, H.I64>) -> Maybe<&1, S.Dt>:
  match given:
    case True{}: Some{dt}
    case _:      D.commit_dtype(self_dt, m, m2, S.int32())

def cr_committed(given: Bool, +dt: S.Dt, +self_dt: S.Dt, m: Maybe<&1, H.I64>, m2: Maybe<&1, H.I64>) -> Maybe<&1, S.Dt>:
  cr_committed.of(given, dt, self_dt, m, m2)

# `self._uop.empty_like(dtype, device)` -- creation.py:50, which is ops.py:864-869:
def cr_empty_like(+ar: O.Arena, given: Bool, +dt: S.Dt, +self_dt: S.Dt, m: Maybe<&1, H.I64>, m2: Maybe<&1, H.I64>, +ds: List<&2, U32>, dev: S.Dev) -> T.Tensor:
  cr_empty(ar, cr_committed.of(given, dt, self_dt, m, m2), ds, dev)

# creation.py:64 `full`. IT IS BEFORE `invalids` IN PYTHON AND AFTER IT HERE, and

def cr_full.of(buf: Bool, +val: T.Tensor, +e: T.Tensor) -> T.Tensor:
  match buf:
    case True{}: cr_after(e, val)
    case _: val

# `full` -- creation.py:64-87, the def the CE loss and every `zeros`/`ones` are built
def cr_full(buf: Bool, +ar: O.Arena, +v: O.Const, +dt: S.Dt, +ds: List<&2, U32>, dev: S.Dev) -> T.Tensor:
  +c0 = cr_from_py(v)
  +val = cr_expand(cr_const_of(ar, v, dt), ds)
  cr_full.of(buf, val, cr_empty_like(T.Tensor.ar(val), Bool.not(D.md_weak(dt)), dt, c0,
    cr_bounds(v), cr_bounds(v), ds, dev))

# `cls.full(argfix(*shape), Invalid, dtype=dtype, device=device)` -- creation.py:61 --
def cr_invalids(+ar: O.Arena, +ds: List<&2, U32>, dev: S.Dev) -> T.Tensor:
  cr_full(True{}, ar, O.CInvalid{}, S.boolean(), ds, dev)

# creation.py:89 `full_like`, creation.py:108 `zeros`, :124 `zeros_like`, :138 `ones`,
def cr_full_like(+ar: O.Arena, +v: O.Const, +dt: S.Dt, buf: Bool, +ds: List<&2, U32>, dev: S.Dev) -> T.Tensor:
  cr_full(buf, ar, v, dt, ds, dev)

# `cls.full(argfix(*shape), 0.0, kwargs)` -- creation.py:122.
def cr_zeros(+ar: O.Arena, v: O.Const, +dt: S.Dt, +ds: List<&2, U32>, dev: S.Dev) -> T.Tensor:
  cr_full(True{}, ar, v, dt, ds, dev)

# `self.full_like(0, kwargs)` -- creation.py:135. `dtype or self.dtype` with `dtype`
def cr_cval0.f(isfloat: Bool) -> O.Const:
  match isfloat:
    case True{}: O.CFloat{0.0}
    case _: MO.mo_ki(0)

def cr_cval0(isbool: Bool, isfloat: Bool) -> O.Const:
  match isbool:
    case True{}: O.CBool{False{}}
    case _: cr_cval0.f(isfloat)

def cr_cval1.f(isfloat: Bool) -> O.Const:
  match isfloat:
    case True{}: O.CFloat{1.0}
    case _: MO.mo_ki(1)

def cr_cval1(isbool: Bool, isfloat: Bool) -> O.Const:
  match isbool:
    case True{}: O.CBool{True{}}
    case _: cr_cval1.f(isfloat)

def cr_zeros_like(+ar: O.Arena, +self_dt: S.Dt, +ds: List<&2, U32>, dev: S.Dev) -> T.Tensor:
  +ib = S.Dt.is_bool(self_dt)
  +if_ = S.Dt.is_float(self_dt)
  cr_full_like(ar, cr_cval0(ib, if_), self_dt, True{}, ds, dev)

# `cls.full(argfix(*shape), 1.0, kwargs)` -- creation.py:152.
def cr_ones(+ar: O.Arena, v: O.Const, +dt: S.Dt, +ds: List<&2, U32>, dev: S.Dev) -> T.Tensor:
  cr_full(True{}, ar, v, dt, ds, dev)

# `self.full_like(1, kwargs)` -- creation.py:165.
def cr_ones_like(+ar: O.Arena, +self_dt: S.Dt, +ds: List<&2, U32>, dev: S.Dev) -> T.Tensor:
  +ib = S.Dt.is_bool(self_dt)
  +if_ = S.Dt.is_float(self_dt)
  cr_full_like(ar, cr_cval1(ib, if_), self_dt, True{}, ds, dev)

type CU is Data:
  CU{u: U32}

def CU.u(c: CU) -> U32:
  match c:
    case CU{u}: u

def cr_srcops.go(+ar: O.Arena, xs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}:  acc
    case v <> t: cr_srcops.go(ar, t, List.append(&2, String, acc, [O.Ops.name.of(O.Node.op(O.Arena.node(ar, v)))]))

def cr_srcops.of(+ar: O.Arena, u: U32) -> String:
  String.join(cr_srcops.go(ar, O.Node.src(O.Arena.node(ar, u)), Nil{}), "|")

def cr_srcops(+ar: O.Arena, u: U32) -> String: cr_srcops.of(ar, u)

def cr_dims.go(ds: List<&2, O.Sint>, acc: List<&2, String>) -> List<&2, String>:
  List.foldl(~&2, ~O.Sint, ~List<&2, String>, (a: List<&2, String>) => (d: O.Sint) => List.append(&2, String, a, [U32.show(MO.mo_dim_u32(d))]), ds, acc)

def cr_dims(ds: List<&2, O.Sint>) -> String: String.concat(["(", String.join(cr_dims.go(ds, Nil{}), ","), ")"])

def cr_one.of(ar: O.Arena, nm: String, n: String) -> String: String.concat([nm, "/", n])

def cr_one(+ar: O.Arena, +c: CU) -> String:
  cr_one.of(ar, O.Ops.name.of(O.Node.op(O.Arena.node(ar, CU.u(c)))), U32.show(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, CU.u(c)))))))

def cr_topo.go(xs: List<&2, U32>, +ar: O.Arena, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}:  acc
    case u <> t: cr_topo.go(t, ar, List.append(&2, String, acc, [cr_one(ar, CU{u})]))

def cr_topo(xs: List<&2, U32>, +ar: O.Arena) -> String:
  String.join(cr_topo.go(xs, ar, Nil{}), " ")

def cr_g.of(nm: String, +ar: O.Arena, +c: CU, +xs: List<&2, U32>) -> IO(Unit):
  IO.print(String.concat([nm, "=", U32.show(U32.from_nat(List.length(&2, U32, xs))), " op=",
    O.Ops.name.of(O.Node.op(O.Arena.node(ar, CU.u(c)))), " nsrc=", U32.show(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, CU.u(c)))))),
    " srcops=", cr_srcops(ar, CU.u(c)), " topo=", cr_topo(xs, ar)]))

def cr_d_root.of(+ar: O.Arena, +c: CU, after: Bool) -> CU:
  match after:
    case True{}: CU{Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, CU.u(c))), U32.to_nat(0)), 0)}
    case _: c

def cr_d_root(+ar: O.Arena, +c: CU) -> CU:
  cr_d_root.of(ar, c, O.eq_op(O.Node.op(O.Arena.node(ar, CU.u(c))), O.OpsAFTER{}))

def cr_d.put(nm: String, sh: String, dt: String) -> IO(Unit):
  IO.print(String.concat([nm, "=shape=", sh, " dtype=", dt]))

def cr_d.of(nm: String, +ar: O.Arena, +c: CU) -> IO(Unit):
  cr_d.put(nm, cr_dims(MO.mo_dims(F.folded(ar), CU.u(cr_d_root(ar, c)))),
    T.dt_name(T.tn_repr.dt(T.tn_new(ar, CU.u(cr_d_root(ar, c))))))

def cr_t_root.of(+ar: O.Arena, +c: CU, after: Bool, exp: Bool) -> CU:
  match after exp:
    case True{}  _       : CU{Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, CU.u(c))), U32.to_nat(0)), 0)}
    case False{} True{}  : CU{Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, CU.u(c))), U32.to_nat(0)), 0)}
    case False{} False{} : c

def cr_t_root(+ar: O.Arena, +c: CU) -> CU:
  cr_t_root.of(ar, c, O.eq_op(O.Node.op(O.Arena.node(ar, CU.u(c))), O.OpsAFTER{}),
    O.eq_op(O.Node.op(O.Arena.node(ar, CU.u(c))), O.OpsEXPAND{}))

def cr_t.of(nm: String, +ar: O.Arena, +c: CU) -> IO(Unit):
  IO.print(String.concat([nm, "=dtype=", T.dt_name(T.tn_repr.dt(T.tn_new(ar, CU.u(cr_t_root(ar, c)))))]))

def cr_row.of(+nm: String, +ar: O.Arena, +c: CU, +xs: List<&2, U32>) -> IO(Unit):
  do IO<Unit>:
    cr_g.of(String.concat([nm, "_g"]), ar, c, xs)
    cr_d.of(String.concat([nm, "_d"]), ar, c)

def cr_row(nm: String, +t: T.Tensor) -> IO(Unit):
  cr_row.of(nm, T.Tensor.ar(t), CU{T.Tensor.u(t)},
    O.UOp.toposort(O.Arena.budget(T.Tensor.ar(t)), T.Tensor.ar(t), T.Tensor.u(t)))

def cr_rowt.of(+nm: String, +ar: O.Arena, +c: CU, +xs: List<&2, U32>) -> IO(Unit):
  do IO<Unit>:
    cr_g.of(String.concat([nm, "_g"]), ar, c, xs)
    cr_t.of(String.concat([nm, "_t"]), ar, c)

def cr_rowt(nm: String, +t: T.Tensor) -> IO(Unit):
  cr_rowt.of(nm, T.Tensor.ar(t), CU{T.Tensor.u(t)},
    O.UOp.toposort(O.Arena.budget(T.Tensor.ar(t)), T.Tensor.ar(t), T.Tensor.u(t)))


def cr_in.go(+ar: O.Arena, +c: CU, xs: List<&2, U32>) -> Bool:
  match xs:
    case Nil{}:  False{}
    case v <> t: Bool.or(U32.is_eq(CU.u(c), v), cr_in.go(ar, c, t))

def cr_in(+ar: O.Arena, u: U32, xs: List<&2, U32>) -> Bool: cr_in.go(ar, CU{u}, xs)

def cr_new.go(+ar: O.Arena, +c: CU, xs: List<&2, U32>, +a: List<&2, U32>, acc: U32) -> U32:
  match xs:
    case Nil{}: acc
    case u <> t: cr_new.go(ar, c, t, a, U32.add(acc, Bool.pick(U32, Bool.not(cr_in(ar, u, a)), 1, 0)))

def cr_new(+ar: O.Arena, +b: T.Tensor, +a: T.Tensor) -> U32:
  cr_new.go(T.Tensor.ar(b), CU{T.Tensor.u(b)},
    O.UOp.toposort(O.Arena.budget(T.Tensor.ar(b)), T.Tensor.ar(b), T.Tensor.u(b)),
    O.UOp.toposort(O.Arena.budget(T.Tensor.ar(a)), T.Tensor.ar(a), T.Tensor.u(a)), 0)

def cr_store_val.of(+ar: O.Arena, c: CU) -> U32: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, CU.u(c))), U32.to_nat(1)), 0))), U32.to_nat(1)), 0)


def cr_fx2d() -> T.Tensor: MO.mo_fx2d()

# --- empty (creation.py:23) and empty_like (:45)

# `ParamArg(..., bind_on_realize=True)` at creation.py:41, and `addrspace` defaulting to
def cr_alloc_pa.of(a: O.Arg) -> O.ParamArg:
  match a:
    case O.AParam{pa}: pa
    case _: O.ParamArg.of(0, S.void())

def cr_alloc_pa(+ar: O.Arena, n: U32) -> O.ParamArg: cr_alloc_pa.of(O.Node.arg(O.Arena.node(ar, n)))

def cr_bl(nm: String, b: Bool) -> IO(Unit): IO.print(String.concat([nm, "=", Bool.show(b)]))

# root IS the reshape over the alloc (creation.py:42) whenever the reshape was not a
def cr_alloc_rows(+ar: O.Arena, +c: CU) -> IO(Unit):
  do IO<Unit>:
    cr_bl("alloc_bind", O.ParamArg.bind_on_realize(cr_alloc_pa(ar, CU.u(c))))
    cr_bl("alloc_addr", O.eq_addr(O.ParamArg.addrspace(cr_alloc_pa(ar, CU.u(c))), S.AGlobal{}))

#   ref_empty_weak{,int}   `dt in dtypes.weaks` -- creation.py:37's own guard. The port's
