#!/usr/bin/env bash
# desc: Claude subscription usage limits (5-hour and weekly window utilization, resets, recent peaks) from claude-usage-tracker
set -euo pipefail
# keywords: claude gebruik, usage, limiet, claude-usage
# command: claude
# menu: Claude-gebruikslimieten
data="${CLAUDE_USAGE_DATA:-/opt/claude-usage-tracker/data/claude_usage.jsonl}"
[ -r "$data" ] || { echo "no usage data at $data"; exit 0; }
echo "tracker dashboard: $(systemctl is-active claude-usage-dashboard.service || true)"
python3 - "$data" <<'PY'
import json, sys
from datetime import datetime, timedelta, timezone
rows = []
for line in open(sys.argv[1]):
    try: rows.append(json.loads(line))
    except ValueError: pass
if not rows: print("no snapshots"); sys.exit()
now = datetime.now(timezone.utc)
last = rows[-1]
t = datetime.fromisoformat(last["timestamp"])
print(f"latest snapshot: {int((now-t).total_seconds()//60)} min ago")
for k, label in (("five_hour", "5-hour window"), ("seven_day", "weekly window")):
    w = last["usage"].get(k)
    if not w: continue
    reset = datetime.fromisoformat(w["resets_at"])
    mins = int((reset-now).total_seconds()//60)
    print(f"{label}: {w['utilization_precise']}% used, resets in {mins//60}h{mins%60:02d}m ({reset.astimezone():%a %H:%M})")
cut = now - timedelta(hours=24)
for k, label in (("five_hour", "5-hour"), ("seven_day", "weekly")):
    v = [r["usage"][k]["utilization_precise"] for r in rows
         if k in r["usage"] and r["usage"][k] and datetime.fromisoformat(r["timestamp"]) >= cut]
    if v: print(f"last 24h {label} peak: {max(v)}% (n={len(v)} snapshots)")
PY
