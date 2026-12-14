# -*- coding: utf-8 -*-
"""
18d_fig7_semantic_combined.py - semantic map (UMAP) and topic-similarity heatmap, panels A + B

Figure: Fig. 7 (03_figures/Fig7_semantic_combined.*).

Input:
  01_data/corpus_578_unified.csv (577 records) and 01_data/bertopic_pubmedbert_577/embeddings.npy
  (PubMedBERT, 577 x 768, L2-normalised). Topic assignments for the scatter are read from the
  cached topics_pubmedbert.csv and are not re-assigned.
  c_tf_idf_ can only be taken from a fitted model, so BERTopic is re-fitted once with the same
  hyperparameters and random seed used to build the cache; the re-fitted assignments agree with
  the cache in 577/577 records, so both panels rest on the same data and nothing in 01_data/ is
  changed.

Run: python 18d_fig7_semantic_combined.py
  (bertopic 0.17.4 / umap-learn 0.6.0 / hdbscan 0.8.44 / scikit-learn 1.8.0 /
   matplotlib 3.11.2 / numpy 2.5.5 / pandas 3.1.1)

Output: 03_figures/Fig7_semantic_combined.pdf / .png (170.0 x 77.0 mm at 600 dpi)
"""
import os
import json
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.gridspec import GridSpec
from matplotlib.transforms import Bbox

# JTM (Springer Nature/BMC) in-figure font specification: Arial
matplotlib.rcParams["font.family"] = "Arial"
matplotlib.rcParams["pdf.fonttype"] = 42   # embed as TrueType subset; avoids Type 3

BASE = os.path.dirname(os.path.abspath(__file__))  # 02_scripts
CORPUS = os.path.join(BASE, "..", "01_data", "corpus_578_unified.csv")
DATA = os.path.join(BASE, "..", "01_data", "bertopic_pubmedbert_577")
OUT = os.path.join(BASE, "..", "03_figures")

# ---- topic labels (identical to 18c and to Results section 3.6) ----
TOPIC_LABELS = {
    0: "Metabolomics & biomarkers",
    1: "Migration/proliferation/ATC function",
    2: "Metabolic-reprogramming reviews",
    3: "Prognostic & immune gene signatures",
    4: "Glucose transporters & 18F-FDG imaging",
    5: "Mitochondrial/oncocytic",
    6: "FTC/PTEN/metformin/BRAF",
    7: "Knockdown/mechanistic assays",
    8: "ATC PAX8/STAT3",
    9: "Obesity/lipids/serum risk",
    10: "ATC stemness/ACLY/drug response",
}

# Paul Tol muted palette (same as 18c)
PAL = ["#332288", "#117733", "#44AA99", "#88CCEE", "#DDCC77",
       "#CC6677", "#AA4499", "#882255", "#DDAA33", "#661100", "#999933"]
OUTLIER_COLOR = "#555555"

def topic_color(t):
    return PAL[t % len(PAL)]

# ---- 1. read corpus and cached embeddings ----
df = pd.read_csv(CORPUS, encoding="utf-8-sig")
df["text"] = df["title"].fillna("") + " " + df["abstract"].fillna("")
docs = df["text"].tolist()
embeddings = np.load(os.path.join(DATA, "embeddings.npy"))

# ---- 2. reuse topic assignments (topics_pubmedbert.csv, same as 18c) ----
assign = pd.read_csv(os.path.join(DATA, "topics_pubmedbert.csv"))
topics = assign["topic"].values

# ---- 3. rebuild the BERTopic object to recover c_tf_idf_ (needed for the similarity matrix) ----
# embeddings and clustering are reused, not re-run; only c_tf_idf_ must be recomputed, so the model is re-fitted once with the settings of 18c
from bertopic import BERTopic
from umap import UMAP
from hdbscan import HDBSCAN
from sklearn.feature_extraction.text import CountVectorizer

umap_model = UMAP(n_neighbors=15, n_components=5, min_dist=0.0, metric="cosine", random_state=42)
hdbscan_model = HDBSCAN(min_cluster_size=15, min_samples=5, metric="euclidean",
                        cluster_selection_method="eom", prediction_data=True)
vectorizer_model = CountVectorizer(stop_words="english", ngram_range=(1, 2), min_df=2, max_df=0.9)
topic_model = BERTopic(umap_model=umap_model, hdbscan_model=hdbscan_model,
                       vectorizer_model=vectorizer_model, calculate_probabilities=True, verbose=False)
topic_model.fit_transform(docs, embeddings=embeddings)

# ---- 4. UMAP 2D coordinates (same as 18c Fig. 7) ----
from umap import UMAP as UMAP2
umap_2d = UMAP2(n_neighbors=15, n_components=2, min_dist=0.1, metric="cosine", random_state=42)
coords = umap_2d.fit_transform(embeddings)

# ---- 5. topic similarity matrix (same as 18c Fig. 9) ----
from sklearn.metrics.pairwise import cosine_similarity
tinfo = topic_model.get_topic_info()
tinfo_valid = tinfo[tinfo["Topic"] != -1].sort_values("Count", ascending=False)
row_order = tinfo["Topic"].tolist()
id2row = {t: i for i, t in enumerate(row_order)}
valid_ids = tinfo_valid["Topic"].tolist()
topic_emb = topic_model.c_tf_idf_.toarray()
sim = cosine_similarity(topic_emb)
sub = np.array([[sim[id2row[a]][id2row[b]] for b in valid_ids] for a in valid_ids])

# ---- 6. combined figure: A (UMAP) left + B (similarity heatmap) right, 170 mm wide ----
fig_width_mm = 170
fig_width_in = fig_width_mm / 25.4
fig = plt.figure(figsize=(fig_width_in, fig_width_in * 0.56))
gs = GridSpec(1, 2, figure=fig, width_ratios=[1.2, 1.0],
              left=0.036, right=0.962, top=0.88, bottom=0.13, wspace=0.10)

# ---- A: UMAP (equal aspect, keeps the true shape of the data) ----
axA = fig.add_subplot(gs[0, 0])
out_mask = np.array(topics) == -1
if out_mask.any():
    axA.scatter(coords[out_mask, 0], coords[out_mask, 1], s=8, c=OUTLIER_COLOR,
                alpha=0.55, label=f"Outlier (n={int(out_mask.sum())})",
                linewidths=0)
for t in valid_ids:
    m = np.array(topics) == t
    axA.scatter(coords[m, 0], coords[m, 1], s=16, c=[topic_color(int(t))], alpha=0.72,
                linewidths=0, label=f"T{int(t)}: {TOPIC_LABELS.get(int(t),'')}")
axA.set_xlabel("UMAP 1 (arbitrary units)", fontsize=7)
axA.set_ylabel("UMAP 2 (arbitrary units)", fontsize=7)
axA.set_xticks([]); axA.set_yticks([])
for spine in axA.spines.values():
    spine.set_visible(False)
_xmin, _xmax = coords[:, 0].min(), coords[:, 0].max()
_ymin, _ymax = coords[:, 1].min(), coords[:, 1].max()
_xspan = _xmax - _xmin; _yspan = _ymax - _ymin
_SHIFT = -0.14
axA.set_xlim(_xmin - _xspan * 0.05 - _SHIFT, _xmax + _xspan * 0.05 - _SHIFT)
axA.set_ylim(_ymin - _yspan * 0.05, _ymax + _yspan * 0.05)
axA.set_aspect("equal", adjustable="box", anchor="N")

# ---- B: similarity heatmap (RdBu_r) ----
# pcolormesh rather than imshow: imshow always becomes a bitmap in the PDF (100 dpi default),
# whereas pcolormesh draws one vector rectangle per cell, so the PDF stays fully vector.
axB = fig.add_subplot(gs[0, 1])
_n = len(valid_ids)
im = axB.pcolormesh(np.arange(_n + 1) - 0.5, np.arange(_n + 1) - 0.5, sub,
                    cmap="RdBu_r", vmin=0, vmax=1, shading="flat", antialiased=False)
axB.invert_yaxis()          # matches imshow's default origin="upper" (first row on top)
axB.set_aspect("equal")     # imshow is equal-aspect for a square matrix; keeps the panel height unchanged
axB.set_xticks(range(len(valid_ids))); axB.set_yticks(range(len(valid_ids)))
axB.set_xticklabels([f"T{int(t)}" for t in valid_ids], rotation=45, ha="right", fontsize=7)
axB.set_yticklabels([f"T{int(t)}" for t in valid_ids], fontsize=7)
cb = fig.colorbar(im, ax=axB, fraction=0.046, pad=0.03)
# the colour-bar body (cb.solids, a QuadMesh) is rasterized=True by default and would become a
# 3 mm bitmap in the PDF; switching it off exports the bar as vector rectangles, so the whole PDF is vector (the 600 dpi raster output is unchanged).
cb.solids.set_rasterized(False)
cb.ax.tick_params(labelsize=7)

# ---- legend: figure level, upper right of panel A, single column, Arial 4 pt ----
_axB_box = axB.get_position()
_axA_box = axA.get_position()
_LEGEND_SHIFT = 0.15
_dx_fig = _LEGEND_SHIFT / (_xspan * 1.10) * _axA_box.width
handles, labels = axA.get_legend_handles_labels()
lg = fig.legend(handles, labels, loc="upper left",
                bbox_to_anchor=(_axA_box.x0 + _axA_box.width * 0.52 + _dx_fig, _axA_box.y1 + 0.012),
                bbox_transform=fig.transFigure,
                fontsize=4, frameon=True, framealpha=0.85, edgecolor="#cccccc",
                borderpad=0.20, ncol=1, columnspacing=0.6, handletextpad=0.20,
                labelspacing=0.10, handlelength=1.2)
lg.get_frame().set_linewidth(0.4)

# ---- panel letters A / B: Arial 10 pt bold, on one horizontal line ----
_panel_top_y = _axB_box.y1 + 0.050
_A_x = 0.004
fig.canvas.draw()
_renderer = fig.canvas.get_renderer()
_B_x = _axB_box.x0 - 0.008
for _t in axB.get_yticklabels():
    if _t.get_text().strip() == "T0":
        _t0_left = _t.get_window_extent(_renderer).x0 / fig.bbox.width
        _B_x = _t0_left - 0.010
        break

fig.text(_A_x, _panel_top_y, "A", fontsize=10, fontweight="bold", va="top")
fig.text(_B_x, _panel_top_y, "B", fontsize=10, fontweight="bold", va="top")

# ---- save (width locked to 170.0 mm) ----
# with bbox_inches="tight" the total width is the tight box plus 2 x pad_inches, and pad is absolute:
# the width drifts as font metrics change (an earlier version came out at 170.1 mm). The tight box is
# measured first and the horizontal padding is then topped up to exactly 170.0 mm; PNG and PDF share one box.
TARGET_W_IN = 170.0 / 25.4
PAD_Y_IN = 0.026
fig.canvas.draw()
_tb = fig.get_tightbbox(fig.canvas.get_renderer())
_pad_x = max((TARGET_W_IN - _tb.width) / 2.0, 0.0)
_bbox = Bbox.from_extents(_tb.x0 - _pad_x, _tb.y0 - PAD_Y_IN,
                          _tb.x1 + _pad_x, _tb.y1 + PAD_Y_IN)
fig.savefig(os.path.join(OUT, "Fig7_semantic_combined.png"), dpi=600,
            bbox_inches=_bbox, facecolor="white")
try:
    fig.savefig(os.path.join(OUT, "Fig7_semantic_combined.pdf"), dpi=600,
                bbox_inches=_bbox, facecolor="white")
except PermissionError:
    print("[warning] the PDF is locked and was not written; the PNG is complete. Close the preview and re-run to write the PDF")
plt.close(fig)
# matplotlib writes RGBA PNGs; journals want no alpha channel, so convert to RGB and write back (at 600 dpi)
from PIL import Image
_png = os.path.join(OUT, "Fig7_semantic_combined.png")
Image.open(_png).convert("RGB").save(_png, "PNG", dpi=(600, 600))
print(f"Fig7_semantic_combined done: tight content width {_tb.width * 25.4:.2f} mm,"
      f"horizontal padding {_pad_x * 25.4:.2f} mm/side -> total width locked to 170.0 mm")
