# gates/fixtures/elementwise.bend -- the three rows `tinybendygrad/mixin/elementwise.bend`
# is measured on, moved out of the port. The port keeps `ew_sig`, `ew_log`,
# `ew_log10`, `ew_exp` and the `g_*` builders; these rows read them through `P.`.
#
# `gates/ew-explog.bend` drives them.

import Base
import ./../../tinybendygrad/mixin/elementwise.bend as P

def t_log() -> IO(Unit): P.ew_sig("ew_log", P.ew_log(P.g_i32()))

def t_log10() -> IO(Unit): P.ew_sig("ew_log10", P.ew_log10(P.g_i32()))

def t_exp() -> IO(Unit): P.ew_sig("ew_exp", P.ew_exp(P.g_i32()))
