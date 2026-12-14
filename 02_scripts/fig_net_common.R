# =============================================================================
# fig_net_common.R — shared function library for Fig.4 co-citation / Fig.5 coupling / Fig.6 keyword co-occurrence
#
#   The standalone scripts (17c1_fig4 / 17c2_fig5 / 26_fig6_combined) each source this file and
#   call only their own render_fig / panel_net. This file defines functions and globals only; it produces no figure.
#
#   Data: 01_data/vos_input/<tag>_map.txt / <tag>_net.txt
#        (built once by the authors from the 512 main corpus = Scopus 484 + WoSCC 455; shipped ready to plot)
#   Layout: use the deterministic map coordinates directly; WoSCC aligned to Scopus (shared nodes share coordinates)
#   Style: identical to Fig.3 — no legend, PAL_CLUSTER, edges #B0B0B0, labels #333333
#   Filtering: when node count exceeds the threshold, keep the top N nodes by weight and the edges among them
#
#   Parsing: read.delim uses quote="" (disable quote parsing) and encoding="UTF-8"
#   so that labels containing single quotes or non-ASCII characters are read in full.
# =============================================================================
suppressMessages({ library(ggplot2); library(patchwork); library(ggrepel) })

out_dir <- file.path(proj, "03_figures")
vos_dir <- Sys.getenv("VOS_DIR", unset = file.path(proj, "01_data", "vos_input"))
source(file.path(proj, "02_scripts", "fig_palette.R"))

read_vos <- function(tag) {
  mp <- read.delim(file.path(vos_dir, paste0(tag, "_map.txt")), header = TRUE,
                   check.names = FALSE, stringsAsFactors = FALSE,
                   encoding = "UTF-8", quote = "")
  nt <- read.delim(file.path(vos_dir, paste0(tag, "_net.txt")), header = TRUE,
                   check.names = FALSE, stringsAsFactors = FALSE,
                   encoding = "UTF-8", quote = "")
  list(map = mp, net = nt)
}
# layout alignment: shared nodes reuse the ref coordinates (keeps the two panels comparable)
align_to_ref <- function(ref_map, src_map) {
  common <- intersect(ref_map$label, src_map$label)
  iR <- match(common, ref_map$label)
  iS <- match(common, src_map$label)
  src_map$x[iS] <- ref_map$x[iR]
  src_map$y[iS] <- ref_map$y[iR]
  src_map
}

# large-node spreading: physically pull high-weight core nodes apart to avoid label overlap
spread_big_nodes <- function(mp, top_n = 20, min_gap = 0.22) {
  ord <- order(mp$weight, decreasing = TRUE)
  big <- ord[seq_len(min(top_n, nrow(mp)))]
  for (iter in 1:800) {
    moved <- FALSE
    for (i in big) for (j in big) {
      if (i >= j) next
      dx <- mp$x[i] - mp$x[j]; dy <- mp$y[i] - mp$y[j]
      d <- sqrt(dx^2 + dy^2)
      if (d > 0 && d < min_gap) {
        push <- (min_gap - d) / 2
        ux <- dx / d; uy <- dy / d
        wi <- mp$weight[i]; wj <- mp$weight[j]
        fi <- wj / (wi + wj); fj <- wi / (wi + wj)
        mp$x[i] <- mp$x[i] + push * ux * fi; mp$y[i] <- mp$y[i] + push * uy * fi
        mp$x[j] <- mp$x[j] - push * ux * fj; mp$y[j] <- mp$y[j] - push * uy * fj
        moved <- TRUE
      }
    }
    if (!moved) break
  }
  mp
}

# cluster-grouped layout: pull same-cluster nodes together, separate different clusters.
#   1) weighted centroid per cluster; 2) repulse centroids apart, effective separation proportional to sqrt(cluster size)
#      (large clusters take more space, avoiding over-crowding); 3) shrink intra-cluster nodes toward the centroid;
#   4) intra-cluster local spread with gap proportional to sqrt(cluster node count), so nodes spread evenly without overlap.
#   Result: inter-cluster distance >> intra-cluster distance, same colour groups clearly, no intra-cluster overlap.
# Parameters: separate = centroid repulsion; shrink = intra-cluster contraction; base_gap = intra-cluster spread base gap.
cluster_layout <- function(mp, separate = 0.35, shrink = 0.55, iter = 400,
                           inner_gap = 0.06) {
  w <- mp[[6]]
  cls <- sort(unique(mp$cluster))
  ncl <- length(cls)
  # weighted centroid per cluster
  cx <- sapply(cls, function(cn) { s <- mp$cluster == cn; sum(mp$x[s] * w[s]) / sum(w[s]) })
  cy <- sapply(cls, function(cn) { s <- mp$cluster == cn; sum(mp$y[s] * w[s]) / sum(w[s]) })
  # cluster size (node count), for repulsion/gap scaling
  sz <- sapply(cls, function(cn) sum(mp$cluster == cn))
  # centroid repulsion (iterative): separation proportional to sqrt(size), large clusters take more space
  for (it in 1:iter) {
    moved <- FALSE
    for (i in 1:ncl) for (j in 1:ncl) {
      if (i >= j) next
      dx <- cx[i] - cx[j]; dy <- cy[i] - cy[j]
      d <- sqrt(dx^2 + dy^2)
      if (d < 1e-6) { dx <- runif(1, -1, 1); dy <- runif(1, -1, 1); d <- sqrt(dx^2 + dy^2) }
      eff_sep <- separate * (sqrt(sz[i]) + sqrt(sz[j])) / 2
      if (d < eff_sep) {
        push <- (eff_sep - d) / 2
        ux <- dx / d; uy <- dy / d
        fi <- sz[j] / (sz[i] + sz[j]); fj <- sz[i] / (sz[i] + sz[j])
        cx[i] <- cx[i] + push * ux * fi; cy[i] <- cy[i] + push * uy * fi
        cx[j] <- cx[j] - push * ux * fj; cy[j] <- cy[j] - push * uy * fj
        moved <- TRUE
      }
    }
    if (!moved) break
  }
  # intra-cluster nodes: offset from centroid x shrink + new centroid (same cluster gathers near the new centroid)
  for (k in seq_along(cls)) {
    s <- mp$cluster == cls[k]
    cxk <- sum(mp$x[s] * w[s]) / sum(w[s]); cyk <- sum(mp$y[s] * w[s]) / sum(w[s])
    mp$x[s] <- cx[k] + (mp$x[s] - cxk) * shrink
    mp$y[s] <- cy[k] + (mp$y[s] - cyk) * shrink
  }
  # intra-cluster local spread: gap proportional to sqrt(cluster size), nodes spread evenly, avoiding label overlap
  for (k in seq_along(cls)) {
    s <- which(mp$cluster == cls[k])
    ns <- length(s)
    if (ns < 2) next
    g <- inner_gap * sqrt(ns)
    for (it in 1:200) {
      moved <- FALSE
      for (a in 1:ns) for (b in 1:ns) {
        if (a >= b) next
        i <- s[a]; j <- s[b]
        dx <- mp$x[i] - mp$x[j]; dy <- mp$y[i] - mp$y[j]
        d <- sqrt(dx^2 + dy^2)
        if (d > 0 && d < g) {
          push <- (g - d) / 2
          ux <- dx / d; uy <- dy / d
          mp$x[i] <- mp$x[i] + push * ux; mp$y[i] <- mp$y[i] + push * uy
          mp$x[j] <- mp$x[j] - push * ux; mp$y[j] <- mp$y[j] - push * uy
          moved <- TRUE
        }
      }
      if (!moved) break
    }
  }
  mp
}

# uniform proportional scaling + centring, normalising node/label coordinates into the canvas safe area,
# so all text is fully visible (relative positions and aspect ratio unchanged, equivalent to uniform shrink).
# a single scale factor (smaller of x/y) keeps the figure undistorted; pad is the safety margin on all sides.
fit_to_canvas <- function(mp, pad = 0.13) {
  xs <- mp$x; ys <- mp$y
  rx <- range(xs, na.rm = TRUE); ry <- range(ys, na.rm = TRUE)
  drx <- if (diff(rx) < 1e-9) 1 else diff(rx)
  dry <- if (diff(ry) < 1e-9) 1 else diff(ry)
  # target usable interval [pad, 1-pad]
  avail <- 1 - 2 * pad
  s <- min(avail / drx, avail / dry)   # uniform scale factor (keeps aspect ratio)
  cx <- mean(rx); cy <- mean(ry)        # centre
  mp$x <- 0.5 + (xs - cx) * s
  mp$y <- 0.5 + (ys - cy) * s
  mp
}

# filter top N nodes by weight, keep only the edges among them
filter_top <- function(r, top_n) {
  mp <- r$map; nt <- r$net
  if (nrow(mp) <= top_n) return(r)
  keep_id <- mp$id[order(mp$weight, decreasing = TRUE)[seq_len(top_n)]]
  mp2 <- mp[mp$id %in% keep_id, ]
  nt2 <- nt[nt$from %in% keep_id & nt$to %in% keep_id, ]
  # drop singletons (nodes with no retained edge)
  connected <- unique(c(nt2$from, nt2$to))
  mp2 <- mp2[mp2$id %in% connected, ]
  list(map = mp2, net = nt2)
}

# label cleaning: co-citation labels have two formats, handled per database
#   Scopus: "AUTHOR_YEAR_title..."   -> "AUTHOR YEAR"
#   WoSCC : "AUTHOR, YEAR, JOURNAL, V, P, DOI" -> "AUTHOR YEAR"
clean_label <- function(lab, kind) {
  if (kind == "cocitation") {
    vapply(lab, function(s) {
      if (grepl(",", s, fixed = TRUE)) {
        # WoS full-citation format: take the first two comma fields
        p <- strsplit(s, ",", fixed = TRUE)[[1]]
        paste(trimws(p[1]), trimws(p[2]))
      } else {
        # Scopus underscore format: take the first two underscore fields
        p <- strsplit(s, "_", fixed = TRUE)[[1]]
        if (length(p) >= 2) paste(p[1], p[2]) else p[1]
      }
    }, character(1))
  } else if (kind == "coupling") {
    gsub("_", " ", lab)
  } else {
    lab
  }
}

edge_df <- function(r) {
  mp <- r$map; nt <- r$net
  x <- setNames(mp$x, mp$id); y <- setNames(mp$y, mp$id)
  data.frame(x = x[as.character(nt$from)], y = y[as.character(nt$from)],
             xend = x[as.character(nt$to)], yend = y[as.character(nt$to)],
             w = nt$w)
}

# ---- label overlap detection + shift + leader line (replaces ggrepel; exact 'default centred, move only on overlap') ----
# Principle: labels centre on the node by default; detect pairwise overlap with an estimated text bounding box,
#       then nudge only the overlapping labels a LIMITED amount vertically (avoids pushing labels in dense regions
#       infinitely), and emit leader-line data. Each label's cumulative shift is capped at max_shift x lab_h.
# Returns list(label_df, leader_df); label_df holds the shifted (x,y) and orig (x0,y0).
resolve_labels <- function(mp, fs_mm, char_ratio = 0.65, iter = 60, step = 0.005,
                           max_shift = 1.5) {
  n <- nrow(mp)
  lab_w <- nchar(mp$label) * fs_mm * char_ratio / 170
  lab_h <- fs_mm * 1.2 / 88
  x <- mp$x; y <- mp$y
  moved <- rep(FALSE, n)
  acc <- rep(0, n)                 # cumulative shift per label (data units)
  cap <- max_shift * lab_h         # shift cap
  for (it in 1:iter) {
    any_overlap <- FALSE
    for (i in 1:n) for (j in 1:n) {
      if (i >= j) next
      if (is.na(x[i]) || is.na(x[j]) || is.na(y[i]) || is.na(y[j])) next
      ox <- abs(x[i] - x[j]) < (lab_w[i] + lab_w[j]) / 2
      oy <- abs(y[i] - y[j]) < lab_h
      if (ox && oy) {
        any_overlap <- TRUE
        dy <- y[j] - y[i]
        if (abs(dy) < 1e-9) dy <- if (x[i] <= x[j]) 1 else -1
        sgn <- sign(dy)
        need <- lab_h - abs(dy)
        half <- need / 2 + step
        # how much each of the two labels may still move (capped)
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
    if (!any_overlap) break
  }
  label_df <- data.frame(lx = x, ly = y, x0 = mp$x, y0 = mp$y, moved = moved,
                         stringsAsFactors = FALSE)
  leader_df <- label_df[label_df$moved, c("lx", "ly", "x0", "y0")]
  list(label = label_df, leader = leader_df)
}

# single-panel plotting (db_label: bottom source label, e.g. 'Scopus' / 'WoSCC')
# nudge_x / nudge_y: optional named vectors (name = label text, value = offset in data units),
#   nudge_x is horizontal (right positive), nudge_y is vertical (down positive);
#   used to nudge individual label text into view / apart (nodes and other labels untouched).
panel_net <- function(r, tag_label, label_only_top = 30, db_label = NULL, fs_label = 2.8,
                      nudge_x = NULL, nudge_y = NULL, edge_alpha = 0.30,
                      label_halo = FALSE) {
  mp <- r$map; ed <- edge_df(r)
  ncl <- length(unique(mp$cluster))
  mp$cluster <- factor(as.character(mp$cluster))
  # cluster colours: PAL_CLUSTER cycles over any cluster count (restarts when clusters exceed colours, avoiding setNames length mismatch)
  colmap <- setNames(PAL_CLUSTER[(seq_len(ncl) - 1) %% length(PAL_CLUSTER) + 1],
                     levels(mp$cluster))

  wmax <- max(mp$weight, na.rm = TRUE)
  mp$size <- 0.8 + 4.5 * sqrt(mp$weight / wmax)
  # label size: a single fixed size (mm); default 2.8 mm ~ 7.9 pt, smaller for dense plots (e.g. 2.2 mm for coupling)
  FS_LABEL <- fs_label

  # label only the top nodes by weight (when there are too many nodes)
  mp$show_label <- mp$weight >= sort(mp$weight, decreasing = TRUE)[min(label_only_top, nrow(mp))]
  lab_mp <- mp[mp$show_label, ]

  # label shift + leader lines
  lb <- resolve_labels(lab_mp, FS_LABEL)
  lab_df <- cbind(lab_mp, lb$label)
  ldr_df <- lb$leader

  # nudge specific label text (only text x/y changes; nodes and other labels untouched)
  # nudge_x: right positive; nudge_y: down positive (y axis points up, so down subtracts y).
  apply_nudge <- function(nudge, axis, sign = 1) {
    if (is.null(nudge) || length(nudge) == 0) return()
    m <- match(lab_df$label, names(nudge))
    hit <- which(!is.na(m))
    if (length(hit) == 0) return()
    lab_df[[axis]][hit] <<- lab_df[[axis]][hit] + sign * nudge[m[hit]]
    # update leader-line endpoint (if the label already has a leader, connect from node centre to the new position)
    if (nrow(ldr_df) > 0) {
      mm <- match(rownames(ldr_df), names(nudge))
      hit2 <- which(!is.na(mm))
      if (length(hit2) > 0) ldr_df[[axis]][hit2] <<- ldr_df[[axis]][hit2] + sign * nudge[mm[hit2]]
    }
  }
  apply_nudge(nudge_x, "lx", sign = 1)    # right positive
  apply_nudge(nudge_y, "ly", sign = -1)   # down positive (y axis up)

  # labels: centred on the node. When label_halo=TRUE use geom_label with a white box,
  #   so text stays legible over nodes/edges (VOSviewer-style); otherwise plain geom_text.
  if (label_halo) {
    p <- ggplot() +
      geom_segment(data = ed, aes(x = x, y = y, xend = xend, yend = yend,
                                  linewidth = w),
                   colour = PAL_NET[["edge"]], alpha = edge_alpha) +
      geom_point(data = mp, aes(x = x, y = y, size = size, fill = cluster),
                 shape = 21, colour = PAL_NET[["node_border"]],
                 stroke = pt2lw(0.5), alpha = 0.88) +
      geom_segment(data = ldr_df, aes(x = x0, y = y0, xend = lx, yend = ly),
                   colour = PAL_NET[["label"]], linewidth = pt2lw(0.45),
                   alpha = 0.75) +
      geom_label(data = lab_df, aes(x = lx, y = ly, label = label),
                 size = FS_LABEL, colour = PAL_NET[["label"]],
                 family = JTM$family, fontface = "bold",
                 hjust = 0.5, vjust = 0.5, lineheight = 1,
                 fill = "white", linewidth = NA,
                 label.padding = unit(0.12, "lines"),
                 label.r = unit(0.1, "lines")) +
      scale_linewidth_continuous(range = c(pt2lw(0.5), pt2lw(2.0)), guide = "none") +
      scale_size_identity() +
      scale_fill_manual(values = colmap, drop = FALSE) +
      coord_cartesian(clip = "off") +
      labs(tag = tag_label,
           caption = if (!is.null(db_label)) db_label else NULL) +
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
    return(p)
  }

  ggplot() +
    geom_segment(data = ed, aes(x = x, y = y, xend = xend, yend = yend,
                                linewidth = w),
                 colour = PAL_NET[["edge"]], alpha = edge_alpha) +
    geom_point(data = mp, aes(x = x, y = y, size = size, fill = cluster),
               shape = 21, colour = PAL_NET[["node_border"]],
               stroke = pt2lw(0.5), alpha = 0.88) +
    # thin leader: only for shifted labels, from node centre to label position
    geom_segment(data = ldr_df, aes(x = x0, y = y0, xend = lx, yend = ly),
                 colour = PAL_NET[["label"]], linewidth = pt2lw(0.45),
                 alpha = 0.75) +
    geom_text(data = lab_df, aes(x = lx, y = ly, label = label),
              size = FS_LABEL, colour = PAL_NET[["label"]],
              family = JTM$family, fontface = "bold",
              hjust = 0.5, vjust = 0.5, lineheight = 1) +
    scale_linewidth_continuous(range = c(pt2lw(0.5), pt2lw(2.0)), guide = "none") +
    scale_size_identity() +
    scale_fill_manual(values = colmap, drop = FALSE) +
    coord_cartesian(clip = "off") +
    labs(tag = tag_label,
         caption = if (!is.null(db_label)) db_label else NULL) +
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

# ---- generic plotting entry ----
# shiftS / shiftW: translate the whole Scopus(left)/WoSCC(right) panel by c(dx, dy),
#   to fix edge clipping or label overlap at the panel boundary (relative positions unchanged, equivalent to a translation).
# nudge_xS / nudge_xW: named vectors, nudge the given label text right (text only, nodes untouched).
# nudge_yS / nudge_yW: named vectors, nudge the given label text down (text only, nodes untouched).
render_fig <- function(tagS, tagW, kind, top_n, out_name, label_top = 30, gap = 0.22,
                       fs_label = 2.8, shiftS = c(0, 0), shiftW = c(0, 0),
                       nudge_xS = NULL, nudge_xW = NULL,
                       nudge_yS = NULL, nudge_yW = NULL,
                       edge_alpha = 0.30, spread_top_n = 20, fit_canvas = FALSE,
                       fit_pad = 0.13,
                       cluster_groups = FALSE, cluster_sep = 0.35, cluster_shrink = 0.55,
                       cluster_inner_gap = 0.06, label_halo = FALSE) {
  rS <- read_vos(tagS)
  rW <- read_vos(tagW)
  # filter
  rS <- filter_top(rS, top_n)
  rW <- filter_top(rW, top_n)
  # label cleaning
  rS$map$label <- clean_label(rS$map$label, kind)
  rW$map$label <- clean_label(rW$map$label, kind)
  # align + spread
  rW$map <- align_to_ref(rS$map, rW$map)
  # spread_top_n: number of nodes participating in spreading (default 20; dense plots like co-citation may use all)
  rS$map <- spread_big_nodes(rS$map, top_n = spread_top_n, min_gap = gap)
  rW$map <- spread_big_nodes(rW$map, top_n = spread_top_n, min_gap = gap)
  # optional: cluster-grouped layout (same cluster together, different apart; same centroid/params keep panels comparable)
  if (cluster_groups) {
    rS$map <- cluster_layout(rS$map, separate = cluster_sep, shrink = cluster_shrink,
                             inner_gap = cluster_inner_gap)
    rW$map <- cluster_layout(rW$map, separate = cluster_sep, shrink = cluster_shrink,
                             inner_gap = cluster_inner_gap)
  }
  # optional: after spread pushes coordinates outside [0,1], scale back into the safe area (keeps spread, avoids clipping)
  if (fit_canvas) {
    rS$map <- fit_to_canvas(rS$map, pad = fit_pad)
    rW$map <- fit_to_canvas(rW$map, pad = fit_pad)
  }
  # whole-panel translation (per panel, fixes clipping/overlap)
  rS$map$x <- rS$map$x + shiftS[1]; rS$map$y <- rS$map$y + shiftS[2]
  rW$map$x <- rW$map$x + shiftW[1]; rW$map$y <- rW$map$y + shiftW[2]

  pS <- panel_net(rS, "A", label_only_top = label_top, db_label = "Scopus",
                  fs_label = fs_label, nudge_x = nudge_xS, nudge_y = nudge_yS,
                  edge_alpha = edge_alpha, label_halo = label_halo)
  pW <- panel_net(rW, "B", label_only_top = label_top, db_label = "WoSCC",
                  fs_label = fs_label, nudge_x = nudge_xW, nudge_y = nudge_yW,
                  edge_alpha = edge_alpha, label_halo = label_halo)
  fig <- wrap_plots(pS, pW, nrow = 1)

  w_in <- JTM$width_mm_full / 25.4
  h_in <- 88 / 25.4
  ggsave(file.path(out_dir, paste0(out_name, ".pdf")), fig,
         width = w_in, height = h_in, device = cairo_pdf)
  ggsave(file.path(out_dir, paste0(out_name, ".png")), fig,
         width = w_in, height = h_in, dpi = JTM$dpi_raster, type = "cairo")
  cat(sprintf("%s: S=%d/%d nodes W=%d/%d nodes (after filter)\n", out_name,
              nrow(rS$map), nrow(rS$net), nrow(rW$map), nrow(rW$net)))
}
