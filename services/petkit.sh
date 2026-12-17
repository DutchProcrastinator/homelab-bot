#!/usr/bin/env bash
# Reads /var/lib/homelab-bot/petkit/{latest.json,events.jsonl} written by bin/petkit-collect (PetKit cloud).
# desc: PetKit cat feeder (katvoer): current state (food, errors, battery) and the feed/eat log of the last 7 days
# keywords: katvoer, petkit, voerbak, voerautomaat, kat gevoerd, brokjes
# command: katvoer
# menu: PetKit katvoer: status en log laatste 7 dagen
# alias: petkit
set -euo pipefail
d="${PETKIT_DIR:-/var/lib/homelab-bot/petkit}"
python3 - "$d" <<'PY'
import json, os, sys, time
from datetime import datetime
d = sys.argv[1]
try: s = json.load(open(os.path.join(d, "latest.json")))
except (OSError, ValueError):
    print("PetKit: nog geen data (collector draait nog niet of geen PETKIT_USER/PETKIT_PASS in bot.env)"); sys.exit()
age = (time.time() - s.get("ts", 0)) / 60
print(f"PetKit, laatst bijgewerkt {int(age)} min geleden" + ("" if s.get("ok") else f" (VERBINDING MISLUKT: {s.get('error')})"))
for dev in s.get("devices", []):
    st = dev.get("state", {})
    bits = []
    for k, lab in (("food", "voer"), ("battery_power", "batterij"), ("battery_status", "batterijstatus"), ("block", "geblokkeerd"), ("door", "deur"), ("error_msg", "fout")):
        if st.get(k) not in (None, ""): bits.append(f"{lab}={st[k]}")
    print(f"\n{dev['name']} ({dev.get('type')}): " + (", ".join(bits) or "geen status"))
rows = []
try:
    rows = [json.loads(l) for l in open(os.path.join(d, "events.jsonl"))]
except (OSError, ValueError): pass
cut = time.time() - 7 * 86400
rows = [r for r in rows if r["t"] >= cut]
print(f"\nLog laatste 7 dagen ({len(rows)} gebeurtenissen):")
if not rows: print("(leeg; de log bouwt zich op vanaf de eerste poll)")
for r in rows:
    e = r["ev"]
    amt = next((e[k] for k in ("real_amount", "amount", "eat_weight", "add_amount") if e.get(k) is not None), None)
    what = e.get("kind", "?") + (f" {amt}" if amt is not None else "")
    extra = next((str(e[k]) for k in ("desc", "name", "event", "enum_event_type", "state") if e.get(k)), "")
    print(f"{datetime.fromtimestamp(r['t']):%a %d-%m %H:%M} {r['dev']}: {what} {extra}".rstrip())
PY
