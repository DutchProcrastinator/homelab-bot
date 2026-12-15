#!/usr/bin/env bash
# desc: Token usage and call count of this bot's own Claude calls (today, last 7 days, all time), summed from session logs
# keywords: bot gebruik, bot tokens, bot kosten, homelab-bot, tokens, tokenverbruik
# command: botgebruik
# menu: Tokengebruik van deze bot
set -euo pipefail
dir="${HOMELAB_BOT_SESSIONS:-/root/.claude/projects/-opt-homelab-bot}"
ls "$dir"/*.jsonl >/dev/null 2>&1 || { echo "no session logs in $dir"; exit 0; }
python3 - "$dir" <<'PY'
import glob, json, sys
from datetime import datetime, timedelta, timezone
seen, rows = set(), []
for f in glob.glob(sys.argv[1] + "/*.jsonl"):
    for line in open(f):
        try: d = json.loads(line)
        except ValueError: continue
        m = d.get("message") or {}
        u = m.get("usage")
        if d.get("type") != "assistant" or not u or m.get("id") in seen: continue
        seen.add(m.get("id"))
        rows.append((datetime.fromisoformat(d["timestamp"].replace("Z", "+00:00")), u))
now = datetime.now(timezone.utc)
def total(since):
    r = [u for t, u in rows if t >= since]
    s = lambda k: sum(u.get(k, 0) for u in r)
    return f"{len(r)} calls, input {s('input_tokens')}, cache-write {s('cache_creation_input_tokens')}, cache-read {s('cache_read_input_tokens')}, output {s('output_tokens')}"
print("today (UTC):", total(now.replace(hour=0, minute=0, second=0, microsecond=0)))
print("last 7 days:", total(now - timedelta(days=7)))
print("all time:", total(datetime.min.replace(tzinfo=timezone.utc)))
PY
