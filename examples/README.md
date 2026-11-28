# Examples

Small, runnable examples of QZip inside tools people already use. Each one was run before it was committed.

| example | what it shows | needs |
|---|---|---|
| [`pandas_csv.py`](pandas_csv.py) | write a DataFrame to a `.qz` file and read it back with pandas | `pip install qzip-*.whl pandas` |
| [`logrotate/`](logrotate/) | rotate logs with `qze` as logrotate's `compresscmd` | a `qze` binary, logrotate |
| [`hf_dataset_pack.py`](hf_dataset_pack.py) | pack a dataset folder (CSV / JSONL / logs) as verified `.qz` files plus a manifest, ready to upload to a Hugging Face dataset repo, and load it back | `pip install qzip-*.whl` (pandas and `huggingface_hub` optional) |

The Python API is two functions:

```python
import qzip
blob = qzip.compress_bytes(data, mode="quick")   # "quick" (default), "fast", "deep", "classic", "max"
data = qzip.decompress_bytes(blob)              # sha256-checked
```

`blob` is the same `.qz` format the `qzip` CLI and the web app write. QZip is GPL-3.0-or-later; code that links it in
is covered by the GPL.
