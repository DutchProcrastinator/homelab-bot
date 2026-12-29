#!/usr/bin/env bash
# Read-only GitHub activity via the public API: followers, stars, forks, open issues and pull requests, last 7 days. Prints plain text.
# desc: GitHub: followers, stars, forks, open issues and pull requests, new comments on the user's repositories
# keywords: github, pull requests, stars, followers
# command: github
# menu: GitHub: volgers, sterren, issues en PRs
set -euo pipefail
envf="${BOT_ENV:-/etc/homelab-bot/bot.env}"
if [ -z "${GITHUB_USER:-}" ]; then
  [ -r "$envf" ] || { echo "no GITHUB_USER and $envf not readable"; exit 0; }
  set -a; . "$envf"; set +a
fi
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/gh.py"
