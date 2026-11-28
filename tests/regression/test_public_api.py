"""The documented library API: qzip.compress_bytes / qzip.decompress_bytes."""
import os, random, subprocess, sys
import pytest
import qzip
from qzip.core import load_container

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HAS_QZE = os.path.exists(os.path.join(ROOT, "src", "native", "qze" + (".exe" if os.name == "nt" else "")))


def _csv(n=20000):
    r = random.Random(7)
    rows = ["id,city,amount,flag"] + [f"{i},{r.choice(['Denver','Austin','Tulsa'])},{r.randint(0, 9999) / 100},{i % 3}"
                                       for i in range(n)]
    return ("\n".join(rows) + "\n").encode()


def test_exports():
    assert set(["compress_bytes", "decompress_bytes"]) <= set(qzip.__all__)
    assert qzip.compress_bytes.__doc__ and qzip.decompress_bytes.__doc__


@pytest.mark.skipif(not HAS_QZE, reason="native engines not built (make native)")
@pytest.mark.parametrize("mode", ["quick", "fast"])
def test_round_trip(mode):
    data = _csv()
    blob = qzip.compress_bytes(data, mode=mode, name="table.csv")
    assert isinstance(blob, bytes) and len(blob) < len(data)
    assert qzip.decompress_bytes(blob) == data
    assert load_container(blob).get("original_filename") == "table.csv"


@pytest.mark.skipif(not HAS_QZE, reason="native engines not built (make native)")
def test_empty_and_tiny():
    for data in (b"", b"x", bytes(range(256))):
        assert qzip.decompress_bytes(qzip.compress_bytes(data)) == data


@pytest.mark.skipif(not HAS_QZE, reason="native engines not built (make native)")
def test_cli_reads_api_output(tmp_path):
    data = _csv(5000)
    p = tmp_path / "t.csv.qz"; p.write_bytes(qzip.compress_bytes(data))
    out = tmp_path / "t.csv"
    subprocess.check_call([sys.executable, "-m", "qzip", "decompress", str(p), "-o", str(out)], cwd=ROOT)
    assert out.read_bytes() == data


def test_bad_mode():
    with pytest.raises(ValueError):
        qzip.compress_bytes(b"abc", mode="nope")


@pytest.mark.skipif(not HAS_QZE, reason="native engines not built (make native)")
def test_corruption_detected():
    data = _csv(5000)
    c = load_container(qzip.compress_bytes(data))
    c["orig_sha256"] = "0" * 64
    from qzip.core import dump_container
    with pytest.raises(Exception):
        qzip.decompress_bytes(dump_container(c))
