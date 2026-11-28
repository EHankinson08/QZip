#!/usr/bin/env python3
"""Render the everyday-settings tables (README "Everyday settings", docs/USE-WHEN.md) from bench.py JSON lines.

  python3 bench/everyday/everyday_settings.py [docs/everyday_pareto.jsonl]

For each (file, codec) the latest row wins. Totals are sums over the files of a group; MB/s = input MB / summed
wall seconds (1 MB = 10^6 B); peak RAM is the largest compress-side peak over the group.
"""
import json, sys
from collections import OrderedDict

GROUPS = OrderedDict([
    ("CSVs (3 files)", ["youth.csv", "TRI_By_Name_1987_2014.csv", "Panel_2000_2022.csv"]),
    ("logs (3 files)", ["ssh.log", "openstack.log", "healthapp.log"]),
    ("JSON (1 file)", ["gh_events.json"]),
    ("source tarballs (2 files)", ["cpython-3.12.7.tar", "mixed_pystdlib.tar"]),
    ("SQLite (1 file)", ["northwind.db"]),
])
MIX_ORDER = ["qzip-balanced", "qzip-fast", "zstd-3", "zstd-3-T", "xz-6", "xz-6-T", "7z-5", "brotli-5", "brotli-9",
             "lz4", "zstd-19-T", "xz-9", "7z-9", "brotli-11", "qzip-max"]
LABEL = {"qzip-balanced": "**QZip Quick** (`qze -2`)", "qzip-fast": "**QZip Fast** (`qze -1`)",
         "qzip-max": "QZip Deep (`qze -3`)", "zstd-3": "zstd -3 (default)", "zstd-3-T": "zstd -3 -T8",
         "xz-6": "xz -6 (default)", "xz-6-T": "xz -6 -T8", "7z-5": "7z -mx5 (default)", "brotli-5": "brotli -5",
         "brotli-9": "brotli -9", "lz4": "lz4 (default)", "zstd-19-T": "zstd -19 -T8", "xz-9": "xz -9",
         "7z-9": "7z -mx9", "brotli-11": "brotli -11"}
EVERYDAY = ["zstd-3", "xz-6", "7z-5", "brotli-5"]

def load(path):
    rows = [json.loads(l) for l in open(path) if l.strip()]
    by = {}
    for r in sorted(rows, key=lambda r: r["time"]):
        by[(r["file"], r["codec"])] = r
    return by

def tot(by, files, c):
    rs = [by[(f, c)] for f in files if (f, c) in by]
    if len(rs) != len(files) or any(r["roundtrip"] != "ok" for r in rs):
        return None
    n = sum(r["bytes"] for r in rs); s = sum(r["size"] for r in rs)
    cs = sum(r["comp_s"] for r in rs); ds = sum(r["decomp_s"] for r in rs)
    return dict(n=n, s=s, cs=cs, ds=ds, ram=max(r["comp_rss_MB"] for r in rs))

def main(path):
    by = load(path)
    files = sorted({f for f, _ in by})
    print(f"Mix: {len(files)} files, {sum(by[(f, 'qzip-balanced')]['bytes'] for f in files):,} B\n")
    print("| codec | total size (B) | ratio | compress s | compress MB/s | decompress MB/s | peak RAM (MB) |")
    print("|---|---:|---:|---:|---:|---:|---:|")
    for c in MIX_ORDER:
        t = tot(by, files, c)
        if t:
            print(f"| {LABEL[c]} | {t['s']:,} | {t['n'] / t['s']:.2f} | {t['cs']:.1f} | {t['n'] / 1e6 / t['cs']:.1f} | "
                  f"{t['n'] / 1e6 / t['ds']:.1f} | {t['ram']:,.0f} |")
    print("\n| group | input (B) | **Quick** | " + " | ".join(LABEL[c] for c in EVERYDAY) + " | Quick vs " +
          " / ".join(c.split("-")[0] + " " + "-" + c.split("-")[1] for c in EVERYDAY) + " |")
    print("|---|---:|---:|" + "---:|" * len(EVERYDAY) + "---|")
    for g, fs in GROUPS.items():
        q = tot(by, fs, "qzip-balanced")
        cells = [tot(by, fs, c) for c in EVERYDAY]
        pct = " / ".join(f"{100 * (1 - q['s'] / t['s']):.1f}%" for t in cells)
        print(f"| {g} | {q['n']:,} | **{q['s']:,} · {q['cs']:.2f} s** | " +
              " | ".join(f"{t['s']:,} · {t['cs']:.2f} s" for t in cells) + f" | {pct} smaller |")

if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/everyday_pareto.jsonl")
