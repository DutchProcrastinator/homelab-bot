#!/usr/bin/env bash
# desc: Commute notifier (Telegram traffic check to work/home): next scheduled runs and result of the last runs. Does not call the Google API.
# keywords: commute, woon-werk, file, naar werk, naar huis, reistijd
set -uo pipefail
echo "timers:"
systemctl list-timers 'commute-*' --no-pager --no-legend 2>/dev/null | awk '{print "  next:", $1, $2, $3, "->", $(NF)}'
for t in to-work to-home; do
  u="commute@$t.service"
  echo "$t: result=$(systemctl show "$u" -p Result --value 2>/dev/null) last-run=$(systemctl show "$u" -p ExecMainExitTimestamp --value 2>/dev/null)"
done
echo "recent log:"
journalctl -u 'commute@*' -n 6 --no-pager -o short 2>/dev/null | sed 's/^/  /'
