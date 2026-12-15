#!/usr/bin/env bash
# desc: Proxmox host status via read-only API token: which containers/VMs are running or stopped, node CPU/memory/uptime, available updates
# keywords: proxmox, proxmox updates, containers, container, lxc, vm's, virtuele machines
# menu: Proxmox-status
set -euo pipefail
[ -r /etc/homelab-bot/bot.env ] && { set -a; . /etc/homelab-bot/bot.env; set +a; }
[ -n "${PVE_API:-}" ] && [ -n "${PVE_TOKEN:-}" ] || { echo "PVE_API/PVE_TOKEN not set"; exit 0; }
api() { curl -sk --max-time 15 -H "Authorization: PVEAPIToken=$PVE_TOKEN" "$PVE_API/api2/json/$1"; }
res="$(api cluster/resources)"
node="$(printf '%s' "$res" | python3 -c 'import json,sys;print(next(x["node"] for x in json.load(sys.stdin)["data"] if x["type"]=="node"))' 2>/dev/null || true)"
st="$([ -n "$node" ] && api "nodes/$node/status" || true)"
upd="$([ -n "$node" ] && api "nodes/$node/apt/update" || true)"
printf '%s\n%s\n%s' "$res" "$st" "$upd" | python3 -c '
import json, sys
raw = sys.stdin.read().split("\n", 2)
try:
    d = json.loads(raw[0])["data"]
except Exception:
    print("Proxmox API niet bereikbaar"); sys.exit(0)
guests = [x for x in d if x["type"] in ("lxc", "qemu") and not x.get("template")]
down = sorted((x for x in guests if x["status"] != "running"), key=lambda x: x["name"])
print("%d/%d containers en VMs draaien" % (len(guests) - len(down), len(guests)))
for x in down:
    print("Gestopt: %s (%s %s), status %s" % (x["name"], x["type"], x["vmid"], x["status"]))
try: kern = json.loads(raw[1])["data"]["current-kernel"]["release"]
except Exception: kern = "?"
for n in (x for x in d if x["type"] == "node"):
    u = n["uptime"]
    print("Node %s: %s, CPU %.0f%%, geheugen %.0f%%, uptime %dd %dh %dm, kernel %s" % (n["node"], n["status"], n["cpu"]*100, n["mem"]*100/n["maxmem"], u//86400, u%86400//3600, u%3600//60, kern))
try:
    ups = json.loads(raw[2])["data"]
    if ups:
        print("Updates beschikbaar (%d): %s" % (len(ups), ", ".join("%s %s" % (x["Package"], x["Version"]) for x in ups[:15]) + (" ..." if len(ups) > 15 else "")))
    else:
        print("Geen updates beschikbaar (host installeert ze automatisch)")
except Exception:
    print("Updates: onbekend (API-token mist rechten?)")
'
