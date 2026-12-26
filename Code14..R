suppressPackageStartupMessages({
  library(terra)
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(openxlsx)
})

# -------------------------------------------------------------------------
# 1. Input DEM & New Timestamped Output Folder
# -------------------------------------------------------------------------
dem_path <- file.path(getwd(), "Stage02_DEM_Preparation", "outputs", "SRTM_Hevsel_30m.tif")
if (!file.exists(dem_path)) {
  message("SRTM_Hevsel_30m.tif bulunamadi; lutfen secin.")
  dem_path <- file.choose()
}
dem <- rast(dem_path)

run_stamp <- format(Sys.time(), "%Y%m%d_%H%M%S")
out_dir   <- file.path(getwd(), paste0("Stage01_Integrated_Statistics_", run_stamp))
fig_dir   <- file.path(out_dir, "figures")
tbl_dir   <- file.path(out_dir, "tables")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

# -------------------------------------------------------------------------
# 2. Core Geomorphometric Stack (EPSG:32637, 30 m)
# -------------------------------------------------------------------------
slope_deg  <- terrain(dem, v = "slope",  unit = "degrees")
aspect_deg <- terrain(dem, v = "aspect", unit = "degrees")
tri_rast   <- terrain(dem, v = "TRI")

w_7 <- matrix(1, nrow = 7, ncol = 7)
local_relief <- focal(dem, w = w_7, fun = max, na.rm = TRUE) -
  focal(dem, w = w_7, fun = min, na.rm = TRUE)

w_tpi <- matrix(1, nrow = 5, ncol = 5)
w_tpi[3, 3] <- 0
w_tpi <- w_tpi / sum(w_tpi)
tpi_rast <- dem - focal(dem, w = w_tpi, fun = sum, na.rm = TRUE)

names(dem)          <- "Elevation_m"
names(slope_deg)    <- "Slope_deg"
names(aspect_deg)   <- "Aspect_deg"
names(local_relief) <- "Local_Relief_m"
names(tpi_rast)     <- "TPI_m"
names(tri_rast)     <- "TRI_m"

stk <- c(dem, slope_deg, aspect_deg, local_relief, tpi_rast, tri_rast)

# -------------------------------------------------------------------------
# 3. Descriptive Statistics & Area / Percentage Distributions
# -------------------------------------------------------------------------
cell_area_ha <- prod(res(dem)) / 10000
cell_area_km2 <- prod(res(dem)) / 1e6

desc_list <- lapply(names(stk), function(nm) {
  v <- values(stk[[nm]], mat = FALSE)
  v <- v[is.finite(v)]
  data.frame(
    Variable   = nm,
    N_Cells    = length(v),
    Area_km2   = round(length(v) * cell_area_km2, 3),
    Min        = round(min(v), 3),
    Q25        = round(quantile(v, 0.25), 3),
    Median     = round(median(v), 3),
    Q75        = round(quantile(v, 0.75), 3),
    Max        = round(max(v), 3),
    Mean       = round(mean(v), 3),
    SD         = round(sd(v), 3),
    IQR        = round(IQR(v), 3),
    stringsAsFactors = FALSE
  )
})
desc_df <- bind_rows(desc_list)

# Aspect classes (Flat <= 2 deg + 8 orientations)
aspect_rcl <- matrix(c(
  -Inf,   0,     0,
  0,   22.5,  1,
  22.5,  67.5,  2,
  67.5, 112.5,  3,
  112.5, 157.5,  4,
  157.5, 202.5,  5,
  202.5, 247.5,  6,
  247.5, 292.5,  7,
  292.5, 337.5,  8,
  337.5, Inf,    1
), ncol = 3, byrow = TRUE)
aspect_cls <- ifel(is.na(slope_deg) | slope_deg <= 2, 0, classify(aspect_deg, rcl = aspect_rcl, include.lowest = TRUE))
aspect_labels <- c("Flat", "N", "NE", "E", "SE", "S", "SW", "W", "NW")

freq_to_tbl <- function(r_cls, codes, labels, col_name) {
  fr <- as.data.frame(freq(r_cls))
  fr <- fr[!is.na(fr$value), ]
  tot <- sum(fr$count)
  out <- data.frame(
    Code       = codes,
    Class      = labels,
    stringsAsFactors = FALSE
  ) |>
    left_join(fr, by = c("Code" = "value")) |>
    mutate(
      Cell_Count = ifelse(is.na(count), 0L, as.integer(count)),
      Area_ha    = round(Cell_Count * cell_area_ha, 2),
      Area_km2   = round(Cell_Count * cell_area_km2, 3),
      Area_pct   = round(100 * Cell_Count / tot, 2)
    ) |>
    select(Code, Class, Cell_Count, Area_ha, Area_km2, Area_pct)
  names(out)[2] <- col_name
  out
}

aspect_tbl <- freq_to_tbl(aspect_cls, 0:8, aspect_labels, "Aspect_Class")

# Slope classes (0-2, 2-5, 5-15, 15-30, >30 deg)
slope_cls <- classify(slope_deg, rcl = matrix(c(-Inf,2,1, 2,5,2, 5,15,3, 15,30,4, 30,Inf,5), ncol = 3, byrow = TRUE), include.lowest = TRUE)
slope_tbl <- freq_to_tbl(slope_cls, 1:5, c("Flat (0-2)", "Gentle (2-5)", "Moderate (5-15)", "Steep (15-30)", "Very Steep (>30)"), "Slope_Class")

# TPI classes
tpi_cls <- classify(tpi_rast, rcl = matrix(c(-Inf,-5,1, -5,-1,2, -1,1,3, 1,5,4, 5,Inf,5), ncol = 3, byrow = TRUE), include.lowest = TRUE)
tpi_tbl <- freq_to_tbl(tpi_cls, 1:5, c("Deep Valley", "Lower Slope", "Flat/Mid-Slope", "Upper Slope", "Ridge"), "TPI_Class")

# -------------------------------------------------------------------------
# 4. Pearson & Spearman Correlations + Key Pair Tests
# -------------------------------------------------------------------------
set.seed(42)
samp_n  <- min(30000L, ncell(dem))
samp_df <- spatSample(stk, size = samp_n, method = "random", na.rm = TRUE, as.df = TRUE)
samp_df <- samp_df[complete.cases(samp_df), ]

cor_vars <- c("Elevation_m", "Slope_deg", "Local_Relief_m", "TPI_m", "TRI_m")
pearson_mat  <- round(cor(samp_df[, cor_vars], method = "pearson"),  4)
spearman_mat <- round(cor(samp_df[, cor_vars], method = "spearman"), 4)

pair_tests <- list(
  list(x = "Slope_deg",   y = "TRI_m",          label = "Slope vs. TRI"),
  list(x = "Elevation_m", y = "Slope_deg",      label = "Elevation vs. Slope"),
  list(x = "TPI_m",       y = "Local_Relief_m", label = "TPI vs. Local Relief")
)

pairs_df <- bind_rows(lapply(pair_tests, function(p) {
  xv <- samp_df[[p$x]]
  yv <- samp_df[[p$y]]
  pt <- suppressWarnings(cor.test(xv, yv, method = "pearson"))
  st <- suppressWarnings(cor.test(xv, yv, method = "spearman"))
  data.frame(
    Pair          = p$label,
    N_Sample      = nrow(samp_df),
    Pearson_r     = round(as.numeric(pt$estimate), 4),
    Pearson_p     = signif(pt$p.value, 4),
    Spearman_rho  = round(as.numeric(st$estimate), 4),
    Spearman_p    = signif(st$p.value, 4),
    stringsAsFactors = FALSE
  )
}))

# -------------------------------------------------------------------------
# 5. Academic Plots (PNG + TIFF, 300 DPI)
# -------------------------------------------------------------------------
theme_acad <- theme_minimal(base_size = 11) +
  theme(
    plot.title    = element_text(face = "bold", size = 13),
    plot.subtitle = element_text(size = 10, color = "grey30"),
    plot.caption  = element_text(size = 8.5, color = "grey40", hjust = 0),
    panel.grid    = element_line(color = "grey90", linewidth = 0.25)
  )

save_fig <- function(g, stem, w = 9.5, h = 6.2) {
  ggsave(file.path(fig_dir, paste0(stem, ".png")),  g, width = w, height = h, dpi = 300, bg = "white")
  ggsave(file.path(fig_dir, paste0(stem, ".tiff")), g, width = w, height = h, dpi = 300, compression = "lzw", bg = "white")
}

# 5a. Correlation Matrices (Spearman & Pearson)
make_cor_plot <- function(mat, title_txt, sub_txt) {
  df_c <- as.data.frame(as.table(mat))
  names(df_c) <- c("Var1", "Var2", "Corr")
  ggplot(df_c, aes(x = Var1, y = Var2, fill = Corr)) +
    geom_tile(color = "white") +
    geom_text(aes(label = sprintf("%.2f", Corr)), size = 3.5, fontface = "bold") +
    scale_fill_gradient2(limits = c(-1, 1), low = "#2166AC", mid = "white", high = "#B2182B") +
    coord_fixed() +
    labs(title = title_txt, subtitle = sub_txt, x = NULL, y = NULL) +
    theme_acad +
    theme(axis.text.x = element_text(angle = 25, hjust = 1))
}

p_spear <- make_cor_plot(
  spearman_mat,
  "Spearman Rank Correlation Matrix (Hevsel - Tigris Valley)",
  sprintf("Random sample n = %d valid 30 m cells | EPSG:32637", nrow(samp_df))
)
p_pears <- make_cor_plot(
  pearson_mat,
  "Pearson Linear Correlation Matrix (Hevsel - Tigris Valley)",
  sprintf("Random sample n = %d valid 30 m cells | EPSG:32637", nrow(samp_df))
)
save_fig(p_spear, "01_spearman_correlation_matrix", w = 8.0, h = 6.5)
save_fig(p_pears, "02_pearson_correlation_matrix",  w = 8.0, h = 6.5)

# 5b. Key Bivariate Relationships (Slope-TRI, Elevation-Slope, TPI-Local Relief)
plot_df <- samp_df |> slice_sample(n = min(nrow(samp_df), 8000L))

p_st <- ggplot(plot_df, aes(x = Slope_deg, y = TRI_m)) +
  geom_point(alpha = 0.25, size = 0.8, color = "#1B4F72") +
  geom_smooth(method = "loess", se = FALSE, color = "#C0392B", linewidth = 1) +
  labs(title = "Slope vs. TRI", x = "Slope (deg)", y = "TRI (m)") +
  theme_acad

p_es <- ggplot(plot_df, aes(x = Elevation_m, y = Slope_deg)) +
  geom_point(alpha = 0.25, size = 0.8, color = "#117A65") +
  geom_smooth(method = "loess", se = FALSE, color = "#D35400", linewidth = 1) +
  labs(title = "Elevation vs. Slope", x = "Elevation (m a.s.l.)", y = "Slope (deg)") +
  theme_acad

p_tl <- ggplot(plot_df, aes(x = TPI_m, y = Local_Relief_m)) +
  geom_point(alpha = 0.25, size = 0.8, color = "#7D3C98") +
  geom_smooth(method = "loess", se = FALSE, color = "#1F618D", linewidth = 1) +
  labs(title = "TPI vs. Local Relief (7x7)", x = "TPI (m)", y = "Local Relief (m)") +
  theme_acad

if (requireNamespace("gridExtra", quietly = TRUE)) {
  p_pairs <- gridExtra::arrangeGrob(p_st, p_es, p_tl, ncol = 3)
  save_fig(p_pairs, "03_key_bivariate_relationships", w = 14.5, h = 4.8)
} else {
  save_fig(p_st, "03a_slope_vs_tri",          w = 7.5, h = 5.5)
  save_fig(p_es, "03b_elevation_vs_slope",    w = 7.5, h = 5.5)
  save_fig(p_tl, "03c_tpi_vs_local_relief",   w = 7.5, h = 5.5)
}

# 5c. Aspect Class Distribution
p_asp <- ggplot(aspect_tbl, aes(x = factor(Aspect_Class, levels = aspect_labels), y = Area_pct, fill = Area_pct)) +
  geom_col(show.legend = FALSE) +
  geom_text(aes(label = sprintf("%.1f%%", Area_pct)), vjust = -0.35, size = 3.2, fontface = "bold") +
  scale_fill_viridis_c(option = "cividis") +
  expand_limits(y = max(aspect_tbl$Area_pct, na.rm = TRUE) * 1.15) +
  labs(
    title    = "Aspect Class Distribution in the Hevsel - Tigris Study Window",
    subtitle = "Flat defined where slope <= 2 deg; 8 cardinal/intercardinal orientations",
    x = "Aspect Class", y = "Area Share (%)"
  ) +
  theme_acad
save_fig(p_asp, "04_aspect_distribution", w = 9.0, h = 5.5)

# -------------------------------------------------------------------------
# 6. Export Integrated Excel Workbook (.xlsx)
# -------------------------------------------------------------------------
wb <- createWorkbook()
add_sheet <- function(name, df, rn = FALSE) {
  addWorksheet(wb, name)
  writeData(wb, name, df, rowNames = rn)
  addStyle(
    wb, name,
    createStyle(textDecoration = "bold", fgFill = "#D9E1F2", border = "Bottom"),
    rows = 1, cols = seq_len(ncol(df) + ifelse(rn, 1, 0)), gridExpand = TRUE
  )
  setColWidths(wb, name, cols = seq_len(ncol(df) + ifelse(rn, 1, 0)), widths = "auto")
}

add_sheet("Descriptive_Stats",    desc_df)
add_sheet("Key_Pairs_Summary",    pairs_df)
add_sheet("Spearman_Corr",        as.data.frame(spearman_mat), rn = TRUE)
add_sheet("Pearson_Corr",         as.data.frame(pearson_mat),  rn = TRUE)
add_sheet("Aspect_Distribution",  aspect_tbl)
add_sheet("Slope_Distribution",   slope_tbl)
add_sheet("TPI_Distribution",     tpi_tbl)

xlsx_path <- file.path(tbl_dir, "Stage01_Integrated_Statistics_Summary.xlsx")
saveWorkbook(wb, xlsx_path, overwrite = TRUE)

# -------------------------------------------------------------------------
# 7. Open New Windows & Print Summary
# -------------------------------------------------------------------------
if (interactive()) {
  try(dev.new(width = 8.5, height = 6.5), silent = TRUE)
  print(p_spear)
}
if (.Platform$OS.type == "windows") shell.exec(out_dir)

print(pairs_df)
message("Stage 1 (Integrated Statistics) complete: ", out_dir)