# HANDOFF.md

## Completed
- Scaffolded project continuity docs and initialized the Git repository.
- Split from pc-bot (renamed from telegram-notify): pc-bot = local PC stats, homelab-bot = always-on LXC bot.

## Current State
- Clean tree on `main`, public repo `DutchProcrastinator/homelab-bot`.
- No code yet. Needs a new BotFather token + chat ID from the user.

## Next Step
- Inspect `librelinkup-monitor` on the LXC and write `services/librelinkup-monitor.sh`; then `bin/homelab-bot` (files: `services/librelinkup-monitor.sh`, `bin/homelab-bot`, `systemd/homelab-bot.service`).
