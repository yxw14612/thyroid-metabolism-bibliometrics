# -*- coding: utf-8 -*-
"""
24_fig9_subtype_combined.py - subtype distribution (lollipop) and subtype group x topic heatmap
(transposed), panels A + B

Figure: Fig. 9 (03_figures/Fig9_subtype_combined.*).

Layout: A on top, B below, 170 mm wide.
  A: horizontal lollipop of the seven subtypes in lineage order, n (%) on a denominator of 577
     (includes the 66 outliers); left 0.305, right 0.985, 6 pt tick labels.
  B: subtype group x topic heatmap, transposed to 11 topic rows x 4 subtype-group columns;
     left 0.272, heatmap out to 0.945, height ratios [56, 104], colour-bar pad 0.035, 6 pt ticks.

Input (read only): 01_data/subtype_577/subtype_summary.csv (seven categories for panel A) and
01_data/subtype_577/subtype_x_topic.csv (four groups x 11 topics, total 511, for panel B).
No re-classification and no re-computation of chi-square.

Denominators (stated in the legend, not hard-coded in the figure): A uses 577, B uses 511
(the 66 outliers carry no topic). The "Other/oncocytic" column of B is the sum of
other/unspecified and oncocytic, which are adjacent in panel A.

Run: python 24_fig9_subtype_combined.py
Output: 03_figures/Fig9_subtype_combined.pdf / .png (170 mm wide, 600 dpi)
"""
import os
import json
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.gridspec import GridSpec
from matplotlib.ticker import MultipleLocator

matplotlib.rcParams["font.family"] = "Arial"
matplotlib.rcParams["pdf.fonttype"] = 42   # embed as TrueType subset; avoids Type 3
matplotlib.rcParams["axes.linewidth"] = 0.6
matplotlib.rcParams["xtick.major.width"] = 0.6
matplotlib.rcParams["ytick.major.width"] = 0.6
matplotlib.rcParams["xtick.major.size"] = 2.0

BASE = os.path.dirname(os.path.abspath(__file__))
SUB = os.path.join(BASE, "..", "01_data", "subtype_577")
DATA = os.path.join(BASE, "..", "01_data", "bertopic_pubmedbert_577")
OUT = os.path.join(BASE, "..", "03_figures")
N_TOTAL = 577

with open(os.path.join(DATA, "topic_labels.json"), encoding="utf-8") as f:
    TLAB = json.load(f)

# ---- display order and colours for panel A (by lineage, not by count) ----
LAYOUT = [
    ("PTC",               "PTC",               "#117733"),
    ("FTC",               "FTC",               "#44AA99"),
    ("oncocytic",         "Oncocytic/Hürthle", "#88CCEE"),
    ("PDTC",              "PDTC",              "#DDAA33"),
    ("ATC",               "ATC",               "#CC6677"),
    ("MTC",               "MTC",               "#AA4499"),
    ("other/unspecified", "Other/unspecified", "#BBBBBB"),
]
SEP_AFTER = {2, 4, 5}

# ---- 1. read the data and run the checks ----
s = pd.read_csv(os.path.join(SUB, "subtype_summary.csv"), encoding="utf-8-sig")
cnt = dict(zip(s["subtype"], s["count"]))
vals = [int(cnt[k]) for k, _, _ in LAYOUT]
assert sum(vals) == N_TOTAL

x = pd.read_csv(os.path.join(SUB, "subtype_x_topic.csv"), encoding="utf-8-sig")
GROUPS = ["DTC", "MTC", "ATC-PDTC", "other-unspecified"]
GNAMES = ["DTC", "MTC", "ATC–PDTC", "Other/oncocytic"]
gtot = {g: int(x.loc[x["group"] == g, "total"].iloc[0]) for g in GROUPS}
assert sum(gtot.values()) == 511, gtot
TOPICS = [int(c.split("_")[1]) for c in x.columns if c.startswith("topic_")]
assert TOPICS == list(range(11)), TOPICS
M = np.array([[int(x.loc[x["group"] == g, f"topic_{t}"].iloc[0]) for g in GROUPS]
              for t in TOPICS], dtype=float)            # 11 topics x 4 groups
assert M.sum() == 511, M.sum()
PROP = M / np.array([gtot[g] for g in GROUPS])[None, :]  # column-normalised: each column = 100%
print(f"[1] panel A total {sum(vals)}; panel B total {int(M.sum())} ({gtot}); max column share {PROP.max():.3f}")

# ---- 2. canvas ----
W, H = 170 / 25.4, 168 / 25.4
fig = plt.figure(figsize=(W, H))
gs = GridSpec(2, 1, figure=fig, height_ratios=[56, 104],
              left=0.305, right=0.945, top=0.978, bottom=0.050, hspace=0.20)

# ---- 3. panel A: lollipop ----
axA = fig.add_subplot(gs[0])
_a0 = axA.get_position()
axA.set_position([0.305, _a0.y0, 0.985 - 0.305, _a0.height])
ys = list(range(len(LAYOUT)))[::-1]
for y, (k, name, col), v in zip(ys, LAYOUT, vals):
    axA.hlines(y, 0, v, color=col, lw=1.0, alpha=0.50, zorder=2)
    axA.plot(v, y, "o", ms=4.8, mfc=col, mec="white", mew=0.7, zorder=3)
    axA.text(v + 5, y, f"{v} ({v / N_TOTAL * 100:.1f}%)", va="center", ha="left",
             fontsize=6.5, color="#333333", zorder=4)
for i in SEP_AFTER:
    axA.axhline(len(LAYOUT) - 1 - i - 0.5, color="#dddddd", lw=0.5, zorder=1)
axA.set_yticks(ys)
axA.set_yticklabels([n for _, n, _ in LAYOUT], fontsize=7)
axA.set_ylim(-0.58, len(LAYOUT) - 0.42)
axA.set_xlim(0, 258)
axA.xaxis.set_major_locator(MultipleLocator(50))
axA.tick_params(axis="x", labelsize=6, pad=3)
axA.tick_params(axis="y", length=0, pad=3)
axA.set_xlabel("Number of records (n = 577)", fontsize=7, labelpad=3)
for sp in ("top", "right"):
    axA.spines[sp].set_visible(False)

# ---- 4. panel B: transposed heatmap (11 topic rows x 4 group columns) ----
axB = fig.add_subplot(gs[1])
_b0 = axB.get_position()
axB.set_position([0.272, _b0.y0, 0.945 - 0.272, _b0.height])
import matplotlib.colors as mcolors
vmax = float(np.ceil(PROP.max() * 20) / 20)
norm = mcolors.PowerNorm(gamma=0.65, vmin=0, vmax=vmax)
# pcolormesh rather than imshow: imshow always becomes a bitmap in the PDF (100 dpi default),
# pcolormesh draws one vector rectangle per cell, so the PDF stays fully vector, colour bar included.
im = axB.pcolormesh(np.arange(len(GROUPS) + 1) - 0.5, np.arange(len(TOPICS) + 1) - 0.5, PROP,
                    cmap="Reds", norm=norm, shading="flat", antialiased=False)
axB.invert_yaxis()          # matches imshow's default origin="upper"
axB.set_aspect("auto")
axB.set_xticks(range(len(GROUPS)))
axB.set_xticklabels([f"{n}\n(n = {gtot[g]})" for n, g in zip(GNAMES, GROUPS)], fontsize=6.5)
axB.set_yticks(range(len(TOPICS)))
axB.set_yticklabels([f"T{t}: {TLAB[str(t)]}" for t in TOPICS], fontsize=6.5)
axB.tick_params(axis="y", length=0, pad=5)
axB.tick_params(axis="x", length=0, pad=2)
for sp in axB.spines.values():
    sp.set_visible(False)
axB.set_xticks(np.arange(-0.5, len(GROUPS), 1), minor=True)
axB.set_yticks(np.arange(-0.5, len(TOPICS), 1), minor=True)
axB.grid(which="minor", color="white", lw=0.8)
axB.tick_params(which="minor", length=0)
for i in range(len(TOPICS)):
    for j in range(len(GROUPS)):
        v = PROP[i, j]
        axB.text(j, i, f"{v:.2f}", ha="center", va="center", fontsize=6,
                 color="white" if v > 0.55 * vmax else "#222222")
cb = fig.colorbar(im, ax=axB, fraction=0.030, pad=0.035, aspect=16,
                  ticks=[0, 0.05, 0.10, 0.20, 0.30, 0.45])
cb.ax.tick_params(labelsize=6, width=0.5, length=1.5)
# the colour-bar body (cb.solids, a QuadMesh) is rasterized=True by default and would become a
# 3 mm bitmap; switching it off exports the bar as vector rectangles (the 600 dpi raster output is unchanged).
cb.solids.set_rasterized(False)
cb.set_label("Proportion within subtype group", fontsize=6, labelpad=2)
cb.outline.set_linewidth(0.4)

# ---- 5. panel letters ----
fig.canvas.draw()
_a, _b = axA.get_position(), axB.get_position()
fig.text(0.004, _a.y1 + 0.012, "A", fontsize=10, fontweight="bold", va="top")
fig.text(0.004, _b.y1 + 0.012, "B", fontsize=10, fontweight="bold", va="top")

# ---- 6. save (PNG first, then PDF) ----
png = os.path.join(OUT, "Fig9_subtype_combined.png")
fig.savefig(png, dpi=600, facecolor="white")
try:
    fig.savefig(os.path.join(OUT, "Fig9_subtype_combined.pdf"), dpi=600, facecolor="white")
except PermissionError:
    print("[warning] the PDF is locked and was not written; the PNG is complete")
plt.close(fig)

from PIL import Image
Image.open(png).convert("RGB").save(png, "PNG", dpi=(600, 600))   # RGBA -> RGB
im2 = Image.open(png)
print(f"[2] output {png}  {im2.size[0]}x{im2.size[1]}px  "
      f"{im2.size[0]/600*25.4:.1f}×{im2.size[1]/600*25.4:.1f}mm @600dpi")
