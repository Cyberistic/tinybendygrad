# TODO(port): STOPPED AT `openimages` (extra/datasets/openimages.py:59), the
import Base
import ./__init__.bend as D

def openimages(base_dir: String, subset: String, ann_file: String) -> D.Refused:
  D.refuse("extra/datasets/openimages.py:59 openimages")

def get_image_list(class_map: String, annotations: String, classes: String) -> D.Refused:
  D.refuse("extra/datasets/openimages.py:100 get_image_list")

def export_to_coco(class_map: String, annotations: String, image_list: String, dataset_path: String,
                   output_path: String, subset: String, classes: String) -> D.Refused:
  D.refuse("extra/datasets/openimages.py:70 export_to_coco")

# upstream: `def fetch_openimages(output_fn:str, base_dir:Path, subset:str)` -> None
def fetch_openimages(output_fn: String, base_dir: String, subset: String) -> D.Refused:
  D.refuse("extra/datasets/openimages.py:111 fetch_openimages")

def download_image(bucket: String, subset: String, image_id: String, data_dir: String) -> D.Refused:
  D.refuse("extra/datasets/openimages.py:105 download_image")

def prepare_target(annotations: String, img_id: String, img_size: String) -> D.Refused:
  D.refuse("extra/datasets/openimages.py:146 prepare_target")

def normalize(img: String, device: String) -> D.Refused:
  D.refuse("extra/datasets/openimages.py:197 normalize")

# upstream: `def resize(img:Image, tgt:dict|None=None, size:tuple=(800,800))`
def resize(img: String, tgt: String, size: String) -> D.Refused:
  D.refuse("extra/datasets/openimages.py:177 resize")