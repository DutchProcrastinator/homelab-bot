# homelab-bot

Always-on Telegram bot for a homelab. It runs on a small Linux container (Proxmox LXC), so it keeps working while the desktop is off. Sibling project: [pc-bot](https://github.com/DutchProcrastinator/pc-bot) for stats of the local PC.

## Planned features
- Long-polls Telegram (no inbound port), only answers an allowlisted chat ID.
- Fixed commands (`/status`, `/disk`, ...) answered directly.
- Natural-language requests such as "geef me een samenvatting van librelinkup-monitor", answered in Dutch via `claude -p` with service output as context.
- Plugin-style `services/<name>.sh` scripts that print plain-text stats.
- systemd timer for scheduled alert checks.
- Router per-device traffic collector (moving over from pc-bot).

## Stack
bash, python3 (stdlib), systemd, curl, Claude Code CLI.

## Setup (planned)
1. Create a bot with BotFather; put `BOT_TOKEN` and `CHAT_ID` in `/etc/homelab-bot/bot.env` (chmod 600).
2. Install `bin/homelab-bot` and `systemd/homelab-bot.service` on the host, then `systemctl enable --now homelab-bot`.

## Project docs
`AGENTS.md` (rules), `TASKS.md`, `DECISIONS.md`, `HANDOFF.md`.

License: GPL-3.0-or-later.
