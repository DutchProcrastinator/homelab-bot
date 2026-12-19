# HANDOFF.md

## Completed (2026-12-19)
- Evening digest (20:00) now sends "Niets nieuws sinds vanochtend." instead of staying silent (`bin/homelab-digest` `main()`); deployed, dry-run verified. Cause of today's "missed" digest: it ran fine but had no changes.

## Completed (2026-12-18)
- Digest: no more "Heronite: geen netwerkdata" line; `pc_dirs()` in `bin/homelab-digest` only treats folders with `stats.json`/`vnstat.json` as PCs.
- Heronite replaced by Playnite (Wine) + Steam: `pc/playnite_snapshot.py` (stdlib LiteDB reader, Steam `gameprocess_log` sessions, `localconfig.vdf` playtime), `pc/sync-games-to-lxc` (ExecStartPost of `pc/usage-sync.service`, installed copy updated) → `/var/lib/homelab-bot/games/`. Heronite sync/service deleted; old ledgers left in `/var/lib/homelab-bot/pc/heronite/` on the LXC.
- Real Steam playtime = Steam account playtime minus ASF idle: `bin/asf-collect` now logs per-game `idle` intervals (incl. FarmMultiple phase); ASF ledger re-imported from all archived logs (backup `asf/sessions.json.bak-2026-12-18-idle`). 122 of 186 idled games match Steam within ±10 min.
- `bin/games.py` (`games` / `steam` mode) behind `services/games.sh` (`/games`) and new `services/steam.sh` (`/steam`); keyword `steam` moved from `services/asf.sh`.
- Earlier today: live `/reserveringen`, Steam wallet ledger, ASF log backfill (see TASKS.md).
- Docs: README, AGENTS, TASKS, DECISIONS.

## Current State
- Clean tree on `main`, pushed, deployed. No known failures. First live "niets nieuws" message not yet seen.
- `/games` and `/steam` verified on the LXC, not yet seen in Telegram. 14-day figures confirmed plausible by the user (came from a Windows PC, so local Steam sessions only start 2026-12-06).
- Today / 7-day real playtime fills from sync deltas (from 2026-12-18 18:15); tested with fake rows only. "Nu bezig" and Playnite status-change paths not yet seen live.
- Lifetime "most played" list is an upper bound (ASF idle before 09-2024 and 11-2024..10-2026 unknown).
- Non-Steam games launched via Playnite are not counted.

## Next Step
Build `services/sabnzbd.sh` and Overseerr, then Wallos (check its API first); follow `bin/arr.py` + thin `services/sonarr.sh`. Needs API keys from the user in `/etc/homelab-bot/bot.env`.
