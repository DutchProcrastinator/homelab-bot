# HANDOFF.md

## Completed (2026-12-17)
- `/backups` (alias `/backup`): rclone run stats of the PC, jobs `home` and `systeem`: start, duration, result, files, data, 7-day totals. `pc/backup-stats` → `pc/sync-backup-stats-to-lxc` (in `usage-sync.service`, every 15 min) → `/var/lib/homelab-bot/backups/<host>.json` → `services/backups.sh`. Deployed, output checked on the LXC, not yet seen in Telegram.
- The user gave `arjen` read access (ACL) to `/var/log/rclone-system-backup.log`, so the system job has counts too.
- PC home backup: 7 exclusions added to `~/.config/rclone/exclude-list.txt` (Firefox `storage.sqlite`, `AlternateServices.bin`, `weave/`; Claude `terminal-shell-integration/`, `.claude/sessions/`, `.claude/shell-snapshots/`; Trilium `log/`). Old list: `exclude-list.txt.bak-2026-12-17`. Listing diff: exactly 49 files newly skipped. No real backup has run with it yet.

## Sonarr/Radarr (17 Dec, done)
- `/sonarr`, `/radarr` live on `https://sonarr|radarr.rjenvoogt.nl`, keys in bot.env. Output checked on the LXC; not yet seen in Telegram. Upcoming/queue-error paths untested (nothing upcoming or queued at the time). Digest shows new/upgraded imports (🎬 Media; `bin/arr.py --changes`, `media_section` in `bin/homelab-digest`; not yet seen live with fresh imports). Keywords `series`, `films` route free text there; Plex next.

## AdGuard (17 Dec, done)
- `services/adguard.sh` (`/adguard`) live on the real API (v1.0.2). AdGuard Home is at `192.168.0.35:80` (basic auth, found by probing `/control/status`). `ADGUARD_*` set in bot.env. Not yet seen in Telegram; consider an alert/digest line. Note: almost all queries come from one client (192.168.1.66), probably the router/another subnet.
- Home backup check 17 Dec 19:00: no rclone ERROR lines since the 16:05 run (the 15:xx errors were before the exclusions).

## PetKit (17 Dec, done)
- `bin/petkit-collect` (10-min timer) + `services/petkit.sh` (`/katvoer`, `/petkit`) + `systemd/petkit-collect.*`. Live against the real account (device: FRESH ELEMENT SOLO, type d4, mains-powered, so no battery rule). Errors go to Telegram from the collector itself. Not yet seen in Telegram; error states (`food==0`, `block`, `error_*`, feed `err_code`/`result`) never triggered, so unverified.

## Current State
- Clean tree on `main`, pushed, deployed. All scheduled digests since 15 Dec ran without errors; their content is not reviewed.
- data2 share was ~97% used on 15 Dec.

## Next Step
1. ~~Install `pve/backup-stats`~~ DONE 17 Dec: `/usr/local/bin/pve-backup-stats` + root cron */30 on the host; `/backups` shows Proxmox, `update-custom-lxcs.log` now 0644 and `/updates` shows the LXC apt section. Not yet seen in Telegram.
2. Find what resets `update-custom-lxcs.log` to 0600 (not logrotate: no config; likely created by a manual run under umask 077, the cron line only appends).
3. **Home backup**: 16:05 run on 17 Dec succeeded with the exclusions. Re-check after a few runs with the new exclusions (`/backups`, or `grep ERROR ~/.local/log/rclone-backup.log`). Firefox `permissions.sqlite` and `places.sqlite` (bookmarks, history) and Claude session files can still change mid-upload; they were kept because they are real data.
4. Review real digest messages with the user and tune noise (security-update count).
5. New services: ~~AdGuard~~, ~~Sonarr~~, ~~Radarr~~, ~~Plex~~ (`/plex`, 17 Dec, verified on the LXC; not yet seen in Telegram); then Grok backend (`bin/llm.py`).
