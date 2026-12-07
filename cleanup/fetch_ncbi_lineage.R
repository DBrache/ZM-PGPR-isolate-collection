# Looks up the NCBI Taxonomy lineage (domain to family) for every genus in data/isolates.csv that has
# no genome-based GTDB lineage. Sends genus names only to the public NCBI Datasets API.
# Writes data-raw/ncbi_taxonomy/genus_lineage.csv. Rerun when new genera appear, then rebuild.
#   Rscript cleanup/fetch_ncbi_lineage.R
suppressPackageStartupMessages({library(readr); library(dplyr); library(purrr); library(jsonlite)})
iso <- read_csv("data/isolates.csv", na = "NA", col_types = cols(.default = "c"))
genera <- sort(unique(iso$genus[!is.na(iso$genus) & is.na(iso$taxonomy_gtdb)]))
fetch <- function(g) {
  url <- paste0("https://api.ncbi.nlm.nih.gov/datasets/v2/taxonomy/taxon/", URLencode(g, reserved = TRUE), "/dataset_report")
  r <- tryCatch(fromJSON(url, simplifyVector = FALSE)$reports, error = function(e) NULL)
  Sys.sleep(0.4)
  hit <- keep(r %||% list(), ~ identical(.x$taxonomy$rank, "GENUS") && identical(.x$taxonomy$classification$domain$name, "Bacteria"))
  if (length(hit) != 1) return(tibble(genus = g, n_matches = length(hit)))
  t <- hit[[1]]$taxonomy; cl <- t$classification; nm <- function(k) cl[[k]]$name %||% NA_character_
  tibble(genus = g, n_matches = 1L, ncbi_tax_id = as.character(t$tax_id), ncbi_name = t$current_scientific_name$name,
         domain = nm("domain"), phylum = nm("phylum"), class = nm("class"), order = nm("order"), family = nm("family"))
}
out <- map_dfr(genera, fetch) |> mutate(fetched = as.character(Sys.Date()))
write_csv(out, "data-raw/ncbi_taxonomy/genus_lineage.csv", na = "NA")
cat(nrow(out), "genera;", sum(out$n_matches == 1), "resolved\n"); print(filter(out, n_matches != 1 | ncbi_name != genus))
