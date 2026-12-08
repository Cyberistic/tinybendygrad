
# (tinygrad/viz/cli.py:51-55 -- upstream's `to_str` IS the function and it is at

import Base
import ./../helpers.bend as H

# `marker_st` -- cli.py:58. `next(e["ts"] for e in markers if e["name"] == name)`

type Marker is Data:
  Marker{name: String, ts: H.I64}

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

def pad(n: Nat, +w: Nat) -> String: String.repeat(" ", Nat.sub(w, n))

def u32(v: U32) -> String: U32.show(v)

def marker_st.go(ms: List<&2, Marker>, +name: String) -> Maybe<&2, H.I64>:
  match ms:
    case Nil{}: None{}
    case +h <> t: Bool.pick(Maybe<&2, H.I64>, String.eq(Marker.nm(h), name), Some{Marker.ts(h)}, marker_st.go(t, name))

def get.go(items: List<&2, Item>, +key: String) -> Maybe<&2, String>:
  match items:
    case Nil{}: None{}
    case +h <> t: Bool.pick(Maybe<&2, String>, String.eq(H.ansistrip(Item.key(h)), key), Some{Item.val(h)}, get.go(t, key))

def get(items: List<&2, Item>, key: String) -> Maybe<&2, String>: get.go(items, key)

# `None` rendered as `none` so a row can name it without a `Maybe` show.
