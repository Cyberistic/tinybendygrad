# wgsl_walk.bend -- THE UOP -> BODY WALK: `_render`'s equivalent (cstyle.py:208-266) for WGSL.
import Base
import ./wgsl.bend as W
import ./../uop/f32_repr.bend as FR
import ./cstyle.bend as CS
import ../uop/ops.bend as O
import ../LAWS/spec.bend as S

# THE UOP -> BODY WALK -- the `_render` equivalent (cstyle.py:208-266), which this

type R is Data:
  R{op: O.Op, dt: S.Dt, addr: S.Addr, numel: U32, str: String, idx: U32, slot: U32,
    shape: List<&2, U32>, srcs: List<&2, U32>, f: F32}

def R.op(r: R) -> O.Op:
  match r:
    case R{op, dt, addr, numel, str, idx, slot, shape, srcs, f}: op

def R.dt(r: R) -> S.Dt:
  match r:
    case R{op, dt, addr, numel, str, idx, slot, shape, srcs, f}: dt

def R.addr(r: R) -> S.Addr:
  match r:
    case R{op, dt, addr, numel, str, idx, slot, shape, srcs, f}: addr

def R.numel(r: R) -> U32:
  match r:
    case R{op, dt, addr, numel, str, idx, slot, shape, srcs, f}: numel

def R.str(r: R) -> String:
  match r:
    case R{op, dt, addr, numel, str, idx, slot, shape, srcs, f}: str

def R.f(r: R) -> F32:
  match r:
    case R{op, dt, addr, numel, str, idx, slot, shape, srcs, f}: f

def R.idx(r: R) -> U32:
  match r:
    case R{op, dt, addr, numel, str, idx, slot, shape, srcs, f}: idx

def R.slot(r: R) -> U32:
  match r:
    case R{op, dt, addr, numel, str, idx, slot, shape, srcs, f}: slot

def R.shape(r: R) -> List<&2, U32>:
  match r:
    case R{op, dt, addr, numel, str, idx, slot, shape, srcs, f}: shape

def R.srcs(r: R) -> List<&2, U32>:
  match r:
    case R{op, dt, addr, numel, str, idx, slot, shape, srcs, f}: srcs

type Wk is Data:
  Wk{names: List<&2, String>, body: List<&2, String>, bufs: List<&2, W.Buf>,
     c: List<&2, U32>, nm: String, depth: Nat}

def Wk.names(w: Wk) -> List<&2, String>:
  match w:
    case Wk{names, body, bufs, c, nm, depth}: names

def Wk.body(w: Wk) -> List<&2, String>:
  match w:
    case Wk{names, body, bufs, c, nm, depth}: body

def Wk.bufs(w: Wk) -> List<&2, W.Buf>:
  match w:
    case Wk{names, body, bufs, c, nm, depth}: bufs

def Wk.c(w: Wk) -> List<&2, U32>:
  match w:
    case Wk{names, body, bufs, c, nm, depth}: c

def Wk.depth(w: Wk) -> Nat:
  match w:
    case Wk{names, body, bufs, c, nm, depth}: depth

# `"  "*depth` -- cstyle.py:262. A Nat countdown, because a U32 has no `n` patterns.
def ind(+d: Nat) -> String:
  match d:
    case 0n: ""
    case 1n+k: String.concat([ind(k), "  "])

def emit(+d: Nat, +t: String) -> String: String.concat([ind(d), t])

def Wk.nm(w: Wk) -> String:
  match w:
    case Wk{names, body, bufs, c, nm, depth}: nm

# `r[u]` -- the text or name bound to the 1-based uop `k`; "" is upstream's KeyError
def wt(+names: List<&2, String>, +k: U32) -> String:
  Maybe.default(&2, String, List.get(&2, String, names, U32.to_nat(U32.sub(k, 1))), "")

def has_src.go(+ss: List<&2, U32>, +k: U32, acc: U32) -> U32:
  match ss:
    case Nil{}: acc
    case h <> t: has_src.go(t, k, U32.add(acc, Bool.to_u32(U32.is_eq(h, k))))
def uses.go(+rs: List<&2, R>, +k: U32, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case h <> t: uses.go(t, k, U32.add(acc, has_src.go((R.srcs(h)), k, 0)))
def uses(+rs: List<&2, R>, +k: U32) -> U32: uses.go(rs, k, 0)

def R.at(+rs: List<&2, R>, +k: U32) -> R:
  Maybe.default(&2, R, List.get(&2, R, rs, U32.to_nat(U32.sub(k, 1))), R{O.OpsNOOP{}, S.void(), S.Aalu{}, 0, "", 0, 0, Nil{}, Nil{}, 0.0})

def R.src0(r: R) -> U32: Maybe.default(&2, U32, List.get(&2, U32, R.srcs(r), 0n), 0)

# `_render` SKIPS every CONST (`cstyle.py:222`), so `r[const]` is never bound, and the value
def is_float_dt(+d: S.Dt) -> Bool: Bool.pick(Bool, S.Dt.is_float(d), True{}, False{})
# `axis_letters` -- tinygrad/uop/ops.py:50, quoted in cstyle.bend: `{DEVICE:"d", GLOBAL:"g",
def bit_text(+rule: U32, +op: O.Op, +dt: S.Dt, +s0: S.Dt, +s: String) -> String:
  match rule:
    case 6: W.sr_bhalf(dt, s0, s)
    case 7: W.sr_buchar(dt, s)
    case 8: W.sr_bchar(dt, s)
    case 9: W.sr_bushort(dt, s0, s)
    case 10: W.sr_bshort(dt, s0, s)
    case _: W.sr_bany(op, dt, s)

def axis_letter(+nm: String) -> String:
  match nm:
    case "DEVICE": "d"
    case "GLOBAL": "g"
    case "LOCAL": "l"
    case "WARP": "w"
    case "WEAK": "L"
    case "UPCAST": "u"
    case "UNROLL": "u"
    case "LOOP": "L"
    case "PLACEHOLDER": "p"
    case _: "?"

# BARE CONST: `codegen/__init__.py:352` RUNS `pm_cast_const` ("commit every const still bare
def is_reg(a: S.Addr) -> Bool:
  match a:
    case S.AReg{}: True{}
    case _: False{}

def tx0(+op: O.Op, +r: R, +nm: String) -> String:
  match op:
    case O.OpsCONST{}: String.concat([Bool.pick(String, is_float_dt((R.dt(r))), FR.repr(R.f(r)), R.str(r)), Bool.pick(String, is_float_dt((R.dt(r))), "f", Bool.pick(String, Bool.pick(Bool, U32.is_eq(S.Dt.pri(((R.dt(r)))), 6), True{}, False{}), "u", ""))])
    case O.OpsBUFFER{}: Bool.pick(String, is_reg(R.addr(r)), String.concat([nm, "[0]"]), nm)
    case _: nm

def tx(+all: List<&2, R>, +names: List<&2, String>, +k: U32) -> String:
  +r = R.at(all, k)
  tx0(R.op(r), r, wt(names, k))

# the CONST value behind a CAST chain: upstream's `x.src[0].render()` in the SPECIAL
def const_at(+op: O.Op, +r: R) -> Maybe<&2, String>:
  match op:
    case O.OpsCONST{}: Some{U32.show(R.idx(r))}
    case _: None{}

def const_step(+op: O.Op, +r: R, +rs: List<&2, R>) -> Maybe<&2, String>:
  match op:
    case O.OpsCONST{}: Some{U32.show(R.idx(r))}
    case O.OpsCAST{}: const_at(R.op(R.at(rs, R.src0(r))), R.at(rs, R.src0(r)))
    case _: None{}

def const_of(+rs: List<&2, R>, +k: U32) -> String:
  +r = R.at(rs, k)
  Maybe.default(&2, String, const_step(R.op(r), r, rs), "")

# the six-prefix counter table, same numbering as cstyle.bend's `ku_pfx_ix`
def pfx_ix(op: O.Op) -> U32:
  match op:
    case O.OpsWMMA{}: 5
    case O.OpsBUFFER{}: 4
    case O.OpsCAST{}: 2
    case O.OpsBITCAST{}: 2
    case O.OpsSTACK{}: 2
    case O.OpsINDEX{}: 3
    case O.OpsLOAD{}: 1
    case _: 0

def pfx(ix: U32) -> String:
  match ix:
    case 5: "wmma"
    case 4: "buf"
    case 2: "cast"
    case 3: "bidx"
    case 1: "val"
    case _: "alu"

# and a number is burned only by a declaration. cstyle.py:261 increments `c[prefix]` inside
def shape_strs(+ds: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match ds:
    case Nil{}: acc
    case h <> t: shape_strs(t, List.append(&2, String, acc, [U32.show(h)]))

# a closing brace is emitted one level OUT: the depth drops BEFORE the line (cstyle.py:249)
def wk.open(+nm: String, +line: String, +c: List<&2, U32>, +acc: Wk) -> Wk:
  Wk{List.append(&2, String, Wk.names(acc), [nm]),
    List.append(&2, String, Wk.body(acc), [line]), Wk.bufs(acc), c, Wk.nm(acc),
    Nat.add(Wk.depth(acc), 1n)}

def wk.close(+acc: Wk) -> Wk:
  +d = Nat.sub(Wk.depth(acc), 1n)
  Wk{List.append(&2, String, Wk.names(acc), [""]),
    List.append(&2, String, Wk.body(acc), [emit(d, "}")]), Wk.bufs(acc), Wk.c(acc), Wk.nm(acc), d}

def walk.one(+op: O.Op, +r: R, +all: List<&2, R>, +i: U32, +acc: Wk) -> Wk:
  match op:
    case O.OpsCONST{}: Wk{List.append(&2, String, Wk.names(acc), [("")]), List.append(&2, String, Wk.body(acc), (Nil{})), (Wk.bufs(acc)), (Wk.c(acc)), Wk.nm(acc), Wk.depth(acc)}
    case O.OpsNOOP{}: Wk{List.append(&2, String, Wk.names(acc), [("")]), List.append(&2, String, Wk.body(acc), (Nil{})), (Wk.bufs(acc)), (Wk.c(acc)), Wk.nm(acc), Wk.depth(acc)}
    case O.OpsNATIVE{}: Wk{List.append(&2, String, Wk.names(acc), [("")]), List.append(&2, String, Wk.body(acc), (Nil{})), (Wk.bufs(acc)), (Wk.c(acc)), Wk.nm(acc), Wk.depth(acc)}
    case O.OpsSINK{}: Wk{List.append(&2, String, Wk.names(acc), [""]), Wk.body(acc),
      Wk.bufs(acc), Wk.c(acc), R.str(r), Wk.depth(acc)}
    case O.OpsPARAM{}:
      +nm = String.concat([Bool.pick(String, String.eq(R.str(r), "-"), String.concat(["data", U32.show(R.slot(r))]), R.str(r)),
        "_", String.join(shape_strs(R.shape(r), Nil{}), "_")])
      Wk{List.append(&2, String, Wk.names(acc), [nm]), List.append(&2, String, Wk.body(acc), (Nil{})), (List.append(&2, W.Buf, Wk.bufs(acc), [W.Buf{nm, R.dt(r), R.addr(r), R.numel(r)}])), (Wk.c(acc)), Wk.nm(acc), Wk.depth(acc)}
    case O.OpsSPECIAL{}:
      +nm = R.str(r)
      +txt = String.concat([W.code_for_workitem(String.eq(String.take(nm, 1n), "g"), R.idx(r)),
        "; /* ", const_of(all, R.src0(r)), " */"])
      Wk{List.append(&2, String, Wk.names(acc), [nm]), List.append(&2, String, Wk.body(acc), (List.append(&2, String, Nil{},
                [emit(Wk.depth(acc), String.concat(["var ", nm, " = ", txt]))]))), (Wk.bufs(acc)), (Wk.c(acc)), Wk.nm(acc), Wk.depth(acc)}
    case O.OpsINDEX{}:
      Wk{List.append(&2, String, Wk.names(acc), [(String.concat([tx(all, Wk.names(acc), R.src0(r)), "[",
                tx(all, Wk.names(acc), Maybe.default(&2, U32, List.get(&2, U32, R.srcs(r), 1n), 0)), "]"]))]), List.append(&2, String, Wk.body(acc), (Nil{})), (Wk.bufs(acc)), (Wk.c(acc)), Wk.nm(acc), Wk.depth(acc)}
    case O.OpsCAST{}:
      +ix = pfx_ix(op)
      +nm = String.concat([pfx(ix), U32.show(Maybe.default(&2, U32, List.get(&2, U32, (Wk.c(acc)), U32.to_nat(ix)), 0))])
      +txt = tx(all, Wk.names(acc), R.src0(r))
      +inl = Bool.and(Bool.pick(Bool, Bool.pick(Bool, O.eq_op((R.op(R.at(all, R.src0(r)))), O.OpsCONST{}), True{}, False{}), True{}, False{}),
        Bool.pick(Bool, U32.is_eq(R.numel(r), 1), True{}, False{}))
      +keep = Bool.pick(Bool, U32.is_eq(uses(all, i), 1), True{}, False{})
      +take = Bool.or(inl, Bool.and(Bool.pick(Bool, inl, True{}, keep), Bool.not(inl)))
      Wk{List.append(&2, String, Wk.names(acc), [(Bool.pick(String, take, txt, nm))]), List.append(&2, String, Wk.body(acc), (Bool.pick(List<&2, String>, take, Nil{},
                  List.append(&2, String, Nil{},
                    [emit(Wk.depth(acc), String.concat(["var ", nm, " = ", txt, ";"]))])))), (Wk.bufs(acc)), (Bool.pick(List<&2, U32>, inl, (Wk.c(acc)), List.set(&2, U32, (Wk.c(acc)), U32.to_nat(ix), U32.add(Maybe.default(&2, U32, List.get(&2, U32, (Wk.c(acc)), U32.to_nat(ix)), 0), 1)))), Wk.nm(acc), Wk.depth(acc)}
    case O.OpsLOAD{}:
      +ix = pfx_ix(op)
      +nm = String.concat([pfx(ix), U32.show(Maybe.default(&2, U32, List.get(&2, U32, (Wk.c(acc)), U32.to_nat(ix)), 0))])
      +txt = W.render_load(tx(all, Wk.names(acc), R.src0(r)), R.numel(r), R.dt(r), R.addr(r))
      +reg = Bool.pick(Bool, is_reg(R.addr(R.at(all, R.src0(r)))), True{}, False{})
      +inl = Bool.and(reg, Bool.pick(Bool, U32.is_eq(uses(all, i), 1), True{}, False{}))
      Wk{List.append(&2, String, Wk.names(acc), [(Bool.pick(String, inl, txt, nm))]), List.append(&2, String, Wk.body(acc), (Bool.pick(List<&2, String>, inl, Nil{},
                  List.append(&2, String, Nil{},
                    [emit(Wk.depth(acc), String.concat(["var ", nm, " = ", txt, ";"]))])))), (Wk.bufs(acc)), (Bool.pick(List<&2, U32>, inl, (Wk.c(acc)), List.set(&2, U32, (Wk.c(acc)), U32.to_nat(ix), U32.add(Maybe.default(&2, U32, List.get(&2, U32, (Wk.c(acc)), U32.to_nat(ix)), 0), 1)))), Wk.nm(acc), Wk.depth(acc)}
    case O.OpsSTORE{}:
      Wk{List.append(&2, String, Wk.names(acc), [("")]), List.append(&2, String, Wk.body(acc), (List.append(&2, String, Nil{}, [emit(Wk.depth(acc),
                String.concat([tx(all, Wk.names(acc), R.src0(r)), " = ",
                  tx(all, Wk.names(acc), Maybe.default(&2, U32, List.get(&2, U32, R.srcs(r), 1n), 0)), ";"]))]))), (Wk.bufs(acc)), (Wk.c(acc)), Wk.nm(acc), Wk.depth(acc)}
    case O.OpsAFTER{}: Wk{List.append(&2, String, Wk.names(acc), [(tx(all, Wk.names(acc), R.src0(r)))]), List.append(&2, String, Wk.body(acc), (Nil{})), (Wk.bufs(acc)), (Wk.c(acc)), Wk.nm(acc), Wk.depth(acc)}
    case O.OpsBUFFER{}:
      +bix = pfx_ix(op)
      +bnm = String.concat([pfx(bix), U32.show(Maybe.default(&2, U32, List.get(&2, U32, (Wk.c(acc)), U32.to_nat(bix)), 0))])
      Wk{List.append(&2, String, Wk.names(acc), [bnm]), List.append(&2, String, Wk.body(acc), (List.append(&2, String, Nil{}, [emit(Wk.depth(acc),
                W.sr_buffer(op, bnm, R.numel(r), R.dt(r), R.addr(r)))]))), (Wk.bufs(acc)), (List.set(&2, U32, (Wk.c(acc)), U32.to_nat(bix), U32.add(Maybe.default(&2, U32, List.get(&2, U32, (Wk.c(acc)), U32.to_nat(bix)), 0), 1))), Wk.nm(acc), Wk.depth(acc)}
    case O.OpsIF{}:
      # cstyle.py:20 -- `f"if ({ctx[x.src[0]]}) {{"`, at the CURRENT depth, then one deeper
      +fix = pfx_ix(op)
      +fnm = String.concat([pfx(fix), U32.show(Maybe.default(&2, U32, List.get(&2, U32, (Wk.c(acc)), U32.to_nat(fix)), 0))])
      wk.open(fnm, emit(Wk.depth(acc), String.concat(["if (",
        tx(all, Wk.names(acc), R.src0(r)), ") {"])), List.set(&2, U32, (Wk.c(acc)), U32.to_nat(fix), U32.add(Maybe.default(&2, U32, List.get(&2, U32, (Wk.c(acc)), U32.to_nat(fix)), 0), 1)), acc)
    case O.OpsEND{}: wk.close(acc)
    case O.OpsENDIF{}: wk.close(acc)
    case O.OpsBACKEDGE{}: wk.close(acc)
    case O.OpsRANGE{}:
      +rnm = String.concat([axis_letter(R.str(r)), "idx", CS.range_str(R.shape(r))])
      wk.open(rnm, emit(Wk.depth(acc), String.concat(["for (var ", rnm, " = 0; ", rnm, " < ",
        tx(all, Wk.names(acc), R.src0(r)), "; ", rnm, "++) {"])), Wk.c(acc), acc)
    case O.OpsBITCAST{}:
      # cstyle.py:269's `string_rewrite` CONSULTS SIX RULES FOR A BITCAST, and
      +bix = pfx_ix(op)
      +bnm = String.concat([pfx(bix), U32.show(Maybe.default(&2, U32, List.get(&2, U32, (Wk.c(acc)), U32.to_nat(bix)), 0))])
      +s0 = R.at(all, R.src0(r))
      +btxt = bit_text(W.sr_pick_bitcast(R.dt(r), R.dt(s0)), op, R.dt(r), R.dt(s0),
        tx(all, Wk.names(acc), R.src0(r)))
      +binl = Bool.pick(Bool, U32.is_eq(uses(all, i), 1), True{}, False{})
      Wk{List.append(&2, String, Wk.names(acc), [(Bool.pick(String, binl, btxt, bnm))]), List.append(&2, String, Wk.body(acc), (Bool.pick(List<&2, String>, binl, Nil{},
                  List.append(&2, String, Nil{},
                    [emit(Wk.depth(acc), String.concat(["var ", bnm, " = ", btxt, ";"]))])))), (Wk.bufs(acc)), (Bool.pick(List<&2, U32>, binl, (Wk.c(acc)), List.set(&2, U32, (Wk.c(acc)), U32.to_nat(bix), U32.add(Maybe.default(&2, U32, List.get(&2, U32, (Wk.c(acc)), U32.to_nat(bix)), 0), 1)))), Wk.nm(acc), Wk.depth(acc)}
    case op2:
      +ix = pfx_ix(op2)
      +nm = String.concat([pfx(ix), U32.show(Maybe.default(&2, U32, List.get(&2, U32, (Wk.c(acc)), U32.to_nat(ix)), 0))])
      +txt = W.code_for_op.of(op2, tx(all, Wk.names(acc), R.src0(r)),
        tx(all, Wk.names(acc), Maybe.default(&2, U32, List.get(&2, U32, R.srcs(r), 1n), 0)),
        tx(all, Wk.names(acc), Maybe.default(&2, U32, List.get(&2, U32, R.srcs(r), 2n), 0)))
      # `{Ops.STACK, *(GroupOp.ALU - {Ops.WHERE}), Ops.CAST, Ops.BITCAST}` (cstyle.py:253), and
      +inl = Bool.and(Bool.pick(Bool, U32.is_eq(uses(all, i), 1), True{}, False{}),
        Bool.not(Bool.pick(Bool, O.eq_op((op2), O.OpsWHERE{}), True{}, False{})))
      Wk{List.append(&2, String, Wk.names(acc), [(Bool.pick(String, inl, txt, nm))]), List.append(&2, String, Wk.body(acc), (Bool.pick(List<&2, String>, inl, Nil{},
                  List.append(&2, String, Nil{},
                    [emit(Wk.depth(acc), String.concat(["var ", nm, " = ", txt, ";"]))])))), (Wk.bufs(acc)), (Bool.pick(List<&2, U32>, inl, (Wk.c(acc)), List.set(&2, U32, (Wk.c(acc)), U32.to_nat(ix), U32.add(Maybe.default(&2, U32, List.get(&2, U32, (Wk.c(acc)), U32.to_nat(ix)), 0), 1)))), Wk.nm(acc), Wk.depth(acc)}

def walk.go(+rs: List<&2, R>, +all: List<&2, R>, +i: U32, acc: Wk) -> Wk:
  match rs:
    case Nil{}: acc
    case h <> t: walk.go(t, all, U32.add(i, 1), walk.one(R.op(h), h, all, U32.add(i, 1), acc))

def walk(+rs: List<&2, R>) -> Wk: walk.go(rs, rs, 0, Wk{Nil{}, Nil{}, Nil{}, List.replicate(U32, 6n, 0), "test", 1n})
