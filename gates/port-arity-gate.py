#!/usr/bin/env python3
"""port-arity-gate.py -- EVERY RECORD THE PORT DECLARES, ITS ARITY AGAINST UPSTREAM'S RECORD OF THE SAME NAME.

    .venv/bin/python gates/port-arity-gate.py
    .venv/bin/python gates/port-arity-gate.py --plant KernelInfo   # must go RED, naming it

WHY THIS EXISTS, MEASURED. `gates/revendor-struct-gate.py` answered `BREAKS 0` while
`tinybendygrad/uop/ops.bend`'s `KernelInfo` was ONE FIELD BEHIND the vendored
`tinygrad/uop/ops.py` (`kernel: bool = True`, ops.py:1304). It could not have said anything else:
that census compares TWO UPSTREAM REVISIONS and asks whether a **Python** reader in this tree was
broken by the diff; the port is `.bend`, so every port site is a TOKEN MENTION, which the census
resolves to `UNKNOWN` -- and `BREAKS` counts only `READ-AND-BROKEN`/`READ-AND-NOT-NOTICED`. A port
that is a field behind is invisible to it BY CONSTRUCTION, not by accident. Nothing else in the
tree compared a Bend record's shape to the Python record it ports.

TWO POPULATIONS, BOTH DISCOVERED, AND THE INTERSECTION BY NAME IS THE SUBJECT.

  * UPSTREAM -- `os.walk` over `tinygrad/`, `ast.parse`, every `@dataclass` and every `NamedTuple`
    class, fields read from its OWN body in declaration order, inherited fields prepended from a
    base this walk resolved. A base it cannot resolve EXCLUDES the class and is COUNTED: an
    unresolvable base silently under-counts a field list, which is the exact defect this file
    measures.
  * PORT -- `os.walk` over `tinybendygrad/`, every `type NAME is Data:` whose constructors are
    exactly one, named `NAME`. Fields read between its braces with a bracket-aware comma split, so
    `List<&2, OPT>` is one field and not two. A sum type (`Arg`, `Op`, `Tag`) is not a record and
    is not in this population.

WHAT IT DECIDES, AND WHAT IT ONLY PRINTS. Decided: ARITY, because that is the measured defect and
because a field added at position k is a positional caller's silent shift. Printed and NOT decided:
field NAMES, because two arity-equal records legitimately rename (`Target.iface` for upstream's
`interface`, `ElfSection.sec_name` for `name`) and the port is self-consistent there. A rename that
mattered would be a reader's wrong name, and that is a different instrument.

THE BASELINE IS A GATE'S INPUT AND LIVES BESIDE THE GATE, in git, at `gates/port-arity.rows`.
`.agents/slop/` is pruned and `gates/artifacts/` is gitignored, so neither may hold it. A row is
`record<TAB>port<TAB>upstream<TAB>reason`, and the check runs BOTH WAYS: a mismatch with no row is
a NEW divergence, and a row whose numbers no longer match the tree is STALE. A baseline that only
absorbed would be a list of divergences nobody re-reads.

THE CONTROL IS THE AST AGAINST PYTHON'S OWN ANSWER. The port's fields come from a regex, and a
regex that stops at a nested `>` would be wrong in the direction of FEWER fields -- which is this
gate's failure mode. So `dataclasses.fields` on the live `tinygrad.uop.ops` is compared against
this file's own extraction of the same module on every run, and a disagreement is a FAIL.

WHAT IT CANNOT SEE, STATED. A record RENAMED on either side leaves the intersection, and the two
`OUTSIDE` counts are the only trace of it -- which is why the intersection is printed BY NAME.
`revendor-struct-gate.py` is the instrument for an upstream rename; this one is for a shape that
moved under a name both trees still spell.

AND IT DOES NOT SEE THE OTHER HALF OF THE DEFECT THAT PROMPTED IT. `gates/realize_graph_census.bend`
also spelled `KernelInfo` at arity 4 in its own fixture, against a port that had 6: a DRIVER whose
record shape went stale is a different population from a PORT RECORD that went stale, and this gate
only walks `tinybendygrad/`. MEASURED 2026-12-07, with a resolver prototype that scopes
`Alias.Name{` through each file's own direct `import ... as` lines: `gates/ops-gate.bend` carries
123 `P.Node{` sites, ALL at the port's six fields, and 0 `P.Arena{` sites, and its own
`--check-only` reads ALL PROOFS CHECK (bounded, 220 MB) -- an EARLIER reading here said "260
`P.Node`/`P.Arena` sites at arity 4/2 (and does not typecheck)", and it was stale in both halves.
`gates/fold_graph_census.bend` carries 2 `O.ParamArg` sites at 13 against 12 (its `--check-only`
still fails, at :142); `gates/rangify-gate.bend`'s one `RG.Eng` at 2 against 3 is FIXED (MEASURED
2026-12-08: its `--check-only` reads ALL PROOFS CHECK and all 13 rows emit) and it is listed here
because the defect was FOUND here, not because it is still one. NEITHER IS IN THIS GATE'S
POPULATION, because a driver stale in arity is not a divergence from upstream -- it is a gate
that cannot compile, and shipping it here would mean a baseline that
blesses broken sites. `.agents/TODO.md`'s `gate-honesty` (10) carries it.
"""
import ast
import importlib.util
import os
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
from gatekit import DEAD, FAIL, PASS, REFUSED, verdict_of  # noqa: E402

ROWS = HERE / "port-arity.rows"
CONTROL_MODULE = "tinygrad.uop.ops"


# ----------------------------------------------------------------------------- pop upstream


def upstream_records(root: Path) -> tuple[dict[str, list[str]], dict[str, int]]:
    """`{class: fields}` over `tinygrad/` by `os.walk` + `ast`, and the drop counts.

    BASE FIELDS ARE PREPENDED WHEN THE BASE IS IN THIS WALK -- `@dataclass` inheritance puts the
    base's fields first in `dataclasses.fields`, and a class whose base this walk cannot resolve is
    EXCLUDED and counted rather than silently shortened.
    """
    raw: dict[str, tuple[list[str], list[str], bool]] = {}
    plain: set[str] = set()
    for dp, dn, fn in os.walk(root / "tinygrad"):
        dn[:] = [d for d in dn if d != "__pycache__"]
        for f in fn:
            if not f.endswith(".py"):
                continue
            p = Path(dp) / f
            try:
                tree = ast.parse(p.read_text(errors="replace"), str(p))
            except SyntaxError:
                continue
            for node in tree.body:
                if not isinstance(node, ast.ClassDef):
                    continue
                deco = [d.id if isinstance(d, ast.Name) else
                        d.func.id if isinstance(d, ast.Call) and isinstance(d.func, ast.Name) else ""
                        for d in node.decorator_list]
                bases = [ast.unparse(b) for b in node.bases]
                if "dataclass" not in deco and "NamedTuple" not in bases:
                    plain.add(node.name)
                    continue
                fields = [s.target.id for s in node.body
                          if isinstance(s, ast.AnnAssign) and isinstance(s.target, ast.Name)]
                raw[node.name] = (fields, bases, "dataclass" in deco)

    out, drop = {}, {"UNRESOLVED-BASE": 0, "DUPLICATE-NAME": 0}

    def resolve(name: str, seen: tuple[str, ...] = ()) -> list[str] | None:
        if name not in raw:
            # A PLAIN CLASS CONTRIBUTES NO FIELDS -- `class ProfileEvent: pass` and `RandMixin` are
            # real bases of real dataclasses and neither is a field container. A base that is
            # NEITHER a record nor declared in this walk is UNRESOLVED, because that is the case
            # where a field list could be short and nobody would see it.
            return [] if name in plain else None
        if name in seen:
            return None
        fields, bases, is_dc = raw[name]
        if not is_dc:
            return fields
        head: list[str] = []
        for b in bases:
            if b in ("object", "NamedTuple") or b.startswith("Generic"):
                continue
            got = resolve(b, seen + (name,))
            if got is None:
                return None
            head += got
        return head + fields

    for name in raw:
        got = resolve(name)
        if got is None:
            drop["UNRESOLVED-BASE"] += 1
        elif name in out:
            drop["DUPLICATE-NAME"] += 1
        else:
            out[name] = got
    return out, drop


# --------------------------------------------------------------------------------- pop port


def split_fields(body: str) -> list[str]:
    """`name: Type` segments at bracket depth 0, so `List<&2, OPT>` is ONE field.

    `=>` IS NOT A CLOSER. `Sigma<A, _ => B>` and `+Sigma<Bool, _ => Bool>` are one field each, and
    a `>` read as a closer merges the field after them into the one that carries the arrow. That
    is the SAME DIRECTION as the failure this file's docstring says it fears -- fewer fields --
    and it was MEASURED: `model.bend`'s `SSMConfig` read 8 against upstream's 9 with its
    `full_rank: +Sigma<Bool, _ => Bool>` field on disk, and the ninth field was `silu_gate`.
    """
    parts, depth, cur, prev = [], 0, "", ""
    for ch in body:
        if ch in "<([{":
            depth += 1
        elif ch in ">)]}" and not (ch == ">" and prev == "="):
            depth -= 1
        if ch == "," and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
        prev = ch
    parts.append(cur)
    return [p.strip().split(":")[0].strip() for p in parts if p.strip()]


def port_records(root: Path) -> tuple[dict[str, list[str]], dict[str, int]]:
    """`{record: fields}` over `tinybendygrad/` -- single-constructor `type N is Data:` only."""
    out, drop = {}, {"SUM-TYPES": 0}
    for dp, dn, fn in os.walk(root / "tinybendygrad"):
        for f in fn:
            if not f.endswith(".bend"):
                continue
            lines = (Path(dp) / f).read_text(errors="replace").splitlines()
            for i, ln in enumerate(lines):
                m = re.match(r"^type (\w+) is Data:$", ln)
                if not m:
                    continue
                name = m.group(1)
                block = []
                for nxt in lines[i + 1:]:
                    if nxt.strip() and not nxt.startswith(" ") and not nxt.startswith("#"):
                        break
                    block.append(nxt.split("#", 1)[0])
                text = "\n".join(block)
                if re.findall(r"^\s*(\w+)\{", text, re.M) != [name]:
                    drop["SUM-TYPES"] += 1
                    continue
                start = text.index(name + "{") + len(name) + 1
                depth, j = 1, start
                while depth and j < len(text):
                    depth += {"{": 1, "}": -1}.get(text[j], 0)
                    j += 1
                out[name] = split_fields(text[start:j - 1])
    return out, drop


# ------------------------------------------------------------------------------- the verdict


def compare(port: dict[str, list[str]], up: dict[str, list[str]],
            pinned: dict[str, tuple[int, int]]) -> tuple[dict[str, tuple[int, int]],
                                                          dict[str, tuple[int, int]]]:
    """`(new, stale)` -- a mismatch the baseline does not carry, and a baseline row that moved."""
    both = set(port) & set(up)
    seen = {n: (len(port[n]), len(up[n])) for n in both if len(port[n]) != len(up[n])}
    new = {n: v for n, v in seen.items() if pinned.get(n) != v}
    stale = {n: v for n, v in pinned.items() if seen.get(n) != v}
    return new, stale


def pinned_rows() -> dict[str, tuple[int, int]]:
    out = {}
    for ln in ROWS.read_text().splitlines() if ROWS.is_file() else []:
        if not ln.strip() or ln.startswith("#"):
            continue
        name, p, u, _why = ln.split("\t", 3)
        out[name] = (int(p), int(u))
    return out


def control(up: dict[str, list[str]]) -> tuple[bool, str]:
    """`dataclasses.fields` on the live module against this file's own extraction of it."""
    try:
        mod = importlib.import_module(CONTROL_MODULE)
    except Exception as exc:  # noqa: BLE001 -- a control that cannot import is a FAILURE it reports
        return False, f"importing {CONTROL_MODULE} raised {type(exc).__name__}: {exc}"
    import dataclasses
    checked, bad = [], []
    for name, want in (("KernelInfo", None), ("ProgramInfo", None), ("ParamArg", None),
                       ("CallInfo", None), ("CustomFunction", None)):
        cls = getattr(mod, name, None)
        if cls is None or not dataclasses.is_dataclass(cls):
            continue
        got = [f.name for f in dataclasses.fields(cls)]
        checked.append(name)
        if up.get(name) != got:
            bad.append(f"{name}: ast={up.get(name)} dataclasses={got}")
    if not checked:
        return False, f"no control class from {CONTROL_MODULE} is in the extractor's population"
    if bad:
        return False, "the extractor disagrees with `dataclasses.fields`: " + "; ".join(bad)
    return True, ", ".join(checked)


def run(port, up, pin, show_names=True) -> int:
    new, stale = compare(port, up, pin)
    both = sorted(set(port) & set(up))
    named = [n for n in both if port[n] != up[n] and len(port[n]) == len(up[n])]
    ok, why = control(up)
    print(f"CONTROL       {why}")
    print(f"INTERSECTION  {len(both)} record(s) by name: {', '.join(both)}")
    print(f"OUTSIDE       {len(set(port) - set(up))} port-only name(s), "
          f"{len(set(up) - set(port))} upstream-only name(s) -- not compared, by construction")
    if show_names and named:
        print(f"NAME-DIFF     {len(named)} arity-equal record(s) whose field NAMES differ "
              f"(PRINTED, not decided): {', '.join(named)}")
    print(f"BASELINE      {len(pin)} declared divergence(s): "
          + (", ".join(f"{n}={p}v{u}" for n, (p, u) in sorted(pin.items())) or "none"))
    for n, (p, u) in sorted(new.items()):
        print(f"NEW-MISMATCH  {n}: port {p} fields, upstream {u}")
    for n, (p, u) in sorted(stale.items()):
        print(f"STALE-ROW     {n}: declared {p}v{u}, the tree says "
              f"{len(port.get(n, []))}v{len(up.get(n, []))}")
    bad = bool(new or stale) or not ok or not both
    print(f"VERDICT       {verdict_of(FAIL if bad else PASS)}   "
          f"{len(new)} new, {len(stale)} stale, control {'holds' if ok else 'FAILS'}, "
          f"{len(both)} compared")
    return FAIL if bad else PASS


def main() -> int:
    if not (ROOT / "tinygrad").is_dir() or not (ROOT / "tinybendygrad").is_dir():
        print("REFUSED: this gate compares two trees and one of them is not here: "
              f"{ROOT / 'tinygrad'} / {ROOT / 'tinybendygrad'}", file=sys.stderr)
        return REFUSED
    up, udrop = upstream_records(ROOT)
    port, pdrop = port_records(ROOT)
    print(f"POPULATION    upstream {len(up)} record(s) from `tinygrad/` by os.walk + ast "
          f"(rejected: {', '.join(f'{k}={v}' for k, v in udrop.items())}); port {len(port)} "
          f"from `tinybendygrad/` (rejected: {', '.join(f'{k}={v}' for k, v in pdrop.items())})")
    if not set(port) & set(up):
        print(f"VERDICT       {verdict_of(DEAD)}   0 records compared: the two populations do "
              f"not share a name, so this gate measured nothing")
        return DEAD
    if "--plant" in sys.argv:
        name = sys.argv[sys.argv.index("--plant") + 1]
        if name not in set(port) & set(up):
            print(f"PLANT         `{name}` is in none of the {len(set(port) & set(up))} compared "
                  f"record(s), so this plant has no subject")
            return REFUSED
        print(f"PLANT         dropping `{name}`'s LAST field IN MEMORY (no file on disk is "
              f"touched), so the comparison below must name it")
        port = dict(port, **{name: port[name][:-1]})
        pin = {k: v for k, v in pinned_rows().items() if k != name}
        run(port, up, pin)
        caught = name in compare(port, up, pin)[0]
        print(f"PLANT         `{name}` -> the gate "
              + ("went RED naming it" if caught else "STAYED GREEN, which is the failure this "
                 "plant exists to find"))
        return PASS if caught else DEAD
    return run(port, up, pinned_rows())


if __name__ == "__main__":
    sys.exit(main())
