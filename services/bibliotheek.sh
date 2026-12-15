#!/usr/bin/env bash
# desc: Library (bibliotheekmb.nl) reservations: title, author, status, queue position and whether a book is ready for pickup. Checked hourly by the separate bibliotheekmb-reserveringen project.
# keywords: bibliotheek, reservering, reserveringen, reserveringen bibliotheek, boek klaar, boeken
# menu: Bibliotheekreserveringen
# alias: bibliotheek-reserveringen, reserveringen, bibliotheekmb
set -euo pipefail
f="${BIBLIOTHEEK_JSON:-/var/lib/homelab-bot/bibliotheek.json}"
[ -r "$f" ] || { echo "No data yet ($f missing)"; exit 0; }
python3 - "$f" <<'P'
import json, sys
d = json.load(open(sys.argv[1]))
print(f"Reserveringen: {d['total']} ({d['ready']} klaar om af te halen), laatst gecontroleerd {d['updated']} UTC")
for x in d["items"]:
    pos = f", plek {x['queue_position']} in de rij" if x["queue_position"] and not x["ready"] else ""
    print(f"- {x['title']} ({x['author']}): {x['status']}{pos}; ophalen {x['pickup']}")
P
