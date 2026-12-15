#!/usr/bin/env python3
# commute-notifier - daily commute time + road closures to Telegram
# Copyright (C) 2026  DutchProcrastinator
# SPDX-License-Identifier: GPL-3.0-or-later
"""Daily commute check: Google Routes API (live traffic) -> Telegram message.

Usage: commute.py [to-work|to-home]   (standaard: to-work voor 12:00, daarna to-home)
Config comes from environment variables (see commute.env.example).
"""
import gzip, json, math, os, sys, urllib.request, urllib.error
import xml.etree.ElementTree as ET
from datetime import datetime, timezone

HOME = os.environ.get("HOME_ADDRESS") or sys.exit("HOME_ADDRESS is not set (see commute.env.example)")
WORK = os.environ.get("WORK_ADDRESS") or sys.exit("WORK_ADDRESS is not set (see commute.env.example)")
# Only notify if delay vs. free-flow is at least this many minutes (0 = always notify)
MIN_DELAY = int(os.environ.get("MIN_DELAY_MINUTES", "0"))
# Afsluitingen (NDW open data): toon die binnen deze afstand (meter) van de route liggen
CLOSURE_RADIUS_M = int(os.environ.get("CLOSURE_RADIUS_M", "2000"))
ON_ROUTE_M = 75  # binnen deze afstand + zelfde rijrichting = "op je route"
NDW_URL = "https://opendata.ndw.nu/tijdelijke_verkeersmaatregelen_afsluitingen.xml.gz"


def secs(s):  # "1234s" -> 1234
    return int(str(s).rstrip("s"))


def post(url, payload, headers=None):
    req = urllib.request.Request(
        url, json.dumps(payload).encode(),
        {"Content-Type": "application/json", **(headers or {})})
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        sys.exit(f"HTTP {e.code} from {url.split('?')[0]}: {e.read().decode()[:300]}")


def route(origin, dest):
    data = post(
        "https://routes.googleapis.com/directions/v2:computeRoutes",
        {
            "origin": {"address": origin},
            "destination": {"address": dest},
            "travelMode": "DRIVE",
            "routingPreference": "TRAFFIC_AWARE",
            "computeAlternativeRoutes": True,
        },
        {
            "X-Goog-Api-Key": os.environ["GOOGLE_API_KEY"],
            "X-Goog-FieldMask": "routes.duration,routes.staticDuration,routes.distanceMeters,routes.description,routes.polyline.encodedPolyline",
        },
    )
    routes = sorted(data["routes"], key=lambda r: secs(r["duration"]))  # fastest (with live traffic) first
    out = [(secs(r["duration"]) // 60, secs(r["staticDuration"]) // 60, r["distanceMeters"] / 1000, r.get("description", ""),
            decode_polyline(r["polyline"]["encodedPolyline"])) for r in routes]
    return out[0], out[1:]


def decode_polyline(enc):
    """Google encoded polyline -> [(lat, lon), ...]"""
    pts, i, lat, lon = [], 0, 0, 0
    while i < len(enc):
        for which in (0, 1):
            shift = result = 0
            while True:
                b = ord(enc[i]) - 63
                i += 1
                result |= (b & 0x1F) << shift
                shift += 5
                if b < 0x20:
                    break
            d = ~(result >> 1) if result & 1 else result >> 1
            if which == 0:
                lat += d
            else:
                lon += d
        pts.append((lat / 1e5, lon / 1e5))
    return pts


def _xy(pt, lat0):  # (lat, lon) -> meters, lokaal vlak
    return pt[1] * 111320 * math.cos(math.radians(lat0)), pt[0] * 110540


def _seg_dist(p, a, b):
    ax, ay, bx, by, px, py = *a, *b, *p
    dx, dy = bx - ax, by - ay
    t = 0 if dx == dy == 0 else max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy)), (dx, dy)


def nearest_on_route(pt, route_pts):
    """Afstand (m) van punt tot route en de rijrichting van de route daar."""
    lat0 = pt[0]
    p = _xy(pt, lat0)
    best, bdir = 1e12, (0, 0)
    xy = [_xy(q, lat0) for q in route_pts]
    for a, b in zip(xy, xy[1:]):
        d, direction = _seg_dist(p, a, b)
        if d < best:
            best, bdir = d, direction
    return best, bdir


TYPES = {"roadClosed": "Weg afgesloten", "carriagewayClosures": "Rijbaan afgesloten"}
FEEDS = {  # NDW open data: Rijkswaterstaat (actueel) + gemeenten/provincies incl. Tilburg (planning)
    "rws": "https://opendata.ndw.nu/tijdelijke_verkeersmaatregelen_afsluitingen.xml.gz",
    "planning": "https://opendata.ndw.nu/planningsfeed_wegwerkzaamheden_en_evenementen.xml.gz",
}
CACHE_DIR = os.path.expanduser(os.environ.get("CACHE_DIR", "~/.cache/commute-notifier"))
CACHE_HOURS = 6   # het grote planningsbestand is traag; maar 1x per 6 uur verwerken
MAX_DAYS = int(os.environ.get("CLOSURE_MAX_DAYS", "90"))  # langer durende afsluitingen zijn permanent: negeren
LOOKAHEAD_H = 12  # toon ook afsluitingen die binnen zoveel uur beginnen
NS = {"s": "http://datex2.eu/schema/3/situation", "c": "http://datex2.eu/schema/3/common",
      "l": "http://datex2.eu/schema/3/locationReferencing"}


def _bbox(pts, margin):
    lats, lons = [p[0] for p in pts], [p[1] for p in pts]
    return [min(lats) - margin, min(lons) - margin * 1.6, max(lats) + margin, max(lons) + margin * 1.6]


def _parse_feed(path, bbox):
    """Stream het (grote) XML-bestand; bewaar alleen volledige afsluitingen binnen bbox."""
    import gzip as gz
    out = []
    tag = "{%s}situation" % NS["s"]
    with gz.open(path, "rb") as f:
        for _, el in ET.iterparse(f, events=("end",)):
            if el.tag != tag:
                continue
            closed = [r for r in el.findall("s:situationRecord", NS)
                      if r.findtext("s:roadOrCarriagewayOrLaneManagementType", namespaces=NS) in TYPES]
            if closed:
                name = ""
                for cm in el.iter("{%s}generalPublicComment" % NS["s"]):
                    if cm.findtext("s:commentType", namespaces=NS) == "internalNote":
                        name = (cm.findtext(".//c:value", namespaces=NS) or "").strip()
                        break
                src = (el.findtext(".//s:source//c:value", namespaces=NS) or "").strip()
                for r in closed:
                    kind = r.findtext("s:roadOrCarriagewayOrLaneManagementType", namespaces=NS)
                    periods = [(vp.findtext("c:startOfPeriod", namespaces=NS), vp.findtext("c:endOfPeriod", namespaces=NS))
                               for vp in r.iter("{%s}validPeriod" % NS["c"])]
                    if not periods:
                        periods = [(r.findtext(".//c:overallStartTime", namespaces=NS), r.findtext(".//c:overallEndTime", namespaces=NS))]
                    lines = []
                    for pl in r.iter("{%s}posList" % NS["l"]):
                        v = [float(x) for x in pl.text.split()]
                        lines.append(list(zip(v[0::2], v[1::2])))
                    for pc in r.iter("{%s}pointCoordinates" % NS["l"]):
                        lines.append([(float(pc.findtext("l:latitude", namespaces=NS)), float(pc.findtext("l:longitude", namespaces=NS)))])
                    for line in lines:
                        if line and any(bbox[0] <= la <= bbox[2] and bbox[1] <= lo <= bbox[3] for la, lo in line):
                            out.append({"id": el.get("id"), "kind": kind, "name": name, "src": src, "periods": periods, "line": line})
                            break
            el.clear()
    return out


def _load_feed(key, bbox):
    os.makedirs(CACHE_DIR, exist_ok=True)
    cache = os.path.join(CACHE_DIR, f"{key}.json")
    if os.path.exists(cache) and (datetime.now().timestamp() - os.path.getmtime(cache)) < CACHE_HOURS * 3600:
        d = json.load(open(cache))
        cb = d["bbox"]
        if cb[0] <= bbox[0] and cb[1] <= bbox[1] and cb[2] >= bbox[2] and cb[3] >= bbox[3]:
            return d["items"]
    gzpath = os.path.join(CACHE_DIR, f"{key}.xml.gz")
    req = urllib.request.Request(FEEDS[key], headers={"User-Agent": "commute-notifier"})
    with urllib.request.urlopen(req, timeout=120) as r, open(gzpath, "wb") as f:
        while chunk := r.read(1 << 20):
            f.write(chunk)
    wide = [bbox[0] - 0.1, bbox[1] - 0.16, bbox[2] + 0.1, bbox[3] + 0.16]  # ruime marge voor cache
    items = _parse_feed(gzpath, wide)
    os.remove(gzpath)
    json.dump({"bbox": wide, "items": items}, open(cache, "w"))
    return items


def _t(x):
    return datetime.fromisoformat(x.replace("Z", "+00:00"))


def closures(route_pts):
    """Volledige afsluitingen (NDW) in de buurt van de route, dichtstbijzijnde eerst."""
    bbox = _bbox(route_pts, CLOSURE_RADIUS_M / 111000)
    now = datetime.now(timezone.utc)
    horizon = now.timestamp() + LOOKAHEAD_H * 3600
    best = {}
    for key in FEEDS:
        try:
            items = _load_feed(key, bbox)
        except Exception as e:  # een bron die uitvalt mag de rest niet blokkeren
            print(f"NDW-fout ({key}): {e}", file=sys.stderr)
            continue
        for it in items:
            # actieve of binnenkort beginnende periode
            active = [(a, b) for a, b in it["periods"] if a and b and _t(b) >= now and _t(a).timestamp() <= horizon]
            if not active:
                continue
            start, end = min(active, key=lambda p: _t(p[0]))
            if (_t(end) - _t(start)).days > MAX_DAYS:
                continue
            line = it["line"]
            dist, pt = min((nearest_on_route(q, route_pts)[0], tuple(q)) for q in line)
            if dist > CLOSURE_RADIUS_M:
                continue
            on_route = False
            if dist <= ON_ROUTE_M and len(line) > 1:  # zelfde rijrichting (tegenovergestelde rijbaan negeren)
                lat0 = pt[0]
                p0, p1 = _xy(line[0], lat0), _xy(line[-1], lat0)
                rd = nearest_on_route(pt, route_pts)[1]
                on_route = (p1[0] - p0[0]) * rd[0] + (p1[1] - p0[1]) * rd[1] > 0
            elif dist <= ON_ROUTE_M:
                on_route = True  # puntlocatie: richting onbekend, liever een waarschuwing te veel
            upcoming = _t(start) > now
            rec = (not on_route, dist, it["kind"], pt, start, end, upcoming, it["name"] or it["src"])
            if it["id"] not in best or rec < best[it["id"]]:
                best[it["id"]] = rec
    return sorted(best.values())[:5]


def telegram(text):
    post(f"https://api.telegram.org/bot{os.environ['TELEGRAM_TOKEN']}/sendMessage",
         {"chat_id": os.environ["TELEGRAM_CHAT_ID"], "text": text})


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    print_only = "--print" in sys.argv  # on-demand: print instead of sending to Telegram, always report
    direction = args[0] if args else ("to-work" if datetime.now().hour < 12 else "to-home")
    a, b, label = (HOME, WORK, "🚗 Naar werk") if direction == "to-work" else (WORK, HOME, "🏠 Naar huis")
    (now, free, km, via, pts), alternatives = route(a, b)
    delay = max(0, now - free)
    try:
        found = closures(pts)
    except Exception as e:  # afsluitingen zijn bijzaak: nooit de reistijd blokkeren
        print(f"NDW-fout: {e}", file=sys.stderr)
        found = []
    if delay < MIN_DELAY and not found and not print_only:
        return
    msg = f"{label}: {now} min ({km:.0f} km"
    msg += f", via {via})" if via else ")"
    msg += f"\n{'⚠️ +%d min vertraging t.o.v. normaal' % delay if delay >= 5 else '✅ Verkeer is normaal'}"
    local = lambda x: _t(x).astimezone().strftime("%d-%m %H:%M")
    for off_route, dist, kind, pt, start, end, upcoming, name in found:
        where = "🚧 OP JE ROUTE" if not off_route else f"🚧 {dist / 1000:.1f} km van je route"
        when = f"vanaf {local(start)}" if upcoming else f"tot {local(end)}"
        msg += f"\n{where}: {TYPES[kind]}" + (f" ({name})" if name else "") + f", {when}"
        msg += f"\nhttps://maps.google.com/?q={pt[0]:.5f},{pt[1]:.5f}"
    if print_only:
        for n, f, k, v, _ in alternatives:
            msg += f"\nAlternatief: {n} min ({k:.0f} km" + (f", via {v})" if v else ")")
        print(msg)
        return
    telegram(msg)


if __name__ == "__main__":
    main()
