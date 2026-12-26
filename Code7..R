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
out_dir   <- file.path(getwd(), paste0("Stage05_Aspect_Analysis_", run_stamp))
fig_dir   <- file.path(out_dir, "figures")
tbl_dir   <- file.path(out_dir, "tables")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

# -------------------------------------------------------------------------
# 2. Aspect Raster & 9-Class Orientation (Flat + 4 Cardinal + 4 Intercardinal)
# -------------------------------------------------------------------------
slope_deg  <- terrain(dem, v = "slope", unit = "degrees")
aspect_deg <- terrain(dem, v = "aspect", unit = "degrees")
names(aspect_deg) <- "aspect_deg"

aspect_rcl <- matrix(c(
  -Inf,   0,     0,
  0,   22.5,  1,
  22.5,  67.5,  2,
  67.5, 112.5,  3,
  112.5, 157.5,  4,
  157.5, 202.5,  5,
  202.5, 247.5,  6,
  247.5, 292.5,  7,
  292.5, 337.5,  8,
  337.5, Inf,    1
), ncol = 3, byrow = TRUE)

aspect_cls <- classify(aspect_deg, rcl = aspect_rcl, include.lowest = TRUE)
aspect_cls <- ifel(is.na(slope_deg) | slope_deg <= 2, 0, aspect_cls)

aspect_meta <- data.frame(
  Code        = 0:8,
  Aspect_Class = c("Flat", "North (N)", "Northeast (NE)", "East (E)", "Southeast (SE)",
                   "South (S)", "Southwest (SW)", "West (W)", "Northwest (NW)"),
  Orientation_Type = c("Flat (Slope <= 2 deg)",
                       "Cardinal", "Intercardinal", "Cardinal", "Intercardinal",
                       "Cardinal", "Intercardinal", "Cardinal", "Intercardinal"),
  Azimuth_Range_deg = c("NA", "337.5-22.5", "22.5-67.5", "67.5-112.5", "112.5-157.5",
                        "157.5-202.5", "202.5-247.5", "247.5-292.5", "292.5-337.5"),
  stringsAsFactors = FALSE
)

# -------------------------------------------------------------------------
# 3. Area & Percentage Distribution Table
# -------------------------------------------------------------------------
cell_area_ha <- prod(res(dem)) / 10000

freq_df <- as.data.frame(freq(aspect_cls))
freq_df <- freq_df[!is.na(freq_df$value), ]
tot_cells <- sum(freq_df$count)

aspect_tbl <- aspect_meta |>
  left_join(freq_df, by = c("Code" = "value")) |>
  mutate(
    Cell_Count = ifelse(is.na(count), 0L, as.integer(count)),
    Area_ha    = round(Cell_Count * cell_area_ha, 2),
    Area_km2   = round(Cell_Count * prod(res(dem)) / 1e6, 3),
    Area_pct   = round(100 * Cell_Count / tot_cells, 2)
  ) |>
  select(Code, Aspect_Class, Orientation_Type, Azimuth_Range_deg, Cell_Count, Area_ha, Area_km2, Area_pct)

writeRaster(aspect_cls, file.path(out_dir, "Aspect_Classes_30m.tif"), overwrite = TRUE)

# -------------------------------------------------------------------------
# 4. Academic Maps & Chart (North Arrow + 1 km Scale Bar)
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

aspect_colors <- c(
  "Flat"           = "#D9D9D9",
  "North (N)"      = "#1B4F72",
  "Northeast (NE)" = "#2E86C1",
  "East (E)"       = "#16A085",
  "Southeast (SE)" = "#7DCEA0",
  "South (S)"      = "#F4D03F",
  "Southwest (SW)" = "#E67E22",
  "West (W)"       = "#C0392B",
  "Northwest (NW)" = "#884EA0"
)

df_asp <- as.data.frame(aspect_cls, xy = TRUE, na.rm = TRUE)
names(df_asp)[3] <- "Code"
df_asp$Aspect_Class <- factor(
  aspect_meta$Aspect_Class[match(df_asp$Code, aspect_meta$Code)],
  levels = aspect_meta$Aspect_Class
)

p_asp_map <- ggplot(df_asp, aes(x = x, y = y, fill = Aspect_Class)) +
  geom_raster() +
  scale_fill_manual(name = "Aspect Class", values = aspect_colors, drop = FALSE) +
  coord_equal() +
  labs(
    title    = "Classified Aspect Map: Hevsel Gardens - Tigris River Valley",
    subtitle = "Diyarbakir, Turkiye | Flat (slope <= 2 deg) + 8 orientation classes | EPSG:32637",
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra::terrain & classify). Aspect azimuths measured clockwise from North."
  ) +
  theme_acad
p_asp_map <- add_decorations(p_asp_map)
save_fig(p_asp_map, "01_aspect_classified_map")

p_asp_bar <- ggplot(aspect_tbl, aes(x = factor(Aspect_Class, levels = aspect_meta$Aspect_Class),
                                    y = Area_pct, fill = Aspect_Class)) +
  geom_col(show.legend = FALSE) +
  geom_text(aes(label = sprintf("%.1f%%", Area_pct)), vjust = -0.35, size = 3.3, fontface = "bold") +
  scale_fill_manual(values = aspect_colors, drop = FALSE) +
  expand_limits(y = max(aspect_tbl$Area_pct, na.rm = TRUE) * 1.15) +
  labs(
    title    = "Aspect Class Area Share in the Hevsel - Tigris Study Window",
    subtitle = "Percentage distribution across Flat, Cardinal, and Intercardinal orientations",
    x = "Aspect Class", y = "Area Share (%)",
    caption  = sprintf("Total analyzed area: %.2f km2 (30 m SRTM-derived DEM).", sum(aspect_tbl$Area_km2))
  ) +
  theme_acad +
  theme(axis.text.x = element_text(angle = 25, hjust = 1))
save_fig(p_asp_bar, "02_aspect_classification_chart", w = 9.5, h = 5.8)

# -------------------------------------------------------------------------
# 5. Export Excel Workbook (.xlsx)
# -------------------------------------------------------------------------
wb <- createWorkbook()
addWorksheet(wb, "Aspect_Distribution")
writeData(wb, "Aspect_Distribution", aspect_tbl)
addStyle(
  wb, "Aspect_Distribution",
  createStyle(textDecoration = "bold", fgFill = "#D9E1F2", border = "Bottom"),
  rows = 1, cols = seq_len(ncol(aspect_tbl)), gridExpand = TRUE
)
setColWidths(wb, "Aspect_Distribution", cols = seq_len(ncol(aspect_tbl)), widths = "auto")

xlsx_path <- file.path(tbl_dir, "Stage05_Aspect_Summary.xlsx")
saveWorkbook(wb, xlsx_path, overwrite = TRUE)

# -------------------------------------------------------------------------
# 6. Open New Windows & Print Summary
# -------------------------------------------------------------------------
if (interactive()) {
  try(dev.new(width = 9.5, height = 6.5), silent = TRUE)
  print(p_asp_map)
}
if (.Platform$OS.type == "windows") shell.exec(out_dir)

print(aspect_tbl[, c("Aspect_Class", "Orientation_Type", "Area_ha", "Area_pct")])
message("Stage 5 (Aspect Analysis) complete: ", out_dir)