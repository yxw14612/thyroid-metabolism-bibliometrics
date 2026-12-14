# =============================================================================
# 17c1_fig4_cocitation.R — Fig.4 co-citation network (standalone script)
#
#   Shared functions and globals are in fig_net_common.R.
#   This script produces only the Fig.4 co-citation layer (L3); re-running it does not affect Fig.5/Fig.6.
#
#   Output: Fig4_cocitation_512.pdf / .png
# =============================================================================
args <- commandArgs(trailingOnly = FALSE)
fa <- grep("^--file=", args, value = TRUE)
script_dir <- if (length(fa)) dirname(normalizePath(sub("^--file=", "", fa[1]))) else getwd()
proj <- normalizePath(file.path(script_dir, ".."))
source(file.path(script_dir, "fig_net_common.R"))

# Fig.4 co-citation (L3; top-50 classic references + cluster-grouped layout + faded edges + top-15 labels)
render_fig("L3_cocitation_scopus484", "L3_cocitation_wos455",
           kind = "cocitation", top_n = 50, out_name = "Fig4_cocitation_512",
           label_top = 15, gap = 0.40, fs_label = 1.41, edge_alpha = 0.05,
           spread_top_n = 50, fit_canvas = TRUE, fit_pad = 0.18,
           cluster_groups = TRUE, cluster_sep = 0.55, cluster_shrink = 0.15,
           cluster_inner_gap = 0.09, label_halo = FALSE,
           nudge_yS = c("TORREGROSSA 2012" = -0.02),
           nudge_xW = c("VON ROEMELING CA 2015" = -0.06,
                        "WARBURG O 1956" = -0.04))

cat("Fig4_cocitation_512 done\n")
