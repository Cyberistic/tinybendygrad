# shaders/cube-wgsl.bend -- THE ROTATING CUBE, RENDERED TO WGSL BY THE PORT's OWN WGSL
# LANE.
#
#     bin/bend shaders/cube-wgsl.bend > shaders/out/cube.wgsl
#
# THE CHAIN AND EVERY MODE LIVE IN `shaders/wgsl-driver.bend` (THE RIPPLE AND THE CUBE
# SHARE IT); THIS FILE IS THE PROGRAM AND THE DRIVER'S ENTRY POINT.
#
# THE RESULT IS A `@compute` SHADER WITH THREE `var<storage,read_write>` BINDINGS -- THE
# IMAGE, THE COSINE AND THE SINE OF THE TURN -- WHICH IS WHAT A BROWSER'S WebGPU RUNS. THE
# PAGE IS `shaders/cube.html`.

import Base
import ./wgsl-driver.bend as D
import ./cube.bend as CU

def main() -> IO(Unit):
  do IO<Unit>:
    as : List<String> <- IO.args()
    +a : String = Maybe.default(&1, String, List.get(&1, String, as, 1n), "")
    IO.print(D.text(a, CU.cube_prog()))
