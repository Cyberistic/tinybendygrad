# `IQ*` quant ladders index, as the 32-bit words `gguf.py:13` splits each entry
import Base
import ./ggml_common_p1.bend as P1
import ./ggml_common_p2.bend as P2
import ./ggml_common_p3.bend as P3
import ./ggml_common_p4.bend as P4
import ./ggml_common_p5.bend as P5
import ./ggml_common_p6.bend as P6
import ./ggml_common_p7.bend as P7
import ./ggml_common_p8.bend as P8
import ./ggml_common_p9.bend as P9

def iq3xxs_grid() -> List<&2, U32>:
  P1.w()

def iq2xxs_grid() -> List<&2, U32>:
  P2.w()

def iq2xs_grid() -> List<&2, U32>:
  P3.w()

def iq3s_grid() -> List<&2, U32>:
  P4.w()

def iq2s_grid() -> List<&2, U32>:
  List.append(&2, U32, P5.w(), P6.w())

def iq1s_grid() -> List<&2, U32>:
  List.append(&2, U32, List.append(&2, U32, P7.w(), P8.w()), P9.w())

# `kvalues_iq4nl` -- ggml-common.h's sixteen int8s, as 32-bit two's complement.
def kvalues_iq4nl() -> List<&2, U32>:
  [4294967169, 4294967192, 4294967213, 4294967231, 4294967247, 4294967261,
   4294967274, 4294967286, 1, 13, 25, 38, 53, 69, 89, 113]
