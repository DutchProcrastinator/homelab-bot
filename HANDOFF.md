# HANDOFF.md

## Completed
- Calendars: `/add-calendar <ics-url> [naam]`, `/calendars`, `/remove-calendar <naam>` in `bin/homelab-bot` (feed validated, stored in `/etc/homelab-bot/calendars.json` chmod 600, user's message with the secret URL deleted afterwards). Two calendars (`arjen`, `kat`) are linked on the LXC.
- `/agenda`: `services/agenda.sh` + `bin/calendar-agenda` (RRULE/EXDATE/RDATE/RECURRENCE-ID, all-day, multi-day, Europe/Amsterdam). Digest got a "Agenda" section (today + tomorrow) in `bin/homelab-digest`.
- Fixed digest crash when PC backup `age_s` is null.
- Earlier: LLM backends (codex, claude, agy) with per-backend commands, host updater logs, PC data from pc-bot, alerts.

## Current State
- Clean tree on `main`, pushed; all deployed to the LXC. Tested via scripts on the LXC and the digest `--print`, not through Telegram (`/add-calendar` message deletion untested for real).
- First real 12:00 digest not yet seen (codex PC summary, journal check, new Agenda section).
- data2 share at ~97% used (digest only).

## Next Step
- Check the 12:00 digest in Telegram and try `/agenda` (user will report back).
- Add Grok as a fourth LLM backend: new `_grok` in `bin/llm.py` + `BACKENDS`, add to `LLM_ORDER`/per-backend commands (`BACKENDS` tuple in `bin/homelab-bot`), benchmark first; user installs + logs in on the LXC.
- Then per-service stats one at a time: AdGuard, Sonarr/Radarr, Plex (API keys in `bot.env`).
- Files: `bin/llm.py`, `bin/homelab-bot`, `bin/homelab-digest`.
