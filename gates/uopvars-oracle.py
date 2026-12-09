#!/usr/bin/env python3
"""uopvars-oracle.py -- the CPYTHON lane of the `is_variable` / `unbound` /
`variables` parity gate. tinygrad/uop/ops.py:1009, :1027 and :1037.

    .venv/bin/python gates/uopvars-oracle.py

THE FIXTURES ARE THE PORT'S FIXTURES, built with upstream's own constructors.
`UOp.variable()` and `UOp.range()` are upstream's, so the variable-bearing rows
are not a reconstruction: they are the thing the port is supposed to answer.

`ub_same_as_unbound` asks upstream's `is` -- hash-consing is what makes a set of
UOps dedup a BOUND Variable against its unbound form, and `is` is the only way
to say it.

`vs_dev_vmax` prints the port's `i64_text` shape (`hi:lo`) on purpose: the row
must compare the NUMBER, and both lanes are small non-negative ints here, so
`0:0..0:7` is `0..7` unambiguously on both sides.
"""
import sys

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pinroot import pinned_tinygrad                                       # noqa: E402

sys.path.insert(0, str(pinned_tinygrad()))

from tinygrad.uop.ops import UOp, Ops, ParamArg, AddrSpace, AxisType
from tinygrad.dtype import dtypes

from tinygrad.schedule import resolve_linear_call, pm_post_sched_cache

STACK = UOp(Ops.STACK)


def param(slot, vmin=None, addr=AddrSpace.ALU, val=None, nm=None, img=None):
    return UOp(
        Ops.PARAM,
        src=(STACK,),
        arg=ParamArg(slot, dtypes.int32, vmin_vmax=vmin, addrspace=addr, val=val, name=nm, image=img),
    )


def hi32(v):
    return (v >> 32) & 0xFFFFFFFF


def lo32(v):
    return v & 0xFFFFFFFF


def i64t(v):
    return f"{hi32(v)}:{lo32(v)}"


def isv(u):
    return int(u.is_variable)


def varnames(u):
    return [(x.arg.name, x.arg.vmin_vmax) for x in u.variables()]


def main():
    out = []
    a = lambda nm, v: out.append(f"{nm}={v}")

    # ---- is_variable: one row per conjunct ----
    a("iv_alu_range", isv(param(0, vmin=(0, 10))))
    a("iv_alu_norange", isv(param(1)))
    a("iv_global_range", isv(param(2, vmin=(0, 10), addr=AddrSpace.GLOBAL)))
    a("iv_alu_bound", isv(param(3, vmin=(0, 10), val=5, nm="v")))
    a("iv_variable", isv(UOp.variable("v", 0, 7)))
    a("iv_alu_img", isv(param(4, vmin=(0, 10), img=(2, 2))))
    a("iv_not_param", isv(UOp.const(3)))

    # ---- unbound ----
    b = param(3, vmin=(0, 10), val=5, nm="v")
    u0 = param(3, vmin=(0, 10), nm="v")
    ub = b.unbound()
    a("ub_val_none", int(ub.arg.val is None))
    a("ub_name_kept", ub.arg.name)
    a("ub_same_as_unbound", int(ub is u0))

    # ---- variables ----
    v = UOp.variable("v", 0, 7)
    w = UOp.variable("w", 0, 3)
    a("vs_none", len(UOp.const(1).variables()))
    a("vs_one", len(v.variables()))
    a("vs_dedup", len((v + v).variables()))
    a("vs_two", len((v + w).variables()))
    a("vs_bound", len(param(9, vmin=(0, 3), val=1, nm="bv").variables()))
    rd = UOp.range(8, 0, axis_type=AxisType.DEVICE, dtype=dtypes.int32)
    rw = UOp.range(8, 1, axis_type=AxisType.WEAK, dtype=dtypes.int32)
    a("vs_device", len((rd + v).variables()))
    a("vs_weak", len((rw + v).variables()))

    # the DEVICE range ALONE, so the answer has exactly one element
    dv = rd.variables()
    a("vs_dev_count", len(dv))
    d = dv[0]
    a("vs_dev_vmax", f"{i64t(d.arg.vmin_vmax[0])}..{i64t(d.arg.vmin_vmax[1])}")
    a("vs_dev_name", d.arg.name)

    # ---- `binds` -- the CONSUMER, schedule/__init__.py:104-106 ----
    # Four params on ONE call, chosen so the FILTER and the VALUE disagree:
    #   slot 0  ALU variable, UNBOUND  -> a bind, value is ITSELF
    #   slot 1  ALU variable, BOUND    -> a bind, value is the UNBOUND TWIN
    #   slot 2  ALU PARAM, NO RANGE    -> a bind, value is ITSELF
    #   slot 3  GLOBAL PARAM           -> NOT a bind
    b0 = param(0, vmin=(0, 7), nm="a")
    b1 = param(1, vmin=(0, 7), val=3, nm="b")
    b2 = param(2, nm="c")
    b3 = param(3, addr=AddrSpace.GLOBAL, nm="d")
    call = UOp(Ops.CALL, src=(UOp.const(0), b0, b1, b2, b3))
    binds = {
        i: x.unbound() if x.is_variable else x
        for i, x in enumerate(call.src[1:])
        if x.op is Ops.PARAM and x.addrspace is AddrSpace.ALU
    }
    a("lb_k0_self", int(binds[0] is b0))
    a("lb_k1_moved", int(binds[1] is not b1))
    a("lb_k1_unbound", int(binds[1].arg.val is None))
    a("lb_k2_self", int(binds[2] is b2))
    a("lb_gone", int(3 not in binds))
    # the OUTER map is the seed: 9 survives, 0 is OVERRIDDEN by the inner entry
    outer = {9: UOp.const(11), 0: UOp.const(12)}
    merged = {**outer, **binds}
    a("lb_outer_keep", int(merged[9] is outer[9]))
    a("lb_outer_over", int(merged[0] is b0))

    # ---- `subs` -- the SECOND consumer, schedule/__init__.py:109 ----
    # `si.src` is ALL of src, so the CALL BODY's variable is collected; `binds`
    # walks `src[1:]` and never sees it. `subs_body` is that difference.
    sv2 = param(2, vmin=(0, 7), nm=None)
    sbody = sv2 + sv2
    sv0 = param(0, vmin=(0, 7), nm=None)
    scall = UOp(Ops.CALL, src=(sbody, sv0))

    def subs_for(binds):
        return {v: binds[v.arg.slot] for s in scall.src for v in s.variables() if v.arg.name is None and v.arg.slot in binds}

    X99, X88, X77 = UOp.const(99), UOp.const(88), UOp.const(77)
    a("subs_body", int(subs_for({2: X99}).get(sv2) is X99))
    a("subs_hit", int(subs_for({0: X88}).get(sv0) is X88))
    a("subs_miss", int(sv0 not in subs_for({1: X77})))
    a("subs_none", int(len(subs_for({})) == 0))

    # ---- `UOp.substitute` -- ops.py:514, `apply_binds` arm 3's def ----
    sv = param(0, vmin=(0, 7), nm="v")
    sw = param(1, vmin=(0, 7), nm="w")
    sg = sv + UOp.const(2)
    sc = UOp.const(9)
    r0 = sg.substitute({})
    r1 = sg.substitute({sv: sc})
    r2 = sg.substitute({sv: sw, sw: sc})
    a("sub_none", int(r0 is sg))
    a("sub_src", int(r1.src[0] is sc))
    a("sub_chain", int(r2.src[0] is sc))

    # ---- `apply_binds` ARM 3 -- __init__.py:110-111 ----
    av2 = param(2, vmin=(0, 3), nm=None)
    abody = av2 + av2
    av0 = param(0, vmin=(0, 7), nm=None)
    acall = UOp(Ops.CALL, src=(abody, av0))
    asubs = {v: {0: av2}[v.arg.slot] for s in acall.src for v in s.variables() if v.arg.name is None and v.arg.slot in {0: av2}}
    ar3 = acall.replace(src=tuple(s.substitute(asubs) for s in acall.src))
    a("ab3_src", int(ar3.src[1] is av2))
    a("ab3_body", int(ar3.src[0] is acall.src[0]))
    a("ab3_none", int(acall.replace(src=tuple(s.substitute({}) for s in acall.src)) is acall))


    # a NAMED variable is excluded: `v.arg.name is None`
    nv0 = param(0, vmin=(0, 7), nm="nm0")
    ncall = UOp(Ops.CALL, src=(nv0,))
    nb = {v: {0: X88}[v.arg.slot] for s in ncall.src for v in s.variables()
          if v.arg.name is None and v.arg.slot in {0: X88}}
    a("subs_named", int(nv0 not in nb))

    # ---- `apply_binds` arm 2, through the REAL `resolve_linear_call` ----
    # `apply_binds` is a CLOSURE inside `resolve_linear_call` upstream and is NOT
    # importable, so arm 2 is asked by running the real function on a LINEAR whose
    # src is a CALL-with-PROGRAM -- which is the exact input that arm answers.
    # `pm_post_sched_cache` does NOT descend into a CALL body unless `enter_calls`,
    # so that CALL survives to `apply_binds`.
    oprog = UOp(Ops.PROGRAM)
    ocallp = UOp(Ops.CALL, src=(oprog,))
    olinp = UOp(Ops.LINEAR, src=(ocallp,))
    otop = UOp(Ops.CALL, src=(olinp,))
    orr = resolve_linear_call(otop, {})
    # arm 1 RESOLVES: `resolve_linear_call` on a CALL whose body is a bare LINEAR
    # answers that LINEAR (`linear.replace(src=())` is itself).
    olin1 = UOp(Ops.LINEAR, src=())
    ocall1 = UOp(Ops.CALL, src=(olin1,))
    a("ab_arm1", int(resolve_linear_call(ocall1, {}).op is Ops.LINEAR))
    a("ab_arm2", int(orr.src[0] is ocallp))

    # arm 3: substitute + replace over the SAME fixture the port's `ab_arm3` uses.
    # This is the body `apply_binds`'s arm 3 runs, expressed with the real API.
    app = param(0, vmin=(0, 7), nm=None)
    apx = param(0, vmin=(0, 9), nm=None)
    ag = app + app
    abinds = {0: apx}
    asubs3 = {v: abinds[v.arg.slot] for s in ag.src for v in s.variables()
              if v.arg.name is None and v.arg.slot in abinds}
    ar3 = ag.replace(src=tuple(s.substitute(asubs3) for s in ag.src))
    a("ab_arm3", int(ar3.src[0] is apx))


    # ---- `enter_calls` -- ops.py:1841 ----
    from tinygrad.uop.ops import graph_rewrite
    epp = param(0, vmin=(0, 7), nm=None)
    ecall = UOp(Ops.CALL, src=(epp,))
    epx = param(0, vmin=(0, 9), nm=None)
    # THE CTX IS A 2-TUPLE AT THE PIN AND A BARE ARG TUPLE IS NOT: `create_new_buffer`
    # memoises every ALLOC it binds in `ctx[0]`, so the ctx is `(dict, args)` and the PARAM
    # rule reads `ctx[1][x.arg.slot]`. MEASURED: with the older bare `(epx,)` this line
    # raises `IndexError: tuple index out of range` at `ctx[1]`. A FRESH dict per call,
    # because the rule MUTATES it (`ctx[0][b] = ret`).
    er0 = graph_rewrite(ecall, pm_post_sched_cache, ctx=({}, (epx,)), walk=True)
    er1 = graph_rewrite(ecall, pm_post_sched_cache, ctx=({}, (epx,)), walk=True, enter_calls=True)
    a("ec_default", int(er0.src[0] is epp))
    a("ec_enter", int(er1.src[0] is epx))
    a("sub_nocalls", int(ecall.substitute({epp: UOp.const(9)}).src[0] is epp))
    # the NESTING: an OUTER LINEAR whose src is a CALL(bare LINEAR)
    oouter = UOp(Ops.LINEAR, src=(ocall1,))
    otop2 = UOp(Ops.CALL, src=(oouter,))
    a("ab_nest", int(resolve_linear_call(otop2, {}).src[0].op is Ops.LINEAR))

    # `canonicalize_call_body` -- the ALLOC's slot becomes `-1`
    from tinygrad.schedule import canonicalize_call_body
    def mka(slot):
        return UOp(Ops.ALLOC, src=(UOp(Ops.STACK),),
                   arg=ParamArg(slot, dtypes.int32, addrspace=AddrSpace.GLOBAL))
    za = mka(3)
    zr = canonicalize_call_body(UOp(Ops.CALL, src=(UOp(Ops.SINK, src=(za,)),)))
    zslots = [x.arg.slot for x in zr.src[0].toposort() if x.op is Ops.ALLOC]
    a("ccb_one", int(zslots == [-1]))
    # the NESTED call gets a FRESH ctx, so its ALLOC is `-1` again
    zi = mka(5)
    zci = UOp(Ops.CALL, src=(UOp(Ops.SINK, src=(zi,)),))
    zco = UOp(Ops.CALL, src=(UOp(Ops.SINK, src=(zci,)),))
    zn = canonicalize_call_body(zco)
    zinner = [x for x in zn.src[0].src if x.op is Ops.CALL][0]
    znslots = [x.arg.slot for x in zinner.src[0].toposort() if x.op is Ops.ALLOC]
    a("ccb_nested", int(znslots == [-1]))

    print("\n".join(out))


if __name__ == "__main__":
    sys.exit(main())
