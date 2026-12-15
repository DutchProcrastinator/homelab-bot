#!/usr/bin/env bash
# Read-only per-device router traffic report (collector data collected on this host).
# desc: Per-device network traffic on the home router today (top devices), from the router collector
# keywords: router, netwerkverkeer, bandbreedte, apparaten, traffic, download, downloadt, upload, internetverbruik, data verbruik
# command: netwerk
# menu: Routerverkeer
set -euo pipefail
db="${ROUTER_DB:-/root/.local/share/router-traffic/router-traffic.db}"
[ -r "$db" ] || { echo "no router db at $db"; exit 0; }
echo "collector: $(systemctl is-active router-traffic-collect.service || true)"
python3 "$(dirname "$(readlink -f "$0")")/../bin/router-traffic-report" "$db" 2>&1 | head -40
