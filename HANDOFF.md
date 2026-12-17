# HANDOFF.md

## Completed
- `/games`: `services/heronite.sh` reads the Heronite ledgers on the LXC (today/7-day playtime, running now, status changes, achievements). Verified in Telegram. Backloggd journal rejected (bot protection), dropped.
- Plugin-style services: `# command:`, `# menu:`, `# alias:` headers in `services/*.sh`; `menu()`/`plugin_aliases()` in `bin/homelab-bot` build the Telegram menu, `/hulp` and aliases. Built-ins in `MENU_HEAD/TAIL`.
- Commute imported: `services/commute.sh` + `bin/commute.py`, keys in bot.env. Old timers and `/opt/commute-notifier` removed from the LXC; GitHub repo `commute-notifier` archived (README note), local folder deleted.
- Docs updated (`AGENTS.md`, `README.md`, `TASKS.md`). All pushed and deployed (`3abfa56`).

- `/backups`: PC rclone run stats deployed and tested on the LXC (not yet seen in Telegram).

## Current State
- Clean tree on `main`, pushed, deployed.
- Samsung Health sleep and heart rate work; split nights are summed from HA history (checked against the phone: 7h38m).
- Digests (07:15 / 20:00) not yet seen as real Telegram messages.
- data2 share ~97% used.

## Next Step
- Proxmox rclone stats for `/backups` (ask host permission first); same visit: make `update-custom-lxcs.log` 0644 again.
- Check the real digest messages, tune noise (security-update count).
- Then new services as plugins (AdGuard, Sonarr, Radarr, Plex), Grok backend (`bin/llm.py`), PetKit.
