# gates/fixtures/elf.bend -- the instrument moved out of `tinybendygrad/runtime/support/elf.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/elf.bend as P
import ./../../tinybendygrad/helpers.bend as H

def Blob.hexlen(h: String) -> U32: U32.from_nat(String.length(h))

def Blob.nbytes(h: String) -> U32: U32.div(Blob.hexlen(h), 2)

def Blob.slice(+h: String, +off: U32, +n: U32) -> String:
  String.take(String.drop(h, U32.to_nat(U32.mul(off, 2))), U32.to_nat(U32.mul(n, 2)))

def Hex.digit(n: Nat) -> String:
  String.from_list([Maybe.default(&2, Char, List.get(&2, Char, String.to_list("0123456789abcdef"), n),
                                  Char.from_u32(48))])

def Hex.nib(+v: U32, k: Nat) -> String: Hex.digit(U32.to_nat(U32.and(U32.shrn(v, k), 15)))

def Hex.byte(+v: U32) -> String: String.concat([Hex.nib(v, 4n), Hex.nib(v, 0n)])

def Hex.le4(+v: U32) -> String:
  String.concat([Hex.byte(v), Hex.byte(U32.shrn(v, 8n)), Hex.byte(U32.shrn(v, 16n)),
                 Hex.byte(U32.shrn(v, 24n))])

def EI_CLASS() -> U32: 4

def Sym.at(+h: String, +base: U32, +x: Bool) -> P.Sym:
  match x:
    case True{}:
      P.Sym{P.Blob.u32(h, base), P.Blob.u8(h, U32.add(base, 4)), P.Blob.u8(h, U32.add(base, 5)),
          P.Blob.u16(h, U32.add(base, 6)), P.Blob.u32(h, U32.add(base, 8)),
          P.Blob.u32(h, U32.add(base, 16))}
    case False{}:
      P.Sym{P.Blob.u32(h, base), P.Blob.u8(h, U32.add(base, 12)), P.Blob.u8(h, U32.add(base, 13)),
          P.Blob.u16(h, U32.add(base, 14)), P.Blob.u32(h, U32.add(base, 4)),
          P.Blob.u32(h, U32.add(base, 8))}

def Rel.stride(+x: Bool, +rela: Bool) -> U32:
  Bool.pick(U32, x, Bool.pick(U32, rela, 24, 16), Bool.pick(U32, rela, 12, 8))

def Rel.at(+h: String, +base: U32, +i: U32, +x: Bool, +rela: Bool) -> P.Rel:
  match x:
    case True{}:
      +at = U32.add(base, U32.mul(i, Rel.stride(x, rela)))
      P.Rel{P.Blob.u32(h, at), P.Blob.u32(h, U32.add(at, 12)), P.Blob.u32(h, U32.add(at, 8)),
          Bool.pick(U32, rela, P.Blob.u32(h, U32.add(at, 16)), 0)}
    case False{}:
      +at = U32.add(base, U32.mul(i, Rel.stride(x, rela)))
      P.Rel{P.Blob.u32(h, at), U32.shrn(P.Blob.u32(h, U32.add(at, 4)), 8n),
          U32.and(P.Blob.u32(h, U32.add(at, 4)), 255),
          Bool.pick(U32, rela, P.Blob.u32(h, U32.add(at, 8)), 0)}

def magic_ok(+h: String) -> Bool: U32.is_eq(P.Blob.u32(h, 0), 1179403647)

def Str.at(fuel: Nat, +b: U32, +h: String, +base: U32, +idx: U32, +acc: String) -> String:
  match fuel:
    case 0n: acc
    case 1n+p:
      Bool.pick(String, U32.is_zero(b), acc,
        Str.at(p, P.Blob.u8(h, U32.add(base, U32.add(idx, 1))), h, base, U32.add(idx, 1),
               String.concat([acc, String.from_list([Char.from_u32((b))])])))

def Str.tab(+h: String, +base: U32) -> String:
  Str.at(U32.to_nat(Blob.nbytes((h))), P.Blob.u8(h, base), h, base, 0, "")

def Shdr.span(+h: String, +s: P.Shdr) -> String:
  match s:
    case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
              sh_addralign, sh_entsize}: Blob.slice(h, sh_offset, sh_size)

def shstrtab(+h: String, +e: P.Ehdr, +x: Bool) -> String:
  match e:
    case P.Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize,
              e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}:
      Shdr.span(h, Maybe.default(&2, P.Shdr, List.get(&2, P.Shdr, (P.Secs.of(List.range(U32.to_nat(e_shnum)), h, e_shoff, x)), U32.to_nat((e_shstrndx))), P.Shdr{0, 0, 0, 0, 0, 0, 0, 0, 0, 0}))

def Secs.one(+h: String, +sstr: String, +s: P.Shdr) -> P.ElfSection:
  match s:
    case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
              sh_addralign, sh_entsize}:
      P.ElfSection{Str.tab(sstr, sh_name), s, Blob.slice(h, sh_offset, sh_size)}

def Secs.build(fuel: List<&2, Nat>, +h: String, +off: U32, +x: Bool,
               +sstr: String) -> List<&2, P.ElfSection>:
  match fuel:
    case Nil{}: Nil{}
    case +i <> t:
      List.append(&2, P.ElfSection,
        [Secs.one(h, sstr, P.Shdr.at(h, U32.add(off, U32.mul(U32.from_nat(i),
          Bool.pick(U32, x, 64, 40))), x))],
        Secs.build(t, h, off, x, sstr))

def Sections.build(+h: String, +e: P.Ehdr, +x: Bool) -> List<&2, P.ElfSection>:
  match e:
    case P.Ehdr{e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize,
              e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx}:
      Secs.build(List.range(U32.to_nat(e_shnum)), h, e_shoff, x, shstrtab(h, e, x))

def Sections.at_sec(xs: List<&2, P.ElfSection>, +i: U32) -> P.ElfSection:
  Maybe.default(&2, P.ElfSection, List.get(&2, P.ElfSection, xs, U32.to_nat(i)),
                P.ElfSection{"", P.Shdr{0, 0, 0, 0, 0, 0, 0, 0, 0, 0}, ""})

def ElfSection.content(+s: P.ElfSection) -> String:
  match s:
    case P.ElfSection{sec_name, sec_hdr, sec_content}: sec_content

def Img.len(+i: P.Img) -> U32:
  match i:
    case P.Img{im_hex}: Blob.nbytes(im_hex)

def Img.body(+i: P.Img) -> String:
  match i:
    case P.Img{im_hex}: im_hex

def Img.zeros(n: Nat) -> String: String.repeat("00", n)

def Img.pad(+i: P.Img, +align: U32) -> P.Img:
  match i:
    case P.Img{im_hex}:
      +pad = U32.mod(U32.sub(align, U32.mod(Blob.nbytes(im_hex), align)), align)
      P.Img{String.concat([im_hex, Img.zeros(U32.to_nat(pad))])}

def Img.put(+i: P.Img, +c: String) -> P.Img:
  match i:
    case P.Img{im_hex}: P.Img{String.concat([im_hex, c])}

def Img.write(+i: P.Img, +at: U32, +c: String) -> P.Img:
  match i:
    case P.Img{im_hex}:
      P.Img{String.concat([String.take(im_hex, U32.to_nat(U32.mul(at, 2))), c,
                         String.drop(im_hex, U32.to_nat(U32.mul(U32.add(at, Blob.nbytes(c)), 2)))])}

def Built.img(+b: P.Built) -> P.Img:
  match b:
    case P.Built{bl_img, bl_secs}: bl_img

def Built.secs(+b: P.Built) -> List<&2, P.ElfSection>:
  match b:
    case P.Built{bl_img, bl_secs}: bl_secs

def Built.prealloc(fuel: List<&2, P.ElfSection>, +acc: U32) -> U32:
  match fuel:
    case Nil{}: acc
    case +s <> t:
      match s:
        case P.ElfSection{sec_name, sec_hdr, sec_content}:
          match sec_hdr:
            case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                      sh_addralign, sh_entsize}:
              match sh_type:
                case 1:
                  match sh_addr:
                    case 0: Built.prealloc(t, acc)
                    case _:
                      Built.prealloc(t, Bool.pick(U32, U32.is_lt(acc, U32.add(sh_addr, sh_size)),
                                                  U32.add(sh_addr, sh_size), acc))
                case _: Built.prealloc(t, acc)

def Built.step(+b: P.Built, +s: P.ElfSection, +force: U32) -> P.Built:
  match s:
    case P.ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}:
          match sh_type:
            case 1:
              match sh_addr:
                case 0:
                  +img = Img.put(Img.pad(Built.img(b), Bool.pick(U32, U32.is_lt(sh_addralign, force),
                                                                force, sh_addralign)), sec_content)
                  P.Built{img, List.append(&2, P.ElfSection, Built.secs(b),
                    [P.ElfSection{sec_name, P.Shdr{sh_name, sh_type, sh_flags,
                         U32.sub(Img.len(img), Blob.nbytes(sec_content)), sh_offset, sh_size,
                         sh_link, sh_info, sh_addralign, sh_entsize}, sec_content}])}
                case _: P.Built{Img.write(Built.img(b), sh_addr, sec_content),
                              List.append(&2, P.ElfSection, Built.secs(b),
                                [P.ElfSection{sec_name, sec_hdr, sec_content}])}
            case _:
              P.Built{Built.img(b), List.append(&2, P.ElfSection, Built.secs(b), [s])}

def Built.go(+xs: List<&2, P.ElfSection>, +b: P.Built, +force: U32) -> P.Built:
  match xs:
    case Nil{}: b
    case +s <> t: Built.go(t, Built.step(b, s, force), force)

def Secs.type(+s: P.ElfSection) -> U32:
  match s:
    case P.ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}: sh_type

def Secs.addr(+s: P.ElfSection) -> U32:
  match s:
    case P.ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}: sh_addr

def Secs.off(+s: P.ElfSection) -> U32:
  match s:
    case P.ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}: sh_offset

def Secs.ent(+s: P.ElfSection) -> U32:
  match s:
    case P.ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}: sh_entsize

def Secs.link(+s: P.ElfSection) -> U32:
  match s:
    case P.ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}: sh_link

def Secs.count(+s: P.ElfSection) -> U32:
  match s:
    case P.ElfSection{sec_name, sec_hdr, sec_content}:
      match sec_hdr:
        case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                  sh_addralign, sh_entsize}:
          Bool.pick(U32, U32.is_zero(sh_entsize), 0, U32.div(sh_size, sh_entsize))

def Secs.find(fuel: List<&2, P.ElfSection>, +nm: String, +acc: U32) -> U32:
  match fuel:
    case Nil{}: acc
    case +s <> t:
      match s:
        case P.ElfSection{sec_name, sec_hdr, sec_content}:
          Secs.find(t, nm, Bool.pick(U32, U32.is_eq(acc, 4294967295),
            Bool.pick(U32, String.eq(nm, sec_name), Secs.addr(s), 4294967295), acc))

def Secs.symtab(fuel: List<&2, P.ElfSection>, +i: U32, +acc: U32) -> U32:
  match fuel:
    case Nil{}: acc
    case +s <> t:
      Secs.symtab(t, U32.add(i, 1), Bool.pick(U32, U32.is_eq(acc, 4294967295),
        Bool.pick(U32, U32.is_eq(Secs.type(s), 2), i, 4294967295), acc))

def link_sym(fuel: List<&2, P.Link>, +sym: String) -> U32:
  match fuel:
    case Nil{}: 0
    case +l <> t:
      match l:
        case P.Link{ln_name, ln_syms, ln_addr}:
          Bool.pick(U32, List.contains(~String, ~String.eq, ln_syms, sym), ln_addr, link_sym(t, sym))

def Reloc.tgt(+sy: P.Sym, +secs: List<&2, P.ElfSection>, +strtab: String,
              +libs: List<&2, P.Link>) -> U32:
  match sy:
    case P.Sym{sym_name, sym_info, sym_other, sym_shndx, sym_value, sym_size}:
      match sym_shndx:
        case 0: link_sym(libs, Str.tab(strtab, sym_name))
        case _: U32.add(Secs.addr(Sections.at_sec(secs, sym_shndx)), sym_value)

def Relocs.mk(+h: String, +x: Bool, +secs: List<&2, P.ElfSection>, +strtab: String, +symbase: U32,
              +syment: U32, +libs: List<&2, P.Link>, +r: P.Rel, +trg: U32) -> P.Reloc:
  match r:
    case P.Rel{rel_at, rel_sym, rel_type, rel_addend}:
      P.Reloc{U32.add(trg, rel_at),
            Reloc.tgt(Sym.at(h, U32.add(symbase, U32.mul(rel_sym, syment)), x), secs, strtab, libs),
            rel_type, rel_addend}

def Relocs.of(fuel: List<&2, Nat>, +h: String, +x: Bool, +secs: List<&2, P.ElfSection>,
              +strtab: String, +symbase: U32, +syment: U32, +libs: List<&2, P.Link>,
              +s: P.ElfSection, +trg: U32) -> List<&2, P.Reloc>:
  match fuel:
    case Nil{}: Nil{}
    case +i <> t:
      List.append(&2, P.Reloc,
        [Relocs.mk(h, x, secs, strtab, symbase, syment, libs,
                   Rel.at(h, Secs.off(s), U32.from_nat(i), x, U32.is_eq(Secs.type(s), 4)), trg)],
        Relocs.of(t, h, x, secs, strtab, symbase, syment, libs, s, trg))

def Relocs.walk(fuel: List<&2, P.ElfSection>, +h: String, +x: Bool, +secs: List<&2, P.ElfSection>,
                +strtab: String, +symbase: U32, +syment: U32, +libs: List<&2, P.Link>,
                +rela: Bool, +acc: List<&2, P.Reloc>) -> List<&2, P.Reloc>:
  match fuel:
    case Nil{}: acc
    case +s <> t:
      match s:
        case P.ElfSection{sec_name, sec_hdr, sec_content}:
          match sec_hdr:
            case P.Shdr{sh_name, sh_type, sh_flags, sh_addr, sh_offset, sh_size, sh_link, sh_info,
                      sh_addralign, sh_entsize}:
              +nm = String.drop(sec_name, Bool.pick(Nat, rela, 5n, 4n))
              +keep = Bool.and(Bool.pick(Bool, rela, U32.is_eq(sh_type, 4), U32.is_eq(sh_type, 9)),
                             Bool.not(String.eq(nm, ".eh_frame")))
              Relocs.walk(t, h, x, secs, strtab, symbase, syment, libs, rela,
                Bool.pick(List<&2, P.Reloc>, keep,
                  List.append(&2, P.Reloc, acc,
                    Relocs.of(List.range(U32.to_nat(Secs.count(s))), h, x, secs, strtab, symbase,
                              syment, libs, s, Secs.find(secs, nm, 4294967295))),
                  acc))

def elf_loader(+h: String, +e: P.Ehdr, +x: Bool, +force: U32,
               +libs: List<&2, P.Link>) -> P.ElfImage:
  +b = Built.go((Sections.build(h, e, x)), P.Built{P.Img{Img.zeros(U32.to_nat(Built.prealloc((Sections.build(h, e, x)), 0)))}, Nil{}}, force)
  +secs = Built.secs(b)
  +sym = Sections.at_sec(secs, Secs.symtab(secs, 0, 4294967295))
  +str = ElfSection.content(Sections.at_sec(secs, Secs.link(sym)))
  +off = Secs.off(sym)
  +ent = Secs.ent(sym)
  P.ElfImage{Img.body(Built.img(b)), secs,
           List.append(&2, P.Reloc, Relocs.walk(secs, h, x, secs, str, off, ent, libs, False{}, Nil{}),
                       Relocs.walk(secs, h, x, secs, str, off, ent, libs, True{}, Nil{}))}

def Jit.addr(+v: U32) -> H.I64: H.i64_of_hi_lo(0, v)

def Jit.pg(+tgt: U32, +at: U32) -> U32:
  U32.sub(U32.and(tgt, 4294963200), U32.and(at, 4294963200))

def i_hex(+i: P.Img) -> String:
  match i:
    case P.Img{im_hex}: im_hex

def Jit.instr(+i: P.Img, +at: U32) -> U32: P.Blob.u32(i_hex(i), at)

def Jit.pl32(+i: P.Img, +base: U32, +at: U32, +tgt: U32, +addend: U32) -> P.Img:
  +t = String.concat(["ff2500000000", Hex.le4(H.lo32((H.i64_sub(Jit.addr(tgt), Jit.addr(addend))))), Hex.le4(H.hi32((H.i64_sub(Jit.addr(tgt), Jit.addr(addend)))))])
  Bool.pick(P.Img,
    Bool.and(H.i64_le(H.i64_of_i32(2147483648), (H.i64_sub(H.i64_sub(Jit.addr(tgt), Jit.addr(at)), Jit.addr(base)))), H.i64_le((H.i64_sub(H.i64_sub(Jit.addr(tgt), Jit.addr(at)), Jit.addr(base))), H.i64_of_i32(2147483647))),
    Img.write(i, at, Hex.le4(U32.sub(U32.sub(tgt, at), base))),
    Img.write(Img.put(i, t), at,
      Hex.le4(U32.sub(U32.add(U32.add(Img.len(i), Blob.nbytes(t)), addend), U32.add(at, 14)))))

def Jit.call26(+i: P.Img, +base: U32, +at: U32, +tgt: U32) -> P.Img:
  +t = String.concat([Img.zeros(U32.to_nat(U32.mod(U32.sub(4, U32.mod(Img.len(i), 4)), 4))),
                      String.concat(["5100005820021fd6", Hex.le4(tgt), "00000000"])])
  +len = U32.add(Img.len(i), Blob.nbytes(t))
  Bool.pick(P.Img,
    Bool.and(H.i64_le(H.i64_of_i32(4261412864), (H.i64_sub(H.i64_sub(Jit.addr(tgt), Jit.addr(at)), Jit.addr(base)))), H.i64_le((H.i64_sub(H.i64_sub(Jit.addr(tgt), Jit.addr(at)), Jit.addr(base))), H.i64_of_i32(134217724))),
    Img.write(i, at, Hex.le4(U32.or(Jit.instr(i, at),
                                    H.getbits(U32.sub(U32.sub(tgt, at), base), 2n, 27n)))),
    Img.write(Img.put(i, t), at, Hex.le4(U32.or(Jit.instr(i, at),
                                    H.getbits(U32.sub(U32.sub(len, at), 16), 2n, 27n)))))

def Jit.one(+i: P.Img, +base: U32, +r: P.Reloc) -> P.Img:
  match r:
    case P.Reloc{rl_at, rl_tgt, rl_type, rl_addend}:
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

def Jit.go(+xs: List<&2, P.Reloc>, +i: P.Img, +base: U32) -> P.Img:
  match xs:
    case Nil{}: i
    case +r <> t: Jit.go(t, Jit.one(i, base, r), base)

def jit_loader(+e: P.ElfImage, +base: U32) -> P.Img:
  match e:
    case P.ElfImage{ei_hex, ei_secs, ei_relocs}: Jit.go(ei_relocs, P.Img{ei_hex}, base)
