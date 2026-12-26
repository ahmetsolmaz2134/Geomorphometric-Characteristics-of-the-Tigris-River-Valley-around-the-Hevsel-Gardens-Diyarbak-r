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
out_dir   <- file.path(getwd(), paste0("Stage06_Hillshade_Relief_", run_stamp))
fig_dir   <- file.path(out_dir, "figures")
tbl_dir   <- file.path(out_dir, "tables")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

# -------------------------------------------------------------------------
# 2. Hillshade & Local Relief (7x7 focal window ~ 210 m at 30 m)
# -------------------------------------------------------------------------
slope_rad <- terrain(dem, v = "slope",  unit = "radians")
aspect_rad <- terrain(dem, v = "aspect", unit = "radians")

hillshade <- shade(
  slope     = slope_rad,
  aspect    = aspect_rad,
  angle     = 40,
  direction = 315
)
names(hillshade) <- "hillshade"

w_7 <- matrix(1, nrow = 7, ncol = 7)
local_max    <- focal(dem, w = w_7, fun = max, na.rm = TRUE)
local_min    <- focal(dem, w = w_7, fun = min, na.rm = TRUE)
local_relief <- local_max - local_min
names(local_relief) <- "local_relief_m"

writeRaster(hillshade,    file.path(out_dir, "Hillshade_30m.tif"),      overwrite = TRUE)
writeRaster(local_relief, file.path(out_dir, "Local_Relief_7x7_30m.tif"), overwrite = TRUE)

# -------------------------------------------------------------------------
# 3. Statistical Summary & Valley Floor vs. Elevated Zones Comparison
# -------------------------------------------------------------------------
num_summary <- function(r, label) {
  v <- values(r, mat = FALSE)
  v <- v[is.finite(v)]
  data.frame(
    Metric   = label,
    N_Cells  = length(v),
    Min      = round(min(v), 2),
    Q25      = round(quantile(v, 0.25), 2),
    Median   = round(median(v), 2),
    Q75      = round(quantile(v, 0.75), 2),
    Max      = round(max(v), 2),
    Mean     = round(mean(v), 2),
    SD       = round(sd(v), 2),
    IQR      = round(IQR(v), 2)
  )
}

stats_df <- bind_rows(
  num_summary(hillshade,    "Hillshade (index)"),
  num_summary(local_relief, "Local Relief 7x7 (m)")
)

# Compare low-lying (valley-floor proxy: <= Q25 elevation) vs. elevated (>= Q75)
elev_v   <- values(dem, mat = FALSE)
relief_v <- values(local_relief, mat = FALSE)
ok       <- is.finite(elev_v) & is.finite(relief_v)
elev_v   <- elev_v[ok]
relief_v <- relief_v[ok]

q25_e <- quantile(elev_v, 0.25)
q75_e <- quantile(elev_v, 0.75)

zone_vec <- ifelse(elev_v <= q25_e, "Valley Floor Proxy (<=Q25 Elev)",
                   ifelse(elev_v >= q75_e, "Elevated Terrain (>=Q75 Elev)", "Mid-Elevation"))

comp_df <- data.frame(Zone = zone_vec, Relief_m = relief_v) |>
  filter(Zone != "Mid-Elevation")

grp_summary <- comp_df |>
  group_by(Zone) |>
  summarise(
    N_Cells     = n(),
    Area_ha     = round(n() * prod(res(dem)) / 10000, 2),
    Mean_Relief = round(mean(Relief_m), 2),
    SD_Relief   = round(sd(Relief_m), 2),
    Median_Rel  = round(median(Relief_m), 2),
    IQR_Rel     = round(IQR(Relief_m), 2),
    .groups = "drop"
  )

low_vals  <- comp_df$Relief_m[comp_df$Zone == "Valley Floor Proxy (<=Q25 Elev)"]
high_vals <- comp_df$Relief_m[comp_df$Zone == "Elevated Terrain (>=Q75 Elev)"]

mw_test <- wilcox.test(high_vals, low_vals)
pooled_sd <- sqrt(((length(high_vals) - 1) * var(high_vals) + (length(low_vals) - 1) * var(low_vals)) /
                    (length(high_vals) + length(low_vals) - 2))
cohens_d <- (mean(high_vals) - mean(low_vals)) / pooled_sd

comp_test_df <- data.frame(
  Comparison          = "Elevated (>=Q75) vs. Valley Floor Proxy (<=Q25)",
  Mean_Diff_m         = round(mean(high_vals) - mean(low_vals), 2),
  Median_Diff_m       = round(median(high_vals) - median(low_vals), 2),
  Cohens_d            = round(cohens_d, 3),
  Mann_Whitney_W      = as.numeric(mw_test$statistic),
  p_value             = signif(mw_test$p.value, 4)
)

# -------------------------------------------------------------------------
# 4. Academic Maps & Charts (North Arrow + 1 km Scale Bar)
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

# 4a. Hillshade Map
df_hs <- as.data.frame(hillshade, xy = TRUE, na.rm = TRUE)
names(df_hs)[3] <- "hs"

p_hs <- ggplot(df_hs, aes(x = x, y = y, fill = hs)) +
  geom_raster() +
  scale_fill_gradient(name = "Hillshade", low = "#1C1C1C", high = "#FFFFFF") +
  coord_equal() +
  labs(
    title    = "Analytical Hillshade Map: Hevsel Gardens - Tigris River Valley",
    subtitle = "Diyarbakir, Turkiye | Azimuth: 315 deg, Altitude: 40 deg | EPSG:32637",
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra::shade) from 30 m DEM."
  ) +
  theme_acad
p_hs <- add_decorations(p_hs)
save_fig(p_hs, "01_hillshade_map")

# 4b. Local Relief Map
df_lr <- as.data.frame(local_relief, xy = TRUE, na.rm = TRUE)
names(df_lr)[3] <- "relief_m"

p_lr <- ggplot(df_lr, aes(x = x, y = y, fill = relief_m)) +
  geom_raster() +
  scale_fill_viridis_c(name = "Local Relief\n(m, 7x7)", option = "magma", direction = -1) +
  coord_equal() +
  labs(
    title    = "Local Relief Map (7x7 Window, ~210 m Scale)",
    subtitle = "Hevsel - Tigris Valley, Diyarbakir | Max minus min elevation within neighborhood",
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra::focal)."
  ) +
  theme_acad
p_lr <- add_decorations(p_lr)
save_fig(p_lr, "02_local_relief_map")

# 4c. Relief Distribution & Valley vs. Elevated Comparison
set.seed(42)
comp_plot_df <- comp_df |>
  slice_sample(n = min(nrow(comp_df), 15000))

p_comp <- ggplot(comp_plot_df, aes(x = Zone, y = Relief_m, fill = Zone)) +
  geom_boxplot(outlier.size = 0.6, alpha = 0.85, show.legend = FALSE) +
  scale_fill_manual(values = c("Valley Floor Proxy (<=Q25 Elev)" = "#2E86C1",
                               "Elevated Terrain (>=Q75 Elev)"   = "#C0392B")) +
  labs(
    title    = "Local Relief Distribution: Valley Floor Proxy vs. Elevated Terrain",
    subtitle = sprintf("Mann-Whitney p = %s | Cohen's d = %.2f | Mean diff = %.2f m",
                       signif(mw_test$p.value, 3), cohens_d, mean(high_vals) - mean(low_vals)),
    x = NULL, y = "Local Relief (m, 7x7 window)",
    caption  = "Source: R stats::wilcox.test & effect-size summary."
  ) +
  theme_acad
save_fig(p_comp, "03_relief_distribution_comparison", w = 8.8, h = 5.8)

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
add_sheet("Zone_Comparison", grp_summary)
add_sheet("MW_Effect_Size", comp_test_df)

xlsx_path <- file.path(tbl_dir, "Stage06_Hillshade_Relief_Summary.xlsx")
saveWorkbook(wb, xlsx_path, overwrite = TRUE)

# -------------------------------------------------------------------------
# 6. Open New Windows & Print Summary
# -------------------------------------------------------------------------
if (interactive()) {
  try(dev.new(width = 9.5, height = 6.5), silent = TRUE)
  print(p_lr)
}
if (.Platform$OS.type == "windows") shell.exec(out_dir)

print(stats_df)
print(comp_test_df)
message("Stage 6 (Hillshade & Local Relief) complete: ", out_dir)