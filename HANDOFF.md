# HANDOFF.md

## Completed (2026-12-17)
- `/backups` (alias `/backup`): rclone run stats of the PC, jobs `home` and `systeem`: start, duration, result, files, data, 7-day totals. `pc/backup-stats` → `pc/sync-backup-stats-to-lxc` (in `usage-sync.service`, every 15 min) → `/var/lib/homelab-bot/backups/<host>.json` → `services/backups.sh`. Deployed, output checked on the LXC, not yet seen in Telegram.
- The user gave `arjen` read access (ACL) to `/var/log/rclone-system-backup.log`, so the system job has counts too.
- PC home backup: 7 exclusions added to `~/.config/rclone/exclude-list.txt` (Firefox `storage.sqlite`, `AlternateServices.bin`, `weave/`; Claude `terminal-shell-integration/`, `.claude/sessions/`, `.claude/shell-snapshots/`; Trilium `log/`). Old list: `exclude-list.txt.bak-2026-12-17`. Listing diff: exactly 49 files newly skipped. No real backup has run with it yet.

## Current State
- Clean tree on `main`, pushed, deployed. All scheduled digests since 15 Dec ran without errors; their content is not reviewed.
- data2 share was ~97% used on 15 Dec.

## Next Step
1. **Install `pve/backup-stats` on the Proxmox host** (auto mode blocked the write on 17 Dec, needs the user's OK): `scp pve/backup-stats root@192.168.0.59:/usr/local/bin/pve-backup-stats`, chmod 755, add root cron `*/30 * * * * /usr/local/bin/pve-backup-stats /var/log/pve-update-logs/backup-stats.json`, and `chmod 644 /var/log/pve-update-logs/update-custom-lxcs.log`. Script tested via ssh stdin against the real journal; `services/backups.sh` (reads `/mnt/pve-update-logs/backup-stats.json`) and `services/pve-updates.sh` (reports unreadable logs) are updated and tested locally. Backup job = systemd `rclone-proxmox-backup.timer` 09:00 (`rclone sync` to `gdrive:Backups/Proxmox`, INFO log in journal). SSH key login to the host works now (cause was `/` mode on the host, fixed by the user).
2. Find what resets `update-custom-lxcs.log` to 0600 (not logrotate: no config; likely created by a manual run under umask 077, the cron line only appends).
3. **Home backup**: 16:05 run on 17 Dec succeeded with the exclusions. Re-check after a few runs with the new exclusions (`/backups`, or `grep ERROR ~/.local/log/rclone-backup.log`). Firefox `permissions.sqlite` and `places.sqlite` (bookmarks, history) and Claude session files can still change mid-upload; they were kept because they are real data.
4. Review real digest messages with the user and tune noise (security-update count).
5. New services: AdGuard, Sonarr, Radarr, Plex; then PetKit, Grok backend (`bin/llm.py`).
