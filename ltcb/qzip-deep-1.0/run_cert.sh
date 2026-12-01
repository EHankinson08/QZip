#!/bin/bash
# QZip Deep 1.0: enwik9 certification run (encode, fresh-directory decode, cmp + SHA-256).
# Usage:  ORIG=/absolute/path/to/enwik9 COMP9=/absolute/path/to/comp9_S3 CERT_DIR=/some/workdir ./run_cert.sh
# Each stage runs on one core at the lowest priority inside a 28 GiB memory cap (systemd user scope).
# Stages are resumable at stage granularity: a finished stage leaves a DONE file; an interrupted stage restarts from zero.
set -u
C=${CERT_DIR:-$PWD/cert}; ORIG=${ORIG:?set ORIG to the absolute path of enwik9}; COMP9=${COMP9:?set COMP9 to comp9_S3}
ORIG_SHA=159b85351e5f76e60cbe32e04c677847a9ecba3adc79addab6f4c6c7aa3744bc
CORE=${CERT_CORE:-0}; mkdir -p "$C"; L=$C/cert.log
log() { echo "$(date '+%F %T %Z') $*" >> "$L"; }
RUN() { # $1 = stage name; rest = command (cwd = current dir)
  local n=$1; shift
  /usr/bin/time -v -o $n.time systemd-run --user --scope -q --unit=qzip-cert-$n-$(date +%s) -p MemoryMax=28G -p MemorySwapMax=0 \
    nice -n 19 ionice -c3 taskset -c $CORE env -i PATH=/usr/bin:/bin HOME=$PWD TMPDIR=$PWD LC_ALL=C LANG=C TZ=UTC "$@" > $n.out 2> $n.err
}
# ---- encode
if [ ! -f "$C/enc/DONE" ]; then
  log "ENCODE start (comp9 sha $(sha256sum "$COMP9" | cut -c1-16), core $CORE)"
  rm -rf "$C/enc"; mkdir -p "$C/enc"; cd "$C/enc"
  cp "$COMP9" comp9; chmod +x comp9; ln -s "$ORIG" enwik9
  t0=$(date +%s); RUN enc ./comp9; rc=$?
  log "ENCODE exit rc=$rc after $(( $(date +%s) - t0 )) s"
  if [ $rc -ne 0 ] || [ ! -s archive9 ]; then log "ENCODE FAILED"; echo "FAILED encode rc=$rc $(date -Is)" > "$C/RESULT"; exit 1; fi
  sha256sum archive9 > archive9.sha256; stat -c %s archive9 > archive9.size
  rm -f .main .main_phda9prepr .main_reordered archive9.cmix.temp ppm.page 2>/dev/null   # encoder temp files
  log "ENCODE DONE archive9 $(cat archive9.size) B sha $(cut -c1-16 archive9.sha256)"; touch DONE
fi
# ---- decode (fresh directory holding only archive9)
if [ ! -f "$C/dec/DONE" ]; then
  log "DECODE start"
  rm -rf "$C/dec"; mkdir -p "$C/dec"; cd "$C/dec"
  cp "$C/enc/archive9" .; chmod +x archive9
  t0=$(date +%s); RUN dec ./archive9; rc=$?
  log "DECODE exit rc=$rc after $(( $(date +%s) - t0 )) s"
  if [ $rc -ne 0 ] || [ ! -s enwik9_uncompressed ]; then log "DECODE FAILED"; echo "FAILED decode rc=$rc $(date -Is)" > "$C/RESULT"; exit 1; fi
  touch DONE
fi
# ---- verify
cd "$C/dec"
cmp -s enwik9_uncompressed "$ORIG"; crc=$?
dsha=$(sha256sum enwik9_uncompressed | cut -d" " -f1)
A=$(cat "$C/enc/archive9.size")
if [ $crc -eq 0 ] && [ "$dsha" = "$ORIG_SHA" ]; then st=PASS; else st=FAIL; fi
{ echo "status=$st"; echo "archive9_bytes=$A"; echo "archive9_sha256=$(cut -d' ' -f1 "$C/enc/archive9.sha256")"
  echo "vs_LTCB1_ex-girlfriend-2.0=88983124 delta=$((A-88983124))"; echo "cmp_exit=$crc decoded_sha256=$dsha orig_sha256=$ORIG_SHA"
  echo "comp9_sha256=$(sha256sum "$COMP9" | cut -d' ' -f1)"; echo "finished=$(date -Is)"; } > "$C/RESULT"
[ $st = PASS ] && rm -f "$C/dec/enwik9_uncompressed"   # 1 GB copy, verified identical
log "VERIFY $st archive9=$A B (delta vs ex-girlfriend 2.0 $((A-88983124)))"
