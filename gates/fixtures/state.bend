# gates/fixtures/state.bend -- the fourteen rows `tinybendygrad/nn/state.bend` is
# measured on, moved out of the port. The port keeps the dict/collapse machinery,
# `get_parameters` and `safe_dtypes`; these rows read them through `P.`.
#
# `gates/state_census.bend` drives them.

import Base
import ./../../tinybendygrad/nn/state.bend as P
import ./../../tinybendygrad/tensor.bend as T

def t_tens() -> IO(Unit):
  P.sd_row("sd_tens", String.eq(P.sd_keys(P.sd_collapsed(P.OTens{P.sd_t1()})), ","))

# `{'w': t}` -- a dict. CPython: `['w']`.
def t_map() -> IO(Unit):
  P.sd_row("sd_map", String.eq(P.sd_keys(P.sd_collapsed(P.OMap{[P.Kv{"w", P.OTens{P.sd_t1()}}]})), "w,"))

def t_seq() -> IO(Unit):
  P.sd_row("sd_seq", String.eq(P.sd_keys(P.sd_collapsed(P.OSeq{[P.OTens{P.sd_t1()}, P.OTens{P.sd_t2()}]})), "0,1,"))

def t_nest() -> IO(Unit):
  bn : P.Obj = P.OMap{[P.Kv{"weight", P.OTens{P.sd_t1()}}, P.Kv{"bias", P.OTens{P.sd_t2()}},
    P.Kv{"num_batches_tracked", P.OTens{P.sd_t3()}}, P.Kv{"running_mean", P.OTens{P.sd_t1()}},
    P.Kv{"running_var", P.OTens{P.sd_t2()}}]}
  tail : P.Obj = P.OMap{[P.Kv{"weight", P.OTens{P.sd_t3()}}]}
  layers : P.Obj = P.OSeq{[bn, P.OOther{P.sd_t2()}, tail]}
  nested : P.Obj = P.OMap{[P.Kv{"layers", layers}]}
  P.sd_row("sd_nest", String.eq(P.sd_keys(P.sd_collapsed(nested)),
    "layers.0.weight,layers.0.bias,layers.0.num_batches_tracked,layers.0.running_mean," ++
    "layers.0.running_var,layers.2.weight,"))

def t_strip() -> IO(Unit):
  P.sd_row("sd_strip", Bool.and(
    Bool.and(String.eq(P.sd_strip(""), ""), String.eq(P.sd_strip("."), "")),
    Bool.and(Bool.and(String.eq(P.sd_strip(".."), ""), String.eq(P.sd_strip(".a."), "a")),
      Bool.and(String.eq(P.sd_strip("a..b.."), "a..b"), String.eq(P.sd_strip("a"), "a")))))

def t_attr() -> IO(Unit):
  P.sd_row("sd_attr", Bool.and(
    String.eq(P.sd_keys(P.sd_collapsed(P.OMap{[P.Kv{"a", P.OTens{P.sd_t1()}}, P.Kv{"b", P.OTens{P.sd_t2()}}]})), "a,b,"),
    String.eq(P.sd_keys(P.sd_collapsed(P.OMap{[P.Kv{"q", P.OTens{P.sd_t1()}}]})), "q,")))

def t_ord() -> IO(Unit):
  P.sd_row("sd_ord", String.eq(
    P.sd_keys(P.sd_collapsed(P.OMap{[P.Kv{"z", P.OTens{P.sd_t1()}}, P.Kv{"a", P.OTens{P.sd_t2()}}]})), "z,a,"))

def t_dup() -> IO(Unit):
  +collapsed : List<&2, P.Ent> = P.sd_collapsed(P.OMap{[P.Kv{"a.b", P.OTens{P.sd_t1()}},
    P.Kv{"a", P.OMap{[P.Kv{"b", P.OTens{P.sd_t9()}}]}}]})
  P.sd_row("sd_dup", Bool.and(
    Bool.and(U32.is_eq(U32.from_nat(List.length(&2, P.Ent, collapsed)), 1),
      String.eq(P.sd_keys(collapsed), "a.b,")),
    U32.is_eq(P.sd_first_val(collapsed), 9)))

def t_safe() -> IO(Unit):
  P.sd_row("sd_safe", String.eq(P.sd_spellings(P.safe_dtypes()),
    "BOOL,I8,U8,I16,U16,I32,U32,I64,U64,F8_E4M3,F8_E5M2,F16,BF16,F32,F64,"))

def t_safedt() -> IO(Unit):
  P.sd_row("sd_safedt", Bool.and(P.sd_all_get(P.safe_dtypes()), P.sd_distinct(P.safe_dtypes())))

def t_invn() -> IO(Unit):
  P.sd_row("sd_invn", U32.is_eq(U32.from_nat(List.length(&2, P.Sd, P.safe_dtypes())), 15))

def t_inv() -> IO(Unit):
  P.sd_row("sd_inv", P.sd_inv_all(P.safe_dtypes()))

def t_seek() -> IO(Unit):
  P.sd_row("sd_seek", Bool.and(
    Bool.and(String.eq(P.sd_seek_v(1, 0, 0, 0), "0:0"), String.eq(P.sd_seek_v(1, 0, 1, 0), "0:1")),
    Bool.and(Bool.and(String.eq(P.sd_seek_v(1, 0, 4294967295, 0), "0:0"),
      String.eq(P.sd_seek_v(1, 0, 1, 1), "0:1")),
      Bool.and(Bool.and(String.eq(P.sd_seek_v(1, 0, 0, 2), "0:1"),
        String.eq(P.sd_seek_v(1, 0, 9, 0), "0:1")),
        String.eq(P.sd_seek_v(1, 0, 4294967291, 0), "0:0")))))

# `len(get_parameters(model))` -- state.py:126 -- which is the count of LEAVES and
def t_param() -> IO(Unit):
  bn : P.Obj = P.OMap{[P.Kv{"weight", P.OTens{P.sd_t1()}}, P.Kv{"bias", P.OTens{P.sd_t2()}},
    P.Kv{"num_batches_tracked", P.OTens{P.sd_t3()}}, P.Kv{"running_mean", P.OTens{P.sd_t1()}},
    P.Kv{"running_var", P.OTens{P.sd_t2()}}]}
  tail : P.Obj = P.OMap{[P.Kv{"weight", P.OTens{P.sd_t3()}}, P.Kv{"bias", P.OTens{P.sd_t1()}}]}
  layers : P.Obj = P.OSeq{[bn, P.OOther{P.sd_t2()}, tail]}
  P.sd_row("sd_param", U32.is_eq(
    U32.from_nat(List.length(&2, T.Tensor, P.get_parameters(P.OMap{[P.Kv{"layers", layers}]}))), 7))
