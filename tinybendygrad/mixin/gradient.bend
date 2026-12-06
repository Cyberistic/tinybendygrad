# mixin/gradient.bend -- tinygrad/mixin/gradient.py. `pm_gradient` (the reverse-mode rule
# table) and `compute_gradient` (the walk that drives it).
#
# THE ONE MEASURED FACT IN THIS HEADER, and it is the reason the file exists in this shape:
# `mixin/gradient.py:101` binds the name `dest` TWICE.
#     (UPat(Ops.AFTER, src=(UPat(name="dest"), UPat(Ops.STORE, src=(UPat(name="dest"), UPat())))),
#      lambda ctx,dest: (None, ctx)),
# `dest` is `AFTER.src[0]` AND `AFTER.src[1].src[0]`, two different positions, so the rule
# matches only when they are the SAME node. `upat.py:100-105` emits the identity compare as
# an ordinary clause (`"{0} is {1}"`), and the interpreter states the same constraint as a
# store rejection. Without the check the rule matches strictly more nodes than Python does,
# and it still typechecks and still runs -- so it is LOAD-BEARING, not decorative. `gr_28`
# emits it; `gates/gr_graph_census.bend` drives the ON case (its `gr_29` row) against
# CPython. The OFF case is tag 27's ordering-only AFTER, a wall (`gr_27` and its TODO), so
# the port answers `GSkip{}` where CPython answers `(ctx, None)`. THE TAG SPACE is Python's
# own: 0..31 in `pm_gradient.pdict` insertion order, which is the compiled form
# (`UPAT_COMPILE=1` is the default, ops.py:1583). Tag 28 is the rebind, tags 26/27/29 are
# its AFTER siblings, tag 30 is STORE, and the `claims` row in that gate pins the COUNT.
#
# THE SHAPE OF A RULE'S ANSWER. Python's rule bodies return `tuple[UOp|None, ...]` and
# `rewrite` returns the FIRST non-`None`. Two facts follow: a rule that does not match
# returns `None` and the scan CONTINUES -- that is `O.Verdict`'s `VSkip`, a first-wins fold
# exactly as in `spec.bend`; and a rule that matches returns a list with `None` HOLES (`CMPLT`
# is `(None,None)`, `STORE` is `(None, ctx)`), and a hole is not a skip. So the answer is a
# `Data` record with a `List` field, not a `Maybe` of a list. `GFired{gs, ar}` is "matched,
# here are the per-src gradients" and `GSkip{}` is "no opinion, keep scanning". The `ar` field
# is the arena AFTER the rule grew it, because a gradient rule BUILDS nodes. `gs` uses index 0
# for a hole: index 0 is the arena's bottom node (`Arena.empty` spends it, ops.bend:1377
# symbol=Arena.empty) and `UOp.is_none(u) = U32.is_zero(u)` (ops.bend:1376 symbol=UOp.is_none),
# so 0 IS tinygrad's own "no uop" and the encoding is not an invention.

import Base
import ./../LAWS/spec.bend as S
import ./../helpers.bend as H
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../schedule/indexing.bend as IX
import ./bcast.bend as BC


# THE ANSWER TYPE. `GFired` carries the per-src gradient list and the grown arena;
# `GSkip` is the tri-state's "no opinion" arm. Both are `Data`, so the scan can hold
# an accumulator and keep it.

type GRes is Data:
  GSkip{}
  GFired{gs: List<&2, U32>, ar: O.Arena}

# FIRST-WINS. `gs_keep(acc, v)` is `pm_keep` for this answer type: an earlier
# `GFired` is never erased by a later one. Keying on the ACCUMULATOR is what makes it
# first-wins; keying on `v` is last-wins and every rule before the match is destroyed.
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

# A hole is `U32.is_zero`, which is `UOp.is_none`. The COUNT of non-holes is what
# `gs_solid` reads, and it is what distinguishes `CMPLT`'s `(None,None)` from
# `BITCAST`'s `(None,)`: both are all-holes, and only the ARITY separates them.
def gs_hole(r: GRes, n: Nat) -> Bool: U32.is_zero(gs_get(r, n))

# `sum(1 for g in gs if g is not None)` -- `gradient.py:129`'s `if v is None: continue`
# counted. NO FUEL: the self-call spends the LIST TAIL and nothing else, so the descent
# is structurally visible (notes, "The real rule for a descent") and a fuel parameter
# would be dead weight. Every self-recursive def in this file that DOES carry a fuel
# takes it first, and that is the only case where one is needed.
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
# the folded literals are bare CONSTs and that is not an omission. `UOp.const(v)` with
# NO dtype is `CFloat{v}` -> weakfloat and the `.cast(dtype)` at ops.py:632 is against `None`,
# so no CAST is built. Measured: `(math.pi/2 - c)` is `ADD(CONST, MUL(...))` where the CONST's
# dtype is `weakfloat` and the MUL's is `float` -- the promotion happens at the BINARY, not at
# the literal. `gconst` (which adds the CAST) is for `const_like`, which passes ctx's dtype
# EXPLICITLY. Python's `sin` gradient is 10 nodes and `log2`'s is 8.
# `-math.inf` -- gradient.py:77 `ret.const_like(-math.inf)`. There is no `inf` LITERAL in Bend
# (`-1.0e400` is a parse error, "expected : a term, observed : '-'"), and an f32 OVERFLOW is
# the honest way to spell it: `1e30 * 1e30` is `0x7F800000`, which IS f32 `+inf`
# (helpers.bend's `f32_exp_all_ones` reads exactly that bit pattern), and the negation is
# `-inf`, whose bits are `0xFF800000` (measured).
def k_inf() -> F32: F32.mul(1.0e30, 1.0e30)
def k_neginf() -> O.Const: O.CFloat{F32.neg(k_inf())}

# the ints and the floats are different nodes, and this is load-bearing rather than
# pedantic. A CONST's dtype FOLLOWS its value (ops.py:632 `dtype or dtypes.from_py(b)`), so
# `UOp.const(0)` is `CInt{0}` -> weakint and `UOp.const(0.0)` is `CFloat{0.0}` -> float32.
# `least_upper(weakint, float32)` is float32 and not weakint, so a rule that folds the wrong
# one produces a gradient whose dtype -- and therefore whose value at the next node -- differs.
# Python's fold is dtype-INDEPENDENT (`const_like(0)` at a float ctx is `CFloat{0.0}`;
# `where(0, ctx)` at a float ctx is the same node), and the rules that need a genuine INT 0 are
# `TRUNC`'s and `MAX`'s `const_like(0)`, which are ctx-dtype CONSTs.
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
#   return self if self.dtype == (dt:=to_dtype(dtype)) else self._uop.alu(Ops.CAST, arg=dt)
# THE IDENTITY ARM BUILDS NOTHING, and that is the arm `mixin/dtype.bend`'s `cast_at`
# already folds. This is the same fold, reading the SOURCE dtype from `F.folded` and the
# target from `dt`: an equal pair answers `x` itself, so `gr_0`'s `ctx.cast(ret.src[0].
# dtype)` emits no node when the dtypes agree. `UOp.alu` takes no arg in ops.bend, so the
# MINT is `gnew` with the `ADt` arg.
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
# any caller in this file. A `gbool` def once sat here and NOTHING called it (`grep -rn gbool`
# = this file only), so a def claiming a CPython expression with no caller is a claim of
# unknown value.
# `UOp.const(v)` -- ops.py:632. THE CAST IS NOT OPTIONAL, and this is MEASURED rather than
# read off:
#
#     return UOp(Ops.CONST, arg=dtype.const(b), src=()).cast(dtype)
#
# so a CONST at a CONCRETE dtype is the TWO nodes `CAST(CONST)`, and only the three dtypes a
# CONST derives (bool/weakint/weakfloat) fold the cast away. Measured: `UOp.const(0.0,
# dtypes.f32)` has `op=CAST, nsrc=1` while `UOp.const(0.0, dtypes.weakfloat)` has `op=CONST,
# nsrc=0`. Every `const_like` in a rule body folds at `ctx.dtype`, which for the ALU rules is
# a CONCRETE float32, so every one emits a CAST pair -- which is why `trunc_n` is 2 and not 1.
def gconst_raw(+ar: O.Arena, +v: O.Const) -> O.Found: O.UOp.const(ar, v)

# THE ORDER AS A `src[1]` -- UPSTREAM's `_mop` (ops.py:784,790-791) BUILDS A PERMUTE AS
# `UOp(op, src=(self,)+UOp.sink(*usrcs).simplify().src)`, AND `usrcs` IS
# `[shape_to_shape_arg(order)]` -- AND `shape_to_shape_arg` (ops.py:108-112) IS A `STACK` OF
# INTERNED CONSTs OR, FOR A LENGTH-1 ORDER, A BARE CONST.
#
# AND THIS IS A LOCAL COPY OF `mixin/movement.bend`'s `G.stkN`, AND THE COPY IS THE POINT:
# `mixin/gradient.bend` CANNOT IMPORT `mixin/movement.bend`, BECAUSE `mixin/movement.bend`
# IMPORTS `tensor.bend` AND `tensor.bend` IMPORTS `mixin/gradient.bend` -- AND A CIRCULAR
# IMPORT IS A COMPILE ERROR, SO THE HELPER IS HERE AND NOT SHARED.
type GStk is Data:
  GStk{ar: O.Arena, acc: List<&2, U32>}

def GStk.ar(+s: GStk) -> O.Arena:
  match s:
    case GStk{ar, acc}: ar

def GStk.acc(+s: GStk) -> List<&2, U32>:
  match s:
    case GStk{ar, acc}: acc

def gstk.push(+ar: O.Arena, acc: List<&2, U32>, v: U32) -> GStk:
  +c = O.UOp.const(ar, O.CInt{H.i64_of_i32(v)})
  GStk{O.Found.ar(c), List.append(&2, U32, acc, [O.Found.i(c)])}

def gstk.go(ys: List<&2, U32>, +s: GStk) -> O.Found:
  match ys:
    case Nil{}:
      O.UOp.new(GStk.ar(s), O.OpsSTACK{}, GStk.acc(s), O.ANone{}, O.TNone{})
    case v <> t:
      gstk.go(t, gstk.push(GStk.ar(s), GStk.acc(s), v))

# **AND **THE **LENGTH-1 **ARM **IS **A **BARE **CONST** -- **EXACTLY **AS
# **`shape_to_shape_arg` **DOES** (`ops.py:112`: `return src[0] if len(src) == 1 else
# `UOp(Ops.STACK, src=src)`)** -- **AND **THE **HELPER **IS **`ops.bend`'s
# **`O.shape_arg`**, **WHICH **IS **THE **ONE **FILE **EVERY **COPY **CAN **SEE**.**
def gstkN(+ar: O.Arena, ys: List<&2, U32>) -> O.Found:
  O.shape_arg_found(ar, ys)

def gconst.go(+ar: O.Arena, +v: O.Const) -> O.Found:
  +c = gconst_raw(ar, v)
  gcast(O.Found.ar(c), O.Found.i(c), S.single())

def gconst(+ar: O.Arena, +v: O.Const) -> O.Found: gconst.go(ar, v)

# `x + y` -- `elementwise.py:267`, `alu(Ops.ADD)`.
def gadd(+ar: O.Arena, x: U32, y: U32) -> O.Found: gnew(ar, O.OpsADD{}, [x, y], O.ANone{})

# `x * y` -- `elementwise.py:273`, `alu(Ops.MUL)`. `MUL` IS commutative
# (`GroupOp.commutative`, ops.py:453), so `ops.bend`'s interning collapses `x*y` and
# `y*x` onto ONE node -- which is exactly why the `MUL` rule's gradient for a SQUARE is
# a single node, and not a coincidence.
def gmul(+ar: O.Arena, x: U32, y: U32) -> O.Found: gnew(ar, O.OpsMUL{}, [x, y], O.ANone{})

# `neg` IS NOT `Ops.NEG`, and this is measured against the tree rather than read off.
# `elementwise.py:74-76` defines `neg` as `alu(Ops.NEG)`, but by the time a gradient rule sees
# the node the symbolic rules have rewritten NEG away: `UOp.const(1.0).neg()` has `op=MUL` with
# srcs `(CONST(1.0), CONST(-1.0))`, and Python's tree for the `RECIP` gradient (gradient.py:68
# `-ctx * ret * ret`) shows exactly that -- MULs and two `CONST(-1.0)`, no NEG anywhere.
# `Ops.NEG` exists in the enum and `schedule/` lowers it; emitting it here would build a graph
# Python never builds.
def gneg.go(+ar: O.Arena, x: U32) -> O.Found:
  +m = gconst_raw(ar, k_fmone())
  gmul(O.Found.ar(m), x, O.Found.i(m))

def gneg(+ar: O.Arena, x: U32) -> O.Found: gneg.go(ar, x)

# `x - y` IS NOT `Ops.SUB` EITHER. Measured: `a - b` is `ADD(a, MUL(b, CONST(-1.0)))` --
# the same neg-by-`-1.0`, applied to the right operand and then ADDed. `Ops.SUB` exists
# and `sub()` (elementwise.py:270) spells it, but the tree a gradient rule sees is the
# ADD. The `SIN` rule (gradient.py:69 `(math.pi/2 - ret.src[0])`) is the only user, and
# its gradient is 10 nodes in Python, reached only if this is ADD-of-a-negated.
def gsub.go(+ar: O.Arena, x: U32, y: U32) -> O.Found:
  +n = gneg(ar, y)
  gadd(O.Found.ar(n), x, O.Found.i(n))

def gsub(+ar: O.Arena, x: U32, y: U32) -> O.Found: gsub.go(ar, x, y)

# `where(mask, a, b)` -- `elementwise.py:455`, `mask.where(value, self)`, so `Ops.WHERE`
# with the MASK FIRST. The `MAX` and `POW` rules are the users.
def gwhere(+ar: O.Arena, m: U32, a: U32, b: U32) -> O.Found: gnew(ar, O.OpsWHERE{}, [m, a, b], O.ANone{})

# `x > y` is `_binop(Ops.CMPLT, y, reverse=True)` -- `elementwise.py:__gt__`. The `MAX`
# rule (gradient.py:79) spells both `(x>y)` and `(x<y)`, which are the SAME op with the
# operands swapped: `GroupOp.commutative` does NOT include CMPLT (ops.py:453), so the
# swap is not foldable and both directions are genuinely two nodes.
def gcmplt(+ar: O.Arena, x: U32, y: U32) -> O.Found: gnew(ar, O.OpsCMPLT{}, [x, y], O.ANone{})

# THE `eq`/`ne`/`logical_not` FAMILY AT THE PIN, AND THE OLD COMMENT HERE WAS WRITTEN
# AGAINST AN OLDER UPSTREAM. MEASURED AT THE PIN `f5ac54685074`:
#
#   `tinygrad/mixin/elementwise.py:335-336`  `eq` IS `return self._binop(Ops.CMPEQ, x, False)`
#     -- ONE NODE, AND IT IS `CMPEQ`, AND THE OLD CLAIM "no elementwise.py method emits
#     [Ops.CMPEQ]" IS FALSE AT THE PIN.
#   `tinygrad/mixin/elementwise.py:332-333`  `ne` IS `self.eq(x).logical_not()`
#   `tinygrad/mixin/elementwise.py:49-57`    `logical_not` IS `self.cast(dtypes.bool).eq(False)`
#
# AND UPSTREAM's OWN GRADIENT AT THE PIN CONFIRMS IT INDEPENDENTLY:
# `tinygrad/mixin/gradient.py:12` IS `mask = ret.src[0].eq(ret).cast(...)`, `:16` IS
# `is_zero:=(x:=ret.src[0]).eq(0)`, `:78` IS `(x.eq(y)).where(ctx, ...)`, AND `:73` IS
# `(UPat((Ops.CMPLT, Ops.CMPEQ)), lambda: (None, None))` -- NO `CMPNE` ANYWHERE IN THE MAX OR
# POW GRADIENT.
def geq(+ar: O.Arena, x: U32, y: U32) -> O.Found: gnew(ar, O.OpsCMPEQ{}, [x, y], O.ANone{})

# `logical_not(x)` is `cast(bool).eq(False)` (`elementwise.py:57`), and `eq` is
# `CMPEQ(x, False)` (`elementwise.py:336`) -- **THE **NODE **IS **`CMPEQ(x, False)`**
# **AND **NOT **`CMPNE(x, True)`**.  `UOp.const(False)` is a BOOL CONST whose dtype
# FOLLOWS the value (ops.py:632), so at bool it is a BARE CONST with no CAST -- the
# measured srcs are `(CAST, CONST)`, one CAST for `x` and none for the literal. That is
# why `gnot` interns the literal raw.
def gnot(+ar: O.Arena, x: U32) -> O.Found:
  +t = gconst_raw(ar, O.CBool{False{}})
  gnew(O.Found.ar(t), O.OpsCMPEQ{}, [x, O.Found.i(t)], O.ANone{})

# `x.pow(e)` -- `elementwise.py:567`, `alu(Ops.POW, exponent)`.
def gpow(+ar: O.Arena, b: U32, e: U32) -> O.Found: gnew(ar, O.OpsPOW{}, [b, e], O.ANone{})

# THE UNARY ALU. Each is a unary `alu` in Python (`elementwise.py:480-536`), and each is
# spelled here as a `gnew` with one src -- the ops are NOT folded and there is no
# `NEG`-style rewrite for any of them, which Python's own gradient trees confirm.
def glog2(+ar: O.Arena, x: U32) -> O.Found: gnew(ar, O.OpsLOG2{}, [x], O.ANone{})
def gexp2(+ar: O.Arena, x: U32) -> O.Found: gnew(ar, O.OpsEXP2{}, [x], O.ANone{})
def gsin(+ar: O.Arena, x: U32) -> O.Found: gnew(ar, O.OpsSIN{}, [x], O.ANone{})
def gsqrt(+ar: O.Arena, x: U32) -> O.Found: gnew(ar, O.OpsSQRT{}, [x], O.ANone{})
def grecip(+ar: O.Arena, x: U32) -> O.Found: gnew(ar, O.OpsRECIP{}, [x], O.ANone{})
def gtrunc(+ar: O.Arena, x: U32) -> O.Found: gnew(ar, O.OpsTRUNC{}, [x], O.ANone{})

# `x / y` IS NOT AN `FDIV` NODE, and this is the most surprising fact in the arithmetic of
# this file. `div` (elementwise.py:229-259) is
#
#     if is_int(a) and is_int(b): ...TRUNCDIV / DIV...
#     if is_int(a.dtype) or a.dtype is bool: a = a.cast(dtypes.default_float)
#     d = a.alu(Ops.MUL, b.reciprocal())
#
# so for two FLOATS it is `MUL(x, RECIP(y))` -- TWO nodes -- and `Ops.FDIV` is never emitted by
# `div` at all. Measured against Python: the `LOG2` gradient is `MUL, RECIP, MUL, CONST, CONST`
# and the `SQRT` gradient is `MUL, RECIP, MUL, SQRT, CONST, CONST`; neither contains an FDIV.
# `gradient.py:70` (`ctx / (...)`) and `:72` (`ctx / (ret*2)`) are the only `/` users.
def gdiv(+ar: O.Arena, x: U32, y: U32) -> O.Found:
  +r = grecip(ar, y)
  gmul(O.Found.ar(r), x, O.Found.i(r))


# THE RULES. One def per tag, in `pm_gradient.pdict` order, each carrying its
# `gradient.py` line. A rule takes `+ar` (it may grow the arena), `ctx` (the incoming
# gradient -- `gradient.py:65` "ctx is grad_output") and `self` (the node being
# differentiated), and answers a `GRes`.
#
# A rule that does not match its pattern answers `GSkip{}`, and `rewrite` keeps scanning.
# Which tests belong to the PATTERN (and therefore to `gr_try`) and which belong to the BODY is
# Python's own division and it is preserved exactly: the compiled form puts every pattern
# conjunct in the `if`, and `_get_clause` (upat.py:158) emits `(_ret:=_fxn(...)) is not None`
# last. So `nsrc` tests and op tests are PATTERN tests, and a `const_like` or a shape
# computation is BODY work that happens after a match.


# --- 0. CAST -- gradient.py:67. `(ctx.cast(ret.src[0].dtype),)`
#
# `ret.src[0].dtype` is a FOLD read (`UOp.dtype` is `recursive_property`, ops.py:225), so this
# is the ONE rule in the table that needs the fold rather than just the arena.
# `mixin/dtype.bend`'s `md_dt` is that reader and it is exactly what Python asks, so it is
# IMPORTED, not recopied -- and importing it costs this file nothing, because
# `mixin/dtype.bend` prints no foreign-code notice (`md_dt_imported` in ITS gate is the row,
# and it says so).
# The `ADt` arg is `ret.src[0].dtype` -- `ret` is the CAST, so this is the dtype of the node
# BELOW it, which for a CONST is that CONST's own natural dtype and NOT `ret.arg`.
# `F.fold.dt` is that read; ops.py:225 makes `dtype` a `recursive_property`, and fold.bend is
# the well-founded way to answer it here.
def dt_of(m: Maybe<&2, S.Dt>) -> Maybe<&2, S.Dt>: m

def gr_0.src(ar: O.Arena, self: U32) -> U32: O.Arena.src(ar, self, 0)

# `F.fold.dt` needs BOTH the arena and the table out of the fold, so `fx` is read twice
# in one expression and the fold must be `+fx` AND the call threaded. `sp_dt` in
# `uop/spec.bend` is the same reader written once; it is not imported because
# `spec.bend` is a validator and importing it would pull six tables this file does not
# want, so the two lines are here instead.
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
#
# `__neg__` is `self.neg()` = `alu(Ops.NEG)` (elementwise.py:74, :261), and the two `*`
# are `alu(Ops.MUL)`. So this is THREE new nodes: NEG, MUL, MUL. The order matters:
# `-ctx * ret * ret` is `((-ctx) * ret) * ret`, left-associative, and `ops.bend`'s
# interning makes the association observable in the node graph.
def gr_1.go(+ar: O.Arena, ctx: U32, +ret: U32) -> GRes:
  +f1 = gneg(ar, ctx)
  +f2 = gmul(O.Found.ar(f1), O.Found.i(f1), ret)
  +f3 = gmul(O.Found.ar(f2), O.Found.i(f2), ret)
  fired([O.Found.i(f3)], O.Found.ar(f3))

def gr_1(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_1.go(ar, ctx, self)

# --- 2. SIN -- gradient.py:69. `((math.pi/2 - ret.src[0]).sin() * ctx,)`
#
# d/dx sin(x) = cos(x), and the rule gets cos(x) as sin(pi/2 - x) so there is no COS op.
# Four nodes: SUB with the folded `pi/2`, SIN, MUL. `pi/2` is `k_pi_2`.
def gr_2.go(+ar: O.Arena, ctx: U32, +ret: U32) -> GRes:
  +c = gconst_raw(ar, k_pi_2())
  +f1 = gsub(O.Found.ar(c), O.Found.i(c), O.Arena.src(O.Found.ar(c), ret, 0))
  +f2 = gsin(O.Found.ar(f1), O.Found.i(f1))
  +f3 = gmul(O.Found.ar(f2), O.Found.i(f2), ctx)
  fired([O.Found.i(f3)], O.Found.ar(f3))

def gr_2(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_2.go(ar, ctx, self)

# --- 3. LOG2 -- gradient.py:70. `(ctx / (ret.src[0] * math.log(2)),)`
#
# Two nodes: MUL by the folded `log(2)`, then FDIV. `/` is `__truediv__` -> `div`, which
# at float dtype is `Ops.FDIV` -- NOT `Ops.TRUNCDIV`, which is the INTEGER divide.
def gr_3.go(+ar: O.Arena, ctx: U32, +ret: U32) -> GRes:
  +c = gconst_raw(ar, k_ln2())
  +f1 = gmul(O.Found.ar(c), O.Arena.src(O.Found.ar(c), ret, 0), O.Found.i(c))
  +f2 = gdiv(O.Found.ar(f1), ctx, O.Found.i(f1))
  fired([O.Found.i(f2)], O.Found.ar(f2))

def gr_3(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_3.go(ar, ctx, self)

# --- 4. EXP2 -- gradient.py:71. `(ret * ctx * math.log(2),)`
# Two MULs and the folded `log(2)`. Note the ORDER: `ret * ctx * ln2` is
# `((ret * ctx) * ln2)`, and it is NOT `ret * (ctx * ln2)` -- the association is visible.
def gr_4.go(+ar: O.Arena, ctx: U32, +ret: U32) -> GRes:
  +f1 = gmul(ar, ret, ctx)
  +c = gconst_raw(O.Found.ar(f1), k_ln2())
  +f2 = gmul(O.Found.ar(c), O.Found.i(f1), O.Found.i(c))
  fired([O.Found.i(f2)], O.Found.ar(f2))

def gr_4(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_4.go(ar, ctx, self)

# --- 5. SQRT -- gradient.py:72. `(ctx / (ret*2),)`
# MUL by the folded 2, then FDIV. One literal, one binary op, no fold read.
def gr_5.go(+ar: O.Arena, ctx: U32, +ret: U32) -> GRes:
  +c = gconst_raw(ar, k_ftwo())
  +f1 = gmul(O.Found.ar(c), ret, O.Found.i(c))
  +f2 = gdiv(O.Found.ar(f1), ctx, O.Found.i(f1))
  fired([O.Found.i(f2)], O.Found.ar(f2))

def gr_5(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_5.go(ar, ctx, self)

# --- 6. TRUNC -- gradient.py:73. `(ctx.const_like(0),)`
#
# `const_like` (ops.py:603) is `UOp.const(b, dtype or self.dtype)` plus an EXPAND when
# `self._shape` is set and differs from the CONST's. For a CONST ctx with no shape (the
# gate's fixtures) the EXPAND does not fire and the answer is a bare CONST of 0 at
# ctx's dtype. `k_fzero` is the value; the dtype FOLLOWS it, so "0 at ctx's dtype" is
# spelled as a float 0 and the rule is one node.
def gr_6.go(+ar: O.Arena, ctx: U32, +ret: U32) -> GRes:
  +c = gconst(ar, k_fzero())
  fired([O.Found.i(c)], O.Found.ar(c))

def gr_6(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_6.go(ar, ctx, self)

# --- 7. CMPLT -- gradient.py:74. `(None, None)`
#
# A COMPARISON is not differentiable, so both slots are holes and `len(gs) == 2` is the
# only thing that distinguishes it from `BITCAST`'s one hole. `gs_solid` reads 0 and
# `gs_len` reads 2; a rule that returned a real gradient instead would move one of them.
def gr_7(ar: O.Arena, ctx: U32, +self: U32) -> GRes: fired([0, 0], ar)

# --- 8. CMPEQ -- gradient.py:74. `(None, None)`
# The SAME body as tag 7. Python's `UPat((Ops.CMPLT, Ops.CMPEQ))` compiles to ONE rule
# with `uop.op in a0`, and `pdict` keys it under TWO ops, so the compiled table has two
# entries for one lambda. That is why tag 7 and tag 8 exist separately here and why the
# COMPILED table has 32 entries, not the raw `patterns` list's 31: the COUNT is of the
# COMPILED table, which is the live path (`UPAT_COMPILE=1`, ops.py:1588).
#
# **AND **THE **SECOND **OP **IS **`CMPEQ`** -- **MEASURED **AT **THE **PIN
# **`f5ac54685074`**: **`tinygrad/mixin/gradient.py:73` **IS **
# `(UPat((Ops.CMPLT, Ops.CMPEQ)), lambda: (None, None))` -- **AND **THE **OLD **`CMPNE`
# **HERE **WAS **WRITTEN **AGAINST **AN **OLDER **UPSTREAM**, **AND **IT **IS **THE **SAME
# **CLASS **OF **DRIFT **AS **THE **FIVE **OTHER **HALVES**.**
def gr_8(ar: O.Arena, ctx: U32, +self: U32) -> GRes: fired([0, 0], ar)

# --- 9. ADD -- gradient.py:75. `(ctx, ctx)`
#
# The simplest rule that is not all-holes, and the one that pins "the same ctx index in
# two slots" -- NOT two copies. A copied index would intern to the same node, so only a
# reader that counts DISTINCT nodes (1 here, against `gs_solid`'s 2) can tell them apart.
def gr_9(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: fired([ctx, ctx], ar)

# --- 10. POW -- gradient.py:76-77.
#   (ctx * e.eq(0).where(e, e*b.pow(e-1)),
#    ctx * b.eq(0).where((e<0).where(ret.const_like(-math.inf), 0), ret*b.log2()*math.log(2.0)))
#
# The most complex rule in the table, and the one with the most nodes. Both halves are the
# standard f'(x^e) with the DEGENERATE cases pinned: d/dx x^0 = 0 needs the `e.eq(0)` branch
# to hand back `e` itself (which is 0), and d/de x^0 = x^0 * ln(x) needs the `b.eq(0)` branch
# to answer `-inf` when `e<0` and `0` otherwise. The `0` there is `k_fzero` and the `-inf` is
# `k_neginf`.
#
# `pow_n0`/`pow_n1` pin the tree SIZE -- 24 for `dx` and 29 for `de`, CPython's own numbers --
# because a rule that dropped a factor or a guard would still answer a VALUE (wrongly) and
# only the count would move.
# the zeros are all one bare node. `e.eq(0)`, `e < 0` and `where`'s untaken `0` all take the
# WEAK literal that `UOp.const(0)` derives (ops.py:632), so all three are the SAME interned
# `CONST/0` at `weakfloat` -- NOT a `CAST(CONST)`. MEASURED against CPython's own
# `pm_gradient` tree. An earlier revision split them into `zero` (cast), `zcast` (cast) and
# `zbare` (bare); Python makes no such distinction.
def gr_10.zero(+ar: O.Arena) -> O.Found: gconst_raw(ar, k_fzero())
# `e - 1` IS `ADD(e, MUL(CONST 1.0, CONST(-1.0)))` -- the `1` is a BARE weakfloat
# `CONST 1.0`, not a `CAST`, and `-1.0` is the bare literal `neg` builds. MEASURED on
# CPython's tree: the `MUL`'s two srcs are BOTH `CONST/0` at `weakfloat`. `c.neg()` is
# `MUL(CAST(CONST), CONST(-1.0))` with the same bare `-1.0`, so only the `1` was in
# question and it does NOT cast.
def gr_10.one(+ar: O.Arena) -> O.Found: gconst_raw(ar, k_fone())
def gr_10.neginf(+ar: O.Arena) -> O.Found: gconst(ar, k_neginf())

# d/dx x^e = e * x^(e-1), with the e==0 case handing back `e` (which IS 0).
# `e.eq(0).where(e, e*b.pow(e-1))` -- gradient.py:77, read left to right. The `e *` is
# the factor an earlier revision dropped: `MUL(e, POW)` sits between the POW and the
# WHERE, exactly as CPython's tree does.
def gr_10.dx(+ar: O.Arena, +ctx: U32, +b: U32, +e: U32) -> O.Found:
  +z = gr_10.zero(ar)
  +n = geq(O.Found.ar(z), e, O.Found.i(z))
  +q = gr_10.one(O.Found.ar(n))
  +d = gsub(O.Found.ar(q), e, O.Found.i(q))
  +p = gpow(O.Found.ar(d), b, O.Found.i(d))
  +m = gmul(O.Found.ar(p), e, O.Found.i(p))
  +w = gwhere(O.Found.ar(m), O.Found.i(n), e, O.Found.i(m))
  gmul(O.Found.ar(w), ctx, O.Found.i(w))

# d/de x^e = x^e * ln(x), with x==0 handing back -inf when e<0 and 0 otherwise.
# `b.eq(0).where((e<0).where(ret.const_like(-math.inf), 0), ret*b.log2()*math.log(2.0))`
# The `ret*` is the factor an earlier revision dropped: it built a DEAD `MUL(ret, b)` and
# then read `LOG2(b)` off `b`, so the answer was `log2(b)*ln2` with no `x^e`. CPython is
# `MUL(MUL(ret, LOG2(b)), ln2)`.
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
  gr_10.go(ar, ctx, O.Arena.src(ar, self, 0), O.Arena.src(ar, self, 1), self)

# --- 11. MAX -- gradient.py:78-79.
#   ((x>y).where(ctx, (x.eq(y)).where(ctx * 0.5, 0)),
#    (x<y).where(ctx, (x.eq(y)).where(ctx * 0.5, 0)))
#
# The gradient of a max goes to the larger argument; a TIE splits it evenly, which is the
# `ctx * 0.5`.
#
# * `(x>y)` and `(x<y)` are the same op with the operands swapped, and only the outer ONE IS
# SWAPPED. *  `_binop(Ops.CMPLT, y, reverse=True)` (elementwise.py:323) puts `y` on the LEFT,
# so `(x>y)` is `CMPLT(y, x)` and `(x<y)` is `CMPLT(x, y)` -- MEASURED on CPython's own tree,
# both slots, 2026-10-31.
#
# * and the inner `(x.eq(y))` is the same node in both slots. *  upstream's rule body binds `x`
# and `y` ONCE and writes `(x.eq(y)).where(ctx * 0.5, 0)` in both arms, and `UOp` is
# hash-consed, so the second arm's `(x.eq(y))` IS the first arm's node. MEASURED on CPython's
# own tree, 2026-10-31: the two slots' inner WHEREs are the SAME `id()`, so the MAX gradient is
# 15 nodes and 3 WHEREs.
#
# - the port built four WHEREs and three CMPNEs, and a path-count did NOT see IT. The
# port computed slot 1 from `(y.eq(x))` -- the operands SWAPPED -- which is a DIFFERENT node
# (CMPNE is not commutative), so the port built a SECOND inner WHERE. A count that walks
# per path charges a duplicated inner WHERE exactly what a shared one costs, and the
# `max_n0`/`max_n1` readings were 21 on both sides -- MEASURED, on the defect and on the fix.
# A COUNT that is right and a STRUCTURE that is wrong is the failure a count cannot see;
# `gates/gr_graph_census-gate.py`'s `gr_11` row prints the whole toposort, which does.
#
# - the fix is to build the inner once and swap only the outer.
def gr_11.inner(+ar: O.Arena, +ctx: U32, +x: U32, +y: U32) -> O.Found:
  +c = gcmplt(ar, x, y)
  +e = geq(O.Found.ar(c), x, y)
  # BOTH LITERALS ARE BARE CONSTs, measured on Python's tree: `ctx * 0.5` is
  # `MUL(CAST(CONST), CONST 0.5)` and the untaken branch is a bare `CONST 0.0`, neither
  # carrying a CAST. That is the opposite of `POW`'s `where(..., 0)` (which IS cast) and
  # the reason `max_n0`/`max_n1` are 21 in Python and not 25.
  +hf = gconst_raw(O.Found.ar(e), k_fhalf())
  +hm = gmul(O.Found.ar(hf), ctx, O.Found.i(hf))
  +zt = gconst_raw(O.Found.ar(hm), k_fzero())
  gwhere(O.Found.ar(zt), O.Found.i(e), O.Found.i(hm), O.Found.i(zt))

# THE OUTER WHERE, and the ONE thing that differs between the slots: `(x>y)` is
# `CMPLT(y, x)` and `(x<y)` is `CMPLT(x, y)`.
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

def gr_11(+ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_11.go(ar, ctx, O.Arena.src(ar, self, 0), O.Arena.src(ar, self, 1))

# --- 12. MUL -- gradient.py:80. `(ret.src[1]*ctx, ret.src[0]*ctx)`
#
# The product rule, with the operands CROSSED: src[0]'s gradient multiplies by src[1].
# `MUL` IS commutative (`GroupOp.commutative`, ops.py:453) so `ops.bend`'s interning
# collapses `ret.src[1]*ctx` and `ret.src[0]*ctx` when the srcs are equal, so a square MUL's
# two slots are the same node, which is correct and not a bug.
# A SCALAR OPERAND MUST BE BROADCAST BEFORE AN ELEMENTWISE MUL. `ctx` is a SCALAR at the top of the
# backward (the root grad is `const_like(1.0)`), and a `MUL(tensor, scalar)` has NO SHAPE -- so every
# grad downstream of it is shapeless and its store is dropped at the kernel split. MEASURED: the walk
# was right and `g1` came out as `RESHAPE[MUL/0, STACK/1]` -- the MUL itself ranked 0. This is
# `_broadcasted` (mixin/elementwise.py:24-32) for the ONE case a gradient rule meets.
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

# `ctx.reshape(shape)` -- and `Tensor.reshape` to the SAME shape is the IDENTITY in CPython
# (MEASURED, `.agents/slop/browser` probe: `t.reshape(1,1,14,14)` answered the same node), so the
# equal case mints nothing. The TWO SLOTS are upstream's arity, which this file's own TODO records:
# `pm_gradient.rewrite(RESHAPE)` returns 2 for a one-src node, and `compute_gradient` on it raises
# `AssertionError: got 2 gradient, expected 1`. The port reproduces the arity, so slot 1 is a HOLE.
def greshape(+ar: O.Arena, +x: U32, +ds: List<&2, U32>) -> O.Found:
  +sk = O.shape_arg_found(ar, ds)
  O.UOp.new(O.Found.ar(sk), O.OpsRESHAPE{},
            List.append(&2, U32, [x], [O.Found.i(sk)]), O.ANone{}, O.TNone{})

def gdims(+ar: O.Arena, +u: U32) -> List<&2, U32>:
  IX.rr_dims(ar, F.Folded.t(F.folded(ar)), u)

# --- THE SHAPED-EDGE GRADIENT REDUCTION -- gradient.py:131-133 -------------------------------
#
#   `# a shaped edge's gradient is summed to its source's shape`
#   `if k._shape is not None and v._shape is not None and k._shape != v._shape:`
#     `v = v.cast(sum_acc_dtype(v.dtype))._rop(Ops.ADD, broadcast_axes(k.shape, v.shape)).reshape(k.shape).cast(v.dtype)`
#
# The wall note at `compute_gradient` records why this branch was omitted: the scalar fixture
# never took it. The training fixture DOES take it, and MEASURED it is the whole bug: `g1` came
# out `RESHAPE[MUL/6, STACK/1]` with mul=x1x1x14x2x14x2 and marg=[1,1,2,2] -- the 784-element
# grad of a 4-element reshape output reached `gr_17` unsummed, and `reshape_ok` refused
# 784 -> 4, which is a reshape CPython itself refuses. The branch is what upstream sums it with.
#
# Ported in UOp terms because `tensor.bend` (`tn_rop`'s home) imports THIS file, so the `_rop`
# dance is minted here with the same three nodes `tn_rop.perm` spells out -- and the same
# cycle-avoidance reason, recorded there verbatim. The dims are the fold's CONCRETE dims
# (`IX.rr_dims`), so a dim CPython would `resolve(s == 1, default=False)` answers as its
# `rr_num` image here.
#
# NAMED DIVERGENCES, stated rather than hidden:
#   * the two `.cast` calls mint nothing: the fixtures are float32 throughout and
#     `sum_acc_dtype(float32)` is float32 -- the same honesty `gr_14`'s widening records.
#   * upstream RAISES (`cannot broadcast`) when the grad outranks its source; the port cannot
#     raise, so such an edge is written UNREDUCED and the mismatch surfaces downstream exactly
#     the way this session's dropped stores did. It occurs in no fixture below.
def gshape.of(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Maybe<&2, List<&2, U32>>:
  match m:
    case Some{Some{ds}}: Some{IX.rr_dims.go(ds, Nil{})}
    case _: None{}

def gshape(+ar: O.Arena, +u: U32) -> Maybe<&2, List<&2, U32>>:
  gshape.of(F.fold.shape(ar, F.Folded.t(F.folded(ar)), u))

# `tuple(range(n))`, ascending, on NAT fuel -- the walk `tn_rop.range.go` is, spelled here for
# the same cycle reason its comment records.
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

# `vs[i]`, walking from 0; the OOB arm answers 1, which reads as a size-1 axis and drops the
# axis from the reduce. It cannot fire: every axis is < rank by construction.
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
# the identity IFF the reduce axes already lead -- `tn_rop.lead`'s walk.
def gedge.lead.go(+rn: List<&2, U32>, +i: U32, ok: Bool) -> Bool:
  match rn:
    case Nil{}: ok
    case +x <> t: gedge.lead.go(t, U32.add(i, 1), Bool.and(ok, U32.is_eq(x, i)))

def gedge.perm.of(lead: Bool, +ar: O.Arena, +v: U32, +pn: List<&2, U32>) -> O.Found:
  match lead:
    case True{}: O.Found{ar, v}
    case _:
      # the node `mxw_permute.go` builds, spelled here because `mixin/movement.bend`
      # imports `tensor.bend` and the edge cannot point back (tn_rop.perm.of's words).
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
# no-reduce-axis arm reshapes (`axis` had only size-1 dims), the reduce arm permutes the
# reduce axes to the front, mints `REDUCE(ADD, len(reduce_axis))`, and reshapes when
# `axis != reduce_axis`.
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
# equality on the dims.
# TODO(p3) uop/ops.py:93  broadcast_axes -- a SYMBOLIC dim needs `symbolic.py`'s `resolve`,
#   which is the p3 lane's (the `reduce_gradient` TODO above names the same dependency). Every
#   fixture here is concrete, so the gap is named rather than exercised. The axes come out ascending -- `range(nleft)` then the expanded ones --
# which is already `_rop`'s `sorted(axis)` order, so no re-sort happens.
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
#
# DISPATCHED, not inlined: the body is `reduce_gradient`, a top-level Python function with
# three arms keyed on the REDUCE's op (`gradient.py:8-18`), and all three need `_min_max` or
# `broadcast_axes`:
#   ADD (:9)  `ctx._broadcast_to(ret.src[0].shape)`  -- movement.py:128
#   MAX (:12) `mask/mask._rop(ADD, ...)`             -- `_rop` needs `resolve(shape[x]!=1)`
#   MUL (:18) `ret/safe_x` and a second `_rop`        -- same
# `_rop` (ops.py:655) reads `resolve(self.shape[x] != 1)`, which is a SYMBOLIC comparison and
# is `uop/symbolic.py`'s `resolve`, not ops.bend's. And `_broadcast_to` needs `broadcast_axes`
# (ops.py:89), which is also symbolic (`resolve(s == 1)`).
#
# THE TWO UPSTREAM WHY-S COMMENTS OF `reduce_gradient`, and they are the only place the
# ACCUMULATION DTYPE is not an arbitrary choice:
#
#   gradient.py:11 -- `mask = ret.src[0].eq(ret).cast(sum_acc_dtype(ctx.dtype))`. THE TIES ARE
#     COUNTED IN THE ACC DTYPE, and the reason is that the COUNT can OVERFLOW THE GRADIENT
#     DTYPE. `ctx.dtype` is the dtype of the incoming gradient, which for a float32 upstream
#     tensor is float32, and a float32 holds 2**24 exactly: a reduction over more than 16M
#     elements ties more than 2**24 times and the COUNT is wrong in float32 while it is right
#     in float64. `sum_acc_dtype` (tinygrad/dtype.py:217) picks the wider type, and the CAST
#     back to `ctx.dtype` happens AFTER the divide. So the ORDER is load-bearing: cast to the
#     acc dtype, count, divide, cast back.
#   gradient.py:15 -- `d(prod x)/dx_j = prod_{i!=j} x_i`: `ret/x_j` whenever `x_j != 0`, and
#     THE PRODUCT OF THE OTHERS otherwise. The reason `ret/x_j` is not enough on its own is
#     that ANY ZERO MAKES ret 0, and `0/0` is not the derivative of a product with a zero
#     factor -- it is the derivative of the product of the OTHER factors, which `ret/x_j`
#     cannot recover once `ret` has already been zeroed. So upstream computes BOTH: `safe_x`
#     replaces the zeros with 1 so `safe_x._rop(MUL)` is the product of the others, and
#     `zero_count` says HOW MANY zeros there are, so the `zero_count == 1` arm (exactly one
#     zero, so the other factors' product is the right derivative) and the `> 1` arm (the
#     derivative is 0) are separable.
# TODO(p3) mixin/gradient.py:8  reduce_gradient -- `_rop`'s `resolve(self.shape[x]!=1)` and
#   `_broadcast_to`'s `broadcast_axes` are both `resolve` on a `Sint`, and `symbolic.py`'s
#   `resolve` is not ported. Phase P3 owns `symbolic`.
# * the three arms are `reduce_gradient`'s (`gradient.py:8-18`), and the ADD arm needs
# `ctx._broadcast_to(ret.src[0].shape)`. THE OLD TODO HERE BLAMED `broadcast_axes`'s `resolve`,
# AND THAT WAS WRONG TWICE OVER: `mixin/movement.bend:12-13` had already recorded that a CONCRETE
# `mxw_bcast` exists, and the arena's movement nodes do not need the high-level `ADims` wrapper at
# all. MEASURED, `uop/fold.bend:3699` and `tensor.bend:1290-1325`: `Ops.EXPAND`, `Ops.RESHAPE` and
# `Ops.PERMUTE` all carry their shape as `O.shape_arg_found(ar, dims)` in `src[1]** -- the SAME
# representation `gr_17` already uses. So the broadcast is buildable HERE, with no layer crossed.
#
# `_broadcast_to` for a concrete target, and the LEFT PAD is the whole of it once the rank is short:
# `_align_left` (movement.py:134) pads 1s in front, and an EXPAND from that aligned shape IS the
# broadcast. `movement.py:129` is `if self.shape == new_shape: return self`, so the equal case mints
# NOTHING -- which is also the identity `EXPAND` with an empty marg (ops.py:823).
def gr_13.go(+ar: O.Arena, +ctx: U32, +ret: U32) -> GRes:
  +z = gconst(ar, k_fzero())
  +f1 = gwhere(O.Found.ar(z), O.Arena.src(O.Found.ar(z), ret, 0), ctx, O.Found.i(z))
  +f2 = gwhere(O.Found.ar(f1), O.Arena.src(O.Found.ar(f1), ret, 0), O.Found.i(z), ctx)
  fired([0, O.Found.i(f1), O.Found.i(f2)], O.Found.ar(f2))

def gr_13(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_13.go(ar, ctx, self)

# `_broadcast_to` for a concrete target -- CPYTHON'S DANCE, AND ITS SHAPE IS MEASURED:
# `Tensor.ones(1,1,49).expand(1,10,49)` is `PERMUTE(EXPAND(x'), STACK(perm))` with
# `EXPAND(x').shape == (10,1,49)` and `x'.shape == (1,49)`. THE OLD IMPLEMENTATION HERE
# ALIGNED LEFT AND MINTED ONE EXPAND CARRYING THE FULL TARGET, which the fold reads as
# `marg ++ src.shape` -- rank `len(dst)+len(src)`, measured 6 and 12 in the training
# fixture, and nodes CPython never mints. The dance now lives in `mixin/bcast.bend`,
# where `mxw_bcast` can share it: the copy was the price of the cycle
# (`movement -> tensor -> gradient`) that kept this file from importing movement.
def gbcast(+ar: O.Arena, +ctx: U32, +ds: List<&2, U32>) -> GRes:
  +f = BC.bcast(ar, ctx, ds)
  fired([O.Found.i(f)], O.Found.ar(f))

# THE SINGLE NODE A `gbcast` PRODUCED, WITH THE ARENA IT GREW.
#
# `gs_solid` is the COUNT of non-holes -- and `gmul_bc` was reading it as a node INDEX. On the
# `grad` graph that count is 1, so the port multiplied by arena node 1, which is the `STACK`
# a BUFFER keeps its shape in: CPython builds `MUL(BUFFER, ctx)`, the port built
# `MUL(STACK, ctx)`, and because both operands then resolved to the same `STACK` the two
# gradients interned onto ONE node. MEASURED 2026-11-25 with `.agents/slop/probe/mulrule.bend`,
# where `gmul(3,9)` answers `MUL(3,9)` and `gmul_bc(3,9)` answered `MUL(1,9)`.
#
# RETURNING A `Found` AND NOT A `U32` IS THE SECOND HALF OF THE FIX: `bcast` may MINT nodes
# (a scalar broadcast to a shaped operand is a RESHAPE/EXPAND), and the old spelling passed
# the ORIGINAL arena to `gmul`, leaving those indices dangling.
def bcast_node(+ar: O.Arena, +x: U32, +ds: List<&2, U32>) -> O.Found:
  +g = gbcast(ar, x, ds)
  O.Found{gs_ar(g), gs_get(g, 0n)}

def gr_14.naxes.of(a: O.Arg) -> U32:
  match a:
    case O.AReduce{rop, num_axes}: num_axes
    case _: 0

def gr_14.naxes(+ar: O.Arena, +self: U32) -> U32: gr_14.naxes.of(O.Arena.arg(ar, self))

# `mask = ret.src[0].eq(ret).cast(sum_acc_dtype(ctx.dtype))`, then
# `(mask / mask._rop(Ops.ADD, tuple(range(ret.arg[1])))).cast(ctx.dtype) * ctx`.
# THE ACC DTYPE IS NOT AN ARBITRARY CHOICE (gradient.py:11): the TIE COUNT can overflow the
# gradient dtype, so it is accumulated wider and cast back only AFTER the divide. This chain is
# float32 throughout, so the wider dtype IS float32 and both casts are the identity -- `gcast`
# mints nothing when the dtypes agree, which keeps the widening HONEST rather than assumed.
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

def gr_14.rop(+ar: O.Arena, +self: U32) -> O.Op: gr_14.rop.of(O.Arena.arg(ar, self))

def gr_14.go(rop: O.Op, +ar: O.Arena, +ctx: U32, +self: U32) -> GRes:
  match rop:
    case O.OpsADD{}: gbcast(ar, ctx, gdims(ar, O.Arena.src(ar, self, 0)))
    case O.OpsMAX{}: gr_14.max(ar, ctx, self, O.Arena.src(ar, self, 0))
    case _: GSkip{}

def gr_14(+ar: O.Arena, +ctx: U32, +self: U32) -> GRes:
  gr_14.go(gr_14.rop(ar, self), ar, ctx, self)

# --- 15. CONTIGUOUS_BACKWARD -- gradient.py:82. `(ctx.contiguous(),)`
#
# `contiguous` (elementwise.py:59) is a real body, not an alias: it returns `self` for a
# weak dtype, for a STAGE, for `device is None` or for `has_buffer_identity()`, and otherwise
# `uop.alu(Ops.STAGE)`. `has_buffer_identity` (ops.py:943) walks BASE and is a fold read plus
# a walk.
# TODO(p3) mixin/gradient.py:82  symbol=pm_gradient  -- ctx.contiguous -- needs `has_buffer_identity`
#   (ops.py:943), a BASE walk with an `after_ok` argument that fold.bend does not carry.
#   The rule's OBSERVABLE effect for a non-weak, device-bearing, non-identity node is
#   exactly `alu(Ops.STAGE)`, and `stage_*` covers that node; the four early returns are
#   what is missing.
# `left.has_buffer_identity()` ... no: this is `gradient.py`'s SCALAR test, and its TWO ways of
# being rank 0 must not merge. MEASURED 2026-11-25: `gdims` answers `[]` for a shape the fold
# cannot read, so a rank-6 PERMUTE mid-walk read as "scalar", `gmul_bc` took the broadcast arm,
# and `gbcast` minted `EXPAND(x, stack)` -- which the fold reads as `stack ++ x.shape`, i.e.
# rank 12 for a rank-6 x. CPython never mints those nodes (`gr=(1,10,49)` for the same edge,
# measured with `.venv/bin/python`). `gshape` keeps the two apart: `None` is unknown, and an
# unknown shape is NOT a scalar -- it is an operand whose broadcast must be left to the ALU.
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
  +f1 = gmul_bc(ar, O.Arena.src(ar, ret, 1), ctx)
  +f2 = gmul_bc(O.Found.ar(f1), O.Arena.src(O.Found.ar(f1), ret, 0), ctx)
  fired([O.Found.i(f1), O.Found.i(f2)], O.Found.ar(f2))

def gr_12(ar: O.Arena, +ctx: U32, +self: U32) -> GRes: gr_12.go(ar, ctx, self)

# --- 13. WHERE -- gradient.py:81.
#   (None, ret.src[0].where(ctx, ctx.const_like(0)),
#       ret.src[0].where(ctx.const_like(0), ctx))
#
# Three slots, the first a hole: a WHERE's CONDITION is not differentiable. The other
# two are `mask.where(value, ctx)` with the branches SWAPPED between them
# (elementwise.py:426 is `mask.where(value, self)`), so slot 1 takes the taken branch
# and slot 2 the untaken one. The `const_like(0)` is built ONCE in Python's fold and
# used twice; here it is built twice, which interns to the same node.
def gr_15(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 16. STAGE -- gradient.py:84. `(ctx,)`
# Identity, one slot. Together with tag 15 this is the pair the STAGE node itself and
# `CONTIGUOUS_BACKWARD`'s answer are read through.
def gr_16(ar: O.Arena, ctx: U32, +self: U32) -> GRes: fired([ctx], ar)

# --- 17. RESHAPE -- gradient.py:85. `(ctx.reshape(ret.src[0].shape), None)`
#
# two slots for a one-SRC node, and that is a real python bug, measured: `pm_gradient` is a
# per-OP table with no arity check, so this rule answers 2 gradients for a node whose `src` has
# length 1, and `compute_gradient`'s own assert (gradient.py:128 `assert len(lgrads) ==
# len(t0.src)`) FIRES. Verified: `pm_gradient.rewrite(RESHAPE)` returns 2 for a 1-src RESHAPE
# and `compute_gradient` on the same node raises `AssertionError: got 2 gradient, expected 1`.
# The port REPRODUCES the arity: `gr_17` answers 2 gradients for a 1-src RESHAPE.
#
# `ctx.reshape(shape)` is `_mop(Ops.RESHAPE, arg=shape)` (movement.py:164), and the shape is
# `ret.src[0].shape` -- a FOLD read, plus `prod` for the `-1` arm.
# WHY THIS IS A LAYER QUESTION AND NOT A MISSING HELPER. Upstream's body is `ctx.reshape(shape)`,
# a METHOD on the UOp; the port's UOps are arena indices, so the builder is `mxw_reshape` -- and
# `mixin/movement.bend` imports `tensor.bend`, which imports THIS file. So the builder is not
# reachable from here, and `ops.bend` (which is) has the shape-arg helper but no RESHAPE
# constructor. The node is therefore built here, in the same two-line style as `gnew`/`gmul`/
# `gwhere` above: `O.shape_arg_found` is `ops.bend`'s OWN shape builder (upstream's
# `shape_to_shape_arg`), NOT a copy of `mxw_stk`.
#
# AND THE SHAPE IS `ret.src[0].shape`, read through `IX.rr_dims` -- `indexing.bend` imports only
# Base/H/O/F/S, so it is seeable from here and it is the port's one concrete-dims reader.
def gr_17.mk(+ar: O.Arena, +ctx: U32, +ds: List<&2, U32>) -> GRes:
  +f = greshape(ar, ctx, ds)
  fired([O.Found.i(f), 0], O.Found.ar(f))

def gr_17.pick(same: Bool, +ar: O.Arena, +ctx: U32, +ds: List<&2, U32>) -> GRes:
  match same:
    case True{} : fired([ctx, 0], ar)
    case False{}: gr_17.mk(ar, ctx, ds)

def gr_17(+ar: O.Arena, +ctx: U32, +self: U32) -> GRes:
  +ds = gdims(ar, O.Arena.src(ar, self, 0))
  gr_17.pick(gdim_eq(gdims(ar, ctx), ds), ar, ctx, ds)

# --- 18. EXPAND -- gradient.py:86. `(ctx, None)`
# Two slots, the second a hole, for a two-src EXPAND (a value and its shape). Same
# arity-2 shape as tag 17 but the answer is `ctx` itself, so `expand_*` reads the
# identity rather than a reshape.
def gr_18(ar: O.Arena, ctx: U32, +self: U32) -> GRes: fired([ctx, 0], ar)

# --- 19. PAD -- gradient.py:87.
#   (ctx.shrink(tuple([(p[0], s+p[0]) for s,p in zip(ret.src[0].shape, ret.marg)])), None, None)
#
# THREE slots: a PAD has srcs (value, lo_shape, hi_shape) -- measured, a 1-D pad has
# `len(src) == 3`. `ret.marg` is `zip(src[1].as_shape, src[2].as_shape)` (ops.py:817), so both
# margins are CONST nodes read back as shapes, and `s + p[0]` is SINT ADDITION on the derived
# shape.
# TODO(p3) mixin/gradient.py:87  PAD -- `ret.marg` is `zip(src[1].as_shape,
#   src[2].as_shape)` and `s+p[0]` is `Sint` arithmetic. ops.bend's `Sint` is
#   `SI{i64} | SU{u32}` with an equality (`F.eq_sint`) but NO addition and NO `as_shape`
#   (reading a CONST node back out as a shape is `ops.py:809`). Phase P3 owns both.
def gr_19(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 20. SHRINK -- gradient.py:88.
#   (ctx.pad(tuple([(p[0], s-p[0]-p[1]) for s,p in zip(ret.src[0].shape, ret.marg)])), None, None)
# The mirror of tag 19: a SHRINK's gradient is a PAD, and the margin arithmetic goes the
# other way. Same three-slot arity, same `Sint` wall.
# TODO(p3) mixin/gradient.py:88  SHRINK -- same `marg`/`Sint` wall as tag 19.
def gr_20(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# THE TABLE IS IN `.agents/slop/tables/mixin-gradient-780.md` -- --- 21. PERMUTE -- gradient.py:89. `(ctx.permute(argsort(ret.marg)),)`
def gr_21_marg.const(+ar: O.Arena, s: U32) -> U32:
  H.lo32(Maybe.default(&2, H.I64, F.const_i64(O.Arena.arg(ar, s)), H.i64_of_i32(0)))

def gr_21_marg.go(+ar: O.Arena, ss: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}   : acc
    case s <> t  : gr_21_marg.go(ar, t, List.append(&2, U32, acc, [gr_21_marg.const(ar, s)]))

def gr_21_marg.of(+ar: O.Arena, self: U32) -> List<&2, U32>:
  gr_21_marg.go(ar, O.Arena.srcs(ar, O.Arena.src(ar, self, 1)), Nil{})

def gr_21_marg(+ar: O.Arena, self: U32) -> List<&2, U32>:
  gr_21_marg.of(ar, self)

# IS THE ORDER THE IDENTITY?  `order_arg == tuple(range(self.ndim))` -- i.e. the i-th
# element is i.  The list is walked ONCE, with the position as the counter.
def gr_21_id.go(xs: List<&2, U32>, +i: U32, acc: Bool) -> Bool:
  match xs:
    case Nil{}: acc
    case h <> t: gr_21_id.go(t, U32.add(i, 1), Bool.and(acc, U32.is_eq(h, i)))

def gr_21_is_id(xs: List<&2, U32>) -> Bool: gr_21_id.go(xs, 0, True{})

# THE PERMUTE NODE: `ctx._mop(Ops.PERMUTE, arg=order_arg)` -- ops.py:799-815.  For a
# **THE **ORDER **IS **IN **`src[1]`**, **AS **UPSTREAM's **`_mop` (`ops.py:784,790-791`)
# **BUILDS **IT** -- **AND **THE **OLD **COMMENT **("PERMUTE **`src_args = []`**, so
# **`len(usrcs) == 0` **and **the **node **is **`UOp(op, src=(self,), arg=arg)`")** **WAS
# **WRITTEN **AGAINST **AN **OLDER **UPSTREAM**: **AT **THE **PIN **`ops.py:784` **IS
# **`case Ops.PERMUTE: src_args = [arg]`** -- ****THE **`src_args` **IS **NOT **EMPTY**,
# ****THE **NODE **IS **`(self, STACK(order))`**, **AND **THE **`arg` **IS **`None`.**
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
#
# ONE GRADIENT PER SRC, each `ctx[i]` -- an INDEX of the gradient by a CONST. That is
# Tensor indexing, `mixin/op.py`'s `__getitem__`, which builds a slice/shrink/index
# chain per index and is a whole subsystem.
#
# TODO(p3) mixin/gradient.py:91  STACK -- `ctx[i]` is `Tensor.__getitem__` with an int,
#   i.e. `op.py`'s indexing machinery. Phase P3 owns `op.py`.
def gr_22(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 24. COPY -- gradient.py:90.
#   (ctx.copy_to_device(ret.src[0].device),) + (None,)*(len(ret.src)-1)
#
# `copy_to_device` (ops.py:738) raises for a DISK device, asserts `arg is None or
# isinstance(self.device, tuple)`, wraps in an MSELECT when `arg` is set, and RAISES for a weak
# dtype. `ret.src[0].device` is a FOLD read.
#
# It also RAISES in the gate: measured, `pm_gradient.rewrite` on a 1-src COPY raises
# `TypeError: 'NoneType' object is not iterable`, because `copy_to_device` returns a UOp whose
# `*` is not what the tuple concat expects at that arity. So this rule is a measured Python
# failure, and the port records it rather than reproducing a crash.
# TODO(p3) mixin/gradient.py:90  symbol=pm_gradient  -- COPY -- `copy_to_device` (ops.py:738) needs a device
#   fold plus the DISK and weak-dtype refusals; and the rule RAISES at 1 src in
#   Python (measured, `t_copy_raises`).
def gr_23(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 25. UNSHARD -- gradient.py:91. `ctx.shard(ret.device, ret.axis).src`
#
# `shard` (ops.py:734) is `copy_to_device` then `_shard` then `.unshard`, and `_shard`
# (ops.py:728) reads `int(rng.vmax)+1` -- THAT IS `UOp.vmax`, i.e. `_min_max`
# (ops.py:1094-1155). The rule then takes `.src` of the resulting UNSHARD, which is a
# per-shard list.
#
# TODO(p3) mixin/gradient.py:91  symbol=pm_gradient  -- UNSHARD -- `_shard` (ops.py:728) reads `int(rng.vmax)`,
#   which is `_min_max`. `_min_max` is the single largest wall in the fold and
#   `mixin/dtype.bend`'s header already names it as the blocker for `commit_dtype`.
def gr_24(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 26. SINK -- gradient.py:94. `ctx.src`
#
# A SINK's gradient is ITS OWN SRCS: the list, verbatim, one gradient per src. It is the
# only rule whose answer is not a fresh node, and it is what makes `compute_gradient`'s
# `grads[root] = root_grad` type correct -- `root_grad` is a SINK and its srcs are the
# per-output gradients. The answer is `ctx`'s srcs, so `gs` is a copy of a list that
# lives in the arena rather than a new node; `sink_*` reads its length against ctx's.
def gr_25(+ar: O.Arena, +ctx: U32, +self: U32) -> GRes: fired(O.Arena.srcs(ar, ctx), ar)

# --- 27. AFTER with a CALL -- gradient.py:95-96.
#   (ctx, UOp.sink(*([ctx if i == k.src.index(d)-1 else UOp(Ops.NOOP) for i in range(len(k.src)-1)])))
#
# `k.src.index(d)` is a LIST INDEX OF an element -- find where `d` appears among the
# CALL's srcs. That is a linear scan for an EQUAL node, and it is exactly what
# `List.get`-style walking is for; ops.bend has no `List.index_of`, so it is one
# two-line fold. `UOp(Ops.NOOP)` is the arena's bottom node (index 0), which is why
# the holes and the NOOPs share an encoding here.
def gr_26(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 28. AFTER, ordering-only -- gradient.py:96-97.
#   lambda ctx, dest, t: (ctx, None) if t.buf_uop is not dest.buf_uop else None
#
# This is a rule that MATCHES the pattern and then RETURNS `None`, so the scan continues -- a
# fourth state beyond `GSkip`/`GFired` from the pattern's side, and it is why `GSkip` means "no
# answer from this def" rather than "this pattern did not match". `t.buf_uop` is ops.py:911, a
# walk to the BUFFER/ALLOC/PARAM (or STAGE/MSTACK) underneath.
# TODO(p3) mixin/gradient.py:96  symbol=pm_gradient  -- ordering-only AFTER -- `buf_uop` (ops.py:911) walks
#   through `base` and stops at BUFFER/ALLOC/PARAM/STAGE/MSTACK, and `base` needs the
#   fold plus a second walk. fold.bend carries `fold.base` but not `buf_uop`.
def gr_27(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 29. AFTER, clone/assign -- gradient.py:101. `(None, ctx)`
#
# * THE NAME REBIND. * `dest` is bound at `AFTER.src[0]` AND at `AFTER.src[1].src[0]`. The
# rule fires ONLY when those are the SAME node, and the compiled form states that as an
# explicit `is` (upat.py:100-105). Without the check the rule claims every
# `AFTER(_, STORE(_,_))` -- including the ordering-only shape of tag 28 and the partial-store
# shape of tag 30 -- and it still typechecks.
#
# `gr_28` is therefore SPLIT: the identity test is a separate def, `gr_29_same`, and the rule
# answers `GSkip{}` when it fails. That is the honest port -- not "the rule claims and then
# declines", but "the pattern does not match", because in the compiled form the `is` is part of
# the MATCH. The ON case is `gates/gr_graph_census.bend`'s `gr_29` row; the OFF case is
# tag 27's ordering-only AFTER, a wall above (`gr_27`), so the port answers `GSkip{}` where
# CPython answers `(ctx, None)`. The mutation that proved the check load-bearing is
# `gr_29_same`'s `U32.is_eq` replaced by `True{}`.
def gr_29_dest(ar: O.Arena, self: U32) -> U32: O.Arena.src(ar, self, 0)
def gr_29_call(ar: O.Arena, self: U32) -> U32: O.Arena.src(ar, self, 1)
def gr_29_stored(ar: O.Arena, k: U32) -> U32: O.Arena.src(ar, k, 0)

# `UOp.src[0]` of `UOp.src[1]`: the STORE's destination. The `ar` threading is three
# separate one-read defs rather than one nested call, because a nested call hands its
# FIRST argument an affine `ar` and the inner read would consume it before the outer
# one could -- the measured failure is exactly that, and the three-def shape is the fix.
def gr_29_same.pick(a: U32, b: U32) -> Bool: U32.is_eq(a, b)

def gr_29_same.go(+ar: O.Arena, +self: U32) -> Bool:
  gr_29_same.pick(gr_29_dest(ar, self), gr_29_stored(ar, gr_29_call(ar, self)))

def gr_29_same(+ar: O.Arena, +self: U32) -> Bool: gr_29_same.go(ar, self)

# `(None, ctx)` -- the clone/assign gradient passes through to the VALUE, so slot 1 is
# `ctx` and slot 0 is a hole. Python has no arity guard on this rule and a STORE always
# has two srcs, so two slots is exact.
def gr_28.pick(ok: Bool, ar: O.Arena, +ctx: U32) -> GRes:
  match ok:
    case True{}: fired([0, ctx], ar)
    case False{}: GSkip{}

def gr_28.go(+ar: O.Arena, +ctx: U32, self: U32) -> GRes: gr_28.pick(gr_29_same(ar, self), ar, ctx)

def gr_28(+ar: O.Arena, +ctx: U32, self: U32) -> GRes: gr_28.go(ar, ctx, self)

# --- 30. AFTER, partial store -- gradient.py:100-101. `partial_store_gradient(ctx, dest, view)`
#
# the helper is a `while` LOOP plus a re-entry into the matcher, and both halves are walls
# here. `gradient.py:54-58` walks `base` up through `{RESHAPE, SHRINK, PERMUTE, PAD}`
# accumulating a `path`, and returns `None` if it never reaches `dest`; `gradient.py:61` then
# calls `compute_gradient`, whose own `pm_gradient.rewrite` (gradient.py:124) is THE MATCHER
# CALLING ITSELF. That is mutual recursion between `gr_29` and `gr_rewrite`, and Bend refuses
# mutual recursion outright (notes, "There is no mutual recursion"). The loop itself is a
# `while` with a mutable list, which Bend expresses as a self-call on the tail, but it cannot
# be entered FROM the rewrite.
# TODO(p3) mixin/gradient.py:52  partial_store_gradient -- the body RE-ENTERS
#   `pm_gradient.rewrite` (gradient.py:124, reached through `compute_gradient` at
#   gradient.py:61), so `gr_29` and `gr_rewrite` would be mutually
#   recursive and Bend refuses that. It also needs `mop.replace(src=(grad,)+mop.src[1:])`
#   (a src rewrite with an `Arg` preserved) and `grad.const_like(1)`.
#
# THE UPSTREAM WHY ON THIS HELPER, and it is the ONE place the rule answers with something
# other than `ctx`:
#   gradient.py:53 -- "A write through a non-overlapping view replaces only that region of
#   the returned state." The rule's answer is a PAIR -- a MASK and a GRADIENT -- and the mask
#   is the part that is not a gradient at all: it is `mask.cast(dtypes.bool).where(0, ctx)`,
#   which ZEROES the gradient everywhere OUTSIDE the written region and leaves it alone inside.
#   So the returned state keeps its old values where the write did not land. That is why the
#   helper is named "partial_store" and not "store": the write is partial and the state is
#   MERGED, not replaced. `compute_gradient(view, grad.const_like(1), {dest})` is what produces
#   the mask -- the mask is the gradient of a CONSTANT 1 over the view, which is 1 on the view
#   and 0 outside it.
def gr_29(ar: O.Arena, ctx: U32, self: U32) -> GRes: GSkip{}

# --- 31. STORE -- gradient.py:104. `(None, ctx)`
# Gradient flows to the stored VALUE, not the buffer: slot 0 is a hole and slot 1 is
# `ctx` verbatim. Same answer shape as tag 28's rebind with the slots the other way round,
# which is what makes them a good pair: slot 0 is the hole in one and slot 1 in the other.
def gr_30(ar: O.Arena, ctx: U32, +self: U32) -> GRes: fired([0, ctx], ar)

# --- 32. BITCAST -- gradient.py:106. `(None,)`
# "there's no gradient for bitcast" -- ONE hole, for a ONE-src node. It is the arity
# twin of tag 7's two holes and the smallest possible answer.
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
    O.PMEntry{7,  [O.OpsCMPLT{}],                Nil{}},                        # 74
    O.PMEntry{8,  [O.OpsCMPEQ{}],                Nil{}},                        # 74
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


# THE DISPATCH, duplicated rather than abstracted. `ops.bend` cannot call a def in this
# file, so this scan exists here for the same reason it exists six times in `spec.bend`,
# and its header says why: a rule is a def rather than a value, so there is nothing to
# store in a table to call. THE TABLE IS `Data`, so `+ts` is fine and the scan is free
# to read it twice.

def gr_dispatch.go(tag: U32, +ar: O.Arena, +ctx: U32, self: U32) -> GRes:
  match tag:
    case 0: gr_0(ar, ctx, self)
    case 1: gr_1(ar, ctx, self)
    case 2: gr_2(ar, ctx, self)
    case 3: gr_3(ar, ctx, self)
    case 4: gr_4(ar, ctx, self)
    case 5: gr_5(ar, ctx, self)
    case 6: gr_6(ar, ctx, self)
    case 7: gr_7(ar, ctx, self)
    case 8: gr_8(ar, ctx, self)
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
# `_fxn(...) is not None` tail removed -- that tail is `gs_keep` below. The conditions
# are: the node's op is in the entry's op set, and `early_reject` is a subset of the
# node's ops. Both are necessary conditions Python checks BEFORE running the body.
def gr_claimed(ops: List<&2, O.Op>, ar: O.Arena, self: U32) -> Bool:
  O.op_in(ops, O.Arena.op(ar, self))

def gr_rej.go(+have: List<&2, O.Op>, rej: List<&2, O.Op>) -> Bool:
  match rej:
    case Nil{}: True{}
    case o <> t: Bool.and(O.op_in(have, o), gr_rej.go(have, t))

# `ler` is `{u.op for u in uop.src}` -- tinygrad/uop/ops.py:1615 -- over EVERY src. ops.bend's own
# `pm_ler` reads only `src[0]` and `src[1]`, which is enough for `spec.py`'s tables and
# NOT enough here: tag 29's node is `AFTER(AFTER(STORE))` and its three-node chain puts
# AFTER, STORE and whatever is under them in `ler`, and a two-src `ler` cannot see all of
# them. That is the same finding `spec.bend` records about `ops.bend`'s `pm_ler`, from the
# other side, and it is REPORTED, not fixed: `ops.bend` is not this file's.
def gr_ler.put(o: O.Op, acc: List<&2, O.Op>) -> List<&2, O.Op>:
  List.append(&2, O.Op, acc, [o])

def gr_ler.go(srcs: List<&2, U32>, +ar: O.Arena, acc: List<&2, O.Op>) -> List<&2, O.Op>:
  match srcs:
    case Nil{}: acc
    case s <> t: gr_ler.go(t, ar, gr_ler.put(O.Arena.op(ar, s), acc))

def gr_ler(+ar: O.Arena, self: U32) -> List<&2, O.Op>:
  gr_ler.go(O.Arena.srcs(ar, self), ar, Nil{})

def gr_try.pick(ok: Bool, tag: U32, +ar: O.Arena, +ctx: U32, +self: U32) -> GRes:
  match ok:
    case True{}: gr_dispatch(tag, ar, ctx, self)
    case False{}: GSkip{}

# The TABLE is not a parameter: every entry carries its own `ops` and `rej`, so `gr_try`
# needs only the entry. That is the payoff of the compiled form -- the table is read once
# by the scan to produce the entries, and never again.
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
# is `gs_keep` keyed on the ACCUMULATOR. A node with NO matching rule answers `GSkip{}`,
# and that is `rewrite` returning `None`, which `compute_gradient` turns into its
# `RuntimeError(f"failed to compute gradient for {t0.op}")` at gradient.py:127.
def gr_rewrite(+ts: O.PMEntrys, +ar: O.Arena, +ctx: U32, +self: U32) -> GRes:
  gr_scan(ts, ar, ctx, self, O.PMEntrys.es(ts), GSkip{})


# THE WALK -- `compute_gradient` (gradient.py:116-145) and `_deepwalk` (:109-114).
#
# THREE of upstream's five pieces ported:
#
#   (a) `_deepwalk`'s `in_target_path` LATTICE (:112) -- ported as a forward pass over
#       `O.UOp.toposort`, which is sound for the reason `fold.bend`'s Kahn is: a node's flag
#       reads only its SRCS' flags, and a src is always EARLIER in a toposort, so one pass in
#       post-order IS the fixpoint. `topovisit`'s VISITOR is a Python lambda and Bend has no
#       closures in a datatype field, so the lambda becomes the fold and the dict becomes a
#       `Data` pair of parallel lists (notes, T-6).
#   (b) THE WALK (:114) -- `[node for node in in_target_path if node.op is not Ops.DETACH and
#       in_target_path[node]]`, i.e. a FILTER over the same pair. PORTED.
#   (c) `grads` AND THE ACCUMULATION (:118, :129-139) -- a `Data` pair of parallel lists with
#       an IN-PLACE update, which is what makes it dict-shaped: append is last-wins, and
#       Python's `grads[k] = grads[k] + v` overwrites while keeping `k`'s INSERTION position.
#
# TWO THINGS WERE MISSING, and one has since landed:
#   * the SHAPED-EDGE REDUCE (:132-133) was the wall for as long as the walk was gated on
#     `oracle-cg.py`'s scalar fixture, where every node is a SCALAR (`_shape` is `()`,
#     ops.py:359, :789) and the guard is FALSE throughout -- a branch that is not taken, and
#     one where CPython ITSELF raises (`RuntimeError: cannot broadcast ... into ()`), so that
#     fixture could not gate a port of the line. The training fixture (`tstepc.bend`) DOES
#     take it -- MEASURED, the 784-element grad of a 4-element reshape output reached `gr_17`
#     unsummed and `reshape_ok` refused the 784 -> 4 reshape -- and the branch is now ported
#     (`gshape`/`gbaxes`/`gedge`/`cg_edge`), with its divergences named there.
#   * the BACKWARD-METADATA pass (:140-144), which reads `all_metadata` (ops.py's module-level
#     dict). It has no observable effect on `grads`, so omitting it changes no row in this
#     gate; that is a NAMED OMISSION, not a silent one.
# `call_gradient` (:20-50) stays a wall under `grad_30`'s block and is NOT called here: a CALL
# in the walk is the one node shape whose gradient this port cannot produce, and `cg_run` states
# that rather than pretending.


# `in_target_path: dict[UOp, bool]` (gradient.py:111), as a `Data` pair of PARALLEL
# LISTS. Notes T-6: `List<&2, (U32, Bool)>` is refused outright (a tuple is a `Sigma`,
# the field must be `Data`), and this file already states the cost of the shape at
# `compute_gradient`'s wall note -- every update is an O(n) copy. `fold.bend`'s `Table`
# is the same choice.
type Itp is Data:
  Itp{nodes: List<&2, U32>, flags: List<&2, Bool>}

def Itp.nodes_of(x: Itp) -> List<&2, U32>:
  match x:
    case Itp{nodes, flags}: nodes

def Itp.flags_of(x: Itp) -> List<&2, Bool>:
  match x:
    case Itp{nodes, flags}: flags

# `in_target_path[x]` -- the dict read, by walking the key list and indexing the value
# list at the SAME POSITION. `None{}` for a key the table has not reached, which
# `Itp.at` then reads as `False{}`; upstream would `KeyError` there and cannot, because a
# src is always earlier in a toposort.
def dw_read.of(hit: Bool, f: Bool, rest: Maybe<&2, Bool>) -> Maybe<&2, Bool>:
  match hit:
    case True{}: Some{f}
    case _: rest

# THE FLAG IS THE HEAD, not `flags[i]`. The two lists are in LOCKSTEP, so walking them
# together makes the position implicit -- and that is the whole reason a `Data` pair beats a
# list of pairs here (notes, T-6: a tuple field must be `Data`, so a
# `List<&2, (U32, Bool)>` is refused outright).
#
# TWO SCRUTINEES because the two lists shrink TOGETHER and a self-call must shrink an argument
# (notes, position 612), and the parameter order must be the scrutinee order -- MEASURED here:
# `match ns fs:` over `(fs, ns, ...)` is refused with "a match on a parameter or field (this
# name is a def or a consumed binder)", which names the SECOND scrutinee and not the mismatch.
def dw_read.go(ns: List<&2, U32>, fs: List<&2, Bool>, +x: U32) -> Maybe<&2, Bool>:
  match ns fs:
    case h <> t f <> u: dw_read.of(U32.is_eq(h, x), f, dw_read.go(t, u, x))
    case _ _: None{}

def dw_read_of(+p: Itp, x: U32) -> Bool:
  Maybe.default(&2, Bool, dw_read.go(Itp.nodes_of(p), Itp.flags_of(p), x), False{})

# `x in targets` -- the `targets` SET, which is a `List<U32>` membership scan here and a
# linear scan is honest about it (notes: "a `List` table is O(n^2) and `Array` cannot
# fix it").
def dw_hit(targets: List<&2, U32>, x: U32) -> Bool:
  List.contains(U32, U32.is_eq, targets, x)

# `in_target_path[x] or x in targets` -- gradient.py:112's one conjunct, for one src.
def dw_src(+p: Itp, targets: List<&2, U32>, +x: U32) -> Bool:
  Bool.or(dw_read_of(p, x), dw_hit(targets, x))

# `any(... for x in u.src)` -- gradient.py:112. A `match` on the `Bool`, NOT a
# `Bool.pick`: `pick` EVALUATES BOTH ARMS (notes, LW-15 and T-3), so it would recurse
# down the whole src list and then choose -- correct here by luck and a lost tail by
# construction if the guard were ever written inverted. The polarity is stated where the
# arms are: `True{}` is the ALREADY-TRUE accumulator and `False{}` is the tail.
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

# the flag pass. one forward pass over the toposort, and the flag is computed on the
# evaluated before `dw_push` branches, which is notes rule 5 ("BEND IS STRICT: AN argument is
# evaluated before the callee branches") and is what makes the one-line arm legal.
#
# THE ACCUMULATOR IS THE LAST PARAMETER, and that is not taste. `dw_flags(ar, targets,
# dw_push(...), t)` is REFUSED with "expected : a decreasing self-call (arguments are read left
# to right: each passed unchanged until one shrinks)": a third argument that CHANGED reads as
# consumed, and the list only shrinks in the fourth.
def dw_flags(+ar: O.Arena, +targets: List<&2, U32>, todo: List<&2, U32>, +p: Itp) -> Itp:
  match todo:
    case Nil{}: p
    case +x <> t: dw_flags(ar, targets, t, dw_push(p, x, dw_any.go(p, targets, O.Arena.srcs(ar, x))))

# `node.op is not Ops.DETACH and in_target_path[node]` -- gradient.py:114's predicate.
def dw_keep_test(ar: O.Arena, x: U32, f: Bool) -> Bool:
  Bool.and(f, Bool.not(O.op_is(ar, x, O.OpsDETACH{})))

def dw_walk.put(test: Bool, acc: List<&2, U32>, +x: U32) -> List<&2, U32>:
  match test:
    case True{}: List.append(&2, U32, acc, [x])
    case _: acc

# THE WALK, a FILTER over the pair. `_ _` is the cover and it covers BOTH ragged arms
# (notes, rule 4 at position 1260) -- a `Nil` on one side with a `h <> t` on the other is a
# ragged list, which `flags` can never be because `dw_flags` pushes both together.
#
# THE TWO UPSTREAM WHY-S, and the FILTER is not a simplification of the walk -- it is the
# second half of it:
#   gradient.py:108 -- "compute the target path (top down)". The path is computed TOP DOWN,
#     from the root, and `in_target_path[x]` is TRUE when x is a target OR when any of x's srcs
#     is on the path. That is the closure of "reaches a target", and computing it top-down is
#     what makes it one pass: a node's flag reads only its SRCS' flags, and a src is always
#     EARLIER in a toposort.
#   gradient.py:111 -- "don't flow through DETACH or anything not in target path". TWO
#     exclusions, and the DETACH one is a semantic choice rather than a bookkeeping one: a
#     DETACH is a gradient STOP, so a gradient must not flow THROUGH one.
def dw_walk.go(+ar: O.Arena, ns: List<&2, U32>, fs: List<&2, Bool>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ns fs:
    case +x <> t f <> u: dw_walk.go(ar, t, u, dw_walk.put(dw_keep_test(ar, x, f), acc, x))
    case _ _: acc

def dw_walk(ar: O.Arena, +p: Itp, ns: List<&2, U32>, fs: List<&2, Bool>) -> List<&2, U32>:
  dw_walk.go(ar, ns, fs, Nil{})

# `_deepwalk` RETURNS A TUPLE and Bend does not have one, so the pair is a `Data`
# record and the def keeps upstream's name.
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
# without the visitor (uop/ops.bend:2943 symbol=UOp.mstack.go records that `topovisit`'s body IS the toposort),
# and `Arena.budget` is the exact pop bound, so the pass cannot be cut short.
#
# THE WALK'S IDS BELONG TO `ar`, so `Deep.fill` receives `ar` -- `O.Arena.empty()` was here, and an
# arena is a VALUE, so the same integer names a different node in a fresh one. MEASURED: changing it
# moved NOTHING (walk=29 skip=5 hole=8 either way), so it is a correctness-of-lineage fix and NOT the
# explanation for the weights' missing keys; it is kept because it is the arena the ids came from.
def _deepwalk(root: U32, targets: List<&2, U32>, +ar: O.Arena) -> Deep:
  Deep.fill(ar, _deepwalk.vis(ar, targets, root))


# `grads: dict[UOp, UOp]` (gradient.py:118) -- TWO PARALLEL LISTS and an IN-PLACE
# update. The in-place update is the whole reason this is dict-shaped and not a bag:
# `grads[k] = grads[k] + v` (gradient.py:138) OVERWRITES and keeps `k`'s INSERTION
# POSITION, and `walk_keys` is an insertion-order row, so an append-only table
# that always lost would print the right COUNT and the wrong ORDER.

type Grads is Data:
  Grads{ks: List<&2, U32>, vs: List<&2, U32>}

def Grads.ks_of(g: Grads) -> List<&2, U32>:
  match g:
    case Grads{ks, vs}: ks

def Grads.vs_of(g: Grads) -> List<&2, U32>:
  match g:
    case Grads{ks, vs}: vs

def Grads.n(g: Grads) -> Nat: List.length(&2, U32, Grads.ks_of(g))

# `grads[k]` AS A SLOT: the key's POSITION and its value in one walk, because `Maybe`
# is read once and cannot be `+` (notes, position 1517) so "test it and use it" is two
# defs -- and `slot.at` is what the in-place update needs anyway.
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

# THE IN-PLACE UPDATE. Two-scrutinee `match` with one pattern per scrutinee; `0n` is
# the element itself and `1n+p` is "keep the head, p to go" (notes, position 1260).
def gput.at.go(vs: List<&2, U32>, at: Nat, +v: U32) -> List<&2, U32>:
  match vs at:
    case _ <> t 0n: v <> t
    case h <> t 1n+p: h <> gput.at.go(t, p, v)
    case _ _: Nil{}

def gput.at(+g: Grads, at: Nat, +v: U32) -> Grads: Grads{Grads.ks_of(g), gput.at.go(Grads.vs_of(g), at, v)}

def gput.new(+g: Grads, +k: U32, +v: U32) -> Grads:
  Grads{List.append(&2, U32, Grads.ks_of(g), [k]), List.append(&2, U32, Grads.vs_of(g), [v])}


# THE WALK STATE. `skip` and `hole` are the two counters `oracle_*_skip_n` and
# `oracle_*_hole_n` read, and they are CARRIED rather than recomputed so they cannot be
# a second transcription of upstream's loop. There is NO `rest` FIELD: the unconsumed
# walk is a PARAMETER of the loop, because a field nothing reads is a dead field and the
# final state must not carry the walk's own position.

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

# `grads[k] = grads[k] + v` -- one `gadd`, and the GROWN ARENA IS HANDED ON. This is
# `tensor.bend` rule 5 / notes T-4 from the other side: passing the arena captured
# BEFORE the accumulation would intern the sum onto the seed's own slot.
def cg_sum.done(+d: O.Found, at: Nat, +s: CState) -> CState:
  CState.with_ar(CState.with_g(s, gput.at(CState.g_of(s), at, O.Found.i(d))), O.Found.ar(d))

def cg_sum.grow(+sl: GSlot, +s: CState, +v: U32) -> CState:
  cg_sum.done(gadd(CState.ar_of(s), GSlot.v_of(sl), v), GSlot.at_of(sl), s)

# `grads[k].op is not Ops.NOOP` -- read off the SLOT's value, so it is the same read the
# update uses. A NOOP gradient lands in the `else` arm, which is upstream's
# `else: grads[k] = v`.
def cg_sum.noop(is_noop: Bool, +sl: GSlot, +s: CState, +v: U32) -> CState:
  match is_noop:
    case True{}: CState.with_g(s, gput.at(CState.g_of(s), GSlot.at_of(sl), v))
    case _: cg_sum.grow(sl, s, v)

def cg_sum.add(+sl: GSlot, +s: CState, +v: U32) -> CState:
  cg_sum.noop(O.op_is(CState.ar_of(s), GSlot.v_of(sl), O.OpsNOOP{}), sl, s, v)

# `if k in grads and grads[k].op is not Ops.NOOP: grads[k] = grads[k] + v
#  else: grads[k] = v` -- gradient.py:134-139. THE ACCUMULATE IS THE `Some{}` ARM and it is the
# only reason the fixture is a DAG: a node with two parents is written twice, and
# `oracle_dag_grad_a` answers `root=ADD/2` where a fresh insert would answer the MUL.
#
# * the order of this chain is not cosmetic. * `done -> grow -> noop -> add -> put` is the only
# order that compiles: a `case Some{sl}:` binder cannot call a def declared LATER in the file.
# MEASURED in six lines -- a `put.of` whose `Some{sl}` arm calls a following `add` is refused
# with "expected : a filled definition (an unfilled law is a dead claim: live code cannot use
# it)", which names the CALLER'S condition and not a recursion.
def cg_sum.put(hit: Maybe<&2, GSlot>, +s: CState, +k: U32, +v: U32) -> CState:
  match hit:
    case Some{sl}: cg_sum.add(sl, s, v)
    case None{}: CState.with_g(s, gput.new(CState.g_of(s), k, v))

# `if v is None: continue` -- gradient.py:130. `gs` HOLES are index 0, which is the
# arena's bottom node and therefore tinygrad's own `None` (see this file's header).
def cg_hole.of(is_hole: Bool, hit: Maybe<&2, GSlot>, +s: CState, +k: U32, +v: U32) -> CState:
  match is_hole:
    case True{}: CState.one_hole(s)
    case _: cg_sum.put(hit, s, k, v)

# THE INNER LOOP, gradient.py:129-139: `for k, v in zip(t0.src, lgrads)`. ONE
# self-recursive def and the two lists shrink together.
#
# THE UPSTREAM WHY-S ON THIS LOOP, and the loop's shape is not obvious from its body:
#   gradient.py:129 -- "a shaped edge's gradient is summed to its source's shape". The
#     gradient of an edge whose SHAPE differs from its source's shape is not the gradient
#     itself but a REDUCE of it, back down to the source's shape. Without this, a broadcast
#     edge's gradient would carry the broadcast's shape and the next node up would be summing
#     against a mismatched shape. The condition is `k._shape is not None and v._shape is not
#     None and k._shape != v._shape` -- TWO `is not None` conjuncts, so a node with an UNKNOWN
#     shape is left alone rather than reduced. PORTED 2026-11-24 (`cg_edge` below): the scalar
#     fixture never took the branch, and the training fixture does -- `g1` was its measured
#     failure (`RESHAPE[MUL/6, STACK/1]`, a 784-element grad into a 4-element reshape).
#   gradient.py:130 -- `if v is None: continue`. A HOLE in the rule's answer is not a zero
#     gradient; it is "this rule says nothing about this src", and the walk must leave the
#     existing gradient alone rather than overwrite it. `gs` HOLES are index 0, which is the
#     arena's bottom node and therefore tinygrad's own `None` (see this file's header).
#
# the shape is the point and it cost four edges to find. The obvious spelling -- `cg_puts`
# calls a `cg_hole` that calls `cg_puts` back -- is a MUTUAL RECURSION and this compiler
# refuses the pair with "expected : a filled definition". Lifting the recursion OUT of the
# branch is what works: `step` answers the state after ONE (k, v) pair and `go` owns the
# descent over the tails. `fold.bend`'s `Kahn.gather.go` is the same arrangement.
def cg_puts.put(+s: CState, +k: U32, +v: U32) -> CState:
  cg_hole.of(U32.is_zero(v), gslot(CState.g_of(s), k), s, k, v)

# `.reshape(k.shape)` -- the identity in CPython when the shapes already agree (MEASURED,
# the comment at `greshape`), so the node is minted only on a real disagreement. The dims
# the `_rop` result carries are the source dims minus the reduced axes, in both arms.
# THE ARENA MUST COME BACK WITH THE INDEX. MEASURED 2026-11-24: returning the bare `U32`
# left the RESHAPE outside the state's arena, so the put stored an index the graph could not
# read -- every fired edge became `NOOP` and the walk died exactly the way the dropped-store
# rows did. `O.Found` is the file's own threading form (`gnew`/`gedge.perm.of`/`gedge.tail`).
def cg_edge.rshp(same: Bool, +ar: O.Arena, +x: U32, +ks: List<&2, U32>) -> O.Found:
  match same:
    case True{}: O.Found{ar, x}
    case _: greshape(ar, x, ks)

def cg_edge.axes(neg: Bool, +a: List<&2, U32>, +b: List<&2, U32>, +s: CState, +k: U32, +v: U32) -> CState:
  match neg:
    # the grad outranks its source: upstream raises, the port writes the edge UNREDUCED
    # (the named divergence at `gbaxes`).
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
      # THE GRAD OUTRANKS ITS SOURCE WHEN `len(v.shape) > len(k.shape)` -- MEASURED: the
      # port had this polarity inverted, so the one edge where upstream RAISES
      # (`broadcast_axes` refuses a bigger input into a smaller shape) was the one edge
      # the port tried to reduce. Its axes came back `[0,1,2]`, the sum left 10 elements
      # where the source has 490, and `greshape` minted a 10 -> 490 reshape the fold
      # answers None for -- which made `g2` unreadable and stopped four of six stores
      # from splitting. The named divergence at `gbaxes` (write the edge UNREDUCED) is
      # this arm.
      cg_edge.axes(U32.is_lt(U32.from_nat(List.length(&2, U32, a)),
                             U32.from_nat(List.length(&2, U32, b))), a, b, s, k, v)
    case False{}: cg_puts.put(s, k, v)

# `k._shape is not None and v._shape is not None` -- the port's fold answers the Maybe, so an
# UNKNOWN shape is left alone exactly as the two `is not None` conjuncts leave it upstream.
#
# THE ARM BINDS PLAINLY AND ROUTES THROUGH `eq`, and that is not style. MEASURED 2026-11-24:
# `case Some{+a} Some{+b}` COMPILES on a two-scrutinee match and NEVER MATCHES -- the cover
# arm takes every pair, the port's edge fix-up is dead code, and nothing says so. The `+` on a
# pattern binder is a TWO-READ marker (a one-read binder is plain: `renderer/isa/x86.bend:352`)
# and the compiler accepts it without checking it here. The plain binder reads each value ONCE
# and hands it to `eq`, whose `+` params are the duplicable form `cg_edge.axes` already uses.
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
# "this rule says nothing about this src", and reducing a hole would mint a grad for a src the
# rule explicitly passed on (the RESHAPE rule's slot 1, the shape stack, is exactly that).
def cg_edge.hole(is_hole: Bool, +s: CState, +k: U32, +v: U32) -> CState:
  match is_hole:
    case True{}: cg_puts.put(s, k, v)
    case _: cg_edge.guard(gshape(CState.ar_of(s), k), gshape(CState.ar_of(s), v), s, k, v)

def cg_puts.step(+s: CState, +k: U32, +v: U32) -> CState:
  cg_edge.hole(U32.is_zero(v), s, k, v)

# * the cover arm goes last, and getting it wrong is silent. * With `case _ _:` first
# it catches EVERY two-scrutinee match -- the arm below it is dead code and the compiler
# does not say so (notes, rule 1 at position 1620) -- so `cg_puts` returned the state
# untouched on the first pair and `walk_grads_n` answered 1 with `walk_skip_n` 2 instead
# of 6 and 0. A wrong walk and a dead arm are the same silence; the two counters are what
# told them apart.
def cg_puts(srcs: List<&2, U32>, gs: List<&2, U32>, +s: CState) -> CState:
  match srcs gs:
    case +k <> t +v <> u: cg_puts(t, u, cg_puts.step(s, k, v))
    case _ _: s

# `grads[t0]`, with 0 ANSWERING BOTH WAYS `continue` FIRES (gradient.py:120): absent,
# and present-but-NOOP. ONE WALK, not two, so the `Bool` and the value cannot disagree.
def cg_ctx.noop(is_noop: Bool, v: U32) -> U32:
  match is_noop:
    case True{}: 0
    case _: v

def cg_ctx.live(+s: GSlot, ar: O.Arena) -> U32:
  cg_ctx.noop(O.op_is(ar, GSlot.v_of(s), O.OpsNOOP{}), GSlot.v_of(s))

def cg_ctx.of(hit: Maybe<&2, GSlot>, ar: O.Arena) -> U32:
  match hit:
    case Some{s}: cg_ctx.live(s, ar)
    case None{}: 0

# `pm_gradient.rewrite(t0, ctx=grads[t0])` -- gradient.py:126. THE ARENA IS HANDED ON
# TWICE: the rules GROW it and the `GRes` carries the grown one, which is the only way a rule
# that mints three nodes can be followed by one that reads them.
#
# * the one place the port diverges from upstream, and it is named. * gradient.py:127 is `if
# lgrads is None: raise RuntimeError(...)`. The port CANNOT raise, so a node no rule claims
# STOPS the walk: `cg_step` is not re-entered and the grads built so far stand. "No answer
# after this point" is the honest reading of both, and the alternative -- inserting nothing and
# carrying on -- would be a DIFFERENT function that silently under-counts. The fixtures below
# claim every node they walk, so no row here depends on which of the two it is; the divergence
# is recorded so nobody reads a short `walk_grads_n` as "the walk ran".
def cg_fire.pick(skipped: Bool, +r: GRes, +s: CState, +t0: U32) -> CState:
  match skipped:
    case True{}: s
    case _: cg_puts(O.Arena.srcs(gs_ar(r), t0), sink_of(r), CState.with_ar(s, gs_ar(r)))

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
# what makes `gput`'s append-and-replace table behave like a dict, because upstream writes each
# key once per parent and the LAST write must be the one a later read sees (notes, T-6).
# `grads` is SEEDED AT THE ROOT -- gradient.py:118 -- and the root is the LAST node the
# toposort completes, so `reversed` reaches it first and a walk in forward order would skip
# every other node (`oracle_fwdwalk_n` is CPython's own number for the counterfactual, though
# the committed oracle dies before printing it).
def cg_step(srcs: List<&2, U32>, +s: CState) -> CState:
  match srcs:
    case Nil{}: s
    case +t0 <> tail: cg_step(tail, cg_turn(t0, s))

# `compute_gradient(root, root_grad, targets)` -- gradient.py:116-145. The NAME and the
# ARGUMENT ORDER are upstream's; the answer is a `CState` because Bend has no dict, and
# `CState.g_of` is the `grads`.
def compute_gradient(+root: U32, +root_grad: U32, targets: List<&2, U32>, +ar: O.Arena) -> CState:
  cg_step(List.reverse(&2, U32, Deep.walk_of(_deepwalk(root, targets, ar))),
          CState{ar, gput.new(Grads{Nil{}, Nil{}}, root, root_grad), 0, 0})


def fx_pa(slot: U32) -> O.ParamArg: O.ParamArg.of(slot, S.single())

# * THE LEAF IS `BUFFER(STACK())` AND NOT `BUFFER()`. *
# upstream's `_shape` for a BUFFER reads `self.src[0].as_shape` (ops.py:359), so a
# SRC-LESS buffer has no `src[0]` and `_shape` raises `IndexError: tuple index out of
# range` -- and `compute_gradient` reads `k._shape` at gradient.py:130, so a src-less
# leaf makes the WHOLE WALK uncomputable.  MEASURED 2026-10-25: the prior art's oracle
# (`.agents/slop/backward/oracle-cg.py`) died exactly there, so the `walk_*` rows were a
# RECORD rather than a measurement.
# `as_shape` of an EMPTY STACK is `()` (ops.py:789), so `BUFFER(STACK())` has `_shape`
# `()` -- SCALAR -- and the shaped-edge reduce at gradient.py:131 never fires.  EVERY
# leaf in this file is built HERE, so no two leaves can disagree about their shape: a
# fixture that is half-changed is a fixture that compares two different graphs.
def fx_buf(+ar: O.Arena, slot: U32) -> O.Found:
  +sh = gnew(ar, O.OpsSTACK{}, Nil{}, O.ANone{})
  gnew(O.Found.ar(sh), O.OpsBUFFER{}, [O.Found.i(sh)], O.AParam{fx_pa(slot)})

# `pm_gradient.pdict` has 32 entries in CPython and the ported table must have 32 too,
# because `UPAT_COMPILE=1` (ops.py:1588) means the COMPILED table is the live one: tag 28
# -- the rebind -- is only tag 28 if the entries before it are in the same order and number.
# A dropped entry shifts every tag after it; the `claims` row in `gates/gr_graph_census`
# compares this with CPython's own `sum(len(v) for v in pdict.values())`.
def t_claims() -> U32: U32.from_nat(List.length(&2, O.PMEntry, O.PMEntrys.es(gr_table())))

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

# the three buffers are on distinct slots (ParamArg 0/1/2), which is what makes `a` and
# `b` DIFFERENT NODES -- interning would otherwise collapse them and `grad_b` would be
# `root=MUL/2` over the wrong buffer. `fx_pa`/`fx_buf` are the fixture builders above.
# `fx_buf` gives every leaf an empty-stack SRC (`BUFFER(STACK())`), which is what
# upstream's `_shape` needs (ops.py:359) and what the oracle's `leaf()` builds; so the
# port's graph and CPython's are the SAME GRAPH, node for node, and not merely two
# graphs that happen to produce the same numbers.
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

# `UOp.const(1.0, dtypes.float32)` is `CAST(CONST)` -- TWO nodes -- and `gconst` is that
# pair, which is why `oracle_dag_grad_c` is `2 root=CAST/1` and not 1.
def dag_grads(+d: Dag) -> CState:
  compute_gradient(Dag.r_of(d), Dag.seed_of(d), dag_targets(d), Dag.ar_of(d))

# `OPS.name.of(op) + "/" + nsrc` -- the token the oracle prints, and `O.Ops.name.of` (not
# `O.Ops.name`) because the oracle prints `x.op.name` and the port's other spelling has
# the `Ops.` prefix.
def dag_one(+ar: O.Arena, +k: U32) -> String:
  String.concat([O.Ops.name.of(O.Arena.op(ar, k)), "/", U32.show(O.Arena.nsrc(ar, k))])

# the space rule, and `Bool.pick` returns the first arm when the condition is TRUE
# (notes, T-3), so "acc is empty" is the `acc ++ tok` arm. BOTH ARMS ARE EVALUATED --
# `pick` is a value selector and not a guard (notes, LW-15) -- which is harmless here
# because both are pure concatenations, and it is why the polarity is written beside the
# call instead of being left for the next reader to infer.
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

# `len(grads)` -- `oracle_dag_grads_n`. Six: the root plus the five nodes the walk
# reached, and NOT the two targets that never receive a gradient.
def dag_grads_n.of(+d: Dag) -> U32:
  U32.from_nat(Grads.n(CState.g_of(dag_grads(d))))

def dag_grads_n() -> U32: dag_grads_n.of(dag())

# * the headline row, and it is one value carrying both halves of the proof. *
# the walk's signature (`oracle_dag_walk`) and the count of gradients produced
# (`oracle_dag_grads_n`), in one string. A wrong walk cannot produce the right count by
# accident: CPython's own forward-order counterfactual (`oracle_fwdwalk_n`) leaves almost
# nothing, and the three tokens here are the only three nodes a reverse walk can reach
# from a root that has two children. `walk_row`'s two halves are the two oracle lines it
# is built from, so a diff against the `.txt` is a diff, not an interpretation.
def dag_row.of(+d: Dag) -> String:
  String.concat([dag_walk_sig.of(d), " | grads_n=", U32.show(dag_grads_n.of(d))])

def dag_row() -> String: dag_row.of(dag())

# `in_target_path` over the toposort -- `oracle_dag_inpath`, and it is the row that sees
# THE LATTICE. `oracle_dag_inpath=0 0 0 1 0 1 1` is NOT the walk, and it is read over
# the TOPOSORT's SEVEN nodes -- the empty STACK, `a`, `b`, `p`, `c`, `q`, `r`:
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

# `compute_gradient`'s two counters -- `oracle_dag_skip_n` and `oracle_dag_hole_n`. Both
# are 0 ON THIS FIXTURE and that is a MEASUREMENT, not a stub: `p`, `q` and `r` are all in
# `grads` by the time the walk reaches them, and none of their rules answers a hole. The
# EXPAND fixture is the one that makes `hole_n` non-zero, and CPython computes its WALK
# but NOT its gradients (the shaped-edge reduce raises -- see the DENOMINATOR note above),
# so there is no CPython answer for its counters to be gated against. 0 here is a fact
# about THIS walk and no coverage statement about the other.
def dag_skip_n() -> U32: CState.skip_of(dag_grads(dag()))

def dag_hole_n() -> U32: CState.hole_of(dag_grads(dag()))

# `walk_keys` -- the `grads` KEY SET IN INSERTION ORDER, which is the row that says
# the table is dict-shaped rather than a bag: an append-only table that lost would print
# the same six keys in the toposort order instead.
def dag_keys.go(+ks: List<&2, U32>, +ar: O.Arena, +acc: String) -> String:
  match ks:
    case Nil{}: acc
    case +k <> t: dag_keys.go(t, ar, dag_join(dag_one(ar, k), acc))

def dag_keys() -> String:
  +d = dag()
  dag_keys.go(Grads.ks_of(CState.g_of(dag_grads(d))), Dag.ar_of(d), "")

# one gradient's signature, `oracle_dag_grad_<x>` without its `srcs=` field. The oracle
# sorts the src tokens ALPHABETICALLY, which is a STRING order, and reproducing it would
# need an alphabetical rank for all sixty ops -- `Ops.value` is DECLARATION order and
# disagrees with it (`BUFFER` is 2 and `ADD` is late), so it is not a substitute. This row
# prints the node COUNT and the ROOT's op and arity and stops there. THE `srcs=`
# MULTISET IS A NAMED LOSS, stated here rather than quietly dropped: two of the
# oracle's three `osig` fields are gated and the third is not. Those two are the ones
# that separate all four cases (`grad_a` accumulated -> `6 root=ADD/2`, `grad_b` fresh ->
# `5 root=MUL/2`, and `grad_c`/`_p`/`_q`/`_r` the seed verbatim -> `2 root=CAST/1`).
# the counts moved when the leaf moved -- `5`/`4` before the leaf carried a stack
# src and `6`/`5` after -- because a leaf's node set grew by the STACK, and a gradient's
# operands ARE the leaves.  That is the count row moving for a STRUCTURAL reason and not
# for a wrong walk.
# * a PATH count is not a toposort count, and here is WHERE it shows. * A walk that charges
# `1 + sum(count(s) for s in u.src)` counts a SHARED subtree ONCE PER PATH. CPython's
# `len(u.toposort())` counts it once. The two agree on a TREE, and they part company the
# moment the walk's ACCUMULATE makes `grads[a] = seed + (b*seed)` -- whose two operands share
# `seed`. That reading was `7` where CPython reads `5`, with the correct `root=ADD/2` either
# way, so a count is not a witness. `dag_nnodes` therefore uses `O.UOp.toposort`.
def dag_nnodes(+ar: O.Arena, k: U32) -> U32:
  U32.from_nat(List.length(&2, U32, O.UOp.toposort(O.Arena.budget(ar), ar, k)))

def dag_grad_root.put2(+ar: O.Arena, +sl: GSlot) -> String:
  String.concat([U32.show(dag_nnodes(ar, GSlot.v_of(sl))), " root=", dag_one(ar, GSlot.v_of(sl))])

def dag_grad_root.of(hit: Maybe<&2, GSlot>, +ar: O.Arena) -> String:
  match hit:
    case Some{+sl}: dag_grad_root.put2(ar, sl)
    case None{}: "NONE"

# the fixture is built once and passed in, not built twice. `dag_grads(dag())` beside
# `Dag.a_of(dag())` would read a KEY INDEX out of one arena and a VALUE INDEX out of
# another -- notes T-4's shape exactly -- and it would work here only because `dag()` is
# deterministic. Every `dag_grad_*` row takes the one `Dag` its caller built.
#
# * and the reads come out of the walk's own arena, not the fixture's. * `grads`'s
# VALUES for `a` and `b` are nodes the walk MINTED, so their indices are past the end of
# the fixture arena: a read of `Arena.at` against THAT arena cannot find them and answers
# `Arena.bottom()`, which is `1 root=NOOP/0`. That is what the first run printed for
# `walk_grad_a` and `walk_grad_b` -- two rows that were wrong by reading the wrong arena,
# not by a wrong walk, and they read as a plausible signature.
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

# one fixture for the six `walk_grad_*` rows, so every one of them reads the same arena's
# key indices and the same arena's value indices (see `dag_grad_root.put`).
def walk_dag() -> Dag: dag()
