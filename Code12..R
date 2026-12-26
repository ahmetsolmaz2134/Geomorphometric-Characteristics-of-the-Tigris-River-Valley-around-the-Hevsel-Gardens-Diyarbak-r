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
dem       <- rast(dem_path)
slope_deg <- terrain(dem, v = "slope", unit = "degrees")

run_stamp <- format(Sys.time(), "%Y%m%d_%H%M%S")
out_dir   <- file.path(getwd(), paste0("Stage09_Valley_Morphometry_", run_stamp))
fig_dir   <- file.path(out_dir, "figures")
tbl_dir   <- file.path(out_dir, "tables")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

# -------------------------------------------------------------------------
# 2. Define 3 West-East Cross-Valley Transects (North, Center, South)
# -------------------------------------------------------------------------
ext_u <- ext(dem)
xr <- ext_u$xmax - ext_u$xmin
yr <- ext_u$ymax - ext_u$ymin

transect_specs <- data.frame(
  Transect = c("T1_North", "T2_Center", "T3_South"),
  y_coord  = c(
    ext_u$ymin + 0.75 * yr,
    ext_u$ymin + 0.50 * yr,
    ext_u$ymin + 0.25 * yr
  ),
  stringsAsFactors = FALSE
)

n_pts <- 250
prof_list <- list()
morph_list <- list()
line_list <- list()

for (i in seq_len(nrow(transect_specs))) {
  t_name <- transect_specs$Transect[i]
  y_val  <- transect_specs$y_coord[i]
  
  xs <- seq(ext_u$xmin + 0.02 * xr, ext_u$xmax - 0.02 * xr, length.out = n_pts)
  ys <- rep(y_val, n_pts)
  
  pts_v  <- vect(cbind(x = xs, y = ys), crs = crs(dem))
  line_v <- vect(cbind(x = c(min(xs), max(xs)), y = c(y_val, y_val)), type = "lines", crs = crs(dem))
  line_v$Transect <- t_name
  line_list[[i]] <- line_v
  
  ev <- terra::extract(dem, pts_v, ID = FALSE)[[1]]
  sv <- terra::extract(slope_deg, pts_v, ID = FALSE)[[1]]
  xy <- crds(pts_v)
  
  df_t <- data.frame(
    Transect    = t_name,
    x           = xy[, 1],
    y           = xy[, 2],
    Dist_m      = xy[, 1] - min(xy[, 1]),
    Dist_km     = (xy[, 1] - min(xy[, 1])) / 1000,
    Elevation_m = ev,
    Slope_deg   = sv
  )
  df_t <- df_t[is.finite(df_t$Elevation_m) & is.finite(df_t$Slope_deg), ]
  prof_list[[i]] <- df_t
  
  # Morphometric metrics
  min_idx    <- which.min(df_t$Elevation_m)
  min_elev   <- df_t$Elevation_m[min_idx]
  max_elev   <- max(df_t$Elevation_m)
  relief_m   <- max_elev - min_elev
  thalweg_km <- df_t$Dist_km[min_idx]
  
  # Valley floor width proxy: points within +10 m of thalweg elevation
  step_m     <- median(diff(df_t$Dist_m), na.rm = TRUE)
  floor_mask <- df_t$Elevation_m <= (min_elev + 10)
  floor_w_m  <- sum(floor_mask, na.rm = TRUE) * step_m
  
  west_df <- df_t[df_t$Dist_m < df_t$Dist_m[min_idx], ]
  east_df <- df_t[df_t$Dist_m > df_t$Dist_m[min_idx], ]
  
  w_mean_slp <- if (nrow(west_df) > 0) mean(west_df$Slope_deg, na.rm = TRUE) else NA_real_
  e_mean_slp <- if (nrow(east_df) > 0) mean(east_df$Slope_deg, na.rm = TRUE) else NA_real_
  w_max_slp  <- if (nrow(west_df) > 0) max(west_df$Slope_deg, na.rm = TRUE)  else NA_real_
  e_max_slp  <- if (nrow(east_df) > 0) max(east_df$Slope_deg, na.rm = TRUE)  else NA_real_
  
  asym_ratio <- if (!is.na(w_mean_slp) && !is.na(e_mean_slp) && e_mean_slp > 0) {
    w_mean_slp / e_mean_slp
  } else {
    NA_real_
  }
  
  morph_list[[i]] <- data.frame(
    Transect               = t_name,
    Length_km              = round(max(df_t$Dist_km), 3),
    Min_Elev_m             = round(min_elev, 2),
    Max_Elev_m             = round(max_elev, 2),
    Valley_Relief_m        = round(relief_m, 2),
    Thalweg_Pos_km         = round(thalweg_km, 3),
    Valley_Floor_Width_m   = round(floor_w_m, 1),
    West_Slope_Mean_deg    = round(w_mean_slp, 2),
    West_Slope_Max_deg     = round(w_max_slp, 2),
    East_Slope_Mean_deg    = round(e_mean_slp, 2),
    East_Slope_Max_deg     = round(e_max_slp, 2),
    Slope_Asymmetry_W_to_E = round(asym_ratio, 3)
  )
}

all_prof_df <- bind_rows(prof_list)
morph_df    <- bind_rows(morph_list)
transect_lines_df <- bind_rows(lapply(seq_len(nrow(transect_specs)), function(i) {
  data.frame(
    Transect = transect_specs$Transect[i],
    x_start  = ext_u$xmin + 0.02 * xr,
    x_end    = ext_u$xmax - 0.02 * xr,
    y        = transect_specs$y_coord[i]
  )
}))

# -------------------------------------------------------------------------
# 3. Academic Maps & Profile Charts (North Arrow + 1 km Scale Bar)
# -------------------------------------------------------------------------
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

save_fig <- function(g, stem, w = 9.5, h = 6.2) {
  ggsave(file.path(fig_dir, paste0(stem, ".png")),  g, width = w, height = h, dpi = 300, bg = "white")
  ggsave(file.path(fig_dir, paste0(stem, ".tiff")), g, width = w, height = h, dpi = 300, compression = "lzw", bg = "white")
}

# 3a. Cross-Section Location Map
df_elev <- as.data.frame(dem, xy = TRUE, na.rm = TRUE)
names(df_elev)[3] <- "elev_m"

p_map <- ggplot(df_elev, aes(x = x, y = y, fill = elev_m)) +
  geom_raster() +
  scale_fill_viridis_c(name = "Elevation\n(m a.s.l.)", option = "terrain") +
  geom_segment(
    data = transect_lines_df,
    aes(x = x_start, xend = x_end, y = y, yend = y, color = Transect),
    inherit.aes = FALSE, linewidth = 1.2
  ) +
  geom_text(
    data = transect_lines_df,
    aes(x = x_start + 0.03 * xr, y = y + 0.028 * yr, label = Transect, color = Transect),
    inherit.aes = FALSE, fontface = "bold", size = 3.6, hjust = 0, show.legend = FALSE
  ) +
  scale_color_manual(values = c("T1_North" = "#E41A1C", "T2_Center" = "#1B4F72", "T3_South" = "#FF7F00")) +
  coord_equal() +
  labs(
    title    = "Cross-Valley Transect Locations: Hevsel Gardens - Tigris River Valley",
    subtitle = "Diyarbakir, Turkiye | Three representative West-East sections (EPSG:32637)",
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra). Profiles extracted at 250 equidistant stations per transect."
  ) +
  theme_acad
p_map <- add_decorations(p_map)
save_fig(p_map, "01_valley_transect_map", w = 9.5, h = 6.5)

# 3b. Cross-Valley Elevation Profiles (Faceted)
p_prof <- ggplot(all_prof_df, aes(x = Dist_km, y = Elevation_m, color = Transect)) +
  geom_line(linewidth = 1.0, show.legend = FALSE) +
  facet_wrap(~Transect, ncol = 1, scales = "free_y") +
  scale_color_manual(values = c("T1_North" = "#E41A1C", "T2_Center" = "#1B4F72", "T3_South" = "#FF7F00")) +
  labs(
    title    = "Cross-Valley Elevation Profiles (West to East)",
    subtitle = "Hevsel - Tigris Valley | Elevation sampled from 30 m SRTM-derived DEM",
    x = "Distance Along Transect (km)", y = "Elevation (m a.s.l.)",
    caption  = "Source: R (terra::extract)."
  ) +
  theme_acad
save_fig(p_prof, "02_valley_elevation_profiles", w = 9.2, h = 7.2)

# 3c. Comparative Transect Chart (Relief & Mean Flank Slopes)
slope_comp_df <- morph_df |>
  select(Transect, West_Slope_Mean_deg, East_Slope_Mean_deg) |>
  tidyr::pivot_longer(cols = -Transect, names_to = "Flank", values_to = "Mean_Slope_deg") |>
  mutate(Flank = ifelse(Flank == "West_Slope_Mean_deg", "West Flank", "East Flank"))

p_comp <- ggplot(slope_comp_df, aes(x = Transect, y = Mean_Slope_deg, fill = Flank)) +
  geom_col(position = position_dodge(width = 0.72), width = 0.65) +
  geom_text(aes(label = sprintf("%.1f deg", Mean_Slope_deg)),
            position = position_dodge(width = 0.72), vjust = -0.35, size = 3.2) +
  scale_fill_manual(values = c("West Flank" = "#2E86C1", "East Flank" = "#C0392B")) +
  expand_limits(y = max(slope_comp_df$Mean_Slope_deg, na.rm = TRUE) * 1.2) +
  labs(
    title    = "Comparison of West and East Valley-Flank Mean Slopes",
    subtitle = "Divided at the lowest elevation cell (thalweg proxy) on each transect",
    x = "Transect", y = "Mean Slope (degrees)",
    caption  = "Source: R (terra::terrain). Valley floor width and asymmetry reported in Excel."
  ) +
  theme_acad
save_fig(p_comp, "03_transect_slope_comparison", w = 8.8, h = 5.6)

# -------------------------------------------------------------------------
# 4. Export Excel Workbook (.xlsx)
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

add_sheet("Morphometry_Summary", morph_df)
add_sheet("All_Profiles_Data",   all_prof_df[, c("Transect", "Dist_km", "Elevation_m", "Slope_deg")])

xlsx_path <- file.path(tbl_dir, "Stage09_Valley_Morphometry_Summary.xlsx")
saveWorkbook(wb, xlsx_path, overwrite = TRUE)

# -------------------------------------------------------------------------
# 5. Open New Windows & Print Summary
# -------------------------------------------------------------------------
if (interactive()) {
  try(dev.new(width = 9.5, height = 6.5), silent = TRUE)
  print(p_map)
}
if (.Platform$OS.type == "windows") shell.exec(out_dir)

print(morph_df[, c("Transect", "Valley_Relief_m", "Valley_Floor_Width_m",
                   "West_Slope_Mean_deg", "East_Slope_Mean_deg", "Slope_Asymmetry_W_to_E")])
message("Stage 9 (Valley Morphometry) complete: ", out_dir)