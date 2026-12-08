# W4 APPLIES HERE AND IS NOT RESTATED: `gater.py:6-7` compares
import Base

# `move_where_load` -- gater.py:5-7. The FOUR LINKS the port carried as
# `move_where_load.w3/.w2/.w1` and `gt_w0..3` are one ternary chain over three
# fields of `a`, so they are one body here. LINK 2 and LINK 3 both answer
# `l.const_like(a.val)` = `Gt{0, a.lf}`; LINK 4 answers `a.cast(l.dtype)` =
# `Gt{a.ld + 1, a.lf}`; LINK 1 answers the constant `0.0`.
type Ga is Data:
  Ga{inv: Bool, cn: Bool, ld: U32, lf: String, same: Bool}

type Gt is Data:
  Gt{d: U32, lf: String}

def move_where_load(+a: Ga) -> Gt:
  match a:
    case Ga{inv, cn, ld, lf, same}:
      Bool.pick(Gt, inv, Gt{0, "0.0"},
                Bool.pick(Gt, Bool.or(cn, same), Gt{0, lf}, Gt{U32.add(ld, 1), lf}))
