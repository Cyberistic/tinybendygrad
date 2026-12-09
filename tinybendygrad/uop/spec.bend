#     ret = check_spec.rewrite(uop)          # spec.py:42

#    `ops.py:1701` is `if not early_reject.issubset(ler): continue`, so the rule

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./ops.bend as O
import ./fold.bend as F


def sp_tri(b: Bool, v: Bool) -> Maybe<&1, Bool>:
  match b:
    case True{}: Some{v}
    case False{}: None{}

def sp_vd(m: Maybe<&1, Bool>) -> O.Verdict:
  match m:
    case Some{True{}}: O.VTrue{}
    case Some{False{}}: O.VFalse{}
    case None{}: O.VSkip{}

def show_v(v: O.Verdict) -> U32:
  match v:
    case O.VTrue{}: 1
    case O.VFalse{}: 0
    case O.VSkip{}: 9

# recursion Python breaks with `recursive_property`'s memo (ops.py:218).

def sp_ar(fx: F.Folded) -> O.Arena: F.Folded.ar(fx)

def sp_tb(fx: F.Folded) -> F.Table: F.Folded.t(fx)

def sp_dt(+fx: F.Folded, self: U32) -> Maybe<&2, S.Dt>:
  F.fold.dt(sp_ar(fx), sp_tb(fx), self)

def dt_eq(m: Maybe<&2, S.Dt>, want: S.Dt) -> Bool:
  match m:
    case Some{d}: O.eq_dt(d, want)
    case None{}: False{}

def sp_dt_is(+fx: F.Folded, self: U32, want: S.Dt) -> Bool:
  dt_eq(sp_dt(fx, self), want)

# `dtypes.weaks` -- tinygrad/dtype.py:160 -- is `(weakint, weakfloat)`, and the only two
def weak_cls.go(c: S.Cls) -> Bool:
  match c:
    case S.CWeakInt{}: True{}
    case S.CWeakFloat{}: True{}
    case _: False{}

def dt_cls(m: Maybe<&2, S.Dt>) -> S.Cls:
  match m:
    case Some{d}: S.Dt.cls(d)
    case None{}: S.CVoid{}

def sp_is_weak(+fx: F.Folded, self: U32) -> Bool:
  weak_cls.go(dt_cls((sp_dt(fx, self))))

def sp_is_float(+fx: F.Folded, self: U32) -> Bool:
  H.when_some(&2, &2, S.Dt, Bool, (sp_dt(fx, self)), d => S.Dt.is_float(d), False{})

def sp_is_int(+fx: F.Folded, self: U32) -> Bool:
  H.when_some(&2, &2, S.Dt, Bool, (sp_dt(fx, self)), d => S.Dt.is_int(d), False{})

# `x.shape == ()` -- `spec.py:90`, the ONLY line in spec.py that writes it. The
def shp_of(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case Some{s}: s
    case None{}: None{}

def sp_shape(+fx: F.Folded, self: U32) -> Maybe<&2, Maybe<&2, List<&2, O.Sint>>>:
  F.fold.shape(sp_ar(fx), sp_tb(fx), self)

def shp_empty(m: Maybe<&2, List<&2, O.Sint>>) -> Bool:
  match m:
    case Some{Nil{}}: True{}
    case _: False{}

def sp_is_scalar(+fx: F.Folded, self: U32) -> Bool:
  shp_empty(shp_of(sp_shape(fx, self)))

# `x.shape == y.shape`, which is `spec.py:165` and `spec.py:184`'s `all_same`.
def sp_shape_same.go(a: Maybe<&2, List<&2, O.Sint>>, b: Maybe<&2, List<&2, O.Sint>>) -> Bool:
  match a b:
    case Some{x} Some{y}: F.eq_sints(x, y)
    case _ _: False{}

def sp_shape_same(+fx: F.Folded, j: U32, k: U32) -> Bool:
  sp_shape_same.go(shp_of(sp_shape(fx, j)), shp_of(sp_shape(fx, k)))

# `x.base` -- ops.py:782. `Some{b}` is the node `base` resolves to.
# `x.is_invalid` -- ops.py:267, `self.op is Ops.CONST and self.val is Invalid`.
def is_invalid_of(a: O.Arg, op: O.Op) -> Bool:
  match a op:
    case O.APy{O.CInvalid{}} O.OpsCONST{}: True{}
    case _ _: False{}

def is_invalid_at(+ar: O.Arena, +self: U32) -> Bool:
  is_invalid_of(O.Node.arg(O.Arena.node(ar, self)), O.Node.op(O.Arena.node(ar, self)))

# `x.base.is_invalid` -- `matches_dtype` (spec.py:48) and four rule bodies. A node
def sp_base_invalid(+fx: F.Folded, self: U32) -> Bool:
  H.when_some(&1, &2, U32, Bool, (F.fold.base(sp_ar((fx)), sp_tb((fx)), (self))), i => is_invalid_at((sp_ar(fx)), i), False{})

# `matches_dtype(x, dt)` -- spec.py:47, spelled out once and reused by every rule
def sp_md(+fx: F.Folded, +self: U32, want: S.Dt) -> Bool:
  Bool.or(sp_dt_is(fx, self, want), sp_base_invalid(fx, self))

# `matches_dtype(x, dt) or x.dtype in dtypes.weaks` -- spec.py:62, :67, :75.
def sp_mdw(+fx: F.Folded, +self: U32, want: S.Dt) -> Bool:
  Bool.or(sp_md(fx, self, want), sp_is_weak(fx, self))

def sp_dev(+fx: F.Folded, self: U32) -> Maybe<&2, Maybe<&2, S.Dev>>:
  F.fold.device(sp_ar(fx), sp_tb(fx), self)

def dev_of(m: Maybe<&2, Maybe<&2, S.Dev>>) -> Maybe<&2, S.Dev>:
  match m:
    case Some{d}: d
    case None{}: None{}

def sp_addr(+fx: F.Folded, self: U32) -> Maybe<&2, Maybe<&2, S.Addr>>:
  F.fold.addr(sp_ar(fx), sp_tb(fx), self)

def addr_of(m: Maybe<&2, Maybe<&2, S.Addr>>) -> Maybe<&2, S.Addr>:
  match m:
    case Some{d}: d
    case None{}: None{}

def addr_eq(got: Maybe<&2, S.Addr>, want: S.Addr) -> Bool:
  match got:
    case Some{a}: O.eq_addr(a, want)
    case None{}: False{}

def sp_nsrc(+fx: F.Folded, self: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(sp_ar(fx), self))))

def nsrc_is(+fx: F.Folded, self: U32, n: U32) -> Bool:
  U32.is_eq(sp_nsrc(fx, self), n)

def sp_arg(+fx: F.Folded, self: U32) -> O.Arg:
  O.Node.arg(O.Arena.node(sp_ar(fx), self))

# `isinstance(x.arg, DType)` -- spec.py:79. `ADt` IS the DType arm.
def arg_dt(a: O.Arg) -> Bool:
  match a:
    case O.ADt{dt}: True{}
    case _: False{}

# `isinstance(x.arg, str)` -- tinygrad/uop/spec.py:236, :224, :236. At THE PIN this list was five
def arg_str(a: O.Arg) -> Bool:
  match a:
    case O.AStr{s}: True{}
    case _: False{}

# `isinstance(x.arg, NativeInfo)` -- spec.py:105. `ANative` IS that class.
def arg_nativeinfo(a: O.Arg) -> Bool:
  match a:
    case O.ANative{ni}: True{}
    case _: False{}

# `isinstance(x.arg, bytes)` -- spec.py:96. Only the length is ever read, and
def arg_blob(a: O.Arg) -> Bool:
  match a:
    case O.ABlob{n}: True{}
    case _: False{}

# `x.arg is None` -- tinygrad/uop/spec.py:87, :88, :89, :113, :242, :243.
def arg_none(a: O.Arg) -> Bool:
  match a:
    case O.ANone{}: True{}
    case _: False{}

# `x.arg == Invalid` -- spec.py:217, on a CONST. The whole check.
def arg_const_invalid(a: O.Arg) -> Bool:
  match a:
    case O.APy{O.CInvalid{}}: True{}
    case _: False{}

# `int(rng.arg[-1])`... no: `isinstance(rng.arg[-1], AxisType)` -- spec.py:82.
def arg_axis(a: O.Arg) -> Maybe<&1, O.AxisType>:
  match a:
    case O.ARange{ids, at}: Some{at}
    case _: None{}

# spec.py:81's `len(rng.arg) >= 2` -- the tuple is `(ids..., axis_type)`, so the
def arg_ids(a: O.Arg) -> Maybe<&2, List<&2, U32>>:
  match a:
    case O.ARange{ids, at}: Some{ids}
    case _: None{}

# `isinstance(x.arg, tuple) and len(x.arg) == 4` -- spec.py:137, WMMA's
def arg_wmma(a: O.Arg) -> Bool:
  match a:
    case O.AWmma{dims, dt, threads, tc}: True{}
    case _: False{}

# spec.py:106 `lambda x: isinstance(x.arg, CallInfo)` -- the WHOLE rule.
def arg_call(a: O.Arg) -> Bool:
  match a:
    case O.ACall{ci}: True{}
    case _: False{}

# `isinstance(x.arg, ParamArg)` -- spec.py:93, :148, :151, :158, :217, :264,
def arg_param(a: O.Arg) -> Maybe<&1, O.ParamArg>:
  match a:
    case O.AParam{pa}: Some{pa}
    case _: None{}

# GroupOp.Reduce` -- spec.py:169, :176. `AReduce` is that pair.
def arg_reduce_op(a: O.Arg) -> Maybe<&1, O.Op>:
  match a:
    case O.AReduce{rop, num_axes}: Some{rop}
    case _: None{}

# spec.py:177. `AAllred` is that pair.
def arg_allred_dev(a: O.Arg) -> Maybe<&2, S.Dev>:
  match a:
    case O.AAllred{rop, dev}: Some{dev}
    case _: None{}

# `is_device(x.arg)` where the arg IS the device -- spec.py:174 (`COPY`),
def arg_dev(a: O.Arg) -> Maybe<&2, S.Dev>:
  match a:
    case O.ADev{dev}: Some{dev}
    case _: None{}

# `x.arg` for UNSHARD is `tuple[int, ...]` of sharding axes (spec.py:184) and for
def arg_tuple(a: O.Arg) -> Maybe<&2, List<&2, U32>>:
  match a:
    case O.ATuple{ys}: Some{ys}
    case _: None{}

# `int(x.val)` for the CONST bound spec.py:186's `x.arg < len(...)` reads, and
def arg_const_int(a: O.Arg) -> Maybe<&2, H.I64>:
  match a:
    case O.APy{O.CInt{i}}: Some{i}
    case _: None{}


def all_void(srcs: List<&2, U32>, +fx: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: all_void(t, fx, Bool.and(acc, sp_dt_is(fx, s, S.void())))

def any_float(srcs: List<&2, U32>, +fx: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: any_float(t, fx, Bool.or(acc, sp_is_float(fx, s)))

def any_base_invalid(srcs: List<&2, U32>, +fx: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: any_base_invalid(t, fx, Bool.or(acc, sp_base_invalid(fx, s)))

def all_mdw(srcs: List<&2, U32>, +fx: F.Folded, +want: S.Dt, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: all_mdw(t, fx, want, Bool.and(acc, sp_mdw(fx, s, want)))

def all_int_or_base_invalid(srcs: List<&2, U32>, +fx: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case +s <> t: all_int_or_base_invalid(t, fx, Bool.and(acc, Bool.or(sp_is_int(fx, s), sp_base_invalid(fx, s))))

def all_int(srcs: List<&2, U32>, +fx: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: all_int(t, fx, Bool.and(acc, sp_is_int(fx, s)))

# `u.op is Ops.RANGE and dtypes.is_int(u.dtype)` -- spec.py:87.
def all_range_int(srcs: List<&2, U32>, +fx: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case +s <> t: all_range_int(t, fx, Bool.and(acc, Bool.and(O.eq_op(O.Node.op(O.Arena.node(sp_ar(fx), s)), O.OpsRANGE{}), sp_is_int(fx, s))))

def any_const(srcs: List<&2, U32>, +fx: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: any_const(t, fx, Bool.or(acc, O.eq_op(O.Node.op(O.Arena.node(sp_ar(fx), s)), O.OpsCONST{})))

def sp_op_in(+fx: F.Folded, s: U32, ops: List<&2, O.Op>) -> Bool:
  O.op_in(ops, O.Node.op(O.Arena.node(sp_ar(fx), s)))

def all_const_or_param(srcs: List<&2, U32>, +fx: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: all_const_or_param(t, fx, Bool.and(acc, sp_op_in((fx), (s), [O.OpsCONST{}, O.OpsPARAM{}])))

def all_same(srcs: List<&2, U32>, +head: U32, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: all_same(t, head, Bool.and(acc, U32.is_eq(s, head)))

def all_same_head(srcs: List<&2, U32>) -> U32:
  match srcs:
    case s <> t: s
    case _: 0

def sp_src0(+fx: F.Folded, self: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(sp_ar(fx), self)), U32.to_nat(0)), 0)

def valid_device_range.axi(op: O.Op, ax: Maybe<&1, O.AxisType>, end: Maybe<&2, H.I64>, ndev: U32) -> Maybe<&1, Bool>:
  match ax end:
    case Some{a} Some{n}:
      Some{Bool.and(Bool.and(O.eq_op(op, O.OpsRANGE{}), O.eq_axis(a, O.AXIS_DEVICE{})), Cmp.is_eq(H.i64_cmp(H.i64_of_i32((ndev)), (n))))}
    case Some{a} _: sp_tri(Bool.and(O.eq_op(op, O.OpsRANGE{}), O.eq_axis(a, O.AXIS_DEVICE{})), True{})
    case _ _: Some{False{}}

def validate_index.tie(two: Bool, bad: Bool) -> Maybe<&1, Bool>:
  match two bad:
    case False{} _: Some{True{}}
    case True{} True{}: Some{True{}}
    case True{} False{}: None{}

# `validate_index` -- spec.py:11-27.

def validate_index(+fx: F.Folded, +uidx: U32) -> Maybe<&1, Bool>:
  validate_index.tie(U32.is_eq(sp_nsrc(fx, uidx), 2), is_invalid_at(sp_ar(fx), sp_src0(fx, uidx)))

# `src[1]`, and that is wrong for `te_21` (spec.py:198), whose reject set is all four

def sp_ler.go(srcs: List<&2, U32>, +ar: O.Arena, acc: List<&2, O.Op>) -> List<&2, O.Op>:
  match srcs:
    case Nil{}: acc
    case s <> t: sp_ler.go(t, ar, List.append(&2, O.Op, acc, [O.Node.op(O.Arena.node(ar, s))]))

def sp_early.go(+have: List<&2, O.Op>, rej: List<&2, O.Op>) -> Bool:
  match rej:
    case Nil{}: True{}
    case o <> t: Bool.and(O.op_in(have, o), sp_early.go(have, t))

def sp_early(+ar: O.Arena, self: U32, rej: List<&2, O.Op>) -> Bool:
  sp_early.go(sp_ler.go(O.Node.src(O.Arena.node(ar, self)), ar, Nil{}), rej)

def sp_claimed(ops: List<&2, O.Op>, ar: O.Arena, self: U32) -> Bool:
  O.op_in(ops, O.Node.op(O.Arena.node(ar, self)))

# the folds and readers the rules share. a rule body is Python's lambda with `self`

def sp_src(fx: F.Folded, self: U32, n: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(sp_ar(fx), self)), U32.to_nat(n)), 0)

def sp_srcs(fx: F.Folded, self: U32) -> List<&2, U32>:
  O.Node.src(O.Arena.node(sp_ar(fx), self))

def sp_src_from(fx: F.Folded, self: U32, k: U32) -> List<&2, U32>:
  O.Arena.src_from(sp_ar(fx), self, k)

def sp_op(fx: F.Folded, self: U32, want: O.Op) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(sp_ar(fx), self)), want)

def sp_src_op(+fx: F.Folded, self: U32, n: U32, want: O.Op) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(sp_ar(fx), sp_src(fx, self, n))), want)

def sp_src_in(+fx: F.Folded, self: U32, n: U32, ops: List<&2, O.Op>) -> Bool:
  sp_op_in(fx, sp_src(fx, self, n), ops)

def sp_src_dt(+fx: F.Folded, self: U32, n: U32, want: S.Dt) -> Bool:
  sp_dt_is(fx, sp_src(fx, self, n), want)

def nsrc_ge(fx: F.Folded, self: U32, n: U32) -> Bool:
  Bool.not(U32.is_lt(sp_nsrc(fx, self), n))

# `len(x.src) <= 1` -- spec.py:105's NATIVE conjunct.
def all_same_shapes.go(srcs: List<&2, U32>, +fx: F.Folded, +head: U32, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: all_same_shapes.go(t, fx, head, Bool.and(acc, sp_shape_same((fx), (head), (s))))

# `C if b else None` where C is ITSELF tri-state -- which is spec.py:127's shape,
def sp_tri_v(b: Bool, v: Maybe<&1, Bool>) -> Maybe<&1, Bool>:
  match b:
    case True{}: v
    case False{}: None{}

def sp_vb(b: Bool) -> O.Verdict:
  match b:
    case True{}: O.VTrue{}
    case False{}: O.VFalse{}

# compiles to a DISJUNCTION (upat.py:18-20), so `X or CAST(X)` is exactly
def alt_of(plain: Bool, wrapped: Bool, inner: Bool) -> Bool:
  Bool.or(plain, Bool.and(wrapped, inner))

# `UPat((Ops.INDEX, Ops.SHRINK), name="uidx").or_casted()` -- spec.py:125-130.
def IDX() -> List<&2, O.Op>: [O.OpsINDEX{}, O.OpsSHRINK{}]

# `UPat(...).or_bitcasted()` -- spec.py:208.
# `UPat.cvar().or_casted()` -- spec.py:208's third src. `UPat.cvar()` IS `UPat(Ops.CONST)`
# `spec_shared` -- spec.py:49-138. Thirty-three rules, and the three every other
# spec.py:54  (UPat(Ops.NOOP), lambda: True) -- TODO: remove this
def val_kind_ok(a: O.Arg, +c: S.Cls) -> Bool:
  match a:
    case O.APy{O.CInvalid{}}: True{}
    case O.APy{O.CBool{b}}: S.Cls.is_bool(c)
    case O.APy{O.CFloat{f}}: S.Cls.is_float(c)
    case O.APy{O.CInt{i}}: Bool.and(Bool.not(S.Cls.is_float(c)), Bool.not(S.Cls.is_bool(c)))
    case _: False{}

# tinygrad/dtype.py:84 is the whole of the second disjunct:
# spec.py:57  (UPat(Ops.CONST, src=(), name="x"), lambda x: x.is_invalid or
# spec.py:60  (UPat(Ops.STACK, dtypes.void, src=()), lambda: True)
# spec.py:61  (UPat(Ops.STACK, src=(UPat(),), allow_any_len=True, name="s"),
# spec.py:66  (UPat(Ops.WHERE, name="w", src=(UPat(dtype=dtypes.bool), UPat(), UPat())),
# spec.py:68  (UPat(GroupOp.Comparison, dtype=dtypes.bool, src=(UPat.var("x"), UPat.var("y"))),
# `c.dtype in (dtypes.u32, dtypes.weakint)` -- tinygrad/dtype.py:141 aliases `uint` to
def OP_BITS() -> List<&2, O.Op>:
  [O.OpsAND{}, O.OpsOR{}, O.OpsXOR{}, O.OpsSHL{}, O.OpsSHR{}]

# spec.py:70  (UPat((Ops.AND, Ops.OR, Ops.XOR, Ops.SHL, Ops.SHR), name="x"),
def OP_SHIFTS() -> List<&2, O.Op>:
  [O.OpsSHL{}, O.OpsSHR{}]

# spec.py:71  (UPat((Ops.SHL, Ops.SHR), src=(UPat.var("x"), UPat.var("c")), name="a"),
def OP_IDIVS() -> List<&2, O.Op>:
  [O.OpsTRUNCDIV{}, O.OpsTRUNCMOD{}, O.OpsDIV{}, O.OpsMOD{}]

# spec.py:73  (UPat((Ops.TRUNCDIV, Ops.TRUNCMOD, Ops.DIV, Ops.MOD), name="x"),
# spec.py:75  (UPat(GroupOp.ALU, name="x"),
# spec.py:78  (UPat((Ops.BITCAST, Ops.CAST), src=(UPat(),), name="x"), lambda x: isinstance(x.arg, DType))
def ids_nonempty.go(ids: Maybe<&2, List<&2, U32>>) -> Bool:
  match ids:
    case Some{h <> t}: True{}
    case _: False{}

# spec.py:81  (UPat(Ops.RANGE, src=(UPat(),), allow_any_len=True, name="rng"),
# spec.py:83  (UPat(Ops.INDEX, name="x"),
# spec.py:86  (UPat(Ops.END, src=(UPat(dtype=dtypes.void),), allow_any_len=True, name="x"),
# spec.py:89  (UPat(Ops.BACKEDGE, dtypes.void,
def is_param(a: O.Arg) -> Bool:
  H.when_some(&1, &2, O.ParamArg, Bool, (arg_param(a)), p => True{}, False{})

# spec.py:92  (UPat(Ops.PARAM, src=(p_size,), name="x"), lambda x: isinstance(x.arg, ParamArg))
def is_reg_or_local(+m: Maybe<&2, S.Addr>) -> Bool:
  Bool.or(addr_eq(m, S.AReg{}), addr_eq(m, S.ALocal{}))

# spec.py:93  (UPat(Ops.BUFFER, src=(p_size,), name="x"),
# spec.py:95  (UPat(Ops.BINARY, dtypes.u8, src=(), name="x"), lambda x: isinstance(x.arg, bytes))
# spec.py:101 (UPat(Ops.AFTER, src=(UPat(Movement|PARAM|BUFFER|ALLOC|STAGE|INDEX|AFTER|
# spec.py:104 (UPat(Ops.AFTER, src=(UPat(GroupOp.ALU),), allow_any_len=True, name="x"),
# spec.py:104 (UPat(Ops.NATIVE, name="x"), lambda x: isinstance(x.arg, NativeInfo) and len(x.src) <= 1).
def sh_23.body_op(+fx: F.Folded, self: U32) -> Bool:
  O.GroupOp.opaque_call_bodies(O.Node.op(O.Arena.node(sp_ar(fx), sp_src(fx, self, 0))))

# spec.py:106 (UPat(Ops.CALL, src=(UPat(tuple(OPAQUE_CALL_BODIES)),), allow_any_len=True, name="x"),
# spec.py:108 (UPat(Ops.PYLITERAL), lambda: True) -- pattern-compiler IR
# spec.py:111 (UPat(Ops.BARRIER, dtypes.void), lambda: True) -- TODO: spec_program only
# spec.py:115 (UPat(Ops.STORE, src=(UPat(name="t"), UPat(name="v")), allow_any_len=True),
def weak_dtype_spec.go(c: S.Cls, d: S.Dt) -> S.Dt:
  match c:
    case S.CWeakFloat{}: S.weakfloat()
    case S.CFloat{}: S.weakfloat()
    case S.CWeakInt{}: S.weakint()
    case S.CUint{}: S.weakint()
    case S.CSint{}: S.weakint()
    case _: d

def sh_27.verdict(b: Bool) -> O.Verdict:
  match b:
    case True{}: O.VSkip{}
    case False{}: O.VFalse{}

# spec.py:125 (UPat((Ops.INDEX, Ops.SHRINK), name="uidx").or_casted().load(), validate_index)
# spec.py:126 (... .load(UPat.var("alt"), UPat.var("gate", dtype=dtypes.bool), name="load"),
# spec.py:128 (UPat((Ops.INDEX, Ops.SHRINK), name="uidx").or_casted().store(UPat()), validate_index)
# spec.py:129 (... .store(UPat(), UPat.var("gate", dtype=dtypes.bool)), validate_index)
def sh_32.tri.of(x: O.Op) -> Maybe<&1, Bool>:
  match x:
    case O.OpsBUFFER{}: Some{True{}}
    case O.OpsALLOC{}: Some{True{}}
    case O.OpsPARAM{}: Some{True{}}
    case O.OpsSTAGE{}: Some{True{}}
    case O.OpsINDEX{}: None{}
    case O.OpsBITCAST{}: None{}
    case O.OpsAFTER{}: None{}
    case O.OpsUNSHARD{}: None{}
    case O.OpsDETACH{}: None{}
    case O.OpsRESHAPE{}: None{}
    case O.OpsEXPAND{}: None{}
    case O.OpsPERMUTE{}: None{}
    case O.OpsPAD{}: None{}
    case O.OpsSHRINK{}: None{}
    case _: Some{False{}}

# spec.py:133 (UPat(Ops.STORE, dtypes.void, (UPat(name="x"), UPat())),
# spec.py:137 (UPat(Ops.WMMA, src=(UPat(), UPat(), UPat()), name="x"),
def shared_table() -> O.PMEntrys:
  O.PMEntrys{[
    O.PMEntry{0,  [O.OpsSINK{}],               Nil{}},   # 51
    O.PMEntry{1,  [O.OpsNOOP{}],               Nil{}},   # 54
    O.PMEntry{2,  [O.OpsCONST{}],              Nil{}},   # 57
    O.PMEntry{3,  [O.OpsSTACK{}],              Nil{}},   # 60
    O.PMEntry{4,  [O.OpsSTACK{}],              Nil{}},   # 61
    O.PMEntry{5,  [O.OpsWHERE{}],              Nil{}},   # 66
    O.PMEntry{6,  [O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCMPEQ{}], Nil{}},  # 68
    O.PMEntry{7,  OP_BITS(),                   Nil{}},   # 70
    O.PMEntry{8,  OP_SHIFTS(),                 Nil{}},   # 71
    O.PMEntry{9,  OP_IDIVS(),                  Nil{}},   # 73
    O.PMEntry{10, [O.OpsEXP2{}, O.OpsLOG2{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsRECIP{}, O.OpsNEG{}, O.OpsTRUNC{}, O.OpsADD{}, O.OpsMUL{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsTRUNCDIV{}, O.OpsMAX{}, O.OpsTRUNCMOD{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCMPEQ{}, O.OpsXOR{}, O.OpsOR{}, O.OpsAND{}, O.OpsTHREEFRY{}, O.OpsSUB{}, O.OpsFDIV{}, O.OpsPOW{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsWHERE{}, O.OpsMULACC{}],                    Nil{}},   # 75
    O.PMEntry{11, [O.OpsBITCAST{}, O.OpsCAST{}], Nil{}}, # 78
    O.PMEntry{12, [O.OpsRANGE{}],              Nil{}},   # 81
    O.PMEntry{13, [O.OpsINDEX{}],              Nil{}},   # 83
    O.PMEntry{14, [O.OpsEND{}],                Nil{}},   # 85
    O.PMEntry{15, [O.OpsBACKEDGE{}],           [O.OpsRANGE{}]},  # 88
    O.PMEntry{16, [O.OpsPARAM{}],              Nil{}},   # 92
    O.PMEntry{17, [O.OpsBUFFER{}],             Nil{}},   # 93
    O.PMEntry{18, [O.OpsBINARY{}],             Nil{}},   # 95
    O.PMEntry{19, [O.OpsAFTER{}],              Nil{}},   # 101
    O.PMEntry{20, [O.OpsAFTER{}],              Nil{}},   # 104
    O.PMEntry{21, [O.OpsNATIVE{}],              Nil{}},   # 104 (was CUSTOMI/CUSTOM/CUSTOM_FUNCTION)
    O.PMEntry{22, [O.OpsCALL{}],               Nil{}},   # 106
    O.PMEntry{23, [O.OpsPYLITERAL{}],          Nil{}},   # 108
    O.PMEntry{24, [O.OpsBARRIER{}],            Nil{}},   # 111
    O.PMEntry{25, [O.OpsSTORE{}],              Nil{}},   # 115
    O.PMEntry{26, [O.OpsLOAD{}],               Nil{}},   # 118
    O.PMEntry{27, [O.OpsLOAD{}],               Nil{}},   # 119
    O.PMEntry{28, [O.OpsSTORE{}],              Nil{}},   # 121
    O.PMEntry{29, [O.OpsSTORE{}],              Nil{}},   # 122
    O.PMEntry{30, [O.OpsSTORE{}],              Nil{}},   # 126
    O.PMEntry{31, [O.OpsWMMA{}],               Nil{}}]}  # 137


def sh_dispatch(tag: U32, +fx: F.Folded, +self: U32) -> O.Verdict:
  match tag:
    case 0: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsSINK{}), sp_dt_is((fx), (self), S.void())), O.VTrue{})
    case 1: O.pm_when(sp_op((fx), (self), O.OpsNOOP{}), O.VTrue{})
    case 2: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsCONST{}), nsrc_is((fx), (self), 0)), sp_vd((Some{Bool.or(is_invalid_at(sp_ar(((fx))), ((self))), val_kind_ok(sp_arg((fx), (self)), S.Dt.cls(Maybe.default(&2, S.Dt, (sp_dt(fx, self)), S.void()))))})))
    case 3: O.pm_when(Bool.and(Bool.and(sp_op((fx), (self), O.OpsSTACK{}), sp_dt_is((fx), (self), S.void())), nsrc_is((fx), (self), 0)), O.VTrue{})
    case 4: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsSTACK{}), nsrc_ge((fx), (self), 1)), sp_vb(Bool.and(all_same_shapes.go((sp_srcs((fx), (self))), ((fx)), all_same_head((sp_srcs((fx), (self)))), True{}), all_mdw(sp_srcs((fx), (self)), (fx), Maybe.default(&2, S.Dt, (sp_dt(fx, self)), S.void()), True{}))))
    case 5: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsWHERE{}), Bool.and(sp_src_dt((fx), (self), 0, S.boolean()), nsrc_is((fx), (self), 3))), sp_vb(all_mdw(sp_src_from((fx), (self), 1), (fx), Maybe.default(&2, S.Dt, (sp_dt(fx, self)), S.void()), True{})))
    case 6: O.pm_when(Bool.and(sp_op_in((fx), (self), [O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCMPEQ{}]), Bool.and(sp_dt_is((fx), (self), S.boolean()), nsrc_is((fx), (self), 2))), sp_vb(Bool.or((sp_mdw(((fx)), sp_src(((fx)), ((self)), 0), Maybe.default(&2, S.Dt, (sp_dt(fx, (sp_src((fx), (self), 1)))), S.void()))), (sp_mdw(((fx)), sp_src(((fx)), ((self)), 1), Maybe.default(&2, S.Dt, (sp_dt(fx, (sp_src((fx), (self), 0)))), S.void()))))))
    case 7: O.pm_when(sp_op_in((fx), (self), OP_BITS()), sp_vd(sp_tri(any_float(sp_srcs((fx), (self)), (fx), False{}), False{})))
    case 8: O.pm_when(Bool.and(sp_op_in((fx), (self), OP_SHIFTS()), nsrc_is((fx), (self), 2)), sp_vb(Bool.or(Bool.or(sp_md(((fx)), (sp_src((fx), (self), 1)), (Maybe.default(&2, S.Dt, (sp_dt(fx, self)), S.void()))), Bool.or(dt_eq((sp_dt((((fx))), ((sp_src((fx), (self), 1))))), S.uint32()), dt_eq((sp_dt((((fx))), ((sp_src((fx), (self), 1))))), S.weakint()))), sp_base_invalid(((fx)), (sp_src((fx), (self), 0))))))
    case 9: O.pm_when(sp_op_in((fx), (self), OP_IDIVS()), sp_vd(sp_tri(Bool.or(sp_is_int((fx), (self)), any_base_invalid(sp_srcs((fx), (self)), (fx), False{})), False{})))
    case 10: O.pm_when(O.GroupOp.alu(O.Node.op(O.Arena.node(sp_ar((fx)), (self)))), sp_vb(all_mdw(sp_srcs((fx), (self)), (fx), Maybe.default(&2, S.Dt, (sp_dt(fx, self)), S.void()), True{})))
    case 11: O.pm_when(Bool.and(sp_op_in((fx), (self), [O.OpsBITCAST{}, O.OpsCAST{}]), nsrc_is((fx), (self), 1)), sp_vb(arg_dt(sp_arg((fx), (self)))))
    case 12: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsRANGE{}), nsrc_is((fx), (self), 1)), sp_vb(ids_nonempty.go(arg_ids((sp_arg((fx), (self)))))))
    case 13: O.pm_when(sp_op((fx), (self), O.OpsINDEX{}), sp_vd(sp_tri(Bool.and(nsrc_ge((fx), (self), 1), all_int_or_base_invalid(sp_src_from((fx), (self), 1), (fx), True{})), True{})))
    case 14: O.pm_when(Bool.and(Bool.and(sp_op((fx), (self), O.OpsEND{}), sp_src_dt((fx), (self), 0, S.void())), nsrc_ge((fx), (self), 1)), sp_vb(Bool.and(arg_none(sp_arg((fx), (self))), all_range_int(sp_src_from((fx), (self), 1), (fx), True{}))))
    case 15: O.pm_when(Bool.and((sp_op(((fx)), ((self)), O.OpsBACKEDGE{})), Bool.and((sp_dt_is(((fx)), ((self)), S.void())), Bool.and((Bool.and(sp_src_op(((fx)), ((self)), 1, O.OpsRANGE{}), sp_src_dt(((fx)), ((self)), 1, S.void()))), Bool.and((sp_src_dt(((fx)), ((self)), 2, S.boolean())), (nsrc_is(((fx)), ((self)), 3)))))), sp_vb(Bool.and(arg_none((sp_arg((fx), (self)))), Bool.and(sp_is_scalar(((fx)), (sp_src((fx), (self), 2))), Bool.not(sp_base_invalid(((fx)), (sp_src((fx), (self), 2))))))))
    case 16: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsPARAM{}), nsrc_is((fx), (self), 1)), sp_vb(is_param(sp_arg((fx), (self)))))
    case 17: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsBUFFER{}), nsrc_is((fx), (self), 1)), sp_vb(Bool.and(is_param(sp_arg((fx), (self))), is_reg_or_local(addr_of(sp_addr((fx), (self)))))))
    case 18: O.pm_when(Bool.and(Bool.and(sp_op((fx), (self), O.OpsBINARY{}), sp_dt_is((fx), (self), S.uint8())), nsrc_is((fx), (self), 0)), sp_vb(arg_blob(sp_arg((fx), (self)))))
    case 19: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsAFTER{}), Bool.and(nsrc_ge((fx), (self), 1), sp_src_in((fx), (self), 0, [O.OpsPARAM{}, O.OpsREFPARAM{}, O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsEXTERN{}, O.OpsBINARY{}, O.OpsSTAGE{}, O.OpsINDEX{}, O.OpsAFTER{}, O.OpsUNSHARD{}, O.OpsBITCAST{}, O.OpsRESHAPE{}, O.OpsEXPAND{}, O.OpsPERMUTE{}, O.OpsPAD{}, O.OpsSHRINK{}, O.OpsCONST{}, O.OpsCAST{}, O.OpsNOOP{}, O.OpsSTACK{}]))), O.VTrue{})
    case 20: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsAFTER{}), Bool.and(nsrc_ge((fx), (self), 1), O.GroupOp.alu(O.Node.op(O.Arena.node(sp_ar((fx)), sp_src((fx), (self), 0)))))), sp_vb(sp_is_scalar((fx), sp_src((fx), (self), 0))))
    case 21: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsNATIVE{}), Bool.not(U32.is_lt(1, sp_nsrc(((fx)), ((self)))))), sp_vb(arg_nativeinfo(sp_arg((fx), (self)))))
    case 22: O.pm_when(Bool.and(Bool.and(sp_op((fx), (self), O.OpsCALL{}), sh_23.body_op((fx), (self))), nsrc_ge((fx), (self), 1)), sp_vb(arg_call(sp_arg((fx), (self)))))
    case 23: O.pm_when(sp_op((fx), (self), O.OpsPYLITERAL{}), O.VTrue{})
    case 24: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsBARRIER{}), sp_dt_is((fx), (self), S.void())), O.VTrue{})
    case 25: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsSTORE{}), nsrc_ge((fx), (self), 2)), sh_27.verdict(Bool.or(sp_md(((fx)), (sp_src((fx), (self), 1)), Maybe.default(&2, S.Dt, (sp_dt(fx, (sp_src((fx), (self), 0)))), S.void())), sp_dt_is(((fx)), (sp_src((fx), (self), 1)), weak_dtype_spec.go(S.Dt.cls((Maybe.default(&2, S.Dt, (sp_dt(fx, (sp_src((fx), (self), 0)))), S.void()))), (Maybe.default(&2, S.Dt, (sp_dt(fx, (sp_src((fx), (self), 0)))), S.void())))))))
    case 26: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsLOAD{}), Bool.and(alt_of(sp_op_in(fx, (sp_src(fx, self, 0)), IDX()), sp_op(fx, (sp_src(fx, self, 0)), O.OpsCAST{}), sp_op_in(fx, sp_src0(fx, (sp_src(fx, self, 0))), IDX())), nsrc_is((fx), (self), 1))), sp_vd(validate_index((fx), sp_src((fx), (self), 0))))
    case 27: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsLOAD{}), Bool.and(alt_of(sp_op_in(fx, (sp_src(fx, self, 0)), IDX()), sp_op(fx, (sp_src(fx, self, 0)), O.OpsCAST{}), sp_op_in(fx, sp_src0(fx, (sp_src(fx, self, 0))), IDX())), Bool.and(sp_src_dt((fx), (self), 2, S.boolean()), nsrc_is((fx), (self), 3)))), sp_vd(sp_tri_v(sp_md((fx), sp_src((fx), (self), 1), Maybe.default(&2, S.Dt, (sp_dt(fx, self)), S.void())), validate_index((fx), sp_src((fx), (self), 0)))))
    case 28: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsSTORE{}), Bool.and(alt_of(sp_op_in(fx, (sp_src(fx, self, 0)), IDX()), sp_op(fx, (sp_src(fx, self, 0)), O.OpsCAST{}), sp_op_in(fx, sp_src0(fx, (sp_src(fx, self, 0))), IDX())), nsrc_is((fx), (self), 2))), sp_vd(validate_index((fx), sp_src((fx), (self), 0))))
    case 29: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsSTORE{}), Bool.and(alt_of(sp_op_in(fx, (sp_src(fx, self, 0)), IDX()), sp_op(fx, (sp_src(fx, self, 0)), O.OpsCAST{}), sp_op_in(fx, sp_src0(fx, (sp_src(fx, self, 0))), IDX())), Bool.and(sp_src_dt((fx), (self), 2, S.boolean()), nsrc_is((fx), (self), 3)))), sp_vd(validate_index((fx), sp_src((fx), (self), 0))))
    case 30: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsSTORE{}), Bool.and(sp_dt_is((fx), (self), S.void()), nsrc_is((fx), (self), 2))), sp_vd(sh_32.tri.of(O.Node.op(O.Arena.node(sp_ar((fx)), sp_src((fx), (self), 0))))))
    case 31: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsWMMA{}), nsrc_is((fx), (self), 3)), sp_vb(arg_wmma(sp_arg((fx), (self)))))
    case _: O.VSkip{}

def sh_try(ts: O.PMEntrys, +fx: F.Folded, +self: U32, +e: O.PMEntry) -> O.Verdict:
  H.if_lazy(&2, O.Verdict,
    Bool.and(sp_claimed(O.PMEntry.ops(e), sp_ar(fx), self), sp_early(sp_ar(fx), self, O.PMEntry.rej(e))),
    u => sh_dispatch(O.PMEntry.tag(e), fx, self), u => O.VSkip{})

def sh_scan(+ts: O.PMEntrys, +fx: F.Folded, +self: U32, todo: List<&2, O.PMEntry>, acc: O.Verdict) -> O.Verdict:
  match todo:
    case Nil{}: acc
    case e <> t: sh_scan(ts, fx, self, t, O.pm_keep(acc, sh_try(ts, fx, self, e)))

def sh_rewrite(+ts: O.PMEntrys, fx: F.Folded, self: U32) -> O.Verdict:
  sh_scan(ts, fx, self, O.PMEntrys.es(ts), O.VSkip{})

def shared_rewrite(fx: F.Folded, self: U32) -> O.Verdict:
  sh_rewrite(shared_table(), fx, self)


type DevOpt is Data:
  DNo{}
  DOne{tag: U32}
  DMany{tags: List<&2, U32>}

# `valid_device_range` -- spec.py:33.

def valid_device_range(d: DevOpt,+srcs: List<&2, U32>, +fx: F.Folded) -> Maybe<&1, Bool>:
  match d:
    case DOne{tag}: sp_tri(True{}, U32.is_eq(U32.from_nat(List.length(&2, U32, (srcs))), (0)))
    case DMany{tags}:
                      match srcs:
                        case r <> Nil{}: valid_device_range.axi(O.Node.op(O.Arena.node(sp_ar(fx), r)), arg_axis(sp_arg(fx, r)), arg_const_int(sp_arg(fx, sp_src0(fx, r))), ((U32.from_nat(List.length(&2, U32, tags)))))
                        case _: Some{False{}}
    case _: Some{True{}}

type Pa is Data:
  Pa{ok: Bool, size: Bool, dev: DevOpt, buf: Bool, vrange: Bool}

def Pa.ok(p: Pa) -> Bool:
  match p:
    case Pa{ok, size, dev, buf, vrange}: ok

def Pa.size(p: Pa) -> Bool:
  match p:
    case Pa{ok, size, dev, buf, vrange}: size

def Pa.dev(p: Pa) -> DevOpt:
  match p:
    case Pa{ok, size, dev, buf, vrange}: dev

def Pa.buf(p: Pa) -> Bool:
  match p:
    case Pa{ok, size, dev, buf, vrange}: buf

def Pa.vrange(p: Pa) -> Bool:
  match p:
    case Pa{ok, size, dev, buf, vrange}: vrange

def dev_opt(m: Maybe<&2, S.Dev>) -> DevOpt:
  match m:
    case Some{S.D1{tag}}: DOne{tag}
    case Some{S.Dn{tags}}: DMany{tags}
    case _: DNo{}

# folded arena and the node's own index -- for the same reason `graphcmp.py:703`'s
def pa_of.pick(m: Maybe<&1, O.ParamArg>, size: Maybe<&2, U32>) -> Pa:
  match m:
    case Some{O.ParamArg{slot, dtype, vmin_vmax, name, addrspace, device, volatile, image, buffer, bind_on_realize, val, spec}}:
      Pa{True{}, H.when_some(&2, &2, U32, Bool, size, w0 =>
                     +x = w0
                     True{}, False{}), dev_opt(device), H.when_some(&2, &2, U32, Bool, buffer, w0 =>
                                                         +x = w0
                                                         True{}, False{}), H.when_some(&2, &2, O.PyRange, Bool, (vmin_vmax), x => True{}, False{})}
    case _: Pa{False{}, False{}, DNo{}, False{}, False{}}

def pa_of(+fx: F.Folded, +self: U32) -> Pa:
  pa_of.pick(arg_param(sp_arg(fx, self)), O.ParamArg.size(F.Folded.ar(fx), self))

def dopt_is(d: DevOpt) -> Bool:
  match d:
    case DNo{}: False{}
    case _: True{}

# `all(isinstance(s.device, str) for s in x.src)` -- spec.py:184, :271. A `D1`
def all_dev(srcs: List<&2, U32>, +fx: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: all_dev(t, fx, Bool.and(acc, dopt_is(dev_opt(dev_of(sp_dev((fx), (s)))))))

# `is_device` -- spec.py:140.

def is_device(m: Maybe<&2, S.Dev>) -> Bool:
  dopt_is(dev_opt(m))

def dopt_none(d: DevOpt) -> Bool:
  match d:
    case DNo{}: True{}
    case _: False{}

def OP_FUN1() -> List<&2, O.Op>:
  [O.OpsSIN{}, O.OpsLOG2{}, O.OpsEXP2{}, O.OpsSQRT{}, O.OpsRECIP{}]

# `spec_tensor` -- spec.py:143-202. Twenty-three rules, then `+ spec_shared`.
# spec.py:148 (UPat(Ops.BUFFER, name="buf"), lambda buf: isinstance(buf.dtype, DType) and
# spec.py:151 (UPat(Ops.ALLOC, name="buf"), lambda buf: isinstance(buf.arg, ParamArg) and
# spec.py:160 (UPat(Ops.PARAM, src=(UPat(Ops.STACK, src=()),), name="buf"), lambda buf: buf.arg.device is None if buf.is_variable else None)
# spec.py:161 (UPat(Ops.SPECIAL, src=(UPat(dtype=dtypes.weakint),), name="s"), lambda s: isinstance(s.arg, str))
def OP_REEXP() -> List<&2, O.Op>:
  [O.OpsRESHAPE{}, O.OpsEXPAND{}]

# spec.py:166 (UPat((Ops.RESHAPE, Ops.EXPAND), src=(UPat(), UPat(dtype=dtypes.ints+(dtypes.weakint, dtypes.void)))), lambda: True)
def OP_PADSHRINK() -> List<&2, O.Op>:
  [O.OpsPAD{}, O.OpsSHRINK{}]

# spec.py:165 (UPat((Ops.PAD, Ops.SHRINK), src=(UPat(), UPat(), UPat()), name="x"),
def OP_PERMFLIP() -> List<&2, O.Op>:
  [O.OpsPERMUTE{}]

# spec.py:166 (UPat((Ops.PERMUTE, Ops.FLIP), name="mv", src=(UPat(),)), lambda mv: isinstance(mv.arg, tuple))
def all_ints_or_weak(srcs: List<&2, U32>, +fx: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: all_ints_or_weak(t, fx, Bool.and(acc, sp_is_int((fx), (s))))

# spec.py:169 (UPat(Ops.REDUCE, src=(UPat(),), allow_any_len=True, name="x"),
# spec.py:177 (UPat(Ops.COPY, name="copy", src=(UPat(),), allow_any_len=True), lambda copy:
def arg_reduce_op_of_allred(a: O.Arg) -> Maybe<&1, O.Op>:
  match a:
    case O.AAllred{rop, dev}: Some{rop}
    case _: None{}

# spec.py:176 (UPat(Ops.ALLREDUCE, name="red", src=(UPat(),)),
def len_of(a: List<&2, U32>) -> U32:
  U32.from_nat(List.length(&2, U32, a))

def all_weak(srcs: List<&2, U32>, +fx: F.Folded, acc: Bool) -> Bool:
  match srcs:
    case Nil{}: acc
    case s <> t: all_weak(t, fx, Bool.and(acc, sp_is_weak(fx, s)))

# spec.py:181 (UPat(Ops.UNSHARD, name="multi"), lambda multi: len(multi.src) == 1+len(multi.arg)
def mselect_lt(a: List<&2, U32>, tags: List<&2, U32>) -> Bool:
  match a:
    case k <> _: U32.is_lt(k, len_of(tags))
    case _: False{}

def mselect_ok.pick(d: Maybe<&2, S.Dev>, ys: Maybe<&2, List<&2, U32>>) -> Bool:
  match d ys:
    case Some{S.Dn{tags}} Some{a}: mselect_lt(a, tags)
    case _ _: False{}

def mselect_ok(+fx: F.Folded, +self: U32) -> Bool:
  mselect_ok.pick(dev_of(sp_dev(fx, sp_src(fx, self, 0))), arg_tuple(sp_arg(fx, self)))

# spec.py:183 (UPat(Ops.MSELECT, name="x"),
def mstack_body(+fx: F.Folded, +self: U32) -> Bool:
  Bool.or((all_dev(sp_srcs(fx, self), fx, True{})), Bool.and(all_same((sp_srcs(fx, self)), all_same_head((sp_srcs(fx, self))), True{}), (dopt_none(dev_opt(dev_of(sp_dev(fx, sp_src(fx, self, 0))))))))

# spec.py:184 (UPat(Ops.MSTACK, name="x"),
def OP_DETACH() -> List<&2, O.Op>:
  [O.OpsDETACH{}, O.OpsCONTIGUOUS_BACKWARD{}]

# spec.py:187 (UPat((Ops.DETACH, Ops.CONTIGUOUS_BACKWARD), src=(UPat(),), arg=None), lambda: True)
# spec.py:190 (UPat(Ops.STAGE, src=(UPat(),), allow_any_len=True), lambda: True)
# spec.py:193 (UPat(Ops.LINEAR, dtypes.void), lambda: True)
# spec.py:194 (UPat(Ops.SOURCE, dtypes.void, src=()), lambda: True)
def prog2.of(a: Bool, b: Bool) -> Bool:
  Bool.and(a, b)

# THE TAG SHIFT, and it exists because `+` concatenates entry LISTS. ops.py:1597

def bump.one(+n: U32, e: O.PMEntry) -> O.PMEntry:
  match e:
    case O.PMEntry{tag, ops, rej}: O.PMEntry{U32.add(n, tag), ops, rej}

def bump.go2(es: List<&2, O.PMEntry>, +n: U32, acc: List<&2, O.PMEntry>) -> O.PMEntrys:
  match es:
    case Nil{}: O.PMEntrys{acc}
    case e <> t: bump.go2(t, n, List.append(&2, O.PMEntry, acc, [bump.one(n, e)]))

def bump(n: U32, ts: O.PMEntrys) -> O.PMEntrys:
  bump.go2(O.PMEntrys.es(ts), n, (Nil{}))

# At the pin, `spec_tensor`'s fourth rule WAS `Ops.CUSTOM_FUNCTION`, at spec.py:161, and

def tensor_own() -> O.PMEntrys:
  O.PMEntrys{[
    O.PMEntry{0,  OP_FUN1(),                    Nil{}},   # 144
    O.PMEntry{1,  [O.OpsBUFFER{}],              Nil{}},   # 148
    O.PMEntry{2,  [O.OpsALLOC{}],               Nil{}},   # 151
    O.PMEntry{3,  [O.OpsPARAM{}],               Nil{}},   # 158
    O.PMEntry{4,  [O.OpsSPECIAL{}],             Nil{}},   # 161
    O.PMEntry{5,  OP_REEXP(),                   Nil{}},   # 164
    O.PMEntry{6,  OP_PADSHRINK(),               Nil{}},   # 165
    O.PMEntry{7,  OP_PERMFLIP(),                Nil{}},   # 166
    O.PMEntry{8,  [O.OpsREDUCE{}],              Nil{}},   # 169
    O.PMEntry{9, [O.OpsCOPY{}],                Nil{}},   # 174
    O.PMEntry{10, [O.OpsALLREDUCE{}],           Nil{}},   # 176
    O.PMEntry{11, [O.OpsUNSHARD{}],             Nil{}},   # 181
    O.PMEntry{12, [O.OpsMSELECT{}],             Nil{}},   # 183
    O.PMEntry{13, [O.OpsMSTACK{}],              Nil{}},   # 184
    O.PMEntry{14, OP_DETACH(),                  Nil{}},   # 187
    O.PMEntry{15, [O.OpsSTAGE{}],               Nil{}},   # 190
    O.PMEntry{16, [O.OpsLINEAR{}],              Nil{}},   # 193
    O.PMEntry{17, [O.OpsSOURCE{}],              Nil{}},   # 194
    O.PMEntry{18, [O.OpsPROGRAM{}],             [O.OpsSINK{}]},                     # 195
    O.PMEntry{19, [O.OpsPROGRAM{}],             [O.OpsSINK{}, O.OpsLINEAR{}]},      # 196
    O.PMEntry{20, [O.OpsPROGRAM{}],             [O.OpsSINK{}, O.OpsLINEAR{}, O.OpsSOURCE{}]},       # 197
    O.PMEntry{21, [O.OpsPROGRAM{}],             [O.OpsSINK{}, O.OpsLINEAR{}, O.OpsSOURCE{}, O.OpsBINARY{}]}]}  # 198

def tensor_table() -> O.PMEntrys:
  O.PMEntrys{List.append(&2, O.PMEntry, O.PMEntrys.es(tensor_own()), O.PMEntrys.es(bump(22, shared_table())))}

def te_dispatch(tag: U32, +fx: F.Folded, +self: U32) -> O.Verdict:
  match tag:
    case 0:
            O.pm_when(Bool.and(sp_op_in(fx, self, OP_FUN1()), nsrc_is(fx, self, 1)),
                      sp_vb(Bool.or(sp_is_float(fx, self), sp_base_invalid(fx, sp_src(fx, self, 0)))))
    case 1:
            O.pm_when(Bool.and(sp_op(fx, self, O.OpsBUFFER{}), nsrc_ge(fx, self, 1)),
                       sp_vd(sp_tri_v(Bool.and(Pa.ok(pa_of(fx, self)), addr_eq(addr_of(sp_addr(fx, self)), S.AGlobal{})), H.when_some(&1, &1, Bool, Maybe<&1, Bool>, (valid_device_range(Pa.dev(pa_of(fx, self)), (sp_srcs(fx, self)), fx)), v => Some{Bool.and((Bool.and(Pa.size(pa_of(fx, self)), Bool.and(dopt_is(Pa.dev(pa_of(fx, self))), Pa.buf(pa_of(fx, self))))), v)}, None{}))))
    case 2: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsALLOC{}), nsrc_ge((fx), (self), 1)), sp_vb(H.when_some(&1, &2, Bool, Bool, (valid_device_range(Pa.dev(pa_of((fx), (self))), sp_srcs((fx), (self)), (fx))), v => Bool.and(Bool.and(Bool.and(Pa.ok((pa_of((fx), (self)))), Bool.and(Bool.not(Pa.buf((pa_of((fx), (self))))), Bool.or(Bool.not((Pa.size((pa_of((fx), (self)))))), (Pa.size((pa_of((fx), (self)))))))), Bool.and(Bool.or(addr_eq(((addr_of(sp_addr((fx), (self))))), S.AGlobal{}), is_reg_or_local(((addr_of(sp_addr((fx), (self))))))), Bool.or(dopt_none(Pa.dev((pa_of((fx), (self))))), Bool.and(addr_eq((addr_of(sp_addr((fx), (self)))), S.AGlobal{}), dopt_is(Pa.dev((pa_of((fx), (self))))))))), v), False{})))
    case 3:
            O.pm_when(Bool.and(sp_op(fx, self, O.OpsPARAM{}), nsrc_is(fx, self, 1)),
                      sp_vd(sp_tri(Bool.and(Pa.vrange(pa_of(fx, self)), Bool.and(addr_eq(addr_of(sp_addr(fx, self)), S.Aalu{}), sp_is_scalar(fx, self))), dopt_none(Pa.dev(pa_of(fx, self))))))
    case 4:
            O.pm_when(Bool.and(Bool.and(sp_op(fx, self, O.OpsSPECIAL{}), sp_src_dt(fx, self, 0, S.weakint())), nsrc_is(fx, self, 1)),
                      sp_vb(arg_str(sp_arg(fx, self))))
    case 5:
            O.pm_when(Bool.and(Bool.and(sp_op_in(fx, self, OP_REEXP()), nsrc_is(fx, self, 2)),
                             Bool.or(sp_is_int(fx, (sp_src(fx, self, 1))), sp_dt_is(fx, (sp_src(fx, self, 1)), S.void()))), O.VTrue{})
    case 6:
            O.pm_when(Bool.and(sp_op_in(fx, self, OP_PADSHRINK()), nsrc_is(fx, self, 3)),
                      sp_vb(sp_shape_same(fx, sp_src(fx, self, 1), sp_src(fx, self, 2))))
    case 7:
            O.pm_when(Bool.and(sp_op_in(fx, self, OP_PERMFLIP()), nsrc_is(fx, self, 1)),
                      sp_vb(H.when_some(&2, &2, List<&2, U32>, Bool, (arg_tuple(sp_arg(fx, self))), x => True{}, False{})))
    case 8: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsREDUCE{}), nsrc_ge((fx), (self), 1)), sp_vb(H.when_some(&1, &2, O.Op, Bool, (arg_reduce_op(sp_arg((fx), (self)))), r => Bool.and(O.GroupOp.reduce(r), (all_ints_or_weak(sp_src_from((fx), (self), 1), (fx), True{}))), False{})))
    case 9:
            O.pm_when(Bool.and(sp_op(fx, self, O.OpsCOPY{}), nsrc_ge(fx, self, 1)),
                      sp_vd(sp_tri_v(is_device(arg_dev(sp_arg(fx, self))), valid_device_range(dev_opt(arg_dev(sp_arg(fx, self))), sp_src_from(fx, self, 1), fx))))
    case 10: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsALLREDUCE{}), nsrc_is((fx), (self), 1)), sp_vb(H.when_some(&1, &2, O.Op, Bool, (arg_reduce_op_of_allred(sp_arg((fx), (self)))), r => Bool.and(O.GroupOp.reduce(r), (is_device(arg_allred_dev(sp_arg((fx), (self)))))), False{})))
    case 11: O.pm_when(sp_op((fx), (self), O.OpsUNSHARD{}), sp_vb(H.when_some(&2, &2, List<&2, U32>, Bool, (arg_tuple(sp_arg((fx), (self)))), a => Bool.and(U32.is_eq((sp_nsrc((fx), (self))), U32.add(1, len_of(a))), (all_weak(sp_src_from((fx), (self), 1), (fx), True{}))), False{})))
    case 12: O.pm_when(sp_op((fx), (self), O.OpsMSELECT{}), sp_vb(mselect_ok((fx), (self))))
    case 13: O.pm_when(sp_op((fx), (self), O.OpsMSTACK{}), sp_vb(mstack_body((fx), (self))))
    case 14: O.pm_when(Bool.and(sp_op_in((fx), (self), OP_DETACH()), nsrc_is((fx), (self), 1)), O.VTrue{})
    case 15: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsSTAGE{}), nsrc_ge((fx), (self), 1)), O.VTrue{})
    case 16: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsLINEAR{}), sp_dt_is((fx), (self), S.void())), O.VTrue{})
    case 17: O.pm_when(Bool.and(Bool.and(sp_op((fx), (self), O.OpsSOURCE{}), sp_dt_is((fx), (self), S.void())), nsrc_is((fx), (self), 0)), O.VTrue{})
    case 18: O.pm_when(Bool.and(sp_op(fx, self, O.OpsPROGRAM{}), Bool.and(sp_dt_is(fx, self, S.void()), Bool.and(nsrc_is(fx, self, 1), (sp_src_op(fx, self, 0, O.OpsSINK{}))))), O.VTrue{})
    case 19: O.pm_when(Bool.and(sp_op(fx, self, O.OpsPROGRAM{}), Bool.and(sp_dt_is(fx, self, S.void()), Bool.and(nsrc_is(fx, self, 2), (prog2.of(sp_src_op(fx, self, 0, O.OpsSINK{}), sp_src_op(fx, self, 1, O.OpsLINEAR{})))))), O.VTrue{})
    case 20: O.pm_when(Bool.and(sp_op(fx, self, O.OpsPROGRAM{}), Bool.and(sp_dt_is(fx, self, S.void()), Bool.and(nsrc_is(fx, self, 3), (prog2.of(prog2.of(sp_src_op(fx, self, 0, O.OpsSINK{}), sp_src_op(fx, self, 1, O.OpsLINEAR{})), sp_src_op(fx, self, 2, O.OpsSOURCE{})))))), O.VTrue{})
    case 21: O.pm_when(Bool.and(sp_op(fx, self, O.OpsPROGRAM{}), Bool.and(sp_dt_is(fx, self, S.void()), Bool.and(nsrc_is(fx, self, 4), (prog2.of(prog2.of(prog2.of(sp_src_op(fx, self, 0, O.OpsSINK{}), sp_src_op(fx, self, 1, O.OpsLINEAR{})), sp_src_op(fx, self, 2, O.OpsSOURCE{})), sp_src_op((fx), (self), 3, O.OpsBINARY{})))))), O.VTrue{})
    case _: sh_dispatch(U32.sub(tag, 22), fx, self)

def te_try(ts: O.PMEntrys, +fx: F.Folded, +self: U32, +e: O.PMEntry) -> O.Verdict:
  H.if_lazy(&2, O.Verdict,
    Bool.and(sp_claimed(O.PMEntry.ops(e), sp_ar(fx), self), sp_early(sp_ar(fx), self, O.PMEntry.rej(e))),
    u => te_dispatch(O.PMEntry.tag(e), fx, self), u => O.VSkip{})

def te_scan(+ts: O.PMEntrys, +fx: F.Folded, +self: U32, todo: List<&2, O.PMEntry>, acc: O.Verdict) -> O.Verdict:
  match todo:
    case Nil{}: acc
    case e <> t: te_scan(ts, fx, self, t, O.pm_keep(acc, te_try(ts, fx, self, e)))

def te_rewrite(+ts: O.PMEntrys, fx: F.Folded, self: U32) -> O.Verdict:
  te_scan(ts, fx, self, O.PMEntrys.es(ts), O.VSkip{})

def tensor_rewrite(fx: F.Folded, self: U32) -> O.Verdict:
  te_rewrite(tensor_table(), fx, self)

# `spec_program` -- spec.py:205-228. Nine rules, then `+ spec_shared`.
# spec.py:205 (UPat(GroupOp.All-{Ops.CONST}, dtypes.weaks), lambda: False)
# spec.py:208 (UPat(Ops.SHRINK, src=(UPat((Ops.PARAM, Ops.BUFFER, Ops.ALLOC, Ops.AFTER))
# spec.py:211 (UPat(GroupOp.Movement), lambda: False)
def OP_BA() -> List<&2, O.Op>:
  [O.OpsBUFFER{}, O.OpsALLOC{}]

# spec.py:214 (UPat((Ops.BUFFER, Ops.ALLOC), name="x"),
# spec.py:217 (UPat(Ops.CONST, arg=Invalid), lambda: False)
# spec.py:220 (UPat(Ops.IF, dtype=dtypes.void,
# spec.py:221 (UPat(Ops.ENDIF, dtype=dtypes.void, src=(UPat(Ops.IF),)), lambda: True)
# spec.py:224 (UPat(Ops.SPECIAL, src=(UPat(dtype=dtypes.i32),), name="s"), lambda s: isinstance(s.arg, str))
def program_own() -> O.PMEntrys:
  O.PMEntrys{[
    O.PMEntry{0, [O.OpsSPECIAL{}, O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsEXTERN{}, O.OpsNOOP{}, O.OpsREWRITE_ERROR{}, O.OpsPARAM{}, O.OpsREFPARAM{}, O.OpsCALL{}, O.OpsPROGRAM{}, O.OpsLINEAR{}, O.OpsSOURCE{}, O.OpsBINARY{}, O.OpsPYLITERAL{}, O.OpsSINK{}, O.OpsAFTER{}, O.OpsSTACK{}, O.OpsGETADDR{}, O.OpsINDEX{}, O.OpsSHRINK{}, O.OpsLOAD{}, O.OpsSTORE{}, O.OpsWMMA{}, O.OpsCAST{}, O.OpsBITCAST{}, O.OpsEXP2{}, O.OpsLOG2{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsRECIP{}, O.OpsNEG{}, O.OpsTRUNC{}, O.OpsADD{}, O.OpsMUL{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsTRUNCDIV{}, O.OpsMAX{}, O.OpsTRUNCMOD{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCMPEQ{}, O.OpsXOR{}, O.OpsOR{}, O.OpsAND{}, O.OpsTHREEFRY{}, O.OpsSUB{}, O.OpsFDIV{}, O.OpsPOW{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsWHERE{}, O.OpsMULACC{}, O.OpsBARRIER{}, O.OpsRANGE{}, O.OpsIF{}, O.OpsEND{}, O.OpsENDIF{}, O.OpsBACKEDGE{}, O.OpsCONTIGUOUS_BACKWARD{}, O.OpsDETACH{}, O.OpsSTAGE{}, O.OpsCOPY{}, O.OpsMSELECT{}, O.OpsMSTACK{}, O.OpsNATIVE{}, O.OpsRESHAPE{}, O.OpsPERMUTE{}, O.OpsEXPAND{}, O.OpsPAD{}, O.OpsUNSHARD{}, O.OpsREDUCE{}, O.OpsALLREDUCE{}],                   Nil{}},   # 204
    O.PMEntry{1, [O.OpsSPECIAL{}, O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsEXTERN{}, O.OpsNOOP{}, O.OpsREWRITE_ERROR{}, O.OpsPARAM{}, O.OpsREFPARAM{}, O.OpsCALL{}, O.OpsPROGRAM{}, O.OpsLINEAR{}, O.OpsSOURCE{}, O.OpsBINARY{}, O.OpsPYLITERAL{}, O.OpsSINK{}, O.OpsAFTER{}, O.OpsSTACK{}, O.OpsGETADDR{}, O.OpsINDEX{}, O.OpsSHRINK{}, O.OpsLOAD{}, O.OpsSTORE{}, O.OpsWMMA{}, O.OpsCAST{}, O.OpsBITCAST{}, O.OpsEXP2{}, O.OpsLOG2{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsRECIP{}, O.OpsNEG{}, O.OpsTRUNC{}, O.OpsADD{}, O.OpsMUL{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsTRUNCDIV{}, O.OpsMAX{}, O.OpsTRUNCMOD{}, O.OpsCMPLT{}, O.OpsCMPNE{}, O.OpsCMPEQ{}, O.OpsXOR{}, O.OpsOR{}, O.OpsAND{}, O.OpsTHREEFRY{}, O.OpsSUB{}, O.OpsFDIV{}, O.OpsPOW{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsWHERE{}, O.OpsMULACC{}, O.OpsBARRIER{}, O.OpsRANGE{}, O.OpsIF{}, O.OpsEND{}, O.OpsENDIF{}, O.OpsBACKEDGE{}, O.OpsCONTIGUOUS_BACKWARD{}, O.OpsDETACH{}, O.OpsSTAGE{}, O.OpsCOPY{}, O.OpsMSELECT{}, O.OpsMSTACK{}, O.OpsNATIVE{}, O.OpsRESHAPE{}, O.OpsPERMUTE{}, O.OpsEXPAND{}, O.OpsPAD{}, O.OpsUNSHARD{}, O.OpsREDUCE{}, O.OpsALLREDUCE{}],                   Nil{}},   # 205
    O.PMEntry{2, [O.OpsSHRINK{}],            Nil{}},   # 208
    O.PMEntry{3, [O.OpsRESHAPE{}, O.OpsEXPAND{}, O.OpsPERMUTE{}, O.OpsPAD{}, O.OpsSHRINK{}],                  Nil{}},   # 211
    O.PMEntry{4, OP_BA(),                    Nil{}},   # 214
    O.PMEntry{5, [O.OpsCONST{}],             Nil{}},   # 217
    O.PMEntry{6, [O.OpsIF{}],                Nil{}},   # 220
    O.PMEntry{7, [O.OpsENDIF{}],             [O.OpsIF{}]},   # 221
    O.PMEntry{8, [O.OpsSPECIAL{}],           Nil{}}]}  # 224

def program_table() -> O.PMEntrys:
  O.PMEntrys{List.append(&2, O.PMEntry, O.PMEntrys.es(program_own()), O.PMEntrys.es(bump(9, shared_table())))}

def pr_dispatch(tag: U32, +fx: F.Folded, +self: U32) -> O.Verdict:
  match tag:
    case 0: O.pm_when(Bool.and(Bool.not(U32.is_zero(((self)))), Bool.not(O.GroupOp.defines(O.Node.op(O.Arena.node(sp_ar(((fx))), ((self))))))), sp_vd(sp_tri(Bool.and(Bool.not(sp_op(((fx)), ((self)), O.OpsCAST{})), any_const(sp_srcs(((fx)), ((self))), ((fx)), False{})), False{})))
    case 1: O.pm_when(Bool.and(Bool.and(Bool.not(U32.is_zero((self))), Bool.not(sp_op((fx), (self), O.OpsCONST{}))), sp_is_weak((fx), (self))), O.VFalse{})
    case 2: O.pm_when(Bool.and(sp_op(((fx)), ((self)), O.OpsSHRINK{}), Bool.and(alt_of(sp_op_in(((fx)), (sp_src(((fx)), ((self)), 0)), [O.OpsPARAM{}, O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsAFTER{}]), sp_op(((fx)), (sp_src(((fx)), ((self)), 0)), O.OpsBITCAST{}), sp_op_in(((fx)), sp_src0(((fx)), (sp_src(((fx)), ((self)), 0))), [O.OpsPARAM{}, O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsAFTER{}])), Bool.and(alt_of(sp_src_op(((fx)), (sp_src(((fx)), ((self)), 2)), 0, O.OpsCONST{}), sp_src_op(((fx)), (sp_src(((fx)), ((self)), 2)), 0, O.OpsCAST{}), sp_op_in(((fx)), sp_src0(((fx)), (sp_src(((fx)), ((self)), 2))), [O.OpsCONST{}])), nsrc_is(((fx)), ((self)), 3)))), O.VTrue{})
    case 3: O.pm_when(O.GroupOp.movement(O.Node.op(O.Arena.node(sp_ar((fx)), (self)))), O.VFalse{})
    case 4:
            O.pm_when(Bool.and(sp_op_in(fx, self, OP_BA()), nsrc_is(fx, self, 1)),
                       sp_vb(Bool.and(Pa.ok(pa_of(fx, self)), is_reg_or_local(addr_of(sp_addr(fx, self))))))
    case 5: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsCONST{}), arg_const_invalid(sp_arg((fx), (self)))), O.VFalse{})
    case 6: O.pm_when(Bool.and(sp_op(((fx)), ((self)), O.OpsIF{}), Bool.and(sp_dt_is(((fx)), ((self)), S.void()), Bool.and(sp_src_dt(((fx)), ((self)), 0, S.boolean()), Bool.and(sp_src_in(((fx)), ((self)), 1, [O.OpsCAST{}, O.OpsINDEX{}, O.OpsSHRINK{}]), nsrc_is(((fx)), ((self)), 2))))), O.VTrue{})
    case 7: O.pm_when(Bool.and(sp_op(((fx)), ((self)), O.OpsENDIF{}), Bool.and(sp_dt_is(((fx)), ((self)), S.void()), Bool.and(sp_src_op(((fx)), ((self)), 0, O.OpsIF{}), nsrc_is(((fx)), ((self)), 1)))), O.VTrue{})
    case 8:
            O.pm_when(Bool.and(Bool.and(sp_op(fx, self, O.OpsSPECIAL{}), sp_src_dt(fx, self, 0, S.int32())), nsrc_is(fx, self, 1)),
                      sp_vb(arg_str(sp_arg(fx, self))))
    case _: sh_dispatch(U32.sub(tag, 9), fx, self)

def pr_try(ts: O.PMEntrys, +fx: F.Folded, +self: U32, +e: O.PMEntry) -> O.Verdict:
  H.if_lazy(&2, O.Verdict,
    Bool.and(sp_claimed(O.PMEntry.ops(e), sp_ar(fx), self), sp_early(sp_ar(fx), self, O.PMEntry.rej(e))),
    u => pr_dispatch(O.PMEntry.tag(e), fx, self), u => O.VSkip{})

def pr_scan(+ts: O.PMEntrys, +fx: F.Folded, +self: U32, todo: List<&2, O.PMEntry>, acc: O.Verdict) -> O.Verdict:
  match todo:
    case Nil{}: acc
    case e <> t: pr_scan(ts, fx, self, t, O.pm_keep(acc, pr_try(ts, fx, self, e)))

def pr_rewrite(+ts: O.PMEntrys, fx: F.Folded, self: U32) -> O.Verdict:
  pr_scan(ts, fx, self, O.PMEntrys.es(ts), O.VSkip{})

def program_rewrite(fx: F.Folded, self: U32) -> O.Verdict:
  pr_rewrite(program_table(), fx, self)

# `spec_hcq` -- spec.py:230-235. Two rules, then `+ spec_shared`. The device
# spec.py:231 (UPat(Ops.PROGRAM, dtypes.void, src=(UPat((Ops.BUFFER, Ops.PARAM)).or_after(),)),
def hcq_own() -> O.PMEntrys:
  O.PMEntrys{[
    O.PMEntry{0, [O.OpsGETADDR{}],  Nil{}},   # 228
    O.PMEntry{1, [O.OpsPROGRAM{}], Nil{}}]}  # 231

def hcq_table() -> O.PMEntrys:
  O.PMEntrys{List.append(&2, O.PMEntry, O.PMEntrys.es(hcq_own()), O.PMEntrys.es(bump(2, shared_table())))}

def hq_dispatch(tag: U32, +fx: F.Folded, +self: U32) -> O.Verdict:
  match tag:
    case 0: O.pm_when(Bool.and(sp_op(((fx)), ((self)), O.OpsGETADDR{}), Bool.and(sp_dt_is(((fx)), ((self)), S.uint64()), Bool.and(alt_of(sp_op_in(fx, (sp_src((fx), (self), 0)), ([O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsPARAM{}, O.OpsSHRINK{}, O.OpsBITCAST{}, O.OpsMSTACK{}, O.OpsMSELECT{}, O.OpsLINEAR{}])), sp_op(fx, (sp_src((fx), (self), 0)), O.OpsAFTER{}), sp_op_in(fx, sp_src0(fx, (sp_src((fx), (self), 0))), ([O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsPARAM{}, O.OpsSHRINK{}, O.OpsBITCAST{}, O.OpsMSTACK{}, O.OpsMSELECT{}, O.OpsLINEAR{}]))), nsrc_is(((fx)), ((self)), 1)))), sp_vb(is_device(arg_dev(sp_arg((fx), (self))))))
    case 1: O.pm_when(Bool.and(sp_op(((fx)), ((self)), O.OpsPROGRAM{}), Bool.and(sp_dt_is(((fx)), ((self)), S.void()), Bool.and(alt_of(sp_op_in(fx, (sp_src((fx), (self), 0)), ([O.OpsBUFFER{}, O.OpsPARAM{}])), sp_op(fx, (sp_src((fx), (self), 0)), O.OpsAFTER{}), sp_op_in(fx, sp_src0(fx, (sp_src((fx), (self), 0))), ([O.OpsBUFFER{}, O.OpsPARAM{}]))), nsrc_is(((fx)), ((self)), 1)))), O.VTrue{})
    case _: sh_dispatch(U32.sub(tag, 2), fx, self)

def hq_try(ts: O.PMEntrys, +fx: F.Folded, +self: U32, +e: O.PMEntry) -> O.Verdict:
  H.if_lazy(&2, O.Verdict,
    Bool.and(sp_claimed(O.PMEntry.ops(e), sp_ar(fx), self), sp_early(sp_ar(fx), self, O.PMEntry.rej(e))),
    u => hq_dispatch(O.PMEntry.tag(e), fx, self), u => O.VSkip{})

def hq_scan(+ts: O.PMEntrys, +fx: F.Folded, +self: U32, todo: List<&2, O.PMEntry>, acc: O.Verdict) -> O.Verdict:
  match todo:
    case Nil{}: acc
    case e <> t: hq_scan(ts, fx, self, t, O.pm_keep(acc, hq_try(ts, fx, self, e)))

def hq_rewrite(+ts: O.PMEntrys, fx: F.Folded, self: U32) -> O.Verdict:
  hq_scan(ts, fx, self, O.PMEntrys.es(ts), O.VSkip{})

def hcq_rewrite(fx: F.Folded, self: U32) -> O.Verdict:
  hq_rewrite(hcq_table(), fx, self)

# `spec_full` -- spec.py:238-250. Four rules, then
# spec.py:242 (UPat(Ops.END, src=(UPat(dtype=dtypes.void), UPat()), allow_any_len=True, name="x"),
# spec.py:246 (UPat(Ops.AFTER, src=(UPat(),), allow_any_len=True), lambda: True)
# spec.py:249 (UPat((Ops.LOAD, Ops.STORE)), lambda: True) -- all loads/stores
def full_own() -> O.PMEntrys:
  O.PMEntrys{[
    O.PMEntry{0, [O.OpsREWRITE_ERROR{}], Nil{}},   # 239
    O.PMEntry{1, [O.OpsEND{}],             Nil{}},   # 242
    O.PMEntry{2, [O.OpsAFTER{}],           Nil{}},   # 246
    O.PMEntry{3, [O.OpsLOAD{}, O.OpsSTORE{}], Nil{}}]}  # 249

def full_table() -> O.PMEntrys:
  O.PMEntrys{List.append(&2, O.PMEntry, (O.PMEntrys.es(full_own())), List.append(&2, O.PMEntry, (O.PMEntrys.es(bump(4, tensor_own()))), List.append(&2, O.PMEntry, (O.PMEntrys.es(bump(26, shared_table()))), List.append(&2, O.PMEntry, (O.PMEntrys.es(bump(60, program_own()))), (O.PMEntrys.es(bump(69, hcq_own())))))))}

# GETADDR rule (`spec.py:230`) went to `spec_shared`'s SINK rule (`spec.py:50`) and
# 27 / 60 / 69, so every tag past `full_own`'s four entered the WRONG table's dispatch;
def fu_dispatch.of(blk: U32, tag: U32, +fx: F.Folded, +self: U32) -> O.Verdict:
  match blk:
    case 1: te_dispatch(U32.sub(tag, 4), fx, self)
    case 2: sh_dispatch(U32.sub(tag, 26), fx, self)
    case 3: pr_dispatch(U32.sub(tag, 60), fx, self)
    case _: hq_dispatch(U32.sub(tag, 69), fx, self)

def fu_dispatch(+tag: U32, +fx: F.Folded, +self: U32) -> O.Verdict:
  match tag:
    case 0:
            O.pm_when(Bool.and(sp_op(fx, self, O.OpsREWRITE_ERROR{}), sp_dt_is(fx, self, S.void())),
                      sp_vb(arg_str(sp_arg(fx, self))))
    case 1: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsEND{}), Bool.and(sp_src_dt((fx), (self), 0, S.void()), nsrc_ge((fx), (self), 2))), sp_vb(Bool.and(arg_none(sp_arg((fx), (self))), all_int(sp_src_from((fx), (self), 1), (fx), True{}))))
    case 2: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsAFTER{}), nsrc_ge((fx), (self), 1)), O.VTrue{})
    case 3: O.pm_when(sp_op_in((fx), (self), [O.OpsLOAD{}, O.OpsSTORE{}]), O.VTrue{})
    case _: fu_dispatch.of(Bool.pick(U32, U32.is_lt(tag, 26), 1, Bool.pick(U32, U32.is_lt(tag, 60), 2, Bool.pick(U32, U32.is_lt(tag, 69), 3, 4))), tag, fx, self)

def fu_try(ts: O.PMEntrys, +fx: F.Folded, +self: U32, +e: O.PMEntry) -> O.Verdict:
  H.if_lazy(&2, O.Verdict,
    Bool.and(sp_claimed(O.PMEntry.ops(e), sp_ar(fx), self), sp_early(sp_ar(fx), self, O.PMEntry.rej(e))),
    u => fu_dispatch(O.PMEntry.tag(e), fx, self), u => O.VSkip{})

def fu_scan(+ts: O.PMEntrys, +fx: F.Folded, +self: U32, todo: List<&2, O.PMEntry>, acc: O.Verdict) -> O.Verdict:
  match todo:
    case Nil{}: acc
    case e <> t: fu_scan(ts, fx, self, t, O.pm_keep(acc, fu_try(ts, fx, self, e)))

def fu_rewrite(+ts: O.PMEntrys, fx: F.Folded, self: U32) -> O.Verdict:
  fu_scan(ts, fx, self, O.PMEntrys.es(ts), O.VSkip{})

# `spec_kernel_graph` -- spec.py:254-280. Thirteen rules and NOTHING appended:
# spec.py:258 (UPat(Ops.CONST, src=()), lambda: True) -- vconsts and shape args
# spec.py:259 (UPat(Ops.CAST, src=(UPat(Ops.CONST, src=()),)), lambda: True)
# spec.py:260 (UPat(Ops.STACK, name="s"),
# spec.py:263 (UPat(Ops.PARAM, src=(p_size,), name="x"), lambda x: isinstance(x.arg, ParamArg))
# spec.py:265 (UPat(Ops.BUFFER, name="x"), lambda x: isinstance(x.arg, ParamArg) and
# spec.py:267 (UPat(Ops.ALLOC, name="x"), lambda x: isinstance(x.arg, ParamArg) and
# spec.py:269 (UPat(Ops.BITCAST), lambda: True)
# spec.py:271 (UPat(Ops.MSTACK, name="x"),
# spec.py:272 (UPat(Ops.MSELECT, name="x"),
# spec.py:274 (UPat(Ops.RANGE, name="r"), lambda r: r.axis_type is AxisType.DEVICE)
# spec.py:276 (UPat(Ops.CALL, src=(UPat(tuple(OPAQUE_CALL_BODIES)),), allow_any_len=True), lambda: True)
# spec.py:278 (UPat(Ops.AFTER, src=(UPat(Movement|PARAM|AFTER|BUFFER|ALLOC|MSTACK|MSELECT|
def kernel_graph_table() -> O.PMEntrys:
  O.PMEntrys{[
    O.PMEntry{0,  [O.OpsSINK{}],      Nil{}},          # 256
    O.PMEntry{1,  [O.OpsCONST{}],     Nil{}},          # 258
    O.PMEntry{2,  [O.OpsCAST{}],      [O.OpsCONST{}]}, # 259
    O.PMEntry{3,  [O.OpsSTACK{}],     Nil{}},          # 260
    O.PMEntry{4,  [O.OpsPARAM{}],     Nil{}},          # 264
    O.PMEntry{5,  [O.OpsBUFFER{}],    Nil{}},          # 265
    O.PMEntry{6,  [O.OpsALLOC{}],     Nil{}},          # 267
    O.PMEntry{7,  [O.OpsBITCAST{}],   Nil{}},          # 269
    O.PMEntry{8,  [O.OpsMSTACK{}],    Nil{}},          # 271
    O.PMEntry{9,  [O.OpsMSELECT{}],   Nil{}},          # 272
    O.PMEntry{10, [O.OpsRANGE{}],     Nil{}},          # 274
    O.PMEntry{11, [O.OpsCALL{}],      Nil{}},          # 276
    O.PMEntry{12, [O.OpsAFTER{}],     Nil{}}]}         # 278

def kg_dispatch(tag: U32, +fx: F.Folded, +self: U32) -> O.Verdict:
  match tag:
    case 0: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsSINK{}), sp_dt_is((fx), (self), S.void())), O.VTrue{})
    case 1: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsCONST{}), nsrc_is((fx), (self), 0)), O.VTrue{})
    case 2: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsCAST{}), Bool.and(Bool.and(sp_src_op((fx), (self), 0, O.OpsCONST{}), U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(sp_ar((fx)), sp_src((fx), (self), 0))))), 0)), nsrc_is((fx), (self), 1))), O.VTrue{})
    case 3: O.pm_when(sp_op((fx), (self), O.OpsSTACK{}), sp_vd(sp_tri(all_const_or_param(sp_srcs((fx), (self)), (fx), True{}), True{})))
    case 4: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsPARAM{}), nsrc_is((fx), (self), 1)), sp_vb(Pa.ok(pa_of((fx), (self)))))
    case 5: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsBUFFER{}), nsrc_ge((fx), (self), 1)), sp_vb(H.when_some(&1, &2, Bool, Bool, (valid_device_range(Pa.dev(pa_of((fx), (self))), sp_srcs((fx), (self)), (fx))), w1 =>
                                                                                                        +v = w1
                                                                                                        Bool.and(Bool.and(Pa.ok(pa_of((fx), (self))), H.if_lazy(&2, Bool, (addr_eq((addr_of(sp_addr((fx), (self)))), S.AGlobal{})), w0 => (Pa.buf(pa_of((fx), (self)))), w0 => (is_reg_or_local(addr_of(sp_addr((fx), (self))))))), v), False{})))
    case 6: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsALLOC{}), nsrc_ge((fx), (self), 1)), sp_vb(H.when_some(&1, &2, Bool, Bool, (valid_device_range(Pa.dev(pa_of(fx, self)), sp_srcs(fx, self), fx)), v => Bool.and(Bool.and(Pa.ok(pa_of(fx, self)), Bool.and(addr_eq((addr_of(sp_addr(fx, self))), S.AGlobal{}), Bool.not(Pa.buf(pa_of(fx, self))))), v), False{})))
    case 7: O.pm_when(sp_op((fx), (self), O.OpsBITCAST{}), O.VTrue{})
    case 8: O.pm_when(sp_op((fx), (self), O.OpsMSTACK{}), sp_vb(mstack_body((fx), (self))))
    case 9: O.pm_when(sp_op((fx), (self), O.OpsMSELECT{}), sp_vb(mselect_ok((fx), (self))))
    case 10: O.pm_when(sp_op((fx), (self), O.OpsRANGE{}), sp_vb(H.when_some(&1, &2, O.AxisType, Bool, (arg_axis(sp_arg((fx), (self)))), at => O.eq_axis(at, O.AXIS_DEVICE{}), False{})))
    case 11: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsCALL{}), Bool.and(sh_23.body_op((fx), (self)), nsrc_ge((fx), (self), 1))), O.VTrue{})
    case 12: O.pm_when(Bool.and(sp_op((fx), (self), O.OpsAFTER{}), Bool.and(sp_src_in((fx), (self), 0, [O.OpsPARAM{}, O.OpsAFTER{}, O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsMSTACK{}, O.OpsMSELECT{}, O.OpsBITCAST{}, O.OpsRESHAPE{}, O.OpsEXPAND{}, O.OpsPERMUTE{}, O.OpsPAD{}, O.OpsSHRINK{}]), nsrc_ge((fx), (self), 1))), O.VTrue{})
    case _: O.VSkip{}

def kg_try(ts: O.PMEntrys, +fx: F.Folded, +self: U32, +e: O.PMEntry) -> O.Verdict:
  H.if_lazy(&2, O.Verdict,
    Bool.and(sp_claimed(O.PMEntry.ops(e), sp_ar(fx), self), sp_early(sp_ar(fx), self, O.PMEntry.rej(e))),
    u => kg_dispatch(O.PMEntry.tag(e), fx, self), u => O.VSkip{})

def kg_scan(+ts: O.PMEntrys, +fx: F.Folded, +self: U32, todo: List<&2, O.PMEntry>, acc: O.Verdict) -> O.Verdict:
  match todo:
    case Nil{}: acc
    case e <> t: kg_scan(ts, fx, self, t, O.pm_keep(acc, kg_try(ts, fx, self, e)))

def kg_rewrite(+ts: O.PMEntrys, fx: F.Folded, self: U32) -> O.Verdict:
  kg_scan(ts, fx, self, O.PMEntrys.es(ts), O.VSkip{})

def kernel_graph_rewrite(fx: F.Folded, self: U32) -> O.Verdict:
  kg_rewrite(kernel_graph_table(), fx, self)

# `type_verify` -- spec.py:36. It walks `ast.toposort()` and raises on the first

def topo_budget.f(xs: List<&2, O.Node>, acc: U32) -> U32:
  match xs:
    case Nil{}: acc
    case nd <> t: topo_budget.f(t, U32.add(acc, U32.from_nat(List.length(&2, U32, O.Node.src(nd)))))

def bad.pick(v: O.Verdict, i: U32) -> Maybe<&2, U32>:
  match v:
    case O.VTrue{}: None{}
    case _: Some{i}

def sh_verify(+ts: O.PMEntrys, +fx: F.Folded, rest: List<&2, U32>, bad: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match rest bad:
    case Nil{} _: bad
    case +i <> t None{}: sh_verify(ts, fx, t, bad.pick(sh_rewrite(ts, fx, i), i))
    case _ <> t Some{j}: Some{j}

def te_verify(+ts: O.PMEntrys, +fx: F.Folded, rest: List<&2, U32>, bad: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match rest bad:
    case Nil{} _: bad
    case +i <> t None{}: te_verify(ts, fx, t, bad.pick(te_rewrite(ts, fx, i), i))
    case _ <> t Some{j}: Some{j}

def pr_verify(+ts: O.PMEntrys, +fx: F.Folded, rest: List<&2, U32>, bad: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match rest bad:
    case Nil{} _: bad
    case +i <> t None{}: pr_verify(ts, fx, t, bad.pick(pr_rewrite(ts, fx, i), i))
    case _ <> t Some{j}: Some{j}

def hq_verify(+ts: O.PMEntrys, +fx: F.Folded, rest: List<&2, U32>, bad: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match rest bad:
    case Nil{} _: bad
    case +i <> t None{}: hq_verify(ts, fx, t, bad.pick(hq_rewrite(ts, fx, i), i))
    case _ <> t Some{j}: Some{j}

def fu_verify(+ts: O.PMEntrys, +fx: F.Folded, rest: List<&2, U32>, bad: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match rest bad:
    case Nil{} _: bad
    case +i <> t None{}: fu_verify(ts, fx, t, bad.pick(fu_rewrite(ts, fx, i), i))
    case _ <> t Some{j}: Some{j}

def kg_verify(+ts: O.PMEntrys, +fx: F.Folded, rest: List<&2, U32>, bad: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match rest bad:
    case Nil{} _: bad
    case +i <> t None{}: kg_verify(ts, fx, t, bad.pick(kg_rewrite(ts, fx, i), i))
    case _ <> t Some{j}: Some{j}

def buf_param() -> O.ParamArg:
  O.ParamArg{0, S.int32(), None{}, None{}, S.AGlobal{}, Some{S.D1{0}},
             False{}, None{}, Some{0}, False{}, None{}, None{}}

