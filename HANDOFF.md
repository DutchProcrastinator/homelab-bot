# HANDOFF.md

## Completed (2026-12-17)
- Grok backend in `bin/llm.py` (`_grok`): Cursor `agent` CLI (logged in on the LXC, free plan), `--mode ask`, `grok-4.7-medium` (`GROK_MODEL` overrides; other variants are "unavailable on Free"). Last in the default order; `/vraag-grok`, `/pc-ai-grok`, `/vandaag-grok`. Tested on the LXC, deployed. Not yet tried in Telegram.
- Digest (`bin/homelab-digest`): PC change keys ignore numbers (not SMART lines), so drifting values are reported once.
- Host check (read-only, with permission): `update-custom-lxcs.log` is 0644; only manual `update-apps.manual*.log` are 0600. If it recurs, `chmod 644`.
- Deployed earlier, not yet seen in Telegram: `/plex`, `/sonarr`, `/radarr` (+ digest 🎬 Media), `/adguard`, `/katvoer` (error states untested), `/backups`.
- PC home backup: 7 exclusions in `~/.config/rclone/exclude-list.txt` (old list: `.bak-2026-12-17`).

## Current State
- Clean tree on `main`, pushed, deployed. No known failures.
- `bash -n bin/*` complains about Python files (`bin/*.py`, `bin/homelab-bot`); use py_compile for those.
- data2 share ~97% used (105 GiB free).

## Next Step
1. Try `/vraag-grok hoe laat is het?` in Telegram.
2. Re-check home backup after a few runs (`/backups`, `grep ERROR ~/.local/log/rclone-backup.log`).
3. User reviews real digest messages; next noise candidate is the "USB audio" journal line in `bin/homelab-digest`.
Files: `bin/homelab-digest`, `bin/llm.py`.
