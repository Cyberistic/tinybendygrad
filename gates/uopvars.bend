# uopvars.bend -- the PORT lane of the `is_variable` / `unbound` / `variables`
# parity gate. tinygrad/uop/ops.py:1009, :1027 and :1037.
#
#   .venv/bin/python gates/uopvars-gate.py
#
# WHAT IT MEASURES, AND WHY THESE THREE NAMES. `codegen/__init__.bend`'s
# `resolve_linear_call` stands on `variables()`, which stands on `is_variable`
# and `unbound`. They were WALL C of that file's deferral and all three were
# absent; a `variables()` that drops one of its two arms answers a PLAUSIBLE
# parameter set and is wrong, so the rows below are what make the arms visible.
#
# THE FOUR CONJUNCTS OF `is_variable` ARE ONE ROW EACH, because a conjunction
# with one row that is only ever True cannot say WHICH conjunct fired:
#   op is PARAM · vmin_vmax is Some · addrspace is ALU · _shape == ()
# `iv_alu_img` is the SHAPE conjunct and not a fifth fixture: an image2d PARAM
# has a range and an ALU addrspace and its shape is (h, w, 4), so it is the ONLY
# fixture where the last conjunct is the one that answers False.
#
# `iv_alu_bound` is True AND `ub_*` is why: a BOUND Variable is still a Variable
# (`val` is not a conjunct). `unbound()` is what makes the set dedup a bound
# Variable against its unbound form, so `ub_same_as_unbound` asks IDENTITY and
# not equality of fields -- the port's `U32` index is the hash-consed key.
#
# THE ARENA IS READ FROM THE ANSWER AND NOT FROM THE FIXTURE
# (`F.VarR.ar(r)`), and this gate found out why: `variables` MINTS, `UOp.new`
# APPENDS, and the first draft read the caller's pre-growth arena. Every COUNT
# row was right and `vs_dev_*` answered NA -- a node that is unreachable while
# the count says it exists.
import Base
import ./../tinybendygrad/helpers.bend as H
import ./../tinybendygrad/LAWS/spec.bend as SP
import ./../tinybendygrad/uop/ops.bend as O
import ./../tinybendygrad/uop/fold.bend as F
import ./../tinybendygrad/codegen/__init__.bend as SC
import ./../tinybendygrad/codegen/__init__.bend as CG

def bf(v: Bool) -> String: Bool.pick(String, v, "1", "0")

def rng(hi: U32) -> Maybe<&2, O.PyRange>: Some{O.PyRange{H.i64_zero(), H.i64_of_i32(hi)}}

def pa(slot: U32, r: Maybe<&2, O.PyRange>, ad: SP.Addr, val: Maybe<&2, O.Const>, nm: Maybe<&2, String>) -> O.ParamArg:
  O.ParamArg{slot, SP.int32(), r, nm, ad, None{}, False{}, None{}, None{}, False{}, val, None{}}

# the ONE fixture whose shape is not `()`, so the fourth conjunct is the answer
def pa_img(slot: U32, r: Maybe<&2, O.PyRange>) -> O.ParamArg:
  O.ParamArg{slot, SP.int32(), r, None{}, SP.Aalu{}, None{}, False{}, Some{O.Img{2, 2}}, None{}, False{}, None{}, None{}}

def param(ar: O.Arena, +p: O.ParamArg) -> O.Found:
  O.UOp.new(ar, O.OpsPARAM{}, Nil{}, O.AParam{p}, O.TNone{})

def varpa(hi: U32, val: Maybe<&2, O.Const>) -> O.ParamArg:
  pa(3, rng(hi), SP.Aalu{}, val, Some{"v"})

def ivrow(nm: String, +f: O.Found) -> IO(Unit):
  +ar = O.Found.ar(f)
  +x = F.folded(ar)
  +tb = F.Folded.t(x)
  IO.print(String.concat([nm, "=", bf(F.UOp.is_variable(ar, tb, O.Found.i(f)))]))

# ---- unbound (leaf helpers first: Bend is defined-before-use) --------------
def ubval_of(m: Maybe<&2, O.Const>) -> String:
  match m:
    case None{}: "1"
    case Some{_}: "0"

def ubval(arg: O.Arg) -> String:
  match arg:
    case O.AParam{p}: ubval_of(O.ParamArg.val(p))
    case _: "NA"

def ubname_of(m: Maybe<&2, String>) -> String:
  match m:
    case None{}: "none"
    case Some{s}: s

def ubname(arg: O.Arg) -> String:
  match arg:
    case O.AParam{p}: ubname_of(O.ParamArg.name(p))
    case _: "NA"

# `a0` BOUND and `a1` unbound, BOTH in one arena: `ub_same_as_unbound` is then
# "did `unbound(a0)` INTERN onto the node that already existed", which is the
# property upstream's `set` relies on and which a rebuild-by-fields cannot have.
def ubrows() -> IO(Unit):
  +a0 = param(O.Arena.empty(), varpa(10, Some{O.CInt{H.i64_of_i32(5)}}))
  +a1 = param(O.Found.ar(a0), varpa(10, None{}))
  +ub = F.UOp.unbound(O.Found.ar(a1), O.Found.i(a0))
  +ar = O.Found.ar(ub)
  +arg = O.Node.arg(O.Arena.node(ar, O.Found.i(ub)))
  do IO<Unit>:
    p : Unit <- IO.print(String.concat(["ub_val_none=", ubval(arg)]))
    q : Unit <- IO.print(String.concat(["ub_name_kept=", ubname(arg)]))
    IO.print(String.concat(["ub_same_as_unbound=", bf(U32.is_eq(O.Found.i(ub), O.Found.i(a1)))]))

# ---- variables -------------------------------------------------------------
def vslen(m: Maybe<&2, F.VarR>) -> String:
  match m:
    case None{}: "NONE"
    case Some{r}: U32.show(U32.from_nat(List.length(&2, U32, F.VarR.xs(r))))

def vsrow(nm: String, +f: O.Found) -> IO(Unit):
  +ar = O.Found.ar(f)
  +x = F.folded(ar)
  +tb = F.Folded.t(x)
  IO.print(String.concat([nm, "=", vslen(F.UOp.variables(ar, tb, O.Found.i(f), O.Arena.budget(ar)))]))

def oneof_go(xs: List<&2, U32>) -> Maybe<&2, U32>:
  match xs:
    case Nil{}: None{}
    case x <> _: Some{x}

def devvmax_r(r: O.PyRange) -> String:
  match r:
    case O.PyRange{lo, hi}: String.concat([H.i64_text(lo), "..", H.i64_text(hi)])

def devvmax_of(m: Maybe<&2, O.PyRange>) -> String:
  match m:
    case None{}: "none"
    case Some{r}: devvmax_r(r)

def devvmax(arg: O.Arg) -> String:
  match arg:
    case O.AParam{p}: devvmax_of(O.ParamArg.vmin_vmax(p))
    case _: "NA"

def devname_of(m: Maybe<&2, String>) -> String:
  match m:
    case None{}: "none"
    case Some{s}: s

def devname(arg: O.Arg) -> String:
  match arg:
    case O.AParam{p}: devname_of(O.ParamArg.name(p))
    case _: "NA"

def oneof_h.of(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{i}: i
    case None{}: 0

def oneof_h(xs: List<&2, U32>) -> U32:
  oneof_h.of(oneof_go(xs))

def devrows_vm(+r: F.VarR) -> String:
  devvmax(O.Node.arg(O.Arena.node(F.VarR.ar(r), oneof_h(F.VarR.xs(r)))))

def devrows_nm(+r: F.VarR) -> String:
  devname(O.Node.arg(O.Arena.node(F.VarR.ar(r), oneof_h(F.VarR.xs(r)))))

def devrows_v(m: Maybe<&2, F.VarR>) -> String:
  match m:
    case None{}: "MISSING"
    case Some{r}: devrows_vm(r)

def devrows_n(m: Maybe<&2, F.VarR>) -> String:
  match m:
    case None{}: "MISSING"
    case Some{r}: devrows_nm(r)

# THE ARENA IS `F.VarR.ar(r)`, THE GROWN ONE. Reading the fixture's arena here is
# the defect this gate found, so this def is where a regression would go red.
def devrows(+f: O.Found) -> IO(Unit):
  +ar = O.Found.ar(f)
  +x = F.folded(ar)
  +tb = F.Folded.t(x)
  +m = F.UOp.variables(ar, tb, O.Found.i(f), O.Arena.budget(ar))
  do IO<Unit>:
    p : Unit <- IO.print(String.concat(["vs_dev_count=", vslen(m)]))
    q : Unit <- IO.print(String.concat(["vs_dev_vmax=", devrows_v(m)]))
    IO.print(String.concat(["vs_dev_name=", devrows_n(m)]))

# ---- fixtures --------------------------------------------------------------
def vvar(nm: String, hi: U32) -> O.Found:
  O.UOp.variable(O.Arena.empty(), nm, H.i64_zero(), H.i64_of_i32(hi), SP.weakint())

def v2same() -> O.Found:
  +a = vvar("v", 7)
  O.UOp.new(O.Found.ar(a), O.OpsADD{}, [O.Found.i(a), O.Found.i(a)], O.ANone{}, O.TNone{})

def v2diff() -> O.Found:
  +a = vvar("v", 7)
  +w = O.UOp.variable(O.Found.ar(a), "w", H.i64_zero(), H.i64_of_i32(3), SP.weakint())
  O.UOp.new(O.Found.ar(w), O.OpsADD{}, [O.Found.i(a), O.Found.i(w)], O.ANone{}, O.TNone{})

def vrng(at: O.AxisType) -> O.Found:
  +c = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(8)}}, O.TNone{})
  O.UOp.new.shp(O.Found.ar(c), O.OpsRANGE{}, [O.Found.i(c)], O.ARange{[0], at}, O.TNone{}, 0)

# the range and a variable TOGETHER, so `vs_device` is 2 and `vs_weak` is 1:
# the difference is the AXIS, not the presence of the range
def vrngvar(at: O.AxisType) -> O.Found:
  +r = vrng(at)
  +v = O.UOp.variable(O.Found.ar(r), "v", H.i64_zero(), H.i64_of_i32(7), SP.weakint())
  O.UOp.new(O.Found.ar(v), O.OpsADD{}, [O.Found.i(r), O.Found.i(v)], O.ANone{}, O.TNone{})


# ---- `binds` -- the CONSUMER, schedule/__init__.py:104-106 -------------------
# Four params on ONE call, chosen so the FILTER and the VALUE disagree:
#   slot 0  ALU variable, UNBOUND  -> a bind, value is ITSELF
#   slot 1  ALU variable, BOUND    -> a bind, value is the UNBOUND TWIN
#   slot 2  ALU PARAM, NO RANGE    -> a bind, value is ITSELF (the filter does not read vmin_vmax)
#   slot 3  GLOBAL PARAM           -> NOT a bind
# `lb_k1_unbound` is the one row a "return x" implemention cannot pass, and
# `lb_k2_self` is the one a "always unbound" implementation cannot pass.
type LBFx is Data:
  LBFx{f: O.Found, a0: U32, a1: U32, a2: U32, a3: U32}

def LBFx.f(x: LBFx) -> O.Found:
  match x:
    case LBFx{f, a0, a1, a2, a3}: f

def LBFx.a0(x: LBFx) -> U32:
  match x:
    case LBFx{f, a0, a1, a2, a3}: a0

def LBFx.a1(x: LBFx) -> U32:
  match x:
    case LBFx{f, a0, a1, a2, a3}: a1

def LBFx.a2(x: LBFx) -> U32:
  match x:
    case LBFx{f, a0, a1, a2, a3}: a2

# THE FIXTURE CARRIES ITS OWN INDICES. A row that hardcodes the arena position of
# `a0` is a row about the arena's allocation order, not about `binds` -- MEASURED:
# the first draft asserted `binds[0] == 1` and the arena gave `2`, so the row went
# red while the DEF was right.
def lbcall() -> LBFx:
  +body = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_zero()}}, O.TNone{})
  +a0 = param(O.Found.ar(body), pa(0, rng(7), SP.Aalu{}, None{}, Some{"a"}))
  +a1 = param(O.Found.ar(a0), pa(1, rng(7), SP.Aalu{}, Some{O.CInt{H.i64_of_i32(3)}}, Some{"b"}))
  +a2 = param(O.Found.ar(a1), pa(2, None{}, SP.Aalu{}, None{}, Some{"c"}))
  +a3 = param(O.Found.ar(a2), pa(3, None{}, SP.AGlobal{}, None{}, Some{"d"}))
  +c = O.UOp.new(O.Found.ar(a3), O.OpsCALL{},
    [O.Found.i(body), O.Found.i(a0), O.Found.i(a1), O.Found.i(a2), O.Found.i(a3)], O.ANone{}, O.TNone{})
  LBFx{c, O.Found.i(a0), O.Found.i(a1), O.Found.i(a2), O.Found.i(a3)}

# `Map.get` answers a `Sigma`, not the value -- `render.bend:1039`'s `ctx_get.of`
# is the tree's own projection, and this is the same match.
def lbget.of(r: Sigma<&1, &1, Map<&2, U32>, _ => U32>) -> U32:
  match r:
    case Tuple{m, v}: v

def lbget(+m: Map<&2, U32>, k: String) -> U32:
  lbget.of(Map.get(U32, O.ParamArg.no_slot(), m, k))

def lbval(arg: O.Arg) -> String:
  match arg:
    case O.AParam{p}: ubval_of(O.ParamArg.val(p))
    case _: "NA"

# 9 is a slot the call never names (must SURVIVE); 0 is a slot the call DOES bind
# (must be OVERRIDDEN). Both are 42/41, which no node index is, so a leaked outer
# value cannot be mistaken for the inner one.
def lbouter() -> Map<&2, U32>:
  Map.set(&2, U32, Map.set(&2, U32, Map.new(&2, U32), "9", 42), "0", 41)

def lbrows(+fx: LBFx) -> IO(Unit):
  +f = LBFx.f(fx)
  +lb = SC.sc_linear_binds_outer(lbouter(), O.Found.ar(f), O.Found.i(f))
  +ar = SC.LinBinds.ar(lb)
  +m = SC.LinBinds.m(lb)
  do IO<Unit>:
    p1 : Unit <- IO.print(String.concat(["lb_k0_self=", bf(U32.is_eq(lbget(m, "0"), LBFx.a0(fx)))]))
    p2 : Unit <- IO.print(String.concat(["lb_k1_moved=", bf(Bool.not(U32.is_eq(lbget(m, "1"), LBFx.a1(fx))))]))
    p3 : Unit <- IO.print(String.concat(["lb_k1_unbound=", lbval(O.Node.arg(O.Arena.node(ar, lbget(m, "1"))))]))
    p4 : Unit <- IO.print(String.concat(["lb_k2_self=", bf(U32.is_eq(lbget(m, "2"), LBFx.a2(fx)))]))
    p5 : Unit <- IO.print(String.concat(["lb_gone=", bf(U32.is_eq(lbget(m, "3"), O.ParamArg.no_slot()))]))
    p6 : Unit <- IO.print(String.concat(["lb_outer_keep=", bf(U32.is_eq(lbget(m, "9"), 42))]))
    IO.print(String.concat(["lb_outer_over=", bf(U32.is_eq(lbget(m, "0"), LBFx.a0(fx)))]))


# ---- `subs` -- the SECOND consumer, schedule/__init__.py:109 -----------------
# `si.src` is ALL of src (the CALL BODY included); `binds` walks `src[1:]`.
# So `subs_body` is the row a port that copied `binds`'s slice cannot pass: the
# body's variable is on `src[0]` and a `src[1:]` walk never sees it.
type SubFx is Data:
  SubFx{f: O.Found, v0: U32, v2: U32}

def SubFx.f(x: SubFx) -> O.Found:
  match x:
    case SubFx{f, v0, v2}: f

def SubFx.v0(x: SubFx) -> U32:
  match x:
    case SubFx{f, v0, v2}: v0

def SubFx.v2(x: SubFx) -> U32:
  match x:
    case SubFx{f, v0, v2}: v2

# the body holds slot 2's ALU variable; the call's one positional src is slot 0's
def subscall() -> SubFx:
  +v2 = param(O.Arena.empty(), pa(2, rng(3), SP.Aalu{}, None{}, None{}))
  +body = O.UOp.new(O.Found.ar(v2), O.OpsADD{}, [O.Found.i(v2), O.Found.i(v2)], O.ANone{}, O.TNone{})
  +v0 = param(O.Found.ar(body), pa(0, rng(7), SP.Aalu{}, None{}, None{}))
  +c = O.UOp.new(O.Found.ar(v0), O.OpsCALL{}, [O.Found.i(body), O.Found.i(v0)], O.ANone{}, O.TNone{})
  SubFx{c, O.Found.i(v0), O.Found.i(v2)}

def subsonly(k: String, v: U32) -> Map<&2, U32>:
  Map.set(&2, U32, Map.new(&2, U32), k, v)

def subsget.of(m: Maybe<&2, SC.LinBinds>, k: String) -> U32:
  match m:
    case None{}: O.ParamArg.no_slot()
    case Some{lb}: SC.sc_mapget(SC.LinBinds.m(lb), k)

def subsget(m: Maybe<&2, SC.LinBinds>, k: String) -> U32:
  subsget.of(m, k)

# PRESENCE, NOT VALUE, AND THE PLANT IS WHY. `sc_mapget` answers the NO-SLOT
# sentinel for an absent key, so "absent" and "present and mapped to the sentinel"
# are the SAME U32 -- which made `subs_miss` a row that a port DROPPING the
# membership test could not turn red. MEASURED: that plant moved 0 of 31 rows
# before this changed. `Map.has` answers a Sigma whose second component is the Bool.
def subshas.of2(r: Sigma<&1, &1, Map<&2, U32>, _ => Bool>) -> Bool:
  match r:
    case Tuple{m, v}: v

def subshas.of(m: Maybe<&2, SC.LinBinds>, k: String) -> Bool:
  match m:
    case None{}: False{}
    case Some{lb}: subshas.of2(Map.has(&2, U32, SC.LinBinds.m(lb), k))

def subshas(m: Maybe<&2, SC.LinBinds>, k: String) -> Bool:
  subshas.of(m, k)

def subsrows(+fx: SubFx) -> IO(Unit):
  +f = SubFx.f(fx)
  +ar = O.Found.ar(f)
  +si = O.Found.i(f)
  do IO<Unit>:
    p1 : Unit <- IO.print(String.concat(["subs_body=",
      bf(U32.is_eq(subsget(SC.sc_apply_subs(ar, si, subsonly("2", 99)), U32.show(SubFx.v2(fx))), 99))]))
    p2 : Unit <- IO.print(String.concat(["subs_hit=",
      bf(U32.is_eq(subsget(SC.sc_apply_subs(ar, si, subsonly("0", 88)), U32.show(SubFx.v0(fx))), 88))]))
    p3 : Unit <- IO.print(String.concat(["subs_miss=",
      bf(Bool.not(subshas(SC.sc_apply_subs(ar, si, subsonly("1", 77)), U32.show(SubFx.v0(fx)))))]))
    IO.print(String.concat(["subs_none=",
      bf(Bool.not(subshas(SC.sc_apply_subs(ar, si, Map.new(&2, U32)), U32.show(SubFx.v0(fx)))))]))


# ---- `UOp.substitute` -- ops.py:514, the def `apply_binds` arm 3 calls --------
# THREE ROWS FOR THE THREE THINGS `bottom_up=True` DOES, each a property a
# plausible implementation gets wrong:
#   sub_none   an EMPTY dvars answers THE SAME NODE (upstream's identity filter)
#   sub_src    the consumer's src IS the replacement (stage 1 rebuilds `new_n`)
#   sub_chain  `{v:w, w:c}` answers `c` and NOT `w` (the per-node FIXPOINT)
# `dvars` IS KEYED BY NODE, not by slot: `_substitute` is `ctx.get(x)` over UOps.
type SubF is Data:
  SubF{ar: O.Arena, g: U32, v: U32, c: U32, w: U32}

def SubF.g(x: SubF) -> U32:
  match x:
    case SubF{ar, g, v, c, w}: g

def SubF.v(x: SubF) -> U32:
  match x:
    case SubF{ar, g, v, c, w}: v

def SubF.c(x: SubF) -> U32:
  match x:
    case SubF{ar, g, v, c, w}: c

def SubF.w(x: SubF) -> U32:
  match x:
    case SubF{ar, g, v, c, w}: w

def SubF.ar(x: SubF) -> O.Arena:
  match x:
    case SubF{ar, g, v, c, w}: ar

def subfx() -> SubF:
  +v = param(O.Arena.empty(), pa(0, rng(7), SP.Aalu{}, None{}, Some{"v"}))
  +w = param(O.Found.ar(v), pa(1, rng(7), SP.Aalu{}, None{}, Some{"w"}))
  +c2 = O.UOp.new(O.Found.ar(w), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(2)}}, O.TNone{})
  +g = O.UOp.new(O.Found.ar(c2), O.OpsADD{}, [O.Found.i(v), O.Found.i(c2)], O.ANone{}, O.TNone{})
  +c = O.UOp.new(O.Found.ar(g), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(9)}}, O.TNone{})
  SubF{O.Found.ar(c), O.Found.i(g), O.Found.i(v), O.Found.i(c), O.Found.i(w)}

def subsink.of(m: Maybe<&2, U32>) -> U32:
  match m:
    case None{}: O.ParamArg.no_slot()
    case Some{i}: i

# A `Data` RECORD AND NOT A TUPLE: the row reads the arena AND the index, so the
# value must be copyable, and a `Type` (a tuple) cannot be marked `+`. Same reason
# `Found` and `VarR` are records.
type SubR is Data:
  SubR{ar: O.Arena, i: U32}

def SubR.ar(x: SubR) -> O.Arena:
  match x:
    case SubR{ar, i}: ar

def SubR.i(x: SubR) -> U32:
  match x:
    case SubR{ar, i}: i

def subres(p: (O.Arena & Maybe<&2, U32> & Map<&2, U32>)) -> SubR:
  (ar, ms, m) = p
  SubR{ar, subsink.of(ms)}

def subrun(+fx: SubF, dv: Map<&2, U32>) -> SubR:
  subres(CG.UOp.substitute(SubF.ar(fx), SubF.g(fx), dv))

def subrows(+fx: SubF) -> IO(Unit):
  +kv = U32.show(SubF.v(fx))
  +kw = U32.show(SubF.w(fx))
  +dc = Map.set(&2, U32, Map.new(&2, U32), kv, SubF.c(fx))
  +dch = Map.set(&2, U32, Map.set(&2, U32, Map.new(&2, U32), kv, SubF.w(fx)), kw, SubF.c(fx))
  +r1 = subrun(fx, dc)
  +r2 = subrun(fx, dch)
  do IO<Unit>:
    p1 : Unit <- IO.print(String.concat(["sub_none=", bf(U32.is_eq(SubR.i(subrun(fx, Map.new(&2, U32))), SubF.g(fx)))]))
    p2 : Unit <- IO.print(String.concat(["sub_src=", bf(U32.is_eq(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(SubR.ar(r1), SubR.i(r1))), U32.to_nat(0)), 0), SubF.c(fx)))]))
    IO.print(String.concat(["sub_chain=", bf(U32.is_eq(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(SubR.ar(r2), SubR.i(r2))), U32.to_nat(0)), 0), SubF.c(fx)))]))


# ---- `apply_binds` ARM 3 -- __init__.py:110-111, the last piece ---------------
# `subs` + `s.substitute(subs)` + `si.replace(src=...)`. The CALL is `subscall()`'s
# (body slot 2, one positional src slot 0), so binding SLOT 0 must rewrite `src[1]`
# and leave `src[0]` alone -- `si.src` is ALL of src in both halves.
def ab3run(+fx: SubFx, binds: Map<&2, U32>) -> Maybe<&2, SC.SBind>:
  SC.sc_apply_binds3(O.Found.ar(SubFx.f(fx)), O.Found.i(SubFx.f(fx)), binds)

def ab3_src.of(m: Maybe<&2, SC.SBind>, +fx: SubFx) -> String:
  match m:
    case None{}: "NONE"
    case Some{+b}: bf(U32.is_eq(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(SC.SBind.ar(b), SC.SBind.i(b))), U32.to_nat(1)), 0), SubFx.v2(fx)))

def ab3_src(+fx: SubFx) -> String:
  ab3_src.of(ab3run(fx, subsonly("0", SubFx.v2(fx))), fx)

def ab3_body.of(m: Maybe<&2, SC.SBind>, +fx: SubFx) -> String:
  match m:
    case None{}: "NONE"
    case Some{+b}:
      bf(U32.is_eq(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(SC.SBind.ar(b), SC.SBind.i(b))), U32.to_nat(0)), 0),
                   Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(SubFx.f(fx)), O.Found.i(SubFx.f(fx)))), U32.to_nat(0)), 0)))

def ab3_body(+fx: SubFx) -> String:
  ab3_body.of(ab3run(fx, subsonly("0", SubFx.v2(fx))), fx)

def ab3_none.of(m: Maybe<&2, SC.SBind>, +fx: SubFx) -> String:
  match m:
    case None{}: "NONE"
    case Some{+b}: bf(U32.is_eq(SC.SBind.i(b), O.Found.i(SubFx.f(fx))))

def ab3_none(+fx: SubFx) -> String:
  ab3_none.of(ab3run(fx, Map.new(&2, U32)), fx)

def ab3rows(+fx: SubFx) -> IO(Unit):
  do IO<Unit>:
    p1 : Unit <- IO.print(String.concat(["ab3_src=", ab3_src(fx)]))
    p2 : Unit <- IO.print(String.concat(["ab3_body=", ab3_body(fx)]))
    IO.print(String.concat(["ab3_none=", ab3_none(fx)]))


# A NAMED variable is NOT substituted (`v.arg.name is None`), and `_device_num` --
# the one `variables()` MINTS -- is exactly the named one. `lbcall()`'s params are
# all named, so a binds map naming their slots produces an EMPTY subs.
def subs_named() -> String:
  +fx = lbcall()
  +bm = Map.set(&2, U32, Map.set(&2, U32, Map.new(&2, U32), "0", 88), "2", 99)
  bf(Bool.not(subshas(SC.sc_apply_subs(O.Found.ar(LBFx.f(fx)), O.Found.i(LBFx.f(fx)), bm), U32.show(LBFx.a0(fx)))))


# ---- `apply_binds`'s THREE ARMS, TESTED AT THE DISPATCH ---------------------
# NOT through `resolve_linear_call`: MEASURED, a row that goes through it measures
# `pm_post_sched_cache` -- the FIRST rewrite -- where tag 3 resolves a PARAM by
# slot, so `apply_binds` never sees the variable and TWO of my rows could not go
# red. Also MEASURED: my first fixture's "program" was a BARE `Ops.PROGRAM` and not
# a `CALL` whose body is one, so the arm-2 test was really testing arm 3.
#   ab_arm1  a CALL whose body is LINEAR is REFUSED (nested scope)
#   ab_arm2  a CALL whose body is PROGRAM answers ITSELF
#   ab_arm3  a node with a bound, UNNAMED variable in its src is substituted
type ABF is Data:
  ABF{ar: O.Arena, pc: U32, lc: U32, g: U32, pp: U32, px: U32}

def ABF.ar(x: ABF) -> O.Arena:
  match x:
    case ABF{ar, pc, lc, g, pp, px}: ar

def ABF.pc(x: ABF) -> U32:
  match x:
    case ABF{ar, pc, lc, g, pp, px}: pc

def ABF.lc(x: ABF) -> U32:
  match x:
    case ABF{ar, pc, lc, g, pp, px}: lc

def ABF.g(x: ABF) -> U32:
  match x:
    case ABF{ar, pc, lc, g, pp, px}: g

def ABF.px(x: ABF) -> U32:
  match x:
    case ABF{ar, pc, lc, g, pp, px}: px

def abfx() -> ABF:
  +pp = param(O.Arena.empty(), pa(0, rng(7), SP.Aalu{}, None{}, None{}))
  +progb = O.UOp.new(O.Found.ar(pp), O.OpsPROGRAM{}, Nil{}, O.ANone{}, O.TNone{})
  +pc = O.UOp.new(O.Found.ar(progb), O.OpsCALL{}, [O.Found.i(progb)], O.ANone{}, O.TNone{})
  +linb = O.UOp.new(O.Found.ar(pc), O.OpsLINEAR{}, Nil{}, O.ANone{}, O.TNone{})
  +lc = O.UOp.new(O.Found.ar(linb), O.OpsCALL{}, [O.Found.i(linb)], O.ANone{}, O.TNone{})
  +g = O.UOp.new(O.Found.ar(lc), O.OpsADD{}, [O.Found.i(pp), O.Found.i(pp)], O.ANone{}, O.TNone{})
  +px = param(O.Found.ar(g), pa(0, rng(9), SP.Aalu{}, None{}, None{}))
  ABF{O.Found.ar(px), O.Found.i(pc), O.Found.i(lc), O.Found.i(g), O.Found.i(pp), O.Found.i(px)}

def ab_arm2.of(m: Maybe<&2, SC.SBind>, +pc: U32) -> String:
  match m:
    case None{}: "0"
    case Some{+b}: bf(U32.is_eq(SC.SBind.i(b), pc))

def ab_arm2(+fx: ABF) -> String:
  ab_arm2.of(SC.sc_apply_binds(ABF.ar(fx), ABF.pc(fx), Map.new(&2, U32)), ABF.pc(fx))

# ARM 1 IS NO LONGER A REFUSAL: it RESOLVES the nested LINEAR call and answers the
# LINEAR, which is what upstream's `resolve_linear_call(si, binds)` answers. So this
# row can be compared against CPython instead of being `port_only`.
def ab_arm1.of(m: Maybe<&2, SC.SBind>) -> String:
  match m:
    case None{}: "0"
    case Some{+b}: bf(O.eq_op(SC.sc_op(SC.SBind.ar(b), SC.SBind.i(b)), O.OpsLINEAR{}))

def ab_arm1(+fx: ABF) -> String:
  m = SC.sc_apply_binds(ABF.ar(fx), ABF.lc(fx), Map.new(&2, U32))
  ab_arm1.of(m)

def ab_arm3.of(m: Maybe<&2, SC.SBind>, +px: U32) -> String:
  match m:
    case None{}: "0"
    case Some{+b}: bf(U32.is_eq(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(SC.SBind.ar(b), SC.SBind.i(b))), U32.to_nat(0)), 0), px))

def ab_arm3(+fx: ABF) -> String:
  ab_arm3.of(SC.sc_apply_binds(ABF.ar(fx), ABF.g(fx), subsonly("0", ABF.px(fx))), ABF.px(fx))

def abrows(+fx: ABF) -> IO(Unit):
  do IO<Unit>:
    p1 : Unit <- IO.print(String.concat(["ab_arm1=", ab_arm1(fx)]))
    p2 : Unit <- IO.print(String.concat(["ab_arm2=", ab_arm2(fx)]))
    IO.print(String.concat(["ab_arm3=", ab_arm3(fx)]))


# ---- `enter_calls` -- ops.py:1841, AND THE PORT ENTERED CALLS BY DEFAULT -------
# MEASURED 2026-11-03 on a CALL whose body is a slot-0 PARAM, `ctx=(px,)`, with `pp`
# and `px` DIFFERENT nodes (the first attempt interned them and the probe was
# vacuous -- a probe that cannot tell its two sides apart is not a probe):
#   ec_default  CPython's DEFAULT leaves the body UNTOUCHED; the port rewrote it
#   ec_enter    `enter_calls=True` rewrites it, on both sides
type ECF is Data:
  ECF{ar: O.Arena, call: U32, pp: U32, px: U32}

def ECF.ar(x: ECF) -> O.Arena:
  match x:
    case ECF{ar, call, pp, px}: ar

def ECF.call(x: ECF) -> U32:
  match x:
    case ECF{ar, call, pp, px}: call

def ECF.pp(x: ECF) -> U32:
  match x:
    case ECF{ar, call, pp, px}: pp

def ECF.px(x: ECF) -> U32:
  match x:
    case ECF{ar, call, pp, px}: px

def ecfx() -> ECF:
  +pp = param(O.Arena.empty(), pa(0, rng(7), SP.Aalu{}, None{}, None{}))
  +call = O.UOp.new(O.Found.ar(pp), O.OpsCALL{}, [O.Found.i(pp)], O.ANone{}, O.TNone{})
  +px = param(O.Found.ar(call), pa(0, rng(9), SP.Aalu{}, None{}, None{}))
  ECF{O.Found.ar(px), O.Found.i(call), O.Found.i(pp), O.Found.i(px)}

def ec_src0.of(m: Maybe<&2, U32>, +ar: O.Arena) -> U32:
  match m:
    case None{}: O.ParamArg.no_slot()
    case Some{s}: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(0)), 0)

def ec_default(+fx: ECF) -> String:
  +rw = CG.graph_rewrite(ECF.ar(fx), ECF.call(fx), CG.pm_post_sched_cache(), O.CArgs{[ECF.px(fx)]}, True{})
  bf(U32.is_eq(ec_src0.of(CG.Rewritten.sink(rw), CG.Rewritten.ar(rw)), ECF.pp(fx)))

def ec_enter(+fx: ECF) -> String:
  +rw = CG.graph_rewrite_ec(ECF.ar(fx), ECF.call(fx), CG.pm_post_sched_cache(), O.CArgs{[ECF.px(fx)]}, True{})
  bf(U32.is_eq(ec_src0.of(CG.Rewritten.sink(rw), CG.Rewritten.ar(rw)), ECF.px(fx)))

def ecrows(+fx: ECF) -> IO(Unit):
  do IO<Unit>:
    p1 : Unit <- IO.print(String.concat(["ec_default=", ec_default(fx)]))
    IO.print(String.concat(["ec_enter=", ec_enter(fx)]))


# `substitute` DOES NOT ENTER CALL BODIES BY DEFAULT (measured: `call.substitute({pp:c})`
# answers `src0 is pp`). `ecfx()` is the fixture -- a CALL whose body IS `pp`.
def sub_nocalls.of(m: (O.Arena & Maybe<&2, U32> & Map<&2, U32>), +pp: U32) -> String:
  (ar, ms, m2) = m
  match ms:
    case None{}: "0"
    case Some{s}: bf(U32.is_eq(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(0)), 0), pp))

def sub_nocalls(+fx: ECF) -> String:
  sub_nocalls.of(CG.UOp.substitute(ECF.ar(fx), ECF.call(fx), subsonly(U32.show(ECF.pp(fx)), ECF.px(fx))), ECF.pp(fx))


# THE NESTING, WHICH IS THE ONLY THING THAT EXERCISES `RJoin`. `abfx()`'s `lc` is a
# CALL whose body is a bare LINEAR; wrapping it in an OUTER LINEAR makes it a SRC, so
# `apply_binds` arm 1 fires INSIDE the loop and the continuation is a work item.
def ab_nest.of(m: Maybe<&2, SC.SBind>) -> String:
  match m:
    case None{}: "0"
    case Some{+b}:
      bf(O.eq_op(SC.sc_op(SC.SBind.ar(b), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(SC.SBind.ar(b), SC.SBind.i(b))), U32.to_nat(0)), 0)), O.OpsLINEAR{}))

def ab_nest() -> String:
  +fx = abfx()
  +ar = ABF.ar(fx)
  +outer = O.UOp.new(ar, O.OpsLINEAR{}, [ABF.lc(fx)], O.ANone{}, O.TNone{})
  +top = O.UOp.new(O.Found.ar(outer), O.OpsCALL{}, [O.Found.i(outer)], O.ANone{}, O.TNone{})
  ab_nest.of(SC.sc_resolve_linear_call(O.Found.ar(top), O.Found.i(top), Map.new(&2, U32)))


# ---- `CTX` -- THE TYPED REWRITER CONTEXT -------------------------------------
# `CArgs` IS ALREADY EXERCISED END TO END by `ec_enter`: tag 3 of
# `pm_post_sched_cache` reads `ctx[slot]` through `CTX.at`/`pm_r_param_m`, so the
# positional variant is measured by a row that AGREES WITH CPYTHON.
#
# `CNodes` HAS NO CPYTHON COUNTERPART -- upstream's ctx is an arbitrary Python
# object, and this type is the PORT's -- so `ctx_nodes` and `ctx_miss` are
# `port_only`: they pin that the node-keyed payload is present and that an ABSENT
# node answers `None{}` and not default `0` (`0` is a legal arena index, the trap
# `wr.rebuild.one` was fixed for).
def ctx_one.of(m: Maybe<&2, U32>, +want: U32) -> String:
  match m:
    case None{}: "0"
    case Some{i}: bf(U32.is_eq(i, want))

def ctx_one(m: Maybe<&2, U32>, +want: U32) -> String:
  ctx_one.of(m, want)

def ctx_nodes() -> String:
  +n = param(O.Arena.empty(), pa(0, rng(7), SP.Aalu{}, None{}, None{}))
  +m = Map.set(&2, U32, Map.new(&2, U32), U32.show(O.Found.i(n)), 7)
  ctx_one(O.CTX.at(O.CNodes{m}, 0n, O.Found.i(n)), 7)

def ctx_miss.of(m: Maybe<&2, U32>) -> String:
  match m:
    case None{}: "1"
    case Some{_}: "0"

def ctx_miss() -> String:
  +n = param(O.Arena.empty(), pa(0, rng(7), SP.Aalu{}, None{}, None{}))
  +m = Map.set(&2, U32, Map.new(&2, U32), "4294967295", 7)
  ctx_miss.of(O.CTX.at(O.CNodes{m}, 0n, O.Found.i(n)))


# ---- `canonicalize_call_body` -- __init__.py:203-205 -------------------------
# A CALL's body is rewritten with a FRESH `CallifyCtx`, so the `-1-len(allocs)`
# slot numbering RESTARTS per call body -- `ccb_nested` is the row that sees it.
def mkalloc(ar: O.Arena, slot: U32) -> O.Found:
  O.UOp.new(ar, O.OpsALLOC{}, Nil{}, O.AParam{pa(slot, None{}, SP.AGlobal{}, None{}, None{})}, O.TNone{})

def mksink(ar: O.Arena, +bo: U32) -> O.Found:
  O.UOp.new(ar, O.OpsSINK{}, [bo], O.ANone{}, O.TNone{})

def mkcall(ar: O.Arena, +bo: U32) -> O.Found:
  O.UOp.new(ar, O.OpsCALL{}, [bo], O.ANone{}, O.TNone{})

def ccb_slot.of(arg: O.Arg) -> U32:
  match arg:
    case O.AParam{q}: O.ParamArg.slot(q)
    case _: 111

# `src0` of the CALL is its BODY; the ALLOC is `src0` of that body, so the row
# descends one level per wrapper it built.
def ccb_src0_slot(+ar: O.Arena, +bo: U32) -> U32:
  ccb_slot.of(SC.sc_arg(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, bo)), U32.to_nat(0)), 0)))

def ccb_body_alloc_slot(+ar: O.Arena, +r: U32) -> U32:
  ccb_src0_slot(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, r)), U32.to_nat(0)), 0))

def ccb_one() -> String:
  +a = mkalloc(O.Arena.empty(), 3)
  +sk = mksink(O.Found.ar(a), O.Found.i(a))
  +c = mkcall(O.Found.ar(sk), O.Found.i(sk))
  +r = SC.canonicalize_call_body(O.Found.ar(c), O.Found.i(c))
  +ar = O.Found.ar(r)
  bf(U32.is_eq(ccb_body_alloc_slot(ar, O.Found.i(r)), O.ParamArg.no_slot()))


# THE CHAIN IS `CALL > SINK > CALL > SINK > ALLOC` (measured), so the inner call is
# `src0(src0(r))` and its body's ALLOC is two more levels down. THE FRESH CTX IS THE
# CLAIM: the inner ALLOC is `no_slot` AGAIN, not the one before it.
def ccb_nested() -> String:
  +ai = mkalloc(O.Arena.empty(), 5)
  +ski = mksink(O.Found.ar(ai), O.Found.i(ai))
  +ci = mkcall(O.Found.ar(ski), O.Found.i(ski))
  +so = mksink(O.Found.ar(ci), O.Found.i(ci))
  +co = mkcall(O.Found.ar(so), O.Found.i(so))
  +r = SC.canonicalize_call_body(O.Found.ar(co), O.Found.i(co))
  +ar = O.Found.ar(r)
  +inner = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, O.Found.i(r))), U32.to_nat(0)), 0))), U32.to_nat(0)), 0)
  bf(U32.is_eq(ccb_body_alloc_slot(ar, inner), O.ParamArg.no_slot()))

def main() -> IO(Unit):
  do IO<Unit>:
    a : Unit <- ivrow("iv_alu_range", param(O.Arena.empty(), pa(0, rng(10), SP.Aalu{}, None{}, None{})))
    b1 : Unit <- ivrow("iv_alu_norange", param(O.Arena.empty(), pa(1, None{}, SP.Aalu{}, None{}, None{})))
    c : Unit <- ivrow("iv_global_range", param(O.Arena.empty(), pa(2, rng(10), SP.AGlobal{}, None{}, None{})))
    d : Unit <- ivrow("iv_alu_bound", param(O.Arena.empty(), varpa(10, Some{O.CInt{H.i64_of_i32(5)}})))
    e : Unit <- ivrow("iv_variable", vvar("v", 7))
    f2 : Unit <- ivrow("iv_alu_img", param(O.Arena.empty(), pa_img(4, rng(10))))
    g : Unit <- ivrow("iv_not_param", O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_zero()}}, O.TNone{}))
    h : Unit <- ubrows()
    i : Unit <- vsrow("vs_none", O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_zero()}}, O.TNone{}))
    j : Unit <- vsrow("vs_one", vvar("v", 7))
    k : Unit <- vsrow("vs_dedup", v2same())
    l : Unit <- vsrow("vs_two", v2diff())
    m : Unit <- vsrow("vs_bound", param(O.Arena.empty(), varpa(10, Some{O.CInt{H.i64_of_i32(5)}})))
    n : Unit <- vsrow("vs_device", vrngvar(O.AXIS_DEVICE{}))
    o : Unit <- vsrow("vs_weak", vrngvar(O.AXIS_WEAK{}))
    devrows(vrng(O.AXIS_DEVICE{}))
    lbrows(lbcall())
    subsrows(subscall())
    subrows(subfx())
    ab3rows(subscall())
    p9 : Unit <- IO.print(String.concat(["subs_named=", subs_named()]))
    p8 : Unit <- abrows(abfx())
    p7 : Unit <- ecrows(ecfx())
    p6 : Unit <- IO.print(String.concat(["sub_nocalls=", sub_nocalls(ecfx())]))
    p5 : Unit <- IO.print(String.concat(["ab_nest=", ab_nest()]))
    c2 : Unit <- IO.print(String.concat(["ctx_nodes=", ctx_nodes()]))
    c3 : Unit <- IO.print(String.concat(["ctx_miss=", ctx_miss()]))
    c4 : Unit <- IO.print(String.concat(["ccb_one=", ccb_one()]))
    IO.print(String.concat(["ccb_nested=", ccb_nested()]))

