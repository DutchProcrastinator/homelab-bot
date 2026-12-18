#!/usr/bin/env python3
"""ASF farming statistics from the ledger written by bin/asf-collect. No LLM, stdlib only, linear in the number of runs.
Usage: asf-stats.py [N|--days N]  (default: everything)"""
import json, os, sys
from collections import defaultdict
from datetime import datetime, timedelta

P = "%Y-%m-%d %H:%M:%S"
try:
    db = json.load(open(os.environ.get("ASF_DATA", "/var/lib/homelab-bot/asf") + "/sessions.json"))
except (OSError, ValueError):
    print("No ASF ledger yet (asf-collect has not run)"); sys.exit()
runs = sorted(db["sessions"].values(), key=lambda r: r["start"])
args = [a for a in sys.argv[1:] if a != "--days"]
if args and args[0].isdigit():
    cut = (datetime.now() - timedelta(days=int(args[0]))).strftime(P)
    runs = [r for r in runs if r["start"] >= cut]
if not runs:
    print("No farming runs recorded"); sys.exit()
hm = lambda sec: f"{int(sec) // 3600}h{int(sec) % 3600 // 60:02d}"
dt = lambda x: datetime.strptime(x, P)
wall = lambda r: (dt(r["end"]) - dt(r["start"])).total_seconds()
done = [r for r in runs if r["end"]]
cards = lambda r: r["cards"] - r["left"]
tot_s, tot_c = sum(wall(r) for r in done), sum(r["cards"] for r in done)
span = (dt(runs[-1]["start"]) - dt(runs[0]["start"])).days + 1
# days on which a run was active (long gaps without ASF, e.g. 2024 -> 2026, would make a calendar-day average meaningless)
active = {(dt(r["start"]) + timedelta(days=i)).date() for r in done for i in range((dt(r["end"]).date() - dt(r["start"]).date()).days + 1)}

print(f"ASF farming {runs[0]['start'][:10]} .. {runs[-1]['start'][:10]} ({span} days)")
print(f"Runs: {len(runs)} ({len(done)} finished, {len(runs) - len(done)} open), {sum(r['games'] for r in runs)} games, {sum(cards(r) for r in runs)} cards")
if done:
    print(f"Time farming: {hm(tot_s)} ({hm(tot_s / len(active))}/day avg over {len(active)} farming days)")
    print(f"Per run: avg {hm(tot_s / len(done))}, {tot_c / len(done):.1f} cards; {tot_c / (tot_s / 3600):.1f} cards/hour overall")
    lg = max(done, key=wall)
    print(f"Longest run: {hm(wall(lg))} on {lg['start'][:10]} ({lg['games']} games, {lg['cards']} cards)")
    print(f"Interruptions: {sum(r['interruptions'] for r in runs)} ({sum(1 for r in runs if r['interruptions'])} runs affected)")

wk = defaultdict(lambda: [0, 0, 0.0])
for r in runs:
    d = dt(r["start"]); k = (d - timedelta(days=d.weekday())).strftime("%Y-%m-%d")
    wk[k][0] += 1; wk[k][1] += cards(r); wk[k][2] += wall(r) if r["end"] else 0
print("\nPer week (starting Monday):")
for k in sorted(wk)[-8:]:
    n, c, s = wk[k]; print(f"  {k}: {n} runs, {c} cards, {hm(s)}")

pg = defaultdict(lambda: [0, 0])  # appid -> [runs, solo playtime s]
for r in runs:
    for a in r["appids"]:
        pg[a][0] += 1
    for a, s in r.get("per_game", {}).items():
        pg[a][1] += s
if pg:
    nm = lambda a: db["names"].get(a, a)
    top = sorted(pg.items(), key=lambda kv: (-kv[1][1], -kv[1][0]))[:10]
    print("\nGames (top 10 by playtime; playtime counted for games finished one at a time):")
    for a, (n, s) in top:
        print(f"  {nm(a)}: {n} run(s)" + (f", {hm(s)}" if s else ""))
