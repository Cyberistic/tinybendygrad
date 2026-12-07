# dtype_oracle.bend -- print every table dtype.bend claims, in a form the Python
# oracle can diff line for line. Not the test itself: the diff IS the test, and
# it lives in .agents/slop/oracle/dtype_oracle.py (NOT under notes/, which is
# where the FIRST draft of this header sent a reader) because the oracle is
# tinygrad's own Python, and that is the only implementation whose answers count.
#
# Both lanes must print the same bytes, so the oracle script runs this twice.
#
# Written in dependency order: bend has no forward references, so every def here
# is below everything it calls and the file reads top to bottom.
import Base
import ../dtype.bend as D
import ../helpers.bend as H
import ../LAWS/spec.bend as S

# The twenty dtypes: name, priority, bits, itemsize, the three predicates dtype.py
# asks about, the integer range, and the finite float max.

def range_text(m: Maybe<&1, H.I64>) -> String:
  match m:
    case Some{v}: H.i64_text(v)
    case None{}: "-"

def fmax_text(m: Maybe<&1, F32>) -> String:
  match m:
    case Some{v}: F32.show(v)
    case None{}: "-"

def row(+d: S.Dt) -> String:
  String.concat([
    D.dt_name(d), "\t", U32.show(S.Dt.pri(d)), "\t", U32.show(S.Dt.bits(d)), "\t",
    U32.show(S.Dt.itemsize(d)), "\t", Bool.show(S.Dt.is_int(d)), "\t",
    Bool.show(S.Dt.is_float(d)), "\t", Bool.show(S.Dt.is_unsigned(d)), "\t",
    Bool.show(S.Dt.is_bool(d)), "\t", range_text(D.dt_min(d)), "\t",
    range_text(D.dt_max(d)), "\t", fmax_text(D.fmax(d)), "\n"])

def rows(ds: List<&2, S.Dt>, acc: String) -> String:
  match ds:
    case Nil{}: acc
    case h <> t: rows(t, String.append(acc, row(h)))

# least_upper over every ordered pair of dtypes.all() -- 17 x 17 = 289 rows.
#
# TWO FOLDS, NOT A Maybe. The first draft carried the outer dtype as a
# `Maybe<&2, S.Dt>` and threaded it through one self-call, which cannot be
# written: the field of a `Maybe` cannot be passed to a reusable (`+`) parameter,
# and `lut_row` must read each dtype twice (`dt_name` and `least_upper.of`), so
# its parameters HAVE to be `+`. Passing the outer dtype as a `+` parameter of
# its own def works instead -- `+a` is passed BARE to every use, and the inner
# fold returns the block so the outer fold can append it whole.
#
# Two measured Bend rules cost the three earlier attempts, and both are in
# bend2-constraints.md at the end of 2026-10-02:
#   * a `+` PARAMETER and a `+` CASE BINDER may only be passed BARE. `use2(+a, b)`
#     fails with "expected: a bound variable / observed: a^-1", and so does
#     `use2(a, +h)` for `case +h`. A PLAIN binder may be passed either way.
#   * a self-call's arguments are read LEFT TO RIGHT, each passed unchanged until
#     one shrinks -- so a value reused in a later argument has to be bound first
#     with `+r = ...`, and a value used by two arms needs `case +h <> +t`.

# can_lossless_cast over every pair, same shape.

# sum_acc_dtype under each SUM_DTYPE tinygrad accepts.

# finfo over the floats, and "-" for the one dtype dtype.py raises on.

# commit_int, over every value that lands on a rung boundary and one either side
# of it. The bound values come from the dtypes themselves, so the two sides
# cannot drift: if dt_max moves, the case moves with it.

type Bounds is Data:
  Bounds{lo: H.I64, hi: H.I64, di: S.Dt}

# a limit and the values either side of it
def near(a: Maybe<&1, H.I64>, acc: List<&2, H.I64>) -> List<&2, H.I64>:
  match a:
    case Some{+v}: List.append(&2, H.I64, acc,
      [H.i64_sub(v, H.i64_of_i32(1)), v, H.i64_add(v, H.i64_of_i32(1))])
    case None{}: acc

def i64_edges(+d: S.Dt) -> List<&2, H.I64>:
  near(D.dt_min(d), near(D.dt_max(d), [H.i64_of_i32(0)]))

def edges.go(ds: List<&2, S.Dt>, acc: List<&2, H.I64>) -> List<&2, H.I64>:
  match ds:
    case Nil{}: acc
    case d <> t: edges.go(t, List.append(&2, H.I64, acc, i64_edges(d)))

# only the six dtypes whose bitsize is at most 32 generate edges. The I64 is a
# SIGNED pair of U32s, so its range is [-2^63, 2^63-1]: int64's `min - 1` and
# uint64's `max + 1` have no image, and `i64_sub`/`i64_add` SATURATE rather than
# wrapping -- so int64's min-1 would print as 2147483647:4294967295, which is
# +2^63-1, a value the I64 does hold. Two different cases, one row, and the row
# says the wrong thing; uint64's three top edges were 3930 red rows, all of them
# the u64 rung of `commit_int` answering int64 where CPython answers uint64.
#
# What is given up is stated rather than hidden: int64's and uint64's LIMITS are
# still gated, in the `rows` group above, and the u64 row there is the one place
# the signed-pair deviation is reported instead of restated three thousand times.
def edges() -> List<&2, H.I64>:
  edges.go([S.int8(), S.uint8(), S.int16(), S.uint16(), S.int32(), S.uint32()], Nil{})

