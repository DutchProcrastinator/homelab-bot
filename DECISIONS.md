# DECISIONS.md — Architecture Decision Log

[2026-12-14] Run on the LXC (root@192.168.0.42), not the Proxmox host — keeps token and Claude access off the hypervisor; the LXC already has `claude` and the services.
[2026-12-14] Long-poll `getUpdates` instead of webhooks — no inbound port needed on the home network.
[2026-12-14] Separate bot from pc-bot — only one process may poll a bot, and chat shows which machine a message came from.
[2026-12-14] Services as plugin scripts in `services/` — new service = new file, read-only output.
[2026-12-14] Free-text questions go to `claude -p` on stdin as data (not argv) — chat input must not become shell or prompt-rule injection; instructions stay in the fixed prompt.
[2026-12-14] Router collector lives here (moved from pc-bot) — it runs on the always-on host and its data is a service for the bot.
[2026-12-14] Alerts message only on state change (with recovery notice), state kept in /var/lib/homelab-bot/alerts.json — avoids spamming every 5 minutes.
[2026-12-14] Alerts need 2 consecutive failing runs (ALERT_CONFIRM) — deploys restart services and would otherwise trigger false alarms.
[2026-12-14] Two-step free-text handling (Claude picks services from '# desc:' catalog, validated against real names, then answers) — keeps Claude away from tools/shell and costs two small Haiku calls.

## Daily digest and Proxmox access
- Proxmox is queried via the HTTPS API with a read-only `PVEAuditor` token (no SSH to the host). Token lives only in `/etc/homelab-bot/bot.env` on the LXC.
- Digest content: glucose, Claude/Antigravity weekly usage (only when changed), Proxmox guests down. Not PC stats (PC is not always on, has its own recap) and not commute (own bot). Uptime Kuma, not this bot, alerts on long outages.
- Dutch command aliases live in `ALIASES` in `bin/homelab-bot` (/vandaag, /stand, /glucose, /claude, /agy, /netwerk, /diensten, /hulp).
- Digest also has router top-5 devices (from `router-traffic.sh`) and Proxmox network traffic (`proxmox-traffic.sh`: host + top 5 guests, from API rrddata, today since midnight and last 24h).
- Proxmox traffic is collected every 5 min by `bin/proxmox-collect` (+ `proxmox-collect.timer`) into `/var/lib/homelab-bot/proxmox-traffic.db` (per-minute bytes, PK name+ts so reruns never double count; backfills the last 24h from the API). History builds up from 2026-12-14, so 'gisteren' and the 7-day average appear once full days exist. `proxmox-traffic.sh` reads the DB.
- PC health from pc-bot's `stats.json` (schema 2) is digest-only: `bin/pc-collect` (+ timer, 5 min) stores CPU/GPU/RAM/temps history in `/var/lib/homelab-bot/pc-history.db`; the digest reports 24h averages/peaks, ≥90% stretches over 30 min, SMART increases vs the previous digest (stored in `digest.json`, so the first digest only sets the baseline), failed units, old/failed backup, security updates, git repos needing action. Skipped when `ts` is older than 30 min. `homelab-alerts` only alerts on SMART passed=false/critical_warning, failed units and a failed/old backup. No `pc.sh` service or chat command.
- Proxmox host (192.168.0.59, with the user's explicit permission on 2026-12-14): `unattended-upgrades` installed with `/etc/apt/apt.conf.d/20auto-upgrades` and `52unattended-upgrades-pve` (Debian, Debian-Security, Proxmox no-subscription; no automatic reboot, so new kernels apply after a manual reboot). `proxmox.sh` lists pending updates via `nodes/<node>/apt/update` (read-only token works).
- stats.json now has SMB share space (`storage.rclone_mounts[].kind/total/free`) and a `cloud` block (gdrive, proton, onedrive; 15-min cache on the PC). `/stats-pc` lists them (no account email); the digest mentions a share <5% free, a cloud drive ≥90% full or unhealthy; alerts fire on a share <50 GiB or <2% free, a mount not ok, or a cloud drive unhealthy. data2 (105 GiB free, 2.9%) is in the digest but below the alert threshold.
- [2026-12-14] LLM backends: codex first (saves Claude quota; free ChatGPT login copied to the LXC), claude haiku second, agy third only as redundancy (slow, ~11-17s and ~10k tokens overhead, ignores stdin). Routing stays on claude,agy because it is latency-sensitive. Benchmarked on real prompts: with tightened prompts codex ≈ claude on quality; codex uses ~12k input tokens per call vs ~1-3k.
- [2026-12-14] Per-backend commands `/pc-ai-<b>`, `/vandaag-<b>`, `/vraag[-<b>] <vraag>` force one LLM (via `LLM_ORDER=<b>` env for the digest subprocess); no fallback so a failure is visible.
