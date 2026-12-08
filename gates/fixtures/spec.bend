# gates/fixtures/spec.bend -- the roots `tinybendygrad/uop/spec.bend` is measured
# on, moved out of the port: the Land and Mdev records, the arena they are built
# in, and the t_* rows that read it.
#
# `gates/spec-gate.bend` drives these rows, `gates/spec-gate.rows` is the
# baseline `gates/rows-gate.py` checks, and `gates/specreach.bend` imports this
# module for `Land`/`main_arena`.

import Base
import ./../../tinybendygrad/uop/spec.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/uop/ops.bend as O
import ./../../tinybendygrad/uop/fold.bend as F

type Land is Data:
  Land{fx: F.Folded, k: U32, noop: U32, sink: U32, fsub: U32, isub: U32, stack: U32,
       shl_f: U32, shl_i: U32, backedge: U32, prog: U32, ga_plain: U32, ga_after: U32}

def land.put(fx: F.Folded, k: U32, noop: U32, sink: U32, fsub: U32, isub: U32, stack: U32,
             shl_f: U32, shl_i: U32, backedge: U32, prog: U32, ga_plain: U32, ga_after: U32) -> Land:
  Land{fx, k, noop, sink, fsub, isub, stack, shl_f, shl_i, backedge, prog, ga_plain, ga_after}

def main_arena() -> Land:
  +n1 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(3)}}, O.TNone{})
  +n2 = O.UOp.new(O.Found.ar(n1), O.OpsNOOP{}, Nil{}, O.ANone{}, O.TNone{})
  +n3 = O.UOp.new(O.Found.ar(n2), O.OpsSINK{}, [O.Found.i(n2)], O.ANone{}, O.TNone{})
  +n4 = O.UOp.new(O.Found.ar(n3), O.OpsCONST{}, Nil{}, O.APy{O.CFloat{7.0}}, O.TNone{})
  +n5 = O.UOp.new(O.Found.ar(n4), O.OpsCONST{}, Nil{}, O.APy{O.CFloat{8.0}}, O.TNone{})
  +n6 = O.UOp.new(O.Found.ar(n5), O.OpsSUB{}, [O.Found.i(n4), O.Found.i(n5)], O.ANone{}, O.TNone{})
  +n7 = O.UOp.new(O.Found.ar(n6), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(11)}}, O.TNone{})
  +n8 = O.UOp.new(O.Found.ar(n7), O.OpsCAST{}, [O.Found.i(n1)], O.ADt{S.int32()}, O.TNone{})
  +n9 = O.UOp.new(O.Found.ar(n8), O.OpsSUB{}, [O.Found.i(n8), O.Found.i(n7)], O.ANone{}, O.TNone{})
  +n10 = O.UOp.new(O.Found.ar(n9), O.OpsSTACK{}, [O.Found.i(n6), O.Found.i(n9)], O.ANone{}, O.TNone{})
  +n11 = O.UOp.new(O.Found.ar(n10), O.OpsSHL{}, [O.Found.i(n6), O.Found.i(n1)], O.ANone{}, O.TNone{})
  +n12 = O.UOp.new(O.Found.ar(n11), O.OpsSHL{}, [O.Found.i(n9), O.Found.i(n1)], O.ANone{}, O.TNone{})
  +n13 = O.UOp.loop(O.Found.ar(n12), 0)
  +n14 = O.UOp.new(O.Found.ar(n13), O.OpsCONST{}, Nil{}, O.APy{O.CBool{True{}}}, O.TNone{})
  +n15 = O.UOp.new(O.Found.ar(n14), O.OpsBACKEDGE{}, [O.Found.i(n1), O.Found.i(n13), O.Found.i(n14)], O.ANone{}, O.TNone{})
  +n16 = O.UOp.new(O.Found.ar(n15), O.OpsLINEAR{}, [O.Found.i(n2)], O.ANone{}, O.TNone{})
  +n17 = O.UOp.new(O.Found.ar(n16), O.OpsSOURCE{}, Nil{}, O.ANone{}, O.TNone{})
  # the BINARY whose arg is `b"abcd"`: `ABlob` holds the BYTES, because ops.py:201's
  # (`binary_n`, spec.py:96's `isinstance(x.arg, bytes)`), and it is still 4.
  +n18 = O.UOp.new(O.Found.ar(n17), O.OpsBINARY{}, Nil{}, O.ABlob{[97, 98, 99, 100]}, O.TNone{})
  +n19 = O.UOp.new(O.Found.ar(n18), O.OpsPROGRAM{}, [O.Found.i(n3), O.Found.i(n16), O.Found.i(n17), O.Found.i(n18)], O.AProgram{O.ProgramInfo.of()}, O.TNone{})
  +n20 = O.UOp.new(O.Found.ar(n19), O.OpsSPECIAL{}, [O.Found.i(n1)], O.AStr{"0"}, O.TNone{})
  +n21 = O.UOp.new.param(O.Found.ar(n20), O.OpsBUFFER{}, Some{4}, O.AParam{P.buf_param()}, O.TNone{})
  +n22 = O.UOp.new(O.Found.ar(n21), O.OpsAFTER{}, [O.Found.i(n21)], O.ANone{}, O.TNone{})
  +n23 = O.UOp.new(O.Found.ar(n22), O.OpsGETADDR{}, [O.Found.i(n21)], O.ADev{S.D1{0}}, O.TNone{})
  +n24 = O.UOp.new(O.Found.ar(n23), O.OpsGETADDR{}, [O.Found.i(n22)], O.ADev{S.D1{0}}, O.TNone{})
  land.put(F.folded(O.Found.ar(n24)), O.Found.i(n1), O.Found.i(n2), O.Found.i(n3), O.Found.i(n6),
    O.Found.i(n9), O.Found.i(n10), O.Found.i(n11), O.Found.i(n12), O.Found.i(n15),
    O.Found.i(n19), O.Found.i(n23), O.Found.i(n24))

def Land.fx(x: Land) -> F.Folded:
  match x:
    case Land{fx, k, noop, sink, fsub, isub, stack, shl_f, shl_i, backedge, prog, ga_plain, ga_after}: fx

def Land.k(x: Land) -> U32:
  match x:
    case Land{fx, k, noop, sink, fsub, isub, stack, shl_f, shl_i, backedge, prog, ga_plain, ga_after}: k

def Land.noop(x: Land) -> U32:
  match x:
    case Land{fx, k, noop, sink, fsub, isub, stack, shl_f, shl_i, backedge, prog, ga_plain, ga_after}: noop

def Land.sink(x: Land) -> U32:
  match x:
    case Land{fx, k, noop, sink, fsub, isub, stack, shl_f, shl_i, backedge, prog, ga_plain, ga_after}: sink

def Land.stack(x: Land) -> U32:
  match x:
    case Land{fx, k, noop, sink, fsub, isub, stack, shl_f, shl_i, backedge, prog, ga_plain, ga_after}: stack

def Land.shl_f(x: Land) -> U32:
  match x:
    case Land{fx, k, noop, sink, fsub, isub, stack, shl_f, shl_i, backedge, prog, ga_plain, ga_after}: shl_f

def Land.shl_i(x: Land) -> U32:
  match x:
    case Land{fx, k, noop, sink, fsub, isub, stack, shl_f, shl_i, backedge, prog, ga_plain, ga_after}: shl_i

def Land.backedge(x: Land) -> U32:
  match x:
    case Land{fx, k, noop, sink, fsub, isub, stack, shl_f, shl_i, backedge, prog, ga_plain, ga_after}: backedge

def Land.prog(x: Land) -> U32:
  match x:
    case Land{fx, k, noop, sink, fsub, isub, stack, shl_f, shl_i, backedge, prog, ga_plain, ga_after}: prog

def Land.ga_plain(x: Land) -> U32:
  match x:
    case Land{fx, k, noop, sink, fsub, isub, stack, shl_f, shl_i, backedge, prog, ga_plain, ga_after}: ga_plain

def Land.ga_after(x: Land) -> U32:
  match x:
    case Land{fx, k, noop, sink, fsub, isub, stack, shl_f, shl_i, backedge, prog, ga_plain, ga_after}: ga_after

type Mdev is Data:
  Mdev{fx: F.Folded, buf: U32}

def Mdev.fx(x: Mdev) -> F.Folded:
  match x:
    case Mdev{fx, buf}: fx

def Mdev.buf(x: Mdev) -> U32:
  match x:
    case Mdev{fx, buf}: buf

def mdev_param() -> O.ParamArg:
  O.ParamArg{0, S.int32(), None{}, None{}, S.AGlobal{}, Some{S.Dn{[0, 1]}},
             False{}, None{}, Some{0}, False{}, None{}, None{}}

def main_mdev(ax: O.AxisType) -> Mdev:
  +d1 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(2)}}, O.TNone{})
  +d2 = O.UOp.new.shp(O.Found.ar(d1), O.OpsRANGE{}, [O.Found.i(d1)], O.ARange{[0], ax}, O.TNone{}, 0)
  +d3 = O.UOp.new.param(O.Found.ar(d2), O.OpsBUFFER{}, Some{4}, O.AParam{mdev_param()}, O.TNone{})
  Mdev{F.folded(O.Found.ar(d3)), O.Found.i(d3)}


def tbl_len(ts: O.PMEntrys) -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, O.PMEntrys.es(ts)))

# tensor figure was 23+33 and was WRONG until 2026-10-03 -- see THE TWENTY-THIRD
# was 33 and was WRONG until 2026-10-22, when upstream's two rules (spec.py:104
# and spec.py:125) were added to this table and took it to 34.
def t_sh_len() -> U32: tbl_len(P.shared_table())

def t_te_len() -> U32: tbl_len(P.tensor_table())

def t_pr_len() -> U32: tbl_len(P.program_table())

def t_hq_len() -> U32: tbl_len(P.hcq_table())

def t_fu_len() -> U32: tbl_len(P.full_table())

def t_kg_len() -> U32: tbl_len(P.kernel_graph_table())

def entry_at.of(hit: Maybe<&2, O.PMEntry>) -> O.PMEntry:
  match hit:
    case Some{e}: e
    case _: O.PMEntry{999, Nil{}, Nil{}}

def entry_at(ts: O.PMEntrys, n: U32) -> O.PMEntry:
  entry_at.of(List.get(&2, O.PMEntry, O.PMEntrys.es(ts), U32.to_nat(n)))

def if_b(b: Bool) -> U32:
  match b:
    case True{}: 1
    case _: 0

def rej_is(got: List<&2, O.Op>, want: List<&2, O.Op>) -> Bool:
  O.eq_op_list(got, want)

def rej_len(e: O.PMEntry) -> U32:
  U32.from_nat(List.length(&2, O.Op, O.PMEntry.rej(e)))

# `spec.py:57` is `UPat(Ops.CONST, ...)` and its `src=()` gives an EMPTY
def t_tag_const.of(claimed: Bool, rej: List<&2, O.Op>) -> U32:
  if_b(Bool.and(claimed, U32.is_eq(U32.from_nat(List.length(&2, O.Op, rej)), 0)))

def t_tag_const() -> U32:
  t_tag_const.of(O.op_in(O.PMEntry.ops(entry_at(P.shared_table(), 2)), O.OpsCONST{}),
                 O.PMEntry.rej(entry_at(P.shared_table(), 2)))

def t_tag_rej.of(a: Bool, b: U32) -> U32:
  if_b(Bool.and(a, U32.is_eq(b, 4)))

def t_tag_rej() -> U32:
  t_tag_rej.of(rej_is(O.PMEntry.rej(entry_at(P.shared_table(), 15)), [O.OpsRANGE{}]),
               rej_len(entry_at(P.tensor_own(), 21)))

# tinygrad/uop/spec.py:52 -- a SINK is `True` in `spec_shared`, with no arity test.
def t_sink_ok() -> U32: P.show_v(P.shared_rewrite(Land.fx(main_arena()), Land.sink(main_arena())))

# spec.py:54 -- a NOOP is `True` in every table EXCEPT `spec_kernel_graph`, which is
def t_noop_ok() -> U32: P.show_v(P.shared_rewrite(Land.fx(main_arena()), Land.noop(main_arena())))

def t_noop_kg() -> U32: P.show_v(P.kernel_graph_rewrite(Land.fx(main_arena()), Land.noop(main_arena())))

# spec.py:57 -- `P.sh_2`. See `P.sh_2` for why its second disjunct cannot be made to
def t_const_ok() -> U32: P.show_v(P.shared_rewrite(Land.fx(main_arena()), Land.k(main_arena())))

# spec.py:62 -- a STACK whose srcs are one float and one int is REJECTED, because
def t_stack_dt() -> U32: P.show_v(P.shared_rewrite(Land.fx(main_arena()), Land.stack(main_arena())))

# spec.py:70 vs :71. BOTH claim a SHL and they DISAGREE: `P.sh_7` says `False` for a
def t_shl_wins() -> U32: P.show_v(P.shared_rewrite(Land.fx(main_arena()), Land.shl_f(main_arena())))

def t_shl_ok() -> U32: P.show_v(P.shared_rewrite(Land.fx(main_arena()), Land.shl_i(main_arena())))

# spec.py:104 -- `P.sh_21`'s acceptance, and it is the row that could NOT be written
# while NATIVE shared a slot with anything else.
def t_cf_arg_ok() -> U32:
  +n = O.UOp.native(O.Arena.empty(), "sel_registerName", False{}, None{})
  P.show_v(P.shared_rewrite(F.folded(O.Found.ar(n)), O.Found.i(n)))

# THE TWO ROWS MOVE IN OPPOSITE DIRECTIONS and that is the whole reason there are two.
def t_cf_arg_str() -> U32:
  +n = O.UOp.new(O.Arena.empty(), O.OpsNATIVE{}, Nil{}, O.AStr{"sel_registerName"}, O.TNone{})
  P.show_v(P.shared_rewrite(F.folded(O.Found.ar(n)), O.Found.i(n)))

# MEASURED, not assumed: a NOOP with the same arg is CLAIMED (1) by an earlier rule,
def t_cf_arg_after() -> U32:
  +n = O.UOp.new(O.Arena.empty(), O.OpsAFTER{}, Nil{}, O.ANative{O.NativeInfo{"f", False{}}}, O.TNone{})
  P.show_v(P.shared_rewrite(F.folded(O.Found.ar(n)), O.Found.i(n)))

def t_cf_arg_noop() -> U32:
  +n = O.UOp.new(O.Arena.empty(), O.OpsNOOP{}, Nil{}, O.ANative{O.NativeInfo{"f", False{}}}, O.TNone{})
  P.show_v(P.shared_rewrite(F.folded(O.Found.ar(n)), O.Found.i(n)))

# spec.py:88 -- the BACKEDGE, and the only rule here whose `rej` is non-empty AND
def t_backedge_ok() -> U32: P.show_v(P.shared_rewrite(Land.fx(main_arena()), Land.backedge(main_arena())))

# spec.py:198 -- a FOUR-src PROGRAM. `P.te_21`'s `rej` is all four of its src ops, so
def t_prog4_ok() -> U32: P.show_v(P.tensor_rewrite(Land.fx(main_arena()), Land.prog(main_arena())))

# spec.py:231 -- the `or_after` DISJUNCTION, both ways. A conjunction would accept
def t_hcq_plain() -> U32: P.show_v(P.hcq_rewrite(Land.fx(main_arena()), Land.ga_plain(main_arena())))

def t_hcq_after() -> U32: P.show_v(P.hcq_rewrite(Land.fx(main_arena()), Land.ga_after(main_arena())))

# spec.py:34 -- `int(rng.vmax)+1 == len(device)`, with `device` a two-name tuple and
def t_multidev_ok() -> U32: P.show_v(P.tensor_rewrite(Mdev.fx(main_mdev(O.AXIS_DEVICE{})), Mdev.buf(main_mdev(O.AXIS_DEVICE{}))))

def t_multidev_bad() -> U32: P.show_v(P.tensor_rewrite(Mdev.fx(main_mdev(O.AXIS_GLOBAL{})), Mdev.buf(main_mdev(O.AXIS_GLOBAL{}))))

# TODO(p3) upat.py:173  symbol=upat_compile  -- the pyrender GLOBALS: NOT IN
# TODO(p3) upat.py:181  symbol=upat_compile  -- the pyrender EVAL: NOT IN
# TODO(p3) render.py:65  symbol=render_uir  -- the pyrender TEST: NOT IN
# TODO(p3) spec.py:37  type_verify's `SPEC > 1` arm -- GONE from upstream at this
# TODO(p3) spec.py:26  validate_index_with_z3 -- `from tinygrad.uop.validate import
# TODO(p3) device.py:71  symbol=is_disk_device  -- `from tinygrad.device import is_disk_device`
#   a DISK" has nothing to ask. The only reader is `P.te_9` (spec.py:177) and the
# TODO(p3) spec.py:11  def P.validate_index -- the first two returns
#   ops.py:1104, the largest piece `fold.bend` defers) and z3. The answer is `None`,
# TODO(p3) spec.py:30  def P.valid_device_range -- PORTED, INCLUDING the `vmax + 1`
# TODO(p3) spec.py:35  def type_verify -- PORTED as six folds that return the
# TODO(p3) spec.py:136  symbol=spec_shared  lambda x: `b := x.storage_base` -- a `while` over BITCAST,
# TODO(p3) spec.py:56  lambda x: `type(x.val) is type(x.dtype.const(x.val))` --
#   PORTED as the class correspondence `DType.const` (tinygrad/dtype.py:79) actually
#   `dtype.bend` becomes importable, `truncate` (tinygrad/dtype.py:295) is the half that is
# TODO(p3) spec.py:151 lambda buf: `isinstance(buf.dtype, DType)` -- vacuous in this
#   1. `_min_max` (ops.py:1104) unblocks `P.validate_index`'s body, `P.valid_device_range`
#   2. `storage_base` (ops.py:801) unblocks `P.sh_32`'s deferred arm.
#      `ParamArg.device` (`uop/ops.py:34`) is a `str` and `device.py:29`'s is
#   sh_len=32    32 entries after the 2026-12-06 re-vendor (CUSTOM_FUNCTION and INS
#                absorbed/deleted). A count, so a MISSING rule shows.
#   te_len=54    22 own (spec.py:143-199) + 32 shared.
#   pr_len=41    9 own (spec.py:202-225) + 32 shared.
#   hq_len=34    2 own (spec.py:227-232) + 32 shared.
#   kg_len=13    spec.py:251-277 is 13 entries and NOTHING is appended.
#   tag_const=1  spec.py:57 is `UPat(Ops.CONST, ...)` with an EMPTY reject set.
#   tag_rej=1    spec.py:89's reject set is `[RANGE]` and spec.py:198's is all four
#   sink_ok=1    spec.py:51 -- a void SINK, with no arity test at all.
#   noop_ok=1    spec.py:54 -- a NOOP is legal in `spec_shared`.
#   const_ok=1   spec.py:57. See the TODO on spec.py:57: this row cannot be made to
#   stack_dt=0   spec.py:62 -- one float src and one int src is REJECTED, because
#   shl_wins=0   spec.py:70 vs :71. Both claim a SHL and they DISAGREE, so this row
#   backedge_ok=1  spec.py:89 -- the rule whose reject set is non-empty AND whose
#   prog4_ok=1   spec.py:198 -- a FOUR-src PROGRAM. Its reject set is all four src
#   hcq_plain=1  spec.py:228, the BARE `or_after` alternative: `GETADDR(BUFFER)`.
#   hcq_after=1  spec.py:228, the WRAPPED alternative: `GETADDR(AFTER(BUFFER))`. A
#   multidev_ok=1  spec.py:33 -- `int(rng.vmax)+1 == len(device)` with a two-name
# those offsets were WRONG for part of this session -- `P.fu_dispatch.of` said 27 / 60 / 69
# every tag past `P.full_own`'s four entered the WRONG table's dispatch, and dropping the
# GROUP rule (2026-10-18) left a HOLE at tag 58 on top of that. The cost was MEASURED and
# grades the cells `gates/specreach-map.rows` prints. MEASURED: with the thresholds put
# MEASURED PROOF of a claim this file's header makes: every non-empty
# so it can only ever see two ops; `spec.py:201`'s reject set is FOUR ops long, so
# unverified. `spec.py:31` and `:32` are safe by accident -- `len(src) == 0` and
