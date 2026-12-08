

#    op.py:64 is `{2i: i for i in range(64)}`, so `get(1, 0)` is `0` AND `1` IS

import Base
import ./../../helpers.bend as H
import ./../../LAWS/spec.bend as S
import ./../../uop/ops.bend as O
import ./../../uop/fold.bend as F

type Hit is Data:
  Hit{ar: O.Arena, i: U32, on: U32, tg: U32}

def Hit.ar(+x: Hit) -> O.Arena:
  match x:
    case Hit{ar, i, on, tg}: ar

def Hit.i(+x: Hit) -> U32:
  match x:
    case Hit{ar, i, on, tg}: i

def Hit.on(+x: Hit) -> U32:
  match x:
    case Hit{ar, i, on, tg}: on

def miss(+ar: O.Arena) -> Hit:
  Hit{ar, 0, 0, 0}

def dc_has.go(+v: U32) -> Bool:
  match v:
    case _: True{}

def dc_has(m: Maybe<&2, U32>) -> Bool:
  match m:
    case Some{+v}: dc_has.go(v)
    case None{}: False{}

def dc_ival.go(m: Maybe<&2, U32>,+k: U32) -> U32:
  match m:
    case Some{+v}: v
    case None{}: k

def dc_ival(m: Maybe<&2, U32>) -> U32:
  dc_ival.go(m, 0)

# `UPat.const(1)` on op.py:125 matches `C(1.0)`, because Python's `1 == 1.0` and
def dc_is_one.go(+v: O.Const) -> Bool:
  match v:
    case O.CInt{i}: U32.is_eq(H.lo32(i), 1)
    case O.CFloat{f}: F32.is_eq(f, 1.0)
    case O.CBool{b}: b
    case O.CInvalid{}: False{}

def dc_is_one.arg(+arg: O.Arg) -> Bool:
  match arg:
    case O.APy{v}: dc_is_one.go(v)
    case _: False{}

def dc_is_one(+ar: O.Arena,+u: U32) -> Bool:
  dc_is_one.arg(O.Node.arg(O.Arena.node(ar, u)))

# `powers_of_two` -- op.py:64, and the two READS of it, which differ.

def dc_pow2.bit(+c: U32) -> U32:
  U32.and(c, U32.sub(c, 1))

def dc_pow2.is(+c: U32) -> Bool:
  Bool.and(U32.is_ge(c, 2), U32.is_zero(dc_pow2.bit(c)))

def dc_pow2.go(+ok: Bool, +c: U32) -> U32:
  match ok:
    case True{}: U32.from_nat(U32.log2(c))
    case False{}: 0

def dc_pow2(+c: U32) -> U32:
  dc_pow2.go(dc_pow2.is(c), c)

def dc_is_pow2.go(+ok: Bool, +c: U32) -> Bool:
  match ok:
    case True{}: True{}
    case False{}: U32.is_eq(c, 1)

def dc_is_pow2(+c: U32) -> Bool:
  dc_is_pow2.go(dc_pow2.is(c), c)

# `1 << k`, the `x.const_like(1<<n.val)` of op.py:121 and the `-c` of op.py:112
def dc_powi(+n: U32) -> U32:
  U32.shln(1, U32.to_nat(n))

def dc_dt.uint(+c: S.Cls) -> Bool:
  match c:
    case S.CUint{}: True{}
    case _: False{}

def dc_dt.bool(+c: S.Cls) -> Bool:
  match c:
    case S.CBool{}: True{}
    case _: False{}

def dc_dt.flt(+c: S.Cls) -> Bool:
  match c:
    case S.CFloat{}: True{}
    case _: False{}

def dc_side.go(+s0: Bool,+s1: Bool) -> U32:
  match s0 s1:
    case True{} False{}: 0
    case False{} True{}: 1
    case _ _: 2

def dc_pick(+ar: O.Arena,+u: U32,+which: U32) -> U32:
  match which:
    case 0: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)
    case _: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)

def dc_alu2(+ar: O.Arena,+op: O.Op,+x: U32,+y: U32) -> O.Found:
  O.UOp.new(ar, op, [x, y], O.ANone{}, O.TNone{})

def dc_alu3(+ar: O.Arena,+op: O.Op,+x: U32,+y: U32,+z: U32) -> O.Found:
  O.UOp.new(ar, op, [x, y, z], O.ANone{}, O.TNone{})

def dc_cast(+ar: O.Arena,+x: U32,+dt: S.Dt) -> O.Found:
  O.UOp.new(ar, O.OpsCAST{}, [x], O.ADt{dt}, O.TNone{})

def dc_cint(+ar: O.Arena,+v: U32) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_i32(v)}}, O.TNone{})

def dc_cflt(+ar: O.Arena,+v: F32) -> O.Found:
  O.UOp.new(ar, O.OpsCONST{}, Nil{}, O.APy{O.CFloat{v}}, O.TNone{})

def dc_m1(+ar: O.Arena,+y: U32) -> O.Found:
  +cm = dc_cint(ar, H.i32_neg(1))
  dc_alu2(O.Found.ar(cm), O.OpsMUL{}, y, O.Found.i(cm))

def dc_sub(+ar: O.Arena,+x: U32,+y: U32) -> O.Found:
  +m = dc_m1(ar, y)
  dc_alu2(O.Found.ar(m), O.OpsADD{}, x, O.Found.i(m))

def dc_shr(+ar: O.Arena,+x: U32,+v: U32) -> O.Found:
  +cv = dc_cint(ar, v)
  dc_alu2(O.Found.ar(cv), O.OpsSHR{}, x, O.Found.i(cv))

def dc_shl(+ar: O.Arena,+x: U32,+v: U32) -> O.Found:
  +cv = dc_cint(ar, v)
  dc_alu2(O.Found.ar(cv), O.OpsSHL{}, x, O.Found.i(cv))

# `x & (c - 1)` -- op.py:74's `c.val-1` is a Python int, so it is a CONST.
def dc_band(+ar: O.Arena,+x: U32,+k: U32) -> O.Found:
  +ck = dc_cint(ar, k)
  dc_alu2(O.Found.ar(ck), O.OpsAND{}, x, O.Found.i(ck))

def dc_cplus(+ar: O.Arena,+c: U32) -> O.Found:
  +c1 = dc_cint(ar, 1)
  dc_alu2(O.Found.ar(c1), O.OpsADD{}, c, O.Found.i(c1))

# `(a < 0).ne(b < 0)` -- the tail of op.py:56 and the middle of op.py:62. `ne`

def dc_sgn(+a: O.Found,+b: U32) -> O.Found:
  +z = dc_cint(O.Found.ar(a), 0)
  +la = dc_alu2(O.Found.ar(z), O.OpsCMPLT{}, O.Found.i(a), O.Found.i(z))
  +lb = dc_alu2(O.Found.ar(la), O.OpsCMPLT{}, b, O.Found.i(z))
  dc_alu2(O.Found.ar(lb), O.OpsCMPNE{}, O.Found.i(la), O.Found.i(lb))

# `a.alu(TRUNCMOD, b).ne(0)`
def dc_cmod_ne(+ar: O.Arena,+a: U32,+b: U32) -> O.Found:
  +r = dc_alu2(ar, O.OpsTRUNCMOD{}, a, b)
  +z = dc_cint(O.Found.ar(r), 0)
  dc_alu2(O.Found.ar(z), O.OpsCMPNE{}, O.Found.i(r), O.Found.i(z))

def dc_minopt.go(a: Maybe<&2, U32>, +w: U32) -> Maybe<&2, U32>:
  match a:
    case Some{+v}: Some{U32.min(v, w)}
    case None{}: None{}

def dc_minopt.put(a: Maybe<&2, U32>, b: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match b:
    case Some{+w}: dc_minopt.go(a, w)
    case None{}: a

def dc_vmax.hi(m: Maybe<&2, O.PyRange>) -> Maybe<&2, U32>:
  match m:
    case Some{O.PyRange{lo, hi}}: Some{H.lo32(hi)}
    case None{}: None{}

def dc_vmax.const.go(m: Maybe<&2, U32>, lim: Maybe<&2, U32>) -> Maybe<&2, U32>:
  dc_minopt.put(m, lim)

def dc_vmax.param.go(+arg: O.Arg, lim: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match arg:
    case O.AParam{pa}: dc_minopt.put(dc_vmax.hi(O.ParamArg.vmin_vmax(pa)), lim)
    case _: None{}

# `min(x.vmax, x.dtype.max)` -- op.py:22's walrus.
def dc_dtmax(m: Maybe<&2, S.Dt>) -> Maybe<&2, U32>:
  match m:
    case Some{d}: S.Dt.max(d)
    case None{}: None{}

# `vmax < d` -- op.py:22. The answer is `x.const_like(0)`, which is a CONST and
def dc_idiv.zero(+ar: O.Arena,+x: U32,+d: U32,+small: Bool) -> Maybe<&2, O.Found>:
  match small:
    case True{}: Some{dc_cint(ar, 0)}
    case False{}: None{}

def dc_idiv.go(+ar: O.Arena,+x: U32,+d: U32,+bad: Bool,+small: Bool) -> Maybe<&2, O.Found>:
  match bad:
    case True{}: None{}
    case False{}: dc_idiv.zero(ar, x, d, small)

def dc_tfg.pick(even: Bool, +a: List<&2, U32>, +b: List<&2, U32>) -> List<&2, U32>:
  match even:
    case True{}: a
    case False{}: b

def dc_tf_half(+ar: O.Arena,+x: U32,+hi: Bool) -> O.Found:
  match hi:
    case True{}: dc_cast(O.Found.ar(dc_shr(ar, x, 32)), x, S.uint32())
    case False{}: dc_cast(ar, x, S.uint32())

# `(xr[1].cast(uint64) << 32) | xr[0].cast(uint64)` -- op.py:50. Two CASTS to
def dc_tf_join(+ar: O.Arena,+hi: U32,+lo: U32) -> O.Found:
  +a = dc_cast(ar, hi, S.uint64())
  +b = dc_cast(O.Found.ar(a), lo, S.uint64())
  +s = dc_shl(O.Found.ar(b), O.Found.i(a), 32)
  dc_alu2(O.Found.ar(s), O.OpsOR{}, O.Found.i(s), O.Found.i(b))

def tf_split_str.go(m: Maybe<&1, U32 & U32>) -> String:
  match m:
    case Some{(h, l)}: H.i64_show(h, l)
    case None{}: "none"

def dc_isn2(+ar: O.Arena,+u: U32) -> Bool:
  U32.is_eq(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u)))), 2)

# THE LATE TABLE -- op.py:81-126. EIGHTEEN rules, and `disable_fast_idiv`

def dc_l_tab(+fast: Bool) -> O.PMEntrys:
  match fast:
    case True{}: O.PMEntrys{[O.PMEntry{0,  [O.OpsAND{}],        [O.OpsCMPNE{}]},                  # 85
                           O.PMEntry{1,  [O.OpsMUL{}],        [O.OpsCONST{}]},                  # 88
                           O.PMEntry{2,  [O.OpsTRUNCDIV{}],       [O.OpsCONST{}]},                  # 91
                           O.PMEntry{3,  [O.OpsTRUNCDIV{}],       [O.OpsCONST{}]},                  # 94
                           O.PMEntry{6,  [O.OpsMUL{}],        [O.OpsCONST{}]},                  # 105
                           O.PMEntry{7,  [O.OpsADD{}],        [O.OpsNEG{}]},                    # 106
                           O.PMEntry{8,  [O.OpsCMPNE{}],      [O.OpsCMPLT{}, O.OpsCONST{}]},    # 110
                           O.PMEntry{9,  [O.OpsCMPNE{}],      [O.OpsCMPLT{}, O.OpsCONST{}]},    # 111
                           O.PMEntry{10, [O.OpsCMPLT{}],      [O.OpsMUL{}]},                    # 112
                           O.PMEntry{11, [O.OpsCMPLT{}],      [O.OpsCONST{}, O.OpsMUL{}]},      # 113
                           O.PMEntry{12, [O.OpsAND{}],        [O.OpsCMPLT{}]},                  # 114
                           O.PMEntry{13, [O.OpsCMPNE{}],      [O.OpsCMPNE{}, O.OpsCONST{}]},    # 117
                           O.PMEntry{14, [O.OpsADD{}],        [O.OpsMUL{}]},                    # 119
                           O.PMEntry{15, [O.OpsADD{}],        [O.OpsSHL{}]},                    # 121
                           O.PMEntry{16, [O.OpsRECIP{}], Nil{}},                           # 124
                           O.PMEntry{17, [O.OpsMUL{}],        [O.OpsFDIV{}]},                   # 125
                           O.PMEntry{18, [O.OpsMAX{}],        Nil{}}]}                         # 83
    case False{}: O.PMEntrys{[O.PMEntry{0,  [O.OpsAND{}],        [O.OpsCMPNE{}]},                 # 85
                            O.PMEntry{1,  [O.OpsMUL{}],        [O.OpsCONST{}]},                 # 88
                            O.PMEntry{2,  [O.OpsTRUNCDIV{}],       [O.OpsCONST{}]},                 # 91
                            O.PMEntry{3,  [O.OpsTRUNCDIV{}],       [O.OpsCONST{}]},                 # 94
                            O.PMEntry{4,  [O.OpsTRUNCDIV{}],       [O.OpsCONST{}]},                 # 99
                            O.PMEntry{5,  [O.OpsTRUNCMOD{}],       [O.OpsCONST{}]},                 # 102
                            O.PMEntry{6,  [O.OpsMUL{}],        [O.OpsCONST{}]},                 # 105
                            O.PMEntry{7,  [O.OpsADD{}],        [O.OpsNEG{}]},                   # 106
                            O.PMEntry{8,  [O.OpsCMPNE{}],      [O.OpsCMPLT{}, O.OpsCONST{}]},   # 110
                            O.PMEntry{9,  [O.OpsCMPNE{}],      [O.OpsCMPLT{}, O.OpsCONST{}]},   # 111
                            O.PMEntry{10, [O.OpsCMPLT{}],      [O.OpsMUL{}]},                   # 112
                            O.PMEntry{11, [O.OpsCMPLT{}],      [O.OpsCONST{}, O.OpsMUL{}]},     # 113
                            O.PMEntry{12, [O.OpsAND{}],        [O.OpsCMPLT{}]},                 # 114
                            O.PMEntry{13, [O.OpsCMPNE{}],      [O.OpsCMPNE{}, O.OpsCONST{}]},   # 117
                            O.PMEntry{14, [O.OpsADD{}],        [O.OpsMUL{}]},                   # 119
                            O.PMEntry{15, [O.OpsADD{}],        [O.OpsSHL{}]},                   # 121
                            O.PMEntry{16, [O.OpsRECIP{}], Nil{}},                          # 124
                            O.PMEntry{17, [O.OpsMUL{}],        [O.OpsFDIV{}]},                  # 125
                            O.PMEntry{18, [O.OpsMAX{}],        Nil{}}]}                        # 83

def dc_one(+which: U32) -> Bool:
  U32.is_lt(which, 2)

def dc_other(+ar: O.Arena,+u: U32,+which: U32) -> U32:
  match which:
    case 0: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)
    case _: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)

# Is node `s` a `CMPLT(a, b)`?
def dc_is_lt(+ar: O.Arena,+s: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, s)), O.OpsCMPLT{}), dc_isn2(ar, s))

# ---- rule 0 -- op.py:85-86. `!x & !y -> !(x|y)`.
def dc_l0.x(+ar: O.Arena,+u: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), U32.to_nat(0)), 0)

def dc_l0.y(+ar: O.Arena,+u: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), U32.to_nat(0)), 0)

# The scrutinee of the `logical_not`, which is `x` itself.
def dc_l0.x2(+ar: O.Arena,+s: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(0)), 0)

# ---- rule 1 -- op.py:88. `x * 2y -> x << y`. MUL is an `is_any`, so the
def dc_l1.put(+ar: O.Arena,+x: U32,+v: U32) -> Maybe<&2, O.Found>:
  Some{dc_shl(ar, x, v)}

def dc_l5.mul(+ar: O.Arena,+self: U32,+q: O.Found) -> O.Found:
  +m = dc_alu2(ar, O.OpsMUL{}, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0), O.Found.i(q))
  dc_sub(O.Found.ar(m), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), O.Found.i(m))

def dc_negside(+ar: O.Arena,+u: U32) -> U32:
  dc_side.go(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), O.OpsNEG{}),
             O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), O.OpsNEG{}))

def dc_l7.x(+ar: O.Arena,+self: U32) -> U32:
  dc_other(ar, self, dc_negside(ar, self))

def dc_l12.c1(+ar: O.Arena,+self: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(0)), 0)

def dc_l12.c2(+ar: O.Arena,+self: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))), U32.to_nat(1)), 0)

def dc_l12.x(+ar: O.Arena,+self: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(1)), 0)

def dc_l13.x(+ar: O.Arena,+self: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(0)), 0)

def dc_l13.y(+ar: O.Arena,+self: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(1)), 0)

def dc_mulside(+ar: O.Arena,+u: U32) -> U32:
  dc_side.go(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), O.OpsMUL{}),
             O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), O.OpsMUL{}))

def dc_l14.c(+ar: O.Arena,+self: U32) -> U32:
  dc_other(ar, self, dc_mulside(ar, self))

def dc_shlside(+ar: O.Arena,+u: U32) -> U32:
  dc_side.go(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), O.OpsSHL{}),
             O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), O.OpsSHL{}))

def dc_l16.pat(+ar: O.Arena,+self: U32) -> Bool:
  O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsRECIP{})

def dc_l16.one(+ar: O.Arena) -> U32:
  O.Found.i(dc_cflt(ar, 1.0))

def dc_fdside(+ar: O.Arena,+u: U32) -> U32:
  dc_side.go(O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))), O.OpsFDIV{}),
             O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), O.OpsFDIV{}))

def dc_s_fold.new(+ar: O.Arena, m: Maybe<&2, O.Found>,+tag: U32) -> Hit:
  match m:
    case Some{+f}: Hit{O.Found.ar(f), O.Found.i(f), 1, tag}
    case None{}: Hit{ar, 0, 0, 0}

# rule that hands back the node it was given does not fire (ops.py:1610's `ret
def dc_s_fold.go(+on: U32, +acc: Hit,+tag: U32, m: Maybe<&2, O.Found>) -> Hit:
  match on:
    case 1: acc
    case _: dc_s_fold.new(Hit.ar(acc), m, tag)

def dc_s_fold(+acc: Hit,+tag: U32, m: Maybe<&2, O.Found>) -> Hit:
  dc_s_fold.go(Hit.on(acc), acc, tag, m)

def dc_l_fold.new(+ar: O.Arena, m: Maybe<&2, O.Found>,+tag: U32) -> Hit:
  match m:
    case Some{+f}: Hit{O.Found.ar(f), O.Found.i(f), 1, tag}
    case None{}: Hit{ar, 0, 0, 0}

def dc_l_fold.go(+on: U32, +acc: Hit,+tag: U32, m: Maybe<&2, O.Found>) -> Hit:
  match on:
    case 1: acc
    case _: dc_l_fold.new(Hit.ar(acc), m, tag)

def dc_l_fold(+acc: Hit,+tag: U32, m: Maybe<&2, O.Found>) -> Hit:
  dc_l_fold.go(Hit.on(acc), acc, tag, m)

# them out against ops.py:1015's `ParamArg(-1, dtype, name=name,
def dcp.range(+dt: S.Dt,+nm: String,+lo: U32,+vmax: U32) -> O.ParamArg:
  O.ParamArg{0, dt, Some{O.PyRange{H.i64_of_i32(lo), H.i64_of_i32(vmax)}}, Some{nm}, S.AGlobal{}, None{}, False{}, None{}, None{}, False{}, None{}, None{}}

def dcp(+dt: S.Dt,+nm: String) -> O.ParamArg:
  dcp.range(dt, nm, 0, 100)

def dc_lab.name(m: Maybe<&2, String>,+k: String) -> String:
  match m:
    case Some{+s}: String.concat(["P", s])
    case None{}: k

def dc_lab.bool(+b: Bool) -> String:
  match b:
    case True{}: "C(True)"
    case False{}: "C(False)"

def dc_rejlen(m: Maybe<&2, O.PMEntry>,+k: U32) -> U32:
  match m:
    case Some{+e}: U32.from_nat(List.length(&2, O.Op, O.PMEntry.rej(e)))
    case None{}: k

def Hit.tg(+x: Hit) -> U32:
  match x:
    case Hit{ar, i, on, tg}: tg

def dc_alu1(+ar: O.Arena,+op: O.Op,+x: U32) -> O.Found:
  O.UOp.new(ar, op, [x], O.ANone{}, O.TNone{})

# `c - 1` and `c + 1` for op.py:95 and op.py:110/111/115. `x < (UOp - 1)` is
def dc_cminus(+ar: O.Arena,+c: U32) -> O.Found:
  +c1 = dc_cint(ar, 1)
  +m = dc_m1(O.Found.ar(c1), O.Found.i(c1))
  dc_alu2(O.Found.ar(m), O.OpsADD{}, c, O.Found.i(m))

# `x.alu(op)` -- op.py:105, a UNARY alu and the only NEG in the file.
def dc_neg(+ar: O.Arena,+x: U32) -> O.Found:
  dc_alu1(ar, O.OpsNEG{}, x)

def dc_l5.build(+ar: O.Arena,+self: U32, m: Maybe<&2, O.Found>) -> Maybe<&2, O.Found>:
  match m:
    case Some{+q}: Some{dc_l5.mul(ar, self, q)}
    case None{}: None{}

# ---- rule 6 -- op.py:105. `x * -1 -> x.alu(NEG)`. `MUL` is an `is_any`, and the
def dc_l6.put(+ar: O.Arena,+x: U32) -> Maybe<&2, O.Found>:
  Some{dc_neg(ar, x)}

def dc_l7.pat(+ar: O.Arena,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsADD{}),
    Bool.and(dc_isn2(ar, self), dc_one(dc_negside(ar, self))))

# THE IDENTITY CHECK, on its own so the mutation table has one row to move.
def dc_l12.same(+ar: O.Arena,+self: U32) -> Bool:
  U32.is_eq(dc_l12.x(ar, self), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))), U32.to_nat(0)), 0))

# ---- rule 13 -- op.py:117. `x.ne(y) -> x.alu(CMPEQ, y)`. The pattern is
def dc_l13.go(+ar: O.Arena,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_alu2(ar, O.OpsCMPEQ{}, dc_l13.x(ar, self), dc_l13.y(ar, self))}
    case False{}: None{}

def dc_l14.pat(+ar: O.Arena,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsADD{}),
    Bool.and(dc_isn2(ar, self), dc_one(dc_mulside(ar, self))))

# ---- rule 16 -- op.py:124. `x.reciprocal() -> UOp.const(1.0).alu(FDIV, x)`. A
def dc_l16.go(+ar: O.Arena,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_alu2(ar, O.OpsFDIV{}, dc_l16.one(ar), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))}
    case False{}: None{}

def dc_l16(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l16.go(F.Folded.ar(fx), self, dc_l16.pat(F.Folded.ar(fx), self))

def dc_l17.pat(+ar: O.Arena,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsMUL{}),
    Bool.and(dc_isn2(ar, self), dc_one(dc_fdside(ar, self))))

def dc_entry_l(+n: U32) -> Maybe<&2, O.PMEntry>:
  List.get(&2, O.PMEntry, O.PMEntrys.es(dc_l_tab(False{})), U32.to_nat(n))

def dc_rejstr.first(+acc: String) -> Bool:
  U32.is_eq(U32.from_nat(String.length(acc)), 0)

def dc_rejstr.put(+l: List<&2, O.Op>) -> String:
  match l:
    case Nil{}: "-"
    case _: ""

def dc_l15.c(+ar: O.Arena, +self: U32) -> U32:
  dc_other(ar, self, dc_shlside(ar, self))

def dc_arity1(+ar: O.Arena, +u: U32) -> U32:
  U32.sub(U32.min(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u)))), 3), 1)

# `x.ne(True)` -- mixin/elementwise.py:333, a CMPNE and nothing else. The
def dc_ne(+ar: O.Arena, +x: U32, +y: U32) -> O.Found:
  dc_alu2(ar, O.OpsCMPNE{}, x, y)

def dc_lnot(+ar: O.Arena, +x: U32) -> O.Found:
  +c = dc_cint(ar, 1)
  dc_ne(O.Found.ar(c), x, O.Found.i(c))

def dc_l0.put(+ar: O.Arena,+self: U32) -> Maybe<&2, O.Found>:
  +o = dc_alu2(ar, O.OpsOR{}, dc_l0.x(ar, self), dc_l0.y(ar, self))
  Some{dc_lnot(O.Found.ar(o), O.Found.i(o))}

def dc_l0.go(+fx: F.Folded,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: dc_l0.put(F.Folded.ar(fx), self)
    case False{}: None{}

# `x.eq(c1+1)` is `eq` = `ne(...).logical_not()` (mixin/elementwise.py:336), so
def dc_l12.build(+ar: O.Arena,+self: U32) -> O.Found:
  +s = dc_cplus(ar, dc_l12.c1(ar, self))
  +n = dc_alu2(O.Found.ar(s), O.OpsCMPNE{}, dc_l12.x(ar, self), O.Found.i(s))
  dc_lnot(O.Found.ar(n), O.Found.i(n))

def dc_l12.body(+ar: O.Arena,+self: U32,+val: Bool) -> Maybe<&2, O.Found>:
  match val:
    case True{}: Some{dc_l12.build(ar, self)}
    case False{}: None{}

# ---- rule 12 -- op.py:114-115. `(c1<x) & (x<c2) -> x.eq(c1+1)` if
def dc_l12.go(+ar: O.Arena,+fx: F.Folded,+self: U32,+ok: Bool,+val: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: dc_l12.body(ar, self, val)
    case False{}: None{}

def dc_val.go(+v: O.Const) -> Maybe<&2, U32>:
  match v:
    case O.CInt{i}: Some{H.lo32(i)}
    case O.CFloat{f}: None{}
    case O.CBool{b}: None{}
    case O.CInvalid{}: None{}

def dc_val.arg(+arg: O.Arg) -> Maybe<&2, U32>:
  match arg:
    case O.APy{v}: dc_val.go(v)
    case _: None{}

def dc_vmax.const(+arg: O.Arg, lim: Maybe<&2, U32>) -> Maybe<&2, U32>:
  dc_vmax.const.go(dc_val.arg(arg), lim)

def dc_vmax_of.go(+op: O.Op, +arg: O.Arg, lim: Maybe<&2, U32>) -> Maybe<&2, U32>:
  match op:
    case O.OpsCONST{}: dc_vmax.const(arg, lim)
    case O.OpsPARAM{}: dc_vmax.param.go(arg, lim)
    case _: None{}

def dc_vmax_of(+ar: O.Arena,+x: U32,+fx: F.Folded) -> Maybe<&2, U32>:
  dc_vmax_of.go(O.Node.op(O.Arena.node(ar, x)), O.Node.arg(O.Arena.node(ar, x)),
                dc_dtmax(F.fold.dt(F.Folded.ar(fx), F.Folded.t(fx), x)))

def dc_pick_side(+ar: O.Arena,+u: U32,+which: U32) -> U32:
  match which:
    case 1: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)
    case _: Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)

def dc_l7.y(+ar: O.Arena,+self: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, dc_pick_side(ar, self, dc_negside(ar, self)))), U32.to_nat(0)), 0)

def dc_l14.m(+ar: O.Arena,+self: U32) -> U32:
  dc_pick_side(ar, self, dc_mulside(ar, self))

def dc_l14.a(+ar: O.Arena,+self: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, dc_l14.m(ar, self))), U32.to_nat(0)), 0)

def dc_l14.b(+ar: O.Arena,+self: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, dc_l14.m(ar, self))), U32.to_nat(1)), 0)

def dc_l15.m(+ar: O.Arena,+self: U32) -> U32:
  dc_pick_side(ar, self, dc_shlside(ar, self))

def dc_l17.d(+ar: O.Arena,+self: U32) -> U32:
  dc_pick_side(ar, self, dc_fdside(ar, self))

def dc_l17.b(+ar: O.Arena,+self: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, dc_l17.d(ar, self))), U32.to_nat(1)), 0)

def dc_l17.pat2(+ar: O.Arena,+self: U32) -> Bool:
  dc_is_one(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, dc_l17.d(ar, self))), U32.to_nat(0)), 0))

# ---- rule 7 -- op.py:106. `x + (-y) -> x.alu(SUB, y)`. This is the ONE `SUB`
def dc_l7.go(+ar: O.Arena,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_alu2(ar, O.OpsSUB{}, dc_l7.x(ar, self), dc_l7.y(ar, self))}
    case False{}: None{}

def dc_l7(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l7.go(F.Folded.ar(fx), self, dc_l7.pat(F.Folded.ar(fx), self))

# ---- rules 14 and 15 -- op.py:119 and op.py:121. `a*b + c -> a.alu(MULACC,b,c)`
def dc_l14.go(+ar: O.Arena,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_alu3(ar, O.OpsMULACC{}, dc_l14.a(ar, self),
                                    dc_l14.b(ar, self), dc_l14.c(ar, self))}
    case False{}: None{}

def dc_l14(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l14.go(F.Folded.ar(fx), self, dc_l14.pat(F.Folded.ar(fx), self))

# ---- rule 17 -- op.py:125. `a * (1/b) -> a.alu(FDIV, b)`. MUL is an `is_any` and
def dc_l17.go(+ar: O.Arena,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_alu2(ar, O.OpsFDIV{}, dc_other(ar, self, dc_fdside(ar, self)),
                                    dc_l17.b(ar, self))}
    case False{}: None{}

def dc_l17.go2(+ar: O.Arena,+self: U32,+one: Bool) -> Maybe<&2, O.Found>:
  match one:
    case True{}: dc_l17.go(ar, self, dc_l17.pat(ar, self))
    case False{}: None{}

def dc_l17(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l17.go2(F.Folded.ar(fx), self, dc_l17.pat2(F.Folded.ar(fx), self))

def dc_dt.sint(+c: S.Cls) -> Bool:
  match c:
    case S.CSint{}: True{}
    case _: False{}

def dc_dt.cls(+c: S.Cls,+want: U32) -> Bool:
  match want:
    case 0: dc_dt.sint(c)
    case 1: dc_dt.uint(c)
    case 2: dc_dt.bool(c)
    case _: dc_dt.flt(c)

def dc_dt.of(m: Maybe<&2, S.Dt>,+want: U32) -> Bool:
  match m:
    case Some{+d}: dc_dt.cls(S.Dt.cls(d), want)
    case None{}: False{}

def dc_dt(+fx: F.Folded,+u: U32,+want: U32) -> Bool:
  dc_dt.of(F.fold.dt(F.Folded.ar(fx), F.Folded.t(fx), u), want)

# `_min_max` -- ops.py:1104. op.py's ONLY range read is

def dc_end.go(+le: Bool,+neg: Bool,+v: U32) -> Bool:
  match le:
    case True{}: Bool.or(neg, U32.is_zero(v))
    case False{}: Bool.not(neg)

def dc_const_end.go(m: Maybe<&2, U32>,+le: Bool) -> Bool:
  match m:
    case Some{+v}: dc_end.go(le, H.i32_is_neg(v), v)
    case None{}: False{}

def dc_const_end(+arg: O.Arg,+le: Bool) -> Bool:
  dc_const_end.go(dc_val.arg(arg), le)

def dc_range_end.put(+le: Bool,+lo: H.I64,+hi: H.I64) -> Bool:
  match le:
    case True{}: dc_end.go(True{}, H.i64_is_neg(hi), H.lo32(hi))
    case False{}: dc_end.go(False{}, H.i64_is_neg(lo), H.lo32(lo))

def dc_range_end.go(m: Maybe<&2, O.PyRange>,+le: Bool) -> Bool:
  match m:
    case Some{O.PyRange{lo, hi}}: dc_range_end.put(le, lo, hi)
    case None{}: False{}

def dc_param_end.go(+arg: O.Arg,+le: Bool) -> Bool:
  match arg:
    case O.AParam{pa}: dc_range_end.go(O.ParamArg.vmin_vmax(pa), le)
    case _: False{}

def dc_end.go2(+op: O.Op,+arg: O.Arg,+le: Bool) -> Bool:
  match op:
    case O.OpsCONST{}: dc_const_end(arg, le)
    case O.OpsPARAM{}: dc_param_end.go(arg, le)
    case _: False{}

# `x.vmin >= 0` (`le` False) and `x.vmax <= 0` (`le` True).
def dc_vmin(+ar: O.Arena,+u: U32) -> Bool:
  dc_end.go2(O.Node.op(O.Arena.node(ar, u)), O.Node.arg(O.Arena.node(ar, u)), False{})

def dc_vmax(+ar: O.Arena,+u: U32) -> Bool:
  dc_end.go2(O.Node.op(O.Arena.node(ar, u)), O.Node.arg(O.Arena.node(ar, u)), True{})

# op.py:55 and op.py:59 share, read on the ROOT of the pattern's two srcs.
def dc_both_nonneg(+ar: O.Arena,+a: U32,+b: U32) -> Bool:
  Bool.or(Bool.and(dc_vmin(ar, a), dc_vmin(ar, b)),
          Bool.and(dc_vmax(ar, a), dc_vmax(ar, b)))

# `floordiv_to_idiv` -- op.py:54-56. The short arm is the WHOLE of `a.alu(TRUNCDIV,

def dc_fd.gen(+ar: O.Arena,+a: U32,+b: U32) -> O.Found:
  +q = dc_alu2(ar, O.OpsTRUNCDIV{}, a, b)
  +nz = dc_cmod_ne(O.Found.ar(q), a, b)
  +s = dc_sgn(nz, b)
  +g = dc_alu2(O.Found.ar(s), O.OpsAND{}, O.Found.i(nz), O.Found.i(s))
  dc_sub(O.Found.ar(g), O.Found.i(q), O.Found.i(g))

def dc_fd.put(+ar: O.Arena,+a: U32,+b: U32,+short: Bool) -> O.Found:
  match short:
    case True{}: dc_alu2(ar, O.OpsTRUNCDIV{}, a, b)
    case False{}: dc_fd.gen(ar, a, b)

def floordiv_to_idiv(+ar: O.Arena,+a: U32,+b: U32) -> O.Found:
  dc_fd.put(ar, a, b, dc_both_nonneg(ar, a, b))

# `UPat.var("a")//UPat.var("b")` -- op.py:72. NO dtype conjunct and NO reject
def dc_s1.put(+ar: O.Arena,+self: U32) -> Maybe<&2, O.Found>:
  Some{floordiv_to_idiv(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))}

def dc_s1(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_s1.put(F.Folded.ar(fx), self)

# `floormod_to_mod` -- op.py:58-62. The comment at :61 is load-bearing and is

def dc_fm.gen(+ar: O.Arena,+a: U32,+b: U32) -> O.Found:
  +r = dc_alu2(ar, O.OpsTRUNCMOD{}, a, b)
  +nz = dc_cmod_ne(O.Found.ar(r), a, b)
  +s = dc_sgn(nz, b)
  +g = dc_alu2(O.Found.ar(s), O.OpsAND{}, O.Found.i(nz), O.Found.i(s))
  +z = dc_cint(O.Found.ar(g), 0)
  +w = dc_alu3(O.Found.ar(z), O.OpsWHERE{}, O.Found.i(g), b, O.Found.i(z))
  dc_alu2(O.Found.ar(w), O.OpsADD{}, O.Found.i(r), O.Found.i(w))

def dc_fm.put(+ar: O.Arena,+a: U32,+b: U32,+short: Bool) -> O.Found:
  match short:
    case True{}: dc_alu2(ar, O.OpsTRUNCMOD{}, a, b)
    case False{}: dc_fm.gen(ar, a, b)

def floormod_to_mod(+ar: O.Arena,+a: U32,+b: U32) -> O.Found:
  dc_fm.put(ar, a, b, dc_both_nonneg(ar, a, b))

# `UPat.var("a")%UPat.var("b")` -- op.py:75.
def dc_s3.put(+ar: O.Arena,+self: U32) -> Maybe<&2, O.Found>:
  Some{floormod_to_mod(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))}

def dc_s3(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_s3.put(F.Folded.ar(fx), self)

# `magicgu` -- op.py:9-18. Hacker's Delight chapter 10: the smallest `s` with
def dc_idiv.bad(+ar: O.Arena,+x: U32,+d: U32) -> Bool:
  Bool.or(dc_end.go(True{}, H.i32_is_neg(d), d), Bool.not(dc_vmin(ar, x)))

# op.py:23 `m, s = magicgu(vmax, d)` is the WALL (see the block above), and so is
def dc_idiv(+ar: O.Arena,+x: U32,+d: U32,+small: Bool) -> Maybe<&2, O.Found>:
  dc_idiv.go(ar, x, d, dc_idiv.bad(ar, x, d), small)

# `threefry2x32` -- op.py:38-50. FIVE groups of FOUR rounds, all 32-bit, and

type TFP is Data:
  TFP{f: O.Found, a: U32, b: U32}

def TFP.f(+x: TFP) -> O.Found:
  match x:
    case TFP{f, a, b}: f

def TFP.a(+x: TFP) -> U32:
  match x:
    case TFP{f, a, b}: a

def TFP.b(+x: TFP) -> U32:
  match x:
    case TFP{f, a, b}: b

def dc_tfr(+ar: O.Arena, +a: U32, +b: U32,+r: U32) -> TFP:
  +s = dc_alu2(ar, O.OpsADD{}, a, b)
  +l = dc_shl(O.Found.ar(s), b, r)
  +h = dc_shr(O.Found.ar(l), b, U32.sub(32, r))
  +t = dc_alu2(O.Found.ar(h), O.OpsADD{}, O.Found.i(l), O.Found.i(h))
  +x = dc_alu2(O.Found.ar(t), O.OpsXOR{}, O.Found.i(s), O.Found.i(t))
  TFP{x, O.Found.i(s), O.Found.i(x)}

def dc_tfr4(fuel: Nat,+st: TFP, +rs: List<&2, U32>) -> TFP:
  match fuel:
    case 0n: st
    case 1n+p:
      match rs:
        case Nil{}: dc_tfr4(p, st, rs)
        case r <> t: dc_tfr4(p, dc_tfr(O.Found.ar(TFP.f(st)), TFP.a(st), TFP.b(st), r), t)

def dc_tfg.keys.build(+st: TFP,+k0: U32,+k1: U32,+i: U32) -> TFP:
  +p = dc_alu2(O.Found.ar(TFP.f(st)), O.OpsADD{}, TFP.a(st), k0)
  +q = dc_alu2(O.Found.ar(p), O.OpsADD{}, TFP.b(st), k1)
  +ci = dc_cint(O.Found.ar(q), i)
  +r = dc_alu2(O.Found.ar(ci), O.OpsADD{}, O.Found.i(q), O.Found.i(ci))
  +c1 = dc_cint(O.Found.ar(r), 1)
  +s = dc_alu2(O.Found.ar(c1), O.OpsADD{}, O.Found.i(r), O.Found.i(c1))
  TFP{s, O.Found.i(p), O.Found.i(s)}

def dc_tfg.keys.put(+st: TFP, +ks: List<&2, U32>, i: U32, k0: U32,
                    m: Maybe<&2, U32>) -> TFP:
  match m:
    case Some{+k1}: dc_tfg.keys.build(st, k0, k1, i)
    case None{}: st

def dc_tfg.keys.next(+st: TFP, +ks: List<&2, U32>, +i: U32, +k0: U32) -> TFP:
  dc_tfg.keys.put(st, ks, i, k0,
                  List.get(&2, U32, ks, U32.to_nat(U32.mod(U32.add(i, 1), 3))))

def dc_tfg.keys.go(+st: TFP, +ks: List<&2, U32>,+i: U32, m: Maybe<&2, U32>) -> TFP:
  match m:
    case Some{+k0}: dc_tfg.keys.next(st, ks, i, k0)
    case None{}: st

def dc_tfg.keys(+st: TFP, +ks: List<&2, U32>,+i: U32) -> TFP:
  dc_tfg.keys.go(st, ks, i, List.get(&2, U32, ks, U32.to_nat(U32.mod(i, 3))))

def dc_tfg.step(+st: TFP, +i: U32, +ks: List<&2, U32>, +a: List<&2, U32>,
                +b: List<&2, U32>) -> TFP:
  dc_tfg.keys(dc_tfr4(4n, st, dc_tfg.pick(U32.is_even(i), a, b)), ks, i)

def dc_tfg(fuel: Nat, +st: TFP, +i: U32, +ks: List<&2, U32>, +a: List<&2, U32>,
          +b: List<&2, U32>) -> TFP:
  match fuel:
    case 0n: st
    case 1n+p: dc_tfg(p, dc_tfg.step(st, i, ks, a, b), U32.add(i, 1), ks, a, b)

type TFK is Data:
  TFK{f: O.Found, ks: List<&2, U32>}

def TFK.f(x: TFK) -> O.Found:
  match x:
    case TFK{f, ks}: f

def TFK.ks(x: TFK) -> List<&2, U32>:
  match x:
    case TFK{f, ks}: ks

# `ks = [key1, key0 ^ key1 ^ 0x1BD11BDA, key0]` -- op.py:44, and `ks[-1]` is
def dc_tf_ks(+ar: O.Arena,+key0: U32,+key1: U32) -> TFK:
  +c = dc_cint(ar, 468937178)
  +t = dc_alu2(O.Found.ar(c), O.OpsXOR{}, key0, key1)
  +m = dc_alu2(O.Found.ar(t), O.OpsXOR{}, O.Found.i(t), O.Found.i(c))
  TFK{m, [key1, O.Found.i(m), key0]}

# `xr:list[UOp] = [x0 + ks[-1], x1 + ks[0]]` -- op.py:45. `ks[-1]` is `ks[2]`
def dc_tf_init.build(+st: TFP, +k0: U32, +k1: U32) -> TFP:
  +p = dc_alu2(O.Found.ar(TFP.f(st)), O.OpsADD{}, TFP.a(st), k0)
  +q = dc_alu2(O.Found.ar(p), O.OpsADD{}, TFP.b(st), k1)
  TFP{q, O.Found.i(p), O.Found.i(q)}

def dc_tf_init.put(+st: TFP, +k0: U32, +ks: List<&2, U32>) -> TFP:
  match ks:
    case Nil{}: st
    case k1 <> _: dc_tf_init.build(st, k0, k1)

def dc_tf_init(+st: TFP, +ks: List<&2, U32>) -> TFP:
  match ks:
    case Nil{}: st
    case k0 <> t: dc_tf_init.put(st, k0, t)

# `threefry2x32` -- op.py:38-50, IN FULL. The only 64-bit step is `dc_tf_join`,
def threefry2x32(+ar: O.Arena,+x: U32,+key: U32) -> O.Found:
  +x0 = dc_tf_half(ar, x, False{})
  +x1 = dc_tf_half(O.Found.ar(x0), x, True{})
  +k0 = dc_tf_half(O.Found.ar(x1), key, False{})
  +k1 = dc_tf_half(O.Found.ar(k0), key, True{})
  +k = dc_tf_ks(O.Found.ar(k1), O.Found.i(k0), O.Found.i(k1))
  +st = dc_tf_init(TFP{TFK.f(k), O.Found.i(x0), O.Found.i(x1)}, TFK.ks(k))
  +r = dc_tfg(5n, st, 0, TFK.ks(k), [13, 15, 26, 6], [17, 29, 16, 24])
  dc_tf_join(O.Found.ar(TFP.f(r)), TFP.b(r), TFP.a(r))

# `UPat(Ops.THREEFRY, src=(UPat.var("x"), UPat.var("key")))` -- op.py:77. NO
def dc_s4.put(+ar: O.Arena,+self: U32) -> Maybe<&2, O.Found>:
  Some{threefry2x32(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))}

def dc_s4(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_s4.put(F.Folded.ar(fx), self)

def tf_split.arg(+arg: O.Arg) -> Maybe<&1, U32 & U32>:
  match arg:
    case O.APy{O.CInt{i}}: Some{H.data64(i)}
    case _: None{}

def tf_split(+ar: O.Arena,+x: U32) -> Maybe<&1, U32 & U32>:
  tf_split.arg(O.Node.arg(O.Arena.node(ar, x)))

def tf_split_str(+ar: O.Arena,+x: U32) -> String:
  tf_split_str.go(tf_split(ar, x))

# THE SIMPLIFYING TABLE -- op.py:66-78. FOUR rules, and the `ops` argument

def dc_s_tab(+shifts: Bool,+threefry: Bool) -> O.PMEntrys:
  match threefry:
    case True{}: O.PMEntrys{[O.PMEntry{0, [O.OpsDIV{}],  [O.OpsCONST{}]},              # 70
                            O.PMEntry{1, [O.OpsDIV{}],  Nil{}},                       # 72
                            O.PMEntry{2, [O.OpsMOD{}],  [O.OpsCONST{}]},              # 74
                            O.PMEntry{3, [O.OpsMOD{}],  Nil{}},                       # 75
                            O.PMEntry{4, [O.OpsTHREEFRY{}],  Nil{}}]}                      # 77
    case False{}: O.PMEntrys{[O.PMEntry{0, [O.OpsDIV{}], [O.OpsCONST{}]},              # 70
                             O.PMEntry{1, [O.OpsDIV{}], Nil{}},                        # 72
                             O.PMEntry{2, [O.OpsMOD{}], [O.OpsCONST{}]},              # 74
                             O.PMEntry{3, [O.OpsMOD{}], Nil{}}]}                      # 75

def dc_entry_s(+n: U32) -> Maybe<&2, O.PMEntry>:
  List.get(&2, O.PMEntry, O.PMEntrys.es(dc_s_tab(False{}, False{})), U32.to_nat(n))

def dc_side_of(+ar: O.Arena,+u: U32,+x0: Bool,+x1: Bool) -> U32:
  dc_side.go(x0, x1)

type Gate is Data:
  Gate{ar: O.Arena, rs: List<&2, U32>, tf: U32}

def Gate.ar(+g: Gate) -> O.Arena:
  match g:
    case Gate{ar, rs, tf}: ar

def Gate.rs(+g: Gate) -> List<&2, U32>:
  match g:
    case Gate{ar, rs, tf}: rs

def Gate.tf(+g: Gate) -> U32:
  match g:
    case Gate{ar, rs, tf}: tf

def root(+g: Gate,+n: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, Gate.rs(g), U32.to_nat(n)), 0)

def nroots(+g: Gate) -> U32:
  U32.from_nat(List.length(&2, U32, Gate.rs(g)))

def fixtures() -> Gate:
  +a = O.Arena.empty()
  +c0 = dc_cint(a, 0)
  +c1 = dc_cint(O.Found.ar(c0), 1)
  +c2 = dc_cint(O.Found.ar(c1), 2)
  +c3 = dc_cint(O.Found.ar(c2), 3)
  +c4 = dc_cint(O.Found.ar(c3), 4)
  +c5 = dc_cint(O.Found.ar(c4), 5)
  +c8 = dc_cint(O.Found.ar(c5), 8)
  +cm1 = dc_cint(O.Found.ar(c8), H.i32_neg(1))
  +cbig = dc_cint(O.Found.ar(cm1), 2147483647)
  +c2p = dc_cint(O.Found.ar(cbig), 2147483648)
  +c200 = dc_cint(O.Found.ar(c2p), 200)
  +c1f = dc_cflt(O.Found.ar(c200), 1.0)
  +ctx = O.UOp.new(O.Found.ar(c1f), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_hi_lo(19088743, 2309737967)}}, O.TNone{})
  +ctk = O.UOp.new(O.Found.ar(ctx), O.OpsCONST{}, Nil{}, O.APy{O.CInt{H.i64_of_hi_lo(4277000088, 1985229328)}}, O.TNone{})
  +pi = O.UOp.new(O.Found.ar(ctk), O.OpsPARAM{}, Nil{}, O.AParam{dcp.range(S.int32(), "i", H.i32_neg(20), 20)}, O.TNone{})
  +pz = O.UOp.new(O.Found.ar(pi), O.OpsPARAM{}, Nil{}, O.AParam{dcp.range(S.int32(), "z", 0, 100)}, O.TNone{})
  +pu = O.UOp.new(O.Found.ar(pz), O.OpsPARAM{}, Nil{}, O.AParam{dcp.range(S.uint32(), "u", 0, 40)}, O.TNone{})
  +pb = O.UOp.new(O.Found.ar(pu), O.OpsPARAM{}, Nil{}, O.AParam{dcp.range(S.boolean(), "b", 0, 1)}, O.TNone{})
  +pf = O.UOp.new(O.Found.ar(pb), O.OpsPARAM{}, Nil{}, O.AParam{dcp(S.single(), "f")}, O.TNone{})
  +pg = O.UOp.new(O.Found.ar(pf), O.OpsPARAM{}, Nil{}, O.AParam{dcp(S.single(), "g")}, O.TNone{})
  +pj = O.UOp.new(O.Found.ar(pg), O.OpsPARAM{}, Nil{}, O.AParam{dcp.range(S.int32(), "j", H.i32_neg(20), 20)}, O.TNone{})
  # the intermediates, in the oracle's construction order
  +nb = dc_lnot(O.Found.ar(pj), O.Found.i(pb))
  +i5 = dc_alu2(O.Found.ar(nb), O.OpsCMPLT{}, O.Found.i(pi), O.Found.i(c5))
  +n8 = dc_lnot(O.Found.ar(i5), O.Found.i(i5))
  +c5i = dc_alu2(O.Found.ar(n8), O.OpsCMPLT{}, O.Found.i(c5), O.Found.i(pi))
  +n9 = dc_lnot(O.Found.ar(c5i), O.Found.i(c5i))
  +ng = dc_neg(O.Found.ar(n9), O.Found.i(pi))
  +im1 = dc_alu2(O.Found.ar(ng), O.OpsMUL{}, O.Found.i(pi), O.Found.i(cm1))
  +m1i = dc_alu2(O.Found.ar(im1), O.OpsMUL{}, O.Found.i(cm1), O.Found.i(pi))
  +j3 = dc_alu2(O.Found.ar(m1i), O.OpsMUL{}, O.Found.i(pj), O.Found.i(c3))
  +cj = dc_alu2(O.Found.ar(j3), O.OpsMUL{}, O.Found.i(c3), O.Found.i(pj))
  +l1i = dc_alu2(O.Found.ar(cj), O.OpsCMPLT{}, O.Found.i(c1), O.Found.i(pi))
  +li3 = dc_alu2(O.Found.ar(l1i), O.OpsCMPLT{}, O.Found.i(pi), O.Found.i(c3))
  +l1j = dc_alu2(O.Found.ar(li3), O.OpsCMPLT{}, O.Found.i(c1), O.Found.i(pj))
  +lj3 = dc_alu2(O.Found.ar(l1j), O.OpsCMPLT{}, O.Found.i(pj), O.Found.i(c3))
  +nj = dc_alu2(O.Found.ar(lj3), O.OpsCMPNE{}, O.Found.i(pi), O.Found.i(pj))
  +n10 = dc_lnot(O.Found.ar(nj), O.Found.i(nj))
  +ij = dc_alu2(O.Found.ar(n10), O.OpsMUL{}, O.Found.i(pi), O.Found.i(pj))
  +sh3 = dc_shl(O.Found.ar(ij), O.Found.i(pi), 3)
  +rc = dc_alu1(O.Found.ar(sh3), O.OpsRECIP{}, O.Found.i(pf))
  +fd = dc_alu2(O.Found.ar(rc), O.OpsFDIV{}, O.Found.i(c1f), O.Found.i(pg))
  +anb = dc_alu2(O.Found.ar(fd), O.OpsAND{}, O.Found.i(nb), O.Found.i(nb))
  # s0..s8
  +r0 = dc_alu2(O.Found.ar(anb), O.OpsDIV{}, O.Found.i(pi), O.Found.i(c4))
  +r1 = dc_alu2(O.Found.ar(r0), O.OpsDIV{}, O.Found.i(pi), O.Found.i(c3))
  +r2 = dc_alu2(O.Found.ar(r1), O.OpsDIV{}, O.Found.i(pi), O.Found.i(c1))
  +r3 = dc_alu2(O.Found.ar(r2), O.OpsMOD{}, O.Found.i(pi), O.Found.i(c4))
  +r4 = dc_alu2(O.Found.ar(r3), O.OpsMOD{}, O.Found.i(pi), O.Found.i(c3))
  +r5 = dc_alu2(O.Found.ar(r4), O.OpsMOD{}, O.Found.i(pi), O.Found.i(c1))
  +r6 = dc_alu2(O.Found.ar(r5), O.OpsMOD{}, O.Found.i(pi), O.Found.i(c0))
  +r7 = dc_alu2(O.Found.ar(r6), O.OpsDIV{}, O.Found.i(pu), O.Found.i(c3))
  +r8 = dc_alu2(O.Found.ar(r7), O.OpsDIV{}, O.Found.i(pi), O.Found.i(c2p))
  # l0..l9
  +r9 = dc_alu2(O.Found.ar(r8), O.OpsMUL{}, O.Found.i(pi), O.Found.i(c4))
  +ra = dc_alu2(O.Found.ar(r9), O.OpsMUL{}, O.Found.i(pi), O.Found.i(c1))
  +rb = dc_alu2(O.Found.ar(ra), O.OpsMUL{}, O.Found.i(pi), O.Found.i(cm1))
  +rc2 = dc_alu2(O.Found.ar(rb), O.OpsMUL{}, O.Found.i(pi), O.Found.i(cbig))
  +rd = dc_alu2(O.Found.ar(rc2), O.OpsMUL{}, O.Found.i(pi), O.Found.i(c5))
  +re = dc_alu2(O.Found.ar(rd), O.OpsTRUNCDIV{}, O.Found.i(pu), O.Found.i(c4))
  +rf = dc_alu2(O.Found.ar(re), O.OpsTRUNCDIV{}, O.Found.i(pi), O.Found.i(c4))
  +rg = dc_alu2(O.Found.ar(rf), O.OpsTRUNCDIV{}, O.Found.i(pz), O.Found.i(c4))
  +rh = dc_alu2(O.Found.ar(rg), O.OpsTRUNCDIV{}, O.Found.i(pz), O.Found.i(c3))
  +ri = dc_alu2(O.Found.ar(rh), O.OpsTRUNCMOD{}, O.Found.i(pz), O.Found.i(c3))
  +rj = dc_alu2(O.Found.ar(ri), O.OpsADD{}, O.Found.i(pi), O.Found.i(ng))
  +rk = dc_alu2(O.Found.ar(rj), O.OpsCMPLT{}, O.Found.i(im1), O.Found.i(j3))
  +rl = dc_alu2(O.Found.ar(rk), O.OpsCMPLT{}, O.Found.i(im1), O.Found.i(c5))
  # l16..l19
  +rm = dc_alu2(O.Found.ar(rl), O.OpsAND{}, O.Found.i(l1i), O.Found.i(li3))
  +rn = dc_alu2(O.Found.ar(rm), O.OpsAND{}, O.Found.i(l1i), O.Found.i(lj3))
  +ro = dc_alu2(O.Found.ar(rn), O.OpsADD{}, O.Found.i(ij), O.Found.i(pi))
  +rp = dc_alu2(O.Found.ar(ro), O.OpsADD{}, O.Found.i(ij), O.Found.i(c4))
  +rq = dc_alu2(O.Found.ar(rp), O.OpsADD{}, O.Found.i(sh3), O.Found.i(pi))
  +rr = dc_alu2(O.Found.ar(rq), O.OpsMUL{}, O.Found.i(pf), O.Found.i(fd))
  +rM = dc_alu2(O.Found.ar(rr), O.OpsMUL{}, O.Found.i(pf), O.Found.i(fd))
  +rC = dc_alu2(O.Found.ar(rM), O.OpsCMPLT{}, O.Found.i(pi), O.Found.i(c4))
  +rs = dc_alu2(O.Found.ar(rC), O.OpsAND{}, O.Found.i(l1i), O.Found.i(rC))
  +rt = dc_alu2(O.Found.ar(rs), O.OpsMUL{}, O.Found.i(c4), O.Found.i(pi))
  +ru = dc_alu2(O.Found.ar(rt), O.OpsCMPLT{}, O.Found.i(m1i), O.Found.i(cj))
  # l27..l29
  +rv = dc_alu2(O.Found.ar(ru), O.OpsTRUNCDIV{}, O.Found.i(pz), O.Found.i(c200))
  +rw = dc_alu2(O.Found.ar(rv), O.OpsTRUNCDIV{}, O.Found.i(pz), O.Found.i(c0))
  +rx = dc_alu2(O.Found.ar(rw), O.OpsTRUNCDIV{}, O.Found.i(pi), O.Found.i(c3))
  +tf = dc_alu2(O.Found.ar(rx), O.OpsTHREEFRY{}, O.Found.i(ctx), O.Found.i(ctk))
  Gate{O.Found.ar(tf), [O.Found.i(r0), O.Found.i(r1), O.Found.i(r2), O.Found.i(r3), O.Found.i(r4), O.Found.i(r5), O.Found.i(r6), O.Found.i(r7), O.Found.i(r8), O.Found.i(anb), O.Found.i(r9), O.Found.i(ra), O.Found.i(rb), O.Found.i(rc2), O.Found.i(rd), O.Found.i(re), O.Found.i(rf), O.Found.i(rg), O.Found.i(rh), O.Found.i(ri), O.Found.i(rj), O.Found.i(n8), O.Found.i(n9), O.Found.i(rk), O.Found.i(rl), O.Found.i(rm), O.Found.i(rn), O.Found.i(n10), O.Found.i(ro), O.Found.i(rp), O.Found.i(rq), O.Found.i(rc), O.Found.i(rr), O.Found.i(rs), O.Found.i(rt), O.Found.i(ru), O.Found.i(rv), O.Found.i(rw), O.Found.i(rx)], O.Found.i(tf)}

def dc_show.go(+neg: Bool,+v: U32) -> String:
  match neg:
    case True{}: String.concat(["-", U32.show(H.i32_neg(v))])
    case False{}: U32.show(v)

def dc_show(+v: U32) -> String:
  dc_show.go(H.i32_is_neg(v), v)

def dc_lab.put(+arg: O.Arg,+k: String) -> String:
  match arg:
    case O.AParam{pa}: dc_lab.name(O.ParamArg.name(pa), k)
    case O.APy{O.CInt{i}}: String.concat(["C(", dc_show(H.lo32(i)), ")"])
    case O.APy{O.CFloat{f}}: String.concat(["C(", H.f32_show(f), ")"])
    case O.APy{O.CBool{b}}: dc_lab.bool(b)
    case O.APy{O.CInvalid{}}: "C(Invalid)"
    case _: k

def dc_lab.go(+op: O.Op,+arg: O.Arg,+k: String) -> String:
  match op:
    case O.OpsCONST{}: dc_lab.put(arg, k)
    case _: dc_lab.put(arg, k)

def dc_opname(+op: O.Op) -> String:
  String.drop(O.Ops.name(op), 4n)

def dc_lab(+ar: O.Arena, +u: U32) -> String:
  dc_lab.go(O.Node.op(O.Arena.node(ar, u)), O.Node.arg(O.Arena.node(ar, u)), dc_opname(O.Node.op(O.Arena.node(ar, u))))

def dc_sfx1.go(+ar: O.Arena, +u: U32, wide: Bool) -> String:
  match wide:
    case True{}: String.concat([dc_lab(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ",",
                                dc_lab(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ",",
                                dc_lab(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(2)), 0))])
    case False{}: String.concat([dc_lab(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ",",
                                dc_lab(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))])

def dc_sfx1.put(+ar: O.Arena, +u: U32, k: U32) -> String:
  match k:
    case 0: dc_lab(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))
    case 2: dc_sfx1.go(ar, u, True{})
    case _: dc_sfx1.go(ar, u, False{})

def dc_sfx1.of(+ar: O.Arena, +u: U32) -> String:
  dc_sfx1.put(ar, u, dc_arity1(ar, u))

def dc_sfx1(+ar: O.Arena, +u: U32) -> String:
  dc_sfx1.of(ar, u)

def dc_sh1.go(+ar: O.Arena,+u: U32,+leaf: Bool) -> String:
  match leaf:
    case True{}: dc_lab(ar, u)
    case False{}: String.concat([dc_lab(ar, u), "(", dc_sfx1(ar, u), ")"])

def dc_sh1(+ar: O.Arena, +u: U32) -> String:
  dc_sh1.go(ar, u, U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))))

def dc_sfx2.go(+ar: O.Arena, +u: U32, wide: Bool) -> String:
  match wide:
    case True{}: String.concat([dc_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ",",
                                dc_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)), ",",
                                dc_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(2)), 0))])
    case False{}: String.concat([dc_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0)), ",",
                                dc_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))])

def dc_sfx2.put(+ar: O.Arena, +u: U32, k: U32) -> String:
  match k:
    case 0: dc_sh1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))
    case 2: dc_sfx2.go(ar, u, True{})
    case _: dc_sfx2.go(ar, u, False{})

def dc_sfx2.of(+ar: O.Arena, +u: U32) -> String:
  dc_sfx2.put(ar, u, dc_arity1(ar, u))

def dc_sfx2(+ar: O.Arena, +u: U32) -> String:
  dc_sfx2.of(ar, u)

def dc_sh2.go(+ar: O.Arena,+u: U32,+leaf: Bool) -> String:
  match leaf:
    case True{}: dc_lab(ar, u)
    case False{}: String.concat([dc_lab(ar, u), "(", dc_sfx2(ar, u), ")"])

def dc_sh2(+ar: O.Arena, +u: U32) -> String:
  dc_sh2.go(ar, u, U32.is_zero(U32.from_nat(List.length(&2, U32, O.Node.src(O.Arena.node(ar, u))))))

def dc_val(+ar: O.Arena, +u: U32) -> Maybe<&2, U32>:
  dc_val.arg(O.Node.arg(O.Arena.node(ar, u)))

def dc_cside(+ar: O.Arena,+u: U32) -> U32:
  dc_side.go(dc_has(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(0)), 0))),
             dc_has(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))))

def dc_hit(+ar: O.Arena,+u: U32) -> Bool:
  dc_has(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0)))

def dc_is_not(+ar: O.Arena,+s: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, s)), O.OpsCMPNE{}),
    Bool.and(dc_isn2(ar, s), U32.is_eq(dc_ival(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(1)), 0))), 1)))

# `vmax < d` -- tinygrad/uop/divandmod.py:68. `dc_ival` on the `None` from `_min_max` is 0, and
def dc_l4.small(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Bool:
  U32.is_lt(dc_ival(dc_vmax_of(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), fx)),
            dc_ival(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))))

def dc_l6.go(+ar: O.Arena,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: dc_l6.put(ar, dc_other(ar, self, dc_cside(ar, self)))
    case False{}: None{}

def dc_const_side(+ar: O.Arena,+u: U32) -> U32:
  dc_pick_side(ar, u, dc_cside(ar, u))

# `c - 1 < x`, and `c-1` is `ADD(c, MUL(1,-1))` -- a NODE and not `C(4)`.
def dc_l8.build(+ar: O.Arena, +self: U32) -> O.Found:
  +cm = dc_cminus(ar, dc_const_side(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))
  dc_alu2(O.Found.ar(cm), O.OpsCMPLT{}, O.Found.i(cm),
                             Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(0)), 0))

# `x < c + 1`, and `c+1` is `ADD(c, 1)`.
def dc_l9.build(+ar: O.Arena, +self: U32) -> O.Found:
  +cp = dc_cplus(ar, dc_const_side(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))
  dc_alu2(O.Found.ar(cp), O.OpsCMPLT{}, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(1)), 0),
                             O.Found.i(cp))

def dc_hit_l(+ar: O.Arena,+lt: U32) -> Bool:
  dc_has(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, lt)), U32.to_nat(0)), 0)))

# `x` is the non-CONST side of the FIRST MUL.
def dc_l10.x(+ar: O.Arena,+self: U32) -> U32:
  dc_other(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), dc_cside(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)))

def dc_hit_m(+ar: O.Arena,+m: U32) -> Bool:
  dc_has(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, m)), U32.to_nat(1)), 0)))

# `-c < x`, and `-c` is `MUL(c, C(-1))` -- `UOp.__neg__` is `self * (-1)`.
def dc_l11.build(+ar: O.Arena, +self: U32) -> O.Found:
  +m = dc_m1(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))
  dc_alu2(O.Found.ar(m), O.OpsCMPLT{}, O.Found.i(m), dc_l10.x(ar, self))

# `c1.val+1 == c2.val-1`. The two CONSTs are the AND's src0.src0 and src1.src1.
def dc_l12.val(+ar: O.Arena,+self: U32) -> Bool:
  U32.is_eq(U32.add(dc_ival(dc_val(ar, dc_l12.c1(ar, self))), 1),
            U32.sub(dc_ival(dc_val(ar, dc_l12.c2(ar, self))), 1))

def dc_l13.pat(+ar: O.Arena,+self: U32) -> Bool:
  Bool.and(dc_is_not(ar, self), O.eq_op(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), O.OpsCMPNE{}))

def dc_l13(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l13.go(F.Folded.ar(fx), self, dc_l13.pat(F.Folded.ar(fx), self))

# `c.val - 1` -- op.py:74. The CONST's VALUE and not the log of it, which is what
def dc_cminus1(+ar: O.Arena, +u: U32) -> U32:
  U32.sub(dc_ival(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))), 1)

def dc_cval_s(+ar: O.Arena, +u: U32) -> U32:
  dc_pow2(dc_ival(dc_val(ar, dc_const_side(ar, u))))

def dc_hit_s(+ar: O.Arena, +u: U32) -> Bool:
  dc_has(dc_val(ar, dc_const_side(ar, u)))

# op.py:64. `dc_cval` is the get (0 for "not a power of two" AND for `1`, which
def dc_cval(+ar: O.Arena,+u: U32) -> U32:
  dc_pow2(dc_ival(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, u)), U32.to_nat(1)), 0))))

# `UPat.var("x", dtypes.ints)//UPat.cvar("c")` -- op.py:70. DIV is NOT in
def dc_s0.put(+ar: O.Arena,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_shr(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), dc_cval(ar, self))}
    case False{}: None{}

def dc_l1.go(+ar: O.Arena,+fx: F.Folded,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: dc_l1.put(ar, dc_other(ar, self, dc_cside(ar, self)), dc_cval_s(ar, self))
    case False{}: None{}

# ---- rule 2 -- op.py:91-92. `u // 2y -> u >> y` for an UNSIGNED numerator.
def dc_l2.go(+ar: O.Arena,+fx: F.Folded,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_shr(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), dc_cval(ar, self))}
    case False{}: None{}

def dc_is_m1(+ar: O.Arena,+u: U32) -> Bool:
  U32.is_eq(dc_ival(dc_val(ar, dc_const_side(ar, u))), 4294967295)

# ---- rules 8 and 9 -- op.py:110-111. `!(x < c) -> c-1 < x` and
def dc_l8.go(+ar: O.Arena,+fx: F.Folded,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_l8.build(ar, self)}
    case False{}: None{}

def dc_l9.go(+ar: O.Arena,+fx: F.Folded,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_l9.build(ar, self)}
    case False{}: None{}

def dc_l10.body(+ar: O.Arena,+self: U32) -> O.Found:
  +m = dc_m1(ar, dc_const_side(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0)))
  +p = dc_alu2(O.Found.ar(m), O.OpsMUL{}, dc_other(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0), dc_cside(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))), O.Found.i(m))
  dc_alu2(O.Found.ar(p), O.OpsCMPLT{}, O.Found.i(p), dc_l10.x(ar, self))

def dc_l10.val(+ar: O.Arena,+m: U32,+neg: Bool) -> Bool:
  match neg:
    case True{}: dc_is_m1(ar, m)
    case False{}: dc_hit_s(ar, m)

# ---- rule 11 -- op.py:113. `-x < c -> -c < x`. Same first MUL as rule 10 but the
def dc_l11.go(+ar: O.Arena,+fx: F.Folded,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_l11.build(ar, self)}
    case False{}: None{}

def dc_l15.pat(+ar: O.Arena,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsADD{}),
    Bool.and(dc_isn2(ar, self),
      Bool.and(dc_one(dc_shlside(ar, self)), dc_hit_m(ar, dc_l15.m(ar, self)))))

def dc_l6.pat(+ar: O.Arena,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsMUL{}),
    Bool.and(dc_isn2(ar, self), dc_is_m1(ar, self)))

def dc_l6(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l6.go(F.Folded.ar(fx), self, dc_l6.pat(F.Folded.ar(fx), self))

# ---- rule 10 -- op.py:112. `-x < y*c -> y*(-c) < x`. THREE named captures and
def dc_l10.go(+ar: O.Arena,+fx: F.Folded,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_l10.body(ar, self)}
    case False{}: None{}

def dc_l15.body(+ar: O.Arena,+self: U32) -> O.Found:
  +p = dc_cint(ar, dc_powi(dc_ival(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, dc_l15.m(ar, self))), U32.to_nat(1)), 0)))))
  dc_alu3(O.Found.ar(p), O.OpsMULACC{}, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, dc_l15.m(ar, self))), U32.to_nat(0)), 0),
                               O.Found.i(p), dc_l15.c(ar, self))

# `(x << n) + c`. The comment at op.py:120 is the reason this rule exists at
def dc_l15.go(+ar: O.Arena,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_l15.body(ar, self)}
    case False{}: None{}

def dc_l15(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l15.go(F.Folded.ar(fx), self, dc_l15.pat(F.Folded.ar(fx), self))

def dc_s0.go(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_s0.put(ar, self,
            Bool.and(dc_isn2(ar, self),
              Bool.and(dc_hit(ar, self),
                Bool.and(U32.is_ne(dc_cval(ar, self), 0), dc_dt(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), 0)))))

def dc_s0(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_s0.go(F.Folded.ar(fx), fx, self)

def dc_l0.one(+ar: O.Arena, +fx: F.Folded, +s: U32) -> Bool:
  Bool.and(dc_is_not(ar, s), dc_dt(fx, dc_l0.x2(ar, s), 2))

def dc_l1.pat(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsMUL{}),
    Bool.and(dc_isn2(ar, self),
      Bool.and(dc_one(dc_cside(ar, self)),
        Bool.and(U32.is_ne(dc_cval_s(ar, self), 0),
                 dc_dt(fx, dc_other(ar, self, dc_cside(ar, self)), 0)))))

def dc_l1(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l1.go(F.Folded.ar(fx), fx, self, dc_l1.pat(F.Folded.ar(fx), fx, self))

def dc_l2.pat(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsTRUNCDIV{}),
    Bool.and(dc_isn2(ar, self),
      Bool.and(dc_hit(ar, self),
        Bool.and(U32.is_ne(dc_cval(ar, self), 0), dc_dt(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), 1)))))

def dc_l2(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l2.go(F.Folded.ar(fx), fx, self, dc_l2.pat(F.Folded.ar(fx), fx, self))

def dc_l3.pat(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsTRUNCDIV{}),
    Bool.and(dc_isn2(ar, self),
      Bool.and(dc_hit(ar, self),
        Bool.and(U32.is_ne(dc_cval(ar, self), 0), dc_dt(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), 0)))))

def dc_l4.pat(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsTRUNCDIV{}),
    Bool.and(dc_isn2(ar, self),
      Bool.and(dc_hit(ar, self), dc_dt(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), 0))))

def dc_l5.pat(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsTRUNCMOD{}),
    Bool.and(dc_isn2(ar, self),
      Bool.and(dc_hit(ar, self), dc_dt(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), 0))))

def dc_l8.leg(+ar: O.Arena, +fx: F.Folded, +self: U32) -> Bool:
  Bool.and(dc_is_lt(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)),
    Bool.and(dc_hit(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)),
             dc_dt(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(0)), 0), 0)))

# The pattern is `c < x`, so the CONST is the CMPLT's src0 and `x` its src1.
def dc_l9.leg(+ar: O.Arena, +fx: F.Folded, +self: U32) -> Bool:
  Bool.and(dc_is_lt(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)),
    Bool.and(dc_hit_l(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)),
             dc_dt(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0))), U32.to_nat(1)), 0), 0)))

def dc_l10.mul(+ar: O.Arena,+fx: F.Folded,+m: U32,+neg: Bool) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, m)), O.OpsMUL{}),
    Bool.and(dc_isn2(ar, m),
      Bool.and(dc_one(dc_cside(ar, m)),
        Bool.and(dc_l10.val(ar, m, neg), dc_dt(fx, dc_other(ar, m, dc_cside(ar, m)), 0)))))

def dc_l11.pat(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsCMPLT{}),
    Bool.and(dc_isn2(ar, self),
      Bool.and(dc_has(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))),
               dc_l10.mul(ar, fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), True{}))))

def dc_l11(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l11.go(F.Folded.ar(fx), fx, self, dc_l11.pat(F.Folded.ar(fx), fx, self))

def dc_l12.leg2(+ar: O.Arena,+fx: F.Folded,+s: U32,+hi: Bool) -> Bool:
  match hi:
    case True{}: Bool.and(dc_has(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(0)), 0))),
                          dc_dt(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(1)), 0), 0))
    case False{}: Bool.and(dc_has(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(1)), 0))),
                           dc_dt(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, s)), U32.to_nat(0)), 0), 0))

def dc_l0.pat(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsAND{}),
    Bool.and(dc_isn2(ar, self),
      Bool.and(dc_l0.one(ar, fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)),
               dc_l0.one(ar, fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0)))))

def dc_l0(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l0.go(fx, self, dc_l0.pat(F.Folded.ar(fx), fx, self))

# `x` is the CMPLT's src1 and `c` its src0 -- the pattern is `x < c`.
def dc_l8.pat(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Bool:
  Bool.and(dc_is_not(ar, self), dc_l8.leg(ar, fx, self))

def dc_l8(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l8.go(F.Folded.ar(fx), fx, self, dc_l8.pat(F.Folded.ar(fx), fx, self))

# `x` is the CMPLT's src0 and `c` its src1 -- the pattern is `c < x`.
def dc_l9.pat(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Bool:
  Bool.and(dc_is_not(ar, self), dc_l9.leg(ar, fx, self))

def dc_l9(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l9.go(F.Folded.ar(fx), fx, self, dc_l9.pat(F.Folded.ar(fx), fx, self))

def dc_l10.pat(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsCMPLT{}),
    Bool.and(dc_isn2(ar, self),
      Bool.and(dc_l10.mul(ar, fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), True{}),
               dc_l10.mul(ar, fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0), False{}))))

def dc_l10(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l10.go(F.Folded.ar(fx), fx, self, dc_l10.pat(F.Folded.ar(fx), fx, self))

def dc_l12.leg.go(+ar: O.Arena,+fx: F.Folded,+s: U32,+hi: Bool,+lt: Bool) -> Bool:
  match lt:
    case True{}: dc_l12.leg2(ar, fx, s, hi)
    case False{}: False{}

def dc_l12.leg(+ar: O.Arena,+fx: F.Folded,+s: U32,+hi: Bool) -> Bool:
  dc_l12.leg.go(ar, fx, s, hi, dc_is_lt(ar, s))

def dc_l12.pat(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsAND{}),
    Bool.and(dc_isn2(ar, self),
      Bool.and(dc_l12.leg(ar, fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), True{}),
        Bool.and(dc_l12.leg(ar, fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0), False{}),
                 dc_l12.same(ar, self)))))

def dc_l12(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l12.go(F.Folded.ar(fx), fx, self, dc_l12.pat(F.Folded.ar(fx), fx, self), dc_l12.val(F.Folded.ar(fx), self))

# ---- rules 4 and 5 -- op.py:99 and op.py:102-103. The two `fast_idiv` rules,
def dc_l4.go(+ar: O.Arena,+fx: F.Folded,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: dc_idiv(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), dc_ival(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))),
                        dc_l4.small(ar, fx, self))
    case False{}: None{}

def dc_l4(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l4.go(F.Folded.ar(fx), fx, self, dc_l4.pat(F.Folded.ar(fx), fx, self))

def dc_l5.body(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l5.build(ar, self, dc_idiv(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0),
                                dc_ival(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))),
                                dc_l4.small(ar, fx, self)))

# `x - d * q` -- op.py:103, and `-` is `dc_sub` (divergence B). `MUL` is
def dc_l5.go(+ar: O.Arena,+fx: F.Folded,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: dc_l5.body(ar, fx, self)
    case False{}: None{}

def dc_l5(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l5.go(F.Folded.ar(fx), fx, self, dc_l5.pat(F.Folded.ar(fx), fx, self))

# ---- rule 3 -- op.py:94-96. Signed `x // 2y ->
def dc_l3.body(+ar: O.Arena,+self: U32) -> O.Found:
  +z = dc_cint(ar, 0)
  +l = dc_alu2(O.Found.ar(z), O.OpsCMPLT{}, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), O.Found.i(z))
  +cm = dc_cminus(O.Found.ar(l), Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0))
  +w = dc_alu3(O.Found.ar(cm), O.OpsWHERE{}, O.Found.i(l), O.Found.i(cm), O.Found.i(z))
  +s = dc_alu2(O.Found.ar(w), O.OpsADD{}, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), O.Found.i(w))
  dc_shr(O.Found.ar(s), O.Found.i(s), dc_cval(ar, self))

def dc_l3.go(+ar: O.Arena,+fx: F.Folded,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_l3.body(ar, self)}
    case False{}: None{}

def dc_l3(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_l3.go(F.Folded.ar(fx), fx, self, dc_l3.pat(F.Folded.ar(fx), fx, self))

# ---- rule 18 -- op.py:83. `MAX(a, b) -> (a < b).where(b, a)`. THE RULE THIS TABLE
def dc_l18.pat(+ar: O.Arena, +self: U32) -> Bool:
  Bool.and(O.eq_op(O.Node.op(O.Arena.node(ar, self)), O.OpsMAX{}), dc_isn2(ar, self))

def dc_l18.body(+ar: O.Arena, +self: U32) -> O.Found:
  +a = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0)
  +b = Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0)
  +c = dc_alu2(ar, O.OpsCMPLT{}, a, b)
  O.UOp.new(O.Found.ar(c), O.OpsWHERE{}, [O.Found.i(c), b, a], O.ANone{}, O.TNone{})

def dc_l18.go(+ar: O.Arena, +self: U32, ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_l18.body(ar, self)}
    case False{}: None{}

def dc_l18(+fx: F.Folded, +self: U32) -> Maybe<&2, O.Found>:
  dc_l18.go(F.Folded.ar(fx), self, dc_l18.pat(F.Folded.ar(fx), self))

def dc_l_apply.pick(+tag: U32, +fx: F.Folded, +self: U32, +acc: Hit) -> Hit:
  match tag:
    case 0: dc_l_fold(acc, 0, dc_l0(fx, self))
    case 1: dc_l_fold(acc, 1, dc_l1(fx, self))
    case 2: dc_l_fold(acc, 2, dc_l2(fx, self))
    case 3: dc_l_fold(acc, 3, dc_l3(fx, self))
    case 4: dc_l_fold(acc, 4, dc_l4(fx, self))
    case 5: dc_l_fold(acc, 5, dc_l5(fx, self))
    case 6: dc_l_fold(acc, 6, dc_l6(fx, self))
    case 7: dc_l_fold(acc, 7, dc_l7(fx, self))
    case 8: dc_l_fold(acc, 8, dc_l8(fx, self))
    case 9: dc_l_fold(acc, 9, dc_l9(fx, self))
    case 10: dc_l_fold(acc, 10, dc_l10(fx, self))
    case 11: dc_l_fold(acc, 11, dc_l11(fx, self))
    case 12: dc_l_fold(acc, 12, dc_l12(fx, self))
    case 13: dc_l_fold(acc, 13, dc_l13(fx, self))
    case 14: dc_l_fold(acc, 14, dc_l14(fx, self))
    case 15: dc_l_fold(acc, 15, dc_l15(fx, self))
    case 16: dc_l_fold(acc, 16, dc_l16(fx, self))
    case 17: dc_l_fold(acc, 17, dc_l17(fx, self))
    case 18: dc_l_fold(acc, 18, dc_l18(fx, self))
    case _: acc

def dc_l_apply(+tag: U32, +fx: F.Folded, +self: U32, +acc: Hit) -> Hit:
  dc_l_apply.pick(tag, fx, self, acc)

def dc_l_try.pick(+ok: Bool, +fx: F.Folded, +self: U32, +acc: Hit,+tag: U32) -> Hit:
  match ok:
    case True{}: dc_l_apply(tag, fx, self, acc)
    case False{}: acc

def dc_l_try(+e: O.PMEntry, +fx: F.Folded, +self: U32, +acc: Hit) -> Hit:
  dc_l_try.pick(Bool.and(O.op_in(O.PMEntry.ops(e), O.Node.op(O.Arena.node(F.Folded.ar(fx), self))),
                         O.pm_early(dc_l_tab(True{}), F.Folded.ar(fx), self,
                                    O.PMEntry.rej(e))),
                fx, self, acc, O.PMEntry.tag(e))

def dc_l_scan(+todo: List<&2, O.PMEntry>, +fx: F.Folded, +self: U32,+acc: Hit) -> Hit:
  match todo:
    case Nil{}: acc
    case e <> t: dc_l_scan(t, fx, self, dc_l_try(e, fx, self, acc))

def late_rewrite_patterns(+disable_fast_idiv: Bool, +fx: F.Folded,+self: U32) -> Hit:
  dc_l_scan(O.PMEntrys.es(dc_l_tab(disable_fast_idiv)), fx, self, miss(F.Folded.ar(fx)))

def rw_l(+g: Gate,+n: U32) -> Hit:
  late_rewrite_patterns(False{}, F.folded(Gate.ar(g)), root(g, n))

# `UPat.var("x", dtypes.ints)%UPat.cvar("c")` -- op.py:74. The lambda tests

def dc_s2.put(+ar: O.Arena,+self: U32,+ok: Bool) -> Maybe<&2, O.Found>:
  match ok:
    case True{}: Some{dc_band(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), dc_cminus1(ar, self))}
    case False{}: None{}

def dc_s2.go(+ar: O.Arena,+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_s2.put(ar, self,
            Bool.and(dc_isn2(ar, self),
              Bool.and(dc_hit(ar, self),
                Bool.and(dc_is_pow2(dc_ival(dc_val(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(1)), 0)))),
                 dc_dt(fx, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, self)), U32.to_nat(0)), 0), 0)))))

def dc_s2(+fx: F.Folded,+self: U32) -> Maybe<&2, O.Found>:
  dc_s2.go(F.Folded.ar(fx), fx, self)

def dc_s_apply.pick(+tag: U32, +fx: F.Folded, +self: U32, +acc: Hit) -> Hit:
  match tag:
    case 0: dc_s_fold(acc, 0, dc_s0(fx, self))
    case 1: dc_s_fold(acc, 1, dc_s1(fx, self))
    case 2: dc_s_fold(acc, 2, dc_s2(fx, self))
    case 3: dc_s_fold(acc, 3, dc_s3(fx, self))
    case 4: dc_s_fold(acc, 4, dc_s4(fx, self))
    case _: acc

def dc_s_apply(+tag: U32, +fx: F.Folded, +self: U32, +acc: Hit) -> Hit:
  dc_s_apply.pick(tag, fx, self, acc)

def dc_s_try.pick(+ok: Bool, +fx: F.Folded, +self: U32, +acc: Hit,+tag: U32) -> Hit:
  match ok:
    case True{}: dc_s_apply(tag, fx, self, acc)
    case False{}: acc

def dc_s_try(+e: O.PMEntry, +fx: F.Folded, +self: U32, +acc: Hit) -> Hit:
  dc_s_try.pick(Bool.and(O.op_in(O.PMEntry.ops(e), O.Node.op(O.Arena.node(F.Folded.ar(fx), self))),
                         O.pm_early(dc_s_tab(False{}, False{}), F.Folded.ar(fx), self,
                                    O.PMEntry.rej(e))),
                fx, self, acc, O.PMEntry.tag(e))

def dc_s_scan(+todo: List<&2, O.PMEntry>, +fx: F.Folded, +self: U32,+acc: Hit) -> Hit:
  match todo:
    case Nil{}: acc
    case e <> t: dc_s_scan(t, fx, self, dc_s_try(e, fx, self, acc))

def simplifying_rewrite_patterns(+threefry: Bool, +fx: F.Folded,+self: U32) -> Hit:
  dc_s_scan(O.PMEntrys.es(dc_s_tab(False{}, threefry)), fx, self, miss(F.Folded.ar(fx)))

# THE ROWS. A `None` is `none`; otherwise the tree TWO levels deep.

def rw_s(+g: Gate,+n: U32) -> Hit:
  simplifying_rewrite_patterns(False{}, F.folded(Gate.ar(g)), root(g, n))

def tf_hit() -> Hit:
  simplifying_rewrite_patterns(True{}, F.folded(Gate.ar(fixtures())), Gate.tf(fixtures()))

def dc_rejstr.add(+acc: String, +nm: String, first: Bool) -> String:
  match first:
    case True{}: nm
    case False{}: String.concat([acc, ",", nm])

def dc_rejstr.step(+l: List<&2, O.Op>, +acc: String) -> String:
  match l:
    case Nil{}: acc
    case o <> t: dc_rejstr.step(t, dc_rejstr.add(acc, dc_opname(o), dc_rejstr.first(acc)))

def dc_rejstr(m: Maybe<&2, O.PMEntry>) -> String:
  match m:
    case Some{+e}: dc_rejstr.step(O.PMEntry.rej(e), dc_rejstr.put(O.PMEntry.rej(e)))
    case None{}: "-"
