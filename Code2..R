suppressPackageStartupMessages({
  library(terra)
  library(sf)
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(openxlsx)
})

# -------------------------------------------------------------------------
# 1. Create New Timestamped Output Folder
# -------------------------------------------------------------------------
run_stamp   <- format(Sys.time(), "%Y%m%d_%H%M%S")
out_root    <- file.path(getwd(), paste0("Hevsel_Geomorphometry_Outputs_", run_stamp))
fig_dir     <- file.path(out_root, "figures")
tbl_dir     <- file.path(out_root, "tables")
interim_dir <- file.path(getwd(), "data_interim")

dir.create(out_root,    showWarnings = FALSE, recursive = TRUE)
dir.create(fig_dir,     showWarnings = FALSE, recursive = TRUE)
dir.create(tbl_dir,     showWarnings = FALSE, recursive = TRUE)
dir.create(interim_dir, showWarnings = FALSE, recursive = TRUE)

# -------------------------------------------------------------------------
# 2. Load Cached DEM or Fetch via elevatr (Fallback: file.choose())
# -------------------------------------------------------------------------
dem_cache <- file.path(interim_dir, "dem_hevsel_32637.tif")

aoi_sf <- st_as_sfc(
  st_bbox(c(xmin = 40.24, ymin = 37.88, xmax = 40.31, ymax = 37.94), crs = 4326)
) |> st_as_sf()

if (file.exists(dem_cache)) {
  dem_utm <- rast(dem_cache)
} else {
  if (!requireNamespace("elevatr", quietly = TRUE)) {
    stop("Package 'elevatr' is not installed and no cached DEM was found.")
  }
  dem_utm <- tryCatch({
    dem_raw <- elevatr::get_elev_raster(locations = aoi_sf, z = 12, clip = "bbox", verbose = FALSE)
    dem_r   <- rast(dem_raw)
    rm(dem_raw)
    project(dem_r, "EPSG:32637", method = "bilinear")
  }, error = function(e) {
    message("Automatic DEM download failed; select local GeoTIFF: ", e$message)
    dem_r   <- rast(file.choose())
    aoi_utm <- project(vect(aoi_sf), "EPSG:32637")
    dem_c   <- crop(dem_r, aoi_utm)
    project(dem_c, "EPSG:32637", method = "bilinear")
  })
  names(dem_utm) <- "elev_m"
  writeRaster(dem_utm, dem_cache, overwrite = TRUE)
}

# -------------------------------------------------------------------------
# 3. Geomorphometric Derivatives (UTM Zone 37N, EPSG:32637)
# -------------------------------------------------------------------------
slope_deg  <- terrain(dem_utm, v = "slope", unit = "degrees")
aspect_deg <- terrain(dem_utm, v = "aspect", unit = "degrees")
tri_rast   <- terrain(dem_utm, v = "TRI")

w_7 <- matrix(1, nrow = 7, ncol = 7)
local_relief <- focal(dem_utm, w = w_7, fun = max, na.rm = TRUE) -
  focal(dem_utm, w = w_7, fun = min, na.rm = TRUE)

w_tpi <- matrix(1, nrow = 5, ncol = 5)
w_tpi[3, 3] <- 0
tpi_rast <- dem_utm - focal(dem_utm, w = w_tpi, fun = mean, na.rm = TRUE)

hs_rast <- shade(
  slope     = terrain(dem_utm, v = "slope", unit = "radians"),
  aspect    = terrain(dem_utm, v = "aspect", unit = "radians"),
  angle     = 40,
  direction = 315
)

aspect_cls <- classify(
  aspect_deg,
  rcl = matrix(c(
    -Inf, 0,    0,
    0,   22.5, 1,
    22.5,67.5, 2,
    67.5,112.5,3,
    112.5,157.5,4,
    157.5,202.5,5,
    202.5,247.5,6,
    247.5,292.5,7,
    292.5,337.5,8,
    337.5,Inf,  1
  ), ncol = 3, byrow = TRUE)
)
aspect_labels <- c("Flat", "N", "NE", "E", "SE", "S", "SW", "W", "NW")

tpi_cls <- classify(
  tpi_rast,
  rcl = matrix(c(
    -Inf, -5, 1,
    -5,   -1, 2,
    -1,    1, 3,
    1,    5, 4,
    5,   Inf, 5
  ), ncol = 3, byrow = TRUE)
)
tpi_labels <- c("Deep Valley", "Lower Slope", "Flat / Mid-Slope", "Upper Slope", "Ridge")

# -------------------------------------------------------------------------
# 4. Summary Tables & Correlation Metrics
# -------------------------------------------------------------------------
cell_area_ha <- prod(res(dem_utm)) / 10000

raster_summary <- function(r, metric_name) {
  vals <- values(r, mat = FALSE)
  vals <- vals[is.finite(vals)]
  data.frame(
    Metric    = metric_name,
    N_Cells   = length(vals),
    Area_km2  = round(length(vals) * prod(res(dem_utm)) / 1e6, 3),
    Min       = round(min(vals), 3),
    Q25       = round(quantile(vals, 0.25), 3),
    Median    = round(median(vals), 3),
    Q75       = round(quantile(vals, 0.75), 3),
    Max       = round(max(vals), 3),
    Mean      = round(mean(vals), 3),
    SD        = round(sd(vals), 3),
    IQR       = round(IQR(vals), 3),
    row.names = NULL
  )
}

stats_df <- bind_rows(
  raster_summary(dem_utm,      "Elevation (m a.s.l.)"),
  raster_summary(slope_deg,    "Slope (degrees)"),
  raster_summary(aspect_deg,   "Aspect (degrees)"),
  raster_summary(local_relief, "Local Relief 7x7 (m)"),
  raster_summary(tpi_rast,     "TPI 5x5 (m)"),
  raster_summary(tri_rast,     "TRI (m)")
)

class_summary <- function(r_cls, labels_vec, class_col) {
  freq_df <- as.data.frame(freq(r_cls))
  freq_df <- freq_df[!is.na(freq_df$value), ]
  total_c <- sum(freq_df$count)
  freq_df |>
    mutate(
      !!class_col := labels_vec[pmin(pmax(as.integer(value), 1), length(labels_vec))],
      Area_ha     = round(count * cell_area_ha, 2),
      Area_pct    = round(100 * count / total_c, 2)
    ) |>
    select(all_of(class_col), Count = count, Area_ha, Area_pct)
}

aspect_tbl <- class_summary(aspect_cls, aspect_labels, "Aspect_Class")
tpi_tbl    <- class_summary(tpi_cls,    tpi_labels,    "TPI_Class")

set.seed(42)
stk <- c(dem_utm, slope_deg, local_relief, tpi_rast, tri_rast)
names(stk) <- c("Elevation_m", "Slope_deg", "LocalRelief_m", "TPI_m", "TRI_m")
samp_df <- spatSample(stk, size = min(25000, ncell(dem_utm)), method = "random", na.rm = TRUE, as.df = TRUE)

cor_spearman <- round(cor(samp_df, method = "spearman", use = "complete.obs"), 4)
cor_pearson  <- round(cor(samp_df, method = "pearson",  use = "complete.obs"), 4)

# -------------------------------------------------------------------------
# 5. Academic Cartographic Elements (North Arrow & Scale Bar)
# -------------------------------------------------------------------------
ext_utm <- ext(dem_utm)
xr <- ext_utm$xmax - ext_utm$xmin
yr <- ext_utm$ymax - ext_utm$ymin

add_map_decorations <- function(p) {
  nx <- ext_utm$xmin + 0.91 * xr
  ny_base <- ext_utm$ymin + 0.80 * yr
  ny_tip  <- ext_utm$ymin + 0.92 * yr
  sb_x0   <- ext_utm$xmin + 0.05 * xr
  sb_x1   <- sb_x0 + 1000 # 1 km scale bar in EPSG:32637
  sb_y    <- ext_utm$ymin + 0.06 * yr
  
  p +
    annotate("rect", xmin = nx - 0.035 * xr, xmax = nx + 0.035 * xr,
             ymin = ny_base - 0.02 * yr, ymax = ny_tip + 0.05 * yr,
             fill = "white", color = "grey30", alpha = 0.85, linewidth = 0.3) +
    annotate("segment", x = nx, xend = nx, y = ny_base, yend = ny_tip,
             arrow = arrow(length = unit(0.28, "cm"), type = "closed"),
             linewidth = 0.9, color = "black") +
    annotate("text", x = nx, y = ny_tip + 0.035 * yr, label = "N",
             fontface = "bold", size = 3.8, color = "black") +
    annotate("segment", x = sb_x0, xend = sb_x1, y = sb_y, yend = sb_y,
             linewidth = 1.6, color = "black") +
    annotate("text", x = (sb_x0 + sb_x1) / 2, y = sb_y + 0.03 * yr,
             label = "1 km", fontface = "bold", size = 3.4, color = "black")
}

save_pub_plot <- function(plot_obj, filename_base, width = 9.5, height = 6.5, dpi = 300) {
  ggsave(file.path(fig_dir, paste0(filename_base, ".png")),  plot_obj, width = width, height = height, dpi = dpi, bg = "white")
  ggsave(file.path(fig_dir, paste0(filename_base, ".tiff")), plot_obj, width = width, height = height, dpi = dpi, compression = "lzw", bg = "white")
}

to_df <- function(r, col_name) {
  df <- as.data.frame(r, xy = TRUE, na.rm = TRUE)
  names(df)[3] <- col_name
  df
}

df_elev <- to_df(dem_utm,    "elev_m")
df_slp  <- to_df(slope_deg,  "slope_deg")
df_tpi  <- to_df(tpi_rast,   "tpi_m")
df_tri  <- to_df(tri_rast,   "tri_m")
df_hs   <- to_df(hs_rast,    "hs")

theme_acad <- theme_minimal(base_size = 11) +
  theme(
    plot.title    = element_text(face = "bold", size = 13),
    plot.subtitle = element_text(size = 10, color = "grey30"),
    plot.caption  = element_text(size = 8.5, color = "grey40", hjust = 0),
    panel.grid    = element_line(color = "grey90", linewidth = 0.25)
  )

# Fig 1: Elevation + Hillshade Map
if (requireNamespace("ggnewscale", quietly = TRUE)) {
  p_elev <- ggplot() +
    geom_raster(data = df_hs, aes(x = x, y = y, fill = hs), alpha = 0.45, show.legend = FALSE) +
    scale_fill_gradient(low = "grey20", high = "white") +
    ggnewscale::new_scale_fill() +
    geom_raster(data = df_elev, aes(x = x, y = y, fill = elev_m), alpha = 0.85) +
    scale_fill_viridis_c(name = "Elevation\n(m a.s.l.)", option = "terrain") +
    coord_equal() +
    labs(
      title    = "Elevation Distribution over Hillshade: Tigris River Valley near Hevsel Gardens",
      subtitle = "Diyarbakir, Turkiye | Projected CRS: EPSG:32637 (UTM Zone 37N)",
      x = "Easting (m)", y = "Northing (m)",
      caption  = "Source: SRTM-derived DEM processed in R (terra). Illumination: azimuth 315 deg, altitude 40 deg."
    ) +
    theme_acad
} else {
  p_elev <- ggplot(df_elev, aes(x = x, y = y, fill = elev_m)) +
    geom_raster() +
    scale_fill_viridis_c(name = "Elevation\n(m a.s.l.)", option = "terrain") +
    coord_equal() +
    labs(
      title    = "Elevation Distribution: Tigris River Valley near Hevsel Gardens",
      subtitle = "Diyarbakir, Turkiye | Projected CRS: EPSG:32637 (UTM Zone 37N)",
      x = "Easting (m)", y = "Northing (m)",
      caption  = "Source: SRTM-derived DEM processed in R (terra)."
    ) +
    theme_acad
}
p_elev <- add_map_decorations(p_elev)
save_pub_plot(p_elev, "01_elevation_map", width = 9.5, height = 6.5)

# Fig 2: Slope Map
p_slope <- ggplot(df_slp, aes(x = x, y = y, fill = slope_deg)) +
  geom_raster() +
  scale_fill_viridis_c(name = "Slope\n(deg)", option = "inferno", direction = -1) +
  coord_equal() +
  labs(
    title    = "Terrain Slope Map of the Hevsel-Tigris Valley Window",
    subtitle = "Diyarbakir, Turkiye | Quantitative inclination derived from DEM",
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra::terrain). Values in degrees."
  ) +
  theme_acad
p_slope <- add_map_decorations(p_slope)
save_pub_plot(p_slope, "02_slope_map", width = 9.5, height = 6.5)

# Fig 3: TPI & TRI Maps
p_tpi <- ggplot(df_tpi, aes(x = x, y = y, fill = tpi_m)) +
  geom_raster() +
  scale_fill_gradient2(name = "TPI (m)", low = "#2166AC", mid = "#F7F7F7", high = "#B2182B", midpoint = 0) +
  coord_equal() +
  labs(
    title   = "Topographic Position Index (5x5 Window)",
    subtitle = "Hevsel-Tigris Valley, Diyarbakir | EPSG:32637",
    x = "Easting (m)", y = "Northing (m)"
  ) +
  theme_acad
p_tpi <- add_map_decorations(p_tpi)

p_tri <- ggplot(df_tri, aes(x = x, y = y, fill = tri_m)) +
  geom_raster() +
  scale_fill_viridis_c(name = "TRI (m)", option = "mako") +
  coord_equal() +
  labs(
    title    = "Terrain Ruggedness Index",
    subtitle = "Hevsel-Tigris Valley, Diyarbakir | EPSG:32637",
    x = "Easting (m)", y = "Northing (m)"
  ) +
  theme_acad
p_tri <- add_map_decorations(p_tri)

if (requireNamespace("gridExtra", quietly = TRUE)) {
  p_tpi_tri <- gridExtra::arrangeGrob(p_tpi, p_tri, ncol = 2)
  save_pub_plot(p_tpi_tri, "03_tpi_tri_panel", width = 13.5, height = 6.0)
} else {
  save_pub_plot(p_tpi, "03a_tpi_map", width = 9.0, height = 6.2)
  save_pub_plot(p_tri, "03b_tri_map", width = 9.0, height = 6.2)
}

# Fig 4: Aspect Class Distribution
p_aspect <- ggplot(aspect_tbl, aes(x = factor(Aspect_Class, levels = aspect_labels), y = Area_pct, fill = Area_pct)) +
  geom_col(show.legend = FALSE) +
  scale_fill_viridis_c(option = "cividis") +
  labs(
    title    = "Aspect Class Area Share in the Study Window",
    subtitle = "Nine directional categories (Flat, N, NE, E, SE, S, SW, W, NW)",
    x = "Aspect Category", y = "Area Share (%)",
    caption  = "Source: R (terra::terrain)."
  ) +
  theme_acad
save_pub_plot(p_aspect, "04_aspect_distribution", width = 8.5, height = 5.5)

# Fig 5: Spearman Correlation Heatmap
cor_long <- as.data.frame(as.table(cor_spearman))
names(cor_long) <- c("Var1", "Var2", "Rho")

p_cor <- ggplot(cor_long, aes(x = Var1, y = Var2, fill = Rho)) +
  geom_tile(color = "white") +
  geom_text(aes(label = sprintf("%.2f", Rho)), size = 3.5) +
  scale_fill_gradient2(limits = c(-1, 1), low = "#2166AC", mid = "white", high = "#B2182B") +
  coord_fixed() +
  labs(
    title    = "Spearman Rank Correlation Matrix of Geomorphometric Variables",
    subtitle = paste0("Random sample n = ", nrow(samp_df), " valid cells"),
    x = NULL, y = NULL,
    caption  = "Source: R stats::cor (Spearman)."
  ) +
  theme_acad +
  theme(axis.text.x = element_text(angle = 30, hjust = 1))
save_pub_plot(p_cor, "05_spearman_correlation", width = 7.5, height = 6.5)

# Fig 6: Cross-Valley Profile (terra::extract + crds fix)
mid_y <- (ext_utm$ymin + ext_utm$ymax) / 2
n_pts <- 200
prof_pts <- vect(
  cbind(
    x = seq(ext_utm$xmin, ext_utm$xmax, length.out = n_pts),
    y = rep(mid_y, n_pts)
  ),
  crs = crs(dem_utm)
)
prof_vals   <- terra::extract(dem_utm, prof_pts, ID = FALSE)
prof_coords <- crds(prof_pts)

prof_df <- data.frame(
  x           = prof_coords[, 1],
  y           = prof_coords[, 2],
  Elevation_m = prof_vals[[1]]
)
prof_df$Dist_km <- (prof_df$x - min(prof_df$x, na.rm = TRUE)) / 1000
prof_df <- prof_df[is.finite(prof_df$Elevation_m), ]

if (nrow(prof_df) > 1) {
  p_prof <- ggplot(prof_df, aes(x = Dist_km, y = Elevation_m)) +
    geom_line(linewidth = 0.9, color = "#1B4F72") +
    labs(
      title    = "Representative West-East Cross-Valley Elevation Profile",
      subtitle = "Hevsel Gardens - Tigris River Valley transect (EPSG:32637)",
      x = "Distance Along Transect (km)", y = "Elevation (m a.s.l.)",
      caption  = "Source: R (terra::extract)."
    ) +
    theme_acad
  save_pub_plot(p_prof, "06_valley_profile_WE", width = 9.0, height = 5.2)
}

# -------------------------------------------------------------------------
# 6. Export Academic Excel Workbook (.xlsx)
# -------------------------------------------------------------------------
wb <- createWorkbook()

add_sheet_df <- function(sheet_name, df, row_names = FALSE) {
  addWorksheet(wb, sheet_name)
  writeData(wb, sheet_name, df, rowNames = row_names)
  addStyle(
    wb, sheet_name,
    createStyle(textDecoration = "bold", fgFill = "#D9E1F2", border = "Bottom"),
    rows = 1, cols = seq_len(ncol(df) + ifelse(row_names, 1, 0)), gridExpand = TRUE
  )
  setColWidths(wb, sheet_name, cols = seq_len(ncol(df) + ifelse(row_names, 1, 0)), widths = "auto")
}

add_sheet_df("Summary_Stats", stats_df)
add_sheet_df("Aspect_Classes", aspect_tbl)
add_sheet_df("TPI_Classes", tpi_tbl)
add_sheet_df("Spearman_Corr", as.data.frame(cor_spearman), row_names = TRUE)
add_sheet_df("Pearson_Corr",  as.data.frame(cor_pearson),  row_names = TRUE)
add_sheet_df("Profile_WE",    prof_df[, c("Dist_km", "Elevation_m")])

xlsx_path <- file.path(tbl_dir, "Hevsel_Tigris_Geomorphometry_Summary.xlsx")
saveWorkbook(wb, xlsx_path, overwrite = TRUE)

# -------------------------------------------------------------------------
# 7. Open Results in New Window (OS Folder + R Graphics Window)
# -------------------------------------------------------------------------
if (interactive()) {
  try(dev.new(width = 9.5, height = 6.5), silent = TRUE)
  print(p_elev)
}

if (.Platform$OS.type == "windows") {
  shell.exec(out_root)
} else if (Sys.info()["sysname"] == "Darwin") {
  system2("open", out_root)
}

message("Done. Outputs saved to: ", out_root)