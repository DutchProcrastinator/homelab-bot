#!/usr/bin/env bash
# desc: Full live stats of the main PC (from pc-bot): CPU, GPU, memory, disks, SMART, network, temperatures, backup, updates, git, sessions
# keywords: stats-pc, pc-stats, pc stats, pc status, videokaart, processor, gpu, vram
set -euo pipefail
PC_DIR="${PC_DIR:-/var/lib/homelab-bot/pc}"
exec python3 - "$PC_DIR" <<'PY'
import glob, json, os, sys, time

def hb(b):
    for u in ("B", "KiB", "MiB", "GiB", "TiB"):
        if abs(b) < 1024 or u == "TiB": return f"{b:.1f} {u}" if u != "B" else f"{int(b)} B"
        b /= 1024
def dur(s):
    s = int(s); d, s = divmod(s, 86400); h, s = divmod(s, 3600)
    return (f"{d}d " if d else "") + f"{h}u {s // 60}m"
def g(d, *k):
    for x in k:
        d = d.get(x) if isinstance(d, dict) else None
    return d
def tot(label, items):
    items = [(a, b) for a, b in items if b]
    if items:
        u, t = sum(a for a, _ in items), sum(b for _, b in items)
        print(f"Totaal {label}: {hb(u)} gebruikt, {hb(t - u)} vrij, {hb(t)} totaal ({u * 100 / t:.0f}%)")

def f(v, fmt="{}", unit=""):
    return "n/a" if v is None else fmt.format(v) + unit

files = sorted(glob.glob(os.path.join(sys.argv[1], "*", "stats.json")))
if not files: print("geen PC-stats gevonden"); sys.exit()
for fn in files:
    try: s = json.load(open(fn))
    except (OSError, ValueError) as e: print(f"{fn}: {e}"); continue
    age = time.time() - s.get("ts", 0)
    print(f"== {s['host']} ==")
    if age > 1800: print(f"PC uit of niet verbonden: laatste data {dur(age)} geleden (waarden hieronder zijn oud)")
    else: print(f"data {int(age // 60)} min oud, PC aan sinds {dur(s.get('uptime_s', 0))}")
    c = s.get("cpu") or {}
    print(f"\nCPU {c.get('model')}: {f(c.get('percent'), '{:.0f}', '%')}, {f(c.get('freq_mhz_avg'), '{}', ' MHz')}, {f(c.get('temp_c'), '{:.0f}', '°C')}, {f(c.get('power_w'), '{:.0f}', ' W')}, load {c.get('load')}")
    m = s.get("memory") or {}
    if m: print(f"RAM {hb(m['used'])} / {hb(m['total'])} ({m['percent']:.0f}%), swap {hb(m.get('swap_used', 0))} / {hb(m.get('swap_total', 0))}")
    p = s.get("pressure") or {}
    if p: print("Pressure (some, avg60): " + ", ".join(f"{k} {g(v, 'some', 'avg60')}%" for k, v in p.items()))
    for x in s.get("gpus") or []:
        e = x.get("extra") or {}
        print(f"GPU {x.get('vendor')}: {f(x.get('busy_percent'), '{}', '%')} bezig, VRAM {hb(x['vram_used'])} / {hb(x['vram_total'])}, {f(x.get('temp_c'), '{:.0f}', '°C')} (junction {f(e.get('temp_junction'))}, mem {f(e.get('temp_mem'))}), {f(x.get('power_w'), '{:.0f}', ' W')} / cap {f(e.get('power_cap_w'))}, fan {f(e.get('fan_rpm'), '{}', ' rpm')}, {f(e.get('clock_sclk_mhz'), '{}', ' MHz')}")
    print("\nSchijven:")
    for x in s.get("disks") or []:
        print(f"• {x['mount']} ({x['fs']}): {hb(x['used'])} / {hb(x['total'])} ({x['percent']:.0f}%)")
    seen = set()  # one entry per device (a device can be mounted twice); /boot is not data space
    tot("lokale schijven", [(x["used"], x["total"]) for x in s.get("disks") or [] if x["device"] not in seen and not seen.add(x["device"]) and x["mount"] != "/boot"])
    io = s.get("disk_io") or {}
    if io: print("Disk I/O: " + "; ".join(f"{d} r {hb(v.get('read_bps') or 0)}/s w {hb(v.get('write_bps') or 0)}/s busy {f(v.get('busy_percent'), '{:.0f}', '%')}" for d, v in io.items()))
    print("\nSMART" + (f" ({dur(time.time() - s['smart_ts'])} oud)" if s.get("smart_ts") else "") + ":")
    for d, v in (s.get("smart") or {}).items():
        if "passed" in v:
            extra = ", ".join(f"{k} {v[k]}" for k in ("wear_percent_used", "available_spare_percent", "media_errors", "unsafe_shutdowns", "critical_warning", "reallocated_sectors", "pending_sectors", "uncorrectable_sectors", "crc_errors") if k in v)
            print(f"• {d} {v.get('model')}: {'OK' if v['passed'] else 'FAILED'}, {f(v.get('temp_c'), '{}', '°C')}, {v.get('power_on_hours')}u, {extra}" + (f", geschreven {hb(v['data_written_bytes'])}" if "data_written_bytes" in v else ""))
        else: print(f"• {d}: " + (v.get("unavailable") or "standby"))
    print("\nNetwerk:")
    for n, v in (s.get("network") or {}).items():
        if v.get("up"): print(f"• {n}: ↓{hb(v.get('rx_bps') or 0)}/s ↑{hb(v.get('tx_bps') or 0)}/s, totaal ↓{hb(v.get('rx_total') or 0)} ↑{hb(v.get('tx_total') or 0)}, {f(v.get('speed_mbps'), '{}', ' Mbps')}, fouten {v.get('errors')}, dropped {v.get('dropped')}")
    sens = s.get("sensors") or {}
    t = {f"{c}/{k[5:]}": v for c, d in sens.items() for k, v in (d or {}).items() if k.startswith("temp:") and isinstance(v, (int, float))}
    fans = {f"{c}/{k[4:]}": v for c, d in sens.items() for k, v in (d or {}).items() if k.startswith("fan:") and isinstance(v, (int, float))}
    if t: print("\nTemperaturen: " + ", ".join(f"{k} {v:.0f}°" for k, v in t.items()))
    if fans: print("Fans: " + ", ".join(f"{k} {v:.0f} rpm" for k, v in fans.items()))
    print("\nTop geheugen: " + ", ".join(f"{x.get('name') or x.get('cmd') or x.get('comm') or x}: {hb(x['rss'])}" if isinstance(x, dict) and 'rss' in x else str(x) for x in (s.get("top_rss") or [])))
    print("Mislukte units: " + (", ".join(s.get("failed_units") or []) or "geen"))
    for x in s.get("session") or []:
        print(f"Sessie {x.get('user')}: {'actief' if x.get('active') else 'inactief'}, {'vergrendeld' if x.get('locked') else 'ontgrendeld'}, idle {'ja' if x.get('idle') else 'nee'} ({dur(x.get('idle_for_s') or 0)})")
    st = s.get("storage") or {}
    bad = [x["mount"] for x in st.get("rclone_mounts") or [] if not x.get("ok")]
    print(f"Mounts: {len(st.get('rclone_mounts') or [])}, niet ok: {', '.join(bad) or 'geen'}")
    for x in st.get("rclone_mounts") or []:
        if x.get("kind") == "smb" and x.get("total"): print(f"• {os.path.basename(x['mount'])} (SMB): {hb(x['used'])} / {hb(x['total'])} ({x['used'] * 100 / x['total']:.0f}%), vrij {hb(x['free'])}")
    tot("SMB-shares", [(x["used"], x["total"]) for x in st.get("rclone_mounts") or [] if x.get("kind") == "smb"])
    cl = s.get("cloud") or {}
    for k, label in (("gdrive", "Google Drive"), ("proton", "Proton Drive"), ("onedrive", "OneDrive")):
        v = cl.get(k)
        if not v: continue
        q = f"{hb(v['used'])} / {hb(v['total'])} ({v['used'] * 100 / v['total']:.0f}%), vrij {hb(v['free'])}" if v.get("total") else "quota onbekend"
        print(f"• {label}: {'ok' if v.get('ok') else 'PROBLEEM'}, {q}" + (", aandacht nodig" if v.get("attention_needed") else "") + (f", {v['error']}" if v.get("error") else ""))
    tot("cloud", [(v["used"], v["total"]) for v in cl.values() if isinstance(v, dict) and v.get("total")])
    b = st.get("backup") or {}
    if b: print(f"Backup: {b.get('result')}, klaar {dur(b.get('age_s') or 0)} geleden, {'draait nu' if b.get('running') else 'idle'}, volgende {time.strftime('%a %H:%M', time.localtime(b['next_run'])) if b.get('next_run') else 'n/a'}")
    d = s.get("dev") or {}
    if d: print(f"Claude-processen: {d.get('claude_processes')}" + (f", laatste activiteit {dur(time.time() - d['claude_last_activity'])} geleden" if d.get("claude_last_activity") else ""))
    sl = s.get("slow") or {}
    u = sl.get("updates") or {}
    if u: print(f"\nUpdates: {u.get('available')} ({u.get('security')} beveiliging), kernel pending {u.get('kernel_pending')}, herstart nodig {u.get('reboot_needed')}")
    gi = sl.get("git") or {}
    for r in gi.get("needs_attention") or []: print(f"Git {r['repo']} ({r['branch']}): {r['uncommitted_files']} wijzigingen, {r['unpushed_commits']} unpushed")
    sy = sl.get("system") or {}
    if sy:
        print(f"Journal errors: {sy.get('journal_errors_1h')} (1u), {sy.get('journal_errors_24h')} (24u); firewall {sy.get('firewall')}; boot duurde {f(sy.get('boot_seconds'), '{:.0f}', 's')}")
        for x in (sy.get("journal_top_24h") or [])[:3]: print(f"  {x['count']}× {x['msg']}")
PY
