# HANDOFF.md

## Completed (2026-12-18)
- Digest: removed the "Heronite: geen netwerkdata" line; `pc_dirs()` in `bin/homelab-digest` only treats folders with `stats.json`/`vnstat.json` as PCs.
- Heronite replaced by Playnite (Wine): `pc/playnite_snapshot.py` (LiteDB reader + Steam `gameprocess_log` sessions), `pc/sync-games-to-lxc` (ExecStartPost of `usage-sync.service`, installed copy updated), `services/games.sh` (`/games`). Heronite sync and service deleted; old ledgers kept on the LXC in `/var/lib/homelab-bot/pc/heronite/`.
- `/games` now shows real Steam playtime on all devices: Steam account playtime (`games/steam.json`, `steam-deltas.jsonl`) minus ASF idle intervals; `bin/asf-collect` logs `idle` intervals per run, ledger re-imported (backup `asf/sessions.json.bak-2026-12-18-idle`).
- `/steam` added (`bin/games.py steam`); verified on the LXC, not yet in Telegram. Its lifetime top list is an upper bound (Team Fortress 2 1852 u may include idling from before the ASF logs).
- Earlier today: live `/reserveringen`, Steam wallet ledger, ASF log backfill (see TASKS.md).

## Current State
- `/games` verified on the LXC with real data (sessions since 2026-12-06), not yet seen in Telegram. Status-change and "Nu bezig" paths not yet exercised live.
- Today / 7-day real playtime fills from the sync deltas (started 2026-12-18 18:15); tested with fake rows only. 14-day real playtime confirmed plausible by the user (2026-12-18). FFXVI 8u21 vs 3u44 local sessions: the user came from a Windows PC, so the local Steam log (from 2026-12-06) misses earlier play.
- Playnite's own playtime under Wine is seconds (steam:// hand-off), so it is ignored; non-Steam games launched via Playnite are not counted yet.
- Clean tree on `main`, pushed, deployed.

## Next Step
Build `services/sabnzbd.sh` and Overseerr, then Wallos (check its API first); follow `bin/arr.py` + thin `services/sonarr.sh`. Needs API keys from the user in `/etc/homelab-bot/bot.env`.
