# HANDOFF.md

## Completed (2026-12-17)
- Telegram checks confirmed by the user: Grok (`/vraag-grok`) and the deployed commands (`/plex`, `/sonarr`, `/radarr`, `/adguard`, `/katvoer`, `/backups`) work.
- commute-notifier fully removed (LXC dir, local folder, GitHub repo).
- Research (read-only probes from the LXC) of SABnzbd, Overseerr, ASF, Wallos, Zigbee2MQTT, WireGuard; findings and endpoints are in `TASKS.md`. No code changed.
- Only docs modified: `TASKS.md`, `HANDOFF.md`.

## ASF (2026-12-17)
- `/asf` + `bin/asf-collect` live; ledger has runs since 14 Dec. Archived logs (25 Oct–13 Dec) not yet imported: copy them to the LXC, then `ASF_DATA=... asf-collect --file <log>` each (oldest first).

## Current State
- Clean tree on `main`, pushed, deployed. No known failures.
- `bash -n bin/*` complains about Python files; use py_compile for those.
- data2 share ~97% used (105 GiB free).

## Next Step
Build `services/sabnzbd.sh`, Overseerr and Wallos (ASF done) (user chose these; not Zigbee/WireGuard yet), following `bin/arr.py` + thin `services/sonarr.sh`.
1. Ask the user for the API keys/passwords and add them to `/etc/homelab-bot/bot.env` on the LXC (never commit).
2. Check the Wallos API on the real instance before writing its service.
3. Overseerr pending/failed requests could join the digest `media_section`.
Files: `bin/arr.py` (pattern), `services/sonarr.sh`, `bin/homelab-digest`.
