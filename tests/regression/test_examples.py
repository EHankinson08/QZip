"""The runnable examples in examples/ (skipped when their optional tools are missing)."""
import importlib.util, os, shutil, subprocess, sys
import pytest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
QZE = os.path.join(ROOT, "src", "native", "qze" + (".exe" if os.name == "nt" else ""))
needs_qze = pytest.mark.skipif(not os.path.exists(QZE), reason="native engines not built (make native)")


@needs_qze
@pytest.mark.skipif(importlib.util.find_spec("pandas") is None, reason="pandas not installed")
def test_pandas_csv():
    out = subprocess.run([sys.executable, os.path.join(ROOT, "examples", "pandas_csv.py")], cwd=ROOT,
                         capture_output=True, text=True, check=True).stdout
    assert "read back identical: True" in out


@needs_qze
def test_hf_dataset_pack_demo():
    out = subprocess.run([sys.executable, os.path.join(ROOT, "examples", "hf_dataset_pack.py"), "demo"], cwd=ROOT,
                         capture_output=True, text=True, check=True).stdout
    assert "restored and sha256-checked" in out


@needs_qze
@pytest.mark.skipif(os.name == "nt" or not (shutil.which("logrotate") or os.path.exists("/usr/sbin/logrotate")),
                    reason="logrotate not installed")
def test_logrotate_example():
    env = dict(os.environ, QZE=QZE)
    out = subprocess.run(["bash", os.path.join(ROOT, "examples", "logrotate", "test_example.sh")], cwd=ROOT, env=env,
                         capture_output=True, text=True, check=True).stdout
    assert "round trip identical" in out
