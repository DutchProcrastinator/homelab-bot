# HANDOFF.md

## Completed (2026-12-17)
- `/plex` (`bin/plex.py`, `services/plex.sh`; `PLEX_URL/PLEX_TOKEN` in bot.env): streams now, library counts, disk size of movies/series with total, split Owner1/Owner2 (path `External-Owner2-Plex` = Owner2, rest = Owner1), 7-day watch history per user (`PLEX_DAYS`). No added-items list (Sonarr/Radarr cover it). Verified on the LXC; no live stream seen; not yet seen in Telegram.
- Earlier today, all deployed and checked on the LXC, none yet seen in Telegram: `/sonarr`, `/radarr` (+ digest 🎬 Media), `/adguard`, `/katvoer` (PetKit; error states untested), `/backups` (PC + Proxmox).
- PC home backup: 7 exclusions in `~/.config/rclone/exclude-list.txt` (backup of old list: `.bak-2026-12-17`); the 16:05 run succeeded; Firefox `places.sqlite`/`permissions.sqlite` and Claude session files may still change mid-upload.

## Current State
- Clean tree on `main`, pushed, deployed. No known failures.
- `bash -n bin/*` complains about `bin/arr.py`/`plex.py` (the glob includes Python files); use the py_compile part only for those.
- data2 share was ~97% used on 15 Dec.

## Next Step
1. Grok backend in `bin/llm.py` (`llm()` chain codex → claude → agy).
2. Find what resets `/var/log/pve-update-logs/update-custom-lxcs.log` to 0600 (not logrotate; likely a manual run under umask 077).
3. Re-check home backup after a few runs (`/backups`, `grep ERROR ~/.local/log/rclone-backup.log`).
4. Review real digest messages with the user and tune noise (security-update count).
Files: `bin/llm.py`, `bin/homelab-digest`.
