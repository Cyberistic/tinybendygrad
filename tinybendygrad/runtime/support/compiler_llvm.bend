
# tinygrad/helpers.py:161 symbol=getenv carries `@functools.cache` on upstream's `getenv`, so `LLVMOPT` is read ONCE per

#   TODO(p3) compiler_llvm.py:36-42  symbol=__init__ -- the ctypes callback.
import Base

# :14 the FIVE components, in order. The order is the call order.
# the comma BETWEEN, and only when `featstr` is non-empty
# the prefix carries its own trailing comma
def ct.go(+k: Nat, +xs: List<&2, String>, +acc: String) -> String:
  match k:
    case 0n: acc
    case 1n+p: match xs:
      case Nil{}: acc
      case h <> t: ct.go(p, t, String.append(acc, String.concat([h, " "])))

# the `feats` tails, in the oracle's fixture order