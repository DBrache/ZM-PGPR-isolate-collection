# ID decisions

Decisions by Diane on 2026-12-05, applied in `build_id_reconciliation.R`. Interpretations by Claude
are marked and need confirming.

| # | Issue | Decision | How it is applied |
|---|---|---|---|
| 1 | Master list has number 242 on two rows; second row's ID is `ISO-PGPR-S23_0342` | "It is a duplicate" | *Interpretation:* the number 242 was typed twice; the row is isolate 342 (it has its own freezer and viability rows). ID `ISO-PGPR-S23_0342` is kept. The second `242` row in `isolate_compartment.csv` is read as 342 (both rows say ZP). |
| 2 | `iso_372` is listed as isolate 371 in the HPC assembly manifest, 372 everywhere else | **Open. Diane to look into it.** | That manifest row has no proposed ID. All other sources resolve to `ISO-PGPR-S23_0372`. |
| 3 | `iso86b`, `iso87b`, `iso229b` | Same isolates, re-sequenced | Mapped to the base isolate ID, flag `resequenced`; they become extra rows in `genomes.csv`, not new isolates. |
| 4 | `240A` | Keep as 240A | *Interpretation:* a separate isolate from 240, ID `ISO-PGPR-S23_0240A`. It has no master-list row, so its metadata comes only from the 16S tables and JGI. |
| 5 | Twelve `NNN-AIP` isolates | Sophie's anemone isolates, part of the Sogin lab culture collection but not the seagrass root collection; they must appear in the dashboard | Kept under their own names (`042-AIP`) as `isolate_id`, flag `other_collection_AIP`. Never merged with the seagrass isolate of the same number. |
| 6 | Compartment differs between master list and `isolate_compartment.csv` | Use `isolate_compartment.csv` | `compartment` in `isolates.csv` is read from that file only. |
| 7 | Isolates 86 and 380 have genomes but are not in the 61-genome set | Part of the collection, not in the paper | `has_genome` TRUE; not linked to the paper in `papers.csv`. |
| 8 | Isolates 453 to 477 have no freezer location | Leave blank for now | `freezer_location` is `NA`. |
| 9 | Isolates 160 and 329 appear twice in the JGI manifest | Keep both for now | Two rows each in `genomes.csv`. |
| 10 | 72 isolates with more than one genus string across sources | Accepted | `genus`/`species` keep their source in `taxonomy_source`; GTDB call goes in `taxonomy_gtdb`. |
