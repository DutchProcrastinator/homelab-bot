# HANDOFF.md

## Completed
- Removed weekday forecast/commute messages (`homelab-forecast`, its timers/service); `bin/deploy` disables them on the LXC.
- Digest split (`bin/homelab-digest morning|evening`, `systemd/homelab-digest@.service`, `homelab-digest.timer` 20:00, `homelab-digest-morning.timer` 07:15):
  - morning: agenda today + weather + changes; evening: tomorrow's agenda + important changes only (git/security updates skipped), silent if empty.
  - Change = line not in previous run's `seen` list (digest state); journal lines keyed on first words.
  - Agenda wording via LLM (`agenda_nl`, line-count check, raw fallback): "Kattenbak verschonen", "Werken".
  - Proxmox: container count, kernel, gone-down guests, updater lines; journal judged on `journal_top_today` (pc-bot `bin/pc-stats` changed, pushed).
- `bin/router-traffic-report`: router hostname `TE` shown as `Proxmox`.
- Whole-message LLM summary rejected (lossy). Manual `/digest` unchanged (`--print`).

## Current State
- Clean tree on `main`, pushed, deployed. Dry runs of both digests tested on the LXC; not yet seen as real Telegram messages.
- First real runs send all current findings once (empty `seen`), then only changes.
- Journal line stays absent until the PC syncs the new `journal_top_today` stats to the LXC.
- `bash -n` on `bin/calendar-agenda` errors only because it is Python (not a real problem).
- data2 share ~97% used.

## Next Step
- Check tomorrow's 07:15 and 20:00 messages in Telegram; tune noise (e.g. security-update count changes daily).
- Add Grok as fourth LLM backend: `_grok` in `bin/llm.py`, `BACKENDS` in `bin/homelab-bot`.
- Then per-service stats (AdGuard, Sonarr/Radarr, Plex). Files: `bin/homelab-digest`, `bin/llm.py`, `bin/homelab-bot`.
