import Base
import ./../LAWS/spec.bend as S
import ./../dtype.bend as DT
import ./../helpers.bend as H
import ./../tensor.bend as T
import ./../uop/ops.bend as O

#     the WIRE TYPE table (onnx.py:40-45 symbol=WireType); the nine `Domain` members (onnx.py:40-51 symbol=Domain) and

def onx_wt(c: U32) -> Maybe<&1, String>:
  match c:
    case 5: Some{"FIXED32"}
    case 4: Some{"END_GROUP"}
    case 3: Some{"START_GROUP"}
    case 2: Some{"LENGTH_DELIMITED"}
    case 1: Some{"FIXED64"}
    case 0: Some{"VARINT"}
    case _: None{}

def onx_wt.of(m: Maybe<&1, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "-"

def onx_wt_name(c: U32) -> String: onx_wt.of(onx_wt(c))

def onx_wt_rev(nm: String) -> Maybe<&1, U32>:
  match nm:
    case "VARINT": Some{0}
    case "FIXED64": Some{1}
    case "LENGTH_DELIMITED": Some{2}
    case "START_GROUP": Some{3}
    case "END_GROUP": Some{4}
    case "FIXED32": Some{5}
    case _: None{}

def onx_wt_rev.of(m: Maybe<&1, U32>) -> U32:
  match m:
    case Some{c}: c
    case None{}: 0

def onx_wt_code(nm: String) -> U32: onx_wt_rev.of(onx_wt_rev(nm))

# `AttributeType(enum.IntEnum)` -- onnx.py:20-27, and `to_field_name` (:27),

def onx_at_field(t: U32) -> Maybe<&1, String>:
  match t:
    case 8: Some{"strings"}
    case 7: Some{"ints"}
    case 6: Some{"floats"}
    case 5: Some{"g"}
    case 4: Some{"t"}
    case 3: Some{"s"}
    case 2: Some{"i"}
    case 1: Some{"f"}
    case _: None{}

def onx_at_field.of(m: Maybe<&1, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "-"

def onx_at_field_of(t: U32) -> String: onx_at_field.of(onx_at_field(t))

def onx_at_name(t: U32) -> Maybe<&1, String>:
  match t:
    case 8: Some{"STRINGS"}
    case 7: Some{"INTS"}
    case 6: Some{"FLOATS"}
    case 5: Some{"GRAPH"}
    case 4: Some{"TENSOR"}
    case 3: Some{"STRING"}
    case 2: Some{"INT"}
    case 1: Some{"FLOAT"}
    case _: None{}

def onx_at_name.of(m: Maybe<&1, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "-"

def onx_at_name_of(t: U32) -> String: onx_at_name.of(onx_at_name(t))

def onx_at_rev(f: String) -> Maybe<&1, U32>:
  match f:
    case "f": Some{1}
    case "i": Some{2}
    case "s": Some{3}
    case "t": Some{4}
    case "g": Some{5}
    case "floats": Some{6}
    case "ints": Some{7}
    case "strings": Some{8}
    case _: None{}

def onx_at_rev.of(m: Maybe<&1, U32>) -> U32:
  match m:
    case Some{t}: t
    case None{}: 0

def onx_at_code(f: String) -> U32: onx_at_rev.of(onx_at_rev(f))

def onx_at_name_rev(nm: String) -> Maybe<&1, U32>:
  match nm:
    case "FLOAT": Some{1}
    case "INT": Some{2}
    case "STRING": Some{3}
    case "TENSOR": Some{4}
    case "GRAPH": Some{5}
    case "FLOATS": Some{6}
    case "INTS": Some{7}
    case "STRINGS": Some{8}
    case _: None{}

def onx_at_name_rev.of(m: Maybe<&1, U32>) -> U32:
  match m:
    case Some{t}: t
    case None{}: 0

# `OnnxDataType(enum.IntEnum)` -- onnx.py:29-37. Thirteen members with FOUR

def onx_odt_key(c: U32) -> Maybe<&1, String>:
  match c:
    case 16: Some{"bfloat16"}
    case 13: Some{"uint64"}
    case 12: Some{"uint32"}
    case 11: Some{"double"}
    case 10: Some{"float16"}
    case 9: Some{"bool"}
    case 7: Some{"int64"}
    case 6: Some{"int32"}
    case 5: Some{"int16"}
    case 4: Some{"uint16"}
    case 3: Some{"int8"}
    case 2: Some{"uint8"}
    case 1: Some{"float"}
    case _: None{}

def onx_odt_key.of(m: Maybe<&1, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "-"

def onx_odt_key_of(c: U32) -> String: onx_odt_key.of(onx_odt_key(c))

def onx_odt_name(c: U32) -> Maybe<&1, String>:
  match c:
    case 16: Some{"BFLOAT16"}
    case 13: Some{"UINT64"}
    case 12: Some{"UINT32"}
    case 11: Some{"DOUBLE"}
    case 10: Some{"FLOAT16"}
    case 9: Some{"BOOL"}
    case 7: Some{"INT64"}
    case 6: Some{"INT32"}
    case 5: Some{"INT16"}
    case 4: Some{"UINT16"}
    case 3: Some{"INT8"}
    case 2: Some{"UINT8"}
    case 1: Some{"FLOAT"}
    case _: None{}

def onx_odt_name.of(m: Maybe<&1, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "-"

def onx_odt_name_of(c: U32) -> String: onx_odt_name.of(onx_odt_name(c))

def onx_odt_rev(k: String) -> Maybe<&1, U32>:
  match k:
    case "float": Some{1}
    case "uint8": Some{2}
    case "int8": Some{3}
    case "uint16": Some{4}
    case "int16": Some{5}
    case "int32": Some{6}
    case "int64": Some{7}
    case "bool": Some{9}
    case "float16": Some{10}
    case "double": Some{11}
    case "uint32": Some{12}
    case "uint64": Some{13}
    case "bfloat16": Some{16}
    case _: None{}

def onx_odt_rev.of(m: Maybe<&1, U32>) -> U32:
  match m:
    case Some{c}: c
    case None{}: 0

def onx_odt_code(k: String) -> U32: onx_odt_rev.of(onx_odt_rev(k))

def onx_odt_name_rev(nm: String) -> Maybe<&1, U32>:
  match nm:
    case "FLOAT": Some{1}
    case "UINT8": Some{2}
    case "INT8": Some{3}
    case "UINT16": Some{4}
    case "INT16": Some{5}
    case "INT32": Some{6}
    case "INT64": Some{7}
    case "BOOL": Some{9}
    case "FLOAT16": Some{10}
    case "DOUBLE": Some{11}
    case "UINT32": Some{12}
    case "UINT64": Some{13}
    case "BFLOAT16": Some{16}
    case _: None{}

def onx_odt_name_rev.of(m: Maybe<&1, U32>) -> U32:
  match m:
    case Some{c}: c
    case None{}: 0

# `OnnxDataType.to_dtype()` -- onnx.py:37. Two defs, not one, for the reason
def onx_odt_dt.of(k: Maybe<&1, String>) -> Maybe<&1, S.Dt>:
  match k:
    case Some{s}: DT.to_dtype_of(s)
    case None{}: None{}

def onx_odt_dt(c: U32) -> Maybe<&1, S.Dt>: onx_odt_dt.of(onx_odt_key(c))

def onx_odt_dt_name.of(m: Maybe<&1, S.Dt>) -> String:
  match m:
    case Some{d}: DT.dt_name(d)
    case None{}: "-"

def onx_odt_dt_name(c: U32) -> String: onx_odt_dt_name.of(onx_odt_dt(c))

def onx_odt_dt_is.go(d: S.Dt, m: Maybe<&1, S.Dt>) -> Bool:
  match m:
    case Some{e}: O.eq_dt(e, d)
    case None{}: False{}

def onx_odt_dt_is(d: S.Dt, c: U32) -> Bool: onx_odt_dt_is.go(d, onx_odt_dt(c))

def onx_odt_of_dt.go(cs: List<&2, U32>, +d: S.Dt, +acc: U32) -> U32:
  match cs:
    case Nil{}: acc
    case +c <> t:
      onx_odt_of_dt.go(t, d, Bool.pick(U32, U32.is_eq(acc, 0),
        Bool.pick(U32, onx_odt_dt_is(d, c), c, 0), acc))

def onx_odt_of_dt(cs: List<&2, U32>, d: S.Dt) -> U32: onx_odt_of_dt.go(cs, d, 0)

# `Domain(enum.Enum)` -- onnx.py:40-51. A `Data` SUM TYPE, not a `U32` tag plus

type Dom is Data:
  DomOnnx{}
  DomOnnxMl{}
  DomTrain{}
  DomPrevTrain{}
  DomMsContrib{}
  DomMsNchwc{}
  DomMsExp{}
  DomAten{}
  DomTinygrad{}

def Dom.s(d: Dom) -> String:
  match d:
    case DomOnnx{}: "ai.onnx"
    case DomOnnxMl{}: "ai.onnx.ml"
    case DomTrain{}: "ai.onnx.training"
    case DomPrevTrain{}: "ai.onnx.preview.training"
    case DomMsContrib{}: "com.microsoft"
    case DomMsNchwc{}: "com.microsoft.nchwc"
    case DomMsExp{}: "com.microsoft.experimental"
    case DomAten{}: "org.pytorch.aten"
    case _: "org.tinygrad"

def Dom.n(d: Dom) -> String:
  match d:
    case DomOnnx{}: "ONNX"
    case DomOnnxMl{}: "ONNX_ML"
    case DomTrain{}: "AI_ONNX_TRAINING"
    case DomPrevTrain{}: "AI_ONNX_PREVIEW_TRAINING"
    case DomMsContrib{}: "MICROSOFT_CONTRIB_OPS"
    case DomMsNchwc{}: "MICROSOFT_NCHWC"
    case DomMsExp{}: "MICROSOFT_EXPERIMENTAL"
    case DomAten{}: "PYTORCH_ATEN"
    case _: "TINYGRAD"

# `Domain.from_onnx` -- :51
def onx_dom(s: String) -> Maybe<&1, Dom>:
  match s:
    case "": Some{DomOnnx{}}
    case "ai.onnx": Some{DomOnnx{}}
    case "ai.onnx.ml": Some{DomOnnxMl{}}
    case "ai.onnx.training": Some{DomTrain{}}
    case "ai.onnx.preview.training": Some{DomPrevTrain{}}
    case "com.microsoft": Some{DomMsContrib{}}
    case "com.microsoft.nchwc": Some{DomMsNchwc{}}
    case "com.microsoft.experimental": Some{DomMsExp{}}
    case "org.pytorch.aten": Some{DomAten{}}
    case "org.tinygrad": Some{DomTinygrad{}}
    case _: None{}

def onx_dom.of(m: Maybe<&1, Dom>) -> Dom:
  match m:
    case Some{d}: d
    case None{}: DomOnnx{}

def onx_dom_is_training(d: Dom) -> Bool:
  match d:
    case DomTrain{}: True{}
    case DomPrevTrain{}: True{}
    case _: False{}

# `required_input_python_consts` -- onnx.py:272-279. Thirty-eight keys, and

type Pc is Data:
  Pc{nm: String, ix: List<&2, U32>}

def Pc.n(p: Pc) -> String:
  match p:
    case Pc{nm, ix}: nm

def Pc.i(p: Pc) -> List<&2, U32>:
  match p:
    case Pc{nm, ix}: ix

def required_input_python_consts() -> List<&2, Pc>:
  [
    Pc{"Tile", [1]}, Pc{"Range", [0, 1, 2]}, Pc{"Expand", [1]}, Pc{"Reshape", [1]},
    Pc{"Squeeze", [1]}, Pc{"Unsqueeze", [1]}, Pc{"Trilu", [1]}, Pc{"ConstantOfShape", [0]},
    Pc{"CumSum", [1]}, Pc{"TopK", [1]}, Pc{"Pad", [1, 2, 3]}, Pc{"MaxUnpool", [2]},
    Pc{"Dropout", [1, 2]}, Pc{"CenterCropPad", [1]}, Pc{"OneHot", [1]}, Pc{"Compress", [1]},
    Pc{"ImageDecoder", [0]}, Pc{"AffineGrid", [1]}, Pc{"Resize", [1, 2, 3]}, Pc{"Upsample", [1]},
    Pc{"Split", [1]}, Pc{"Slice", [1, 2, 3, 4]}, Pc{"HannWindow", [0]}, Pc{"HammingWindow", [0]},
    Pc{"BlackmanWindow", [0]},
    Pc{"ReduceMax", [1]}, Pc{"ReduceMin", [1]}, Pc{"ReduceSum", [1]}, Pc{"ReduceMean", [1]},
    Pc{"ReduceSumSquare", [1]}, Pc{"ReduceProd", [1]}, Pc{"ReduceL1", [1]}, Pc{"ReduceL2", [1]},
    Pc{"ReduceLogSum", [1]}, Pc{"ReduceLogSumExp", [1]},
    Pc{"Adam", [1]}, Pc{"Adagrad", [1]}, Pc{"Momentum", [1]}
  ]

def onx_mem(xs: List<&2, U32>, +idx: U32) -> Bool:
  match xs:
    case Nil{}: False{}
    case x <> t: Bool.or(U32.is_eq(x, idx), onx_mem(t, idx))

def onx_pc_rev(ps: List<&2, Pc>, +nm: String, hit: Bool, acc: List<&2, U32>) -> List<&2, U32>:
  match ps:
    case Nil{}: acc
    case +p <> t:
      onx_pc_rev(t, nm, Bool.or(hit, String.eq(Pc.n(p), nm)),
        Bool.pick(List<&2, U32>, String.eq(Pc.n(p), nm), Pc.i(p), acc))

def onx_pc_ixs(ps: List<&2, Pc>, +nm: String) -> List<&2, U32>: onx_pc_rev(ps, nm, False{}, Nil{})

# `_get_python_const`'s `idx not in ... .get(op, ())` -- :355
def onx_pc_has.go(ps: List<&2, Pc>, +nm: String, +idx: U32, hit: Bool) -> Bool:
  match ps:
    case Nil{}: hit
    case +p <> t:
      onx_pc_has.go(t, nm, idx, Bool.or(hit, Bool.and(String.eq(Pc.n(p), nm), onx_mem(Pc.i(p), idx))))

def onx_pc_has(ps: List<&2, Pc>, +nm: String, idx: U32) -> Bool: onx_pc_has.go(ps, nm, idx, False{})


type Dim is Data:
  DimI{v: U32}
  DimP{nm: String}

def Dim.v(d: Dim) -> U32:
  match d:
    case DimI{v}: v
    case DimP{nm}: 0

def Dim.isp(d: Dim) -> Bool:
  match d:
    case DimI{v}: False{}
    case DimP{nm}: True{}

# `OpSetId(domain: Domain, version: int)` -- :53
type OpSetId is Data:
  OpSetId{dom: Dom, ver: U32}

def OpSetId.d(o: OpSetId) -> Dom:
  match o:
    case OpSetId{dom, ver}: dom

def OpSetId.v(o: OpSetId) -> U32:
  match o:
    case OpSetId{dom, ver}: ver

# `OnnxValue(shape, dtype, is_optional, is_sequence)` -- :57-62
type OnnxValue is Data:
  OnnxValue{shape: List<&2, Dim>, dtype: S.Dt, opt: Bool, seq: Bool}

def OnnxValue.shape(v: OnnxValue) -> List<&2, Dim>:
  match v:
    case OnnxValue{shape, dtype, opt, seq}: shape

def OnnxValue.dtype(v: OnnxValue) -> S.Dt:
  match v:
    case OnnxValue{shape, dtype, opt, seq}: dtype

def OnnxValue.opt(v: OnnxValue) -> Bool:
  match v:
    case OnnxValue{shape, dtype, opt, seq}: opt

def OnnxValue.seq(v: OnnxValue) -> Bool:
  match v:
    case OnnxValue{shape, dtype, opt, seq}: seq

type AVal is Data:
  Af{v: F32}
  Ai{v: H.I64}
  As{v: String}
  At{v: T.Tensor}
  Ag{}
  Afloats{v: List<&2, F32>}
  Aints{v: List<&2, H.I64>}
  Astrings{v: List<&2, String>}

def AVal.at(a: AVal) -> U32:
  match a:
    case Af{v}: 1
    case Ai{v}: 2
    case As{v}: 3
    case At{v}: 4
    case Ag{}: 5
    case Afloats{v}: 6
    case Aints{v}: 7
    case _: 8

type Att is Data:
  Att{k: String, code: U32, v: AVal}

def Att.k(a: Att) -> String:
  match a:
    case Att{k, code, v}: k

def Att.code(a: Att) -> U32:
  match a:
    case Att{k, code, v}: code

def Att.v(a: Att) -> AVal:
  match a:
    case Att{k, code, v}: v

# `OnnxNode(op, opset_id, inputs, outputs, opts)` -- :64-70
type OnnxNode is Data:
  OnnxNode{op: String, opset: OpSetId, ins: List<&2, String>, outs: List<&2, String>, opts: List<&2, Att>}

def OnnxNode.op(n: OnnxNode) -> String:
  match n:
    case OnnxNode{op, opset, ins, outs, opts}: op

def OnnxNode.opset(n: OnnxNode) -> OpSetId:
  match n:
    case OnnxNode{op, opset, ins, outs, opts}: opset

def OnnxNode.ins(n: OnnxNode) -> List<&2, String>:
  match n:
    case OnnxNode{op, opset, ins, outs, opts}: ins

def OnnxNode.outs(n: OnnxNode) -> List<&2, String>:
  match n:
    case OnnxNode{op, opset, ins, outs, opts}: outs

def OnnxNode.opts(n: OnnxNode) -> List<&2, Att>:
  match n:
    case OnnxNode{op, opset, ins, outs, opts}: opts


def onx_row(nm: String, b: Bool) -> IO(Unit):
  IO.print(String.concat([nm, "=", Bool.show(b)]))

def onx_join.go(xs: List<&2, String>, acc: List<&2, String>) -> List<&2, String>:
  List.foldl(~&2, ~String, ~List<&2, String>, (a: List<&2, String>) => (x: String) => List.append(&2, String, a, [x]), xs, acc)

def onx_join(xs: List<&2, String>) -> String: String.join(onx_join.go(xs, Nil{}), ",")

def onx_u32s.go(xs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  List.foldl(~&2, ~U32, ~List<&2, String>, (a: List<&2, String>) => (x: U32) => List.append(&2, String, a, [U32.show(x)]), xs, acc)

def onx_u32s(xs: List<&2, U32>) -> String: String.join(onx_u32s.go(xs, Nil{}), ",")

def onx_odt_codes() -> List<&2, U32>: [1, 2, 3, 4, 5, 6, 7, 9, 10, 11, 12, 13, 16]
def onx_at_codes() -> List<&2, U32>: [1, 2, 3, 4, 5, 6, 7, 8]
def onx_wt_codes() -> List<&2, U32>: [0, 1, 2, 3, 4, 5]

def onx_odt_n() -> U32: U32.from_nat(List.length(&2, U32, onx_odt_codes()))
def onx_at_n() -> U32: U32.from_nat(List.length(&2, U32, onx_at_codes()))
def onx_wt_n() -> U32: U32.from_nat(List.length(&2, U32, onx_wt_codes()))

# THE TABLE ROWS, one literal per table, in the order above.
def onx_odt_tbl() -> String:
  onx_join([onx_odt_name_of(1), onx_odt_name_of(2), onx_odt_name_of(3), onx_odt_name_of(4),
    onx_odt_name_of(5), onx_odt_name_of(6), onx_odt_name_of(7), onx_odt_name_of(9),
    onx_odt_name_of(10), onx_odt_name_of(11), onx_odt_name_of(12), onx_odt_name_of(13),
    onx_odt_name_of(16)])

def onx_odt_dtbl() -> String:
  onx_join([onx_odt_dt_name(1), onx_odt_dt_name(2), onx_odt_dt_name(3), onx_odt_dt_name(4),
    onx_odt_dt_name(5), onx_odt_dt_name(6), onx_odt_dt_name(7), onx_odt_dt_name(9),
    onx_odt_dt_name(10), onx_odt_dt_name(11), onx_odt_dt_name(12), onx_odt_dt_name(13),
    onx_odt_dt_name(16)])

def onx_odt_ktbl() -> String:
  onx_join([onx_odt_key_of(1), onx_odt_key_of(2), onx_odt_key_of(3), onx_odt_key_of(4),
    onx_odt_key_of(5), onx_odt_key_of(6), onx_odt_key_of(7), onx_odt_key_of(9),
    onx_odt_key_of(10), onx_odt_key_of(11), onx_odt_key_of(12), onx_odt_key_of(13),
    onx_odt_key_of(16)])

def onx_at_tbl() -> String:
  onx_join([onx_at_name_of(1), onx_at_field_of(1), onx_at_name_of(2), onx_at_field_of(2),
    onx_at_name_of(3), onx_at_field_of(3), onx_at_name_of(4), onx_at_field_of(4),
    onx_at_name_of(5), onx_at_field_of(5), onx_at_name_of(6), onx_at_field_of(6),
    onx_at_name_of(7), onx_at_field_of(7), onx_at_name_of(8), onx_at_field_of(8)])

def onx_wt_tbl() -> String:
  onx_join([onx_wt_name(0), onx_wt_name(1), onx_wt_name(2), onx_wt_name(3),
    onx_wt_name(4), onx_wt_name(5)])

def onx_odt_rt.go(cs: List<&2, U32>, acc: Bool) -> Bool:
  match cs:
    case Nil{}: acc
    case +c <> t:
      onx_odt_rt.go(t, Bool.and(acc, U32.is_eq(onx_odt_name_rev.of(onx_odt_name_rev(onx_odt_name_of(c))), c)))

def onx_odt_rt() -> Bool: onx_odt_rt.go(onx_odt_codes(), True{})

def onx_odt_dt_rt.go(cs: List<&2, U32>, acc: Bool) -> Bool:
  match cs:
    case Nil{}: acc
    case +c <> t:
      onx_odt_dt_rt.go(t, Bool.and(acc, Maybe.is_some(&1, S.Dt, onx_odt_dt(c))))

def onx_odt_dt_rt() -> Bool: onx_odt_dt_rt.go(onx_odt_codes(), True{})

def onx_odt_rt2.go(cs: List<&2, U32>, acc: Bool) -> Bool:
  match cs:
    case Nil{}: acc
    case +c <> t:
      onx_odt_rt2.go(t, Bool.and(acc,
        Bool.and(U32.is_eq(onx_odt_code(onx_odt_key_of(onx_odt_code(onx_odt_key_of(c)))), c),
                 String.eq(onx_odt_key_of(onx_odt_code(onx_odt_key_of(c))), onx_odt_key_of(c)))))

def onx_odt_rt2() -> Bool: onx_odt_rt2.go(onx_odt_codes(), True{})

def onx_at_rt.go(ts: List<&2, U32>, acc: Bool) -> Bool:
  match ts:
    case Nil{}: acc
    case +t2 <> ts2:
      onx_at_rt.go(ts2, Bool.and(acc,
        U32.is_eq(onx_at_name_rev.of(onx_at_name_rev(onx_at_name_of(t2))), t2)))

def onx_at_rt() -> Bool: onx_at_rt.go(onx_at_codes(), True{})

def onx_at_rt2.go(ts: List<&2, U32>, acc: Bool) -> Bool:
  match ts:
    case Nil{}: acc
    case +t2 <> ts2:
      onx_at_rt2.go(ts2, Bool.and(acc,
        U32.is_eq(onx_at_code(onx_at_field_of(onx_at_code(onx_at_field_of(t2)))), t2)))

def onx_at_rt2() -> Bool: onx_at_rt2.go(onx_at_codes(), True{})

def onx_wt_rt.go(ts: List<&2, U32>, acc: Bool) -> Bool:
  match ts:
    case Nil{}: acc
    case +t2 <> ts2:
      onx_wt_rt.go(ts2, Bool.and(acc, U32.is_eq(onx_wt_code(onx_wt_name(t2)), t2)))

def onx_wt_rt() -> Bool: onx_wt_rt.go(onx_wt_codes(), True{})

def onx_odt_all_members.go(cs: List<&2, U32>, acc: Bool) -> Bool:
  match cs:
    case Nil{}: acc
    case +c <> t:
      onx_odt_all_members.go(t, Bool.and(acc, Maybe.is_some(&1, String, onx_odt_name(c))))

def onx_odt_all_members() -> Bool: onx_odt_all_members.go(onx_odt_codes(), True{})

def onx_hole_codes() -> List<&2, U32>: [0, 1, 8, 14, 15]

def onx_odt_holes() -> String:
  onx_join([onx_odt_key_of(0), onx_odt_key_of(1), onx_odt_key_of(8),
    onx_odt_key_of(14), onx_odt_key_of(15)])

def onx_odt_holes_rt() -> Bool:
  Bool.and(Bool.not(Maybe.is_some(&1, String, onx_odt_key(0))),
  Bool.and(Maybe.is_some(&1, String, onx_odt_key(1)),
  Bool.and(Bool.not(Maybe.is_some(&1, String, onx_odt_key(8))),
  Bool.and(Bool.not(Maybe.is_some(&1, String, onx_odt_key(14))),
           Bool.not(Maybe.is_some(&1, String, onx_odt_key(15)))))))

def onx_odt_hole_dts() -> String:
  onx_join([onx_odt_dt_name(0), onx_odt_dt_name(1), onx_odt_dt_name(8),
    onx_odt_dt_name(14), onx_odt_dt_name(15)])

def onx_odt_inv_one.of(m: Maybe<&1, S.Dt>) -> U32:
  match m:
    case Some{d}: onx_odt_of_dt(onx_odt_codes(), d)
    case None{}: 0

def onx_odt_inv_one(c: U32) -> U32: onx_odt_inv_one.of(onx_odt_dt(c))

def onx_odt_inv_real.go(cs: List<&2, U32>, acc: Bool) -> Bool:
  match cs:
    case Nil{}: acc
    case +c <> t:
      onx_odt_inv_real.go(t, Bool.and(acc, U32.is_eq(onx_odt_inv_one(c), c)))

def onx_odt_inv() -> Bool: onx_odt_inv_real.go(onx_odt_codes(), True{})

def onx_odt_inv_tbl.go(cs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  List.foldl(~&2, ~U32, ~List<&2, String>, (a: List<&2, String>) => (c: U32) => List.append(&2, String, a, [U32.show(onx_odt_inv_one(c))]), cs, acc)

def onx_odt_inv_tbl() -> String: String.join(onx_odt_inv_tbl.go(onx_odt_codes(), Nil{}), ",")

def onx_odt_inv_neg() -> Bool: U32.is_eq(onx_odt_of_dt(onx_odt_codes(), DT.dtypes.weakfloat()), 0)

def onx_g_tensor() -> T.Tensor: T.tn_new(O.Arena.empty(), 0)

def onx_aval_tags() -> String:
  onx_join([U32.show(AVal.at(Af{0.0})), U32.show(AVal.at(Ai{H.i64_of_i32(0)})),
    U32.show(AVal.at(As{"x"})), U32.show(AVal.at(Afloats{Nil{}})),
    U32.show(AVal.at(At{onx_g_tensor()})), U32.show(AVal.at(Ag{})),
    U32.show(AVal.at(Aints{Nil{}})), U32.show(AVal.at(Astrings{Nil{}}))])

def onx_dom_tbl.go(ds: List<&2, Dom>, acc: List<&2, String>) -> List<&2, String>:
  match ds:
    case Nil{}: acc
    case +d <> t:
      onx_dom_tbl.go(t, List.append(&2, String, acc, [String.concat([Dom.n(d), "/", Dom.s(d)])]))

def onx_dom_train.go(ds: List<&2, Dom>, acc: List<&2, String>) -> List<&2, String>:
  match ds:
    case Nil{}: acc
    case d <> t:
      onx_dom_train.go(t, List.append(&2, String, acc, [Bool.show(onx_dom_is_training(d))]))

def onx_doms() -> List<&2, Dom>:
  [DomOnnx{}, DomOnnxMl{}, DomTrain{}, DomPrevTrain{}, DomMsContrib{}, DomMsNchwc{},
   DomMsExp{}, DomAten{}, DomTinygrad{}]

def onx_dom_tbl() -> String: String.join(onx_dom_tbl.go(onx_doms(), Nil{}), ",")
def onx_dom_training() -> String: String.join(onx_dom_train.go(onx_doms(), Nil{}), ",")

def onx_dom_n() -> U32: U32.from_nat(List.length(&2, Dom, onx_doms()))

def onx_dom_empty() -> Bool: String.eq(Dom.s(onx_dom.of(onx_dom(""))), "ai.onnx")
def onx_dom_onnx() -> Bool: String.eq(Dom.s(onx_dom.of(onx_dom("ai.onnx"))), "ai.onnx")
def onx_dom_tiny() -> Bool: String.eq(Dom.s(onx_dom.of(onx_dom("org.tinygrad"))), "org.tinygrad")
def onx_dom_ms() -> Bool: String.eq(Dom.s(onx_dom.of(onx_dom("com.microsoft"))), "com.microsoft")
def onx_dom_unknown() -> Bool: Maybe.is_none(&1, Dom, onx_dom("org.example.nope"))
def onx_dom_unknown2() -> Bool: Maybe.is_none(&1, Dom, onx_dom("AI.ONNX"))
def onx_dom_unknown3() -> Bool: Maybe.is_none(&1, Dom, onx_dom("ai.onnx.ml2"))

def onx_dom_rt.go(ds: List<&2, Dom>, acc: Bool) -> Bool:
  match ds:
    case Nil{}: acc
    case +d <> t:
      onx_dom_rt.go(t, Bool.and(acc,
        Bool.and(Maybe.is_some(&1, Dom, onx_dom(Dom.s(d))),
                 String.eq(Dom.s(onx_dom.of(onx_dom(Dom.s(d)))), Dom.s(d)))))

def onx_dom_rt() -> Bool: onx_dom_rt.go(onx_doms(), True{})

def onx_pc_tbl.go(ps: List<&2, Pc>, acc: List<&2, String>) -> List<&2, String>:
  match ps:
    case Nil{}: acc
    case +p <> t:
      onx_pc_tbl.go(t, List.append(&2, String, acc,
        [String.concat([Pc.n(p), ":", onx_u32s(Pc.i(p))])]))

def onx_pc_tbl() -> String: String.join(onx_pc_tbl.go(required_input_python_consts(), Nil{}), ",")

def onx_pc_n() -> U32: U32.from_nat(List.length(&2, Pc, required_input_python_consts()))

def onx_pc_reduce() -> String: onx_u32s(onx_pc_ixs(required_input_python_consts(), "ReduceLogSumExp"))
def onx_pc_adam() -> String: onx_u32s(onx_pc_ixs(required_input_python_consts(), "Adam"))
def onx_pc_slice() -> String: onx_u32s(onx_pc_ixs(required_input_python_consts(), "Slice"))
def onx_pc_range() -> String: onx_u32s(onx_pc_ixs(required_input_python_consts(), "Range"))
def onx_pc_pad() -> String: onx_u32s(onx_pc_ixs(required_input_python_consts(), "Pad"))
def onx_pc_dropout() -> String: onx_u32s(onx_pc_ixs(required_input_python_consts(), "Dropout"))
def onx_pc_hann() -> String: onx_u32s(onx_pc_ixs(required_input_python_consts(), "HannWindow"))
def onx_pc_absent() -> String: onx_u32s(onx_pc_ixs(required_input_python_consts(), "Conv"))
def onx_pc_absent2() -> String: onx_u32s(onx_pc_ixs(required_input_python_consts(), "Softmax"))

def onx_pc_has_hit() -> Bool: onx_pc_has(required_input_python_consts(), "Pad", 2)
def onx_pc_has_miss() -> Bool: Bool.not(onx_pc_has(required_input_python_consts(), "Pad", 0))
def onx_pc_has_abs() -> Bool: Bool.not(onx_pc_has(required_input_python_consts(), "Conv", 0))
def onx_pc_has_neg() -> Bool: onx_pc_has(required_input_python_consts(), "Slice", 3)


def onnx_ops() -> List<&2, String>:
  List.sort(~String, String.is_lt, [
    "Abs", "Acos", "Acosh", "Adagrad", "Adam", "Add", "AffineGrid", "And", "ArgMax", "ArgMin",
    "ArrayFeatureExtractor", "Asin", "Asinh", "Atan", "Atanh", "Attention", "AveragePool",
    "BatchNormalization", "BiasGelu", "Binarizer", "BitwiseAnd", "BitwiseNot", "BitwiseOr",
    "BitwiseXor", "BlackmanWindow", "Cast", "CastLike", "Ceil", "Celu", "CenterCropPad", "Clip",
    "Compress", "Concat", "Constant", "ConstantOfShape", "Contiguous", "Conv", "ConvInteger",
    "ConvTranspose", "Cos", "Cosh", "CumSum", "DepthToSpace", "DequantizeLinear", "Div", "Dropout",
    "DynamicQuantizeLinear", "Einsum", "Elu", "EmbedLayerNormalization", "Equal", "Erf", "Exp",
    "Expand", "EyeLike", "FastGelu", "Flatten", "Floor", "Gather", "GatherElements", "GatherND",
    "Gelu", "Gemm", "GlobalAveragePool", "GlobalMaxPool", "Gradient", "Greater", "GreaterOrEqual",
    "GroupNormalization", "HammingWindow", "HannWindow", "HardSigmoid", "HardSwish", "Hardmax",
    "Identity", "If", "ImageDecoder", "InstanceNormalization", "IsInf", "IsNaN", "LRN",
    "LayerNormalization", "LeakyRelu", "Less", "LessOrEqual", "Log", "LogSoftmax",
    "LpNormalization", "MatMul", "MatMulInteger", "Max", "MaxPool", "MaxUnpool", "Mean",
    "MeanVarianceNormalization", "Min", "Mish", "Mod", "Momentum", "Mul", "Neg",
    "NegativeLogLikelihoodLoss", "NonZero", "Not", "OneHot", "OptionalGetElement",
    "OptionalHasElement", "Or", "PRelu", "Pad", "Pow", "QLinearAdd", "QLinearConv",
    "QLinearGlobalAveragePool", "QLinearMatMul", "QLinearMul", "QuantizeLinear",
    "RMSNormalization", "Range", "Reciprocal", "ReduceL1", "ReduceL2", "ReduceLogSum",
    "ReduceLogSumExp", "ReduceMax", "ReduceMean", "ReduceMin", "ReduceProd", "ReduceSum",
    "ReduceSumSquare", "Relu", "Reshape", "Resize", "RotaryEmbedding", "Round", "Scatter",
    "ScatterElements", "ScatterND", "Selu", "Shape", "Shrink", "Sigmoid", "Sign", "Sin", "Sinh",
    "Size", "SkipLayerNormalization", "Slice", "Softmax", "SoftmaxCrossEntropyLoss", "Softplus",
    "Softsign", "SpaceToDepth", "Split", "Sqrt", "Squeeze", "Sub", "Sum", "Swish", "Tan", "Tanh",
    "TensorScatter", "ThresholdedRelu", "Tile", "TopK", "Transpose", "Trilu", "Unsqueeze",
    "Upsample", "Where", "Xor"])

def onnx_ops_n() -> U32: U32.from_nat(List.length(&2, String, onnx_ops()))

def onx_op_in.go(xs: List<&2, String>, +nm: String, acc: Bool) -> Bool:
  match xs:
    case Nil{}: acc
    case x <> t: onx_op_in.go(t, nm, Bool.or(acc, String.eq(x, nm)))

def onx_op_in(nm: String) -> Bool: onx_op_in.go(onnx_ops(), nm, False{})


def onx_tensor_op(nm: String) -> Maybe<&1, String>:
  match nm:
    case "Neg": Some{"neg"}
    case "Reciprocal": Some{"reciprocal"}
    case "Sqrt": Some{"sqrt"}
    case "Sign": Some{"sign"}
    case "Abs": Some{"abs"}
    case "Exp": Some{"exp"}
    case "Log": Some{"log"}
    case "Mish": Some{"mish"}
    case "Sin": Some{"sin"}
    case "Cos": Some{"cos"}
    case "Tan": Some{"tan"}
    case "Asin": Some{"asin"}
    case "Acos": Some{"acos"}
    case "Atan": Some{"atan"}
    case "Relu": Some{"relu"}
    case "Sigmoid": Some{"sigmoid"}
    case "MatMul": Some{"matmul"}
    case "Floor": Some{"floor"}
    case "Ceil": Some{"ceil"}
    case "IsNaN": Some{"isnan"}
    case "Softplus": Some{"softplus"}
    case "HardSwish": Some{"hardswish"}
    case "Where": Some{"where"}
    case "Mul": Some{"mul"}
    case "Sinh": Some{"sinh"}
    case "Cosh": Some{"cosh"}
    case "Tanh": Some{"tanh"}
    case "Softsign": Some{"softsign"}
    case "Asinh": Some{"asinh"}
    case "Acosh": Some{"acosh"}
    case "Atanh": Some{"atanh"}
    case "Elu": Some{"elu"}
    case "Celu": Some{"celu"}
    case "Selu": Some{"selu"}
    case "Round": Some{"round"}
    case "Erf": Some{"erf"}
    case _: None{}

def onx_training_op(nm: String) -> Maybe<&1, String>:
  match nm:
    case "Adagrad": Some{"___wrapper"}
    case "Adam": Some{"___wrapper"}
    case "Momentum": Some{"___wrapper"}
    case _: None{}

type Ver is Data:
  Ver{nm: String, dom: Dom, ver: U32, impl: String}

def Ver.n(v: Ver) -> String:
  match v:
    case Ver{nm, dom, ver, impl}: nm

def Ver.d(v: Ver) -> Dom:
  match v:
    case Ver{nm, dom, ver, impl}: dom

def Ver.v(v: Ver) -> U32:
  match v:
    case Ver{nm, dom, ver, impl}: ver

def Ver.i(v: Ver) -> String:
  match v:
    case Ver{nm, dom, ver, impl}: impl

def onnx_ops_ver() -> List<&2, Ver>:
  [Ver{"Attention", DomOnnx{}, 1, "attention_onnx"},
   Ver{"Attention", DomMsContrib{}, 1, "attention_contrib"},
   Ver{"Contiguous", DomTinygrad{}, 1, "contiguous_1"},
   Ver{"Dropout", DomOnnx{}, 6, "dropout_6"},
   Ver{"Dropout", DomOnnx{}, 7, "dropout_7"},
   Ver{"Softmax", DomOnnx{}, 1, "softmax_1"},
   Ver{"Softmax", DomOnnx{}, 13, "softmax_13"}]

def onnx_ops_ver_n() -> U32: U32.from_nat(List.length(&2, Ver, onnx_ops_ver()))

def onx_op_is_versioned.go(vs: List<&2, Ver>, +nm: String, acc: Bool) -> Bool:
  match vs:
    case Nil{}: acc
    case v <> t: onx_op_is_versioned.go(t, nm, Bool.or(acc, String.eq(Ver.n(v), nm)))

def onx_op_is_versioned(nm: String) -> Bool: onx_op_is_versioned.go(onnx_ops_ver(), nm, False{})

# onnx.py:337 -- "return default implementation if no opset_id is specified". THE
type Sel is Data:
  Sel{hit: Bool, ver: U32, impl: String}

def Sel.hit(s: Sel) -> Bool:
  match s:
    case Sel{hit, ver, impl}: hit

def Sel.ver(s: Sel) -> U32:
  match s:
    case Sel{hit, ver, impl}: ver

def Sel.impl(s: Sel) -> String:
  match s:
    case Sel{hit, ver, impl}: impl

def onx_sel_plain(+nm: String) -> Maybe<&1, String>:
  Bool.pick(Maybe<&1, String>, Maybe.is_some(&1, String, onx_tensor_op(nm)),
    onx_tensor_op(nm),
    Bool.pick(Maybe<&1, String>, Maybe.is_some(&1, String, onx_training_op(nm)),
      Some{"___wrapper"}, Some{nm}))

def onx_dom_same(a: Dom, b: Dom) -> Bool:
  match a b:
    case DomOnnx{} DomOnnx{}: True{}
    case DomOnnxMl{} DomOnnxMl{}: True{}
    case DomTrain{} DomTrain{}: True{}
    case DomPrevTrain{} DomPrevTrain{}: True{}
    case DomMsContrib{} DomMsContrib{}: True{}
    case DomMsNchwc{} DomMsNchwc{}: True{}
    case DomMsExp{} DomMsExp{}: True{}
    case DomAten{} DomAten{}: True{}
    case DomTinygrad{} DomTinygrad{}: True{}
    case _ _: False{}

def onx_elig(+v: Ver, +dom: Dom, +nm: String, +ver: U32) -> Bool:
  Bool.and(String.eq(Ver.n(v), nm),
    Bool.and(onx_dom_same(Ver.d(v), dom), U32.is_le(Ver.v(v), ver)))

def onx_sel_max.go(vs: List<&2, Ver>, +nm: String, +dom: Dom, +ver: U32, +hit: Bool, +bv: U32, +bi: String) -> Sel:
  match vs:
    case Nil{}: Sel{hit, bv, bi}
    case +v <> t:
      onx_sel_max.go(t, nm, dom, ver,
        Bool.or(hit, onx_elig(v, dom, nm, ver)),
        Bool.pick(U32, onx_elig(v, dom, nm, ver), U32.max(bv, Ver.v(v)), bv),
        Bool.pick(String, onx_elig(v, dom, nm, ver),
          Bool.pick(String, U32.is_gt(Ver.v(v), bv), Ver.i(v), bi), bi))

def onx_sel_max(nm: String, dom: Dom, ver: U32, +hit: Bool, +bv: U32, +bi: String) -> Sel:
  onx_sel_max.go(onnx_ops_ver(), nm, dom, ver, hit, bv, bi)

def onx_sel(+nm: String, +dom: Dom, +ver: U32) -> Maybe<&1, String>:
  Bool.pick(Maybe<&1, String>, Bool.not(onx_op_in(nm)), None{},
    Bool.pick(Maybe<&1, String>, Bool.not(onx_op_is_versioned(nm)),
      onx_sel_plain(nm),
      Bool.pick(Maybe<&1, String>, Bool.not(Sel.hit(onx_sel_max(nm, dom, ver, False{}, 0, ""))), None{},
        Some{Sel.impl(onx_sel_max(nm, dom, ver, False{}, 0, ""))})))

type Ap is Data:
  ApNotset{}
  ApSameUpper{}
  ApSameLower{}
  ApValid{}

def Ap.nm(a: Ap) -> String:
  match a:
    case ApNotset{}: "NOTSET"
    case ApSameUpper{}: "SAME_UPPER"
    case ApSameLower{}: "SAME_LOWER"
    case _: "VALID"

def Ap.isvalid(a: Ap) -> Bool:
  match a:
    case ApValid{}: True{}
    case _: False{}

def Ap.isnotset(a: Ap) -> Bool:
  match a:
    case ApNotset{}: True{}
    case _: False{}

def Ap.isupper(a: Ap) -> Bool:
  match a:
    case ApSameUpper{}: True{}
    case _: False{}

def onx_halve_lo(+x: H.I64) -> U32:
  U32.or(U32.shrn(H.lo32(x), 1n), U32.shln(U32.and(H.hi32(x), 1), 31n))

def onx_halve_hi(neg: Bool, +x: H.I64) -> U32:
  match neg:
    case True{}: U32.or(U32.shrn(H.hi32(x), 1n), 2147483648)
    case _: U32.shrn(H.hi32(x), 1n)

def onx_halve.of(+neg: Bool, +x: H.I64) -> H.I64:
  H.i64_of_hi_lo(onx_halve_hi(neg, x), onx_halve_lo(x))

def onx_halve(+x: H.I64) -> H.I64: onx_halve.of(H.i64_is_neg(x), x)

def onx_isub.borrow(lt: Bool) -> U32:
  Bool.pick(U32, lt, 1, 0)

def onx_isub.of(lt: Bool, +a: H.I64, +b: H.I64) -> H.I64:
  H.i64_of_hi_lo(U32.sub(U32.sub(H.hi32(a), H.hi32(b)), onx_isub.borrow(lt)),
    U32.sub(H.lo32(a), H.lo32(b)))

def onx_isub(+a: H.I64, +b: H.I64) -> H.I64:
  onx_isub.of(U32.is_lt(H.lo32(a), H.lo32(b)), a, b)

def onx_i64s.go(xs: List<&2, U32>, acc: List<&2, H.I64>) -> List<&2, H.I64>:
  List.foldl(~&2, ~U32, ~List<&2, H.I64>, (a: List<&2, H.I64>) => (x: U32) => List.append(&2, H.I64, a, [H.i64_of_i32(x)]), xs, acc)

def onx_i64s(xs: List<&2, U32>) -> List<&2, H.I64>: onx_i64s.go(xs, Nil{})

type Hal is Data:   # NOT `Pair` -- that is a Base constructor, rule 24's family
  Hal{a: List<&2, H.I64>, b: List<&2, H.I64>}

def Hal.a(p: Hal) -> List<&2, H.I64>:
  match p:
    case Hal{a, b}: a

def Hal.b(p: Hal) -> List<&2, H.I64>:
  match p:
    case Hal{a, b}: b

type Tl is Data:
  Tl{hd: H.I64, tl: List<&2, H.I64>}
  Tn{}

def Tl.of(xs: List<&2, H.I64>) -> Tl:
  match xs:
    case Nil{}: Tn{}
    case h <> t: Tl{h, t}

def Tl.hd(t: Tl) -> H.I64:
  match t:
    case Tl{hd, tl}: hd
    case _: H.i64_of_i32(0)

def Tl.tl(t: Tl) -> List<&2, H.I64>:
  match t:
    case Tl{hd, tl}: tl
    case _: Nil{}

def onx_zip.go(a: List<&2, H.I64>, +b: Tl, +acc: List<&2, H.I64>) -> List<&2, H.I64>:
  match a:
    case Nil{}: acc
    case x <> t:
      onx_zip.go(t, Tl.of(Tl.tl(b)),
        List.append(&2, H.I64, List.append(&2, H.I64, acc, [x]), [Tl.hd(b)]))

def onx_zip(a: List<&2, H.I64>, b: List<&2, H.I64>) -> List<&2, H.I64>:
  onx_zip.go(a, Tl.of(b), Nil{})

def onx_half.n(+n: U32, +xs: List<&2, H.I64>) -> Hal:
  Hal{List.take(&2, H.I64, xs, U32.to_nat(n)),
    List.take(&2, H.I64, List.drop(&2, H.I64, xs, U32.to_nat(n)), U32.to_nat(n))}

def onx_half(+n: U32, +xs: List<&2, H.I64>) -> Hal:
  Bool.pick(Hal, U32.is_zero(n), Hal{Nil{}, xs}, onx_half.n(n, xs))

# onnx.py:401 -- "(padding_top, padding_left, ..., padding_bottom, padding_right,
def onx_p2t.of(+hs: Hal) -> List<&2, H.I64>:
  onx_zip(List.reverse(&2, H.I64, Hal.a(hs)), List.reverse(&2, H.I64, Hal.b(hs)))

def onx_p2t(+pads: List<&2, H.I64>) -> List<&2, H.I64>:
  onx_p2t.of(onx_half(U32.div(U32.from_nat(List.length(&2, H.I64, pads)), 2), pads))

# onnx.py:410 -- "(padding_height, padding_width) -> (padding_top, padding_left,

def onx_auto_pad.first.go(+pads: List<&2, H.I64>, +up: Bool, acc: List<&2, H.I64>) -> List<&2, H.I64>:
  match pads:
    case Nil{}: acc
    case p <> t:
      onx_auto_pad.first.go(t, up,
        List.append(&2, H.I64, acc, [Bool.pick(H.I64, up, onx_halve(p), onx_isub(p, onx_halve(p)))]))

def onx_auto_pad.second.go(+pads: List<&2, H.I64>, +first: List<&2, H.I64>, acc: List<&2, H.I64>) -> List<&2, H.I64>:
  match pads:
    case Nil{}: acc
    case p <> t:
      match first:
        case Nil{}: acc
        case f <> ft: onx_auto_pad.second.go(t, ft, List.append(&2, H.I64, acc, [onx_isub(p, f)]))

def onx_auto_pad.cat(+pads: List<&2, H.I64>, +up: Bool, +first: List<&2, H.I64>) -> List<&2, H.I64>:
  List.append(&2, H.I64, first, onx_auto_pad.second.go(pads, first, Nil{}))

def onx_auto_pad(+pads: List<&2, H.I64>, +up: Bool) -> List<&2, H.I64>:
  onx_auto_pad.cat(pads, up, onx_auto_pad.first.go(pads, up, Nil{}))

#      (onnx.py:417; `make_tuple` is tinygrad/helpers.py:51), so

def onx_pool_valid(+k_: List<&2, U32>) -> List<&2, H.I64>:
  List.replicate(H.I64, U32.to_nat(U32.mul(U32.from_nat(List.length(&2, U32, k_)), 2)), H.i64_of_i32(0))

def onx_p2t_full(+p_: List<&2, U32>, +k_: List<&2, U32>) -> Bool:
  U32.is_eq(U32.from_nat(List.length(&2, U32, p_)), U32.mul(U32.from_nat(List.length(&2, U32, k_)), 2))

def onx_rep2(+p_: List<&2, U32>) -> List<&2, U32>: List.append(&2, U32, p_, p_)

def onx_pool_notset(+p_: List<&2, U32>, +k_: List<&2, U32>) -> List<&2, H.I64>:
  onx_p2t(onx_i64s(Bool.pick(List<&2, U32>, onx_p2t_full(p_, k_), p_, onx_rep2(p_))))

def onx_pool_total.go(+is_: List<&2, U32>, +k_: List<&2, U32>, +s_: List<&2, U32>, acc: List<&2, H.I64>) -> List<&2, H.I64>:
  match is_:
    case Nil{}: acc
    case i <> it:
      match k_:
        case Nil{}: acc
        case k <> kt:
          match s_:
            case Nil{}: acc
            case s <> st:
              onx_pool_total.go(it, kt, st, List.append(&2, H.I64, acc,
                [onx_isub(H.i64_of_i32(U32.add(U32.mul(U32.div(U32.sub(i, 1), s), s), k)), H.i64_of_i32(i))]))

def onx_pool_total(+is_: List<&2, U32>, +k_: List<&2, U32>, +s_: List<&2, U32>) -> List<&2, H.I64>:
  onx_pool_total.go(is_, k_, s_, Nil{})

def onx_pool_same(+is_: List<&2, U32>, +k_: List<&2, U32>, +s_: List<&2, U32>, a: Ap) -> List<&2, H.I64>:
  onx_p2t(onx_auto_pad(onx_pool_total(is_, k_, s_), Ap.isupper(a)))

def onx_pool_pads(valid: Bool, notset: Bool, +is_: List<&2, U32>, +p_: List<&2, U32>, +k_: List<&2, U32>, +s_: List<&2, U32>, a: Ap) -> List<&2, H.I64>:
  Bool.pick(List<&2, H.I64>, valid, onx_pool_valid(k_),
    Bool.pick(List<&2, H.I64>, notset, onx_pool_notset(p_, k_),
      onx_pool_same(is_, k_, s_, a)))

def onx_pool_pads_of(+is_: List<&2, U32>, +p_: List<&2, U32>, +k_: List<&2, U32>, +s_: List<&2, U32>, +a: Ap) -> List<&2, H.I64>:
  onx_pool_pads(Ap.isvalid(a), Ap.isnotset(a), is_, p_, k_, s_, a)


type Axes is Data:
  Axes{none: Bool, xs: List<&2, U32>}

def Axes.n(a: Axes) -> Bool:
  match a:
    case Axes{none, xs}: none

def Axes.x(a: Axes) -> List<&2, U32>:
  match a:
    case Axes{none, xs}: xs

def onx_axes(+xs: List<&2, U32>, noop: Bool) -> Axes:
  Bool.pick(Axes, List.is_empty(&2, U32, xs), Axes{Bool.not(noop), Nil{}}, Axes{False{}, xs})


def onx_i64s_str.go(xs: List<&2, H.I64>, acc: List<&2, String>) -> List<&2, String>:
  List.foldl(~&2, ~H.I64, ~List<&2, String>, (a: List<&2, String>) => (x: H.I64) => List.append(&2, String, a, [H.i64_text(x)]), xs, acc)

def onx_i64s_str(xs: List<&2, H.I64>) -> String: String.join(onx_i64s_str.go(xs, Nil{}), ",")

def onx_ap_tbl() -> String:
  onx_join([Ap.nm(ApNotset{}), Ap.nm(ApSameUpper{}), Ap.nm(ApSameLower{}), Ap.nm(ApValid{})])

# the seven versioned rows, as `name/domain/version/impl`
def onx_ver_tbl.go(vs: List<&2, Ver>, acc: List<&2, String>) -> List<&2, String>:
  match vs:
    case Nil{}: acc
    case +v <> t:
      onx_ver_tbl.go(t, List.append(&2, String, acc,
        [String.concat([Ver.n(v), "/", Dom.s(Ver.d(v)), "/", U32.show(Ver.v(v)), "/", Ver.i(v)])]))

def onx_ver_tbl() -> String: String.join(onx_ver_tbl.go(onnx_ops_ver(), Nil{}), "|")

def onx_sel_str.of(m: Maybe<&1, String>) -> String:
  match m:
    case Some{s}: s
    case None{}: "ERR"

def onx_sel_str(nm: String, +dom: Dom, +ver: U32) -> String: onx_sel_str.of(onx_sel(nm, dom, ver))

def onx_ops_rows() -> IO(Unit):
  do IO<Unit>:
    _ : Unit <- onx_row("onnx_ops_n", U32.is_eq(onnx_ops_n(), 171))
    _ : Unit <- onx_row("onnx_ops_ver_n", U32.is_eq(onnx_ops_ver_n(), 7))
    _ : Unit <- IO.print(String.concat(["onnx_ops_tbl=", onx_join(onnx_ops())]))
    _ : Unit <- IO.print(String.concat(["onnx_ver_tbl=", onx_ver_tbl()]))
    _ : Unit <- IO.print(String.concat(["onnx_ap_tbl=", onx_ap_tbl()]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_conv=", onx_sel_str("Conv", DomOnnx{}, 1)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_conv20=", onx_sel_str("Conv", DomOnnx{}, 20)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_neg=", onx_sel_str("Neg", DomOnnx{}, 1)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_isnan=", onx_sel_str("IsNaN", DomOnnx{}, 1)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_adam=", onx_sel_str("Adam", DomOnnx{}, 1)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_momentum=", onx_sel_str("Momentum", DomOnnx{}, 1)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_sm1=", onx_sel_str("Softmax", DomOnnx{}, 1)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_sm0=", onx_sel_str("Softmax", DomOnnx{}, 0)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_sm12=", onx_sel_str("Softmax", DomOnnx{}, 12)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_sm13=", onx_sel_str("Softmax", DomOnnx{}, 13)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_sm20=", onx_sel_str("Softmax", DomOnnx{}, 20)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_ms_sm=", onx_sel_str("Softmax", DomMsContrib{}, 13)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_dr5=", onx_sel_str("Dropout", DomOnnx{}, 5)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_dr6=", onx_sel_str("Dropout", DomOnnx{}, 6)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_dr99=", onx_sel_str("Dropout", DomOnnx{}, 99)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_at_onnx=", onx_sel_str("Attention", DomOnnx{}, 1)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_at_ms=", onx_sel_str("Attention", DomMsContrib{}, 1)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_at_onnx2=", onx_sel_str("Attention", DomOnnx{}, 2)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_ct_tiny=", onx_sel_str("Contiguous", DomTinygrad{}, 1)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_ct_tiny5=", onx_sel_str("Contiguous", DomTinygrad{}, 5)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_ct_onnx=", onx_sel_str("Contiguous", DomOnnx{}, 1)]))
    _ : Unit <- IO.print(String.concat(["onnx_sel_nope=", onx_sel_str("NoSuchOp", DomOnnx{}, 1)]))
    onx_row("onnx_ops_rows", True{})

def onx_pool_pads_str(is_: List<&2, U32>, p_: List<&2, U32>, k_: List<&2, U32>, s_: List<&2, U32>, a: Ap) -> String:
  onx_i64s_str(onx_pool_pads_of(is_, p_, k_, s_, a))

def onx_p2t_rows() -> IO(Unit):
  do IO<Unit>:
    _ : Unit <- IO.print(String.concat(["onnx_p2t_4=", onx_i64s_str(onx_p2t(onx_i64s([1, 2, 3, 4])))]))
    _ : Unit <- IO.print(String.concat(["onnx_p2t_6=", onx_i64s_str(onx_p2t(onx_i64s([1, 2, 3, 4, 5, 6])))]))
    _ : Unit <- IO.print(String.concat(["onnx_p2t_6c=", onx_i64s_str(onx_p2t(onx_i64s([1, 1, 1, 1, 1, 1])))]))
    _ : Unit <- IO.print(String.concat(["onnx_p2t_1=", onx_i64s_str(onx_p2t(onx_i64s([1])))]))
    _ : Unit <- IO.print(String.concat(["onnx_p2t_0=", onx_i64s_str(onx_p2t(Nil{}))]))
    _ : Unit <- IO.print(String.concat(["onnx_p2t_neg=", onx_i64s_str(onx_p2t(onx_i64s([0, 0, 0, 0, 0, 5])))]))
    _ : Unit <- IO.print(String.concat(["onnx_p2t_zero=", onx_i64s_str(onx_p2t(onx_i64s([0, 0, 0, 0])))]))
    _ : Unit <- IO.print(String.concat(["onnx_p2t_8=", onx_i64s_str(onx_p2t(onx_i64s([9, 8, 7, 6, 5, 4, 3, 2])))]))
    _ : Unit <- IO.print(String.concat(["onnx_p2t_odd=", onx_i64s_str(onx_p2t(onx_i64s([1, 2, 3])))]))
    onx_row("onnx_p2t_rows", True{})


def onx_ap_rows() -> IO(Unit):
  do IO<Unit>:
    _ : Unit <- IO.print(String.concat(["onnx_ap_ns=", onx_i64s_str(onx_auto_pad(onx_i64s([0, 0]), False{}))]))
    _ : Unit <- IO.print(String.concat(["onnx_ap_su33=", onx_i64s_str(onx_auto_pad(onx_i64s([3, 3]), True{}))]))
    _ : Unit <- IO.print(String.concat(["onnx_ap_sl33=", onx_i64s_str(onx_auto_pad(onx_i64s([3, 3]), False{}))]))
    _ : Unit <- IO.print(String.concat(["onnx_ap_su24=", onx_i64s_str(onx_auto_pad(onx_i64s([2, 4]), True{}))]))
    _ : Unit <- IO.print(String.concat(["onnx_ap_su5=", onx_i64s_str(onx_auto_pad(onx_i64s([5]), True{}))]))
    _ : Unit <- IO.print(String.concat(["onnx_ap_sl5=", onx_i64s_str(onx_auto_pad(onx_i64s([5]), False{}))]))
    _ : Unit <- IO.print(String.concat(["onnx_ap_sl123=", onx_i64s_str(onx_auto_pad(onx_i64s([1, 2, 3]), False{}))]))
    _ : Unit <- IO.print(String.concat(["onnx_ap_su_neg1=", onx_i64s_str(onx_auto_pad(onx_i64s([4294967295]), True{}))]))
    _ : Unit <- IO.print(String.concat(["onnx_ap_sl_neg5=", onx_i64s_str(onx_auto_pad(onx_i64s([4294967291]), False{}))]))
    _ : Unit <- IO.print(String.concat(["onnx_ap_su_neg2=", onx_i64s_str(onx_auto_pad(onx_i64s([4294967294, 1]), True{}))]))
    _ : Unit <- IO.print(String.concat(["onnx_ap_empty=", onx_i64s_str(onx_auto_pad(Nil{}, True{}))]))
    _ : Unit <- IO.print(String.concat(["onnx_ap_odd2=", onx_i64s_str(onx_auto_pad(onx_i64s([0, 1]), True{}))]))
    onx_row("onnx_ap_rows", True{})


def onx_pool_rows() -> IO(Unit):
  do IO<Unit>:
    _ : Unit <- IO.print(String.concat(["onnx_pool_ns0=", onx_pool_pads_str([32, 32], [0, 0, 0, 0], [3, 3], [1, 1], ApNotset{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_ns1=", onx_pool_pads_str([32, 32], [1, 2, 3, 4], [3, 3], [1, 1], ApNotset{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_ns2=", onx_pool_pads_str([32, 32], [1, 2], [3, 3], [1, 1], ApNotset{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_ns3=", onx_pool_pads_str([32, 32], [0], [3, 3], [1, 1, 1, 1], ApNotset{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_valid=", onx_pool_pads_str([32, 32], [0, 0, 0, 0], [3, 3], [1, 1], ApValid{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_su2=", onx_pool_pads_str([32, 32], [0, 0, 0, 0], [3, 3], [2, 2], ApSameUpper{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_sl2=", onx_pool_pads_str([32, 32], [0, 0, 0, 0], [3, 3], [2, 2], ApSameLower{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_su5=", onx_pool_pads_str([32, 32], [0, 0, 0, 0], [5, 5], [1, 1], ApSameUpper{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_su_dil=", onx_pool_pads_str([32, 32], [0, 0, 0, 0], [3, 3], [2, 2], ApSameUpper{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_su1d=", onx_pool_pads_str([10], [0, 0], [3], [1], ApSameUpper{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_sl3d=", onx_pool_pads_str([7, 7, 7], [0, 0, 0, 0, 0, 0], [3, 3, 3], [1, 1, 1], ApSameLower{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_su_s3=", onx_pool_pads_str([8, 8], [0, 0, 0, 0], [3, 3], [3, 3], ApSameUpper{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_su_neg=", onx_pool_pads_str([8, 8], [0, 0, 0, 0], [3, 3], [8, 8], ApSameUpper{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_su_k1=", onx_pool_pads_str([32, 32], [0, 0, 0, 0], [1, 1], [1, 1], ApSameUpper{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_su_odd=", onx_pool_pads_str([10, 10], [0, 0, 0, 0], [4, 4], [3, 3], ApSameUpper{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_sl_neg=", onx_pool_pads_str([2, 2], [0, 0, 0, 0], [3, 3], [4, 4], ApSameLower{})]))
    _ : Unit <- IO.print(String.concat(["onnx_pool_valid1d=", onx_pool_pads_str([10], [0, 0], [3], [1], ApValid{})]))
    onx_row("onnx_pool_rows", True{})

def onx_axes_str(a: Axes) -> String: Bool.show(Axes.n(a))

def onx_axes_rows() -> IO(Unit):
  do IO<Unit>:
    _ : Unit <- IO.print(String.concat(["onnx_axes_a=", onx_axes_str(onx_axes(Nil{}, False{})), "/", onx_u32s(Axes.x(onx_axes(Nil{}, False{})))]))
    _ : Unit <- IO.print(String.concat(["onnx_axes_b=", onx_axes_str(onx_axes(Nil{}, True{})), "/", onx_u32s(Axes.x(onx_axes(Nil{}, True{})))]))
    _ : Unit <- IO.print(String.concat(["onnx_axes_c=", onx_axes_str(onx_axes([1], False{})), "/", onx_u32s(Axes.x(onx_axes([1], False{})))]))
    _ : Unit <- IO.print(String.concat(["onnx_axes_d=", onx_axes_str(onx_axes([0, 2], True{})), "/", onx_u32s(Axes.x(onx_axes([0, 2], True{})))]))
    onx_row("onnx_axes_rows", True{})

