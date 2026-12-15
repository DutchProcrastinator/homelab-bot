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
python3 - "$tmp" <<'PY'
import json, sys
from datetime import datetime, timezone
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
sl = val("sleep_duration")
if sl is not None:
    parts = [f"{lbl} {hm(v)}" for lbl, n in (("deep", "deep_sleep_duration"), ("light", "light_sleep_duration"), ("REM", "rem_sleep_duration"))
             if (v := val(n)) is not None]
    out.append(f"sleep last night: {hm(sl)}" + (f" ({', '.join(parts)})" if parts else ""))
act, tot = val("active_calories_burned"), val("total_calories_burned")
if act is not None: out.append(f"active calories burned: {act:.0f} kcal")
if tot is not None: out.append(f"total calories burned: {tot:.0f} kcal")
e = d.get(P + "daily_steps")
if e:
    t = datetime.fromisoformat(e["last_updated"].replace("Z", "+00:00"))
    out.append(f"last sync: {int((datetime.now(timezone.utc) - t).total_seconds() // 60)} min ago")
print("\n".join(out) if out else "no Samsung Health data (sensors unknown)")
PY
