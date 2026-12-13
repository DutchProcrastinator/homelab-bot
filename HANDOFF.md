# HANDOFF.md

## Completed
- Scaffolded project continuity docs and initialized the Git repository.
- Split from pc-bot (renamed from telegram-notify): pc-bot = local PC stats, homelab-bot = always-on LXC bot.

## Current State
- Clean tree on `main`, public repo `DutchProcrastinator/homelab-bot`.
- Service `homelab-bot` running on the LXC (`@your_homelab_bot`, env in `/etc/homelab-bot/bot.env`). Real Telegram round-trip not yet confirmed by user.

## Next Step
- Confirm `/status` and a free-text question work in Telegram.
- Then: move the router collector from pc-bot, add the scheduled alert timer (files: `bin/`, `systemd/`).
