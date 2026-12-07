# tinybendygrad/runtime/support/trace.bend -- THE SEAM TRACE: the one call record
# and the readers over a list of them.
#
# WHY THIS FILE EXISTS. Ten files each declared this record and these twelve
# defs, to the character, and Bend `Data` is NOMINAL: a reader here cannot
# pattern-match another file's `Call`, so the type MOVED rather than being
# aliased. A device's `type Tr` names its list field `List<&2, T.Call>`, and
# `ops_null.bend` already reads `C.Tr` this way -- "the substrate is imported,
# not copied" -- so this is the rest of that sentence rather than a new rule.
#
# WHAT IS NOT HERE, AND THAT IS THE POINT. `Tr` genuinely differs per device:
# `ops_rdma`'s is `{calls, next, refused}`, `ops_nv`'s adds `bad_at`/`seen`,
# `ops_webgpu`'s adds `depth`/`popn`, `support/memory`'s carries `nth`/`at`.
# A `Tr` therefore stays where its device wrote it, with
# `Tr.of`/`Tr.emit`/`Tr.refuse`/`Tr.reset` beside it, because those are the defs
# that BUILD the record. What is common is the record itself and the three
# readers that take a `CALL LIST` -- `Tr.count`, `Tr.args`, `Tr.has` -- and never
# a `Tr`. The `Tr.` prefix on a def that takes a list is the port's own naming,
# kept so that a call site's intent reads the same as before the move.
#
# TODO(p3) `ops_disk.bend` and `ops_qcom.bend` declare THIS record and these
# readers too, and are one more cluster: their only disagreement with the text
# above is a `+` LINEARITY marker on an accumulator parameter, which is a
# signature to choose rather than a shape. Taking them is ~120 edits over two
# port files and two drivers. THE MEASUREMENT IS IN THE UNIT'S REPORT.

import Base

# ONE device call and the number that identifies it. `arg` is the ordinal of the
# REGISTER whose bitfield list is being written, or the message id, or the packet
# word -- whatever the trace is about. There is deliberately no field for the
# call's ARGUMENTS: those are what the defs around this record build, and a gate
# reads them from the record a def RETURNS, not from the trace.
type Call is Data:
  Call{k: U32, arg: U32}

def Call.k(c: Call) -> U32:
  match c:
    case Call{k, arg}: k

def Call.arg(c: Call) -> U32:
  match c:
    case Call{k, arg}: arg

def Tr.count.go(n: Nat, +k: U32, cs: List<&2, Call>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match cs:
        case Nil{}: got
        case Call{kk, aa} <> t: Tr.count.go(m, k, t, U32.add(got, Bool.to_u32(U32.is_eq(kk, k))))

def Tr.count(k: U32, +cs: List<&2, Call>) -> U32:
  Tr.count.go(List.length(&2, Call, cs), k, cs, 0)

# a LEAF, because `Bool.pick` evaluates both arms and a recursive call inside
# one of them would branch the walk twice over.
def Tr.args.put(+c: Call, +k: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, U32.is_eq(Call.k(c), k), List.append(&2, U32, acc, [Call.arg(c)]), acc)

def Tr.args.go(n: Nat, +k: U32, cs: List<&2, Call>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match cs:
        case Nil{}: acc
        case Call{kk, aa} <> t: Tr.args.go(m, k, t, Tr.args.put(Call{kk, aa}, k, acc))

def Tr.args(k: U32, +cs: List<&2, Call>) -> List<&2, U32>:
  Tr.args.go(List.length(&2, Call, cs), k, cs, Nil{})

# does the trace CONTAIN this (tag, arg) sequence, in order? `at` is how much of
# the pattern is matched so far, read out of the pattern BY INDEX rather than
# carried as a second list: the head and the tail of ONE destructure share a
# binder, and a descent may not use that binder twice.
#
# BOTH fields are compared, so a pattern pins the IDENTITY of each call and not
# only its kind.
#
# THE FUEL IS THE TRACE LENGTH AND THE ANSWER IS `at == patlen`. That is the
# whole matcher, and getting either half wrong makes it answer True to
# everything: with the fuel set to the PATTERN length, `case 0n:` fired after
# patlen trace entries and returned True{} without ever looking at `at`, so a
# reversed pattern matched. This is `ops_webgpu.bend`'s M23, its one documented
# BLIND SPOT, and it is fixed HERE from the start. MEASURED, though: the two
# REJECTION rows alone did NOT pin it (M56), because a matcher that is only
# asked to reject answers False for every fuel. `cpu_has_accepts_plain` and
# `cpu_has_accepts_lvp` are the rows that do -- a one-call pattern at index 1 of
# a two-call trace, which `len(pat)` fuel cannot reach -- and every driver keeps
# its own ORDER rows (`amd_has_rejects_*`, `wg_has_rejects_*`,
# `amp_has_fwd`/`amp_has_rev`), because the def moved and the rows did not.
def Tr.has.step.same2(k1: U32, k2: U32, a1: U32, a2: U32) -> Bool:
  Bool.and(U32.is_eq(k1, k2), U32.is_eq(a1, a2))

def Tr.has.step.hit(same: Bool, at: Nat) -> Nat:
  match same:
    case True{}: Nat.add(at, 1n)
    case False{}: at

def Tr.has.step(m: Maybe<&2, Call>, +c: Call, at: Nat) -> Nat:
  match m:
    case None{}: at
    case Some{+want}:
      Tr.has.step.hit(Tr.has.step.same2(Call.k(c), Call.k(want), Call.arg(c), Call.arg(want)), at)

def Tr.has.go(n: Nat, +patlen: Nat, cs: List<&2, Call>, +pat: List<&2, Call>, +at: Nat) -> Bool:
  match n:
    case 0n: Nat.is_eq(at, patlen)
    case 1n+m:
      match cs:
        case Nil{}: Nat.is_eq(at, patlen)
        case Call{kk, aa} <> t:
          Tr.has.go(m, patlen, t, pat, Tr.has.step(List.get(&2, Call, pat, at), Call{kk, aa}, at))

def Tr.has(+cs: List<&2, Call>, +pat: List<&2, Call>) -> Bool:
  Tr.has.go(List.length(&2, Call, cs), List.length(&2, Call, pat), cs, pat, 0n)
