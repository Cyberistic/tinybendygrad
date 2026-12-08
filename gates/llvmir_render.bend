# gates/llvmir_render.bend -- THE GATE DRIVER for `tinybendygrad/renderer/llvmir.bend`.
#
# THE ROWS ARE THE PORT'S OWN `r_*` GROUP BUILDERS; THIS FILE IS THE `main` THE FIXTURE
# SWEEP DELETED. `530b71d31` ("2,165 fixture defs ... leave port source") removed
# `r_lab()` and `main()` from `llvmir.bend` and wrote no driver, so
# `gates/llvmir_render-gate.py` ran a file with NO `main`: `bend` answered "no main to
# run", the interpreted lane failed, and the gate could only be REFUSED. The rows are
# pure consumers -- they call the port's defs and define nothing the port needs.

import Base
import ./../tinybendygrad/renderer/llvmir.bend as L

# `lab` -- llvmir.py:73's label rule, ONE row per shape the port's `lab` years for.
def r_lab() -> String:
  String.concat([L.rd("lab %v0", L.lab("%v0")), L.rd("lab %data0", L.lab("%data0")),
    L.rd("lab %reg_12", L.lab("%reg_12")), L.rd("lab %local_2", L.lab("%local_2")),
    L.rd("lab %v99", L.lab("%v99"))])

# ONE print for the WHOLE table, so `IO.print`'s own newline is the only frame and
# the oracle's single trailing "\n" is its match.
def main() -> IO(Unit):
  do IO<Unit>:
    IO.print(String.concat([r_lab(), L.r_lts(), L.r_pris(), L.r_ivs(), L.r_lc1s(), L.r_rss(),
      L.r_cnts(), L.r_br1s(), L.r_br2s(), L.r_br34s(), L.r_br5s(), L.r_br678s(),
      L.r_brRBs(), L.r_brIBs(), L.r_amds(), L.r_rfns(), L.r_ftrs(), L.r_rdnas()]))
