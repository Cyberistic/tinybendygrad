
#     `create_schedule` (`tinygrad/schedule/__init__.py:32-80`), and

#              `TinyELF` (`tinygrad/device.py:402`) and the renderer's C is
import Base
import ./../uop/ops.bend as O
import ./../LAWS/spec.bend as S
import ./../helpers.bend as H
import ./../renderer/cstyle.bend as C
import ./../codegen/__init__.bend as SCH
import ./ops_cpu.bend as CPU
import ./support/elf.bend as E
import ./../uop/fold.bend as F
import ./../codegen/late/linearizer.bend as LIN
import ./../renderer/kuconv.bend as KC
import ./../uop/weak.bend as WK
import ./../codegen/kernel.bend as KR
import ./../codegen/decomp/op.bend as DC

# THE PROGRAM. Upstream's `Compiled.runtime(obj)` (`tinygrad/device.py:402`)

type Prog is Data:
  Prog{name: String, src: String}

def Prog.name(p: Prog) -> String:
  match p:
    case Prog{name, src}: name

def Prog.src(p: Prog) -> String:
  match p:
    case Prog{name, src}: src

# `ClangRenderer.render(self, uops)` (`tinygrad/renderer/cstyle.py:268-278`) and
def program(name: String, kus: List<&2, C.KU>) -> Prog:
  Prog{name, C.render(C.dev_clang(), True{}, kus)}

# (`tinygrad/schedule/__init__.py:32-80`) IS THE PORT's `schedule()`
def schedule(ar: O.Arena, sink: U32) -> O.Found:
  SCH.linear(SCH.schedule(ar, sink))

# THE COMPILE. Upstream's `CPUProgram.__init__` step 1 (`ops_cpu.py:29-34`) is
def cc_argv(cc: String, arch: String) -> String:
  CPU.cpu.cc_argv_str(cc, arch)

def compile(src: String, argv: String) -> IO(String):
  do IO<String>:
    +elf : String <- IO.try(String, CPU.Cpu.compile(src, argv))
    IO.pure(String, elf)

# THE RELOCATION. Upstream's step 2 (`ops_cpu.py:34`) is
def relocate(+elf: String) -> String:
  +ehdr : E.Ehdr = E.Ehdr.at(elf, True{})
  +img : E.Img = E.jit_loader(E.elf_loader(elf, ehdr, True{}, 1, Nil{}), 0)
  E.Img.body(img)

# THE EXECUTION. Upstream's steps 3-7 (`ops_cpu.py:29-46`) and `__call__`
def exec(img: String, bufs: String, sizes: String) -> IO(String):
  do IO<String>:
    +out : String <- IO.try(String, CPU.Cpu.exec(img, bufs, sizes))
    IO.pure(String, out)

# `src[0]` -- upstream's `do_to_program` linearizes THE SINK (`codegen/__init__.py:456`),
type LateRep is Data:
  LateRep{old: U32, new: U32}

type Lt is Data:
  Lt{ar: O.Arena, rs: List<&2, LateRep>, fired: Bool, fx: F.Folded}

def Lt.ar(x: Lt) -> O.Arena: match x: case Lt{ar, rs, fired, fx}: ar
def Lt.rs(x: Lt) -> List<&2, LateRep>: match x: case Lt{ar, rs, fired, fx}: rs
def Lt.fired(x: Lt) -> Bool: match x: case Lt{ar, rs, fired, fx}: fired
def Lt.fx(x: Lt) -> F.Folded: match x: case Lt{ar, rs, fired, fx}: fx

# THE FOLD CONTINUES OVER THE NODES THE REBUILD MINTS.
def lt_fx(+ar: O.Arena, +fx: F.Folded) -> F.Folded:
  F.folded.from(ar, F.Folded.t(fx), O.Arena.next(F.Folded.ar(fx)))

def lt_new(+l: Lt, +fx: F.Folded) -> Lt:
  Lt{Lt.ar(l), Lt.rs(l), Lt.fired(l), lt_fx(Lt.ar(l), fx)}

type LtR is Data:
  LtR{ar: O.Arena, i: U32, fired: Bool}

def LtR.ar(x: LtR) -> O.Arena: match x: case LtR{ar, i, fired}: ar
def LtR.i(x: LtR) -> U32: match x: case LtR{ar, i, fired}: i
def LtR.fired(x: LtR) -> Bool: match x: case LtR{ar, i, fired}: fired

def lt_get.go(+k: U32, +rs: List<&2, LateRep>) -> U32:
  match rs:
    case Nil{}: k
    case LateRep{old, new} <> t: Bool.pick(U32, U32.is_eq(old, k), new, lt_get.go(k, t))

def lt_get(+rs: List<&2, LateRep>, +k: U32) -> U32: lt_get.go(k, rs)

def lt_srcs.go(+ss: List<&2, U32>, +rs: List<&2, LateRep>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}: acc
    case s <> t: lt_srcs.go(t, rs, List.append(&2, U32, acc, [lt_get(rs, s)]))

def lt_rebuild(+ar: O.Arena, +u: U32, +rs: List<&2, LateRep>) -> O.Found:
  O.UOp.new(ar, O.Arena.op(ar, u), lt_srcs.go(O.Arena.srcs(ar, u), rs, Nil{}),
            O.Arena.arg(ar, u), O.Arena.tag(ar, u))

# `decomp/op.py:116` adds the two `ADD -> MULACC` rules only `if Ops.MULACC in ops`,
def lt_is_mulacc(+tg: U32) -> Bool: Bool.or(U32.is_eq(tg, 14), U32.is_eq(tg, 15))

def lt_tab.go(+es: List<&2, O.PMEntry>, +acc: List<&2, O.PMEntry>) -> List<&2, O.PMEntry>:
  match es:
    case Nil{}: acc
    case e <> t:
      lt_tab.go(t, Bool.pick(List<&2, O.PMEntry>, lt_is_mulacc(O.PMEntry.tag(e)), acc,
                             List.append(&2, O.PMEntry, acc, [e])))

def lt_tab() -> List<&2, O.PMEntry>: lt_tab.go(O.PMEntrys.es(DC.dc_l_tab(False{})), Nil{})

def lt_rule(+ar: O.Arena, +u: U32, +fx: F.Folded) -> DC.Hit:
  DC.dc_l_scan(lt_tab(), fx, u, DC.miss(ar))

def lt_claimed.go(+op: O.Op, +es: List<&2, O.PMEntry>) -> Bool:
  match es:
    case Nil{}: False{}
    case e <> t:
      Bool.pick(Bool, O.op_in(O.PMEntry.ops(e), op), True{}, lt_claimed.go(op, t))

def lt_claimed(op: O.Op) -> Bool: lt_claimed.go(op, lt_tab())

def lt_put(+ar: O.Arena, +u: U32, +i: U32, +rs: List<&2, LateRep>, fired: Bool, +fx: F.Folded) -> Lt:
  Lt{ar, List.append(&2, LateRep, rs, [LateRep{u, i}]), fired, fx}

def lt_take(+h: DC.Hit, +u: U32, +rs: List<&2, LateRep>, +fx: F.Folded) -> Lt:
  +f = lt_rebuild(DC.Hit.ar(h), DC.Hit.i(h), rs)
  lt_put(O.Found.ar(f), u, O.Found.i(f), rs, True{}, fx)

def lt_keep(+u: U32, +ar: O.Arena, +rs: List<&2, LateRep>, fired: Bool, +fx: F.Folded) -> Lt:
  +f = lt_rebuild(ar, u, rs)
  lt_put(O.Found.ar(f), u, O.Found.i(f), rs, fired, fx)

def lt_hit(on: U32, +h: DC.Hit, +u: U32, +ar: O.Arena, +rs: List<&2, LateRep>, fired: Bool,
           +fx: F.Folded) -> Lt:
  match on:
    case 1: lt_take(h, u, rs, fx)
    case _: lt_keep(u, ar, rs, fired, fx)

def lt_pick(c: Bool, +u: U32, +ar: O.Arena, +rs: List<&2, LateRep>, fired: Bool,
            +fx: F.Folded) -> Lt:
  match c:
    case True{}:
      +h = lt_rule(ar, u, fx)
      lt_new(lt_hit(DC.Hit.on(h), h, u, ar, rs, fired, fx), fx)
    case False{}: lt_new(lt_keep(u, ar, rs, fired, fx), fx)

# `pm_split_ends` -- linearizer.py:88-99, and it is the SECOND half of upstream's
def se_rev.go(+xs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case x <> t: se_rev.go(t, List.append(&2, U32, [x], acc))

def se_wrap.go(+rs: List<&2, U32>, +ar: O.Arena, +b: U32) -> O.Found:
  match rs:
    case Nil{}: O.Found{ar, b}
    case r <> t:
      +f = O.UOp.end(ar, b, [r])
      se_wrap.go(t, O.Found.ar(f), O.Found.i(f))

def se_end(+u: U32, +ar: O.Arena, +rs: List<&2, LateRep>, +fx: F.Folded) -> Lt:
  +b = lt_get(rs, O.Arena.src0(ar, u))
  +f = se_wrap.go(se_rev.go(O.Arena.src_from(ar, u, 1), Nil{}), ar, b)
  lt_put(O.Found.ar(f), u, O.Found.i(f), rs, True{}, fx)

def lt_kind(isend: Bool, +u: U32, +ar: O.Arena, +rs: List<&2, LateRep>, fired: Bool,
            +fx: F.Folded) -> Lt:
  match isend:
    case True{}: lt_new(se_end(u, ar, rs, fx), fx)
    case False{}:
      +h = lt_rule(ar, u, fx)
      lt_new(lt_hit(DC.Hit.on(h), h, u, ar, rs, fired, fx), fx)

def lt_pick2(c: Bool, isend: Bool, +u: U32, +ar: O.Arena, +rs: List<&2, LateRep>, fired: Bool,
             +fx: F.Folded) -> Lt:
  match c:
    case True{}: lt_kind(isend, u, ar, rs, fired, fx)
    case False{}: lt_new(lt_keep(u, ar, rs, fired, fx), fx)

def lt_step(+u: U32, +st: Lt) -> Lt:
  +op = O.Arena.op(Lt.ar(st), u)
  lt_pick2(Bool.or(lt_claimed(op), O.eq_op(op, O.OpsEND{})), O.eq_op(op, O.OpsEND{}),
           u, Lt.ar(st), Lt.rs(st), Lt.fired(st), Lt.fx(st))

def lt_pass.go(+us: List<&2, U32>, st: Lt) -> Lt:
  match us:
    case Nil{}: st
    case u <> t: lt_pass.go(t, lt_step(u, st))

def lt_round.fin(root: U32, +st: Lt) -> LtR:
  +f = lt_rebuild(Lt.ar(st), root, Lt.rs(st))
  LtR{O.Found.ar(f), O.Found.i(f), Lt.fired(st)}

def lt_round(+ar: O.Arena, +root: U32) -> LtR:
  lt_round.fin(root, lt_pass.go(O.UOp.toposort(O.Arena.budget(ar), ar, root),
    Lt{ar, Nil{}, False{}, F.folded(ar)}))

def lt_r2.on(fired: Bool, +q: LtR) -> LtR:
  match fired:
    case True{}: lt_round(LtR.ar(q), LtR.i(q))
    case False{}: q

def lt_r2(+q: LtR) -> LtR:
  lt_r2.on(LtR.fired(q), q)

def late_apply(+ar: O.Arena, +root: U32) -> O.Found:
  +q = lt_r2(lt_r2(lt_r2(lt_round(ar, root))))
  O.Found{LtR.ar(q), LtR.i(q)}

# upstream `codegen/__init__.py:301` runs `symbolic_simple+pm_expand_broadcast+pm_add_loads`
def al_keep(none: Bool, +al: KR.Ker, +u: U32, +st: Lt) -> Lt:
  match none:
    case True{} : lt_keep(u, Lt.ar(st), Lt.rs(st), Lt.fired(st), Lt.fx(st))
    case False{}: lt_put(KR.Ker.ar(al), u, KR.Ker.at(al), Lt.rs(st), True{}, Lt.fx(st))

def al_subs.go(+rs: List<&2, LateRep>, +acc: List<&2, KR.Sub>) -> List<&2, KR.Sub>:
  match rs:
    case Nil{}: acc
    case LateRep{old, new} <> t: al_subs.go(t, List.append(&2, KR.Sub, acc, [KR.Sub{old, new}]))

def al_subs(+rs: List<&2, LateRep>) -> List<&2, KR.Sub>:
  al_subs.go(rs, Nil{})

# has already recorded. No recursion: the recursion `ops.py:876-880` reads as is `op -> all-srcs -> op`,
def al_src0_mem(+ar: O.Arena, +fm: List<&2, KR.Sub>, +u: U32) -> Bool:
  Bool.pick(Bool, U32.is_zero(O.Arena.nsrc(ar, u)), False{},
            KR.flag_get(fm, O.Arena.src0(ar, u)))

def al_bit(b: Bool) -> U32: Bool.pick(U32, b, 1, 0)

def al_step(+fx0: F.Folded, +u: U32, p: (Lt & List<&2, KR.Sub>)) -> (Lt & List<&2, KR.Sub>):
  (+st, +fm) = p
  +al = KR.pm_add_loads(fx0, Lt.ar(st), al_subs(Lt.rs(st)), fm, u)
  (al_keep(Bool.or(U32.is_zero(KR.Ker.at(al)), U32.is_eq(KR.Ker.at(al), u)), al, u, st),
   List.append(&2, KR.Sub, fm, [KR.Sub{u, al_bit(KR.mem_flag(O.Arena.op(Lt.ar(st), u),
                                                             al_src0_mem(Lt.ar(st), fm, u)))}]))

def al_pass.go(+fx0: F.Folded, +us: List<&2, U32>, p: (Lt & List<&2, KR.Sub>)) -> (Lt & List<&2, KR.Sub>):
  match us:
    case Nil{}: p
    case u <> t: al_pass.go(fx0, t, al_step(fx0, u, p))

def al_fin(p: (Lt & List<&2, KR.Sub>), +root: U32) -> O.Found:
  (+st, +fl) = p
  +q = lt_round.fin(root, st)
  O.Found{LtR.ar(q), LtR.i(q)}

def add_loads(+ar: O.Arena, +root: U32) -> O.Found:
  +fx = F.folded(ar)
  al_fin(al_pass.go(fx, O.UOp.toposort(O.Arena.budget(ar), ar, root),
                    (Lt{ar, Nil{}, False{}, fx}, Nil{})), root)

def body_low(+ar: O.Arena, +b: U32) -> O.Found:
  +w = WK.wk_commit(ar, b)
  +r = KR.lower_reduce_all(O.Found.ar(w), O.Found.i(w))
  +l = late_apply(O.Found.ar(r), O.Found.i(r))
  +z = KR.alloc_to_buf_all(O.Found.ar(l), O.Found.i(l))
  add_loads(O.Found.ar(z), O.Found.i(z))

# `linearizer.py:33` keys a node on `(run_count, len(u.ranges), priority, extra)`; with no `vms` the
def rg_ext.c(c: O.Const) -> U32:
  match c:
    case O.CInt{i}: H.lo32(i)
    case _: 1

def rg_ext.arg(arg: O.Arg) -> U32:
  match arg:
    case O.APy{c}: rg_ext.c(c)
    case _: 1

def rg_ext.n(fuel: Nat, +ar: O.Arena, +i: U32) -> U32:
  match fuel:
    case 0n: 1
    case 1n+p:
      Bool.pick(U32, O.eq_op(O.Arena.op(ar, i), O.OpsCAST{}),
                rg_ext.n(p, ar, O.Arena.src0(ar, i)), rg_ext.arg(O.Arena.arg(ar, i)))

def rg_ext.pick(z: Bool, v: U32) -> U32: Bool.pick(U32, z, 1, v)

def rg_ext(+ar: O.Arena, +r: U32) -> U32:
  +v = rg_ext.n(2n, ar, O.Arena.src0(ar, r))
  rg_ext.pick(U32.is_zero(v), v)

def vms_ends.go(+ar: O.Arena, +ns: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ns:
    case Nil{}: acc
    case n <> t: vms_ends.go(ar, t, Bool.pick(List<&2, U32>,
                   O.eq_op(O.Arena.op(ar, n), O.OpsEND{}), List.append(&2, U32, acc, [n]), acc))

def vms_ends(+ar: O.Arena, +lst: List<&2, U32>) -> List<&2, U32>:
  vms_ends.go(ar, lst, Nil{})

def vms_slices.go(+ar: O.Arena, +es: List<&2, U32>, +fuel: Nat,
                  +acc: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match es:
    case Nil{}: List.reverse(&2, List<&2, U32>, acc)
    case e <> t: vms_slices.go(ar, t, fuel, O.UOp.toposort(fuel, ar, e) <> acc)

def vms_slices(+ar: O.Arena, +es: List<&2, U32>, +fuel: Nat) -> List<&2, List<&2, U32>>:
  vms_slices.go(ar, es, fuel, Nil{})

def vms_reach.go(+es: List<&2, U32>, +ss: List<&2, List<&2, U32>>, +u: U32,
                 +acc: List<&2, U32>) -> List<&2, U32>:
  match es:
    case Nil{}: acc
    case e <> t:
      match ss:
        case Nil{}: acc
        case s <> st:
          vms_reach.go(t, st, u, Bool.pick(List<&2, U32>, F.mem_u32(s, u),
                         List.append(&2, U32, acc, [e]), acc))

def vms_reach(+ar: O.Arena, +es: List<&2, U32>, +u: U32, +fuel: Nat) -> List<&2, U32>:
  vms_reach.go(es, vms_slices(ar, es, fuel), u, Nil{})

def vms_cons.go(+ar: O.Arena, +ns: List<&2, U32>, +u: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match ns:
    case Nil{}: acc
    case v <> t: vms_cons.go(ar, t, u, Bool.pick(List<&2, U32>,
                   F.mem_u32(O.Arena.srcs(ar, v), u), List.append(&2, U32, acc, [v]), acc))

def vms_cons(+ar: O.Arena, +ns: List<&2, U32>, +u: U32) -> List<&2, U32>:
  vms_cons.go(ar, ns, u, Nil{})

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

def vms_isect(+ar: O.Arena, +es: List<&2, U32>, +cs: List<&2, U32>) -> List<&2, U32>:
  vms_isect.go(ar, es, cs, Nil{})

def vms_u.go(+ar: O.Arena, +es: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match es:
    case Nil{}: acc
    case e <> t: vms_u.go(ar, t, F.set_union(acc, O.Arena.src_from(ar, e, 1)))

def vms_u(+ar: O.Arena, +es: List<&2, U32>) -> List<&2, U32>:
  vms_u.go(ar, es, Nil{})

def vms_enc.go(+ar: O.Arena, +es: List<&2, U32>, +u: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match es:
    case Nil{}: acc
    case e <> t: vms_enc.go(ar, t, u, Bool.pick(List<&2, U32>,
        F.mem_u32(O.Arena.src_from(ar, e, 1), u), acc,
        F.set_union(acc, O.Arena.src_from(ar, e, 1))))

def vms_row.go(+ar: O.Arena, +rs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match rs:
    case Nil{}: acc
    case r <> t: vms_row.go(ar, t, List.append(&2, U32, acc, [U32.sub(rg_ext(ar, r), 1)]))

def vms_nd.go(+ar: O.Arena, +ns: List<&2, U32>, +acc: U32) -> U32:
  match ns:
    case Nil{}: acc
    case n <> t: vms_nd.go(ar, t, Bool.pick(U32, O.eq_op(O.Arena.op(ar, n), O.OpsEND{}),
                                          U32.add(acc, 1), acc))

def vms_nd(+ar: O.Arena, +ns: List<&2, U32>) -> U32:
  vms_nd.go(ar, ns, 0)

def vms_dep.slices(+es: List<&2, U32>, +ss: List<&2, List<&2, U32>>, +u: U32) -> U32:
  U32.from_nat(List.length(&2, U32, vms_reach.go(es, ss, u, Nil{})))

def vms_dep(+ar: O.Arena, +es: List<&2, U32>, +u: U32, +fuel: Nat) -> U32:
  vms_dep.slices(es, vms_slices(ar, es, fuel), u)

def vms_min(+a: U32, +b: U32) -> U32: Bool.pick(U32, U32.is_lt(a, b), a, b)

def vms_dmin.go(+ar: O.Arena, +es: List<&2, U32>, +ss: List<&2, List<&2, U32>>,
                +cs: List<&2, U32>, +fuel: Nat, acc: U32) -> U32:
  match cs:
    case Nil{}: acc
    case c <> t: vms_dmin.go(ar, es, ss, t, fuel, vms_min(acc, vms_dep.slices(es, ss, c)))

def vms_dmin(+ar: O.Arena, +es: List<&2, U32>, +ss: List<&2, List<&2, U32>>,
             +cs: List<&2, U32>, +d: U32, +fuel: Nat) -> U32:
  vms_dmin.go(ar, es, ss, cs, fuel, d)

def vms_tail.go(+ar: O.Arena, +es: List<&2, U32>, +ss: List<&2, List<&2, U32>>,
                +dm: U32, +nmax: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match es:
    case Nil{}: acc
    case e <> t:
      match ss:
        case Nil{}: acc
        case s <> st:
          vms_tail.go(ar, t, st, dm, nmax, Bool.pick(List<&2, U32>,
            Bool.not(U32.is_le(vms_nd(ar, s), U32.sub(nmax, dm))),
            List.append(&2, U32, acc, [e]), acc))

def vms_val(+ar: O.Arena, +es: List<&2, U32>, +ss: List<&2, List<&2, U32>>,
            +ns: List<&2, U32>, +u: U32, +fuel: Nat) -> List<&2, U32>:
  +cs = vms_cons(ar, ns, u)
  +dm = vms_dmin(ar, es, ss, cs, vms_dep.slices(es, ss, u), fuel)
  vms_u(ar, vms_tail.go(ar, es, ss, dm, U32.from_nat(List.length(&2, U32, es)), Nil{}))

def vms_rg(+ar: O.Arena, +es: List<&2, U32>, +ss: List<&2, List<&2, U32>>,
           +u: U32) -> List<&2, U32>:
  F.set_union(vms_enc.go(ar, vms_reach.go(es, ss, u, Nil{}), u, Nil{}), [u])

def vms_one2(isrg: Bool, +ar: O.Arena, +es: List<&2, U32>, +ss: List<&2, List<&2, U32>>,
             +ns: List<&2, U32>, +u: U32, +fuel: Nat) -> List<&2, U32>:
  +rs = Bool.pick(List<&2, U32>, isrg, vms_rg(ar, es, ss, u), vms_val(ar, es, ss, ns, u, fuel))
  List.concat(&2, U32, [[U32.from_nat(List.length(&2, U32, rs))], vms_row.go(ar, rs, Nil{})])

def vms.go(+ar: O.Arena, +es: List<&2, U32>, +ss: List<&2, List<&2, U32>>,
           +ns: List<&2, U32>, +lst: List<&2, U32>, +fuel: Nat,
           +acc: List<&2, U32>) -> List<&2, U32>:
  match lst:
    case Nil{}: acc
    case u <> t:
      vms.go(ar, es, ss, ns, t, fuel, List.append(&2, U32, acc,
        vms_one2(O.eq_op(O.Arena.op(ar, u), O.OpsRANGE{}), ar, es, ss, ns, u, fuel)))

def vms(+ar: O.Arena, +lst: List<&2, U32>) -> List<&2, U32>:
  +es = vms_ends(ar, lst)
  vms.go(ar, es, vms_slices(ar, es, O.Arena.budget(ar)), lst, lst, O.Arena.budget(ar), Nil{})

def body_kus(+ar: O.Arena, +k: U32) -> (O.Arena & List<&2, C.KU>):
  +l = body_low(ar, SCH.sc_src0(ar, k))
  +a2 = O.Found.ar(l)
  +b2 = O.Found.i(l)
  +lst = O.UOp.toposort(O.Arena.budget(a2), a2, b2)
  +lin = LIN.linearize(a2, lst, vms(a2, lst), b2)
  (a2, KC.kuconv.convert(F.folded(a2), lin))

def program.of(p: (O.Arena & List<&2, C.KU>), name: String) -> Prog:
  (ar, kus) = p
  program(name, kus)

def body_is_sink(+ar: O.Arena, +k: U32) -> Bool:
  O.eq_op(O.Arena.op(ar, SCH.sc_src0(ar, k)), O.OpsSINK{})

def kern_fb(zero: Bool, k: U32, fallback: U32) -> U32:
  match zero:
    case True{} : fallback
    case False{}: k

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

def kern_pick(+ar: O.Arena, +ks: List<&2, U32>, fallback: U32) -> U32:
  +k = kern_pick.go(ar, ks, 0)
  kern_fb(U32.is_zero(k), k, fallback)

def compile_sink(+ar: O.Arena, sink: U32) -> Prog:
  +lin = schedule(ar, sink)
  +ar2 = O.Found.ar(lin)
  program.of(body_kus(ar2, SCH.sc_src0(ar2, O.Found.i(lin))), "test")

# argument it packs (`ops_cpu.py:51, :61`), and those sizes are a property of the kernel's
type Kernel is Data:
  Kernel{src: String, sizes: String}

def Kernel.src(k: Kernel) -> String:
  match k:
    case Kernel{src, sizes}: src

def Kernel.sizes(k: Kernel) -> String:
  match k:
    case Kernel{src, sizes}: sizes

def kpa_is(a: C.KUArg) -> Bool:
  match a:
    case C.KAParam{slot, name, volatile_, bytes}: True{}
    case _: False{}

def kpa_slot(a: C.KUArg) -> U32:
  match a:
    case C.KAParam{slot, name, volatile_, bytes}: slot
    case _: 0

def kpa_bytes(a: C.KUArg) -> U32:
  match a:
    case C.KAParam{slot, name, volatile_, bytes}: bytes
    case _: 0

def kp_is(+k: C.KU) -> Bool: kpa_is(C.KU.arg(k))

def kp_slot(+k: C.KU) -> U32: kpa_slot(C.KU.arg(k))

def kp_bytes(+k: C.KU) -> U32: kpa_bytes(C.KU.arg(k))

def kp_n.step(yes: Bool, +acc: U32) -> U32:
  match yes:
    case True{}: U32.add(acc, 1)
    case False{}: acc

def kp_n.go(+ks: List<&2, C.KU>, acc: U32) -> U32:
  match ks:
    case Nil{}: acc
    case k <> t: kp_n.go(t, kp_n.step(kp_is(k), acc))

def kp_n(+ks: List<&2, C.KU>) -> U32: kp_n.go(ks, 0)

def kp_bytes_at.step(hit: Bool, +k: C.KU, +acc: U32) -> U32:
  match hit:
    case True{}: kp_bytes(k)
    case False{}: acc

def kp_bytes_at.go(+slot: U32, +ks: List<&2, C.KU>, acc: U32) -> U32:
  match ks:
    case Nil{}: acc
    case k <> t: kp_bytes_at.go(slot, t,
                   kp_bytes_at.step(Bool.and(kp_is(k), U32.is_eq(kp_slot(k), slot)), k, acc))

def kp_bytes_at(+slot: U32, +ks: List<&2, C.KU>) -> U32: kp_bytes_at.go(slot, ks, 0)

def kp_sizes_put(first: Bool, i: U32, +ks: List<&2, C.KU>, acc: String) -> String:
  String.concat([acc, Bool.pick(String, first, "", ","), U32.show(kp_bytes_at(i, ks))])

def kp_sizes.go(+n: Nat, +i: U32, +ks: List<&2, C.KU>, +acc: String) -> String:
  match n:
    case 0n: acc
    case 1n+p: kp_sizes.go(p, U32.add(i, 1), ks, kp_sizes_put(U32.is_zero(i), i, ks, acc))

# `4,24,...` -- one byte count per argument, comma separated, slot order.
def kp_sizes(+ks: List<&2, C.KU>) -> String:
  kp_sizes.go(U32.to_nat(kp_n(ks)), 0, ks, "")

def kernel.of2(+ar: O.Arena, +ks: List<&2, C.KU>) -> Kernel:
  Kernel{C.render(C.dev_clang(), True{}, ks), kp_sizes(ks)}

def kernel.of(p: (O.Arena & List<&2, C.KU>), name: String) -> Kernel:
  (ar, ks) = p
  kernel.of2(ar, ks)

def build_sink(+ar: O.Arena, sink: U32) -> Kernel:
  +lin = schedule(ar, sink)
  +ar2 = O.Found.ar(lin)
  kernel.of(body_kus(ar2, SCH.sc_src0(ar2, O.Found.i(lin))), "test")

# (`ops_cpu.py:23-62`): `cc` the C, relocate the object with the port's own `jit_loader`,
def run_kernel.exec(m: Result<&1, &1, U32 & String, String>, +k: Kernel,
                    +bufs: String) -> IO(Result<&1, &1, U32 & String, String>):
  match m:
    case Done{value}: CPU.Cpu.exec(relocate(value), bufs, Kernel.sizes(k))
    case Fail{(code, msg)}: IO.pure(Result<&1, &1, U32 & String, String>, Fail{(code, msg)})

def run_kernel(+k: Kernel, bufs: String, cc: String, arch: String) -> IO(Result<&1, &1, U32 & String, String>):
  IO.bind(Result<&1, &1, U32 & String, String>, Result<&1, &1, U32 & String, String>,
    CPU.Cpu.compile(Kernel.src(k), cc_argv(cc, CPU.cpu.arch_of(arch))), m => run_kernel.exec(m, k, bufs))
