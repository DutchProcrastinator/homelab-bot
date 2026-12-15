# HANDOFF.md

## Completed
- `/games`: `services/heronite.sh` reads the Heronite ledgers on the LXC (today/7-day playtime, running now, status changes, achievements). Verified in Telegram. Backloggd journal rejected (bot protection), dropped.
- Plugin-style services: `# command:`, `# menu:`, `# alias:` headers in `services/*.sh`; `menu()`/`plugin_aliases()` in `bin/homelab-bot` build the Telegram menu, `/hulp` and aliases. Built-ins in `MENU_HEAD/TAIL`.
- Commute imported: `services/commute.sh` + `bin/commute.py`, keys in bot.env. Old timers and `/opt/commute-notifier` removed from the LXC; GitHub repo `commute-notifier` archived (README note), local folder deleted.
- Docs updated (`AGENTS.md`, `README.md`, `TASKS.md`). All pushed and deployed (`3abfa56`).

## Current State
- Clean tree on `main`, pushed, deployed.
- Heart rate and sleep sensors in HA were `unknown` (need watch sync / a night's sleep).
- Digests (07:15 / 20:00) not yet seen as real Telegram messages.
- data2 share ~97% used.

## Next Step
- Tomorrow morning: `ssh root@192.168.0.42 bash /opt/homelab-bot/services/samsung-health.sh`; check sleep/heart rate, and the 07:15 digest (`bin/homelab-digest`). If missing: Health Connect → Slaap, HA app → Manage sensors.
- Check the real digest messages, tune noise (security-update count).
- Then new services as plugins (AdGuard, Sonarr, Radarr, Plex), Grok backend (`bin/llm.py`), PetKit.
