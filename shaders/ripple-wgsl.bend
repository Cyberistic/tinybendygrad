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

# THE KERNEL GRAPH's OP CENSUS: WHAT THE RIPPLE IS, AS OPS.
def census.go(+ar: O.Arena, +ns: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ns:
    case Nil{}: acc
    case n <> t:
      +op = O.Ops.name.of(O.Arena.op(ar, n))
      census.go(ar, t, List.append(&2, String, acc, [op]))

def census(+ar: O.Arena, +root: U32) -> String:
  String.join(census.go(ar, O.UOp.toposort(O.Arena.budget(ar), ar, root), Nil{}), " ")

def ripple_census() -> String:
  +k = RP.rp_prog()
  +sk = O.UOp.sink(O.Found.ar(k), [O.Found.i(k)])
  +kg = RNG.rr_kernel_graph(O.Found.ar(sk), O.Found.i(sk))
  census(O.Found.ar(kg), O.Found.i(kg))

# THE SCHEDULED KERNEL's OP CENSUS: WHAT THE PORT's OWN SCHEDULER PRODUCED, AS OPS. THIS
# IS THE STAGE UPSTREAM's `kg0_0_census` ANSWERS, SO THE TWO ARE THE SAME QUESTION.
def scensus.go(+ar: O.Arena, +ks: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ks:
    case Nil{}: acc
    case k <> t:
      scensus.go(ar, t, List.append(&2, String, acc, [census(ar, k)]))

def scheduled_census() -> String:
  +k = RP.rp_prog()
  +sk = O.UOp.sink(O.Found.ar(k), [O.Found.i(k)])
  +kg = RNG.rr_kernel_graph(O.Found.ar(sk), O.Found.i(sk))
  +lin = SCH.schedule(O.Found.ar(kg), O.Found.i(kg))
  String.join(scensus.go(SCH.lin_ar(lin), SCH.lin_kernels(lin), Nil{}), "\n")

# `census` PRINTS THE KERNEL GRAPH's OPS AND NOTHING ELSE, SO THE WGSL FILE STAYS A WGSL
# FILE: `bin/bend shaders/ripple-wgsl.bend census`. `scheduled` PRINTS THE SCHEDULED
# KERNEL's OPS: `bin/bend shaders/ripple-wgsl.bend scheduled`.
# A `match` HEADS A DEF BODY AND NOT A TERM, AND IT CANNOT SCRUTINISE A COMPUTED VALUE, SO
# BOTH ARE DEFS.
def main_text2.of(scheduled: Bool) -> String:
  match scheduled:
    case True{}: scheduled_census()
    case False{}: ripple_wgsl()

def main_text.of(census: Bool, scheduled: Bool) -> String:
  match census:
    case True{}: ripple_census()
    case False{}: main_text2.of(scheduled)

def main_text(+a: String) -> String:
  main_text.of(String.eq(a, "census"), String.eq(a, "scheduled"))

def main() -> IO(Unit):
  do IO<Unit>:
    as : List<String> <- IO.args()
    +a : String = Maybe.default(&1, String, List.get(&1, String, as, 1n), "")
    IO.print(main_text(a))
