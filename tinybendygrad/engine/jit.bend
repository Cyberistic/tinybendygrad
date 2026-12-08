# jit.bend -- tinygrad/engine/jit.py:180 symbol=TinyJit. `TinyJit`: the input spec, the run counter, the
import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./realize.bend as RZ

def has_str(m: Maybe<&2, String>) -> Bool:
  match m:
    case Some{s}: True{}
    case _: False{}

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

def j_at_l.go(xs: List<&2, List<&2, U32>>, n: Nat) -> List<&2, U32>:
  match xs n:
    case Nil{} 0n: Nil{}
    case Nil{} 1n+p: Nil{}
    case h <> t 0n: h
    case h <> t 1n+p: j_at_l.go(t, p)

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

# jit.py:25 -- a literal, so it is a literal
# jit.py:92
# jit.py:97
# jit.py:144
# jit.py:106 -- an `assert`, so it is a message too
# jit.py:115
# jit.py:120
# jit.py:47 -- f"JIT return contains non-Tensor value of type {type(ret).__name__}"
# jit.py:137 -- f"having TinyJit inside another TinyJit is not supported
# jit.py:146
# jit.py:154
# jit.py:72 -- if DEBUG >= 1 and len(self.linear.src) >= 10
# jit.py:29 -- `@rewrite_group(lambda ...: f"JIT {pluralize('call', len(linear.src))}")`.
# SECTION 2 -- `names` (jit.py:85). Python's `enumerate(args) + sorted(
type JName is Data:
  Pos{i: U32}
  Kw{nm: String}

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

def JName.reprs.go(xs: List<&2, JName>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: JName.reprs.go(t, List.append(&2, String, acc, [JName.repr(h)]))

# SECTION 3 -- `expected_input_info` (jit.py:55, built at :98 and :101). The
type InInfo is Data:
  InInfo{v: U32, vars: List<&2, String>, dt: S.Dt, dev: String}

def InInfo.dt(x: InInfo) -> S.Dt:
  match x:
    case InInfo{v, vars, dt, dev}: dt

def InInfo.dev(x: InInfo) -> String:
  match x:
    case InInfo{v, vars, dt, dev}: dev

# jit.py:101 -- tuple(sorted(x[1].keys(), key=lambda v: v.expr))
# The UOp repr. CPython's `UOp.__repr__` (ops.py:273) is `pretty_print(self)`, and
# and `dtype.py:67`'s `__repr__` is `f"dtypes.{...}"` built from exactly it. Every