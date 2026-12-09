
#      what `tinygrad/device.py:328 symbol=CompileError` relies on when it raises `CompileError` on an empty
import Base

type Tr is Data:
  Tr{items: List<&2, String>}

def Tr.of() -> Tr: Tr{[]}

def Tr.items(tr: Tr) -> List<&2, String>:
  match tr:
    case Tr{items}: items

def Tr.put(nm: String, arg: String, tr: Tr) -> Tr:
  Tr{List.append(&2, String, Tr.items(tr), [String.concat([nm, "(", arg, ")"])] )}

# the four bytes, as a lowercase hex string. bend has no `U32.get`, so the



# argv. The assert is `len(sys.argv) >= 3` -- script, spec, arch -- and the

