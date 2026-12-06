# tinybendygrad/llm/model.bend -- port of tinygrad/llm/model.py
#
# partial, and the split is the point. `llm/model.py` is 1,556 lines and almost all of it is
# `Tensor`/`nn` machinery: RoPE, four attention variants (plain, MLA, GatedDeltaNet/SSM, sliding-window),
# MoE experts, manifold-constrained hyper-connections, a GGUF loader and a generation loop. What is
# ported here is the part that is pure data and can be checked without a device:
#
#   * `ExpertGating` -- an `enum.IntEnum` whose members are 1..4, so the VALUE is the contract.
#   * `YaRNConfig`, `SSMConfig`, `HCConfig`, `IndexerCandsConfig`, `IndexerConfig` -- frozen
#     dataclasses, ported verbatim with upstream's defaults, because a default that differs is a
#     silent behaviour change.
#
# what is not ported, and why it is not silence:
#   * `TransformerConfig` (model.py:397-465) -- 40 fields with defaults. It is the type every block below
#     takes, so it belongs with the first block that CONSUMES it, not with a file that nothing reads yet.
#     Porting it now would be a record with no reader: the class `.agents/slop/PARITY.md` records as
#     "a row that cannot go red".
#   * `precompute_freqs_cis`, `apply_rope`, `gated_activation`, `pairwise_topk` -- `Tensor` ops. They port
#     onto `tensor.bend`/`nn.bend` and each needs a gate against `DEV=CPU` before it can be called 1:1.
#   * `ExpertWeights`, `HyperConnection`, `FFNBlock`, `TransformerBlock`, `MLATransformerBlock`,
#     `GatedDeltaNetBlock`, `Indexer`, `Transformer` -- the blocks and the model itself.
#
# - and the order is forced by the tree's own rule: a port earns its place by having a check. The
# configs below are checkable the moment a consumer exists; the blocks need `gguf.bend`'s loader to
# hand them weights, and the loader needs a fixture. `PARITY.md` 7 records the numbers.

import Base

# model.py:11-16 -- `class ExpertGating(enum.IntEnum)`. THE VALUE IS THE CONTRACT: it is written
# into a GGUF-derived config and compared, so it travels as a `U32` and not as a constructor tag.

def ExpertGating.SOFTMAX() -> U32: 1
def ExpertGating.SIGMOID() -> U32: 2
def ExpertGating.SOFTMAX_WEIGHT() -> U32: 3   # softmax over the top-k selected logits
def ExpertGating.SQRT_SOFTPLUS() -> U32: 4

# model.py:220-226 -- `YaRNConfig`. Four required scalars and `mscale`, whose default is `None`.
#
# `mscale: float|None` travels as `Maybe<&2, F32>`. THE ERA IS THE FACT, not the element type: a
# record's field must be `Data` (`Kind(&2)`), so `Maybe<&1, T>` is REFUSED -- "expected : Data,
# observed : Type" -- for a `F32` AND for a record, while `Maybe<&2, T>` is accepted for both.
# MEASURED 2026-12-07 with `bin/bend --check-only` on all four combinations.

type YaRNConfig is Data:
  YaRNConfig{factor: F32, orig_ctx_len: U32, beta_fast: F32, beta_slow: F32, mscale: Maybe<&2, F32>}

def YaRNConfig.of(+factor: F32, +orig_ctx_len: U32, +beta_fast: F32, +beta_slow: F32) -> YaRNConfig:
  YaRNConfig{factor, orig_ctx_len, beta_fast, beta_slow, None{}}

# model.py:322-332 -- `SSMConfig`. `kda` defaults False; `gate_lower_bound` is `float|None` and is
# `Maybe<&2, F32>`, because "kda: bounded decay gate" is an ABSENT bound for every non-kda model and a
# `0.0` sentinel would be a real value.
# - `full_rank: tuple[bool, bool]` is a `+Sigma<Bool, _ => Bool>`, and it is the compiler that says
# so: a record field is `Data`, `A & B` is a `Type`, and the refusal carries its own remedy ("A pair
# that is Data is `+Sigma<A, _ => B>`"). MEASURED 2026-12-07 with `bin/bend --check-only`.
type SSMConfig is Data:
  SSMConfig{conv_kernel: U32, state_size: U32, group_count: U32, time_step_rank: U32, inner_size: U32,
            kda: Bool, gate_lower_bound: Maybe<&2, F32>, full_rank: +Sigma<Bool, _ => Bool>,
            silu_gate: Bool}

def SSMConfig.of(+conv_kernel: U32, +state_size: U32, +group_count: U32, +time_step_rank: U32,
  +inner_size: U32) -> SSMConfig:
  SSMConfig{conv_kernel, state_size, group_count, time_step_rank, inner_size, False{}, None{},
    (False{}, False{}), False{}}

# model.py:1342-1343's single `SSMConfig(..., kda=True, gate_lower_bound=..., full_rank=...)` is the
# only site in the loader that sets the defaulted fields, so it is the one updater.
def SSMConfig.kda(s: SSMConfig, +kda: Bool, +gate_lower_bound: Maybe<&2, F32>,
  +full_rank: +Sigma<Bool, _ => Bool>, +silu_gate: Bool) -> SSMConfig:
  match s:
    case SSMConfig{conv_kernel, state_size, group_count, time_step_rank, inner_size, _, _, _, _}:
      SSMConfig{conv_kernel, state_size, group_count, time_step_rank, inner_size, kda, gate_lower_bound,
        full_rank, silu_gate}

# model.py:334-341 -- `HCConfig`: manifold-constrained hyper-connections, `count` residual streams
# mixed by a doubly stochastic matrix in `sinkhorn_iters` steps at `eps`. `low_rank` is the
# `GatedResidual` alternative (model.py:569), `head` is the output-head instance (:1211) and
# `pre_delayed` moves the residual's `pre` out of the block (:668).

type HCConfig is Data:
  HCConfig{count: U32, sinkhorn_iters: U32, eps: F32, low_rank: U32, head: Bool, pre_delayed: Bool}

def HCConfig.of(+count: U32, +sinkhorn_iters: U32, +eps: F32) -> HCConfig:
  HCConfig{count, sinkhorn_iters, eps, 0, False{}, False{}}

# model.py:361-365 -- `IndexerCandsConfig`: "later indexers search only the top blocks of
# source_layer". Three required scalars, no defaults.

type IndexerCandsConfig is Data:
  IndexerCandsConfig{source_layer: U32, top_k_blocks: U32, block_size: U32}

def IndexerCandsConfig.of(+source_layer: U32, +top_k_blocks: U32, +block_size: U32) -> IndexerCandsConfig:
  IndexerCandsConfig{source_layer, top_k_blocks, block_size}

# model.py:367-378 -- `IndexerConfig`: a query attends to the `top_k` keys picked by an indexer
# scoring pools of `kpool` keys. Three required scalars; the seven below them carry upstream's
# defaults. `rope_dim`/`rope_interleave` are the indexer's own RoPE (:876-880), `msa`/`qsa` select
# the pooled and the shared-query scoring (:892-893) and `candidates` narrows the search to the top
# blocks (:904-905).

type IndexerConfig is Data:
  IndexerConfig{n_heads: U32, head_dim: U32, top_k: U32, kpool: U32, norm_eps: F32,
    rope_dim: U32, rope_interleave: Bool, msa: Bool, qsa: Bool,
    candidates: Maybe<&2, IndexerCandsConfig>}

def IndexerConfig.of(+n_heads: U32, +head_dim: U32, +top_k: U32) -> IndexerConfig:
  IndexerConfig{n_heads, head_dim, top_k, 1, 0.000001, 0, True{}, False{}, False{}, None{}}

# TODO(parity): `TransformerConfig` (model.py:397-465), 40 fields -- port it WITH its first consumer, and
#   in the same commit, so the record has a reader and a gate.
# TODO(parity): `precompute_freqs_cis`, `apply_rope`, `gated_activation`, `pairwise_topk` -- Tensor ops,
#   each needing a `DEV=CPU` parity gate before it can be called 1:1.
# TODO(parity): the blocks and `Transformer` itself (model.py:467-1556), including `from_gguf`,
#   `warmup`, `get_start_pos` and `generate`.
