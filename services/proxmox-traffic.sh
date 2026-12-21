#!/usr/bin/env bash
# desc: Network traffic of the Proxmox host and its containers/VMs from the collector database (today, yesterday, 7-day average, top clients today)
# keywords: proxmox-verkeer, proxmox netwerk, containerverkeer, clientverkeer
# menu: Proxmox-netwerkverkeer
set -euo pipefail
python3 - "${PVE_TRAFFIC_DB:-/var/lib/homelab-bot/proxmox-traffic.db}" <<'PY'
import sqlite3, sys, time, os
db = sys.argv[1]
if not os.path.exists(db):
    print("Nog geen Proxmox-verkeersdata (collector draait nog niet)"); sys.exit()
c = sqlite3.connect("file:%s?mode=ro" % db, uri=True)
def human(b):
    for u in ("B", "KiB", "MiB", "GiB", "TiB"):
        if b < 1024 or u == "TiB": return "%.1f %s" % (b, u)
        b /= 1024
lt = time.localtime()
mid = time.mktime(lt[:3] + (0, 0, 0, 0, 0, -1))
def day(i): return mid - i * 86400
def sums(name, a, b):
    r = c.execute("select coalesce(sum(rx),0), coalesce(sum(tx),0) from samples where name like ? and ts>=? and ts<?", (name, a, b)).fetchone()
    return r
last = c.execute("select max(ts) from samples").fetchone()[0]
if not last: print("Nog geen Proxmox-verkeersdata"); sys.exit()
age = (time.time() - last) / 60
host = c.execute("select name from samples where name like 'host:%' limit 1").fetchone()[0]
td, yd = sums(host, mid, time.time() + 1), sums(host, day(1), mid)
first = c.execute("select min(ts) from samples where name=?", (host,)).fetchone()[0]
full = int((mid - first) // 86400) if first else 0
line = "Host %s: vandaag %s down / %s up" % (host[5:], human(td[0]), human(td[1]))
if full >= 1: line += ". Gisteren %s totaal" % human(sum(yd))
if full >= 2:
    n = min(full, 7)
    avg = sum(sum(sums(host, day(i), day(i - 1))) for i in range(1, n + 1)) / n
    line += ", gemiddeld %s per dag" % human(avg)
if age > 20: line += ". Stand van %s" % time.strftime("%d-%m %H:%M", time.localtime(last))
print(line)
top = c.execute("select name, sum(rx), sum(tx) from samples where ts>=? and name not like 'host:%' group by name order by sum(rx)+sum(tx) desc limit 5", (mid,)).fetchall()
print("Top clients vandaag (down / up):")
for n, rx, tx in top: print("  • %s: %s / %s" % (n, human(rx), human(tx)))
PY
