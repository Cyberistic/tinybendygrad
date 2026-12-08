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
def op_dim0(+t: T.Tensor) -> U32:
  MX.mxm_nth_u(MX.mxw_dims_of(T.Tensor.ar(t), T.Tensor.u(t)), 0)

# `_broadcast_to` (movement.py:128-147) for the ONE shape transition `_pool` needs: a
def op_expand_lead(+t: T.Tensor, r: U32, i: U32) -> T.Tensor: CR.cr_expand(t, [r, i])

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

def op_repeat1.rp(+t: T.Tensor, +q: PK) -> T.Tensor: op_expand_lead(MX.mxw_reshape(t, [1, PK.i(q)]), PK.k(q), PK.i(q))
def op_repeat1.put(+x: T.Tensor, +q: PK) -> T.Tensor: MX.mxw_reshape(x, [U32.mul(PK.k(q), PK.i(q))])
def op_repeat1(+t: T.Tensor, +q: PK) -> T.Tensor: op_repeat1.put(op_repeat1.rp(t, q), q)

# file cannot use them. MEASURED, CPython: `shape_to_shape_arg` (ops.py:106-110) is
def op_mop.of(same: Bool, +t: T.Tensor, +made: T.Tensor) -> T.Tensor:
  Bool.pick(T.Tensor, same, t, made)

def op_mop.of2(+t: T.Tensor, +f: O.Found) -> T.Tensor:
  op_mop.of(MX.mxw_same(O.Found.ar(f), O.Found.i(f), T.Tensor.u(t)), t, T.tn_alu.put(f))

def op_mop.put2(op: O.Op, +t: T.Tensor, lo: List<&2, O.Const>, hi: List<&2, O.Const>) -> T.Tensor:
  op_mop.of2(t, T.tn_mop(T.Tensor.ar(t), T.Tensor.u(t), op, T.APairs{lo, hi}))

def op_mop(op: O.Op, +t: T.Tensor, lo: List<&2, U32>, hi: List<&2, U32>) -> T.Tensor:
  op_mop.put2(op, t, CR.cr_cdims(lo), CR.cr_cdims(hi))

def op_pad(+t: T.Tensor, lo: List<&2, U32>, hi: List<&2, U32>) -> T.Tensor:
  op_mop(O.OpsPAD{}, t, lo, hi)

def op_shr(+t: T.Tensor, lo: List<&2, U32>, hi: List<&2, U32>) -> T.Tensor:
  op_mop(O.OpsSHRINK{}, t, lo, hi)

# `MovementMixin.pad` (movement.py:186) as `_pad_constant` (op.py:282) reaches it:
def op_padc(+t: T.Tensor, +q: PK) -> T.Tensor: op_pad(t, [U32.sub(PK.k(q), 1)], [U32.add(PK.i(q), U32.sub(PK.k(q), 1))])

# `_pool` (movement.py:598-616) for `k_ = (k,)`, `stride = 1`, `dilation = 1` on a 1-D
def op_pool1.o(+q: PK) -> U32: U32.add(U32.sub(PK.i(q), PK.k(q)), 1)
def op_pool1.f(+q: PK) -> U32: U32.max(1, H.ceildiv_u32(U32.sub(op_pool1.o(q), 1), PK.i(q)))
# `i * f + d` -- upstream's `movement.py:626-627` uses this number twice and the two
def op_pool1.iz(+q: PK) -> U32: U32.add(U32.mul(PK.i(q), op_pool1.f(q)), 1)
def op_pool1.sz(+q: PK) -> U32: U32.mul(PK.k(q), op_pool1.iz(q))
def op_pool1.kk(+q: PK) -> U32: H.ceildiv_u32(op_pool1.sz(q), PK.i(q))
def op_pool1.rp(+t: T.Tensor, +q: PK) -> T.Tensor: op_repeat1(t, PK{PK.i(q), op_pool1.kk(q)})
def op_pool1.sh(+t: T.Tensor, +q: PK) -> T.Tensor:
  MX.mxw_reshape(op_shr(op_pool1.rp(t, q), [0], [op_pool1.sz(q)]), [PK.k(q), op_pool1.iz(q)])
def op_pool1.p3(+t: T.Tensor, +q: PK) -> T.Tensor:
  MX.mxw_reshape(op_shr(op_pool1.sh(t, q), [0, 0], [PK.k(q), op_pool1.o(q)]), [PK.k(q), op_pool1.o(q), 1])
def op_pool1.p4(+t: T.Tensor, +q: PK) -> T.Tensor:
  MX.mxw_reshape(op_shr(op_pool1.p3(t, q), [0, 0, 0], [PK.k(q), op_pool1.o(q), 1]), [PK.k(q), op_pool1.o(q)])
def op_pool1(+t: T.Tensor, +q: PK) -> T.Tensor: MX.mxw_permute(op_pool1.p4(t, q), [1, 0])

# `_cumalu` (op.py:752-756) for `axis = 0` and `op = Ops.ADD` on a 1-D source, which is
def op_cumalu.red(+p: T.Tensor) -> T.Tensor: MO.mo_sum(False{}, p, [1])
def op_cumalu(+t: T.Tensor, +q: PK) -> T.Tensor: op_cumalu.red(op_pool1(op_padc(t, q), PK{U32.add(PK.i(q), U32.sub(PK.k(q), 1)), PK.k(q)}))

# `arange` (op.py:166-195) for `stop is None`, `step = 1`, `dtype` GIVEN and
def op_arange.add(+x: T.Tensor, off: O.Const) -> T.Tensor: MO.mo_bin_c(x, O.OpsADD{}, off)
def op_arange.cast(+x: T.Tensor, dt: S.Dt) -> T.Tensor: MO.mo_cast_t(x, dt)
# `self.pad(pads)` (op.py:754) with `pads = ((n-1, 0),)`, so the pool's `i` is `2n-1` and
def op_arange.full(+ar: O.Arena, q: U1, +dev: S.Dev, step: O.Const, dt: S.Dt) -> T.Tensor:
  CR.cr_full(False{}, ar, step, dt, [U1.v(q)], dev)
def op_arange.put(off: O.Const, dt: S.Dt, +ar: O.Arena, +full: T.Tensor, +q: U1) -> T.Tensor:
  op_arange.cast(op_arange.add(op_cumalu(full, PK{U1.v(q), U1.v(q)}), off), dt)
def op_arange(+ar: O.Arena, n: U32, +dev: S.Dev) -> T.Tensor:
  +q: U1 = U1{n}
  op_arange.put(MO.mo_ki(4294967295), S.uint32(), ar,
    op_arange.full(ar, q, dev, MO.mo_ki(1), S.uint32()), q)

# `arange(n, 0, -1)` -- upstream's `mixin/op.py:887` CALL, and the INDEX VECTOR
def op_arange_neg(+ar: O.Arena, n: U32, +dev: S.Dev) -> T.Tensor:
  +q: U1 = U1{n}
  op_arange.put(MO.mo_ki(U32.add(U1.v(q), 1)), S.int32(), ar,
    op_arange.full(ar, q, dev, MO.mo_ki(4294967295), S.int32()), q)

# `_mop(Ops.STACK, arg=tensors[1:])` (ops.py:831-834) for one-dimensional operands, which
def op_stack0(+ar: O.Arena, u: U32, +us: List<&2, U32>) -> T.Tensor:
  T.tn_alu.put(O.UOp.new(ar, O.OpsSTACK{}, List.append(&2, U32, [u], us), O.ANone{}, O.TNone{}))

# `cat`'s all-equal-shapes arm (op.py:748), `dim = 0`, TWO operands, which is `self.stack
def op_cat1(+x: T.Tensor, +y: T.Tensor) -> T.Tensor:
  MX.mxw_reshape(op_stack0(T.Tensor.ar(y), T.Tensor.u(x), [T.Tensor.u(y)]), [U32.mul(2, op_dim0(x))])

# `counter[0:1]` and `counter[1:2]` -- `op.py:74 _getitem`'s SLICE arm on a 1-D source,
def rd_slice(+t: T.Tensor, k: U32) -> T.Tensor: MX.mxw_shrink(t, [k], [1])
def rd_scalar.put(+t: T.Tensor, n: U32) -> T.Tensor: MX.mxw_reshape(rd_slice(t, n), [])
def rd_scalar(+t: T.Tensor, k: U32) -> T.Tensor: rd_scalar.put(t, k)

# `src[0]` / `key[1]` / `src[i]` -- `op.py:74 _getitem`'s INT arm on axis 0, general in
def rd_zeros.go(n: Nat, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: rd_zeros.go(p, List.append(&2, U32, acc, [0]))

def rd_zeros(n: Nat) -> List<&2, U32>: rd_zeros.go(n, Nil{})

def rd_tail(+ds: List<&2, U32>) -> List<&2, U32>:
  match ds:
    case Nil{}: Nil{}
    case _ <> t: t

def rd_nd(+t: T.Tensor) -> U32: MX.mxm_len_u32(MX.mxw_dims_of(T.Tensor.ar(t), T.Tensor.u(t)))
def rd_take.lead(k: U32, n: U32) -> List<&2, U32>: List.append(&2, U32, [k], rd_zeros(U32.to_nat(U32.sub(n, 1))))
def rd_take.sz(q: U1, +ds: List<&2, U32>) -> List<&2, U32>: List.append(&2, U32, [1], rd_tail(ds))
def rd_take.of(+t: T.Tensor, +q: U1, +ds: List<&2, U32>) -> T.Tensor:
  MX.mxw_reshape(MX.mxw_shrink(t, rd_take.lead(U1.v(q), MX.mxm_len_u32(ds)), rd_take.sz(q, ds)), rd_tail(ds))

def rd_take(+t: T.Tensor, n: U32) -> T.Tensor:
  rd_take.of(t, U1{n}, MX.mxw_dims_of(T.Tensor.ar(t), T.Tensor.u(t)))

def rd_take.scalar(+t: T.Tensor, n: U32) -> T.Tensor: MX.mxw_reshape(rd_take.of(t, U1{n}, [0]), [])

# rand.py:12 `_threefry_random_bits`. THE WHOLE OF THE RANDOMNESS, and it is seven

def rd_c64(+t: T.Tensor) -> T.Tensor: MO.mo_cast_t(t, S.uint64())
def rd_c32(+t: T.Tensor) -> T.Tensor: MO.mo_cast_t(t, S.uint32())
def rd_shl32(+t: T.Tensor) -> T.Tensor: MO.mo_bin_c(t, O.OpsSHL{}, MO.mo_ki(32))
def rd_shr32(+t: T.Tensor) -> T.Tensor: MO.mo_bin_c(t, O.OpsSHR{}, MO.mo_ki(32))
def rd_p64(+hi: T.Tensor, +lo: T.Tensor) -> T.Tensor: MO.mo_bin(rd_shl32(rd_c64(hi)), O.OpsOR{}, rd_c64(lo))
def rd_tfb.x(+c0: T.Tensor, +c1: T.Tensor) -> T.Tensor: rd_p64(c1, c0)
def rd_tfb.three(+x: T.Tensor, +key: T.Tensor) -> T.Tensor:
  E.ew_threefry(x, E.ETen{rd_p64(rd_take.scalar(key, 1), rd_take.scalar(key, 0))})
# `x.cast(uint32).cat((x >> 32).cast(uint32))` (rand.py:15). THE CAST IS BUILT FIRST AND THE
def rd_tfb.cat(+x: T.Tensor) -> T.Tensor:
  +cx = rd_c32(x)
  op_cat1(cx, rd_c32(rd_shr32(MO.mo_arena(T.Tensor.ar(cx), x))))
def rd_tfb(+ar: O.Arena, +key: T.Tensor, +c0: T.Tensor, +c1: T.Tensor) -> T.Tensor:
  rd_tfb.cat(rd_tfb.three(rd_tfb.x(c0, c1), key))

# rand.py:18 `random_bits`. The loop is `for i in range(0, num, dtypes.u32.max)`

def rd_bits_num(+ds: List<&2, U32>, +dt: S.Dt) -> U32: H.ceildiv_u32(U32.mul(H.prod_u32(ds), S.Dt.itemsize(dt)), 4)
def rd_bits_half(n: U32) -> U32: H.ceildiv_u32(n, 2)
def rd_bits.half(n: U32) -> U32: rd_bits_half(n)
def rd_bits.clow(+ctr: T.Tensor) -> T.Tensor: MO.mo_bin_c(rd_slice(ctr, 0), O.OpsADD{}, MO.mo_ki(0))
def rd_bits.chigh(+ctr: T.Tensor) -> T.Tensor:
  MO.mo_bin(MO.mo_bin_c(rd_slice(ctr, 1), O.OpsADD{}, MO.mo_ki(0)), O.OpsADD{},
    MO.mo_cast_t(MO.mo_bin(rd_bits.clow(ctr), O.OpsCMPLT{}, rd_slice(ctr, 0)), S.uint32()))
def rd_bits.key(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor) -> T.Tensor:
  rd_tfb(ar, key, rd_bits.clow(ctr), rd_bits.chigh(ctr))
def rd_bits.c0(+ar: O.Arena, q: U1, +dev: S.Dev) -> T.Tensor: op_arange(ar, rd_bits_half(U1.v(q)), dev)
def rd_bits.c1.put(+ar: O.Arena, +c0: T.Tensor, q: U1) -> T.Tensor:
  MO.mo_bin_c(c0, O.OpsADD{}, MO.mo_ki(rd_bits_half(U1.v(q))))
def rd_bits.c1(+ar: O.Arena, +q: U1, +dev: S.Dev) -> T.Tensor:
  rd_bits.c1.put(ar, rd_bits.c0(ar, q, dev), q)
def rd_bits.tfb(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +q: U1, +dev: S.Dev) -> T.Tensor:
  rd_tfb(ar, key, rd_bits.c0(ar, q, dev), rd_bits.c1(ar, q, dev))
def rd_bits.flat(+b: T.Tensor) -> U32:
  U32.mul(MX.mxm_nth_u(MX.mxw_dims_of(T.Tensor.ar(b), T.Tensor.u(b)), 0),
          MX.mxm_nth_u(MX.mxw_dims_of(T.Tensor.ar(b), T.Tensor.u(b)), 1))
def rd_bits.cat(+b: T.Tensor) -> T.Tensor:
  MX.mxw_reshape(op_stack0(T.Tensor.ar(b), T.Tensor.u(b), Nil{}), [rd_bits.flat(b)])
def rd_bits(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, n: U32, +dev: S.Dev) -> T.Tensor:
  rd_bits.cat(rd_bits.tfb(ar, key, ctr, U1{n}, dev))

# rand.py:32 `_bits_to_rand`. `dtypes.finfo(dtype)` (dtype.py:113) is

def rd_nmant(bits: U32) -> U32:
  match bits:
    case 16: 10
    case 32: 23
    case _: 0

def rd_nmant.of(+dt: S.Dt) -> U32: rd_nmant(S.Dt.bits(dt))

# `{1: uint8, 2: uint16, 4: uint32, 8: uint64}[dtype.itemsize]` (rand.py:34) -- so the
def rd_uint_dt(sz: U32) -> S.Dt:
  match sz:
    case 1: S.uint8()
    case 2: S.uint16()
    case 4: S.uint32()
    case 8: S.uint64()
    case _: S.void()

def rd_uint_dt.of(+dt: S.Dt) -> S.Dt: rd_uint_dt(S.Dt.itemsize(dt))

def rd_one_bits(bits: U32) -> U32:
  match bits:
    case 16: 15360
    case 32: 1065353216
    case _: 0

def rd_one_bits.of(+dt: S.Dt) -> U32: rd_one_bits(S.Dt.bits(dt))
def rd_shift.put(+dt: S.Dt) -> U32: U32.sub(S.Dt.bits(dt), rd_nmant.of(dt))
def rd_shift(+dt: S.Dt) -> U32: rd_shift.put(dt)

def rd_bitcast(+ar: O.Arena, +t: T.Tensor, +dt: S.Dt) -> T.Tensor:
  E.ew_of(O.UOp.new(ar, O.OpsBITCAST{}, [T.Tensor.u(t)], O.ADt{dt}, O.TNone{}))

def rd_btr.ub(ub: Bool, +ar: O.Arena, +b: T.Tensor, +udt: S.Dt) -> T.Tensor:
  Bool.pick(T.Tensor, ub, rd_bitcast(ar, b, udt), b)

def rd_btr.rshift(+t: T.Tensor, +dt: S.Dt) -> T.Tensor: MO.mo_bin_c(t, O.OpsSHR{}, MO.mo_ki(rd_shift(dt)))
def rd_btr.orf(+t: T.Tensor, +dt: S.Dt) -> T.Tensor: MO.mo_bin_c(t, O.OpsOR{}, MO.mo_ki(rd_one_bits.of(dt)))
def rd_btr.sub(+t: T.Tensor) -> T.Tensor: MO.mo_sub(t, MO.mo_const_t(t, O.CFloat{1.0}))
def rd_btr.fc(+t: T.Tensor, +dt: S.Dt) -> T.Tensor: rd_bitcast(T.Tensor.ar(t), t, dt)
def rd_btr.of(ub: Bool, +ar: O.Arena, +b: T.Tensor, +ds: List<&2, U32>, +dt: S.Dt, +udt: S.Dt) -> T.Tensor:
  MX.mxw_reshape(rd_btr.sub(rd_btr.fc(rd_btr.orf(rd_btr.rshift(rd_btr.ub(ub, ar, b, udt), dt), dt), dt)), ds)

def rd_btr(ub: Bool, +ar: O.Arena, +b: T.Tensor, +ds: List<&2, U32>, +dt: S.Dt) -> T.Tensor:
  rd_btr.of(ub, ar, b, ds, dt, rd_uint_dt.of(dt))

# `UOp.clone` (ops.py:882) -- `ret = self.empty_like(device=device); return ret.after(ret.store
def rd_clone(+t: T.Tensor, +ds: List<&2, U32>, +dt: S.Dt, +dev: S.Dev) -> T.Tensor:
  CR.cr_after(CR.cr_empty_like(T.Tensor.ar(t), True{}, dt, dt, None{}, None{}, ds, dev), t)

# `dtypes.is_float(dt) and dt not in dtypes.weaks` -- rand.py:63's guard, asked as
def rd_ok_float(+dt: S.Dt) -> Bool: Bool.and(S.Dt.is_float(dt), Bool.not(D.md_weak(dt)))


# `_rand` (rand.py:40-43) -- `bits = cls.random_bits(key, counter, ceildiv(prod(shape) *
def rd_rand.of(contig: Bool, +out: T.Tensor, +ds: List<&2, U32>, +dt: S.Dt, +dev: S.Dev) -> T.Tensor:
  match contig:
    case True{}: rd_clone(out, ds, dt, dev)
    case _: out

def rd_rand(contig: Bool, +ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, +dt: S.Dt, +dev: S.Dev) -> T.Tensor:
  rd_rand.of(contig, rd_btr(False{}, ar, rd_bits(ar, key, ctr, rd_bits_num(ds, dt), dev), ds, dt), ds, dt, dev)

# rand.py:46 `_next_counter` -- ported over an INJECTED counter tensor, WITH THE WRITE.

def rd_mask(n: U32) -> U32: n
def rd_hi32(n: U32) -> U32: U32.shrn(n, 32n)
def rd_next.nlo(+q: U1, +ctr: T.Tensor) -> T.Tensor:
  MO.mo_bin_c(rd_slice(ctr, 0), O.OpsADD{}, MO.mo_ki(rd_mask(U1.v(q))))
def rd_next.cmp(+q: U1, +ctr: T.Tensor) -> T.Tensor:
  MO.mo_cast_t(MO.mo_bin(rd_next.nlo(q, ctr), O.OpsCMPLT{}, rd_scalar(ctr, 0)), S.uint32())
def rd_next.hi1(+q: U1, +ctr: T.Tensor) -> T.Tensor:
  MO.mo_bin_c(rd_slice(ctr, 1), O.OpsADD{}, MO.mo_ki(rd_hi32(U1.v(q))))
def rd_next.nhi(+q: U1, +ctr: T.Tensor) -> T.Tensor:
  MO.mo_bin(rd_next.hi1(q, ctr), O.OpsADD{}, rd_next.cmp(q, ctr))
def rd_next.cat(+x: T.Tensor, +y: T.Tensor) -> T.Tensor: op_cat1(x, y)
def rd_next.stored(+q: U1, +ctr: T.Tensor) -> T.Tensor:
  rd_next.cat(rd_next.nlo(q, ctr), rd_next.nhi(q, ctr))
def rd_next.lo(+q: U1, +c: T.Tensor) -> T.Tensor:
  MO.mo_sub(rd_slice(c, 0), MO.mo_const_t(c, MO.mo_ki(rd_mask(U1.v(q)))))
def rd_next.cmp2(+q: U1, +c: T.Tensor) -> T.Tensor:
  MO.mo_cast_t(MO.mo_bin(rd_scalar(c, 0), O.OpsCMPLT{}, MO.mo_const_t(c, MO.mo_ki(rd_mask(U1.v(q))))), S.uint32())
def rd_next.hi2(+q: U1, +c: T.Tensor) -> T.Tensor:
  MO.mo_sub(MO.mo_sub(rd_slice(c, 1), MO.mo_const_t(c, MO.mo_ki(rd_hi32(U1.v(q))))), rd_next.cmp2(q, c))
def rd_next(+ar: O.Arena, n: U32, +ctr: T.Tensor) -> T.Tensor:
  +q: U1 = U1{n}
  +c: T.Tensor = rd_next.stored(q, ctr)
  rd_next.cat(rd_next.lo(q, c), rd_next.hi2(q, c))
def rd_next.v.put(b: Bool) -> U32: Bool.pick(U32, b, 1, 0)
def rd_next.v(lo: U32, hi: U32, n: U32) -> H.I64:
  +c: PK = PK{lo, hi}
  +q: U1 = U1{n}
  +m = rd_mask(U1.v(q))
  +nl = U32.add(PK.i(c), m)
  +bh = rd_next.v.put(U32.is_lt(nl, PK.i(c)))
  +nh = U32.add(U32.add(PK.k(c), rd_hi32(U1.v(q))), bh)
  +bl = rd_next.v.put(U32.is_lt(nl, m))
  H.i64_of_hi_lo(U32.sub(U32.sub(nh, rd_hi32(U1.v(q))), bl), U32.sub(nl, m))

# rand.py:50 `rand`. `dt = to_dtype(dtype or dtypes.default_float)` (rand.py:62) and the

def rd_rand_cls(contig: Bool, +ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, +dt: S.Dt, +dev: S.Dev) -> T.Tensor:
  rd_rand(contig, ar, key, ctr, ds, dt, dev)

# rand.py:70 `rand_like` -- `type(self).rand(*self.shape, device=..., dtype=kwargs.pop
def rd_rand_like(contig: Bool, +ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +self_dt: S.Dt, +ds: List<&2, U32>, +dev: S.Dev) -> T.Tensor:
  rd_rand_cls(contig, ar, key, ctr, ds, self_dt, dev)

# `cos` (elementwise.py:500) -- `self = self.cast(least_upper_float(self.dtype))` then
def rd_cos(+ar: O.Arena, +t: T.Tensor) -> T.Tensor:
  E.ew_sin(MO.mo_sub(MO.mo_const_t(t, O.CFloat{1.5707963267948966}), t))

# `log` (elementwise.py:830) -- `self.log2() * math.log(2)`. `rd_log` has the same
def rd_log(+t: T.Tensor) -> T.Tensor: MO.mo_bin_c(E.ew_log2(t), O.OpsMUL{}, O.CFloat{0.6931471805599453})

# rand.py:88 `randn_like`. `src = self.stack(self).rand_like({kwargs, "dtype":
def rd_randn_like.src(+ar: O.Arena, +self: T.Tensor) -> T.Tensor:
  op_stack0(ar, T.Tensor.u(self), [T.Tensor.u(self)])

def rd_randn_like.rndn(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +src: T.Tensor, +dev: S.Dev) -> T.Tensor:
  rd_rand_like(True{}, ar, key, ctr, S.single(), MX.mxw_dims_of(T.Tensor.ar(src), T.Tensor.u(src)), dev)

def rd_randn_like.rot(+t: T.Tensor) -> T.Tensor: MO.mo_bin_c(t, O.OpsMUL{}, O.CFloat{6.283185307179586})
def rd_randn_like.cos(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +src: T.Tensor, +dev: S.Dev) -> T.Tensor:
  rd_cos(ar, rd_randn_like.rot(rd_take(src, 0)))
def rd_randn_like.rad(+ar: O.Arena, +src: T.Tensor) -> T.Tensor:
  E.ew_sqrt(MO.mo_bin_c(rd_log(MO.mo_sub(MO.mo_const_t(src, O.CFloat{1.0}), rd_take(src, 1))), O.OpsMUL{}, O.CFloat{F32.neg(2.0)}))
def rd_randn_like.of(+a: T.Tensor, +b: T.Tensor, +dt: S.Dt) -> T.Tensor:
  MO.mo_cast_t(MO.mo_bin(a, O.OpsMUL{}, b), dt)
def rd_randn_like.dt(half: Bool) -> S.Dt: Bool.pick(S.Dt, half, S.half(), S.single())
def rd_randn_like.put(half: Bool, +ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +self: T.Tensor, +dev: S.Dev) -> T.Tensor:
  rd_randn_like.of(rd_randn_like.cos(ar, key, ctr, rd_randn_like.src(ar, self), dev),
    rd_randn_like.rad(ar, rd_randn_like.src(ar, self)), rd_randn_like.dt(half))

# (rand.py:101) and then the Box-Muller tail (rand.py:103). `dtype` is `None` at every call
def rd_randn_like(half: Bool, +ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +self: T.Tensor, +dev: S.Dev) -> T.Tensor:
  rd_randn_like.put(half, ar, key, ctr, self, dev)

# rand.py:106 `randn` -- `cls.empty(*shape, kwargs).randn_like(dtype=dtype)`, and
def rd_randn(half: Bool, +ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, +dev: S.Dev) -> T.Tensor:
  rd_randn_like(half, ar, key, ctr, CR.cr_empty(ar, Some{S.single()}, ds, dev), dev)

# `uniform` (rand.py:158) -- `((high-low) * cls.rand(*shape, kwargs)).cast(dtype or
def rd_uniform.mul(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, lo: F32, hi: F32, +dev: S.Dev) -> T.Tensor:
  MO.mo_bin_c(rd_rand_cls(True{}, ar, key, ctr, ds, S.single(), dev), O.OpsMUL{}, O.CFloat{F32.sub(hi, lo)})
def rd_uniform.add(+t: T.Tensor, lo: F32) -> T.Tensor: MO.mo_bin_c(t, O.OpsADD{}, O.CFloat{lo})
def rd_uniform.cast(cast: Bool, +t: T.Tensor, +dt: S.Dt) -> T.Tensor:
  Bool.pick(T.Tensor, cast, MO.mo_cast_t(t, dt), t)
def rd_uniform(cast: Bool, +ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, +lo: F32, hi: F32, +dt: S.Dt, +dev: S.Dev) -> T.Tensor:
  rd_uniform.add(rd_uniform.cast(cast, rd_uniform.mul(ar, key, ctr, ds, lo, hi, dev), dt), lo)

# rand.py:122 `randint` -- `cls.uniform(*shape, low=low, high=high, dtype=dtype, kwargs)`
def rd_randint(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, lo: F32, hi: F32, +dt: S.Dt, +dev: S.Dev) -> T.Tensor:
  rd_uniform(True{}, ar, key, ctr, ds, lo, hi, dt, dev)

# rand.py:141 `normal` -- `std * cls.randn(*shape, kwargs) + mean` (rand.py:155). Both
def rd_normal(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, mean: F32, std: F32, +dev: S.Dev) -> T.Tensor:
  rd_uniform.add(MO.mo_bin_c(rd_randn(False{}, ar, key, ctr, ds, dev), O.OpsMUL{}, O.CFloat{std}), mean)

# rand.py:176 `scaled_uniform` -- `cls.uniform(*shape, low=-1.0, high=1.0, kwargs).mul
def rd_scaled_uniform(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, scale: F32, +dev: S.Dev) -> T.Tensor:
  MO.mo_bin_c(rd_uniform(False{}, ar, key, ctr, ds, F32.neg(1.0), 1.0, S.single(), dev), O.OpsMUL{}, O.CFloat{scale})

# rand.py:192 `glorot_uniform` -- `bound = (6 / (argfix(*shape)[0] + prod(argfix(*shape)
def rd_glorot_uniform(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, +bound: F32, +dev: S.Dev) -> T.Tensor:
  rd_uniform(False{}, ar, key, ctr, ds, F32.neg(bound), bound, S.single(), dev)

# rand.py:208 `kaiming_uniform` -- `bound = (6 / (1 + a  2) / prod(argfix(*shape)[1:]))
def rd_kaiming_uniform(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, +bound: F32, +dev: S.Dev) -> T.Tensor:
  rd_glorot_uniform(ar, key, ctr, ds, bound, dev)

# rand.py:224 `kaiming_normal` -- `std = (2 / (1 + a  2) / prod(argfix(*shape)[1:]))
def rd_kaiming_normal(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, +ds: List<&2, U32>, std: F32, +dev: S.Dev) -> T.Tensor:
  rd_normal(ar, key, ctr, ds, 0.0, std, dev)

# rand.py:240 `randperm` -- `cls.rand(n, device=device, kwargs).argsort().cast(dtype)`
def rd_randperm(+ar: O.Arena, +key: T.Tensor, +ctr: T.Tensor, n: U32, +dev: S.Dev) -> T.Tensor:
  rd_rand_like(True{}, ar, key, ctr, S.single(), [n], dev)

# rand.py:251 `multinomial`. PORTED: the `weight = self.unsqueeze(0) if self.ndim == 1 else
def rd_multi.of(one: Bool, +w: T.Tensor, +ds: List<&2, U32>) -> T.Tensor:
  Bool.pick(T.Tensor, one, MX.mxw_reshape(w, List.append(&2, U32, [1], ds)), w)

def rd_multi(one: Bool, +w: T.Tensor) -> T.Tensor:
  rd_multi.of(one, w, MX.mxw_dims_of(T.Tensor.ar(w), T.Tensor.u(w)))

def rd_cast_i32(+t: T.Tensor) -> T.Tensor: MO.mo_cast_t(t, S.int32())

def rd_drop.pick.of(+q: U1, +t: T.Tensor) -> T.Tensor:
  Bool.pick(T.Tensor, U32.is_eq(U1.v(q), 0), t,
    Bool.pick(T.Tensor, U32.is_eq(U1.v(q), 1), CR.cr_const_like(True{}, T.Tensor.ar(t), MO.mo_ki(0), S.single(), MX.mxw_dims_of(T.Tensor.ar(t), T.Tensor.u(t))), t))

def rd_drop.pick(arm: U32, +t: T.Tensor) -> T.Tensor: rd_drop.pick.of(U1{arm}, t)

# rand.py:298 `scaled_dot_product_attention`. PORTED: the `least_upper_dtype(q.dtype,
def rd_sdpa_dt(+q: S.Dt, +k: S.Dt) -> S.Dt: F.least_upper.of(F.least_upper.of(q, k), S.single())


def rd_row.of(+nm: String, +ar: O.Arena, +c: CR.CU, +xs: List<&2, U32>) -> IO(Unit):
  CR.cr_g.of(nm, ar, c, xs)
def rd_row(nm: String, +t: T.Tensor) -> IO(Unit):
  rd_row.of(nm, T.Tensor.ar(t), CR.CU{T.Tensor.u(t)},
    O.UOp.toposort(O.Arena.budget(T.Tensor.ar(t)), T.Tensor.ar(t), T.Tensor.u(t)))
def rd_np.put(+fx: F.Folded, u: U32) -> Bool:
  Bool.not(Maybe.is_none(&2, S.Dt, F.fold.dt(F.Folded.ar(fx), F.Folded.t(fx), u)))
def rd_np(nm: String, +t: T.Tensor) -> IO(Unit):
  IO.print(String.concat([nm, "_np=", Bool.show(rd_np.put(F.folded(T.Tensor.ar(t)), T.Tensor.u(t)))]))
def rd_bl(nm: String, b: Bool) -> IO(Unit): IO.print(String.concat([nm, "=", Bool.show(b)]))
def rd_nm(nm: String, s: String) -> IO(Unit): IO.print(String.concat([nm, "=", s]))

# `Tensor._device_seeds[device]` (tensor.py:463) and `Tensor._device_rng_counters[device]`

def rd_state(+ar: O.Arena) -> T.Tensor: CR.cr_empty(ar, Some{S.uint32()}, [2], S.D1{0})
def rd_key(+ar: O.Arena) -> T.Tensor: rd_state(ar)
def rd_fx2d() -> T.Tensor: MO.mo_fx2d()
def rd_fx1d() -> T.Tensor: MO.mo_fx1d()

# --- THE BORROWED BLOCK (op.py:166 `arange`). `_g` ONLY, and the row name says `_np`.


#    and no row could see it. `ref_dropout_p1` (`p = 1.0`, the value rand.py:295 branches
