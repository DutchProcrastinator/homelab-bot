#!/usr/bin/env bash
# Latest release of each GitHub repository the user starred, checked now. Prints plain text.
# desc: Latest release of each GitHub repository the user starred, checked now
# keywords: release, releases
# command: releases
# menu: GitHub: releases van je sterren nu ophalen
set -euo pipefail
envf="${BOT_ENV:-/etc/homelab-bot/bot.env}"
if [ -z "${GITHUB_USER:-}" ]; then
  [ -r "$envf" ] || { echo "no GITHUB_USER and $envf not readable"; exit 0; }
  set -a; . "$envf"; set +a
fi
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/starred.py" check
