#!/usr/bin/env bash
# Download (or reuse) the public inputs behind the README benchmarks and check each against
# bench/reproduce/SHA256SUMS.
#
#   bash bench/reproduce/fetch.sh [DIR] [GROUP...]      GROUP: mix loghub silesia (default: all three)
#
# Layout under DIR (default bench/reproduce/corpus):
#   mix/      11 of the 14 everyday-mix files (Loghub SSH/OpenStack/HealthApp, GH Archive slice, CPython 3.12.7
#             GitHub archive, enwik8, Silesia samba/mozilla, Northwind SQLite, "Attention Is All You Need" PDF)
#   csv/      the three public CSVs (youth, TRI_By_Name_1987_2014, Panel_2000_2022). These are NOT downloaded:
#             copy them here yourself (or set QZIP_CSV_DIR) and the script checks their SHA-256.
#   loghub/   the ten Loghub logs of the v1.2 table (Zenodo record 8196385; archives checked against Zenodo's md5)
#   silesia/  the 12-file Silesia corpus
# Not included: mixed_pystdlib.tar (a tar of one machine's Python stdlib; not reproducible elsewhere).
# Needs: curl, unzip, tar (GNU tar for the deterministic Hadoop.tar), sha256sum or shasum, md5sum or md5.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
D=${1:-$HERE/corpus}; shift || true
GROUPS_=${*:-mix loghub silesia}
mkdir -p "$D"; D=$(cd "$D" && pwd)
ZEN=https://zenodo.org/records/8196385/files

sha() { if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
md5() { if command -v md5sum >/dev/null; then md5sum "$1" | cut -d' ' -f1; else md5 -q "$1"; fi; }
get() { [ -s "$2" ] || { echo "  download $(basename "$2")"; curl -fsSL --retry 3 -o "$2.part" "$1" && mv "$2.part" "$2"; }; }
TAR=tar; command -v gtar >/dev/null && TAR=gtar
dl="$D/.downloads"; mkdir -p "$dl"

zen() {  # zen ARCHIVE MD5 MEMBER OUT
  get "$ZEN/$1?download=1" "$dl/$1"
  [ "$(md5 "$dl/$1")" = "$2" ] || { echo "md5 mismatch: $1" >&2; exit 1; }
  [ -s "$4" ] && return 0
  case "$1" in
    *.zip)    unzip -p "$dl/$1" "$3" > "$4" ;;
    *.tar.gz) $TAR -xzOf "$dl/$1" "$3" > "$4" ;;
  esac
}

silesia() {
  get https://sun.aei.polsl.pl/~sdeor/corpus/silesia.zip "$dl/silesia.zip"
  mkdir -p "$D/silesia"; [ -s "$D/silesia/xml" ] || unzip -oq "$dl/silesia.zip" -d "$D/silesia"
}

for g in $GROUPS_; do
  echo "[$g]"
  case "$g" in
    mix)
      mkdir -p "$D/mix" "$D/csv"
      zen SSH.tar.gz       a44e40b4348697dabf2bba56885e0a38 SSH.log               "$D/mix/ssh.log"
      zen OpenStack.tar.gz 66bd42c07837a094d9b0ea2d036b5713 openstack_normal2.log "$D/mix/openstack.log"
      zen HealthApp.tar.gz cec2cca71da9c4f8e33eaa9b215f1b90 HealthApp.log         "$D/mix/healthapp.log"
      [ -s "$D/mix/gh_events.json" ] || { echo "  download gh_events.json (GH Archive 2024-01-15-15, first 64 MiB at a line end)";
        curl -fsSL --retry 3 https://data.gharchive.org/2024-01-15-15.json.gz | gzip -dc | head -c 67108864 > "$dl/gh_raw.json" || true
        python3 -c "import sys;d=open(sys.argv[1],'rb').read();open(sys.argv[2],'wb').write(d[:d.rfind(b'\n')+1])" "$dl/gh_raw.json" "$D/mix/gh_events.json"
        rm -f "$dl/gh_raw.json"; }
      get https://github.com/python/cpython/archive/refs/tags/v3.12.7.tar.gz "$dl/cpython-v3.12.7.tar.gz"
      [ -s "$D/mix/cpython-3.12.7.tar" ] || gzip -dc "$dl/cpython-v3.12.7.tar.gz" > "$D/mix/cpython-3.12.7.tar"
      get http://mattmahoney.net/dc/enwik8.zip "$dl/enwik8.zip"
      [ -s "$D/mix/enwik8" ] || unzip -p "$dl/enwik8.zip" enwik8 > "$D/mix/enwik8"
      silesia; cp -n "$D/silesia/samba" "$D/silesia/mozilla" "$D/mix/"
      get https://github.com/jpwhite3/northwind-SQLite3/raw/main/dist/northwind.db "$D/mix/northwind.db"
      get https://arxiv.org/pdf/1706.03762v7 "$D/mix/paper.pdf"
      if [ -n "${QZIP_CSV_DIR:-}" ]; then
        for f in youth.csv TRI_By_Name_1987_2014.csv Panel_2000_2022.csv; do
          [ -s "$QZIP_CSV_DIR/$f" ] && cp -n "$QZIP_CSV_DIR/$f" "$D/csv/"
        done
      fi ;;
    loghub)
      mkdir -p "$D/loghub"; L="$D/loghub"
      zen Android_v1.zip   3b35b3cc00d577a510cf9f416d59b3b3 Android.log   "$L/Android_v1.log"
      zen Apache.tar.gz    de9a42d12f9b60612631c67a5a9f8628 Apache.log    "$L/Apache.log"
      zen HPC.zip          15b3bcf44cf5c98e35451efa22a0de77 HPC.log       "$L/HPC.log"
      zen HealthApp.tar.gz cec2cca71da9c4f8e33eaa9b215f1b90 HealthApp.log "$L/HealthApp.log"
      zen Linux.tar.gz     6d1802d7778126f21c001c6aa7b6b106 Linux.log     "$L/Linux.log"
      zen Mac.tar.gz       e5d0558b6ec661c739e77c7ff1b71498 Mac.log       "$L/Mac.log"
      zen Proxifier.tar.gz 2612fce12cc3d16599ddb3db8e9c477a Proxifier.log "$L/Proxifier.log"
      zen SSH.tar.gz       a44e40b4348697dabf2bba56885e0a38 SSH.log       "$L/SSH.log"
      zen Zookeeper.tar.gz 11458b4f9fa0911c238f5c1189d4f2d4 Zookeeper.log "$L/Zookeeper.log"
      get "$ZEN/Hadoop.zip?download=1" "$dl/Hadoop.zip"
      [ "$(md5 "$dl/Hadoop.zip")" = 34e28a9943704fd54933e2b455829fcc ] || { echo "md5 mismatch: Hadoop.zip" >&2; exit 1; }
      if [ ! -s "$L/Hadoop.tar" ]; then   # the application_* folders as one deterministic tar
        rm -rf "$dl/hadoop" && mkdir -p "$dl/hadoop" && unzip -q "$dl/Hadoop.zip" -d "$dl/hadoop"
        (cd "$dl/hadoop" && $TAR cf "$L/Hadoop.tar" --sort=name --owner=0 --group=0 --numeric-owner \
          --mtime="2000-01-01 00:00Z" --mode=a+r application_*)
        rm -rf "$dl/hadoop"
      fi ;;
    silesia) silesia ;;
    *) echo "unknown group $g (mix, loghub, silesia)" >&2; exit 2 ;;
  esac
done

echo "[check] SHA-256 against bench/reproduce/SHA256SUMS"
bad=0; missing=0
while read -r want path; do
  case "$want" in ''|\#*) continue ;; esac
  g=${path%%/*}; want_g=$g; [ "$g" = csv ] && want_g=mix
  case " $GROUPS_ " in *" $want_g "*) ;; *) continue ;; esac
  f="$D/$path"
  if [ ! -s "$f" ]; then
    if [ "$g" = csv ]; then echo "  missing  $path (copy it into $D/csv or set QZIP_CSV_DIR; see REPRODUCE.md)"; missing=$((missing+1)); continue; fi
    echo "  MISSING  $path" >&2; bad=$((bad+1)); continue
  fi
  got=$(sha "$f")
  if [ "$got" = "$want" ]; then echo "  ok       $path"; else echo "  MISMATCH $path ($got)" >&2; bad=$((bad+1)); fi
done < "$HERE/SHA256SUMS"
[ "$bad" = 0 ] || { echo "$bad file(s) failed the checksum" >&2; exit 1; }
if [ "$missing" -gt 0 ]; then echo "corpus ready in $D ($missing optional CSV file(s) missing)"; else echo "corpus ready in $D"; fi
