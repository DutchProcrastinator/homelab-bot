#!/usr/bin/env python3
"""Read-only ArchiSteamFarm stats via its IPC API. Stdlib only.
Reads ASF_URL and ASF_PASSWORD (header `Authentication`) from the environment."""
import json, os, sys, urllib.request
from datetime import datetime, timedelta, timezone
import asf_wallet as W

base, pw = os.environ.get("ASF_URL", "").rstrip("/"), os.environ.get("ASF_PASSWORD", "")
if not base or not pw:
    print("ASF_URL/ASF_PASSWORD not set"); sys.exit()


def get(path):
    req = urllib.request.Request(base + "/Api" + path, headers={"Authentication": pw})
    with urllib.request.urlopen(req, timeout=15) as r:
        return json.load(r)["Result"]


try:
    asf, bots = get("/ASF"), get("/Bot/ASF")
except Exception as e:
    print(f"ASF not reachable: {type(e).__name__}"); sys.exit()

start = datetime.fromisoformat(asf["ProcessStartTime"].replace("Z", "+00:00"))
up = datetime.now(timezone.utc) - start
print(f"ASF {asf['Version']}{' (update available)' if asf.get('CanUpdate') else ''}, up {up.days}d {up.seconds // 3600}h, {asf['MemoryUsage'] / 1024:.0f} MiB")
for name, b in bots.items():
    cf = b["CardsFarmer"]
    state = "offline" if not b["IsConnectedAndLoggedOn"] else "farming" if cf["NowFarming"] else "paused" if cf["Paused"] else "idle"
    line = f"{name}: {state}"
    if cf["NowFarming"]:
        games = ", ".join(g["GameName"] for g in cf["CurrentGamesFarming"][:3])
        line += f" ({games}), {len(cf['GamesToFarm'])} games left, ~{cf['TimeRemaining']} to go"
    elif b["IsConnectedAndLoggedOn"]:
        line += f", {len(cf['GamesToFarm'])} games with cards left"
    print(line)
    if b.get("WalletBalance") or b.get("WalletBalanceDelayed"):
        cur = W.CUR.get(b.get("WalletCurrency"), "")
        pend = b.get("WalletBalanceDelayed", 0)
        print(f"  Wallet: {W.money(b.get('WalletBalance', 0), cur)}" + (f" (+{W.money(pend, cur)} pending)" if pend else ""))

# Wallet history from the ledger written by bin/asf-collect (all wallet money = card sales)
hist = W.rows()
if hist:
    now = datetime.now().astimezone()
    parts = []
    for label, since in (("today", now.strftime("%Y-%m-%d")), ("7 days", (now - timedelta(days=7)).isoformat(timespec="seconds")),
                         ("this month", now.strftime("%Y-%m")), ("this year", now.strftime("%Y")), ("total", "")):
        e, s, cur = W.changes(since)
        parts.append(f"{W.money(e, cur, plus=True)} {label}" + (f" (spent {W.money(s, cur)})" if s else ""))
    print(f"  Card sales: {', '.join(parts)} (tracked since {hist[0]['ts'][:10]})")

# Farming runs from the ledger written by bin/asf-collect
try:
    db = json.load(open(os.environ.get("ASF_DATA", "/var/lib/homelab-bot/asf") + "/sessions.json"))
except (OSError, ValueError):
    db = None
if db and db["sessions"]:
    runs = sorted(db["sessions"].values(), key=lambda r: r["start"])
    P = "%Y-%m-%d %H:%M:%S"
    hm = lambda sec: f"{int(sec) // 3600}h{int(sec) % 3600 // 60:02d}"
    done = [r for r in runs if r["end"]]
    print(f"\nFarming runs since {runs[0]['start'][:10]}: {len(runs)} ({len(done)} finished), "
          f"{sum(r['games'] for r in runs)} games, {sum(r['cards'] - r['left'] for r in runs)} cards, "
          f"{hm(sum((datetime.strptime(r['end'], P) - datetime.strptime(r['start'], P)).total_seconds() for r in done))} total")
    for r in runs[-5:]:
        a = datetime.strptime(r["start"], P)
        end = datetime.strptime(r["end"], P) if r["end"] else None
        names = ", ".join(db["names"].get(i, i) for i in r["appids"][:4]) or "?"
        wall = hm((end - a).total_seconds()) if end else "running"
        extra = f", {r['interruptions']} interruptions" if r["interruptions"] else ""
        print(f"  {a:%a %d %b %H:%M}: {r['games']} game(s), {r['cards'] - r['left']}/{r['cards']} cards, {wall}{extra} ({names})")
