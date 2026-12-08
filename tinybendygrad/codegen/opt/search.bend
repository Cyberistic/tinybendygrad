

#   7  85-103 def   get_kernel_actions  PART: `dedup` (search.py:89-90, `get_kernel_actions`) PORTED,

import Base
import ./postrange.bend as PR
import ./../../uop/ops.bend as O

# as `allow_test_size` from `apply_opts` (`tinygrad/codegen/opt/postrange.py:239`), and that is the

type CFG is Data:
  CFG{padto: Bool, tc: U32, tc_opt: U32, upcast_max: U32, local_max: U32,
    min_progress: U32, allow_test_size: Bool}

def CFG.def() -> CFG:
  CFG{False{}, 1, 2, 256, 1024, 10, True{}}

def CFG.padto() -> CFG:
  CFG{True{}, 1, 2, 256, 1024, 10, True{}}

type PARTS is Data:
  PARTS{mx: U32, ml: U32, mp: U32, padto: Bool}

def parts(c: CFG) -> PARTS:
  match c:
    case CFG{padto, tc, tc_opt, upcast_max, local_max, min_progress, allow_test_size}:
      PARTS{upcast_max, local_max, min_progress, padto}

def PARTS.mx(p: PARTS) -> U32:
  match p:
    case PARTS{mx, ml, mp, padto}: mx

def PARTS.ml(p: PARTS) -> U32:
  match p:
    case PARTS{mx, ml, mp, padto}: ml

def PARTS.mp(p: PARTS) -> U32:
  match p:
    case PARTS{mx, ml, mp, padto}: mp

def PARTS.padto(p: PARTS) -> Bool:
  match p:
    case PARTS{mx, ml, mp, padto}: padto

# `getenv("BEAM_UPCAST_MAX", 256)`
def CFG.upcast_max(c: CFG) -> U32:
  PARTS.mx(parts(c))

# `getenv("BEAM_LOCAL_MAX", 1024)`
def CFG.local_max(c: CFG) -> U32:
  PARTS.ml(parts(c))

# `getenv("BEAM_MIN_PROGRESS", 0.01)/1e6` -- 0.01ms, which is 10 MICROSECONDS.
def CFG.min_progress(c: CFG) -> U32:
  PARTS.mp(parts(c))

def CFG.padto_on(c: CFG) -> Bool:
  PARTS.padto(parts(c))

# `actions` -- search.py:15-23, AT HEAD. The eight comprehensions, with the count
def grp.padto(pad: Bool) -> U32:
  match pad:
    case True{}: 7
    case False{}: 0

def grp.up() -> U32: 60
def grp.lcl() -> U32: 64
def grp.lcl_top() -> U32: 64
def grp.split32() -> U32: 1
def grp.tc0() -> U32: 1
def grp.tc() -> U32: 9
def grp.swap() -> U32: 10

def acts_n.last(g: U32, pad: Bool) -> U32:
  U32.add(g, grp.padto(pad))

def acts_n.tail(g: U32, g8: U32, pad: Bool) -> U32:
  acts_n.last(U32.add(g, g8), pad)

def acts_n.of(pad: Bool, g1: U32, g2: U32, g3: U32, g5: U32, g6: U32, g7: U32, g8: U32) -> U32:
  acts_n.tail(U32.add(U32.add(U32.add(U32.add(U32.add(g1, g2), g3), g5), g6), g7), g8, pad)

def acts_n(c: CFG) -> U32:
  acts_n.of(CFG.padto_on(c), grp.up(), grp.lcl(), grp.lcl_top(), grp.split32(), grp.tc0(), grp.tc(), grp.swap())

def zero_n.up() -> U32: 10

def zero_n.lcl() -> U32: 8

def zero_max.up() -> U32:
  U32.sub(zero_n.up(), 1)

def zero_max.lcl() -> U32:
  U32.sub(zero_n.lcl(), 1)

def zero_top_n() -> U32: 0

def acts_zero() -> U32:
  U32.add(zero_n.up(), zero_n.lcl())


def tgt_kinds() -> U32: 2

def tgt_up() -> U32: grp.up()

def tgt_lcl() -> U32:
  U32.add(U32.add(grp.lcl(), grp.lcl_top()), grp.split32())

def tgt_split() -> U32:
  U32.add(tgt_up(), tgt_lcl())

def byop.tc() -> U32: U32.add(grp.tc0(), grp.tc())

def byop.swap() -> U32: grp.swap()

def byop.padto(pad: Bool) -> U32: grp.padto(pad)

# NOTHING ELSE TARGETS AN AXIS AT ALL: `search.py:15-23` names `AxisType.UPCAST` and
def zero_variant.dead(t: O.AxisType, ax: U32) -> Bool:
  match t:
    case O.AXIS_REDUCE{}: False{}
    case _: False{}

def zero_variant.flat(t: O.AxisType, ax: U32) -> Bool:
  match t:
    case O.AXIS_UPCAST{}: U32.is_lt(ax, zero_n.up())
    case O.AXIS_LOCAL{}: U32.is_lt(ax, zero_n.lcl())
    case _: zero_variant.dead(t, ax)

def zero_variant(t: O.AxisType, top: Bool, ax: U32) -> Bool:
  match top:
    case True{}: False{}
    case False{}: zero_variant.flat(t, ax)


type SCORE is Data:
  SCORE{i: U32, ok: Bool, lib: U32, ops: U32, t: U32}

def SCORE.i(h: SCORE) -> U32:
  match h:
    case SCORE{i, ok, lib, ops, t}: i

def SCORE.ok(h: SCORE) -> Bool:
  match h:
    case SCORE{i, ok, lib, ops, t}: ok

def SCORE.lib(h: SCORE) -> U32:
  match h:
    case SCORE{i, ok, lib, ops, t}: lib

def SCORE.ops(h: SCORE) -> U32:
  match h:
    case SCORE{i, ok, lib, ops, t}: ops

def SCORE.t(h: SCORE) -> U32:
  match h:
    case SCORE{i, ok, lib, ops, t}: t

def plus_scores() -> List<&2, SCORE>:
  List.append(&2, SCORE, List.append(&2, SCORE, List.append(&2, SCORE,
    [SCORE{1, True{}, 11, 100, 14446}],
    [SCORE{11, True{}, 21, 50, 6471}]),
    [SCORE{121, True{}, 31, 25, 3663}]),
    [SCORE{129, True{}, 41, 75, 7625}])

def plus_dropped() -> U32:
  U32.sub(4, U32.from_nat(List.length(&2, SCORE, plus_scores())))

def drop.join(ok: Bool, seen: Bool) -> Bool:
  Bool.or(Bool.not(ok), seen)

def drop(ok: Bool, seen: Bool) -> Bool:
  drop.join(ok, seen)

def min2(lt: Bool, a: U32, b: U32) -> U32:
  match lt:
    case True{}: a
    case False{}: b

def least_of(lt: Bool, least: U32, this: U32) -> U32:
  min2(lt, least, this)

def b2u(b: Bool) -> U32:
  Bool.pick(U32, b, 1, 0)

