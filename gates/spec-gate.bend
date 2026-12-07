# gates/spec-gate.bend -- the gate driver for `tinybendygrad/uop/spec.bend`.
#
# The rows moved here from the port file, which keeps the port and loses the
# instrument: `gates/README.md:173` -- "a gate's `.bend` driver and its CPython
# oracle sit in `gates/`, named by the gate that needs them."
#
# Every row calls a port def through `P.` and defines nothing the port needs.

import Base
import ./../tinybendygrad/uop/spec.bend as P
import ./fixtures/spec.bend as T

import ./../tinybendygrad/helpers.bend as H
import ./../tinybendygrad/LAWS/spec.bend as S
import ./../tinybendygrad/uop/ops.bend as O
import ./../tinybendygrad/uop/fold.bend as F
def row(nm: String, v: U32) -> IO(Unit):
  IO.print(String.concat([nm, "=", U32.show(v)]))

def main() -> IO(Unit):
  do IO<Unit>:
    a : Unit <- row("sh_len", T.t_sh_len())
    b : Unit <- row("te_len", T.t_te_len())
    c : Unit <- row("pr_len", T.t_pr_len())
    d : Unit <- row("hq_len", T.t_hq_len())
    e : Unit <- row("fu_len", T.t_fu_len())
    f : Unit <- row("kg_len", T.t_kg_len())
    g : Unit <- row("tag_const", T.t_tag_const())
    h : Unit <- row("tag_rej", T.t_tag_rej())
    i : Unit <- row("sink_ok", T.t_sink_ok())
    j : Unit <- row("noop_ok", T.t_noop_ok())
    k : Unit <- row("noop_kg", T.t_noop_kg())
    l : Unit <- row("const_ok", T.t_const_ok())
    m : Unit <- row("stack_dt", T.t_stack_dt())
    n : Unit <- row("shl_wins", T.t_shl_wins())
    o : Unit <- row("shl_ok", T.t_shl_ok())
    p : Unit <- row("cf_arg_ok", T.t_cf_arg_ok())
    q : Unit <- row("cf_arg_str", T.t_cf_arg_str())
    r : Unit <- row("cf_arg_after", T.t_cf_arg_after())
    r2 : Unit <- row("cf_arg_noop", T.t_cf_arg_noop())
    r3 : Unit <- row("backedge_ok", T.t_backedge_ok())
    s : Unit <- row("prog4_ok", T.t_prog4_ok())
    t : Unit <- row("hcq_plain", T.t_hcq_plain())
    u : Unit <- row("hcq_after", T.t_hcq_after())
    row("multidev_ok", T.t_multidev_ok())
    row("multidev_bad", T.t_multidev_bad())
