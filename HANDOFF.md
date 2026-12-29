# HANDOFF.md

## Completed (2026-12-21)
- After the SSD-write cleanup: LXC bot, alerts, digests, ASF, PetKit, library timers, token keepalives and logrotate re-enabled. PC and router collection removed; `proxmox-collect` runs from the digest. Deployed and checked with dry runs.
- `fedora.json` backup stats on the LXC renamed to `.off`.

## Completed (2026-12-23)
- Update-failure alerts added and deployed; host crontab `PATH` fixed (user's explicit permission).
- CVE-2026-123007 (NGINX) and CVE-2026-98432 (kernel) checked: Nginx Proxy Manager runs OpenResty 1.31.9.1 (fixed), host kernel is patched.

## Completed (2026-12-24)
- Updater logs readable again; host crontab writes them through a pipe (user's explicit permission). Not yet seen in a real run: after 09:00 on 2026-12-25 `/updates` should show no "niet leesbaar" lines.
- LXC 302 (Seerr) set to 4 cores by the user: the weekly app updater skipped it as under-provisioned (needs 4 CPU / 4096 MB). Seerr is on 3.5.2 (latest). `/updates` and the alert keep showing SKIPPED until the next app-update run; check CT 302 is OK then.

## Completed (2026-12-27)
- Alert "Unit logrotate.service is mislukt" on the LXC: `rsyslog` has been disabled there since 2026-12-20 (SSD-write cleanup; journald keeps the logs), so the postrotate HUP failed on the first weekly rotation after it. The leftover logs were rotated and are now empty (`notifempty` skips them); the rerun succeeded, no config changed.

## Completed (2026-12-29)
- GitHub section in the evening digest and `/github` added. Deployed by copying the changed files (no `rsync --delete`); `GITHUB_USER` added to bot.env.

## Current State
- LXC 111 (this bot) starts at boot (`onboot: 1`, set by the user 2026-12-23).
- Host rebooted 2026-12-23 into 7.0.14-36; all 28 guests back. LXC 205 (audiobookshelf) accepted the renamed repository and went 2.39.0 -> 3.0.1. Open: LXC 101 has apache2/wsdd/networkd/logind failing with NAMESPACE errors since at least 2026-12-20 (SMB works).
- LXC: `librelinkup-importer.timer` disabled 2026-12-23 at the user's request, until further notice (`/glucose` shows old data; not a fault). Resume: `systemctl enable --now librelinkup-importer.timer`.
- No known failures. The missed morning digest ran on enable and failed once (connection reset on send); not resent.
- `llm: codex gave no answer` seen once in a digest dry run (fallback worked).
- Proxmox host cron lines (backup stats, unattended-upgrades copy) restored, 07:00 and 19:45 (crontab backup `/root/crontab.bak-2026-12-21`).
- PC: `pc-stats-root.timer` (system) needs `sudo systemctl disable --now pc-stats-root.timer` by the user.

## Next Step
Check the 20:00 digest; then SABnzbd / Overseerr / Wallos (see TASKS.md).
