# HANDOFF.md

## Completed
- Samsung Health via Home Assistant: `services/samsung-health.sh` reads `sensor.sm_s948b_*` over HA REST (`HA_URL`, `HA_TOKEN` in `/etc/homelab-bot/bot.env` on the LXC). Verified: steps and calories match the phone.
- `bin/homelab-digest`: `health_section()`, "Gezondheid" in `/vandaag` and the morning digest (sleep + heart rate only).
- `bin/homelab-bot`: `MENU` list feeds Telegram `setMyCommands` (35 commands, registered at startup) and `/hulp`. `_` maps to `-`. New aliases `/gezondheid`, `/stappen`, `/slaap`, `/hartslag`, `/reistijd`, `/botgebruik`, `/updates`.
- Docs updated (`TASKS.md`, `DECISIONS.md`, `AGENTS.md`, `README.md`). Pushed and deployed (`0a2fe2f`).

## Current State
- Clean tree on `main`, pushed, deployed.
- Heart rate and sleep sensors in HA are still `unknown` (Samsung Health writes them to Health Connect only after the watch syncs / after a night's sleep). Check tomorrow morning whether the digest shows "Slaap afgelopen nacht".
- Digests (07:15 / 20:00) still not seen as real Telegram messages; first runs send all findings once.
- data2 share ~97% used.

## Next Step
- Verify heart rate and sleep appear (`ssh root@192.168.0.42 bash /opt/homelab-bot/services/samsung-health.sh`); if not, check Health Connect → Slaap and HA app → Manage sensors.
- Add a `/games` service (`services/heronite.sh`, `# desc:` + keywords) reading `/var/lib/homelab-bot/pc/heronite/*.jsonl`: hours per game this week, running now, status changes. Add it to `MENU`.
- Check the real digest messages; tune noise (security-update count).
- Then Grok backend (`bin/llm.py`, `bin/homelab-bot`), PetKit.
