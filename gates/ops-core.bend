# ops-core.bend -- the FIRST GATE for uop/ops.bend, over the CONST-IDENTITY claims.
#
#   .venv/bin/python gates/ops-core-gate.py
#
# WHY A GATE OVER ALREADY-WRITTEN TESTS. `ops.bend` carries 55 in-file `t_*` tests and until
# now NO gate at all, so every one of them was a claim with no denominator: written, believed,
# unverified. The project rule is that nothing is ported until it has a CPython-confirmed row,
# and the cheapest honest way to get one for code that already exists is to make the oracle
# compute the SAME property from tinygrad and let the diff decide. No new port code is written
# here -- the driver CALLS the five tests the file already has.
#
# WHY FIVE AND NOT FIFTY-FIVE. These five are the CONST-identity cluster, and they are the
# cluster where the port's own notes record CPython's answers MEASURED on the live tree, so the
# oracle is a restatement of a measurement rather than a guess. The rest of the 55 need
# `simplify` or arena machinery that is still behind its own markers; gating them now would mean
# gating a wall. A gate over the subset that is finished is worth more than a gate over
# everything, because the first one can be trusted.
#
# WHAT THE CLAIMS ARE, AND WHY EACH IS NOT A CHANGE-DETECTOR:
#   t_hashcons            the same key on an arena that already holds it returns the SAME index,
#                         and does not consume a slot. Two facts, so two rows.
#   t_dtype_key           a bool const and an int const are DIFFERENT keys even at the same
#                         width, which is why `cls` is an explicit tag rather than a signedness
#                         flag (`spec.bend:54`).
#   t_float_zeros_differ  0.0 and -0.0 are distinct CONSTs: identity is the BIT PATTERN, and
#                         IEEE equality says they are equal, so a port that keys on `F32.is_eq`
#                         would collapse two nodes CPython keeps apart.
#   t_float_nan_interns   two NaNs ARE one node: IEEE equality disagrees in the OTHER direction
#                         here, so the same `is_eq` would re-mint an identical node. Together
#                         with the row above this is the pair that makes the choice of `F32.bits`
#                         non-negotiable -- `decomp.bend:126` may keep `is_eq` because there it
#                         asks a different question.
#   t_cycle               the BACKEDGE reads back as itself: src[0] is the SPECIAL and src[1]
#                         the RANGE whose arg names the axis it closes over.

import Base
import ./../tinybendygrad/helpers.bend as H
import ./../tinybendygrad/LAWS/spec.bend as S
import ./../tinybendygrad/uop/ops.bend as O
import ./fixtures/ops.bend as OF
import ./../tinybendygrad/uop/symbolic.bend as SY
import ./fixtures/symbolic.bend as SF

# A Bool row is a 1-cell value, and the gate compares it against CPython's own 1-cell value, so
# the row is the CLAIM's verdict rather than the test's identity: two implementations of the
# same property, one in Bend and one in Python, and no shared code between them to be wrong
# together.
# The pop_const rows spell their OWN whole line and print it, rather than handing a name and a
# value to a printer -- three list elements in one `String.concat` is where the two shapes part
# company, and a row builder that can print is one call shorter than one that describes.
def prow(v: String) -> IO(Unit): IO.print(v)

def row(nm: String, v: Bool) -> IO(Unit):
  match v:
    case True{}: IO.print(String.concat([nm, "=1"]))
    case _: IO.print(String.concat([nm, "=0"]))

# `pop_const` -- ops.py:1082. `(src[0], src[1].val) if op is self.op and src[1].op is CONST else
# (self, None)`. TWO rows per fixture, because the pair of conditions and the popped VALUE fail
# independently: a reader that always refused would satisfy every `_val` row, and a reader that
# always popped would satisfy every `_hits` row. The float CONST is the third shape -- it IS a
# CONST, so `_hits` is true and `_val` is still absent, because `APy{CFloat{}}` carries an F32
# and this reader hands back an I64.
def g_add_const() -> O.Found:
  +c = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(7)}}, O.TNone{})
  O.UOp.new(O.Found.ar(c), O.OpsADD{}, [O.Found.i(c), O.Found.i(c)], O.ANone{}, O.TNone{})

# Right op, but `src[1]` is a RANGE and not a CONST.
def g_add_noconst() -> O.Found:
  +c = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(2)}}, O.TNone{})
  +r = O.UOp.new.shp(O.Found.ar(c), O.OpsRANGE{}, [O.Found.i(c)], O.ARange{[0], O.AXIS_LOOP{}}, O.TNone{}, 0)
  O.UOp.new(O.Found.ar(r), O.OpsADD{}, [O.Found.i(r), O.Found.i(r)], O.ANone{}, O.TNone{})

# Right second src, WRONG op -- the row that says the op is compared and not merely assumed.
def g_mul_const() -> O.Found:
  +c = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(7)}}, O.TNone{})
  O.UOp.new(O.Found.ar(c), O.OpsMUL{}, [O.Found.i(c), O.Found.i(c)], O.ANone{}, O.TNone{})

def g_add_cfloat() -> O.Found:
  +c = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CFloat{2.5}}, O.TNone{})
  O.UOp.new(O.Found.ar(c), O.OpsADD{}, [O.Found.i(c), O.Found.i(c)], O.ANone{}, O.TNone{})

# MATCHED RATHER THAN PASSED ON, because `Maybe<&1, H.I64>` is the reader's lifetime and the
# printer's is its own -- the same rebind `wk-cd.bend`'s `show` does.
# A MATCH MAY NOT SCRUTINISE A COMPUTED VALUE, so the reader is matched in a def of its own that
# takes the `Maybe` -- `wk-cd.bend`'s `show`, and the reason that shape is a pair of defs there
# too. `&1` rather than `&2` because the value is being consumed by the match, not returned.
# ONE PRINTER FOR THE THREE CONST CLASSES, in the order `Const` declares them, and `none` for the
# absent value -- which is a fourth case and NOT a fourth class.
def cshow(m: Maybe<&1, O.Const>) -> String:
  match m:
    case Some{O.CBool{b}}: Bool.show(b)
    case Some{O.CInt{i}}: H.i64_text(i)
    case Some{O.CFloat{f}}: H.f32_show(f)
    case _: "none"

def popv(+f: O.Found) -> String:
  cshow(O.UOp.pop_const_val(O.Found.ar(f), O.Found.i(f), O.OpsADD{}))

def pc(+nm: String, +f: O.Found) -> IO(Unit):
  do IO<Unit>:
    a : Unit <- prow(String.concat([nm, "_hits=",
      Bool.show(O.UOp.pop_const_hits(O.Found.ar(f), O.Found.i(f), O.OpsADD{}))]))
    prow(String.concat([nm, "_val=", popv(f)]))

# `ssimplify` -- ops.py:92 -- TWO rows per fixture, because the value and the "is this a value at
# all" answer fail separately and CPython's third arm (`ret.val if CONST else ret`) hands back the
# NODE, which is a different answer rather than an absent one. THREE shapes: a bare CONST, a CAST
# of a CONST (the arm that does not need `simplify`), and a CAST of a PARAM (which is the third
# arm, and is the row that says `cval_arg`'s arm set is doing the work).
def cshow_of(+f: O.Found) -> String:
  cshow(O.UOp.ssimplify_val(O.Found.ar(f), O.Found.i(f)))

def ss_rows(+nm: String, +f: O.Found) -> IO(Unit):
  do IO<Unit>:
    a : Unit <- prow(String.concat([nm, "_is_val=",
      Bool.show(O.UOp.ssimplify_is_val(O.Found.ar(f), O.Found.i(f)))]))
    prow(String.concat([nm, "_val=", cshow_of(f)]))

def g_ss_const() -> O.Found:
  +ar = O.Arena.empty()
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(7)}}, O.TNone{})

# CAST of a CONST -- `cconst` is the forced cast, so this node's op is CAST and its src[0] is CONST.
def g_ss_cast() -> O.Found:
  +ar = O.Arena.empty()
  O.UOp.cconst(ar, O.CFloat{2.5}, S.single())

# CAST of a PARAM -- the third arm: not a value, and CPython hands the NODE back.
def g_ss_cast_param() -> O.Found:
  +ar = O.Arena.empty()
  # The PARAM's arg is spelled here rather than through `fold.bend`'s `mw_pa`, so this driver
  # keeps the three imports it already had. `cval_arg` refuses it because a PARAM's arg is an
  # `AParam`, not one of the three `APy` arms -- which is the whole point of the fixture.
  +p = O.UOp.new(ar, O.OpsPARAM{}, Nil{}, O.AParam{O.ParamArg{0, S.int32(), None{},
    None{}, S.AGlobal{}, None{}, False{}, None{}, None{}, False{}, None{}, None{}}}, O.TNone{})
  O.UOp.new(O.Found.ar(p), O.OpsCAST{}, [O.Found.i(p)], O.ADt{S.int32()}, O.TNone{})

# `valid` -- ops.py:664 -- is a SHAPE claim: a WHERE whose src[0] is the condition, src[1] is `self`
# and src[2] is an Invalid. The three arms are made DISTINGUISHABLE BY THEIR CLASSES -- cond is a
# bool const, `self` an INT const, the third an Invalid -- so a reader that put the three in another
# order fails rather than passing on a count.
#
# ARENA DISCIPLINE IS LOAD-BEARING HERE and this row set is the reason the def is safe to trust:
# each `UOp.const` grows the arena, so every node is built FROM THE PREVIOUS NODE'S ARENA and every
# read uses the LAST node's. MEASURED with a probe before this was written: threaded wrongly the
# three srcs all read `ANone{}`, which is what an earlier version of mine mistook for a defect in
# `where` itself.
def g_valid() -> O.Found:
  +ar0 = O.Arena.empty()
  +fc = O.UOp.new(ar0, O.OpsCONST{}, Nil{}, O.APy{O.CBool{True{}}}, O.TNone{})
  +fi = O.UOp.new(O.Found.ar(fc), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(7)}}, O.TNone{})
  +fn = O.UOp.new(O.Found.ar(fi), O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}}, O.TNone{})
  O.UOp.new(O.Found.ar(fn), O.OpsWHERE{}, [O.Found.i(fc), O.Found.i(fi), O.Found.i(fn)], O.ANone{}, O.TNone{})

def valid_rows(+f: O.Found) -> IO(Unit):
  do IO<Unit>:
    a : Unit <- prow(String.concat(["valid_is_where=",
      Bool.show(O.eq_op(O.Node.op(O.Arena.node(O.Found.ar(f), O.Found.i(f))), O.OpsWHERE{}))]))
    b : Unit <- prow(String.concat(["valid_src0=",
      O.sg.ctor(O.Node.arg(O.Arena.node(O.Found.ar(f), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(f), O.Found.i(f))), U32.to_nat(0)), 0))))]))
    c : Unit <- prow(String.concat(["valid_src1=",
      O.sg.ctor(O.Node.arg(O.Arena.node(O.Found.ar(f), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(f), O.Found.i(f))), U32.to_nat(1)), 0))))]))
    prow(String.concat(["valid_src2=",
      O.sg.ctor(O.Node.arg(O.Arena.node(O.Found.ar(f), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(f), O.Found.i(f))), U32.to_nat(2)), 0))))]))

# THE COUNTER'S THREE CLAIMS ARE AT THE END: AND THEY ARE THE FIRST ROWS THAT NEED A
# MULTISET, WHICH IS THE PRIMITIVE `UOp.gcd` AND `UOp.divide_exact` ARE BLOCKED ON.
# AND THE COMMENT IS HERE AND NOT INSIDE THE `do` BLOCK -- MEASURED 2026-11-08: A COMMENT
# INSIDE A `do` BLOCK BREAKS IT ("the keyword 'def' cannot head one"), AND THE PORT's OWN
# FILE PUTS ITS COMMENTS ABOVE THE BLOCK.
def rows() -> IO(Unit):
  do IO<Unit>:
    a : Unit <- row("hashcons_same_index", OF.t_hashcons())
    b : Unit <- row("zeros_differ", OF.t_float_zeros_differ())
    c : Unit <- row("nan_interns", OF.t_float_nan_interns())
    d : Unit <- row("bool_vs_int_key", OF.t_dtype_key())
    e : Unit <- row("backedge_srcs", OF.t_cycle())
    # THE TOP-LEVEL `arg` LANE -- AND IT REPLACES THE THREE `tag_*` ROWS: upstream DELETED
    # `UOp.tag` in `fb518b44e`, an ANCESTOR of the pin `f5ac54685074`, so upstream's pin cannot
    # answer a question about a slot it no longer has. THE PROPERTY IS THE SAME ONE -- `type(arg)`
    # splits the key -- and the port's `arg` carries the type in itself.
    #
    # AND THE PORT's OWN `t_tag_*` TESTS STAY IN `ops.bend`: they are the port's coverage of
    # a DELETED upstream concept, and `.agents/TODO.md` records the over-split as LATENT and
    # UNREACHABLE ("The port has no `rtag` def and no `TBool{…}` construction"). A ROW THAT
    # LEAVES THE GATE DOES NOT LEAVE THE TREE.
    f : Unit <- row("arg_bool_vs_int_splits", OF.t_arg_bool_vs_int_splits())
    g : Unit <- row("arg_none_vs_int_splits", OF.t_arg_none_vs_int_splits())
    h : Unit <- row("arg_int_same_interns", OF.t_arg_int_same_interns())
    i : Unit <- row("const_bool_vs_int_splits", OF.t_const_bool_vs_int_splits())
    j : Unit <- row("pynest_bool_vs_int_interns", OF.t_pynest_bool_vs_int_interns())
    k : Unit <- row("pynest_int_distinct_interns", OF.t_pynest_int_distinct_interns())
    l : Unit <- row("pynest_none_vs_zero_interns", OF.t_pynest_none_vs_zero_interns())
    m : Unit <- row("pynest_cfloat_vs_int_interns", OF.t_pynest_cfloat_vs_int_interns())
    # THE POP_CONST FIXTURES, and `pop_mul_const` is popped with `ADD` on purpose: it is the row
    # that says the op is COMPARED rather than assumed, and without it a reader that ignored the
    # op argument would pass the other three.
    n : Unit <- pc("pop_add_const", g_add_const())
    o : Unit <- pc("pop_add_noconst", g_add_noconst())
    q : Unit <- pc("pop_mul_const", g_mul_const())
    r : Unit <- pc("pop_add_cfloat", g_add_cfloat())
    w : Unit <- ss_rows("ss_const", g_ss_const())
    x : Unit <- ss_rows("ss_cast_const", g_ss_cast())
    y : Unit <- ss_rows("ss_cast_param", g_ss_cast_param())
    v : Unit <- valid_rows(g_valid())
    row("pynest_signed_zero_interns", OF.t_pynest_signed_zero_interns())
    row("ctr_bump", OF.t_ctr_bump())
    row("ctr_find", OF.t_ctr_find())
    row("ctr_inter", OF.t_ctr_inter())
    # `UOp.gcd` -- ops.py:1073. THE GCD OF TWO UNRELATED VARIABLES IS 1, A CONST WITH NO
    # SRCS; AND THE GCD OF `x*z` WITH ITSELF IS THE SHARED FACTOR, A MUL. AND CPYTHON's OWN
    # `UOp.gcd` IS THE ORACLE.
    row("gcd_const", OF.t_gcd_const())
    row("gcd_shared", OF.t_gcd_shared())
    # `nested_div` -- divandmod.py:23 -- AND THE THREE ROWS ARE CPYTHON-CONFIRMED AGAINST
    # CPYTHON's OWN `fold_divmod_general`: `(floordiv (floormod x c8) c4)` IS `(mod (div x 4) 2)`,
    # AND THE TWO GUARDS HOLD (THE NEGATIVE `k` AND THE `k` THAT DOES NOT DIVIDE).
    row("nd_rewrite", SF.t_nd_rewrite())
    row("nd_neg", SF.t_nd_neg())
    row("nd_nodiv", SF.t_nd_nodiv())
    # `UOp.divide_exact` -- ops.py:1038-1047. AND CPYTHON's OWN `UOp.divide_exact` IS THE
    # ORACLE.
    row("de_same", OF.t_de_same())
    row("de_const_none", OF.t_de_const_none())
    row("de_mul", OF.t_de_mul())
    row("de_const_out", OF.t_de_const_out())
    # AND THE DENOMINATOR's SIDE: `6x` DIVIDED BY A VARIABLE `y` IS **NONE**,
    # BECAUSE UPSTREAM's COUNTER SUBTRACTS THE DIVISOR's FACTORS.
    row("de_den", OF.t_de_den())

def main() -> IO(Unit): rows()
