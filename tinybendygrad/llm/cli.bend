# TODO(p3) tokenizer.py:4  class SimpleTokenizer  -- BLOCKED, a LANGUAGE-CAPABILITY gap and not an

import Base
import ./gguf.bend as G

# cli.py:13-16 -- the preset is a behaviour class, not a name. Upstream normalises `qwen35`/`qwen35moe`

def Preset.llama() -> U32: 0        # llama3, llama-v3, llama-bpe, gpt-4o -- the default branch
def Preset.olmo() -> U32: 1
def Preset.kimi_k2() -> U32: 2
def Preset.qwen2() -> U32: 3        # qwen2, qwen35, qwen35moe
def Preset.glm4() -> U32: 4
def Preset.tekken() -> U32: 5

def Preset.of(+s: String) -> Maybe<&1, U32>:
  match s:
    case "llama3": Some{0}
    case "llama-v3": Some{0}
    case "llama-bpe": Some{0}
    case "gpt-4o": Some{0}
    case "olmo": Some{1}
    case "kimi-k2": Some{2}
    case "qwen2": Some{3}
    case "qwen35": Some{3}
    case "qwen35moe": Some{3}
    case "glm4": Some{4}
    case "tekken": Some{5}
    case _: None{}

# cli.py:109-117 -- `role`. `Maybe` for the same reason: tekken RAISES for a role it does not have

def Template.role(+preset: U32, +role: String) -> Maybe<&1, String>:
  match preset:
    case 1: Some{String.concat(["<|", role, "|>\n"])}                                  # olmo
    case 2: Some{String.concat(["<|im_", role, "|>", role, "<|im_middle|>"])}           # kimi-k2
    case 3: Some{String.concat(["<|im_start|>", role, "\n"])}                           # qwen2
    case 4: Some{String.concat(["<|", role, "|>"])}                                     # glm4
    case 5: Bool.pick(Maybe<&1, String>, String.eq(role, "user"), Some{"[INST]"},
             Bool.pick(Maybe<&1, String>, String.eq(role, "assistant"), Some{""}, None{}))   # tekken
    case _: Some{String.concat(["<|start_header_id|>", role, "<|end_header_id|>\n\n"])}  # default

# cli.py:119-125 -- `end_turn`. `+eos` is the tokenizer's end-of-sequence token DECODED, which is the

def Template.end_turn(+preset: U32, +eos: String) -> String:
  match preset:
    case 1: "\n"                                                     # olmo
    case 2: eos                                                      # kimi-k2
    case 3: String.concat([eos, "\n"])                               # qwen2
    case 4: ""                                                       # glm4
    case 5: "[/INST]"                                                # tekken
    case _: eos                                                      # default

# cli.py:77,82 -- `decode` AND `is_end`, THE CHEAP HALF OF `SimpleTokenizer`.

type Tok is Data:
  Tok{tid: U32, bytes: List<&2, U32>}

def Tok.find(+vocab: List<&2, Tok>, +tid: U32) -> Maybe<&1, Tok>:
  match vocab:
    case Nil{}: None{}
    case h <> t:
      match h:
        case Tok{k, bytes}:
          Bool.pick(Maybe<&1, Tok>, U32.is_eq(k, tid), Some{Tok{k, bytes}}, Tok.find(t, tid))

def Tokenizer.loop(+rest: List<&2, U32>, m: Maybe<&1, Tok>, +vocab: List<&2, Tok>,
  acc: List<&2, U32>) -> Maybe<&1, List<&2, U32>>:
  match rest:
    case Nil{}:
      match m:
        case None{}: None{}
        case Some{tok}:
          match tok:
            case Tok{tid, bytes}: Some{List.concat(&2, U32, [acc, bytes])}
    case h <> t:
      match m:
        case None{}: None{}
        case Some{tok}:
          match tok:
            case Tok{tid, bytes}:
              Tokenizer.loop(t, Tok.find(vocab, h), vocab, List.concat(&2, U32, [acc, bytes]))

def Tokenizer.decode.start(+vocab: List<&2, Tok>, +ids: List<&2, U32>) -> Maybe<&1, List<&2, U32>>:
  match ids:
    case Nil{}: Some{Nil{}}
    case h <> t: Tokenizer.loop(t, Tok.find(vocab, h), vocab, Nil{})

def Tokenizer.decode(+vocab: List<&2, Tok>, +ids: List<&2, U32>) -> Maybe<&1, String>:
  Maybe.map(&1, List<&2, U32>, String, b => G.utf8.of(b), Tokenizer.decode.start(vocab, ids))

#: cli.py:82 -- `token_id in (self.eos_id, self.eot_id, self.eom_id)`. Upstream carries three `int|None`;
def Tokenizer.is_end(+ends: List<&2, U32>, +tid: U32) -> Bool:
  match ends:
    case Nil{}: False{}
    case h <> t: Bool.or(U32.is_eq(h, tid), Tokenizer.is_end(t, tid))

# cli.py:126-141 -- `render`. the map-then-FOLD shape, because the direct shape is not expressible.

type Content is Data:
  CText{text: String}          # isinstance(content, str)
  CParts{text: String}         # list of {type: text} parts, already joined
  CEmpty{}                     # content is None or absent
  CBad{what: String}           # a non-text part, or a content type upstream refuses

type Msg is Data:
  Msg{role: String, content: Content}

type RMsg is Data:
  RMsg{ok: Bool, role: String, content: String}

def Template.ok(m: Maybe<&1, String>) -> Bool:
  match m:
    case None{}: False{}
    case Some{s}: True{}

def Template.str.or(m: Maybe<&1, String>, d: String) -> String:
  match m:
    case None{}: d
    case Some{s}: s

def Content.text(+c: Content) -> Maybe<&1, String>:
  match c:
    case CText{t}: Some{t}
    case CParts{t}: Some{t}
    case CEmpty{}: Some{""}
    case CBad{what}: None{}

def Template.render.prep(+msgs: List<&2, Msg>, +preset: U32, acc: List<&2, RMsg>) -> List<&2, RMsg>:
  match msgs:
    case Nil{}: List.reverse(&2, RMsg, acc)
    case h <> t:
      match h:
        case Msg{+role, +content}:
          Template.render.prep(t, preset,
            RMsg{Bool.and(Template.ok(Template.role(preset, role)),
                          Template.ok(Content.text(content))),
                 Template.str.or(Template.role(preset, role), ""),
                 Template.str.or(Content.text(content), "")} <> acc)

def Template.render.fold(+xs: List<&2, RMsg>, +preset: U32, +eos: String, acc: String)
  -> Maybe<&1, String>:
  match xs:
    case Nil{}: Some{acc}
    case h <> t:
      match h:
        case RMsg{ok, role, content}:
          match ok:
            case False{}: None{}
            case True{}:
              Template.render.fold(t, preset, eos,
                String.concat([acc, role, content, Template.end_turn(preset, eos)]))

def Template.render.join(m: Maybe<&1, String>, r: Maybe<&1, String>) -> Maybe<&1, String>:
  match m:
    case None{}: None{}
    case Some{s}:
      match r:
        case None{}: None{}
        case Some{rs}: Some{String.concat([s, rs])}

def Template.render.tail(m: Maybe<&1, String>, +preset: U32, +gen: Bool) -> Maybe<&1, String>:
  match gen:
    case False{}: m
    case True{}: Template.render.join(m, Template.role(preset, "assistant"))

#: cli.py:126 -- `bos` is the tokenizer's BOS token ALREADY DECODED (the same seam `end_turn` takes its
def Template.render(+preset: U32, +bos: String, +eos: String, +msgs: List<&2, Msg>, +gen: Bool)
  -> Maybe<&1, String>:
  +head = String.concat([bos, Bool.pick(String, U32.is_eq(preset, 4), "<sop>", "")])
  Template.render.tail(Template.render.fold(Template.render.prep(msgs, preset, Nil{}), preset, eos, head),
    preset, gen)

