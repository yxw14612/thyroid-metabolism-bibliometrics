# Quick start — reproducing Fig. 1–10

This package is designed to be uploaded to a public repository **as it stands**.
Record-level Scopus / Web of Science exports cannot be redistributed under the
subscription licences, so they live in a separate folder that is never uploaded:

```
data1126/
├── code upload/          ← this folder: the public package (code + derived data)
└── restricted file/      ← never uploaded: 4 licensed record exports (16.6 MB)
```

With both folders present on one machine, **all ten figures can be regenerated
from the data, with no other external file.** Without `restricted file/`, the
package still reproduces 7 of 10 figures (Fig. 1, 3, 4, 5, 8, 9, 10) and fails
loudly on Fig. 2, 6 and 7 — see [§3](#3-restricted-files-what-is-missing-and-where-it-goes).

## 1. What each folder is for

| Path | Purpose | Public? |
|---|---|---|
| `01_data/` | Analysis-ready inputs that may be redistributed: VOSviewer map/net files, BERTopic intermediates (record IDs, topic numbers, embeddings), WHO-2022 subtype tables, the ClinicalTrials.gov classification workbook (Additional file 3) | yes |
| `01_data/vos_input/` | Node coordinates and edge lists for Fig. 3–6, produced once by the authors and shipped so that the networks need no re-computation | yes |
| `02_scripts/` | 13 scripts: 10 figure scripts (4 `.py` + 6 `.R`) and 2 shared R helpers (`fig_net_common.R`, `fig_palette.R`), plus `00_preflight_check.py` | yes |
| `03_figures/` | Output only. Empty on upload (`.gitkeep` keeps the folder); every script writes its PDF + PNG here | — |

Nothing outside this folder is read at run time **except** the four licensed
figure inputs in section 3. No script reads anything else, and no script writes
outside `03_figures/`.

## 2. Environment

Versions used for the manuscript (all paths resolve relative to `02_scripts/`,
so the package can sit anywhere):

| Component | Version |
|---|---|
| Python | 3.13.14 — `pandas` 3.1.1, `numpy` 2.5.5, `matplotlib` 3.11.2, `Pillow` 13.0.0, `openpyxl`, `scikit-learn` 1.8.0 |
| Python, Fig. 7 only | `bertopic` 0.16+, `umap-learn`, `hdbscan` |
| R | 4.6.1 — `ggplot2` 4.0.5, `patchwork` 1.3.2, `ggrepel` 0.9.8, `scales` 1.4.0, `dplyr` 1.2.1, `tidyr` 1.3.2, `viridisLite` 0.4.3, `bibliometrix` 5.5.0 |
| Graphics device | `cairo_pdf()` / Cairo-capable `png()` (Fig. 1–6), matplotlib Agg (Fig. 7–10) |
| Font | **Arial** must be installed; every panel is set in Arial at 6–7 pt. On Linux install `ttf-mscorefonts-installer`, otherwise the text metrics change |

Install Python dependencies with `pip install -r requirements.txt`.

## 3. Restricted files: what is missing and where it goes

Copy these four files from `restricted file/` into `code upload/01_data/`
(flat, exact names). They are the only reason any figure cannot run out of the box.

| File in `restricted file/` | Copy to | Needed by | Size |
|---|---|---|---|
| `scopus_484.csv` | `01_data/scopus_484.csv` | Fig. 2 | 6.2 MB |
| `wos_455.csv` | `01_data/wos_455.csv` | Fig. 2 | 5.4 MB |
| `wos_455_plain.txt` | `01_data/wos_455_plain.txt` | Fig. 6C — the top-25 emerging-keyword bubble plot is counted from the 455 raw records | 3.5 MB |
| `corpus_578_unified.csv` | `01_data/corpus_578_unified.csv` | Fig. 7 — `title` + `abstract` are re-embedded/re-fitted to obtain `c_tf_idf_` for the similarity matrix | 1.5 MB |

All four contain abstracts or full records and are **not** covered by the MIT
licence of the code; they must never be committed. A `.gitignore` in this
folder already lists them, so `git add .` cannot pick them up by accident.

```bash
# one-off, from the folder that contains both sub-folders
cp "../restricted file/scopus_484.csv"         01_data/
cp "../restricted file/wos_455.csv"            01_data/
cp "../restricted file/wos_455_plain.txt"      01_data/
cp "../restricted file/corpus_578_unified.csv" 01_data/
```

> These four files are the only thing the package is missing. The screening and
> corpus-building scripts are not part of it: they are documented in *Additional
> file 2* of the article, and the record-level screening decisions (577 rows, 512
> main corpus + 65 citation chasing) are available from the corresponding author
> (address in the Contact section of `README.md`).

## 4. Pre-flight check

```bash
python 02_scripts/00_preflight_check.py        # figure inputs + full environment
```

It checks, without importing pandas, that every input of every figure exists at
the path the script expects, that `03_figures/` is writable, that the Python and
R packages are installed, and that Arial is present. Read-only; exit code 1 if
something is missing.

```text
  OK   Fig. 1   14_fig1_prisma.R                   0/0 inputs
  MISS Fig. 2   07_fig2_dual.R                     0/2 inputs
         - 01_data/scopus_484.csv   [restricted]
         - 01_data/wos_455.csv   [restricted]
  ...
Verdict
  READY for Fig. 1, 3, 4, 5, 8, 9, 10 (7 of 10).
  Fig. 2 / 6 / 7 additionally need the restricted file(s) listed above.
```

**Before running anything, also confirm manually:**

1. `03_figures/` exists (unzipping a GitHub archive sometimes drops it; no script
   creates it). If it is gone: `mkdir 03_figures`.
2. Python ≥ 3.10 and R ≥ 4.3 are the interpreters actually on `PATH`.
3. `Rscript` is on `PATH` (Fig. 1–6 are R scripts).
4. You are **not** on a path with non-ASCII characters — `cairo_pdf()` handles it,
   but matplotlib's font cache occasionally does not.
5. Every script is read-only with respect to `01_data/`: the only writes go to
   `03_figures/`.

## 5. Reproduction flow for Fig. 1–10

Run from `code upload/` (or anywhere — paths are resolved from the script file).
Each script is independent and writes exactly one PDF + one PNG pair.

| Figure | Script | Reads | Runtime |
|---|---|---|---|
| 1 | `02_scripts/14_fig1_prisma.R` | — (PRISMA counts are in the script) | <1 s |
| 2 | `02_scripts/07_fig2_dual.R` | `01_data/scopus_484.csv`, `01_data/wos_455.csv` **†** | <1 s |
| 3 | `02_scripts/16_fig3_country.R` | `01_data/vos_input/L1_country_*` | 1–2 s |
| 4 | `02_scripts/17c1_fig4_cocitation.R` | `01_data/vos_input/L3_cocitation_*` | 2–4 s |
| 5 | `02_scripts/17c2_fig5_coupling.R` | `01_data/vos_input/L4_coupling_*` | 2–4 s |
| 6 | `02_scripts/26_fig6_combined.R` | `01_data/wos_455_plain.txt` **†** + `01_data/vos_input/L2_keyword_*` | 3–5 s |
| 7 | `02_scripts/18d_fig7_semantic_combined.py` | `01_data/corpus_578_unified.csv` **†**, `01_data/bertopic_pubmedbert_577/{embeddings.npy, topics_pubmedbert.csv}` | 40–60 s |
| 8 | `02_scripts/22_fig8_combined.py` | `01_data/bertopic_pubmedbert_577/{topic_info_pubmedbert.csv, topic_year_matrix.csv}` | 1–2 s |
| 9 | `02_scripts/24_fig9_subtype_combined.py` | `01_data/subtype_577/{subtype_summary.csv, subtype_x_topic.csv}`, `topic_labels.json` | 1–2 s |
| 10 | `02_scripts/25_fig10_trial_audit.py` | `01_data/Additional_file_3_ClinicalTrials_trial_classification.xlsx` (sheet `trials_783`) | <1 s |

**†** restricted file — copy it in first (§3).

```bash
Rscript 02_scripts/14_fig1_prisma.R
Rscript 02_scripts/07_fig2_dual.R
Rscript 02_scripts/16_fig3_country.R
Rscript 02_scripts/17c1_fig4_cocitation.R
Rscript 02_scripts/17c2_fig5_coupling.R
Rscript 02_scripts/26_fig6_combined.R
python   02_scripts/18d_fig7_semantic_combined.py
python   02_scripts/22_fig8_combined.py
python   02_scripts/24_fig9_subtype_combined.py
python   02_scripts/25_fig10_trial_audit.py
```

Fig. 7 re-uses the cached embeddings but re-fits `BERTopic` with
`random_state = 42` to recover `c_tf_idf_`; the UMAP coordinates are therefore
deterministic.

## 6. Expected output

`03_figures/` should end up with these 20 files (plus `fig2_values_dual.csv`,
the numbers behind Fig. 2, which `07_fig2_dual.R` also writes):

| Figure | Page size (mm) | PDF | PNG |
|---|---|---|---|
| 1 | 169.7 × 155.2 | 42 KB | 0.5 MB |
| 2 | 169.7 × 87.8 | 34 KB | 0.6 MB |
| 3 | 169.7 × 87.8 | 21 KB | 1.6 MB |
| 4 | 169.7 × 87.8 | 37 KB | 6.9 MB |
| 5 | 169.7 × 87.8 | 64 KB | 11.1 MB |
| 6 | 169.7 × 196.8 | 711 KB | 2.8 MB |
| 7 | 170.0 × 77.0 | 76 KB | 0.5 MB |
| 8 | 170.0 × 146.8 | 49 KB | 0.4 MB |
| 9 | 170.0 × 168.0 | 72 KB | 0.5 MB |
| 10 | 170.0 × 84.0 | 41 KB | 0.3 MB |

PNGs are 600 dpi (Fig. 1–5: 1200 dpi), RGB without alpha. The 0.3 mm
difference between 169.7 and 170.0 is cairo rounding to whole points; both are
single-column width at submission.

When re-running, the PNGs come out **bit-identical** to the delivered files; the
PDFs differ only in cairo's creation-date metadata, which is expected.

## 7. If something fails

| Symptom | Cause | Fix |
|---|---|---|
| `FileNotFoundError: 01_data/…` | restricted file not copied in | see §3 |
| `No such file or directory` on the *output* path | `03_figures/` missing | `mkdir 03_figures` |
| `there is no package called 'patchwork'` | R dependencies incomplete | install the 8 packages in §2 |
| Text looks different / wider than the manuscript | Arial not installed | install Arial, then re-run |
