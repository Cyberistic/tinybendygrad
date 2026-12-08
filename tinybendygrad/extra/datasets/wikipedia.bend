# TODO(port): STOPPED AT `_is_whitespace` (extra/datasets/wikipedia.py:24), the first
import Base
import ./__init__.bend as D

# upstream: `def _is_whitespace(char:str) -> bool` -- four literals, then category == "Zs"
def is_whitespace(char: String) -> D.Refused:
  D.refuse("extra/datasets/wikipedia.py:24 _is_whitespace")

def is_control(char: String) -> D.Refused:
  D.refuse("extra/datasets/wikipedia.py:29 _is_control")

# upstream: `def _is_punctuation(char:str) -> bool` -- ranges 33-48, 58-65, 91-97, 123-127
def is_punctuation(char: String) -> D.Refused:
  D.refuse("extra/datasets/wikipedia.py:34 _is_punctuation")

# upstream: `def _is_chinese_char(cp:int) -> bool` -- eight codepoint ranges
def is_chinese_char(cp: U32) -> D.Refused:
  D.refuse("extra/datasets/wikipedia.py:43 _is_chinese_char")

# upstream: `def _wordpiece_tokenize(text:str, vocab:dict[str,int]) -> list[str]`
def wordpiece_tokenize(text: String, vocab: String) -> D.Refused:
  D.refuse("extra/datasets/wikipedia.py:101 _wordpiece_tokenize")

def instance_to_features(instance: String, tokenizer: String) -> D.Refused:
  D.refuse("extra/datasets/wikipedia.py:315 instance_to_features")