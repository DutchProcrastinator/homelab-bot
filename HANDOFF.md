# HANDOFF.md

## Completed (2026-12-18)
- Steam wallet tracking (`bin/asf_wallet.py`, ledger `asf/wallet.jsonl` from `asf-collect`): income per period in `/asf`, morning digest 💰 Steam line. Deployed; first row recorded (history starts today).

## Completed (2026-12-17)
- `/asf` (`bin/asf.py`, `services/asf.sh`): ASF status via IPC API (`ASF_URL`/`ASF_PASSWORD` in bot.env on the LXC).
- `bin/asf-collect` + `systemd/asf-collect.{service,timer}` (10 min): farming-run ledger `/var/lib/homelab-bot/asf/sessions.json` from `/Api/NLog/File`; `--file <log>` for archived logs. Tested on a 97 MB log (<2 s).
- `/asf-stats [days]` (`bin/asf-stats.py`, `services/asf-stats.sh`): totals, per run, cards/hour, per week, per game; no LLM.
- Earlier today: Telegram checks confirmed, commute-notifier removed, research of SABnzbd/Overseerr/Wallos/Zigbee2MQTT/WireGuard in `TASKS.md`.
- Docs updated: `TASKS.md`, `AGENTS.md`, `README.md`, `HANDOFF.md`.

## Current State
- Clean tree on `main`, pushed, deployed. No known failures. `/asf` and `/asf-stats` verified on the LXC, not yet seen in Telegram.
- Ledger only covers 14 Dec onwards; ASF logs on LXC 501 go back to 2026-10-25 (10 archived files). Backfill postponed by the user (needs the files copied to the LXC; SSH to 192.168.0.197 fails host-key verification, Proxmox host access needs permission each time).
- Use `python3 -m py_compile` for Python files; `bash -n` only for shell scripts.
- data2 share ~97% used (105 GiB free).

## Next Step
Build `services/sabnzbd.sh` and Overseerr, then Wallos (check its API on the instance first); follow `bin/arr.py` + thin `services/sonarr.sh`.
1. Ask the user for the API keys and add them to `/etc/homelab-bot/bot.env` on the LXC (never commit).
2. Overseerr pending/failed requests could join the digest `media_section`.
Files: `bin/arr.py` (pattern), `services/sonarr.sh`, `bin/homelab-digest`.
