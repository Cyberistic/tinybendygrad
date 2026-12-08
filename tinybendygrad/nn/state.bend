import Base
import ./../tensor.bend as T
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../dtype.bend as DT
import ./../uop/ops.bend as O

# HAVING. `get_state_dict` (state.py:89) is a LADDER over six Python types that

def sd_dot() -> Char: Char.from_u32(46)

type St is Data:
  SDHead{acc: List<&2, Char>}
  SDKeep{acc: List<&2, Char>}

def St.acc(s: St) -> List<&2, Char>:
  match s:
    case SDHead{acc}: acc
    case SDKeep{acc}: acc

def sd_drop.head(c: Char, acc: List<&2, Char>) -> St:
  match c:
    case '.': SDHead{acc}
    case _: SDKeep{List.append(&2, Char, acc, [c])}

def sd_drop.st(c: Char, s: St) -> St:
  match s:
    case SDHead{acc}: sd_drop.head(c, acc)
    case SDKeep{acc}: SDKeep{List.append(&2, Char, acc, [c])}

def sd_drop(cs: List<&2, Char>, s: St) -> List<&2, Char>:
  match cs:
    case Nil{}: St.acc(s)
    case c <> t: sd_drop(t, sd_drop.st(c, s))

def sd_lstrip(cs: List<&2, Char>) -> List<&2, Char>:
  sd_drop(cs, SDHead{Nil{}})

def sd_rev(cs: List<&2, Char>) -> List<&2, Char>:
  List.reverse(&2, Char, cs)

# `prefix.strip('.')`, state.py:103. `String.trim_start` is WHITESPACE-only in
def sd_strip(s: String) -> String:
  String.from_list(sd_rev(sd_lstrip(sd_rev(sd_lstrip(String.to_list(s))))))


type Kv is Data:
  Kv{k: String, o: Obj}

type Ent is Data:
  Ent{k: String, t: T.Tensor}

type Obj is Data:
  OTens{t: T.Tensor}
  OMap{es: List<&2, Kv>}
  OSeq{es: List<&2, Obj>}
  OOther{v: T.Tensor}

def Kv.k(e: Kv) -> String:
  match e:
    case Kv{k, o}: k

def Kv.o(e: Kv) -> Obj:
  match e:
    case Kv{k, o}: o

def Ent.k(e: Ent) -> String:
  match e:
    case Ent{k, t}: k

def Ent.t(e: Ent) -> T.Tensor:
  match e:
    case Ent{k, t}: t

def sd_cval.arg(a: O.Arg) -> U32:
  match a:
    case O.APy{v}:
      match v:
        case O.CInt{i}: H.lo32(i)
        case _: 0
    case _: 0

def sd_cval.node(n: O.Node) -> U32:
  match n:
    case O.Node{op, src, arg, tag, _, _}: sd_cval.arg(arg)

def sd_cval(+t: T.Tensor) -> U32:
  sd_cval.node(O.Arena.node(T.Tensor.ar(t), T.Tensor.u(t)))

type It is Data:
  It{p: String, o: Obj}

# the children of a mapping, each under `prefix + key + "."`
def gsd_esc(ks: List<&2, Kv>, +pf: String) -> List<&2, It>:
  match ks:
    case Nil{}: Nil{}
    case +e <> t: It{String.concat([pf, Kv.k(e), "."]), Kv.o(e)} <> gsd_esc(t, pf)

def gsd_idx(es: List<&2, Obj>, +n: U32, +pf: String) -> List<&2, It>:
  match es:
    case Nil{}: Nil{}
    case e <> t: List.append(&2, It, [It{String.concat([pf, U32.show(n), "."]), e}],
      gsd_idx(t, U32.add(n, 1), pf))

def gsd.go(k: Nat, ws: List<&2, It>, acc: List<&2, Ent>) -> List<&2, Ent>:
  match k:
    case 0n: List.reverse(&2, Ent, acc)
    case Succ{p}:
      match ws:
        case Nil{}: List.reverse(&2, Ent, acc)
        case It{pf, o} <> t:
          match o:
            # the tensor rung: it TERMINATES, it does not descend
            case OTens{tt}: gsd.go(p, t, Ent{sd_strip(pf), tt} <> acc)
            case OMap{es}: gsd.go(p, List.append(&2, It, gsd_esc(es, pf), t), acc)
            case OSeq{es}: gsd.go(p, List.append(&2, It, gsd_idx(es, 0, pf), t), acc)
            case OOther{v}: gsd.go(p, t, acc)

# `get_state_dict(obj, prefix='', tensor_type=Tensor)`, state.py:89. The fuel is
def sd_fuel() -> Nat: 64n

def get_state_dict(o: Obj) -> List<&2, Ent>:
  gsd.go(sd_fuel(), [It{"", o}], Nil{})

def get_state_dict.pf(o: Obj, pf: String) -> List<&2, Ent>:
  gsd.go(sd_fuel(), [It{pf, o}], Nil{})

# `state_dict.update` -- state.py:109/111. A `dict` collapses a repeated key to
def sd_put(+es: List<&2, Ent>, +e: Ent) -> List<&2, Ent>:
  match es:
    case Nil{}: [e]
    case +f <> t: Bool.pick(List<&2, Ent>, String.eq(Ent.k(f), Ent.k(e)),
      Ent{Ent.k(f), Ent.t(e)} <> t,
      List.append(&2, Ent, [f], sd_put(t, e)))

def sd_update.step(acc: List<&2, Ent>, e: Ent) -> List<&2, Ent>:
  sd_put(acc, e)

def sd_update(es: List<&2, Ent>) -> List<&2, Ent>:
  List.foldl(~&2, ~Ent, ~List<&2, Ent>, sd_update.step, es, Nil{})

def sd_collapsed(o: Obj) -> List<&2, Ent>:
  sd_update(get_state_dict(o))

def sd_collapsed.pf(o: Obj, pf: String) -> List<&2, Ent>:
  sd_update(get_state_dict.pf(o, pf))

# `get_parameters(obj)` -- state.py:126, `list(get_state_dict(obj).values())`.
def sd_values.step(acc: List<&2, T.Tensor>, e: Ent) -> List<&2, T.Tensor>:
  Ent.t(e) <> acc

def get_parameters(o: Obj) -> List<&2, T.Tensor>:
  List.reverse(&2, T.Tensor, List.foldl(~&2, ~Ent, ~List<&2, T.Tensor>, sd_values.step, sd_collapsed(o), Nil{}))

# safe_dtypes -- state.py:33-35, in the source's order, and `inverse_safe_dtypes`

# TODO(p3) hf.py:9  def hf_load  -- BLOCKED, and there is no `llm/hf.bend` to hold it. It needs

type Sd is Data:
  Sd{k: String, d: S.Dt}

def Sd.k(e: Sd) -> String:
  match e:
    case Sd{k, d}: k

def Sd.d(e: Sd) -> S.Dt:
  match e:
    case Sd{k, d}: d

def safe_dtypes() -> List<&2, Sd>:
  [Sd{"BOOL", S.boolean()}, Sd{"I8", S.int8()}, Sd{"U8", S.uint8()}, Sd{"I16", S.int16()},
   Sd{"U16", S.uint16()}, Sd{"I32", S.int32()}, Sd{"U32", S.uint32()}, Sd{"I64", S.int64()},
   Sd{"U64", S.uint64()}, Sd{"F8_E4M3", S.fp8e4m3()}, Sd{"F8_E5M2", S.fp8e5m2()},
   Sd{"F16", S.half()}, Sd{"BF16", S.bfloat16()}, Sd{"F32", S.single()}, Sd{"F64", S.double()}]

# `safe_load`'s `safe_dtypes[v['dtype']]` -- state.py:61. A `Maybe` because a
def sd_lookup(es: List<&2, Sd>, +nm: String) -> Maybe<&1, S.Dt>:
  match es:
    case Nil{}: None{}
    case +e <> t: Bool.pick(Maybe<&1, S.Dt>, String.eq(Sd.k(e), nm), Some{Sd.d(e)}, sd_lookup(t, nm))

def sd_get(nm: String) -> Maybe<&1, S.Dt>:
  sd_lookup(safe_dtypes(), nm)

def sd_inv(es: List<&2, Sd>, +dt: S.Dt) -> Maybe<&1, String>:
  match es:
    case Nil{}: None{}
    case +e <> t: Bool.pick(Maybe<&1, String>, O.eq_dt(Sd.d(e), dt), Some{Sd.k(e)}, sd_inv(t, dt))

def sd_name(dt: S.Dt) -> Maybe<&1, String>:
  sd_inv(safe_dtypes(), dt)

# `dtypes.weaks` is `(weakint, weakfloat)` -- tinygrad/dtype.py:160 -- and `safe_save`
def sd_is_weak(+dt: S.Dt) -> Bool:
  Bool.or(O.eq_dt(dt, S.weakint()), O.eq_dt(dt, S.weakfloat()))

# `TensorIO.seek` -- state.py:25.

def sd_i64(n: U32) -> H.I64: H.i64_of_i32(n)

# `max(0, x)` -- the clamp is SIGNED, which is the whole point of the I64 above.
def sd_seek.above(+x: H.I64, +zero: H.I64) -> H.I64:
  Bool.pick(H.I64, H.i64_is_neg(x), zero, x)

def sd_seek.pick.of(m: Maybe<&1, H.I64>, off: H.I64) -> H.I64:
  match m:
    case Some{x}: x
    case None{}: off

def sd_seek.pick(whence: U32, +off: H.I64, +pos: H.I64, +len_: H.I64) -> H.I64:
  sd_seek.pick.of(List.get(&1, H.I64, [off, H.i64_add(pos, off), H.i64_add(len_, off)],
    U32.to_nat(whence)), off)

def sd_seek.clamp(+len_: H.I64, +x: H.I64) -> H.I64:
  Bool.pick(H.I64, H.i64_le(x, len_), x, len_)

def sd_seek(+len_: U32, pos: U32, off: U32, whence: U32) -> H.I64:
  sd_seek.clamp(sd_i64(len_), sd_seek.above(sd_seek.pick(whence, sd_i64(off), sd_i64(pos), sd_i64(len_)),
    sd_i64(0)))

def sd_seek_v(len_: U32, pos: U32, off: U32, whence: U32) -> String:
  H.i64_text(sd_seek(len_, pos, off, whence))

# TODO(p3) state.py:8   TensorIO        -- `io.RawIOBase`; `readinto` (:17, symbol=readinto) needs

def sd_fc_whitelist() -> List<&2, String>:
  ["torch", "collections", "numpy", "_codecs"]

def sd_fc_dot() -> Char: Char.from_u32(46)

def sd_fc_root(+s: String) -> String:
  Maybe.default(&2, String, List.head(&2, String, String.split(s, sd_fc_dot())), "")

def sd_fc_allowed.of(root: String) -> Bool:
  List.contains(String, String.eq, sd_fc_whitelist(), root)

def sd_fc_allowed(+m: String) -> Bool:
  sd_fc_allowed.of(sd_fc_root(m))

def sd_dbg_text(+module: String, name: String) -> String:
  String.concat(["WARNING: returning Dummy for ", module, " ", name])

def sd_dbg_text.gate(open: Bool, t: String) -> String:
  match open:
    case True{}: t
    case _: ""

def sd_fc_dummy(+module: String) -> Bool:
  Bool.not(sd_fc_allowed(module))

def sd_dbg(dbg: U32, +module: String, name: String) -> String:
  sd_dbg_text.gate(Bool.and(H.debug_ge(dbg, 2), sd_fc_dummy(module)),
                   sd_dbg_text(module, name))

def sd_row(nm: String, b: Bool) -> IO(Unit):
  IO.print(String.concat([nm, "=", Bool.show(b)]))

def sd_keys(es: List<&2, Ent>) -> String:
  List.foldl(~&2, ~Ent, ~String, (acc: String) => (e: Ent) => String.concat([acc, Ent.k(e), ","]), es, "")

def sd_spellings(es: List<&2, Sd>) -> String:
  List.foldl(~&2, ~Sd, ~String, (acc: String) => (e: Sd) => String.concat([acc, Sd.k(e), ","]), es, "")

def sd_strip_keys(o: Obj) -> String:
  sd_keys(sd_collapsed.pf(o, sd_strip("")))


def sd_t1() -> T.Tensor:
  T.tn_const(O.Arena.empty(), O.CInt{H.i64_of_i32(1)})

def sd_t2() -> T.Tensor:
  T.tn_const(O.Arena.empty(), O.CInt{H.i64_of_i32(2)})

def sd_t3() -> T.Tensor:
  T.tn_const(O.Arena.empty(), O.CInt{H.i64_of_i32(3)})

def t_tens() -> IO(Unit):
  sd_row("sd_tens", String.eq(sd_keys(sd_collapsed(OTens{sd_t1()})), ","))

# `{'w': t}` -- a dict. CPython: `['w']`.
def t_map() -> IO(Unit):
  sd_row("sd_map", String.eq(sd_keys(sd_collapsed(OMap{[Kv{"w", OTens{sd_t1()}}]})), "w,"))

def t_seq() -> IO(Unit):
  sd_row("sd_seq", String.eq(sd_keys(sd_collapsed(OSeq{[OTens{sd_t1()}, OTens{sd_t2()}]})), "0,1,"))

def t_nest() -> IO(Unit):
  bn : Obj = OMap{[Kv{"weight", OTens{sd_t1()}}, Kv{"bias", OTens{sd_t2()}},
    Kv{"num_batches_tracked", OTens{sd_t3()}}, Kv{"running_mean", OTens{sd_t1()}},
    Kv{"running_var", OTens{sd_t2()}}]}
  tail : Obj = OMap{[Kv{"weight", OTens{sd_t3()}}]}
  layers : Obj = OSeq{[bn, OOther{sd_t2()}, tail]}
  nested : Obj = OMap{[Kv{"layers", layers}]}
  sd_row("sd_nest", String.eq(sd_keys(sd_collapsed(nested)),
    "layers.0.weight,layers.0.bias,layers.0.num_batches_tracked,layers.0.running_mean," ++
    "layers.0.running_var,layers.2.weight,"))

def t_strip() -> IO(Unit):
  sd_row("sd_strip", Bool.and(
    Bool.and(String.eq(sd_strip(""), ""), String.eq(sd_strip("."), "")),
    Bool.and(Bool.and(String.eq(sd_strip(".."), ""), String.eq(sd_strip(".a."), "a")),
      Bool.and(String.eq(sd_strip("a..b.."), "a..b"), String.eq(sd_strip("a"), "a")))))

def t_attr() -> IO(Unit):
  sd_row("sd_attr", Bool.and(
    String.eq(sd_keys(sd_collapsed(OMap{[Kv{"a", OTens{sd_t1()}}, Kv{"b", OTens{sd_t2()}}]})), "a,b,"),
    String.eq(sd_keys(sd_collapsed(OMap{[Kv{"q", OTens{sd_t1()}}]})), "q,")))

def t_ord() -> IO(Unit):
  sd_row("sd_ord", String.eq(
    sd_keys(sd_collapsed(OMap{[Kv{"z", OTens{sd_t1()}}, Kv{"a", OTens{sd_t2()}}]})), "z,a,"))

def sd_t9() -> T.Tensor:
  T.tn_const(O.Arena.empty(), O.CInt{H.i64_of_i32(9)})

def sd_first_val(es: List<&2, Ent>) -> U32:
  match es:
    case Nil{}: 0
    case e <> _t: sd_cval(Ent.t(e))

def t_dup() -> IO(Unit):
  +collapsed : List<&2, Ent> = sd_collapsed(OMap{[Kv{"a.b", OTens{sd_t1()}},
    Kv{"a", OMap{[Kv{"b", OTens{sd_t9()}}]}}]})
  sd_row("sd_dup", Bool.and(
    Bool.and(U32.is_eq(U32.from_nat(List.length(&2, Ent, collapsed)), 1),
      String.eq(sd_keys(collapsed), "a.b,")),
    U32.is_eq(sd_first_val(collapsed), 9)))

def t_safe() -> IO(Unit):
  sd_row("sd_safe", String.eq(sd_spellings(safe_dtypes()),
    "BOOL,I8,U8,I16,U16,I32,U32,I64,U64,F8_E4M3,F8_E5M2,F16,BF16,F32,F64,"))

def sd_all_get.go(es: List<&2, Sd>) -> Bool:
  match es:
    case Nil{}: True{}
    case +e <> t: Bool.and(Maybe.is_some(&1, S.Dt, sd_get(Sd.k(e))), sd_all_get.go(t))

def sd_all_get(es: List<&2, Sd>) -> Bool:
  sd_all_get.go(es)

def sd_distinct.pair(seen: List<&2, Sd>, +e: Sd) -> Bool:
  match seen:
    case Nil{}: True{}
    case +f <> u: Bool.and(Bool.not(O.eq_dt(Sd.d(f), Sd.d(e))), sd_distinct.pair(u, e))

def sd_distinct.go(es: List<&2, Sd>, +seen: List<&2, Sd>) -> Bool:
  match es:
    case Nil{}: True{}
    case +e <> t: Bool.and(sd_distinct.pair(seen, e), sd_distinct.go(t, List.append(&2, Sd, seen, [e])))

def sd_distinct(es: List<&2, Sd>) -> Bool:
  sd_distinct.go(es, Nil{})

def t_safedt() -> IO(Unit):
  sd_row("sd_safedt", Bool.and(sd_all_get(safe_dtypes()), sd_distinct(safe_dtypes())))

def t_invn() -> IO(Unit):
  sd_row("sd_invn", U32.is_eq(U32.from_nat(List.length(&2, Sd, safe_dtypes())), 15))

def sd_rt.hit(m: Maybe<&1, String>, k: String) -> Bool:
  match m:
    case Some{got}: String.eq(got, k)
    case None{}: False{}

def sd_rt(dt: S.Dt, k: String) -> Bool:
  sd_rt.hit(sd_name(dt), k)

def sd_inv_all(es: List<&2, Sd>) -> Bool:
  match es:
    case Nil{}: True{}
    case +e <> t: Bool.and(sd_rt(Sd.d(e), Sd.k(e)), sd_inv_all(t))

def t_inv() -> IO(Unit):
  sd_row("sd_inv", sd_inv_all(safe_dtypes()))

def t_seek() -> IO(Unit):
  sd_row("sd_seek", Bool.and(
    Bool.and(String.eq(sd_seek_v(1, 0, 0, 0), "0:0"), String.eq(sd_seek_v(1, 0, 1, 0), "0:1")),
    Bool.and(Bool.and(String.eq(sd_seek_v(1, 0, 4294967295, 0), "0:0"),
      String.eq(sd_seek_v(1, 0, 1, 1), "0:1")),
      Bool.and(Bool.and(String.eq(sd_seek_v(1, 0, 0, 2), "0:1"),
        String.eq(sd_seek_v(1, 0, 9, 0), "0:1")),
        String.eq(sd_seek_v(1, 0, 4294967291, 0), "0:0")))))

# `len(get_parameters(model))` -- state.py:126 -- which is the count of LEAVES and
def t_param() -> IO(Unit):
  bn : Obj = OMap{[Kv{"weight", OTens{sd_t1()}}, Kv{"bias", OTens{sd_t2()}},
    Kv{"num_batches_tracked", OTens{sd_t3()}}, Kv{"running_mean", OTens{sd_t1()}},
    Kv{"running_var", OTens{sd_t2()}}]}
  tail : Obj = OMap{[Kv{"weight", OTens{sd_t3()}}, Kv{"bias", OTens{sd_t1()}}]}
  layers : Obj = OSeq{[bn, OOther{sd_t2()}, tail]}
  sd_row("sd_param", U32.is_eq(
    U32.from_nat(List.length(&2, T.Tensor, get_parameters(OMap{[Kv{"layers", layers}]}))), 7))

