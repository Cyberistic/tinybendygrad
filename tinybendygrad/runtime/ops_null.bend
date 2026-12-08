# kernargs layout shares with upstream's `struct.pack_into` value slots, tinygrad/runtime/ops_cpu.py:58-59 symbol=__call__),
import Base
import ../helpers.bend as H
import ../device.bend as D
import ../LAWS/spec.bend as S
import ./ops_cpu.bend as C
import ./support/trace.bend as T

# ops_null.py:22, `EXEC, COPY, WAIT, STORE, TIMESTAMP = range(5)`. Five tags,
def NEXEC() -> U32: 0
def NCOPY() -> U32: 1
def NWAIT() -> U32: 2
def NSTORE() -> U32: 3
def NTIMESTAMP() -> U32: 4

def nr.words(op: U32, a0: U32, a1: U32, a2: U32) -> List<&2, U32>: [op, a0, a1, a2]

# ops_null.py:30, `self.cmd(EXEC, kernargs, len(args), self.event(...))`.
def nr.exec(kernargs: U32, nargs: U32, ev: U32) -> List<&2, U32>:
  nr.words(NEXEC(), kernargs, nargs, ev)

# ops_null.py:31, `self.cmd(COPY, dst, src, self.event(...))`.
def nr.copy(dst: U32, src: U32, ev: U32) -> List<&2, U32>: nr.words(NCOPY(), dst, src, ev)

# ops_null.py:36, `self.cmd(WAIT, signal, value, int(eq))` -- `int(eq)` is a
def nr.wait(sig: U32, val: U32, eq: Bool) -> List<&2, U32>:
  nr.words(NWAIT(), sig, val, Bool.to_u32(eq))

# ops_null.py:37, `self.cmd(STORE, signal, value)` -- TWO args, so ONE pad, and
def nr.signal(sig: U32, val: U32) -> List<&2, U32>: nr.words(NSTORE(), sig, val, 0)

# ops_null.py:34, `self.cmd(TIMESTAMP, signal.getaddr(self.devs) +
def nr.timestamp(addr: U32) -> List<&2, U32>: nr.words(NTIMESTAMP(), U32.add(addr, 8), 0, 0)


# ops_null.py:48 and :26 -- `null_events` and `event`. A process-global dict

type Nk is Data:
  Nk{dev: String, nm: String, C.key: U32}

type EvA is Data:
  EvA{hit: Bool, id: U32, evs: List<&2, Nk>}

# ops_null.py:38-46 -- `NullProgram`, the emulated executor. It is FORTY-EIGHT
type Sg is Data:
  Sg{ix: U32, nm: String, sz: U32}

type St is Data:
  St{nbytes: U32, pairs: List<&2, U32>}

# ops_null.py:48-52 -- `NullAllocator`. FOUR lines of source and the only 64-BIT
# ops_null.py:11-19 -- `NullRenderer`. Four attributes and TWO code_for_op



# `dedup` -- `list(dict.fromkeys(x))`, which RETAINS LIST ORDER (helpers.py:23) --
type Zz is Data:
  Zz{ix: U32, nm: String, z: U32}

# ops_null.py:60-66 -- `NullDevice.__init__` and the assert.

type Nul is Data:
  Nul{dev: String, renders: List<&2, C.Cr>, enc: List<&2, String>, bufz: U32,
      host: String, tl: U32, t: C.Tr}

type Pk is Data:
  Pk{ks: List<&2, U32>, e: U32}

def cmds() -> List<&2, U32>:
  List.append(&2, U32, nr.wait(11, 12, False{}),
    List.append(&2, U32, nr.timestamp(20),
      List.append(&2, U32, nr.copy(21, 22, 0),
        List.append(&2, U32, nr.timestamp(30),
          List.append(&2, U32, nr.signal(31, 32),
            List.append(&2, U32, nr.wait(41, 42, False{}),
              List.append(&2, U32, nr.wait(43, 44, False{}),
                List.append(&2, U32, nr.timestamp(50),
                  List.append(&2, U32, nr.exec(60, 2, 1),
                    List.append(&2, U32, nr.timestamp(70),
                      List.append(&2, U32, nr.wait(81, 82, False{}),
                        nr.signal(83, 84))))))))))))

def zeroed(n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+p: zeroed(p, List.append(&2, U32, acc, [0]))

type EvQ is Data:
  EvQ{tbl: List<&2, Nk>, acc: List<&2, U32>}

