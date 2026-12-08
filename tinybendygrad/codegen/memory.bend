# 1. THE ALLOCATOR. `offsets` come from `TLSFAllocator` (memory.py:46,50,51), which is

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F


type Bf is Data:
  Bf{b: U32, f: U32, l: U32}

# `LaneKey = tuple[str, int]` (memory.py:18) -- the device and `1` for a copy
type Lane is Data:
  Lane{dev: S.Dev, cp: U32}

# one entry of the sorted `events` list (memory.py:43). `o` is `1` for an open
type Ev is Data:
  Ev{i: U32, o: U32, b: U32}

type Off is Data:
  Off{b: U32, o: U32}

type Peak is Data:
  Peak{ln: Lane, p: U32}

# one lane's arena size -- `arena_sizes` (memory.py:53)
type Asz is Data:
  Asz{ln: Lane, sz: U32}

type Scan is Data:
  Scan{tc: List<&2, Bf>, bs: List<&2, U32>, cp: List<&2, U32>}

def Scan.tc(s: Scan) -> List<&2, Bf>:
  match s:
    case Scan{tc, bs, cp}: tc

def Scan.bs(s: Scan) -> List<&2, U32>:
  match s:
    case Scan{tc, bs, cp}: bs

def Scan.cp(s: Scan) -> List<&2, U32>:
  match s:
    case Scan{tc, bs, cp}: cp

# `_collect_bufs` -- memory.py:7-10. BUFFER is itself, MSELECT/MSTACK recurse

def mem_collect.is_buf(op: O.Op) -> Bool:
  match op:
    case O.OpsBUFFER{}: True{}
    case _: False{}

def mem_collect.is_multi(op: O.Op) -> Bool:
  match op:
    case O.OpsMSELECT{}: True{}
    case O.OpsMSTACK{}: True{}
    case _: False{}

def mem_collect.of(b: Bool, u: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match b:
    case True{}: List.append(&2, U32, acc, [u])
    case False{}: acc

def mem_collect.push.of(multi: Bool, srcs: List<&2, U32>, t: List<&2, U32>) -> List<&2, U32>:
  match multi:
    case True{}: List.append(&2, U32, srcs, t)
    case _: t

def mem_collect.push(+ar: O.Arena, +u: U32, t: List<&2, U32>) -> List<&2, U32>:
  mem_collect.push.of(mem_collect.is_multi(O.Node.op(O.Arena.node(ar, u))), O.Node.src(O.Arena.node(ar, u)), t)

def mem_collect.wl(+ar: O.Arena, todo: List<&2, U32>) -> List<&2, U32>:
  match todo:
    case Nil{}: todo
    case u <> t: mem_collect.push(ar, u, t)

def mem_collect.hit(+ar: O.Arena, todo: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match todo:
    case Nil{}: acc
    case +u <> t: mem_collect.of(mem_collect.is_buf(O.Node.op(O.Arena.node(ar, u))), u, acc)

def mem_collect(fuel: Nat, +ar: O.Arena, +todo: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match fuel:
    case 0n: acc
    case 1n+p: mem_collect(p, ar, mem_collect.wl(ar, todo), mem_collect.hit(ar, todo, acc))

# the seed: `_collect_bufs(u)` with a one-element worklist
def mem_collect_of(fuel: Nat, ar: O.Arena, u: U32) -> List<&2, U32>:
  mem_collect(fuel, ar, [u], Nil{})

# `_can_plan` -- memory.py:12-16. Two tests: not held, and no device that starts

def mem_ok_tag(unpl: List<&2, U32>, t: U32) -> Bool:
  Bool.not(List.contains(U32, U32.is_eq, unpl, t))

def mem_ok_tags.go(+unpl: List<&2, U32>, tags: List<&2, U32>) -> Bool:
  match tags:
    case Nil{}: True{}
    case t <> r: Bool.and(mem_ok_tag(unpl, t), mem_ok_tags.go(unpl, r))

def mem_ok_tags(unpl: List<&2, U32>, tags: List<&2, U32>) -> Bool:
  mem_ok_tags.go(unpl, tags)

def mem_ok_dev.go(unpl: List<&2, U32>, m: Maybe<&2, S.Dev>) -> Bool:
  match m:
    case Some{dev}:
      match dev:
        case S.D1{tag}: mem_ok_tag(unpl, tag)
        case S.Dn{tags}: mem_ok_tags(unpl, tags)
    case _: False{}

def mem_ok_dev(unpl: List<&2, U32>, m: Maybe<&2, S.Dev>) -> Bool:
  mem_ok_dev.go(unpl, m)

def mem_inner(m: Maybe<&2, Maybe<&2, S.Dev>>) -> Maybe<&2, S.Dev>:
  match m:
    case Some{d}: d
    case _: None{}

def mem_dev(+fx: F.Folded, +self: U32) -> Maybe<&2, S.Dev>:
  mem_inner(F.fold.device(F.Folded.ar(fx), F.Folded.t(fx), self))

def mem_can_plan(+fx: F.Folded, +self: U32, held: List<&2, U32>, unpl: List<&2, U32>) -> Bool:
  Bool.and(Bool.not(List.contains(U32, U32.is_eq, held, self)),
           mem_ok_dev(unpl, mem_dev(fx, self)))

# `max_numel` is `prod(to_max_shape(shape))` and `to_max_shape` (tinygrad/uop/ops.py:1894) is

def mem_size_of(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{n}: n
    case _: 0

def mem_arg.of(a: O.Arg) -> Maybe<&2, O.ParamArg>:
  match a:
    case O.AParam{+pa}: Some{pa}
    case _: None{}

def mem_arg(+fx: F.Folded, +self: U32) -> Maybe<&2, O.ParamArg>:
  mem_arg.of(O.Node.arg(O.Arena.node(F.Folded.ar(fx), self)))

def mem_numel_of(+ar: O.Arena, self: U32, m: Maybe<&2, O.ParamArg>) -> U32:
  match m:
    case Some{+pa}: mem_size_of(O.ParamArg.size(ar, self))
    case _: 0

def mem_numel(+fx: F.Folded, +self: U32) -> U32:
  mem_numel_of(F.Folded.ar(fx), self, mem_arg(fx, self))

def mem_dt(+fx: F.Folded, +self: U32) -> S.Dt:
  Maybe.default(&2, S.Dt, F.fold.dt(F.Folded.ar(fx), F.Folded.t(fx), self), S.void())

def mem_raw(+fx: F.Folded, +self: U32) -> U32:
  U32.mul(mem_numel(fx, self), S.Dt.itemsize(mem_dt(fx, self)))

# `nbytes = {b: round_up(b.max_numel() * b.dtype.itemsize, block_size)}` (memory.py:42)
def mem_block_size() -> U32: 256

def mem_nbytes(+fx: F.Folded, +self: U32) -> U32:
  H.round_up_u32(mem_raw(fx, self), mem_block_size())

# `_key` -- memory.py:37. `return (b.device, 1 if b in copy_bufs else 0)`.

def mem_key.cp.of(copy: Bool) -> U32:
  match copy:
    case True{}: 1
    case _: 0

def mem_key.cp(copy: Bool) -> U32:
  mem_key.cp.of(copy)

def mem_key_of(dev: Maybe<&2, S.Dev>, copy: Bool) -> Lane:
  match dev:
    case Some{d}: Lane{d, mem_key.cp(copy)}
    case _: Lane{S.D1{0}, mem_key.cp(copy)}
def mem_is_copy(cp: List<&2, U32>, b: U32) -> Bool:
  List.contains(U32, U32.is_eq, cp, b)

def mem_key(+fx: F.Folded, +self: U32, cp: List<&2, U32>) -> Lane:
  mem_key_of(mem_dev(fx, self), mem_is_copy(cp, self))
def mem_eq_ln.of(same: Bool, cp: Bool) -> Bool:
  match same:
    case True{}: cp
    case _: False{}
def Lane.dev(x: Lane) -> S.Dev:
  match x:
    case Lane{dev, cp}: dev
def Lane.cp(x: Lane) -> U32:
  match x:
    case Lane{dev, cp}: cp

def mem_eq_ln(+a: Lane, +b: Lane) -> Bool:
  mem_eq_ln.of(O.eq_dev(Lane.dev(a), Lane.dev(b)), U32.is_eq(Lane.cp(a), Lane.cp(b)))

# `buf_hold` -- memory.py:38. `{b: last_appearance[b] - first_appearance[b] + 1

def mem_hold_of(copy: Bool, d: U32) -> U32:
  match copy:
    case True{}: U32.add(d, 1)
    case _: 0
def Bf.l(x: Bf) -> U32:
  match x:
    case Bf{b, f, l}: l
def Bf.f(x: Bf) -> U32:
  match x:
    case Bf{b, f, l}: f

def mem_hold(+b: Bf, copy: Bool) -> U32:
  mem_hold_of(copy, U32.sub(Bf.l(b), Bf.f(b)))
def Bf.b(x: Bf) -> U32:
  match x:
    case Bf{b, f, l}: b

# THE LIFETIME SCAN -- memory.py:28-33.
type Plan is Data:
  Plan{fx: F.Folded, held: List<&2, U32>, unpl: List<&2, U32>}

def Plan.fx(p: Plan) -> F.Folded:
  match p:
    case Plan{fx, held, unpl}: fx

def Plan.held(p: Plan) -> List<&2, U32>:
  match p:
    case Plan{fx, held, unpl}: held

def Plan.unpl(p: Plan) -> List<&2, U32>:
  match p:
    case Plan{fx, held, unpl}: unpl

def mem_is_store(op: O.Op) -> Bool:
  match op:
    case O.OpsSTORE{}: True{}
    case _: False{}

def mem_some(a, -A: Kind(a), ok: Bool, x: A) -> Maybe<a, A>:
  match ok:
    case True{}: Some{x}
    case _: None{}

def mem_bf_find.go(bs: List<&2, Bf>, +b: U32) -> Maybe<&2, Bf>:
  match bs:
    case Nil{}: None{}
    case +e <> t: Maybe.bind(&2, Bf, Bf, mem_some(&2, Bf, U32.is_eq(Bf.b(e), b), e), _ => mem_bf_find.go(t, b))

def mem_bf_find(+bs: List<&2, Bf>, b: U32) -> Maybe<&2, Bf>:
  mem_bf_find.go(bs, b)

def mem_head_of(m: Maybe<&2, U32>) -> U32:
  Maybe.default(&2, U32, m, 0)

def mem_head(+xs: List<&2, U32>) -> U32:
  mem_head_of(List.head(&2, U32, xs))

def mem_cp_one.of(seen: Bool, cp: List<&2, U32>, b: U32) -> List<&2, U32>:
  match seen:
    case True{}: cp
    case _: List.append(&2, U32, cp, [b])

def mem_cp_one(+cp: List<&2, U32>, +b: U32) -> List<&2, U32>:
  mem_cp_one.of(List.contains(U32, U32.is_eq, cp, b), cp, b)

def mem_bs_add(b: U32, bs: List<&2, U32>) -> List<&2, U32>:
  mem_cp_one(bs, b)

def mem_tc_add(+i: U32, b: U32, tc: List<&2, Bf>) -> List<&2, Bf>:
  List.append(&2, Bf, tc, [Bf{b, i, i}])


def mem_cp_add(fuel: Nat, +bs: List<&2, U32>, +cp: List<&2, U32>) -> List<&2, U32>:
  match fuel:
    case 0n: cp
    case 1n+p: mem_cp_add(p, List.tail(&2, U32, bs), mem_cp_one(cp, mem_head(bs)))

def mem_cp_add.of(cp: List<&2, U32>, +bs: List<&2, U32>) -> List<&2, U32>:
  mem_cp_add((List.length(&2, U32, bs)), bs, cp)

# `if _can_plan(b, held_bufs)` -- the filter the list comprehension applies.
def mem_kept.one(ok: Bool, b: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match ok:
    case True{}: List.append(&2, U32, acc, [b])
    case _: acc

def mem_kept(fuel: Nat, +pl: Plan, +bs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match fuel:
    case 0n: acc
    case 1n+p: mem_kept(p, pl, List.tail(&2, U32, bs),
                        mem_kept.one(mem_can_plan(Plan.fx(pl), mem_head(bs), Plan.held(pl), Plan.unpl(pl)),
                                     mem_head(bs), acc))

def mem_kept.of(+pl: Plan, +bs: List<&2, U32>) -> List<&2, U32>:
  mem_kept((List.length(&2, U32, bs)), pl, bs, Nil{})

def Plan.ar(p: Plan) -> O.Arena:
  F.Folded.ar(Plan.fx(p))

def mem_args.one(+pl: Plan, rest: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match rest:
    case Nil{}: acc
    case s <> _: List.append(&2, U32, acc, mem_kept.of(pl, mem_collect_of(O.Arena.budget(Plan.ar(pl)), Plan.ar(pl), s)))

def mem_args(fuel: Nat, +pl: Plan, +rest: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match fuel:
    case 0n: acc
    case 1n+p: mem_args(p, pl, List.tail(&2, U32, rest), mem_args.one(pl, rest, acc))

def mem_args.of(+pl: Plan, si: U32) -> List<&2, U32>:
  mem_args(O.Arena.budget(Plan.ar(pl)), pl, O.Arena.src_from(Plan.ar(pl), si, 1), Nil{})

def mem_i_next(i: U32) -> U32:
  U32.add(i, 1)

# memory.py:28-33: collect this kernel's plannable buffers, upsert their
def mem_touch.one(+i: U32, +b: U32, +s: Scan) -> Scan:
  Scan{mem_tc_add(i, b, Scan.tc(s)), mem_bs_add(b, Scan.bs(s)), Scan.cp(s)}

def mem_touch(fuel: Nat, +rest: List<&2, U32>, +s: Scan, +i: U32) -> Scan:
  match fuel:
    case 0n: s
    case 1n+p: mem_touch(p, List.tail(&2, U32, rest), mem_touch.one(i, mem_head(rest), s), i)

def mem_touch.of(fuel: Nat, rest: List<&2, U32>, i: U32, s: Scan) -> Scan:
  mem_touch(fuel, rest, s, i)

# ...and they join `copy_bufs` iff `si.src[0].op is Ops.STORE`
def mem_kern_cp3(store: Bool, bufs: List<&2, U32>, cp: List<&2, U32>) -> List<&2, U32>:
  match store:
    case True{}: mem_cp_add.of(cp, bufs)
    case _: cp

def mem_kern_cp(+ar: O.Arena, si: U32, bufs: List<&2, U32>, cp: List<&2, U32>) -> List<&2, U32>:
  mem_kern_cp3(mem_is_store(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, si)), U32.to_nat(0)), 0)))), bufs, cp)

def mem_scan_cp2(+s: Scan, cp: List<&2, U32>) -> Scan:
  Scan{Scan.tc(s), Scan.bs(s), cp}

def mem_kern_cp2(+ar: O.Arena, si: U32, bufs: List<&2, U32>, +s: Scan) -> Scan:
  mem_scan_cp2(s, mem_kern_cp(ar, si, bufs, Scan.cp(s)))

# one kernel: every `si_bufs` entry is touched at index `i`...
def mem_kern(+ar: O.Arena, +pl: Plan, +i: U32, si: U32, +bufs: List<&2, U32>, s: Scan) -> Scan:
  mem_kern_cp2(ar, si, bufs, mem_touch.of(List.length(&2, U32, bufs), bufs, i, s))

def mem_scan_done(+s: Scan) -> Scan:
  s

def mem_scan(fuel: Nat, +i: U32, +ar: O.Arena, +pl: Plan, +rest: List<&2, U32>, +s: Scan) -> Scan:
  match fuel:
    case 0n: mem_scan_done(s)
    case 1n+p: mem_scan(p, mem_i_next(i), ar, pl, List.tail(&2, U32, rest),
                        mem_kern(ar, pl, i, mem_head(rest), mem_args.of(pl, mem_head(rest)), s))

# return linear` (memory.py:34) is checked by the CALLER on the returned table, and
def mem_scan.of(+ar: O.Arena, +pl: Plan, +linear: U32) -> Scan:
  mem_scan((List.length(&2, U32, O.Node.src(O.Arena.node(ar, linear)))), 0, ar, pl,
           O.Node.src(O.Arena.node(ar, linear)), Scan{Nil{}, Nil{}, Nil{}})

# THE EVENTS -- memory.py:43-44.
def mem_ev_o_of(open: Bool) -> U32:
  match open:
    case True{}: 1
    case _: 0

def Ev.i(e: Ev) -> U32:
  match e:
    case Ev{i, o, b}: i

def Ev.o(e: Ev) -> U32:
  match e:
    case Ev{i, o, b}: o

def Ev.b(e: Ev) -> U32:
  match e:
    case Ev{i, o, b}: b

def mem_ev_cmp(same: Bool, ai: U32, ao: U32, bi: U32, bo: U32) -> Bool:
  match same:
    case True{}: U32.is_le(ao, bo)
    case _: U32.is_le(ai, bi)

def mem_ev_le(a: Ev, b: Ev) -> Bool:
  match a b:
    case Ev{+ai, ao, ab} Ev{+bi, bo, bb}: mem_ev_cmp(U32.is_eq(ai, bi), ai, ao, bi, bo)

def mem_head_bf(xs: List<&2, Bf>) -> Bf:
  Maybe.default(&2, Bf, List.head(&2, Bf, xs), Bf{0, 0, 0})

def mem_first_i.seen(seen: Bool, v: U32, acc: U32) -> U32:
  match seen:
    case True{}: acc
    case _: v

def mem_first_i.of(hit: Bool, seen: Bool, v: U32, acc: U32) -> U32:
  match hit:
    case True{}: mem_first_i.seen(seen, v, acc)
    case _: acc

def mem_first_i(fuel: Nat, +b: U32, +tc: List<&2, Bf>, acc: U32, +seen: Bool) -> U32:
  match fuel:
    case 0n: acc
    case 1n+p: mem_first_i(p, b, List.tail(&2, Bf, tc),
                           mem_first_i.of(U32.is_eq(Bf.b(mem_head_bf(tc)), b), seen, Bf.l(mem_head_bf(tc)), acc),
                           Bool.or(seen, U32.is_eq(Bf.b(mem_head_bf(tc)), b)))

def mem_first_i.of2(+b: U32, +tc: List<&2, Bf>) -> U32:
  mem_first_i(List.length(&2, Bf, tc), b, tc, 0, False{})

def mem_last_one(hit: Bool, v: U32, acc: U32) -> U32:
  match hit:
    case True{}: v
    case _: acc

def mem_last_i(fuel: Nat, +b: U32, +tc: List<&2, Bf>, acc: U32) -> U32:
  match fuel:
    case 0n: acc
    case 1n+p: mem_last_i(p, b, List.tail(&2, Bf, tc),
                          mem_last_one(U32.is_eq(Bf.b(mem_head_bf(tc)), b), Bf.l(mem_head_bf(tc)), acc))

def mem_last_i.of2(+b: U32, +tc: List<&2, Bf>) -> U32:
  mem_last_i(List.length(&2, Bf, tc), b, tc, 0)

# `buf_hold = last_appearance[b] - first_appearance[b] + 1` for a COPY buffer only
def mem_hold.of(copy: Bool, d: U32) -> U32:
  match copy:
    case True{}: U32.add(d, 1)
    case _: 0

def mem_hold2(+b: U32, +tc: List<&2, Bf>, cp: List<&2, U32>) -> U32:
  mem_hold.of(mem_is_copy(cp, b), U32.sub(mem_last_i.of2(b, tc), mem_first_i.of2(b, tc)))

# the close index: `last_appearance[b] + 1 + buf_hold.get(b, 0)`
def mem_ev_close(+b: U32, +tc: List<&2, Bf>, cp: List<&2, U32>) -> Ev:
  Ev{U32.add(U32.add(mem_last_i.of2(b, tc), 1), mem_hold2(b, tc, cp)), 0, b}

def mem_ev_open(+b: U32, +tc: List<&2, Bf>) -> Ev:
  Ev{mem_first_i.of2(b, tc), 1, b}

def mem_ev_opens(fuel: Nat, +rest: List<&2, U32>, +tc: List<&2, Bf>, acc: List<&2, Ev>) -> List<&2, Ev>:
  match fuel:
    case 0n: acc
    case 1n+p: mem_ev_opens(p, List.tail(&2, U32, rest), tc,
                            List.append(&2, Ev, acc, [mem_ev_open(mem_head(rest), tc)]))

def mem_ev_closes(fuel: Nat, +rest: List<&2, U32>, +tc: List<&2, Bf>, +cp: List<&2, U32>, acc: List<&2, Ev>) -> List<&2, Ev>:
  match fuel:
    case 0n: acc
    case 1n+p: mem_ev_closes(p, List.tail(&2, U32, rest), tc, cp,
                             List.append(&2, Ev, acc, [mem_ev_close(mem_head(rest), tc, cp)]))

def mem_ev_open2(+bs: List<&2, U32>, +tc: List<&2, Bf>) -> List<&2, Ev>:
  mem_ev_opens(List.length(&2, U32, bs), bs, tc, Nil{})

def mem_ev_close2(+bs: List<&2, U32>, +tc: List<&2, Bf>, +cp: List<&2, U32>, +opens: List<&2, Ev>) -> List<&2, Ev>:
  mem_ev_closes(List.length(&2, U32, bs), bs, tc, cp, opens)

def mem_events(+bs: List<&2, U32>, +tc: List<&2, Bf>, cp: List<&2, U32>) -> List<&2, Ev>:
  List.sort(Ev, mem_ev_le, mem_ev_close2(bs, tc, cp, mem_ev_open2(bs, tc)))

# `total_memory = sum(nbytes.values()) * 2` (memory.py:45) -- the size handed to
def mem_sum_nb(fuel: Nat, +rest: List<&2, U32>, +fx: F.Folded, acc: U32) -> U32:
  match fuel:
    case 0n: acc
    case 1n+p: mem_sum_nb(p, List.tail(&2, U32, rest), fx, U32.add(acc, mem_nbytes(fx, mem_head(rest))))

def mem_total_memory(+fx: F.Folded, +bs: List<&2, U32>) -> U32:
  U32.mul(mem_sum_nb((List.length(&2, U32, bs) : Nat), bs, fx, 0), 2)

# events with a `TLSFAllocator` per lane (memory.py:48-53), and that allocator is

def Off.b(d: Off) -> U32:
  match d:
    case Off{b, o}: b

def Off.o(d: Off) -> U32:
  match d:
    case Off{b, o}: o

def Peak.ln(x: Peak) -> Lane:
  match x:
    case Peak{ln, p}: ln

def Peak.p(x: Peak) -> U32:
  match x:
    case Peak{ln, p}: p

def Asz.sz(x: Asz) -> U32:
  match x:
    case Asz{ln, sz}: sz

# `offsets[buf]` (memory.py:50-51). A miss is 0, which is the offset such a buffer
def mem_off_head(offs: List<&2, Off>) -> Off:
  Maybe.default(&2, Off, List.head(&2, Off, offs), Off{0, 0})

def mem_off_step(hit: Bool, d: Off, acc: U32) -> U32:
  match hit:
    case True{}: Off.o(d)
    case _: acc

def mem_off.go(fuel: Nat, +b: U32, +offs: List<&2, Off>, acc: U32) -> U32:
  match fuel:
    case 0n: acc
    case 1n+p: mem_off.go(p, b, List.tail(&2, Off, offs),
                          mem_off_step(U32.is_eq(Off.b(mem_off_head(offs)), b), mem_off_head(offs), acc))

def mem_off(+offs: List<&2, Off>, b: U32) -> U32:
  mem_off.go(List.length(&2, Off, offs), b, offs, 0)

# `peaks[_key(buf)]` (memory.py:48-52). Python's `defaultdict` CREATES the key on
def mem_lane_eq(+a: Lane, +b: Lane) -> Bool:
  mem_eq_ln(a, b)

def mem_lane_head(ls: List<&2, Lane>) -> Lane:
  Maybe.default(&2, Lane, List.head(&2, Lane, ls), Lane{S.D1{999}, 9})

def mem_lane_in(fuel: Nat, +ls: List<&2, Lane>, +ln: Lane, found: Bool) -> Bool:
  match fuel:
    case 0n: found
    case 1n+p: mem_lane_in(p, List.tail(&2, Lane, ls), ln, Bool.or(found, mem_lane_eq(mem_lane_head(ls), ln)))

def mem_lane_in.of(+ls: List<&2, Lane>, +ln: Lane) -> Bool:
  mem_lane_in(List.length(&2, Lane, ls), ls, ln, False{})
def mem_lane_add.of(seen: Bool, ls: List<&2, Lane>, ln: Lane) -> List<&2, Lane>:
  match seen:
    case True{}: ls
    case _: List.append(&2, Lane, ls, [ln])

def mem_lane_add(+ln: Lane, +ls: List<&2, Lane>) -> List<&2, Lane>:
  mem_lane_add.of(mem_lane_in.of(ls, ln), ls, ln)

def mem_top(+fx: F.Folded, +offs: List<&2, Off>, +e: Ev) -> U32:
  U32.add(mem_off(offs, Ev.b(e)), mem_raw(fx, Ev.b(e)))

def mem_ev_lane(+pl: Plan, cp: List<&2, U32>, +e: Ev) -> Lane:
  mem_key(Plan.fx(pl), Ev.b(e), cp)

def mem_ev_head(evs: List<&2, Ev>) -> Ev:
  Maybe.default(&2, Ev, List.head(&2, Ev, evs), Ev{99, 9, 99})

def mem_lane_ln(fuel: Nat, +rest: List<&2, Ev>, +pl: Plan, +cp: List<&2, U32>, +ls: List<&2, Lane>) -> List<&2, Lane>:
  match fuel:
    case 0n: ls
    case 1n+p: mem_lane_ln(p, List.tail(&2, Ev, rest), pl, cp,
                          mem_lane_add(mem_ev_lane(pl, cp, mem_ev_head(rest)), ls))

def mem_lanes(+pl: Plan, cp: List<&2, U32>, +evs: List<&2, Ev>) -> List<&2, Lane>:
  mem_lane_ln(List.length(&2, Ev, evs), evs, pl, cp, Nil{})

# one lane's peak: the max `mem_top` over the events that are on it
def mem_peak_one(hit: Bool, v: U32, acc: U32) -> U32:
  match hit:
    case True{}: U32.max(acc, v)
    case _: acc

def mem_peak_go(fuel: Nat, +ln: Lane, +pl: Plan, +cp: List<&2, U32>, +offs: List<&2, Off>, +rest: List<&2, Ev>, acc: U32) -> U32:
  match fuel:
    case 0n: acc
    case 1n+p: mem_peak_go(p, ln, pl, cp, offs, List.tail(&2, Ev, rest),
                           mem_peak_one(mem_lane_eq(mem_ev_lane(pl, cp, mem_ev_head(rest)), ln),
                                        mem_top(Plan.fx(pl), offs, mem_ev_head(rest)), acc))
def mem_peak(+pl: Plan, +cp: List<&2, U32>, +offs: List<&2, Off>, +evs: List<&2, Ev>, +ln: Lane) -> Peak:
  Peak{ln, mem_peak_go(List.length(&2, Ev, evs), ln, pl, cp, offs, evs, 0)}

def mem_peak_list(fuel: Nat, +ls: List<&2, Lane>, +pl: Plan, +cp: List<&2, U32>, +offs: List<&2, Off>, +evs: List<&2, Ev>, acc: List<&2, Peak>) -> List<&2, Peak>:
  match fuel:
    case 0n: acc
    case 1n+p: mem_peak_list(p, List.tail(&2, Lane, ls), pl, cp, offs, evs,
                             List.append(&2, Peak, acc, [mem_peak(pl, cp, offs, evs, mem_lane_head(ls))]))

def mem_peaks.of(+ls: List<&2, Lane>, +pl: Plan, +cp: List<&2, U32>, +offs: List<&2, Off>, +evs: List<&2, Ev>) -> List<&2, Peak>:
  mem_peak_list(List.length(&2, Lane, ls), ls, pl, cp, offs, evs, Nil{})

def mem_peaks(+pl: Plan, +cp: List<&2, U32>, +offs: List<&2, Off>, +evs: List<&2, Ev>) -> List<&2, Peak>:
  mem_peaks.of(mem_lanes(pl, cp, evs), pl, cp, offs, evs)

# `arena_sizes` (memory.py:53) and `arenas` (memory.py:56): ONE ARENA PER LANE, so

def mem_ps_head(ps: List<&2, Peak>) -> Peak:
  Maybe.default(&2, Peak, List.head(&2, Peak, ps), Peak{Lane{S.D1{0}, 0}, 0})

def mem_ps_tail(ps: List<&2, Peak>) -> List<&2, Peak>:
  List.tail(&2, Peak, ps)

def mem_asz_one(+p: Peak, acc: List<&2, Asz>) -> List<&2, Asz>:
  List.append(&2, Asz, acc, [Asz{Peak.ln(p), H.round_up_u32(Peak.p(p), mem_block_size())}])

def mem_asz(fuel: Nat, +ps: List<&2, Peak>, acc: List<&2, Asz>) -> List<&2, Asz>:
  match fuel:
    case 0n: acc
    case 1n+p: mem_asz(p, mem_ps_tail(ps), mem_asz_one(mem_ps_head(ps), acc))

def mem_arenas(+ps: List<&2, Peak>) -> List<&2, Asz>:
  mem_asz((List.length(&2, Peak, ps) : Nat), ps, Nil{})

# (memory.py:62) is the WALL -- it needs `UOp.substitute` (ops.py:532) and

type Planned is Data:
  Planned{tc: List<&2, Bf>, bs: List<&2, U32>, evs: List<&2, Ev>, tot: U32, azs: List<&2, Asz>}

def memory_plan_rewrite(+pl: Plan, +linear: U32, +offs: List<&2, Off>) -> Planned:
  +s = mem_scan.of(Plan.ar(pl), pl, linear)
  +evs = mem_events(Scan.bs(s), Scan.tc(s), Scan.cp(s))
  Planned{Scan.tc(s), Scan.bs(s), evs, mem_total_memory(Plan.fx(pl), Scan.bs(s)),
          mem_arenas(mem_peaks(pl, Scan.cp(s), offs, evs))}


type Walk is Data:
  Walk{fx: F.Folded, a: U32, msel: U32, mstack: U32, st: U32, k: U32, md: U32, mc: U32}

def Walk.fx(w: Walk) -> F.Folded:
  match w:
    case Walk{fx, a, msel, mstack, st, k, md, mc}: fx

def Walk.a(w: Walk) -> U32:
  match w:
    case Walk{fx, a, msel, mstack, st, k, md, mc}: a

def Walk.msel(w: Walk) -> U32:
  match w:
    case Walk{fx, a, msel, mstack, st, k, md, mc}: msel

def Walk.mstack(w: Walk) -> U32:
  match w:
    case Walk{fx, a, msel, mstack, st, k, md, mc}: mstack

def Walk.st(w: Walk) -> U32:
  match w:
    case Walk{fx, a, msel, mstack, st, k, md, mc}: st

def Walk.md(w: Walk) -> U32:
  match w:
    case Walk{fx, a, msel, mstack, st, k, md, mc}: md

def Walk.mc(w: Walk) -> U32:
  match w:
    case Walk{fx, a, msel, mstack, st, k, md, mc}: mc

def Walk.k(w: Walk) -> U32:
  match w:
    case Walk{fx, a, msel, mstack, st, k, md, mc}: k

def mem_buf(+slot: U32, dev: S.Dev) -> O.ParamArg:
  O.ParamArg{slot, S.int32(), None{}, None{}, S.AGlobal{}, Some{dev},
             False{}, None{}, Some{slot}, False{}, None{}, None{}}

def cpu() -> S.Dev: S.D1{0}
def disk() -> S.Dev: S.D1{1}
def mdev() -> S.Dev: S.Dn{[2, 3]}
def mdev_cl() -> S.Dev: S.Dn{[2, 4]}
def unpl() -> List<&2, U32>: [1, 4]

def walk_of() -> Walk:
  +n1 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +n2 = O.UOp.new.param(O.Found.ar(n1), O.OpsBUFFER{}, Some{16}, O.AParam{mem_buf(0, cpu())}, O.TNone{})
  +n3 = O.UOp.new(O.Found.ar(n2), O.OpsMSELECT{}, [O.Found.i(n2)], O.ATuple{[0]}, O.TNone{})
  +n4 = O.UOp.new(O.Found.ar(n3), O.OpsMSTACK{}, [O.Found.i(n3), O.Found.i(n3)], O.ANone{}, O.TNone{})
  +n5 = O.UOp.new(O.Found.ar(n4), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +n6 = O.UOp.new(O.Found.ar(n5), O.OpsSTORE{}, [O.Found.i(n2), O.Found.i(n5)], O.ANone{}, O.TNone{})
  +n7 = O.UOp.new.param(O.Found.ar(n6), O.OpsBUFFER{}, Some{32}, O.AParam{mem_buf(9, mdev())}, O.TNone{})
  +n8 = O.UOp.new.param(O.Found.ar(n7), O.OpsBUFFER{}, Some{32}, O.AParam{mem_buf(8, mdev_cl())}, O.TNone{})
  Walk{F.folded(O.Found.ar(n8)), O.Found.i(n2), O.Found.i(n3), O.Found.i(n4), O.Found.i(n6),
       O.Found.i(n5), O.Found.i(n7), O.Found.i(n8)}

type Proj is Data:
  Proj{fx: F.Folded, lin: U32, a2: U32, b2: U32, c2: U32, d2: U32, e2: U32, f2: U32, dk: U32}

def Proj.fx(p: Proj) -> F.Folded:
  match p:
    case Proj{fx, lin, a2, b2, c2, d2, e2, f2, dk}: fx

def Proj.lin(p: Proj) -> U32:
  match p:
    case Proj{fx, lin, a2, b2, c2, d2, e2, f2, dk}: lin

def mem_sel(k: U32, xs: List<&2, U32>) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, xs, U32.to_nat(k)), 0)

def Proj.at(+p: Proj, k: U32) -> U32:
  match p:
    case Proj{fx, lin, a2, b2, c2, d2, e2, f2, dk}:
      mem_sel(k, [a2, b2, c2, d2, e2, f2, dk])

def mem_offs() -> List<&2, Off>:
  [Off{3, 0}, Off{4, 8192}, Off{5, 0}, Off{6, 1024}, Off{7, 1024}]

def plan_plan(fx: F.Folded) -> Plan:
  Plan{fx, Nil{}, unpl()}

def proj_of() -> Proj:
  +n1 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +n2 = O.UOp.new.param(O.Found.ar(n1), O.OpsBUFFER{}, Some{1024}, O.AParam{mem_buf(0, cpu())}, O.TNone{})
  +n3 = O.UOp.new.param(O.Found.ar(n2), O.OpsBUFFER{}, Some{2048}, O.AParam{mem_buf(1, cpu())}, O.TNone{})
  +n4 = O.UOp.new.param(O.Found.ar(n3), O.OpsBUFFER{}, Some{512}, O.AParam{mem_buf(2, cpu())}, O.TNone{})
  +n5 = O.UOp.new.param(O.Found.ar(n4), O.OpsBUFFER{}, Some{256}, O.AParam{mem_buf(3, cpu())}, O.TNone{})
  +n6 = O.UOp.new.param(O.Found.ar(n5), O.OpsBUFFER{}, Some{128}, O.AParam{mem_buf(4, cpu())}, O.TNone{})
  +n7 = O.UOp.new.param(O.Found.ar(n6), O.OpsBUFFER{}, Some{64}, O.AParam{mem_buf(5, cpu())}, O.TNone{})
  +n8 = O.UOp.new.param(O.Found.ar(n7), O.OpsBUFFER{}, Some{4096}, O.AParam{mem_buf(6, disk())}, O.TNone{})
  +n9 = O.UOp.new(O.Found.ar(n8), O.OpsSTORE{}, [O.Found.i(n2), O.Found.i(n3)], O.ANone{}, O.TNone{})
  +n10 = O.UOp.new(O.Found.ar(n9), O.OpsSINK{}, [O.Found.i(n9), O.Found.i(n3)], O.ANone{}, O.TNone{})
  +n11 = O.UOp.new(O.Found.ar(n10), O.OpsSTORE{}, [O.Found.i(n2), O.Found.i(n4)], O.ANone{}, O.TNone{})
  +n12 = O.UOp.new(O.Found.ar(n11), O.OpsSINK{}, [O.Found.i(n11), O.Found.i(n4)], O.ANone{}, O.TNone{})
  +n13 = O.UOp.new(O.Found.ar(n12), O.OpsADD{}, [O.Found.i(n5), O.Found.i(n6)], O.ANone{}, O.TNone{})
  +n14 = O.UOp.new(O.Found.ar(n13), O.OpsSINK{}, [O.Found.i(n13), O.Found.i(n5), O.Found.i(n6)], O.ANone{}, O.TNone{})
  +n15 = O.UOp.new(O.Found.ar(n14), O.OpsMUL{}, [O.Found.i(n5), O.Found.i(n7)], O.ANone{}, O.TNone{})
  +n16 = O.UOp.new(O.Found.ar(n15), O.OpsSINK{}, [O.Found.i(n15), O.Found.i(n5), O.Found.i(n7)], O.ANone{}, O.TNone{})
  +n17 = O.UOp.new(O.Found.ar(n16), O.OpsLINEAR{},
                  [O.Found.i(n10), O.Found.i(n12), O.Found.i(n14), O.Found.i(n16)], O.ANone{}, O.TNone{})
  Proj{F.folded(O.Found.ar(n17)), O.Found.i(n17), O.Found.i(n2), O.Found.i(n3), O.Found.i(n4),
       O.Found.i(n5), O.Found.i(n6), O.Found.i(n7), O.Found.i(n8)}


def mem_len(+xs: List<&2, U32>) -> U32:
  U32.from_nat(List.length(&2, U32, xs))

def mem_len2(+xs: List<&2, Asz>) -> U32:
  U32.from_nat(List.length(&2, Asz, xs))

def mem_len3(+xs: List<&2, Bf>) -> U32:
  U32.from_nat(List.length(&2, Bf, xs))

def mem_nb_f(+b: U32, tc: List<&2, Bf>) -> U32:
  mem_first_i.of2(b, tc)

def mem_nb_l(+b: U32, +tc: List<&2, Bf>) -> U32:
  mem_last_i.of2(b, tc)

def mem_nev(+xs: List<&2, Ev>) -> U32:
  U32.from_nat(List.length(&2, Ev, xs))

def mem_npk(+xs: List<&2, Peak>) -> U32:
  U32.from_nat(List.length(&2, Peak, xs))

def mem_naz(+xs: List<&2, Asz>) -> U32:
  U32.from_nat(List.length(&2, Asz, xs))

def mem_col_of(+w: Walk, u: U32) -> List<&2, U32>:
  mem_collect_of(O.Arena.budget(F.Folded.ar(Walk.fx(w))), F.Folded.ar(Walk.fx(w)), u)

def mem_col(+w: Walk, u: U32) -> U32:
  mem_len(mem_col_of(w, u))

def mem_if(b: Bool) -> U32:
  match b:
    case True{}: 1
    case _: 0

def mem_eq(a: U32, b: U32) -> U32:
  mem_if(U32.is_eq(a, b))

def mem_all.of(h: U32, n: U32, want: U32) -> U32:
  mem_if(Bool.and(U32.is_eq(h, want), U32.is_eq(n, 1)))

def mem_all(+xs: List<&2, U32>, want: U32) -> U32:
  mem_all.of(mem_head(xs), mem_len(xs), want)

def mem_ev_at(evs: List<&2, Ev>, n: U32) -> Ev:
  Maybe.default(&2, Ev, List.get(&2, Ev, evs, U32.to_nat(n)), Ev{999, 999, 999})

def mem_asz_at(azs: List<&2, Asz>, n: U32) -> Asz:
  Maybe.default(&2, Asz, List.get(&2, Asz, azs, U32.to_nat(n)), Asz{Lane{S.D1{999}, 9}, 999})

def mem_pk_at(+ps: List<&2, Peak>, n: U32) -> Peak:
  Maybe.default(&2, Peak, List.get(&2, Peak, ps, U32.to_nat(n)), Peak{Lane{S.D1{999}, 9}, 999})

def mem_plan(+p: Proj) -> Planned:
  memory_plan_rewrite(plan_plan(Proj.fx(p)), Proj.lin(p), mem_offs())

def mem_scan_of(+p: Proj) -> Scan:
  mem_scan.of(F.Folded.ar(Proj.fx(p)), plan_plan(Proj.fx(p)), Proj.lin(p))

def mem_scan_bs(+p: Proj) -> List<&2, U32>:
  Scan.bs(mem_scan_of(p))

def mem_scan_tc(+p: Proj) -> List<&2, Bf>:
  Scan.tc(mem_scan_of(p))

def Planned.bs(r: Planned) -> List<&2, U32>:
  match r:
    case Planned{tc, bs, evs, tot, azs}: bs

def Planned.evs(r: Planned) -> List<&2, Ev>:
  match r:
    case Planned{tc, bs, evs, tot, azs}: evs

def Planned.tot(r: Planned) -> U32:
  match r:
    case Planned{tc, bs, evs, tot, azs}: tot

def Planned.azs(r: Planned) -> List<&2, Asz>:
  match r:
    case Planned{tc, bs, evs, tot, azs}: azs

def Planned.tc(r: Planned) -> List<&2, Bf>:
  match r:
    case Planned{tc, bs, evs, tot, azs}: tc

# `DEBUG >= 1` -- memory.py:59-60. This is the ONE site of the seven at level 1 and

def mem_azs_head(xs: List<&2, Asz>) -> Asz:
  Maybe.default(&2, Asz, List.head(&2, Asz, xs), Asz{Lane{S.D1{999}, 9}, 999})

def mem_sum_a(fuel: Nat, +xs: List<&2, Asz>, acc: U32) -> U32:
  match fuel:
    case 0n: acc
    case 1n+p: mem_sum_a(p, List.tail(&2, Asz, xs), U32.add(acc, Asz.sz(mem_azs_head(xs))))

def mem_sum_arena(+xs: List<&2, Asz>) -> U32:
  mem_sum_a(U32.to_nat(mem_len2(xs)), xs, 0)

def mem_mb.hundredths.of(up: Bool, q: U32) -> U32:
  match up:
    case True{}: U32.add(q, 1)
    case _: q

def mem_mb.hundredths(+n: U32) -> U32:
  mem_mb.hundredths.of(U32.is_gt(U32.mod(n, 10000), 5000), U32.div(n, 10000))

def mem_mb.pad2.of(lt: Bool, w: U32) -> String:
  match lt:
    case True{}: String.concat(["0", U32.show(w)])
    case _: U32.show(w)

def mem_mb.pad2(+w: U32) -> String:
  mem_mb.pad2.of(U32.is_lt(w, 10), w)

def mem_mb.of(+h: U32) -> String:
  String.concat([U32.show(U32.div(h, 100)), ".", mem_mb.pad2(U32.mod(h, 100))])

def mem_mb(n: U32) -> String:
  mem_mb.of(mem_mb.hundredths(n))

def mem_dbg_text.of(omem: U32, nmem: U32, nfa: U32, nar: U32) -> String:
  String.concat(["memory reduced from ", mem_mb(omem), " MB -> ", mem_mb(nmem),
                 " MB, ", U32.show(nfa), " -> ", U32.show(nar), " bufs"])

def mem_dbg_same(omem: U32, nmem: U32) -> Bool:
  U32.is_eq(omem, nmem)

def mem_dbg_text.keep(same: Bool, t: String) -> String:
  match same:
    case True{}: ""
    case _: t

#     memory.py:31-32 is `if b not in first_appearance: first_appearance[b] = i` and
def mem_omem(+p: Planned) -> U32:
  U32.div(Planned.tot(p), 2)

def mem_nmem(+p: Planned) -> U32:
  mem_sum_arena(Planned.azs(p))

def mem_dbg_line(+omem: U32, +nmem: U32, +nfa: U32, +nar: U32) -> String:
  mem_dbg_text.keep(mem_dbg_same(omem, nmem), mem_dbg_text.of(omem, nmem, nfa, nar))

def mem_dbg_text(+p: Planned) -> String:
  mem_dbg_line(mem_omem(p), mem_nmem(p), mem_len(Planned.bs(p)), mem_len2(Planned.azs(p)))

def mem_dbg_text.gate(open: Bool, t: String) -> String:
  match open:
    case True{}: t
    case _: ""

def mem_dbg(dbg: U32, +p: Planned) -> String:
  mem_dbg_text.gate(H.debug_ge(dbg, 1), mem_dbg_text(p))

def mem_absent2(found: Bool) -> U32:
  match found:
    case True{}: 0
    case _: 1

def mem_absent.of(b: U32, bs: List<&2, U32>) -> U32:
  mem_absent2(List.contains(U32, U32.is_eq, bs, b))

def mem_absent(bs: List<&2, U32>, b: U32) -> U32:
  mem_absent.of(b, bs)

def empty_of() -> Proj:
  +n1 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +n2 = O.UOp.new.param(O.Found.ar(n1), O.OpsBUFFER{}, Some{4096}, O.AParam{mem_buf(0, disk())}, O.TNone{})
  +n3 = O.UOp.new(O.Found.ar(n2), O.OpsNATIVE{}, Nil{}, O.ANative{O.NativeInfo{"x", False{}}}, O.TNone{})
  +n4 = O.UOp.new(O.Found.ar(n3), O.OpsSINK{}, [O.Found.i(n3)], O.ANone{}, O.TNone{})
  +n5 = O.UOp.new(O.Found.ar(n4), O.OpsLINEAR{}, [O.Found.i(n4)], O.ANone{}, O.TNone{})
  Proj{F.folded(O.Found.ar(n5)), O.Found.i(n5), O.Found.i(n2), O.Found.i(n2), O.Found.i(n2),
       O.Found.i(n2), O.Found.i(n2), O.Found.i(n2), O.Found.i(n2)}

def unaligned_of() -> Proj:
  +n1 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +n2 = O.UOp.new.param(O.Found.ar(n1), O.OpsBUFFER{}, Some{100}, O.AParam{mem_buf(0, cpu())}, O.TNone{})
  +n3 = O.UOp.new(O.Found.ar(n2), O.OpsADD{}, [O.Found.i(n2), O.Found.i(n2)], O.ANone{}, O.TNone{})
  +n4 = O.UOp.new(O.Found.ar(n3), O.OpsSINK{}, [O.Found.i(n3), O.Found.i(n2)], O.ANone{}, O.TNone{})
  +n5 = O.UOp.new(O.Found.ar(n4), O.OpsLINEAR{}, [O.Found.i(n4)], O.ANone{}, O.TNone{})
  Proj{F.folded(O.Found.ar(n5)), O.Found.i(n5), O.Found.i(n2), O.Found.i(n2), O.Found.i(n2),
       O.Found.i(n2), O.Found.i(n2), O.Found.i(n2), O.Found.i(n2)}
