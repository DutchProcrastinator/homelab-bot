#!/usr/bin/env bash
# Read-only totals: GitHub stars, forks, downloads, views, clones and Nexus Mods downloads, endorsements. Prints plain text.
# desc: Statistics: GitHub release downloads, views and clones, and Nexus Mods downloads and endorsements (likes) of the user's mods
# keywords: nexus, nexusmods, endorsements, clones, statistieken
# command: stats
# menu: Cijfers: GitHub en Nexus Mods
set -euo pipefail
envf="${BOT_ENV:-/etc/homelab-bot/bot.env}"
if [ -z "${GITHUB_USER:-}${NEXUS_USER:-}" ]; then
  [ -r "$envf" ] || { echo "no GITHUB_USER/NEXUS_USER and $envf not readable"; exit 0; }
  set -a; . "$envf"; set +a
fi
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/stats.py"
