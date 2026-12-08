#   tinygrad/runtime/ops_python.py:186 `supported_dtypes`  LANES  PORTED  `lanes`, `lanes_sorted`

import ../helpers.bend as H


def is_lane(+dt: String) -> Bool:
  Bool.or(String.eq(dt, "i32"), String.eq(dt, "u32"))

def lanes(+dt: String) -> Bool:
  Bool.or(is_lane(dt), Bool.or(String.eq(dt, "f32"), String.eq(dt, "bool")))

# the three names wire_dtype emits WITHOUT a lane check, :100.
def lane_free(+dt: String) -> Bool:
  Bool.or(String.eq(dt, "void"), Bool.or(String.eq(dt, "weakint"),
                                         String.eq(dt, "weakfloat")))

def LANES_SORTED() -> String: "dtypes.bool dtypes.f32 dtypes.i32 dtypes.u32"

type Res is Data:
  Res{ok: Bool, s: String}

def wire_dtype(+dt: String, op: String) -> Res:
  Bool.pick(Res, Bool.or(lanes(dt), lane_free(dt)), Res{True{}, dt},
    Res{False{}, String.concat([
      "BEND v1 has no lane for dtypes.", dt, " (on ", op, "); it has ",
      LANES_SORTED()])})


type N is Data:
  N{op: String, dt: String, sz: U32, numel: U32, addr: String, arg: String,
    isint: Bool, srcs: List<&2, U32>, ndim: U32, last: U32, shape: String}

def N.ndim(n: N) -> U32:
  match n:
    case N{op, dt, sz, numel, addr, arg, isint, srcs, ndim, last, shape}: ndim

def N.last(n: N) -> U32:
  match n:
    case N{op, dt, sz, numel, addr, arg, isint, srcs, ndim, last, shape}: last

def N.op(n: N) -> String:
  match n:
    case N{op, dt, sz, numel, addr, arg, isint, srcs, ndim, last, shape}: op

def N.dt(n: N) -> String:
  match n:
    case N{op, dt, sz, numel, addr, arg, isint, srcs, ndim, last, shape}: dt

def N.sz(n: N) -> U32:
  match n:
    case N{op, dt, sz, numel, addr, arg, isint, srcs, ndim, last, shape}: sz

def N.numel(n: N) -> U32:
  match n:
    case N{op, dt, sz, numel, addr, arg, isint, srcs, ndim, last, shape}: numel

def N.addr(n: N) -> String:
  match n:
    case N{op, dt, sz, numel, addr, arg, isint, srcs, ndim, last, shape}: addr

def N.arg(n: N) -> String:
  match n:
    case N{op, dt, sz, numel, addr, arg, isint, srcs, ndim, last, shape}: arg

def N.isint(n: N) -> Bool:
  match n:
    case N{op, dt, sz, numel, addr, arg, isint, srcs, ndim, last, shape}: isint

def N.srcs(n: N) -> List<&2, U32>:
  match n:
    case N{op, dt, sz, numel, addr, arg, isint, srcs, ndim, last, shape}: srcs

def N.shape(n: N) -> String:
  match n:
    case N{op, dt, sz, numel, addr, arg, isint, srcs, ndim, last, shape}: shape

def wire_width(n: N) -> U32: N.numel(n)

def N.bottom() -> N: N{"-", "-", 0, 1, "-", "", False{}, Nil{}, 0, 0, ""}

def Ns.at(+us: List<&2, N>, +i: U32) -> N:
  Maybe.default(&2, N, List.get(&2, N, us, U32.to_nat(U32.sub(i, 1))), N.bottom())

# `self.src[i]`, with 0 for the IndexError Python raises on a short tuple.
def Ns.src(+us: List<&2, N>, +i: U32, k: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, N.srcs(Ns.at(us, i)), U32.to_nat(k)), 0)

# `self.src[0]` -- the one ops_bend.py writes most (:116, :124).
def Ns.src0(+us: List<&2, N>, i: U32) -> U32: Ns.src(us, i, 0)

def Ns.n(+us: List<&2, N>) -> U32:
  U32.from_nat(List.length(&2, N, us))


def is_image_shape(ndim: U32, last: U32) -> Bool:
  Bool.and(U32.is_eq(ndim, 3), U32.is_eq(last, 4))

def kind.of(+op: String) -> U32:
  Bool.pick(U32, String.eq(op, "BUFFER"), 1,
    Bool.pick(U32, String.eq(op, "PARAM"), 2,
      Bool.pick(U32, String.eq(op, "CONST"), 3,
        Bool.pick(U32, String.eq(op, "SPECIAL"), 4,
          Bool.pick(U32, Bool.or(String.eq(op, "INDEX"), String.eq(op, "SHRINK")), 5,
            Bool.pick(U32, Bool.or(String.eq(op, "LOAD"), String.eq(op, "STORE")), 6, 0))))))

# ops_bend.py:112-113 says "There is no `l` PARAM in practice -- ops_python gives
def letter.of(+addr: String) -> U32:
  Bool.pick(U32, String.eq(addr, "ALU"), 0,
    Bool.pick(U32, String.eq(addr, "GLOBAL"), 1,
      Bool.pick(U32, String.eq(addr, "REG"), 2, 3)))

def letter_str(+k: U32) -> String:
  Bool.pick(String, U32.is_eq(k, 0), "a",
    Bool.pick(String, U32.is_eq(k, 1), "g", Bool.pick(String, U32.is_eq(k, 2), "r", "?")))

# :114 `f"k:buffer:{u.max_numel()*u.dtype.itemsize}"`.
def buf_arg(+n: N) -> String:
  "k:buffer:" ++ U32.show(U32.mul(wire_width(n), N.sz(n)))

# :117 `f"k:param:{u.max_numel()*u.dtype.itemsize}:{letter}"`.
def param_arg(+n: N) -> String:
  "k:param:" ++ U32.show(U32.mul(wire_width(n), N.sz(n))) ++ ":" ++ letter_str(letter.of(N.addr(n)))

def const_arg(+n: N) -> String:
  Bool.pick(String, N.isint(n), "c:" ++ N.arg(n), "f:" ++ N.arg(n))

# :119 `f"k:sp:{u.arg}"`.
def special_arg(+n: N) -> String: "k:sp:" ++ N.arg(n)

# :125-127, read off `s = u.src[0]`.
def idx_is_alu(+s: N) -> Bool: String.eq(N.addr(s), "ALU")
def idx_is_bitcast(+s: N) -> Bool: String.eq(N.op(s), "BITCAST")

def idx_scale(+us: List<&2, N>, +i: U32) -> U32:
  U32.div(N.sz(Ns.at(us, Ns.src0(us, i))), N.sz(Ns.at(us, Ns.src0(us, Ns.src0(us, i)))))

# :126 the refusal, verbatim except for the shape repr the seam supplies.
def idx_image_msg(+s: N) -> String:
  "BEND v1 has no image addressing for INDEX over " ++ N.shape(s)

# the whole INDEX/SHRINK arm :123-128.
def idx_arg(+us: List<&2, N>, +i: U32) -> Res:
  Bool.pick(Res, idx_is_alu(Ns.at(us, Ns.src0(us, i))), Res{True{}, "k:idx:0"},
    Bool.pick(Res, is_image_shape(N.ndim(Ns.at(us, Ns.src0(us, i))),
                                  N.last(Ns.at(us, Ns.src0(us, i)))),
      Res{False{}, idx_image_msg(Ns.at(us, Ns.src0(us, i)))},
      Bool.pick(Res, idx_is_bitcast(Ns.at(us, Ns.src0(us, i))),
        Res{True{}, "k:idx:" ++ U32.show(idx_scale(us, i))}, Res{True{}, "-"})))

# :130 `return "-" if (n := wire_width(u)) == 1 else f"k:vec:{n}"`.
def vec_arg(+n: U32) -> String:
  Bool.pick(String, U32.is_eq(n, 1), "-", "k:vec:" ++ U32.show(n))

# `wire_arg(u)` :110-131, arm by arm, IN PYTHON'S ORDER.
def wire_arg(+us: List<&2, N>, +i: U32) -> Res:
  Bool.pick(Res, U32.is_eq(kind.of(N.op(Ns.at(us, i))), 1), Res{True{}, buf_arg(Ns.at(us, i))},
    Bool.pick(Res, U32.is_eq(kind.of(N.op(Ns.at(us, i))), 2), Res{True{}, param_arg(Ns.at(us, i))},
      Bool.pick(Res, U32.is_eq(kind.of(N.op(Ns.at(us, i))), 3), Res{True{}, const_arg(Ns.at(us, i))},
        Bool.pick(Res, U32.is_eq(kind.of(N.op(Ns.at(us, i))), 4), Res{True{}, special_arg(Ns.at(us, i))},
          Bool.pick(Res, U32.is_eq(kind.of(N.op(Ns.at(us, i))), 5), idx_arg(us, i),
            Bool.pick(Res, U32.is_eq(kind.of(N.op(Ns.at(us, i))), 6),
              Res{True{}, vec_arg(wire_width(Ns.at(us, i)))}, Res{True{}, "-"}))))))


def is_buf(+arg: String) -> Bool:
  Bool.and(String.starts_with(arg, "k:param:"),
    Bool.or(String.ends_with(arg, ":g"), String.ends_with(arg, ":l")))

def field2(+arg: String) -> String:
  Maybe.default(&2, String, List.get(&2, String, String.split(arg, ':'), 2n), "")

def buf_extent(arg: String) -> U32: Maybe.default(&2, U32, U32.read(field2(arg)), 0)

def Res.s(r: Res) -> String:
  match r:
    case Res{ok, s}: s

def Res.ok(r: Res) -> Bool:
  match r:
    case Res{ok, s}: ok

def Ns.binds_buffer(us: List<&2, N>, i: U32) -> Bool: is_buf(Res.s(wire_arg(us, i)))

def count_bufs(+us: List<&2, N>, +rest: List<&2, N>, +i: U32, +acc: U32) -> U32:
  match rest:
    case Nil{}:
      acc
    case n <> t:
      count_bufs(us, t, U32.add(i, 1),
        U32.add(acc, Bool.to_u32(Ns.binds_buffer(us, i))))

def src_text.go(+xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case x <> t: src_text.go(t, List.append(&2, String, [U32.show(x)], acc))

def src_text(+xs: List<&2, U32>) -> String:
  String.join(src_text.go(xs, Nil{}), " ")

def notin_msg(+us: List<&2, N>, i: U32, s: U32) -> String:
  N.op(Ns.at(us, i)) ++ " reads " ++ N.op(Ns.at(us, s))
  ++ ", which is not in the uop list"

def order_msg(+us: List<&2, N>, i: U32, +s: U32, i0: U32) -> String:
  N.op(Ns.at(us, i)) ++ " at " ++ U32.show(i0) ++ " reads " ++ N.op(Ns.at(us, s))
  ++ " at " ++ U32.show(s) ++ ": not post-order"

# :143 over one node's srcs. `ok=False` is the not-post-order refusal.
def check_srcs(+us: List<&2, N>, +i: U32, +xs: List<&2, U32>, +i0: U32) -> Res:
  match xs:
    case Nil{}: Res{True{}, ""}
    case s <> t:
      Bool.pick(Res, Bool.or(U32.is_eq(s, 0), U32.is_gt(s, Ns.n(us))),
        Res{False{}, notin_msg(us, i, s)},
        Bool.pick(Res, U32.is_ge(s, i), Res{False{}, order_msg(us, i, s, i0)},
          check_srcs(us, i, t, i0)))

def rstrip1(+s: String) -> String:
  Bool.pick(String, String.ends_with(s, " "),
    String.take(s, Nat.sub(String.length(s), 1n)), s)

def line_text(+us: List<&2, N>, +i: U32) -> Res:
  Bool.pick(Res, Res.ok(wire_dtype(N.dt(Ns.at(us, i)), N.op(Ns.at(us, i)))),
    Bool.pick(Res, Res.ok(wire_arg(us, i)),
      Res{True{}, rstrip1(String.concat([U32.show(i), ": ", N.op(Ns.at(us, i)),
        " ", Res.s(wire_dtype(N.dt(Ns.at(us, i)), N.op(Ns.at(us, i)))), " ",
        Res.s(wire_arg(us, i)), " ", src_text(N.srcs(Ns.at(us, i)))]))},
      Res{False{}, Res.s(wire_arg(us, i))}),
    wire_dtype(N.dt(Ns.at(us, i)), N.op(Ns.at(us, i))))

def header(+us: List<&2, N>) -> String:
  String.concat(["bendexec1 ", U32.show(Ns.n(us)), " ",
    U32.show(count_bufs(us, us, 1, 0))])

def line_of(+us: List<&2, N>, +i: U32) -> String: Res.s(line_text(us, i))

def lines.go(+us: List<&2, N>, +rest: List<&2, N>, +i: U32,
             +acc: List<&2, String>) -> Res:
  match rest:
    case Nil{}: Res{True{}, String.join(acc, "\n") ++ "\n"}
    case n <> t:
      Bool.pick(Res, Res.ok(check_srcs(us, i, N.srcs(n), U32.sub(i, 1))),
        Bool.pick(Res, Res.ok(line_text(us, i)),
          lines.go(us, t, U32.add(i, 1),
            List.append(&2, String, acc, [line_of(us, i)])),
          line_text(us, i)),
        check_srcs(us, i, N.srcs(n), U32.sub(i, 1)))

def encode(+us: List<&2, N>) -> Res:
  lines.go(us, us, 1, [header(us)])


type Line is Data:
  Line{op: String, dt: String, arg: String, srcs: List<&2, U32>}

def Line.of(op: String, dt: String, arg: String, srcs: List<&2, U32>) -> Line:
  Line{op, dt, arg, srcs}

def Line.op(l: Line) -> String:
  match l:
    case Line{op, dt, arg, srcs}: op

def Line.dt(l: Line) -> String:
  match l:
    case Line{op, dt, arg, srcs}: dt

def Line.arg(l: Line) -> String:
  match l:
    case Line{op, dt, arg, srcs}: arg

def Line.srcs(l: Line) -> List<&2, U32>:
  match l:
    case Line{op, dt, arg, srcs}: srcs

type Pkt is Data:
  Pkt{ok: Bool, msg: String, nbufs: U32, lines: List<&2, Line>}

def Pkt.of(ok: Bool, msg: String, nbufs: U32, lines: List<&2, Line>) -> Pkt:
  Pkt{ok, msg, nbufs, lines}

def Pkt.ok(p: Pkt) -> Bool:
  match p:
    case Pkt{ok, msg, nbufs, lines}: ok

def Pkt.msg(p: Pkt) -> String:
  match p:
    case Pkt{ok, msg, nbufs, lines}: msg

def Pkt.nbufs(p: Pkt) -> U32:
  match p:
    case Pkt{ok, msg, nbufs, lines}: nbufs

def Pkt.lines(p: Pkt) -> List<&2, Line>:
  match p:
    case Pkt{ok, msg, nbufs, lines}: lines

def fld0(xs: List<&2, String>) -> String:
  Maybe.default(&2, String, List.get(&2, String, xs, 0n), "")

def fld1(xs: List<&2, String>) -> String:
  Maybe.default(&2, String, List.get(&2, String, xs, 1n), "")

def fld2(xs: List<&2, String>) -> String:
  Maybe.default(&2, String, List.get(&2, String, xs, 2n), "")

def fld3(xs: List<&2, String>) -> String:
  Maybe.default(&2, String, List.get(&2, String, xs, 3n), "")

def take_nat(+xs: List<&2, String>, n: Nat) -> List<&2, String>:
  match xs n:
    case Nil{} _:
      Nil{}
    case _ <> _ 0n:
      Nil{}
    case Nil{} 1n+np:
      Nil{}
    case h <> t 1n+np:
      List.append(&2, String, [h], take_nat(t, np))

# `body[:int(nuops)]` :187, and `raw` -- the first line, :183.
def take1(+xs: List<&2, String>) -> List<&2, String>: take_nat(xs, 1n)

def drop_final.go(+rest: List<&2, String>, +prev: String, +acc: List<&2, String>) ->
  List<&2, String>:
  match rest:
    case Nil{}:
      acc
    case h <> t:
      drop_final.go(t, h, List.append(&2, String, acc, [prev]))

def drop_final(xs: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}:
      Nil{}
    case h <> t:
      drop_final.go(t, h, Nil{})
def norm2.go(xs: List<&1, String>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}:
      List.reverse(&2, String, acc)
    case h <> t:
      norm2.go(t, List.append(&2, String, acc, [h]))

def norm2(xs: List<&1, String>) -> List<&2, String>:
  norm2.go(xs, Nil{})

def NLCH() -> Char: Maybe.default(&2, Char, String.get("\n", 0n), ' ')

# the packet with a newline (ops_bend.py:145) and `String.split` KEEPS the empty
def split_lines(text: String) -> List<&2, String>:
  drop_final(String.split(text, NLCH()))

def split_all(s: String) -> List<&2, String>: String.split(s, NLCH())

def map_dec.go(xs: List<&2, String>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}:
      acc
    case h <> t:
      map_dec.go(t, List.append(&2, U32, acc,
        [Maybe.default(&2, U32, U32.read(h), 0)]))

def map_dec(xs: List<&2, String>) -> List<&2, U32>: map_dec.go(xs, Nil{})

def dec(s: String) -> U32: Maybe.default(&2, U32, U32.read(s), 0)

def header_only(s: String) -> List<&2, String>: String.split(String.join(take1(split_all(s)), ""), ' ')

def drop_rest(+xs: List<&2, U32>, n: Nat, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs n:
    case Nil{} _:
      acc
    case h <> t 0n:
      drop_rest(t, 0n, List.append(&2, U32, acc, [h]))
    case _ <> t 1n+p:
      drop_rest(t, p, acc)

def drop_nat(xs: List<&2, U32>, n: Nat) -> List<&2, U32>: drop_rest(xs, n, Nil{})

def drop4(xs: List<&2, U32>) -> List<&2, U32>: drop_nat(xs, 4n)

def words(s: String) -> List<&2, String>: String.split(s, ' ')

def one_line.of(+ws: List<&2, String>) -> Line:
  Line.of(fld1(ws), fld2(ws), fld3(ws), drop4(map_dec(ws)))

def one_line(s: String) -> Line: one_line.of(words(s))

def parse_body(+body: List<&2, String>, n: Nat, +acc: List<&2, Line>) -> List<&2, Line>:
  match body:
    case Nil{}:
      List.reverse(&2, Line, acc)
    case h <> t:
      parse_body(t, Nat.sub(n, 1n), List.append(&2, Line, [one_line(h)], acc))

def first_line(+src: String) -> String: String.join(take1(split_all(src)), "")

def bad_head(head: String) -> String:
  "BEND packet must start with bendexec1, got '" ++ head ++ "'"

def parse_bad(+src: String) -> Pkt:
  Pkt.of(False{}, bad_head(first_line(src)), 0, Nil{})

def drop_head(xs: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}:
      Nil{}
    case _ <> t:
      t

def body_of(+src: String) -> List<&2, String>:
  take_nat(drop_head(split_lines(src)), U32.to_nat(dec(fld1(header_only(src)))))

def parse_ok(+src: String) -> Pkt:
  Pkt.of(True{}, "", dec(fld2(header_only(src))),
    parse_body(body_of(src), U32.to_nat(dec(fld1(header_only(src)))), Nil{}))

def parse(+src: String) -> Pkt:
  Bool.pick(Pkt, String.starts_with(first_line(src), "bendexec1 "),
    parse_ok(src), parse_bad(src))


type Prog is Data:
  Prog{ok: Bool, msg: String, nbufs: U32, in_bufs: List<&2, U32>,
       out_bufs: List<&2, U32>, us: List<&2, N>}

def Prog.of(ok: Bool, msg: String, nbufs: U32, in_bufs: List<&2, U32>,
            out_bufs: List<&2, U32>, us: List<&2, N>) -> Prog:
  Prog{ok, msg, nbufs, in_bufs, out_bufs, us}

def Prog.ok(p: Prog) -> Bool:
  match p:
    case Prog{ok, msg, nbufs, in_bufs, out_bufs, us}: ok

def Prog.msg(p: Prog) -> String:
  match p:
    case Prog{ok, msg, nbufs, in_bufs, out_bufs, us}: msg

def Prog.nbufs(p: Prog) -> U32:
  match p:
    case Prog{ok, msg, nbufs, in_bufs, out_bufs, us}: nbufs

def Prog.in_bufs(p: Prog) -> List<&2, U32>:
  match p:
    case Prog{ok, msg, nbufs, in_bufs, out_bufs, us}: in_bufs

def Prog.out_bufs(p: Prog) -> List<&2, U32>:
  match p:
    case Prog{ok, msg, nbufs, in_bufs, out_bufs, us}: out_bufs

def Prog.us(p: Prog) -> List<&2, N>:
  match p:
    case Prog{ok, msg, nbufs, in_bufs, out_bufs, us}: us

# PACKET.in is `Prog.src` and nothing else.
def Prog.src(p: Prog) -> String: Res.s(encode(Prog.us(p)))

def ls_at(+ls: List<&2, Line>, i: Nat) -> Line:
  Maybe.default(&2, Line, List.get(&2, Line, ls, i), Line.of("-", "-", "-", Nil{}))

def src_head(xs: List<&2, U32>) -> U32:
  match xs:
    case h <> _:
      h
    case Nil{}:
      0

def ls_src0(+ls: List<&2, Line>, i: Nat) -> Nat:
  U32.to_nat(src_head(Line.srcs(ls_at(ls, i))))

# :208 `while self.uops[b].op in {"INDEX", "SHRINK", "BITCAST", "AFTER", "STACK"}`
def chain5(op: String) -> Bool: String.eq(op, "STACK")

def is_chain(+op: String) -> Bool:
  Bool.or(String.eq(op, "INDEX"),
    Bool.or(String.eq(op, "SHRINK"),
      Bool.or(String.eq(op, "BITCAST"),
        Bool.or(String.eq(op, "AFTER"), chain5(op)))))

def bases.go(+ls: List<&2, Line>, +j: U32, +last: U32, +acc: List<&2, U32>, +c: Bool) -> List<&2, U32>:
  match ls:
    case Nil{}:
      List.reverse(&2, U32, acc)
    case h <> t:
      bases.go(t, U32.add(j, 1), Bool.pick(U32, c, U32.add(j, 1), last),
        List.append(&2, U32, acc, [Bool.pick(U32, c, last, j)]),
        is_chain(Line.op(h)))

# feeds it `u.src[0]-1` -- CPython's `b = u.srcs[0]-1` (ops_bend.py:207) -- so the
def bases.of(+ls: List<&2, Line>) -> List<&2, U32>:
  bases.go(ls, 0, 0, Nil{}, is_chain(Line.op(ls_at(ls, 0n))))

# one entry per line, `base[j]` for the j-th.
def bases(+ls: List<&2, Line>) -> List<&2, U32>: bases.of(ls)

def base_at(+bs: List<&2, U32>, j: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, bs, U32.to_nat(j)), 0)

def chase.at(+ls: List<&2, Line>, +b: Nat) -> Nat:
  Bool.pick(Nat, Bool.not(is_chain(Line.op(ls_at(ls, b)))), b,
    Nat.sub(ls_src0(ls, b), 1n))

def chase.go(+fuel: Nat, +ls: List<&2, Line>, +b: Nat, +go_: Bool) -> Nat:
  match fuel:
    case 0n:
      b
    case 1n+p:
      Bool.pick(Nat, Bool.not(go_), b, chase.go(p, ls, chase.at(ls, b),
        is_chain(Line.op(ls_at(ls, chase.at(ls, b))))))

def chase_len(ls: List<&2, Line>) -> Nat:
  Nat.add(List.length(&2, Line, ls), 1n)

def chase(+ls: List<&2, Line>, +b: Nat) -> Nat:
  chase.go(chase_len(ls), ls, b, is_chain(Line.op(ls_at(ls, b))))

def store_base.of(+ls: List<&2, Line>, i: Nat) -> U32:
  U32.from_nat(chase(ls, Nat.sub(ls_src0(ls, i), 1n)))

# :209 `sum(is_buf(x.arg) for x in self.uops[:b])`
def bufs_before(n: Nat, +p: U32, +ls: List<&2, Line>, +acc: U32) -> U32:
  match n:
    case 1n+q:
      bufs_before(q, U32.sub(p, 1), ls,
        U32.add(acc, Bool.to_u32(is_buf(Line.arg(ls_at(ls, U32.to_nat(U32.sub(p, 1))))))))
    case 0n:
      acc

def bufs_before.of(ls: List<&2, Line>, +b: U32) -> U32:
  bufs_before(U32.to_nat(b), b, ls, 0)

def in_bufs.put(+ls: List<&2, Line>, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, is_buf(Line.arg(ls_at(ls, 0n))),
    List.append(&2, U32, acc, [buf_extent(Line.arg(ls_at(ls, 0n)))]), acc)

def in_bufs.go(+ls: List<&2, Line>, +acc: List<&2, U32>) -> List<&2, U32>:
  match ls:
    case Nil{}:
      acc
    case h <> t:
      in_bufs.go(t, in_bufs.put(ls, acc))

def in_bufs.of(+ls: List<&2, Line>) -> List<&2, U32>: in_bufs.go(ls, Nil{})

def in_bufs(+ls: List<&2, Line>) -> List<&2, U32>: in_bufs.of(ls)

def ls_nat(j: U32) -> Nat: U32.to_nat(j)

def is_store(op: String) -> Bool: String.eq(op, "STORE")

def hit_arg(+ls: List<&2, Line>, +j: U32) -> Bool:
  is_buf(Line.arg(ls_at(ls, ls_nat(store_base.of(ls, ls_nat(j))))))

def hit_idx(+ls: List<&2, Line>, +j: U32) -> U32:
  bufs_before.of(ls, store_base.of(ls, ls_nat(j)))

# :205 `if u.op != "STORE": continue`, and :209's `if is_buf(...)`.
def hit(+ls: List<&2, Line>, +h: Line, +j: U32) -> Bool:
  Bool.and(is_store(Line.op(h)), hit_arg(ls, j))

def add_hit(+ls: List<&2, Line>, +h: Line, +j: U32,
            +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, hit(ls, h, j),
    List.append(&2, U32, acc, [hit_idx(ls, j)]), acc)

def out_go(+ls: List<&2, Line>, +rest: List<&2, Line>,
           +j: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match rest:
    case Nil{}:
      acc
    case h <> t:
      out_go(ls, t, U32.add(j, 1), add_hit(ls, h, j, acc))

def out_bufs(+ls: List<&2, Line>) -> List<&2, U32>:
  H.dedup_u32(out_go(ls, ls, 0, Nil{}))

def prog.of.pkt(+us: List<&2, N>, +pk: Pkt) -> Prog:
  Bool.pick(Prog, Pkt.ok(pk),
    Prog.of(True{}, "", Pkt.nbufs(pk), in_bufs(Pkt.lines(pk)),
      out_bufs(Pkt.lines(pk)), us),
    Prog.of(False{}, Pkt.msg(pk), 0, Nil{}, Nil{}, us))

def prog.of(+us: List<&2, N>) -> Prog:
  prog.of.pkt(us, parse(Res.s(encode(us))))

type Launch is Data:
  Launch{lx: U32, ly: U32, lz: U32, rc: U32, nout: U32}

def Lc.of(lx: U32, ly: U32, lz: U32, rc: U32, nout: U32) -> Launch:
  Launch{lx, ly, lz, rc, nout}

def Lc.lx(+l: Launch) -> U32:
  match l:
    case Launch{lx, ly, lz, rc, nout}: lx

def Lc.ly(+l: Launch) -> U32:
  match l:
    case Launch{lx, ly, lz, rc, nout}: ly

def Lc.lz(+l: Launch) -> U32:
  match l:
    case Launch{lx, ly, lz, rc, nout}: lz

def Lc.rc(+l: Launch) -> U32:
  match l:
    case Launch{lx, ly, lz, rc, nout}: rc

def Lc.nout(+l: Launch) -> U32:
  match l:
    case Launch{lx, ly, lz, rc, nout}: nout

# `local_size != (1, 1, 1)` :221.
def is_warp1(+l: Launch) -> Bool:
  Bool.or(U32.is_ne(Lc.lx(l), 1), Bool.or(U32.is_ne(Lc.ly(l), 1), U32.is_ne(Lc.lz(l), 1)))

# :221, verbatim -- and `local_size` is a TUPLE, so it renders Python-style.
def warp1_msg(+l: Launch) -> String:
  String.concat(["BEND v1 is warp 1, so it cannot launch with local_size=(", U32.show(Lc.lx(l)),
    ", ", U32.show(Lc.ly(l)), ", ", U32.show(Lc.lz(l)), ")"])

# :226 `if len(out) != self.nbufs`
def nbufs_bad(+p: Prog, +l: Launch) -> Bool: U32.is_ne(Lc.nout(l), Prog.nbufs(p))

# ONE step. `raise_` is true for the three refusals; `msg` is what it says.
type Step is Data:
  Step{name: String, msg: String, raise_: Bool}

def St.of(name: String, msg: String, raise_: Bool) -> Step: Step{name, msg, raise_}

def St.name(+s: Step) -> String:
  match s:
    case Step{name, msg, raise_}: name

def St.msg(+s: Step) -> String:
  match s:
    case Step{name, msg, raise_}: msg

def St.raise_(+s: Step) -> Bool:
  match s:
    case Step{name, msg, raise_}: raise_

def step_text(+s: Step) -> String:
  Bool.pick(String, St.raise_(s), St.name(s) ++ ": " ++ St.msg(s), St.name(s))

# the trace. `calls` is the ordered list of step texts the seam will perform.
type Tr is Data:
  Tr{calls: List<&2, String>, refused: Bool}

def Tr.of() -> Tr: Tr{Nil{}, False{}}

def Tr.calls(t: Tr) -> List<&2, String>:
  match t:
    case Tr{calls, refused}: calls

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, refused}: refused

def Tr.step(+s: Step, +t: Tr) -> Tr:
  Bool.pick(Tr, Tr.refused(t), t,
    Tr{List.append(&2, String, Tr.calls(t), [step_text(s)]),
       Bool.or(St.raise_(s), Tr.refused(t))})

def Tr.walk(+sts: List<&2, Step>, +t: Tr) -> Tr:
  match sts:
    case Nil{}:
      t
    case s <> tl:
      Tr.walk(tl, Tr.step(s, t))

# :228, one step per written-back buffer, in `out_bufs` order.
def backs.go(+xs: List<&2, U32>, +acc: List<&2, Step>) -> List<&2, Step>:
  match xs:
    case Nil{}:
      List.reverse(&2, Step, acc)
    case x <> t:
      backs.go(t, List.append(&2, Step, acc,
        [St.of(String.concat(["back ", U32.show(x)]), "", False{})]))

def backs(+xs: List<&2, U32>) -> List<&2, Step>: backs.go(xs, Nil{})

def steps(+sts: List<&2, Step>, +tl: List<&2, Step>) -> List<&2, Step>:
  match sts:
    case Nil{}:
      tl
    case s <> t:
      steps(t, tl)

# the whole of :213-228, in order.
def prog.steps(+p: Prog, +l: Launch) -> List<&2, Step>:
  steps([St.of("exe", "", False{}), St.of("mv", "", False{}),
    St.of("pkt", "", False{}), St.of("RAISE local_size", warp1_msg(l), is_warp1(l)),
    St.of("run", "", False{}),
    St.of("RAISE returncode", "the Bend executor exited " ++ U32.show(Lc.rc(l)),
      U32.is_ne(Lc.rc(l), 0)),
    St.of("out", "", False{}),
    St.of("RAISE nbufs", "BEND executor wrote " ++ U32.show(Lc.nout(l))
      ++ " buffers, the packet had " ++ U32.show(Prog.nbufs(p)), nbufs_bad(p, l))],
    backs(Prog.out_bufs(p)))

type Dev is Data:
  Dev{name: String, has_local: Bool}

# different processes -- `executor()` is a `subprocess.run` at ops_bend.py:222 --
type Store is Data:
  Store{ms: List<&2, U32>, top: U32}

def Store.of(ms: List<&2, U32>, top: U32) -> Store: Store{ms, top}

def Store.ms(+s: Store) -> List<&2, U32>:
  match s:
    case Store{ms, top}: ms

def Store.top(+s: Store) -> U32:
  match s:
    case Store{ms, top}: top

type Mem is Data:
  Mem{base: U32, nbytes: U32}

def Mem.of(base: U32, nbytes: U32) -> Mem: Mem{base, nbytes}

def Mem.base(+m: Mem) -> U32:
  match m:
    case Mem{base, nbytes}: base

def Mem.nbytes(+m: Mem) -> U32:
  match m:
    case Mem{base, nbytes}: nbytes

# `zeros(n)` -- the `bytearray(n)` at ops_python.py:104, which is what a `BUFFER`
def zeros.go(n: Nat, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: List.reverse(&2, U32, acc)
    case 1n+p: zeros.go(p, List.append(&2, U32, acc, [0]))

def zeros(n: Nat) -> List<&2, U32>:
  match n:
    case 0n: Nil{}
    case 1n+p: zeros.go(Nat.sub(n, 1n), [0])

def Mem.byte(+s: Store, at: U32) -> U32:
  Maybe.default(&2, U32, List.get(&2, U32, Store.ms(s), U32.to_nat(at)), 0)

def Mem.put(+s: Store, at: U32, v: U32) -> Store:
  Store.of(List.set(&2, U32, Store.ms(s), U32.to_nat(at), v), Store.top(s))

def raw_alloc(nbytes: U32, +s: Store) -> (Mem & Store):
  +nb : U32 = nbytes
  (Mem.of(Store.top(s), nb),
   Store.of(List.append(&2, U32, Store.ms(s), zeros(U32.to_nat(nb))),
            U32.add(Store.top(s), nb)))

def first.of(p: (Mem & Store)) -> Mem:
  (m, _) = p
  m

def second.of(p: (Mem & Store)) -> Store:
  (_, t) = p
  t

def hexdig_digit(+c: U32) -> Bool: Bool.and(U32.is_ge(c, 48), U32.is_le(c, 57))

def hexdig_lower(+c: U32) -> Bool: Bool.and(U32.is_ge(c, 97), U32.is_le(c, 102))

def hexdig_upper(+c: U32) -> Bool: Bool.and(U32.is_ge(c, 65), U32.is_le(c, 70))

def hexdig_val(+c: U32) -> U32:
  Bool.pick(U32, hexdig_digit(c), U32.sub(c, 48),
    Bool.pick(U32, hexdig_lower(c), U32.sub(c, 87), U32.sub(c, 55)))

def hexdig.chr(+v: U32) -> U32:
  Bool.pick(U32, U32.is_lt(v, 10), U32.add(v, 48), U32.add(v, 87))

def hex.fin(acc: List<&2, U32>) -> List<&2, U32>: acc

def hex.pair(+pend: U32, +c: U32) -> U32:
  U32.add(U32.mul(hexdig_val(pend), 16), hexdig_val(c))

def hex.acc(+pend: U32, +c: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, acc, [hex.pair(pend, c)])

def hexdec.go(+cs: List<&2, Char>, +pend: U32, +live: Bool,
              +acc: List<&2, U32>) -> List<&2, U32>:
  match cs live:
    case Nil{} _: hex.fin(acc)
    case h <> t True{}:
      hexdec.go(t, 0, False{}, hex.acc(pend, Char.to_u32(h), acc))
    case h <> t False{}:
      hexdec.go(t, Char.to_u32(h), True{}, acc)

def hexbytes(hex: String) -> List<&2, U32>:
  hexdec.go(String.to_list(hex), 0, False{}, Nil{})

def hexdig_str2(v: U32) -> String:
  String.from_list([Char.from_u32(hexdig.chr(v))])

def hexbyte(+b: U32) -> String:
  String.concat([hexdig_str2(U32.div(b, 16)), hexdig_str2(U32.mod(b, 16))])

def hexout.go(+bs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match bs:
    case Nil{}: List.reverse(&2, String, acc)
    case b <> t: hexout.go(t, List.append(&2, String, acc, [hexbyte(b)]))

def take.go(+work: List<&2, U32>, +n: Nat, +acc: List<&2, U32>) -> List<&2, U32>:
  match work n:
    case h <> t 0n:
      List.reverse(&2, U32, acc)
    case Nil{} 0n:
      List.reverse(&2, U32, acc)
    case Nil{} 1n+p:
      List.reverse(&2, U32, acc)
    case h <> t 1n+p:
      take.go(t, p, List.append(&2, U32, acc, [h]))

def drop.go(xs: List<&2, U32>, +n: Nat) -> List<&2, U32>:
  match xs n:
    case Nil{} 0n:
      Nil{}
    case _ <> _ 0n:
      xs
    case Nil{} 1n+p:
      Nil{}
    case _ <> t 1n+p:
      drop.go(t, p)

def slice(ms: List<&2, U32>, at: U32, n: U32) -> List<&2, U32>:
  take.go(drop.go(List.append(&2, U32, Nil{}, ms), U32.to_nat(at)), U32.to_nat(n), Nil{})

def Mem.to_hex(+s: Store, +m: Mem) -> String:
  String.concat(hexout.go(slice(Store.ms(s), Mem.base(m), Mem.nbytes(m)), Nil{}))

def Mem.to_line(+s: Store, +m: Mem) -> String:
  String.concat([U32.show(Mem.nbytes(m)), " ", Mem.to_hex(s, m), "\n"])

def paint.go(+bs: List<&2, U32>, +at: U32, ms: List<&2, U32>, +n: Nat) -> List<&2, U32>:
  match bs n:
    case h <> t 1n+p:
      paint.go(t, U32.add(at, 1), List.set(&2, U32, ms, U32.to_nat(at), h), p)
    case h <> t 0n:
      ms
    case Nil{} 0n:
      ms
    case Nil{} 1n+p:
      ms

def paint(at: U32, ms: List<&2, U32>, bs: List<&2, U32>, n: Nat) -> List<&2, U32>:
  paint.go(bs, at, ms, n)

def Mem.write_bytes(+s: Store, +m: Mem, bs: List<&2, U32>) -> Store:
  Store.of(paint(Mem.base(m), Store.ms(s), bs, U32.to_nat(Mem.nbytes(m))), Store.top(s))

def rebase(+m0: Mem, s1: Store, +s: Store, +hex: String) -> (Mem & Store):
  (m0, Mem.write_bytes(s1, m0, hexbytes(hex)))

def paint_mem(p: (Mem & Store), +s: Store, +hex: String) -> (Mem & Store):
  (m, s1) = p
  rebase(m, s1, s, hex)

def buffer_from(nbytes: U32, hex: String, +s: Store) -> (Mem & Store):
  paint_mem(raw_alloc(nbytes, s), s, hex)
