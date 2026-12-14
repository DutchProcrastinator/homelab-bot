# HANDOFF.md

## Completed
- Host updater logs: ro bind mount `/mnt/pve-update-logs` on LXC 111 (host cron redirects + hourly cp into `/var/log/pve-update-logs`), `services/pve-updates.sh`, digest "Updates" section (only on upgrades/failures, last 26h). Tested with real and fake logs. Rotation: `/etc/logrotate.d/pve-update-logs` on the host (monthly, 6 kept, copytruncate; the unattended-upgrades copy is excluded since it is overwritten hourly).
- Per-backend commands: `/pc-ai-codex|claude|agy`, `/vandaag-…`, `/vraag-… <vraag>` (forced backend, no fallback). Tested on the LXC via `handle()`, not Telegram.
- LLM backends: `bin/llm.py` tries codex, then claude, then agy (`LLM_ORDER`); used by `/pc-ai`, journal judgment, free-text answers; routing stays on `claude,agy`. Benchmarked first, tightened prompts. Codex installed + logged in on the LXC (`~/.local/bin`, not on PATH; found via the module).
- PC data from pc-bot (`stats.json` schema 2, SMB + cloud blocks): `bin/pc-collect` + timer (history in `pc-history.db`), digest PC section (SMART increases vs previous digest, 24h CPU/GPU, backup, share/cloud space, updates, git, journal errors judged by Claude), `services/stats-pc.sh` (`/stats-pc`, totals per section), `/pc-ai` (`homelab-digest --pc-ai`).
- Manual digest (`/vandaag`) summarizes PC stats via `claude -p` (static bullets as fallback); scheduled 12:00 digest stays static. "AI Verbruik" now has the 5-hour limit with reset time and remaining %.
- Alerts: SMART failed, failed units, backup, share <50 GiB/2%, mount or cloud drive unhealthy.
- Proxmox: `proxmox.sh` lists pending updates; host got unattended-upgrades (no auto reboot) with the user's permission.

## Current State
- Clean tree on `main`, pushed; all deployed to the LXC. Tested via scripts on the LXC, not through Telegram.
- First real 12:00 digest not yet seen; SMART comparison only sets a baseline on the first digest.
- data2 share is at 2.9% free (digest only, above alert threshold). sdb was busy from a Google Drive upload.
- Antigravity dashboard logs a harmless "IDE brain dir not found" on the LXC.

## Next Step
- Check the first real 12:00 digest and `/pc-ai`, `/stats-pc` in Telegram.
- Then per-service stats one at a time: AdGuard, Sonarr/Radarr, Plex (API keys in `bot.env`).
- Files: `bin/homelab-digest`, `services/`, `bin/homelab-bot`.
