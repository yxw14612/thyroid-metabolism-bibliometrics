# =============================================================================
# Fig. 2  Annual publication and citation trends
# Data: 512-record main corpus, overlaid as Scopus (484) / WoSCC (455) dual database
# Output: Fig2_annual_trends_dual.pdf / .png + fig2_values_dual.csv
# =============================================================================
suppressMessages({
  library(ggplot2); library(patchwork); library(scales)
})

args <- commandArgs(trailingOnly = FALSE)
fa <- grep("^--file=", args, value = TRUE)
script_dir <- if (length(fa)) dirname(normalizePath(sub("^--file=", "", fa[1]))) else getwd()
proj <- normalizePath(file.path(script_dir, ".."))
data_dir <- file.path(proj, "01_data")
out_dir  <- file.path(proj, "03_figures")
source(file.path(script_dir, "fig_palette.R"))

# ---- read dual-database data (custom CSV with year + cited_by) ----
S <- read.csv(file.path(data_dir, "scopus_484.csv"), encoding = "UTF-8", stringsAsFactors = FALSE)
W <- read.csv(file.path(data_dir, "wos_455.csv"),    encoding = "UTF-8", stringsAsFactors = FALSE)

# per record: year + citation count (prefer the home-database count; dual-database papers counted once in each)
S$year <- as.integer(S$year)
S$tc   <- suppressWarnings(as.numeric(S$cited_by_scopus))
W$year <- as.integer(W$year)
W$tc   <- suppressWarnings(as.numeric(W$cited_by_wos))

cohort <- function(df) {
  d <- data.frame(year = df$year, tc = df$tc)
  d <- d[!is.na(d$year) & d$year >= 2000 & d$year <= 2025, ]
  agg <- aggregate(tc ~ year, data = d, FUN = function(x) c(n = length(x), med = median(x, na.rm=TRUE), mn = mean(x, na.rm=TRUE)))
  tab <- data.frame(year = agg$year, n = agg$tc[, "n"], med = agg$tc[, "med"], mn = agg$tc[, "mn"])
  tab <- merge(data.frame(year = 2000:2025), tab, by = "year", all.x = TRUE)
  tab$n[is.na(tab$n)] <- 0
  tab <- tab[order(tab$year), ]
  tab$cum <- cumsum(tab$n)
  tab
}
tS <- cohort(S); tW <- cohort(W)

key <- function(tab, tag) {
  i <- which(tab$n > 0)[1]
  c18 <- tab$cum[tab$year == 2018]
  cat(sprintf("%s: n=%d  first=%d  cum2018=%d  recent2019_25=%d (%.1f%%)  peak=%d/%d  medTC=%d\n",
              tag, sum(tab$n), tab$year[i], c18, sum(tab$n) - c18,
              100 * (sum(tab$n) - c18) / sum(tab$n),
              tab$year[which.max(tab$n)], max(tab$n),
              as.integer(median(rep(tab$year, tab$n)))))
}
key(tS, "Scopus"); key(tW, "WoSCC")

out <- rbind(data.frame(database = "Scopus", tS, stringsAsFactors = FALSE),
             data.frame(database = "WoSCC",  tW, stringsAsFactors = FALSE))
write.csv(out, file.path(out_dir, "fig2_values_dual.csv"), row.names = FALSE)

# ---- shared scales ----------------------------------------------------------
SC  <- 7                                  # secondary-axis factor
ymax <- max(c(tS$n, tW$n)) * 1.08
colS <- unname(PAL_DB[["Scopus"]]); colW <- unname(PAL_DB[["WoSCC"]])
labS <- "Scopus (n = 484)"; labW <- "WoSCC (n = 455)"

lng <- rbind(data.frame(year = tS$year, n = tS$n, db = labS),
             data.frame(year = tW$year, n = tW$n, db = labW))
lng$db <- factor(lng$db, levels = c(labS, labW))

cumdf <- rbind(data.frame(year = tS$year, y = tS$cum / SC, db = labS),
               data.frame(year = tW$year, y = tW$cum / SC, db = labW))
cumdf$db <- factor(cumdf$db, levels = c(labS, labW))

n_recent_S <- sum(tS$n) - tS$cum[tS$year == 2018]
n_recent_W <- sum(tW$n) - tW$cum[tW$year == 2018]

pa <- ggplot() +
  geom_col(data = lng, aes(x = year, y = n, fill = db),
           position = position_dodge(width = 0.78), width = 0.74,
           colour = NA, alpha = 1) +
  geom_line(data = cumdf, aes(x = year, y = y, colour = db, linetype = db),
            linewidth = pt2lw(1.4)) +
  geom_vline(xintercept = 2018.5, linetype = "22", colour = PAL_NEUTRAL[["note"]],
             linewidth = pt2lw(0.8)) +
  annotate("text", x = 2000.4, y = ymax * 0.60,
           label = sprintf("2019\u20132025\nScopus %d (%.1f%%)\nWoSCC %d (%.1f%%)",
                           n_recent_S, 100 * n_recent_S / sum(tS$n),
                           n_recent_W, 100 * n_recent_W / sum(tW$n)),
           hjust = 0, vjust = 0, size = JTM$fs_note * 0.3528, colour = PAL_NEUTRAL[["note"]], lineheight = 0.95) +
  scale_fill_manual(values = setNames(c(colS, colW), c(labS, labW)), name = NULL) +
  scale_colour_manual(values = setNames(c(colS, colW), c(labS, labW)), name = NULL) +
  scale_linetype_manual(values = setNames(c("solid", "22"), c(labS, labW)), name = NULL) +
  scale_x_continuous(breaks = seq(2000, 2025, 5), expand = c(0.012, 0)) +
  scale_y_continuous(limits = c(0, ymax), breaks = seq(0, 80, 20),
                     expand = expansion(mult = c(0, 0.02)),
                     sec.axis = sec_axis(~ . * SC, breaks = seq(0, 560, 140),
                                         name = "Cumulative publications")) +
  labs(x = "Publication year", y = "Publications per year", tag = "A") +
  theme_classic(base_size = 8, base_family = JTM$family) +
  theme(
    panel.border   = element_rect(fill = NA, colour = PAL_NEUTRAL[["ink"]], linewidth = pt2lw(1.1)),
    axis.line      = element_blank(),
    axis.text      = element_text(size = JTM$fs_tick, colour = PAL_NEUTRAL[["ink"]]),
    axis.title     = element_text(size = JTM$fs_title, colour = PAL_NEUTRAL[["ink"]]),
    axis.title.y.right = element_text(angle = 90, vjust = 1.5, size = JTM$fs_tick),
    legend.position = c(0.30, 0.87),
    legend.direction = "vertical",
    legend.key.size = unit(4.2, "mm"),
    legend.text    = element_text(size = JTM$fs_legend),
    legend.background = element_rect(fill = alpha("white", 0.75), colour = NA),
    legend.spacing.y = unit(0.4, "mm"),
    plot.tag       = element_text(size = JTM$fs_tag, face = "bold", family = JTM$family),
    plot.tag.position = c(0, 1.04),
    plot.margin    = margin(9, 18, 4, 4),
    legend.key.width = unit(6, "mm")
  ) +
  guides(fill = "none", linetype = "none",
         colour = guide_legend(title = NULL, order = 1,
                               override.aes = list(fill = c(colS, colW),
                                                   linewidth = pt2lw(1.4),
                                                   linetype = c("solid", "22"))))

dS <- tS[tS$n >= 5, ]; dW <- tW[tW$n >= 5, ]
bd <- rbind(data.frame(year = dS$year, med = dS$med, n = dS$n, db = labS),
            data.frame(year = dW$year, med = dW$med, n = dW$n, db = labW))
bd$db <- factor(bd$db, levels = c(labS, labW))
ymaxb <- max(bd$med, na.rm = TRUE) * 1.18

pb <- ggplot(bd, aes(x = year, y = med, colour = db, linetype = db)) +
  annotate("rect", xmin = 2022.5, xmax = 2025.8, ymin = 0, ymax = Inf,
           fill = PAL_NEUTRAL[["subtle"]], alpha = 0.45) +
  geom_line(linewidth = pt2lw(1.4)) +
  geom_point(aes(shape = db), size = 1.7, stroke = pt2lw(0.9)) +
  annotate("text", x = 2025.5, y = ymaxb * 0.94, label = "citation\nwindow\nincomplete",
           hjust = 1, vjust = 1, size = JTM$fs_small * 0.3528,
           colour = PAL_NEUTRAL[["note"]], lineheight = 0.9) +
  scale_colour_manual(values = setNames(c(colS, colW), c(labS, labW)), name = NULL) +
  scale_linetype_manual(values = setNames(c("solid", "22"), c(labS, labW)), name = NULL) +
  scale_shape_manual(values = setNames(c(16, 17), c(labS, labW)), name = NULL) +
  scale_x_continuous(breaks = c(2006, 2010, 2015, 2020, 2025), limits = c(2005.4, 2025.8),
                     expand = c(0, 0)) +
  scale_y_continuous(limits = c(0, ymaxb), breaks = pretty(c(0, ymaxb), 5),
                     expand = expansion(mult = c(0, 0.02))) +
  labs(x = "Publication year", y = "Median citations per publication", tag = "B") +
  theme_classic(base_size = 8, base_family = JTM$family) +
  theme(
    panel.border   = element_rect(fill = NA, colour = PAL_NEUTRAL[["ink"]], linewidth = pt2lw(1.1)),
    axis.line      = element_blank(),
    axis.text      = element_text(size = JTM$fs_tick, colour = PAL_NEUTRAL[["ink"]]),
    axis.title     = element_text(size = JTM$fs_title, colour = PAL_NEUTRAL[["ink"]]),
    legend.position = "none",
    plot.tag       = element_text(size = JTM$fs_tag, face = "bold", family = JTM$family),
    plot.tag.position = c(0, 1.04),
    plot.margin    = margin(9, 8, 4, 4)
  )

fig <- wrap_plots(pa, pb, nrow = 1, widths = c(1.16, 1))

w_in <- 170 / 25.4
h_in <- 88  / 25.4
ggsave(file.path(out_dir, "Fig2_annual_trends_dual.pdf"), fig, width = w_in, height = h_in, device = cairo_pdf)
ggsave(file.path(out_dir, "Fig2_annual_trends_dual.png"), fig, width = w_in, height = h_in, dpi = JTM$dpi_raster, type = "cairo")
cat("saved dual-panel Fig 2 (512 main corpus, Scopus 484 + WoSCC 455)\n")
