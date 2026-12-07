#!/bin/bash
# Copies the viewable part of each antiSMASH report from Box into reports/antismash/<run_name>/.
# Leaves out the whole-genome .gbk/.json/.embl, logs and per-region .gbk files. Reads Box only.
#   bash cleanup/copy_reports.sh
set -euo pipefail
SRC="$HOME/Library/CloudStorage/Box-Box/Sogin Lab/data_repository/Prj006_Zm_DMBS/archive/processed_data/Diane Brache/antismash"
DST="$(cd "$(dirname "$0")/.." && pwd)/reports/antismash"
mkdir -p "$DST"
for d in "$SRC"/*_consensus_cov; do
  [ -d "$d" ] || continue
  run=$(basename "$d" _consensus_cov)
  if [ ! -f "$d/index.html" ] || [ ! -f "$d/regions.js" ]; then echo "$run NO_REPORT"; continue; fi
  mkdir -p "$DST/$run"
  cp "$d/index.html" "$d/regions.js" "$DST/$run/"
  for sub in js css images svg; do [ -d "$d/$sub" ] && cp -R "$d/$sub" "$DST/$run/"; done
  echo "$run $(ls "$d" | grep -c 'region[0-9]*\.gbk$' || true)"
done > "$DST/region_gbk_counts.txt"
cat "$DST/region_gbk_counts.txt"

# Metabolic reconstructions (metage2metabo recon, run on Diane's Mac): stats table to data-raw/, one SBML
# model per isolate to reports/sbml/<isolate_id>.sbml. Source names are Genus_NNN (NNN = isolate number).
M2M="$HOME/metage2metabo/recon"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$ROOT/data-raw/metage2metabo/recon" "$ROOT/reports/sbml"
# m2m_metadata.json is not copied (it holds local paths); tool versions are recorded in TRACEABILITY.md.
cp "$M2M/recon_stats.tsv" "$ROOT/data-raw/metage2metabo/recon/"
for f in "$M2M"/sbml/*.sbml; do
  n=$(basename "$f" .sbml | sed -E 's/^.*_([0-9]+)$/\1/')
  cp "$f" "$ROOT/reports/sbml/$(printf 'ISO-PGPR-S23_%04d' "$((10#$n))").sbml"
done
echo "sbml: $(ls "$ROOT/reports/sbml" | wc -l | tr -d ' ') files"
