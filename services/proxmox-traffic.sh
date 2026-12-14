#!/usr/bin/env bash
# desc: Network traffic of the Proxmox host and its containers/VMs (today since midnight and last 24h, top guests), from the read-only Proxmox API
# keywords: proxmox-verkeer, proxmox netwerk, containerverkeer, gastenverkeer
set -euo pipefail
[ -r /etc/homelab-bot/bot.env ] && { set -a; . /etc/homelab-bot/bot.env; set +a; }
[ -n "${PVE_API:-}" ] && [ -n "${PVE_TOKEN:-}" ] || { echo "PVE_API/PVE_TOKEN not set"; exit 0; }
python3 - <<'PY'
import json, os, ssl, time, urllib.request
ctx = ssl.create_default_context(); ctx.check_hostname = False; ctx.verify_mode = ssl.CERT_NONE
def api(path):
    r = urllib.request.Request(os.environ["PVE_API"] + "/api2/json/" + path, headers={"Authorization": "PVEAPIToken=" + os.environ["PVE_TOKEN"]})
    return json.load(urllib.request.urlopen(r, timeout=15, context=ctx))["data"]
def human(b):
    for u in ("B", "KiB", "MiB", "GiB", "TiB"):
        if b < 1024 or u == "TiB": return "%.1f %s" % (b, u)
        b /= 1024
midnight = time.mktime(time.localtime()[:3] + (0, 0, 0, 0, 0, -1))
def traffic(path):
    """(down, up) bytes today and in the last 24h; rrddata has 1-minute rate samples in bytes/s."""
    rows = api(path + "/rrddata?timeframe=day&cf=AVERAGE")
    t = [0, 0, 0, 0]
    for r in rows:
        i, o = (r.get("netin") or 0) * 60, (r.get("netout") or 0) * 60
        t[2] += i; t[3] += o
        if r["time"] >= midnight: t[0] += i; t[1] += o
    return t
try:
    res = api("cluster/resources")
    node = next(x["node"] for x in res if x["type"] == "node")
    n = traffic("nodes/" + node)
    print("Host %s: vandaag %s down / %s up; laatste 24u %s down / %s up" % (node, human(n[0]), human(n[1]), human(n[2]), human(n[3])))
    g = []
    for x in res:
        if x["type"] in ("lxc", "qemu") and not x.get("template") and x["status"] == "running":
            try:
                t = traffic("nodes/%s/%s/%s" % (node, x["type"], x["vmid"]))
                g.append((t[0] + t[1], x["name"], t))
            except Exception:
                pass
    g.sort(reverse=True)
    print("Top clients vandaag (down / up):")
    for _, name, t in g[:5]:
        print("  • %s: %s / %s" % (name, human(t[0]), human(t[1])))
except Exception as e:
    print("Proxmox API niet bereikbaar: %s" % e)
PY
