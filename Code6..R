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
out_dir   <- file.path(getwd(), paste0("Stage04_Slope_Analysis_", run_stamp))
fig_dir   <- file.path(out_dir, "figures")
tbl_dir   <- file.path(out_dir, "tables")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

# -------------------------------------------------------------------------
# 2. Slope Raster (Degrees & Percent)
# -------------------------------------------------------------------------
slope_deg <- terrain(dem, v = "slope", unit = "degrees")
slope_rad <- terrain(dem, v = "slope", unit = "radians")
slope_pct <- tan(slope_rad) * 100
names(slope_deg) <- "slope_deg"
names(slope_pct) <- "slope_pct"

# 5 slope classes (degrees)
slope_rcl <- matrix(c(
  -Inf,  2, 1,
  2,  5, 2,
  5, 15, 3,
  15, 30, 4,
  30,Inf, 5
), ncol = 3, byrow = TRUE)

slope_cls    <- classify(slope_deg, rcl = slope_rcl, include.lowest = TRUE)
slope_labels <- c(
  "Flat (0-2 deg)",
  "Gentle (2-5 deg)",
  "Moderate (5-15 deg)",
  "Steep (15-30 deg)",
  "Very Steep (>30 deg)"
)

# -------------------------------------------------------------------------
# 3. Descriptive Statistics & Class Area/Percentage Table
# -------------------------------------------------------------------------
vals_deg <- values(slope_deg, mat = FALSE)
vals_deg <- vals_deg[is.finite(vals_deg)]

vals_pct <- values(slope_pct, mat = FALSE)
vals_pct <- vals_pct[is.finite(vals_pct)]

cell_area_ha <- prod(res(dem)) / 10000

stats_df <- data.frame(
  Metric       = c("Minimum Slope", "Maximum Slope", "Mean Slope",
                   "Median Slope", "Standard Deviation", "IQR",
                   "Mean Slope (Percent Equivalent)"),
  Value        = round(c(
    min(vals_deg), max(vals_deg), mean(vals_deg),
    median(vals_deg), sd(vals_deg), IQR(vals_deg),
    mean(vals_pct)
  ), 2),
  Unit         = c(rep("degrees", 6), "%"),
  Valid_Cells  = rep(length(vals_deg), 7),
  Area_km2     = rep(round(length(vals_deg) * prod(res(dem)) / 1e6, 3), 7)
)

freq_df <- as.data.frame(freq(slope_cls))
freq_df <- freq_df[!is.na(freq_df$value), ]
tot_cells <- sum(freq_df$count)

cls_df <- data.frame(
  Class_ID   = as.integer(freq_df$value),
  Slope_Band = slope_labels[match(as.integer(freq_df$value), 1:5)],
  Cell_Count = freq_df$count,
  Area_ha    = round(freq_df$count * cell_area_ha, 2),
  Area_km2   = round(freq_df$count * prod(res(dem)) / 1e6, 3),
  Area_pct   = round(100 * freq_df$count / tot_cells, 2)
) |> arrange(Class_ID)

# -------------------------------------------------------------------------
# 4. Academic Maps & Distribution Chart (North Arrow + 1 km Scale Bar)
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

# 4a. Continuous Slope Map (degrees)
df_slp <- as.data.frame(slope_deg, xy = TRUE, na.rm = TRUE)
names(df_slp)[3] <- "slope_deg"

p_slp <- ggplot(df_slp, aes(x = x, y = y, fill = slope_deg)) +
  geom_raster() +
  scale_fill_viridis_c(name = "Slope\n(deg)", option = "inferno", direction = -1) +
  coord_equal() +
  labs(
    title    = "Terrain Slope Map: Hevsel Gardens - Tigris River Valley",
    subtitle = "Diyarbakir, Turkiye | 30 m DEM, Projected CRS: EPSG:32637 (UTM Zone 37N)",
    x = "Easting (m)", y = "Northing (m)",
    caption  = sprintf("Source: R (terra::terrain). Mean = %.2f deg, Max = %.2f deg.", mean(vals_deg), max(vals_deg))
  ) +
  theme_acad
p_slp <- add_decorations(p_slp)
save_fig(p_slp, "01_slope_continuous_deg")

# 4b. Classified Slope Map (5 classes)
df_cls <- as.data.frame(slope_cls, xy = TRUE, na.rm = TRUE)
names(df_cls)[3] <- "cls_id"
df_cls$Band <- factor(slope_labels[df_cls$cls_id], levels = slope_labels)

p_cls <- ggplot(df_cls, aes(x = x, y = y, fill = Band)) +
  geom_raster() +
  scale_fill_viridis_d(name = "Slope Class", option = "magma", direction = -1, drop = FALSE) +
  coord_equal() +
  labs(
    title    = "Classified Terrain Slope Map (Five Inclination Classes)",
    subtitle = "Hevsel - Tigris Valley, Diyarbakir | 0-2, 2-5, 5-15, 15-30, >30 deg",
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra::classify). Area shares reported in Excel workbook."
  ) +
  theme_acad
p_cls <- add_decorations(p_cls)
save_fig(p_cls, "02_slope_classes_map")

# 4c. Slope Class Distribution Chart (Area % + labels)
p_bar <- ggplot(cls_df, aes(x = factor(Slope_Band, levels = slope_labels), y = Area_pct, fill = Area_pct)) +
  geom_col(show.legend = FALSE) +
  geom_text(aes(label = sprintf("%.1f%%", Area_pct)), vjust = -0.4, size = 3.5, fontface = "bold") +
  scale_fill_viridis_c(option = "mako", direction = -1) +
  expand_limits(y = max(cls_df$Area_pct, na.rm = TRUE) * 1.15) +
  labs(
    title    = "Slope Class Area Share in the Hevsel - Tigris Study Window",
    subtitle = "Percentage of valid 30 m cells by inclination class",
    x = "Slope Class (degrees)", y = "Area Share (%)",
    caption  = sprintf("Total valid area: %.2f km2.", sum(cls_df$Area_km2))
  ) +
  theme_acad +
  theme(axis.text.x = element_text(angle = 18, hjust = 1))
save_fig(p_bar, "03_slope_distribution_chart", w = 9.0, h = 5.6)

# -------------------------------------------------------------------------
# 5. Export Excel Summary Workbook (.xlsx)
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
add_sheet("Slope_Classes", cls_df)

xlsx_path <- file.path(tbl_dir, "Stage04_Slope_Summary.xlsx")
saveWorkbook(wb, xlsx_path, overwrite = TRUE)

# -------------------------------------------------------------------------
# 6. Open New Windows & Print Summary
# -------------------------------------------------------------------------
if (interactive()) {
  try(dev.new(width = 9.5, height = 6.5), silent = TRUE)
  print(p_cls)
}
if (.Platform$OS.type == "windows") shell.exec(out_dir)

print(stats_df)
print(cls_df[, c("Slope_Band", "Area_ha", "Area_pct")])
message("Stage 4 (Slope Analysis) complete: ", out_dir)