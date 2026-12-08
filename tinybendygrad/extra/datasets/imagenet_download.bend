# TODO(port): STOPPED AT `imagenet_extract` (extra/datasets/imagenet_download.py:7).
import Base
import ./__init__.bend as D

# upstream: `def imagenet_extract(file, path, small=False)` -> None (extracts in place)
def imagenet_extract(file: String, path: String, small: Bool) -> D.Refused:
  D.refuse("extra/datasets/imagenet_download.py:7 imagenet_extract")

# upstream: `def imagenet_prepare_val()` -> None (sorts, mkdirs and renames val/)
def imagenet_prepare_val() -> D.Refused:
  D.refuse("extra/datasets/imagenet_download.py:15 imagenet_prepare_val")

def imagenet_prepare_train() -> D.Refused:
  D.refuse("extra/datasets/imagenet_download.py:29 imagenet_prepare_train")
