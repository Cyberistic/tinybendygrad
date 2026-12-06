#!/usr/bin/env python3
"""symbol-exist-gate.py -- DOES UPSTREAM STILL HAVE THE NAME THE PORT SAYS IT PORTS?

    .venv/bin/python gates/symbol-exist-gate.py
    .venv/bin/python gates/symbol-exist-gate.py --plant has_copy_queue   # must go RED, naming it

WHY THIS EXISTS, MEASURED. A 366-commit re-vendor replaced `tinygrad/` and deleted
`Compiled.has_copy_queue`; the port kept a property, a row and two citations that assert it, so
`tinybendygrad/runtime/ops_null.bend:35` computes "NULL inherits it" from a member that no longer
exists. NOTHING IN THE TREE COULD SEE IT:

  * `gates/port-arity-gate.py` compares RECORD ARITIES, over the intersection of the two trees'
    DATACLASS names. `has_copy_queue` is a property on one class, so it is in neither population.
  * `gates/seamsig-gate.py` compares the SHAPES of extension points in `ops_bend.py`. With the old
    `@property has_copy_queue` in place it PRINTED the defect and then charged it to nobody:
    `NEW override:ops_bend.py:BendDevice.has_copy_queue -- Compiled declares no has_copy_queue`,
    under a `PASS -- 0 disagreements`, because "an addition and a rename have the same shape from
    outside".
  * `gates/todo-cite-gate.py` and `checks/citation-gate.py` judge a citation's LINE and its
    TEXT. A citation that names a deleted symbol on a line that still exists can satisfy either.

THE POPULATION IS DISCOVERED, TWO WAYS, AND NEITHER IS A HAND LIST. The citing population is
`os.walk` over `tinybendygrad/` + `endswith(".bend")`, because `glob` returns `[]` when the files
are on disk. The cited population is `os.walk` over `tinygrad/` + `ast.parse` + a word index over
its own bytes. THE JOIN IS THE PORT'S OWN `symbol=` FIELD, bound to its citation by the rule
`gates/todo-cite-gate.py` already bought (`SYMBOL_FIELD`, LOADED BY PATH, not re-spelled here): the
`symbol=` that follows a citation and precedes the next one on the same line is THAT citation's
symbol. A `.bend`-to-`.bend` citation is not in this population: its symbol is the port's own name
and upstream is not its subject. **THE COUNTS ARE THE `POPULATION` AND `UPSTREAM` LINES OF THE RUN,
never a remembered number.**

WHAT IT DECIDES, AND WHAT IT ONLY PRINTS. Decided:

  ABSENT        the symbol's LAST component is spelled NOWHERE in `tinygrad/**/*.py`. That is the
                deletion-and-rename class, and it cannot false-positive: a name surviving as a
                local, a keyword, a comment or a docstring keeps the row GREEN, so a RED row is a
                name upstream does not have in any form.
  NOT-A-MEMBER  a dotted symbol (`Compiled.has_copy_queue`) whose qualifier IS a class in the tree
                and whose last component is not one of that class's members.

Printed and not decided: SPELLED-BUT-NEVER-DECLARED -- the name is in the tree but nowhere as a
`def` or `class` (at any depth) or as a module/class-level assignment, i.e. only ever a local, a
parameter or a comment. That stratum is ZERO at this commit and the run says so; it is printed
because a census that could only be 0 would be a blindfold, and a reader must be able to tell a
zero from an unreachable class.

WHAT IT DELIBERATELY DOES NOT DECIDE: LOCATION. A symbol that moved to another file, or a line
that moved inside its file, is GREEN here -- `checks/citation-gate.py` (line + text at the cited
pin), `gates/bendcite-gate.py` (`.bend`-to-`.bend` pointers) and `gates/todo-cite-gate.py` (the
marker pins) are those instruments, and a second instrument for them would be a second opinion
about one defect. This gate asks the question none of them asks, because all three read the file
the citation NAMES and a name that left that file leaves their population.

THE BASELINE IS A GATE'S INPUT AND LIVES BESIDE THE GATE, in git, at
`gates/symbol-exist.rows`: `name<TAB>reason`. `.agents/slop/` is pruned and `gates/artifacts/` is
gitignored, so neither may hold it. The check runs BOTH WAYS: a name with no row is a NEW
divergence, and a row whose name the tree now spells -- or that NOTHING cites any more -- is
STALE. A baseline that only absorbed would be a list of fictions nobody re-reads, which is exactly
the defect this file was written to end.

FIVE VERDICTS, `gates/gatekit.py`'s: 0 PASS, 1 FAIL, 3 REFUSED (a tree is missing), 4 SKIP (a usage
question measured nothing), 5 DEAD (the population is empty, so nothing was compared).
"""
from __future__ import annotations

import ast
import importlib.util
import os
import re
import sys
import warnings
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
from gatekit import DEAD, FAIL, PASS, REFUSED, SKIP, verdict_of  # noqa: E402

ROWS = HERE / "symbol-exist.rows"
# TODO(p3) symbol-exist: the 9 rows in ROWS are re-vendor deletions/renames the port STILL cites;
# `_canonicalize` and `_select_renderer` have a named replacement and the other seven do not.
# Repointing them is `.agents/TODO.md`'s `member-exist`, and a row is deleted with its fix.
WORD = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")


def load_by_path(name: str, path: Path):
  """A sibling instrument's rule, LOADED, never copied: two copies of the `symbol=` binding is
  a contract with no generator, and the copy that is not being fixed is the one that lies."""
  spec = importlib.util.spec_from_file_location(name, path)
  mod = importlib.util.module_from_spec(spec)
  with warnings.catch_warnings():
    warnings.simplefilter("ignore")
    spec.loader.exec_module(mod)
  return mod


# ----------------------------------------------------------------------------- the cited population


def declares(src: str) -> tuple[set[str], dict[str, set[str]]]:
  """`(declared names, {class: member names})` from ONE file's own AST.

  MEMBERS is per class: its direct `def`s, its class attributes (an enum member like `REDUCE` is
  one), its body assignments and its nested classes' members. DECLARED is wider -- every `def` and
  `class` anywhere in the file, plus the module- and class-level assignments -- because the question
  "does upstream still have this name" is answered by "the file declares it", and a nested
  `def b2i` inside `CField._resolve` is a name upstream still has. A LOCAL assignment is neither:
  `shape = tuple(...)` four lines inside a method is not a declaration of `shape`.
  """
  tree = ast.parse(src)
  declared: set[str] = set()
  members: dict[str, set[str]] = {}

  def body(nodes, into: set[str]) -> set[str]:
    for n in nodes:
      if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
        into.add(n.name)
        if isinstance(n, ast.ClassDef):
          members.setdefault(n.name, set()).update(body(n.body, set()))
      elif isinstance(n, (ast.Assign, ast.AnnAssign)):
        for t in (n.targets if isinstance(n, ast.Assign) else [n.target]):
          if isinstance(t, ast.Name):
            into.add(t.id)
    return into

  for n in tree.body:
    if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
      declared.add(n.name)
      if isinstance(n, ast.ClassDef):
        members.setdefault(n.name, set()).update(body(n.body, set()))
    elif isinstance(n, (ast.Assign, ast.AnnAssign)):
      for t in (n.targets if isinstance(n, ast.Assign) else [n.target]):
        if isinstance(t, ast.Name):
          declared.add(t.id)
  # A NAME IS DECLARED IF THE FILE SAYS IT ANYWHERE: a class attribute (`has_local = False`), an
  # enum member (`REDUCE`), a nested `def b2i`. Only a LOCAL assignment is not, and it is not in
  # this set because `body()` is only called on module and class bodies.
  declared |= {n for m in members.values() for n in m}
  for n in ast.walk(tree):
    if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
      declared.add(n.name)
  return declared, members


def upstream(root: Path) -> tuple[set[str], set[str], dict[str, set[str]], int]:
  """`(spelled, declared, {class: members}, files)` over `tinygrad/` by directory walk."""
  spelled: set[str] = set()
  declared: set[str] = set()
  members: dict[str, set[str]] = {}
  files = 0
  for dp, dn, fn in os.walk(root / "tinygrad"):
    dn[:] = [d for d in dn if d != "__pycache__"]
    for f in fn:
      if not f.endswith(".py"):
        continue
      files += 1
      src = (Path(dp) / f).read_text(errors="replace")
      spelled |= set(WORD.findall(src))
      try:
        d, m = declares(src)
      except SyntaxError:
        continue
      declared |= d
      for k, v in m.items():
        members.setdefault(k, set()).update(v)
  return spelled, declared, members, files


def cited(root: Path, cite) -> list[tuple[str, int, str, str]]:
  """Every `.py` citation carrying a `symbol=` under it, as `(file, line, subject, symbol)`."""
  out = []
  for dp, dn, fn in os.walk(root / "tinybendygrad"):
    for f in sorted(fn):
      if not f.endswith(".bend"):
        continue
      p = Path(dp) / f
      rel = str(p.relative_to(root))
      for i, ln in enumerate(p.read_text(errors="replace").splitlines(), 1):
        slots = [(m.start(), m.end(), m.group(1)) for m in cite.CITE.finditer(ln)]
        if not slots:
          continue
        fields = [(m.start(), m.group(1)) for m in cite.SYMBOL_FIELD.finditer(ln)]
        for n, (_start, end, subject) in enumerate(slots):
          stop = slots[n + 1][0] if n + 1 < len(slots) else len(ln)
          sym = next((s for pos, s in fields if end <= pos < stop), "")
          if sym and subject.endswith(".py"):
            out.append((rel, i, subject, sym))
  return out


# --------------------------------------------------------------------------------- the verdict


def pinned() -> dict[str, str]:
  out: dict[str, str] = {}
  for ln in ROWS.read_text().splitlines() if ROWS.is_file() else []:
    if ln.strip() and not ln.startswith("#"):
      name, why = ln.split("\t", 1)
      out[name] = why
  return out


def judge(sites, spelled, declared, members):
  """`(absent, not_a_member, spelled_but_never_declared)`, keyed by the name that must exist."""
  absent: dict[str, list[str]] = {}
  wrong: dict[str, list[str]] = {}
  loose: set[str] = set()
  for rel, line, _subject, sym in sites:
    parts, last = sym.split("."), sym.split(".")[-1]
    where = f"{rel}:{line}  symbol={sym}"
    if last not in spelled:
      absent.setdefault(last, []).append(where)
    elif len(parts) > 1 and parts[0] in members and last not in members[parts[0]]:
      wrong.setdefault(last, []).append(f"{where}  ({parts[0]} has no {last})")
    elif last not in declared:
      loose.add(last)
  return absent, wrong, loose


def run(sites, spelled, declared, members, pin) -> int:
  absent, wrong, loose = judge(sites, spelled, declared, members)
  names = {s.split(".")[-1] for *_x, s in sites}
  new = sorted(set(absent) - set(pin))
  stale = sorted(set(pin) - set(absent))
  print(f"POPULATION    {len(sites)} `.py` citation(s) carrying a `symbol=` field, "
        f"{len(names)} distinct name(s); {sum(1 for *_x, s in sites if '.' in s)} dotted")
  print(f"UPSTREAM      {len(spelled)} identifier(s) spelled in `tinygrad/**/*.py`, "
        f"{len(declared)} declared, {len(members)} class(es) with members")
  print(f"BASELINE      {len(pin)} declared divergence(s)"
        + (": " + ", ".join(sorted(pin)) if pin else ""))
  for name in sorted(absent):
    mark = "declared" if name in pin else "NEW-MISMATCH"
    print(f"{mark:<13} {name}: spelled NOWHERE in `tinygrad/`, cited at "
          + "; ".join(absent[name]))
  for name in sorted(wrong):
    print(f"NEW-MISMATCH  {name}: " + "; ".join(wrong[name]))
  for name in stale:
    why = "upstream spells it again" if name in spelled else "nothing cites it any more"
    print(f"STALE-ROW     {name}: declared divergence, but {why}")
  print(f"NOT DECIDED   {len(loose)} cited name(s) are spelled upstream but never declared at module "
        f"or class level (a local, a kwarg)"
        + (": " + ", ".join(sorted(loose)) if loose else ", so the stratum hides no deletion here"))
  print(f"SPELLED       {len(names) - len(absent)} of {len(names)} cited name(s) are spelled upstream")
  bad = bool(new or stale or wrong) or not sites
  print(f"VERDICT       {verdict_of(FAIL if bad else PASS)}   {len(new)} new, {len(stale)} stale, "
        f"{len(wrong)} not-a-member, {len(sites)} compared")
  return FAIL if bad else PASS


def main(argv: list[str]) -> int:
  if "--help" in argv or "-h" in argv:
    print(__doc__.split("\n\n")[0])
    return PASS
  unknown = [a for a in argv if a.startswith("-") and a not in ("--plant",)]
  if unknown:
    print(f"symbol-exist-gate: unknown argument(s) {unknown}\n" + __doc__.split("\n\n")[0],
          file=sys.stderr)
    return SKIP
  if not (ROOT / "tinygrad").is_dir() or not (ROOT / "tinybendygrad").is_dir():
    print(f"REFUSED: this gate joins two trees and one is not here: {ROOT}", file=sys.stderr)
    return REFUSED
  cite = load_by_path("todo_cite_gate", HERE / "todo-cite-gate.py")
  spelled, declared, members, files = upstream(ROOT)
  sites = cited(ROOT, cite)
  if files == 0 or not sites:
    print(f"VERDICT       {verdict_of(DEAD)}   0 compared: {files} upstream file(s), "
          f"{len(sites)} citation(s) -- this run measured nothing")
    return DEAD
  if "--plant" in argv:
    name = argv[argv.index("--plant") + 1]
    print(f"PLANT         injecting a citation of `{name}` IN MEMORY (no file on disk is "
          f"touched), so the comparison below must name it NEW")
    sites = sites + [("gates/symbol-exist-gate.py", 0, "tinygrad/device.py", name)]
    code = run(sites, spelled, declared, members, pinned())
    caught = name not in pinned() and name not in spelled
    print(f"PLANT         `{name}` -> the gate "
          + ("went RED naming it" if caught and code == FAIL else
             "STAYED GREEN, which is the failure this plant exists to find"))
    return PASS if caught and code == FAIL else DEAD
  return run(sites, spelled, declared, members, pinned())


if __name__ == "__main__":
  sys.exit(main(sys.argv[1:]))
