# jit.bend -- tinygrad/engine/jit.py:180 symbol=TinyJit. `TinyJit`: the input spec, the run counter, the
import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./realize.bend as RZ

def j_n(xs: List<&2, U32>) -> U32:
  U32.from_nat(List.length(&2, U32, xs))

def j_u(+f: O.Found) -> U32:
  O.Found.i(f)

def has_str(m: Maybe<&2, String>) -> Bool:
  match m:
    case Some{s}: True{}
    case _: False{}

def j_str(m: Maybe<&2, String>) -> String:
  match m:
    case Some{s}: s
    case _: "unprintable"

# (helpers.bend:105 symbol=nc_in). `_written_uops` (jit.py:64) and `held_bufs` (jit.py:161) are
def j_add.go(seen: Bool, x: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match seen:
    case True{}: acc
    case False{}: List.append(&2, U32, acc, [x])

def j_add(+x: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  j_add.go(List.contains(U32, U32.is_eq, acc, x), x, acc)

def j_adds(xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case +h <> t: j_adds(t, j_add(h, acc))

def j_at.go(xs: List<&2, U32>, n: Nat) -> List<&2, U32>:
  match xs n:
    case Nil{} 0n: Nil{}
    case Nil{} 1n+p: Nil{}
    case h <> t 0n: [h]
    case h <> t 1n+p: j_at.go(t, p)

def j_at(xs: List<&2, U32>, n: U32) -> List<&2, U32>:
  j_at.go(xs, U32.to_nat(n))

def j_at_l.go(xs: List<&2, List<&2, U32>>, n: Nat) -> List<&2, U32>:
  match xs n:
    case Nil{} 0n: Nil{}
    case Nil{} 1n+p: Nil{}
    case h <> t 0n: h
    case h <> t 1n+p: j_at_l.go(t, p)

def j_at_l(xs: List<&2, List<&2, U32>>, n: U32) -> List<&2, U32>:
  j_at_l.go(xs, U32.to_nat(n))

# A STABLE string sort. jit.py:101 is `tuple(sorted(x[1].keys(), key=lambda v:
def srt_ins(+x: String, acc: List<&2, String>) -> List<&2, String>:
  match acc:
    case Nil{}: [x]
    case +h <> +t: Bool.pick(List<&2, String>, String.is_lt(x, h), List.append(&2, String, [x, h], t),
                             h <> srt_ins(x, t))

def srt_go(xs: List<&2, String>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: srt_go(t, srt_ins(h, acc))

def ssort(xs: List<&2, String>) -> List<&2, String>:
  srt_go(xs, Nil{})

# jit.py:25 -- a literal, so it is a literal
def m_disk() -> String:
  "cannot make an independent copy of a written DISK input"

# jit.py:92
def m_virtual() -> String:
  "JIT inputs must be real buffers; use .clone()"

# jit.py:97
def m_dup() -> String:
  "duplicate inputs to JIT"

# jit.py:144
def m_nothing() -> String:
  "didn't JIT anything!"

# jit.py:106 -- an `assert`, so it is a message too
def m_need_arg() -> String:
  "need either a function or a CapturedJit"

# jit.py:115
def m_reset_arg() -> String:
  "can't reset without function"

# jit.py:120
def m_pickle() -> String:
  "can't pickle an uncaptured JIT"

# jit.py:47 -- f"JIT return contains non-Tensor value of type {type(ret).__name__}"
def m_ret(nm: String) -> String:
  String.concat(["JIT return contains non-Tensor value of type ", nm])

# jit.py:137 -- f"having TinyJit inside another TinyJit is not supported
def m_nested(depth: U32) -> String:
  String.concat(["having TinyJit inside another TinyJit is not supported len(capturing)=",
                 U32.show(depth), " capturing=["])

# jit.py:146
def m_captured(n: U32, k: U32) -> String:
  String.concat(["JIT captured ", U32.show(n), " linears with ", U32.show(k), " inputs"])

# jit.py:154
def m_pruned(w: U32, k: U32) -> String:
  String.concat(["pruned from ", U32.show(w), " -> ", U32.show(k), " kernels"])

# jit.py:72 -- if DEBUG >= 1 and len(self.linear.src) >= 10
def m_execs(n: U32) -> String:
  String.concat(["jit execs ", U32.show(n), " calls"])

# jit.py:29 -- `@rewrite_group(lambda ...: f"JIT {pluralize('call', len(linear.src))}")`.
def m_group(+n: U32) -> String:
  String.concat(["JIT ", U32.show(n), " ", Bool.pick(String, U32.is_eq(n, 1), "call", "calls")])

# SECTION 2 -- `names` (jit.py:85). Python's `enumerate(args) + sorted(
type JName is Data:
  Pos{i: U32}
  Kw{nm: String}

def JName.i(x: JName) -> U32:
  match x:
    case Pos{i}: i
    case _: 0

def JName.nm(x: JName) -> String:
  match x:
    case Kw{nm}: nm
    case _: ""

def JName.repr(x: JName) -> String:
  match x:
    case Pos{i}: U32.show(i)
    case Kw{nm}: String.concat(["'", nm, "'"])

# jit.py:172's `self.captured.expected_names != names`. A two-scrutinee `match`
def JName.eq(l: JName, r: JName) -> Bool:
  match l r:
    case Pos{i} Pos{j}: U32.is_eq(i, j)
    case Kw{a} Kw{b}: String.eq(a, b)
    case Pos{i} Kw{b}: False{}
    case Kw{a} Pos{j}: False{}

def JName.eqs.go(xs: List<&2, JName>, ys: List<&2, JName>, m: Bool) -> Bool:
  match xs ys:
    case Nil{} Nil{}: m
    case Nil{} _ <> _: False{}
    case _ <> _ Nil{}: False{}
    case h <> t g <> s: JName.eqs.go(t, s, Bool.and(m, JName.eq(h, g)))

def JName.eqs(xs: List<&2, JName>, ys: List<&2, JName>) -> Bool:
  JName.eqs.go(xs, ys, True{})

def JName.reprs.go(xs: List<&2, JName>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: JName.reprs.go(t, List.append(&2, String, acc, [JName.repr(h)]))

def JName.reprs(xs: List<&2, JName>) -> String:
  String.concat(["[", String.join(JName.reprs.go(xs, Nil{}), ", "), "]"])

# SECTION 3 -- `expected_input_info` (jit.py:55, built at :98 and :101). The
type InInfo is Data:
  InInfo{v: U32, vars: List<&2, String>, dt: S.Dt, dev: String}

def InInfo.v(x: InInfo) -> U32:
  match x:
    case InInfo{v, vars, dt, dev}: v

def InInfo.vars(x: InInfo) -> List<&2, String>:
  match x:
    case InInfo{v, vars, dt, dev}: vars

def InInfo.dt(x: InInfo) -> S.Dt:
  match x:
    case InInfo{v, vars, dt, dev}: dt

def InInfo.dev(x: InInfo) -> String:
  match x:
    case InInfo{v, vars, dt, dev}: dev

def InInfo.of(v: U32, vars: List<&2, String>, dt: S.Dt, dev: String) -> InInfo:
  InInfo{v, vars, dt, dev}

# jit.py:101 -- tuple(sorted(x[1].keys(), key=lambda v: v.expr))
def ii_vars(exprs: List<&2, String>) -> List<&2, String>:
  ssort(exprs)

# The UOp repr. CPython's `UOp.__repr__` (ops.py:273) is `pretty_print(self)`, and
def ii_arg_none(a: O.Arg) -> Bool:
  match a:
    case O.ANone{}: True{}
    case _: False{}

def ii_flat(+ar: O.Arena, +v: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, v)), O.OpsNOOP{}),
           Bool.and(U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, v))))), ii_arg_none(O.Node.arg(O.Arena.node(ar, v)))))

def ii_noop_repr() -> String:
  "UOp(Ops.NOOP, arg=None, src=())"

def ii_view(ar: O.Arena, v: U32) -> Maybe<&2, String>:
  Bool.pick(Maybe<&2, String>, ii_flat(ar, v), Some{ii_noop_repr()}, None{})

def ii_vars_repr(xs: List<&2, String>) -> Maybe<&2, String>:
  Bool.pick(Maybe<&2, String>, List.is_empty(&2, String, xs), Some{"()"}, None{})

# and `dtype.py:67`'s `__repr__` is `f"dtypes.{...}"` built from exactly it. Every