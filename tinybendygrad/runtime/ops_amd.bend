
#   * `pd.lds` used `ceildiv` where `tinygrad/runtime/ops_amd.py:522 symbol=_amd_program_image` uses `//`, i.e. FLOOR, so
import Base
import ../helpers.bend as H
import ../device.bend as D
import ./support/trace.bend as T

# ops_amd.py:36, "based on a comment in nvd.h".
# :37-39. The three `WAIT_REG_MEM_FUNCTION_*`.
# `hsa.AMD_KERNEL_CODE_PROPERTIES_*`. The two bits :553 and :560 read.
# `hsa.amd_queue_t`, :929-930. `AMD_QUEUE_PROPERTIES_IS_PTR64 | ENABLE_PROFILING`.
# :976-977, the scratch alignment ladder, keyed on `target[0] != 9`.
# :974/:990, the floor on a private segment.
# :951-952, the four per-CU sizes in `wg_data_size`.
# :956, the ring size, and :957 the eop buffer.
# :880, the two SDMA copy ceilings.
# :838-840, the three class attributes.
# :99, `wgp << 2 | (instance or 0)`.
# :378, the three architected SGPRs of a private segment.
# :891, `ctx.queue_buffer(b.tag)` and :944's allow-list, in Python's order.
# the four device-call kinds the trace carries, as a Tag per class
def IFACE_MOCK() -> U32: 4
type Pd is Data:
  Pd{desc_off: U32, entry_off: U32, rsrc1: U32, rsrc2: U32, rsrc3: U32,
     wave32: Bool, priv: U32, grp: U32, kaseg: U32, edp: U32, epsgpr: U32}

type E is Data:
  E{k: U32, n: U32}

type A is Data:
  A{at: U32, k: U32}



type Dev is Data:
  Dev{iface: U32, target: U32, t0: U32, t1: U32, t2: U32, xccs: U32,
      se_cnt: U32, cu_cnt: U32, waves_per_cu: U32, wave_cnt: U32,
      max_copy_size: U32, is_aql: Bool, ver: U32, sdma: U32, t: T.Tr}

def Tr.of() -> T.Tr: T.Tr{Nil{}, 0, False{}, 0, 0}

def Tr.reset(t: T.Tr) -> T.Tr:
  match t:
    case T.Tr{calls, next, refused, nth, at}: T.Tr{Nil{}, 0, False{}, nth, at}

def Tr.refuse(t: T.Tr) -> T.Tr:
  match t:
    case T.Tr{calls, next, +refused, +nth, +at}:
      T.Tr{Nil{}, 0, Bool.or(refused, U32.is_eq(U32.add(nth, 1), at)),
           Bool.pick(U32, refused, nth, U32.add(nth, 1)), at}



type Sig is Data:
  Sig{at: U32, next: U32}

def Sig.at(x: Sig) -> U32:
  match x:
    case Sig{at, next}: at

def Sig.nxt(x: Sig) -> U32:
  match x:
    case Sig{at, next}: next

def sig.slot(+off: U32, +k: U32) -> Sig:
  Sig{H.round_up_u32(off, k), U32.add(H.round_up_u32(off, k), k)}

def sig.go(ks: List<&2, U32>, +off: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match ks:
    case Nil{}: acc
    case +k <> t: sig.go(t, Sig.nxt(sig.slot(off, k)), List.append(&2, U32, (acc), [Sig.at((sig.slot(off, k)))]))

# `(2)` again, as PAIRS, because `pack_args` needs the width beside each slot.



def pk_end.go(ks: List<&2, U32>, +off: U32) -> U32:
  match ks:
    case Nil{}: off
    case +k <> t: pk_end.go(t, Sig.nxt(sig.slot(off, k)))

def pack_end(ks: List<&2, U32>) -> U32: pk_end.go(ks, 0)

def pack.tail(end: U32, size: U32) -> List<&2, E>:
  List.append(&2, E, Nil{}, [E{1, U32.sub(size, end)}])

type Gr is Data:
  Gr{g: U32, l: U32}




def pkt.sh_seeds() -> List<&2, E>:
  List.append(&2, E, List.append(&2, E, List.append(&2, E, List.append(&2, E, List.append(&2, E, Nil{},
    [E{1, 12}]), [E{0, 4}]), [E{0, 4}]), [E{0, 4}]), [E{1, 8}])


def Pd.desc_off(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: desc_off

def Pd.entry_off(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: entry_off

def Pd.rsrc1(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: rsrc1

def Pd.rsrc2(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: rsrc2

def Pd.rsrc3(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: rsrc3

def Pd.wave32(x: Pd) -> Bool:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: wave32

def Pd.priv(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: priv

def Pd.grp(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: grp

def Pd.kaseg(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: kaseg

def Pd.edp(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: edp

def Pd.epsgpr(x: Pd) -> U32:
  match x:
    case Pd{desc_off, entry_off, rsrc1, rsrc2, rsrc3, wave32, priv, grp, kaseg, edp, epsgpr}: epsgpr

def pd.lds(gs: U32) -> U32:
  U32.and(H.floordiv_u32(U32.add(gs, U32.sub(512, 1)), 512), 511)

def pd.lds_cap(lds_kb: U32) -> U32:
  U32.div(U32.mul(lds_kb, 1024), 512)

# :556, `rsrc1 | ((1<<20) if dev.target[0]==11 else 0)`.
def pd.rsrc1_of(+r1: U32, t0: U32) -> U32:
  Bool.pick(U32, U32.is_eq(t0, 11), U32.or(r1, U32.shln(1, U32.to_nat(20))), r1)

# :557, `rsrc2 | (lds<<15)`.
def pd.rsrc2_of(r2: U32, gs: U32) -> U32:
  U32.or(r2, U32.shln(pd.lds(gs), U32.to_nat(15)))

# :557, `wave32=bool(kernel_code_properties & 1024)`.
def pd.wave32_of(kp: U32) -> Bool:
  U32.is_ne(U32.and(kp, U32.shln(1, U32.to_nat(10))), 0)

def pd.edp_of(kp: U32) -> U32: U32.and(kp, U32.shln(1, U32.to_nat(1)))
def pd.epsgpr_of(kp: U32) -> U32: U32.and(kp, U32.shln(1, U32.to_nat(0)))

type CKey is Data:
  CKey{lib: U32, ndev: U32}

def CKey.lib(k: CKey) -> U32:
  match k:
    case CKey{lib, ndev}: lib

def CKey.ndev(k: CKey) -> U32:
  match k:
    case CKey{lib, ndev}: ndev

def CKey.same(a: CKey, +b: CKey) -> Bool:
  match a:
    case CKey{+lib, +ndev}: Bool.and(U32.is_eq(lib, CKey.lib(b)), U32.is_eq(ndev, CKey.ndev(b)))

# (device.py:435), through a `BufferSpec`:
def flags_of(x: D.Bspec) -> D.Flags: D.Bspec.go(x)




def hx.digit(+v: U32) -> String:
  Bool.pick(String, U32.is_lt(v, 10), String.from_list([Char.from_u32(U32.add(48, v))]),
    String.from_list([Char.from_u32(U32.add(87, v))]))

def hx.sh(+v: U32) -> String:
  String.concat([Bool.pick(String, U32.is_lt(v, 16), "", hx.digit(U32.div(v, 16))), hx.digit(U32.mod(v, 16))])

type Ver is Data:
  Ver{ma: U32, mi: U32, st: U32}

def Ver.of(a: U32, b: U32, c: U32) -> Ver: Ver{a, b, c}







# :974, `private_segment_size = max(private_segment_size, 128)`.

# :979, `size_per_xcc = size_per_thread * 64 * max_slots * cu_cnt`.


# :983, `wave_scratch = ceildiv(64 * size_per_thread, mem_alignment)`.






# THE QUEUE TAG GRAMMAR, :943-946 and hcq2.py:66.

def to_lower(+c: U32) -> U32: Bool.pick(U32, U32.is_ge(c, 65), U32.add(c, 32), c)

# the four field names, in :944's order, and their order is not alphabetical.
def qf_name(i: U32) -> String:
  match i:
    case 0: "ring"
    case 1: "write_ptr"
    case 2: "doorbell"
    case 3: "put_value"
    case _: ""

def fold_q(+q: String) -> String:
  Bool.pick(String, String.eq(q, "COMPUTE:0"), "compute_0",
    Bool.pick(String, String.eq(q, "SDMA:0"), "sdma_0",
      Bool.pick(String, String.eq(q, "SDMA:3"), "sdma_3",
        Bool.pick(String, String.eq(q, "SDMA:7"), "sdma_7",
          Bool.pick(String, String.eq(q, "COMPUTE:1"), "compute_1", "")))))

def to_name(f: U32, q: String) -> String:
  String.concat([qf_name(f), "_", fold_q(q)])



type Mk is Data:
  Mk{cm: U32, sm: U32}





def CALL_SELECT() -> U32: 0
def CALL_OPEN() -> U32: 1
def CALL_IMPORT() -> U32: 5
def CALL_ALLOC() -> U32: 7

# the first five, before the arch is even known.
def dev.head(t: T.Tr, iface: U32) -> T.Tr:
  T.Tr.emit(CALL_SELECT(), iface, T.Tr.emit(CALL_OPEN(), 0,
    T.Tr.emit(2, 0, T.Tr.emit(3, 0,
    T.Tr.emit(4, 0, t)))))

def dev.imports.go(n: Nat, +id: U32, acc: T.Tr) -> T.Tr:
  match n:
    case 0n: acc
    case 1n+m: dev.imports.go(m, id, T.Tr.emit(CALL_IMPORT(), id, acc))

def dev.imports(t: T.Tr) -> T.Tr: dev.imports.go(U32.to_nat(6), 0, t)

def dev.tail(t: T.Tr, ring: U32, gart: U32) -> T.Tr:
  T.Tr.emit(8, 0, T.Tr.emit(CALL_ALLOC(), gart,
    T.Tr.emit(CALL_ALLOC(), ring, T.Tr.emit(6, 0, t))))

