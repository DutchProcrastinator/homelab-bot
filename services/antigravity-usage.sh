#!/usr/bin/env bash
# desc: Antigravity (agy) usage limits: remaining weekly and 5-hour quota per model group, from antigravity-usage-tracker
# keywords: antigravity, agy, gemini
# command: agy
# menu: Antigravity-gebruik
set -euo pipefail
data="${AGY_USAGE_DATA:-/opt/antigravity-usage-tracker/data/usage.jsonl}"
[ -r "$data" ] || { echo "no usage data at $data"; exit 0; }
python3 - "$data" <<'PY'
import json, sys
from datetime import datetime, timezone
last = None
for line in open(sys.argv[1]):
    try: last = json.loads(line)
    except ValueError: pass
if not last: print("no snapshots"); sys.exit()
t = datetime.fromisoformat(last["timestamp"])
print(f"latest snapshot: {int((datetime.now(timezone.utc)-t).total_seconds()//60)} min ago")
for g in last["usage"]["command"]["data"]["groups"]:
    for b in g["buckets"]:
        r = f", resets {datetime.fromisoformat(b['reset_time'].replace('Z', '+00:00')).astimezone():%a %H:%M}" if b.get("reset_time") else ""
        print(f"{g['name']} {b['window']}: {b['remaining_fraction']*100:.0f}% remaining{r}")
PY
