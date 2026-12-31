# HANDOFF.md

## Completed (2026-12-29)
- GitHub activity: `/github` and a section in the evening digest. Files: `bin/gh.py`, `services/github.sh`, `bin/homelab-digest`, `README.md`, `AGENTS.md`, `TASKS.md`.
- Deployed by copying the changed files (not `bin/deploy`). `GITHUB_USER` and a read-only `GITHUB_TOKEN` (added by the user) are in bot.env; `/github` verified with the token (5000 req/h).

## Current State
- 2026-12-31: added `/testoutput` (made-up example of digests and alerts, static text in `bin/testoutput.py`).
- 2026-12-31: app updates on the Proxmox host stopped silently at 08:00 (upstream `update-apps.sh` rework now asks unset options in a whiptail dialog). Added `var_backup=no var_continue_on_error=yes var_auto_reboot=no` to the 08:00 root cron line (old crontab: `/root/crontab.bak-20261231` on the host). Verified by a manual run on 2026-12-31: 22 of 22 OK.
- No failing checks or uncommitted changes.
- The first real evening digest with the GitHub section has not run yet (next 20:00 run); it only records followers/stars/forks, changes to those show from the run after.
- Token expiry shows as `401: Unauthorized` in `/github`; the digest then leaves the GitHub section out.
- `llm: codex gave no answer` still shows in digest dry runs (fallback works).
- `librelinkup-importer.timer` on the LXC is disabled at the user's request (`/glucose` shows old data). Resume: `systemctl enable --now librelinkup-importer.timer`.
- LXC 101 has apache2/wsdd/networkd/logind failing with NAMESPACE errors since at least 2026-12-20 (SMB works).
- PC: `pc-stats-root.timer` (system) needs `sudo systemctl disable --now pc-stats-root.timer` by the user.

## Next Step
Check the GitHub section in the 20:00 digest (`bin/gh.py`, `bin/homelab-digest`); then SABnzbd / Overseerr / Wallos (see `TASKS.md`).
