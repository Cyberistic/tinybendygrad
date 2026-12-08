# TODO(port): STOPPED AT `fetch_mnist` (extra/datasets/__init__.py:6). MISSING:
import Base

type Refused is Data:
  Refused{at: String}

def refuse(at: String) -> Refused:
  Refused{at}

# upstream: `def fetch_mnist(tensors=False)` -> 4 numpy arrays, or 4 `Tensor`s
def fetch_mnist(tensors: Bool) -> Refused:
  refuse("extra/datasets/__init__.py:6 fetch_mnist")

def fetch_cifar() -> Refused:
  refuse("extra/datasets/__init__.py:20 fetch_cifar")