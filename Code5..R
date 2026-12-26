suppressPackageStartupMessages({
  library(terra)
  library(dplyr)
  library(ggplot2)
  library(openxlsx)
})

# -------------------------------------------------------------------------
# 1. Girdi DEM ve Yeni ????kt?? Klas??r??
# -------------------------------------------------------------------------
dem_path <- file.path(getwd(), "Stage02_DEM_Preparation", "outputs", "SRTM_Hevsel_30m.tif")
if (!file.exists(dem_path)) {
  message("SRTM_Hevsel_30m.tif bulunamadi; lutfen secin.")
  dem_path <- file.choose()
}
dem <- rast(dem_path)

run_stamp <- format(Sys.time(), "%Y%m%d_%H%M%S")
out_dir   <- file.path(getwd(), paste0("Stage03_Elevation_Analysis_", run_stamp))
fig_dir   <- file.path(out_dir, "figures")
tbl_dir   <- file.path(out_dir, "tables")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

# -------------------------------------------------------------------------
# 2. Y??kselti ??statistikleri (Min, Max, Ortalama, Medyan, SD, Aral??k)
# -------------------------------------------------------------------------
vals <- values(dem, mat = FALSE)
vals <- vals[is.finite(vals)]

elev_min    <- min(vals)
elev_max    <- max(vals)
elev_mean   <- mean(vals)
elev_median <- median(vals)
elev_sd     <- sd(vals)
elev_range  <- elev_max - elev_min
cell_area_ha <- prod(res(dem)) / 10000

stats_df <- data.frame(
  Metric       = c("Minimum Elevation", "Maximum Elevation", "Mean Elevation",
                   "Median Elevation", "Standard Deviation", "Elevation Range"),
  Value_m      = round(c(elev_min, elev_max, elev_mean, elev_median, elev_sd, elev_range), 2),
  Valid_Cells  = rep(length(vals), 6),
  Total_Area_km2 = rep(round(length(vals) * prod(res(dem)) / 1e6, 3), 6)
)

# -------------------------------------------------------------------------
# 3. Y??kselti S??n??flar?? (5 E??it Aral??k) ??? Alan ve Y??zde
# -------------------------------------------------------------------------
breaks_vec <- seq(elev_min, elev_max, length.out = 6)
rcl_mat <- cbind(
  from   = breaks_vec[-6],
  to     = breaks_vec[-1],
  becomes = 1:5
)
rcl_mat[1, 1] <- -Inf
rcl_mat[5, 2] <- Inf

elev_cls <- classify(dem, rcl = rcl_mat, include.lowest = TRUE)
class_labels <- sprintf("%.1f - %.1f m", breaks_vec[-6], breaks_vec[-1])

freq_df <- as.data.frame(freq(elev_cls))
freq_df <- freq_df[!is.na(freq_df$value), ]
tot_cells <- sum(freq_df$count)

cls_df <- data.frame(
  Class_ID       = as.integer(freq_df$value),
  Elevation_Band = class_labels[match(as.integer(freq_df$value), 1:5)],
  Cell_Count     = freq_df$count,
  Area_ha        = round(freq_df$count * cell_area_ha, 2),
  Area_km2       = round(freq_df$count * prod(res(dem)) / 1e6, 3),
  Area_pct       = round(100 * freq_df$count / tot_cells, 2)
) |> arrange(Class_ID)

# -------------------------------------------------------------------------
# 4. Akademik Harita Dekorasyonlar?? (Kuzey Oku + 1 km ??l??ek ??ubu??u)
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

# 4a. S??rekli Y??kselti Haritas??
df_elev <- as.data.frame(dem, xy = TRUE, na.rm = TRUE)
names(df_elev)[3] <- "elev_m"

p_elev <- ggplot(df_elev, aes(x = x, y = y, fill = elev_m)) +
  geom_raster() +
  scale_fill_viridis_c(name = "Elevation\n(m a.s.l.)", option = "terrain") +
  coord_equal() +
  labs(
    title    = "Elevation Distribution: Hevsel Gardens - Tigris River Valley",
    subtitle = "Diyarbakir, Turkiye | 30 m DEM, Projected CRS: EPSG:32637 (UTM Zone 37N)",
    x = "Easting (m)", y = "Northing (m)",
    caption  = sprintf("Source: SRTM-derived DEM (R terra). Range: %.1f m (%.1f - %.1f m a.s.l.).",
                       elev_range, elev_min, elev_max)
  ) +
  theme_acad
p_elev <- add_decorations(p_elev)
save_fig(p_elev, "01_elevation_continuous_map")

# 4b. S??n??fland??r??lm???? Y??kselti Haritas??
df_cls <- as.data.frame(elev_cls, xy = TRUE, na.rm = TRUE)
names(df_cls)[3] <- "cls_id"
df_cls$Band <- factor(class_labels[df_cls$cls_id], levels = class_labels)

p_cls <- ggplot(df_cls, aes(x = x, y = y, fill = Band)) +
  geom_raster() +
  scale_fill_viridis_d(name = "Elevation Class\n(m a.s.l.)", option = "turbo") +
  coord_equal() +
  labs(
    title    = "Classified Elevation Zones: Hevsel - Tigris Valley Window",
    subtitle = "Equal-interval classification (5 bands) | EPSG:32637",
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra::classify). Area shares reported in Excel workbook."
  ) +
  theme_acad
p_cls <- add_decorations(p_cls)
save_fig(p_cls, "02_elevation_class_map")

# 4c. Histogram (Mean & Median annotasyonlu)
df_hist <- data.frame(elev_m = vals)
p_hist <- ggplot(df_hist, aes(x = elev_m)) +
  geom_histogram(bins = 35, fill = "#4E79A7", color = "white", linewidth = 0.25) +
  geom_vline(xintercept = elev_mean,   color = "#E15759", linetype = "dashed", linewidth = 1) +
  geom_vline(xintercept = elev_median, color = "#59A14F", linetype = "solid",  linewidth = 1) +
  annotate("label", x = elev_mean, y = Inf, vjust = 1.4,
           label = sprintf("Mean = %.1f m\nSD = %.1f m", elev_mean, elev_sd),
           size = 3.2, fill = "white", alpha = 0.9) +
  labs(
    title    = "Elevation Frequency Distribution in the Hevsel - Tigris Study Window",
    subtitle = "Dashed: Mean | Solid: Median | Diyarbakir, Turkiye",
    x = "Elevation (m a.s.l.)", y = "Cell Frequency (n)",
    caption  = sprintf("n = %d valid 30 m cells | Range = %.1f m.", length(vals), elev_range)
  ) +
  theme_acad
save_fig(p_hist, "03_elevation_histogram", w = 9.0, h = 5.5)

# -------------------------------------------------------------------------
# 5. Excel ??statistik Tablosu (.xlsx)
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
add_sheet("Elevation_Classes", cls_df)

xlsx_path <- file.path(tbl_dir, "Stage03_Elevation_Summary.xlsx")
saveWorkbook(wb, xlsx_path, overwrite = TRUE)

# -------------------------------------------------------------------------
# 6. Yeni Pencerede A?? ve Konsolda ??zetle
# -------------------------------------------------------------------------
if (interactive()) {
  try(dev.new(width = 9.5, height = 6.5), silent = TRUE)
  print(p_elev)
}
if (.Platform$OS.type == "windows") shell.exec(out_dir)

print(stats_df)
print(cls_df[, c("Elevation_Band", "Area_ha", "Area_pct")])
message("Stage 3 (Elevation Analysis) complete: ", out_dir)