#!/usr/bin/env bash
# desc: Results of the automatic updaters on the Proxmox host (unattended-upgrades, daily LXC apt upgrade, weekly community-scripts app updates), read from the read-only log mount: when they ran, what was upgraded, what failed
# keywords: updater, automatische updates, update log, update logs, unattended, lxc updates, app updates
# command: updates
# menu: Automatische updates (Proxmox)
# PVE_UPDATES_BRIEF=1 prints only noteworthy lines from the last 26h (upgrades or failures), nothing if all quiet.
set -euo pipefail
export LOGDIR="${PVE_UPDATE_LOGS:-/mnt/pve-update-logs}"
[ -d "$LOGDIR" ] || { echo "log mount $LOGDIR not found"; exit 0; }
python3 - <<'PY'
import os, re, time
D = os.environ["LOGDIR"]; BRIEF = os.environ.get("PVE_UPDATES_BRIEF") == "1"
ANSI = re.compile(r"\x1b\[[0-9;?]*[a-zA-Z]")
def read(n):
    p = os.path.join(D, n)
    try: return ANSI.sub("", open(p, errors="replace").read()), os.path.getmtime(p)
    except PermissionError:
        unreadable.append(n); return None, None
    except OSError: return None, None
def ago(t):
    m = int((time.time() - t) / 60)
    return f"{m // 1440}d {m % 1440 // 60}u geleden" if m >= 1440 else f"{m // 60}u {m % 60}m geleden"
def recent(t): return t is not None and time.time() - t < 26 * 3600
out = []
unreadable = []

txt, mt = read("unattended-upgrades.log")
if txt is not None:
    lines = txt.splitlines()
    starts = [i for i, l in enumerate(lines) if "Starting unattended upgrades script" in l]
    run = lines[starts[-1]:] if starts else lines
    when = run[0][:19] if run and starts else "onbekend"
    upgraded = [l.split("upgraded:", 1)[-1].strip() for l in run if "successfully upgraded:" in l]
    bad = [l.split(" ", 2)[-1] for l in run if re.search(r"\b(ERROR|WARNING)\b", l)]
    nothing = any("No packages found that can be upgraded" in l for l in run)
    res = (f"{len(' '.join(upgraded).split())} pakket(ten) bijgewerkt: {' '.join(upgraded)[:200]}" if any(upgraded) else "niets te upgraden" if nothing else "geen upgrades gelogd")
    kept = next((l.split("kept back:", 1)[-1].strip() for l in run if "kept back:" in l), "")
    if kept: res += f"; achtergehouden: {kept[:100]}"
    if not BRIEF or bad or any(upgraded):
        out.append(f"unattended-upgrades (host), run {when}: {res}")
        out += [f"  ! {b[:200]}" for b in bad[:5]]

txt, mt = read("update-custom-lxcs.log")
if txt is not None and (not BRIEF or recent(mt)):
    runs = re.split(r"(?m)^=== ", txt)
    last = runs[-1] if len(runs) > 1 else txt
    up = sum(int(m) for m in re.findall(r"(\d+) upgraded,", last))
    errs = [l for l in last.splitlines() if re.match(r"(E:|Err:|W: Failed|dpkg: error)", l)]
    if not BRIEF or up or errs:
        out.append(f"LXC apt-upgrade (101, 111, 400, 501), laatst gelogd {ago(mt)}: {up} pakket(ten) bijgewerkt, {len(errs)} foutmelding(en)")
        out += [f"  ! {e[:200]}" for e in errs[:5]]

txt, mt = read("update-apps.log")
if txt is not None and (not BRIEF or recent(mt)):
    blocks = re.findall(r"CTID\s+Service\s+Status\s+Details\s*\n━+\n(.*?)\n━+", txt, re.S)
    if blocks:
        rows = [re.split(r"\s{2,}", l.strip(), maxsplit=3) for l in blocks[-1].splitlines() if l.strip()]
        rows = [r for r in rows if len(r) >= 3]
        bad = [r for r in rows if r[2].upper() != "OK"]
        if not BRIEF or bad:
            out.append(f"App-updates (community-scripts, wekelijks), laatst gelogd {ago(mt)}: {len(rows) - len(bad)} van {len(rows)} OK")
            out += [f"  ! CT {r[0]} {r[1]}: {r[2]} {r[3] if len(r) > 3 else ''}".strip() for r in bad]
    elif not BRIEF:
        out.append(f"App-updates (community-scripts): geen samenvatting gevonden, laatst gelogd {ago(mt)}")
out += [f"  ! {n} niet leesbaar (rechten op de host), dus niet meegenomen" for n in unreadable]
print("\n".join(out))
PY
