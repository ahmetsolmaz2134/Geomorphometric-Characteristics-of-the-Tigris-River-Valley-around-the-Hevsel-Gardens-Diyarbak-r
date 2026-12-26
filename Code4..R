suppressPackageStartupMessages({
  library(terra)
  library(dplyr)
  library(ggplot2)
  library(openxlsx)
})

# -------------------------------------------------------------------------
# 1. Input & New Output Folder
# -------------------------------------------------------------------------
dem_path <- file.path(getwd(), "Stage02_DEM_Preparation", "outputs", "SRTM_Hevsel_30m.tif")
if (!file.exists(dem_path)) {
  message("SRTM_Hevsel_30m.tif bulunamadi; lutfen secin.")
  dem_path <- file.choose()
}
dem <- rast(dem_path)

run_stamp <- format(Sys.time(), "%Y%m%d_%H%M%S")
out_dir   <- file.path(getwd(), paste0("Stage03_Slope_Aspect_Outputs_", run_stamp))
fig_dir   <- file.path(out_dir, "figures")
tbl_dir   <- file.path(out_dir, "tables")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

# -------------------------------------------------------------------------
# 2. Slope (Degrees) & Aspect (Degrees + 9 Classes)
# -------------------------------------------------------------------------
slope_deg  <- terrain(dem, v = "slope", unit = "degrees")
aspect_deg <- terrain(dem, v = "aspect", unit = "degrees")

# Slope classes (degrees)
slope_rcl <- matrix(c(
  -Inf,  2, 1,
  2,  5, 2,
  5, 12, 3,
  12, 20, 4,
  20, 35, 5,
  35,Inf, 6
), ncol = 3, byrow = TRUE)
slope_cls <- classify(slope_deg, rcl = slope_rcl)
slope_labels <- c("Flat (0-2)", "Gentle (2-5)", "Moderate (5-12)", "Moderately Steep (12-20)", "Steep (20-35)", "Very Steep (>35)")

# Aspect classes (9 standard categories; flat cells where slope <= 2 deg)
aspect_rcl <- matrix(c(
  -Inf,   0,   0,
  0,  22.5, 1,
  22.5,  67.5, 2,
  67.5, 112.5, 3,
  112.5, 157.5, 4,
  157.5, 202.5, 5,
  202.5, 247.5, 6,
  247.5, 292.5, 7,
  292.5, 337.5, 8,
  337.5, Inf,  1
), ncol = 3, byrow = TRUE)
aspect_cls <- classify(aspect_deg, rcl = aspect_rcl)
aspect_cls <- ifel(slope_deg <= 2, 0, aspect_cls)
aspect_labels <- c("Flat", "N", "NE", "E", "SE", "S", "SW", "W", "NW")

# -------------------------------------------------------------------------
# 3. Statistics & Area Tables
# -------------------------------------------------------------------------
cell_area_ha <- prod(res(dem)) / 10000

num_stats <- function(r, name_label) {
  v <- values(r, mat = FALSE)
  v <- v[is.finite(v)]
  data.frame(
    Metric   = name_label,
    N_Cells  = length(v),
    Area_km2 = round(length(v) * prod(res(dem)) / 1e6, 3),
    Min      = round(min(v), 2),
    Q25      = round(quantile(v, 0.25), 2),
    Median   = round(median(v), 2),
    Q75      = round(quantile(v, 0.75), 2),
    Max      = round(max(v), 2),
    Mean     = round(mean(v), 2),
    SD       = round(sd(v), 2)
  )
}

slope_stats_df <- bind_rows(
  num_stats(slope_deg,  "Slope (degrees)"),
  num_stats(aspect_deg, "Aspect (degrees)")
)

cls_table <- function(r_cls, labels_vec, col_name, codes_vec) {
  fr <- as.data.frame(freq(r_cls))
  fr <- fr[!is.na(fr$value), ]
  tot <- sum(fr$count)
  idx <- match(as.integer(fr$value), codes_vec)
  data.frame(
    Class    = labels_vec[idx],
    Code     = fr$value,
    N_Cells  = fr$count,
    Area_ha  = round(fr$count * cell_area_ha, 2),
    Area_pct = round(100 * fr$count / tot, 2)
  ) |> setNames(c(col_name, "Code", "N_Cells", "Area_ha", "Area_pct"))
}

slope_cls_tbl  <- cls_table(slope_cls,  slope_labels,  "Slope_Class",  1:6)
aspect_cls_tbl <- cls_table(aspect_cls, aspect_labels, "Aspect_Class", 0:8)

# -------------------------------------------------------------------------
# 4. Academic Maps (North Arrow + 1 km Scale Bar)
# -------------------------------------------------------------------------
ext_u <- ext(dem)
xr <- ext_u$xmax - ext_u$xmin
yr <- ext_u$ymax - ext_u$ymin

add_decorations <- function(p) {
  nx <- ext_u$xmin + 0.91 * xr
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

df_slp <- as.data.frame(slope_deg, xy = TRUE, na.rm = TRUE)
names(df_slp)[3] <- "slope_deg"

p_slope <- ggplot(df_slp, aes(x = x, y = y, fill = slope_deg)) +
  geom_raster() +
  scale_fill_viridis_c(name = "Slope\n(deg)", option = "inferno", direction = -1) +
  coord_equal() +
  labs(
    title    = "Terrain Slope Distribution: Hevsel Gardens - Tigris River Valley",
    subtitle = "Diyarbakir, Turkiye | 30 m DEM, EPSG:32637 (UTM Zone 37N)",
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra::terrain). Slope inclination in degrees."
  ) +
  theme_acad
p_slope <- add_decorations(p_slope)
save_fig(p_slope, "01_slope_continuous_map")

df_slp_c <- as.data.frame(slope_cls, xy = TRUE, na.rm = TRUE)
names(df_slp_c)[3] <- "code"
df_slp_c$Class <- factor(slope_labels[match(df_slp_c$code, 1:6)], levels = slope_labels)

p_slope_c <- ggplot(df_slp_c, aes(x = x, y = y, fill = Class)) +
  geom_raster() +
  scale_fill_viridis_d(name = "Slope Class\n(deg)", option = "magma", direction = -1) +
  coord_equal() +
  labs(
    title    = "Classified Terrain Slope Map",
    subtitle = "Hevsel - Tigris Valley, Diyarbakir | Six inclination classes",
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra::classify)."
  ) +
  theme_acad
p_slope_c <- add_decorations(p_slope_c)
save_fig(p_slope_c, "02_slope_class_map")

p_aspect_bar <- ggplot(aspect_cls_tbl, aes(x = factor(Aspect_Class, levels = aspect_labels), y = Area_pct, fill = Area_pct)) +
  geom_col(show.legend = FALSE) +
  scale_fill_viridis_c(option = "cividis") +
  labs(
    title    = "Aspect Class Area Share in the Hevsel - Tigris Study Window",
    subtitle = "Flat defined where slope <= 2 deg; 8 cardinal/intercardinal orientations",
    x = "Aspect Class", y = "Area Share (%)",
    caption  = "Source: R (terra::terrain)."
  ) +
  theme_acad
save_fig(p_aspect_bar, "03_aspect_distribution_bar", w = 8.8, h = 5.5)

# -------------------------------------------------------------------------
# 5. Export Excel Workbook
# -------------------------------------------------------------------------
wb <- createWorkbook()
add_tbl <- function(sheet, df) {
  addWorksheet(wb, sheet)
  writeData(wb, sheet, df)
  addStyle(
    wb, sheet,
    createStyle(textDecoration = "bold", fgFill = "#D9E1F2", border = "Bottom"),
    rows = 1, cols = seq_len(ncol(df)), gridExpand = TRUE
  )
  setColWidths(wb, sheet, cols = seq_len(ncol(df)), widths = "auto")
}

add_tbl("Numeric_Stats", slope_stats_df)
add_tbl("Slope_Classes", slope_cls_tbl)
add_tbl("Aspect_Classes", aspect_cls_tbl)

saveWorkbook(wb, file.path(tbl_dir, "Stage03_Slope_Aspect_Summary.xlsx"), overwrite = TRUE)

# -------------------------------------------------------------------------
# 6. Open Window & Print Summary
# -------------------------------------------------------------------------
if (interactive()) {
  try(dev.new(width = 9.5, height = 6.5), silent = TRUE)
  print(p_slope)
}
if (.Platform$OS.type == "windows") shell.exec(out_dir)

print(slope_cls_tbl)
message("Stage 3 complete. Saved to: ", out_dir)