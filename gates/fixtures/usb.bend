# gates/fixtures/usb.bend -- the instrument moved out of `tinybendygrad/runtime/support/usb.bend`.
#
# The population is `tools/move-instrument.py`'s: every def below is called
# by nothing outside `gates/`. The port keeps the rules; this file reaches
# them as `P.`.

import Base
import ./../../tinybendygrad/runtime/support/usb.bend as P
import ./../../tinybendygrad/helpers.bend as H

def u1(nm: String, v: U32) -> String: String.concat([nm, "=", U32.show(v)])

def lines_of(xs: List<&2, String>) -> String: String.join(xs, "\n")

def HALF() -> U32: 262144          # 0x40000

def CHUNK() -> U32: U32.sub(HALF(), 512)

def usb_wire(+size: U32) -> U32:
  U32.mul(U32.div(U32.add(U32.add(size, 512), U32.sub(16384, 1)), 16384), 16384)

def usb_sentinel(+g: U32) -> U32:
  U32.or(U32.and(g, 16777215), 1358954496)

def usb_window(+is_copyin: Bool) -> U32:
  Bool.pick(U32, is_copyin, CHUNK(), U32.mul(2, CHUNK()))

def K_OPEN() -> U32: 8
