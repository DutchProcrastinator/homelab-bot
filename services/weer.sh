#!/usr/bin/env bash
# desc: Weather forecast (weer, regen, temperatuur, wind): now, rest of today and tomorrow. Place by weekday: Mon-Fri Work (work), weekend Home (home).
# keywords: weer, weerbericht, voorspelling, regen, temperatuur, buien, vorst, sneeuw, paraplu
# menu: Weerbericht
set -euo pipefail
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/weather.py" "$@"
