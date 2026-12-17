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
2. DONE (host checked read-only 2026-12-17, with permission): `update-custom-lxcs.log` is 0644 and the root cron appends with `>>` (keeps perms, cron umask 022); only the manual `update-apps.manual*.log` files are 0600 (shell umask 077). No recurring cause; if it recurs, `chmod 644` the file.
3. Re-check home backup after a few runs (`/backups`, `grep ERROR ~/.local/log/rclone-backup.log`).
4. Digest change keys now ignore numbers for PC lines (not SMART), so drifting disk %/peaks/security counts are reported once. Still open: user review of real messages; the 'USB audio' journal line is the next noise candidate.
Files: `bin/llm.py`, `bin/homelab-digest`.
