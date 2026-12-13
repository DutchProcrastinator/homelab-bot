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
- Idea A (speed/cost): each `claude -p` call carries ~20k cached tokens. Test tools disabled + short system prompt on the LXC, then update `claude()` in `bin/homelab-bot`.
- Idea B: add `services/homelab-bot-usage.sh` summing token counts from `/root/.claude/projects/-opt-homelab-bot/*.jsonl` on the LXC (the usage tracker can't isolate the bot).
- Also: more keywords (e.g. `downloadt`), more services (uptime-kuma, qbittorrent, commute-notifier), daily digest.
