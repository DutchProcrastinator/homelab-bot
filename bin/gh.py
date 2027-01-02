#!/usr/bin/env python3
"""GitHub activity for one user, via the public REST API: followers, stars, forks, issues and pull requests.

Env: GITHUB_USER, optional GITHUB_TOKEN. Public data needs no token, but without one the limit is 60 requests per hour
per IP address (a report takes about 5 to 30, depending on activity); with a fine-grained read-only token it is 5000.
Run directly it prints totals and the last 7 days of issue/PR activity (/github). The evening digest uses changes(), bin/homelab-github uses events().
"""
import datetime, json, os, socket, sys, time, urllib.error, urllib.parse, urllib.request
import xml.etree.ElementTree as ET

API = os.environ.get("GITHUB_API", "https://api.github.com")
WEB = os.environ.get("GITHUB_WEB", "https://github.com")
MAX_ITEMS = 15  # issues/PRs per report, each may cost one or two extra requests


def get(path, **params):
    url = path if path.startswith("https://") else API + path
    if params: url += "?" + urllib.parse.urlencode(params)
    headers = {"Accept": "application/vnd.github+json", "User-Agent": "homelab-bot"}
    if os.environ.get("GITHUB_TOKEN") and url.startswith(API + "/"): headers["Authorization"] = "Bearer " + os.environ["GITHUB_TOKEN"]
    for attempt in range(1, 5):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=20) as r:
                return json.load(r)
        except urllib.error.HTTPError:
            raise
        except urllib.error.URLError as e:  # the home DNS server drops a lookup now and then
            if not isinstance(e.reason, socket.gaierror) or attempt == 4: raise
            time.sleep(attempt)


def pages(path, **params):
    out = []
    for page in range(1, 11):
        rows = get(path, per_page=100, page=page, **params)
        out += rows
        if len(rows) < 100: break
    return out


def starred(user):
    """Full names of all repositories the user starred."""
    return [r["full_name"] for r in pages(f"/users/{user}/starred")]


def releases(repo):
    """(id, title, link, date) per entry of the repository's release feed (releases and bare tags), newest first.
    The feed needs no token and does not count against the API limit."""
    atom = "{http://www.w3.org/2005/Atom}"
    req = urllib.request.Request(f"{WEB}/{repo}/releases.atom", headers={"User-Agent": "homelab-bot"})
    with urllib.request.urlopen(req, timeout=20) as r:
        root = ET.fromstring(r.read())
    return [(e.findtext(atom + "id"), " ".join((e.findtext(atom + "title") or "").split()),
             e.find(atom + "link").get("href"),
             (e.findtext(atom + "updated") or "")[:10]) for e in root.findall(atom + "entry")]


def iso(t):
    return t.strftime("%Y-%m-%dT%H:%M:%SZ")


def ago(**delta):
    return iso(datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(**delta))


def snapshot(user):
    """Followers, and star and fork counts per repository."""
    repos = pages(f"/users/{user}/repos", type="owner")
    return {"followers": sorted(u["login"] for u in pages(f"/users/{user}/followers")),
            "stars": {r["name"]: r["stargazers_count"] for r in repos if r["stargazers_count"]},
            "forks": {r["name"]: r["forks_count"] for r in repos if r["forks_count"]}}


def actors(user, repo, kind, since):
    """Who caused `kind` events (WatchEvent = star) in the repo since `since`. The stargazers list needs a login, events do not."""
    try:
        events = get(f"/repos/{user}/{repo}/events", per_page=100)
    except OSError:
        return []
    return sorted({e["actor"]["login"] for e in events if e["type"] == kind and e["created_at"] > since})


def diff(user, old, new):
    """Lines describing followers, stars and forks gained or lost between two snapshots."""
    out = []
    was, now = set(old["followers"]), set(new["followers"])
    out += [f"Nieuwe volger: {u}" for u in sorted(now - was)] + [f"Volgt niet meer: {u}" for u in sorted(was - now)]
    for key, kind, icon, one, many in (("stars", "WatchEvent", "⭐", "ster", "sterren"), ("forks", "ForkEvent", "🍴", "fork", "forks")):
        for repo in sorted(set(old[key]) | set(new[key])):
            n = new[key].get(repo, 0) - old[key].get(repo, 0)
            if not n: continue
            who = actors(user, repo, kind, old["since"]) if n > 0 else []
            out.append(f"{icon} {repo}: {n:+d} {one if abs(n) == 1 else many}" + (f" ({', '.join(who)})" if who else ""))
    return out


def search(user, since):
    """Issues/PRs updated since `since`, in the user's repositories or with the user involved, newest first."""
    items = {}
    # fine-grained tokens require is:issue or is:pr in every search
    for q in (f"{who} is:{kind}" for who in (f"user:{user}", f"involves:{user}") for kind in ("issue", "pr")):
        for i in get("/search/issues", q=f"{q} updated:>{since}", sort="updated", per_page=50)["items"]:
            items[i["html_url"]] = i
    return sorted(items.items(), key=lambda kv: kv[1]["updated_at"], reverse=True)


def events(user, since):
    """(key, message) per thing others did since `since`: opened, closed or merged, commented, reviewed.
    The key is stable, so a caller with overlapping windows can skip what it already sent."""
    out, me = [], user.lower()
    for url, i in search(user, since):
        repo = i["repository_url"].split("/repos/", 1)[1]
        owner, name = repo.split("/")
        mine_repo, mine = owner.lower() == me, i["user"]["login"].lower() == me
        pr = i.get("pull_request")
        ref = f"{'PR' if pr else 'issue'} {name if mine_repo else repo}#{i['number']}"
        title = " ".join(i["title"].split())[:80]

        def add(key, head, link=url):
            out.append((key, f"{head}: {title}\n{link}"))

        if i["created_at"] > since and not mine:
            add(f"{url} new", f"🆕 Nieuwe {ref} van {i['user']['login']}")
        if (i["closed_at"] or "") > since and not (mine and mine_repo):
            add(f"{url} closed {i['closed_at']}", f"✔️ {ref} {'gemerged' if pr and pr.get('merged_at') else 'gesloten'}")
        if i["comments"]:
            for c in get(i["comments_url"], since=since, per_page=100):
                who = c["user"]["login"]
                if c["created_at"] > since and who.lower() != me:
                    add(c["html_url"], f"💬 Reactie van {who} op {ref}", c["html_url"])
        if pr:
            for r in pages(f"/repos/{repo}/pulls/{i['number']}/reviews"):
                who = (r.get("user") or {}).get("login", "")
                if who and who.lower() != me and (r.get("submitted_at") or "") > since:
                    add(r["html_url"], f"🔎 Review van {who} op {ref}", r["html_url"])
    return out


def activity(user, since):
    """Lines for issues/PRs since `since` (ISO UTC): in the user's repositories, or elsewhere with the user involved.
    Things the user did alone (opening or closing their own items in their own repositories) are left out."""
    out, checked = [], 0
    for url, i in search(user, since):
        if checked == MAX_ITEMS:
            out.append("… en meer, zie github.com/notifications"); break
        repo = i["repository_url"].split("/repos/", 1)[1]
        owner, name = repo.split("/")
        mine_repo, mine = owner.lower() == user.lower(), i["user"]["login"].lower() == user.lower()
        pr = i.get("pull_request")
        ref = f"{'PR' if pr else 'issue'} {name if mine_repo else repo}#{i['number']}"
        title = " ".join(i["title"].split())[:80]
        what = []
        if i["created_at"] > since and not mine:
            what.append(f"nieuw van {i['user']['login']}")
        if (i["closed_at"] or "") > since and not (mine and mine_repo):
            what.append("gemerged" if pr and pr.get("merged_at") else "gesloten")
        checked += 1
        who = []
        if i["comments"]:
            who += [c["user"]["login"] for c in get(i["comments_url"], since=since, per_page=100) if c["created_at"] > since]
        if pr:
            who += [r["user"]["login"] for r in get(f"/repos/{repo}/pulls/{i['number']}/reviews", per_page=100)
                    if r.get("user") and (r.get("submitted_at") or "") > since]
        others = sorted({w for w in who if w.lower() != user.lower()})
        if others: what.append("reactie van " + ", ".join(others))
        if what: out.append(f"{ref} ({', '.join(what)}): {title}\n  {url}")
    return out


def changes(state):
    """Changes since `state` (the dict returned last time, or None). -> (lines, new state).
    The first run only records followers/stars/forks, and reports issues/PRs of the last 24 hours."""
    user = os.environ.get("GITHUB_USER")
    if not user: return [], state
    now = ago()
    new = {**snapshot(user), "since": now}
    out = diff(user, state, new) if state else []
    out += activity(user, (state or {}).get("since") or ago(hours=24))
    return out, new


def explain(e):
    """Dutch one-line reason for a failed request."""
    if isinstance(e, urllib.error.HTTPError) and e.code in (403, 429) and e.headers.get("x-ratelimit-remaining") == "0":
        reset = datetime.datetime.fromtimestamp(int(e.headers.get("x-ratelimit-reset", 0)))
        hint = "" if os.environ.get("GITHUB_TOKEN") else " Met GITHUB_TOKEN in bot.env is de limiet 5000 per uur."
        return f"GitHub-limiet bereikt, weer beschikbaar om {reset:%H:%M}.{hint}"
    return f"GitHub niet bereikbaar: {e}"


def report():
    user = os.environ.get("GITHUB_USER")
    if not user: return ["GitHub: no GITHUB_USER in bot.env"]
    s = snapshot(user)
    open_q = {k: get("/search/issues", q=f"user:{user} is:open is:{k}", per_page=1)["total_count"] for k in ("issue", "pr")}
    out = [f"Volgers: {len(s['followers'])}",
           f"Sterren: {sum(s['stars'].values())}" + "".join(f", {r} {n}" for r, n in s["stars"].items()),
           f"Forks: {sum(s['forks'].values())}" + "".join(f", {r} {n}" for r, n in s["forks"].items()),
           f"Open in eigen repos: {open_q['issue']} issues, {open_q['pr']} pull requests", "", "Laatste 7 dagen:"]
    return out + (activity(user, ago(days=7)) or ["niets"])


if __name__ == "__main__":
    try:
        print("\n".join(report()))
    except (OSError, ValueError, KeyError) as e:
        print(explain(e))
