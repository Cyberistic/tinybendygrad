# `allreduce.py:1-46` -- the mode selection (`:13-15`), the node-local branch (`:22-28`) and the
# chunk/bounds tables (`:36-38`).
#
# A RECORD IS READ BY THE DEF THAT CONSUMES IT, in its own `match`, so `Cfg` costs its four
# fields and no accessor. `red_mode`'s `ALL2ALL`-then-`RING` ladder is `Bool.pick` because both
# arms are literals, while a ladder whose arms BUILD A NODE stays a `match` (a `Bool.pick` would
# evaluate both).

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F

type Cfg is Data:
  Cfg{ring: U32, all2all: U32, thr: U32, hdev: U32, cast: Bool}

# `Sel` is `allreduce.py:13-15`'s three locals. They are kept SEPARATE rather than
# collapsed into `red_mode`'s number, because `red_a2` is what `use_ring` subtracts.
type Sel is Data:
  Sel{concrete: Bool, a2: Bool, ring: Bool}

type Ch is Data:
  Ch{factor: U32, base: U32, left: U32}

type Chk is Data:
  Chk{s: U32, e: U32}

# `2` is ALL2ALL, `1` is RING and `0` is NAIVE, in the order `allreduce.py:16` prints them.
def red_mode(s: Sel) -> U32:
  match s:
    case Sel{concrete, a2, ring}: Bool.pick(U32, a2, 2, Bool.pick(U32, ring, 1, 0))

# `concrete = all_int(shape)` (`:13`) and `numel = prod(shape)` (`:8`).
def red_dim(s: O.Sint) -> U32:
  match s:
    case O.SI{+i}: H.lo32(i)
    case _: O.SInt.u(s)

def red_numel(+sh: List<&2, O.Sint>) -> U32:
  List.foldl(~&2, ~O.Sint, ~U32, (acc: U32) => (h: O.Sint) => U32.mul(acc, red_dim(h)), sh, 1)

def red_all_int(+sh: List<&2, O.Sint>) -> Bool: List.all(&2, O.Sint, O.SInt.is_int, sh)

# THE SELECTION -- `:13-15` verbatim, with the flags and the threshold as the record's fields.
def red_sel(+sh: List<&2, O.Sint>, +ndev: U32, +cfg: Cfg) -> Sel:
  match cfg:
    case Cfg{ring, all2all, thr, hdev, cast}:
      +concrete = red_all_int(sh)
      +numel = red_numel(sh)
      +worth = Bool.and(U32.is_gt(ndev, 2), U32.is_gt(numel, thr))
      +a2 = Bool.and(concrete, Bool.or(U32.is_ge(all2all, 2), Bool.and(worth, U32.is_ge(all2all, 1))))
      Sel{concrete, a2,
          Bool.and(Bool.and(concrete, Bool.not(a2)),
                   Bool.or(U32.is_ge(ring, 2), Bool.and(worth, U32.is_ge(ring, 1))))}

# THE CHUNKING -- `:36-38`. The factors are tried largest first and the first that divides wins.
def red_divides(numel: U32, +f: U32) -> Bool:
  Bool.and(Bool.not(U32.is_zero(f)), U32.is_zero(U32.mod(numel, f)))

def red_head(+xs: List<&2, U32>) -> U32: Maybe.default(&2, U32, List.head(&2, U32, xs), 0)

def red_factor(fuel: Nat, +found: Bool, +numel: U32, acc: U32, +fs: List<&2, U32>) -> U32:
  match fuel:
    case 0n: acc
    case 1n+p:
      match fs:
        case Nil{}: acc
        case +x <> t:
          +ok = red_divides(numel, x)
          red_factor(p, Bool.or(found, ok), numel, Bool.pick(U32, Bool.and(Bool.not(found), ok), x, acc), t)

def red_factor_of(+numel: U32) -> U32:
  red_factor(6n, False{}, numel, 1, [32, 16, 8, 4, 2])

def red_chunk(+numel: U32, +ndev: U32) -> Ch:
  +f = red_factor_of(numel)
  +per = U32.div(numel, f)
  Ch{f, U32.div(per, ndev), U32.mod(per, ndev)}

# one chunk's size: `(base + 1) * factor` for the first `left`, `base * factor` after
def red_size(+k: U32, +factor: U32, +base: U32, +left: U32) -> U32:
  U32.mul(factor, U32.add(base, Bool.pick(U32, U32.is_lt(k, left), 1, 0)))

def red_sizes(fuel: Nat, +k: U32, +factor: U32, +base: U32, +left: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match fuel:
    case 0n: acc
    case 1n+p: red_sizes(p, U32.add(k, 1), factor, base, left, List.append(&2, U32, acc, [red_size(k, factor, base, left)]))

def red_bounds(fuel: Nat, +ws: List<&2, U32>, +st: U32, acc: List<&2, Chk>) -> List<&2, Chk>:
  match fuel:
    case 0n: acc
    case 1n+p: red_bounds(p, List.tail(&2, U32, ws), U32.add(st, red_head(ws)),
                          List.append(&2, Chk, acc, [Chk{st, U32.add(st, red_head(ws))}]))

def red_bounds_of(+numel: U32, +ndev: U32) -> List<&2, Chk>:
  +f = red_factor_of(numel)
  +per = U32.div(numel, f)
  +per_n = U32.div(per, ndev)
  +per_r = U32.mod(per, ndev)
  red_bounds(U32.to_nat(ndev), red_sizes(U32.to_nat(ndev), 0, f, per_n, per_r, Nil{}), 0, Nil{})

# `cs = [(numel*k // hdev, numel*(k+1) // hdev) for k in range(hdev)]`
def red_cs(fuel: Nat, +k: U32, +numel: U32, +hdev: U32, acc: List<&2, Chk>) -> List<&2, Chk>:
  match fuel:
    case 0n: acc
    case 1n+p:
      red_cs(p, U32.add(k, 1), numel, hdev,
             List.append(&2, Chk, acc,
                         [Chk{U32.div(U32.mul(numel, k), hdev), U32.div(U32.mul(numel, U32.add(k, 1)), hdev)}]))

def red_cs_of(+numel: U32, +hdev: U32) -> List<&2, Chk>:
  red_cs(U32.to_nat(hdev), 0, numel, hdev, Nil{})

# THE NODE-LOCAL BRANCH -- `:22-28`. It fires before the naive/ring choice, and `red_boxes` is
# the `ndev // hdev` the branch then hands on.
def red_hdev_fires(+ndev: U32, +hdev: U32) -> Bool:
  Bool.and(U32.is_gt(hdev, 0), U32.is_zero(U32.mod(ndev, hdev)))

def red_boxes(+ndev: U32, +hdev: U32) -> U32: U32.div(ndev, hdev)

# THE ROWS' OWN HELPERS: `1` is True and `0` is False, and `red_at` answers a sentinel outside
# the table so a missing index prints `9999` rather than a neighbour.
def red_if(b: Bool) -> U32: Bool.pick(U32, b, 1, 0)

def red_eq(a: U32, b: U32) -> U32: red_if(U32.is_eq(a, b))

def red_at(xs: List<&2, Chk>, n: U32) -> Chk:
  Maybe.default(&2, Chk, List.get(&2, Chk, xs, U32.to_nat(n)), Chk{9999, 9999})

def red_sh(n: U32) -> O.Sint: O.SI{H.i64_of_i32(n)}
def red_sym() -> O.Sint: O.SU{0}

def red_sh1(n: U32) -> List<&2, O.Sint>: [red_sh(n)]
def red_sh2(a: U32, b: U32) -> List<&2, O.Sint>: [red_sh(a), red_sh(b)]
def red_shsym(a: U32) -> List<&2, O.Sint>: [red_sh(a), red_sym()]

# the six flag settings the rows use, all with the default 256k threshold
def red_c_on() -> Cfg: Cfg{1, 0, 256000, 0, True{}}
def red_c_off() -> Cfg: Cfg{0, 0, 256000, 0, True{}}
def red_c_a2() -> Cfg: Cfg{0, 1, 256000, 0, True{}}
def red_c_a2f() -> Cfg: Cfg{0, 2, 256000, 0, True{}}
def red_c_r2() -> Cfg: Cfg{2, 0, 256000, 0, True{}}
def red_c_both() -> Cfg: Cfg{2, 2, 256000, 0, True{}}
