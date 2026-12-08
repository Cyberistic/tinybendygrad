
#   tinygrad/runtime/ops_webgpu.py:12 `instance`      ported  `dev.create_instance` symbol=instance
import Base
import ../helpers.bend as H
import ./support/trace.bend as T


def OBJ_INSTANCE() -> U32: 0
def OBJ_ADAPTER() -> U32: 1
def OBJ_QUEUE() -> U32: 3
def OBJ_SHADER_MODULE() -> U32: 4
def OBJ_BIND_GROUP_LAYOUT() -> U32: 5
def OBJ_PIPELINE_LAYOUT() -> U32: 6
def OBJ_BIND_GROUP() -> U32: 7
def OBJ_COMPUTE_PIPELINE() -> U32: 8
def OBJ_COMMAND_ENCODER() -> U32: 9
def OBJ_COMPUTE_PASS() -> U32: 10
def OBJ_COMMAND_BUFFER() -> U32: 11
def OBJ_QUERY_SET() -> U32: 12
def OBJ_BUFFER() -> U32: 13

def CALL_CREATE() -> U32: 0
def CALL_WAIT() -> U32: 1
def CALL_RELEASE() -> U32: 2
def CALL_PUSH() -> U32: 3
def CALL_POP() -> U32: 4
def CALL_MAP_ASYNC() -> U32: 5
def CALL_MAPPED_RANGE() -> U32: 6
def CALL_WRITE() -> U32: 7
def CALL_COPY() -> U32: 8
def CALL_BEGIN() -> U32: 9
def CALL_SET_PIPELINE() -> U32: 10
def CALL_SET_BIND_GROUP() -> U32: 11
def CALL_DISPATCH() -> U32: 12
def CALL_END() -> U32: 13
def CALL_RESOLVE() -> U32: 14
def CALL_FINISH() -> U32: 15
def CALL_SUBMIT() -> U32: 16
def CALL_UNMAP() -> U32: 17
def CALL_DESTROY() -> U32: 18
def CALL_DESTROY_QUERY_SET() -> U32: 19
def CALL_GET_FEATURES() -> U32: 20
def CALL_FREE_FEATURES() -> U32: 21
def CALL_GET_LIMITS() -> U32: 22

# the six `synchronous`-wrapped calls, :45-50.
def SYNC_MAP_ASYNC() -> U32: 1
def SYNC_POP_ERROR_SCOPE() -> U32: 2
def SYNC_CREATE_PIPELINE() -> U32: 3
def SYNC_REQUEST_ADAPTER() -> U32: 4
def SYNC_REQUEST_DEVICE() -> U32: 5
def SYNC_WORK_DONE() -> U32: 6

# has_emsg, :45-50. TRUE for 1,3,4,5; FALSE for 2,6.
def SYNC_HAS_EMSG() -> U32: 1
def SYNC_NO_EMSG() -> U32: 2

# the :41 collapse.
def SYNC_NONE() -> U32: 0
def SYNC_ONE() -> U32: 1
def SYNC_MANY() -> U32: 2

def SYNC_MISSING() -> String: "None"

def BIND_UNIFORM() -> U32: 1
def BIND_STORAGE() -> U32: 2
def FILTER_VALIDATION() -> U32: 1
def MAP_UNMAPPED() -> U32: 1
def MAP_MAPPED() -> U32: 3
def FEATURE_TIMESTAMP_QUERY() -> U32: 3
def FEATURE_SHADER_F16() -> U32: 8
def USAGE_MAP_READ() -> U32: 1
def USAGE_COPY_SRC() -> U32: 4
def USAGE_COPY_DST() -> U32: 8
def USAGE_UNIFORM() -> U32: 64
def USAGE_STORAGE() -> U32: 128
def USAGE_QUERY_RESOLVE() -> U32: 512
def STATUS_SUCCESS() -> U32: 1
def BIND_GROUP_INDEX() -> U32: 0
def UNIFORM_SIZE() -> U32: 4
def QUERY_COUNT() -> U32: 2
def QUERY_BUF_SIZE() -> U32: 16


# ops_webgpu.py:163 `BufferStorage` reduced to the two fields this file reads:
type Buf is Data:
  Buf{id: U32, size: U32}

type Bgl is Data:
  Bgl{binding: U32, ty: U32}

type Slot is Data:
  Slot{is_buf: Bool, size: U32}

type Tr is Data:
  Tr{calls: List<&2, T.Call>, next: U32, depth: U32, bad_at: U32, popn: U32,
     refused: Bool}

type Made is Data:
  Made{buf: Buf, t: Tr}

# ops_webgpu.py:165 WebGpuDevice, only the fields ops_webgpu.py itself writes.
type Dev is Data:
  Dev{instance: U32, adapter: U32, device_res: U32, queue: U32,
      features: List<&2, U32>, backend: U32, nrequired: U32, arch: String, t: Tr}

type Pass is Data:
  Pass{module: U32, entry: String, feats: List<&2, U32>, ls: U32, nentries: U32,
       sizes: List<&2, U32>, gx: U32, gy: U32, gz: U32, wait: Bool, t: Tr}


def Tr.of() -> Tr: Tr{Nil{}, 0, 0, 0, 0, False{}}

def Tr.calls(t: Tr) -> List<&2, T.Call>:
  match t:
    case Tr{calls, next, depth, bad_at, popn, refused}: calls

def Tr.next(t: Tr) -> U32:
  match t:
    case Tr{calls, next, depth, bad_at, popn, refused}: next

def Tr.depth(t: Tr) -> U32:
  match t:
    case Tr{calls, next, depth, bad_at, popn, refused}: depth

def Tr.refused(t: Tr) -> Bool:
  match t:
    case Tr{calls, next, depth, bad_at, popn, refused}: refused

def Tr.fail_at(t: Tr, n: U32) -> Tr:
  match t:
    case Tr{calls, next, depth, bad_at, popn, refused}:
      Tr{calls, next, depth, n, popn, refused}

def Tr.reset(t: Tr) -> Tr:
  match t:
    case Tr{calls, next, depth, bad_at, popn, refused}:
      Tr{Nil{}, 0, 0, bad_at, popn, False{}}

def Tr.here(t: Tr) -> U32: Tr.next(t)

def Tr.emit.go(+refused: Bool, k: U32, arg: U32, +calls: List<&2, T.Call>,
               +next: U32, depth: U32, bad_at: U32, popn: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{k, arg}])),
     Bool.pick(U32, refused, next, U32.add(next, 1)), depth, bad_at, popn,
     refused}

def Tr.emit(k: U32, arg: U32, t: Tr) -> Tr:
  match t:
    case Tr{calls, next, depth, bad_at, popn, refused}:
      Tr.emit.go(refused, k, arg, calls, next, depth, bad_at, popn)

# ops_webgpu.py:80 `wgpuDevicePushErrorScope(self.dev.device_res, Validation)`.
def Tr.push(t: Tr) -> Tr:
  match t:
    case Tr{+calls, next, +depth, bad_at, popn, +refused}:
      Tr{Bool.pick(List<&2, T.Call>, refused, calls,
                   List.append(&2, T.Call, calls, [T.Call{CALL_PUSH, FILTER_VALIDATION}])),
         next, Bool.pick(U32, refused, depth, U32.add(depth, 1)), bad_at, popn, refused}

# ops_webgpu.py:64,84,91,102 `self.dev.pop_error()` = `DevicePopErrorScope(
def Tr.pop.hit(bad_at: U32, popn: U32, refused: Bool) -> Bool:
  Bool.or(refused, U32.is_eq(U32.add(popn, 1), bad_at))

def Tr.pop.go(+refused: Bool, +calls: List<&2, T.Call>, next: U32, +depth: U32,
             +bad_at: U32, +popn: U32) -> Tr:
  Tr{Bool.pick(List<&2, T.Call>, refused, calls,
               List.append(&2, T.Call, calls, [T.Call{CALL_POP, FILTER_VALIDATION}])),
     next, Bool.pick(U32, refused, depth, U32.sub(depth, 1)), bad_at,
     Bool.pick(U32, refused, popn, U32.add(popn, 1)),
     Tr.pop.hit(bad_at, popn, refused)}

def Tr.pop(t: Tr) -> Tr:
  match t:
    case Tr{+calls, next, +depth, +bad_at, +popn, +refused}:
      Tr.pop.go(refused, calls, next, depth, bad_at, popn)




def u32_list_eq(+a: List<&2, U32>, +b: List<&2, U32>) -> Bool:
  Bool.and(U32.is_eq(U32.from_nat(List.length(&2, U32, a)),
                     U32.from_nat(List.length(&2, U32, b))), H.u32_list_eq(a, b))

def str_eq.go(a: List<&2, String>, b: List<&2, String>, bad: Bool) -> Bool:
  match a:
    case Nil{}: Bool.not(bad)
    case x <> t:
      match b:
        case Nil{}: False{}
        case y <> u: str_eq.go(t, u, Bool.or(bad, Bool.not(String.eq(x, y))))

# ops_webgpu.py:10 -- `backend_types = {v: k for k, v in

def backend_names() -> List<&2, String>:
  ["WGPUBackendType_Undefined", "WGPUBackendType_Null", "WGPUBackendType_WebGPU",
   "WGPUBackendType_D3D11", "WGPUBackendType_D3D12", "WGPUBackendType_Metal",
   "WGPUBackendType_Vulkan", "WGPUBackendType_OpenGL", "WGPUBackendType_OpenGLES"]

def backend_of.put(s: String, h: String, at: U32, got: U32) -> U32:
  Bool.pick(U32, String.eq(h, s), at, got)

def backend_of.go(n: Nat, +s: String, ns: List<&2, String>, +at: U32, got: U32) -> U32:
  match n:
    case 0n: got
    case 1n+m:
      match ns:
        case Nil{}: got
        case h <> t: backend_of.go(m, s, t, U32.add(at, 1), backend_of.put(s, h, at, got))

def backend_of(s: String) -> U32:
  backend_of.go(List.length(&2, String, backend_names()), s, backend_names(), 0, 0)

# ops_webgpu.py:23-43 -- `synchronous`, the future-to-synchronous protocol. See

def sync_name.map_async2() -> String: "WGPUBufferMapAsyncStatus_InstanceDropped"
def sync_name.pop2() -> String: "WGPUPopErrorScopeStatus_InstanceDropped"
def sync_name.pipeline2() -> String: "WGPUCreatePipelineAsyncStatus_InstanceDropped"
def sync_name.adapter2() -> String: "WGPURequestAdapterStatus_InstanceDropped"
def sync_name.device2() -> String: "WGPURequestDeviceStatus_InstanceDropped"
def sync_name.workdone2() -> String: "WGPUQueueWorkDoneStatus_InstanceDropped"

def sync_name.two.at(which: Nat) -> String:
  match which:
    case 1n: sync_name.map_async2()
    case 2n: sync_name.pop2()
    case 3n: sync_name.pipeline2()
    case 4n: sync_name.adapter2()
    case 5n: sync_name.device2()
    case _: sync_name.workdone2()

def sync_name.two(which: U32) -> String: sync_name.two.at(U32.to_nat(which))

def sync_name.map_async3() -> String: "WGPUBufferMapAsyncStatus_ValidationError"
def sync_name.pop3() -> String: SYNC_MISSING()
def sync_name.pipeline3() -> String: "WGPUCreatePipelineAsyncStatus_ValidationError"
def sync_name.adapter3() -> String: "WGPURequestAdapterStatus_Unavailable"
def sync_name.device3() -> String: "WGPURequestDeviceStatus_Error"
def sync_name.workdone3() -> String: "WGPUQueueWorkDoneStatus_Error"

def sync_name.three.at(which: Nat) -> String:
  match which:
    case 1n: sync_name.map_async3()
    case 2n: sync_name.pop3()
    case 3n: sync_name.pipeline3()
    case 4n: sync_name.adapter3()
    case 5n: sync_name.device3()
    case _: sync_name.workdone3()

def sync_name.three(which: U32) -> String: sync_name.three.at(U32.to_nat(which))

def UNDER() -> Char: Char.from_u32(95)

def sync_us.go(n: Nat, +pos: U32, +at: U32, cs: List<&2, Char>) -> U32:
  match n:
    case 0n: at
    case 1n+m:
      match cs:
        case Nil{}: at
        case h <> t: sync_us.go(m, U32.add(pos, 1),
          Bool.pick(U32, Char.is_eq(h, UNDER()), U32.add(pos, 1), at), t)

def sync_us.at(n: Nat, cs: List<&2, Char>) -> U32: sync_us.go(n, 0, 0, cs)

def sync_us(+cs: List<&2, Char>) -> U32: sync_us.at(List.length(&2, Char, cs), cs)

def sync_tail(+s: String) -> String: String.drop(s, U32.to_nat(sync_us(String.to_list(s))))

def sync_name.of.err(+which: U32, status: U32) -> String:
  Bool.pick(String, U32.is_eq(status, 2), sync_name.two(which), sync_name.three(which))

def sync_name.of(+which: U32, +status: U32) -> String:
  Bool.pick(String, U32.is_eq(status, STATUS_SUCCESS()), "Success", sync_name.of.err(which, status))

# ops_webgpu.py:11, :166-190 -- device init. The order is the ported structure

def Dev.at(d: Dev, t: Tr) -> Dev:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, _}:
      Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, t}

def Dev.tr(d: Dev) -> Tr:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, t}: t

def Dev.instance(d: Dev) -> U32:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, t}: instance

def Dev.adapter(d: Dev) -> U32:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, t}: adapter

def Dev.device_res(d: Dev) -> U32:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, t}: device_res

def Dev.queue(d: Dev) -> U32:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, t}: queue

def Dev.features(d: Dev) -> List<&2, U32>:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, t}: features

def Dev.backend(d: Dev) -> U32:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, t}: backend

def Dev.nrequired(d: Dev) -> U32:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, t}: nrequired

def Dev.arch(d: Dev) -> String:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, t}: arch

def dev.create_instance() -> Dev:
  Dev{Tr.here(Tr.of()), 0, 0, 0, Nil{}, 0, 0, "", Tr.emit(CALL_CREATE, OBJ_INSTANCE, Tr.of())}

def dev.request_adapter(d: Dev, backend_name: String) -> Dev:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, +t}:
      Dev{instance, Tr.here(t), 0, 0, Nil{}, backend_of(backend_name), 0, "",
          Tr.emit(CALL_WAIT, SYNC_REQUEST_ADAPTER, t)}

def keeps_feature(+f: U32) -> Bool:
  Bool.or(U32.is_eq(f, FEATURE_TIMESTAMP_QUERY()), U32.is_eq(f, FEATURE_SHADER_F16()))

def features_keep.put(+x: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  Bool.pick(List<&2, U32>, keeps_feature(x), List.append(&2, U32, acc, [x]), acc)

def features_keep.go(n: Nat, fs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: acc
    case 1n+m:
      match fs:
        case Nil{}: acc
        case x <> t: features_keep.go(m, t, features_keep.put(x, acc))

def features_of(+fs: List<&2, U32>) -> List<&2, U32>:
  features_keep.go(List.length(&2, U32, fs), fs, Nil{})

def dev.get_features(d: Dev) -> Dev:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, +t}:
      Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch,
          Tr.emit(CALL_GET_FEATURES, 0, t)}

def dev.features_keep(d: Dev, +fs: List<&2, U32>) -> Dev:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, +t}:
      Dev{instance, adapter, device_res, queue, features_of(fs), backend, nrequired, arch,
          Tr.emit(CALL_FREE_FEATURES, 0, t)}

def dev.get_limits(d: Dev) -> Dev:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, +t}:
      Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch,
          Tr.emit(CALL_GET_LIMITS, 0, t)}

def dev.arch_of(fs: List<&2, U32>) -> String:
  Bool.pick(String, List.contains(~U32, ~U32.is_eq, fs, FEATURE_SHADER_F16()),
            "shader-f16", "")

def dev.derive(d: Dev) -> Dev:
  match d:
    case Dev{instance, adapter, device_res, queue, +features, backend, nrequired, arch, +t}:
      Dev{instance, adapter, device_res, queue, features, backend,
          U32.from_nat(List.length(&2, U32, features)), dev.arch_of(features), t}

# :184 AdapterRequestDevice(adapter_res, dev_desc) -> self.device_res.
def dev.request_device(d: Dev) -> Dev:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, +t}:
      Dev{instance, adapter, Tr.here(t), 0, features, backend, nrequired, arch,
          Tr.emit(CALL_WAIT, SYNC_REQUEST_DEVICE, t)}

def dev.get_queue(d: Dev) -> Dev:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, +t}:
      Dev{instance, adapter, device_res, Tr.here(t), features, backend, nrequired, arch,
          Tr.emit(CALL_CREATE, OBJ_QUEUE, t)}

def dev.adapter_release(d: Dev) -> Dev:
  match d:
    case Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch, +t}:
      Dev{instance, adapter, device_res, queue, features, backend, nrequired, arch,
          Tr.emit(CALL_RELEASE, OBJ_ADAPTER, t)}

def dev.init(backend_name: String, feats: List<&2, U32>) -> Dev:
  d1 = dev.request_adapter(dev.create_instance(), backend_name)
  d2 = dev.get_features(d1)
  d3 = dev.features_keep(d2, feats)
  d4 = dev.get_limits(d3)
  d5 = dev.derive(d4)
  d6 = dev.request_device(d5)
  d7 = dev.get_queue(d6)
  dev.adapter_release(d7)
def dev.free.at(mapped: Bool, +id: U32, +t: Tr) -> Tr:
  match mapped:
    case True{}: Tr.emit(CALL_RELEASE, id, Tr.emit(CALL_DESTROY, id, Tr.emit(CALL_UNMAP, id, t)))
    case False{}: Tr.emit(CALL_RELEASE, id, Tr.emit(CALL_DESTROY, id, t))

def dev.free(map_state: U32, id: U32, t: Tr) -> Tr:
  dev.free.at(U32.is_eq(map_state, MAP_MAPPED()), id, t)

# ops_webgpu.py:201-205 -- `create_uniform`. one 4-byte Uniform|CopyDst buffer,

def dev.uniform_usage() -> U32: U32.or(USAGE_UNIFORM(), USAGE_COPY_DST())

def dev.uniform_bytes.go(n: Nat, +v: U32, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n: List.reverse(&2, U32, acc)
    case 1n+m: dev.uniform_bytes.go(m, U32.shrn(v, 8n), U32.and(v, 255) <> acc)

def dev.uniform_bytes(v: U32) -> List<&2, U32>: dev.uniform_bytes.go(4n, v, Nil{})

def Buf.size(b: Buf) -> U32:
  match b:
    case Buf{id, size}: size

def Buf.id(b: Buf) -> U32:
  match b:
    case Buf{id, size}: id

def Made.buf(m: Made) -> Buf:
  match m:
    case Made{buf, t}: buf

def Made.tr(m: Made) -> Tr:
  match m:
    case Made{buf, t}: t

# ops_webgpu.py:220-221 -- `wgpuQueueWriteBuffer(self.queue, buf, 0, <bytes>,

def copy.write(bytes: List<&2, U32>, t: Tr) -> Tr:
  Tr.emit(CALL_WRITE, U32.from_nat(List.length(&2, U32, bytes)), t)

# ops_webgpu.py:150-163 -- the allocator.
def alloc.usage() -> U32: U32.or(U32.or(USAGE_STORAGE(), USAGE_COPY_DST()), USAGE_COPY_SRC())

# `round_up` is helpers.py:247 `ceildiv(x, y) * y`.
def alloc.size(nbytes: U32) -> U32: H.round_up_u32(nbytes, 4)

def copy.write_len(nbytes: U32) -> U32: H.round_up_u32(nbytes, 4)

def copy.readable_usage() -> U32: U32.or(USAGE_COPY_DST(), USAGE_MAP_READ())

def copy.readable(+size: U32, +t: Tr) -> Made:
  Made{Buf{Tr.here(t), size},
       Tr.emit(CALL_RELEASE, OBJ_COMMAND_ENCODER,
         Tr.emit(CALL_RELEASE, OBJ_COMMAND_BUFFER,
           Tr.emit(CALL_SUBMIT, 1,
             Tr.emit(CALL_FINISH, 1,
               Tr.emit(CALL_COPY, size,
                 Tr.emit(CALL_CREATE, OBJ_COMMAND_ENCODER,
                   Tr.emit(CALL_CREATE, OBJ_BUFFER, t)))))))}

def copy.read(usage: U32, +size: U32, t: Tr) -> Tr:
  Tr.emit(CALL_MAPPED_RANGE, size,
    Tr.emit(CALL_MAP_ASYNC, usage, Tr.emit(CALL_WAIT, SYNC_MAP_ASYNC, t)))

def copy.read_made(usage: U32, size: U32, +m: Made) -> Made:
  Made{Made.buf(m), copy.read(usage, size, Made.tr(m))}

# ops_webgpu.py:52-67 -- WebGPUProgram.__init__ / __del__, and the four `wait`

def Pass.of(entry: String, feats: List<&2, U32>) -> Pass:
  Pass{0, entry, feats, 0, 0, Nil{}, 1, 1, 1, False{}, Tr.of()}

def Pass.tr(p: Pass) -> Tr:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, t}: t

def Pass.ls(p: Pass) -> U32:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, t}: ls

def Pass.nentries(p: Pass) -> U32:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, t}: nentries

def Pass.sizes(p: Pass) -> List<&2, U32>:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, t}: sizes

def Pass.gx(p: Pass) -> U32:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, t}: gx

def Pass.wait(p: Pass) -> Bool:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, t}: wait

def Pass.reset(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, Tr.reset(t)}

def prog.wants_wait(want: Bool, feats: List<&2, U32>) -> Bool:
  Bool.and(want, List.contains(~U32, ~U32.is_eq, feats, FEATURE_TIMESTAMP_QUERY()))

def prog.init(entry: String, d: Dev) -> Pass:
  match d:
    case Dev{instance, adapter, device_res, queue, +features, backend, nrequired, arch, +t}:
      Pass{Tr.here(t), entry, features, 0, 0, Nil{}, 1, 1, 1, False{},
           Tr.pop(Tr.emit(CALL_CREATE, OBJ_SHADER_MODULE, Tr.push(t)))}

# ops_webgpu.py:74-78 -- the layout derivation. See the layout derivation in the

def bgl.entry.put(+i: U32, nbufs: U32, acc: List<&2, Bgl>) -> List<&2, Bgl>:
  Bgl{U32.add(i, 1),
      Bool.pick(U32, U32.is_ge(i, nbufs), BIND_UNIFORM(), BIND_STORAGE())} <> acc

def bgl.of.go(n: Nat, +i: U32, +nbufs: U32, acc: List<&2, Bgl>) -> List<&2, Bgl>:
  match n:
    case 0n: List.reverse(&2, Bgl, acc)
    case 1n+m: bgl.of.go(m, U32.add(i, 1), nbufs, bgl.entry.put(i, nbufs, acc))

# `bgl_entry(0, 'Uniform'), *(bgl_entry(i+1, ...) for i in range(len(bufs)+len(vals)))`
def bgl.of(+nbufs: U32, nvals: U32) -> List<&2, Bgl>:
  List.append(&2, Bgl, [Bgl{0, BIND_UNIFORM()}],
    bgl.of.go(U32.to_nat(U32.add(nbufs, nvals)), 0, nbufs, Nil{}))

def bgl.flat(xs: List<&2, Bgl>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}: acc
    case Bgl{b, ty} <> t: bgl.flat(t, List.append(&2, U32, List.append(&2, U32, acc, [b]), [ty]))

def slots.vals(n: Nat, acc: List<&2, Slot>) -> List<&2, Slot>:
  match n:
    case 0n: acc
    case 1n+m: slots.vals(m, List.append(&2, Slot, acc, [Slot{False{}, UNIFORM_SIZE()}]))

def slots.bufs(n: Nat, bs: List<&2, Buf>, acc: List<&2, Slot>) -> List<&2, Slot>:
  match n:
    case 0n: acc
    case 1n+m:
      match bs:
        case Nil{}: acc
        case Buf{id, sz} <> t: slots.bufs(m, t, List.append(&2, Slot, acc, [Slot{True{}, sz}]))

def slots(+bs: List<&2, Buf>, nvals: Nat) -> List<&2, Slot>:
  slots.vals(nvals, slots.bufs(List.length(&2, Buf, bs), bs, [Slot{False{}, UNIFORM_SIZE()}]))

# THE TABLE IS IN `.agents/slop/tables/runtime-ops_webgpu-1059.md` -- ops_webgpu.py:69-147 -- one program call, as the step list it is. Every step is
def pass.geometry(p: Pass, gx: U32, gy: U32, gz: U32, local: U32, want: Bool) -> Pass:
  match p:
    case Pass{module, entry, +feats, ls, nentries, sizes, g0, h0, i0, wait, +t2}:
      Pass{module, entry, feats, local, nentries, sizes, gx, gy, gz,
           prog.wants_wait(want, feats), t2}

def pass.layout(+nbufs: U32, nvals: U32, p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls,
           U32.from_nat(List.length(&2, Bgl, bgl.of(nbufs, nvals))), sizes, gx, gy, gz,
           wait, Tr.pop(Tr.emit(CALL_CREATE, OBJ_BIND_GROUP_LAYOUT, Tr.push(t)))}

def pass.playout(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.pop(Tr.emit(CALL_CREATE, OBJ_PIPELINE_LAYOUT, Tr.push(t)))}

def pass.uniforms.put(p: Pass, is_buf: Bool, sz: U32) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, +sizes, gx, gy, gz, wait, +t}:
      match is_buf:
        case True{}:
          Pass{module, entry, feats, ls, nentries, List.append(&2, U32, sizes, [sz]),
               gx, gy, gz, wait, t}
        case False{}:
          Pass{module, entry, feats, ls, nentries,
               List.append(&2, U32, sizes, [UNIFORM_SIZE()]), gx, gy, gz, wait,
               Tr.emit(CALL_CREATE, OBJ_BUFFER, t)}

def pass.uniforms.go(n: Nat, p: Pass, ss: List<&2, Slot>) -> Pass:
  match n:
    case 0n: p
    case 1n+m:
      match ss:
        case Nil{}: p
        case Slot{is_buf, size} <> t: pass.uniforms.go(m, pass.uniforms.put(p, is_buf, size), t)

def pass.uniforms(+bs: List<&2, Buf>, +nvals: Nat, p: Pass) -> Pass:
  pass.uniforms.go(Nat.add(Nat.add(1n, List.length(&2, Buf, bs)), nvals), p, slots(bs, nvals))

def pass.group(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.pop(Tr.emit(CALL_CREATE, OBJ_BIND_GROUP, Tr.push(t)))}

def pass.pipeline(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.emit(CALL_WAIT, SYNC_CREATE_PIPELINE, t)}

# :109 -- CreateCommandEncoder(device, WGPUCommandEncoderDescriptor()).
def pass.encoder(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.emit(CALL_CREATE, OBJ_COMMAND_ENCODER, t)}

def pass.query.on(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.emit(CALL_CREATE, OBJ_BUFFER, Tr.emit(CALL_CREATE, OBJ_QUERY_SET, t))}

def pass.query.at(wait: Bool, p: Pass) -> Pass:
  match wait:
    case False{}: p
    case True{}: pass.query.on(p)

def pass.query(+p: Pass) -> Pass: pass.query.at(Pass.wait(p), p)

# :120 -- BeginComputePass(command_encoder, comp_pass_desc).
def pass.begin(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.emit(CALL_BEGIN, 0, t)}

def pass.set(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.emit(CALL_SET_BIND_GROUP, BIND_GROUP_INDEX(),
                   Tr.emit(CALL_SET_PIPELINE, 0, t))}

def pass.dispatch(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, +gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.emit(CALL_DISPATCH, gx, t)}

# :124 -- End(compute_pass).
def pass.end(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.emit(CALL_END, 0, t)}

def pass.resolve.on(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.emit(CALL_RESOLVE, QUERY_COUNT(), t)}

def pass.resolve.at(wait: Bool, p: Pass) -> Pass:
  match wait:
    case False{}: p
    case True{}: pass.resolve.on(p)

def pass.resolve(+p: Pass) -> Pass: pass.resolve.at(Pass.wait(p), p)

def pass.finish(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.emit(CALL_SUBMIT, 1, Tr.emit(CALL_FINISH, 1, t))}

def pass.release(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.emit(CALL_RELEASE, OBJ_COMMAND_BUFFER,
             Tr.emit(CALL_RELEASE, OBJ_COMPUTE_PASS,
               Tr.emit(CALL_RELEASE, OBJ_COMMAND_ENCODER,
                 Tr.emit(CALL_RELEASE, OBJ_COMPUTE_PIPELINE,
                   Tr.emit(CALL_RELEASE, OBJ_BIND_GROUP,
                     Tr.emit(CALL_RELEASE, OBJ_PIPELINE_LAYOUT,
                       Tr.emit(CALL_RELEASE, OBJ_BIND_GROUP_LAYOUT, t)))))))}

def pass.timing.on(p: Pass) -> Pass:
  match p:
    case Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait, +t}:
      t1 = copy.read_made(copy.readable_usage(), QUERY_BUF_SIZE(),
                          copy.readable(QUERY_BUF_SIZE(), t))
      t2 = dev.free(MAP_UNMAPPED(), OBJ_BUFFER, Made.tr(t1))
      t3 = dev.free(MAP_UNMAPPED(), OBJ_BUFFER, t2)
      Pass{module, entry, feats, ls, nentries, sizes, gx, gy, gz, wait,
           Tr.emit(CALL_RELEASE, OBJ_QUERY_SET,
                   Tr.emit(CALL_DESTROY_QUERY_SET, OBJ_QUERY_SET, t3))}

def pass.timing.at(wait: Bool, p: Pass) -> Pass:
  match wait:
    case False{}: p
    case True{}: pass.timing.on(p)

def pass.timing(+p: Pass) -> Pass: pass.timing.at(Pass.wait(p), p)

# ops_webgpu.py:69-70 -- `def __call__(self, *bufs, global_size=(1,1,1),

def prog.call.at(+bs: List<&2, Buf>, +nvals: U32, gx: U32, gy: U32, gz: U32, ls: U32,
                 want: Bool, p0: Pass) -> Pass:
  p1 = pass.geometry(p0, gx, gy, gz, ls, want)
  p2 = pass.layout(U32.from_nat(List.length(&2, Buf, bs)), nvals, p1)
  p3 = pass.playout(p2)
  p4 = pass.uniforms(bs, U32.to_nat(nvals), p3)
  p5 = pass.group(p4)
  p6 = pass.pipeline(p5)
  p7 = pass.encoder(p6)
  p8 = pass.query(p7)
  p9 = pass.begin(p8)
  pa = pass.set(p9)
  pb = pass.dispatch(pa)
  pc = pass.end(pb)
  pd = pass.resolve(pc)
  pe = pass.finish(pd)
  pf = pass.release(pe)
  pass.timing(pf)

# the traced call, with the init's trace in front of it
def prog.call(+bs: List<&2, Buf>, +nvals: U32, gx: U32, gy: U32, gz: U32, ls: U32,
              want: Bool, p: Pass) -> Pass:
  prog.call.at(bs, nvals, gx, gy, gz, ls, want, p)


def seen(t: Tr) -> U32: U32.from_nat(List.length(&2, T.Call, Tr.calls(t)))
