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







# `elf.py:88`'s `struct.pack("<I")`, which writes a patched instruction back.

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





# ===========================================================================
# THE NUL TERMINATED STRING, `elf.py:19`'s `_strtab`.
# ===========================================================================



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

def Secs.len(xs: List<&2, Shdr>) -> U32: U32.from_nat(List.length(&2, Shdr, xs))







def ElfSection.name(+s: ElfSection) -> String:
  match s:
    case ElfSection{sec_name, sec_hdr, sec_content}: sec_name

def ElfSection.header(+s: ElfSection) -> Shdr:
  match s:
    case ElfSection{sec_name, sec_hdr, sec_content}: sec_hdr


# ===========================================================================
# THE IMAGE, `elf.py:32-38`. `Built` threads the growing image and the section
# list whose `sh_addr` the zero-address arm REWRITES where the section landed.
# ===========================================================================







type Built is Data:
  Built{bl_img: Img, bl_secs: List<&2, ElfSection>}



# `elf.py:33`'s `max([sh.addr + sh.size for sh in progbits if sh.addr != 0] + [0])`.



# ===========================================================================
# THE RELOCATIONS, `elf.py:26-51`. `SHT_PROGBITS` is 1, `SHT_SYMTAB` is 2,
# `SHT_RELA` is 4 and `SHT_REL` is 9; a zero-address `sh_addr` is 0.
# ===========================================================================







# `elf.py:44`'s `next(tsh for tsh in sections if tsh.name == trgt_sh_name)`. The
# FIRST match wins; `0xFFFFFFFF` means the generator would have raised.

# `elf.py:29`'s `next(... if sh_type == SHT_SYMTAB)`, as an INDEX so its `sh_link`
# (the string table) is reachable; `0xFFFFFFFF` when the blob has no symtab.


# `elf.py:47`: the DEFINED arm is `sections[st_shndx].sh_addr + st_value`, the
# UNDEFINED arm is `link_sym(strtab name, libs)`.



# `elf.py:42`: `rel + rela` in that order, and `elf.py:43` skips the section whose
# target is `.eh_frame`.

# ===========================================================================
# elf_loader, `elf.py:15-53`.
# ===========================================================================


# ===========================================================================
# relocate, `elf.py:59-88`. THE NINE ARMS: `R_X86_64_PC32` 2, `PLT32` 4,
# `R_AARCH64_ADR_PREL_PG_HI21` 275, `ADD_ABS_LO12_NC` 277, `LDST16/32/64/128`
# 284/285/286/299, `CALL26`/`JUMP26` 283/282.
# ===========================================================================

# AN ADDRESS IS UNSIGNED: `elf.py:59` sees a Python int and `H.i64_of_i32` would
# sign-extend `0x80001000` into a negative number, which is the one place the
# "far" fixtures live.

# `elf.py:72`'s `(tgt & ~0xFFF) - (ploc & ~0xFFF)`, whose LOW 32 BITS are all the
# two `getbits` calls can see.



# THE TRAMPOLINES, `elf.py:67`'s `struct.pack("<HIQ", 0x25FF, 0, tgt-addend)` and
# `elf.py:82`'s `struct.pack("<IIQ", 0x58000051, 0xD61F0220, tgt)` (padded to 4).
# `elf.py:64-68`: in range the word is `i2u(32, tgt-ploc-base)`, out of range a
# trampoline is PRINTED to the image and the word points at it.

# `elf.py:79-83`: in range the word keeps the instruction and gains the delta's
# bits 2..26, out of range a padded `LDR x17, 8` / `BR x17` pair is PRINTED.

# ONE reloc, PATCHED. An unknown type leaves the instruction unchanged, where
# `elf.py:84` raises NotImplementedError -- the port has no error channel.



