# Build the tidy tables in data/ from the copied sources in data-raw/ and the approved ID map
# in cleanup/id_reconciliation.csv, then validate them against the conventions in CLAUDE.md.
# Run from the repo root:
#   Rscript cleanup/build_id_reconciliation.R   # only when sources or ID decisions change
#   Rscript R/build_tables.R
# Field-by-field provenance and assumptions: TRACEABILITY.md

suppressPackageStartupMessages({
  library(readxl); library(readr); library(dplyr); library(tidyr); library(stringr); library(purrr); library(arrow)
})

raw <- "data-raw"; out <- "data"
dir.create(out, showWarnings = FALSE)
master_xlsx <- file.path(raw, "processed_data/PGPR Bacterial Isolate Master List.xlsx")
supp_xlsx   <- file.path(raw, "processed_data/Manuscript_sheets/Supplements_table_PGPR_Isolates_20260313_updated.xlsx")
box_root    <- "archive"  # file_path values are relative to Sogin Lab/data_repository/Prj006_Zm_DMBS/

PRJ_SEAGRASS <- "Prj006_Zm_DMBS"
PRJ_ANEMONE  <- "PrjTBD_Aip_SM"   # placeholder until Sophia MacVittie's project number is known

rd <- function(...) suppressMessages(read_excel(..., col_types = "text", .name_repair = "unique_quiet"))
rc <- function(...) read_csv(..., col_types = cols(.default = "c"), show_col_types = FALSE)
as_int <- function(x) suppressWarnings(as.integer(round(as.numeric(x))))
canon <- function(n) ifelse(is.na(n), NA_character_, sprintf("ISO-PGPR-S23_%04d", as.integer(n)))
blank_na <- function(x) { x <- str_squish(as.character(x)); ifelse(is.na(x) | x == "", NA_character_, x) }
num_chr <- function(x) str_remove(x, "(?<=^\\d{1,5})\\.0$")

# ---- ID map ----------------------------------------------------------------------------------
rec <- rc("cleanup/id_reconciliation.csv") |> mutate(across(everything(), ~ na_if(.x, "NA")))
summ <- rc("cleanup/id_summary.csv") |> mutate(across(everything(), ~ na_if(.x, "NA")))
id_of <- function(src, name) {
  key <- rec |> filter(source == src) |> distinct(legacy_name, proposed_isolate_id)
  key$proposed_isolate_id[match(num_chr(as.character(name)), key$legacy_name)]
}
all_ids <- summ$proposed_isolate_id
is_aip <- function(id) str_detect(id, "-AIP$")

# ---- sources ---------------------------------------------------------------------------------
meta <- rd(master_xlsx, sheet = "Isolate Meta Data", skip = 2)
names(meta)[c(1, 2, 7, 9, 10, 11, 17, 19)] <-
  c("iso_xxxx", "isolate_number", "origin_plate", "media_type", "media_start", "notes_raw", "genus_16s", "on_glycerol")
meta <- meta |> filter(!is.na(isolate_number)) |> mutate(isolate_id = isolate_number)

ft <- rd(master_xlsx, sheet = "FreezeThaw", skip = 3)
names(ft)[1] <- "n"
ft <- ft |> filter(!is.na(as_int(n))) |>
  transmute(isolate_id = canon(as_int(n)),
            freezer_location = if_else(is.na(Shelf) | is.na(Rack) | is.na(Column) | is.na(Row), NA_character_,
                                       paste(num_chr(Shelf), num_chr(Rack), Column, num_chr(Row), sep = "-")))

comp <- rc(file.path(raw, "PGPR_Culture_Collection/isolate_compartment.csv")) |>
  filter(!is.na(isolate_id)) |>
  # Decision 1: the second "242" row is isolate 342 (number typed twice).
  mutate(n = as_int(isolate_id), n = if_else(n == 242 & duplicated(n), 342L, n)) |>
  transmute(isolate_id = canon(n), compartment)

ncbi <- rc(file.path(raw, "PGPR_Culture_Collection/NCBI_ID_FASTA_PGPR_collection.csv")) |>
  filter(!is.na(isolate_id)) |>
  mutate(id = id_of("NCBI_ID_FASTA_PGPR_collection.csv", isolate_id))
sanger <- rc(file.path(raw, "PGPR_Culture_Collection/consolidated_sanger_sequences_4manuscript.csv")) |>
  filter(!is.na(isolate_id)) |>
  mutate(id = id_of("consolidated_sanger_sequences_4manuscript.csv", isolate_id))

hpc <- rc(file.path(raw, "processed_data/HPC_ARCHIVE/file-manifest-GTDB-ID.csv"))
gtdb <- read_tsv(file.path(raw, "processed_data/GTDBtk/gtdbtk.bac120.summary.tsv"), col_types = cols(.default = "c")) |>
  mutate(isolate_id = id_of("gtdbtk.bac120.summary.tsv", user_genome))
checkm <- read_tsv(file.path(raw, "processed_data/checkM/checkm_qa_results.txt"), col_types = cols(.default = "c"),
                   name_repair = "unique_quiet")
jgi <- rc(file.path(raw, "processed_data/GEBA_IV/JGI_sample_manifest.csv")) |>
  mutate(isolate_id = id_of("JGI_sample_manifest.csv", sam_name))
t1 <- rd(supp_xlsx, sheet = "T1"); t2 <- rd(supp_xlsx, sheet = "T2")
assay_sheet <- rd(master_xlsx, sheet = "ASSAY_Isolates", skip = 1) |> filter(!is.na(Isolate)) |>
  mutate(isolate_id = id_of("master:ASSAY_Isolates", Isolate))
trna <- read_tsv(file.path(raw, "processed_data/Prokka_Results/tRNA_rRNA_summary.tsv"), col_types = cols(.default = "c"))

# ---- vocab.csv -------------------------------------------------------------------------------
vocab <- tribble(
  ~vocabulary, ~value, ~label, ~notes,
  "compartment", "ZR", "Zostera marina rhizosphere", NA,
  "compartment", "ZP", "Zostera marina rhizoplane", NA,
  "compartment", "ZE", "Zostera marina root endosphere", NA,
  "genome_source", "local_nanopore", "Plasmidsaurus Nanopore, assembled in the lab", NA,
  "genome_source", "jgi_img", "JGI GEBA IV PacBio, released on IMG", NA,
  "genome_source", "local_nanopore_and_jgi_img", "Both of the above", NA,
  "project_number", PRJ_SEAGRASS, "Zostera marina root isolate collection (D. Brache-Smith)", NA,
  "project_number", PRJ_ANEMONE, "Exaiptasia diaphana isolates (S. MacVittie), Sogin lab culture collection",
  "PLACEHOLDER: real project number to be confirmed with Sophia",
  "taxonomy_source", "gtdbtk_r220", "GTDB-Tk v2.4.0, reference data r220, on the local assembly", NA,
  "taxonomy_source", "16S_blast_ncbi", "Best NCBI BLAST hit of the Sanger 16S sequence", NA,
  "taxonomy_source", "16S_master_list", "Genus/species typed in the master list from an earlier 16S lookup", NA,
  "taxonomy_source", "jgi_submission", "Name the genome was submitted to JGI under", NA,
  "lineage_source", "gtdbtk_r220", "GTDB lineage of the isolate's own genome", NA,
  "lineage_source", "ncbi_taxonomy_by_genus", "NCBI Taxonomy lineage of the assigned genus (higher ranks looked up, not measured)", NA
)

# ---- isolates.csv ----------------------------------------------------------------------------
split_binomial <- function(x) {
  x <- blank_na(str_replace_all(x, "_", " "))
  genus <- word(x, 1)
  sp <- word(x, 2)
  sp <- ifelse(is.na(sp) | str_detect(sp, "^(sp\\.?|spp\\.?|bacterium|strain)$") | str_detect(sp, "[0-9]"), NA_character_, sp)
  tibble(genus = genus, species = sp)
}

tax_gtdb <- gtdb |> filter(!is.na(isolate_id)) |>
  transmute(isolate_id, taxonomy_gtdb = classification,
            genus = blank_na(str_match(classification, "g__([^;]*)")[, 2]),
            species = blank_na(str_remove(str_match(classification, "s__([^;]*)")[, 2], "^\\S+\\s*")),
            taxonomy_source = "gtdbtk_r220")
tax_ncbi <- ncbi |> filter(!is.na(id), !is.na(blank_na(organism))) |> distinct(id, .keep_all = TRUE) |>
  (\(d) bind_cols(tibble(isolate_id = d$id), split_binomial(d$organism), tibble(taxonomy_source = "16S_blast_ncbi")))()
tax_master <- meta |> filter(!is.na(blank_na(genus_16s))) |>
  (\(d) bind_cols(tibble(isolate_id = d$isolate_id), split_binomial(d$genus_16s), tibble(taxonomy_source = "16S_master_list")))()
tax_jgi <- jgi |> filter(!is.na(isolate_id)) |> distinct(isolate_id, .keep_all = TRUE) |>
  (\(d) bind_cols(tibble(isolate_id = d$isolate_id), split_binomial(d$sp_project_name), tibble(taxonomy_source = "jgi_submission")))()
# Priority: genome-based call, then the manuscript's 16S BLAST call, then the master list, then the JGI name.
taxonomy <- bind_rows(select(tax_gtdb, isolate_id, genus, species, taxonomy_source), tax_ncbi, tax_master, tax_jgi) |>
  filter(!is.na(genus)) |> distinct(isolate_id, .keep_all = TRUE)

# Full lineage: the genome's own GTDB lineage where there is one; otherwise the NCBI Taxonomy lineage of the
# assigned genus (data-raw/ncbi_taxonomy/genus_lineage.csv, written by cleanup/fetch_ncbi_lineage.R).
ncbi_lin <- rc(file.path(raw, "ncbi_taxonomy/genus_lineage.csv")) |> filter(n_matches == "1")
lineage <- taxonomy |> left_join(select(tax_gtdb, isolate_id, taxonomy_gtdb), by = "isolate_id") |>
  left_join(select(ncbi_lin, genus, domain, phylum, class, order, family), by = "genus") |>
  transmute(isolate_id,
    lineage = case_when(
      !is.na(taxonomy_gtdb) ~ str_replace_all(str_remove_all(taxonomy_gtdb, "[dpcofgs]__"), ";", "; "),
      !is.na(phylum) ~ paste(domain, phylum, class, order, family, genus, paste(genus, coalesce(species, "sp.")), sep = "; ")),
    lineage_source = case_when(!is.na(taxonomy_gtdb) ~ "gtdbtk_r220", !is.na(phylum) ~ "ncbi_taxonomy_by_genus"))

local_genome_ids <- summ$proposed_isolate_id[summ$in_wgs_raw %in% "TRUE" | summ$in_61_genome_set %in% "TRUE"]
jgi_released <- jgi |> filter(status == "released", !is.na(isolate_id)) |> distinct(isolate_id, .keep_all = TRUE)

isolates <- tibble(isolate_id = all_ids) |>
  left_join(select(summ, isolate_id = proposed_isolate_id, legacy_ids), by = "isolate_id") |>
  left_join(select(meta, isolate_id, origin_plate, media_type, media_start, notes_raw, on_glycerol), by = "isolate_id") |>
  left_join(taxonomy, by = "isolate_id") |>
  left_join(select(tax_gtdb, isolate_id, taxonomy_gtdb), by = "isolate_id") |>
  left_join(lineage, by = "isolate_id") |>
  left_join(comp, by = "isolate_id") |>
  left_join(ft, by = "isolate_id") |>
  left_join(select(jgi_released, isolate_id, img_taxon_oid, gold_id), by = "isolate_id") |>
  mutate(
    aip = is_aip(isolate_id),
    project_number = if_else(aip, PRJ_ANEMONE, PRJ_SEAGRASS),
    strain_name = NA_character_,
    host = if_else(aip, "Exaiptasia diaphana", "Zostera marina"),
    host_line = NA_character_,
    compartment = if_else(compartment %in% c("ZR", "ZP", "ZE"), compartment, NA_character_),
    site = if_else(aip, NA_character_, "Bodega Bay, California, USA (38.333446, -123.058785)"),
    sample_id = blank_na(origin_plate),
    date_isolated = NA_character_,
    isolation_medium = blank_na(media_start),
    isolation_conditions = blank_na(media_type),
    isolated_by = if_else(aip, "Sophia MacVittie", NA_character_),
    has_16S = isolate_id %in% c(ncbi$id, sanger$id),
    has_local = isolate_id %in% local_genome_ids,
    has_jgi = isolate_id %in% jgi_released$isolate_id,
    has_genome = has_local | has_jgi,
    genome_source = case_when(has_local & has_jgi ~ "local_nanopore_and_jgi_img", has_local ~ "local_nanopore",
                              has_jgi ~ "jgi_img", TRUE ~ NA_character_),
    ncbi_biosample = NA_character_, ncbi_assembly = NA_character_,
    img_genome_id = gold_id,
    notes = blank_na(str_replace_all(paste0(
      coalesce(str_replace_all(notes_raw, "[\r\n]+", " "), ""),
      if_else(on_glycerol %in% "D", " [glycerol stock recorded as dead]", ""),
      if_else(isolate_id == "ISO-PGPR-S23_0342", " [master list number column says 242; ID column says 0342]", ""),
      if_else(isolate_id == "ISO-PGPR-S23_0372", " [FOLLOW-UP: HPC assembly manifest lists this genome as isolate 371]", ""),
      if_else(isolate_id == "ISO-PGPR-S23_0240A", " [no master list row; known from 16S tables and JGI only]", ""),
      if_else(aip, " [anemone isolate from the wider Sogin lab collection; not part of the seagrass root collection]", "")),
      "\\|", "/"))
  ) |>
  select(isolate_id, project_number, legacy_ids, strain_name, genus, species, taxonomy_source, taxonomy_gtdb, lineage, lineage_source, host,
         host_line, compartment, site, sample_id, date_isolated, isolation_medium, isolation_conditions, isolated_by,
         freezer_location, has_16S, has_genome, genome_source, ncbi_biosample, ncbi_assembly, img_taxon_oid,
         img_genome_id, notes) |>
  arrange(is_aip(isolate_id), isolate_id)

# ---- genomes.csv -----------------------------------------------------------------------------
fasta_files <- read_lines(file.path(raw, "dir_listings/processed_data_Diane_Brache_HPC_ARCHIVE_ZM-isolate-assemblies_fastas.txt"))
fasta_for <- function(name) {
  hit <- fasta_files[match(name, str_remove(fasta_files, "\\.(fasta|fa|fna)$"))]
  ifelse(is.na(hit), NA_character_,
         file.path(box_root, "processed_data/Diane Brache/HPC_ARCHIVE/ZM-isolate-assemblies/fastas", hit))
}
cm <- checkm |> transmute(assembly_id = .data[["Bin Id"]], completeness = Completeness, contamination = Contamination,
                          size_bp = .data[["Genome size (bp)"]], contigs = .data[["# contigs   N50"]],
                          n50 = .data[["N50 (contigs)"]], gc = GC)
genomes_local <- hpc |>
  transmute(assembly_id = user_genome,
            isolate_id = coalesce(id_of("HPC_ARCHIVE:file-manifest-GTDB-ID.csv", user_genome),
                                  id_of("Prokka:rename_map.txt", user_genome)),
            source = "local_nanopore", status = "final_assembly") |>
  left_join(cm, by = "assembly_id") |>
  mutate(qc_tool = if_else(is.na(completeness), NA_character_, "checkm1"), checkm2_version = NA_character_,
         gtdb_version = if_else(assembly_id %in% gtdb$user_genome, "r220", NA_character_),
         file_path = fasta_for(assembly_id))
# Vendor assemblies with no final assembly: isolates outside the 61, and re-sequenced ("b") runs.
vendor <- rec |> filter(source == "dir:Plasmidasaurus_Assemblies_Good", !is.na(proposed_isolate_id)) |>
  filter(flag %in% "resequenced" | !proposed_isolate_id %in% genomes_local$isolate_id) |>
  transmute(assembly_id = legacy_name, isolate_id = proposed_isolate_id, source = "local_nanopore",
            status = if_else(flag %in% "resequenced", "vendor_assembly_resequenced", "vendor_assembly_not_in_paper"),
            file_path = file.path(box_root, "raw_data/Whole_Genome/Plasmidasaurus_Assemblies_Good", legacy_name))
genomes_jgi <- jgi |> filter(!is.na(isolate_id)) |>
  transmute(assembly_id = coalesce(gold_id, paste0("JGI_SP_", sp_project_id)), isolate_id, source = "jgi_img",
            status = paste0("jgi_", status), file_path = NA_character_)
genomes <- bind_rows(genomes_local, vendor, genomes_jgi) |>
  group_by(assembly_id) |> mutate(assembly_id = if (n() > 1) paste0(assembly_id, "_", row_number()) else assembly_id) |> ungroup() |>
  select(isolate_id, assembly_id, source, status, completeness, contamination, size_bp, contigs, n50, gc, qc_tool,
         checkm2_version, gtdb_version, file_path) |>
  arrange(isolate_id, assembly_id)

# ---- assays.csv ------------------------------------------------------------------------------
# result: TRUE/FALSE/NA; the raw code from the sheet is kept in value.
assay_spec <- tribble(
  ~col, ~assay, ~true, ~false, ~unit,
  "N_fixing", "nitrogen_fixation_growth", "Y", "N", "code Y/N",
  "N_pH", "nitrogen_fixation_medium_ph_change", NA, NA, "code A=acidic B=basic",
  "S_oxidation", "sulfur_oxidation_growth", "G", "N", "code G=growth N=no growth",
  "S_NOTES", "sulfur_oxidation_ph_change", "A", "O", "code A=acidic O=no pH change",
  "IAA_production", "iaa_production", "P", "N", "code P/N",
  "P_solubility", "phosphate_solubilisation", "Y", "N", "code Y/M=maybe/N",
  "P_sol_notes", "phosphate_solubilisation_strength", NA, NA, "code E=excellent W=weak",
  "motility", "motility", NA, NA, "code as recorded"
)
assays <- pmap_dfr(assay_spec, function(col, assay, true, false, unit) {
  v <- toupper(blank_na(assay_sheet[[col]]))
  tibble(isolate_id = assay_sheet$isolate_id, assay = assay, value = v, unit = unit,
         result = case_when(is.na(v) ~ NA, !is.na(true) & v == true ~ TRUE, !is.na(false) & v == false ~ FALSE, TRUE ~ NA))
}) |>
  filter(!is.na(value), !is.na(isolate_id)) |>
  mutate(medium = NA_character_, replicate = NA_character_, date = NA_character_, tested_by = NA_character_) |>
  select(isolate_id, assay, result, value, unit, medium, replicate, date, tested_by) |>
  arrange(isolate_id, assay)

# ---- annotations.parquet ---------------------------------------------------------------------
ko_cols <- names(t2)[str_detect(names(t2), "^K\\d{5}")]
ann_kegg <- t2 |> mutate(isolate_id = id_of("Supp:T2", Isolate_number)) |>
  select(isolate_id, all_of(ko_cols)) |>
  pivot_longer(-isolate_id, names_to = "col", values_to = "value") |>
  transmute(isolate_id, tool = "eggnog_mapper_kegg", tool_version = NA_character_,
            feature = str_extract(col, "^K\\d{5}"), value = num_chr(value),
            evidence = str_match(col, "\\((.*)\\)\\s*$")[, 2])
ann_prokka <- trna |> mutate(isolate_id = canon(as_int(Isolate))) |>
  select(isolate_id, Unique_tRNA_Count, Total_tRNA_Count, X5S_rRNA, X16S_rRNA) |>
  pivot_longer(-isolate_id, names_to = "feature", values_to = "value") |>
  transmute(isolate_id, tool = "prokka", tool_version = NA_character_,
            feature = recode(feature, Unique_tRNA_Count = "unique_trna_count", Total_tRNA_Count = "total_trna_count",
                             X5S_rRNA = "rrna_5s_count", X16S_rRNA = "rrna_16s_count"),
            value, evidence = "tRNA_rRNA_summary.tsv")
# PGPT-finder (PLaBAse PGPT ontology, DIAMOND hits per genome). Sample names are run names; they are
# resolved through every source in the ID reconciliation and must map to exactly one isolate.
pgpt_raw <- read_tsv(file.path(raw, "processed_data/PGPfinder_out/tables/gene_counts_sum_with_pathways.txt"),
                     col_types = cols(.default = "c"), progress = FALSE) |> filter(!is.na(Lv1))
pgpt_samples <- setdiff(names(pgpt_raw), c("ID", "Lv1", "Lv2", "Lv3", "Lv4", "Lv5", "PGPT_ID"))
pgpt_key <- rec |> filter(legacy_name %in% pgpt_samples, !is.na(proposed_isolate_id), !flag %in% "resequenced") |>
  distinct(legacy_name, proposed_isolate_id)
stopifnot(!anyDuplicated(pgpt_key$legacy_name), all(pgpt_samples %in% pgpt_key$legacy_name))
bar <- function(x) str_replace_all(x, "\\|", "/")
ann_pgpt <- pgpt_raw |>
  pivot_longer(all_of(pgpt_samples), names_to = "sample", values_to = "value") |>
  filter(as.numeric(value) > 0) |>
  transmute(isolate_id = pgpt_key$proposed_isolate_id[match(sample, pgpt_key$legacy_name)],
            tool = "pgpt_finder", tool_version = NA_character_, feature = bar(PGPT_ID), value = num_chr(value),
            evidence = bar(paste(Lv2, Lv3, Lv4, Lv5, sep = " > "))) |>
  distinct()
# antiSMASH 7.1.0 reports copied by cleanup/copy_reports.sh into reports/antismash/<run>/.
# Run names are isoNN or isoNNb (b = re-sequenced run of the same isolate).
as_runs <- list.dirs("reports/antismash", recursive = FALSE, full.names = FALSE)
as_key <- tibble(run_name = as_runs, m = str_match(as_runs, "^iso(\\d+)(b?)$")) |>
  transmute(run_name, isolate_id = canon(as.integer(m[, 2])), reseq = m[, 3] == "b")
stopifnot(!anyNA(as_key$isolate_id))
read_antismash <- function(run) {
  js <- read_file(file.path("reports/antismash", run, "regions.js"))
  body <- str_sub(js, str_locate(js, fixed("var recordData = "))[1, 2] + 1, str_locate(js, fixed("var all_regions = "))[1, 1] - 1)
  recs <- jsonlite::fromJSON(str_remove(str_trim(body), ";$"), simplifyVector = FALSE)
  map_dfr(recs, \(r) map_dfr(r$regions, \(g) tibble(run_name = run, contig = r$seq_id, region = g$idx, type = g$type,
                                                   start = g$start, end = g$end)))
}
as_regions <- map_dfr(as_runs, read_antismash) |> left_join(as_key, by = "run_name")
ann_antismash <- as_regions |>
  transmute(isolate_id, tool = "antismash", tool_version = "7.1.0",
            feature = sprintf("%s:%s.region%03d", run_name, contig, region), value = type,
            evidence = sprintf("%s: %s to %s bp", contig, format(start, big.mark = ",", trim = TRUE), format(end, big.mark = ",", trim = TRUE)))
reports <- as_key |> left_join(count(as_regions, run_name, name = "n"), by = "run_name") |>
  transmute(isolate_id, tool = "antismash", run_name,
            label = paste0("antiSMASH 7.1.0 report, ", coalesce(n, 0L), " regions", if_else(reseq, " (re-sequenced run)", "")),
            path = file.path("reports/antismash", run_name, "index.html")) |>
  arrange(isolate_id, run_name)

# Metabolic reconstructions: metage2metabo 1.6.1 `m2m recon` (Pathway Tools 29.0). Names are Genus_NNN.
m2m <- read_tsv(file.path(raw, "metage2metabo/recon/recon_stats.tsv"), col_types = cols(.default = "c"), progress = FALSE) |>
  mutate(isolate_id = canon(as.integer(str_extract(species, "\\d+$"))))
stopifnot(!anyNA(m2m$isolate_id), !anyDuplicated(m2m$isolate_id))
ann_m2m <- m2m |> pivot_longer(starts_with("nb_"), names_to = "feature", values_to = "value") |>
  transmute(isolate_id, tool = "metage2metabo_recon", tool_version = "1.6.1",
            feature = str_remove(feature, "^nb_"), value, evidence = paste0("recon_stats.tsv: ", species))
reports_sbml <- m2m |> transmute(isolate_id, tool = "metage2metabo_recon", run_name = species,
                                 label = "Metabolic reconstruction (SBML model)", path = file.path("reports/sbml", paste0(isolate_id, ".sbml")))
reports <- bind_rows(reports, reports_sbml) |> arrange(tool, isolate_id, run_name)

# Bandage images of the final assembly graphs (cleanup/render_bandage.sh). File names are the run names of the
# 61 final assemblies, resolved like the PGPT-finder sample names.
bd <- read_delim("reports/bandage/segment_counts.txt", delim = " ", col_names = c("run_name", "segments"), col_types = "ci")
bd_key <- rec |> filter(legacy_name %in% bd$run_name, !is.na(proposed_isolate_id), !flag %in% "resequenced") |>
  distinct(legacy_name, proposed_isolate_id)
stopifnot(!anyDuplicated(bd_key$legacy_name), all(bd$run_name %in% bd_key$legacy_name))
reports_bandage <- bd |> transmute(isolate_id = bd_key$proposed_isolate_id[match(run_name, bd_key$legacy_name)], tool = "bandage", run_name,
                                   label = paste0("Final assembly graph, ", segments, if_else(segments == 1, " segment", " segments")),
                                   path = file.path("reports/bandage", paste0(run_name, ".png")))
reports <- bind_rows(reports, reports_bandage) |> arrange(tool, isolate_id, run_name)

annotations <- bind_rows(ann_kegg, ann_prokka, ann_pgpt, ann_antismash, ann_m2m) |> filter(!is.na(isolate_id), !is.na(value)) |> arrange(isolate_id, tool, feature)

# ---- pangenome (Panaroo) ---------------------------------------------------------------------
# Every Panaroo run found on Box is listed, finished or not. Finished runs have their presence/absence table in
# reports/pangenome/<run>/ (cleanup/copy_reports.sh). Genome columns are isolate numbers, or number_runname.
pan_box <- "archive/processed_data/Diane Brache/Panaroo_Pangenome/"
pan_runs <- tribble(
  ~run, ~label, ~status, ~box_folder, ~notes,
  "all_wgs", "All genomes, single run", "complete", "panaroo-pangenome_WGS", "Panaroo run directly on all genomes (strict clean mode). Isolate 290 was given to this run twice (columns 290_QJM3NY_25 and QJM3NY_25-iso_290_PROKKA_03032025), so it has 62 inputs for 61 genomes.",
  "merge_abp", "All genomes, merged from the three phylum runs", "complete", "panaroo-A-B-P-merge/ABP_merge", "panaroo-merge of Actinomycetota + Bacillota, then + Pseudomonadota. The table in All-WGS-Panaroo/ is an identical copy.",
  "merge_ab", "Actinomycetota + Bacillota, merged", "complete", "panaroo-A-B-P-merge/AB_merge", "Intermediate panaroo-merge of the two phylum runs.",
  "actinomycetota", "Actinomycetota", "complete", "panaroo-pangenome-Actinos/panaroo-results-actino", NA,
  "bacillota", "Bacillota", "complete", "panaroo-pangenome-Bacillus/panaroo-results-Bacillus", NA,
  "pseudomonadota", "Pseudomonadota", "complete", "panaroo-pangenome-Pseudomonadota/panaroo-results-Pseudomona", NA,
  "agarivorans", "Agarivorans (6 genomes)", "complete", "../Prokka_Results/prokka_agarivorans", "Stored outside Panaroo_Pangenome/, next to the Prokka output it was run on. This run is behind the Pagoo figures.",
  "alphaproteobacteria", "Alphaproteobacteria", "incomplete", "panaroo-pangenome-Aplha/panaroo-results-alpha", "Stopped before the final graph; no presence/absence table.",
  "moraxella", "Moraxella group", "failed", "panaroo-pangenome-Moraxella", "Job failed at input (invalid file extension); no results.",
  "paraglaciecola", "Paraglaciecola group", "failed", "panaroo-pangenome-Paraglaciecola", "Job failed at input (invalid file extension); no results.",
  "shewanella", "Shewanella group", "failed", "panaroo-pangenome-Shewanella", "Job failed at input (invalid file extension); no results.",
  "brevibacteria", "Brevibacteria group", "not_run", "panaroo-pangenome-Brevi", "Submission script only; no job output."
) |> mutate(box_folder = str_replace(paste0(pan_box, box_folder), fixed("Panaroo_Pangenome/../"), ""))
read_pan <- function(run) {
  d <- read_csv(file.path("reports/pangenome", run, "gene_presence_absence.csv"), col_types = cols(.default = "c"), progress = FALSE)
  g <- setdiff(names(d), c("Gene", "Non-unique Gene name", "Annotation"))
  # Leading isolate number, or iso_NNN inside the name (one column of the single all-genome run).
  ids <- canon(as.integer(coalesce(str_extract(g, "^\\d+"), str_match(g, "iso_(\\d+)")[, 2])))
  stopifnot(!anyNA(ids), all(ids %in% all_ids))
  pres <- !is.na(as.matrix(d[, g])); n <- rowSums(pres); frac <- n / length(g)
  # pattern: one character per genome (1 present, 0 absent), in the order of this run's rows in pangenome_genomes.csv.
  genes <- tibble(gene = d$Gene, annotation = d$Annotation, n_genomes = n,
                  category = case_when(frac >= 0.99 ~ "core", frac >= 0.95 ~ "soft_core", frac >= 0.15 ~ "shell", TRUE ~ "cloud"),
                  pattern = apply(pres, 1, \(r) paste(as.integer(r), collapse = "")))
  stopifnot(all(nchar(genes$pattern) == length(g)), all(str_count(genes$pattern, "1") == n))
  genomes <- tibble(run = run, isolate_id = ids, genome_column = g, genes = colSums(pres), unique_genes = colSums(pres[n == 1, , drop = FALSE]))
  list(genes = genes, genomes = genomes)
}
pan <- map(set_names(pan_runs$run[pan_runs$status == "complete"]), read_pan)
pangenome_genomes <- map_dfr(pan, "genomes") |> mutate(across(c(genes, unique_genes), as.integer))
pan_counts <- imap_dfr(pan, \(x, run) tibble(run = run, genomes = nrow(x$genomes), total_genes = nrow(x$genes),
  core = sum(x$genes$category == "core"), soft_core = sum(x$genes$category == "soft_core"),
  shell = sum(x$genes$category == "shell"), cloud = sum(x$genes$category == "cloud")))
pangenome_runs <- pan_runs |> left_join(pan_counts, by = "run") |>
  mutate(download = if_else(status == "complete", file.path("reports/pangenome", run, "gene_presence_absence.csv"), NA_character_)) |>
  select(run, label, status, genomes, total_genes, core, soft_core, shell, cloud, download, box_folder, notes)

# Figures made from the Agarivorans run by analysis/pangenome_pagoo/Agarivorans-Panaroo-Pagoo.Rmd (March 2025).
fig_dir <- "reports/pangenome/agarivorans/figures"
svg_title <- function(f) { x <- read_file(f); m <- str_match_all(x, "<text[^>]*>([^<]*)</text>")[[1]][, 2]; str_replace_all(tail(m, 1), "&amp;", "&") }
pangenome_figures <- tibble(file = sort(list.files(fig_dir))) |>
  mutate(run = "agarivorans", path = file.path(fig_dir, file),
         title = case_when(file == "pan_matrix_presence_absence.png" ~ "Gene clusters that differ between the six genomes, grouped by which genomes have them. Redrawn on 2026-12-07 from the Panaroo table by analysis/pangenome_pagoo/pan_matrix_presence_absence.R; the 4,085 clusters found in all six genomes are not drawn.",
                           file == "pan_matrix_heatmap.png" ~ "Original pagoo pan-matrix heatmap from the March 2025 notebook (all 5,344 gene clusters). The two shades of orange come from the plotting function rescaling each row and do not mean anything; use the redrawn figure above the gallery.",
                           file == "nif_heatmap.png" ~ "Presence/Absence of Nitrogen Metabolism Genes (heatmap)",
                           file == "nif_dotplot.png" ~ "Presence/Absence of Nitrogen Metabolism Genes (dot plot)",
                           TRUE ~ map_chr(path, \(f) if (str_detect(f, "svg$")) svg_title(f) else NA_character_)),
         # Caption corrections (Diane, 2026-12-07). The images themselves are unchanged.
         title = case_when(
           file == "plant_growth_genes_nodulation.svg" ~ "LysR-family regulator nodD2_1 (labelled Nodulation in the figure). Prokka gives LysR-family transcriptional regulators the name Nodulation protein D 2; this is not evidence of nodulation. All six genomes carry three other copies.",
           file == "plant_growth_promoting_genes.svg" ~ paste0(title, ". The row labelled Nodulation (nodD2_1) is a LysR-family regulator, not a nodulation gene."),
           TRUE ~ title),
         group = if_else(file %in% c("plant_growth_promoting_genes.svg", "pan_matrix_presence_absence.png", "nif_dotplot.png"), "summary", "gallery")) |>
  select(run, file, title, group, path)

# ---- genes (Prokka 1.14.6 + eggNOG-mapper 2.1.12), for the gene search -------------------------
# Source: data-raw/genes/<isolate number>.tsv.gz, written by cleanup/extract_genes.R from the Box originals.
# Outputs: data/genes/<isolate_id>.csv (every CDS and RNA feature of one genome), data/gene_isolates.csv
# (the genomes covered, in a fixed order) and data/gene_catalogue.csv (one row per distinct type + gene name +
# product, with the number of copies in each genome).
gene_files <- list.files(file.path(raw, "genes"), pattern = "\\.tsv\\.gz$", full.names = TRUE)
genes_all <- map_dfr(gene_files, \(f) read_tsv(f, col_types = cols(.default = "c"), na = "", progress = FALSE) |>
                       mutate(isolate_id = canon(as.integer(str_extract(basename(f), "^\\d+"))))) |>
  transmute(isolate_id, locus_tag, type = ftype, length_bp, gene, product, ec_number, cog,
            kegg_ko = str_replace_all(kegg_ko, ",", "|"), eggnog_name, eggnog_description)
gene_isolates <- genes_all |> group_by(isolate_id) |>
  summarise(features = n(), cds = sum(type == "CDS"), cds_with_gene_name = sum(type == "CDS" & !is.na(gene)),
            cds_with_ko = sum(type == "CDS" & !is.na(kegg_ko)), .groups = "drop") |>
  arrange(isolate_id) |> mutate(position = row_number(), .before = 1)
# Prokka numbers repeated gene names within a genome (lysA_1, lysA_2); the catalogue uses the name without the number.
gkey <- genes_all |> mutate(gene = str_remove(gene, "_\\d+$"))
top1 <- function(col) gkey |> filter(!is.na(.data[[col]])) |> count(type, gene, product, v = .data[[col]]) |>
  group_by(type, gene, product) |> slice_max(n, n = 1, with_ties = FALSE) |> ungroup() |> select(type, gene, product, !!col := v)
top_ko <- gkey |> filter(!is.na(kegg_ko)) |> separate_rows(kegg_ko, sep = "\\|") |> count(type, gene, product, kegg_ko) |>
  group_by(type, gene, product) |> slice_max(n, n = 3, with_ties = FALSE) |> summarise(kegg_ko = paste(kegg_ko, collapse = "|"), .groups = "drop")
gcount <- gkey |> count(type, gene, product, isolate_id, name = "copies")
gene_catalogue <- gcount |> group_by(type, gene, product) |> summarise(n_isolates = n(), copies = sum(copies), .groups = "drop")
gm <- matrix(0L, nrow(gene_catalogue), nrow(gene_isolates))
gm[cbind(match(paste(gcount$type, gcount$gene, gcount$product), paste(gene_catalogue$type, gene_catalogue$gene, gene_catalogue$product)),
         match(gcount$isolate_id, gene_isolates$isolate_id))] <- gcount$copies
# per_isolate: one digit per genome in gene_isolates.csv order; the number of copies, 9 meaning nine or more.
gene_catalogue <- gene_catalogue |> mutate(per_isolate = apply(pmin(gm, 9L), 1, paste, collapse = "")) |>
  left_join(top1("ec_number"), by = c("type", "gene", "product")) |> left_join(top1("cog"), by = c("type", "gene", "product")) |>
  left_join(top_ko, by = c("type", "gene", "product")) |> left_join(top1("eggnog_name"), by = c("type", "gene", "product")) |>
  select(type, gene, product, ec_number, cog, kegg_ko, eggnog_name, n_isolates, copies, per_isolate) |>
  arrange(desc(n_isolates), desc(copies), gene, product) |>
  # The catch-all rows mix thousands of unrelated genes; a "most common" annotation for them means nothing.
  mutate(across(c(ec_number, cog, kegg_ko, eggnog_name), \(x) if_else(is.na(gene) & product %in% c("hypothetical protein", "putative protein"), NA_character_, x)))
# ko_catalogue: one row per KEGG ortholog assigned by eggNOG-mapper, whatever Prokka called the gene. A gene with
# several KOs counts under each. name and description are the most common eggNOG values for that KO.
kkey <- genes_all |> filter(!is.na(kegg_ko)) |> separate_rows(kegg_ko, sep = "\\|")
kcount <- kkey |> count(kegg_ko, isolate_id, name = "copies")
ktop <- function(col) kkey |> filter(!is.na(.data[[col]])) |> count(kegg_ko, v = .data[[col]]) |> group_by(kegg_ko) |>
  slice_max(n, n = 1, with_ties = FALSE) |> ungroup() |> select(kegg_ko, !!col := v)
ko_catalogue <- kcount |> group_by(kegg_ko) |> summarise(n_isolates = n(), copies = sum(copies), .groups = "drop")
km <- matrix(0L, nrow(ko_catalogue), nrow(gene_isolates))
km[cbind(match(kcount$kegg_ko, ko_catalogue$kegg_ko), match(kcount$isolate_id, gene_isolates$isolate_id))] <- kcount$copies
ko_catalogue <- ko_catalogue |> mutate(per_isolate = apply(pmin(km, 9L), 1, paste, collapse = "")) |>
  left_join(ktop("eggnog_name"), by = "kegg_ko") |> left_join(ktop("eggnog_description"), by = "kegg_ko") |>
  left_join(ktop("product") |> rename(prokka_product = product), by = "kegg_ko") |>
  select(kegg_ko, eggnog_name, eggnog_description, prokka_product, n_isolates, copies, per_isolate) |>
  arrange(desc(n_isolates), desc(copies), kegg_ko)

# ---- papers.csv ------------------------------------------------------------------------------
paper_ids <- sort(unique(na.omit(c(id_of("Supp:T1", t1$isolate_id), id_of("Supp:T2", t2$Isolate_number)))))
# MRA isolates: the six run folders in Jackie_Badillo/Agarivorans_MRA_Assemblies/ (QJM3NY_25, _29, _30, _33,
# Z349TD_7, _8), mapped through the ID crosswalk. Not yet checked against the article's own strain table.
mra_ids <- paste0("ISO-PGPR-S23_", c("0290", "0299", "0309", "0311", "0317", "0324"))
papers <- tibble(
  doi = c("10.1186/s40793-026-00980-x", "10.1128/mra.00577-25"),
  title = c("Identification of putative bacterial candidates predicted to promote the growth of the seagrass Zostera marina",
            "Six complete genome sequences of a putative nitrogen-fixing bacteria from the genus Agarivorans sp. isolated from the seagrass, Zostera marina"),
  journal = c("Environmental Microbiome", "Microbiology Resource Announcements"),
  year = c(2026L, 2025L),
  isolate_ids = c(paste(paper_ids, collapse = "|"), paste(mra_ids, collapse = "|")))

# ---- validation ------------------------------------------------------------------------------
problems <- character()
check <- function(ok, msg) if (!isTRUE(ok)) problems <<- c(problems, msg)
tables <- list(isolates = isolates, genomes = genomes, assays = assays, annotations = annotations, papers = papers, vocab = vocab, reports = reports,
               pangenome_runs = pangenome_runs, pangenome_genomes = pangenome_genomes, pangenome_figures = pangenome_figures)
list_cols <- c("legacy_ids", "isolate_ids")

iwalk(tables, function(d, nm) {
  check(all(str_detect(names(d), "^[a-z][a-z0-9_]*$") | names(d) == "has_16S"), paste0(nm, ": headers must be snake_case"))
  chr <- d |> select(where(is.character))
  check(!any(map_lgl(chr, ~ any(!is.na(.x) & str_squish(.x) == ""))), paste0(nm, ": blank cells (use NA)"))
  check(!any(map_lgl(chr, ~ any(.x %in% c("Y", "N", "y", "n", "yes", "no")))) || nm == "assays", paste0(nm, ": Y/N values (use TRUE/FALSE)"))
  not_list <- chr |> select(-any_of(c(list_cols, "taxonomy_gtdb", "lineage", "notes", "evidence", "label", "file_path", "path", "box_folder", "title")))
  check(!any(map_lgl(not_list, ~ any(str_detect(.x, "\\|"), na.rm = TRUE))), paste0(nm, ": pipe character outside a list column"))
})
check(!anyDuplicated(isolates$isolate_id), "isolates: isolate_id not unique")
check(all(str_detect(isolates$isolate_id, "^ISO-PGPR-S23_\\d{4}[A-Z]?$|^\\d{3}-AIP$")), "isolates: isolate_id format")
check(!any(is.na(isolates$isolate_id)), "isolates: missing isolate_id")
check(is.logical(isolates$has_16S) && is.logical(isolates$has_genome) && !anyNA(isolates$has_16S) && !anyNA(isolates$has_genome),
      "isolates: has_16S / has_genome must be TRUE/FALSE")
in_vocab <- function(x, v) all(is.na(x) | x %in% vocab$value[vocab$vocabulary == v])
check(in_vocab(isolates$compartment, "compartment"), "isolates: compartment not in vocab.csv")
check(in_vocab(isolates$genome_source, "genome_source"), "isolates: genome_source not in vocab.csv")
check(in_vocab(isolates$project_number, "project_number"), "isolates: project_number not in vocab.csv")
check(in_vocab(isolates$taxonomy_source, "taxonomy_source"), "isolates: taxonomy_source not in vocab.csv")
check(in_vocab(isolates$lineage_source, "lineage_source"), "isolates: lineage_source not in vocab.csv")
check(all(is.na(isolates$lineage) == is.na(isolates$lineage_source)), "isolates: lineage without lineage_source (or the reverse)")
check(in_vocab(genomes$source, "genome_source"), "genomes: source not in vocab.csv")
check(all(is.na(isolates$taxonomy_source) == is.na(isolates$genus)), "isolates: genus without taxonomy_source (or the reverse)")
check(all(isolates$has_genome == !is.na(isolates$genome_source)), "isolates: has_genome and genome_source disagree")
iso_date <- function(x) all(is.na(x) | str_detect(x, "^\\d{4}-\\d{2}-\\d{2}$"))
check(iso_date(isolates$date_isolated) && iso_date(assays$date), "dates must be ISO 8601")
check(!anyDuplicated(genomes$assembly_id), "genomes: assembly_id not unique")
for (nm in c("genomes", "assays", "annotations", "reports", "pangenome_genomes")) {
  check(all(tables[[nm]]$isolate_id %in% isolates$isolate_id), paste0(nm, ": isolate_id not in isolates.csv"))
  check(!anyNA(tables[[nm]]$isolate_id), paste0(nm, ": missing isolate_id"))
}
check(all(unlist(str_split(papers$isolate_ids, "\\|")) %in% isolates$isolate_id), "papers: isolate_ids not in isolates.csv")
check(all(isolates$isolate_id[isolates$has_genome] %in% genomes$isolate_id), "isolates: has_genome TRUE with no genomes.csv row")
check(all(file.exists(reports$path)), "reports: path does not exist in the repo")
check(all(file.exists(pangenome_figures$path)) && !anyNA(pangenome_figures$title), "pangenome_figures: missing file or title")
check(is.logical(assays$result), "assays: result must be TRUE/FALSE/NA")
check(all(gene_isolates$isolate_id %in% isolates$isolate_id[isolates$has_genome]), "gene_isolates: isolate without a genome")
check(sum(gene_catalogue$copies) == nrow(genes_all) && sum(gm) == nrow(genes_all), "gene_catalogue: copies do not add up to the gene tables")
check(all(nchar(gene_catalogue$per_isolate) == nrow(gene_isolates)) && all(nchar(str_remove_all(gene_catalogue$per_isolate, "0")) == gene_catalogue$n_isolates), "gene_catalogue: per_isolate does not match gene_isolates")
check(all(str_detect(ko_catalogue$kegg_ko, "^K\\d{5}$")) && all(nchar(ko_catalogue$per_isolate) == nrow(gene_isolates)) &&
        all(nchar(str_remove_all(ko_catalogue$per_isolate, "0")) == ko_catalogue$n_isolates), "ko_catalogue: bad KO id or per_isolate")
check(!any(str_detect(c(genes_all$product, genes_all$gene), "\\|"), na.rm = TRUE), "genes: pipe character in gene or product")

if (length(problems)) {
  cat("VALIDATION FAILED; nothing written:\n", paste0(" - ", problems, collapse = "\n"), "\n", sep = "")
  quit(status = 1)
}

# ---- write -----------------------------------------------------------------------------------
write_csv(isolates, file.path(out, "isolates.csv"), na = "NA")
write_csv(genomes, file.path(out, "genomes.csv"), na = "NA")
write_csv(assays, file.path(out, "assays.csv"), na = "NA")
write_csv(papers, file.path(out, "papers.csv"), na = "NA")
write_csv(vocab, file.path(out, "vocab.csv"), na = "NA")
write_csv(reports, file.path(out, "reports.csv"), na = "NA")
write_csv(pangenome_runs, file.path(out, "pangenome_runs.csv"), na = "NA")
write_csv(pangenome_genomes, file.path(out, "pangenome_genomes.csv"), na = "NA")
write_csv(pangenome_figures, file.path(out, "pangenome_figures.csv"), na = "NA")
dir.create(file.path(out, "pangenome"), showWarnings = FALSE)
iwalk(pan, \(x, run) write_csv(x$genes, file.path(out, "pangenome", paste0(run, "_genes.csv")), na = "NA"))
write_csv(gene_isolates, file.path(out, "gene_isolates.csv"), na = "NA")
write_csv(gene_catalogue, file.path(out, "gene_catalogue.csv"), na = "NA")
write_csv(ko_catalogue, file.path(out, "ko_catalogue.csv"), na = "NA")
dir.create(file.path(out, "genes"), showWarnings = FALSE)
genes_all |> group_by(isolate_id) |> group_walk(\(x, k) write_csv(x, file.path(out, "genes", paste0(k$isolate_id, ".csv")), na = "NA"))
write_parquet(annotations, file.path(out, "annotations.parquet"))

cat("Validation passed.\n")
cat(sprintf("isolates.csv      %d rows (%d %s, %d %s)\n", nrow(isolates), sum(isolates$project_number == PRJ_SEAGRASS), PRJ_SEAGRASS,
            sum(isolates$project_number == PRJ_ANEMONE), PRJ_ANEMONE))
cat(sprintf("  has_16S %d | has_genome %d | compartment known %d | genus known %d | freezer_location known %d\n",
            sum(isolates$has_16S), sum(isolates$has_genome), sum(!is.na(isolates$compartment)), sum(!is.na(isolates$genus)),
            sum(!is.na(isolates$freezer_location))))
print(count(isolates, genome_source)); print(count(isolates, taxonomy_source)); print(count(isolates, lineage_source)); print(count(isolates, compartment))
cat(sprintf("genomes.csv       %d rows\n", nrow(genomes))); print(count(genomes, source, status))
cat(sprintf("assays.csv        %d rows, %d isolates\n", nrow(assays), n_distinct(assays$isolate_id)))
cat(sprintf("annotations       %d rows, %d isolates\n", nrow(annotations), n_distinct(annotations$isolate_id))); print(count(annotations, tool))
cat(sprintf("papers.csv        %d papers, %d isolates\n", nrow(papers), length(unique(c(paper_ids, mra_ids)))))
cat("local genomes with no file_path:", sum(genomes$source == "local_nanopore" & is.na(genomes$file_path)), "\n")
cat(sprintf("reports.csv       %d reports\n", nrow(reports))); print(count(reports, tool))
cat(sprintf("genes             %d features in %d genomes; gene_catalogue.csv %d rows; ko_catalogue.csv %d rows\n", nrow(genes_all), nrow(gene_isolates), nrow(gene_catalogue), nrow(ko_catalogue)))
print(as.data.frame(select(pangenome_runs, run, status, genomes, total_genes, core, soft_core, shell, cloud)))
