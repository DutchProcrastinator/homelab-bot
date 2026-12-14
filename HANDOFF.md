# HANDOFF.md

## Completed
- Agenda: Dutch public holidays always included (+ Moederdag, Vaderdag, Sinterklaasavond), computed in `bin/calendar-agenda`.
- Library: `/bibliotheek` (+ aliases), `/wathebikthuis` (`services/wathebikthuis.sh`, reads `thuis.json`), digest section "Bibliotheek" (reservations and loans due <7 days, each only on change) in `bin/homelab-digest`.
- Bot passthrough `bib_run` in `bin/homelab-bot`: `/verleng`, `/zoek`, `/interesse`, `/verlanglijst`, `/boetes`, `/historie`, `/reserveer`, `/annuleer`, `/pauzeer`, `/ophaalplek`, `/controle`, `/bib <cmd>` (whitelist, argv only, no `--json/--notify/--quiet`; mutating commands allowed by user decision, noted in AGENTS.md).
- Companion project `bibliotheekmb-reserveringen` (hourly timers incl. `thuis.json`, controle 08:00/17:00) is deployed on the LXC.

## Current State
- Clean tree on `main`, pushed, deployed. Tested via scripts on the LXC, not through Telegram.
- User is waiting for today's digest (first with Agenda + Bibliotheek sections); real loans untested (nothing on loan, `/verleng` only dry-run).
- data2 share at ~97% used (digest only).

## Next Step
- Check the digest in Telegram and try `/agenda`, `/wathebikthuis`, `/verleng --dry-run`.
- Add Grok as fourth LLM backend: `_grok` in `bin/llm.py`, `BACKENDS` in `bin/homelab-bot`; user installs + logs in on the LXC.
- Then per-service stats: AdGuard, Sonarr/Radarr, Plex (API keys in `bot.env`).
- Files: `bin/llm.py`, `bin/homelab-bot`, `bin/homelab-digest`.
