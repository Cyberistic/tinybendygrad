# gates/fixtures/divandmod.bend -- the 26 roots `tinybendygrad/uop/divandmod.bend`
# is measured on, moved out of the port. The port keeps the rules; here live the
# Gate record and the arena they are built in.
#
# `gates/divandmod-gate.bend` drives these rows and `gates/divandmod-gate.rows`
# is the baseline `gates/rows-gate.py` checks.

import Base
import ./../../tinybendygrad/uop/divandmod.bend as P
import ./../../tinybendygrad/helpers.bend as H
import ./../../tinybendygrad/LAWS/spec.bend as S
import ./../../tinybendygrad/uop/ops.bend as O
import ./../../tinybendygrad/uop/fold.bend as F

type Gate is Data:
  Gate{ar: O.Arena, rs: List<&2, U32>}

def Gate.ar(g: Gate) -> O.Arena:
  match g:
    case Gate{ar, rs}: ar

def Gate.rs(g: Gate) -> List<&2, U32>:
  match g:
    case Gate{ar, rs}: rs

def dm_root(g: Gate, n: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, Gate.rs(g), U32.to_nat(n)), 0)

def nroots(g: Gate) -> U32:
  U32.from_nat(List.length(&2, U32, Gate.rs(g)))

#  r21 t2_var MOD(Px,C(4))       -> None: past divandmod.py:15
def trees() -> Gate:
  +a = O.Arena.empty()
  +c0 = O.UOp.new(a, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
  +c1 = O.UOp.new(O.Found.ar(c0), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +c3 = O.UOp.new(O.Found.ar(c1), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(3)}}, O.TNone{})
  +c4 = O.UOp.new(O.Found.ar(c3), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +c5 = O.UOp.new(O.Found.ar(c4), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(5)}}, O.TNone{})
  +c6 = O.UOp.new(O.Found.ar(c5), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(6)}}, O.TNone{})
  +c7 = O.UOp.new(O.Found.ar(c6), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(7)}}, O.TNone{})
  +c10 = O.UOp.new(O.Found.ar(c7), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(10)}}, O.TNone{})
  +cm2 = O.UOp.new(O.Found.ar(c10), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4294967294)}}, O.TNone{})
  +cm4 = O.UOp.new(O.Found.ar(cm2), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4294967292)}}, O.TNone{})
  +cm7 = O.UOp.new(O.Found.ar(cm4), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4294967289)}}, O.TNone{})
  +px = O.UOp.new(O.Found.ar(cm7), O.OpsPARAM{}, Nil{}, O.AParam{P.dm_param(S.weakint(), "x")}, O.TNone{})
  +pp = O.UOp.new(O.Found.ar(px), O.OpsPARAM{}, Nil{}, O.AParam{P.dm_param(S.weakint(), "p")}, O.TNone{})
  +pq = O.UOp.new(O.Found.ar(pp), O.OpsPARAM{}, Nil{}, O.AParam{P.dm_param(S.weakint(), "q")}, O.TNone{})
  +pz = O.UOp.new(O.Found.ar(pq), O.OpsPARAM{}, Nil{}, O.AParam{P.dm_param(S.weakint(), "z")}, O.TNone{})
  +pi = O.UOp.new(O.Found.ar(pz), O.OpsPARAM{}, Nil{}, O.AParam{P.dm_param(S.int32(), "i")}, O.TNone{})
  +py = O.UOp.new(O.Found.ar(pi), O.OpsPARAM{}, Nil{}, O.AParam{P.dm_param.range(S.weakint(), "y", 0, 0)}, O.TNone{})
  +py05 = O.UOp.new(O.Found.ar(py), O.OpsPARAM{}, Nil{}, O.AParam{P.dm_param.range(S.weakint(), "u", 0, 5)}, O.TNone{})
  +q3 = O.UOp.new(O.Found.ar(py05), O.OpsDIV{}, [O.Found.i(px), O.Found.i(c3)], O.ANone{}, O.TNone{})
  +a5 = O.UOp.new(O.Found.ar(q3), O.OpsADD{}, [O.Found.i(q3), O.Found.i(c5)], O.ANone{}, O.TNone{})
  +b5 = O.UOp.new(O.Found.ar(a5), O.OpsADD{}, [O.Found.i(c5), O.Found.i(q3)], O.ANone{}, O.TNone{})
  +a10 = O.UOp.new(O.Found.ar(b5), O.OpsADD{}, [O.Found.i(q3), O.Found.i(c10)], O.ANone{}, O.TNone{})
  +x10 = O.UOp.new(O.Found.ar(a10), O.OpsADD{}, [O.Found.i(px), O.Found.i(c10)], O.ANone{}, O.TNone{})
  +c10x = O.UOp.new(O.Found.ar(x10), O.OpsADD{}, [O.Found.i(c10), O.Found.i(px)], O.ANone{}, O.TNone{})
  +x3 = O.UOp.new(O.Found.ar(c10x), O.OpsADD{}, [O.Found.i(px), O.Found.i(c3)], O.ANone{}, O.TNone{})
  +i10 = O.UOp.new(O.Found.ar(x3), O.OpsADD{}, [O.Found.i(pi), O.Found.i(c10)], O.ANone{}, O.TNone{})
  +r00 = O.UOp.new(O.Found.ar(i10), O.OpsDIV{}, [O.Found.i(a5), O.Found.i(c7)], O.ANone{}, O.TNone{})
  +r01 = O.UOp.new(O.Found.ar(r00), O.OpsDIV{}, [O.Found.i(b5), O.Found.i(c7)], O.ANone{}, O.TNone{})
  +r02 = O.UOp.new(O.Found.ar(r01), O.OpsDIV{}, [O.Found.i(a10), O.Found.i(c7)], O.ANone{}, O.TNone{})
  +r03 = O.UOp.new(O.Found.ar(r02), O.OpsDIV{}, [O.Found.i(a5), O.Found.i(cm7)], O.ANone{}, O.TNone{})
  +r04 = O.UOp.new(O.Found.ar(r03), O.OpsDIV{}, [O.Found.i(a5), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +r05 = O.UOp.new(O.Found.ar(r04), O.OpsDIV{}, [O.Found.i(x10), O.Found.i(c7)], O.ANone{}, O.TNone{})
  +r06 = O.UOp.new(O.Found.ar(r05), O.OpsMOD{}, [O.Found.i(x10), O.Found.i(c7)], O.ANone{}, O.TNone{})
  +r07 = O.UOp.new(O.Found.ar(r06), O.OpsDIV{}, [O.Found.i(x3), O.Found.i(c7)], O.ANone{}, O.TNone{})
  +r08 = O.UOp.new(O.Found.ar(r07), O.OpsDIV{}, [O.Found.i(c10x), O.Found.i(c7)], O.ANone{}, O.TNone{})
  +r09 = O.UOp.new(O.Found.ar(r08), O.OpsDIV{}, [O.Found.i(x10), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +r10 = O.UOp.new(O.Found.ar(r09), O.OpsDIV{}, [O.Found.i(x10), O.Found.i(cm7)], O.ANone{}, O.TNone{})
  +r11 = O.UOp.new(O.Found.ar(r10), O.OpsDIV{}, [O.Found.i(x10), O.Found.i(c0)], O.ANone{}, O.TNone{})
  +r12 = O.UOp.new(O.Found.ar(r11), O.OpsDIV{}, [O.Found.i(i10), O.Found.i(c7)], O.ANone{}, O.TNone{})
  +r13 = O.UOp.new(O.Found.ar(r12), O.OpsDIV{}, [O.Found.i(c6), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +r14 = O.UOp.new(O.Found.ar(r13), O.OpsMOD{}, [O.Found.i(c6), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +r15 = O.UOp.new(O.Found.ar(r14), O.OpsDIV{}, [O.Found.i(cm7), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +r16 = O.UOp.new(O.Found.ar(r15), O.OpsMOD{}, [O.Found.i(cm7), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +r17 = O.UOp.new(O.Found.ar(r16), O.OpsMOD{}, [O.Found.i(pp), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +r18 = O.UOp.new(O.Found.ar(r17), O.OpsMOD{}, [O.Found.i(pz), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +r19 = O.UOp.new(O.Found.ar(r18), O.OpsDIV{}, [O.Found.i(pp), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +r20 = O.UOp.new(O.Found.ar(r19), O.OpsMOD{}, [O.Found.i(pq), O.Found.i(c4)], O.ANone{}, O.TNone{})
  +r21 = O.UOp.new(O.Found.ar(r20), O.OpsMOD{}, [O.Found.i(px), O.Found.i(c4)], O.ANone{}, O.TNone{})
# TODO(p3) divandmod.py:13  symbol=fold_divmod_general  the RANGE HALF of `x//y` being a point -- PORTED for
#   CONST/CONST only, where `_min_max` (ops.py:1127) is four identical `a//b` and
#   MEASURED FALSE (2026-11-06): THE PORT HAS `F.UOp.vmin`/`F.UOp.vmax`
# TODO(p3) divandmod.py:15-17  symbol=fold_divmod_general  `# split uops for the rest of the processing` --
# TODO(p3) divandmod.py:13-15  symbol=fold_divmod_general  a FLOAT CONST -- `_min_max` returns PyConst and
#  Constant Denominator Rules  -- divandmod.py:21-70. These rules strictly
# DONE(p3) divandmod.py:23-25 `nested_div: (x%(k*c))//c -> (x//c)%k (requires k>0);
#   `x.src[1].divides(c)`. THE WALL THIS NAMED IS MEASURED FALSE (2026-11-06): `divides` IS
#   MEASURED CASES -- `(x*4).divides(4)` IS `MUL(x, 1)`, `(x*4+8).divides(4)` IS
#   PORTED (2026-11-25) AS `dm_nd.*`, AND IT NEEDS `divides` ALONE: `k` IS
#   `x.src[1].divides(c)` AND IT IS A CONST QUOTIENT, SO `k.vmin > 0` IS A CONST's
#   VALUE AND NOT A `vmin` FOLD.  AND THE ARM IS BEFORE `remove_nested_mod`
#   (divandmod.py:23 vs :26) AND THE PORT's LADDER KEEPS THAT ORDER.  AND `k = 1`
#   STILL FIRES, BECAUSE UPSTREAM's TEST IS `k.vmin > 0` AND `1 > 0` IS TRUE --
#   MEASURED 2026-11-25: UPSTREAM ANSWERS `MOD(DIV(x,c8),c1)`.
#   THE ROWS ARE `gates/divandmod-cases.rows`'s FIVE `nd_*` ROWS AND THE PLANT's
#   CASE 10 PROVES THE POSITIVE-QUOTIENT GUARD IS LOAD-BEARING.
# DONE(p3) divandmod.py:27-35 `remove_nested_mod in sum: (a%4 + b)%2 -> (a+b)%2` --
# DONE(p3) divandmod.py:72-77  symbol=fold_divmod_general  `divide_by_gcd: x//y ->
#   (x//gcd)//(y//gcd)` -- AND THE MOD HALF (`ret*gcd`) IS PORTED WITH IT,
#   AND THE DIFFERENTIAL GATE'S ROWS ARE `gates/divandmod-cases.rows`'s
#   `gcdmod_fires` AND `gcddiv_fires`.
# DONE(p3) divandmod.py:38-49  symbol=fold_divmod_general  `Shared decomposition for folding rules` and :42-49
#   PORTED (2026-11-27) AS `dm_cg.*` AND THE ROWS ARE `gates/divandmod-cases.rows`'s
#   NINE `cg_*` ROWS AND THE PLANT's CASES 15, 16 AND 17 PROVE THE ARM, ITS
#   TWO-CHOICE TEST AND ITS ARENA THREADING ARE LOAD-BEARING.  AND THE
#   PRODUCT IS THE MASKS OVER THE FACTORS -- BEND REFUSES MUTUAL RECURSION, SO
#   A BACKTRACKING SEARCH CANNOT BE WRITTEN, AND THE MASKS' ORDER IS
#   `itertools.product`'s ORDER (THE FIRST FACTOR IS THE MOST SIGNIFICANT BIT)
#   -- AND THE TWO CHOICES PER FACTOR ARE `(r, r-c)` ON A TIE AND
#   `min(r, r-c, key=abs)` OTHERWISE.  AND THE WALL WAS THE PORT's OWN ARENA
#   CONVENTION AND NOT THE PRODUCT: `O.UOp.alu` AND `O.UOp.const` TAKE A
#   PLAIN ARENA (ops.bend:2020, :2139) AND THE GROWTH IS NOT THREADED
#   BACK, SO A NODE BUILT IN A CALLER's ARENA LIVES IN A BRANCH AND THE
#   FOLD NEVER SEES IT -- AND A `None` BOUND READS AS "NOT NEGATIVE", SO THE
#   ARM SILENTLY NEVER FIRES.  SO EVERY NODE HERE IS BUILT IN THE PREVIOUS
#   NODE's OWN ARENA (`O.Found.ar(x)`) AND THE FOLD IS GIVEN THE NODE's OWN
#   ARENA.
# TODO(p3) divandmod.py:51-65 `nest_by_factor: x//c -> (x//f)//(c//f),
#   AND ITS WALL IS MEASURED (2026-11-27) AND IT IS THE RECURSION'S
#   SHAPE: THE ARM CALLS `fold_divmod_general(x//div)` (divandmod.py:61) AND
#   BEND REFUSES MUTUAL RECURSION.  AND BEND DOES TAKE A FUNCTION AS A
#   PARAMETER (SO THE RECURSION *COULD* BE A VALUE) BUT A SELF REFERENCE
#   PASSED AS A VALUE IS REFUSED -- "expected : a call smaller than rec(x) ...
#   observed : rec" -- AND IT IS REFUSED WITH THE RECURSION AS THE LAST
#   ARGUMENT AND A SHRINKING ARGUMENT BEFORE IT.  SO THE ONLY WAY LEFT IS TO
#   INLINE THE LADDER INTO ONE SELF-RECURSIVE DEF, AND THE ARM IS NOT PORTED
#   UNTIL THAT SHAPE IS DECIDED.  AND ITS OTHER TWO PIECES ARE MEASURED
#   AVAILABLE: THE PORT HAS `H.gcd` (helpers.py:2165), `O.UOp.backward_slice`
#   (ops.py:264) AND `O.UOp.usum` -- AND WHAT IS NOT PORTED IS CPYTHON's SET
#   (WHOSE ITERATION ORDER THE ANSWER'S `min` OVER THE SIZE DEPENDS ON ONLY ON
#   A TIE) AND `x.ufix` (WHICH IS A CONST IN THE PORT's `weakint` WORLD).
#
#   AND THE ARM IS A REAL GAP AND NOT A COSMETIC ONE: MEASURED 2026-11-27,
#   THE PORT ANSWERS `nofold` FOR `(a*4 + b)//12` (a IN [-10, 10], b IN
#   [0, 3]) WHERE UPSTREAM ANSWERS `DIV(...,c3)` -- AND THAT SHAPE IS
#   UPSTREAM's OWN TEST (`test/null/test_uop_symbolic.py:608`) -- AND THE ROW IS
#   NOT IN `gates/divandmod-cases.rows` BECAUSE THAT FILE's OWN RULE IS "A
#   CASE THAT REACHES AN ARM THE PORT DOES NOT HAVE IS NOT IN THIS FILE".
#  Variable Denominator / Fallback Rules  -- divandmod.py:72-96. These rules
# PORTED: divandmod.py:78-96  `factor_remainder: (d*x+y)//d -> x+y//d` -- AND
#   THE ARM IS IN `tinybendygrad/uop/divandmod.bend` AS `dm_fr.*` AND THE
#   DIFFERENTIAL ROWS ARE `gates/divandmod-cases.rows`'s `fr_*` ROWS.  MEASURED
#   2026-11-25: A CONST DIVISOR PUTS THE ARM BEHIND `divide_by_gcd`
#   (divandmod.py:72-76) WHEN THE GCD IS NOT A BARE `CONST` -- AND THE GCD IS
#   `uops[0].const_like(gcd)` (ops.py:1037), SO IT IS A BARE `CONST` WHEN
#   `uops[0]`'s `_shape` IS `()` -- A VARIABLE DERIVATION -- AND THEN THE ARM
#   IS REACHED.  MEASURED 2026-11-25: `(6a+b)//4` REACHES IT AND ANSWERS
#   `ADD(DIV(ADD(ADD(ADD(c0,MUL(MUL(a,c1),c2)),b),c0),c4),ADD(c0,MUL(MUL(a,c1),c1)))`.
#   AND THE PORT's `quo`/`rem` LISTS HOLD INDICES AND AN INDEX IS ONLY
#   MEANINGFUL IN ITS OWN ARENA, AND `UOp.divides` AND `UOp.alu` GROW THE
#   ARENA -- SO THE TWO LISTS' TERMS WERE BUILT IN TWO BRANCHES OF ONE ARENA
#   AND READ EACH OTHER's INDICES, AND A STALE ARENA READS THE ARENA's BOTTOM
#   NOOP NODE.  THE FIX IS ONE CHAIN: EVERY NODE IS BUILT FROM THE PREVIOUS
#   NODE's ARENA.  AND THE PLANT's CASE 12 PROVES IT IS LOAD-BEARING.
#   AND UPSTREAM's OWN TEST (`test/null/test_uop_symbolic.py:584`) USES
#   `d = Variable("d", 1, 10)`.
#   AND THE PORT's `UOp.gcd` STILL COUNTS THE UNPEELED TERMS WHERE
#   UPSTREAM COUNTS THE PEELED ONES, SO THE TWO GCDs DIFFER IN SHAPE ON A
#   TERM THAT IS NOT A CONST -- AND THAT DIVERGENCE IS WHAT PUTS THE PORT's
#   `divide_by_gcd` ARM OUT OF REACH WHERE UPSTREAM's IS NOT.
# TODO(p3) divandmod.py:11  symbol=fold_divmod_general  the `raise` itself -- Python's
#   * `_min_max` (ops.py:1104) IS `fold.bend:7306` ("DONE(p3) ops.py:1094 def _min_max"), AND
#     the header above already said "the `_min_max` wall is measured FALSE (2026-11-06)".
#   1. `UOp.gcd` (ops.py:1073) AND `UOp.divide_exact` (ops.py:1079) -- AND THEY ARE ONE
#      HASHABLE BY IDENTITY (`ops.py:219-220`: `__hash__ = tuple.__hash__` AND
#      CONTAINER AND NOT ABOUT A CAPABILITY.
#   2. `simplify` / `ssimplify` (ops.py:513/520) IS WHAT `fold_divmod_general` LINE 78
  +r22 = O.UOp.new(O.Found.ar(r21), O.OpsDIV{}, [O.Found.i(x10), O.Found.i(c7), O.Found.i(c1)], O.ANone{}, O.TNone{})
  +r23 = O.UOp.new(O.Found.ar(r22), O.OpsDIV{}, [O.Found.i(px), O.Found.i(py)], O.ANone{}, O.TNone{})
  +r24 = O.UOp.new(O.Found.ar(r23), O.OpsMOD{}, [O.Found.i(px), O.Found.i(py)], O.ANone{}, O.TNone{})
  +r25 = O.UOp.new(O.Found.ar(r24), O.OpsDIV{}, [O.Found.i(px), O.Found.i(py05)], O.ANone{}, O.TNone{})
  Gate{O.Found.ar(r25), [O.Found.i(r00), O.Found.i(r01), O.Found.i(r02), O.Found.i(r03), O.Found.i(r04), O.Found.i(r05), O.Found.i(r06), O.Found.i(r07), O.Found.i(r08), O.Found.i(r09), O.Found.i(r10), O.Found.i(r11), O.Found.i(r12), O.Found.i(r13), O.Found.i(r14), O.Found.i(r15), O.Found.i(r16), O.Found.i(r17), O.Found.i(r18), O.Found.i(r19), O.Found.i(r20), O.Found.i(r21), O.Found.i(r22), O.Found.i(r23), O.Found.i(r24), O.Found.i(r25)]}

# THE TABLE IS IN `.agents/slop/tables/uop-divandmod-858.md` -- NOT PORTED, one line each, with the WALL and the phase that owns it. The block
def fx(g: Gate) -> F.Folded:
  F.folded(Gate.ar(g))

def rw(+g: Gate, n: U32) -> P.Hit:
  P.div_and_mod_symbolic(fx(g), dm_root(g, n))

def t_on(g: Gate, n: U32) -> U32: P.Hit.on(rw(g, n))

def t_out.go(on: U32, +h: P.Hit) -> String:
  match on:
    case 0: "none"
    case _: P.dm_sh2(P.Hit.ar(h), P.Hit.i(h))

def t_out.put(+h: P.Hit) -> String:
  t_out.go(P.Hit.on(h), h)

def t_out(g: Gate, n: U32) -> String: t_out.put(rw(g, n))

def t_grown.put(+h: P.Hit, g: Gate) -> U32:
  U32.sub(O.Arena.n(P.Hit.ar(h)), O.Arena.n(Gate.ar(g)))

def t_grown(+g: Gate, n: U32) -> U32: t_grown.put(rw(g, n), g)

# `y.vmin==y.vmax==0` -- divandmod.py:11, which Python RAISES on.
def t_zero.put(b: Bool) -> U32:
  match b:
    case True{}: 1
    case False{}: 0

def t_zero(n: U32) -> U32:
  t_zero.put(P.dm_zero(Gate.ar(trees()), dm_root(trees(), n)))

def t_nrules() -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, O.PMEntrys.es(P.dm_table())))

def t_nroots() -> U32: nroots(trees())
