# gates/fixtures/device.bend -- the instrument moved out of `tinybendygrad/runtime/device.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import elf.bend as T
import ./../../tinybendygrad/runtime/device.bend as P
import ./../../tinybendygrad/uop/ops.bend as O
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/renderer/cstyle.bend as C
import ./../../tinybendygrad/codegen/__init__.bend as SCH
import ./../../tinybendygrad/runtime/ops_cpu.bend as CPU
import ./../../tinybendygrad/runtime/support/elf.bend as E
import ./../../tinybendygrad/uop/fold.bend as F
import ./../../tinybendygrad/codegen/late/linearizer.bend as LIN
import ./../../tinybendygrad/renderer/kuconv.bend as KC
import ./../../tinybendygrad/uop/weak.bend as WK
import ./../../tinybendygrad/codegen/kernel.bend as KR
import ./../../tinybendygrad/codegen/decomp/op.bend as DC

def schedule(ar: O.Arena, sink: U32) -> O.Found:
  SCH.linear(SCH.schedule(ar, sink))

def relocate(+elf: String) -> String:
  +ehdr : E.Ehdr = E.Ehdr.at(elf, True{})
  +img : E.Img = T.jit_loader(T.elf_loader(elf, ehdr, True{}, 1, Nil{}), 0)
  T.Img.body(img)

def vms_all.go(+ar: O.Arena, +cs: List<&2, U32>, +e: U32, ok: Bool) -> Bool:
  match cs:
    case Nil{}: ok
    case c <> t: vms_all.go(ar, t, e, Bool.and(ok,
                   F.mem_u32(O.UOp.toposort(O.Arena.budget(ar), ar, c), e)))

def vms_isect.go(+ar: O.Arena, +es: List<&2, U32>, +cs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match es:
    case Nil{}: acc
    case e <> t: vms_isect.go(ar, t, cs, Bool.pick(List<&2, U32>,
                   vms_all.go(ar, cs, e, True{}), List.append(&2, U32, acc, [e]), acc))

def body_is_sink(+ar: O.Arena, +k: U32) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(ar, SCH.sc_src0(ar, k))), O.OpsSINK{})

def kern_pick.zero(hit: Bool, k: U32, acc: U32) -> U32:
  match hit:
    case True{} : k
    case False{}: acc

def kern_pick.one(hit: Bool, k: U32, acc: U32) -> U32:
  match acc:
    case 0: kern_pick.zero(hit, k, acc)
    case _: acc

def kern_pick.go(+ar: O.Arena, +xs: List<&2, U32>, acc: U32) -> U32:
  match xs:
    case Nil{}: acc
    case k <> t: kern_pick.go(ar, t, kern_pick.one(body_is_sink(ar, k), k, acc))

def Kernel.sizes(k: P.Kernel) -> String:
  match k:
    case P.Kernel{src, sizes}: sizes

def build_sink(+ar: O.Arena, sink: U32) -> P.Kernel:
  +lin = schedule(ar, sink)
  +ar2 = O.Found.ar(lin)
  P.kernel.of(P.body_kus(ar2, SCH.sc_src0(ar2, O.Found.i(lin))), "test")

def run_kernel.exec(m: Result<&1, &1, U32 & String, String>, +k: P.Kernel,
                    +bufs: String) -> IO(Result<&1, &1, U32 & String, String>):
  match m:
    case Done{value}: CPU.Cpu.exec(relocate(value), bufs, Kernel.sizes(k))
    case Fail{(code, msg)}: IO.pure(Result<&1, &1, U32 & String, String>, Fail{(code, msg)})

def run_kernel(+k: P.Kernel, bufs: String, cc: String, arch: String) -> IO(Result<&1, &1, U32 & String, String>):
  match k:
    case P.Kernel{src, _sizes}:
      IO.bind(Result<&1, &1, U32 & String, String>, Result<&1, &1, U32 & String, String>,
        CPU.Cpu.compile(src, CPU.cpu.cc_argv_str(cc, CPU.cpu.arch_of(arch))), m => run_kernel.exec(m, k, bufs))
