# Geomorphometric Characteristics of the Tigris River Valley around the Hevsel Gardens, Diyarbakır, Türkiye: An R-Based Terrain Analysis

**Author:** Ahmet Solmaz  
**Research Area:** Hevsel Gardens – Tigris River Valley, Diyarbakır, Türkiye  
**Study Period:** Contemporary topographic and geomorphometric assessment  
**Primary Software:** R / RStudio  
**Primary Dataset:** NASA SRTM 1 Arc-Second Global DEM (approximately 30 m)  
**Project Status:** Under Development

---

## 1. Abstract

The Tigris River Valley around the Hevsel Gardens in Diyarbakır, southeastern Türkiye, represents a geomorphologically significant landscape characterized by fluvial processes, valley morphology, alluvial surfaces, and surrounding plateau topography.

This project aims to investigate the topographic and geomorphometric characteristics of a selected section of the Tigris River Valley surrounding the Hevsel Gardens using an entirely R-based analytical framework.

A high-resolution digital elevation model (DEM), derived from the NASA Shuttle Radar Topography Mission (SRTM) 1 Arc-Second Global dataset, will constitute the primary source of topographic information. The analysis will focus on elevation distribution, slope, aspect, terrain shading, local relief, Topographic Position Index (TPI), Terrain Ruggedness Index (TRI), and valley morphology.

Additional hydrological analyses will be conducted where the available DEM and drainage data permit reliable interpretation.

The methodological framework is designed to provide a reproducible and computationally efficient approach to local-scale geomorphometric investigation without requiring commercial GIS software.

The project will generate thematic maps, statistical tables, graphical outputs, and spatially explicit numerical indicators to support the interpretation of the geomorphological structure of the Tigris River Valley.

**Keywords:** Geomorphometry, Tigris River, Hevsel Gardens, Digital Elevation Model, SRTM, Terrain Analysis, Topographic Position Index, Terrain Ruggedness Index, Fluvial Geomorphology, R Programming.

---

## 2. Introduction

Geomorphometric analysis provides quantitative methods for examining the shape, structure, and spatial organization of the Earth's surface. Digital elevation models enable the derivation of terrain parameters that are essential for understanding landscape morphology, topographic variation, and geomorphological processes.

The Tigris River Valley in Diyarbakır constitutes an important geographical setting in southeastern Türkiye. The Hevsel Gardens, situated along the Tigris River, form part of a distinctive cultural and natural landscape associated with fluvial environments and the historical development of the Diyarbakır region.

The surrounding landscape includes a combination of valley floors, river terraces, slopes, and elevated plateau surfaces. These features provide an appropriate setting for investigating local-scale topographic and geomorphometric characteristics.

This project will employ quantitative terrain analysis to examine the spatial distribution of these landforms and their topographic properties.

Rather than investigating the entire Diyarbakır Basin, the research will concentrate on a geographically restricted area surrounding the Hevsel Gardens and the adjacent section of the Tigris River Valley.

This spatial limitation is intentional. It allows more detailed terrain analysis while maintaining manageable computational requirements.

---

## 3. Research Objectives

The principal objective is to characterize the geomorphometric structure of the Tigris River Valley around the Hevsel Gardens using reproducible R-based methods.

The specific objectives are:

1. To examine the spatial distribution of elevation within the selected study area.
2. To quantify terrain slope and aspect characteristics.
3. To investigate local relief and terrain ruggedness.
4. To identify relative topographic positions using the Topographic Position Index.
5. To evaluate terrain complexity using the Terrain Ruggedness Index.
6. To examine valley cross-sectional morphology.
7. To investigate the spatial organization of the drainage network.
8. To derive quantitative indicators describing local topographic structure.
9. To evaluate relationships among selected geomorphometric variables.
10. To develop a reproducible R-based workflow for local-scale geomorphometric research.

---

## 4. Study Area

### Hevsel Gardens – Tigris River Valley, Diyarbakır, Türkiye

The study area is located in the vicinity of the Hevsel Gardens and the Tigris River in Diyarbakır, southeastern Türkiye.

The research will focus on a selected section of the river valley, including:

- The Hevsel Gardens landscape.
- The adjacent Tigris River channel.
- Valley-floor surfaces.
- Surrounding valley slopes.
- Sections of the elevated plateau bordering the valley.

The initial spatial extent is planned as an approximately 5 × 5 km analysis window.

The final boundary will be adjusted after inspecting the DEM and geographical coverage to ensure that the principal valley features are represented.

The study area is intended to support a local-scale geomorphometric assessment rather than a complete reconstruction of the Tigris River Basin.

---

## 5. Data Sources

### 5.1. Digital Elevation Model

**Dataset:** NASA SRTM 1 Arc-Second Global

**Nominal spatial resolution:** Approximately 30 metres.

**Source:** NASA / USGS SRTM elevation data, accessed through a suitable data distribution service such as OpenTopography.

The DEM will be used to derive the primary topographic and geomorphometric parameters.

Planned applications include:

- Elevation analysis.
- Slope calculation.
- Aspect calculation.
- Hillshade generation.
- Local relief analysis.
- TPI calculation.
- TRI calculation.
- Valley cross-section analysis.
- DEM-derived hydrological analysis, where appropriate.

### 5.2. River Network Data

**Potential source:** OpenStreetMap.

River network information will be used as supplementary geographical data for examining the spatial relationship between the Tigris River and the surrounding terrain.

### 5.3. Study Area Boundary

A dedicated study-area polygon will be created and stored as a spatial vector dataset.

The polygon will define the geographical extent used for clipping and processing the DEM.

---

## 6. Methodology

The analytical workflow is divided into nine principal stages.

### Stage 1. Study Area Definition and DEM Preparation

The first stage will establish the geographical boundaries of the study area and prepare the elevation dataset.

Planned operations:

- Define the initial study-area extent.
- Create a spatial boundary polygon.
- Download the SRTM DEM.
- Inspect raster metadata and coordinate reference systems.
- Clip the DEM to the study area.
- Check missing and invalid elevation cells.
- Prepare the final analytical raster.

**Expected outputs:**

- Study-area boundary.
- Original DEM.
- Clipped DEM.
- DEM metadata and quality-control table.

### Stage 2. Elevation Analysis

Elevation analysis will be used to characterize the vertical structure of the study area.

Statistical parameters:

- Minimum elevation.
- Maximum elevation.
- Mean elevation.
- Median elevation.
- Standard deviation.
- Elevation range.
- Elevation-class area and percentage.

Elevation classes will be defined according to the observed topographic distribution.

**Expected outputs:**

- Elevation distribution map.
- Elevation-class map.
- Elevation histogram.
- Elevation statistics table.

### Stage 3. Slope and Aspect Analysis

Slope and aspect will be derived from the prepared DEM.

Slope analysis will quantify the inclination of the terrain, while aspect analysis will describe the orientation of slope surfaces.

Planned slope statistics:

- Minimum slope.
- Maximum slope.
- Mean slope.
- Median slope.
- Standard deviation.
- Percentage distribution of slope classes.

Aspect will be classified into the principal directional categories:

- Flat.
- North.
- Northeast.
- East.
- Southeast.
- South.
- Southwest.
- West.
- Northwest.

**Expected outputs:**

- Slope map.
- Slope-class distribution map.
- Aspect map.
- Slope histogram.
- Aspect-frequency graph.
- Statistical summary tables.

### Stage 4. Hillshade and Local Relief Analysis

Hillshade will be generated to improve the visual interpretation of terrain morphology.

Local relief will be calculated using the elevation difference between a focal neighbourhood and its surrounding terrain.

The neighbourhood size will be documented because local-relief measurements depend on the selected spatial scale.

**Expected outputs:**

- Hillshade map.
- Local relief map.
- Local relief statistics.
- Terrain visualization figures.

### Stage 5. Topographic Position Index (TPI)

The Topographic Position Index measures the relative elevation of a cell compared with the mean elevation of its surrounding neighbourhood.

Conceptually:

\[
TPI_i = z_i - \overline{z}_{neighbourhood}
\]

Where:

- \(z_i\) represents the elevation of the focal cell.
- \(\overline{z}_{neighbourhood}\) represents the mean elevation of the surrounding neighbourhood.

Positive TPI values generally indicate relatively elevated terrain positions, whereas negative values indicate relatively low positions.

Values close to zero represent terrain positions near the neighbourhood mean.

The classification will be interpreted in relation to the selected neighbourhood scale.

**Expected outputs:**

- TPI raster.
- TPI classification map.
- TPI frequency distribution.
- TPI statistical table.

### Stage 6. Terrain Ruggedness Index (TRI)

The Terrain Ruggedness Index will be used to quantify local variations in terrain elevation.

TRI provides an indication of terrain roughness by measuring elevation differences between a focal cell and its neighbouring cells.

The calculation method and neighbourhood configuration will be explicitly documented.

**Expected outputs:**

- TRI raster.
- Terrain ruggedness classification map.
- TRI histogram.
- TRI descriptive statistics.

### Stage 7. Valley Morphometric Analysis

This stage will focus on the morphological structure of the Tigris River Valley.

The analysis will include:

- Selection of representative valley cross-sections.
- Extraction of elevation profiles.
- Measurement of local valley relief.
- Comparison of valley-floor and valley-slope characteristics.
- Examination of cross-sectional topographic asymmetry.

Cross-sections will be selected to represent different parts of the study area.

The interpretation will consider the spatial resolution of the DEM and the limitations associated with identifying small geomorphological features.

**Expected outputs:**

- Valley cross-section maps.
- Elevation profile graphs.
- Valley relief statistics.
- Comparative cross-section tables.

### Stage 8. Drainage Network and Hydrological Analysis

The drainage system will be examined using available river network data and DEM-derived hydrological procedures.

Planned operations:

- River network extraction or preparation.
- DEM depression assessment and conditioning.
- Flow direction calculation.
- Flow accumulation calculation.
- Stream extraction using a documented threshold.
- Drainage density estimation where an appropriate drainage-area boundary is available.

Hydrological results will be interpreted cautiously because DEM resolution, surface conditioning, and stream extraction thresholds can influence the resulting drainage network.

A rectangular analysis window will not be treated as a natural drainage basin.

Basin-specific morphometric parameters will only be calculated if a defensible hydrological basin boundary can be established.

**Expected outputs:**

- River network map.
- Flow accumulation map.
- Flow direction representation.
- Extracted drainage network.
- Hydrological summary tables, where applicable.

### Stage 9. Statistical Evaluation and Integrated Interpretation

The final analytical stage will integrate the derived geomorphometric parameters.

Planned statistical methods:

- Descriptive statistics.
- Frequency distributions.
- Area and percentage calculations.
- Correlation analysis.
- Comparison of selected terrain classes.
- Spatially explicit summary statistics.

Pearson or Spearman correlation will be selected according to the distribution and characteristics of the variables.

The statistical interpretation will focus on relationships among elevation, slope, aspect, TPI, TRI, and local relief.

**Expected outputs:**

- Integrated statistical summary.
- Correlation matrix.
- Comparative graphs.
- Final results tables.
- Integrated geomorphometric interpretation.

---

## 7. Software and R Packages

The project will be implemented using R and RStudio.

No commercial desktop GIS software is required.

| Package | Main application |
|---|---|
| `terra` | Raster processing and terrain analysis |
| `sf` | Vector data management |
| `elevatr` | Elevation data acquisition |
| `geodata` | Geographical data access |
| `whitebox` | Hydrological and terrain-processing operations |
| `ggplot2` | Statistical graphics |
| `dplyr` | Data manipulation |
| `tidyr` | Data organization |
| `openxlsx` | Excel output generation |
| `corrplot` | Correlation visualization |
| `units` | Spatial measurement support |

Only the packages required for each analytical stage will be loaded to keep the workflow computationally efficient.

---

## 8. Computational Strategy

The project is designed for a computer with limited computational resources.

The initial processing environment is based on:

- Intel Core i3-class processor.
- 8 GB RAM.
- Windows 64-bit operating system.
- R and RStudio.

The following strategies will be adopted:

1. Restrict processing to the selected local study area.
2. Use the SRTM 30 m dataset as the initial elevation source.
3. Avoid loading unnecessary raster datasets into memory.
4. Process raster operations sequentially.
5. Save intermediate outputs to disk.
6. Remove temporary objects when they are no longer required.
7. Avoid unnecessarily large neighbourhood calculations.
8. Use compact file formats where appropriate.
9. Check memory requirements before computationally intensive operations.

The study will prioritize reproducibility and analytical reliability rather than computational complexity.

---

## 9. Expected Research Contributions

The project is expected to contribute to local-scale geomorphometric understanding of the Tigris River Valley around the Hevsel Gardens.

Its principal contributions will include:

- A quantitative description of local topographic structure.
- Identification of elevation and slope patterns.
- Spatial characterization of terrain position and ruggedness.
- Examination of valley cross-sectional morphology.
- Evaluation of the relationship between valley topography and drainage organization.
- Development of a reproducible R-based terrain-analysis workflow.

The research will also demonstrate how open-source analytical tools can be used to investigate geomorphological characteristics without relying on commercial GIS software.

The findings will be interpreted in the context of the available DEM resolution and the spatial scale of the study.

---

## 10. Project Directory Structure

```text
Hevsel-Gardens-Tigris-Valley/
│
├── data/
│   ├── raw/
│   │   ├── SRTM_DEM/
│   │   └── River_Network/
│   │
│   └── processed/
│       ├── Study_Area/
│       └── DEM/
│
├── scripts/
│   ├── 01_study_area.R
│   ├── 02_dem_preparation.R
│   ├── 03_elevation_analysis.R
│   ├── 04_slope_aspect_analysis.R
│   ├── 05_hillshade_local_relief.R
│   ├── 06_tpi_tri_analysis.R
│   ├── 07_valley_morphometry.R
│   ├── 08_drainage_analysis.R
│   └── 09_statistical_evaluation.R
│
├── outputs/
│   ├── maps/
│   ├── figures/
│   ├── tables/
│   └── reports/
│
├── README.md
└── LICENSE
```

---

## 11. Planned Figures and Tables

All figures and tables will be generated through the R workflow.

### Planned Figures

| Figure | Description |
|---|---|
| Figure 1 | Geographical location of the study area |
| Figure 2 | SRTM digital elevation model |
| Figure 3 | Elevation classification |
| Figure 4 | Slope distribution |
| Figure 5 | Aspect distribution |
| Figure 6 | Hillshade visualization |
| Figure 7 | Local relief distribution |
| Figure 8 | Topographic Position Index |
| Figure 9 | Terrain Ruggedness Index |
| Figure 10 | Valley cross-sectional profiles |
| Figure 11 | River network and drainage structure |
| Figure 12 | Elevation frequency distribution |
| Figure 13 | Slope frequency distribution |
| Figure 14 | Geomorphometric correlation matrix |

Figures will be included only when the corresponding analysis has been completed and its results have been validated.

### Planned Tables

| Table | Description |
|---|---|
| Table 1 | Data sources and characteristics |
| Table 2 | DEM quality-control statistics |
| Table 3 | Elevation descriptive statistics |
| Table 4 | Slope-class area distribution |
| Table 5 | Aspect-class area distribution |
| Table 6 | Local relief statistics |
| Table 7 | TPI statistical summary |
| Table 8 | TRI statistical summary |
| Table 9 | Valley cross-section measurements |
| Table 10 | Hydrological parameters, where applicable |
| Table 11 | Correlation analysis |
| Table 12 | Integrated geomorphometric indicators |

---

## 12. Results and Discussion

This section will be completed after the analytical workflow has been executed.

The final research report will include:

- Numerical results for all calculated terrain parameters.
- Interpretation of elevation and slope patterns.
- Evaluation of topographic position and terrain ruggedness.
- Discussion of valley cross-sectional characteristics.
- Assessment of drainage organization.
- Comparison of the derived parameters.
- Discussion of methodological limitations.

No numerical findings will be reported before the relevant calculations have been performed and checked.

---

## 13. Limitations

Several limitations will be considered during the interpretation of the results.

First, the approximately 30 m spatial resolution of SRTM may not adequately represent small-scale geomorphological features, narrow channels, or subtle terrace boundaries.

Second, the selection of neighbourhood sizes influences TPI, TRI, and local relief calculations.

Third, DEM-derived drainage networks may differ from mapped river networks because of elevation errors, surface conditioning, and stream extraction thresholds.

Finally, the restricted geographical extent means that the findings will describe the selected section of the Tigris River Valley rather than the entire Tigris Basin.

These limitations will be explicitly addressed in the final discussion.

---

## 14. References and Data Sources

- NASA / USGS. Shuttle Radar Topography Mission (SRTM) 1 Arc-Second Global Digital Elevation Model.
- OpenTopography. Global elevation data access and processing services.
- OpenStreetMap contributors. River network and geographical reference data.
- Riley, S. J., DeGloria, S. D., & Elliot, R. (1999). A terrain ruggedness index that quantifies topographic heterogeneity. *Intermountain Journal of Sciences*, 5(1–4), 23–27.
- Weiss, A. (2001). Topographic Position and Landforms Analysis. Poster presentation, ESRI User Conference.
- Wilson, J. P., & Gallant, J. C. (2000). *Terrain Analysis: Principles and Applications*. John Wiley & Sons.

---

## 15. Author

**Ahmet Solmaz**

Geography | Climatology | Hydroclimatic Research | Environmental Analysis | GIS

This research project is developed by Ahmet Solmaz using R-based geospatial and geomorphometric methods.

---

## 16. Project Status

**Current status: Under Development**

| Component | Status |
|---|---|
| Study area selection | Completed |
| Initial spatial boundary | Planned |
| SRTM DEM acquisition | Planned |
| DEM preparation | Planned |
| Elevation analysis | Planned |
| Slope and aspect analysis | Planned |
| Hillshade and local relief | Planned |
| TPI and TRI | Planned |
| Valley morphometry | Planned |
| Drainage analysis | Planned |
| Statistical evaluation | Planned |
| Final figures and tables | Planned |
| Scientific discussion | Planned |

The repository will be updated progressively as each analytical stage is completed.

---

**Prepared by Ahmet Solmaz**
