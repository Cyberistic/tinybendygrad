# gates/fixtures/ops_python.bend -- the instrument moved out of `tinybendygrad/runtime/ops_python.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/ops_python.bend as P
import ./../../tinybendygrad/base.bend as F
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/dtype.bend as D
import ./../../tinybendygrad/uop/ops.bend as O
import ./../../tinybendygrad/uop/symbolic.bend as SY

def bytes.fin(+ok: Bool, +live: Bool, acc: List<U32>) -> (Bool & List<U32>):
  match live:
    case True{}: (False{}, acc)
    case False{}: (ok, acc)

def bytes.acc(+ok: Bool, +c: U32, +pend: U32, acc: List<U32>) -> List<U32>:
  match ok:
    case True{}: U32.add(U32.mul(P.hexdig_val(pend), 16), P.hexdig_val(c)) <> acc
    case False{}: acc

def Prog.chars1(cs: List<&2, Char>, acc: List<&1, Char>) -> List<&1, Char>:
  match cs:
    case Nil{}: acc
    case h <> t: Prog.chars1(t, h <> acc)

def Prog.bytes1(cs: List<&1, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}: acc
    case h <> t: Prog.bytes1(t, h <> acc)

def bytes.go(cs: List<Char>, acc: List<U32>, +ok: Bool, +pend: U32, +live: Bool) ->
  (Bool & List<U32>):
  match cs live:
    case Nil{} _: bytes.fin(ok, live, acc)
    case h <> t True{}:
      +c = Char.to_u32(h)
      +k = P.hexdig_ok(c)
      bytes.go(t, bytes.acc(k, c, pend, acc), Bool.and(ok, k), 0, False{})
    case h <> t False{}:
      bytes.go(t, acc, ok, Char.to_u32(h), True{})

def bytes_of(cs: List<Char>) -> (Bool & List<U32>):
  bytes.go(cs, Nil{}, True{}, 0, False{})

def opname(op: O.Op) -> String:
  match op:
    case O.OpsBACKEDGE{}: "BACKEDGE"
    case O.OpsEND{}: "END"
    case O.OpsRANGE{}: "RANGE"
    case O.OpsINDEX{}: "INDEX"
    case O.OpsSHRINK{}: "SHRINK"
    case O.OpsLOAD{}: "LOAD"
    case O.OpsSTORE{}: "STORE"
    case O.OpsSTACK{}: "STACK"
    case O.OpsPARAM{}: "PARAM"
    case O.OpsCAST{}: "CAST"
    case O.OpsCONST{}: "CONST"
    case O.OpsSHL{}: "SHL"
    case O.OpsADD{}: "ADD"
    case O.OpsSINK{}: "SINK"
    case _: "?"

def opname.of(+u: P.Uop) -> String: opname(P.Uop.op(u))

def Prog.store.sb.f.s0(+s0: P.Elem, +fs: List<&2, P.Buf>, +us: List<&2, P.Uop>, +mk: List<&2, Bool>,
  +u: P.Uop) -> P.Sb:
  P.Prog.store.sb.f.mk(P.Buf.at(fs, P.Elem.buf(s0)), s0, us, mk, u)

def Prog.store.lane.s(+ms: List<&2, List<&2, U32>>, +s: P.Sb, +j: U32,
  av: Array<P.Elem> & P.Elem) -> Array<P.Elem> & List<&2, List<&2, U32>>:
  match av:
    case (a1, e): (a1, P.Prog.store.go(ms, P.Prog.store.lane.at(ms, s, j, e), P.Prog.store.open(s, j)))

def Core.tid(+c: P.Core) -> U32:
  match c:
    case P.Core{tid, d0, d1, d2, din, threads}: tid

def Core.din(+c: P.Core) -> U32:
  match c:
    case P.Core{tid, d0, d1, d2, din, threads}: din

def Core.threads(+c: P.Core) -> U32:
  match c:
    case P.Core{tid, d0, d1, d2, din, threads}: threads

def METAL_CORE(din: U32) -> P.Core: P.Core{P.CORES_METAL(), 8, 8, 8, din, 32}

def core_find(+cs: List<&2, P.Core>, +tid: U32, +din: U32, +th: U32) -> Maybe<&2, P.Core>:
  match cs:
    case Nil{}: None{}
    case c <> t: Bool.pick(Maybe<&2, P.Core>,
      Bool.and(U32.is_eq(Core.tid(c), tid),
        Bool.and(U32.is_eq(Core.din(c), din), U32.is_eq(Core.threads(c), th))),
      Some{c}, core_find(t, tid, din, th))

def core_found(+m: Maybe<&2, P.Core>) -> Bool:
  match m:
    case Some{c}: True{}
    case None{}: False{}

def core_tid_of(+m: Maybe<&2, P.Core>) -> U32:
  match m:
    case Some{c}: Core.tid(c)
    case None{}: 0
