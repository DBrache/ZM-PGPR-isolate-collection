# isolate-collection

Static dashboard/website for a bacterial culture collection: ~400 isolates from *Zostera marina*
and associated sediment/water at Bodega Bay, ~100 with whole genomes, ~55 of those at JGI IMG via
GEBA IV.

## Current phase: rough site for lab review

On 2026-12-06 Diane asked for a rough dashboard to share with the lab. A first Quarto site exists
(`_quarto.yml`, `index/isolates/isolate/genomes/assays/about.qmd`, shared loader `R/site_data.R`).
Isolate detail is one page driven by `?id=`, not one page per isolate. Quarto is installed without
admin rights at `~/opt/quarto-1.11.9/bin/quarto` (not on PATH). Render: `quarto render`.
Published 2026-12-06 (public, with Diane's approval): repo `git@github.com:DBrache/ZM-PGPR-isolate-collection.git`,
site https://dbrache.github.io/ZM-PGPR-isolate-collection/ served from the `gh-pages` branch. After the
first publish, update with `quarto publish gh-pages --no-prompt --no-browser`. Ask Diane before each publish. Plan approved 2026-12-07 (in order): antiSMASH reports, metabolic reconstruction stats + SBML, Bandage images of the final assembly graphs,
Panaroo pangenome page. All four are built; files live under `reports/` (copied by `cleanup/copy_reports.sh`,
images by `cleanup/render_bandage.sh`). The pangenome work is unpublished: label it so, and keep every run listed.
Gene search added 2026-12-07: `cleanup/extract_genes.R` (Prokka + eggNOG-mapper from Box -> `data-raw/genes/`), then the build writes
`data/genes/<isolate_id>.csv`, `gene_isolates.csv`, `gene_catalogue.csv`, `ko_catalogue.csv`; pages `genes.qmd` and the Genes section of `isolate.qmd`. 61 local genomes only.
`analysis/pangenome_pagoo/` holds Diane's Pagoo notebooks, copied unchanged for reuse; the build does not run them.
Deferred until after the build: cleanup step 4
(NCBI/JGI accessions), PGPT-finder parser, isolate 371/372, Sophia's project number, anemone host line.

Keep `TRACEABILITY.md` current: every new source, decision, assumption or schema change goes there.

## Decisions already made

- **Stack:** Quarto static site on GitHub Pages. No server, no Shiny server. Client-side
  interactivity via Observable JS cells (shinylive only as fallback).
- **Audience:** lab-internal first (private repo, render locally, share the rendered folder),
  flip to public later.
- **Version 1 scope:** collection summaries, searchable isolate table, one auto-generated page per
  isolate, and an annotation browser (cross-filtered heatmap + table).
- **Everything is generated from a few tidy tables.** The site is views on those tables. Adding an
  isolate = adding a row, never hand-editing a page.
- **Language:** R/tidyverse for parsing and table building, Quarto for the site.

## Repo layout

```
isolate-collection/
  data/
    isolates.csv          # one row per isolate (master table)
    assays.csv            # long: isolate_id, assay, result, value, unit, medium, replicate, date, tested_by
    genomes.csv           # one row per assembly: isolate_id, assembly_id, source, completeness,
                          #   contamination, size_bp, contigs, n50, gc, checkm2_version, gtdb_version, file_path
    annotations.parquet   # long: isolate_id, tool, tool_version, feature, value, evidence
    papers.csv            # doi, title, journal, year, isolate_ids (pipe-separated)
    reports.csv           # isolate_id, tool, run_name, label, path (files served from reports/)
    vocab.csv             # controlled vocabularies (compartment, genome_source, etc.)
  data-raw/               # copies of source inputs, mirroring source folder names; never hand-edited
  cleanup/                # source inventory, ID reconciliation table, conflict list, and their scripts
  reports/<isolate_id>/   # rhizoSMASH, PGPT-finder HTML outputs, linked/iframed from isolate pages
  R/build_tables.R        # parsers: Prokka, rhizoSMASH, PGPT-finder, GTDB-Tk, CheckM2 -> annotations.parquet / genomes.csv
  R/make_isolate_pages.R  # template -> isolates/<id>.qmd
  index.qmd               # collection summary figures
  isolates.qmd            # DT searchable table
  functions.qmd           # OJS annotation browser
  papers.qmd
  CLAUDE.md
  TRACEABILITY.md         # provenance, decisions, assumptions, open items
  _quarto.yml
```

`data/` holds only generated tables. `data-raw/` and `cleanup/` are additions to the original
layout: inputs are copied into the repo so it does not depend on lab Box access.

## isolates.csv columns

isolate_id, project_number, legacy_ids, strain_name, genus, species, taxonomy_source, taxonomy_gtdb, lineage, lineage_source,
host, host_line, compartment, site, sample_id, date_isolated, isolation_medium, isolation_conditions,
isolated_by, freezer_location, has_16S, has_genome, genome_source, ncbi_biosample,
ncbi_assembly, img_taxon_oid, img_genome_id, notes

`project_number` and `host_line` were added on 2026-12-05. Seagrass isolates are `Prj006_Zm_DMBS`.
Anemone isolates carry the placeholder `PrjTBD_Aip_SM` until Sophia MacVittie's project number is
known; Diane will migrate project numbers later. `genomes.csv` also carries `status` and `qc_tool`.

## Data conventions (enforce these)

- `isolate_id` is canonical, zero-padded, never reused. All other names go in `legacy_ids`,
  pipe-separated.
- snake_case headers; one value per cell except pipe-separated list columns.
- `NA` for unknown, not blank. `TRUE`/`FALSE`, not Y/N. Dates ISO 8601.
- `compartment` and `genome_source` must match `vocab.csv`.
- Keep `genus`/`species` separate from `taxonomy_source` so 16S-only and GTDB calls are
  distinguishable.

## Cleanup phase (do this first, before any site code)

1. Inventory every data source Diane points at: spreadsheets, freezer logs, 16S files, HPC output
   directories for Prokka/rhizoSMASH/PGPT-finder/GTDB-Tk/CheckM2, JGI/IMG exports. Produce a single
   markdown table: source, location, what it contains, which target table it feeds, isolate naming
   scheme used. -> `cleanup/source_inventory.md`
2. Build an ID reconciliation table (legacy_name -> proposed isolate_id) from all sources and flag
   conflicts, duplicates, and isolates present in one source but not others. Do not guess on
   conflicts; list them for Diane to resolve. -> `cleanup/id_reconciliation.csv`,
   `cleanup/id_conflicts.md`
3. Only after Diane approves the ID map: write `R/build_tables.R` to produce `isolates.csv` and the
   companion tables, with a validation step that checks the conventions above.
4. Confirm which of the ~40 JGI genomes have GCA_ accessions (use ncbi-datasets-cli for those) and
   which need the JGI Data Portal API (session token from data.jgi.doe.gov, files restored from
   tape before download).

## ID decisions (2026-12-05)

Full table in `cleanup/id_decisions.md`. In short:

- `isolate_id` for seagrass isolates is `ISO-PGPR-S23_NNNN`, as in the master list (477 isolates).
- `240A` is its own isolate: `ISO-PGPR-S23_0240A`.
- `NNN-AIP` isolates are Sophia MacVittie's *Exaiptasia diaphana* isolates from the wider Sogin lab collection. They appear
  in the dashboard under their own names (`042-AIP`) and are never merged with the seagrass isolate
  of the same number.
- A `b` suffix (`iso87b`) is the same isolate re-sequenced: an extra `genomes.csv` row, not a new isolate.
- `compartment` comes from `isolate_compartment.csv`, not the master list.
- Isolates 86 and 380 have genomes but are not in the paper.
- Missing freezer locations (453 to 477) stay `NA`. Duplicate JGI rows (160, 329) are kept.
- Open: `iso_372` is listed as 371 in the HPC assembly manifest. Diane is checking; do not resolve it.

## Where the source data lives

- Primary source: the published project on lab Box,
  `~/Library/CloudStorage/Box-Box/Sogin Lab/data_repository/Prj006_Zm_DMBS/archive/`
  (its `README.md` one level up maps the contents). Treat it as read-only.
- Most Box files are online-only placeholders; reading or copying one downloads it, recursive
  listings of that folder take many minutes, and moving folders there syncs slowly. Do not move or
  rename anything on Box without asking Diane.
- Small tables and parsed tool summaries are copied into `data-raw/`. FASTQ files and assemblies
  stay on Box and are referenced through `genomes.csv` `file_path`.
- Diane checked the HPC on 2026-12-06: Box has everything. There is no rhizoSMASH, CheckM2 or extra
  Prokka output anywhere; those tools would have to be run. JGI/IMG exports for the GEBA IV genomes still need downloading.

## Reference points

- HiBC (hibc.rwth-aachen.de): closest existing example of the intended layout.
- Li et al. 2025 rhizoSMASH paper and demo site: source of the rCGC annotations and a figure style
  (prevalence by family) to reproduce for this collection.
