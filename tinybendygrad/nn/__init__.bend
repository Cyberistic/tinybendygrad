import Base
import ./../tensor.bend as T
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S

import ./../uop/ops.bend as O
import ./state.bend as ST

# method and no registry, and `get_state_dict` (state.py:89) reaches a layer by
def nn_app(xs: List<&2, ST.Ent>, e: ST.Ent) -> List<&2, ST.Ent>:
  List.append(&2, ST.Ent, xs, [e])

def nn_len(xs: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, xs))

def nn_neg1() -> H.I64: H.i64_of_i32(4294967295)
def nn_i64_app(xs: List<&2, H.I64>, v: H.I64) -> List<&2, H.I64>:
  List.append(&2, H.I64, xs, [v])

# `make_tuple` -- tinygrad/helpers.py:51, `(x,)*cnt` when x is an int and
def nn_mt(x: U32, cnt: U32) -> List<&2, U32>: H.make_tuple_rep(x, cnt)
def nn_mt_seq(xs: List<&2, U32>) -> List<&2, U32>: H.to_tuple_seq(xs)


def nn_half(+m: U32) -> U32: U32.div(m, 2)
def nn_prod(d: U32, k: U32) -> U32: U32.mul(d, U32.sub(k, 1))

def nn_groups(in_c: U32, groups: U32) -> U32: U32.div(in_c, groups)
def nn_k1(k: U32) -> U32: U32.sub(k, 1)

def nn_pair.right(+m: U32, +h: U32) -> List<&2, U32>:
  [h, U32.sub(m, h)]

def nn_pair.left(+d: U32, +k: U32) -> List<&2, U32>:
  nn_pair.right(nn_prod(d, k), nn_half(nn_prod(d, k)))

def nn_pad.go(ds: List<&2, U32>, ks: List<&2, U32>, acc: List<&2, List<&2, U32>>) ->
  List<&2, List<&2, U32>>:
  match ds:
    case Nil{}: acc
    case d <> t:
      match ks:
        case Nil{}: acc
        case k <> u: nn_pad.go(t, u, List.append(&2, List<&2, U32>, acc, [nn_pair.left(d, k)]))

def nn_same(dil: U32, +ks: List<&2, U32>) -> List<&2, U32>:
  H.flatten_u32(nn_pad.go(List.reverse(&2, U32, nn_mt(dil, nn_len(ks))),
    List.reverse(&2, U32, ks), Nil{}))


def nn_scale(f: F32, n: F32) -> F32: F32.div(1.0, F32.sqrt(F32.mul(f, n)))
def nn_bound(n: F32) -> F32: F32.div(1.0, F32.sqrt(n))

# `Tensor.glorot_uniform`'s bound -- mixin/rand.py:201,
def nn_glorot(fan_in: F32, fan_out: F32) -> F32: F32.sqrt(F32.div(6.0, F32.add(fan_in, fan_out)))

# TODO(p3) mixin/rand.py:158  symbol=uniform  -- `Tensor.uniform` / `Tensor.glorot_uniform`