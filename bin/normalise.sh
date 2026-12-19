#!/bin/bash
# Merge every sample in raw/YYYY-mm-dd/HHMM.json into one table: data/dataset.csv
# One row per docking station per sample; columns as defined in SOURCE.md (section 3).
# Running it twice on the same raw files gives exactly the same file.
set -euo pipefail

cd "$(dirname "$0")/.."

OUTPUT="data/dataset.csv"

# (a) delete the previous result, if it exists
rm -f "$OUTPUT"
mkdir -p data

HEADER="sample_time_utc,station_id,station_name,bikes_available,standard_bikes,ebikes,empty_docks,total_docks,temperature_c,precipitation_mm,wind_speed_kmh,weather_time_utc,tube_lines_not_good,tube_bakerloo_status,tube_central_status,tube_circle_status,tube_district_status,tube_hammersmith_city_status,tube_jubilee_status,tube_metropolitan_status,tube_northern_status,tube_piccadilly_status,tube_victoria_status,tube_waterloo_city_status,roads_not_good"

# (b) jq turns each sample file into 2 CSV rows (one per station), sort orders them
#     by time and station so the output never depends on the order files are read.
{
    echo "$HEADER"
    find raw -type f -name '*.json' -print0 \
    | xargs -0 --no-run-if-empty jq -r '
        # sample time from the file path: raw/2026-11-17/1601.json -> 2026-11-17T16:01
        (input_filename
            | capture("(?<d>[0-9]{4}-[0-9]{2}-[0-9]{2})/(?<h>[0-9]{2})(?<m>[0-9]{2})\\.json$")
            | "\(.d)T\(.h):\(.m)") as $time

        # status text of each Tube line, several statuses joined with " | "
        | (.tube | map({ key: .id,
                         value: ([.lineStatuses[].statusSeverityDescription] | join(" | ")) })
                 | from_entries) as $line

        | ([.tube[] | select(any(.lineStatuses[]; .statusSeverity != 10))] | length) as $tube_not_good
        | ([.roads[] | select(.statusSeverity != "Good")] | length) as $roads_not_good
        | .weather.current as $w

        | .bikes[]
        | [ $time,
            .id, .name,
            .bikesCount, .standardBikesCount, .eBikesCount, .emptyDocks, .totalDocks,
            $w.temperature_2m, $w.precipitation, $w.wind_speed_10m, $w.time,
            $tube_not_good,
            $line["bakerloo"], $line["central"], $line["circle"], $line["district"],
            $line["hammersmith-city"], $line["jubilee"], $line["metropolitan"],
            $line["northern"], $line["piccadilly"], $line["victoria"], $line["waterloo-city"],
            $roads_not_good ]
        | @csv
    ' \
    | LC_ALL=C sort
} > "$OUTPUT"

echo "Saved: $OUTPUT ($(($(wc -l < "$OUTPUT") - 1)) rows)"
