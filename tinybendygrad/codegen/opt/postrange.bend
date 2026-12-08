





import Base
import ./../../helpers.bend as H
import ./../../uop/ops.bend as O


def opt_amt(a: O.OPTARG) -> U32:
  match a:
    case O.OA_SPLIT{O.SPL{amt, t, top}}: amt
    case O.OA_INT{i}: i
    case O.OA_TC{O.TC{any, sel, lvl, use}}: sel
    case _: 0

def opt_top(a: O.OPTARG) -> Bool:
  match a:
    case O.OA_SPLIT{O.SPL{amt, t, top}}:
      match top:
        case Some{b}: b
        case _: False{}
    case _: False{}

def opt_target(a: O.OPTARG) -> O.AxisType:
  match a:
    case O.OA_SPLIT{O.SPL{amt, t, top}}: t
    case _: O.AXIS_LOOP{}

# postrange.py: split_targets, the Renderer slice, the Scheduler

def split_targets(nt: O.AxisType) -> List<&2, O.AxisType>:
  match nt:
    case O.AXIS_UPCAST{}: [O.AXIS_GLOBAL{}, O.AXIS_LOCAL{}, O.AXIS_WEAK{}]
    case O.AXIS_UNROLL{}: [O.AXIS_REDUCE{}, O.AXIS_LOCAL{}]
    case O.AXIS_LOCAL{}: [O.AXIS_GLOBAL{}, O.AXIS_WEAK{}, O.AXIS_REDUCE{}]
    case _: Nil{}

type DEV is Data:
  DEV_PYTHON{}
  DEV_CUDA{}
  DEV_NV{}
  DEV_QCOM{}
  DEV_DSP{}
  DEV_OTHER{}

type REN is Data:
  REN{dev: DEV, has_local: Bool, has_shared: Bool, shared_max: U32, n_tc: U32}

def REN.python() -> REN:
  REN{DEV_PYTHON{}, True{}, True{}, 32768, 0}

# `ClangRenderer.has_local = False` (cstyle.py:279), MEASURED. The gate needs it
def REN.nolocal() -> REN:
  REN{DEV_PYTHON{}, False{}, True{}, 32768, 0}

def REN.dsp() -> REN:
  REN{DEV_DSP{}, True{}, True{}, 32768, 0}

def REN.dev(x: REN) -> DEV:
  match x:
    case REN{dev, has_local, has_shared, shared_max, n_tc}: dev

def REN.has_local(x: REN) -> Bool:
  match x:
    case REN{dev, has_local, has_shared, shared_max, n_tc}: has_local

type RNG is Data:
  RNG{id: U32, t: O.AxisType, sz: U32}

def RNG.id(x: RNG) -> U32:
  match x:
    case RNG{id, t, sz}: id

def RNG.t(x: RNG) -> O.AxisType:
  match x:
    case RNG{id, t, sz}: t

def RNG.sz(x: RNG) -> U32:
  match x:
    case RNG{id, t, sz}: sz

def pos_key(a: O.AxisType) -> U32:
  match a:
    case O.AXIS_DEVICE{}: 0
    case O.AXIS_WEAK{}: 1
    case O.AXIS_LOOP{}: 1
    case O.AXIS_GLOBAL{}: 2
    case O.AXIS_WARP{}: 3
    case O.AXIS_LOCAL{}: 4
    case O.AXIS_UPCAST{}: 5
    case O.AXIS_REDUCE{}: 6
    case _: 7

def rng_le.k(same: Bool, ka: U32, ia: U32, kb: U32, ib: U32) -> Bool:
  match same:
    case True{}: U32.is_le(ia, ib)
    case False{}: U32.is_lt(ka, kb)

def rng_le(a: RNG, b: RNG) -> Bool:
  match a b:
    case RNG{id, +t, sz} RNG{j, +u, w}: rng_le.k(U32.is_eq(pos_key(t), pos_key(u)), pos_key(t), id, pos_key(u), j)

type Sched is Data:
  Sched{ren: REN, rngs: List<&2, RNG>, opts: List<&2, O.OPT>}

def Sched.ren(x: Sched) -> REN:
  match x:
    case Sched{ren, rngs, opts}: ren

def Sched.rngs(x: Sched) -> List<&2, RNG>:
  match x:
    case Sched{ren, rngs, opts}: rngs

def Sched.opts(x: Sched) -> List<&2, O.OPT>:
  match x:
    case Sched{ren, rngs, opts}: opts

def Sched.copy(x : Sched) -> Sched:
  match x:
    case Sched{ren, rngs, opts}: Sched{ren, rngs, opts}

def Sched.of(ren: REN, rngs: List<&2, RNG>) -> Sched:
  Sched{ren, List.sort(RNG, rng_le, rngs), Nil{}}

def Sched.shape_len(x : Sched) -> U32:
  U32.from_nat(List.length(&2, RNG, Sched.rngs(x)))

def Sched.at(x: Sched, i: U32) -> RNG:
  Maybe.default(&2, RNG, List.get(&2, RNG, Sched.rngs(x), U32.to_nat(i)), RNG{0, O.AXIS_DEVICE{}, 1})

def shape_go(rs: List<&2, RNG>, acc: List<&2, U32>) -> List<&2, U32>:
  match rs:
    case Nil{}: acc
    case h <> t: shape_go(t, List.append(&2, U32, acc, [RNG.sz(h)]))

# `full_shape` -- WALL #6 on a symbolic bound, exact on a CONST one.
def Sched.full_shape(x : Sched) -> List<&2, U32>:
  shape_go(Sched.rngs(x), Nil{})

def types_go(rs: List<&2, RNG>, acc: List<&2, O.AxisType>) -> List<&2, O.AxisType>:
  match rs:
    case Nil{}: acc
    case h <> t: types_go(t, List.append(&2, O.AxisType, acc, [RNG.t(h)]))

# `axis_types`
def Sched.axis_types(x : Sched) -> List<&2, O.AxisType>:
  types_go(Sched.rngs(x), Nil{})


def hit(b: Bool) -> Bool:
  b

def sel(ts: List<&2, O.AxisType>, h: RNG) -> Bool:
  hit(List.contains(O.AxisType, O.eq_axis, ts, RNG.t(h)))

def sel_put(keep: Bool, +acc: List<&2, U32>) -> List<&2, U32>:
  match keep:
    case True{}: List.append(&2, U32, acc, [U32.from_nat(List.length(&2, U32, acc))])
    case False{}: acc

def axes_put(acc: List<&2, U32>, +ts: List<&2, O.AxisType>, h: RNG) -> List<&2, U32>:
  sel_put(sel(ts, h), acc)

def axes_go(rs: List<&2, RNG>, +ts: List<&2, O.AxisType>, +acc: List<&2, U32>) -> List<&2, U32>:
  match rs:
    case Nil{}: acc
    case +h <> t: axes_go(t, ts, axes_put(acc, ts, h))

def Sched.axes_of(x: Sched, ts: List<&2, O.AxisType>) -> List<&2, U32>:
  axes_go(Sched.rngs(x), ts, Nil{})

def ranges_put(keep: Bool, acc: List<&2, RNG>, h: RNG) -> List<&2, RNG>:
  match keep:
    case True{}: List.append(&2, RNG, acc, [h])
    case False{}: acc

def ranges_go(rs: List<&2, RNG>, +ts: List<&2, O.AxisType>, +acc: List<&2, RNG>) -> List<&2, RNG>:
  match rs:
    case Nil{}: acc
    case +h <> t: ranges_go(t, ts, ranges_put(sel(ts, h), acc, h))

# `ranges_of`
def Sched.ranges_of(x: Sched, ts: List<&2, O.AxisType>) -> List<&2, RNG>:
  ranges_go(Sched.rngs(x), ts, Nil{})


# `isinstance(s:=self.full_shape[i], int) and s > 1`, the value half.
def gt1(sz: U32) -> Bool:
  Bool.not(U32.is_le(sz, 1))

def dim_both(hit: Bool, big: Bool) -> Bool:
  Bool.and(hit, big)

# `t in axis_types and s > 1`
def dim_sel(+ts: List<&2, O.AxisType>, +h: RNG) -> Bool:
  hit(dim_both(List.contains(O.AxisType, O.eq_axis, ts, RNG.t(h)), gt1(RNG.sz(h))))

def dim_put(acc: List<&2, U32>, +ts: List<&2, O.AxisType>, h: RNG) -> List<&2, U32>:
  sel_put(dim_sel(ts, h), acc)

def dim_go(rs: List<&2, RNG>, +ts: List<&2, O.AxisType>, +acc: List<&2, U32>) -> List<&2, U32>:
  match rs:
    case Nil{}: acc
    case +h <> t: dim_go(t, ts, dim_put(acc, ts, h))

# `upcastable_dims` -- GLOBAL/LOCAL/WEAK with size > 1.
def Sched.upcastable_dims(x : Sched) -> List<&2, U32>:
  dim_go(Sched.rngs(x), [O.AXIS_GLOBAL{}, O.AXIS_LOCAL{}, O.AXIS_WEAK{}], Nil{})

# `unrollable_dims` -- LOCAL/REDUCE with size > 1.
def Sched.unrollable_dims(x : Sched) -> List<&2, U32>:
  dim_go(Sched.rngs(x), [O.AXIS_LOCAL{}, O.AXIS_REDUCE{}], Nil{})

# `upcasted` -- `len(self.axes_of(UPCAST, UNROLL))`.
def Sched.upcasted(x : Sched) -> U32:
  U32.from_nat(List.length(&2, U32, Sched.axes_of(x, [O.AXIS_UPCAST{}, O.AXIS_UNROLL{}])))

def Sched.group_for_reduces(x : Sched) -> U32:
  U32.from_nat(List.length(&2, U32, Sched.axes_of(x, [O.AXIS_WARP{}, O.AXIS_LOCAL{}])))

# `get_kernel_actions`' `up`/`lcl`, search.py:94-98, which are also `upcast_size`

def up_step(acc: U32, sz: U32, t: O.AxisType) -> U32:
  match t:
    case O.AXIS_UPCAST{}: U32.mul(acc, sz)
    case O.AXIS_UNROLL{}: U32.mul(acc, sz)
    case _: acc

def up_go(rs: List<&2, RNG>, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case +h <> t: up_go(t, up_step(acc, RNG.sz(h), RNG.t(h)))

def lcl_step(acc: U32, sz: U32, t: O.AxisType) -> U32:
  match t:
    case O.AXIS_WARP{}: U32.mul(acc, sz)
    case O.AXIS_LOCAL{}: U32.mul(acc, sz)
    case _: acc

def lcl_go(rs: List<&2, RNG>, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case +h <> t: lcl_go(t, lcl_step(acc, RNG.sz(h), RNG.t(h)))

# `upcast_size` -- `prod(self.full_shape[a] for a in self.axes_of(UPCAST, UNROLL))`.
def Sched.upcast_size(x : Sched) -> U32:
  up_go(Sched.rngs(x), 1)

# `if up//tc_up > max_up or lcl > max_lcl: continue` -- search.py:98.
def ul_ok(up: U32, lcl: U32, tc_up: U32, max_up: U32, max_lcl: U32) -> Bool:
  Bool.and(U32.is_le(U32.div(up, tc_up), max_up), U32.is_le(lcl, max_lcl))


type MAXA is Data:
  MAXA{m: U32}

def MAXA.m(a: MAXA) -> U32:
  match a:
    case MAXA{m}: m

def max_step(gt: Bool, +a: MAXA, i: U32) -> MAXA:
  match gt:
    case True{}: MAXA{i}
    case False{}: a

def max_id.go(rs: List<&2, RNG>, +a: MAXA) -> U32:
  match rs:
    case Nil{}: MAXA.m(a)
    case +h <> t: max_id.go(t, max_step(U32.is_lt(MAXA.m(a), RNG.id(h)), a, RNG.id(h)))

def Sched.max_id(x : Sched) -> U32:
  max_id.go(Sched.rngs(x), MAXA{0})

def opt_spl(a: O.OPTARG) -> O.SPL:
  match a:
    case O.OA_SPLIT{O.SPL{amt, t, top}}: O.SPL{amt, t, top}
    case _: O.SPL{0, O.AXIS_LOOP{}, None{}}

# `replaced_rng` -- same `axis_id`, `new_type`, size `old_sz`.
def rep_rng(+r: RNG, a: O.SPL) -> RNG:
  match a:
    case O.SPL{amt, t, top}: RNG{RNG.id(r), t, U32.div(RNG.sz(r), amt)}

def new_rng(mid: U32, a: O.SPL) -> RNG:
  match a:
    case O.SPL{amt, t, top}: RNG{mid, t, amt}

def split_new(x: Sched, a: O.SPL) -> List<&2, RNG>:
  [new_rng(U32.add(Sched.max_id(x), 1), a)]

def at_it(acc: List<&2, RNG>, o: O.OPT) -> Bool:
  U32.is_eq(U32.from_nat(List.length(&2, RNG, acc)), O.OPT.axis(o))

def put_at.at(here: Bool, acc: List<&2, RNG>, +o: O.OPT, h: RNG) -> List<&2, RNG>:
  match here:
    case True{}: List.append(&2, RNG, acc, [rep_rng(h, opt_spl(O.OPT.arg(o)))])
    case False{}: List.append(&2, RNG, acc, [h])

def put_at(+acc: List<&2, RNG>, +o: O.OPT, h: RNG) -> List<&2, RNG>:
  put_at.at(at_it(acc, o), acc, o, h)

def put_go(rs: List<&2, RNG>, +o: O.OPT, +acc: List<&2, RNG>) -> List<&2, RNG>:
  match rs:
    case Nil{}: acc
    case +h <> t: put_go(t, o, put_at(acc, o, h))

def split_rngs(+x: Sched, +o: O.OPT) -> List<&2, RNG>:
  List.sort(RNG, rng_le, List.append(&2, RNG, put_go(Sched.rngs(x), o, Nil{}), split_new(x, opt_spl(O.OPT.arg(o)))))

def SPLIT_OPT(axis: U32, amt: U32, t: O.AxisType, top: Bool) -> O.OPT:
  O.OPT{O.OPS_SPLIT{}, axis, O.OA_SPLIT{O.SPL{amt, t, Some{top}}}}

def Sched.split(+x: Sched, +o: O.OPT) -> Sched:
  Sched{Sched.ren(x), split_rngs(x, o), List.append(&2, O.OPT, Sched.opts(x), [o])}


# `is` on two `DEV`s -- `Data` types are nominal, so this is identity.
def dev_is(d: DEV, w: DEV) -> Bool:
  match d w:
    case DEV_DSP{} DEV_DSP{}: True{}
    case DEV_QCOM{} DEV_QCOM{}: True{}
    case DEV_CUDA{} DEV_CUDA{}: True{}
    case DEV_NV{} DEV_NV{}: True{}
    case DEV_PYTHON{} DEV_PYTHON{}: True{}
    case _ _: False{}

def opt_axis_ok(x: Sched, axis: U32) -> Bool:
  U32.is_lt(axis, Sched.shape_len(x))

def ck_tgt(x: Sched, axis: U32, nt: O.AxisType) -> Bool:
  # `check(rng.axis_type in split_targets[new_type])` -- shift_to:80
  List.contains(O.AxisType, O.eq_axis, split_targets(nt), RNG.t(Sched.at(x, axis)))

def ck_amt(amt: U32) -> Bool:
  Bool.not(U32.is_eq(amt, 1))

def ck_local(x: Sched, nt: O.AxisType) -> Bool:
  # `if new_type is AxisType.LOCAL: check(self.ren.has_local, "locals needed for opt")`
  Bool.or(Bool.not(O.eq_axis(nt, O.AXIS_LOCAL{})), REN.has_local(Sched.ren(x)))

def ck_unroll(nt: O.AxisType, amt: U32) -> Bool:
  # `if new_type is AxisType.UNROLL: check(amt <= 32, "don't unroll more than 32")`
  Bool.or(Bool.not(O.eq_axis(nt, O.AXIS_UNROLL{})), U32.is_le(amt, 32))

def ck_upcast.dsp(x: Sched, amt: U32) -> Bool:
  Bool.or(dev_is(REN.dev(Sched.ren(x)), DEV_DSP{}), U32.is_le(amt, 16))

def ck_upcast(x: Sched, nt: O.AxisType, amt: U32) -> Bool:
  Bool.or(Bool.not(O.eq_axis(nt, O.AXIS_UPCAST{})), ck_upcast.dsp(x, amt))

def ck_div(x: Sched, axis: U32, amt: U32) -> Bool:
  U32.is_zero(U32.mod(RNG.sz(Sched.at(x, axis)), amt))

type Q is Data:
  Q{axis: U32, amt: U32, nt: O.AxisType}

def Q.of(axis: U32, amt: U32, nt: O.AxisType) -> Q:
  Q{axis, amt, nt}

def opt_ok.at(+x: Sched, q: Q) -> Bool:
  match q:
    case Q{+axis, +amt, +nt}:
      Bool.and(ck_tgt(x, axis, nt),
      Bool.and(ck_amt(amt),
      Bool.and(ck_local(x, nt),
      Bool.and(ck_unroll(nt, amt),
      Bool.and(ck_upcast(x, nt, amt),
      ck_div(x, axis, amt))))))

def REN.n_tc(x: REN) -> U32:
  match x:
    case REN{dev, has_local, has_shared, shared_max, n_tc}: n_tc

def n_opts(x: Sched) -> U32:
  U32.from_nat(List.length(&2, O.OPT, Sched.opts(x)))

def ck_use(use: U32) -> Bool:
  U32.is_le(U32.sub(use, 1), 1)

def opt_ok.tc(a: O.TC, +x: Sched, no_opts: U32) -> Bool:
  match a:
    case O.TC{any, sel, lvl, use}:
      # `check(0 <= tc_opt <= 2)` and `check(0 < use_tensor_cores <= 2)`
      Bool.and(
        Bool.and(U32.is_le(lvl, 2),
        Bool.and(ck_use(use),
        Bool.or(any, U32.is_lt(sel, REN.n_tc(Sched.ren(x)))))),
        # `check(len(self.applied_opts) == 0, "tensor core opts must be first")`
        U32.is_zero(no_opts))

def Sched.tc_up(x : Sched) -> U32:
  1


def plus_sched() -> Sched:
  Sched.of(REN.python(), [RNG{0, O.AXIS_GLOBAL{}, 4}])

def reduce_sched() -> Sched:
  Sched.of(REN.python(), [RNG{0, O.AXIS_GLOBAL{}, 16}, RNG{0, O.AXIS_REDUCE{}, 32}])

def matmul_sched() -> Sched:
  Sched.of(REN.python(), [RNG{0, O.AXIS_GLOBAL{}, 64}, RNG{0, O.AXIS_GLOBAL{}, 64}, RNG{0, O.AXIS_REDUCE{}, 64}])

def b2u(b: Bool) -> U32:
  Bool.pick(U32, b, 1, 0)

