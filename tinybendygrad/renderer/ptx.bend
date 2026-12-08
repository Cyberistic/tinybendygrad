# ptx.bend -- tinygrad/renderer/ptx.py: `render`'s NAMING WALK, ptx.py:171-229

# `ssa` COUNTER (ptx.py:180-183), the per-op register assignment (ptx.py:185-221),

import Base
import ./tc_ptx.bend as P
import ./tc.bend as T
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O

# THE STATE. `r` is `dict[UOp, str | list[str]]` (ptx.py:176), `c` is a

type Rg is Data:
  Rg{is_list: Bool, parts: List<&2, String>}
def Rg.p(r: Rg) -> List<&2, String>:
  match r:
    case Rg{is_list, parts}: parts

def rgl.of(+r: Rg) -> String:
  Rg{is_list, parts} = r
  Bool.pick(String, is_list, String.concat(["{", String.join(parts, ", "), "}"]),
    Maybe.default(&2, String, List.get(&2, String, parts, 0n), ""))

type Cnt is Data:
  Cnt{key: String, ty: String, n: U32}
def Cnt.n(+c: Cnt) -> U32:
  match c:
    case Cnt{key, ty, n}: n
def Cnt.key(+c: Cnt) -> String:
  match c:
    case Cnt{key, ty, n}: key
def Cnt.ty(+c: Cnt) -> String:
  match c:
    case Cnt{key, ty, n}: ty

# ptx.py:204 has fired -- which also STOPS the walk, because in CPython the
type Wal is Data:
  Wal{r: List<&2, Rg>, c: List<&2, Cnt>, kern: List<&2, String>, nm: String, ref: String}
def Wal.r(w: Wal) -> List<&2, Rg>:
  match w:
    case Wal{r, c, kern, nm, ref}: r
def Wal.c(w: Wal) -> List<&2, Cnt>:
  match w:
    case Wal{r, c, kern, nm, ref}: c
def Wal.kern(w: Wal) -> List<&2, String>:
  match w:
    case Wal{r, c, kern, nm, ref}: kern
def Wal.nm(w: Wal) -> String:
  match w:
    case Wal{r, c, kern, nm, ref}: nm
def Wal.ref(w: Wal) -> String:
  match w:
    case Wal{r, c, kern, nm, ref}: ref
def Wal.rset(+w: Wal, +rs: List<&2, Rg>) -> Wal: Wal{rs, Wal.c(w), Wal.kern(w), Wal.nm(w), Wal.ref(w)}

def Wal.rput(+w: Wal, r: Rg) -> Wal: Wal.rset(w, List.append(&2, Rg, Wal.r(w), [r]))
def Wal.cset(+w: Wal, +cs: List<&2, Cnt>) -> Wal: Wal{Wal.r(w), cs, Wal.kern(w), Wal.nm(w), Wal.ref(w)}
def Wal.kset(+w: Wal, +ks: List<&2, String>) -> Wal: Wal{Wal.r(w), Wal.c(w), ks, Wal.nm(w), Wal.ref(w)}
def Wal.nset(+w: Wal, n: String) -> Wal: Wal{Wal.r(w), Wal.c(w), Wal.kern(w), n, Wal.ref(w)}
def Wal.refset(+w: Wal, s: String) -> Wal: Wal{Wal.r(w), Wal.c(w), Wal.kern(w), Wal.nm(w), s}

def wal0() -> Wal: Wal{Nil{}, Nil{}, Nil{}, "test", ""}

# `src[1].src[0].val` (ptx.py:205) and `idx_ok` is ptx.py:203's CONST-of-CAST guard.
type Wk is Data:
  Wk{op: O.Op, dt: S.Dt, addr: S.Addr, nmn: U32, nm: String, refs: List<&2, U32>, idx: U32, idx_ok: Bool}
def Wk.op(w: Wk) -> O.Op:
  match w:
    case Wk{op, dt, addr, nmn, nm, refs, idx, idx_ok}: op
def Wk.addr(w: Wk) -> S.Addr:
  match w:
    case Wk{op, dt, addr, nmn, nm, refs, idx, idx_ok}: addr
def Wk.nm(w: Wk) -> String:
  match w:
    case Wk{op, dt, addr, nmn, nm, refs, idx, idx_ok}: nm
def Wk.refs(w: Wk) -> List<&2, U32>:
  match w:
    case Wk{op, dt, addr, nmn, nm, refs, idx, idx_ok}: refs
def Wk.idx_ok(w: Wk) -> Bool:
  match w:
    case Wk{op, dt, addr, nmn, nm, refs, idx, idx_ok}: idx_ok

# `ssa` -- ptx.py:180-183, the whole of it:
def Cnt.is(c: Cnt, key: String) -> Bool: String.eq(Cnt.key(c), key)

def cnt_n(+cs: List<&2, Cnt>, +key: String) -> U32:
  match cs:
    case Nil{}        : 0
    case c <> +t      : Bool.pick(U32, Cnt.is(c, key), Cnt.n(c), cnt_n(t, key))

def cnt_bump(+cs: List<&2, Cnt>, +key: String, +ty: String, +k: U32) -> List<&2, Cnt>:
  match cs:
    case Nil{}   : [Cnt{key, ty, k}]
    case c <> +t :
      +rest = cnt_bump(t, key, ty, k)
      Bool.pick(List<&2, Cnt>, Cnt.is(c, key),
        List.append(&2, Cnt, [Cnt{key, ty, U32.add(Cnt.n(c), k)}], t),
        List.append(&2, Cnt, [c], rest))

type Ssa2 is Data:
  Ssa2{c: List<&2, Cnt>, ps: List<&2, String>}
def Ssa2.c(s: Ssa2) -> List<&2, Cnt>:
  match s:
    case Ssa2{c, ps}: c
def Ssa2.ps(s: Ssa2) -> List<&2, String>:
  match s:
    case Ssa2{c, ps}: ps

def ssa_many.ago(k: Nat, +n: U32, +c: List<&2, Cnt>, +key: String) -> Ssa2:
  match k:
    case 0n    : Ssa2{c, Nil{}}
    case 1n+fm :
      +rest = ssa_many.ago(fm, U32.add(n, 1), c, key)
      Ssa2{Ssa2.c(rest), List.append(&2, String, [String.concat(["%", (key), U32.show((n))])], Ssa2.ps(rest))}

# the bump is `k`, not one. measured: ptx.py:199 and 209 call `ssa` once per
def ssa_many(+cs: List<&2, Cnt>, +key: String, +ty: String, +k: U32) -> Ssa2:
  Bool.pick(Ssa2, U32.is_eq(k, 0), Ssa2{cs, Nil{}},
    ssa_many.ago(U32.to_nat(k), cnt_n(cs, key), cnt_bump(cs, key, ty, k), key))

# THE TABLE IS IN `.agents/slop/tables/renderer-ptx-339.md` -- THE PREFIX TABLE -- ptx.py:217-219, plus ptx.py:198-209's three allocating

type Pf is Data:
  Pf{has: Bool, prefix: String, ty: String, k: U32, lst: Bool}
def Pf.has(p: Pf) -> Bool:
  match p:
    case Pf{has, prefix, ty, k, lst}: has
def Pf.lst(p: Pf) -> Bool:
  match p:
    case Pf{has, prefix, ty, k, lst}: lst

def no_pf() -> Pf: Pf{False{}, "", "", 0, False{}}
def pf1(p: String, ty: String, k: U32, l: Bool) -> Pf: Pf{True{}, p, ty, k, l}

# CONSUMED, not re-derived: the twelve-arm `types` table is tc_ptx.bend's.
def pf.ty_of(+ty: String, +dt: S.Dt) -> String: Bool.pick(String, String.is_empty(ty), P.types_of(dt), ty)

def is_op(+op: O.Op, +o2: O.Op) -> Bool: O.eq_op(op, o2)
def is_idx(+op: O.Op) -> Bool: Bool.or(is_op(op, O.OpsINDEX{}), is_op(op, O.OpsSHRINK{}))
def is_reg(+op: O.Op, +addr: S.Addr) -> Bool: Bool.and(is_op(op, O.OpsBUFFER{}), O.eq_addr(addr, S.AReg{}))
def is_global(+addr: S.Addr) -> Bool: O.eq_addr(addr, S.AGlobal{})
# ptx.py:201 -- `u.src[0].addrspace in (AddrSpace.REG, AddrSpace.ALU)`. ALU IS
def on_regsrc(+op: O.Op, +addr: S.Addr) -> Bool:
  Bool.and(Bool.or(is_idx(op), is_op(op, O.OpsLOAD{})),
    Bool.or(O.eq_addr(addr, S.AReg{}), O.eq_addr(addr, S.Aalu{})))

# ptx.py:220 -- `if u.op is Ops.RANGE and u.dtype == dtypes.void: prefix = None`.
def pf.rng(+dt: S.Dt) -> Pf: Bool.pick(Pf, O.eq_dt(dt, S.void()), no_pf(), pf1("ridx", pf.ty_of("", dt), 1, False{}))

def pf.of(+op: O.Op, +dt: S.Dt, +addr: S.Addr, +nmn: U32) -> Pf:
  Bool.pick(Pf, is_reg(op, addr), pf1("reg", pf.ty_of("", dt), nmn, True{}),
  Bool.pick(Pf, is_op(op, O.OpsLOAD{}), pf1("val", pf.ty_of("", dt), nmn, U32.is_gt(nmn, 1)),
  Bool.pick(Pf, is_op(op, O.OpsCAST{}), pf1("cast", pf.ty_of("", dt), 1, False{}),
  Bool.pick(Pf, is_op(op, O.OpsBITCAST{}), pf1("cast", pf.ty_of("", dt), 1, False{}),
  Bool.pick(Pf, is_op(op, O.OpsEND{}), pf1("pred", "pred", 1, False{}),
  Bool.pick(Pf, is_op(op, O.OpsBUFFER{}), pf1("local", "u64", 1, False{}),
  Bool.pick(Pf, is_idx(op), pf1("bidx", "u64", 1, False{}),
  Bool.pick(Pf, is_op(op, O.OpsPARAM{}), pf1("dat", Bool.pick(String, is_global(addr), "u64", pf.ty_of("", dt)), 1, False{}),
  Bool.pick(Pf, is_op(op, O.OpsRANGE{}), pf.rng(dt),
  Bool.pick(Pf, O.GroupOp.alu(op), pf1("alu", pf.ty_of("", dt), 1, False{}),
  no_pf()))))))))))

# THE ARM SELECTOR. ptx.py:186-221 is a chain of `if`s whose ORDER is

# empty. A_REG and A_ALLOC are ONE tag because `pf.of` already folded ptx.py:198
def A_ALIAS() -> U32: 2
def A_ALLOC() -> U32: 7

# ptx.py:203-205. `LOAD` copies the whole register; `INDEX`/`SHRINK` SUBSCRIPT
def arm.regsrc(+op: O.Op, idx_ok: Bool) -> U32:
  Bool.pick(U32, is_op(op, O.OpsLOAD{}), A_ALIAS(),
  Bool.pick(U32, idx_ok, 4, 5))

def arm.of(+op: O.Op, +addr: S.Addr, idx_ok: Bool) -> U32:
  Bool.pick(U32, List.contains(~O.Op, O.eq_op, ([O.OpsNOOP{}, O.OpsCONST{}]), (op)), 0,
  Bool.pick(U32, is_op(op, O.OpsSINK{}), 1,
  Bool.pick(U32, is_op(op, O.OpsAFTER{}), A_ALIAS(),
  Bool.pick(U32, is_op(op, O.OpsSTACK{}), 3,
  Bool.pick(U32, is_reg(op, addr), A_ALLOC(),
  Bool.pick(U32, on_regsrc(op, addr), arm.regsrc(op, idx_ok),
  Bool.pick(U32, is_op(op, O.OpsSPECIAL{}), 6,
  A_ALLOC())))))))

def none_rg() -> Rg: Rg{False{}, Nil{}}
def rg_at.maybe(m: Maybe<&2, Rg>) -> Rg:
  match m:
    case Some{r}: r
    case None{}  : Rg{False{}, Nil{}}

def rg_at(w: Wal, +i: U32) -> Rg: rg_at.maybe(List.get(&2, Rg, Wal.r(w), U32.to_nat(i)))

# ptx.py:196 -- `[cast(str, r[x]) for x in u.src]`. `cast` is `typing.cast`, a
def st_walk(+rs: List<&2, Rg>, +ii: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match ii:
    case Nil{}   : acc
    case i <> +t :
      +rest = st_walk(rs, t, acc)
      List.append(&2, String, Rg.p(rg_at.maybe(List.get(&2, Rg, rs, U32.to_nat(i)))), rest)

# ptx.py:205 -- `r[u.src[0]][u.src[1].src[0].val]`, a SUBSCRIPT and so always a
def rg_pick.pick(m: Maybe<&2, String>) -> Rg:
  match m:
    case Some{x}: Rg{False{}, [x]}
    case None{}  : Rg{False{}, Nil{}}

# ptx.py:190 (`r[u] = self.r[u.src[0]]`) and ptx.py:205 (`r[u.src[0]][u.src[1].src[0].val]`)
def rg_src0(+s: Wk) -> U32: Maybe.default(&2, U32, List.get(&2, U32, Wk.refs(s), 0n), 0)

def rg_alias(w: Wal, +s: Wk) -> Rg: rg_at(w, rg_src0(s))

def rg_pick(w: Wal, +s: Wk) -> Rg:
  Wk{_, _, _, _, _, _, idx, _} = s
  rg_pick.pick(List.get(&2, String, Rg.p(rg_alias(w, s)), U32.to_nat(idx)))

# `to_function_name` -- helpers.py:157, reached from ptx.py:193 through
def fn_kp(+c: U32) -> Bool:
  Bool.or(Bool.or(Bool.and(U32.is_ge(c, 48), U32.is_le(c, 57)),
      Bool.and(U32.is_ge(c, 65), U32.is_le(c, 90))),
    Bool.or(Bool.and(U32.is_ge(c, 97), U32.is_le(c, 122)), U32.is_eq(c, 95)))

def fn_name.go(+cs: List<&2, Char>, +acc: String) -> String:
  match cs:
    case Nil{}    : acc
    case c <> +t  : fn_name.go(t, String.concat([acc, Bool.pick(String, fn_kp(Char.to_u32(c)),
      String.from_list([c]), String.concat([P.hex1(U32.shrn(Char.to_u32(c), 4n)), P.hex1(Char.to_u32(c))]))]))

def fn_name(+s: String) -> String: fn_name.go(String.to_list(s), "")

# ptx.py:207 and 228 -- `r[u] = "%" + u.arg`, and the `.reg .u32` line is
def wk_spec.go(+w: Wal, +line: String, +reg: String) -> Wal:
  Wal{_, _, kern, _, _} = w
  Wal.rput(Wal.kset(w, List.append(&2, String, [P.fmt(line)], kern)), Rg{False{}, [reg]})

def wk_spec(+w: Wal, +s: Wk) -> Wal:
  Wk{_, _, _, _, nm, _, _, _} = s
  wk_spec.go(w, String.concat([".reg .u32 %", nm, ";"]), String.concat(["%", nm]))

# ptx.py:185 and 192-193 -- `name` starts at "test" and a SINK carrying an arg
def wk_name(+w: Wal, +s: Wk) -> Wal: Bool.pick(Wal, is_op(Wk.op(s), O.OpsSINK{}), Wal.nset(w, fn_name(Wk.nm(s))), w)

# ptx.py:221 -- `if prefix: r[u] = ssa(prefix, u, dtype)`, and ptx.py:198-209's
def wk_alloc.go(+p: Pf, +w: Wal, +s: Wk) -> Wal:
  match p:
    case Pf{has, prefix, ty, k, lst}:
      +s2 = ssa_many(Wal.c(w), String.concat([(prefix), "_", (ty), "_"]), ty, k)
      Bool.pick(Wal, Pf.has(p), Wal.rput(Wal.cset(w, Ssa2.c(s2)), Rg{Pf.lst(p), Ssa2.ps(s2)}),
        Wal.rput(w, none_rg()))

def wk_alloc(+w: Wal, +s: Wk) -> Wal:
  Wk{op, dt, addr, nmn, _, _, _, _} = s
  wk_alloc.go(pf.of(op, dt, addr, nmn), w, s)

def wk1.go(+a: U32, +w: Wal, +s: Wk) -> Wal:
  match a:
    case 0: Wal.rput(w, none_rg())
    case 1: Wal.rput(wk_name(w, s), none_rg())
    case 2: Wal.rput(w, rg_alias(w, s))
    case 3: Wal.rput(w, Rg{True{}, st_walk(Wal.r((w)), Wk.refs((s)), Nil{})})
    case 4: Wal.rput(w, rg_pick(w, s))
    case 5: Wal.rput(Wal.refset(w, O.Ops.name.of(Wk.op(s))), none_rg())
    case 6: wk_spec(w, s)
    case _: wk_alloc(w, s)

def wk1(+w: Wal, +s: Wk) -> Wal: wk1.go(arm.of(Wk.op(s), Wk.addr(s), Wk.idx_ok(s)), w, s)

# ptx.py:204 -- the raise ENDS `render`, so the walk STOPS. `Bool.pick` is
def wk_all(+ss: List<&2, Wk>, w: Wal) -> Wal:
  match ss:
    case Nil{}   : w
    case s <> +t :
      +n1 = wk1(w, s)
      Bool.pick(Wal, String.is_empty(Wal.ref(n1)), wk_all(t, n1), n1)

# THE `.reg` BLOCK. ptx.py:229 hands `render_kernel` `c.items()` and ptx.py:165 prints

def reg_line(+key: String, +ty: String, +n: U32) -> String:
  P.fmt(String.concat([".reg .", ty, " %", key, "<", U32.show(n), ">;"]))

def reg_go(+cs: List<&2, Cnt>, +acc: List<&2, String>) -> List<&2, String>:
  match cs:
    case Nil{}   : acc
    case c <> +t : reg_go(t, List.append(&2, String, acc, [reg_line(Cnt.key(c), Cnt.ty(c), Cnt.n(c))]))

def reg_block(+w: Wal) -> List<&2, String>:
  Wal{_, c, kern, _, _} = w
  List.concat(&2, String, [reg_go(c, Nil{}), kern])

# THE GATE ROWS.

type Wt is Data:
  Wt{nm: String, want: String}

# the computed side, one entry per row -- a list, not one concatenated string,
def r_go.put(+r: Rg, i: U32, +s: Wk) -> List<&2, String>:
  Bool.pick(List<&2, String>, Bool.not(List.is_empty(&2, String, Rg.p((r)))), [rgl.of(r)], Nil{})

def r_go(+ss: List<&2, Wk>, +rs: List<&2, Rg>, +i: U32, acc: List<&2, String>) -> List<&2, String>:
  match ss:
    case Nil{}   : acc
    case s <> +t :
      +rest = r_go(t, rs, U32.add(i, 1), acc)
      List.append(&2, String, r_go.put(Maybe.default(&2, Rg, List.get(&2, Rg, rs, U32.to_nat(i)), none_rg()), i, s), rest)

def reg_lines(+ls: List<&2, String>, +i: U32, acc: List<&2, String>) -> List<&2, String>:
  match ls:
    case Nil{}   : acc
    case l <> +t :
      +rest = reg_lines(t, U32.add(i, 1), acc)
      List.append(&2, String, [P.esc(l)], rest)

# non-empty only when ptx.py:204 fired, and then NOTHING ELSE is produced -- the
def zip1(+g: String, +nm: String, +w: Wt) -> String:
  Wt{nm, want} = w
  T.r(String.concat([nm, nm]), g, want)

def zip.over(+gs: List<&2, String>, +nm: String, +i: U32) -> String:
  match gs:
    case Nil{}   : ""
    case g <> +r : String.concat([T.r(String.concat([nm, ".EXTRA[", U32.show(i), "]"]), g, "<no row>"),
                                 zip.over(r, nm, U32.add(i, 1))])

def dropn(+xs: List<&2, String>, +n: U32) -> List<&2, String>:
  match xs:
    case Nil{}    : Nil{}
    case _ <> +r : Bool.pick(List<&2, String>, U32.is_eq(n, 0), r, dropn(r, U32.sub(n, 1)))

def zip.of(+nm: String, +ws: List<&2, Wt>, +gs: List<&2, String>, +i: U32) -> String:
  match ws:
    case Nil{}   : zip.over(dropn(gs, i), nm, i)
    case w <> +t : String.concat([zip1(Maybe.default(&2, String,
                     List.get(&2, String, gs, U32.to_nat(i)), "<none>"), nm, w),
                     zip.of(nm, t, gs, U32.add(i, 1))])

# ==== BEGIN GENERATED FIXTURES
# ==== END GENERATED FIXTURES

# (ptx.py:83), which this file does not port. The honest record: `arm.of`'s skip
