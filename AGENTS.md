# AGENTS.md — homelab-bot

Always-on Telegram bot for the homelab. Runs on the Proxmox LXC (`root@192.168.0.42`, "small scripts host") and works while the main PC is off. Stack: bash, python3 (stdlib), systemd, curl, `claude -p`. License: GPL-3.0-or-later.

## Cold start
- Read `HANDOFF.md`, `TASKS.md`, `DECISIONS.md` before exploring or editing.

## State sync
- Verify first: `bash -n bin/* services/*.sh; python3 -m py_compile bin/*.py`.
- Keep `TASKS.md`, `DECISIONS.md`, `README.md`, `HANDOFF.md` current.
- Keep this file under 60 lines.

## Architecture
- `bin/homelab-bot`: long-poll listener (`getUpdates`), answers only the allowlisted chat ID.
- Fixed commands (`/status`, `/disk`, ...) answer directly; free text goes to `claude -p` (Dutch) with service output as context.
- `services/<name>.sh`: one script per service, prints plain-text stats to stdout. Needs `# desc:` (Claude routes by it) and optional `# keywords: a, b` (skips routing) in the first lines.
- `bin/llm.py` `llm()`: tries codex (ChatGPT login), then claude (`claude -p --tools "" --system-prompt <short>`, ~600 tokens vs ~20k), then agy, then grok (Cursor `agent -p --mode ask`, model `grok-4.7-medium`, free plan) as redundancy; first non-empty answer wins, "" if all fail. `LLM_ORDER` overrides. `images=[paths]` adds image input (codex `-i`, claude Read tool limited to those files; agy/grok skipped); used by magazine-index's cover worker. Routing uses `claude,agy` only. Each call is a fresh session. Follow-ups work via an in-RAM history (3 exchanges, expires after 5 min idle).
- Keyword clashes between services matter: a keyword hit skips routing, so keep keywords distinct (e.g. `route`/`file` = commute)
- Commute: `services/commute.sh` + `bin/commute.py` (Google Routes + NDW closures, `GOOGLE_API_KEY`/`HOME_ADDRESS`/`WORK_ADDRESS` in bot.env). `/reistijd` only; the old commute-notifier timers are removed..
- Backups: `pve/backup-stats` runs on the Proxmox host (`/usr/local/bin/pve-backup-stats`, root cron 07:00 and 19:45, like the `unattended-upgrades.log` copy) from the `rclone-proxmox-backup` journal → `/var/log/pve-update-logs/backup-stats.json`, read on the LXC via `/mnt/pve-update-logs` by `services/backups.sh` (`/backups`).
- Library: `services/bibliotheek.sh` + `wathebikthuis.sh` read JSON written hourly by the separate `bibliotheekmb-reserveringen` project (`/opt/bibliotheekmb`). `bib_run` in `bin/homelab-bot` passes whitelisted CLI commands through (`/verleng`, `/zoek`, ...); `/reserveringen` is live (refreshes the cache with `--notify`), state-changing ones refresh the cache in the background.
- Commands: a service declares `# command: x` (default: its name), `# menu: description` and `# alias: a, b` in its header; `menu()` in `bin/homelab-bot` builds `setMyCommands` and `/hulp` from them (no `# menu:` = no menu entry). Built-ins are in `MENU_HEAD/TAIL`. Telegram allows only `[a-z0-9_]`, so `handle()` maps `_` to `-`.
- PetKit: `bin/petkit-collect` (venv, pypetkitapi, 10-min timer) → `/var/lib/homelab-bot/petkit/`; `services/petkit.sh` (`/katvoer`); collector messages Telegram itself on new errors. `PETKIT_USER/PASS` in bot.env.
- Sonarr/Radarr: `bin/arr.py <app>` via `services/sonarr.sh`/`radarr.sh` (`/sonarr`, `/radarr`; `SONARR_URL/KEY`, `RADARR_URL/KEY` in bot.env, X-Api-Key, API v3). Digest section `media_section` (`arr.py <app> --changes <iso>`): imports since the last scheduled digest (`media` in digest state), upgrade = import preceded by an Upgrade file deletion.
- GitHub: `bin/gh.py` via `services/github.sh` (`/github`; `GITHUB_USER` in bot.env, public REST API, optional read-only `GITHUB_TOKEN`; without it 60 req/h per IP; the stargazers list needs a login, so names come from repo events). Evening digest `github_section`, snapshot in digest state `github`. Live messages: `bin/homelab-github` (timer, 5 min, `gh.events`, state `github-events.json`; hourly new releases of starred repos from `releases.atom`, state `github-releases.json`, its `log` feeds the evening digest). `bin/starred.py` via `services/starred.sh`/`releases.sh` (`/starred`, `/releases`, read-only).
- Daily numbers: `bin/stats.py` via `services/stats.sh` (`/stats`; `GITHUB_USER`, `GITHUB_TOKEN` with Administration: read for views/clones, `NEXUS_USER`, `BLUESKY_USER`; Nexus public GraphQL and Bluesky public API, no key or password). Only the evening digest reads GitHub live (slow), cached in `/var/lib/homelab-bot/github-stats.json` for `/stats` and `/digest`. Evening digest `stats_section`, snapshot in digest state `stats`, one line per day in `/var/lib/homelab-bot/stats.jsonl`.
- Plex: `bin/plex.py` via `services/plex.sh` (`/plex`; `PLEX_URL/TOKEN` in bot.env, X-Plex-Token): streams now, library sizes (counts + disk size of movies/series, total, split per owner by path via `PLEX_OWNER1`/`PLEX_OWNER2`/`PLEX_OWNER2_PATH`, names only in bot.env), 7-day watch history (`PLEX_DAYS`). No added-items list (Sonarr/Radarr cover it).
- ASF: `bin/asf.py` via `services/asf.sh` (`/asf`; `ASF_URL/PASSWORD` in bot.env, header `Authentication`; 5 wrong tries = IP block). `bin/asf-collect` (timer, 10 min) keeps farming runs in `/var/lib/homelab-bot/asf/sessions.json`; `--file <log>` backfills (archived logs since 2024 in `asf/archive/`; ASF host = `user@192.168.0.197`, key from the PC only). `/asf-stats` (`bin/asf-stats.py`, no LLM) aggregates the ledger. Wallet: `bin/asf_wallet.py`, asf-collect appends balance+pending to `asf/wallet.jsonl` on change; rise = card-sale income (shown in `/asf`, morning digest `wallet_section`).
- Samsung Health: `services/samsung-health.sh` reads Health Connect sensors (`sensor.sm_s948b_*`) from Home Assistant (`HA_URL`/`HA_TOKEN` in bot.env). Sleep is summed from HA history, as the sensor only holds the latest session and nights can be split. Digest section `health_section`.
- Weather: `bin/weather.py` (place by weekday: Mon-Fri `WORK_PLACE`, else `HOME_PLACE`, `"Name,lat,lon"` in bot.env), scheduled digests `homelab-digest morning` (07:15, agenda today+tomorrow + weather + changes) and `evening` (20:00, important changes only, "Niets nieuws sinds vanochtend." if none; change = line not in previous run's `seen` list).
- `bin/testoutput.py` (`/testoutput`): static made-up sample; update it when the digest or alert layout changes.
- `bin/homelab-alerts` + `systemd/homelab-alerts.timer`: alerts on state change only, incl. failed/stopped/unreadable Proxmox and LXC updaters (`PVE_UPDATES_FAILED=1 services/pve-updates.sh` prints `key<TAB>message`). `bin/deploy` rsyncs to `/opt/homelab-bot` on the LXC.
- Nothing is collected from the PC and the router is not polled (user's decision 2026-12-21, SSD writes). Proxmox traffic has no timer: `homelab-digest` runs `proxmox-collect` first.
- Proxmox host (`192.168.0.59`) is off-limits unless the user gives explicit permission. Its updater logs are readable on the LXC at `/mnt/pve-update-logs` (ro mount) via `services/pve-updates.sh`.

## Coding standards
- Bash with `set -euo pipefail`; quote variables. Python stdlib only.
- Secrets only in `/etc/homelab-bot/bot.env` on the LXC (chmod 600, gitignored locally). Never print or commit the token or chat ID.
- Separate bot token from pc-bot's (only one poller per bot).
- Services (`services/*.sh`) are read-only and never take chat input. Exception by the user's decision: the fixed library commands (`/verleng`, `/reserveer`, `/annuleer`, ... via `bib_run`) may change state; whitelisted subcommands, argv only, never reached via free text/LLM.
- Sanitize anything from chat before it reaches a shell; pass it to `claude -p` as data on stdin.

## Deployment
- Deploy over SSH to `root@192.168.0.42`; look before changing or deleting anything there.
- After changing a unit: `systemctl daemon-reload` on the LXC.

## Git
- Small atomic commits after verified changes; push to `origin main` without asking.
