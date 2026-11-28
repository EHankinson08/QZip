#!/usr/bin/env bash
# One-command QZip benchmark: get the qze engine, fetch the public corpus (checksummed), run QZip Quick/Fast against
# the settings people use every day (zstd -3, gzip -6, xz -6, 7z -5, brotli -5) and optionally the strong ones
# (zstd -19, xz -9, 7z -9, brotli -11), and write a JSON-lines file plus a markdown table you can paste in an issue.
#
#   bash bench/reproduce.sh                      # mix + loghub + silesia, everyday settings
#   bash bench/reproduce.sh --strong             # also zstd -19 -T, xz -9, 7z -9, brotli -11 (slow: brotli -11 is ~0.6 MB/s)
#   bash bench/reproduce.sh --groups loghub      # one group (mix, loghub, silesia)
#   bash bench/reproduce.sh --smoke              # tiny generated files, no downloads; checks the kit works
#   bash bench/reproduce.sh --threads 4 --corpus /data/qzcorpus --out results/
#
# The engine is, in order: $QZE_BIN, a local build (src/native/qze from `make native`), or the prebuilt qze for this
# platform from the GitHub release matching pyproject.toml, checked against that release's SHA256SUMS.
# Reference tools are used if they are on PATH and skipped (with a note) if not:
#   Debian/Ubuntu: sudo apt install zstd xz-utils p7zip-full brotli gzip lz4
#   macOS:         brew install zstd xz p7zip brotli lz4
# See REPRODUCE.md for what to report.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
THREADS=$(python3 -c "import os;print(min(8, os.cpu_count() or 1))")
GROUPS_="mix loghub silesia"; STRONG=0; SMOKE=0
CORPUS="$ROOT/bench/reproduce/corpus"; OUT="$ROOT/bench/reproduce/results"
while [ $# -gt 0 ]; do
  case "$1" in
    --strong) STRONG=1 ;;
    --smoke) SMOKE=1 ;;
    --groups) GROUPS_=$2; shift ;;
    --threads) THREADS=$2; shift ;;
    --corpus) CORPUS=$2; shift ;;
    --out) OUT=$2; shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "unknown option $1 (see --help)" >&2; exit 2 ;;
  esac; shift
done
mkdir -p "$OUT"

# 1. the engine
X=""; case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) X=".exe" ;; esac
if [ -n "${QZE_BIN:-}" ]; then QZE="$QZE_BIN"
elif [ -x "$ROOT/src/native/qze$X" ]; then QZE="$ROOT/src/native/qze$X"
else
  V=$(python3 -c "import re;print(re.search(r'^version = \"([^\"]+)\"', open('$ROOT/pyproject.toml').read(), re.M).group(1))")
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) P=linux-x86_64 ;; Linux-aarch64|Linux-arm64) P=linux-arm64 ;;
    Darwin-arm64) P=macos-arm64 ;; Darwin-x86_64) P=macos-x86_64 ;;
    MINGW*-x86_64|MSYS*-x86_64|CYGWIN*-x86_64) P=windows-x86_64 ;;
    *) echo "no prebuilt qze for $(uname -s)-$(uname -m); run 'make native' or set QZE_BIN" >&2; exit 1 ;;
  esac
  B="$ROOT/bench/reproduce/bin"; mkdir -p "$B"; N="qze-$V-$P$X"; U="https://github.com/EHankinson08/QZip/releases/download/v$V"
  [ -s "$B/$N" ] || { echo "[qze] downloading $N"; curl -fsSL --retry 3 -o "$B/$N" "$U/$N"; }
  curl -fsSL --retry 3 -o "$B/SHA256SUMS" "$U/SHA256SUMS"
  want=$(grep " $N\$" "$B/SHA256SUMS" | cut -d' ' -f1)
  got=$( (sha256sum "$B/$N" 2>/dev/null || shasum -a 256 "$B/$N") | cut -d' ' -f1)
  [ -n "$want" ] && [ "$want" = "$got" ] || { echo "[qze] checksum mismatch for $N" >&2; exit 1; }
  chmod +x "$B/$N"; QZE="$B/$N"
fi
export QZE_BIN="$QZE"
echo "[qze] $QZE"

# 2. inputs
FILES=()
if [ "$SMOKE" = 1 ]; then
  S="$OUT/smoke_inputs"; mkdir -p "$S"
  python3 - "$S" <<'PY'
import random, sys, os
d = sys.argv[1]; r = random.Random(1)
with open(os.path.join(d, "smoke.csv"), "w") as f:
    f.write("id,date,city,amount,status\n")
    for i in range(60000):
        f.write(f"{i},2024-{1 + i % 12:02d}-{1 + i % 28:02d},{r.choice(['Denver','Austin','Boston','Tulsa'])},{r.randint(1, 99999) / 100},{r.choice(['ok','late','void'])}\n")
with open(os.path.join(d, "smoke.log"), "w") as f:
    for i in range(60000):
        f.write(f"Dec {1 + i % 28:2d} 10:{i % 60:02d}:{(i * 7) % 60:02d} host sshd[{2000 + i % 900}]: "
                f"{r.choice(['Accepted password', 'Failed password', 'Invalid user'])} for user{r.randint(1, 50)} from 10.0.{i % 256}.{r.randint(1, 254)} port {r.randint(1024, 65535)} ssh2\n")
PY
  FILES=("$S/smoke.csv" "$S/smoke.log"); TAG=smoke
else
  bash "$ROOT/bench/reproduce/fetch.sh" "$CORPUS" $GROUPS_
  for g in $GROUPS_; do
    case "$g" in
      mix) for f in "$CORPUS"/csv/*.csv "$CORPUS"/mix/*; do [ -s "$f" ] && FILES+=("$f"); done ;;
      *)   for f in "$CORPUS/$g"/*; do [ -s "$f" ] && FILES+=("$f"); done ;;
    esac
  done
  TAG=$(echo "$GROUPS_" | tr ' ' '+')
fi

# 3. run
CODECS=qzip-balanced,qzip-fast,zstd-3,zstd-3-T,gzip-6,xz-6,7z-5,brotli-5
[ "$STRONG" = 1 ] && CODECS="$CODECS,zstd-19-T,xz-9,7z-9,brotli-11"
STAMP=$(date +%Y%m%d-%H%M%S); HOST=$(hostname 2>/dev/null || echo host)
JL="$OUT/$TAG-$HOST-$STAMP.jsonl"; MD="${JL%.jsonl}.md"
echo "[bench] ${#FILES[@]} files, codecs $CODECS, $THREADS threads -> $JL"
python3 "$ROOT/bench/everyday/bench.py" --threads "$THREADS" --codecs "$CODECS" --out "$JL" "${FILES[@]}" >/dev/null
{
  echo "QZip reproduce run: $TAG, $(uname -s) $(uname -m), $THREADS threads, $(date '+%Y-%m-%d %H:%M %Z')"
  echo "CPU: $( (grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2) || sysctl -n machdep.cpu.brand_string 2>/dev/null || echo unknown)"
  echo "qze: $QZE"
  python3 "$ROOT/bench/everyday/table.py" "$JL"
} > "$MD"
python3 - "$JL" <<'PY'
import json, sys
rows = [json.loads(l) for l in open(sys.argv[1]) if l.strip()]
bad = [r for r in rows if r["roundtrip"] != "ok"]
tot = {}
for r in rows:
    t = tot.setdefault(r["codec"], [0, 0, 0.0]); t[0] += r["bytes"]; t[1] += r["size"]; t[2] += r["comp_s"]
print(f"\n{'codec':16s} {'total size (B)':>16s} {'ratio':>7s} {'compress s':>11s}")
for c, (n, s, ct) in sorted(tot.items(), key=lambda kv: kv[1][1]):
    print(f"{c:16s} {s:16,d} {n / s:7.2f} {ct:11.2f}")
print(f"\n{len(rows)} rows, {len(bad)} failed round trips" + (": " + ", ".join(f"{r['codec']} {r['file']}" for r in bad) if bad else ""))
sys.exit(1 if bad else 0)
PY
echo
echo "Results: $JL"
echo "Table:   $MD"
echo "Please share them: https://github.com/EHankinson08/QZip/issues/new?template=benchmark_result.yml"
