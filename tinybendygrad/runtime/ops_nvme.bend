import Base
import ../helpers.bend as H

# (`tinygrad/runtime/ops_nvme.py:20`) AND `NVME_NVM_IOSQES = 6`,

# `NVMEQueue.__init__`, `ops_nvme.py:22-25`. THE QUEUE'S GEOMETRY.

type Q is Data:
  Q{qid: U32, tail: U32, phase: U32, entries: U32, sq_addr: U32, cq_addr: U32,
     sq_db: U32, cq_db: U32, db_stride: U32}


def Q.phase(q: Q) -> U32:
  match q:
    case Q{_, _, phase, _, _, _, _, _, _}: phase

# (`ops_nvme.py:38`). so the doorbell address is a function of the device's
def q.sq_db(qid: U32, +db_stride: U32) -> U32:
  U32.add(4096, U32.mul(U32.mul(2, qid), db_stride))

def q.cq_db(qid: U32, +db_stride: U32) -> U32:
  U32.add(4096, U32.mul(U32.add(U32.mul(2, qid), 1), db_stride))

# self.regs[NVME_REG_CAP // 4 + 1] << 32` (`ops_nvme.py:38`): THE LOW DWORD

# THE TIMEOUT. `timeout_ms = (cap >> 24 & 0xff) * 500` (`ops_nvme.py:38`).

# `NVMEQueue.submit`, `ops_nvme.py:27-35`. THE COMMAND WORD AND THE PHASE.

def q.next_tail(+tail: U32, +entries: U32) -> U32:
  U32.mod(U32.add(tail, 1), entries)


# the phase inversion, taken on the new tail.
def q.next_phase(+phase: U32, new_tail: U32) -> U32:
  Bool.pick(U32, U32.is_zero(new_tail), U32.xor(phase, 1), phase)


# `prp_table`, `ops_nvme.py:54-63`. THE PAGE TABLE.

# THE LIST PAGES' BYTES.



# which list page holds page `p + 1`'s slot.



# `NVMEDev.__init__`, `ops_nvme.py:34-56`. THE DEVICE'S IDENTIFY.


# the `or 8`, as a function. a zero means "not reported".

# THE LBA SHIFT'S INDEX. `128 + 4 * (ident[26] & 0xf) + 2`.




# `NVMEDev.new_queue`, `ops_nvme.py:58-62`. THE QUEUE CREATION.


# THE CREATE'S CDW10: `(q.entries - 1) << 16 | q.qid`.

# THE CREATE-CQ's CDW11: `1`. THE CREATE-SQ's IS `q.qid << 16 | 1`.

# `nvme_copies`, `ops_nvme.py:110-152`. THE COMMAND STREAM. THE LARGEST

# the `(full, rem)` split. `full` is the number of full windows.

# THE LEFTOVER BYTES.


# the wave stride. one slot is left free.



# the prp table's OFFSET for a page. sixteen bytes per page.



# THE LBA STEP, IN BLOCKS. `dev.max_xfer >> dev.lba_shift`.

# THE LBA OF COMMAND `c`. `lba0 + c * (dev.max_xfer >> dev.lba_shift)`.



# the completion's slot: the last slot of the wave.

# the doorbell's value: the slot after the wave's last.




# THE WAVES. `waves, last = full // (q.entries - 1), full % (q.entries - 1)


# `loop`, `ops_nvme.py:105`. THE LOOP IN THE COMMAND BUFFER.


# `nvme_copies`'s ASSERTION, `ops_nvme.py:126-127`. THE THREE PRECONDITIONS




# `NVMEAllocator`, `ops_nvme.py:73-82`. THE ALLOCATOR.




# `NVMEIface`, `ops_nvme.py:66-71`. THE INTERFACE.


# `NVMEDevice`, `ops_nvme.py:85-90`. THE DEVICE.

# `nvme_submit`, `ops_nvme.py:154-163`. THE DISPATCH.



def group_count(+n_calls: U32, +n_drives: U32) -> U32:
  U32.min(n_calls, n_drives)

