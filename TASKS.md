# TASKS.md — Project State & Continuity Tracker

## Current Focus
Bootstrap: minimal listener that answers one fixed command on the LXC.

## Immediate Next Steps
1. Inspect `librelinkup-monitor` on the LXC (service, data location) and write `services/librelinkup-monitor.sh`.
2. User creates a new bot via BotFather; store token + chat ID in `/etc/homelab-bot/bot.env` on the LXC.
3. Write `bin/homelab-bot` (python3 stdlib long-poll, chat-ID allowlist, `/status`, `/help`) and `systemd/homelab-bot.service`.
4. Add natural-language handling: route free text to `claude -p` with service output as context (Dutch).
5. Move the router collector from pc-bot; add scheduled alert timer.

## Active Bugs / Blockers
- Needs a new bot token from the user (BotFather).

## Recently Completed
- [2026-12-14] Initialized project scaffold and repository.
