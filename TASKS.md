# TASKS.md — Project State & Continuity Tracker

## Current Focus
Bootstrap: minimal listener that answers one fixed command on the LXC.

## Immediate Next Steps
1. User creates a new bot via BotFather; store token + chat ID in `/etc/homelab-bot/bot.env` on the LXC.
2. Create `/etc/homelab-bot/bot.env` (chmod 600), run `bin/deploy`, send `/status` from Telegram and test a natural-language question end to end.
3. Move the router collector from pc-bot; add scheduled alert timer.

## Active Bugs / Blockers
- Needs a new bot token + chat ID from the user (BotFather).

## Recently Completed
- [2026-12-14] `bin/homelab-bot` listener (allowlist, /status, /services, /<service>, free text via claude -p), `services/librelinkup-monitor.sh`, systemd unit, `bin/deploy`. Tested against a fake Telegram server and on the LXC; deployed to /opt/homelab-bot but NOT started (no token yet).
- [2026-12-14] Initialized project scaffold and repository.
