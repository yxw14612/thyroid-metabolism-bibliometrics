# -*- coding: utf-8 -*-
"""
25_fig10_trial_audit.py - clinical-trial translational audit figure

Figure: Fig. 10 (03_figures/Fig10_clinical_trial_audit.*).

Input: 01_data/Additional_file_3_ClinicalTrials_trial_classification.xlsx, sheet trials_783
(columns Start year / Category). All counts are read from that sheet and none is hard-coded; the
script only counts and draws.
  A: the three categories with counts and shares, total in the centre.
  B: yearly counts 2000-2025; the kinase and metabolic lines must sum to the two sub-counts of A
     (asserted in the script; no figure is written if they disagree).

Layout: A is a donut (startangle 126 degrees, counterclock False, ring width 0.62, inner 0.68 /
outer 1.30, external leader labels, total and "trials" in the centre); B is a line plot over time
with a horizontal legend above the axis. 8 pt in-figure text, 12 pt centre total, 10 pt bold
panel letters.

Run: python 25_fig10_trial_audit.py
Output: 03_figures/Fig10_clinical_trial_audit.pdf / .png (170.0 x 84.0 mm at 600 dpi)
"""
import os
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.gridspec import GridSpec
from matplotlib.ticker import MultipleLocator

matplotlib.rcParams["font.family"] = "Arial"
# JTM requires embedded fonts: pdf.fonttype=42 embeds TrueType subsets.
matplotlib.rcParams["pdf.fonttype"] = 42
matplotlib.rcParams["axes.linewidth"] = 0.6
matplotlib.rcParams["xtick.major.width"] = 0.6
matplotlib.rcParams["ytick.major.width"] = 0.6
matplotlib.rcParams["xtick.major.size"] = 2.0
matplotlib.rcParams["ytick.major.size"] = 2.0

BASE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(BASE, "..", "03_figures")
XLSX = os.path.join(BASE, "..", "01_data",
                    "Additional_file_3_ClinicalTrials_trial_classification.xlsx")

# ---- 1. data: read the additional table directly (no intermediate version) ----
assert os.path.isfile(XLSX), f"additional table not found: {XLSX}"
df = pd.read_excel(XLSX, sheet_name="trials_783", usecols=["NCT ID", "Start year", "Category"])
df["Start year"] = pd.to_numeric(df["Start year"], errors="coerce")
df = df.dropna(subset=["Start year", "Category"]).copy()
df["Start year"] = df["Start year"].astype(int)
assert df["Start year"].between(2000, 2025).all(), "all start years must fall in 2000-2025"

CAT_ORDER = [("Kinase inhibitor", "#C0392B"),
             ("Metabolic intervention", "#2471A3"),
             ("Other", "#BFC9CA")]
_cnt = df["Category"].value_counts()
assert set(_cnt.index) == {c for c, _ in CAT_ORDER}, f"undefined category present: {set(_cnt.index)}"

COMP = [(name, int(_cnt[name]), col) for name, col in CAT_ORDER]
N_TOT = len(df)
assert sum(n for _, n, _ in COMP) == N_TOT, "panel A categories must add up to the row count"

YEARS = np.arange(2000, 2026)
_tab = (df.groupby(["Start year", "Category"]).size().unstack(fill_value=0))


def _series(cat):
    return np.array([int(_tab.loc[y, cat]) if (y in _tab.index and cat in _tab.columns) else 0
                     for y in YEARS])


KIN = _series("Kinase inhibitor")
MET = _series("Metabolic intervention")
assert len(KIN) == len(MET) == len(YEARS) == 26
assert KIN.sum() == COMP[0][1] and MET.sum() == COMP[1][1], "the two lines of B must equal the two sub-counts of A"
assert COMP[0][0] == "Kinase inhibitor" and COMP[1][0] == "Metabolic intervention"
print(f"[1] read from the additional table: {os.path.relpath(XLSX, BASE)}; {N_TOT} trials")
print(f"    panel A {[(n, c) for n, c, _ in COMP]}; panel B total {KIN.sum()}+{MET.sum()}"
      f"={KIN.sum() + MET.sum()}, matching the two sub-counts of A")

# ---- 2. canvas (JTM full width, 170 mm) ----
W, H = 170 / 25.4, 84 / 25.4
fig = plt.figure(figsize=(W, H))
gs = GridSpec(1, 2, figure=fig, width_ratios=[1.16, 1.04],
              left=0.028, right=0.985, top=0.872, bottom=0.104, wspace=0.14)

# ---- 3. panel A: composition donut (ring chart with external leader labels) ----
axA = fig.add_subplot(gs[0])
_a0 = axA.get_position()
axA.set_position([_a0.x0, 0.012, _a0.width, 0.948])
vals = [n for _, n, _ in COMP]
cols = [c for _, _, c in COMP]
wedges, _ = axA.pie(vals, colors=cols, startangle=126, counterclock=False, radius=1.30, center=(-0.30, 0),
                    wedgeprops=dict(width=0.62, edgecolor="white", linewidth=0.5))
axA.text(-0.30, 0.095, f"{N_TOT}", ha="center", va="center", fontsize=12,
         fontweight="bold", color="#222222")
axA.text(-0.30, -0.165, "trials", ha="center", va="center", fontsize=8, color="#777777")

TARGET = {"Kinase inhibitor": 90, "Metabolic intervention": 26, "Other": -90}
R_LAB = 1.55
for w, (name, n, col) in zip(wedges, COMP):
    th = np.deg2rad((w.theta1 + w.theta2) / 2.0)
    tt = np.deg2rad(TARGET[name])
    x1, y1 = -0.30 + R_LAB * np.cos(tt), R_LAB * np.sin(tt)
    _c = np.cos(tt)
    ha = "center" if abs(_c) < 1e-6 else ("left" if _c > 0 else "right")
    txt = name.replace(" intervention", "\nintervention") + f"\n{n} ({n / N_TOT * 100:.1f}%)"
    axA.annotate(txt, xy=(-0.30 + np.cos(th), np.sin(th)), xytext=(x1, y1),
                 ha=ha, va="center", fontsize=8, color="#333333",
                 linespacing=1.0, zorder=5,
                 arrowprops=dict(arrowstyle="-", lw=0.5, color=col,
                                 shrinkA=1.5, shrinkB=2.0,
                                 connectionstyle="arc3,rad=0"))
axA.set_xlim(-1.95, 1.88)
axA.set_ylim(-1.84, 1.84)
axA.set_aspect("equal")
axA.axis("off")
print("[A] wedge angles:", [(round(w.theta1, 1), round(w.theta2, 1)) for w in wedges])

# ---- 4. panel B: line plot over time ----
axB = fig.add_subplot(gs[1])
for arr, name, col in [(KIN, "Kinase inhibitor", "#C0392B"),
                       (MET, "Metabolic intervention", "#2471A3")]:
    axB.plot(YEARS, arr, "-o", color=col, lw=1.0, ms=2.6, mfc=col,
             mec="white", mew=0.5, label=name, zorder=3, clip_on=False)
axB.set_xlim(1999, 2026)
axB.set_ylim(-0.8, 19.6)
axB.xaxis.set_major_locator(MultipleLocator(5))
axB.yaxis.set_major_locator(MultipleLocator(5))
axB.tick_params(axis="both", labelsize=8, pad=2)
axB.set_xlabel("Trial start year", fontsize=8, labelpad=3)
axB.set_ylabel("Number of trials", fontsize=8, labelpad=3)
for sp in ("top", "right"):
    axB.spines[sp].set_visible(False)
_bx = axB.get_position().x0 - 0.010
lg = axB.legend(loc="upper left", bbox_to_anchor=(_bx, 0.960),
                bbox_transform=fig.transFigure, fontsize=8,
                ncol=2, frameon=False, handlelength=1.3, handletextpad=0.45,
                columnspacing=1.6, borderpad=0.0, borderaxespad=0.0,
                labelspacing=0.3, markerscale=0.9)

# ---- 5. panel letters (10 pt bold) ----
fig.canvas.draw()
_a, _b = axA.get_position(), axB.get_position()
_letter_y = 0.990
fig.text(0.004, _letter_y, "A", fontsize=10, fontweight="bold", va="top")
fig.text(_b.x0 - 0.067, _letter_y, "B", fontsize=10, fontweight="bold", va="top")

# ---- 6. save (PNG first, then PDF; a locked PDF does not abort) ----
png = os.path.join(OUT, "Fig10_clinical_trial_audit.png")
pdf = os.path.join(OUT, "Fig10_clinical_trial_audit.pdf")
fig.savefig(png, dpi=600, facecolor="white")
try:
    fig.savefig(pdf, facecolor="white")
except PermissionError:
    print("[warning] the PDF is locked and was not written; the PNG is complete")
plt.close(fig)

from PIL import Image
Image.open(png).convert("RGB").save(png, "PNG", dpi=(600, 600))   # RGBA -> RGB
im = Image.open(png)
print(f"[2] {png}  {im.size[0]}×{im.size[1]}px  "
      f"{im.size[0] / 600 * 25.4:.1f}×{im.size[1] / 600 * 25.4:.1f}mm @600dpi")
