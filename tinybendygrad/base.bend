
import Base

def F32.from_bits(bits: U32) -> F32:
  match bits:
    case U32{data}: F32{data}
