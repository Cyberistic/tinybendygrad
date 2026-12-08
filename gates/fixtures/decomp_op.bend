# gates/fixtures/decomp_op.bend -- the twenty rewrite rows
# `tinybendygrad/codegen/decomp/op.bend` is measured on, moved out of the port.
# The port keeps the tables, `fixtures()`, `rw_s`/`rw_l` and `dc_rejstr`; these
# rows read them through `P.`.
#
# `gates/decomp_op-gate.bend` drives them.

import Base
import ./../../tinybendygrad/codegen/decomp/op.bend as P
import ./../../tinybendygrad/uop/ops.bend as O

def t_nrules_l() -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, O.PMEntrys.es(P.dc_l_tab(False{}))))

def t_nrules_noidiv() -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, O.PMEntrys.es(P.dc_l_tab(True{}))))

def t_nrules_s() -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, O.PMEntrys.es(P.dc_s_tab(False{}, False{}))))

def t_nrules_s3f() -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, O.PMEntrys.es(P.dc_s_tab(False{}, True{}))))

def t_grown.go(+s: Bool,+n: U32, +h: P.Hit) -> U32:
  U32.sub(O.Arena.next(P.Hit.ar(h)), O.Arena.next(P.Gate.ar(P.fixtures())))

def t_out.put(+on: U32, +h: P.Hit) -> String:
  match on:
    case 0: "none"
    case _: P.dc_sh2(P.Hit.ar(h), P.Hit.i(h))

def t_tf_out.put(+on: U32, +h: P.Hit) -> String:
  match on:
    case 0: "none"
    case _: P.dc_sh2(P.Hit.ar(h), P.Hit.i(h))

def t_on.go(+s: Bool,+n: U32) -> U32:
  match s:
    case True{}: P.Hit.on(P.rw_s(P.fixtures(), n))
    case False{}: P.Hit.on(P.rw_l(P.fixtures(), n))

def t_on(+n: U32) -> U32:
  t_on.go(U32.is_lt(n, 9), n)

def t_hit.go(+s: Bool,+n: U32) -> P.Hit:
  match s:
    case True{}: P.rw_s(P.fixtures(), n)
    case False{}: P.rw_l(P.fixtures(), n)

def t_hit(+n: U32) -> P.Hit:
  t_hit.go(U32.is_lt(n, 9), n)

def t_tag.go(on: U32, +h: P.Hit) -> String:
  match on:
    case 0: "none"
    case _: U32.show(P.Hit.tg(h))

def t_tg_off(+n: U32) -> String:
  t_tag.go(P.Hit.on(t_hit(n)), t_hit(n))

def t_grown(+n: U32) -> U32:
  t_grown.go(U32.is_lt(n, 9), n, t_hit(n))

def t_tf_grown() -> U32:
  U32.sub(O.Arena.next(P.Hit.ar(P.tf_hit())), O.Arena.next(P.Gate.ar(P.fixtures())))

# THE THREEFRY ROWS, in the FIVE-rule table, which is a DIFFERENT table.
def t_tf_on() -> U32:
  P.Hit.on(P.tf_hit())

def t_out(+n: U32) -> String:
  t_out.put(P.Hit.on(t_hit(n)), t_hit(n))

def t_tf_out() -> String:
  t_tf_out.put(P.Hit.on(P.tf_hit()), P.tf_hit())

def t_rej(+n: U32) -> String:
  P.dc_rejstr(P.dc_entry_l(n))

def t_rejs(+n: U32) -> String:
  P.dc_rejstr(P.dc_entry_s(n))
