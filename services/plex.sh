#!/usr/bin/env bash
# Read-only Plex stats via its REST API: current streams, library sizes, 7-day watch history. Prints plain text.
# desc: Plex: who is watching right now (streams), library sizes, what was watched in the last 7 days
# keywords: plex, kijken, streams
# command: plex
# menu: Plex: nu kijken, bibliotheken, kijkgeschiedenis
set -euo pipefail
envf="${BOT_ENV:-/etc/homelab-bot/bot.env}"
if [ -z "${PLEX_URL:-}" ]; then
  [ -r "$envf" ] || { echo "no PLEX_URL and $envf not readable"; exit 0; }
  set -a; . "$envf"; set +a
fi
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/plex.py"
