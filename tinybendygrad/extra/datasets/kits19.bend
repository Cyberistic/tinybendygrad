import Base
import ./__init__.bend as D

# upstream: `@functools.cache def get_train_files()` -> `list[Path]` of `case_*` dirs
def get_train_files() -> D.Refused:
  D.refuse("extra/datasets/kits19.py:19 get_train_files")

def get_val_files() -> D.Refused:
  D.refuse("extra/datasets/kits19.py:23 get_val_files")

def load_pair(file_path: String) -> D.Refused:
  D.refuse("extra/datasets/kits19.py:27 load_pair")

# upstream: `def resample3d(image, label, image_spacings, target_spacing=(1.6,1.2,1.2))`
def resample3d(image: String, label: String, image_spacings: String, target_spacing: String) -> D.Refused:
  D.refuse("extra/datasets/kits19.py:34 resample3d")

def normal_intensity(image: String, min_clip: F32, max_clip: F32, mean: F32, std: F32) -> D.Refused:
  D.refuse("extra/datasets/kits19.py:44 normal_intensity")

def pad_input(volume: String, roi_shape: String, strides: String, padding_mode: String, padding_val: F32, dim: U32) -> D.Refused:
  D.refuse("extra/datasets/kits19.py:108 pad_input")

def sliding_window_inference(model: String, inputs: String, labels: String, roi_shape: String, overlap: F32, gpus: String) -> D.Refused:
  D.refuse("extra/datasets/kits19.py:114 sliding_window_inference")