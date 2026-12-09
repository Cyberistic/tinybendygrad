# gates/fixtures/objc.bend -- the instrument moved out of `tinybendygrad/runtime/support/objc.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/objc.bend as P

def mangle(s: String) -> String:
  String.from_list(P.mangle.colons(P.mangle.rtrim(P.mangle.ltrim(String.to_list(s)))))

def sel.found(+xs: List<&2, P.SelRow>, +s: String, +i: U32) -> U32:
  match xs:
    case Nil{}: 0
    case P.SelRow{n, j} <> t: Bool.pick(U32, String.eq(n, s), i, sel.found(t, s, U32.add(i, 1)))

def sel.hit(+xs: List<&2, P.SelRow>, +s: String) -> Bool:
  match xs:
    case Nil{}: False{}
    case P.SelRow{n, _} <> t: Bool.or(String.eq(n, s), sel.hit(t, s))

def sel.put(+xs: List<&2, P.SelRow>, +s: String, +next: U32, +miss: U32, +hit: U32) -> P.Sels:
  Bool.pick(P.Sels, sel.hit(xs, s),
            P.Sels{xs, next, miss, U32.add(hit, 1)},
            P.Sels{List.append(&2, P.SelRow, xs, [P.SelRow{s, next}]), U32.add(next, 1),
                 U32.add(miss, 1), hit})

def Sels.miss(t: P.Sels) -> U32:
  match t:
    case P.Sels{ix, next, miss, hit}: miss

def Sels.hit(t: P.Sels) -> U32:
  match t:
    case P.Sels{ix, next, miss, hit}: hit

def getsel(s: String, +t: P.Sels) -> P.Sels: sel.put(P.Sels.ix(t), s, P.Sels.next(t), Sels.miss(t), Sels.hit(t))

def getsel_ix(+s: String, +t: P.Sels) -> U32:
  Bool.pick(U32, sel.hit(P.Sels.ix(t), s), U32.add(sel.found(P.Sels.ix(t), s, 0), 1), 0)

def msg_receiver(inst: U32, cls: U32, clsmeth: Bool) -> U32: Bool.pick(U32, clsmeth, cls, inst)

def msg_args(recv: U32, sel: U32, args: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, [recv, sel], args)

def msg_argv_len(args: List<&2, U32>) -> U32: U32.from_nat(List.length(&2, U32, args))

def s_two_calls(t: P.Tr) -> U32: U32.from_nat(List.length(&2, P.Call, P.Tr.calls(t)))

def Meth.name(+m: P.Meth) -> String: mangle(P.Meth.sel(m))

def meth_seen(+out: List<&2, P.Meth>, +nm: String) -> Bool:
  match out:
    case Nil{}: False{}
    case P.Meth{sel, ret, args, retain, clsmeth} <> t:
      Bool.or(String.eq(Meth.name(P.Meth{sel, ret, args, retain, clsmeth}), nm), meth_seen(t, nm))

def inh.go(n: Nat, +ms: List<&2, P.Meth>, +out: List<&2, P.Meth>) -> List<&2, P.Meth>:
  match n:
    case 0n: out
    case 1n+m:
      match ms:
        case Nil{}: out
        case P.Meth{sel, ret, args, retain, clsmeth} <> t:
          inh.go(m, t, Bool.pick(List<&2, P.Meth>,
                                 meth_seen(out, mangle(sel)),
                                 out, List.append(&2, P.Meth, out, [P.Meth{sel, ret, args, retain, clsmeth}])))
