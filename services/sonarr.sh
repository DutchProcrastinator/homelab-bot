#!/usr/bin/env bash
# Read-only Sonarr stats via its REST API: library size, missing, upcoming, download queue, recent imports, health. Prints plain text.
# desc: Sonarr: TV series library, upcoming episodes (7 days), download queue, recently imported episodes, health warnings
# keywords: sonarr, series, afleveringen
# command: sonarr
# menu: Sonarr: series, aankomende afleveringen, wachtrij
set -euo pipefail
envf="${BOT_ENV:-/etc/homelab-bot/bot.env}"
if [ -z "${SONARR_URL:-}" ]; then
  [ -r "$envf" ] || { echo "no SONARR_URL and $envf not readable"; exit 0; }
  set -a; . "$envf"; set +a
fi
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/arr.py" sonarr
