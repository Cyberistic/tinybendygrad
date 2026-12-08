
#   serve.py:693  open(os.path.join(os.path.dirname(__file__), "index.html"))

import Base
import ./../uop/ops.bend as O
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S


def pack_u8(acc: List<&2, U32>, +v: U32) -> List<&2, U32>: List.append(&2, U32, acc, [U32.and(v, 255)])

def pack_u32(acc: List<&2, U32>, +v: U32) -> List<&2, U32>:
  List.append(&2, U32, acc, [U32.and(v, 255), U32.and(U32.shrn(v, 8n), 255), U32.and(U32.shrn(v, 16n), 255), U32.and(U32.shrn(v, 24n), 255)])

def pack_u64(acc: List<&2, U32>, +v: H.I64) -> List<&2, U32>: pack_u32(pack_u32(acc, H.lo32(v)), H.hi32(v))

def hexdig(n: Nat) -> String:
  match n:
    case 0n: "0"
    case 1n: "1"
    case 2n: "2"
    case 3n: "3"
    case 4n: "4"
    case 5n: "5"
    case 6n: "6"
    case 7n: "7"
    case 8n: "8"
    case 9n: "9"
    case 10n: "a"
    case 11n: "b"
    case 12n: "c"
    case 13n: "d"
    case 14n: "e"
    case _: "f"

def hexdig_of(v: U32) -> String: hexdig(U32.to_nat(v))

def hexbyte(+b: U32) -> String: String.concat([hexdig_of(U32.shrn(b, 4n)), hexdig_of(U32.and(b, 15))])

def hex_of(bs: List<&2, U32>) -> String:
  match bs:
    case Nil{}: ""
    case +b <> t: hexbyte(b) ++ hex_of(t)


def jcat(ss: List<&1, String>) -> String:
  match ss:
    case Nil{}: ""
    case h <> t: h ++ jcat(t)

def comma(ss: List<&2, String>) -> String:
  match ss:
    case Nil{}: ""
    case h <> Nil{}: h
    case h <> t: h ++ "," ++ comma(t)

def jcat2(ss: List<&2, String>) -> String:
  match ss:
    case Nil{}: ""
    case h <> t: h ++ jcat2(t)

def s1(s: String) -> List<&2, String>: [s]

def splitc(s: String, c: Char) -> List<&2, String>: String.split(s, c)
def sp(s: String) -> List<&2, String>: String.split(s, Char.from_u32(32))
def cl(s: String) -> List<&2, String>: String.split(s, Char.from_u32(58))

def ws_step(+h: String, +t: List<&2, String>) -> List<&2, String>:
  Bool.pick(List<&2, String>, String.is_empty(h), t, List.append(&2, String, [h], t))

def ws_split.go(cs: List<&2, String>) -> List<&2, String>:
  match cs:
    case Nil{}: Nil{}
    case h <> t: ws_step(String.trim(h), ws_split.go(t))

type P is Data:
  P{n: U32, ok: Bool}

def P.num(+p: P) -> U32:
  match p:
    case P{n, ok}: n

def P.live(+p: P) -> Bool:
  match p:
    case P{n, ok}: ok

def head_of(cs: List<&2, Char>) -> Char:
  match cs:
    case Nil{}: Char.from_u32(48)
    case w <> _r: w

def digit_val(h: Char) -> U32: U32.sub(Char.to_u32(h), 48)

def parse_step(isdig: Bool, +acc: P, h: Char) -> P:
  Bool.pick(P, isdig, P{U32.add(U32.mul(P.num(acc), 10), digit_val(h)), P.live(acc)}, P{P.num(acc), False{}})

def parse_go(cs: List<&2, Char>, +acc: P) -> P:
  match cs:
    case Nil{}: acc
    case +h <> t: parse_go(t, parse_step(Char.is_digit(h), acc, h))

def parse(s: String) -> P: parse_go(String.to_list(s), P{0, True{}})

def alldig(cs: List<&2, Char>, +ok: Bool) -> Bool:
  match cs:
    case Nil{}: ok
    case +h <> t: alldig(t, Bool.and(ok, Char.is_digit(h)))

def is_digits(+s: String) -> Bool: Bool.pick(Bool, String.is_empty(s), False{}, alldig(String.to_list(s), True{}))

def ord1(cs: List<&2, Char>) -> U32:
  match cs:
    case Nil{}: 0
    case h <> _t: Char.to_u32(h)

def ord_of(s: String) -> U32: ord1(String.to_list(s))


type Kv is Data:
  Kv{k: String, v: String}

def Kv.key(+kv: Kv) -> String:
  match kv:
    case Kv{k, v}: k

def Kv.val(+kv: Kv) -> String:
  match kv:
    case Kv{k, v}: v

def esc_char(c: Nat) -> String:
  match c:
    case 34n: "\\\""
    case 92n: "\\\\"
    case 10n: "\\n"
    case 9n: "\\t"
    case 13n: "\\r"
    case _: String.from_list([Char.from_u32(U32.from_nat(c))])

def json_esc(cs: List<&2, Char>) -> String:
  match cs:
    case Nil{}: ""
    case h <> t: esc_char(U32.to_nat(Char.to_u32(h))) ++ json_esc(t)

def json_str(s: String) -> String: String.concat(["\"", json_esc(String.to_list(s)), "\""])

def json_rest(kvs: List<&2, Kv>) -> String:
  match kvs:
    case Nil{}: ""
    case +h <> Nil{}: String.concat([json_str(Kv.key(h)), ": ", Kv.val(h)])
    case h <> t: String.concat([json_str(Kv.key(h)), ": ", Kv.val(h), ", ", json_rest(t)])

def json_obj(+kvs: List<&2, Kv>) -> String:
  Bool.pick(String, List.is_empty(&2, Kv, kvs), "{}", String.concat(["{", json_rest(kvs), "}"]))


def uops_color.tail(mv: Bool, +al: Bool) -> String:
  Bool.pick(String, mv, Bool.pick(String, al, "#ffffc0", "#D8F9E4"), Bool.pick(String, al, "#ffffc0", "#ffffff"))

def uops_color.grp(op: O.Op, mv: Bool, al: Bool) -> String:
  match op:
    case O.OpsLOAD{}: "#ffc0c0"
    case O.OpsSTORE{}: "#87CEEB"
    case O.OpsCONST{}: "#e0e0e0"
    case O.OpsREDUCE{}: "#FF5B5B"
    case O.OpsRANGE{}: "#c8a0e0"
    case O.OpsBARRIER{}: "#ff8080"
    case O.OpsIF{}: "#c8b0c0"
    case O.OpsSPECIAL{}: "#c0c0ff"
    case O.OpsINDEX{}: "#CEF9B7"
    case O.OpsSTACK{}: "#D8F9E4"
    case O.OpsWMMA{}: "#efefc0"
    case O.OpsUNSHARD{}: "#f6ccff"
    case _p: uops_color.tail(mv, al)

def uops_color.ex(op: O.Op, mv: Bool, al: Bool) -> String:
  match op:
    case O.OpsBUFFER{}: "#B0BDFF"
    case O.OpsEXTERN{}: "#7FA8D8"
    case O.OpsGETADDR{}: "#9DB1F0"
    case O.OpsCOPY{}: "#ff90c0"
    case O.OpsNATIVE{}: "#bf71b6"
    case O.OpsCALL{}: "#00B7C8"
    case O.OpsPARAM{}: "#14686F"
    case O.OpsSOURCE{}: "#c0c0c0"
    case O.OpsBINARY{}: "#404040"
    case O.OpsLINEAR{}: "#7DF4FF"
    case O.OpsALLOC{}: "#C07788"
    case O.OpsALLREDUCE{}: "#ff40a0"
    case O.OpsMSELECT{}: "#d040a0"
    case O.OpsMSTACK{}: "#d040a0"
    case O.OpsSTAGE{}: "#FFC14D"
    case O.OpsREWRITE_ERROR{}: "#1a1b26"
    case O.OpsAFTER{}: "#8A7866"
    case O.OpsEND{}: "#524C46"
    case O.OpsBACKEDGE{}: "#464752"
    case O.OpsTHREEFRY{}: "#ffff80"
    case _p: uops_color.grp(op, mv, al)

# cli.py:121) so the LOOKUP is `name.contains(k)` and first-key-wins is what
def vs.tail(vs: List<&2, String>) -> List<&2, String>:
  match vs:
    case Nil{}: Nil{}
    case _v <> t: t

def vs.head(vs: List<&2, String>) -> Maybe<&1, String>:
  match vs:
    case Nil{}: None{}
    case v <> _r: Some{v}

def wave_color_of.step(+name: String, ks: List<&2, String>, +vs: List<&2, String>) -> Maybe<&1, String>:
  match ks:
    case Nil{}: None{}
    case +k <> t: Bool.pick(Maybe<&1, String>, String.contains(name, k),
                             vs.head(vs), wave_color_of.step(name, t, vs.tail(vs)))

def Kv.is_private(+kv: Kv) -> Bool: String.starts_with(Kv.key(kv), "_")

def Kv.of(k: String, v: String) -> Kv: Kv{k, v}

def is_some(m: Maybe<&2, String>) -> Bool:
  match m:
    case Some{s}: True{}
    case None{}: False{}

def maybe_json(m: Maybe<&2, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "null"

def Kv.maybe_kv(k: String, m: Maybe<&2, String>) -> Kv:
  match m:
    case Some{s}: Kv{k, json_str(s)}
    case None{}: Kv{k, "null"}
def Kv.ofu(k: String, v: U32) -> Kv: Kv{k, U32.show(v)}
def Kv.ofi(k: String, v: H.I64) -> Kv: Kv{k, H.i64_text(v)}

# `f"{query[0]}?ctx={query[1]}&step={query[2]}"` -- serve.py:57. The THREE parts
def step_query(path: String, ctx: U32, st: U32) -> String:
  String.concat([path, "?ctx=", U32.show(ctx), "&step=", U32.show(st)])

def create_step(name: String, path: String, ctx: U32, st: U32, data: Maybe<&2, String>, depth: U32, extra: List<&2, Kv>) -> List<&2, Kv>:
  List.append(&2, Kv, [Kv.of("name", json_str(name)),
                       Kv.of("query", json_str(step_query(path, ctx, st))),
                       Kv.maybe_kv("_data", data),
                       Kv.ofu("depth", depth)], extra)

def filter_keys.step(+h: Kv, +t: List<&2, Kv>) -> List<&2, Kv>:
  Bool.pick(List<&2, Kv>, Kv.is_private(h), t, List.append(&2, Kv, [h], t))

def filter_keys(kvs: List<&2, Kv>) -> List<&2, Kv>:
  match kvs:
    case Nil{}: Nil{}
    case +h <> t: filter_keys.step(h, filter_keys(t))

# upstream's `srender` is at `uop/ops.py:76`. `uop/render.bend`'s `sint_show` is
def v_of(hi: U32, lo: U32) -> H.I64: H.i64_of_hi_lo(hi, lo)

def dec_of.at(+hi: U32, +lo: U32) -> String: Bool.pick(String, U32.is_zero(hi), U32.show(lo), H.i64_text(v_of(hi, lo)))

def dec_of(+v: H.I64) -> String: dec_of.at(H.hi32(v), H.lo32(v))

def sint_str(s: O.Sint) -> String:
  match s:
    case O.SI{i}: dec_of(i)
    # `srender`'s answer for a UOp-typed shape element is ops.bend's to give.
    case O.SU{u}: String.concat(["#u", U32.show(u)])

def sint_list(ss: List<&2, O.Sint>) -> List<&2, String>:
  match ss:
    case Nil{}: Nil{}
    case +h <> t: List.append(&2, String, [sint_str(h)], sint_list(t))

def shape_to_str(ss: List<&2, O.Sint>) -> String:
  String.concat(["(", comma(sint_list(ss)), ")"])

def mask_list(ms: List<&2, List<&2, O.Sint>>) -> List<&2, String>:
  match ms:
    case Nil{}: Nil{}
    case +h <> t: List.append(&2, String, [shape_to_str(h)], mask_list(t))

def nc_of(+f: H.Flags) -> Bool:
  match f:
    case H.Flags{no_color, default_float, default_int, sum_dtype}: no_color

def fmt_colored(f: H.Flags, +s: String) -> String: Bool.pick(String, nc_of(f), H.ansistrip(s), s)

def canonicalize_ast_is(op: O.Op, is_ki: Bool) -> Bool:
  match op:
    case O.OpsSINK{}: is_ki
    case _p: False{}# ===========================================================================
def u32n(i: Nat) -> U32: U32.from_nat(i)

def enum_pos(ss: List<&2, String>, +s: String) -> (List<&2, String> & U32):
  match ss:
    case Nil{}: (List.append(&2, String, ss, [s]), 0)
    case +h <> +t: Bool.pick((List<&2, String> & U32), String.eq(h, s),
                            (ss, u32n(Nat.sub(List.length(&2, String, ss), 1n))), enum_pos(t, s))

def enum_str(ss: List<&2, String>, s: String) -> (List<&2, String> & U32): enum_pos(ss, s)

def tbl_text(+ss: List<&2, String>) -> String: String.concat([jcat2(ss), "|", Nat.show(List.length(&2, String, ss))])

def option(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{v}: U32.add(v, 1)
    case None{}: 0

type Rel is Data:
  Rel{neg: Bool, hi: U32, lo: U32}

def rel_view(+ts: H.I64, +start: H.I64) -> Rel:
  Rel{H.i64_is_neg(H.i64_sub(ts, start)), H.hi32(H.i64_sub(ts, start)), H.lo32(H.i64_sub(ts, start))}

def rel_ts.at(r: Rel) -> Maybe<&2, U32>:
  match r:
    case Rel{neg, hi, lo}: Bool.pick(Maybe<&2, U32>, Bool.or(neg, U32.is_ne(hi, 0)), None{}, Some{lo})

def rel_ts(ts: H.I64, start: H.I64) -> Maybe<&2, U32>: rel_ts.at(rel_view(ts, start))

# `sigs` is a LIST indexed by id, not a dict (device.py:86), which is why

type Ret is Data:
  RNone{}
  RStr{s: String}
  RInt{n: H.I64, f: F32}
  RTb{rows: List<&2, String>}

type Tk is Data:
  Tk{display: String, keys: List<&2, String>, ret: Ret}

type Name is Data:
  NStr{s: String}
  NTk{t: Tk}

type Ev is Data:
  EvRange{st: H.I64, en: Maybe<&2, H.I64>, name: Name, dev: String, pk: Maybe<&2, String>}
  EvPoint{ts: H.I64, nm: String, key: String, dev: String}
  EvGraph{ents: List<&2, GEnt>, sigs: List<&2, H.I64>}

type GEnt is Data:
  GEnt{dev: String, nm: String, st_id: U32, en_id: U32}

# The `(st, en, dur, e)` FOUR-TUPLE `get_profile` builds at serve.py:235. A
type DevEv is Data:
  DevEv{st: H.I64, en: H.I64, dur: F32, ev: Ev}

# `cpu_ts_diff(device_ts_diffs, device) = device_ts_diffs.get(device, Decimal(0))`
type Td is Data:
  Td{dev: String, diff: H.I64}

def td_at(tds: List<&2, Td>, +dev: String, d: H.I64) -> H.I64:
  match tds:
    case Nil{}: d
    case Td{k, v} <> +t: Bool.pick(H.I64, String.eq(k, dev), v, td_at(t, dev, d))

def cpu_ts_diff(tds: List<&2, Td>, dev: String) -> H.I64: td_at(tds, dev, H.i64_of_i32(0))

def Ev.ts(e: Ev) -> H.I64:
  match e:
    case EvRange{st, en, name, dev, pk}: st
    case EvPoint{ts, nm, key, dev}: ts
    case EvGraph{ents, sigs}: H.i64_of_i32(0)

# `e.sigs[id]` over a LIST (device.py:86 types `sigs` as `list[Decimal]`, not a
def sig_at.go(sigs: List<&2, H.I64>, +id: Nat, d: H.I64) -> H.I64:
  match sigs:
    case Nil{}: d
    case +h <> t: Bool.pick(H.I64, Nat.is_eq(id, 0n), h, sig_at.go(t, Nat.sub(id, 1n), d))

def sig_at(sigs: List<&2, H.I64>, id: U32) -> H.I64: sig_at.go(sigs, U32.to_nat(id), H.i64_of_i32(0))

type FlatEv is Data:
  FlatEv{st: H.I64, en: H.I64, ev: Ev}

def ev_en(m: Maybe<&2, H.I64>, st: H.I64) -> H.I64:
  match m:
    case Some{v}: v
    case None{}: st

# SECTION 9 -- `timeline_layout` -- serve.py:232-255.
type TlAcc is Data:
  TlAcc{bs: List<&2, U32>, scache: List<&2, String>, ni: U32, fi: U32, n: U32, start: H.I64}

def TlAcc.bs(+a: TlAcc) -> List<&2, U32>:
  match a:
    case TlAcc{bs, scache, ni, fi, n, start}: bs

def TlAcc.sc(+a: TlAcc) -> List<&2, String>:
  match a:
    case TlAcc{bs, scache, ni, fi, n, start}: scache

def TlAcc.ni(+a: TlAcc) -> U32:
  match a:
    case TlAcc{bs, scache, ni, fi, n, start}: ni

def TlAcc.fi(+a: TlAcc) -> U32:
  match a:
    case TlAcc{bs, scache, ni, fi, n, start}: fi

def TlAcc.n(+a: TlAcc) -> U32:
  match a:
    case TlAcc{bs, scache, ni, fi, n, start}: n

def TlAcc.start(+a: TlAcc) -> H.I64:
  match a:
    case TlAcc{bs, scache, ni, fi, n, start}: start

def TlAcc.of(bs: List<&2, U32>, scache: List<&2, String>, ni: U32, fi: U32, n: U32, start: H.I64) -> TlAcc:
  TlAcc{bs, scache, ni, fi, n, start}

def enum_at.at(+tbl: List<&2, String>, +idx: U32, +acc: TlAcc, name: Bool) -> TlAcc:
  Bool.pick(TlAcc, name, TlAcc.of(TlAcc.bs(acc), tbl, idx, TlAcc.fi(acc), TlAcc.n(acc), TlAcc.start(acc)),
            TlAcc.of(TlAcc.bs(acc), tbl, TlAcc.ni(acc), idx, TlAcc.n(acc), TlAcc.start(acc)))

def enum_at(t: (List<&2, String> & U32), +acc: TlAcc, name: Bool) -> TlAcc:
  (tbl, idx) = t
  enum_at.at(tbl, idx, acc, name)

def Dur.dev(d: DevEv) -> F32:
  match d:
    case DevEv{st, en, dur, ev}: dur

def St.t(d: DevEv) -> H.I64:
  match d:
    case DevEv{st, en, dur, ev}: st

def Dur.dur(d: DevEv) -> F32:
  match d:
    case DevEv{st, en, dur, ev}: dur

def Ev.of(d: DevEv) -> Ev:
  match d:
    case DevEv{st, en, dur, ev}: ev

def is_point(e: Ev) -> Bool:
  match e:
    case EvRange{st, en, name, dev, pk}: False{}
    case EvPoint{ts, nm, key, dev}: True{}
    case EvGraph{ents, sigs}: False{}

def tl_keep(dur: F32, e: Ev) -> Bool: Bool.not(Bool.or(U32.is_zero(F32.to_u32(dur)), is_point(e)))

def tl_pack5(d: DevEv, st: U32, ni: U32, fi: U32, +acc: TlAcc) -> List<&2, U32>:
  pack_u32(pack_u32(pack_u32(pack_u32(pack_u32(TlAcc.bs(acc), ni), 0), 0), st), fi)


def Tk.display(t: Tk) -> String:
  match t:
    case Tk{display, keys, ret}: display

def Tk.keys(t: Tk) -> List<&2, String>:
  match t:
    case Tk{display, keys, ret}: keys

def Tk.ret(t: Tk) -> Ret:
  match t:
    case Tk{display, keys, ret}: ret

def rate(v: F32, dur: F32) -> U32: F32.to_u32(F32.div(v, F32.mul(dur, 0.000001)))

def tl_fmt.str(s: String) -> List<&2, Kv>: [Kv.of("metadata", json_str(s))]

def tl_fmt.num(n: H.I64, f: F32, dur: F32) -> List<&2, Kv>:
  List.append(&2, Kv, [Kv.ofu("B/s", rate(f, dur))], [Kv.ofi("B", n)])

def tl_fmt.ret(r: Ret, dur: F32) -> List<&2, Kv>:
  match r:
    case RStr{s}: tl_fmt.str(s)
    case RInt{n, f}: tl_fmt.num(n, f, dur)
    case RTb{rows}: [Kv.ofu("tb", u32n(List.length(&2, String, rows)))]
    case RNone{}: Nil{}

def tl_fmt(e: Ev, dur: F32) -> List<&2, Kv>:
  match e:
    case EvRange{st, en, NTk{t}, dev, pk}: tl_fmt.ret(Tk.ret(t), dur)
    case _p: Nil{}

def tl_name(e: Ev) -> String:
  match e:
    case EvRange{st, en, NStr{s}, dev, pk}: s
    case EvRange{st, en, NTk{t}, dev, pk}: Tk.display(t)
    case EvPoint{ts, nm, key, dev}: nm
    case EvGraph{ents, sigs}: "batched"

def tl_emit(d: DevEv, st: U32, +ni: U32, +fi: U32, +acc: TlAcc) -> TlAcc:
  TlAcc.of(tl_pack5(d, st, ni, fi, acc), TlAcc.sc(acc), ni, fi, U32.add(TlAcc.n(acc), 1), TlAcc.start(acc))

def tl_emit.fmt(d: DevEv, st: U32, fj: String, +acc: TlAcc) -> TlAcc:
  tl_emit(d, st, TlAcc.ni(acc), TlAcc.fi(acc), enum_at(enum_pos(TlAcc.sc(acc), fj), acc, False{}))

def tl_emit.all(d: DevEv, st: U32, +nm: String, +fmt: List<&2, Kv>, +acc: TlAcc) -> TlAcc:
  tl_emit.fmt(d, st, json_obj(fmt), enum_at(enum_pos(TlAcc.sc(acc), nm), acc, True{}))

def rel_lo(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{v}: v
    case None{}: 0

def tl_step.put.emit(st: Maybe<&2, U32>, d: DevEv, +nm: String, +fmt: List<&2, Kv>, +acc: TlAcc) -> TlAcc:
  tl_emit.all(d, rel_lo(st), nm, fmt, acc)

def tl_step.put.at(st: Maybe<&2, U32>, +d: DevEv, +acc: TlAcc) -> TlAcc:
  tl_step.put.emit(st, d, tl_name(Ev.of(d)), tl_fmt(Ev.of(d), Dur.dur(d)), acc)

def tl_step.put(+d: DevEv, +acc: TlAcc) -> TlAcc: tl_step.put.at(rel_ts(St.t(d), TlAcc.start(acc)), d, acc)

def keep_of(+d: DevEv) -> Bool: tl_keep(Dur.dev(d), Ev.of(d))

def tl_step(keep: Bool, +d: DevEv, tail: TlAcc, +acc: TlAcc) -> TlAcc:
  Bool.pick(TlAcc, keep, tail, tl_step.put(d, acc))

def tl_go(evs: List<&2, DevEv>, +acc: TlAcc) -> TlAcc:
  match evs:
    case Nil{}: acc
    case +h <> t: tl_step(keep_of(h), h, tl_go(t, acc), acc)

def tl_header.at(bs: List<&2, U32>, +acc: TlAcc) -> TlAcc:
  TlAcc.of(bs, TlAcc.sc(acc), TlAcc.ni(acc), TlAcc.fi(acc), TlAcc.n(acc), TlAcc.start(acc))

def tl_header(+acc: TlAcc) -> TlAcc:
  tl_header.at(pack_u32(pack_u8(Nil{}, 0), TlAcc.n(acc)), acc)

def timeline_layout(evs: List<&2, DevEv>, start: H.I64) -> TlAcc:
  tl_header(tl_go(evs, TlAcc.of(Nil{}, Nil{}, 0, 0, 0, start)))

def tl_row(+acc: TlAcc, ns: H.I64) -> String:
  String.concat([hex_of(TlAcc.bs(acc)), "/ns", H.i64_text(ns), "/", Nat.show(List.length(&2, U32, TlAcc.bs(acc)))])

# SECTION 10 -- `encode_mem_free` -- serve.py:257-263.
def in_list(xs: List<&2, U32>, +v: U32) -> Bool:
  match xs:
    case Nil{}: False{}
    case +h <> t: Bool.pick(Bool, U32.is_eq(h, v), True{}, in_list(t, v))

def buf_mode(+num: U32, +ins: List<&2, U32>, +outs: List<&2, U32>) -> U32:
  Bool.pick(U32, in_list(ins, num),
            Bool.pick(U32, in_list(outs, num), 2, 1),
            Bool.pick(U32, in_list(outs, num), 1, 0))

def buf_num.go(bufs: List<&2, U32>, +key: U32, +i: U32) -> Maybe<&2, U32>:
  match bufs:
    case Nil{}: None{}
    case +h <> t: Bool.pick(Maybe<&2, U32>, U32.is_eq(h, key), Some{i}, buf_num.go(t, key, U32.add(i, 1)))

def buf_num(bufs: List<&2, U32>, key: U32) -> Maybe<&2, U32>: buf_num.go(bufs, key, 0)

type Exec is Data:
  Exec{n: U32, bufs: List<&2, U32>, ins: List<&2, U32>, outs: List<&2, U32>, nm: String}

def Exec.of(n: U32, bufs: List<&2, U32>, ins: List<&2, U32>, outs: List<&2, U32>, nm: String) -> Exec:
  Exec{n, bufs, ins, outs, nm}

def Exec.num(+u: Exec) -> U32:
  match u:
    case Exec{n, bufs, ins, outs, nm}: n

def Exec.bufs(+u: Exec) -> List<&2, U32>:
  match u:
    case Exec{n, bufs, ins, outs, nm}: bufs

def Exec.ins(+u: Exec) -> List<&2, U32>:
  match u:
    case Exec{n, bufs, ins, outs, nm}: ins

def Exec.outs(+u: Exec) -> List<&2, U32>:
  match u:
    case Exec{n, bufs, ins, outs, nm}: outs

def Exec.nm(+u: Exec) -> String:
  match u:
    case Exec{n, bufs, ins, outs, nm}: nm

def memfree_row.pack(t: (List<&2, String> & U32), run: U32, num: U32, mode: U32) -> (List<&2, U32> & List<&2, String> & Bool):
  (tbl, nid) = t
  (pack_u32(pack_u32(pack_u32(pack_u8(Nil{}, U32.and(mode, 255)), run), nid), num), tbl, True{})

def memfree_row.mk(+num: U32, +u: Exec, +sc: List<&2, String>) -> (List<&2, U32> & List<&2, String> & Bool):
  memfree_row.pack(enum_pos(sc, Exec.nm(u)), Exec.num(u), num, buf_mode(num, Exec.ins(u), Exec.outs(u)))

def memfree_row.at(m: Maybe<&2, U32>, u: Exec, sc: List<&2, String>) -> (List<&2, U32> & List<&2, String> & Bool):
  match m:
    case Some{num}: memfree_row.mk(num, u, sc)
    case None{}: (Nil{}, sc, False{})

def memfree_row(+u: Exec, +key: U32, sc: List<&2, String>) -> (List<&2, U32> & List<&2, String> & Bool):
  memfree_row.at(buf_num(Exec.bufs(u), key), u, sc)

# `b"".join(...)` over a LIST OF LISTS OF BYTES.
def concat_bytes(bs: List<&2, U32>, more: List<&2, U32>) -> List<&2, U32>:
  match bs:
    case Nil{}: more
    case +h <> t: List.append(&2, U32, [h], concat_bytes(t, more))

def memfree_go.at(t: (List<&2, U32> & List<&2, String> & Bool), more: (List<&2, U32> & List<&2, String> & Bool)) -> (List<&2, U32> & List<&2, String> & Bool):
  (bs, sc, ok) = t
  (mb, msc, mok) = more
  Bool.pick((List<&2, U32> & List<&2, String> & Bool), Bool.and(ok, mok),
            (concat_bytes(bs, mb), msc, True{}), (Nil{}, sc, False{}))

def memfree_go(execs: List<&2, Exec>, +key: U32, +sc: List<&2, String>) -> (List<&2, U32> & List<&2, String> & Bool):
  match execs:
    case Nil{}: (Nil{}, sc, True{})
    case +h <> t: memfree_go.at(memfree_row(h, key, sc), memfree_go(t, key, sc))

# `struct.pack("<BIII", 0, ts, key, len(ei_encoding))` -- a `B` then THREE `I`s.
def count(bs: List<&2, U32>, acc: U32) -> U32:
  match bs:
    case Nil{}: acc
    case _h <> t: count(t, U32.add(acc, 1))

def memfree_head(t: (List<&2, U32> & List<&2, String> & Bool), key: U32, ts: U32) -> (List<&2, U32> & List<&2, String> & Bool):
  (bs, sc, ok) = t
  (pack_u32(pack_u32(pack_u32(pack_u8(Nil{}, 0), ts), key), count(bs, 0)), sc, ok)

def encode_mem_free(execs: List<&2, Exec>, +key: U32, ts: U32, sc: List<&2, String>) -> (List<&2, U32> & List<&2, String> & Bool):
  memfree_head(memfree_go(execs, key, sc), key, ts)

def memfree_hex.at(bs: List<&2, U32>, sc: List<&2, String>, ok: Bool) -> String:
  String.concat([Bool.pick(String, ok, hex_of(bs), "NONE"), "/", tbl_text(sc)])

def memfree_hex(t: (List<&2, U32> & List<&2, String> & Bool)) -> String:
  (bs, sc, ok) = t
  memfree_hex.at(bs, sc, ok)

# SECTION 11 -- `graph_layout` -- serve.py:265-290. TWO BRANCHES on

def mem_suffix(+k: String) -> Bool: String.ends_with(k, " Memory")

def dev_mem(+k: String) -> String: Bool.pick(String, mem_suffix(k), "true", "false")

def first_of_str(ss: List<&2, String>) -> String:
  match ss:
    case Nil{}: ""
    case +h <> _t: h

def second_of(ss: List<&2, String>) -> String:
  match ss:
    case Nil{}: ""
    case _h <> t: first_of_str(t)

def dev_base.digit(+p1: String) -> Bool: Bool.and(Bool.not(Bool.pick(Bool, String.is_empty(p1), True{}, False{})), is_digits(p1))

def dev_base.at2(+parts: List<&2, String>, +p1: String) -> String:
  Bool.pick(String, dev_base.digit(p1), String.concat([first_of_str(parts), ":", p1]), first_of_str(parts))

def dev_base.at(+parts: List<&2, String>) -> String: dev_base.at2(parts, second_of(parts))

def dev_base(+k: String) -> String: dev_base.at(cl(first_of_str(sp(k))))

def special_of(+p0: String) -> U32:
  Bool.pick(U32, String.eq(p0, "GC"), 0,
    Bool.pick(U32, String.eq(p0, "USER"), 1,
      Bool.pick(U32, String.eq(p0, "TINY"), 2,
        Bool.pick(U32, String.eq(p0, "DISK"), 999, 100))))

def ds_k(+k: String) -> String: k

def ds_join(+k: String, +sp0: U32, +base: String) -> String:
  String.concat([dev_mem(k), "/", U32.show(sp0), "/", base, "/", ds_k(k)])

def device_sort_fn.at(+k: String, +sp0: U32) -> String: ds_join(ds_k(k), sp0, dev_base(ds_k(k)))


def branch_sub_neg(+x0: U32) -> H.I64: H.i64_sub(H.i64_of_i32(U32.and(x0, 65535)), H.i64_of_i32(65536))

def branch_sub_pos(+x0: U32) -> H.I64: H.i64_of_i32(U32.and(x0, 65535))

def dbl(+v: H.I64) -> H.I64: H.i64_add(v, v)

def mul4(+v: H.I64) -> H.I64: dbl(dbl(v))

def branch_hi(x0: U32) -> Bool: U32.is_ne(U32.and(x0, 32768), 0)

def branch_scale.neg(+x0: U32) -> H.I64: mul4(branch_sub_neg(x0))

def branch_scale.pos(+x0: U32) -> H.I64: mul4(branch_sub_pos(x0))

def branch_scale(+x0: U32) -> H.I64: Bool.pick(H.I64, branch_hi(x0), branch_scale.neg(x0), branch_scale.pos(x0))

def is_branch(+op_name: String) -> Bool: String.contains(String.to_lower(op_name), "branch")

def branch_off(+op_name: String, simm16: U32) -> Maybe<&2, H.I64>:
  Bool.pick(Maybe<&2, H.I64>, is_branch(op_name), Some{branch_scale(simm16)}, None{})

def parse_branch_row.at(m: Maybe<&2, H.I64>) -> String:
  match m:
    case Some{v}: H.i64_text(v)
    case None{}: "null"

def get_arch(+t: String) -> String:
  Bool.pick(String, String.starts_with(t, "gfx11"), "rdna3",
            Bool.pick(String, String.starts_with(t, "gfx12"), "rdna4", "cdna"))

def q_at.go(qs: List<&2, Kv>, +k: String, +d: String) -> String:
  match qs:
    case Nil{}: d
    case +h <> t: Bool.pick(String, String.eq(Kv.key(h), k), Kv.val(h), q_at.go(t, k, d))

def q_at(+qs: List<&2, Kv>, +k: String) -> String:
  q_at.go(qs, k, "0")

def get_int_row.at(+first: String) -> String:
  String.concat([first, "|", U32.show(P.num(parse(first)))])

def get_int_row(+qs: List<&2, Kv>, +k: String) -> String:
  get_int_row.at(q_at(qs, k))

def row_one.pair(+ss: List<&2, String>) -> Bool:
  match ss:
    case Nil{}: False{}
    case _h <> Nil{}: False{}
    case _h <> _t <> _r: True{}

def row_one.mk(+ss: List<&2, String>) -> String:
  String.concat(["[", U32.show(ord_of(first_of_str(ss))), ", ", U32.show(P.num(parse(second_of(ss)))), "]"])

def row_one.at(+ss: List<&2, String>) -> String:
  Bool.pick(String, row_one.pair(ss), row_one.mk(ss), "[999, 999]")

# SECTION 12 -- `row_tuple` -- serve.py:300-301. This is the sharpest function
