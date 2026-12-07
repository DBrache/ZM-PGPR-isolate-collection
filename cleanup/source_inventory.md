# Source inventory

Cleanup step 1. Every source found for the culture collection, as of 2026-12-04.

Locations are relative to `Sogin Lab/data_repository/Prj006_Zm_DMBS/` on lab Box, in that folder's
original layout. On 2026-12-05 everything was moved under `Prj006_Zm_DMBS/archive/`, so prefix each
location with `archive/`. "Copied" means a copy is in this repo under `data-raw/`.

`P/` abbreviates `processed_data/Diane Brache/`.

## Isolate records, freezer, assays

| Source | Location | Contains | Feeds | Naming scheme | Copied |
|---|---|---|---|---|---|
| Master list, sheet `Isolate Meta Data` | `P/PGPR Bacterial Isolate Master List.xlsx` (live version: Google Sheet linked in `ReadMe_Prj006_Zm_DMBS.docx`) | 477 isolates: compartment, origin plate, media, notes, photo links, morphology, 16S sequence, genus, IAA, glycerol status, viability | isolates.csv | `ISO-PGPR-S23_0001` plus bare number column | yes |
| Master list, sheet `FreezeThaw` | same workbook | Shelf / rack / column / row and freeze-thaw counts, 452 isolates | isolates.csv (`freezer_location`) | bare number | yes |
| Master list, sheet `Viability` | same workbook | Viability, glycerol streak, PCR status, 454 isolates | isolates.csv (`notes`), possibly assays.csv | bare number | yes |
| Master list, sheet `ASSAY_Isolates` | same workbook | 109 isolates: N fixation, S oxidation, IAA, P solubilisation, motility, biofilm, catalase, taxonomy columns | assays.csv | bare number | yes |
| Master list, sheet `WGS_Seq` | same workbook | 62 rows: MASH ID, contigs, EzBioCloud and BLAST hits, sequencing flags | genomes.csv, isolates.csv (`has_genome`) | bare number | yes |
| Master list, sheet `16S_ColonyPCR` | same workbook | 205 isolates: raw/trimmed Sanger stats, closest match, rank calls | isolates.csv (16S taxonomy) | bare number | yes |
| Master list, sheets `Metadata`, `Field Data`, `Plate Name Metadata`, `Media_Recipes`, `Community` | same workbook | Project description, 2023-06-06 field trip, plate-name key, media recipes | isolates.csv (`site`, `sample_id`, `date_isolated`, `isolation_medium`), vocab.csv | plate names | yes |
| Compartment table | `PGPR_Culture_Collection/isolate_compartment.csv` | Compartment per isolate, 477 rows (plus blank rows) | isolates.csv (`compartment`), vocab.csv | bare number | yes |
| Assay matrices | `P/Manuscript_sheets/Assays.xlsx`, `Assay_vs_Genomes.xlsx`, `isotate_assay_0_1.csv` | 0/1 assay results beside KEGG gene presence for the 61 genomes | assays.csv | bare number | yes |
| Assay summaries | `P/Assay_Results/*.xlsx`, `Isolates_Positive_*.csv` | N-fixing, sulfur and secretion-system phenotype/genotype summaries | assays.csv, annotations.parquet | `Genus species_isoNNN` | xlsx only |
| Manuscript supplement | `P/Manuscript_sheets/Supplements_table_PGPR_Isolates_20260313_updated.xlsx` | T1 16S IDs (201), T2 GTDB + KEGG (61), T3 CheckM + topology/plasmids (61), T4 RNAs, T5 KO summary, T6 assays + KEGG | papers.csv, genomes.csv, annotations.parquet, assays.csv | bare number; T3 also `iso_22` | yes |

## 16S

| Source | Location | Contains | Feeds | Naming scheme | Copied |
|---|---|---|---|---|---|
| Consolidated Sanger table | `PGPR_Culture_Collection/consolidated_sanger_sequences_4manuscript.csv` | 1,568 reads/consensus rows for 344 isolates: primer, date, trimmed sequence, QC, organism, accession | isolates.csv (`has_16S`, 16S taxonomy) | bare number; `NNN-AIP`; `240A` | yes |
| BLAST ID table | `PGPR_Culture_Collection/NCBI_ID_FASTA_PGPR_collection.csv` (+ `.xlsx`) | Best 16S sequence, NCBI hit, accession, % identity, from-WGS flag; 343 isolates | isolates.csv (`genus`, `species`, `taxonomy_source`) | bare number; `NNN-AIP`; `240A` | yes |
| 16S FASTAs | `PGPR_Culture_Collection/sequences_for_blast.fasta`, `wgs_16S_sequences.fasta` | Sequences behind the table above | reference only | bare number | no |
| Raw Sanger traces | `raw_data/16S_iso_identification/All_16S_sanger_PGPR_ab1/` and dated run folders beside it | 308 `.ab1` traces plus per-run folders (2023-04 to 2025-10) | reference only | `ISO-PGPR_S23_0001`, `PGPR_ISO_16S_92`, `16S27F_PGPR_ISO_0228`, `16S_pgpr_ISO_0204` | listing |
| 16S from genomes | `P/WGS-16S-barrnap-fastas/` | barrnap 16S per assembly | isolates.csv (16S from WGS) | run IDs, `isoNN` | listing |

## Genomes (local, Plasmidsaurus Nanopore)

| Source | Location | Contains | Feeds | Naming scheme | Copied |
|---|---|---|---|---|---|
| Raw reads | `raw_data/Whole_Genome/` (`All-fastq_gz/`, run folders, zips) | FASTQ for 63 isolates across runs QJM3NY, Z349TD (rerun), 63XJN7, MSGPD8, Brache_V2M, Brache_W6J | genomes.csv (`file_path`) | `QJM3NY_18`, `63XJN7_1_ISO-PGPR-S23-121`, `isoNN_raw_reads`, `isoNNb` | listing |
| Plasmidsaurus assemblies | `raw_data/Whole_Genome/Plasmidasaurus_Assemblies_Good/`, `..._Fail/` | Vendor assemblies and reports; `coverage_summary.tsv`. Good: 63 isolates. Fail: 161, 226, 250, 361 | genomes.csv | `QJM3NY_10_PGPRiso_127`, `Brache_V2M_9b_iso229`, `Z349TD_9_rerun_PGPRiso_361_37` | listing, coverage table |
| Final assemblies | `P/HPC_ARCHIVE/ZM-isolate-assemblies/` (`fastas/`, `gfas/`, `1-readme`, `file-manifest-GTDB-ID.csv`) | 61 Autocycler assemblies as of 2025-02-28, with manifest mapping run name -> isolate number + GTDB-Tk | genomes.csv, isolates.csv (`taxonomy_gtdb`) | run IDs and `iso_NN` -> number | manifest, readme |
| Autocycler working folders | `P/Autocylcer-Isolate-Assemblies/` | Intermediate, cleaned and reoriented assemblies | genomes.csv (`file_path`, if these are the final versions) | not inspected | no |
| Run name -> taxon name | `P/fasta_name_map.csv` (duplicate in `Manuscript_sheets/`) | 61 rows | ID crosswalk | `QJM3NY_18` -> `Rossellomorea_sp_nov_230` | yes |
| CheckM | `P/checkM/checkm_qa_results.txt` | CheckM (v1) completeness, contamination, size, contigs, N50, GC for 61 | genomes.csv | run IDs + number | yes |
| GTDB-Tk | `P/WGS-analysis/GTDB-classify-WGS/`, `P/GTDBtk-skipani-results/` | bac120 summaries, 61 genomes (database release to be confirmed from logs) | genomes.csv (`gtdb_version`), isolates.csv | run IDs | summaries |
| BUSCO, fastANI | `P/Busco/`, `P/fastANI/` | Combined BUSCO table; ANI output | genomes.csv (optional) | not inspected | no |
| Other people's assemblies | `processed_data/Jackie_Badillo/`, `processed_data/Saray Maeda/`, `Agarivorans-290-fasta/` | Agarivorans MRA assemblies, CURE and PGPR genomes, isolate 290 assembly | genomes.csv (if distinct from the 61) | not inspected | no |

## Annotations

| Source | Location | Contains | Feeds | Naming scheme | Copied |
|---|---|---|---|---|---|
| Prokka | `P/Prokka_Results/prokka-results/` (61 folders), `All-WGS-gff/`, `isolate_prokka_faa/`, `rename_map.txt`, `tRNA_rRNA_summary.tsv` | Per-genome Prokka output; rRNA/tRNA summary | annotations.parquet; per-genome `.tsv` feature tables -> `data/genes/`, gene catalogues (2026-12-07) | bare number folders; `.faa` by run ID | map, summary |
| PGPT-finder (PGPg_finder) | `P/PGPfinder_out/` (`*_diamond.txt`, `tables/`, `figures/`) | DIAMOND hits and gene-count tables for 61 | annotations.parquet, reports/ | run IDs, `iso_NN` | listing |
| eggNOG-mapper / KEGG | `P/eggnogmapper_WGS_results/`, `P/KeggDecoder/`, `Manuscript_sheets/Supplementary_Table4_PGPR_gene_presence.csv` | eggNOG output, KEGG presence/absence matrices, KEGG-Decoder | annotations.parquet | not inspected in detail | Table 4 only |
| antiSMASH | `P/antismash/` | 22 runs (19 isolates incl. `b` variants; includes 161 and 380, which are outside the 61) | annotations.parquet, reports/ | `isoNN_consensus_cov`, `isoNNb` | listing |
| Panaroo | `P/Panaroo_Pangenome/`, `P/All-WGS-Panaroo/`, `P/WGS-analysis/panaroo-*` | Pangenomes by clade | not in v1 scope | not inspected | no |
| Metage2Metabo | `ZM_PGPR_paper/zenodo_upload/` (`m2m_*`), `ZM_PGPR_paper/scripts/Fig4_MinCom_selection/` | SBML for 61, reconstruction stats, MinCom results | not in v1 scope | not inspected | no |
| rhizoSMASH | not on disk | No rhizoSMASH output found anywhere in Prj006 | annotations.parquet, reports/ | - | never run on the isolates (Diane, 2026-12-06) |
| CheckM2 | not on disk | Only CheckM v1 found | genomes.csv (`checkm2_version`) | - | never run (Diane, 2026-12-06); needs running |
| Extra Prokka / other annotations | HPC (not on disk) | Diane: "the HPC may have some prokka and other annotations" | annotations.parquet | - | none exist beyond Box (Diane, 2026-12-06) |

## JGI / GEBA IV

| Source | Location | Contains | Feeds | Naming scheme | Copied |
|---|---|---|---|---|---|
| Sample manifest | `P/GEBA_IV/results/JGI_sample_manifest.csv` | 163 sequencing projects: SP ID, GOLD ID, IMG taxon OID, status, QC, plate/well, IMG and GOLD URLs. 55 released | genomes.csv, isolates.csv (`img_taxon_oid`, `img_genome_id`, `genome_source`) | `ISO-PGPR-S23_111` (unpadded), `042-AIP`, `ISO-PGPR-S23_240A` | yes |
| Submission metadata | `P/GEBA_IV/01_submission/JGI_submission_metadata_v2_FINAL.xlsx` | Genus/species/strain, NCBI tax ID, isolation metadata as submitted | isolates.csv | sample names as above | yes |
| 16S confirmation | `P/GEBA_IV/results/16S_confirmation_table.csv` | Evidence for the 68 samples held on 16S identity | genomes.csv (status) | as above | yes |
| README, data dictionary, file manifest | `P/GEBA_IV/README.md`, `DATA_DICTIONARY.md`, `file_manifest.csv` | Project status, timeline, column definitions | reference | - | dictionary, manifest |
| IMG genome and annotation exports | not on disk | Assemblies and annotations for the 55 released genomes | genomes.csv, annotations.parquet | IMG taxon OID | to download (cleanup step 4) |
| NCBI accessions | not on disk as a table | BioProject PRJNA1260012 (SRA) per the manuscript; per-genome accessions are in manuscript Supplementary Table 3 | isolates.csv (`ncbi_biosample`, `ncbi_assembly`), genomes.csv | - | to compile (cleanup step 4) |

## Publications and community data (context, not per-isolate)

| Source | Location | Contains | Feeds | Naming scheme | Copied |
|---|---|---|---|---|---|
| Manuscript | `ZM_PGPR_paper/` | "Identification of bacterial candidates that promote the growth of the seagrass Zostera marina" (docx/pdf, figures); Zenodo 10.5281/zenodo.19102533; github.com/DBrache/ZM_PGPR | papers.csv | - | no |
| Zenodo deposit | `ZM_PGPR_paper/zenodo_upload/` | ASV table, taxonomy, sample metadata, 16S FASTAs, M2M outputs | papers.csv | - | no |
| Compartment 16S community | `raw_data/Compartments_nanopore/`, `P/NanoASV_*`, `P/Compartment_Analysis/`, `P/glomed_tree_metadata.xlsx` | Nanopore 16S amplicons by compartment; ASV abundance | not in v1 scope (possible "abundance in the field" figure) | barcodes, SeqCoast IDs | metadata xlsx |

## Naming schemes seen

| Scheme | Example | Where |
|---|---|---|
| Canonical, zero-padded | `ISO-PGPR-S23_0121` | Master list `isolate_number` |
| Bare number | `121`, `121.0` | Most tables, Prokka folders |
| JGI sample name | `ISO-PGPR-S23_121` | GEBA IV |
| Plasmidsaurus sample name | `63XJN7_1_ISO-PGPR-S23-121` | Reads, assemblies, annotation outputs |
| Run ID only | `QJM3NY_18`, `Z349TD_9` | Reads, PGPT-finder, `.faa`, GTDB-Tk; needs crosswalk |
| Run ID + isolate | `QJM3NY_10_PGPRiso_127`, `Brache_V2M_9_iso229` | Plasmidsaurus assembly folders |
| `iso` prefix | `iso_22`, `iso229`, `iso229b` | Early runs, antiSMASH, HPC manifest |
| Taxon + number | `Rossellomorea_sp_nov_230`, `Brevibacterium casei_iso361` | Tree labels, assay summaries |
| Sanger trace names | `ISO-PGPR_S23_0001`, `PGPR_ISO_16S_92`, `16S27F_PGPR_ISO_0228` | `.ab1` files |
| Other collection | `042-AIP` | 16S tables, GEBA IV |
