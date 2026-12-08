import Base
import ../dtype.bend as D
import ../helpers.bend as H
import ../LAWS/spec.bend as S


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


# can_lossless_cast over every pair, same shape.

# sum_acc_dtype under each SUM_DTYPE tinygrad accepts.

# finfo over the floats, and "-" for the one dtype dtype.py raises on.


type Bounds is Data:
  Bounds{lo: H.I64, hi: H.I64, di: S.Dt}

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

def edges() -> List<&2, H.I64>:
  edges.go([S.int8(), S.uint8(), S.int16(), S.uint16(), S.int32(), S.uint32()], Nil{})

