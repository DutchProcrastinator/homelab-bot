#!/usr/bin/env bash
# Read-only stats for LibreLinkUp-Monitor (glucose, mmol/L). Prints plain text.
# desc: Glucose / blood sugar readings from LibreLinkUp-Monitor (latest value, 24h and 7-day average, min, max, time in range)
# keywords: glucose, suiker, bloedsuiker, libre, librelink, diabetes
# command: glucose
# menu: Glucose (LibreLinkUp)
set -euo pipefail
data="${LIBRELINK_DATA:-/root/Documents/.librelink/glucose.jsonl}"
echo "service: $(systemctl is-active librelinkup-monitor.service || true)"
[ -r "$data" ] || { echo "data file not readable: $data"; exit 0; }
python3 - "$data" <<'PY'
import json, sys, statistics
from datetime import datetime, timedelta
rows = {}
for line in open(sys.argv[1]):
    try:
        r = json.loads(line)
        rows[r["timestamp"]] = r["value"]  # dedupe on timestamp
    except (ValueError, KeyError):
        continue
if not rows:
    print("no readings"); sys.exit()
ts = sorted(rows)
last = datetime.fromisoformat(ts[-1])
print(f"last reading: {rows[ts[-1]]} mmol/L at {ts[-1]} ({int((datetime.now()-last).total_seconds()//60)} min ago)")
def window(h):
    cut = (last - timedelta(hours=h)).isoformat(sep=" ")
    return [rows[t] for t in ts if t >= cut]
for h in (24, 168):
    v = window(h)
    if not v: continue
    inr = sum(3.9 <= x <= 10.0 for x in v) * 100 // len(v)
    lo = sum(x < 3.9 for x in v) * 100 // len(v)
    hi = sum(x > 10.0 for x in v) * 100 // len(v)
    print(f"last {h}h: n={len(v)} avg={statistics.mean(v):.1f} min={min(v)} max={max(v)} "
          f"in-range(3.9-10)={inr}% low={lo}% high={hi}%")
PY
