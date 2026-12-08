

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F

# three derived numbers, which is all `allreduce.py:36-38` computes before it starts

type Cfg is Data:
  Cfg{ring: U32, all2all: U32, thr: U32, hdev: U32, cast: Bool}

# `Sel` is `allreduce.py:13-15`'s three locals. They are kept SEPARATE rather than
type Sel is Data:
  Sel{concrete: Bool, a2: Bool, ring: Bool}

type Ch is Data:
  Ch{factor: U32, base: U32, left: U32}

type Chk is Data:
  Chk{s: U32, e: U32}

def Cfg.ring(x: Cfg) -> U32:
  match x:
    case Cfg{ring, all2all, thr, hdev, cast}: ring

def Cfg.all2all(x: Cfg) -> U32:
  match x:
    case Cfg{ring, all2all, thr, hdev, cast}: all2all

def Cfg.thr(x: Cfg) -> U32:
  match x:
    case Cfg{ring, all2all, thr, hdev, cast}: thr

def Cfg.cast(x: Cfg) -> Bool:
  match x:
    case Cfg{ring, all2all, thr, hdev, cast}: cast

def Sel.concrete(s: Sel) -> Bool:
  match s:
    case Sel{concrete, a2, ring}: concrete

def Sel.a2(s: Sel) -> Bool:
  match s:
    case Sel{concrete, a2, ring}: a2

def Sel.ring(s: Sel) -> Bool:
  match s:
    case Sel{concrete, a2, ring}: ring

def Ch.base(c: Ch) -> U32:
  match c:
    case Ch{factor, base, left}: base

def Ch.left(c: Ch) -> U32:
  match c:
    case Ch{factor, base, left}: left

def Chk.s(x: Chk) -> U32:
  match x:
    case Chk{s, e}: s

def Chk.e(x: Chk) -> U32:
  match x:
    case Chk{s, e}: e

# 2 is ALL2ALL -- and the ORDER IS PYTHON'S: `allreduce.py:16` prints

def red_mode.ring(ring: Bool) -> U32:
  match ring:
    case True{}: 1
    case _: 0

def red_mode.of(a2: Bool, ring: Bool) -> U32:
  match a2:
    case True{}: 2
    case False{}: red_mode.ring(ring)

def red_mode(+s: Sel) -> U32:
  red_mode.of(Sel.a2(s), Sel.ring(s))

# `concrete = all_int(shape)` -- allreduce.py:13. Every dim of `buf.shape` must be a

def red_is_int(s: O.Sint) -> Bool:
  O.SInt.is_int(s)

def red_all_int.go(sh: List<&2, O.Sint>) -> Bool:
  match sh:
    case Nil{}: True{}
    case s <> t: Bool.and(red_is_int(s), red_all_int.go(t))

def red_all_int(+sh: List<&2, O.Sint>) -> Bool:
  red_all_int.go(sh)

# `numel = prod(buf.shape)` -- allreduce.py:8. `mixin/movement.py:55`'s `max_numel`
def red_i64(i: H.I64) -> U32:
  H.lo32(i)

def red_dim.of(s: O.Sint) -> U32:
  match s:
    case O.SI{i}: red_i64(i)
    case _: O.SInt.u(s)

def red_dim(+s: O.Sint) -> U32:
  red_dim.of(s)


def red_numel.go(+sh: List<&2, O.Sint>, acc: U32) -> U32:
  match sh:
    case Nil{}: acc
    case s <> t: red_numel.go(t, U32.mul(acc, red_dim(s)))

def red_numel(+sh: List<&2, O.Sint>) -> U32:
  red_numel.go(sh, 1)

# THE SELECTION -- allreduce.py:13-15, verbatim with the flags as parameters.

def red_ge2(v: U32) -> Bool:
  U32.is_ge(v, 2)

def red_ge1(v: U32) -> Bool:
  U32.is_ge(v, 1)

def red_worth.of(many: Bool, big: Bool) -> Bool:
  Bool.and(many, big)

def red_worth(ndev: U32, numel: U32, thr: U32) -> Bool:
  red_worth.of(U32.is_gt(ndev, 2), U32.is_gt(numel, thr))
def red_and(a: Bool, b: Bool) -> Bool:
  Bool.and(a, b)

def red_a2(concrete: Bool, +ndev: U32, +numel: U32, +cfg: Cfg) -> Bool:
  red_and(concrete, Bool.or(red_ge2(Cfg.all2all(cfg)),
                            Bool.and(red_worth(ndev, numel, Cfg.thr(cfg)), red_ge1(Cfg.all2all(cfg)))))
def red_ring3(concrete: Bool, a2: Bool, ok: Bool) -> Bool:
  Bool.and(Bool.and(concrete, Bool.not(a2)), ok)

def red_ring(concrete: Bool, a2: Bool, +ndev: U32, +numel: U32, +cfg: Cfg) -> Bool:
  red_ring3(concrete, a2, Bool.or(red_ge2(Cfg.ring(cfg)),
                                  Bool.and(red_worth(ndev, numel, Cfg.thr(cfg)), red_ge1(Cfg.ring(cfg)))))
def red_sel.put(+concrete: Bool, +a2: Bool, +ndev: U32, +numel: U32, +cfg: Cfg) -> Sel:
  Sel{concrete, a2, red_ring(concrete, a2, ndev, numel, cfg)}

def red_sel.of(+concrete: Bool, +numel: U32, +ndev: U32, +cfg: Cfg) -> Sel:
  red_sel.put(concrete, red_a2(concrete, ndev, numel, cfg), ndev, numel, cfg)

def red_sel(+sh: List<&2, O.Sint>, +ndev: U32, +cfg: Cfg) -> Sel:
  red_sel.of(red_all_int(sh), red_numel(sh), ndev, cfg)

# THE CHUNKING -- allreduce.py:36-38.

def red_divides(numel: U32, +f: U32) -> Bool:
  Bool.and(Bool.not(U32.is_zero(f)), U32.is_zero(U32.mod(numel, f)))

def red_head_of(m: Maybe<&2, U32>) -> U32:
  Maybe.default(&2, U32, m, 0)

def red_head(+xs: List<&2, U32>) -> U32:
  red_head_of(List.head(&2, U32, xs))

def red_factor.take(found: Bool, ok: Bool) -> Bool:
  Bool.and(Bool.not(found), ok)
def red_factor.pick.of(take: Bool, acc: U32, x: U32) -> U32:
  match take:
    case True{}: x
    case _: acc

def red_factor.pick(found: Bool, ok: Bool, acc: U32, x: U32) -> U32:
  red_factor.pick.of(red_factor.take(found, ok), acc, x)

def red_factor(fuel: Nat, +numel: U32, +found: Bool, acc: U32, +fs: List<&2, U32>) -> U32:
  match fuel:
    case 0n: acc
    case 1n+p: red_factor(p, numel,
                         Bool.or(found, red_divides(numel, red_head(fs))),
                         red_factor.pick(found, red_divides(numel, red_head(fs)), acc, red_head(fs)),
                         List.tail(&2, U32, fs))

def red_factor_factors() -> List<&2, U32>:
  [32, 16, 8, 4, 2]

def red_factor_of(+numel: U32) -> U32:
  red_factor(6n, numel, False{}, 1, red_factor_factors())

# `divmod(numel // factor, ndev)`
def red_chunk.of(+per: U32, +ndev: U32, factor: U32) -> Ch:
  Ch{factor, U32.div(per, ndev), U32.mod(per, ndev)}

def red_chunk(+numel: U32, +ndev: U32) -> Ch:
  red_chunk.of(U32.div(numel, red_factor_of(numel)), ndev, red_factor_of(numel))

# one chunk's size: `(base + 1) * factor` for the first `left`, `base * factor` after
def red_bump.of(early: Bool) -> U32:
  match early:
    case True{}: 1
    case _: 0

def red_bump(+k: U32, +left: U32) -> U32:
  red_bump.of(U32.is_lt(k, left))

def red_size(+k: U32, +factor: U32, +base: U32, +left: U32) -> U32:
  U32.mul(factor, U32.add(base, red_bump(k, left)))

def red_sizes(fuel: Nat, +k: U32, +factor: U32, +base: U32, +left: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match fuel:
    case 0n: acc
    case 1n+p: red_sizes(p, U32.add(k, 1), factor, base, left, List.append(&2, U32, acc, [red_size(k, factor, base, left)]))

def red_chunk_sizes(+numel: U32, +ndev: U32) -> List<&2, U32>:
  red_sizes(U32.to_nat(ndev), 0, red_factor_of(numel), Ch.base(red_chunk(numel, ndev)), Ch.left(red_chunk(numel, ndev)), Nil{})

def red_bounds(fuel: Nat, +ws: List<&2, U32>, +st: U32, acc: List<&2, Chk>) -> List<&2, Chk>:
  match fuel:
    case 0n: acc
    case 1n+p: red_bounds(p, List.tail(&2, U32, ws), U32.add(st, red_head(ws)),
                          List.append(&2, Chk, acc, [Chk{st, U32.add(st, red_head(ws))}]))

def red_bounds_of(+numel: U32, +ndev: U32) -> List<&2, Chk>:
  red_bounds(U32.to_nat(ndev), red_chunk_sizes(numel, ndev), 0, Nil{})

# THE NODE-LOCAL BRANCH -- allreduce.py:22-28. It fires before the naive/ring choice

def red_hdev_fires.of(on: Bool, divides: Bool) -> Bool:
  Bool.and(on, divides)

def red_hdev_fires(+ndev: U32, +hdev: U32) -> Bool:
  red_hdev_fires.of(U32.is_gt(hdev, 0), U32.is_eq(U32.mod(ndev, hdev), 0))

def red_boxes(+ndev: U32, +hdev: U32) -> U32:
  U32.div(ndev, hdev)

# `cs = [(numel*k // hdev, numel*(k+1) // hdev) for k in range(hdev)]`
def red_cs.k(+k: U32, +numel: U32, +hdev: U32) -> Chk:
  Chk{U32.div(U32.mul(numel, k), hdev), U32.div(U32.mul(numel, U32.add(k, 1)), hdev)}

def red_cs(fuel: Nat, +k: U32, +numel: U32, +hdev: U32, acc: List<&2, Chk>) -> List<&2, Chk>:
  match fuel:
    case 0n: acc
    case 1n+p: red_cs(p, U32.add(k, 1), numel, hdev, List.append(&2, Chk, acc, [red_cs.k(k, numel, hdev)]))

def red_cs_of(+numel: U32, +hdev: U32) -> List<&2, Chk>:
  red_cs(U32.to_nat(hdev), 0, numel, hdev, Nil{})

# ran `allreduce.py:13-15` and `:36-38` verbatim and printed them, and the table at

def red_sh(n: U32) -> O.Sint: O.SI{H.i64_of_i32(n)}
def red_sym() -> O.Sint: O.SU{0}

def red_sh1(n: U32) -> List<&2, O.Sint>: [red_sh(n)]
def red_sh2(a: U32, b: U32) -> List<&2, O.Sint>: [red_sh(a), red_sh(b)]
def red_shsym(a: U32) -> List<&2, O.Sint>: [red_sh(a), red_sym()]

# the three flag settings the rows use, all with the default 256k threshold
def red_c_on() -> Cfg: Cfg{1, 0, 256000, 0, True{}}
def red_c_off() -> Cfg: Cfg{0, 0, 256000, 0, True{}}
def red_c_a2() -> Cfg: Cfg{0, 1, 256000, 0, True{}}
def red_c_a2f() -> Cfg: Cfg{0, 2, 256000, 0, True{}}
def red_c_r2() -> Cfg: Cfg{2, 0, 256000, 0, True{}}
def red_c_both() -> Cfg: Cfg{2, 2, 256000, 0, True{}}

def red_if(b: Bool) -> U32:
  match b:
    case True{}: 1
    case _: 0

def red_eq(a: U32, b: U32) -> U32:
  red_if(U32.is_eq(a, b))

def red_at(xs: List<&2, Chk>, n: U32) -> Chk:
  Maybe.default(&2, Chk, List.get(&2, Chk, xs, U32.to_nat(n)), Chk{9999, 9999})

# `DEBUG >= 2` -- allreduce.py:16. The THRESHOLD IS 2 AND NOT 1, and that is read out

def red_mode_name(m: U32) -> String:
  match m:
    case 2: "ALL2ALL"
    case 1: "RING"
    case _: "NAIVE"

def red_dtype(dt: S.Dt) -> String:
  match dt:
    case S.Dt{pri, bits, cls, nm}: String.concat(["dtypes.", nm])

def red_dbg_text.of(m: U32, ndev: U32, numel: U32, dt: String) -> String:
  String.concat([red_mode_name(m), " ALLREDUCE ", U32.show(ndev), "x", U32.show(numel),
                 " | ", dt])

def red_dbg_text(+s: Sel, ndev: U32, numel: U32, dt: S.Dt) -> String:
  red_dbg_text.of(red_mode(s), ndev, numel, red_dtype(dt))

def red_dbg_text.gate(open: Bool, t: String) -> String:
  match open:
    case True{}: t
    case _: ""

def red_dbg(dbg: U32, +s: Sel, ndev: U32, numel: U32, dt: S.Dt) -> String:
  red_dbg_text.gate(H.debug_ge(dbg, 2), red_dbg_text(s, ndev, numel, dt))
