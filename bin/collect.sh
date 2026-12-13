#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

DATE=$(date -u +%Y-%m-%d)
TIME=$(date -u +%H%M)
OUTPUT="raw/$DATE/$TIME.json"

if [ -e "$OUTPUT" ]; then
    echo "File already exists: $OUTPUT"
    exit 1
fi

mkdir -p .tmp
TEMP_DIR=$(mktemp -d ".tmp/collect.XXXXXX")
trap 'rm -r -- "$TEMP_DIR"' EXIT

USER_AGENT="GuyDanProject/1.0 (Dan Inbar; dan.inbar@post.runi.ac.il; +https://github.com/guyn1414/guydan_project) curl"

fetch_data() {
    local url="$1"
    local filename="$2"
    local status

    status=$(curl -sS -L \
        --retry 3 \
        --retry-delay 5 \
        --max-time 60 \
        --user-agent "$USER_AGENT" \
        --output "$TEMP_DIR/$filename" \
        --write-out '%{http_code}' \
        "$url")

    if [ "$status" != "200" ]; then
        echo "HTTP error: $status" >&2
        exit 1
    fi

    if [ ! -s "$TEMP_DIR/$filename" ] || \
       ! jq -e . "$TEMP_DIR/$filename" > /dev/null; then
        echo "Invalid or empty JSON: $filename" >&2
        exit 1
    fi
}

fetch_data \
'https://api.tfl.gov.uk/Occupancy/BikePoints/BikePoints_1,BikePoints_2' \
'bikes.json'

fetch_data \
'https://api.tfl.gov.uk/line/mode/tube/status' \
'tube.json'

fetch_data \
'https://api.open-meteo.com/v1/forecast?latitude=51.51&longitude=-0.13&current=temperature_2m,precipitation,wind_speed_10m' \
'weather.json'

fetch_data \
'https://api.tfl.gov.uk/Road/all/Status' \
'roads.json'

jq -n \
--slurpfile bikes "$TEMP_DIR/bikes.json" \
--slurpfile tube "$TEMP_DIR/tube.json" \
--slurpfile weather "$TEMP_DIR/weather.json" \
--slurpfile roads "$TEMP_DIR/roads.json" \
'{
    bikes: $bikes[0],
    tube: $tube[0],
    weather: $weather[0],
    roads: $roads[0]
}' > "$TEMP_DIR/sample.json"

jq -e '
    (.bikes | type == "array" and length == 2) and
    (.tube | type == "array" and length == 11) and
    (.roads | type == "array" and length > 0) and
    (.weather.current | type == "object")
' "$TEMP_DIR/sample.json" > /dev/null

mkdir -p "raw/$DATE"
mv "$TEMP_DIR/sample.json" "$OUTPUT"

echo "Saved: $OUTPUT"
