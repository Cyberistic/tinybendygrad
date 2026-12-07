# tinybendygrad/renderer/amd/sqtt.bend -- the SQTT PACKET LAYOUT: three opcode
# dispatch tables, ~40 packet classes whose fields are declared with dsl.py's
# `bits[hi:lo]` syntax, three 256-byte nibble state tables, the decode info
# those tables imply, and five derived properties.  The remaining 200 lines of
# `sqtt.py` are the nibble reader, the PC mapper and the printer, and those are
# named at the bottom rather than half-ported.
#
# THIS FILE BUILDS ON `dsl.bend`, exactly as `sqtt.py:12` does:

# WHAT IS PORTED, AND WHAT EACH THING IS FOR:

# THE DEFERRED BOUNDARY, MEASURED. `sqtt.py` imports nothing from

import Base
import ../../helpers.bend as H
import ./dsl.bend as D

# NOT PORTED, WITH PYTHON LINES. Named, not half-written.
#
#   sqtt.py:566-638  `decode(data)` -- the NIBBLE READER, 73 lines. It keeps a

def row(nm: String, b: Bool) -> IO(Unit): IO.print(String.concat([nm, "=", Bool.show(b)]))
def u32_text(v: U32) -> String: U32.show(v)

def u32_at.go(m: Maybe<&2, U32>, dflt: U32) -> U32:
  match m:
    case Some{x}: x
    case None{}: dflt

# a whole table as one row, comma separated. A 256-byte state table is 256
def DSLT() -> U32: 4294967295

def u32_list_text.go(xs: List<&2, U32>, +acc: String) -> String:
  match xs:
    case Nil{}: acc
    case x <> t: u32_list_text.go(t, String.concat([acc, u32_text(x), ","]))

# `dict.get`-ish lookups over an `Nm` list. `nm_name.go` is dsl.bend's OFFSET-keyed
type Pn is Data:
  Pn{name: String, off: U32}

def Pn.of(nm: String, off: U32) -> Pn: Pn{nm, off}

def pn_name.go(n: Nat, +off: U32, xs: List<&2, Pn>, +found: Bool, got: String) -> String:
  match n:
    case 0n: got
    case 1n+m:
      match xs:
        case Nil{}: got
        case Pn{nm, +o} <> t:
          +h = U32.is_eq(off, o)
          pn_name.go(m, off, t, Bool.or(found, h), Bool.pick(String, Bool.and(Bool.not(found), h), nm, got))

def pn_off.go(n: Nat, +want: String, xs: List<&2, Pn>, +found: Bool, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match xs:
        case Nil{}: got
        case Pn{nm, +o} <> t:
          +h = String.eq(nm, want)
          pn_off.go(m, want, t, Bool.or(found, h), Bool.pick(U32, Bool.and(Bool.not(found), h), o, got))

def n_of(xs: List<&2, Pn>) -> Nat: List.length(&2, Pn, xs)

# the class COUNT, from the generated `cls_*` defs rather than a hard-coded
# number, so adding a class is a generator run and not a lie.
def cls_count.go(xs: List<&2, String>, +n: U32) -> U32:
  match xs:
    case Nil{}: n
    case _ <> t: cls_count.go(t, U32.add(n, 1))

# the per-opcode sets, derived. `decode_info[opcode]` is the five-tuple
def CLS_NAMES() -> List<&2, String>: ["VALUINST","VMEMEXEC","ALUEXEC","IMMEDIATE","IMMEDIATE_MASK","WAVERDY","TS_DELTA_S8_W3","WAVEEND","WAVESTART","TS_DELTA_S5_W2","WAVEALLOC","TS_DELTA_S5_W3","PERF","UTILCTR","TS_DELTA_SHORT","NOP","TS_WAVE_STATE","EVENT","EVENT_BIG","REG","SNAPSHOT","TS_DELTA_OR_MARK","LAYOUT_HEADER","INST","WAVEEND_RDNA4","WAVESTART_RDNA4","TS_DELTA_S5_W2_RDNA4","WAVEALLOC_RDNA4","TS_DELTA_S5_W3_RDNA4","PERF_RDNA4","TS_DELTA_OR_MARK_RDNA4","INST_RDNA4","CDNA_MISC","CDNA_TIMESTAMP","CDNA_REG","CDNA_WAVESTART","CDNA_WAVEALLOC","CDNA_REG_CS","CDNA_WAVEEND","CDNA_EVENT","CDNA_EVENT_CS","CDNA_EVENT_GFX1","CDNA_INST","CDNA_INST_PC","CDNA_USERDATA","CDNA_ISSUE","CDNA_PERF","CDNA_REG_CS_PRIV"]

def di_text.go(xs: List<&2, U32>, +acc: String) -> String:
  match xs:
    case Nil{}: acc
    case x <> t: di_text.go(t, String.concat([acc, u32_text(x), ","]))

# the per-arch delta MULTIPLIER set and SPECIAL set, as one string each. CDNA

def set_mul.go(+xs: List<&2, U32>, +acc: String) -> String:
  match xs:
    case Nil{}: acc
    case a0 <> r0:
      match r0:
        case Nil{}: acc
        case a1 <> r1:
          match r1:
            case Nil{}: acc
            case a2 <> r2:
              match r2:
                case Nil{}: acc
                case a3 <> r3:
                  match r3:
                    case Nil{}: acc
                    case _a4 <> r4: set_mul.go(r4, String.concat([acc, u32_text(a3), ","]))

def set_sp.go(+xs: List<&2, U32>, +acc: String) -> String:
  match xs:
    case Nil{}: acc
    case a0 <> r0:
      match r0:
        case Nil{}: acc
        case a1 <> r1:
          match r1:
            case Nil{}: acc
            case a2 <> r2:
              match r2:
                case Nil{}: acc
                case a3 <> r3:
                  match r3:
                    case Nil{}: acc
                    case a4 <> r4: set_sp.go(r4, String.concat([acc, u32_text(a4), ","]))

def t_stub() -> IO(Unit):
  do IO<Unit>:
    IO.print("stub")

# ==== THE OPCODE TABLES (transcribed from the three `PACKET_TYPES_*` dicts, :530-564) ====
def tbl_RDNA3() -> List<&2, Pn>: [Pn{"VALUINST", 1},Pn{"VMEMEXEC", 2},Pn{"ALUEXEC", 3},Pn{"IMMEDIATE", 4},Pn{"IMMEDIATE_MASK", 5},Pn{"WAVERDY", 6},Pn{"TS_DELTA_S8_W3", 7},Pn{"WAVEEND", 8},Pn{"WAVESTART", 9},Pn{"TS_DELTA_S5_W2", 10},Pn{"WAVEALLOC", 11},Pn{"TS_DELTA_S5_W3", 12},Pn{"PERF", 13},Pn{"UTILCTR", 14},Pn{"TS_DELTA_SHORT", 15},Pn{"NOP", 16},Pn{"TS_WAVE_STATE", 17},Pn{"EVENT", 18},Pn{"EVENT_BIG", 19},Pn{"REG", 20},Pn{"SNAPSHOT", 21},Pn{"TS_DELTA_OR_MARK", 22},Pn{"LAYOUT_HEADER", 23},Pn{"INST", 24}]
def tbl_RDNA3_n() -> Nat: 24n
def tbl_RDNA4() -> List<&2, Pn>: [Pn{"VALUINST", 1},Pn{"VMEMEXEC", 2},Pn{"ALUEXEC", 3},Pn{"IMMEDIATE", 4},Pn{"IMMEDIATE_MASK", 5},Pn{"WAVERDY", 6},Pn{"TS_DELTA_S8_W3", 7},Pn{"WAVEEND_RDNA4", 8},Pn{"WAVESTART_RDNA4", 9},Pn{"TS_DELTA_S5_W2_RDNA4", 10},Pn{"WAVEALLOC_RDNA4", 11},Pn{"TS_DELTA_S5_W3_RDNA4", 12},Pn{"PERF_RDNA4", 13},Pn{"UTILCTR", 14},Pn{"TS_DELTA_SHORT", 15},Pn{"NOP", 16},Pn{"TS_WAVE_STATE", 17},Pn{"EVENT", 18},Pn{"EVENT_BIG", 19},Pn{"REG", 20},Pn{"SNAPSHOT", 21},Pn{"TS_DELTA_OR_MARK_RDNA4", 22},Pn{"LAYOUT_HEADER", 23},Pn{"INST_RDNA4", 24}]
def tbl_RDNA4_n() -> Nat: 24n
def tbl_CDNA() -> List<&2, Pn>: [Pn{"CDNA_MISC", 0},Pn{"CDNA_TIMESTAMP", 1},Pn{"CDNA_REG", 2},Pn{"CDNA_WAVESTART", 3},Pn{"CDNA_WAVEALLOC", 4},Pn{"CDNA_REG_CS", 5},Pn{"CDNA_WAVEEND", 6},Pn{"CDNA_EVENT", 7},Pn{"CDNA_EVENT_CS", 8},Pn{"CDNA_EVENT_GFX1", 9},Pn{"CDNA_INST", 10},Pn{"CDNA_INST_PC", 11},Pn{"CDNA_USERDATA", 12},Pn{"CDNA_ISSUE", 13},Pn{"CDNA_PERF", 14},Pn{"CDNA_REG_CS_PRIV", 15},Pn{"LAYOUT_HEADER", 16}]
def tbl_CDNA_n() -> Nat: 17n

# THE PACKET CLASSES, AS DATA. `sqtt.py:210-560` declares each of the 48 as a body of
# `bits[hi:lo]` assignments; `__init_subclass__` (`sqtt.py:195-198`) derives `_fields` and
# `_size_nibbles` from it, and `_build_decode_tables` (`sqtt.py:571-588`) derives
# `decode_info` and the 256-byte state table. One record per class plus the derivations is
# that shape; the 382 one-line defs this replaces were the same arithmetic, done by hand.
#
# `dk` is `delta`'s THREE-STATE: `True` when the class declares `delta = bits[hi:lo]` OR
# `delta = None`, `False` only when it declares no `delta` at all. Only the third case takes
# the arch default (`bits[4:4]` on CDNA, `:558`); NOP and LAYOUT_HEADER declare
# `delta = None` (`:350`, `:391`) and must not take it.
type PK is Data:
  PK{nm: String, flds: String, order: String, cls: U32, mask: U32, dflt: U32,
     himax: U32, hd: String, dl: U32, dm: U32, dov: U32, dk: Bool}

def PKTS() -> List<&2, PK>:
  [PK{"VALUINST", "encoding:2:0;delta:5:3;flag:6:6;wave:11:7", "encoding,delta,flag,wave", 3, 7, 3, 11, "yes", 3, 7, 0, True{}},
   PK{"VMEMEXEC", "encoding:3:0;delta:5:4;src:7:6", "encoding,delta,src", 2, 15, 15, 7, "yes", 4, 3, 0, True{}},
   PK{"ALUEXEC", "encoding:3:0;delta:5:4;src:7:6", "encoding,delta,src", 2, 15, 14, 7, "yes", 4, 3, 0, True{}},
   PK{"IMMEDIATE", "encoding:3:0;delta:6:4;wave:11:7", "encoding,delta,wave", 3, 15, 13, 11, "yes", 4, 7, 0, True{}},
   PK{"IMMEDIATE_MASK", "encoding:4:0;delta:7:5;mask:23:8", "encoding,delta,mask", 6, 31, 4, 23, "yes", 5, 7, 0, True{}},
   PK{"WAVERDY", "encoding:4:0;delta:7:5;mask:23:8", "encoding,delta,mask", 6, 31, 20, 23, "yes", 5, 7, 0, True{}},
   PK{"TS_DELTA_S8_W3", "encoding:6:0;delta:10:8;_padding:71:11", "encoding,delta,_padding", 18, 127, 33, 71, "yes", 8, 7, 0, True{}},
   PK{"WAVEEND", "encoding:4:0;delta:7:5;sa:8:8;simd:10:9;wgp:13:11;wave:19:15", "encoding,delta,sa,simd,wgp,wave", 5, 31, 21, 19, "yes", 5, 7, 0, True{}},
   PK{"WAVESTART", "encoding:4:0;delta:6:5;sa:7:7;simd:9:8;wgp:12:10;wave:17:13;id7:31:18", "encoding,delta,sa,simd,wgp,wave,id7", 8, 31, 12, 31, "yes", 5, 3, 0, True{}},
   PK{"TS_DELTA_S5_W2", "encoding:4:0;delta:6:5;_padding:47:7", "encoding,delta,_padding", 12, 31, 28, 47, "yes", 5, 3, 0, True{}},
   PK{"WAVEALLOC", "encoding:4:0;delta:7:5;_padding:19:8", "encoding,delta,_padding", 5, 31, 5, 19, "yes", 5, 7, 0, True{}},
   PK{"TS_DELTA_S5_W3", "encoding:4:0;delta:7:5;_padding:51:8", "encoding,delta,_padding", 13, 31, 6, 51, "yes", 5, 7, 0, True{}},
   PK{"PERF", "encoding:4:0;delta:7:5;arg:27:8", "encoding,delta,arg", 7, 31, 22, 27, "yes", 5, 7, 0, True{}},
   PK{"UTILCTR", "encoding:6:0;delta:8:7;ctr:47:9", "encoding,delta,ctr", 12, 127, 49, 47, "yes", 7, 3, 0, True{}},
   PK{"TS_DELTA_SHORT", "encoding:3:0;delta:7:4", "encoding,delta", 2, 15, 8, 7, "yes", 4, 15, 0, True{}},
   PK{"NOP", "encoding:3:0;_padding:3:0", "encoding,_padding", 1, 15, 0, 3, "no", 0, 0, 0, True{}},
   PK{"TS_WAVE_STATE", "encoding:6:0;delta:15:7;coarse:23:16", "encoding,delta,coarse", 6, 127, 81, 23, "yes", 7, 511, 0, True{}},
   PK{"EVENT", "encoding:7:0;delta:10:8;event:23:11", "encoding,delta,event", 6, 255, 97, 23, "yes", 8, 7, 0, True{}},
   PK{"EVENT_BIG", "encoding:7:0;delta:10:8;event:31:11", "encoding,delta,event", 8, 255, 225, 31, "yes", 8, 7, 0, True{}},
   PK{"REG", "encoding:3:0;delta:6:4;slot:9:7;hi_byte:15:8;subop:31:16;val32:63:32", "encoding,delta,slot,hi_byte,subop,val32", 16, 15, 9, 63, "yes", 4, 7, 0, True{}},
   PK{"SNAPSHOT", "encoding:6:0;delta:9:7;snap:63:10", "encoding,delta,snap", 16, 127, 113, 63, "yes", 7, 7, 0, True{}},
   PK{"TS_DELTA_OR_MARK", "encoding:6:0;delta:47:12;pl:8:8;rt:9:9", "encoding,delta,pl,rt", 12, 127, 1, 47, "yes", 12, 4294967295, 1, True{}},
   PK{"LAYOUT_HEADER", "encoding:6:0;layout:12:7;simd:14:13;group:17:15;sel_a:31:28;sel_b:36:33;flag4:59:59;_padding:63:60", "encoding,layout,simd,group,sel_a,sel_b,flag4,_padding", 16, 127, 17, 63, "no", 0, 0, 0, True{}},
   PK{"INST", "encoding:2:0;delta:6:4;flag1:3:3;flag2:7:7;wave:12:8;op:19:13", "encoding,delta,flag1,flag2,wave,op", 5, 7, 2, 19, "yes", 4, 7, 0, True{}},
   PK{"WAVEEND_RDNA4", "encoding:4:0;delta:7:5;sa:8:8;simd:10:9;wgp:14:11;wave:19:15", "encoding,delta,sa,simd,wgp,wave", 5, 31, 21, 19, "yes", 5, 7, 0, True{}},
   PK{"WAVESTART_RDNA4", "encoding:4:0;delta:6:5;sa:7:7;simd:9:8;wgp:13:10;wave:19:15;id7:31:20", "encoding,delta,sa,simd,wgp,wave,id7", 8, 31, 12, 31, "yes", 5, 3, 0, True{}},
   PK{"TS_DELTA_S5_W2_RDNA4", "encoding:4:0;delta:6:5;_padding:39:7", "encoding,delta,_padding", 10, 31, 28, 39, "yes", 5, 3, 0, True{}},
   PK{"WAVEALLOC_RDNA4", "encoding:4:0;delta:7:5;_padding:23:8", "encoding,delta,_padding", 6, 31, 5, 23, "yes", 5, 7, 0, True{}},
   PK{"TS_DELTA_S5_W3_RDNA4", "encoding:4:0;delta:9:7;_padding:55:10", "encoding,delta,_padding", 14, 31, 6, 55, "yes", 7, 7, 0, True{}},
   PK{"PERF_RDNA4", "encoding:4:0;delta:9:7;arg:31:10", "encoding,delta,arg", 8, 31, 22, 31, "yes", 7, 7, 0, True{}},
   PK{"TS_DELTA_OR_MARK_RDNA4", "delta:63:12;rt:7:7;pl:8:8;tl:9:9", "delta,rt,pl,tl", 16, 0, 0, 63, "yes", 12, 4294967295, 1, True{}},
   PK{"INST_RDNA4", "encoding:2:0;delta:5:3;w64h:6:6;wave:11:7;op:19:12", "encoding,delta,w64h,wave,op", 5, 7, 2, 19, "yes", 3, 7, 0, True{}},
   PK{"CDNA_MISC", "encoding:3:0;delta:11:4;sh:12:12;misc_type:15:13", "encoding,delta,sh,misc_type", 4, 15, 0, 15, "yes", 4, 255, 0, True{}},
   PK{"CDNA_TIMESTAMP", "encoding:3:0;_reserved:15:4;timestamp:63:16", "encoding,_reserved,timestamp", 16, 15, 1, 63, "no", 0, 0, 0, False{}},
   PK{"CDNA_REG", "encoding:3:0;pipe:6:5;_me_raw:8:7;_reserved:15:9;regaddr:31:16;regdata:63:32", "encoding,pipe,_me_raw,_reserved,regaddr,regdata", 16, 15, 2, 63, "no", 0, 0, 0, False{}},
   PK{"CDNA_WAVESTART", "encoding:3:0;sh:5:5;cu:9:6;wave:13:10;simd:15:14;pipe:17:16;me:19:18;_reserved:21:20;count:28:22;_padding:31:29", "encoding,sh,cu,wave,simd,pipe,me,_reserved,count,_padding", 8, 15, 3, 31, "no", 0, 0, 0, False{}},
   PK{"CDNA_WAVEALLOC", "encoding:3:0;sh:5:5;cu:9:6;wave:13:10;simd:15:14", "encoding,sh,cu,wave,simd", 4, 15, 4, 15, "no", 0, 0, 0, False{}},
   PK{"CDNA_REG_CS", "encoding:3:0;pipe:6:5;_me_raw:8:7;regaddr:15:9;regdata:47:16", "encoding,pipe,_me_raw,regaddr,regdata", 12, 15, 5, 47, "no", 0, 0, 0, False{}},
   PK{"CDNA_WAVEEND", "encoding:3:0;sh:5:5;cu:9:6;wave:13:10;simd:15:14", "encoding,sh,cu,wave,simd", 4, 15, 6, 15, "no", 0, 0, 0, False{}},
   PK{"CDNA_EVENT", "encoding:3:0;_reserved:15:4", "encoding,_reserved", 4, 15, 7, 15, "no", 0, 0, 0, False{}},
   PK{"CDNA_EVENT_CS", "encoding:3:0;_reserved:15:4", "encoding,_reserved", 4, 15, 8, 15, "no", 0, 0, 0, False{}},
   PK{"CDNA_EVENT_GFX1", "encoding:3:0;_reserved:15:4", "encoding,_reserved", 4, 15, 9, 15, "no", 0, 0, 0, False{}},
   PK{"CDNA_INST", "encoding:3:0;wave:8:5;simd:10:9;op:15:11", "encoding,wave,simd,op", 4, 15, 10, 15, "no", 0, 0, 0, False{}},
   PK{"CDNA_INST_PC", "encoding:3:0;wave:8:5;simd:10:9;_reserved:14:11;err:15:15;pc:63:16", "encoding,wave,simd,_reserved,err,pc", 16, 15, 11, 63, "no", 0, 0, 0, False{}},
   PK{"CDNA_USERDATA", "encoding:3:0;sh:5:5;cu:9:6;wave:13:10;simd:15:14;data:47:16", "encoding,sh,cu,wave,simd,data", 12, 15, 12, 47, "no", 0, 0, 0, False{}},
   PK{"CDNA_ISSUE", "encoding:3:0;simd:6:5;inst:27:8;_padding:31:28", "encoding,simd,inst,_padding", 8, 15, 13, 31, "no", 0, 0, 0, False{}},
   PK{"CDNA_PERF", "encoding:3:0;sh:5:5;cu:9:6;cntr_bank:11:10;cntr0:24:12;cntr1:37:25;cntr2:50:38;cntr3:63:51", "encoding,sh,cu,cntr_bank,cntr0,cntr1,cntr2,cntr3", 16, 15, 14, 63, "no", 0, 0, 0, False{}},
   PK{"CDNA_REG_CS_PRIV", "encoding:3:0;pipe:6:5;_me_raw:8:7;regaddr:15:9;regdata:47:16", "encoding,pipe,_me_raw,regaddr,regdata", 12, 15, 15, 47, "no", 0, 0, 0, False{}},]


def pkts_n() -> Nat: List.length(&2, PK, PKTS())

# `dict.get`-ish, and it is an INDEX lookup rather than a record rebuild: a `PK` holds three
# Strings, so a record cannot be handed to `String.eq` and then reconstructed.  Find the
# position by name, then take it.
def pkt_of(m: Maybe<&2, PK>) -> PK:
  match m:
    case Some{x}: x
    case None{}: PK{"", "", "", 0, 0, 0, 0, "no", 0, 0, 0, False{}}

def pidx.go(n: Nat, +want: String, xs: List<&2, PK>, +k: Nat, +found: Bool, got: Nat) -> Nat:
  match n:
    case 0n: got
    case 1n+m:
      match xs:
        case Nil{}: got
        case PK{nm, +flds, +order, +cls, +mask, +dflt, +himax, +hd, +dl, +dm, +dov, +dk} <> t:
          +h = String.eq(nm, want)
          pidx.go(m, want, t, 1n+k, Bool.or(found, h),
                  Bool.pick(Nat, Bool.and(Bool.not(found), h), k, got))

def pidx(want: String) -> Nat: pidx.go(pkts_n(), want, PKTS(), 0n, False{}, pkts_n())

def pkt(want: String) -> PK: pkt_of(List.get(&2, PK, PKTS(), pidx(want)))

# One accessor per record field.  Both halves of the closures report's constraint show up
# here: a `Data` field is read by a `match`, never by `x.f`, and a `match` cannot scrutinise a
# COMPUTED value, so the accessor takes the RECORD and the caller asks `pkt` for it.
# `+r` is the tree's own accessor idiom (`dsl.bend:339 def Res.v.go(+r: Res, ...)`): a
# projection borrows, so the caller can still hand the record to something else.
def p_fields(+r: PK) -> String:
  match r:
    case PK{n, f, o, c, m, d, h, s, dl, dm, dv, k}: f
def p_order(+r: PK) -> String:
  match r:
    case PK{n, f, o, c, m, d, h, s, dl, dm, dv, k}: o
def p_mask(+r: PK) -> U32:
  match r:
    case PK{n, f, o, c, m, d, h, s, dl, dm, dv, k}: m
def p_dflt(+r: PK) -> U32:
  match r:
    case PK{n, f, o, c, m, d, h, s, dl, dm, dv, k}: d
def p_himax(+r: PK) -> U32:
  match r:
    case PK{n, f, o, c, m, d, h, s, dl, dm, dv, k}: h
def p_hd(+r: PK) -> String:
  match r:
    case PK{n, f, o, c, m, d, h, s, dl, dm, dv, k}: s
def p_dl(+r: PK) -> U32:
  match r:
    case PK{n, f, o, c, m, d, h, s, dl, dm, dv, k}: dl
def p_dm(+r: PK) -> U32:
  match r:
    case PK{n, f, o, c, m, d, h, s, dl, dm, dv, k}: dm
def p_dov(+r: PK) -> U32:
  match r:
    case PK{n, f, o, c, m, d, h, s, dl, dm, dv, k}: dv


def str_list_text.go(xs: List<&2, String>, +acc: String) -> String:
  match xs:
    case Nil{}: acc
    case x <> t: str_list_text.go(t, String.concat([acc, x, ","]))

# `cls._size_nibbles = ((max(f.hi) for f in cls._fields.values()) + 4) // 4`

def NIB_DEN() -> U32: 4

# `sorted(packet_types.items(), key=lambda x: (-bin(mask).count("1"), x[0] == 16))`

def NIB_DIV(v: U32) -> U32: U32.div(v, NIB_DEN())

def NIB_NUM() -> U32: 4

def NIB_ROUND(hi_max: U32) -> U32: NIB_DIV(U32.add(hi_max, NIB_NUM()))

def spec_order_RDNA3() -> String: "8,8,7,7,7,7,7,7,5,5,5,5,5,5,5,5,4,4,4,4,4,4,3,3"
def op_order_RDNA3() -> String: "18,19,7,14,17,21,22,23,5,6,8,9,10,11,12,13,2,3,4,15,20,16,1,24"
def nop_last_RDNA3() -> U32: 0
def spec_order_RDNA4() -> String: "8,8,7,7,7,7,7,7,5,5,5,5,5,5,5,5,4,4,4,4,4,4,3,3"
def op_order_RDNA4() -> String: "18,19,7,14,17,21,22,23,5,6,8,9,10,11,12,13,2,3,4,15,20,16,1,24"
def nop_last_RDNA4() -> U32: 0
def spec_order_CDNA() -> String: "7,4,4,4,4,4,4,4,4,4,4,4,4,4,4,4,4"
def op_order_CDNA() -> String: "16,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15"
def nop_last_CDNA() -> U32: 0

def state_RDNA3() -> List<&2, U32>: [16,22,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,23,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,7,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,14,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,16,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,17,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,18,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,21,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,22,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,23,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,7,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,14,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,16,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,17,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,19,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,21,24,1,6,8,13,16,15,20,24,1,10,4,3,2]
def state_RDNA3_n() -> Nat: 256n
def state_RDNA4() -> List<&2, U32>: [16,22,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,23,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,7,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,14,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,16,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,17,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,18,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,21,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,22,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,23,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,7,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,14,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,16,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,17,24,1,6,8,13,16,15,20,24,1,10,4,3,2,16,19,24,1,5,11,12,16,15,20,24,1,9,4,3,2,16,21,24,1,6,8,13,16,15,20,24,1,10,4,3,2]
def state_RDNA4_n() -> Nat: 256n
def state_CDNA() -> List<&2, U32>: [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,16,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,16,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15]
def state_CDNA_n() -> Nat: 256n

# `special`: 0 none, 1 TS_DELTA_OR_MARK, 2 TS_DELTA_SHORT (+4), 4 CDNA_TIMESTAMP.
# The DELTA defaults differ per arch -- CDNA uses bits[4:4] with a multiplier
# of 4, RDNA uses None with a multiplier of 1 (:558) -- and that is the whole
# reason a CDNA timestamp and an RDNA delta are not the same number.
# `decode_info[opcode] = (cls, _size_nibbles, lo, mask, mul, special)` (:558-560) and the
# two SETS a reader indexes by opcode: the delta MULTIPLIER (always 4 for CDNA, 1 for
# RDNA, :558) and the SPECIAL tag. Only THREE opcodes are non-zero, and they are DIFFERENT
# opcodes per arch: RDNA puts 2 on 15 and 1 on 22, CDNA puts 4 on 1.
def tbl_by(arch: String) -> List<&2, Pn>:
  match arch:
    case "RDNA3": tbl_RDNA3()
    case "RDNA4": tbl_RDNA4()
    case _: tbl_CDNA()

def name_at(+arch: String, off: U32) -> String:
  pn_name.go(n_of(tbl_by(arch)), off, tbl_by(arch), False{}, "")

def mul_of(+arch: String) -> U32: Bool.pick(U32, String.eq(arch, "CDNA"), 4, 1)

def sp_of(nm: String) -> U32:
  match nm:
    case "TS_DELTA_OR_MARK": 1
    case "TS_DELTA_OR_MARK_RDNA4": 1
    case "TS_DELTA_SHORT": 2
    case "CDNA_TIMESTAMP": 4
    case _: 0

# the delta lo/mask, or the arch default when the class declares no `delta` at all
def di_of(+r: PK, +arch: String) -> List<&2, U32>:
  match r:
    case PK{n, f, o, c, m, d, h, s, dl, dm, dv, k}:
      [c, Bool.pick(U32, k, dl, Bool.pick(U32, String.eq(arch, "CDNA"), 4, 0)),
       Bool.pick(U32, k, dm, Bool.pick(U32, String.eq(arch, "CDNA"), 1, 0)),
       mul_of(arch), sp_of(n)]

def di(+arch: String, i: U32) -> List<&2, U32>: di_of(pkt(name_at(arch, i)), arch)

def di_n(+arch: String) -> Nat: n_of(tbl_by(arch))

def di_flat.go(n: Nat, +arch: String, xs: List<&2, Pn>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match xs:
        case Nil{}: acc
        case Pn{nm, +o} <> t:
          di_flat.go(m, arch, t, List.append(&2, U32, acc, di_of(pkt(nm), arch)))

def di_flat(+arch: String) -> List<&2, U32>: di_flat.go(di_n(arch), arch, tbl_by(arch), Nil{})


# `decode_info[opcode] = (cls, _size_nibbles, lo, mask, mul, special)` (:558-560)
# and the two SETS a reader indexes by opcode: the delta MULTIPLIER (always 4
# for CDNA, 1 for RDNA, :558) and the SPECIAL tag. Only THREE opcodes are
# non-zero and they are DIFFERENT opcodes per arch: RDNA puts 2 on 15 and 1

# `cu` has THREE FORMULAS in one file and the difference is one bit of shift:
# WAVEEND and WAVESTART use `wgp | (sa << 3)` while their _RDNA4 twins use
# `wgp | (sa << 4)` (:266, :302, :311, :321). A lookup keyed by the SHORT name
# answers the RDNA3 answer for an RDNA4 packet and a CU id is silently wrong.
def cu_WAVEEND(wgp: U32, sa: U32) -> U32: U32.or(wgp, U32.shln(sa, 3n))
def cu_WAVEEND_RDNA4(wgp: U32, sa: U32) -> U32: U32.or(wgp, U32.shln(sa, 4n))
def cu_WAVESTART(wgp: U32, sa: U32) -> U32: U32.or(wgp, U32.shln(sa, 3n))
def cu_WAVESTART_RDNA4(wgp: U32, sa: U32) -> U32: U32.or(wgp, U32.shln(sa, 4n))
# The five defs below are upstream's five `class X(Enum)` NAMES, spelled bare.
# They were `enum_X` until the naming gate (`naming-gate.py`) required the
# upstream spelling: the bare names are FREE here -- `enum_` was never forced,
# unlike the per-class accessors this file used to carry (`cls_VALUINST` and
# 381 more), which the gate driver named and so could not be renamed for free.
# The `_n` companions are the member COUNT, which upstream has no name for, so
# they are port-local and follow the defs. The ROW LABELS keep the `enum_`
# spelling on purpose: they are the join keys into `.agents/slop/sqtt_oracle.txt`
# (generated from CPython), and renaming a label desynchronises a gate this
# unit does not own. A rename must move zero rows, so the labels are frozen.
# `add_other_simd` (:34-39) builds names by FORMULA --
# `f"OTHER_{category}_{value - start + base_cycle}"` -- and the three ranges
# have DIFFERENT base_cycles (LDS 1, FLAT 2, VMEM 1), so the generated names
def MemSrc() -> List<&2, Pn>: [Pn{"LDS", 0},Pn{"LDS_ALT", 1},Pn{"VMEM", 2},Pn{"VMEM_ALT", 3}]
def MemSrc_n() -> Nat: 4n
def AluSrc() -> List<&2, Pn>: [Pn{"NONE", 0},Pn{"SALU", 1},Pn{"VALU", 2},Pn{"VALU_SALU", 3}]
def AluSrc_n() -> Nat: 4n
def InstOp() -> List<&2, Pn>: [Pn{"SALU", 0},Pn{"SMEM_RD", 1},Pn{"JUMP", 3},Pn{"JUMP_NO", 4},Pn{"CALL", 5},Pn{"MESSAGE", 9},Pn{"VALUT_4", 11},Pn{"VALUB_2", 13},Pn{"VALUB_4", 14},Pn{"VALUB_16", 15},Pn{"VINTERP", 18},Pn{"BARRIER", 19},Pn{"FLAT_RD_2", 28},Pn{"FLAT_WR_3", 29},Pn{"FLAT_WR_4", 30},Pn{"FLAT_WR_5", 31},Pn{"FLAT_WR_6", 32},Pn{"SGMEM_RD_1", 33},Pn{"SGMEM_RD_2", 34},Pn{"SGMEM_WR_2", 36},Pn{"SGMEM_WR_3", 37},Pn{"SGMEM_WR_4", 38},Pn{"SGMEM_WR_5", 39},Pn{"SGMEM_WR_6", 40},Pn{"LDS_RD", 41},Pn{"LDS_WR_1", 42},Pn{"LDS_WR_2", 43},Pn{"LDS_WR_3", 44},Pn{"LDS_WR_4", 45},Pn{"LDS_WR_5", 46},Pn{"OTHER_LDS_1", 80},Pn{"OTHER_LDS_2", 81},Pn{"OTHER_LDS_3", 82},Pn{"OTHER_LDS_4", 83},Pn{"OTHER_LDS_5", 84},Pn{"OTHER_FLAT_2", 85},Pn{"OTHER_FLAT_3", 86},Pn{"OTHER_FLAT_4", 87},Pn{"OTHER_FLAT_5", 88},Pn{"OTHER_FLAT_6", 89},Pn{"OTHER_VMEM_1", 90},Pn{"OTHER_VMEM_2", 91},Pn{"OTHER_VMEM_3", 92},Pn{"OTHER_VMEM_4", 93},Pn{"OTHER_VMEM_5", 94},Pn{"OTHER_VMEM_6", 95},Pn{"OTHER_VMEM_7", 96},Pn{"OTHER_VMEM_8", 97},Pn{"OTHER_VMEM_9", 98},Pn{"OTHER_VMEM_10", 99},Pn{"OTHER_VMEM_11", 100},Pn{"OTHER_VMEM_12", 101},Pn{"OTHER_VMEM_13", 102},Pn{"SALU_WR_EXEC", 114},Pn{"VALU1_WR_EXEC", 115}]
def InstOp_n() -> Nat: 55n
def InstOpRDNA4() -> List<&2, Pn>: [Pn{"SALU", 0},Pn{"SMEM", 1},Pn{"SMEM_WR", 2},Pn{"JUMP", 3},Pn{"JUMP_NO", 4},Pn{"CALL", 5},Pn{"SALU_NO_EXEC", 7},Pn{"MESSAGE", 9},Pn{"VALU_1", 10},Pn{"VALUT_4", 11},Pn{"VALUB_1", 12},Pn{"VALUB_2", 13},Pn{"VALUB_4", 14},Pn{"VALUB_16", 15},Pn{"VINTERP", 18},Pn{"BARRIER_WAIT", 19},Pn{"FLAT_RD_2", 28},Pn{"FLAT_WR_3", 29},Pn{"FLAT_WR_4", 30},Pn{"FLAT_WR_5", 31},Pn{"FLAT_WR_6", 32},Pn{"VMEM_RD_1", 33},Pn{"VMEM_RD_2", 34},Pn{"VMEM_WR_1", 35},Pn{"VMEM_WR_2", 36},Pn{"VMEM_WR_3", 37},Pn{"VMEM_WR_4", 38},Pn{"VMEM_WR_5", 39},Pn{"VMEM_WR_6", 40},Pn{"LDS_RD", 41},Pn{"LDS_WR_1", 42},Pn{"LDS_WR_2", 43},Pn{"LDS_WR_3", 44},Pn{"LDS_WR_4", 45},Pn{"LDS_WR_5", 46},Pn{"BUF_RD_1", 47},Pn{"BUF_RD_2", 48},Pn{"BUF_WR_1", 49},Pn{"BUF_WR_2", 50},Pn{"BUF_WR_3", 51},Pn{"BUF_WR_4", 52},Pn{"BUF_WR_5", 53},Pn{"BUF_WR_6", 54},Pn{"OTHER_LDS_1", 80},Pn{"OTHER_LDS_2", 81},Pn{"OTHER_LDS_3", 82},Pn{"OTHER_LDS_4", 83},Pn{"OTHER_LDS_5", 84},Pn{"OTHER_FLAT_2", 85},Pn{"OTHER_FLAT_3", 86},Pn{"OTHER_FLAT_4", 87},Pn{"OTHER_FLAT_5", 88},Pn{"OTHER_FLAT_6", 89},Pn{"LDS_DIR_LOAD", 110},Pn{"LDS_PARAM_LOAD", 111},Pn{"SALU_WR_EXEC", 114},Pn{"VALU1_WR_EXEC", 115},Pn{"VALU_WR_EXEC_2", 116},Pn{"OTHER_LDS_6", 119},Pn{"OTHER_LDS_10", 120},Pn{"BARRIER_SIGNAL", 122},Pn{"DYN_VGPR", 135},Pn{"BARRIER_JOIN", 138},Pn{"WMMA_8", 140},Pn{"WMMA_16", 141},Pn{"WMMA_32", 142},Pn{"WMMA_64", 143},Pn{"VALU_DPFP", 146},Pn{"SALU_FLOAT_3", 152},Pn{"VALU_SCL_TRANS", 153},Pn{"SALU_2", 155},Pn{"SALU_5", 156},Pn{"OTHER_VMEM_1", 188},Pn{"OTHER_VMEM_2", 189},Pn{"OTHER_VMEM_3", 190},Pn{"OTHER_VMEM_4", 191},Pn{"OTHER_VMEM_5", 192},Pn{"OTHER_VMEM_6", 193},Pn{"OTHER_VMEM_7", 194},Pn{"OTHER_VMEM_8", 195},Pn{"OTHER_VMEM_9", 196},Pn{"OTHER_VMEM_10", 197},Pn{"OTHER_VMEM_11", 198},Pn{"OTHER_VMEM_12", 199},Pn{"OTHER_VMEM_13", 200},Pn{"OTHER_VMEM_14", 201},Pn{"OTHER_VMEM_15", 202},Pn{"OTHER_VMEM_16", 203},Pn{"OTHER_VMEM_17", 204},Pn{"OTHER_VMEM_18", 205},Pn{"OTHER_VMEM_19", 206},Pn{"OTHER_VMEM_20", 207},Pn{"OTHER_VMEM_21", 208},Pn{"OTHER_VMEM_22", 209},Pn{"OTHER_VMEM_23", 210},Pn{"OTHER_VMEM_24", 211},Pn{"OTHER_VMEM_25", 212},Pn{"OTHER_VMEM_26", 213},Pn{"OTHER_VMEM_27", 214},Pn{"OTHER_VMEM_28", 215},Pn{"OTHER_VMEM_29", 216},Pn{"OTHER_VMEM_30", 217},Pn{"OTHER_VMEM_31", 218},Pn{"OTHER_VMEM_32", 219},Pn{"OTHER_VMEM_33", 220},Pn{"OTHER_VMEM_34", 221}]
def InstOpRDNA4_n() -> Nat: 106n
def InstOpCDNA() -> List<&2, Pn>: [Pn{"SMEM_RD", 0},Pn{"SALU_32", 1},Pn{"VMEM_RD", 2},Pn{"VMEM_WR", 3},Pn{"FLAT_WR", 4},Pn{"VALU_32", 5},Pn{"LDS", 6},Pn{"PC", 7},Pn{"JUMP", 12},Pn{"NEXT", 13},Pn{"FLAT_RD", 14},Pn{"OTHER_MSG", 15},Pn{"SMEM_WR", 16},Pn{"SALU_64", 17},Pn{"VALU_64", 18},Pn{"VALU_MAI", 28}]
def InstOpCDNA_n() -> Nat: 16n
