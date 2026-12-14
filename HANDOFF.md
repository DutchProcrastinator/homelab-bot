# HANDOFF.md

## Completed
- Bot on LXC (`@your_homelab_bot`): Dutch commands (`ALIASES` in `bin/homelab-bot`: /vandaag, /glucose, /claude, /agy, /netwerk, /diensten, /hulp), Claude-routed free text over `services/*.sh`, alerts timer, 5-min conversation memory.
- Daily digest `bin/homelab-digest` + `homelab-digest.timer` (12:00), `/vandaag` on demand. Sections: glucose, weekly Claude/Antigravity usage (only if changed), PC traffic, router top 5, Proxmox (guests down, uptime, kernel, host + top clients traffic).
- Proxmox via read-only API token `homelab-bot@pve!bot` (PVEAuditor) in `bot.env` (PVE_API/PVE_TOKEN). Services `proxmox.sh`, `proxmox-traffic.sh`, `antigravity-usage.sh`.
- `bin/proxmox-collect` + timer (5 min) -> `/var/lib/homelab-bot/proxmox-traffic.db` (per-minute, history starts 2026-12-14).
- pc-bot (separate repo) now runs `vnstat-upload` every 5 min to `/var/lib/homelab-bot/pc/<host>/`; its daily 23:59 Claude summary is disabled.
- `/stand` and `/status` removed (Proxmox/Uptime Kuma cover it). Tested via the handler with Telegram stubbed; no real digest sent yet.

## Current State
- Clean tree on `main`, pushed (pc-bot too). All LXC services/timers active.
- User timers only run while logged in. Antigravity dashboard logs a harmless "IDE brain dir not found" on the LXC.
- Proxmox "gisteren"/7-day average appear once full days of data exist.

## Next Step
- Review the new stats pc-bot uploaded (PC section in `/vandaag`; data in `/var/lib/homelab-bot/pc/fedora/`) and check the first real 12:00 digest.
- Then add per-service stats one at a time: AdGuard, then Sonarr/Radarr, then Plex (each needs an API key in `bot.env`).
- Files: `bin/homelab-digest`, `services/`, `bin/homelab-bot`.
