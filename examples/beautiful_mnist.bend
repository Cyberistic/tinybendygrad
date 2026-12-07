# examples/beautiful_mnist.bend -- tinygrad/examples/beautiful_mnist.py (48 lines).
#
# THE UNIT IS A LAYERED GRAPH, NOT A KERNEL, and the split in this file is Python's.
# Four things live in `examples/beautiful_mnist.py` and they sit at four different
# levels of "is this a graph fact":
#
#   1. THE MODEL DEF, `Model.__init__` (:9-16): a `list[Callable[[Tensor],Tensor]]`.
#      The CALLABLES are not data and Bend has no closures, so what is portable is
#      what `nn/__init__.py` does INSIDE each layer constructor -- and that is the
#      pure-integer shape arithmetic `nn/__init__.bend`'s own header names as "the
#      best remaining candidate in the file". PORTED AND GATED, below.
#   2. THE FORWARD GRAPH, `Model.__call__` (:19) = `x.sequential(self.layers)`, and
#      `sequential` (op.py:1243) is `functools.reduce(lambda x,f: f(x), ll, self)`.
#      Graph construction, so it is portable -- but only for the layers whose mixin
#      method the substrate can build. PORTED for relu/linear/log_softmax, WALLED for
#      conv2d/max_pool2d, and the wall is the one `mixin/op.bend` already records.
#   3. THE TRAINING STEP, `train_step` (:23-27): `zero_grad`, `randint`, forward,
#      `sparse_categorical_crossentropy`, `backward`, `opt.schedule_step()`. Five of
#      those six are graph facts; `backward` is `mixin/gradient.py:20 call_gradient`
#      and is a `TODO(p3)` IN `mixin/gradient.bend` ITSELF.
#   4. THE PRETTY OUTPUT, the `trange` row (:39-43). A STRING, and the only part of
#      this example that needs no device, no fold and no graph. PORTED AND GATED.
#
# ---------------------------------------------------------------------------
# THE FOUR WALLS, each named at its Python line and at the substrate def that owns
# it. NONE OF THEM IS NEW INFORMATION: an example that hid a wall behind a
# plausible-looking graph would be worse than one that names it.
#
# AND TWO OF THE FOUR ARE NOW CLOSED IN HALF. The previous draft of this header
# recorded all four as open on the strength of `fold.bend:1620-1626`, which leaves
# PERMUTE, EXPAND, PAD, SHRINK and FLIP un-answered with the reason "`marg` -> `as_shape`
# -> `ssimplify`". FIVE units have landed since, and the reason that reason gave is no
# longer the binding constraint: `mixin/movement.bend` now PORTS the `ssimplify` arms
# themselves for a CONCRETE shape, because for an integer shape `ssimplify` IS the
# identity (ops.py:94 on an `int`, ops.py:513 on a `CONST`, and `shape_to_shape_arg`
# builds every dim from a python `int`). So each wall below now says WHICH HALF moved,
# what the measurement is, and which half is still open. A wall that is re-confirmed is
# re-confirmed with the LINE it rests on and whether that line moved, never restated.
#
#   W1  conv2d -- `tinygrad/mixin/op.py:1562`. CLOSED: THE SHAPE. `x.pad(padding_pos)`
#        at op.py:1546 is `_pad_constant`, which RETURNS ITS SOURCE when the value is
#        the additive identity (op.py:288), and `nn/__init__.py:96`'s default
#        `padding` is `0`, so the pad contributes no dim. What is left is
#        `x._pool((H,W), stride, dilation)` at op.py:1546, and op.py:1547 READS THE
#        RESULT BACK as `oy`/`ox` -- so the conv's spatial output is `_pool`'s `o_`
#        (movement.py:604) and nothing else. This file now computes it with
#        `MX.mx_pool_shape` (movement.bend:1064) and the gate rows `mdl_pool_k5`,
#        `mdl_pool_k2s2`, `mdl_walk` and `mdl_lin_in` compare that against CPython's
#        OWN `nn.Conv2d(...)(x).shape`. MEASURED, all four, three lanes identical.
#        OPEN: THE NODE. The seven `repeat`/`shrink_to`/`reshape`/`permute` calls of
#        movement.py:608-616 are still not built, so `conv2d` is still not a graph.
#        `mixin/op.bend`'s W4 (op.bend:59-65, `_cumalu` -> `_pool`) called this
#        "BUILDABLE, not CHECKABLE" and cited `fold.bend:1622-1625` for the five deferrals;
#        that citation still holds -- those lines are now 1624-1628 and still defer all
#        five -- but the VERDICT is stale, because `mxm_shape` answers those five for a
#        concrete shape and the walk now uses it. The accurate split today is SHAPE
#        CHECKED, NODE UNBUILT.
#   W2  max_pool2d -- `tinygrad/mixin/op.py:1333`. CLOSED: THE SHAPE, on the same
#        `MX.mx_pool_shape` and for the same reason: `pooled = self._pad_constant(...
#        )._pool(k_, s_, dilation)` at op.py:1370 and `return pooled.max(axis)` at
#        op.py:1371, where `axis = (-2,-1)` is op.py:1366 -- so the output is `_pool`'s
#        `noop ++ o_` with the kernel dims eaten. `s_ = stride if stride is not None
#        else k_` at op.py:1367 is the whole of `i // 2`, and `mn_pool_out` now SPELLS
#        `[2, 2]` for the stride because that is what :1367 says.
#        OPEN: THE NODE, same as W1 and one layer fewer.
#   W3  THE LOSS'S ONE-HOT AND ITS MASK. This wall was ONE wall and it is now TWO
#        halves at different states, which is why the old header's single paragraph is
#        gone. `sparse_categorical_crossentropy` (op.py:1741) builds two things from `Y`.
#        * W3a THE ONE-HOT, `Y.unsqueeze(-1)._one_hot_along_dim(C, dim=-1)`
#          (op.py:1005) -- STILL OPEN, AND THE REASON HAS MOVED AND IS NOW SHARPER.
#          The old reason was "`arange` (op.py:166) is `_pool` again", and that is no
#          longer the binding constraint: `mixin/rand.bend:539 op_arange` EXISTS and is
#          gated (`arange3`, `arange5`). What still blocks it is TWO things, both
#          MEASURED, and neither is the third:
#            - THE SHAPE IS ANSWERED AND THE GRAPH IS CPython's. This bullet used to say
#              the shape was `None{}` because `op_arange` built `_pad_constant`'s arg from
#              a `U1` "quantiser" and the graph was three nodes short with a `CAST` root.
#              BOTH WERE WRONG, and the measurement is the correction: the `U1` record is
#              a CARRIER for one scalar read several times and no `U1` value ever reached a
#              shape arg (`op_arange.full`'s `ds` is `[U1.v(q)]`, a `List<U32>`; the PAD's
#              args go through `tn_mop.pairs`' `tn_shape_arg`). What was wrong is ONE
#              NUMBER: `op_arange.put` handed `_cumalu` the pair `(n, n)` where `_pool`'s
#              `i` is the PADDED length `2n-1`, so `o_` was 1, `arange(10)`'s shape was
#              `(1,)` and the root was a `CAST` over a `(n,1)` pool. `op_arange.pk` is the
#              fix; MEASURED, `arange(10)` is `32 ADD nsrc=2 srcops=REDUCE|CONST` against
#              CPython's `32 ADD 2 REDUCE|CONST`, and the `arange_dims` row reads `10`.
#          SO `y` REMAINS A PARAMETER of `mn_loss` -- but for W3a's OTHER half only:
#          `_one_hot_along_dim` (op.py:1005) is `Y.unsqueeze(-1)` times a one-hot built
#          from `arange`, and the `unsqueeze`/`_one_hot_along_dim` pair itself is not
#          ported. `examples/beautiful_mnist.py:26` keeps its `TODO(p3)`.
#          FOR THE RECORD: `fold.bend` now ANSWERS all five movement ops (`dt_shape`'s
#          `expand_ds`/`pad_ds`/`shrink_ds`/`perm_ds`, and `move_ds` for the dtype), so the
#          "defers all five" sentence that stood here is deleted rather than refreshed.
# * W3b THE MASK, `Y.const_like(True, dtypes.bool)` (op.py:1740) -- CLOSED.
#          The old reason for the parameter was "`const_like` is `expand`, one of the
#          five ops `fold.bend` defers, so a port that materialised it would be building
#          a node whose shape nothing can check". `fold.bend` still defers EXPAND and
#          that line has NOT moved -- but it stopped being the constraint, because
#          `mxm_shape` (movement.bend:991, arms from :864) ports EXPAND's `ssimplify` arm
#          and `mxw_dims_of` (movement.bend:1504) is the merge point, and
#          `mixin/creation.bend:332 cr_const_like` is `ops.py:603-605` and is GREEN
#          there. `mn_mask` below builds the node and `w3_mask` gates its GRAPH against
#          CPython's: `3 CONST/0 CONST/0 EXPAND/2` on both sides, node for node.
#          WHAT REMAINS IS NOT A WALL BUT A SEAM: `mn_step` takes the batch size,
#          because `examples/beautiful_mnist.py:25` is `Tensor.randint(getenv("BS", 512),
#          high=X_train.shape[0])` and `mixin/rand.py` is not ported. One INTEGER cannot
#          be obtained; the graph it sizes is now built inside the step and gated.
#   W4  backward -- `tinygrad/mixin/gradient.py:20 call_gradient`. CLOSED AT THE GRAIN
#        THIS EXAMPLE NEEDS. `mixin/gradient.bend`'s `compute_gradient` (:1876) is
#        gradient.py:116-145 and `tensor.bend`'s `tn_backward` (:1694) is
#        `Tensor.backward`'s zip, so `mn_step` below seeds a `1.0` CONST, walks the loss
#        and READS BACK ONE GRAD SLOT PER WEIGHT -- `train_ngrad=1` is that row. What is
#        NOT ported is our `call_gradient`'s callback half (`CallArg.grad_fxn`), which
#        only a CUSTOM autograd function reaches, and `Tensor.grad`'s ACCUMULATING write
#        (`t.grad.assign(t.grad + g)`, tensor.py:493): this walk starts from an EMPTY
#        grads table, which is Python's `grad is None` for every target.
#
# A FIFTH ITEM WAS A DIVERGENCE AND IT IS CLOSED, and it is worth saying HOW because the
# answer is two files. `uop/fold.bend` did not answer a PERMUTE's DTYPE, so `mo_bin`'s
# promotion minted a `CAST` -- and the fold also coupled the dtype to the SHAPE, which
# `dtype_from_uop` (ops.py:134) never reads. Both are fixed there (`move_ds`), and the
# ORDER a PERMUTE reads is `marg.of`'s three arms. `mn_perm` below still spells the node
# itself, because `tn_mop`'s `AOrder` arm mints the order STACK from the order's VALUES as
# if they were arena INDICES -- `tensor.bend`'s defect, REPORTED, and the reason `lin2`'s
# fixture builds its two operands from two slots.
#
# THE LINE THAT USED TO STAND HERE WAS TRUE AND IS NOT ANY MORE: "the 2-D `dot`/`linear`
# arm is not gated green ... `unverified_lin2` is printed under a name that says so". The
# row is `lin2` and it is compared against CPython node for node.
#
# ---------------------------------------------------------------------------
# THE FOREIGN SEAM IS A PARAMETER, and it is `mnist()` at
# `tinygrad/examples/beautiful_mnist.py:33` -- `Tensor.from_url(base_url+file,
# gunzip=True)` (`tinygrad/nn/datasets.py:4`), an HTTP GET plus a gzip decode, which
# is not a graph fact at all. There is no seam to take: Bend has no HTTP client and
# `IO` is only a print. So every entry point below takes its data as parameters.
# TODO(p3) examples/beautiful_mnist.py:33  `mnist(fashion=getenv("FASHION"))` --
#   `Tensor.from_url` (nn/datasets.py:4). A foreign seam, not a wall: hand the port
#   four buffers and the port is complete.
# TODO(p3) examples/beautiful_mnist.py:25  `Tensor.randint(getenv("BS", 512),
#   high=X_train.shape[0])` -- `mixin/rand.py` is not ported, so the sampled batch is
#   `mn_step`'s first parameter.
# TODO(p3) examples/beautiful_mnist.py:24  `opt.zero_grad()` -- optim.py:33 is
#   `Tensor.grad_set`, which IS ported (`optim.bend`'s `op_zg_params`); `mn_step` needs
#   no call because `tn_backward` starts from an empty grads table (see W4).
# TODO(p3) examples/beautiful_mnist.py:36  the optimizer dispatch
#   `(nn.optim.Muon if getenv("MUON") else nn.optim.SGD if getenv("SGD") else
#   nn.optim.Adam)(...)` -- a `Config` read (P6) over three optimizers. The `Adam` arm
#   is `LAMB(..., adam=True)` (optim.py:139) and section 5 COMPOSES its `_step` from
#   `nn/optim.bend`'s pieces; the dispatch itself is the `getenv` seam.
# TODO(p3) examples/beautiful_mnist.py:30  `argmax(axis=1)` -- MEASURED ABSENT from
#   the substrate (`rg -n 'mo_argmax' tinybendygrad/mixin/op.bend` is empty). The
#   real graph is 52 nodes with PAD, SHRINK and two PERMUTEs, i.e. `_pool` again, so
#   `get_test_acc`'s first half has no gate row here at all.
# TODO(p3) examples/beautiful_mnist.py:22  `@TinyJit`, and :31 the jit'd
#   `get_test_acc` -- the JIT is the schedule cluster, `tensor.bend`'s WALL 4, which
#   belongs to another unit.
# TODO(p3) examples/beautiful_mnist.py:40  `GlobalCounters.reset()` -- runtime
#   counters, P6.
# TODO(p3) examples/beautiful_mnist.py:46  `TARGET_EVAL_ACC_PCT` and the `colored`
#   print -- `getenv` is `helpers.bend`'s `getenv_str` (an `IO(String)`) and
#   `colored` is ported, so this arm is small; it is left for a later pass rather
#   than half-ported here.
#
# ---------------------------------------------------------------------------
# THE GATE. Nothing is executed and no device is touched. Every row is either a
# STRING (the layer table, the shape walk, the printed row) or the SIGNATURE of a
# lazy graph (a `toposort` with each node's op and src COUNT), which is the format
# `tinybendygrad/mixin/op.bend` and `nn/optim.bend` already print and what
# `.agents/slop/beautiful-mnist-gate.py` prints on the CPython side, so the two
# lanes diff byte for byte:
#
#     python3 .agents/slop/beautiful-mnist-gate.py                > /tmp/py.txt
#     ./bin/bend examples/beautiful_mnist.bend                     > /tmp/bd.txt
#     ./bin/bend examples/beautiful_mnist.bend -o /tmp/bmn && /tmp/bmn > /tmp/nat.txt
#     diff /tmp/py.txt /tmp/bd.txt ; diff /tmp/py.txt /tmp/nat.txt
#
# EVERY ROW IS DERIVED FROM CPYTHON, never restated from this file, because a row
# restated from the port agrees with a wrong port. Three kinds of row exist here
# because three kinds of bug are invisible to the others: the COUNT (`mdl_count`),
# the ORDER of a signature (`relu2`'s `CONST` before its `BUFFER`), and the SHAPE
# (`mdl_walk`), which no signature can print -- `RESHAPE(REDUCE, CONST(4))` and
# `RESHAPE(REDUCE, CONST(1))` are the SAME signature.
#
# AND THE SHAPE SIDE IS NO LONGER A RESTATEMENT EITHER, WHICH WAS THE LAST TAUTOLOGY IN
# THIS GATE. `mdl_walk` and `mdl_lin_in` used to compare `mx_pool_shape` against an
# oracle that reduced `_pool`'s formula the same way the port did, so the row was green
# against a `_pool` that was wrong for any stride but this model's. The oracle now CALLS
# `nn.Conv2d(...)(x)`, `Tensor.max_pool2d()`, `Tensor.flatten(1)` and `nn.Linear(...)(x)`
# on a lazy `Tensor.empty`, so both lanes are independent derivations and a wrong `o_` on
# either turns the row RED. Three rows carry what `mdl_walk` cannot show: `mdl_pool_k5`
# and `mdl_pool_k2s2` print `_pool`'s UNREDUCED `noop ++ o_ ++ k_` (the trailing kernel
# dims are what conv2d's reduce at op.py:1553 and max_pool2d's at op.py:1371 eat), and
# `mdl_pool_ns` is a NON-SQUARE control the model itself cannot supply.
#
# THE GATE HAS THIRTY-FOUR SHARED ROWS and four BEND-ONLY ones, and every one of the four
# is named so that nobody can read it as a claim. `gates/beautiful-mnist-gate.py` filters
# them BY NAME, not by position, so a row that MOVES is never silently dropped:
#
#   adam_step              `nn.optim.Adam`'s `_step` (optim.py:161-179) as composed from
#                          `nn/optim.bend`'s pieces. CPython builds 41 nodes opening
#                          `CONST BUFFER DETACH`; the port 42 ending `MUL MUL ADD` --
#                          the difference is `_apply_update`'s `t.detach()` (optim.py:60),
#                          which `op_apply` does not build. REPORTED, not pinned.
#   train_loss, train_ngrad, train_w   `mn_step` end to end: the loss graph, the number of
#                          grad slots the backward filled (1), and the updated weight. CPython
#                          cannot answer these on the same fixture: `y` is a parameter here
#                          (W3a's `_one_hot_along_dim` is unported) so the graphs differ
#                          from the label node on.
#
# THE FOUR ROWS THAT USED TO BE HERE, AND WHY THEY ARE NOT. `row_round_*`, `lin2` and
# `arange_dims` PRINTED A FAILURE (`False`, `False`, a CAST-ridden 15-node graph, `()`) and
# each was fixed in the file that owned it -- `helpers.bend`'s `f32_fixed`, `uop/fold.bend`'s
# `move_ds`, `rand.bend`'s `op_arange.pk` -- so all three are SHARED rows now and CPython
# answers them. A row that prints False is information; a row that prints True against the
# same instrument is the same information, closed.
#
# `w3_mask` and `w3_mask2d` are the two halves of W3b and BOTH are shared: the first is
# the GRAPH (a one-dim mask's shape is unreadable on this substrate) and the second is the
# SHAPE at two dims, because a signature is `3 CONST/0 CONST/0 EXPAND/2` for EVERY dim and
# so could not see the mask's size at all before `w3_mask2d` existed (M12).
#
# The two `row_round_*` rows are the most useful thing in this file: `helpers.bend`'s
# `f32_fixed` is a TRUNCATING `%.2f` and CPython's f-string is not, so this example's
# PRETTY OUTPUT IS WRONG for roughly half of all values, and a real MNIST loss is on the
# wrong half of that line. See the rows and `nn_row_out`'s comment.

import Base
import ../tinybendygrad/tensor.bend as T
import ../tinybendygrad/helpers.bend as H
import ../tinybendygrad/LAWS/spec.bend as S
import ../tinybendygrad/uop/ops.bend as O
import ../tinybendygrad/mixin/op.bend as MO
import ../tinybendygrad/mixin/elementwise.bend as E
import ../tinybendygrad/mixin/movement.bend as MX
import ../tinybendygrad/mixin/creation.bend as CR
import ../tinybendygrad/mixin/rand.bend as RD
import ../tinybendygrad/nn/optim.bend as OP

# `String.concat` takes a `List<&2, String>`, and every column below is a list, so
# the parenthesis depth of a row is three and not nine. This is the house rule from
# `helpers.bend`'s own `colored`: build the string, do not nest the builders.
def mn_cat(xs: List<&2, String>) -> String: String.concat(xs)

# ===========================================================================
# 1. THE MODEL DEF. `Model.__init__` (examples/beautiful_mnist.py:9-16) is a list
# of CALLABLES, and a callable is not a value here, so each entry is its layer's
# CONSTRUCTOR ARGUMENTS -- which is what `nn/__init__.py` turns into shapes, and
# shapes are integers.
#
# The order is Python's, and it is the model's order, so the table is the table.
# `Tensor.relu` (:10) and `Tensor.max_pool2d` (:12) are methods on the Tensor, so
# they carry no arguments at all -- `MnRelu{}` and `MnPool{}` with none, which is
# the honest spelling of "there is nothing here". `lambda x: x.flatten(1)` (:16)
# carries its ONE argument, so `MnFlat` carries it.
# ===========================================================================

type MnLayer is Data:
  MnConv{cin: U32, cout: U32, k: U32}
  MnRelu{}
  MnBn{c: U32}
  MnPool{}
  MnFlat{d: U32}
  MnLin{i: U32, o: U32}

# `H.prod` (helpers.py:14) is `functools.reduce(operator.mul, x, 1)`, and
# `helpers.bend`'s `prod_u32` IS that, so this is the call and not a second copy.
# `nn/__init__.py:104`'s `prod(self.kernel_size)` is the only `prod` on this path.
def mn_prod(xs: List<&2, U32>) -> U32: H.prod_u32(xs)

# `self.kernel_size = make_tuple(kernel_size, 2)` -- nn/__init__.py:98, and
# `make_tuple` (helpers.py:50) is `(x,)*cnt if isinstance(x, int) else tuple(x)`.
# Every `nn.Conv2d` in this example passes an int (`5`, `5`, `3`, `3`), so the int
# arm is the only reachable one and `k` IS `self.kernel_size[0] == kernel_size[1]`.
def mn_ktuple(+k: U32) -> List<&2, U32>: [k, k]

# `d*(k-1)//2` with `d == 1` is `(k-1)//2` -- nn/__init__.py:102.
def mn_pad_lo(k: U32) -> U32: U32.div(U32.sub(k, 1), 2)

# The SECOND element of that pair, `d*(k-1) - d*(k-1)//2` -- nn/__init__.py:102.
def mn_pad_hi(+k: U32) -> U32: U32.sub(U32.sub(k, 1), mn_pad_lo(k))

# `flatten(pad)` over `pad = [(d*(k-1)//2, d*(k-1)-d*(k-1)//2) for d,k in zip(
# make_tuple(dilation, 2)[::-1], self.kernel_size[::-1])]` -- nn/__init__.py:102-104,
# reached only when `padding` is the string `'same'`. This example passes NO
# padding (nn/__init__.py:96's default is `0`), so the `'same'` arm does NOT FIRE for
# any layer here and `mx_pool_shape` never sees a padded input. It is ported anyway
# because it is the arithmetic a reader of `Conv2d` looks for first, and `mdl_pad*` pins
# that the model does not take it.
def mn_pad_same(+k: U32) -> List<&2, U32>:
  [mn_pad_lo(k), mn_pad_hi(k), mn_pad_lo(k), mn_pad_hi(k)]

def mn_pad_str(+k: U32) -> String:
  mn_cat([U32.show(mn_pad_lo(k)), ",", U32.show(mn_pad_hi(k)), ",",
    U32.show(mn_pad_lo(k)), ",", U32.show(mn_pad_hi(k))])

# `scale = 1 / math.sqrt(in_channels * prod(self.kernel_size))` -- nn/__init__.py:104.
# `F32.sqrt` and `F32.div` are laws; `U32.to_f32` is an unfilled law that
# `tensor.bend`'s header says live code may not call, but `mixin/op.bend`'s rule 5
# MEASURED it working on bend 2.0.34 (`F32.show(U32.to_f32(7))` prints `7` in both
# lanes) and `helpers.bend`'s own `f32_frac.next` calls it. So it is a call, and
# `mdl_scale` pins the f32 this expression produces against CPython's
# `struct.pack('f', 1/math.sqrt(...))`.
def mn_scale(ci: U32, k: U32) -> F32:
  F32.div(1.0, F32.sqrt(U32.to_f32(U32.mul(ci, mn_prod(mn_ktuple(k))))))

# `bound = 1 / math.sqrt(in_features)` -- nn/__init__.py:173. NOT a call to
# `mn_scale`: the two lines are separate in Python (nn/__init__.py:104 and :173) and a
# shared helper would be a NEW abstraction, which the brief forbids.
def mn_bound(i: U32) -> F32: F32.div(1.0, F32.sqrt(U32.to_f32(i)))

# THE LAYER TABLE. Fourteen entries, in Python's order, from
# examples/beautiful_mnist.py:9-16. `MnPool` is `Tensor.max_pool2d` at :12 and :15
# and takes no argument in this example.
def mn_layers() -> List<&2, MnLayer>:
  [MnConv{1, 32, 5}, MnRelu{}, MnConv{32, 32, 5}, MnRelu{}, MnBn{32}, MnPool{},
   MnConv{32, 64, 3}, MnRelu{}, MnConv{64, 64, 3}, MnRelu{}, MnBn{64}, MnPool{},
   MnFlat{1}, MnLin{576, 10}]

def mn_len() -> U32: U32.from_nat(List.length(&2, MnLayer, mn_layers()))

# THE NAME COLUMN: `type(l).__name__` is what a CPython oracle prints for each entry.
# It cannot catch a transposed layer, which is what the argument column is for.
def mn_name.of(l: MnLayer) -> String:
  match l:
    case MnConv{cin, cout, k}: "conv2d"
    case MnRelu{}: "relu"
    case MnBn{c}: "batchnorm"
    case MnPool{}: "max_pool2d"
    case MnFlat{d}: "flatten"
    case MnLin{i, o}: "linear"

# THE ARGUMENT COLUMN, which is the part a signature cannot see: `nn.Conv2d(1, 32,
# 5)` and `nn.Conv2d(32, 1, 5)` build DIFFERENT graphs and print the SAME name.
# `c` is `out_channels` for a conv, `sz` for a BatchNorm, `start_dim` for the flatten
# and `(in_features, out_features)` for a Linear.
def mn_args(l: MnLayer) -> String:
  match l:
    case MnConv{cin, cout, k}: mn_cat([U32.show(cin), ",", U32.show(cout), ",", U32.show(k)])
    case MnRelu{}: ""
    case MnBn{c}: U32.show(c)
    case MnPool{}: ""
    case MnFlat{d}: U32.show(d)
    case MnLin{i, o}: mn_cat([U32.show(i), ",", U32.show(o)])

def mn_cell(+l: MnLayer) -> String: mn_cat([mn_name.of(l), "(", mn_args(l), ")"])

def mn_table.go(+ls: List<&2, MnLayer>, acc: String) -> String:
  match ls:
    case Nil{}: acc
    case l <> +t: mn_table.go(t, mn_cat([acc, mn_cell(l), " "]))

def mn_table() -> String: mn_table.go(mn_layers(), "")

# `nn.BatchNorm(sz, eps=1e-5, affine=True, track_running_stats=True, momentum=0.1)`
# -- nn/__init__.py:33. Five parameters and FOUR TENSORS: `weight = Tensor.ones(sz)`
# and `bias = Tensor.zeros(sz)` (:36-37), `num_batches_tracked = Tensor.zeros(dtype=
# 'long')` (:39) and `running_mean`/`running_var = Tensor.zeros(sz)`/`Tensor.ones(sz)`
# (:40). The three `is_param_(False)` flags (nn/__init__.py:39-40) are `tensor.py:125`
# and ARE ported (`T.tn_is_param_`); they are a flag and do not change a shape, so
# `mdl_bn` pins the four shapes and `nn/optim.bend`'s `op_filter` pins the flag.
def mn_bn.go(+s: String) -> String:
  mn_cat(["w=(", s, ",) b=(", s, ",) rm=(", s, ",) rv=(", s, ",) nbt=(1,)"])

def mn_bn(l: MnLayer) -> String:
  match l:
    case MnBn{c}: mn_bn.go(U32.show(c))
    case _: ""

# THE CONV AND LINEAR PARAMETER SHAPES. `Tensor.uniform(out_channels,
# in_channels//groups, *self.kernel_size, ...)` (nn/__init__.py:105) with
# `groups == 1`, `Tensor.uniform(out_channels, ...)` (:106) for the bias, and
# `Tensor.uniform(out_features, in_features, ...)` / `Tensor.uniform(out_features,
# ...)` (nn/__init__.py:174-175). `groups == 1` is the model's value (nn/__init__.py:97
# 's default) so `in_channels//groups` IS `in_channels`; the division is not written,
# because a row that cannot fire is a row that cannot be wrong, and `mdl_conv0_w` is
# the row that says which arm is live.
# `self.kernel_size` is printed TWICE and `k` is read twice in one body, and a `match`
# binder cannot be `+`, so the arm is a CALL into a def whose parameters can be. This
# is the same reason `mo_reshape.pick` is a def.
def mn_conv_w.go(+cin: U32, +cout: U32, +k: U32) -> String:
  mn_cat([U32.show(cout), "x", U32.show(cin), "x", U32.show(k), "x", U32.show(k)])

def mn_conv_w(l: MnLayer) -> String:
  match l:
    case MnConv{cin, cout, k}: mn_conv_w.go(cin, cout, k)
    case _: ""

def mn_conv_b(l: MnLayer) -> String:
  match l:
    case MnConv{cin, cout, k}: mn_cat(["(", U32.show(cout), ",)"])
    case _: ""

def mn_lin_w(l: MnLayer) -> String:
  match l:
    case MnLin{i, o}: mn_cat(["(", U32.show(o), ",", U32.show(i), ")"])
    case _: ""

# THE SCALE COLUMN, and it is HEX f32 BITS and not a decimal, which is a correction
# this file's first draft needed. `f"{scale:.6f}"` was the obvious spelling and it is
# WRONG twice over: `H.f32_fixed` TRUNCATES (see `row_round_*`), and
# `1/sqrt(32*3*3)` = 0.0589255653321743 truncates to `0.058925` where CPython's
# `printf` rounds to `0.058926` -- so two of this model's four scales would DISAGREE with
# CPython through no bug of the port's own. The BITS are exact on both sides:
# `F32.bits` on the Bend lane and `struct.pack('>f', x).hex()` on the CPython lane.
# A scale column that cannot see a one-ULP error is a column that cannot be wrong
# about one either, and this model's four scales differ at the fifth decimal, so six
# decimals is the precision the claim needs.
# `"0123456789abcdef"[d]` is Python's own spelling and it is what makes this a TABLE
# rather than arithmetic, so the digit alphabet lives in one place and
# `mn_hexdig_u32` is the only place that indexes it.
# `"0123456789abcdef"[d]` is Python's own spelling of the digit alphabet, and it is
# TWO branches and not a table: `d < 10` is `'0'+d` and `d >= 10` is `'a'+d-10`, so
# the offsets are 48 and 87. The test is a `Bool` PARAMETER because a `match` may not
# scrutinise a call (rule 1) and `U32.is_lt` is one.
def mn_hexdig_u32.of(lt: Bool, d: U32) -> U32:
  match lt:
    case True{}: U32.add(48, d)
    case _: U32.add(87, d)

def mn_hexdig_u32(+d: U32) -> U32: mn_hexdig_u32.of(U32.is_lt(d, 10), d)

def mn_hexdig(d: U32) -> String: String.from_list([Char.from_u32(mn_hexdig_u32(d))])



# EIGHT DIGITS ALWAYS, MOST SIGNIFICANT FIRST, so a leading zero nibble is printed --
# which is the whole reason the countdown is a parameter and not "while v != 0": an f32
# whose top nibble is 0 (every magnitude below 2^-1, which is half of this column's
# values if `bound` were smaller) would print seven digits and CPython prints eight.
# The digit is `v >> (4*(n-1)) & 15` -- `U32.shrn` and `U32.mod` are the two laws, and
# `mn_shift` is a def because the pattern binder `p` is read twice and a `+` on a
# binder is what `Succ{+p}` spells.
def mn_shift(p: Nat) -> Nat: Nat.mul(4n, p)

def mn_hexdig_n(v: U32) -> String: mn_hexdig(U32.mod(v, 16))

def mn_f32hex.go(n: Nat, +v: U32, acc: String) -> String:
  match n:
    case 0n: acc
    case Succ{+p}: mn_f32hex.go(p, v, String.append(acc, mn_hexdig_n(U32.shrn(v, mn_shift(p)))))

def mn_f32hex(x: F32) -> String: mn_f32hex.go(8n, F32.bits(x), "")

def mn_scale_col(l: MnLayer) -> String:
  match l:
    case MnConv{cin, cout, k}: mn_f32hex(mn_scale(cin, k))
    case MnLin{i, o}: mn_f32hex(mn_bound(i))
    case _: ""

# ===========================================================================
# 2. THE FORWARD SHAPE WALK. `x.sequential(self.layers)` (op.py:1243) reduces over the
# layer list carrying a shape, and no closures means the walk dispatches on the layer
# tag in a `match`. One def, self-call first and shrinking -- exactly the shape
# `tn_rop.ins` and `tn_iaxis.go` already use in this codebase.
#
# THE STATE IS A `Data` AND NOT FOUR `U32`s, because a `match` may not scrutinise a
# computed value (bend2-constraints rule 2) and a self-call needs ONE shrinking
# argument, so the whole walk state is one record.
# ===========================================================================

type MnShape is Data:
  MnShape{n: U32, c: U32, h: U32, w: U32}

def mn_in() -> MnShape: MnShape{1, 1, 28, 28}

# ---------------------------------------------------------------------------
# THE SHAPE HALF OF W1 AND W2 IS CLOSED, AND IT IS `_pool`'s OWN ARITHMETIC.
#
# The previous draft of this file spelled the conv and the pool as `i - k + 1` and
# `i // 2` -- the ARITHMETIC REDUCED for `padding == 0`, `dilation == 1` and this
# model's two (kernel, stride) pairs -- and gated the result against a CPython oracle
# that reduced the formula the same way. Two same-reductions agreeing is a tautology,
# so those rows could not have seen `_pool` being wrong, and `_pool` IS wrong for
# stride != kernel in a way `i // 2` cannot express.
#
# `MX.mx_pool_shape` (movement.bend:1064) is `movement.py:598 _pool`'s OUTPUT shape:
# `noop ++ o_ ++ k_` with `o_` the `ceildiv(i - d*(k-1), s)` of movement.py:604 and `k_`
# the kernel. `mixin/movement.bend`'s header gives the measurement that this is safe on
# a CONCRETE shape -- `ssimplify` is the identity on an `int` and on a `CONST` (ops.py:94
# and ops.py:513), and `shape_to_shape_arg` (ops.py:106) builds every dim from python
# ints -- and CPython confirms it here: `Tensor.empty((1,1,28,28))._pool((5,5), 1, 1)
# .shape` is `(1,1,24,24,5,5)` and `Tensor.empty((1,32,20,20))._pool((2,2), 2, 1).shape`
# is `(1,32,10,10,2,2)`. Those are the `mdl_pool_*` rows.
#
# WHAT IS STILL NOT CLOSED IS THE NODE, and it is a different statement: the seven
# `repeat`/`shrink_to`/`reshape`/`permute` calls of movement.py:608-616 are still not
# built here, so `conv2d` and `max_pool2d` are still not GRAPHS. W1 and W2 are now
# "SHAPE CLOSED, NODE OPEN", and the two halves are named apart on purpose.
# ---------------------------------------------------------------------------

# `_pool`'s OUTPUT SHAPE, `noop ++ o_ ++ k_`, which is `(nd - ni) + ni + ni` dims and is
# NOT TRUNCATED HERE. Both of those are MEASUREMENTS and not shortcuts:
#
#   * NOT `nd - ni`. `mx_pool_shape` (movement.bend:1064) returns `noop ++ o_ ++ k_` and
#     `mx_pool_shape.of` (movement.bend:1061) builds it by joining the two halves the
#     FINAL PERMUTE interleaves (movement.py:616) -- so `o_` and `k_` are BOTH there and
#     the reduce at op.py:1553 and op.py:1371 is what eats `k_`.
#   * NOT truncated to `nd` EITHER. A first draft took the first `nd` of it, and the
#     mutation that took `nd + ni` instead MOVED NOTHING -- because both lists agree at
#     every index the walk reads (0, 1, 2 and 3 are `n`, `c`, `o_h`, `o_w` either way)
#     and the take's only other effect is two trailing dims nobody reads. So the take was
#     DEAD CODE and it is gone. The four reads are in `mn_conv_out`/`mn_pool_out`, and
#     `mdl_pool_*` is the row that keeps the `k_` half visible.
def mn_pool_full(s: MnShape, k: List<&2, U32>, st: List<&2, U32>) -> List<&2, U32>:
  match s:
    case MnShape{n, c, h, w}: MX.mx_pool_shape([n, c, h, w], k, st, [1, 1])

# `mx_pool_shape`'s LAST TWO ELEMENTS are what conv2d's reduce at op.py:1553 and
# max_pool2d's at op.py:1371 consume, and the REDUCED walk shape cannot show them. The
# `mdl_pool_*` rows print this whole list, which is the only place they are visible.
def mn_pool_show(ds: List<&2, U32>) -> String: MX.mx_show(ds)

# `Maybe.default` is `List.get`'s unwrapper; the index is always in range because
# `mx_pool_shape` always answers `nd + ni >= 4` dims, so the default is unreachable. That
# IS A BLIND SPOT and it is in the mutation table: changing `0` to `1` moves nothing,
# which is what an unreachable fallback should do, and the row that makes the INDEX reads
# observable anyway is `mdl_pool_ns`.
def mn_at(ds: List<&2, U32>, i: Nat) -> U32: Maybe.default(&2, U32, List.get(&2, U32, ds, i), 0)

# THE NON-SQUARE CONTROL, and it exists for a MEASURED reason. Every shape in this model
# is square -- `mdl_in` is `(1,1,28,28)` and every kernel is `k x k` -- so `o_h` and `o_w`
# are EQUAL at every step, and the mutation that made `mn_conv_out` read its WIDTH from
# index `2` instead of index `3` MOVED NOTHING across the whole walk. Fourteen square
# layers structurally cannot tell the height read from the width read, and no mutation of
# `mdl_walk` will ever see it. So one fixture is NOT square, and this row supplies what
# the model itself cannot: CPython answers it with `nn.Conv2d(1, 32, 5)` on a `(1,1,
# 28,30)` tensor and the port answers it with `mn_conv_out` -- the same def the walk uses,
# index for index. It is NOT a change-detector against `mixin/movement.bend`: that file's
# rows gate `_pool`'s arithmetic and cannot see WHICH INDEX this file reads out of it.
def mn_ns() -> MnShape: MnShape{1, 1, 28, 30}

# `nn.Conv2d(1, 32, 5)` with `padding == 0` (nn/__init__.py:96's default) and
# `stride == dilation == 1` (op.py:1562's defaults). `x.pad(padding_pos)` at
# op.py:1546 is `_pad_constant`, which RETURNS ITS SOURCE UNCHANGED when the pad value
# is the additive identity (op.py:288), so the pad contributes no dim. What is left is
# `x._pool((H,W), stride, dilation)` at op.py:1546, and `x.shape[4]`/`x.shape[5]` at
# op.py:1547 are NAMED `oy`/`ox` -- so the conv's spatial output IS `_pool`'s `o_`, read
# off the node rather than derived from a formula. `cout` is not in `_pool` at all: it
# arrives at op.py:1559 (`groups * (rcout - added_output_channels)` out of `weight`),
# which is why it is the one field `mn_pool_full` does not carry.
def mn_conv_out(s: MnShape, cout: U32, +k: U32) -> MnShape:
  +ds = mn_pool_full(s, [k, k], [1, 1])
  MnShape{mn_at(ds, 0n), cout, mn_at(ds, 2n), mn_at(ds, 3n)}

# `Tensor.max_pool2d` with its defaults `kernel_size=(2,2)`, `stride=None`,
# `dilation=1`, `padding=0` (op.py:1333). `s_ = stride if stride is not None else k_`
# at op.py:1367 is the whole of the `i // 2` reduction, and it is the reason the stride
# list is `[2,2]` and NOT `[1,1]`: passing `[1,1]` would build a DIFFERENT graph, and
# `mn_pool_k2s2` is the row that sees it.
def mn_pool_out(s: MnShape) -> MnShape:
  +ds = mn_pool_full(s, [2, 2], [2, 2])
  MnShape{mn_at(ds, 0n), mn_at(ds, 1n), mn_at(ds, 2n), mn_at(ds, 3n)}

# `x.flatten(1)` -- movement.py:345, `start_dim=1`, so dims `1..ndim-1` collapse into
# one and the result is `(n, c*h*w)`. THIS FILE CARRIES IT AS A 4-FIELD RECORD WITH
# `h = w = 1`, which is a deliberate divergence: a 2-D shape and a 4-D shape with two
# unit dims are the same Tensor shape to every reader of this file, and one record is
# one fewer type. `mdl_walk` is printed as the CPython tuple, so the divergence is
# invisible in every row.
def mn_flat_out(s: MnShape) -> MnShape:
  match s:
    case MnShape{n, c, h, w}: MnShape{n, U32.mul(U32.mul(c, h), w), 1, 1}

def mn_linear_out(s: MnShape, o: U32) -> MnShape:
  match s:
    case MnShape{n, c, h, w}: MnShape{n, o, 1, 1}

# THE TAG DISPATCH, hoisted out of the walk so that each layer's line is one line.
def mn_step_shape.of(l: MnLayer, s: MnShape) -> MnShape:
  match l:
    case MnConv{cin, cout, k}: mn_conv_out(s, cout, k)
    case MnRelu{}: s
    case MnBn{c}: s
    case MnPool{}: mn_pool_out(s)
    case MnFlat{d}: mn_flat_out(s)
    case MnLin{i, o}: mn_linear_out(s, o)

def mn_walk.go(+ls: List<&2, MnLayer>, +s: MnShape) -> MnShape:
  match ls:
    case Nil{}: s
    case l <> +t: mn_walk.go(t, mn_step_shape.of(l, s))

def mn_out() -> MnShape: mn_walk.go(mn_layers(), mn_in())

# `(1, 32, 24, 24)` for a 4-D shape and `(1, 576)` for a flattened one. `h*w == 1` is
# the flattened test, and it is the PRODUCT rather than `h == 1` because every shape in
# this model has `h >= 1`, so both spellings agree here and the product is the one
# that cannot print a 4-D `(1, 10)`.
def mn_shape2(n: U32, c: U32) -> String: mn_cat(["(", U32.show(n), ",", U32.show(c), ")"])

def mn_shape4(n: U32, c: U32, h: U32, w: U32) -> String:
  mn_cat(["(", U32.show(n), ",", U32.show(c), ",", U32.show(h), ",", U32.show(w), ")"])

def mn_shape_str.of(flat: Bool, n: U32, c: U32, h: U32, w: U32) -> String:
  match flat:
    case True{}: mn_shape2(n, c)
    case _: mn_shape4(n, c, h, w)

# `h * w == 1` needs both `h` and `w` and each is read twice (once in the product,
# once in the arm), so the TEST is a def and the arms' parameters are `+`. Same rule
# as `mn_conv_w.go`.
def mn_shape_str.go(+n: U32, +c: U32, +h: U32, +w: U32) -> String:
  mn_shape_str.of(U32.is_eq(U32.mul(h, w), 1), n, c, h, w)

def mn_shape_str(s: MnShape) -> String:
  match s:
    case MnShape{n, c, h, w}: mn_shape_str.go(n, c, h, w)

# THE WALK, printed one row per layer so a reader can see WHERE the shape changes.
def mn_walk_row.go(+ls: List<&2, MnLayer>, +s: MnShape, acc: String) -> String:
  match ls:
    case Nil{}: acc
    case l <> +t:
      mn_walk_row.go(t, mn_step_shape.of(l, s),
        mn_cat([acc, mn_name.of(l), "=", mn_shape_str(mn_step_shape.of(l, s)), " "]))

def mn_walk_row() -> String: mn_walk_row.go(mn_layers(), mn_in(), "")

# THE SHAPE `nn.Linear(576, 10)` RECEIVES: the walk over the FIRST THIRTEEN layers, with
# the Linear's own `out_features` left out. It is a row and NOT `mn_out()` because
# `mn_out()` is `(1, 10)` whatever the conv and pool arithmetic does -- `out_features`
# overwrites the last dim and the batch never changes -- so it is a row no conv bug can
# move. MEASURED: M1, M3 and M4 in the mutation table below leave `mdl_out` at `(1, 10)`
# and move only `mdl_walk`. The 576 is the number the model's own last layer asserts
# (examples/beautiful_mnist.py:16), so this row is the walk AGREEING WITH THE MODEL, and
# it is the only row that says so.
# THIRTEEN ENTRIES: the fourteen-layer table with its LAST element dropped, and it is a
# self-call over the list TAIL with NO countdown, because the last element is exactly the
# one whose tail is `Nil{}` -- `x.sequential(ll[:-1])` in Python, and the stop condition
# is the EMPTY TAIL rather than a count. That is `List.length` avoided entirely, and it is
# why this def is four lines.
def mn_head13.go(+ls: List<&2, MnLayer>, +acc: List<&2, MnLayer>) -> List<&2, MnLayer>:
  match ls:
    case Nil{}: acc
    case l <> Nil{}: acc
    case l <> +t: mn_head13.go(t, List.append(&2, MnLayer, acc, [l]))

def mn_lin_in() -> MnShape: mn_walk.go(mn_head13.go(mn_layers(), Nil{}), mn_in())

# The shape ENTERING the first `Tensor.max_pool2d` (examples/beautiful_mnist.py:12), which
# is the sixth layer's input and the argument `mdl_pool_k2s2` pools. It is its own walk
# because `mdl_walk` prints shapes AFTER each step and this row needs one BEFORE. The
# stop is the LAYER and not a `Bool` parameter, because a `Bool` parameter would make the
# arms `mn_pool_in.at`/`mn_pool_in.go` and those two call each other, which is mutual
# recursion and is refused; matching `MnPool{}` as the head keeps the recursion in one def.
def mn_pool_in.go(+ls: List<&2, MnLayer>, +s: MnShape) -> MnShape:
  match ls:
    case Nil{}: s
    case MnPool{} <> +t: s
    case l <> +t: mn_pool_in.go(t, mn_step_shape.of(l, s))

def mn_pool_in() -> MnShape: mn_pool_in.go(mn_layers(), mn_in())

# ===========================================================================
# 3. THE FORWARD GRAPH, for the layers whose mixin method BUILDS on the substrate
# today. Each recipe is the layer's `__call__` with Python's mixin method spelled out
# of what IS built, and each carries the line it ports.
#
# `nn.Linear.__call__` (nn/__init__.py:184) is `x.linear(weight, bias)` and
# `Tensor.linear` (op.py:1254) is
#     x = self.mul(weight) if len(weight.shape) == 1 else self.dot(weight)
#     return x.add(bias) if bias is not None else x
# so there are TWO arms and they are not the same graph. The 1-D-weight arm is a
# broadcast MUL and an ADD (`lin1`), and the 2-D-weight arm is `dot` -- two RESHAPEs, a
# PERMUTE, a MUL and a REDUCE -- which is `mn_dot2` and the `lin2` row.
#
# THE FIXTURE BUFFERS. `Tensor([1.,2.,3.,4.], device='PYTHON')` is ONE BUFFER and
# `Tensor([[1.,2.],[3.,4.]], device='PYTHON')` is that buffer RESHAPED, which is
# `mixin/op.bend`'s `mo_fx1d`/`mo_fx2d` and the reason its own `lit1d`/`lit2d` rows
# have the node counts they do. A BUFFER needs a device for its `ParamArg`, which is
# `tensor.bend`'s WALL 2, so the node is built here with `buffer=None` -- the one
# field of `ParamArg` that needs one -- exactly as `mixin/op.bend`'s `mo_buf4` does.
# `mn_buf1` is a CALL to nothing: it is this file's own fixture builder and the only
# reason it is spelled here rather than reused is that op.bend's `mo_buf4` hard-codes
# `size = 4`, which is right for its rows and wrong for a second bias of size 2.
# ===========================================================================

# The element count is NOT a field of `ParamArg` (upstream 72f98ffe0 moved it to
# `src[0]`), so it appears in `mn_buf1`'s `UOp.new.param` and not here. This comment
# used to name the old thirteen-field order and `Some{size}` sat third; deleting the
# field is the whole migration and the record is `slot, dtype, vmin_vmax, ...`.
def mn_pbuf(slot: U32, dt: S.Dt) -> O.ParamArg:
  O.ParamArg{slot, dt, None{}, None{}, S.AGlobal{}, Some{S.D1{0}},
    False{}, None{}, None{}, False{}, None{}, None{}}

def mn_buf1(ar: O.Arena, slot: U32, size: U32) -> T.Tensor:
  +f = O.UOp.new.param(ar, O.OpsBUFFER{}, Some{size}, O.AParam{mn_pbuf(slot, S.single())}, O.TNone{})
  T.tn_wrap_uop(O.Found.ar(f), O.Found.i(f))

def mn_zero() -> E.Ew: E.ECon{O.CFloat{0.0}}

# `Tensor.relu` -- elementwise.py:674: `(self > 0).where(self, 0)`, and the NOTE says
# "if you write this as self.maximum(0) the gradient is wrong, passing through half
# when self is 0", so it is a CMPLT and a WHERE and NOT a MAX. `E.ew_gt` is
# elementwise.py's own `>` and `E.ew_where` is its own `where`; both are CALLS.
def mn_relu(+x: T.Tensor) -> T.Tensor: E.ew_where(E.ew_gt(x, mn_zero()), E.ETen{x}, mn_zero())

# `Tensor.linear`'s 1-D-weight arm -- op.py:1268 `self.mul(weight)` then :1269
# `x.add(bias)`. `MO.mo_mul` and `MO.mo_add` are `mixin/op.bend`'s own, which exist
# because of its W9 (the arena-half promotion defect), so they are the CALLS and
# calling `E.ew_mul` here would be the bug op.bend's header documents.
# THE 1-D-WEIGHT ARM, and the BIAS IS BUILT INSIDE IT and not passed in, which is a
# divergence forced by the arena rule and it is worth the two sentences it costs.
# Python's `x.linear(w, bias)` is op.py:1268's MUL followed by op.py:1269's ADD over a
# `bias` that already exists, because Python's ucache is GLOBAL and interning order
# does not matter. Here a node is an INDEX into an append-only arena, so a bias
# interned BEFORE the MUL sits at the index the MUL then wants, and the MUL overwrites
# it. MEASURED: passing the bias in printed `4 BUFFER/0 BUFFER/0 MUL/2 ADD/2` -- one
# BUFFER and a CAST where CPython prints three BUFFERs, a MUL and an ADD, and the row
# would have been wrong by construction. Building the bias after the MUL puts it at the
# next free index, which is what Python's interning does implicitly.
# So the bias arrives as a SLOT and a SIZE -- the two integers `Tensor.uniform(
# out_features, ...)` (nn/__init__.py:175) fixes -- and the buffer is a fact this file
# can build with no device.
def mn_lin1(+x: T.Tensor, +w: T.Tensor, bslot: U32, bsize: U32) -> T.Tensor:
  +m = MO.mo_mul(x, w)
  MO.mo_add(m, mn_buf1(T.Tensor.ar(m), bslot, bsize))

# THE `lin1` FIXTURE, and it is a def rather than three inline calls because of THE
# ARENA RULE (tensor.bend's rule 5): three `Arena.empty()`s are three arenas and an
# index means nothing outside its own, so a fixture that built its x, its w and its b
# from separate empties would intern each of them at index 0 and print a graph with no
# MUL in it. MEASURED: that spelling printed `3 BUFFER/0 CAST/1 ADD/2` -- the MUL's
# operand was the ADD's own node, and the row would have been GREEN against a
# three-buffer oracle only by accident. ONE arena, threaded, is the fix, and it is the
# same rule `mixin/op.bend`'s header states five times over.
def mn_lin1_fx() -> T.Tensor:
  +ar = O.Arena.empty()
  +x = mn_buf1(ar, 0, 4)
  +w = mn_buf1(T.Tensor.ar(x), 1, 4)
  mn_lin1(x, w, 2, 2)

# `Tensor.linear`'s 2-D-weight arm -- op.py:1254 `self.dot(weight)` (op.py:359), which
# is `x.reshape(...)`, `w.reshape(...).transpose(-1, axis_w)`, `(x*w).sum(-1,
# dtype).cast(least_upper_dtype(...))`. The two RESHAPEs are `MO.mo_reshape`, the CAST is
# `fold.bend`'s `least_upper` on two identical f32s (no node), and the PERMUTE is
# `mn_perm`, which now builds the ORDER the way `_mop` does.
#
# THE ORDER IS `src[1]`, A SHAPE ARG -- `UOp._mop` is `src=(self,)+UOp.sink(
# *[shape_to_shape_arg(arg)]).src` (ops.py:784) and `marg` reads it back with
# `as_shape` (ops.py:772). `T.tn_mop`'s `AOrder` arm spells `tn_shape_arg.of(ys, ar)`,
# which builds the STACK's srcs from the VALUES as if they were arena INDICES: for
# `[2, 1, 0]` the order node's srcs are whatever sits at indices 2, 1, 0 (MEASURED on
# this fixture: `STACK` with `srcops=BUFFER|CONST|NOOP`), so the fold cannot read the
# order and `lin2` printed a graph with no PERMUTE of the right shape at all. That is
# `tensor.bend`'s `tn_shape_arg` and it is ANOTHER UNIT's file, so the order is built
# with the ONE builder that is right -- `O.shape_arg_found`, which is
# `shape_to_shape_arg` including the length-1 bare-CONST arm.
def mn_perm(+ar: O.Arena, t: T.Tensor, ys: List<&2, U32>) -> T.Tensor:
  +sk = O.shape_arg_found(ar, ys)
  +n = O.UOp.new(O.Found.ar(sk), O.OpsPERMUTE{}, [T.Tensor.u(t), O.Found.i(sk)], O.ANone{}, O.TNone{})
  T.tn_new(O.Found.ar(n), O.Found.i(n))

# TWO BUFFERS, WITH TWO SLOTS. `MO.mo_fx2d`/`MO.mo_i1d` are op.bend's fixtures and both
# use slot 0, so `w`'s RESHAPE was over the SAME buffer as `x`'s -- MEASURED as one
# `BUFFER/1` in this row against CPython's two, and no count row could see it. `mn_buf1`
# takes the slot for exactly this reason.
def mn_dot2() -> T.Tensor:
  +x = MX.mxw_reshape(mn_buf1(O.Arena.empty(), 0, 4), [2, 2])
  +w = MX.mxw_reshape(mn_buf1(T.Tensor.ar(x), 1, 4), [1, 2, 2])
  MO.mo_sum(False{}, MO.mo_mul(x, mn_perm(T.Tensor.ar(w), w, [2, 1, 0])), [2])

# `Tensor.log_softmax` -- op.py:686, with `axis=None` reduced to `range(self.ndim)`
# (reduce.py:15). `MO.mo_log_softmax` IS that (op.bend:1100) and it is GREEN there, so
# this file CALLS it and does not re-gate it: re-gating a neighbouring file's row would
# be a change-detector test, which the brief forbids.
def mn_lsm(+x: T.Tensor) -> T.Tensor: MO.mo_log_softmax(x, MO.mo_ax_all(x))

# ===========================================================================
# 4. THE LOSS. `sparse_categorical_crossentropy` -- op.py:1721.
#
# TODO(p3) mixin/loss.bend  `sparse_categorical_crossentropy`'s home is THIS file's
#   `mixin/loss.bend`, which is another unit's in this wave and exports `_do_reduction` and
#   `binary_crossentropy` only (`rg '^def ls_'`). `mn_loss` below is op.py:1741-1745's
#   arithmetic for THIS example and a duplicate of the port nobody wrote twice on purpose --
#   when that file grows the def, delete this one and call it.
#     log_probs = self.log_softmax()                                     # :1741
#     loss_mask = Y.ne(ignore_index) if ignore_index != -1 else Y.const_like(True, bool)
#     y         = Y.unsqueeze(-1)._one_hot_along_dim(self.shape[-1], dim=-1) * loss_mask.unsqueeze(-1)
#     smoothing = label_smoothing * (log_probs.mean(-1) * loss_mask)     # :1745
#     unreduced = ((1 - label_smoothing) * (log_probs * y).sum(-1) + smoothing)
#     return -unreduced.sum() / loss_mask.sum() if reduction == "mean" else ...
#
# `log_probs` is PORTED and CALLED, and `loss_mask` is NOW PORTED AND CALLED (`mn_mask`,
# W3b CLOSED -- the graph is `3 CONST/0 CONST/0 EXPAND/2`, gated by `w3_mask`). ONLY `y`
# IS STILL A PARAMETER, and it is W3a alone: `_one_hot_along_dim` is `arange`, whose
# shape is still `Nil{}` and whose graph is still three nodes short. `mn_loss` keeps its
# `mask` PARAMETER because the loss USES IT TWICE -- as `smoothing`'s operand at
# op.py:1745 and as the denominator at op.py:1744 -- and `mn_step` is where it is now
# BUILT rather than received.
#
# `label_smoothing` is 0.0 at every call site in this example (op.py:1721's default, and
# examples/beautiful_mnist.py:26 passes nothing), so `(1 - label_smoothing)` is a
# Python `float` 1.0 and `1.0 * Tensor` is a broadcast MUL with a CONST -- which this
# port KEEPS, because dropping it would be a DIFFERENT graph that agrees on values,
# and a gate that cannot see the difference is not a gate.
#
# `.mean(-1)` and `.sum(-1)` are `axis=-1`, and `MO.mo_ax` takes the SIGN as a `Bool`
# because a `match` may not scrutinise a call (rule 1), so `-1` is the U32 pattern
# `4294967295` and `mn_last_axis` is where that spelling lives.
# ===========================================================================

# `loss_mask` -- op.py:1740's `Y.const_like(True, dtypes.bool)`, taken because
# `ignore_index` is `-1` at every call site in this example (op.py:1721's default).
#
# THIS IS THE CLOSED HALF OF W3, AND THE PREVIOUS DRAFT'S REASON FOR MAKING IT A
# PARAMETER IS NOW FALSE. It said: "`const_like` is `expand`, one of the five ops
# `fold.bend` defers, so a port that materialised it would be building a node whose shape
# nothing can check." `fold.bend` still defers EXPAND, but `mixin/movement.bend:876-991`
# ports `mxm_shape` for exactly those six ops and `mxw_dims_of` (movement.bend:1504) is
# the merge point that answers the shape of ANY node. `CR.cr_const_like`
# (creation.bend:332) is `ops.py:603-605`'s `UOp.const(b, dtype)` and its `_mop(EXPAND,
# arg=self._shape)`, and it is GREEN in that file's own gate.
#
# SO `loss_mask` IS A NODE HERE, and `w3_mask` gates its GRAPH against CPython's:
# `Tensor.empty((4,), dtype=dtypes.long).const_like(True, dtypes.bool).toposort()` is
# `3 CONST/0 CONST/0 EXPAND/2` and so is the port, to the node and in the order.
#
# WHAT THE PARAMETER IS NOW: the batch size `N`, and it is a DIFFERENT seam from the one
# it replaced. `mask` was a parameter because no node could be built; `N` is a parameter
# because `examples/beautiful_mnist.py:25` is `Tensor.randint(getenv("BS", 512), high=
# X_train.shape[0])`, which is `mixin/rand.py` and is this file's own recorded `TODO(p3)`.
# One integer cannot be obtained; a graph can now be built, and is.
#
# THE ARENA IS `y`'s, and passing a fresh `O.Arena.empty()` would be the SAME defect
# `mn_lin1`'s comment records for a bias interned before its MUL: `mn_loss` multiplies
# `log_probs` by `mask`, and a node from another arena has an index that means nothing
# here. It is interned in the arena it is about to be consumed in.
def mn_mask(+ar: O.Arena, ds: List<&2, U32>) -> T.Tensor:
  CR.cr_const_like(True{}, ar, O.CBool{True{}}, S.boolean(), ds)

def mn_last_axis(+x: T.Tensor) -> List<&2, U32>: MO.mo_ax(True{}, x, 4294967295)

# THE DENOMINATOR AND THE OUTER SUM BOTH SPELL `[0]` AND NOT `Nil{}`, and that is A BUG
# THIS ROW CAUGHT IN THIS FILE. `reduce.py:15` reduces `axis=None` to `tuple(range(self.
# ndim))`, which for a one-dimensional `loss_mask` is `(0,)`. `Nil{}` is not "all axes" --
# it is NO axes, and `mo_sum(False{}, mask, Nil{})` returns the mask with its CAST and
# nothing else. MEASURED, both spellings, on this mask:
#     mo_sum(False{}, m, Nil{}) -> 4 CONST/0 CONST/0 EXPAND/2 CAST/1                    NO REDUCE
#     mo_sum(False{}, m, [0])   -> 5 CONST/0 CONST/0 EXPAND/2 CAST/1 REDUCE/1           CPython
# and the 2-D mask agrees with CPython on `[0]` too (`7 ... CAST/1 REDUCE/1`). So the loss
# used to divide by a mask rather than by its sum, and NO ROW IN THIS FILE NOTICED for the
# simple reason that NOTHING IN THIS FILE CALLED `mn_loss` -- `mn_step` had no gate row
# until the step rows existed (`train_loss`/`train_w` now). `mn_last_axis` already spells `-1` for the same
# reason at the two reduces that DO have an axis, and `[0]` is the same idea one dim over.
def mn_loss(+logits: T.Tensor, +y: T.Tensor, +mask: T.Tensor) -> T.Tensor:
  +lp = mn_lsm(logits)
  +sm = MO.mo_mul(MO.mo_mean(False{}, lp, mn_last_axis(lp)), mask)
  MO.mo_neg(MO.mo_div(MO.mo_sum(False{}, MO.mo_add(MO.mo_bin_c(MO.mo_sum(False{}, MO.mo_mul(lp, y), mn_last_axis(lp)), O.OpsMUL{}, O.CFloat{1.0}), MO.mo_bin_c(sm, O.OpsMUL{}, O.CFloat{0.0})), [0]), MO.mo_sum(False{}, mask, [0])))

# ===========================================================================
# 5. THE OPTIMIZER. `nn.optim.Adam` (optim.py:139) is `LAMB(params, lr, b1, b2, eps,
#    0.0, adam=True)`, i.e. LAMB's `_step` (optim.py:161-179) with `wd = 0.0`, and
#    `_apply_update` (optim.py:60) subtracts its result from the parameter.
#
# THE PREVIOUS DRAFT CALLED `OP.op_lamb(OP.g_step())` AND NEITHER NAME EVER EXISTED.
# `op_lamb` and `g_step` are FIXTURES inside `gates/optim-gate.bend`, private to that
# gate; `nn/optim.bend` exports the `_step`'s PIECES, one def per line of optim.py. This
# section is their composition -- no line of :167-178 skipped -- and `adam_step` gates
# the resulting graph, so the row that used to print one node now prints a step.
# ===========================================================================

def mn_b1() -> F32: 0.9
def mn_b2() -> F32: 0.999
def mn_eps() -> F32: 1.0e-6
def mn_one() -> F32: 1.0

# `self.b1_t`/`self.b2_t` are TENSORS because optim.py:163 is `self.b1_t *= self.b1`, an
# in-place MUL on one; `self.lr` is a Tensor too (optim.py:132's `Tensor(lr, ...)`) but
# here it is the F32 it is built from, because a CONST minted in the step's own arena is
# the same node a device buffer's value would be and `tensor.bend`'s WALL 2 is the device.
type MnOpt is Data:
  MnOpt{lr: F32, b1_t: T.Tensor, b2_t: T.Tensor}

def MnOpt.lr(o: MnOpt) -> F32:
  match o:
    case MnOpt{lr, b1_t, b2_t}: lr

def MnOpt.b1_t(o: MnOpt) -> T.Tensor:
  match o:
    case MnOpt{lr, b1_t, b2_t}: b1_t

def MnOpt.b2_t(o: MnOpt) -> T.Tensor:
  match o:
    case MnOpt{lr, b1_t, b2_t}: b2_t

# A node index re-wrapped in the CURRENT arena -- the arena rule, at the one place the
# step has to cross it: `p` was interned before the forward and the loss, so its own
# arena is a PREFIX, and interning into a prefix at an index the current arena already
# holds is the defect the header records five times.
def mn_t(+ar: O.Arena, u: U32) -> T.Tensor: T.tn_wrap_uop(ar, u)

# `LAMB._step`'s arithmetic for ONE parameter, optim.py:167-178, plus the subtraction
# `_apply_update` does at :60. `r` is `1.0`: `trust_ratio` is `1.0` when `tcoef == 0.0`
# (optim.py:139 passes it with `adam=True`), and `shard_like` at :171 is the multi-device
# no-op for one device.
def mn_adam.step(+ar: O.Arena, +p: T.Tensor, +g: U32, +m: T.Tensor, +v: T.Tensor, +o: MnOpt) -> T.Tensor:
  +m1 = OP.op_mstep(ar, T.Tensor.u(m), g, mn_b1())
  +v1 = OP.op_vstep(OP.op_ar(m1), T.Tensor.u(v), g, mn_b2())
  +mh = OP.op_mhat(OP.op_ar(v1), T.Tensor.u(m1), T.Tensor.u(MnOpt.b1_t(o)))
  +vh = OP.op_vhat(OP.op_ar(mh), T.Tensor.u(v1), T.Tensor.u(MnOpt.b2_t(o)))
  +den = OP.op_add(OP.op_sqrt(vh), OP.op_f32(OP.op_ar(vh), mn_eps()))
  +up0 = OP.op_div_t(mh, den)
  +up1 = OP.op_add(up0, OP.op_mulf(OP.op_ar(up0), 0.0,
    OP.op_detach(OP.op_ar(up0), T.Tensor.u(p))))
  +r = OP.op_f32(OP.op_ar(up1), mn_one())
  +lr = OP.op_f32(OP.op_ar(up1), MnOpt.lr(o))
  +u = OP.op_lamb_up(up1, r, lr)
  OP.op_apply(mn_t(OP.op_ar(u), T.Tensor.u(p)), T.Tensor.u(u))

# `zip(`tensors_need_grad`, ...)`'s update half: one step per parameter, and the ZERO
# SUBSTITUTE `x.const_like(0)` (mixin/op.py:471) arrives as index 0 -- the reserve
# `tensor.bend`'s `tn_bwd_slot` documents -- so a parameter whose gradient the walk could
# not reach is RETURNED UNCHANGED rather than stepped with a node that does not exist.
def mn_upd.step(empty: Bool, +ar: O.Arena, +p: T.Tensor, +g: U32, +m: T.Tensor, +v: T.Tensor, +o: MnOpt) -> T.Tensor:
  match empty:
    case True{}: p
    case _: mn_adam.step(ar, p, g, m, v, o)

def mn_upd.go(+ps: List<&2, T.Tensor>, +ms: List<&2, T.Tensor>, vs: List<&2, T.Tensor>, +o: MnOpt,
    +ar: O.Arena, gs: List<&2, U32>, acc: List<&2, T.Tensor>) -> List<&2, T.Tensor>:
  match ps ms vs gs:
    case Nil{} _ _ _                    : List.reverse(&2, T.Tensor, acc)
    case _ Nil{} _ _                    : List.reverse(&2, T.Tensor, acc)
    case _ _ Nil{} _                    : List.reverse(&2, T.Tensor, acc)
    case _ _ _ Nil{}                    : List.reverse(&2, T.Tensor, acc)
    case p <> pt, m <> mt, v <> vt, +g <> gt:
      +u = mn_upd.step(U32.is_zero(g), ar, p, g, m, v, o)
      mn_upd.go(pt, mt, vt, o, T.Tensor.ar(u), gt, u <> acc)

def mn_upd(+ps: List<&2, T.Tensor>, +ms: List<&2, T.Tensor>, +vs: List<&2, T.Tensor>, +o: MnOpt,
    +ar: O.Arena, gs: List<&2, U32>) -> List<&2, T.Tensor>:
  mn_upd.go(ps, ms, vs, o, ar, gs, Nil{})

# ===========================================================================
# 6. THE CORE FUNCTION SURFACE. THIS IS THE DEF THE `langs/` EXPORT AGENTS PORT, and
# it is the point of the file.
#
#     mn_step(logits, y, bs, w, o) -> MnStep
#
# It is `train_step` (examples/beautiful_mnist.py:23-27) with its three foreign seams
# taken as parameters, and it is TOTAL over the substrate's capabilities: every hop that
# builds is built and every hop that does not is named at its Python line rather than
# stubbed into a plausible-looking graph.
#
# The brief's phrasing is "one training step from (images, labels, weights) ->
# (loss, new_weights)", and the mapping onto this signature is exact and worth
# stating, because the export agents need it and because three of the four arguments
# exist for a NAMED reason rather than by accident:
#
#   images  -> logits.  `self(X_train[samples])` (:26) is W1+W2 (conv2d,
#              max_pool2d), so the step takes the FORWARD'S OUTPUT. W1 and W2 are
#              named at their Python lines above.
#   labels  -> y.       `Y_train[samples]` (:26) fed to `sparse_categorical_crossentropy`,
#              whose ONE-HOT is W3a and is the LAST of the loss's inputs to stay outside.
#              The mask that used to be the FOURTH parameter is built below.
#   weights -> w.       `nn.state.get_parameters(model)` (:36), three parallel lists
#              here -- the parameters and Adam's two moments -- because a list of
#              twenty Tensors is a list and Python's `state.py` is a different unit.
# (new)   -> bs.       `Tensor.randint(getenv("BS", 512), ...)` -- examples/
#              beautiful_mnist.py:25 -- which is `mixin/rand.py` and is this file's own
#              `TODO(p3)`. ONE INTEGER cannot be obtained; the mask GRAPH it sizes is
#              built inside the step and gated by `w3_mask` and `w3_mask2d`.
# (new)   -> o.        `LR = Tensor(getenv("LR", ...))` and `b1_t`/`b2_t`, which
#              `LAMB.__init__` (optim.py:132-137) makes TENSORS.
#
# `new_weights` is `MnStep.w` and it is NOT the same `w`: `tn_backward` seeds a 1.0 CONST,
# walks the loss, and `mn_upd` applies `mn_adam.step` to every `(p, m, v)` triple with the
# grad slot the walk filled -- zero slots leave the parameter unchanged, which is
# `x.const_like(0)` (mixin/op.py:471). `MnStep.grads` is the list of those slots, so
# `train_ngrad` can print their count rather than assert it.
#
# AND THE GRAPH, NOT A DEVICE. `Tensor.backward`'s `realize` is `tensor.bend`'s WALL 4 and
# `Tensor.item` is WALL 2, so this step is BUILT and its edges are COUNTED -- which is
# what this gate's lanes compare -- and no kernel is launched.
#
# `MnStep` is a `Data` because a pair is a `Type` in Bend -- `gradient.bend`'s rule 15
# records that `Data` cannot hold a `Maybe`, which is why `op.bend`'s `Br` and
# `weak.bend`'s `ODt` are records for the same reason.
# ===========================================================================

type MnWeights is Data:
  MnWeights{t: List<&2, T.Tensor>, m: List<&2, T.Tensor>, v: List<&2, T.Tensor>}

def MnWeights.t(w: MnWeights) -> List<&2, T.Tensor>:
  match w:
    case MnWeights{t, m, v}: t

def MnWeights.m(w: MnWeights) -> List<&2, T.Tensor>:
  match w:
    case MnWeights{t, m, v}: m

def MnWeights.v(w: MnWeights) -> List<&2, T.Tensor>:
  match w:
    case MnWeights{t, m, v}: v

type MnStep is Data:
  MnStep{loss: T.Tensor, w: MnWeights, grads: List<&2, U32>}

def MnStep.loss(s: MnStep) -> T.Tensor:
  match s:
    case MnStep{loss, w, grads}: loss

def MnStep.w(s: MnStep) -> MnWeights:
  match s:
    case MnStep{loss, w, grads}: w

def MnStep.grads(s: MnStep) -> List<&2, U32>:
  match s:
    case MnStep{loss, w, grads}: grads

# `Tensor.backward`'s seed: `gradient=None` is `self.const_like(1.0)` (mixin/op.py:468),
# and `tensor.bend`'s `tn_backward` takes it as a PARAMETER because that file will not
# mint a float literal. Here it IS minted, in the loss's own arena.
def mn_seed(+ar: O.Arena) -> U32: T.Tensor.u(T.tn_const(ar, O.CFloat{1.0}))

# `self(X)` for the layers whose mixin method the substrate can build: `linear` (the 1-D
# weight arm, `mn_lin1`), then `relu`, then `log_softmax`. W1/W2 (conv2d, max_pool2d) are
# still NODE-UNBUILT -- their SHAPES are gated by `mdl_walk` -- so the forward's INPUT is
# already flattened, which is the same seam the header records.
def mn_fwd(+x: T.Tensor, +w: T.Tensor) -> T.Tensor: mn_lsm(mn_relu(MO.mo_mul(x, w)))

def mn_targets.go(+ts: List<&2, T.Tensor>, acc: List<&2, U32>) -> List<&2, U32>:
  match ts:
    case Nil{}: acc
    case t <> tl: mn_targets.go(tl, List.append(&2, U32, [T.Tensor.u(t)], acc))

def mn_targets(+ts: List<&2, T.Tensor>) -> T.Tensors:
  T.Tensors{List.reverse(&2, U32, mn_targets.go(ts, Nil{}))}

# `Bwd` has no readers of its own in `tensor.bend` (it is the pair the ROW prints there),
# so the two fields the step needs are read here.
def mn_bwd_ar(x: T.Bwd) -> O.Arena:
  match x:
    case T.Bwd{ar, gs, ts}: ar

def mn_bwd_gs(x: T.Bwd) -> List<&2, U32>:
  match x:
    case T.Bwd{ar, gs, ts}: gs

# `train_step` (examples/beautiful_mnist.py:23-27) from `logits` on, with the backward and
# the optimizer step it says. `zero_grad` (:24) is `tensor.py:447`'s `grad_set(t, 0)` and
# is not needed here because `tn_backward` starts from an EMPTY grads table, which is the
# same `grad is None` Python's `zero_grad` is undoing; the fused `schedule_step` (:41) is
# `optim.bend`'s `op_sched` and has nothing to schedule without a device.
def mn_step(+logits: T.Tensor, +y: T.Tensor, bs: U32, +w: MnWeights, +o: MnOpt) -> MnStep:
  +loss = mn_loss(logits, y, mn_mask(T.Tensor.ar(y), [bs]))
  +b = T.tn_backward(T.Tensor.ar(loss), T.Tensor.u(loss), mn_targets(MnWeights.t(w)), mn_seed(T.Tensor.ar(loss)))
  MnStep{loss, MnWeights{mn_upd(MnWeights.t(w), MnWeights.m(w), MnWeights.v(w), o,
    mn_bwd_ar(b), mn_bwd_gs(b)), MnWeights.m(w), MnWeights.v(w)}, mn_bwd_gs(b)}

# ===========================================================================
# 7. THE PRETTY OUTPUT. `t.set_description(f"loss: {loss.item():6.2f} test_accuracy:
# {test_acc:5.2f}%")` -- examples/beautiful_mnist.py:43. A STRING, and the only part of
# this example that needs no fold, no device and no graph.
#
# `loss.item()` is `tinygrad/mixin/op.py:22`, a DEVICE READ and therefore
# `tensor.bend`'s WALL 2, so `loss` and `test_acc` come in as `F32` -- the one
# representation that survives the seam, since an f32 buffer's value IS an f32. That is
# the whole reason the port has a printer at all.
#
# `f"{x:6.2f}"` is `H.pad_left(H.f32_fixed(x, 2n), 6)`: `f32_fixed` is `helpers.bend`'s
# `printf("%.2f")` (helpers.bend:991) and `pad_left` is `rjust` (helpers.bend:1044). Both
# are CALLS into a file this unit does not own.
#
# `f32_fixed` ROUNDS, and this paragraph used to say the opposite. It walked the decimal
# digits and never looked at the one after the last, so `f32_fixed(2.3456, 2n)` printed
# `"2.34"` where CPython's `f"{2.3456:.2f}"` is `"2.35"` -- wrong for roughly half of all
# inputs, and a real MNIST loss sits there. The rule is now `printf`'s (nearest, ties to
# even) read off the same walk, so `row_round_1`/`row_round_2` print True and are compared
# against CPython instead of declared BEND-ONLY. `out_*`'s fixtures are kept because they
# are the interesting ones (a tie-free value, zero, nan, inf) and not because they dodge
# the bug any more.
#
# `test_acc` is `float('nan')` until `i % 10 == 9` (examples/beautiful_mnist.py:38,
# :42), and `f"{float('nan'):5.2f}"` is `"  nan"`, so the nan row is a row about the
# INITIAL value of the loop, which is the first thing a reader of the output sees.
# ===========================================================================

def mn_row_out(+loss: F32, +acc: F32) -> String:
  mn_cat(["loss: ", H.pad_left(H.f32_fixed(loss, 2n), 6), " test_accuracy: ",
    H.pad_left(H.f32_fixed(acc, 2n), 5), "%"])

def mn_nan() -> F32: F32.div(F32.mul(0.0, 0.0), F32.mul(0.0, 0.0))

def mn_inf() -> F32: F32.div(F32.mul(1.0, 1.0), F32.mul(0.0, 0.0))

# ===========================================================================
# THE GATE ROWS, in Python's order: the model def, then the forward shape walk, then
# the parameter shapes, then the forward graph, then the output, then the training rows.
# ===========================================================================

def t_mdl() -> IO(Unit):
  do IO<Unit>:
    IO.print(mn_cat(["mdl_table=", mn_table()]))
    IO.print(mn_cat(["mdl_count=", U32.show(mn_len())]))
    IO.print(mn_cat(["mdl_pad5=", mn_pad_str(5)]))
    IO.print(mn_cat(["mdl_pad3=", mn_pad_str(3)]))

def t_shapes() -> IO(Unit):
  do IO<Unit>:
    IO.print(mn_cat(["mdl_in=", mn_shape_str(mn_in())]))
    IO.print(mn_cat(["mdl_pool_k5=", mn_pool_show(mn_pool_full(mn_in(), [5, 5], [1, 1]))]))
    IO.print(mn_cat(["mdl_pool_k2s2=", mn_pool_show(mn_pool_full(mn_pool_in(), [2, 2], [2, 2]))]))
    IO.print(mn_cat(["mdl_pool_ns=", mn_shape_str(mn_conv_out(mn_ns(), 32, 5))]))
    IO.print(mn_cat(["mdl_walk=", mn_walk_row()]))
    IO.print(mn_cat(["mdl_out=", mn_shape_str(mn_out())]))
    IO.print(mn_cat(["mdl_lin_in=", mn_shape_str(mn_lin_in())]))

def t_scales() -> IO(Unit):
  do IO<Unit>:
    IO.print(mn_cat(["mdl_scale=", mn_scale_col(MnConv{1, 32, 5})]))
    IO.print(mn_cat(["mdl_scale=", mn_scale_col(MnConv{32, 32, 5})]))
    IO.print(mn_cat(["mdl_scale=", mn_scale_col(MnConv{32, 64, 3})]))
    IO.print(mn_cat(["mdl_scale=", mn_scale_col(MnConv{64, 64, 3})]))
    IO.print(mn_cat(["mdl_bound=", mn_scale_col(MnLin{576, 10})]))

def t_params() -> IO(Unit):
  do IO<Unit>:
    IO.print(mn_cat(["mdl_conv0_w=", mn_conv_w(MnConv{1, 32, 5})]))
    IO.print(mn_cat(["mdl_conv0_b=", mn_conv_b(MnConv{1, 32, 5})]))
    IO.print(mn_cat(["mdl_lin_w=", mn_lin_w(MnLin{576, 10})]))
    IO.print(mn_cat(["mdl_bn=", mn_bn(MnBn{32})]))
    IO.print(mn_cat(["mdl_bn=", mn_bn(MnBn{64})]))

# THE FORWARD GRAPH ROWS. `relu1` is a 1-D BUFFER fixture and `relu2` is the same
# buffer RESHAPED to 2-D -- `mixin/op.bend`'s `mo_fx1d`/`mo_fx2d`, the same two
# fixtures its own rows use -- so CPython's fixtures must be `Tensor([1.,2.,3.,4.])`
# and `Tensor([[1.,2.],[3.,4.]])` and nothing else. `lin1` is
# `Tensor([1.,2.,3.,4.]).linear(Tensor([1.,2.,3.,4.]), Tensor([1.,2.]))`, and its two
# operands must be THREE SEPARATE BUFFERS -- two inputs and the bias -- which is why
# `mn_buf1` is spelled here and not taken from op.bend's fixed-size-4 fixture.
def t_fwd() -> IO(Unit):
  do IO<Unit>:
    MO.mo_sig_t("relu1", mn_relu(MO.mo_fx1d()))
    MO.mo_sig_t("relu2", mn_relu(MO.mo_fx2d()))
    MO.mo_sig_t("lin1", mn_lin1_fx())

# THE OUTPUT ROWS. Four fixtures: a value with no tie, zero, nan and inf. They were CHOSEN
# to dodge `f32_fixed`'s truncation; now they are chosen because `%.2f` of a nan and of an
# inf are the two things a rounding rule cannot check, and `nan` is the loop's initial
# `test_acc`.
def t_out() -> IO(Unit):
  do IO<Unit>:
    IO.print(mn_cat(["out_a=", mn_row_out(2.25, 97.5)]))
    IO.print(mn_cat(["out_b=", mn_row_out(0.0, 10.0)]))
    IO.print(mn_cat(["out_c=", mn_row_out(mn_nan(), mn_nan())]))
    IO.print(mn_cat(["out_d=", mn_row_out(mn_inf(), mn_inf())]))

# `row_round_*` -- THE ROUNDING MEASUREMENT, and it is SHARED now. Both rows printed False
# before `helpers.bend`'s `f32_fixed` rounded: `f32_fixed(2.3456, 2n)` was `"2.34"` and
# `f32_fixed(2.3, 2n)` was `"2.29"`, because the old walk never looked at the digit after
# the last. MEASURED against CPython over 16 values (`.agents/slop/f32probe`): 4 disagreed
# before (2.3456, 2.3, -2.3456, 1234.5678) and 16/16 agree after, ties included. The
# oracle answers the same question -- `f"{f32(x):.2f}"` -- so these are COMPARED rows.
def row_round_1() -> IO(Unit): MO.mo_row("row_round_2.3456", String.eq(H.f32_fixed(2.3456, 2n), "2.35"))

def row_round_2() -> IO(Unit): MO.mo_row("row_round_2.30", String.eq(H.f32_fixed(2.3, 2n), "2.30"))

# ===========================================================================
# THE TRAINING ROWS. `lin2` used to be `unverified_lin2` and printed a CAST-ridden graph;
# it is a COMPARED row now. `adam_step` and the three `train_*` rows are BEND-ONLY and the
# gate names the reason for each.
# ===========================================================================

def t_lin2() -> IO(Unit):
  do IO<Unit>:
    MO.mo_sig_t("lin2", mn_dot2())

# `adam_step` -- `nn.optim.Adam`'s `_step` (optim.py:161-179) for ONE parameter, which is
# `mn_adam.step`'s composition. CPython CAN answer it: the oracle builds the same eight
# lines over `Tensor` fixtures, so the row is compared node for node.
def t_opt() -> IO(Unit):
  +ar = O.Arena.empty()
  +w = mn_buf1(ar, 0, 4)
  +m = mn_buf1(T.Tensor.ar(w), 1, 4)
  +v = mn_buf1(T.Tensor.ar(m), 2, 4)
  +b1 = mn_buf1(T.Tensor.ar(v), 3, 4)
  +b2 = mn_buf1(T.Tensor.ar(b1), 4, 4)
  +g = mn_buf1(T.Tensor.ar(b2), 5, 4)
  MO.mo_sig_t("adam_step", mn_adam.step(T.Tensor.ar(g), w, T.Tensor.u(g), m, v, MnOpt{0.001, b1, b2}))

# `w3_mask` -- THE CLOSED HALF OF W3, as a GRAPH. `loss_mask` is op.py:1740's
# `Y.const_like(True, dtypes.bool)` and CPython answers it with a real `Tensor.empty((4,),
# dtype=dtypes.long)`, so the row is a signature and not a shape: see `mn_mask`'s comment
# for why the shape of a ONE-DIM mask is not readable on this substrate.
def t_w3() -> IO(Unit): MO.mo_sig_t("w3_mask", mn_mask(O.Arena.empty(), [4]))

# `w3_mask2d` -- THE SHAPE HALF OF W3b, AND THE ROW THAT FIXES A MEASURED BLIND SPOT.
# `w3_mask` alone is a WEAK row and the mutation table says so: `mn_mask`'s dims went
# from `[4]` to `[5]` and NOTHING moved, because a one-element shape arg is a BARE CONST
# and `mo_sig_t` prints the node count, the root op, `nsrc` and the SRC OP SEQUENCE -- and
# all four are `3 CONST/0 CONST/0 EXPAND/2` for every dim. So the row that can see the
# dim has to be a shape row, and a shape row needs a shape arg of length != 1, because
# THAT is the only case `mxm_as_shape` can read (see `mn_mask`). CPython: `Tensor.empty(
# (4,10), dtype=dtypes.long).const_like(True, dtypes.bool).shape` is `(4, 10)`.
def t_w3b() -> IO(Unit):
  +m = mn_mask(O.Arena.empty(), [4, 10])
  IO.print(mn_cat(["w3_mask2d=", mn_pool_show(MX.mxw_dims_of(T.Tensor.ar(m), T.Tensor.u(m)))]))

# `train_step` -- FORWARD, LOSS, BACKWARD AND AN OPTIMIZER STEP ON ONE REAL PARAMETER.
# This is `examples/beautiful_mnist.py:23-27` end to end, with its three foreign seams as
# parameters: the batch is a buffer (rand is not ported), `y` is a buffer (W3a's one-hot is
# unwritten), and the forward is the linear/relu/log_softmax path W1/W2 leaves standing.
# `train_ngrad` is the number of targets the backward reached -- 1 is the claim, and 0 is
# the honest report that the walk skipped the weight.
def mn_train_fixture() -> MnStep:
  +ar = O.Arena.empty()
  +x = mn_buf1(ar, 0, 4)
  +wt = mn_buf1(T.Tensor.ar(x), 1, 4)
  +mt = mn_buf1(T.Tensor.ar(wt), 2, 4)
  +vt = mn_buf1(T.Tensor.ar(mt), 3, 4)
  +b1 = mn_buf1(T.Tensor.ar(vt), 4, 4)
  +b2 = mn_buf1(T.Tensor.ar(b1), 5, 4)
  +yt = mn_buf1(T.Tensor.ar(b2), 6, 4)
  mn_step(mn_fwd(x, wt), yt, 4, MnWeights{[wt], [mt], [vt]}, MnOpt{0.001, b1, b2})

def mn_w0(+s: MnStep) -> T.Tensor:
  Maybe.default(&2, T.Tensor, List.get(&2, T.Tensor, MnWeights.t(MnStep.w(s)), 0n), MnStep.loss(s))

def train_row() -> IO(Unit):
  +s = mn_train_fixture()
  do IO<Unit>:
    MO.mo_sig_t("train_loss", MnStep.loss(s))
    IO.print(mn_cat(["train_ngrad=", U32.show(U32.from_nat(List.length(&2, U32, MnStep.grads(s))))]))
    MO.mo_sig_t("train_w", mn_w0(s))

# `arange_dims` -- `mxw_dims_of` ON AN `arange`-ROOTED NODE, which prints `(10)` and used
# to print the EMPTY LIST. `op_arange` handed `_cumalu` the pair `(n, n)` where `_pool`'s
# `i` is the PADDED length `2n-1`, so `o_` was 1, `arange(10)`'s shape was `(1,)` and every
# node above it was sized off a `(n, 1)` pool. `op_arange.pk` is the fix and the graph is
# CPython's to the node (`32 ADD nsrc=2 REDUCE|CONST`). COMPARED against CPython's
# `Tensor.arange(10, dtype=dtypes.uint32).shape`, because the port's reader answers a shape
# and CPython's reader answers the same shape.
def arange_row() -> IO(Unit):
  +a: T.Tensor = RD.op_arange(O.Arena.empty(), 10, S.D1{0})
  IO.print(mn_cat(["arange_dims=", mn_pool_show(MX.mxw_dims_of(T.Tensor.ar(a), T.Tensor.u(a)))]))

def main() -> IO(Unit):
  do IO<Unit>:
    t_mdl()
    t_shapes()
    t_scales()
    t_params()
    t_fwd()
    t_out()
    t_w3()
    t_w3b()
    row_round_1()
    row_round_2()
    t_lin2()
    t_opt()
    train_row()
    arange_row()

# ===========================================================================
# THE MUTATION TABLE -- MEASURED, ON THE GATE AS IT NOW STANDS (30 shared rows, six
# bend-only). Each edit is applied with a driver that REFUSES an ambiguous site (an
# edit that matches zero or more than one place aborts rather than guessing), the
# interpreted lane is re-run and diffed against the unmutated output, and the file is
# reverted from a byte snapshot:
#
#     cp examples/beautiful_mnist.bend $T/bmn.bak
#     <edit one token>                                   # as named below
#     ./bin/bend examples/beautiful_mnist.bend > $T/mut.txt
#     diff $T/bd.txt $T/mut.txt
#     cp $T/bmn.bak examples/beautiful_mnist.bend
#
# FIVE OF THESE ENTRIES ARE THE POINT OF THE WHOLE PASS, and FOUR OF THEM MOVED NOTHING
# when they were first run. Each is written up where it is used -- `mn_pool_ns` beside the
# non-square control, `w3_mask2d` beside the mask, `train_loss`/`train_w` beside `mn_step` --
# and together they are the reason a mutation table is MEASURED rather than reasoned about:
# the square model hid a wrong index read, a signature cannot see a shape arg's value,
# an uncalled def hides everything, and the denominator's reduce was silently absent.
#
# | # | the edit | rows that MOVED | what it was testing |
# | --- | --- | --- | --- |
# | M1 | `mn_conv_out`: the conv's stride `[1, 1]` -> `[2, 2]` | `mdl_walk` `mdl_lin_in` `mdl_pool_k2s2` `mdl_pool_ns` | `_pool`'s `o_` for a conv at stride != 1 (movement.py:604). A port that reduced `_pool` to `i - k + 1` could not express this at all, which is why the walk now CALLS `mx_pool_shape`. |
# | M2 | `mn_layers`: `MnConv{32, 32, 5}` -> `MnConv{32, 32, 3}` | `mdl_table` `mdl_walk` `mdl_pool_k2s2` | A transposed layer. `mdl_table` moves because the ARGUMENT column moves, `mdl_walk` because the second conv's output moves, and `mdl_pool_k2s2` because the pool's INPUT is walked rather than spelled. The NAME column does not move, and that is the measurement that says the argument column is not redundant. |
# | M3 | `mdl_pool_k2s2`'s own call: the stride `[2, 2]` -> `[1, 1]` | `mdl_pool_k2s2` | `max_pool2d`'s `s_ = stride if stride is not None else k_` (op.py:1367). A LOCALISED row: it moves itself and nothing else, because the WALK has its own `[2, 2]` in `mn_pool_out`. Two rows that ought to agree and do not is a hole, and this is why the row's fixture is written out in full rather than shared. |
# | M4 | `mdl_pool_k5`'s own call: the kernel `[5, 5]` -> `[3, 3]` | `mdl_pool_k5` | The kernel half of `_pool`'s `k_`, which is the half the conv's reduce at op.py:1553 eats. LOCALISED, same reason as M3. |
# | M5 | `mn_conv_out`: the STRIDE and the DILATION swapped -- `[k, k], [1, 1]` -> `[1, 1], [k, k]` | `mdl_walk` `mdl_lin_in` `mdl_pool_k2s2` `mdl_pool_ns` | THE BLIND-SPOT CLASS `mixin/movement.bend` NAMES. Both lists are `List<&2, U32>` of length 2, so the swap typechecks; the root op, the nsrc and the SRC OP SEQUENCE are all unchanged, and only a row whose VALUE differs between stride-1 and dilation-2 can see it. Four rows can, and the two that would be most at risk from it (`mdl_pool_k2s2`, `mdl_pool_ns`) both do. CAUGHT. |
# | M6 | `mdl_pool_k5`: the STRIDE and the DILATION swapped | `mdl_pool_k5` | The same class on the second (kernel, stride) fixture. LOCALISED -- one row moves it -- and it is reported as such rather than as a pass, because a one-row mutation is a one-row row. |
# | M7 | `mn_conv_out`: the WIDTH read from index `2` instead of `3` | `mdl_pool_ns` | MOVED NOTHING BEFORE `mdl_pool_ns` EXISTED. Every shape in this model is square, so `o_h == o_w` at every one of the fourteen steps and all four walk rows agreed either way. The non-square control `(1,1,28,30)` is the only thing in the file that can see it, and it does. This is the row that proves the model cannot be its own control. |
# | M8 | `mn_pool_in.go`: the stop `case MnPool{} <> +t` -> `case MnRelu{} <> +t` | `mdl_pool_k2s2` | `mn_pool_in`'s stop condition. Without it the row would pool a LATER shape and agree with nothing; the row existing at all depends on the walk finding the SIXTH layer and not another. |
# | M9 | `mn_step_shape.of`: `case MnRelu{}: s` -> `MnShape{1, 1, 1, 1}` | `mdl_walk` `mdl_lin_in` `mdl_pool_k2s2` | relu is SHAPE-IDENTITY and the mutation is not, so the walk moves even though both print one name in the name column. |
# | M10 | `mn_flat_out`: `U32.mul(U32.mul(c, h), w)` -> `U32.mul(c, h)` | `mdl_walk` `mdl_lin_in` | `flatten(1)`'s product over ALL trailing dims (movement.py:345). Reads `(1, 192)` instead of `(1, 576)`. |
# | M11 | `mn_at`: `Maybe.default(..., 0)` -> `..., 1)` | NOTHING | THE ONE ROW THAT STILL MOVES NOTHING, and it is CORRECT: the default is unreachable, because `mx_pool_shape` always answers at least `nd + ni >= 4` dims and the four reads are 0..3. An unreachable fallback cannot move a row and is not supposed to. It is listed because a table with no such entry is a table of coincidences -- and because the RISK it seemed to carry (reading the wrong index) is carried instead by M7, which does move. |
# | M12 | `mn_mask`'s shape arg `ds` -> `List.append(ds, [1])` | `train_loss` `train_w` `w3_mask` `w3_mask2d` | THE MASK'S SIZE. It moved NOTHING while `w3_mask` was the only mask row, because `mo_sig_t` prints the node count, the root op, `nsrc` and the src op SEQUENCE -- and `3 CONST/0 CONST/0 EXPAND/2` is the answer for EVERY dim. `w3_mask2d` is the row that fixed it, and it was added because of this mutation, not before it. |
# | M13 | `mn_step`: the mask interned in `O.Arena.empty()` instead of `y`'s arena | `train_loss` `train_w` | THE W3b ARENA BUG, AND IT MOVED NOTHING BEFORE THE STEP ROW EXISTED. Nothing in the gate called `mn_step`, so the whole of the closure -- a mask built in the wrong arena, multiplied by a `log_probs` from another one -- was invisible. This is the mutation that says the closure had to come with a row. |
# | M14 | `mn_loss`: the denominator's `[0]` -> `Nil{}` | `train_loss` `train_w` | A LIVE BUG IN THIS FILE, NOW FIXED. `reduce.py:15` reduces `axis=None` to `range(ndim)`, which for a one-dim `loss_mask` is `(0,)`; `Nil{}` is NO axes, and `mo_sum` then returns the mask with its CAST and no REDUCE. It sat in `mn_loss` undetected because `mn_loss` had no row either. |
# | M15 | `mn_mask`: the const `O.CBool{True{}}` -> `O.CFloat{1.0}` | `train_loss` `w3_mask` | `const_like`'s `UOp.const(b, dtype)` plus its `dtype` cast (ops.py:635). A `CBool` into `S.boolean()` needs no cast and a `CFloat` needs one, so the node count moves -- which is the only reason `w3_mask` is a graph row at all. |
# | M16 | `mn_row_out`: `H.pad_left(..., 5)` -> `H.pad_left(..., 6)` | `out_a` `out_b` `out_c` `out_d` | The `:5.2f` width on `test_acc` (examples/beautiful_mnist.py:43). The WIDTH is invisible to the number and to the `%`, so only the printed row sees it. |
# | M17 | `mn_row_out`: the `"loss: "` literal -> `"loss="` | `out_a` `out_b` `out_c` `out_d` | The f-string's LITERAL half, which is the half a `%.2f` printer cannot check. |
# | M18 | `mn_nan`: the `0.0 * 0.0` NUMERATOR -> `1.0 * 1.0` | `out_c` | `test_acc = float('nan')` before `i % 10 == 9` (examples/beautiful_mnist.py:38). `out_d` does NOT move, because it uses `mn_inf` and not `mn_nan` -- which is the measurement that says the two specials are separate rows. |
# | M19 | `mn_bn`'s `nbt=(1,)` -> `nbt=(0,)` | `mdl_bn` | `nn/__init__.py:39`'s `num_batches_tracked = Tensor.zeros(dtype='long')`. STILL A WEAK ROW and the weakness is unchanged: it prints a LITERAL and not a folded shape, so it moves for the wrong reason. The no-argument arm of `Tensor.zeros` (creation.py:108) is `tensor.bend`'s WALL 2. |
# | M20 | `mn_relu`: `E.ew_where(E.ew_gt(...))` -> `MO.mo_maxc(x, 0.0)` | `relu1` `relu2` | elementwise.py:674's NOTE ("if you write this as self.maximum(0) the gradient is wrong"). `maximum` is a MAX and the port is a CMPLT and a WHERE, so both the op names and the count move. |
# | M21 | the `w3_mask` row's fixture `[4]` -> `[4, 10]` | `w3_mask` | A one-dim shape arg is a BARE CONST (`tensor.bend:587`, CPython's ops.py:110) and a two-dim one is a STACK, so the same def answers two different graphs. `w3_mask2d` covers the STACK spelling and this says the BARE-CONST spelling is the one `mn_step` uses. |
# | M22 | a whitespace-only edit on this table's own header | NOTHING | a control. A table with no row that CANNOT move is a table of coincidences. |
#
# THE FOUR FACTS PLUS THE SRC OP SEQUENCE, NEVER A COUNT. `mo_sig_t` prints
# `n=<count> op=<root> nsrc=<n> srcops=<seq>` (`mixin/movement.bend`'s `mxw_sig`, at
# 1549-1553) precisely because four separate rows let a fixture drop one of them: a PAD
# built with ONE STACK instead of two has the right root op and the right node count, so
# a gate carrying only those two is green on a wrong graph. M15 is the row that shows the
# difference in practice -- a graph can have the same op SEQUENCE and a different count,
# and only the count separates them.
#
# M12-M15's row names are the CURRENT ones: the `unverified_step` row they were measured
# on is now TWO rows, `train_loss` and `train_w`, and both read the same step graph, so a
# mutation of the step moves both. A mutation table whose row names are stale is a table
# of a graph that no longer exists.
#
# `lin2` AND `adam_step` WERE NOT MUTATED, for the reason `nn/optim.bend` gives for its
# seven: a mutation's only meaning is the set of rows it moves, and a row that was
# ALREADY wrong measured nothing when the table was taken. `lin2` is compared now, and
# `adam_step` is the port-only row the gate names -- it moved 6 nodes to 42 when
# `op_mstep`/`op_vstep` were fixed, which is a bigger move than any mutation on this
# page.
# ===========================================================================
