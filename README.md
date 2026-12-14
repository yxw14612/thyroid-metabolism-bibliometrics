# Analysis and visualization code

Code for the bibliometric study of thyroid cancer metabolism research
(retrieval 17–18 November 2026; 577 included records: 512 database corpus + 65 citation-chasing).

All analysis and visualization code was drafted with language-model assistance;
every script was reviewed, executed and its outputs verified by the authors.

> **Reproducing the figures:** [`QUICKSTART.md`](QUICKSTART.md) gives the folder
> layout, the four restricted inputs and where to put them, the environment, a
> pre-flight check and the per-figure run order. Start there.

## Repository layout

```
QUICKSTART.md           how to regenerate Fig. 1-10 from this package
README.md               this file
REPRODUCIBILITY.md      figure -> script -> input -> export, and environment versions
LICENSE                 MIT (code only)
requirements.txt        Python dependencies
.gitignore              keeps the licensed exports and figure output out of git
02_scripts/             13 scripts (.py / .R) — ten figure scripts, two shared
                        R helpers, one pre-flight check
01_data/
  bertopic_pubmedbert_577/   BERTopic intermediates (embeddings + topic tables, n = 577)
  subtype_577/               WHO-2022 subtype assignments and summaries
  vos_input/                 VOSviewer map/net files (country, keyword, co-citation)
03_figures/            empty — scripts write figures here
```

## Data availability (licensing)

The raw Scopus / Web of Science Core Collection records were obtained under
institutional licence and **cannot be redistributed**. This package is therefore
figure-only. It ships every derived intermediate the figures need — node
coordinates, BERTopic intermediates, subtype tables, trial classifications — but
not the record exports, and it does not include the screening or corpus-building
scripts. Those steps are documented in *Additional file 2* of the article.

With the four licensed exports placed in `01_data/`, all ten figures reproduce
from this package alone. Rebuilding the corpus from the search rows does not: the
record-level screening decisions (DOI / PMID / EID mapping; 577 rows, 512 from
the main corpus and 65 from citation chasing) are available from the
corresponding author on reasonable request.

The four record exports themselves (`scopus_484.csv`, `wos_455.csv`,
`wos_455_plain.txt`, `corpus_578_unified.csv`) cannot be sent to readers, because
the subscription licences forbid passing record-level data to third parties —
that applies to us as well as to any repository. What we can share is everything
derived from them: the screening decisions, the counts, and the derived tables
shipped here. Write to the corresponding author, and tell us which figure you
need to check.

The ClinicalTrials.gov trial-level classification table is provided as
*Additional file 3* of the article and is also shipped here in `01_data/`; Fig. 10
is computed directly from that workbook (`trials_783` sheet) by `25_fig10_trial_audit.py`, which carries no
intermediate counts of its own.

## Run order (from project root; scripts resolve paths relative to `02_scripts/`)

| Step | Script | Produces |
|---|---|---|
| check | `00_preflight_check.py` | verifies every input, output folder, package and font before any figure is run (read-only) |
| figures | `14_fig1_prisma.R`, `07_fig2_dual.R`, `16_fig3_country.R`, `17c1_fig4_cocitation.R`, `17c2_fig5_coupling.R`, `26_fig6_combined.R`, `18d_fig7_semantic_combined.py`, `22_fig8_combined.py`, `24_fig9_subtype_combined.py`, `25_fig10_trial_audit.py` | Fig. 1–10; the ten scripts are independent of each other and can be run in any order |

## Inputs that are not distributed (licence restrictions)

Out of the box, this repository reproduces Fig. 1, 3, 4, 5, 8, 9, 10 (7 of 10).
The following files are required for Fig. 2, Fig. 6 and Fig. 7 and are
**not** included, because they are Scopus / Web of Science records obtained under
institutional licence. Obtain them by re-running the searches documented in
Additional file 2 with your own subscription, save them under exactly these
names, and place them in `01_data/`:

| File | Needed by |
|---|---|
| `01_data/scopus_484.csv` | Fig. 2 |
| `01_data/wos_455.csv` | Fig. 2 |
| `01_data/wos_455_plain.txt` | Fig. 6C (emerging-keyword bubble plot) |
| `01_data/corpus_578_unified.csv` | Fig. 7 |

**No source data are distributed with this package.** The scripts for Fig. 2,
Fig. 6 and Fig. 7 are nevertheless included in full and run unchanged once the
licensed exports above are placed in `01_data/` under the names listed. The
clinical-trial table used for Fig. 10 is provided as Additional file 3 and is
included in this package
(`01_data/Additional_file_3_ClinicalTrials_trial_classification.xlsx`); Fig. 10 is
computed directly from that workbook by `25_fig10_trial_audit.py` (no embedded
counts). The BERTopic folder contains numeric assignments and document
embeddings only (record IDs, topic numbers, counts, labels, and the derived
vectors) — titles and abstracts have been removed.

Notes:
- `fig_net_common.R` and `fig_palette.R` are helper files sourced by other R
  scripts, not run standalone.
- Fig. 6 is written by `26_fig6_combined.R` as one vector PDF (170 × 197 mm) plus
  a 600 dpi PNG of the same size, matching Figs. 7–10. The three panels are
  assembled in memory by patchwork; no per-panel image or intermediate CSV is
  written, so the figure cannot drift with an intermediate step.
- Figure intermediates (e.g. the BERTopic folder) let you reproduce Fig. 8–9
  without the embedding pipeline, which is not part of this package. A fresh run
  of that pipeline on the raw records may differ slightly, because UMAP/HDBSCAN
  are stochastic.

## Reproduction

The script, input data and export specification of each figure, with the
environment versions used, are listed in [`REPRODUCIBILITY.md`](REPRODUCIBILITY.md).

## Dependencies

Python (≥3.10): `pandas`, `numpy`, `matplotlib`, `Pillow`, `openpyxl`;
`scikit-learn` for the cosine-similarity matrix; for Fig. 7 additionally
`bertopic`, `umap-learn` and `hdbscan`, which rebuild the c-TF-IDF matrix from
the shipped embeddings (`torch`, `transformers` and `sentence-transformers` are
listed in `requirements.txt` but are only needed to re-run the embedding
pipeline, which this package does not include).

R (≥4.3): `ggplot2`, `patchwork`, `ggrepel`, `scales`, `dplyr`, `tidyr`,
`viridisLite`, `bibliometrix`, and a
`cairo_pdf`-capable device.

## Contact

Questions, bug reports, and requests for the licensed inputs: **yxw14612@163.com**.
Issues on GitHub work too.

## Licence

Code released under the MIT licence (see `LICENSE`). The licensing terms of the
underlying bibliographic data remain those of Clarivate and Elsevier.
