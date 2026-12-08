# function.bend -- tinygrad/function.py:102 symbol=function. The `@function` decorator: the
import Base
import ./helpers.bend as H
import ./LAWS/spec.bend as S
import ./uop/ops.bend as O
import ./uop/fold.bend as F
import ./tensor.bend as T
import ./mixin/movement.bend as MX

def fn_u(+f: O.Found) -> U32:
  O.Found.i(f)

def fn_op(+f: O.Found) -> O.Op:
  O.Node.op(O.Arena.node(O.Found.ar(f), O.Found.i(f)))

def fn_arg(+f: O.Found) -> O.Arg:
  O.Node.arg(O.Arena.node(O.Found.ar(f), O.Found.i(f)))

def fn_srcs(+f: O.Found) -> List<&2, U32>:
  O.Node.src(O.Arena.node(O.Found.ar(f), O.Found.i(f)))

def fn_src0(+f: O.Found) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(f), O.Found.i(f))), U32.to_nat(0)), 0)

def fn_nsrc(+f: O.Found) -> U32:
  U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(f), O.Found.i(f)))))

def fn_src(+f: O.Found, n: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(O.Found.ar(f), O.Found.i(f))), U32.to_nat(n)), 0)

# SECTION A -- `is_implicit_storage` (function.py:15-17) and the readers it
def FN_NEG1() -> U32: O.ParamArg.no_slot()

def fn_slot.of(arg: O.Arg) -> U32:
  match arg:
    case O.AParam{pa}: O.ParamArg.slot(pa)
    case _: FN_NEG1()

# `arg.bind_on_realize` -- the ALLOC conjunct's middle term.
def fn_bor.of(arg: O.Arg) -> Bool:
  match arg:
    case O.AParam{pa}: O.ParamArg.bind_on_realize(pa)
    case _: False{}

def fn_slot(+f: O.Found) -> U32:
  fn_slot.of(fn_arg(f))

# `_shape == ()` -- the last conjunct of `UOp.is_variable` (ops.py:1018), and the
def fn_scalar.of(m: Maybe<&2, List<&2, O.Sint>>) -> Bool:
  match m:
    case Some{ds}: List.is_empty(&2, O.Sint, ds)
    case None{}: False{}

def fn_bor(+f: O.Found) -> Bool:
  fn_bor.of(fn_arg(f))

def fn_has_vv.lo(r: O.PyRange) -> Bool:
  match r:
    case O.PyRange{+lo, hi}: Bool.or(U32.is_zero(H.lo32(lo)), Bool.not(U32.is_zero(H.lo32(lo))))

def fn_scalar(+f: O.Found) -> Bool:
  fn_scalar.of(T.tn_dims(T.tn_new(O.Found.ar(f), O.Found.i(f))))

def fn_has_vv.of(m: Maybe<&2, O.PyRange>) -> Bool:
  match m:
    case Some{+r}: fn_has_vv.lo(r)
    case _: False{}

def fn_alu.of(a: S.Addr) -> Bool:
  match a:
    case S.Aalu{}: True{}
    case _: False{}
def fn_alu(pa: O.ParamArg) -> Bool:
  fn_alu.of(O.ParamArg.addrspace(pa))

def fn_has_vv(pa: O.ParamArg) -> Bool:
  fn_has_vv.of(O.ParamArg.vmin_vmax(pa))

# `UOp.is_variable` -- ops.py:1018, in full:
def fn_isvar.pa(+pa: O.ParamArg, zero: Bool) -> Bool:
  Bool.and(fn_has_vv(pa), Bool.and(zero, fn_alu(pa)))

def fn_isvar.of(+op: O.Op, arg: O.Arg, zero: Bool) -> Bool:
  match op arg:
    case O.OpsPARAM{} O.AParam{pa}: fn_isvar.pa(pa, zero)
    case _ _: False{}

def fn_isvar(+f: O.Found) -> Bool:
  fn_isvar.of(fn_op(f), fn_arg(f), fn_scalar(f))
def fn_implicit.var(+f: O.Found) -> Bool:
  Bool.and(fn_isvar(f), U32.is_eq(fn_slot(f), FN_NEG1()))

def fn_implicit.alloc(+f: O.Found, start: U32) -> Bool:
  Bool.and(O.eq_op(fn_op(f), O.OpsALLOC{}),
           Bool.and(fn_bor(f), U32.is_lt(fn_slot(f), start)))

def fn_implicit(+f: O.Found, start: U32) -> Bool:
  Bool.or(fn_implicit.var(f),
          Bool.or(O.eq_op(fn_op(f), O.OpsBUFFER{}), fn_implicit.alloc(f, start)))

# SECTION B -- `UOp.buf_uop` (ops.py:911). `ops.bend` carries it as
def fn_buf_stop(+op: O.Op, has_src: Bool) -> Bool:
  Bool.or(Bool.not(has_src),
          Bool.or(O.eq_op(op, O.OpsBUFFER{}),
                  Bool.or(O.eq_op(op, O.OpsALLOC{}),
                          Bool.or(O.eq_op(op, O.OpsPARAM{}), O.eq_op(op, O.OpsSTAGE{})))))

def fn_buf.go(xs: List<&2, U32>, +ar: O.Arena, u: U32) -> U32:
  match xs:
    case Nil{}: u
    case _ <> t: fn_buf.go(t, ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))

def fn_buf.pick(stop: Bool, me: U32, walked: U32) -> U32:
  Bool.pick(U32, stop, me, walked)

def fn_buf.node(+op: O.Op, +src: List<&2, U32>, +g: O.Found) -> U32:
  fn_buf.pick(fn_buf_stop(op, List.is_empty(&2, U32, src)), fn_u(g),
              fn_buf.go(src, O.Found.ar(g), fn_u(g)))

def fn_buf(+f: O.Found) -> U32:
  fn_buf.node(fn_op(f), fn_srcs(f), f)

# SECTION C -- `add_to_ctx` (function.py:9-13).
type FnCtx is Data:
  FnCtx{us: List<&2, U32>, inv: List<&2, U32>, start: U32, added: Bool, slot: U32}


def fn_ctx_n(xs: List<&2, U32>) -> U32:
  U32.from_nat(List.length(&2, U32, xs))

def FnCtx.of2(start: U32) -> FnCtx:
  FnCtx{Nil{}, Nil{}, start, False{}, 0}

def FnCtx.us(+c: FnCtx) -> List<&2, U32>:
  match c:
    case FnCtx{us, inv, start, added, slot}: us

def FnCtx.start(+c: FnCtx) -> U32:
  match c:
    case FnCtx{us, inv, start, added, slot}: start

def FnCtx.added(+c: FnCtx) -> Bool:
  match c:
    case FnCtx{us, inv, start, added, slot}: added

def FnCtx.slot(+c: FnCtx) -> U32:
  match c:
    case FnCtx{us, inv, start, added, slot}: slot

def FnCtx.n(+c: FnCtx) -> U32:
  match c:
    case FnCtx{us, inv, start, added, slot}: fn_ctx_n(us)

def FnCtx.hold.of(us: List<&2, U32>, inv: List<&2, U32>, start: U32, slot: U32) -> FnCtx:
  FnCtx{us, inv, start, True{}, slot}

def FnCtx.hold(+c: FnCtx, slot: U32) -> FnCtx:
  match c:
    case FnCtx{us, inv, start, added, slot0}: FnCtx.hold.of(us, inv, start, slot)

# The capture arm is `x.param_like(len(ctx[0]))`, a SEAM (tinygrad/function.py:11), so the
def fn_add.grow(+hit: Bool, +us: List<&2, U32>, x: U32) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, hit, us, List.append(&2, U32, us, [x]))

def fn_add.make.of(+hit: Bool, +us: List<&2, U32>, +inv: List<&2, U32>, start: U32, x: U32) -> FnCtx:
  FnCtx{fn_add.grow(hit, us, x), inv, start, Bool.not(hit), fn_ctx_n(us)}

def fn_add.of(+ar: O.Arena, +us: List<&2, U32>, +inv: List<&2, U32>, start: U32, +g: O.Found) -> FnCtx:
  fn_add.make.of(List.contains(U32, U32.is_eq, inv, fn_buf(g)), us, inv, start, fn_u(g))

def fn_add.of2(+ar: O.Arena, +us: List<&2, U32>, +inv: List<&2, U32>, start: U32, x: U32) -> FnCtx:
  fn_add.of(ar, us, inv, start, O.Found{ar, x})

def fn_add(+ar: O.Arena, +c: FnCtx, x: U32) -> FnCtx:
  match c:
    case FnCtx{us, inv, start, added, slot}: fn_add.of2(ar, us, inv, start, x)

# SECTION D -- `UOp.is_realized` (ops.py:1008), read through `buf_uop`.
def fn_realized.buf(m: Maybe<&2, U32>) -> Bool:
  match m:
    case Some{+b}: Bool.or(U32.is_zero(b), Bool.not(U32.is_zero(b)))
    case _: False{}

def fn_realized.pa(pa: O.ParamArg) -> Bool:
  fn_realized.buf(O.ParamArg.buffer(pa))

def fn_realized.of(arg: O.Arg) -> Bool:
  match arg:
    case O.AParam{pa}: fn_realized.pa(pa)
    case _: False{}

# SECTION E -- `invalid_outputs` (function.py:27-31) and
type BsSt is Data:
  BsSt{h: U32, self: U32, acc: List<&2, U32>}

def fn_realized(+f: O.Found) -> Bool:
  fn_realized.of(fn_arg(f))

def BsSt.self(s: BsSt) -> U32:
  match s:
    case BsSt{h, self, acc}: self

def BsSt.acc(s: BsSt) -> List<&2, U32>:
  match s:
    case BsSt{h, self, acc}: acc

def fn_bslice.of(s: BsSt) -> BsSt:
  match s:
    case BsSt{+h, +self, +acc}: BsSt{h, self, Bool.pick(List<&2, U32>, U32.is_eq(h, self), acc, h <> acc)}

def fn_bslice.go(xs: List<&2, U32>, +s: BsSt) -> List<&2, U32>:
  match xs:
    case Nil{}: BsSt.acc(s)
    case h <> t: fn_bslice.go(t, fn_bslice.of(BsSt{h, BsSt.self(s), BsSt.acc(s)}))

def fn_bslice.of2(+f: O.Found) -> List<&2, U32>:
  fn_bslice.go(O.toposort(O.Arena.budget(O.Found.ar(f)), O.Found.ar(f), O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{O.Found.i(f), False{}}]), False{}}),
               BsSt{O.Found.i(f), O.Found.i(f), Nil{}})

def fn_bslice(+f: O.Found) -> List<&2, U32>:
  fn_bslice.of2(f)

def fn_valinv.put(+ar: O.Arena, b: U32) -> Bool:
  F.is_invalid(ar, b)

def fn_valinv.of(m: Maybe<&1, U32>, +ar: O.Arena) -> Bool:
  match m:
    case Some{+b}: fn_valinv.put(ar, b)
    case _: False{}

def fn_valinv.of2(+fx: F.Folded, +ar: O.Arena, u: U32) -> Bool:
  fn_valinv.of(F.fold.base(ar, F.Folded.t(fx), u), ar)

def fn_valinv(+f: O.Found) -> Bool:
  fn_valinv.of2(F.folded(O.Found.ar(f)), O.Found.ar(f), fn_src(f, 1))

def fn_isstore.of(+op: O.Op, n: U32) -> Bool:
  Bool.and(O.eq_op(op, O.OpsSTORE{}), U32.is_ge(n, 2))

def fn_store_hit.buf(+f: O.Found) -> Bool:
  fn_realized(O.Found{O.Found.ar(f), fn_buf(O.Found{O.Found.ar(f), fn_src0(f)})})

def fn_isstore(+f: O.Found) -> Bool:
  fn_isstore.of(fn_op(f), fn_nsrc(f))

def fn_store_hit.go(store: Bool, inval: Bool, real: Bool) -> Bool:
  Bool.and(store, Bool.and(inval, Bool.not(real)))

def fn_store_hit(+f: O.Found) -> Bool:
  fn_store_hit.go(fn_isstore(f), fn_valinv(f), fn_store_hit.buf(f))

def fn_inv_ins(+ar: O.Arena, +g: O.Found, +acc: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, acc, [fn_buf(O.Found{O.Found.ar(g), fn_src0(g)})])

def fn_inv_put(+ar: O.Arena, +g: O.Found, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, fn_store_hit(g), fn_inv_ins(ar, g, acc), acc)

def fn_inv_go(xs: List<&2, U32>, +ar: O.Arena, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case u <> t: fn_inv_go(t, ar, fn_inv_put(ar, O.Found{ar, u}, acc))

def fn_invalid(+f: O.Found) -> List<&2, U32>:
  fn_inv_go(O.toposort(O.Arena.budget(O.Found.ar(f)), O.Found.ar(f), O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{O.Found.i(f), False{}}]), False{}}),
            O.Found.ar(f), Nil{})

# (`UOp.substitute` IS `graph_rewrite`, ops.py:532). `n` is INCREMENTED for every
type Ren is Data:
  Ren{n: U32, inv: List<&2, U32>, acc: List<&2, U32>}

def Ren.acc(r: Ren) -> List<&2, U32>:
  match r:
    case Ren{n, inv, acc}: acc

def fn_renum.slot(+hit: Bool, n: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, hit, List.append(&2, U32, acc, [n]), acc)

def fn_renum.hit(+inv: List<&2, U32>, u: U32) -> Bool:
  List.contains(U32, U32.is_eq, inv, u)

def fn_renum.step.of(hit: Bool) -> U32:
  match hit:
    case True{}: 1
    case False{}: 0

def fn_renum.step(hit: Bool) -> U32:
  fn_renum.step.of(hit)

def fn_renum.emit(+r: Ren, +g: O.Found) -> Ren:
  match r:
    case Ren{+n, +inv, +acc}: Ren{U32.add(n, fn_renum.step(fn_renum.hit(inv, fn_u(g)))), inv,
                                  fn_renum.slot(fn_renum.hit(inv, fn_u(g)), n, acc)}

def fn_renum.go(xs: List<&2, U32>, +ar: O.Arena, +r: Ren) -> Ren:
  match xs:
    case Nil{}: r
    case h <> t: fn_renum.go(t, ar, fn_renum.emit(r, O.Found{ar, h}))

def fn_renum.go2(+f: O.Found, inv: List<&2, U32>) -> List<&2, U32>:
  Ren.acc(fn_renum.go(O.UOp.toposort(O.Arena.budget(O.Found.ar(f)), O.Found.ar(f), O.Found.i(f)),
                     O.Found.ar(f), Ren{0, inv, Nil{}}))

def fn_renum(+f: O.Found, inv: List<&2, U32>) -> List<&2, U32>:
  fn_renum.go2(f, inv)

# SECTION F -- `pm_ctx` (function.py:19-25), as a `Data` rule table and THIS
def pm_ctx() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{0, [O.OpsBUFFER{}, O.OpsALLOC{}, O.OpsPARAM{}], Nil{}},
              O.PMEntry{1, [O.OpsAFTER{}, O.OpsSTAGE{}], Nil{}}]}

def fn_r1.notparam.of(isparam: Bool, slot: U32) -> Bool:
  Bool.not(Bool.and(isparam, U32.is_ge(slot, 0)))

def fn_r1.notparam(+f: O.Found) -> Bool:
  fn_r1.notparam.of(O.eq_op(fn_op(f), O.OpsPARAM{}), fn_slot(f))

def fn_r1.noparam(xs: List<&2, U32>, +ar: O.Arena) -> Bool:
  match xs:
    case Nil{}: True{}
    case u <> t: Bool.and(fn_r1.notparam(O.Found{ar, u}), fn_r1.noparam(t, ar))

type FnSt is Data:
  FnSt{ar: O.Arena, start: U32}

def FnSt.ar(s: FnSt) -> O.Arena:
  match s:
    case FnSt{ar, start}: ar

def FnSt.start(s: FnSt) -> U32:
  match s:
    case FnSt{ar, start}: start

def fn_r1.some(xs: List<&2, U32>, +s: FnSt) -> Bool:
  match xs:
    case Nil{}: False{}
    case u <> t: Bool.or(fn_implicit(O.Found{FnSt.ar(s), u}, FnSt.start(s)), fn_r1.some(t, s))

def fn_r1.noparam2(+f: O.Found) -> Bool:
  fn_r1.noparam(fn_bslice(f), O.Found.ar(f))

def fn_r1.some2(+f: O.Found, s: FnSt) -> Bool:
  fn_r1.some(O.toposort(O.Arena.budget(O.Found.ar(f)), O.Found.ar(f), O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{O.Found.i(f), False{}}]), False{}}), s)

def fn_r1.of2(first: Bool, second: Bool) -> Bool:
  Bool.and(first, second)

def fn_r1(+f: O.Found, s: FnSt) -> Bool:
  fn_r1.of2(fn_r1.noparam2(f), fn_r1.some2(f, s))

type Fired is Data:
  Fired{ok: Bool, ctx: FnCtx}

def Fired.of(ok: Bool, +c: FnCtx) -> Fired:
  Fired{ok, c}

def Fired.ok(f: Fired) -> Bool:
  match f:
    case Fired{ok, ctx}: ok

def Fired.ctx(f: Fired) -> FnCtx:
  match f:
    case Fired{ok, ctx}: ctx

def fn_r0.of3(+hit: Bool, +ar: O.Arena, +c: FnCtx, +g: O.Found) -> Fired:
  Fired.of(hit, Bool.pick(FnCtx, hit, fn_add(ar, c, fn_u(g)), c))

def fn_r0(+ar: O.Arena, +c: FnCtx, +g: O.Found) -> Fired:
  fn_r0.of3(fn_implicit(g, FnCtx.start(c)), ar, c, g)

def fn_rule1(+ar: O.Arena, +c: FnCtx, +g: O.Found) -> Fired:
  fn_r0.of3(fn_r1(g, FnSt{ar, FnCtx.start(c)}), ar, c, g)

def fn_dispatch.go(tag: U32, +ar: O.Arena, +c: FnCtx, +g: O.Found) -> Fired:
  match tag:
    case 0: fn_r0(ar, c, g)
    case _: fn_rule1(ar, c, g)

def fn_dispatch(tag: U32, +ar: O.Arena, +c: FnCtx, +g: O.Found) -> Fired:
  fn_dispatch.go(tag, ar, c, g)

def fn_try(claimed: Bool, tag: U32, +ar: O.Arena, +c: FnCtx, +g: O.Found) -> Fired:
  match claimed:
    case True{}: fn_dispatch(tag, ar, c, g)
    case _: Fired.of(False{}, c)

# function.py:78 -- "caller-owned storage left in the graph becomes implicit
def fn_scan.keep(+c: FnCtx, +f: Fired) -> FnCtx:
  Bool.pick(FnCtx, Fired.ok(f), Fired.ctx(f), c)

def fn_scan.put.go(todo: List<&2, O.PMEntry>, +g: O.Found, +ar: O.Arena, +c: FnCtx) -> FnCtx:
  match todo:
    case Nil{}: c
    case +e <> t: fn_scan.put.go(t, g, ar, fn_scan.keep(c, fn_try(O.op_in(O.PMEntry.ops(e), O.Node.op(O.Arena.node(ar, fn_u(g)))),
                                                                O.PMEntry.tag(e), ar, c, g)))

def fn_scan.put2(+g: O.Found, +ar: O.Arena, +c: FnCtx, rules: O.PMEntrys) -> FnCtx:
  fn_scan.put.go(O.PMEntrys.es(rules), g, ar, c)

def fn_scan(xs: List<&2, U32>, +ar: O.Arena, +c: FnCtx, +rules: O.PMEntrys) -> FnCtx:
  match xs:
    case Nil{}: c
    case u <> t: fn_scan(t, ar, fn_scan.put2(O.Found{ar, u}, ar, c, rules), rules)

def fn_pm_ctx(+f: O.Found, +c: FnCtx) -> FnCtx:
  fn_scan(List.reverse(&2, U32, O.UOp.toposort(O.Arena.budget(O.Found.ar(f)), O.Found.ar(f), O.Found.i(f))),
          O.Found.ar(f), c, pm_ctx())

# SECTION G -- `_function` (function.py:39-98) and `function` (101-113).
type Fn is Data:
  Fn{precompile: Bool, precompile_backward: Bool, allow_implicit: Bool, depth: U32}

def Fn.of() -> Fn:
  Fn{False{}, False{}, False{}, 0}

def Fn.depth(+f: Fn) -> U32:
  match f:
    case Fn{precompile, precompile_backward, allow_implicit, depth}: depth

def Fn.precompile(+f: Fn) -> Bool:
  match f:
    case Fn{precompile, precompile_backward, allow_implicit, depth}: precompile

def Fn.allow_implicit(+f: Fn) -> Bool:
  match f:
    case Fn{precompile, precompile_backward, allow_implicit, depth}: allow_implicit

def fn_enter.of(+f: Fn, d: U32) -> Fn:
  match f:
    case Fn{precompile, precompile_backward, allow_implicit, depth}:
      Fn{precompile, precompile_backward, allow_implicit, U32.add(d, 1)}

# function.py:58-59 -- "disable realize/schedule while this is running" and "run it
def fn_exit.of(+f: Fn, d: U32) -> Fn:
  match f:
    case Fn{precompile, precompile_backward, allow_implicit, depth}:
      Fn{precompile, precompile_backward, allow_implicit, U32.sub(d, 1)}

def fn_enter(+f: Fn) -> Fn:
  fn_enter.of(f, Fn.depth(f))

# function.py:67-72. `isinstance(ret, Tensor)` / a tuple of Tensors / ELSE. The
type FnRet is Data:
  FnRet{kind: U32, n: U32}

def fn_exit(+f: Fn) -> Fn:
  fn_exit.of(f, Fn.depth(f))

def fn_ret.kind(r: FnRet) -> U32:
  match r:
    case FnRet{kind, n}: kind


def fn_ret_name.of(kind: U32) -> String:
  match kind:
    case 0: "<class 'int'>"
    case _: "<class 'NoneType'>"
def fn_ret_name(kind: U32) -> String:
  fn_ret_name.of(kind)
def fn_ret_msg(r: FnRet) -> String:
  String.concat(["function return type ", fn_ret_name(fn_ret.kind(r)), " not supported"])

# SECTION H -- `__call__` (function.py:50-98), the PORTED branches, in order.
type Dedup is Data:
  Dedup{r: List<&2, U32>}

def Dedup.r(d: Dedup) -> List<&2, U32>:
  match d:
    case Dedup{r}: r

def Dedup.of(+g: O.Found, +d: Dedup) -> Dedup:
  Dedup{Bool.pick(List<&2, U32>, List.contains(U32, U32.is_eq, Dedup.r(d), fn_u(g)),
                  Dedup.r(d), List.append(&2, U32, Dedup.r(d), [fn_u(g)]))}

# function.py:55 -- "deduplicate input_uops, keeping the first occurrence index for
def fn_call_uops.put(x: U32, +d: Dedup) -> Dedup:
  Dedup.of(O.Found{O.Arena.empty(), x}, d)

def fn_call_uops.of(xs: List<&2, U32>, +d: Dedup) -> Dedup:
  match xs:
    case Nil{}: d
    case x <> t: fn_call_uops.of(t, fn_call_uops.put(x, d))

def fn_call_uops(us: List<&2, U32>) -> List<&2, U32>:
  Dedup.r(fn_call_uops.of(us, Dedup{Nil{}}))

# function.py:83-87, the `allow_implicit=False` refusal, and its TEXT.
def fn_imp_hit.of(+g: O.Found, +ar: O.Arena) -> Bool:
  Bool.or(O.eq_op(fn_op(g), O.OpsBUFFER{}), O.eq_op(fn_op(g), O.OpsALLOC{}))

def fn_imp_hit(+g: O.Found, +ar: O.Arena) -> Bool:
  fn_imp_hit.of(g, ar)

def fn_imp_put(+ar: O.Arena, +g: O.Found, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, fn_imp_hit(g, ar), List.append(&2, U32, acc, [fn_u(g)]), acc)

def fn_imp_take(xs: List<&2, U32>, +ar: O.Arena, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case u <> t: fn_imp_take(t, ar, fn_imp_put(ar, O.Found{ar, u}, acc))

def fn_implicit_bufs(+ar: O.Arena, c: FnCtx, num_explicit: U32) -> List<&2, U32>:
  fn_imp_take(List.drop(&2, U32, FnCtx.us(c), U32.to_nat(num_explicit)), ar, Nil{})

def fn_imp_dt.of(dt: S.Dt) -> String:
  String.concat(["dtypes.", T.dt_name(dt)])

def fn_imp_dev(+f: O.Found) -> String:
  T.tn_repr.devname(T.tn_dev(T.tn_new(O.Found.ar(f), O.Found.i(f))))

def fn_imp_dt(+f: O.Found) -> String:
  fn_imp_dt.of(T.tn_repr.dt(T.tn_new(O.Found.ar(f), O.Found.i(f))))

def FN_NOSZ() -> U32: 4294967295

def fn_imp_dim.of(d: O.Sint) -> U32:
  match d:
    case O.SI{i}: H.lo32(i)
    case _: FN_NOSZ()

def fn_imp_dim(d: O.Sint) -> U32:
  fn_imp_dim.of(d)

def fn_imp_sz.go(ds: List<&2, O.Sint>, acc: U32) -> U32:
  List.foldl(~&2, ~O.Sint, ~U32, (a: U32) => (d: O.Sint) => U32.mul(a, fn_imp_dim(d)), ds, acc)

def fn_imp_sz.of2(ds: List<&2, O.Sint>) -> U32:
  fn_imp_sz.go(ds, 1)

def fn_imp_sz.of(m: Maybe<&2, List<&2, O.Sint>>) -> U32:
  match m:
    case Some{ds}: fn_imp_sz.of2(ds)
    case _: FN_NOSZ()

def fn_imp_sz(+f: O.Found) -> U32:
  fn_imp_sz.of(T.tn_dims(T.tn_new(O.Found.ar(f), O.Found.i(f))))

def fn_imp_row.of(+f: O.Found, i: U32) -> String:
  String.concat([U32.show(i), ": dtype=", fn_imp_dt(f), ", size=", U32.show(fn_imp_sz(f)),
                 ", device=", fn_imp_dev(f)])

def fn_imp_row.of2(+f: O.Found, i: U32) -> String:
  fn_imp_row.of(f, i)

type Imp is Data:
  Imp{n: U32, rows: List<&2, String>}

def Imp.n(st: Imp) -> U32:
  match st:
    case Imp{n, rows}: n

def Imp.rows(st: Imp) -> List<&2, String>:
  match st:
    case Imp{n, rows}: rows

def fn_imp_emit(+st: Imp, row: String) -> Imp:
  match st:
    case Imp{+n, +rows}: Imp{U32.add(n, 1), List.append(&2, String, rows, [row])}

def fn_imp_body.go(+ar: O.Arena, xs: List<&2, U32>, +st: Imp) -> Imp:
  match xs:
    case Nil{}: st
    case u <> t: fn_imp_body.go(ar, t, fn_imp_emit(st, fn_imp_row.of2(O.Found{ar, u}, Imp.n(st))))

def fn_imp_body(+ar: O.Arena, xs: List<&2, U32>) -> String:
  String.join(Imp.rows(fn_imp_body.go(ar, xs, Imp{0, Nil{}})), "\n  ")

def fn_implicit_msg.of(+bs: List<&2, U32>, name: String, +ar: O.Arena) -> String:
  String.concat(["function ", name, " has ", U32.show(fn_ctx_n(bs)),
                 " implicit buffer(s), but allow_implicit=False", "\n  ", fn_imp_body(ar, bs)])

# function.py:93. `f"{uret.key.hex()[:8]} in {(time.perf_counter()-st)*1000:8.2f} ms: {name}"`
def fn_trace.indent.go(d: Nat, +acc: List<&2, String>) -> List<&2, String>:
  match d:
    case 0n: acc
    case Succ{p}: fn_trace.indent.go(p, List.append(&2, String, acc, ["  "]))

def fn_implicit_msg(name: String, +ar: O.Arena, +c: FnCtx, +num_explicit: U32) -> String:
  fn_implicit_msg.of(fn_implicit_bufs(ar, c, num_explicit), name, ar)

def fn_trace.ind.of(depth: U32, acc: List<&2, String>) -> String:
  String.concat(fn_trace.indent.go(U32.to_nat(depth), acc))

def fn_trace.ind(depth: U32) -> String:
  fn_trace.ind.of(depth, Nil{})

def fn_trace.of(depth: U32, key8: String, ms: String, name: String) -> String:
  String.concat([fn_trace.ind(depth), "function ", key8, " in ", ms, " ms: ", name])

def fn_name(has: Bool, nm: String, dflt: String) -> String:
  Bool.pick(String, has, nm, dflt)


def fn_trace(depth: U32, key8: U32, ms: U32, name: String) -> String:
  fn_trace.of(depth, U32.show(key8), U32.show(ms), name)

def fx_pa(slot: U32, dt: S.Dt, vv: Maybe<&2, O.PyRange>,
          addr: S.Addr, bor: Bool, buf: Maybe<&2, U32>) -> O.ParamArg:
  O.ParamArg{slot, dt, vv, None{}, addr, None{}, False{}, None{}, buf, bor, None{}, None{}}

def fx_node(+ar: O.Arena, +op: O.Op, srcs: List<&2, U32>, arg: O.Arg) -> O.Found:
  O.UOp.new(ar, op, srcs, arg, O.TNone{})

def fx_node.param(+ar: O.Arena, +op: O.Op, size: Maybe<&2, U32>, arg: O.Arg) -> O.Found:
  O.UOp.new.param(ar, op, size, arg, O.TNone{})

def fx_buf.of(+ar: O.Arena, slot: U32, size: U32, buf: Maybe<&2, U32>) -> O.Found:
  fx_node.param(ar, O.OpsBUFFER{}, Some{size}, O.AParam{fx_pa(slot, S.single(), None{}, S.AGlobal{}, False{}, buf)})

def fx_nbuf_on(+ar: O.Arena, slot: U32, size: U32) -> O.Found:
  fx_buf.of(ar, slot, size, Some{0})

def fx_nbuf(slot: U32, size: U32) -> O.Found:
  fx_nbuf_on(O.Arena.empty(), slot, size)

def fx_buf(slot: U32, size: U32, buf: Maybe<&2, U32>) -> O.Found:
  fx_buf.of(O.Arena.empty(), slot, size, buf)

def fx_alloc.of(+ar: O.Arena, slot: U32, bor: Bool) -> O.Found:
  fx_node.param(ar, O.OpsALLOC{}, Some{4}, O.AParam{fx_pa(slot, S.single(), None{}, S.AGlobal{}, bor, None{})})

# STACK -- upstream's `src=(UOp(Ops.STACK),)` at `ops.py:1002`, which is exactly
def fx_scalar.of(+ar: O.Arena, slot: U32, vv: Maybe<&2, O.PyRange>, addr: S.Addr, size: Maybe<&2, U32>) -> O.Found:
  fx_node.param(ar, O.OpsPARAM{}, size, O.AParam{fx_pa(slot, S.int32(), vv, addr, False{}, None{})})

def fx_alloc(slot: U32, bor: Bool) -> O.Found:
  fx_alloc.of(O.Arena.empty(), slot, bor)

def fx_vrange() -> Maybe<&2, O.PyRange>:
  Some{O.PyRange{H.i64_of_i32(0), H.i64_of_i32(9)}}

def fx_scalar(slot: U32, vv: Maybe<&2, O.PyRange>, addr: S.Addr, size: Maybe<&2, U32>) -> O.Found:
  fx_scalar.of(O.Arena.empty(), slot, vv, addr, size)

# `CONST(Invalid)` -- `fold.bend`'s `is_invalid` is the reader.
def fx_inval(+ar: O.Arena) -> O.Found:
  fx_node(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInvalid{}})

def fx_ci(+ar: O.Arena, v: U32) -> O.Found:
  fx_node(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(v)}})

def fx_store.of(+ar: O.Arena, b: U32, v: U32) -> O.Found:
  fx_node(ar, O.OpsSTORE{}, [b, v], O.ANone{})

def fx_sink(+ar: O.Arena, srcs: List<&2, U32>) -> O.Found:
  fx_node(ar, O.OpsSINK{}, srcs, O.ANone{})

def fx_store(+ar: O.Arena, b: U32, v: U32) -> O.Found:
  fx_store.of(ar, b, v)

def fx_after.of(+ar: O.Arena, d: U32, g: U32) -> O.Found:
  fx_node(ar, O.OpsAFTER{}, [d, g], O.ANone{})

def fx_add(+ar: O.Arena, x: U32, y: U32) -> O.Found:
  fx_node(ar, O.OpsADD{}, [x, y], O.ANone{})

def fx_after(+ar: O.Arena, d: U32, g: U32) -> O.Found:
  fx_after.of(ar, d, g)

def b2u(b: Bool) -> U32:
  match b:
    case True{}: 1
    case False{}: 0

def bshow(b: Bool) -> String:
  U32.show(b2u(b))

# -- the ctx printer ---------------------------------------------------------
def ctx_ops.go(+ar: O.Arena, xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case u <> t: ctx_ops.go(ar, t, List.append(&2, String, acc, [O.Ops.name(O.Node.op(O.Arena.node(ar, u)))]))

def ctx_ops(ar: O.Arena, c: FnCtx) -> String:
  String.join(ctx_ops.go(ar, FnCtx.us(c), Nil{}), "|")

def fn_pm_ctx_top(+f: O.Found, +c: FnCtx) -> FnCtx:
  fn_scan(O.UOp.toposort(O.Arena.budget(O.Found.ar(f)), O.Found.ar(f), O.Found.i(f)), O.Found.ar(f), c, pm_ctx())

def pctx_row(c0: FnCtx, +bot: FnCtx, +top: FnCtx, +ar: O.Arena) -> String:
  String.concat(["bot=", U32.show(FnCtx.n(bot)), "/", ctx_ops(ar, bot),
                 " top=", U32.show(FnCtx.n(top)), "/", ctx_ops(ar, top)])

def pctx_of(+c0: FnCtx, +f: O.Found) -> String:
  pctx_row(c0, fn_pm_ctx(f, c0), fn_pm_ctx_top(f, c0), O.Found.ar(f))


def fx_aft(+ar: O.Arena, d: U32, g: U32) -> O.Found:
  fx_node(ar, O.OpsAFTER{}, [d, g], O.ANone{})
def fx_buf_param_on(+ar: O.Arena, slot: U32) -> O.Found:
  fx_node.param(ar, O.OpsPARAM{}, Some{4}, O.AParam{fx_pa(slot, S.single(), None{}, S.AGlobal{}, False{}, None{})})
def fx_buf_param(slot: U32) -> O.Found:
  fx_buf_param_on(O.Arena.empty(), slot)

def iis_buf() -> String:
  +f = fx_buf(0, 4, Some{0})
  String.concat(["iis_buf=", bshow(fn_implicit(f, 0))])

# slot 0 < alloc_start 1 with `bind_on_realize=True`. CPython: `True`.
def iis_alloc_lt() -> String:
  +f = fx_alloc(0, True{})
  String.concat(["iis_alloc_lt=", bshow(fn_implicit(f, 1))])

# slot 1 is NOT < alloc_start 1. CPython: `False`. The `<` and not the `<=`.
def iis_alloc_ge() -> String:
  +f = fx_alloc(1, True{})
  String.concat(["iis_alloc_ge=", bshow(fn_implicit(f, 1))])

# slot 5, alloc_start 0. CPython: `False`.
def iis_alloc_far() -> String:
  +f = fx_alloc(5, True{})
  String.concat(["iis_alloc_far=", bshow(fn_implicit(f, 0))])

# `bind_on_realize=False` wins over a generous alloc_start. CPython: `False`.
def iis_alloc_nobor() -> String:
  +f = fx_alloc(0, False{})
  String.concat(["iis_alloc_nobor=", bshow(fn_implicit(f, 9))])

def iis_var_p0() -> String:
  +f = fx_scalar(0, fx_vrange(), S.Aalu{}, None{})
  String.concat(["iis_var_p0=", bshow(fn_implicit(f, 0))])

# no value range. CPython: `False`.
def iis_var_novmin() -> String:
  +f = fx_scalar(FN_NEG1(), None{}, S.Aalu{}, None{})
  String.concat(["iis_var_novmin=", bshow(fn_implicit(f, 0))])

def iis_var_1d() -> String:
  +f = fx_scalar(FN_NEG1(), fx_vrange(), S.Aalu{}, Some{4})
  String.concat(["iis_var_1d=", bshow(fn_implicit(f, 0))])

# `addrspace=REG` is not ALU. CPython: `False`.
def iis_var_reg() -> String:
  +f = fx_scalar(FN_NEG1(), fx_vrange(), S.AReg{}, None{})
  String.concat(["iis_var_reg=", bshow(fn_implicit(f, 0))])

# a CONST. CPython: `False`.
def iis_const() -> String:
  +f = fx_ci(O.Arena.empty(), 7)
  String.concat(["iis_const=", bshow(fn_implicit(f, 0))])

def iis_param_buf() -> String:
  +f = fx_buf_param(0)
  String.concat(["iis_param_buf=", bshow(fn_implicit(f, 0))])

def add_first() -> String:
  +g = fx_buf(0, 4, Some{0})
  +c1 = fn_add(O.Found.ar(g), FnCtx.of2(9), fn_u(g))
  +c2 = fn_add(O.Found.ar(g), c1, fn_u(g))
  String.concat(["add_first=", U32.show(FnCtx.slot(c1)), " add_again=", U32.show(FnCtx.slot(c2)),
                 " add_len=", U32.show(FnCtx.n(c2))])

def add_refused() -> String:
  +g = fx_buf(0, 4, Some{0})
  +c = fn_add(O.Found.ar(g), FnCtx{Nil{}, [fn_u(g)], 9, False{}, 0}, fn_u(g))
  String.concat(["add_refused=", bshow(FnCtx.added(c)), " add_ref_len=", U32.show(FnCtx.n(c)),
                 " add_ref_slot=", U32.show(FnCtx.slot(c))])

def fx_inv1.of(+ar: O.Arena, +b: O.Found, +v: O.Found) -> O.Found:
  +s = fx_store.of(ar, fn_u(b), fn_u(v))
  fx_sink(O.Found.ar(s), [fn_u(s)])

def fx_inv1(+b: O.Found, +v: O.Found) -> O.Found:
  fx_inv1.of(O.Found.ar(v), b, v)
def fx_inv2.of2(+ar: O.Arena, +s1: O.Found, +b: O.Found, +v: O.Found) -> O.Found:
  +a2 = fx_alloc.of(ar, 2, True{})
  +s2 = fx_store.of(O.Found.ar(a2), fn_u(a2), fn_u(v))
  fx_sink(O.Found.ar(s2), [fn_u(s1), fn_u(s2)])

def fx_inv2.of(+ar: O.Arena, +b: O.Found, +v: O.Found) -> O.Found:
  +s1 = fx_store.of(ar, fn_u(b), fn_u(v))
  fx_inv2.of2(O.Found.ar(s1), s1, b, v)

def fx_inv2(+b: O.Found, +v: O.Found) -> O.Found:
  fx_inv2.of(O.Found.ar(v), b, v)

def fx_gap.of2(+ar: O.Arena, +s1: O.Found, +m: O.Found, +b: O.Found, +v: O.Found) -> O.Found:
  +a2 = fx_alloc.of(ar, 2, True{})
  +s2 = fx_store.of(O.Found.ar(a2), fn_u(a2), fn_u(v))
  fx_sink(O.Found.ar(s2), [fn_u(s1), fn_u(m), fn_u(s2)])

def fx_gap.of(+ar: O.Arena, +b: O.Found, +v: O.Found) -> O.Found:
  +s1 = fx_store.of(ar, fn_u(b), fn_u(v))
  +m = fx_add(O.Found.ar(s1), fn_u(b), fn_u(b))
  fx_gap.of2(O.Found.ar(m), s1, m, b, v)

def fx_gap(+b: O.Found, +v: O.Found) -> O.Found:
  fx_gap.of(O.Found.ar(v), b, v)

def inv_one() -> String:
  +b = fx_alloc(1, True{})
  +v = fx_inval(O.Found.ar(b))
  String.concat(["inv_one=", U32.show(fn_ctx_n(fn_invalid(fx_inv1(b, v))))])

def inv_ok() -> String:
  +b = fx_alloc(1, True{})
  +v = fx_ci(O.Found.ar(b), 7)
  String.concat(["inv_ok=", U32.show(fn_ctx_n(fn_invalid(fx_inv1(b, v))))])

# two invalid buffers. CPython: 2.
def inv_two() -> String:
  +b = fx_alloc(1, True{})
  +v = fx_inval(O.Found.ar(b))
  String.concat(["inv_two=", U32.show(fn_ctx_n(fn_invalid(fx_inv2(b, v))))])

def inv_real() -> String:
  +g = fx_buf(0, 4, Some{0})
  +v = fx_inval(O.Found.ar(g))
  +s = fx_store.of(O.Found.ar(v), fn_u(g), fn_u(v))
  +k = fx_sink(O.Found.ar(s), [fn_u(s)])
  String.concat(["inv_real=", U32.show(fn_ctx_n(fn_invalid(k)))])

def inv_notstore() -> String:
  +b = fx_alloc(1, True{})
  +v = fx_inval(O.Found.ar(b))
  +m = fx_add(O.Found.ar(v), fn_u(b), fn_u(v))
  String.concat(["inv_notstore=", U32.show(fn_ctx_n(fn_invalid(fx_sink(O.Found.ar(m), [fn_u(m)]))))])

def fn_slots.go(xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: fn_slots.go(t, List.append(&2, String, acc, [U32.show(h)]))

def fn_slots(xs: List<&2, U32>) -> List<&2, String>:
  fn_slots.go(xs, Nil{})
def fn_slots_row(+g: O.Found) -> String:
  String.concat([String.join(fn_slots(fn_renum(g, fn_invalid(g))), "|"),
                 "@", U32.show(fn_ctx_n(O.UOp.toposort(O.Arena.budget(O.Found.ar(g)), O.Found.ar(g), fn_u(g))))])

def renum_one() -> String:
  +b = fx_alloc(1, True{})
  +v = fx_inval(O.Found.ar(b))
  +g = fx_inv1(b, v)
  String.concat(["renum_one=", fn_slots_row(g)])

# toposort" counter ALSO answers `0|1` here, so this row does NOT pin the filter.
def renum_two() -> String:
  +b = fx_alloc(1, True{})
  +v = fx_inval(O.Found.ar(b))
  String.concat(["renum_two=", fn_slots_row(fx_inv2(b, v))])

def renum_gap() -> String:
  +b = fx_alloc(1, True{})
  +v = fx_inval(O.Found.ar(b))
  String.concat(["renum_gap=", fn_slots_row(fx_gap(b, v))])

def pctx_ops.go(ops: List<&2, O.Op>, +acc: List<&2, String>) -> List<&2, String>:
  match ops:
    case Nil{}: acc
    case o <> t: pctx_ops.go(t, List.append(&2, String, acc, [O.Ops.name(o)]))

def pctx_ops(ops: List<&2, O.Op>) -> List<&2, String>:
  pctx_ops.go(ops, Nil{})

def pctx_table.one(i: U32, +e: O.PMEntry) -> String:
  String.concat([U32.show(i), ":", String.join(pctx_ops(O.PMEntry.ops(e)), "/")])

type Ix is Data:
  Ix{i: U32, acc: List<&2, String>}

def Ix.acc(x: Ix) -> List<&2, String>:
  match x:
    case Ix{i, acc}: acc

def Ix.grow(+e: O.PMEntry, x: Ix) -> Ix:
  match x:
    case Ix{+i, +acc}: Ix{U32.add(i, 1), List.append(&2, String, acc, [pctx_table.one(i, e)])}

def pctx_table.go(es: List<&2, O.PMEntry>, x: Ix) -> Ix:
  match es:
    case Nil{}: x
    case +e <> t: pctx_table.go(t, Ix.grow(e, x))

def pctx_table.put(x: Ix) -> List<&2, String>:
  Ix.acc(x)

def pctx_table.of(ts: O.PMEntrys) -> String:
  String.join(pctx_table.put(pctx_table.go(O.PMEntrys.es(ts), Ix{0, Nil{}})), " ")

def pctx_table() -> String:
  pctx_table.of(pm_ctx())

# A realized BUFFER alone: CPython captures 1 node, `BUFFER` -- rule 0.
def pctx_buf() -> String:
  +g = fx_buf(0, 4, Some{0})
  String.concat(["pctx_buf=", pctx_of(FnCtx.of2(0), g)])

def pctx_fresh() -> String:
  +g = fx_alloc(0, False{})
  String.concat(["pctx_fresh=", pctx_of(FnCtx.of2(0), g)])

def pctx_add01() -> String:
  +f0 = fx_alloc(0, False{})
  +c = fx_ci(O.Found.ar(f0), 7)
  +g = fx_add(O.Found.ar(c), fn_u(f0), fn_u(c))
  String.concat(["pctx_add01=", MX.mxw_sig(O.Found.ar(g), fn_u(g)), " ", pctx_of(FnCtx.of2(0), g)])

def pctx_add10() -> String:
  +f0 = fx_alloc(0, False{})
  +c = fx_ci(O.Found.ar(f0), 7)
  +g = fx_add(O.Found.ar(c), fn_u(c), fn_u(f0))
  String.concat(["pctx_add10=", MX.mxw_sig(O.Found.ar(g), fn_u(g)), " ", pctx_of(FnCtx.of2(0), g)])

def pctx_aft_p0() -> String:
  +b = fx_alloc(0, False{})
  +p = fx_buf_param_on(O.Found.ar(b), 0)
  String.concat(["pctx_aft_p0=", pctx_of(FnCtx.of2(0), fx_aft(O.Found.ar(p), fn_u(b), fn_u(p)))])

def pctx_aft_buf() -> String:
  +b = fx_buf(0, 4, Some{0})
  +f0 = fx_alloc.of(O.Found.ar(b), 1, False{})
  String.concat(["pctx_aft_buf=", pctx_of(FnCtx.of2(0), fx_aft(O.Found.ar(f0), fn_u(b), fn_u(f0)))])

def pctx_aft_slot0() -> String:
  +g = fx_buf(0, 4, Some{0})
  +p = fx_buf_param_on(O.Found.ar(g), 0)
  String.concat(["pctx_aft_slot0=", pctx_of(FnCtx.of2(0), fx_aft(O.Found.ar(p), fn_u(g), fn_u(p)))])

# (ops.py:278). A one-src node's slice is EMPTY and its toposort has 1, so the
def bs_n() -> String:
  +b = fx_alloc(0, True{})
  +v = fx_inval(O.Found.ar(b))
  +k = fx_aft(O.Found.ar(v), fn_u(b), fn_u(v))
  String.concat(["bs_n=", U32.show(fn_ctx_n(fn_bslice(k))),
                 " bs_top=", U32.show(fn_ctx_n(O.toposort(O.Arena.budget(O.Found.ar(k)), O.Found.ar(k), O.Topo{Nil{}, List.append(&2, O.Frame, Nil{}, [O.Frame{fn_u(k), False{}}]), False{}})))])

def fn_ret_of(k: U32) -> FnRet:
  FnRet{k, 1}

def ret_int() -> String:
  String.concat(["ret_int=|", fn_ret_msg(fn_ret_of(0))])

# `NoneType`, the return of a body that fell off the end.
def ret_none() -> String:
  String.concat(["ret_none=|", fn_ret_msg(fn_ret_of(2))])

def imp_one.of(+g: O.Found) -> String:
  String.concat(["imp_one=|", fn_implicit_msg.of([fn_u(g)], "f5", O.Found.ar(g))])

def imp_one() -> String:
  imp_one.of(fx_nbuf(0, 4))

def imp_two.of(+g0: O.Found, +g1: O.Found) -> String:
  String.concat(["imp_two=|", fn_implicit_msg.of([fn_u(g0), fn_u(g1)], "f5", O.Found.ar(g0))])

def imp_two() -> String:
  imp_two.of(fx_nbuf(0, 4), fx_nbuf(1, 4))

def imp_tail.of2(+g: O.Found, +c: FnCtx) -> String:
  String.concat(["imp_tail=", U32.show(fn_ctx_n(fn_implicit_bufs(O.Found.ar(g), c, 0))),
                 "/", U32.show(fn_ctx_n(fn_implicit_bufs(O.Found.ar(g), c, 1)))])

def imp_tail.of(+g: O.Found) -> String:
  imp_tail.of2(g, fn_add(O.Found.ar(g), FnCtx{Nil{}, Nil{}, 0, False{}, 0}, fn_u(g)))

def imp_tail() -> String:
  imp_tail.of(fx_nbuf(0, 4))

def dep_enter() -> String:
  String.concat(["dep_enter=", U32.show(Fn.depth(fn_enter(Fn.of())))])

def dep_exit() -> String:
  String.concat(["dep_exit=", U32.show(Fn.depth(fn_exit(fn_enter(Fn.of()))))])

def dep_shared.of3(a: Fn, b: Fn) -> Fn:
  fn_exit(a)

def dep_shared.of2(a: Fn, b: Fn) -> Fn:
  dep_shared.of3(fn_enter(a), b)

def dep_shared.of(a: Fn, b: Fn) -> Fn:
  dep_shared.of2(fn_enter(a), b)

def dep_shared() -> String:
  String.concat(["dep_shared=", U32.show(Fn.depth(dep_shared.of(Fn.of(), Fn.of())))])

# function.py:101-113. BOTH SPELLINGS, and the difference is which argument is
def function_(precompile: Bool, precompile_backward: Bool, allow_implicit: Bool) -> Fn:
  Fn{precompile, precompile_backward, allow_implicit, 0}

def function.curried(precompile: Bool, precompile_backward: Bool, allow_implicit: Bool) -> Fn:
  function_(precompile, precompile_backward, allow_implicit)

def fac_eq.pair(x: Bool, y: Bool) -> Bool:
  Bool.pick(Bool, Bool.xor(x, y), False{}, True{})

def fac_eq.of(+a: Fn, +b: Fn) -> Bool:
  Bool.and(fac_eq.pair(Fn.precompile(a), Fn.precompile(b)),
           fac_eq.pair(Fn.allow_implicit(a), Fn.allow_implicit(b)))

def fac_eq(a: Fn, b: Fn) -> Bool:
  fac_eq.of(a, b)

def fac_same() -> String:
  String.concat(["fac_same=", bshow(fac_eq(function_(True{}, False{}, False{}),
                                         function.curried(True{}, False{}, False{})))])

def fac_flags() -> String:
  String.concat(["fac_flags=", bshow(Fn.precompile(function_(True{}, False{}, True{}))),
                 bshow(Fn.allow_implicit(function_(True{}, False{}, True{})))])

def fac_fresh() -> String:
  String.concat(["fac_fresh=", U32.show(Fn.depth(function_(False{}, False{}, False{})))])

def fac_diff() -> String:
  String.concat(["fac_diff=", bshow(fac_eq(function_(True{}, False{}, False{}),
                                         function_(False{}, False{}, False{})))])

def callu_ops.of3(+g: O.Found, +xs: List<&2, U32>, n: U32) -> String:
  String.concat(["callu_ops=", U32.show(n), "/",
                 ctx_ops(O.Found.ar(g), FnCtx{xs, Nil{}, 0, False{}, 0})])

def callu_ops.of2(+g: O.Found, +xs: List<&2, U32>) -> String:
  callu_ops.of3(g, xs, U32.from_nat(List.length(&2, U32, xs)))

def callu_ops.of(+g: O.Found) -> String:
  callu_ops.of2(g, fn_call_uops([fn_u(g), 7, fn_u(g)]))

def callu_ops() -> String:
  callu_ops.of(fx_buf(0, 4, Some{0}))

def trace0() -> String:
  String.concat(["trace0=|", fn_trace(0, 3735928559, 12, "f5")])

def trace2() -> String:
  String.concat(["trace2=|", fn_trace(2, 3735928559, 12, "f5")])

