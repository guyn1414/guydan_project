#!/bin/bash
# Find samples that should be in raw/ but are missing.
# collect.sh runs from cron every 30 minutes (*/30 * * * *, see SOURCE.md and README.md)
# and saves raw/YYYY-mm-dd/HHMM.json in UTC. Every 30-minute slot since cron started
# should therefore have one file. The script prints the date and time of every empty slot.
set -euo pipefail

cd "$(dirname "$0")/.."

INTERVAL=$((30 * 60))       # seconds between cron runs
CRON_START_DATE="2026-12-05" # cron was set up on the course server on this day (README.md)
GRACE=$((5 * 60))           # don't report the current slot until collect.sh had time to finish

# Slots that have a file. A run can finish a minute late (e.g. 1431.json),
# so every file is counted in the 30-minute slot it falls in.
declare -A have
first=""
for f in raw/*/*.json; do
    [ -e "$f" ] || continue
    day=$(basename "$(dirname "$f")")
    hhmm=$(basename "$f" .json)
    [[ "$day" < "$CRON_START_DATE" ]] && continue   # manual samples from before cron
    hh=${hhmm:0:2}
    mm=${hhmm:2:2}
    if ((10#$mm < 30)); then mm="00"; else mm="30"; fi
    slot="$day $hh:$mm"
    have["$slot"]=1
    if [ -z "$first" ] || [[ "$slot" < "$first" ]]; then
        first="$slot"
    fi
done

if [ -z "$first" ]; then
    echo "No collected samples found in raw/ since $CRON_START_DATE"
    exit 1
fi

start=$(date -u -d "$first" +%s)
now=$(date -u +%s)
end=$(( (now - GRACE) / INTERVAL * INTERVAL ))

missing=0
for ((t = start; t <= end; t += INTERVAL)); do
    slot=$(TZ=UTC printf '%(%Y-%m-%d %H:%M)T' "$t")
    if [ -z "${have[$slot]:-}" ]; then
        echo "$slot UTC"
        missing=$((missing + 1))
    fi
done

if ((missing == 0)); then
    echo "No missing files since $first UTC"
fi
