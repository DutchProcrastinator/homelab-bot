#!/usr/bin/env python3
"""Read-only Sonarr/Radarr stats (API v3). Usage: arr.py sonarr|radarr. Stdlib only.
Reads <APP>_URL and <APP>_KEY from the environment (loaded from bot.env by the service wrapper)."""
import json, os, sys, urllib.request
from datetime import datetime, timedelta, timezone

app = sys.argv[1] if len(sys.argv) > 1 else ""
if app not in ("sonarr", "radarr"):
    sys.exit("usage: arr.py sonarr|radarr")
base, key = os.environ.get(app.upper() + "_URL", "").rstrip("/"), os.environ.get(app.upper() + "_KEY", "")
if not base or not key:
    print(f"{app.upper()}_URL/{app.upper()}_KEY not set"); sys.exit()


def get(path):
    req = urllib.request.Request(base + "/api/v3" + path, headers={"X-Api-Key": key})
    with urllib.request.urlopen(req, timeout=15) as r:
        return json.load(r)


def day(s):
    return datetime.fromisoformat(s.replace("Z", "+00:00")).astimezone().strftime("%a %d %b")


try:
    st = get("/system/status")
except Exception:
    print(f"{app.capitalize()} not reachable (or key refused)"); sys.exit()
print(f"{st.get('appName', app)} {st.get('version', '?')}")

now = datetime.now(timezone.utc)
iso = lambda d: d.strftime("%Y-%m-%d")
try:
    if app == "radarr":
        movies = get("/movie")
        have = sum(1 for m in movies if m.get("hasFile"))
        missing = [m for m in movies if m.get("monitored") and not m.get("hasFile")]
        print(f"Library: {len(movies)} movies, {have} on disk, {len(missing)} monitored without file")
        cal = get(f"/calendar?start={iso(now)}&end={iso(now + timedelta(days=30))}")
        up = []
        for m in cal:
            d = m.get("digitalRelease") or m.get("physicalRelease") or m.get("inCinemas")
            if d and not m.get("hasFile"): up.append((d, m["title"]))
        for d, t in sorted(up)[:5]:
            print(f"Upcoming: {t} ({day(d)})")
    else:
        series = get("/series")
        eps = sum(s.get("statistics", {}).get("episodeFileCount", 0) for s in series)
        cont = sum(1 for s in series if s.get("status") == "continuing")
        wanted = get("/wanted/missing?pageSize=1&monitored=true").get("totalRecords", 0)
        print(f"Library: {len(series)} series ({cont} continuing), {eps} episodes on disk, {wanted} monitored missing")
        cal = get(f"/calendar?start={iso(now)}&end={iso(now + timedelta(days=7))}&includeSeries=true")
        for e in sorted(cal, key=lambda e: e.get("airDateUtc", ""))[:6]:
            tag = "" if not e.get("hasFile") else " (on disk)"
            print(f"Upcoming: {e.get('series', {}).get('title', '?')} S{e.get('seasonNumber', 0):02d}E{e.get('episodeNumber', 0):02d} ({day(e['airDateUtc'])}){tag}")
    q = get("/queue?pageSize=20&includeUnknownMovieItems=true" if app == "radarr" else "/queue?pageSize=20&includeSeries=true&includeEpisode=true")
    recs = q.get("records", [])
    print(f"Queue: {q.get('totalRecords', 0)}" + ("" if recs else " (empty)"))
    for r in recs[:5]:
        left = r.get("sizeleft", 0); size = r.get("size", 0)
        pct = f"{100 - left * 100 / size:.0f}%" if size else "?"
        t = r.get("title", "?")[:60]
        flag = " ⚠️ " + (r.get("errorMessage") or r.get("trackedDownloadStatus", "")) if r.get("trackedDownloadStatus", "ok") != "ok" or r.get("errorMessage") else ""
        print(f"  {t}: {pct}{flag}")
    hist = get("/history?pageSize=30&sortKey=date&sortDirection=descending&eventType=3" + ("&includeMovie=true" if app == "radarr" else "&includeSeries=true&includeEpisode=true"))
    out = []
    for h in hist.get("records", [])[:5]:
        if app == "radarr":
            name = h.get("movie", {}).get("title", h.get("sourceTitle", "?"))
        else:
            e = h.get("episode", {})
            name = f"{h.get('series', {}).get('title', '?')} S{e.get('seasonNumber', 0):02d}E{e.get('episodeNumber', 0):02d}"
        out.append(f"{name} ({day(h['date'])})")
    if out: print("Recently imported: " + ", ".join(out))
    health = [h for h in get("/health") if h.get("source") != "AllowedHostsCheck"]
    for h in health[:5]:
        print(f"Health {h.get('type', '?')}: {h.get('message', '')[:160]}")
    if not health: print("Health: OK")
except Exception as e:
    print(f"Error reading {app}: {type(e).__name__}")
