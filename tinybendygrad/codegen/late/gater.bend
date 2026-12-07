# codegen/late/gater.bend -- port of tinygrad/codegen/late/gater.py
#
# W4 APPLIES HERE AND IS NOT RESTATED: `gater.py:6-7` compares
# `a.src[0].dtype == l.dtype` and `gater.py:25-28` annotates `dtype=dtypes.bool`, and
# a dtype cannot be CARRIED in bend 2.0.34. Every rule below takes its dtype predicate
# as a `Bool` PARAMETER, the shape `linearizer.bend`'s W4 paragraph prescribes.
#
# ===========================================================================
# `gater.py` -- 1-29, WHOLE FILE. TWO TABLES: a six-rule `pm_move_gates_from_index`
# and the `move_where_load` function those last two rules name.
#
# the table's op sets are the ported half and the rest of each rule is a wall. All
# six rules are `UPat.var(...).index(...).load(...)`, `.store(...)`,
# `UPat((INDEX, SHRINK), ...).load/.store(...)` and `UPat.var("gate").where(...)`,
# and what a rule MATCHES is its nested structure: the `index`, the `where`, the
# `Invalid` arg, the `dtype=bool` annotation and the `~` on the gate. None of those
# is a `UPat` OP, so there is no op set to print and the rules are gated by their
# top-level op plus their COUNT -- which is what `gt_tbl_len` and `gt_ops<i>` are,
# and the mutation table reports the arms those rows cannot move.
import Base
import ./../../LAWS/spec.bend as S
import ./../../uop/ops.bend as O
import ./../kernel.bend as KER
import ./linearizer.bend as LT

# `move_where_load` -- gater.py:5-7, PORTED AS A FOUR-LINK TERNARY CHAIN plus the
# trailing `.cast(w.dtype)`:
#
#     l.replace(src=(l.src[0],
#                   l.vconst_like(0)   if a.is_invalid else
#                   l.const_like(a.val) if a.op is Ops.CONST else
#                   a.src[0]            if a.op is Ops.CAST and a.src[0].dtype == l.dtype else
#                   a.cast(l.dtype),
#                   l.src[2])).cast(w.dtype)
#
# W4: THE DTYPE IS A `Maybe`. `a.src[0].dtype == l.dtype` (:7) is a comparison of
# two `Maybe<&2, S.Dt>` and `a.cast(l.dtype)` / `.cast(w.dtype)` need the dtype as
# a VALUE; `fold.dt` answers a `Maybe`, and bend 2.0.34 mis-parses `Maybe<&2,
# S.Dt>` in a def signature at this position (kernel.bend's header, and the note
# appended to bend2-constraints.md). So `same` is the FIXTURE's answer to the one
# predicate the dtype decides, and the port's answer to a cast is a CAST DEPTH --
# which is the whole of what the four rows print.
#
# `Ga` is `a` plus that one predicate: `inv` is `a.is_invalid`, `cn` is `a.op is
# CONST`, `ld` is how many CASTs the port BUILT over `a`'s leaf, `lf` is the leaf
# CONST's value and `same` is the dtype identity.
type Ga is Data:
  Ga{inv: Bool, cn: Bool, ld: U32, lf: String, same: Bool}

def Ga.inv(+a: Ga) -> Bool:
  match a:
    case Ga{inv, cn, ld, lf, same}: inv

def Ga.cn(+a: Ga) -> Bool:
  match a:
    case Ga{inv, cn, ld, lf, same}: cn

def Ga.ld(+a: Ga) -> U32:
  match a:
    case Ga{inv, cn, ld, lf, same}: ld

def Ga.lf(+a: Ga) -> String:
  match a:
    case Ga{inv, cn, ld, lf, same}: lf

def Ga.same(+a: Ga) -> Bool:
  match a:
    case Ga{inv, cn, ld, lf, same}: same

# THE ANSWER: the CAST DEPTH of the alt value and its leaf. `alt` is ALWAYS a CAST
# because of the trailing `.cast(w.dtype)`, which is why all four rows print
# `alt=CAST` and only `d` moves.
type Gt is Data:
  Gt{d: U32, lf: String}

# LINK 1 -- `l.vconst_like(0)`. Its leaf is the ZERO of `l.dtype` and there is no
# node to read it from, so the arm OWNS the literal: that is what the Python does,
# and `gt_mwl_invalid`'s `leaf=0.0` is the arm's own value rather than `a`'s.
def gt_w0() -> Gt:
  Gt{0, "0.0"}

# LINK 2 -- `l.const_like(a.val)`.
def gt_w1(+a: Ga) -> Gt:
  Gt{0, Ga.lf(a)}

# LINK 3 -- `a.src[0]`, i.e. the CAST is DROPPED because the inner dtype already
# matches. Same depth and leaf as link 2, which is the two links looking alike and
# a `List.sort`-free reader mistaking for one link.
def gt_w2(+a: Ga) -> Gt:
  Gt{0, Ga.lf(a)}

# LINK 4 -- `a.cast(l.dtype)`, which BUILDS one more CAST over `a`'s own run.
def gt_w3(+a: Ga) -> Gt:
  Gt{U32.add(Ga.ld(a), 1), Ga.lf(a)}

# THE CHAIN, in Python's order, and the order is load-bearing only because
# `Bool.pick` is strict: every predicate runs on every arm and the RESULT is the
# first arm that fires. `gt_mwl_*` is one row per arm, so a dropped arm moves
# exactly the row that names it.
def move_where_load.w3(+a: Ga) -> Gt:
  Bool.pick(Gt, Bool.and(Bool.not(Ga.cn(a)), Ga.same(a)), gt_w2(a), gt_w3(a))

def move_where_load.w2(+a: Ga) -> Gt:
  Bool.pick(Gt, Ga.cn(a), gt_w1(a), move_where_load.w3(a))

def move_where_load.w1(+a: Ga) -> Gt:
  Bool.pick(Gt, Ga.inv(a), gt_w0(), move_where_load.w2(a))

def move_where_load(+a: Ga) -> Gt:
  move_where_load.w1(a)

