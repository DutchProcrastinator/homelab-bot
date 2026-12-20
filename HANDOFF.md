# HANDOFF.md

## Completed (2026-12-20)
- Morning digest agenda bug: it only fetched today but printed "Geen afspraken vandaag en morgen", hiding Monday's work. Now the 07:15 digest fetches today + tomorrow (`agenda_section(2)`), header "📅 Agenda", and prints "Vandaag: geen afspraken" when today is empty. Evening digest still shows "Agenda morgen".
- Files: `bin/homelab-digest` (`agenda_section`, `build_auto`), `TASKS.md`, `README.md`, `AGENTS.md`. Deployed; `DIGEST_DRY=1 homelab-digest morning` verified on the LXC.

## Current State
- Clean tree on `main`, pushed, deployed. No known failures.
- First live morning digest with tomorrow's items not yet seen (2026-12-21 07:15).
- Note: `bash -n bin/*` in the verify command also hits `bin/*.py` and reports false syntax errors; only the `.py`/python files need `py_compile`.
- Still open from before: `/games`/`/steam` not yet seen in Telegram; "Nu bezig" and Playnite status-change paths untested live.

## Next Step
Build `services/sabnzbd.sh` and Overseerr, then Wallos (check its API first); follow `bin/arr.py` + thin `services/sonarr.sh`. Needs API keys from the user in `/etc/homelab-bot/bot.env`.
