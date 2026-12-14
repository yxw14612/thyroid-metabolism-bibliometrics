# =============================================================================
# 16_fig3_country.R - Fig. 3 country collaboration network (two databases, two panels, vector PDF)
#
#   data: 01_data/vos_input/L1_country_scopus484_*.txt / L1_country_wos455_*.txt
#   layout: uses the deterministic coordinates in map; WoSCC coordinates are Procrustes-aligned onto Scopus.
#   labels: a custom resolve_labels routine (centred by default; offset vertically only when they overlap).
#   specification: 170 mm full width, Arial embedded, PAL_CLUSTER colours, edges #B0B0B0, labels #333333
#   outputs: Fig3_country_coauth.pdf (primary) + Fig3_country_coauth.png (1200 dpi backup)
# =============================================================================
suppressMessages({ library(ggplot2); library(patchwork) })

# --- path resolution (portable; no hard-coded absolute paths) ---
fa <- commandArgs(trailingOnly = FALSE)
ff <- grep("^--file=", fa, value = TRUE)
script_dir <- if (length(ff)) dirname(normalizePath(sub("^--file=", "", ff[1]))) else getwd()
proj <- normalizePath(file.path(script_dir, ".."))
out_dir <- file.path(proj, "03_figures")
vos_dir <- Sys.getenv("VOS_DIR", unset = file.path(proj, "01_data", "vos_input"))
source(file.path(script_dir, "fig_palette.R"))


read_vos <- function(tag) {
  mp <- read.delim(file.path(vos_dir, paste0(tag, "_map.txt")), header = TRUE,
                   check.names = FALSE, stringsAsFactors = FALSE, fileEncoding = "UTF-8")
  nt <- read.delim(file.path(vos_dir, paste0(tag, "_net.txt")), header = TRUE,
                   check.names = FALSE, stringsAsFactors = FALSE, fileEncoding = "UTF-8")
  list(map = mp, net = nt)
}

# ---- large-node spreading: keeps the labels of two large countries from colliding ----
# High-weight nodes repel each other slightly in proportion to proximity and move away from the centroid when too close
spread_big_nodes <- function(mp, top_n = 5, min_gap = 0.12) {
  ord <- order(mp$weight, decreasing = TRUE)
  big <- ord[seq_len(min(top_n, nrow(mp)))]
  cx <- mean(mp$x); cy <- mean(mp$y)
  for (iter in 1:200) {
    moved <- FALSE
    for (i in big) {
      for (j in big) {
        if (i >= j) next
        dx <- mp$x[i] - mp$x[j]; dy <- mp$y[i] - mp$y[j]
        d <- sqrt(dx^2 + dy^2)
        if (d > 0 && d < min_gap) {
          push <- (min_gap - d) / 2
          ux <- dx / d; uy <- dy / d
          # heavier nodes move less
          wi <- mp$weight[i]; wj <- mp$weight[j]
          fi <- wj / (wi + wj); fj <- wi / (wi + wj)
          mp$x[i] <- mp$x[i] + push * ux * fi
          mp$y[i] <- mp$y[i] + push * uy * fi
          mp$x[j] <- mp$x[j] - push * ux * fj
          mp$y[j] <- mp$y[j] - push * uy * fj
          moved <- TRUE
        }
      }
    }
    if (!moved) break
  }
  mp
}

# ---- layout alignment: shared countries take the reference coordinates, so the two panels match exactly ----
# Countries unique to one database (e.g. ROMANIA in WoSCC) take the position of the closest reference label plus a small jitter
align_to_ref <- function(ref_map, src_map) {
  common <- intersect(ref_map$label, src_map$label)
  # shared countries: take the reference coordinates
  iR <- match(common, ref_map$label)
  iS <- match(common, src_map$label)
  src_map$x[iS] <- ref_map$x[iR]
  src_map$y[iS] <- ref_map$y[iR]
  # unique countries: find the shared country with the smallest label edit distance, place them there and add an offset
  only <- setdiff(src_map$label, common)
  if (length(only) > 0) {
    for (o in only) {
      d <- adist(o, common)[1, ]
      j <- which.min(d)
      anchor <- common[j]
      ax <- ref_map$x[match(anchor, ref_map$label)]
      ay <- ref_map$y[match(anchor, ref_map$label)]
      io <- match(o, src_map$label)
      src_map$x[io] <- ax + 0.10
      src_map$y[io] <- ay - 0.10
    }
  }
  src_map
}

edge_df <- function(r) {
  mp <- r$map; nt <- r$net
  # net from/to are numeric ids; map them onto coordinates
  x <- setNames(mp$x, mp$id); y <- setNames(mp$y, mp$id)
  data.frame(x = x[as.character(nt$from)], y = y[as.character(nt$from)],
             xend = x[as.character(nt$to)], yend = y[as.character(nt$to)],
             w = nt$w)
}

# ---- label overlap detection + displacement + leader lines (replaces ggrepel; centred unless a label overlaps) ----
# Principle: labels are centred on their node; estimated text bounding boxes are tested pairwise,
#       and only overlapping labels are offset vertically, with leader-line data generated.
#       Vertical offsetting (rather than radial pushing) resolves horizontally adjacent labels such as AUSTRALIA-USA
#       and THYROID CANCER-PROTEOMICS without altering the node layout.
# Returns list(label_df, leader_df); label_df holds shifted coordinates (x, y) and the originals (x0, y0).
resolve_labels <- function(mp, fs_mm, char_ratio = 0.65, iter = 60, step = 0.005,
                           max_shift = 1.5) {
  n <- nrow(mp)
  # estimate label width and height in data units; for single-line text, width = characters x character width and height = line height x 1.2
  lab_w <- nchar(mp$label) * fs_mm * char_ratio / 170   # width in data units (vector)
  lab_h <- fs_mm * 1.2 / 88                              # height in data units (scalar, including padding)
  x <- mp$x; y <- mp$y
  moved <- rep(FALSE, n)
  acc <- rep(0, n)
  cap <- max_shift * lab_h
  for (it in 1:iter) {
    any_overlap <- FALSE
    for (i in 1:n) {
      for (j in 1:n) {
        if (i >= j) next
        if (is.na(x[i]) || is.na(x[j]) || is.na(y[i]) || is.na(y[j])) next
        # do the two label boxes overlap (lab_h is scalar)
        ox <- abs(x[i] - x[j]) < (lab_w[i] + lab_w[j]) / 2
        oy <- abs(y[i] - y[j]) < lab_h
        if (ox && oy) {
          any_overlap <- TRUE
          # vertical offset: the lower label moves down and the upper moves up, each taking half the required gap
          dy <- y[j] - y[i]
          if (abs(dy) < 1e-9) dy <- if (x[i] <= x[j]) 1 else -1  # same height: direction follows left/right
          sgn <- sign(dy)
          need <- lab_h - abs(dy)          # additional vertical separation still needed
          half <- need / 2 + step          # half each, plus a small step margin
          di <- -sgn * half; dj <- sgn * half
          ri <- max(0, cap - acc[i]); rj <- max(0, cap - acc[j])
          di <- sign(di) * min(abs(di), ri)
          dj <- sign(dj) * min(abs(dj), rj)
          y[i] <- y[i] + di; y[j] <- y[j] + dj
          acc[i] <- acc[i] + abs(di); acc[j] <- acc[j] + abs(dj)
          if (abs(di) > 1e-9) moved[i] <- TRUE
          if (abs(dj) > 1e-9) moved[j] <- TRUE
        }
      }
    }
    if (!any_overlap) break
  }
  # leader lines: only for displaced labels, from the node centre (x0, y0) to the new label position (x, y)
  label_df <- data.frame(lx = x, ly = y, x0 = mp$x, y0 = mp$y, moved = moved,
                         stringsAsFactors = FALSE)
  leader_df <- label_df[label_df$moved, c("lx", "ly", "x0", "y0")]
  list(label = label_df, leader = leader_df)
}

panel_country <- function(r, tag_label, db_label, x_pad_left = 0) {
  # optional extra left padding on the x range (in data units), so an
  # extreme-left label such as BANGLADESH stays fully inside the panel boundary.
  # Applied through coord_cartesian(xlim=...) rather than shifting the data,
  # because the default auto-ranging would otherwise recentre and cancel a shift.
  mp <- r$map; ed <- edge_df(r)
  ncl <- length(unique(mp$cluster))
  cls <- PAL_CLUSTER[seq_len(min(ncl, 6))]
  mp$cluster <- factor(as.character(mp$cluster))
  colmap <- setNames(cls[seq_len(ncl)], levels(mp$cluster))

  wmax <- max(mp$weight, na.rm = TRUE)
  # node size: area proportional to weight (sqrt scaling)
  mp$size <- 7 * sqrt(mp$weight / wmax)
  # label size: one fixed size (2.117 mm = 6.0 pt)
  FS_LABEL <- 2.117

  # label displacement + leader lines
  lb <- resolve_labels(mp, FS_LABEL)
  lab_df <- cbind(mp, lb$label)
  ldr_df <- lb$leader

  ggplot() +
    geom_segment(data = ed, aes(x = x, y = y, xend = xend, yend = yend,
                                linewidth = w),
                 colour = PAL_NET[["edge"]], alpha = 0.45) +
    geom_point(data = mp, aes(x = x, y = y, size = size, fill = cluster),
               shape = 21, colour = PAL_NET[["node_border"]],
               stroke = pt2lw(0.6), alpha = 0.92) +
    # thin leader lines: only for displaced labels, from the node centre to the label position
    geom_segment(data = ldr_df, aes(x = x0, y = y0, xend = lx, yend = ly),
                 colour = PAL_NET[["label"]], linewidth = pt2lw(0.45),
                 alpha = 0.75) +
    # country labels sit at the node centre as plain text (geom_text, no box, no halo).
    #   resolve_labels offsets them vertically and draws leaders only when the text overlaps.
    geom_text(data = lab_df, aes(x = lx, y = ly, label = label),
              size = FS_LABEL, colour = PAL_NET[["label"]],
              family = JTM$family, fontface = "bold",
              hjust = 0.5, vjust = 0.5, lineheight = 1) +
    scale_linewidth_continuous(range = c(pt2lw(0.6), pt2lw(2.2)), guide = "none") +
    scale_size_identity() +
    scale_fill_manual(values = colmap, drop = FALSE) +
    coord_cartesian(xlim = c(min(mp$x) - x_pad_left, max(mp$x)), clip = "off") +
    labs(tag = tag_label, caption = db_label) +
    theme_void(base_family = JTM$family) +
    theme(
      plot.tag = element_text(size = JTM$fs_tag, face = "bold", family = JTM$family),
      plot.tag.position = c(0.02, 1.0),
      plot.caption = element_text(size = JTM$fs_note, face = "bold",
                                  family = JTM$family, colour = PAL_NEUTRAL[["note"]],
                                  hjust = 0.5),
      plot.caption.position = "panel",
      legend.position = "none",
      plot.margin = margin(4, 2, 4, 2)
    )
}

rS <- read_vos("L1_country_scopus484")
rW <- read_vos("L1_country_wos455")

# WoSCC coordinates aligned onto Scopus: shared countries share coordinates, unique countries are inserted nearby
rW$map <- align_to_ref(rS$map, rW$map)

# Large-node spreading keeps labels such as CHINA/USA apart (both panels use the same coordinates, so they spread identically)
rS$map <- spread_big_nodes(rS$map)
rW$map <- spread_big_nodes(rW$map)

pS <- panel_country(rS, "A", "Scopus", x_pad_left = 0.10)
pW <- panel_country(rW, "B", "WoSCC")

fig <- wrap_plots(pS, pW, nrow = 1)

w_in <- JTM$width_mm_full / 25.4
h_in <- 88 / 25.4
ggsave(file.path(out_dir, "Fig3_country_coauth.pdf"), fig,
       width = w_in, height = h_in, device = cairo_pdf)
ggsave(file.path(out_dir, "Fig3_country_coauth.png"), fig,
       width = w_in, height = h_in, dpi = JTM$dpi_raster, type = "cairo")

cat("saved Fig3_country_coauth.pdf / .png\n")
cat(sprintf("Scopus: %d nodes, %d edges, %d clusters\n",
            nrow(rS$map), nrow(rS$net), length(unique(rS$map$cluster))))
cat(sprintf("WoSCC : %d nodes, %d edges, %d clusters\n",
            nrow(rW$map), nrow(rW$net), length(unique(rW$map$cluster))))
