# `setup_ring`, which `ops_amd.bend` lists as a wall from `ops_amd.py:772`'s
#
# THE SMU, PM4, KIQ AND IH ARITHMETIC AS FUNCTIONS. Every literal the port needs
# on more than one line is inlined at its use; the two tables that ARE data --
# the SMU message grid and the upstream register rows -- are `List`s, so a value
# is an entry and not a def.

import Base
import ../../../helpers.bend as H
import ../trace.bend as T


type Tr is Data:
  Tr{calls: List<&2, T.Call>, next: U32, refused: Bool, nth: U32, at: U32}

type Row is Data:
  Row{ln: U32, reg: String, fs: List<&2, String>}

def Tr.of() -> Tr: Tr{Nil{}, 0, False{}, 0, 0}

def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next, refused, nth, at}: next

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, refused, nth, at}: refused

def Tr.here(t: Tr) -> U32: Tr.next(t)

def Tr.emit.go(+refused: Bool, k: U32, arg: U32, +calls: List<&2, T.Call>,
               +next: U32, nth: U32, at: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{k, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), refused, nth, at}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, refused, nth, at}:
      Tr.emit.go(refused, k, arg, calls, next, nth, at)



# `clck << 16 | value` -- the shift every SMU parameter shares.
# THE PM4 PACKET BUILDER. Type-3 header: `3 << 30 | sel << 8 | count << 16`.

# :110's `data64_le(kiq_va+base+0x1010)`, and :111's ring wrap.


# THE IH FIELD DECODER. `field_tab` is `start:stop:word` triples, flattened.
# :505's seven names and :507's four, in order.
# THE UPSTREAM REGISTER ROWS, one `List`: `ln`, `reg`, and the field names.