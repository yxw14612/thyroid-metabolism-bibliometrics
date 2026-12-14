# -*- coding: utf-8 -*-
"""
22_fig8_combined.py - topic bar chart and topic x year stream graph, panels A + B

Figure: Fig. 8 (03_figures/Fig8_topic_bar_and_stream.*).

Layout: A is the bar chart on top, B the stream graph below. The stack order in B is reversed so
that T0 sits at the top, which makes both panels read T0 -> T10 downwards with one colour order.

Input (read only; no model is re-run and no data are changed):
  01_data/bertopic_pubmedbert_577/topic_info_pubmedbert.csv (Topic, Count)
  01_data/bertopic_pubmedbert_577/topic_year_matrix.csv     (11 x 25 document counts)
Both are shipped intermediates built once by the authors. Checks: counts sum to 511, and 511 + 66 outliers = 577;
every row of the year matrix sums to its Count (asserted in the script).

Layout notes: 170 mm text width, finished size 170.0 x 146.8 mm at 600 dpi; Arial throughout,
6-7 pt in-figure text, 10 pt bold panel letters; the colour key (T0-T10) sits outside panel B on
the left, single column, 5 pt, no frame, vertically centred; panel A left spine 0.283, panel B
left spine 0.118.

Run: python 22_fig8_combined.py
Output: 03_figures/Fig8_topic_bar_and_stream.pdf / .png
"""
import os
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.gridspec import GridSpec
from matplotlib.lines import Line2D

matplotlib.rcParams["font.family"] = "Arial"
matplotlib.rcParams["pdf.fonttype"] = 42   # embed as TrueType subset; avoids Type 3
matplotlib.rcParams["axes.linewidth"] = 0.6
matplotlib.rcParams["xtick.major.width"] = 0.6
matplotlib.rcParams["ytick.major.width"] = 0.6
matplotlib.rcParams["xtick.major.size"] = 2.0
matplotlib.rcParams["ytick.major.size"] = 2.0

BASE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(BASE, "..", "01_data", "bertopic_pubmedbert_577")
OUT = os.path.join(BASE, "..", "03_figures")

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
PAL = ["#332288", "#117733", "#44AA99", "#88CCEE", "#DDCC77",
       "#CC6677", "#AA4499", "#882255", "#DDAA33", "#661100", "#999933"]


def topic_color(t):
    return PAL[t % len(PAL)]


# ---- 1. read the cached data and run the consistency checks ----
info = pd.read_csv(os.path.join(DATA, "topic_info_pubmedbert.csv"), usecols=["Topic", "Count"])
info = info[info["Topic"] != -1].sort_values("Count", ascending=False).reset_index(drop=True)
ty = pd.read_csv(os.path.join(DATA, "topic_year_matrix.csv"), index_col=0)
ty = ty.reindex(info["Topic"].tolist())

counts = info["Count"].values
order = info["Topic"].astype(int).tolist()          # by descending Count = T0..T10
assert counts.sum() == 511, counts.sum()
assert (ty.sum(axis=1).values == counts).all(), "year matrix rows do not sum to Count"
assert order == list(range(11)), order

years = np.array([int(c) for c in ty.columns])
mat = ty.values.astype(float)                        # 11 × 25
print(f"[1] checks passed: 11 topics, {int(counts.sum())} documents (+66 outliers = 577);"
      f"years {years.min()}-{years.max()}")

# ---- 2. canvas ----
W = 170 / 25.4
H = 158 / 25.4
fig = plt.figure(figsize=(W, H))
gs = GridSpec(2, 1, figure=fig, height_ratios=[1.0, 0.95],
              left=0.283, right=0.988, top=0.945, bottom=0.085, hspace=0.34)

# ---- 3. panel A: topic bar chart (T0 at the top) ----
axA = fig.add_subplot(gs[0])
ypos = np.arange(len(order))[::-1]
axA.barh(ypos, counts, height=0.72, color=[topic_color(t) for t in order],
         edgecolor="none", zorder=3)
for y, c in zip(ypos, counts):
    axA.text(c + 1.5, y, str(int(c)), va="center", ha="left", fontsize=6, zorder=4)
axA.set_yticks(ypos)
axA.set_yticklabels([f"T{t}: {TOPIC_LABELS[t]}" for t in order], fontsize=6.5)
axA.set_xlim(0, 100)
axA.set_xticks([0, 20, 40, 60, 80, 100])
axA.tick_params(axis="x", labelsize=6.5, pad=2)
axA.tick_params(axis="y", length=0, pad=2)
axA.set_xlabel("Number of documents", fontsize=7, labelpad=3)
axA.spines["top"].set_visible(False)
axA.spines["right"].set_visible(False)
axA.set_ylim(-0.75, len(order) - 0.25)

# ---- 4. panel B: topic x year stream graph (stack reversed so T0 is on top) ----
axB = fig.add_subplot(gs[1])
draw_order = order[::-1]                 # stackplot draws bottom-up: whatever is drawn first sits at the bottom
y_draw = mat[[order.index(t) for t in draw_order]]
axB.stackplot(years, y_draw, colors=[topic_color(t) for t in draw_order],
              alpha=0.92, linewidth=0)
axB.set_xlim(years.min() - 0.4, years.max() + 0.4)
axB.set_ylim(0, 80)
axB.set_xticks([2001, 2005, 2010, 2015, 2020, 2025])
axB.set_yticks([0, 20, 40, 60, 80])
axB.tick_params(labelsize=6.5, pad=2)
axB.set_xlabel("Year", fontsize=7, labelpad=3)
axB.set_ylabel("Number of documents", fontsize=7, labelpad=3)
axB.spines["top"].set_visible(False)
axB.spines["right"].set_visible(False)

# legend placed outside, left of panel B
_b0 = axB.get_position()
_B_LEFT = 0.118
axB.set_position([_B_LEFT, _b0.y0, 0.988 - _B_LEFT, _b0.height])

# colour key (T labels) in the empty area left of B, vertically centred, single column
keys = [Line2D([], [], marker="s", linestyle="none", markersize=3.0,
               markerfacecolor=topic_color(t), markeredgecolor="none", label=f"T{t}")
        for t in order]
_b = axB.get_position()
lg = fig.legend(handles=keys, loc="center left",
                bbox_to_anchor=(0.012, (_b.y0 + _b.y1) / 2),
                bbox_transform=fig.transFigure,
                fontsize=5, frameon=False, ncol=1,
                columnspacing=0.6, handletextpad=0.35, handlelength=0.8,
                borderpad=0.10, borderaxespad=0.0, labelspacing=0.42)

# ---- 5. panel letters ----
fig.canvas.draw()
_a = axA.get_position()
_b = axB.get_position()
fig.text(0.004, _a.y1 + 0.020, "A", fontsize=10, fontweight="bold", va="top")
fig.text(0.004, _b.y1 + 0.020, "B", fontsize=10, fontweight="bold", va="top")

# ---- 6. save (PNG first; the PDF step tolerates a locked file) ----
png = os.path.join(OUT, "Fig8_topic_bar_and_stream.png")
fig.savefig(png, dpi=600, bbox_inches="tight", pad_inches=0.016, facecolor="white")
try:
    fig.savefig(os.path.join(OUT, "Fig8_topic_bar_and_stream.pdf"), bbox_inches="tight",
                pad_inches=0.016, facecolor="white")
except PermissionError:
    print("[warning] the PDF is locked and was not written; the PNG is complete. Close the preview and re-run to write the PDF")
plt.close(fig)

from PIL import Image
Image.open(png).convert("RGB").save(png, "PNG", dpi=(600, 600))   # RGBA -> RGB
im = Image.open(png)
print(f"[2] output: {png}  {im.size[0]}x{im.size[1]}px  "
      f"{im.size[0]/600*25.4:.1f}×{im.size[1]/600*25.4:.1f}mm @600dpi")
