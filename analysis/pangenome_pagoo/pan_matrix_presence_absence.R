# Presence/absence heatmap of the Agarivorans Panaroo run, redrawn 2026-12-07.
# Replaces the reading of pan_matrix_heatmap.png (base R heatmap(), which rescales each row and so
# shows two shades of orange that mean nothing). Here a cell is either present or absent.
# Run from the repository root:  Rscript analysis/pangenome_pagoo/pan_matrix_presence_absence.R
suppressMessages({library(readr); library(dplyr); library(tidyr); library(ggplot2)})

run_dir <- "reports/pangenome/agarivorans"
d <- read_csv(file.path(run_dir, "gene_presence_absence.csv"), col_types = cols(.default = "c"), progress = FALSE)
g <- setdiff(names(d), c("Gene", "Non-unique Gene name", "Annotation"))
pres <- !is.na(as.matrix(d[, g])); colnames(pres) <- g

# Genome order: hierarchical clustering on shared gene content (Jaccard distance).
row_order <- g[hclust(dist(t(pres), method = "binary"), method = "average")$order]

# Gene clusters with the same presence pattern are drawn as one block, largest block first.
blocks <- tibble(pattern = apply(pres[, row_order], 1, \(r) paste(as.integer(r), collapse = ""))) |>
  count(pattern, name = "clusters") |>
  mutate(n_genomes = nchar(gsub("0", "", pattern))) |>
  arrange(desc(clusters))
# The clusters found in all genomes would be one solid band three times wider than everything else, so they are
# counted in the subtitle and not drawn; the plot shows the clusters that differ between genomes.
n_core <- blocks$clusters[blocks$n_genomes == length(g)]
blocks <- blocks |> filter(n_genomes < length(g)) |> mutate(xmax = cumsum(clusters), xmin = xmax - clusters)

cells <- blocks |>
  mutate(state = strsplit(pattern, "")) |>
  unnest_longer(state, indices_to = "row") |>
  mutate(genome = factor(row_order[row], levels = rev(row_order)),
         state = if_else(state == "1", "Present", "Absent"))

labs_top <- blocks |> filter(clusters >= 40) |>
  mutate(x = (xmin + xmax) / 2, label = format(clusters, big.mark = ","))

p <- ggplot(cells) +
  geom_rect(aes(xmin = xmin, xmax = xmax, ymin = as.integer(genome) - 0.46, ymax = as.integer(genome) + 0.46, fill = state)) +
  geom_text(data = labs_top, aes(x = x, y = length(g) + 0.75, label = label), size = 3.4, colour = "grey25") +
  scale_fill_manual(values = c(Present = "#1f4e79", Absent = "#e6e9ed"), breaks = c("Present", "Absent"), name = NULL) +
  scale_y_continuous(breaks = seq_along(row_order), labels = rev(row_order), expand = expansion(add = c(0.1, 0.6))) +
  scale_x_continuous(expand = c(0, 0), breaks = seq(0, 1200, 200), labels = scales::comma) +
  labs(title = "Agarivorans pangenome: which genomes have each gene cluster",
       subtitle = paste0(format(nrow(d), big.mark = ","), " gene clusters from Panaroo. The ", format(n_core, big.mark = ","),
                         " found in all six genomes are not drawn. The other ", format(sum(blocks$clusters), big.mark = ","),
                         " are grouped by which genomes have them;\nnumbers above the plot give the size of the larger groups."),
       x = "Gene clusters that differ between genomes (groups ordered by size)", y = "Isolate") +
  theme_minimal(base_size = 12) +
  theme(panel.grid = element_blank(), legend.position = "top", legend.justification = "left",
        plot.title = element_text(face = "bold"), plot.title.position = "plot",
        axis.text.y = element_text(colour = "grey15", size = 12), plot.background = element_rect(fill = "white", colour = NA))

out <- file.path(run_dir, "figures", "pan_matrix_presence_absence.png")
ggsave(out, p, width = 11, height = 4.4, dpi = 160)
cat("wrote", out, "\n"); print(as.data.frame(head(blocks, 10)))
