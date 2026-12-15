#!/usr/bin/env bash
# desc: Calendar/agenda: upcoming appointments (afspraken) and Dutch public holidays (feestdagen, always included) for the next 7 days from the calendars linked via /add-calendar, grouped per day with times, titles and locations.
# keywords: agenda, afspraak, afspraken, kalender, planning, wat staat er gepland
# menu: Agenda
set -euo pipefail
exec python3 "$(dirname "$(readlink -f "$0")")/../bin/calendar-agenda" "$@"
