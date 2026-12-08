#   * `TransformerConfig` (model.py:397-465) -- 40 fields with defaults. It is the type every block below

import Base

# model.py:11-16 -- `class ExpertGating(enum.IntEnum)`. THE VALUE IS THE CONTRACT: it is written

def ExpertGating.SOFTMAX() -> U32: 1
def ExpertGating.SIGMOID() -> U32: 2
def ExpertGating.SOFTMAX_WEIGHT() -> U32: 3   # softmax over the top-k selected logits
def ExpertGating.SQRT_SOFTPLUS() -> U32: 4

# model.py:220-226 -- `YaRNConfig`. Four required scalars and `mscale`, whose default is `None`.

type YaRNConfig is Data:
  YaRNConfig{factor: F32, orig_ctx_len: U32, beta_fast: F32, beta_slow: F32, mscale: Maybe<&2, F32>}

def YaRNConfig.of(+factor: F32, +orig_ctx_len: U32, +beta_fast: F32, +beta_slow: F32) -> YaRNConfig:
  YaRNConfig{factor, orig_ctx_len, beta_fast, beta_slow, None{}}

# model.py:322-332 -- `SSMConfig`. `kda` defaults False; `gate_lower_bound` is `float|None` and is
type SSMConfig is Data:
  SSMConfig{conv_kernel: U32, state_size: U32, group_count: U32, time_step_rank: U32, inner_size: U32,
            kda: Bool, gate_lower_bound: Maybe<&2, F32>, full_rank: +Sigma<Bool, _ => Bool>,
            silu_gate: Bool}

def SSMConfig.of(+conv_kernel: U32, +state_size: U32, +group_count: U32, +time_step_rank: U32,
  +inner_size: U32) -> SSMConfig:
  SSMConfig{conv_kernel, state_size, group_count, time_step_rank, inner_size, False{}, None{},
    (False{}, False{}), False{}}

# model.py:1342-1343's single `SSMConfig(..., kda=True, gate_lower_bound=..., full_rank=...)` is the
def SSMConfig.kda(s: SSMConfig, +kda: Bool, +gate_lower_bound: Maybe<&2, F32>,
  +full_rank: +Sigma<Bool, _ => Bool>, +silu_gate: Bool) -> SSMConfig:
  match s:
    case SSMConfig{conv_kernel, state_size, group_count, time_step_rank, inner_size, _, _, _, _}:
      SSMConfig{conv_kernel, state_size, group_count, time_step_rank, inner_size, kda, gate_lower_bound,
        full_rank, silu_gate}

# model.py:334-341 -- `HCConfig`: manifold-constrained hyper-connections, `count` residual streams

type HCConfig is Data:
  HCConfig{count: U32, sinkhorn_iters: U32, eps: F32, low_rank: U32, head: Bool, pre_delayed: Bool}

def HCConfig.of(+count: U32, +sinkhorn_iters: U32, +eps: F32) -> HCConfig:
  HCConfig{count, sinkhorn_iters, eps, 0, False{}, False{}}

# model.py:361-365 -- `IndexerCandsConfig`: "later indexers search only the top blocks of

type IndexerCandsConfig is Data:
  IndexerCandsConfig{source_layer: U32, top_k_blocks: U32, block_size: U32}

def IndexerCandsConfig.of(+source_layer: U32, +top_k_blocks: U32, +block_size: U32) -> IndexerCandsConfig:
  IndexerCandsConfig{source_layer, top_k_blocks, block_size}

# model.py:367-378 -- `IndexerConfig`: a query attends to the `top_k` keys picked by an indexer

type IndexerConfig is Data:
  IndexerConfig{n_heads: U32, head_dim: U32, top_k: U32, kpool: U32, norm_eps: F32,
    rope_dim: U32, rope_interleave: Bool, msa: Bool, qsa: Bool,
    candidates: Maybe<&2, IndexerCandsConfig>}

def IndexerConfig.of(+n_heads: U32, +head_dim: U32, +top_k: U32) -> IndexerConfig:
  IndexerConfig{n_heads, head_dim, top_k, 1, 0.000001, 0, True{}, False{}, False{}, None{}}

# TODO(parity): `TransformerConfig` (model.py:397-465), 40 fields -- port it WITH its first consumer, and
