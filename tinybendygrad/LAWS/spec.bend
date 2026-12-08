
import Base


type Cls is Data:
  CVoid{}
  CWeakInt{}
  CBool{}
  CUint{}
  CSint{}
  CFloat{}
  CWeakFloat{}

type Dt is Data:
  Dt{pri: U32, bits: U32, cls: Cls, nm: String}

type Addr is Data:      # tinygrad/dtype.py: AddrSpace.IntEnum
  AGlobal{}
  ALocal{}
  AReg{}
  Aalu{}

type Dev is Data:       # a device name, or a tuple of them for a multi-device tensor
  D1{tag: U32}
  Dn{tags: List<&2, U32>}

type Iv is Data:
  IvConst{lo: U32, hi: U32}
  IvRange{lo: U32, hi: U32}
  IvSrc{}

def dt_smax(w: Nat) -> U32:
  match w:
    case 8n: 127
    case 16n: 32767
    case _: 2147483647

# the magnitude of the two's complement minimum, 2^(bits-1)
def dt_smag(w: Nat) -> U32:
  match w:
    case 8n: 128
    case 16n: 32768
    case _: 2147483648

def dt_umax(w: Nat) -> U32:
  match w:
    case 8n: 255
    case 16n: 65535
    case _: 4294967295

def dt_min_signed(bits: U32) -> U32:
  # Bend's U32 has no sign, so min_max carries the magnitude of the minimum.
  dt_smag(U32.to_nat(bits))

def dt_max_signed(bits: U32) -> U32:
  dt_smax(U32.to_nat(bits))

def dt_umax_of(bits: U32) -> U32:
  dt_umax(U32.to_nat(bits))

def Cls.is_int(c: Cls) -> Bool:
  match c:
    case CWeakInt{}: True{}
    case CUint{}: True{}
    case CSint{}: True{}
    case _: False{}

def Cls.is_float(c: Cls) -> Bool:
  match c:
    case CFloat{}: True{}
    case CWeakFloat{}: True{}
    case _: False{}

def Cls.is_unsigned(c: Cls) -> Bool:
  match c:
    case CUint{}: True{}
    case _: False{}

def Cls.is_bool(c: Cls) -> Bool:
  match c:
    case CBool{}: True{}
    case _: False{}

def Dt.cls(d: Dt) -> Cls:
  match d:
    case Dt{pri, bits, cls, nm}: cls

def Dt.bits(d: Dt) -> U32:
  match d:
    case Dt{pri, bits, cls, nm}: bits

def Dt.pri(d: Dt) -> U32:
  match d:
    case Dt{pri, bits, cls, nm}: pri

def Dt.is_int(d: Dt) -> Bool:
  Cls.is_int(Dt.cls(d))

def Dt.is_float(d: Dt) -> Bool:
  Cls.is_float(Dt.cls(d))

def Dt.is_unsigned(d: Dt) -> Bool:
  Cls.is_unsigned(Dt.cls(d))

def Dt.is_bool(d: Dt) -> Bool:
  Cls.is_bool(Dt.cls(d))

def Dt.itemsize(d: Dt) -> U32:
  # tinygrad: (bitsize + 7) // 8
  match d:
    case Dt{pri, bits, cls, nm}:
      U32.div(U32.add(bits, 7), 8)

def Cls.sgn(c: Cls) -> Maybe<&1, Bool>:
  match c:
    case CSint{}: Some{True{}}
    case CUint{}: Some{False{}}
    case _: None{}

def Dt.range.smag(top: Bool, bits: U32) -> U32:
  match top:
    case True{}: dt_max_signed(bits)
    case False{}: dt_min_signed(bits)

def Dt.range.lim(sgn: Bool, top: Bool, bits: U32) -> Maybe<&2, U32>:
  match sgn:
    case True{}: Some{Dt.range.smag(top, bits)}
    case False{}: Some{dt_umax_of(bits)}

def Dt.range.wide(sgn: Bool, top: Bool, wide: Bool, bits: U32) -> Maybe<&2, U32>:
  match wide:
    case True{}: None{}
    case False{}: Dt.range.lim(sgn, top, bits)

def Dt.range(sgn: Maybe<&1, Bool>, top: Bool, wide: Bool, bits: U32) -> Maybe<&2, U32>:
  match sgn:
    case None{}: None{}
    case Some{t}: Dt.range.wide(t, top, wide, bits)

def Dt.min(d: Dt) -> Maybe<&2, U32>:
  match d:
    case Dt{pri, +bits, cls, nm}:
      Dt.range(Cls.sgn(cls), False{}, U32.is_gt(bits, 32), bits)

def Dt.max(d: Dt) -> Maybe<&2, U32>:
  match d:
    case Dt{pri, +bits, cls, nm}:
      Dt.range(Cls.sgn(cls), True{}, U32.is_gt(bits, 32), bits)


type Sdim is Data:
  SN{v: Nat}
  SS{x: Sp}

type Shape is Data:
  Sh{dims: List<&2, Sdim>}

def Shape.of(+xs: List<&2, Sdim>) -> Shape:
  Sh{xs}

def Shape.empty() -> Shape:
  Sh{Nil{}}

def Shape.to_dims(s: Shape) -> List<&2, Sdim>:
  match s:
    case Sh{ds}: ds

def Shape.append(s: Shape, +d: Sdim) -> Shape:
  match s:
    case Sh{ds}: Sh{List.append(&2, Sdim, ds, d <> Nil{})}

def Shape.append_dims(a: Shape, b: Shape) -> Shape:
  match a:
    case Sh{ds}:
      match b:
        case Sh{es}: Sh{List.append(&2, Sdim, ds, es)}

def Shape.prepend(d: Sdim, s: Shape) -> Shape:
  match s:
    case Sh{ds}: Sh{d <> ds}

def drop_n(ds: List<&2, Sdim>, n: Nat) -> List<&2, Sdim>:
  List.drop(&2, Sdim, ds, n)

def Shape.drop(s: Shape, n: Nat) -> Shape:
  match s:
    case Sh{ds}: Shape.of(drop_n(ds, n))

def pick_dim(a: Nat, b: Nat) -> Nat:
  match a:
    case 1n: b
    case _:
      match b:
        case 1n: a
        case _: a

def AllSN(ds: List<&2, Sdim>) -> Type:
  match ds:
    case Nil{}: Unit
    case SN{_} <> r: AllSN(r)
    case SS{_} <> _: Empty

def SameLen(a: List<&2, Sdim>, b: List<&2, Sdim>) -> Type:
  match a:
    case Nil{}:
      match b:
        case Nil{}: Unit
        case _ <> _: Empty
    case _ <> ra:
      match b:
        case Nil{}: Empty
        case _ <> rb: SameLen(ra, rb)

def elem_pick(a: List<&2, Sdim>, b: List<&2, Sdim>) -> List<&2, Sdim>:
  match a:
    case Nil{}: Nil{}
    case SN{va} <> ra:
      match b:
        case Nil{}: Nil{}
        case SN{vb} <> rb: SN{pick_dim(va, vb)} <> elem_pick(ra, rb)
        case SS{_} <> _: Nil{}
    case SS{_} <> _: Nil{}

def Shape.max_dim(a: Sdim, b: Sdim) -> Sdim:
  match a:
    case SN{va}:
      match b:
        case SN{vb}: SN{pick_dim(va, vb)}
        case SS{p}: SS{p}
    case SS{p}:
      match b:
        case SN{vb}: SS{p}
        case SS{q}: SS{p}

def zip_max(a: List<&2, Sdim>, b: List<&2, Sdim>) -> List<&2, Sdim>:
  match a:
    case Nil{}: b
    case x <> xs:
      match b:
        case Nil{}: a
        case y <> ys: Shape.max_dim(x, y) <> zip_max(xs, ys)

def dim_of(d: Sdim) -> Nat:
  match d:
    case SN{v}: v
    case SS{x}: 0n      # a symbolic dim counts as 0 until it is folded

def prod(ds: List<&2, Sdim>) -> Nat:
  match ds:
    case Nil{}: 1n
    case d <> r: Nat.mul(dim_of(d), prod(r))

# loses -- one per index, which is `UOp._shape` at tinygrad/uop/ops.py:353:
def Sp.shape.index(pre: Maybe<&2, Shape>, bt: Maybe<&2, Shape>, k: Nat) -> Maybe<&2, Shape>:
  match pre:
    case Some{+p}:
      match bt:
        case Some{b}: Some{Shape.of(List.append(&2, Sdim, Shape.to_dims(p), drop_n(Shape.to_dims(b), k)))}
        case None{}: None{}
    case None{}: None{}

def dims_prod(s: Maybe<&2, Shape>) -> Nat:
  match s:
    case Some{sh}: prod(Shape.to_dims(sh))
    case None{}: 0n

def dims_zip_max(a: Maybe<&2, Shape>, b: Maybe<&2, Shape>) -> Maybe<&2, Shape>:
  match a:
    case Some{sa}:
      match b:
        case Some{sb}: Some{Shape.of(zip_max(Shape.to_dims(sa), Shape.to_dims(sb)))}
        case None{}: None{}
    case None{}: None{}

def dims_append(a: Maybe<&2, Shape>, b: Maybe<&2, Shape>) -> Maybe<&2, Shape>:
  match a:
    case Some{sa}:
      match b:
        case Some{sb}: Some{Shape.append_dims(sa, sb)}
        case None{}: None{}
    case None{}: None{}


def on_shape(m: Maybe<&2, Shape>, k: Shape -> Maybe<&2, Shape>) -> Maybe<&2, Shape>:
  match m:
    case None{}: None{}
    case Some{s}: k(s)


type Sp is Data:
  # -- source ops (leaves) -------------------------------------------------
  SpBuffer{size: Nat, dt: Dt, dev: Dev, addr: Addr}
  SpAlloc{size: Nat, dt: Dt, dev: Dev, addr: Addr}
  SpParam{size: Nat, dt: Dt, dev: Dev}
  SpConst{v: Sp, dt: Dt}
  SpBinary{size: Nat}

  # -- call ops ------------------------------------------------------------
  SpCall{body: Sp, args: List<&2, Sp>}

  # -- movement ops --------------------------------------------------------
  SpPermute{t: Sp, order: List<&2, Nat>}
  SpFlip{t: Sp, flags: List<&2, Bool>}
  SpReshape{t: Sp, src: Sp, dst: List<&2, Sdim>}
  SpExpand{t: Sp, pre: List<&2, Sdim>, total: List<&2, Sdim>}
  SpPad{t: Sp, off: List<&2, Sdim>, size: List<&2, Sdim>}
  SpShrink{t: Sp, off: List<&2, Sdim>, size: List<&2, Sdim>}
  SpStack{ts: List<&2, Sp>}
  SpBitcast{t: Sp, dt: Dt}
  SpUnshard{t: Sp, ranges: List<&2, Sp>, axes: List<&2, Nat>}

  #     two and 1 with three (`renderer/nir.py:141`).
  SpIdx0{t: Sp}
  SpIdx1{t: Sp, a: Sp}
  SpIdx2{t: Sp, a: Sp, b: Sp}
  SpIdx3{t: Sp, a: Sp, b: Sp, c: Sp}
  SpIdx4{t: Sp, a: Sp, b: Sp, c: Sp, d: Sp}

  # -- reduce ops ----------------------------------------------------------
  SpReduce{t: Sp, ranges: List<&2, Sp>, op: Sp, n: Nat}

  # -- load ops ------------------------------------------------------------
  SpLoad{buf: Sp, alt: Maybe<&2, Sp>, gate: Maybe<&2, Sp>}
  SpCopy{buf: Sp, dev: Dev}

  # -- store ops -----------------------------------------------------------
  SpStore{buf: Sp, val: Sp, gate: Maybe<&2, Sp>}

  # -- ordering ops --------------------------------------------------------
  SpRange{bound: Sp}
  SpEnd{body: Sp, ranges: List<&2, Sp>}
  SpBackedge{body: Sp, rng: Sp, cond: Sp}
  SpAfter{buf: Sp, deps: List<&2, Sp>}
  SpGroup{us: List<&2, Sp>}
  SpSink{ss: List<&2, Sp>}
  SpLinear{uops: List<&2, Sp>}

  # -- elementwise ops -----------------------------------------------------
  SpRecip{a: Sp}
  SpTrunc{a: Sp}
  SpCast{a: Sp, dt: Dt}
  SpAdd{a: Sp, b: Sp}
  SpMul{a: Sp, b: Sp}
  SpMax{a: Sp, b: Sp}
  SpMod{a: Sp, b: Sp}
  SpIdiv{a: Sp, b: Sp}
  SpTruncdiv{a: Sp, b: Sp}
  SpTruncmod{a: Sp, b: Sp}
  SpCmpLt{a: Sp, b: Sp}
  SpCmpEq{a: Sp, b: Sp}
  SpCmpNe{a: Sp, b: Sp}
  SpXor{a: Sp, b: Sp}
  SpOr{a: Sp, b: Sp}
  SpAnd{a: Sp, b: Sp}
  SpShr{a: Sp, b: Sp}
  SpShl{a: Sp, b: Sp}
  SpWhere{p: Sp, a: Sp, b: Sp}

  # -- marker ops: "identity on data" --------------------------------------
  SpContiguousBackward{a: Sp}
  SpDetach{a: Sp}

  SpInvalid{}

def Sp.shape.stack(head: Maybe<&2, Shape>, k: Nat) -> Maybe<&2, Shape>:
  on_shape(head, sh => Some{Shape.prepend(SN{k}, sh)})

# tinyspec Reduce: "Reduce the first n axes of T", so the shape drops n.
def Sp.shape.reduce(m: Maybe<&2, Shape>, k: Nat) -> Maybe<&2, Shape>:
  on_shape(m, sh => Some{Shape.drop(sh, k)})


def Sp.shape(s: Sp) -> Maybe<&2, Shape>:
  match s:
    # -- source ops
    case SpBuffer{size, dt, dev, addr}: Some{Shape.of([SN{size}])}
    case SpAlloc{size, dt, dev, addr}: Some{Shape.of([SN{size}])}
    case SpParam{size, dt, dev}: Some{Shape.of([SN{size}])}
    case SpConst{v, dt}: Some{Shape.empty()}    # "A scalar constant with shape ()"
    case SpBinary{size}: Some{Shape.of([SN{size}])}

    # -- movement ops: all but these pass src[0].shape through
    case SpPermute{t, order}: Sp.shape(t)
    case SpFlip{t, flags}: Sp.shape(t)
    case SpReshape{t, src, dst}: Some{Shape.of(dst)}
    case SpExpand{t, pre, total}: Some{Shape.of(total)}
    case SpPad{t, off, size}: Some{Shape.of(size)}
    case SpShrink{t, off, size}: Some{Shape.of(size)}
    case SpIdx0{t}:
      # tinygrad builds these (77 per train step, from schedule/prepare.py:68),
      Sp.shape(t)
    case SpIdx1{t, a}:
      p = Sp.shape(a)
      bt = Sp.shape(t)
      Sp.shape.index(p, bt, 1n)
    case SpIdx2{t, a, b}:
      p1 = Sp.shape(a)
      p2 = Sp.shape(b)
      bt = Sp.shape(t)
      Sp.shape.index(dims_append(p1, p2), bt, 2n)
    case SpIdx3{t, a, b, c}:
      p1 = Sp.shape(a)
      p2 = Sp.shape(b)
      p3 = Sp.shape(c)
      bt = Sp.shape(t)
      pre = dims_append(dims_append(p1, p2), p3)
      Sp.shape.index(pre, bt, 3n)
    case SpIdx4{t, a, b, c, d}:
      p1 = Sp.shape(a)
      p2 = Sp.shape(b)
      p3 = Sp.shape(c)
      p4 = Sp.shape(d)
      bt = Sp.shape(t)
      pre = dims_append(dims_append(dims_append(p1, p2), p3), p4)
      Sp.shape.index(pre, bt, 4n)
    case SpStack{ts}:
      match ts:
        case Nil{}: None{}
        case t <> rest:
          m = Sp.shape(t)
          n = List.length(&2, Sp, rest)
          Sp.shape.stack(m, Nat.add(n, 1n))
    case SpBitcast{t, dt}: Sp.shape(t)
    case SpUnshard{t, ranges, axes}: Sp.shape(t)

    # -- reduce op: remove the first k axes
    case SpReduce{t, ranges, op, k}:
      m = Sp.shape(t)
      Sp.shape.reduce(m, k)

    # -- load ops
    case SpLoad{buf, alt, gate}: Sp.shape(buf)
    case SpCopy{buf, dev}: Sp.shape(buf)

    # -- store op: "Output is void"
    case SpStore{buf, val, gate}: None{}

    # -- ordering ops
    case SpRange{bound}: Some{Shape.empty()}
    # `End` is a PASSTHROUGH, not a late op: ops.py:371's passthrough arm reads
    case SpEnd{body, ranges}: Sp.shape(body)
    case SpBackedge{body, rng, cond}: None{}
    case SpAfter{buf, deps}: Sp.shape(buf)
    case SpGroup{us}: None{}
    case SpSink{ss}: None{}
    case SpLinear{uops}: None{}

    case SpRecip{a}: Sp.shape(a)
    case SpTrunc{a}: Sp.shape(a)
    case SpCast{a, dt}: Sp.shape(a)
    case SpAdd{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpMul{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpMax{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpMod{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpIdiv{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpTruncdiv{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpTruncmod{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpCmpLt{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpCmpEq{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpCmpNe{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpXor{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpOr{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpAnd{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpShr{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    case SpShl{a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)
    # Where: the dtype column says src[1].dtype, so the shape follows `b`
    case SpWhere{q, a, b}:
      sa = Sp.shape(a)
      sb = Sp.shape(b)
      dims_zip_max(sa, sb)

    # -- marker ops: "identity on data"
    case SpContiguousBackward{a}: Sp.shape(a)
    case SpDetach{a}: Sp.shape(a)

    # -- Call: "A value Call is void"
    case SpCall{body, args}: None{}

    case SpInvalid{}: Some{Shape.empty()}


def void() -> Dt: Dt{0, 0, CVoid{}, "void"}
def weakint() -> Dt: Dt{0, 800, CWeakInt{}, "weakint"}

def index() -> Dt: weakint()
def boolean() -> Dt: Dt{0, 1, CBool{}, "bool"}
def int8() -> Dt: Dt{1, 8, CSint{}, "i8"}
def uint8() -> Dt: Dt{2, 8, CUint{}, "u8"}
def int16() -> Dt: Dt{3, 16, CSint{}, "i16"}
def uint16() -> Dt: Dt{4, 16, CUint{}, "u16"}
def int32() -> Dt: Dt{5, 32, CSint{}, "i32"}
def uint32() -> Dt: Dt{6, 32, CUint{}, "u32"}
def int64() -> Dt: Dt{7, 64, CSint{}, "i64"}
def uint64() -> Dt: Dt{8, 64, CUint{}, "u64"}
def weakfloat() -> Dt: Dt{9, 800, CWeakFloat{}, "weakfloat"}
def fp8e4m3() -> Dt: Dt{10, 8, CFloat{}, "fp8e4m3"}
def fp8e4m3fnuz() -> Dt: Dt{10, 8, CFloat{}, "fp8e4m3fnuz"}
def fp8e5m2() -> Dt: Dt{11, 8, CFloat{}, "fp8e5m2"}
def fp8e5m2fnuz() -> Dt: Dt{11, 8, CFloat{}, "fp8e5m2fnuz"}
def half() -> Dt: Dt{12, 16, CFloat{}, "f16"}
def bfloat16() -> Dt: Dt{13, 16, CFloat{}, "bf16"}
def single() -> Dt: Dt{14, 32, CFloat{}, "f32"}
def double() -> Dt: Dt{15, 64, CFloat{}, "f64"}


def Sp.dtype(s: Sp) -> Maybe<&2, Dt>:
  match s:
    case SpBuffer{size, dt, dev, addr}: Some{dt}          # "from arg"
    case SpAlloc{size, dt, dev, addr}: Some{dt}
    case SpParam{size, dt, dev}: Some{dt}
    case SpConst{v, dt}: Some{dt}
    case SpBinary{size}: Some{uint8()}                    # "has dtype uint8"

    # -- movement ops: src[0].dtype
    case SpPermute{t, order}: Sp.dtype(t)
    case SpFlip{t, flags}: Sp.dtype(t)
    case SpReshape{t, src, dst}: Sp.dtype(t)
    case SpExpand{t, pre, total}: Sp.dtype(t)
    case SpPad{t, off, size}: Sp.dtype(t)
    case SpShrink{t, off, size}: Sp.dtype(t)
    case SpIdx0{t}: Sp.dtype(t)
    case SpIdx1{t, a}: Sp.dtype(t)
    case SpIdx2{t, a, b}: Sp.dtype(t)
    case SpIdx3{t, a, b, c}: Sp.dtype(t)
    case SpIdx4{t, a, b, c, d}: Sp.dtype(t)
    # "All shapes must match", so Stack's dtype is the head's; one descent.
    case SpStack{ts}:
      match ts:
        case Nil{}: None{}
        case t <> _: Sp.dtype(t)
    case SpBitcast{t, dt}: Some{dt}                       # "from arg"
    case SpUnshard{t, ranges, axes}: Sp.dtype(t)

    case SpReduce{t, ranges, op, k}: Sp.dtype(t)
    case SpLoad{buf, alt, gate}: Sp.dtype(buf)
    case SpCopy{buf, dev}: Sp.dtype(buf)
    case SpStore{buf, val, gate}: None{}                  # void

    case SpRange{bound}: Some{index()}                    # "index"
    # `End` is a PASSTHROUGH, not void: ops.py:143's "pass through first" arm
    case SpEnd{body, ranges}: Sp.dtype(body)
    case SpBackedge{body, rng, cond}: None{}
    case SpAfter{buf, deps}: Sp.dtype(buf)
    case SpGroup{us}: None{}
    case SpSink{ss}: None{}
    case SpLinear{uops}: None{}

    case SpRecip{a}: Sp.dtype(a)
    case SpTrunc{a}: Sp.dtype(a)
    case SpCast{a, dt}: Some{dt}                           # "from arg"
    case SpAdd{a, b}: Sp.dtype(a)
    case SpMul{a, b}: Sp.dtype(a)
    case SpMax{a, b}: Sp.dtype(a)
    case SpMod{a, b}: Sp.dtype(a)
    case SpIdiv{a, b}: Sp.dtype(a)
    case SpTruncdiv{a, b}: Sp.dtype(a)
    case SpTruncmod{a, b}: Sp.dtype(a)
    case SpCmpLt{a, b}: Some{boolean()}                   # bool
    case SpCmpEq{a, b}: Some{boolean()}                   # bool
    case SpCmpNe{a, b}: Some{boolean()}
    case SpXor{a, b}: Sp.dtype(a)
    case SpOr{a, b}: Sp.dtype(a)
    case SpAnd{a, b}: Sp.dtype(a)
    case SpShr{a, b}: Sp.dtype(a)
    case SpShl{a, b}: Sp.dtype(a)
    case SpWhere{q, a, b}: Sp.dtype(b)                     # src[1].dtype

    case SpContiguousBackward{a}: Sp.dtype(a)
    case SpDetach{a}: Sp.dtype(a)
    case SpCall{body, args}: None{}                        # void
    case SpInvalid{}: Some{boolean()}

def Sp.device(s: Sp) -> Maybe<&2, Dev>:
  match s:
    # -- source ops: "from arg"
    case SpBuffer{size, dt, dev, addr}: Some{dev}
    case SpAlloc{size, dt, dev, addr}: Some{dev}
    case SpParam{size, dt, dev}: Some{dev}
    case SpConst{v, dt}: None{}                           # null
    case SpBinary{size}: None{}                           # null

    # -- movement ops: src[0].device
    case SpPermute{t, order}: Sp.device(t)
    case SpFlip{t, flags}: Sp.device(t)
    case SpReshape{t, src, dst}: Sp.device(t)
    case SpExpand{t, pre, total}: Sp.device(t)
    case SpPad{t, off, size}: Sp.device(t)
    case SpShrink{t, off, size}: Sp.device(t)
    case SpIdx0{t}: Sp.device(t)
    case SpIdx1{t, a}: Sp.device(t)
    case SpIdx2{t, a, b}: Sp.device(t)
    case SpIdx3{t, a, b, c}: Sp.device(t)
    case SpIdx4{t, a, b, c, d}: Sp.device(t)
    case SpStack{ts}:
      match ts:
        case Nil{}: None{}
        case t <> _rest: Sp.device(t)
    case SpBitcast{t, dt}: Sp.device(t)
    case SpUnshard{t, ranges, axes}: Sp.device(t)

    # -- reduce op: src[0].device
    case SpReduce{t, ranges, op, k}: Sp.device(t)

    case SpLoad{buf, alt, gate}: Sp.device(buf)
    case SpCopy{buf, dev}: Some{dev}                       # "from arg"

    # -- store op: src[0].device
    case SpStore{buf, val, gate}: Sp.device(buf)

    # -- ordering ops: Range is null, the rest read their body or buffer
    case SpRange{bound}: None{}                           # null
    case SpEnd{body, ranges}: Sp.device(body)
    case SpBackedge{body, rng, cond}: Sp.device(body)
    case SpAfter{buf, deps}: Sp.device(buf)
    case SpGroup{us}: None{}
    case SpSink{ss}: None{}
    case SpLinear{uops}: None{}

    # -- elementwise ops: src[0].device
    case SpRecip{a}: Sp.device(a)
    case SpTrunc{a}: Sp.device(a)
    case SpCast{a, dt}: Sp.device(a)
    case SpAdd{a, b}: Sp.device(a)
    case SpMul{a, b}: Sp.device(a)
    case SpMax{a, b}: Sp.device(a)
    case SpMod{a, b}: Sp.device(a)
    case SpIdiv{a, b}: Sp.device(a)
    case SpTruncdiv{a, b}: Sp.device(a)
    case SpTruncmod{a, b}: Sp.device(a)
    case SpCmpLt{a, b}: Sp.device(a)
    case SpCmpEq{a, b}: Sp.device(a)
    case SpCmpNe{a, b}: Sp.device(a)
    case SpXor{a, b}: Sp.device(a)
    case SpOr{a, b}: Sp.device(a)
    case SpAnd{a, b}: Sp.device(a)
    case SpShr{a, b}: Sp.device(a)
    case SpShl{a, b}: Sp.device(a)
    case SpWhere{q, a, b}: Sp.device(a)

    # -- marker ops: "identity on data"
    case SpContiguousBackward{a}: Sp.device(a)
    case SpDetach{a}: Sp.device(a)
    case SpCall{body, args}: Sp.device(body)
    case SpInvalid{}: None{}

def Sp.min_max.bounds(lo: Maybe<&2, U32>, hi: Maybe<&2, U32>) -> Maybe<&2, Iv>:
  match lo:
    case Some{a}:
      match hi:
        case Some{b}: Some{IvRange{a, b}}
        case None{}: None{}
    case None{}: None{}

def Sp.min_max.range(+dt: Dt) -> Maybe<&2, Iv>:
  # A `match` may not scrutinise a CALL, so the two bounds are passed in.
  Sp.min_max.bounds(Dt.min(dt), Dt.max(dt))

# And a DTYPE that MAY NOT BE THERE, and then there is no interval.
def Sp.min_max.of_dtype(dt: Maybe<&2, Dt>) -> Maybe<&2, Iv>:
  match dt:
    case Some{d}: Sp.min_max.range(d)
    case None{}: None{}

def Sp.min_max.of_or(i: Maybe<&2, Iv>, fallback: Maybe<&2, Iv>) -> Maybe<&2, Iv>:
  match i:
    case Some{x}: Some{x}
    case None{}: fallback

def Sp.min_max(s: Sp) -> Maybe<&2, Iv>:
  match s:
    # -- source ops
    case SpBuffer{size, dt, dev, addr}: Sp.min_max.range(dt)
    case SpAlloc{size, dt, dev, addr}: Sp.min_max.range(dt)
    case SpParam{size, dt, dev}: Sp.min_max.range(dt)
    case SpConst{v, dt}: None{}                           # "[v, v]" needs the VALUE
    case SpBinary{size}: Sp.min_max.range(uint8())

    # -- movement ops: "src[0]"
    case SpPermute{t, order}: Sp.min_max(t)
    case SpFlip{t, flags}: Sp.min_max(t)
    case SpReshape{t, src, dst}: Sp.min_max(t)
    case SpExpand{t, pre, total}: Sp.min_max(t)
    case SpPad{t, off, size}: Sp.min_max(t)
    case SpShrink{t, off, size}: Sp.min_max(t)
    case SpIdx0{t}: Sp.min_max(t)
    case SpIdx1{t, a}: Sp.min_max(t)
    case SpIdx2{t, a, b}: Sp.min_max(t)
    case SpIdx3{t, a, b, c}: Sp.min_max(t)
    case SpIdx4{t, a, b, c, d}: Sp.min_max(t)
    case SpStack{ts}:
      match ts:
        case Nil{}: None{}
        case t <> _rest: Sp.min_max(t)
    case SpBitcast{t, dt}: Sp.min_max.range(dt)
    case SpUnshard{t, ranges, axes}: Sp.min_max(t)

    # -- reduce op: "dtype range"
    case SpReduce{t, ranges, op, k}: Sp.min_max.of_dtype(Sp.dtype(t))

    # -- load ops: the buffer's
    case SpLoad{buf, alt, gate}: Sp.min_max(buf)
    case SpCopy{buf, dev}: Sp.min_max(buf)

    # -- store op: "---"
    case SpStore{buf, val, gate}: None{}

    # -- ordering ops
    case SpRange{bound}: None{}                           # "[0, n-1]" needs the VALUE
    case SpEnd{body, ranges}: None{}
    case SpBackedge{body, rng, cond}: None{}
    case SpAfter{buf, deps}: Sp.min_max(buf)
    case SpGroup{us}: None{}
    case SpSink{ss}: None{}
    case SpLinear{uops}: None{}

    # -- elementwise ops: the ARITHMETIC cells
    case SpRecip{a}: None{}
    case SpTrunc{a}: Sp.min_max(a)
    case SpCast{a, dt}: Sp.min_max.range(dt)              # "clamped to dtype"
    case SpAdd{a, b}: None{}                              # "[a+b, A+B]" needs the VALUES
    case SpMul{a, b}: None{}
    case SpMax{a, b}: None{}
    case SpMod{a, b}: None{}
    case SpIdiv{a, b}: None{}
    case SpTruncdiv{a, b}: None{}
    case SpTruncmod{a, b}: None{}
    case SpCmpLt{a, b}: None{}
    case SpCmpEq{a, b}: None{}
    case SpCmpNe{a, b}: None{}
    case SpXor{a, b}: None{}
    case SpOr{a, b}: None{}
    case SpAnd{a, b}: None{}
    case SpShr{a, b}: None{}
    case SpShl{a, b}: None{}
    case SpWhere{q, a, b}: None{}

    # -- marker ops: "identity on data"
    case SpContiguousBackward{a}: Sp.min_max(a)
    case SpDetach{a}: Sp.min_max(a)
    case SpCall{body, args}: None{}
    case SpInvalid{}: None{}


