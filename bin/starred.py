#!/usr/bin/env python3
"""Starred repositories of GITHUB_USER. `list` prints them, `check` fetches each release feed now and prints the latest
release per repository (🆕 = last 7 days). Read-only: the hourly messages of homelab-github are unaffected.
"""
import datetime, os, sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gh


def check(repos):
    week = (datetime.date.today() - datetime.timedelta(days=7)).isoformat()
    found, none = [], []
    for repo in repos:
        try:
            entries = gh.releases(repo)
        except (OSError, ET.ParseError):
            found.append(("", f"{repo}: feed niet bereikbaar")); continue
        if not entries:
            none.append(repo); continue
        _, title, link, date = entries[0]
        found.append((date, f"{'🆕 ' if date >= week else ''}{repo}: {title[:100]} ({date})\n  {link}"))
    out = [line for _, line in sorted(found, reverse=True)]
    return out + ([f"Zonder releases: {', '.join(none)}"] if none else [])


def main():
    user = os.environ.get("GITHUB_USER")
    if not user: return print("GitHub: no GITHUB_USER in bot.env")
    try:
        repos = gh.starred(user)
        if not repos: return print("Geen repositories met een ster.")
        if sys.argv[1:] == ["check"]:
            print("\n".join(["Laatste releases:"] + check(repos)))
        else:
            print("\n".join([f"Repositories met een ster ({len(repos)}):"] + [f"• {r}\n  https://github.com/{r}" for r in sorted(repos, key=str.lower)]))
    except (OSError, ValueError, KeyError) as e:
        print(gh.explain(e))


if __name__ == "__main__":
    main()
