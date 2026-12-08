
# tinygrad/runtime/ops_webgpu.py:94 `bg_entry` calls `dev.create_uniform(x)` (tinygrad/runtime/ops_webgpu.py:202-206 symbol=create_uniform), which

import Base
import ./ops_webgpu.bend as W
import ../helpers.bend as H
import ./support/trace.bend as T

#   SHADER_STAGE_COMPUTE        4  autogen/webgpu.py:2601  WGPUShaderStage_Compute

def SHADER_STAGE_COMPUTE() -> U32: 4
def QUERY_TYPE_TIMESTAMP() -> U32: 2
def MAP_MODE_READ() -> U32: 1
def POWER_PREF_HIGH_PERF() -> U32: 2
def STYPE_SHADER_SOURCE_WGSL() -> U32: 2
def CALLBACK_MODE_WAIT_ANY_ONLY() -> U32: 1

#   QUERY_BUF_BYTES 16  ops_webgpu.py:115  WGPUBufferDescriptor(size=16, usage=...)

def QUERY_BUF_BYTES() -> U32: 16
def QUERY_COUNT() -> U32: 2
def BEGIN_PASS() -> U32: 0
def END_PASS() -> U32: 1
def SUBMIT_COUNT() -> U32: 1
def RESOLVE_COUNT() -> U32: 2

type Bind is Data:
  Bind{n: U32, buf: U32, size: U32}

type TimestampWrites is Data:
  TimestampWrites{qs: U32, first: U32, last: U32}

type Op is Data:
  Instance{timed_wait: U32}
  RequestAdapter{+power: U32, +backend: U32}
  # :172 wgpuAdapterGetFeatures(adapter_res, supported_features)
  ReadFeatures{}
  # :175 wgpuSupportedFeaturesFreeMembers(supported_features)
  FreeFeatures{}
  # :180 wgpuAdapterGetLimits(adapter_res, supported_limits)
  ReadLimits{}
  # :184 AdapterRequestDevice(adapter_res, dev_desc{requiredFeatures, requiredLimits})
  RequestDevice{+feats: List<&2, U32>}
  # :185 wgpuDeviceGetQueue(self.device_res)
  GetQueue{slot: U32}
  # :187 wgpuAdapterRelease(adapter_res)
  ReleaseAdapter{+id: U32}
  # :62, :80, :88, :101 wgpuDevicePushErrorScope(device_res, Validation)
  PushScope{+filter: U32}
  # :64, :84, :91, :102 DevicePopErrorScope(device_res)[1]
  PopScope{}
  # :63 wgpuDeviceCreateShaderModule(device_res, {code, nextInChain: WGSL})
  ShaderModule{+code: String, slot: U32}
  BindGroupLayout{+entries: List<&2, W.Bgl>, visibility: U32, slot: U32}
  PipelineLayout{+id: U32, slot: U32}
  Uniform{+slot: U32, +bytes: List<&2, U32>, is_f32: Bool}
  CreateBuffer{+slot: U32, size: U32, usage: U32}
  WriteBuffer{+buf: U32, +bytes: List<&2, U32>}
  BindGroup{+layout: U32, +entries: List<&2, Bind>, slot: U32}
  ComputePipeline{+layout: U32, +module: U32, +entry: String, slot: U32}
  # :109 wgpuDeviceCreateCommandEncoder(device_res, {})
  CreateEncoder{+slot: U32}
  BeginPass{+enc: U32, ts: Maybe<&2, TimestampWrites>}
  # :114 wgpuDeviceCreateQuerySet(device_res, {type=Timestamp, count=2})
  CreateQuerySet{+slot: U32, ty: U32, count: U32}
    # :121 wgpuComputePassEncoderSetPipeline(compute_pass, pipeline_result)
  SetPipeline{+pipeline: U32}
  # :122 wgpuComputePassEncoderSetBindGroup(compute_pass, 0, bind_group, 0, None)
  SetBindGroup{+group: U32, +bg: U32}
  # :123 wgpuComputePassEncoderDispatchWorkgroups(compute_pass, *global_size)
  Dispatch{+gx: U32, +gy: U32, +gz: U32}
  # :124 wgpuComputePassEncoderEnd(compute_pass)
  EndPass{}
  ResolveQuerySet{+enc: U32, +qs: U32, +dst: U32, count: U32}
  # :128 wgpuCommandEncoderFinish(command_encoder, {})
  Finish{+enc: U32, +slot: U32}
  # :129 wgpuQueueSubmit(queue, 1, [cmd_buf])
  Submit{+slot: U32}
  Release{+id: U32, kind: U32}
  # :215 wgpuCommandEncoderCopyBufferToBuffer(encoder, buf, 0, ret, 0, size)
  CopyBuffer{+enc: U32, +src: U32, +dst: U32, size: U32}
  # :18 BufferMapAsync(buf, WGPUMapMode_Read, 0, size) -- offset the literal 0
  MapAsync{+buf: U32, mode: U32, size: U32}
  # :19 wgpuBufferGetConstMappedRange(buf, 0, size) -- offset the literal 0
  MappedRange{+buf: U32, size: U32}
  # :144 wgpuQuerySetDestroy(query_set)
  DestroyQuerySet{+qs: U32}
  # :197 wgpuBufferDestroy(buf)
  DestroyBuffer{+buf: U32}

type Step is Data:
  Step{k: U32, arg: U32, op: Op}

type Cs is Data:
  Cs{ops: List<&2, Step>, next: U32, wait: Bool, bg: List<&2, Bind>}

def Cs.of() -> Cs: Cs{Nil{}, 0, False{}, Nil{}}

def Cs.ops(c: Cs) -> List<&2, Step>:
  match c:
    case Cs{ops, next, wait, bg}: ops

def Cs.next(c: Cs) -> U32:
  match c:
    case Cs{ops, next, wait, bg}: next

def Cs.last(c: Cs) -> U32: U32.sub(Cs.next(c), 1)

def Cs.wait(c: Cs) -> Bool:
  match c:
    case Cs{ops, next, wait, bg}: wait

def Cs.bg(c: Cs) -> List<&2, Bind>:
  match c:
    case Cs{ops, next, wait, bg}: bg

def Cs.hand(n: U32) -> U32: U32.sub(n, 1)

def Cs.bg_sizes.go(n: Nat, bs: List<&2, Bind>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match bs:
        case Nil{}: acc
        case Bind{bn, buf, size} <> t:
          Cs.bg_sizes.go(m, t, List.append(&2, U32, acc, [size]))

def Cs.bg_sizes(+bs: List<&2, Bind>) -> List<&2, U32>:
  Cs.bg_sizes.go(List.length(&2, Bind, bs), bs, Nil{})

def Cs.bg_ids.go(n: Nat, bs: List<&2, Bind>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match bs:
        case Nil{}: acc
        case Bind{bn, buf, size} <> t:
          Cs.bg_ids.go(m, t, List.append(&2, U32, acc, [bn]))

def Cs.bg_ids(+bs: List<&2, Bind>) -> List<&2, U32>:
  Cs.bg_ids.go(List.length(&2, Bind, bs), bs, Nil{})

def Cs.bg_bufs.go(n: Nat, bs: List<&2, Bind>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match bs:
        case Nil{}: acc
        case Bind{bn, buf, size} <> t: Cs.bg_bufs.go(m, t, List.append(&2, U32, acc, [buf]))

def Cs.bg_bufs(+bs: List<&2, Bind>) -> List<&2, U32>:
  Cs.bg_bufs.go(List.length(&2, Bind, bs), bs, Nil{})

def Bind.n(b: Bind) -> U32:
  match b:
    case Bind{n, buf, size}: n

def Bind.size(b: Bind) -> U32:
  match b:
    case Bind{n, buf, size}: size

def Cs.of_maybe(m: Maybe<&2, Bind>) -> Bind:
  match m:
    case None{}: Bind{0, 0, 0}
    case Some{b}: b

def Cs.or0_one(+bs: List<&2, Bind>) -> Bind:
  Cs.of_maybe(List.get(&2, Bind, bs, 0n))

def Cs.at(+c: Cs, k: U32, arg: U32, op: Op) -> Cs:
  match c:
    case Cs{+ops, next, wait, bg}: Cs{Step{k, arg, op} <> ops, next, wait, bg}

def Cs.mint(+c: Cs) -> Cs:
  match c:
    case Cs{ops, next, wait, bg}: Cs{ops, U32.add(next, 1), wait, bg}

def Cs.wanted(+c: Cs, w: Bool) -> Cs:
  match c:
    case Cs{ops, next, wait, bg}: Cs{ops, next, w, bg}

def Cs.bound(+c: Cs, +b: List<&2, Bind>) -> Cs:
  match c:
    case Cs{ops, next, wait, bg}: Cs{ops, next, wait, b}

def Cs.order.go(n: Nat, ss: List<&2, Step>, acc: List<&2, Step>) -> List<&2, Step>:
  match n:
    case 0n: acc
    case 1n+m:
      match ss:
        case Nil{}: acc
        case s <> t: Cs.order.go(m, t, s <> acc)

def Cs.order(+c: Cs) -> List<&2, Step>:
  Cs.order.go(List.length(&2, Step, Cs.ops(c)), Cs.ops(c), Nil{})

def Cs.calls.go(n: Nat, ss: List<&2, Step>, acc: List<&2, T.Call>) -> List<&2, T.Call>:
  match n:
    case 0n: acc
    case 1n+m:
      match ss:
        case Nil{}: acc
        case Step{k, a, op} <> t: Cs.calls.go(m, t, T.Call{k, a} <> acc)

def Cs.calls(+c: Cs) -> List<&2, T.Call>:
  Cs.calls.go(List.length(&2, Step, Cs.ops(c)), Cs.ops(c), Nil{})

def Cs.len(c: Cs) -> U32: U32.from_nat(List.length(&2, Step, Cs.ops(c)))

def Cs.of_calls(n: U32) -> U32: n

def Cs.count.go(n: Nat, +k: U32, ss: List<&2, Step>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match ss:
        case Nil{}: got
        case Step{kk, aa, op} <> t:
          Cs.count.go(m, k, t, U32.add(got, Bool.to_u32(U32.is_eq(kk, k))))

def Cs.count_of_wait.go(n: Nat, +which: U32, ss: List<&2, Step>, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match ss:
        case Nil{}: got
        case Step{k, a, op} <> t:
          Cs.count_of_wait.go(m, which, t,
            U32.add(got, Bool.to_u32(Bool.and(U32.is_eq(k, W.CALL_WAIT()),
                                              U32.is_eq(a, which)))))

def Cs.count_of_wait(+c: Cs, which: U32) -> U32:
  Cs.count_of_wait.go(List.length(&2, Step, Cs.ops(c)), which, Cs.ops(c), 0)

def Cs.count(k: U32, +c: Cs) -> U32:
  Cs.count.go(List.length(&2, Step, Cs.ops(c)), k, Cs.ops(c), 0)

# DEVICE INIT, ops_webgpu.py:11 then :166-190, in `dev.init`'s order. `dev.init`

def Cs.instance() -> Cs: Cs.at(Cs.of(), W.CALL_CREATE, W.OBJ_INSTANCE,
                               Instance{CALLBACK_MODE_WAIT_ANY_ONLY()})

def Cs.adapter(+c: Cs, backend_name: String) -> Cs:
  Cs.at(c, W.CALL_WAIT, W.SYNC_REQUEST_ADAPTER,
        RequestAdapter{POWER_PREF_HIGH_PERF(), W.backend_of(backend_name)})

# :172 wgpuAdapterGetFeatures(adapter_res, supported_features)
def Cs.features(+c: Cs) -> Cs: Cs.at(c, W.CALL_GET_FEATURES, 0, ReadFeatures{})

# :175 wgpuSupportedFeaturesFreeMembers(supported_features)
def Cs.features_free(+c: Cs) -> Cs: Cs.at(c, W.CALL_FREE_FEATURES, 0, FreeFeatures{})

# :180 wgpuAdapterGetLimits(adapter_res, supported_limits)
def Cs.limits(+c: Cs) -> Cs: Cs.at(c, W.CALL_GET_LIMITS, 0, ReadLimits{})

# :184 AdapterRequestDevice(adapter_res, dev_desc) -> self.device_res.
def Cs.device(+c: Cs, +feats: List<&2, U32>) -> Cs:
  Cs.at(c, W.CALL_WAIT, W.SYNC_REQUEST_DEVICE, RequestDevice{feats})

# :185 wgpuDeviceGetQueue(self.device_res)
def Cs.queue(+c: Cs) -> Cs:
  match c:
    case Cs{ops, next, wait, bg}: Cs.at(Cs{ops, next, wait, bg}, W.CALL_CREATE, W.OBJ_QUEUE,
                                       GetQueue{next})

def Cs.adapter_release(+c: Cs, id: U32) -> Cs:
  Cs.at(c, W.CALL_RELEASE, W.OBJ_ADAPTER, ReleaseAdapter{id})

def Cs.init(backend_name: String, +feats: List<&2, U32>) -> Cs:
  a = Cs.adapter(Cs.instance(), backend_name)
  +d = Cs.device(Cs.limits(Cs.features_free(Cs.features(a))), feats)
  Cs.adapter_release(Cs.queue(d), Cs.next(d))

# ONE PROGRAM CALL, ops_webgpu.py:53-64 then :69-147. Every step names its Python

def Cs.push(+c: Cs) -> Cs:
  Cs.at(c, W.CALL_PUSH, W.FILTER_VALIDATION, PushScope{W.FILTER_VALIDATION()})

def Cs.pop(+c: Cs) -> Cs: Cs.at(c, W.CALL_POP, W.FILTER_VALIDATION, PopScope{})

def Cs.shader(+c: Cs, code: String) -> Cs:
  +m = Cs.mint(c)
  Cs.at(Cs.at(Cs.push(m), W.CALL_CREATE, W.OBJ_SHADER_MODULE,
             ShaderModule{code, Cs.last(m)}), W.CALL_POP, W.FILTER_VALIDATION, PopScope{})

def Cs.layout(+c: Cs, +nbufs: U32, nvals: U32) -> Cs:
  +m = Cs.mint(c)
  Cs.at(Cs.at(Cs.push(m), W.CALL_CREATE, W.OBJ_BIND_GROUP_LAYOUT,
             BindGroupLayout{W.bgl.of(nbufs, nvals), SHADER_STAGE_COMPUTE(),
                            Cs.last(m)}), W.CALL_POP, W.FILTER_VALIDATION, PopScope{})

def Cs.playout(+c: Cs, id: U32) -> Cs:
  +m = Cs.mint(c)
  Cs.at(Cs.at(Cs.push(m), W.CALL_CREATE, W.OBJ_PIPELINE_LAYOUT,
             PipelineLayout{id, Cs.last(m)}), W.CALL_POP, W.FILTER_VALIDATION, PopScope{})

def Cs.entry(+c: Cs, +n: U32, is_buf: Bool, size: U32, caller: U32, +val: U32) -> Cs:
  match is_buf:
    case True{}: Cs.bound(c, List.append(&2, Bind, Cs.bg(c), [Bind{n, caller, size}]))
    case False{}:
      +m = Cs.mint(c)
      +d = Cs.at(m, W.CALL_CREATE, W.OBJ_BUFFER,
                 Uniform{Cs.last(m), W.dev.uniform_bytes(val), U32.is_eq(n, 0)})
      Cs.bound(d, List.append(&2, Bind, Cs.bg(d), [Bind{n, Cs.last(d), size}]))

def Cs.or0(m: Maybe<&2, U32>) -> U32:
  match m:
    case None{}: 0
    case Some{v}: v

def Cs.buf_id(m: Maybe<&2, W.Buf>) -> U32:
  match m:
    case None{}: 0
    case Some{b}: W.Buf.id(b)

def Cs.caller(i: U32, is_buf: Bool, +bs: List<&2, W.Buf>) -> U32:
  Bool.pick(U32, is_buf,
    Cs.buf_id(List.get(&2, W.Buf, bs, Nat.sub(U32.to_nat(i), 1n))), 0)

def Cs.bind.go(n: Nat, +i: U32, +ss: List<&2, W.Slot>, +bs: List<&2, W.Buf>,
               +vs: List<&2, U32>, +c: Cs) -> Cs:
  match n:
    case 0n: c
    case 1n+m:
      match ss:
        case Nil{}: c
        case W.Slot{is_buf, size} <> t:
          Cs.bind.go(m, U32.add(i, 1), t, bs,
                     Bool.pick(List<&2, U32>, Bool.or(is_buf, U32.is_eq(i, 0)), vs,
                       List.drop(&2, U32, vs, 1n)),
                     Cs.entry(c, i, is_buf, size, Cs.caller(i, is_buf, bs),
                              Cs.or0(List.get(&2, U32, vs, 0n))))

def Cs.group(+c: Cs, layout: U32) -> Cs:
  +entries = Cs.bg(c)
  +m = Cs.mint(c)
  Cs.at(Cs.at(Cs.push(m), W.CALL_CREATE, W.OBJ_BIND_GROUP,
             BindGroup{layout, entries, Cs.last(m)}), W.CALL_POP,
       W.FILTER_VALIDATION, PopScope{})

def Cs.pipeline(+c: Cs, layout: U32, module: U32, +entry: String) -> Cs:
  +m = Cs.mint(c)
  Cs.at(m, W.CALL_WAIT, W.SYNC_CREATE_PIPELINE,
        ComputePipeline{layout, module, entry, Cs.last(m)})

# :109 -- CreateCommandEncoder(device_res, WGPUCommandEncoderDescriptor()).
def Cs.encoder(+c: Cs) -> Cs:
  +m = Cs.mint(c)
  Cs.at(m, W.CALL_CREATE, W.OBJ_COMMAND_ENCODER, CreateEncoder{Cs.last(m)})

# QUERY SET FIRST -- MEASURED against `ops_webgpu.py:113` then `:115`, and
def Cs.query.on(+c: Cs) -> Cs:
  +q = Cs.mint(c)
  +b = Cs.mint(q)
  Cs.at(Cs.at(b, W.CALL_CREATE, W.OBJ_QUERY_SET,
              CreateQuerySet{Cs.last(q), QUERY_TYPE_TIMESTAMP(), QUERY_COUNT()}),
        W.CALL_CREATE, W.OBJ_BUFFER,
        CreateBuffer{Cs.last(b), QUERY_BUF_BYTES(),
                     U32.or(W.USAGE_QUERY_RESOLVE(), W.USAGE_COPY_SRC())})

def Cs.query.at(wait: Bool, +c: Cs) -> Cs:
  match wait:
    case False{}: c
    case True{}: Cs.query.on(c)

def Cs.query(+c: Cs) -> Cs: Cs.query.at(Cs.wait(c), c)

def Cs.ts.at(wait: Bool, tw: TimestampWrites) -> Maybe<&2, TimestampWrites>:
  Bool.pick(Maybe<&2, TimestampWrites>, wait, Some{tw}, None{})

def Cs.begin(+c: Cs, enc: U32, qs: U32) -> Cs:
  Cs.at(c, W.CALL_BEGIN, 0,
        BeginPass{enc, Cs.ts.at(Cs.wait(c), TimestampWrites{qs, BEGIN_PASS(), END_PASS()})})

def Cs.set(+c: Cs, pipeline: U32, bg: U32) -> Cs:
  Cs.at(Cs.at(c, W.CALL_SET_PIPELINE, 0, SetPipeline{pipeline}),
        W.CALL_SET_BIND_GROUP, W.BIND_GROUP_INDEX(), SetBindGroup{W.BIND_GROUP_INDEX(), bg})

def Cs.dispatch(+c: Cs, +gx: U32, gy: U32, gz: U32) -> Cs:
  Cs.at(c, W.CALL_DISPATCH, gx, Dispatch{gx, gy, gz})

# :124 -- End(compute_pass)
def Cs.end(+c: Cs) -> Cs: Cs.at(c, W.CALL_END, 0, EndPass{})

def Cs.resolve.at(wait: Bool, +c: Cs, enc: U32, qs: U32, dst: U32) -> Cs:
  match wait:
    case False{}: c
    case True{}: Cs.at(c, W.CALL_RESOLVE, W.QUERY_COUNT(),
                       ResolveQuerySet{enc, qs, dst, RESOLVE_COUNT()})

def Cs.resolve(+c: Cs, enc: U32, qs: U32, dst: U32) -> Cs:
  Cs.resolve.at(Cs.wait(c), c, enc, qs, dst)

def Cs.finish(+c: Cs, enc: U32) -> Cs:
  +minted = Cs.mint(c)
  Cs.at(Cs.at(minted, W.CALL_FINISH, SUBMIT_COUNT(), Finish{enc, Cs.last(minted)}),
        W.CALL_SUBMIT, SUBMIT_COUNT(), Submit{Cs.last(minted)})

type Rel is Data:
  Rel{kind: U32, id: U32}

def Cs.release.go(n: Nat, +ids: List<&2, Rel>, acc: List<&2, Step>) -> List<&2, Step>:
  match n:
    case 0n: acc
    case 1n+m:
      match ids:
        case Nil{}: acc
        case Rel{kind, id} <> t:
          Cs.release.go(m, t, Step{W.CALL_RELEASE, kind, Release{id, kind}} <> acc)

def Cs.release.ids(+bgl: U32, +pl: U32, +bg: U32, +pipe: U32, +enc: U32,
                   +pass: U32, +cb: U32) -> List<&2, Rel>:
  [Rel{W.OBJ_BIND_GROUP_LAYOUT(), bgl}, Rel{W.OBJ_PIPELINE_LAYOUT(), pl},
   Rel{W.OBJ_BIND_GROUP(), bg}, Rel{W.OBJ_COMPUTE_PIPELINE(), pipe},
   Rel{W.OBJ_COMMAND_ENCODER(), enc}, Rel{W.OBJ_COMPUTE_PASS(), pass},
   Rel{W.OBJ_COMMAND_BUFFER(), cb}]

def Cs.release(+c: Cs, +ids: List<&2, Rel>) -> Cs:
  match c:
    case Cs{ops, next, wait, bg}:
      Cs{Cs.release.go(List.length(&2, Rel, ids), ids, ops), next, wait, bg}

def Cs.readable(+c: Cs, src: U32, +size: U32) -> Cs:
  +stage = Cs.mint(c)
  +enc = Cs.mint(stage)
  +buf = Cs.mint(enc)
  d = Cs.at(Cs.at(Cs.at(Cs.at(Cs.at(stage, W.CALL_CREATE, W.OBJ_BUFFER,
                            CreateBuffer{Cs.last(stage), size, W.copy.readable_usage()}),
                      W.CALL_CREATE, W.OBJ_COMMAND_ENCODER, CreateEncoder{Cs.last(enc)}),
                 W.CALL_COPY, size, CopyBuffer{Cs.last(enc), src, Cs.last(stage), size}),
               W.CALL_FINISH, SUBMIT_COUNT(), Finish{Cs.last(enc), Cs.last(buf)}),
             W.CALL_SUBMIT, SUBMIT_COUNT(), Submit{Cs.last(buf)})
  +e2 = Cs.mint(d)
  Cs.at(Cs.at(e2, W.CALL_RELEASE, W.OBJ_COMMAND_BUFFER,
              Release{Cs.last(buf), W.OBJ_COMMAND_BUFFER()}),
        W.CALL_RELEASE, W.OBJ_COMMAND_ENCODER,
        Release{Cs.last(enc), W.OBJ_COMMAND_ENCODER()})

def Cs.read(+c: Cs, +buf: U32, +size: U32) -> Cs:
  Cs.at(Cs.at(Cs.at(c, W.CALL_WAIT, W.SYNC_MAP_ASYNC,
                    MapAsync{buf, MAP_MODE_READ(), size}),
              W.CALL_MAP_ASYNC, W.copy.readable_usage(),
              MapAsync{buf, MAP_MODE_READ(), size}),
        W.CALL_MAPPED_RANGE, size, MappedRange{buf, size})

def Cs.free.at(mapped: Bool, +buf: U32, +c: Cs) -> Cs:
  match mapped:
    case True{}:
      Cs.at(Cs.at(Cs.at(c, W.CALL_UNMAP, W.OBJ_BUFFER, Release{buf, W.OBJ_BUFFER()}),
                  W.CALL_DESTROY, W.OBJ_BUFFER, DestroyBuffer{buf}),
            W.CALL_RELEASE, W.OBJ_BUFFER, Release{buf, W.OBJ_BUFFER()})
    case False{}:
      Cs.at(Cs.at(c, W.CALL_DESTROY, W.OBJ_BUFFER, DestroyBuffer{buf}),
            W.CALL_RELEASE, W.OBJ_BUFFER, Release{buf, W.OBJ_BUFFER()})

def Cs.free(+c: Cs, buf: U32, map_state: U32) -> Cs:
  Cs.free.at(U32.is_eq(map_state, W.MAP_MAPPED()), buf, c)

def Cs.timing.on(+c: Cs, +qs: U32, +qbuf: U32) -> Cs:
  +r = Cs.readable(c, qbuf, QUERY_BUF_BYTES())
  +tmp = Cs.next(c)
  m = Cs.read(r, tmp, QUERY_BUF_BYTES())
  d = Cs.free(m, tmp, W.MAP_UNMAPPED())
  e = Cs.free(d, qbuf, W.MAP_UNMAPPED())
  f = Cs.at(e, W.CALL_DESTROY_QUERY_SET, W.OBJ_QUERY_SET, DestroyQuerySet{qs})
  Cs.at(f, W.CALL_RELEASE, W.OBJ_QUERY_SET, Release{qs, W.OBJ_QUERY_SET()})
def Cs.timing.at(wait: Bool, +c: Cs, +qs: U32, +qbuf: U32) -> Cs:
  match wait:
    case False{}: c
    case True{}: Cs.timing.on(c, qs, qbuf)

def Cs.timing(+c: Cs, +qs: U32, +qbuf: U32) -> Cs: Cs.timing.at(Cs.wait(c), c, qs, qbuf)


def Cs.call(+bs: List<&2, W.Buf>, +nvals: Nat, +vals: List<&2, U32>, gx: U32, gy: U32,
            gz: U32, want: Bool, +feats: List<&2, U32>, +entry: String,
            +code: String) -> Cs:
  nbufs = U32.from_nat(List.length(&2, W.Buf, bs))
  nvals_u = U32.from_nat(nvals)
  +c1 = Cs.shader(Cs.wanted(Cs.of(), W.prog.wants_wait(want, feats)), code)
  +module = Cs.last(c1)
  # :80-102 -- layout, pipeline layout, the bind group entries, the bind group.
  +c2 = Cs.layout(c1, nbufs, nvals_u)
  +bgl = Cs.last(c2)
  +c3 = Cs.playout(c2, bgl)
  +pl = Cs.last(c3)
  # the fold's fuel is `1 + len(bufs) + len(vals)` (:77's entryCount), as a Nat.
  +c4 = Cs.bind.go(Nat.add(Nat.add(1n, List.length(&2, W.Buf, bs)), nvals), 0,
                   W.slots(bs, nvals), bs, vals, c3)
  +c5 = Cs.group(c4, bgl)
  +bg = Cs.last(c5)
  # :105-107 the pipeline -- a FUTURE, so no error scope -- then :109 the encoder.
  +c6 = Cs.pipeline(c5, pl, module, entry)
  +pipe = Cs.last(c6)
  +c7 = Cs.encoder(c6)
  +enc = Cs.last(c7)
  +c8 = Cs.query(c7)
  +qbuf = Cs.hand(Cs.next(c8))
  +qs = U32.sub(qbuf, 1)
  # :120 begin, :121-124 set, dispatch, end.
  +c9 = Cs.begin(c8, enc, qs)
  +c10 = Cs.set(c9, pipe, bg)
  +c11 = Cs.dispatch(c10, gx, gy, gz)
  +c12 = Cs.end(c11)
  # :126 `if wait:` resolve, then :128-129 finish and submit.
  +c13 = Cs.resolve(c12, enc, qs, qbuf)
  +c14 = Cs.finish(c13, enc)
  +cb = Cs.last(c14)
  # :132-138 the seven releases, in CREATION order.
  +c15 = Cs.release(c14, Cs.release.ids(bgl, pl, bg, pipe, enc, W.OBJ_QUERY_SET(), cb))
  # :140-145 `if wait:` the staging read, the map, both frees, the query set.
  Cs.timing(c15, qs, qbuf)

def METAL() -> String: "WGPUBackendType_Metal"
def BOTH() -> List<&2, U32>: [W.FEATURE_TIMESTAMP_QUERY(), W.FEATURE_SHADER_F16()]
def F16() -> List<&2, U32>: [W.FEATURE_SHADER_F16()]
def CODE() -> String: "k"

def ONE() -> List<&2, U32>: [7]

def bufs.go(n: Nat, +id: U32, szs: List<&2, U32>, acc: List<&2, W.Buf>) -> List<&2, W.Buf>:
  match n:
    case 0n: List.reverse(&2, W.Buf, acc)
    case 1n+m:
      match szs:
        case Nil{}: List.reverse(&2, W.Buf, acc)
        case s <> t: bufs.go(m, U32.add(id, 1), t, W.Buf{id, s} <> acc)

def bufs3() -> List<&2, W.Buf>: bufs.go(3n, 100, [64, 64, 64], Nil{})

def fx(want: Bool) -> Cs: Cs.call(bufs3(), 1n, ONE(), 8, 1, 1, want, BOTH(), CODE(), "BODY")
def fx_nowait() -> Cs: fx(False{})

def fx_real_init() -> W.Dev: W.dev.init(METAL(), BOTH())

def fx_real_pass(+want: Bool) -> W.Pass:
  W.prog.init(CODE(), W.Dev.at(fx_real_init(), W.Tr.reset(W.Dev.tr(fx_real_init()))))

def fx_real(+want: Bool) -> W.Pass:
  W.prog.call(bufs3(), 1, 8, 1, 1, 4, want, fx_real_pass(want))

def Cs.mints(op: Op) -> Bool:
  match op:
    case ShaderModule{code, slot}: True{}
    case BindGroupLayout{entries, visibility, slot}: True{}
    case PipelineLayout{id, slot}: True{}
    case Uniform{slot, bytes, is_f32}: True{}
    case BindGroup{layout, entries, slot}: True{}
    case ComputePipeline{layout, module, entry, slot}: True{}
    case CreateEncoder{slot}: True{}
    case CreateQuerySet{slot, ty, count}: True{}
    case CreateBuffer{slot, size, usage}: True{}
    case Finish{enc, slot}: True{}
    case Submit{slot}: True{}
    case GetQueue{slot}: True{}
    case _: False{}

def Cs.slot(op: Op) -> U32:
  match op:
    case ShaderModule{code, slot}: slot
    case BindGroupLayout{entries, visibility, slot}: slot
    case PipelineLayout{id, slot}: slot
    case Uniform{slot, bytes, is_f32}: slot
    case BindGroup{layout, entries, slot}: slot
    case ComputePipeline{layout, module, entry, slot}: slot
    case CreateEncoder{slot}: slot
    case CreateQuerySet{slot, ty, count}: slot
    case CreateBuffer{slot, size, usage}: slot
    case Finish{enc, slot}: slot
    case Submit{slot}: slot
    case GetQueue{slot}: slot
    case _: 0

def Cs.slot_of(+op: Op, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, Cs.mints(op), List.append(&2, U32, acc, [Cs.slot(op)]), acc)

def Cs.slots.go(n: Nat, ss: List<&2, Step>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: List.reverse(&2, U32, acc)
    case 1n+m:
      match ss:
        case Nil{}: List.reverse(&2, U32, acc)
        case Step{k, a, op} <> t: Cs.slots.go(m, t, Cs.slot_of(op, acc))

def Cs.slots(+c: Cs) -> List<&2, U32>:
  Cs.slots.go(List.length(&2, Step, Cs.ops(c)), Cs.ops(c), Nil{})

def Cs.first_slot(+c: Cs) -> U32: Cs.or0(List.get(&2, U32, Cs.slots(c), 0n))

def Cs.append4(+acc: List<&2, U32>, +bs: List<&2, U32>) -> List<&2, U32>:
  List.append(&2, U32, List.append(&2, U32,
    List.append(&2, U32,
      List.append(&2, U32, acc, [Cs.or0(List.get(&2, U32, bs, 0n))]),
      [Cs.or0(List.get(&2, U32, bs, 1n))]),
    [Cs.or0(List.get(&2, U32, bs, 2n))]),
    [Cs.or0(List.get(&2, U32, bs, 3n))])

def Cs.uniform_bytes.go(n: Nat, ss: List<&2, Step>, +acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match ss:
        case Nil{}: acc
        case Step{k, a, Uniform{slot, bytes, is_f32}} <> t:
          Cs.uniform_bytes.go(m, t, Bool.pick(List<&2, U32>, is_f32, acc,
                                 Cs.append4(acc, bytes)))
        case Step{k, a, op} <> t: Cs.uniform_bytes.go(m, t, acc)

def Cs.uniform_bytes(+c: Cs) -> List<&2, U32>:
  Cs.uniform_bytes.go(List.length(&2, Step, Cs.ops(c)), Cs.ops(c), Nil{})

def Cs.dupe_of.go(n: Nat, xs: List<&2, U32>, +seen: List<&2, U32>, +got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match xs:
        case Nil{}: got
        case +x <> t:
          Cs.dupe_of.go(m, t, List.append(&2, U32, seen, [x]),
            Bool.pick(U32, List.contains(~U32, ~U32.is_eq, seen, x), x, got))

def Cs.monotone.go(n: Nat, xs: List<&2, U32>, +last: U32, bad: Bool) -> Bool:
  match n:
    case 0n: Bool.not(bad)
    case 1n+m:
      match xs:
        case Nil{}: Bool.not(bad)
        case +x <> t: Cs.monotone.go(m, t, x, Bool.or(bad, U32.is_lt(x, last)))

def Cs.monotone(+xs: List<&2, U32>) -> Bool:
  Cs.monotone.go(List.length(&2, U32, xs), xs, 0, False{})


def Cs.dupe_of(+xs: List<&2, U32>) -> U32:
  Cs.dupe_of.go(List.length(&2, U32, xs), xs, Nil{}, 0)

