# Extract a per-genome gene table from Prokka and eggNOG-mapper output on Box (read-only) into
# data-raw/genes/<isolate number>.tsv.gz. One row per CDS or RNA feature of the Prokka run.
#   Prokka 1.14.6:        Prokka_Results/prokka-results/<n>/<run>.tsv   (locus_tag, ftype, length_bp, gene, EC_number, COG, product)
#   eggNOG-mapper 2.1.12: eggnogmapper_WGS_results/eggnog-out/<n>/<n>.emapper.annotations (Preferred_name, KEGG_ko, Description)
# eggNOG-mapper was run on the Prokka proteins; its query name starts with the Prokka locus tag.
# Run from the repo root: Rscript cleanup/extract_genes.R
suppressPackageStartupMessages({library(readr); library(dplyr); library(stringr); library(purrr)})
box <- file.path(Sys.getenv("HOME"), "Library/CloudStorage/Box-Box/Sogin Lab/data_repository/Prj006_Zm_DMBS/archive/processed_data/Diane Brache")
pdir <- file.path(box, "Prokka_Results/prokka-results"); edir <- file.path(box, "eggnogmapper_WGS_results/eggnog-out")
out <- "data-raw/genes"; dir.create(out, recursive = TRUE, showWarnings = FALSE)
dash_na <- function(x) na_if(na_if(x, "-"), "")

nums <- sort(as.integer(grep("^\\d+$", list.files(pdir), value = TRUE)))
log <- map_dfr(nums, function(n) {
  tsv <- list.files(file.path(pdir, n), pattern = "\\.tsv$", full.names = TRUE); stopifnot(length(tsv) == 1)
  p <- read_tsv(tsv, col_types = cols(.default = "c"), progress = FALSE) |>
    filter(ftype %in% c("CDS", "rRNA", "tRNA", "tmRNA", "misc_RNA")) |>
    rename(ec_number = EC_number, cog = COG)
  stopifnot(!anyDuplicated(p$locus_tag))
  ef <- file.path(edir, n, paste0(n, ".emapper.annotations")); stopifnot(file.exists(ef))
  e <- read_tsv(ef, comment = "##", col_types = cols(.default = "c"), progress = FALSE) |>
    transmute(locus_tag = str_extract(`#query`, "^[A-Z]+_\\d+"), eggnog_name = dash_na(Preferred_name),
              kegg_ko = dash_na(str_remove_all(KEGG_ko, "ko:")), eggnog_description = dash_na(Description)) |>
    distinct(locus_tag, .keep_all = TRUE)
  d <- left_join(p, e, by = "locus_tag")
  write_tsv(d, file.path(out, paste0(n, ".tsv.gz")), na = "")
  tibble(isolate = n, prokka_file = basename(tsv), features = nrow(d), cds = sum(d$ftype == "CDS"),
         eggnog_rows = nrow(e), eggnog_matched = sum(e$locus_tag %in% p$locus_tag), cds_with_ko = sum(!is.na(d$kegg_ko)))
})
write_csv(log, file.path(out, "extract_log.csv"))
print(as.data.frame(log)); cat("genomes:", nrow(log), " unmatched eggNOG rows:", sum(log$eggnog_rows - log$eggnog_matched), "\n")
