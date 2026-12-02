#!/bin/bash

set -e

# Resolve repository root so the script works from any working directory.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Load .env as shell assignments (supports quoted values).
if [ -f "$ROOT/.env" ]; then
    set -a
    source "$ROOT/.env"
    set +a
else
    echo "No .env found at $ROOT/.env"
fi

# Expand leading ~/ in configured paths.
expand_home() {
    case "$1" in
        "~")
            printf '%s\n' "$HOME"
            ;;
        "~/"*)
            printf '%s\n' "$HOME/${1#\~/}"
            ;;
        *)
            printf '%s\n' "$1"
            ;;
    esac
}

SOURCE="$(expand_home "${SHP_SOURCE_DIR:-./}")"
DEST="$(expand_home "${GEOJSON_OUT_DIR:-./gis-output/geojson}")"

LAT="${ORIGIN_LATITUDE:-}"
LON="${ORIGIN_LONGITUDE:-}"

# Normalize trailing slash.
SOURCE="${SOURCE%/}"
DEST="${DEST%/}"

if [ ! -d "$SOURCE" ]; then
    echo "Error: Source directory does not exist: $SOURCE"
    exit 1
fi

SHP_COUNT=$(find "$SOURCE" -type f -iname '*.shp' | wc -l)

if [ "$SHP_COUNT" -eq 0 ]; then
    echo "Error: No .shp files found in $SOURCE"
    exit 1
fi

echo "Found $SHP_COUNT SHP file(s) in $SOURCE"

mkdir -p "$DEST"

echo "Starting SHP to GEOJSON conversion ..."
echo "Origin: $LAT, $LON"

while IFS= read -r -d '' shp_file; do
    # Relative path from source directory.
    relative_path="${shp_file#"$SOURCE"/}"

    # Preserve nested folders in output.
    output_path="$DEST/${relative_path%.*}.json"

    mkdir -p "$(dirname "$output_path")"

    filename="$(basename "${shp_file%.*}")"

    echo "Processing: $filename"

    ogr2ogr -f "GeoJSON" \
        "$output_path" \
        "$shp_file" \
        -t_srs "EPSG:4326" \
        -lco COORDINATE_PRECISION=7

done < <(find "$SOURCE" -type f -iname '*.shp' -print0)

echo "SHP to GEOJSON conversion complete."
echo "Files located in $DEST"
