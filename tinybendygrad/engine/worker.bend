# worker.bend -- tinygrad/engine/worker.py:55. The worker PROCESS POOL: a generic pool of
import Base

def w_na(xs: List<&2, Arg>) -> U32:
  U32.from_nat(List.length(&2, Arg, xs))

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

# worker.py:47's `getenv("BEAM_MAX_TASKS_PER_CHILD", 16)`. Measured CPython: with the
# worker.py:8-10 -- `_init_worker`: `Context(ALLOW_DEVICE_USAGE=0, VIZ=0,
type WFlags is Data:
  WFlags{allow_device_usage: U32, viz: U32, track_match_stats: U32, sigint_ignored: Bool}

# worker.py:10 -- the sigint handler, as a value. Measured CPython:
# worker.py:30-33 -- `_spawnv_passfds`: `(p:=subprocess.Popen(args, executable=path,
# worker.py:35-40 -- `_WorkerProcess(SpawnProcess)` with a `_Popen` that wraps
type Ctx is Data:
  Ctx{process_tag: U32, pool_tag: U32}

# worker.py:14 -- `_spawn_lock, _missing = threading.Lock(), object()`. `_missing` IS
def has_str(m: Maybe<&2, String>) -> Bool:
  match m:
    case Some{s}: True{}
    case _: False{}

# worker.py:15-27 -- `_without_main`, in full. `main` is a module OBJECT in Python;
type Mod is Data:
  Mod{nm: String, file: Maybe<&2, String>, spec: Maybe<&2, String>}

def Mod.file(x: Mod) -> Maybe<&2, String>:
  match x:
    case Mod{nm, file, spec}: file

# worker.py:43-50 -- `get_worker_pool`. TWO guards, and both answer `None{}`; the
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
