#!/usr/bin/env bash
# desc: Weather forecast (weer, regen, temperatuur, wind): now, rest of today and tomorrow. Place = Loon op Zand when the PC is on (home), Tilburg when it is off (work); tomorrow by weekday (Mon-Fri Tilburg).
# keywords: weer, weerbericht, voorspelling, regen, temperatuur, buien, vorst, sneeuw, paraplu
# menu: Weerbericht
set -euo pipefail
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/weather.py" "$@"
