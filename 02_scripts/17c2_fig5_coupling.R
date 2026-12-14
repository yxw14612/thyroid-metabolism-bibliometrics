# =============================================================================
# 17c2_fig5_coupling.R — Fig.5 bibliographic-coupling network (standalone script)
#
#   Shared functions and globals are in fig_net_common.R (read_vos single-quote bug fixed).
#   This script produces only the Fig.5 coupling layer (L4); re-running it does not affect Fig.4/Fig.6.
#
#   Output: Fig5_coupling_512.pdf / .png
# =============================================================================
args <- commandArgs(trailingOnly = FALSE)
fa <- grep("^--file=", args, value = TRUE)
script_dir <- if (length(fa)) dirname(normalizePath(sub("^--file=", "", fa[1]))) else getwd()
proj <- normalizePath(file.path(script_dir, ".."))
source(file.path(script_dir, "fig_net_common.R"))

# Fig.5 bibliographic coupling (L4, pre-filter 120; top-15 labels; 4 pt font)
render_fig("L4_coupling_scopus484", "L4_coupling_wos455",
           kind = "coupling", top_n = 120, out_name = "Fig5_coupling_512",
           label_top = 15, fs_label = 1.41,
           nudge_yS = c("WOJAKOWSKA A 2015-2" = 0.02))

cat("Fig5_coupling_512 done\n")
