#!/usr/bin/env bash
# The GitHub repositories the user starred. Prints plain text.
# desc: The GitHub repositories the user starred
# keywords: starred, gestarde
# command: starred
# menu: GitHub: repositories met een ster
set -euo pipefail
envf="${BOT_ENV:-/etc/homelab-bot/bot.env}"
if [ -z "${GITHUB_USER:-}" ]; then
  [ -r "$envf" ] || { echo "no GITHUB_USER and $envf not readable"; exit 0; }
  set -a; . "$envf"; set +a
fi
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/starred.py" list
