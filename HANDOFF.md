# HANDOFF.md

## Completed (2026-12-21)
- After the SSD-write cleanup: LXC bot, alerts, digests, ASF, PetKit, library timers, token keepalives and logrotate re-enabled. PC and router collection removed; `proxmox-collect` runs from the digest. Deployed and checked with dry runs.
- `fedora.json` backup stats on the LXC renamed to `.off`.

## Completed (2026-12-23)
- Update-failure alerts added and deployed; host crontab `PATH` fixed (user's explicit permission).
- CVE-2026-123007 (NGINX) and CVE-2026-98432 (kernel) checked: Nginx Proxy Manager runs OpenResty 1.31.9.1 (fixed), host kernel is patched.

## Current State
- LXC 111 (this bot) has no `onboot: 1` on the Proxmox host, so it must be started by hand after a host reboot (`pct start 111`).
- Host rebooted 2026-12-23 into 7.0.14-36; all 28 guests back. Open: LXC 205 (audiobookshelf) apt refuses the renamed repository (`apt-get update --allow-releaseinfo-change`); LXC 101 has apache2/wsdd/networkd/logind failing with NAMESPACE errors since at least 2026-12-20 (SMB works).
- LXC: `librelinkup-importer.timer` disabled 2026-12-23 at the user's request, until further notice (`/glucose` shows old data; not a fault). Resume: `systemctl enable --now librelinkup-importer.timer`.
- No known failures. The missed morning digest ran on enable and failed once (connection reset on send); not resent.
- `llm: codex gave no answer` seen once in a digest dry run (fallback worked).
- Proxmox host cron lines (backup stats, unattended-upgrades copy) restored, 07:00 and 19:45 (crontab backup `/root/crontab.bak-2026-12-21`).
- PC: `pc-stats-root.timer` (system) needs `sudo systemctl disable --now pc-stats-root.timer` by the user.

## Next Step
Check the 20:00 digest; then SABnzbd / Overseerr / Wallos (see TASKS.md).
