# W4 APPLIES HERE AND IS NOT RESTATED: `gater.py:6-7` compares
import Base
import ./../../LAWS/spec.bend as S
import ./../../uop/ops.bend as O
import ./../kernel.bend as KER
import ./linearizer.bend as LT

# `move_where_load` -- gater.py:5-7, PORTED AS A FOUR-LINK TERNARY CHAIN plus the
type Ga is Data:
  Ga{inv: Bool, cn: Bool, ld: U32, lf: String, same: Bool}

def Ga.inv(+a: Ga) -> Bool:
  match a:
    case Ga{inv, cn, ld, lf, same}: inv

def Ga.cn(+a: Ga) -> Bool:
  match a:
    case Ga{inv, cn, ld, lf, same}: cn

def Ga.ld(+a: Ga) -> U32:
  match a:
    case Ga{inv, cn, ld, lf, same}: ld

def Ga.lf(+a: Ga) -> String:
  match a:
    case Ga{inv, cn, ld, lf, same}: lf

def Ga.same(+a: Ga) -> Bool:
  match a:
    case Ga{inv, cn, ld, lf, same}: same

type Gt is Data:
  Gt{d: U32, lf: String}

def gt_w0() -> Gt:
  Gt{0, "0.0"}

# LINK 2 -- `l.const_like(a.val)`.
def gt_w1(+a: Ga) -> Gt:
  Gt{0, Ga.lf(a)}

def gt_w2(+a: Ga) -> Gt:
  Gt{0, Ga.lf(a)}

# LINK 4 -- `a.cast(l.dtype)`, which BUILDS one more CAST over `a`'s own run.
def gt_w3(+a: Ga) -> Gt:
  Gt{U32.add(Ga.ld(a), 1), Ga.lf(a)}

def move_where_load.w3(+a: Ga) -> Gt:
  Bool.pick(Gt, Bool.and(Bool.not(Ga.cn(a)), Ga.same(a)), gt_w2(a), gt_w3(a))

def move_where_load.w2(+a: Ga) -> Gt:
  Bool.pick(Gt, Ga.cn(a), gt_w1(a), move_where_load.w3(a))

def move_where_load.w1(+a: Ga) -> Gt:
  Bool.pick(Gt, Ga.inv(a), gt_w0(), move_where_load.w2(a))

def move_where_load(+a: Ga) -> Gt:
  move_where_load.w1(a)

