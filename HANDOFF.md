# HANDOFF.md

## Completed
- Project scaffolded; split from pc-bot (renamed from telegram-notify). Public repo `DutchProcrastinator/homelab-bot`.
- `bin/homelab-bot` (Telegram long-poll listener, chat-ID allowlist, `/status`, `/services`, `/<service>`) running on the LXC as `@your_homelab_bot`.
- Free text routed by Claude (keyword fast path, else a routing call) over `services/{librelinkup-monitor,claude-usage,router-traffic}.sh`; typing indicator.
- `bin/homelab-alerts` + 5-min timer (disk, services, failed units, router stall; 2 consecutive failures to alert).
- Router collector moved here from pc-bot; deployed with `bin/deploy` to `/opt/homelab-bot`.

## Current State
- Clean tree on `main`, pushed. All services active on the LXC (`root@192.168.0.42`); env in `/etc/homelab-bot/{bot,router}.env`.
- User confirmed `/status` and free-text answers work ("basic and a bit slow").
- Bot token was shared in chat; consider `/revoke` in BotFather and update `bot.env`.

## Next Step
- Done this session: Idea A (lean claude calls) and Idea B (`services/homelab-bot-usage.sh`), both deployed.
- Conversation memory: last 3 Q/A pairs (+ picked services) kept in RAM, dropped after 5 min idle (matches the cache TTL). Lost on restart.
- Commute: `services/commute-notifier.sh` runs `/opt/commute-notifier/commute.py <dir> --print` live (both directions, alternatives, closures). Needs HOME_ADDRESS/WORK_ADDRESS in `/opt/commute-notifier/commute.env` on the LXC (added). Router keyword `verkeer` renamed `netwerkverkeer` to avoid clash.
- PC usage sync: `pc/sync-usage-to-lxc` + user timer `usage-sync.timer` (every 15 min, installed in ~/.config/systemd/user) copy this PC token stats to the LXC `machines/<hostname>/` folders; the Claude/AGY dashboards show a panel per machine.
- Remaining: daily digest; more services if new things get installed on the LXC (uptime-kuma, qbittorrent are not there).
