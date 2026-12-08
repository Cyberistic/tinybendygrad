#     is the digit label, which is exactly what `imagenet.py:22`'s
import Base
import ./__init__.bend as D

# upstream: `def act(arg)` where `arg = (basedir, i, train)`, one JPEG out
def act(basedir: String, i: U32, train: Bool) -> D.Refused:
  D.refuse("extra/datasets/fake_imagenet_from_mnist.py:11 act")

# upstream: `def create_fake_mnist_imagenet(basedir:pathlib.Path)` -> None
def create_fake_mnist_imagenet(basedir: String) -> D.Refused:
  D.refuse("extra/datasets/fake_imagenet_from_mnist.py:21 create_fake_mnist_imagenet")