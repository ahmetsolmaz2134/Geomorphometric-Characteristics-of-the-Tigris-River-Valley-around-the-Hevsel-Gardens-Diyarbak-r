suppressPackageStartupMessages({
  library(terra)
  library(sf)
  library(elevatr)
})

dir.create("data_interim", showWarnings = FALSE, recursive = TRUE)

aoi_sf <- st_as_sfc(
  st_bbox(c(xmin = 40.24, ymin = 37.88, xmax = 40.31, ymax = 37.94), crs = 4326)
) |> st_as_sf()

dem_utm <- tryCatch({
  dem_raw <- get_elev_raster(locations = aoi_sf, z = 12, clip = "bbox", verbose = FALSE)
  dem_r   <- rast(dem_raw)
  rm(dem_raw)
  project(dem_r, "EPSG:32637", method = "bilinear")
}, error = function(e) {
  message("Otomatik DEM indirme ba??ar??s??z, yerel .tif se??in: ", e$message)
  dem_r   <- rast(file.choose())
  aoi_utm <- project(vect(aoi_sf), "EPSG:32637")
  dem_c   <- crop(dem_r, aoi_utm)
  project(dem_c, "EPSG:32637", method = "bilinear")
})

names(dem_utm) <- "elev_m"
writeRaster(dem_utm, "data_interim/dem_hevsel_32637.tif", overwrite = TRUE)
gc()
print(dem_utm)