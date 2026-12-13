# HANDOFF.md

## Completed
- Scaffolded project continuity docs and initialized the Git repository.
- Split from pc-bot (renamed from telegram-notify): pc-bot = local PC stats, homelab-bot = always-on LXC bot.

## Current State
- Clean tree on `main`, public repo `DutchProcrastinator/homelab-bot`.
- Code written and deployed to `/opt/homelab-bot` on the LXC, service installed but not started: needs `/etc/homelab-bot/bot.env` (BOT_TOKEN, CHAT_ID).

## Next Step
- User creates a bot with BotFather and gets their chat ID; create `/etc/homelab-bot/bot.env` (chmod 600) on the LXC, run `bin/deploy`, test `/status` and a free-text question.
- Then: move the router collector from pc-bot, add the scheduled alert timer (files: `bin/`, `systemd/`).
