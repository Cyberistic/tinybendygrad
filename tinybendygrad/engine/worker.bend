# worker.bend -- tinygrad/engine/worker.py:55. The worker PROCESS POOL: a generic pool of
import Base

def w_n(xs: List<&2, U32>) -> U32:
  U32.from_nat(List.length(&2, U32, xs))

def w_na(xs: List<&2, Arg>) -> U32:
  U32.from_nat(List.length(&2, Arg, xs))

def has_pool(pool: Maybe<&2, Pool>) -> Bool:
  match pool:
    case Some{p}: True{}
    case _: False{}

def eq_mstr.go(l: Maybe<&2, String>, r: Maybe<&2, String>) -> Bool:
  match l r:
    case Some{a} Some{b}: String.eq(a, b)
    case None{} None{}: True{}
    case None{} Some{b}: False{}
    case Some{a} None{}: False{}

def eq_mstr(l: Maybe<&2, String>, r: Maybe<&2, String>) -> Bool:
  eq_mstr.go(l, r)

type Arg is Data:
  AU32{v: U32}
  AStr{s: String}

type Task is Data:
  Task{tag: U32, name: String, args: List<&2, Arg>}

def Task.tag(x: Task) -> U32:
  match x:
    case Task{tag, name, args}: tag

def Task.name(x: Task) -> String:
  match x:
    case Task{tag, name, args}: name

def Task.args(x: Task) -> List<&2, Arg>:
  match x:
    case Task{tag, name, args}: args

def Task.nargs(x: Task) -> U32:
  w_na(Task.args(x))

def sch_one(+t: Task) -> String:
  String.concat([U32.show(Task.tag(t)), ":", Task.name(t), "/", U32.show(Task.nargs(t))])

def sch_puts(xs: List<&2, Task>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +h <> t: sch_puts(t, List.append(&2, String, acc, [sch_one(h)]))

type Pool is Data:
  Pool{id: U32, procs: U32, init_tag: U32, init_name: String, maxtasks: U32}

def Pool.of(id: U32, procs: U32, init_tag: U32, init_name: String, maxtasks: U32) -> Pool:
  Pool{id, procs, init_tag, init_name, maxtasks}

# worker.py:47's `getenv("BEAM_MAX_TASKS_PER_CHILD", 16)`. Measured CPython: with the
def maxtasks_default() -> U32:
  16

def pool_init_name() -> String:
  "_init_worker"

# worker.py:8-10 -- `_init_worker`: `Context(ALLOW_DEVICE_USAGE=0, VIZ=0,
type WFlags is Data:
  WFlags{allow_device_usage: U32, viz: U32, track_match_stats: U32, sigint_ignored: Bool}

def WFlags.of(allow: U32, viz: U32, track: U32, sig: Bool) -> WFlags:
  WFlags{allow, viz, track, sig}

def WFlags.viz(x: WFlags) -> U32:
  match x:
    case WFlags{allow_device_usage, viz, track_match_stats, sigint_ignored}: viz

def init_worker() -> WFlags:
  WFlags.of(0, 0, 0, True{})

# worker.py:10 -- the sigint handler, as a value. Measured CPython:
def spawnv_env_copied() -> Bool:
  True{}

# worker.py:30-33 -- `_spawnv_passfds`: `(p:=subprocess.Popen(args, executable=path,
def spawnv_returncode() -> U32:
  0

# worker.py:35-40 -- `_WorkerProcess(SpawnProcess)` with a `_Popen` that wraps
type Ctx is Data:
  Ctx{process_tag: U32, pool_tag: U32}

# worker.py:14 -- `_spawn_lock, _missing = threading.Lock(), object()`. `_missing` IS
def has_str(m: Maybe<&2, String>) -> Bool:
  match m:
    case Some{s}: True{}
    case _: False{}

# worker.py:15-27 -- `_without_main`, in full. `main` is a module OBJECT in Python;
def missing_is_none(m: Maybe<&2, String>) -> Bool:
  Bool.not(has_str(m))

type Mod is Data:
  Mod{nm: String, file: Maybe<&2, String>, spec: Maybe<&2, String>}

def Mod.nm(x: Mod) -> String:
  match x:
    case Mod{nm, file, spec}: nm

def Mod.file(x: Mod) -> Maybe<&2, String>:
  match x:
    case Mod{nm, file, spec}: file

def Mod.spec(x: Mod) -> Maybe<&2, String>:
  match x:
    case Mod{nm, file, spec}: spec

def mod_cleared(+x: Mod) -> Mod:
  Mod{Mod.nm(x), None{}, None{}}

def mod_restore(+saved: Maybe<&2, String>, now: Maybe<&2, String>) -> Maybe<&2, String>:
  Bool.pick(Maybe<&2, String>, missing_is_none(saved), now, saved)

def main_is_none(has_main: Bool) -> Bool:
  has_main

# worker.py:43-50 -- `get_worker_pool`. TWO guards, and both answer `None{}`; the
def pool_refused(is_daemon: Bool, parallel: U32) -> Bool:
  Bool.or(is_daemon, U32.is_zero(parallel))

def pool_new(id: U32, parallel: U32, maxtasks: U32) -> Maybe<&2, Pool>:
  Some{Pool.of(id, parallel, 0, pool_init_name(), maxtasks)}

# `if worker_pool is None: worker_pool = _WorkerContext().Pool(...)` -- the memo
def pool_make(+pool: Maybe<&2, Pool>, id: U32, +parallel: U32, maxtasks: U32) -> Maybe<&2, Pool>:
  Bool.pick(Maybe<&2, Pool>, has_pool(pool), pool, pool_new(id, parallel, maxtasks))

# worker.py:49 -- `@atexit.register def close_pool(pool=worker_pool): pool.close()`.
def close_pool(pool: Maybe<&2, Pool>) -> Bool:
  has_pool(pool)

# worker.py:52-55 -- `terminate_worker_pool`: `if worker_pool is not None:
def terminated(pool: Maybe<&2, Pool>) -> Bool:
  has_pool(pool)

def terminate_worker_pool(pool: Maybe<&2, Pool>) -> Maybe<&2, Pool>:
  None{}

def mclear_str.go(m: Maybe<&2, String>) -> String:
  match m:
    case Some{s}: s
    case _: "None"

def mclear_str.at(present: Bool, +m: Maybe<&2, String>) -> String:
  Bool.pick(String, present, mclear_str.go(m), "None")

def m_clear_str(+m: Maybe<&2, String>) -> String:
  mclear_str.at(has_str(m), m)

def fs(x: Mod) -> String:
  m_clear_str(Mod.file(x))

def fsp(x: Mod) -> String:
  m_clear_str(Mod.spec(x))

