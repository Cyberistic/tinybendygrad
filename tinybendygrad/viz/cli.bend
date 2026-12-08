
# (tinygrad/viz/cli.py:51-55 -- upstream's `to_str` IS the function and it is at

import Base
import ./../helpers.bend as H

# `marker_st` -- cli.py:58. `next(e["ts"] for e in markers if e["name"] == name)`

type Marker is Data:
  Marker{name: String, ts: H.I64}

def Marker.of(name: String, ts: H.I64) -> Marker: Marker{name, ts}

def Marker.nm(+m: Marker) -> String:
  match m:
    case Marker{name, ts}: name

def Marker.ts(+m: Marker) -> H.I64:
  match m:
    case Marker{name, ts}: ts

# `get(data, key)` -- cli.py:75-80. `for k, v in data.items(): if ansistrip(k) ==

type Item is Data:
  Item{k: String, v: String}

def Item.key(+i: Item) -> String:
  match i:
    case Item{k, v}: k

def Item.val(+i: Item) -> String:
  match i:
    case Item{k, v}: v

# `fmt_top` / `fmt_all` -- cli.py:83-91. Both are PADDED COLUMNS and the pads are

def pad_w(+n: Nat, +w: Nat) -> Nat: Bool.pick(Nat, Nat.is_ge(n, w), 0n, Nat.sub(w, n))

def pad_or0(+n: Nat, w: Nat) -> String: String.repeat(" ", pad_w(n, w))

def pad(n: Nat, +w: Nat) -> String: String.repeat(" ", Nat.sub(w, n))

def pad_name(nm: String, +w: Nat) -> String: pad_or0(String.length(H.ansistrip(nm)), w)

def u32(v: U32) -> String: U32.show(v)

def fmt_top.data(has_fmt: Bool) -> String: Bool.pick(String, has_fmt, "    ", "")

def fmt_top(+nm: String, dur: H.I64, cnt: U32, pct: U32, has_fmt: Bool) -> String:
  String.concat([nm, pad_name(nm, 38n), " ", u32(cnt), " ", u32(pct), "%", fmt_top.data(has_fmt)])

def dev7(+dev: String) -> String: String.take(dev, 7n)

def fmt_all_kernel(dev: String, +nm: String) -> String:
  String.concat(["*** ", dev7(dev), " ", nm, pad_name(nm, 46n)])

def fmt_all_marker(dev: String, +nm: String) -> String: String.concat(["--- ", dev, " ", nm])

def marker_st.go(ms: List<&2, Marker>, +name: String) -> Maybe<&2, H.I64>:
  match ms:
    case Nil{}: None{}
    case +h <> t: Bool.pick(Maybe<&2, H.I64>, String.eq(Marker.nm(h), name), Some{Marker.ts(h)}, marker_st.go(t, name))

def marker_st(ms: List<&2, Marker>, name: String) -> Maybe<&2, H.I64>: marker_st.go(ms, name)

def get.go(items: List<&2, Item>, +key: String) -> Maybe<&2, String>:
  match items:
    case Nil{}: None{}
    case +h <> t: Bool.pick(Maybe<&2, String>, String.eq(H.ansistrip(Item.key(h)), key), Some{Item.val(h)}, get.go(t, key))

def get.miss.at(key: String) -> Maybe<&2, String>: None{}

def get.miss(key: String) -> Maybe<&2, String>: get.miss.at(key)

def get(items: List<&2, Item>, key: String) -> Maybe<&2, String>: get.go(items, key)

# `None` rendered as `none` so a row can name it without a `Maybe` show.
