# gates/fixtures/multi.bend -- the SIXTY-SIX builders and readers
# `tinybendygrad/codegen/multi.bend` was measured through, moved out of the port.
# The port keeps the rules; this file keeps `g()`, the `g_*` slot readers, the
# `s1`/`s2`/`s3`/`marg1`/`marg2`/`one_sh`/`two_sh` builders and the row readers
# (`rdo*`, `rsa*`, `pb*`, `pd_*`, `mt_*`). Every port name is reached as `P.`, and
# the four record types those readers pattern-match (`P.Sh`, `P.Rd`, `P.Ns`,
# `P.Bd`) stay in the port because the rules build them.
#
# `gates/multi-gate.bend` drives these rows.

import Base
import ./../../tinybendygrad/codegen/multi.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/uop/ops.bend as O
import ./../../tinybendygrad/uop/fold.bend as F


def yes(b: Bool) -> U32:
  match b:
    case True{} : 1
    case False{}: 0

def eq(a: U32, b: U32) -> U32:
  yes(U32.is_eq(a, b))

# `mt_pm_n` and `mt_late_n` are `multi.py:281-311` and `multi.py:50` read as
def mt_n(ts: List<&2, O.PMEntry>) -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, ts))

def mt_tag(ts: List<&2, O.PMEntry>, i: Nat) -> U32:
  O.PMEntry.tag(Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, ts, i), O.PMEntry{999, Nil{}, Nil{}}))

def mt_rej.acc(rs: List<&2, O.PMEntry>, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case e <> t: mt_rej.acc(t, U32.add(acc, U32.from_nat(List.length(&2, O.Op, O.PMEntry.rej(e)))))

def mt_rej_n(ts: List<&2, O.PMEntry>) -> U32:
  mt_rej.acc(ts, 0)

def mt_ops.acc(rs: List<&2, O.PMEntry>, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case e <> t: mt_ops.acc(t, U32.add(acc, U32.from_nat(List.length(&2, O.Op, O.PMEntry.ops(e)))))

def mt_ops_n(ts: List<&2, O.PMEntry>) -> U32:
  mt_ops.acc(ts, 0)

type G is Data:
  G{ar: O.Arena, ix: List<&2, U32>}

def G.ar(g: G) -> O.Arena:
  match g:
    case G{ar, ix}: ar

def G.ix(g: G) -> List<&2, U32>:
  match g:
    case G{ar, ix}: ix

def g_n(g: G, i: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, G.ix(g), i), 0)

def g_psize(slot: U32) -> O.ParamArg:
  O.ParamArg{slot, S.int32(), None{}, None{}, S.AGlobal{}, None{}, False{},
             None{}, None{}, False{}, None{}, None{}}

# an UNSHARD's arg is the sharded AXES (ops.py:748), which is `ATuple{ys}`
def g_u(sh: List<&2, U32>) -> O.Arg:
  O.ATuple{sh}

def g_rd(g: G) -> U32: g_n(g, 0n)
def g_b8(g: G) -> U32: g_n(g, 1n)
def g_m0(g: G) -> U32: g_n(g, 3n)
def g_m1(g: G) -> U32: g_n(g, 4n)
def g_ma(g: G) -> U32: g_n(g, 5n)
def g_ad(g: G) -> U32: g_n(g, 6n)
def g_cp(g: G) -> U32: g_n(g, 7n)
def g_cq(g: G) -> U32: g_n(g, 8n)
def g_st(g: G) -> U32: g_n(g, 12n)
def g_su(g: G) -> U32: g_n(g, 13n)
def g_ms(g: G) -> U32: g_n(g, 9n)
def g() -> G:
  +c4 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +c8 = O.UOp.new(O.Found.ar(c4), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(8)}}, O.TNone{})
  +c24 = O.UOp.new(O.Found.ar(c8), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(24)}}, O.TNone{})
  # UOp.range(len(devices), -1, AxisType.DEVICE) -- multi.py:60's sharding_rng
  +rd = O.UOp.new.shp(O.Found.ar(c24), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[4294967295], O.AXIS_DEVICE{}}, O.TNone{}, 0)
  +rd2 = O.UOp.new.shp(O.Found.ar(rd), O.OpsRANGE{}, [O.Found.i(c8)], O.ARange{[4294967294], O.AXIS_DEVICE{}}, O.TNone{}, 0)
  +b8 = O.UOp.new(O.Found.ar(rd2), O.OpsBUFFER{}, [O.Found.i(c24)],
                  O.AParam{g_psize(0)}, O.TNone{})
  +b24 = O.UOp.new(O.Found.ar(b8), O.OpsBUFFER{}, [O.Found.i(c24)],
                   O.AParam{g_psize(1)}, O.TNone{})
  +m0 = O.UOp.new(O.Found.ar(b24), O.OpsUNSHARD{}, [O.Found.i(b8), O.Found.i(rd)],
                  g_u([0]), O.TNone{})
  +m1 = O.UOp.new(O.Found.ar(m0), O.OpsUNSHARD{}, [O.Found.i(b24), O.Found.i(rd)],
                  g_u([1]), O.TNone{})
  +ma = O.UOp.new(O.Found.ar(m1), O.OpsUNSHARD{}, [O.Found.i(b24), O.Found.i(rd), O.Found.i(rd2)],
                  g_u([0, 1]), O.TNone{})
  +ad = O.UOp.new(O.Found.ar(ma), O.OpsADD{}, [O.Found.i(m0), O.Found.i(m0)],
                  O.ANone{}, O.TNone{})
  +cp = O.UOp.new(O.Found.ar(ad), O.OpsCOPY{}, [O.Found.i(m0)], O.ADev{S.D1{1}}, O.TNone{})
  +cq = O.UOp.new(O.Found.ar(cp), O.OpsCOPY{}, [O.Found.i(b8)], O.ADev{S.D1{1}}, O.TNone{})
  +mst = O.UOp.new(O.Found.ar(cq), O.OpsMSTACK{}, [O.Found.i(b8), O.Found.i(b24)],
                   O.ANone{}, O.TNone{})
  +ms = O.UOp.new(O.Found.ar(mst), O.OpsMSELECT{}, [O.Found.i(mst)], O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
  +ms2 = O.UOp.new(O.Found.ar(ms), O.OpsMSELECT{}, [O.Found.i(ad)], O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +mt = O.UOp.new(O.Found.ar(ms2), O.OpsMSTACK{}, [O.Found.i(ms), O.Found.i(ms2)],
                  O.ANone{}, O.TNone{})
  +st = O.UOp.new(O.Found.ar(mt), O.OpsSTORE{}, [O.Found.i(b8), O.Found.i(m0)],
                  O.ANone{}, O.TNone{})
  +su = O.UOp.new(O.Found.ar(st), O.OpsSTORE{}, [O.Found.i(m0), O.Found.i(m0)],
                  O.ANone{}, O.TNone{})
  G{O.Found.ar(su),
    [O.Found.i(rd), O.Found.i(b8), O.Found.i(b24), O.Found.i(m0), O.Found.i(m1),
     O.Found.i(ma), O.Found.i(ad), O.Found.i(cp), O.Found.i(cq), O.Found.i(ms),
     O.Found.i(ms2), O.Found.i(mt), O.Found.i(st), O.Found.i(su)]}



def mt_op.head.go(os: List<&2, O.Op>) -> U32:
  match os:
    case Nil{}: 4294967295
    case +o <> +_: O.Ops.value(o)

def mt_op(ts: List<&2, O.PMEntry>, i: Nat) -> U32:
  mt_op.head.go(((O.PMEntry.ops(Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, (ts), (i)), O.PMEntry{999, Nil{}, Nil{}})))))

def mu_head_sh(sh: List<&2, P.Sh>) -> P.Sh:
  Maybe.default(&2, P.Sh, List.head(&2, P.Sh, sh), P.Sh{0, 0})

def mu_at_sh(sh: List<&2, P.Sh>, i: Nat) -> P.Sh:
  Maybe.default(&2, P.Sh, List.get(&2, P.Sh, sh, i), P.Sh{0, 0})

# THE SHARDING ROWS -- `UOp.sharding` (ops.py:707) and `UOp.axis` (:717-726) read

def s1(n: U32) -> List<&2, U32>: [n]
def s2(a: U32, b: U32) -> List<&2, U32>: [a, b]
def s3(a: U32, b: U32, c: U32) -> List<&2, U32>: [a, b, c]

def sh(a: U32) -> List<&2, O.Sint>: [F.sint_of(a)]
def bs2(a: List<&2, O.Sint>, b: List<&2, O.Sint>) -> Maybe<&2, List<&2, O.Sint>>:
  F.bcast_shape(P.mu_out_shape.sh(([a, b]), Some{F.Shapes{Nil{}, 0n}}))


def defs(m: Maybe<&2, List<&2, O.Sint>>) -> List<&2, O.Sint>:
  Maybe.default(&2, List<&2, O.Sint>, m, Nil{})

def defu(m: Maybe<&2, List<&2, U32>>) -> List<&2, U32>:
  Maybe.default(&2, List<&2, U32>, m, Nil{})

def slen(xs: List<&2, O.Sint>) -> U32:
  U32.from_nat(List.length(&2, O.Sint, xs))

def refu(m: Maybe<&2, List<&2, U32>>) -> U32:
  yes(Maybe.is_none(&2, List<&2, U32>, m))

def bx_n(m: Maybe<&2, List<&2, U32>>) -> U32:
  U32.from_nat(List.length(&2, U32, defu((m))))

def bx_a0(m: Maybe<&2, List<&2, U32>>) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, defu(m), 0n), 0)

def ml_some(n: U32) -> Maybe<&2, U32>: Some{n}

def one_sh(ax: U32, n: U32) -> List<&2, P.Sh>: [P.Sh{ax, n}]
def two_sh(ax: U32, n: U32, bx: U32, m: U32) -> List<&2, P.Sh>: [P.Sh{ax, n}, P.Sh{bx, m}]

def shrd(sh: List<&2, P.Sh>, na: U32) -> P.Rd:
  P.rd_split(sh, na)

def rdo0(r: P.Rd) -> U32: Maybe.default(&2, U32, List.get(&2, U32, P.Rd.off(r), 0n), 0)
def rdo1(r: P.Rd) -> U32: Maybe.default(&2, U32, List.get(&2, U32, P.Rd.off(r), 1n), 0)
def rdo_n(r: P.Rd) -> U32: U32.from_nat(List.length(&2, U32, P.Rd.off(r)))

def rsa(xs: List<&2, U32>) -> List<&2, U32>: P.rs_acc(xs)
def rsa1(xs: List<&2, U32>) -> U32: Maybe.default(&2, U32, List.get(&2, U32, P.rs_acc(xs), 1n), 0)
def rsa2(xs: List<&2, U32>) -> U32: Maybe.default(&2, U32, List.get(&2, U32, P.rs_acc(xs), 2n), 0)
def rsa3(xs: List<&2, U32>) -> U32: Maybe.default(&2, U32, List.get(&2, U32, P.rs_acc(xs), 3n), 0)
def rsa_n(xs: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, P.rs_acc(xs)))

def mu_bs_none2(m: Maybe<&2, Nat>) -> Bool:
  Maybe.is_none(&2, Nat, m)

def ns2(dims: List<&2, U32>, axes: List<&2, U32>, cs: List<&2, U32>) -> P.Ns:
  P.Ns{dims, axes, cs}

def marg1(s: U32, l: U32) -> List<&2, P.Bd>: [P.Bd{s, l}]
def marg2(s: U32, l: U32, t: U32, m: U32) -> List<&2, P.Bd>: [P.Bd{s, l}, P.Bd{t, m}]

def pd_head(ms: List<&2, P.Bd>) -> P.Bd:
  Maybe.default(&2, P.Bd, List.head(&2, P.Bd, ms), P.Bd{0, 0})

def pd_l0(ms: List<&2, P.Bd>) -> U32: P.Bd.l(pd_head(ms))
def pd_s0(ms: List<&2, P.Bd>) -> U32: P.Bd.s(pd_head(ms))
def pd_l1(ms: List<&2, P.Bd>) -> U32: P.Bd.l(P.mu_bd_at(ms, 1n))
def blen(xs: List<&2, P.Bd>) -> U32:
  U32.from_nat(List.length(&2, P.Bd, xs))

def pb0(pb: List<&2, P.Bd>) -> U32: P.Bd.s(pd_head(pb))
def pbl0(pb: List<&2, P.Bd>) -> U32: P.Bd.l(pd_head(pb))
def pbat(pb: List<&2, P.Bd>, i: Nat) -> U32: P.Bd.s(P.mu_bd_at(pb, i))
def pbn(pb: List<&2, P.Bd>) -> U32: U32.from_nat(List.length(&2, P.Bd, pb))

def cxn(k: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, k))
