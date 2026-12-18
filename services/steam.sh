#!/usr/bin/env bash
# Read-only real Steam playtime: Steam account playtime (all devices) minus ASF card-farming idle (bin/games.py steam).
# desc: Steam: real playtime per game on all devices without ASF card-farming idle: today, last 7 and 14 days, most played ever
# keywords: steam, steamtijd, speeltijd
# command: steam
# menu: Echte Steam-speeltijd (zonder ASF-idle)
set -euo pipefail
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/games.py" steam
