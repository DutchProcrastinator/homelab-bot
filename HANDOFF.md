# HANDOFF.md

## Completed (2026-12-17)
- Grok backend in `bin/llm.py` via the Cursor `agent` CLI (free plan, `grok-4.7-medium`), deployed; `/vraag-grok` not yet tried in Telegram.
- Digest (`bin/homelab-digest`): PC change keys ignore numbers (not SMART lines), so drifting disk %, peaks, security-update and git counts are reported once. Tested on the LXC: second scheduled run silent (except agenda).
- Host check (read-only, with permission): `update-custom-lxcs.log` is 0644; root cron appends with `>>`; only manual `update-apps.manual*.log` are 0600 (umask 077). No recurring cause; if it recurs, `chmod 644`.
- Earlier today, deployed and checked on the LXC, not yet seen in Telegram: `/plex`, `/sonarr`, `/radarr` (+ digest 🎬 Media), `/adguard`, `/katvoer` (error states untested), `/backups`.
- PC home backup: 7 exclusions in `~/.config/rclone/exclude-list.txt` (old list: `.bak-2026-12-17`).

## Current State
- Clean tree on `main`, pushed, deployed. No known failures.
- `bash -n bin/*` complains about `bin/*.py`; use py_compile for those.
- data2 share ~97% used (105 GiB free).

## Next Step
1. (Done) Grok backend: Cursor `agent` CLI, `grok-4.7-medium`, last in the chain; verified on the LXC.
2. Re-check home backup after a few runs (`/backups`, `grep ERROR ~/.local/log/rclone-backup.log`).
3. User reviews real digest messages; next noise candidate is the "USB audio" journal line in `bin/homelab-digest`.
Files: `bin/llm.py`, `bin/homelab-digest`.
