# homelab-bot

Always-on Telegram bot for a homelab. It runs on a small Linux container (Proxmox LXC), so it keeps working while the desktop is off. Sibling project: [pc-bot](https://github.com/DutchProcrastinator/pc-bot) for stats of the local PC.

## Weather
`/weer`, the 07:15 morning digest (agenda, weather today, changes), via Open-Meteo. Place: PC on = Home, PC off = Work; tomorrow by weekday.

## Planned features
- Long-polls Telegram (no inbound port), only answers an allowlisted chat ID.
- Fixed commands (`/status`, `/disk`, ...) answered directly.
- Natural-language requests such as "geef me een samenvatting van librelinkup-monitor", answered in Dutch with service output as context via `bin/llm.py` (codex, then claude, then agy, then grok as fallback; set `LLM_ORDER` to change). Force one backend with `/pc-ai-<codex|claude|agy|grok>`, `/vandaag-<…>` and `/vraag-<…> <vraag>` (no fallback).
- Free text is routed by Claude: it first picks the relevant services from their `# desc:` line, then answers from their output.
- Plugin-style `services/<name>.sh` scripts that print plain-text stats.
- `bin/homelab-alerts` + systemd timer (every 5 min): alerts on high disk use, inactive services, failed units and a stalled router collector, only when the state changes.
- Command menu: each service declares `# command:`, `# menu:` and `# alias:` in its header; the bot registers them with Telegram `setMyCommands` at startup (type `/` for autocomplete) and builds `/hulp` from them.
- Samsung Health (steps, heart rate, sleep, calories): `services/samsung-health.sh` reads the phone's Health Connect sensors from Home Assistant (companion app) via REST. Needs `HA_URL` and `HA_TOKEN` in `bot.env`. Shown in `/vandaag` and the morning digest as "Gezondheid".
- `bin/homelab-digest morning|evening` + timers (07:15: agenda today + tomorrow, weather, then changes in PC/Proxmox/library; 20:00: agenda tomorrow + only important changes, "Niets nieuws sinds vanochtend." if none). `/vandaag` (`--print`) still shows everything: glucose, PC traffic from pc-bot, router top devices, Proxmox traffic (own collector, `proxmox-collect`), Claude/Antigravity weekly usage (only if changed), Proxmox guests down, host updater results (upgrades/failures, from the read-only log mount). Needs `PVE_API` and `PVE_TOKEN` (read-only `PVEAuditor` API token) in `bot.env`.
- `bin/pc-collect` + timer (5 min): history of PC stats from pc-bot's `stats.json`; the digest PC section adds notable changes (SMART, high CPU/GPU, backup, updates, git).
- `/backups` (`services/backups.sh`): rclone backup runs per host and job: start, duration, result, files and data transferred, 7-day totals. Collected on the PC by `pc/backup-stats`, sent every 15 min by `pc/sync-backup-stats-to-lxc`.
- `/bibliotheek`: library reservations from [bibliotheekmb-reserveringen](https://github.com/DutchProcrastinator/bibliotheekmb-reserveringen), which checks hourly and messages on changes itself. `/reserveringen` fetches live and refreshes that cache; after `/annuleer`, `/reserveer`, `/pauzeer`, `/ophaalplek` the cache is refreshed in the background.
- `/verleng`, `/zoek`, `/interesse`, `/verlanglijst`, `/boetes`, `/historie`, `/reserveer`, `/annuleer`, `/pauzeer`, `/ophaalplek`, `/controle` (and `/bib <cmd>`): pass through to the `bibliotheekmb` CLI on the LXC (whitelisted, no `--json/--notify/--quiet`).
- `/wathebikthuis`: library loans at home (days left, renewable, due within a week flagged), from `thuis.json` written hourly by the same project. The digest shows reservations and loans due within a week, each only when changed since the last digest.
- `/stats-pc` (also `/pc`, `/pc_stats`): full live PC stats from `services/stats-pc.sh`, no Claude involved.
- Calendars: `/add-calendar <ics-url> [naam]` links an iCalendar feed (e.g. Proton share link; URL is stored in `/etc/homelab-bot/calendars.json`, chmod 600, and your message is deleted), `/calendars`, `/remove-calendar <naam>`. `/agenda` (or ask in free text) shows the next 7 days; the digest has a today/tomorrow section.
- `/pc-ai` (also `/pc_ai`): Claude summary of the current PC stats on demand (`homelab-digest --pc-ai`).
- Router per-device traffic collector (`bin/router-traffic-*`, polls the TP-Link router every 5 min; env in `/etc/homelab-bot/router.env`; needs `python3 -m venv /opt/homelab-bot/venv && /opt/homelab-bot/venv/bin/pip install tplinkrouterc6u` once).

## Stack
bash, python3 (stdlib), systemd, curl, Claude Code CLI.

## Setup
1. Create a bot with BotFather; put `BOT_TOKEN` and `CHAT_ID` in `/etc/homelab-bot/bot.env` (chmod 600).
2. Run `bin/deploy` (rsyncs to `/opt/homelab-bot` on the LXC, installs the unit, starts it once `bot.env` exists).
3. Services go in `services/<name>.sh`; they must be read-only and print plain text.

## Project docs
`AGENTS.md` (rules), `TASKS.md`, `DECISIONS.md`, `HANDOFF.md`.

License: GPL-3.0-or-later.

## Sonarr / Radarr
`/sonarr` and `/radarr` show library size, upcoming releases, the download queue, recent imports and health warnings (`bin/arr.py`, API v3). Set `SONARR_URL`/`SONARR_KEY` and `RADARR_URL`/`RADARR_KEY` in `bot.env` (key: Settings → General → Security). The digest has a 🎬 Media section with new and upgraded movies/episodes since the previous digest.

## Plex
`/plex` shows current streams, library sizes and the 7-day watch history per user (`bin/plex.py`). Set `PLEX_URL`/`PLEX_TOKEN` in `bot.env`. Added items are left to Sonarr/Radarr.

## PetKit
`/katvoer` (alias `/petkit`) shows the feeder state and the last 7 days of feedings. `bin/petkit-collect` polls the unofficial PetKit cloud every 10 minutes (`PETKIT_USER`, `PETKIT_PASS`, optional `PETKIT_REGION`/`PETKIT_TZ` in `bot.env`) and sends a Telegram message on a new error.

`/asf` shows ArchiSteamFarm status (bots, farming progress, wallet) plus the last farming runs; `/asf-stats [days]` gives history (totals, cards/hour, per week, per game) without an LLM. Set `ASF_URL`/`ASF_PASSWORD` (IPCPassword) in `bot.env`. `bin/asf-collect` (10-minute timer) turns the ASF log into `/var/lib/homelab-bot/asf/sessions.json`; `asf-collect --file <log>` imports an archived log. It also logs the Steam wallet (balance + pending) to `wallet.jsonl` on every change; since all wallet money comes from card sales, `/asf` shows the income today / 7 days / this month / this year, and the morning digest shows what was added since the previous morning (only when something was).

## Games
`/steam` shows only the real Steam play time (all devices, ASF idle subtracted): today, last 7 and 14 days, ASF idle in those 14 days, and the most played games ever (upper bound).

`/games` shows real Steam play time on all devices (Steam's account playtime minus the ASF card-farming idle time, last 14 days and, from the sync history, today / 7 days), play sessions on this PC today / last 7 days / last 30 days, what is running now and the Playnite library (status, installed size, new games, status changes). On the PC, `pc/sync-games-to-lxc` (run by `usage-sync.service` every 15 min) reads the Playnite library from its Wine prefix (`pc/playnite_snapshot.py`, stdlib LiteDB reader) and the local Steam sessions from `~/.local/share/Steam/logs/gameprocess_log*.txt`, plus Steam's account playtime per app (`localconfig.vdf`), and keeps the history in `/var/lib/homelab-bot/games/` on the LXC. Playnite's own play time is not used: under Wine it only sees the launch. ASF idling is subtracted using the per-game idle intervals `bin/asf-collect` logs; they match Steam within ~10 minutes for most games. Lifetime totals are an upper bound, because ASF idle time before 09-2024 and from 11-2024 to 10-2026 is unknown.
