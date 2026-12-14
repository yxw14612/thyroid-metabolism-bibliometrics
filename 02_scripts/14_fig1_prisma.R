# =============================================================================
# 14_fig1_prisma.R — PRISMA 2020 flow diagram (grid system, standard two-column layout)
#   Final figures:
#   identified 3,376 (Scopus 2,370 + WoS 1,006) + chasing 246 = 3,622
#   pre-dedup 22 + dedup 765 -> screened 2,835 (2,589 + 246)
#   excluded 2,258 (E1=37/E2=1,704/E3=250/E4=12/E5=127/E6=10 + uncoded 118) -> included 577
# =============================================================================
suppressMessages(library(grid))
args <- commandArgs(trailingOnly = FALSE)
fa <- grep("^--file=", args, value = TRUE)
script_dir <- if (length(fa)) dirname(normalizePath(sub("^--file=", "", fa[1]))) else getwd()
proj <- normalizePath(file.path(script_dir, ".."))
out_dir <- file.path(proj, "03_figures")
W <- 170; H <- 155.4    # final height 155.4 mm (was 178; content y in [17.95,172.05], ~0.4-1 mm margin each side)
Y0 <- 17.0; Y1 <- 177.0 # viewport vertical range: content from 17.95 to ~176, ~1 mm margin each side

draw_prisma <- function() {
  grid.newpage()
  # content is positioned in absolute mm via unit(y,"mm"), so yscale has no effect; shift the whole viewport down by Y0 and
  # disable clipping, align the canvas bottom to the lowest content point (y=17.95), and keep only the required height.
  pushViewport(viewport(x = unit(0, "npc"), y = unit(-Y0, "mm"),
                        width = unit(W, "mm"), height = unit(178, "mm"),
                        just = c("left", "bottom"), xscale = c(0, W), yscale = c(0, 178),
                        clip = "off"))

  ink <- "#000000"; note <- "#4D4D4D"
  # gpar(lwd) is unitless: one unit = 1/96 inch. Converting pt to that unit keeps the
  # nominal value equal to the realised stroke width (BMC requires every line > 0.25 pt).
  lw <- function(pt) pt * 96 / 72
  draw_box <- function(x0, x1, y0, y1, col = ink, lwd = 0.26) {
    grid.rect(x = unit((x0+x1)/2, "mm"), y = unit((y0+y1)/2, "mm"),
              width = unit(x1-x0, "mm"), height = unit(y1-y0, "mm"),
              gp = gpar(col = col, fill = "white", lwd = lw(lwd)))
  }
  draw_text <- function(x, y, label, size_pt, face = "plain", col = ink) {
    grid.text(label, x = unit(x, "mm"), y = unit(y, "mm"),
              just = c("left", "top"),
              gp = gpar(fontsize = size_pt, fontface = face, col = col, lineheight = 0.95))
  }
  draw_arrow <- function(x, y, xend, yend, col = ink) {
    grid.lines(x = unit(c(x, xend), "mm"), y = unit(c(y, yend), "mm"),
               gp = gpar(col = col, lwd = lw(0.7)),
               arrow = arrow(length = unit(2.2, "mm"), type = "closed"))
  }
  # light-grey dividers inside the boxes were removed (0.106 pt, below the BMC 0.25 pt floor)

  L0 <- 22; L1 <- 92; R0 <- 96; R1 <- 166

  # ============ Identification（y 148..172）============
  draw_box(L0, L1, 150, 172)
  draw_text(L0+3, 169, "Records identified from databases", 9, "bold")
  draw_text(L0+3, 163, "Scopus (n = 2,370)", 8)
  draw_text(L0+3, 158.5, "WoSCC (n = 1,006)", 8)
  draw_text(L0+3, 154, "Total (n = 3,376)", 8)

  draw_box(R0, R1, 150, 172)
  draw_text(R0+3, 169, "Records identified from", 9, "bold")
  draw_text(R0+3, 164, "citation chasing", 9, "bold")
  draw_text(R0+3, 155, "4 seed reviews (n = 246)", 8)

  draw_box(L0, L1, 132, 148)
  draw_text(L0+3, 145, "Records removed before screening", 8)
  draw_text(L0+3, 140, "(n = 22)", 8)

  draw_box(L0, L1, 114, 130)
  draw_text(L0+3, 127, "Duplicate records removed (n = 765)", 8)

  # ============ Screening（y 96..108）============
  draw_box(L0, R1, 96, 108)
  draw_text(L0+3, 105, "Records screened (n = 2,835)", 8)

  # left column: exclusions (title + divider + 7 reasons, 9 rows total)
  draw_box(L0, L1, 42, 94)
  draw_text(L0+3, 91, "Records excluded (n = 2,258)", 9, "bold")
  draw_text(L0+3, 83.5, "Wrong publication type (E1, n = 37)", 7)
  draw_text(L0+3, 78, "Not thyroid cancer (E2, n = 1,704)", 7)
  draw_text(L0+3, 72.5, "Thyroid cancer without glucose/lipid metab. (E3, n = 250)", 7)
  draw_text(L0+3, 67, "Metabolism outside glucose/lipid scope (E4, n = 12)", 7)
  draw_text(L0+3, 61.5, "Imaging diagnosis, FDG/PET tracer (E5, n = 127)", 7)
  draw_text(L0+3, 56, "Not in English (E6, n = 10)", 7)
  draw_text(L0+3, 50.5, "Excluded at adjudication, reason not recorded (n = 118)", 7)

  # right column: full-text assessment box (side by side with the exclusion box)
  draw_box(R0, R1, 62, 94)
  draw_text(R0+3, 91, "Reports assessed for", 8)
  draw_text(R0+3, 86, "eligibility (n = 577)", 8)
  draw_text(R0+3, 78, "No reports excluded", 8)
  draw_text(R0+3, 73, "at this stage", 8)

  # ============ Included（y 18..32）============
  draw_box(L0, R1, 18, 32)
  draw_text(L0+3, 29, "Studies included in analysis (n = 577)", 9, "bold")

  # ============ arrows ============
  draw_arrow(57, 150, 57, 148)
  draw_arrow(57, 132, 57, 130)
  draw_arrow(57, 114, 57, 108)
  draw_arrow(131, 150, 131, 108)
  # screening -> excluded (left branch, downward)
  draw_arrow(57, 96, 57, 94)
  # screening -> full-text assessment (right branch, downward)
  draw_arrow(131, 96, 131, 94)
  # full-text assessment -> included (right branch, continuing downward)
  draw_arrow(131, 62, 131, 32)

  # ============ stage labels (vertical, left side) ============
  grid.text("Identification", x = unit(8, "mm"), y = unit(161, "mm"),
            rot = 90, just = c("centre", "centre"),
            gp = gpar(fontsize = 10, fontface = "bold", col = note))
  grid.text("Screening", x = unit(8, "mm"), y = unit(75, "mm"),
            rot = 90, just = c("centre", "centre"),
            gp = gpar(fontsize = 10, fontface = "bold", col = note))
  grid.text("Included", x = unit(8, "mm"), y = unit(25, "mm"),
            rot = 90, just = c("centre", "centre"),
            gp = gpar(fontsize = 10, fontface = "bold", col = note))
}

# ---- output PDF ----
# only cairo_pdf embeds Arial as a TrueType subset (plain pdf() falls back to Helvetica base font, not embedded)
cairo_pdf(file.path(out_dir, "Fig1_prisma.pdf"), width = W/25.4, height = H/25.4,
          family = "Arial")
draw_prisma()
dev.off()

# ---- output PNG ----
png(file.path(out_dir, "Fig1_prisma.png"), width = W/25.4, height = H/25.4,
    units = "in", res = 1200, type = "cairo", family = "Arial")
draw_prisma()
dev.off()

cat("Fig1_prisma.pdf / .png saved to", out_dir, "(170 x", H, "mm, Arial embedded)\n")
