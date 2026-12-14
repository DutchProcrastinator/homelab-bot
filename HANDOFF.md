# HANDOFF.md

## Completed
- Digest: loans only on change, timer 20:00; deployed to the LXC and pushed (`651fb7f`).
- Weather (`e2810dd`): `bin/weather.py` (Open-Meteo), `services/weer.sh` (`/weer`), digest section "Weer morgen", `bin/homelab-forecast morning|afternoon` + `systemd/homelab-forecast@.service` and two timers (Mon-Fri 07:15 / 15:30, forecast + live commute traffic from `/opt/commute-notifier`). `bin/deploy` enables the timers.
- Place rule: PC stats fresh (<15 min) = Loon op Zand, else Tilburg; tomorrow by weekday (Mon-Fri Tilburg). Other place shown as one line.

## Current State
- Clean tree on `main`, pushed, deployed to the LXC. Timers active (first run tomorrow 07:15).
- Weather and forecast tested via `--print` on the LXC, not yet seen in Telegram.
- Traffic block can be long when many road closures are near the route (possible trim to on-route only).
- data2 share at ~97% used (digest only).

## Next Step
- Check tomorrow's 07:15 message and `/weer` in Telegram; confirm the tomorrow-location rule suits the user.
- Add Grok as fourth LLM backend: `_grok` in `bin/llm.py`, `BACKENDS` in `bin/homelab-bot`; user installs + logs in on the LXC.
- Then per-service stats: AdGuard, Sonarr/Radarr, Plex (API keys in `bot.env`).
- Files: `bin/llm.py`, `bin/homelab-bot`, `bin/homelab-forecast`.
