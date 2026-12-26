suppressPackageStartupMessages({
  library(terra)
  library(sf)
  library(openxlsx)
})

stage_dir <- file.path(getwd(), "Stage02_DEM_Preparation")
raw_dir   <- file.path(stage_dir, "data_raw")
out_dir   <- file.path(stage_dir, "outputs")
dir.create(raw_dir, showWarnings = FALSE, recursive = TRUE)
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

orig_tif   <- file.path(raw_dir, "SRTM_Original.tif")
hevsel_tif <- file.path(out_dir, "SRTM_Hevsel_30m.tif")

aoi_sf <- st_as_sfc(
  st_bbox(c(xmin = 40.24, ymin = 37.88, xmax = 40.31, ymax = 37.94), crs = 4326)
) |> st_as_sf()

# ??nternetten indirme denemesi (src = "aws" en kararl?? se??enek)
dem_orig <- NULL
if (requireNamespace("elevatr", quietly = TRUE)) {
  dem_orig <- tryCatch({
    r <- elevatr::get_elev_raster(
      locations = aoi_sf,
      z         = 12,
      src       = "aws",
      clip      = "bbox",
      verbose   = FALSE
    )
    rast(r)
  }, error = function(e) {
    message("elevatr indirme hatas??: ", e$message)
    NULL
  })
}

# E??er a??/API hi?? izin vermezse yaln??zca kod testi i??in sentetik 30 m vadi y??zeyi ??ret
is_synthetic <- FALSE
if (is.null(dem_orig)) {
  message("??nternetten veri ??ekilemedi; yaln??zca pipeline testi i??in sentetik DEM ??retiliyor.")
  is_synthetic <- TRUE
  tmpl_utm <- rast(
    xmin = 590000, xmax = 596000,
    ymin = 4192000, ymax = 4198000,
    resolution = 30,
    crs = "EPSG:32637"
  )
  xy <- crds(tmpl_utm, df = TRUE)
  # Dicle vadisi k??vr??m??n?? and??ran basit test y??zeyi (yay??nda kullan??lmaz)
  valley_profile <- 560 + 85 * (1 - exp(-((xy$x - 593000) / 1400)^2)) +
    0.008 * (xy$y - 4195000) + 12 * sin(xy$x / 500) * cos(xy$y / 600)
  dem_orig <- setValues(tmpl_utm, valley_profile)
}

if (is.na(crs(dem_orig)) || crs(dem_orig) == "") {
  crs(dem_orig) <- "EPSG:4326"
}
names(dem_orig) <- "elevation_m"
writeRaster(dem_orig, orig_tif, overwrite = TRUE)

# 30 m UTM Zone 37N hizalama
aoi_utm <- project(vect(aoi_sf), "EPSG:32637")
dem_utm <- if (same.crs(dem_orig, "EPSG:32637")) dem_orig else project(dem_orig, "EPSG:32637", method = "bilinear")
dem_crop <- if (is_synthetic) dem_utm else crop(dem_utm, aoi_utm)

tmpl_30m <- rast(ext = ext(dem_crop), resolution = c(30, 30), crs = "EPSG:32637")
dem_30m  <- resample(dem_crop, tmpl_30m, method = "bilinear")
names(dem_30m) <- "elevation_m"
writeRaster(dem_30m, hevsel_tif, overwrite = TRUE)

# Kalite kontrol tablosu
n_tot <- ncell(dem_30m)
n_na  <- global(is.na(dem_30m), "sum", na.rm = TRUE)[1, 1]
qc_df <- data.frame(
  Source_Type   = ifelse(is_synthetic, "SYNTHETIC_TEST_ONLY", "elevatr_AWS"),
  CRS           = "EPSG:32637",
  Res_X_m       = round(res(dem_30m)[1], 2),
  Res_Y_m       = round(res(dem_30m)[2], 2),
  Total_Cells   = n_tot,
  Missing_Cells = n_na,
  Min_m         = round(global(dem_30m, "min", na.rm = TRUE)[1, 1], 2),
  Max_m         = round(global(dem_30m, "max", na.rm = TRUE)[1, 1], 2),
  Mean_m        = round(global(dem_30m, "mean", na.rm = TRUE)[1, 1], 2),
  SD_m          = round(global(dem_30m, "sd", na.rm = TRUE)[1, 1], 2)
)

wb <- createWorkbook()
addWorksheet(wb, "DEM_QC")
writeData(wb, "DEM_QC", qc_df)
saveWorkbook(wb, file.path(out_dir, "DEM_QC_Table.xlsx"), overwrite = TRUE)

print(qc_df)
if (.Platform$OS.type == "windows") shell.exec(out_dir)