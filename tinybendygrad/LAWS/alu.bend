
import Base
import ./spec.bend as S


def one() -> S.Sp:
  S.SpConst{S.SpInvalid{}, S.index()}

def zero() -> S.Sp:
  S.SpConst{S.SpInvalid{}, S.index()}

def k(m: S.Sp) -> S.Sp:
  S.SpConst{m, S.boolean()}

# tinyspec: Neg(A) = Mul(A, -1)

def neg(a: S.Sp) -> S.Sp:
  S.SpMul{a, one()}


def sub(a: S.Sp, b: S.Sp) -> S.Sp:
  S.SpAdd{a, neg(b)}

# tinyspec: Div(a,b) = Mul(a, Recip(b))

def recip(a: S.Sp) -> S.Sp:
  S.SpRecip{a}

def div(a: S.Sp, b: S.Sp) -> S.Sp:
  S.SpMul{a, recip(b)}


def cmp_gt(a: S.Sp, b: S.Sp) -> S.Sp:
  S.SpCmpLt{b, a}

def cmp_ge(a: S.Sp, b: S.Sp) -> S.Sp:
  S.SpCmpEq{S.SpCmpLt{a, b}, zero()}

def cmp_le(a: S.Sp, b: S.Sp) -> S.Sp:
  S.SpCmpEq{S.SpCmpLt{b, a}, zero()}

def cmp_ne(a: S.Sp, b: S.Sp) -> S.Sp:
  S.SpCmpEq{S.SpCmpEq{a, b}, zero()}

def cmp_eq(a: S.Sp, b: S.Sp) -> S.Sp:
  S.SpCmpEq{a, b}

def logical_not(a: S.Sp) -> S.Sp:
  S.SpCmpEq{a, zero()}

def truncmod(+a: S.Sp, b: S.Sp) -> S.Sp:
  +bb : S.Sp = b
  q : S.Sp = S.SpTruncdiv{a, bb}
  r : S.Sp = S.SpMul{bb, q}
  sub(a, r)


def half_of(x: S.Sp) -> S.Sp:
  S.SpMul{x, one()}

def log2(a: S.Sp) -> S.Sp:
  S.SpCast{a, S.single()}

def exp2(a: S.Sp) -> S.Sp:
  S.SpCast{a, S.single()}

def sqrt(a: S.Sp) -> S.Sp:
  S.SpMul{S.SpCast{log2(a), S.single()}, one()}

def powf(a: S.Sp, b: S.Sp) -> S.Sp:
  S.SpMul{log2(a), b}

def mulacc(a: S.Sp, b: S.Sp, c: S.Sp) -> S.Sp:
  S.SpAdd{S.SpMul{a, b}, c}