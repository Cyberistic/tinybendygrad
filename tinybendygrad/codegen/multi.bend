# the one wall that cuts across every line: `UOp._min_max` (ops.py:1094), which `int(rng.vmax)+1`

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F


type Cfg is Data:
  Cfg{late: Bool, cast: Bool}

def Cfg.late(c: Cfg) -> Bool:
  match c:
    case Cfg{late, cast}: late

def Cfg.cast(c: Cfg) -> Bool:
  match c:
    case Cfg{late, cast}: cast

# `Sh` is ONE `(axis, RANGE)` pair of `multi.sharding` (ops.py:707), with the
type Sh is Data:
  Sh{ax: U32, n: U32}

def Sh.ax(s: Sh) -> U32:
  match s:
    case Sh{ax, n}: ax

def Sh.n(s: Sh) -> U32:
  match s:
    case Sh{ax, n}: n

type Nd is Data:
  Nd{op: O.Op, ax: U32, has_ax: Bool, sc: Bool, sh: List<&2, Sh>}

def Nd.op(n: Nd) -> O.Op:
  match n:
    case Nd{op, ax, has_ax, sc, sh}: op

def Nd.ax(n: Nd) -> U32:
  match n:
    case Nd{op, ax, has_ax, sc, sh}: ax

def Nd.has_ax(n: Nd) -> Bool:
  match n:
    case Nd{op, ax, has_ax, sc, sh}: has_ax

def Nd.sc(n: Nd) -> Bool:
  match n:
    case Nd{op, ax, has_ax, sc, sh}: sc

def Nd.sh(n: Nd) -> List<&2, Sh>:
  match n:
    case Nd{op, ax, has_ax, sc, sh}: sh

def mu_c_late() -> Cfg: Cfg{False{}, True{}}
def mu_c_early() -> Cfg: Cfg{True{}, True{}}
def mu_c_nocast() -> Cfg: Cfg{True{}, False{}}

# THE SHARD COUNT -- `int(rng.vmax)+1`, and `UOp._min_max` (ops.py:1104) is the wall. The
def mu_sym_count() -> U32: 0

# `a CONST uop's val` -- ops.py:1144. `O.APy` is Python's `arg.val`, and
def mu_const_int.go(a: O.Arg) -> U32:
  match a:
    case O.APy{O.CInt{i}}: H.lo32(i)
    case _: mu_sym_count()

def mu_const_int(ar: O.Arena, +self: U32) -> U32:
  mu_const_int.go(O.Node.arg(O.Arena.node(ar, self)))

def mu_count.is(ok: Bool, v: U32) -> U32:
  match ok:
    case True{}: v
    case False{}: mu_sym_count()

def mu_count(+ar: O.Arena, +rng: U32) -> U32:
  mu_count.is(Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, rng)), O.OpsRANGE{}), Bool.not(U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, rng))))))),
              mu_const_int(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, rng)), U32.to_nat(0)), 0)))

# THE SHARDING -- `UOp.sharding` (ops.py:707), which is two lines:
def mu_axes.go(a: O.Arg) -> List<&2, U32>:
  match a:
    case O.ATuple{ys}: ys
    case _: Nil{}

def mu_axes(ar: O.Arena, +self: U32) -> List<&2, U32>:
  mu_axes.go(O.Node.arg(O.Arena.node(ar, self)))

def mu_counts.acc(+ar: O.Arena, rs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match rs:
    case Nil{}: acc
    case r <> t: mu_counts.acc(ar, t, List.append(&2, U32, acc, [mu_count(ar, r)]))

def mu_counts(+ar: O.Arena, +self: U32) -> List<&2, U32>:
  mu_counts.acc(ar, O.Arena.src_from(ar, self, 1), Nil{})

def mu_shard.go(axs: List<&2, U32>, ns: List<&2, U32>, acc: List<&2, Sh>) -> List<&2, Sh>:
  match axs ns:
    case a <> at n <> nt: mu_shard.go(at, nt, List.append(&2, Sh, acc, [Sh{a, n}]))
    case _ _: acc

# `if self.op is Ops.UNSHARD else ()` -- the outer guard of ops.py:706, and it is
def mu_shard.zip.go(unsh: Bool, +ar: O.Arena, +self: U32) -> List<&2, Sh>:
  match unsh:
    case True{}: mu_shard.go(mu_axes(ar, self), mu_counts(ar, self), Nil{})
    case False{}: Nil{}

def mu_shard.zip(+ar: O.Arena, +self: U32) -> List<&2, Sh>:
  mu_shard.zip.go(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsUNSHARD{}), ar, self)

# (`len(multi.sharding) != 1`, multi.py:176), so a sharding that lost an axis
def mu_nshard(sh: List<&2, Sh>) -> Nat:
  List.length(&2, Sh, sh)

def mu_head32(m: Maybe<&2, U32>) -> U32:
  Maybe.default(&2, U32, m, 0)

# `UOp.axis` (ops.py:717-726) on the two ops multi.py reads it on:
def mu_axis.go(ok: Bool, v: U32) -> Maybe<&2, U32>:
  match ok:
    case True{}: Some{v}
    case False{}: None{}

def mu_axis(+ar: O.Arena, +self: U32) -> Maybe<&2, U32>:
  mu_axis.go(Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsUNSHARD{}),
                      U32.is_eq(U32.from_nat(mu_nshard(mu_shard.zip(ar, self))), 1)),
             mu_head32(List.head(&2, U32, mu_axes(ar, self))))

def mu_axis_is(a: Maybe<&2, U32>, w: U32) -> Bool:
  match a:
    case Some{v}: U32.is_eq(v, w)
    case _: False{}

def mu_has_axis(a: Maybe<&2, U32>) -> Bool:
  match a:
    case Some{v}: True{}
    case _: False{}

# THE TABLES. `PatternMatcher.__add__` (ops.py:1603) is
def mu_alu_ops() -> List<&2, O.Op>:
  [O.OpsEXP2{}, O.OpsLOG2{}, O.OpsSIN{}, O.OpsSQRT{}, O.OpsRECIP{}, O.OpsNEG{}, O.OpsTRUNC{},
   O.OpsADD{}, O.OpsMUL{}, O.OpsSHL{}, O.OpsSHR{}, O.OpsTRUNCDIV{}, O.OpsMAX{}, O.OpsTRUNCMOD{}, O.OpsCMPLT{},
   O.OpsCMPNE{}, O.OpsCMPEQ{}, O.OpsXOR{}, O.OpsOR{}, O.OpsAND{}, O.OpsTHREEFRY{}, O.OpsSUB{},
   O.OpsFDIV{}, O.OpsPOW{}, O.OpsDIV{}, O.OpsMOD{}, O.OpsWHERE{}, O.OpsMULACC{}]

# (`UPat(GroupOp.Movement, src=(UPat.var("s"),), name="v")`, multi.py:41).
def mu_move_ops() -> List<&2, O.Op>:
  [O.OpsSHRINK{}, O.OpsRESHAPE{}, O.OpsPERMUTE{}, O.OpsEXPAND{}, O.OpsPAD{}]

# the FIVE of multi.py:305 -- `(Ops.CAST, Ops.BITCAST, Ops.STAGE, Ops.DETACH,
def mu_pass_ops() -> List<&2, O.Op>:
  [O.OpsCAST{}, O.OpsBITCAST{}, O.OpsSTAGE{}, O.OpsDETACH{}, O.OpsCONTIGUOUS_BACKWARD{}]

# `_early_allreduce` (multi.py:50) -- ONE rule, and its body is
def mu_ea_ops() -> List<&2, O.Op>: [O.OpsALLREDUCE{}]

# THE REJECT SETS, named so a MISSPELLING is a visible one-word change.
def mu_rej_uns() -> List<&2, O.Op>: [O.OpsUNSHARD{}]
def mu_rej_ms() -> List<&2, O.Op>: [O.OpsMSTACK{}]
def mu_rej_su() -> List<&2, O.Op>: [O.OpsSTORE{}, O.OpsUNSHARD{}]
def mu_rej_nil() -> List<&2, O.Op>: Nil{}

# `multi_pm` (multi.py:281-311), NINETEEN own rules, tags 0..18. The line comment

def mu_own() -> List<&2, O.PMEntry>:
  [O.PMEntry{0,  mu_alu_ops(),                       mu_rej_uns()},  # 282  ALU -> alu_multi
   O.PMEntry{1,  [O.OpsREDUCE{}],                     mu_rej_uns()},  # 283  REDUCE(UNSHARD)
   O.PMEntry{2,  [O.OpsRESHAPE{}],                    mu_rej_uns()},  # 284
   O.PMEntry{3,  [O.OpsEXPAND{}],                     mu_rej_uns()},  # 285
   O.PMEntry{4,  [O.OpsPAD{}],                        mu_rej_uns()},  # 286
   O.PMEntry{5,  [O.OpsSHRINK{}],                     mu_rej_uns()},  # 287
   O.PMEntry{6,  [O.OpsPERMUTE{}],                    mu_rej_uns()},  # 288
   O.PMEntry{7,  [O.OpsSTACK{}],                      mu_rej_uns()},  # 290
   O.PMEntry{8,  [O.OpsINDEX{}],                      mu_rej_uns()},  # 291
   O.PMEntry{9, [O.OpsAFTER{}],                      mu_rej_su()},   # 292  AFTER(STORE(UNSHARD,UNSHARD))
   O.PMEntry{10, [O.OpsCOPY{}],                       mu_rej_uns()},  # 294  COPY of a sharded value
   O.PMEntry{11, [O.OpsALLREDUCE{}],                  mu_rej_uns()},  # 295
   O.PMEntry{12, [O.OpsCALL{}],                       mu_rej_nil()},  # 300  CALL -> rewrite_into_function
   O.PMEntry{13, [O.OpsAFTER{}, O.OpsCALL{}],         mu_rej_uns()},  # 301  passthrough_multi
   O.PMEntry{14, [O.OpsCALL{}],                       mu_rej_uns()},  # 303  a void CALL: strip UNSHARD
   O.PMEntry{15, mu_pass_ops(),                       mu_rej_uns()},  # 305  passthrough_multi
   O.PMEntry{16, [O.OpsSTORE{}],                      mu_rej_uns()},  # 308  STORE into a WHOLE dest
   O.PMEntry{17, [O.OpsSTORE{}],                      mu_rej_uns()}]  # 310  STORE into a SHARDED dest

# `replace_allreduce` (multi.py:29-45), SIX rules. Its tags in `multi_pm` are

def mu_ra0() -> O.PMEntry: O.PMEntry{0, [O.OpsCOPY{}],    mu_rej_nil()}   # 31  BROADCAST copy -> MSTACK
def mu_ra1() -> O.PMEntry: O.PMEntry{1, [O.OpsCOPY{}],    mu_rej_nil()}   # 33  multidev -> one: MSELECT 0
def mu_ra2() -> O.PMEntry: O.PMEntry{2, [O.OpsMSELECT{}], mu_rej_ms()}    # 37  MSELECT(MSTACK) -> the piece
def mu_ra3() -> O.PMEntry: O.PMEntry{3, [O.OpsSHRINK{}],  mu_rej_ms()}    # 39  SHRINK(MSTACK) -> move it in
def mu_ra4() -> O.PMEntry: O.PMEntry{4, [O.OpsMSELECT{}], mu_rej_nil()}    # 41  MSELECT before a Movement
def mu_ra5() -> O.PMEntry: O.PMEntry{5, [O.OpsMSELECT{}], mu_rej_nil()}    # 43  MSELECT before an ALU

def mu_ra_base() -> List<&2, O.PMEntry>: [mu_ra0(), mu_ra1(), mu_ra2(), mu_ra3(), mu_ra4(), mu_ra5()]

# `_early_allreduce` (multi.py:47-49) -- ONE rule, tag 0 IN ITS OWN TABLE.
def mu_ea0() -> O.PMEntry: O.PMEntry{0, mu_ea_ops(), mu_rej_nil()}

# THE SHIFT. `_early_allreduce + replace_allreduce` (multi.py:50) puts the
def mu_ra_put(off: U32, +e: O.PMEntry) -> O.PMEntry:
  O.PMEntry{U32.add(O.PMEntry.tag(e), off), O.PMEntry.ops(e), O.PMEntry.rej(e)}

def mu_ra_shift(+off: U32, es: List<&2, O.PMEntry>, acc: List<&2, O.PMEntry>) -> List<&2, O.PMEntry>:
  match es:
    case Nil{}: acc
    case +e <> t: mu_ra_shift(off, t, List.append(&2, O.PMEntry, acc, [mu_ra_put(off, e)]))

def mu_ra_cfg.go(late: Bool, acc: List<&2, O.PMEntry>) -> List<&2, O.PMEntry>:
  match late:
    case True{} : mu_ra_shift(18, mu_ra_base(), acc)
    case False{}: mu_ra_shift(19, mu_ra_base(), List.append(&2, O.PMEntry, acc, [mu_ea0()]))

def mu_ra_cfg(cfg: Cfg) -> List<&2, O.PMEntry>: mu_ra_cfg.go(Cfg.late(cfg), Nil{})

def mu_ra_cfg.of(cfg: Cfg, acc: List<&2, O.PMEntry>) -> List<&2, O.PMEntry>:
  mu_ra_cfg.go(Cfg.late(cfg), acc)

def mu_table(cfg: Cfg) -> List<&2, O.PMEntry>:
  mu_ra_cfg.of(cfg, mu_own())

# concrete. A SYMBOLIC dim is the wall: `ssimplify` (ops.py:518) is not ported

def mu_sym_dim() -> U32: 0

def mu_and2(a: Bool, b: Bool) -> Bool:
  match a:
    case True{} : b
    case False{}: False{}

def mu_or2(a: Bool, b: Bool) -> Bool:
  match a:
    case True{} : True{}
    case False{}: b

def mu_and3(a: Bool, b: Bool, c: Bool) -> Bool:
  mu_and2(a, mu_and2(b, c))

def mu_or3(a: Bool, b: Bool, c: Bool) -> Bool:
  mu_or2(a, mu_or2(b, c))

def mu_pick(cond: Bool, a: U32, b: U32) -> U32:
  match cond:
    case True{} : a
    case False{}: b

def mu_at(xs: List<&2, U32>, i: Nat) -> U32:
  mu_head32(List.get(&2, U32, xs, i))

def mu_len(xs: List<&2, U32>) -> Nat:
  List.length(&2, U32, xs)

# this is `reshape_multi`'s `target` (multi.py:133) and it is a COUNT the gate
def mu_prod(xs: List<&2, U32>) -> U32:
  List.foldl(~&2, ~U32, ~U32, (acc: U32) => (x: U32) => U32.mul(acc, x), xs, 1)

def mu_take.go(n: Nat, xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match n xs:
    case 0n _      : acc
    case 1n+p x <> t: mu_take.go(p, t, List.append(&2, U32, acc, [x]))
    case _ _      : acc

def mu_take(xs: List<&2, U32>, n: Nat) -> List<&2, U32>:
  mu_take.go(n, xs, Nil{})

def mu_prod_upto(xs: List<&2, U32>, n: Nat) -> U32:
  mu_prod(mu_take(xs, n))

def mu_scalar(xs: List<&2, U32>) -> Bool:
  List.is_empty(&2, U32, xs)

# `tuple(x.shape) == tuple(multi.shape)` -- multi.py:264 and :96 and :265. It is
def mu_shape_eq(a: List<&2, U32>, b: List<&2, U32>) -> Bool:
  match a b:
    case x <> xt y <> yt: mu_and2(U32.is_eq(x, y), mu_shape_eq(xt, yt))
    case Nil{} Nil{}: True{}
    case _ _: False{}

# `broadcast_axes` (ops.py:89) -- the out axes that are ADDED or EXPANDED, over
def mu_ones(s: U32) -> Bool:
  U32.is_eq(s, 1)

def mu_not_one(s: U32) -> Bool:
  Bool.not(mu_ones(s))

def mu_range_u32.go(n: Nat, +k: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: mu_range_u32.go(p, U32.add(k, 1), List.append(&2, U32, acc, [k]))

def mu_range_u32(n: Nat) -> List<&2, U32>:
  mu_range_u32.go(n, 0, Nil{})

def mu_exp_keep(s: U32, out: List<&2, U32>, +nleft: U32, +i: Nat) -> Bool:
  Bool.and(mu_ones(s), mu_not_one(mu_at(out, U32.to_nat(U32.add(nleft, U32.from_nat(i))))))

def mu_exp_add(keep: Bool, ax: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match keep:
    case True{} : List.append(&2, U32, acc, [ax])
    case False{}: acc

def mu_exp.go(src: List<&2, U32>, +out: List<&2, U32>, acc: List<&2, U32>,
              +nleft: U32, +i: Nat) -> List<&2, U32>:
  match src:
    case Nil{}: acc
    case s <> t: mu_exp.go(t, out, mu_exp_add(mu_exp_keep(s, out, nleft, i),
                                              U32.add(nleft, U32.from_nat(i)), acc),
                           nleft, Nat.add(i, 1n))

def mu_exp(nleft: U32, src: List<&2, U32>, out: List<&2, U32>) -> List<&2, U32>:
  mu_exp.go(src, out, Nil{}, nleft, 0n)

def mu_baxes.of(ok: Bool, +nleft: U32, +src: List<&2, U32>, +out: List<&2, U32>) -> Maybe<&2, List<&2, U32>>:
  match ok:
    case True{} : Some{List.append(&2, U32, mu_range_u32(U32.to_nat(nleft)), mu_exp(nleft, src, out))}
    case False{}: None{}

def mu_baxes(+src: List<&2, U32>, +out: List<&2, U32>) -> Maybe<&2, List<&2, U32>>:
  mu_baxes.of(U32.is_ge(U32.from_nat(mu_len(out)), U32.from_nat(mu_len(src))),
              U32.sub(U32.from_nat(mu_len(out)), U32.from_nat(mu_len(src))), src, out)

# `axis in broadcast_axes(...)` -- multi.py:75. A scan, and the answer IS the
def mu_in_go(xs: List<&2, U32>, +w: U32, acc: Bool) -> Bool:
  match xs:
    case Nil{}: acc
    case x <> t: mu_in_go(t, w, Bool.or(acc, U32.is_eq(x, w)))

def mu_in(xs: List<&2, U32>, w: U32) -> Bool:
  mu_in_go(xs, w, False{})

type Bd is Data:
  Bd{s: U32, l: U32}

def Bd.s(b: Bd) -> U32:
  match b:
    case Bd{s, l}: s

def Bd.l(b: Bd) -> U32:
  match b:
    case Bd{s, l}: l

# `marg[ax]` in four places (multi.py:149, 166, 169, 172) and iterated in two, so
def mu_bd_at(ms: List<&2, Bd>, ax: Nat) -> Bd:
  Maybe.default(&2, Bd, List.get(&2, Bd, ms, ax), Bd{0, 0})

# multi.py:168 and :172. The SET, and not an append, and the two are different
def mu_marg_put(ax: Nat, b: Bd, ms: List<&2, Bd>) -> List<&2, Bd>:
  List.set(&2, Bd, ms, ax, b)

# THE `(0, shard_sz)` pair that appears three times (multi.py:168, :172, :178)
def mu_local_extent(shard_sz: U32) -> Bd:
  Bd{0, shard_sz}

# `_apply_shrink` (multi.py:9-12). NOT PORTED, and the reason is `x.ranges` -- `UOp.ranges`
def mu_dev_miss() -> Bool: False{}

# so this file does not depend on it: `UOp.axis_type` (ops.py:507) is a RANGE's
def mu_at_of.go(a: O.Arg) -> Maybe<&2, O.AxisType>:
  match a:
    case O.ARange{ids, at}: Some{at}
    case _: None{}

def mu_at_of(ar: O.Arena, self: U32) -> Maybe<&2, O.AxisType>:
  mu_at_of.go(O.Node.arg(O.Arena.node(ar, self)))

def mu_is_dev.go(m: Maybe<&2, O.AxisType>) -> Bool:
  match m:
    case Some{a}: O.eq_axis(a, O.AXIS_DEVICE{})
    case _: False{}

def mu_is_dev(+ar: O.Arena, self: U32) -> Bool:
  mu_is_dev.go(mu_at_of(ar, self))

def mu_has_dev.go(+ar: O.Arena, rs: List<&2, U32>, acc: Bool) -> Bool:
  match rs:
    case Nil{}: acc
    case r <> t: mu_has_dev.go(ar, t, Bool.or(acc, mu_is_dev(ar, r)))

def mu_src_has_dev(+ar: O.Arena, ranges: List<&2, U32>) -> Bool:
  mu_has_dev.go(ar, ranges, False{})

# `mstack_early_shrink` (multi.py:14-22) -- the per-src decision, which is the
def mu_mstack_branch.copy(same_dev: Bool) -> U32:
  match same_dev:
    case True{}: 0
    case False{}: 1

def mu_mstack_branch.of(is_copy: Bool, same_dev: Bool) -> U32:
  match is_copy:
    case True{}: mu_mstack_branch.copy(same_dev)
    case False{}: 2

def mu_mstack_branch(is_copy: Bool, same_dev: Bool) -> U32:
  mu_mstack_branch.of(is_copy, same_dev)

# THE TABLE IS IN `.agents/slop/tables/schedule-multi-669.md` -- `shard_srcs` (multi.py:54-76). THE CENTRAL DECISION, and the function three resharding
def mu_bs_none(m: Maybe<&2, List<&2, O.Sint>>) -> Bool:
  Maybe.is_none(&2, List<&2, O.Sint>, m)

# `out_shape = _broadcast_shape(*[x.shape for x in msrcs])` (multi.py:65). The
def mu_sh_put(sh: Maybe<&2, F.Shapes>, x: List<&2, O.Sint>) -> Maybe<&2, F.Shapes>:
  match sh:
    case Some{v}: Some{F.shapes_of.put(F.sized(x), v)}
    case _: None{}

def mu_out_shape.sh(shapes: List<&2, List<&2, O.Sint>>, acc: Maybe<&2, F.Shapes>) -> Maybe<&2, F.Shapes>:
  match shapes:
    case Nil{}: acc
    case x <> t: mu_out_shape.sh(t, mu_sh_put(acc, x))

def mu_out_shape(shapes: List<&2, List<&2, O.Sint>>) -> Maybe<&2, List<&2, O.Sint>>:
  F.bcast_shape(mu_out_shape.sh(shapes, Some{F.Shapes{Nil{}, 0n}}))

# `src_axis = axis - (len(out_shape) - len(mlb.shape))` (multi.py:68). THE
def mu_ss_axis(axis: U32, out_n: Nat, src_n: Nat) -> U32:
  U32.sub(axis, U32.from_nat(Nat.sub(out_n, src_n)))

# `sharding_rng` (multi.py:60-63) -- WHICH of the two sources, and it is a genuine either/or:
type Ss is Data:
  Ss{n: U32, from_unshard: Bool}

def Ss.n(s: Ss) -> U32:
  match s:
    case Ss{n, from_unshard}: n

def Ss.from_unshard(s: Ss) -> Bool:
  match s:
    case Ss{n, from_unshard}: from_unshard

def mu_ss_rng.of(no_dev: Bool, ndev: U32, unshard_n: U32) -> Ss:
  match no_dev:
    case True{} : Ss{unshard_n, True{}}
    case False{}: Ss{ndev, False{}}

def mu_ss_rng(+ndev: U32, unshard_n: U32) -> Ss:
  mu_ss_rng.of(U32.is_zero(ndev), ndev, unshard_n)

# the `assert sharding_rng is not None`, which is a RAISE in Python (multi.py:63)
def mu_ss_none(+s: Ss) -> Bool:
  Bool.and(Ss.from_unshard(s), U32.is_zero(Ss.n(s)))

# `all_same(devices)` (multi.py:57) -- the ASSERT, and it is the whole content of
def mu_ss_same(devs: List<&2, U32>) -> Bool:
  H.all_same_u32(devs)

# THE PER-SRC BRANCH (multi.py:68-75), and it is the densest decision in the file.
type Sk is Data:
  Sk{kind: U32, sa: U32}

def Sk.kind(s: Sk) -> U32:
  match s:
    case Sk{kind, sa}: kind

def Sk.sa(s: Sk) -> U32:
  match s:
    case Sk{kind, sa}: sa

def ml_through(mlb_ax: Maybe<&2, U32>, sa: U32) -> Bool:
  mu_axis_is(mlb_ax, sa)

# `mlb.axis is None` -> the WHOLE outcome.
def ml_whole(mlb_ax: Maybe<&2, U32>) -> Bool:
  Bool.not(mu_has_axis(mlb_ax))

# (a shape mismatch, ops.py:85) is False: Python would have raised, and the safe
def ml_bcast.go(m: Maybe<&2, List<&2, U32>>, axis: U32) -> Bool:
  match m:
    case Some{x}: mu_in(x, axis)
    case _: False{}

def ml_bcast(src: List<&2, U32>, out: List<&2, U32>, axis: U32) -> Bool:
  ml_bcast.go(mu_baxes(src, out), axis)

def ml_kind.bc(bcast: Bool) -> U32:
  match bcast:
    case True{}: 2
    case False{}: 3

def ml_kind.rest(whole: Bool, bcast: Bool) -> U32:
  match whole:
    case True{}: 1
    case False{}: ml_kind.bc(bcast)

def ml_kind.of(through: Bool, whole: Bool, bcast: Bool) -> U32:
  match through:
    case True{}: 0
    case False{}: ml_kind.rest(whole, bcast)

def ml_kind(+mlb_ax: Maybe<&2, U32>, +sa: U32, +src: List<&2, U32>, +out: List<&2, U32>, axis: U32) -> Sk:
  Sk{ml_kind.of(ml_through(mlb_ax, sa), ml_whole(mlb_ax),
                ml_bcast(src, out, axis)), sa}

# `full = mlb if mlb.axis is None else copy_multi(mlb, mlb.device)` (multi.py:74).
def ml_needs_copy(mlb_ax: Maybe<&2, U32>) -> Bool:
  Bool.not(ml_whole(mlb_ax))

# `shard_subview` (multi.py:78-85). THREE steps and two of them are builders. The ASSERT is
def sv_expand.of(is_expand: Bool, inner_sc: Bool) -> Bool:
  Bool.and(is_expand, inner_sc)

def sv_expand(full_op: O.Op, inner_sc: Bool) -> Bool:
  sv_expand.of(O.eq_op(full_op, O.OpsEXPAND{}), inner_sc)

def sv_nshard(sh: List<&2, Sh>) -> Nat:
  mu_nshard(sh)

def sv_axes(sh: List<&2, Sh>) -> List<&2, U32>:
  List.foldl(~&2, ~Sh, ~List<&2, U32>, (acc: List<&2, U32>) => (s: Sh) => List.append(&2, U32, acc, [Sh.ax(s)]), sh, Nil{})

# `_shard` (ops.py:751-756):
def sv_divides.of(nonzero: Bool, ok: Bool) -> Bool:
  Bool.and(nonzero, ok)

def sv_divides(+n: U32, dim: U32) -> Bool:
  sv_divides.of(Bool.not(U32.is_zero(n)), U32.is_zero(U32.mod(dim, n)))

def sv_div(dim: U32, n: U32) -> Bool:
  sv_divides(n, dim)

def sv_sz.of(ok: Bool, dim: U32, n: U32) -> U32:
  match ok:
    case True{}: U32.div(dim, n)
    case False{}: mu_sym_dim()

def sv_sz(+dim: U32, +n: U32) -> U32:
  sv_sz.of(sv_div(dim, n), dim, n)

# `alu_multi` (multi.py:87-105). The `can_handle` closure is the whole body of the decision:
def al_pair(+x: Sh, +y: Sh) -> Bool:
  mu_and2(U32.is_eq(Sh.ax(x), Sh.ax(y)), U32.is_eq(Sh.n(x), Sh.n(y)))

def al_sh_eq.go(a: List<&2, Sh>, b: List<&2, Sh>, acc: Bool) -> Bool:
  match a b:
    case x <> xt y <> yt: al_sh_eq.go(xt, yt, mu_and2(acc, al_pair(x, y)))
    case Nil{} Nil{}: acc
    case _ _: False{}

def al_sh_eq(a: List<&2, Sh>, b: List<&2, Sh>) -> Bool:
  al_sh_eq.go(a, b, True{})

# `m.shape == ()` -- a scalar, which broadcasts and needs no sub-view.
def al_scalar(m_sc: Bool) -> Bool:
  m_sc

def al_full(m_sc: Bool, m_shape: List<&2, U32>, tgt: List<&2, U32>) -> Bool:
  Bool.and(Bool.not(m_sc), mu_shape_eq(m_shape, tgt))

def al_handle.of(have_sh: Bool, same_sh: Bool, +m_sc: Bool,
                 m_shape: List<&2, U32>, tgt: List<&2, U32>) -> Bool:
  match have_sh:
    case True{} : same_sh
    case False{}: Bool.or(al_scalar(m_sc), al_full(m_sc, m_shape, tgt))

def al_handle(have_sh: Bool, same_sh: Bool, +m_sc: Bool,
             m_shape: List<&2, U32>, tgt: List<&2, U32>) -> Bool:
  al_handle.of(have_sh, same_sh, m_sc, m_shape, tgt)

def al_nmultis(shs: List<&2, Sh>) -> Nat:
  List.length(&2, Sh, shs)

def al_none(n: Nat) -> Bool:
  match n:
    case 0n: True{}
    case _: False{}

# `reduce_multi` (multi.py:107-123). The decision is the SPLIT of the sharding by `num_axes`,
type Rd is Data:
  Rd{red: List<&2, U32>, rem: List<&2, U32>, off: List<&2, U32>}

def Rd.red(r: Rd) -> List<&2, U32>:
  match r:
    case Rd{red, rem, off}: red

def Rd.rem(r: Rd) -> List<&2, U32>:
  match r:
    case Rd{red, rem, off}: rem

def Rd.off(r: Rd) -> List<&2, U32>:
  match r:
    case Rd{red, rem, off}: off

def rd_red.put(keep: Bool, ax: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match keep:
    case True{} : List.append(&2, U32, acc, [ax])
    case False{}: acc

def rd_red.go(sh: List<&2, Sh>, +na: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match sh:
    case Nil{}: acc
    case +s <> t: rd_red.go(t, na, rd_red.put(U32.is_lt(Sh.ax(s), na), Sh.ax(s), acc))

def rd_red(sh: List<&2, Sh>, na: U32) -> List<&2, U32>:
  rd_red.go(sh, na, Nil{})

def rd_rem.put(keep: Bool, ax: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match keep:
    case True{} : List.append(&2, U32, acc, [ax])
    case False{}: acc

def rd_rem.go(sh: List<&2, Sh>, +na: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match sh:
    case Nil{}: acc
    case +s <> t: rd_rem.go(t, na, rd_rem.put(U32.is_ge(Sh.ax(s), na), Sh.ax(s), acc))

def rd_rem(sh: List<&2, Sh>, na: U32) -> List<&2, U32>:
  rd_rem.go(sh, na, Nil{})

def rd_off.go(xs: List<&2, U32>, +na: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case +x <> t: rd_off.go(t, na, List.append(&2, U32, acc, [U32.sub(x, na)]))

def rd_off(xs: List<&2, U32>, na: U32) -> List<&2, U32>:
  rd_off.go(xs, na, Nil{})

def rd_split(+sh: List<&2, Sh>, +na: U32) -> Rd:
  Rd{rd_red(sh, na), rd_rem(sh, na), rd_off(rd_rem(sh, na), na)}

def rd_any(xs: List<&2, U32>) -> Bool:
  match xs:
    case Nil{} : False{}
    case _ <> _: True{}

# `assert not remaining` (multi.py:114) -- the PARTIAL allreduce raise, and it
def rd_bad(+r: Rd) -> Bool:
  Bool.and(rd_any(Rd.red(r)), rd_any(Rd.rem(r)))

def rd_fires(+r: Rd) -> Bool:
  Bool.and(rd_any(Rd.red(r)), Bool.not(rd_any(Rd.rem(r))))

# the ALLREDUCE_CAST arm (multi.py:116-118), and it is THREE conjuncts:
def rd_low_dt(+dt: S.Dt) -> Bool:
  Bool.or(O.eq_dt(dt, S.bfloat16()), O.eq_dt(dt, S.half()))

def rd_cast(cfg: Cfg, src0_op: O.Op, inner_dt: S.Dt) -> Bool:
  Bool.and(Cfg.cast(cfg), Bool.and(O.eq_op(src0_op, O.OpsCAST{}), rd_low_dt(inner_dt)))

# `reshape_multi` (multi.py:125-140). The whole body is ARITHMETIC and none of it is a
type Rs is Data:
  Rs{ok: Bool, ax: U32, acc: List<&2, U32>}

def Rs.ok(r: Rs) -> Bool:
  match r:
    case Rs{ok, ax, acc}: ok

def Rs.ax(r: Rs) -> U32:
  match r:
    case Rs{ok, ax, acc}: ax

def Rs.acc(r: Rs) -> List<&2, U32>:
  match r:
    case Rs{ok, ax, acc}: acc

# `arg_acc = [1] + accumulate(new_shape, mul)` (multi.py:128-129). The running
def rs_acc.go(xs: List<&2, U32>, +acc: U32, out: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: List.append(&2, U32, out, [acc])
    case x <> +t: rs_acc.go(t, U32.mul(acc, x), List.append(&2, U32, out, [acc]))

# (multi.py:129) puts it at the HEAD: the seed is the running product BEFORE any dim
def rs_acc(xs: List<&2, U32>) -> List<&2, U32>:
  rs_acc.go(xs, 1, Nil{})

def rs_has(+acc: List<&2, U32>, target: U32) -> Bool:
  mu_in(acc, target)

def rs_hit.put(hit: Bool, i: Nat, last: Nat) -> Nat:
  match hit:
    case True{} : i
    case False{}: last

def rs_hit.go(xs: List<&2, U32>, +w: U32, +i: Nat, last: Nat) -> Nat:
  match xs:
    case Nil{}: last
    case x <> t: rs_hit.go(t, w, Nat.add(i, 1n), rs_hit.put(U32.is_eq(x, w), i, last))

def rs_hit(xs: List<&2, U32>, w: U32, n: Nat) -> Nat:
  rs_hit.go(xs, w, 0n, n)

def rs_rev.of(found: Bool, n: Nat, last: Nat) -> Maybe<&2, Nat>:
  match found:
    case True{} : Some{Nat.sub(Nat.sub(n, 1n), last)}
    case False{}: None{}

def rs_rev(+acc: List<&2, U32>, +w: U32) -> Maybe<&2, Nat>:
  rs_rev.of(rs_has(acc, w), mu_len(acc), rs_hit(acc, w, mu_len(acc)))

def rs_new_ax.of(found: Maybe<&2, Nat>, n: Nat) -> Rs:
  match found:
    case Some{i}: Rs{True{}, U32.from_nat(Nat.sub(Nat.sub(n, i), 1n)), Nil{}}
    case _       : Rs{False{}, 0, Nil{}}

def rs_new_ax(+acc: List<&2, U32>, w: U32) -> Rs:
  rs_new_ax.of(rs_rev(acc, w), mu_len(acc))

def rs_div.of(nonzero: Bool, ok: Bool) -> Bool:
  Bool.and(nonzero, ok)

def rs_div(+count: U32, dim: U32) -> Bool:
  rs_div.of(Bool.not(U32.is_zero(count)), U32.is_zero(U32.mod(dim, count)))

def rs_axis.of.ok(ok: Bool, +r: Rs) -> Rs:
  match ok:
    case True{} : r
    case False{}: Rs{False{}, Rs.ax(r), Rs.acc(r)}

def rs_axis.of(+r: Rs, div: Bool) -> Rs:
  rs_axis.of.ok(Bool.and(Rs.ok(r), div), r)

def rs_bd(ax: U32, new_n: List<&2, U32>) -> U32:
  mu_at(new_n, U32.to_nat(ax))

def rs_axis.dim(r: Rs, +new_n: List<&2, U32>) -> U32:
  rs_bd(Rs.ax(r), new_n)

def rs_axis.all(+r: Rs, new_n: List<&2, U32>, count: U32) -> Rs:
  rs_axis.of(r, rs_div(count, rs_axis.dim(r, new_n)))

def rs_axis(+acc: List<&2, U32>, +target: U32, count: U32, new_n: List<&2, U32>) -> Rs:
  rs_axis.all(rs_new_ax(acc, target), new_n, count)

# (multi.py:139). The LOCAL shape: every axis the reshape re-sharded is divided
type Ns is Data:
  Ns{dims: List<&2, U32>, axes: List<&2, U32>, counts: List<&2, U32>}

def Ns.dims(n: Ns) -> List<&2, U32>:
  match n:
    case Ns{dims, axes, counts}: dims

def Ns.axes(n: Ns) -> List<&2, U32>:
  match n:
    case Ns{dims, axes, counts}: axes

def Ns.counts(n: Ns) -> List<&2, U32>:
  match n:
    case Ns{dims, axes, counts}: counts

# `a in new_axs` -- multi.py:139's set membership, which is `mu_in` on the axis
def ns_sharded(n: Ns, ax: U32) -> Bool:
  mu_in(Ns.axes(n), ax)

def ns_count.hit(hit: Bool, c: U32, acc: U32) -> U32:
  match hit:
    case True{} : c
    case False{}: acc

def ns_count.go(aa: List<&2, U32>, cs: List<&2, U32>, +ax: U32, acc: U32) -> U32:
  match aa cs:
    case x <> xt c <> ct: ns_count.go(xt, ct, ax, ns_count.hit(U32.is_eq(x, ax), c, acc))
    case _ _: acc

def ns_count(+n: Ns, ax: U32) -> U32:
  ns_count.go(Ns.axes(n), Ns.counts(n), ax, 0)

def rs_local.one.div(div: Bool, +d: U32, c: U32) -> U32:
  mu_pick(div, U32.div(d, c), mu_sym_dim())

def rs_local.one.of(sharded: Bool, div: Bool, +d: U32, c: U32) -> U32:
  mu_pick(sharded, rs_local.one.div(div, d, c), d)

def rs_local.one.ok(sharded: Bool, legal: Bool) -> Bool:
  Bool.and(sharded, legal)

def rs_local.one(+n: Ns, +ax: U32, +d: U32) -> U32:
  rs_local.one.of(ns_sharded(n, ax), rs_div(ns_count(n, ax), d), d, ns_count(n, ax))

def rs_local.go(dims: List<&2, U32>, +n: Ns, +a: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match dims:
    case Nil{}: acc
    case d <> t: rs_local.go(t, n, Nat.add(a, 1n),
                             List.append(&2, U32, acc, [rs_local.one(n, U32.from_nat(a), d)]))

def rs_local(+n: Ns) -> List<&2, U32>:
  rs_local.go(Ns.dims(n), n, 0n, Nil{})

# `prod(multi.shape) != prod(new_shape)` -- the FIRST raise (multi.py:126). Both
def rs_prods.of(a: U32, b: U32) -> Bool:
  U32.is_eq(a, b)

def rs_prods(+shape: List<&2, U32>, +new_n: List<&2, U32>) -> Bool:
  rs_prods.of(mu_prod(shape), mu_prod(new_n))

# `expand_multi` (multi.py:142-145) -- the shortest fully-portable body in the

def ex_shift(marg_n: Nat) -> U32:
  U32.from_nat(marg_n)

def ex_axes.go(sh: List<&2, Sh>, +shift: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match sh:
    case Nil{}: acc
    case +s <> t: ex_axes.go(t, shift, List.append(&2, U32, acc, [U32.add(Sh.ax(s), shift)]))

def ex_axes(sh: List<&2, Sh>, shift: U32) -> List<&2, U32>:
  ex_axes.go(sh, shift, Nil{})

def ex_rngs.go(sh: List<&2, Sh>, acc: List<&2, U32>) -> List<&2, U32>:
  List.foldl(~&2, ~Sh, ~List<&2, U32>, (a: List<&2, U32>) => (s: Sh) => List.append(&2, U32, a, [Sh.n(s)]), sh, acc)

def ex_rngs(sh: List<&2, Sh>) -> List<&2, U32>:
  ex_rngs.go(sh, Nil{})

# `permute_multi` (multi.py:154-157) -- also short, and also pure:
type Pi is Data:
  Pi{idx: Nat, found: Bool}

def Pi.idx(p: Pi) -> Nat:
  match p:
    case Pi{idx, found}: idx

def Pi.found(p: Pi) -> Bool:
  match p:
    case Pi{idx, found}: found

def pi_step.go(p: Pi, hit: Bool, i: Nat) -> Pi:
  match hit:
    case True{} : Pi{i, True{}}
    case False{}: p

def pi_step(p: Pi, hit: Bool, i: Nat) -> Pi:
  match hit:
    case True{} : Pi{i, True{}}
    case False{}: p

def pm_index.go(xs: List<&2, U32>, +w: U32, +i: Nat, p: Pi) -> Pi:
  match xs:
    case Nil{}: p
    case x <> t: pm_index.go(t, w, Nat.add(i, 1n), pi_step(p, U32.is_eq(x, w), i))

def pm_index.of(found: Bool, idx: Nat) -> Maybe<&2, Nat>:
  match found:
    case True{} : Some{idx}
    case False{}: None{}

def pm_index.ans(+p: Pi) -> Maybe<&2, Nat>:
  pm_index.of(Pi.found(p), Pi.idx(p))

def pm_index(+marg: List<&2, U32>, w: U32) -> Maybe<&2, Nat>:
  pm_index.ans(pm_index.go(marg, w, 0n, Pi{0n, False{}}))

def mu_head_nat(m: Maybe<&2, Nat>) -> Nat:
  Maybe.default(&2, Nat, m, 0n)

def pm_ax(+marg: List<&2, U32>, w: U32) -> U32:
  U32.from_nat(mu_head_nat(pm_index(marg, w)))

# `tuple(root.marg.index(ax) for ax,_ in multi.sharding)` -- the fold.
def pm_of.go(sh: List<&2, Sh>, +marg: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match sh:
    case Nil{}: acc
    case +s <> t: pm_of.go(t, marg, List.append(&2, U32, acc, [pm_ax(marg, Sh.ax(s))]))

def pm_of(+sh: List<&2, Sh>, marg: List<&2, U32>) -> List<&2, U32>:
  pm_of.go(sh, marg, Nil{})

# `flip_multi` (multi.py:183-186) -- a CHECK and a list:

def fl_any(marg: List<&2, U32>, ax: Nat) -> Bool:
  Bool.not(U32.is_zero(mu_at(marg, ax)))

def fl_bad.go(sh: List<&2, Sh>, +marg: List<&2, U32>, acc: Bool) -> Bool:
  match sh:
    case Nil{}: acc
    case +s <> t: fl_bad.go(t, marg, Bool.or(acc, fl_any(marg, U32.to_nat(Sh.ax(s)))))

def fl_bad(sh: List<&2, Sh>, marg: List<&2, U32>) -> Bool:
  fl_bad.go(sh, marg, False{})

# `[i for i,x in enumerate(root.marg) if x]` -- the non-zero indices, in order.
def fl_of.put(zero: Bool, i: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match zero:
    case True{} : acc
    case False{}: List.append(&2, U32, acc, [U32.from_nat(i)])

def fl_of.go(marg: List<&2, U32>, +i: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match marg:
    case Nil{}: acc
    case x <> t: fl_of.go(t, Nat.add(i, 1n), fl_of.put(U32.is_zero(x), i, acc))

def fl_of(+marg: List<&2, U32>) -> List<&2, U32>:
  fl_of.go(marg, 0n, Nil{})

# `pad_multi` (multi.py:147-152) -- one ASSERT over the sharded axes and a per-axis extent.
type Pd is Data:
  Pd{b: Bd, dim: U32}

def Pd.b(p: Pd) -> Bd:
  match p:
    case Pd{b, dim}: b

def Pd.dim(p: Pd) -> U32:
  match p:
    case Pd{b, dim}: dim

def Pd.at(+marg: List<&2, Bd>, +shape: List<&2, U32>, +ax: Nat) -> Pd:
  Pd{mu_bd_at(marg, ax), mu_at(shape, ax)}

def pd_ok.go(+p: Pd) -> Bool:
  Bool.and(U32.is_zero(Bd.s(Pd.b(p))), U32.is_eq(Bd.l(Pd.b(p)), Pd.dim(p)))

def pd_ok(+marg: List<&2, Bd>, +shape: List<&2, U32>, +ax: Nat) -> Bool:
  pd_ok.go(Pd.at(marg, shape, ax))

def pd_bad.go(sh: List<&2, Sh>, +marg: List<&2, Bd>, +shape: List<&2, U32>, acc: Bool) -> Bool:
  match sh:
    case Nil{}: acc
    case +s <> t: pd_bad.go(t, marg, shape, Bool.or(acc, Bool.not(pd_ok(marg, shape, U32.to_nat(Sh.ax(s))))))

def pd_bad(sh: List<&2, Sh>, marg: List<&2, Bd>, shape: List<&2, U32>) -> Bool:
  pd_bad.go(sh, marg, shape, False{})

# `local_pad` (multi.py:151): the same divide-or-keep shape as `rs_local`, but with a PAIR per
def pd_one.of(sharded: Bool, l: U32, d: Bd) -> Bd:
  match sharded:
    case True{} : mu_local_extent(l)
    case False{}: d

def pd_one.step(marg: List<&2, Bd>, axs: List<&2, U32>, ax: Nat, +d: Bd) -> Bd:
  pd_one.of(mu_in(axs, U32.from_nat(ax)), Bd.l(d), d)

def pd_of.go(marg: List<&2, Bd>, +axs: List<&2, U32>, +ax: Nat, acc: List<&2, Bd>) -> List<&2, Bd>:
  match marg:
    case Nil{}: acc
    case +d <> +t: pd_of.go(t, axs, Nat.add(ax, 1n),
                           List.append(&2, Bd, acc, [pd_one.step(marg, axs, ax, d)]))

def pd_of(+marg: List<&2, Bd>, +axs: List<&2, U32>) -> List<&2, Bd>:
  pd_of.go(marg, axs, 0n, Nil{})

# `shrink_multi` (multi.py:159-181) -- THE LONGEST BODY IN THE FILE and the one
def sk_pb.go(n: Nat, +shard_sz: U32, +k: Nat, acc: List<&2, Bd>) -> List<&2, Bd>:
  match n:
    case 0n: acc
    case 1n+p: sk_pb.go(p, shard_sz, Nat.add(k, 1n),
                        List.append(&2, Bd, acc, [Bd{U32.mul(U32.from_nat(k), shard_sz), shard_sz}]))

def sk_pb(shard_sz: U32, n: U32) -> List<&2, Bd>:
  sk_pb.go(U32.to_nat(n), shard_sz, 0n, Nil{})

# membership at multi.py:176 and the `.index` on the next line -- so it is one
type B2 is Data:
  B2{a: Bd, b: Bd}

def B2.a(t: B2) -> Bd:
  match t:
    case B2{a, b}: a

def B2.b(t: B2) -> Bd:
  match t:
    case B2{a, b}: b

def sk_eq.s(+t: B2) -> Bool:
  U32.is_eq(Bd.s(B2.a(t)), Bd.s(B2.b(t)))

def sk_eq.l(+t: B2) -> Bool:
  U32.is_eq(Bd.l(B2.a(t)), Bd.l(B2.b(t)))

def sk_eq(+t: B2) -> Bool:
  mu_and2(sk_eq.s(t), sk_eq.l(t))

# `(s, l) in part_bounds` -- multi.py:176's membership, and a scan over `Bd`s that
def sk_in_go(pb: List<&2, Bd>, +b: Bd, acc: Bool) -> Bool:
  match pb:
    case Nil{}: acc
    case +x <> +t: sk_in_go(t, b, Bool.or(acc, sk_eq(B2{x, b})))

def sk_at.step(found: Bool, hit: Bool, acc: U32, i: U32) -> U32:
  mu_pick(mu_and2(Bool.not(found), hit), i, acc)

def sk_at.next(i: U32) -> U32:
  U32.add(i, 1)

def sk_at.go(pb: List<&2, Bd>, +b: Bd, +i: U32, +acc: U32) -> U32:
  match pb:
    case Nil{}: acc
    case +x <> +t: sk_at.go(t, b, sk_at.next(i),
                           sk_at.step(U32.is_ne(acc, 4294967295), sk_eq(B2{x, b}), acc, i))

def sk_at(pb: List<&2, Bd>, b: Bd) -> U32:
  sk_at.go(pb, b, 0, 4294967295)

def sk_in(pb: List<&2, Bd>, b: Bd) -> Bool:
  sk_in_go(pb, b, False{})

# THE OWN TEST (multi.py:167), the two conjuncts, and BOTH are load-bearing:
def sk_len_eq(+marg: List<&2, Bd>, shard_sz: U32, +ax: Nat) -> Bool:
  U32.is_eq(Bd.l(mu_bd_at(marg, ax)), shard_sz)

# `(s, l) == (0, multi.shape[ax])` -- the WHOLE-axis test at multi.py:172, and it
def sk_whole_eq(+marg: List<&2, Bd>, +full: List<&2, U32>, +ax: Nat) -> Bool:
  pd_ok(marg, full, ax)

#   PARTITION -- the LEGACY device path, `part_bounds.index((s,l))`. multi.py:174-175
def sk_raise2(bad_n: Bool, one_dev: Bool, in_pb: Bool) -> U32:
  mu_pick(mu_or3(bad_n, Bool.not(one_dev), Bool.not(in_pb)), 3, 2)

def sk_lift(own: Bool, whole: Bool, hi: U32) -> U32:
  mu_pick(own, 0, mu_pick(whole, 1, hi))

def sk_kind(own: Bool, whole: Bool, bad_n: Bool, one_dev: Bool, in_pb: Bool) -> U32:
  sk_lift(own, whole, sk_raise2(bad_n, one_dev, in_pb))

# `remaining.remove((ax, rng))` (multi.py:169) -- the OWN arm drops the axis from
def sk_same(a: Sh, b: Sh) -> Bool:
  al_sh_eq([a], [b])

def sk_mem(sh: List<&2, Sh>, +s: Sh) -> Bool:
  match sh:
    case Nil{}: False{}
    case +x <> +t: Bool.or(sk_same(x, s), sk_mem(t, s))

def sk_keep.put(keep: Bool, s: Sh, acc: List<&2, Sh>) -> List<&2, Sh>:
  match keep:
    case True{} : List.append(&2, Sh, acc, [s])
    case False{}: acc

def sk_keep.go(sh: List<&2, Sh>, +drop: List<&2, Sh>, acc: List<&2, Sh>) -> List<&2, Sh>:
  match sh:
    case Nil{}: acc
    case +s <> +t: sk_keep.go(t, drop, sk_keep.put(Bool.not(sk_mem(drop, s)), s, acc))

def sk_keep(sh: List<&2, Sh>, drop: List<&2, Sh>) -> List<&2, Sh>:
  sk_keep.go(sh, drop, Nil{})

# (multi.py:178) -- the PARTITION arm's shrink. Every axis but the sharded one
def Bd.pick(cond: Bool, a: Bd, b: Bd) -> Bd:
  match cond:
    case True{} : a
    case False{}: b

# (multi.py:178) -- the PARTITION arm's shrink, per axis: the sharded axis becomes
def pd_nonshard(+marg: List<&2, Bd>, shard_sz: U32, is_ax: Bool, +ax: Nat) -> Bd:
  Bd.pick(is_ax, mu_local_extent(shard_sz), mu_bd_at(marg, ax))

def pd_nonshard.go2(marg: List<&2, Bd>, +sh: Sh, +ax: Nat, acc: List<&2, Bd>) -> List<&2, Bd>:
  match marg:
    case Nil{}: acc
    case +_ <> +t: pd_nonshard.go2(t, sh, Nat.add(ax, 1n),
                                   List.append(&2, Bd, acc,
                                               [pd_nonshard(marg, Sh.n(sh), U32.is_eq(U32.from_nat(ax), Sh.ax(sh)), ax)]))

# `stack_multi` (multi.py:188-200). STACK ADDS A LEADING AXIS, so the srcs are

def st_shift.go(sh: List<&2, Sh>, acc: List<&2, U32>) -> List<&2, U32>:
  List.foldl(~&2, ~Sh, ~List<&2, U32>, (a: List<&2, U32>) => (s: Sh) => List.append(&2, U32, a, [U32.add(Sh.ax(s), 1)]), sh, acc)

def st_shift(sh: List<&2, Sh>) -> List<&2, U32>:
  st_shift.go(sh, Nil{})

def st_off.of(zero: Bool, axis: U32) -> U32:
  match zero:
    case True{} : mu_sym_dim()
    case False{}: U32.sub(axis, 1)

def st_off(+axis: U32) -> U32:
  st_off.of(U32.is_zero(axis), axis)

def st_none(n: Nat) -> Bool:
  al_none(n)

# `index_multi` (multi.py:202-222). THE TWO OWNERSHIP PATTERNS, and the only place in
def ix_in(x: U32, shard_sz: U32) -> Bool:
  U32.is_lt(x, shard_sz)

def ix_contig(idx: U32, i: U32, shard_sz: U32) -> U32:
  U32.sub(idx, U32.mul(i, shard_sz))

# `diff = idxs[ax] - rng` and `local = diff // shard_sz` -- the STRIDED pattern.
def ix_strid(idx: U32, i: U32) -> U32:
  U32.sub(idx, i)

def ix_mod(diff: U32, shard_sz: U32) -> U32:
  U32.mod(diff, shard_sz)

def ix_div(diff: U32, shard_sz: U32) -> U32:
  U32.div(diff, shard_sz)

def ix_strid_ok(diff: U32, shard_sz: U32) -> Bool:
  U32.is_zero(ix_mod(diff, shard_sz))

def ix_w(win: Bool) -> U32:
  mu_pick(win, 1, 2)

def ix_kind(contig: Bool, strid_mod: Bool, strid_win: Bool) -> U32:
  mu_pick(contig, 0, mu_pick(strid_mod, ix_w(strid_win), 2))

# `_shard_idx` (multi.py:224-226):

def sx_idx(has_dev: Bool, dev_idx: U32) -> U32:
  mu_pick(has_dev, dev_idx, 0)

# `copy_multi` (multi.py:228-252). The `str` branch is the one that runs: it reconstructs a
def cx_put.go(xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  List.foldl(~&2, ~U32, ~List<&2, U32>, (a: List<&2, U32>) => (x: U32) => List.append(&2, U32, a, [x]), xs, acc)

def cx_put(acc: List<&2, U32>, xs: List<&2, U32>) -> List<&2, U32>:
  cx_put.go(xs, acc)

def cx_del(xs: List<&2, U32>, +j: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match xs j:
    case x <> t 0n  : cx_put(acc, t)
    case _ 0n        : acc
    case x <> t 1n+p: cx_del(t, p, List.append(&2, U32, acc, [x]))
    case _ _         : acc

def cx_key(+idxs: List<&2, U32>, j: Nat) -> List<&2, U32>:
  cx_del(idxs, j, Nil{})

def cx_key_n(k: List<&2, U32>) -> Nat:
  mu_len(k)

# the DECISION each one makes before it builds. `lower_broadcast_copy` (multi.py:24-27) has
def lb_fires(c_multi: Bool, x_single: Bool) -> Bool:
  mu_and2(c_multi, x_single)

def lb_reps(ndev: U32) -> U32:
  ndev

def lb_none(sx_dev_none: Bool) -> Bool:
  sx_dev_none

# `copy_to_one` (multi.py:33-35) -- the SECOND COPY rule, and its guard is the
def co_fires(c_single: Bool, x_multi: Bool) -> Bool:
  mu_and2(c_single, x_multi)

def co_same(same: Bool) -> Bool:
  same

# `MSELECT on MSTACK` (multi.py:37): `lambda mstack, ms: mstack.src[ms.arg]` --
def ms_arg_ok(arg: U32, nsrc: U32) -> Bool:
  U32.is_lt(arg, nsrc)

def ms_arg.of(ok: Bool, arg: U32) -> U32:
  match ok:
    case True{} : arg
    case False{}: mu_sym_dim()

def ms_arg(+arg: U32, nsrc: U32) -> U32:
  ms_arg.of(ms_arg_ok(arg, nsrc), arg)

# MSELECT BEFORE MOVEMENT (multi.py:41-42) and BEFORE ALU (multi.py:43-44). Both
def mv_all(c: Bool) -> Bool:
  c

def mv_pick(dev_is_tuple: Bool) -> U32:
  mu_pick(dev_is_tuple, 1, 0)

# `store_after_multi` (multi.py:254), `store_value_multi` (:256-258), `store_dest_multi`
def st_pick(is_unshard: Bool, full: Bool) -> U32:
  mu_pick(is_unshard, 0, mu_pick(full, 1, 2))

# `rewrite_into_function` (multi.py:272-278) is NOT PORTED and it is the deepest
def rw_miss() -> Bool: True{}
def rw_none() -> Bool: rw_miss()

def mu_early.go(+have: List<&2, O.Op>, rej: List<&2, O.Op>) -> Bool:
  match rej:
    case Nil{}: True{}
    case o <> t: mu_and2(O.op_in(have, o), mu_early.go(have, t))

# `early_reject` is a NECESSARY CONDITION despite the name (ops.py:1617 is
def mu_early(+ar: O.Arena, self: U32, rej: List<&2, O.Op>) -> Bool:
  mu_early.go(O.pm_ler(ar, self), rej)

def mu_claimed(+ar: O.Arena, +self: U32, ops: List<&2, O.Op>, rej: List<&2, O.Op>) -> Bool:
  mu_and2(O.op_in(ops, O.Node.op(O.Arena.node(ar, self))), mu_early(ar, self, rej))

def mu_src_un.go(has: Bool, +ar: O.Arena, +self: U32, n: U32) -> Bool:
  match has:
    case True{} : O.src_op(ar, self, n, O.OpsUNSHARD{})
    case False{}: False{}

def mu_src_un(+ar: O.Arena, +self: U32, +n: U32) -> Bool:
  mu_src_un.go(U32.is_gt(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), n), ar, self, n)

# `src[0].op is Ops.MSTACK` -- `replace_allreduce`'s rules 2 and 3.
def mu_src_ms(+ar: O.Arena, +self: U32) -> Bool:
  O.src_op(ar, self, 0, O.OpsMSTACK{})

def mu_src_one(nsrc: U32, n: U32) -> Bool:
  U32.is_eq(nsrc, n)

def mu_src_src.of(tag: U32, unsh0: Bool, unsh1: Bool, ms0: Bool, mov0: Bool, alu0: Bool,
                  ex2: Bool) -> Bool:
  match tag:
    case 1  : ex2
    case 2  : ex2
    case 3  : ex2
    case 4  : ex2
    case 5  : ex2
    case 6  : ex2
    case 7  : unsh0
    case 8  : unsh0
    case 10 : unsh0
    case 11 : ex2
    case 13 : unsh0
    case 14 : unsh0
    case 15 : ex2
    case 16 : unsh1
    case 17 : unsh0
    case 20 : ms0
    case 21 : ms0
    case 22 : mov0
    case 23 : alu0
    case _: True{}

def mu_src_src(tag: U32, +ar: O.Arena, +self: U32) -> Bool:
  mu_src_src.of(tag, mu_src_un(ar, self, 0), mu_src_un(ar, self, 1), mu_src_ms(ar, self),
                O.op_in(mu_move_ops(), O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))),
                O.op_in(mu_alu_ops(), O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))),
                mu_src_one(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, self)))), 1))

def mu_claim.one(ok: Bool, acc: U32) -> U32:
  match ok:
    case True{} : U32.add(acc, 1)
    case False{}: acc

def mu_claim.go(rs: List<&2, O.PMEntry>, +ar: O.Arena, +self: U32, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case +e <> +t: mu_claim.go(t, ar, self,
                               mu_claim.one(mu_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)), acc))

def mu_claim_n(ts: List<&2, O.PMEntry>, ar: O.Arena, self: U32) -> U32:
  mu_claim.go(ts, ar, self, 0)

def mu_claim_full.go(rs: List<&2, O.PMEntry>, +ar: O.Arena, +self: U32, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case +e <> +t: mu_claim_full.go(t, ar, self,
                                    mu_claim.one(mu_and2(mu_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)),
                                                         mu_src_src(O.PMEntry.tag(e), ar, self)), acc))

def mu_claim_full(ts: List<&2, O.PMEntry>, ar: O.Arena, self: U32) -> U32:
  mu_claim_full.go(ts, ar, self, 0)

def mu_first.take(have: Bool, held: U32, tag: U32) -> U32:
  match have:
    case True{} : held
    case False{}: tag

def mu_first.go(rs: List<&2, O.PMEntry>, +ar: O.Arena, +self: U32, +held: U32) -> U32:
  match rs:
    case Nil{}: held
    case +e <> +t: mu_first.go(t, ar, self,
                              mu_first.take(Bool.not(mu_and2(U32.is_eq(held, 4294967295),
                                                    mu_claimed(ar, self, O.PMEntry.ops(e), O.PMEntry.rej(e)))),
                                            held, O.PMEntry.tag(e)))

def mu_first(ts: List<&2, O.PMEntry>, ar: O.Arena, self: U32) -> U32:
  mu_first.go(ts, ar, self, 4294967295)


def yes(b: Bool) -> U32:
  match b:
    case True{} : 1
    case False{}: 0

def eq(a: U32, b: U32) -> U32:
  yes(U32.is_eq(a, b))

# `mt_pm_n` and `mt_late_n` are `multi.py:281-311` and `multi.py:50` read as
def mt_n(ts: List<&2, O.PMEntry>) -> U32:
  U32.from_nat(List.length(&2, O.PMEntry, ts))

def mt_tag(ts: List<&2, O.PMEntry>, i: Nat) -> U32:
  O.PMEntry.tag(Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, ts, i), O.PMEntry{999, Nil{}, Nil{}}))

def mt_rej.acc(rs: List<&2, O.PMEntry>, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case e <> t: mt_rej.acc(t, U32.add(acc, U32.from_nat(List.length(&2, O.Op, O.PMEntry.rej(e)))))

def mt_rej_n(ts: List<&2, O.PMEntry>) -> U32:
  mt_rej.acc(ts, 0)

def mt_ops.acc(rs: List<&2, O.PMEntry>, acc: U32) -> U32:
  match rs:
    case Nil{}: acc
    case e <> t: mt_ops.acc(t, U32.add(acc, U32.from_nat(List.length(&2, O.Op, O.PMEntry.ops(e)))))

def mt_ops_n(ts: List<&2, O.PMEntry>) -> U32:
  mt_ops.acc(ts, 0)

type G is Data:
  G{ar: O.Arena, ix: List<&2, U32>}

def G.ar(g: G) -> O.Arena:
  match g:
    case G{ar, ix}: ar

def G.ix(g: G) -> List<&2, U32>:
  match g:
    case G{ar, ix}: ix

def g_n(g: G, i: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, G.ix(g), i), 0)

def g_psize(slot: U32) -> O.ParamArg:
  O.ParamArg{slot, S.int32(), None{}, None{}, S.AGlobal{}, None{}, False{},
             None{}, None{}, False{}, None{}, None{}}

# an UNSHARD's arg is the sharded AXES (ops.py:748), which is `ATuple{ys}`
def g_u(sh: List<&2, U32>) -> O.Arg:
  O.ATuple{sh}

def g_rd(g: G) -> U32: g_n(g, 0n)
def g_b8(g: G) -> U32: g_n(g, 1n)
def g_m0(g: G) -> U32: g_n(g, 3n)
def g_m1(g: G) -> U32: g_n(g, 4n)
def g_ma(g: G) -> U32: g_n(g, 5n)
def g_ad(g: G) -> U32: g_n(g, 6n)
def g_cp(g: G) -> U32: g_n(g, 7n)
def g_cq(g: G) -> U32: g_n(g, 8n)
def g_st(g: G) -> U32: g_n(g, 12n)
def g_su(g: G) -> U32: g_n(g, 13n)
def g_ms(g: G) -> U32: g_n(g, 9n)
def g() -> G:
  +c4 = O.UOp.new(O.Arena.empty(), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(4)}}, O.TNone{})
  +c8 = O.UOp.new(O.Found.ar(c4), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(8)}}, O.TNone{})
  +c24 = O.UOp.new(O.Found.ar(c8), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(24)}}, O.TNone{})
  # UOp.range(len(devices), -1, AxisType.DEVICE) -- multi.py:60's sharding_rng
  +rd = O.UOp.new.shp(O.Found.ar(c24), O.OpsRANGE{}, [O.Found.i(c4)], O.ARange{[4294967295], O.AXIS_DEVICE{}}, O.TNone{}, 0)
  +rd2 = O.UOp.new.shp(O.Found.ar(rd), O.OpsRANGE{}, [O.Found.i(c8)], O.ARange{[4294967294], O.AXIS_DEVICE{}}, O.TNone{}, 0)
  +b8 = O.UOp.new(O.Found.ar(rd2), O.OpsBUFFER{}, [O.Found.i(c24)],
                  O.AParam{g_psize(0)}, O.TNone{})
  +b24 = O.UOp.new(O.Found.ar(b8), O.OpsBUFFER{}, [O.Found.i(c24)],
                   O.AParam{g_psize(1)}, O.TNone{})
  +m0 = O.UOp.new(O.Found.ar(b24), O.OpsUNSHARD{}, [O.Found.i(b8), O.Found.i(rd)],
                  g_u([0]), O.TNone{})
  +m1 = O.UOp.new(O.Found.ar(m0), O.OpsUNSHARD{}, [O.Found.i(b24), O.Found.i(rd)],
                  g_u([1]), O.TNone{})
  +ma = O.UOp.new(O.Found.ar(m1), O.OpsUNSHARD{}, [O.Found.i(b24), O.Found.i(rd), O.Found.i(rd2)],
                  g_u([0, 1]), O.TNone{})
  +ad = O.UOp.new(O.Found.ar(ma), O.OpsADD{}, [O.Found.i(m0), O.Found.i(m0)],
                  O.ANone{}, O.TNone{})
  +cp = O.UOp.new(O.Found.ar(ad), O.OpsCOPY{}, [O.Found.i(m0)], O.ADev{S.D1{1}}, O.TNone{})
  +cq = O.UOp.new(O.Found.ar(cp), O.OpsCOPY{}, [O.Found.i(b8)], O.ADev{S.D1{1}}, O.TNone{})
  +mst = O.UOp.new(O.Found.ar(cq), O.OpsMSTACK{}, [O.Found.i(b8), O.Found.i(b24)],
                   O.ANone{}, O.TNone{})
  +ms = O.UOp.new(O.Found.ar(mst), O.OpsMSELECT{}, [O.Found.i(mst)], O.APy{O.CInt{H.i64_of_i32(0)}}, O.TNone{})
  +ms2 = O.UOp.new(O.Found.ar(ms), O.OpsMSELECT{}, [O.Found.i(ad)], O.APy{O.CInt{H.i64_of_i32(1)}}, O.TNone{})
  +mt = O.UOp.new(O.Found.ar(ms2), O.OpsMSTACK{}, [O.Found.i(ms), O.Found.i(ms2)],
                  O.ANone{}, O.TNone{})
  +st = O.UOp.new(O.Found.ar(mt), O.OpsSTORE{}, [O.Found.i(b8), O.Found.i(m0)],
                  O.ANone{}, O.TNone{})
  +su = O.UOp.new(O.Found.ar(st), O.OpsSTORE{}, [O.Found.i(m0), O.Found.i(m0)],
                  O.ANone{}, O.TNone{})
  G{O.Found.ar(su),
    [O.Found.i(rd), O.Found.i(b8), O.Found.i(b24), O.Found.i(m0), O.Found.i(m1),
     O.Found.i(ma), O.Found.i(ad), O.Found.i(cp), O.Found.i(cq), O.Found.i(ms),
     O.Found.i(ms2), O.Found.i(mt), O.Found.i(st), O.Found.i(su)]}


def ALLREDUCE() -> U32: O.Ops.value(O.OpsALLREDUCE{})
def COPY() -> U32: O.Ops.value(O.OpsCOPY{})
def MSELECT() -> U32: O.Ops.value(O.OpsMSELECT{})

def mt_op.head.go(os: List<&2, O.Op>) -> U32:
  match os:
    case Nil{}: 4294967295
    case +o <> +_: O.Ops.value(o)

def mt_op.head(os: List<&2, O.Op>) -> U32:
  mt_op.head.go(os)

def mt_op.of(os: List<&2, O.Op>) -> U32:
  mt_op.head(os)

def mt_entry(ts: List<&2, O.PMEntry>, i: Nat) -> O.PMEntry:
  Maybe.default(&2, O.PMEntry, List.get(&2, O.PMEntry, ts, i), O.PMEntry{999, Nil{}, Nil{}})

def mt_op(ts: List<&2, O.PMEntry>, i: Nat) -> U32:
  mt_op.of(O.PMEntry.ops(mt_entry(ts, i)))

def SHRINKV() -> U32: O.Ops.value(O.OpsSHRINK{})
def mu_head_sh(sh: List<&2, Sh>) -> Sh:
  Maybe.default(&2, Sh, List.head(&2, Sh, sh), Sh{0, 0})

def mu_at_sh(sh: List<&2, Sh>, i: Nat) -> Sh:
  Maybe.default(&2, Sh, List.get(&2, Sh, sh, i), Sh{0, 0})

# THE SHARDING ROWS -- `UOp.sharding` (ops.py:707) and `UOp.axis` (:717-726) read

def s1(n: U32) -> List<&2, U32>: [n]
def s2(a: U32, b: U32) -> List<&2, U32>: [a, b]
def s3(a: U32, b: U32, c: U32) -> List<&2, U32>: [a, b, c]
def nil32() -> List<&2, U32>: Nil{}

def sh(a: U32) -> List<&2, O.Sint>: [F.sint_of(a)]
def bs2(a: List<&2, O.Sint>, b: List<&2, O.Sint>) -> Maybe<&2, List<&2, O.Sint>>:
  mu_out_shape([a, b])

def bs3(a: List<&2, O.Sint>, b: List<&2, O.Sint>, c: List<&2, O.Sint>) -> Maybe<&2, List<&2, O.Sint>>:
  mu_out_shape([a, b, c])

def defs(m: Maybe<&2, List<&2, O.Sint>>) -> List<&2, O.Sint>:
  Maybe.default(&2, List<&2, O.Sint>, m, Nil{})

def defu(m: Maybe<&2, List<&2, U32>>) -> List<&2, U32>:
  Maybe.default(&2, List<&2, U32>, m, Nil{})

def slen(xs: List<&2, O.Sint>) -> U32:
  U32.from_nat(List.length(&2, O.Sint, xs))

def bsn.go(refused: Bool, m: Maybe<&2, List<&2, O.Sint>>) -> U32:
  match refused:
    case True{} : 0
    case False{}: slen(defs(m))

def bsn(+m: Maybe<&2, List<&2, O.Sint>>) -> U32:
  bsn.go(mu_bs_none(m), m)

def bsn2(m: Maybe<&2, List<&2, U32>>) -> U32:
  U32.from_nat(mu_len(defu(m)))

def refu(m: Maybe<&2, List<&2, U32>>) -> U32:
  yes(Maybe.is_none(&2, List<&2, U32>, m))

def bx_n(m: Maybe<&2, List<&2, U32>>) -> U32:
  bsn2(m)

def bx_a0(m: Maybe<&2, List<&2, U32>>) -> U32:
  mu_at(defu(m), 0n)

def ml_none() -> Maybe<&2, U32>: None{}
def ml_some(n: U32) -> Maybe<&2, U32>: Some{n}

def one_sh(ax: U32, n: U32) -> List<&2, Sh>: [Sh{ax, n}]
def two_sh(ax: U32, n: U32, bx: U32, m: U32) -> List<&2, Sh>: [Sh{ax, n}, Sh{bx, m}]

def shrd(sh: List<&2, Sh>, na: U32) -> Rd:
  rd_split(sh, na)

def rdo0(r: Rd) -> U32: mu_at(Rd.off(r), 0n)
def rdo1(r: Rd) -> U32: mu_at(Rd.off(r), 1n)
def rdo_n(r: Rd) -> U32: U32.from_nat(mu_len(Rd.off(r)))

def rsa(xs: List<&2, U32>) -> List<&2, U32>: rs_acc(xs)
def rsa1(xs: List<&2, U32>) -> U32: mu_at(rs_acc(xs), 1n)
def rsa2(xs: List<&2, U32>) -> U32: mu_at(rs_acc(xs), 2n)
def rsa3(xs: List<&2, U32>) -> U32: mu_at(rs_acc(xs), 3n)
def rsa_n(xs: List<&2, U32>) -> U32: U32.from_nat(mu_len(rs_acc(xs)))

def mu_bs_none2(m: Maybe<&2, Nat>) -> Bool:
  Maybe.is_none(&2, Nat, m)

def ns2(dims: List<&2, U32>, axes: List<&2, U32>, cs: List<&2, U32>) -> Ns:
  Ns{dims, axes, cs}

def marg1(s: U32, l: U32) -> List<&2, Bd>: [Bd{s, l}]
def marg2(s: U32, l: U32, t: U32, m: U32) -> List<&2, Bd>: [Bd{s, l}, Bd{t, m}]

def pd_head(ms: List<&2, Bd>) -> Bd:
  Maybe.default(&2, Bd, List.head(&2, Bd, ms), Bd{0, 0})

def pd_at(ms: List<&2, Bd>, i: Nat) -> Bd:
  mu_bd_at(ms, i)

def pd_l0(ms: List<&2, Bd>) -> U32: Bd.l(pd_head(ms))
def pd_s0(ms: List<&2, Bd>) -> U32: Bd.s(pd_head(ms))
def pd_l1(ms: List<&2, Bd>) -> U32: Bd.l(pd_at(ms, 1n))
def blen(xs: List<&2, Bd>) -> U32:
  U32.from_nat(List.length(&2, Bd, xs))

def pb0(pb: List<&2, Bd>) -> U32: Bd.s(pd_head(pb))
def pbl0(pb: List<&2, Bd>) -> U32: Bd.l(pd_head(pb))
def pbat(pb: List<&2, Bd>, i: Nat) -> U32: Bd.s(mu_bd_at(pb, i))
def pbn(pb: List<&2, Bd>) -> U32: U32.from_nat(List.length(&2, Bd, pb))

def cxn(k: List<&2, U32>) -> U32: U32.from_nat(mu_len(k))

# TODO(p3) ops.py:1094  symbol=_min_max  -- `UOp._min_max` is DECLARED here and
