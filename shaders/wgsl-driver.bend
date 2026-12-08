# shaders/wgsl-driver.bend -- THE CHAIN FROM A PORT TENSOR PROGRAM TO WGSL, ONCE.
#
#     bin/bend shaders/ripple-wgsl.bend > shaders/out/ripple.wgsl
#     bin/bend shaders/cube-wgsl.bend   > shaders/out/cube.wgsl
#
# THE CHAIN IS THE SAME ONE THE WGSL HARNESS USES (`.agents/slop/wgslperf/wgslprof.bend`):
# `schedule` (upstream's `create_schedule`) -> `runtime/device.bend`'s `body_kus` (the
# lowering passes, the linearize and the ku conversion) -> `renderer/wgsl.bend`'s
# `render_kernel`. NOTHING HERE IS A COPY OF UPSTREAM's WGSL: THE TEXT IS THE PORT's.
#
# THE PROGRAM IS AN ARGUMENT, SO THE RIPPLE AND THE CUBE SHARE EVERY LINE OF THE CHAIN
# AND DIFFER ONLY IN THE TENSOR PROGRAM THEY HAND IT.
#
# THE MODES: `census` (THE KERNEL GRAPH's OPS), `scheduled` (THE SCHEDULED KERNEL's OPS),
# `dump` (EVERY OP AND THE OPS IT IS BUILT FROM) AND, WITH NO ARGUMENT, THE WGSL.

import Base
import ../tinybendygrad/renderer/wgsl.bend as V
import ../tinybendygrad/renderer/wgsl_walk.bend as W
import ../tinybendygrad/renderer/cstyle.bend as C
import ../tinybendygrad/codegen/__init__.bend as SCH
import ../tinybendygrad/codegen/rangeify.bend as RNG
import ../tinybendygrad/runtime/device.bend as DEV
import ../tinybendygrad/uop/ops.bend as O
import ../tinybendygrad/uop/render.bend as R
import ./ku2r.bend as K2

# `Scan{sz, half}`: `sz` IS `@workgroup_size` AND `half` IS THE `enable f16;` LINE. THESE
# KERNELS ARE float32 THROUGHOUT, SO f16 STAYS OFF.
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

# THE KERNEL GRAPH AND THE SCHEDULE, FOR A GIVEN PROGRAM. THE PROGRAM'S OWN SINK IS
# WRAPPED IN A SINK FIRST, SO A PROGRAM THAT ALREADY ENDS IN ONE IS WRAPPED TWICE -- AND
# `rr_kernel_graph` READS THE OUTER ONE, WHICH IS THE SAME GRAPH.
def graph_of(+st: O.Found) -> O.Found:
  +sk = O.UOp.new(O.Found.ar(st), O.OpsSINK{}, [O.Found.i(st)], O.ANone{}, O.TNone{})
  RNG.rr_kernel_graph(O.Found.ar(sk), O.Found.i(sk))

def lin_of(+kg: O.Found) -> SCH.Lin:
  SCH.schedule(O.Found.ar(kg), O.Found.i(kg))

# THE WGSL TEXT.
def render_of(+st: O.Found) -> String:
  +kg = graph_of(st)
  +lin = lin_of(kg)
  all(go(SCH.lin_kernels(lin), (SCH.lin_ar(lin), Nil{}), 0))

# THE KERNEL GRAPH's OP CENSUS: WHAT THE PROGRAM IS, AS OPS.
def census.go(+ar: O.Arena, +ns: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ns:
    case Nil{}: acc
    case n <> t:
      +op = O.Ops.name.of(O.Node.op(O.Arena.node(ar, n)))
      census.go(ar, t, List.append(&2, String, acc, [op]))

def census_of(+ar: O.Arena, +root: U32) -> String:
  String.join(census.go(ar, O.UOp.toposort(O.Arena.budget(ar), ar, root), Nil{}), " ")

# THE SCHEDULED KERNEL's OP CENSUS: WHAT THE PORT's OWN SCHEDULER PRODUCED, AS OPS. THIS
# IS THE STAGE UPSTREAM's `kg0_0_census` ANSWERS, SO THE TWO ARE THE SAME QUESTION.
def scensus.go(+ar: O.Arena, +ks: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ks:
    case Nil{}: acc
    case k <> t:
      scensus.go(ar, t, List.append(&2, String, acc, [census_of(ar, k)]))

def scheduled_of(+kg: O.Found, +lin: SCH.Lin) -> String:
  String.join(scensus.go(SCH.lin_ar(lin), SCH.lin_kernels(lin), Nil{}), "\n")

# THE DUMP: EVERY OP AND THE OPS IT IS BUILT FROM. A CENSUS SAYS HOW MANY; THE DUMP
# SAYS WHY, AND THE DUMPS OF THE PORT AND OF UPSTREAM LINE UP ROW FOR ROW.
def ids_str.go(+xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t: ids_str.go(t, List.append(&2, String, acc, [U32.show(x)]))

# A CONST's ARG IS ITS VALUE (`APy{v}`), SO THE DUMP SHOWS THE NUMBER AND NOT JUST THE
# OP: "TRUNCMOD(ADD=...,16)" SAYS WHAT THE MODULO IS. A RANGE's AXIS IDS ARE IN ITS
# `ARange{ids, at}` ARG, AND THE IDS SAY WHICH AXIS THE RANGE IS.
def dump_val.of(v: O.Arg) -> String:
  match v:
    case O.APy{c}: String.concat(["=", R.const_repr(c)])
    case O.ARange{ids, at}: String.concat(["@", String.join(ids_str.go(ids, Nil{}), ".")])
    case _: ""

def dump_val(+ar: O.Arena, +n: U32) -> String:
  dump_val.of(O.Node.arg(O.Arena.node(ar, n)))

# THE SRCs ARE PRINTED AS THEIR ARENA INDEX, SO A CONST's VALUE CAN BE LOOKED UP: THE
# DUMP IS A GRAPH, NOT A LIST OF NAMES.
def dump_srcs.go(+ar: O.Arena, +xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t:
      dump_srcs.go(ar, t, List.append(&2, String, acc, [String.concat(["#", U32.show(x)])]))

def dump_line(+ar: O.Arena, +n: U32) -> String:
  String.concat(["#", U32.show(n), " ", O.Ops.name.of(O.Node.op(O.Arena.node(ar, n))), dump_val(ar, n), "(",
    String.join(dump_srcs.go(ar, O.Node.src(O.Arena.node(ar, n)), Nil{}), ","), ")"])

def dump.go(+ar: O.Arena, +ns: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ns:
    case Nil{}: acc
    case n <> t:
      +line = dump_line(ar, n)
      dump.go(ar, t, List.append(&2, String, acc, [line]))

def dump_kernel.go(+ar: O.Arena, +ks: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ks:
    case Nil{}: acc
    case k <> t:
      dump_kernel.go(ar, t, List.append(&2, String, acc,
        [String.join(dump.go(ar, O.UOp.toposort(O.Arena.budget(ar), ar, k), Nil{}), "\n")]))

def dump_of(+lin: SCH.Lin) -> String:
  String.join(dump_kernel.go(SCH.lin_ar(lin), SCH.lin_kernels(lin), Nil{}), "\n")

# THE MODES, AND A MATCH MAY NOT SCRUTINISE A COMPUTED VALUE, SO EACH FLAG IS A PARAMETER
# OF A DEF OF ITS OWN.
def text3.of(dump: Bool, +kg: O.Found, +lin: SCH.Lin) -> String:
  match dump:
    case True{}: dump_of(lin)
    case False{}: render_of(kg)

def text2.of(scheduled: Bool, dump: Bool, +kg: O.Found, +lin: SCH.Lin) -> String:
  match scheduled:
    case True{}: scheduled_of(kg, lin)
    case False{}: text3.of(dump, kg, lin)

def text.of(census: Bool, scheduled: Bool, dump: Bool, +kg: O.Found, +lin: SCH.Lin) -> String:
  match census:
    case True{}: census_of(O.Found.ar(kg), O.Found.i(kg))
    case False{}: text2.of(scheduled, dump, kg, lin)

def text(+mode: String, +st: O.Found) -> String:
  +kg = graph_of(st)
  +lin = lin_of(kg)
  text.of(String.eq(mode, "census"), String.eq(mode, "scheduled"), String.eq(mode, "dump"), kg, lin)
