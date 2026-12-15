#!/usr/bin/env bash
# Read-only game stats from Heronite play data synced from the PC (/var/lib/homelab-bot/pc/heronite). Prints plain text.
# desc: Games played on the PC (Heronite): playtime per game today and this week, running now, status changes, achievements
# keywords: games, gamen, gamed, gespeeld, speeltijd, heronite, achievements, trofee
# command: games
# menu: Gespeelde games (speeltijd, status, achievements)
set -euo pipefail
d="${HERONITE_DATA:-/var/lib/homelab-bot/pc/heronite}"
[ -r "$d/sessions.jsonl" ] || { echo "no Heronite data yet (pc/sync-heronite-to-lxc not run)"; exit 0; }
python3 - "$d" <<'PY'
import json, sys, os
from datetime import datetime, timedelta, timezone
d = sys.argv[1]
def rows(n):
    out = []
    try:
        for l in open(os.path.join(d, n)):
            try: out.append(json.loads(l))
            except ValueError: pass
    except OSError: pass
    return out
def ts(s): return datetime.fromisoformat(s.replace("Z", "+00:00"))
def hm(sec):
    m = round(sec / 60)
    return f"{m // 60}u{m % 60:02d}" if m >= 60 else f"{m} min"
now = datetime.now(timezone.utc)
today = datetime.now().astimezone().replace(hour=0, minute=0, second=0, microsecond=0)
week = now - timedelta(days=7)
ses = [r for r in rows("sessions.jsonl") if r.get("elapsedSeconds", 0) >= 60]  # ignore launcher blips
def per(since):
    t = {}
    for r in ses:
        if ts(r["startedAt"]) >= since: t[r["title"]] = t.get(r["title"], 0) + r["elapsedSeconds"]
    return sorted(t.items(), key=lambda x: -x[1])
try: latest = json.load(open(os.path.join(d, "latest.json")))
except (OSError, ValueError): latest = {}
if latest.get("at"):
    print(f"Data van PC: {ts(latest['at']).astimezone().strftime('%d-%m %H:%M')}")
    for g, v in (latest.get("running") or {}).items():
        print(f"Nu bezig: {latest['titles'].get(g, g)}")
for label, since in (("Vandaag", today), ("Laatste 7 dagen", week)):
    t = per(since)
    if t:
        print(f"{label}: totaal {hm(sum(s for _, s in t))}")
        for title, s in t: print(f"  {title}: {hm(s)}")
    else: print(f"{label}: niets gespeeld")
last = max(ses, key=lambda r: r["startedAt"], default=None)
if last: print(f"Laatst gespeeld: {last['title']} ({ts(last['endedAt']).astimezone().strftime('%d-%m %H:%M')})")
ch = [r for r in rows("status-changes.jsonl") if ts(r["at"]) >= week]
if ch:
    print("Statuswijzigingen (7 dagen):")
    for r in sorted(ch, key=lambda r: r["at"]): print(f"  {ts(r['at']).astimezone().strftime('%d-%m')} {r['title']} -> {r['status']}")
titles = latest.get("titles", {})
ach = {}
for r in rows("achievements.jsonl"): ach[r["game"]] = r  # last row per game wins
rec = [(ts(r["lastUnlockedAt"]), g, r) for g, r in ach.items() if r.get("lastUnlockedAt") and ts(r["lastUnlockedAt"]) >= week]
for when, g, r in sorted(rec, reverse=True):
    name = titles.get(g.replace("sideload_", "", 1), g)
    print(f"Achievements {name}: {r['unlocked']}/{r['total']} (laatst {when.astimezone().strftime('%d-%m')})")
PY
