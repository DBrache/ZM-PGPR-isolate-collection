# Pagoo pangenome notebooks (unpublished)

R Markdown notebooks Diane Brache-Smith used in March and April 2025 to explore the Panaroo pangenomes with
the `pagoo` package. The two notebooks and their input lists were copied here unchanged on 2026-12-07 so the analysis can be rerun.

| File | What it does |
|---|---|
| `Agarivorans-Panaroo-Pagoo.Rmd` | Loads the six-genome *Agarivorans* Panaroo run into pagoo, adds eggNOG-mapper KEGG annotations, and draws presence/absence plots for nitrogen, sulfur and other plant-growth-related genes. Produced the figures in `reports/pangenome/agarivorans/figures/`. |
| `All-PGPR-WGS-Panaroo-Pagoo.Rmd` | The same approach for all 61 genomes. No figures were saved from it. |
| `pan_matrix_presence_absence.R` | Added 2026-12-07, not part of the original analysis. Redraws the *Agarivorans* presence/absence heatmap from the Panaroo table in two colours (the notebook's `heatmap(pan_matrix)` rescales each row, which gives misleading shades). Run from the repository root. |
| `gene_ids.csv` | Function-to-gene-name list used for the per-function dot plots. |
| `iaa_auxin_KOs.txt` | KEGG orthologs used for the auxin search. |

To rerun:

- The file paths inside the notebooks point at Diane's Mac and at the Box layout before the project was
  archived. Replace them. The inputs are now under `Prj006_Zm_DMBS/archive/processed_data/Diane Brache/`:
  - *Agarivorans*: `Prokka_Results/prokka_agarivorans/gene_presence_absence.csv` and `.../gff/`
  - all genomes: `Panaroo_Pangenome/All-WGS-Panaroo/gene_presence_absence.csv` and `Prokka_Results/All-WGS-gff/`
- The notebooks write `representatives.fasta`, which is then annotated with eggNOG-mapper outside R; the
  resulting `.emapper.annotations` file is read back in. Those two files were not copied.
- Needs R packages `pagoo`, `Biostrings`, `KEGGREST`, `ggplot2`, `reshape2`, `svglite`.
