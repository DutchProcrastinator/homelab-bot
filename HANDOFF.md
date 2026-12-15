# HANDOFF.md

## Completed
- Digest: reset time on every usage line (weekday + time for weekly, incl. Antigravity); 7-day glucose average added (`bin/homelab-digest`).
- `services/claude-usage.sh`, `antigravity-usage.sh`: reset times in local time.
- `TASKS.md` future to-dos with research notes: Samsung Health (no server API; phone → Health Connect → e.g. Home Assistant companion app → HA REST), Heronite, autocomplete commands (`setMyCommands`), PetKit feeder notification (`pypetkitapi`/`petkitaio`, unofficial), services as plugins.
- Heronite history collection: `pc/sync-heronite-to-lxc`, hooked into `pc/usage-sync.service` (ExecStartPost). LXC has `/var/lib/homelab-bot/pc/heronite/` with `latest.json`, `sessions.jsonl`, `status-changes.jsonl`, `achievements.jsonl`. No tokens copied.

## Current State
- Clean tree on `main`, pushed, deployed. Heronite sync tested and idempotent; no bot command reads it yet.
- Digests (07:15 / 20:00) still not seen as real Telegram messages; first runs send all findings once.
- data2 share ~97% used.

## Next Step
- Add a `/games` service (`services/heronite.sh`, `# desc:` + keywords) reading the ledgers: hours per game this week, running now, status changes.
- Check the real digest messages; tune noise (security-update count).
- Then Grok backend (`bin/llm.py`, `bin/homelab-bot`), PetKit, Samsung Health via HA.
