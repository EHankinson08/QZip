#!/usr/bin/env python3
"""Pack a dataset folder as verified .qz files plus a manifest, for a Hugging Face dataset repo (or any storage).

  python3 examples/hf_dataset_pack.py pack   SRC_DIR OUT_DIR [--mode quick|fast|classic]
  python3 examples/hf_dataset_pack.py unpack OUT_DIR RESTORE_DIR
  python3 examples/hf_dataset_pack.py demo                      # generates a small dataset and does both
  python3 examples/hf_dataset_pack.py upload OUT_DIR user/name   # optional: needs `pip install huggingface_hub`
                                                                 # and `huggingface-cli login`

OUT_DIR gets one `<file>.qz` per input file, `qzip_manifest.json` (original name, size, sha256, packed size) and a
README.md section telling users how to unpack. `unpack` restores every file and checks it against the manifest.
Loading one split straight into pandas: `load_csv(OUT_DIR, "train.csv")`.
"""
import argparse, hashlib, io, json, os, sys, tempfile
import qzip

MANIFEST = "qzip_manifest.json"


def pack(src, out, mode="quick"):
    os.makedirs(out, exist_ok=True)
    files = []
    for root, _, names in os.walk(src):
        for n in sorted(names):
            p = os.path.join(root, n); rel = os.path.relpath(p, src).replace(os.sep, "/")
            data = open(p, "rb").read()
            blob = qzip.compress_bytes(data, mode=mode, name=n)
            dst = os.path.join(out, rel + ".qz"); os.makedirs(os.path.dirname(dst), exist_ok=True)
            open(dst, "wb").write(blob)
            files.append(dict(path=rel, bytes=len(data), sha256=hashlib.sha256(data).hexdigest(), qz_bytes=len(blob)))
    man = dict(format="qzip .qz", qzip_version=qzip.__version__, mode=mode, files=files)
    json.dump(man, open(os.path.join(out, MANIFEST), "w"), indent=1)
    with open(os.path.join(out, "README.md"), "a") as f:
        f.write("\n## Files are QZip-compressed\n\nEach file is stored as `<name>.qz` (verified lossless, "
                "https://github.com/EHankinson08/QZip). Restore with:\n\n```bash\npip install qzip-<version>-<platform>.whl"
                "   # from the QZip releases page\npython3 hf_dataset_pack.py unpack . restored/\n```\n\nor in Python: "
                "`qzip.decompress_bytes(open('train.csv.qz','rb').read())`. Sizes and sha256 of the originals are in "
                f"`{MANIFEST}`.\n")
    return man


def unpack(out, dest):
    man = json.load(open(os.path.join(out, MANIFEST)))
    for f in man["files"]:
        data = qzip.decompress_bytes(open(os.path.join(out, f["path"] + ".qz"), "rb").read())
        if len(data) != f["bytes"] or hashlib.sha256(data).hexdigest() != f["sha256"]:
            raise SystemExit(f"manifest mismatch: {f['path']}")
        p = os.path.join(dest, f["path"]); os.makedirs(os.path.dirname(p) or ".", exist_ok=True)
        open(p, "wb").write(data)
    return man


def load_csv(out, name, **kw):
    import pandas as pd
    return pd.read_csv(io.BytesIO(qzip.decompress_bytes(open(os.path.join(out, name + ".qz"), "rb").read())), **kw)


def upload(out, repo_id):
    from huggingface_hub import HfApi   # optional dependency
    HfApi().upload_folder(folder_path=out, repo_id=repo_id, repo_type="dataset")


def demo():
    import random
    r = random.Random(5)
    with tempfile.TemporaryDirectory() as d:
        src, out, back = (os.path.join(d, x) for x in ("src", "packed", "restored"))
        os.makedirs(os.path.join(src, "logs"))
        with open(os.path.join(src, "train.csv"), "w") as f:
            f.write("id,text,label\n")
            for i in range(40000):
                f.write(f"{i},\"{r.choice(['great product', 'arrived late', 'works fine', 'broke after a week'])}\",{r.randint(0, 1)}\n")
        with open(os.path.join(src, "eval.jsonl"), "w") as f:
            for i in range(20000):
                f.write(json.dumps({"id": i, "question": f"What is {i} + {i % 7}?", "answer": str(i + i % 7)}) + "\n")
        with open(os.path.join(src, "logs", "run.log"), "w") as f:
            for i in range(30000):
                f.write(f"step={i} loss={1 / (1 + i / 500):.5f} lr=0.0003 tokens={i * 2048}\n")
        man = pack(src, out)
        unpack(out, back)
        for x in man["files"]:
            print(f"  {x['path']:16s} {x['bytes']:>10,} B -> {x['qz_bytes']:>9,} B")
        tot, packed = sum(x["bytes"] for x in man["files"]), sum(x["qz_bytes"] for x in man["files"])
        print(f"  total            {tot:>10,} B -> {packed:>9,} B; all {len(man['files'])} files restored and sha256-checked")
        try:
            df = load_csv(out, "train.csv"); print(f"  load_csv(train.csv): {len(df):,} rows")
        except ImportError:
            pass


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("pack"); p.add_argument("src"); p.add_argument("out"); p.add_argument("--mode", default="quick")
    p = sub.add_parser("unpack"); p.add_argument("out"); p.add_argument("dest")
    p = sub.add_parser("upload"); p.add_argument("out"); p.add_argument("repo_id")
    sub.add_parser("demo")
    a = ap.parse_args(argv)
    if a.cmd == "pack":
        m = pack(a.src, a.out, a.mode); print(f"packed {len(m['files'])} files into {a.out}")
    elif a.cmd == "unpack":
        m = unpack(a.out, a.dest); print(f"restored {len(m['files'])} files into {a.dest} (sha256 checked)")
    elif a.cmd == "upload":
        upload(a.out, a.repo_id)
    else:
        demo()


if __name__ == "__main__":
    main()
