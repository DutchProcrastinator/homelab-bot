# HANDOFF.md

## Completed (2026-12-18)
- Library: `/reserveringen` live (in `BIB_CMDS`, `--json bibliotheek.json --notify`, so `/bibliotheek` cache updates and change alerts stay); after `/annuleer`/`/reserveer`/`/pauzeer`/`/ophaalplek` the cache refreshes in the background, after `/verleng` thuis.json. Alias `reserveringen` removed from `services/bibliotheek.sh`. Files: `bin/homelab-bot` (`bib_run`), README, AGENTS.
- bibliotheekmb-reserveringen `find_hold`: matches the listed `title (author)`, NFC-normalized (API returns decomposed ë) and curly quotes; deployed.
- Steam wallet tracking: `bin/asf_wallet.py` (ledger `/var/lib/homelab-bot/asf/wallet.jsonl`, rise of balance + pending = card-sale income), recorded by `bin/asf-collect` every 10 min. `/asf` (`bin/asf.py`) shows income today / 7 days / month / year / total; morning digest (`bin/homelab-digest`, `wallet_section`, state key `wallet`) adds a 💰 Steam line when money came in since the previous morning.
- ASF log backfill: 10 archived 2026 logs + 11 logs of a 2024 install fetched from `grawl@192.168.0.197`, stored on the LXC in `/var/lib/homelab-bot/asf/archive/`, imported oldest first (ledger 6 → 70 runs since 2024-09-25; backup `sessions.json.bak-2026-12-18`).
- `bin/asf-stats.py`: per-day average now over active farming days.
- Docs: `README.md`, `AGENTS.md`, `TASKS.md`, `DECISIONS.md`.

## Current State
- `/reserveringen` tested via `handle()` on the LXC, not yet in Telegram. First `/annuleer` gave "Haakjes/aanhalingstekens kloppen niet" (quote char unknown, not reproduced).
- Clean tree on `main`, pushed, deployed. No known failures.
- Wallet history starts 2026-12-18 (ASF logs hold no wallet data); a real income line in `/asf` or the digest not yet seen. Past income would need a Steam Market history export from the user.
- `/asf`, `/asf-stats` verified on the LXC, not yet seen in Telegram.
- Use `python3 -m py_compile` for Python files (incl. extensionless `bin/asf-collect`, `bin/homelab-digest`); `bash -n` only for shell scripts.
- data2 share ~97% used (105 GiB free).

## Next Step
Build `services/sabnzbd.sh` and Overseerr, then Wallos (check its API on the instance first); follow `bin/arr.py` + thin `services/sonarr.sh`.
1. Ask the user for the API keys and add them to `/etc/homelab-bot/bot.env` on the LXC (never commit).
2. Overseerr pending/failed requests could join the digest `media_section`.
Files: `bin/arr.py` (pattern), `services/sonarr.sh`, `bin/homelab-digest`.
