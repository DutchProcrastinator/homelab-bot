#!/usr/bin/env bash
# desc: Commute home<->work, LIVE: current travel time with traffic, delay, fastest route (+alternatives) and road closures, both directions (naar werk / naar huis), computed on the spot via Google Routes.
# keywords: commute, woon-werk, file, route, snelste, naar werk, naar huis, reistijd, verkeer naar, verkeer op, rijden, vertraging, afsluiting, wegwerkzaamheden
# command: reistijd
# menu: Woon-werk reistijd en files
set -uo pipefail
envf="${BOT_ENV:-/etc/homelab-bot/bot.env}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -z "${GOOGLE_API_KEY:-}" ] && [ -r "$envf" ]; then set -a; . "$envf"; set +a; fi
[ -n "${GOOGLE_API_KEY:-}" ] && [ -n "${HOME_ADDRESS:-}" ] && [ -n "${WORK_ADDRESS:-}" ] || { echo "GOOGLE_API_KEY/HOME_ADDRESS/WORK_ADDRESS not set in $envf"; exit 0; }
export CACHE_DIR="${CACHE_DIR:-/var/lib/homelab-bot/commute}"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
for d in to-work to-home; do
  timeout 80 python3 "$here/../bin/commute.py" "$d" --print >"$tmp/$d" 2>&1 &
done
wait
echo "NU (live, $(date '+%H:%M')):"
for d in to-work to-home; do cat "$tmp/$d"; echo; done
