#!/usr/bin/env bash
# Compress the screenshots from scripts/demo/screenshots.tape into
# docs/assets/screenshots/ (256-color PNGs; terminal screenshots have few
# colors, so this is visually lossless and about 3x smaller).
#
# Usage (from the repo root): ./scripts/demo/optimize.sh [source dir]
# Needs ImageMagick (`magick`).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="${1:-/tmp/codeart-demo/shots}"
DEST="$ROOT/docs/assets/screenshots"
mkdir -p "$DEST"

for f in "$SRC"/*.png; do
  name="$(basename "$f")"
  magick "$f" -strip -dither None -colors 256 -define png:compression-level=9 "PNG8:$DEST/$name"
  printf '%-22s %6s -> %6s\n' "$name" "$(du -h "$f" | cut -f1)" "$(du -h "$DEST/$name" | cut -f1)"
done
