# gates/fixtures/transcendental.bend -- the arena and the window builders
# `tinybendygrad/codegen/decomp/transcendental.bend` is measured on, moved out of
# the port. The port keeps the port itself; these builders read it through `P.`.
#
# `gates/transcendental-gate.bend` drives them.

import Base
import ./../../tinybendygrad/codegen/decomp/transcendental.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/uop/ops.bend as O

# ONE ARENA, ONE PARAM "d" AND ONE PARAM "x", THEN THE CONSTANTS THE WINDOWS
# INDEX. The slots are the row tags' trailing number.
def t_fixtures() -> O.Arena:
  +a = O.Arena.empty()
  +d = O.UOp.new(a, O.OpsPARAM{}, Nil{}, O.AParam{P.txp.range(S.single(), 0, 100, "d")}, O.TNone{})
  +x = O.UOp.new(O.Found.ar(d), O.OpsPARAM{}, Nil{}, O.AParam{P.txp.range(S.single(), H.i32_neg(1), 1, "x")}, O.TNone{})
  +c3 = P.tx_ci(O.Found.ar(x), 3)
  +cm2 = P.tx_ci(O.Found.ar(c3), H.i32_neg(2))
  +cm2f = P.tx_cf(O.Found.ar(cm2), F32.neg(2.0))
  +c1 = P.tx_ci(O.Found.ar(cm2f), 1)
  +c2 = P.tx_ci(O.Found.ar(c1), 2)
  +c2f = P.tx_cf(O.Found.ar(c2), 2.0)
  O.Found.ar(c2f)

def t_d() -> U32: 1
def t_x() -> U32: 2
def t_c3() -> U32: 3
def t_cm2() -> U32: 4
def t_cm2f() -> U32: 5
def t_c1() -> U32: 6
def t_c2() -> U32: 7
def t_c2f() -> U32: 8

def w_rintk() -> O.Arena:
  O.Found.ar(P.rintk(t_fixtures(), t_d(), S.single()))

def w_pow2if() -> O.Arena:
  O.Found.ar(P.pow2if(t_fixtures(), t_c3(), S.single()))

def w_ilogb() -> O.Arena:
  O.Found.ar(P.ilogb2k(t_fixtures(), t_d(), S.single()))

def w_ldexp3() -> O.Arena:
  O.Found.ar(P.ldexp3k(t_fixtures(), t_d(), t_cm2f(), S.single()))

def w_ldexp2() -> O.Arena:
  O.Found.ar(P.ldexp2k(t_fixtures(), t_d(), t_cm2(), S.single()))

def w_frexp() -> O.Arena:
  P.Frexp.ar(P.frexp(t_fixtures(), t_d(), S.single(), S.uint32()))

def w_cw() -> O.Arena:
  P.Red.ar(P.cody_waite_reduction(t_fixtures(), t_d(), S.single()))

def w_ph() -> O.Arena:
  P.Red.ar(P.payne_hanek_reduction(t_fixtures(), t_d(), S.single(), True{}, S.single()))

def w_sp() -> O.Arena:
  O.Found.ar(P.sin_poly(t_fixtures(), t_d(), False{}))

def w_sps() -> O.Arena:
  O.Found.ar(P.sin_poly_small(t_fixtures(), t_x(), t_c1(), False{}))

def w_spl() -> O.Arena:
  O.Found.ar(P.sin_poly_large(t_fixtures(), t_x(), t_c2(), False{}))

def w_xsinf() -> O.Arena:
  O.Found.ar(P.xsin(t_fixtures(), t_d(), S.single(), False{}, True{}, 30.0))

def w_xsin() -> O.Arena:
  O.Found.ar(P.xsin(t_fixtures(), t_d(), S.single(), False{}, False{}, 30.0))

def w_xexp2() -> O.Arena:
  O.Found.ar(P.xexp2(t_fixtures(), t_d(), False{}))

def w_xlog2() -> O.Arena:
  O.Found.ar(P.xlog2(t_fixtures(), t_d(), False{}))

def w_xpow() -> O.Arena:
  O.Found.ar(P.xpow(t_fixtures(), t_d(), t_c2f(), S.single()))

def w_xsin7() -> O.Arena:
  O.Found.ar(P.xsin(t_fixtures(), t_d(), S.single(), False{}, False{}, 7.0))
