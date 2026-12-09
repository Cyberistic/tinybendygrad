# gates/support-elf-gate.bend -- THE GATE DRIVER for `tinybendygrad/runtime/support/elf.bend`.
#
# THE ROWS ARE PURE CONSUMERS: they call the port's defs and define nothing the
# port needs. The field-order strings, the `SHT_*`/`SHF_*` numbers, the blob
# fixtures and the column formatters are the INSTRUMENT's, so they live here
# beside the gate and not in the port.

import Base
import fixtures/elf.bend as T
import ./../tinybendygrad/runtime/support/elf.bend as P
import ./../tinybendygrad/helpers.bend as H
import ./elf-fixtures.bend as F

def row(nm: String, v: String) -> IO(Unit): IO.print(String.concat([nm, "=", v]))
def urow(nm: String, v: U32) -> IO(Unit): row(nm, U32.show(v))
def brow(nm: String, v: Bool) -> IO(Unit): row(nm, U32.show(Bool.to_u32(v)))

# --- THE gABI FIELD ORDER, `register_fields` in every `libc.Elf*` --------------
def F_EHDR() -> String:
  "e_ident,e_type,e_machine,e_version,e_entry,e_phoff,e_shoff,e_flags,e_ehsize,e_phentsize,e_phnum,e_shentsize,e_shnum,e_shstrndx"
def F_SHDR() -> String:
  "sh_name,sh_type,sh_flags,sh_addr,sh_offset,sh_size,sh_link,sh_info,sh_addralign,sh_entsize"
def F_SYM64() -> String: "st_name,st_info,st_other,st_shndx,st_value,st_size"
def F_SYM32() -> String: "st_name,st_value,st_size,st_info,st_other,st_shndx"
def F_RELA() -> String: "r_offset,r_info,r_addend"
def F_REL() -> String: "r_offset,r_info"

# --- THE CONSTANTS, measured off `autogen/libc.py` ----------------------------
def ELFMAG() -> U32: 2135247942
def ELFCLASS32() -> U32: 1
def SHT_NULL() -> U32: 0
def SHT_PROGBITS() -> U32: 1
def SHT_SYMTAB() -> U32: 2
def SHT_STRTAB() -> U32: 3
def SHT_RELA() -> U32: 4
def SHT_NOBITS() -> U32: 8
def SHT_REL() -> U32: 9
def SHF_WRITE() -> U32: 1
def SHF_ALLOC() -> U32: 2
def SHF_EXECINSTR() -> U32: 4

# --- THE STRUCT SIZES, so a transposed parser shows HERE first ---------------
def Ehdr.size(x: Bool) -> U32: Bool.pick(U32, x, 64, 52)
def Shdr.size(x: Bool) -> U32: Bool.pick(U32, x, 64, 40)
def Sym.size(x: Bool) -> U32: Bool.pick(U32, x, 24, 16)

def Hex.of(+v: U32) -> String:
  String.concat([T.Hex.byte(U32.shrn(v, 24n)), T.Hex.byte(U32.shrn(v, 16n)),
                 T.Hex.byte(U32.shrn(v, 8n)), T.Hex.byte(v)])
def Hex.pair(+v: U32) -> String: String.concat([T.Hex.byte(v), T.Hex.byte(U32.shrn(v, 8n))])
def Hex.u8(+v: U32) -> String: T.Hex.byte(v)

def magic_hex(+h: String) -> String: T.Blob.slice(h, 0, 4)

def is64(+h: String) -> Bool: U32.is_eq(P.Blob.u8(h, T.EI_CLASS()), 2)
def ecls.name(x: Bool) -> String: Bool.pick(String, x, "Elf64", "Elf32")

def u32s.go(xs: List<&2, U32>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: u32s.go(t, List.append(&2, String, acc, [U32.show(h)]))
def jstr_u(xs: List<&2, U32>) -> String: String.join(u32s.go(xs, Nil{}), ",")

def strs.go(xs: List<&2, String>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: strs.go(t, List.append(&2, String, acc, [h]))

# `W64` is a `U32` in the port; the row spells the high half it does not carry.
def w64(+v: U32) -> String: String.concat(["0:", U32.show(v)])

# --- THE HEADER ROW, all thirteen fields at their offset ---------------------
def Ehdr.text(+e: P.Ehdr) -> String:
  match e:
    case P.Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize,
                e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}:
      String.concat(["e_type@16:", U32.show(e_type), ",e_machine@18:", U32.show(e_machine),
        ",e_version@20:", U32.show(e_version), ",e_entry@24:", w64(e_entry),
        ",e_phoff@32:", w64(e_phoff), ",e_shoff@40:", w64(e_shoff), ",e_flags@48:",
        U32.show(e_flags), ",e_ehsize@52:", U32.show(e_ehsize), ",e_phentsize@54:",
        U32.show(e_phentsize), ",e_phnum@56:", U32.show(e_phnum), ",e_shentsize@58:",
        U32.show(e_shentsize), ",e_shnum@60:", U32.show(e_shnum), ",e_shstrndx@62:",
        U32.show(e_shstrndx)])

def g_glob() -> IO(Unit):
  do IO<Unit>:
    row("elf_F_EHDR", F_EHDR())
    row("elf_F_SHDR", F_SHDR())
    row("elf_F_SYM64", F_SYM64())
    row("elf_F_SYM32", F_SYM32())
    row("elf_F_RELA", F_RELA())
    row("elf_F_REL", F_REL())
    urow("elf_c_ELFMAG", ELFMAG())
    urow("elf_c_EI_CLASS", T.EI_CLASS())
    urow("elf_c_ELFCLASS32", ELFCLASS32())
    urow("elf_c_ELFCLASS64", 2)
    urow("elf_c_SHT_NULL", SHT_NULL())
    urow("elf_c_SHT_PROGBITS", SHT_PROGBITS())
    urow("elf_c_SHT_SYMTAB", SHT_SYMTAB())
    urow("elf_c_SHT_STRTAB", SHT_STRTAB())
    urow("elf_c_SHT_RELA", SHT_RELA())
    urow("elf_c_SHT_NOBITS", SHT_NOBITS())
    urow("elf_c_SHT_REL", SHT_REL())
    urow("elf_c_SHF_WRITE", SHF_WRITE())
    urow("elf_c_SHF_ALLOC", SHF_ALLOC())
    urow("elf_c_SHF_EXECINSTR", SHF_EXECINSTR())
    row("elf_blk_hexlen", U32.show(T.Blob.hexlen(F.B_E64_O())))
    row("elf_blk_bytes", U32.show(T.Blob.nbytes(F.B_E64_O())))
    row("elf_blk_magic_hex", magic_hex(F.B_E64_O()))
    urow("elf_blk_u8_0", P.Blob.u8(F.B_E64_O(), 0))
    urow("elf_blk_u8_1", P.Blob.u8(F.B_E64_O(), 1))
    urow("elf_blk_u8_3", P.Blob.u8(F.B_E64_O(), 3))
    urow("elf_blk_u8_4", P.Blob.u8(F.B_E64_O(), 4))
    urow("elf_blk_le16_16", P.Blob.u16(F.B_E64_O(), 16))
    urow("elf_blk_le16_18", P.Blob.u16(F.B_E64_O(), 18))
    urow("elf_blk_le32_20", P.Blob.u32(F.B_E64_O(), 20))
    urow("elf_blk_le32_40", P.Blob.u32(F.B_E64_O(), 40))
    urow("elf_blk_le32_44", P.Blob.u32(F.B_E64_O(), 44))
    urow("elf_blk_le32_56", P.Blob.u32(F.B_E64_O(), 56))
    urow("elf_blk_le32_60", P.Blob.u32(F.B_E64_O(), 60))
    row("elf_blk_slice_0_4", T.Blob.slice(F.B_E64_O(), 0, 4))
    row("elf_blk_slice_4_4", T.Blob.slice(F.B_E64_O(), 4, 4))
    row("elf_blk_slice_896_16", T.Blob.slice(F.B_E64_O(), 896, 16))
    urow("elf_hexval_0", P.Hex.val(Char.from_u32(48)))
    urow("elf_hexval_9", P.Hex.val(Char.from_u32(57)))
    urow("elf_hexval_a", P.Hex.val(Char.from_u32(97)))
    urow("elf_hexval_f", P.Hex.val(Char.from_u32(102)))
    urow("elf_hexval_A", P.Hex.val(Char.from_u32(65)))
    urow("elf_hexval_F", P.Hex.val(Char.from_u32(70)))
    urow("elf_hexval_z", P.Hex.val(Char.from_u32(122)))
    urow("elf_hexval_g", P.Hex.val(Char.from_u32(103)))
    urow("elf_hexval_slash", P.Hex.val(Char.from_u32(47)))
    row("elf_hexdig", T.Hex.digit(0n) ++ T.Hex.digit(1n) ++ T.Hex.digit(2n) ++ T.Hex.digit(3n) ++ T.Hex.digit(4n) ++ T.Hex.digit(5n) ++ T.Hex.digit(6n) ++ T.Hex.digit(7n) ++ T.Hex.digit(8n) ++ T.Hex.digit(9n) ++ T.Hex.digit(10n) ++ T.Hex.digit(11n) ++ T.Hex.digit(12n) ++ T.Hex.digit(13n) ++ T.Hex.digit(14n) ++ T.Hex.digit(15n))
    row("elf_hexof_deadbeef", Hex.of(3735928559))
    row("elf_hexof_0", Hex.of(0))
    row("elf_hexof_ffffffff", Hex.of(4294967295))
    row("elf_hexpair_1234", Hex.pair(4660))
    row("elf_hexu8_ff", Hex.u8(255))
    row("elf_hexu8_00", Hex.u8(0))
    brow("elf_magic_e64", T.magic_ok(F.B_E64_O()))
    brow("elf_magic_ea64", T.magic_ok(F.B_EA64_O()))
    brow("elf_magic_e32", T.magic_ok(F.B_E32_O()))
    brow("elf_magic_n64", T.magic_ok(F.B_N64_O()))
    brow("elf_magic_na64", T.magic_ok(F.B_NA64_O()))
    brow("elf_magic_n32", T.magic_ok(F.B_N32_O()))
    brow("elf_magic_ja64", T.magic_ok(F.B_JA64_O()))
    brow("elf_magic_r64so", T.magic_ok(F.B_R64_SO()))
    brow("elf_magic_rx64exe", T.magic_ok(F.B_RX64_EXE()))
    urow("elf_ei_class_e64", P.Blob.u8(F.B_E64_O(), T.EI_CLASS()))
    urow("elf_ei_class_ea64", P.Blob.u8(F.B_EA64_O(), T.EI_CLASS()))
    urow("elf_ei_class_e32", P.Blob.u8(F.B_E32_O(), T.EI_CLASS()))
    urow("elf_ei_class_n64", P.Blob.u8(F.B_N64_O(), T.EI_CLASS()))
    urow("elf_ei_class_na64", P.Blob.u8(F.B_NA64_O(), T.EI_CLASS()))
    urow("elf_ei_class_n32", P.Blob.u8(F.B_N32_O(), T.EI_CLASS()))
    urow("elf_ei_class_ja64", P.Blob.u8(F.B_JA64_O(), T.EI_CLASS()))
    urow("elf_ei_class_r64so", P.Blob.u8(F.B_R64_SO(), T.EI_CLASS()))
    urow("elf_ei_class_rx64exe", P.Blob.u8(F.B_RX64_EXE(), T.EI_CLASS()))
    row("elf_ecls_e64", ecls.name(is64(F.B_E64_O())))
    row("elf_ecls_ea64", ecls.name(is64(F.B_EA64_O())))
    row("elf_ecls_e32", ecls.name(is64(F.B_E32_O())))
    row("elf_ecls_n64", ecls.name(is64(F.B_N64_O())))
    row("elf_ecls_na64", ecls.name(is64(F.B_NA64_O())))
    row("elf_ecls_n32", ecls.name(is64(F.B_N32_O())))
    row("elf_ecls_ja64", ecls.name(is64(F.B_JA64_O())))
    row("elf_ecls_r64so", ecls.name(is64(F.B_R64_SO())))
    row("elf_ecls_rx64exe", ecls.name(is64(F.B_RX64_EXE())))
    brow("elf_is64_e64", is64(F.B_E64_O()))
    brow("elf_is64_ea64", is64(F.B_EA64_O()))
    brow("elf_is64_e32", is64(F.B_E32_O()))
    brow("elf_is64_n64", is64(F.B_N64_O()))
    brow("elf_is64_na64", is64(F.B_NA64_O()))
    brow("elf_is64_n32", is64(F.B_N32_O()))
    brow("elf_is64_ja64", is64(F.B_JA64_O()))
    brow("elf_is64_r64so", is64(F.B_R64_SO()))
    brow("elf_is64_rx64exe", is64(F.B_RX64_EXE()))
    urow("elf_ehdr_size64", Ehdr.size(True{}))
    urow("elf_ehdr_size32", Ehdr.size(False{}))
    urow("elf_shdr_size64", Shdr.size(True{}))
    urow("elf_shdr_size32", Shdr.size(False{}))
    urow("elf_sym_size64", Sym.size(True{}))
    urow("elf_sym_size32", Sym.size(False{}))
    urow("elf_eident_size", 16)

# --- THE SECTION COLUMNS -----------------------------------------------------
# A FIELD IS READ THROUGH A DEF THAT MATCHES ITS `Shdr` PARAMETER: only a
# parameter, or a field of one, may be a scrutinee.
def Shdr.name(+s: P.Shdr) -> U32:
  match s:
    case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                sh_addralign, sh_entsize}: sh_name
def Shdr.typ(+s: P.Shdr) -> U32:
  match s:
    case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                sh_addralign, sh_entsize}: sh_type

# `k` SELECTS THE COLUMN: 0 name, 1 type, 2 flags, 3 addr, 4 offset, 5 size, 6 link,
# 7 info, 8 addralign, 9 entsize. The 64-bit columns print as `0:value`.
def cols.of(+s: P.Shdr, +k: U32) -> String:
  match s:
    case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                sh_addralign, sh_entsize}:
      match k:
        case 0: U32.show(sh_name)
        case 1: U32.show(sh_type)
        case 2: w64(sh_flags)
        case 3: w64(sh_addr)
        case 4: w64(sh_offset)
        case 5: w64(sh_size)
        case 6: U32.show(sh_link)
        case 7: U32.show(sh_info)
        case 8: w64(sh_addralign)
        case _: w64(sh_entsize)

# THE 32-BIT HEADER ROW PRINTS THE RAW WORD: `at_text32` did, and its columns are
# `U32`, not the `0:value` a 64-bit column spells.
def cols.raw(+s: P.Shdr, +k: U32) -> U32:
  match s:
    case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                sh_addralign, sh_entsize}:
      match k:
        case 2: sh_flags
        case 3: sh_addr
        case 4: sh_offset
        case 5: sh_size
        case 8: sh_addralign
        case _: sh_entsize

def cols.go(xs: List<&2, P.ElfSection>, +k: U32, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +s <> t:
      cols.go(t, k, List.append(&2, String, acc, [cols.of(P.ElfSection.header(s), k)]))

def Sec.col(xs: List<&2, P.ElfSection>, k: U32) -> String:
  String.join(cols.go(xs, k, Nil{}), ",")

def Sec.col.name(xs: List<&2, P.ElfSection>) -> String: Sec.col(xs, 0)
def Sec.col.typ(xs: List<&2, P.ElfSection>) -> String: Sec.col(xs, 1)
def Sec.col.flags(xs: List<&2, P.ElfSection>) -> String: Sec.col(xs, 2)
def Sec.col.addr(xs: List<&2, P.ElfSection>) -> String: Sec.col(xs, 3)
def Sec.col.off(xs: List<&2, P.ElfSection>) -> String: Sec.col(xs, 4)
def Sec.col.size(xs: List<&2, P.ElfSection>) -> String: Sec.col(xs, 5)
def Sec.col.link(xs: List<&2, P.ElfSection>) -> String: Sec.col(xs, 6)
def Sec.col.info(xs: List<&2, P.ElfSection>) -> String: Sec.col(xs, 7)
def Sec.col.ent(xs: List<&2, P.ElfSection>) -> String: Sec.col(xs, 9)

def Shdr.text(+x: Bool, +s: P.Shdr) -> String:
  Bool.pick(String, x,
    String.concat(["sh_name@0:", U32.show(Shdr.name(s)), ",sh_type@4:", U32.show(Shdr.typ(s)),
      ",sh_flags@8:", cols.of(s, 2), ",sh_addr@16:", cols.of(s, 3),
      ",sh_offset@24:", cols.of(s, 4), ",sh_size@32:", cols.of(s, 5),
      ",sh_link@40:", cols.of(s, 6), ",sh_info@44:", cols.of(s, 7),
      ",sh_addralign@48:", cols.of(s, 8), ",sh_entsize@56:", cols.of(s, 9)]),
    String.concat(["sh_name@0:", U32.show(Shdr.name(s)), ",sh_type@4:", U32.show(Shdr.typ(s)),
      ",sh_flags@8:", U32.show(cols.raw(s, 2)), ",sh_addr@12:", U32.show(cols.raw(s, 3)),
      ",sh_offset@16:", U32.show(cols.raw(s, 4)), ",sh_size@20:", U32.show(cols.raw(s, 5)),
      ",sh_link@24:", cols.of(s, 6), ",sh_info@28:", cols.of(s, 7),
      ",sh_addralign@32:", U32.show(cols.raw(s, 8)), ",sh_entsize@36:", U32.show(cols.raw(s, 9))]))

def hd.go(xs: List<&2, P.ElfSection>, +x: Bool, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +s <> t: hd.go(t, x, List.append(&2, String, acc, [Shdr.text(x, P.ElfSection.header(s))]))
def Sec.hd_text(xs: List<&2, P.ElfSection>, x: Bool) -> String: String.join(hd.go(xs, x, Nil{}), ";")

def names.go(xs: List<&2, P.ElfSection>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +s <> t: names.go(t, List.append(&2, String, acc, [P.ElfSection.name(s)]))
def Sec.names(xs: List<&2, P.ElfSection>) -> String: String.join(names.go(xs, Nil{}), ",")

def lens.go(xs: List<&2, P.ElfSection>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +s <> t:
      lens.go(t, List.append(&2, String, acc, [U32.show(T.Blob.nbytes(T.ElfSection.content(s)))]))
def Sec.lens(xs: List<&2, P.ElfSection>) -> String: String.join(lens.go(xs, Nil{}), ",")

def Sec.content_hex(+s: P.ElfSection) -> String: String.take(T.ElfSection.content(s), 16n)

def str_names.go(xs: List<&2, P.Shdr>, +sstr: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +s <> t: str_names.go(t, sstr, List.append(&2, String, acc, [T.Str.tab(sstr, Shdr.name(s))]))
def Str.names(xs: List<&2, P.Shdr>, +sstr: String) -> String:
  String.join(str_names.go(xs, sstr, Nil{}), ",")

def He.e_shoff(+e: P.Ehdr) -> U32:
  match e:
    case P.Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize,
                e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_shoff
def He.e_phoff(+e: P.Ehdr) -> U32:
  match e:
    case P.Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize,
                e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_phoff
def He.e_entry(+e: P.Ehdr) -> U32:
  match e:
    case P.Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize,
                e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_entry
def He.e_shnum(+e: P.Ehdr) -> U32:
  match e:
    case P.Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize,
                e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_shnum
def He.e_shstrndx(+e: P.Ehdr) -> U32:
  match e:
    case P.Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize,
                e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_shstrndx
def He.e_shentsize(+e: P.Ehdr) -> U32:
  match e:
    case P.Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize,
                e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_shentsize

def Sec.ehdr(+t: String, +h: String) -> IO(Unit):
  do IO<Unit>:
    +x : Bool = is64(h)
    +e : P.Ehdr = P.Ehdr.at(h, x)
    row(String.concat([t, "_hdr"]), Ehdr.text(e))
    row(String.concat([t, "_ehsize"]), U32.show(Ehdr.size(x)))
    row(String.concat([t, "_shoff"]), w64(He.e_shoff(e)))
    row(String.concat([t, "_phoff"]), w64(He.e_phoff(e)))
    row(String.concat([t, "_entry"]), w64(He.e_entry(e)))
    row(String.concat([t, "_shnum"]), U32.show(He.e_shnum(e)))
    row(String.concat([t, "_shstrndx"]), U32.show(He.e_shstrndx(e)))
    row(String.concat([t, "_shentsize_declared"]), U32.show(He.e_shentsize(e)))
    row(String.concat([t, "_shdr_stride"]), U32.show(Shdr.size(x)))
    row(String.concat([t, "_shdr_nfields"]), U32.show(U32.div(Shdr.size(x), 10)))
    row(String.concat([t, "_magic"]), magic_hex(h))
    row(String.concat([t, "_bytes"]), U32.show(T.Blob.nbytes(h)))
    row(String.concat([t, "_is64"]), Bool.show(x))

def Sec.all(+t: String, +h: String) -> IO(Unit):
  do IO<Unit>:
    +x : Bool = is64(h)
    +e : P.Ehdr = P.Ehdr.at(h, x)
    +ss : List<&2, P.ElfSection> = T.Sections.build(h, e, x)
    row(String.concat([t, "_nsec"]), U32.show(P.Secs.len(P.Sections.of(h, e, x))))
    row(String.concat([t, "_names"]), Sec.names(ss))
    row(String.concat([t, "_hdrtxt"]), Sec.hd_text(ss, x))
    row(String.concat([t, "_sh_name"]), Sec.col.name(ss))
    row(String.concat([t, "_sh_type"]), Sec.col.typ(ss))
    row(String.concat([t, "_sh_flags"]), Sec.col.flags(ss))
    row(String.concat([t, "_sh_link"]), Sec.col.link(ss))
    row(String.concat([t, "_sh_info"]), Sec.col.info(ss))
    row(String.concat([t, "_sh_addr"]), Sec.col.addr(ss))
    row(String.concat([t, "_sh_offset"]), Sec.col.off(ss))
    row(String.concat([t, "_sh_size"]), Sec.col.size(ss))
    row(String.concat([t, "_sh_entsize"]), Sec.col.ent(ss))
    row(String.concat([t, "_content_lens"]), Sec.lens(ss))
    row(String.concat([t, "_content0"]), Sec.content_hex(T.Sections.at_sec(ss, 0)))
    row(String.concat([t, "_content1"]), Sec.content_hex(T.Sections.at_sec(ss, 1)))
    row(String.concat([t, "_shstrtab_bytes"]), U32.show(T.Blob.nbytes(T.shstrtab(h, e, x))))

def g_sec() -> IO(Unit):
  do IO<Unit>:
    Sec.ehdr("elf_hdr_e64", F.B_E64_O())
    Sec.ehdr("elf_hdr_ea64", F.B_EA64_O())
    Sec.ehdr("elf_hdr_e32", F.B_E32_O())
    Sec.ehdr("elf_hdr_n64", F.B_N64_O())
    Sec.ehdr("elf_hdr_na64", F.B_NA64_O())
    Sec.ehdr("elf_hdr_n32", F.B_N32_O())
    Sec.ehdr("elf_hdr_ja64", F.B_JA64_O())
    Sec.ehdr("elf_hdr_r64so", F.B_R64_SO())
    Sec.ehdr("elf_hdr_rx64exe", F.B_RX64_EXE())
    Sec.all("elf_sec_e64", F.B_E64_O())
    Sec.all("elf_sec_ea64", F.B_EA64_O())
    Sec.all("elf_sec_e32", F.B_E32_O())
    Sec.all("elf_sec_n64", F.B_N64_O())
    Sec.all("elf_sec_na64", F.B_NA64_O())
    Sec.all("elf_sec_n32", F.B_N32_O())
    Sec.all("elf_sec_ja64", F.B_JA64_O())

def Str.walk(+t: String, +h: String) -> IO(Unit):
  do IO<Unit>:
    +x : Bool = is64(h)
    +e : P.Ehdr = P.Ehdr.at(h, x)
    +sstr : String = T.shstrtab(h, e, x)
    row(String.concat([t, "_shstrtab_bytes"]), U32.show(T.Blob.nbytes(sstr)))
    row(String.concat([t, "_shstrtab_head"]), String.take(sstr, 32n))
    row(String.concat([t, "_names"]), Str.names(P.Sections.of(h, e, x), sstr))

def g_str() -> IO(Unit):
  do IO<Unit>:
    Str.walk("elf_str_e64", F.B_E64_O())
    Str.walk("elf_str_ea64", F.B_EA64_O())
    Str.walk("elf_str_e32", F.B_E32_O())
    Str.walk("elf_str_n64", F.B_N64_O())
    Str.walk("elf_str_na64", F.B_NA64_O())
    Str.walk("elf_str_n32", F.B_N32_O())
    Str.walk("elf_str_ja64", F.B_JA64_O())
    Str.walk("elf_str_r64so", F.B_R64_SO())
    Str.walk("elf_str_rx64exe", F.B_RX64_EXE())

def main() -> IO(Unit):
  do IO<Unit>:
    a : Unit <- g_glob()
    b : Unit <- g_sec()
    c : Unit <- g_str()
    IO.print("elf-done=1")
