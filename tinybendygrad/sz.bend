import Base


type Row is Data: Row{name: String, lines: U32, toks: U32, dl: F32, dt: F32}

def Row.name(r: Row) -> String:
  match r:
    case Row{name, _, _, _, _}: name

def Row.lines(r: Row) -> U32:
  match r:
    case Row{_, lines, _, _, _}: lines

def Row.toks(r: Row) -> U32:
  match r:
    case Row{_, _, toks, _, _}: toks

def Row.dl(r: Row) -> F32:
  match r:
    case Row{_, _, _, dl, _}: dl

def Row.dt(r: Row) -> F32:
  match r:
    case Row{_, _, _, _, dt}: dt

def Row.none() -> Row:
  Row{"", 0, 0, (0.0 : F32), (0.0 : F32)}

def Row.found(r: Row) -> Bool:
  # 1 when a tree has the file, which a row with no name is the one it does not
  Bool.not(String.eq(Row.name(r), ""))

type Dir is Data: Dir{full: String, rel: String}

type It is Data:
  F{full: String, rel: String}
  D{full: String, rel: String}

def Dir.full(d: Dir) -> String:
  match d:
    case Dir{full, rel}: full

def Dir.rel(d: Dir) -> String:
  match d:
    case Dir{full, rel}: rel

@unsafe
def Sz.read_dir(path: String) -> IO(List<String>):
  import "./runtime/sz.c"
  import "./runtime/sz.js"

@unsafe
def Sz.is_dir(path: String) -> IO(U32):
  import "./runtime/sz.c"
  import "./runtime/sz.js"


def is_docstring(quote3: U32, bl: U32) -> U32:
  match quote3 bl:
    case 1 1: 1
    case _ _: 0

def skip(+d: String) -> Bool:
  # the two directories sz.py never counts
  Bool.or(String.contains(d, "tinygrad/runtime/autogen"),
    String.contains(d, "tinygrad/viz/assets"))

def counted(+name: String) -> Bool:
  Bool.and(Bool.or(String.ends_with(name, ".py"), String.ends_with(name, ".js")),
    Bool.not(skip(name)))

def is_js(name: String) -> Bool:
  String.ends_with(name, ".js")

def is_js_token(s: String) -> Bool:
  # len(s) and not s.startswith('//')
  match s:
    case SNil{}: False{}
    case _: Bool.not(String.starts_with(s, "//"))


def eq(x: U32, y: U32) -> U32:
  Bool.pick(U32, U32.is_eq(x, y), 1, 0)

def is_zero(x: U32) -> U32:
  Bool.pick(U32, U32.is_zero(x), 1, 0)

def is_upper(+c: U32) -> U32:
  Bool.to_u32(Bool.and(U32.is_ge(c, 65), U32.is_le(c, 90)))

def lc(+c: U32) -> U32:
  # ASCII to lower, which is all a string prefix ever needs
  U32.add(c, U32.mul(32, is_upper(c)))

def is_digit(+c: U32) -> Bool:
  Bool.and(U32.is_ge(c, 48), U32.is_le(c, 57))

def is_alpha(+c: U32) -> Bool:
  Bool.or(Bool.or(Bool.and(U32.is_ge(c, 65), U32.is_le(c, 90)),
                   Bool.and(U32.is_ge(c, 97), U32.is_le(c, 122))),
          Bool.or(U32.is_eq(c, 95),
                  Bool.and(U32.is_ge(c, 128), U32.is_le(c, 1114111))))

def is_hspace(+c: U32) -> Bool:
  Bool.or(U32.is_eq(c, 32), Bool.or(U32.is_eq(c, 9),
    Bool.or(Bool.and(U32.is_ge(c, 11), U32.is_le(c, 13)),
            Bool.and(U32.is_ge(c, 28), U32.is_le(c, 31)))))

def cls3(+c: U32) -> U32:
  Bool.pick(U32, is_hspace(c), 1, Bool.pick(U32, is_digit(c), 2,
    Bool.pick(U32, is_alpha(c), 3, 0)))

def brm(c: U32) -> U32:
  match c:
    case 123: 1
    case 125: 2
    case _: 0

def op2eq(c0: U32) -> U32:
  # the operators that pair with '=': the '=' arm of the longest match
  match c0:
    case 33: 1
    case 37: 1
    case 38: 1
    case 42: 1
    case 43: 1
    case 45: 1
    case 47: 1
    case 58: 1
    case 60: 1
    case 61: 1
    case 62: 1
    case 64: 1
    case 94: 1
    case 124: 1
    case _: 0

def op2same(c0: U32) -> U32:
  #  // << >> : the operators that double, and with '=' the three-char ones
  match c0:
    case 42: 1
    case 47: 1
    case 60: 1
    case 62: 1
    case _: 0

def isdig.abcdef(+c: U32) -> Bool:
  # a-f, lowercased: the hex digits a decimal digit test misses
  Bool.and(U32.is_ge(c, 97), U32.is_le(c, 102))

def isdig.dec(+c: U32) -> U32:
  Bool.pick(U32, is_digit(c), 1, 0)

def isdig.bin(+c: U32) -> U32:
  Bool.pick(U32, Bool.and(U32.is_ge(c, 48), U32.is_le(c, 49)), 1, 0)

def isdig.oct(+c: U32) -> U32:
  Bool.pick(U32, Bool.and(U32.is_ge(c, 48), U32.is_le(c, 55)), 1, 0)

def isdig.hex(+c: U32) -> U32:
  Bool.pick(U32, Bool.or(Bool.and(U32.is_ge(c, 48), U32.is_le(c, 57)),
                         isdig.abcdef(lc(c))), 1, 0)

def isdig(r: U32, +c: U32) -> U32:
  match r:
    case 2: isdig.bin(c)
    case 8: isdig.oct(c)
    case 16: isdig.hex(c)
    case _: isdig.dec(c)

def pfx1(a: U32) -> U32:
  # the one-letter string prefixes, lowercased: 0 none, 1 a plain one, 2 f
  match a:
    case 98: 1
    case 114: 1
    case 117: 1
    case 102: 2
    case _: 0

def pfx2b(a: U32, b: U32) -> U32:
  # the two-letter prefixes, both arguments already lowercased
  match a b:
    case 98 114: 1
    case 114 98: 1
    case 102 114: 2
    case 114 102: 2
    case _ _: 0


type Acc is Data:
  Acc{tok: U32, lines: U32, last: U32, line: U32, bad: U32}

type Pnd is Data:
  P0{}
  Nxt{c: U32}
  Die{code: U32, line: U32}
  New{c: U32}
  Dot{}
  Nm{n: U32, a: U32, b: U32}
  Nb{e: U32, u: U32, z: U32, r: U32}
  Op{c0: U32, n: U32}
  Cmt{}
  Bs{k: U32}
  Cr{}
  Sq{q: U32, k: U32, tri: U32, pf: U32, frm: U32, bl: U32}

type St is Data:
  Top{}
  Code{depth: U32, back: St}
  Lit{q: U32, back: St, close: U32, tri: U32, k: U32}

type Xs is Data: Xs{p: Pnd, st: St, a: Acc}

# --- the counts ----------------------------------------------------------

def nl(a: Acc) -> Acc:
  match a:
    case Acc{tok, lines, last, +line, bad}:
      Acc{tok, lines, last, U32.add(line, 1), bad}

def add_lines.go(+tok: U32, lines: U32, +last: U32, +line: U32, frm: U32, bad: U32,
  more: U32) -> Acc:
  match more:
    case 0: Acc{U32.add(tok, 1), lines, last, line, bad}
    case _:
      n = U32.add(U32.sub(line, U32.max(frm, U32.add(last, 1))), 1)
      Acc{U32.add(tok, 1), U32.add(lines, n), line, line, bad}

def add_lines(a: Acc, frm: U32) -> Acc:
  match a:
    case Acc{tok, lines, +last, +line, bad}:
      add_lines.go(tok, lines, last, line, frm, bad, Bool.to_u32(U32.is_lt(last, line)))

def emit1(a: Acc) -> Acc:
  match a:
    case Acc{tok, lines, +last, +line, bad}:
      add_lines.go(tok, lines, last, line, line, bad, Bool.to_u32(U32.is_lt(last, line)))

def a.die(st: St, this: Acc, code: U32) -> Xs:
  # the error CPython's tokenizer raises here, with the line it detected it on
  match this:
    case Acc{tok, lines, last, +line, bad}: Xs{Die{code, line}, st, this}

def a.bad(this: Acc, code: U32) -> Acc:
  match this:
    case Acc{tok, lines, last, line, bad}: Acc{tok, lines, last, line, code}


def str.sq(q: U32, pf: U32, st: St, a: Acc) -> Xs:
  match a:
    case Acc{tok, lines, +last, +line, bad}: Xs{Sq{q, 0, 0, pf, line,
      Bool.to_u32(U32.is_ne(line, last))}, st, a}

def str.go(isf: U32, q: U32, pf: U32, st: St, a: Acc) -> Xs:
  match isf:
    case 1: Xs{P0{}, Lit{q, st, 0, 0, 0}, a}
    case _: str.sq(q, pf, st, a)

def str.start(q: U32, pf: U32, isf: U32, st: St, a: Acc) -> Xs:
  str.go(isf, q, pf, st, a)

def p0.ws(c: U32, st: St, a: Acc) -> Xs:
  # whitespace, which is never skippable when it is a line ending
  match c:
    case 10: Xs{P0{}, st, nl(a)}
    case 13: Xs{Cr{}, st, a}
    case _: Xs{P0{}, st, a}

def p0.num(c: U32, st: St, a: Acc) -> Xs:
  # a digit opens a number, and a leading zero says a radix letter may follow
  match c:
    case 48: Xs{Nb{0, 0, 1, 0}, st, a}
    case _: Xs{Nb{0, 0, 0, 0}, st, a}

def p0.op(c: U32, st: St, a: Acc) -> Xs:
  match c:
    case 10: Xs{P0{}, st, nl(a)}
    case 13: Xs{Cr{}, st, a}
    case 35: Xs{Cmt{}, st, a}
    case 46: Xs{Dot{}, st, a}
    case 92: Xs{Bs{0}, st, a}
    case 34: str.start(34, 0, 0, st, a)
    case 39: str.start(39, 0, 0, st, a)
    case 1114112: a.die(st, a, 0)
    case _: Xs{Op{c, 1}, st, a}

def p0(c: U32, k: U32, st: St, a: Acc) -> Xs:
  # nothing open: c opens a token, or it is whitespace, a comment or a continuation
  match k:
    case 1: p0.ws(c, st, a)
    case 2: p0.num(c, st, a)
    case 3: Xs{New{c}, st, a}
    case _: p0.op(c, st, a)

def p0.end(c: U32, st: St, a: Acc) -> Xs:
  Xs{Nxt{c}, st, a}

def pnew.dot(+c: U32, kc: U32, +st: St, +a: Acc) -> Xs:
  match kc:
    case 2: Xs{Nb{1, 0, 0, 0}, st, a}
    case _: Bool.pick(Xs, U32.is_eq(c, 46), Xs{Op{46, 2}, st, a},
      p0.end(c, st, emit1(a)))

def pnew.pre(pfx: U32, +q: U32, st: St, a: Acc) -> Xs:
  # the one-letter prefix makes a string of the quote, and f makes an f-string
  match pfx:
    case 0: p0.end(q, st, emit1(a))
    case 2: str.go(1, q, 1, st, a)
    case _: str.go(0, q, 1, st, a)

def qc(c: U32) -> U32:
  # 1 for a quote, which is the only thing a one-letter prefix can sit in front of
  match c:
    case 34: 1
    case 39: 1
    case _: 0

def pnew.pfx(q: U32, pfx: U32, +c: U32, st: St, a: Acc) -> Xs:
  match q:
    case 0: p0.end(c, st, emit1(a))
    case _: pnew.pre(pfx, c, st, a)

def pnew(c0: U32, +c: U32, kc: U32, st: St, a: Acc) -> Xs:
  # c0 is an identifier start, already consumed: a name, or a one-letter prefix
  match kc:
    case 2: Xs{Nm{2, c0, c}, st, a}
    case 3: Xs{Nm{2, c0, c}, st, a}
    case _: pnew.pfx(qc(c), pfx1(lc(c0)), c, st, a)

def pnm.str(n: U32, +c: U32, q: U32, p2: U32, st: St, a: Acc) -> Xs:
  match n q:
    case 2 1:
      match p2:
        case 1: str.start(c, 2, 0, st, a)
        case 2: str.start(c, 2, 1, st, a)
        case _: p0.end(c, st, emit1(a))
    case _ _: p0.end(c, st, emit1(a))

def pnm.pre(+x1: U32, +x2: U32, n: U32, +c: U32, st: St, a: Acc) -> Xs:
  pnm.str(n, c, qc(c), pfx2b(lc(x1), lc(x2)), st, a)

def pnm(n: U32, x1: U32, x2: U32, st: St, a: Acc, c: U32, kc: U32) -> Xs:
  # a name runs while the char in hand is a digit or an identifier char
  match kc:
    case 2: Xs{Nm{U32.add(n, 1), x1, x2}, st, a}
    case 3: Xs{Nm{U32.add(n, 1), x1, x2}, st, a}
    case _: pnm.pre(x1, x2, n, c, st, a)

def sq.count(doc: U32, frm: U32, a: Acc) -> Acc:
  # a docstring is filtered out before the lines are counted, so it adds nothing
  match doc:
    case 1: a
    case _: add_lines(a, frm)

def sq.end(+q: U32, tri: U32, pf: U32, frm: U32, bl: U32, +c: U32, st: St, a: Acc) -> Xs:
  # the closing quote is consumed, so the token ends here and c opens the next one
  doc = is_docstring(U32.and(eq(pf, 0), U32.and(eq(tri, 1), eq(q, 34))), bl)
  Xs{P0{}, st, sq.count(doc, frm, a)}

def sq.qend(k: U32, q: U32, pf: U32, frm: U32, bl: U32, +c: U32, st: St, a: Acc) -> Xs:
  match k:
    case 2: sq.end(q, 0, pf, frm, bl, c, st, a)
    case 3: Xs{Sq{q, 4, 1, pf, frm, bl}, st, a}
    case 4: Xs{Sq{q, 5, 1, pf, frm, bl}, st, a}
    case _: sq.end(q, 1, pf, frm, bl, c, st, a)

def sq.eof(tri: U32, st: St, a: Acc) -> Xs:
  match tri:
    case 0: a.die(st, a, 1)
    case _: a.die(st, a, 2)

def sq.nl(q: U32, pf: U32, frm: U32, bl: U32, tri: U32, st: St, a: Acc) -> Xs:
  # a newline ends a single-quoted string and is one more line in a triple
  match tri:
    case 0: a.die(st, a, 1)
    case _: Xs{Sq{q, 3, 1, pf, frm, bl}, st, nl(a)}

def sq.cr(q: U32, pf: U32, frm: U32, bl: U32, tri: U32, st: St, a: Acc) -> Xs:
  match tri:
    case 0: a.die(st, a, 1)
    case _: Xs{Sq{q, 7, tri, pf, frm, bl}, st, nl(a)}

def sq.esc(q: U32, pf: U32, frm: U32, bl: U32, tri: U32, +c: U32, st: St,
  a: Acc) -> Xs:
  match tri:
    case 0:
      match c:
        case 10: a.die(st, a, 1)
        case 13: a.die(st, a, 1)
        case _: Xs{Sq{q, 2, 0, pf, frm, bl}, st, a}
    case _:
      match c:
        case 10: Xs{Sq{q, 3, 1, pf, frm, bl}, st, nl(a)}
        case 13: Xs{Sq{q, 7, 1, pf, frm, bl}, st, nl(a)}
        case _: Xs{Sq{q, 3, 1, pf, frm, bl}, st, a}

def sq.body(q: U32, k: U32, tri: U32, pf: U32, frm: U32, bl: U32, +c: U32, eqq: U32,
  st: St, a: Acc) -> Xs:
  match c:
    case 92: Xs{Sq{q, 6, tri, pf, frm, bl}, st, a}
    case 1114112: sq.eof(tri, st, a)
    case 10: sq.nl(q, pf, frm, bl, tri, st, a)
    case 13: sq.cr(q, pf, frm, bl, tri, st, a)
    case _:
      match eqq:
        case 1: sq.qend(k, q, pf, frm, bl, c, st, a)
        case _: Xs{Sq{q, k, tri, pf, frm, bl}, st, a}

def sq.arm(q: U32, k: U32, tri: U32, pf: U32, frm: U32, bl: U32, +c: U32, eqq: U32,
  st: St, a: Acc) -> Xs:
  match k:
    case 0:
      match eqq:
        case 1: Xs{Sq{q, 1, tri, pf, frm, bl}, st, a}
        case _: sq.body(q, 2, 0, pf, frm, bl, c, eqq, st, a)
    case 1:
      match eqq:
        case 1: Xs{Sq{q, 3, 1, pf, frm, bl}, st, a}
        case _: p0.end(c, st, sq.count(0, frm, a))
    case 2: sq.body(q, 2, 0, pf, frm, bl, c, eqq, st, a)
    case 3: sq.body(q, 3, 1, pf, frm, bl, c, eqq, st, a)
    case 4:
      match eqq:
        case 1: Xs{Sq{q, 5, 1, pf, frm, bl}, st, a}
        case _: sq.body(q, 3, 1, pf, frm, bl, c, eqq, st, a)
    case 5:
      match eqq:
        case 1: sq.end(q, 1, pf, frm, bl, c, st, a)
        case _: sq.body(q, 3, 1, pf, frm, bl, c, eqq, st, a)
    case 6: sq.esc(q, pf, frm, bl, tri, c, st, a)
    case _: Xs{Sq{q, 3, tri, pf, frm, bl}, st, a}

def sq.go(+q: U32, k: U32, tri: U32, pf: U32, frm: U32, bl: U32, +c: U32, st: St,
  a: Acc) -> Xs:
  sq.arm(q, k, tri, pf, frm, bl, c, eq(c, q), st, a)


def lit.ret(tri: U32) -> U32:
  match tri:
    case 0: 2
    case _: 3

def lit.end(back: St, +c: U32, a: Acc) -> Xs:
  Xs{P0{}, back, a}

def lit.field(st2: St, +c: U32, a: Acc) -> Xs:
  p0.end(c, st2, emit1(a))

def lit.nl(close: U32, tri: U32, q: U32, back: St, a: Acc) -> Xs:
  match close tri:
    case 0 0: a.die(Lit{q, back, close, tri, 0}, a, 5)
    case 1 0: a.die(Lit{q, back, close, tri, 0}, a, 7)
    case _ _: Xs{P0{}, Lit{q, back, close, 1, 3}, nl(a)}

def lit.cr(close: U32, tri: U32, q: U32, back: St, a: Acc) -> Xs:
  match tri:
    case 0: a.die(Lit{q, back, close, tri, 0}, a, 5)
    case _: Xs{P0{}, Lit{q, back, close, 1, 7}, nl(a)}

def lit.sw(close: U32, +tri: U32, +q: U32, back: St, +c: U32, a: Acc) -> Xs:
  match c:
    case 10: Xs{P0{}, Lit{q, back, close, tri, lit.ret(tri)}, nl(a)}
    case 13: Xs{P0{}, Lit{q, back, close, tri, 7}, nl(a)}
    case _: Xs{P0{}, Lit{q, back, close, tri, lit.ret(tri)}, a}

def lit.br(q: U32, back: St, +close: U32, +tri: U32, +c: U32, bc: U32, a: Acc) -> Xs:
  match close bc:
    case 0 1: Xs{P0{}, Lit{q, back, 0, tri, 8}, a}
    case 0 2: Xs{P0{}, Lit{q, back, 0, tri, 9}, a}
    case 1 1: Xs{P0{}, Lit{q, back, close, tri, 8}, a}
    case _ _: Xs{P0{}, back, emit1(a)}

def lit.esc(close: U32, +tri: U32, q: U32, back: St, +c: U32, bc: U32, a: Acc) -> Xs:
  match bc:
    case 1: lit.field(Code{0, Lit{q, back, close, tri, lit.ret(tri)}}, c, a)
    case 2: lit.br(q, back, close, tri, c, 2, a)
    case _: lit.sw(close, tri, q, back, c, a)

def lit.qend(k: U32, q: U32, back: St, close: U32, tri: U32, +c: U32, a: Acc) -> Xs:
  match k:
    case 2: lit.end(back, c, a)
    case 3: Xs{P0{}, Lit{q, back, close, tri, 4}, a}
    case 4: Xs{P0{}, Lit{q, back, close, tri, 5}, a}
    case _: lit.end(back, c, a)

def lit.quoted(k: U32, q: U32, back: St, close: U32, tri: U32, +c: U32, eqq: U32,
  a: Acc) -> Xs:
  match eqq:
    case 1: lit.qend(k, q, back, close, tri, c, a)
    case _: Xs{P0{}, Lit{q, back, close, tri, k}, a}

def lit.body(q: U32, back: St, close: U32, tri: U32, k: U32, +c: U32, eqq: U32,
  a: Acc) -> Xs:
  match c:
    case 92: Xs{P0{}, Lit{q, back, close, tri, 6}, a}
    case 1114112: a.die(Lit{q, back, close, tri, 0}, a, 5)
    case 10: lit.nl(close, tri, q, back, a)
    case 13: lit.cr(close, tri, q, back, a)
    case 123: lit.br(q, back, close, tri, c, 1, a)
    case 125: lit.br(q, back, close, tri, c, 2, a)
    case _: lit.quoted(k, q, back, close, tri, c, eqq, a)

def lit.go(q: U32, back: St, close: U32, +tri: U32, k: U32, +c: U32, eqq: U32,
  bc: U32, a: Acc) -> Xs:
  match k:
    case 0:
      match eqq:
        case 1: Xs{P0{}, Lit{q, back, close, tri, 1}, a}
        case _: lit.body(q, back, close, tri, 2, c, eqq, a)
    case 1:
      match eqq:
        case 1: Xs{P0{}, Lit{q, back, close, 1, 3}, a}
        case _: p0.end(c, back, a)
    case 2: lit.body(q, back, close, tri, 2, c, eqq, a)
    case 3: lit.body(q, back, close, tri, 3, c, eqq, a)
    case 4:
      match eqq:
        case 1: Xs{P0{}, Lit{q, back, close, 1, 5}, a}
        case _: lit.body(q, back, close, tri, 3, c, eqq, a)
    case 5:
      match eqq:
        case 1: lit.end(back, c, a)
        case _: lit.body(q, back, close, tri, 3, c, eqq, a)
    case 6: lit.esc(close, tri, q, back, c, bc, a)
    case 7: Xs{P0{}, Lit{q, back, close, tri, lit.ret(tri)}, a}
    case 8:
      match bc:
        case 1: Xs{P0{}, Lit{q, back, close, tri, lit.ret(tri)}, a}
        case _: lit.field(Code{0, Lit{q, back, close, tri, lit.ret(tri)}}, c, a)
    case _:
      match bc:
        case 2: Xs{P0{}, Lit{q, back, close, tri, lit.ret(tri)}, a}
        case _: a.die(Lit{q, back, close, tri, 0}, a, 6)


def pnb.rest(r: U32, +c: U32, st: St, a: Acc) -> Xs:
  # a radix literal continues with its own digits and underscores
  match c:
    case 95: Xs{Nb{6, 1, 0, r}, st, a}
    case _: p0.end(c, st, emit1(a))

def pnb.radix.go(r: U32, +c: U32, st: St, a: Acc, d: U32) -> Xs:
  match d:
    case 1: Xs{Nb{6, 0, 0, r}, st, a}
    case _: pnb.rest(r, c, st, a)

def pnb.radix(r: U32, letter: U32, st: St, a: Acc, d: U32) -> Xs:
  match d:
    case 1: Xs{Nb{6, 0, 0, r}, st, a}
    case _: Xs{New{letter}, st, emit1(a)}

def pnb.pfx(z: U32, +c: U32, st: St, a: Acc) -> Xs:
  # a lone zero then x, b or o: the literal is in that radix
  match z c:
    case 1 120: Xs{Nb{7, 120, 0, 16}, st, a}
    case 1 88: Xs{Nb{7, 88, 0, 16}, st, a}
    case 1 98: Xs{Nb{7, 98, 0, 2}, st, a}
    case 1 66: Xs{Nb{7, 66, 0, 2}, st, a}
    case 1 111: Xs{Nb{7, 111, 0, 8}, st, a}
    case 1 79: Xs{Nb{7, 79, 0, 8}, st, a}
    case _ _: p0.end(c, st, emit1(a))

def pnb.exp(st: St, a: Acc, +c: U32, kc: U32) -> Xs:
  # after e or E: an optional sign then a digit, or the number ended before the e
  match c:
    case 43: Xs{Nb{4, 0, 0, 0}, st, a}
    case 45: Xs{Nb{4, 0, 0, 0}, st, a}
    case _:
      match kc:
        case 2: Xs{Nb{2, 0, 0, 0}, st, a}
        case _: Xs{New{101}, st, emit1(a)}

def pnb.dot(e: U32, z0: U32, st: St, a: Acc, +c: U32) -> Xs:
  # one dot, and only before any exponent
  match z0:
    case 1: Xs{Nb{1, 0, 0, 0}, st, a}
    case _: p0.end(c, st, emit1(a))

def pnb.dec(e: U32, z: U32, st: St, a: Acc, +c: U32, kc: U32, z0: U32) -> Xs:
  match c:
    case 95: Xs{Nb{e, 1, z, 0}, st, a}
    case 46: pnb.dot(e, z0, st, a, c)
    case 101: Xs{Nb{3, 0, 0, 0}, st, a}
    case 106: Xs{Nb{5, 0, 0, 0}, st, a}
    case 74: Xs{Nb{5, 0, 0, 0}, st, a}
    case _:
      match kc:
        case 2: Xs{Nb{e, 0, z, 0}, st, a}
        case _: pnb.pfx(z, c, st, a)

def pnb.und(e: U32, z: U32, r: U32, st: St, a: Acc, d: U32) -> Xs:
  # an underscore stays inside the number only if a digit of its own class follows
  match d:
    case 1: Xs{Nb{e, 0, z, r}, st, a}
    case _: Xs{New{95}, st, emit1(a)}

def pnb.phase(e: U32, z: U32, r: U32, st: St, a: Acc, +c: U32, kc: U32, d: U32,
  z0: U32) -> Xs:
  match e:
    case 5: p0.end(c, st, emit1(a))
    case 3: pnb.exp(st, a, c, kc)
    case 4:
      match kc:
        case 2: Xs{Nb{2, 0, 0, 0}, st, a}
        case _: Xs{New{101}, st, emit1(a)}
    case 6: pnb.radix.go(r, c, st, a, d)
    case 7: pnb.radix(r, z, st, a, d)
    case _: pnb.dec(e, z, st, a, c, kc, z0)

def pnb.go(u: U32, +e: U32, z: U32, r: U32, st: St, a: Acc, +c: U32, kc: U32,
  d: U32) -> Xs:
  match u:
    case 1: pnb.und(e, z, r, st, a, d)
    case _: pnb.phase(e, z, r, st, a, c, kc, d, is_zero(e))

def pnb(u: U32, e: U32, z: U32, +r: U32, st: St, a: Acc, +c: U32, kc: U32) -> Xs:
  pnb.go(u, e, z, r, st, a, c, kc, isdig(r, c))

def op_len.hit(t: U32, m: U32) -> U32:
  match t:
    case 1: m
    case _: 0

def op_len(+c0: U32, n: U32, +c: U32) -> U32:
  # the longest match, one char at a time: 0 means c does not extend the operator
  match n:
    case 1: op_len.hit(U32.or(U32.or(U32.and(eq(c, 61), op2eq(c0)),
                                     U32.and(eq(c, c0), op2same(c0))),
                            U32.or(U32.and(eq(c0, 45), eq(c, 62)),
                                   U32.and(eq(c0, 46), eq(c, 46)))), 2)
    case 2: op_len.hit(U32.or(U32.and(eq(c, 61), op2same(c0)),
                              U32.and(eq(c0, 46), eq(c, 46))), 3)
    case _: 0

def pop.open(depth: U32, back: St, +c: U32, a: Acc) -> Xs:
  p0.end(c, Code{U32.add(depth, 1), back}, emit1(a))

def pop.shut(depth: U32, back: St, +c: U32, a: Acc) -> Xs:
  p0.end(c, Code{U32.sub(depth, 1), back}, emit1(a))

def pop.rbrace(depth: U32, zero: U32, back: St, +c: U32, a: Acc) -> Xs:
  # a '}' at a field's top level is the field's end, and its text is read again
  match zero:
    case 1: p0.end(c, back, emit1(a))
    case _: p0.end(c, Code{U32.sub(depth, 1), back}, emit1(a))

def pop.colon(depth: U32, zero: U32, back: St, +c: U32, a: Acc) -> Xs:
  # a ':' at a field's top level opens a format spec, whatever follows it
  match zero:
    case 1:
      match back:
        case Lit{+bq, lb, c2, +btri, bk}:
          p0.end(c, Lit{bq, back, 1, btri, lit.ret(btri)}, emit1(a))
        case _: p0.end(c, Code{depth, back}, emit1(a))
    case _: p0.end(c, Code{depth, back}, emit1(a))

def pop.field(+c0: U32, +n: U32, depth: U32, zero: U32, back: St, +c: U32,
  a: Acc) -> Xs:
  match c0:
    case 40: pop.open(depth, back, c, a)
    case 91: pop.open(depth, back, c, a)
    case 123: pop.open(depth, back, c, a)
    case 41: pop.shut(depth, back, c, a)
    case 93: pop.shut(depth, back, c, a)
    case 125: pop.rbrace(depth, zero, back, c, a)
    case 58: pop.colon(depth, zero, back, c, a)
    case _: p0.end(c, Code{depth, back}, emit1(a))

def pop.end(+c0: U32, +n: U32, st: St, a: Acc, +c: U32) -> Xs:
  match st:
    case Code{+depth, back}: pop.field(c0, n, depth, is_zero(depth), back, c, a)
    case _: p0.end(c, st, emit1(a))

def pop.go(m: U32, +c0: U32, +n: U32, st: St, a: Acc, +c: U32) -> Xs:
  match m:
    case 0: pop.end(c0, n, st, a, c)
    case _: Xs{Op{c0, m}, st, a}

def pop(+c0: U32, +n: U32, st: St, a: Acc, +c: U32) -> Xs:
  pop.go(op_len(c0, n, c), c0, n, st, a, c)

def pcmt(st: St, a: Acc, c: U32) -> Xs:
  match c:
    case 10: Xs{P0{}, st, nl(a)}
    case 13: Xs{Cr{}, st, a}
    case _: Xs{Cmt{}, st, a}

def pbs(k: U32, st: St, a: Acc, c: U32) -> Xs:
  # a line continuation: a newline under the backslash, and nothing else
  match k:
    case 0:
      match c:
        case 10: Xs{P0{}, st, nl(a)}
        case 13: Xs{Bs{1}, st, a}
        case 1114112: a.die(st, a, 4)
        case _: a.die(st, a, 3)
    case _:
      match c:
        case 10: Xs{P0{}, st, nl(a)}
        case 1114112: a.die(st, a, 4)
        case _: a.die(st, a, 3)


def pend(p: Pnd, st: St, a: Acc, +c: U32) -> Xs:
  match p:
    case P0{}: p0(c, cls3(c), st, a)
    case Nxt{c1}: Xs{Nxt{c1}, st, a}
    case Die{code, line}: Xs{Die{code, line}, st, a}
    case New{c0}: pnew(c0, c, cls3(c), st, a)
    case Dot{}: pnew.dot(c, cls3(c), st, a)
    case Nm{n, x1, x2}: pnm(n, x1, x2, st, a, c, cls3(c))
    case Nb{e, u, z, r}: pnb(u, e, z, r, st, a, c, cls3(c))
    case Op{c0, n}: pop(c0, n, st, a, c)
    case Cmt{}: pcmt(st, a, c)
    case Bs{k}: pbs(k, st, a, c)
    case Cr{}: Xs{P0{}, st, nl(a)}
    case Sq{q, k, tri, pf, frm, bl}: sq.go(q, k, tri, pf, frm, bl, c, st, a)

def route(p: Pnd, st: St, a: Acc, +c: U32) -> Xs:
  match p st:
    case Die{code, line} _: Xs{Die{code, line}, st, a}
    case _ Lit{+q, back, close, tri, k}:
      lit.go(q, back, close, tri, k, c, eq(c, q), brm(c), a)
    case _ _: pend(p, st, a, c)

def again(x: Xs, +c: U32) -> Xs:
  # what a re-read char left behind, fed the char that came after it
  match x:
    case Xs{p, st, a}: route(p, st, a, c)

def step(x: Xs, +c: U32) -> Xs:
  match x:
    case Xs{Nxt{c1}, st, a}: again(route(P0{}, st, a, c1), c)
    case Xs{p, st, a}: route(p, st, a, c)

def fin.eof(tri: U32, a: Acc) -> Acc:
  match tri:
    case 0: a.bad(a, 1)
    case _: a.bad(a, 2)

def fin.top(st: St, a: Acc) -> Acc:
  match st:
    case Top{}: a
    case Code{depth, back}: fin.top(back, a)
    case Lit{q, back, close, tri, k}: a.bad(a, 5)

def fin(x: Xs) -> Acc:
  match x:
    case Xs{p, st, a}:
      match p:
        case Die{code, line}: a.bad(a, code)
        case Cr{}: fin.top(st, nl(a))
        case Sq{q, k, tri, pf, frm, bl}: fin.eof(tri, a)
        case _: fin.top(st, a)

def go(bs: List<&2, U32>, x: Xs) -> Acc:
  match bs:
    case Nil{}: fin(x)
    case c <> r:
      nx = step(x, c)
      go(r, nx)

def chars.go(s: String, acc: List<&2, U32>) -> List<&2, U32>:
  match s:
    case SNil{}: acc
    case SCon{h, t}: chars.go(t, Char.to_u32(h) <> acc)

def chars(s: String) -> List<&2, U32>:
  List.append(&2, U32, List.reverse(&2, U32, chars.go(s, Nil{})), [1114112])

def lex(s: String) -> Acc:
  go(chars(s), Xs{P0{}, Top{}, Acc{0, 0, 0, 1, 0}})


def js.space(+c: U32) -> U32:
  # 1 for a char str.split() breaks a line on, which is the ASCII half of its set
  Bool.to_u32(is_hspace(c))

def js.word(+n: U32, +k: U32) -> U32:
  U32.add(U32.mul(2, U32.add(U32.div(n, 2), U32.and(U32.mod(n, 2),
    U32.sub(1, k)))), k)

def js.words(s: String, n: U32) -> U32:
  match s:
    case SNil{}: U32.div(n, 2)
    case SCon{h, t}: js.words(t, js.word(n, js.space(Char.to_u32(h))))

def js.trim(s: String) -> String:
  # str.strip, which is the whitespace set of both
  String.trim(s)

def js.line(+t: String) -> (U32 & U32):
  Bool.pick((U32 & U32), is_js_token(t), (1, js.words(t, 2)), (0, 0))

def js.count.put(a: (U32 & U32), b: (U32 & U32)) -> (U32 & U32):
  (x, y) = a
  (u, v) = b
  (U32.add(x, u), U32.add(y, v))

def js.count.go(ls: List<&2, String>, m: (U32 & U32)) -> (U32 & U32):
  match ls:
    case Nil{}: m
    case s <> r: js.count.go(r, js.count.put(js.line(js.trim(s)), m))

def js.count(s: String) -> (U32 & U32):
  js.count.go(String.lines(s), (0, 0))

def js.row.put(m: (U32 & U32), p: String) -> Row:
  (l, t) = m
  Row{p, l, t, (0.0 : F32), (0.0 : F32)}

def js.row(s: String, p: String) -> Row:
  js.row.put(js.count(s), p)

# One file

def sz.closed(m: File & Result<&1, &1, U32 & String, String>) -> IO(String):
  (f, r) = m
  do IO<String>:
    s : String <- IO.pass(String, r)
    u : Unit <- File.close(f)
    IO.pure(String, s)

def sz.read(full: String) -> IO(String):
  do IO<String>:
    f : File <- IO.try(File, File.open(full, "r"))
    m : File & Result<&1, &1, U32 & String, String> <- File.read(f, 2147483647)
    sz.closed(m)

def sz.checked(bad: U32, r: Row) -> IO(Row):
  # a line the tokenizer cannot read is the one sz.py dies on
  match bad:
    case 0: IO.pure(Row, r)
    case b: IO.die(Row, b, "a line the tokenizer cannot read")

def sz.py(a: Acc, p: String) -> IO(Row):
  match a:
    case Acc{tok, lines, last, line, bad}:
      sz.checked(bad, Row{p, lines, tok, (0.0 : F32), (0.0 : F32)})

def sz.lane(js: Bool, +s: String, +p: String) -> IO(Row):
  # a .js file is split on whitespace, a .py file is tokenized
  Bool.pick(IO(Row), js, IO.pure(Row, js.row(s, p)), sz.py(lex(s), p))


def walk.item(p: (List<&2, It> & List<&2, It>), +n: String, +dd: Dir) -> IO((List<&2, It> & List<&2, It>)):
  (a, b) = p
  +a : List<&2, It> = a
  +b : List<&2, It> = b
  +pf : String = Dir.full(dd) ++ "/" ++ n
  +pr : String = Dir.rel(dd) ++ "/" ++ n
  do IO<(List<&2, It> & List<&2, It>)>:
    i : U32 <- Sz.is_dir(pf)
    Bool.pick(IO((List<&2, It> & List<&2, It>)), U32.is_zero(i),
      Bool.pick(IO((List<&2, It> & List<&2, It>)), counted(pr),
        IO.pure((List<&2, It> & List<&2, It>), (List.append(&2, It, a, [F{pf, pr}]), b)),
        IO.pure((List<&2, It> & List<&2, It>), (a, b))),
      IO.pure((List<&2, It> & List<&2, It>), (a, List.append(&2, It, b, [D{pf, pr}]))))

def walk.join(p: (List<&2, It> & List<&2, It>), rest: List<&2, It>) -> List<&2, It>:
  (a, b) = p
  List.append(&2, It, a, List.append(&2, It, b, rest))

def walk.scan(names: List<String>, +dd: Dir, p: (List<&2, It> & List<&2, It>),
  rest: List<&2, It>) -> IO(List<&2, It>):
  match names:
    case Nil{}: IO.pure(List<&2, It>, walk.join(p, rest))
    case n <> t:
      do IO<List<&2, It>>:
        q : (List<&2, It> & List<&2, It>) <- walk.item(p, n, dd)
        walk.scan(t, dd, q, rest)

def walk(k: Nat, out: List<&2, Dir>, todo: List<&2, It>) -> IO(List<&2, Dir>):
  match k:
    case 0n: IO.pure(List<&2, Dir>, out)
    case 1n+j:
      match todo:
        case Nil{}: IO.pure(List<&2, Dir>, out)
        case F{full, rel} <> rest:
          do IO<List<&2, Dir>>:
            walk(j, List.append(&2, Dir, out, [Dir{full, rel}]), rest)
        case D{full, rel} <> rest:
          do IO<List<&2, Dir>>:
            +fu : String = full
            +re : String = rel
            names : List<String> <- Sz.read_dir(fu)
            q : List<&2, It> <- walk.scan(names, Dir{fu, re}, (Nil{}, Nil{}), rest)
            walk(j, out, q)


def sz.rows(its: List<&2, Dir>, +xs: List<&2, Row>) -> IO(List<&2, Row>):
  match its:
    case Nil{}: IO.pure(List<&2, Row>, xs)
    case Dir{full, rel} <> rest:
      do IO<List<&2, Row>>:
        +fu : String = full
        s : String <- sz.read(fu)
        r : Row <- sz.lane(is_js(fu), s, rel)
        +rr : Row = r
        x : List<&2, Row> = Bool.pick(List<&2, Row>, U32.is_gt(Row.lines(rr), 0),
          List.append(&2, Row, xs, [rr]), xs)
        sz.rows(rest, x)


def tenth.half(c: Cmp, +q: U32) -> U32:
  # a remainder over half the divisor rounds the quotient up, exactly half to even
  match c:
    case GT{}: U32.add(q, 1)
    case LT{}: q
    case _: U32.add(q, U32.and(q, 1))

def tenth.put(+q: U32, n: U32, +den: U32) -> U32:
  tenth.half(U32.cmp(U32.mul(2, U32.sub(n, U32.mul(q, den))), den), q)

def tenth(+num: U32, +den: U32) -> U32:
  tenth.put(U32.div(U32.mul(10, num), den), U32.mul(10, num), den)

def tenths(t: U32, l: U32) -> U32:
  tenth(t, l)

def tenths.show(+d: U32) -> String:
  # tenths as the one decimal "%.1f" prints them as
  U32.show(U32.div(d, 10)) ++ "." ++ U32.show(U32.mod(d, 10))

def ratio(t: U32, l: U32) -> String:
  tenths.show(tenths(t, l))

def ratio.diff(+x: F32) -> String:
  # a signed difference of tenths, the sign the +.1f format always gives
  Bool.pick(String, F32.is_lt(x, (0.0 : F32)),
    "-" ++ tenths.show(F32.to_u32(F32.neg(x))), "+" ++ tenths.show(F32.to_u32(x)))

def diff(+x: F32) -> String:
  # a signed line count, the sign the +d format always gives
  Bool.pick(String, F32.is_lt(x, (0.0 : F32)),
    "-" ++ U32.show(F32.to_u32(F32.neg(x))), "+" ++ U32.show(F32.to_u32(x)))

def display_diff(+x: F32) -> String:
  Bool.pick(String, F32.is_gt(x, (0.0 : F32)), "+" ++ U32.show(F32.to_u32(x)),
    Bool.pick(String, F32.is_lt(x, (0.0 : F32)),
      "-" ++ U32.show(F32.to_u32(F32.neg(x))), "0"))

def dten.put(c: Cmp, tn: U32, +ln: U32, to: U32, +lo: U32) -> F32:
  # ten times the difference of two ratios: (tn*lo - to*ln) over ln*lo, signed
  match c:
    case GT{}: U32.to_f32(tenth(U32.sub(U32.mul(tn, lo), U32.mul(to, ln)),
      U32.mul(ln, lo)))
    case LT{}: F32.neg(U32.to_f32(tenth(U32.sub(U32.mul(to, ln), U32.mul(tn, lo)),
      U32.mul(ln, lo))))
    case _: (0.0 : F32)

def dten(+tn: U32, +ln: U32, +to: U32, +lo: U32) -> F32:
  dten.put(U32.cmp(U32.mul(tn, lo), U32.mul(to, ln)), tn, ln, to, lo)

# gen_diff: what changed between two trees

def pick.go(+r: Row, n: String, +acc: List<&2, Row>) -> List<&2, Row>:
  Bool.pick(List<&2, Row>, String.eq(Row.name(r), n),
    List.append(&2, Row, [r], acc), acc)

def pick.rs(rs: List<&2, Row>, +n: String, acc: List<&2, Row>) -> List<&2, Row>:
  match rs:
    case Nil{}: acc
    case r <> t: pick.rs(t, n, pick.go(r, n, acc))

def pick.put(xs: List<&2, Row>) -> Row:
  match xs:
    case Nil{}: Row.none()
    case r <> t: r

def pick(rs: List<&2, Row>, n: String) -> Row:
  # the row of that name, or a row with no name, where the tree has none
  pick.put(pick.rs(rs, n, Nil{}))

def add.go(+r: Row) -> Row:
  Row{Row.name(r), Row.lines(r), Row.toks(r), U32.to_f32(Row.lines(r)),
    U32.to_f32(tenths(Row.toks(r), Row.lines(r)))}

def del.go(+r: Row) -> Row:
  Row{Row.name(r), 0, 0, F32.neg(U32.to_f32(Row.lines(r))),
    F32.neg(U32.to_f32(tenths(Row.toks(r), Row.lines(r))))}

def diff.go(+o: Row, +r: Row) -> Row:
  # a file both trees have, with what it gained or lost
  Row{Row.name(r), Row.lines(r), Row.toks(r),
    U32.to_f32(U32.sub(Row.lines(r), Row.lines(o))),
    dten(Row.toks(r), Row.lines(r), Row.toks(o), Row.lines(o))}

def changed(+o: Row, +r: Row) -> Bool:
  Bool.or(U32.is_ne(Row.lines(o), Row.lines(r)), U32.is_ne(
    U32.mul(Row.toks(o), Row.lines(r)), U32.mul(Row.toks(r), Row.lines(o))))

def added.put(o: Row, r: Row, +acc: List<&2, Row>) -> List<&2, Row>:
  Bool.pick(List<&2, Row>, Bool.not(Row.found(o)),
    List.append(&2, Row, [add.go(r)], acc), acc)

def added.rs(+old: List<&2, Row>, new: List<&2, Row>, acc: List<&2, Row>) -> List<&2, Row>:
  match new:
    case Nil{}: acc
    case r <> t:
      +rr : Row = r
      added.rs(old, t, added.put(pick(old, Row.name(rr)), rr, acc))

def added(old: List<&2, Row>, new: List<&2, Row>) -> List<&2, Row>:
  List.reverse(&2, Row, added.rs(old, new, Nil{}))

def deleted.put(o: Row, r: Row, +acc: List<&2, Row>) -> List<&2, Row>:
  Bool.pick(List<&2, Row>, Bool.not(Row.found(o)),
    List.append(&2, Row, [del.go(r)], acc), acc)

def deleted.rs(+new: List<&2, Row>, old: List<&2, Row>, acc: List<&2, Row>) -> List<&2, Row>:
  match old:
    case Nil{}: acc
    case r <> t:
      +rr : Row = r
      deleted.rs(new, t, deleted.put(pick(new, Row.name(rr)), rr, acc))

def deleted(new: List<&2, Row>, old: List<&2, Row>) -> List<&2, Row>:
  List.reverse(&2, Row, deleted.rs(new, old, Nil{}))

def same.put(+o: Row, +r: Row, +acc: List<&2, Row>) -> List<&2, Row>:
  Bool.pick(List<&2, Row>, Bool.and(Row.found(o), changed(o, r)),
    List.append(&2, Row, [diff.go(o, r)], acc), acc)

def same.rs(+old: List<&2, Row>, new: List<&2, Row>, acc: List<&2, Row>) -> List<&2, Row>:
  match new:
    case Nil{}: acc
    case r <> t:
      +rr : Row = r
      same.rs(old, t, same.put(pick(old, Row.name(rr)), rr, acc))

def same(+old: List<&2, Row>, +new: List<&2, Row>) -> List<&2, Row>:
  List.reverse(&2, Row, same.rs(old, new, Nil{}))

def gen_diff(+old: List<&2, Row>, +new: List<&2, Row>) -> List<&2, Row>:
  List.append(&2, Row, List.append(&2, Row, added(old, new), deleted(new, old)),
    same(old, new))


type Wid is Data: Wid{w0: U32, w1: U32, w2: U32, w3: U32, w4: U32}

def wider(+s: String, w: U32) -> U32:
  U32.max(U32.from_nat(String.length(s)), w)

def rpad(+s: String, w: U32) -> String:
  s ++ String.repeat(" ", Nat.sub(U32.to_nat(w), String.length(s)))

def lpad(+s: String, w: U32) -> String:
  String.repeat(" ", Nat.sub(U32.to_nat(w), String.length(s))) ++ s

def dash(w: U32) -> String:
  String.repeat("-", U32.to_nat(w))

def widths(r: Row, w: Wid) -> Wid:
  match w:
    case Wid{x0, x1, x2, x3, x4}:
      +rr : Row = r
      Wid{wider(Row.name(rr), x0), wider(U32.show(Row.lines(rr)), x1),
        wider(diff(Row.dl(rr)), x2), wider(ratio(Row.toks(rr), Row.lines(rr)), x3),
        wider(ratio.diff(Row.dt(rr)), x4)}

def tab.wide(rs: List<&2, Row>, w: Wid) -> Wid:
  match rs:
    case Nil{}: w
    case r <> t:
      match w:
        case Wid{x0, x1, x2, x3, x4}: tab.wide(t, widths(r, Wid{x0, x1, x2, x3, x4}))

def tab.row3(name: String, +lines: U32, toks: U32, w: Wid) -> String:
  match w:
    case Wid{x0, x1, x2, x3, x4}:
      rpad(name, x0) ++ "  " ++ lpad(U32.show(lines), x1) ++ "  " ++
        lpad(ratio(toks, lines), x3)

def tab.row5(name: String, +lines: U32, toks: U32, dl: F32, dt: F32, w: Wid) -> String:
  match w:
    case Wid{x0, x1, x2, x3, x4}:
      rpad(name, x0) ++ "  " ++ lpad(U32.show(lines), x1) ++ "  " ++
        lpad(diff(dl), x2) ++ "  " ++ lpad(ratio(toks, lines), x3) ++ "  " ++
        lpad(ratio.diff(dt), x4)

def tab.hd3(w: Wid) -> String:
  match w:
    case Wid{x0, x1, x2, x3, x4}:
      rpad("Name", x0) ++ "  " ++ lpad("Lines", x1) ++ "  " ++
        lpad("Tokens/Line", x3)

def tab.hd5(w: Wid) -> String:
  match w:
    case Wid{x0, x1, x2, x3, x4}:
      rpad("Name", x0) ++ "  " ++ lpad("Lines", x1) ++ "  " ++ lpad("Diff", x2)
        ++ "  " ++ lpad("Tokens/Line", x3) ++ "  " ++ lpad("Diff", x4)

def tab.sep3(w: Wid) -> String:
  match w:
    case Wid{x0, x1, x2, x3, x4}:
      dash(x0) ++ "  " ++ dash(x1) ++ "  " ++ dash(x3)

def tab.sep5(w: Wid) -> String:
  match w:
    case Wid{x0, x1, x2, x3, x4}:
      dash(x0) ++ "  " ++ dash(x1) ++ "  " ++ dash(x2) ++ "  " ++ dash(x3) ++
        "  " ++ dash(x4)

def tab.go3(rs: List<&2, Row>, +w: Wid) -> String:
  match rs:
    case Nil{}: ""
    case r <> Nil{}:
      +rr : Row = r
      tab.row3(Row.name(rr), Row.lines(rr), Row.toks(rr), w)
    case r <> t:
      +rr : Row = r
      tab.row3(Row.name(rr), Row.lines(rr), Row.toks(rr), w) ++ "\n" ++ tab.go3(t, w)

def tab.go5(rs: List<&2, Row>, +w: Wid) -> String:
  match rs:
    case Nil{}: ""
    case r <> Nil{}:
      +rr : Row = r
      tab.row5(Row.name(rr), Row.lines(rr), Row.toks(rr), Row.dl(rr), Row.dt(rr), w)
    case r <> t:
      +rr : Row = r
      tab.row5(Row.name(rr), Row.lines(rr), Row.toks(rr), Row.dl(rr), Row.dt(rr), w)
        ++ "\n" ++ tab.go5(t, w)

def tab.put(rs: List<&2, Row>, d: U32, +w: Wid, srt: List<&2, Row>) -> String:
  match d:
    case 0: tab.hd3(w) ++ "\n" ++ tab.sep3(w) ++ "\n" ++ tab.go3(srt, w)
    case _: tab.hd5(w) ++ "\n" ++ tab.sep5(w) ++ "\n" ++ tab.go5(srt, w)

def tab.le(a: Row, b: Row) -> Bool:
  # the sort tabulate is given: most lines first, a tie in the order it came
  U32.is_ge(Row.lines(a), Row.lines(b))

def tabulate(+rs: List<&2, Row>, d: U32) -> String:
  # the table, its rows sorted as sz.py sorts them before handing them over
  tab.put(rs, d, tab.wide(rs, Wid{6, 7, 6, 13, 6}), List.sort(~Row, ~tab.le, rs))

# The rest of the output: the group summary, the totals, MAX_LINE_COUNT

def group.go(xs: List<&2, String>, +n: U32, +out: String) -> String:
  match xs:
    case Nil{}: out
    case _ <> Nil{}: out
    case h <> t: Bool.pick(String, U32.is_ge(n, 2), out, group.go(t, U32.add(n, 1), out ++ "/" ++ h))

def group(s: String) -> String:
  # sz.py's group key: the first two components of a file's directory
  String.drop(group.go(String.split(s, '/'), 0, ""), 1n)

def group.after(+a: Row, +b: Row) -> Bool:
  Cmp.is_gt(String.order(group(Row.name(a)), group(Row.name(b))))

def group.le(a: Row, b: Row) -> Bool:
  # rows in group order, so each group is one run of the sorted rows
  Bool.not(group.after(a, b))

def gline(g: String, s: U32, n: U32) -> String:
  # one group of the summary: its lines and how many files they are in
  rpad(g, 30) ++ " : " ++ lpad(U32.show(s), 6) ++ " in " ++ lpad(U32.show(n), 2)
    ++ " files\n"

type Run is Data: Run{text: String, g: String, s: U32, n: U32}

def summary.put(+r: Row, x: Run, +gg: String) -> Run:
  Run{text, g, s, n} = x
  +g2 : String = g
  +nn : U32 = n
  +ss : U32 = s
  +tt : String = text
  Bool.pick(Run, U32.is_eq(nn, 0), Run{tt, gg, Row.lines(r), 1},
    Bool.pick(Run, String.eq(g2, gg), Run{tt, gg, U32.add(ss, Row.lines(r)), U32.add(nn, 1)},
      Run{tt ++ gline(g2, ss, nn), gg, Row.lines(r), 1}))

def summary.fin(x: Run) -> String:
  Run{text, g, s, n} = x
  text ++ gline(g, s, n)

def summary(rs: List<&2, Row>, x: Run) -> String:
  # the groups in order, each summed over its run of the sorted rows
  match rs:
    case Nil{}: summary.fin(x)
    case r <> t:
      +rr : Row = r
      summary(t, summary.put(rr, x, group(Row.name(rr))))

def core(g: String) -> U32:
  # 0 for the directories sz.py leaves out of the core count
  match g:
    case "tinygrad/llm": 0
    case "tinygrad/nn": 0
    case "tinygrad/renderer": 0
    case "tinygrad/runtime": 0
    case "tinygrad/viz": 0
    case _: 1

def core.of(+r: Row) -> U32:
  U32.mul(core(group(Row.name(r))), Row.lines(r))

def core.go(s: U32, r: Row) -> U32:
  U32.add(s, core.of(r))

def core.lines(rs: List<&2, Row>) -> U32:
  List.foldl(~&2, ~Row, ~U32, ~core.go, rs, 0)

def total.go(s: U32, r: Row) -> U32:
  U32.add(s, Row.lines(r))

def total.rs(rs: List<&2, Row>) -> U32:
  List.foldl(~&2, ~Row, ~U32, ~total.go, rs, 0)

def sum.dl(s: F32, r: Row) -> F32:
  F32.add(s, Row.dl(r))

def sum.dl.rs(+rs: List<&2, Row>) -> F32:
  List.foldl(~&2, ~Row, ~F32, ~sum.dl, rs, (0.0 : F32))

def sz.text.stats(+rs: List<&2, Row>) -> String:
  tabulate(rs, 0) ++ "\n\n" ++ summary(List.sort(~Row, ~group.le, rs),
    Run{SNil{}, "", 0, 0}) ++ "\n core lines: " ++ U32.show(core.lines(rs)) ++
    "\ntotal lines: " ++ U32.show(total.rs(rs))

def sz.text.diff(+rs: List<&2, Row>) -> String:
  "### Changes\n```\n" ++ tabulate(rs, 1) ++ "\n\n\ntotal lines changes: " ++
    display_diff(sum.dl.rs(rs)) ++ "\n```"

def sz.text(rs: List<&2, Row>, d: U32) -> String:
  match d:
    case 0: sz.text.stats(rs)
    case _: sz.text.diff(rs)

def num.go(s: String, n: U32) -> U32:
  match s:
    case SNil{}: n
    case SCon{h, t}:
      +c : U32 = Char.to_u32(h)
      num.go(t, U32.add(U32.mul(10, n), Bool.pick(U32, U32.is_ge(c, 48),
        U32.sub(c, 48), 0)))

def num(s: String) -> U32:
  match s:
    case SCon{Chr{45}, SCon{Chr{49}, SNil{}}}: 4294967295
    case SCon{Chr{45}, _}: 0
    case _: num.go(s, 0)

