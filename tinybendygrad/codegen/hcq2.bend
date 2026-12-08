

#    upstream's `view_as` IS ABSENT FROM THE PORT (upstream's is `tinygrad/uop/ops.py:1236`), so that

import Base
import ./../helpers.bend as H
import ./../device.bend as D
import ./../LAWS/spec.bend as S


def HCQ_DEV_NV() -> U32: 1
def HCQ_DEV_QCOM() -> U32: 2
def HCQ_DEV_CUDA() -> U32: 3
def HCQ_DEV_NULL() -> U32: 4
def HCQ_DEV_METAL() -> U32: 5
def HCQ_DEV_AMD() -> U32: 6
def NO_HCQ_DEV() -> U32: 0

def HCQ_DEVS() -> List<&2, U32>:
  [HCQ_DEV_NV(), HCQ_DEV_QCOM(), HCQ_DEV_CUDA(), HCQ_DEV_NULL(), HCQ_DEV_METAL(), HCQ_DEV_AMD()]

def dev_head.name() -> List<&2, String>: ["NV", "QCOM", "CUDA", "NULL", "METAL", "AMD"]

def dev_id.go(+ns: List<&2, String>, +nm: String, +k: U32) -> U32:
  match ns:
    case Nil{}: NO_HCQ_DEV()
    case h <> t: Bool.pick(U32, String.eq(h, nm), U32.add(k, 1), dev_id.go(t, nm, U32.add(k, 1)))

def dev_id(nm: String) -> U32: dev_id.go(dev_head.name(), nm, 0)

def dev_head(ix: String) -> String:
  D.part(ix, 0n)

def cdtype_of(n: U32) -> U32:
  match n:
    case 1: 1
    case 2: 2
    case 4: 4
    case 8: 8
    case _: 0

def cdtype.is(size: U32) -> Bool: Bool.not(U32.is_zero(cdtype_of(size)))

def STAGING_SIZE() -> U32: 134217728
def STAGING_SLOTS() -> U32: 2
def staging_slot_bytes() -> U32: U32.div(STAGING_SIZE(), STAGING_SLOTS())

def staging_chunk(it: U32) -> U32: U32.div(staging_slot_bytes(), it)

type Call is Data:
  Call{k: U32, a: U32, b: U32, c: U32}

type Tr is Data:
  Tr{calls: List<&2, Call>, next: U32, bad_at: U32, seen: U32, refused: Bool}

type Qd is Data:
  Qd{blob: List<&2, U32>, ps: List<&2, U32>}

def W_INT() -> U32: 1
def W_CONST() -> U32: 2
def W_BINARY() -> U32: 3
def W_WORD() -> U32: 4
def W_NOKIND() -> U32: 0

type W is Data:
  W{k: U32, lo: U32, hi: U32, sz: U32, lab: U32}

def W.k(x: W) -> U32:
  match x:
    case W{k, lo, hi, sz, lab}: k

def W.sz(x: W) -> U32:
  match x:
    case W{k, lo, hi, sz, lab}: sz

def W.lab(x: W) -> U32:
  match x:
    case W{k, lo, hi, sz, lab}: lab

type Arg is Data:
  Arg{at: U32, k: U32}

def Arg.at(x: Arg) -> U32:
  match x:
    case Arg{at, k}: at

def Arg.k(x: Arg) -> U32:
  match x:
    case Arg{at, k}: k

# ONE ctypes struct field, hcq2.py:100-101's `(name, offset, size)`.
type Fld is Data:
  Fld{ix: U32, name: String, at: U32, sz: U32}

def Fld.name(x: Fld) -> String:
  match x:
    case Fld{ix, name, at, sz}: name

def Fld.at(x: Fld) -> U32:
  match x:
    case Fld{ix, name, at, sz}: at

def Fld.sz(x: Fld) -> U32:
  match x:
    case Fld{ix, name, at, sz}: sz


def Tr.of() -> Tr: Tr{Nil{}, 0, 0, 0, False{}}

def Tr.calls(t: Tr) -> List<&2, Call>:
  match t:
    case Tr{calls, next, bad_at, seen, refused}: calls

def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next, bad_at, seen, refused}: next

def Tr.seen(t: Tr) -> U32:
  match t:
    case Tr{calls, next, bad_at, seen, refused}: seen

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, bad_at, seen, refused}: refused

def Tr.fail_at(t: Tr, n: U32) -> Tr:
  match t:
    case Tr{calls, next, bad_at, seen, refused}: Tr{calls, next, n, seen, refused}

def Tr.reset(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, bad_at, seen, refused}: Tr{Nil{}, 0, bad_at, seen, False{}}

def Tr.here(t: Tr) -> U32: Tr.next(t)

def Tr.emit.go(+refuse: Bool, +refused: Bool, +k: U32, a: U32, b: U32, c: U32,
               +calls: List<&2, Call>, +next: U32, +bad_at: U32,
               +seen: U32) -> Tr:
  Tr{Bool.pick(List<&2, Call>, refused, calls,
               List.append(&2, Call, calls, [Call{k, a, b, c}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), bad_at,
     Bool.pick(U32, refused, seen, U32.add(seen, 1)),
     Bool.or(refused, refuse)}

def Tr.emit(+k: U32, a: U32, b: U32, c: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, bad_at, seen, refused}:
      Tr.emit.go(False{}, refused, k, a, b, c, calls, next, bad_at, seen)

def Tr.raise(+k: U32, a: U32, b: U32, c: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, +bad_at, +seen, +refused}:
      Tr.emit.go(U32.is_eq(U32.add(seen, 1), bad_at), refused, k, a, b, c,
                 calls, next, bad_at, seen)

def Call.k(x: Call) -> U32:
  match x:
    case Call{k, a, b, c}: k

def Call.a(x: Call) -> U32:
  match x:
    case Call{k, a, b, c}: a

def Call.b(x: Call) -> U32:
  match x:
    case Call{k, a, b, c}: b

def Call.c(x: Call) -> U32:
  match x:
    case Call{k, a, b, c}: c


def Tr.count.go(n: Nat, +k: U32, cs: List<&2, Call>, +got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match cs:
        case Nil{}: got
        case Call{kk, aa, bb, cc} <> t:
          Tr.count.go(m, k, t, U32.add(got, Bool.to_u32(U32.is_eq(kk, k))))

def Tr.count(+k: U32, +cs: List<&2, Call>) -> U32:
  Tr.count.go(List.length(&2, Call, cs), k, cs, 0)

def Tr.seq.put(+c: Call, +k: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, U32.is_eq(Call.k(c), k),
    List.append(&2, U32, acc, [Call.a(c)]), acc)

def Tr.seq.go(n: Nat, +k: U32, cs: List<&2, Call>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{kk, aa, bb, cc} <> t: Tr.seq.go(m, k, t, Tr.seq.put(Call{kk, aa, bb, cc}, k, acc))

def Tr.seq(+k: U32, +cs: List<&2, Call>) -> List<&2, U32>:
  Tr.seq.go(List.length(&2, Call, cs), k, cs, Nil{})

def Tr.has.step.same(+c: Call, +w: Call) -> Bool:
  Bool.and(Bool.and(U32.is_eq(Call.k(c), Call.k(w)), U32.is_eq(Call.a(c), Call.a(w))),
           Bool.and(U32.is_eq(Call.b(c), Call.b(w)), U32.is_eq(Call.c(c), Call.c(w))))

def Tr.has.step.hit(same: Bool, at: Nat) -> Nat:
  match same:
    case True{}: Nat.add(at, 1n)
    case False{}: at

def Tr.has.step(m: Maybe<&2, Call>, +c: Call, at: Nat) -> Nat:
  match m:
    case None{}: at
    case Some{+want}: Tr.has.step.hit(Tr.has.step.same(c, want), at)

def Tr.has.go(n: Nat, +patlen: Nat, cs: List<&2, Call>, +pat: List<&2, Call>,
              +at: Nat) -> Bool:
  match n:
    case 0n: Nat.is_eq(at, patlen)
    case 1n+m:
      match cs:
        case Nil{}: Nat.is_eq(at, patlen)
        case Call{kk, aa, bb, cc} <> t:
          Tr.has.go(m, patlen, t, pat,
                    Tr.has.step(List.get(&2, Call, pat, at), Call{kk, aa, bb, cc}, at))

def Tr.has(+cs: List<&2, Call>, +pat: List<&2, Call>) -> Bool:
  Tr.has.go(List.length(&2, Call, cs), List.length(&2, Call, pat), cs, pat, 0n)

def Call.same(a: Call, b: Call) -> Call: a

def nats_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool: H.u32_list_eq(a, b)

# (tinygrad/helpers.py:21 symbol=to_name) IS that join, and the PORT's own

def to_name.norm(+s: String) -> String:
  String.to_lower(String.join(String.split(s, ':'), "_"))

def to_name.go(parts: List<&2, String>, +acc: List<&2, String>) -> String:
  match parts:
    case Nil{}: String.concat(acc)
    case h <> Nil{}: String.concat(List.append(&2, String, acc, [to_name.norm(h)]))
    case h <> t: to_name.go(t, List.append(&2, String, acc, [String.concat([to_name.norm(h), "_"])]))

def to_name(+parts: List<&2, String>) -> String: to_name.go(parts, Nil{})

def all_in.go(+ds: List<&2, String>, nm: String, hit: Bool) -> Bool:
  match ds:
    case Nil{}: hit
    case h <> t: all_in.go(t, nm, Bool.or(hit, U32.is_ne(dev_id(dev_head(h)), NO_HCQ_DEV())))

def layout.go(n: Nat, +slots: List<&2, U32>, +ks: List<&2, U32>,
              +base: U32, +acc: List<&2, Arg>) -> List<&2, Arg>:
  match n:
    case 0n: acc
    case 1n+m:
      match slots:
        case Nil{}: acc
        case s <> st:
          match ks:
            case Nil{}: acc
            case k <> kt: layout.go(m, st, kt, base,
              List.append(&2, Arg, acc, [Arg{U32.add(base, s), k}]))

def layout(+ks: List<&2, U32>, base: U32) -> List<&2, Arg>:
  layout.go(List.length(&2, U32, ks), D.iter_sig(ks), ks, base, Nil{})

def layout_at.pick(m: Maybe<&2, Arg>) -> U32:
  match m:
    case Some{g}: Arg.at(g)
    case None{}: 0

def layout_off.go(n: Nat, as: List<&2, Arg>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match as:
        case Nil{}: acc
        case a <> t: layout_off.go(m, t, List.append(&2, U32, acc, [Arg.at(a)]))

def layout_k.go(n: Nat, as: List<&2, Arg>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match as:
        case Nil{}: acc
        case a <> t: layout_k.go(m, t, List.append(&2, U32, acc, [Arg.k(a)]))

def PK_PAD() -> U32: 0
def PK_WORD() -> U32: 1
def PK_ERR() -> U32: 2

type Pk is Data:
  Pk{k: U32, n: U32}

def Pk.k(x: Pk) -> U32:
  match x:
    case Pk{k, n}: k

def Pk.n(x: Pk) -> U32:
  match x:
    case Pk{k, n}: n

def pack.pad(n: U32) -> Pk: Pk{PK_PAD(), n}

def pack.word(+k: U32) -> Pk: Pk{PK_WORD(), k}

def end_of.go(n: Nat, +as: List<&2, Arg>, +end: U32) -> U32:
  match n:
    case 0n: end
    case 1n+m:
      match as:
        case Nil{}: end
        case a <> t: end_of.go(m, t, U32.add(Arg.at(a), Arg.k(a)))

def end_of(+as: List<&2, Arg>) -> U32: end_of.go(List.length(&2, Arg, as), as, 0)

def pack.step(gap_zero: Bool, gap: U32, sz: U32, +acc: List<&2, Pk>) -> List<&2, Pk>:
  match gap_zero:
    case True{}: List.append(&2, Pk, acc, [Pk{PK_WORD(), sz}])
    case False{}: List.append(&2, Pk, List.append(&2, Pk, acc, [Pk{PK_PAD(), gap}]), [Pk{PK_WORD(), sz}])

def pack.go(n: Nat, +as: List<&2, Arg>, +end: U32, +acc: List<&2, Pk>) -> List<&2, Pk>:
  match n:
    case 0n: acc
    case 1n+m:
      match as:
        case Nil{}: acc
        case a <> t:
          pack.go(m, t, U32.add(Arg.at(a), Arg.k(a)),
                  pack.step(U32.is_eq(U32.sub(Arg.at(a), end), 0), U32.sub(Arg.at(a), end),
                            Arg.k(a), acc))

def pack.wrap(too_big: Bool, +tail: U32, +ws: List<&2, Pk>) -> List<&2, Pk>:
  match too_big:
    case True{}: [Pk{PK_ERR(), 0}]
    case False{}: List.append(&2, Pk, ws, [Pk{PK_PAD(), tail}])

def pkind(+k: U32) -> String:
  match k:
    case 0: "P"
    case 1: "W"
    case _: "E"

def pk_one(+x: Pk) -> String: String.concat([" ", pkind(Pk.k(x)), U32.show(Pk.n(x))])

def pack_pks(xs: List<&2, Pk>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t: pack_pks(t, List.append(&2, String, acc, [pk_one(x)]))

def fld_at.go(n: Nat, fs: List<&2, Fld>, +nm: String, d: U32) -> U32:
  match n:
    case 0n: d
    case 1n+m:
      match fs:
        case Nil{}: d
        case +f <> t: fld_at.go(m, t, nm, Bool.pick(U32, String.eq(Fld.name(f), nm), Fld.at(f), d))

def fld_sz.go(n: Nat, fs: List<&2, Fld>, +nm: String, d: U32) -> U32:
  match n:
    case 0n: d
    case 1n+m:
      match fs:
        case Nil{}: d
        case +f <> t: fld_sz.go(m, t, nm, Bool.pick(U32, String.eq(Fld.name(f), nm), Fld.sz(f), d))

def fld_sizeof.go(n: Nat, fs: List<&2, Fld>, +last: U32, +size: U32) -> U32:
  match n:
    case 0n: size
    case 1n+m:
      match fs:
        case Nil{}: size
        case +f <> t: fld_sizeof.go(m, t, U32.add(Fld.at(f), Fld.sz(f)),
                                    U32.max(size, U32.add(Fld.at(f), Fld.sz(f))))

def fld_names.go(n: Nat, fs: List<&2, Fld>, +acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+m:
      match fs:
        case Nil{}: acc
        case f <> t: fld_names.go(m, t, List.append(&2, String, acc, [Fld.name(f)]))

def fld_offs.go(n: Nat, fs: List<&2, Fld>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match fs:
        case Nil{}: acc
        case f <> t: fld_offs.go(m, t, List.append(&2, U32, acc, [Fld.at(f)]))

def fld_szlist.go(n: Nat, fs: List<&2, Fld>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match fs:
        case Nil{}: acc
        case f <> t: fld_szlist.go(m, t, List.append(&2, U32, acc, [Fld.sz(f)]))

def fld_real.go(n: Nat, fs: List<&2, Fld>, +got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match fs:
        case Nil{}: got
        case +f <> t: fld_real.go(m, t, U32.add(got, Bool.to_u32(cdtype.is(Fld.sz(f)))))

def fld_cdt.go(n: Nat, fs: List<&2, Fld>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match fs:
        case Nil{}: acc
        case +f <> t: fld_cdt.go(m, t, List.append(&2, U32, acc, [cdtype_of(Fld.sz(f))]))

def fld_name.go(n: Nat, fs: List<&2, Fld>, +at: U32, d: String) -> String:
  match n:
    case 0n: d
    case 1n+m:
      match fs:
        case Nil{}: d
        case +f <> t: fld_name.go(m, t, at, Bool.pick(String, U32.is_eq(Fld.at(f), at), Fld.name(f), d))

def fstr.go(n: Nat, xs: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+m:
      match xs:
        case Nil{}: acc
        case h <> t: fstr.go(m, t, List.append(&2, String, acc, [String.concat([" ", h])]))

def asc.go(n: Nat, +xs: List<&2, U32>, prev: U32) -> Bool:
  match n:
    case 0n: True{}
    case 1n+m:
      match xs:
        case Nil{}: True{}
        case h <> t: asc.go(m, t, h) && U32.is_le(prev, h)

def ush(xs: List<&2, U32>, +sep: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case h <> t: ush(t, sep, List.append(&2, String, acc, [String.concat([sep, U32.show(h)])]))

def joined(+xs: List<&2, U32>, +sep: String) -> String:
  String.drop(String.concat(ush(xs, sep, Nil{})), String.length(sep))

def bstr(+xs: List<&2, U32>) -> String: joined(xs, "")

def brow(nm: String, +xs: List<&2, U32>) -> IO(Unit):
  IO.print(String.concat([nm, "=", bstr(xs)]))


def DEV_N0() -> U32: 1
def DEV_N() -> U32: 2
def Q_COMPUTE() -> U32: 1
type E is Data:
  E{dev: U32, q: U32, w: U32, r: U32}

def E.dev(x: E) -> U32:
  match x:
    case E{dev, q, w, r}: dev

def E.q(x: E) -> U32:
  match x:
    case E{dev, q, w, r}: q

def E.w(x: E) -> U32:
  match x:
    case E{dev, q, w, r}: w

def E.r(x: E) -> U32:
  match x:
    case E{dev, q, w, r}: r

def I_BARRIER() -> U32: 1
def I_WAIT() -> U32: 2
def I_TIMESTAMP() -> U32: 3
def I_STORE() -> U32: 4
def I_BUMP() -> U32: 5
def I_CALL() -> U32: 6
def TIMELINE_MARK() -> U32: 4294967295

type Ins is Data:
  Ins{k: U32, a: U32, b: U32, c: U32}

def Ins.k(x: Ins) -> U32:
  match x:
    case Ins{k, a, b, c}: k

def ikind(+k: U32) -> String:
  match k:
    case 1: "barrier"
    case 2: "wait"
    case 3: "timestamp"
    case _: "store"

def iname(x: Ins) -> String:
  match x:
    case Ins{6, a, b, c}: "call"
    case Ins{k, a, b, c}: String.concat(["INS_", ikind(k)])

def is_pair(+x: E, dev: U32, +q: U32) -> Bool:
  Bool.and(U32.is_eq(E.dev(x), dev), U32.is_eq(E.q(x), q))

def seenq.go(n: Nat, +bs: List<&2, E>, +dev: U32, +q: U32, hit: Bool) -> Bool:
  match n:
    case 0n: hit
    case 1n+m:
      match bs:
        case Nil{}: hit
        case b <> t: seenq.go(m, t, dev, q, Bool.or(hit, is_pair(b, dev, q)))

def seenq(+bs: List<&2, E>, dev: U32, +q: U32) -> Bool: seenq.go(List.length(&2, E, bs), bs, dev, q, False{})

def ehd.at(m: Maybe<&2, E>) -> E:
  match m:
    case Some{g}: g
    case None{}: E{0, 0, 0, 0}

def ehd(+xs: List<&2, E>) -> E: ehd.at(List.head(&2, E, xs))

def qlist.new(+b: E, +t: List<&2, E>, +dev: U32) -> Bool:
  Bool.and(U32.is_eq(E.dev(b), dev), Bool.not(seenq(t, dev, E.q(b))))

def qlist.next(+rest: List<&2, E>, +dev: U32) -> Bool:
  qlist.new(ehd(rest), List.tail(&2, E, rest), dev)

def qlist.go(n: Nat, +rest: List<&2, E>, +dev: U32, +is_new: Bool,
             +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match is_new:
        case True{}: qlist.go(m, List.tail(&2, E, rest), dev,
                               qlist.next(List.tail(&2, E, rest), dev),
                               List.append(&2, U32, acc, [E.q(ehd(rest))]))
        case False{}: qlist.go(m, List.tail(&2, E, rest), dev,
                               qlist.next(List.tail(&2, E, rest), dev), acc)

# THE FLAG OF THE HEAD OF `rest`, which is `qlist.new` against `rest`'s TAIL. The
def qlist(+bs: List<&2, E>, +dev: U32) -> List<&2, U32>:
  qlist.go(List.length(&2, E, bs), bs, dev,
           qlist.new(ehd(bs), List.tail(&2, E, bs), dev), Nil{})

def nq(+bs: List<&2, E>, dev: U32) -> U32: U32.from_nat(List.length(&2, U32, qlist(bs, dev)))

def pseen.go(n: Nat, +ps: List<&2, E>, +x: E, hit: Bool) -> Bool:
  match n:
    case 0n: hit
    case 1n+m:
      match ps:
        case Nil{}: hit
        case p <> t: pseen.go(m, t, x, Bool.or(hit, is_pair(p, E.dev(x), E.q(x))))

def pseen(+ps: List<&2, E>, +x: E) -> Bool: pseen.go(List.length(&2, E, ps), ps, x, False{})

def pairs.go(n: Nat, +qs: List<&2, U32>, +acc: List<&2, E>) -> List<&2, E>:
  match n:
    case 0n: acc
    case 1n+m:
      match qs:
        case Nil{}: acc
        case q <> t: pairs.go(m, t, List.append(&2, E, acc, [E{DEV_N0(), q, 0, 0}]))

def pairs(+bs: List<&2, E>) -> List<&2, E>:
  pairs.go(List.length(&2, U32, qlist(bs, DEV_N0())), qlist(bs, DEV_N0()), Nil{})

def npairs(+bs: List<&2, E>) -> U32: U32.from_nat(List.length(&2, E, pairs(bs)))

def elem.go(n: Nat, +bs: List<&2, E>, +k: U32, +got: E) -> E:
  match n:
    case 0n: got
    case 1n+m:
      match bs:
        case Nil{}: got
        case +b <> t: elem.go(m, t, U32.sub(k, 1), Bool.pick(E, U32.is_zero(k), b, got))

def elem(+bs: List<&2, E>, k: U32) -> E: elem.go(List.length(&2, E, bs), bs, k, E{1, 1, 0, 0})

def qidx.go(n: Nat, +qs: List<&2, U32>, +q: U32, +i: U32, +got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match qs:
        case Nil{}: got
        case h <> t: qidx.go(m, t, q, U32.add(i, 1),
                             Bool.pick(U32, Bool.and(U32.is_eq(h, q), U32.is_zero(got)), U32.add(i, 1), got))

def qidx1(+qs: List<&2, U32>, q: U32) -> U32: qidx.go(List.length(&2, U32, qs), qs, q, 0, 0)

def qidx(+qs: List<&2, U32>, q: U32) -> U32: U32.sub(qidx1(qs, q), 1)

def qsig(+bs: List<&2, E>, dev: U32, q: U32) -> U32: U32.mul(2, qidx(qlist(bs, dev), q))

def stamp_n(+bs: List<&2, E>, +tag: U32, +profile: Bool) -> U32:
  Bool.pick(U32, profile, U32.add(U32.add(nq(bs, DEV_N0()), 1), U32.mul(2, tag)), 0)

def slot_words(+bs: List<&2, E>, profile: Bool) -> U32:
  U32.add(U32.add(nq(bs, DEV_N0()), 1),
          Bool.pick(U32, profile, U32.mul(2, U32.from_nat(List.length(&2, E, bs))), 0))

def peer_slot_words(profile: Bool) -> U32: Bool.pick(U32, profile, 7, 1)

def lasttag.go(n: Nat, +bs: List<&2, E>, +dev: U32, +q: U32, +tag: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match bs:
        case Nil{}: got
        case +b <> t: lasttag.go(m, t, dev, q, U32.add(tag, 1),
                                Bool.pick(U32, is_pair(b, dev, q), tag, got))

def lasttag(+bs: List<&2, E>, dev: U32, q: U32) -> U32:
  lasttag.go(List.length(&2, E, bs), bs, dev, q, 0, 0)


def same_slot(+bs: List<&2, E>, +t: U32, +tag: U32) -> Bool:
  Bool.and(U32.is_lt(t, tag), is_pair(elem(bs, t), E.dev(elem(bs, tag)), E.q(elem(bs, tag))))

def prevt.go(n: Nat, +bs: List<&2, E>, +tag: U32, +t: U32, best: U32) -> U32:
  match n:
    case 0n: best
    case 1n+m: prevt.go(m, bs, tag, U32.add(t, 1),
                  Bool.pick(U32, same_slot(bs, t, tag), t, best))

def prevt(+bs: List<&2, E>, +tag: U32) -> U32: prevt.go(List.length(&2, E, bs), bs, tag, 0, tag)

def prev_or_self(bs: List<&2, E>, tag: U32) -> U32: U32.add(prevt(bs, tag), 1)

def qfirst.go(n: Nat, qs: List<&2, U32>, +got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match qs:
        case Nil{}: got
        case +h <> t: qfirst.go(m, t, Bool.pick(U32, U32.is_zero(got), h, got))

def qfirst(+qs: List<&2, U32>) -> U32: qfirst.go(List.length(&2, U32, qs), qs, 0)


def epi(+bs: List<&2, E>, +dev: U32) -> U32:
  Bool.pick(U32, U32.is_eq(nq(bs, dev), 1), qfirst(qlist(bs, dev)), Q_COMPUTE())

def qname(q: U32) -> String:
  match q:
    case 1: "COMPUTE:0"
    case 2: "COPY:0"
    case _: "COPY:1"

def has_peer(+bs: List<&2, E>) -> Bool: Bool.not(U32.is_zero(U32.from_nat(List.length(&2, E, bs))))

def signs(+bs: List<&2, E>, dev: U32, q: U32) -> Bool:
  Bool.or(Bool.not(U32.is_eq(q, epi(bs, dev))), has_peer(bs))

def sig_tags.go(n: Nat, +ps: List<&2, E>, +bs: List<&2, E>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match ps:
        case Nil{}: acc
        case p <> t: sig_tags.go(m, t, bs,
          Bool.pick(List<&2, U32>, signs(bs, E.dev(p), E.q(p)),
            List.append(&2, U32, acc, [lasttag(bs, E.dev(p), E.q(p))]), acc))

def sig_tags(+bs: List<&2, E>) -> List<&2, U32>:
  sig_tags.go(U32.to_nat(npairs(bs)), pairs(bs), bs, Nil{})

def member.go(n: Nat, xs: List<&2, U32>, +x: U32, hit: Bool) -> Bool:
  match n:
    case 0n: hit
    case 1n+m:
      match xs:
        case Nil{}: hit
        case h <> t: member.go(m, t, x, Bool.or(hit, U32.is_eq(h, x)))

def member(+xs: List<&2, U32>, x: U32) -> Bool: member.go(List.length(&2, U32, xs), xs, x, False{})


def overlaps(+bs: List<&2, E>, +i: U32, +t: U32) -> Bool:
  Bool.or(Bool.or(U32.is_eq(E.r(elem(bs, i)), E.w(elem(bs, t))),
                  U32.is_eq(E.w(elem(bs, i)), E.w(elem(bs, t)))),
          U32.is_eq(E.w(elem(bs, i)), E.r(elem(bs, t))))

def deps.go(n: Nat, +bs: List<&2, E>, +i: U32, +t: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: deps.go(m, bs, i, U32.add(t, 1),
                 Bool.pick(List<&2, U32>, Bool.and(U32.is_lt(t, i), overlaps(bs, i, t)),
                   List.append(&2, U32, acc, [t]), acc))

def deps(+bs: List<&2, E>, i: U32) -> List<&2, U32>:
  deps.go(List.length(&2, E, bs), bs, i, 0, Nil{})

def prodq.go(n: Nat, +ds: List<&2, U32>, +bs: List<&2, E>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match ds:
        case Nil{}: acc
        case d <> t: prodq.go(m, t, bs,
                 Bool.pick(List<&2, U32>, Bool.not(member(acc, E.q(elem(bs, d)))),
                   List.append(&2, U32, acc, [E.q(elem(bs, d))]), acc))

def latest(+bs: List<&2, E>, +i: U32) -> List<&2, U32>:
  prodq.go(List.length(&2, U32, deps(bs, i)), deps(bs, i), bs, Nil{})

def maxdep.go(n: Nat, +ds: List<&2, U32>, +bs: List<&2, E>, +q: U32, +best: U32) -> U32:
  match n:
    case 0n: best
    case 1n+m:
      match ds:
        case Nil{}: best
        case d <> t: maxdep.go(m, t, bs, q,
                 Bool.pick(U32, U32.is_eq(E.q(elem(bs, d)), q), U32.max(best, d), best))

def maxdep(+bs: List<&2, E>, +i: U32, q: U32) -> U32: maxdep.go(List.length(&2, U32, deps(bs, i)), deps(bs, i), bs, q, 0)

def waits.go(n: Nat, +ls: List<&2, U32>, +bs: List<&2, E>, +i: U32, +acc: List<&2, Ins>) -> List<&2, Ins>:
  match n:
    case 0n: acc
    case 1n+m:
      match ls:
        case Nil{}: acc
        case q <> t: waits.go(m, t, bs, i,
                 List.append(&2, Ins, acc, [Ins{I_WAIT(), qsig(bs, DEV_N0(), q),
                                               U32.add(maxdep(bs, i, q), 1), 0}]))

def waits(+bs: List<&2, E>, +i: U32) -> List<&2, Ins>: waits.go(List.length(&2, U32, latest(bs, i)), latest(bs, i), bs, i, Nil{})


def start_n(dev: U32) -> U32: Bool.pick(U32, U32.is_eq(dev, DEV_N0()), 3, 2)

def start.go(n: Nat, +acc: List<&2, Ins>, +dev: U32, +k: U32, first: Bool) -> List<&2, Ins>:
  match n:
    case 0n: acc
    case 1n+m:
      match first:
        case True{}: start.go(m, List.append(&2, Ins, acc, [Ins{I_BARRIER(), 0, 0, 0}]),
                               dev, k, False{})
        case False{}: start.go(m, List.append(&2, Ins, acc, [Ins{I_WAIT(), TIMELINE_MARK(), dev, 0}]),
                               dev, U32.add(k, 1), False{})

def start_ins(+dev: U32) -> List<&2, Ins>:
  start.go(U32.to_nat(start_n(dev)), Nil{}, dev, 0, True{})


def cat2(+a: List<&2, Ins>, +b: List<&2, Ins>) -> List<&2, Ins>: List.concat(&2, Ins, [a, b])

def pre_ts(+bs: List<&2, E>, tag: U32, +profile: Bool, +acc: List<&2, Ins>) -> List<&2, Ins>:
  Bool.pick(List<&2, Ins>, profile,
    List.append(&2, Ins, acc, [Ins{I_TIMESTAMP(), stamp_n(bs, tag, profile), 0, 0}]), acc)

def post_ts(+bs: List<&2, E>, tag: U32, +profile: Bool, +acc: List<&2, Ins>) -> List<&2, Ins>:
  Bool.pick(List<&2, Ins>, profile,
    List.append(&2, Ins, acc, [Ins{I_TIMESTAMP(), U32.add(stamp_n(bs, tag, profile), 1), 0, 0}]), acc)

def signal_at(+bs: List<&2, E>, +tag: U32, +acc: List<&2, Ins>) -> List<&2, Ins>:
  Bool.pick(List<&2, Ins>, member(sig_tags(bs), tag),
    List.append(&2, Ins, acc, [Ins{I_STORE(), qsig(bs, DEV_N0(), E.q(elem(bs, tag))),
                                       U32.add(tag, 1), 0}]), acc)

def call_block(+bs: List<&2, E>, +tag: U32, +profile: Bool) -> List<&2, Ins>:
  signal_at(bs, tag,
    post_ts(bs, tag, profile,
      List.append(&2, Ins, pre_ts(bs, tag, profile, waits(bs, tag)),
                  [Ins{I_CALL(), tag, 0, 0}])))

def pair_tags.go(n: Nat, +bs: List<&2, E>, +p: E, +t: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: pair_tags.go(m, bs, p, U32.add(t, 1),
                 Bool.pick(List<&2, U32>, is_pair(elem(bs, t), E.dev(p), E.q(p)),
                   List.append(&2, U32, acc, [t]), acc))

def pair_tags(+bs: List<&2, E>, +p: E) -> List<&2, U32>:
  pair_tags.go(List.length(&2, E, bs), bs, p, 0, Nil{})

def blocks_of.go(n: Nat, +ts: List<&2, U32>, +bs: List<&2, E>, +profile: Bool,
                 +acc: List<&2, Ins>) -> List<&2, Ins>:
  match n:
    case 0n: acc
    case 1n+m:
      match ts:
        case Nil{}: acc
        case t <> rest: blocks_of.go(m, rest, bs, profile,
                           List.concat(&2, Ins, [acc, call_block(bs, t, profile)]))

def blocks_of(+ts: List<&2, U32>, +bs: List<&2, E>, profile: Bool) -> List<&2, Ins>:
  blocks_of.go(List.length(&2, U32, ts), ts, bs, profile, Nil{})


def epi_waits_n(+bs: List<&2, E>, +dev: U32) -> U32:
  Bool.pick(U32, U32.is_eq(dev, DEV_N0()), U32.sub(nq(bs, dev), 1), npairs(bs))

def tl_wait(dev: U32) -> Ins: Ins{I_WAIT(), TIMELINE_MARK(), dev, 0}

def times.go(n: Nat, +acc: List<&2, Ins>, +dev: U32) -> List<&2, Ins>:
  match n:
    case 0n: acc
    case 1n+m: times.go(m, List.append(&2, Ins, acc, [tl_wait(dev)]), dev)

def times(n: U32, dev: U32) -> List<&2, Ins>: times.go(U32.to_nat(n), Nil{}, dev)

def bump(dev: U32) -> Ins: Ins{I_BUMP(), TIMELINE_MARK(), dev, 1}

def epi_tail(+bs: List<&2, E>, +dev: U32) -> List<&2, Ins>:
  List.concat(&2, Ins, [times(epi_waits_n(bs, dev), dev), [bump(dev)]])


def is_epi_pair(+bs: List<&2, E>, +p: E) -> Bool:
  Bool.and(U32.is_eq(E.dev(p), DEV_N0()), U32.is_eq(E.q(p), epi(bs, DEV_N0())))

def queue_tail(+bs: List<&2, E>, +p: E, +acc: List<&2, Ins>) -> List<&2, Ins>:
  Bool.pick(List<&2, Ins>, is_epi_pair(bs, p), cat2(acc, epi_tail(bs, DEV_N0())), acc)

def queue_of(+bs: List<&2, E>, +p: E, profile: Bool) -> List<&2, Ins>:
  queue_tail(bs, p, cat2(start_ins(E.dev(p)), blocks_of(pair_tags(bs, p), bs, profile)))

def pair_streams.go(n: Nat, +ps: List<&2, E>, +bs: List<&2, E>, +profile: Bool,
                    +acc: List<&2, Ins>) -> List<&2, Ins>:
  match n:
    case 0n: acc
    case 1n+m:
      match ps:
        case Nil{}: acc
        case p <> t: pair_streams.go(m, t, bs, profile,
                         List.concat(&2, Ins, [acc, queue_of(bs, p, profile)]))

# :281 -- the peer device's epilogue queue gets `_start_ins` because it is empty.
def peer_epilogue(+bs: List<&2, E>, profile: Bool) -> List<&2, Ins>:
  cat2(cat2(start_ins(DEV_N()), times(epi_waits_n(bs, DEV_N()), DEV_N())), [bump(DEV_N())])

def queues_of(+bs: List<&2, E>, +profile: Bool) -> List<&2, Ins>:
  List.concat(&2, Ins, [pair_streams.go(U32.to_nat(npairs(bs)), pairs(bs), bs, profile, Nil{}),
                        peer_epilogue(bs, profile)])

def count_kind.go(n: Nat, +xs: List<&2, Ins>, +k: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match xs:
        case Nil{}: got
        case x <> t: count_kind.go(m, t, k, U32.add(got, Bool.to_u32(U32.is_eq(Ins.k(x), k))))

def count_kind(+xs: List<&2, Ins>, k: U32) -> U32: count_kind.go(List.length(&2, Ins, xs), xs, k, 0)

def npairs_device(+bs: List<&2, E>) -> U32: npairs(bs)

def prev_list.go(n: Nat, +bs: List<&2, E>, +tag: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m: prev_list.go(m, bs, U32.add(tag, 1),
                 List.append(&2, U32, acc, [prev_or_self(bs, tag)]))

def prev_none_n.go(n: Nat, +bs: List<&2, E>, +tag: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m: prev_none_n.go(m, bs, U32.add(tag, 1),
                  U32.add(got, Bool.to_u32(U32.is_eq(prevt(bs, tag), tag))))

def prev_last_of(+bs: List<&2, E>, +tag: U32) -> U32:
  Bool.pick(U32, U32.is_eq(prevt(bs, tag), tag), 0, prevt(bs, tag))

def prev_list(+bs: List<&2, E>) -> List<&2, U32>:
  prev_list.go(List.length(&2, E, bs), bs, 0, Nil{})

def call_between_stamps.step(x: Ins, seen_ts: Bool) -> Bool:
  Bool.or(seen_ts, U32.is_eq(Ins.k(x), I_TIMESTAMP()))

def call_between_stamps.keep(x: Ins, seen_ts: Bool, inside: Bool) -> Bool:
  Bool.or(inside, Bool.and(seen_ts, U32.is_eq(Ins.k(x), I_CALL())))

def call_between_stamps.go(n: Nat, +xs: List<&2, Ins>, +seen_ts: Bool, inside: Bool) -> Bool:
  match n:
    case 0n: inside
    case 1n+m:
      match xs:
        case Nil{}: inside
        case x <> t: call_between_stamps.go(m, t, call_between_stamps.step(x, seen_ts),
                                              call_between_stamps.keep(x, seen_ts, inside))

def ins_str.go(n: Nat, +xs: List<&2, Ins>, +acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+m:
      match xs:
        case Nil{}: acc
        case +x <> t: ins_str.go(m, t, List.append(&2, String, acc, [String.concat([" ", iname(x)])]))

def head_of.at(m: Maybe<&2, U32>) -> U32:
  match m:
    case Some{g}: g
    case None{}: 0

type Al is Data:
  Al{has_name: Bool, name: String, dev: String, dev_ix: U32, n: U32, dt: S.Dt}

type Bz is Data:
  Bz{ar: D.Bar, level: U32, kind: U32, buf: U32, nb: U32, dev: String}

def HCQ_RUNTIME_DEV() -> String: "CPU"

def bz_max1(+n: U32) -> U32:
  Bool.pick(U32, U32.is_zero(n), 1, n)

# `BufferSpec(cpu_access=True)` -- the ALLOCATION path's spec (device.py:88's
def bz_spec() -> D.Bspec:
  D.Bspec{False{}, True{}, False{}, False{}, False{}}

# cpu_access=True)` (device.py:414).
def bz_tl_spec() -> D.Bspec:
  D.Bspec{True{}, True{}, True{}, False{}, False{}}

def bz_new(+ar: D.Bar, dev_ix: U32, n: U32, dt: S.Dt, sp: D.Bspec) -> D.BFound:
  D.bnew(ar, D.root(dev_ix, n, dt, sp))

def bz_unnamed2(f: D.BFound, dev: String, n: U32, dt: S.Dt) -> Bz:
  match f:
    case D.BFound{ar, i}: Bz{ar, 0, 2, i, U32.mul(n, S.Dt.itemsize(dt)), dev}

def bz_unnamed(+ar: D.Bar, +dev: String, +dev_ix: U32, +n: U32, +dt: S.Dt) -> Bz:
  bz_unnamed2(bz_new(ar, dev_ix, n, dt, D.spec()), dev, n, dt)

def bz_alloc2(f: D.BFound, n2: U32, dt: S.Dt) -> Bz:
  match f:
    case D.BFound{ar, i}: Bz{ar, 4, 2, i, U32.mul(n2, S.Dt.itemsize(dt)), HCQ_RUNTIME_DEV()}

def bz_alloc(+ar: D.Bar, +dev_ix: U32, +n: U32, +dt: S.Dt) -> Bz:
  bz_alloc2(bz_new(ar, dev_ix, bz_max1(n), dt, bz_spec()), bz_max1(n), dt)

def bz_hit2(nb: U32, ar: D.Bar, level: U32, kind: U32, buf: U32) -> Bz:
  Bz{ar, level, kind, buf, nb, HCQ_RUNTIME_DEV()}

def bz_nb(+ar: D.Bar, buf: U32) -> U32:
  D.nbytes(ar, buf)

def bz_pick(+level: U32, +kind: U32, +buf: U32, +nb: U32, +ar: D.Bar,
            +dev_ix: U32, +n: U32, +dt: S.Dt) -> Bz:
  match level:
    case 1: bz_hit2(nb, ar, 1, kind, buf)
    case 2: bz_hit2(nb, ar, 2, kind, buf)
    case 3: bz_hit2(nb, ar, 3, 2, buf)
    case _: bz_alloc(ar, dev_ix, n, dt)

def bz_of(r: D.LkRes, +ar: D.Bar, +dev_ix: U32, +n: U32, +dt: S.Dt) -> Bz:
  match r:
    case D.LkRes{level, kind, +buf}:
      bz_pick(level, kind, buf, bz_nb(ar, buf), ar, dev_ix, n, dt)

def bz_named(+regs: List<&2, D.Lk>, +hook: D.Hook, +ar: D.Bar, +name: String,
             +dev: String, +dev_ix: U32, +n: U32, +dt: S.Dt) -> Bz:
  bz_of(D.link_resolve(regs, Maybe.pure(&2, String, name), dev, hook),
        ar, dev_ix, n, dt)

def bz_ix_cpu() -> U32: 7
def bz_tl_arena2(f: D.BFound) -> D.Bar:
  match f:
    case D.BFound{ar, i}: ar

def bz_reg_dev() -> List<&2, D.Lk>: [D.Lk{D.to_name(["CPU", "mine"]), 0, 2}]
def bz_al_n(name: String, dev: String, dev_ix: U32, n: U32) -> Al:
  Al{True{}, name, dev, dev_ix, n, S.uint8()}
