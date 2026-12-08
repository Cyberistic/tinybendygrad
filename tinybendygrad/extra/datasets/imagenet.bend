#   `{"0": ["0", "0"], ...}` (`fake_imagenet_from_mnist.py:26`), and the reader
import Base
import ./__init__.bend as D
import ../../../tools/sz.bend as SZ

type Load<a, -A: Kind(a)> is Kind(a):
  Has{value: A}
  Lacks{why: D.Refused}

def ans.has(fs: List<&2, String>) -> Load<&2, List<&2, String>>: Has{fs}

def ans.lacks(why: String) -> Load<&2, List<&2, String>>: Lacks{D.refuse(why)}

def cats.has(m: Map<&2, U32>) -> Load<&2, Map<&2, U32>>: Has{m}

def cats.lacks(why: String) -> Load<&2, Map<&2, U32>>: Lacks{D.refuse(why)}

# READING A FILE

def read.pick(r: Result<&1, &1, U32 & String, String>) -> Maybe<&2, String>:
  match r:
    case Done{value}: Some{value}
    case Fail{error}: None{}

def read.close(m: File & Result<&1, &1, U32 & String, String>) -> IO(Maybe<&2, String>):
  (f, r) = m
  do IO<Maybe<&2, String>>:
    u : Unit <- File.close(f)
    IO.pure(Maybe<&2, String>, read.pick(r))

def read.body(f: File) -> IO(Maybe<&2, String>):
  do IO<Maybe<&2, String>>:
    m : File & Result<&1, &1, U32 & String, String> <- File.read(f, 2147483647)
    read.close(m)

def read.go(f: Result<&1, &1, U32 & String, File>) -> IO(Maybe<&2, String>):
  match f:
    case Done{value}: read.body(value)
    case Fail{error}: IO.pure(Maybe<&2, String>, None{})

def read.text(path: String) -> IO(Maybe<&2, String>):
  do IO<Maybe<&2, String>>:
    f : Result<&1, &1, U32 & String, File> <- File.open(path, "r")
    read.go(f)

def hidden(n: String) -> Bool:
  String.starts_with(n, ".")

# the names of one directory that glob's `*` matches, each joined to `d`.
def names.keep(hid: Bool, d: String, n: String, acc: List<&2, String>) -> List<&2, String>:
  match hid:
    case True{}: acc
    case False{}: List.append(&2, String, acc, [d ++ "/" ++ n])

def names.put(names: List<&1, String>, +d: String, acc: List<&2, String>) -> List<&2, String>:
  match names:
    case Nil{}: acc
    case +n <> t: names.put(t, d, names.keep(hidden(n), d, n, acc))

def names.vis(hid: Bool, n: String, acc: List<&2, String>) -> List<&2, String>:
  match hid:
    case True{}: acc
    case False{}: List.append(&2, String, acc, [n])

def names.vis.put(names: List<&1, String>, acc: List<&2, String>) -> List<&2, String>:
  match names:
    case Nil{}: acc
    case +n <> t: names.vis.put(t, names.vis(hidden(n), n, acc))

# the entries of one class directory
def expand.list(+d2: String, acc: List<&2, String>) -> IO(List<&2, String>):
  do IO<List<&2, String>>:
    names : List<String> <- SZ.Sz.read_dir(d2)
    IO.pure(List<&2, String>, names.put(names, d2, acc))

def expand.dir(isd: U32, d1: String, n: String, acc: List<&2, String>) -> IO(List<&2, String>):
  match isd:
    case 0: IO.pure(List<&2, String>, acc)
    case _: expand.list(d1 ++ "/" ++ n, acc)

def expand.one(names: List<&2, String>, +d1: String, acc: List<&2, String>) -> IO(List<&2, String>):
  match names:
    case Nil{}: IO.pure(List<&2, String>, acc)
    case +n <> t:
      do IO<List<&2, String>>:
        isd : U32 <- SZ.Sz.is_dir(d1 ++ "/" ++ n)
        a2 : List<&2, String> <- expand.dir(isd, d1, n, acc)
        expand.one(t, d1, a2)

def empty(fs: List<&2, String>) -> Bool:
  List.is_empty(&2, String, fs)

def split.files.empty(isempty: Bool, out: List<&2, String>, d1: String, at: String, what: String) -> IO(Load<&2, List<&2, String>>):
  match isempty:
    case True{}: IO.pure(Load<&2, List<&2, String>>, ans.lacks(at ++ ": No " ++ what ++ " files in " ++ d1 ++ "/*/*"))
    case False{}: IO.pure(Load<&2, List<&2, String>>, ans.has(List.sort(~String, ~String.is_lt, out)))

def split.files.done(+out: List<&2, String>, d1: String, at: String, what: String) -> IO(Load<&2, List<&2, String>>):
  split.files.empty(empty(out), out, d1, at, what)

def split.files.go(+d1: String, at: String, what: String) -> IO(Load<&2, List<&2, String>>):
  do IO<Load<&2, List<&2, String>>>:
    names : List<String> <- SZ.Sz.read_dir(d1)
    out : List<&2, String> <- expand.one(names.vis.put(names, Nil{}), d1, Nil{})
    split.files.done(out, d1, at, what)

def split.files.pick(isd: U32, +d1: String, at: String, what: String) -> IO(Load<&2, List<&2, String>>):
  match isd:
    case 0: IO.pure(Load<&2, List<&2, String>>, ans.lacks(at ++ ": " ++ d1 ++ " is not a directory"))
    case _: split.files.go(d1, at, what)

def split.files(root: String, split: String, at: String, what: String) -> IO(Load<&2, List<&2, String>>):
  +d1 : String = root ++ "/" ++ split
  do IO<Load<&2, List<&2, String>>>:
    isd : U32 <- SZ.Sz.is_dir(d1)
    split.files.pick(isd, d1, at, what)


type Entry is Data:
  Entry{name: String, index: U32}

type St is Data:
  Want{tok: Char, next: St}
  SOpen{}
  SNameQ{index: U32}
  SScalar{index: U32, name: String}
  SSep{}
  SKStr{acc: List<&2, Char>}
  SNStr{acc: List<&2, Char>, index: U32}
  SSStr{acc: List<&2, Char>, index: U32, name: String}
  SNum{acc: List<&2, Char>, index: U32, name: String}
  SNumEnd{acc: List<&2, Char>, index: U32, name: String}
  SClose{index: U32, name: String}
  SDone{}
  SFail{why: String}

# the entry is complete: (name, index)
def ci.entry(index: U32, name: String, es: List<&2, Entry>) -> (St & List<&2, Entry>):
  (SSep{}, List.append(&2, Entry, es, [Entry{name, index}]))

def ci.key.done.pick(idx: Maybe<&2, U32>, es: List<&2, Entry>) -> (St & List<&2, Entry>):
  match idx:
    case Some{index}: (Want{':', Want{'[', SNameQ{index}}}, es)
    case None{}: (SFail{"a class index key is not a number"}, es)

def ci.key.done(acc: List<&2, Char>, es: List<&2, Entry>) -> (St & List<&2, Entry>):
  ci.key.done.pick(U32.read(String.from_list(acc)), es)

# in the key string: the key is the class index
def ci.kstr(acc: List<&2, Char>, es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  match c:
    case '"': ci.key.done(acc, es)
    case '\\': (SFail{"a backslash in a class index key"}, es)
    case _: (SKStr{List.append(&2, Char, acc, [c])}, es)

# in the name string: the name is the wnid
def ci.nstr(acc: List<&2, Char>, index: U32, es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  match c:
    case '"': (Want{',', SScalar{index, String.from_list(acc)}}, es)
    case '\\': (SFail{"a backslash in a class name"}, es)
    case _: (SNStr{List.append(&2, Char, acc, [c]), index}, es)

# in a string second element
def ci.sstr(acc: List<&2, Char>, index: U32, name: String, es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  match c:
    case '"': (SClose{index, name}, es)
    case '\\': (SFail{"a backslash in a class value"}, es)
    case _: (SSStr{List.append(&2, Char, acc, [c]), index, name}, es)

def ci.close(index: U32, name: String, es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  match c:
    case ']': ci.entry(index, name, es)
    case _: (SFail{"expected ']'"}, es)

def ci.numchar.pick(isdigit: Bool, c: Char) -> Bool:
  # the characters a JSON number may hold
  match isdigit:
    case True{}: True{}
    case False{}:
      match c:
        case '.': True{}
        case 'e': True{}
        case 'E': True{}
        case '+': True{}
        case '-': True{}
        case _: False{}

def ci.numchar(+c: Char) -> Bool:
  ci.numchar.pick(Char.is_digit(c), c)

def ci.num.done.pick(num: Maybe<&2, U32>, index: U32, name: String, es: List<&2, Entry>) -> (St & List<&2, Entry>):
  match num:
    case Some{value}: ci.entry(index, name, es)
    case None{}: (SFail{"the second element of a class value is not a number"}, es)

def ci.num.done(acc: List<&2, Char>, index: U32, name: String, es: List<&2, Entry>) -> (St & List<&2, Entry>):
  ci.num.done.pick(U32.read(String.from_list(acc)), index, name, es)

def ci.numend.pick(isws: Bool, acc: List<&2, Char>, index: U32, name: String, es: List<&2, Entry>, c: Char) -> (St & List<&2, Entry>):
  match isws:
    case True{}: (SNumEnd{acc, index, name}, es)
    case False{}:
      match c:
        case ']': ci.num.done(acc, index, name, es)
        case _: (SFail{"expected ']'"}, es)

def ci.numend(acc: List<&2, Char>, index: U32, name: String, es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  ci.numend.pick(Char.is_space(c), acc, index, name, es, c)

# in a number second element
def ci.num.pick(isnum: Bool, acc: List<&2, Char>, index: U32, name: String, es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  match isnum:
    case True{}: (SNum{List.append(&2, Char, acc, [c]), index, name}, es)
    case False{}:
      match c:
        case ']': ci.num.done(acc, index, name, es)
        case _: ci.numend(acc, index, name, es, c)

def ci.num(acc: List<&2, Char>, index: U32, name: String, es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  ci.num.pick(ci.numchar(c), acc, index, name, es, c)

# the second element of a value: a string or a number
def ci.scalar.num.pick(isdigit: Bool, c: Char, index: U32, name: String, es: List<&2, Entry>) -> (St & List<&2, Entry>):
  match isdigit:
    case True{}: (SNum{[c], index, name}, es)
    case False{}: (SFail{"a class value is not [name, number]"}, es)

def ci.scalar.num(+c: Char, index: U32, name: String, es: List<&2, Entry>) -> (St & List<&2, Entry>):
  ci.scalar.num.pick(Char.is_digit(c), c, index, name, es)

def ci.scalar.pick(isws: Bool, index: U32, name: String, es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  match isws:
    case True{}: (SScalar{index, name}, es)
    case False{}:
      match c:
        case '"': (SSStr{Nil{}, index, name}, es)
        case '-': (SNum{['-'], index, name}, es)
        case _: ci.scalar.num(c, index, name, es)

def ci.scalar(index: U32, name: String, es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  ci.scalar.pick(Char.is_space(c), index, name, es, c)

# after an entry: the next key's quote, or the end of the object
def ci.sep.pick(isws: Bool, es: List<&2, Entry>, c: Char) -> (St & List<&2, Entry>):
  match isws:
    case True{}: (SSep{}, es)
    case False{}:
      match c:
        case ',': (Want{'"', SKStr{Nil{}}}, es)
        case '}': (SDone{}, es)
        case _: (SFail{"expected ',' or '}'"}, es)

def ci.sep(es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  ci.sep.pick(Char.is_space(c), es, c)

# just after '{': the first key's quote, or the end of an empty object
def ci.open.pick(isws: Bool, es: List<&2, Entry>, c: Char) -> (St & List<&2, Entry>):
  match isws:
    case True{}: (SOpen{}, es)
    case False{}:
      match c:
        case '"': (SKStr{Nil{}}, es)
        case '}': (SDone{}, es)
        case _: (SFail{"expected a key or '}'"}, es)

def ci.open(es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  ci.open.pick(Char.is_space(c), es, c)

# the name's quote
def ci.nameq.pick(isws: Bool, index: U32, es: List<&2, Entry>, c: Char) -> (St & List<&2, Entry>):
  match isws:
    case True{}: (SNameQ{index}, es)
    case False{}:
      match c:
        case '"': (SNStr{Nil{}, index}, es)
        case _: (SFail{"expected the class name"}, es)

def ci.nameq(index: U32, es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  ci.nameq.pick(Char.is_space(c), index, es, c)

# one more character, and then the state that follows it
def ci.want.hit.pick(ishit: Bool, tok: Char, next: St, es: List<&2, Entry>) -> (St & List<&2, Entry>):
  match ishit:
    case True{}: (next, es)
    case False{}: (SFail{"expected " ++ Char.show(tok)}, es)

def ci.want.hit(c: Char, +tok: Char, next: St, es: List<&2, Entry>) -> (St & List<&2, Entry>):
  ci.want.hit.pick(Char.is_eq(c, tok), tok, next, es)

def ci.want.pick(isws: Bool, +tok: Char, next: St, es: List<&2, Entry>, c: Char) -> (St & List<&2, Entry>):
  match isws:
    case True{}: (Want{tok, next}, es)
    case False{}: ci.want.hit(c, tok, next, es)

def ci.want(+tok: Char, next: St, es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  ci.want.pick(Char.is_space(c), tok, next, es, c)

# one character, one step
def ci.step(s: St, es: List<&2, Entry>, +c: Char) -> (St & List<&2, Entry>):
  match s:
    case Want{+tok, next}: ci.want(tok, next, es, c)
    case SOpen{}: ci.open(es, c)
    case SNameQ{index}: ci.nameq(index, es, c)
    case SScalar{index, name}: ci.scalar(index, name, es, c)
    case SSep{}: ci.sep(es, c)
    case SKStr{acc}: ci.kstr(acc, es, c)
    case SNStr{acc, index}: ci.nstr(acc, index, es, c)
    case SSStr{acc, index, name}: ci.sstr(acc, index, name, es, c)
    case SNum{acc, index, name}: ci.num(acc, index, name, es, c)
    case SNumEnd{acc, index, name}: ci.numend(acc, index, name, es, c)
    case SClose{index, name}: ci.close(index, name, es, c)
    case SDone{}: (s, es)
    case SFail{why}: (s, es)

def ci.step2(m: (St & List<&2, Entry>), +c: Char) -> (St & List<&2, Entry>):
  (s, es) = m
  ci.step(s, es, c)

# The machine. One character per step; the list shrinks, so it terminates.
def ci.go(bs: List<&2, Char>, m: (St & List<&2, Entry>)) -> (St & List<&2, Entry>):
  match bs:
    case Nil{}: m
    case +c <> r: ci.go(r, ci.step2(m, c))

# the whole file
def ci.read(txt: String) -> (St & List<&2, Entry>):
  ci.go(String.to_list(txt), (Want{'{', SOpen{}}, Nil{}))

# the entries as the map upstream builds: {wnid: index}
def ci.map.go(es: List<&2, Entry>, m: Map<&2, U32>) -> Map<&2, U32>:
  match es:
    case Nil{}: m
    case Entry{name, index} <> t: ci.map.go(t, Map.set(&2, U32, m, name, index))

def ci.map(es: List<&2, Entry>) -> Map<&2, U32>:
  ci.map.go(es, Map.new(&2, U32))

# THE THREE DEFS

def cats.pick2(st: St, es: List<&2, Entry>, path: String) -> IO(Load<&2, Map<&2, U32>>):
  match st:
    case SDone{}: IO.pure(Load<&2, Map<&2, U32>>, cats.has(ci.map(es)))
    case SFail{why}: IO.pure(Load<&2, Map<&2, U32>>, cats.lacks("extra/datasets/imagenet.py:9 get_imagenet_categories: " ++ path ++ ": " ++ why))
    case _: IO.pure(Load<&2, Map<&2, U32>>, cats.lacks("extra/datasets/imagenet.py:9 get_imagenet_categories: " ++ path ++ ": the class index did not close"))

def cats.go.pick(m: (St & List<&2, Entry>), path: String) -> IO(Load<&2, Map<&2, U32>>):
  (st, es) = m
  do IO<Load<&2, Map<&2, U32>>>:
    cats.pick2(st, es, path)

def cats.go(txt: String, path: String) -> IO(Load<&2, Map<&2, U32>>):
  cats.go.pick(ci.read(txt), path)

def cats.pick(txt: Maybe<&2, String>, path: String) -> IO(Load<&2, Map<&2, U32>>):
  match txt:
    case None{}: IO.pure(Load<&2, Map<&2, U32>>, cats.lacks("extra/datasets/imagenet.py:9 get_imagenet_categories: no " ++ path))
    case Some{value}: cats.go(value, path)

# upstream: `def get_imagenet_categories()` -> `{wnid: int}` over 1000 classes
def get_imagenet_categories(root: String) -> IO(Load<&2, Map<&2, U32>>):
  do IO<Load<&2, Map<&2, U32>>>:
    +path : String = root ++ "/imagenet_class_index.json"
    txt : Maybe<&2, String> <- read.text(path)
    cats.pick(txt, path)

# upstream: `@diskcache def get_train_files()` -> `list[str]` from `<BASEDIR>/train/*/*`
def get_train_files(root: String) -> IO(Load<&2, List<&2, String>>):
  split.files(root, "train", "extra/datasets/imagenet.py:28 get_train_files", "training")

# upstream: `@functools.cache def get_val_files()` -> `list[str]` from `<BASEDIR>/val/*/*`
def get_val_files(root: String) -> IO(Load<&2, List<&2, String>>):
  split.files(root, "val", "extra/datasets/imagenet.py:33 get_val_files", "validation")
