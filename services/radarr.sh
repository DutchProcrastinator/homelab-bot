#!/usr/bin/env bash
# Read-only Radarr stats via its REST API: library size, missing, upcoming, download queue, recent imports, health. Prints plain text.
# desc: Radarr: movie library, upcoming releases (30 days), download queue, recently imported movies, health warnings
# keywords: radarr, films, film
# command: radarr
# menu: Radarr: films, aankomende releases, wachtrij
set -euo pipefail
envf="${BOT_ENV:-/etc/homelab-bot/bot.env}"
if [ -z "${RADARR_URL:-}" ]; then
  [ -r "$envf" ] || { echo "no RADARR_URL and $envf not readable"; exit 0; }
  set -a; . "$envf"; set +a
fi
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/arr.py" radarr
