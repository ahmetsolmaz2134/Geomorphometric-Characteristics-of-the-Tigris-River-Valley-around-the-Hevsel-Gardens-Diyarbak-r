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
out_dir   <- file.path(getwd(), paste0("Stage08_TRI_Analysis_", run_stamp))
fig_dir   <- file.path(out_dir, "figures")
tbl_dir   <- file.path(out_dir, "tables")
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

# -------------------------------------------------------------------------
# 2. TRI Calculation (terra::terrain)
# -------------------------------------------------------------------------
tri_rast <- terrain(dem, v = "TRI")
names(tri_rast) <- "tri_m"
writeRaster(tri_rast, file.path(out_dir, "TRI_30m.tif"), overwrite = TRUE)

slope_deg <- terrain(dem, v = "slope", unit = "degrees")

# -------------------------------------------------------------------------
# 3. Ruggedness Classes & Descriptive Statistics
# -------------------------------------------------------------------------
tri_rcl <- matrix(c(
  -Inf,  80, 1,
  80, 116, 2,
  116, 161, 3,
  161, 239, 4,
  239, Inf, 5
), ncol = 3, byrow = TRUE)

tri_cls <- classify(tri_rast, rcl = tri_rcl, include.lowest = TRUE)

tri_meta <- data.frame(
  Code          = 1:5,
  Rugged_Class  = c("Level", "Nearly Level", "Moderately Rugged", "Rugged", "Highly Rugged"),
  Range_m       = c("<= 80", "80-116", "116-161", "161-239", "> 239"),
  stringsAsFactors = FALSE
)

vals <- values(tri_rast, mat = FALSE)
vals <- vals[is.finite(vals)]
cell_area_ha <- prod(res(dem)) / 10000

stats_df <- data.frame(
  Metric      = c("Minimum TRI", "Maximum TRI", "Mean TRI", "Median TRI",
                  "Standard Deviation", "IQR", "Q25", "Q75"),
  Value_m     = round(c(
    min(vals), max(vals), mean(vals), median(vals),
    sd(vals), IQR(vals), quantile(vals, 0.25), quantile(vals, 0.75)
  ), 3),
  Valid_Cells = rep(length(vals), 8),
  Area_km2    = rep(round(length(vals) * prod(res(dem)) / 1e6, 3), 8)
)

freq_df <- as.data.frame(freq(tri_cls))
freq_df <- freq_df[!is.na(freq_df$value), ]

cls_df <- tri_meta |>
  left_join(freq_df, by = c("Code" = "value")) |>
  mutate(
    Cell_Count = ifelse(is.na(count), 0L, as.integer(count)),
    Area_ha    = round(Cell_Count * cell_area_ha, 2),
    Area_km2   = round(Cell_Count * prod(res(dem)) / 1e6, 3),
    Area_pct   = round(100 * Cell_Count / sum(freq_df$count), 2)
  ) |>
  select(Code, Rugged_Class, Range_m, Cell_Count, Area_ha, Area_km2, Area_pct)

# Low vs. High ruggedness comparison (bottom vs. top slope quartiles as proxy)
slp_v <- values(slope_deg, mat = FALSE)
tri_v <- values(tri_rast, mat = FALSE)
ok    <- is.finite(slp_v) & is.finite(tri_v)
slp_v <- slp_v[ok]
tri_v <- tri_v[ok]

q25_s <- quantile(slp_v, 0.25)
q75_s <- quantile(slp_v, 0.75)

grp_vec <- ifelse(slp_v <= q25_s, "Low-Slope / Low-Ruggedness Proxy (<=Q25 Slope)",
                  ifelse(slp_v >= q75_s, "High-Slope / High-Ruggedness Proxy (>=Q75 Slope)", "Mid"))

comp_df <- data.frame(Group = grp_vec, TRI_m = tri_v) |>
  filter(Group != "Mid")

grp_summary <- comp_df |>
  group_by(Group) |>
  summarise(
    N_Cells    = n(),
    Area_ha    = round(n() * cell_area_ha, 2),
    Mean_TRI   = round(mean(TRI_m), 2),
    SD_TRI     = round(sd(TRI_m), 2),
    Median_TRI = round(median(TRI_m), 2),
    IQR_TRI    = round(IQR(TRI_m), 2),
    .groups = "drop"
  )

low_tri  <- comp_df$TRI_m[comp_df$Group == "Low-Slope / Low-Ruggedness Proxy (<=Q25 Slope)"]
high_tri <- comp_df$TRI_m[comp_df$Group == "High-Slope / High-Ruggedness Proxy (>=Q75 Slope)"]

mw_test   <- wilcox.test(high_tri, low_tri)
pooled_sd <- sqrt(((length(high_tri) - 1) * var(high_tri) + (length(low_tri) - 1) * var(low_tri)) /
                    (length(high_tri) + length(low_tri) - 2))
cohens_d  <- (mean(high_tri) - mean(low_tri)) / pooled_sd

comp_test_df <- data.frame(
  Comparison     = "High-Slope Proxy (>=Q75) vs. Low-Slope Proxy (<=Q25)",
  Mean_Diff_m    = round(mean(high_tri) - mean(low_tri), 2),
  Median_Diff_m  = round(median(high_tri) - median(low_tri), 2),
  Cohens_d       = round(cohens_d, 3),
  Mann_Whitney_W = as.numeric(mw_test$statistic),
  p_value        = signif(mw_test$p.value, 4)
)

# -------------------------------------------------------------------------
# 4. Academic Maps & Histogram (North Arrow + 1 km Scale Bar)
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

# 4a. Continuous TRI Map
df_tri <- as.data.frame(tri_rast, xy = TRUE, na.rm = TRUE)
names(df_tri)[3] <- "tri_m"

p_tri <- ggplot(df_tri, aes(x = x, y = y, fill = tri_m)) +
  geom_raster() +
  scale_fill_viridis_c(name = "TRI (m)", option = "mako", direction = -1) +
  coord_equal() +
  labs(
    title    = "Terrain Ruggedness Index (TRI): Hevsel Gardens - Tigris River Valley",
    subtitle = "Diyarbakir, Turkiye | 30 m SRTM-derived DEM, EPSG:32637",
    x = "Easting (m)", y = "Northing (m)",
    caption  = sprintf("Source: R (terra::terrain). Mean = %.2f m, Median = %.2f m.", mean(vals), median(vals))
  ) +
  theme_acad
p_tri <- add_decorations(p_tri)
save_fig(p_tri, "01_tri_continuous_map")

# 4b. Classified TRI Map
df_tri_c <- as.data.frame(tri_cls, xy = TRUE, na.rm = TRUE)
names(df_tri_c)[3] <- "Code"
df_tri_c$Rugged_Class <- factor(
  tri_meta$Rugged_Class[match(df_tri_c$Code, tri_meta$Code)],
  levels = tri_meta$Rugged_Class
)

p_tri_c <- ggplot(df_tri_c, aes(x = x, y = y, fill = Rugged_Class)) +
  geom_raster() +
  scale_fill_viridis_d(name = "Ruggedness Class", option = "rocket", direction = -1, drop = FALSE) +
  coord_equal() +
  labs(
    title    = "Classified Terrain Ruggedness Map",
    subtitle = "Hevsel - Tigris Valley, Diyarbakir | Five TRI classes",
    x = "Easting (m)", y = "Northing (m)",
    caption  = "Source: R (terra::classify). Area shares reported in Excel workbook."
  ) +
  theme_acad
p_tri_c <- add_decorations(p_tri_c)
save_fig(p_tri_c, "02_tri_classified_map")

# 4c. TRI Histogram
df_hist <- data.frame(tri_m = vals)
p_hist <- ggplot(df_hist, aes(x = tri_m)) +
  geom_histogram(bins = 45, fill = "#2C7BB6", color = "white", linewidth = 0.25) +
  geom_vline(xintercept = mean(vals),   color = "#D7191C", linetype = "dashed", linewidth = 1) +
  geom_vline(xintercept = median(vals), color = "#1A9641", linetype = "solid",  linewidth = 1) +
  labs(
    title    = "Frequency Distribution of TRI in the Hevsel - Tigris Study Window",
    subtitle = sprintf("Dashed: Mean (%.2f m) | Solid: Median (%.2f m) | Cohen's d = %.2f",
                       mean(vals), median(vals), cohens_d),
    x = "TRI (m)", y = "Cell Frequency (n)",
    caption  = "Source: R (terra::terrain)."
  ) +
  theme_acad
save_fig(p_hist, "03_tri_histogram", w = 9.0, h = 5.5)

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
add_sheet("TRI_Classes", cls_df)
add_sheet("Zone_Comparison", grp_summary)
add_sheet("MW_Effect_Size", comp_test_df)

xlsx_path <- file.path(tbl_dir, "Stage08_TRI_Summary.xlsx")
saveWorkbook(wb, xlsx_path, overwrite = TRUE)

# -------------------------------------------------------------------------
# 6. Open New Windows & Print Summary
# -------------------------------------------------------------------------
if (interactive()) {
  try(dev.new(width = 9.5, height = 6.5), silent = TRUE)
  print(p_tri_c)
}
if (.Platform$OS.type == "windows") shell.exec(out_dir)

print(stats_df)
print(cls_df[, c("Rugged_Class", "Area_ha", "Area_pct")])
message("Stage 8 (TRI Analysis) complete: ", out_dir)