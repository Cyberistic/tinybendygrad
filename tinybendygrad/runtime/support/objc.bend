
#



# `ops_metal.py:86` binds BOTH `objc_msgSend` AND `sel_registerName` on
import Base


def CT_VOID() -> U32: 0
def CT_ID() -> U32: 1
def CT_I32() -> U32: 2
def CT_U32() -> U32: 3
def CT_U64() -> U32: 4
def CT_BOOL() -> U32: 5
def CT_CHARP() -> U32: 6
def CT_CLASS() -> U32: 7
def CT_INST() -> U32: 8

def POOL_PUSH() -> String: "objc_autoreleasePoolPush"
def POOL_POP() -> String: "objc_autoreleasePoolPop"
def SYM_MSGSEND() -> String: "objc_msgSend"
def SYM_SELNAME() -> String: "sel_registerName"
def SYM_GETCLASS() -> String: "objc_getClass"
def SYM_DDCREATE() -> String: "dispatch_data_create"


def is_colon(c: Char) -> Bool: Char.is_eq(c, ':')

# step 1: drop every leading and trailing colon.
def mangle.ltrim(+cs: List<&2, Char>) -> List<&2, Char>:
  match cs:
    case Nil{}: Nil{}
    case c <> t: Bool.pick(List<&2, Char>, is_colon(c), mangle.ltrim(t), cs)

# `+cs` is read twice in ONE expression, so both copies are spelled. The guard is
def mangle.rtrim.go(+c: Char, +t: List<&2, Char>, +r: List<&2, Char>) -> List<&2, Char>:
  Bool.pick(List<&2, Char>, Bool.and(is_colon(c), List.is_empty(&2, Char, t)), Nil{}, c <> r)

def mangle.rtrim(cs: List<&2, Char>) -> List<&2, Char>:
  match cs:
    case Nil{}: Nil{}
    case +c <> +t: mangle.rtrim.go(c, t, mangle.rtrim(t))

# step 2: every colon that survives becomes an underscore.
def mangle.colons(+cs: List<&2, Char>) -> List<&2, Char>:
  match cs:
    case Nil{}: Nil{}
    case c <> t: Bool.pick(Char, is_colon(c), '_', c) <> mangle.colons(t)

def mangle(s: String) -> String:
  String.from_list(mangle.colons(mangle.rtrim(mangle.ltrim(String.to_list(s)))))

def mangle.reversed(s: String) -> String:
  String.from_list(mangle.rtrim(mangle.ltrim(mangle.colons(String.to_list(s)))))


type SelRow is Data:
  SelRow{name: String, ix: U32}

type Sels is Data:
  Sels{ix: List<&2, SelRow>, next: U32, miss: U32, hit: U32}

def sel.found(+xs: List<&2, SelRow>, +s: String, +i: U32) -> U32:
  match xs:
    case Nil{}: 0
    case SelRow{n, j} <> t: Bool.pick(U32, String.eq(n, s), i, sel.found(t, s, U32.add(i, 1)))

# "is `s` present?", which is NOT `getsel_ix == 0` -- see getsel_ix.
def sel.hit(+xs: List<&2, SelRow>, +s: String) -> Bool:
  match xs:
    case Nil{}: False{}
    case SelRow{n, _} <> t: Bool.or(String.eq(n, s), sel.hit(t, s))

def sel.put(+xs: List<&2, SelRow>, +s: String, +next: U32, +miss: U32, +hit: U32) -> Sels:
  Bool.pick(Sels, sel.hit(xs, s),
            Sels{xs, next, miss, U32.add(hit, 1)},
            Sels{List.append(&2, SelRow, xs, [SelRow{s, next}]), U32.add(next, 1),
                 U32.add(miss, 1), hit})

def Sels.of() -> Sels: Sels{Nil{}, 0, 0, 0}

def Sels.ix(t: Sels) -> List<&2, SelRow>:
  match t:
    case Sels{ix, next, miss, hit}: ix
def Sels.next(t: Sels) -> U32:
  match t:
    case Sels{ix, next, miss, hit}: next
def Sels.miss(t: Sels) -> U32:
  match t:
    case Sels{ix, next, miss, hit}: miss
def Sels.hit(t: Sels) -> U32:
  match t:
    case Sels{ix, next, miss, hit}: hit

def Sels.count(t: Sels) -> U32: Sels.next(t)

def getsel(s: String, +t: Sels) -> Sels: sel.put(Sels.ix(t), s, Sels.next(t), Sels.miss(t), Sels.hit(t))

# the SEL id, which is this port's own REGISTRY INDEX (see the Sels header).
def getsel_ix(+s: String, +t: Sels) -> U32:
  Bool.pick(U32, sel.hit(Sels.ix(t), s), U32.add(sel.found(Sels.ix(t), s, 0), 1), 0)

def names.go(n: Nat, +xs: List<&2, SelRow>, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+m:
      match xs:
        case Nil{}: acc
        case SelRow{nm, ix} <> t: names.go(m, t, List.append(&2, String, acc, [nm]))

def Sels.names(+t: Sels) -> List<&2, String>:
  names.go(List.length(&2, SelRow, Sels.ix(t)), Sels.ix(t), Nil{})

type Msg is Data:
  Msg{sel: String, ret: U32, args: List<&2, U32>, retain: Bool, clsmeth: Bool}

def Msg.of(sel: String) -> Msg: Msg{sel, CT_ID(), Nil{}, False{}, False{}}
def Msg.sel(m: Msg) -> String:
  match m:
    case Msg{sel, ret, args, retain, clsmeth}: sel
def Msg.ret(m: Msg) -> U32:
  match m:
    case Msg{sel, ret, args, retain, clsmeth}: ret
def Msg.args(m: Msg) -> List<&2, U32>:
  match m:
    case Msg{sel, ret, args, retain, clsmeth}: args
def Msg.retain(m: Msg) -> Bool:
  match m:
    case Msg{sel, ret, args, retain, clsmeth}: retain
def Msg.clsmeth(m: Msg) -> Bool:
  match m:
    case Msg{sel, ret, args, retain, clsmeth}: clsmeth


def msg_argtypes(declared: List<&2, U32>) -> List<&2, U32>:
  match declared:
    case Nil{}: Nil{}
    case d <> r: List.append(&2, U32, [CT_ID(), CT_ID()], declared)

# `:36` -- what the sender is told. `[]` when nothing was declared.
def Msg.argtypes(m: Msg) -> List<&2, U32>: msg_argtypes(Msg.args(m))

def msg_argc(declared: List<&2, U32>) -> U32:
  match declared:
    case Nil{}: 0
    case d <> r: U32.add(2, U32.from_nat(List.length(&2, U32, declared)))

# `cstyle.py:268` emits an `extern` for each. A device program that sent

def msg_recv.is_cls(m: Msg) -> Bool: Msg.clsmeth(m)

def msg_receiver(inst: U32, cls: U32, clsmeth: Bool) -> U32: Bool.pick(U32, clsmeth, cls, inst)

# the argument vector :37 builds. `slot` 0 is the receiver, 1 the selector.
def msg_args(recv: U32, sel: U32, args: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, [recv, sel], args)

def msg_argv_len(args: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, args))


type Call is Data:
  Call{sym: String, a0: U32, a1: U32, a2: U32}

type Tr is Data:
  Tr{calls: List<&2, Call>, next: U32}

def Tr.of() -> Tr: Tr{Nil{}, 0}
def Tr.calls(t: Tr) -> List<&2, Call>:
  match t:
    case Tr{calls, next}: calls
def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next}: next

def Tr.emit(sym: String, a0: U32, a1: U32, a2: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next}: Tr{List.append(&2, Call, calls, [Call{sym, a0, a1, a2}]), U32.add(next, 1)}

def Tr.sel(name: String, t: Tr) -> Tr: Tr.emit(SYM_SELNAME(), 0, 0, 0, t)

def Tr.send(recv: U32, sel_ix: U32, nargs: U32, t: Tr) -> Tr:
  Tr.emit(SYM_MSGSEND(), recv, sel_ix, nargs, t)

# `msg(...)(ptr, *args)` end to end: lookup, then send, in that order.
def msg(recv: U32, +m: Msg, sel_ix: U32, t: Tr) -> Tr:
  Tr.send(recv, sel_ix, msg_argc(Msg.args(m)), Tr.sel(Msg.sel(m), t))

def s_two_calls(t: Tr) -> U32: U32.from_nat(List.length(&2, Call, Tr.calls(t)))


type Idr is Data:
  Idr{ptr: U32, retain: Bool}

def Idr.of(p: U32) -> Idr: Idr{p, False{}}
def Idr.ptr(r: Idr) -> U32:
  match r:
    case Idr{ptr, retain}: ptr
def Idr.retain(r: Idr) -> Bool:
  match r:
    case Idr{ptr, retain}: retain

def Idr.eq(a: Idr, b: Idr) -> Bool: U32.is_eq(Idr.ptr(a), Idr.ptr(b))

# :16 `retained()` -- set the flag, return SELF. No call is sent.
def Idr.retained(r: Idr) -> Idr: Idr{Idr.ptr(r), True{}}

type Owned is Data:
  Owned{tr: Tr, r: Idr}

def Idr.own(+r: Idr, t: Tr) -> Owned: Owned{msg(Idr.ptr(r), Msg.of("retain"), 0, t), Idr.retained(r)}

def Idr.release(+r: Idr, t: Tr) -> Tr: msg(Idr.ptr(r), Msg.of("release"), 0, t)

def Idr.finalize(+r: Idr, is_finalizing: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, Bool.and(Idr.retain(r), Bool.not(is_finalizing)), Idr.release(r, t), t)

# :23 `returns_retained(f)` -- flag the RESULT. `Msg.retain` (:38) selects it.
def Owned.of(tr: Tr, +r: Idr, m: Msg) -> Owned: Owned{tr, Bool.pick(Idr, Msg.retain(m), Idr.retained(r), r)}


type Meth is Data:
  Meth{sel: String, ret: U32, args: List<&2, U32>, retain: Bool, clsmeth: Bool}

def Meth.of(sel: String, ret: U32, args: List<&2, U32>) -> Meth: Meth{sel, ret, args, False{}, False{}}
def Meth.sel(m: Meth) -> String:
  match m:
    case Meth{sel, ret, args, retain, clsmeth}: sel
def Meth.ret(m: Meth) -> U32:
  match m:
    case Meth{sel, ret, args, retain, clsmeth}: ret
def Meth.args(m: Meth) -> List<&2, U32>:
  match m:
    case Meth{sel, ret, args, retain, clsmeth}: args
def Meth.retain(m: Meth) -> Bool:
  match m:
    case Meth{sel, ret, args, retain, clsmeth}: retain
def Meth.clsmeth(m: Meth) -> Bool:
  match m:
    case Meth{sel, ret, args, retain, clsmeth}: clsmeth

# :70 -- the mangled name is the attribute name. There is nothing else to it.
def Meth.name(+m: Meth) -> String: mangle(Meth.sel(m))

def subst(+t: U32) -> U32: Bool.pick(U32, U32.is_eq(t, CT_INST()), CT_CLASS(), t)

def subst_list(+xs: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: Nil{}
    case t <> r: subst(t) <> subst_list(r)

# :71 `cls if m[1] == 'instancetype' else m[1]`, `*m[3:]` for the rest.
def Meth.msg(+m: Meth) -> Msg:
  Msg{Meth.sel(m), subst(Meth.ret(m)), subst_list(Meth.args(m)),
       Meth.retain(m), Meth.clsmeth(m)}

def meth_seen(+out: List<&2, Meth>, +nm: String) -> Bool:
  match out:
    case Nil{}: False{}
    case Meth{sel, ret, args, retain, clsmeth} <> t:
      Bool.or(String.eq(Meth.name(Meth{sel, ret, args, retain, clsmeth}), nm), meth_seen(t, nm))

def inh.go(n: Nat, +ms: List<&2, Meth>, +out: List<&2, Meth>) -> List<&2, Meth>:
  match n:
    case 0n: out
    case 1n+m:
      match ms:
        case Nil{}: out
        case Meth{sel, ret, args, retain, clsmeth} <> t:
          inh.go(m, t, Bool.pick(List<&2, Meth>,
                                 meth_seen(out, mangle(sel)),
                                 out, List.append(&2, Meth, out, [Meth{sel, ret, args, retain, clsmeth}])))

# READING THE TRACE. Three readers and a subsequence-free index, which is all

def Call.sym(c: Call) -> String:
  match c:
    case Call{sym, a0, a1, a2}: sym
def Call.a0(c: Call) -> U32:
  match c:
    case Call{sym, a0, a1, a2}: a0
def Call.a1(c: Call) -> U32:
  match c:
    case Call{sym, a0, a1, a2}: a1
def Call.a2(c: Call) -> U32:
  match c:
    case Call{sym, a0, a1, a2}: a2

# `Tr.at` answers a `Maybe`, because an index past the end is not a slot and a
def Tr.at(t: Tr, k: U32) -> Maybe<&2, Call>:
  List.get(&2, Call, Tr.calls(t), U32.to_nat(k))

def Tr.a0(+t: Tr, k: U32) -> U32:
  Maybe.default(&2, U32, Maybe.map(&2, Call, U32, Call.a0, Tr.at(t, k)), 4294967295)

def Tr.a1(+t: Tr, k: U32) -> U32:
  Maybe.default(&2, U32, Maybe.map(&2, Call, U32, Call.a1, Tr.at(t, k)), 4294967295)

def Tr.sym_at(+t: Tr, k: U32) -> String:
  Maybe.default(&2, String, Maybe.map(&2, Call, String, Call.sym, Tr.at(t, k)), "MISSING")

def Tr.sym_ok(+t: Tr, k: U32) -> Bool:
  Maybe.is_some(&2, Call, Tr.at(t, k))

def syms.go(n: Nat, +cs: List<&2, Call>, acc: List<&2, String>) -> List<&2, String>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case c <> t: syms.go(m, t, List.append(&2, String, acc, [Call.sym(c)]))

def Tr.syms(+t: Tr) -> List<&2, String>: syms.go(U32.to_nat(Tr.next(t)), Tr.calls(t), Nil{})

