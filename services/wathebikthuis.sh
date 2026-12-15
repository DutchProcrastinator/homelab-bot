#!/usr/bin/env bash
# desc: Library loans at home (wat heb ik thuis): borrowed books with days left, due date and whether renewable; flags those due within a week. Refreshed hourly by bibliotheekmb-reserveringen.
# keywords: wathebikthuis, thuis, uitgeleend, geleend, lening, leningen, terugbrengen, verlengen, inleveren
# menu: Wat heb ik thuis geleend
set -euo pipefail
f="${THUIS_JSON:-/var/lib/homelab-bot/thuis.json}"
[ -r "$f" ] || { echo "No data yet ($f missing)"; exit 0; }
python3 - "$f" "${WATHEBIKTHUIS_SOON:-}" <<'P'
import json, sys
d = json.load(open(sys.argv[1])); soon_only = bool(sys.argv[2])
items = sorted(d["items"], key=lambda x: (x["days_left"] is None, x["days_left"] or 0))
def left(x):
    n = x["days_left"]
    return "?" if n is None else f"{-n} dag(en) te laat" if n < 0 else "vandaag" if n == 0 else f"nog {n} dag{'en' if n != 1 else ''}"
def line(x):
    return f"- {x['title']} ({x['author']}): {left(x)} (tot {x['due']}), {'kan verlengd worden' if x['can_renew'] else 'niet te verlengen'}"
soon = [x for x in items if x["days_left"] is not None and x["days_left"] < 7]
if soon_only:
    print("\n".join(line(x) for x in soon)); sys.exit()
if not items:
    print("Je hebt niets thuis."); sys.exit()
print(f"Thuis: {len(items)} item(s), laatst gecontroleerd {d['updated']} UTC")
if soon:
    print(f"\nBinnen een week terug ({len(soon)}):"); print("\n".join(line(x) for x in soon))
rest = [x for x in items if x not in soon]
if rest:
    print("\nDaarna:"); print("\n".join(line(x) for x in rest))
P
