
import Base
import ./LAWS/spec.bend as S
import ./LAWS/alu.bend as A

law reshape_preserves_numel:
  for +t: S.Sp
  for +dst: List<&2, S.Sdim>
  for +premise: {prod_of(dst) == numel_of(t) : Nat}
  {numel_of(S.SpReshape{t, S.SpInvalid{}, dst}) == numel_of(t) : Nat}


law permute_preserves_numel:
  for +t: S.Sp
  for +order: List<&2, Nat>
  {numel_of(S.SpPermute{t, order}) == numel_of(t) : Nat}

law flip_preserves_numel:
  for +t: S.Sp
  for +flags: List<&2, Bool>
  {numel_of(S.SpFlip{t, flags}) == numel_of(t) : Nat}

law pad_numel_is_the_new_shape:
  for +t: S.Sp
  for +off: List<&2, S.Sdim>
  for +size: List<&2, S.Sdim>
  {prod_of(size) == numel_of(S.SpPad{t, off, size}) : Nat}

law shrink_numel_is_the_new_shape:
  for +t: S.Sp
  for +off: List<&2, S.Sdim>
  for +size: List<&2, S.Sdim>
  {prod_of(size) == numel_of(S.SpShrink{t, off, size}) : Nat}

law pad_shrink_round_trip:
  for +t: S.Sp
  for +off: List<&2, S.Sdim>
  for +size: List<&2, S.Sdim>
  for +premise: {prod_of(size) == numel_of(t) : Nat}
  {numel_of(S.SpShrink{S.SpPad{t, off, size}, off, size}) == numel_of(t) : Nat}

law stack_numel_is_the_leading_axis_times_the_operands:
  for +t: S.Sp
  for +rest: List<&2, S.Sp>
  for +bs: S.Shape
  for +premise: {shape_of(t) == Some{bs} : Maybe<&2, S.Shape>}
  {numel_of(S.SpStack{t <> rest}) == (Nat.mul(Nat.add(List.length(&2, S.Sp, rest), 1n), numel_of(t)) : Nat) : Nat}

law reduce_numel_divides_by_the_reduced_axes:
  for +t: S.Sp
  for +n: Nat
  {Nat.mul(reduced_numel(t, n), prod_of(List.take(&2, S.Sdim, dims_of(t), n))) == numel_of(t) : Nat}


law broadcast_is_elementwise_max:
  for +a: S.Sp
  for +b: S.Sp
  for +sa: S.Shape
  for +sb: S.Shape
  for +pa: {shape_of(a) == Some{sa} : Maybe<&2, S.Shape>}
  for +pb: {shape_of(b) == Some{sb} : Maybe<&2, S.Shape>}
  for same: S.SameLen(S.Shape.to_dims(sa), S.Shape.to_dims(sb))
  for ca: S.AllSN(S.Shape.to_dims(sa))
  for cb: S.AllSN(S.Shape.to_dims(sb))
  {shape_of(S.SpAdd{a, b}) == Some{S.Shape.of(S.elem_pick(S.Shape.to_dims(sa), S.Shape.to_dims(sb)))} : Maybe<&2, S.Shape>}


law neg_is_mul_by_minus_one:
  for +a: S.Sp
  {A.neg(a) == S.SpMul{a, A.one()} : S.Sp}

law sub_is_add_of_neg:
  for +a: S.Sp
  for +b: S.Sp
  {A.sub(a, b) == S.SpAdd{a, A.neg(b)} : S.Sp}

law div_is_mul_by_recip:
  for +a: S.Sp
  for +b: S.Sp
  {A.div(a, b) == S.SpMul{a, S.SpRecip{b}} : S.Sp}

law cmp_gt_is_cmp_lt_swapped:
  for +a: S.Sp
  for +b: S.Sp
  {A.cmp_gt(a, b) == S.SpCmpLt{b, a} : S.Sp}

law cmp_ge_is_eq_of_cmp_lt:
  for +a: S.Sp
  for +b: S.Sp
  {A.cmp_ge(a, b) == S.SpCmpEq{S.SpCmpLt{a, b}, A.zero()} : S.Sp}

law cmp_le_is_eq_of_cmp_lt_swapped:
  for +a: S.Sp
  for +b: S.Sp
  {A.cmp_le(a, b) == S.SpCmpEq{S.SpCmpLt{b, a}, A.zero()} : S.Sp}

law cmp_ne_is_eq_of_double_eq:
  for +a: S.Sp
  for +b: S.Sp
  {A.cmp_ne(a, b) == S.SpCmpEq{S.SpCmpEq{a, b}, A.zero()} : S.Sp}

law cmp_eq_is_primitive:
  for +a: S.Sp
  for +b: S.Sp
  {A.cmp_eq(a, b) == S.SpCmpEq{a, b} : S.Sp}

law not_is_eq_zero:
  for +a: S.Sp
  {A.logical_not(a) == S.SpCmpEq{a, A.zero()} : S.Sp}

law truncmod_is_a_minus_b_times_truncdiv:
  for +a: S.Sp
  for +b: S.Sp
  {A.truncmod(a, b) == A.sub(a, S.SpMul{b, S.SpTruncdiv{a, b}}) : S.Sp}

law mulacc_is_add_of_mul:
  for +a: S.Sp
  for +b: S.Sp
  for +c: S.Sp
  {A.mulacc(a, b, c) == S.SpAdd{S.SpMul{a, b}, c} : S.Sp}


law comparison_is_bool:
  for a: S.Sp
  for b: S.Sp
  {dtype_of(S.SpCmpLt{a, b}) == some_of(S.boolean()) : Maybe<&2, S.Dt>}

law comparison_ne_is_bool:
  for a: S.Sp
  for b: S.Sp
  {dtype_of(S.SpCmpNe{a, b}) == some_of(S.boolean()) : Maybe<&2, S.Dt>}

law comparison_eq_is_bool:
  for a: S.Sp
  for b: S.Sp
  {dtype_of(S.SpCmpEq{a, b}) == some_of(S.boolean()) : Maybe<&2, S.Dt>}

law where_takes_the_second_operand_dtype:
  for p: S.Sp
  for a: S.Sp
  for b: S.Sp
  {dtype_of(S.SpWhere{p, a, b}) == dtype_of(b) : Maybe<&2, S.Dt>}

law store_is_void:
  for buf: S.Sp
  for val: S.Sp
  for gate: Maybe<&2, S.Sp>
  {dtype_of(S.SpStore{buf, val, gate}) == none_of() : Maybe<&2, S.Dt>}

law call_is_void:
  for body: S.Sp
  for args: List<&2, S.Sp>
  {dtype_of(S.SpCall{body, args}) == none_of() : Maybe<&2, S.Dt>}

law range_is_index:
  for bound: S.Sp
  {dtype_of(S.SpRange{bound}) == some_of(S.index()) : Maybe<&2, S.Dt>}

law binary_is_uint8:
  for size: Nat
  {dtype_of(S.SpBinary{size}) == some_of(S.uint8()) : Maybe<&2, S.Dt>}

# The marker ops are "identity on data": both properties pass through.
law detach_preserves_dtype:
  for +a: S.Sp
  {dtype_of(S.SpDetach{a}) == dtype_of(a) : Maybe<&2, S.Dt>}

law load_preserves_dtype:
  for buf: S.Sp
  for alt: Maybe<&2, S.Sp>
  for gate: Maybe<&2, S.Sp>
  {dtype_of(S.SpLoad{buf, alt, gate}) == dtype_of(buf) : Maybe<&2, S.Dt>}

law copy_preserves_dtype:
  for buf: S.Sp
  for dev: S.Dev
  {dtype_of(S.SpCopy{buf, dev}) == dtype_of(buf) : Maybe<&2, S.Dt>}

law after_preserves_dtype:
  for buf: S.Sp
  for deps: List<&2, S.Sp>
  {dtype_of(S.SpAfter{buf, deps}) == dtype_of(buf) : Maybe<&2, S.Dt>}

law truncdiv_preserves_dtype:
  for +a: S.Sp
  for +b: S.Sp
  {dtype_of(S.SpTruncdiv{a, b}) == dtype_of(a) : Maybe<&2, S.Dt>}

law truncmod_preserves_dtype:
  for +a: S.Sp
  for +b: S.Sp
  {dtype_of(S.SpTruncmod{a, b}) == dtype_of(a) : Maybe<&2, S.Dt>}

law detach_preserves_numel:
  for +a: S.Sp
  {numel_of(S.SpDetach{a}) == numel_of(a) : Nat}

law after_preserves_shape:
  for buf: S.Sp
  for deps: List<&2, S.Sp>
  {shape_of(S.SpAfter{buf, deps}) == shape_of(buf) : Maybe<&2, S.Shape>}


#   * `ops.py:316-319` -- "late ops don't have shape": `IF | BARRIER | SINK |
law end_preserves_shape:
  for body: S.Sp
  for ranges: List<&2, S.Sp>
  {shape_of(S.SpEnd{body, ranges}) == shape_of(body) : Maybe<&2, S.Shape>}

law sink_has_no_shape:
  for ss: List<&2, S.Sp>
  {shape_of(S.SpSink{ss}) == none_of_shape() : Maybe<&2, S.Shape>}

law backedge_has_no_shape:
  for body: S.Sp
  for rng: S.Sp
  for cond: S.Sp
  {shape_of(S.SpBackedge{body, rng, cond}) == none_of_shape() : Maybe<&2, S.Shape>}

law linear_has_no_shape:
  for uops: List<&2, S.Sp>
  {shape_of(S.SpLinear{uops}) == none_of_shape() : Maybe<&2, S.Shape>}

law group_has_no_shape:
  for us: List<&2, S.Sp>
  {shape_of(S.SpGroup{us}) == none_of_shape() : Maybe<&2, S.Shape>}

law recip_takes_the_source_dtype:
  for +a: S.Sp
  {dtype_of(S.SpRecip{a}) == dtype_of(a) : Maybe<&2, S.Dt>}

law trunc_takes_the_source_dtype:
  for +a: S.Sp
  {dtype_of(S.SpTrunc{a}) == dtype_of(a) : Maybe<&2, S.Dt>}

law add_takes_the_source_dtype:
  for +a: S.Sp
  for +b: S.Sp
  {dtype_of(S.SpAdd{a, b}) == dtype_of(a) : Maybe<&2, S.Dt>}

law mul_takes_the_source_dtype:
  for +a: S.Sp
  for +b: S.Sp
  {dtype_of(S.SpMul{a, b}) == dtype_of(a) : Maybe<&2, S.Dt>}

law max_takes_the_source_dtype:
  for +a: S.Sp
  for +b: S.Sp
  {dtype_of(S.SpMax{a, b}) == dtype_of(a) : Maybe<&2, S.Dt>}

law mod_takes_the_source_dtype:
  for +a: S.Sp
  for +b: S.Sp
  {dtype_of(S.SpMod{a, b}) == dtype_of(a) : Maybe<&2, S.Dt>}

law idiv_takes_the_source_dtype:
  for +a: S.Sp
  for +b: S.Sp
  {dtype_of(S.SpIdiv{a, b}) == dtype_of(a) : Maybe<&2, S.Dt>}

law xor_takes_the_source_dtype:
  for +a: S.Sp
  for +b: S.Sp
  {dtype_of(S.SpXor{a, b}) == dtype_of(a) : Maybe<&2, S.Dt>}

law or_takes_the_source_dtype:
  for +a: S.Sp
  for +b: S.Sp
  {dtype_of(S.SpOr{a, b}) == dtype_of(a) : Maybe<&2, S.Dt>}

law and_takes_the_source_dtype:
  for +a: S.Sp
  for +b: S.Sp
  {dtype_of(S.SpAnd{a, b}) == dtype_of(a) : Maybe<&2, S.Dt>}

law shr_takes_the_source_dtype:
  for +a: S.Sp
  for +b: S.Sp
  {dtype_of(S.SpShr{a, b}) == dtype_of(a) : Maybe<&2, S.Dt>}

law shl_takes_the_source_dtype:
  for +a: S.Sp
  for +b: S.Sp
  {dtype_of(S.SpShl{a, b}) == dtype_of(a) : Maybe<&2, S.Dt>}

law contiguous_backward_takes_the_source_dtype:
  for +a: S.Sp
  {dtype_of(S.SpContiguousBackward{a}) == dtype_of(a) : Maybe<&2, S.Dt>}


law movement_preserves_device:
  for +a: S.Sp
  {device_of(S.SpPermute{a, Nil{}}) == device_of(a) : Maybe<&2, S.Dev>}

law alu_preserves_device:
  for +a: S.Sp
  for +b: S.Sp
  {device_of(S.SpAdd{a, b}) == device_of(a) : Maybe<&2, S.Dev>}

law source_op_device_is_from_arg:
  for size: Nat
  for dt: S.Dt
  for dev: S.Dev
  for addr: S.Addr
  {device_of(S.SpBuffer{size, dt, dev, addr}) == some_of_dev(dev) : Maybe<&2, S.Dev>}

law copy_device_is_from_arg:
  for buf: S.Sp
  for dev: S.Dev
  {device_of(S.SpCopy{buf, dev}) == some_of_dev(dev) : Maybe<&2, S.Dev>}

law const_has_no_device:
  for v: S.Sp
  for dt: S.Dt
  {device_of(S.SpConst{v, dt}) == none_of_dev() : Maybe<&2, S.Dev>}

law range_has_no_device:
  for bound: S.Sp
  {device_of(S.SpRange{bound}) == none_of_dev() : Maybe<&2, S.Dev>}

law after_preserves_device:
  for buf: S.Sp
  for deps: List<&2, S.Sp>
  {device_of(S.SpAfter{buf, deps}) == device_of(buf) : Maybe<&2, S.Dev>}

law call_device_is_the_body_device:
  for +body: S.Sp
  for args: List<&2, S.Sp>
  {device_of(S.SpCall{body, args}) == device_of(body) : Maybe<&2, S.Dev>}

law stack_device_is_the_first_element_device:
  for +a: S.Sp
  for +b: S.Sp
  {device_of(S.SpStack{[a, b]}) == device_of(a) : Maybe<&2, S.Dev>}

law reshape_preserves_dtype:
  for +t: S.Sp
  for +src: S.Sp
  for +dst: List<&2, S.Sdim>
  {dtype_of(S.SpReshape{t, src, dst}) == dtype_of(t) : Maybe<&2, S.Dt>}

law permute_preserves_dtype:
  for +t: S.Sp
  for +order: List<&2, Nat>
  {dtype_of(S.SpPermute{t, order}) == dtype_of(t) : Maybe<&2, S.Dt>}

law expand_preserves_dtype:
  for +t: S.Sp
  for +pre: List<&2, S.Sdim>
  for +total: List<&2, S.Sdim>
  {dtype_of(S.SpExpand{t, pre, total}) == dtype_of(t) : Maybe<&2, S.Dt>}

law pad_preserves_dtype:
  for +t: S.Sp
  for +off: List<&2, S.Sdim>
  for +size: List<&2, S.Sdim>
  {dtype_of(S.SpPad{t, off, size}) == dtype_of(t) : Maybe<&2, S.Dt>}

law shrink_preserves_dtype:
  for +t: S.Sp
  for +off: List<&2, S.Sdim>
  for +size: List<&2, S.Sdim>
  {dtype_of(S.SpShrink{t, off, size}) == dtype_of(t) : Maybe<&2, S.Dt>}

law bitcast_takes_the_target_dtype:
  for +t: S.Sp
  for dt: S.Dt
  {dtype_of(S.SpBitcast{t, dt}) == some_of(dt) : Maybe<&2, S.Dt>}

law cast_takes_the_target_dtype:
  for +t: S.Sp
  for dt: S.Dt
  {dtype_of(S.SpCast{t, dt}) == some_of(dt) : Maybe<&2, S.Dt>}

law index_preserves_device:
  for +t: S.Sp
  for +a: S.Sp
  {device_of(S.SpIdx1{t, a}) == device_of(t) : Maybe<&2, S.Dev>}

law index_preserves_dtype:
  for +t: S.Sp
  for +a: S.Sp
  {dtype_of(S.SpIdx1{t, a}) == dtype_of(t) : Maybe<&2, S.Dt>}

law reduce_preserves_dtype:
  for +t: S.Sp
  for ranges: List<&2, S.Sp>
  for op: S.Sp
  for n: Nat
  {dtype_of(S.SpReduce{t, ranges, op, n}) == dtype_of(t) : Maybe<&2, S.Dt>}

law reduce_preserves_device:
  for +t: S.Sp
  for ranges: List<&2, S.Sp>
  for op: S.Sp
  for n: Nat
  {device_of(S.SpReduce{t, ranges, op, n}) == device_of(t) : Maybe<&2, S.Dev>}


law movement_preserves_min_max:
  for +a: S.Sp
  {min_max_of(S.SpPermute{a, Nil{}}) == min_max_of(a) : Maybe<&2, S.Iv>}

law copy_preserves_min_max:
  for buf: S.Sp
  for dev: S.Dev
  {min_max_of(S.SpCopy{buf, dev}) == min_max_of(buf) : Maybe<&2, S.Iv>}

law after_preserves_min_max:
  for buf: S.Sp
  for deps: List<&2, S.Sp>
  {min_max_of(S.SpAfter{buf, deps}) == min_max_of(buf) : Maybe<&2, S.Iv>}

law bitcast_takes_the_dtype_range:
  for +a: S.Sp
  for dt: S.Dt
  {min_max_of(S.SpBitcast{a, dt}) == min_max_of(S.SpBuffer{1n, dt, S.D1{0}, S.AGlobal{}}) : Maybe<&2, S.Iv>}

law param_shape_is_its_size:
  for size: Nat
  for dt: S.Dt
  for dev: S.Dev
  {shape_of(S.SpParam{size, dt, dev}) == some_of_shape(S.Shape.of([S.SN{size}])) : Maybe<&2, S.Shape>}

law unshard_preserves_the_source_shape:
  for +t: S.Sp
  for ranges: List<&2, S.Sp>
  for axes: List<&2, Nat>
  {shape_of(S.SpUnshard{t, ranges, axes}) == shape_of(t) : Maybe<&2, S.Shape>}

law index_of_no_operands_keeps_the_base_shape:
  for +t: S.Sp
  {shape_of(S.SpIdx0{t}) == shape_of(t) : Maybe<&2, S.Shape>}


law buffer_shape_is_its_size:
  for size: Nat
  for dt: S.Dt
  for dev: S.Dev
  for addr: S.Addr
  {shape_of(S.SpBuffer{size, dt, dev, addr}) == some_of_shape(S.Shape.of([S.SN{size}])) : Maybe<&2, S.Shape>}

law alloc_shape_is_its_size:
  for size: Nat
  for dt: S.Dt
  for dev: S.Dev
  for addr: S.Addr
  {shape_of(S.SpAlloc{size, dt, dev, addr}) == some_of_shape(S.Shape.of([S.SN{size}])) : Maybe<&2, S.Shape>}

law const_shape_is_empty:
  for v: S.Sp
  for dt: S.Dt
  {shape_of(S.SpConst{v, dt}) == some_of_shape(S.Shape.empty()) : Maybe<&2, S.Shape>}

law load_shape_is_the_buffer_shape:
  for buf: S.Sp
  for alt: Maybe<&2, S.Sp>
  for gate: Maybe<&2, S.Sp>
  {shape_of(S.SpLoad{buf, alt, gate}) == shape_of(buf) : Maybe<&2, S.Shape>}

law copy_shape_is_the_buffer_shape:
  for buf: S.Sp
  for dev: S.Dev
  {shape_of(S.SpCopy{buf, dev}) == shape_of(buf) : Maybe<&2, S.Shape>}

# AND A CAST AND A BITCAST KEEP THE SOURCE'S SHAPE, and a Range is a scalar.
law cast_preserves_shape:
  for +t: S.Sp
  for dt: S.Dt
  {shape_of(S.SpCast{t, dt}) == shape_of(t) : Maybe<&2, S.Shape>}

law bitcast_preserves_shape:
  for +t: S.Sp
  for dt: S.Dt
  {shape_of(S.SpBitcast{t, dt}) == shape_of(t) : Maybe<&2, S.Shape>}

law range_shape_is_empty:
  for bound: S.Sp
  {shape_of(S.SpRange{bound}) == some_of_shape(S.Shape.empty()) : Maybe<&2, S.Shape>}



law gemm_broadcasts_to_the_three_axis_shape:
  for +m: S.Sdim
  for +k: S.Sdim
  for +n: S.Sdim
  for ma: S.AllSN([m, k, S.SN{1n}])
  for mb: S.AllSN([S.SN{1n}, k, n])
  for same: S.SameLen([m, k, S.SN{1n}], [S.SN{1n}, k, n])
  {shape_of(S.SpMul{S.SpReshape{S.SpInvalid{}, S.SpInvalid{}, [m, k, S.SN{1n}]},
                              S.SpReshape{S.SpInvalid{}, S.SpInvalid{}, [S.SN{1n}, k, n]}})
   == some_of_shape(S.Shape.of([m, k, n])) : Maybe<&2, S.Shape>}

law gather_composition_has_the_gather_axis_shape:
  for +t: S.Sp
  for +idx: S.Sp
  for +k: Nat
  for +d: Nat
  for +pos: S.Sp
  for +idxr: S.Sp
  for +mask: S.Sp
  for +tr: S.Sp
  for +prod: S.Sp
  for +out: S.Sp
  for +pa: {shape_of(pos) == Some{S.Shape.of([S.SN{k}, S.SN{1n}])} : Maybe<&2, S.Shape>}
  for +pb: {shape_of(idxr) == Some{S.Shape.of([S.SN{1n}, S.SN{d}])} : Maybe<&2, S.Shape>}
  for +pm: {shape_of(mask) == Some{S.Shape.of([S.SN{k}, S.SN{d}])} : Maybe<&2, S.Shape>}
  for +ptr: {shape_of(tr) == Some{S.Shape.of([S.SN{k}, S.SN{1n}])} : Maybe<&2, S.Shape>}
  for +pp: {shape_of(prod) == Some{S.Shape.of([S.SN{k}, S.SN{d}])} : Maybe<&2, S.Shape>}
  for +cmask: {mask == S.SpCmpEq{pos, idxr} : S.Sp}
  for +cprod: {prod == S.SpMul{tr, mask} : S.Sp}
  for +cout: {out == S.SpReduce{prod, Nil{}, S.SpInvalid{}, 1n} : S.Sp}
  for ca: S.AllSN([S.SN{k}, S.SN{1n}])
  for ca2: S.AllSN([S.SN{k}, S.SN{1n}])
  for cb: S.AllSN([S.SN{1n}, S.SN{d}])
  for cc: S.AllSN([S.SN{k}, S.SN{d}])
  for same1: S.SameLen([S.SN{k}, S.SN{1n}], [S.SN{1n}, S.SN{d}])
  for same2: S.SameLen([S.SN{k}, S.SN{1n}], [S.SN{k}, S.SN{d}])
  {shape_of(out) == Some{S.Shape.of([S.SN{d}])} : Maybe<&2, S.Shape>}

law scatter_add_composition_broadcasts_to_the_key_shape:
  for +pos: S.Sp
  for +idxr: S.Sp
  for +valr: S.Sp
  for +mask: S.Sp
  for +prod: S.Sp
  for +k: Nat
  for +d: Nat
  for +pa: {shape_of(pos) == Some{S.Shape.of([S.SN{k}, S.SN{1n}])} : Maybe<&2, S.Shape>}
  for +pb: {shape_of(idxr) == Some{S.Shape.of([S.SN{1n}, S.SN{d}])} : Maybe<&2, S.Shape>}
  for +pv: {shape_of(valr) == Some{S.Shape.of([S.SN{1n}, S.SN{d}])} : Maybe<&2, S.Shape>}
  for +pm: {shape_of(mask) == Some{S.Shape.of([S.SN{k}, S.SN{d}])} : Maybe<&2, S.Shape>}
  for +pp: {shape_of(prod) == Some{S.Shape.of([S.SN{k}, S.SN{d}])} : Maybe<&2, S.Shape>}
  for +cmask: {mask == S.SpCmpEq{pos, idxr} : S.Sp}
  for +cprod: {prod == S.SpMul{mask, valr} : S.Sp}
  for ca: S.AllSN([S.SN{k}, S.SN{1n}])
  for cb: S.AllSN([S.SN{1n}, S.SN{d}])
  for cb2: S.AllSN([S.SN{1n}, S.SN{d}])
  for cc: S.AllSN([S.SN{k}, S.SN{d}])
  for same1: S.SameLen([S.SN{k}, S.SN{1n}], [S.SN{1n}, S.SN{d}])
  for same2: S.SameLen([S.SN{k}, S.SN{1n}], [S.SN{1n}, S.SN{d}])
  {shape_of(prod) == Some{S.Shape.of([S.SN{k}, S.SN{d}])} : Maybe<&2, S.Shape>}

law prefix_sum_composition_has_the_input_shape:
  for +t: S.Sp
  for +n: Nat
  for +padded: S.Sp
  for +tiled: S.Sp
  for +trimmed: S.Sp
  for +windows: S.Sp
  for +out: S.Sp
  for +spadded: S.Sp
  for +stiled: S.Sp
  for +strimmed: S.Sp
  for +swindows: S.Sp
  for +sout: S.Sp
  for +pt: {shape_of(t) == Some{S.Shape.of([S.SN{n}])} : Maybe<&2, S.Shape>}
  for +ppadded: {shape_of(padded) == Some{S.Shape.of([S.SN{Nat.sub(Nat.mul(2n, n), 1n)}])} : Maybe<&2, S.Shape>}
  for +ptiled: {shape_of(tiled) == Some{S.Shape.of([S.SN{Nat.add(n, 1n)}, S.SN{Nat.sub(Nat.mul(2n, n), 1n)}])} : Maybe<&2, S.Shape>}
  for +ptrimmed: {shape_of(trimmed) == Some{S.Shape.of([S.SN{Nat.mul(Nat.mul(2n, n), n)}])} : Maybe<&2, S.Shape>}
  for +pwindows: {shape_of(windows) == Some{S.Shape.of([S.SN{n}, S.SN{n}])} : Maybe<&2, S.Shape>}
  for +pout: {shape_of(out) == Some{S.Shape.of([S.SN{n}])} : Maybe<&2, S.Shape>}
  for +cpad: {padded == S.SpPad{t, Nil{}, [S.SN{Nat.sub(Nat.mul(2n, n), 1n)}]} : S.Sp}
  for +cwin: {windows == S.SpShrink{S.SpReshape{S.SpInvalid{}, S.SpInvalid{}, [S.SN{n}, S.SN{Nat.mul(2n, n)}]}, Nil{}, [S.SN{n}, S.SN{n}]} : S.Sp}
  for +cout: {out == S.SpReduce{windows, Nil{}, S.SpInvalid{}, 1n} : S.Sp}
  for ca: S.AllSN([S.SN{n}, S.SN{n}])
  {shape_of(out) == Some{S.Shape.of([S.SN{n}])} : Maybe<&2, S.Shape>}

law arange_composition_has_the_expanded_shape:
  for +n: Nat
  for +one: S.Sp
  for +reshaped: S.Sp
  for +expanded: S.Sp
  for +summed: S.Sp
  for +out: S.Sp
  for +sone: S.Sp
  for +sreshaped: S.Sp
  for +sexpanded: S.Sp
  for +ssummed: S.Sp
  for +sout: S.Sp
  for +pone: {shape_of(one) == Some{S.Shape.of([S.SN{1n}])} : Maybe<&2, S.Shape>}
  for +preshaped: {shape_of(reshaped) == Some{S.Shape.of([S.SN{1n}])} : Maybe<&2, S.Shape>}
  for +pexpanded: {shape_of(expanded) == Some{S.Shape.of([S.SN{n}])} : Maybe<&2, S.Shape>}
  for +psummed: {shape_of(summed) == Some{S.Shape.of([S.SN{n}])} : Maybe<&2, S.Shape>}
  for +pout: {shape_of(out) == Some{S.Shape.of([S.SN{n}])} : Maybe<&2, S.Shape>}
  for +cones: {one == A.one() : S.Sp}
  for +creshape: {reshaped == S.SpReshape{one, S.SpInvalid{}, [S.SN{1n}]} : S.Sp}
  for +cexpand: {expanded == S.SpExpand{reshaped, Nil{}, [S.SN{n}]} : S.Sp}
  for +cout: {out == A.sub(summed, A.one()) : S.Sp}
  {shape_of(out) == Some{S.Shape.of([S.SN{n}])} : Maybe<&2, S.Shape>}


law index_one_with_an_empty_shape_removes_the_base_dim:
  for +t: S.Sp
  for +a: S.Sp
  for +st: S.Shape
  for +pt: {shape_of(t) == Some{st} : Maybe<&2, S.Shape>}
  for +pa: {shape_of(a) == Some{S.Shape.empty()} : Maybe<&2, S.Shape>}
  {shape_of(S.SpIdx1{t, a}) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 1n))} : Maybe<&2, S.Shape>}

law index_two_with_empty_shapes_removes_two_base_dims:
  for +t: S.Sp
  for +a: S.Sp
  for +b: S.Sp
  for +st: S.Shape
  for +pt: {shape_of(t) == Some{st} : Maybe<&2, S.Shape>}
  for +pa: {shape_of(a) == Some{S.Shape.empty()} : Maybe<&2, S.Shape>}
  for +pb: {shape_of(b) == Some{S.Shape.empty()} : Maybe<&2, S.Shape>}
  {shape_of(S.SpIdx2{t, a, b}) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 2n))} : Maybe<&2, S.Shape>}

law index_three_with_empty_shapes_removes_three_base_dims:
  for +t: S.Sp
  for +a: S.Sp
  for +b: S.Sp
  for +c: S.Sp
  for +st: S.Shape
  for +pt: {shape_of(t) == Some{st} : Maybe<&2, S.Shape>}
  for +pa: {shape_of(a) == Some{S.Shape.empty()} : Maybe<&2, S.Shape>}
  for +pb: {shape_of(b) == Some{S.Shape.empty()} : Maybe<&2, S.Shape>}
  for +pc: {shape_of(c) == Some{S.Shape.empty()} : Maybe<&2, S.Shape>}
  {shape_of(S.SpIdx3{t, a, b, c}) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 3n))} : Maybe<&2, S.Shape>}

law index_four_with_empty_shapes_removes_four_base_dims:
  for +t: S.Sp
  for +a: S.Sp
  for +b: S.Sp
  for +c: S.Sp
  for +d: S.Sp
  for +st: S.Shape
  for +pt: {shape_of(t) == Some{st} : Maybe<&2, S.Shape>}
  for +pa: {shape_of(a) == Some{S.Shape.empty()} : Maybe<&2, S.Shape>}
  for +pb: {shape_of(b) == Some{S.Shape.empty()} : Maybe<&2, S.Shape>}
  for +pc: {shape_of(c) == Some{S.Shape.empty()} : Maybe<&2, S.Shape>}
  for +pd: {shape_of(d) == Some{S.Shape.empty()} : Maybe<&2, S.Shape>}
  {shape_of(S.SpIdx4{t, a, b, c, d}) == Some{S.Shape.of(S.drop_n(S.Shape.to_dims(st), 4n))} : Maybe<&2, S.Shape>}

law add_is_elementwise:
  for +a: S.Sp
  for +b: S.Sp
  for +premise: {shape_of(a) == shape_of(b) : Maybe<&2, S.Shape>}
  {shape_of(S.SpAdd{a, b}) == shape_of(a) : Maybe<&2, S.Shape>}

law mul_is_elementwise:
  for +a: S.Sp
  for +b: S.Sp
  for +premise: {shape_of(a) == shape_of(b) : Maybe<&2, S.Shape>}
  {shape_of(S.SpMul{a, b}) == shape_of(a) : Maybe<&2, S.Shape>}

law max_is_elementwise:
  for +a: S.Sp
  for +b: S.Sp
  for +premise: {shape_of(a) == shape_of(b) : Maybe<&2, S.Shape>}
  {shape_of(S.SpMax{a, b}) == shape_of(a) : Maybe<&2, S.Shape>}

law cmp_lt_is_elementwise:
  for +a: S.Sp
  for +b: S.Sp
  for +premise: {shape_of(a) == shape_of(b) : Maybe<&2, S.Shape>}
  {shape_of(S.SpCmpLt{a, b}) == shape_of(a) : Maybe<&2, S.Shape>}

law cmp_eq_is_elementwise:
  for +a: S.Sp
  for +b: S.Sp
  for +premise: {shape_of(a) == shape_of(b) : Maybe<&2, S.Shape>}
  {shape_of(S.SpCmpEq{a, b}) == shape_of(a) : Maybe<&2, S.Shape>}

law cmp_ne_is_elementwise:
  for +a: S.Sp
  for +b: S.Sp
  for +premise: {shape_of(a) == shape_of(b) : Maybe<&2, S.Shape>}
  {shape_of(S.SpCmpNe{a, b}) == shape_of(a) : Maybe<&2, S.Shape>}

law truncdiv_is_elementwise:
  for +a: S.Sp
  for +b: S.Sp
  for +premise: {shape_of(a) == shape_of(b) : Maybe<&2, S.Shape>}
  {shape_of(S.SpTruncdiv{a, b}) == shape_of(a) : Maybe<&2, S.Shape>}

law truncmod_is_elementwise:
  for +a: S.Sp
  for +b: S.Sp
  for +premise: {shape_of(a) == shape_of(b) : Maybe<&2, S.Shape>}
  {shape_of(S.SpTruncmod{a, b}) == shape_of(a) : Maybe<&2, S.Shape>}


law store_matches_its_buffer:
  for +buf: S.Sp
  for +val: S.Sp
  for +gate: Maybe<&2, S.Sp>
  for +premise: {shape_of(buf) == shape_of(val) : Maybe<&2, S.Shape>}
  {shape_of(buf) == shape_of(val) : Maybe<&2, S.Shape>}


law max_dim_idempotent:
  for +x: S.Sdim
  {S.Shape.max_dim(x, x) == x : S.Sdim}

law zip_max_idempotent:
  for +ds: List<&2, S.Sdim>
  {S.zip_max(ds, ds) == ds : List<&2, S.Sdim>}

def shape_of(s: S.Sp) -> Maybe<&2, S.Shape>:
  S.Sp.shape(s)

def dtype_of(s: S.Sp) -> Maybe<&2, S.Dt>:
  S.Sp.dtype(s)

def device_of(s: S.Sp) -> Maybe<&2, S.Dev>:
  S.Sp.device(s)

def min_max_of(s: S.Sp) -> Maybe<&2, S.Iv>:
  S.Sp.min_max(s)

def numel_of(s: S.Sp) -> Nat:
  S.dims_prod(S.Sp.shape(s))

def some_of_shape(sh: S.Shape) -> Maybe<&2, S.Shape>:
  Some{sh}

def none_of_shape() -> Maybe<&2, S.Shape>:
  None{}

def some_of(d: S.Dt) -> Maybe<&2, S.Dt>:
  Some{d}

def none_of() -> Maybe<&2, S.Dt>:
  None{}

def some_of_dev(d: S.Dev) -> Maybe<&2, S.Dev>:
  Some{d}

def none_of_dev() -> Maybe<&2, S.Dev>:
  None{}

def some_of_iv(i: S.Iv) -> Maybe<&2, S.Iv>:
  Some{i}

def drop_n(ds: List<&2, S.Sdim>, n: Nat) -> List<&2, S.Sdim>:
  S.drop_n(ds, n)

def prod_of(ds: List<&2, S.Sdim>) -> Nat:
  S.prod(ds)

def reduced_numel(t: S.Sp, n: Nat) -> Nat:
  numel_of(S.SpReduce{t, Nil{}, S.SpInvalid{}, n})

def dims_of.go(m: Maybe<&2, S.Shape>) -> List<&2, S.Sdim>:
  match m:
    case Some{sh}: S.Shape.to_dims(sh)
    case None{}: Nil{}

def dims_of(s: S.Sp) -> List<&2, S.Sdim>:
  dims_of.go(shape_of(s))
