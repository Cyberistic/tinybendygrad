# TODO(port): STOPPED AT `gdrive_download` (extra/datasets/wikipedia_download.py:10).
import Base
import ./__init__.bend as D

# upstream: `def gdrive_download(url:str, path:str)` -> None, skipped if `path` exists
def gdrive_download(url: String, path: String) -> D.Refused:
  D.refuse("extra/datasets/wikipedia_download.py:10 gdrive_download")

# upstream: `def wikipedia_uncompress_and_extract(file:str, path:str, small:bool=False)`
def wikipedia_uncompress_and_extract(file: String, path: String, small: Bool) -> D.Refused:
  D.refuse("extra/datasets/wikipedia_download.py:13 wikipedia_uncompress_and_extract")

# upstream: `def verify_checksum(folder_path:str, checksum_path:str)` -> None
def verify_checksum(folder_path: String, checksum_path: String) -> D.Refused:
  D.refuse("extra/datasets/wikipedia_download.py:24 verify_checksum")

# upstream: `def download_wikipedia(path:str)` -> None
def download_wikipedia(path: String) -> D.Refused:
  D.refuse("extra/datasets/wikipedia_download.py:37 download_wikipedia")