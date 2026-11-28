# shaders/ripple-wgsl.bend -- THE RIPPLE, RENDERED TO WGSL BY THE PORT's OWN WGSL LANE.
#
#     bin/bend shaders/ripple-wgsl.bend > shaders/out/ripple.wgsl
#
# THE CHAIN AND EVERY MODE LIVE IN `shaders/wgsl-driver.bend` (THE RIPPLE AND THE CUBE
# SHARE IT); THIS FILE IS THE PROGRAM AND THE DRIVER'S ENTRY POINT.
#
# THE RESULT IS A `@compute` SHADER WITH `var<storage,read_write>` BINDINGS, WHICH IS WHAT
# A BROWSER'S WebGPU RUNS. THE PAGE IS `shaders/ripple.html`.

import Base
import ./wgsl-driver.bend as D
import ./ripple.bend as RP

def main() -> IO(Unit):
  do IO<Unit>:
    as : List<String> <- IO.args()
    +a : String = Maybe.default(&1, String, List.get(&1, String, as, 1n), "")
    IO.print(D.text(a, RP.rp_prog()))
