# renderer/estimates.bend -- the `Estimates` RECORD, `tinygrad/renderer/__init__.py:15-24`.

import Base

# `Estimates` -- __init__.py:15-61.

type Estimates is Data:
  Estimates{ops: U32, lds: U32, mem: U32}

def Estimates.ops(a: Estimates) -> U32:
  match a:
    case Estimates{ops, lds, mem}: ops

def Estimates.lds(a: Estimates) -> U32:
  match a:
    case Estimates{ops, lds, mem}: lds

def Estimates.mem(a: Estimates) -> U32:
  match a:
    case Estimates{ops, lds, mem}: mem

# `def __add__(self, o)` -- __init__.py:23.
# `def simplify(self)` -- __init__.py:24.  `ssimplify` on a plain int is the
def Estimates.str(+a: Estimates) -> String:
  String.concat(["Estimates(ops=", U32.show(Estimates.ops(a)), ", lds=", U32.show(Estimates.lds(a)),
    ", mem=", U32.show(Estimates.mem(a)), ")"])
