# =============================================================================
# fig_palette.R  -  the single source of truth for colour and figure specification in this manuscript
# Built from the JTM/BMC journal palette.
# Every plotting script must source() this file for colours and specifications; hard-coded hex values inside a script are not allowed,
# and the default rainbow palettes of VOSviewer / CiteSpace must not be used.
# =============================================================================

# =============================================================================
# Part 1: semantic palette (bound to concepts in this paper; fixed figure numbers; highest priority)
# =============================================================================

# ---- 1.1 metabolic axis (Fig. 2, 6, 7, 11) ----------------------------------------
PAL_AXIS <- c(
  glucose = "#457B9D",   # glucose side - cool blue
  lipid   = "#E76F51",   # lipid side - warm orange
  frame   = "#8C99AE"    # overall frame / reference - neutral grey-blue
)

# ---- 1.2 histological subtype (Fig. 4A, 10, 11) -------------------------------------
# Hard rule: the three PAL_AXIS values must not be reused.
# ATC keeps #9B2226 rather than a purple-red; see the colour-vision measurements in section 3:
#   #9B2226 versus FTC #2A9D8F gives dE > 30 under deuteranopia (not among the six worst pairs),
#   whereas switching to the #9B5986 mauve drops dE to 10.1, which is worse.
# The genuinely weak pair is PTC/MTC (dE 8.4), so subtype figures must add patterns or direct labels.
PAL_HIST <- c(
  PTC         = "#1F4E79",
  FTC         = "#2A9D8F",
  PDTC        = "#E9C46A",
  ATC         = "#9B2226",
  MTC         = "#6A4C93",
  Unspecified = "#BFBFBF"
)

# ---- 1.3 evidence level (Fig. 11) - ordinal variable --------------------------------
# Hue runs dark to light as intensity runs high to low; do not assign out of order
PAL_GRADE <- c(
  E1 = "#1F4E79",
  E2 = "#457B9D",
  E3 = "#8AB17D",
  E4 = "#E9C46A",
  E5 = "#BFBFBF"
)

# ---- 1.4 database coding (for the two-database panels of Fig. 2 / 3 / 4) -------------------------
# A cross-hue pair is used so that side-by-side bars on white remain distinguishable
# (a single-hue light/dark pair measured dE 19.2, close to the perceptual threshold).
#   normal vision dE 19.2 -> 111.9; deuteranopia 19.3 -> 112.7; protanopia 15.4 -> 102.4
# Scopus takes #1F4E79, the first colour of the JTM main-category palette ("assign in this order"), as the primary database;
# WoSCC takes the Okabe-Ito amber #E69F00 (one of the red-green safe eight) as the reference database.
# #457B9D and #E76F51 are deliberately avoided: in Fig. 6/7/11 they already carry the glucose / lipid
# meanings, and one colour must not carry two meanings within a single manuscript.
PAL_DB <- c(
  Scopus = "#1F4E79",   # JTM deep blue
  WoSCC  = "#E69F00"    # Okabe-Ito orange
)

# =============================================================================
# Part 2: general palette (use when no semantics are preassigned)
# =============================================================================

# ---- 2.1 JTM main-category palette (assign in this order; at most six hues per panel) ----------
# slate is reserved for other / unspecified
PAL_JTM <- c(
  deep_blue  = "#1F4E79",
  teal       = "#2A9D8F",
  amber      = "#E9C46A",
  terracotta = "#E76F51",
  slate      = "#6C7D7D",   # reserved for other / unspecified
  plum       = "#6A4C93"
)

# ---- 2.2 Okabe-Ito eight colours (default for multiple series; red-green colour-blind safe) -----------------------
PAL_OKABE <- c(
  blue      = "#0072B2",
  orange    = "#E69F00",
  green     = "#009E73",
  pink      = "#CC79A7",
  sky       = "#56B4E9",
  vermillion= "#D55E00",
  yellow    = "#F0E442",
  black     = "#000000"
)

# ---- 2.3 network cluster colours (replaces the VOSviewer / CiteSpace rainbow) ----------------
# Used by Fig. 3 (country collaboration), Fig. 4A (co-citation), Fig. 4B (coupling) and Fig. 6A (keywords).
# At most the first six are used per figure; cluster identity must also be readable from position or labels, not from colour alone.
PAL_CLUSTER <- c(
  "#1F4E79", "#2A9D8F", "#E9C46A", "#E76F51",
  "#6A4C93", "#6C7D7D", "#457B9D", "#9B5986",
  "#F39B7F", "#8491B4"
)
# Note: colours 9-10 come from the NPG/aaas palettes common in Nature-family journals (Nature Communications and others)
#   (#F39B7F light coral, #8491B4 grey-blue-violet), so that all nine co-citation clusters show in Fig. 4A;
#   they are appended only, without reordering, so the first eight mappings are unchanged and Fig. 3/4B/6A are unaffected.

# ---- 2.4 network non-data elements --------------------------------------------
PAL_NET <- c(
  edge   = "#B0B0B0",   # edge grey
  label  = "#333333",   # label dark grey
  node_border = "#333333"
)

# ---- 2.5 gradients: ordered vs signed ----------------------------------------
# Only single-direction quantities (counts, shares, densities) use a sequential ramp (one hue, light to dark);
# diverging ramps are used only for signed quantities (log2FC, z-score, change from baseline),
# and zero must fall at the light centre.
PAL_SEQ  <- c("#F7FBFF", "#DEEBF7", "#C6DBEF", "#9ECAE1", "#6BAED6", "#4292C6", "#2171B5", "#08519C")
PAL_DIV  <- c("#9B2226", "#E76F51", "#F4A582", "#F7F7F7", "#92C5DE", "#457B9D", "#1F4E79")

# ---- 2.6 neutral supporting colours --------------------------------------------
PAL_NEUTRAL <- c(
  ink    = "#000000",
  subtle = "#BFBFBF",
  note   = "#4D4D4D"
)

# =============================================================================
# Part 3: JTM figure specification (against the Journal of Translational Medicine requirements)
# =============================================================================
JTM <- list(
  width_mm_half = 85,        # half column
  width_mm_full = 170,       # full width
  height_mm_max = 225,       # maximum total height including the caption
  dpi_raster    = 1200,      # line art (>= 1000); minimum 300 for pure raster
  family        = "Arial",   # must be embedded; no substitute other than Helvetica
  lw_min_pt     = 0.25,      # no line may be thinner than this
  lw_min_mm     = 0.25 / 72 * 25.4,   # = 0.0882 mm (ggplot linewidth is in mm)
  fs_tick       = 8,         # tick and axis labels (JTM: 8-11 pt)
  fs_title      = 8.5,       # axis titles
  fs_legend     = 8,         # legend
  fs_note       = 8,         # in-figure annotations (geom_text size is in mm; multiply by 0.3528)
  fs_small      = 7,         # secondary annotations, non-critical information only
  fs_tag        = 10         # panel tags A/B/C
)

# pt -> ggplot2 linewidth (mm)
pt2lw <- function(pt) pt / 72 * 25.4

# =============================================================================
# Part 4: hard rules (check item by item at review)
# =============================================================================
# 1. At most six hues per panel; with more than six categories, use small multiples or grouping.
# 2. Red-green pairing is forbidden (it affects about 8% of male readers). The only near-miss in this manuscript,
#    FTC #2A9D8F / ATC #9B2226, measures as distinguishable (dE > 30 under deuteranopia),
#    but Fig. 10 still adds patterns or direct labels as a safeguard.
# 3. Rainbow ramps are forbidden for ordered data; use the single-hue PAL_SEQ ramp.
# 4. Network figures must not use the VOSviewer / CiteSpace default colours; use PAL_CLUSTER,
#    with edges #B0B0B0 and labels #333333.
# 5. Preview every figure at 85 mm width and confirm that type is still >= 8 pt and that no legend covers data.
