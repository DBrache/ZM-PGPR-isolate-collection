# Cleanup step 2: ID reconciliation.
# Reads the copied sources in data-raw/ and writes, in cleanup/:
#   id_reconciliation.csv   one row per legacy name per source -> proposed isolate_id
#   id_summary.csv          one row per proposed isolate_id: legacy names, presence per source
#   compartment_by_source.csv, genus_by_source.csv   side-by-side values for conflict review
#   id_conflicts.md         everything that needs a decision; nothing is resolved here
# Run from the repo root: Rscript cleanup/build_id_reconciliation.R

suppressPackageStartupMessages({
  library(readxl); library(readr); library(dplyr); library(tidyr); library(stringr); library(purrr)
})

raw <- "data-raw"
out <- "cleanup"
master_xlsx <- file.path(raw, "processed_data/PGPR Bacterial Isolate Master List.xlsx")
supp_xlsx   <- file.path(raw, "processed_data/Manuscript_sheets/Supplements_table_PGPR_Isolates_20260313_updated.xlsx")

canon <- function(n) ifelse(is.na(n), NA_character_, sprintf("ISO-PGPR-S23_%04d", as.integer(n)))
as_int <- function(x) suppressWarnings(as.integer(round(as.numeric(x))))
rd <- function(...) suppressMessages(read_excel(..., col_types = "text", .name_repair = "unique_quiet"))
rc <- function(...) read_csv(..., col_types = cols(.default = "c"), show_col_types = FALSE)

# ---- name parser -----------------------------------------------------------------------------
# Returns number, suffix and the rule that matched. A name with no embedded isolate number
# (Plasmidsaurus run IDs such as QJM3NY_18) gets rule "run_id" and is resolved by crosswalk below.
strip_ext <- function(x) {
  x |>
    str_remove("\\.(ab1|html|embl|gff|faa|fa|txt|log|fasta\\.fai|fasta|fastq\\.gz|fastq)$") |>
    str_remove("_report$") |>
    str_remove("_raw_reads$") |>
    str_remove("_consensus_cov(_antismash)?$") |>
    str_remove("_(proteins|diamond)$") |>
    str_remove("(_16S)+$") |>
    str_remove("(-test)?[-_]autocycler-analysis$")
}

parse_one <- function(name) {
  x <- strip_ext(name)
  r <- function(n, s = "", rule) tibble(number = as_int(n), suffix = s, parse_rule = rule)
  m <- str_match(x, "ISO-PGPR[-_]S23[-_](\\d+)([A-Za-z]?)(_\\d+)?$")
  if (!is.na(m[1])) return(r(m[2], paste0(m[3], ifelse(is.na(m[4]), "", paste0("|rerun", m[4]))), "ISO-PGPR-S23"))
  m <- str_match(x, "PGPRiso_(\\d+)(_\\d+)?$")
  if (!is.na(m[1])) return(r(m[2], ifelse(is.na(m[3]), "", paste0("|trailing", m[3])), "run_PGPRiso"))
  m <- str_match(x, "Brache_[A-Z0-9]+_\\d+(b?)_iso(\\d+)$")
  if (!is.na(m[1])) return(r(m[3], m[2], "Brache_run_iso"))
  m <- str_match(x, "^(\\d+)-AIP$")
  if (!is.na(m[1])) return(r(m[2], "-AIP", "AIP"))
  m <- str_match(x, "^iso_?(\\d+)([a-z]?)$")
  if (!is.na(m[1])) return(r(m[2], m[3], "iso"))
  m <- str_match(x, "^(\\d+)(\\.0)?$")
  if (!is.na(m[1])) return(r(m[2], "", "bare_number"))
  m <- str_match(x, "^(\\d+)([A-Za-z])$")
  if (!is.na(m[1])) return(r(m[2], m[3], "number_letter"))
  m <- str_match(x, "(?i)^(16S[0-9A-Z]*_)?pgpr_iso_(16S_)?(\\d+)$")
  if (!is.na(m[1])) return(r(m[4], "", "sanger_ab1"))
  m <- str_match(x, "^(\\d+)_(27F|1492R|8F)(_[A-H]\\d+)?$")
  if (!is.na(m[1])) return(r(m[2], "", "sanger_ab1"))
  m <- str_match(x, "^(QJM3NY|Z349TD|63XJN7|MSGPD8)_\\d+$")
  if (!is.na(m[1])) return(r(NA, "", "run_id"))
  m <- str_match(x, "^[A-Z][A-Za-z]+_.+_(\\d+)$")
  if (!is.na(m[1])) return(r(m[2], "", "taxon_number"))
  r(NA, "", "unparsed")
}
parse_names <- function(x) map_dfr(x, parse_one)

obs <- function(source, legacy_name, stated_number = NA, compartment = NA, taxon = NA) {
  tibble(source, legacy_name = str_remove(as.character(legacy_name), "(?<=^\\d{1,5})\\.0$"), stated_number = as_int(stated_number),
         compartment = as.character(compartment), taxon = as.character(taxon)) |>
    filter(!is.na(legacy_name), legacy_name != "")
}
listing <- function(file, source, keep = ".") {
  x <- read_lines(file.path(raw, "dir_listings", file))
  x <- unique(strip_ext(x[str_detect(x, keep)]))
  obs(source, x)
}

# ---- sources ---------------------------------------------------------------------------------
meta <- rd(master_xlsx, sheet = "Isolate Meta Data", skip = 2)
names(meta)[c(1, 2, 3, 4, 17)] <- c("iso_xxxx", "isolate_number", "inoculum_source", "wgs", "genus_16s")
meta <- filter(meta, !is.na(iso_xxxx) | !is.na(isolate_number))

assay <- rd(master_xlsx, sheet = "ASSAY_Isolates", skip = 1) |> filter(!is.na(Isolate))
col1 <- function(sheet, skip) {
  x <- rd(master_xlsx, sheet = sheet, skip = skip, col_names = FALSE)[[1]]
  x[!is.na(as_int(x))]
}
cpcr <- rd(master_xlsx, sheet = "16S_ColonyPCR")

comp <- rc(file.path(raw, "PGPR_Culture_Collection/isolate_compartment.csv")) |> filter(!is.na(isolate_id))
ncbi <- rc(file.path(raw, "PGPR_Culture_Collection/NCBI_ID_FASTA_PGPR_collection.csv")) |> filter(!is.na(isolate_id))
sanger <- rc(file.path(raw, "PGPR_Culture_Collection/consolidated_sanger_sequences_4manuscript.csv")) |> filter(!is.na(isolate_id))
jgi <- rc(file.path(raw, "processed_data/GEBA_IV/JGI_sample_manifest.csv"))
hpc <- rc(file.path(raw, "processed_data/HPC_ARCHIVE/file-manifest-GTDB-ID.csv"))
ren <- read_delim(file.path(raw, "processed_data/Prokka_Results/rename_map.txt"), delim = " ",
                  col_names = c("name", "number"), col_types = "cc")
fmap <- read_csv(file.path(raw, "processed_data/fasta_name_map.csv"), col_names = c("name", "taxon_name"), col_types = "cc")
checkm <- read_tsv(file.path(raw, "processed_data/checkM/checkm_qa_results.txt"), col_types = cols(.default = "c"),
                   name_repair = "unique_quiet")
gtdb <- read_tsv(file.path(raw, "processed_data/GTDBtk/gtdbtk.bac120.summary.tsv"), col_types = cols(.default = "c"))
t1 <- rd(supp_xlsx, sheet = "T1"); t2 <- rd(supp_xlsx, sheet = "T2")
t3 <- rd(supp_xlsx, sheet = "T3"); t6 <- rd(supp_xlsx, sheet = "T6_WGS_Assays_KEGG")

gtdb_genus <- function(x) str_match(x, "g__([^;]*)")[, 2]

all_obs <- bind_rows(
  obs("master:Isolate Meta Data", meta$isolate_number, meta$iso_xxxx, meta$inoculum_source, meta$genus_16s),
  obs("master:FreezeThaw", col1("FreezeThaw", 4)),
  obs("master:Viability", col1("Viability", 5)),
  obs("master:ASSAY_Isolates", assay$Isolate, compartment = assay$Compartment, taxon = assay$Genus),
  obs("master:WGS_Seq", col1("WGS_Seq", 1)),
  obs("master:16S_ColonyPCR", cpcr$Isolate_ID, compartment = cpcr$Compartment, taxon = cpcr$rank_genus),
  obs("isolate_compartment.csv", comp$isolate_id, compartment = comp$compartment),
  obs("NCBI_ID_FASTA_PGPR_collection.csv", ncbi$isolate_id, taxon = word(ncbi$organism, 1)),
  obs("consolidated_sanger_sequences_4manuscript.csv", unique(sanger$isolate_id)),
  obs("JGI_sample_manifest.csv", jgi$sam_name, jgi$isolate_id, taxon = word(jgi$sp_project_name, 1)),
  obs("HPC_ARCHIVE:file-manifest-GTDB-ID.csv", hpc$user_genome, hpc$Isolate_number, taxon = gtdb_genus(hpc$classification)),
  obs("Prokka:rename_map.txt", ren$name, ren$number),
  obs("fasta_name_map.csv:run_name", fmap$name, str_extract(fmap$taxon_name, "\\d+$")),
  obs("fasta_name_map.csv:taxon_name", fmap$taxon_name),
  obs("checkm_qa_results.txt", checkm[[1]], checkm[[2]]),
  obs("gtdbtk.bac120.summary.tsv", gtdb$user_genome, taxon = gtdb_genus(gtdb$classification)),
  obs("Supp:T1", t1$isolate_id, taxon = word(t1[["organism NCBI"]], 1)),
  obs("Supp:T2", t2$Isolate_number, compartment = t2$Compartment, taxon = gtdb_genus(t2[["GTDB-tK classification"]])),
  obs("Supp:T3", t3[["Bin Id"]], t3[[2]]),
  obs("Supp:T6", t6$isolate_number),
  listing("raw_data_Whole_Genome_Plasmidasaurus_Assemblies_Good.txt", "dir:Plasmidasaurus_Assemblies_Good", "^(QJM|Z349|63X|MSG|Brache)"),
  listing("raw_data_Whole_Genome_Plasmidasaurus_Assemblies_Fail.txt", "dir:Plasmidasaurus_Assemblies_Fail"),
  listing("raw_data_Whole_Genome_All-fastq_gz.txt", "dir:All-fastq_gz"),
  listing("raw_data_Whole_Genome.txt", "dir:Whole_Genome(fastq)", "\\.fastq(\\.gz)?$"),
  listing("processed_data_Diane_Brache_PGPfinder_out.txt", "dir:PGPfinder_out", "_(proteins|diamond)"),
  listing("processed_data_Diane_Brache_antismash.txt", "dir:antismash", "^iso"),
  listing("processed_data_Diane_Brache_Prokka_Results_prokka-results.txt", "dir:prokka-results", "^\\d+$"),
  listing("processed_data_Diane_Brache_Prokka_Results_All-WGS-gff.txt", "dir:All-WGS-gff"),
  listing("processed_data_Diane_Brache_Prokka_Results_isolate_prokka_faa.txt", "dir:isolate_prokka_faa"),
  listing("processed_data_Diane_Brache_WGS-16S-barrnap-fastas.txt", "dir:WGS-16S-barrnap-fastas", "_16S\\.fasta$"),
  listing("raw_data_16S_iso_identification_All_16S_sanger_PGPR_ab1.txt", "dir:All_16S_sanger_PGPR_ab1", "\\.ab1$")
)

parsed <- bind_cols(all_obs, parse_names(all_obs$legacy_name))

# ---- crosswalk for run IDs with no embedded isolate number ------------------------------------
# Evidence: Plasmidsaurus folder names (QJM3NY_10_PGPRiso_127) plus every table that states a number.
run_key <- function(x) str_extract(x, "(QJM3NY|Z349TD|63XJN7|MSGPD8)_\\d+")
xwalk_evidence <- parsed |>
  mutate(run = run_key(str_remove(legacy_name, "^Fail_?")), n = coalesce(number, stated_number)) |>
  filter(!is.na(run), !is.na(n)) |>
  distinct(run, n, source)
xwalk <- xwalk_evidence |>
  group_by(run) |>
  summarise(numbers = paste(sort(unique(n)), collapse = "|"), n_distinct = n_distinct(n),
            evidence = paste(unique(paste0(source, "=", n)), collapse = "; "), .groups = "drop")
xwalk_ok <- xwalk |> filter(n_distinct == 1) |> transmute(run, xwalk_number = as_int(numbers))

rec <- parsed |>
  mutate(run = if_else(parse_rule == "run_id", run_key(legacy_name), NA_character_)) |>
  left_join(xwalk_ok, by = "run") |>
  mutate(
    resolved_number = coalesce(number, xwalk_number),
    resolved_by = case_when(!is.na(number) ~ "embedded", !is.na(xwalk_number) ~ "crosswalk", TRUE ~ "unresolved"),
    letter = str_remove(suffix, "\\|.*$"),
    # Decisions from Diane, 2026-12-05 (see cleanup/id_decisions.md)
    flag = case_when(
      letter == "-AIP" ~ "other_collection_AIP",            # anemone isolates, kept under their own names
      letter == "b" ~ "resequenced",                        # same isolate, second sequencing run
      letter == "A" ~ "distinct_isolate_240A",              # kept as its own isolate
      resolved_by == "unresolved" ~ "unresolved",
      source == "master:Isolate Meta Data" & legacy_name == "ISO-PGPR-S23_0342" ~ "master_number_typo",
      !is.na(stated_number) & stated_number != resolved_number ~ "FOLLOW_UP_name_vs_stated_number",
      TRUE ~ ""),
    proposed_isolate_id = case_when(
      flag == "other_collection_AIP" ~ strip_ext(legacy_name),
      flag == "distinct_isolate_240A" ~ paste0(canon(resolved_number), letter),
      flag %in% c("unresolved", "FOLLOW_UP_name_vs_stated_number") ~ NA_character_,
      TRUE ~ canon(resolved_number))
  ) |>
  select(source, legacy_name, proposed_isolate_id, resolved_number, suffix, parse_rule, resolved_by,
         stated_number, flag, compartment, taxon)

write_csv(rec, file.path(out, "id_reconciliation.csv"), na = "NA")

# ---- per-isolate summary ---------------------------------------------------------------------
src_group <- function(s) case_when(
  s == "master:Isolate Meta Data" ~ "in_master",
  s == "master:FreezeThaw" ~ "in_freezer_log",
  s %in% c("master:ASSAY_Isolates", "Supp:T6") ~ "in_assays",
  s %in% c("master:16S_ColonyPCR", "NCBI_ID_FASTA_PGPR_collection.csv", "consolidated_sanger_sequences_4manuscript.csv",
           "Supp:T1", "dir:All_16S_sanger_PGPR_ab1") ~ "in_16S",
  s %in% c("dir:Plasmidasaurus_Assemblies_Good", "dir:All-fastq_gz", "dir:Whole_Genome(fastq)") ~ "in_wgs_raw",
  s == "dir:Plasmidasaurus_Assemblies_Fail" ~ "in_wgs_failed",
  s %in% c("HPC_ARCHIVE:file-manifest-GTDB-ID.csv", "gtdbtk.bac120.summary.tsv", "checkm_qa_results.txt", "Supp:T2",
           "Supp:T3", "fasta_name_map.csv:run_name") ~ "in_61_genome_set",
  str_detect(s, "prokka|Prokka|gff") ~ "in_prokka",
  s == "dir:PGPfinder_out" ~ "in_pgpfinder",
  s == "dir:antismash" ~ "in_antismash",
  s == "JGI_sample_manifest.csv" ~ "in_jgi",
  TRUE ~ NA_character_)

good <- rec |> filter(!is.na(proposed_isolate_id)) |> mutate(grp = src_group(source))
presence <- good |> filter(!is.na(grp)) |> distinct(proposed_isolate_id, grp) |> mutate(v = TRUE) |>
  pivot_wider(names_from = grp, values_from = v, values_fill = FALSE)
summary_tbl <- good |>
  group_by(proposed_isolate_id) |>
  summarise(legacy_ids = paste(sort(unique(legacy_name[legacy_name != proposed_isolate_id])), collapse = "|"),
            n_sources = n_distinct(source), .groups = "drop") |>
  left_join(presence, by = "proposed_isolate_id") |>
  left_join(distinct(transmute(jgi, proposed_isolate_id = case_when(str_detect(isolate_id, "AIP") ~ isolate_id, str_detect(isolate_id, "[A-Z]$") ~ paste0(canon(as_int(str_extract(isolate_id, "\\d+"))), str_extract(isolate_id, "[A-Z]$")), TRUE ~ canon(as_int(isolate_id))), jgi_status = status, img_taxon_oid), proposed_isolate_id, .keep_all = TRUE),
            by = "proposed_isolate_id") |>
  arrange(proposed_isolate_id)
write_csv(summary_tbl, file.path(out, "id_summary.csv"), na = "NA")

# ---- side-by-side compartment and genus ------------------------------------------------------
wide <- function(col) good |>
  filter(!is.na(.data[[col]]), .data[[col]] != "") |>
  group_by(proposed_isolate_id, source) |>
  summarise(v = paste(sort(unique(.data[[col]])), collapse = "/"), .groups = "drop") |>
  pivot_wider(names_from = source, values_from = v) |>
  rowwise() |>
  mutate(n_distinct_values = n_distinct(na.omit(c_across(-proposed_isolate_id)))) |>
  ungroup() |> arrange(proposed_isolate_id)
comp_w <- wide("compartment"); genus_w <- wide("taxon")
write_csv(comp_w, file.path(out, "compartment_by_source.csv"), na = "NA")
write_csv(genus_w, file.path(out, "genus_by_source.csv"), na = "NA")

# ---- conflict report -------------------------------------------------------------------------
md <- character()
add <- function(...) md <<- c(md, paste0(...))
tab <- function(d) {
  if (nrow(d) == 0) return(add("None found.", "\n"))
  d <- mutate(d, across(everything(), ~ replace_na(as.character(.x), "NA")))
  add("| ", paste(names(d), collapse = " | "), " |")
  add("|", strrep("---|", ncol(d)))
  pwalk(d, function(...) add("| ", paste(c(...), collapse = " | "), " |"))
  add("")
}
ids <- function(x) if (length(x) == 0) "none" else paste(sort(unique(str_remove(x, "ISO-PGPR-S23_"))), collapse = ", ")

master_ids <- canon(as_int(str_extract(meta$isolate_number, "\\d+$")))
add("# ID conflicts and gaps"); add("")
add("Decisions made on 2026-12-05 are recorded in `id_decisions.md` and applied in the tables; one item (section 2, isolate 372) is still open."); add("")
add("Generated by `cleanup/build_id_reconciliation.R`.")
add("Row-level detail is in `id_reconciliation.csv`; per-isolate presence is in `id_summary.csv`."); add("")
add("## Proposed ID format"); add("")
add("`ISO-PGPR-S23_NNNN` (four digits, underscore), exactly as the `isolate_number` column of the master list ",
    "sheet `Isolate Meta Data` already has it. ", length(unique(master_ids)), " IDs, range ",
    min(master_ids), " to ", max(master_ids), "."); add("")

add("## 1. Master list: number column and ID column disagree"); add("")
tab(meta |> mutate(n = as_int(iso_xxxx), id_n = as_int(str_extract(isolate_number, "\\d+$"))) |>
      filter(n != id_n | duplicated(n) | duplicated(n, fromLast = TRUE) | duplicated(isolate_number)) |>
      select(iso_xxxx, isolate_number, inoculum_source, genus_16s))
add("Numbers in 1..max with no master row: ", ids(canon(setdiff(seq_len(max(as_int(meta$iso_xxxx), na.rm = TRUE)), as_int(str_extract(meta$isolate_number, "\\d+$"))))), ""); add("")

add("## 2. Sequencing run ID -> isolate number: sources disagree"); add("")
tab(xwalk |> filter(n_distinct > 1) |> select(run, numbers, evidence))
add("Rows where a name and the number stated beside it disagree:"); add("")
tab(rec |> filter(flag %in% c("FOLLOW_UP_name_vs_stated_number", "master_number_typo")) |> select(source, legacy_name, resolved_number, stated_number))

add("## 3. Names with a letter suffix (same isolate, re-sequenced, or a separate isolate?)"); add("")
tab(rec |> filter(flag %in% c("resequenced", "distinct_isolate_240A")) |> group_by(legacy_name = strip_ext(legacy_name), resolved_number, suffix) |>
      summarise(sources = paste(unique(source), collapse = "; "), .groups = "drop"))

add("## 4. `-AIP` names (number collides with a different master-list isolate)"); add("")
tab(rec |> filter(flag == "other_collection_AIP") |> group_by(legacy_name) |>
      summarise(sources = paste(unique(source), collapse = "; "), taxon = paste(unique(na.omit(taxon)), collapse = "/"), .groups = "drop") |>
      left_join(transmute(jgi, legacy_name = isolate_id, jgi_status = status), by = "legacy_name"))

add("## 5. Names that could not be parsed or resolved"); add("")
tab(rec |> filter(flag == "unresolved") |> select(source, legacy_name, parse_rule))

add("## 6. Rerun / trailing-number names (resolved to the isolate number, trailing part not understood)"); add("")
tab(rec |> filter(str_detect(suffix, "\\|")) |> distinct(source, legacy_name, resolved_number, suffix))

add("## 7. IDs used in a source but absent from the master list"); add("")
tab(good |> filter(!proposed_isolate_id %in% master_ids) |> group_by(proposed_isolate_id) |>
      summarise(legacy_names = paste(unique(legacy_name), collapse = "; "), sources = paste(unique(source), collapse = "; "), .groups = "drop"))

add("## 8. Duplicate rows within a source that should be one row per isolate"); add("")
tab(rec |> filter(source %in% c("master:Isolate Meta Data", "NCBI_ID_FASTA_PGPR_collection.csv", "JGI_sample_manifest.csv",
                                "HPC_ARCHIVE:file-manifest-GTDB-ID.csv", "Supp:T1", "Supp:T2", "master:ASSAY_Isolates",
                                "master:FreezeThaw", "isolate_compartment.csv")) |>
      count(source, legacy_name, name = "rows") |> filter(rows > 1))

add("## 9. Compartment"); add("")
add("Values in the master list `Inoculum Source` column: ",
    paste(names(table(meta$inoculum_source, useNA = "ifany")), table(meta$inoculum_source, useNA = "ifany"), sep = "=", collapse = ", "),
    ". Purely numeric values look like stray tallies, and `UN`/blank need a vocabulary decision."); add("")
add("Isolates whose compartment differs between sources (", sum(comp_w$n_distinct_values > 1), "):"); add("")
tab(comp_w |> filter(n_distinct_values > 1) |> select(-n_distinct_values))
add("Master rows with a non-vocabulary or missing compartment: ",
    ids(canon(as_int(str_extract(meta$isolate_number[!meta$inoculum_source %in% c("ZR", "ZP", "ZE")], "\\d+$")))), ""); add("")

add("## 10. Genome sets do not match each other"); add("")
wgs_master <- canon(as_int(str_extract(meta$isolate_number[!is.na(meta$wgs) & meta$wgs == "WGS"], "\\d+$")))
set_of <- function(g) summary_tbl$proposed_isolate_id[!is.na(summary_tbl[[g]]) & summary_tbl[[g]]]
sets <- list(`master WGS flag` = wgs_master, `61-genome set (HPC manifest, GTDB, CheckM, Supp T2/T3)` = set_of("in_61_genome_set"),
             `raw reads / Plasmidsaurus good` = set_of("in_wgs_raw"), `Plasmidsaurus failed` = set_of("in_wgs_failed"),
             Prokka = set_of("in_prokka"), `PGPfinder` = set_of("in_pgpfinder"), antiSMASH = set_of("in_antismash"),
             `JGI (all 163)` = set_of("in_jgi"),
             `JGI released` = summary_tbl$proposed_isolate_id[summary_tbl$jgi_status %in% "released"])
ref <- sets[[2]]
same <- c(1, 3, 5, 6)  # sets that should equal the 61-genome set
tab(tibble(set = names(sets), n = lengths(sets), `also in 61-genome set` = map_int(sets, ~ length(intersect(.x, ref))),
           `in set, not in 61-genome set` = map_chr(seq_along(sets), ~ if (.x %in% c(same, 4, 7)) ids(setdiff(sets[[.x]], ref)) else paste(length(setdiff(sets[[.x]], ref)), "isolates (see id_summary.csv)")),
           `in 61-genome set, not in set` = map_chr(seq_along(sets), ~ if (.x %in% same) ids(setdiff(ref, sets[[.x]])) else "not expected to match")))
add("JGI sequenced a different, larger selection, so only ", length(intersect(ref, sets[["JGI (all 163)"]])),
    " isolates are in both the local 61-genome set and the JGI set (", ids(intersect(ref, sets[["JGI (all 163)"]])), "); ",
    length(intersect(ref, sets[["JGI released"]])), " of those are released. JGI counts here exclude the `-AIP` and `240A` samples (sections 3 and 4)."); add("")

add("## 11. Isolates in the master list with no other record"); add("")
only_master <- summary_tbl |> filter(n_sources == 1, in_master)
add(nrow(only_master), " isolates appear only in `Isolate Meta Data`: ", ids(only_master$proposed_isolate_id)); add("")
no_freezer <- setdiff(master_ids, set_of("in_freezer_log"))
add("Master isolates with no row in the FreezeThaw (freezer location) sheet: ", ids(no_freezer)); add("")
add("In the freezer sheet but not in the master list: ", ids(setdiff(set_of("in_freezer_log"), master_ids))); add("")

add("## 12. Genus differs between sources"); add("")
add(sum(genus_w$n_distinct_values > 1), " isolates have more than one genus string across sources ",
    "(16S calls, NCBI BLAST hits, GTDB-Tk, JGI project names). Many will be nomenclature rather than real ",
    "conflicts; all are listed in `genus_by_source.csv` and none have been judged."); add("")

write_lines(md, file.path(out, "id_conflicts.md"))

cat("observations:", nrow(rec), " sources:", n_distinct(rec$source), " proposed IDs:", n_distinct(na.omit(rec$proposed_isolate_id)), "\n")
print(count(rec, flag))
print(count(rec, source, name = "names") |> left_join(count(filter(rec, is.na(proposed_isolate_id)), source, name = "without_proposed_id"), by = "source"), n = 40)
