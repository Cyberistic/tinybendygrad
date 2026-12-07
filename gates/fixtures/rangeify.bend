# gates/fixtures/rangeify.bend -- the five rows `tinybendygrad/schedule/rangeify.bend`
# is measured on, moved out of the port. The port keeps the rules; `b2u` and
# `rf_ranges_miss` stay in it and are reached through `P.`.
#
# `gates/rangeify-gate.bend` drives these rows.

import Base
import ./../../tinybendygrad/schedule/rangeify.bend as P
import ./../../tinybendygrad/uop/ops.bend as O

# THE ROOT OP OF AN ENTRY, AS ITS `Ops` NUMBER. The number is the declaration
# order, and it is the key `pdict` is built from, so a row printing it is a claim
# about which op the ENGINE looks a node up under. `t_root_op.go` returns
# `max U32` for an EMPTY set, which no real entry has.
def t_root_op.go(m: Maybe<&2, O.Op>) -> U32:
  match m:
    case Some{o}: O.Ops.value(o)
    case None{}  : 4294967295

def t_root_n(e: O.PMEntry) -> U32: t_root_op.go(List.get(&2, O.Op, O.PMEntry.ops(e), 0n))

def t_bool(x: Bool) -> U32: P.b2u(x)

def t_srcops_eq(got: String, want: String) -> U32: P.b2u(String.eq(got, want))

def t_ranges_miss() -> U32: P.b2u(P.rf_ranges_miss())
