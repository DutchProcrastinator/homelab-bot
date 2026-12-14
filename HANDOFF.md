# HANDOFF.md

## Completed
- LLM backends: `bin/llm.py` tries codex, then claude, then agy (`LLM_ORDER`); used by `/pc-ai`, the digest summary, journal judgment and free-text answers. Routing stays on `claude,agy`. Benchmarked on real prompts first (codex ≈ claude after tightening; codex ~12k input tokens/call vs ~1-3k), prompts tightened. Codex + agy installed and logged in on the LXC (`~/.local/bin`, not on PATH; found by the module).
- Per-backend commands: `/pc-ai-<codex|claude|agy>`, `/vandaag-<…>`, `/vraag[-<…>] <vraag>` (forced backend, no fallback).
- Host updater logs: read-only bind mount `/mnt/pve-update-logs` on LXC 111 (host crontab now writes to `/var/log/pve-update-logs`, hourly `cp` of unattended-upgrades.log, logrotate monthly; crontab backup `/root/crontab.bak.2026-12-14` on the host). `services/pve-updates.sh` + digest "Updates" section (only on upgrades/failures, last 26h).
- Earlier: PC data from pc-bot (`pc-collect`, `/stats-pc`, digest PC section), alerts, `proxmox.sh` update list.

## Current State
- Clean tree on `main`, pushed; all deployed to the LXC. Tested via scripts and `handle()` on the LXC, not through Telegram.
- First real 12:00 digest not yet seen (uses codex for the PC summary and journal check); SMART comparison only sets a baseline on the first digest.
- data2 share at 2.9% free (digest only, above alert threshold).

## Next Step
- Check the 12:00 digest in Telegram (user will report back).
- Add Grok as a fourth LLM backend (free tier works): new `_grok` in `bin/llm.py` + `BACKENDS`, add to `LLM_ORDER`/per-backend commands (`BACKENDS` tuple in `bin/homelab-bot`), benchmark it like the others first; install + login on the LXC (user does installs).
- Then per-service stats one at a time: AdGuard, Sonarr/Radarr, Plex (API keys in `bot.env`).
- Files: `bin/llm.py`, `bin/homelab-bot`, `bin/homelab-digest`.
