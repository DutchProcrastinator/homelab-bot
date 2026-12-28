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
if hr is not None:  # one single sample, often hours old, so always say when it was taken
    at = d[P + "heart_rate"].get("attributes", {}).get("date")
    when = f" (measured {datetime.fromisoformat(at.replace('Z', '+00:00')).astimezone():%d-%m %H:%M})" if at else ""
    out.append(f"heart rate: {int(hr)} bpm{when}")
if rhr is not None: out.append(f"resting heart rate: {int(rhr)} bpm")
if hrv is not None: out.append(f"heart rate variability: {int(hrv)} ms")
ts = lambda x: datetime.fromisoformat(x.replace("Z", "+00:00"))
def sessions():
    try: rows = [x for h in json.load(open(sys.argv[2])) for x in h]
    except (ValueError, OSError): rows = []
    partial = not rows
    if d.get(P + "sleep_duration"): rows.append(d[P + "sleep_duration"])
    ses = []
    for x in rows:
        a = x.get("attributes", {})
        if not a.get("startTime") or not a.get("endTime"): continue
        s, e = ts(a["startTime"]).astimezone(), ts(a["endTime"]).astimezone()
        ses = [o for o in ses if o[1] <= s or o[0] >= e] + [(s, e, a)]  # a re-synced session replaces the old version
    return sorted(ses, key=lambda o: o[0]), partial
def split(ses, now):
    """Last night = sessions starting between 19:00 yesterday and 09:00 today (or within 1h after one of those).
    Every other session of the past 24h is a nap; naps are never added to the night."""
    # "today" starts at 05:00, so a query just after midnight still shows the previous night
    nine = (now - timedelta(hours=5)).replace(hour=9, minute=0, second=0, microsecond=0)
    first = nine - timedelta(hours=14)
    night, naps = [], []
    for o in ses:
        if first <= o[0] < nine or (night and timedelta() <= o[0] - night[-1][1] <= timedelta(hours=1)): night.append(o)
        elif 9 <= o[0].hour < 19 and now - o[1] <= timedelta(hours=24): naps.append(o)
    return night, naps
def minutes(run): return sum((e - s).total_seconds() for s, e, _ in run) / 60
ses, partial = sessions()
now = datetime.now().astimezone()
night, naps = split(ses, now)
if night:
    # total = session length including short awake moments, the figure Samsung Health shows
    st = {}
    for _, _, a in night:
        for k, s, e in zip(a.get("stageTypes") or [], a.get("stageStartTimes") or [], a.get("stageEndTimes") or []):
            st[k] = st.get(k, 0) + (ts(e) - ts(s)).total_seconds() / 60
    parts = [f"{lbl} {hm(st[k])}" for lbl, k in (("deep", "deep"), ("light", "light"), ("REM", "rem"), ("awake", "awake")) if st.get(k)]
    if partial: parts.append("latest session only")
    out.append(f"sleep last night: {hm(minutes(night))}, {night[0][0]:%H:%M}-{night[-1][1]:%H:%M}" + (f" ({', '.join(parts)})" if parts else ""))
elif ses:
    out.append("sleep last night: not synced yet")
for o in naps:
    out.append(f"nap: {hm(minutes([o]))}, {o[0]:%d-%m %H:%M}-{o[1]:%H:%M}")
act, tot = val("active_calories_burned"), val("total_calories_burned")
if act is not None: out.append(f"active calories burned: {act:.0f} kcal")
if tot is not None: out.append(f"total calories burned: {tot:.0f} kcal")
e = d.get(P + "daily_steps")
if e:
    t = datetime.fromisoformat(e["last_updated"].replace("Z", "+00:00"))
    out.append(f"last sync: {int((datetime.now(timezone.utc) - t).total_seconds() // 60)} min ago")
print("\n".join(out) if out else "no Samsung Health data (sensors unknown)")
PY
