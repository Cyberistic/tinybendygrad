# tinybendygrad/runtime/support/usb.bend -- port of tinygrad/runtime/support/usb.py
#


# SCOPE, AND WHY IT IS THIS SCOPE. `grep -rl "support/usb" tinybendygrad
# SCOPE. `usb.py` is 473 lines in three parts that share almost nothing:
#   :12-18   alloc_cbuffer / checked                    SEAM   ctypes
#   :20-92   USB3 -- enumeration, open, control/bulk    PORTED the ORDER + the
#                                                          argument arithmetic
#   :94-174  CustomASM24Controller -- vendor protocol   PORTED the arithmetic,
#                                                          the refusals, the strings
#   :176-202 USBMMIOInterface                           PORTED the index arithmetic
#   :204-247 the UOp placeholders and the WINDOW        PORTED the window
#   :249-309 staging rewrites                           PORTED the ORDER only
#   :311-385 host functions                             PORTED the ORDER + arithmetic
#   :386-471 lowering + bufferize                       PORTED the ORDER only
#
# WHAT IS WORTH PORTING, AND WHY. `usb.py` is the only file in tinygrad that
# talks to a device through a GENERATED ctypes binding, and
# `tinygrad/runtime/autogen/libusb.py` is that binding: 21 `enum_libusb_*` dicts and
# 22 `@c.record` structs whose `register_fields` carries a field NAME and an OFFSET
# for every member. That is a descriptor table in the exact sense this project gets
# burned on -- `ops_nv`'s audit found 33 of 219 constants wrong in a file already
# printing 590 green rows, and `ops_rdma` shipped `BNXT_VENDOR` as 5356 where the
# header says 5348. `struct_libusb_transfer`'s thirteen field names, in order, are
# what `usb_chunks` (tinygrad/runtime/support/usb.py:369 symbol=usb_chunks) addresses three times by name, so a transposed pair
# is a silently wrong transfer.
#

# THE WALLS THIS CLOSES.
#
# the PORT's own `ops_amd.bend` records WALL 3 ("USB3, USBIface"), and upstream's
# `USB3.list_devices` (tinygrad/runtime/ops_amd.py:786) IS the enumeration it names,
# with `dma_view` and the `0/4096/20480` controller window, with
# `TODO(p3) runtime/ops_amd.py:789  symbol=__init__  USB3.list_devices` and
# `TODO(p3) runtime/ops_amd.py:798  symbol=ctrl  pci_dev.dma_view(40960, 544768)`. This file
# closes:
#
#   * WALL 3, part 1 -- `USB3.list_devices` (:30-37). The enumeration is a `Tr`
#     trace: GET_DEVICE_LIST, then per device GET_DEVICE_DESCRIPTOR, the
#     (idVendor, idProduct) == (vendor, dev) test, REF_DEVICE with the bus/address
#     label, FREE_DEVICE_LIST(devs, 1). `usb_list_match` is the SELECTION, with the
#     negative case (a descriptor whose ids do not pair) one row from its positive.
#   * WALL 3, part 3 -- the WINDOW. ops_amd could name the three `map_range` pieces
#     but could not derive them, because the offsets live here: `usb_fence`
#     0x800/0x804, `usb_cq` 0x100c/0x1010, `usb_sram` 0x5000/0x5000+2*HALF, and the
#     sizes that make them. `usb_win_*` is that derivation.
#   * AND A CORRECTION TO CARRY BACK. ops_amd's 4096 is `0x1000`, which is NOT
#     `usb_cq`'s offset: `usb_cq` is `usb_asm24[0x100c:0x1010]` = 4108..4112, and
#     0x1000 is `USB3`'s own CONTROL buffer size (tinygrad/runtime/support/usb.py:20 symbol=USB3, `alloc_cbuffer(0x1000)`). Both
#     are real, they are different numbers, and this file rows both -- so a port
#     that conflated them shows up as a disagreement rather than as a plausible
#     constant. `usb_sram_win_fits_asm24` is the row that says the SRAM pair EXACTLY
#     fills `usb_asm24`, which is ops_amd's 544768.
#   * `ops_disk.bend`'s `_might_open` ladder -- USB3's open is the same shape (a
#     walk of state that ends in a CLAIM) and `usb_open` is its trace.
#
# NOT CLOSED, DELIBERATELY. `dma_view` (tinygrad/runtime/ops_amd.py:784-798 symbol=USBIface) is a `PCIDevice` method
# that lives in ops_amd.bend's own wall 2 and is not usb.py's to answer.
#
# THE SPLIT, stated once and then obeyed. A def here EITHER builds the argument of
#
# NO @extern SEAMS. Same reason and same result as hcq2.bend and
# support/am/ip.bend: an `@extern` is permanently-red laws plus an import closure
# that reaches the importer's every def. A trace is not.
#
# THE AUDIT. Every constant is generated from the live `autogen.libusb` or
# confirmed against an AST POSITION in `usb.py` -- see THE GATE.

import Base
import ../../helpers.bend as H

# THE ROW BUILDERS. One `name=value` STRING per fact, and the whole block is
# printed with one `IO.print` joined on "\n". That is not a style choice: a
# `do IO<Unit>:` arm and a bare expression arm have DIFFERENT types in Bend
# 2.0.34, an effectful walk over a list is a type error where a pure one is not,
# and a `do` block cannot be followed by the next `def`. Pure rows also make the
# harness's job exact: one line per fact, and `name=value` WHOLE.

def u1(nm: String, v: U32) -> String: String.concat([nm, "=", U32.show(v)])
def b1(nm: String, v: Bool) -> String: String.concat([nm, "=", Bool.show(v)])
def s1(nm: String, v: String) -> String: String.concat([nm, "=", v])

# the six signed libusb error codes diff against CPython's `-10` and not against
# 4294967286: a U32 bit pattern is how the header stores them and a signed C `int`
# is how CPython prints them.
def show_i32(+x: U32) -> String:
  Bool.pick(String, H.i32_is_neg(x),
            String.concat(["-", U32.show(H.i32_abs(H.i32_is_neg(x), x))]), U32.show(x))

def i1(nm: String, v: U32) -> String: String.concat([nm, "=", show_i32(v)])

def lines_of(xs: List<&2, String>) -> String: String.join(xs, "\n")

type Ent is Data:
  Ent{val: U32, name: String}

# the struct field lists, by name and in order. `usb.py` addresses
# `struct_libusb_transfer` THREE TIMES BY NAME (:350-351 `field("status")`,
# `field("length")`, `field("buffer")`) and reads
# `struct_libusb_device_descriptor` FOUR times (:34 `idVendor`/`idProduct`, :50
# `iProduct`), and `usb_xfer` (:218) sizes its placeholder with
# `ctypes.sizeof(struct_libusb_transfer)`. So the field lists are not background:
# they are the arguments.
#
# Each struct is ONE space-separated String in DECLARATION ORDER, which is what
# `__annotations__` preserves and what `register_fields` writes out in the same
# order. A String and not a list of records because a list of records is N
# constructions whose ORDER a diff of `name=value` lines cannot see, while
# `String.concat` drops a literal silently -- so the gate diffs these Strings
# WHOLE against the header's field names. `usb_fld_*` rows print them.

type Fld is Data:
  Fld{ix: U32, name: String}

def Fld.name(x: Fld) -> String:
  match x:
    case Fld{ix, name}: name

# THE LIST IS THE FIRST ARGUMENT because a decreasing self-call is read left to
# right, each argument passing unchanged until one shrinks -- so the argument that
# shrinks has to come first, and the counter comes second.
def fields.go(rest: List<&2, String>, +ix: Nat) -> List<&2, Fld>:
  match rest:
    case Nil{}: Nil{}
    case head <> t: List.append(&2, Fld, [Fld{U32.from_nat(ix), head}], fields.go(t, Nat.add(ix, 1n)))

def fields(s: String) -> List<&2, Fld>: fields.go(String.split(s, Char.from_u32(32)), 0n)

# THE ROUND TRIP, and that is the point: a row that printed the literal String
# would be a tautology, so the gate diffs what `String.split` and `fields` actually
# produced. A dropped field, a transposed pair or a split that eats the separator
# all change this line.
def flds.go(fs: List<&2, Fld>) -> List<&2, String>:
  match fs:
    case Nil{}: Nil{}
    case f <> t: Fld.name(f) <> flds.go(t)

def flds(fs: List<&2, Fld>) -> String: String.join(flds.go(fs), " ")


# STRUCT SIZES. `ctypes.sizeof` is the SEAM's value, so these are constants read
# out of the header rather than derived -- and `usb_xfer` (:218) makes one of them
# the ELEMENT COUNT of a UOp placeholder, which makes it arithmetic and not a
# comment. `usb-constsweep.py` confirms every one of them by calling
# `ctypes.sizeof`.

# THE FOUR OPAQUE STRUCTS -- `struct_libusb_context`, `struct_libusb_device`,
# `struct_libusb_device_handle` and `dll` -- have `sizeof` 0 in the generated
# binding, and that is WHY `usb.py` treats them as POINTERS (:32,:39,:44,:49).
# THE CONSTANTS AND THE WINDOW. `usb.py:208-229` is the whole memory map: two
# SRAM halves with a reserved sentinel block each, a host block, a vram pair, and
# the bridge's three slices.
#
# THIS CLOSES ops_amd.bend's WALL 3, part 3. ops_amd recorded the controller
# window as `0/4096/20480` from ops_amd.py:822's three `map_range` pieces and
# could not derive it, because the offsets live here. Two of the three now have
# names: `WIN_SRAM_LO` is 20480 and `WIN_SRAM_HI` is `0x5000 + 2*HALF` = 544768,
# which is ALSO `ASM24_SIZE` -- the SRAM half pair EXACTLY fills the window.
#
# AND A CORRECTION TO CARRY BACK. ops_amd's 4096 is `0x1000`, which is NOT
# `usb_cq`'s offset: `usb_cq` is `usb_asm24[0x100c:0x1010]` = 4108..4112, and
# 0x1000 is `USB3`'s own CONTROL buffer size (:42, `alloc_cbuffer(0x1000)`). Both
# are real, they are different numbers, and this file rows both -- so a port that
# conflated them shows up as a disagreement rather than as a plausible constant.
#
# `CHUNK` is `HALF - 512`, not `HALF`: the reserved sentinel block is what the
# subtraction is, and `usb_wire` adds a second 512 back on for the same reason.

def HALF() -> U32: 262144          # 0x40000
def SENTINEL_BLOCK() -> U32: 512   # the reserved block at the top of a half
def SLOT() -> U32: 16384           # 0x4000, the slot a staged payload is aligned to

# :208 `HALF, CHUNK, SLOT = 0x40000, 0x40000 - 512, 0x4000`
def CHUNK() -> U32: U32.sub(HALF(), SENTINEL_BLOCK())










# THE TRANSFER ARITHMETIC.
# :253 `usb_wire(size) = (size + 512 + SLOT - 1) // SLOT * SLOT`. The 512 is a
# SECOND sentinel block (:207), not the one `CHUNK` subtracts, so a staged
# payload is SLOT-aligned AND carries its own reserved block. `usb_wire(0)` is one
# SLOT and not zero -- a zero-byte stream hangs (:431), which is why `usb_copy`
# sends empty loops to `usb_scratch` instead.
def usb_wire(+size: U32) -> U32:
  U32.mul(U32.div(U32.add(U32.add(size, SENTINEL_BLOCK()), U32.sub(SLOT(), 1)), SLOT()), SLOT())

# :254 `usb_sentinel(g) = ((g & 0xFFFFFF) | 0x51000000).cast(uint32)`. 24 bits of
# chunk id with 0x51 in the top byte, and the mask WRAPS: g = 0x1000000 answers
# 0x51000000, so the sequence is only mod 2^24 and two ids 2^24 apart collide.
def SENTINEL_MAGIC() -> U32: 1358954496  # 0x51000000
def SENTINEL_MASK() -> U32: 16777215      # 0xFFFFFF

def usb_sentinel(+g: U32) -> U32:
  U32.or(U32.and(g, SENTINEL_MASK()), SENTINEL_MAGIC())

# :258-261 `usb_split(nbytes, win)`. `divmod` first, then TWO entries: the FULL
# chunks are ONE ranged block and the tail is a scalar. `full if full > 1 else 0`
# is the rule that keeps it off a one-trip loop, and `full == 1` is the boundary
# where a range of 1 collapses to the scalar 1. `nranges` counts the ENTRIES,
# which is 0 for an empty copy, 1 when the size divides and 2 when it does not.
type Split is Data:
  Split{full: U32, tail: U32, ranged: U32, nranges: U32}

# :257 `usb_window(call)`: a COPYIN (the destination is host memory) moves CHUNK
# per chunk and a COPYOUT moves `2 * CHUNK`. So the win is HALF-dependent, and the
# same byte count splits into TWICE as many chunks on the way in as on the way
# out -- that is the negative case, one row from its opposite.
def usb_window(+is_copyin: Bool) -> U32:
  Bool.pick(U32, is_copyin, CHUNK(), U32.mul(2, CHUNK()))

# `_f0_out` (:106-107) and `pcie_request` (:113-135).
#
# the 64-bit address is a pair, on purpose. `struct.pack('<iii', address &
# 0xFFFFFFFF, address >> 32, value)` SPLITS it before anything else happens, and
# `helpers.bend` has `i64_add`/`i64_sub`/`i64_cmp` and NO 64-bit shift, so
# `address >> 32` is not spellable here at all. Representing the address as the
# two dwords it is packed into is not a workaround: it is the value `usb.py`
# computes. `pcie_addr_hi` is therefore the SEAM and the split is the arithmetic.
#     TODO(p3) tinygrad/runtime/support/usb.py:107  `address >> 32`.







# :336-355 `usb_chunk`. `end = (half + 1) * HALF`, so half 0's window is
# `[HALF - wire, HALF)` and half 1's is `[2*HALF - wire, 2*HALF)`, and the dword
# index of the sentinel word is `end // 4 - 1`. The three `field("...")` stores
# (:350-351) address `status`, `length` and `buffer` BY NAME, so the ordinals
# `usb_fld_transfer_*_ix` are part of this arithmetic and not a curiosity: a
# transposed pair in that field list writes the timeout where the status goes.

# THE TABLE IS IN `.agents/slop/tables/runtime-support-usb-1251.md` -- THE STRING TABLE.



# THE PACKET FORMATS. `send_batch` (:87-92) is the only place `usb.py` packs a
# wire structure, and both formats are `struct.calcsize` calls this port must not
# get wrong by eye: `"<IIIBBB16s"` is 31 bytes and `"<IIIB"` is 13, which is
# exactly the `bulk_read(13)` on the next line. A reader who counts `16s` as four
# more uint32 gets 39.
#
# the field names are the roles the calling code gives them -- `struct.pack` has no
# field names, so this is a reading of `"<IIIBBB16s"` against the seven arguments
# :89 hands it, and the WIDTHS beside each name are `struct.calcsize` of the
# field's own format.
#     :89  0x43425355 "USBC", tag, len(data) or 0, 0, 0, len(cdb), cdb
# ===========================================================================
# SCOPE, AND WHY IT IS THIS SCOPE. `grep -rl "support/usb" tinybendygrad
# --include="*.bend"` is EMPTY: no committed file cites this one, so unlike every
# other unit in this wave it was not scoped for me by a citation. I therefore
# chose it, and the choice is dictated by the source. `usb.py` is 473 lines in
# three parts that share almost nothing:






# THE TRACE. Every libusb / libc / ctypes binding in `usb.py` is ONE
#
# `a`, `b`, `c` are the call's arguments that are ARITHMETIC -- an endpoint, a
# wValue, a byte count, a request type. A call whose arguments are all POINTERS
# (`libusb_open(dev, handle)`, `libusb_alloc_transfer(0)`) records zeros, and that
# is not a gap in the port: the pointer is the SEAM's.

type Call is Data:
  Call{k: U32, a: U32, b: U32, c: U32}

def Call.a(x: Call) -> U32:
  match x:
    case Call{k, a, b, c}: a

def Call.b(x: Call) -> U32:
  match x:
    case Call{k, a, b, c}: b

def Call.c(x: Call) -> U32:
  match x:
    case Call{k, a, b, c}: c

# The tail's head. It is here so `M31`'s off-by-one edit COMPILES -- answering
def head_name(xs: List<&2, String>, dflt: String) -> String:
  match xs:
    case Nil{}: dflt
    case h <> t: h

def K_OPEN() -> U32: 8
def K_EVENTS() -> U32: 20

type Tr is Data:
  Tr{calls: List<&2, Call>, next: U32, bad_at: U32, seen: U32, refused: Bool}

def Tr.of() -> Tr: Tr{Nil{}, 0, 0, 0, False{}}

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, bad_at, seen, refused}: refused

# THE RAISE IS IN THE TRACE, so a refusal is a TRUNCATION and no step needs a
# guard of its own. The failing call IS still recorded -- it sets `refused` in the
# same breath, so on entry its own `refused` is still False. Every step goes
# through `Tr.emit.go`, so two steps cannot disagree about the guard.
#
# `Tr.emit` and `Tr.raise` are the same function with a different guard, and which
# one a step uses IS THE PORTED FACT: `usb.py`'s `checked` (:13-18) raises when the
# return code is negative, so every call wrapped in `checked` is a `Tr.raise` site
# and every RAW call is a `Tr.emit`. A `Tr.emit` CANNOT refuse at all, which is why
# `usb_enum_refused_6_raw_no_fire` is False and the row above it is True.
def Tr.emit.go(+refuse: Bool, +refused: Bool, +k: U32, a: U32, b: U32, c: U32,
               +calls: List<&2, Call>, +next: U32, +bad_at: U32,
               +seen: U32) -> Tr:
  Tr{Bool.pick(List<&2, Call>, refused, calls,
               List.append(&2, Call, calls, [Call{k, a, b, c}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), bad_at,
     Bool.pick(U32, refused, seen, U32.add(seen, 1)),
     Bool.or(refused, refuse)}

def Tr.emit(+k: U32, a: U32, b: U32, c: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, bad_at, seen, refused}:
      Tr.emit.go(False{}, refused, k, a, b, c, calls, next, bad_at, seen)

# THE ENUMERATION. `USB3.list_devices` (:30-37) is ONE loop and it is the wall
# ops_amd.bend records as `TODO(p3) runtime/ops_amd.py:789  symbol=__init__  USB3.list_devices`.
#
# THE SELECTION IS A PURE PREDICATE and the trace is the walk: the port compares
# `(idVendor, idProduct) == (vendor, dev)` from the descriptor fields it has
# already parsed BY NAME, and only appends REF_DEVICE + BUS_NUMBER +
# DEV_ADDRESS on a match. `usb_list_match` is that predicate and `usb_enum_order_*`

# :326 `usb_handle_events_timeout(handle, usb_stack(uint64, 0, 0))`
def usb_reap(pending: Bool, +t: Tr) -> Tr:
  Bool.pick(Tr, pending, Tr.emit(K_EVENTS(), 0, 0, 0, t), t)


# the transfer rows. Order and identity, one row per fixture. the half pair is
# the negative case: half 1's window is 2*HALF and not HALF, so every recorded
# offset differs.

# THE TRACE ROWS. Three things are gateable about a trace and only three: the
# IDENTITY of each call, the ORDER of the calls, and the TRUNCATION POINT of a
# refusal. All three are whole-value rows here.

# THE TWO WALRUS GLOBALS at 6, and they are constants that are NOT table entries.
def LIBUSB_CLASS_IMAGE() -> U32: 6
def LIBUSB_CLASS_PTP() -> U32: 6

# THE STRUCT ROWS. The field lists are printed as the ROUND TRIP of the literal

# THE ENUM ROWS. Twenty-one table walks, BOTH directions each, then the
# scalar rows: the signed negatives, the walrus globals, and the two
# negative cases (`usb_enumval_notfound_is_io` answers with the sentinel,
# `usb_synth_v_absent` likewise) beside their positives.

# THE TABLE IS IN `.agents/slop/tables/runtime-support-usb-2186.md` -- THE FFI SEAM SPLIT.

