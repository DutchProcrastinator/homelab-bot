# HANDOFF.md

## Completed
- Bot on LXC (`@your_homelab_bot`): commands, keyword/Claude-routed free text over `services/*.sh`, alerts timer, router collector.
- Lean Claude calls (`--tools "" --system-prompt`): ~20k -> ~600 tokens/call, ~3 s answers (`bin/homelab-bot`).
- 5-min conversation memory for follow-ups (3 exchanges, RAM only, lost on restart).
- New services: `homelab-bot-usage.sh` (bot token use), `commute-notifier.sh` (LIVE route/traffic/closures both ways via `commute.py --print`; needs HOME_ADDRESS/WORK_ADDRESS in `/opt/commute-notifier/commute.env`, added).
- Keyword clashes fixed (`tokens` -> bot usage, `verkeer` -> `netwerkverkeer` for router).
- `commute-notifier` repo: `--print` + alternative routes. Both usage trackers: per-machine token panels (`machines/<name>/` dirs on the LXC).
- `pc/sync-usage-to-lxc` + `usage-sync.timer` (user timer, 15 min) copy this PC's token stats to the LXC.
- Tested via the real handler with Telegram stubbed, not through Telegram itself.

- Daily digest: `bin/homelab-digest` + timer (12:00), `/vandaag` on demand. Sections: glucose, usage (only if changed), PC traffic (uploaded every 5 min by pc-bot `vnstat-upload` to `/var/lib/homelab-bot/pc/<host>/`), router top 5, Proxmox (guests down, uptime, kernel, host+client traffic from the `proxmox-collect` DB via `proxmox-traffic.sh`). `/stand`+`/status` removed (Proxmox/Kuma cover it).
- Proxmox: read-only API token `homelab-bot@pve!bot` (PVEAuditor, privsep 0) in `bot.env` as PVE_API/PVE_TOKEN. Uptime Kuma handles long-down alerts; no Proxmox alerts in `homelab-alerts`.

## Current State
- Clean tree on `main`, pushed. All LXC services active.
- User timer only runs while logged in. Antigravity dashboard logs a harmless "IDE brain dir not found" on the LXC.

## Next Step
- Watch the first real digest (12:00). Ideas to add: router traffic of the day, disk/service health line.
- More services only if new things get installed on the LXC (uptime-kuma, qbittorrent are not there).
- Files: `bin/homelab-bot`, `services/`, `bin/homelab-alerts`.
