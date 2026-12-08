import Base
import ./cstyle.bend as C
import ./../uop/ops.bend as O
import ./../LAWS/spec.bend as S
import ./../helpers.bend as H
import ./../base.bend as F

def nlch() -> Char: Maybe.default(&2, Char, String.get("\n", 0n), ' ')

def fld(ws: List<&2, String>, i: Nat) -> String:
  Maybe.default(&2, String, List.get(&2, String, ws, i), "")

def u32(s: String) -> U32: Maybe.default(&2, U32, U32.read(s), 0)

def ysplit(s: String) -> List<&2, String>: String.split(s, '~')


def flag(s: String) -> Bool: String.eq(s, "1")

def truth(s: String) -> Bool:
  match s:
    case "1": True{}
    case _: False{}

def maybe_name(nm: String) -> Maybe<&2, String>:
  match nm:
    case "-": None{}
    case _: Some{nm}

def dt_of(nm: U32) -> S.Dt:
  match nm:
    case 49: S.single()      # "1"
    case 50: S.int32()       # "2"
    case 51: S.uint32()      # "3"
    case 52: S.int64()       # "4"
    case 53: S.uint64()      # "5"
    case 54: S.uint8()       # "6"
    case 55: S.int8()        # "7"
    case 56: S.uint16()      # "8"
    case 57: S.int16()       # "9"
    case 98: S.boolean()     # "b"
    case 118: S.void()       # "v"
    case 119: S.weakint()    # "w"
    case 87: S.weakfloat()   # "W"
    case 104: S.half()       # "h"
    case 66: S.bfloat16()    # "B"
    case 100: S.double()     # "d"
    case _: S.void()

def addr_of(nm: U32) -> S.Addr:
  match nm:
    case 103: S.AGlobal{}    # "g"
    case 108: S.ALocal{}     # "l"
    case 114: S.AReg{}       # "r"
    case _: S.Aalu{}

def op_by_idx(nm: U32) -> O.Op:
  match nm:
    case 58: O.OpsCONST{}
    case 31: O.OpsADD{}
    case 17: O.OpsINDEX{}
    case 22: O.OpsCAST{}
    case 32: O.OpsMUL{}
    case 19: O.OpsLOAD{}
    case 38: O.OpsCMPLT{}
    case 20: O.OpsSTORE{}
    case 14: O.OpsAFTER{}
    case 6: O.OpsPARAM{}
    case 50: O.OpsWHERE{}
    case 53: O.OpsRANGE{}
    case 55: O.OpsEND{}
    case 18: O.OpsSHRINK{}
    case 43: O.OpsAND{}
    case 33: O.OpsSHL{}
    case 13: O.OpsSINK{}
    case 15: O.OpsSTACK{}
    case 1: O.OpsBUFFER{}
    case 0: O.OpsSPECIAL{}
    case 2: O.OpsALLOC{}
    case 4: O.OpsNOOP{}
    case 5: O.OpsREWRITE_ERROR{}
    case 8: O.OpsCALL{}
    case 9: O.OpsPROGRAM{}
    case 10: O.OpsLINEAR{}
    case 11: O.OpsSOURCE{}
    case 12: O.OpsBINARY{}
    case 16: O.OpsGETADDR{}
    case 21: O.OpsWMMA{}
    case 23: O.OpsBITCAST{}
    case 24: O.OpsEXP2{}
    case 25: O.OpsLOG2{}
    case 26: O.OpsSIN{}
    case 27: O.OpsSQRT{}
    case 28: O.OpsRECIP{}
    case 29: O.OpsNEG{}
    case 30: O.OpsTRUNC{}
    case 34: O.OpsSHR{}
    case 35: O.OpsTRUNCDIV{}
    case 36: O.OpsMAX{}
    case 37: O.OpsTRUNCMOD{}
    case 39: O.OpsCMPNE{}
    case 40: O.OpsCMPEQ{}
    case 41: O.OpsXOR{}
    case 42: O.OpsOR{}
    case 44: O.OpsTHREEFRY{}
    case 45: O.OpsSUB{}
    case 46: O.OpsFDIV{}
    case 47: O.OpsPOW{}
    case 48: O.OpsDIV{}
    case 49: O.OpsMOD{}
    case 51: O.OpsMULACC{}
    case 52: O.OpsBARRIER{}
    case 54: O.OpsIF{}
    case 56: O.OpsENDIF{}
    case 57: O.OpsBACKEDGE{}
    case 59: O.OpsCONTIGUOUS_BACKWARD{}
    case 60: O.OpsDETACH{}
    case 61: O.OpsSTAGE{}
    case 62: O.OpsCOPY{}
    case 63: O.OpsMSELECT{}
    case 64: O.OpsMSTACK{}
    case 66: O.OpsRESHAPE{}
    case 67: O.OpsPERMUTE{}
    case 68: O.OpsEXPAND{}
    case 69: O.OpsPAD{}
    case 70: O.OpsUNSHARD{}
    case 71: O.OpsREDUCE{}
    case 72: O.OpsALLREDUCE{}
    case 73: O.OpsPYLITERAL{}
    case 7: O.OpsREFPARAM{}
    case 65: O.OpsNATIVE{}
    case 3: O.OpsEXTERN{}
    case _: O.OpsCONST{}

def op_of(+nm: U32) -> O.Op: op_by_idx(nm)

def nums_go(+xs: List<&2, String>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case h <> t: nums_go(t, List.append(&2, U32, acc, [u32(h)]))

def nums(s: String) -> List<&2, U32>:
  match s:
    case "-": Nil{}
    case _: nums_go(ysplit(s), Nil{})

def arg_of.range(kind1: U32, +p: String) -> C.KUArg:
  match kind1:
    case 87: C.KARange{O.AXIS_WEAK{}, nums(p)}         # "RW"
    case 71: C.KARange{O.AXIS_GLOBAL{}, nums(p)}       # "RG"
    case 76: C.KARange{O.AXIS_LOCAL{}, nums(p)}        # "RL"
    case 68: C.KARange{O.AXIS_DEVICE{}, nums(p)}       # "RD"
    case 85: C.KARange{O.AXIS_UPCAST{}, nums(p)}       # "RU"
    case 82: C.KARange{O.AXIS_WARP{}, nums(p)}         # "RR"
    case 79: C.KARange{O.AXIS_LOOP{}, nums(p)}         # "RO"
    case 80: C.KARange{O.AXIS_PLACEHOLDER{}, nums(p)}  # "RP"
    case _: C.KANone{}

def arg_of.wmma(kind1: U32, +p: String) -> C.KUArg:
  match kind1:
    case 49: C.KAWmma{nums(p), S.single()}    # "M1"
    case 50: C.KAWmma{nums(p), S.half()}      # "M2"
    case 51: C.KAWmma{nums(p), S.bfloat16()}  # "M3"
    case _: C.KANone{}

def const_int.of(+fs: List<&2, String>) -> C.KUArg:
  C.KAConst{O.CInt{H.i64_of_hi_lo(u32(fld(fs, 0n)), u32(fld(fs, 1n)))}}

def param_of(+fs: List<&2, String>) -> C.KUArg:
  C.KAParam{u32(fld(fs, 0n)), maybe_name(fld(fs, 1n)), flag(fld(fs, 2n)), u32(fld(fs, 3n))}

# THE `q` ARM'S THREE FIELDS, FROM ONE SPLIT.
def special_of(+fs: List<&2, String>) -> C.KUArg:
  C.KASpecial{fld(fs, 0n), u32(fld(fs, 1n)), fld(fs, 2n)}

def arg_of(kind0: U32, kind1: U32, +p: String) -> C.KUArg:
  match kind0:
    case 105: const_int.of(ysplit(p))                                                  # "i"
    case 102: C.KAConst{O.CFloat{F.F32.from_bits(u32(p))}}                             # "f"
    case 116: C.KAConst{O.CBool{truth(p)}}                                            # "t"
    case 112: param_of(ysplit(p))                                                      # "p"
    case 120: C.KAIndex{u32(p), False{}}                                              # "x"
    case 115: C.KASink{p}                                                              # "s"
    case 113: special_of(ysplit(p))                                                   # "q"
    case 82: arg_of.range(kind1, p)                                                    # "R*"
    case 77: arg_of.wmma(kind1, p)                                                     # "M*"
    case _: C.KANone{}

def op_of_str(+nm: String) -> U32: Maybe.default(&2, U32, U32.read(nm), 0)

def code_of.get(nm: String) -> Maybe<&2, Char>: String.get(nm, 0n)
def code_of.at(nm: String, n: Nat) -> Maybe<&2, Char>: String.get(nm, n)

def code_of.of(c: Maybe<&2, Char>) -> U32:
  match c:
    case Some{ch}: Char.to_u32(ch)
    case _: 0

def code_of(nm: String) -> U32: code_of.of(code_of.get(nm))

def code1_of(nm: String) -> U32: code_of.of(code_of.at(nm, 1n))

def ku_ws.of(a: String, b: String, c: String, d: String, e: String, f: String,
             g: String, h: String, i: String) -> C.KU:
  +kind = f
  +k0 = code_of(kind)
  +k1 = code1_of(kind)
  C.KU{op_of(op_of_str(a)), dt_of(code_of(b)), addr_of(code_of(c)), u32(e), nums(d),
       arg_of(k0, k1, g), nums(h), u32(i)}

def ku_ws.bad() -> C.KU:
  ku_ws.of("", "", "", "", "", "", "", "", "")

def ku_ws.r(+ws: List<&2, String>) -> C.KU:
  match ws:
    case a <> t1:
      match t1:
        case b <> t2:
          match t2:
            case c <> t3:
              match t3:
                case d <> t4:
                  match t4:
                    case e <> t5:
                      match t5:
                        case f <> t6:
                          match t6:
                            case g <> t7:
                              match t7:
                                case h <> t8:
                                  match t8:
                                    case i <> _: ku_ws.of(a, b, c, d, e, f, g, h, i)
                                    case Nil{}: ku_ws.bad()
                                case Nil{}: ku_ws.bad()
                            case Nil{}: ku_ws.bad()
                        case Nil{}: ku_ws.bad()
                    case Nil{}: ku_ws.bad()
                case Nil{}: ku_ws.bad()
            case Nil{}: ku_ws.bad()
        case Nil{}: ku_ws.bad()
    case Nil{}: ku_ws.bad()

def ku_ws(+ws: List<&2, String>) -> C.KU:
  ku_ws.r(ws)

def ku_of(l: String) -> C.KU: ku_ws(String.split(l, ' '))

def ku_all(+xs: List<&2, String>, skip: Nat, +fields: List<&2, String>, +acc: List<&2, C.KU>) -> List<&2, C.KU>:
  match xs:
    case Nil{}:
      match fields:
        case Nil{}: acc
        case _ <> _: List.append(&2, C.KU, [ku_ws(List.reverse(&2, String, fields))], acc)
    case h <> t:
      match skip:
        case 1n: ku_all(t, 0n, Nil{}, List.append(&2, C.KU,
          [ku_ws(List.reverse(&2, String, List.append(&2, String, [h], fields)))], acc))
        case 0n: ku_all(t, 8n, List.append(&2, String, [h], Nil{}), acc)
        case 2n+k: ku_all(t, Nat.add(k, 1n), List.append(&2, String, [h], fields), acc)

@unsafe
def Wire.split(s: String) -> IO(List<&2, String>):
  import "./wire.c"
  import "./wire.js"

type Wire.Both is Data:
  Wire.Both{ss: List<&2, List<&2, String>>, ns: List<&2, List<&2, U32>>}

@unsafe
def Wire.both(s: String) -> IO(Wire.Both):
  import "./wire.c"
  import "./wire.js"

def kus_bytes(xs: List<&2, String>) -> List<&2, C.KU>:
  List.reverse(&2, C.KU, ku_all(xs, 0n, Nil{}, Nil{}))

def take(n: U32, xs: List<&2, U32>) -> List<&2, U32>:
  List.take(&2, U32, xs, U32.to_nat(n))

def skip(n: U32, xs: List<&2, U32>) -> List<&2, U32>:
  List.drop(&2, U32, xs, U32.to_nat(n))

def ku_row.of(op: U32, dt: U32, addr: U32, k0: U32, k1: U32, numel: U32, cc: U32,
              +sc: U32, +gc: U32, +rest: List<&2, U32>, +payload: String) -> C.KU:
  +sh = take(sc, rest)
  +sr = take(gc, skip(sc, rest))
  C.KU{op_of(op), dt_of(dt), addr_of(addr), numel, sh, arg_of(k0, k1, payload), sr, cc}

def ku_row.n(+nums: List<&2, U32>, +payload: String) -> C.KU:
  match nums:
    case op <> t1:
      match t1:
        case dt <> t2:
          match t2:
            case addr <> t3:
              match t3:
                case k0 <> t4:
                  match t4:
                    case k1 <> t5:
                      match t5:
                        case numel <> t6:
                          match t6:
                            case cc <> t7:
                              match t7:
                                case sc <> t8:
                                  match t8:
                                    case gc <> t9: ku_row.of(op, dt, addr, k0, k1, numel, cc, sc, gc, t9, payload)
                                    case Nil{}: ku_ws.bad()
                                case Nil{}: ku_ws.bad()
                            case Nil{}: ku_ws.bad()
                          case Nil{}: ku_ws.bad()
                        case Nil{}: ku_ws.bad()
                      case Nil{}: ku_ws.bad()
                    case Nil{}: ku_ws.bad()
                  case Nil{}: ku_ws.bad()
                case Nil{}: ku_ws.bad()
              case Nil{}: ku_ws.bad()
            case Nil{}: ku_ws.bad()
          case Nil{}: ku_ws.bad()
        case Nil{}: ku_ws.bad()
      case Nil{}: ku_ws.bad()
    case Nil{}: ku_ws.bad()

def ku_row.s(+strs: List<&2, String>, +nums: List<&2, U32>) -> C.KU:
  match strs:
    case payload <> s1:
      match s1:
        case Nil{}: ku_row.n(nums, payload)
        case _ <> _: ku_ws.bad()
    case Nil{}: ku_ws.bad()

def ku_row(+s: List<&2, String>, +n: List<&2, U32>) -> C.KU:
  ku_row.s(s, n)

def kus_rows.go(+ss: List<&2, List<&2, String>>, +ns: List<&2, List<&2, U32>>, +acc: List<&2, C.KU>) -> List<&2, C.KU>:
  match ss:
    case Nil{}: acc
    case s <> st:
      match ns:
        case Nil{}: acc
        case n <> nt: kus_rows.go(st, nt, List.append(&2, C.KU, [ku_row(s, n)], acc))

def kus_rows(+ss: List<&2, List<&2, String>>, +ns: List<&2, List<&2, U32>>) -> List<&2, C.KU>:
  List.reverse(&2, C.KU, kus_rows.go(ss, ns, Nil{}))

def kus_rows.io(+ss: List<&2, List<&2, String>>, +ns: List<&2, List<&2, U32>>) -> IO(List<&2, C.KU>):
  IO.pure(List<&2, C.KU>, kus_rows(ss, ns))

def wire_rows(b: Wire.Both) -> List<&2, C.KU>:
  match b:
    case Wire.Both{ss, ns}: kus_rows(ss, ns)

def kus.io(+text: String) -> IO(List<&2, C.KU>):
  IO.bind(Wire.Both, List<&2, C.KU>, Wire.both(text), b =>
    IO.pure(List<&2, C.KU>, wire_rows(b)))

def kus(+text: String) -> IO(List<&2, C.KU>):
  kus.io(text)

def walk.go(as: List<&1, String>, +acc: List<&2, C.KU>) -> IO(List<&2, C.KU>):
  match as:
    case Nil{}: IO.pure(List<&2, C.KU>, acc)
    case h <> t:
      IO.bind(List<&2, C.KU>, List<&2, C.KU>, kus(h), ks =>
        walk.go(t, List.append(&2, C.KU, acc, ks)))

def walk(as: List<&1, String>, +acc: List<&2, C.KU>) -> IO(List<&2, C.KU>):
  walk.go(as, acc)

