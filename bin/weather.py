#!/usr/bin/env python3
"""Forecast via Open-Meteo (no API key), in Dutch plain text.

Location rule: PC online (fresh stats.json) = home (Loon op Zand), PC off = work (Tilburg).
Tomorrow's place is by weekday (Mon-Fri Tilburg, else Loon op Zand), since the PC is on the evening before.
CLI: weather.py [now|today|tomorrow|all]   (default all, used by services/weer.sh)
Env: PC_DIR, WEATHER_API (override for tests).
"""
import datetime, glob, json, os, sys, time, urllib.parse, urllib.request

HOME, WORK = "Loon op Zand", "Tilburg"
PLACES = {HOME: (51.6258, 5.0703), WORK: (51.5555, 5.0913)}
PC_DIR = os.environ.get("PC_DIR", "/var/lib/homelab-bot/pc")
API = os.environ.get("WEATHER_API", "https://api.open-meteo.com/v1/forecast")
DAYS = ["maandag", "dinsdag", "woensdag", "donderdag", "vrijdag", "zaterdag", "zondag"]
CODES = {0: "☀️ zonnig", 1: "🌤️ overwegend zonnig", 2: "⛅ half bewolkt", 3: "☁️ bewolkt", 45: "🌫️ mist", 48: "🌫️ rijpmist",
         51: "🌦️ lichte motregen", 53: "🌦️ motregen", 55: "🌧️ zware motregen", 56: "🌧️ ijzel", 57: "🌧️ ijzel",
         61: "🌧️ lichte regen", 63: "🌧️ regen", 65: "🌧️ zware regen", 66: "🌧️ ijsregen", 67: "🌧️ ijsregen",
         71: "🌨️ lichte sneeuw", 73: "🌨️ sneeuw", 75: "❄️ zware sneeuw", 77: "🌨️ sneeuwkorrels",
         80: "🌦️ buien", 81: "🌧️ buien", 82: "⛈️ zware buien", 85: "🌨️ sneeuwbuien", 86: "❄️ zware sneeuwbuien",
         95: "⛈️ onweer", 96: "⛈️ onweer met hagel", 99: "⛈️ zwaar onweer met hagel"}


def pc_online(max_age=900):
    """True when the PC uploaded stats recently (it only uploads while on)."""
    for f in glob.glob(os.path.join(PC_DIR, "*", "stats.json")):
        try:
            if time.time() - json.load(open(f))["ts"] < max_age: return True
        except (OSError, ValueError, KeyError, TypeError): pass
    return False


def place_now():
    return HOME if pc_online() else WORK


def place_on(date):
    return WORK if date.weekday() < 5 else HOME


def fetch(place):
    lat, lon = PLACES[place]
    q = urllib.parse.urlencode({
        "latitude": lat, "longitude": lon, "timezone": "Europe/Amsterdam", "forecast_days": 3, "wind_speed_unit": "kmh",
        "hourly": "temperature_2m,precipitation_probability,precipitation,weather_code,wind_speed_10m"})
    return json.load(urllib.request.urlopen(f"{API}?{q}", timeout=20))["hourly"]


def hours(h, date, h0, h1):
    """Hourly rows of `date` with h0 <= hour < h1."""
    d = date.isoformat()
    return [{k: h[k][i] for k in h} for i, t in enumerate(h["time"]) if t.startswith(d) and h0 <= int(t[11:13]) < h1]


def rain_ranges(rows):
    """'14-17u (80%, 2.1 mm)' per contiguous wet stretch."""
    wet = [(int(r["time"][11:13]), r["precipitation_probability"] or 0, r["precipitation"] or 0) for r in rows
           if (r["precipitation_probability"] or 0) >= 40 and (r["precipitation"] or 0) >= 0.1]
    out, cur = [], []
    for w in wet:
        if cur and w[0] != cur[-1][0] + 1: out.append(cur); cur = []
        cur.append(w)
    if cur: out.append(cur)
    return [f"{c[0][0]}-{c[-1][0] + 1}u ({max(x[1] for x in c)}%, {sum(x[2] for x in c):.1f} mm)" for c in out]


def headline(rows):
    codes = [r["weather_code"] for r in rows if r["weather_code"] is not None]
    if not codes: return ""
    worst = max(codes)
    code = worst if codes.count(worst) >= 2 or worst >= 80 else max(set(codes), key=codes.count)
    return CODES.get(code, "")


def report(place, date, h0=0, h1=24, label=None, compact=False):
    """Text lines for `place` on `date` between hours h0..h1."""
    rows = hours(fetch(place), date, h0, h1)
    if not rows: return []
    t = [r["temperature_2m"] for r in rows]
    wind = max(r["wind_speed_10m"] for r in rows)
    rain = rain_ranges(rows)
    head = f"📍 {place}" + (f" ({label})" if label else "") + f": {headline(rows)}, {min(t):.0f}–{max(t):.0f}°C"
    if compact:
        return [head + (", regen " + ", ".join(rain) if rain else ", droog")]
    out = [head, "🌧️ Regen: " + ", ".join(rain) if rain else "☂️ Droog"]
    if wind >= 40: out.append(f"💨 Wind tot {wind:.0f} km/h")
    if min(t) <= 0: out.append("🧊 Vorst, kans op gladheid")
    return out


def day_label(date, today):
    return {0: "vandaag", 1: "morgen"}.get((date - today).days, DAYS[date.weekday()])


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "all"
    now = datetime.datetime.now()
    today = now.date()
    here = place_now()
    out = []
    if mode in ("now", "all"):
        r = hours(fetch(here), today, now.hour, now.hour + 1)
        if r: out.append(f"NU in {here}: {r[0]['temperature_2m']:.0f}°C, {CODES.get(r[0]['weather_code'], '')}, wind {r[0]['wind_speed_10m']:.0f} km/h")
    if mode in ("today", "all"):
        out += ["", "VANDAAG (rest van de dag):"] + report(here, today, now.hour, 24)
    if mode in ("tomorrow", "all"):
        tm = today + datetime.timedelta(days=1)
        out += ["", f"MORGEN ({DAYS[tm.weekday()]}):"] + report(place_on(tm), tm, 6, 23)
    print("\n".join(out).strip())


if __name__ == "__main__":
    main()
