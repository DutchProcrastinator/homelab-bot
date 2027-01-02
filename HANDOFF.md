# HANDOFF.md

## Starred release messages (2027-01-02)
- `bin/homelab-github` also sends new releases of starred repos (hourly). Tested from the PC with a dry run. No real release message seen yet.
- `/starred`, `/releases` and the evening 🚀 Releases section added; the section only lists releases found from now on.

## App update CT 109 (2027-01-02)
- The 08:00 run failed for CT 109 on one DNS lookup of GitHub. Rerun by hand on the host with `var_container=109` (same settings as the root cron line): OK.

## Steam Family disabled (2027-01-02)
- Steam flagged our QR login (1 Jan, 21:33) as an unknown device and restricted the account. Timer disabled on the LXC and removed from `bin/deploy`. Do not re-enable or log in again.
- The saved login token was deleted from the LXC (2027-01-02); the user recovers the account through Steam Support.

## Steam Family messages (2027-01-01)
- `bin/homelab-steamfamily` + timer deployed (scp) and enabled; `qrencode` installed; `STEAM_WATCH` set in `bot.env`.
- Logged in and verified on the real library (2027-01-01 evening run; one real test message sent). Renewal of the login itself (Steam sending a new refresh token near expiry) is untested.

## GitHub messages (2027-01-01)
- `homelab-github.timer` is enabled on the LXC (files copied with `scp`). No real Telegram message seen yet; `journalctl -u homelab-github` shows failures.

## DNS drops (2027-01-01)
- The LXC uses the router (192.168.0.1), which forwards to AdGuard. Probed from the LXC: router lost 10 of about 1,300 lookups, AdGuard direct (192.168.0.35) lost none.
- Decided: leave DNS as it is, the loss is too small to justify a change (see `DECISIONS.md`).

## Daily numbers (2027-01-01)
- `bin/stats.py` deployed: GitHub, Nexus Mods, Bluesky. All settings are in `bot.env` and verified with `services/stats.sh`. Not yet seen in a real evening digest.
- `BLUESKY_PASS` in `bot.env` is unused.
- `/stats` reads GitHub from `github-stats.json` (filled by the 20:00 digest). The LXC's DNS server (192.168.0.1) drops lookups now and then; `gh.get` retries.

## Completed (2026-12-31)
- `/testoutput`: made-up example of both digests and the alerts. Files: `bin/testoutput.py` (new), `bin/homelab-bot`, `README.md`, `AGENTS.md`, `TASKS.md`.
- Deployed by copying the two changed `bin/` files and restarting `homelab-bot` (active). Not yet tried in Telegram.

## Current State
- 2026-12-31: app updates on the Proxmox host stopped silently at 08:00 (upstream `update-apps.sh` rework now asks unset options in a whiptail dialog). Added `var_backup=no var_continue_on_error=yes var_auto_reboot=no` to the 08:00 root cron line (old crontab: `/root/crontab.bak-20261231` on the host). Verified by a manual run on 2026-12-31: 22 of 22 OK.
- No failing checks or uncommitted changes.
- The GitHub section in the evening digest has not been checked in a real message; the first run only records followers/stars/forks, changes to those show from the run after.
- Token expiry shows as `401: Unauthorized` in `/github`; the digest then leaves the GitHub section out.
- `llm: codex gave no answer` still shows in digest dry runs (fallback works).
- `librelinkup-importer.timer` on the LXC is disabled at the user's request (`/glucose` shows old data). Resume: `systemctl enable --now librelinkup-importer.timer`.
- LXC 101 has apache2/wsdd/networkd/logind failing with NAMESPACE errors since at least 2026-12-20 (SMB works).
- PC: `pc-stats-root.timer` (system) needs `sudo systemctl disable --now pc-stats-root.timer` by the user.

## Next Step
Send `/testoutput` in Telegram (`bin/testoutput.py`) and check the GitHub section in the 20:00 digest (`bin/gh.py`, `bin/homelab-digest`); then SABnzbd / Overseerr / Wallos (see `TASKS.md`).
