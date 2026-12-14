#!/usr/bin/env bash
# desc: Proxmox host status via read-only API token: which containers/VMs are running or stopped, node CPU/memory/uptime
# keywords: proxmox, containers, container, lxc, vm's, virtuele machines
set -euo pipefail
[ -r /etc/homelab-bot/bot.env ] && { set -a; . /etc/homelab-bot/bot.env; set +a; }
[ -n "${PVE_API:-}" ] && [ -n "${PVE_TOKEN:-}" ] || { echo "PVE_API/PVE_TOKEN not set"; exit 0; }
curl -sk --max-time 15 -H "Authorization: PVEAPIToken=$PVE_TOKEN" "$PVE_API/api2/json/cluster/resources" | python3 -c '
import json, sys
try:
    d = json.load(sys.stdin)["data"]
except Exception:
    print("Proxmox API niet bereikbaar"); sys.exit(0)
guests = [x for x in d if x["type"] in ("lxc", "qemu") and not x.get("template")]
down = sorted((x for x in guests if x["status"] != "running"), key=lambda x: x["name"])
print("%d/%d containers/VMs running" % (len(guests) - len(down), len(guests)))
for x in down:
    print("DOWN: %s (%s %s) status=%s" % (x["name"], x["type"], x["vmid"], x["status"]))
for n in (x for x in d if x["type"] == "node"):
    print("node %s: %s, cpu %.0f%%, mem %.0f%%, uptime %dd" % (n["node"], n["status"], n["cpu"]*100, n["mem"]*100/n["maxmem"], n["uptime"]//86400))
'
