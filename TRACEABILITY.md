# Traceability

How every table in `data/` was produced, from which source, and under which decisions and
assumptions. Update this file whenever a source, decision or parser changes.

## Pipeline

```
Box: Sogin Lab/data_repository/Prj006_Zm_DMBS/archive/      (read-only source, see its README.md)
        |  copied by hand on 2026-12-04/05 (small tables and folder listings only)
        v
data-raw/                                                   (never hand-edited)
        |  Rscript cleanup/build_id_reconciliation.R
        v
cleanup/id_reconciliation.csv, id_summary.csv, id_conflicts.md   (+ id_decisions.md, written by hand)
        |  Rscript R/build_tables.R      (validates; writes nothing if validation fails)
        v
data/isolates.csv, genomes.csv, assays.csv, annotations.parquet, papers.csv, vocab.csv
```

What each source is and where it sits on Box: `cleanup/source_inventory.md`.

## Log

| Date | Event |
|---|---|
| 2026-12-04 | Prj006 surveyed. Shell move into `archive/` started, cancelled by Diane (Box sync too slow); `processed_data` left at top level. |
| 2026-12-04 | Sources copied to `data-raw/`. First ID reconciliation: 31 sources, 4,607 names, 477 master IDs, 10 issues raised. |
| 2026-12-05 | Diane completed the archive move in the Box web app. `README.md` written at the top of Prj006; 53 paths checked. |
| 2026-12-05 | Diane ruled on the 10 issues (`cleanup/id_decisions.md`) and approved the ID map: 490 IDs = 477 master list + `ISO-PGPR-S23_0240A` + 12 anemone isolates. |
| 2026-12-05 | `R/build_tables.R` written; first build passed validation. |
| 2026-12-06 | Diane supplied both journal DOIs and confirmed the HPC holds no rhizoSMASH, CheckM2 or extra Prokka output beyond what is on Box. `papers.csv` now has two rows and a `journal` column. Titles, journals and years taken from Crossref. |
| 2026-12-06 | `Brache-Smith sample names and IDs.xlsx` (JGI sample list from Danielle, added by Diane) copied to `data-raw/processed_data/GEBA_IV/`. Compared with `JGI_sample_manifest.csv`: same 163 samples, same GOLD IDs, same 55 IMG taxon IDs. Nothing new, so the build still reads the manifest. |
| 2026-12-06 | Rough Quarto site written at Diane's request for lab review. Pages read only `data/`. Rendered locally; not checked in a browser and not published. |
| 2026-12-06 | PGPT-finder parser added. Source: `PGPfinder_out/tables/gene_counts_sum_with_pathways.txt` (4,657 PGPT entries by 61 genomes). 91,316 rows with a count above zero go into `annotations.parquet` as tool `pgpt_finder`; `feature` is the PGPT ID, `value` the hit count, `evidence` the ontology path (levels 2 to 5). Pipe characters in PGPT names are written as `/`. All 61 sample names resolve to one isolate each. Tool version is not recorded in the output. |
| 2026-12-06 | Committed and pushed to `DBrache/ZM-PGPR-isolate-collection` (public). Site published to GitHub Pages from the `gh-pages` branch: https://dbrache.github.io/ZM-PGPR-isolate-collection/ |
| 2026-12-06 | Full lineages added (`lineage`, `lineage_source`) and shown on the Isolates, Genomes and isolate pages. |
| 2026-12-07 | antiSMASH added. `cleanup/copy_reports.sh` copies the viewable part of each report (`index.html`, `regions.js`, `js/`, `css/`, `images/`) from `antismash/isoNN_consensus_cov/` on Box to `reports/antismash/<run>/`; whole-genome and per-region GenBank files, JSON, EMBL and logs are left on Box. 21 reports for 20 isolates (isolate 87 has `iso87` and `iso87b`; 86 and 229 have only the re-sequenced `b` run). `iso161` has no finished report and is skipped. Regions are parsed from `recordData` in `regions.js` into `annotations.parquet` (tool `antismash`, version 7.1.0 from the report header; `feature` = run:contig.region, `value` = cluster type, `evidence` = position). 386 regions; counts per run match the region `.gbk` files on Box. No known-cluster comparison is present in the reports. Run names map by their number (`iso22` = isolate 22). |
| 2026-12-07 | Metabolic reconstructions added. Source: `~/metage2metabo/recon` on Diane's Mac (not on Box): `recon_stats.tsv` (61 genomes) copied to `data-raw/metage2metabo/recon/`; 61 SBML models copied to `reports/sbml/<isolate_id>.sbml` (215 MB). Tool versions from `m2m_metadata.json` (not copied, it holds local paths): Metage2Metabo 1.6.1, mpwt 0.8.7, padmet 5.0.3, Pathway Tools 29.0, `m2m recon` level 2. Names are `Genus_NNN`; NNN is read as the isolate number. Stats go into `annotations.parquet` (tool `metage2metabo_recon`), models into `reports.csv`. PGDBs and the later community runs are not included. |
| 2026-12-07 | Bandage images added. `cleanup/render_bandage.sh` renders each of the 61 final assembly graphs in `HPC_ARCHIVE/ZM-isolate-assemblies/gfas/` with Bandage 0.8.1 (`Bandage image`, random colours, names and lengths) to `reports/bandage/<run>.png`. **Change from the plan:** the plan named `Autocylcer-Isolate-Assemblies/autocycler-complete/*/autocycler_out/consensus_assembly.gfa`; that folder has mixed layouts and fewer runs, while the HPC archive holds the same final graphs for all 61 genomes under the names used by the manifest. Segment counts are in `reports/bandage/segment_counts.txt`. |
| 2026-12-07 | Pangenome added (unpublished work; Diane: keep every run visible for future lab members). All 11 Panaroo runs under `Panaroo_Pangenome/` are listed in `data/pangenome_runs.csv` with status and Box folder: 6 complete, 1 incomplete (Alpha, stopped before the final graph), 3 failed at input (Moraxella, Paraglaciecola, Shewanella: invalid file extension), 1 never run (Brevi). `cleanup/copy_reports.sh` copies `gene_presence_absence.csv` and `summary_statistics.txt` of complete runs to `reports/pangenome/<run>/`. `All-WGS-Panaroo/gene_presence_absence.csv` is byte-identical to the `ABP_merge` table and is not copied twice. Categories are recomputed from the table with Panaroo's thresholds and agree with each run's `summary_statistics.txt`. Genome columns are isolate numbers (`103`) or `number_runname`; the single all-genome run has isolate 290 twice (`290_QJM3NY_25` and `QJM3NY_25-iso_290_PROKKA_03032025`), kept as two rows with `genome_column`. Outputs: `pangenome_runs.csv`, `pangenome_genomes.csv`, `data/pangenome/<run>_genes.csv`. |
| 2026-12-07 | *Agarivorans* pangenome added (12th run). Panaroo table from `Prokka_Results/prokka_agarivorans/gene_presence_absence.csv` on Box (six genomes: 290, 299, 309, 311, 317, 324; the run sits outside `Panaroo_Pangenome/`). Figures copied unchanged from Diane's iCloud folder `Documents/Code/Pangenome-Panaroo-Pagoo/Agarivorans-Panaroo-Pagoo_files/` to `reports/pangenome/agarivorans/figures/` (3 PNG, 14 SVG; files renamed to web-safe names only). Notebooks `Agarivorans-Panaroo-Pagoo.Rmd`, `All-PGPR-WGS-Panaroo-Pagoo.Rmd`, `gene_ids.csv`, `iaa_auxin_KOs.txt` copied unchanged to `analysis/pangenome_pagoo/`; they read the table from the pre-archive Box path. Not copied: `.RData`, `.Rhistory`, eggNOG annotation file, `representatives.fasta`, unrelated files. Figure titles in `data/pangenome_figures.csv` are read from the SVGs. **Caveat:** per-function labels come from a gene-name list and were not checked (for example `dhaD` under IAA production, `satP` under sulfur oxidation and reduction). |
| 2026-12-07 | Caption correction (Diane): `nodD2_1` in the *Agarivorans* figures is captioned as a LysR-family regulator, not a nodulation gene. Basis: Prokka product name "Nodulation protein D 2" is a homology-based name for LysR-family regulators; the Panaroo table shows three further copies (`nodD2_2`, `nodD2_3`, `group_762`) in all six genomes, and no nodA/B/C/Z. Captions only; the figure files are unchanged. |
| 2026-12-07 | Genome-combination filter and redrawn heatmap (Diane's request). Each `data/pangenome/<run>_genes.csv` gains a `pattern` column: one character per genome (1 present, 0 absent) in the order of that run's rows in `pangenome_genomes.csv`; the build checks its length and that its count of 1s equals `n_genomes`. The Pangenome page uses it for the *Present in* / *Absent from* tick boxes, the *Which isolates* column and the sharing-pattern table. New figure `reports/pangenome/agarivorans/figures/pan_matrix_presence_absence.png`, drawn by `analysis/pangenome_pagoo/pan_matrix_presence_absence.R` from the same Panaroo table (two colours, clusters grouped by pattern, the 4,085 core clusters counted but not drawn). It replaces the original `pan_matrix_heatmap.png` in the summary set; the original (base R `heatmap()`, which rescales each row, hence its two meaningless shades) stays in the gallery with a caption saying so. This is the only figure not produced by the March 2025 notebook. |
| 2026-12-07 | Gene search added (Diane's request). `cleanup/extract_genes.R` reads, for each of the 61 locally sequenced genomes, the Prokka 1.14.6 feature table (`Prokka_Results/prokka-results/<n>/<run>.tsv`; CDS, rRNA, tRNA, tmRNA and misc_RNA rows, dropping the duplicate gene/mRNA rows and repeat regions) and the eggNOG-mapper 2.1.12 annotations (`eggnogmapper_WGS_results/eggnog-out/<n>/<n>.emapper.annotations`; Preferred_name, KEGG_ko, Description; duplicate query rows dropped), joins them on the Prokka locus tag (the start of the eggNOG query name; every eggNOG row matched), and writes `data-raw/genes/<n>.tsv.gz` plus `extract_log.csv`. Folder number `<n>` is taken as the isolate number, as for the rRNA/tRNA summary. The build writes `data/genes/<isolate_id>.csv` (292,091 features), `data/gene_isolates.csv` (61 genomes, with a fixed `position`), `data/gene_catalogue.csv` (8,471 rows: one per type + gene name + product; Prokka's `_1`, `_2` suffixes removed; `per_isolate` is one digit per genome in `position` order, copies capped at 9; EC, COG, eggNOG name are the most common value and `kegg_ko` the three most common, blanked for the catch-all hypothetical/putative protein rows) and `data/ko_catalogue.csv` (6,127 KEGG orthologs; a gene with several KOs counts under each). Multiple KOs are pipe-separated. These gene tables are new files outside the planned schema; they are not in `annotations.parquet` because of their size. New page `genes.qmd`; gene list on the isolate page. Caveat shown on the page: names are annotation-tool calls, for example Prokka names a ParA-family ATPase `nifH` in four genomes (KO K03496), while K02588 (nifH) is found only in the six *Agarivorans*. JGI genomes are not covered. |

## ID decisions

Full wording in `cleanup/id_decisions.md`.

| # | Decision | Decided by |
|---|---|---|
| 1 | Master list has `242` typed in the number column of two rows. The second row is isolate 342 (ID column says `ISO-PGPR-S23_0342`; 342 has its own freezer and viability rows). The second `242` row of `isolate_compartment.csv` is read as 342. A note is written into the isolate's `notes`. | Diane, 2026-12-05 |
| 2 | `iso_372` is listed as isolate 371 in `HPC_ARCHIVE/ZM-isolate-assemblies/file-manifest-GTDB-ID.csv` and 372 everywhere else. **Open.** Built as 0372 (via Prokka `rename_map.txt`), with a FOLLOW-UP note in `notes`. | Open, Diane to check |
| 3 | `b` names (`iso86b`, `iso87b`, `iso229b`) are the same isolates re-sequenced. | Diane |
| 4 | `240A` is its own isolate, `ISO-PGPR-S23_0240A`. | Diane |
| 5 | `NNN-AIP` isolates are Sophia MacVittie's *Exaiptasia diaphana* isolates from the wider Sogin lab collection. They are in the dashboard under their own names with a placeholder project number. | Diane |
| 6 | Compartment comes from `isolate_compartment.csv`. | Diane |
| 7 | Isolates 86 and 380 have genomes, are part of the collection, and are not in the paper. | Diane |
| 8 | Missing freezer locations (453 to 477) stay `NA`. | Diane |
| 9 | Both JGI rows are kept for isolates 160 and 329. | Diane |
| 10 | Genus strings that differ between sources are accepted; the source of the call is recorded. | Diane |

## Changes to the planned schema

| Change | Why |
|---|---|
| `isolates.csv` gains `project_number` | Diane, 2026-12-05: needed to tell collections apart. Seagrass isolates are `Prj006_Zm_DMBS`. Anemone isolates carry the placeholder `PrjTBD_Aip_SM`. |
| `isolates.csv` gains `host_line` | Diane, 2026-12-05: the anemone host line is still to be obtained. All `NA` for now. |
| `genomes.csv` gains `status` | Separates final assemblies, vendor-only assemblies, and each JGI state (released, awaiting 16S confirmation, failed...). |
| `genomes.csv` gains `qc_tool` | Completeness and contamination on hand are from CheckM v1, not CheckM2. `checkm2_version` is `NA` until CheckM2 is run. |
| `isolates.csv` gains `lineage`, `lineage_source` | Diane, 2026-12-06: full taxonomic strings on the Isolates and Genomes pages. |
| New table `reports.csv` (`isolate_id, tool, run_name, label, path`) | One row per per-isolate report or file served from `reports/`. Paths are checked to exist on every build. |
| New tables `pangenome_runs.csv`, `pangenome_genomes.csv`, `data/pangenome/<run>_genes.csv` | Pangenome page and isolate pages. |
| `papers.csv` gains `journal` | Two papers in two journals. |
| `vocab.csv` also covers `project_number` and `taxonomy_source` | Both are validated like `compartment` and `genome_source`. |

## Placeholders and open items

| Item | Where | What is needed |
|---|---|---|
| `PrjTBD_Aip_SM` | `isolates.csv` `project_number`, `vocab.csv` | Sophia's real project number. Change the constant `PRJ_ANEMONE` in `R/build_tables.R` and rebuild. |
| `host_line` | `isolates.csv` | *Exaiptasia diaphana* host line for the 12 anemone isolates. |
| Isolate 372 vs 371 | `notes` of `ISO-PGPR-S23_0372` | Diane to check which isolate the `iso_372` assembly is. |
| MRA paper isolate list | `papers.csv` row 2 | The six isolates (290, 299, 309, 311, 317, 324) are inferred from the run folders in `Jackie_Badillo/Agarivorans_MRA_Assemblies/`. Check against the article's strain table. |
| `ncbi_biosample`, `ncbi_assembly` | `isolates.csv`, all `NA` | Cleanup step 4: BioProject PRJNA1260012 and manuscript Supplementary Table 3. |
| rhizoSMASH, CheckM2 | not in `annotations.parquet` / `genomes.csv` | Never run on the isolates (Diane checked the HPC, 2026-12-06). They would have to be run before they can appear in the dashboard. |
| IMG annotations for released JGI genomes | not downloaded | Cleanup step 4. |
| Migration | whole repo | Diane plans to migrate this project later; project numbers are placeholders until then. |

## isolates.csv, field by field

| Column | Source and rule |
|---|---|
| `isolate_id` | `cleanup/id_summary.csv`. Seagrass: master list `isolate_number`. Anemone: name as used in the 16S tables and JGI. |
| `project_number` | `Prj006_Zm_DMBS`, or the placeholder for `-AIP` isolates. |
| `legacy_ids` | Every other name the isolate has in any of the 31 sources, pipe-separated. |
| `strain_name` | `NA`. No strain designations have been assigned. |
| `genus`, `species`, `taxonomy_source` | First available of: GTDB-Tk call on the local assembly (`gtdbtk_r220`); NCBI BLAST hit in `NCBI_ID_FASTA_PGPR_collection.csv` (`16S_blast_ncbi`); master list genus column (`16S_master_list`); JGI project name (`jgi_submission`). `species` is `NA` when the name is only "sp." or GTDB gives no species. |
| `taxonomy_gtdb` | Full GTDB-Tk lineage, 61 local assemblies only. |
| `lineage`, `lineage_source` | Domain to species, `; ` separated. `gtdbtk_r220`: the genome's own GTDB lineage with rank prefixes removed (61 isolates). `ncbi_taxonomy_by_genus`: the NCBI Taxonomy lineage of the assigned genus, fetched from the NCBI Datasets API by `cleanup/fetch_ncbi_lineage.R` into `data-raw/ncbi_taxonomy/genus_lineage.csv` (2026-12-06). **Assumption:** ranks above genus are looked up from the genus name, not measured, and NCBI and GTDB names can differ for the same group. `NA` when there is no genus or NCBI has no single bacterial genus of that name. |
| `host` | *Zostera marina*; *Exaiptasia diaphana* for `-AIP` (Diane, 2026-12-05). |
| `compartment` | `isolate_compartment.csv` (decision 6). Values other than ZR/ZP/ZE in that file (four stray numbers) become `NA`. |
| `site` | Master list `Metadata` sheet: Bodega Bay, about 38.333446, -123.058785. `NA` for anemone isolates. |
| `sample_id` | Master list `Origin_Plate_Name`. **Assumption:** the origin plate is the closest thing to a sample ID. |
| `date_isolated` | `NA`. The master list gives three collection dates for the whole collection (2023-05-11, 2023-05-24, 2023-06-06) but no date per isolate. |
| `isolation_medium` | Master list `Media Start`, as typed (includes entries such as `PJD OR RS ??`). |
| `isolation_conditions` | Master list `media_type`, as typed (for example `RT-MB`). **Assumption:** this column describes the conditions the isolate was grown under after picking. |
| `isolated_by` | `Sophia MacVittie` for anemone isolates. `NA` for seagrass isolates: plate initials (DB, JB) are not recorded per isolate. |
| `freezer_location` | Master list `FreezeThaw`: `shelf-rack-column-row`. These are positions in the UC Merced freezer; the strains moved to UC Riverside in August 2026 (per the GEBA IV readme). |
| `has_16S` | TRUE if the isolate is in the consolidated Sanger table or the NCBI ID table. |
| `has_genome`, `genome_source` | TRUE if it has local reads/assembly or a **released** JGI genome. Unreleased or failed JGI samples do not count; their state is in `genomes.csv`. |
| `img_taxon_oid` | `JGI_sample_manifest.csv`, released genomes only. |
| `img_genome_id` | **Assumption:** the JGI GOLD analysis project ID (`Ga...`) from the same manifest. |
| `notes` | Master list notes, plus bracketed notes written by the build (dead glycerol stock, decisions 1, 2, 4, 5). |

## Other tables

| Table | Source and rule |
|---|---|
| `genomes.csv` | 61 final Autocycler assemblies from the HPC manifest, with CheckM v1 values and file paths under `HPC_ARCHIVE/ZM-isolate-assemblies/fastas/`. Plus Plasmidsaurus vendor assemblies for re-sequenced runs (86b, 87b, 229b) and for isolates 86 and 380. Plus all 163 JGI samples with their status. `file_path` is relative to `Prj006_Zm_DMBS/` on Box. |
| `assays.csv` | Master list sheet `ASSAY_Isolates`. `value` keeps the code as typed; `result` is TRUE/FALSE where the code is a clear positive/negative and `NA` otherwise (for example `M` = maybe). Medium, replicate, date and tester are not recorded in the sheet. |
| `annotations.parquet` | KEGG KO presence/absence for 61 genomes from manuscript supplement sheet T2 (122 KOs); Prokka tRNA/rRNA counts from `tRNA_rRNA_summary.tsv`. Tool versions are not recorded in those files. |
| `papers.csv` | Two rows. Environmental Microbiome 2026 (10.1186/s40793-026-00980-x), linked to the 201 isolates in supplement sheets T1 and T2. Microbiology Resource Announcements 2025 (10.1128/mra.00577-25), linked to six *Agarivorans* isolates (**assumption**, see open items). |
| `vocab.csv` | Written by `R/build_tables.R`. |

## Validation (runs on every build)

Unique, correctly formatted `isolate_id`; snake_case headers; no blank cells; no Y/N; no pipe
characters outside list columns; `compartment`, `genome_source`, `project_number` and
`taxonomy_source` in `vocab.csv`; ISO dates; every `isolate_id` in a companion table exists in
`isolates.csv`; `has_genome` agrees with `genome_source` and with `genomes.csv`.

## Known gaps in the first build (2026-12-05)

- 182 of 490 isolates have no genus; 36 of those have a 16S sequence but no BLAST hit recorded.
- 45 isolates have no compartment: 28 blank in the source, 4 with stray numbers, 12 anemone isolates, and 240A.
- 38 isolates have no freezer location: 453 to 477, the anemone isolates, and 240A.
