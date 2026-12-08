import Base
import ./../tinybendygrad/mixin/elementwise.bend as E
import ./fixtures/elementwise.bend as EF

# The GATE DRIVER for `log`, `log10` and `exp`. It calls the rows moved to
# `gates/fixtures/elementwise.bend`, which read the port's own `ew_log`/`ew_log10`/`ew_exp`.
def main() -> IO(Unit):
  do IO<Unit>:
    a : Unit <- EF.t_log()
    b : Unit <- EF.t_log10()
    EF.t_exp()
