#!/usr/bin/env bash
# Read-only AdGuard Home stats via its REST API (basic auth). Prints plain text.
# desc: AdGuard Home DNS filter: protection on/off, queries and blocked share (24h), average response time, top blocked domains and busiest clients
# keywords: adguard, dns, geblokkeerd, adblock, reclame
# command: adguard
# menu: AdGuard: DNS-queries, geblokkeerd, top domeinen
set -euo pipefail
envf="${BOT_ENV:-/etc/homelab-bot/bot.env}"
if [ -z "${ADGUARD_URL:-}" ]; then
  [ -r "$envf" ] || { echo "no ADGUARD_URL and $envf not readable"; exit 0; }
  set -a; . "$envf"; set +a
fi
[ -n "${ADGUARD_URL:-}" ] && [ -n "${ADGUARD_USER:-}" ] && [ -n "${ADGUARD_PASS:-}" ] || { echo "ADGUARD_URL/ADGUARD_USER/ADGUARD_PASS not set"; exit 0; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
# credentials via curl config on stdin, never in argv
for ep in status stats; do
  printf 'user = "%s:%s"\n' "$ADGUARD_USER" "$ADGUARD_PASS" | curl -fsS -m 10 -K - "${ADGUARD_URL%/}/control/$ep" -o "$tmp/$ep.json" 2>/dev/null || true
done
python3 - "$tmp/status.json" "$tmp/stats.json" <<'PY'
import json, sys
try:
    st = json.load(open(sys.argv[1])); s = json.load(open(sys.argv[2]))
except (OSError, ValueError):
    print("AdGuard not reachable (or login refused)"); sys.exit()
n, b = s.get("num_dns_queries", 0), s.get("num_blocked_filtering", 0)
on = st.get("protection_enabled")
print(f"AdGuard Home {st.get('version', '?')}: protection {'ON' if on else 'OFF' if on is not None else '?'}"
      + ("" if st.get("running", True) else ", DNS not running"))
print(f"Queries ({s.get('time_units', 'hours') == 'hours' and '24h' or 'period'}): {n}, blocked {b} ({b * 100 / n:.1f}%)" if n else "No queries in the period")
if s.get("avg_processing_time"): print(f"Average response: {s['avg_processing_time'] * 1000:.0f} ms")
def top(key, label, k=5):
    rows = [(d, c) for e in s.get(key, []) for d, c in e.items()][:k]
    if rows: print(f"{label}: " + ", ".join(f"{d} ({c})" for d, c in rows))
top("top_blocked_domains", "Top blocked")
top("top_clients", "Busiest clients", 3)
PY
