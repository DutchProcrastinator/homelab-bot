#!/usr/bin/env bash
# Read-only Samsung Health stats via Home Assistant (companion app, Health Connect sensors). Prints plain text.
# desc: Samsung Health data from the phone (steps today, heart rate, resting heart rate, sleep, calories burned)
# keywords: stappen, hartslag, slaap, geslapen, calorieën, calorieen, samsung health, gezondheid, verbrand
# command: gezondheid
# menu: Samsung Health: stappen, hartslag, slaap, calorieën
# alias: stappen, slaap, hartslag
set -euo pipefail
envf="${BOT_ENV:-/etc/homelab-bot/bot.env}"
if [ -z "${HA_URL:-}" ] || [ -z "${HA_TOKEN:-}" ]; then
  [ -r "$envf" ] || { echo "no HA_URL/HA_TOKEN and $envf not readable"; exit 0; }
  set -a; . "$envf"; set +a
fi
[ -n "${HA_URL:-}" ] && [ -n "${HA_TOKEN:-}" ] || { echo "HA_URL/HA_TOKEN not set"; exit 0; }
tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
curl -fsS -m 10 -H "Authorization: Bearer $HA_TOKEN" "$HA_URL/api/states" -o "$tmp" 2>/dev/null || true
# The sleep sensor only holds the latest session; a night can be split, so rebuild it from 2 days of history.
hist="$(mktemp)"; trap 'rm -f "$tmp" "$hist"' EXIT
curl -fsS -m 10 -G -H "Authorization: Bearer $HA_TOKEN" "$HA_URL/api/history/period/$(date -u -d '2 days ago' +%Y-%m-%dT%H:%M:%SZ)" \
  -d "end_time=$(date -u +%Y-%m-%dT%H:%M:%SZ)" -d filter_entity_id=sensor.sm_s948b_sleep_duration -o "$hist" 2>/dev/null || true
python3 - "$tmp" "$hist" <<'PY'
import json, sys
from datetime import datetime, timedelta, timezone
try: d = {e["entity_id"]: e for e in json.load(open(sys.argv[1]))}
except (ValueError, OSError):
    print("Home Assistant not reachable"); sys.exit()
P = "sensor.sm_s948b_"
def val(n):
    e = d.get(P + n)
    if not e or e["state"] in ("unknown", "unavailable", ""): return None
    try: return float(e["state"])
    except (ValueError, OSError): return e["state"]
def hm(m): return f"{int(m)//60}u{int(m)%60:02d}"
out = []
s = val("daily_steps")
if s is not None: out.append(f"steps today: {int(s)}")
hr, rhr, hrv = val("heart_rate"), val("resting_heart_rate"), val("heart_rate_variability")
if hr is not None: out.append(f"heart rate: {int(hr)} bpm")
if rhr is not None: out.append(f"resting heart rate: {int(rhr)} bpm")
if hrv is not None: out.append(f"heart rate variability: {int(hrv)} ms")
ts = lambda x: datetime.fromisoformat(x.replace("Z", "+00:00"))
def last_night(now):
    """Sleep sessions of last night: the longest run of sessions (gaps up to 2h) that ended in the past 20h."""
    try: rows = [x for h in json.load(open(sys.argv[2])) for x in h]
    except (ValueError, OSError): rows = []
    partial = not rows
    if d.get(P + "sleep_duration"): rows.append(d[P + "sleep_duration"])
    ses = []
    for x in rows:
        a = x.get("attributes", {})
        if not a.get("startTime") or not a.get("endTime"): continue
        s, e = ts(a["startTime"]), ts(a["endTime"])
        ses = [o for o in ses if o[1] <= s or o[0] >= e] + [(s, e, a)]  # a re-synced session replaces the old version
    runs = []
    for o in sorted(ses, key=lambda o: o[0]):
        if runs and o[0] - runs[-1][-1][1] <= timedelta(hours=2): runs[-1].append(o)
        else: runs.append([o])
    runs = [r for r in runs if now - r[-1][1] <= timedelta(hours=20)]
    return max(runs, key=lambda r: sum((e - s for s, e, _ in r), timedelta()), default=[]), partial
night, partial = last_night(datetime.now(timezone.utc))
if night:
    # total = session length including short awake moments, the figure Samsung Health shows
    total = sum((e - s).total_seconds() for s, e, _ in night) / 60
    st = {}
    for _, _, a in night:
        for k, s, e in zip(a.get("stageTypes") or [], a.get("stageStartTimes") or [], a.get("stageEndTimes") or []):
            st[k] = st.get(k, 0) + (ts(e) - ts(s)).total_seconds() / 60
    parts = [f"{lbl} {hm(st[k])}" for lbl, k in (("deep", "deep"), ("light", "light"), ("REM", "rem"), ("awake", "awake")) if st.get(k)]
    if partial: parts.append("latest session only")
    out.append(f"sleep last night: {hm(total)}" + (f" ({', '.join(parts)})" if parts else ""))
act, tot = val("active_calories_burned"), val("total_calories_burned")
if act is not None: out.append(f"active calories burned: {act:.0f} kcal")
if tot is not None: out.append(f"total calories burned: {tot:.0f} kcal")
e = d.get(P + "daily_steps")
if e:
    t = datetime.fromisoformat(e["last_updated"].replace("Z", "+00:00"))
    out.append(f"last sync: {int((datetime.now(timezone.utc) - t).total_seconds() // 60)} min ago")
print("\n".join(out) if out else "no Samsung Health data (sensors unknown)")
PY
