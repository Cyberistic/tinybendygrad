# THE PORT OF `tinygrad/runtime/support/elf.py`: 89 lines and six defs.
#
# THE SHAPE. An ELF structure is a RECORD and its fields are read by matching the
# record where they are wanted, so a structure costs its parser (`Ehdr.at`,
# `Shdr.at`, `Sym.at`, `Rel.at`) and no accessor def per field. A section list is
# one recursive def, not a `.go`/`.step`/`.one` triple per column.
#
# SIGNED ARITHMETIC. `elf.py:65,69,72,77,80` tests and slices SIGNED deltas while
# Bend's `U32` is unsigned, so a delta is a `H.I64` and its range test is
# `H.i64_le`. The BITS come from `lo32(delta)`: bits 0..31 of a two's complement
# value are the same whether or not it is sign extended.
import Base
import ./../../helpers.bend as H

# ===========================================================================
# THE BYTE LAYER. A blob is a HEX `String`, so byte `i` is characters `2i,2i+1`.
# ===========================================================================

def Hex.val(c: Char) -> U32:
  +d = Char.to_u32(c)
  Bool.pick(U32, U32.is_lt(d, 48), 15, Bool.pick(U32, U32.is_le(d, 57), U32.sub(d, 48),
    Bool.pick(U32, U32.is_lt(d, 65), 15, Bool.pick(U32, U32.is_le(d, 70), U32.sub(d, 55),
      Bool.pick(U32, U32.is_lt(d, 97), 15, Bool.pick(U32, U32.is_le(d, 102), U32.sub(d, 87), 15))))))

def Blob.chr(+h: String, +k: U32) -> Char:
  Maybe.default(&2, Char, String.get(h, U32.to_nat(k)), Char.from_u32(48))

def Blob.u8(+h: String, +i: U32) -> U32:
  U32.add(U32.mul(Hex.val(Blob.chr(h, U32.mul(i, 2))), 16),
          Hex.val(Blob.chr(h, U32.add(U32.mul(i, 2), 1))))

def Blob.u16(+h: String, +i: U32) -> U32:
  U32.add(Blob.u8(h, i), U32.mul(Blob.u8(h, U32.add(i, 1)), 256))

def Blob.u32(+h: String, +i: U32) -> U32:
  U32.add(Blob.u16(h, i), U32.mul(Blob.u16(h, U32.add(i, 2)), 65536))

def Blob.hexlen(h: String) -> U32: U32.from_nat(String.length(h))

def Blob.nbytes(h: String) -> U32: U32.div(Blob.hexlen(h), 2)

def Blob.slice(+h: String, +off: U32, +n: U32) -> String:
  String.take(String.drop(h, U32.to_nat(U32.mul(off, 2))), U32.to_nat(U32.mul(n, 2)))

def Blob.fuel(h: String) -> Nat: U32.to_nat(Blob.nbytes(h))

def Hex.digit(n: Nat) -> String:
  String.from_list([Maybe.default(&2, Char, List.get(&2, Char, String.to_list("0123456789abcdef"), n),
                                  Char.from_u32(48))])

def Hex.nib(+v: U32, k: Nat) -> String: Hex.digit(U32.to_nat(U32.and(U32.shrn(v, k), 15)))

def Hex.byte(+v: U32) -> String: String.concat([Hex.nib(v, 4n), Hex.nib(v, 0n)])

# `elf.py:88`'s `struct.pack("<I")`, which writes a patched instruction back.
def Hex.le4(+v: U32) -> String:
  String.concat([Hex.byte(v), Hex.byte(U32.shrn(v, 8n)), Hex.byte(U32.shrn(v, 16n)),
                 Hex.byte(U32.shrn(v, 24n))])

def Byte.chr(+v: U32) -> String: String.from_list([Char.from_u32(v)])

# ===========================================================================
# THE STRUCTURES. Offsets are the ctypes layout `elf.py:20,22,26,29` reads.
# ===========================================================================

type Ehdr is Data:
  Ehdr{e_type: U32, e_machine: U32, e_version: U32, e_entry: U32, e_phoff: U32,
       e_shoff: U32, e_flags: U32, e_ehsize: U32, e_phentsize: U32, e_phnum: U32,
       e_shentsize: U32, e_shnum: U32, e_shstrndx: U32}

type Shdr is Data:
  Shdr{sh_name: U32, sh_type: U32, sh_flags: U32, sh_addr: U32, sh_offset: U32,
       sh_size: U32, sh_link: U32, sh_info: U32, sh_addralign: U32, sh_entsize: U32}

type Sym is Data:
  Sym{sym_name: U32, sym_info: U32, sym_other: U32, sym_shndx: U32, sym_value: U32,
      sym_size: U32}

# `r_info` is resolved at READ time: `R_SYM` is the high half on ELF64 and bits 8+
# on ELF32, and a `U32` cannot shift by 32 -- so the halves are separate fields.
type Rel is Data:
  Rel{rel_at: U32, rel_sym: U32, rel_type: U32, rel_addend: U32}

type ElfSection is Data:
  ElfSection{sec_name: String, sec_hdr: Shdr, sec_content: String}

type Reloc is Data:
  Reloc{rl_at: U32, rl_tgt: U32, rl_type: U32, rl_addend: U32}

# A LINK LIST ENTRY. `elf.py:12` answers the foreign ADDRESS of `getattr(lib, sym)`
# and a port without `ctypes` cannot know one, so the entry CARRIES the address its
# library answers: `link_sym` is then the whole of `elf.py:9-13` that a port can
# decide, and a symbol no library exports is 0.
type Link is Data:
  Link{ln_name: String, ln_syms: List<&2, String>, ln_addr: U32}

def Link.of(nm: String, syms: List<&2, String>) -> Link: Link{nm, syms, 4096}

type Img is Data:
  Img{im_hex: String}

type ElfImage is Data:
  ElfImage{ei_hex: String, ei_secs: List<&2, ElfSection>, ei_relocs: List<&2, Reloc>}

def EI_CLASS() -> U32: 4
def ELFCLASS64() -> U32: 2

# ===========================================================================
# THE PARSERS. One def per structure, two arms each.
# ===========================================================================

def Ehdr.at(+h: String, +x: Bool) -> Ehdr:
  match x:
    case True{}:
      Ehdr{Blob.u16(h, 16), Blob.u16(h, 18), Blob.u32(h, 20), Blob.u32(h, 24),
           Blob.u32(h, 32), Blob.u32(h, 40), Blob.u32(h, 48), Blob.u16(h, 52),
           Blob.u16(h, 54), Blob.u16(h, 56), Blob.u16(h, 58), Blob.u16(h, 60),
           Blob.u16(h, 62)}
    case False{}:
      Ehdr{Blob.u16(h, 16), Blob.u16(h, 18), Blob.u32(h, 20), Blob.u32(h, 24),
           Blob.u32(h, 28), Blob.u32(h, 32), Blob.u32(h, 36), Blob.u16(h, 40),
           Blob.u16(h, 42), Blob.u16(h, 44), Blob.u16(h, 46), Blob.u16(h, 48),
           Blob.u16(h, 50)}

def Shdr.at(+h: String, +off: U32, +x: Bool) -> Shdr:
  match x:
    case True{}:
      Shdr{Blob.u32(h, off), Blob.u32(h, U32.add(off, 4)), Blob.u32(h, U32.add(off, 8)),
           Blob.u32(h, U32.add(off, 16)), Blob.u32(h, U32.add(off, 24)),
           Blob.u32(h, U32.add(off, 32)), Blob.u32(h, U32.add(off, 40)),
           Blob.u32(h, U32.add(off, 44)), Blob.u32(h, U32.add(off, 48)),
           Blob.u32(h, U32.add(off, 56))}
    case False{}:
      Shdr{Blob.u32(h, off), Blob.u32(h, U32.add(off, 4)), Blob.u32(h, U32.add(off, 8)),
           Blob.u32(h, U32.add(off, 12)), Blob.u32(h, U32.add(off, 16)),
           Blob.u32(h, U32.add(off, 20)), Blob.u32(h, U32.add(off, 24)),
           Blob.u32(h, U32.add(off, 28)), Blob.u32(h, U32.add(off, 32)),
           Blob.u32(h, U32.add(off, 36))}

def Sym.at(+h: String, +base: U32, +x: Bool) -> Sym:
  match x:
    case True{}:
      Sym{Blob.u32(h, base), Blob.u8(h, U32.add(base, 4)), Blob.u8(h, U32.add(base, 5)),
          Blob.u16(h, U32.add(base, 6)), Blob.u32(h, U32.add(base, 8)),
          Blob.u32(h, U32.add(base, 16))}
    case False{}:
      Sym{Blob.u32(h, base), Blob.u8(h, U32.add(base, 12)), Blob.u8(h, U32.add(base, 13)),
          Blob.u16(h, U32.add(base, 14)), Blob.u32(h, U32.add(base, 4)),
          Blob.u32(h, U32.add(base, 8))}

def Rel.stride(+x: Bool, +rela: Bool) -> U32:
  Bool.pick(U32, x, Bool.pick(U32, rela, 24, 16), Bool.pick(U32, rela, 12, 8))

def Rel.at(+h: String, +base: U32, +i: U32, +x: Bool, +rela: Bool) -> Rel:
  match x:
    case True{}:
      +at = U32.add(base, U32.mul(i, Rel.stride(x, rela)))
      Rel{Blob.u32(h, at), Blob.u32(h, U32.add(at, 12)), Blob.u32(h, U32.add(at, 8)),
          Bool.pick(U32, rela, Blob.u32(h, U32.add(at, 16)), 0)}
    case False{}:
      +at = U32.add(base, U32.mul(i, Rel.stride(x, rela)))
      Rel{Blob.u32(h, at), U32.shrn(Blob.u32(h, U32.add(at, 4)), 8n),
          U32.and(Blob.u32(h, U32.add(at, 4)), 255),
          Bool.pick(U32, rela, Blob.u32(h, U32.add(at, 8)), 0)}

def magic_ok(+h: String) -> Bool: U32.is_eq(Blob.u32(h, 0), 1179403647)

# ===========================================================================
# THE NUL TERMINATED STRING, `elf.py:19`'s `_strtab`.
# ===========================================================================

def Str.at(fuel: Nat, +b: U32, +h: String, +base: U32, +idx: U32, +acc: String) -> String:
  match fuel:
    case 0n: acc
    case 1n+p:
      Bool.pick(String, U32.is_zero(b), acc,
        Str.at(p, Blob.u8(h, U32.add(base, U32.add(idx, 1))), h, base, U32.add(idx, 1),
               String.concat([acc, Byte.chr(b)])))

def Str.tab(+h: String, +base: U32) -> String:
  Str.at(Blob.fuel(h), Blob.u8(h, base), h, base, 0, "")

# ===========================================================================
# THE SECTION TABLE, `elf.py:22-24`.
# ===========================================================================

def Secs.of(fuel: List<&2, Nat>, +h: String, +off: U32, +x: Bool) -> List<&2, Shdr>:
  match fuel:
    case Nil{}: Nil{}
    case +i <> t:
      List.append(&2, Shdr,
        [Shdr.at(h, U32.add(off, U32.mul(U32.from_nat(i), Bool.pick(U32, x, 64, 40))), x)],
        Secs.of(t, h, off, x))

def Sections.of(+h: String, +e: Ehdr, +x: Bool) -> List<&2, Shdr>:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize,
              e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}:
      Secs.of(List.range(U32.to_nat(e_shnum)), h, e_shoff, x)

def Secs.at(xs: List<&2, Shdr>, +i: U32) -> Shdr:
  Maybe.default(&2, Shdr, List.get(&2, Shdr, xs, U32.to_nat(i)), Shdr{0, 0, 0, 0, 0, 0, 0, 0, 0, 0})

def Secs.len(xs: List<&2, Shdr>) -> U32: U32.from_nat(List.length(&2, Shdr, xs))

def Shdr.span(+h: String, +s: Shdr) -> String:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
              sh_addralign, sh_entsize}: Blob.slice(h, sh_offset, sh_size)

def shstrtab(+h: String, +e: Ehdr, +x: Bool) -> String:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize,
              e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}:
      Shdr.span(h, Secs.at(Secs.of(List.range(U32.to_nat(e_shnum)), h, e_shoff, x), e_shstrndx))

def Secs.one(+h: String, +sstr: String, +s: Shdr) -> ElfSection:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
              sh_addralign, sh_entsize}:
      ElfSection{Str.tab(sstr, sh_name), s, Blob.slice(h, sh_offset, sh_size)}

def Secs.build(fuel: List<&2, Nat>, +h: String, +off: U32, +x: Bool,
               +sstr: String) -> List<&2, ElfSection>:
  match fuel:
    case Nil{}: Nil{}
    case +i <> t:
      List.append(&2, ElfSection,
        [Secs.one(h, sstr, Shdr.at(h, U32.add(off, U32.mul(U32.from_nat(i),
          Bool.pick(U32, x, 64, 40))), x))],
        Secs.build(t, h, off, x, sstr))

def Sections.build(+h: String, +e: Ehdr, +x: Bool) -> List<&2, ElfSection>:
  match e:
    case Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize,
              e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}:
      Secs.build(List.range(U32.to_nat(e_shnum)), h, e_shoff, x, shstrtab(h, e, x))

def Sections.at_sec(xs: List<&2, ElfSection>, +i: U32) -> ElfSection:
  Maybe.default(&2, ElfSection, List.get(&2, ElfSection, xs, U32.to_nat(i)),
                ElfSection{"", Shdr{0, 0, 0, 0, 0, 0, 0, 0, 0, 0}, ""})

def ElfSection.name(+s: ElfSection) -> String:
  match s:
    case ElfSection{sec_name, sec_hdr, sec_content}: sec_name

def ElfSection.header(+s: ElfSection) -> Shdr:
  match s:
    case ElfSection{sec_name, sec_hdr, sec_content}: sec_hdr

def ElfSection.content(+s: ElfSection) -> String:
  match s:
    case ElfSection{sec_name, sec_hdr, sec_content}: sec_content

# ===========================================================================
# THE IMAGE, `elf.py:32-38`. `Built` threads the growing image and the section
# list whose `sh_addr` the zero-address arm REWRITES where the section landed.
# ===========================================================================

def Img.len(+i: Img) -> U32:
  match i:
    case Img{im_hex}: Blob.nbytes(im_hex)

def Img.body(+i: Img) -> String:
  match i:
    case Img{im_hex}: im_hex

def Img.zeros(n: Nat) -> String: String.repeat("00", n)

def Img.pad(+i: Img, +align: U32) -> Img:
  match i:
    case Img{im_hex}:
      +pad = U32.mod(U32.sub(align, U32.mod(Blob.nbytes(im_hex), align)), align)
      Img{String.concat([im_hex, Img.zeros(U32.to_nat(pad))])}

def Img.put(+i: Img, +c: String) -> Img:
  match i:
    case Img{im_hex}: Img{String.concat([im_hex, c])}

def Img.write(+i: Img, +at: U32, +c: String) -> Img:
  match i:
    case Img{im_hex}:
      Img{String.concat([String.take(im_hex, U32.to_nat(U32.mul(at, 2))), c,
                         String.drop(im_hex, U32.to_nat(U32.mul(U32.add(at, Blob.nbytes(c)), 2)))])}

type Built is Data:
  Built{bl_img: Img, bl_secs: List<&2, ElfSection>}

def Built.img(+b: Built) -> Img:
  match b:
    case Built{bl_img, bl_secs}: bl_img

def Built.secs(+b: Built) -> List<&2, ElfSection>:
  match b:
    case Built{bl_img, bl_secs}: bl_secs

# `elf.py:33`'s `max([sh.addr + sh.size for sh in progbits if sh.addr != 0] + [0])`.
def Built.prealloc(fuel: List<&2, ElfSection>, +acc: U32) -> U32:
  match fuel:
    case Nil{}: acc
    case +s <> t:
      match s:
        case ElfSection{sec_name, sec_hdr, sec_content}:
          match sec_hdr:
            case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                      sh_addralign, sh_entsize}:
              match sh_type:
                case 1:
                  match sh_addr:
                    case 0: Built.prealloc(t, acc)
                    case _:
                      Built.prealloc(t, Bool.pick(U32, U32.is_lt(acc, U32.add(sh_addr, sh_size)),
                                                  U32.add(sh_addr, sh_size), acc))
                case _: Built.prealloc(t, acc)

def Built.step(+b: Built, +s: ElfSection, +force: U32) -> Built:
  match s:
    case ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}:
          match sh_type:
            case 1:
              match sh_addr:
                case 0:
                  +img = Img.put(Img.pad(Built.img(b), Bool.pick(U32, U32.is_lt(sh_addralign, force),
                                                                force, sh_addralign)), sec_content)
                  Built{img, List.append(&2, ElfSection, Built.secs(b),
                    [ElfSection{sec_name, Shdr{sh_name, sh_type, sh_flags,
                         U32.sub(Img.len(img), Blob.nbytes(sec_content)), sh_offset, sh_size,
                         sh_link, sh_info, sh_addralign, sh_entsize}, sec_content}])}
                case _: Built{Img.write(Built.img(b), sh_addr, sec_content),
                              List.append(&2, ElfSection, Built.secs(b),
                                [ElfSection{sec_name, sec_hdr, sec_content}])}
            case _:
              Built{Built.img(b), List.append(&2, ElfSection, Built.secs(b), [s])}

def Built.go(+xs: List<&2, ElfSection>, +b: Built, +force: U32) -> Built:
  match xs:
    case Nil{}: b
    case +s <> t: Built.go(t, Built.step(b, s, force), force)

def Built.of(+xs: List<&2, ElfSection>, +force: U32) -> Built:
  Built.go(xs, Built{Img{Img.zeros(U32.to_nat(Built.prealloc(xs, 0)))}, Nil{}}, force)

# ===========================================================================
# THE RELOCATIONS, `elf.py:26-51`. `SHT_PROGBITS` is 1, `SHT_SYMTAB` is 2,
# `SHT_RELA` is 4 and `SHT_REL` is 9; a zero-address `sh_addr` is 0.
# ===========================================================================

def Reloc.r_at(+r: Reloc) -> U32:
  match r:
    case Reloc{rl_at, rl_tgt, rl_type, rl_addend}: rl_at

def Reloc.r_tgt(+r: Reloc) -> U32:
  match r:
    case Reloc{rl_at, rl_tgt, rl_type, rl_addend}: rl_tgt

def Reloc.r_type(+r: Reloc) -> U32:
  match r:
    case Reloc{rl_at, rl_tgt, rl_type, rl_addend}: rl_type

def Reloc.r_addend(+r: Reloc) -> U32:
  match r:
    case Reloc{rl_at, rl_tgt, rl_type, rl_addend}: rl_addend

def Secs.type(+s: ElfSection) -> U32:
  match s:
    case ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}: sh_type

def Secs.addr(+s: ElfSection) -> U32:
  match s:
    case ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}: sh_addr

def Secs.off(+s: ElfSection) -> U32:
  match s:
    case ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}: sh_offset

def Secs.ent(+s: ElfSection) -> U32:
  match s:
    case ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}: sh_entsize

def Shdr.addr(+s: Shdr) -> U32:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
              sh_addralign, sh_entsize}: sh_addr

def Shdr.size_(+s: Shdr) -> U32:
  match s:
    case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
              sh_addralign, sh_entsize}: sh_size

def Secs.link(+s: ElfSection) -> U32:
  match s:
    case ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}: sh_link

def Secs.count(+s: ElfSection) -> U32:
  match s:
    case ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}:
          Bool.pick(U32, U32.is_zero(sh_entsize), 0, U32.div(sh_size, sh_entsize))

# `elf.py:44`'s `next(tsh for tsh in sections if tsh.name == trgt_sh_name)`. The
# FIRST match wins; `0xFFFFFFFF` means the generator would have raised.
def Secs.find(fuel: List<&2, ElfSection>, +nm: String, +acc: U32) -> U32:
  match fuel:
    case Nil{}: acc
    case +s <> t:
      match s:
        case ElfSection{sec_name, sec_hdr, sec_content}:
          Secs.find(t, nm, Bool.pick(U32, U32.is_eq(acc, 4294967295),
            Bool.pick(U32, String.eq(nm, sec_name), Secs.addr(s), 4294967295), acc))

# `elf.py:29`'s `next(... if sh_type == SHT_SYMTAB)`, as an INDEX so its `sh_link`
# (the string table) is reachable; `0xFFFFFFFF` when the blob has no symtab.
def Secs.symtab(fuel: List<&2, ElfSection>, +i: U32, +acc: U32) -> U32:
  match fuel:
    case Nil{}: acc
    case +s <> t:
      Secs.symtab(t, U32.add(i, 1), Bool.pick(U32, U32.is_eq(acc, 4294967295),
        Bool.pick(U32, U32.is_eq(Secs.type(s), 2), i, 4294967295), acc))

def link_sym(fuel: List<&2, Link>, +sym: String) -> U32:
  match fuel:
    case Nil{}: 0
    case +l <> t:
      match l:
        case Link{ln_name, ln_syms, ln_addr}:
          Bool.pick(U32, List.contains(~String, ~String.eq, ln_syms, sym), ln_addr, link_sym(t, sym))

# `elf.py:47`: the DEFINED arm is `sections[st_shndx].sh_addr + st_value`, the
# UNDEFINED arm is `link_sym(strtab name, libs)`.
def Reloc.tgt(+sy: Sym, +secs: List<&2, ElfSection>, +strtab: String,
              +libs: List<&2, Link>) -> U32:
  match sy:
    case Sym{sym_name, sym_info, sym_other, sym_shndx, sym_value, sym_size}:
      match sym_shndx:
        case 0: link_sym(libs, Str.tab(strtab, sym_name))
        case _: U32.add(Secs.addr(Sections.at_sec(secs, sym_shndx)), sym_value)

def Relocs.mk(+h: String, +x: Bool, +secs: List<&2, ElfSection>, +strtab: String, +symbase: U32,
              +syment: U32, +libs: List<&2, Link>, +r: Rel, +trg: U32) -> Reloc:
  match r:
    case Rel{rel_at, rel_sym, rel_type, rel_addend}:
      Reloc{U32.add(trg, rel_at),
            Reloc.tgt(Sym.at(h, U32.add(symbase, U32.mul(rel_sym, syment)), x), secs, strtab, libs),
            rel_type, rel_addend}

def Relocs.of(fuel: List<&2, Nat>, +h: String, +x: Bool, +secs: List<&2, ElfSection>,
              +strtab: String, +symbase: U32, +syment: U32, +libs: List<&2, Link>,
              +s: ElfSection, +trg: U32) -> List<&2, Reloc>:
  match fuel:
    case Nil{}: Nil{}
    case +i <> t:
      List.append(&2, Reloc,
        [Relocs.mk(h, x, secs, strtab, symbase, syment, libs,
                   Rel.at(h, Secs.off(s), U32.from_nat(i), x, U32.is_eq(Secs.type(s), 4)), trg)],
        Relocs.of(t, h, x, secs, strtab, symbase, syment, libs, s, trg))

# `elf.py:42`: `rel + rela` in that order, and `elf.py:43` skips the section whose
# target is `.eh_frame`.
def Relocs.walk(fuel: List<&2, ElfSection>, +h: String, +x: Bool, +secs: List<&2, ElfSection>,
                +strtab: String, +symbase: U32, +syment: U32, +libs: List<&2, Link>,
                +rela: Bool, +acc: List<&2, Reloc>) -> List<&2, Reloc>:
  match fuel:
    case Nil{}: acc
    case +s <> t:
      match s:
        case ElfSection{sec_name, sec_hdr, sec_content}:
          match sec_hdr:
            case Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                      sh_addralign, sh_entsize}:
              +nm = String.drop(sec_name, Bool.pick(Nat, rela, 5n, 4n))
              +keep = Bool.and(Bool.pick(Bool, rela, U32.is_eq(sh_type, 4), U32.is_eq(sh_type, 9)),
                             Bool.not(String.eq(nm, ".eh_frame")))
              Relocs.walk(t, h, x, secs, strtab, symbase, syment, libs, rela,
                Bool.pick(List<&2, Reloc>, keep,
                  List.append(&2, Reloc, acc,
                    Relocs.of(List.range(U32.to_nat(Secs.count(s))), h, x, secs, strtab, symbase,
                              syment, libs, s, Secs.find(secs, nm, 4294967295))),
                  acc))

# ===========================================================================
# elf_loader, `elf.py:15-53`.
# ===========================================================================

def elf_loader(+h: String, +e: Ehdr, +x: Bool, +force: U32,
               +libs: List<&2, Link>) -> ElfImage:
  +b = Built.of(Sections.build(h, e, x), force)
  +secs = Built.secs(b)
  +sym = Sections.at_sec(secs, Secs.symtab(secs, 0, 4294967295))
  +str = ElfSection.content(Sections.at_sec(secs, Secs.link(sym)))
  +off = Secs.off(sym)
  +ent = Secs.ent(sym)
  ElfImage{Img.body(Built.img(b)), secs,
           List.append(&2, Reloc, Relocs.walk(secs, h, x, secs, str, off, ent, libs, False{}, Nil{}),
                       Relocs.walk(secs, h, x, secs, str, off, ent, libs, True{}, Nil{}))}

def elf_image_body(+e: ElfImage) -> String:
  match e:
    case ElfImage{ei_hex, ei_secs, ei_relocs}: ei_hex

def elf_image_secs(+e: ElfImage) -> List<&2, ElfSection>:
  match e:
    case ElfImage{ei_hex, ei_secs, ei_relocs}: ei_secs

def elf_image_relocs(+e: ElfImage) -> List<&2, Reloc>:
  match e:
    case ElfImage{ei_hex, ei_secs, ei_relocs}: ei_relocs

def elf_image_len(+e: ElfImage) -> U32: Blob.nbytes(elf_image_body(e))

# ===========================================================================
# relocate, `elf.py:59-88`. THE NINE ARMS: `R_X86_64_PC32` 2, `PLT32` 4,
# `R_AARCH64_ADR_PREL_PG_HI21` 275, `ADD_ABS_LO12_NC` 277, `LDST16/32/64/128`
# 284/285/286/299, `CALL26`/`JUMP26` 283/282.
# ===========================================================================

# AN ADDRESS IS UNSIGNED: `elf.py:59` sees a Python int and `H.i64_of_i32` would
# sign-extend `0x80001000` into a negative number, which is the one place the
# "far" fixtures live.
def Jit.addr(+v: U32) -> H.I64: H.i64_of_hi_lo(0, v)

def Jit.in32(+d: H.I64) -> Bool:
  Bool.and(H.i64_le(H.i64_of_i32(2147483648), d), H.i64_le(d, H.i64_of_i32(2147483647)))

def Jit.in26(+d: H.I64) -> Bool:
  Bool.and(H.i64_le(H.i64_of_i32(4261412864), d), H.i64_le(d, H.i64_of_i32(134217724)))

# `elf.py:72`'s `(tgt & ~0xFFF) - (ploc & ~0xFFF)`, whose LOW 32 BITS are all the
# two `getbits` calls can see.
def Jit.pg(+tgt: U32, +at: U32) -> U32:
  U32.sub(U32.and(tgt, 4294963200), U32.and(at, 4294963200))

def i_hex(+i: Img) -> String:
  match i:
    case Img{im_hex}: im_hex

def Jit.instr(+i: Img, +at: U32) -> U32: Blob.u32(i_hex(i), at)

# THE TRAMPOLINES, `elf.py:67`'s `struct.pack("<HIQ", 0x25FF, 0, tgt-addend)` and
# `elf.py:82`'s `struct.pack("<IIQ", 0x58000051, 0xD61F0220, tgt)` (padded to 4).
def Jit.tramp_x86(+d: H.I64) -> String:
  String.concat(["ff2500000000", Hex.le4(H.lo32(d)), Hex.le4(H.hi32(d))])

def Jit.tramp_arm(+tgt: U32) -> String:
  String.concat(["5100005820021fd6", Hex.le4(tgt), "00000000"])

# `elf.py:64-68`: in range the word is `i2u(32, tgt-ploc-base)`, out of range a
# trampoline is PRINTED to the image and the word points at it.
def Jit.pl32(+i: Img, +base: U32, +at: U32, +tgt: U32, +addend: U32) -> Img:
  +t = Jit.tramp_x86(H.i64_sub(Jit.addr(tgt), Jit.addr(addend)))
  Bool.pick(Img,
    Jit.in32(H.i64_sub(H.i64_sub(Jit.addr(tgt), Jit.addr(at)), Jit.addr(base))),
    Img.write(i, at, Hex.le4(U32.sub(U32.sub(tgt, at), base))),
    Img.write(Img.put(i, t), at,
      Hex.le4(U32.sub(U32.add(U32.add(Img.len(i), Blob.nbytes(t)), addend), U32.add(at, 14)))))

# `elf.py:79-83`: in range the word keeps the instruction and gains the delta's
# bits 2..26, out of range a padded `LDR x17, 8` / `BR x17` pair is PRINTED.
def Jit.call26(+i: Img, +base: U32, +at: U32, +tgt: U32) -> Img:
  +t = String.concat([Img.zeros(U32.to_nat(U32.mod(U32.sub(4, U32.mod(Img.len(i), 4)), 4))),
                      Jit.tramp_arm(tgt)])
  +len = U32.add(Img.len(i), Blob.nbytes(t))
  Bool.pick(Img,
    Jit.in26(H.i64_sub(H.i64_sub(Jit.addr(tgt), Jit.addr(at)), Jit.addr(base))),
    Img.write(i, at, Hex.le4(U32.or(Jit.instr(i, at),
                                    H.getbits(U32.sub(U32.sub(tgt, at), base), 2n, 27n)))),
    Img.write(Img.put(i, t), at, Hex.le4(U32.or(Jit.instr(i, at),
                                    H.getbits(U32.sub(U32.sub(len, at), 16), 2n, 27n)))))

# ONE reloc, PATCHED. An unknown type leaves the instruction unchanged, where
# `elf.py:84` raises NotImplementedError -- the port has no error channel.
def Jit.one(+i: Img, +base: U32, +r: Reloc) -> Img:
  match r:
    case Reloc{rl_at, rl_tgt, rl_type, rl_addend}:
      match rl_type:
        case 2: Img.write(i, rl_at, Hex.le4(U32.sub(U32.add(rl_tgt, rl_addend), rl_at)))
        case 4: Jit.pl32(i, base, rl_at, U32.add(rl_tgt, rl_addend), rl_addend)
        case 275:
          Img.write(i, rl_at, Hex.le4(U32.or(Jit.instr(i, rl_at),
             U32.or(U32.shln(H.getbits(Jit.pg(U32.add(rl_tgt, rl_addend), rl_at), 12n, 13n), 29n),
                    U32.shln(H.getbits(Jit.pg(U32.add(rl_tgt, rl_addend), rl_at), 14n, 32n), 5n)))))
        case 277: Img.write(i, rl_at, Hex.le4(U32.or(Jit.instr(i, rl_at),
                          U32.shln(H.getbits(U32.add(rl_tgt, rl_addend), 0n, 11n), 10n))))
        case 284: Img.write(i, rl_at, Hex.le4(U32.or(Jit.instr(i, rl_at),
                          U32.shln(H.getbits(U32.add(rl_tgt, rl_addend), 1n, 11n), 10n))))
        case 285: Img.write(i, rl_at, Hex.le4(U32.or(Jit.instr(i, rl_at),
                          U32.shln(H.getbits(U32.add(rl_tgt, rl_addend), 2n, 11n), 10n))))
        case 286: Img.write(i, rl_at, Hex.le4(U32.or(Jit.instr(i, rl_at),
                          U32.shln(H.getbits(U32.add(rl_tgt, rl_addend), 3n, 11n), 10n))))
        case 299: Img.write(i, rl_at, Hex.le4(U32.or(Jit.instr(i, rl_at),
                          U32.shln(H.getbits(U32.add(rl_tgt, rl_addend), 4n, 11n), 10n))))
        case 282: Jit.call26(i, base, rl_at, U32.add(rl_tgt, rl_addend))
        case 283: Jit.call26(i, base, rl_at, U32.add(rl_tgt, rl_addend))
        case _: i

def Jit.go(+xs: List<&2, Reloc>, +i: Img, +base: U32) -> Img:
  match xs:
    case Nil{}: i
    case +r <> t: Jit.go(t, Jit.one(i, base, r), base)

def jit_loader(+e: ElfImage, +base: U32) -> Img:
  match e:
    case ElfImage{ei_hex, ei_secs, ei_relocs}: Jit.go(ei_relocs, Img{ei_hex}, base)
