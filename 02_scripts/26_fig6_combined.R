# =============================================================================
# 26_fig6_combined.R — Fig.6 (A/B/C) built in ONE pass from the raw inputs
#
#   A/B : keyword co-occurrence networks, Scopus / WoSCC
#         data: 01_data/vos_input/L2_keyword_scopus484_{map,net}.txt
#              01_data/vos_input/L2_keyword_wos455_{map,net}.txt
#   C   : top-25 emerging keyword bubble plot
#         data: 01_data/wos_455_plain.txt  (raw WoSCC plaintext, re-parsed here)
#
#   No intermediate panel images are written and nothing is stitched: the three
#   panels are assembled in memory by patchwork and exported as one vector PDF
#   (170 x 197 mm).
#
#   Output: 03_figures/Fig6_keyword_and_emerging.pdf  (vector, 170 x 197 mm)
#           03_figures/Fig6_keyword_and_emerging.png  (600 dpi, same 170 x 197 mm)
#
#   Note on guides: panel C maps both size and fill to Frequency but keeps a
#   single merged legend (scale_fill_* guide = "legend"). Continuous colourbars
#   are avoided on purpose so the script renders identically under ggplot2 3.5.x
#   and 4.x (the 4.x S7 rewrite crashes on colourbar guides at render time).
# =============================================================================
suppressPackageStartupMessages({
  library(ggplot2); library(patchwork); library(ggrepel)
  library(bibliometrix); library(dplyr); library(tidyr); library(viridisLite)
})
args <- commandArgs(trailingOnly = FALSE)
fa <- grep("^--file=", args, value = TRUE)
script_dir <- if (length(fa)) dirname(normalizePath(sub("^--file=", "", fa[1]))) else getwd()
proj <- normalizePath(file.path(script_dir, ".."))
out_dir <- file.path(proj, "03_figures")

source(file.path(script_dir, "fig_net_common.R"))

# ---------------- A / B : keyword co-occurrence networks ----------------
tagS <- "L2_keyword_scopus484"; tagW <- "L2_keyword_wos455"
kind <- "keyword"; top_n <- 1e6; label_top <- 15; gap <- 0.30; fs_label <- 1.41
nudge_xS <- c("THYROID CARCINOMA" = 0.1, "PAPILLARY THYROID CARCINOMA" = 0.1)

rS <- read_vos(tagS); rW <- read_vos(tagW)
rS <- filter_top(rS, top_n); rW <- filter_top(rW, top_n)
rS$map$label <- clean_label(rS$map$label, kind)
rW$map$label <- clean_label(rW$map$label, kind)
rW$map <- align_to_ref(rS$map, rW$map)
rS$map <- spread_big_nodes(rS$map, top_n = 20, min_gap = gap)
rW$map <- spread_big_nodes(rW$map, top_n = 20, min_gap = gap)

pS <- panel_net(rS, "A", label_only_top = label_top, db_label = "Scopus",
                fs_label = fs_label, nudge_x = nudge_xS,
                edge_alpha = 0.30, label_halo = FALSE)
pW <- panel_net(rW, "B", label_only_top = label_top, db_label = "WoSCC",
                fs_label = fs_label,
                edge_alpha = 0.30, label_halo = FALSE)

# ---------------- C : top-25 emerging keywords ----------------
data_file <- file.path(proj, "01_data", "wos_455_plain.txt")
M <- convert2df(data_file, dbsource = "wos", format = "plaintext")
M$PY <- as.numeric(M$PY)
M <- M[!is.na(M$PY) & M$PY >= 2001 & M$PY <= 2025, ]
cat("records after cleaning:", nrow(M), "\n")

extract_kw <- function(df, col) {
  df %>%
    select(PY, all_of(col)) %>%
    filter(!is.na(.data[[col]]), .data[[col]] != "") %>%
    mutate(kw = strsplit(.data[[col]], ";")) %>%
    unnest(kw) %>%
    mutate(kw = trimws(kw), kw = tolower(kw),
           kw = gsub("-", " ", kw),
           kw = gsub("papillary thyroid carcinoma", "papillary thyroid cancer", kw)) %>%
    filter(kw != "") %>% select(PY, kw)
}
kw_all <- bind_rows(extract_kw(M, "DE"), extract_kw(M, "ID")) %>%
  group_by(PY, kw) %>% summarise(n = n(), .groups = "drop")

stopwords_kw <- c("human","humans","male","female","animal","animals",
                  "article","review","priority journal","controlled study",
                  "unclassified drug","metabolism","cell","cells","tumor",
                  "tumour","tumors","tumours","cancer","neoplasm","neoplasms",
                  "thyroid","thyroid cancer","thyroid carcinoma","carcinoma",
                  "thyroid neoplasms","prognosis","diagnosis",
                  "promotes","promote","expression","mechanisms","mechanism",
                  "activation","activates","association","associations",
                  "growth","mutations","mutation","signaling","pathway",
                  "pathways","inhibits","inhibition","induce","induces",
                  "regulates","regulation","receptor","receptors",
                  "association guidelines","risk","risk factors","survival",
                  "differentiation","identification","involvement",
                  "invasion","metastasis","proliferation","dynamics",
                  "cancer cells","tumor cells","in vitro","in vivo",
                  "roles","role","function","functions")
kw_all <- kw_all %>% filter(!kw %in% stopwords_kw)

kw_stats <- kw_all %>%
  group_by(kw) %>%
  summarise(total = sum(n), first_year = min(PY), last_year = max(PY),
            n_years = n_distinct(PY), .groups = "drop") %>%
  filter(total >= 3)
recent <- kw_all %>% filter(PY >= 2021) %>%
  group_by(kw) %>% summarise(recent_n = sum(n), .groups = "drop")
kw_stats <- left_join(kw_stats, recent, by = "kw") %>%
  mutate(recent_n = ifelse(is.na(recent_n), 0, recent_n),
         recent_share = recent_n / total,
         boom = recent_share * log(1 + recent_n))
top25 <- kw_stats %>% arrange(desc(boom)) %>% head(25)
print(as.data.frame(top25)[1:5, ], row.names = FALSE)

year_grid <- expand.grid(kw = top25$kw, PY = 2001:2025)
burst_long <- kw_all %>% right_join(year_grid, by = c("kw", "PY")) %>%
  mutate(n = ifelse(is.na(n), 0, n)) %>% arrange(kw, PY)

burst_long <- burst_long %>%
  left_join(top25 %>% select(kw, first_year, boom), by = "kw") %>%
  mutate(kw = reorder(kw, first_year))

pC <- ggplot(burst_long %>% filter(n > 0), aes(x = PY, y = kw, size = n, fill = n)) +
  geom_point(shape = 21, colour = "grey35", stroke = pt2lw(0.25)) +
  scale_size_area(name = "Frequency", max_size = 6) +
  scale_fill_viridis_c(name = "Frequency", na.value = "grey90",
                          guide = "legend") +
  scale_x_continuous(breaks = seq(2001, 2025, by = 2), limits = c(2001, 2025),
                     expand = c(0.02, 0.02)) +
  labs(x = "Year", y = NULL, tag = "C") +
  theme_minimal(base_size = JTM$fs_tick, base_family = JTM$family) +
  theme(panel.grid.major.x = element_line(colour = "grey90", linewidth = pt2lw(0.25)),
        panel.grid.major.y = element_blank(),
        panel.grid.minor = element_blank(),
        axis.text = element_text(size = JTM$fs_tick, family = JTM$family, colour = "grey20"),
        axis.title = element_text(size = JTM$fs_title, family = JTM$family),
        legend.title = element_text(size = JTM$fs_legend, family = JTM$family),
        legend.text = element_text(size = JTM$fs_legend, family = JTM$family),
        plot.tag = element_text(size = JTM$fs_tag, face = "bold", family = JTM$family),
        plot.tag.position = c(0, 1.045),
        plot.margin = margin(t = 2, r = 3, b = 2, l = 2, unit = "mm"))

# ---------------- combine and export (vector only) ----------------
H_TOP <- 88.0; H_BOT <- 111.8; H_MM <- 197.0
# pC is wrapped in wrap_elements(): patchwork otherwise aligns the plot areas of
# the whole column, so the long keyword tick labels of panel C would squeeze and
# shift the A/B panels sideways. wrap_elements() blocks that alignment while
# rendering C unchanged.
fig <- wrap_plots(pS, pW, wrap_elements(pC),
                  design = c(area(1, 1), area(1, 2), area(2, 1, 2, 2)),
                  heights = c(H_TOP, H_BOT))

out_pdf <- file.path(out_dir, "Fig6_keyword_and_emerging.pdf")
out_png <- file.path(out_dir, "Fig6_keyword_and_emerging.png")
ggsave(out_pdf, fig, width = 170 / 25.4, height = H_MM / 25.4, device = cairo_pdf)
# PNG is the 600 dpi companion used for review / upload, matching Figs. 7-10
ggsave(out_png, fig, width = 170 / 25.4, height = H_MM / 25.4, dpi = 600, type = "cairo")
cat(sprintf("Fig6_keyword_and_emerging.pdf/.png: 170 x %.1f mm -> %s\n", H_MM, out_dir))
