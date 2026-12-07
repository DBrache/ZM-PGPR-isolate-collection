# GEBA IV — data dictionary

Column definitions for every analysis-relevant sheet in this directory, plus the
JGI-specific vocabulary that is not self-evident. See `file_manifest.csv` for
the files themselves and `README.md` for context.

---

## JGI identifiers and vocabulary

These recur across sheets and are the main source of confusion.

| Term | Meaning |
|---|---|
| **Proposal ID** | The funded JGI proposal. One per project: **504264** here. |
| **Sp Project Id** / `sp_project_id` | **Sequencing Project ID.** One per sample per sequencing attempt — the primary key throughout this directory. 163 of them, `50028xx`–`50030xx`. |
| **Fd Project Id** | **Final Deliverable Project ID.** Groups sequencing projects into a deliverable. Not used for joins here. |
| **Sam Id** | JGI's internal sample (PMO) id, e.g. `452881`. Also the `PMO sample ID` in the plate manifests and the numeric part of the plate `barcode` (`NA00452881`). |
| **Sam Name** / `sam_name` | The submitter's sample name, e.g. `ISO-PGPR-S23_108`. **Not unique** — isolates 160 and 329 each appear twice. Never join on this. |
| **Sp Project Name** / `sp_project_name` | JGI's organism label, `<Genus> <species> <isolate>`, e.g. `Pseudoalteromonas nigrifaciens 108`. The trailing token is the isolate number. |
| `gold_id` | **GOLD Analysis Project ID**, `Ga0697xxx`. Present for all 163 — assignment does not imply release. Browse at `https://gold.jgi.doe.gov/analysis_project?id=<gold_id>`. |
| `img_taxon_oid` | **IMG Taxon Object ID.** Present only once a genome is *released* with assembly and annotation — 55 of 163. The one reliable marker of downloadable data. Browse at `https://img.jgi.doe.gov/cgi-bin/mer/main.cgi?section=TaxonDetail&page=taxonDetail&taxon_oid=<oid>`. |
| **Lib Name** | Sequencing library name, e.g. `LBBCFXV`. Appears only in the June 2026 email. |
| **Sow Lib Creation Specs** | The library type in the statement of work. All 163 were scoped `PacBio Multiplexed 10kb`. |
| **SOW QC Result** | Sample QC verdict against that library type: `Pass` or `Fail`. |
| **Sow Item Qc Fail Mode** | Why sample QC failed: `Poor Quality` (DNA too fragmented) or `Insufficient Material`. |
| **Rescope** | Whether a failed sample can move to a different library type. Either `Can rescope to the PacBio 6-10kb library type` or `Failed`. |
| **Sam Qc Type** | What was measured: `Quantity+Quality+Purity`. |
| **Sam Quality Score** | JGI's DNA integrity score. Higher is better; roughly, the fraction of material above 20 kb. |
| **PacBio 10 kb vs 6–10 kb** | The standard 10 kb library is PCR-free, so the methylation pipeline runs. The 6–10 kb library uses PCR — high-quality assemblies (<10 contigs) but **no methylation data** — and runs in tubes rather than plates, so it moves through a slower queue. |
| **Sample QC vs sequencing QC** | Two distinct gates. *Sample QC* (May 2026) tests the submitted DNA. *Sequencing QC* runs after assembly and includes both assembly contiguity and the 16S identity check that stalled this project. |
| **`file_status`** (Data Portal API) | `PURGED` = on tape, must be restored before download. `RESTORED` = on disk. |

---

## `results/16S_confirmation_table.xlsx` — sheet `16S confirmation`

The deliverable. 68 rows, one per sample awaiting adjudication. Written by
`scripts/16s_confirmation.py`.

| Column | Meaning |
|---|---|
| `sp_project_id` | Sequencing Project ID. |
| `isolate_id` | Isolate number parsed from `jgi_project_name`, e.g. `108`, `087-AIP`. |
| `jgi_project_name` | JGI's organism call for the assembly. |
| `batch_sent` | Which batch JGI returned this in: `2026-09-14` (54) or `2026-10-13` (14). |
| `diane_sanger_27F` / `_1492R` | Closest NCBI match for Diane's own Sanger read with that primer, from isoTAX. |
| `diane_sanger_27F_pct` / `_1492R_pct` | isoTAX percent identity to that match. |
| `self_pct_identity` | **The key figure.** Percent identity of JGI's assembly 16S to Diane's best raw Sanger read *for the same isolate*. |
| `self_aln_len_bp` | Length of that alignment. Short values reflect short Sanger reads, not poor matching. |
| `self_mismatches` / `self_gaps` | Mismatches and gaps in that alignment. |
| `self_read_used` | Which read won: `27F`, `1492R`, or `masterlist`. |
| `best_any_isolate` | The isolate whose reads matched this assembly 16S best, over the whole collection. Equalling `isolate_id` is reassuring; differing is **not** evidence of a swap, because 16S cannot separate isolates of the same species. |
| `best_any_pct_identity` | Identity of that best overall match. |
| `genus_agrees` | Whether the genus in `jgi_project_name` matches Diane's isoTAX genus, allowing the *Pseudomonas*/*Stutzerimonas* synonym. |
| `suggested_call` | `MATCH - release`, `REVIEW`, or `MOOT - already failed`. A suggestion only. |
| `rationale` | Why that call, in one sentence — written to be quotable to JGI. |
| `Decision` | **Empty, for Diane.** Fill with the final call per sample before sending. |

Rows are sorted `REVIEW` first, then `MOOT`, then matches.

### Call thresholds

| Condition | Call |
|---|---|
| `self_pct_identity` ≥ 99.0 | `MATCH - release` |
| 97.0 ≤ identity < 99.0 **and** genus agrees | `MATCH - release` (residual difference is read quality) |
| genus disagrees, not a known synonym | `REVIEW` |
| no alignment ≥ 300 bp to its own isolate | `REVIEW` |
| SPID in {5002997, 5003004, 5003011} | `MOOT - already failed` (JGI failed these on assembly contiguity 2026-10-21; no assembly exists to release) |

---

## `results/16S_mismatch_cause.csv`

Classifies every mismatch in the best self-alignment. Written by
`scripts/mismatch_cause.py`. This is the evidence separating a reference-quality
artifact from a genuine swap.

| Column | Meaning |
|---|---|
| `sp_project_id` | Sequencing Project ID. |
| `best_sanger_read` | The read used, e.g. `iso108__1492R`. |
| `aln_len_bp` | Alignment length. |
| `mismatches_total` | All mismatches. |
| `mismatches_ambiguous_N` | Mismatches where either side is an ambiguous base code (`N`, `R`, `Y`, …) — a base the Sanger trace could not call, not a difference in sequence. |
| `mismatches_real_substitution` | Mismatches between two confidently called, different bases. The only count that could indicate a different organism. |
| `real_substitutions` | Up to 12 as `<assembly>-><sanger>@<alignment position>`. Positions near 1 or near `aln_len_bp` sit in the low-quality read ends. |

---

## `results/JGI_sample_manifest.xlsx`

Sheet `sample manifest`: all 163 sequencing projects. Sheet `status summary`:
the counts. Written by `scripts/build_manifest.py`.

| Column | Meaning |
|---|---|
| `sam_name`, `sp_project_name`, `isolate_id`, `sp_project_id`, `gold_id`, `img_taxon_oid` | As defined above. |
| `status` | Derived, in priority order: `released` (has an IMG OID) → `awaiting_16S_confirmation` → `failed_sequencing` → `failed_sample_QC` → `rescoped_6-10kb` → `in_pipeline`. |
| `blocked_on` | What is actually holding each group up, in plain words. |
| `16S_batch_sent` | `2026-09-14`, `2026-10-13`, or blank. |
| `16S_suggested_call` | Carried over from the confirmation table — Diane's `Decision` if filled, otherwise the suggestion. |
| `16S_self_pct_identity` | Carried over from the confirmation table. |
| `sample_qc_result`, `sample_qc_fail_mode`, `sample_qc_rescope` | From the May 2026 sample QC report. |
| `plate`, `plate_well`, `conc_ng_ul`, `quality_score` | Submission and QC measurements. |
| `local_longread_assembly` | Name of Diane's own Nanopore assembly for this isolate, where one exists (via `../fasta_name_map.csv`). Not JGI data. |
| `img_url`, `gold_url` | Direct links. `img_url` is populated only for released genomes. |

### Status definitions

| `status` | n | Meaning |
|---|---:|---|
| `released` | 55 | Assembly and annotation available on IMG. |
| `awaiting_16S_confirmation` | 65 | Sequenced and assembled; held pending Diane's match/swap call. |
| `in_pipeline` | 17 | Passed sample QC; no release, no 16S request, no failure recorded. |
| `rescoped_6-10kb` | 7 | Failed 10 kb sample QC, rescoped to the 6–10 kb tube queue. |
| `failed_sequencing` | 10 | Failed after sequencing — 7 on quality/contamination (2026-09-14), 3 on assembly contiguity (2026-10-21). |
| `failed_sample_QC` | 9 | Failed sample QC with no rescope option; never sequenced. |

---

## `02_sample_qc/JGI_sample_QC_report_2026-05-12.xlsx`

**Sheet1** — 163 rows, one per sample. Key columns: `Sam Label`, `Fd Project Id`,
`Sp Project Id`, `Sp Project Name`, `Proposal Id`, `SP PI`, `Sp Actual Product`,
`Sp Material Type` (all `gDNA`), `Sam Qc Type`, `Sam Id`, `Sam Name`,
`Day of Sam Qc Date`, `Sam Qc Status`, `Sam Qc Comments` (free text, e.g.
*"~50% (46.1%) of the sample is >20kb"*), `Current Mass` (ng),
`Sam Curr Conc Ngul` (ng/µl), `Sam Curr Vol Ul` (µl), `Sow Lib Creation Specs`,
`SOW QC Result`, `Sow Item Qc Fail Mode`, `Source Container` (all `Plate`),
`Sam Plate Location` (well), `Sam Dna Isolation Method`, `Sam Quality Score`.

**Sheet2** — the 63 failures: `Sp Project Name`, `Sam Name`,
`Sow Item Qc Fail Mode`, `Rescope`.

---

## `03_sequencing_qc_16S/`

`JGI_returned_16S_2026-09-14_n54.xlsx` and `JGI_returned_16S_2026-10-13_n14.xlsx`,
sheet `Brache-Smith`:

| Column | Meaning |
|---|---|
| `PI` | Proposal PI (September file only). |
| `sequencing_project_id` | Sequencing Project ID — joins to `sp_project_id`. |
| `species_name` | JGI's organism call, same form as `Sp Project Name`. |
| `16s_sequence` | **The 16S extracted from JGI's finished assembly**, 1063–1561 bp. The query sequence for adjudication. |

`JGI_sample_SPID_GOLD_IMG_crosswalk.xlsx`, sheet
`Brache-Smith sample names and I` — the authoritative ID crosswalk sent
2026-09-18: `sp_contact`, `sp_project_name`, `sam_name`, `sp_project_id`,
`img_taxon_oid`, `gold_id`.

---

## `04_reference_16S/isoTAX_sanger_16S_results_27F_and_1492R.xlsx`

isoTAX output for the Sanger colony-PCR 16S. Sheets
`02_isoTAX_results_27F` (135 reads) and `02_isoTAX_results_1492R` (175 reads);
191 isolates. Same schema as the `16S_ColonyPCR` sheet of the master list.

| Column | Meaning |
|---|---|
| `input` | Source path of the `.ab1` trace. |
| `warning` | isoTAX quality warning, if any. |
| `date` | Processing date. |
| `filename` | `<isolate>_<primer>`, e.g. `108_27F`, `087-AIP_1492R`. Strip the primer suffix to get the isolate id. |
| `seqs_raw` | Untrimmed basecalls, leading/trailing `N` runs included. |
| `phred_raw`, `Ns_raw`, `length_raw` | Mean Phred, ambiguous-base count, length before trimming. |
| `phred_spark_raw` | Underscore-delimited per-window Phred, for sparkline plots. |
| `seqs_trim` | **Quality-trimmed sequence — the reference used for adjudication.** Median 633 bp. |
| `phred_trim`, `Ns_trim`, `length_trim` | The same metrics after trimming. `Ns_trim > 0` in 90 of 310 reads. |
| `closest_match` | Closest NCBI 16S type strain, with strain in parentheses. |
| `NCBI_acc` | Accession of that match. |
| `ID` | Percent identity to it. |
| `rank_phylum` … `rank_species` | Taxonomy assigned by threshold. |
| `phylum_threshold` … `species_threshold` | Identity cutoffs used per rank (species 98.7, genus 94.5, family 86.5, order 82, class 78.5, phylum 75). |

---

## `01_submission/JGI_submission_metadata_v2_FINAL.xlsx` — sheet `DATA SHEET`

JGI's submission template, 55 columns. Row 1 headers, **row 2 is JGI's worked
example (`Escherichia coli 1234`) and row 3 is per-column instructions — real
data starts at row 4.**

Columns that matter here:

| Column | Meaning |
|---|---|
| `Seq Project ID (No edit)` | Pre-filled Sequencing Project ID. |
| `Seq Project Name (No edit)` | Pre-filled organism label. |
| `Sample ID (No edit)` | Pre-filled JGI sample id. |
| `Sample Name*` | Submitter's name, `ISO-PGPR-S23_*`. |
| `Genus*`, `Species*`, `Strain or cultivar*` | Expected taxonomy. |
| `NCBI Tax ID*` | NCBI taxonomy identifier. |
| `Estimated Genome Size*` | Mb. |
| `GC Content %` | Estimated GC. |
| `Concentration* (ng/ul)`, `Volume* (ul)` | Fluorometric quantification as submitted. |
| `Absorbance 260/280*`, `260/230*` | Purity ratios. |
| `Tube or Plate Label*`, `Sample Container*`, `Plate location (well #)*` | Where the DNA was. Corner wells must be blank. |
| `Sample Format*` | `10 mM Tris-HCl` here. |
| `Is the sample isolated from a single colony or axenic culture?*` | Y/N. |
| **`First ribosomal sequence*`** | **The 16S that sequencing QC compares against — the root cause of the 68 failures.** Median 1394 bp, a Sanger consensus. |
| `First ribosomal sequence type*` | `16S`. |
| `Biosafety Material Category*` | `Bacteria`. |
| `Sample Isolation Method*` | Extraction kit/protocol. |
| `Collection Year/Month/Day*`, `Sample Isolated From*`, `Collection Site or Growth Conditions*`, `Latitude*`, `Longitude*`, `Depth*`, `Elevation*`, `Country*` | Collection metadata. |
| `Seq Project PI Name`, `Seq Project Sample Contact Name`, `Proposal ID` | Pre-filled. |

Other sheets: `INSTRUCTIONS` (JGI's guidance) and `PLATE LOCATIONS` (the
required well-filling order for partial plates).

---

## `01_submission/` plate manifests

`plate_27-810132_shipment_n92.csv`, `plate_27-810133_shipment_corrected_n143.csv`,
and `plate_shipment_corrected_both_plates.xlsx`:

| Column | Meaning |
|---|---|
| `PMO sample ID` | JGI sample id — same as `Sam Id`. |
| `sample name` | `ISO-PGPR-S23_*`. Note the leading space in the raw header and values. |
| `barcode` | JGI tube/well barcode, `NA00<Sam Id>`. |
| `plate name` | `27-810132` or `27-810133`. |
| `plate well` | Well, e.g. `B1`, `G12`. |
| `project name` | Organism label. |
| `sample format` | `10 mM Tris-HCl`. |

Leading spaces are present in both headers and values — strip on read. The
`27-810133` CSV holds two concatenated blocks with a header row in the middle.

`plate_maps_27-810132_and_27-810133.xlsx` carries the same data per plate plus a
visual 8×12 grid of isolate numbers in columns J–V.

---

## `../PGPR Bacterial Isolate Master List.xlsx` (parent directory)

The isolate collection's own record, outside this directory. Sheets relevant
here:

| Sheet | Contents |
|---|---|
| `16S_ColonyPCR` | Sanger 16S per isolate, 129 rows. Same schema as isoTAX plus `Isolate_ID` and `Compartment`. **Used as a secondary reference** in the adjudication — it supplied the winning read for several samples. `Isolate_ID` is float-formatted (`19.0`); strip the trailing `.0`. |
| `Isolate Meta Data` | Master isolate record: `iso_XXXX`, `isolate_number`, `Inoculum Source` (`ZR` = *Z. marina* rhizosphere, `ZP` = phyllosphere), `WGS`, `16S`, `Biological_Replicate`, `Origin_Plate_Name`, media, morphology, `Genus`, IAA assay, glycerol stock status. |
| `WGS_Seq` | Per-isolate sequencing status: `Submitted to JGI GOLD/IMG`, MASH ID and percent, contig count, EzBioCloud and NCBI BLASTn results, `Genome Sequenced? (Y/N)`. |
| `ASSAY_Isolates` | Plant-growth-promotion phenotypes: N fixation, S oxidation, IAA production, P solubilisation, motility, biofilm, catalase. |
| `FreezeThaw`, `Viability` | Stock location and freeze–thaw history. |
| `Field Data`, `Plate Name Metadata`, `Media_Recipes`, `Community`, `PCR Cal` | Collection, plate-naming, media and PCR records. |
