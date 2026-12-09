
#   TODO(p3) amd.py:34 -- `getattr(tinygrad.runtime.autogen.am, submod)`.
import Base

def getbits(+val: U32, +start: U32, +end: U32) -> U32:
  U32.and(U32.shrn(val, U32.to_nat(start)), Bool.pick(U32, U32.is_ge((U32.add(U32.sub((end), (start)), 1)), 32), 4294967295, U32.sub(U32.shln(1, U32.to_nat((U32.add(U32.sub((end), (start)), 1)))), 1)))

def hd(+xs: List<&2, U32>) -> U32: Maybe.default(&2, U32, List.head(&2, U32, xs), 0)

def tl(+xs: List<&2, U32>) -> List<&2, U32>: List.tail(&2, U32, xs)

# `AMDReg.encode(kwargs)`: `functools.reduce(int.__or__, (value <<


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


# the field table as `name:start-end,...` -- the shape a wrong range changes
# `__post_init__`. `AMDReg.addr` is `instance_tuple[segment] + offset` -- the




def hc(+cs: List<&2, Char>) -> Char: Maybe.default(&2, Char, List.head(&2, Char, cs), ' ')


# the fuel is a `Nat` COUNTDOWN beside the two lists, which is

