
# `runtime/ops_cpu.py:19/21` builds `link_libs=[self.libm, self.rt_lib]` and


# 1. `elf.py:47` resolves `sym.st_name` against `sh_strtab`, the SECTION HEADER

import Base
import ./../../helpers.bend as H


def Hex.d(c: Char) -> U32: Char.to_u32(c)
def Hex.isdig(c: Char) -> Bool: Char.is_digit(c)
def Hex.isupp(c: Char) -> Bool: Char.is_upper(c)
def Hex.islow(c: Char) -> Bool: Char.is_lower(c)
def Hex.d48(c: Char) -> U32: U32.sub(Hex.d(c), 48)
def Hex.d87(c: Char) -> U32: U32.sub(Hex.d(c), 87)
def Hex.d55(c: Char) -> U32: U32.sub(Hex.d(c), 55)
def Hex.in_af(+c: Char) -> Bool: Bool.and(U32.is_ge(Hex.d(c), 97), U32.is_le(Hex.d(c), 102))
def Hex.in_AF(+c: Char) -> Bool: Bool.and(U32.is_ge(Hex.d(c), 65), U32.is_le(Hex.d(c), 70))
def Hex.lowhex(+c: Char) -> U32: Bool.pick(U32, Hex.in_af(c), Hex.d87(c), 15)
def Hex.uphex(+c: Char) -> U32: Bool.pick(U32, Hex.in_AF(c), Hex.d55(c), 15)
def Hex.anyhex(+c: Char) -> Bool: Bool.or(Hex.in_af(c), Hex.in_AF(c))
def Hex.uppval(+c: Char) -> U32: Bool.pick(U32, Hex.isupp(c), Hex.uphex(c), Hex.lowhex(c))
def Hex.lowval(+c: Char) -> U32: Bool.pick(U32, Hex.islow(c), Hex.lowhex(c), Hex.uppval(c))
def Hex.val(+c: Char) -> U32: Bool.pick(U32, Hex.isdig(c), Hex.d48(c), Hex.lowval(c))

def Blob.at(h: String, i: U32) -> Char:
  Maybe.default(&2, Char, String.get(h, U32.to_nat(i)), Char.from_u32(48))
def Blob.nib(h: String, i: U32) -> U32: Hex.val(Blob.at(h, i))
def Blob.u8(+h: String, +i: U32) -> U32:
  U32.add(U32.mul(Blob.nib(h, U32.mul(i, 2)), 16), Blob.nib(h, U32.add(U32.mul(i, 2), 1)))
# Little-endian: byte[0] + byte[1]*256, NOT the other way round.
def Blob.le16(+h: String, +i: U32) -> U32:
  U32.add(Blob.u8(h, i), U32.mul(Blob.u8(h, U32.add(i, 1)), 256))
def Blob.le32(+h: String, +i: U32) -> U32:
  U32.add(Blob.le16(h, i), U32.mul(Blob.le16(h, U32.add(i, 2)), 65536))
def Blob.hexlen(h: String) -> U32: U32.from_nat(String.length(h))
def Blob.nbytes(h: String) -> U32: U32.div(Blob.hexlen(h), 2)
def Blob.fuel(h: String) -> Nat: U32.to_nat(Blob.nbytes(h))

def Blob.drop_to(+h: String, +off: U32) -> String: String.drop(h, U32.to_nat(U32.mul(off, 2)))
def Blob.take_n(+s: String, +n: U32) -> String: String.take(s, U32.to_nat(U32.mul(n, 2)))
def Blob.slice(+h: String, +off: U32, +n: U32) -> String: Blob.take_n(Blob.drop_to(h, off), n)

def HEXDIGS() -> List<&2, Char>: String.to_list("0123456789abcdef")
def Hex.digit(i: Nat) -> String:
  String.from_list([Maybe.default(&2, Char, List.get(&2, Char, HEXDIGS, i), Char.from_u32(48))])
def Hex.lo4(+v: U32) -> Nat: U32.to_nat(U32.and(v, 15))
def Hex.hi4(+v: U32) -> Nat: U32.to_nat(U32.and(U32.shrn(v, 4n), 15))
def Hex.byte(+v: U32) -> String: String.concat([Hex.digit(Hex.hi4(v)), Hex.digit(Hex.lo4(v)), ""])
def Hex.of(+v: U32) -> String:
  String.concat([Hex.byte(U32.shrn(v, 24n)), Hex.byte(U32.shrn(v, 16n)),
                 Hex.byte(U32.shrn(v, 8n)), Hex.byte(v), ""])
def Hex.u8(+v: U32) -> String: Hex.byte(v)
def Hex.pair(+v: U32) -> String: String.concat([Hex.byte(v), Hex.byte(U32.shrn(v, 8n)), ""])
def Byte.chr(+v: U32) -> String: String.from_list([Char.from_u32(v)])
def U32s.go(xs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: U32s.go(t, List.append(&2, String, acc, [U32.show(h)]))
def justr(+xs: List<&2, U32>) -> String: String.join(U32s.go(xs, Nil{}), ",")
def Strs.go(xs: List<&2, String>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: Strs.go(t, List.append(&2, String, acc, [h]))
def jstr(+xs: List<&2, String>) -> String: String.join(Strs.go(xs, Nil{}), ",")


type W64 is Data:
  W64{wlo: U32, whi: U32}

def W64.of(lo: U32, hi: U32) -> W64: W64{lo, hi}
def W64.lo(+w: W64) -> U32:
  match w:
    case W64{wlo, whi}: wlo
def W64.hi(+w: W64) -> U32:
  match w:
    case W64{wlo, whi}: whi
def W64.is_zero(+w: W64) -> Bool: Bool.and(U32.is_zero(W64.lo(w)), U32.is_zero(W64.hi(w)))
def W64.add(+l: W64, +r: W64) -> W64: W64{U32.add(W64.lo(l), W64.lo(r)), U32.add(W64.hi(l), W64.hi(r))}
def W64.text(+w: W64) -> String: String.concat([U32.show(W64.hi(w)), ":", U32.show(W64.lo(w))])
def W64.as_idx(+w: W64) -> U32: W64.lo(w)
def W64.at32(+h: String, +k: U32, +hi: U32) -> W64:
  W64.of(Blob.le32(h, k), Blob.le32(h, hi))
def W64.at64(+h: String, +k: U32) -> W64: W64.at32(h, k, U32.add(k, 4))
def W64.at32x(+h: String, +k: U32) -> W64: W64.of(Blob.le32(h, k), 0)
def W64.at(+h: String, +k: U32, +x: Bool) -> W64:
  Bool.pick(W64, x, W64.at64(h, k), W64.at32x(h, k))

def Blob.unpack4(+h: String, +i: U32) -> U32: Blob.le32(h, i)
def Blob.magic_hex(+h: String) -> String:
  String.concat([Hex.u8(Blob.u8(h, 0)), Hex.u8(Blob.u8(h, 1)),
                 Hex.u8(Blob.u8(h, 2)), Hex.u8(Blob.u8(h, 3)), ""])

def ELFMAG() -> U32: 2135247942
def ELFMAG_LE() -> U32: 1179403647
def EI_CLASS() -> U32: 4
def ELFCLASS32() -> U32: 1
def ELFCLASS64() -> U32: 2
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

# `blob[:4] == ELFMAG.encode()`, elf.py:16. Four bytes, and the answer is a Bool.
def magic_ok(+h: String) -> Bool: U32.is_eq(Blob.le32(h, 0), ELFMAG_LE())


def F_EHDR() -> String:
  String.concat(["e_ident,e_type,e_machine,e_version,e_entry,e_phoff,e_shoff,e_flags,",
                 "e_ehsize,e_phentsize,e_phnum,e_shentsize,e_shnum,e_shstrndx"])
def F_SHDR() -> String:
  String.concat(["sh_name,sh_type,sh_flags,sh_addr,sh_offset,sh_size,sh_link,sh_info,",
                 "sh_addralign,sh_entsize"])
def F_SYM64() -> String: "st_name,st_info,st_other,st_shndx,st_value,st_size"
def F_SYM32() -> String: "st_name,st_value,st_size,st_info,st_other,st_shndx"
def F_RELA() -> String: "r_offset,r_info,r_addend"
def F_REL() -> String: "r_offset,r_info"

# `Elf64_Ehdr` / `Elf32_Ehdr`, libc.py:251/:233. The `e_ident` array is NOT a
type Ehdr is Data:
  Ehdr{e_type: U32, e_machine: U32, e_version: U32, e_entry: W64, e_phoff: W64,
       e_shoff: W64, e_flags: U32, e_ehsize: U32, e_phentsize: U32,
       e_phnum: U32, e_shentsize: U32, e_shnum: U32, e_shstrndx: U32}

# `Elf64_Shdr` / `Elf32_Shdr`, libc.py:283/:269.
type Shdr is Data:
  Shdr{sh_name: U32, sh_type: U32, sh_flags: W64, sh_addr: W64, sh_offset: W64,
       sh_size: W64, sh_link: U32, sh_info: U32, sh_addralign: W64, sh_entsize: W64}

# `Elf64_Sym` / `Elf32_Sym`, libc.py:322/:312.
type Sym is Data:
  Sym{st_name: U32, st_info: U32, st_other: U32, st_shndx: U32, st_value: W64, st_size: W64}

# `getattr(r, "r_addend", 0)` at elf.py:46 produces.
type Rel is Data:
  Rel{r_offset: W64, r_info: W64, r_addend: W64}
def Rel.r_offset(+r: Rel) -> W64:
  match r:
    case Rel{r_offset, r_info, r_addend}: r_offset
def Rel.r_info(+r: Rel) -> W64:
  match r:
    case Rel{r_offset, r_info, r_addend}: r_info
def Rel.r_addend(+r: Rel) -> W64:
  match r:
    case Rel{r_offset, r_info, r_addend}: r_addend

# elf.py:7, the frozen dataclass, three fields in this order. `content` is the
type ElfSection is Data:
  ElfSection{sec_name: String, sec_header: Shdr, sec_content: String}

def ElfSection.of(nm: String, h: Shdr, c: String) -> ElfSection: ElfSection{nm, h, c}
def ElfSection.name(+s: ElfSection) -> String:
  match s:
    case ElfSection{sec_name, sec_header, sec_content}: sec_name
def ElfSection.header(+s: ElfSection) -> Shdr:
  match s:
    case ElfSection{sec_name, sec_header, sec_content}: sec_header
def ElfSection.content(+s: ElfSection) -> String:
  match s:
    case ElfSection{sec_name, sec_header, sec_content}: sec_content

# elf_loader's return value, elf.py:50: the image, the sections, the relocs.
type ElfImage is Data:
  ElfImage{img_bytes: U32, img_body: String, img_sections: List<&2, ElfSection>,
           img_relocs: List<&2, Reloc>}
# One reloc tuple, elf.py:48: (image offset, target, type, addend).
type Reloc is Data:
  Reloc{r_at: W64, r_tgt: W64, r_type: U32, r_addend: W64}
def Reloc.of(at: W64, tgt: W64, typ: U32, addend: W64) -> Reloc: Reloc{at, tgt, typ, addend}
def Reloc.r_at(+r: Reloc) -> W64:
  match r:
    case Reloc{r_at, r_tgt, r_type, r_addend}: r_at
def Reloc.r_tgt(+r: Reloc) -> W64:
  match r:
    case Reloc{r_at, r_tgt, r_type, r_addend}: r_tgt
def Reloc.r_type(+r: Reloc) -> U32:
  match r:
    case Reloc{r_at, r_tgt, r_type, r_addend}: r_type
def Reloc.r_addend(+r: Reloc) -> W64:
  match r:
    case Reloc{r_at, r_tgt, r_type, r_addend}: r_addend


def Ehdr.v_phoff(+h: String, +x: Bool) -> W64:
  Bool.pick(W64, x, W64.of(Blob.le32(h, 32), 0), W64.of(Blob.le32(h, 28), 0))
def Ehdr.v_shoff(+h: String, +x: Bool) -> W64:
  Bool.pick(W64, x, W64.of(Blob.le32(h, 40), 0), W64.of(Blob.le32(h, 32), 0))
def Ehdr.v_flags(+h: String, +x: Bool) -> U32:
  Bool.pick(U32, x, Blob.le32(h, 48), Blob.le32(h, 36))
def Ehdr.v_ehsize(+h: String, +x: Bool) -> U32:
  Bool.pick(U32, x, Blob.le16(h, 52), Blob.le16(h, 40))
def Ehdr.v_phentsize(+h: String, +x: Bool) -> U32:
  Bool.pick(U32, x, Blob.le16(h, 54), Blob.le16(h, 42))
def Ehdr.v_phnum(+h: String, +x: Bool) -> U32:
  Bool.pick(U32, x, Blob.le16(h, 56), Blob.le16(h, 44))
def Ehdr.v_shentsize(+h: String, +x: Bool) -> U32:
  Bool.pick(U32, x, Blob.le16(h, 58), Blob.le16(h, 46))
def Ehdr.v_shnum(+h: String, +x: Bool) -> U32:
  Bool.pick(U32, x, Blob.le16(h, 60), Blob.le16(h, 48))
def Ehdr.v_shstrndx(+h: String, +x: Bool) -> U32:
  Bool.pick(U32, x, Blob.le16(h, 62), Blob.le16(h, 50))
def Ehdr.at13(a_type: U32, a_machine: U32, a_version: U32, a_entry: W64,
              a_phoff: W64, a_shoff: W64, a_flags: U32, a_ehsize: U32,
              a_phentsize: U32, a_phnum: U32, a_shentsize: U32, a_shnum: U32,
              a_shstrndx: U32) -> Ehdr:
  Ehdr{a_type, a_machine, a_version, a_entry, a_phoff, a_shoff, a_flags, a_ehsize,
       a_phentsize, a_phnum, a_shentsize, a_shnum, a_shstrndx}
def Ehdr.at12(+h: String, +x: Bool, a_type: U32, a_machine: U32, a_version: U32,
              a_entry: W64, a_phoff: W64, a_shoff: W64, a_flags: U32, a_ehsize: U32,
              a_phentsize: U32, a_phnum: U32) -> Ehdr:
  Ehdr.at13(a_type, a_machine, a_version, a_entry, a_phoff, a_shoff, a_flags, a_ehsize,
            a_phentsize, a_phnum, Ehdr.v_shentsize(h, x), Ehdr.v_shnum(h, x),
            Ehdr.v_shstrndx(h, x))
def Ehdr.at11(+h: String, +x: Bool, a_type: U32, a_machine: U32, a_version: U32,
              a_entry: W64, a_phoff: W64, a_shoff: W64, a_flags: U32,
              a_ehsize: U32) -> Ehdr:
  Ehdr.at12(h, x, a_type, a_machine, a_version, a_entry, a_phoff, a_shoff, a_flags,
            a_ehsize, Ehdr.v_phentsize(h, x), Ehdr.v_phnum(h, x))
def Ehdr.at10(+h: String, +x: Bool, a_type: U32, a_machine: U32, a_version: U32,
              a_entry: W64, a_phoff: W64, a_shoff: W64, a_flags: U32) -> Ehdr:
  Ehdr.at11(h, x, a_type, a_machine, a_version, a_entry, a_phoff, a_shoff, a_flags,
            Ehdr.v_ehsize(h, x))
def Ehdr.at9(+h: String, +x: Bool, a_type: U32, a_machine: U32, a_version: U32,
             a_entry: W64, a_phoff: W64, a_shoff: W64) -> Ehdr:
  Ehdr.at10(h, x, a_type, a_machine, a_version, a_entry, a_phoff, a_shoff,
            Ehdr.v_flags(h, x))
def Ehdr.at8(+h: String, +x: Bool, a_type: U32, a_machine: U32, a_version: U32,
             a_entry: W64, a_phoff: W64) -> Ehdr:
  Ehdr.at9(h, x, a_type, a_machine, a_version, a_entry, a_phoff, Ehdr.v_shoff(h, x))
def Ehdr.at7(+h: String, +x: Bool, a_type: U32, a_machine: U32, a_version: U32,
             a_entry: W64) -> Ehdr:
  Ehdr.at8(h, x, a_type, a_machine, a_version, a_entry, Ehdr.v_phoff(h, x))
def Ehdr.at6(+h: String, +x: Bool, a_type: U32, a_machine: U32) -> Ehdr:
  Ehdr.at7(h, x, a_type, a_machine, Blob.le32(h, 20), W64.of(Blob.le32(h, 24), 0))
def Ehdr.at5(+h: String, +x: Bool, a_type: U32) -> Ehdr:
  Ehdr.at6(h, x, a_type, Blob.le16(h, 18))
def Ehdr.at4(+h: String, +x: Bool) -> Ehdr:
  Ehdr.at5(h, x, Blob.le16(h, 16))
def Ehdr.at3(+h: String, +x: Bool) -> Ehdr: Ehdr.at4(h, x)
def Ehdr.at2(+h: String, +x: Bool) -> Ehdr: Ehdr.at3(h, x)
def Ehdr.at1(+h: String, +x: Bool) -> Ehdr: Ehdr.at2(h, x)
def Ehdr.at(+h: String, +x: Bool) -> Ehdr: Ehdr.at1(h, x)

def Ehdr.e_type(+e: Ehdr) -> U32:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_type
def Ehdr.e_machine(+e: Ehdr) -> U32:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_machine
def Ehdr.e_version(+e: Ehdr) -> U32:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_version
def Ehdr.e_entry(+e: Ehdr) -> W64:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_entry
def Ehdr.e_phoff(+e: Ehdr) -> W64:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_phoff
def Ehdr.e_shoff(+e: Ehdr) -> W64:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_shoff
def Ehdr.e_flags(+e: Ehdr) -> U32:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_flags
def Ehdr.e_ehsize(+e: Ehdr) -> U32:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_ehsize
def Ehdr.e_phentsize(+e: Ehdr) -> U32:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_phentsize
def Ehdr.e_phnum(+e: Ehdr) -> U32:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_phnum
def Ehdr.e_shentsize(+e: Ehdr) -> U32:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_shentsize
def Ehdr.e_shnum(+e: Ehdr) -> U32:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_shnum
def Ehdr.e_shstrndx(+e: Ehdr) -> U32:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags,
              e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}: e_shstrndx
def Ehdr.e_ident_size() -> U32: 16
# (renderer/amd/elf.py:50 `round_up(ctypes.sizeof(libc.Elf64_Ehdr), 256)`).
def Ehdr.size(x: Bool) -> U32: Bool.pick(U32, x, 64, 52)

def Ehdr.text(+e: Ehdr) -> String:
  String.join(
    [String.concat(["e_type@16:", U32.show(Ehdr.e_type(e))]),
     String.concat(["e_machine@18:", U32.show(Ehdr.e_machine(e))]),
     String.concat(["e_version@20:", U32.show(Ehdr.e_version(e))]),
     String.concat(["e_entry@24:", W64.text(Ehdr.e_entry(e))]),
     String.concat(["e_phoff@32:", W64.text(Ehdr.e_phoff(e))]),
     String.concat(["e_shoff@40:", W64.text(Ehdr.e_shoff(e))]),
     String.concat(["e_flags@48:", U32.show(Ehdr.e_flags(e))]),
     String.concat(["e_ehsize@52:", U32.show(Ehdr.e_ehsize(e))]),
     String.concat(["e_phentsize@54:", U32.show(Ehdr.e_phentsize(e))]),
     String.concat(["e_phnum@56:", U32.show(Ehdr.e_phnum(e))]),
     String.concat(["e_shentsize@58:", U32.show(Ehdr.e_shentsize(e))]),
     String.concat(["e_shnum@60:", U32.show(Ehdr.e_shnum(e))]),
     String.concat(["e_shstrndx@62:", U32.show(Ehdr.e_shstrndx(e))])], ",")

def Shdr.o64(x: Bool, k64: U32, k32: U32) -> U32: Bool.pick(U32, x, k64, k32)
def Shdr.o_flags(x: Bool, +off: U32) -> U32: Shdr.o64(x, U32.add(off, 8), U32.add(off, 8))
def Shdr.o_addr(x: Bool, +off: U32) -> U32: Shdr.o64(x, U32.add(off, 16), U32.add(off, 12))
def Shdr.o_offset(x: Bool, +off: U32) -> U32: Shdr.o64(x, U32.add(off, 24), U32.add(off, 16))
def Shdr.o_size(x: Bool, +off: U32) -> U32: Shdr.o64(x, U32.add(off, 32), U32.add(off, 20))
def Shdr.o_link(x: Bool, +off: U32) -> U32: Shdr.o64(x, U32.add(off, 40), U32.add(off, 24))
def Shdr.o_info(x: Bool, +off: U32) -> U32: Shdr.o64(x, U32.add(off, 44), U32.add(off, 28))
def Shdr.o_align(x: Bool, +off: U32) -> U32: Shdr.o64(x, U32.add(off, 48), U32.add(off, 32))
def Shdr.o_ent(x: Bool, +off: U32) -> U32: Shdr.o64(x, U32.add(off, 56), U32.add(off, 36))

# THE THREE u32 FIELDS, READ. `Blob.le32` AT the offset, not the offset.
def Shdr.v_flags(+h: String, +off: U32, +x: Bool) -> W64:
  W64.at(h, Shdr.o_flags(x, off), x)
def Shdr.v_link(h: String, off: U32, x: Bool) -> U32: Blob.le32(h, Shdr.o_link(x, off))
def Shdr.v_info(h: String, off: U32, x: Bool) -> U32: Blob.le32(h, Shdr.o_info(x, off))

# Elf64's 64 is not just Elf32's 40 plus a wider field: it is the STRIDE. Ten
def Shdr.size(x: Bool) -> U32: Bool.pick(U32, x, 64, 40)
def Shdr.nfields(x: Bool) -> U32: U32.div(Shdr.size(x), 10)
def Shdr.zero() -> Shdr:
  Shdr{0, 0, W64.of(0, 0), W64.of(0, 0), W64.of(0, 0), W64.of(0, 0), 0, 0, W64.of(0, 0), W64.of(0, 0)}

def Shdr.at8(+h: String, +off: U32, flags: W64, addr: W64, offset: W64,
             size: W64, link: U32, info: U32, align: W64, entsize: W64) -> Shdr:
  Shdr{Blob.le32(h, off), Blob.le32(h, U32.add(off, 4)), flags, addr, offset, size,
       link, info, align, entsize}
def Shdr.at7(+h: String, +off: U32, +x: Bool, flags: W64, addr: W64, offset: W64,
             size: W64, link: U32, info: U32) -> Shdr:
  Shdr.at8(h, off, flags, addr, offset, size, link, info,
           W64.at(h, Shdr.o_align(x, off), x), W64.at(h, Shdr.o_ent(x, off), x))
def Shdr.at6(+h: String, +off: U32, +x: Bool, flags: W64, addr: W64, offset: W64,
             size: W64, link: U32) -> Shdr:
  Shdr.at7(h, off, x, flags, addr, offset, size, link, Shdr.v_info(h, off, x))
def Shdr.at5(+h: String, +off: U32, +x: Bool, flags: W64, addr: W64, offset: W64,
             size: W64) -> Shdr:
  Shdr.at6(h, off, x, flags, addr, offset, size, Shdr.v_link(h, off, x))
def Shdr.at4(+h: String, +off: U32, +x: Bool, flags: W64, addr: W64, offset: W64) -> Shdr:
  Shdr.at5(h, off, x, flags, addr, offset, W64.at(h, Shdr.o_size(x, off), x))
def Shdr.at3(+h: String, +off: U32, +x: Bool, flags: W64, addr: W64) -> Shdr:
  Shdr.at4(h, off, x, flags, addr, W64.at(h, Shdr.o_offset(x, off), x))
def Shdr.at2(+h: String, +off: U32, +x: Bool, flags: W64) -> Shdr:
  Shdr.at3(h, off, x, flags, W64.at(h, Shdr.o_addr(x, off), x))
def Shdr.at(+h: String, +off: U32, +x: Bool) -> Shdr:
  Shdr.at2(h, off, x, Shdr.v_flags(h, off, x))

# THE TEN READERS. No `Shdr.a(sh)` sugar and no auto-generated projection exists
def Shdr.name(+s: Shdr) -> U32:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link,
              sh_info, sh_addralign, sh_entsize}: sh_name
def Shdr.type(+s: Shdr) -> U32:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link,
              sh_info, sh_addralign, sh_entsize}: sh_type
def Shdr.flags(+s: Shdr) -> W64:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link,
              sh_info, sh_addralign, sh_entsize}: sh_flags
def Shdr.addr(+s: Shdr) -> W64:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link,
              sh_info, sh_addralign, sh_entsize}: sh_addr
def Shdr.offset(+s: Shdr) -> W64:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link,
              sh_info, sh_addralign, sh_entsize}: sh_offset
def Shdr.size_(+s: Shdr) -> W64:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link,
              sh_info, sh_addralign, sh_entsize}: sh_size
def Shdr.link(+s: Shdr) -> U32:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link,
              sh_info, sh_addralign, sh_entsize}: sh_link
def Shdr.info(+s: Shdr) -> U32:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link,
              sh_info, sh_addralign, sh_entsize}: sh_info
def Shdr.addralign(+s: Shdr) -> W64:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link,
              sh_info, sh_addralign, sh_entsize}: sh_addralign
def Shdr.entsize(+s: Shdr) -> W64:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link,
              sh_info, sh_addralign, sh_entsize}: sh_entsize

def Shdr.at_text64(+s: Shdr) -> String:
  String.join(
    [String.concat(["sh_name@0:", U32.show(Shdr.name(s))]),
     String.concat(["sh_type@4:", U32.show(Shdr.type(s))]),
     String.concat(["sh_flags@8:", W64.text(Shdr.flags(s))]),
     String.concat(["sh_addr@16:", W64.text(Shdr.addr(s))]),
     String.concat(["sh_offset@24:", W64.text(Shdr.offset(s))]),
     String.concat(["sh_size@32:", W64.text(Shdr.size_(s))]),
     String.concat(["sh_link@40:", U32.show(Shdr.link(s))]),
     String.concat(["sh_info@44:", U32.show(Shdr.info(s))]),
     String.concat(["sh_addralign@48:", W64.text(Shdr.addralign(s))]),
     String.concat(["sh_entsize@56:", W64.text(Shdr.entsize(s))])], ",")
# `sh_flags`, `sh_addr`, `sh_offset`, `sh_size`, `sh_addralign` and `sh_entsize`
def Shdr.at_text32(+s: Shdr) -> String:
  String.join(
    [String.concat(["sh_name@0:", U32.show(Shdr.name(s))]),
     String.concat(["sh_type@4:", U32.show(Shdr.type(s))]),
     String.concat(["sh_flags@8:", U32.show(W64.lo(Shdr.flags(s)))]),
     String.concat(["sh_addr@12:", U32.show(W64.lo(Shdr.addr(s)))]),
     String.concat(["sh_offset@16:", U32.show(W64.lo(Shdr.offset(s)))]),
     String.concat(["sh_size@20:", U32.show(W64.lo(Shdr.size_(s)))]),
     String.concat(["sh_link@24:", U32.show(Shdr.link(s))]),
     String.concat(["sh_info@28:", U32.show(Shdr.info(s))]),
     String.concat(["sh_addralign@32:", U32.show(W64.lo(Shdr.addralign(s)))]),
     String.concat(["sh_entsize@36:", U32.show(W64.lo(Shdr.entsize(s)))])], ",")
def Shdr.at_text(+s: Shdr, +x: Bool) -> String:
  Bool.pick(String, x, Shdr.at_text64(s), Shdr.at_text32(s))


def Sym.size(x: Bool) -> U32: Bool.pick(U32, x, 24, 16)
def Sym.o_info(x: Bool, +off: U32) -> U32: Bool.pick(U32, x, U32.add(off, 4), U32.add(off, 12))
def Sym.o_other(x: Bool, +off: U32) -> U32: Bool.pick(U32, x, U32.add(off, 5), U32.add(off, 13))
def Sym.o_shndx(x: Bool, +off: U32) -> U32: Bool.pick(U32, x, U32.add(off, 6), U32.add(off, 14))
def Sym.o_value(x: Bool, +off: U32) -> U32: Bool.pick(U32, x, U32.add(off, 8), U32.add(off, 4))
def Sym.o_size(x: Bool, +off: U32) -> U32: Bool.pick(U32, x, U32.add(off, 16), U32.add(off, 8))
def Sym.at8(+h: String, +base: U32, name: U32, info: U32, other: U32, shndx: U32,
            value: W64, size: W64) -> Sym:
  Sym{name, info, other, shndx, value, size}
def Sym.at7(+h: String, +base: U32, +x: Bool, name: U32, info: U32, other: U32,
            shndx: U32, value: W64) -> Sym:
  Sym.at8(h, base, name, info, other, shndx, value, W64.at(h, Sym.o_size(x, base), x))
def Sym.at6(+h: String, +base: U32, +x: Bool, name: U32, info: U32, other: U32) -> Sym:
  Sym.at7(h, base, x, name, info, other, Blob.le16(h, Sym.o_shndx(x, base)),
          W64.at(h, Sym.o_value(x, base), x))
def Sym.at5(+h: String, +base: U32, +x: Bool, name: U32, info: U32) -> Sym:
  Sym.at6(h, base, x, name, info, Blob.u8(h, Sym.o_other(x, base)))
def Sym.at4(+h: String, +base: U32, +x: Bool, name: U32) -> Sym:
  Sym.at5(h, base, x, name, Blob.u8(h, Sym.o_info(x, base)))
def Sym.at3(+h: String, +base: U32, +x: Bool) -> Sym:
  Sym.at4(h, base, x, Blob.le32(h, base))
def Sym.at2(+h: String, +base: U32, +x: Bool) -> Sym:
  Sym.at3(h, base, x)
def Sym.at(+h: String, +base: U32, +x: Bool) -> Sym: Sym.at2(h, base, x)

def Sym.name(+s: Sym) -> U32:
  match s:
    case Sym{st_name, st_info, st_other, st_shndx, st_value, st_size}: st_name
def Sym.info(+s: Sym) -> U32:
  match s:
    case Sym{st_name, st_info, st_other, st_shndx, st_value, st_size}: st_info
def Sym.other(+s: Sym) -> U32:
  match s:
    case Sym{st_name, st_info, st_other, st_shndx, st_value, st_size}: st_other
def Sym.shndx(+s: Sym) -> U32:
  match s:
    case Sym{st_name, st_info, st_other, st_shndx, st_value, st_size}: st_shndx
def Sym.value(+s: Sym) -> W64:
  match s:
    case Sym{st_name, st_info, st_other, st_shndx, st_value, st_size}: st_value
def Sym.size_(+s: Sym) -> W64:
  match s:
    case Sym{st_name, st_info, st_other, st_shndx, st_value, st_size}: st_size
def Sym.at_text64(+s: Sym) -> String:
  String.join(
    [String.concat(["st_name@0:", U32.show(Sym.name(s))]),
     String.concat(["st_info@4:", U32.show(Sym.info(s))]),
     String.concat(["st_other@5:", U32.show(Sym.other(s))]),
     String.concat(["st_shndx@6:", U32.show(Sym.shndx(s))]),
     String.concat(["st_value@8:", W64.text(Sym.value(s))]),
     String.concat(["st_size@16:", W64.text(Sym.size_(s))])], ",")
def Sym.at_text32(+s: Sym) -> String:
  String.join(
    [String.concat(["st_name@0:", U32.show(Sym.name(s))]),
     String.concat(["st_value@4:", W64.text(Sym.value(s))]),
     String.concat(["st_size@8:", W64.text(Sym.size_(s))]),
     String.concat(["st_info@12:", U32.show(Sym.info(s))]),
     String.concat(["st_other@13:", U32.show(Sym.other(s))]),
     String.concat(["st_shndx@14:", U32.show(Sym.shndx(s))])], ",")
def Sym.at_text(+s: Sym, +x: Bool) -> String:
  Bool.pick(String, x, Sym.at_text64(s), Sym.at_text32(s))

# `_strtab`, elf.py:19 -- `blob[idx:blob.find(b'\x00', idx)].decode('utf-8')`.
def Str.stop(+h: String, +idx: U32) -> Bool: U32.is_zero(Blob.u8(h, idx))
def Str.at.at(fuel: Nat, +idx: U32, +h: String, +acc: String) -> String:
  match fuel:
    case 0n: acc
    case Succ{q}: Bool.pick(String, Str.stop(h, idx), acc,
      Str.at.at(q, U32.add(idx, 1), h, String.concat([acc, Byte.chr(Blob.u8(h, idx))])))
def Str.at(fuel: Nat, byte_at: U32, +h: String) -> String:
  Str.at.at(fuel, byte_at, h, "")
def Str.tab(+h: String, +tbl_off: U32, +byte_at: U32) -> String:
  Str.at(Blob.fuel(h), byte_at, Blob.slice(h, tbl_off, Blob.nbytes(h)))
def Str.drop_n(+s: String, +n: U32) -> String: String.drop(s, U32.to_nat(n))

# THE SECTION LIST. elf.py:22-24.

type Walk is Data:
  Walk{w_off: U32, w_i: U32}
def Walk.of(off: U32, i: U32) -> Walk: Walk{off, i}
def Walk.off(+w: Walk) -> U32:
  match w:
    case Walk{w_off, w_i}: w_off
def Walk.i(+w: Walk) -> U32:
  match w:
    case Walk{w_off, w_i}: w_i
def Walk.adv(+w: Walk) -> U32: U32.add(Walk.i(w), 1)
def Walk.next(+w: Walk) -> Walk: Walk.of(Walk.off(w), Walk.adv(w))

# elf.py:22's `(getattr(libc, f"{ecls}_Shdr") * header.e_shnum)`: section `i` is
def Sections.one(s: Shdr) -> List<&2, Shdr>: [s]
def Sections.at_blob(h: String, +w: Walk, +x: Bool) -> Shdr:
  Shdr.at(h, U32.add(Walk.off(w), U32.mul(Walk.i(w), Shdr.size(x))), x)
def Sections.indices(n: U32) -> List<&2, Nat>: List.range(U32.to_nat(n))
def Sections.step(+h: String, +w: Walk, +x: Bool, +acc: List<&2, Shdr>) -> List<&2, Shdr>:
  List.append(&2, Shdr, Sections.one(Sections.at_blob(h, w, x)), acc)
def Sections.go(fuel: List<&2, Nat>, +h: String, +w: Walk, +x: Bool,
                +acc: List<&2, Shdr>) -> List<&2, Shdr>:
  match fuel:
    case Nil{}: acc
    case +k <> t: Sections.go(t, h, Walk.next(w), x, Sections.step(h, w, x, acc))
def Sections.of(+h: String, +e: Ehdr, +x: Bool) -> List<&2, Shdr>:
  List.reverse(&2, Shdr,
    Sections.go(Sections.indices(Ehdr.e_shnum(e)), h,
                Walk.of(W64.as_idx(Ehdr.e_shoff(e)), 0), x, Nil{}))

def Sections.at(+xs: List<&2, Shdr>, +i: U32) -> Shdr:
  Maybe.default(&2, Shdr, List.get(&2, Shdr, xs, U32.to_nat(i)), Shdr.zero())
def Sections.len(+xs: List<&2, Shdr>) -> U32: U32.from_nat(List.length(&2, Shdr, xs))
def Sections.at_sec(+xs: List<&2, ElfSection>, +i: U32) -> ElfSection:
  Maybe.default(&2, ElfSection, List.get(&2, ElfSection, xs, U32.to_nat(i)),
                ElfSection.of("", Shdr.zero(), ""))

# elf.py:23's walrus `(shstrst := section_headers[e_shstrndx].sh_offset)`: the
def shstrtab_at(+h: String, +s: Shdr) -> String:
  Blob.slice(h, W64.as_idx(Shdr.offset(s)), W64.as_idx(Shdr.size_(s)))
def shstrtab(+h: String, +e: Ehdr, +x: Bool) -> String:
  shstrtab_at(h, Sections.at(Sections.of(h, e, x), Ehdr.e_shstrndx(e)))

# elf.py:24: `[ElfSection(_strtab(sh_strtab, sh.sh_name), sh,
def Sec.one_sec(s: ElfSection) -> List<&2, ElfSection>: [s]
def Sections.content_of(+h: String, +s: Shdr) -> String:
  Blob.slice(h, W64.as_idx(Shdr.offset(s)), W64.as_idx(Shdr.size_(s)))
def Sections.nm_of(+sstr: String, +s: Shdr) -> String: Str.tab(sstr, 0, Shdr.name(s))
def Sections.of2(nm: String, s: Shdr, content: String) -> ElfSection: ElfSection.of(nm, s, content)
def Sections.mk2(+h: String, +sstr: String, +s: Shdr) -> ElfSection:
  Sections.of2("", s, Sections.content_of(h, s))
def Sections.mk(+h: String, +sstr: String, +s: Shdr) -> ElfSection:
  Sections.of2(Sections.nm_of(sstr, s), s, Sections.content_of(h, s))
def Sections.step2(+h: String, +sstr: String, +s: Shdr,
                   +acc: List<&2, ElfSection>) -> List<&2, ElfSection>:
  List.append(&2, ElfSection, Sec.one_sec(Sections.mk(h, sstr, s)), acc)
def Sections.go2(fuel: List<&2, Shdr>, +h: String, +sstr: String,
                 +acc: List<&2, ElfSection>) -> List<&2, ElfSection>:
  match fuel:
    case Nil{}: acc
    case +k <> t: Sections.go2(t, h, sstr, Sections.step2(h, sstr, k, acc))
def Sections.build(+h: String, +e: Ehdr, +x: Bool) -> List<&2, ElfSection>:
  List.reverse(&2, ElfSection,
    Sections.go2(Sections.of(h, e, x), h, shstrtab(h, e, x), Nil{}))

# link_sym, elf.py:9-13. THE LIVE BUG.

type Link is Data:
  Link{l_name: String, l_syms: List<&2, String>}
def Link.of(nm: String, syms: List<&2, String>) -> Link: Link{nm, syms}
def Link.name(+l: Link) -> String:
  match l:
    case Link{l_name, l_syms}: l_name
def Link.syms(+l: Link) -> List<&2, String>:
  match l:
    case Link{l_name, l_syms}: l_syms
def Strs.member(xs: List<&2, String>, +sym: String) -> Bool:
  match xs:
    case Nil{}: False{}
    case +h <> t: Bool.pick(Bool, String.eq(h, sym), True{}, Strs.member(t, sym))
def Link.hit(+sym: String, +l: Link) -> Bool: Strs.member(Link.syms(l), sym)
def Link.pos(+sym: String, +l: Link, +acc: U32) -> U32:
  Bool.pick(U32, U32.is_zero(acc), Bool.to_u32(Link.hit(sym, l)), U32.add(acc, 1))
def Link.pick(fuel: List<&2, Link>, +sym: String, +acc: U32) -> U32:
  match fuel:
    case Nil{}: U32.sub(acc, 1)
    case +h <> t: Link.pick(t, sym, Link.pos(sym, h, acc))
def link_sym(+sym: String, libs: List<&2, Link>) -> U32: Link.pick(libs, sym, 1)
def Link.at(libs: List<&2, Link>, k: U32) -> Link:
  Maybe.default(&2, Link, List.get(&2, Link, libs, U32.to_nat(k)), Link.of("", Nil{}))
# This is the error `runtime/ops_cpu.py:19/21` actually raises on this machine:
def link_sym_msg(sym: String) -> String:
  String.concat(["Attempting to relocate against an undefined symbol ", sym])

# THE RELOCATION LAYER. elf.py:26-30 and :42-48.

def Rel.ent64(+rela: Bool) -> U32: Bool.pick(U32, rela, 24, 16)
def Rel.ent32(+rela: Bool) -> U32: Bool.pick(U32, rela, 12, 8)
def Rel.entsize(+x: Bool, +rela: Bool) -> U32: Bool.pick(U32, x, Rel.ent64(rela), Rel.ent32(rela))
def Rel.count.zero(sz: U32, ent: U32) -> Bool: U32.is_zero(ent)
def Rel.count.go(sz: U32, ent: U32) -> U32: U32.div(sz, ent)
def Rel.count(+sz: W64, +ent: W64) -> U32:
  Bool.pick(U32, Rel.count.zero(W64.lo(sz), W64.lo(ent)), 0,
            Rel.count.go(W64.lo(sz), W64.lo(ent)))

# elf.py:45: `ELF{32,64}_R_SYM(r_info)` and `ELF{32,64}_R_TYPE(r_info)`. THE SPLIT
def R.sym(x: Bool, +info: U32) -> U32: Bool.pick(U32, x, U32.shrn(info, 32n), U32.shrn(info, 8n))
def R.typ(x: Bool, +info: U32) -> U32: Bool.pick(U32, x, info, U32.and(info, 255))

# (Elf64) or @8 (Elf32). `getattr(r, "r_addend", 0)` at elf.py:46 is a Rel's
def Rel.at4(+h: String, +at: U32, io: U32, ao: U32, +hi: U32) -> Rel:
  Rel{W64.of(Blob.le32(h, at), hi),
      W64.of(Blob.le32(h, U32.add(at, io)), hi),
      W64.of(Blob.le32(h, U32.add(at, ao)), hi)}
def Rel.at3(+h: String, +base: U32, +at: U32, io: U32, ao: U32) -> Rel:
  Rel.at4(h, at, io, ao, 0)
def Rel.at2.at(+base: U32, +i: U32, +stride: U32) -> U32: U32.add(base, U32.mul(i, stride))
def Rel.at2(+h: String, +base: U32, +i: U32, +x: Bool, +stride: U32, io: U32, ao: U32) -> Rel:
  Rel.at3(h, base, Rel.at2.at(base, i, stride), io, ao)
def Rel.atx(+x: Bool) -> U32: Bool.pick(U32, x, 16, 8)
def Rel.io(+x: Bool) -> U32: Bool.pick(U32, x, 8, 4)
def Rel.ao(+x: Bool) -> U32: Bool.pick(U32, x, 16, 8)
def Rel.at(+h: String, +base: U32, +i: U32, +x: Bool) -> Rel:
  Rel.at2(h, base, i, x, Rel.atx(x), Rel.io(x), Rel.ao(x))

# THE SHT_REL AND SHT_RELA FILTERS, elf.py:27-28. The two name strips are the
def Rel.trgt(+nm: String, +rela: Bool) -> String:
  Bool.pick(String, rela, Str.drop_n(nm, 5), Str.drop_n(nm, 4))
def Sec.typ(+s: ElfSection) -> U32: Shdr.type(ElfSection.header(s))
def Sec.is_rela(+s: ElfSection) -> Bool: U32.is_eq(Sec.typ(s), SHT_RELA())
def Sec.is_rel(+s: ElfSection) -> Bool: U32.is_eq(Sec.typ(s), SHT_REL())
def Sec.pick_rel(+s: ElfSection, +rela: Bool) -> Bool:
  Bool.pick(Bool, rela, Sec.is_rela(s), Sec.is_rel(s))
def Rel.sects.step(+s: ElfSection, +rela: Bool, +acc: List<&2, ElfSection>) -> List<&2, ElfSection>:
  Bool.pick(List<&2, ElfSection>, Sec.pick_rel(s, rela), acc,
            List.append(&2, ElfSection, Sec.one_sec(s), acc))
def Rel.sects.go(xs: List<&2, ElfSection>, +rela: Bool,
                 +acc: List<&2, ElfSection>) -> List<&2, ElfSection>:
  match xs:
    case Nil{}: List.reverse(&2, ElfSection, acc)
    case +h <> t: Rel.sects.go(t, rela, Rel.sects.step(h, rela, acc))
def Rel.sects(+xs: List<&2, ElfSection>, +rela: Bool) -> List<&2, ElfSection>:
  Rel.sects.go(xs, rela, Nil{})

# elf.py:43: `if trgt_sh_name == ".eh_frame": continue`. ONE section out of the
def Rel.nm5(+s: ElfSection) -> String: Str.drop_n(ElfSection.name(s), 5)
def Rel.nm4(+s: ElfSection) -> String: Str.drop_n(ElfSection.name(s), 4)
def Rel.hit5(+s: ElfSection) -> Bool: String.eq(Rel.nm5(s), ".eh_frame")
def Rel.hit4(+s: ElfSection) -> Bool: String.eq(Rel.nm4(s), ".eh_frame")
def Rel.head_is_ehf(+s: ElfSection) -> Bool: Bool.pick(Bool, Sec.is_rela(s), Rel.hit5(s), Rel.hit4(s))
def Rel.has_ehf(xs: List<&2, ElfSection>) -> Bool:
  match xs:
    case Nil{}: False{}
    case +h <> t: Bool.pick(Bool, Rel.head_is_ehf(h), True{}, Rel.has_ehf(t))
def Rel.skip_ehframe(+xs: List<&2, ElfSection>) -> Bool: Bool.pick(Bool, Rel.has_ehf(xs), True{}, False{})

# `next(tsh for tsh in sections if tsh.name == trgt_sh_name)` at elf.py:44 is
def Rel.trgt_names.go(xs: List<&2, ElfSection>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case +h <> t: Rel.trgt_names.go(t, List.append(&2, String, acc,
      [Rel.trgt(ElfSection.name(h), True{})]))
def Rel.trgt_names(+xs: List<&2, ElfSection>) -> List<&2, String>:
  Rel.trgt_names.go(xs, Nil{})
def Rel.trgt_dyn(+xs: List<&2, ElfSection>) -> String:
  jstr(Rel.trgt_names(Rel.sects(xs, True{})))
def Rel.trgt_rel(+xs: List<&2, ElfSection>) -> String:
  jstr(Rel.trgt_names(Rel.sects(xs, False{})))
def Rel.nm_of.go(xs: List<&2, ElfSection>, +rela: Bool,
                  +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: List.reverse(&2, String, acc)
    case +h <> t: Rel.nm_of.go(t, rela, List.append(&2, String, acc, [ElfSection.name(h)]))
def Rel.nm_of(+xs: List<&2, ElfSection>, +rela: Bool) -> List<&2, String>:
  Rel.nm_of.go(xs, rela, Nil{})
def Rel.names(+xs: List<&2, ElfSection>, +rela: Bool) -> String:
  jstr(Rel.nm_of(Rel.sects(xs, rela), rela))

# THE IMAGE. elf.py:32-38.
type Img is Data:
  Img{im_len: U32, im_body: String}
def Img.of(n: U32, body: String) -> Img: Img{n, body}
def Img.len(+i: Img) -> U32:
  match i:
    case Img{im_len, im_body}: im_len
def Img.body(+i: Img) -> String:
  match i:
    case Img{im_len, im_body}: im_body
def Img.empty() -> Img: Img.of(0, "")
def Img.append(+i: Img, +c: String) -> Img: Img.of(Blob.nbytes(c), String.concat([Img.body(i), c]))
def Img.pad0(+i: Img) -> Img: i
def Img.padn(+i: Img, +n: U32) -> Img:
  Img.of(U32.add(Img.len(i), n),
         String.concat([Img.body(i), String.repeat("00", U32.to_nat(U32.mul(n, 2)))]))

# elf.py:33's `max([...] + [0])`, as a fold over the PROGBITS that are NOT at
def Sec.prealloc.end(+s: Shdr) -> U32: U32.add(W64.as_idx(Shdr.addr(s)), W64.as_idx(Shdr.size_(s)))
def Sec.prealloc.step(+s: ElfSection, +acc: U32) -> U32:
  Bool.pick(U32, U32.is_zero(W64.as_idx(Shdr.addr(ElfSection.header(s)))), acc,
            Sec.prealloc.end(ElfSection.header(s)))
def Sec.is_progbits(+s: ElfSection) -> Bool: U32.is_eq(Sec.typ(s), SHT_PROGBITS())
def Sec.at_zero(+s: ElfSection) -> Bool: U32.is_zero(W64.as_idx(Shdr.addr(ElfSection.header(s))))
def Sec.prealloc.step2(+s: ElfSection, +acc: U32) -> U32:
  Bool.pick(U32, Sec.is_progbits(s), Sec.prealloc.step(s, acc), acc)
def Sec.prealloc.go2(xs: List<&2, ElfSection>, +acc: U32) -> U32:
  match xs:
    case Nil{}: acc
    case +h <> t: Sec.prealloc.go2(t, Sec.prealloc.step2(h, acc))
def Sec.prealloc_of(+xs: List<&2, ElfSection>) -> U32: Sec.prealloc.go2(xs, 0)

# elf.py:37's alignment arithmetic, as three defs because `Bool.pick` evaluates
def Img.maxalign(+a: U32, +f: U32) -> U32: Bool.pick(U32, U32.is_lt(a, f), f, a)
def Img.pad(+i: U32, +align: U32) -> U32: U32.mod(U32.sub(align, U32.mod(i, align)), align)
def Img.pad_at(+align: U32, at: U32) -> U32: Img.pad(at, align)
def Img.place(+i: Img, +align: U32) -> U32: Img.pad_at(align, Img.len(i))
def Img.append_pad(+i: Img, +c: String, +align: U32) -> Img:
  Img.append(Img.padn(i, Img.place(i, align)), c)
def Img.grow(+i: Img, +c: String) -> Img: Img.append(i, c)
def Sec.align_of(+s: ElfSection, +force: U32) -> U32:
  Img.maxalign(W64.as_idx(Shdr.addralign(ElfSection.header(s))), force)

# relocate, elf.py:56-81. THE TEN ARMS OF THE `match r_type`.

def R_X86_64_PC32() -> U32: 2
def R_X86_64_PLT32() -> U32: 4
def R_AARCH64_ADR_PREL_PG_HI21() -> U32: 275
def R_AARCH64_ADD_ABS_LO12_NC() -> U32: 277
def R_AARCH64_LDST16_ABS_LO12_NC() -> U32: 284
def R_AARCH64_LDST32_ABS_LO12_NC() -> U32: 285
def R_AARCH64_LDST64_ABS_LO12_NC() -> U32: 286
def R_AARCH64_LDST128_ABS_LO12_NC() -> U32: 299
def R_AARCH64_CALL26() -> U32: 283

# THE TWO TRAMPOLINES, as the hex of the bytes they write.
def Tramp.x86.at(a: String, b: String, c: String) -> String: String.concat([a, b, c])
def Tramp.x86(tgt: U32) -> String: Tramp.x86.at(Hex.of(16639), Hex.of(0), Hex.of(tgt))
def Tramp.arm.at(a: String, b: String, c: String) -> String: String.concat([a, b, c])
def Tramp.arm(tgt: U32) -> String: Tramp.arm.at(Hex.of(1477003857), Hex.of(3592310304), Hex.of(tgt))
def Tramp.x86_len() -> U32: 14
def Tramp.arm_len() -> U32: 16
def Tramp.x86_ret(len_image: U32, addend: U32, ploc: U32) -> U32:
  U32.sub(U32.add(U32.sub(len_image, Tramp.x86_len()), addend), ploc)
def Tramp.arm_ret(len_image: U32, ploc: U32) -> U32:
  U32.sub(U32.sub(len_image, Tramp.arm_len()), ploc)


def Fnv.at() -> U32: 2166136261
def Fnv.pr() -> U32: 16777619
def Fnv.step(+h: String, +i: U32, +acc: U32) -> U32:
  U32.mul(U32.xor(acc, Blob.u8(h, i)), Fnv.pr())
def Fnv.go(fuel: Nat, +h: String, +i: U32, +acc: U32) -> U32:
  match fuel:
    case 0n: acc
    case Succ{q}: Fnv.go(q, h, U32.add(i, 1), Fnv.step(h, i, acc))
def Fnv.of(+h: String) -> U32: Fnv.go(Blob.fuel(h), h, 0, Fnv.at())

# elf.py:34-38, THE IMAGE LOOP. `Built` exists because elf.py:38 writes back

def Img.head(+i: Img, at: U32) -> String:
  String.take(Img.body(i), U32.to_nat(U32.mul(at, 2)))
def Img.rest(+i: Img, at: U32) -> String:
  String.drop(Img.body(i), U32.to_nat(U32.mul(at, 2)))
def Img.write_at(+i: Img, +at: U32, +c: String) -> Img:
  Img.of(Img.len(i),
         String.concat([Img.head(i, at), c, Img.rest(i, U32.add(at, Blob.nbytes(c)))]))

def Shdr.put_addr(s: Shdr, a: W64) -> Shdr:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info, sh_addralign, sh_entsize}:
      Shdr{sh_name, sh_type, sh_flags, a, sh_offset, sh_size, sh_link, sh_info, sh_addralign, sh_entsize}
def ElfSection.put_addr(+s: ElfSection, +a: W64) -> ElfSection:
  ElfSection.of(ElfSection.name(s), Shdr.put_addr(ElfSection.header(s), a), ElfSection.content(s))

type Step is Data:
  Step{sp_img: Img, sp_sec: ElfSection}
def Step.of(i: Img, s: ElfSection) -> Step: Step{i, s}
def Step.img(+s: Step) -> Img:
  match s:
    case Step{sp_img, sp_sec}: sp_img
def Step.sec(+s: Step) -> ElfSection:
  match s:
    case Step{sp_img, sp_sec}: sp_sec
type Built is Data:
  Built{bd_img: Img, bd_secs: List<&2, ElfSection>}
def Built.of(i: Img, s: List<&2, ElfSection>) -> Built: Built{i, s}
def Built.img(+b: Built) -> Img:
  match b:
    case Built{bd_img, bd_secs}: bd_img
def Built.secs(+b: Built) -> List<&2, ElfSection>:
  match b:
    case Built{bd_img, bd_secs}: bd_secs

# elf.py:35, the fixed-address arm.
def Built.at_fixed(+i: Img, +s: ElfSection) -> Img:
  Img.write_at(i, W64.as_idx(Shdr.addr(ElfSection.header(s))), ElfSection.content(s))
# elf.py:37, the zero-address arm.
def Built.at_free(+i: Img, +s: ElfSection, +force: U32) -> Img:
  Img.append_pad(i, ElfSection.content(s), Sec.align_of(s, force))
# elf.py:38, `sh.header.sh_addr = len(image) - len(sh.content)`, read off the
def Built.landed(+j: Img, +s: ElfSection) -> W64:
  W64.of(U32.sub(Img.len(j), Blob.nbytes(ElfSection.content(s))), 0)
def Built.pbits(+i: Img, +s: ElfSection, +force: U32) -> Step:
  Bool.pick(Step, Sec.at_zero(s),
            Step.of(Built.at_free(i, s, force),
                    ElfSection.put_addr(s, Built.landed(Built.at_free(i, s, force), s))),
            Step.of(Built.at_fixed(i, s), s))
def Built.step(+st: Step, +s: ElfSection, +force: U32) -> Step:
  Bool.pick(Step, Sec.is_progbits(s), Built.pbits(Step.img(st), s, force), st)
def Built.one_sec(s: ElfSection) -> List<&2, ElfSection>: [s]
def Built.keep(+st: Step, +acc: List<&2, ElfSection>) -> List<&2, ElfSection>:
  List.append(&2, ElfSection, Built.one_sec(Step.sec(st)), acc)
def Built.go(xs: List<&2, ElfSection>, +st: Step, +force: U32,
             +acc: List<&2, ElfSection>) -> Built:
  match xs:
    case Nil{}: Built.of(Step.img(st), List.reverse(&2, ElfSection, acc))
    case +s <> t: Built.go(t, Built.step(st, s, force), force,
                           Built.keep(Built.step(st, s, force), acc))
# elf.py:33's prealloc is the INITIAL image: `bytearray(n)` is `n` zero BYTES,
def Built.of_secs(+xs: List<&2, ElfSection>, force: U32) -> Built:
  Built.go(xs, Step.of(Img.padn(Img.empty(), Sec.prealloc_of(xs)),
                       ElfSection.of("", Shdr.zero(), "")), force, Nil{})
def Built.of_blob(+h: String, +e: Ehdr, +x: Bool, force: U32) -> Built:
  Built.of_secs(Sections.build(h, e, x), force)

# THE SYMTAB. elf.py:29.

def Sec.is_symtab(+s: ElfSection) -> Bool: U32.is_eq(Sec.typ(s), SHT_SYMTAB())
def Symtab.NONE() -> U32: 4294967295
def Symtab.step(i: U32, +s: ElfSection, +acc: U32) -> U32:
  Bool.pick(U32, U32.is_eq(acc, Symtab.NONE()),
            Bool.pick(U32, Sec.is_symtab(s), i, acc), acc)
def Symtab.idx.go(xs: List<&2, ElfSection>, +i: U32, +acc: U32) -> U32:
  match xs:
    case Nil{}: acc
    case +h <> t: Symtab.idx.go(t, U32.add(i, 1), Symtab.step(i, h, acc))
def Symtab.idx(+xs: List<&2, ElfSection>) -> U32: Symtab.idx.go(xs, 0, Symtab.NONE())
def Symtab.hdr(+xs: List<&2, ElfSection>) -> Shdr:
  ElfSection.header(Sections.at_sec(xs, Symtab.idx(xs)))
def Symtab.base(+xs: List<&2, ElfSection>) -> U32: W64.as_idx(Shdr.offset(Symtab.hdr(xs)))
def Symtab.ent(+xs: List<&2, ElfSection>) -> U32: W64.as_idx(Shdr.entsize(Symtab.hdr(xs)))
def Symtab.n(+xs: List<&2, ElfSection>) -> U32:
  Rel.count(Shdr.size_(Symtab.hdr(xs)), Shdr.entsize(Symtab.hdr(xs)))
def Symtab.at_blob(+xs: List<&2, ElfSection>, +i: U32) -> U32:
  U32.add(Symtab.base(xs), U32.mul(i, Symtab.ent(xs)))
def Symtab.at(+h: String, +xs: List<&2, ElfSection>, +i: U32, +x: Bool) -> Sym:
  Sym.at(h, Symtab.at_blob(xs, i), x)
def Symtab.last(+xs: List<&2, ElfSection>, +h: String, +x: Bool) -> Sym:
  Symtab.at(h, xs, U32.sub(Symtab.n(xs), 1), x)

# elf.py:44, THE TARGET LOOKUP. `next(tsh for tsh in sections if tsh.name ==

def Trg.NONE() -> U32: 4294967295
def Trg.hit(+nm: String, +s: ElfSection) -> Bool: String.eq(ElfSection.name(s), nm)
def Trg.step(+nm: String, +s: ElfSection, +acc: U32) -> U32:
  Bool.pick(U32, U32.is_eq(acc, Trg.NONE()),
            Bool.pick(U32, Trg.hit(nm, s), W64.as_idx(Shdr.addr(ElfSection.header(s))), acc),
            acc)
def Trg.off.go(xs: List<&2, ElfSection>, +nm: String, +acc: U32) -> U32:
  match xs:
    case Nil{}: acc
    case +h <> t: Trg.off.go(t, nm, Trg.step(nm, h, acc))
def Trg.off(+xs: List<&2, ElfSection>, +nm: String) -> U32: Trg.off.go(xs, nm, Trg.NONE())
def Trg.found(v: U32) -> Bool: Bool.not(U32.is_eq(v, Trg.NONE()))

# THE RELOCATION LIST. elf.py:40-48.

type Rctx is Data:
  Rctx{rx_secs: List<&2, ElfSection>, rx_str: String, rx_libs: List<&2, Link>}
def Rctx.of(s: List<&2, ElfSection>, str: String, libs: List<&2, Link>) -> Rctx:
  Rctx{s, str, libs}
def Rctx.secs(+c: Rctx) -> List<&2, ElfSection>:
  match c:
    case Rctx{rx_secs, rx_str, rx_libs}: rx_secs
def Rctx.str(+c: Rctx) -> String:
  match c:
    case Rctx{rx_secs, rx_str, rx_libs}: rx_str
def Rctx.libs(+c: Rctx) -> List<&2, Link>:
  match c:
    case Rctx{rx_secs, rx_str, rx_libs}: rx_libs

# elf.py:45's `symtab[R_SYM(r_info)]`.
def Rc.sym(+c: Rctx, +h: String, +x: Bool, +r: Rel) -> Sym:
  Symtab.at(h, Rctx.secs(c), R.sym(x, W64.lo(Rel.r_info(r))), x)
# elf.py:47, the DEFINED arm. Both halves are 64-bit and the sum is a W64 add --
def Rc.defined(+c: Rctx, +sy: Sym) -> W64:
  W64.add(W64.of(W64.as_idx(Shdr.addr(ElfSection.header(
                Sections.at_sec(Rctx.secs(c), Sym.shndx(sy))))), 0),
          Sym.value(sy))
# elf.py:47, the UNDEFINED arm -- and DEFECT 1, which is that `Rctx.str` is the
def Rc.undefined(+c: Rctx, +sy: Sym) -> U32:
  link_sym(Str.tab(Rctx.str(c), 0, Sym.name(sy)), Rctx.libs(c))
def Rc.tgt(+c: Rctx, +sy: Sym) -> W64:
  Bool.pick(W64, U32.is_zero(Sym.shndx(sy)), W64.of(Rc.undefined(c, sy), 0), Rc.defined(c, sy))

def Rc.base(+s: ElfSection) -> U32: W64.as_idx(Shdr.offset(ElfSection.header(s)))
def Rc.stride(+s: ElfSection) -> U32: W64.as_idx(Shdr.entsize(ElfSection.header(s)))
def Rc.n(+s: ElfSection) -> U32:
  Rel.count(Shdr.size_(ElfSection.header(s)), Shdr.entsize(ElfSection.header(s)))
# elf.py:44's target offset, resolved ONCE per reloc section and threaded down the
def Rc.base_off(+c: Rctx, +nm: String) -> U32: Trg.off(Rctx.secs(c), nm)
def Rc.one(r: Reloc) -> List<&2, Reloc>: [r]
def Rc.at_byte(+s: ElfSection, +i: U32) -> U32:
  U32.add(Rc.base(s), U32.mul(i, Rc.stride(s)))
# ONE reloc, elf.py:48. The FOUR fields come from FOUR different readers and the
def Rc.mk(+c: Rctx, +h: String, +x: Bool, +r: Rel, +off: U32) -> Reloc:
  Reloc.of(W64.of(U32.add(off, W64.as_idx(Rel.r_offset(r))), 0),
           Rc.tgt(c, Rc.sym(c, h, x, r)), R.typ(x, W64.lo(Rel.r_info(r))),
           Rel.r_addend(r))
def Rc.entry(+c: Rctx, +h: String, +x: Bool, +s: ElfSection, +i: U32, +off: U32) -> Reloc:
  Rc.mk(c, h, x, Rel.at(h, Rc.base(s), i, x), off)
def Rc.at(+c: Rctx, +h: String, +x: Bool, +s: ElfSection, +i: U32, +off: U32) -> Reloc:
  Rc.entry(c, h, x, s, i, off)
def Rc.step(+c: Rctx, +h: String, +x: Bool, +s: ElfSection, +i: U32, +off: U32,
            +acc: List<&2, Reloc>) -> List<&2, Reloc>:
  List.append(&2, Reloc, Rc.one(Rc.at(c, h, x, s, i, off)), acc)
def Rc.go(n: Nat, +c: Rctx, +h: String, +x: Bool, +s: ElfSection, +i: U32, +off: U32,
          +acc: List<&2, Reloc>) -> List<&2, Reloc>:
  match n:
    case 0n: List.reverse(&2, Reloc, acc)
    case Succ{q}: Rc.go(q, c, h, x, s, U32.add(i, 1), off, Rc.step(c, h, x, s, i, off, acc))
def Rc.skip(s: ElfSection) -> Bool:
  Rel.skip_ehframe(List.append(&2, ElfSection, Sec.one_sec(s), Nil{}))
def Rc.trgt_off(+c: Rctx, +s: ElfSection, +rela: Bool) -> U32:
  Rc.base_off(c, Rel.trgt(ElfSection.name(s), rela))
def Rc.of_rels(+c: Rctx, +h: String, +x: Bool, +s: ElfSection, +rela: Bool,
               +acc: List<&2, Reloc>) -> List<&2, Reloc>:
  Rc.go(U32.to_nat(Rc.n(s)), c, h, x, s, 0, Rc.trgt_off(c, s, rela), acc)
def Rc.walk_one(+c: Rctx, +h: String, +x: Bool, +s: ElfSection, +rela: Bool,
                +acc: List<&2, Reloc>) -> List<&2, Reloc>:
  Bool.pick(List<&2, Reloc>, Rc.skip(s), Rc.of_rels(c, h, x, s, rela, acc), acc)
# elf.py:42's `for sh, trgt_sh_name, c_rels in rel + rela` -- REL FIRST, THEN
def Rc.of_sec(+c: Rctx, +h: String, +x: Bool, +s: ElfSection, +rela: Bool,
              +acc: List<&2, Reloc>) -> List<&2, Reloc>:
  Bool.pick(List<&2, Reloc>, Sec.pick_rel(s, rela), Rc.walk_one(c, h, x, s, rela, acc), acc)
def Rc.walk.go(+c: Rctx, +h: String, +x: Bool, xs: List<&2, ElfSection>, +rela: Bool,
               +acc: List<&2, Reloc>) -> List<&2, Reloc>:
  match xs:
    case Nil{}: List.reverse(&2, Reloc, acc)
    case +s <> t: Rc.walk.go(c, h, x, t, rela, Rc.of_sec(c, h, x, s, rela, acc))
def Rc.walk.rela(+c: Rctx, +h: String, +x: Bool, +xs: List<&2, ElfSection>) -> List<&2, Reloc>:
  Rc.walk.go(c, h, x, xs, True{}, Nil{})
def Rc.walk(+c: Rctx, +h: String, +x: Bool, +xs: List<&2, ElfSection>) -> List<&2, Reloc>:
  List.append(&2, Reloc, Rc.walk.rela(c, h, x, xs),
              Rc.walk.go(c, h, x, xs, False{}, Nil{}))

# elf_loader, elf.py:15-50. THE RETURN VALUE.

def elf_loader_img(+h: String, +e: Ehdr, +x: Bool, force: U32) -> Built:
  Built.of_blob(h, e, x, force)
def elf_loader_ctx(+h: String, +b: Built, +e: Ehdr, +x: Bool,
                   +libs: List<&2, Link>) -> Rctx:
  Rctx.of(Built.secs(b), shstrtab(h, e, x), libs)
def elf_loader_relocs(+c: Rctx, +h: String, +x: Bool) -> List<&2, Reloc>:
  Rc.walk(c, h, x, Rctx.secs(c))
def ElfImage.of(+i: Img, s: List<&2, ElfSection>, r: List<&2, Reloc>) -> ElfImage:
  ElfImage{Img.len(i), Img.body(i), s, r}
def elf_loader(+h: String, +e: Ehdr, +x: Bool, +force: U32,
               +libs: List<&2, Link>) -> ElfImage:
  ElfImage.of(Built.img(elf_loader_img(h, e, x, force)),
              Built.secs(elf_loader_img(h, e, x, force)),
              elf_loader_relocs(elf_loader_ctx(h, elf_loader_img(h, e, x, force), e, x, libs), h, x))
def elf_image_len(+e: ElfImage) -> U32:
  match e:
    case ElfImage{img_bytes, img_body, img_sections, img_relocs}: img_bytes
def elf_image_body(+e: ElfImage) -> String:
  match e:
    case ElfImage{img_bytes, img_body, img_sections, img_relocs}: img_body
def elf_image_secs(+e: ElfImage) -> List<&2, ElfSection>:
  match e:
    case ElfImage{img_bytes, img_body, img_sections, img_relocs}: img_sections
def elf_image_relocs(+e: ElfImage) -> List<&2, Reloc>:
  match e:
    case ElfImage{img_bytes, img_body, img_sections, img_relocs}: img_relocs

type Sdiff is Data:
  Sdiff{sd_neg: Bool, sd_mag: U32}
def Sdiff.of(+x: U32, +y: U32) -> Sdiff:
  Bool.pick(Sdiff, U32.is_lt(x, y), Sdiff{True{}, U32.sub(y, x)}, Sdiff{False{}, U32.sub(x, y)})
def Sdiff.neg(+d: Sdiff) -> Bool:
  match d:
    case Sdiff{sd_neg, sd_mag}: sd_neg
def Sdiff.mag(+d: Sdiff) -> U32:
  match d:
    case Sdiff{sd_neg, sd_mag}: sd_mag
def Sdiff.i2u32(+d: Sdiff) -> U32: H.i2u(Sdiff.neg(d), 32n, Sdiff.mag(d))
# `-2**31 <= v < 2**31` (elf.py:62). NOT `<= 2**31`: 2**31 itself does not fit and
def Sdiff.rel32_in(+d: Sdiff) -> Bool:
  Bool.or(Bool.not(Sdiff.neg(d)), U32.is_lt(Sdiff.mag(d), 2147483648))
# `-(2**25) <= v <= (2**25 - 1) * 4` (elf.py:77). TWO DIFFERENT BOUNDS, one per
def Sdiff.call26_in(+d: Sdiff) -> Bool:
  Bool.pick(Bool, Sdiff.neg(d), U32.is_le(Sdiff.mag(d), 33554432), U32.is_le(Sdiff.mag(d), 134217724))
def Reloc.adr_hi(rel_pg: U32) -> U32: U32.shln(H.getbits(rel_pg, 12n, 13n), 29n)
def Reloc.adr_lo(rel_pg: U32) -> U32: U32.shln(H.getbits(rel_pg, 14n, 32n), 5n)
# `(tgt & ~0xFFF) - (ploc & ~0xFFF)` -- elf.py:69's `rel_pg`, a SIGNED difference
def Reloc.rel_pg(+tgt: U32, +ploc: U32) -> U32: Sdiff.mag(Sdiff.of(U32.and(tgt, 4294963200), U32.and(ploc, 4294963200)))
def Reloc.page_mask(v: U32) -> U32: U32.and(v, 4294963200)
def Reloc.call26_getbits(v: U32) -> U32: H.getbits(v, 2n, 27n)
# differing by ONE and by the WIDTH, and elf.py:71-75 differs in both, so the
def Reloc.lo12(+tgt: U32, start: Nat, end: Nat) -> U32:
  U32.shln(H.getbits(tgt, start, end), 10n)

# relocate, elf.py:56-81. THE TEN ARMS.

type Rloc is Data:
  Rloc{rl_word: U32, rl_pad: String}
def Rloc.of(w: U32, p: String) -> Rloc: Rloc{w, p}
def Rloc.same(w: U32) -> Rloc: Rloc.of(w, "")
def Rloc.word(+r: Rloc) -> U32:
  match r:
    case Rloc{rl_word, rl_pad}: rl_word
def Rloc.pad(+r: Rloc) -> String:
  match r:
    case Rloc{rl_word, rl_pad}: rl_pad

# elf.py:60, R_X86_64_PC32: `i2u(32, tgt-ploc)`. NO `base` -- PC32 is
def Reloc.a_pc32(+ploc: U32, +tgt: U32) -> Rloc:
  Rloc.same(Sdiff.i2u32(Sdiff.of(tgt, ploc)))
# elf.py:62, the IN-RANGE arm of PLT32: `i2u(32, tgt-ploc-base)`. THE BASE IS
def Reloc.plt32_d(+base: U32, +ploc: U32, +tgt: U32) -> Sdiff:
  Sdiff.of(U32.sub(tgt, ploc), base)
def Reloc.a_plt32(+base: U32, +ploc: U32, +tgt: U32) -> Rloc:
  Bool.pick(Rloc, Sdiff.rel32_in(Reloc.plt32_d(base, ploc, tgt)),
            Rloc.same(Sdiff.i2u32(Reloc.plt32_d(base, ploc, tgt))), Rloc.of(0, ""))
# elf.py:64-65, the OUT-OF-RANGE arm: append `struct.pack("<HIQ", 0x25FF, 0,
def Reloc.a_plt32_tramp(+tgt: U32, addend: U32) -> String: Tramp.x86(U32.sub(tgt, addend))
# elf.py:68-70, R_AARCH64_ADR_PREL_PG_HI21:
def Reloc.a_adr(instr: U32, +ploc: U32, +tgt: U32) -> Rloc:
  Rloc.same(U32.or(instr, U32.or(Reloc.adr_hi(Reloc.rel_pg(tgt, ploc)),
                                 Reloc.adr_lo(Reloc.rel_pg(tgt, ploc)))))
# elf.py:71-75, the five lo12 arms: `instr | getbits(tgt, s, 11) << 10` for
def Reloc.a_lo12(instr: U32, +tgt: U32, start: Nat, end: Nat) -> Rloc:
  Rloc.same(U32.or(instr, Reloc.lo12(tgt, start, end)))
# elf.py:76-77, R_AARCH64_CALL26 IN RANGE:
def Reloc.call26_d(+base: U32, +ploc: U32, +tgt: U32) -> Sdiff:
  Sdiff.of(U32.sub(tgt, ploc), base)
def Reloc.a_call26(instr: U32, +base: U32, +ploc: U32, +tgt: U32) -> Rloc:
  Rloc.same(U32.or(instr, Reloc.call26_getbits(Sdiff.mag(Reloc.call26_d(base, ploc, tgt)))))
# elf.py:79-80, CALL26 OUT OF RANGE: append `struct.pack("<IIQ", 0x58000051,
def Reloc.a_call26_tramp(tgt: U32) -> String: Tramp.arm(tgt)

# jit_loader, elf.py:52-86. THE RELOCATION FOLD.

def Jit.ploc(+r: Reloc) -> U32: W64.as_idx(Reloc.r_at(r))
def Jit.tgt(+r: Reloc) -> U32: U32.add(W64.as_idx(Reloc.r_tgt(r)), W64.as_idx(Reloc.r_addend(r)))
def Jit.addend(+r: Reloc) -> U32: W64.as_idx(Reloc.r_addend(r))
# THE INSTRUCTION AS IT STANDS IN THE IMAGE, before the patch.
def Jit.instr(+i: Img, ploc: U32) -> U32: Blob.unpack4(Img.body(i), ploc)
def Jit.pack(w: U32) -> String: Hex.pair(w)

def Reloc.a_plt32_far_pair(+j: Img, ploc: U32, addend: U32) -> Rloc:
  Rloc.of(Sdiff.i2u32(Sdiff.of(Tramp.x86_ret(Img.len(j), addend, ploc), 0)), Tramp.x86(0))
def Reloc.a_call26_far_pair(+j: Img, instr: U32, ploc: U32) -> Rloc:
  Rloc.of(U32.or(instr, Reloc.call26_getbits(Tramp.arm_ret(Img.len(j), ploc))),
          Tramp.arm(0))
def Jit.arm.pl32(i: Img, +base: U32, +ploc: U32, +tgt: U32, +addend: U32) -> Rloc:
  Bool.pick(Rloc, Sdiff.rel32_in(Sdiff.of(U32.sub(tgt, ploc), base)),
            Reloc.a_plt32(base, ploc, tgt),
            Reloc.a_plt32_far_pair(Img.append(i, Reloc.a_plt32_tramp(tgt, addend)), ploc, addend))
def Jit.arm.call26(i: Img, +instr: U32, +base: U32, +ploc: U32, +tgt: U32) -> Rloc:
  Bool.pick(Rloc, Sdiff.call26_in(Sdiff.of(U32.sub(tgt, ploc), base)),
            Reloc.a_call26(instr, base, ploc, tgt),
            Reloc.a_call26_far_pair(Img.append(i, Reloc.a_call26_tramp(tgt)), instr, ploc))
def Jit.relocate8(+i: Img, +base: U32, +r: Reloc) -> Rloc:
  Bool.pick(Rloc, U32.is_eq(Reloc.r_type(r), R_AARCH64_LDST128_ABS_LO12_NC()),
            Reloc.a_lo12(Jit.instr(i, Jit.ploc(r)), Jit.tgt(r), 4n, 11n),
            Jit.arm.call26(i, Jit.instr(i, Jit.ploc(r)), base, Jit.ploc(r), Jit.tgt(r)))

def Jit.relocate7(+i: Img, +base: U32, +r: Reloc) -> Rloc:
  Bool.pick(Rloc, U32.is_eq(Reloc.r_type(r), R_AARCH64_LDST64_ABS_LO12_NC()),
            Reloc.a_lo12(Jit.instr(i, Jit.ploc(r)), Jit.tgt(r), 3n, 11n),
            Jit.relocate8(i, base, r))

def Jit.relocate6(+i: Img, +base: U32, +r: Reloc) -> Rloc:
  Bool.pick(Rloc, U32.is_eq(Reloc.r_type(r), R_AARCH64_LDST32_ABS_LO12_NC()),
            Reloc.a_lo12(Jit.instr(i, Jit.ploc(r)), Jit.tgt(r), 2n, 11n),
            Jit.relocate7(i, base, r))

def Jit.relocate5(+i: Img, +base: U32, +r: Reloc) -> Rloc:
  Bool.pick(Rloc, U32.is_eq(Reloc.r_type(r), R_AARCH64_LDST16_ABS_LO12_NC()),
            Reloc.a_lo12(Jit.instr(i, Jit.ploc(r)), Jit.tgt(r), 1n, 11n),
            Jit.relocate6(i, base, r))

def Jit.relocate4(+i: Img, +base: U32, +r: Reloc) -> Rloc:
  Bool.pick(Rloc, U32.is_eq(Reloc.r_type(r), R_AARCH64_ADD_ABS_LO12_NC()),
            Reloc.a_lo12(Jit.instr(i, Jit.ploc(r)), Jit.tgt(r), 0n, 11n),
            Jit.relocate5(i, base, r))

def Jit.relocate3(+i: Img, +base: U32, +r: Reloc) -> Rloc:
  Bool.pick(Rloc, U32.is_eq(Reloc.r_type(r), R_AARCH64_ADR_PREL_PG_HI21()),
            Reloc.a_adr(Jit.instr(i, Jit.ploc(r)), Jit.ploc(r), Jit.tgt(r)),
            Jit.relocate4(i, base, r))

def Jit.relocate2(+i: Img, +base: U32, +r: Reloc) -> Rloc:
  Bool.pick(Rloc, U32.is_eq(Reloc.r_type(r), R_X86_64_PLT32()),
            Jit.arm.pl32(i, base, Jit.ploc(r), Jit.tgt(r), Jit.addend(r)),
            Jit.relocate3(i, base, r))

def Jit.relocate(+i: Img, +base: U32, +r: Reloc) -> Rloc:
  Bool.pick(Rloc, U32.is_eq(Reloc.r_type(r), R_X86_64_PC32()),
            Reloc.a_pc32(Jit.ploc(r), Jit.tgt(r)),
            Jit.relocate2(i, base, r))

def Jit.step(+i: Img, +base: U32, +r: Reloc) -> Img:
  Img.write_at(Img.append(i, Rloc.pad(Jit.relocate(i, base, r))), Jit.ploc(r),
               Jit.pack(Rloc.word(Jit.relocate(i, base, r))))
def Jit.go(fuel: List<&2, Reloc>, +i: Img, +base: U32) -> Img:
  match fuel:
    case Nil{}: i
    case +h <> t: Jit.go(t, Jit.step(i, base, h), base)
def jit_loader_img(+e: ElfImage) -> Img: Img.of(elf_image_len(e), elf_image_body(e))
def jit_loader(+e: ElfImage, +base: U32) -> Img:
  Jit.go(elf_image_relocs(e), jit_loader_img(e), base)


def row(nm: String, v: String) -> IO(Unit): IO.print(String.concat([nm, "=", v]))
def urow(nm: String, v: U32) -> IO(Unit): row(nm, U32.show(v))
def b01(v: Bool) -> U32: Bool.to_u32(v)
def Sec.nm.go(xs: List<&2, ElfSection>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: Sec.nm.go(t, List.append(&2, String, acc, [ElfSection.name(h)]))
def Sec.names(+xs: List<&2, ElfSection>) -> String:
  String.join(Sec.nm.go(xs, Nil{}), ",")

# THE Shdr FIELD ROWS, in INDEX ORDER, each all ten fields at its spec offset.
def Sec.hd.go(xs: List<&2, ElfSection>, +x: Bool,
             +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: Sec.hd.go(t, x, List.append(&2, String, acc,
      [Shdr.at_text(ElfSection.header(h), x)]))
def Sec.hd_text(+xs: List<&2, ElfSection>, +x: Bool) -> String:
  String.join(Sec.hd.go(xs, x, Nil{}), ";")

def Sec.col.go(f: List<&2, ElfSection>, +acc: List<&2, U32>) -> List<&2, U32>:
  match f:
    case Nil{}: acc
    case +h <> t: Sec.col.go(t, List.append(&2, U32, acc, [Shdr.name(ElfSection.header(h))]))
def Sec.col.name(+xs: List<&2, ElfSection>) -> String: justr(Sec.col.go(xs, Nil{}))
def Sec.col.typ.go(f: List<&2, ElfSection>, +acc: List<&2, U32>) -> List<&2, U32>:
  match f:
    case Nil{}: acc
    case +h <> t: Sec.col.typ.go(t, List.append(&2, U32, acc, [Shdr.type(ElfSection.header(h))]))
def Sec.col.typ(+xs: List<&2, ElfSection>) -> String: justr(Sec.col.typ.go(xs, Nil{}))
def Sec.colw.flags(+w: Wc, +s: Shdr) -> String: W64.text(Shdr.flags(s))
def Sec.col.flags_w.go(f: List<&2, ElfSection>, +acc: List<&2, String>) -> List<&2, String>:
  match f:
    case Nil{}: acc
    case +h <> t: Sec.col.flags_w.go(t, List.append(&2, String, acc,
      [W64.text(Shdr.flags(ElfSection.header(h)))]))
def Sec.col.flags(+xs: List<&2, ElfSection>) -> String:
  String.join(Sec.col.flags_w.go(xs, Nil{}), ",")
def Sec.col.link.go(f: List<&2, ElfSection>, +acc: List<&2, U32>) -> List<&2, U32>:
  match f:
    case Nil{}: acc
    case +h <> t: Sec.col.link.go(t, List.append(&2, U32, acc, [Shdr.link(ElfSection.header(h))]))
def Sec.col.link(+xs: List<&2, ElfSection>) -> String: justr(Sec.col.link.go(xs, Nil{}))
def Sec.col.info.go(f: List<&2, ElfSection>, +acc: List<&2, U32>) -> List<&2, U32>:
  match f:
    case Nil{}: acc
    case +h <> t: Sec.col.info.go(t, List.append(&2, U32, acc, [Shdr.info(ElfSection.header(h))]))
def Sec.col.info(+xs: List<&2, ElfSection>) -> String: justr(Sec.col.info.go(xs, Nil{}))

type Wc is Data:
  Wc{wc: U32}
def Wc.of(k: U32) -> Wc: Wc{k}
def Wc.k(+w: Wc) -> U32:
  match w:
    case Wc{wc}: wc
def Wc.text(+w: Wc, +s: Shdr) -> String:
  Bool.pick(String, U32.is_eq(Wc.k(w), 0), W64.text(Shdr.addr(s)),
    Bool.pick(String, U32.is_eq(Wc.k(w), 1), W64.text(Shdr.offset(s)),
      Bool.pick(String, U32.is_eq(Wc.k(w), 2), W64.text(Shdr.size_(s)),
        W64.text(Shdr.entsize(s)))))
def Sec.colw.one(+s: Shdr, +w: Wc) -> String: Wc.text(w, s)
def Sec.colw.go(f: List<&2, ElfSection>, +w: Wc,
                +acc: List<&2, String>) -> List<&2, String>:
  match f:
    case Nil{}: acc
    case +h <> t: Sec.colw.go(t, w, List.append(&2, String, acc,
      [Sec.colw.one(ElfSection.header(h), w)]))
def Sec.col.addr(+xs: List<&2, ElfSection>) -> String:
  String.join(Sec.colw.go(xs, Wc.of(0), Nil{}), ",")
def Sec.col.off(+xs: List<&2, ElfSection>) -> String:
  String.join(Sec.colw.go(xs, Wc.of(1), Nil{}), ",")
def Sec.col.size(+xs: List<&2, ElfSection>) -> String:
  String.join(Sec.colw.go(xs, Wc.of(2), Nil{}), ",")
def Sec.col.ent(+xs: List<&2, ElfSection>) -> String:
  String.join(Sec.colw.go(xs, Wc.of(3), Nil{}), ",")

def Sec.content_len(+s: ElfSection) -> U32: U32.div(Blob.hexlen(ElfSection.content(s)), 2)
def Sec.len.go(f: List<&2, ElfSection>, +acc: List<&2, U32>) -> List<&2, U32>:
  match f:
    case Nil{}: acc
    case +h <> t: Sec.len.go(t, List.append(&2, U32, acc, [Sec.content_len(h)]))
def Sec.lens(+xs: List<&2, ElfSection>) -> String: justr(Sec.len.go(xs, Nil{}))
def Sec.content_hex(+s: ElfSection) -> String: String.take(ElfSection.content(s), 16n)

def Str.nm.go(xs: List<&2, Shdr>, +sstr: String, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +k <> t: Str.nm.go(t, sstr, List.append(&2, String, acc, [Str.tab(sstr, 0, Shdr.name(k))]))
def Str.names(+xs: List<&2, Shdr>, +sstr: String) -> String:
  String.join(Str.nm.go(xs, sstr, Nil{}), ",")


def W64s.go(xs: List<&2, W64>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: W64s.go(t, List.append(&2, String, acc, [W64.text(h)]))
def jw64(+xs: List<&2, W64>) -> String: String.join(W64s.go(xs, Nil{}), ",")
def W64.one(w: W64) -> List<&2, W64>: [w]
# addend are bare. elf.py:48's order, and a COUNT cannot see a transposed pair.
def Rlocs.one(+r: Reloc) -> String:
  String.concat([W64.text(Reloc.r_at(r)), ":", W64.text(Reloc.r_tgt(r)), ":",
                 U32.show(Reloc.r_type(r)), ":", U32.show(W64.as_idx(Reloc.r_addend(r))), ""])
def Rlocs.go(xs: List<&2, Reloc>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: Rlocs.go(t, List.append(&2, String, acc, [Rlocs.one(h)]))
def jrl(+xs: List<&2, Reloc>) -> String: String.join(Rlocs.go(xs, Nil{}), ",")
def Rlocs.at.go(xs: List<&2, Reloc>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: Rlocs.at.go(t, List.append(&2, String, acc, [W64.text(Reloc.r_at(h))]))
def jrl_at(+xs: List<&2, Reloc>) -> String: String.join(Rlocs.at.go(xs, Nil{}), ",")
def Rlocs.tg.go(xs: List<&2, Reloc>, +acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: Rlocs.tg.go(t, List.append(&2, String, acc, [W64.text(Reloc.r_tgt(h))]))
def jrl_tg(+xs: List<&2, Reloc>) -> String: String.join(Rlocs.tg.go(xs, Nil{}), ",")
def Rlocs.ty.go(xs: List<&2, Reloc>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case +h <> t: Rlocs.ty.go(t, List.append(&2, U32, acc, [Reloc.r_type(h)]))
def jrl_ty(+xs: List<&2, Reloc>) -> String: justr(Rlocs.ty.go(xs, Nil{}))
def Rlocs.ad.go(xs: List<&2, Reloc>, +acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case +h <> t: Rlocs.ad.go(t, List.append(&2, U32, acc, [W64.as_idx(Reloc.r_addend(h))]))
def jrl_ad(+xs: List<&2, Reloc>) -> String: justr(Rlocs.ad.go(xs, Nil{}))

def Img.head_n(+i: Img, n: U32) -> String:
  String.take(Img.body(i), U32.to_nat(U32.mul(n, 2)))
def Img.tail_n(+i: Img, n: U32) -> String:
  String.drop(Img.body(i), U32.to_nat(U32.mul(U32.sub(Img.len(i), n), 2)))
def Img.zeros(fuel: Nat, +h: String, +i: U32, +acc: U32) -> U32:
  match fuel:
    case 0n: acc
    case Succ{q}: Img.zeros(q, h, U32.add(i, 1), U32.add(acc, Bool.to_u32(U32.is_zero(Blob.u8(h, i)))))
def Img.nonzero(+i: Img) -> U32:
  U32.sub(Img.len(i), Img.zeros(Blob.fuel(Img.body(i)), Img.body(i), 0, 0))
# /usr/lib/libm.dylib -- exports 5 of the 10 probed names
def LIBS_M_SYM0() -> String: "sin"
def LIBS_M_SYM1() -> String: "cos"
def LIBS_M_SYM2() -> String: "sqrt"
def LIBS_M_SYM3() -> String: "malloc"
def LIBS_M_SYM4() -> String: "memcpy"
def LIBS_M() -> Link:
  Link.of("libm", [LIBS_M_SYM0(), LIBS_M_SYM1(), LIBS_M_SYM2(), LIBS_M_SYM3(), LIBS_M_SYM4()])

# /usr/lib/libSystem.dylib -- exports 5 of the 10 probed names
def LIBS_RT_SYM0() -> String: "sin"
def LIBS_RT_SYM1() -> String: "cos"
def LIBS_RT_SYM2() -> String: "sqrt"
def LIBS_RT_SYM3() -> String: "malloc"
def LIBS_RT_SYM4() -> String: "memcpy"
def LIBS_RT() -> Link:
  Link.of("rt", [LIBS_RT_SYM0(), LIBS_RT_SYM1(), LIBS_RT_SYM2(), LIBS_RT_SYM3(), LIBS_RT_SYM4()])

# /usr/lib/libobjc.dylib -- exports 7 of the 10 probed names
def LIBS_OBJC_SYM0() -> String: "sel_registerName"
def LIBS_OBJC_SYM1() -> String: "objc_msgSend"
def LIBS_OBJC_SYM2() -> String: "sin"
def LIBS_OBJC_SYM3() -> String: "cos"
def LIBS_OBJC_SYM4() -> String: "sqrt"
def LIBS_OBJC_SYM5() -> String: "malloc"
def LIBS_OBJC_SYM6() -> String: "memcpy"
def LIBS_OBJC() -> Link:
  Link.of("objc", [LIBS_OBJC_SYM0(), LIBS_OBJC_SYM1(), LIBS_OBJC_SYM2(), LIBS_OBJC_SYM3(), LIBS_OBJC_SYM4(), LIBS_OBJC_SYM5(), LIBS_OBJC_SYM6()])

def LIBS_STUB_SYM0() -> String: "sin"
def LIBS_STUB_SYM1() -> String: "cos"
def LIBS_STUB_SYM2() -> String: "sqrt"
def LIBS_STUB_SYM3() -> String: "malloc"
def LIBS_STUB_SYM4() -> String: "memcpy"
def LIBS_STUB_SYM5() -> String: "ext_fn"
def LIBS_STUB_SYM6() -> String: "ext_data"
def LIBS_STUB() -> Link:
  Link.of("stub", [LIBS_STUB_SYM0(), LIBS_STUB_SYM1(), LIBS_STUB_SYM2(), LIBS_STUB_SYM3(), LIBS_STUB_SYM4(), LIBS_STUB_SYM5(), LIBS_STUB_SYM6()])

# THE TWO LIBRARY LISTS. `ops_cpu.py:19/21` builds the PAIR and cannot
def ALL_LIBS() -> List<&2, Link>: [LIBS_M(), LIBS_RT(), LIBS_OBJC(), LIBS_STUB()]
def CPU_PAIR() -> List<&2, Link>: [LIBS_M(), LIBS_RT()]
def CPU_TRIO() -> List<&2, Link>: [LIBS_M(), LIBS_RT(), LIBS_OBJC()]
# e64.o -- 2120 bytes, ELF64 x86-64,  12 sections, SHT_RELA
def B_E64_O() -> String:
  String.concat([
    "7f454c4602010100000000000000000001003e000100000000000000000000000000000000000000880400000000000000000000400000",
    "00000040000f000100554156534883ec2085ff7e7089fb31ed660f57db4c8d3500000000660f57d2f20f1144240866662e0f1f84000000",
    "0000f20f115c241089e883e003f2410f100cc6f20f59c8f20f58cbf20f58d1f20f1154241889efe800000000f20f105c2410f20f105424",
    "18f20f10442408f20f581d00000000ffc539eb75b6eb04660f57d2488b05000000000f57c0f20f2a00f20f58c24883c4205b415e5dc30f",
    "1f440000488b0d00000000488b05000000008b000301c30000000000000000000000f03f07000000000000000000000000000000000000",
    "000000f83f00000000000004400000000000000c40000000000000124068656c6c6f20656c6600004170706c6520636c616e6720766572",
    "73696f6e2032312e302e302028636c616e672d323130302e312e312e313031290000000000001400000000000000017a5200017810011b",
    "0c0708900100002c0000001c000000000000009b00000000410e10420e18410e20440e4083048e038602028e0e20410e18420e10410e08",
    "140000004c000000000000001300000000000000000000000000000000000000000000000000000000000000000000005d0000000400f1",
    "ff00000000000000000000000000000000000000000300020000000000000000000000000000000000b600000000000400000000000000",
    "00000000000000000000280000000100070000000000000000002000000000000000000000000300080000000000000000000000000000",
    "000000150000001200020000000000000000009b0000000000000021000000100000000000000000000000000000000000000078000000",
    "10000000000000000000000000000000000000001c00000012000200a00000000000000013000000000000007200000011000500000000",
    "000000000004000000000000003c000000110005000800000000000000080000000000000017000000000000000200000004000000fcff",
    "ffffffffffff56000000000000000400000007000000fcffffffffffffff70000000000000000200000003000000fcffffffffffffff83",
    "000000000000002a00000008000000fcffffffffffffffa3000000000000002a0000000a000000fcffffffffffffffaa00000000000000",
    "2a00000008000000fcffffffffffffff080000000000000001000000050000000000000000000000200000000000000002000000020000",
    "00000000000000000050000000000000000200000002000000a000000000000000002e72656c612e74657874002e636f6d6d656e740068",
    "656c7065720062756d70006578745f666e0074626c002e6e6f74652e474e552d737461636b006d7367002e6c6c766d5f61646472736967",
    "002e72656c612e65685f6672616d650065322e63002e737472746162002e73796d746162006764617461006578745f64617461002e7265",
    "6c612e64617461002e726f646174612e63737438002e726f646174612e6373743332002e726f646174612e737472312e31002e4c435049",
    "305f3000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "0000000000000000000000000000620000000300000000000000000000000000000000000000c803000000000000bf0000000000000000",
    "00000000000000010000000000000000000000000000000600000001000000060000000000000000000000000000004000000000000000",
    "b3000000000000000000000000000000100000000000000000000000000000000100000004000000400000000000000000000000000000",
    "00f00200000000000090000000000000000e00000002000000080000000000000018000000000000008c00000001000000120000000000",
    "00000000000000000000f80000000000000008000000000000000000000000000000080000000000000008000000000000008600000001",
    "00000003000000000000000000000000000000000100000000000010000000000000000000000000000000080000000000000000000000",
    "00000000810000000400000040000000000000000000000000000000800300000000000018000000000000000e00000005000000080000",
    "00000000001800000000000000990000000100000012000000000000000000000000000000100100000000000020000000000000000000",
    "00000000000010000000000000002000000000000000a7000000010000003200000000000000000000000000000030010000000000000a",
    "000000000000000000000000000000010000000000000001000000000000000c0000000100000030000000000000000000000000000000",
    "3a0100000000000031000000000000000000000000000000010000000000000001000000000000002c0000000100000000000000000000",
    "0000000000000000006b010000000000000000000000000000000000000000000001000000000000000000000000000000530000000100",
    "00700200000000000000000000000000000070010000000000006000000000000000000000000000000008000000000000000000000000",
    "0000004e0000000400000040000000000000000000000000000000980300000000000030000000000000000e0000000b00000008000000",
    "00000000180000000000000040000000034cff6f00000080000000000000000000000000c80300000000000000000000000000000e0000",
    "0000000000010000000000000000000000000000006a0000000200000000000000000000000000000000000000d0010000000000002001",
    "000000000000010000000600000008000000000000001800000000000000",
    ""])

# ea64.o -- 2272 bytes, ELF64 aarch64,  11 sections, SHT_RELA
def B_EA64_O() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000600500000000000000000000400000",
    "00000040000e000100eb2bbb6de923016dfd7b02a9f51b00f9f44f04a9fd8300911f0400718b0200540840601e0ae4002ff303002a09e4",
    "002f0b106e1ef4031f2a15000090b502009188060012e003142aa05a68fc0029401f2929601e000000944a296b1e940600117f02146be1",
    "feff540200001409e4002f08000090080140f9080140b90001621e2029601ef44f44a9f51b40f9fd7b42a9e923416deb2bc56cc0035fd6",
    "0800009009000090080140f9290140f9080140b9290140b92001080bc0035fd60000000007000000000000000000000000000000000000",
    "000000f83f00000000000004400000000000000c40000000000000124068656c6c6f20656c6600004170706c6520636c616e6720766572",
    "73696f6e2032312e302e302028636c616e672d323130302e312e312e313031290000000000001000000000000000017a5200017c1e011b",
    "0c1f004000000018000000000000009c00000000440e50540c1d309302940495089e0a9d0c05480e054910054a12054b14026c0c1f5054",
    "0e00d3d4d5dedd06480649064a064b00140000005c00000000000000200000000000000000000000000000000000000000000000000000",
    "000000000000000000630000000400f1ff0000000000000000000000000000000000000000030002000000000000000000000000000000",
    "00000100000000000200000000000000000000000000000000002b00000001000600000000000000000020000000000000006000000000",
    "00040000000000000000000000000000000000000000000300060000000000000000000000000000000000600000000000060000000000",
    "00000000000000000000000000000000030007000000000000000000000000000000000060000000000007000000000000000000000000",
    "00000000006000000000000800000000000000000000000000000000006000000000000a00000000000000000000000000000000001800",
    "00001200020000000000000000009c000000000000002400000010000000000000000000000000000000000000007e0000001000000000",
    "0000000000000000000000000000001f000000120002009c00000000000000200000000000000078000000110004000000000000000000",
    "04000000000000003f00000011000400080000000000000008000000000000003800000000000000130100000600000000000000000000",
    "003c000000000000001501000006000000000000000000000054000000000000001b0100000d0000000000000000000000700000000000",
    "0000370100000e00000000000000000000007400000000000000380100000e00000000000000000000009c000000000000003701000010",
    "0000000000000000000000a000000000000000370100000e0000000000000000000000a400000000000000380100001000000000000000",
    "00000000a800000000000000380100000e00000000000000000000000800000000000000010100000800000000000000000000001c0000",
    "000000000005010000020000000000000000000000600000000000000005010000020000009c00000000000000002478002e72656c612e",
    "74657874002e636f6d6d656e740068656c7065720062756d70006578745f666e0074626c002e6e6f74652e474e552d737461636b006d73",
    "67002e6c6c766d5f61646472736967002e72656c612e65685f6672616d650024640065322e63002e737472746162002e73796d74616200",
    "6764617461006578745f64617461002e72656c612e64617461002e726f646174612e6373743332002e726f646174612e737472312e3100",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000680000000300000000000000000000000000000000000000b004000000000000af000000000000000000000000",
    "000000010000000000000000000000000000000900000001000000060000000000000000000000000000004000000000000000bc000000",
    "00000000000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000900300",
    "0000000000d8000000000000000d00000002000000080000000000000018000000000000008c0000000100000003000000000000000000",
    "00000000000000010000000000001000000000000000000000000000000008000000000000000000000000000000870000000400000040",
    "000000000000000000000000000000680400000000000018000000000000000d0000000400000008000000000000001800000000000000",
    "92000000010000001200000000000000000000000000000010010000000000002000000000000000000000000000000008000000000000",
    "002000000000000000a0000000010000003200000000000000000000000000000030010000000000000a00000000000000000000000000",
    "0000010000000000000001000000000000000f00000001000000300000000000000000000000000000003a010000000000003100000000",
    "0000000000000000000000010000000000000001000000000000002f00000001000000000000000000000000000000000000006b010000",
    "00000000000000000000000000000000000000000100000000000000000000000000000056000000010000000200000000000000000000",
    "00000000007001000000000000700000000000000000000000000000000800000000000000000000000000000051000000040000004000",
    "0000000000000000000000000000800400000000000030000000000000000d0000000a0000000800000000000000180000000000000043",
    "000000034cff6f00000080000000000000000000000000b00400000000000000000000000000000d000000000000000100000000000000",
    "0000000000000000700000000200000000000000000000000000000000000000e001000000000000b001000000000000010000000c0000",
    "0008000000000000001800000000000000",
    ""])

# e32.o -- 1592 bytes, ELF32 i386,     12 sections, SHT_REL
def B_E32_O() -> String:
  String.concat([
    "7f454c4601010100000000000000000001000300010000000000000000000000e00300000000000034000000000028000f000100000000",
    "00000000000000000053575683ec30e8000000005b81c3030000008b74244885f67e6f31ff660f57d2f20f108300000000f20f11442410",
    "660f57c966666666662e0f1f840000000000f20f1154241889f883e003f20f1084c300000000f20f59442440f20f58c2f20f58c8f20f11",
    "4c2420893c24e8fcfffffff20f10542418f20f104c2420f20f585424104739fe75b9eb04660f57c98b83000000000f57c0f20f2a00f20f",
    "58c1f20f11442428dd44242883c4305e5f5bc390e8000000005881c0030000008b88000000008b80000000008b000301c3000000000000",
    "000000f03f0700000000000000000000000000f83f00000000000004400000000000000c40000000000000124068656c6c6f20656c6600",
    "004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e3130312900001400000000",
    "000000017a5200017c08011b0c040488010000340000001c00000000000000af00000000410e08410e0c410e10430e4086048703830245",
    "0e44410e40029f0e10410e0c410e08410e0400001400000054000000b00000001d00000000450e08410e04000000000000000000000000",
    "00000000005b00000000000000000000000400f1ff00000000000000000000000003000200c90000000000000000000000000004002700",
    "0000000000002000000001000700000000000000000000000000030008001400000000000000af00000012000200890000000000000000",
    "0000001000000020000000000000000000000010000000760000000000000000000000100000001b000000b00000001d00000012000200",
    "700000000000000004000000110005003b0000000400000004000000110005000e0000000a070000240000000903000050000000090400",
    "006c000000040800008f0000002b090000b80000000a070000be0000002b0b0000c40000002b0900000400000001050000200000000202",
    "00005800000002020000002e72656c2e74657874002e636f6d6d656e740068656c7065720062756d70006578745f666e0074626c002e6e",
    "6f74652e474e552d737461636b006d7367002e6c6c766d5f61646472736967002e72656c2e65685f6672616d650065322e63002e737472",
    "746162002e73796d746162006764617461006578745f64617461002e72656c2e64617461005f474c4f42414c5f4f46465345545f544142",
    "4c455f002e726f646174612e63737438002e726f646174612e6373743332002e726f646174612e737472312e31002e4c435049305f3000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000030000000000000000",
    "0000000c030000d2000000000000000000000001000000000000000500000001000000060000000000000040000000cd00000000000000",
    "00000000100000000000000001000000090000004000000000000000b4020000400000000e0000000200000004000000080000009f0000",
    "00010000001200000000000000100100000800000000000000000000000800000008000000830000000100000003000000000000001801",
    "000008000000000000000000000004000000000000007f000000090000004000000000000000f4020000080000000e0000000500000004",
    "00000008000000ac000000010000001200000000000000200100002000000000000000000000000800000020000000ba00000001000000",
    "3200000000000000400100000a000000000000000000000001000000010000000b0000000100000030000000000000004a010000310000",
    "00000000000000000001000000010000002b0000000100000000000000000000007b010000000000000000000000000000010000000000",
    "0000510000000100000002000000000000007c01000068000000000000000000000004000000000000004d000000090000004000000000",
    "000000fc020000100000000e0000000b00000004000000080000003f000000034cff6f00000080000000000c030000000000000e000000",
    "00000000010000000000000068000000020000000000000000000000e4010000d000000001000000060000000400000010000000",
    ""])

# n64.o -- 2120 bytes, ELF64 x86-64,  15 sections, .rodata/.data/msg
def B_N64_O() -> String:
  String.concat([
    "7f454c4602010100000000000000000001003e000100000000000000000000000000000000000000880400000000000000000000400000",
    "00000040000f000100554156534883ec2085ff7e7089fb31ed660f57db4c8d3500000000660f57d2f20f1144240866662e0f1f84000000",
    "0000f20f115c241089e883e003f2410f100cc6f20f59c8f20f58cbf20f58d1f20f1154241889efe800000000f20f105c2410f20f105424",
    "18f20f10442408f20f581d00000000ffc539eb75b6eb04660f57d2488b05000000000f57c0f20f2a00f20f58c24883c4205b415e5dc30f",
    "1f440000488b05000000008b00030500000000c3000000000000f03f070000000000000000000000000000000000000000000000000000",
    "000000f83f00000000000004400000000000000c40000000000000124068656c6c6f20656c6600004170706c6520636c616e6720766572",
    "73696f6e2032312e302e302028636c616e672d323130302e312e312e313031290000000000001400000000000000017a5200017810011b",
    "0c0708900100002c0000001c000000000000009b00000000410e10420e18410e20440e4083048e038602028e0e20410e18420e10410e08",
    "140000004c000000000000001000000000000000000000000000000000000000000000000000000000000000000000005d0000000400f1",
    "ff00000000000000000000000000000000000000000300020000000000000000000000000000000000b600000000000400000000000000",
    "00000000000000000000280000000100070000000000000000002000000000000000000000000300080000000000000000000000000000",
    "000000150000001200020000000000000000009b0000000000000021000000100000000000000000000000000000000000000078000000",
    "10000000000000000000000000000000000000001c00000012000200a00000000000000010000000000000007200000011000500000000",
    "000000000004000000000000003c000000110005000800000000000000080000000000000017000000000000000200000004000000fcff",
    "ffffffffffff56000000000000000400000007000000fcffffffffffffff70000000000000000200000003000000fcffffffffffffff83",
    "000000000000002a00000008000000fcffffffffffffffa3000000000000002a00000008000000fcffffffffffffffab00000000000000",
    "020000000a000000fcffffffffffffff080000000000000001000000050000000000000000000000200000000000000002000000020000",
    "00000000000000000050000000000000000200000002000000a000000000000000002e72656c612e74657874002e636f6d6d656e740068",
    "656c7065720062756d70006578745f666e0074626c002e6e6f74652e474e552d737461636b006d7367002e6c6c766d5f61646472736967",
    "002e72656c612e65685f6672616d650065322e63002e737472746162002e73796d746162006764617461006578745f64617461002e7265",
    "6c612e64617461002e726f646174612e63737438002e726f646174612e6373743332002e726f646174612e737472312e31002e4c435049",
    "305f3000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "0000000000000000000000000000620000000300000000000000000000000000000000000000c803000000000000bf0000000000000000",
    "00000000000000010000000000000000000000000000000600000001000000060000000000000000000000000000004000000000000000",
    "b0000000000000000000000000000000100000000000000000000000000000000100000004000000400000000000000000000000000000",
    "00f00200000000000090000000000000000e00000002000000080000000000000018000000000000008c00000001000000120000000000",
    "00000000000000000000f00000000000000008000000000000000000000000000000080000000000000008000000000000008600000001",
    "00000003000000000000000000000000000000f80000000000000010000000000000000000000000000000080000000000000000000000",
    "00000000810000000400000040000000000000000000000000000000800300000000000018000000000000000e00000005000000080000",
    "00000000001800000000000000990000000100000012000000000000000000000000000000100100000000000020000000000000000000",
    "00000000000010000000000000002000000000000000a7000000010000003200000000000000000000000000000030010000000000000a",
    "000000000000000000000000000000010000000000000001000000000000000c0000000100000030000000000000000000000000000000",
    "3a0100000000000031000000000000000000000000000000010000000000000001000000000000002c0000000100000000000000000000",
    "0000000000000000006b010000000000000000000000000000000000000000000001000000000000000000000000000000530000000100",
    "00700200000000000000000000000000000070010000000000006000000000000000000000000000000008000000000000000000000000",
    "0000004e0000000400000040000000000000000000000000000000980300000000000030000000000000000e0000000b00000008000000",
    "00000000180000000000000040000000034cff6f00000080000000000000000000000000c80300000000000000000000000000000e0000",
    "0000000000010000000000000000000000000000006a0000000200000000000000000000000000000000000000d0010000000000002001",
    "000000000000010000000600000008000000000000001800000000000000",
    ""])

# na64.o -- 2264 bytes, ELF64 aarch64,  14 sections, 10 relocations
def B_NA64_O() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000580500000000000000000000400000",
    "00000040000e000100eb2bbb6de923016dfd7b02a9f51b00f9f44f04a9fd8300911f0400718b0200540840601e0ae4002ff303002a09e4",
    "002f0b106e1ef4031f2a15000090b502009188060012e003142aa05a68fc0029401f2929601e000000944a296b1e940600117f02146be1",
    "feff540200001409e4002f08000090080140f9080140b90001621e2029601ef44f44a9f51b40f9fd7b42a9e923416deb2bc56cc0035fd6",
    "0800009009000090080140f9290140b9080140b90001090bc0035fd607000000000000000000000000000000000000000000f83f000000",
    "00000004400000000000000c40000000000000124068656c6c6f20656c6600004170706c6520636c616e672076657273696f6e2032312e",
    "302e302028636c616e672d323130302e312e312e313031290000000000001000000000000000017a5200017c1e011b0c1f004000000018",
    "000000000000009c00000000440e50540c1d309302940495089e0a9d0c05480e054910054a12054b14026c0c1f50540e00d3d4d5dedd06",
    "480649064a064b00140000005c000000000000001c00000000000000000000000000000000000000000000000000000000000000000000",
    "00630000000400f1ff00000000000000000000000000000000000000000300020000000000000000000000000000000000010000000000",
    "0200000000000000000000000000000000002b000000010006000000000000000000200000000000000060000000000004000000000000",
    "00000000000000000000000000000003000600000000000000000000000000000000006000000000000600000000000000000000000000",
    "00000000000000000300070000000000000000000000000000000000600000000000070000000000000000000000000000000000600000",
    "0000000800000000000000000000000000000000006000000000000a000000000000000000000000000000000018000000120002000000",
    "0000000000009c000000000000002400000010000000000000000000000000000000000000007e00000010000000000000000000000000",
    "000000000000001f000000120002009c000000000000001c00000000000000780000001100040000000000000000000400000000000000",
    "3f00000011000400080000000000000008000000000000003800000000000000130100000600000000000000000000003c000000000000",
    "001501000006000000000000000000000054000000000000001b0100000d00000000000000000000007000000000000000370100000e00",
    "000000000000000000007400000000000000380100000e00000000000000000000009c00000000000000370100000e0000000000000000",
    "000000a00000000000000013010000100000000000000000000000a400000000000000380100000e0000000000000000000000a8000000",
    "000000001d0100001000000000000000000000000800000000000000010100000800000000000000000000001c00000000000000050100",
    "00020000000000000000000000600000000000000005010000020000009c00000000000000002478002e72656c612e74657874002e636f",
    "6d6d656e740068656c7065720062756d70006578745f666e0074626c002e6e6f74652e474e552d737461636b006d7367002e6c6c766d5f",
    "61646472736967002e72656c612e65685f6672616d650024640065322e63002e737472746162002e73796d746162006764617461006578",
    "745f64617461002e72656c612e64617461002e726f646174612e6373743332002e726f646174612e737472312e31000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "0000680000000300000000000000000000000000000000000000a804000000000000af0000000000000000000000000000000100000000",
    "00000000000000000000000900000001000000060000000000000000000000000000004000000000000000b80000000000000000000000",
    "00000000040000000000000000000000000000000400000004000000400000000000000000000000000000008803000000000000d80000",
    "00000000000d00000002000000080000000000000018000000000000008c0000000100000003000000000000000000000000000000f800",
    "00000000000010000000000000000000000000000000080000000000000000000000000000008700000004000000400000000000000000",
    "00000000000000600400000000000018000000000000000d00000004000000080000000000000018000000000000009200000001000000",
    "12000000000000000000000000000000080100000000000020000000000000000000000000000000080000000000000020000000000000",
    "00a0000000010000003200000000000000000000000000000028010000000000000a000000000000000000000000000000010000000000",
    "000001000000000000000f0000000100000030000000000000000000000000000000320100000000000031000000000000000000000000",
    "000000010000000000000001000000000000002f0000000100000000000000000000000000000000000000630100000000000000000000",
    "00000000000000000000000001000000000000000000000000000000560000000100000002000000000000000000000000000000680100",
    "00000000007000000000000000000000000000000008000000000000000000000000000000510000000400000040000000000000000000",
    "000000000000780400000000000030000000000000000d0000000a0000000800000000000000180000000000000043000000034cff6f00",
    "000080000000000000000000000000a80400000000000000000000000000000d0000000000000001000000000000000000000000000000",
    "700000000200000000000000000000000000000000000000d801000000000000b001000000000000010000000c00000008000000000000",
    "001800000000000000",
    ""])

# n32.o -- 1592 bytes, ELF32 i386,     15 sections, 9 relocations
def B_N32_O() -> String:
  String.concat([
    "7f454c4601010100000000000000000001000300010000000000000000000000e00300000000000034000000000028000f000100000000",
    "00000000000000000053575683ec30e8000000005b81c3030000008b74244885f67e6f31ff660f57d2f20f108300000000f20f11442410",
    "660f57c966666666662e0f1f840000000000f20f1154241889f883e003f20f1084c300000000f20f59442440f20f58c2f20f58c8f20f11",
    "4c2420893c24e8fcfffffff20f10542418f20f104c2420f20f585424104739fe75b9eb04660f57c98b83000000000f57c0f20f2a00f20f",
    "58c1f20f11442428dd44242883c4305e5f5bc390e8000000005981c1030000008b81000000008b00038100000000c30000000000000000",
    "000000f03f0700000000000000000000000000f83f00000000000004400000000000000c40000000000000124068656c6c6f20656c6600",
    "004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e3130312900001400000000",
    "000000017a5200017c08011b0c040488010000340000001c00000000000000af00000000410e08410e0c410e10430e4086048703830245",
    "0e44410e40029f0e10410e0c410e08410e0400001400000054000000b00000001b00000000450e08410e04000000000000000000000000",
    "00000000005b00000000000000000000000400f1ff00000000000000000000000003000200c90000000000000000000000000004002700",
    "0000000000002000000001000700000000000000000000000000030008001400000000000000af00000012000200890000000000000000",
    "0000001000000020000000000000000000000010000000760000000000000000000000100000001b000000b00000001b00000012000200",
    "700000000000000004000000110005003b0000000400000004000000110005000e0000000a070000240000000903000050000000090400",
    "006c000000040800008f0000002b090000b80000000a070000be0000002b090000c6000000090b00000400000001050000200000000202",
    "00005800000002020000002e72656c2e74657874002e636f6d6d656e740068656c7065720062756d70006578745f666e0074626c002e6e",
    "6f74652e474e552d737461636b006d7367002e6c6c766d5f61646472736967002e72656c2e65685f6672616d650065322e63002e737472",
    "746162002e73796d746162006764617461006578745f64617461002e72656c2e64617461005f474c4f42414c5f4f46465345545f544142",
    "4c455f002e726f646174612e63737438002e726f646174612e6373743332002e726f646174612e737472312e31002e4c435049305f3000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000030000000000000000",
    "0000000c030000d2000000000000000000000001000000000000000500000001000000060000000000000040000000cb00000000000000",
    "00000000100000000000000001000000090000004000000000000000b4020000400000000e0000000200000004000000080000009f0000",
    "00010000001200000000000000100100000800000000000000000000000800000008000000830000000100000003000000000000001801",
    "000008000000000000000000000004000000000000007f000000090000004000000000000000f4020000080000000e0000000500000004",
    "00000008000000ac000000010000001200000000000000200100002000000000000000000000000800000020000000ba00000001000000",
    "3200000000000000400100000a000000000000000000000001000000010000000b0000000100000030000000000000004a010000310000",
    "00000000000000000001000000010000002b0000000100000000000000000000007b010000000000000000000000000000010000000000",
    "0000510000000100000002000000000000007c01000068000000000000000000000004000000000000004d000000090000004000000000",
    "000000fc020000100000000e0000000b00000004000000080000003f000000034cff6f00000080000000000c030000000000000e000000",
    "00000000010000000000000068000000020000000000000000000000e4010000d000000001000000060000000400000010000000",
    ""])

# j_aarch64.o -- 1472 bytes, ELF64 aarch64, THE ONE jit_loader SUCCEEDS on
def B_JA64_O() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000370100000900000000000000000000001000000000000000130100000a000000000000000000",
    "00001800000000000000380100000900000000000000000000001c000000000000001d0100000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

# r64.so -- 3432 bytes, a real .so -- `.rela.dyn` -> `.dyn` -> StopIteration
def B_R64_SO() -> String:
  String.concat([
    "7f454c4602010100000000000000000003003e000100000000000000000000004000000000000000680800000000000000000000400038",
    "0009004000140012000600000004000000400000000000000040000000000000004000000000000000f801000000000000f80100000000",
    "00000800000000000000010000000400000000000000000000000000000000000000000000000000000044040000000000004404000000",
    "00000000100000000000000100000005000000500400000000000050140000000000005014000000000000d000000000000000d0000000",
    "0000000000100000000000000100000006000000200500000000000020250000000000002025000000000000f000000000000000e00a00",
    "00000000000010000000000000010000000600000010060000000000001036000000000000103600000000000030000000000000003000",
    "00000000000000100000000000000200000006000000200500000000000020250000000000002025000000000000e000000000000000e0",
    "00000000000000080000000000000052e5746404000000200500000000000020250000000000002025000000000000f000000000000000",
    "e00a000000000000010000000000000050e5746404000000cc03000000000000cc03000000000000cc030000000000001c000000000000",
    "001c00000000000000040000000000000051e5746406000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000008000000100000000000000000",
    "00000000000000000000000f00000010000000000000000000000000000000000000000100000012000900501400000000000085000000",
    "000000001800000012000900e01400000000000018000000000000001d00000011000e0010360000000000000400000000000000230000",
    "0011000e00183600000000000008000000000000000100000003000000010000001a0000000d1000826000000003000000e453d801d8cc",
    "947ce65d7f0fcd91880b0068656c706572006578745f666e006578745f646174610062756d70006764617461006d736700000000000018",
    "360000000000000800000000000000c0030000000000000026000000000000060000000200000000000000000000000826000000000000",
    "060000000500000000000000000000003836000000000000070000000100000000000000000000000000000000000000000000000000f8",
    "3f00000000000004400000000000000c40000000000000124068656c6c6f20656c66000000011b033b1800000002000000841000003400",
    "000014110000540000001400000000000000017a5200017810011b0c0708900100001c0000001c000000481000008500000000410e1086",
    "02430d0602800c070800001c0000003c000000b81000001800000000410e108602430d06530c0708000000000000000000000000000000",
    "00000000554889e54883ec20f20f1145f8897df40f57c0f20f1145e8c745e4000000008b45e43b45f47d44f20f1045f88b45e483e00348",
    "63c8488d0514effffff20f1014c8f20f2a4de4f20f59c2f20f58c1f20f5845e8f20f1145e88b7de4e8600000008b45e483c0018945e4eb",
    "b4f20f1045e8488b0539110000f20f2a08f20f58c14883c4205dc366662e0f1f840000000000554889e5488b051d1100008b00488b0d0c",
    "11000003015dc30000000000000000ff3522210000ff25242100000f1f4000ff25222100006800000000e9e0ffffff0700000000000000",
    "38030000000000000800000000000000480000000000000009000000000000001800000000000000f9ffff6f0000000001000000000000",
    "00170000000000000080030000000000000200000000000000180000000000000003000000000000002036000000000000140000000000",
    "00000700000000000000060000000000000038020000000000000b00000000000000180000000000000005000000000000000c03000000",
    "0000000a000000000000002700000000000000f5feff6f00000000e0020000000000000000000000000000000000000000000000000000",
    "00000000000000000000000007000000000000000000000000000000202500000000000000000000000000000000000000000000161500",
    "00000000004c696e6b65723a20486f6d6562726577204c4c442032322e312e3800004170706c6520636c616e672076657273696f6e2032",
    "312e302e302028636c616e672d323130302e312e312e313031290000000000000000000000000000000000000000000000000000000001",
    "0000000400f1ff000000000000000000000000000000000600000001000600a00300000000000020000000000000003000000000020b00",
    "202500000000000000000000000000000a0000001200090050140000000000008500000000000000110000001000000000000000000000",
    "0000000000000000001800000010000000000000000000000000000000000000002100000012000900e014000000000000180000000000",
    "00002600000011000e00103600000000000004000000000000002c00000011000e0018360000000000000800000000000000002e64796e",
    "73796d002e676e752e68617368002e64796e737472002e72656c612e64796e002e72656c612e706c74002e726f64617461002e65685f66",
    "72616d655f686472002e65685f6672616d65002e74657874002e706c74002e64796e616d6963002e676f74002e72656c726f5f70616464",
    "696e67002e64617461002e676f742e706c74002e636f6d6d656e74002e73796d746162002e7368737472746162002e7374727461620000",
    "65322e630074626c0068656c706572006578745f666e006578745f646174610062756d70006764617461006d7367005f44594e414d4943",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000010000000b000000020000000000000038020000000000003802000000000000a8000000000000",
    "0003000000010000000800000000000000180000000000000009000000f6ffff6f0200000000000000e002000000000000e00200000000",
    "00002c00000000000000010000000000000008000000000000000000000000000000130000000300000002000000000000000c03000000",
    "0000000c0300000000000027000000000000000000000000000000010000000000000000000000000000001b0000000400000002000000",
    "00000000380300000000000038030000000000004800000000000000010000000000000008000000000000001800000000000000250000",
    "00040000004200000000000000800300000000000080030000000000001800000000000000010000000f00000008000000000000001800",
    "0000000000002f000000010000003200000000000000a003000000000000a0030000000000002a00000000000000000000000000000010",
    "00000000000000000000000000000037000000010000000200000000000000cc03000000000000cc030000000000001c00000000000000",
    "00000000000000000400000000000000000000000000000045000000010000000200000000000000e803000000000000e8030000000000",
    "005c000000000000000000000000000000080000000000000000000000000000004f000000010000000600000000000000501400000000",
    "00005004000000000000a80000000000000000000000000000001000000000000000000000000000000055000000010000000600000000",
    "0000000015000000000000000500000000000020000000000000000000000000000000100000000000000000000000000000005a000000",
    "06000000030000000000000020250000000000002005000000000000e00000000000000003000000000000000800000000000000100000",
    "00000000006300000001000000030000000000000000260000000000000006000000000000100000000000000000000000000000000800",
    "00000000000000000000000000006800000008000000030000000000000010260000000000001006000000000000f00900000000000000",
    "00000000000000010000000000000000000000000000007700000001000000030000000000000010360000000000001006000000000000",
    "10000000000000000000000000000000080000000000000000000000000000007d00000001000000030000000000000020360000000000",
    "00200600000000000020000000000000000000000000000000080000000000000000000000000000008600000001000000300000000000",
    "0000000000000000000040060000000000004d000000000000000000000000000000010000000000000001000000000000008f00000002",
    "000000000000000000000000000000000000009006000000000000f0000000000000001300000004000000080000000000000018000000",
    "000000009700000003000000000000000000000000000000000000008007000000000000a9000000000000000000000000000000010000",
    "00000000000000000000000000a10000000300000000000000000000000000000000000000290800000000000039000000000000000000",
    "00000000000001000000000000000000000000000000",
    ""])

# rx64.exe -- 6552 bytes, a real exe -- symbol names out of the WRONG strtab
def B_RX64_EXE() -> String:
  String.concat([
    "7f454c4602010100000000000000000002003e000100000000000000000000004000000000000000981500000000000000000000400038",
    "000a00400010000e0006000000040000004000000000000000400020000000000040002000000000003002000000000000300200000000",
    "000008000000000000000300000004000000cc10000000000000cc10400000000000cc104000000000001c000000000000001c00000000",
    "00000001000000000000000100000004000000000000000000000000002000000000000000200000000000700200000000000070020000",
    "0000000000100000000000000100000005000000001000000000000000004000000000000000400000000000cc00000000000000cc0000",
    "000000000000100000000000000100000004000000cc10000000000000cc10400000000000cc1040000000000004010000000000000401",
    "00000000000000100000000000000100000006000000d011000000000000d021400000000000d021400000000000080000000000000030",
    "0e00000000000000100000000000000100000006000000d811000000000000d831400000000000d8314000000000001000000000000000",
    "1000000000000000001000000000000052e5746404000000d011000000000000d021400000000000d02140000000000008000000000000",
    "00300e000000000000010000000000000050e5746404000000ac11000000000000ac11400000000000ac11400000000000240000000000",
    "00002400000000000000040000000000000051e57464060000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "0000000000000000000000000000000000000000000000000000554889e54883ec20f20f1145f8897df40f57c0f20f1145e8c745e40000",
    "00008b45e43b45f47d44f20f1045f88b45e483e0034863c8488d05c4100000f20f1014c8f20f2a4de4f20f59c2f20f58c1f20f5845e8f2",
    "0f1145e88b7de4e8a0ffbfff8b45e483c0018945e4ebb4f20f1045e8488b0559210000f20f2a08f20f58c14883c4205dc366662e0f1f84",
    "0000000000554889e58b053e310000488b0d2f21000003015dc366662e0f1f840000000000554889e5f20f100534100000bf02000000e8",
    "3afffffff20f2cc05dc32f6c696236342f6c642d6c696e75782d7838362d36342e736f2e32000000000000000000000000000000f03f00",
    "00000000000000000000000000f83f00000000000004400000000000000c40000000000000124068656c6c6f20656c6600000000000000",
    "1400000000000000017a5200017810011b0c0708900100001c0000001c000000b0eeffff8500000000410e108602430d0602800c070800",
    "001c0000003c00000020efffff1500000000410e108602430d06500c07080000001c0000005c00000020efffff1c00000000410e108602",
    "430d06570c070800000000000000011b033b80ffffff0300000054eeffff9cffffffe4eeffffbcffffff04efffffdcffffff0000000000",
    "00000007000000000000002011400000000000380040000000000002000000060000000c000000000000005c0040000000000004000000",
    "0a000000fcffffffffffffff73004000000000002a0000000b000000fcffffffffffffff9600400000000000020000000d000000fcffff",
    "ffffffffff9d004000000000002a0000000b000000fcffffffffffffffb8004000000000000200000003000000fcffffffffffffffc200",
    "4000000000000400000009000000fcffffffffffffffe031400000000000010000000600000030000000000000004c696e6b65723a2048",
    "6f6d6562726577204c4c442032322e312e3800004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d32",
    "3130302e312e312e3130312900000000501140000000000002000000040000000000000000000000701140000000000002000000040000",
    "00900000000000000090114000000000000200000004000000b00000000000000000000000000000000000000000000000000000000000",
    "0000010000000400f1ff000000000000000000000000000000000500000001000300001140000000000020000000000000000900000000",
    "000300f01040000000000000000000000000000000000003000100000040000000000000000000000000000000000003000800d8314000",
    "0000000000000000000000000000000003000300f01040000000000000000000000000000000000003000b000000000000000000000000",
    "00000000000000000003000200cc1040000000000000000000000000001200000012000100000040000000000085000000000000001900",
    "00001000000000000000000000000000000000000000200000001000000000000000000000000000000000000000290000001200010090",
    "0040000000000015000000000000002e00000011000800d83140000000000004000000000000003400000012000100b000400000000000",
    "1c000000000000003d00000011000800e0314000000000000800000000000000002e74657874002e696e74657270002e726f6461746100",
    "2e65685f6672616d65002e65685f6672616d655f686472002e676f74002e72656c726f5f70616464696e67002e64617461002e72656c61",
    "2e74657874002e72656c612e64617461002e636f6d6d656e74002e72656c612e65685f6672616d65002e73796d746162002e7368737472",
    "746162002e7374727461620000782e630074626c002e4c435049325f300068656c706572006578745f666e006578745f64617461006275",
    "6d70006764617461005f73746172745f63006d736700000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000010000000100000006000000000000000000",
    "4000000000000010000000000000cc00000000000000000000000000000010000000000000000000000000000000070000000100000002",
    "00000000000000cc10400000000000cc100000000000001c00000000000000000000000000000001000000000000000000000000000000",
    "0f000000010000003200000000000000f010400000000000f0100000000000003a00000000000000000000000000000010000000000000",
    "00000000000000000017000000010000000200000000000000301140000000000030110000000000007c00000000000000000000000000",
    "00000800000000000000000000000000000021000000010000000200000000000000ac11400000000000ac110000000000002400000000",
    "0000000000000000000000040000000000000000000000000000002f000000010000000300000000000000d021400000000000d0110000",
    "00000000080000000000000000000000000000000800000000000000000000000000000034000000080000000300000000000000d82140",
    "0000000000d811000000000000280e00000000000000000000000000000100000000000000000000000000000043000000010000000300",
    "000000000000d831400000000000d811000000000000100000000000000000000000000000000800000000000000000000000000000049",
    "0000000400000040000000000000000000000000000000e811000000000000a8000000000000000d000000010000000800000000000000",
    "1800000000000000540000000400000040000000000000000000000000000000901200000000000018000000000000000d000000080000",
    "00080000000000000018000000000000005f0000000100000030000000000000000000000000000000a8120000000000004d0000000000",
    "0000000000000000000001000000000000000100000000000000680000000400000040000000000000000000000000000000f812000000",
    "00000048000000000000000d00000004000000080000000000000018000000000000007700000002000000000000000000000000000000",
    "00000000401300000000000080010000000000000f00000009000000080000000000000018000000000000007f00000003000000000000",
    "00000000000000000000000000c01400000000000091000000000000000000000000000000010000000000000000000000000000008900",
    "00000300000000000000000000000000000000000000511500000000000041000000000000000000000000000000010000000000000000",
    "00000000000000",
    ""])

def B_JT_R_X86_64_PC32_NEAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000020000000900000000000000000000001000000000000000020000000a000000000000000000",
    "00001800000000000000020000000900000000000000000000001c00000000000000020000000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_X86_64_PC32_FAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000020000000900000000000080000000001000000000000000020000000a000000000000800000",
    "00001800000000000000020000000900000000000080000000001c00000000000000020000000a00000000000080000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_X86_64_PLT32_NEAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000040000000900000000000000000000001000000000000000040000000a000000000000000000",
    "00001800000000000000040000000900000000000000000000001c00000000000000040000000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_X86_64_PLT32_FAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000040000000900000000000080000000001000000000000000040000000a000000000000800000",
    "00001800000000000000040000000900000000000080000000001c00000000000000040000000a00000000000080000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_ADR_PREL_PG_HI21_NEAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000130100000900000000000000000000001000000000000000130100000a000000000000000000",
    "00001800000000000000130100000900000000000000000000001c00000000000000130100000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_ADR_PREL_PG_HI21_FAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000130100000900000000000080000000001000000000000000130100000a000000000000800000",
    "00001800000000000000130100000900000000000080000000001c00000000000000130100000a00000000000080000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_ADD_ABS_LO12_NC_NEAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000150100000900000000000000000000001000000000000000150100000a000000000000000000",
    "00001800000000000000150100000900000000000000000000001c00000000000000150100000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_ADD_ABS_LO12_NC_FAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000150100000900000000000080000000001000000000000000150100000a000000000000800000",
    "00001800000000000000150100000900000000000080000000001c00000000000000150100000a00000000000080000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_LDST16_ABS_LO12_NC_NEAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c000000000000001c01000009000000000000000000000010000000000000001c0100000a000000000000000000",
    "000018000000000000001c0100000900000000000000000000001c000000000000001c0100000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_LDST16_ABS_LO12_NC_FAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c000000000000001c01000009000000000000800000000010000000000000001c0100000a000000000000800000",
    "000018000000000000001c0100000900000000000080000000001c000000000000001c0100000a00000000000080000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_LDST32_ABS_LO12_NC_NEAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c000000000000001d01000009000000000000000000000010000000000000001d0100000a000000000000000000",
    "000018000000000000001d0100000900000000000000000000001c000000000000001d0100000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_LDST32_ABS_LO12_NC_FAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c000000000000001d01000009000000000000800000000010000000000000001d0100000a000000000000800000",
    "000018000000000000001d0100000900000000000080000000001c000000000000001d0100000a00000000000080000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_LDST64_ABS_LO12_NC_NEAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c000000000000001e01000009000000000000000000000010000000000000001e0100000a000000000000000000",
    "000018000000000000001e0100000900000000000000000000001c000000000000001e0100000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_LDST64_ABS_LO12_NC_FAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c000000000000001e01000009000000000000800000000010000000000000001e0100000a000000000000800000",
    "000018000000000000001e0100000900000000000080000000001c000000000000001e0100000a00000000000080000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_LDST128_ABS_LO12_NC_NEAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c000000000000002b01000009000000000000000000000010000000000000002b0100000a000000000000000000",
    "000018000000000000002b0100000900000000000000000000001c000000000000002b0100000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_LDST128_ABS_LO12_NC_FAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c000000000000002b01000009000000000000800000000010000000000000002b0100000a000000000000800000",
    "000018000000000000002b0100000900000000000080000000001c000000000000002b0100000a00000000000080000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_CALL26_NEAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c000000000000001b01000009000000000000000000000010000000000000001b0100000a000000000000000000",
    "000018000000000000001b0100000900000000000000000000001c000000000000001b0100000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_R_AARCH64_CALL26_FAR() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c000000000000001b01000009000000000000800000000010000000000000001b0100000a000000000000800000",
    "000018000000000000001b0100000900000000000080000000001c000000000000001b0100000a00000000000080000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_NONE_AT_0() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000000000000900000000000000000000001000000000000000130100000a000000000000000000",
    "00001800000000000000380100000900000000000000000000001c000000000000001d0100000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_NONE_AT_1() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000000000000900000000000000000000001000000000000000000000000a000000000000000000",
    "00001800000000000000380100000900000000000000000000001c000000000000001d0100000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_NONE_AT_2() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000000000000900000000000000000000001000000000000000000000000a000000000000000000",
    "00001800000000000000000000000900000000000000000000001c000000000000001d0100000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])

def B_JT_NONE_AT_3() -> String:
  String.concat([
    "7f454c460201010000000000000000000100b7000100000000000000000000000000000000000000000300000000000000000000400000",
    "00000040000b0001000804000b00050011c0035fd609000090080000900a04000b290140f9080140b9290140b94801080b0801090b0005",
    "0011c0035fd607000000004170706c6520636c616e672076657273696f6e2032312e302e302028636c616e672d323130302e312e312e31",
    "30312900000000000000001000000000000000017a5200017c1e011b0c1f001000000018000000000000000c0000000000000014000000",
    "2c000000000000002800000000000000000000000000000000000000000000000000000000000000000000004a0000000400f1ff000000",
    "00000000000000000000000000000000000300020000000000000000000000000000000000010000000000020000000000000000000000",
    "00000000000047000000000004000000000000000000000000000000000047000000000005000000000000000000000000000000000047",
    "0000000000070000000000000000000000000000000000360000001200020000000000000000000c000000000000003400000012000200",
    "0c0000000000000028000000000000006400000010000000000000000000000000000000000000005e0000001100040000000000000000",
    "0004000000000000000c00000000000000000000000900000000000000000000001000000000000000000000000a000000000000000000",
    "00001800000000000000000000000900000000000000000000001c00000000000000000000000a00000000000000000000001c00000000",
    "00000005010000020000000000000000000000300000000000000005010000020000000c00000000000000002478002e72656c612e7465",
    "7874002e636f6d6d656e74002e6e6f74652e474e552d737461636b002e6c6c766d5f616464727369670066002e72656c612e65685f6672",
    "616d65002464006a2e63002e737472746162002e73796d746162006764617461006578745f64617461002e646174610000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "000000000000004e0000000300000000000000000000000000000000000000880200000000000073000000000000000000000000000000",
    "01000000000000000000000000000000090000000100000006000000000000000000000000000000400000000000000034000000000000",
    "00000000000000000004000000000000000000000000000000040000000400000040000000000000000000000000000000f80100000000",
    "000060000000000000000a00000002000000080000000000000018000000000000006d0000000100000003000000000000000000000000",
    "000000740000000000000004000000000000000000000000000000040000000000000000000000000000000f0000000100000030000000",
    "00000000000000000000000078000000000000003100000000000000000000000000000001000000000000000100000000000000180000",
    "000100000000000000000000000000000000000000a9000000000000000000000000000000000000000000000001000000000000000000",
    "0000000000003d0000000100000002000000000000000000000000000000b0000000000000004000000000000000000000000000000008",
    "00000000000000000000000000000038000000040000004000000000000000000000000000000058020000000000003000000000000000",
    "0a000000070000000800000000000000180000000000000028000000034cff6f0000008000000000000000000000000088020000000000",
    "0000000000000000000a000000000000000100000000000000000000000000000056000000020000000000000000000000000000000000",
    "0000f0000000000000000801000000000000010000000700000008000000000000001800000000000000",
    ""])
