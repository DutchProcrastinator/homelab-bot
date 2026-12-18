#!/usr/bin/env python3
"""Game stats from /var/lib/homelab-bot/games (synced by pc/sync-games-to-lxc) and the ASF ledger. Stdlib only.
`games.py games`: Steam playtime + sessions on the PC + Playnite library (/games). `games.py steam`: real Steam playtime only (/steam).
Real Steam playtime = Steam account playtime (all devices) minus ASF card-farming idle intervals."""
import json, sys, os
from datetime import datetime, timedelta, timezone
MODE = sys.argv[1] if len(sys.argv) > 1 else "games"
d = os.environ.get("GAMES_DATA", "/var/lib/homelab-bot/games")
ASF = os.environ.get("ASF_DATA", "/var/lib/homelab-bot/asf") + "/sessions.json"
if not os.path.exists(os.path.join(d, "latest.json")): sys.exit(print("no game data yet (pc/sync-games-to-lxc not run)"))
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
today = now.replace(hour=0, minute=0, second=0, microsecond=0)
fresh = now - loc(latest["at"]) < timedelta(minutes=30)
if MODE == "games": print(f"Data van PC: {loc(latest['at']).strftime('%d-%m %H:%M')}" + ("" if fresh else " (PC uit of niet verbonden)"))
for r in latest.get("running", []):
    if MODE == "games" and fresh and now - loc(r["start"]) < timedelta(hours=12):
        print(f"Nu bezig: {title(r)} (sinds {loc(r['start']).strftime('%H:%M')}, {hm((now - loc(r['start'])).total_seconds())})")
# Real Steam playtime = Steam's account playtime (all devices) minus ASF card-farming idle. asf-collect logs per run when ASF
# idled each game (`idle` intervals, UTC); that matches Steam within ~10 min for most games, so ASF-idled games get a 30-min margin (rounding per start/stop).
try: runs = list(json.load(open(ASF))["sessions"].values())
except (OSError, ValueError, KeyError): runs = []
utc = lambda s: datetime.strptime(s, "%Y-%m-%d %H:%M:%S").replace(tzinfo=timezone.utc)
idle_iv = {}
for r in runs:
    for g, a, b in r.get("idle", []): idle_iv.setdefault(g, []).append((utc(a), utc(b)))
def idle(app, a, b):
    """ASF idle seconds of app between a and b."""
    return sum(max((min(y, b) - max(x, a)).total_seconds(), 0) for x, y in idle_iv.get(app, []))
def real(minutes, idle_s):
    r = minutes * 60 - idle_s
    return r if r >= (30 * 60 if idle_s else 5 * 60) else 0
try: steam = json.load(open(os.path.join(d, "steam.json")))
except (OSError, ValueError): steam = {}
sname = lambda a: names.get(a) or f"app {a}"
def show(label, t, top=8):
    t = sorted(((n, s) for n, s in t.items() if s), key=lambda x: -x[1])
    if not t: print(f"  {label}: niets"); return
    print(f"  {label}: totaal {hm(sum(s for _, s in t))}")
    for n, s in t[:top]: print(f"    {n}: {hm(s)}")
def steam_windows(top):
    """Real playtime per window: today / 7 days from the sync deltas, 14 days from Steam's Playtime2wks."""
    at = loc(steam["at"])
    deltas = rows("steam-deltas.jsonl")
    if deltas:
        first = min(loc(r["since"]) for r in deltas)
        for label, since in (("Vandaag", today), ("Laatste 7 dagen", now - timedelta(days=7))):
            per_app = {}
            for r in deltas:
                if loc(r["at"]) > since:
                    m, i = per_app.get(r["appid"], (0, 0))
                    per_app[r["appid"]] = (m + r["min"], i + idle(r["appid"], max(loc(r["since"]), since), loc(r["at"])))
            show(label + ("" if first <= since else f" (sinds {first.strftime('%d-%m %H:%M')})"), {sname(a): real(m, i) for a, (m, i) in per_app.items()}, top)
    show("Laatste 14 dagen", {sname(a): real(v[1], idle(a, at - timedelta(days=14), at)) for a, v in steam["apps"].items() if v[1]}, top)
if MODE == "steam":
    if not steam.get("apps"): sys.exit(print("no Steam playtime yet (pc/sync-games-to-lxc not run)"))
    at = loc(steam["at"])
    print(f"Echte Steam-speeltijd, alle apparaten, zonder ASF-idle (Steam-stand {at.strftime('%d-%m %H:%M')}"
          + ("" if now - at < timedelta(minutes=30) else ", PC uit") + "):")
    steam_windows(10)
    w = at - timedelta(days=14)
    asf14 = sum(idle(a, w, at) for a in idle_iv)
    if asf14: print(f"ASF idlede in die 14 dagen {hm(asf14)} over {sum(1 for a in idle_iv if idle(a, w, at))} games (niet meegeteld)")
    epoch = datetime.min.replace(tzinfo=timezone.utc)
    tot = sorted(((sname(a), real(v[0], idle(a, epoch, now))) for a, v in steam["apps"].items()), key=lambda x: -x[1])
    print("Meest gespeeld ooit (Steam-totaal min bekende ASF-idle; ASF-idle vóór 09-2024 en 11-2024..10-2026 onbekend, tot ~5 u per gefarmde game):")
    for n, s in tot[:10]: print(f"  {n}: {hm(s)}")
    print(f"Games met speeltijd op Steam: {len(steam['apps'])}, waarvan {len(idle_iv)} ooit door ASF geïdled (sinds 09-2024)")
    sys.exit()
if steam.get("apps"):
    print(f"Echte Steam-speeltijd (alle apparaten, ASF-idle eraf; Steam-stand {loc(steam['at']).strftime('%d-%m %H:%M')}, meer via /steam):")
    steam_windows(8)
ses = [r for r in rows("sessions.jsonl") if (ts(r["end"]) - ts(r["start"])).total_seconds() >= 60]  # skip launch blips
def per(since):
    t = {}
    for r in ses:
        a, b = max(loc(r["start"]), since), loc(r["end"])
        if b > a: t[title(r)] = t.get(title(r), 0) + (b - a).total_seconds()
    return sorted(t.items(), key=lambda x: -x[1])
print("Sessies op deze PC (Steam):")
for label, since, top in (("Vandaag", today, 99), ("Laatste 7 dagen", now - timedelta(days=7), 99), ("Laatste 30 dagen", now - timedelta(days=30), 5)):
    t = per(since)
    if not t: print(f"  {label}: niets gespeeld"); continue
    print(f"  {label}: totaal {hm(sum(s for _, s in t))}" + (f", {len(t)} games" if len(t) > 1 else ""))
    for name, s in t[:top]: print(f"    {name}: {hm(s)}")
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
    tot = [(g["name"], real(steam["apps"][g["appid"]][0], idle(g["appid"], datetime.min.replace(tzinfo=timezone.utc), now)))
           for g in lib if g["appid"] and g["appid"] in steam.get("apps", {})]
    tot = [x for x in sorted(tot, key=lambda x: -x[1]) if x[1]]
    if tot: print("Steam-totaal min bekende ASF-idle (bovengrens: ASF-idle vóór 09-2024 en van 11-2024 tot 10-2026 is onbekend): "
                  + ", ".join(f"{n} {hm(s)}" for n, s in tot[:6]))
    big = sorted(inst, key=lambda g: -g["size"])[:3]
    print("Grootste: " + ", ".join(f"{g['name']} ({g['size'] / 1e9:.0f} GB)" for g in big))
week = now - timedelta(days=7)
new = [g for g in lib if g.get("added") and loc(g["added"]) >= week]
if new: print("Nieuw in Playnite (7 dagen): " + ", ".join(g["name"] for g in new))
ch = [r for r in rows("status-changes.jsonl") if loc(r["at"]) >= week and r["status"] != "toegevoegd"]
if ch:
    print("Statuswijzigingen (7 dagen):")
    for r in ch: print(f"  {loc(r['at']).strftime('%d-%m')} {r['title']}: {r['from']} -> {r['status']}")