

#       `renderer`'s CAST arm, `str(x.dtype)[7:]` (render.py:102), which strips

import Base
import ./ops.bend as O
import ./f32_repr.bend as FR
import ./fold.bend as F
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../renderer/estimates.bend as E
import ./../device.bend as D

def sint_show.half(x: U32) -> Bool: U32.is_ge(x, 2147483648)

def sint_show(+x: U32) -> String:
  H.if_lazy(&2, String, sint_show.half(x),
    u => String.concat(["-", U32.show(U32.sub(0, x))]), u => U32.show(x))


def f32_repr(+x: F32) -> String: FR.repr(x)

def i64_fits_i32(+x: H.I64) -> Bool:
  U32.is_eq(H.hi32(x), H.match_hi(H.i32_is_neg(H.lo32(x))))

def sint_i64(+x: H.I64) -> String:
  Bool.pick(String, i64_fits_i32(x), sint_show(H.lo32(x)), H.i64_show(H.hi32(x), H.lo32(x)))

def const_repr(c: O.Const) -> String:
  match c:
    case O.CBool{b}: Bool.show(b)
    case O.CInt{i}: sint_i64(i)
    case O.CFloat{f}: String.concat(["ConstFloat(", f32_repr((f)), ")"])
    case O.CInvalid{}: "Invalid"

def dt_attr(d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, nm}: nm

def dt_repr(d: S.Dt) -> String:
  String.append("dtypes.", dt_attr(d))

def addr_name(a: S.Addr) -> String:
  match a:
    case S.AGlobal{}: "GLOBAL"
    case S.ALocal{}: "LOCAL"
    case S.AReg{}: "REG"
    case S.Aalu{}: "ALU"

def dev_name.tag(t: U32) -> String:
  Maybe.default(&2, String, List.get(&2, String, ["CPU", "GPU", "METAL", "CUDA", "HIP", "CLANG", "LLVM", "PYTHON", "NULL", "DISK"], U32.to_nat(t)), "?")

def dev_repr.tags(tags: List<&2, U32>) -> List<&2, String>:
  match tags:
    case Nil{}: Nil{}
    case t <> r: String.concat(["'", dev_name.tag(t), "'"]) <> dev_repr.tags(r)

def dev_repr(d: S.Dev) -> String:
  match d:
    case S.D1{tag}: String.concat(["'", dev_name.tag(tag), "'"])
    case S.Dn{tags}: String.concat(["(", String.join(dev_repr.tags((tags)), ", "), ")"])

# `ParamArg.__repr__` -- ops.py:40-48. A dataclass with a hand-written repr:

def comma(ok: Bool, s: String) -> String:
  match ok:
    case True{}: String.concat([", ", s])
    case False{}: ""

def pa_vmin_vmax(r: O.PyRange) -> String:
  match r:
    case O.PyRange{lo, hi}: String.concat(["vmin_vmax=(", sint_i64(lo), ", ", sint_i64(hi), ")"])

# `repr((int, int))` -- the image2d case, ops.py:47.
def pa_image(g: O.Img) -> String:
  match g:
    case O.Img{h, w}: String.concat(["image=(", U32.show(h), ", ", U32.show(w), ")"])

# `ParamArg.__repr__`'s LAST field -- ops.py:44's `("spec", None)` -- and `repr(BufferSpec)`
def pa_spec(s: D.Bspec) -> String:
  match s:
    case D.Bspec{uncached, cpu_access, host, nolru, ext_ptr}:
      String.concat(["spec=BufferSpec(uncached=", Bool.pick(String, uncached, "True", "False"),
        ", cpu_access=", Bool.pick(String, cpu_access, "True", "False"), ", host=", Bool.pick(String, host, "True", "False"),
        ", nolru=", Bool.pick(String, nolru, "True", "False"), ", external_ptr=None)"])

# `repr(str)` is the string in single quotes; ops.py:46 makes this the field
def pa_addrspace.is_global(a: S.Addr) -> Bool:
  match a:
    case S.AGlobal{}: True{}
    case _: False{}

def pa_buffer(+ar: O.Arena, +self: U32, +pa: O.ParamArg) -> String:
  H.if_lazy(&2, String, Maybe.is_some(&2, U32, O.ParamArg.buffer(pa)),
    u => String.concat([", buffer=UOp.new_buffer(",
      H.when_some(&2, &1, S.Dev, String, O.ParamArg.device(pa), dev_repr, "None"), ", ",
      H.when_some(&2, &1, U32, String, O.ParamArg.size(ar, self), U32.show, "None"), ", ",
      dt_repr(O.ParamArg.dtype(pa)), ", ", U32.show(O.ParamArg.slot(pa)), ").buffer"]),
    u => "")

# `ParamArg.__repr__` (ops.py:41-49). TWO EDITS, both forced by `72f98ffe0`:
def pa_tail(+ar: O.Arena, +self: U32, +pa: O.ParamArg) -> List<&2, String>:
  +vr = H.when_some(&2, &1, O.PyRange, String, O.ParamArg.vmin_vmax(pa),
    r => comma(True{}, pa_vmin_vmax(r)), "")
  +nm = H.when_some(&2, &1, String, String, O.ParamArg.name(pa),
    s => comma(True{}, String.concat(["name='", s, "'"])), "")
  +dv = H.when_some(&2, &1, S.Dev, String, O.ParamArg.device(pa),
    d => comma(True{}, String.concat(["device=", dev_repr(d)])), "")
  +im = H.when_some(&2, &1, O.Img, String, O.ParamArg.image(pa), g => comma(True{}, pa_image(g)), "")
  +vl = H.when_some(&2, &1, O.Const, String, O.ParamArg.val(pa),
    v => comma(True{}, String.concat(["val=", const_repr(v)])), "")
  +sp = H.when_some(&2, &1, D.Bspec, String, O.ParamArg.spec(pa), s => comma(True{}, pa_spec(s)), "")
  [vr, nm, comma(Bool.not(pa_addrspace.is_global((O.ParamArg.addrspace(pa)))), String.concat(["addrspace=", String.concat(["AddrSpace.", addr_name(((O.ParamArg.addrspace(pa))))])])), dv,
    H.if_lazy(&2, String, (O.ParamArg.volatile(pa)), w0 => String.concat([", ", ("volatile"), "=True"]), w0 => ""), im,
    H.if_lazy(&2, String, (O.ParamArg.bind_on_realize(pa)), w0 => String.concat([", ", ("bind_on_realize"), "=True"]), w0 => ""), vl, sp, pa_buffer(ar, self, pa)]

def paramarg_repr(+ar: O.Arena, +self: U32, +pa: O.ParamArg) -> String:
  String.concat(["ParamArg(", U32.show(O.ParamArg.slot(pa)), ", ", dt_repr(O.ParamArg.dtype(pa)), String.join(pa_tail(ar, self, pa), ""), ")"])


def u32_list_repr.go(xs: List<&2, U32>) -> List<&2, String>:
  match xs:
    case Nil{}: Nil{}
    case h <> t: U32.show(h) <> u32_list_repr.go(t)

def u32_tuple_repr(+xs: List<&2, U32>) -> String:
  String.concat(["(", String.join(u32_list_repr.go(xs), ", "),
    Bool.pick(String, Nat.is_eq(List.length(&2, U32, xs), 1n), ",", ""), ")"])

def bool_tuple_repr.go(+xs: List<&2, Bool>) -> List<&2, String>:
  match xs:
    case Nil{}: Nil{}
    case h <> t: Bool.show(h) <> bool_tuple_repr.go(t)

def bool_tuple_repr(+xs: List<&2, Bool>) -> String:
  String.concat(["(", String.join(bool_tuple_repr.go(xs), ", "),
    Bool.pick(String, Nat.is_eq(List.length(&2, Bool, xs), 1n), ",", ""), ")"])

def axis_repr(a: O.AxisType) -> String:
  String.concat(["AxisType.", O.AxisType.name(a)])

# `CallInfo.__repr__` -- ops.py:1395-1397. `grad_fxn` prints `id()` or `None` upstream;
def ci_hcq(m: Maybe<&2, O.HCQInfo>) -> String:
  match m:
    case None{}: "None"
    case Some{h}: "HCQInfo(...)"

def acall_repr(+ci: O.CallInfo) -> String:
  String.concat(["CallInfo(", Bool.pick(String, (O.CallInfo.grad_fxn(ci)), "<fxn>", "None"), ", ", Bool.show(O.CallInfo.precompile(ci)),
    ", ", Bool.show(O.CallInfo.precompile_backward(ci)), ", ", Bool.show(O.CallInfo.inline(ci)), ", ",
    ci_hcq(O.CallInfo.hcq(ci)), ")"])

def akernel_estimates(m: Maybe<&2, E.Estimates>) -> String:
  match m:
    case None{}: "None"
    case Some{e}: E.Estimates.str(e)
def akernel_applied(xs: List<&2, O.OPT>) -> String:
  match xs:
    case Nil{}: "()"
    case _ <> _: "<Opt>"

def akernel_repr(+ki: O.KernelInfo) -> String:
  String.concat(["KernelInfo(name='", O.KernelInfo.name(ki), "', applied_opts=", akernel_applied(O.KernelInfo.applied_opts(ki)), ", opts_to_apply=None, estimates=", akernel_estimates(O.KernelInfo.estimates(ki)), ", beam=", U32.show(O.KernelInfo.beam(ki)), ", optimized=", Bool.show(O.KernelInfo.optimized(ki)), ")"])

def i64_tuple_repr.go(xs: List<&2, H.I64>) -> List<&2, String>:
  match xs:
    case Nil{}: Nil{}
    case h <> t: sint_i64(h) <> i64_tuple_repr.go(t)

def aprogram_vars(xs: List<&2, U32>) -> String:
  match xs:
    case Nil{}: "()"
    case _ <> _: "<UOp>"

def aprogram_repr(+pi: O.ProgramInfo) -> String:
  String.concat(["ProgramInfo(global_size=", String.concat(["(", String.join(i64_tuple_repr.go(O.ProgramInfo.global_size(pi)), ", "), ")"]), ", local_size=", String.concat(["(", String.join(i64_tuple_repr.go(O.ProgramInfo.local_size(pi)), ", "), ")"]), ", vars=", aprogram_vars(O.ProgramInfo.params(pi)), ", globals=", u32_tuple_repr(O.ProgramInfo.globals(pi)), ", outs=", u32_tuple_repr(O.ProgramInfo.outs(pi)), ", ins=", u32_tuple_repr(O.ProgramInfo.ins(pi)), ", target=)"])

# `NativeInfo{code, fmt}` -- ops.py:1381. A dataclass repr, so `code` is quoted when it
# `UOp.tuplize` -- THE ORDER, ops.py:316. IT IS NOT THE KEY.

def arg_repr(+ar: O.Arena, +self: U32, a: O.Arg) -> String:
  match a:
    case O.ANone{}: "None"
    case O.ADt{dt}: dt_repr(dt)
    case O.ANative{+ni}: String.concat(["NativeInfo(code='", O.NativeInfo.code(ni), "', fmt=", Bool.show(O.NativeInfo.fmt(ni)), ")"])
    case O.APy{v}: const_repr(v)
    case O.AParam{pa}: paramarg_repr(ar, self, pa)
    case O.ACall{ci}: acall_repr(ci)
    case O.AKernel{ki}: akernel_repr(ki)
    case O.AProgram{pi}: aprogram_repr(pi)
    case O.ARange{ids, at}: String.concat(["(", axis_repr((at)), ", ", String.join(u32_list_repr.go((ids)), ", "), ")"])
    case O.AReduce{rop, num_axes}: String.concat(["(", O.Ops.name((rop)), ", ", U32.show((num_axes)), ")"])
    case O.AOpLit{op}: O.Ops.name(op)
    case O.AWmma{dims, dt, threads, tc}: String.concat(["([", String.join(u32_list_repr.go((dims)), ", "), "], ", dt_repr((dt)), ", ", U32.show((threads)), ", ", H.when_some(&2, &2, List<&2, U32>, String, ((tc)), x => String.concat(["[", String.join(u32_list_repr.go((x)), ", "), "]"]), "None"), ")"])
    case O.ATuple{ys}: u32_tuple_repr(ys)
    case O.ABoolList{bs}: bool_tuple_repr(bs)
    case O.AStr{s}: String.concat(["'", s, "'"])
    case O.AAllred{rop, dev}: String.concat(["(", O.Ops.name((rop)), ", ", dev_repr((dev)), ")"])
    case O.ADev{dev}: dev_repr(dev)
    case O.ABlob{bs}: String.concat(["<bytes ", Nat.show(List.length(&2, U32, bs)), ">"])
    case O.AInt{i}: U32.show(i)
    case O.AFloat{f}: f32_repr(f)
    case O.ABad{}: "ABad"

# `tagstr` / `repr(tag)` -- ops.py:275 and render.py:136. `str` and `repr` of a

def tag_str.go(xs: List<&2, U32>) -> List<&2, String>:
  match xs:
    case Nil{}: Nil{}
    case h <> t: "<UOp>" <> tag_str.go(t)

def tag_repr(t: O.Tag) -> String:
  match t:
    case O.TNone{}: "None"
    case O.TBool{b}: Bool.show(b)
    case O.TStr{s}: String.concat(["'", s, "'"])
    case O.TInt{i}: U32.show(i)
    case O.TTuple{xs}: String.concat(["(", String.join(tag_str.go(xs), ", "), ")"])

# `UOp.tagstr` -- ops.py:277, `f", tag={self.tag}" if self.tag is not None else ""`
def tag_is_none(t: O.Tag) -> Bool:
  match t:
    case O.TNone{}: True{}
    case _: False{}

# `syms` -- render.py:25. `for debug`: the spelling of each binary operator, and

def syms_of(op: O.Op) -> String:
  match op:
    case O.OpsADD{}: "+"
    case O.OpsSUB{}: "-"
    case O.OpsDIV{}: "//"
    case O.OpsMOD{}: "%"
    case O.OpsSHL{}: "<<"
    case O.OpsSHR{}: ">>"
    case O.OpsMUL{}: "*"
    case O.OpsCMPLT{}: "<"
    case O.OpsCMPNE{}: "!="
    case O.OpsAND{}: "&"
    case O.OpsOR{}: "|"
    case O.OpsXOR{}: "^"
    case _: ""

# `precedence` -- render.py:28. Eleven entries, and the readers ask

def precedence_of(op: O.Op) -> U32:
  match op:
    case O.OpsMUL{}: 1
    case O.OpsDIV{}: 1
    case O.OpsMOD{}: 1
    case O.OpsADD{}: 2
    case O.OpsSUB{}: 2
    case O.OpsSHL{}: 3
    case O.OpsSHR{}: 3
    case O.OpsAND{}: 4
    case O.OpsXOR{}: 5
    case O.OpsOR{}: 6
    case _: 99

# `strip_binary_parens` -- render.py:29.
# `range_str` -- ops.py:95. Rebuilt here because it is ABSENT from ops.bend
def range_str.go(ids: List<&2, U32>) -> List<&2, String>:
  match ids:
    case Nil{}: Nil{}
    case +h <> t:
      (Bool.pick(String, sint_show.half(h), String.concat(["m", sint_show(U32.sub(0, h))]), sint_show(h)))
        <> range_str.go(t)


def lt_u32(xs: List<&2, U32>, ys: List<&2, U32>) -> Bool:
  match xs:
    case Nil{}: False{}
    case +h <> t:
      match ys:
        case Nil{}: True{}
        case +g <> u: Bool.or(U32.is_lt(h, g), Bool.and(U32.is_eq(h, g), lt_u32(t, u)))


def range_lt.of(x: O.Arg, y: O.Arg) -> Bool:
  match x y:
    case O.ARange{xs, atx} O.ARange{ys, aty}:
      Bool.pick(Bool, lt_u32(xs, ys), U32.is_lt(O.AxisType.value(atx), O.AxisType.value(aty)), False{})
    case _ _: False{}


def u32_ins(+ar: O.Arena, +x: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match acc:
    case Nil{}: [x]
    case h <> t: Bool.pick(List<&2, U32>, range_lt.of(O.Node.arg(O.Arena.node(ar, x)), O.Node.arg(O.Arena.node(ar, h))), x <> acc, h <> u32_ins(ar, x, t))

def u32_isort.go(+ar: O.Arena, xs: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case h <> t: u32_isort.go(ar, t, u32_ins(ar, h, acc))

def range_at.of(a: O.Arg) -> O.AxisType:
  match a:
    case O.ARange{ids, at}: at
    case _: O.AXIS_LOOP{}

def range_at(+ar: O.Arena, u: U32) -> O.AxisType:
  range_at.of(O.Node.arg(O.Arena.node(ar, u)))

def range_ids.of(a: O.Arg) -> List<&2, U32>:
  match a:
    case O.ARange{ids, at}: ids
    case _: Nil{}

def range_ids(+ar: O.Arena, u: U32) -> List<&2, U32>:
  range_ids.of(O.Node.arg(O.Arena.node(ar, u)))

def multirange_str.go(+f: H.Flags, +ar: O.Arena, rngs: List<&2, U32>) -> List<&2, String>:
  match rngs:
    case Nil{}: Nil{}
    case +u <> t: H.colored((f), String.join(range_str.go((range_ids(ar, u))), "_"), H.color_of(O.axis_colors((range_at(ar, u)))), False{}) <> multirange_str.go(f, ar, t)

def multirange_str(+f: H.Flags, +ar: O.Arena, +rngs: List<&2, U32>, +pad: U32) -> String:
  +s = String.join(multirange_str.go(f, ar, u32_isort.go((ar), (rngs), Nil{})), ",")
  +n = Nat.sub(U32.to_nat(pad), String.length(H.ansistrip(s)))
  String.concat([s, String.repeat(" ", Bool.pick(Nat, Nat.is_le(String.length(H.ansistrip(s)), U32.to_nat(pad)), n, 0n))])


type Ctx is Data:
  Ctx{m: Map<&2, String>}

def Ctx.map(c: Ctx) -> Map<&2, String>:
  match c:
    case Ctx{m}: m

def ctx_get.of(r: Sigma<&1, &1, Map<&2, String>, _ => String>) -> String:
  match r:
    case Tuple{m, v}: v

def ctx_get(c: Ctx, u: U32) -> String:
  ctx_get.of(Map.get(String, "", Ctx.map(c), U32.show(u)))

# `srcs` -- render.py:84.

def srcs.go(+c: Ctx, srcs: List<&2, U32>) -> List<&2, String>:
  match srcs:
    case Nil{}: Nil{}
    case u <> t: ctx_get(c, u) <> srcs.go(c, t)

def srcs(+c: Ctx, +srcs: List<&2, U32>) -> String:
  Bool.pick(String, Nat.is_eq(List.length(&2, U32, srcs), 1n), String.concat(["(", ctx_get((c), Maybe.default(&2, U32, List.head(&2, U32, (srcs)), 0)), ",)"]), String.concat(["(", String.join(srcs.go(c, srcs), ", "), ")"]))

# THE pm_pyrender RULES, compiled. render.py:88-123 is fifteen `UPat`s, and the
def op_lower(op: O.Op) -> String: String.to_lower(O.Ops.name.of(op))

def dt_of(tb: F.Table, ar: O.Arena, u: U32) -> S.Dt:
  Maybe.default(&2, S.Dt, (F.fold.dt(ar, tb, u)), S.void())

# `UOp.tuplize`'s order -- ops.py:316, and the port decides three of its four keys.
def ord3(lt: Bool, gt: Bool) -> U32:
  match lt gt:
    case True{} _: 1
    case _ True{}: 2
    case _ _     : 0

def lt_then(z: Bool, a: U32, b: U32) -> U32:
  match z:
    case True{} : b
    case False{}: a

def dt_ord(x: S.Dt, y: S.Dt) -> U32:
  match x y:
    case S.Dt{+p1, +b1, +c1, +n1} S.Dt{+p2, +b2, +c2, +n2}:
      +o1 = ord3(U32.is_lt(p1, p2), U32.is_gt(p1, p2))
      +o2 = ord3(U32.is_lt(b1, b2), U32.is_gt(b1, b2))
      +o3 = ord3(String.is_lt(n1, n2), String.is_gt(n1, n2))
      lt_then(U32.is_zero(o1), o1, lt_then(U32.is_zero(o2), o2, o3))

# ops.py:225) -- in this port that is index equality, because the arena IS the interning.
type TC is Data:
  TCn{a: U32, b: U32}
  TCl{sa: List<&2, U32>, sb: List<&2, U32>}

type TCStep is Data:
  TSa{m: Maybe<&2, U32>}
  TSn{w: TC}

def tc_keys(+tb: F.Table, +ar: O.Arena, +a: U32, +b: U32) -> U32:
  +va = O.Ops.value(O.Node.op(O.Arena.node(ar, a)))
  +vb = O.Ops.value(O.Node.op(O.Arena.node(ar, b)))
  +ra = arg_repr(ar, a, O.Node.arg(O.Arena.node(ar, a)))
  +rb = arg_repr(ar, b, O.Node.arg(O.Arena.node(ar, b)))
  +k1 = ord3(U32.is_lt(va, vb), U32.is_gt(va, vb))
  +k2 = ord3(String.is_lt(ra, rb), String.is_gt(ra, rb))
  +k3 = dt_ord(dt_of(tb, ar, a), dt_of(tb, ar, b))
  lt_then(U32.is_zero(k1), k1, lt_then(U32.is_zero(k2), k2, k3))

def tc_n_step(c: U32, zero: Bool, +ar: O.Arena, +a: U32, +b: U32) -> TCStep:
  match zero:
    case False{}: TSa{Some{c}}
    case True{} : TSn{TCl{O.Node.src(O.Arena.node(ar, a)), O.Node.src(O.Arena.node(ar, b))}}

def tc_l_pick(same: Bool, +xt: List<&2, U32>, +yt: List<&2, U32>, x: U32, y: U32) -> TCStep:
  match same:
    case True{} : TSn{TCl{xt, yt}}
    case False{}: TSn{TCn{x, y}}

def tc_l_step(sa: List<&2, U32>, sb: List<&2, U32>) -> TCStep:
  match sa sb:
    case Nil{} Nil{}     : TSa{None{}}
    case Nil{} _         : TSa{Some{1}}
    case _ Nil{}         : TSa{Some{2}}
    case +x <> +xt +y <> +yt: tc_l_pick(U32.is_eq(x, y), xt, yt, x, y)

def tc_step(w: TC, +tb: F.Table, +ar: O.Arena) -> TCStep:
  match w:
    case TCn{+a, +b}:
      +c = tc_keys(tb, ar, a, b)
      tc_n_step(c, U32.is_zero(c), ar, a, b)
    case TCl{sa, sb}: tc_l_step(sa, sb)

def tc_go(fuel: Nat, s: TCStep, +tb: F.Table, +ar: O.Arena) -> Maybe<&2, U32>:
  match fuel s:
    case 0n _      : None{}
    case 1n++k TSa{m}: m
    case 1n++k TSn{w}: tc_go(k, tc_step(w, tb, ar), tb, ar)

# `commutative` -- uop/symbolic.py:227-232, and it is ONE RULE with EIGHT placements.
def comm_op(op: O.Op) -> Bool:
  match op:
    case O.OpsADD{}  : True{}
    case O.OpsAND{}  : True{}
    case O.OpsCMPEQ{}: True{}
    case O.OpsCMPNE{}: True{}
    case O.OpsMAX{}  : True{}
    case O.OpsMUL{}  : True{}
    case O.OpsOR{}   : True{}
    case O.OpsXOR{}  : True{}
    case _           : False{}

def dt_weak(d: S.Dt) -> Bool:
  match d:
    case S.Dt{pri, bits, c, nm}:
      match c:
        case S.CWeakInt{}: True{}
        case _           : False{}

# `x.src[1] < x.src[0]` AND NOT `<=`: a tie leaves the operands alone.
def comm_do(go: Bool, +ar: O.Arena, +x: U32) -> Maybe<&2, O.Found>:
  match go:
    case False{}: None{}
    case True{} :
      +f = O.UOp.new(ar, O.Node.op(O.Arena.node(ar, x)),
                     List.reverse(&2, U32, O.Node.src(O.Arena.node(ar, x))),
                     O.Node.arg(O.Arena.node(ar, x)), O.Node.tag(O.Arena.node(ar, x)))
      Some{f}

def commutative(+tb: F.Table, +ar: O.Arena, +x: U32) -> Maybe<&2, O.Found>:
  +s1 = Maybe.default(&2, U32, List.head(&2, U32, O.Arena.src_from(ar, x, 1)), 0)
  comm_do(Bool.and(Bool.and(comm_op(O.Node.op(O.Arena.node(ar, x))), dt_weak(dt_of(tb, ar, x))), H.when_some(&2, &2, U32, Bool, (tc_go(U32.to_nat(U32.add(U32.mul(O.Arena.n((ar)), 4), 8)), TSn{TCn{s1, (Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0))}}, tb, ar)), v => U32.is_eq(v, 1), False{})), ar, x)

def ismeta_of(a: O.Arg) -> Bool:
  match a:
    case O.ANone{}: False{}
    case _: True{}

def val_str.v(v: O.Const) -> String:
  match v:
    case O.CBool{b}: Bool.show(b)
    case O.CInt{i}: sint_i64(i)
    case O.CFloat{f}: f32_repr(f)
    case O.CInvalid{}: "Invalid"

def val_str(a: O.Arg) -> String:
  match a:
    case O.APy{v}: val_str.v(v)
    case _: "?"

def is_const_op(op: O.Op) -> Bool:
  match op:
    case O.OpsCONST{}: True{}
    case _: False{}

def reduce_op.of(a: O.Arg) -> String:
  match a:
    case O.AReduce{rop, num_axes}: O.Ops.name(rop)
    case _: "?"

def reduce_axes.of(a: O.Arg) -> U32:
  match a:
    case O.AReduce{rop, num_axes}: num_axes
    case _: 0

def reduce_axes(ar: O.Arena, u: U32) -> U32: reduce_axes.of(O.Node.arg(O.Arena.node(ar, u)))

def range_tuple.go(n: Nat, +p: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+q: range_tuple.go(q, Nat.add(p, 1n), List.append(&2, U32, acc, [U32.from_nat(p)]))

def sugar_args.go(ar: O.Arena, +ctx: Ctx, u: U32, +ss: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}: acc
    case s <> t: sugar_args.go(ar, ctx, u, t, List.append(&2, String, acc, [ctx_get(ctx, s)]))

# `consumer_map_from_toposort` -- ops.py:110.

def cu32.of(r: Sigma<&1, &1, Map<&2, U32>, _ => U32>) -> U32:
  match r:
    case Tuple{m, v}: v

def cu32(m: Map<&2, U32>, u: U32) -> U32:
  cu32.of(Map.get(U32, 0, m, U32.show(u)))

def chas.of(r: Sigma<&1, &1, Map<&2, U32>, _ => Bool>) -> Bool:
  match r:
    case Tuple{m, b}: b

def chas(m: Map<&2, U32>, u: U32) -> Bool:
  chas.of(Map.has(&2, U32, m, U32.show(u)))

type Cons is Data:
  Cons{seen: Map<&2, U32>, cnt: Map<&2, U32>, who: Map<&2, U32>}

# `to_render` -- render.py:151-164, the decision of which nodes get their own

def always_rendered(op: O.Op) -> Bool:
  match op:
    case O.OpsPARAM{}: True{}
    case O.OpsLOAD{}: True{}
    case O.OpsSPECIAL{}: True{}
    case O.OpsRANGE{}: True{}
    case O.OpsSTACK{}: True{}
    case O.OpsBUFFER{}: True{}
    case O.OpsALLOC{}: True{}
    case O.OpsCOPY{}: True{}
    case O.OpsCALL{}: True{}
    case O.OpsWHERE{}: True{}
    case O.OpsEND{}: True{}
    case O.OpsBACKEDGE{}: True{}
    case _: False{}

def op_is_sink_or_store(op: O.Op) -> Bool:
  match op:
    case O.OpsSINK{}: True{}
    case O.OpsSTORE{}: True{}
    case O.OpsREDUCE{}: True{}
    case _: False{}

def tr_set(tr: Map<&2, U32>, u: U32) -> Map<&2, U32>: Map.set(&2, U32, tr, U32.show(u), 1)

def uses.go(+ss: List<&2, U32>, +u: U32, n: U32) -> U32:
  match ss:
    case Nil{}: n
    case +s <> t: uses.go(t, u, U32.add(n, Bool.to_u32(U32.is_eq(s, u))))

# `_render_with_splits` -- render.py:125-141.

type Bind is Data:
  Bind{k: String, v: String}

type RWS is Data:
  RWS{ctx: Ctx, ret: List<&2, Bind>, dep: Map<&2, U32>, trn: Map<&2, U32>}

def op_depth.go(+ss: List<&2, U32>, +dep: Map<&2, U32>, acc: U32) -> U32:
  match ss:
    case Nil{}: acc
    case s <> t: op_depth.go(t, dep, U32.max(acc, cu32(dep, s)))

# Python parser") is why it is not infinity. render.py:140 -- the split keeps
# Python reads here as the FALSE arm. Getting this backwards puts every rendered
def rws_ren(intr: Bool, +ren: String, last: U32, i: U32, +u: U32, +ctx: Ctx, +ret: List<&2, Bind>, +dep: Map<&2, U32>, +trn: Map<&2, U32>) -> RWS:
  +k = Bool.pick(String, U32.is_eq((u), (last)), "ast", String.concat(["c", U32.show((i))]))
  Bool.pick(RWS, intr,
    RWS{Ctx{Map.set(&2, String, Ctx.map(ctx), U32.show(u), k)}, List.append(&2, Bind, ret, [Bind{k, ren}]), dep, trn},
    RWS{Ctx{Map.set(&2, String, Ctx.map(ctx), U32.show(u), ren)}, ret, dep, trn})

def pmp.sugar(+ar: O.Arena, +ctx: Ctx, +u: U32) -> String:
  +ss = String.join(sugar_args.go(ar, ctx, u, O.Arena.src_from(ar, u, 1), Bool.pick(List<&2, String>, ismeta_of(O.Node.arg(O.Arena.node(ar, u))), List.append(&2, String, (Nil{}), [Bool.pick(String, ismeta_of((O.Node.arg(O.Arena.node(ar, u)))), String.concat(["arg=", arg_repr(ar, u, (O.Node.arg(O.Arena.node(ar, u))))]), "")]), (Nil{}))), ", ")
  Bool.pick(String, U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))),
    String.concat(["UOp.", op_lower(O.Node.op(O.Arena.node(ar, u))), "(", ss, ")"]),
    String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".", op_lower(O.Node.op(O.Arena.node(ar, u))), "(", ss, ")"]))

def pmp.go.of(op: O.Op, +ar: O.Arena, +tb: F.Table, +ctx: Ctx, +u: U32) -> String:
  match op:
    case O.OpsCONST{}: Bool.pick(String, U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))), String.concat(["UOp.const(", val_str(O.Node.arg(O.Arena.node(ar, u))), ")"]), String.concat(["UOp(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", srcs(ctx, O.Node.src(O.Arena.node(ar, u))), (Bool.pick(String, ismeta_of(O.Node.arg(O.Arena.node(ar, u))), String.concat([", ", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"]), ")"))]))
    case O.OpsCAST{}: Bool.pick(String, O.eq_dt(dt_of(tb, ar, u), dt_of(tb, ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), String.concat(["UOp(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", srcs(ctx, O.Node.src(O.Arena.node(ar, u))), (Bool.pick(String, ismeta_of(O.Node.arg(O.Arena.node(ar, u))), String.concat([", ", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"]), ")"))]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".", op_lower(O.Node.op(O.Arena.node(ar, u))), "(", dt_repr(dt_of(tb, ar, u)), ")"]))
    case O.OpsBITCAST{}: Bool.pick(String, O.eq_dt(dt_of(tb, ar, u), dt_of(tb, ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), String.concat(["UOp(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", srcs(ctx, O.Node.src(O.Arena.node(ar, u))), (Bool.pick(String, ismeta_of(O.Node.arg(O.Arena.node(ar, u))), String.concat([", ", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"]), ")"))]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".", op_lower(O.Node.op(O.Arena.node(ar, u))), "(", dt_repr(dt_of(tb, ar, u)), ")"]))
    case O.OpsSPECIAL{}: Bool.pick(String, Bool.not(Nat.is_eq(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))), 1n)), String.concat(["UOp(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", srcs(ctx, O.Node.src(O.Arena.node(ar, u))), (Bool.pick(String, ismeta_of(O.Node.arg(O.Arena.node(ar, u))), String.concat([", ", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"]), ")"))]), Bool.pick(String, Bool.not(is_const_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))))), String.concat(["UOp(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", srcs(ctx, O.Node.src(O.Arena.node(ar, u))), (Bool.pick(String, ismeta_of(O.Node.arg(O.Arena.node(ar, u))), String.concat([", ", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"]), ")"))]), String.concat(["UOp.special(", val_str(O.Node.arg(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), ", ", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"])))
    case O.OpsCOPY{}: Bool.pick(String, Bool.not(Nat.is_le(1n, List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))), String.concat(["UOp(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", srcs(ctx, O.Node.src(O.Arena.node(ar, u))), (Bool.pick(String, ismeta_of(O.Node.arg(O.Arena.node(ar, u))), String.concat([", ", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"]), ")"))]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".copy_to_device(", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"]))
    case O.OpsNATIVE{}: String.concat(["UOp(Ops.NATIVE, src=", srcs(ctx, O.Node.src(O.Arena.node(ar, u))), ", arg=", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"])
    case O.OpsREDUCE{}: Bool.pick(String, Bool.not(Nat.is_le(1n, U32.to_nat(reduce_axes(ar, u)))), pmp.sugar(ar, ctx, u), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), "._rop(", reduce_op.of(O.Node.arg(O.Arena.node((ar), (u)))), ", ", String.concat(["(", String.join(u32_list_repr.go(range_tuple.go(U32.to_nat((reduce_axes(ar, u))), 0n, Nil{})), ", "), ")"]), ")"]))
    case O.OpsRANGE{}: Bool.pick(String, Bool.not(Nat.is_le(1n, List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))), String.concat(["UOp(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", srcs(ctx, O.Node.src(O.Arena.node(ar, u))), (Bool.pick(String, ismeta_of(O.Node.arg(O.Arena.node(ar, u))), String.concat([", ", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"]), ")"))]), Bool.pick(String, Bool.not(is_const_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))))), String.concat(["UOp(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", srcs(ctx, O.Node.src(O.Arena.node(ar, u))), (Bool.pick(String, ismeta_of(O.Node.arg(O.Arena.node(ar, u))), String.concat([", ", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"]), ")"))]), Bool.pick(String, Bool.not(Nat.is_eq(List.length(&2, U32, (range_ids(ar, u))), 1n)), String.concat(["UOp(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", srcs(ctx, O.Node.src(O.Arena.node(ar, u))), (Bool.pick(String, ismeta_of(O.Node.arg(O.Arena.node(ar, u))), String.concat([", ", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"]), ")"))]), String.concat(["UOp.range(", String.join(List.append(&2, String, Nil{}, [val_str(O.Node.arg(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), U32.show(Maybe.default(&2, U32, List.head(&2, U32, (range_ids(ar, u))), 0)), axis_repr(range_at(ar, u))]), ", "), Bool.pick(String, Nat.is_le(2n, List.length(&2, U32, O.Node.src(O.Arena.node(ar, u)))), String.concat([", src=", srcs(ctx, O.Arena.src_from(ar, u, 1))]), ""), ")"]))))
    case O.OpsTRUNCDIV{}: String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"])
    case O.OpsTRUNCMOD{}: String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"])
    case O.OpsWHERE{}: String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(2)), 0)), ")"])
    case O.OpsADD{}: Bool.pick(String, Nat.is_eq(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))), 2n), String.concat(["(", Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), syms_of(O.Node.op(O.Arena.node(ar, u))), Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), ")"]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"]))
    case O.OpsMUL{}: Bool.pick(String, Nat.is_eq(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))), 2n), String.concat(["(", Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), syms_of(O.Node.op(O.Arena.node(ar, u))), Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), ")"]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"]))
    case O.OpsSHL{}: Bool.pick(String, Nat.is_eq(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))), 2n), String.concat(["(", Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), syms_of(O.Node.op(O.Arena.node(ar, u))), Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), ")"]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"]))
    case O.OpsSHR{}: Bool.pick(String, Nat.is_eq(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))), 2n), String.concat(["(", Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), syms_of(O.Node.op(O.Arena.node(ar, u))), Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), ")"]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"]))
    case O.OpsDIV{}: Bool.pick(String, Nat.is_eq(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))), 2n), String.concat(["(", Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), syms_of(O.Node.op(O.Arena.node(ar, u))), Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), ")"]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"]))
    case O.OpsMOD{}: Bool.pick(String, Nat.is_eq(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))), 2n), String.concat(["(", Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), syms_of(O.Node.op(O.Arena.node(ar, u))), Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), ")"]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"]))
    case O.OpsAND{}: Bool.pick(String, Nat.is_eq(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))), 2n), String.concat(["(", Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), syms_of(O.Node.op(O.Arena.node(ar, u))), Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), ")"]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"]))
    case O.OpsXOR{}: Bool.pick(String, Nat.is_eq(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))), 2n), String.concat(["(", Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), syms_of(O.Node.op(O.Arena.node(ar, u))), Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), ")"]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"]))
    case O.OpsOR{}: Bool.pick(String, Nat.is_eq(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))), 2n), String.concat(["(", Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), syms_of(O.Node.op(O.Arena.node(ar, u))), Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), ")"]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"]))
    case O.OpsCMPLT{}: Bool.pick(String, Nat.is_eq(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))), 2n), String.concat(["(", Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), syms_of(O.Node.op(O.Arena.node(ar, u))), Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), ")"]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"]))
    case O.OpsCMPNE{}: Bool.pick(String, Nat.is_eq(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))), 2n), String.concat(["(", Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))), syms_of(O.Node.op(O.Arena.node(ar, u))), Bool.pick(String, Bool.and((U32.is_lt(precedence_of(O.Node.op(O.Arena.node(ar, u))), 99)), U32.is_le(precedence_of(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), (precedence_of(O.Node.op(O.Arena.node(ar, u)))))), H.strip_parens(ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), (ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))), ")"]), String.concat([ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ".alu(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", ctx_get(ctx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ")"]))
    case O.OpsSUB{}: String.concat(["UOp(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", srcs(ctx, O.Node.src(O.Arena.node(ar, u))), (Bool.pick(String, ismeta_of(O.Node.arg(O.Arena.node(ar, u))), String.concat([", ", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"]), ")"))])
    case O.OpsSQRT{}: pmp.sugar(ar, ctx, u)
    case O.OpsINDEX{}: pmp.sugar(ar, ctx, u)
    case O.OpsSTORE{}: pmp.sugar(ar, ctx, u)
    case O.OpsLOAD{}: pmp.sugar(ar, ctx, u)
    case O.OpsSINK{}: pmp.sugar(ar, ctx, u)
    case O.OpsEND{}: pmp.sugar(ar, ctx, u)
    case O.OpsBACKEDGE{}: pmp.sugar(ar, ctx, u)
    case O.OpsAFTER{}: pmp.sugar(ar, ctx, u)
    case O.OpsTHREEFRY{}: pmp.sugar(ar, ctx, u)
    case O.OpsRECIP{}: pmp.sugar(ar, ctx, u)
    case O.OpsEXP2{}: pmp.sugar(ar, ctx, u)
    case O.OpsLOG2{}: pmp.sugar(ar, ctx, u)
    case O.OpsSIN{}: pmp.sugar(ar, ctx, u)
    case O.OpsBARRIER{}: pmp.sugar(ar, ctx, u)
    case O.OpsDETACH{}: pmp.sugar(ar, ctx, u)
    case _: String.concat(["UOp(", O.Ops.name(O.Node.op(O.Arena.node(ar, u))), ", ", srcs(ctx, O.Node.src(O.Arena.node(ar, u))), (Bool.pick(String, ismeta_of(O.Node.arg(O.Arena.node(ar, u))), String.concat([", ", arg_repr(ar, u, O.Node.arg(O.Arena.node(ar, u))), ")"]), ")"))])

def rtag(+t: O.Tag) -> String: Bool.pick(String, tag_is_none(t), (""), String.concat([".rtag(", tag_repr(t), ")"]))

def rws_step(+ar: O.Arena, +tb: F.Table, last: U32, i: U32, +u: U32, +st: RWS) -> RWS:
  match st:
    case RWS{ctx, ret, dep, trn}:
      +d = U32.add(1, op_depth.go(O.Node.src(O.Arena.node((ar), (u))), (dep), 0))
      rws_ren(chas(trn, u), String.concat([pmp.go.of(O.Node.op(O.Arena.node(ar, u)), ar, tb, ctx, u), rtag(O.Node.tag(O.Arena.node(ar, u)))]), last, i, u, ctx, ret,
        Map.set(&2, U32, (dep), U32.show((u)), Bool.pick(U32, (chas(trn, u)), 0, (d))), Bool.pick(Map<&2, U32>, Bool.or((chas(trn, u)), U32.is_gt(d, 100)), tr_set(trn, u), trn))

def rws.go(lst: List<&2, U32>, +ar: O.Arena, +tb: F.Table, +last: U32, +i: U32, +st: RWS) -> RWS:
  match lst:
    case Nil{}: st
    case +u <> t: rws.go(t, ar, tb, last, U32.add(i, 1), rws_step(ar, tb, last, i, u, st))

def ret_row(p: Bind) -> String:
  match p:
    case Bind{k, +v}: String.concat([k, " = ", Bool.pick(String, H.is_wrapped(v), H.strip_parens(v), v)])

def ret_rows.go(ps: List<&2, Bind>) -> List<&2, String>:
  match ps:
    case Nil{}: Nil{}
    case p <> t: ret_row(p) <> ret_rows.go(t)

def cons_bump(+ar: O.Arena, +u: U32, +s: U32, +c: Cons) -> Cons:
  match c:
    case Cons{seen, cnt, who}:
      Bool.pick(Cons, U32.is_eq(cu32(who, s), u), Cons{seen, cnt, who},
        Cons{seen, Map.set(&2, U32, cnt, U32.show(s), U32.add(cu32(cnt, s), 1)),
          Map.set(&2, U32, who, U32.show(s), u)})

def cons_one(+ar: O.Arena, u: U32, +s: U32, +c: Cons) -> Cons:
  match c:
    case Cons{seen, cnt, who}:
      Bool.pick(Cons, chas(seen, s), cons_bump(ar, u, s, Cons{seen, cnt, who}), Cons{seen, cnt, who})

def cons_add(+ss: List<&2, U32>, +ar: O.Arena, +u: U32, +c: Cons) -> Cons:
  match ss:
    case Nil{}: c
    case +s <> t: cons_add(t, ar, u, cons_one(ar, u, s, c))

def consumers.mark(+c: Cons, u: U32) -> Cons:
  match c:
    case Cons{seen, cnt, who}: Cons{Map.set(&2, U32, seen, U32.show(u), 1), cnt, who}

def consumers.go(lst: List<&2, U32>, +ar: O.Arena, +c: Cons) -> Cons:
  match lst:
    case Nil{}: c
    case +u <> t: consumers.go(t, ar, consumers.mark(cons_add(O.Node.src(O.Arena.node(ar, u)), ar, u, c), u))

def uses(+ar: O.Arena, v: U32, u: U32) -> U32: uses.go(O.Node.src(O.Arena.node(ar, v)), u, 0)

def tr_continue(+op: O.Op, +ar: O.Arena, +u: U32, +c: Cons) -> Bool:
  match c:
    case Cons{seen, cnt, who}:
      Bool.or(is_const_op((op)), Bool.and(U32.is_eq(cu32(cnt, u), 1),
        Bool.and(U32.is_eq(uses(ar, cu32(who, u), u), 1), Bool.not(always_rendered(op)))))

def tr_all(+ss: List<&2, U32>, +ar: O.Arena, +tr: Map<&2, U32>) -> Map<&2, U32>:
  match ss:
    case Nil{}: tr
    case +s <> t: tr_all(t, ar, tr_set(tr, s))

def tr_of(op: O.Op,+ar: O.Arena,+u: U32,+tr: Map<&2, U32>) -> Map<&2, U32>:
  match op:
    case O.OpsSINK{}: tr_all(O.Node.src(O.Arena.node(ar, u)), ar, tr)
    case O.OpsSTORE{}: tr_set(tr, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))
    case O.OpsREDUCE{}: tr_set(tr, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))
    case _: tr

def to_render.go(lst: List<&2, U32>, +ar: O.Arena, +cs: Cons, +tr: Map<&2, U32>) -> Map<&2, U32>:
  match lst:
    case Nil{}: tr
    case +u <> t: to_render.go(t, ar, cs, Bool.pick(Map<&2, U32>, tr_continue((O.Node.op(O.Arena.node(ar, u))), ar, u, cs), (Bool.pick(Map<&2, U32>, Bool.not(op_is_sink_or_store(O.Node.op(O.Arena.node(ar, u)))), tr, tr_of((O.Node.op(O.Arena.node(ar, u))), ar, u, tr))), tr_set((Bool.pick(Map<&2, U32>, Bool.not(op_is_sink_or_store(O.Node.op(O.Arena.node(ar, u)))), tr, tr_of((O.Node.op(O.Arena.node(ar, u))), ar, u, tr))), u)))

#   ops.py:497` in ops.bend. `multirange_str` and `range_str` ARE ported here
def pa1() -> O.ParamArg:
  O.ParamArg{1, S.single(), None{}, None{}, S.AGlobal{}, Some{S.D1{2}},
    False{}, None{}, None{}, False{}, None{}, None{}}

# the arena fixtures that drive `pyrender`. render.py:143 is the whole repr
# `u.body` is `u.src[0]` -- ops.py:562-565 -- and it is a `# TODO(p3)` in


# ==== render.py:18  `print_uops` ===========================================
def pu_val(arg: O.Arg) -> String:
  match arg:
    case O.APy{O.CInt{i}}: H.i64_dec(i)
    case O.APy{O.CBool{b}}: Bool.show(b)
    case O.APy{O.CFloat{f}}: f32_repr(f)
    case _: "?"

def pu_pos.go(+xs: List<&2, U32>, +x: U32, +n: U32) -> U32:
  match xs:
    case Nil{}: n
    case h <> t: Bool.pick(U32, U32.is_eq(h, x), n, pu_pos.go(t, x, U32.add(n, 1)))

def pu_srcs.go(+ar: O.Arena, +uops: List<&2, U32>, +t: List<&2, U32>, +acc: String, first: Bool) -> String:
  match t:
    case Nil{}: String.concat([acc, Bool.pick(String, first, "[]", "]")])
    case +h <> r:
      pu_srcs.go(ar, uops, r, String.concat([acc, Bool.pick(String, first, "[", ", "), Bool.pick(String, List.contains(U32, U32.is_eq, (uops), (h)), Bool.pick(String, O.eq_op(O.Node.op(O.Arena.node(ar, h)), O.OpsCONST{}), String.concat(["'", pu_val(O.Node.arg(O.Arena.node(ar, h))), "'"]), U32.show(pu_pos.go((uops), (h), (0)))), "'--'")]), False{})

def pu_line.go(+f: H.Flags, +rt: F.RTable, +tb: F.Table, +ar: O.Arena, +uops: List<&2, U32>, +t: List<&2, U32>, +acc: List<&2, String>, +i: U32) -> List<&2, String>:
  match t:
    case Nil{}: acc
    case +h <> r: pu_line.go(f, rt, tb, ar, uops, r, List.append(&2, String, acc, [String.concat([ H.pad_left(Nat.show(U32.to_nat(i)), 4), " ", H.pad_right(O.Ops.name(O.Node.op(O.Arena.node(ar, h))), 20), ": ", multirange_str(f, ar, F.Rng.rs(F.rng_of(ar, rt, h)), 10), " ", H.pad_right(H.when_some(&2, &2, S.Dt, String, (F.fold.dt(ar, tb, h)), d => dt_repr(d), "?"), 40), " ", H.pad_right(pu_srcs.go(ar, uops, O.Node.src(O.Arena.node(ar, h)), "", True{}), 32), " ", arg_repr(ar, h, O.Node.arg(O.Arena.node(ar, h)))])]), U32.add(i, 1))

# `pyrender` -- render.py:143-167. `lst = list(ast.toposort())`, the to_render
