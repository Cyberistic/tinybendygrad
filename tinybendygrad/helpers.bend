# `truncate` is not one of helpers.py's: it is dtype.py:289, it needs `dtypes`, and it lives in

import Base

# DEFAULT_FLOAT, DEFAULT_INT -- plus SUM_DTYPE, which is a bare getenv (dtype.py:223) and not a

type Flags is Data:
  Flags{no_color: Bool, default_float: String, default_int: String, sum_dtype: String}

def Flags.defaults() -> Flags:
  Flags{False{}, "float32", "int32", "float32"}

# `NO_COLOR` is `ContextVar("NO_COLOR", 0)` (helpers.py:239), so `type(default)` is `int`
def nc_sign(+s: String) -> Bool:
  Bool.or(String.starts_with(s, "+"), String.starts_with(s, "-"))

def nc_body(sgn: Bool, s: String) -> List<&2, Char>:
  match sgn:
    case True{}: String.to_list(String.drop(s, 1n))
    case False{}: String.to_list(s)

def nc_digits(+s: String) -> List<&2, Char>:
  nc_body(nc_sign(s), String.trim(s))

def nc_in(+h: Char) -> Bool:
  Bool.or(Char.is_digit(h), U32.is_eq(Char.to_u32(h), 95))

type Nc is Data:
  Nc{ok: Bool, nz: Bool}

def nc_ok(+n: Nc) -> Bool:
  match n:
    case Nc{ok, nz}: ok

def nc_nz(+n: Nc) -> Bool:
  match n:
    case Nc{ok, nz}: nz

def nc_step(ok: Bool, isdig: Bool, inclass: Bool, nz: Bool, +h: Char) -> Nc:
  match isdig:
    case True{}: Nc{ok, Bool.or(nz, U32.is_ne(Char.to_u32(h), 48))}
    case False{}:
      match inclass:
        case True{}: Nc{ok, nz}
        case False{}: Nc{False{}, nz}

def nc_walk(cs: List<&2, Char>, +n: Nc) -> Nc:
  match cs:
    case Nil{}: n
    case +h <> t: nc_walk(t, nc_step(nc_ok(n), Char.is_digit(h), nc_in(h), nc_nz(n), h))

def no_color_of.go(+n: Nc) -> Bool:
  Bool.and(nc_ok(n), nc_nz(n))

def no_color_of(v: String) -> Bool:
  no_color_of.go(nc_walk(nc_digits(v), Nc{True{}, False{}}))

def getenv_str.go(v: Result<&1, &1, U32 & String, String>, d: String) -> String:
  match v:
    case Done{value}: value
    case Fail{error}: d

def getenv_str(k: String, d: String) -> IO(String):
  do IO<String>:
    v : Result<&1, &1, U32 & String, String> <- IO.get_env(k)
    return getenv_str.go(v, d)

# reader and both arms call it. helpers.py:163 is the whole of `getenv`:
type Gi is Data:
  Gi{st: U32, v: U32}

def gi_tab() -> List<&2, U32>:
  [1, 3, 3, 1, 2, 3, 1, 3, 3, 3, 3, 3]

def gi_index(st: U32, kind: Nat) -> U32:
  U32.add(U32.mul(st, 3), U32.from_nat(kind))

def gi_nxt(st: U32, kind: Nat) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, gi_tab(), U32.to_nat(gi_index(st, kind))), 3)

def gi_acc(v: U32, kind: Nat, d: U32) -> U32:
  match kind:
    case 0n: U32.add(U32.mul(v, 10), d)
    case _: v

def gi_kind.of(dig: Bool, und: Bool) -> Nat:
  match dig:
    case True{}: 0n
    case False{}:
      match und:
        case True{}: 1n
        case _: 2n

def gi_kind(+h: Char) -> Nat:
  gi_kind.of(Char.is_digit(h), U32.is_eq(Char.to_u32(h), 95))

def gi_step(st: U32, v: U32, +h: Char) -> Gi:
  Gi{gi_nxt(st, gi_kind(h)), gi_acc(v, gi_kind(h), U32.sub(Char.to_u32(h), 48))}

def Gi.st(g: Gi) -> U32:
  match g:
    case Gi{st, v}: st

def Gi.v(g: Gi) -> U32:
  match g:
    case Gi{st, v}: v

def gi_go(cs: List<&2, Char>, +g: Gi) -> Gi:
  match cs:
    case Nil{}: g
    case +h <> t: gi_go(t, gi_step(Gi.st(g), Gi.v(g), h))

def gi_signed(+t: String) -> Bool:
  Bool.or(String.starts_with(t, "+"), String.starts_with(t, "-"))

def gi_body(sgn: Bool, +t: String) -> List<&2, Char>:
  match sgn:
    case True{}: String.to_list(String.drop(t, 1n))
    case _: String.to_list(t)

def gi_neg(+t: String) -> Bool:
  String.starts_with(t, "-")

def gi_take(st: U32, v: U32, d: U32) -> U32:
  match st:
    case 1: v
    case _: d

def Gi.take(g: Gi, d: U32) -> U32:
  match g:
    case Gi{st, v}: gi_take(st, v, d)

def gi_of_text.walk(+t: String, sgn: Bool, d: U32) -> U32:
  Gi.take(gi_go(gi_body(sgn, t), Gi{0, 0}), d)

def gi_of_text.go(neg: Bool, sgn: Bool, +t: String, d: U32) -> U32:
  match neg:
    case True{}: d
    case _: gi_of_text.walk(t, sgn, d)

def gi_of_text(+s: String, d: U32) -> U32:
  gi_of_text.go(gi_neg(s), gi_signed(s), String.trim(s), d)

def getenv_int.go(v: Result<&1, &1, U32 & String, String>, d: U32) -> U32:
  match v:
    case Done{value}: gi_of_text(value, d)
    case Fail{error}: d

def getenv_int(k: String, d: U32) -> IO(U32):
  do IO<U32>:
    v : Result<&1, &1, U32 & String, String> <- IO.get_env(k)
    return getenv_int.go(v, d)

# `DEBUG`, at helpers.py:237's own value and helpers.py:163's own coercion. THE
def debug() -> IO(U32):
  getenv_int("DEBUG", 0)

# `self.value >= x` (helpers.py:193) and `self.value` is the int `getenv` built, so
def debug_ge(dbg: U32, n: U32) -> Bool:
  U32.is_ge(dbg, n)

def debug_print.of(empty: Bool, s: String) -> IO(Unit):
  match empty:
    case True{}: IO.pure(Unit, Unit{})
    case _: IO.print(s)

def debug_print(+s: String) -> IO(Unit):
  debug_print.of(String.is_empty(s), s)

def Flags.of(nc: String, df: String, di: String, sd: String) -> Flags:
  Flags{no_color_of(nc), df, di, sd}

def Flags.from_env() -> IO(Flags):
  do IO<Flags>:
    nc : String <- getenv_str("NO_COLOR", "")
    df : String <- getenv_str("DEFAULT_FLOAT", "float32")
    di : String <- getenv_str("DEFAULT_INT", "int32")
    sd : String <- getenv_str("SUM_DTYPE", "float32")
    return Flags.of(nc, df, di, sd)

# Context -- `class Context(contextlib.ContextDecorator)`, helpers.py:170

type CV is Data:
  CV{k: String, nc: Bool, v: String}

type Ctx is Data:
  Ctx{old_context: List<&2, CV>, entered: Flags}

# the kwargs entry, `Context(DEFAULT_FLOAT="bfloat16")`
def Context.arg(k: String, +v: String) -> CV:
  CV{k, Bool.not(String.is_empty(v)), v}

def Context.cv_key(cv: CV) -> String:
  match cv:
    case CV{k, nc, v}: k

# `{k: ContextVar._cache[k].value for k in self.kwargs}` (:175)
def Flags.snap1.go(k: String, nc: Bool, df: String, di: String, sd: String) -> CV:
  match k:
    case "NO_COLOR": CV{"NO_COLOR", nc, ""}
    case "DEFAULT_FLOAT": CV{"DEFAULT_FLOAT", nc, df}
    case "DEFAULT_INT": CV{"DEFAULT_INT", nc, di}
    case _: CV{"SUM_DTYPE", nc, sd}

def Flags.snap1(f: Flags, k: String) -> CV:
  match f:
    case Flags{nc, df, di, sd}: Flags.snap1.go(k, nc, df, di, sd)

def Flags.snap.go(+f: Flags, cvs: List<&2, CV>, acc: List<&2, CV>) -> List<&2, CV>:
  match cvs:
    case Nil{}: acc
    case cv <> t: Flags.snap.go(f, t, List.append(&2, CV, acc, [Flags.snap1(f, Context.cv_key(cv))]))

def Flags.snap(f: Flags, cvs: List<&2, CV>) -> List<&2, CV>:
  Flags.snap.go(f, cvs, Nil{})

# TODO(p6) helpers.py:176  `ContextVar._cache[k]` is a KeyError for a name that is
def Flags.put1.go(k: String, cnnc: Bool, v: String, nc: Bool, df: String, di: String, sd: String) -> Flags:
  match k:
    case "NO_COLOR": Flags{cnnc, df, di, sd}
    case "DEFAULT_FLOAT": Flags{nc, v, di, sd}
    case "DEFAULT_INT": Flags{nc, df, v, sd}
    case _: Flags{nc, df, di, v}

def Flags.put2(cv: CV, nc: Bool, df: String, di: String, sd: String) -> Flags:
  match cv:
    case CV{k, cnnc, v}: Flags.put1.go(k, cnnc, v, nc, df, di, sd)

def Flags.put1(f: Flags, cv: CV) -> Flags:
  match f:
    case Flags{nc, df, di, sd}: Flags.put2(cv, nc, df, di, sd)

def Flags.put.go(cvs: List<&2, CV>, acc: Flags) -> Flags:
  match cvs:
    case Nil{}: acc
    case cv <> t: Flags.put.go(t, Flags.put1(acc, cv))

def Flags.put(f: Flags, cvs: List<&2, CV>) -> Flags:
  Flags.put.go(cvs, f)

def Context.__enter__(+f: Flags, +cvs: List<&2, CV>) -> Ctx:
  Ctx{Flags.snap(f, cvs), Flags.put(f, cvs)}

def Context.inside(c: Ctx) -> Flags:
  match c:
    case Ctx{old_context, entered}: entered

def Context.old(c: Ctx) -> List<&2, CV>:
  match c:
    case Ctx{old_context, entered}: old_context

def Context.__exit__(c: Ctx, f: Flags) -> Flags:
  Flags.put(f, Context.old(c))


def prod_u32(xs: List<&2, U32>) -> U32:
  match xs:
    case Nil{}:
      1
    case h <> t:
      (U32.mul(h, prod_u32(t)) : U32)

def prod_nat(xs: List<&2, Nat>) -> Nat:
  match xs:
    case Nil{}:
      1n
    case h <> t:
      Nat.mul(h, prod_nat(t))


def dedup_u32.put(seen: Bool, h: U32, r: List<&2, U32>) -> List<&2, U32>:
  match seen:
    case True{}: r
    case False{}: h <> r

def dedup_u32.mem(xs: List<&2, U32>, hit: Bool, +x: U32) -> Bool:
  match xs:
    case Nil{}: hit
    case h <> t:
      match hit:
        case True{}: True{}
        case False{}: dedup_u32.mem(t, U32.is_eq(h, x), x)

def dedup_u32.go(+x: U32, +r: List<&2, U32>) -> List<&2, U32>:
  dedup_u32.put(dedup_u32.mem(r, False{}, x), x, r)

def dedup_u32(xs: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: Nil{}
    case h <> t: dedup_u32.go(h, dedup_u32(t))

def dedup_str.put(seen: Bool, h: String, r: List<&2, String>) -> List<&2, String>:
  match seen:
    case True{}: r
    case False{}: h <> r

def dedup_str.mem(xs: List<&2, String>, hit: Bool, +x: String) -> Bool:
  match xs:
    case Nil{}: hit
    case h <> t:
      match hit:
        case True{}: True{}
        case False{}: dedup_str.mem(t, String.eq(h, x), x)

def dedup_str.go(+x: String, +r: List<&2, String>) -> List<&2, String>:
  dedup_str.put(dedup_str.mem(r, False{}, x), x, r)

def dedup_str(xs: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: Nil{}
    case h <> t: dedup_str.go(h, dedup_str(t))


def argfix_bad(sequence_with_others: Bool) -> Maybe<&1, U32>:
  match sequence_with_others:
    case True{}: Some{0}
    case False{}: None{}

def argfix1(a: U32) -> List<&2, U32>:
  [a]

def argfix2(a: U32, b: U32) -> List<&2, U32>:
  [a, b]

def argfix_seq(xs: List<&2, U32>) -> List<&2, U32>:
  xs


type Ix is Data:
  Ix{i: U32, v: U32}

def ix_le.tie(same: Bool, i: U32, j: U32) -> Bool:
  match same:
    case True{}: U32.is_le(i, j)
    case False{}: True{}

def ix_le.cmp(le: Bool, v: U32, w: U32, i: U32, j: U32) -> Bool:
  match le:
    case True{}: ix_le.tie(U32.is_eq(v, w), i, j)
    case False{}: False{}

def ix_le(a: Ix, b: Ix) -> Bool:
  match a b:
    case Ix{i, +v} Ix{j, +w}: ix_le.cmp(U32.is_le(v, w), v, w, i, j)

# the list is field 1 so the recursive call's first argument is the shrinking one
def ix_of.go(xs: List<&2, U32>, +i: U32) -> List<&2, Ix>:
  match xs:
    case Nil{}: Nil{}
    case h <> t: Ix{i, h} <> ix_of.go(t, U32.add(i, 1))

def ix_of(xs: List<&2, U32>) -> List<&2, Ix>:
  ix_of.go(xs, 0)

def ix_index(i: Ix) -> U32:
  match i:
    case Ix{k, v}: k

def ix_map(l: List<&2, Ix>) -> List<&2, U32>:
  match l:
    case Nil{}: Nil{}
    case i <> t: ix_index(i) <> ix_map(t)

def argsort_u32(xs: List<&2, U32>) -> List<&2, U32>:
  ix_map(List.sort(Ix, ix_le, ix_of(xs)))


def all_same_u32.go(xs: List<&2, U32>, +head: U32) -> Bool:
  match xs:
    case Nil{}: True{}
    case h <> t: Bool.and(U32.is_eq(h, head), all_same_u32.go(t, head))

def all_same_u32(xs: List<&2, U32>) -> Bool:
  match xs:
    case Nil{}: True{}
    case h <> t: all_same_u32.go(t, h)

def all_same_str.go(xs: List<&2, String>, +head: String) -> Bool:
  match xs:
    case Nil{}: True{}
    case h <> t: Bool.and(String.eq(h, head), all_same_str.go(t, head))

def all_same_str(xs: List<&2, String>) -> Bool:
  match xs:
    case Nil{}: True{}
    case h <> t: all_same_str.go(t, h)


type ShapeRes is Data:
  SNoShape{}                      # Python: ()
  SShape{dims: List<&2, U32>}     # Python: a tuple of ints, possibly ()
  SBad{why: String}               # Python: ValueError("inhomogeneous shape")

def u32_list_eq(a: List<&2, U32>, b: List<&2, U32>) -> Bool:
  match a b:
    case Nil{} Nil{}: True{}
    case h <> t h2 <> t2: Bool.and(U32.is_eq(h, h2), u32_list_eq(t, t2))
    case _ _: False{}

type Nest is Data:
  Ns{v: U32}
  Nl{ss: List<&2, Nest>}

def ShapeRes.dims.head(s0: ShapeRes) -> Maybe<&2, List<&2, U32>>:
  match s0:
    case SShape{d}: Some{d}
    case SNoShape{}: None{}
    case SBad{why}: None{}

# has a shaped child disagreed with the reference so far?
def ShapeRes.dims.same(ref: Maybe<&2, List<&2, U32>>, d2: List<&2, U32>) -> Bool:
  match ref:
    case None{}: False{}
    case Some{d}: Bool.not(u32_list_eq(d, d2))

def ShapeRes.dims.ref.put(ref: Maybe<&2, List<&2, U32>>, d2: List<&2, U32>) ->
  Maybe<&2, List<&2, U32>>:
  match ref:
    case None{}: Some{d2}
    case Some{d}: ref

def ShapeRes.dims.ans(ref: Maybe<&2, List<&2, U32>>, n: U32) -> ShapeRes:
  match ref:
    case None{}: SShape{[n]}
    case Some{d}: SShape{n <> d}

def ShapeRes.dims(r: List<&2, ShapeRes>, bad: Bool, +ref: Maybe<&2, List<&2, U32>>,
  n: U32) -> ShapeRes:
  match r bad:
    case Nil{} True{}: SBad{"inhomogeneous shape"}
    case Nil{} False{}: ShapeRes.dims.ans(ref, n)
    case SBad{why} <> _ True{}: SBad{why}
    case SBad{why} <> _ False{}: SBad{why}
    case SNoShape{} <> _ False{}: SBad{"inhomogeneous shape"}
    case SNoShape{} <> _ True{}: SBad{"inhomogeneous shape"}
    case SShape{+d2} <> t True{}: SBad{"inhomogeneous shape"}
    case SShape{+d2} <> t False{}:
      ShapeRes.dims(t, ShapeRes.dims.same(ref, d2), ShapeRes.dims.ref.put(ref, d2), n)

def ShapeRes.of.walk(ss: List<&2, ShapeRes>, n: U32) -> ShapeRes:
  match ss:
    case Nil{}: SShape{Nil{}}
    case s0 <> r: ShapeRes.dims(r, False{}, ShapeRes.dims.head(s0), n)

def ShapeRes.of(+ss: List<&2, ShapeRes>) -> ShapeRes:
  ShapeRes.of.walk(ss, U32.from_nat(List.length(&2, ShapeRes, ss)))

type Frame is Data:
  Frame{v: List<&2, ShapeRes>}

type Stk is Data:
  Stk{fs: List<&2, Frame>}

def stk.init() -> Stk:
  Stk{Nil{}}

# append a child's shape to the innermost open group
def stk.grow(fv: List<&2, ShapeRes>, t: List<&2, Frame>, v: ShapeRes) -> List<&2, Frame>:
  g = {Frame{List.append(&2, ShapeRes, fv, [v])} : Frame}
  g <> t

def stk.push(xs: List<&2, Frame>, v: ShapeRes) -> List<&2, Frame>:
  match xs:
    case Nil{}: [Frame{[v]}]
    case f <> t:
      match f:
        case Frame{fv}: stk.grow(fv, t, v)

def stk.push2(s: Stk, v: ShapeRes) -> Stk:
  match s:
    case Stk{fs}: Stk{stk.push(fs, v)}

# open a new (empty) frame on top of the current one
def stk.open(s: Stk) -> Stk:
  match s:
    case Stk{fs}: Stk{Frame{Nil{}} <> fs}

def stk.peek(s: Stk) -> List<&2, ShapeRes>:
  match s:
    case Stk{fs}:
      match fs:
        case Nil{}: Nil{}
        case f <> _:
          match f:
            case Frame{fv}: fv

def stk.unpush(xs: List<&2, Frame>, v: ShapeRes) -> List<&2, Frame>:
  match xs:
    case Nil{}: [Frame{[v]}]
    case g <> t:
      match g:
        case Frame{gv}: stk.grow(gv, t, v)

# a node's children go in front of the pending work, with a GC after them
def st.splice(ss: List<&2, Nest>, t: List<&2, GIn>) -> List<&2, GIn>:
  match ss:
    case Nil{}: t
    case n <> r: GN{n} <> st.splice(r, t)

# the same splice for a list that stays a list of Nests (fully_flatten)
def st.spread(ss: List<&2, Nest>, t: List<&2, Nest>) -> List<&2, Nest>:
  match ss:
    case Nil{}: t
    case n <> r: n <> st.spread(r, t)

# The work list: GN opens a node, GC closes the group it opened.
type GIn is Data:
  GN{n: Nest}
  GC{}

def get_shape.go(k: Nat, ws: List<&2, GIn>, st: Stk) -> ShapeRes:
  match k:
    case 0n: SBad{"shape nested too deeply"}
    case Succ{p}:
      match ws:
        case Nil{}: ShapeRes.of(stk.peek(st))
        case GC{} <> t:
          match st:
            case Stk{fs}:
              match fs:
                case Nil{}: get_shape.go(p, t, Stk{Nil{}})
                case f <> rest:
                  match f:
                    case Frame{fv}: get_shape.go(p, t, Stk{stk.unpush(rest, ShapeRes.of(fv))})
        case GN{n} <> t:
          match n:
            case Ns{v}: get_shape.go(p, t, stk.push2(st, SNoShape{}))
            case Nl{ss}: get_shape.go(p, st.splice(ss, {GC{} : GIn} <> t), stk.open(st))

def nest_nodes() -> Nat:
  1000000n

# a scalar is (), so a leaf root is answered before the walk starts
def get_shape.root(n: Nest, k: Nat) -> ShapeRes:
  match n:
    case Ns{v}: SNoShape{}
    case Nl{ss}: get_shape.go(k, [GN{n}], stk.init())

def get_shape(n: Nest) -> ShapeRes:
  get_shape.root(n, nest_nodes())

def is_image_shape.tail(last: Maybe<&2, U32>) -> Bool:
  match last:
    case Some{x}: U32.is_eq(x, 4)
    case None{}: False{}

def is_image_shape.dims(three: Bool, d: List<&2, U32>) -> Bool:
  match three:
    case True{}: is_image_shape.tail(List.last(&2, U32, d))
    case False{}: False{}

def is_image_shape.rank(r: ShapeRes) -> List<&2, U32>:
  match r:
    case SNoShape{}: Nil{}
    case SBad{why}: Nil{}
    case SShape{d}: d

def is_image_shape.go(+d: List<&2, U32>) -> Bool:
  match d:
    case Nil{}: False{}
    case _: is_image_shape.dims(U32.is_eq(U32.from_nat(List.length(&2, U32, d)), 3), d)

def is_image_shape(r: ShapeRes) -> Bool:
  is_image_shape.go(is_image_shape.rank(r))

def all_int_nest(n: Nest) -> Bool:
  match n:
    case Ns{v}: True{}
    case Nl{ss}: False{}

def fully_flatten.go(k: Nat, ws: List<&2, Nest>, acc: List<&2, Nest>) -> List<&2, Nest>:
  match k:
    case 0n: List.reverse(&2, Nest, acc)
    case Succ{p}:
      match ws:
        case Nil{}: List.reverse(&2, Nest, acc)
        case Ns{v} <> t: fully_flatten.go(p, t, Ns{v} <> acc)
        case Nl{ss} <> t: fully_flatten.go(p, st.spread(ss, t), acc)

def fully_flatten_nest(n: Nest) -> List<&2, Nest>:
  match n:
    case Ns{v}: [n]
    case Nl{ss}: fully_flatten.go(nest_nodes(), ss, Nil{})

# flatten -- `[item for sublist in l for item in sublist]`
def flatten_u32(l: List<&2, List<&2, U32>>) -> List<&2, U32>:
  List.concat(&2, U32, l)

def f32_exp_all_ones(+x: F32) -> Bool:
  U32.is_eq(U32.and(F32.bits(x), 2139095040), 2139095040)

def f32_is_nan(+x: F32) -> Bool:
  Bool.and(f32_exp_all_ones(x), Bool.not(U32.is_zero(U32.and(F32.bits(x), 8388607))))

def f32_is_finite(+x: F32) -> Bool:
  Bool.not(f32_exp_all_ones(x))

def f32_is_neg(+x: F32) -> Bool:
  U32.is_ge(F32.bits(x), 2147483648)

type Dig is Data:
  Dig{n: U32, f: F32}

def Dig.n(d: Dig) -> U32:
  match d:
    case Dig{n, f}: n

def Dig.f(d: Dig) -> F32:
  match d:
    case Dig{n, f}: f

# `trunc(f*10)` is the digit; the remainder is what is left of that same product.
def f32_dig.d(+f: F32) -> U32: F32.to_u32(F32.mul(f, 10.0))

def f32_dig.next(+f: F32) -> F32:
  F32.sub(F32.mul(f, 10.0), U32.to_f32(f32_dig.d(f)))

def f32_dig.put(k: Nat, +d: Dig) -> Dig:
  match k:
    case 0n: d
    case Succ{p}:
      match d:
        case Dig{n, +f}: f32_dig.put(p, Dig{U32.add(U32.mul(n, 10), f32_dig.d(f)), f32_dig.next(f)})

def f32_dig(dp: Nat, +f: F32) -> Dig: f32_dig.put(dp, Dig{0, f})

def f32_round.tie(+n: U32) -> U32:
  Bool.pick(U32, U32.is_zero(U32.and(n, 1)), n, U32.add(n, 1))

def f32_round.tied(+n: U32, +r: F32) -> U32:
  Bool.pick(U32, F32.is_eq(r, 0.0), f32_round.tie(n), U32.add(n, 1))

def f32_round.up(+n: U32, +f: F32) -> U32:
  Bool.pick(U32, U32.is_gt(f32_dig.d(f), 5), U32.add(n, 1),
    f32_round.tied(n, f32_dig.next(f)))

def f32_round(+n: U32, +f: F32) -> U32:
  Bool.pick(U32, U32.is_lt(f32_dig.d(f), 5), n, f32_round.up(n, f))

def f32_p10.go(k: Nat, acc: U32) -> U32:
  match k:
    case 0n: acc
    case Succ{p}: f32_p10.go(p, U32.mul(acc, 10))

def f32_p10(dp: Nat) -> U32: f32_p10.go(dp, 1)

def f32_fixed.put(neg: Bool, s: String) -> String:
  match neg:
    case True{}: String.append("-", s)
    case False{}: s

def f32_digits.go(k: Nat, +v: U32, acc: String) -> String:
  match k:
    case 0n: acc
    case Succ{p}: f32_digits.go(p, U32.div(v, 10),
      String.append(String.from_list([Char.from_u32(U32.add(48, U32.mod(v, 10)))]), acc))

def f32_digits(dp: Nat, v: U32) -> String: f32_digits.go(dp, v, "")

def f32_fixed.text3(neg: Bool, +ip: U32, frac: String, dot: Bool) -> String:
  f32_fixed.put(neg, Bool.pick(String, dot,
    String.append(String.append(U32.show(ip), "."), frac), U32.show(ip)))

def f32_fixed.text2(neg: Bool, +dp: Nat, +ip: U32, +d: Dig) -> String:
  +p = f32_p10(dp)
  +n = U32.add(U32.mul(ip, p), f32_round(Dig.n(d), Dig.f(d)))
  f32_fixed.text3(neg, U32.div(n, p), f32_digits(dp, U32.mod(n, p)),
    Bool.not(Nat.is_eq(dp, 0n)))

def f32_fixed.text1(+m: F32, +dp: Nat, neg: Bool) -> String:
  +ip = F32.to_u32(F32.trunc(m))
  f32_fixed.text2(neg, dp, ip, f32_dig(dp, F32.sub(m, U32.to_f32(ip))))

def f32_fixed.text(x: F32, dp: Nat, m: F32) -> String:
  f32_fixed.text1(m, dp, f32_is_neg(x))

def f32_fixed.body(+x: F32, dp: Nat) -> String:
  f32_fixed.text1(F32.abs(x), dp, f32_is_neg(x))

def f32_fixed.special.inf(neg: Bool) -> Maybe<&1, String>:
  match neg:
    case True{}: Some{"-inf"}
    case False{}: Some{"inf"}

def f32_fixed.special.fin(fin: Bool, neg: Bool) -> Maybe<&1, String>:
  match fin:
    case True{}: None{}
    case False{}: f32_fixed.special.inf(neg)

def f32_fixed.special(nan: Bool, fin: Bool, neg: Bool) -> Maybe<&1, String>:
  match nan:
    case True{}: Some{"nan"}
    case False{}: f32_fixed.special.fin(fin, neg)

def f32_fixed.go(special: Maybe<&1, String>, x: F32, dp: Nat) -> String:
  match special:
    case Some{s}: s
    case None{}: f32_fixed.body(x, dp)

def f32_fixed(+x: F32, dp: Nat) -> String:
  f32_fixed.go(f32_fixed.special(f32_is_nan(x), f32_is_finite(x), f32_is_neg(x)), x, dp)

def f32_is_int_valued(fin: Bool, +x: F32) -> Bool:
  match fin:
    case False{}: False{}
    case True{}: F32.is_eq(F32.floor(x), x)

def f32_show.put2(iv: Bool, x: F32, neg: Bool) -> String:
  match iv:
    case True{}: f32_fixed.put(neg, U32.show(F32.to_u32(F32.abs(x))))
    case False{}: f32_fixed.body(x, 6n)

def f32_show.put(+iv: Bool, +x: F32) -> String:
  f32_show.put2(iv, x, f32_is_neg(x))

def f32_show.special(nan: Bool, fin: Bool, neg: Bool) -> Maybe<&1, String>:
  match nan:
    case True{}: Some{"nan"}
    case False{}:
      match fin:
        case True{}: None{}
        case False{}:
          match neg:
            case True{}: Some{"-inf"}
            case False{}: Some{"inf"}

def f32_show.go2(s: Maybe<&1, String>, +x: F32) -> String:
  match s:
    case Some{t}: t
    case None{}: f32_show.put(f32_is_int_valued(f32_is_finite(x), x), x)

def f32_show.go(x: F32, s: Maybe<&1, String>) -> String:
  f32_show.go2(s, x)

def f32_show(+x: F32) -> String:
  f32_show.go(x, f32_show.special(f32_is_nan(x), f32_is_finite(x), f32_is_neg(x)))

# Python's f-string field width is a right-justified minimum width: s.rjust(w)
def pad.n.go(gt: Bool, w: U32, n: U32) -> U32:
  match gt:
    case True{}: U32.sub(w, n)
    case False{}: 0

def pad.n(+w: U32, +n: U32) -> U32:
  pad.n.go(U32.is_gt(w, n), w, n)

def pad_left.blank(s: String, w: U32) -> String:
  String.repeat(" ", U32.to_nat(pad.n(w, U32.from_nat(String.length(s)))))

def pad_left(+s: String, w: U32) -> String:
  String.append(pad_left.blank(s, w), s)

def pad_right(+s: String, w: U32) -> String:
  String.append(s, pad_left.blank(s, w))


def color_code(ci: U32, background: Bool) -> U32:
  (U32.add(U32.add(U32.mul(Bool.to_u32(background), 10), 30), ci) : U32)

def esc(u: U32) -> String:
  String.concat([String.from_list([Char.from_u32(27), Char.from_u32(91)]), U32.show(u), "m"])

def color_of(s: String) -> Maybe<&1, U32>:
  match s:
    case "black": Some{0}
    case "red": Some{1}
    case "green": Some{2}
    case "yellow": Some{3}
    case "blue": Some{4}
    case "magenta": Some{5}
    case "cyan": Some{6}
    case "white": Some{7}
    case _: None{}

def colored.put(color: Maybe<&1, U32>, st: String, background: Bool) -> String:
  match color:
    case None{}: st
    case Some{ci}: String.append(String.append(esc(color_code(ci, background)), st), "\u{1b}[0m")

def colored.flag(nc: Bool, st: String, color: Maybe<&1, U32>, background: Bool) -> String:
  match nc:
    case True{}: st
    case False{}: colored.put(color, st, background)

def colored.go(f: Flags, st: String, color: Maybe<&1, U32>, background: Bool) -> String:
  match f:
    case Flags{nc, df, di, sd}: colored.flag(nc, st, color, background)

def colored(f: Flags, st: String, color: Maybe<&1, U32>, background: Bool) -> String:
  colored.go(f, st, color, background)

# colorize_float -- f"{x:7.2f}x", green below 0.75, red above 1.15, else yellow
def colorize_float.hi(gt: Bool) -> Maybe<&1, U32>:
  match gt:
    case True{}: Some{1}
    case False{}: Some{3}

def colorize_float.pick(lt: Bool, gt: Bool) -> Maybe<&1, U32>:
  match lt:
    case True{}: Some{2}
    case False{}: colorize_float.hi(gt)

def colorize_float(f: Flags, +x: F32) -> String:
  colored(f, String.append(pad_left(f32_fixed(x, 2n), 7), "x"),
    colorize_float.pick(F32.is_lt(x, 0.75), F32.is_gt(x, 1.15)), False{})


def time_to_str.ms(t: F32, w: U32) -> String:
  String.append(pad_left(f32_fixed(F32.mul(t, 1000.0), 2n), w), "ms")

def time_to_str.us(t: F32, w: U32) -> String:
  String.append(pad_left(f32_fixed(F32.mul(t, 1000000.0), 2n), w), "us")

def time_to_str.pick(gt10: Bool, gt001: Bool, t: F32, w: U32) -> String:
  match gt10:
    case True{}: String.append(pad_left(f32_fixed(t, 2n), w), "s ")
    case False{}:
      match gt001:
        case True{}: time_to_str.ms(t, w)
        case False{}: time_to_str.us(t, w)

def time_to_str(+t: F32, w: U32) -> String:
  time_to_str.pick(F32.is_gt(t, 10.0), F32.is_gt(t, 0.01), t, w)

def size_to_str.mb(s: U32) -> String:
  String.append(f32_fixed(F32.div(U32.to_f32(s), 1048576.0), 2n), " MB")

def size_to_str.kb(s: U32) -> String:
  String.append(f32_fixed(F32.div(U32.to_f32(s), 1024.0), 2n), " KB")

def size_to_str.pick(gb: Bool, mb: Bool, kb: Bool, s: U32) -> String:
  match gb:
    case True{}: String.append(f32_fixed(F32.div(U32.to_f32(s), 1073741824.0), 2n), " GB")
    case False{}:
      match mb:
        case True{}: size_to_str.mb(s)
        case False{}:
          match kb:
            case True{}: size_to_str.kb(s)
            case False{}: String.append(U32.show(s), " B")

def size_to_str(+s: U32) -> String:
  size_to_str.pick(U32.is_ge(s, 1073741824), U32.is_ge(s, 1048576), U32.is_ge(s, 1024), s)

# ansistrip -- `re.sub('\x1b\[(K|.*?m)', '', s)` (helpers.py:48).
def ansistrip.esc(acc: List<&2, Char>) -> List<&2, Char>:
  List.append(&2, Char, [Char.from_u32(27)], acc)

def ansistrip.esc_brk(acc: List<&2, Char>) -> List<&2, Char>:
  List.append(&2, Char, [Char.from_u32(91)], ansistrip.esc(acc))

def ansistrip.done.at(acc: List<&2, Char>, esc: Bool) -> List<&2, Char>:
  match esc:
    case True{}: ansistrip.esc(acc)
    case False{}: acc

def ansistrip.done(esc: Bool, acc: List<&2, Char>) -> List<&2, Char>:
  ansistrip.done.at(List.reverse(&2, Char, acc), esc)

def ansistrip.go(cs: List<&2, Char>, acc: List<&2, Char>, n: Nat, q: Nat) -> List<&2, Char>:
  match cs, q:
    case Nil{}, 0n: ansistrip.done(False{}, acc)
    case Nil{}, 1n: ansistrip.done(True{}, acc)
    case Nil{}, 2n: ansistrip.done(False{}, acc)
    case Nil{}, 3n: ansistrip.done(False{}, acc)
    case Nil{}, Succ{_p}: ansistrip.done(False{}, acc)
    # NORMAL. An ESC emits nothing and opens a pending one.
    case Chr{27} <> t, 0n: ansistrip.go(t, acc, 0n, 1n)
    case Chr{c} <> t, 0n: ansistrip.go(t, Chr{c} <> acc, n, 0n)
    case Chr{91} <> t, 1n: ansistrip.go(t, ansistrip.esc_brk(acc), 2n, 2n)
    case Chr{27} <> t, 1n: ansistrip.go(t, ansistrip.esc(acc), n, 1n)
    case Chr{c} <> t, 1n: ansistrip.go(t, Chr{c} <> ansistrip.esc(acc), n, 0n)
    case Chr{75} <> t, 2n: ansistrip.go(t, List.drop(&2, Char, acc, n), 0n, 0n)
    case Chr{109} <> t, 2n: ansistrip.go(t, List.drop(&2, Char, acc, n), 0n, 0n)
    case Chr{10} <> t, 2n: ansistrip.go(t, Chr{10} <> acc, n, 0n)
    case Chr{c} <> t, 2n: ansistrip.go(t, Chr{c} <> acc, Nat.add(n, 1n), 3n)
    # A RUN WITH A BODY, where 'K' is ordinary text and only 'm' ends the run.
    case Chr{109} <> t, 3n: ansistrip.go(t, List.drop(&2, Char, acc, n), 0n, 0n)
    case Chr{10} <> t, 3n: ansistrip.go(t, Chr{10} <> acc, n, 0n)
    case Chr{c} <> t, 3n: ansistrip.go(t, Chr{c} <> acc, Nat.add(n, 1n), 3n)
    case Chr{c} <> t, Succ{_p}: ansistrip.go(t, Chr{c} <> acc, Nat.add(n, 1n), 3n)

def ansistrip(s: String) -> String:
  String.from_list(ansistrip.go(String.to_list(s), Nil{}, 0n, 0n))

def ansilen(s: String) -> Nat:
  String.length(ansistrip(s))

def ansipad(+s: String, w: U32) -> String:
  String.append(s, String.repeat(" ", U32.to_nat(pad.n(w, U32.from_nat(ansilen(s))))))


def make_tuple_rep.go(n: Nat, +x: U32) -> List<&2, U32>:
  match n:
    case 0n: Nil{}
    case Succ{p}: x <> make_tuple_rep.go(p, x)

def make_tuple_rep(x: U32, cnt: U32) -> List<&2, U32>:
  make_tuple_rep.go(U32.to_nat(cnt), x)

def make_tuple_of(x: U32) -> List<&2, U32>:
  [x]

def to_tuple_u32(x: U32) -> List<&2, U32>:
  [x]

def to_tuple_seq(xs: List<&2, U32>) -> List<&2, U32>:
  xs


def fg_pairs(p: List<&2, U32>) -> List<&2, List<&2, U32>>:
  match p:
    case h <> t:
      match t:
        case g <> r: [h, g] <> fg_pairs(r)
        case Nil{}: Nil{}
    case Nil{}: Nil{}

def fg_skip(n: Nat, xs: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: xs
    case Succ{p}:
      match xs:
        case Nil{}: Nil{}
        case _ <> t: fg_skip(p, t)

def flat_to_grouped(+padding: List<&2, U32>) -> List<&2, List<&2, U32>>:
  List.reverse(&2, List<&2, U32>, fg_pairs(fg_skip(Nat.mod(List.length(&2, U32, padding), 2n), padding)))


def resolve_pool_pads_int.go(n: Nat, +p: U32) -> List<&2, U32>:
  match n:
    case 0n: Nil{}
    case Succ{q}: p <> resolve_pool_pads_int.go(q, p)

def resolve_pool_pads_int(p: U32, dims: U32) -> List<&2, U32>:
  resolve_pool_pads_int.go(U32.to_nat(U32.mul(2, dims)), p)

def pool_pads_dup.go(ps: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: List.reverse(&2, U32, acc)
    case +h <> t: pool_pads_dup.go(t, List.append(&2, U32, acc, [h, h]))

def pool_pads_dup(p: List<&2, U32>) -> List<&2, U32>:
  pool_pads_dup.go(p, Nil{})

def resolve_pool_pads.pick(isdims: Bool, p: List<&2, U32>) -> Maybe<&1, List<&2, U32>>:
  match isdims:
    case True{}: Some{pool_pads_dup(p)}
    case False{}: None{}

def resolve_pool_pads.step(istwodims: Bool, isdims: Bool, p: List<&2, U32>, dims: U32) ->
  Maybe<&1, List<&2, U32>>:
  match istwodims:
    case True{}: Some{p}
    case False{}: resolve_pool_pads.pick(isdims, p)

def resolve_pool_pads.n(two: Bool, dims: Bool, p: List<&2, U32>, dims2: U32) ->
  Maybe<&1, List<&2, U32>>:
  resolve_pool_pads.step(two, dims, p, dims2)

def resolve_pool_pads(+p: List<&2, U32>, +dims: U32) -> Maybe<&1, List<&2, U32>>:
  resolve_pool_pads.n(U32.is_eq(U32.from_nat(List.length(&2, U32, p)), U32.mul(2, dims)),
    U32.is_eq(U32.from_nat(List.length(&2, U32, p)), dims), p, dims)


def bal.next.step(c: U32, d: U32) -> U32:
  match c:
    case 40: U32.add(d, 1)
    case 41: U32.sub(d, 1)
    case _: d

def bal.next(h: Char, d: U32) -> U32:
  bal.next.step(Char.to_u32(h), d)

def bal.under(nd: U32) -> Bool:
  U32.is_ge(nd, 2147483648)

type Depth is Data:
  Depth{d: U32, under: Bool}

def bal.depth(st: Depth) -> U32:
  match st:
    case Depth{d, under}: d

def bal.spilled(st: Depth) -> Bool:
  match st:
    case Depth{d, under}: under

def bal.step(spilled: Bool, +nd: U32) -> Depth:
  match spilled:
    case True{}: Depth{nd, True{}}
    case False{}: Depth{nd, bal.under(nd)}

def bal.end(st: Depth) -> Bool:
  match st:
    case Depth{d, under}:
      match under:
        case True{}: False{}
        case False{}: U32.is_zero(d)

def bal.walk(cs: List<&2, Char>, +st: Depth) -> Bool:
  match cs:
    case Nil{}: bal.end(st)
    case +h <> t: bal.walk(t, bal.step(bal.spilled(st), bal.next(h, bal.depth(st))))

def is_balanced(s: String) -> Bool:
  bal.walk(String.to_list(s), Depth{0, False{}})

def strip_parens.inner(+fst: String) -> String:
  String.take(String.drop(fst, 1n), Nat.sub(String.length(fst), 2n))

def is_wrapped.both(starts: Bool, ends: Bool, +fst: String) -> Bool:
  match starts:
    case True{}:
      match ends:
        case True{}: is_balanced(strip_parens.inner(fst))
        case False{}: False{}
    case False{}: False{}

def is_wrapped(+fst: String) -> Bool:
  is_wrapped.both(String.starts_with(fst, "("), String.ends_with(fst, ")"), fst)

def strip_parens.go(wrapped: Bool, +fst: String) -> String:
  match wrapped:
    case True{}: strip_parens.inner(fst)
    case False{}: fst

def strip_parens(+fst: String) -> String:
  strip_parens.go(is_wrapped(fst), fst)


def i32_is_neg(x: U32) -> Bool:
  U32.is_ge(x, 2147483648)

def i32_neg(x: U32) -> U32:
  U32.sub(0, x)

def asr(+v: U32, n: Nat) -> U32:
  +m = Nat.min(n, 31n)
  U32.or(U32.shrn(v, m), U32.shln(i32_neg(U32.shrn(v, 31n)), Nat.sub(32n, m)))

def i32_abs(neg: Bool, x: U32) -> U32:
  match neg:
    case True{}: i32_neg(x)
    case False{}: x

def cdiv_sign(x: U32, y: U32) -> Bool:
  Bool.xor(i32_is_neg(x), i32_is_neg(y))

# python floor div and mod: `x//y if y != 0 else 0`
def floordiv_i32.exact(ax: U32, ay: U32) -> Bool:
  U32.is_zero(U32.mod(ax, ay))

def floordiv_i32.trunc.put(neg: Bool, q: U32) -> U32:
  match neg:
    case True{}: i32_neg(q)
    case False{}: q

def floordiv_i32.trunc.exact(exact: Bool, neg: Bool, q: U32) -> U32:
  match exact:
    case True{}: floordiv_i32.trunc.put(neg, q)
    case False{}:
      match neg:
        case True{}: floordiv_i32.trunc.put(neg, U32.add(q, 1))
        case False{}: q

def floordiv_i32.trunc(neg: Bool, exact: Bool, q: U32) -> U32:
  floordiv_i32.trunc.exact(exact, neg, q)

def floordiv_i32.pick(zero: Bool, neg: Bool, exact: Bool, ax: U32, ay: U32) -> U32:
  match zero:
    case True{}: 0
    case False{}: floordiv_i32.trunc(neg, exact, U32.div(ax, ay))

def floordiv_i32(+x: U32, +y: U32) -> U32:
  floordiv_i32.pick(U32.is_zero(y), cdiv_sign(x, y),
    floordiv_i32.exact(i32_abs(i32_is_neg(x), x), i32_abs(i32_is_neg(y), y)),
    i32_abs(i32_is_neg(x), x), i32_abs(i32_is_neg(y), y))

# (helpers.py:73-74, C semantics, `-7 // 4` is `-1`) and
def cdiv_i32.put(neg: Bool, q: U32) -> U32:
  match neg:
    case True{}: i32_neg(q)
    case False{}: q

def cdiv_i32(zero: Bool, neg: Bool, q: U32) -> U32:
  match zero:
    case True{}: 0
    case False{}: cdiv_i32.put(neg, q)

def cdiv_i32_go(+x: U32, +y: U32) -> U32:
  cdiv_i32(U32.is_zero(y), cdiv_sign(x, y),
    U32.div(i32_abs(i32_is_neg(x), x), i32_abs(i32_is_neg(y), y)))

def cmod_i32(+x: U32, +y: U32) -> U32:
  U32.sub(x, U32.mul(cdiv_i32_go(x, y), y))

def floormod_i32(+x: U32, +y: U32) -> U32:
  U32.sub(x, U32.mul(floordiv_i32(x, y), y))

def floordiv_u32(x: U32, y: U32) -> U32:
  U32.div(x, y)

def floormod_u32(+x: U32, +y: U32) -> U32:
  U32.sub(x, U32.mul(U32.div(x, y), y))

def cdiv_u32(x: U32, y: U32) -> U32:
  U32.div(x, y)

def cmod_u32(+x: U32, +y: U32) -> U32:
  U32.sub(x, U32.mul(cdiv_u32(x, y), y))


def ceildiv_i32(num: U32, amt: U32) -> U32:
  i32_neg(floordiv_i32(num, i32_neg(amt)))

def div0(zero: Bool, v: U32) -> U32:
  match zero:
    case True{}: 0
    case False{}: v

def ceildiv_u32(+num: U32, +amt: U32) -> U32:
  div0(U32.is_zero(amt), U32.add(U32.div(num, amt), Bool.to_u32(U32.is_ne(U32.mod(num, amt), 0))))

def round_up_i32(num: U32, +amt: U32) -> U32:
  U32.mul(floordiv_i32(U32.add(U32.add(num, amt), 4294967295), amt), amt)

def round_down_i32(num: U32, amt: U32) -> U32:
  i32_neg(round_up_i32(i32_neg(num), amt))

def round_up_u32(num: U32, +amt: U32) -> U32:
  U32.mul(ceildiv_u32(num, amt), amt)

def round_down_u32(num: U32, amt: U32) -> U32:
  i32_neg(round_up_u32(i32_neg(num), amt))

def next_power2.go(k: Nat, lt: Bool, +x: U32, +p: U32) -> U32:
  match k:
    case 0n: p
    case Succ{q}:
      match lt:
        case True{}: next_power2.go(q, U32.is_lt(U32.add(p, p), x), x, U32.add(p, p))
        case False{}: p

def next_power2(+x: U32) -> U32:
  next_power2.go(33n, U32.is_lt(1, x), x, 1)


type I64 is Data:
  I64{hi: U32, lo: U32}

def match_hi(neg: Bool) -> U32:
  match neg:
    case True{}: 4294967295
    case False{}: 0

def i64_of_i32(+x: U32) -> I64:
  I64{match_hi(i32_is_neg(x)), x}

def i64_of_hi_lo(hi: U32, lo: U32) -> I64:
  I64{hi, lo}

def lo32(x: I64) -> U32:
  match x:
    case I64{hi, lo}: lo

def hi32(x: I64) -> U32:
  match x:
    case I64{hi, lo}: hi

def i64_cmp.lt(lt: Bool) -> Cmp:
  match lt:
    case True{}: LT{}
    case False{}: GT{}

def i64_cmp.mag(eq: Bool, lt: Bool, eql: Bool, ltl: Bool) -> Cmp:
  match eq:
    case True{}:
      match eql:
        case True{}: EQ{}
        case False{}: i64_cmp.lt(ltl)
    case False{}: i64_cmp.lt(lt)

def i64_cmp.sgn(an: Bool, +ah: U32, +al: U32, bn: Bool, +bh: U32, +bl: U32) -> Cmp:
  match an bn:
    case True{} False{}: LT{}
    case False{} True{}: GT{}
    case True{} True{}: i64_cmp.mag(U32.is_eq(ah, bh), U32.is_lt(ah, bh),
      U32.is_eq(al, bl), U32.is_lt(al, bl))
    case False{} False{}: i64_cmp.mag(U32.is_eq(ah, bh), U32.is_lt(ah, bh),
      U32.is_eq(al, bl), U32.is_lt(al, bl))

def i64_cmp(+a: I64, +b: I64) -> Cmp:
  i64_cmp.sgn(i32_is_neg(hi32(a)), hi32(a), lo32(a),
    i32_is_neg(hi32(b)), hi32(b), lo32(b))

def i64_is_neg(x: I64) -> Bool:
  i32_is_neg(hi32(x))

def i64_le(a: I64, b: I64) -> Bool:
  Cmp.is_le(i64_cmp(a, b))

def i64_show(hi: U32, lo: U32) -> String:
  String.concat([U32.show(hi), ":", U32.show(lo)])

def i64_text(+x: I64) -> String:
  i64_show(hi32(x), lo32(x))

def i64_add(+a: I64, +b: I64) -> I64:
  +lo = U32.add(lo32(a), lo32(b))
  +carry = Bool.pick(U32, U32.is_lt(lo, lo32(a)), 1, 0)
  i64_of_hi_lo(U32.add(U32.add(hi32(a), hi32(b)), carry), lo)

def i64_sub(+a: I64, +b: I64) -> I64:
  +lo = U32.sub(lo32(a), lo32(b))
  +borrow = Bool.pick(U32, U32.is_lt(lo32(a), lo32(b)), 1, 0)
  i64_of_hi_lo(U32.sub(U32.sub(hi32(a), hi32(b)), borrow), lo)

def i64_or(+a: I64, +b: I64) -> I64:
  i64_of_hi_lo(U32.or(hi32(a), hi32(b)), U32.or(lo32(a), lo32(b)))

def i64_and(+a: I64, +b: I64) -> I64:
  i64_of_hi_lo(U32.and(hi32(a), hi32(b)), U32.and(lo32(a), lo32(b)))

def i64_is_zero(x: I64) -> Bool:
  match x:
    case I64{hi, lo}: Bool.and(U32.is_zero(hi), U32.is_zero(lo))

def i64_bit(b: U32) -> I64:
  i64_of_hi_lo(0, b)

def i64_one() -> I64:
  i64_bit(1)

def i64_zero() -> I64:
  i64_of_hi_lo(0, 0)

def i64_not(+x: I64) -> I64:
  i64_of_hi_lo(U32.not(hi32(x)), U32.not(lo32(x)))

def i64_neg(neg: Bool, +x: I64) -> I64:
  Bool.pick(I64, neg, i64_add(i64_not(x), i64_one()), x)

def i64_abs(+x: I64) -> I64:
  i64_neg(i64_is_neg(x), x)

def i64_shl.lo(+hi: U32, +lo: U32, +k: Nat) -> I64:
  i64_of_hi_lo(U32.or(U32.shln(hi, k), U32.shrn(lo, Nat.sub(32n, k))), U32.shln(lo, k))

def i64_shl.hi(lo: U32, k: Nat) -> I64:
  i64_of_hi_lo(U32.shln(lo, Nat.sub(k, 32n)), 0)

def i64_shl.put(low: Bool, +hi: U32, +lo: U32, +k: Nat) -> I64:
  Bool.pick(I64, low, i64_shl.lo(hi, lo, k), i64_shl.hi(lo, k))

def i64_shl(+x: I64, +k: Nat) -> I64:
  i64_shl.put(U32.is_le(U32.from_nat(k), 32), hi32(x), lo32(x), k)

# the right shift, and it is arithmetic. `tinygrad/uop/ops.py:1429` binds `Ops.SHR` to
def i64_shr.lo(+neg: Bool, +hi: U32, +lo: U32, +k: Nat) -> I64:
  i64_of_hi_lo(U32.or(U32.shrn(hi, k), U32.shln(match_hi(neg), Nat.sub(32n, k))),
    U32.or(U32.shrn(lo, k), U32.shln(hi, Nat.sub(32n, k))))

def i64_shr.hi(+neg: Bool, +hi: U32, +k: Nat) -> I64:
  i64_of_hi_lo(match_hi(neg), U32.or(U32.shrn(hi, Nat.sub(k, 32n)),
    U32.shln(match_hi(neg), Nat.sub(64n, k))))

def i64_shr.put(+neg: Bool, +hi: U32, +lo: U32, +k: Nat) -> I64:
  Bool.pick(I64, U32.is_le(U32.from_nat(k), 32), i64_shr.lo(neg, hi, lo, k),
    i64_shr.hi(neg, hi, k))

def i64_shr(+x: I64, +k: Nat) -> I64:
  i64_shr.put(i64_is_neg(x), hi32(x), lo32(x), k)


type DivSt is Data:
  DivSt{q: I64, r: I64, up: Bool, sub: Bool}

def u64_lt(+ah: U32, al: U32, +bh: U32, bl: U32) -> Bool:
  Bool.or(U32.is_lt(ah, bh), Bool.and(U32.is_eq(ah, bh), U32.is_lt(al, bl)))

def div_bit(bh: U32, bl: U32, +k: Nat) -> U32:
  Bool.pick(U32, U32.is_lt(U32.from_nat(k), 32), U32.and(U32.shrn(bl, k), 1),
    U32.and(U32.shrn(bh, Nat.sub(k, 32n)), 1))

def div_shift(s: DivSt, bit: U32) -> DivSt:
  match s:
    case DivSt{+q, +r, up, sub}:
      DivSt{q, i64_of_hi_lo(U32.or(U32.shln(hi32(r), 1n), U32.shrn(lo32(r), 31n)),
        U32.or(U32.shln(lo32(r), 1n), bit)), U32.is_eq(U32.shrn(hi32(r), 31n), 1), False{}}

def div_fit.put(q: I64, r: I64, d: I64, ge: Bool) -> DivSt:
  match ge:
    case True{}: DivSt{q, i64_sub(r, d), False{}, True{}}
    case False{}: DivSt{q, r, False{}, False{}}

def div_fit(s: DivSt, +d: I64) -> DivSt:
  match s:
    case DivSt{+q, +r, up, sub}:
      div_fit.put(q, r, d,
        Bool.or(up, Bool.not(u64_lt(hi32(r), lo32(r), hi32(d), lo32(d)))))

def div_qbit(k: Nat, s: DivSt) -> DivSt:
  match s:
    case DivSt{+q, +r, up, sub}:
      DivSt{i64_or(q, i64_shl(i64_bit(Bool.to_u32(sub)), k)), r, up, False{}}

def div_step(+k: Nat, s: DivSt, +n: I64, d: I64) -> DivSt:
  div_qbit(k, div_fit(div_shift(s, div_bit(hi32(n), lo32(n), k)), d))

def div_bits_lo(+lo: U32) -> Nat:
  Bool.pick(Nat, U32.is_lt(lo, 65536),
    Bool.pick(Nat, U32.is_lt(lo, 256), 8n, 16n),
    Bool.pick(Nat, U32.is_lt(lo, 16777216), 24n, 32n))

def div_bits_hi(hi: U32, lo: U32) -> Nat:
  match hi:
    case 0: div_bits_lo(lo)
    case _: 64n

def div_bits(+a: I64) -> Nat: div_bits_hi(hi32(a), lo32(a))

def div_loop(+k: Nat, +n: I64, +d: I64, s: DivSt) -> DivMod:
  match k:
    case 0n:
      match s:
        case DivSt{q, r, up, sub}: DivMod{q, r}
    case 1n+p: div_loop(p, n, d, div_step(p, s, n, d))

# `floordiv` / `floormod` ON THE PAIR (helpers.py:76-78) and `math.gcd`

type DivMod is Data:
  DivMod{q: I64, r: I64}

def divmod_q(d: DivMod) -> I64:
  match d:
    case DivMod{q, r}: q

def divmod_r(d: DivMod) -> I64:
  match d:
    case DivMod{q, r}: r

# helpers.py:77 `floordiv(x, y) = x//y` answers -2 for `-7 // 4` where a truncating
def i64_divmod.up(flip: Bool, r: I64) -> Bool:
  Bool.and(flip, Bool.not(i64_is_zero(r)))

def i64_divmod.q(+d: DivMod, +flip: Bool) -> I64:
  +r = divmod_r(d)
  i64_neg(flip, i64_add(divmod_q(d), i64_bit(Bool.to_u32(i64_divmod.up(flip, r)))))

def i64_divmod.r(d: DivMod, flip: Bool, bn: Bool, mb: I64) -> I64:
  +r = divmod_r(d)
  i64_neg(bn, Bool.pick(I64, i64_divmod.up(flip, r), i64_sub(mb, r), r))

def i64_divmod.put(+d: DivMod, an: Bool, +bn: Bool, mb: I64) -> DivMod:
  +flip = Bool.xor(an, bn)
  DivMod{i64_divmod.q(d, flip), i64_divmod.r(d, flip, bn, mb)}

# claim about helpers.py:78 rather than about arithmetic: `floormod(x, 0)` is
def i64_divmod.of(zero: Bool, a: I64, +b: I64, d: DivMod) -> DivMod:
  match zero:
    case True{}: DivMod{i64_zero(), a}
    case False{}: i64_divmod.put(d, i64_is_neg(a), i64_is_neg(b), i64_abs(b))

def i64_divmod(+a: I64, +b: I64) -> DivMod:
  i64_divmod.of(i64_is_zero(b), a, b, div_loop(div_bits(i64_abs(a)), i64_abs(a), i64_abs(b),
    DivSt{i64_zero(), i64_zero(), False{}, False{}}))

def i64_div(a: I64, b: I64) -> I64:
  divmod_q(i64_divmod(a, b))

# helpers.py:78 argument as `i64_divmod.of` above: the quotient is 0 and the
def u64_divmod.of(zero: Bool, a: I64, d: DivMod) -> DivMod:
  match zero:
    case True{}: DivMod{i64_zero(), a}
    case False{}: d

def u64_divmod(+a: I64, +b: I64) -> DivMod:
  u64_divmod.of(i64_is_zero(b), a,
    div_loop(div_bits(a), a, b, DivSt{i64_zero(), i64_zero(), False{}, False{}}))

# is `str(val)`, and `print_uops` (tinygrad/uop/render.py:18) needs exactly that: it
def i64_dec.go(f: Nat, +acc: List<&2, U32>, +d: DivMod) -> List<&2, U32>:
  match f:
    case 0n:
      acc
    case 1n+g:
      i64_dec.go(g, List.append(&2, U32, acc, [lo32(divmod_r(d))]), u64_divmod(divmod_q(d), i64_of_i32(10)))

def i64_dec.trim(+cs: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}:
      [0]
    case c <> t:
      Bool.pick(List<&2, U32>, U32.is_zero(c), i64_dec.trim(t), List.append(&2, U32, [c], t))

def i64_dec.text(+cs: List<&2, U32>, +acc: String) -> String:
  match cs:
    case Nil{}:
      acc
    case c <> t:
      i64_dec.text(t, String.append(acc, String.from_list([Char.from_u32(U32.add(c, 48))])))

def i64_dec.put(neg: Bool, +body: String) -> String:
  Bool.pick(String, neg, String.append("-", body), body)

def i64_dec.digits.arm(c: Bool, yes: U32, no: U32) -> U32:
  match c:
    case True{}: yes
    case False{}: no

def i64_dec.digits.go(+f: Nat, +xh: U32, +xl: U32) -> U32:
  match f:
    case 0n: 1
    case 1n+g:
      match g:
        case 18n: i64_dec.digits.arm(u64_lt(xh, xl, 2328306436, 2313682944), i64_dec.digits.go(g, xh, xl), 20)
        case 17n: i64_dec.digits.arm(u64_lt(xh, xl, 232830643, 2808348672), i64_dec.digits.go(g, xh, xl), 19)
        case 16n: i64_dec.digits.arm(u64_lt(xh, xl, 23283064, 1569325056), i64_dec.digits.go(g, xh, xl), 18)
        case 15n: i64_dec.digits.arm(u64_lt(xh, xl, 2328306, 1874919424), i64_dec.digits.go(g, xh, xl), 17)
        case 14n: i64_dec.digits.arm(u64_lt(xh, xl, 232830, 2764472320), i64_dec.digits.go(g, xh, xl), 16)
        case 13n: i64_dec.digits.arm(u64_lt(xh, xl, 23283, 276447232), i64_dec.digits.go(g, xh, xl), 15)
        case 12n: i64_dec.digits.arm(u64_lt(xh, xl, 2328, 1316134912), i64_dec.digits.go(g, xh, xl), 14)
        case 11n: i64_dec.digits.arm(u64_lt(xh, xl, 232, 3567587328), i64_dec.digits.go(g, xh, xl), 13)
        case 10n: i64_dec.digits.arm(u64_lt(xh, xl, 23, 1215752192), i64_dec.digits.go(g, xh, xl), 12)
        case 9n: i64_dec.digits.arm(u64_lt(xh, xl, 2, 1410065408), i64_dec.digits.go(g, xh, xl), 11)
        case 8n: i64_dec.digits.arm(u64_lt(xh, xl, 0, 1000000000), i64_dec.digits.go(g, xh, xl), 10)
        case 7n: i64_dec.digits.arm(u64_lt(xh, xl, 0, 100000000), i64_dec.digits.go(g, xh, xl), 9)
        case 6n: i64_dec.digits.arm(u64_lt(xh, xl, 0, 10000000), i64_dec.digits.go(g, xh, xl), 8)
        case 5n: i64_dec.digits.arm(u64_lt(xh, xl, 0, 1000000), i64_dec.digits.go(g, xh, xl), 7)
        case 4n: i64_dec.digits.arm(u64_lt(xh, xl, 0, 100000), i64_dec.digits.go(g, xh, xl), 6)
        case 3n: i64_dec.digits.arm(u64_lt(xh, xl, 0, 10000), i64_dec.digits.go(g, xh, xl), 5)
        case 2n: i64_dec.digits.arm(u64_lt(xh, xl, 0, 1000), i64_dec.digits.go(g, xh, xl), 4)
        case 1n: i64_dec.digits.arm(u64_lt(xh, xl, 0, 100), i64_dec.digits.go(g, xh, xl), 3)
        case 0n: i64_dec.digits.arm(u64_lt(xh, xl, 0, 10), 1, 2)
        case _: 1

def i64_dec.digits(+x: I64) -> U32: i64_dec.digits.go(19n, hi32(x), lo32(x))

def u32_nd(fuel: Nat, +n: U32) -> Nat:
  match fuel:
    case 0n: 1n
    case 1n+k: Bool.pick(Nat, U32.is_lt(n, 10), 1n, Nat.add(1n, u32_nd(k, U32.div(n, 10))))

def u32_dec.go(fuel: Nat, +n: U32, +acc: List<&2, Char>) -> List<&2, Char>:
  match fuel:
    case 0n: acc
    case 1n+k:
      u32_dec.go(k, U32.div(n, 10),
        List.append(&2, Char, [Char.from_u32(U32.add(48, U32.mod(n, 10)))], acc))

def u32_dec(+n: U32) -> String: String.from_list(u32_dec.go(u32_nd(10n, n), n, Nil{}))

def i64_dec.slow(+x: I64) -> String:
  i64_dec.put(i64_is_neg(x),
    i64_dec.text(i64_dec.trim(List.reverse(&2, U32,
      i64_dec.go(U32.to_nat(i64_dec.digits(i64_abs(x))), Nil{},
        u64_divmod(i64_abs(x), i64_of_i32(10))))), SNil{}))

def i64_dec(+x: I64) -> String:
  Bool.pick(String, U32.is_eq(hi32(x), 0), u32_dec(lo32(x)), i64_dec.slow(x))

# `truncate[uint64](c.val)` -- cstyle.py:28 renders a uint64 constant as the UNSIGNED decimal of the bit
def i64_udec(+x: I64) -> String:
  i64_dec.text(i64_dec.trim(List.reverse(&2, U32,
    i64_dec.go(20n, Nil{}, u64_divmod(x, i64_of_i32(10))))), "")
def i64_mod(a: I64, b: I64) -> I64:
  divmod_r(i64_divmod(a, b))

def gcd.go(k: Nat, +a: I64, +b: I64) -> I64:
  match k:
    case 0n: a
    case 1n+p: Bool.pick(I64, i64_is_zero(b), a, gcd.go(p, b, divmod_r(u64_divmod(a, b))))

def gcd(a: I64, b: I64) -> I64:
  gcd.go(128n, i64_abs(a), i64_abs(b))


type PP is Data:
  PP{p00: U32, p01: U32, p10: U32, p11: U32, cross: U32, carry: U32, t: U32, hi: U32}

def pp_core(+a: U32, +b: U32) -> PP:
  +al = U32.and(a, 65535)
  +ah = U32.shrn(a, 16n)
  +bl = U32.and(b, 65535)
  +bh = U32.shrn(b, 16n)
  +p00 = U32.mul(al, bl)
  +p01 = U32.mul(al, bh)
  +p10 = U32.mul(ah, bl)
  +p11 = U32.mul(ah, bh)
  +cross = U32.add(p10, p01)
  +carry = U32.add(U32.shrn(cross, 16n), U32.shln(Bool.to_u32(U32.is_lt(cross, p10)), 16n))
  +t = U32.add(p00, U32.shln(U32.and(cross, 65535), 16n))
  PP{p00, p01, p10, p11, cross, carry, t, U32.add(U32.add(p11, carry), Bool.to_u32(U32.is_lt(t, p00)))}

def u64_mul32(p: PP) -> I64:
  match p:
    case PP{p00, p01, p10, p11, cross, carry, t, hi}: i64_of_hi_lo(hi, t)

def u64_mul32_of(a: U32, b: U32) -> I64:
  u64_mul32(pp_core(a, b))

def u64_mul_parts(+al: U32, +ah: U32, +bl: U32, +bh: U32) -> I64:
  i64_add(u64_mul32_of(al, bl),
    i64_of_hi_lo(U32.add(U32.mul(al, bh), U32.mul(ah, bl)), 0))

def u64_mul(+a: I64, +b: I64) -> I64:
  u64_mul_parts(lo32(a), hi32(a), lo32(b), hi32(b))

def i64_mul(+a: I64, +b: I64) -> I64:
  i64_neg(Bool.xor(i64_is_neg(a), i64_is_neg(b)), u64_mul(i64_abs(a), i64_abs(b)))

# `cdiv` / `cmod` ON THE PAIR, UPSTREAM'S SPELLING (helpers.py:74-75)

def cdiv_i64.of(zero: Bool, neg: Bool, q: I64) -> I64:
  match zero:
    case True{}: i64_zero()
    case False{}: i64_neg(neg, q)

def cdiv_i64(+x: I64, +y: I64) -> I64:
  cdiv_i64.of(i64_is_zero(y), Bool.xor(i64_is_neg(x), i64_is_neg(y)),
    divmod_q(u64_divmod(i64_abs(x), i64_abs(y))))

def cmod_i64(+x: I64, +y: I64) -> I64:
  i64_sub(x, i64_mul(cdiv_i64(x, y), y))

def data64_hi(r: U32 & U32) -> U32:
  (hi, lo) = r
  hi

def data64_lo(r: U32 & U32) -> U32:
  (hi, lo) = r
  lo

def data64(x: I64) -> U32 & U32:
  match x:
    case I64{hi, lo}: (hi, lo)

def data64_le(x: I64) -> U32 & U32:
  match x:
    case I64{hi, lo}: (lo, hi)

def to_be32(+val: U32) -> U32:
  U32.or(U32.or(U32.shln(U32.and(val, 255), 24n), U32.shln(U32.and(U32.shrn(val, 8n), 255), 16n)),
    U32.or(U32.shln(U32.and(U32.shrn(val, 16n), 255), 8n), U32.and(U32.shrn(val, 24n), 255)))

def to_be64(val: I64) -> I64:
  match val:
    case I64{hi, lo}: I64{to_be32(lo), to_be32(hi)}

def bit_mask(w: Nat) -> U32:
  U32.sub(U32.shln(1, w), 1)

def getbits(value: U32, +start: Nat, end: Nat) -> U32:
  U32.and(U32.shrn(value, start), bit_mask(Nat.add(Nat.sub(end, start), 1n)))

# i2u -- `value if value >= 0 else (1 << bits) + value`
def i2u(neg: Bool, bits: Nat, value: U32) -> U32:
  match neg:
    case True{}: U32.add(U32.shln(1, bits), value)
    case False{}: value


type KV is Data:
  KV{k: String, v: U32}

def kv_key(kv: KV) -> String:
  match kv:
    case KV{k, v}: k

def kv_val(kv: KV) -> U32:
  match kv:
    case KV{k, v}: v

def kv_find.hit(same: Bool, kv: KV) -> Maybe<&1, U32>:
  match same:
    case True{}: Some{kv_val(kv)}
    case False{}: None{}

def kv_find.pick(found: Maybe<&1, U32>, same: Bool, kv: KV) -> Maybe<&1, U32>:
  match found:
    case Some{v}: Some{v}
    case None{}: kv_find.hit(same, kv)

def kv_find.go(l: List<&2, KV>, +k: String, found: Maybe<&1, U32>) -> Maybe<&1, U32>:
  match l:
    case Nil{}: found
    case +kv <> t: kv_find.go(t, k, kv_find.pick(found, String.eq(kv_key(kv), k), kv))

def kv_find(l: List<&2, KV>, k: String) -> Maybe<&1, U32>:
  kv_find.go(l, k, None{})

def kv_conflict.pick(found: Maybe<&1, U32>, kv: KV) -> Bool:
  match found:
    case None{}: False{}
    case Some{v}: U32.is_ne(v, kv_val(kv))

# a repeat of the SAME value is not a conflict; Python dedups the pair set first
def kv_conflict(seen: List<&2, KV>, +kv: KV) -> Bool:
  kv_conflict.pick(kv_find(seen, kv_key(kv)), kv)

# The flag rides in the accumulator, not beside the list, so the walk is one call
type Merged is Data:
  Merged{bad: Bool, seen: List<&2, KV>}

def merged_seen(m: Merged) -> List<&2, KV>:
  match m:
    case Merged{bad, seen}: seen

def merged_bad(m: Merged) -> Bool:
  match m:
    case Merged{bad, seen}: bad

def merged_of(bad: Bool, seen: List<&2, KV>) -> Merged:
  Merged{bad, seen}

def merge_dicts.add(conflict: Bool, kv: KV, +m: Merged) -> Merged:
  match conflict:
    case True{}: merged_of(True{}, merged_seen(m))
    case False{}: merged_of(merged_bad(m), List.append(&2, KV, merged_seen(m), [kv]))

def merge_dicts.go(l: List<&2, KV>, +m: Merged) -> Merged:
  match l:
    case Nil{}: m
    case +kv <> t:
      merge_dicts.go(t, merge_dicts.add(kv_conflict(merged_seen(m), kv), kv, m))

# None is Python's RuntimeError: a key carried two different values
def merge_dicts.pick(m: Merged) -> Maybe<&1, List<&2, KV>>:
  match m:
    case Merged{bad, seen}:
      match bad:
        case True{}: None{}
        case False{}: Some{seen}

def merge_dicts(ds: List<&2, List<&2, KV>>) -> Maybe<&1, List<&2, KV>>:
  match ds:
    case Nil{}: Some{Nil{}}
    case d0 <> r: merge_dicts.pick(merge_dicts.go(List.concat(&2, KV, r), merged_of(False{}, d0)))

# partition -- `for s in itr: (ret[0] if fxn(s) else ret[1]).append(s)`.

type Parted is Data:
  Parted{yes: List<&2, U32>, no: List<&2, U32>}

# binder order: p is field 1, keep is field 2
def part_put(p: Parted, keep: Bool, h: U32) -> Parted:
  match p:
    case Parted{yes, no}:
      match keep:
        case True{}: Parted{h <> yes, no}
        case False{}: Parted{yes, h <> no}

def part_test(sel: U32, x: U32) -> Bool:
  match sel:
    case 0: U32.is_gt(x, 0)
    case 1: U32.is_lt(x, 0)
    case 2: U32.is_zero(x)
    case 3: U32.is_even(x)
    case _: True{}

def part_go(xs: List<&2, U32>, +sel: U32, p: Parted) -> Parted:
  match xs:
    case Nil{}: p
    case +h <> t: part_go(t, sel, part_put(p, part_test(sel, h), h))

def part_out(p: Parted) -> List<&2, U32> & List<&2, U32>:
  match p:
    case Parted{yes, no}: (yes, no)

def part_yes(r: List<&2, U32> & List<&2, U32>) -> List<&2, U32>:
  (a, b) = r
  a

def part_no(r: List<&2, U32> & List<&2, U32>) -> List<&2, U32>:
  (a, b) = r
  b

def partition(sel: U32, itr: List<&2, U32>) -> List<&2, U32> & List<&2, U32>:
  part_out(part_go(itr, sel, Parted{Nil{}, Nil{}}))

def if_lazy(a, -A: Kind(a), b: Bool, t: Unit -> A, f: Unit -> A) -> A:
  match b:
    case True{}: t(Unit{})
    case False{}: f(Unit{})

def when_some(a, b, -A: Kind(a), -B: Kind(b), m: Maybe<a, A>, f: A -> B, d: B) -> B:
  match m:
    case Some{x}: f(x)
    case None{}: d


def unwrap_or(m: Maybe<&1, U32>, d: U32) -> U32:
  match m:
    case Some{v}: v
    case None{}: d

def get_single(xs: List<&2, U32>) -> Maybe<&1, U32>:
  match xs:
    case Nil{}: None{}
    case h <> t:
      match t:
        case Nil{}: Some{h}
        case _: None{}

# THE TABLE IS IN `.agents/slop/tables/helpers-2544.md` -- GlobalCounters -- `class GlobalCounters`, helpers.py:302

type Counters is Data:
  Counters{global_ops: U32, global_mem: U32, time_sum_s: F32, kernel_count: U32,
           mem_used: U32, mem_used_per_device: List<&2, Mupd>}

def GlobalCounters.init() -> Counters:
  Counters{0, 0, 0.0, 0, 0, Nil{}}

# `reset` (:310). `used` and `devs` ride through UNCHANGED on purpose; see the header.
def GlobalCounters.reset(c: Counters) -> Counters:
  match c:
    case Counters{ops, mem, t, k, used, devs}: Counters{0, 0, 0.0, 0, used, devs}

def GlobalCounters.bump_ops(c: Counters, d: U32) -> Counters:
  match c:
    case Counters{ops, mem, t, k, used, devs}: Counters{U32.add(ops, d), mem, t, k, used, devs}

def GlobalCounters.bump_mem(c: Counters, d: U32) -> Counters:
  match c:
    case Counters{ops, mem, t, k, used, devs}: Counters{ops, U32.add(mem, d), t, k, used, devs}

def GlobalCounters.bump_kernel(c: Counters) -> Counters:
  match c:
    case Counters{ops, mem, t, k, used, devs}: Counters{ops, mem, t, U32.add(k, 1), used, devs}

def GlobalCounters.bump_mem_used(c: Counters, d: U32) -> Counters:
  match c:
    case Counters{ops, mem, t, k, used, devs}: Counters{ops, mem, t, k, U32.add(used, d), devs}

type Mupd is Data:
  Mupd{dev: U32, n: U32}

def GlobalCounters.mupd_dev(m: Mupd) -> U32:
  match m:
    case Mupd{dev, n}: dev

def GlobalCounters.mupd_num(m: Mupd) -> U32:
  match m:
    case Mupd{dev, n}: n

def GlobalCounters.mupd_put.step(same: Bool, +e: Mupd, +dev: U32, +n: U32, out: List<&2, Mupd>) -> List<&2, Mupd>:
  List.append(&2, Mupd, out, [Bool.pick(Mupd, same, Mupd{dev, n}, e)])

# not found, so append; found, so the rebuilt list already holds the new value
def GlobalCounters.mupd_put.end(found: Bool, +dev: U32, n: U32, out: List<&2, Mupd>) -> List<&2, Mupd>:
  match found:
    case True{}: out
    case False{}: List.append(&2, Mupd, out, [Mupd{dev, n}])

def GlobalCounters.mupd_put.go(xs: List<&2, Mupd>, +dev: U32, +n: U32, found: Bool, out: List<&2, Mupd>) -> List<&2, Mupd>:
  match xs:
    case Nil{}: GlobalCounters.mupd_put.end(found, dev, n, out)
    case +e <> t: GlobalCounters.mupd_put.go(t, dev, n, Bool.or(found, U32.is_eq(GlobalCounters.mupd_dev(e), dev)),
      GlobalCounters.mupd_put.step(U32.is_eq(GlobalCounters.mupd_dev(e), dev), e, dev, n, out))

def GlobalCounters.mupd_put(dev: U32, n: U32, xs: List<&2, Mupd>) -> List<&2, Mupd>:
  GlobalCounters.mupd_put.go(xs, dev, n, False{}, Nil{})

def GlobalCounters.mupd_get.pick(found: U32, same: Bool, +e: Mupd) -> U32:
  match same:
    case True{}: GlobalCounters.mupd_num(e)
    case False{}: found

def GlobalCounters.mupd_get.go(xs: List<&2, Mupd>, +dev: U32, found: U32) -> U32:
  match xs:
    case Nil{}: found
    case +e <> t: GlobalCounters.mupd_get.go(t, dev, GlobalCounters.mupd_get.pick(found, U32.is_eq(GlobalCounters.mupd_dev(e), dev), e))

def GlobalCounters.mupd_get(dev: U32, xs: List<&2, Mupd>) -> U32:
  GlobalCounters.mupd_get.go(xs, dev, 0)

def GlobalCounters.mem_used_add(c: Counters, +dev: U32, +d: U32) -> Counters:
  match c:
    case Counters{ops, mem, t, k, used, +devs}:
      Counters{ops, mem, t, k, used,
        GlobalCounters.mupd_put(dev, U32.add(GlobalCounters.mupd_get(dev, devs), d), devs)}


def Timing.now() -> IO(Nat):
  IO.now()

def Timing.report.text(prefix: String, st: Nat, en: Nat) -> String:
  String.append(String.append(prefix,
    pad_left(f32_fixed(F32.div(U32.to_f32(U32.from_nat(Nat.sub(en, st))), 1000000.0), 2n), 6)), " ms")

def Timing.report.go(enabled: Bool, s: String) -> IO(Unit):
  match enabled:
    case True{}: IO.print(s)
    case False{}: IO.pure(Unit, Unit{})

def Timing.report(enabled: Bool, prefix: String, st: Nat, en: Nat) -> IO(Unit):
  Timing.report.go(enabled, Timing.report.text(prefix, st, en))

# trange -- `def trange(n:int, kwargs) -> tqdm[int]`, helpers.py:619

type Tqdm is Data:
  Tqdm{t: U32, seq: List<&2, Nat>}

def trange(+n: U32) -> Tqdm:
  Tqdm{n, List.range(U32.to_nat(n))}


def lines.done(f: File, value: String) -> IO(List<&2, String>):
  IO.bind(Unit, List<&2, String>, File.close(f),
    u => IO.pure(List<&2, String>, String.lines(value)))

def lines.close(f: File) -> IO(List<&2, String>):
  IO.bind(Unit, List<&2, String>, File.close(f), u => IO.pure(List<&2, String>, Nil{}))

def lines.split(r: File & Result<&1, &1, U32 & String, String>) -> IO(List<&2, String>):
  match r:
    case (f, Done{value}): lines.done(f, value)
    case (f, Fail{error}): lines.close(f)

def lines.read(f: File, max: U32) -> IO(List<&2, String>):
  IO.bind(File & Result<&1, &1, U32 & String, String>, List<&2, String>,
    File.read(f, max), r => lines.split(r))

def lines.go(r: Result<&1, &1, U32 & String, File>) -> IO(List<&2, String>):
  match r:
    case Done{value}: lines.read(value, 33554432)
    case Fail{error}: IO.pure(List<&2, String>, Nil{})

def lines(path: String) -> IO(List<&2, String>):
  IO.bind(Result<&1, &1, U32 & String, File>, List<&2, String>,
    File.open(path, "r"), r => lines.go(r))

def printable.go(got: Maybe<&2, String>) -> String:
  match got:
    case Some{s}: String.trim(s)
    case None{}: "<missing>"

def printable.pick(line: U32, ls: IO(List<&2, String>)) -> IO(String):
  do IO<String>:
    got : List<&2, String> <- ls
    return printable.go(List.get(&2, String, got, Nat.sub(U32.to_nat(line), 1n)))

def printable(path: String, line: U32) -> IO(String):
  printable.pick(line, lines(path))

# `Target` -- tinygrad/helpers.py:197-220. the dev target, and upstream puts IT HERE.

type Target is Data:
  Target{device: String, renderer: String, arch: String, iface: String, indices: String, props: String}

def Target.arch(+t: Target) -> String:
  match t:
    case Target{device, renderer, arch, iface, indices, props}: arch

def Target.device(+t: Target) -> String:
  match t:
    case Target{device, renderer, arch, iface, indices, props}: device

def Target.renderer(+t: Target) -> String:
  match t:
    case Target{device, renderer, arch, iface, indices, props}: renderer

def Target.iface(+t: Target) -> String:
  match t:
    case Target{device, renderer, arch, iface, indices, props}: iface

def Target.indices(+t: Target) -> String:
  match t:
    case Target{device, renderer, arch, iface, indices, props}: indices

# `props` -- the FOURTH field of the device half (`helpers.py:216-219`). It is `""` for every DEV
def Target.props(+t: Target) -> String:
  match t:
    case Target{device, renderer, arch, iface, indices, props}: props

# `Target.parse` -- tinygrad/helpers.py:212-220. THE DEV STRING PARSER.
def Target.PLUS() -> Char: Char.from_u32(43)
def Target.COLON() -> Char: Char.from_u32(58)
def Target.SEMI() -> Char: Char.from_u32(59)

# `Target()` -- the dataclass's all-defaults instance (helpers.py:203-210),
def Target.of() -> Target: Target{"", "", "", "", "", ""}

def Target.colon_go(cs: List<&2, Char>, +at: Nat, acc: Nat) -> Nat:
  match cs:
    case Nil{}: acc
    case h <> t: Target.colon_go(t, Nat.add(at, 1n),
      Bool.pick(Nat, Char.is_eq(h, Target.COLON()), Nat.add(at, 1n), acc))

def Target.parse_fields(+ds: List<&2, String>, too_many: Bool, iface: String, indices: String) -> Maybe<&2, Target>:
  match too_many:
    case True{}: None{}
    case False{}:
      d0 : String = Maybe.default(&2, String, List.get(&2, String, ds, 0n), "")
      d1 : String = Maybe.default(&2, String, List.get(&2, String, ds, 1n), "")
      d2 : String = Maybe.default(&2, String, List.get(&2, String, ds, 2n), "")
      d3 : String = Maybe.default(&2, String, List.get(&2, String, ds, 3n), "")
      Some{Target{String.to_upper(d0), String.to_upper(d1), d2, iface, indices, d3}}

def Target.parse_device(s: String, iface: String, indices: String) -> Maybe<&2, Target>:
  +ds : List<&2, String> = String.split(s, Target.COLON())
  dn : Nat = List.length(&2, String, ds)
  Target.parse_fields(ds, Nat.is_gt(dn, 4n), iface, indices)

def Target.parse_halves(+parts: List<&2, String>, +two: Bool) -> Maybe<&2, Target>:
  +w0 : String = Maybe.default(&2, String, List.get(&2, String, parts, 0n), "")
  w1 : String = Maybe.default(&2, String, List.get(&2, String, parts, 1n), "")
  +left : String = Bool.pick(String, two, w0, "")
  right : String = Bool.pick(String, two, w1, w0)
  # the interface half, cut at its LAST ':'
  +at : Nat = Target.colon_go(String.to_list(left), 0n, 0n)
  iface : String = Bool.pick(String, Nat.is_eq(at, 0n), left, String.take(left, Nat.sub(at, 1n)))
  indices : String = Bool.pick(String, Nat.is_eq(at, 0n), "", String.drop(left, at))
  Target.parse_device(right, iface, indices)

def Target.parse_split(parts: List<&2, String>, too_many: Bool, two: Bool) -> Maybe<&2, Target>:
  match too_many:
    case True{}: None{}
    case False{}: Target.parse_halves(parts, two)

def Target.parse(s: String) -> Maybe<&2, Target>:
  +parts : List<&2, String> = String.split(s, Target.PLUS())
  +n : Nat = List.length(&2, String, parts)
  Target.parse_split(parts, Nat.is_gt(n, 2n), Nat.is_eq(n, 2n))

# `Target.parse_list` -- `_DEV.value`'s setter (helpers.py:218), which is
def Target.parse_list_ok(m: Maybe<&2, Target>) -> Bool:
  match m:
    case Some{t}: True{}
    case None{}: False{}

def Target.parse_list_val(m: Maybe<&2, Target>) -> Target:
  match m:
    case Some{t}: t
    case None{}: Target.of()

def Target.parse_list_go(cs: List<&2, String>, +acc: List<&2, Target>, ok: Bool) ->
  (Bool & List<&2, Target>):
  match cs:
    case Nil{}: (ok, acc)
    case h <> t:
      +m : Maybe<&2, Target> = Target.parse(h)
      Target.parse_list_go(t, List.append(&2, Target, acc, [Target.parse_list_val(m)]),
        Bool.and(ok, Target.parse_list_ok(m)))

def Target.parse_list_of(p: (Bool & List<&2, Target>)) -> Maybe<&2, List<&2, Target>>:
  (ok, ts) = p
  Bool.pick(Maybe<&2, List<&2, Target>>, ok, Some{ts}, None{})

def Target.parse_list(s: String) -> Maybe<&2, List<&2, Target>>:
  Target.parse_list_of(Target.parse_list_go(String.split(s, Target.SEMI()), Nil{}, True{}))

# `Target.select` -- `_DEV.target(dev)` (helpers.py:216-218). THE PRECEDENCE
def Target.select_go(ts: List<&2, Target>, +dev: String) -> Maybe<&2, Target>:
  match ts:
    case Nil{}: None{}
    case +t <> rest:
      Bool.pick(Maybe<&2, Target>,
        Bool.or(String.is_empty(Target.device(t)), String.eq(Target.device(t), dev)),
        Some{t}, Target.select_go(rest, dev))

def Target.select_of(m: Maybe<&2, Target>, +dev: String) -> Target:
  match m:
    case Some{+t}: Target{dev, Target.renderer(t), Target.arch(t), Target.iface(t), Target.indices(t),
      Target.props(t)}
    case None{}: Target{dev, "", "", "", "", ""}

def Target.select(+ts: List<&2, Target>, +dev: String) -> Target:
  Target.select_of(Target.select_go(ts, dev), dev)

# `Target.replacedefault` (helpers.py:229): a field that is EMPTY takes the
def Target.replacedefault(+t: Target, dev: String, ren: String, arch: String, iface: String, idx: String,
  props: String) -> Target:
  Target{Bool.pick(String, String.is_empty(Target.device(t)), dev, Target.device(t)),
    Bool.pick(String, String.is_empty(Target.renderer(t)), ren, Target.renderer(t)),
    Bool.pick(String, String.is_empty(Target.arch(t)), arch, Target.arch(t)),
    Bool.pick(String, String.is_empty(Target.iface(t)), iface, Target.iface(t)),
    Bool.pick(String, String.is_empty(Target.indices(t)), idx, Target.indices(t)),
    Bool.pick(String, String.is_empty(Target.props(t)), props, Target.props(t))}
