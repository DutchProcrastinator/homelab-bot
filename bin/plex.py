#!/usr/bin/env python3
"""Read-only Plex stats: current streams, library sizes, watch history (7 days). Stdlib only.
Reads PLEX_URL and PLEX_TOKEN from the environment (loaded from bot.env by the service wrapper)."""
import json, os, sys, urllib.parse, urllib.request
from datetime import datetime, timedelta

base, tok = os.environ.get("PLEX_URL", "").rstrip("/"), os.environ.get("PLEX_TOKEN", "")
if not base or not tok:
    print("PLEX_URL/PLEX_TOKEN not set"); sys.exit()


def get(path, **q):
    q["X-Plex-Token"] = tok
    url = base + path + ("&" if "?" in path else "?") + urllib.parse.urlencode(q)
    req = urllib.request.Request(url, headers={"Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=15) as r:
        return json.load(r).get("MediaContainer", {})


def title(m):
    if m.get("type") == "episode":
        return f"{m.get('grandparentTitle', '?')} S{m.get('parentIndex', 0):02d}E{m.get('index', 0):02d}"
    return m.get("title", "?") + (f" ({m['year']})" if m.get("year") else "")


def section(name, fn):
    try: fn()
    except Exception as e: print(f"{name}: unavailable ({type(e).__name__})")
    print()


def streams():
    s = get("/status/sessions").get("Metadata", [])
    print(f"== Nu aan het kijken ({len(s)}) ==")
    for m in s:
        p, pl = m.get("Player", {}), m.get("Session", {})
        tc = (m.get("TranscodeSession") or {}).get("videoDecision", "directplay")
        print(f"- {m.get('User', {}).get('title', '?')}: {title(m)} [{p.get('state', '?')}, {p.get('product', '?')} op {p.get('device', '?')}, {'transcode' if tc == 'transcode' else 'direct'}, {pl.get('location', '?')}]")
    if not s: print("niemand")


def gb(b):
    return f"{b / 1e12:.2f} TB" if b >= 1e12 else f"{b / 1e9:.0f} GB"


def libs():
    print("== Bibliotheken ==")
    tot = {"movie": 0, "show": 0}
    own = {"Owner1": 0, "Owner2": 0}  # owner by path: External-Owner2-Plex = Owner2, the rest = Owner1
    for d in get("/library/sections").get("Directory", []):
        n = get(f"/library/sections/{d['key']}/all", **{"X-Plex-Container-Start": 0, "X-Plex-Container-Size": 0}).get("totalSize", 0)
        unit = {"movie": "films", "show": "series", "artist": "artiesten"}.get(d["type"], "items")
        size = ""
        if d["type"] in tot:  # file sizes: movies directly, shows via their episodes (type=4)
            q = {"X-Plex-Container-Size": 100000}
            if d["type"] == "show": q["type"] = 4
            b = 0
            for m in get(f"/library/sections/{d['key']}/all", **q).get("Metadata", []):
                for me in m.get("Media", []):
                    for p in me.get("Part", []):
                        b += p.get("size", 0)
                        own["Owner2" if "/External-Owner2-Plex/" in p.get("file", "") else "Owner1"] += p.get("size", 0)
            tot[d["type"]] += b
            size = f", {gb(b)}"
        print(f"- {d['title']}: {n} {unit}{size}" + (" (scant…)" if d.get("refreshing") else ""))
    print(f"Totaal: films {gb(tot['movie'])}, series {gb(tot['show'])}, samen {gb(tot['movie'] + tot['show'])}")
    print(f"Per eigenaar: Owner1 {gb(own['Owner1'])}, Owner2 {gb(own['Owner2'])}")


def history():
    days = int(os.environ.get("PLEX_DAYS", 7))
    since = int((datetime.now() - timedelta(days=days)).timestamp())
    h = get("/status/sessions/history/all", **{"viewedAt>": since, "sort": "viewedAt:desc", "X-Plex-Container-Size": 200}).get("Metadata", [])
    names = {}
    try:
        names = {a["id"]: a.get("name") or a.get("title", "?") for a in get("/accounts").get("Account", [])}
    except Exception: pass
    print(f"== Gekeken, {days} dagen ({len(h)}) ==")
    by = {}
    for m in h: by[names.get(m.get("accountID"), f"#{m.get('accountID')}")] = by.get(names.get(m.get("accountID"), f"#{m.get('accountID')}"), 0) + 1
    if by: print("- per gebruiker: " + ", ".join(f"{u} {n}" for u, n in sorted(by.items(), key=lambda x: -x[1])))
    for m in h[:8]:
        print(f"- {datetime.fromtimestamp(m['viewedAt']).strftime('%a %H:%M')} {names.get(m.get('accountID'), '?')}: {title(m)}")
    if not h: print("niets")


def ident():
    i = get("/")
    print(f"Plex {i.get('version', '?').split('-')[0]}")


section("Server", ident); section("Streams", streams); section("Bibliotheken", libs); section("Geschiedenis", history)
