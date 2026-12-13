# HANDOFF.md

## Completed
- Scaffolded project continuity docs and initialized the Git repository.
- Split from pc-bot (renamed from telegram-notify): pc-bot = local PC stats, homelab-bot = always-on LXC bot.

## Current State
- Clean tree on `main`, public repo `DutchProcrastinator/homelab-bot`.
- Service `homelab-bot` running on the LXC (`@your_homelab_bot`, env in `/etc/homelab-bot/bot.env`). `/status` confirmed in Telegram; alert timer (5 min) and router collector also running.

## Next Step
- New services need a `# desc: ...` line (2nd-3rd line of `services/<name>.sh`): Claude routes questions by it.
- User tests a free-text question (no slash) in Telegram, e.g. 'geef me een samenvatting van librelinkup-monitor'.
- Then add more service scripts / a daily digest (files: `services/`, `bin/homelab-bot`).
