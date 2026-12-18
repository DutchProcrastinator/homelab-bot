#!/usr/bin/env bash
# Read-only game stats of the PC: Steam play sessions + Playnite library, synced by pc/sync-games-to-lxc (/var/lib/homelab-bot/games).
# desc: Games played on the PC: playtime per game today, this week and month, running now, last played, Playnite library and status changes
# keywords: games, gamen, gamed, gespeeld, speeltijd, playnite, spelletjes
# command: games
# menu: Gespeelde games (speeltijd, Playnite-bibliotheek)
set -euo pipefail
d="${GAMES_DATA:-/var/lib/homelab-bot/games}"
[ -r "$d/latest.json" ] || { echo "no game data yet (pc/sync-games-to-lxc not run)"; exit 0; }
python3 - "$d" <<'PY'
import json, sys, os
from datetime import datetime, timedelta, timezone
d = sys.argv[1]
def rows(n):
    try: return [json.loads(l) for l in open(os.path.join(d, n)) if l.strip()]
    except (OSError, ValueError): return []
ts = lambda s: datetime.fromisoformat(s.replace("Z", "+00:00"))
loc = lambda s: ts(s).astimezone()
def hm(sec):
    m = round(sec / 60)
    return f"{m // 60}u{m % 60:02d}" if m >= 60 else f"{m} min"
latest = json.load(open(os.path.join(d, "latest.json")))
try: names = json.load(open(os.path.join(d, "names.json")))
except (OSError, ValueError): names = {}
title = lambda r: names.get(r["appid"]) or r["title"]
now = datetime.now().astimezone()
fresh = now - loc(latest["at"]) < timedelta(minutes=30)
print(f"Data van PC: {loc(latest['at']).strftime('%d-%m %H:%M')}" + ("" if fresh else " (PC uit of niet verbonden)"))
for r in latest.get("running", []):
    if fresh and now - loc(r["start"]) < timedelta(hours=12):
        print(f"Nu bezig: {title(r)} (sinds {loc(r['start']).strftime('%H:%M')}, {hm((now - loc(r['start'])).total_seconds())})")
ses = [r for r in rows("sessions.jsonl") if (ts(r["end"]) - ts(r["start"])).total_seconds() >= 60]  # skip launch blips
def per(since):
    t = {}
    for r in ses:
        a, b = max(loc(r["start"]), since), loc(r["end"])
        if b > a: t[title(r)] = t.get(title(r), 0) + (b - a).total_seconds()
    return sorted(t.items(), key=lambda x: -x[1])
today = now.replace(hour=0, minute=0, second=0, microsecond=0)
for label, since, top in (("Vandaag", today, 99), ("Laatste 7 dagen", now - timedelta(days=7), 99), ("Laatste 30 dagen", now - timedelta(days=30), 5)):
    t = per(since)
    if not t: print(f"{label}: niets gespeeld"); continue
    print(f"{label}: totaal {hm(sum(s for _, s in t))}" + (f", {len(t)} games" if len(t) > 1 else ""))
    for name, s in t[:top]: print(f"  {name}: {hm(s)}")
last = max(ses, key=lambda r: r["end"], default=None)
if last: print(f"Laatst gespeeld: {title(last)} ({loc(last['end']).strftime('%d-%m %H:%M')})")
if ses: print(f"Speeltijd bijgehouden sinds {loc(min(r['start'] for r in ses)).strftime('%d-%m-%Y')} (Steam-sessies op de PC)")
lib = [g for g in latest.get("library", []) if not g["hidden"]]
if lib:
    inst = [g for g in lib if g["installed"]]
    st = {}
    for g in lib: st[g["status"] or "?"] = st.get(g["status"] or "?", 0) + 1
    print(f"Playnite: {len(lib)} games, {len(inst)} geïnstalleerd ({sum(g['size'] for g in inst) / 1e9:.0f} GB); "
          + ", ".join(f"{n} {k.lower()}" for k, n in sorted(st.items(), key=lambda x: -x[1])))
    playing = [g["name"] for g in lib if g["status"] == "Playing"]
    if playing: print("Status 'Playing': " + ", ".join(playing))
    big = sorted(inst, key=lambda g: -g["size"])[:3]
    print("Grootste: " + ", ".join(f"{g['name']} ({g['size'] / 1e9:.0f} GB)" for g in big))
week = now - timedelta(days=7)
new = [g for g in lib if g.get("added") and loc(g["added"]) >= week]
if new: print("Nieuw in Playnite (7 dagen): " + ", ".join(g["name"] for g in new))
ch = [r for r in rows("status-changes.jsonl") if loc(r["at"]) >= week and r["status"] != "toegevoegd"]
if ch:
    print("Statuswijzigingen (7 dagen):")
    for r in ch: print(f"  {loc(r['at']).strftime('%d-%m')} {r['title']}: {r['from']} -> {r['status']}")
PY
