#!/usr/bin/env python3
"""The seam between this tree's CPython-side bridges and the tinygrad oracle they drive.

    .venv/bin/python gates/seamsig.py            # the census: every row, then the counts
    .venv/bin/python gates/seamsig.py --files    # the population, and why each member is in it

THE DEFECT THIS EXISTS FOR HAS LANDED THREE TIMES, and all three are the same shape: a CPython
file of OURS implements or drives a tinygrad extension point, `tinygrad/` moves, and the file keeps
the old shape while its old shape stays syntactically valid.

    d748ed082  `BendProgram.__init__` took `(dev, obj)` while upstream began calling it with
               `links=` -- EVERY interpreter-lane launch raised `TypeError: ... 'links'`
    03f5e1a    the same drift in `gates/ops_python_exec-gen.py`'s `PythonProgram.__init__` call
    71023d571  `BendDevice` handed `renderers` positionally after `Compiled.__init__` dropped it
               for a CLASS attribute -- `TypeError: ... multiple values for argument 'arch'`, which
               `Device` reports as `RuntimeError: no target for BEND`: the device would not open

All three were found by a human reading a traceback. The tree has gates for the port and gates for
the oracle; nothing asked the SEAM its shape.

WHAT A ROW ASKS, and each kind is one way the seam breaks:

    IMPORT     `from tinygrad.X import A` -- is `A` still there? Upstream DELETED
               `INVERSE_DTYPES_DICT` (`793abbb1`) and the device died at import.
    BASE       `class BendDevice(Compiled)` -- does the base still resolve to the extension class?
    OVERRIDE   a method the port DEFINES on one, against the base's declaration. THE LISKOV TEST:
               every argument list the base accepts must be accepted here. This row is `links=`.
    SUPERCALL  `super().__init__(device, HostAllocator(self), CPUProgram, arch=)` -- bound against
               the LIVE `Compiled.__init__`. This row is `renderers`.
    CALL       a call of an imported tinygrad callable, bound against its live signature.
    INSTANCE   a member call on a local the file built FROM a live extension class
               (`prog = PythonProgram.__new__(...)`, then `prog.__init__(dev, obj, links)`) -- this
               row is the `gates/ops_python_exec-gen.py` drift.
    ATTR       a read of a member of an imported tinygrad name (`Ops.PARAM`, `dtypes.uint8`); a
               renamed enum member is an `AttributeError` at launch, not a wrong number.
    DECL       a class attribute the port SETS on an extension subclass (`renderers`, `has_local`,
               `compiler`) -- does the base declare the name at all?

WHAT NO ROW ASKS. `AGREE` is a claim about SHAPE and never about MEANING: a `CallInfo`'s fields, an
ordering, "this constructor stores `self.links`", or the value any of it computes are all outside
this module, and `seamsig-gate.py` prints them as `RESIDUAL` with a count rather than pretending.

THE POPULATION IS A WALK. `seam_files` walks the tree for `.py`, parses it, and keeps it when it
NAMES one of the five upstream extension points -- resolved through the LIVE oracle, so it is the
oracle's own inheritance that decides, not a name this file remembers. A bridge added tomorrow is
in the population the day it lands. `tinygrad/` is skipped because it IS the oracle, and the
vendored `test/`+`extra/`+`examples/`+`docs/` trees are skipped because they are the oracle's own
code rather than this port's (`9237b060`, "re-vendor: tinygrad/ and test/ to upstream/master").
"""
from __future__ import annotations

import ast
import importlib
import inspect
import os
import warnings
from dataclasses import dataclass
from pathlib import Path

# THE FIVE UPSTREAM EXTENSION POINTS, and this is a VOCABULARY rather than a population: every
# device, renderer, compiler and allocator in the live tree is a subclass of one of these
# (`tinygrad/device.py`'s "for Compiled Devices" section hangs the whole device layer off
# `Compiled`, and `Program`/`Allocator`/`Renderer`/`Compiler` are what a `Compiled` is built from).
# The module is where each one is DECLARED; `family()` reads the inheritance off the live objects.
ROOTS = (("tinygrad.device", "Compiled"), ("tinygrad.device", "Program"),
         ("tinygrad.device", "Allocator"), ("tinygrad.renderer", "Renderer"),
         ("tinygrad.renderer", "Compiler"))

# THE ORACLE'S OWN TREES. `test/` arrived with the same vendor commit as `tinygrad/`; `extra/` and
# `examples/` are upstream's directories. A `Compiled` subclass in `extra/hcq1/` is dead code the
# ORACLE owns, and holding this port to it would be holding it to a file it never shipped.
VENDORED = ("tinygrad", "test", "extra", "examples", "docs")

# THE INSTRUMENTS, and there is a reason this is a directory vocabulary rather than a hand list of
# files: an instrument's own staleness against the pin is `checks/gatesweep.py`'s question -- its
# gate goes REFUSED when its oracle dies -- and a bridge is not an instrument. MEASURED at this pin,
# six census oracles under `gates/` disagree with the oracle (`x86_isa-oracle` cannot even import:
# upstream deleted `tinygrad.renderer.x86.Register`), and re-reporting them here would bury the one
# row this file exists for under 83 that another instrument already owns.
INSTRUMENTS = ("gates", "checks", "oracles", "shaders", "tools", "spec", "langs", "bin")

TOOLS = ("references", ".venv", "node_modules", "__pycache__", ".jj", ".git", ".agents")

AGREE, DISAGREE, NEW, UNCHECKABLE = "AGREE", "DISAGREE", "NEW", "UNCHECKABLE"
STATES = (AGREE, DISAGREE, NEW, UNCHECKABLE)


@dataclass(frozen=True)
class Row:
    """One claim about the seam: `key` names the site, `state` is what the live oracle says."""

    key: str
    state: str
    detail: str = ""

    def __str__(self) -> str:
        return f"{self.state} {self.key}" + (f" -- {self.detail}" if self.detail else "")


class Oracle:
    """The live declarations, resolved once and memoised. No device is opened, no `bend` is run."""

    def __init__(self) -> None:
        self._mods: dict[str, object] = {}

    def module(self, name: str):
        """`(module, why-not)`. A module that is GONE is a finding; one that raises is a precondition."""
        if name not in self._mods:
            try:
                self._mods[name] = importlib.import_module(name)
            except ModuleNotFoundError as e:
                self._mods[name] = e if e.name == name else _UNIMPORTABLE
            except Exception:
                self._mods[name] = _UNIMPORTABLE
        got = self._mods[name]
        if isinstance(got, ModuleNotFoundError):
            return None, f"no module named {name}"
        return (None, f"{name} did not import") if got is _UNIMPORTABLE else (got, "")

    def attr(self, module: str, name: str):
        mod, why = self.module(module)
        if mod is None:
            return None, why
        if not hasattr(mod, name):
            return None, f"{module} has no {name}"
        return getattr(mod, name), ""


class _Unimportable:
    pass


_UNIMPORTABLE = _Unimportable()


def family() -> tuple[type, ...]:
    """The five live extension roots. A member of the seam is a subclass of one of them."""
    out = Oracle()
    roots = []
    for module, name in ROOTS:
        got, why = out.attr(module, name)
        if got is None:
            raise RuntimeError(f"the seam's own root is gone: {why} -- re-read ROOTS against the oracle")
        roots.append(got)
    return tuple(roots)


def in_family(obj, roots: tuple[type, ...]) -> bool:
    return inspect.isclass(obj) and any(issubclass(obj, r) for r in roots)


# --------------------------------------------------------------------------- discovery

def _parse(path: Path) -> ast.AST | None:
    """The file's AST, or None. A file's own invalid escape sequence is a `SyntaxWarning`, not a row."""
    try:
        with warnings.catch_warnings():
            warnings.simplefilter("ignore")
            return ast.parse(path.read_text(errors="replace"))
    except SyntaxError:
        return None


def _py_files(root: Path) -> list[Path]:
    """Every `.py` under `root` in walk order, minus the tool/scratch trees and the oracle's."""
    found = []
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = sorted(d for d in dirnames if not d.startswith(".") and d not in TOOLS
                             and d not in VENDORED)
        found += [Path(dirpath) / n for n in sorted(filenames) if n.endswith(".py")]
    return found


def _under(path: Path, root: Path, trees: tuple[str, ...]) -> bool:
    rel = path.relative_to(root).parts
    return bool(rel) and rel[0] in trees


def population(root: Path, roots: tuple[type, ...] | None = None) -> tuple[list[Path], list[Path]]:
    """`(shipped bridges, instruments that drive one)` -- both DISCOVERED, neither listed.

    SHIPPED FIRST, and it is the half the tree calls the port: a `.py` that is not under the
    oracle's trees and not under an instrument's, and that NAMES a live extension point. The
    second half is the import graph one step out: an instrument that imports a shipped bridge is
    part of the same seam -- `gates/ops_python_exec-gen.py` drove `BendProgram`'s `__init__` and
    died of it -- and a census oracle that merely names a renderer is NOT, because its staleness
    is already a gate's own verdict.
    """
    roots, oracle = roots or family(), Oracle()
    shipped, instruments = [], []
    for p in _py_files(root):
        tree = _parse(p)
        if tree is None:
            continue
        if _under(p, root, INSTRUMENTS):
            instruments.append((p, tree))
        elif any(in_family(o, roots) for o in _resolved(p.name, tree, oracle)[0].values()):
            shipped.append(p)
    names = {p.stem for p in shipped}
    drivers = [p for p, tree in instruments
               if any(m.split(".")[0] in names for m in _imported_modules(tree))]
    return shipped, drivers


def _imported_modules(tree: ast.AST) -> set[str]:
    """Every module name a file imports, by its own spelling (`ops_bend`, `tinygrad.device`)."""
    out = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.ImportFrom) and node.module:
            out.add(node.module)
        elif isinstance(node, ast.Import):
            out |= {a.name for a in node.names}
    return out


def _imports(tree: ast.AST) -> dict[str, tuple[str, str]]:
    """`local name` -> `(module, upstream name)` for every `from tinygrad... import ...`."""
    out: dict[str, tuple[str, str]] = {}
    for node in ast.walk(tree):
        if isinstance(node, ast.ImportFrom) and node.module and node.module.split(".")[0] == "tinygrad":
            for a in node.names:
                out[a.asname or a.name] = (node.module, a.name)
    return out


def _resolved(rel: str, tree: ast.AST, oracle: Oracle) -> tuple[dict[str, object], list[Row]]:
    """The live object behind every import the file makes, plus the imports that did not resolve.

    A MODULE IS ONE OF THOSE OBJECTS. `from tinygrad.runtime import ops_python as OPY` binds a
    module, and `import tinygrad.device as d` binds another, so both go in the same map and a
    `d.Compiled` read resolves the same way a `Compiled` one does. MEASURED: without the FIRST
    form, `gates/ops_python_exec-gen.py`'s `OPY.PythonProgram.__new__(...)` resolved to nothing, so
    the `prog.__init__(dev, obj, links)` call under it -- the site the second historical drift
    happened at -- produced no row at all.
    """
    obj, bad = {}, []
    for local, (module, name) in sorted(_imports(tree).items()):
        got, why = oracle.attr(module, name)
        if got is not None:
            obj[local] = got
            bad.append(Row(f"import:{rel}:{module}.{name}", AGREE))
            continue
        sub, _ = oracle.module(f"{module}.{name}")       # `from pkg import submodule`
        if sub is not None:
            obj[local] = sub
            bad.append(Row(f"import:{rel}:{module}.{name}", AGREE))
        else:
            bad.append(Row(f"import:{rel}:{module}.{name}", DISAGREE, why))
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            for a in node.names:
                if a.name.split(".")[0] != "tinygrad":
                    continue
                local, module = (a.asname, a.name) if a.asname else (a.name.split(".")[0], a.name.split(".")[0])
                got, why = oracle.module(module)
                if got is None:
                    bad.append(Row(f"import:{rel}:{module}", DISAGREE, why))
                else:
                    obj[local] = got
                    bad.append(Row(f"import:{rel}:{module}", AGREE))
    return obj, bad


# --------------------------------------------------------------------------- signatures

def sig_from_ast(fn: ast.FunctionDef) -> inspect.Signature:
    """The port's DECLARED signature, as a `Signature` the base's can be compared against."""
    a = fn.args
    pos = a.posonlyargs + a.args
    params = []
    defaults = [inspect._empty] * (len(pos) - len(a.defaults)) + list(a.defaults)
    for arg, default in zip(pos, defaults):
        kind = (inspect.Parameter.POSITIONAL_ONLY if arg in a.posonlyargs
                else inspect.Parameter.POSITIONAL_OR_KEYWORD)
        params.append(inspect.Parameter(arg.arg, kind, default=inspect._empty if default is None else None))
    for arg, default in zip(a.kwonlyargs, a.kw_defaults):
        params.append(inspect.Parameter(arg.arg, inspect.Parameter.KEYWORD_ONLY,
                                        default=inspect._empty if default is None else None))
    # ORDER IS `Signature`'s, NOT THE AST's: a `**kwargs` after keyword-only params is a TypeError
    # in CPython too, so the variadic positional has to be inserted before them.
    if a.vararg:
        params.insert(len(pos), inspect.Parameter(a.vararg.arg, inspect.Parameter.VAR_POSITIONAL))
    if a.kwarg:
        params.append(inspect.Parameter(a.kwarg.arg, inspect.Parameter.VAR_KEYWORD))
    return inspect.Signature(params)


def _positional(sig: inspect.Signature) -> list[inspect.Parameter]:
    return [p for p in sig.parameters.values()
            if p.kind in (p.POSITIONAL_ONLY, p.POSITIONAL_OR_KEYWORD)]


def liskov(base: inspect.Signature, port: inspect.Signature) -> str:
    """Why `port` cannot stand where `base` is called -- or `""` when it can.

    ONE-SIDED ON PURPOSE. Upstream is called with what `base` declares, so the override must accept
    ALL of that and may add its own OPTIONAL parameters. A required parameter the base lacks is a
    `TypeError` when upstream calls it; a parameter the base has that the port spells differently is
    the SAME `TypeError` under another name, which is exactly `links=`.
    """
    b, p = _positional(base)[1:], _positional(port)[1:]       # [1:] drops `self`
    for want, got in zip(b, p):
        if want.name != got.name:
            return f"position {b.index(want) + 1} is {want.name!r} upstream, {got.name!r} here"
    if len(p) < len(b):
        return "missing " + ", ".join(x.name for x in b[len(p):])
    for extra in p[len(b):]:
        if extra.default is inspect._empty:
            return f"extra REQUIRED parameter {extra.name!r} that upstream never passes"
    named = set(port.parameters)
    spread = any(q.kind == q.VAR_KEYWORD for q in port.parameters.values())
    for param in base.parameters.values():
        if param.name == "self":
            continue
        if param.kind in (param.VAR_POSITIONAL, param.VAR_KEYWORD):
            if not any(q.kind == param.kind for q in port.parameters.values()):
                return f"upstream passes {param.name!r} ({param.kind.description}) and this does not accept it"
        elif param.name not in named and not spread:
            return f"upstream passes {param.name!r} by keyword and this does not accept it"
    return ""


SPREAD = "SPREAD"


def bind_ast_call(sig: inspect.Signature, call: ast.Call, drop_self: bool = False) -> str:
    """Why the AST call site cannot bind to `sig` -- or `""` when it can.

    A `*`/`**` SPREAD IS NOT A FAILURE, IT IS AN UNKNOWN: the arity is a runtime fact, so it returns
    `SPREAD` and the caller counts it UNCHECKABLE rather than awarding it a green.
    """
    if any(isinstance(a, ast.Starred) for a in call.args) or any(k.arg is None for k in call.keywords):
        return SPREAD
    params = list(sig.parameters.values())
    if drop_self and params and params[0].name in ("self", "cls"):
        sig = sig.replace(parameters=params[1:])
    try:
        sig.bind(*[object()] * len(call.args), **{k.arg: object() for k in call.keywords})
    except TypeError as e:
        return str(e)
    return ""


# --------------------------------------------------------------------------- the rows

def rows(path: Path, root: Path, oracle: Oracle | None = None) -> list[Row]:
    """Every seam row in one file. A `.py` that will not parse contributes one row, not a crash."""
    rel = path.relative_to(root).as_posix()
    tree = _parse(path)
    if tree is None:
        return [Row(f"parse:{rel}", DISAGREE, "does not parse")]
    obj, out = _resolved(rel, tree, oracle or Oracle())
    sites = _sites(tree, obj)
    out += _classes(rel, tree, obj)
    out += _reads(rel, tree, obj)
    out += _calls(rel, tree, obj, sites)
    out += _patches(rel, tree)
    return out


def _patches(rel: str, tree: ast.AST) -> list[Row]:
    """Members ASSIGNED at runtime onto a name this file imported, named and not compared.

    `gates/ops_bend_exec-e2e.py` does `OB.BendRenderer.render = _render` and
    `OB.BendProgram.__init__ = _init`; `gates/ops_python_exec-gen.py` swaps
    `OPY.PythonProgram.__call__` the same way. Each is a seam implementation whose signature the
    oracle will call, and comparing one needs the PORT's own class index rather than the oracle's, so
    a monkeypatch is a named UNCHECKABLE row rather than a silent omission. A LOCAL is not a
    monkeypatch (`prog.uops = ...` assigns an instance's field), which is why only imported names
    count.
    """
    imported = set(_imports(tree)) | {a.asname or a.name.split(".")[0]
                                      for n in ast.walk(tree) if isinstance(n, ast.Import)
                                      for a in n.names}
    # TODO(p3): COMPARE these instead of naming them. `OB.BendProgram.__init__ = _init` replaces a
    # port override with a local function, and the check is the same Liskov test the override row
    # already makes -- it needs a PORT class index (stem -> class -> method, read off the shipped
    # files' AST) so the target and the function on the right-hand side can be resolved. Six sites
    # at this pin, named as UNCHECKABLE instead.
    out = []
    for node in ast.walk(tree):
        if not isinstance(node, ast.Assign):
            continue
        for target in _flatten(node.targets):
            if not isinstance(target, ast.Attribute):
                continue
            root = _root(target)
            if root in imported:
                out.append(Row(f"patched:{rel}:{node.lineno}:{root}.{target.attr}", UNCHECKABLE,
                               "a member assigned at runtime: its signature is not compared here"))
    return out


def _root(expr: ast.expr) -> str:
    """The base name of an attribute chain: `OB.BendPlan.__init__` -> `OB`."""
    while isinstance(expr, ast.Attribute):
        expr = expr.value
    return expr.id if isinstance(expr, ast.Name) else ""


def _flatten(targets) -> list:
    out = []
    for t in targets:
        out += _flatten(t.elts) if isinstance(t, ast.Tuple) else [t]
    return out


def _base_of(expr: ast.expr, obj: dict[str, object]):
    """`(spelling, live object)` for a class base, through a `Generic[...]` subscript.

    THE SUBSCRIPT IS NOT DECORATION: `class BendProgram(Program['BendDevice'])` is a `Subscript`
    in the AST, and a reader that only looks at `Name` bases does not see the file's `Program`
    subclass AT ALL -- which is where `links=` lived.
    """
    while isinstance(expr, ast.Subscript):
        expr = expr.value
    if isinstance(expr, ast.Name) and expr.id in obj:
        return expr.id, obj[expr.id]
    return _member(expr, obj)


def _classes(rel: str, tree: ast.AST, obj: dict[str, object]) -> list[Row]:
    out = []
    for node in ast.walk(tree):
        if not isinstance(node, ast.ClassDef):
            continue
        for base_expr in node.bases:
            got = _base_of(base_expr, obj)
            if got is None:
                continue
            spelling, base = got
            key = f"{rel}:{node.name}"
            if not inspect.isclass(base):
                out.append(Row(f"base:{key}", DISAGREE, f"{spelling} is not a class"))
                continue
            out += _members(key, node, base)
    return out


def _members(key: str, node: ast.ClassDef, base: type) -> list[Row]:
    out = []
    forwards = _forwarded_ctor(node)
    for item in node.body:
        if isinstance(item, (ast.Assign, ast.AnnAssign)):
            out += [_declared(f"{key}.{name}", name, base) for name in _targets(item)]
        if not isinstance(item, (ast.FunctionDef, ast.AsyncFunctionDef)):
            continue
        up = getattr(base, item.name, None)
        if up is None:
            out.append(Row(f"override:{key}.{item.name}", NEW, f"{base.__name__} declares no {item.name}"))
            continue
        if item.name == "__init__" and forwards is not None:
            continue                                    # the SUPERCALL row is this one's contract
        if not callable(up):
            continue
        try:
            why = liskov(inspect.signature(up), sig_from_ast(item))
        except (TypeError, ValueError) as e:
            out.append(Row(f"override:{key}.{item.name}", UNCHECKABLE, f"no signature to compare: {e}"))
            continue
        out.append(Row(f"override:{key}.{item.name}", DISAGREE if why else AGREE, why))
    return out


def _targets(item) -> list[str]:
    if isinstance(item, ast.AnnAssign):
        return [item.target.id] if isinstance(item.target, ast.Name) else []
    return [t.id for t in item.targets if isinstance(t, ast.Name)]


def _declared(key: str, name: str, base: type) -> Row:
    """A class attribute the port sets: does the base declare the name at all?"""
    if hasattr(base, name):
        return Row(f"decl:{key}", AGREE)
    return Row(f"decl:{key}", NEW, f"{base.__name__} declares no {name}")


def _forwarded_ctor(node: ast.ClassDef) -> ast.Call | None:
    """The `super().__init__(...)` call inside this class's `__init__`, if it has one.

    A CONSTRUCTOR THAT FORWARDS IS NOT AN OVERRIDE, IT IS A CALL. `Compiled.__init__` takes five
    arguments and every device in the live tree hands it three or four, because upstream builds a
    device with `cls(device)` -- so the contract that matters is the argument list it FORWARDS, and
    binding answers that exactly. A constructor with no `super()` call IS an override and takes the
    Liskov row, which is where `links=` lives: upstream constructs `Program` subclasses itself.
    """
    for item in node.body:
        if isinstance(item, ast.FunctionDef) and item.name == "__init__":
            for sub in ast.walk(item):
                if isinstance(sub, ast.Call):
                    f = sub.func
                    if (isinstance(f, ast.Attribute) and f.attr == "__init__"
                            and isinstance(f.value, ast.Call) and isinstance(f.value.func, ast.Name)
                            and f.value.func.id == "super"):
                        return sub
    return None


def _sites(tree: ast.AST, obj: dict[str, object]) -> dict[str, type]:
    """Locals the file built FROM a live extension class, mapped to that class.

    BOUND EXACTLY ONCE, OR NOT AT ALL. Enough to read `prog = PythonProgram.__new__(...)` and then
    `prog.__init__(dev, obj, links)`, which is the `gates/ops_python_exec-gen.py` drift and
    invisible to every other row here. MEASURED: a last-assignment-wins map bound `out` in
    `decomp_value-gate.py` to the `UOp` one scope assigned it and then reported `out.append` as a
    missing member of upstream's `UOp` -- four false rows, and the fix is to refuse a name a file
    binds twice.
    """
    binds: dict[str, list[type | None]] = {}
    for node in ast.walk(tree):
        if isinstance(node, ast.Assign) and len(node.targets) == 1 and isinstance(node.targets[0], ast.Name):
            binds.setdefault(node.targets[0].id, []).append(_constructed(node.value, obj))
    return {name: got[0] for name, got in binds.items() if len(got) == 1 and got[0] is not None}


def _constructed(value, obj) -> type | None:
    """The live extension class this expression builds an instance OF, if it is one."""
    if not isinstance(value, ast.Call):
        return None
    f = value.func
    if isinstance(f, ast.Attribute) and f.attr in ("__new__", "__init__"):
        holder = obj.get(f.value.id) if isinstance(f.value, ast.Name) else _member(f.value, obj)
        if isinstance(holder, tuple):
            holder = holder[1]
        return holder if inspect.isclass(holder) else None
    got = _member(f, obj)
    return got[1] if got is not None and inspect.isclass(got[1]) else None


def _member(f: ast.expr, obj):
    """`(name, live object)` when `f` names a member of an imported tinygrad name, else None."""
    if isinstance(f, ast.Name) and f.id in obj:
        return f.id, obj[f.id]
    if not isinstance(f, ast.Attribute) or not isinstance(f.value, ast.Name):
        return None
    holder = obj.get(f.value.id)
    if holder is None:
        return None
    if not hasattr(holder, f.attr):
        return f"{f.value.id}.{f.attr}", _ABSENT
    return f"{f.value.id}.{f.attr}", getattr(holder, f.attr)


class _Absent:
    def __call__(self, *a, **k):
        raise TypeError("absent")


_ABSENT = _Absent()


def _bound(key: str, why: str) -> Row:
    if why == SPREAD:
        return Row(key, UNCHECKABLE, "the call spreads an argument, so its arity is a runtime fact")
    return Row(key, DISAGREE if why else AGREE, why)


def _calls(rel: str, tree: ast.AST, obj, sites: dict[str, type]) -> list[Row]:
    out = []
    for node in ast.walk(tree):
        if not isinstance(node, ast.Call):
            continue
        f = node.func
        if isinstance(f, ast.Attribute) and isinstance(f.value, ast.Name) and f.value.id in sites:
            cls = sites[f.value.id]
            up = getattr(cls, f.attr, None)
            key = f"instance:{rel}:{node.lineno}:{f.value.id}.{f.attr}"
            if up is None:
                out.append(Row(key, DISAGREE, f"{cls.__name__} has no {f.attr}"))
                continue
            out.append(_bound(key, bind_ast_call(inspect.signature(up), node, drop_self=True)))
            continue
        if isinstance(f, ast.Attribute) and f.attr == "__init__" and isinstance(f.value, ast.Call) \
                and isinstance(f.value.func, ast.Name) and f.value.func.id == "super":
            out += _supercall(rel, tree, node, obj)
            continue
        target = _member(f, obj)
        if target is None or not callable(target[1]):
            continue
        name, up = target
        key = f"call:{rel}:{node.lineno}:{name}"
        if up is _ABSENT:
            out.append(Row(key, DISAGREE, "the oracle has no such member"))
            continue
        try:
            out.append(_bound(key, bind_ast_call(inspect.signature(up), node)))
        except (TypeError, ValueError):
            out.append(Row(key, UNCHECKABLE, "the oracle's callable has no signature"))
    return out


def _supercall(rel, tree, call, obj) -> list[Row]:
    for node in ast.walk(tree):
        if not isinstance(node, ast.ClassDef):
            continue
        for item in node.body:
            if isinstance(item, ast.FunctionDef) and any(sub is call for sub in ast.walk(item)):
                for b in node.bases:
                    got = _base_of(b, obj)
                    if got is None:
                        continue
                    base = got[1]
                    key = f"supercall:{rel}:{call.lineno}:{base.__name__}.__init__"
                    up = getattr(base, "__init__", None)
                    if up is None:
                        return [Row(key, DISAGREE, f"{base.__name__} has no __init__")]
                    return [_bound(key, bind_ast_call(inspect.signature(up), call, drop_self=True))]
    return []


def _reads(rel: str, tree: ast.AST, obj) -> list[Row]:
    """Every read of a member of an imported extension name.

    NOT OF A LOCAL FROM `sites`: a `PythonProgram` instance's `uops` is set in `__init__`, so a
    class-level answer says `no uops` about a live attribute. MEASURED, three such rows on
    `gates/ops_python_exec-gen.py` before this restriction.
    """
    called = {id(n.func) for n in ast.walk(tree) if isinstance(n, ast.Call)}
    out = []
    for node in ast.walk(tree):
        if not isinstance(node, ast.Attribute) or id(node) in called:
            continue
        if not isinstance(node.value, ast.Name):
            continue
        holder = obj.get(node.value.id)
        if holder is None:
            continue
        key = f"attr:{rel}:{node.lineno}:{node.value.id}.{node.attr}"
        out.append(Row(key, AGREE) if hasattr(holder, node.attr)
                   else Row(key, DISAGREE, f"{getattr(holder, '__name__', type(holder).__name__)} has no {node.attr}"))
    return out


def census(root: Path) -> tuple[list[Row], list[Path], list[Path]]:
    """Every row over the discovered population, and the two halves of the population."""
    shipped, drivers = population(root)
    out, oracle = [], Oracle()
    for path in shipped + drivers:
        try:
            out += rows(path, root, oracle)
        except Exception as e:                        # a row that raised is a row that did not answer
            out.append(Row(f"rows:{path.relative_to(root).as_posix()}", UNCHECKABLE, f"{type(e).__name__}: {e}"))
    return out, shipped, drivers


def counts(rs: list[Row]) -> dict[str, int]:
    return {s: sum(1 for r in rs if r.state == s) for s in STATES}
