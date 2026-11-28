#!/usr/bin/env python3
"""Store a pandas DataFrame as a verified .qz file and read it back.

  python3 examples/pandas_csv.py [input.csv]

Without an argument it builds a 200,000-row sample table. It prints the file sizes it wrote (QZip Quick vs pandas'
own gzip) and checks the frame that comes back is identical.
"""
import io, os, sys, tempfile, time
import pandas as pd
import qzip


def to_qz(df, path, mode="quick"):
    """DataFrame -> CSV bytes -> .qz file (verified before it is written)."""
    blob = qzip.compress_bytes(df.to_csv(index=False).encode(), mode=mode, name=os.path.basename(path)[:-3])
    with open(path, "wb") as f:
        f.write(blob)
    return len(blob)


def read_qz(path, **read_csv_kwargs):
    """.qz file -> DataFrame."""
    with open(path, "rb") as f:
        return pd.read_csv(io.BytesIO(qzip.decompress_bytes(f.read())), **read_csv_kwargs)


def sample(n=200_000):
    import numpy as np
    r = np.random.default_rng(1)
    return pd.DataFrame({
        "date": pd.date_range("2024-01-01", periods=n, freq="min").strftime("%Y-%m-%d %H:%M"),
        "store": r.choice(["Denver", "Austin", "Boston", "Tulsa", "Boise"], n),
        "sku": r.integers(10_000, 10_500, n),
        "qty": r.integers(1, 6, n),
        "price": r.choice([4.99, 9.99, 14.99, 19.99, 24.99], n),
        "status": r.choice(["ok", "ok", "ok", "returned", "void"], n),
    })


def main():
    df = pd.read_csv(sys.argv[1]) if len(sys.argv) > 1 else sample()
    with tempfile.TemporaryDirectory() as d:
        csv_bytes = len(df.to_csv(index=False).encode())
        t = time.time(); qz = to_qz(df, os.path.join(d, "table.csv.qz")); tq = time.time() - t
        gz_path = os.path.join(d, "table.csv.gz")
        t = time.time(); df.to_csv(gz_path, index=False, compression="gzip"); tg = time.time() - t
        back = read_qz(os.path.join(d, "table.csv.qz"))
        same = back.equals(pd.read_csv(io.StringIO(df.to_csv(index=False))))
        print(f"rows {len(df):,}  CSV {csv_bytes:,} B")
        print(f"  QZip Quick  {qz:>12,} B  ({tq:.2f} s)")
        print(f"  pandas gzip {os.path.getsize(gz_path):>12,} B  ({tg:.2f} s)")
        print(f"  read back identical: {same}")
        return 0 if same else 1


if __name__ == "__main__":
    sys.exit(main())
