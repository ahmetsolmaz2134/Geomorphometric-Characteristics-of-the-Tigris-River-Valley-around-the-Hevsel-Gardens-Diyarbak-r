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
out_dir   <- file.path(getwd(), paste0("Stage10_Drainage_Hydrography_", run_stamp))
fig_dir   <- file.path(out_dir, "figures")
tbl_dir   <- file.path(out_dir, "tables")
wbt_dir   <- file.path(out_dir, "wbt_work")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(wbt_dir, recursive = TRUE, showWarnings = FALSE)

# -------------------------------------------------------------------------
# 2. Depression Check, Conditioning, Flow Direction & Accumulation
# -------------------------------------------------------------------------
raw_min <- global(dem, "min", na.rm = TRUE)[1, 1]
raw_max <- global(dem, "max", na.rm = TRUE)[1, 1]
raw_na  <- global(is.na(dem), "sum", na.rm = TRUE)[1, 1]

dem_in_tif <- file.path(wbt_dir, "dem_input.tif")
writeRaster(dem, dem_in_tif, overwrite = TRUE)

used_engine <- "terra_fallback"
flow_acc    <- NULL
flow_dir    <- NULL
dem_cond    <- dem

if (requireNamespace("whitebox", quietly = TRUE)) {
  wbt_ok <- tryCatch({
    exe_path <- whitebox::wbt_exe_path()
    !is.null(exe_path) && file.exists(exe_path)
  }, error = function(e) FALSE)
  
  if (wbt_ok) {
    cond_tif <- file.path(wbt_dir, "dem_breached.tif")
    fdir_tif <- file.path(wbt_dir, "d8_pointer.tif")
    facc_tif <- file.path(wbt_dir, "d8_accum.tif")
    
    res_wbt <- tryCatch({
      whitebox::wbt_breach_depressions_least_cost(
        dem = dem_in_tif, output = cond_tif, dist = 5, fill = TRUE
      )
      whitebox::wbt_d8_pointer(dem = cond_tif, output = fdir_tif)
      whitebox::wbt_d8_flow_accumulation(
        input = fdir_tif, output = facc_tif, out_type = "cells"
      )
      TRUE
    }, error = function(e) {
      message("Whitebox adimi basarisiz, terra yedegine geciliyor: ", e$message)
      FALSE
    })
    
    if (res_wbt && file.exists(facc_tif)) {
      dem_cond    <- rast(cond_tif)
      flow_dir    <- rast(fdir_tif)
      flow_acc    <- rast(facc_tif)
      used_engine <- "whitebox_D8"
    }
  }
}

# Fallback flow accumulation approximation if Whitebox is unavailable
if (is.null(flow_acc)) {
  w_fill   <- matrix(1, nrow = 3, ncol = 3)
  w_fill[2, 2] <- 0
  neigh_min <- focal(dem, w = w_fill, fun = min, na.rm = TRUE)
  dem_cond  <- max(dem, neigh_min, na.rm = TRUE)
  
  # Slope-weighted upslope proxy (fallback only; document clearly)
  slp_r    <- terrain(dem_cond, v = "slope", unit = "radians")
  inv_slp  <- 1 / (tan(slp_r) + 0.05)
  flow_acc <- focal(inv_slp, w = matrix(1, 9, 9), fun = sum, na.rm = TRUE)
  names(flow_acc) <- "flow_acc_proxy"
}

dep_diff <- dem_cond - dem
dep_cells <- global(dep_diff > 0.01, "sum", na.rm = TRUE)[1, 1]
max_dep_m <- global(dep_diff, "max", na.rm = TRUE)[1, 1]

writeRaster(dem_cond, file.path(out_dir, "DEM_Conditioned_30m.tif"), overwrite = TRUE)
writeRaster(flow_acc, file.path(out_dir, "Flow_Accumulation_30m.tif"), overwrite = TRUE)

# -------------------------------------------------------------------------
# 3. Drainage Network Extraction (Documented Threshold)
# -------------------------------------------------------------------------
acc_vals <- values(flow_acc, mat = FALSE)
acc_vals <- acc_vals[is.finite(acc_vals)]

q95_thr   <- as.numeric(quantile(acc_vals, 0.95, na.rm = TRUE))
thr_cells <- max(150, round(q95_thr))

stream_rast <- ifel(flow_acc >= thr_cells, 1, NA)
names(stream_rast) <- "stream_net"
writeRaster(stream_rast, file.path(out_dir, "Drainage_Network_30m.tif"), overwrite = TRUE)

stream_cells <- global(!is.na(stream_rast), "sum", na.rm = TRUE)[1, 1]
cell_len_km  <- res(dem)[1] / 1000
stream_len_km <- round(stream_cells * cell_len_km, 3)

# -------------------------------------------------------------------------
# 4. Basin Boundary Check (Rectangular Window Is NOT Treated as a Basin)
# -------------------------------------------------------------------------
# Check if highest accumulation cell touches window boundary (proxy for open Tigris corridor)
acc_mat   <- as.matrix(flow_acc, wide = TRUE)
max_idx   <- which(acc_mat == max(acc_mat, na.rm = TRUE), arr.ind = TRUE)[1, ]
touches_edge <- (max_idx[1] %in% c(1L, nrow(acc_mat))) || (max_idx[2] %in% c(1L, ncol(acc_mat)))

window_area_km2 <- round(ncell(dem) * prod(res(dem)) / 1e6, 3)
defensible_basin <- FALSE
drainage_density_km_km2 <- NA_real_
basin_note <- paste(
  "Rectangular ~25 km2 AOI is NOT treated as a natural watershed.",
  if (touches_edge) {
    "Peak flow accumulation intersects AOI boundary (open Tigris valley corridor); drainage density is set to NA."
  } else {
    "Enclosed sub-catchment delineation still requires verified pour-point check outside automated window."
  }
)

hydro_summary <- data.frame(
  Engine                    = used_engine,
  AOI_Area_km2              = window_area_km2,
  Raw_NA_Cells              = as.numeric(raw_na),
  Conditioned_Cells_m       = as.numeric(dep_cells),
  Max_Depression_Fill_m     = round(as.numeric(max_dep_m), 2),
  Flow_Acc_Threshold_Cells  = as.numeric(thr_cells),
  Stream_Cells              = as.numeric(stream_cells),
  Estimated_Stream_Len_km   = stream_len_km,
  Defensible_Basin_Inside_AOI = defensible_basin,
  Drainage_Density_km_km2   = drainage_density_km_km2,
  Methodological_Note       = basin_note,
  stringsAsFactors          = FALSE
)

# -------------------------------------------------------------------------
# 5. Academic Maps (North Arrow + 1 km Scale Bar)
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

# 5a. Log10 Flow Accumulation Map
acc_log <- log10(clamp(flow_acc, lower = 1, values = TRUE))
df_acc  <- as.data.frame(acc_log, xy = TRUE, na.rm = TRUE)
names(df_acc)[3] <- "log10_acc"

p_acc <- ggplot(df_acc, aes(x = x, y = y, fill = log10_acc)) +
  geom_raster() +
  scale_fill_viridis_c(name = "log10(Flow Acc.)", option = "mako", direction = -1) +
  coord_equal() +
  labs(
    title    = "Flow Accumulation Surface: Hevsel Gardens - Tigris River Valley",
    subtitle = sprintf("Engine: %s | Rectangular AOI NOT treated as a natural watershed", used_engine),
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra / whitebox). Log10-transformed accumulation cells."
  ) +
  theme_acad
p_acc <- add_decorations(p_acc)
save_fig(p_acc, "01_flow_accumulation_log10")

# 5b. Extracted Drainage Network over Elevation
df_elev <- as.data.frame(dem_cond, xy = TRUE, na.rm = TRUE)
names(df_elev)[3] <- "elev_m"
df_str  <- as.data.frame(stream_rast, xy = TRUE, na.rm = TRUE)

p_net <- ggplot() +
  geom_raster(data = df_elev, aes(x = x, y = y, fill = elev_m)) +
  scale_fill_viridis_c(name = "Elevation\n(m a.s.l.)", option = "terrain", alpha = 0.85) +
  geom_raster(data = df_str, aes(x = x, y = y), fill = "#0033CC") +
  coord_equal() +
  labs(
    title    = "Extracted Drainage Network over Conditioned DEM",
    subtitle = sprintf("Threshold: >= %d cells | Approx. channel length: %.2f km | Dd: NA (no enclosed basin)",
                       thr_cells, stream_len_km),
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R hydrographic workflow. Drainage density omitted without verified watershed boundary."
  ) +
  theme_acad
p_net <- add_decorations(p_net)
save_fig(p_net, "02_drainage_network_map")

# -------------------------------------------------------------------------
# 6. Export Excel Workbook (.xlsx)
# -------------------------------------------------------------------------
wb <- createWorkbook()
addWorksheet(wb, "Hydro_Summary")
writeData(wb, "Hydro_Summary", hydro_summary)
addStyle(
  wb, "Hydro_Summary",
  createStyle(textDecoration = "bold", fgFill = "#D9E1F2", border = "Bottom"),
  rows = 1, cols = seq_len(ncol(hydro_summary)), gridExpand = TRUE
)
setColWidths(wb, "Hydro_Summary", cols = seq_len(ncol(hydro_summary)), widths = "auto")

saveWorkbook(wb, file.path(tbl_dir, "Stage10_Drainage_Summary.xlsx"), overwrite = TRUE)

# -------------------------------------------------------------------------
# 7. Open New Windows & Print Summary
# -------------------------------------------------------------------------
if (interactive()) {
  try(dev.new(width = 9.5, height = 6.5), silent = TRUE)
  print(p_net)
}
if (.Platform$OS.type == "windows") shell.exec(out_dir)

print(hydro_summary[, c("Engine", "Flow_Acc_Threshold_Cells", "Estimated_Stream_Len_km", "Drainage_Density_km_km2")])
message("Stage 10 (Drainage & Hydrography) complete: ", out_dir)