# gates/fixtures/gradient.bend -- the one row `tinybendygrad/mixin/gradient.bend`
# is measured on, moved out of the port. The port keeps the rule table; here lives
# the row that reads its size.
#
# `gates/gr_graph_census.bend` drives this row.

import Base
import ./../../tinybendygrad/mixin/gradient.bend as P
import ./../../tinybendygrad/uop/ops.bend as O

def t_claims() -> U32: U32.from_nat(List.length(&2, O.PMEntry, O.PMEntrys.es(P.gr_table())))
