# NOT IN rand.py, despite a brief that lists them: `arange` (op.py:166) and `linspace`

import Base
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../tensor.bend as T
import ./dtype.bend as D
import ./op.bend as MO
import ./elementwise.bend as E
import ./movement.bend as MX
import ./creation.bend as CR

# THE TABLE IS IN `.agents/slop/tables/mixin-rand-182.md` -- THE BORROWED BLOCK -- `mixin/op.py:166 arange` and `mixin/op.py:731 cat`, plus the
# `_broadcast_to` (movement.py:128-147) for the ONE shape transition `_pool` needs: a
# `repeat` (movement.py:576-594) for `repeats = (r,)` on a 1-D source: `base_shape` is the
type PK is Data:
  PK{i: U32, k: U32}

def PK.i(q: PK) -> U32:
  match q:
    case PK{i, k}: i

def PK.k(q: PK) -> U32:
  match q:
    case PK{i, k}: k

type U1 is Data:
  U1{v: U32}

def U1.v(q: U1) -> U32:
  match q:
    case U1{v}: v

def op_repeat1(+t: T.Tensor, +q: PK) -> T.Tensor: MX.mxw_reshape((CR.cr_expand((MX.mxw_reshape(t, [1, PK.i(q)])), [(PK.k(q)), (PK.i(q))])), [U32.mul(PK.k(q), PK.i(q))])

# file cannot use them. MEASURED, CPython: `shape_to_shape_arg` (ops.py:106-110) is
def op_mop.put2(+op: O.Op, +t: T.Tensor, +lo: List<&2, O.Const>, +hi: List<&2, O.Const>) -> T.Tensor:
  Bool.pick(T.Tensor, MX.mxw_same(O.Found.ar(T.tn_mop(T.Tensor.ar(t), T.Tensor.u(t), op, T.APairs{lo, hi})), O.Found.i(T.tn_mop(T.Tensor.ar(t), T.Tensor.u(t), op, T.APairs{lo, hi})), T.Tensor.u(t)), t, T.tn_alu.put(T.tn_mop(T.Tensor.ar(t), T.Tensor.u(t), op, T.APairs{lo, hi})))

# `MovementMixin.pad` (movement.py:186) as `_pad_constant` (op.py:282) reaches it:
# `_pool` (movement.py:598-616) for `k_ = (k,)`, `stride = 1`, `dilation = 1` on a 1-D
def op_pool1.o(+q: PK) -> U32: U32.add(U32.sub(PK.i(q), PK.k(q)), 1)
# `i * f + d` -- upstream's `movement.py:626-627` uses this number twice and the two
def op_pool1.iz(+q: PK) -> U32: U32.add(U32.mul(PK.i(q), U32.max(1, H.ceildiv_u32(U32.sub(op_pool1.o(q), 1), PK.i(q)))), 1)
def op_pool1.sz(+q: PK) -> U32: U32.mul(PK.k(q), op_pool1.iz(q))
def op_pool1(+t: T.Tensor, +q: PK) -> T.Tensor: MX.mxw_permute(MX.mxw_reshape(op_mop.put2(O.OpsSHRINK{}, MX.mxw_reshape(op_mop.put2(O.OpsSHRINK{}, MX.mxw_reshape(op_mop.put2(O.OpsSHRINK{}, op_repeat1(t, PK{PK.i(q), H.ceildiv_u32(op_pool1.sz(q), PK.i(q))}), CR.cr_cdims([0]), CR.cr_cdims([op_pool1.sz(q)])), [PK.k(q), op_pool1.iz(q)]), CR.cr_cdims([0, 0]), CR.cr_cdims([PK.k(q), op_pool1.o(q)])), [PK.k(q), op_pool1.o(q), 1]), CR.cr_cdims([0, 0, 0]), CR.cr_cdims([PK.k(q), op_pool1.o(q), 1])), [PK.k(q), op_pool1.o(q)]), [1, 0])

# `_cumalu` (op.py:752-756) for `axis = 0` and `op = Ops.ADD` on a 1-D source, which is
def op_cumalu(+t: T.Tensor, +q: PK) -> T.Tensor: MO.mo_sum(False{}, (op_pool1(op_mop.put2(O.OpsPAD{}, t, CR.cr_cdims([U32.sub(PK.k(q), 1)]), CR.cr_cdims([U32.add(PK.i(q), U32.sub(PK.k(q), 1))])), PK{U32.add(PK.i(q), U32.sub(PK.k(q), 1)), PK.k(q)})), [1])

# `arange` (op.py:166-195) for `stop is None`, `step = 1`, `dtype` GIVEN and
# `self.pad(pads)` (op.py:754) with `pads = ((n-1, 0),)`, so the pool's `i` is `2n-1` and
def op_arange.full(+ar: O.Arena, q: U1, +dev: S.Dev, step: O.Const, dt: S.Dt) -> T.Tensor:
  CR.cr_full(False{}, ar, step, dt, [U1.v(q)], dev)
def op_arange.put(off: O.Const, dt: S.Dt, +ar: O.Arena, +full: T.Tensor, +q: U1) -> T.Tensor:
  MO.mo_cast_t((MO.mo_bin_c((op_cumalu(full, PK{U1.v(q), U1.v(q)})), O.OpsADD{}, (off))), (dt))
def op_arange(+ar: O.Arena, n: U32, +dev: S.Dev) -> T.Tensor:
  +q: U1 = U1{n}
  op_arange.put(MO.mo_ki(4294967295), S.uint32(), ar,
    op_arange.full(ar, q, dev, MO.mo_ki(1), S.uint32()), q)

# `arange(n, 0, -1)` -- upstream's `mixin/op.py:887` CALL, and the INDEX VECTOR
# `_mop(Ops.STACK, arg=tensors[1:])` (ops.py:831-834) for one-dimensional operands, which
# `cat`'s all-equal-shapes arm (op.py:748), `dim = 0`, TWO operands, which is `self.stack
# `counter[0:1]` and `counter[1:2]` -- `op.py:74 _getitem`'s SLICE arm on a 1-D source,
def rd_slice(+t: T.Tensor, k: U32) -> T.Tensor: MX.mxw_shrink(t, [k], [1])
# `src[0]` / `key[1]` / `src[i]` -- `op.py:74 _getitem`'s INT arm on axis 0, general in
def rd_zeros.go(n: Nat, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: rd_zeros.go(p, List.append(&2, U32, acc, [0]))

def rd_tail(+ds: List<&2, U32>) -> List<&2, U32>:
  match ds:
    case Nil{}: Nil{}
    case _ <> t: t

def rd_take.scalar(+t: T.Tensor, n: U32) -> T.Tensor: MX.mxw_reshape(MX.mxw_reshape(MX.mxw_shrink(t, List.append(&2, U32, [(U1.v((U1{n})))], rd_zeros.go((U32.to_nat(U32.sub((MX.mxm_len_u32(([0]))), 1))), Nil{})), List.append(&2, U32, [1], rd_tail((([0]))))), rd_tail(([0]))), [])

# rand.py:12 `_threefry_random_bits`. THE WHOLE OF THE RANDOMNESS, and it is seven

def rd_c64(+t: T.Tensor) -> T.Tensor: MO.mo_cast_t(t, S.uint64())
def rd_c32(+t: T.Tensor) -> T.Tensor: MO.mo_cast_t(t, S.uint32())
def rd_p64(+hi: T.Tensor, +lo: T.Tensor) -> T.Tensor: MO.mo_bin(MO.mo_bin_c((rd_c64(hi)), O.OpsSHL{}, MO.mo_ki(32)), O.OpsOR{}, rd_c64(lo))
def rd_tfb.x(+c0: T.Tensor, +c1: T.Tensor) -> T.Tensor: rd_p64(c1, c0)
def rd_tfb.three(+x: T.Tensor, +key: T.Tensor) -> T.Tensor:
  E.ew_threefry(x, E.ETen{rd_p64(rd_take.scalar(key, 1), rd_take.scalar(key, 0))})
# `x.cast(uint32).cat((x >> 32).cast(uint32))` (rand.py:15). THE CAST IS BUILT FIRST AND THE
def rd_tfb.cat(+x: T.Tensor) -> T.Tensor:
  +cx = rd_c32(x)
  MX.mxw_reshape(T.tn_alu.put(O.UOp.new(T.Tensor.ar((rd_c32(MO.mo_bin_c((MO.mo_arena(T.Tensor.ar(cx), x)), O.OpsSHR{}, MO.mo_ki(32))))), O.OpsSTACK{}, List.append(&2, U32, [T.Tensor.u(cx)], [T.Tensor.u((rd_c32(MO.mo_bin_c((MO.mo_arena(T.Tensor.ar(cx), x)), O.OpsSHR{}, MO.mo_ki(32)))))]), O.ANone{}, O.TNone{})), [U32.mul(2, MX.mxm_nth_u(MX.mxw_dims_of(T.Tensor.ar(cx), T.Tensor.u(cx)), 0))])
def rd_tfb(+ar: O.Arena, +key: T.Tensor, +c0: T.Tensor, +c1: T.Tensor) -> T.Tensor:
  rd_tfb.cat(rd_tfb.three(rd_tfb.x(c0, c1), key))

# rand.py:18 `random_bits`. The loop is `for i in range(0, num, dtypes.u32.max)`

def rd_bits_half(n: U32) -> U32: H.ceildiv_u32(n, 2)
def rd_bits.c0(+ar: O.Arena, q: U1, +dev: S.Dev) -> T.Tensor: op_arange(ar, rd_bits_half(U1.v(q)), dev)
# rand.py:32 `_bits_to_rand`. `dtypes.finfo(dtype)` (dtype.py:113) is

def rd_nmant(bits: U32) -> U32:
  match bits:
    case 16: 10
    case 32: 23
    case _: 0

# `{1: uint8, 2: uint16, 4: uint32, 8: uint64}[dtype.itemsize]` (rand.py:34) -- so the
def rd_uint_dt(sz: U32) -> S.Dt:
  match sz:
    case 1: S.uint8()
    case 2: S.uint16()
    case 4: S.uint32()
    case 8: S.uint64()
    case _: S.void()

def rd_one_bits(bits: U32) -> U32:
  match bits:
    case 16: 15360
    case 32: 1065353216
    case _: 0

def rd_btr.fc(+t: T.Tensor, +dt: S.Dt) -> T.Tensor: E.ew_of(O.UOp.new(T.Tensor.ar(t), O.OpsBITCAST{}, [T.Tensor.u(t)], O.ADt{dt}, O.TNone{}))
# `UOp.clone` (ops.py:882) -- `ret = self.empty_like(device=device); return ret.after(ret.store
# `dtypes.is_float(dt) and dt not in dtypes.weaks` -- rand.py:63's guard, asked as
# `_rand` (rand.py:40-43) -- `bits = cls.random_bits(key, counter, ceildiv(prod(shape) *
def rd_rand.of(contig: Bool, +out: T.Tensor, +ds: List<&2, U32>, +dt: S.Dt, +dev: S.Dev) -> T.Tensor:
  match contig:
    case True{}: CR.cr_after(CR.cr_empty_like(T.Tensor.ar(out), True{}, dt, dt, None{}, None{}, ds, dev), out)
    case _: out

def rd_rand(contig: Bool, +ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, +dt: S.Dt, +dev: S.Dev) -> T.Tensor:
  rd_rand.of(contig, MX.mxw_reshape(MO.mo_sub((rd_btr.fc(MO.mo_bin_c((MO.mo_bin_c((Bool.pick(T.Tensor, (False{}), E.ew_of(O.UOp.new(ar, O.OpsBITCAST{}, [T.Tensor.u((MX.mxw_reshape(T.tn_alu.put(O.UOp.new(T.Tensor.ar((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}))))))))), O.OpsSTACK{}, List.append(&2, U32, [T.Tensor.u((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)})))))))))], Nil{}), O.ANone{}, O.TNone{})), [U32.mul(MX.mxm_nth_u(MX.mxw_dims_of(T.Tensor.ar((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}))))))))), T.Tensor.u((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)})))))))))), 0), MX.mxm_nth_u(MX.mxw_dims_of(T.Tensor.ar((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}))))))))), T.Tensor.u((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)})))))))))), 1))])))], O.ADt{(rd_uint_dt(S.Dt.itemsize((dt))))}, O.TNone{})), (MX.mxw_reshape(T.tn_alu.put(O.UOp.new(T.Tensor.ar((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}))))))))), O.OpsSTACK{}, List.append(&2, U32, [T.Tensor.u((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)})))))))))], Nil{}), O.ANone{}, O.TNone{})), [U32.mul(MX.mxm_nth_u(MX.mxw_dims_of(T.Tensor.ar((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}))))))))), T.Tensor.u((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)})))))))))), 0), MX.mxm_nth_u(MX.mxw_dims_of(T.Tensor.ar((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}))))))))), T.Tensor.u((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)})))))))))), 1))])))), O.OpsSHR{}, MO.mo_ki(U32.sub(S.Dt.bits((((dt)))), rd_nmant(S.Dt.bits((((dt))))))))), O.OpsOR{}, MO.mo_ki(rd_one_bits(S.Dt.bits(((dt)))))), dt)), MO.mo_const_t((rd_btr.fc(MO.mo_bin_c((MO.mo_bin_c((Bool.pick(T.Tensor, (False{}), E.ew_of(O.UOp.new(ar, O.OpsBITCAST{}, [T.Tensor.u((MX.mxw_reshape(T.tn_alu.put(O.UOp.new(T.Tensor.ar((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}))))))))), O.OpsSTACK{}, List.append(&2, U32, [T.Tensor.u((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)})))))))))], Nil{}), O.ANone{}, O.TNone{})), [U32.mul(MX.mxm_nth_u(MX.mxw_dims_of(T.Tensor.ar((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}))))))))), T.Tensor.u((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)})))))))))), 0), MX.mxm_nth_u(MX.mxw_dims_of(T.Tensor.ar((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}))))))))), T.Tensor.u((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)})))))))))), 1))])))], O.ADt{(rd_uint_dt(S.Dt.itemsize((dt))))}, O.TNone{})), (MX.mxw_reshape(T.tn_alu.put(O.UOp.new(T.Tensor.ar((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}))))))))), O.OpsSTACK{}, List.append(&2, U32, [T.Tensor.u((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)})))))))))], Nil{}), O.ANone{}, O.TNone{})), [U32.mul(MX.mxm_nth_u(MX.mxw_dims_of(T.Tensor.ar((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}))))))))), T.Tensor.u((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)})))))))))), 0), MX.mxm_nth_u(MX.mxw_dims_of(T.Tensor.ar((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}))))))))), T.Tensor.u((rd_tfb(ar, key, rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev), MO.mo_bin_c((rd_bits.c0(ar, (U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)}), dev)), O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(((U1{H.ceildiv_u32(U32.mul(H.prod_u32((ds)), S.Dt.itemsize((dt))), 4)})))))))))), 1))])))), O.OpsSHR{}, MO.mo_ki(U32.sub(S.Dt.bits((((dt)))), rd_nmant(S.Dt.bits((((dt))))))))), O.OpsOR{}, MO.mo_ki(rd_one_bits(S.Dt.bits(((dt)))))), dt)), O.CFloat{1.0})), ds), ds, dt, dev)

# rand.py:46 `_next_counter` -- ported over an INJECTED counter tensor, WITH THE WRITE.

# rand.py:50 `rand`. `dt = to_dtype(dtype or dtypes.default_float)` (rand.py:62) and the

# rand.py:70 `rand_like` -- `type(self).rand(*self.shape, device=..., dtype=kwargs.pop
# rand.py:88 `randn_like`. `src = self.stack(self).rand_like({kwargs, "dtype":
def rd_randn_like.src(+ar: O.Arena, +self: T.Tensor) -> T.Tensor:
  T.tn_alu.put(O.UOp.new(ar, O.OpsSTACK{}, List.append(&2, U32, [T.Tensor.u(self)], [T.Tensor.u(self)]), O.ANone{}, O.TNone{}))

# (rand.py:101) and then the Box-Muller tail (rand.py:103). `dtype` is `None` at every call
# rand.py:106 `randn` -- `cls.empty(*shape, kwargs).randn_like(dtype=dtype)`, and
# `uniform` (rand.py:158) -- `((high-low) * cls.rand(*shape, kwargs)).cast(dtype or
def rd_uniform(cast: Bool, +ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, +lo: F32, +hi: F32, +dt: S.Dt, +dev: S.Dev) -> T.Tensor:
  MO.mo_bin_c((Bool.pick(T.Tensor, cast, MO.mo_cast_t((MO.mo_bin_c(rd_rand(True{}, ar, key, ctr, ds, S.single(), dev), O.OpsMUL{}, O.CFloat{F32.sub(hi, lo)})), dt), (MO.mo_bin_c(rd_rand(True{}, ar, key, ctr, ds, S.single(), dev), O.OpsMUL{}, O.CFloat{F32.sub(hi, lo)})))), O.OpsADD{}, O.CFloat{(lo)})

# rand.py:122 `randint` -- `cls.uniform(*shape, low=low, high=high, dtype=dtype, kwargs)`
# rand.py:141 `normal` -- `std * cls.randn(*shape, kwargs) + mean` (rand.py:155). Both
# rand.py:176 `scaled_uniform` -- `cls.uniform(*shape, low=-1.0, high=1.0, kwargs).mul
def rd_scaled_uniform(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, scale: F32, +dev: S.Dev) -> T.Tensor:
  MO.mo_bin_c(rd_uniform(False{}, ar, key, ctr, ds, F32.neg(1.0), 1.0, S.single(), dev), O.OpsMUL{}, O.CFloat{scale})

# rand.py:192 `glorot_uniform` -- `bound = (6 / (argfix(*shape)[0] + prod(argfix(*shape)
def rd_glorot_uniform(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, +bound: F32, +dev: S.Dev) -> T.Tensor:
  rd_uniform(False{}, ar, key, ctr, ds, F32.neg(bound), bound, S.single(), dev)

# rand.py:208 `kaiming_uniform` -- `bound = (6 / (1 + a  2) / prod(argfix(*shape)[1:]))
# rand.py:224 `kaiming_normal` -- `std = (2 / (1 + a  2) / prod(argfix(*shape)[1:]))
# rand.py:240 `randperm` -- `cls.rand(n, device=device, kwargs).argsort().cast(dtype)`
def rd_randperm(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, n: U32, +dev: S.Dev) -> T.Tensor:
  rd_rand(True{}, ar, key, ctr, [n], S.single(), dev)

# rand.py:251 `multinomial`. PORTED: the `weight = self.unsqueeze(0) if self.ndim == 1 else
# rand.py:298 `scaled_dot_product_attention`. PORTED: the `least_upper_dtype(q.dtype,
# `Tensor._device_seeds[device]` (tensor.py:463) and `Tensor._device_rng_counters[device]`

def rd_key(+ar: O.Arena) -> T.Tensor: CR.cr_empty(ar, Some{S.uint32()}, [2], S.D1{0})
# --- THE BORROWED BLOCK (op.py:166 `arange`). `_g` ONLY, and the row name says `_np`.


#    and no row could see it. `ref_dropout_p1` (`p = 1.0`, the value rand.py:295 branches
