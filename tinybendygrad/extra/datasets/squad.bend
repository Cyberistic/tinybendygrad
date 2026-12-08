# TODO(port): STOPPED AT `init_dataset` (extra/datasets/squad.py:9).
import Base
import ./__init__.bend as D

# upstream: `def init_dataset()` -> `list[dict]` of examples with tokenised `context`
def init_dataset() -> D.Refused:
  D.refuse("extra/datasets/squad.py:9 init_dataset")

# upstream: `def _check_is_max_context(doc_spans, cur_span_index, position) -> bool`
def check_is_max_context(doc_spans: String, cur_span_index: U32, position: U32) -> D.Refused:
  D.refuse("extra/datasets/squad.py:43 _check_is_max_context")

# upstream: `def convert_example_to_features(example, tokenizer) -> list[dict]`
def convert_example_to_features(example: String, tokenizer: String) -> D.Refused:
  D.refuse("extra/datasets/squad.py:59 convert_example_to_features")

# upstream: `def iterate(tokenizer, start=0)` -> generator of `(features, example)`
def iterate(tokenizer: String, start: U32) -> D.Refused:
  D.refuse("extra/datasets/squad.py:133 iterate")