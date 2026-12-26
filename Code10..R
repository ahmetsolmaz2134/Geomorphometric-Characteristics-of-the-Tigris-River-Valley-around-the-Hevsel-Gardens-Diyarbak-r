suppressPackageStartupMessages({
  library(terra)
  library(dplyr)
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
out_dir   <- file.path(getwd(), paste0("Stage07_TPI_Analysis_", run_stamp))
fig_dir   <- file.path(out_dir, "figures")
tbl_dir   <- file.path(out_dir, "tables")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

# -------------------------------------------------------------------------
# 2. TPI Calculation (5x5 Focal Window, ~150 m Neighborhood at 30 m)
# -------------------------------------------------------------------------
w_tpi <- matrix(1, nrow = 5, ncol = 5)
w_tpi[3, 3] <- 0
w_tpi <- w_tpi / sum(w_tpi)

neigh_mean <- focal(dem, w = w_tpi, fun = sum, na.rm = TRUE)
tpi_rast   <- dem - neigh_mean
names(tpi_rast) <- "tpi_5x5_m"

writeRaster(tpi_rast, file.path(out_dir, "TPI_5x5_30m.tif"), overwrite = TRUE)

# -------------------------------------------------------------------------
# 3. Topographic Position Classes & Descriptive Statistics
# -------------------------------------------------------------------------
tpi_rcl <- matrix(c(
  -Inf, -5, 1,
  -5, -1, 2,
  -1,  1, 3,
  1,  5, 4,
  5,Inf, 5
), ncol = 3, byrow = TRUE)

tpi_cls <- classify(tpi_rast, rcl = tpi_rcl, include.lowest = TRUE)

tpi_meta <- data.frame(
  Code         = 1:5,
  TPI_Class    = c("Deep Valley / Incised Floor", "Lower Slope", "Flat / Mid-Slope",
                   "Upper Slope", "Ridge / Summit"),
  Threshold_m  = c("< -5", "-5 to -1", "-1 to +1", "+1 to +5", "> +5"),
  stringsAsFactors = FALSE
)

vals <- values(tpi_rast, mat = FALSE)
vals <- vals[is.finite(vals)]

n_pos  <- sum(vals > 0)
n_neg  <- sum(vals < 0)
n_zero <- sum(vals == 0)
n_tot  <- length(vals)
cell_area_ha <- prod(res(dem)) / 10000

stats_df <- data.frame(
  Metric       = c("Minimum TPI", "Maximum TPI", "Mean TPI", "Median TPI",
                   "Standard Deviation", "IQR",
                   "Positive TPI Share (%)", "Negative TPI Share (%)", "Zero TPI Share (%)"),
  Value        = round(c(
    min(vals), max(vals), mean(vals), median(vals), sd(vals), IQR(vals),
    100 * n_pos / n_tot, 100 * n_neg / n_tot, 100 * n_zero / n_tot
  ), 3),
  Unit         = c(rep("m", 6), rep("%", 3)),
  Valid_Cells  = rep(n_tot, 9)
)

freq_df <- as.data.frame(freq(tpi_cls))
freq_df <- freq_df[!is.na(freq_df$value), ]

cls_df <- tpi_meta |>
  left_join(freq_df, by = c("Code" = "value")) |>
  mutate(
    Cell_Count = ifelse(is.na(count), 0L, as.integer(count)),
    Area_ha    = round(Cell_Count * cell_area_ha, 2),
    Area_km2   = round(Cell_Count * prod(res(dem)) / 1e6, 3),
    Area_pct   = round(100 * Cell_Count / sum(freq_df$count), 2)
  ) |>
  select(Code, TPI_Class, Threshold_m, Cell_Count, Area_ha, Area_km2, Area_pct)

# -------------------------------------------------------------------------
# 4. Academic Maps & Histogram (North Arrow + 1 km Scale Bar)
# -------------------------------------------------------------------------
ext_u <- ext(dem)
xr <- ext_u$xmax - ext_u$xmin
yr <- ext_u$ymax - ext_u$ymin

add_decorations <- function(p) {
  nx  <- ext_u$xmin + 0.91 * xr
  ny0 <- ext_u$ymin + 0.80 * yr
  ny1 <- ext_u$ymin + 0.91 * yr
  sx0 <- ext_u$xmin + 0.05 * xr
  sx1 <- sx0 + 1000
  sy  <- ext_u$ymin + 0.06 * yr
  
  p +
    annotate("rect", xmin = nx - 0.035 * xr, xmax = nx + 0.035 * xr,
             ymin = ny0 - 0.02 * yr, ymax = ny1 + 0.055 * yr,
             fill = "white", color = "grey35", alpha = 0.88, linewidth = 0.3) +
    annotate("segment", x = nx, xend = nx, y = ny0, yend = ny1,
             arrow = arrow(length = unit(0.25, "cm"), type = "closed"),
             linewidth = 0.9, color = "black") +
    annotate("text", x = nx, y = ny1 + 0.035 * yr, label = "N",
             fontface = "bold", size = 3.8) +
    annotate("segment", x = sx0, xend = sx1, y = sy, yend = sy,
             linewidth = 1.6, color = "black") +
    annotate("text", x = (sx0 + sx1) / 2, y = sy + 0.032 * yr,
             label = "1 km", fontface = "bold", size = 3.4)
}

theme_acad <- theme_minimal(base_size = 11) +
  theme(
    plot.title    = element_text(face = "bold", size = 13),
    plot.subtitle = element_text(size = 10, color = "grey30"),
    plot.caption  = element_text(size = 8.5, color = "grey40", hjust = 0),
    panel.grid    = element_line(color = "grey90", linewidth = 0.25)
  )

save_fig <- function(g, stem, w = 9.5, h = 6.5) {
  ggsave(file.path(fig_dir, paste0(stem, ".png")),  g, width = w, height = h, dpi = 300, bg = "white")
  ggsave(file.path(fig_dir, paste0(stem, ".tiff")), g, width = w, height = h, dpi = 300, compression = "lzw", bg = "white")
}

# 4a. Continuous TPI Map (symmetric cap at Q98 for contrast)
lim_tpi <- as.numeric(quantile(abs(vals), 0.98, na.rm = TRUE))
lim_tpi <- max(lim_tpi, 5)

df_tpi <- as.data.frame(tpi_rast, xy = TRUE, na.rm = TRUE)
names(df_tpi)[3] <- "tpi_m"

p_tpi <- ggplot(df_tpi, aes(x = x, y = y, fill = tpi_m)) +
  geom_raster() +
  scale_fill_gradient2(
    name     = "TPI (m)",
    low      = "#2166AC",
    mid      = "#F7F7F7",
    high     = "#B2182B",
    midpoint = 0,
    limits   = c(-lim_tpi, lim_tpi),
    oob      = scales::squish
  ) +
  coord_equal() +
  labs(
    title    = "Topographic Position Index (TPI, 5x5 Window): Hevsel - Tigris Valley",
    subtitle = "Diyarbakir, Turkiye | Negative: valleys/depressions | Positive: ridges/crests",
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra::focal) from 30 m SRTM-derived DEM. Color limits clipped at 98th percentile."
  ) +
  theme_acad
p_tpi <- add_decorations(p_tpi)
save_fig(p_tpi, "01_tpi_continuous_map")

# 4b. Classified TPI Map
df_tpi_c <- as.data.frame(tpi_cls, xy = TRUE, na.rm = TRUE)
names(df_tpi_c)[3] <- "Code"
df_tpi_c$TPI_Class <- factor(
  tpi_meta$TPI_Class[match(df_tpi_c$Code, tpi_meta$Code)],
  levels = tpi_meta$TPI_Class
)

tpi_colors <- c(
  "Deep Valley / Incised Floor" = "#1B4F72",
  "Lower Slope"                  = "#5DADE2",
  "Flat / Mid-Slope"             = "#E5E8E8",
  "Upper Slope"                  = "#EB984E",
  "Ridge / Summit"               = "#922B21"
)

p_tpi_c <- ggplot(df_tpi_c, aes(x = x, y = y, fill = TPI_Class)) +
  geom_raster() +
  scale_fill_manual(name = "Landform Position", values = tpi_colors, drop = FALSE) +
  coord_equal() +
  labs(
    title    = "Classified Topographic Position Map",
    subtitle = "Hevsel Gardens - Tigris River Valley | Five relative relief classes",
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra::classify). Thresholds: < -5, -5 to -1, -1 to 1, 1 to 5, > 5 m."
  ) +
  theme_acad
p_tpi_c <- add_decorations(p_tpi_c)
save_fig(p_tpi_c, "02_tpi_classified_map")

# 4c. TPI Histogram
df_hist <- data.frame(tpi_m = vals)
p_hist <- ggplot(df_hist, aes(x = tpi_m)) +
  geom_histogram(bins = 60, fill = "#4E79A7", color = "white", linewidth = 0.2) +
  geom_vline(xintercept = 0, color = "black", linetype = "dashed", linewidth = 0.9) +
  coord_cartesian(xlim = c(-lim_tpi, lim_tpi)) +
  labs(
    title    = "Frequency Distribution of TPI (5x5 Focal Window)",
    subtitle = sprintf("Mean = %.2f m | SD = %.2f m | Positive = %.1f%% | Negative = %.1f%%",
                       mean(vals), sd(vals), 100 * n_pos / n_tot, 100 * n_neg / n_tot),
    x = "TPI (m)", y = "Cell Frequency (n)",
    caption  = "Source: R (terra::focal). Dashed line indicates zero relative position."
  ) +
  theme_acad
save_fig(p_hist, "03_tpi_histogram", w = 9.0, h = 5.5)

# -------------------------------------------------------------------------
# 5. Export Excel Workbook (.xlsx)
# -------------------------------------------------------------------------
wb <- createWorkbook()
add_sheet <- function(name, df) {
  addWorksheet(wb, name)
  writeData(wb, name, df)
  addStyle(
    wb, name,
    createStyle(textDecoration = "bold", fgFill = "#D9E1F2", border = "Bottom"),
    rows = 1, cols = seq_len(ncol(df)), gridExpand = TRUE
  )
  setColWidths(wb, name, cols = seq_len(ncol(df)), widths = "auto")
}

add_sheet("Summary_Stats", stats_df)
add_sheet("TPI_Classes", cls_df)

xlsx_path <- file.path(tbl_dir, "Stage07_TPI_Summary.xlsx")
saveWorkbook(wb, xlsx_path, overwrite = TRUE)

# -------------------------------------------------------------------------
# 6. Open New Windows & Print Summary
# -------------------------------------------------------------------------
if (interactive()) {
  try(dev.new(width = 9.5, height = 6.5), silent = TRUE)
  print(p_tpi_c)
}
if (.Platform$OS.type == "windows") shell.exec(out_dir)

print(stats_df)
print(cls_df[, c("TPI_Class", "Area_ha", "Area_pct")])
message("Stage 7 (TPI Analysis) complete: ", out_dir)