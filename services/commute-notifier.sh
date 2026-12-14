#!/usr/bin/env bash
# desc: Commute home<->work, LIVE: current travel time with traffic, delay, fastest route (+alternatives) and road closures, both directions (naar werk / naar huis), computed on the spot via Google Routes. Also the notifier schedule.
# keywords: commute, woon-werk, file, route, snelste, naar werk, naar huis, reistijd, verkeer naar, verkeer op, rijden, vertraging, afsluiting, wegwerkzaamheden
set -uo pipefail
dir="${COMMUTE_DIR:-/opt/commute-notifier}"
if [ -r "$dir/commute.env" ]; then
  set -a; . "$dir/commute.env"; set +a
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  for d in to-work to-home; do
    timeout 80 python3 "$dir/commute.py" "$d" --print >"$tmp/$d" 2>&1 &
  done
  wait
  echo "NU (live, $(date '+%H:%M')):"
  for d in to-work to-home; do cat "$tmp/$d"; echo; done
fi
echo "notifier schedule:"
systemctl list-timers 'commute-*' --no-pager --no-legend 2>/dev/null | awk '{print "  next:", $1, $2, $3, "->", $(NF)}'
