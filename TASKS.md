# TASKS.md — Project State & Continuity Tracker

## Current Focus
Bootstrap: minimal listener that answers one fixed command on the LXC.

## Immediate Next Steps
1. User tests `/status` and a free-text question in Telegram (`@your_homelab_bot`).
3. Add scheduled alert timer (service down, disk full, collector stalled) that messages via the bot token.

## Active Bugs / Blockers
- None.

## Recently Completed
- [2026-12-14] Router collector moved here (`bin/router-traffic-*`, `systemd/router-traffic-collect.service`, `services/router-traffic.sh`), running from /opt/homelab-bot with its own venv; DB kept at /root/.local/share/router-traffic.
- [2026-12-14] Bot `@your_homelab_bot` configured (`/etc/homelab-bot/bot.env` on the LXC), service `homelab-bot` enabled and running.
- [2026-12-14] `bin/homelab-bot` listener (allowlist, /status, /services, /<service>, free text via claude -p), `services/librelinkup-monitor.sh`, systemd unit, `bin/deploy`. Tested against a fake Telegram server and on the LXC; deployed to /opt/homelab-bot but NOT started (no token yet).
- [2026-12-14] Initialized project scaffold and repository.
