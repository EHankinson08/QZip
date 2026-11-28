"""QZip: verified (byte-exact) compression. GPL-3.0-or-later (see LICENSE, NOTICE).

Library use::

    import qzip
    blob = qzip.compress_bytes(data)            # Quick by default; returns .qz container bytes
    assert qzip.decompress_bytes(blob) == data   # sha256-checked against the original

Both functions run in-process on bytes. `compress_bytes` decodes its own output and compares the sha256 with the
input before returning, so a returned blob always round-trips. The blob is the same `.qz` format that
`qzip compress` and the web app write, so either side can open the other's files.
"""
import os as _os
# Quiet, local-only defaults: no Ray cluster, no log file in the working directory.
_os.environ.setdefault("QZIP_NO_RAY", "1")
_os.environ.setdefault("QZIP_LOG_FILE", "")
__version__ = "1.2.0"

# Friendly names -> internal modes (same meaning as the CLI flags of the same name).
_API_MODES = {"quick": "quick", "fast": "tier-fast", "deep": "deep", "classic": "classic", "max": "auto-max"}

__all__ = ["compress_bytes", "decompress_bytes", "__version__"]


def compress_bytes(data, mode="quick", name=None):
    """Compress `data` and return `.qz` container bytes.

    data: bytes-like input.
    mode: "quick" (default; CSV/log/JSON/SQLite-aware, tens of MB/s), "fast" (zstd-class speed), "deep",
          "classic" (the v1.0 context-mixing engine: smaller on text/CSVs, ~2 MB/s, several GB of RAM) or
          "max" (QZip's own x18/qzs codecs; slowest).
    name: optional original file name to record in the header (shown by `qzip info`, used by the web app).

    The result is verified before it is returned: it is decoded and its sha256 compared with `data`. If the chosen
    codec ever fails that check, QZip falls back to xz (zstd above 32 MiB) rather than return a broken file.
    """
    if mode not in _API_MODES:
        raise ValueError(f"mode must be one of {sorted(_API_MODES)}")
    from qzip.core import compress_bytes as _compress, dump_container
    container, _info = _compress(bytes(data), mode=_API_MODES[mode])
    if name:
        from qzip.identity import attach_identity
        attach_identity(container, original_filename=_os.path.basename(str(name)))
    return dump_container(container)


def decompress_bytes(blob):
    """Decode `.qz` container bytes (or an older `.qc.gz` / `.qc` container) and return the original bytes.

    Raises if the decoded bytes do not match the sha256 recorded in the container. Raw `qze` streams (`.qze` files
    from the standalone engine) are not containers; decode those with `qze d`.
    """
    from qzip.core import load_container, decompress_container
    return decompress_container(load_container(bytes(blob)))
