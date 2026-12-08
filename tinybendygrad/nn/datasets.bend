
#    TODO(p3) nn/datasets.py:6  symbol=_mnist  -- Tensor.from_url(..., gunzip=True).

import Base
import ./../helpers.bend as H


def mn_base_url(fashion: Bool) -> String:
  match fashion:
    case True{}:  "http://fashion-mnist.s3-website.eu-central-1.amazonaws.com/"
    case False{}: "https://storage.googleapis.com/cvdf-datasets/mnist/"

def mn_url(fashion: Bool, file: String) -> String:
  String.concat([mn_base_url(fashion), file])

# THE FOUR MEMBERS, in the order :7 hands them to the returned tuple.

def IMAGES_TRAIN() -> String: "train-images-idx3-ubyte.gz"
def LABELS_TRAIN() -> String: "train-labels-idx1-ubyte.gz"
def IMAGES_T10K()  -> String: "t10k-images-idx3-ubyte.gz"
def LABELS_T10K()  -> String: "t10k-labels-idx1-ubyte.gz"

def SKIP_IDX3() -> U32: 16
def SKIP_IDX1() -> U32: 8

type Shape is Data:
  Shape{infer: Bool, rest: List<&2, U32>}

def Shape.infer(s: Shape) -> Bool:
  match s:
    case Shape{infer, rest}: infer

def Shape.rest(s: Shape) -> List<&2, U32>:
  match s:
    case Shape{infer, rest}: rest

def shape_bytes(s: Shape) -> U32: H.prod_u32(Shape.rest(s))

def MN_IMG() -> Shape: Shape{True{}, [1, 28, 28]}


type Ds is Data:
  Ds{nm: String, file: String, skip: U32, nbytes: U32, per: U32}

def Ds.nm(x: Ds) -> String:
  match x:
    case Ds{nm, file, skip, nbytes, per}: nm

def Ds.file(x: Ds) -> String:
  match x:
    case Ds{nm, file, skip, nbytes, per}: file

def Ds.skip(x: Ds) -> U32:
  match x:
    case Ds{nm, file, skip, nbytes, per}: skip

def Ds.nbytes(x: Ds) -> U32:
  match x:
    case Ds{nm, file, skip, nbytes, per}: nbytes

def Ds.per(x: Ds) -> U32:
  match x:
    case Ds{nm, file, skip, nbytes, per}: per

def Ds.payload(+x: Ds) -> U32: U32.sub(Ds.nbytes(x), Ds.skip(x))

def Ds.rows(+x: Ds) -> U32: U32.div(Ds.payload(x), Ds.per(x))

def Ds.divides(+x: Ds) -> Bool: U32.is_zero(U32.mod(Ds.payload(x), Ds.per(x)))

def E_TRAIN_IMAGES() -> Ds:
  Ds{"train_images", IMAGES_TRAIN(), SKIP_IDX3(), 47040016, 784}
def E_TRAIN_LABELS() -> Ds:
  Ds{"train_labels", LABELS_TRAIN(), SKIP_IDX1(), 60008, 1}
def E_T10K_IMAGES() -> Ds:
  Ds{"t10k_images", IMAGES_T10K(), SKIP_IDX3(), 7840016, 784}
def E_T10K_LABELS() -> Ds:
  Ds{"t10k_labels", LABELS_T10K(), SKIP_IDX1(), 10008, 1}

def dst_rows.go(xs: List<&2, Ds>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +x <> t:
      dst_rows.go(t, List.append(&2, String, acc,
        [String.concat([Ds.nm(x), ":", U32.show(Ds.rows(x))])]))

def dst_mnist() -> String: String.join(dst_rows.go([E_TRAIN_IMAGES(), E_TRAIN_LABELS(), E_T10K_IMAGES(), E_T10K_LABELS()], Nil{}), " ")

def ds_files.go(xs: List<&2, Ds>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case +x <> t: ds_files.go(t, List.append(&2, String, acc, [Ds.file(x)]))

def ds_files() -> String: String.join(ds_files.go([E_TRAIN_IMAGES(), E_TRAIN_LABELS(), E_T10K_IMAGES(), E_T10K_LABELS()], Nil{}), ",")

def dst_mn_n() -> U32: U32.from_nat(List.length(&2, Ds, [E_TRAIN_IMAGES(), E_TRAIN_LABELS(), E_T10K_IMAGES(), E_T10K_LABELS()]))

# THE NEGATIVE FIXTURE for THE CLAIM: the idx3 payload under the idx1 skip.
def E_SKIP8() -> Ds:
  Ds{"train_images", IMAGES_TRAIN(), SKIP_IDX1(), 47040016, 784}


def ush(xs: List<&2, U32>, acc: List<&2, String>) -> List<&2, String>:
  match xs:
    case Nil{}: acc
    case x <> t: ush(t, List.append(&2, String, acc, [U32.show(x)]))

def ujoin(xs: List<&2, U32>) -> String: String.join(ush(xs, Nil{}), ",")

def shape_str(+s: Shape) -> String:
  Bool.pick(String, Shape.infer(s), String.concat(["-1,", ujoin(Shape.rest(s))]),
            ujoin(Shape.rest(s)))

# CIFAR, :11-14.

def CIFAR_URL() -> String:
  "https://data.brainchip.com/dataset-mirror/cifar10/cifar-10-binary.tar.gz"

def CIFAR_ROW() -> U32: 3073
def CIFAR_LABEL_OFF() -> U32: 0
def CIFAR_IMAGE_BYTES() -> U32: 3072

def CF_IMG() -> Shape: Shape{True{}, [3, 32, 32]}

def cifar_batch(i: U32) -> String:
  String.concat(["cifar-10-batches-bin/data_batch_", U32.show(i), ".bin"])

def cifar_batches() -> List<&2, String>:
  [cifar_batch(1), cifar_batch(2), cifar_batch(3), cifar_batch(4), cifar_batch(5)]

# :13 -- the sixth member, which `Tensor.cat` does NOT see.
def cifar_test() -> String: "cifar-10-batches-bin/test_batch.bin"

def CIFAR_NBATCH() -> U32: U32.from_nat(List.length(&2, String, cifar_batches()))

def CIFAR_BATCH_ROWS() -> U32: 10000
def CIFAR_TEST_ROWS() -> U32: 10000

def cifar_train_bytes() -> U32:
  U32.mul(U32.mul(CIFAR_NBATCH(), CIFAR_BATCH_ROWS()), CIFAR_ROW())

def cifar_test_bytes() -> U32: U32.mul(CIFAR_TEST_ROWS(), CIFAR_ROW())

def dst_cifar_rows() -> U32: U32.div(cifar_train_bytes(), CIFAR_ROW())
def dst_cifar_test_rows() -> U32: U32.div(cifar_test_bytes(), CIFAR_ROW())

