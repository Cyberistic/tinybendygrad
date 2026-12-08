
#   TODO(p3) amd.py:34 -- `getattr(tinygrad.runtime.autogen.am, submod)`.
import Base


def getbits.width(end: U32, start: U32) -> U32: U32.add(U32.sub(end, start), 1)

def getbits.mask(+width: U32) -> U32:
  Bool.pick(U32, U32.is_ge(width, 32), 4294967295, U32.sub(U32.shln(1, U32.to_nat(width)), 1))

def getbits(+val: U32, +start: U32, +end: U32) -> U32:
  U32.and(U32.shrn(val, U32.to_nat(start)), getbits.mask(getbits.width(end, start)))

def hd(+xs: List<&2, U32>) -> U32: Maybe.default(&2, U32, List.head(&2, U32, xs), 0)

def tl(+xs: List<&2, U32>) -> List<&2, U32>: List.tail(&2, U32, xs)

# `AMDReg.encode(kwargs)`: `functools.reduce(int.__or__, (value <<

def enc.go(+vals: List<&2, U32>, +starts: List<&2, U32>, +acc: U32) -> U32:
  match vals:
    case Nil{}: acc
    case +v <> vs:
      match starts:
        case Nil{}: acc
        case +s <> ss: enc.go(vs, ss, U32.or(acc, U32.shln(v, U32.to_nat(s))))

def AMDReg.encode(+vals: List<&2, U32>, +starts: List<&2, U32>) -> U32: enc.go(vals, starts, 0)


def dec.go(+names: List<&2, String>, +starts: List<&2, U32>, +ends: List<&2, U32>,
           +val: U32, +acc: List<&2, String>) -> List<&2, String>:
  match names:
    case Nil{}: acc
    case +h <> nms:
      match starts:
        case Nil{}: acc
        case +s <> ss:
          match ends:
            case Nil{}: acc
            case +e <> es: dec.go(nms, ss, es, val, List.append(&2, String, acc,
              [String.concat([h, ":", U32.show(getbits(val, s, e))])]))

def AMDReg.decode(+val: U32, +names: List<&2, String>, +starts: List<&2, U32>, +ends: List<&2, U32>) -> String:
  String.join(dec.go(names, starts, ends, val, []), ",")


def fld.go(+names: List<&2, String>, +starts: List<&2, U32>, +ends: List<&2, U32>,
           +acc: List<&2, String>) -> List<&2, String>:
  match names:
    case Nil{}: acc
    case +h <> nms:
      match starts:
        case Nil{}: acc
        case +s <> ss:
          match ends:
            case Nil{}: acc
            case +e <> es: fld.go(nms, ss, es, List.append(&2, String, acc,
              [String.concat([h, ":", U32.show(s), "-", U32.show(e)])]))

# the field table as `name:start-end,...` -- the shape a wrong range changes
def AMDReg.fields(+names: List<&2, String>, +starts: List<&2, U32>, +ends: List<&2, U32>) -> String:
  String.join(fld.go(names, starts, ends, []), ",")

# `__post_init__`. `AMDReg.addr` is `instance_tuple[segment] + offset` -- the

def jget(+xs: List<&2, U32>, +j: U32) -> U32:
  match xs:
    case Nil{}: 0
    case +h <> t: Bool.pick(U32, U32.is_eq(j, 0), h, jget(t, U32.sub(j, 1)))

def AMDReg.addr_ok(+tup: List<&2, U32>, +segment: U32) -> Bool:
  Bool.not(List.is_empty(&2, U32, List.drop(&2, U32, tup, U32.to_nat(segment))))

def aok.go(+tups: List<&2, List<&2, U32>>, +segment: U32, +acc: Bool) -> Bool:
  match tups:
    case Nil{}: acc
    case +h <> t: aok.go(t, segment, Bool.and(acc, AMDReg.addr_ok(h, segment)))

def AMDReg.addr_all_ok(+tups: List<&2, List<&2, U32>>, +segment: U32) -> Bool: aok.go(tups, segment, True{})

def AMDReg.addr(+tup: List<&2, U32>, +segment: U32, +offset: U32) -> U32: U32.add(jget(tup, segment), offset)

def ar.go(+tups: List<&2, List<&2, U32>>, +segment: U32, +offset: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match tups:
    case Nil{}: acc
    case +h <> t: ar.go(t, segment, offset, List.append(&2, U32, acc, [AMDReg.addr(h, segment, offset)]))

def AMDReg.addr_all(+tups: List<&2, List<&2, U32>>, +segment: U32, +offset: U32) -> List<&2, U32>: ar.go(tups, segment, offset, [])

def P_TUPS() -> List<&2, List<&2, U32>>: [[69632, 71680], [12288]]

def P_TUPS2() -> List<&2, List<&2, U32>>: [[69632, 71680], [12288, 40960]]


def hc(+cs: List<&2, Char>) -> Char: Maybe.default(&2, Char, List.head(&2, Char, cs), ' ')

def rep.at(+cs: List<&2, Char>, +needle: List<&2, Char>) -> Bool:
  Bool.and(Bool.not(List.is_empty(&2, Char, cs)), Bool.and(Bool.not(List.is_empty(&2, Char, needle)),
    Char.is_eq(hc(cs), hc(needle))))

def rep.drop(+cs: List<&2, Char>, +m: Nat) -> List<&2, Char>: List.drop(&2, Char, cs, m)

def rep.scan(+k: Nat, +m: Nat, +cs: List<&2, Char>, +needle: List<&2, Char>,
             +repl: List<&2, Char>, +acc: List<&2, Char>) -> List<&2, Char>:
  match k:
    case 0n: acc
    case 1n+p: match cs:
      case Nil{}: acc
      case h <> t: Bool.pick(List<&2, Char>, rep.at(cs, needle),
        rep.scan(p, m, rep.drop(t, m), needle, repl, List.append(&2, Char, acc, repl)),
        rep.scan(p, m, t, needle, repl, List.append(&2, Char, acc, [h])))

def AMDIP.name10(+name: String) -> String:
  String.from_list(rep.scan(String.length(name), Nat.sub(String.length("reg"), 1n),
    String.to_list(name), String.to_list("reg"), String.to_list("mm"), []))

def AMDIP.ga(+found_direct: Bool, +found_rewrite: Bool) -> U32:
  Bool.pick(U32, found_direct, 1, Bool.pick(U32, found_rewrite, 2, 0))

def AMDIP.ga_err(+ipname: String, +query: String) -> String:
  String.concat(["AttributeError: ", String.to_upper(ipname), " has no register ", query])


# the fuel is a `Nat` COUNTDOWN beside the two lists, which is
def vle.go(+k: Nat, +a: List<&2, U32>, +b: List<&2, U32>, +la: Nat, +lb: Nat) -> Bool:
  match k:
    case 0n: Nat.is_le(la, lb)
    case 1n+p: Bool.and(U32.is_le(hd(a), hd(b)),
      Bool.or(U32.is_ne(hd(a), hd(b)), vle.go(p, tl(a), tl(b), Nat.sub(la, 1n), Nat.sub(lb, 1n))))

def min.nat(+a: Nat, +b: Nat) -> Nat: Bool.pick(Nat, Nat.is_le(a, b), a, b)

def import_module.vle(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  vle.go(min.nat(List.length(&2, U32, a), List.length(&2, U32, b)), a, b,
    List.length(&2, U32, a), List.length(&2, U32, b))

def import_module.pick_last(+xs: List<&2, String>) -> String:
  match xs:
    case Nil{}: ""
    case h <> t: Bool.pick(String, List.is_empty(&2, String, t), h, import_module.pick_last(t))

def import_module.n(+xs: List<&2, String>) -> U32: U32.from_nat(List.length(&2, String, xs))

def import_module.err(+submod: String, +name: String, +major: U32, +minor: U32, +patch: U32) -> String:
  String.concat([submod, ".", name, " ", U32.show(major), ".", U32.show(minor), ".", U32.show(patch)])

def import_soc.name(+major: U32) -> String: String.concat(["soc_", U32.show(major)])

def import_asic_regs.n(+regs: List<&2, String>) -> U32: U32.from_nat(List.length(&2, String, regs))

def import_asic_regs.first(+regs: List<&2, String>) -> String:
  match regs:
    case Nil{}: ""
    case h <> t: h

def SRT.go(+xs: List<&2, String>, +acc: String) -> String:
  match xs:
    case Nil{}: acc
    case h <> t: SRT.go(t, Bool.pick(String, String.is_gt(h, acc), h, acc))

def SRT.greatest(+xs: List<&2, String>) -> String: SRT.go(xs, "")

def FAKE_ALL() -> List<&2, String>:
  ["gc_9_4_3", "gc_9_0_0", "gc_11_0_0", "gc_9_4_2", "gc_9_4_3_1", "gfx_9_4_3"]


