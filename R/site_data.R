# Shared loader for the site pages. Reads the generated tables in data/ and nothing else.
suppressPackageStartupMessages({library(readr); library(dplyr); library(tidyr); library(stringr)})
rd <- function(f) read_csv(file.path("data", f), na = "NA", col_types = cols(.default = "c"), progress = FALSE)
isolates <- rd("isolates.csv")
genomes  <- rd("genomes.csv")
assays   <- rd("assays.csv")
papers   <- rd("papers.csv")
vocab    <- rd("vocab.csv")
reports  <- rd("reports.csv")
annotations <- arrow::read_parquet("data/annotations.parquet") |> mutate(across(everything(), as.character))
lab <- function(voc) { v <- filter(vocab, vocabulary == voc); setNames(v$label, v$value) }
