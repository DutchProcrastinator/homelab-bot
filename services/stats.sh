#!/usr/bin/env bash
# Read-only totals: GitHub stars, forks, downloads, views, clones Nexus Mods downloads, endorsements, Bluesky numbers. Prints plain text.
# desc: Statistics: GitHub release downloads, views and clones, and Nexus Mods downloads and endorsements (likes) of the user's mods; Bluesky followers, likes, reposts
# keywords: nexus, nexusmods, endorsements, clones, statistieken, bluesky, bsky
# command: stats
# menu: Cijfers: GitHub, Nexus Mods en Bluesky
set -euo pipefail
envf="${BOT_ENV:-/etc/homelab-bot/bot.env}"
if [ -z "${GITHUB_USER:-}${NEXUS_USER:-}${BLUESKY_USER:-}" ]; then
  [ -r "$envf" ] || { echo "no GITHUB_USER/NEXUS_USER/BLUESKY_USER and $envf not readable"; exit 0; }
  set -a; . "$envf"; set +a
fi
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/stats.py"
