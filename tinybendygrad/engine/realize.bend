# role is the `ExecContext` dataclass at realize.py:118. REPORTED, NOT GUESSED AT: the port follows
import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
# ops.py:1618's `ret is not uop`: `movement.bend`'s `hop_self` is that clause, it was
import ./../uop/movement.bend as M
import ./../mixin/movement.bend as MX
import ./../tensor.bend as T
def has_cst(m: Maybe<&2, O.Const>) -> Bool:
  match m:
    case Some{_}: True{}
    case _: False{}

def has_str(m: Maybe<&2, String>) -> Bool:
  match m:
    case Some{_}: True{}
    case _: False{}

def has_dev(m: Maybe<&2, S.Dev>) -> Bool:
  match m:
    case Some{_}: True{}
    case _: False{}

def has_u32(m: Maybe<&2, U32>) -> Bool:
  match m:
    case Some{_}: True{}
    case _: False{}

def has_range(m: Maybe<&2, O.PyRange>) -> Bool:
  match m:
    case Some{_}: True{}
    case _: False{}
def bl_u.go(b: Bool, t: U32, f: U32) -> U32:
  match b:
    case True{}: t
    case False{}: f

def bl_u(b: Bool, t: U32, f: U32) -> U32:
  bl_u.go(b, t, f)

def bl_t.go(b: Bool, t: List<&2, U32>, f: List<&2, U32>) -> List<&2, U32>:
  match b:
    case True{}: t
    case False{}: f

def bl_t(b: Bool, t: List<&2, U32>, f: List<&2, U32>) -> List<&2, U32>:
  bl_t.go(b, t, f)

# `call.body` -- ops.py:565, which realize.py reads on lines 22, 39, 48, 58, 76,
type PArg is Data:
  PArg{is_pv: Bool, has_val: Bool, is_alu: Bool, has_vm: Bool, slot: U32, nm: Maybe<&2, String>, dev: Maybe<&2, S.Dev>}

def PArg.of.p(pa: O.ParamArg) -> PArg:
  match pa:
    case O.ParamArg{slot, dtype, vmin_vmax, name, addrspace, device, volatile, image, buffer, bind_on_realize, val, spec}:
      PArg{True{}, has_cst(val), O.eq_addr(addrspace, S.Aalu{}), has_range(vmin_vmax), slot, name, device}

def PArg.of(a: O.Arg) -> PArg:
  match a:
    case O.AParam{pa}: PArg.of.p(pa)
    case _: PArg{False{}, False{}, False{}, False{}, 0, None{}, None{}}

# `PArg` -- THE FACTS OFF A `ParamArg`. `is_bound_var` (ops.py:1023) asks

def PArg.is_alu(p: PArg) -> Bool:
  match p:
    case PArg{is_pv, has_val, is_alu, has_vm, slot, nm, dev}: is_alu

def PArg.has_vm(p: PArg) -> Bool:
  match p:
    case PArg{is_pv, has_val, is_alu, has_vm, slot, nm, dev}: has_vm

def PArg.slot(p: PArg) -> U32:
  match p:
    case PArg{is_pv, has_val, is_alu, has_vm, slot, nm, dev}: slot

def PArg.nm(p: PArg) -> Maybe<&2, String>:
  match p:
    case PArg{is_pv, has_val, is_alu, has_vm, slot, nm, dev}: nm

def PArg.dev(p: PArg) -> Maybe<&2, S.Dev>:
  match p:
    case PArg{is_pv, has_val, is_alu, has_vm, slot, nm, dev}: dev

# -- realize.py:15's filter. The FOURTH conjunct of `is_variable`, `_shape == ()`
def PArg.has_val(p: PArg) -> Bool:
  match p:
    case PArg{is_pv, has_val, is_alu, has_vm, slot, nm, dev}: has_val

def PArg.is_pv(p: PArg) -> Bool:
  match p:
    case PArg{is_pv, has_val, is_alu, has_vm, slot, nm, dev}: is_pv

def rz_bound_var.go(ar: O.Arena, self: U32, +p: PArg) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsPARAM{}), Bool.and(PArg.is_pv(p), PArg.has_val(p)))

def rz_bound_var(+ar: O.Arena, +self: U32) -> Bool:
  rz_bound_var.go(ar, self, PArg.of(O.Node.arg(O.Arena.node(ar, self))))

# `s.is_variable` -- ops.py:1009: `self.op is Ops.PARAM and self.arg.vmin_vmax is not
def rz_is_var.go(ar: O.Arena, self: U32, +p: PArg) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsPARAM{}),
           Bool.and(PArg.is_pv(p), Bool.and(PArg.has_vm(p), PArg.is_alu(p))))

def rz_is_var(+ar: O.Arena, +self: U32) -> Bool:
  rz_is_var.go(ar, self, PArg.of(O.Node.arg(O.Arena.node(ar, self))))

# `tuple(s for s in call.src[1:] if not s.is_variable)` -- realize.py:16 AT THE PIN
def rz_keep.arg(bound: Bool, +s: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  bl_t(bound, acc, List.append(&2, U32, acc, [s]))

def rz_arg_uops.go(+ar: O.Arena, todo: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match todo:
    case Nil{}: acc
    case +s <> t: rz_arg_uops.go(ar, t, rz_keep.arg(rz_is_var(ar, s), s, acc))

def get_call_arg_uops(+ar: O.Arena, call: U32) -> List<&2, U32>:
  rz_arg_uops.go(ar, O.Arena.src_from(ar, call, 1), Nil{})

def rz_body(ar: O.Arena, call: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, call)), U32.to_nat(0)), 0)

# `tuple(range(1, len(get_call_arg_uops(call))))` -- realize.py:26. It is the length
def rz_nargs(args: List<&2, U32>) -> U32:
  U32.from_nat(List.length(&2, U32, args))

def rz_to(+n: Nat, +lo: U32) -> List<&2, U32>:
  match n:
    case 0n: Nil{}
    case 1n+p: lo <> rz_to(p, (U32.add(lo, 1) : U32))

def rz_to_from(n: U32, lo: U32) -> List<&2, U32>:
  rz_to(U32.to_nat(n), lo)

# `x.expr` -- ops.py:1026, `unwrap(self.arg.name)`, read only off a PARAM or a
def rz_expr_s.some(m: Maybe<&2, String>) -> String:
  match m:
    case Some{s}: s
    case _: ""

def rz_expr_s(m: Maybe<&2, String>) -> String:
  rz_expr_s.some(m)

def rz_expr(ar: O.Arena, self: U32) -> String:
  rz_expr_s(PArg.nm(PArg.of(O.Node.arg(O.Arena.node(ar, self)))))

# for s in call.src[1:] if s.is_bound_var}`, realize.py:18. The VALUE is kept as
type Bnd is Data:
  Bnd{nm: String, cv: O.Const}

def Bnd.nm(b: Bnd) -> String:
  match b:
    case Bnd{nm, cv}: nm

def Bnd.cv(b: Bnd) -> O.Const:
  match b:
    case Bnd{nm, cv}: cv

def pa_bound.mk(nm: Maybe<&2, String>, val: Maybe<&2, O.Const>, +ar: O.Arena) -> Maybe<&2, Bnd>:
  match nm val:
    case Some{n} Some{v}: Some{Bnd{n, v}}
    case _ _ : None{}

# entry, which is realize.py:18's `s.is_bound_var` filter answering False.
def pa_bound.of(a: O.Arg, +ar: O.Arena) -> Maybe<&2, Bnd>:
  match a:
    case O.AParam{+pa}: pa_bound.mk(O.ParamArg.name(pa), O.ParamArg.val(pa), ar)
    case _: None{}

# `call.src[1:]` -- realize.py:18. A `Maybe` is read ONCE, so the "is there an
def rz_bound.put(m: Maybe<&2, Bnd>, acc: List<&2, Bnd>) -> List<&2, Bnd>:
  match m:
    case Some{b}: b <> acc
    case _: acc

def rz_bound.go(m: Maybe<&2, Bnd>, acc: List<&2, Bnd>) -> List<&2, Bnd>:
  rz_bound.put(m, acc)

def rz_bound.walk(+ar: O.Arena, todo: List<&2, U32>, acc: List<&2, Bnd>) -> List<&2, Bnd>:
  match todo:
    case Nil{}: acc
    case +s <> t: rz_bound.walk(ar, t, rz_bound.go(pa_bound.of(O.Node.arg(O.Arena.node(ar, s)), ar), acc))

type RList is Data:
  RList{ar: O.Arena, xs: List<&2, U32>}

def RList.ar(r: RList) -> O.Arena:
  match r:
    case RList{ar, xs}: ar

def RList.xs(r: RList) -> List<&2, U32>:
  match r:
    case RList{ar, xs}: xs

def RList.len(r: RList) -> U32:
  U32.from_nat(List.length(&2, U32, RList.xs(r)))

def RList.at(r: RList, n: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, RList.xs(r), U32.to_nat(n)), 99)

def RList.is_op(+r: RList, n: U32, want: O.Op) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(RList.ar(r), RList.at(r, n))), want)

def RList.is_at(+r: RList, n: U32, dflt: U32) -> Bool:
  U32.is_eq(RList.at(r, n), dflt)

def rz_replace(+ar: O.Arena, +self: U32, src: List<&2, U32>) -> O.Found:
  O.UOp.new(ar, O.Node.op(O.Arena.node(ar, self)), src, O.Node.arg(O.Arena.node(ar, self)), O.Node.tag(O.Arena.node(ar, self)))

def rz_replace_arg(+ar: O.Arena, +self: U32, arg: O.Arg) -> O.Found:
  O.UOp.new(ar, O.Node.op(O.Arena.node(ar, self)), O.Node.src(O.Arena.node(ar, self)), arg, O.Node.tag(O.Arena.node(ar, self)))

# `bound.get(p.expr, ...)` -- realize.py:18 AT THE PIN. Python's `dict.get` returns the
def rz_find.got(hit: Bool, b: Bnd, acc: Maybe<&2, Bnd>) -> Maybe<&2, Bnd>:
  match hit:
    case True{}: Some{b}
    case False{}: acc

def rz_find.walk(+nm: String, t: List<&2, Bnd>, acc: Maybe<&2, Bnd>) -> Maybe<&2, Bnd>:
  match t:
    case Nil{}: acc
    case +b <> u: rz_find.walk(nm, u, rz_find.got(String.eq(Bnd.nm(b), nm), b, acc))

# `UOp.const(s.arg.val)` -- realize.py:18, minted at the one moment the map is
def rz_find.mint(b: Bnd, +ar: O.Arena) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{Bnd.cv(b)}, O.TNone{})

def rz_find.found(+ar: O.Arena, dflt: U32, m: Maybe<&2, Bnd>) -> O.Found:
  match m:
    case Some{b}: rz_find.mint(b, ar)
    case _: O.Found{ar, dflt}

def rz_find(bnds: List<&2, Bnd>, +ar: O.Arena, nm: String, dflt: U32) -> O.Found:
  rz_find.found(ar, dflt, rz_find.walk(nm, bnds, None{}))

# `self.arg.params` -- THE PIN'S `ProgramInfo.params`, WHICH IS `ops.py:1346`'s THIRD
def rz_pvars.go(a: O.Arg) -> List<&2, U32>:
  match a:
    case O.AProgram{pi}: O.ProgramInfo.params(pi)
    case _: Nil{}

def rz_pvars(ar: O.Arena, prg: U32) -> List<&2, U32>:
  rz_pvars.go(O.Node.arg(O.Arena.node(ar, prg)))

# realize.py:18 is the SAME UNCONDITIONAL `call.src[1:]` as :15, so it is the same slice
def rz_bound_map(+ar: O.Arena, call: U32) -> List<&2, Bnd>:
  rz_bound.walk(ar, O.Arena.src_from(ar, call, 1), Nil{})

# `realize.py:16` AT `186fbba2a` WAS `get_call_var_uops`:
def kp_lin_srcs.go(one: Bool, +ar: O.Arena, prg: U32) -> List<&2, U32>:
  match one:
    case True{}: Nil{}
    case False{}: O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, prg)), U32.to_nat(1)), 0)))

def kp_lin_srcs(+ar: O.Arena, +prg: U32) -> List<&2, U32>:
  kp_lin_srcs.go(U32.is_le(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, prg)))), 1), ar, prg)

# `u.op is Ops.PARAM`
def kp_is_param(ar: O.Arena, x: U32) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(ar, x)), O.OpsPARAM{})

def kp_keep_param(ar: O.Arena, +x: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  bl_t(kp_is_param(ar, x), List.append(&2, U32, acc, [x]), acc)

def kp_lin_params.go(+ar: O.Arena, todo: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match todo:
    case Nil{}: acc
    case +x <> t: kp_lin_params.go(ar, t, kp_keep_param(ar, x, acc))

def kp_lin_params(+ar: O.Arena, +prg: U32) -> List<&2, U32>:
  kp_lin_params.go(ar, kp_lin_srcs(ar, prg), Nil{})

# `p.arg.slot` -- the PIN's sort key and its lookup key.
def kp_slot(ar: O.Arena, x: U32) -> U32:
  PArg.slot(PArg.of(O.Node.arg(O.Arena.node(ar, x))))

# `{u.arg.slot for u in params}` -- the slots the linear's params already cover.
def kp_covers(+ar: O.Arena, todo: List<&2, U32>, +s: U32) -> Bool:
  match todo:
    case Nil{}: False{}
    case +h <> t: Bool.or(U32.is_eq(kp_slot(ar, h), s), kp_covers(ar, t, s))

def kp_keep_info(keep: Bool, +acc: List<&2, U32>, x: U32) -> List<&2, U32>:
  bl_t(keep, List.append(&2, U32, acc, [x]), acc)

def kp_uncovered.go(+ar: O.Arena, +lin: List<&2, U32>, todo: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match todo:
    case Nil{}: acc
    case +x <> t:
      s = kp_slot(ar, x)
      kp_uncovered.go(ar, lin, t, kp_keep_info(Bool.not(kp_covers(ar, lin, s)), acc, x))

def kp_uncovered(+ar: O.Arena, +lin: List<&2, U32>, info: List<&2, U32>) -> List<&2, U32>:
  kp_uncovered.go(ar, lin, info, Nil{})

def kp_merge.go(lin: List<&2, U32>, todo: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match todo:
    case Nil{}: acc
    case +x <> t: kp_merge.go(lin, t, List.append(&2, U32, acc, [x]))

def kp_merge(+lin: List<&2, U32>, unc: List<&2, U32>) -> List<&2, U32>:
  kp_merge.go(lin, unc, lin)

# LOAD-bearing for the one case WHERE two params share a slot (`ops.py:1307`: "the
def kp_le(ar: O.Arena, todo: List<&2, U32>, sx: U32) -> Bool:
  match todo:
    case Nil{}: False{}
    case +h <> _: U32.is_le(kp_slot(ar, h), sx)

def kp_insert(todo: List<&2, U32>, +acc: List<&2, U32>, le: Bool, +ar: O.Arena, +sx: U32, +x: U32) -> List<&2, U32>:
  match todo:
    case Nil{}: List.append(&2, U32, acc, [x])
    case +h <> +t:
      match le:
        case True{}: kp_insert(t, List.append(&2, U32, acc, [h]), kp_le(ar, t, sx), ar, sx, x)
        case False{}: List.append(&2, U32, List.append(&2, U32, acc, [x]), h <> t)

def kp_sort.go(todo: List<&2, U32>, +acc: List<&2, U32>, +ar: O.Arena) -> List<&2, U32>:
  match todo:
    case Nil{}: acc
    case +x <> t: kp_sort.go(t, kp_insert(acc, Nil{}, kp_le(ar, acc, kp_slot(ar, x)), ar, kp_slot(ar, x), x), ar)

# `prg.kernel_params` -- ops.py:1305-1310 AT THE PIN.
def kernel_params(+ar: O.Arena, +prg: U32) -> List<&2, U32>:
  +lin = kp_lin_params(ar, prg)
  kp_sort.go(kp_merge(lin, kp_uncovered(ar, lin, rz_pvars(ar, prg))), Nil{}, ar)

def ka_slotless.pa(+ar: O.Arena, +self: U32, +pa: O.ParamArg) -> O.Found:
  match pa:
    case O.ParamArg{slot, dtype, vmin_vmax, name, addrspace, device, volatile, image, buffer, bind_on_realize, val, spec}:
      O.UOp.new(ar, O.Node.op(O.Arena.node(ar, self)), O.Node.src(O.Arena.node(ar, self)),
                O.AParam{O.ParamArg{O.ParamArg.no_slot(), dtype, vmin_vmax, name, addrspace, device, volatile, image, buffer, bind_on_realize, val, spec}},
                O.Node.tag(O.Arena.node(ar, self)))

def ka_slotless.go(+ar: O.Arena, +self: U32, a: O.Arg) -> O.Found:
  match a:
    case O.AParam{+pa}: ka_slotless.pa(ar, self, pa)
    case _: O.Found{ar, self}

def ka_slotless(+ar: O.Arena, +self: U32) -> O.Found:
  ka_slotless.go(ar, self, O.Node.arg(O.Arena.node(ar, self)))

def ka_dtype.go(a: O.Arg) -> S.Dt:
  match a:
    case O.AParam{pa}: O.ParamArg.dtype(pa)
    case _: S.void()

def ka_dtype(+ar: O.Arena, +p: U32) -> S.Dt:
  ka_dtype.go(O.Node.arg(O.Arena.node(ar, p)))

# `p.addrspace is AddrSpace.ALU`
def ka_is_alu(+ar: O.Arena, +p: U32) -> Bool:
  PArg.is_alu(PArg.of(O.Node.arg(O.Arena.node(ar, p))))

# `call.scalar_arg(p)` (ops.py:1305): the call's own argument at the param's slot; a
def ka_alu.val.of(a: O.Arg) -> Maybe<&2, O.Const>:
  match a:
    case O.AParam{+pa}:
      Bool.pick(Maybe<&2, O.Const>, PArg.is_alu(PArg.of.p(pa)), O.ParamArg.val(pa), None{})
    case _: None{}

def ka_alu.val(+ar: O.Arena, +s: U32) -> Maybe<&2, O.Const>:
  ka_alu.val.of(O.Node.arg(O.Arena.node(ar, s)))

def ka_alu.mk(m: Maybe<&2, O.Const>, +ar: O.Arena, +s: U32, +p: U32) -> O.Found:
  match m:
    case Some{+v}: O.UOp.new(ar, O.OpsCAST{}, [O.Found.i(O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{v}, O.TNone{}))], O.ADt{ka_dtype(ar, p)}, O.TNone{})
    case None{}: O.Found{ar, s}

def ka_alu(+ar: O.Arena, +call: U32, +p: U32) -> O.Found:
  +s = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, call)), U32.to_nat(U32.add(1, kp_slot(ar, p)))), 0)
  ka_alu.mk(ka_alu.val(ar, s), ar, s, p)

def ka_buf(+ar: O.Arena, +call: U32, +p: U32, +dev: S.Dev) -> O.Found:
  +s = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, call)), U32.to_nat(U32.add(1, kp_slot(ar, p)))), 0)
  O.UOp.getaddr(O.Arena.budget(ar), ar, s, dev)

def ka_step.go(is_alu: Bool, +ar: O.Arena, +call: U32, +dev: S.Dev, +p: U32) -> O.Found:
  match is_alu:
    case True{}: ka_alu(ar, call, p)
    case False{}: ka_buf(ar, call, p, dev)

def ka_step(+ar: O.Arena, +call: U32, +dev: S.Dev, +p: U32) -> O.Found:
  ka_step.go(ka_is_alu(ar, p), ar, call, dev, p)

def ka_put(+r: RList, +f: O.Found) -> RList:
  RList{O.Found.ar(f), List.append(&2, U32, RList.xs(r), [O.Found.i(f)])}

def ka_step2(+r: RList, +call: U32, +dev: S.Dev, +p: U32) -> RList:
  ka_put(r, ka_step(RList.ar(r), call, dev, p))

def ka_go(todo: List<&2, U32>, +r: RList, +call: U32, +dev: S.Dev) -> RList:
  match todo:
    case Nil{}: r
    case +p <> t: ka_go(t, ka_step2(r, call, dev, p), call, dev)

def get_call_kernel_args(+ar: O.Arena, +call: U32, +prg: U32, +dev: S.Dev) -> RList:
  ka_go(kernel_params(ar, prg), RList{ar, Nil{}}, call, dev)

# `(outs, ins)` -- realize.py:31-27. A pair is a `Type` and every reader would
type OutsIns is Data:
  OutsIns{outs: List<&2, U32>, ins: List<&2, U32>}

def OutsIns.outs(o: OutsIns) -> List<&2, U32>:
  match o:
    case OutsIns{outs, ins}: outs

def OutsIns.ins(o: OutsIns) -> List<&2, U32>:
  match o:
    case OutsIns{outs, ins}: ins

def OutsIns.n_out(o: OutsIns) -> U32:
  U32.from_nat(List.length(&2, U32, OutsIns.outs(o)))

def OutsIns.n_in(o: OutsIns) -> U32:
  U32.from_nat(List.length(&2, U32, OutsIns.ins(o)))

def OutsIns.at_out(o: OutsIns, n: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, OutsIns.outs(o), U32.to_nat(n)), 99)

def OutsIns.at_in(o: OutsIns, n: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, OutsIns.ins(o), U32.to_nat(n)), 99)

def oi_nil() -> OutsIns:
  OutsIns{Nil{}, Nil{}}

# `ast.arg == "encdec"` -- realize.py:26 in `get_call_outs_ins` and realize.py:60 in
def arg_is_encdec(a: O.Arg) -> Bool:
  match a:
    case O.ANative{+ni}: String.eq(O.NativeInfo.code(ni), "encdec")
    case _: False{}

# `ast.arg.outs, ast.arg.ins` -- realize.py:24, off a PROGRAM's `AProgram`.
def oi_prog(a: O.Arg, n: U32) -> OutsIns:
  match a:
    case O.AProgram{+pi}: OutsIns{O.ProgramInfo.outs(pi), O.ProgramInfo.ins(pi)}
    case _: oi_nil()

def oi_cf.is_e(is_e: Bool, n: U32) -> OutsIns:
  match is_e:
    case True{}: OutsIns{[0], rz_to_from((U32.sub(n, 1) : U32), 1)}
    case False{}: oi_nil()

def oi_cf(a: O.Arg, +n: U32) -> OutsIns:
  oi_cf.is_e(arg_is_encdec(a), n)

# `(0,), (1,)` -- realize.py:25.
def oi_store() -> OutsIns:
  OutsIns{[0], [1]}

# `call.arg.hcq is not None` -- realize.py:22. `CallInfo.hcq` IS modelled now, so this
def ci_has_hcq.go(m: Maybe<&2, O.HCQInfo>) -> Bool:
  match m:
    case None{}: False{}
    case Some{_}: True{}

def ci_has_hcq(a: O.Arg) -> Bool:
  match a:
    case O.ACall{ci}: ci_has_hcq.go(O.CallInfo.hcq(ci))
    case _: False{}

# realize.py:22-27 in Python's order.
def oi_body(op: O.Op, a: O.Arg, n: U32) -> OutsIns:
  match op:
    case O.OpsPROGRAM{}: oi_prog(a, n)
    case O.OpsSTORE{}: oi_store()
    case O.OpsNATIVE{}: oi_cf(a, n)
    case _: oi_nil()

def get_call_outs_ins(+ar: O.Arena, +call: U32) -> OutsIns:
  +a = O.Node.arg(O.Arena.node(ar, call))
  Bool.pick(OutsIns, ci_has_hcq(a),
    oi_body(O.Node.op(O.Arena.node(ar, rz_body(ar, call))), O.Node.arg(O.Arena.node(ar, rz_body(ar, call))),
            rz_nargs(get_call_arg_uops(ar, call))), oi_nil())

# realize.py:32 -- `[b.src[0].storage_base if (b := arg_uops[k].storage_base).op is
def rz_at(+args: List<&2, U32>, k: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, args, U32.to_nat(k)), 0)

def rz_wbuf.put(is_buf: Bool, +b: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  bl_t(is_buf, List.append(&2, U32, acc, [b]), acc)

# realize.py:32's `if k not in ins` and realize.py:33's `if b.op is Ops.BUFFER`,
def rz_wbuf.take(skip: Bool, +ar: O.Arena, +b: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match skip:
    case True{}: acc
    case False{}: rz_wbuf.put(O.eq_op(O.Node.op(O.Arena.node(ar, b)), O.OpsBUFFER{}), b, acc)

def rz_wbuf.step(skip: Bool, +ar: O.Arena, +args: List<&2, U32>, k: U32, acc: List<&2, U32>) -> List<&2, U32>:
  rz_wbuf.take(skip, ar, rz_at(args, k), acc)

# realize.py:33 -- `dedup([b for b in bufs if b.op is Ops.BUFFER])`, so the
def rz_wbuf.walk(+ar: O.Arena, +args: List<&2, U32>, +ins: List<&2, U32>, todo: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match todo:
    case Nil{}: H.dedup_u32(acc)
    case +k <> t: rz_wbuf.walk(ar, args, ins, t, rz_wbuf.step(List.contains(U32, U32.is_eq, ins, k), ar, args, k, acc))

def rz_oi_ins(+ar: O.Arena, +call: U32) -> List<&2, U32>:
  OutsIns.ins(get_call_outs_ins(ar, call))

def rz_oi_outs(+ar: O.Arena, +call: U32) -> List<&2, U32>:
  OutsIns.outs(get_call_outs_ins(ar, call))

def get_call_written_bufs(+ar: O.Arena, +call: U32) -> List<&2, U32>:
  rz_wbuf.walk(ar, get_call_arg_uops(ar, call), rz_oi_ins(ar, call), rz_oi_outs(ar, call), Nil{})

# realize.py:24 -- `if ast.op is Ops.NATIVE and ast.arg.code == "validate": return []`,
def arg_is_validate(a: O.Arg) -> Bool:
  match a:
    case O.ANative{+ni}: String.eq(O.NativeInfo.code(ni), "validate")
    case _: False{}

def dev_tags(d: S.Dev) -> List<&2, U32>:
  match d:
    case S.D1{tag}: [tag]
    case S.Dn{tags}: tags

def gk_dev(m: Maybe<&2, S.Dev>) -> List<&2, U32>:
  match m:
    case Some{d}: dev_tags(d)
    case _: Nil{}

# `[(d, call, None) for d in to_tuple(call.src[1].device)]` -- realize.py:41, the
def gk_dev.of(src1: U32, +ar: O.Arena) -> List<&2, U32>:
  gk_dev(PArg.dev(PArg.of(O.Node.arg(O.Arena.node(ar, src1)))))

def gk_body.cf(is_v: Bool, src1: U32, +ar: O.Arena) -> List<&2, U32>:
  match is_v:
    case True{}: Nil{}
    case False{}: gk_dev.of(src1, ar)

def gk_body(op: O.Op, a: O.Arg, src1: U32, +ar: O.Arena) -> List<&2, U32>:
  match op:
    case O.OpsNATIVE{}: gk_body.cf(arg_is_validate(a), src1, ar)
    case _: gk_dev.of(src1, ar)

def get_call_kernels(+ar: O.Arena, +call: U32) -> List<&2, U32>:
  gk_body(O.Node.op(O.Arena.node(ar, rz_body(ar, call))), O.Node.arg(O.Arena.node(ar, rz_body(ar, call))), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, call)), U32.to_nat(1)), 0), ar)

# realize.py:48 -- `if ast.op is Ops.PROGRAM: return ast.src[0].arg.name`. `KernelInfo.name`
def gn_kernel.go(a: O.Arg) -> Maybe<&2, String>:
  match a:
    case O.AKernel{ki}: Some{O.KernelInfo.name(ki)}
    case _: None{}

def gn_kernel(+ar: O.Arena, +prog: U32) -> Maybe<&2, String>:
  gn_kernel.go(O.Node.arg(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, prog)), U32.to_nat(0)), 0))))

# `estimate_uop` (realize.py:55) RETURNS `tinygrad.renderer.Estimates`, and
def rz_est_is_copy(op: O.Op, a: O.Arg) -> Bool:
  match op:
    case O.OpsSTORE{}: True{}
    case _: arg_is_encdec(a)

def rz_est_of(+ar: O.Arena, +call: U32) -> Bool:
  rz_est_is_copy(O.Node.op(O.Arena.node(ar, rz_body(ar, call))), O.Node.arg(O.Arena.node(ar, rz_body(ar, call))))

# `prod(call.src[1].shape) * call.src[1].dtype.itemsize` -- realize.py:60. A
def rz_prod.mul(p: Maybe<&2, U32>, k: U32) -> Maybe<&2, U32>:
  match p:
    case Some{v}: Some{(U32.mul(v, k) : U32)}
    case _: None{}

def rz_prod.dim(h: O.Sint, p: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match h:
    case O.SI{i}: rz_prod.mul(p, H.lo32(i))
    case _: None{}

def rz_prod.fold(+ss: List<&2, O.Sint>, p: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match ss:
    case Nil{}: p
    case h <> t: rz_prod.fold(t, rz_prod.dim(h, p))

def rz_prod_of(m: Maybe<&2, List<&2, O.Sint>>) -> Maybe<&2, U32>:
  match m:
    case Some{ss}: rz_prod.fold(ss, Some{1})
    case _: None{}

def rz_isdt.go(m: Maybe<&2, S.Dt>) -> U32:
  match m:
    case _: 0

def rz_isdt(m: Maybe<&2, S.Dt>) -> U32:
  match m:
    case Some{d}: S.Dt.itemsize(d)
    case _: rz_isdt.go(m)

def rz_nbytes.mul(p: Maybe<&2, U32>, isz: U32) -> Maybe<&1, U32>:
  match p:
    case _: None{}

def rz_nbytes.bytes(p: Maybe<&2, U32>, isz: U32) -> Maybe<&1, U32>:
  match p:
    case Some{v}: Some{(U32.mul(v, isz) : U32)}
    case _: rz_nbytes.mul(p, isz)

def rz_nbytes.it(shp: Maybe<&2, List<&2, O.Sint>>, isz: U32) -> Maybe<&1, U32>:
  match shp:
    case _: rz_nbytes.bytes(rz_prod_of(shp), isz)

def rz_shape.go(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case _: None{}

def rz_shape.hit(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case _: rz_shape.go(m)

def rz_shape.some(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case _: rz_shape.hit(m)

def rz_shape.got(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Maybe<&2, List<&2, O.Sint>>:
  match m:
    case Some{s}: s
    case _: rz_shape.some(m)

def rz_shape(m: Maybe<&2, Maybe<&2, List<&2, O.Sint>>>) -> Maybe<&2, List<&2, O.Sint>>:
  rz_shape.got(m)

def rz_nbytes.shp(+fx: F.Folded, self: U32) -> Maybe<&2, List<&2, O.Sint>>:
  rz_shape(F.fold.shape(F.Folded.ar(fx), F.Folded.t(fx), self))

def rz_nbytes(+fx: F.Folded, +self: U32) -> Maybe<&1, U32>:
  rz_nbytes.it(rz_nbytes.shp(fx, self), rz_isdt(F.fold.dt(F.Folded.ar(fx), F.Folded.t(fx), self)))

def rz_nbytes_of0(m: Maybe<&1, U32>) -> U32:
  match m:
    case _: 0

def rz_nbytes_or0(m: Maybe<&1, U32>) -> U32:
  match m:
    case Some{v}: v
    case _: rz_nbytes_of0(m)

def rz_nbytes_of(+ar: O.Arena, +call: U32) -> U32:
  rz_nbytes_or0(rz_nbytes(F.folded(ar), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, call)), U32.to_nat(1)), 0)))

# realize.py:50 -- `if ast.op is Ops.CUSTOM_FUNCTION and ast.arg.name == "encdec":
def gn_sz(m: Maybe<&1, U32>) -> Maybe<&2, String>:
  match m:
    case Some{n}: Some{H.colored(H.Flags.defaults(), String.concat(["enc/dec ", H.size_to_str(n)]),
                                H.color_of("yellow"), False{})}
    case _: None{}

# `args[0]`, and an EMPTY list is CPython's `IndexError` -- a shape `None` already is.
def gn_arg0(args: List<&2, U32>) -> Maybe<&2, U32>:
  match args:
    case Nil{}: None{}
    case a <> t: Some{a}

def gn_encdec.sz(m: Maybe<&2, U32>, +ar: O.Arena, +call: U32) -> Maybe<&2, String>:
  match m:
    case Some{a}: gn_sz(rz_nbytes(F.folded(ar), a))
    case _: None{}

def gn_encdec(+ar: O.Arena, +call: U32) -> Maybe<&2, String>:
  gn_encdec.sz(gn_arg0(get_call_arg_uops(ar, call)), ar, call)

def gn_cf.is_e(is_e: Bool, +ar: O.Arena, +call: U32) -> Maybe<&2, String>:
  match is_e:
    case True{}: gn_encdec(ar, call)
    case False{}: None{}

def gn_cf(a: O.Arg, +ar: O.Arena, +call: U32) -> Maybe<&2, String>:
  gn_cf.is_e(arg_is_encdec(a), ar, call)

# realize.py:48/49/50 in Python's order, and the fallthrough is its `raise`, which here
def gn_body(op: O.Op, a: O.Arg, +ar: O.Arena, +call: U32) -> Maybe<&2, String>:
  match op:
    case O.OpsPROGRAM{}: gn_kernel(ar, rz_body(ar, call))
    case O.OpsNATIVE{}: gn_cf(a, ar, call)
    case _: None{}

def get_call_name(+ar: O.Arena, +call: U32) -> Maybe<&2, String>:
  gn_body(O.Node.op(O.Arena.node(ar, rz_body(ar, call))), O.Node.arg(O.Arena.node(ar, rz_body(ar, call))), ar, call)

# TODO(p3) realize.py:107  runtime_cache -- a module-level `dict[tuple[bytes,str],
type ExecContext is Type:
  ExecContext{var_vals: Map<&1, H.I64>, input_uops: List<&1, U32>, update_stats: Bool, jit: Bool, wait: Bool,
              timeout: Maybe<&1, U32>, cache: Bool}

def ExecContext.of() -> ExecContext:
  ExecContext{Map.new(&1, H.I64), Nil{}, True{}, False{}, False{}, None{}, True{}}

# realize.py:288 -- `ExecContext(var_vals or {}, update_stats=False, wait=True,
def ExecContext.of_time(update_stats: Bool, wait: Bool, timeout: Maybe<&1, U32>, cache: Bool) -> ExecContext:
  ExecContext{Map.new(&1, H.I64), Nil{}, update_stats, False{}, wait, timeout, cache}

# realize.py:284 -- `ExecContext(var_vals or {}, tuple(inputs), update_stats, jit,
def ExecContext.of_run(var_vals: Map<&1, H.I64>, inputs: List<&1, U32>, update_stats: Bool, jit: Bool, wait: Bool) -> ExecContext:
  ExecContext{var_vals, inputs, update_stats, jit, wait, None{}, True{}}

def ExecContext.update_stats(c: ExecContext) -> Bool:
  match c:
    case ExecContext{var_vals, input_uops, update_stats, jit, wait, timeout, cache}: update_stats

def ExecContext.jit(c: ExecContext) -> Bool:
  match c:
    case ExecContext{var_vals, input_uops, update_stats, jit, wait, timeout, cache}: jit

def ExecContext.wait(c: ExecContext) -> Bool:
  match c:
    case ExecContext{var_vals, input_uops, update_stats, jit, wait, timeout, cache}: wait

def ExecContext.cache(c: ExecContext) -> Bool:
  match c:
    case ExecContext{var_vals, input_uops, update_stats, jit, wait, timeout, cache}: cache

def ExecContext.timeout(c: ExecContext) -> Maybe<&1, U32>:
  match c:
    case ExecContext{var_vals, input_uops, update_stats, jit, wait, timeout, cache}: timeout

def ExecContext.input_uops(c: ExecContext) -> List<&1, U32>:
  match c:
    case ExecContext{var_vals, input_uops, update_stats, jit, wait, timeout, cache}: input_uops

def ExecContext.n_input(c: ExecContext) -> U32:
  U32.from_nat(List.length(&1, U32, ExecContext.input_uops(c)))

def ExecContext.has_timeout.m(m: Maybe<&1, U32>) -> Bool:
  match m:
    case Some{_}: True{}
    case _: False{}

def ExecContext.has_timeout(c: ExecContext) -> Bool:
  ExecContext.has_timeout.m(ExecContext.timeout(c))

def ExecContext.timeout_or0.m(m: Maybe<&1, U32>) -> U32:
  match m:
    case Some{v}: v
    case _: 0

def ExecContext.timeout_or0(c: ExecContext) -> U32:
  ExecContext.timeout_or0.m(ExecContext.timeout(c))

# `_resolve` -- realize.py:128-131, as ONE self-recursive def with a NESTED `match`.
def rz_res.v(+f: O.Found, +b: U32, +ar: O.Arena) -> O.Found:
  rz_replace(O.Found.ar(f), b, O.Found.i(f) <> O.Arena.src_from(ar, b, 1))

def rz_arm(op: O.Op) -> U32:
  match op:
    case O.OpsMSELECT{}: 0
    case O.OpsSHRINK{}: 0
    case O.OpsBITCAST{}: 0
    case O.OpsMSTACK{}: 1
    case O.OpsPARAM{}: 2
    case _: 3

# `[_resolve(b, inputs) for b in get_call_arg_uops(call)]` -- realize.py:132. It
def rz_res.at(+inputs: List<&2, U32>, k: U32, dflt: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, inputs, U32.to_nat(k)), dflt)

def rz_res.slot(ar: O.Arena, b: U32) -> U32:
  PArg.slot(PArg.of(O.Node.arg(O.Arena.node(ar, b))))

def rz_res(fuel: Nat, arm: U32, +ar: O.Arena, +inputs: List<&2, U32>, +b: U32) -> O.Found:
  match fuel:
    case 0n: O.Found{ar, b}
    case 1n+p:
      match arm:
        case 0: rz_res.v(rz_res(p, rz_arm(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, b)), U32.to_nat(0)), 0)))), ar, inputs, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, b)), U32.to_nat(0)), 0)), b, ar)
        case 1: O.Found{ar, b}
        case 2: O.Found{ar, rz_res.at(inputs, rz_res.slot(ar, b), b)}
        case _: O.Found{ar, b}

def rz_rp.put(+r: RList, +inputs: List<&2, U32>, +h: U32, +f: O.Found) -> RList:
  RList{O.Found.ar(f), List.append(&2, U32, RList.xs(r), [O.Found.i(f)])}

def rz_rp.step(fuel: Nat, +r: RList, +inputs: List<&2, U32>, +h: U32) -> RList:
  rz_rp.put(r, inputs, h, rz_res(fuel, rz_arm(O.Node.op(O.Arena.node(RList.ar(r), h))), RList.ar(r), inputs, h))

def rz_rp(+fuel: Nat, +r: RList, +inputs: List<&2, U32>, todo: List<&2, U32>) -> RList:
  match fuel:
    case 0n: r
    case 1n+p:
      match todo:
        case Nil{}: r
        case +h <> t: rz_rp(p, rz_rp.step(fuel, r, inputs, h), inputs, t)

def resolve_params(fuel: Nat, +ar: O.Arena, +call: U32, +inputs: List<&2, U32>) -> RList:
  rz_rp(fuel, RList{ar, Nil{}}, inputs, get_call_arg_uops(ar, call))

def rz_res_fuel(ar: O.Arena) -> Nat:
  O.Arena.budget(ar)

# `pm_flatten_linear` carries `custom_early_reject={Ops.LINEAR}` (realize.py:204)
def rz_tab_ops.go(es: List<&2, O.PMEntry>) -> List<&2, O.Op>:
  match es:
    case e <> _: O.PMEntry.ops(e)
    case _: Nil{}

def rz_tab_ops(ts: O.PMEntrys) -> List<&2, O.Op>:
  rz_tab_ops.go(O.PMEntrys.es(ts))

def rz_tab_rej.go(es: List<&2, O.PMEntry>) -> List<&2, O.Op>:
  match es:
    case e <> _: O.PMEntry.rej(e)
    case _: Nil{}

def rz_tab_rej(ts: O.PMEntrys) -> List<&2, O.Op>:
  rz_tab_rej.go(O.PMEntrys.es(ts))

def rz_claim(+ts: O.PMEntrys, +ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.op_in(rz_tab_ops(ts), O.Node.op(O.Arena.node(ar, self))), O.pm_early(ts, ar, self, rz_tab_rej(ts)))

def rz_fire(claim: Bool, v: O.Verdict) -> O.Verdict:
  match claim:
    case True{}: v
    case False{}: O.VSkip{}

# pm_flatten_linear -- realize.py:204-207.
def rz_lin.contrib(is_lin: Bool, +ar: O.Arena, +c: U32) -> List<&2, U32>:
  bl_t(is_lin, O.Node.src(O.Arena.node(ar, c)), [c])

def rz_lin.step(is_lin: Bool, +ar: O.Arena, +c: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, acc, rz_lin.contrib(is_lin, ar, c))

def rz_lin.go(todo: List<&2, U32>, +ar: O.Arena, acc: List<&2, U32>) -> List<&2, U32>:
  match todo:
    case Nil{}: acc
    case +c <> t: rz_lin.go(t, ar, rz_lin.step(O.eq_op(O.Node.op(O.Arena.node(ar, c)), O.OpsLINEAR{}), ar, c, acc))

# THE REWRITTEN NODE, which is what the gate's `lin_nsrc` row measures.
def rz_lin_new(+ar: O.Arena, +self: U32) -> O.Found:
  rz_replace(ar, self, rz_lin.go(O.Node.src(O.Arena.node(ar, self)), ar, Nil{}))

def fl_0(+ar: O.Arena, +self: U32) -> O.Verdict:
  O.pm_when(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsLINEAR{}), O.VTrue{})

def flatten_table() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{0, [O.OpsLINEAR{}], [O.OpsLINEAR{}]}]}

def flatten_rewrite(+ar: O.Arena, +self: U32) -> O.Verdict:
  rz_fire(rz_claim(flatten_table(), ar, self), fl_0(ar, self))

# pm_validate -- realize.py:209-214. The table is TWO entries because Python's is
def va_claim(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsCALL{}), O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsSINK{}))

def va_0(+ar: O.Arena, +self: U32) -> O.Verdict:
  O.pm_when(va_claim(ar, self), O.VTrue{})

# `va_1` really is `fl_0`: the SAME flatten body, reached through the second table.
def va_1(+ar: O.Arena, +self: U32) -> O.Verdict:
  fl_0(ar, self)

def validate_table() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{0, [O.OpsCALL{}], Nil{}}, O.PMEntry{1, [O.OpsLINEAR{}], [O.OpsLINEAR{}]}]}

# pm_beam -- realize.py:217-220, the only rule here with a fully ported body.
def bm_claim(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsCALL{}), O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsSINK{}))

def rz_kernel_beam(a: O.Arg) -> U32:
  match a:
    case O.AKernel{+ki}: O.KernelInfo.beam(ki)
    case _: 0

def rz_beam_arg.of(+ki: O.KernelInfo, ctx: U32) -> O.Arg:
  O.AKernel{O.KernelInfo{O.KernelInfo.name(ki), O.KernelInfo.applied_opts(ki),
                          O.KernelInfo.opts_to_apply(ki), O.KernelInfo.estimates(ki), ctx,
                          O.KernelInfo.optimized(ki), O.KernelInfo.kernel(ki)}}

# `call.replace(src=(that, *call.src[1:]))` -- realize.py:219.
def rz_beam_arg(ki: O.KernelInfo, ctx: U32) -> O.Arg:
  rz_beam_arg.of(ki, ctx)

def rz_beam_sink.go(sink: U32, a: O.Arg, ctx: U32, ar: O.Arena) -> O.Found:
  match a:
    case O.AKernel{+ki}: rz_replace_arg(ar, sink, rz_beam_arg(ki, ctx))
    case _: O.Found{ar, sink}

def rz_beam_sink(+ar: O.Arena, +call: U32, ctx: U32) -> O.Found:
  rz_beam_sink.go(Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, call)), U32.to_nat(0)), 0), O.Node.arg(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, call)), U32.to_nat(0)), 0))), ctx, ar)

def bm_new.call(+sink: O.Found, +call: U32, ctx: U32) -> O.Found:
  rz_replace(O.Found.ar(sink), call,
             List.append(&2, U32, [O.Found.i(rz_beam_sink(O.Found.ar(sink), call, ctx))],
                        O.Arena.src_from(O.Found.ar(sink), call, 1)))

# `ret is not uop` -- ops.py:1618 -- IS `M.hop_self`, APPLIED TO THE ANSWER, and this
def bm_hop.of(+f: O.Found) -> M.Hop:
  M.Hop{O.Found.ar(f), O.Found.i(f)}

def bm_hop.back(+h: M.Hop) -> O.Found:
  O.Found{M.hop_ar(h), M.hop_ix(h)}

def bm_hop_self(+f: O.Found, self: U32) -> O.Found:
  bm_hop.back(M.hop_self(bm_hop.of(f), self))

def bm_new(+ar: O.Arena, +call: U32, +ctx: U32) -> O.Found:
  bm_hop_self(bm_new.call(rz_beam_sink(ar, call, ctx), call, ctx), call)

# `# ctx is beam value` -- realize.py:215 -- and the CLAIM. The body additionally
def bm_zero(+ar: O.Arena, +self: U32) -> Bool:
  U32.is_eq(rz_kernel_beam(O.Node.arg(O.Arena.node(ar, rz_body(ar, self)))), 0)

def beam_0(+ar: O.Arena, +self: U32) -> O.Verdict:
  O.pm_when(Bool.and(bm_claim(ar, self), bm_zero(ar, self)), O.VTrue{})

def beam_table() -> O.PMEntrys:
  O.PMEntrys{[O.PMEntry{0, [O.OpsCALL{}], Nil{}}]}

# `_get_call_to_compile` -- realize.py:226-233. The PREDICATE is group [a] and the
def gcc_sink.go(op: O.Op, a: O.Arg) -> Bool:
  match op a:
    case O.OpsSINK{} O.AKernel{ki}: True{}
    case _ _: False{}

def gcc_sink(+ar: O.Arena, +ast: U32) -> Bool:
  gcc_sink.go(O.Node.op(O.Arena.node(ar, ast)), O.Node.arg(O.Arena.node(ar, ast)))

# `ast.src[-1].op is Ops.BINARY` -- realize.py:230. `nsrc` is 0 for a srcless node
def gcc_prog_bin.of(n: U32, +ast: U32, +ar: O.Arena) -> Bool:
  match n:
    case 0: False{}
    case _: O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, ast)), U32.to_nat((U32.sub(n, 1) : U32))), 0))), O.OpsBINARY{})

def gcc_prog_bin(+ar: O.Arena, +ast: U32) -> Bool:
  gcc_prog_bin.of(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, ast)))), ast, ar)

# THE SECOND DISJUNCT of realize.py:228-230, on the AST and not on the CALL, so
def gcc_pick.bin.go(is_bin: Bool, +ast: U32) -> Maybe<&2, U32>:
  match is_bin:
    case True{}: None{}
    case False{}: Some{ast}

def gcc_pick.bin(+ar: O.Arena, +ast: U32) -> Maybe<&2, U32>:
  gcc_pick.bin.go(gcc_prog_bin(ar, ast), ast)

def gcc_pick.prog.go(op: O.Op, +ar: O.Arena, +ast: U32) -> Maybe<&2, U32>:
  match op:
    case O.OpsPROGRAM{}: gcc_pick.bin(ar, ast)
    case _: None{}

def gcc_pick.prog(+ar: O.Arena, +ast: U32) -> Maybe<&2, U32>:
  gcc_pick.prog.go(O.Node.op(O.Arena.node(ar, ast)), ar, ast)

def gcc_pick(+ar: O.Arena, +call: U32, is_sink: Bool) -> Maybe<&2, U32>:
  match is_sink:
    case True{}: Some{rz_body(ar, call)}
    case False{}: gcc_pick.prog(ar, rz_body(ar, call))

def _get_call_to_compile(+ar: O.Arena, +call: U32) -> Maybe<&2, U32>:
  gcc_pick(ar, call, gcc_sink(ar, rz_body(ar, call)))

# realize.py:134-143. The MultiBuffer half is group [b]: a `MultiBuffer` is a

def rz_pa_name.go(pa: O.ParamArg) -> Maybe<&2, String>:
  O.ParamArg.name(pa)

def rz_pa_name(a: O.Arg) -> Maybe<&2, String>:
  match a:
    case O.AParam{pa}: rz_pa_name.go(pa)
    case _: None{}

def rz_is_dnum.got(m: Maybe<&2, String>) -> Bool:
  match m:
    case Some{s}: String.eq(s, "_device_num")
    case _: False{}

def rz_is_devnum(a: O.Arg) -> Bool:
  rz_is_dnum.got(rz_pa_name(a))

def rz_is_devrng.ax(a: O.Arg) -> Bool:
  match a:
    case O.ARange{ids, at}: O.eq_axis(at, O.AXIS_DEVICE{})
    case _: False{}

def rz_dnum_x.rng(op: O.Op, a: O.Arg) -> Bool:
  match op:
    case O.OpsRANGE{}: rz_is_devrng.ax(a)
    case _: False{}

def rz_dnum_x.num(op: O.Op, a: O.Arg) -> Bool:
  match op:
    case O.OpsPARAM{}: rz_is_devnum(a)
    case _: False{}

def rz_dnum_x.any(+op: O.Op, +a: O.Arg) -> Bool:
  Bool.or(rz_dnum_x.rng(op, a), rz_dnum_x.num(op, a))

def rz_dnum_x(+ar: O.Arena, +x: U32) -> Bool:
  rz_dnum_x.any(O.Node.op(O.Arena.node(ar, x)), O.Node.arg(O.Arena.node(ar, x)))

def rz_dnum.go(+ar: O.Arena, todo: List<&2, U32>, acc: Bool) -> Bool:
  match todo:
    case Nil{}: acc
    case +x <> t: rz_dnum.go(ar, t, Bool.or(acc, rz_dnum_x(ar, x)))

def has_dnum(+ar: O.Arena, +call: U32) -> Bool:
  rz_dnum.go(ar, O.UOp.toposort(rz_res_fuel(ar), ar, rz_body(ar, call)), False{})


def cpu_dev() -> S.Dev:
  S.D1{0}

def zero_four() -> O.PyRange:
  O.PyRange{H.i64_of_i32(0), H.i64_of_i32(4)}

def gs3(a: U32, b: U32, c: U32) -> List<&2, H.I64>:
  [H.i64_of_i32(a), H.i64_of_i32(b), H.i64_of_i32(c)]

# THE SEVENTH FIELD IS `target: Target` -- upstream's `ops.py:1349` -- AND IT IS NOT
def pi(params: List<&2, U32>, globals: List<&2, U32>, outs: List<&2, U32>, ins: List<&2, U32>) -> O.ProgramInfo:
  O.ProgramInfo{gs3(4, 1, 1), [H.i64_of_i32(1), H.i64_of_i32(1), H.i64_of_i32(1)], params, globals, outs, ins, H.Target.of()}

def call_info0() -> O.CallInfo:
  O.CallInfo.of()

def kernel_info(nm: String, beam: U32) -> O.KernelInfo:
  O.KernelInfo{nm, Nil{}, None{}, None{}, beam, False{}, True{}}

type Slot is Data:
  Slot{slot: U32, nm: Maybe<&2, String>}

def Slot.of(slot: U32, nm: String) -> Slot: Slot{slot, Some{nm}}

def Slot.nm(s: Slot) -> Maybe<&2, String>:
  match s:
    case Slot{slot, nm}: nm

def Slot.slot(s: Slot) -> U32:
  match s:
    case Slot{slot, nm}: slot

def buf_arg(+w: Slot) -> O.ParamArg:
  O.ParamArg{Slot.slot(w), S.int32(), None{}, Slot.nm(w), S.AGlobal{},
             Some{cpu_dev()}, False{}, None{}, Some{0}, False{}, None{}, None{}}

# `val=None` -- which is exactly what makes `is_bound_var` FALSE (ops.py:1025).
def var_arg(+w: Slot) -> O.ParamArg:
  O.ParamArg{Slot.slot(w), S.int32(), Some{zero_four()}, Slot.nm(w), S.Aalu{},
             None{}, False{}, None{}, Some{0}, False{}, None{}, None{}}

# realize.py:15's filter drops this node from `get_call_arg_uops`.
def bnd_arg(+w: Slot) -> O.ParamArg:
  O.ParamArg{Slot.slot(w), S.int32(), Some{zero_four()}, Slot.nm(w), S.Aalu{},
             None{}, False{}, None{}, Some{0}, False{}, Some{O.CInt{H.i64_of_i32(4)}}, None{}}

type Land is Data:
  Land{ar: O.Arena, fx: F.Folded, k: U32, g0: U32, g1: U32, callP: U32, callS: U32, callV: U32,
       callE: U32, callK0: U32, lin: U32, lin2: U32, progV: U32, progM: U32, nbnd: U32,
       varM: U32, g2: U32, callBuf: U32, callD: U32, callN: U32, callC: U32, bc: U32, callH: U32, callM: U32, callK2: U32}

def Land.ar(l: Land) -> O.Arena:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: ar

def Land.fx(l: Land) -> F.Folded:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: fx

def Land.k(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: k

def Land.g0(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: g0

def Land.g1(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: g1

def Land.callP(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: callP

def Land.callS(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: callS

def Land.callV(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: callV

def Land.callE(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: callE

def Land.callK0(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: callK0

def Land.lin(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: lin

def Land.lin2(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: lin2

def Land.progV(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: progV

def Land.progM(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: progM

def Land.nbnd(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: nbnd

def Land.varM(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: varM

def Land.g2(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: g2

def Land.callBuf(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: callBuf

def Land.callD(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: callD

def Land.callN(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: callN

def Land.callC(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: callC

def Land.bc(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: bc

def Land.callK2(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: callK2

def Land.callM(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: callM

def Land.callH(l: Land) -> U32:
  match l:
    case Land{ar, fx, k, g0, g1, callP, callS, callV, callE, callK0, lin, lin2, progV, progM, nbnd,
              varM, g2, callBuf, callD, callN, callC, bc, callH, callM, callK2}: callH

def main_arena() -> Land:
  +a0 = O.Arena.empty()
  +n1 = O.UOp.new(a0, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(3)}}, O.TNone{})
  +n2 = O.UOp.new.param(O.Found.ar(n1), O.OpsPARAM{}, Some{16}, O.AParam{buf_arg(Slot.of(0, "g0"))}, O.TNone{})
  +n3 = O.UOp.new.param(O.Found.ar(n2), O.OpsPARAM{}, Some{16}, O.AParam{buf_arg(Slot.of(1, "g1"))}, O.TNone{})
  +n4 = O.UOp.new(O.Found.ar(n3), O.OpsPARAM{}, Nil{}, O.AParam{var_arg(Slot.of(2, "n"))}, O.TNone{})
  +n5 = O.UOp.new(O.Found.ar(n4), O.OpsPARAM{}, Nil{}, O.AParam{bnd_arg(Slot.of(2, "n"))}, O.TNone{})
  +n6 = O.UOp.new(O.Found.ar(n5), O.OpsPARAM{}, Nil{}, O.AParam{var_arg(Slot.of(3, "m"))}, O.TNone{})
  +n7 = O.UOp.new(O.Found.ar(n6), O.OpsSINK{}, Nil{}, O.AKernel{kernel_info("k1", 0)}, O.TNone{})
  +n8 = O.UOp.new(O.Found.ar(n7), O.OpsSINK{}, Nil{}, O.AKernel{kernel_info("k2", 2)}, O.TNone{})
  +n9 = O.UOp.new.param(O.Found.ar(n8), O.OpsBUFFER{}, Some{16}, O.AParam{buf_arg(Slot.of(0, "g0"))}, O.TNone{})
  +n10 = O.UOp.new.param(O.Found.ar(n9), O.OpsBUFFER{}, Some{16}, O.AParam{buf_arg(Slot.of(1, "g1"))}, O.TNone{})
  +n11 = O.UOp.new(O.Found.ar(n10), O.OpsPROGRAM{}, [O.Found.i(n7)], O.AProgram{pi(Nil{}, [0, 1], [0], [1])}, O.TNone{})
  +n12 = O.UOp.new(O.Found.ar(n11), O.OpsPROGRAM{}, [O.Found.i(n7)], O.AProgram{pi([O.Found.i(n4)], [0, 1], [0], [1])}, O.TNone{})
  +n13 = O.UOp.new(O.Found.ar(n12), O.OpsPROGRAM{}, [O.Found.i(n7)], O.AProgram{pi([O.Found.i(n6)], [0, 1], [0], [1])}, O.TNone{})
  +n14 = O.UOp.new(O.Found.ar(n13), O.OpsSTORE{}, [O.Found.i(n2), O.Found.i(n3)], O.AProgram{pi(Nil{}, [0], [0], [1])}, O.TNone{})
  +n15 = O.UOp.new(O.Found.ar(n14), O.OpsNATIVE{}, [O.Found.i(n7)], O.ANative{O.NativeInfo{"validate", False{}}}, O.TNone{})
  +n16 = O.UOp.new(O.Found.ar(n15), O.OpsNATIVE{}, [O.Found.i(n7)], O.ANative{O.NativeInfo{"encdec", False{}}}, O.TNone{})
  +n17 = O.UOp.new(O.Found.ar(n16), O.OpsCALL{}, [O.Found.i(n11), O.Found.i(n2), O.Found.i(n3)], O.ACall{call_info0()}, O.TNone{})
  +n18 = O.UOp.new(O.Found.ar(n17), O.OpsCALL{}, [O.Found.i(n14), O.Found.i(n2), O.Found.i(n3)], O.ACall{call_info0()}, O.TNone{})
  +n19 = O.UOp.new(O.Found.ar(n18), O.OpsCALL{}, [O.Found.i(n12), O.Found.i(n2), O.Found.i(n5)], O.ACall{call_info0()}, O.TNone{})
  +n20 = O.UOp.new(O.Found.ar(n19), O.OpsCALL{}, [O.Found.i(n13), O.Found.i(n2), O.Found.i(n6)], O.ACall{call_info0()}, O.TNone{})
  +n21 = O.UOp.new(O.Found.ar(n20), O.OpsCALL{}, [O.Found.i(n15), O.Found.i(n2), O.Found.i(n3)], O.ACall{call_info0()}, O.TNone{})
  +n22 = O.UOp.new(O.Found.ar(n21), O.OpsCALL{}, [O.Found.i(n16), O.Found.i(n2), O.Found.i(n3), O.Found.i(n4)], O.ACall{call_info0()}, O.TNone{})
  +n23 = O.UOp.new(O.Found.ar(n22), O.OpsCALL{}, [O.Found.i(n7), O.Found.i(n2)], O.ACall{call_info0()}, O.TNone{})
  +n24 = O.UOp.new(O.Found.ar(n23), O.OpsCALL{}, [O.Found.i(n8), O.Found.i(n2)], O.ACall{call_info0()}, O.TNone{})
  +n25 = O.UOp.new(O.Found.ar(n24), O.OpsCALL{}, [O.Found.i(n11), O.Found.i(n9), O.Found.i(n10)], O.ACall{call_info0()}, O.TNone{})
  +n26 = O.UOp.new(O.Found.ar(n25), O.OpsLINEAR{}, [O.Found.i(n17)], O.ANone{}, O.TNone{})
  +n27 = O.UOp.new(O.Found.ar(n26), O.OpsLINEAR{}, [O.Found.i(n26), O.Found.i(n18)], O.ANone{}, O.TNone{})
  +n28 = O.UOp.new(O.Found.ar(n27), O.OpsRANGE{}, [O.Found.i(n1)], O.ARange{[0], O.AXIS_DEVICE{}}, O.TNone{})
  +n29 = O.UOp.new(O.Found.ar(n28), O.OpsSINK{}, [O.Found.i(n28)], O.AKernel{kernel_info("kd", 0)}, O.TNone{})
  +n30 = O.UOp.new(O.Found.ar(n29), O.OpsPROGRAM{}, [O.Found.i(n29)], O.AProgram{pi(Nil{}, [0, 1], [0], [1])}, O.TNone{})
  +n31 = O.UOp.new(O.Found.ar(n30), O.OpsCALL{}, [O.Found.i(n30), O.Found.i(n2), O.Found.i(n3)], O.ACall{call_info0()}, O.TNone{})
  +n32 = O.UOp.new(O.Found.ar(n31), O.OpsPARAM{}, Nil{}, O.AParam{var_arg(Slot.of(9, "_device_num"))}, O.TNone{})
  +n33 = O.UOp.new(O.Found.ar(n32), O.OpsSINK{}, [O.Found.i(n32)], O.AKernel{kernel_info("kp", 0)}, O.TNone{})
  +n34 = O.UOp.new(O.Found.ar(n33), O.OpsPROGRAM{}, [O.Found.i(n33)], O.AProgram{pi(Nil{}, [0, 1], [0], [1])}, O.TNone{})
  +n35 = O.UOp.new(O.Found.ar(n34), O.OpsCALL{}, [O.Found.i(n34), O.Found.i(n2), O.Found.i(n3)], O.ACall{call_info0()}, O.TNone{})
  +n36 = O.UOp.new(O.Found.ar(n35), O.OpsLINEAR{}, [O.Found.i(n7)], O.ANone{}, O.TNone{})
  +n37 = O.UOp.new(O.Found.ar(n36), O.OpsSOURCE{}, Nil{}, O.AStr{"y"}, O.TNone{})
  # the BINARY whose arg is `b"a"`: `ABlob` holds the BYTES, because ops.py:201's key
  +n38 = O.UOp.new(O.Found.ar(n37), O.OpsBINARY{}, Nil{}, O.ABlob{[97]}, O.TNone{})
  +n39 = O.UOp.new(O.Found.ar(n38), O.OpsPROGRAM{}, [O.Found.i(n7), O.Found.i(n36), O.Found.i(n37), O.Found.i(n38)], O.AProgram{pi(Nil{}, [0, 1], [0], [1])}, O.TNone{})
  +n40 = O.UOp.new(O.Found.ar(n39), O.OpsCALL{}, [O.Found.i(n39), O.Found.i(n2), O.Found.i(n3)], O.ACall{call_info0()}, O.TNone{})
  +n41 = O.UOp.new(O.Found.ar(n40), O.OpsBITCAST{}, [O.Found.i(n3)], O.ADt{S.int32()}, O.TNone{})
  Land{O.Found.ar(n41), F.folded(O.Found.ar(n41)), O.Found.i(n1), O.Found.i(n2), O.Found.i(n3),
       O.Found.i(n17), O.Found.i(n18), O.Found.i(n21), O.Found.i(n22), O.Found.i(n23),
       O.Found.i(n26), O.Found.i(n27), O.Found.i(n12), O.Found.i(n13), O.Found.i(n5),
       O.Found.i(n6), O.Found.i(n9), O.Found.i(n25), O.Found.i(n31), O.Found.i(n35),
       O.Found.i(n40), O.Found.i(n41), O.Found.i(n19), O.Found.i(n20), O.Found.i(n24)}

# IndexError THERE. `codegen/__init__.py:503`'s `pm_to_program` GIVES A COMPILED

type Pl is Data:
  Pl{ar: O.Arena, cNone: U32, cZero: U32, cUnb: U32, cArgFirst: U32, cBufFirst: U32, cShadow: U32}

def Pl.ar(p: Pl) -> O.Arena:
  match p:
    case Pl{ar, cNone, cZero, cUnb, cArgFirst, cBufFirst, cShadow}: ar

def Pl.call.go(n: U32, a: U32, b: U32, c: U32, d: U32, e: U32, f: U32) -> U32:
  match n:
    case 0: a
    case 1: b
    case 2: c
    case 3: d
    case 4: e
    case _: f

def Pl.call(p: Pl, n: U32) -> U32:
  match p:
    case Pl{ar, cNone, cZero, cUnb, cArgFirst, cBufFirst, cShadow}:
      Pl.call.go(n, cNone, cZero, cUnb, cArgFirst, cBufFirst, cShadow)

def bnd_arg0(+w: Slot) -> O.ParamArg:
  O.ParamArg{Slot.slot(w), S.int32(), Some{zero_four()}, Slot.nm(w), S.Aalu{},
             None{}, False{}, None{}, Some{0}, False{}, Some{O.CInt{H.i64_of_i32(0)}}, None{}}

def plants_arena() -> Pl:
  +a0 = O.Arena.empty()
  +n1 = O.UOp.new(a0, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(3)}}, O.TNone{})
  +n2 = O.UOp.new.param(O.Found.ar(n1), O.OpsPARAM{}, Some{16}, O.AParam{buf_arg(Slot.of(0, "g0"))}, O.TNone{})
  +n3 = O.UOp.new(O.Found.ar(n2), O.OpsPARAM{}, Nil{}, O.AParam{var_arg(Slot.of(0, "a0"))}, O.TNone{})
  +n4 = O.UOp.new(O.Found.ar(n3), O.OpsPARAM{}, Nil{}, O.AParam{var_arg(Slot.of(1, "a1"))}, O.TNone{})
  +n5 = O.UOp.new(O.Found.ar(n4), O.OpsPARAM{}, Nil{}, O.AParam{bnd_arg0(Slot.of(0, "z0"))}, O.TNone{})
  +n6 = O.UOp.new(O.Found.ar(n5), O.OpsPARAM{}, Nil{}, O.AParam{bnd_arg(Slot.of(1, "g0"))}, O.TNone{})
  +n7 = O.UOp.new(O.Found.ar(n6), O.OpsSINK{}, Nil{}, O.AKernel{kernel_info("kp", 0)}, O.TNone{})
  +n8 = O.UOp.new(O.Found.ar(n7), O.OpsLINEAR{}, Nil{}, O.ANone{}, O.TNone{})
  +n9 = O.UOp.new(O.Found.ar(n8), O.OpsPROGRAM{}, [O.Found.i(n7), O.Found.i(n8)], O.AProgram{pi([O.Found.i(n2)], [0], [0], [])}, O.TNone{})
  +n10 = O.UOp.new(O.Found.ar(n9), O.OpsCALL{}, [O.Found.i(n9), O.Found.i(n2)], O.ACall{call_info0()}, O.TNone{})
  +n11 = O.UOp.new(O.Found.ar(n10), O.OpsPROGRAM{}, [O.Found.i(n7), O.Found.i(n8)], O.AProgram{pi([O.Found.i(n5)], [0], [0], [])}, O.TNone{})
  +n12 = O.UOp.new(O.Found.ar(n11), O.OpsCALL{}, [O.Found.i(n11), O.Found.i(n5)], O.ACall{call_info0()}, O.TNone{})
  +n13 = O.UOp.new(O.Found.ar(n12), O.OpsPROGRAM{}, [O.Found.i(n7), O.Found.i(n8)], O.AProgram{pi([O.Found.i(n3)], [0], [0], [])}, O.TNone{})
  +n14 = O.UOp.new(O.Found.ar(n13), O.OpsCALL{}, [O.Found.i(n13), O.Found.i(n3)], O.ACall{call_info0()}, O.TNone{})
  +n15 = O.UOp.new(O.Found.ar(n14), O.OpsPROGRAM{}, [O.Found.i(n7), O.Found.i(n8)], O.AProgram{pi([O.Found.i(n3), O.Found.i(n2)], [1], [1], [])}, O.TNone{})
  +n16 = O.UOp.new(O.Found.ar(n15), O.OpsCALL{}, [O.Found.i(n15), O.Found.i(n3), O.Found.i(n2)], O.ACall{call_info0()}, O.TNone{})
  +n17 = O.UOp.new(O.Found.ar(n16), O.OpsPROGRAM{}, [O.Found.i(n7), O.Found.i(n8)], O.AProgram{pi([O.Found.i(n2), O.Found.i(n4)], [0], [0], [])}, O.TNone{})
  +n18 = O.UOp.new(O.Found.ar(n17), O.OpsCALL{}, [O.Found.i(n17), O.Found.i(n2), O.Found.i(n4)], O.ACall{call_info0()}, O.TNone{})
  +n19 = O.UOp.new(O.Found.ar(n18), O.OpsPROGRAM{}, [O.Found.i(n7), O.Found.i(n8)], O.AProgram{pi([O.Found.i(n2), O.Found.i(n6)], [0], [0], [])}, O.TNone{})
  +n20 = O.UOp.new(O.Found.ar(n19), O.OpsCALL{}, [O.Found.i(n19), O.Found.i(n2), O.Found.i(n6)], O.ACall{call_info0()}, O.TNone{})
  Pl{O.Found.ar(n20), O.Found.i(n10), O.Found.i(n12), O.Found.i(n14), O.Found.i(n16), O.Found.i(n18), O.Found.i(n20)}

def show_v(v: O.Verdict) -> U32:
  match v:
    case O.VTrue{}: 1
    case O.VFalse{}: 0
    case _: 9

def beam_rewrite(+ar: O.Arena, +self: U32) -> O.Verdict:
  rz_fire(rz_claim(beam_table(), ar, self), beam_0(ar, self))

def bl_of(b: Bool) -> U32:
  bl_u(b, 1, 0)

def row_s(nm: String, v: String) -> IO(Unit):
  IO.print(String.concat([nm, "=", v]))

# --- the entry count over a compiled table.
def tlen(ts: O.PMEntrys) -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, O.PMEntrys.es(ts)))

# --- realize.py:15 `get_call_arg_uops`
def ka_of(+l: Pl, n: U32) -> RList:
  +c = Pl.call(l, n)
  +ar = Pl.ar(l)
  get_call_kernel_args(ar, c, rz_body(ar, c), cpu_dev())

# --- realize.py:43 `get_call_name`: the PROGRAM arm is `ast.src[0].arg.name`, so

# 'name'` inside the live `tinygrad/engine/realize.py:26`, whose `ast.arg.name == "encdec"`
def row_s2(m: Maybe<&2, String>) -> String:
  match m:
    case Some{s}: s
    case _: "None"

def gate_count() -> U32: 66



#      upstream `tinygrad/mixin/op.py:386-392` (`dot`),
def rz_input(+ar: O.Arena, slot: U32, size: U32, ds: List<&2, U32>) -> T.Tensor:
  MX.mxw_reshape.go(MX.mxw_buf(ar, slot, size), ds)

# `dot` -- upstream `tinygrad/mixin/op.py:390-392`:
def rz_dot_x(+lhs: T.Tensor) -> T.Tensor:
  MX.mxw_reshape.go(lhs, [4, 1, 3])

def rz_dot_w(+rhs: T.Tensor) -> T.Tensor:
  MX.mxw_permute.go(MX.mxw_reshape.go(rhs, [1, 3, 5]), [0, 2, 1])

# `_rop` -- upstream `tinygrad/uop/ops.py:633-643`: the reduced axes move to the
def rz_reduce(+t: T.Tensor) -> T.Tensor:
  +p = MX.mxw_permute.go(t, [2, 0, 1])
  +r = O.UOp.new(T.Tensor.ar(p), O.OpsREDUCE{}, [T.Tensor.u(p)],
                 O.AReduce{O.OpsADD{}, 1}, O.TNone{})
  T.tn_new(O.Found.ar(r), O.Found.i(r))

# THE ASSIGN -- upstream `tinygrad/tensor.py:271`:
def rz_after(+dst: T.Tensor, +val: T.Tensor) -> O.Found:
  +ar = T.Tensor.ar(val)
  +st = O.UOp.store(ar, T.Tensor.u(dst), T.Tensor.u(val), None{})
  O.UOp.after(O.Found.ar(st), T.Tensor.u(dst), [O.Found.i(st)])

# THE SINK -- upstream `tinygrad/tensor.py:169`: `sink = UOp.sink(*[t.uop ...])`.
def rz_sink(+ar: O.Arena, u: U32) -> O.Found:
  O.UOp.new(ar, O.OpsSINK{}, [u], O.ANone{}, O.TNone{})

type RZProg is Data:
  RZProg{ar: O.Arena, sink: U32}

def RZProg.ar(+p: RZProg) -> O.Arena:
  match p:
    case RZProg{ar, sink}: ar

def RZProg.sink(+p: RZProg) -> U32:
  match p:
    case RZProg{ar, sink}: sink

# (`.agents/slop/engine/eng-oracle.py:112-114`).
def rz_program() -> RZProg:
  +dst = rz_input(O.Arena.empty(), 0, 20, [4, 5])
  +lhs = rz_input(T.Tensor.ar(dst), 1, 12, [4, 3])
  +rhs = rz_input(T.Tensor.ar(lhs), 2, 15, [3, 5])
  +val = T.tn_mul(rz_dot_x(lhs), rz_dot_w(rhs))
  +red = rz_reduce(val)
  +aft = rz_after(dst, red)
  +snk = rz_sink(O.Found.ar(aft), O.Found.i(aft))
  RZProg{O.Found.ar(snk), O.Found.i(snk)}

# reshape shapes are `mixin/op.py:390-391`'s `min(dx-1, dw-1, 1)` term made explicit:
def rz_matmul(+rows: U32, +dim: U32, +cols: U32) -> RZProg:
  +dst = rz_input(O.Arena.empty(), 0, U32.mul(rows, cols), [rows, cols])
  +lhs = rz_input(T.Tensor.ar(dst), 1, U32.mul(rows, dim), [rows, dim])
  +rhs = rz_input(T.Tensor.ar(lhs), 2, U32.mul(dim, cols), [dim, cols])
  +val = T.tn_mul(MX.mxw_reshape.go(lhs, [rows, 1, dim]),
                  MX.mxw_permute.go(MX.mxw_reshape.go(rhs, [1, dim, cols]), [0, 2, 1]))
  +aft = rz_after(dst, rz_reduce(val))
  +snk = rz_sink(O.Found.ar(aft), O.Found.i(aft))
  RZProg{O.Found.ar(snk), O.Found.i(snk)}

# Upstream `tinygrad/tensor.py:182-198` rebuilds the graph in toposort order

type RZPair is Data:
  RZPair{b: U32, v: U32}

type RZSt is Data:
  RZSt{ar: O.Arena, map: List<&2, RZPair>, idx: U32, slot: U32}

def RZSt.ar(+s: RZSt) -> O.Arena:
  match s:
    case RZSt{ar, map, idx, slot}: ar

def RZSt.map(+s: RZSt) -> List<&2, RZPair>:
  match s:
    case RZSt{ar, map, idx, slot}: map

def RZSt.idx(+s: RZSt) -> U32:
  match s:
    case RZSt{ar, map, idx, slot}: idx

def RZSt.slot(+s: RZSt) -> U32:
  match s:
    case RZSt{ar, map, idx, slot}: slot

def RZSt.of(+ar: O.Arena, +map: List<&2, RZPair>, idx: U32, slot: U32) -> RZSt:
  RZSt{ar, map, idx, slot}

def rz_lookup.go(+map: List<&2, RZPair>, +k: U32) -> Maybe<&2, U32>:
  match map:
    case Nil{}: None{}
    case RZPair{b, v} <> t:
      Bool.pick(Maybe<&2, U32>, U32.is_eq(b, k), Some{v}, rz_lookup.go(t, k))

def rz_lookup(+map: List<&2, RZPair>, k: U32) -> Maybe<&2, U32>:
  rz_lookup.go(map, k)

# `tensor_map.get(s, s)` (`tinygrad/tensor.py:183`).
def rz_get.of(m: Maybe<&2, U32>, s: U32) -> U32:
  match m:
    case Some{v}: v
    case None{}: s

def rz_get(+map: List<&2, RZPair>, +s: U32) -> U32:
  rz_get.of(rz_lookup(map, s), s)

# THE SUBSTITUTED SRCS.
def rz_srcs.go(+map: List<&2, RZPair>, ss: List<&2, U32>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ss:
    case Nil{}: acc
    case s <> t: rz_srcs.go(map, t, List.append(&2, U32, acc, [rz_get(map, s)]))

def rz_srcs(+map: List<&2, RZPair>, ss: List<&2, U32>) -> List<&2, U32>:
  rz_srcs.go(map, ss, Nil{})

# THE OP TESTS.
def rz_is_buf(+ar: O.Arena, u: U32) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsBUFFER{})

def rz_is_after(+ar: O.Arena, u: U32) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsAFTER{})

def rz_is_reshape(+ar: O.Arena, u: U32) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(ar, u)), O.OpsRESHAPE{})

def rz_is_mv(+ar: O.Arena, u: U32) -> Bool:
  O.GroupOp.movement(O.Node.op(O.Arena.node(ar, u)))

# `tinygrad/schedule/__init__.py:244-246` (`replace_input_buffer`):
def rz_rule.buf(+ar: O.Arena, +map: List<&2, RZPair>, +slot: U32, slot_off: Bool, +u: U32) -> O.Found:
  O.UOp.new(ar, O.OpsPARAM{}, [Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)],
            O.AParam{MX.mxw_pbuf(Bool.pick(U32, slot_off, U32.add(slot, 1), slot))}, O.TNone{})

# RULE 2 -- MERGE ADJACENT RESHAPES. upstream `tinygrad/uop/movement.py:8`:
def rz_rule.reshape(+ar: O.Arena, +map: List<&2, RZPair>, +u: U32) -> O.Found:
  +inner = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)
  O.UOp.new(ar, O.OpsRESHAPE{}, [rz_get(map, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, inner)), U32.to_nat(0)), 0)),
                                rz_get(map, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))],
            O.Node.arg(O.Arena.node(ar, u)), O.Node.tag(O.Arena.node(ar, u)))

# `prepare.py:85-86` and `prepare.py:273-274`; MEASURED by
def rz_rule.after(+ar: O.Arena, +map: List<&2, RZPair>, +u: U32) -> O.Found:
  +m = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)
  O.UOp.new(ar, O.OpsAFTER{}, [rz_get(map, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, m)), U32.to_nat(0)), 0)),
                               rz_get(map, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))],
            O.Node.arg(O.Arena.node(ar, u)), O.Node.tag(O.Arena.node(ar, u)))

def rz_rule(+ar: O.Arena, +map: List<&2, RZPair>, +slot: U32, no_merge: Bool, slot_off: Bool, +u: U32) -> O.Found:
  Bool.pick(O.Found, rz_is_buf(ar, u), rz_rule.buf(ar, map, slot, slot_off, u),
    Bool.pick(O.Found,
      Bool.and(Bool.not(no_merge), Bool.and(rz_is_reshape(ar, u), rz_is_reshape(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)))),
      rz_rule.reshape(ar, map, u),
      Bool.pick(O.Found,
        Bool.and(rz_is_after(ar, u), rz_is_mv(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))),
        rz_rule.after(ar, map, u),
        O.UOp.replace(ar, u, None{}, Some{rz_srcs(map, O.Node.src(O.Arena.node(ar, u)))}, None{}, None{}))))

# THE WALK. Children first, so a node's srcs are already rebuilt when it is.
def rz_go(+ar: O.Arena, ns: List<&2, U32>, +no_merge: Bool, +slot_off: Bool, +st: RZSt) -> RZSt:
  match ns:
    case Nil{}: st
    case +u <> t:
      +f = rz_rule(RZSt.ar(st), RZSt.map(st), RZSt.slot(st), no_merge, slot_off, u)
      +st2 = RZSt.of(O.Found.ar(f),
                     List.append(&2, RZPair, RZSt.map(st), [RZPair{u, O.Found.i(f)}]),
                     O.Found.i(f),
                     Bool.pick(U32, rz_is_buf(ar, u), U32.add(RZSt.slot(st), 1), RZSt.slot(st)))
      rz_go(ar, t, no_merge, slot_off, st2)

def rz_rebuild(+p: RZProg, no_merge: Bool, slot_off: Bool) -> RZProg:
  +ar = RZProg.ar(p)
  +pre = O.UOp.toposort(O.Arena.budget(ar), ar, RZProg.sink(p))
  +st = rz_go(ar, pre, no_merge, slot_off, RZSt.of(ar, Nil{}, RZProg.sink(p), 0))
  RZProg{RZSt.ar(st), RZSt.idx(st)}

# 3. THE DUMP -- the ORACLE's spelling, `op:argkey:srcops`.

def rz_op_name(op: O.Op) -> String:
  match op:
    case O.OpsCONST{}  : "CONST"
    case O.OpsPARAM{}  : "PARAM"
    case O.OpsBUFFER{} : "BUFFER"
    case O.OpsRESHAPE{}: "RESHAPE"
    case O.OpsPERMUTE{}: "PERMUTE"
    case O.OpsSTACK{}  : "STACK"
    case O.OpsMUL{}    : "MUL"
    case O.OpsADD{}    : "ADD"
    case O.OpsREDUCE{} : "REDUCE"
    case O.OpsSTORE{}  : "STORE"
    case O.OpsAFTER{}  : "AFTER"
    case O.OpsSINK{}   : "SINK"
    case _: "OTHER"

# THE ORACLE's `const_key` (`eng-oracle.py:52`): a three-tuple whose second
def rz_constkey(a: O.Arg) -> String:
  match a:
    case O.APy{v} : "cother"
    case _: "cother"

# THE ORACLE's `arg_key` (`eng-oracle.py:64`): a CONST's key, `none` for a
def rz_argkey.arg(a: O.Arg) -> String:
  match a:
    case O.ANone{}: "none"
    case _: "other"

def rz_argkey.of(op: O.Op, +a: O.Arg) -> String:
  Bool.pick(String, O.eq_op(op, O.OpsCONST{}), rz_constkey(a), rz_argkey.arg(a))

def rz_argkey(+ar: O.Arena, +u: U32) -> String:
  rz_argkey.of(O.Node.op(O.Arena.node(ar, u)), O.Node.arg(O.Arena.node(ar, u)))

def rz_src_names.go(+ar: O.Arena, ss: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}: acc
    case s <> t: rz_src_names.go(ar, t, List.append(&2, String, acc, [rz_op_name(O.Node.op(O.Arena.node(ar, s)))]))

def rz_node_str(+ar: O.Arena, +n: U32) -> String:
  String.concat([rz_op_name(O.Node.op(O.Arena.node(ar, n))), ":", rz_argkey(ar, n), ":",
                 String.join(rz_src_names.go(ar, O.Node.src(O.Arena.node(ar, n)), Nil{}), ",")])

# (`eng-oracle.py:79`) is a DFS and the port's `eng_dump`
def rz_dump.go(fuel: Nat, todo: List<&2, U32>, +ar: O.Arena, +seen: List<&2, U32>, +n: U32,
               +acc: List<&2, String>) -> List<&2, String>:
  match fuel:
    case 0n: acc
    case 1n+p:
      match todo:
        case Nil{}: acc
        case +x <> t:
          +s = List.contains(U32, U32.is_eq, seen, x)
          rz_dump.go(p, List.concat(&2, U32, [t, O.Node.src(O.Arena.node(ar, x))]), ar,
                     Bool.pick(List<&2, U32>, s, seen, List.append(&2, U32, seen, [x])),
                     x,
                     Bool.pick(List<&2, String>, s, acc,
                       List.append(&2, String, acc, [rz_node_str(ar, x)])))

def rz_dump(+ar: O.Arena, +root: U32) -> String:
  String.join(rz_dump.go(O.Arena.budget(ar), [root], ar, Nil{}, root, Nil{}), ";")

def rz_const_val.of(a: O.Arg) -> Maybe<&2, U32>:
  match a:
    case O.APy{O.CInt{i}}: Some{H.lo32(i)}
    case _: None{}

def rz_const_val(+ar: O.Arena, +u: U32) -> Maybe<&2, U32>:
  rz_const_val.of(O.Node.arg(O.Arena.node(ar, u)))

def rz_param_slot.of(a: O.Arg) -> Maybe<&2, U32>:
  match a:
    case O.AParam{pa}: Some{O.ParamArg.slot(pa)}
    case _: None{}

def rz_param_slot(+ar: O.Arena, +u: U32) -> Maybe<&2, U32>:
  rz_param_slot.of(O.Node.arg(O.Arena.node(ar, u)))

def rz_is_some(m: Maybe<&2, U32>) -> Bool:
  match m:
    case Some{v}: True{}
    case None{}: False{}

def rz_num(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{v}: v
    case None{}: 0

# THE CONST VALUES, in the same DFS order as the dump.
def rz_consts.go(fuel: Nat, todo: List<&2, U32>, +ar: O.Arena, +seen: List<&2, U32>, +n: U32,
                 +acc: List<&2, String>) -> List<&2, String>:
  match fuel:
    case 0n: acc
    case 1n+p:
      match todo:
        case Nil{}: acc
        case +x <> t:
          +s = List.contains(U32, U32.is_eq, seen, x)
          +v = rz_const_val(ar, x)
          rz_consts.go(p, List.concat(&2, U32, [t, O.Node.src(O.Arena.node(ar, x))]), ar,
                       Bool.pick(List<&2, U32>, s, seen, List.append(&2, U32, seen, [x])), x,
                       Bool.pick(List<&2, String>, s, acc,
                         Bool.pick(List<&2, String>, rz_is_some(v),
                           List.append(&2, String, acc, [U32.show(rz_num(v))]), acc)))

def rz_params.go(fuel: Nat, todo: List<&2, U32>, +ar: O.Arena, +seen: List<&2, U32>, +n: U32,
                 +acc: List<&2, String>) -> List<&2, String>:
  match fuel:
    case 0n: acc
    case 1n+p:
      match todo:
        case Nil{}: acc
        case +x <> t:
          +s = List.contains(U32, U32.is_eq, seen, x)
          +v = rz_param_slot(ar, x)
          +sz = rz_const_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, x)), U32.to_nat(0)), 0))
          rz_params.go(p, List.concat(&2, U32, [t, O.Node.src(O.Arena.node(ar, x))]), ar,
                       Bool.pick(List<&2, U32>, s, seen, List.append(&2, U32, seen, [x])), x,
                       Bool.pick(List<&2, String>, s, acc,
                         Bool.pick(List<&2, String>, rz_is_some(v),
                           List.append(&2, String, acc,
                             [String.concat([U32.show(rz_num(v)), ":", U32.show(rz_num(sz))])]),
                           acc)))

# 4. THE ROWS.

def rz_nodes(+p: RZProg) -> U32:
  U32.from_nat(List.length(&2, U32, O.UOp.toposort(O.Arena.budget(RZProg.ar(p)),
                                                   RZProg.ar(p), RZProg.sink(p))))

def rz_built() -> RZProg:
  rz_rebuild(rz_program(), False{}, False{})

def rz_plant() -> RZProg:
  rz_rebuild(rz_program(), True{}, False{})

def rz_plant2() -> RZProg:
  rz_rebuild(rz_program(), False{}, True{})

def rz_pre_ops.go(+ar: O.Arena, ns: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match ns:
    case Nil{}: acc
    case u <> t:
      rz_pre_ops.go(ar, t, List.append(&2, String, acc, [rz_op_name(O.Node.op(O.Arena.node(ar, u)))]))
