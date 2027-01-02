# TASKS.md — Project State & Continuity Tracker

## Current Focus
Verify the deployed features in Telegram and reduce digest noise.

## Immediate Next Steps
1. New read-only services (research done 2026-12-17, user chose the easy ones + Wallos):
   - SABnzbd (LXC 200, `192.168.0.65:7777`, `/api?mode=queue|history&output=json&apikey=`; `SABNZBD_URL/KEY`).
   - Overseerr 3.5.2 (LXC 302, `192.168.0.179:5055`, `X-Api-Key`, `/api/v1/request/count`, `/api/v1/request`; `OVERSEERR_URL/KEY`); pending/failed requests also fit the digest Media section.
   - ASF (LXC 501, `192.168.0.197:1242`, `/Api/ASF`, `/Api/Bot/*`, header `Authentication: <IPCPassword>`; 5 wrong tries = temporary IP block; `ASF_URL/PASSWORD`).
   - Wallos (LXC 104, `192.168.0.234:80`): API unverified (maybe `api/subscriptions/get_subscriptions.php` + API key from the profile page); check on the instance first.
   - Needs the keys from the user in `/etc/homelab-bot/bot.env`.
3. Later (not chosen yet): Zigbee2MQTT via HA (bridge state, `unavailable` devices, new-device diff, battery; only 1 device paired; check that Z2M availability is on); WireGuard (LXC 112, only SSH open, needs a read-only SSH key or a collector in the LXC, so the user must OK it).
4. User reviews real digest messages; next noise candidate is the "USB audio" journal line in `bin/homelab-digest`.
5. PetKit error states untested.
6. Watch data2 share (~97% used, 105 GiB free).
7. Ideas: uptime-kuma and qbittorrent services, alert on LibreLink glucose data gaps.

## Active Bugs / Blockers
- None.

## Recently Completed
- [2027-01-02] Release messages for starred repos: `bin/homelab-github`, hourly, from `releases.atom`; `/starred`, `/releases` and an evening digest section.
- [2027-01-01] GitHub messages: `bin/homelab-github` sends new issues/PRs, comments, reviews and closes by others every 5 minutes. Tested with a fake API and a dry run on the LXC; no real message seen yet.
- [2027-01-01] Daily numbers: `/stats` and a 📈 Cijfers section in the evening digest (GitHub totals, release downloads, views/clones; Nexus Mods downloads/endorsements; Bluesky followers, likes, reposts, replies).
- [2026-12-31] `/testoutput`: made-up example of the morning/evening digest and alerts (`bin/testoutput.py`).
- [2026-12-29] GitHub activity: `/github` and a section in the evening digest (followers, stars, forks, issues, PRs, comments/reviews by others).
- [2026-12-24] Unreadable updater logs fixed on the host: both cron lines now write through `| cat >>` plus `chmod 644` (see DECISIONS.md; backup `/root/crontab.bak-2026-12-24`).
- [2026-12-23] Failed updates now alert: both LXC updaters failed from 15 to 23 December (`pct: not found`, no `PATH` in the host crontab) while `/updates` showed the last successful result as OK. Parser looks at the latest run; `homelab-alerts` reports failed, stopped, missing or unreadable updaters. Host crontab got a `PATH` line (backup `/root/crontab.bak-2026-12-23`).
- [2026-12-21] LXC re-enabled (bot, alerts, digests, ASF, PetKit, library, keepalives, logrotate); PC and router collection removed; Proxmox collected by the digest.
- [2026-12-20] Morning digest agenda shows today + tomorrow ("Vandaag: geen afspraken" when today is empty); no longer claims tomorrow is empty after checking only today.
- [2026-12-18] `/steam` (`services/steam.sh` → `bin/games.py steam`): real Steam playtime today/7/14 days, ASF idle in 14 days, most played ever. `/games` logic moved to `bin/games.py`; keyword `steam` moved from `/asf` to `/steam`.
- [2026-12-18] Real Steam playtime in `/games`: Steam account playtime (synced from `localconfig.vdf`, deltas per sync) minus ASF idle. `bin/asf-collect` now logs exact per-game idle intervals (`idle`, incl. the Complex/FarmMultiple phase the old `per_game` missed); ledger re-imported from all archived logs (backup `sessions.json.bak-2026-12-18-idle`). Checked: 122 of 186 idled games within ±10 min of Steam.
- [2026-12-18] Heronite replaced by Playnite (Wine): `pc/playnite_snapshot.py` + `pc/sync-games-to-lxc` (in `usage-sync.service`), `services/games.sh` (`/games`): Steam session playtime today/7/30 days (history from 2026-12-06), running now, Playnite library (status, installed size, new, status changes). Titles of uninstalled apps from the public Steam store API, cached in `games/names.json`. Digest no longer shows a "Heronite: geen netwerkdata" line (`pc_dirs()`). Old Heronite ledgers left in `/var/lib/homelab-bot/pc/heronite/` on the LXC.
- [2026-12-18] ASF log backfill: 10 archived 2026 logs (14 Oct–13 Dec) + 11 logs of an older 2024 install (25 Sep–11 Nov 2024) fetched via `user@192.168.0.197` (key-based SSH from the PC; files in its home dir and `~/ASF/logs/`), kept on the LXC in `/var/lib/homelab-bot/asf/archive/`, imported oldest first: ledger 6 → 70 runs, 581 cards, 741 h (backup `sessions.json.bak-2026-12-18`). `/asf-stats` per-day average now over active farming days (the 2024–2026 gap skewed it).
- [2026-12-18] Steam wallet tracking: `bin/asf_wallet.py`, `asf-collect` logs balance + pending to `/var/lib/homelab-bot/asf/wallet.jsonl` on change; `/asf` shows card-sale income (today, 7 days, month, year, total; spending separate); morning digest 💰 Steam line when money was added since the previous morning. History starts 2026-12-18 (no wallet data in ASF logs). Verified on the LXC; a real income line not yet seen.
- [2026-12-17] `/asf-stats` (`bin/asf-stats.py` + `services/asf-stats.sh`, optional days arg): totals, avg per run, cards/hour, longest run, interruptions, per week, per game; pure Python on the ledger. Collector tested on a 97 MB log (<2 s).
- [2026-12-17] `/asf` (`bin/asf.py` + `services/asf.sh`): ASF version/update, uptime, per-bot farming state, games left, wallet. `ASF_URL/PASSWORD` in bot.env (password read once from LXC 501 ASF.json with the user's permission). Verified on the real API from the LXC. Logs go back to 2026-10-25 (10 archived files on LXC 501 in `/home/asf/ArchiSteamFarm/logs/`, 2.4 MB; one per ASF restart).
- [2026-12-17] `bin/asf-collect` + `asf-collect.timer` (10 min): parses ASF's current log (`/Api/NLog/File`) into `/var/lib/homelab-bot/asf/sessions.json` (farming runs: start, end, games, cards, interruptions, names); `/asf` shows totals + last 5 runs. Backfill of archived logs open: `asf-collect --file <log>` per file once they are copied to the LXC (needs host/SSH access to LXC 501; SSH from the PC/LXC to 192.168.0.197 fails host-key verification).
- [2026-12-17] `/plex` (`bin/plex.py` + `services/plex.sh`): streams now, library sizes, 7-day watch history per user. Verified on the real API from the LXC (no streams active at the time).
- [2026-12-17] Digest: 🎬 Media section (new + upgraded movies/episodes from Radarr/Sonarr since the previous scheduled digest; manual /digest shows 24h). Tested on the LXC with older windows (real history); a live run with fresh imports not yet seen.
- [2026-12-17] `/sonarr` and `/radarr` (`bin/arr.py` + thin services): library, upcoming (7/30 days), queue, recent imports, health (AllowedHosts warning ignored). Verified on the real APIs from the LXC.
- [2026-12-17] `services/adguard.sh` (`/adguard`): AdGuard Home stats via REST at 192.168.0.35. Verified on the real API.
- [2026-12-17] PetKit: `bin/petkit-collect` (pypetkitapi in the LXC venv, timer 10 min) writes `/var/lib/homelab-bot/petkit/{latest.json,events.jsonl}`; `/katvoer` (alias `/petkit`) shows state + 7-day log; new/cleared errors are sent to Telegram immediately by the collector. Live with the real account; error states untested.
- [2026-12-17] `/backups`: rclone run stats of the PC (home + system job). Home backup exclusions added. Open (see `HANDOFF.md`): Proxmox rclone stats (PC's SSH key not accepted by the host yet).
- [2026-12-15] Plugin-style services: `# command:`/`# menu:`/`# alias:` headers generate the Telegram menu, `/hulp` and aliases. Commute imported (`services/commute.sh`, `bin/commute.py`); commute-notifier timers on the LXC removed (`/opt/commute-notifier` and the `commute-notifier` project left in place, now unused).
- [2026-12-15] Telegram command menu: `MENU` in `bin/homelab-bot` is registered with `setMyCommands` at startup and also generates `/hulp`. Underscore forms (`/pc_ai`, `/add_calendar`) map to hyphens. New aliases `/gezondheid`, `/stappen`, `/slaap`, `/hartslag`, `/reistijd`, `/botgebruik`, `/updates`. New command: add it to `MENU`.
- [2026-12-15] Samsung Health: `services/samsung-health.sh` reads HA REST (`HA_URL`, `HA_TOKEN` in bot.env); Gezondheid section in manual and morning digest. Steps and calories verified; heart rate and sleep not yet seen.
- [2026-12-15] Heronite history collection: `pc/sync-heronite-to-lxc` (run by `usage-sync.service` via ExecStartPost, every 15 min) copies a small snapshot to `/var/lib/homelab-bot/pc/heronite/latest.json` and appends deduped ledgers `sessions.jsonl`, `status-changes.jsonl`, `achievements.jsonl` (one row per game per day) on the LXC. No tokens/configs copied. `services/heronite.sh` (`/games`: today/7-day playtime per game, running now, status changes, recent achievements) reads the ledgers.
- [2026-12-15] Digest: reset time on all usage lines (weekday + time for weekly windows, incl. Antigravity); glucose shows the 7-day average too. Deployed, checked with `--print` on the LXC.
- [2026-12-14] Weather: `bin/weather.py` (Open-Meteo, no key), `/weer` (`services/weer.sh`), digest section "Weer morgen", `bin/homelab-forecast` + timers Mon-Fri 07:15 (rain/temp + live traffic to work) and 15:30 (traffic home). Place: PC online = Home, off = Work; tomorrow by weekday (Mon-Fri Work). Tested on the LXC with --print, not yet seen in Telegram.
- [2026-12-14] `services/bibliotheek.sh`: reads `/var/lib/homelab-bot/bibliotheek.json`, written hourly by the separate project bibliotheekmb-reserveringen (`/opt/bibliotheekmb`, timer `bibliotheekmb.timer`, own Telegram message on changes using bot.env). Tested on the LXC.
- [2026-12-14] Digest "📅 Agenda" section (today + tomorrow, only when calendars are linked). Fixed digest crash when the PC backup `age_s` is null.
- [2026-12-14] `/agenda` (`services/agenda.sh` + `bin/calendar-agenda`): next 7 days from all linked calendars; RRULE/EXDATE/RDATE/RECURRENCE-ID, all-day and multi-day, local tz Europe/Amsterdam. Tested with a synthetic ICS and the real feeds on the LXC; also reachable by free text (keywords agenda, afspraak, kalender).
- [2026-12-14] `/add-calendar <ics-url> [naam]`, `/calendars`, `/remove-calendar <naam>`: feed validated, stored in `/etc/homelab-bot/calendars.json` (600, URLs are secrets, never echoed), user's message deleted after. Not yet read by any service.
- [2026-12-14] `bin/llm.py` shared backend (codex, claude, agy) for `/pc-ai`, digest, journal judgment and free-text answers; tightened prompts; fallback chain tested on the LXC by breaking binaries.
- [2026-12-14] PC health from pc-bot `stats.json`: `bin/pc-collect` history, digest PC section (SMART changes, CPU/GPU load, backup, SMB/cloud space, Claude-judged journal errors), manual digest summarized by `claude -p`, `/stats-pc` (raw, totals per section), `/pc-ai`, AI Verbruik with 5h + remaining; Proxmox updates listed and host on unattended-upgrades.
- [2026-12-14] Typing indicator while answering; keyword fast path (`# keywords:` header in services) skips the routing call.
- [2026-12-14] Free text is routed by Claude: step 1 picks relevant services from the `# desc:` headers in `services/*.sh`, step 2 answers from their output. Added `services/claude-usage.sh`. Tested on the LXC with glucose, usage and an off-topic question.
- [2026-12-14] Scheduled alerts: `bin/homelab-alerts` + `homelab-alerts.timer` (every 5 min; disk, service state, failed units, router collector staleness; messages only on change, with recovery notice). Dry-run tested; enabled on the LXC.
- [2026-12-14] Daily digest: `bin/homelab-digest` + `homelab-digest.timer` (20:00), `/digest` on demand; `proxmox.sh` (read-only API token) and `antigravity-usage.sh` services.
- [2026-12-14] `/status` round-trip confirmed by user in Telegram.
- [2026-12-14] Router collector moved here (`bin/router-traffic-*`, `systemd/router-traffic-collect.service`, `services/router-traffic.sh`), running from /opt/homelab-bot with its own venv; DB kept at /root/.local/share/router-traffic.
- [2026-12-14] Short-term conversation memory (5-min idle expiry, last 3 exchanges) for follow-up questions.
- [2026-12-14] Claude calls now use `--tools "" --system-prompt` (≈20k → ≈600 tokens/call, ~3 s answers). Added `services/homelab-bot-usage.sh` (bot token usage from session logs).
- [2026-12-14] Bot `@your_homelab_bot` configured (`/etc/homelab-bot/bot.env` on the LXC), service `homelab-bot` enabled and running.
- [2026-12-14] `bin/homelab-bot` listener (allowlist, /status, /services, /<service>, free text via claude -p), `services/librelinkup-monitor.sh`, systemd unit, `bin/deploy`. Tested against a fake Telegram server and on the LXC; deployed to /opt/homelab-bot but NOT started (no token yet).
- [2026-12-14] Initialized project scaffold and repository.
- [2026-12-14] Digest: library section = reservations and loans due <7 days, each only on change (signatures in digest state; loans signed on title + due date so the countdown is not a change). `/wathebikthuis` reads thuis.json. `verleng` (mutating) is deliberately not exposed to chat.
- [2026-12-14] Library CLI passthrough in the bot (`bib_run`): fixed commands only, incl. mutating ones (user decision). Needs the newer bibliotheekmb-reserveringen deployed for boetes/verlanglijst/reserveer/annuleer/pauzeer/ophaalplek/historie/controle.
- [2026-12-15] Removed the weekday forecast/commute messages (timers, script). Digest split: morning 07:15 (agenda, weather, changes) and evening 20:00 (important changes only, silent when none); changes tracked via `seen` in digest state, journal lines keyed on first words.
- [2026-12-15] Digest: agenda phrased by the LLM (line-count check, raw fallback), evening shows tomorrow's agenda, Proxmox shows count/kernel/updater changes, journal judged on errors since midnight only (needs pc-bot `journal_top_today`). Whole-message LLM summary rejected: lossy (dropped git, security updates).
- [2026-12-18] Live `/reserveringen` (refreshes the `/bibliotheek` cache with `--notify`); background cache refresh after state-changing library commands.
