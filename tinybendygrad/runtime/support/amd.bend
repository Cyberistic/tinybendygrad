# tinybendygrad/runtime/support/amd.bend -- port of tinygrad/runtime/support/amd.py
#

# forty-seven lines, and the whole file is pure. No ffi, no process spawn, no
#
# The four things that are load bearing, in the order they bite:
#
#   1. `AMDReg.__post_init__` SHADOWS ITS OWN FIELD.
#
#   2. `import_module` returns `children[-1]` -- the LAST of `mod.__all__`, in
#      `__all__` ORDER. Not the greatest version, not sorted. So the answer is a
#      property of the autogen module's declaration order, which is WALL 1; what
#      is ported is the FILTER and the `[-1]`. `amd_fake_gc_9_4_3.last` is the
#      row: `gc_9_4_3` is in the fixture, `gc_9_4_2` sorts lower, and the
#      fixture lists `gc_9_4_2` last -- so the answer is `gc_9_4_2`, NOT
#      `gc_9_4_3`, and `amd_fake_gc_9_4_3.sorted_last` is the row that names the
#      difference.
#
#   3. The VERSION OVERRIDE table has two entries and both are keyed on the NAME
#      `smu`, so `("smu", (13, 0, 7))` and `("smu", (13, 0, 10))` both collapse
#      to `(13, 0, 0)`. MEASURED against the real
#      `tinygrad.runtime.autogen.am.regs.__all__`, which contains NO `smu_*` at
#      all, so both override cases raise `ImportError` -- and WITHOUT the
#      override (13, 0, 10) would have selected `smu_13_0_6`. The override
#      changes the answer; the rows are `amd_ovr_*` and `amd_mod_*_13_0_10`.
#
#   4. `import_pmc` formats the gfx key with `{ip[1]:x}` and `{ip[2]:x}` --
#
# THE TABLE IS IN `.agents/slop/tables/runtime-support-amd-29.md` -- WHAT IS PORTED, DEF BY DEF, with the CPython line it covers.
#
# THE FOUR WALLS, each with its Python line.
#
# WALL 1 -- the autogen tables. `import_module` reads `mod.__all__`, and for
#   `submod="regs"` each child IS a dict of `{reg: (offset, segment, fields)}`.
#   MEASURED: 28 children, and gc_9_4_3 alone has 1025 registers. bend has no
#   autogen package to read, so `amd_mod_all` carries the DECLARED
#   `regs.__all__` and every filter row is computed from it -- the shape the
#   landed `compiler_amd.bend` uses for its comgr enum constants.
#   TODO(p3) amd.py:34 -- `getattr(tinygrad.runtime.autogen.am, submod)`.
#   TODO(p3) amd.py:36 -- `getattr(mod, children[-1])` over the real `__all__`.
#   TODO(p3) amd.py:47 -- the `{reg: (off, seg, fields)}` tables themselves.
#
# WALL 2 -- the register TABLES, for the same reason. `import_asic_regs`
#   materialises 1025 `AMDReg` objects; the field table of four registers
#   (2, 1 and 14 fields) is transcribed as a literal the gate diffs, which is
#   where a wrong `(start, end)` shows.
#   TODO(p3) amd.py:47 -- `import_module(...).items()` for every child.
#
# WALL 3 -- `functools.cached_property` (`AMDIP.regs`) and `functools.partial`
#   (`cls=functools.partial(AMDReg, bases=self.bases)`). There is no laziness
#   and no keyword-argument partial in bend, so `AMDReg.fields` takes the table
#   as parameters. The `cls` DEFAULT is separately a refusal: `AMDReg` has a
#   REQUIRED `bases` field, so `import_asic_regs(prefix, version)` with the
#   default `cls` raises `TypeError` -- `amd_asic_*.default_cls`.
#   TODO(p3) amd.py:20 -- `@functools.cached_property def regs`.
#   TODO(p3) amd.py:21 -- `functools.partial(AMDReg, bases=self.bases)`.
#
# WALL 4 -- exceptions. bend has none, so every refusal in this file is a
#   TRUNCATED ANSWER: an empty string, a marker number, or a Bool. The case
#   that makes this load bearing is `import_module`: `v[0]` on the EMPTY tuple
#   of a child with no `_` is an IndexError that is NOT caught, so the whole
#   comprehension raises rather than skipping the child -- `amd_fakebad_*`.
#   TODO(p3) amd.py:26 -- `raise AttributeError(...)`.
#   TODO(p3) amd.py:37 -- `raise ImportError(...)`.
import Base

# `helpers.getbits(value, start, end)` is
# `(value >> start) & ((1 << (end - start + 1)) - 1)`.
#
# The width is 32 for a whole register (`content:0-31` in mp_11_0_0), and a
# `U32` cannot compute `1 << 32`: `U32.shln` SATURATES to 0, and `0 - 1` wraps
# to 4294967295 -- the right answer by ACCIDENT. An accidental right answer is
# an answer no mutation can move, so `getbits.mask` takes the width-32 case
# explicitly rather than relying on the wrap.

def getbits.width(end: U32, start: U32) -> U32: U32.add(U32.sub(end, start), 1)

def getbits.mask(+width: U32) -> U32:
  Bool.pick(U32, U32.is_ge(width, 32), 4294967295, U32.sub(U32.shln(1, U32.to_nat(width)), 1))

def getbits(+val: U32, +start: U32, +end: U32) -> U32:
  U32.and(U32.shrn(val, U32.to_nat(start)), getbits.mask(getbits.width(end, start)))

def hd(+xs: List<&2, U32>) -> U32: Maybe.default(&2, U32, List.head(&2, U32, xs), 0)

def tl(+xs: List<&2, U32>) -> List<&2, U32>: List.tail(&2, U32, xs)

# `AMDReg.encode(kwargs)`: `functools.reduce(int.__or__, (value <<

def enc.go(+vals: List<&2, U32>, +starts: List<&2, U32>, +acc: U32) -> U32:
  match vals:
    case Nil{}: acc
    case +v <> vs:
      match starts:
        case Nil{}: acc
        case +s <> ss: enc.go(vs, ss, U32.or(acc, U32.shln(v, U32.to_nat(s))))

def AMDReg.encode(+vals: List<&2, U32>, +starts: List<&2, U32>) -> U32: enc.go(vals, starts, 0)

# `AMDReg.decode(val)`: `{name: getbits(val, start, end) for ...}`, joined in
# FIELD ORDER. Four parallel lists rather than a record: the table is data, and
# a record would need `+` for the reads the walk does.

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

def AMDReg.decode(+val: U32, +names: List<&2, String>, +starts: List<&2, U32>, +ends: List<&2, U32>) -> String:
  String.join(dec.go(names, starts, ends, val, []), ",")

# `AMDReg.fields_mask(*names)`: `reduce(int.__or__, ((((1 << (hi - lo + 1)) - 1)
# << lo) for nm in names), 0)`. The NAME selection is `self.fields[nm]`, a dict
# lookup, so what is gated here is the mask ARITHMETIC over the chosen ranges.

def fld.go(+names: List<&2, String>, +starts: List<&2, U32>, +ends: List<&2, U32>,
           +acc: List<&2, String>) -> List<&2, String>:
  match names:
    case Nil{}: acc
    case +h <> nms:
      match starts:
        case Nil{}: acc
        case +s <> ss:
          match ends:
            case Nil{}: acc
            case +e <> es: fld.go(nms, ss, es, List.append(&2, String, acc,
              [String.concat([h, ":", U32.show(s), "-", U32.show(e)])]))

# the field table as `name:start-end,...` -- the shape a wrong range changes
def AMDReg.fields(+names: List<&2, String>, +starts: List<&2, U32>, +ends: List<&2, U32>) -> String:
  String.join(fld.go(names, starts, ends, []), ",")

# `__post_init__`. `AMDReg.addr` is `instance_tuple[segment] + offset` -- the

def jget(+xs: List<&2, U32>, +j: U32) -> U32:
  match xs:
    case Nil{}: 0
    case +h <> t: Bool.pick(U32, U32.is_eq(j, 0), h, jget(t, U32.sub(j, 1)))

def AMDReg.addr_ok(+tup: List<&2, U32>, +segment: U32) -> Bool:
  Bool.not(List.is_empty(&2, U32, List.drop(&2, U32, tup, U32.to_nat(segment))))

# `__post_init__` builds the dict over EVERY instance, so ONE tuple that is too
# short aborts the whole comprehension -- which is why the predicate is over the
# TUPLE LIST and not over one instance. `amd.addr_ok_1` is the row.
def aok.go(+tups: List<&2, List<&2, U32>>, +segment: U32, +acc: Bool) -> Bool:
  match tups:
    case Nil{}: acc
    case +h <> t: aok.go(t, segment, Bool.and(acc, AMDReg.addr_ok(h, segment)))

def AMDReg.addr_all_ok(+tups: List<&2, List<&2, U32>>, +segment: U32) -> Bool: aok.go(tups, segment, True{})

def AMDReg.addr(+tup: List<&2, U32>, +segment: U32, +offset: U32) -> U32: U32.add(jget(tup, segment), offset)

def ar.go(+tups: List<&2, List<&2, U32>>, +segment: U32, +offset: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match tups:
    case Nil{}: acc
    case +h <> t: ar.go(t, segment, offset, List.append(&2, U32, acc, [AMDReg.addr(h, segment, offset)]))

def AMDReg.addr_all(+tups: List<&2, List<&2, U32>>, +segment: U32, +offset: U32) -> List<&2, U32>: ar.go(tups, segment, offset, [])

# the `bases` fixture: instance 0 has TWO base addresses and instance 3 has ONE,
# so segment 1 is in range for the first and out of range for the second.
def P_TUPS() -> List<&2, List<&2, U32>>: [[69632, 71680], [12288]]

# a bases table where EVERY instance has two addresses, so segment 1 is in
# range everywhere. Without it `AMDReg.addr`'s segment index is unobservable:
# the mutation that replaces `jget(tup, segment)` with `hd(tup)` moved NO row.
def P_TUPS2() -> List<&2, List<&2, U32>>: [[69632, 71680], [12288, 40960]]

# NOTE ON A NAME. `import_module.pick_last` and `SRT.greatest` are NOT upstream
#
# `AMDIP.__getattr__`: `name.replace('reg', 'mm')` replaces EVERY occurrence,

def hc(+cs: List<&2, Char>) -> Char: Maybe.default(&2, Char, List.head(&2, Char, cs), ' ')

def rep.at(+cs: List<&2, Char>, +needle: List<&2, Char>) -> Bool:
  Bool.and(Bool.not(List.is_empty(&2, Char, cs)), Bool.and(Bool.not(List.is_empty(&2, Char, needle)),
    Char.is_eq(hc(cs), hc(needle))))

# `str.replace(needle, repl)`: at the match, emit the replacement and continue
# after the needle. `case h <> t` has already consumed the needle's FIRST
# character, so `m` is `len(needle) - 1` and not `len(needle)` -- the two
# off-by-ones are the two ports that produced `mmegMM_A` and `mmM_A`.
#
# The fuel is the countdown `k` and not the character list, because
# `List.drop` behind a `def` is invisible to bend's decreasing-self-call check
# (MEASURED: `vle.go` with `tl(a)` was refused until the countdown came first).
def rep.drop(+cs: List<&2, Char>, +m: Nat) -> List<&2, Char>: List.drop(&2, Char, cs, m)

def rep.scan(+k: Nat, +m: Nat, +cs: List<&2, Char>, +needle: List<&2, Char>,
             +repl: List<&2, Char>, +acc: List<&2, Char>) -> List<&2, Char>:
  match k:
    case 0n: acc
    case 1n+p: match cs:
      case Nil{}: acc
      case h <> t: Bool.pick(List<&2, Char>, rep.at(cs, needle),
        rep.scan(p, m, rep.drop(t, m), needle, repl, List.append(&2, Char, acc, repl)),
        rep.scan(p, m, t, needle, repl, List.append(&2, Char, acc, [h])))

def AMDIP.name10(+name: String) -> String:
  String.from_list(rep.scan(String.length(name), Nat.sub(String.length("reg"), 1n),
    String.to_list(name), String.to_list("reg"), String.to_list("mm"), []))

# `AMDIP.__getattr__`: the direct lookup first, then the `reg` -> `mm` rewrite,
# then the refusal. `AMDIP.ga` is which of the THREE happened, and the refusal
# carries the upper-cased IP name from `f"{self.name.upper()} has no register ..."`
def AMDIP.ga(+found_direct: Bool, +found_rewrite: Bool) -> U32:
  Bool.pick(U32, found_direct, 1, Bool.pick(U32, found_rewrite, 2, 0))

def AMDIP.ga_err(+ipname: String, +query: String) -> String:
  String.concat(["AttributeError: ", String.to_upper(ipname), " has no register ", query])

# `import_module`. Three conjuncts, and the second is a TUPLE comparison against
# a variable-length tuple -- so `gc_9` (v=(9,)) is `<=` (9,4,3) while `gc_10` is
# not. `import_module.vle` is that comparison and `import_module.vers` is
# `tuple(map(int, c.split('_')[1:]))`.

# the fuel is a `Nat` COUNTDOWN beside the two lists, which is
def vle.go(+k: Nat, +a: List<&2, U32>, +b: List<&2, U32>, +la: Nat, +lb: Nat) -> Bool:
  match k:
    case 0n: Nat.is_le(la, lb)
    case 1n+p: Bool.and(U32.is_le(hd(a), hd(b)),
      Bool.or(U32.is_ne(hd(a), hd(b)), vle.go(p, tl(a), tl(b), Nat.sub(la, 1n), Nat.sub(lb, 1n))))

def min.nat(+a: Nat, +b: Nat) -> Nat: Bool.pick(Nat, Nat.is_le(a, b), a, b)

def import_module.vle(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  vle.go(min.nat(List.length(&2, U32, a), List.length(&2, U32, b)), a, b,
    List.length(&2, U32, a), List.length(&2, U32, b))

def import_module.pick_last(+xs: List<&2, String>) -> String:
  match xs:
    case Nil{}: ""
    case h <> t: Bool.pick(String, List.is_empty(&2, String, t), h, import_module.pick_last(t))

def import_module.n(+xs: List<&2, String>) -> U32: U32.from_nat(List.length(&2, String, xs))

def import_module.err(+submod: String, +name: String, +major: U32, +minor: U32, +patch: U32) -> String:
  String.concat([submod, ".", name, " ", U32.show(major), ".", U32.show(minor), ".", U32.show(patch)])

def import_soc.name(+major: U32) -> String: String.concat(["soc_", U32.show(major)])

def import_asic_regs.n(+regs: List<&2, String>) -> U32: U32.from_nat(List.length(&2, String, regs))

def import_asic_regs.first(+regs: List<&2, String>) -> String:
  match regs:
    case Nil{}: ""
    case h <> t: h

# `sorted(kids)[-1]` -- the GREATEST child, which is NOT what `import_module`
# returns. `SRT.greatest` exists so the difference between "last of __all__" and
# "greatest version" is a ROW rather than a claim in a comment.
def SRT.go(+xs: List<&2, String>, +acc: String) -> String:
  match xs:
    case Nil{}: acc
    case h <> t: SRT.go(t, Bool.pick(String, String.is_gt(h, acc), h, acc))

def SRT.greatest(+xs: List<&2, String>) -> String: SRT.go(xs, "")

# the ORDER of a hand-built `regs.__all__` fixture, which is what makes
# `children[-1]` answer `gc_9_4_2`. The real 28-entry list is WALL 1.
def FAKE_ALL() -> List<&2, String>:
  ["gc_9_4_3", "gc_9_0_0", "gc_11_0_0", "gc_9_4_2", "gc_9_4_3_1", "gfx_9_4_3"]

# THE GATE. Every `amd_` row is a row of `.agents/slop/ext_oracle.py` section
# `am`, which calls the real `amd.py` against the real autogen package.

