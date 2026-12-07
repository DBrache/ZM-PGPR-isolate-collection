#!/bin/bash
# Renders one Bandage image per final assembly graph (HPC_ARCHIVE/ZM-isolate-assemblies/gfas, 61 files)
# into reports/bandage/<run_name>.png. Each GFA is copied to a temp folder first; Box is only read.
# Needs /Applications/Bandage.app (0.8.1).   bash cleanup/render_bandage.sh
set -euo pipefail
SRC="$HOME/Library/CloudStorage/Box-Box/Sogin Lab/data_repository/Prj006_Zm_DMBS/archive/processed_data/Diane Brache/HPC_ARCHIVE/ZM-isolate-assemblies/gfas"
DST="$(cd "$(dirname "$0")/.." && pwd)/reports/bandage"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$DST"
for g in "$SRC"/*.gfa; do
  run=$(basename "$g" .gfa)
  cp "$g" "$TMP/g.gfa"
  /Applications/Bandage.app/Contents/MacOS/Bandage image "$TMP/g.gfa" "$DST/$run.png" --height 600 --width 1000 --colour random --names --lengths
  echo "$run $(grep -c '^S' "$TMP/g.gfa")"
done > "$DST/segment_counts.txt"
echo "rendered: $(ls "$DST"/*.png | wc -l | tr -d ' ')"
