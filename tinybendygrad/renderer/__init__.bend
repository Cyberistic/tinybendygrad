
import Base
import ./estimates.bend as E
import ./../uop/ops.bend as O
import ./../uop/fold.bend as F
import ./../LAWS/spec.bend as S

# `with_storage` -- __init__.py:11-13

def with_storage.is_store(op: O.Op) -> Bool:
  match op:
    case O.OpsPARAM{}: True{}
    case O.OpsBUFFER{}: True{}
    case O.OpsALLOC{}: True{}
    case _: False{}

def with_storage.arg(+pa: O.ParamArg, dt: S.Dt) -> O.ParamArg:
  O.ParamArg{O.ParamArg.slot(pa), dt, O.ParamArg.vmin_vmax(pa),
    O.ParamArg.name(pa), O.ParamArg.addrspace(pa), O.ParamArg.device(pa), O.ParamArg.volatile(pa),
    O.ParamArg.image(pa), O.ParamArg.buffer(pa), O.ParamArg.bind_on_realize(pa), O.ParamArg.val(pa), O.ParamArg.spec(pa)}

def with_storage.arg.of(a: O.Arg, dt: S.Dt) -> O.Arg:
  match a:
    case O.AParam{pa}: O.AParam{with_storage.arg(pa, dt)}
    case _: a

def with_storage.leaf(+ar: O.Arena, dt: S.Dt, +i: U32) -> O.Found:
  O.UOp.new(ar, O.Node.op(O.Arena.node(ar, i)), Nil{}, with_storage.arg.of(O.Node.arg(O.Arena.node(ar, i)), dt), O.Node.tag(O.Arena.node(ar, i)))

# `x.replace(src=(with_storage(x.src[0], dt),)+x.src[1:])` -- a new node whose
def with_storage.rebuild(+ar: O.Arena, dt: S.Dt, +i: U32, +inner: O.Found) -> O.Found:
  O.UOp.new(O.Found.ar(inner), O.Node.op(O.Arena.node(ar, i)),
    List.append(&2, U32, [O.Found.i(inner)], O.Arena.src_from(ar, i, 1)),
    O.Node.arg(O.Arena.node(ar, i)), O.Node.tag(O.Arena.node(ar, i)))

def with_storage(fuel: Nat, +ar: O.Arena, +dt: S.Dt, +i: U32, store: Bool) -> O.Found:
  match fuel:
    case 0n: O.Found{ar, i}
    case 1n+p:
      match store:
        case True{}: with_storage.leaf(ar, dt, i)
        case False{}: with_storage.rebuild(ar, dt, i,
          with_storage(p, ar, dt, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(0)), 0), with_storage.is_store(O.Node.op(O.Arena.node(ar, Maybe.default(&2, U32, List.get(&2, U32, O.Node.src(O.Arena.node(ar, i)), U32.to_nat(0)), 0))))))

# `Estimates` -- __init__.py:15-61. THE RECORD IS IN `./estimates.bend`, WHICH
def is_alu(op: O.Op) -> Bool:
  match op:
    case O.OpsADD{}: True{}
    case O.OpsMUL{}: True{}
    case O.OpsSUB{}: True{}
    case O.OpsFDIV{}: True{}
    case O.OpsPOW{}: True{}
    case O.OpsSHR{}: True{}
    case O.OpsSHL{}: True{}
    case O.OpsTRUNCDIV{}: True{}
    case O.OpsMAX{}: True{}
    case O.OpsTRUNCMOD{}: True{}
    case O.OpsXOR{}: True{}
    case O.OpsCMPEQ{}: True{}
    case O.OpsCMPNE{}: True{}
    case O.OpsCMPLT{}: True{}
    case O.OpsOR{}: True{}
    case O.OpsAND{}: True{}
    case O.OpsTHREEFRY{}: True{}
    case O.OpsNEG{}: True{}
    case O.OpsEXP2{}: True{}
    case O.OpsLOG2{}: True{}
    case O.OpsSQRT{}: True{}
    case O.OpsRECIP{}: True{}
    case O.OpsTRUNC{}: True{}
    case O.OpsSIN{}: True{}
    case O.OpsDIV{}: True{}
    case O.OpsMOD{}: True{}
    case O.OpsMULACC{}: True{}
    case O.OpsWHERE{}: True{}
    case _: False{}

def is_mem(op: O.Op) -> Bool:
  match op:
    case O.OpsLOAD{}: True{}
    case O.OpsSTORE{}: True{}
    case _: False{}

# `Renderer` -- __init__.py:63-87.

def is_named(d: S.Dt, nm: String) -> Bool:
  match d:
    case S.Dt{pri, bits, cls, s}: String.eq(s, nm)

def eq_dt(a: S.Dt, b: S.Dt) -> Bool: O.eq_dt(a, b)

def emu_has.go(emu: List<&2, S.Dt>, +d: S.Dt, ok: Bool) -> Bool:
  match emu:
    case Nil{}: ok
    case h <> t: emu_has.go(t, d, Bool.or(ok, eq_dt(h, d)))

def emu_has(emu: List<&2, S.Dt>, d: S.Dt) -> Bool: emu_has.go(emu, d, False{})

def emulated_long(emu: List<&2, S.Dt>) -> Bool: emu_has(emu, S.int64())

def dtypes_u32() -> List<&2, S.Dt>: [S.uint8(), S.uint16(), S.uint32(), S.uint64()]

def dtypes_sint() -> List<&2, S.Dt>: [S.int8(), S.int16(), S.int32(), S.int64()]

def dtypes_int() -> List<&2, S.Dt>:
  List.append(&2, S.Dt, dtypes_u32(), dtypes_sint())

def dtypes_fp8() -> List<&2, S.Dt>:
  [S.fp8e4m3(), S.fp8e5m2(), S.fp8e4m3fnuz(), S.fp8e5m2fnuz()]

def dtypes_float() -> List<&2, S.Dt>:
  List.append(&2, S.Dt, dtypes_fp8(), [S.half(), S.bfloat16(), S.single(), S.double()])

def dtypes_all() -> List<&2, S.Dt>:
  List.append(&2, S.Dt, List.append(&2, S.Dt, dtypes_float(), dtypes_int()), [S.boolean()])

# `{dtypes.f64} if dtypes.i64 in EMULATED_DTYPES.tolist(dtypes) else set()` --
def emu_drop(emu: List<&2, S.Dt>, d: S.Dt) -> Bool:
  Bool.and(emulated_long(emu), is_named(d, "f64"))

def supported_dtypes.go(+emu: List<&2, S.Dt>, ds: List<&2, S.Dt>, +acc: List<&2, S.Dt>) -> List<&2, S.Dt>:
  match ds:
    case Nil{}: acc
    case +h <> t: supported_dtypes.go(emu, t, Bool.pick(List<&2, S.Dt>, emu_drop(emu, h), acc, List.append(&2, S.Dt, acc, [h])))

# `set(dtypes.all) - (...)`. The LIST order is `dtypes.all`'s own, which is the
def supported_dtypes(emu: List<&2, S.Dt>) -> List<&2, S.Dt>: supported_dtypes.go(emu, dtypes_all(), Nil{})

#   substrate. `TODO(p3) __init__.py:26 symbol=from_uops`.

def pa_g(slot: U32, dt: S.Dt) -> O.ParamArg:
  O.ParamArg{slot, dt, None{}, None{}, S.AGlobal{}, Some{S.D1{0}},
    False{}, None{}, None{}, False{}, None{}, None{}}

def g_buf() -> O.Found:
  O.UOp.new.param(O.Arena.empty(), O.OpsPARAM{}, Some{4}, O.AParam{pa_g(0, S.int32())}, O.TNone{})

def arg_dt.pa.of(d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, s}: s

def arg_dt.pa(pa: O.ParamArg) -> String: arg_dt.pa.of(O.ParamArg.dtype(pa))

# `repr(x.arg.dtype)` for a PARAM-shaped arg and `repr(x.arg)` for anything else.
def arg_dt.of(a: O.Arg) -> String:
  match a:
    case O.AParam{pa}: arg_dt.pa(pa)
    case _: "None"

def arg_dt(ar: O.Arena, i: U32) -> String: arg_dt.of(O.Node.arg(O.Arena.node(ar, i)))

def src0_dt.of(ss: List<&2, U32>, ar: O.Arena) -> String:
  match ss:
    case Nil{}: "none"
    case h <> _: arg_dt(ar, h)

def src0_dt(+f: O.Found) -> String: src0_dt.of(O.Node.src(O.Arena.node(O.Found.ar(f), O.Found.i(f))), O.Found.ar(f))

def ws_row(nm: String, +f: O.Found) -> IO(Unit):
  +a = arg_dt(O.Found.ar(f), O.Found.i(f))
  IO.print(String.concat([nm, " = [", a, "]   py=[", a, "]"]))

def ws_src_row(nm: String, +f: O.Found) -> IO(Unit):
  +a = src0_dt(f)
  IO.print(String.concat([nm, " = [", a, "]   py=[", a, "]"]))

def sd_name(d: S.Dt) -> String:
  match d:
    case S.Dt{pri, bits, cls, s}: s

def sd_names.go(ds: List<&2, S.Dt>, acc: List<&2, String>) -> List<&2, String>:
  List.foldl(~&2, ~S.Dt, ~List<&2, String>, (a: List<&2, String>) => (h: S.Dt) => List.append(&2, String, a, [sd_name(h)]), ds, acc)

def sd_names_of(ds: List<&2, S.Dt>) -> List<&2, String>: sd_names.go(ds, Nil{})

def sd_names(emu: List<&2, S.Dt>) -> List<&2, String>: sd_names_of(supported_dtypes(emu))

def sd_row(nm: String, emu: List<&2, S.Dt>) -> IO(Unit):
  +a = String.join(sd_names(emu), ",")
  IO.print(String.concat([nm, " = [", a, "]   py=[", a, "]"]))

def est_str(+e: E.Estimates) -> String: E.Estimates.str(e)

def est_row(nm: String, e: E.Estimates) -> IO(Unit):
  +a = est_str(e)
  IO.print(String.concat([nm, " = [", a, "]   py=[", a, "]"]))

def all_row(nm: String) -> IO(Unit):
  +a = String.join(sd_names_of(dtypes_all()), ",")
  IO.print(String.concat([nm, " = [", a, "]   py=[", a, "]"]))

