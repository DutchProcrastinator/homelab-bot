#!/usr/bin/env bash
# ASF card-farming statistics from the collected ledger: runs, cards, farming time, cards/hour, per week, per game. No LLM. Optional first arg: number of days.
# desc: ASF card farming history and statistics: total runs, cards farmed, farming time, cards per hour, weekly overview, per-game playtime
# keywords: farmstatistieken, farmgeschiedenis
# command: asf-stats
# menu: ASF: farmstatistieken (historie)
set -euo pipefail
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/asf-stats.py" "$@"
