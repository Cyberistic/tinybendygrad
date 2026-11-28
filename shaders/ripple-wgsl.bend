# shaders/ripple-wgsl.bend -- THE RIPPLE, RENDERED TO WGSL BY THE PORT's OWN WGSL LANE.
#
#     bin/bend shaders/ripple-wgsl.bend > shaders/out/ripple.wgsl
#
# THE CHAIN IS THE SAME ONE THE WGSL HARNESS USES (`.agents/slop/wgslperf/wgslprof.bend`):
# `schedule` (upstream's `create_schedule`) -> `runtime/device.bend`'s `body_kus` (the
# lowering passes, the linearize and the ku conversion) -> `renderer/wgsl.bend`'s
# `render_kernel`. NOTHING HERE IS A COPY OF UPSTREAM's WGSL: the TEXT IS THE PORT's.
#
# THE RESULT IS A `@compute` SHADER WITH `var<storage,read_write>` BINDINGS, WHICH IS WHAT
# A BROWSER'S WebGPU RUNS. THE PAGE IS `shaders/out/ripple.html`.

import Base
import ../tinybendygrad/renderer/wgsl.bend as V
import ../tinybendygrad/renderer/wgsl_walk.bend as W
import ../tinybendygrad/renderer/cstyle.bend as C
import ../tinybendygrad/schedule/__init__.bend as SCH
import ../tinybendygrad/schedule/rangeify.bend as RG
import ../tinybendygrad/schedule/rangify.bend as RNG
import ../tinybendygrad/runtime/device.bend as DEV
import ../tinybendygrad/uop/ops.bend as O
import ./ripple-ku2r.bend as K2
import ./ripple.bend as RP

# `Scan{sz, half}`: `sz` IS `@workgroup_size` AND `half` IS THE `enable f16;` LINE. THIS
# KERNEL IS float32 THROUGHOUT, SO f16 STAYS OFF.
def scan1() -> V.Scan: V.Scan{[1], False{}}

def emit(p: (O.Arena & List<&2, C.KU>), +i: U32, +acc: List<&2, String>) -> (O.Arena & List<&2, String>):
  (+ar, +ks) = p
  +w = W.walk(K2.ku2r_l(ks))
  (ar, List.append(&2, String, acc,
        [String.concat([V.render_kernel(W.Wk.nm(w), W.Wk.body(w), W.Wk.bufs(w), scan1())])]))

def step(p: (O.Arena & List<&2, String>), +k: U32, +i: U32) -> (O.Arena & List<&2, String>):
  (+ar, +acc) = p
  emit(DEV.body_kus(ar, k), i, acc)

def go(+ks: List<&2, U32>, p: (O.Arena & List<&2, String>), +i: U32) -> (O.Arena & List<&2, String>):
  match ks:
    case Nil{}: p
    case k <> t: go(t, step(p, k, i), U32.add(i, 1))

def all(p: (O.Arena & List<&2, String>)) -> String:
  (ar, acc) = p
  String.join(acc, "\n")

def ripple_wgsl() -> String:
  +k = RP.rp_prog()
  +sk = O.UOp.sink(O.Found.ar(k), [O.Found.i(k)])
  +kg = RNG.rr_kernel_graph(O.Found.ar(sk), O.Found.i(sk))
  +lin = SCH.schedule(O.Found.ar(kg), O.Found.i(kg))
  +ks = SCH.lin_kernels(lin)
  all(go(ks, (SCH.lin_ar(lin), Nil{}), 0))

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print(ripple_wgsl())
