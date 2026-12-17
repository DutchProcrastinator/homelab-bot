# HANDOFF.md

## Completed (2026-12-17)
- `/backups` (alias `/backup`): rclone run stats of the PC, jobs `home` and `systeem`: start, duration, result, files, data, 7-day totals. `pc/backup-stats` → `pc/sync-backup-stats-to-lxc` (in `usage-sync.service`, every 15 min) → `/var/lib/homelab-bot/backups/<host>.json` → `services/backups.sh`. Deployed, output checked on the LXC, not yet seen in Telegram.
- The user gave `arjen` read access (ACL) to `/var/log/rclone-system-backup.log`, so the system job has counts too.
- PC home backup: 7 exclusions added to `~/.config/rclone/exclude-list.txt` (Firefox `storage.sqlite`, `AlternateServices.bin`, `weave/`; Claude `terminal-shell-integration/`, `.claude/sessions/`, `.claude/shell-snapshots/`; Trilium `log/`). Old list: `exclude-list.txt.bak-2026-12-17`. Listing diff: exactly 49 files newly skipped. No real backup has run with it yet.

## Current State
- Clean tree on `main`, pushed, deployed. All scheduled digests since 15 Dec ran without errors; their content is not reviewed.
- data2 share was ~97% used on 15 Dec.

## Next Step
1. **Proxmox stats in `/backups`.** The host has a daily rclone backup to gdrive as a cronjob (per the user).
   - Blocked on access: `root@192.168.0.59` refuses this PC's key (`Permission denied (publickey,password)`). The user has to run `ssh-copy-id root@192.168.0.59` once. The user allowed logging in on 17 Dec, but the rule is to ask each session: ask again.
   - Then: find the job (`crontab -l`, `/etc/cron*`) and its log. Check that it logs at INFO level and has usable start/end times (cron has no journal unit like the PC jobs). If not, propose a small wrapper or log flags to the user before changing the backup.
   - Write JSON in the format described at the top of `services/backups.sh` (`label: "Proxmox"`). The log parser in `pc/backup-stats` (`add_log`) is reusable. Suggested route: a file in `/var/log/pve-update-logs/` on the host (0644), which the LXC already sees read-only at `/mnt/pve-update-logs`; `services/backups.sh` then has to read that path too. It marks data older than 1 h as "stand van", so refresh the file hourly or relax that for this host.
2. **Same visit:** `/var/log/pve-update-logs/update-custom-lxcs.log` is 0600, so the LXC cannot read it and `/updates` silently omits the LXC apt section. Make it 0644, find out what resets the mode (logrotate or the cron script), and let `services/pve-updates.sh` report an unreadable log.
3. **Check the home backup** after a few runs with the new exclusions (`/backups`, or `grep ERROR ~/.local/log/rclone-backup.log`). Firefox `permissions.sqlite` and `places.sqlite` (bookmarks, history) and Claude session files can still change mid-upload; they were kept because they are real data.
4. Review real digest messages with the user and tune noise (security-update count).
5. New services: AdGuard, Sonarr, Radarr, Plex; then PetKit, Grok backend (`bin/llm.py`).
