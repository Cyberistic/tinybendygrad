import Base
import ../LAWS.bend as L
import ./spec.bend as S
import ./alu.bend as A

def nat_max_idem(+v: Nat) -> {Nat.max(v, v) == v : Nat}:
  match v:
    case 0n:
      {==}
    case 1n+p:
      %nat_max_idem(p) : {1n+Nat.max(p, p) == 1n+_ : Nat}
      {==}

def pick_idem(v: Nat) -> {S.pick_dim(v, v) == v : Nat}:
  match v:
    case 0n:
      {==}
    case 1n:
      {==}
    case 1n+1n+p:
      {==}

def L.max_dim_idempotent(x):
  match x:
    case S.SN{v}:
      %pick_idem(v) : {S.SN{S.pick_dim(v, v)} == S.SN{_} : S.Sdim}
      {==}
    case S.SS{p}:
      {==}

def snoc(h: S.Sdim, t: List<&2, S.Sdim>) -> List<&2, S.Sdim>:
  h <> t

# Cons with a FIXED head, so the function Equal.cong sees is unary in the tail.
def cons_head(h: S.Sdim) -> (List<&2, S.Sdim> -> List<&2, S.Sdim>):
  t => h <> t

# Cons with a FIXED tail, for the other direction.
def cons_tail(t: List<&2, S.Sdim>) -> (S.Sdim -> List<&2, S.Sdim>):
  h => h <> t

# Append two lists.
def append(a: List<&2, S.Sdim>, b: List<&2, S.Sdim>) -> List<&2, S.Sdim>:
  match a:
    case Nil{}: b
    case x <> xs: snoc(x, append(xs, b))

def cons_mid(h: S.Sdim, t: List<&2, S.Sdim>) -> (S.Sdim -> List<&2, S.Sdim>):
  m => snoc(h, snoc(m, t))

def cons_at(prefix: List<&2, S.Sdim>, suffix: List<&2, S.Sdim>) -> (S.Sdim -> List<&2, S.Sdim>):
  x => append(prefix, snoc(x, suffix))

def L.zip_max_idempotent(s):
  match s:
    case Nil{}:
      {==}
    case x <> xs:
      ih = L.zip_max_idempotent(xs)
      +md = S.Shape.max_dim(x, x)
      +mh = L.max_dim_idempotent(x)
      f1 = cons_head(md)
      f2 = cons_tail(xs)
      +zmx = S.zip_max(xs, xs)
      left = snoc(md, zmx)
      mid = snoc(md, xs)
      end = snoc(x, xs)
      c1 = Equal.cong(List<&2, S.Sdim>, List<&2, S.Sdim>, f1, zmx, xs, ih)
      c2 = Equal.cong(S.Sdim, List<&2, S.Sdim>, f2, md, x, mh)
      Equal.trans(List<&2, S.Sdim>, left, mid, end, c1, c2)

def of_shape(ds: List<&2, S.Sdim>) -> S.Shape:
  S.Shape.of(ds)

def some_shape(sh: S.Shape) -> Maybe<&2, S.Shape>:
  Some{sh}

def zip_maybe_idem(m: Maybe<&2, S.Shape>) -> {S.dims_zip_max(m, m) == m : Maybe<&2, S.Shape>}:
  match m:
    case None{}:
      {==}
    case Some{sh}:
      match sh:
        case S.Sh{+ds}:
          ih = L.zip_max_idempotent(ds)
          c1 = Equal.cong(List<&2, S.Sdim>, S.Shape, of_shape, S.zip_max(ds, ds), ds, ih)
          c2 = Equal.cong(S.Shape, Maybe<&2, S.Shape>, some_shape, S.Shape.of(S.zip_max(ds, ds)), S.Shape.of(ds), c1)
          c2

def nat_mul_zero_r(k: Nat) -> {Nat.mul(k, 0n) == 0n : Nat}:
  match k:
    case 0n:
      {==}
    case 1n+p:
      nat_mul_zero_r(p)

def nat_add_zero(x: Nat) -> {Nat.add(x, 0n) == x : Nat}:
  match x:
    case 0n:
      {==}
    case 1n+p:
      +q = p
      %nat_add_zero(q) : {1n+Nat.add(q, 0n) == 1n+_ : Nat}
      {==}

def nat_add_assoc(x: Nat, +y: Nat, +z: Nat) -> {Nat.add(x, Nat.add(y, z)) == Nat.add(Nat.add(x, y), z) : Nat}:
  match x:
    case 0n:
      {==}
    case 1n+p:
      +q = p
      %nat_add_assoc(q, y, z) : {1n+Nat.add(q, Nat.add(y, z)) == 1n+_ : Nat}
      {==}

def nat_add_succ_r(y: Nat, +p: Nat) -> {Nat.add(y, 1n+p) == 1n+Nat.add(y, p) : Nat}:
  match y:
    case 0n:
      {==}
    case 1n+q0:
      +q = q0
      ih = nat_add_succ_r(q, p)
      sih = Equal.sym(Nat, Nat.add(q, 1n+p), 1n+Nat.add(q, p), ih)
      %sih : {1n+_ == 2n+Nat.add(q, p) : Nat}
      {==}

def nat_add_comm(x: Nat, +y: Nat) -> {Nat.add(x, y) == Nat.add(y, x) : Nat}:
  match x:
    case 0n:
      Equal.sym(Nat, Nat.add(y, 0n), y, nat_add_zero(y))
    case 1n+p0:
      +p = p0
      ih = nat_add_comm(p, y)
      succ = nat_add_succ_r(y, p)
      ssucc = Equal.sym(Nat, Nat.add(y, 1n+p), 1n+Nat.add(y, p), succ)
      %ssucc : {1n+Nat.add(p, y) == _ : Nat}
      sih = Equal.sym(Nat, Nat.add(p, y), Nat.add(y, p), ih)
      %sih : {1n+_ == 1n+Nat.add(y, p) : Nat}
      {==}

def add_by(c: Nat) -> (Nat -> Nat):
  x => Nat.add(x, c)

def nat_add_swap(+x: Nat, +y: Nat, +z: Nat) -> {Nat.add(x, Nat.add(y, z)) == Nat.add(y, Nat.add(x, z)) : Nat}:
  left = nat_add_assoc(x, y, z)
  comm = nat_add_comm(x, y)
  mid = Equal.cong(Nat, Nat, add_by(z), Nat.add(x, y), Nat.add(y, x), comm)
  right = Equal.sym(Nat, Nat.add(y, Nat.add(x, z)), Nat.add(Nat.add(y, x), z), nat_add_assoc(y, x, z))
  step = Equal.trans(Nat, Nat.add(Nat.add(x, y), z), Nat.add(Nat.add(y, x), z), Nat.add(y, Nat.add(x, z)), mid, right)
  Equal.trans(Nat, Nat.add(x, Nat.add(y, z)), Nat.add(Nat.add(x, y), z), Nat.add(y, Nat.add(x, z)), left, step)

def nat_mul_one_r(k: Nat) -> {Nat.mul(k, 1n) == k : Nat}:
  match k:
    case 0n:
      {==}
    case 1n+p:
      +q = p
      %nat_mul_one_r(q) : {Nat.add(1n, Nat.mul(q, 1n)) == Nat.add(1n, _) : Nat}
      {==}

def nat_mul_dist(x: Nat, +y: Nat, +z: Nat) -> {Nat.mul(Nat.add(x, y), z) == Nat.add(Nat.mul(x, z), Nat.mul(y, z)) : Nat}:
  match x:
    case 0n:
      {==}
    case 1n+p:
      +q = p
      ih = nat_mul_dist(q, y, z)
      sih = Equal.sym(Nat, Nat.mul(Nat.add(q, y), z), Nat.add(Nat.mul(q, z), Nat.mul(y, z)), ih)
      %sih : {Nat.add(z, _) == Nat.add(Nat.add(z, Nat.mul(q, z)), Nat.mul(y, z)) : Nat}
      nat_add_assoc(z, Nat.mul(q, z), Nat.mul(y, z))

def nat_mul_assoc(a: Nat, +b: Nat, +c: Nat) -> {Nat.mul(a, Nat.mul(b, c)) == Nat.mul(Nat.mul(a, b), c) : Nat}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      +q = p
      ih = nat_mul_assoc(q, b, c)
      dist = nat_mul_dist(b, Nat.mul(q, b), c)
      sdist = Equal.sym(Nat, Nat.mul(Nat.add(b, Nat.mul(q, b)), c), Nat.add(Nat.mul(b, c), Nat.mul(Nat.mul(q, b), c)), dist)
      %sdist : {Nat.add(Nat.mul(b, c), Nat.mul(q, Nat.mul(b, c))) == _ : Nat}
      sih = Equal.sym(Nat, Nat.mul(q, Nat.mul(b, c)), Nat.mul(Nat.mul(q, b), c), ih)
      %sih : {Nat.add(Nat.mul(b, c), _) == Nat.add(Nat.mul(b, c), Nat.mul(Nat.mul(q, b), c)) : Nat}
      {==}

def nat_mul_succ_r(b: Nat, +p: Nat) -> {Nat.mul(b, 1n+p) == Nat.add(b, Nat.mul(b, p)) : Nat}:
  match b:
    case 0n:
      {==}
    case 1n+q0:
      +q = q0
      ih = nat_mul_succ_r(q, p)
      sih = Equal.sym(Nat, Nat.mul(q, 1n+p), Nat.add(q, Nat.mul(q, p)), ih)
      %sih : {Nat.add(1n+p, _) == Nat.add(1n+q, Nat.add(p, Nat.mul(q, p))) : Nat}
      swap = nat_add_swap(p, q, Nat.mul(q, p))
      sswap = Equal.sym(Nat, Nat.add(p, Nat.add(q, Nat.mul(q, p))), Nat.add(q, Nat.add(p, Nat.mul(q, p))), swap)
      %sswap : {1n+_ == 1n+Nat.add(q, Nat.add(p, Nat.mul(q, p))) : Nat}
      {==}

def mul_by(c: Nat) -> (Nat -> Nat):
  x => Nat.mul(x, c)

def nat_mul_comm(a: Nat, +b: Nat) -> {Nat.mul(a, b) == Nat.mul(b, a) : Nat}:
  match a:
    case 0n:
      Equal.sym(Nat, Nat.mul(b, 0n), 0n, nat_mul_zero_r(b))
    case 1n+p0:
      +p = p0
      ih = nat_mul_comm(p, b)
      succ = nat_mul_succ_r(b, p)
      ssucc = Equal.sym(Nat, Nat.mul(b, 1n+p), Nat.add(b, Nat.mul(b, p)), succ)
      %ssucc : {Nat.add(b, Nat.mul(p, b)) == _ : Nat}
      sih = Equal.sym(Nat, Nat.mul(p, b), Nat.mul(b, p), ih)
      %sih : {Nat.add(b, _) == Nat.add(b, Nat.mul(b, p)) : Nat}
      {==}

def nat_mul_swap(+a: Nat, +b: Nat, +c: Nat) -> {Nat.mul(a, Nat.mul(b, c)) == Nat.mul(b, Nat.mul(a, c)) : Nat}:
  left = nat_mul_assoc(a, b, c)
  comm = nat_mul_comm(a, b)
  mid = Equal.cong(Nat, Nat, mul_by(c), Nat.mul(a, b), Nat.mul(b, a), comm)
  right = Equal.sym(Nat, Nat.mul(b, Nat.mul(a, c)), Nat.mul(Nat.mul(b, a), c), nat_mul_assoc(b, a, c))
  step = Equal.trans(Nat, Nat.mul(Nat.mul(a, b), c), Nat.mul(Nat.mul(b, a), c), Nat.mul(b, Nat.mul(a, c)), mid, right)
  Equal.trans(Nat, Nat.mul(a, Nat.mul(b, c)), Nat.mul(Nat.mul(a, b), c), Nat.mul(b, Nat.mul(a, c)), left, step)

def split(ds: List<&2, S.Sdim>, n: Nat) -> {Nat.mul(S.prod(List.drop(&2, S.Sdim, ds, n)), S.prod(List.take(&2, S.Sdim, ds, n))) == S.prod(ds) : Nat}:
  match ds:
    case Nil{}:
      {==}
    case d <> r:
      match n:
        case 0n:
          nat_mul_one_r(S.prod(d <> r))
        case 1n+p:
          +q = p
          +dd = d
          +rr = r
          ih = split(rr, q)
          dim = S.dim_of(dd)
          dropp = S.prod(List.drop(&2, S.Sdim, rr, q))
          takep = S.prod(List.take(&2, S.Sdim, rr, q))
          swapped = nat_mul_swap(dropp, dim, takep)
          sswap = Equal.sym(Nat, Nat.mul(dropp, Nat.mul(dim, takep)), Nat.mul(dim, Nat.mul(dropp, takep)), swapped)
          %sswap : {_ == Nat.mul(dim, S.prod(rr)) : Nat}
          sih = Equal.sym(Nat, Nat.mul(dropp, takep), S.prod(rr), ih)
          %sih : {Nat.mul(dim, _) == Nat.mul(dim, S.prod(rr)) : Nat}
          {==}

def reduce_numel_go(m: Maybe<&2, S.Shape>, n: Nat) -> {Nat.mul(S.dims_prod(S.Sp.shape.reduce(m, n)), S.prod(List.take(&2, S.Sdim, L.dims_of.go(m), n))) == S.dims_prod(m) : Nat}:
  match m:
    case None{}:
      {==}
    case Some{sh}:
      match sh:
        case S.Sh{ds}:
          split(ds, n)

def stack_numel_go(k: Nat, m: Maybe<&2, S.Shape>) -> {S.dims_prod(S.Sp.shape.stack(m, k)) == Nat.mul(k, S.dims_prod(m)) : Nat}:
  match m:
    case None{}:
      Equal.sym(Nat, Nat.mul(k, 0n), 0n, nat_mul_zero_r(k))
    case Some{sh}:
      match sh:
        case S.Sh{+ds}:
          {==}

def L.permute_preserves_numel(t, order):
  {==}

# tinyspec: "Reverse along flagged axes." Same column, same arm.
def L.flip_preserves_numel(t, flags):
  {==}

def pick_dim_one_right(a: Nat) -> {S.pick_dim(a, 1n) == a : Nat}:
  match a:
    case 0n:
      {==}
    case 1n:
      {==}
    case 1n+1n+p:
      {==}

def pick_dim_one_left(b: Nat) -> {S.pick_dim(1n, b) == b : Nat}:
  {==}

def pick_dim_same(a: Nat) -> {S.pick_dim(a, a) == a : Nat}:
  match a:
    case 0n:
      {==}
    case 1n:
      {==}
    case 1n+1n+p:
      {==}

def elem_pick_gemm(m: Nat, k: Nat, n: Nat) -> {S.elem_pick([S.SN{m}, S.SN{k}, S.SN{1n}], [S.SN{1n}, S.SN{k}, S.SN{n}]) == [S.SN{m}, S.SN{k}, S.SN{n}] : List<&2, S.Sdim>}:
  match m:
    case 0n:
      match k:
        case 0n:
          match n:
            case 0n:
              {==}
            case 1n:
              {==}
            case 1n+1n+r:
              {==}
        case 1n:
          match n:
            case 0n:
              {==}
            case 1n:
              {==}
            case 1n+1n+r:
              {==}
        case 1n+1n+q:
          match n:
            case 0n:
              {==}
            case 1n:
              {==}
            case 1n+1n+r:
              {==}
    case 1n:
      match k:
        case 0n:
          match n:
            case 0n:
              {==}
            case 1n:
              {==}
            case 1n+1n+r:
              {==}
        case 1n:
          match n:
            case 0n:
              {==}
            case 1n:
              {==}
            case 1n+1n+r:
              {==}
        case 1n+1n+q:
          match n:
            case 0n:
              {==}
            case 1n:
              {==}
            case 1n+1n+r:
              {==}
    case 1n+1n+p:
      match k:
        case 0n:
          match n:
            case 0n:
              {==}
            case 1n:
              {==}
            case 1n+1n+r:
              {==}
        case 1n:
          match n:
            case 0n:
              {==}
            case 1n:
              {==}
            case 1n+1n+r:
              {==}
        case 1n+1n+q:
          match n:
            case 0n:
              {==}
            case 1n:
              {==}
            case 1n+1n+r:
              {==}

def max_dim_one_right(a: S.Sdim) -> {S.Shape.max_dim(a, S.SN{1n}) == a : S.Sdim}:
  match a:
    case S.SN{v}:
      match v:
        case 0n:
          {==}
        case 1n:
          {==}
        case 1n+1n+p:
          {==}
    case S.SS{_}:
      {==}

def max_dim_one_left(b: S.Sdim) -> {S.Shape.max_dim(S.SN{1n}, b) == b : S.Sdim}:
  match b:
    case S.SN{v}:
      match v:
        case 0n:
          {==}
        case 1n:
          {==}
        case 1n+1n+p:
          {==}
    case S.SS{_}:
      {==}

def max_dim_same(a: S.Sdim) -> {S.Shape.max_dim(a, a) == a : S.Sdim}:
  match a:
    case S.SN{v}:
      match v:
        case 0n:
          {==}
        case 1n:
          {==}
        case 1n+1n+p:
          {==}
    case S.SS{_}:
      {==}

def L.reshape_preserves_numel(t, dst, premise):
  premise


def L.pad_numel_is_the_new_shape(t, off, size):
  {==}

def L.shrink_numel_is_the_new_shape(t, off, size):
  {==}

def L.pad_shrink_round_trip(t, off, size, premise):
  premise

def L.stack_numel_is_the_leading_axis_times_the_operands(t, rest, bs, premise):
  stack_numel_go(Nat.add(List.length(&2, S.Sp, rest), 1n), S.Sp.shape(t))

def L.reduce_numel_divides_by_the_reduced_axes(t, n):
  reduce_numel_go(S.Sp.shape(t), n)

def bcast_axes(a: List<&2, S.Sdim>, b: List<&2, S.Sdim>, ca: S.AllSN(a), cb: S.AllSN(b), same: S.SameLen(a, b)) -> {S.zip_max(a, b) == S.elem_pick(a, b) : List<&2, S.Sdim>}:
  match a:
    case Nil{}:
      match b:
        case Nil{}:
          {==}
        case _ <> _:
          match same:
    case S.SN{va} <> ra:
      match b:
        case Nil{}:
          match same:
        case S.SN{vb} <> rb:
          ih = bcast_axes(ra, rb, ca, cb, same)
          f = cons_head(S.SN{S.pick_dim(va, vb)})
          Equal.cong(List<&2, S.Sdim>, List<&2, S.Sdim>, f, S.zip_max(ra, rb), S.elem_pick(ra, rb), ih)
        case S.SS{_} <> _:
          match cb:
    case S.SS{_} <> _:
      match ca:

def L.broadcast_is_elementwise_max(a, b, sa, sb, pa, pb, same, ca, cb):
  spa = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(a), Some{sa}, pa)
  %spa : {S.dims_zip_max(_, S.Sp.shape(b)) == Some{S.Sh{S.elem_pick(S.Shape.to_dims(sa), S.Shape.to_dims(sb))}} : Maybe<&2, S.Shape>}
  spb = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(b), Some{sb}, pb)
  %spb : {S.dims_zip_max(Some{sa}, _) == Some{S.Sh{S.elem_pick(S.Shape.to_dims(sa), S.Shape.to_dims(sb))}} : Maybe<&2, S.Shape>}
  ih = bcast_axes(S.Shape.to_dims(sa), S.Shape.to_dims(sb), ca, cb, same)
  c1 = Equal.cong(List<&2, S.Sdim>, S.Shape, of_shape, S.zip_max(S.Shape.to_dims(sa), S.Shape.to_dims(sb)), S.elem_pick(S.Shape.to_dims(sa), S.Shape.to_dims(sb)), ih)
  Equal.cong(S.Shape, Maybe<&2, S.Shape>, some_shape, S.Shape.of(S.zip_max(S.Shape.to_dims(sa), S.Shape.to_dims(sb))), S.Shape.of(S.elem_pick(S.Shape.to_dims(sa), S.Shape.to_dims(sb))), c1)

def L.recip_takes_the_source_dtype(a):
  {==}

def L.trunc_takes_the_source_dtype(a):
  {==}

def L.add_takes_the_source_dtype(a, b):
  {==}

def L.mul_takes_the_source_dtype(a, b):
  {==}

def L.max_takes_the_source_dtype(a, b):
  {==}

def L.mod_takes_the_source_dtype(a, b):
  {==}

def L.idiv_takes_the_source_dtype(a, b):
  {==}

def L.xor_takes_the_source_dtype(a, b):
  {==}

def L.or_takes_the_source_dtype(a, b):
  {==}

def L.and_takes_the_source_dtype(a, b):
  {==}

def L.shr_takes_the_source_dtype(a, b):
  {==}

def L.shl_takes_the_source_dtype(a, b):
  {==}

def L.contiguous_backward_takes_the_source_dtype(a):
  {==}

def L.movement_preserves_device(a):
  {==}

def L.alu_preserves_device(a, b):
  {==}

def L.source_op_device_is_from_arg(size, dt, dev, addr):
  {==}

def L.copy_device_is_from_arg(buf, dev):
  {==}

def L.const_has_no_device(v, dt):
  {==}

def L.range_has_no_device(bound):
  {==}

def L.after_preserves_device(buf, deps):
  {==}

def L.call_device_is_the_body_device(body, args):
  {==}

def L.stack_device_is_the_first_element_device(a, b):
  {==}

def L.reshape_preserves_dtype(t, src, dst):
  {==}

def L.permute_preserves_dtype(t, order):
  {==}

def L.expand_preserves_dtype(t, pre, total):
  {==}

def L.pad_preserves_dtype(t, off, size):
  {==}

def L.shrink_preserves_dtype(t, off, size):
  {==}

def L.bitcast_takes_the_target_dtype(t, dt):
  {==}

def L.cast_takes_the_target_dtype(t, dt):
  {==}

def L.index_preserves_device(t, a):
  {==}

# AND THEIR DTYPE, which the spec's table gives as src[0].dtype for both.
def L.index_preserves_dtype(t, a):
  {==}

def L.reduce_preserves_dtype(t, ranges, op, n):
  {==}

def L.reduce_preserves_device(t, ranges, op, n):
  {==}

def L.movement_preserves_min_max(a):
  {==}

def L.copy_preserves_min_max(buf, dev):
  {==}

def L.after_preserves_min_max(buf, deps):
  {==}

def L.bitcast_takes_the_dtype_range(a, dt):
  {==}

# V-quinquies. The SHAPE column for the ops the spec pins it on.
def L.buffer_shape_is_its_size(size, dt, dev, addr):
  {==}

def L.alloc_shape_is_its_size(size, dt, dev, addr):
  {==}

def L.const_shape_is_empty(v, dt):
  {==}

def L.load_shape_is_the_buffer_shape(buf, alt, gate):
  {==}

def L.copy_shape_is_the_buffer_shape(buf, dev):
  {==}

def L.cast_preserves_shape(t, dt):
  {==}

def L.bitcast_preserves_shape(t, dt):
  {==}

def L.range_shape_is_empty(bound):
  {==}

def L.param_shape_is_its_size(size, dt, dev):
  {==}

def L.unshard_preserves_the_source_shape(t, ranges, axes):
  {==}

def L.index_of_no_operands_keeps_the_base_shape(t):
  {==}

def L.add_is_elementwise(a, b, premise):
  %premise : {S.dims_zip_max(S.Sp.shape(a), _) == S.Sp.shape(a) : Maybe<&2, S.Shape>}
  ih = zip_maybe_idem(S.Sp.shape(a))
  %ih : {S.dims_zip_max(S.Sp.shape(a), S.Sp.shape(a)) == _ : Maybe<&2, S.Shape>}
  {==}

def L.mul_is_elementwise(a, b, premise):
  %premise : {S.dims_zip_max(S.Sp.shape(a), _) == S.Sp.shape(a) : Maybe<&2, S.Shape>}
  ih = zip_maybe_idem(S.Sp.shape(a))
  %ih : {S.dims_zip_max(S.Sp.shape(a), S.Sp.shape(a)) == _ : Maybe<&2, S.Shape>}
  {==}

def L.max_is_elementwise(a, b, premise):
  %premise : {S.dims_zip_max(S.Sp.shape(a), _) == S.Sp.shape(a) : Maybe<&2, S.Shape>}
  ih = zip_maybe_idem(S.Sp.shape(a))
  %ih : {S.dims_zip_max(S.Sp.shape(a), S.Sp.shape(a)) == _ : Maybe<&2, S.Shape>}
  {==}

def L.cmp_lt_is_elementwise(a, b, premise):
  %premise : {S.dims_zip_max(S.Sp.shape(a), _) == S.Sp.shape(a) : Maybe<&2, S.Shape>}
  ih = zip_maybe_idem(S.Sp.shape(a))
  %ih : {S.dims_zip_max(S.Sp.shape(a), S.Sp.shape(a)) == _ : Maybe<&2, S.Shape>}
  {==}

def L.cmp_eq_is_elementwise(a, b, premise):
  %premise : {S.dims_zip_max(S.Sp.shape(a), _) == S.Sp.shape(a) : Maybe<&2, S.Shape>}
  ih = zip_maybe_idem(S.Sp.shape(a))
  %ih : {S.dims_zip_max(S.Sp.shape(a), S.Sp.shape(a)) == _ : Maybe<&2, S.Shape>}
  {==}

def L.cmp_ne_is_elementwise(a, b, premise):
  %premise : {S.dims_zip_max(S.Sp.shape(a), _) == S.Sp.shape(a) : Maybe<&2, S.Shape>}
  ih = zip_maybe_idem(S.Sp.shape(a))
  %ih : {S.dims_zip_max(S.Sp.shape(a), S.Sp.shape(a)) == _ : Maybe<&2, S.Shape>}
  {==}

def L.truncdiv_is_elementwise(a, b, premise):
  %premise : {S.dims_zip_max(S.Sp.shape(a), _) == S.Sp.shape(a) : Maybe<&2, S.Shape>}
  ih = zip_maybe_idem(S.Sp.shape(a))
  %ih : {S.dims_zip_max(S.Sp.shape(a), S.Sp.shape(a)) == _ : Maybe<&2, S.Shape>}
  {==}

def L.truncmod_is_elementwise(a, b, premise):
  %premise : {S.dims_zip_max(S.Sp.shape(a), _) == S.Sp.shape(a) : Maybe<&2, S.Shape>}
  ih = zip_maybe_idem(S.Sp.shape(a))
  %ih : {S.dims_zip_max(S.Sp.shape(a), S.Sp.shape(a)) == _ : Maybe<&2, S.Shape>}
  {==}

def drop_zero(l: List<&2, S.Sdim>) -> {List.drop(&2, S.Sdim, l, 0n) == l : List<&2, S.Sdim>}:
  match l:
    case Nil{}:
      {==}
    case h <> t:
      ih = drop_zero(t)
      {==}


def reduce_two(k: Nat, d: Nat) -> {S.Sp.shape.reduce(Some{S.Shape.of([S.SN{k}, S.SN{d}])}, 1n) == Some{S.Shape.of([S.SN{d}])} : Maybe<&2, S.Shape>}:
  {==}



# The `SN` constructor, as a FUNCTION, so `Equal.cong` can use it.
def sn_of(n: Nat) -> S.Sdim:
  S.SN{n}


def one_eq(a: S.Sdim, b: S.Sdim, e: {a == b : S.Sdim}) -> {snoc(a, Nil{}) == snoc(b, Nil{}) : List<&2, S.Sdim>}:
  +nil : List<&2, S.Sdim> = Nil{}
  f = cons_tail(nil)
  Equal.cong(S.Sdim, List<&2, S.Sdim>, f, a, b, e)

def sn_eq(a: Nat, b: Nat, e: {a == b : Nat}) -> {S.SN{a} == S.SN{b} : S.Sdim}:
  f = sn_of
  Equal.cong(Nat, S.Sdim, f, a, b, e)
def elem_pick_prod_mask(+k: Nat, +d: Nat) -> {S.elem_pick(snoc(S.SN{k}, snoc(S.SN{d}, Nil{})), snoc(S.SN{1n}, snoc(S.SN{d}, Nil{}))) == snoc(S.SN{k}, snoc(S.SN{d}, Nil{})) : List<&2, S.Sdim>}:
  pr = pick_dim_one_right(k)
  ps = pick_dim_same(d)
  +e : List<&2, S.Sdim> = Nil{}
  +t = snoc(S.SN{d}, e)
  pr1 = sn_eq(S.pick_dim(k, 1n), k, pr)
  ps1 = sn_eq(S.pick_dim(d, d), d, ps)
  +tl = snoc(S.SN{d}, e)
  f1 = cons_tail(tl)
  c1 = Equal.cong(S.Sdim, List<&2, S.Sdim>, f1, S.SN{S.pick_dim(k, 1n)}, S.SN{k}, pr1)
  +l0 = snoc(S.SN{S.pick_dim(k, 1n)}, snoc(S.SN{S.pick_dim(d, d)}, e))
  +l1 = snoc(S.SN{S.pick_dim(k, 1n)}, snoc(S.SN{d}, e))
  +l3 = snoc(S.SN{k}, snoc(S.SN{d}, e))
  +pre = snoc(S.SN{S.pick_dim(k, 1n)}, e)
  f3 = cons_at(pre, e)
  c3 = Equal.cong(S.Sdim, List<&2, S.Sdim>, f3, S.SN{S.pick_dim(d, d)}, S.SN{d}, ps1)
  Equal.trans(List<&2, S.Sdim>, l0, l1, l3, c3, c1)



def zip_max_unfold(a: List<&2, S.Sdim>, b: List<&2, S.Sdim>) -> {S.dims_zip_max(Some{S.Shape.of(a)}, Some{S.Shape.of(b)}) == Some{S.Shape.of(S.zip_max(a, b))} : Maybe<&2, S.Shape>}:
  {==}


def zip_max_to_elem(a: List<&2, S.Sdim>, b: List<&2, S.Sdim>, e: {S.zip_max(a, b) == S.elem_pick(a, b) : List<&2, S.Sdim>}) -> {S.dims_zip_max(Some{S.Shape.of(a)}, Some{S.Shape.of(b)}) == Some{S.Shape.of(S.elem_pick(a, b))} : Maybe<&2, S.Shape>}:
  c1 = Equal.cong(List<&2, S.Sdim>, S.Shape, of_shape, S.zip_max(a, b), S.elem_pick(a, b), e)
  c2 = Equal.cong(S.Shape, Maybe<&2, S.Shape>, some_shape, S.Shape.of(S.zip_max(a, b)), S.Shape.of(S.elem_pick(a, b)), c1)
  c2


def fold_of_two(a: Maybe<&2, S.Shape>, b: Maybe<&2, S.Shape>) -> Maybe<&2, S.Shape>:
  S.dims_zip_max(a, b)

def fold_two(a: Maybe<&2, S.Shape>, b: Maybe<&2, S.Shape>) -> Maybe<&2, S.Shape>:
  S.dims_zip_max(a, b)


def fold_of(a: Maybe<&2, S.Shape>) -> (Maybe<&2, S.Shape> -> Maybe<&2, S.Shape>):
  b => S.dims_zip_max(a, b)


def fold_first(b: Maybe<&2, S.Shape>) -> (Maybe<&2, S.Shape> -> Maybe<&2, S.Shape>):
  a => S.dims_zip_max(a, b)


def sh_of(l: List<&2, S.Sdim>) -> S.Shape:
  S.Sh{l}

def some_of_sh(sh: S.Shape) -> Maybe<&2, S.Shape>:
  Some{sh}


def some_of_maybe(m: Maybe<&2, S.Shape>) -> Maybe<&2, S.Shape>:
  match m:
    case Some{sh}: Some{sh}
    case None{}: None{}



# A PROBE: WHAT IS `List.drop([n, n], 1n)`?
def probe_drop(n: Nat) -> {List.drop(&2, S.Sdim, [S.SN{n}, S.SN{n}], 1n) == [S.SN{n}] : List<&2, S.Sdim>}:
  {==}


def drop_one_two(n: Nat) -> {List.drop(&2, S.Sdim, [S.SN{n}, S.SN{n}], 1n) == [S.SN{n}] : List<&2, S.Sdim>}:
  {==}

# The identity on a dim list, so `Equal.cong` can rewrite a list in place.
def elem_pick_of(l: List<&2, S.Sdim>) -> List<&2, S.Sdim>:
  l

def reduce_of(m: Maybe<&2, S.Shape>) -> Maybe<&2, S.Shape>:
  S.Sp.shape.reduce(m, 1n)


def L.gather_composition_has_the_gather_axis_shape(t, idx, k, d, pos, idxr, mask, tr, prod, out, pa, pb, pm, ptr, pp, cmask, cprod, cout, ca, ca2, cb, cc, same1, same2):
  +dp = snoc(S.SN{k}, snoc(S.SN{1n}, Nil{}))
  +di = snoc(S.SN{1n}, snoc(S.SN{d}, Nil{}))
  +dm = snoc(S.SN{k}, snoc(S.SN{d}, Nil{}))
  ih = bcast_axes(dp, di, ca, cb, same1)
  c1 = Equal.cong(List<&2, S.Sdim>, S.Shape, of_shape, S.zip_max(dp, di), S.elem_pick(dp, di), ih)
  c2 = Equal.cong(S.Shape, Maybe<&2, S.Shape>, some_shape, S.Shape.of(S.zip_max(dp, di)), S.Shape.of(S.elem_pick(dp, di)), c1)
  ih2 = bcast_axes(dp, dm, ca2, cc, same2)
  c3 = Equal.cong(List<&2, S.Sdim>, S.Shape, of_shape, S.zip_max(dp, dm), S.elem_pick(dp, dm), ih2)
  c4 = Equal.cong(S.Shape, Maybe<&2, S.Shape>, some_shape, S.Shape.of(S.zip_max(dp, dm)), S.Shape.of(S.elem_pick(dp, dm)), c3)
  rf = reduce_two(k, d)
  cr = Equal.cong(Maybe<&2, S.Shape>, Maybe<&2, S.Shape>, reduce_of, S.Sp.shape(prod), Some{S.Shape.of([S.SN{k}, S.SN{d}])}, pp)
  ev = Equal.trans(Maybe<&2, S.Shape>, S.Sp.shape.reduce(S.Sp.shape(prod), 1n), S.Sp.shape.reduce(Some{S.Shape.of([S.SN{k}, S.SN{d}])}, 1n), Some{S.Shape.of([S.SN{d}])}, cr, rf)
  %ev : {S.Sp.shape(out) == _ : Maybe<&2, S.Shape>}
  c5 = Equal.cong(S.Sp, Maybe<&2, S.Shape>, S.Sp.shape, out, S.SpReduce{prod, Nil{}, S.SpInvalid{}, 1n}, cout)
  %c5 : {S.Sp.shape(out) == _ : Maybe<&2, S.Shape>}
  {==}

def L.scatter_add_composition_broadcasts_to_the_key_shape(pos, idxr, valr, mask, prod, k, d, pa, pb, pv, pm, pp, cmask, cprod, ca, cb, cb2, cc, same1, same2):
  +dp = snoc(S.SN{k}, snoc(S.SN{1n}, Nil{}))
  +di = snoc(S.SN{1n}, snoc(S.SN{d}, Nil{}))
  +dm = snoc(S.SN{k}, snoc(S.SN{d}, Nil{}))
  ih = bcast_axes(dp, di, ca, cb, same1)
  c1 = Equal.cong(List<&2, S.Sdim>, S.Shape, of_shape, S.zip_max(dp, di), S.elem_pick(dp, di), ih)
  c2 = Equal.cong(S.Shape, Maybe<&2, S.Shape>, some_shape, S.Shape.of(S.zip_max(dp, di)), S.Shape.of(S.elem_pick(dp, di)), c1)
  ih2 = bcast_axes(dm, di, cc, cb2, same2)
  fv = fold_of(S.Sp.shape(mask))
  c4e = Equal.cong(Maybe<&2, S.Shape>, Maybe<&2, S.Shape>, fv, S.Sp.shape(valr), Some{S.Shape.of(di)}, pv)
  fm = fold_first(Some{S.Shape.of(di)})
  c4f = Equal.cong(Maybe<&2, S.Shape>, Maybe<&2, S.Shape>, fm, S.Sp.shape(mask), Some{S.Shape.of(dm)}, pm)
  em = elem_pick_prod_mask(k, d)
  c5 = Equal.cong(List<&2, S.Sdim>, List<&2, S.Sdim>, elem_pick_of, S.elem_pick(dm, di), dm, em)
  c6b = Equal.cong(List<&2, S.Sdim>, S.Shape, of_shape, S.elem_pick(dm, di), dm, c5)
  +ans = S.Shape.of([S.SN{k}, S.SN{d}])
  c6d = Equal.cong(S.Shape, Maybe<&2, S.Shape>, some_of_sh, S.Sh{S.elem_pick(dm, di)}, ans, c6b)
  c4d2 = Equal.cong(Maybe<&2, S.Shape>, Maybe<&2, S.Shape>, some_of_maybe, Some{S.Sh{S.elem_pick(dm, di)}}, Some{ans}, c6d)
  c4d = zip_max_to_elem(dm, di, ih2)
  cp = Equal.cong(S.Sp, Maybe<&2, S.Shape>, S.Sp.shape, prod, S.SpMul{mask, valr}, cprod)
  ev = Equal.trans(Maybe<&2, S.Shape>, S.Sp.shape(prod), S.dims_zip_max(S.Sp.shape(mask), S.Sp.shape(valr)), S.dims_zip_max(S.Sp.shape(mask), Some{S.Shape.of(di)}), cp, c4e)
  ev2 = Equal.trans(Maybe<&2, S.Shape>, S.Sp.shape(prod), S.dims_zip_max(S.Sp.shape(mask), Some{S.Shape.of(di)}), S.dims_zip_max(Some{S.Shape.of(dm)}, Some{S.Shape.of(di)}), ev, c4f)
  ev4 = Equal.trans(Maybe<&2, S.Shape>, S.Sp.shape(prod), S.dims_zip_max(Some{S.Shape.of(dm)}, Some{S.Shape.of(di)}), Some{ans}, ev2, c4d2)
  %ev4 : {S.Sp.shape(prod) == _ : Maybe<&2, S.Shape>}
  {==}

def L.prefix_sum_composition_has_the_input_shape(t, n, padded, tiled, trimmed, windows, out, spadded, stiled, strimmed, swindows, sout, pt, ppadded, ptiled, ptrimmed, pwindows, pout, cpad, cwin, cout, ca):
  +dw = snoc(S.SN{n}, snoc(S.SN{n}, Nil{}))
  cp = Equal.cong(S.Sp, Maybe<&2, S.Shape>, S.Sp.shape, out, S.SpReduce{windows, Nil{}, S.SpInvalid{}, 1n}, cout)
  cr = Equal.cong(Maybe<&2, S.Shape>, Maybe<&2, S.Shape>, reduce_of, S.Sp.shape(windows), Some{S.Shape.of([S.SN{n}, S.SN{n}])}, pwindows)
  ev = Equal.trans(Maybe<&2, S.Shape>, S.Sp.shape.reduce(S.Sp.shape(windows), 1n), S.Sp.shape.reduce(Some{S.Shape.of([S.SN{n}, S.SN{n}])}, 1n), Some{S.Shape.of([S.SN{n}])}, cr, reduce_two(n, n))
  %ev : {S.Sp.shape(out) == _ : Maybe<&2, S.Shape>}
  cp



def const_shape() -> {S.Sp.shape(A.one()) == Some{S.Shape.empty()} : Maybe<&2, S.Shape>}:
  {==}

def id_maybe(m: Maybe<&2, S.Shape>) -> Maybe<&2, S.Shape>:
  m

def zip_max_first(a: Maybe<&2, S.Shape>) -> (Maybe<&2, S.Shape> -> Maybe<&2, S.Shape>):
  b => S.dims_zip_max(a, b)

def zip_max_second(b: Maybe<&2, S.Shape>) -> (Maybe<&2, S.Shape> -> Maybe<&2, S.Shape>):
  a => S.dims_zip_max(a, b)

def alu_neg_one() -> S.Sp:
  A.neg(A.one())
def L.arange_composition_has_the_expanded_shape(n, one, reshaped, expanded, summed, out, sone, sreshaped, sexpanded, ssummed, sout, pone, preshaped, pexpanded, psummed, pout, cones, creshape, cexpand, cout):
  +se = S.Shape.empty()
  +sn = S.Shape.of([S.SN{n}])
  c1 = Equal.cong(S.Sp, Maybe<&2, S.Shape>, S.Sp.shape, out, A.sub(summed, A.one()), cout)
  c2 = Equal.cong(S.Sp, Maybe<&2, S.Shape>, S.Sp.shape, alu_neg_one(), S.SpMul{A.one(), A.one()}, {==})
  c3 = Equal.cong(Maybe<&2, S.Shape>, Maybe<&2, S.Shape>, zip_max_first(S.Sp.shape(A.one())), S.Sp.shape(A.one()), Some{se}, const_shape)
  c4 = Equal.cong(Maybe<&2, S.Shape>, Maybe<&2, S.Shape>, zip_max_first(S.Sp.shape(A.one())), S.Sp.shape(alu_neg_one()), Some{se}, c3)
  c5 = Equal.cong(Maybe<&2, S.Shape>, Maybe<&2, S.Shape>, zip_max_second(S.Sp.shape(alu_neg_one())), S.Sp.shape(summed), Some{sn}, psummed)
  c6 = Equal.cong(Maybe<&2, S.Shape>, Maybe<&2, S.Shape>, id_maybe, S.dims_zip_max(S.Sp.shape(summed), S.Sp.shape(alu_neg_one())), Some{sn}, c5)
  ev = Equal.trans(Maybe<&2, S.Shape>, S.Sp.shape(out), S.dims_zip_max(S.Sp.shape(summed), S.Sp.shape(alu_neg_one())), Some{sn}, c1, c6)
  %ev : {S.Sp.shape(out) == _ : Maybe<&2, S.Shape>}
  {==}

def L.index_one_with_an_empty_shape_removes_the_base_dim(t, a, st, pt, pa):
  spa = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(a), Some{S.Shape.empty()}, pa)
  %spa : {S.Sp.shape.index(_, S.Sp.shape(t), 1n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 1n))} : Maybe<&2, S.Shape>}
  spt = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(t), Some{st}, pt)
  %spt : {S.Sp.shape.index(Some{S.Shape.empty()}, _, 1n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 1n))} : Maybe<&2, S.Shape>}
  {==}

def L.index_two_with_empty_shapes_removes_two_base_dims(t, a, b, st, pt, pa, pb):
  spa = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(a), Some{S.Shape.empty()}, pa)
  %spa : {S.Sp.shape.index(S.dims_append(_, S.Sp.shape(b)), S.Sp.shape(t), 2n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 2n))} : Maybe<&2, S.Shape>}
  spb = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(b), Some{S.Shape.empty()}, pb)
  %spb : {S.Sp.shape.index(S.dims_append(Some{S.Shape.empty()}, _), S.Sp.shape(t), 2n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 2n))} : Maybe<&2, S.Shape>}
  spt = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(t), Some{st}, pt)
  %spt : {S.Sp.shape.index(S.dims_append(Some{S.Shape.empty()}, Some{S.Shape.empty()}), _, 2n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 2n))} : Maybe<&2, S.Shape>}
  {==}

def L.index_three_with_empty_shapes_removes_three_base_dims(t, a, b, c, st, pt, pa, pb, pc):
  spa = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(a), Some{S.Shape.empty()}, pa)
  %spa : {S.Sp.shape.index(S.dims_append(S.dims_append(_, S.Sp.shape(b)), S.Sp.shape(c)), S.Sp.shape(t), 3n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 3n))} : Maybe<&2, S.Shape>}
  spb = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(b), Some{S.Shape.empty()}, pb)
  %spb : {S.Sp.shape.index(S.dims_append(S.dims_append(Some{S.Shape.empty()}, _), S.Sp.shape(c)), S.Sp.shape(t), 3n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 3n))} : Maybe<&2, S.Shape>}
  spc = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(c), Some{S.Shape.empty()}, pc)
  %spc : {S.Sp.shape.index(S.dims_append(S.dims_append(Some{S.Shape.empty()}, Some{S.Shape.empty()}), _), S.Sp.shape(t), 3n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 3n))} : Maybe<&2, S.Shape>}
  spt = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(t), Some{st}, pt)
  %spt : {S.Sp.shape.index(S.dims_append(S.dims_append(Some{S.Shape.empty()}, Some{S.Shape.empty()}), Some{S.Shape.empty()}), _, 3n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 3n))} : Maybe<&2, S.Shape>}
  {==}

def L.index_four_with_empty_shapes_removes_four_base_dims(t, a, b, c, d, st, pt, pa, pb, pc, pd):
  spa = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(a), Some{S.Shape.empty()}, pa)
  %spa : {S.Sp.shape.index(S.dims_append(S.dims_append(S.dims_append(_, S.Sp.shape(b)), S.Sp.shape(c)), S.Sp.shape(d)), S.Sp.shape(t), 4n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 4n))} : Maybe<&2, S.Shape>}
  spb = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(b), Some{S.Shape.empty()}, pb)
  %spb : {S.Sp.shape.index(S.dims_append(S.dims_append(S.dims_append(Some{S.Shape.empty()}, _), S.Sp.shape(c)), S.Sp.shape(d)), S.Sp.shape(t), 4n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 4n))} : Maybe<&2, S.Shape>}
  spc = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(c), Some{S.Shape.empty()}, pc)
  %spc : {S.Sp.shape.index(S.dims_append(S.dims_append(S.dims_append(Some{S.Shape.empty()}, Some{S.Shape.empty()}), _), S.Sp.shape(d)), S.Sp.shape(t), 4n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 4n))} : Maybe<&2, S.Shape>}
  spd = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(d), Some{S.Shape.empty()}, pd)
  %spd : {S.Sp.shape.index(S.dims_append(S.dims_append(S.dims_append(Some{S.Shape.empty()}, Some{S.Shape.empty()}), Some{S.Shape.empty()}), _), S.Sp.shape(t), 4n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 4n))} : Maybe<&2, S.Shape>}
  spt = Equal.sym(Maybe<&2, S.Shape>, S.Sp.shape(t), Some{st}, pt)
  %spt : {S.Sp.shape.index(S.dims_append(S.dims_append(S.dims_append(Some{S.Shape.empty()}, Some{S.Shape.empty()}), Some{S.Shape.empty()}), Some{S.Shape.empty()}), _, 4n) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 4n))} : Maybe<&2, S.Shape>}
  {==}

def L.gemm_broadcasts_to_the_three_axis_shape(m, k, n, ma, mb, same):
  +mm = m
  +kk = k
  +nn = n
  +d1 = S.Shape.max_dim(mm, S.SN{1n})
  +d2 = S.Shape.max_dim(kk, kk)
  +d3 = S.Shape.max_dim(S.SN{1n}, nn)
  a1 = max_dim_one_right(mm)
  a2 = max_dim_same(kk)
  a3 = max_dim_one_left(nn)
  +e : List<&2, S.Sdim> = Nil{}
  +t3 = e
  +pre3 = snoc(mm, snoc(kk, e))
  f3 = cons_at(pre3, t3)
  c3 = Equal.cong(S.Sdim, List<&2, S.Sdim>, f3, d3, nn, a3)
  +t2 = snoc(d3, e)
  f2 = cons_mid(mm, t2)
  c2 = Equal.cong(S.Sdim, List<&2, S.Sdim>, f2, d2, kk, a2)
  +t1 = snoc(d2, snoc(d3, e))
  f1 = cons_tail(t1)
  c1 = Equal.cong(S.Sdim, List<&2, S.Sdim>, f1, d1, mm, a1)
  +p1 = snoc(d1, snoc(d2, snoc(d3, e)))
  +q1 = snoc(mm, snoc(d2, snoc(d3, e)))
  +q2 = snoc(mm, snoc(kk, snoc(d3, e)))
  +p4 = snoc(mm, snoc(kk, snoc(nn, e)))
  e2 = Equal.trans(List<&2, S.Sdim>, q1, q2, p4, c2, c3)
  e3 = Equal.trans(List<&2, S.Sdim>, p1, q1, p4, c1, e2)
  c4 = Equal.cong(List<&2, S.Sdim>, S.Shape, of_shape, p1, p4, e3)
  c5 = Equal.cong(S.Shape, Maybe<&2, S.Shape>, some_shape, S.Shape.of(p1), S.Shape.of(p4), c4)
  c5

def L.store_matches_its_buffer(buf, val, gate, premise):
  premise


def L.neg_is_mul_by_minus_one(a):
  {==}

# tinyspec.tex:193  Sub = Add(A, Neg(B))
def L.sub_is_add_of_neg(a, b):
  {==}

# tinyspec.tex:194  Div = Mul(A, Recip(B))
def L.div_is_mul_by_recip(a, b):
  {==}

# tinyspec.tex:195  CmpGt = CmpLt(B, A)
def L.cmp_gt_is_cmp_lt_swapped(a, b):
  {==}

# tinyspec.tex:204  CmpGe = CmpEq(CmpLt(A, B), 0)
def L.cmp_ge_is_eq_of_cmp_lt(a, b):
  {==}

# tinyspec.tex:205  CmpLe = CmpEq(CmpLt(B, A), 0)
def L.cmp_le_is_eq_of_cmp_lt_swapped(a, b):
  {==}

# tinyspec.tex:206  CmpNe = CmpEq(CmpEq(A, B), 0)
def L.cmp_ne_is_eq_of_double_eq(a, b):
  {==}

# tinyspec.tex:173  CmpEq is PRIMITIVE elementwise equality
def L.cmp_eq_is_primitive(a, b):
  {==}

# tinyspec.tex:207  Not = CmpEq(A, 0)
def L.not_is_eq_zero(a):
  {==}

# tinyspec.tex:202  Truncmod = a - b * Truncdiv(a, b)
def L.truncmod_is_a_minus_b_times_truncdiv(a, b):
  {==}

# tinyspec.tex:205  Mulacc = Add(Mul(A, B), C)
def L.mulacc_is_add_of_mul(a, b, c):
  {==}

def L.comparison_is_bool(a, b):
  {==}

def L.comparison_ne_is_bool(a, b):
  {==}

def L.comparison_eq_is_bool(a, b):
  {==}

def L.where_takes_the_second_operand_dtype(p, a, b):
  {==}

# tinyspec.tex:274  Store: void. "Output is void" is the arm `None{}`.
def L.store_is_void(buf, val, gate):
  {==}

# tinyspec.tex "A value Call is void" -- the arm is `None{}` again.
def L.call_is_void(body, args):
  {==}

# tinyspec.tex:275  Range: index
def L.range_is_index(bound):
  {==}

# tinyspec.tex "Binary: has dtype uint8"
def L.binary_is_uint8(size):
  {==}

def L.detach_preserves_dtype(a):
  {==}

# THE PASSTHROUGH OPS, WHOSE DTYPE THE SPEC'S TABLE GIVES AS src[0]'s.
def L.load_preserves_dtype(buf, alt, gate):
  {==}

def L.copy_preserves_dtype(buf, dev):
  {==}

def L.after_preserves_dtype(buf, deps):
  {==}

def L.truncdiv_preserves_dtype(a, b):
  {==}

def L.truncmod_preserves_dtype(a, b):
  {==}

def L.after_preserves_shape(buf, deps):
  {==}

def L.end_preserves_shape(body, ranges):
  {==}

def L.sink_has_no_shape(ss):
  {==}

def L.backedge_has_no_shape(body, rng, cond):
  {==}

def L.linear_has_no_shape(uops):
  {==}

def L.group_has_no_shape(us):
  {==}

def L.detach_preserves_numel(a):
  {==}
