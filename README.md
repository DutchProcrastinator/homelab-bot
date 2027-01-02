# homelab-bot

Always-on Telegram bot for a homelab. It runs on a small Linux container (Proxmox LXC), so it keeps working while the desktop is off. It collects nothing from the desktop PC.

## Weather
`/weer`, the 07:15 morning digest (agenda, weather today, changes), via Open-Meteo. Place by weekday: Mon-Fri work, weekend home; set `HOME_PLACE` and `WORK_PLACE` in `bot.env` as `"Name,lat,lon"`.

## Planned features
- Long-polls Telegram (no inbound port), only answers an allowlisted chat ID.
- Fixed commands (`/status`, `/disk`, ...) answered directly.
- Natural-language requests such as "geef me een samenvatting van librelinkup-monitor", answered in Dutch with service output as context via `bin/llm.py` (codex, then claude, then agy, then grok as fallback; set `LLM_ORDER` to change). Force one backend with `/vandaag-<…>` and `/vraag-<…> <vraag>` (no fallback).
- Free text is routed by Claude: it first picks the relevant services from their `# desc:` line, then answers from their output.
- Plugin-style `services/<name>.sh` scripts that print plain-text stats.
- `bin/homelab-alerts` + systemd timer (every 5 min): alerts on high disk use, inactive services, failed units and failed or stopped Proxmox/LXC updates, only when the state changes.
- Command menu: each service declares `# command:`, `# menu:` and `# alias:` in its header; the bot registers them with Telegram `setMyCommands` at startup (type `/` for autocomplete) and builds `/hulp` from them.
- Samsung Health (steps, heart rate, sleep, calories): `services/samsung-health.sh` reads the phone's Health Connect sensors from Home Assistant (companion app) via REST. Needs `HA_URL` and `HA_TOKEN` in `bot.env`. Shown in `/vandaag` and the morning digest as "Gezondheid".
- `bin/homelab-digest morning|evening` + timers (07:15: agenda today + tomorrow, weather, then changes in Proxmox/library; 20:00: agenda tomorrow + only important changes, "Niets nieuws sinds vanochtend." if none). `/vandaag` (`--print`) still shows everything: glucose, Proxmox traffic (`proxmox-collect`, run by the digest itself, no timer), Claude/Antigravity weekly usage (only if changed), Proxmox guests down, host updater results (upgrades/failures, from the read-only log mount). Needs `PVE_API` and `PVE_TOKEN` (read-only `PVEAuditor` API token) in `bot.env`.
- `/testoutput`: a fixed, made-up example of the morning and evening digest and the alerts (`bin/testoutput.py`; update it when their layout changes).
- `/backups` (`services/backups.sh`): rclone backup runs of the Proxmox host (`pve/backup-stats`): start, duration, result, files and data transferred, 7-day totals.
- `/bibliotheek`: library reservations from [bibliotheekmb-reserveringen](https://github.com/DutchProcrastinator/bibliotheekmb-reserveringen), which checks hourly and messages on changes itself. `/reserveringen` fetches live and refreshes that cache; after `/annuleer`, `/reserveer`, `/pauzeer`, `/ophaalplek` the cache is refreshed in the background.
- `/verleng`, `/zoek`, `/interesse`, `/verlanglijst`, `/boetes`, `/historie`, `/reserveer`, `/annuleer`, `/pauzeer`, `/ophaalplek`, `/controle` (and `/bib <cmd>`): pass through to the `bibliotheekmb` CLI on the LXC (whitelisted, no `--json/--notify/--quiet`).
- `/wathebikthuis`: library loans at home (days left, renewable, due within a week flagged), from `thuis.json` written hourly by the same project. The digest shows reservations and loans due within a week, each only when changed since the last digest.
- Calendars: `/add-calendar <ics-url> [naam]` links an iCalendar feed (e.g. Proton share link; URL is stored in `/etc/homelab-bot/calendars.json`, chmod 600, and your message is deleted), `/calendars`, `/remove-calendar <naam>`. `/agenda` (or ask in free text) shows the next 7 days; the digest has a today/tomorrow section.

## Stack
bash, python3 (stdlib), systemd, curl, Claude Code CLI.

## Setup
1. Create a bot with BotFather; put `BOT_TOKEN` and `CHAT_ID` in `/etc/homelab-bot/bot.env` (chmod 600).
2. Run `bin/deploy` (rsyncs to `/opt/homelab-bot` on the LXC, installs the unit, starts it once `bot.env` exists).
3. Services go in `services/<name>.sh`; they must be read-only and print plain text.

## Project docs
`AGENTS.md` (rules), `TASKS.md`, `DECISIONS.md`, `HANDOFF.md`.

License: GPL-3.0-or-later.

## GitHub
`/github` shows followers, stars, forks, open issues and pull requests, and the last 7 days of activity (`bin/gh.py`). The evening digest has a 🐙 GitHub section with what changed since the previous evening: followers gained or lost, stars, forks, new or closed issues and pull requests, and comments and reviews by others, also on items you filed elsewhere. Set `GITHUB_USER` in `bot.env`. Every 5 minutes `bin/homelab-github` (`homelab-github.timer`) also sends a message for each new issue or pull request, comment, review and close or merge by others, once each. Starring a repository also subscribes you to its releases: once an hour it reads the release feed of every starred repository and sends one message per repository with something new (releases and bare tags, pre-releases included). The first check of a repository only records what is there; unstarring stops the messages. `/starred` lists the starred repositories, `/releases` fetches the latest release of each right now (🆕 = last 7 days), and the evening digest has a 🚀 Releases section with what was found since the previous evening. It reads public data only. Without a token GitHub allows 60 requests per hour per IP address, which a few `/github` calls use up, so set `GITHUB_TOKEN` (fine-grained read-only token; 5000 per hour; see Daily numbers for the permission).

## Steam Family
**Disabled:** signing in this way made Steam flag the account as accessed by someone else and restrict it. Use at your own risk.

`bin/homelab-steamfamily` (hourly, `homelab-steamfamily.timer`) sends a message when a family member gets a new game. It reads the family shared library, so their profile may be private; games they mark private do not show. Set `STEAM_WATCH="steamid64:Name"` in `bot.env` (comma-separated; empty watches every other member). Sign in once with your own account: install `qrencode`, run `/opt/homelab-bot/bin/homelab-steamfamily login` on the bot host and scan the code with the Steam app. The login is kept in `/var/lib/homelab-bot/steamfamily/login.json` (mode 600) and gives access to your account, so protect that host. `homelab-steamfamily list` shows the newest games per watched member.

## Daily numbers
The evening digest has a 📈 Cijfers section with totals and the difference since the previous evening, also when nothing changed (`bin/stats.py`); `/stats` shows the current totals (GitHub as fetched by the last evening digest, since that takes about a minute; the reply says when), and `stats.jsonl` next to the digest state keeps one line per day.

- GitHub: stars, forks, followers, release downloads, and yesterday's views and clones per repository (UTC day). Downloads and traffic need `GITHUB_TOKEN`; views and clones also need the token permission "Administration: read" on your repositories. Clones include automated ones (CI, mirrors).
- Nexus Mods: downloads and endorsements, in total and per changed mod. Set `NEXUS_USER` (member name or numeric ID) in `bot.env`; no API key needed.
- Bluesky: followers, posts, and likes, reposts (with quotes) and replies on your own posts (newest 3000), plus the posts that changed. Set `BLUESKY_USER` (handle) in `bot.env`; no password needed.

## Sonarr / Radarr
`/sonarr` and `/radarr` show library size, upcoming releases, the download queue, recent imports and health warnings (`bin/arr.py`, API v3). Set `SONARR_URL`/`SONARR_KEY` and `RADARR_URL`/`RADARR_KEY` in `bot.env` (key: Settings → General → Security). The digest has a 🎬 Media section with new and upgraded movies/episodes since the previous digest.

## Plex
`/plex` shows current streams, library sizes and the 7-day watch history per user (`bin/plex.py`). Set `PLEX_URL`/`PLEX_TOKEN` in `bot.env`. Optional: `PLEX_OWNER1`, `PLEX_OWNER2` and `PLEX_OWNER2_PATH` split the storage between two owners (files with that text in their path count for the second). Added items are left to Sonarr/Radarr.

## PetKit
`/katvoer` (alias `/petkit`) shows the feeder state and the last 7 days of feedings. `bin/petkit-collect` polls the unofficial PetKit cloud every 10 minutes (`PETKIT_USER`, `PETKIT_PASS`, optional `PETKIT_REGION`/`PETKIT_TZ` in `bot.env`) and sends a Telegram message on a new error.

`/asf` shows ArchiSteamFarm status (bots, farming progress, wallet) plus the last farming runs; `/asf-stats [days]` gives history (totals, cards/hour, per week, per game) without an LLM. Set `ASF_URL`/`ASF_PASSWORD` (IPCPassword) in `bot.env`. `bin/asf-collect` (10-minute timer) turns the ASF log into `/var/lib/homelab-bot/asf/sessions.json`; `asf-collect --file <log>` imports an archived log. It also logs the Steam wallet (balance + pending) to `wallet.jsonl` on every change; since all wallet money comes from card sales, `/asf` shows the income today / 7 days / this month / this year, and the morning digest shows what was added since the previous morning (only when something was).


