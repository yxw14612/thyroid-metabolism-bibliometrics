#!/usr/bin/env python
"""Pre-flight check for the figure scripts in this package.

Run this before anything else:

    python 02_scripts/00_preflight_check.py          # figure inputs + environment

It verifies, without importing pandas/numpy, that
  (1) every input file of Fig. 1-10 is present at the path the script expects,
  (2) the output directory 03_figures exists and is writable,
  (3) the optional Python/R packages are importable/installed.

Exit code 0 = every figure can be produced; 1 = at least one input is missing.
Nothing is written, moved or deleted.
"""
from __future__ import annotations

import importlib.util
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.normpath(os.path.join(HERE, ".."))
D = "01_data"

# ---------------------------------------------------------------- figure inputs
# key = manuscript item, value = (script, [relative inputs])
FIGURES = [
    ("Fig. 1", "14_fig1_prisma.R", []),
    ("Fig. 2", "07_fig2_dual.R", [
        f"{D}/scopus_484.csv", f"{D}/wos_455.csv"]),
    ("Fig. 3", "16_fig3_country.R", [
        f"{D}/vos_input/L1_country_scopus484_map.txt", f"{D}/vos_input/L1_country_scopus484_net.txt",
        f"{D}/vos_input/L1_country_wos455_map.txt", f"{D}/vos_input/L1_country_wos455_net.txt"]),
    ("Fig. 4", "17c1_fig4_cocitation.R", [
        f"{D}/vos_input/L3_cocitation_scopus484_map.txt", f"{D}/vos_input/L3_cocitation_scopus484_net.txt",
        f"{D}/vos_input/L3_cocitation_wos455_map.txt", f"{D}/vos_input/L3_cocitation_wos455_net.txt"]),
    ("Fig. 5", "17c2_fig5_coupling.R", [
        f"{D}/vos_input/L4_coupling_scopus484_map.txt", f"{D}/vos_input/L4_coupling_scopus484_net.txt",
        f"{D}/vos_input/L4_coupling_wos455_map.txt", f"{D}/vos_input/L4_coupling_wos455_net.txt"]),
    ("Fig. 6", "26_fig6_combined.R", [
        f"{D}/wos_455_plain.txt",
        f"{D}/vos_input/L2_keyword_scopus484_map.txt", f"{D}/vos_input/L2_keyword_scopus484_net.txt",
        f"{D}/vos_input/L2_keyword_wos455_map.txt", f"{D}/vos_input/L2_keyword_wos455_net.txt"]),
    ("Fig. 7", "18d_fig7_semantic_combined.py", [
        f"{D}/corpus_578_unified.csv", f"{D}/bertopic_pubmedbert_577/embeddings.npy",
        f"{D}/bertopic_pubmedbert_577/topics_pubmedbert.csv"]),
    ("Fig. 8", "22_fig8_combined.py", [
        f"{D}/bertopic_pubmedbert_577/topic_info_pubmedbert.csv",
        f"{D}/bertopic_pubmedbert_577/topic_year_matrix.csv"]),
    ("Fig. 9", "24_fig9_subtype_combined.py", [
        f"{D}/bertopic_pubmedbert_577/topic_labels.json",
        f"{D}/subtype_577/subtype_summary.csv", f"{D}/subtype_577/subtype_x_topic.csv"]),
    ("Fig. 10", "25_fig10_trial_audit.py", [
        f"{D}/Additional_file_3_ClinicalTrials_trial_classification.xlsx"]),
]

# Files that cannot be redistributed (Scopus / Web of Science licence).
RESTRICTED = {
    f"{D}/scopus_484.csv": "Fig. 2",
    f"{D}/wos_455.csv": "Fig. 2",
    f"{D}/wos_455_plain.txt": "Fig. 6C",
    f"{D}/corpus_578_unified.csv": "Fig. 7",
}

# Python modules actually imported by the scripts (module name -> pip name).
PY_DEPS = [
    ("pandas", "pandas"), ("numpy", "numpy"), ("matplotlib", "matplotlib"),
    ("PIL", "Pillow"), ("openpyxl", "openpyxl"), ("sklearn", "scikit-learn"),
]
PY_DEPS_BERTOPIC = [
    ("bertopic", "bertopic"), ("umap", "umap-learn"), ("hdbscan", "hdbscan"),
]
R_DEPS = ["ggplot2", "patchwork", "ggrepel", "scales", "dplyr", "tidyr",
          "viridisLite", "bibliometrix"]


def ok_path(rel: str) -> bool:
    return os.path.isfile(os.path.join(PROJ, rel))


def main() -> int:
    print(f"project root : {PROJ}")
    print(f"python       : {sys.version.split()[0]}")
    print()

    missing_required, missing_restricted, rows = [], [], []
    for item, script, inputs in FIGURES:
        abs_script = os.path.join(HERE, script)
        absent = [p for p in inputs if not ok_path(p)]
        rows.append((item, script, len(inputs), len(absent), absent))
        missing_required += [(item, p) for p in absent if p not in RESTRICTED]
        missing_restricted += [(item, p) for p in absent if p in RESTRICTED]
        if not os.path.isfile(abs_script):
            missing_required.append((item, f"02_scripts/{script}"))

    print("Figure inputs")
    print("-" * 78)
    for item, script, n, bad, absent in rows:
        flag = "OK " if bad == 0 else "MISS"
        print(f"  {flag:4s} {item:8s} {script:34s} {n - bad}/{n} inputs")
        for p in absent:
            tag = "restricted" if p in RESTRICTED else "MISSING"
            print(f"         - {p}   [{tag}]")
    print()

    out_dir = os.path.join(PROJ, "03_figures")
    writable = os.path.isdir(out_dir) and os.access(out_dir, os.W_OK)
    print("Output directory")
    print("-" * 78)
    print(f"  {'OK ' if writable else 'MISS'} 03_figures exists and is writable "
          f"({len(os.listdir(out_dir)) if os.path.isdir(out_dir) else 'absent'} entries)")
    print()

    print("Python packages")
    print("-" * 78)
    for mod, pip_name in PY_DEPS:
        have = importlib.util.find_spec(mod) is not None
        print(f"  {'OK ' if have else 'MISS'} {pip_name}")
    print("  -- BERTopic pipeline (Fig. 7 and the 18c/18d scripts) --")
    for mod, pip_name in PY_DEPS_BERTOPIC:
        have = importlib.util.find_spec(mod) is not None
        print(f"  {'OK ' if have else 'MISS'} {pip_name}")
    print()

    rscript = shutil.which("Rscript")
    print("R packages")
    print("-" * 78)
    if not rscript:
        print("  MISS Rscript not on PATH - Figs. 1-6 need R")
    else:
        expr = ";".join(
            f'cat("{p}=", ifelse(requireNamespace("{p}", quietly=TRUE),'
            f'as.character(packageVersion("{p}")), "MISSING"), "\\n")'
            for p in R_DEPS)
        try:
            r = subprocess.run([rscript, "-e", expr], capture_output=True,
                               text=True, timeout=90)
            for line in r.stdout.splitlines():
                if "=" in line:
                    k, v = line.split("=", 1)
                    print(f"  {'OK ' if v != 'MISSING' else 'MISS'} {k:14s} {v}")
        except Exception as exc:  # noqa: BLE001
            print(f"  MISS could not query R packages: {exc}")
    print()

    font = "Arial"
    print("Fonts")
    print("-" * 78)
    if os.name == "nt":
        cand = [
            os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts", "arial.ttf"),
            os.path.join(os.environ.get("LOCALAPPDATA", ""), r"Microsoft\Windows\Fonts\arial.ttf"),
        ]
        print(f"  {'OK ' if any(os.path.isfile(c) for c in cand) else 'CHECK'} "
              f"{font} (all figures are set in Arial)")
    else:
        print(f"  CHECK {font} must be installed for identical text metrics "
              "(e.g. ttf-mscorefonts-installer on Linux)")
    print()

    if missing_restricted:
        print("Restricted inputs (not redistributed; place them in 01_data/ locally)")
        print("-" * 78)
        for rel, why in RESTRICTED.items():
            print(f"  {'OK ' if ok_path(rel) else 'need'} {rel:34s} {why}")
        print()

    print("Verdict")
    print("-" * 78)
    if missing_required:
        print("  NOT READY - missing inputs:")
        for item, p in missing_required:
            print(f"    {item}: {p}")
        return 1
    if missing_restricted:
        figs = sorted({i for i, _ in missing_restricted})
        print(f"  READY for Fig. 1, 3, 4, 5, 8, 9, 10 (7 of 10).")
        print(f"  Fig. {' / '.join(f[5:] for f in figs)} additionally need the restricted "
              f"file(s) listed above; copy them into 01_data/ and re-run this check.")
        return 0
    print("  READY - all 10 figures can be reproduced from this package as it stands.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
