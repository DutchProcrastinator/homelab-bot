#!/usr/bin/env bash
# desc: Results of the automatic updaters on the Proxmox host (unattended-upgrades, daily LXC apt upgrade, weekly community-scripts app updates), read from the read-only log mount: when they ran, what was upgraded, what failed
# keywords: updater, automatische updates, update log, update logs, unattended, lxc updates, app updates
# command: updates
# menu: Automatische updates (Proxmox)
# PVE_UPDATES_BRIEF=1 prints only noteworthy lines from the last 26h (upgrades or failures), nothing if all quiet.
# PVE_UPDATES_FAILED=1 prints only current failures as "key<TAB>message" (used by bin/homelab-alerts).
set -euo pipefail
export LOGDIR="${PVE_UPDATE_LOGS:-/mnt/pve-update-logs}"
if [ ! -d "$LOGDIR" ]; then
  if [ "${PVE_UPDATES_FAILED:-}" = 1 ]; then printf 'mount\tUpdatelogs niet bereikbaar (%s ontbreekt)\n' "$LOGDIR"
  else echo "log mount $LOGDIR not found"; fi
  exit 0
fi
python3 - <<'PY'
import os, re, time
D = os.environ["LOGDIR"]; BRIEF = os.environ.get("PVE_UPDATES_BRIEF") == "1"
FAILED = os.environ.get("PVE_UPDATES_FAILED") == "1"
# the updater script itself could not run, e.g. "/bin/sh: 1: pct: not found"
SHELL_ERR = re.compile(r"/bin/(?:ba)?sh: (?:line )?\d+: (\S+): (?:command )?not found")
fails = []  # (key, message) of what is failing now
def fail(key, msg): fails.append((key, msg)); return f"  ! {msg[:300]}"
def not_started(cmds):
    n = len(cmds)
    return (f"het updatescript op de Proxmox-host kan niet starten, al {n} keer sinds de laatste geslaagde update. "
            f"Er wordt dus niets bijgewerkt. Oorzaak: commando '{cmds[-1]}' niet gevonden")
def stale(t, hours): return t is None or time.time() - t > hours * 3600
def missing(name, label):
    if name not in unreadable: out.append(fail(f"{name}:missing", f"{label}: logbestand {name} ontbreekt"))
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
if txt is None: missing("unattended-upgrades.log", "Host-updates")
else:
    lines = txt.splitlines()
    starts = [i for i, l in enumerate(lines) if "Starting unattended upgrades script" in l]
    run = lines[starts[-1]:] if starts else lines
    when = run[0][:19] if run and starts else "onbekend"
    # "All upgrades installed" is the success line; the package names are in "Packages that will be upgraded:"
    installed = any("All upgrades installed" in l for l in run)
    upgraded = [l.split("will be upgraded:", 1)[-1].strip() for l in run if "will be upgraded:" in l] if installed else []
    bad = [l.split(" ", 2)[-1] for l in run if re.search(r"\b(ERROR|WARNING)\b", l)]
    errors = [b for b in bad if re.search(r"\bERROR\b", b)]
    nothing = any("No packages found that can be upgraded" in l for l in run)
    res = (f"{len(' '.join(upgraded).split())} pakket(ten) bijgewerkt: {' '.join(upgraded)[:200]}" if any(upgraded) else "niets te upgraden" if nothing else "geen upgrades gelogd")
    kept = next((l.split("kept back:", 1)[-1].strip() for l in run if "kept back:" in l), "")
    if kept: res += f"; achtergehouden: {kept[:100]}"
    try: started = time.mktime(time.strptime(when, "%Y-%m-%d %H:%M:%S"))
    except ValueError: started = None
    old = stale(started, 50)
    if not BRIEF or bad or any(upgraded) or old:
        out.append(f"unattended-upgrades (host), run {when}: {res}")
        out += [f"  ! {b[:200]}" for b in bad[:5]]
        if errors: fail("host", f"Host-updates mislukt: {errors[0]}")
        if old: out.append(fail("host:stale", f"Host-updates draaien niet meer, laatste run: {when}"))

txt, mt = read("update-custom-lxcs.log")
if txt is None: missing("update-custom-lxcs.log", "LXC apt-upgrade")
else:
    # One run writes a "=== <time> CT" block per container; a run that breaks early may write no header at all.
    blocks, prev = [], None
    for b in re.split(r"(?m)^(?==== \d{4}-)", txt):
        m = re.match(r"=== (\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)", b)
        t = time.mktime(time.strptime(m[1], "%Y-%m-%d %H:%M:%S")) if m else None
        if t and prev and t - prev > 2 * 3600: blocks = []
        blocks.append(b); prev = t or prev
    last = "".join(blocks)
    broken = SHELL_ERR.findall(last)
    up = sum(int(m) for m in re.findall(r"(\d+) upgraded,", last))
    errs = [l for l in last.splitlines() if re.match(r"(E:|Err:|W: Failed|dpkg: error)", l)]
    if broken:
        out.append(f"LXC apt-upgrade, laatst gelogd {ago(mt)}: MISLUKT")
        out.append(fail("lxc", f"Containerupdates mislukt: {not_started(broken)}"))
    elif not BRIEF or (recent(mt) and (up or errs)):
        out.append(f"LXC apt-upgrade, laatst gelogd {ago(mt)}: {up} pakket(ten) bijgewerkt, {len(errs)} foutmelding(en)")
        out += [f"  ! {e[:200]}" for e in errs[:5]]
    if not broken:
        for b in blocks:  # one problem per container, named
            m = re.match(r"=== \S+ \S+ CT (\d+) \((.*?)\)", b)
            e = next((l for l in b.splitlines() if l in errs), None)
            if e: fail(f"lxc:{m[1] if m else '?'}", f"Updates mislukt in container {m[2] or m[1]} ({m[1]}): {e}" if m else f"Containerupdates mislukt: {e}")
    if stale(mt, 50): out.append(fail("lxc:stale", f"LXC apt-upgrade draait niet meer, laatst gelogd {ago(mt)}"))

txt, mt = read("update-apps.log")
if txt is None: missing("update-apps.log", "App-updates")
else:
    tables = list(re.finditer(r"CTID\s+Service\s+Status\s+Details\s*\n━+\n(.*?)\n━+", txt, re.S))
    # Anything after the last summary table belongs to a later run that did not reach its summary.
    tail = re.sub(r"(?m)^Full log:.*$", "", txt[tables[-1].end():] if tables else txt).strip()
    broken = SHELL_ERR.findall(tail)
    if broken or (tail and stale(mt, 3)):
        why = not_started(broken) if broken else "gestopt zonder samenvatting"
        out.append(f"App-updates (community-scripts), laatst gelogd {ago(mt)}: MISLUKT")
        out.append(fail("apps", f"App-updates mislukt: {why}"))
    elif tail:
        if not BRIEF: out.append("App-updates (community-scripts): nu bezig")
    elif tables:
        rows = [re.split(r"\s{2,}", l.strip(), maxsplit=3) for l in tables[-1][1].splitlines() if l.strip()]
        rows = [r for r in rows if len(r) >= 3]
        bad = [r for r in rows if r[2].upper() != "OK"]
        if not BRIEF or (bad and recent(mt)):
            out.append(f"App-updates (community-scripts), laatst gelogd {ago(mt)}: {len(rows) - len(bad)} van {len(rows)} OK")
        for r in bad:
            line = fail(f"app:{r[0]}", f"App-update CT {r[0]} {r[1]}: {r[2]} {r[3] if len(r) > 3 else ''}".strip())
            if not BRIEF or recent(mt): out.append(line)
    if stale(mt, 8 * 24): out.append(fail("apps:stale", f"App-updates draaien niet meer, laatst gelogd {ago(mt)}"))
out += [f"  ! {n} niet leesbaar (rechten op de host), dus niet meegenomen" for n in unreadable]
fails += [(f"{n}:unreadable", f"Updatelog {n} is niet leesbaar") for n in unreadable]
print("\n".join(f"{k}\t{m[:300]}" for k, m in fails) if FAILED else "\n".join(out))
PY
