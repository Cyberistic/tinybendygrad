# `memory.py:1-63` -- `memory_plan_rewrite`: the buffer collection, the lifetime scan, the event

# table, the per-lane peaks and the arena sizes.

#

# STATE IS PARAMETERS, NOT A RECORD. A record whose only job is to hand three values to the next

# def costs a type and one accessor per field, and Bend refuses to match a computed value, so the

# accessor cannot be inlined away. The three values travel as three `+` parameters instead, and a

# record appears only where a def ANSWERS several lists at once (`Scan`, `Planned`), whose single

# consumer destructures it in its own `match`.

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

type Planned is Data:
  Planned{tc: List<&2, Bf>, bs: List<&2, U32>, evs: List<&2, Ev>, tot: U32, azs: List<&2, Asz>}

def mem_if(b: Bool) -> U32: Bool.pick(U32, b, 1, 0)

def mem_is_buf(op: O.Op) -> Bool:
  match op:
    case O.OpsBUFFER{}: True{}
    case _: False{}

def mem_is_multi(op: O.Op) -> Bool:
  match op:
    case O.OpsMSELECT{}: True{}
    case O.OpsMSTACK{}: True{}
    case _: False{}

# The worklist can GROW (`MSELECT`'s srcs join it), so the walk is bounded by the arena's budget

# rather than by the list, and the seed is the one-element list `_collect_bufs(u)`.

def mem_collect_wl(+ar: O.Arena, todo: List<&2, U32>) -> List<&2, U32>:
  match todo:
    case Nil{}: todo
    case +u <> +t:
      Bool.pick(List<&2, U32>, mem_is_multi(O.Node.op(O.Arena.node(ar, u))),
                List.append(&2, U32, O.Node.src(O.Arena.node(ar, u)), t), t)

def mem_collect_hit(+ar: O.Arena, +todo: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match todo:
    case Nil{}: acc
    case u <> t:
      Bool.pick(List<&2, U32>, mem_is_buf(O.Node.op(O.Arena.node(ar, u))),
                List.append(&2, U32, acc, [u]), acc)

def mem_collect_at(fuel: Nat, +ar: O.Arena, +todo: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match fuel:
    case 0n: acc
    case 1n+p: mem_collect_at(p, ar, mem_collect_wl(ar, todo), mem_collect_hit(ar, todo, acc))

def mem_collect_of(+ar: O.Arena, u: U32) -> List<&2, U32>:
  mem_collect_at(O.Arena.budget(ar), ar, [u], Nil{})

# `_can_plan` -- memory.py:12-16. Two tests: not held, and no device that starts unplannable.

def mem_ok_tag(unpl: List<&2, U32>, t: U32) -> Bool:
  Bool.not(List.contains(U32, U32.is_eq, unpl, t))

def mem_ok_tags(+unpl: List<&2, U32>, tags: List<&2, U32>) -> Bool:
  match tags:
    case Nil{}: True{}
    case t <> r: Bool.and(mem_ok_tag(unpl, t), mem_ok_tags(unpl, r))

def mem_ok_dev(+unpl: List<&2, U32>, dev: S.Dev) -> Bool:
  match dev:
    case S.D1{tag}: mem_ok_tag(unpl, tag)
    case S.Dn{tags}: mem_ok_tags(unpl, tags)

def mem_inner(m: Maybe<&2, Maybe<&2, S.Dev>>) -> Maybe<&2, S.Dev>:
  match m:
    case Some{d}: d
    case _: None{}

def mem_dev(+fx: F.Folded, +self: U32) -> Maybe<&2, S.Dev>:
  mem_inner(F.fold.device(F.Folded.ar(fx), F.Folded.t(fx), self))

def mem_ok_dev_of(+unpl: List<&2, U32>, m: Maybe<&2, S.Dev>) -> Bool:
  match m:
    case Some{dev}: mem_ok_dev(unpl, dev)
    case None{}: False{}

def mem_can_plan(+fx: F.Folded, +self: U32, held: List<&2, U32>, unpl: List<&2, U32>) -> Bool:
  Bool.and(Bool.not(List.contains(U32, U32.is_eq, held, self)),
           mem_ok_dev_of(unpl, mem_dev(fx, self)))

def mem_size_of(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{n}: n
    case _: 0

def mem_arg_of(a: O.Arg) -> Maybe<&2, O.ParamArg>:
  match a:
    case O.AParam{+pa}: Some{pa}
    case _: None{}

def mem_arg(+fx: F.Folded, +self: U32) -> Maybe<&2, O.ParamArg>:
  mem_arg_of(O.Node.arg(O.Arena.node(F.Folded.ar(fx), self)))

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

# `nbytes = round_up(b.max_numel() * b.dtype.itemsize, block_size)` (memory.py:42)

def mem_block_size() -> U32: 256

def mem_nbytes(+fx: F.Folded, +self: U32) -> U32:
  H.round_up_u32(mem_raw(fx, self), mem_block_size())

# `_key` -- memory.py:37: `(b.device, 1 if b in copy_bufs else 0)`.

def mem_key(dev: Maybe<&2, S.Dev>, copy: Bool) -> Lane:
  match dev:
    case Some{d}: Lane{d, mem_if(copy)}
    case _: Lane{S.D1{0}, mem_if(copy)}

def mem_is_copy(cp: List<&2, U32>, b: U32) -> Bool: List.contains(U32, U32.is_eq, cp, b)

def mem_key_of(+fx: F.Folded, +self: U32, cp: List<&2, U32>) -> Lane:
  mem_key(mem_dev(fx, self), mem_is_copy(cp, self))

def mem_eq_ln(+a: Lane, +b: Lane) -> Bool:
  match a b:
    case Lane{dev, cp} Lane{+dev2, cp2}: Bool.and(O.eq_dev(dev, dev2), U32.is_eq(cp, cp2))

# `buf_hold` -- memory.py:38: `last - first + 1` for a COPY buffer, else 0.

def mem_is_store(op: O.Op) -> Bool:
  match op:
    case O.OpsSTORE{}: True{}
    case _: False{}

def mem_some(a, -A: Kind(a), ok: Bool, x: A) -> Maybe<a, A>:
  match ok:
    case True{}: Some{x}
    case _: None{}

def Bf_b(e: Bf) -> U32:
  match e:
    case Bf{b, f, l}: b

def mem_bf_find(+bs: List<&2, Bf>, +b: U32) -> Maybe<&2, Bf>:
  match bs:
    case Nil{}: None{}
    case +e <> t:
      Maybe.bind(&2, Bf, Bf, mem_some(&2, Bf, U32.is_eq(Bf_b(e), b), e), _ => mem_bf_find(t, b))

def mem_cp_one(+cp: List<&2, U32>, +b: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, List.contains(U32, U32.is_eq, cp, b), cp, List.append(&2, U32, cp, [b]))

def mem_bs_add(b: U32, bs: List<&2, U32>) -> List<&2, U32>: mem_cp_one(bs, b)

def mem_tc_add(+i: U32, b: U32, tc: List<&2, Bf>) -> List<&2, Bf>:
  List.append(&2, Bf, tc, [Bf{b, i, i}])

def mem_cp_add(+bs: List<&2, U32>, +cp: List<&2, U32>) -> List<&2, U32>:
  match bs:
    case Nil{}: cp
    case b <> t: mem_cp_add(t, mem_cp_one(cp, b))

# `if _can_plan(b, held_bufs)` -- the filter the list comprehension applies.

def mem_kept(+fx: F.Folded, +held: List<&2, U32>, +unpl: List<&2, U32>, +bs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match bs:
    case Nil{}: acc
    case b <> t:
      mem_kept(fx, held, unpl, t,
               Bool.pick(List<&2, U32>, mem_can_plan(fx, b, held, unpl), List.append(&2, U32, acc, [b]), acc))

# `si_bufs = [b for b in _collect_bufs(si) if _can_plan(b, held_bufs)]`, one entry per `si`.

def mem_args(+ar: O.Arena, +fx: F.Folded, +held: List<&2, U32>, +unpl: List<&2, U32>, +si: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match si:
    case Nil{}: acc
    case s <> t:
      mem_args(ar, fx, held, unpl, t, List.append(&2, U32, acc, mem_kept(fx, held, unpl, mem_collect_of(ar, s), Nil{})))

# MEMORY.PY:28-33 -- the per-kernel scan. `first_appearance` is `mem_touch`'s `tc` upsert.

def mem_touch(+i: U32, +bs: List<&2, U32>, +s: Scan) -> Scan:
  match bs s:
    case Nil{} _: s
    case b <> t Scan{tc, bs0, cp}:
      mem_touch(i, t, Scan{mem_tc_add(i, b, tc), mem_bs_add(b, bs0), cp})

def mem_src0(+ar: O.Arena, +si: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, si)), U32.to_nat(0)), 0)

def mem_src0_op(+ar: O.Arena, +si: U32) -> O.Op:
  O.Node.op(O.Arena.node(ar, mem_src0(ar, si)))

def mem_scan_cp(op: O.Op, +bufs: List<&2, U32>, +s: Scan) -> Scan:
  match s:
    case Scan{tc, bs, cp}: Scan{tc, bs, Bool.pick(List<&2, U32>, mem_is_store(op), mem_cp_add(bufs, cp), cp)}

# one kernel: every `si_bufs` entry is touched at index `i` (and joins `copy_bufs` on a STORE)

def mem_kern(+si: U32, +ar: O.Arena, +fx: F.Folded, +held: List<&2, U32>, +unpl: List<&2, U32>, +i: U32, +bufs: List<&2, U32>, +s: Scan) -> Scan:
  match s:
    case Scan{tc, bs, cp}:
      mem_scan_cp(mem_src0_op(ar, si), bufs, mem_touch(i, bufs, Scan{tc, bs, cp}))

def mem_scan(+si: List<&2, U32>, +ar: O.Arena, +fx: F.Folded, +held: List<&2, U32>, +unpl: List<&2, U32>, +i: U32, +s: Scan) -> Scan:
  match si:
    case Nil{}: s
    case si1 <> t:
      mem_scan(t, ar, fx, held, unpl, U32.add(i, 1),
               mem_kern(si1, ar, fx, held, unpl, i, mem_args(ar, fx, held, unpl, O.Arena.src_from(ar, si1, 1), Nil{}), s))

# THE EVENTS -- memory.py:43-44. `events` is the opens and the closes, sorted by (i, o).

def mem_ev_cmp(same: Bool, ai: U32, ao: U32, bi: U32, bo: U32) -> Bool:
  match same:
    case True{}: U32.is_le(ao, bo)
    case _: U32.is_le(ai, bi)

def mem_ev_le(a: Ev, b: Ev) -> Bool:
  match a b:
    case Ev{+ai, ao, ab} Ev{+bi, bo, bb}: mem_ev_cmp(U32.is_eq(ai, bi), ai, ao, bi, bo)

def mem_head_bf(xs: List<&2, Bf>) -> Bf:
  Maybe.default(&2, Bf, List.head(&2, Bf, xs), Bf{0, 0, 0})

def Bf_l(e: Bf) -> U32:
  match e:
    case Bf{b, f, l}: l

# `first_appearance[b]` / `last_appearance[b]` -- `Bf.l` is the index the entry was upserted at.

def mem_first_i(+b: U32, +tc: List<&2, Bf>, acc: U32, +seen: Bool) -> U32:
  match tc:
    case Nil{}: acc
    case e <> t:
      +hit = U32.is_eq(Bf_b(mem_head_bf(tc)), b)
      mem_first_i(b, t,
                  Bool.pick(U32, Bool.and(hit, Bool.not(seen)), Bf_l(e), acc),
                  Bool.or(seen, hit))

def mem_last_i(+b: U32, +tc: List<&2, Bf>, acc: U32) -> U32:
  match tc:
    case Nil{}: acc
    case e <> t:
      mem_last_i(b, t, Bool.pick(U32, U32.is_eq(Bf_b(e), b), Bf_l(e), acc))

def mem_hold(copy: Bool, d: U32) -> U32: Bool.pick(U32, copy, U32.add(d, 1), 0)

def mem_hold2(+b: U32, +tc: List<&2, Bf>, cp: List<&2, U32>) -> U32:
  mem_hold(mem_is_copy(cp, b), U32.sub(mem_last_i(b, tc, 0), mem_first_i(b, tc, 0, False{})))

def mem_ev_open(+b: U32, +tc: List<&2, Bf>) -> Ev:
  Ev{mem_first_i(b, tc, 0, False{}), 1, b}

def mem_ev_close(+b: U32, +tc: List<&2, Bf>, cp: List<&2, U32>) -> Ev:
  Ev{U32.add(U32.add(mem_last_i(b, tc, 0), 1), mem_hold2(b, tc, cp)), 0, b}

def mem_ev_opens(+rest: List<&2, U32>, +tc: List<&2, Bf>, +acc: List<&2, Ev>) -> List<&2, Ev>:
  match rest:
    case Nil{}: acc
    case b <> t: mem_ev_opens(t, tc, List.append(&2, Ev, acc, [mem_ev_open(b, tc)]))

def mem_ev_closes(+rest: List<&2, U32>, +tc: List<&2, Bf>, +cp: List<&2, U32>, +acc: List<&2, Ev>) -> List<&2, Ev>:
  match rest:
    case Nil{}: acc
    case b <> t: mem_ev_closes(t, tc, cp, List.append(&2, Ev, acc, [mem_ev_close(b, tc, cp)]))

def mem_events(+bs: List<&2, U32>, +tc: List<&2, Bf>, cp: List<&2, U32>) -> List<&2, Ev>:
  List.sort(Ev, mem_ev_le, mem_ev_closes(bs, tc, cp, mem_ev_opens(bs, tc, Nil{})))

# `total_memory = sum(nbytes.values()) * 2` (memory.py:45)

def mem_sum_nb(+fx: F.Folded, +rest: List<&2, U32>, acc: U32) -> U32:
  match rest:
    case Nil{}: acc
    case b <> t: mem_sum_nb(fx, t, U32.add(acc, mem_nbytes(fx, b)))

def mem_total_memory(+fx: F.Folded, +bs: List<&2, U32>) -> U32:
  U32.mul(mem_sum_nb(fx, bs, 0), 2)

# `offsets[buf]` (memory.py:50-51) and `peaks[_key(buf)]` (memory.py:48-52). A miss is 0, and a

# lane's peak starts at 0: both are the identity a `defaultdict` would have created.

def mem_off_head(offs: List<&2, Off>) -> Off:
  Maybe.default(&2, Off, List.head(&2, Off, offs), Off{0, 0})

def Off_val(d: Off) -> U32:
  match d:
    case Off{b, o}: o

def Off_key(d: Off) -> U32:
  match d:
    case Off{b, o}: b

def mem_off_go(+offs: List<&2, Off>, +b: U32, acc: U32) -> U32:
  match offs:
    case Nil{}: acc
    case d <> t:
      mem_off_go(t, b, Bool.pick(U32, U32.is_eq(Off_key(d), b), Off_val(d), acc))

def Ev_b(e: Ev) -> U32:
  match e:
    case Ev{i, o, b}: b

def mem_top(+fx: F.Folded, +offs: List<&2, Off>, +e: Ev) -> U32:
  U32.add(mem_off_go(offs, Ev_b(e), 0), mem_raw(fx, Ev_b(e)))

def mem_ev_lane(+fx: F.Folded, cp: List<&2, U32>, +e: Ev) -> Lane:
  mem_key_of(fx, Ev_b(e), cp)

def mem_ev_head(evs: List<&2, Ev>) -> Ev:
  Maybe.default(&2, Ev, List.head(&2, Ev, evs), Ev{99, 9, 99})

def mem_lane_head(ls: List<&2, Lane>) -> Lane:
  Maybe.default(&2, Lane, List.head(&2, Lane, ls), Lane{S.D1{999}, 9})

def mem_lane_in(+ls: List<&2, Lane>, +ln: Lane, found: Bool) -> Bool:
  match ls:
    case Nil{}: found
    case l <> t: mem_lane_in(t, ln, Bool.or(found, mem_eq_ln(mem_lane_head(ls), ln)))

def mem_lane_add(+ls: List<&2, Lane>, +ln: Lane) -> List<&2, Lane>:
  Bool.pick(List<&2, Lane>, mem_lane_in(ls, ln, False{}), ls, List.append(&2, Lane, ls, [ln]))

def mem_lanes(+fx: F.Folded, +cp: List<&2, U32>, +evs: List<&2, Ev>, +ls: List<&2, Lane>) -> List<&2, Lane>:
  match evs:
    case Nil{}: ls
    case e <> t: mem_lanes(fx, cp, t, mem_lane_add(ls, mem_ev_lane(fx, cp, e)))

# one lane's peak: the max `mem_top` over the events that are on it

def mem_peak_go(+fx: F.Folded, +cp: List<&2, U32>, +offs: List<&2, Off>, +ln: Lane, +rest: List<&2, Ev>, +acc: U32) -> U32:
  match rest:
    case Nil{}: acc
    case e <> t:
      mem_peak_go(fx, cp, offs, ln, t,
                  Bool.pick(U32, mem_eq_ln(mem_ev_lane(fx, cp, e), ln), U32.max(acc, mem_top(fx, offs, e)), acc))

def mem_peak(+fx: F.Folded, +cp: List<&2, U32>, +offs: List<&2, Off>, +evs: List<&2, Ev>, +ln: Lane) -> Peak:
  Peak{ln, mem_peak_go(fx, cp, offs, ln, evs, 0)}

def mem_peak_list(+fx: F.Folded, +cp: List<&2, U32>, +offs: List<&2, Off>, +evs: List<&2, Ev>, +ls: List<&2, Lane>, +acc: List<&2, Peak>) -> List<&2, Peak>:
  match ls:
    case Nil{}: acc
    case l <> t:
      mem_peak_list(fx, cp, offs, evs, t, List.append(&2, Peak, acc, [mem_peak(fx, cp, offs, evs, l)]))

def mem_peaks(+fx: F.Folded, +cp: List<&2, U32>, +offs: List<&2, Off>, +evs: List<&2, Ev>) -> List<&2, Peak>:
  mem_peak_list(fx, cp, offs, evs, mem_lanes(fx, cp, evs, Nil{}), Nil{})

def Peak_asz(p: Peak) -> Asz:
  match p:
    case Peak{ln, +p0}: Asz{ln, H.round_up_u32(p0, mem_block_size())}

# `arena_sizes` (memory.py:53): ONE ARENA PER LANE, rounded up to the block size.

def mem_asz(+ps: List<&2, Peak>, +acc: List<&2, Asz>) -> List<&2, Asz>:
  match ps:
    case Nil{}: acc
    case p <> t:
      mem_asz(t, List.append(&2, Asz, acc, [Peak_asz(p)]))

def mem_arenas(+ps: List<&2, Peak>) -> List<&2, Asz>:
  mem_asz(ps, Nil{})

# (memory.py:62) is the WALL -- it needs `UOp.substitute` (ops.py:532) and `linear.replace`, so the

# plan ANSWERS the tables the rewrite would consume and stops there.

def mem_plan_of(+fx: F.Folded, +offs: List<&2, Off>, +s: Scan) -> Planned:
  match s:
    case Scan{tc, bs, cp}:
      +evs = mem_events(bs, tc, cp)
      Planned{tc, bs, evs, mem_total_memory(fx, bs), mem_arenas(mem_peaks(fx, cp, offs, evs))}

def memory_scan(+fx: F.Folded, +linear: U32) -> Scan:
  mem_scan(O.Node.src(O.Arena.node(F.Folded.ar(fx), linear)),
           F.Folded.ar(fx), fx, Nil{}, [1, 4], 0, Scan{Nil{}, Nil{}, Nil{}})

def memory_plan_rewrite(+fx: F.Folded, +linear: U32, +offs: List<&2, Off>) -> Planned:
  mem_plan_of(fx, offs, memory_scan(fx, linear))
