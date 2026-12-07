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

# Panaroo pangenome runs: the gene presence/absence table and summary of every run that finished,
# to reports/pangenome/<run>/ (served as downloads and read by the build).
PAN="$HOME/Library/CloudStorage/Box-Box/Sogin Lab/data_repository/Prj006_Zm_DMBS/archive/processed_data/Diane Brache/Panaroo_Pangenome"
copy_pan() {  # run_name, folder relative to Panaroo_Pangenome
  mkdir -p "$ROOT/reports/pangenome/$1"
  cp "$PAN/$2/gene_presence_absence.csv" "$ROOT/reports/pangenome/$1/"
  [ -f "$PAN/$2/summary_statistics.txt" ] && cp "$PAN/$2/summary_statistics.txt" "$ROOT/reports/pangenome/$1/" || true
}
copy_pan all_wgs            panaroo-pangenome_WGS
# All-WGS-Panaroo/gene_presence_absence.csv is byte-identical to the ABP_merge table (md5 checked 2026-12-07); not copied twice.
copy_pan actinomycetota     panaroo-pangenome-Actinos/panaroo-results-actino
copy_pan bacillota          panaroo-pangenome-Bacillus/panaroo-results-Bacillus
copy_pan pseudomonadota     panaroo-pangenome-Pseudomonadota/panaroo-results-Pseudomona
copy_pan merge_ab           panaroo-A-B-P-merge/AB_merge
copy_pan merge_abp          panaroo-A-B-P-merge/ABP_merge
echo "pangenome: $(ls "$ROOT/reports/pangenome" | wc -l | tr -d ' ') runs"

# --- Agarivorans pangenome (Panaroo run stored outside Panaroo_Pangenome/) and its Pagoo figures and notebooks ---
AGA="$HOME/Library/CloudStorage/Box-Box/Sogin Lab/data_repository/Prj006_Zm_DMBS/archive/processed_data/Diane Brache/Prokka_Results/prokka_agarivorans"
PAGOO="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Documents/Code/Pangenome-Panaroo-Pagoo"
ROOT="${ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
FIG="$ROOT/reports/pangenome/agarivorans/figures"
mkdir -p "$FIG" "$ROOT/analysis/pangenome_pagoo"
cp "$AGA/gene_presence_absence.csv" "$ROOT/reports/pangenome/agarivorans/"
F="$PAGOO/Agarivorans-Panaroo-Pagoo_files"
cp "$F/figure-html/unnamed-chunk-2-1.png" "$FIG/pan_matrix_heatmap.png"
cp "$F/figure-html/unnamed-chunk-6-1.png" "$FIG/nif_heatmap.png"
cp "$F/figure-html/unnamed-chunk-7-1.png" "$FIG/nif_dotplot.png"
for s in "$F"/*.svg; do
  n=$(basename "$s" | tr 'A-Z' 'a-z' | sed -E 's/&//g; s/[^a-z0-9._]+/_/g; s/_+/_/g; s/_\.svg$/.svg/')
  cp "$s" "$FIG/$n"
done
cp "$F/plant_growth_genes_nitrogen_fixation_-_iron/sulfu_cluster.svg" "$FIG/plant_growth_genes_fe_s_cluster.svg"
# Notebooks and their small inputs only; nothing else from that folder.
cp "$PAGOO/Agarivorans-Panaroo-Pagoo.Rmd" "$PAGOO/All-PGPR-WGS-Panaroo-Pagoo.Rmd" "$PAGOO/gene_ids.csv" "$PAGOO/iaa_auxin_KOs.txt" "$ROOT/analysis/pangenome_pagoo/"
echo "agarivorans figures: $(ls "$FIG" | wc -l | tr -d ' ')"
