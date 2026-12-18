#!/usr/bin/env python3
"""Print a JSON snapshot of this PC's games: the Playnite library (Wine prefix) and local Steam play sessions.

Playnite (LiteDB v4 `games.db`): name, status, installed, size, added, Playnite's own playtime (unreliable under Wine:
it cannot see the native Steam game process, so it only counts the launch). Real play time comes from Steam's
`logs/gameprocess_log(.previous).txt` (local launches only; ASF card farming runs elsewhere and is not in it).
Also Steam's account-wide playtime per app (localconfig.vdf, all devices, includes ASF farming).
Stdlib only. Env: PLAYNITE_DIR, STEAM_DIR.
"""
import datetime
import glob
import json
import os
import re
import socket
import struct
import sys

PLAYNITE = os.environ.get("PLAYNITE_DIR") or next(iter(glob.glob(os.path.expanduser(
    "~/Games/playnite/drive_c/users/*/AppData/Roaming/Playnite"))), "")
STEAM = os.environ.get("STEAM_DIR", os.path.expanduser("~/.local/share/Steam"))
STEAM_PLUGIN = "cb91dfc9-b977-43bf-8e70-55f46e410fab"
PAGE, HEAD, NONE = 4096, 25, 0xFFFFFFFF
EPOCH = datetime.datetime(1970, 1, 1, tzinfo=datetime.timezone.utc)


def bson(b, i=0):
    n = struct.unpack_from("<i", b, i)[0]
    end, i, d = i + n - 1, i + 4, {}
    while i < end:
        t = b[i]
        j = b.index(0, i + 1)
        k, i = b[i + 1:j].decode(), j + 1
        if t == 1: v = struct.unpack_from("<d", b, i)[0]; i += 8
        elif t == 2:
            n = struct.unpack_from("<i", b, i)[0]; v = b[i + 4:i + 3 + n].decode("utf-8", "replace"); i += 4 + n
        elif t in (3, 4):
            n = struct.unpack_from("<i", b, i)[0]; v = bson(b, i); i += n
            if t == 4: v = list(v.values())
        elif t == 5:
            n = struct.unpack_from("<i", b, i)[0]; v = b[i + 5:i + 5 + n]; i += 5 + n
            if len(v) == 16: v = str(__import__("uuid").UUID(bytes_le=bytes(v)))
        elif t == 7: v = b[i:i + 12].hex(); i += 12
        elif t == 8: v = bool(b[i]); i += 1
        elif t == 9: v = (EPOCH + datetime.timedelta(milliseconds=struct.unpack_from("<q", b, i)[0])).isoformat(timespec="seconds"); i += 8
        elif t == 10: v = None
        elif t == 16: v = struct.unpack_from("<i", b, i)[0]; i += 4
        elif t == 18: v = struct.unpack_from("<q", b, i)[0]; i += 8
        elif t in (0x7F, 0xFF): v = None  # MaxKey / MinKey
        else: raise ValueError(f"bson type {t}")
        d[k] = v
    return d


def litedb_docs(path):
    """All documents in a LiteDB v4 file (data pages, following extend-page chains for large documents)."""
    f = open(path, "rb").read()
    hdr = lambda p: struct.unpack_from("<IBIIHH", f, p * PAGE)  # id, type, prev, next, items, free
    for p in range(len(f) // PAGE):
        _, typ, _, _, count, _ = hdr(p)
        if typ != 4: continue  # 4 = data page
        o = p * PAGE + HEAD
        for _ in range(count):
            _, ext, size = struct.unpack_from("<HIH", f, o)
            data, o = f[o + 8:o + 8 + size], o + 8 + size
            if ext != NONE:
                data, q = b"", ext
                while q != NONE:
                    _, _, _, nxt, n, _ = hdr(q)
                    data += f[q * PAGE + HEAD:q * PAGE + HEAD + n]
                    q = nxt
            try: yield bson(data)
            except (ValueError, IndexError, struct.error, UnicodeDecodeError): pass


def library():
    lib = os.path.join(PLAYNITE, "library")
    if not os.path.exists(os.path.join(lib, "games.db")): return []
    src = {d["_id"]: d.get("Name") for d in litedb_docs(os.path.join(lib, "sources.db")) if "Name" in d}
    out = []
    for g in litedb_docs(os.path.join(lib, "games.db")):
        if not g.get("Name"): continue
        out.append({"id": g["_id"], "name": g["Name"], "source": src.get(g.get("SourceId")),
                    "appid": g.get("GameId") if g.get("PluginId") == STEAM_PLUGIN else None,
                    "status": (g.get("CompletionStatus") or {}).get("Name"), "installed": bool(g.get("IsInstalled")),
                    "hidden": bool(g.get("Hidden")), "favorite": bool(g.get("Favorite")), "size": g.get("InstallSize") or 0,
                    "added": g.get("Added"), "last": g.get("LastActivity"),
                    "playtime": g.get("Playtime") or 0, "playcount": g.get("PlayCount") or 0})
    return out


def steam_names():
    names = {}
    for vdf in glob.glob(os.path.join(STEAM, "steamapps", "libraryfolders.vdf")):
        dirs = re.findall(r'"path"\s+"([^"]+)"', open(vdf, errors="replace").read())
        for d in dirs + [STEAM]:
            for acf in glob.glob(os.path.join(d.replace("\\\\", "/"), "steamapps", "appmanifest_*.acf")):
                t = open(acf, errors="replace").read()
                a, n = re.search(r'"appid"\s+"(\d+)"', t), re.search(r'"name"\s+"([^"]+)"', t)
                if a and n: names[a.group(1)] = n.group(1)
    return names


def vdf(text):
    """Minimal Valve KeyValues parser -> nested dicts."""
    stack, key = [{}], None
    for s, brace in re.findall(r'"((?:[^"\\]|\\.)*)"|([{}])', text):
        if brace == "{": stack[-1][key] = {}; stack.append(stack[-1][key]); key = None
        elif brace == "}": stack.pop()
        elif key is None: key = s
        else: stack[-1][key] = s; key = None
    return stack[0]


def steam_playtime():
    """Account-wide Steam playtime per app from localconfig.vdf: {appid: [minutes, minutes_last_2_weeks, last_played_epoch]}.
    Includes ASF card farming (same account); the LXC subtracts that using the ASF ledger."""
    out = {}
    for f in glob.glob(os.path.join(STEAM, "userdata", "*", "config", "localconfig.vdf")):
        try: apps = vdf(open(f, encoding="utf-8", errors="replace").read())["UserLocalConfigStore"]["Software"]["Valve"]["Steam"]["apps"]
        except (OSError, KeyError): continue
        for a, v in apps.items():
            if isinstance(v, dict) and v.get("Playtime", "0") not in ("", "0"):
                out[a] = [int(v["Playtime"]), int(v.get("Playtime2wks") or 0), int(v.get("LastPlayed") or 0)]
    return out


def sessions():
    """Steam play sessions: first tracked PID of an AppID = start, 'Remove <id> from running list' = end."""
    line = re.compile(r"^\[(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)\] (?:AppID (\d+) adding PID|Remove (\d+) from running list|(Client version))")
    done, open_ = [], {}
    logs = os.path.join(STEAM, "logs")
    for name in ("gameprocess_log.previous.txt", "gameprocess_log.txt"):
        try: fh = open(os.path.join(logs, name), errors="replace")
        except OSError: continue
        for l in fh:
            m = line.match(l)
            if not m: continue
            ts = datetime.datetime.strptime(m.group(1), "%Y-%m-%d %H:%M:%S").astimezone().isoformat()
            if m.group(4): open_ = {}  # Steam restarted: lost sessions have no end
            elif m.group(2): open_.setdefault(m.group(2), ts)
            elif m.group(3) in open_: done.append({"appid": m.group(3), "start": open_.pop(m.group(3)), "end": ts})
    return done, [{"appid": a, "start": s} for a, s in open_.items()]


def main():
    lib = library()
    done, running = sessions()
    names = steam_names()
    names.update({g["appid"]: g["name"] for g in lib if g["appid"]})
    for s in done + running: s["title"] = names.get(s["appid"], f"app {s['appid']}")
    json.dump({"machine": socket.gethostname(), "at": datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
               "library": lib, "sessions": done, "running": running, "steam": steam_playtime()}, sys.stdout)


if __name__ == "__main__":
    main()
