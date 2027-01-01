#!/usr/bin/env python3
"""Daily totals: GitHub (stars, forks, followers, release downloads, views, clones) and Nexus Mods (downloads, endorsements).

Env: GITHUB_USER, GITHUB_TOKEN, NEXUS_USER (Nexus Mods member name or numeric ID). A source without a user is left out.
Release downloads and traffic need GITHUB_TOKEN; traffic also needs the token permission "Administration: read".
Nexus Mods numbers come from the public GraphQL API, which needs no key.
Run directly it prints the current totals (/stats). The digest uses changes().
"""
import datetime, json, os, sys, urllib.error, urllib.request

import gh

NEXUS_API = os.environ.get("NEXUS_API", "https://api.nexusmods.com/v2/graphql")
NEXUS_PAGE = 50
MODS_QUERY = """query($filter: ModsFilter, $offset: Int) {
  mods(filter: $filter, count: %d, offset: $offset) { totalCount nodes { uid name downloads endorsements } }
}""" % NEXUS_PAGE


def nexus_query(query, **variables):
    data = json.dumps({"query": query, "variables": variables}).encode()
    headers = {"Content-Type": "application/json", "User-Agent": "homelab-bot"}
    with urllib.request.urlopen(urllib.request.Request(NEXUS_API, data, headers), timeout=20) as r:
        reply = json.load(r)
    if reply.get("errors"): raise ValueError(reply["errors"][0]["message"])
    return reply["data"]


def nexus(user):
    """{"mods": {uid: {"name", "downloads", "endorsements"}}} for everything the user uploaded."""
    if not user.isdigit():
        found = nexus_query("query($name: String!) { userByName(name: $name) { memberId } }", name=user)["userByName"]
        if not found: raise ValueError("Nexus Mods member not found")
        user = str(found["memberId"])
    mods, offset = {}, 0
    while True:
        page = nexus_query(MODS_QUERY, filter={"uploaderId": [{"value": user, "op": "EQUALS"}]}, offset=offset)["mods"]
        for m in page["nodes"]:
            mods[m["uid"]] = {k: m[k] for k in ("name", "downloads", "endorsements")}
        offset += len(page["nodes"])
        if not page["nodes"] or offset >= page["totalCount"]:
            return {"mods": mods}


def github(user):
    repos = gh.pages(f"/users/{user}/repos", type="owner")
    out = {"stars": sum(r["stargazers_count"] for r in repos), "forks": sum(r["forks_count"] for r in repos),
           "followers": gh.get(f"/users/{user}")["followers"]}
    if not os.environ.get("GITHUB_TOKEN"):
        return out  # one request or more per repository: too much for the limit without a token
    own = [r["name"] for r in repos if not r["fork"] and not r.get("private")]
    out["downloads"] = sum(a["download_count"] for name in own
                           for release in gh.pages(f"/repos/{user}/{name}/releases") for a in release["assets"])
    day = (datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(days=1)).strftime("%Y-%m-%d")
    traffic = {"day": day, "views": {}, "clones": {}}  # {kind: {repo: [count, uniques]}}
    try:
        for name in own:
            for kind in ("views", "clones"):
                for row in gh.get(f"/repos/{user}/{name}/traffic/{kind}")[kind]:
                    if row["timestamp"].startswith(day) and row["count"]:
                        traffic[kind][name] = [row["count"], row["uniques"]]
    except urllib.error.HTTPError as e:
        if e.code != 403 or e.headers.get("x-ratelimit-remaining") == "0": raise
        return out  # the token may not read traffic
    return {**out, "traffic": traffic}


def collect(old):
    """New snapshot. A source that fails keeps its old numbers, so the next difference still covers the gap.
    -> (snapshot, names of the sources read now)."""
    new, fresh = dict(old or {}), []
    for key, env, read in (("github", "GITHUB_USER", github), ("nexus", "NEXUS_USER", nexus)):
        user = os.environ.get(env)
        if not user: continue
        try:
            new[key] = read(user)
            fresh.append(key)
        except (OSError, ValueError, KeyError, TypeError) as e:
            print(f"stats: {key} failed: {e!r}", file=sys.stderr)
    if fresh: new["date"] = datetime.date.today().isoformat()
    return new, fresh


def delta(now, was):
    return f" ({now - was:+d})" if was is not None and now != was else ""


def github_lines(old, new):
    old = old or {}
    parts = [f"{new[k]} {label}{delta(new[k], old.get(k))}" for k, label in
             (("stars", "sterren"), ("forks", "forks"), ("followers", "volgers"), ("downloads", "release-downloads")) if k in new]
    out = ["GitHub: " + ", ".join(parts)]
    t = new.get("traffic")
    if not t:
        if os.environ.get("GITHUB_TOKEN"): out.append("Views en clones: token mist 'Administration: read'")
        return out
    for kind in ("views", "clones"):
        rows = sorted(t[kind].items(), key=lambda kv: (-kv[1][0], kv[0]))
        top = ", ".join(f"{name} {c}" for name, (c, _) in rows[:3])
        # uniques are per repository, so the sum can count a person more than once
        out.append(f"{kind.capitalize()} gisteren: {sum(c for c, _ in t[kind].values())}"
                   f" ({sum(u for _, u in t[kind].values())} uniek)" + (f": {top}" if top else ""))
    return out


def nexus_lines(old, new):
    mods = new["mods"]
    was = (old or {}).get("mods")
    total = {k: sum(m[k] for m in mods.values()) for k in ("downloads", "endorsements")}
    before = {k: sum(m[k] for m in was.values()) if was is not None else None for k in total}
    out = [f"Nexus Mods: {total['downloads']} downloads{delta(total['downloads'], before['downloads'])},"
           f" {total['endorsements']} endorsements{delta(total['endorsements'], before['endorsements'])}, {len(mods)} mods"]
    changed = []
    for uid, m in mods.items():
        prev = (was or {}).get(uid)
        if not prev: continue
        d, e = m["downloads"] - prev["downloads"], m["endorsements"] - prev["endorsements"]
        if d or e:
            what = ([f"{d:+d} downloads"] if d else []) + ([f"{e:+d} endorsements"] if e else [])
            changed.append((-d, -e, f"{m['name']}: {', '.join(what)}"))
    return out + [line for _, _, line in sorted(changed)[:8]]


def lines(old, new, fresh):
    """Text for the sources read now, compared with the snapshot `old`."""
    old, out = old or {}, []
    for key, make in (("github", github_lines), ("nexus", nexus_lines)):
        if key in fresh: out += make(old.get(key), new[key])
    return out


def changes(old):
    """-> (lines, new snapshot), compared with the snapshot returned last time (or None)."""
    new, fresh = collect(old)
    return lines(old, new, fresh), new


if __name__ == "__main__":
    out = changes(None)[0]
    print("\n".join(out or ["Geen cijfers: zet GITHUB_USER of NEXUS_USER in bot.env, of de API is niet bereikbaar."]))
