#!/usr/bin/env bash
# Read-only ArchiSteamFarm status via its IPC API: version, uptime, bots, card farming progress, Steam wallet. Prints plain text.
# desc: ArchiSteamFarm (ASF): Steam card farming status, bots online/offline, games left, version, Steam wallet
# keywords: asf, archisteamfarm, steam
# command: asf
# menu: ASF: Steam card farming status
set -euo pipefail
envf="${BOT_ENV:-/etc/homelab-bot/bot.env}"
if [ -z "${ASF_URL:-}" ]; then
  [ -r "$envf" ] || { echo "no ASF_URL and $envf not readable"; exit 0; }
  set -a; . "$envf"; set +a
fi
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/asf.py"
