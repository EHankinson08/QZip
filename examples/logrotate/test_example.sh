#!/usr/bin/env bash
# Force one rotation of a generated log through qze-pipe and check the round trip.
#   QZE=/path/to/qze bash examples/logrotate/test_example.sh
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
LR=$(command -v logrotate || echo /usr/sbin/logrotate)
export QZE=${QZE:-$(command -v qze || echo "$HERE/../../src/native/qze")}
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
python3 - "$w/app.log" <<'PY'
import random, sys
r = random.Random(3)
with open(sys.argv[1], "w") as f:
    for i in range(50000):
        f.write(f"2024-06-{1 + i % 28:02d}T12:{i % 60:02d}:{(i * 13) % 60:02d}Z INFO req={i} path=/api/{r.choice(['users','orders','items'])} status={r.choice([200,200,200,404,500])} ms={r.randint(1,900)}\n")
PY
cp "$w/app.log" "$w/orig.log"
sed -e "s#/var/log/myapp/\*.log#$w/app.log#" -e "s#/usr/local/bin/qze-pipe#$HERE/qze-pipe#g" -e '/delaycompress/d' \
  "$HERE/qzip.logrotate" > "$w/conf"
"$LR" -s "$w/state" -f "$w/conf"
"$HERE/qze-pipe" -d < "$w/app.log.1.qze" > "$w/back.log"
cmp "$w/orig.log" "$w/back.log"
echo "ok: $(wc -c < "$w/orig.log") B log -> $(wc -c < "$w/app.log.1.qze") B app.log.1.qze, round trip identical"
