import Base
import ./../tensor.bend as T
import ./../helpers.bend as H
import ./../LAWS/spec.bend as S
import ./../nn/state.bend as ST
import ./../nn/onnx.bend as ONNX
import ./../engine/jit.bend as JIT
import ./../extra/datasets/__init__.bend as D

#         jit.py:55 (upstream's `CapturedJit`), and the port says it is ported "IN FULL":