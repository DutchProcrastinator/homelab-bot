#!/usr/bin/env bash
# Reads /var/lib/homelab-bot/backups/<host>.json: {host, label, ts, jobs: {name: [{start, end, result, files, bytes, deleted, errors}]}}
# desc: rclone backup runs (PC home folder and system, Proxmox if collected): start time, duration, result, number of files and amount of data transferred, errors, 7-day totals
# keywords: backup, backups, back-up, back-ups, rclone
# command: backups
# menu: Backups: start, duur, bestanden, data
# alias: backup
set -euo pipefail
d="${BACKUP_DATA:-/var/lib/homelab-bot/backups}"
# Proxmox host writes its own JSON (pve/backup-stats, cron every 30 min) into the read-only log mount
extra="${PVE_BACKUP_JSON:-/mnt/pve-update-logs/backup-stats.json}"
python3 - "$d" "$extra" <<'PY'
import glob, json, os, sys, time
DAYS = "ma di wo do vr za zo".split()
RES = {"success": "✅", "running": "🔄", "signal": "⏹️", "unknown": "❔"}
WORD = {"success": "gelukt", "running": "draait nu", "signal": "afgebroken (pc uitgezet of gestopt)", "unknown": "einde onbekend"}
def size(b):
    for u in ("B", "KiB", "MiB", "GiB"):
        if b < 1024: return f"{b:.0f} {u}" if u == "B" else f"{b:.1f} {u}"
        b /= 1024
    return f"{b:.2f} TiB"
def dur(s):
    s = int(s)
    return f"{s}s" if s < 60 else f"{s // 60}m" if s < 3600 else f"{s // 3600}u{s % 3600 // 60:02d}"
def when(t): l = time.localtime(t); return f"{DAYS[l.tm_wday]} {time.strftime('%d-%m %H:%M', l)}"
def data(r):
    if "files" not in r: return "geen bestandsdata"
    s = f"{r['files']} bestanden, {size(r['bytes'])}"
    if r.get("deleted"): s += f", {r['deleted']} verwijderd"
    if r.get("errors"): s += f", {r['errors']} fouten"
    return s
now, shown = time.time(), False
for p in sorted(glob.glob(os.path.join(sys.argv[1], "*.json"))) + [sys.argv[2]]:
    try: st = json.load(open(p))
    except (OSError, ValueError): continue
    for name, runs in st["jobs"].items():
        if not runs: continue
        if shown: print()
        shown = True
        r = runs[-1]
        stale = now - st["ts"] > 3600
        print(f"{st.get('label') or st['host']} – {name}" + (f" (stand van {when(st['ts'])})" if stale else ""))
        print(f"Laatste: {RES.get(r['result'], '❌')} {WORD.get(r['result'], 'mislukt')}")
        print(f"  Gestart: {when(r['start'])}")
        if r["end"]: print(f"  Duur: {dur(r['end'] - r['start'])}")
        elif r["result"] == "running": print(f"  Bezig: {dur((st['ts'] if stale else now) - r['start'])}")
        print(f"  Overgezet: {data(r)}")
        if len(runs) > 1:
            print("Eerder:")
            for x in runs[-2:-6:-1]:
                print(f"  {RES.get(x['result'], '❌')} {when(x['start'])}, {dur(x['end'] - x['start']) if x['end'] else '?'}: {data(x)}")
        wk = [x for x in runs if now - x["start"] < 7 * 86400]
        known = [x for x in wk if "files" in x]
        if wk:
            line = f"7 dagen: {len(wk)} runs, {sum(x['result'] == 'success' for x in wk)} gelukt"
            if known: line += f", {sum(x['files'] for x in known)} bestanden, {size(sum(x['bytes'] for x in known))}"
            print(line)
if not shown: print("Nog geen back-upgegevens (pc/sync-backup-stats-to-lxc niet gedraaid)")
PY
