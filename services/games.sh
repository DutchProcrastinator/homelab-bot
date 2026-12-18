#!/usr/bin/env bash
# Read-only game stats of the PC: real Steam playtime, Steam sessions on the PC, Playnite library (bin/games.py, data from pc/sync-games-to-lxc).
# desc: Games played: real Steam playtime per game (all devices, ASF card-farming idle subtracted), sessions on the PC today/week/month, running now, last played, Playnite library and status changes
# keywords: games, gamen, gamed, gespeeld, playnite, spelletjes
# command: games
# menu: Gespeelde games (speeltijd, Playnite-bibliotheek)
set -euo pipefail
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/games.py" games
