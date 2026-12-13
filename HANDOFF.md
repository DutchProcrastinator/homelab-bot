# HANDOFF.md

## Completed
- Scaffolded project continuity docs and initialized the Git repository.
- Split from pc-bot (renamed from telegram-notify): pc-bot = local PC stats, homelab-bot = always-on LXC bot.

## Current State
- Clean tree on `main`, public repo `DutchProcrastinator/homelab-bot`.
- Service `homelab-bot` running on the LXC (`@your_homelab_bot`, env in `/etc/homelab-bot/bot.env`). `/status` confirmed in Telegram; alert timer (5 min) and router collector also running.

## Next Step
- New services need a `# desc: ...` line plus an optional `# keywords: a, b` line (fast path, no routing call) in the first lines of `services/<name>.sh`.
- User tests a free-text question (no slash) in Telegram, e.g. 'geef me een samenvatting van librelinkup-monitor'.
- Then add more service scripts / a daily digest (files: `services/`, `bin/homelab-bot`).
- Idea A (speed/cost): each `claude -p` call carries ~20k cached tokens (Claude Code's built-in prompt and tools). Test `claude -p` with tools disabled and a short system prompt on the LXC, then apply to `claude()` in `bin/homelab-bot` if answers stay good.
- Idea B (usage): the usage tracker only sees account-wide 5h/weekly %, so it can't isolate the bot. Per-call token counts are in `/root/.claude/projects/-opt-homelab-bot/*.jsonl` on the LXC; add a `services/homelab-bot-usage.sh` (with `# desc:`/`# keywords:`) that sums them via `transcript_stats.py` logic.
- Possible: add keywords like `downloadt` to `services/router-traffic.sh`; more services (uptime-kuma, qbittorrent, commute-notifier, antigravity usage); daily digest.
