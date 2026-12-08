# opseven.bend -- the `Ops` the graph corpus never reaches, MINted so they can be compared.
#
#   .venv/bin/python gates/opseven-gate.py
#
# WHY A DRIVER THAT CONSTRUCTS, AND NOT A CENSUS THAT WAITS. The corpus reaches most of
# `tinybendygrad/uop/ops.bend`'s `type Op is Data:` block and never these: REWRITE_ERROR,
# PYLITERAL, SOURCE, EXTERN, NATIVE, PROGRAM. NOTHING in this tree can say whether the
# port's answers for them are right until they are BUILT. Every row below is a node this
# file MINTS, and every one has a CPython counterpart built from the same construction
# site. `gates/opseven-gate.py`'s ROWS are the other half of that contract; this file
# emits one `row` and one `sp_` row per fixture.
#
# THE RE-VENDOR MOVED THIS SET, AND IT SHRANK RATHER THAN GREW. `Ops.CUSTOM`,
# `Ops.CUSTOMI` and `Ops.INS` were DELETED by upstream `68c6ee237`: a format-string /
# inline predicate is a NATIVE (`NativeInfo{code, fmt}`, `uir.py:48`) and an instruction
# is a CALL on a NATIVE body (`UOp.ins`, ops.py:588). `Ops.CUSTOM_FUNCTION` was folded
# into the SAME NATIVE. `Ops.EXTERN` arrived carrying a `ParamArg` (`uir.py:47`). So the
# three `custom_*`/`customi_*`/`ins_*` fixture pairs are gone and `extern`/`native_*`
# replace them; the row NAMES in `gates/opseven-gate.py` must move with this file.
#
# WHAT IS PRINTED, AND WHY NOTHING HERE REIMPLEMENTS A PROPERTY. `dtype` is `F.UOp.dtype`
# read off the finished fold (the port's only well-founded spelling -- Bend refuses the
# mutual recursion `UOp.dtype`'s `recursive_property` breaks in Python) and `shape` is
# `F.UOp.shape`. The spec columns are `Sp.{tensor,full,hcq,kernel_graph}_rewrite` INLINE
# and `Sp.pr_rewrite` on a SECOND row of its own, each through `Sp.show_v`: 1 for VTrue,
# 0 for VFalse, 9 for VSkip.
#
# `Ops.value` IS A SEPARATE ROW SET: `UOp.tuplize` puts `op.value` first in the sort key,
# and `FastEnum`'s `_generate_next_value_` is 1 + max, so the number IS the declaration
# order. `ops_value_is_declaration_order` in the gate prints the live counts.

import Base
import ./../tinybendygrad/helpers.bend as H
import ./../tinybendygrad/LAWS/spec.bend as S
import ./../tinybendygrad/uop/ops.bend as O
import ./../tinybendygrad/uop/fold.bend as F
import ./../tinybendygrad/uop/spec.bend as Sp

# ===========================================================================
# THE PRINTERS. `ABSENT` is this port's own word for "the fold produced no `Derived` for the
# node" and is DIFFERENT from `none`, which is Python's `_shape is None`. The differ spells the
# first `?` and the second `R`; conflating them is the `?`/`R` bug `fold.bend`'s `custom_ds`
# header records, so this file keeps them apart.
# ===========================================================================

def dtv(m: Maybe<&2, S.Dt>) -> String:
  match m:
    case Some{d}: F.dt_nm(d)
    case None{}: "ABSENT"

def shape_inner(+ar: O.Arena, g: Maybe<&2, List<&2, O.Sint>>) -> String:
  match g:
    case None{}: "none"
    case Some{ds}: F.dims_str(ar, ds)

def shapev(+ar: O.Arena, m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> String:
  match m:
    case None{}: "ABSENT"
    case Some{g}: shape_inner(ar, g)

def vd(+n: U32) -> String:
  Bool.pick(String, U32.is_eq(n, 1), "1", Bool.pick(String, U32.is_zero(n), "0", "9"))

def nsrc_s(ar: O.Arena, i: U32) -> String:
  U32.show(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, i)))))

# TWO ROWS PER FIXTURE, AND THE SPLIT IS THE POINT. ONE row carries the four facts both lanes
# agree on -- the op, the src count, the dtype and the shape, plus the FOUR of the FIVE spec
# columns that agree (`st` `sf` `sh` `sk`) -- and the SECOND row carries `sp` (`spec_program`).
def row(+nm: String, +f: O.Found) -> IO(Unit):
  +fx = F.folded(O.Found.ar(f))
  +ar = F.Folded.ar(fx)
  +tb = F.Folded.t(fx)
  +i = O.Found.i(f)
  +pr = Sp.pr_rewrite(Sp.program_table(), fx, i)
  do IO<Unit>:
    a : Unit <- IO.print(String.concat([nm, "=op=", O.Ops.name(O.Node.op(O.Arena.node(ar, i))), " nsrc=", nsrc_s(ar, i),
      " dtype=", dtv(F.fold.dt(ar, tb, i)),
      " shape=", shapev(ar, F.fold.shape(ar, tb, i)),
      " st=", vd(Sp.show_v(Sp.tensor_rewrite(fx, i))),
      " sf=", vd(Sp.show_v(Sp.fu_rewrite(Sp.full_table(), fx, i))),
      " sh=", vd(Sp.show_v(Sp.hq_rewrite(Sp.hcq_table(), fx, i))),
      " sk=", vd(Sp.show_v(Sp.kg_rewrite(Sp.kernel_graph_table(), fx, i)))]))
    b : Unit <- IO.print(String.concat(["sp_", nm, "=", vd(Sp.show_v(pr))]))
    return Unit{}

# ===========================================================================
# THE FIXTURE. `cst_f32` is upstream's `UOp.const(1.0)` and `sink_of` is upstream's
# `UOp(Ops.SINK, src=(C_F32,), arg=KernelInfo())`. The port's `SINK` arg is `ANone{}` rather
# than a `KernelInfo` because the port's `Arg` has no `KernelInfo` spell for a SINK; no spec
# rule for any row below reads the SINK's arg, so the difference is outside the comparison.
# ONE ARENA PER FIXTURE, so no row can read a sibling's node.
# ===========================================================================

def cst_f32(ar: O.Arena) -> O.Found: O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CFloat{1.0}}, O.TNone{})

def pa(dt: S.Dt) -> O.ParamArg:
  O.ParamArg{0, dt, None{}, None{}, S.AGlobal{}, None{}, False{}, None{}, None{}, False{}, None{}, None{}}

# --- REWRITE_ERROR: ops.py:1713 ---
def f_rewrite_error() -> O.Found:
  O.UOp.new(O.Arena.empty(), O.OpsREWRITE_ERROR{}, Nil{}, O.AStr{"boom"}, O.TNone{})

# --- PYLITERAL: upat.py:26 (a bare Ops) and upat.py:29 (a non-int arg) ---
def f_pyliteral_op() -> O.Found:
  O.UOp.new(O.Arena.empty(), O.OpsPYLITERAL{}, Nil{}, O.AOpLit{O.OpsADD{}}, O.TNone{})

def f_pyliteral_str() -> O.Found:
  O.UOp.new(O.Arena.empty(), O.OpsPYLITERAL{}, Nil{}, O.AStr{"hello"}, O.TNone{})

# --- SOURCE: codegen/__init__.py:453 ---
def f_source() -> O.Found:
  O.UOp.new(O.Arena.empty(), O.OpsSOURCE{}, Nil{}, O.AStr{"int main(){}"}, O.TNone{})

# --- EXTERN: ops.py:1178 (a scalar variable) and :1179 (the storage arm). A ParamArg with
#     no buffer and no value, one src stating its size, GLOBAL address space.
#     `UOp.variable` is the ALU arm and it is not what this fixture is: the size src is a
#     CONST here so `nsrc=1` matches the storage spelling upstream's spec_tensor claims.
def f_extern() -> O.Found:
  +c = cst_f32(O.Arena.empty())
  O.UOp.new(O.Found.ar(c), O.OpsEXTERN{}, [O.Found.i(c)], O.AParam{pa(S.single())}, O.TNone{})

# --- NATIVE: ops.py:1233 `UOp(Ops.NATIVE, src=(), arg=NativeInfo("NOP", fmt))`. One row
#     per `fmt`, because `fmt` is the field that splits the intern key.
def f_native_code() -> O.Found:
  O.UOp.native(O.Arena.empty(), "NOP", False{}, None{})

def f_native_fmt() -> O.Found:
  O.UOp.native(O.Arena.empty(), "{0}.op is {1}", True{}, None{})

# --- PROGRAM: codegen/__init__.py:500, the two of the four progressive shapes spec.py:195-198
#     that discriminate (`src=(SINK,)` and the full four), plus the `arg=ProgramInfo` case ---
def f_program_1() -> O.Found:
  +c = cst_f32(O.Arena.empty())
  +sk = O.UOp.new(O.Found.ar(c), O.OpsSINK{}, [O.Found.i(c)], O.ANone{}, O.TNone{})
  O.UOp.new(O.Found.ar(sk), O.OpsPROGRAM{}, [O.Found.i(sk)], O.AProgram{O.ProgramInfo.of()}, O.TNone{})

def f_program_4() -> O.Found:
  +c = cst_f32(O.Arena.empty())
  +sk = O.UOp.new(O.Found.ar(c), O.OpsSINK{}, [O.Found.i(c)], O.ANone{}, O.TNone{})
  +ln = O.UOp.new(O.Found.ar(sk), O.OpsLINEAR{}, Nil{}, O.ANone{}, O.TNone{})
  +sr = O.UOp.new(O.Found.ar(ln), O.OpsSOURCE{}, Nil{}, O.AStr{"int main(){}"}, O.TNone{})
  +bn = O.UOp.new(O.Found.ar(sr), O.OpsBINARY{}, Nil{}, O.ABlob{[1, 2, 3, 4]}, O.TNone{})
  O.UOp.new(O.Found.ar(bn), O.OpsPROGRAM{}, [O.Found.i(sk), O.Found.i(ln), O.Found.i(sr), O.Found.i(bn)],
    O.AProgram{O.ProgramInfo.of()}, O.TNone{})

def vrow2(nm: String, op: O.Op) -> IO(Unit):
  IO.print(String.concat([nm, "=", U32.show(O.Ops.value(op))]))

def main() -> IO(Unit):
  do IO<Unit>:
    a : Unit <- row("rewrite_error", f_rewrite_error())
    b : Unit <- row("pyliteral_op", f_pyliteral_op())
    c : Unit <- row("pyliteral_str", f_pyliteral_str())
    d : Unit <- row("source", f_source())
    e : Unit <- row("extern", f_extern())
    f : Unit <- row("native_code", f_native_code())
    g : Unit <- row("native_fmt", f_native_fmt())
    h : Unit <- row("program_1", f_program_1())
    i : Unit <- row("program_4", f_program_4())
    j : Unit <- vrow2("value_rewrite_error", O.OpsREWRITE_ERROR{})
    k : Unit <- vrow2("value_source", O.OpsSOURCE{})
    l : Unit <- vrow2("value_program", O.OpsPROGRAM{})
    m : Unit <- vrow2("value_extern", O.OpsEXTERN{})
    n : Unit <- vrow2("value_native", O.OpsNATIVE{})
    o : Unit <- vrow2("value_pyliteral", O.OpsPYLITERAL{})
    return Unit{}
