#!/usr/bin/env python3
"""pinroot.py -- THE PINNED `tinygrad/`, materialized from git at run time.

    from pinroot import pinned_tinygrad
    sys.path.insert(0, str(pinned_tinygrad()))
    from tinygrad.schedule import CallifyCtx          # the PIN's tree, not HEAD's

WHY THIS EXISTS. `AGENTS.md`: `ad117c928` is THIS PROJECT'S OWN re-vendor and the pin the port
targets is `ad117c928^`. That commit DELETED `tinygrad/schedule/` and moved its contents to
`tinygrad/codegen/` with different names -- `CallifyCtx`/`collect_stores`/`is_store_after` gone,
`pm_post_sched_cache` gone, `BufferizeOpts` renamed `StageOpts`, `UOp.rtag` gone -- so an oracle
written against the pin CANNOT run against HEAD's working tree, and it refuses at its own import
line. MEASURED, the symbol census over the two trees:

    symbol                   pin(ad117c928^)  HEAD(vendored)
    CallifyCtx / collect_stores          1                 0
    pm_post_sched_cache                  2                 0
    pm_add_param_range_tags              1                 0
    BufferizeOpts                        1                 0   (HEAD: StageOpts)
    UOp.rtag                             1                 0

The port mirrors the PIN (`tinybendygrad/codegen/__init__.bend` HAS `CallifyCtx`,
`is_store_after`, `collect_stores`, `canonicalize_alloc`), so a gate that compared the port
against HEAD would be comparing it against a tree it does not port -- and the diff would be
pin drift wearing the name of a parity defect.

WHY NOT `references/tinygrad-latest`. That checkout is ALSO past the pin: `VERSION = 24` in
both, but it has no `UOp.tag`/`rtag` and no `pm_add_param_range_tags`, so the `rng_graph_census`
and `gkg` fixtures cannot run there either (MEASURED). The pin is only in git history, and
`renderkit.py` already knows how to reach git from a `jj workspace add` checkout
(`git_dir()`: a `.jj/repo` FILE holds the shared repo, whose `store/git_target` names the git
directory). This module REUSES that lookup -- a second copy of the jj shape is a second thing
to break.

THE EXTRACTION IS ONE `git archive` of ONE commit, `tinygrad` only, into a temp directory, and
it is `atexit`-cleaned. A failed extraction RAISES: a gate that cannot get the pinned tree must
not silently measure the live one, because a red gate and a gate measuring the wrong tree look
the same to a reader.
"""
import atexit
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
PIN = "ad117c928^"

if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))
from renderkit import git_dir                                              # noqa: E402


def pinned_tinygrad() -> Path:
    """A directory holding the PIN's `tinygrad/`. Raises if it cannot be extracted."""
    d = Path(tempfile.mkdtemp(prefix="pin-tg-"))
    atexit.register(shutil.rmtree, d, True)
    git = git_dir()
    a = subprocess.run(["git"] + (["--git-dir", str(git)] if git else [])
                       + ["archive", PIN, "tinygrad"], cwd=str(ROOT), capture_output=True)
    if a.returncode != 0:
        raise RuntimeError(f"git archive {PIN} tinygrad failed: "
                           f"{a.stderr.decode(errors='replace')[:200]}")
    t = subprocess.run(["tar", "-x", "-C", str(d)], input=a.stdout, capture_output=True)
    if t.returncode != 0:
        raise RuntimeError(f"tar failed: {t.stderr.decode(errors='replace')[:200]}")
    return d
