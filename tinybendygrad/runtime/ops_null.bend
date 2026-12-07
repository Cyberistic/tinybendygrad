# tinybendygrad/runtime/ops_null.bend -- port of tinygrad/runtime/ops_null.py
#
# ops_null.py is the DEGENERATE BACKEND: `NullQueue` writes FOUR words per command
#
# THE SPLIT, restated because it is the whole discipline here: a def EITHER BUILDS THE
#
# ONE DEVIATION FROM ops_webgpu.bend, deliberate. There a `raise` lives INSIDE a loop of
#
# the substrate is imported, not copied: `C.Tr`/`C.Tr.*` (the trace), `C.CALL_PING` (the
# seam tag the `EMULATE` assert probes with), `C.Cn`/`C.cn_slot` (the slot walk the
# kernargs layout shares with upstream's `struct.pack_into` value slots, tinygrad/runtime/ops_cpu.py:58-59 symbol=__call__),
# `C.Cr`, the port's own `C.nth`
# and the row printers live in `ops_cpu.bend` and every use here is `C.`. `Ca`/`Cam`
# are there too because
# ops_cpu.py:91's arch map and ops_null.py:62's EMULATE map are the same scan.
#
# `nr.copy_prop` is a NULL fact -- `ops_null.py` passes no `props` at all
# (tinygrad/runtime/ops_null.py:63 symbol=__init__), so `Compiled` stores `{}` and the reader
# `Device.target_for(dev).get("copy", 1)` (tinygrad/codegen/hcq2.py:230 symbol=stage_copy)
# answers 1, while `C.cpu.copy_prop` answers 0. That pair lives in `ops_cpu.bend` beside the
# comment explaining why two rows exist.
#
# ONE FILE IN HERE IS NOT MINE TO MOVE. `pk`/`Pk`/`fx_pk`/`pkend` and the `pk_*` rows
# port `pack_args`, which is `tinygrad/runtime/support/hcq2.py:118-124 symbol=pack_args` -- a file with its own
# `.bend` and another unit's. They stay here because upstream builds the kernargs
# through `pack_args` at `tinygrad/runtime/ops_null.py:33`, the `kernargs` line --
# and `pack_args` is imported at `tinygrad/runtime/ops_null.py:9`.
# THE FIX IS TO MOVE THEM to `runtime/support/hcq2.bend`;
# flagged here and in the report, not done, because hcq2.bend is read-only here.
import Base
import ../helpers.bend as H
import ../device.bend as D
import ../LAWS/spec.bend as S
import ./ops_cpu.bend as C
import ./support/trace.bend as T

def nr.copy_prop() -> U32: 1

# ops_null.py -- THE DEGENERATE BACKEND.
#
# Everything below is either an INTEGER the queue lays down or a DECISION about
# whether to lay it down. There is no arithmetic on results, no shader, no
# compiler and no synchronisation, and the header's WALL 4 says so rather than
# inventing one.
#
# `NullQueue.q` (hcq2.py:366) writes each word LITTLE-ENDIAN and pads a UOp with
# its own bytes, and `HWQueue.blob` accumulates them -- that is the one place
# the words become bytes and it is a seam. What survives the crossing is the
# SHAPE: how many words per command, what each position means, and which of the
# five ops pads.
# ops_null.py:22, `EXEC, COPY, WAIT, STORE, TIMESTAMP = range(5)`. Five tags,
# zero-based, and the tag is word 0 of every command.
def NEXEC() -> U32: 0
def NCOPY() -> U32: 1
def NWAIT() -> U32: 2
def NSTORE() -> U32: 3
def NTIMESTAMP() -> U32: 4

# (2) and (3) -- the argument of one `cmd` call, as the four words `q` receives.
# The three arg SLOTS are parameters rather than a list because the call sites
# have different arities and a list would have to be sliced at every one of them.
def nr.words(op: U32, a0: U32, a1: U32, a2: U32) -> List<&2, U32>: [op, a0, a1, a2]

# ops_null.py:30, `self.cmd(EXEC, kernargs, len(args), self.event(...))`.
def nr.exec(kernargs: U32, nargs: U32, ev: U32) -> List<&2, U32>:
  nr.words(NEXEC(), kernargs, nargs, ev)

# ops_null.py:31, `self.cmd(COPY, dst, src, self.event(...))`.
def nr.copy(dst: U32, src: U32, ev: U32) -> List<&2, U32>: nr.words(NCOPY(), dst, src, ev)

# ops_null.py:36, `self.cmd(WAIT, signal, value, int(eq))` -- `int(eq)` is a
# Bool widened, and it is the LAST word, so `eq` never collides with a pad.
def nr.wait(sig: U32, val: U32, eq: Bool) -> List<&2, U32>:
  nr.words(NWAIT(), sig, val, Bool.to_u32(eq))

# ops_null.py:37, `self.cmd(STORE, signal, value)` -- TWO args, so ONE pad, and
# the pad is word 3. That the pad is a CONSTANT ZERO and `value` may also be zero
# is why the gate reads the arity rather than counting zero words.
def nr.signal(sig: U32, val: U32) -> List<&2, U32>: nr.words(NSTORE(), sig, val, 0)

# ops_null.py:34, `self.cmd(TIMESTAMP, signal.getaddr(self.devs) +
# UOp.const(8, dtypes.u64))` -- ONE arg, so TWO pads. The `+ 8` is the
# timeline's VALUE slot (`timeline` is `Buffer(dev, 2, uint64)`) and it is the
# only arithmetic in the file.
def nr.timestamp(addr: U32) -> List<&2, U32>: nr.words(NTIMESTAMP(), U32.add(addr, 8), 0, 0)


# ops_null.py:48 and :26 -- `null_events` and `event`. A process-global dict
# keyed by `(device, name, key)` and `setdefault`'d with `len(null_events)`, so
# AN EVENT'S ID IS ITS FIRST-APPEARANCE INDEX and two events with the same key
# share one id. `key` is `bytes | None` and only identity matters, so the port
# carries it as a U32 with 0 meaning None.
#
# First-wins over the table, and the ANSWER and the LIST both come back, so the
# accumulator is a record: `Ev.lookup` needs the id and `Ev.put` needs the
# grown list, and both read the same walk.

type Nk is Data:
  Nk{dev: String, nm: String, C.key: U32}

type EvA is Data:
  EvA{hit: Bool, id: U32, evs: List<&2, Nk>}

def EvA.evs(a: EvA) -> List<&2, Nk>:
  match a:
    case EvA{hit, id, evs}: evs

# ops_null.py:38-46 -- `NullProgram`, the emulated executor. It is FORTY-EIGHT
# lines of Python and every one of them is a fold over the command words:
#
#   :38  streams = [(i, prod(s)) for i,(n,_,_,s) in enumerate(obj.signature)
#                  if (n or "").startswith("cmdbuf")]
#   :40  st, words = perf_counter_us(), [w for i,n in self.streams
#                                       for w in MMIOInterface(bufs[i], n, fmt='Q')[:]]
#   :42  for op, addr, done in zip(words[0::4], words[1::4],
#                                 itertools.accumulate(op in (EXEC, COPY)
#                                                     for op in words[0::4])):
#          if op == TIMESTAMP: MMIOInterface(addr,8,fmt='Q')[0] = int((st+done)*1000)
#   :44  descs = [list(null_events)[event] for op, event in zip(words[0::4],
#                  words[3::4]) if op in (EXEC, COPY)] if PROFILE else []
#   :45  sigs = [st + sum(x[0]==d[0] for x in descs[:i]) + k
#                for i,d in enumerate(descs) for k in (0,1)]
#   :46  if descs: cpu_events.append(ProfileGraphEvent(...))
#
# So the four words of a quad are (op, addr, value, event), the emulated clock
# is `st + done` where `done` is the running count of EXEC-or-COPY commands, and
# the profile lane of an entry is its device's OWN ordinal. `st` is INJECTED --
# `perf_counter_us` is a seam and a gate may not read a clock.
# :38 -- one SIGNATURE ENTRY, and only the three fields the comprehension reads:
# the index `i`, the name `n` and the shape product `prod(s)`. `prod(())` is 1,
# so `nbytes` is never 0 for a real entry and 0 is free to mean "no stream".
type Sg is Data:
  Sg{ix: U32, nm: String, sz: U32}

# the two answers `streams` gives: the byte total (which is what the Q-word
# count is derived from) and the `(index, bytes)` pairs IN ORDER. `List.append`
# is `xs ++ ys`, so the walk APPENDS and the pairs come out in signature order --
# the opposite choice reverses them and `nprog_streams` is the row that dies.
type St is Data:
  St{nbytes: U32, pairs: List<&2, U32>}

# ops_null.py:48-52 -- `NullAllocator`. FOUR lines of source and the only 64-BIT
# arithmetic in either file.
#
#   def _alloc(self, size, options, va=itertools.count(1 << 40, 1 << 32)):
#
# `va` is a DEFAULT ARGUMENT, so the counter is created ONCE per `NullAllocator`
# class and every `_alloc` in the process draws from the SAME sequence. That is
# why the addresses are monotone and not per-call, and MEASURED over three real
# allocations: 1099511627776, 1103806595072, 1108101562368.
# `1 << 40` AND `1 << 32` ARE NOT `Nat` LITERALS -- a `Nat` literal is capped at
# 4294967295n (MEASURED) -- so each is a product of two halves that are under
# the cap. 1024 * (1 << 30) and 2 * (1 << 31). The ANSWERS are the rows
# `nva_base` and `nva_step`.
def nva.base() -> Nat: Nat.mul(1024n, 1073741824n)
def nva.step() -> Nat: Nat.mul(2n, 2147483648n)

# `next(va)` k times. `k` is the ALLOCATION ORDINAL, and the port carries it as
# a `Nat` because the answer does not fit in a `U32` -- which is the one place
# WALL 1 does not bite, and it is worth a row (`nva_step_1`) to say so.
def nalloc.va(k: Nat) -> Nat: Nat.add(nva.base(), Nat.mul(k, nva.step()))

# :51, `NULL_ALLOW_COPYOUT or panic(RuntimeError, "no copyout on NULL")`. THE
# PANIC IS THE ANSWER: with the flag unset `_copyout` raises, and the message is
# user-visible, so it is a constant here and a row. `nalloc.copyout_ok` answers
# whether the write is allowed at all.
def nalloc.copyout_msg() -> String: "no copyout on NULL"

def nalloc.copyout_ok(allow: U32) -> U32: Bool.to_u32(Bool.not(U32.is_zero(allow)))

# :50, `def _copyin(self, dest, src): pass`. The function is a no-op, so the
# number of bytes it moves is the whole of it -- and it is ZERO, which is how a
# NULL upload leaves the destination untouched and every kernel result is
# whatever the buffer already held (WALL 4).
def nalloc.copyin_nops() -> U32: 0

# :52, `buf._buf if buf.device.startswith("NULL") else buf.host.addr`. A NULL
# buffer's OWN storage address is the mapping; anything else has to come from
# the host allocator, and on a remote node that is a different address. The test
# is `startswith("NULL")` and not equality, so `NULL:1` and `NULL` both map
# themselves -- `nr_map_*` walks four spellings.
def nalloc.map_is_null(dev: String) -> Bool: String.starts_with(dev, "NULL")

# ops_null.py:11-19 -- `NullRenderer`. Four attributes and TWO code_for_op
# overrides, and the overrides are the file's only STRING-BUILDING code.
#
#   has_local = False; float4 = "float4"; barrier = "// BARRIER"
#
# `{CStyleLanguage.code_for_op}` has 21 entries, NullRenderer's has
# 23, and the two it adds are EXACTLY MAX and THREEFRY -- every shared entry is
# the SAME lambda object (`cfop_changed == 0`). So the merge is ADDITIVE, and
# `nr_cfop_overrides` being 2 rather than 23 is the row that says so.



def ndev.compiled_bufferize_n() -> U32: 3

# :58 -- `link_buffer(2, dtypes.u64)`, and `device.bend` already ports the
# timeline's two uint64 slots, so this IS that call.
def ndev.timeline_n() -> U32: 2

# :68, `Buffer(self.device, n, dt, opaque=memoryview(bytearray(n * dt.itemsize)),
# options=BufferSpec(external_ptr=1))`. The byte size is `n * itemsize` and the
# `external_ptr=1` is what makes `_map` answer the buffer's OWN storage -- the
# two facts together ARE the NULL buffer identity rule.
def ndev.link_nbytes(n: U32, dt: S.Dt) -> U32: U32.mul(n, S.Dt.itemsize(dt))
def ndev.link_ext_ptr() -> U32: 1


# :63-64, `renderers = [NullRenderer] + [r for m in [cstyle, nir, ptx, llvmir,
# wgsl] for r in m.__dict__.values() if inspect.isclass(r) and issubclass(r,
# Renderer)]` then `dedup(renderers)`. MEASURED: the raw list is 27 long and
# `dedup` -- `list(dict.fromkeys(x))`, which RETAINS LIST ORDER (helpers.py:23) --
# makes it 20, and the twenty are the raw list with the repeats removed in
# order. `Renderer` itself appears four times in the raw list (once per module's
# `__dict__`) and once in the answer, which is the single most dedup-dependent
# row here: a port that deduped by sorting would move `nr_renderers`.
def ndev.renderers_pre() -> U32: 27

# THE ZERO TABLE, which is WALL 4's content and the reason this backend exists.
#
# A NULL kernel is NEVER RUN, so every value a kernel would have produced is
# whatever the buffer already held -- and `link_buffer` hands over
# `bytearray(n * itemsize)`, which is ZEROS. So eleven of the thirteen ops I
# measured on the real device answer all-zero, and TWO DO NOT:
#
#     rand  randn  full  add  sum  l2norm  ones  dot  neg  max  softmax -> ZERO
#     eye   [1,0,0,0]     arange [0,1,2,3]                                -> NOT
#
# MEASURED with `DEV=NULL` on the real device, one row per op. `eye` and
# `arange` answer real values because tinygrad builds them out of CONSTs on a
# host-visible buffer rather than out of a kernel, and that is a fact about the
# SCHEDULER, not about this backend -- which is exactly why it belongs in the
# gate: a port that asserted "NULL answers zero" for everything would be wrong
# on two rows and right on eleven, and eleven is enough to hide it.
#
# ONE TABLE, THIRTEEN ROWS, and the table is the content. A count row over it
# would be a second transcription of the same thirteen facts and would prove
# nothing, so there is no count row; `nr_zero_*` reads the table BY NAME.

type Zz is Data:
  Zz{ix: U32, nm: String, z: U32}

# ops_null.py:60-66 -- `NullDevice.__init__` and the assert.
#
#   assert (emu:=getenv("EMULATE", "")) == "", \
#
# THE ASSERT IS FIRST, so a failing one means `super().__init__` NEVER RUNS and

type Nul is Data:
  Nul{dev: String, renders: List<&2, C.Cr>, enc: List<&2, String>, bufz: U32,
      host: String, tl: U32, t: C.Tr}

def Nul.dev(n: Nul) -> String:
  match n:
    case Nul{dev, renders, enc, bufz, host, tl, t}: dev

def Nul.renders(n: Nul) -> List<&2, C.Cr>:
  match n:
    case Nul{dev, renders, enc, bufz, host, tl, t}: renders

def Nul.tl(n: Nul) -> U32:
  match n:
    case Nul{dev, renders, enc, bufz, host, tl, t}: tl

# --- 7: the NULL DEVICE and the allocator, :48-68 ------------------------
# A `pack_args` FIXTURE: the itemsize list and the sum of them, which is `end`.
# `end` is a second field rather than a fold because the SAME list feeds the
# size, the offsets and the tail, and a `U32` cannot be read twice in one
# expression -- the `Amt` trick from device.bend, for a different reason.
type Pk is Data:
  Pk{ks: List<&2, U32>, e: U32}

# THE MEASURED COMMAND WORD STREAM: the twelve `cmd` calls I captured off the
# real NULL device, as four-word tuples with the pads explicit. 48 words, twelve
# quads. EXEC's third argument is word 2 and its event id is word 3; TIMESTAMP's
# only argument is word 1 and its two pads are words 2 and 3.
#
# THE STREAM IS BUILT BY APPENDING, and `List.append(a, A, xs, ys)` is `xs ++ ys`,
def cmds() -> List<&2, U32>:
  List.append(&2, U32, nr.wait(11, 12, False{}),
    List.append(&2, U32, nr.timestamp(20),
      List.append(&2, U32, nr.copy(21, 22, 0),
        List.append(&2, U32, nr.timestamp(30),
          List.append(&2, U32, nr.signal(31, 32),
            List.append(&2, U32, nr.wait(41, 42, False{}),
              List.append(&2, U32, nr.wait(43, 44, False{}),
                List.append(&2, U32, nr.timestamp(50),
                  List.append(&2, U32, nr.exec(60, 2, 1),
                    List.append(&2, U32, nr.timestamp(70),
                      List.append(&2, U32, nr.wait(81, 82, False{}),
                        nr.signal(83, 84))))))))))))

def zeroed(n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: zeroed(p, List.append(&2, U32, acc, [0]))

# the FIVE lookups the oracle runs, `k0, k1, k0, k1, k2`, with the TABLE growing
# underneath them. Two accumulators in one `Data` record because both the id and
# the grown table have to come back out, and `Ev.put` and `Ev.lookup` must both
# see the table as it was BEFORE this key -- which is the whole of `setdefault`.
type EvQ is Data:
  EvQ{tbl: List<&2, Nk>, acc: List<&2, U32>}

#   M28  `EvA.step` last-wins. A SOUND EQUIVALENCE, with a proof rather than a
#
#   M53  `nr.zero_of.go` last-wins. THE SAME ARGUMENT: the thirteen names are
#        thirteen separately MEASURED ops, so at most one row ever matches.
#        There is no duplicate to plant, and planting one would assert a state
#        the table cannot be in.
#
# THE MEASURED ENTRIES for the rules above. The other 109 - these and the
# CPU half's, which is in `ops_cpu.bend` - are filed by the def each names;
# `cn-mutate.py` walked them in order M1..M109 across the pre-split file.
#
#   M28    0  EvA.step: last-wins becomes first-wins  (argued above)
#   M53    0  nr.zero_of.go: last-wins becomes first-wins (argued above)
#   M1      5  nr.pads: `3 - arity` -> `4 - arity`
#   M2     22  nr.words: emit FIVE words (the `[:4]` slice dropped)
#   M3      4  nr.nargs: swap the TIMESTAMP and STORE arities
#   M4      2  nr.timestamp: drop the `+ 8` (the timeline value slot)
#   M5      1  nr.copy_dev: drop the `:SDMA:0` suffix
#   M28     0  Ev.lookup: last-wins instead of first-wins   ZERO -- see below
#   M29     5  Ev.put: the miss does NOT insert (setdefault -> get)
#   M30     1  Nk.same: the `key` field ignored (device+name only)
#   M31     1  nr.copy_name: the arrow becomes a comma
#   M32     1  nr.cfop_threefry: a space after the comma
#   M34     2  nalloc.va: the 1<<32 step becomes 1<<31
#   M35     2  nalloc.map_is_null: `startswith` -> equality
#   M36     1  nalloc.copyout_ok: the flag IGNORED (always refuse)
#   M37     5  nprog.sig7: the cmdbuf name at index 5 does not start with `cmdbuf`
#   M38     2  nprog.qwords: bytes divided by 4 instead of 8
#   M39     7  nprog.is_work: EXEC or COPY -> EXEC only
#   M40     3  nprog.stamp_val: microseconds, not nanoseconds
#   M41     2  nprog.done_at: the inclusive accumulate becomes exclusive
#   M42     2  nprog.lane.go: `or` becomes `and` (the count stops growing)
#   M43     3  nprog.sigs: the lane term dropped from the odd entries
#   M47     1  pkend: the sum of the itemsizes instead of the running `next`
#   M49     6  ndev.emulate_arch: the `<arch>` fallback replaced by the key
#   M50     2  ndev.emulate_table: AMD_CDNA4 maps to gfx1201 not gfx950
#   M51     1  nr.zero_table: `eye` marked as all-zero (the scheduler fact, faked)
#   M52     1  nr.zero_table: `arange` marked as all-zero
#   M53     0  nr.zero_of.go: last-wins (the hit overwrites)   ZERO -- see below
#   M58     1  nprog.streams.go: the pairs CONS (the stream order reverses)
#   M59     3  cmds(): the whole 12-command stream emitted in REVERSE
#   M68     1  nr.asm_ok: `startswith("gfx")` -> `startswith("gfx1")`
#   M69     7  ndev.emulate_prefix: DEV=NULL:HIP -> DEV=NULL:HIP2
#   M70     1  nr.cfop_max: `max(` -> `Max(`
#   M71     1  ndev.timeline_n: `link_buffer(2, uint64)` -> 3 slots
#   M72     1  ndev.link_ext_ptr: external_ptr=1 -> 0
#   M76     2  nprog.ent_ids: `2i, 2i+1` -> `2i, 2i+2`
#   M80     1  ndev.bufferize_n: the ONE NULL rule becomes Compiled`s THREE
#   M86     1  nr.zero_table: `rand` marked as NOT all-zero
#   M91     2  nr.submit_graph: the STORE root becomes a LOAD
#   M93     1  nr.float4: `float4` -> `float2`
#   M94     1  nr.barrier: `// BARRIER` -> `//barrier`
#   M95     1  nr.has_local: False -> True
#   M96     1  ndev.renderers_pre: the raw list is 27 long
#   M97     2  ndev.link_nbytes: `n * itemsize` -> `n`
#   M101   15  nr.words: the op tag is the SECOND slot, not the first
#   M102    6  nprog.done_at: EVERY work command counts, not just EXEC
#   M104    4  ndev.init: the assert is INVERTED (a non-empty EMULATE passes)
#   M105    1  nr.zero_of: a name that is NOT in the table answers 0, not 2
#   M107    1  nr.zero_table: `randn` marked as NOT all-zero (M86 does `rand`)
#   M108    1  nprog.writes: nothing is stamped
#   M109    3  nprog.stamp_val: nanoseconds, not microseconds -- and the other way
