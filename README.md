# Geomorphometric Characteristics of the Tigris River Valley around the Hevsel Gardens, Diyarbakır, Türkiye: An R-Based Terrain Analysis

**Author:** Ahmet Solmaz  
**Research Area:** Hevsel Gardens – Tigris River Valley, Diyarbakır, Türkiye  
**Primary Data:** SRTM Digital Elevation Model (DEM)  
**Spatial Resolution:** Approximately 30 m  
**Main Software:** R and RStudio  
**Research Domain:** Geomorphometry, Terrain Analysis, Fluvial Geomorphology, Digital Terrain Modelling

---

## Abstract

This study investigates the geomorphometric characteristics of the Tigris River Valley surrounding the Hevsel Gardens in Diyarbakır, southeastern Türkiye, using a digital terrain analysis framework implemented in R. The research aims to quantify the spatial distribution of elevation, slope, aspect, local relief, topographic position, terrain ruggedness, valley morphology, and DEM-derived drainage characteristics.

A Digital Elevation Model (DEM) with an approximate spatial resolution of 30 m was used as the primary topographic dataset. A series of terrain derivatives and geomorphometric indicators were calculated using the R programming environment. The analytical workflow included elevation statistics, slope and aspect classification, hillshade modelling, local relief analysis, Topographic Position Index (TPI), Terrain Ruggedness Index (TRI), cross-sectional valley morphometry, flow accumulation, and drainage-network extraction.

The elevation analysis based on 47,025 valid raster cells indicates a mean elevation of 651.43 m, with values ranging from 575.33 to 726.12 m. The elevation range is therefore 150.79 m. The largest elevation class, between 665.8 and 696.0 m, represents 38.06% of the analysed area.

Slope analysis indicates a predominantly low-gradient landscape. The mean slope is 2.66°, while 51.51% of the analysed cells belong to the flat slope class (0–2°) and 36.67% belong to the gentle slope class (2–5°). Together, these two classes account for 88.18% of the analysed slope area.

The valley cross-section analysis provides additional information about transverse topographic variability. Three profiles, each approximately 6.019 km long, were examined. The maximum relief values were 135.50 m for T1_North, 111.34 m for T2_Center, and 106.20 m for T3_South. The T2_Center profile produced the highest reported west/east asymmetry ratio (2.360), suggesting a stronger transverse imbalance than the other two profiles under the adopted calculation method.

The integrated geomorphometric results indicate that the study area is characterised by extensive low-gradient surfaces, local relief contrasts, and spatially variable valley morphology. Nevertheless, differences in raster coverage between processing stages, the interpretation of TPI extremes, TRI classification units, and drainage-basin delineation require additional quality control before the results can be treated as a fully harmonised geomorphometric dataset.

This research demonstrates how a reproducible, R-based terrain-analysis workflow can be used to investigate the topographic structure of a culturally and environmentally significant river-valley landscape.

**Keywords:** Hevsel Gardens; Tigris River; Diyarbakır; Geomorphometry; SRTM; Digital Elevation Model; Terrain Analysis; Slope; Aspect; Local Relief; TPI; TRI; Valley Morphometry; R Programming.

---

## 1. Introduction

Geomorphometric analysis provides a quantitative framework for understanding the spatial structure of landforms and the topographic processes that shape landscapes. Digital Elevation Models allow researchers to derive terrain parameters such as elevation, slope, aspect, local relief, topographic position, and terrain ruggedness.

River valleys are particularly important geomorphological environments because their topographic structure reflects the combined influence of fluvial incision, lateral erosion, sediment accumulation, lithological resistance, and regional landscape evolution.

The Tigris River Valley around Diyarbakır represents a distinctive geomorphological environment in southeastern Türkiye. The valley and its surrounding landscape contain a combination of river-related landforms, relatively low-gradient surfaces, elevated terrain, and topographic transitions.

The Hevsel Gardens occupy an important position within this landscape. Their geographical setting makes the surrounding valley an appropriate study area for investigating the relationship between terrain configuration and fluvial valley morphology.

The purpose of this research is to establish a quantitative geomorphometric description of the selected valley section using reproducible terrain-analysis procedures in R.

### 1.1. Research Objectives

The main objectives are:

1. To quantify the elevation distribution of the study area.
2. To identify the spatial distribution of slope gradients.
3. To evaluate terrain aspect and directional exposure.
4. To investigate hillshade and local relief characteristics.
5. To identify relative topographic positions using TPI.
6. To evaluate terrain surface variability using TRI.
7. To quantify transverse valley morphology through cross-sectional profiles.
8. To derive a preliminary drainage network from the DEM.
9. To investigate statistical relationships between terrain parameters.
10. To develop an integrated geomorphometric interpretation of the Tigris River Valley around the Hevsel Gardens.

### 1.2. Research Questions

The study addresses the following questions:

- What is the elevation distribution of the selected Tigris River Valley section?
- Which slope classes dominate the terrain?
- How are slope orientations distributed across the study area?
- What is the spatial relationship between local relief and elevation?
- How does topographic position vary across the landscape?
- How does terrain ruggedness relate to slope and local relief?
- Do the selected valley cross-sections indicate transverse morphological asymmetry?
- What drainage characteristics can be derived from the available DEM?
- How strongly are the principal geomorphometric variables associated with one another?

---

## 2. Study Area

The study area is located around the Hevsel Gardens and the Tigris River Valley in Diyarbakır, southeastern Türkiye.

The area represents a valuable landscape for geomorphometric investigation because it combines river-valley surfaces, elevated terrain, local topographic transitions, and relatively gentle slopes.

The analysis focuses on a selected section of the Tigris River Valley rather than the entire Tigris River Basin.

This distinction is important because the selected rectangular analysis window does not automatically represent a natural hydrological catchment.

The geomorphometric results should therefore be interpreted as characteristics of the selected study-area extent, not as basin-wide measurements.

---

## 3. Data and Software

### 3.1. Digital Elevation Model

The primary dataset is a Digital Elevation Model derived from the NASA SRTM 1 Arc-Second Global elevation product.

| Parameter | Description |
|---|---|
| Dataset | SRTM 1 Arc-Second Global |
| Approximate spatial resolution | 30 m |
| Data type | Raster |
| Main variable | Elevation |
| Elevation unit | Metres above sea level |
| Primary application | Terrain and geomorphometric analysis |

The DEM was used to derive the principal topographic variables.

### 3.2. Software Environment

The analytical workflow was developed using R and RStudio.

The project is designed to be reproducible without requiring commercial desktop GIS software.

Principal R packages used or considered in the workflow include:

- `terra`
- `sf`
- `elevatr`
- `geodata`
- `whitebox`
- `ggplot2`
- `dplyr`
- `tidyr`
- `openxlsx`
- `corrplot`
- `units`

### 3.3. Processing Considerations

Terrain derivatives were generated from raster data using R-based spatial processing.

Raster coverage, valid-cell counts, and the effective analysis extent differ among some processing stages. Therefore, statistics from different stages should not be combined without checking their spatial masks and raster alignment.

The study distinguishes between:

- Stage-specific analysis results;
- The integrated geomorphometric summary;
- Profile-based valley measurements;
- DEM-derived drainage outputs.

This distinction is necessary for transparent interpretation.

---

## 4. Methodology

### 4.1. Elevation Analysis

Elevation was evaluated using descriptive statistics and classified elevation intervals.

The following indicators were calculated:

- Minimum elevation;
- Maximum elevation;
- Mean elevation;
- Median elevation;
- Standard deviation;
- Elevation range;
- Elevation-class area and percentage.

The elevation range was calculated as:

\[
R = Z_{\max} - Z_{\min}
\]

where \(Z_{\max}\) and \(Z_{\min}\) represent the maximum and minimum elevation values.

### 4.2. Slope Analysis

Slope represents the rate of elevation change across the terrain surface.

Slope was calculated in degrees and classified into terrain-gradient categories.

The slope gradient is an important indicator of surface morphology and provides information about the distribution of relatively flat and inclined terrain.

### 4.3. Aspect Analysis

Aspect represents the compass direction of the maximum downward slope.

Aspect values were evaluated in degrees and classified into eight principal directional categories:

- North;
- Northeast;
- East;
- Southeast;
- South;
- Southwest;
- West;
- Northwest.

Flat terrain was treated as a separate category because aspect is not meaningfully defined on surfaces with negligible slope.

### 4.4. Hillshade Analysis

Hillshade modelling was used to visualise terrain illumination under a simulated light source.

The hillshade index represents relative illumination in the generated model. It is primarily a visualisation product and should not be interpreted as a direct measurement of solar radiation or actual surface energy balance.

### 4.5. Local Relief Analysis

Local relief was calculated using a 7 × 7 neighbourhood.

Local relief describes the elevation difference within a defined neighbourhood and provides an indication of local topographic variability.

The analysis also compared two elevation-based terrain groups:

- Higher terrain: elevation at or above the 75th percentile;
- Lower terrain or valley-floor proxy: elevation at or below the 25th percentile.

These groups are statistical elevation classes and should not automatically be interpreted as mapped geomorphological units.

### 4.6. Topographic Position Index

The Topographic Position Index (TPI) describes the difference between the elevation of a cell and the mean elevation of its surrounding neighbourhood.

A simplified expression is:

\[
TPI_i = Z_i - \overline{Z}_{neighbourhood}
\]

Positive values generally indicate relatively elevated positions, whereas negative values indicate relatively low positions compared with the surrounding terrain.

Values close to zero indicate positions with elevations similar to the neighbourhood mean.

TPI interpretation depends strongly on neighbourhood size and raster resolution.

### 4.7. Terrain Ruggedness Index

The Terrain Ruggedness Index (TRI) is used to quantify local terrain variability.

TRI values describe the magnitude of elevation differences between a raster cell and its neighbouring cells.

Higher values generally indicate more rugged terrain, while lower values indicate smoother terrain.

The interpretation of TRI classes requires consistent units and documented thresholds. The classification currently reported in this project requires unit verification before categorical results can be accepted.

### 4.8. Valley Cross-Section Analysis

Three transverse profiles were examined:

- T1_North;
- T2_Center;
- T3_South.

Each profile contains 250 sampling points and has a reported length of approximately 6.019 km.

The profile analysis includes:

- Minimum elevation;
- Maximum elevation;
- Total relief;
- Thalweg position;
- Valley-floor width;
- Mean and maximum western slope;
- Mean and maximum eastern slope;
- West/east asymmetry ratio.

The profiles were used to compare the transverse morphology of the selected valley section.

### 4.9. Drainage Network Analysis

Flow accumulation was derived from the DEM using a terrain-based hydrological workflow.

The drainage network was extracted using a threshold of 1,261 cells.

The analysis produced an estimated drainage-network length of 70.29 km.

However, the rectangular analysis window was not accepted as a defensible natural drainage basin. Consequently, drainage density was not calculated.

A validated pour point and a hydrologically consistent catchment boundary are required before basin-scale drainage metrics can be reported.

### 4.10. Statistical Analysis

Pearson correlation coefficients were used to evaluate linear associations between geomorphometric variables.

Spearman rank correlation coefficients were used to evaluate monotonic relationships.

The main variables included:

- Elevation;
- Slope;
- Aspect;
- Local relief;
- TPI;
- TRI.

Correlation coefficients were interpreted as measures of statistical association, not evidence of causality.

---

## 5. Results

## 5.1. Elevation Characteristics

The Stage03 elevation analysis contains 47,025 valid raster cells, representing approximately 42.322 km².

| Statistic | Value |
|---|---:|
| Valid cells | 47,025 |
| Analysed area | 42.322 km² |
| Minimum elevation | 575.33 m |
| Maximum elevation | 726.12 m |
| Mean elevation | 651.43 m |
| Median elevation | 665.75 m |
| Standard deviation | 41.62 m |
| Elevation range | 150.79 m |

The elevation distribution indicates a moderate vertical range across the selected terrain.

The mean elevation is 651.43 m, while the median is 665.75 m. The median being higher than the mean suggests that the distribution may be influenced by a lower-elevation tail.

The elevation range of 150.79 m demonstrates the presence of meaningful vertical differentiation within the analysed area.

### 5.1.1. Elevation Classification

| Class | Elevation interval | Cells | Area (ha) | Area (km²) | Percentage |
|---|---|---:|---:|---:|---:|
| 1 | 575.3–605.5 m | 10,788 | 970.92 | 9.709 | 22.94% |
| 2 | 605.5–635.6 m | 4,191 | 377.19 | 3.772 | 8.91% |
| 3 | 635.6–665.8 m | 8,572 | 771.48 | 7.715 | 18.23% |
| 4 | 665.8–696.0 m | 17,897 | 1,610.73 | 16.107 | 38.06% |
| 5 | 696.0–726.1 m | 5,577 | 501.93 | 5.019 | 11.86% |

The fourth elevation class (665.8–696.0 m) is the dominant category, representing 38.06% of the analysed area.

The lowest elevation class accounts for 22.94%, whereas the highest class represents 11.86%.

This distribution indicates that a substantial proportion of the selected area is concentrated within the intermediate-to-upper elevation interval.

### 5.1.2. Elevation Maps

![Continuous Elevation Map](01_elevation_continuous_map.png)

*Figure 1. Continuous elevation distribution derived from the DEM.*

![Elevation Map](01_elevation_map.png)

*Figure 2. Spatial representation of elevation across the study area.*

![Elevation Classification](02_elevation_class_map.png)

*Figure 3. Classified elevation zones.*

The elevation maps provide the spatial context for interpreting the vertical organisation of the valley landscape.

The classified map indicates that the terrain is not distributed uniformly across the elevation range. The dominance of the 665.8–696.0 m class highlights the importance of this elevation interval in the analysed raster.

---

## 5.2. Slope Characteristics

The Stage03 slope analysis includes 46,161 valid cells and approximately 41.545 km².

| Statistic | Value |
|---|---:|
| Valid cells | 46,161 |
| Analysed area | 41.545 km² |
| Minimum slope | 0.00° |
| First quartile | 1.19° |
| Median slope | 1.95° |
| Third quartile | 3.25° |
| Maximum slope | 24.76° |
| Mean slope | 2.66° |
| Standard deviation | 2.42° |

The mean slope of 2.66° indicates that the analysed terrain is dominated by relatively gentle gradients.

The median slope of 1.95° further demonstrates that at least half of the valid cells have slope values at or below approximately 2°.

The maximum slope of 24.76° indicates that steeper terrain exists locally, although such values are not representative of the dominant surface conditions.

### 5.2.1. Detailed Slope Classification

| Slope class | Slope interval | Cells | Area (ha) | Percentage |
|---|---|---:|---:|---:|
| Flat | 0–2° | 23,779 | 2,140.11 | 51.51% |
| Gentle | 2–5° | 16,925 | 1,523.25 | 36.67% |
| Moderate | 5–12° | 4,948 | 445.32 | 10.72% |
| Moderately Steep | 12–20° | 484 | 43.56 | 1.05% |
| Steep | 20–35° | 25 | 2.25 | 0.05% |

The flat and gentle classes together account for 88.18% of the analysed slope area.

Moderate slopes represent 10.72%, while the two steepest categories collectively account for only 1.10%.

These results demonstrate the predominance of low-gradient surfaces within the analysed extent.

However, the presence of local moderate and steep slopes indicates that the landscape also contains spatially concentrated topographic transitions.

### 5.2.2. Alternative Slope Classification

A second slope classification was reported in Stage04.

| Slope class | Interval | Cells | Area (ha) | Percentage |
|---|---|---:|---:|---:|
| Flat | 0–2° | 23,779 | 2,140.11 | 51.51% |
| Gentle | 2–5° | 16,925 | 1,523.25 | 36.67% |
| Moderate | 5–15° | 5,276 | 474.84 | 11.43% |
| Steep | 15–30° | 181 | 16.29 | 0.39% |

The Stage04 classification uses different class boundaries from Stage03. Therefore, the two tables should not be interpreted as identical classifications.

Both classifications nevertheless show that low-gradient surfaces dominate the analysed terrain.

### 5.2.3. Slope Maps

![Continuous Slope Map](01_slope_continuous_deg.png)

*Figure 4. Continuous slope values in degrees.*

![Slope Map](02_slope_map.png)

*Figure 5. Spatial distribution of slope gradients.*

![Slope Classification Map](02_slope_class_map.png)

*Figure 6. Classified slope distribution.*

![Alternative Slope Classes](02_slope_classes_map.png)

*Figure 7. Alternative slope-class representation.*

The slope maps demonstrate the spatial predominance of flat and gentle surfaces.

The relatively small proportion of steep terrain indicates that high-gradient areas are spatially restricted within the study window.

This pattern is consistent with the low mean slope and low median slope values.

---

## 5.3. Aspect Characteristics

Aspect was analysed using directional classes.

The Stage03 slope-aspect summary reports 46,161 valid cells, while the separate Stage05 aspect summary reports 47,025 cells.

These datasets should be treated as separate processing outputs until their raster masks and flat-cell definitions have been reconciled.

### 5.3.1. Aspect Statistics

| Statistic | Value |
|---|---:|
| Minimum aspect | 0.01° |
| First quartile | 130.96° |
| Median | 229.75° |
| Third quartile | 272.57° |
| Maximum | 359.99° |
| Mean | 205.10° |
| Standard deviation | 91.74° |

Aspect is a circular variable. Therefore, conventional arithmetic statistics such as the mean and standard deviation must be interpreted carefully because values near 0° and 360° represent similar directions.

### 5.3.2. Aspect Classification: Stage03

| Direction | Cells | Area (ha) | Percentage |
|---|---:|---:|---:|
| Flat | 23,779 | 2,140.11 | 51.51% |
| North | 1,540 | 138.60 | 3.34% |
| Northeast | 1,372 | 123.48 | 2.97% |
| East | 2,152 | 193.68 | 4.66% |
| Southeast | 1,011 | 90.99 | 2.19% |
| South | 1,814 | 163.26 | 3.93% |
| Southwest | 4,619 | 415.71 | 10.01% |
| West | 6,908 | 621.72 | 14.97% |
| Northwest | 2,966 | 266.94 | 6.43% |

The Stage03 aspect classification indicates that west-facing terrain represents the largest directional class among the non-flat categories, accounting for 14.97%.

Southwest-facing terrain accounts for 10.01%.

### 5.3.3. Aspect Classification: Stage05

| Direction | Cells | Area (ha) | Percentage |
|---|---:|---:|---:|
| Flat | 24,643 | 2,217.87 | 52.40% |
| North | 1,540 | 138.60 | 3.27% |
| Northeast | 1,372 | 123.48 | 2.92% |
| East | 2,152 | 193.68 | 4.58% |
| Southeast | 1,011 | 90.99 | 2.15% |
| South | 1,814 | 163.26 | 3.86% |
| Southwest | 4,619 | 415.71 | 9.82% |
| West | 6,908 | 621.72 | 14.69% |
| Northwest | 2,966 | 266.94 | 6.31% |

The Stage05 output again identifies west-facing terrain as the largest directional category.

The flat category accounts for 52.40% of all cells in this output.

The dominance of flat terrain is consistent with the general low-gradient character of the study area.

### 5.3.4. Aspect Maps and Charts

![Aspect Classified Map](01_aspect_classified_map.png)

*Figure 8. Classified aspect map.*

![Aspect Classification Chart](02_aspect_classification_chart.png)

*Figure 9. Distribution of aspect categories.*

The aspect map and classification chart provide complementary information about terrain orientation.

The directional distribution suggests that the non-flat terrain is not evenly represented among the eight compass directions.

However, aspect distribution alone does not establish differences in vegetation, soil moisture, solar exposure, or land-use conditions. Such interpretations would require additional environmental datasets.

---

## 5.4. Hillshade and Local Relief

Hillshade and local relief were used to investigate terrain visualisation and neighbourhood-scale topographic variability.

### 5.4.1. Hillshade Statistics

| Statistic | Value |
|---|---:|
| Valid cells | 46,161 |
| Minimum | 0.40 |
| First quartile | 0.63 |
| Median | 0.65 |
| Third quartile | 0.66 |
| Maximum | 0.80 |
| Mean | 0.65 |
| Standard deviation | 0.03 |
| IQR | 0.03 |

The relatively narrow distribution of hillshade values indicates that the generated illumination index is concentrated around 0.65.

Hillshade is primarily used to enhance the visual interpretation of terrain morphology. It should not be treated as an independent geomorphometric measurement of solar energy.

### 5.4.2. Local Relief Statistics

Local relief was calculated using a 7 × 7 neighbourhood.

| Statistic | Value |
|---|---:|
| Valid cells | 47,025 |
| Minimum | 0.00 m |
| First quartile | 4.94 m |
| Median | 7.46 m |
| Third quartile | 12.22 m |
| Maximum | 68.37 m |
| Mean | 10.14 m |
| Standard deviation | 8.45 m |
| IQR | 7.28 m |

The mean local relief of 10.14 m indicates that neighbourhood-scale elevation differences are generally moderate, although substantially higher values occur locally.

The maximum value of 68.37 m indicates the presence of locations with stronger local topographic contrasts.

### 5.4.3. Elevation-Zone Comparison

| Terrain group | Cells | Area (ha) | Mean relief | Median relief | Standard deviation |
|---|---:|---:|---:|---:|---:|
| Higher terrain (≥ Q75 elevation) | 11,932 | 1,073.88 | 7.47 m | 6.94 m | 3.37 m |
| Lower terrain proxy (≤ Q25 elevation) | 11,757 | 1,058.13 | 9.15 m | 5.48 m | 9.42 m |

The lower-elevation group has a higher mean local relief than the higher-elevation group.

However, its standard deviation is also substantially larger.

This suggests greater variability in local relief within the lower-elevation group, although the comparison does not establish that the entire lower-elevation zone is more rugged.

### 5.4.4. Mann–Whitney Comparison

The reported statistical outputs are:

| Indicator | Value |
|---|---:|
| Mean difference | -1.68 m |
| Median difference | +1.46 m |
| Cohen's d | -0.238 |
| W statistic | 79,117,878 |
| Reported p-value | 0.6 |

The reported Cohen's d indicates a relatively small standardised difference.

The reported p-value does not indicate a statistically significant difference at the conventional 0.05 level.

Nevertheless, the test output should be checked against the original R calculation, particularly the sample definition, group ordering, and exact p-value.

### 5.4.5. Hillshade and Relief Maps

![Hillshade Map](01_hillshade_map.png)

*Figure 10. Hillshade representation of the study area.*

![Local Relief Map](02_local_relief_map.png)

*Figure 11. Local relief derived using a 7 × 7 neighbourhood.*

The hillshade map provides a visual representation of terrain form, while the local relief map highlights neighbourhood-scale elevation differences.

Together, these products help identify topographic transitions that may not be immediately apparent from the elevation map alone.

---

## 5.5. Topographic Position Index (TPI)

TPI was used to examine the relative topographic position of individual raster cells.

### 5.5.1. TPI Statistics

| Statistic | Value |
|---|---:|
| Valid cells | 47,025 |
| Minimum | -3.901 m |
| Maximum | 484.986 m |
| Mean | 7.537 m |
| Median | 0.007 m |
| Standard deviation | 41.048 m |
| IQR | 0.647 m |
| Positive TPI | 50.603% |
| Negative TPI | 49.395% |
| Zero TPI | 0.002% |

The median TPI value is close to zero, indicating that the central tendency of the distribution is close to the local neighbourhood mean.

Positive and negative TPI values occur in nearly equal proportions.

However, the maximum TPI value of 484.986 m is substantially larger than the median and the interquartile range.

This extreme value strongly influences the mean and standard deviation. It should therefore be investigated before the distribution is interpreted as a representative description of local terrain position.

### 5.5.2. TPI Classification

The reported class output is presented below as a provisional classification.

| Class | Reported interval | Cells | Area (ha) | Percentage |
|---|---|---:|---:|---:|
| Deep Valley / Incised Floor | Below -500 | 0 | 0.00 | 0.00% |
| Lower Slope | -5 to -1 | 1,992 | 179.28 | 4.24% |
| Flat / Mid-Slope | -1 to +1 | 41,453 | 3,730.77 | 88.15% |
| Upper Slope | +1 to +5 | 1,860 | 167.40 | 3.96% |
| Ridge / Summit | Above +5 | 1,720 | 154.80 | 3.66% |

**Classification quality-control note:** The original class boundaries and the reported extreme TPI value require verification. The table should be regarded as provisional until the original classification code and raster values are checked.

The reported classification indicates that the Flat / Mid-Slope category dominates the output.

This result is broadly consistent with the low-gradient character identified by the slope analysis, but TPI and slope describe different terrain properties and should not be treated as interchangeable indicators.

### 5.5.3. TPI Maps

![Continuous TPI Map](01_tpi_continuous_map.png)

*Figure 12. Continuous Topographic Position Index distribution.*

![Classified TPI Map](02_tpi_classified_map.png)

*Figure 13. Provisional TPI terrain-position classification.*

The continuous TPI map provides a spatial representation of relative elevation.

The classified map provides a simplified representation of relative terrain positions.

The interpretation of deep valleys, ridges, and slope positions should be finalised only after confirming the TPI calculation scale and class thresholds.

---

## 5.6. Terrain Ruggedness Index (TRI)

TRI was calculated to quantify local surface variability.

### 5.6.1. TRI Statistics

| Statistic | Value |
|---|---:|
| Valid cells | 46,161 |
| Minimum | 0.000 m |
| First quartile | 0.503 m |
| Median | 0.800 m |
| Third quartile | 1.326 m |
| Maximum | 10.806 m |
| Mean | 1.096 m |
| Standard deviation | 0.990 m |
| IQR | 0.823 m |

The mean TRI value is 1.096 m, while the median is 0.800 m.

The distribution therefore indicates that the majority of local TRI values are relatively low, although higher values occur in a smaller number of locations.

### 5.6.2. TRI Classification: Quality-Control Requirement

The current classification output reports all 46,161 cells in the Level category and zero cells in all other classes.

The reported thresholds are:

| Reported class | Reported interval | Cells |
|---|---:|---:|
| Level | ≤80 | 46,161 |
| Class 2 | 80–116 | 0 |
| Class 3 | 116–161 | 0 |
| Class 4 | 161–239 | 0 |
| Class 5 | >239 | 0 |

The TRI raster values are reported in metres, whereas the class thresholds appear to use a different unit scale.

Consequently, this classification is not accepted as a valid geomorphometric result in its current form.

The TRI thresholds must be converted to a consistent unit system or recalculated using thresholds appropriate to the actual TRI values.

### 5.6.3. Slope-Based TRI Comparison

| Terrain group | Cells | Area (ha) | Mean TRI | Median TRI | Standard deviation |
|---|---:|---:|---:|---:|---:|
| High-slope group (≥ Q75 slope) | 11,541 | 1,038.69 | 2.39 m | 1.97 m | 1.18 m |
| Low-slope group (≤ Q25 slope) | 11,541 | 1,038.69 | 0.33 m | 0.35 m | 0.14 m |

The high-slope group has a substantially higher mean TRI than the low-slope group.

The mean difference is 2.06 m, and the median difference is 1.62 m.

The reported Cohen's d is 2.456, indicating a very large standardised difference under the reported calculation.

The reported Mann–Whitney output is:

| Indicator | Value |
|---|---:|
| W statistic | 133,194,258 |
| Reported p-value | 0.8 |

The reported p-value is inconsistent with the apparent magnitude of the group separation and the large reported effect size.

The original test calculation, p-value extraction, and sample structure must be checked before making inferential claims.

### 5.6.4. TRI Maps

![Continuous TRI Map](01_tri_continuous_map.png)

*Figure 14. Continuous Terrain Ruggedness Index.*

![Classified TRI Map](02_tri_classified_map.png)

*Figure 15. Current TRI classification output; class thresholds require unit verification.*

The continuous TRI map can be used for preliminary spatial interpretation.

The classified TRI map should not be used to draw final conclusions until the unit and threshold mismatch has been corrected.

---

## 5.7. Valley Morphometry and Cross-Section Analysis

Three transverse profiles were used to evaluate the morphology of the selected Tigris River Valley section.

Each profile has a reported length of 6.019 km and contains 250 sampling points.

The combined profile dataset contains 750 observations.

### 5.7.1. Valley Cross-Section Measurements

| Parameter | T1_North | T2_Center | T3_South |
|---|---:|---:|---:|
| Profile length | 6.019 km | 6.019 km | 6.019 km |
| Minimum elevation | 578.31 m | 578.20 m | 576.48 m |
| Maximum elevation | 713.81 m | 689.54 m | 682.68 m |
| Total relief | 135.50 m | 111.34 m | 106.20 m |
| Thalweg position | 0.314 km | 0.870 km | 1.112 km |
| Valley-floor width | 797.7 m | 870.2 m | 1,329.5 m |
| Western mean slope | 1.50° | 5.64° | 0.93° |
| Western maximum slope | 2.06° | 15.99° | 3.55° |
| Eastern mean slope | 2.79° | 2.39° | 2.62° |
| Eastern maximum slope | 8.07° | 9.67° | 7.62° |
| West/east asymmetry ratio | 0.537 | 2.360 | 0.355 |

### 5.7.2. T1_North Profile

The T1_North profile has a total relief of 135.50 m, the highest value among the three analysed profiles.

Its minimum elevation is 578.31 m, while the maximum elevation reaches 713.81 m.

The reported valley-floor width is 797.7 m.

The west/east asymmetry ratio is 0.537.

This profile therefore represents the greatest vertical relief among the three sampled sections, although its reported valley-floor width is the smallest.

### 5.7.3. T2_Center Profile

The T2_Center profile has a total relief of 111.34 m and a valley-floor width of 870.2 m.

Its reported west/east asymmetry ratio is 2.360, the highest value among the three profiles.

The western mean slope is 5.64°, compared with 2.39° on the eastern side.

The western maximum slope reaches 15.99°.

This profile demonstrates the strongest reported difference between the western and eastern slope measurements.

The asymmetry ratio should be interpreted according to the exact mathematical definition used in the R script. It does not independently establish the geological cause of the asymmetry.

### 5.7.4. T3_South Profile

The T3_South profile has a total relief of 106.20 m, the lowest value among the three profiles.

Its valley-floor width is 1,329.5 m, the largest of the three measured sections.

The west/east asymmetry ratio is 0.355.

The western mean slope is 0.93°, while the eastern mean slope is 2.62°.

The profile therefore displays a relatively broad valley-floor measurement and a lower western mean slope than the eastern mean slope.

### 5.7.5. Comparison of Profile Distributions

| Profile | Mean elevation | Median elevation | Elevation SD | Mean slope | Slope SD |
|---|---:|---:|---:|---:|---:|
| T1_North | 659.15 m | 680.84 m | 46.13 m | 2.71° | 1.81° |
| T2_Center | 653.68 m | 668.53 m | 38.48 m | 2.85° | 3.13° |
| T3_South | 640.36 m | 659.64 m | 37.33 m | 2.30° | 1.46° |

The mean elevation decreases from T1_North to T3_South.

T2_Center has the highest mean slope and slope standard deviation, suggesting greater variation in slope along the sampled profile.

T3_South has the lowest mean elevation and the lowest mean slope.

These differences demonstrate that the transverse morphology of the selected valley section is not spatially uniform.

### 5.7.6. Valley Profile Maps and Graphs

![Valley Transect Map](01_valley_transect_map.png)

*Figure 16. Location and arrangement of the three valley cross-sections.*

![Valley Elevation Profiles](02_valley_elevation_profiles.png)

*Figure 17. Elevation profiles of T1_North, T2_Center, and T3_South.*

The transect map provides the spatial reference for the profile analysis.

The elevation profiles demonstrate differences in relief, valley-floor width, and the relative configuration of the western and eastern sides.

These results provide a quantitative basis for comparing the morphology of the sampled valley sections.

They should not be interpreted as a complete reconstruction of valley evolution because the analysis is based on three selected DEM-derived profiles.

---

## 5.8. Drainage Network Analysis

Drainage extraction was conducted using a DEM-based flow accumulation workflow.

### 5.8.1. Processing Summary

| Parameter | Result |
|---|---:|
| Processing engine | terra_fallback |
| Analysis area | 42.322 km² |
| Raw NA cells | 0 |
| Conditioned cells | 0 |
| Maximum depression fill | 0 m |
| Flow accumulation threshold | 1,261 cells |
| Extracted drainage cells | 2,343 |
| Estimated drainage length | 70.29 km |
| Defensible basin inside AOI | False |
| Drainage density | Not calculated |

The extracted drainage network has an estimated total length of 70.29 km.

However, the analysis window was not accepted as a defensible natural catchment.

For this reason, drainage density was not calculated.

Drainage density is normally expressed as:

\[
D_d = \frac{L}{A}
\]

where:

- \(D_d\) is drainage density;
- \(L\) is total drainage-network length;
- \(A\) is the area of the hydrological basin.

The denominator must represent a valid drainage basin rather than an arbitrary rectangular analysis window.

### 5.8.2. Flow Accumulation Map

![Flow Accumulation](01_flow_accumulation_log10.png)

*Figure 18. Log-transformed DEM-derived flow accumulation.*

### 5.8.3. Extracted Drainage Network

![Drainage Network](02_drainage_network_map.png)

*Figure 19. Preliminary drainage network extracted from the DEM.*

The drainage outputs provide a preliminary representation of topographic flow convergence.

However, the extracted network should not be interpreted as a verified map of the actual river network.

A validated outlet location, appropriate hydrological conditioning, and comparison with an independent hydrographic dataset are required for a more robust drainage analysis.

---

## 5.9. Integrated Geomorphometric Summary

The integrated summary file reports a larger spatial coverage than several individual processing stages.

The integrated summary covers 70.299 km², whereas the Stage03 elevation analysis covers approximately 42.322 km².

These outputs are reported separately because their spatial coverage and valid-cell counts are not identical.

### 5.9.1. Integrated Terrain Statistics

| Variable | Cells | Area (km²) | Minimum | Q25 | Median | Q75 | Maximum | Mean | SD | IQR |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Elevation (m) | 75,371 | 70.299 | 573.000 | 619.981 | 663.434 | 684.606 | 745.984 | 653.347 | 42.168 | 64.625 |
| Slope (°) | 74,261 | 69.264 | 0.000 | 1.221 | 2.053 | 3.438 | 25.201 | 2.837 | 2.649 | 2.217 |
| Aspect (°) | 74,261 | 69.264 | 0.000 | 116.152 | 215.095 | 268.374 | 359.998 | 196.006 | 90.533 | 152.221 |
| Local Relief (m) | 77,258 | 72.059 | 0.000 | 5.202 | 7.976 | 13.112 | 75.234 | 10.930 | 9.320 | 7.910 |
| TPI 5×5 (m) | 75,371 | 70.299 | -8.418 | -0.365 | -0.007 | 0.354 | 7.287 | 0.000 | 0.725 | 0.719 |
| TRI (m) | 74,261 | 69.264 | 0.000 | 0.537 | 0.859 | 1.432 | 11.192 | 1.194 | 1.103 | 0.895 |

The integrated summary provides a broader representation of the study area.

The mean elevation is 653.347 m, which is close to the Stage03 mean of 651.43 m.

The integrated mean slope is 2.837°, compared with 2.66° in the Stage03 analysis.

The mean local relief is 10.930 m, while the integrated mean TRI is 1.194 m.

The integrated TPI median is -0.007 m, indicating a distribution centred close to zero.

The differences between the integrated summary and stage-specific outputs should be understood in the context of their different spatial coverage, cell counts, and processing masks.

### 5.9.2. Integrated Aspect Distribution

| Aspect class | Cells | Area (ha) | Percentage |
|---|---:|---:|---:|
| Flat | 4,388 | 409.27 | 5.91% |
| North | 5,724 | 533.88 | 7.71% |
| Northeast | 10,109 | 942.87 | 13.61% |
| East | 8,215 | 766.22 | 11.06% |
| Southeast | 7,948 | 741.32 | 10.70% |
| South | 13,423 | 1,251.97 | 18.08% |
| Southwest | 16,898 | 1,576.09 | 22.75% |
| West | 7,556 | 704.75 | 10.17% |

The integrated aspect distribution identifies southwest-facing terrain as the largest directional category, representing 22.75%.

South-facing terrain accounts for 18.08%.

This differs from the Stage03 and Stage05 outputs, where west-facing terrain is the largest non-flat directional class.

The difference indicates that the aspect distributions are sensitive to the selected raster extent and processing mask.

### 5.9.3. Integrated TPI Classification

| TPI class | Cells | Area (ha) | Percentage |
|---|---:|---:|---:|
| Deep Valley | 23 | 2.15 | 0.03% |
| Lower Slope | 4,359 | 406.57 | 5.78% |
| Flat / Mid-Slope | 66,491 | 6,201.66 | 88.22% |
| Upper Slope | 4,478 | 417.67 | 5.94% |
| Ridge | 20 | 1.87 | 0.03% |

The integrated TPI classification indicates that the Flat / Mid-Slope category accounts for 88.22% of the reported cells.

Lower and upper slope classes represent relatively small proportions.

The Deep Valley and Ridge classes together account for only 0.06%.

These percentages describe the classification output and should be interpreted in relation to the adopted TPI neighbourhood and class thresholds.

---

## 5.10. Correlation Analysis

Pearson and Spearman coefficients were used to examine the relationships between the principal terrain variables.

### 5.10.1. Spearman and Pearson Correlations

| Variable pair | Spearman ρ | Pearson r |
|---|---:|---:|
| Slope – TRI | 0.9903 | 0.9977 |
| Slope – Local Relief | 0.8937 | 0.9509 |
| Local Relief – TRI | 0.8999 | 0.9515 |
| Elevation – TPI | 0.1452 | 0.1566 |
| Elevation – Slope | -0.1062 | -0.1505 |
| Elevation – Local Relief | -0.1136 | -0.1655 |
| Elevation – TRI | -0.1180 | -0.1548 |
| TPI – Slope / Relief / TRI | -0.0139 to -0.0185 | 0.0357 to 0.0424 |

### 5.10.2. Slope and TRI

The relationship between slope and TRI is extremely strong.

The Spearman coefficient is 0.9903, while the Pearson coefficient is 0.9977.

This indicates that higher slope values are closely associated with higher TRI values in the analysed dataset.

The result suggests that local terrain ruggedness is strongly linked to slope variability within the processed raster.

### 5.10.3. Slope and Local Relief

The slope-local relief relationship is also strong.

Spearman's coefficient is 0.8937, while Pearson's coefficient is 0.9509.

This indicates that areas with higher slope gradients tend to exhibit greater neighbourhood-scale elevation differences.

### 5.10.4. Local Relief and TRI

The relationship between local relief and TRI is strong.

The Spearman coefficient is 0.8999, and the Pearson coefficient is 0.9515.

This result is consistent with the conceptual relationship between neighbourhood elevation differences and terrain ruggedness.

### 5.10.5. Elevation and Other Terrain Variables

Elevation shows relatively weak associations with slope, local relief, and TRI.

The negative coefficients indicate that higher elevations are weakly associated with lower values of these variables in the reported dataset.

The relationship between elevation and TPI is also relatively weak and positive.

### 5.10.6. TPI Relationships

The correlations between TPI and slope, local relief, and TRI are close to zero.

This indicates that TPI captures a different aspect of terrain structure from the local gradient and neighbourhood ruggedness indicators.

The result also highlights the importance of treating each geomorphometric variable as a distinct terrain descriptor.

### 5.10.7. Correlation Figures

![Spearman Correlation Matrix](01_spearman_correlation_matrix.png)

*Figure 20. Spearman rank correlation matrix.*

![Pearson Correlation Matrix](02_pearson_correlation_matrix.png)

*Figure 21. Pearson linear correlation matrix.*

The correlation matrices provide a compact representation of the relationships among the main terrain parameters.

The very strong slope-TRI relationship is the most prominent result.

However, correlation does not establish causation. In addition, neighbouring raster cells are spatially dependent, so conventional significance tests may overstate the effective sample size if spatial autocorrelation is not considered.

---

## 6. Integrated Geomorphological Interpretation

The results indicate that the selected Tigris River Valley section is characterised by a predominantly low-gradient terrain surface with locally variable relief and measurable transverse morphological differences.

The elevation analysis shows that the study area occupies a relatively restricted vertical interval compared with large regional mountain environments. Nevertheless, the 150.79 m elevation range in the Stage03 analysis indicates meaningful local topographic differentiation.

The slope results provide further evidence of the predominance of gentle terrain. More than 88% of the analysed slope cells belong to the flat and gentle categories.

The local relief results indicate that low average neighbourhood relief does not mean that the entire landscape is morphologically uniform. Localised areas of higher relief are present.

The cross-sectional analysis demonstrates that valley morphology varies along the sampled section. T1_North has the greatest total relief, while T3_South has the widest reported valley-floor measurement. T2_Center has the highest west/east asymmetry ratio and the greatest mean slope among the three profiles.

The correlation results indicate a strong statistical relationship between slope, TRI, and local relief. These variables collectively describe related aspects of local terrain variability.

TPI, by contrast, has weak correlations with the other terrain variables. This suggests that relative topographic position provides complementary information rather than simply reproducing slope or ruggedness patterns.

The drainage analysis provides a preliminary representation of flow convergence, but the lack of a defensible catchment boundary prevents basin-scale drainage-density interpretation.

Overall, the findings demonstrate that the geomorphometric structure of the selected valley section is spatially heterogeneous despite the dominance of low-gradient surfaces.

---

## 7. Principal Findings

The principal numerical findings can be summarised as follows:

1. **Elevation:** The Stage03 elevation analysis reports a mean elevation of 651.43 m and a total elevation range of 150.79 m.

2. **Elevation distribution:** The 665.8–696.0 m elevation class is dominant, accounting for 38.06% of the analysed area.

3. **Slope:** The mean slope is 2.66°, and 88.18% of the Stage03 slope area belongs to the flat and gentle classes.

4. **Aspect:** West-facing terrain is the largest non-flat directional category in the Stage03 and Stage05 outputs, whereas southwest-facing terrain dominates the integrated aspect summary.

5. **Local relief:** The Stage06 mean local relief is 10.14 m, with a maximum value of 68.37 m.

6. **TPI:** Positive and negative TPI cells occur in nearly equal proportions in the Stage07 output. The extreme maximum value requires verification.

7. **TRI:** The Stage08 mean TRI is 1.096 m. The current categorical classification is not accepted because its thresholds appear inconsistent with the raster units.

8. **Valley morphometry:** T1_North has the greatest total relief (135.50 m), while T3_South has the greatest reported valley-floor width (1,329.5 m).

9. **Valley asymmetry:** T2_Center has the highest reported west/east asymmetry ratio (2.360).

10. **Drainage:** The DEM-derived network has an estimated length of 70.29 km, but drainage density cannot be calculated without a defensible catchment boundary.

11. **Correlation:** Slope and TRI have a very strong positive association (Spearman ρ = 0.9903; Pearson r = 0.9977).

12. **Integrated terrain structure:** The integrated summary indicates a mean elevation of 653.347 m, mean slope of 2.837°, and mean local relief of 10.930 m.

---

## 8. Methodological Limitations and Quality Control

A number of methodological issues must be considered when interpreting the results.

### 8.1. Different Analysis Extents

The Stage03 elevation analysis reports approximately 42.322 km², while the integrated summary reports 70.299 km².

The valid-cell counts also differ between several processing stages.

These differences may result from distinct raster masks, extents, or processing operations.

The outputs should therefore be harmonised before they are used in a single comparative statistical analysis.

### 8.2. DEM Resolution

The approximately 30 m SRTM resolution is suitable for regional and local-scale terrain analysis.

However, it may not adequately represent:

- Very narrow channels;
- Small-scale terraces;
- Subtle floodplain microtopography;
- Small scarps;
- Fine-scale anthropogenic landforms;
- Minor topographic breaks.

Consequently, the analysis should not be treated as a substitute for detailed field surveying or higher-resolution terrain modelling.

### 8.3. TPI Extreme Values

The Stage07 maximum TPI value of 484.986 m is substantially larger than the reported median and interquartile range.

The underlying raster and calculation should be checked for possible neighbourhood, masking, or data-processing problems.

The TPI class boundaries should also be verified against the original R script.

### 8.4. TRI Unit Consistency

The TRI raster is reported in metres, while the current classification thresholds appear to use a different unit scale.

The classification must be recalculated using a consistent unit system.

Until this is completed, the continuous TRI statistics may be reported as preliminary descriptive results, but the current categorical TRI output should not be used for final geomorphological conclusions.

### 8.5. Statistical Test Verification

The reported Mann–Whitney p-values for the local relief and TRI comparisons require verification.

The original R calculations should be checked for:

- Correct extraction of p-values;
- Correct sample selection;
- Group ordering;
- Ties and zero differences;
- Test output formatting;
- Effective sample size.

The reported effect sizes and p-values should not be presented as mutually consistent until these checks have been completed.

### 8.6. Drainage Network Interpretation

The extracted drainage network is based on DEM-derived flow accumulation.

The rectangular analysis window is not a validated natural catchment.

A verified pour point, hydrologically consistent catchment boundary, and independent drainage reference are needed for basin-scale morphometric calculations.

### 8.7. Cross-Section Limitations

The valley morphometry analysis uses three selected profiles.

These profiles provide useful local comparisons but do not represent the complete longitudinal or transverse morphology of the entire Tigris River Valley.

The reported west/east asymmetry ratios must also be interpreted using the exact formula implemented in the processing code.

### 8.8. Spatial Autocorrelation

Neighbouring DEM cells are spatially dependent.

Consequently, correlation coefficients calculated from raster cells should be interpreted as descriptive spatial associations unless spatial dependence is explicitly addressed.

Future statistical work could incorporate spatial sampling, block-based resampling, or spatial statistical methods.

---

## 9. Scientific Contribution

This study contributes to the quantitative description of the Tigris River Valley around the Hevsel Gardens through a reproducible terrain-analysis workflow.

Its principal contributions are:

- A multi-parameter geomorphometric assessment of a selected section of the Tigris River Valley;
- Quantitative description of elevation and slope distributions;
- Comparative analysis of terrain orientation;
- Neighbourhood-scale local relief assessment;
- Relative topographic position analysis;
- Terrain ruggedness evaluation;
- Quantitative comparison of three transverse valley profiles;
- Preliminary DEM-derived drainage extraction;
- Statistical evaluation of relationships among terrain variables;
- An R-based workflow that can be reproduced and extended without commercial desktop GIS software.

The integration of terrain derivatives and cross-sectional measurements provides a broader understanding of valley morphology than a single elevation or slope map could provide.

The results may also support future research on the relationship between valley morphology, river dynamics, geomorphological heritage, and landscape conservation.

Nevertheless, the study does not directly establish the geological origin, chronological development, or causal mechanisms of the observed landforms. Such conclusions require additional geological, sedimentological, chronological, and field-based evidence.

---

## 10. Future Research Directions

The following improvements would strengthen the research:

1. Harmonisation of all raster extents, masks, and valid-cell counts.
2. Verification of TPI neighbourhood parameters and extreme values.
3. Recalculation of TRI classification using consistent units.
4. Verification of the reported Mann–Whitney statistics and p-values.
5. Validation of DEM-derived drainage against an independent hydrographic dataset.
6. Delineation of a hydrologically defensible catchment using a verified outlet.
7. Addition of more transverse valley profiles.
8. Investigation of valley-floor and terrace morphology using higher-resolution elevation data, where available.
9. Field validation of selected geomorphological features.
10. Assessment of spatial autocorrelation in the terrain-variable relationships.

These improvements would provide a stronger basis for a more detailed geomorphological interpretation.

---

## 11. Repository Structure

The repository contains R scripts, summary workbooks, and graphical outputs.

### 11.1. R Scripts

The analytical workflow is organised into separate R scripts:

- `Code1..R`
- `Code2..R`
- `Code3..R`
- `Code4..R`
- `Code5..R`
- `Code6..R`
- `Code7..R`
- `Code9..R`
- `Code10..R`
- `Code11..R`
- `Code12..R`
- `Code13..R`
- `Code14..R`

### 11.2. Excel Summary Files

The repository includes the following result workbooks:

- `Stage03_Elevation_Summary.xlsx`
- `Stage03_Slope_Aspect_Summary.xlsx`
- `Stage04_Slope_Summary.xlsx`
- `Stage05_Aspect_Summary.xlsx`
- `Stage06_Hillshade_Relief_Summary.xlsx`
- `Stage07_TPI_Summary.xlsx`
- `Stage08_TRI_Summary.xlsx`
- `Stage09_Valley_Morphometry_Summary.xlsx`
- `Stage10_Drainage_Summary.xlsx`
- `Hevsel_Tigris_Geomorphometry_Summary.xlsx`

### 11.3. Graphical Outputs

The repository includes the following PNG figures:

| Figure | File |
|---|---|
| Elevation continuous map | `01_elevation_continuous_map.png` |
| Elevation map | `01_elevation_map.png` |
| Elevation classification | `02_elevation_class_map.png` |
| Continuous slope map | `01_slope_continuous_deg.png` |
| Slope continuous map | `01_slope_continuous_map.png` |
| Slope map | `02_slope_map.png` |
| Slope classification | `02_slope_class_map.png` |
| Alternative slope classes | `02_slope_classes_map.png` |
| Aspect classified map | `01_aspect_classified_map.png` |
| Aspect classification chart | `02_aspect_classification_chart.png` |
| Hillshade map | `01_hillshade_map.png` |
| Local relief map | `02_local_relief_map.png` |
| Continuous TPI map | `01_tpi_continuous_map.png` |
| Classified TPI map | `02_tpi_classified_map.png` |
| Continuous TRI map | `01_tri_continuous_map.png` |
| Classified TRI map | `02_tri_classified_map.png` |
| Valley transect map | `01_valley_transect_map.png` |
| Valley elevation profiles | `02_valley_elevation_profiles.png` |
| Flow accumulation | `01_flow_accumulation_log10.png` |
| Drainage network | `02_drainage_network_map.png` |
| Spearman correlation matrix | `01_spearman_correlation_matrix.png` |
| Pearson correlation matrix | `02_pearson_correlation_matrix.png` |

---

## 12. Reproducibility

The project was developed using R and RStudio.

The scripts are organised by analytical stage to support reproducibility and facilitate independent inspection of the processing workflow.

The Excel workbooks provide numerical summaries of the derived terrain parameters.

The PNG outputs provide visual representations of the spatial results.

For reproducibility, users should retain the original DEM, processing scripts, package versions, coordinate reference system, raster resolution, and all relevant processing parameters.

All reported values should be interpreted in relation to the spatial extent and valid-cell count of the corresponding processing stage.

---

## 13. Conclusion

This research provides a quantitative geomorphometric assessment of the Tigris River Valley around the Hevsel Gardens in Diyarbakır, Türkiye.

The Stage03 elevation analysis indicates a mean elevation of 651.43 m and an elevation range of 150.79 m. The slope analysis demonstrates that flat and gentle terrain dominates the selected study area, accounting for 88.18% of the reported slope classes.

Local relief analysis identifies neighbourhood-scale topographic variability, while TPI provides a complementary description of relative terrain position. TRI statistics indicate a measurable range of local surface variability, although the current categorical classification requires unit correction.

The three valley cross-sections reveal differences in total relief, valley-floor width, slope distribution, and west/east asymmetry. T1_North has the greatest total relief, T3_South has the widest reported valley floor, and T2_Center has the highest reported asymmetry ratio.

The correlation analysis identifies an exceptionally strong positive relationship between slope and TRI, as well as strong associations between local relief and the other local terrain-variability indicators.

The drainage analysis provides a preliminary representation of flow convergence, but a defensible natural catchment boundary is required before drainage density or other basin-scale parameters can be calculated.

The study demonstrates the value of integrating elevation, slope, aspect, local relief, TPI, TRI, valley cross-sections, and drainage analysis within a reproducible R-based geomorphometric workflow.

Despite the methodological issues identified, the results provide a useful quantitative foundation for further investigation of the morphology of the Tigris River Valley and the geomorphological setting of the Hevsel Gardens.

---

## Author

**Prepared by Ahmet Solmaz**

Geography | Climatology | Hydroclimatic Research | Environmental Research | Geomorphometry

This research project was developed as an independent scientific and computational study using R-based digital terrain analysis.

---

## Citation

If you use this repository or its analytical workflow in academic research, please cite it as:

Solmaz, A. (2026). *Geomorphometric Characteristics of the Tigris River Valley around the Hevsel Gardens, Diyarbakır, Türkiye: An R-Based Terrain Analysis*. GitHub repository.

---

**Researcher:** Ahmet Solmaz  
**Study Location:** Hevsel Gardens – Tigris River Valley, Diyarbakır, Türkiye  
**Software:** R / RStudio  
**Data:** SRTM DEM  
**Research Area:** Geomorphometry and Fluvial Terrain Analysis

*All numerical results presented in this README are based on the currently available project summaries. Results identified as requiring quality control should be reprocessed or verified before being used as final inferential findings.*
